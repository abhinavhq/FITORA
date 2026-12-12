"""Bounded, process-local request admission. An edge/shared limiter is still required."""
import math
import os
import threading
import time

from fastapi import HTTPException
from starlette.responses import JSONResponse


class WindowBudget:
    def __init__(self, limit=120, seconds=60, capacity=4096, clock=time.monotonic):
        self.limit, self.seconds, self.capacity, self.clock = limit, seconds, capacity, clock
        self.entries = {}
        self.lock = threading.Lock()

    def admit(self, key):
        now = self.clock()
        with self.lock:
            if key not in self.entries and len(self.entries) >= self.capacity:
                self.entries = {k: v for k, v in self.entries.items() if v[0] > now}
                if len(self.entries) >= self.capacity:
                    return max(1, math.ceil(min(v[0] for v in self.entries.values()) - now))
            end, used = self.entries.get(key, (now + self.seconds, 0))
            if now >= end:
                end, used = now + self.seconds, 0
            if used >= self.limit:
                return max(1, math.ceil(end - now))
            self.entries[key] = (end, used + 1)
            return 0


class RequestGuard:
    # JSON documents are bounded separately by Pydantic. This bounds transport
    # before multipart parsing/spooling, with room for the existing 8 MiB image.
    def __init__(self, app, budget=None, max_body=9 * 1024 * 1024):
        self.app = app
        try:
            limit = int(os.getenv('FITORA_RATE_LIMIT', '120'))
            if not 1 <= limit <= 10000:
                raise ValueError()
        except ValueError:
            raise RuntimeError('FITORA_RATE_LIMIT must be an integer from 1 to 10000') from None
        self.budget = budget or WindowBudget(limit=limit)
        self.max_body = max_body

    async def __call__(self, scope, receive, send):
        if scope['type'] != 'http' or not scope['path'].startswith('/api/') or scope['method'] == 'OPTIONS':
            return await self.app(scope, receive, send)
        # Use the ASGI peer; never trust arbitrary X-Forwarded-For headers here.
        peer = (scope.get('client') or ('unknown', 0))[0]
        retry = self.budget.admit(peer)
        if retry:
            response = JSONResponse({'detail': 'Request limit reached. Please retry later.'}, status_code=429,
                                    headers={'Retry-After': str(retry), 'Cache-Control': 'no-store',
                                             'X-Content-Type-Options': 'nosniff'})
            return await response(scope, receive, send)
        headers = dict(scope.get('headers', []))
        try:
            declared = int(headers.get(b'content-length', b'0'))
        except ValueError:
            declared = -1
        if declared < 0 or declared > self.max_body:
            response = JSONResponse({'detail': 'Request body exceeds the transport limit or has invalid length.'},
                                    status_code=413, headers={'Cache-Control': 'no-store'})
            return await response(scope, receive, send)
        total = 0

        async def bounded_receive():
            nonlocal total
            message = await receive()
            if message['type'] == 'http.request':
                total += len(message.get('body', b''))
                if total > self.max_body:
                    raise HTTPException(413, 'Request body exceeds the transport limit.')
            return message

        return await self.app(scope, bounded_receive, send)
