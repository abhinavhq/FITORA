"""Deployment configuration, bounded connection reuse and privacy-safe request logs."""
import base64
import json
import logging
import os
import time
from contextlib import asynccontextmanager
from urllib.parse import urlsplit

import httpx

logger = logging.getLogger('fitora.requests')


def https_endpoint(value, origin=False):
    if not isinstance(value, str):
        return False
    try:
        url = urlsplit(value)
        return (url.scheme == 'https' and bool(url.hostname) and not url.username
                and not url.password and not url.query and not url.fragment
                and (not origin or url.path in ('', '/'))
                and 'YOUR_' not in value and 'your-project' not in value.lower())
    except ValueError:
        return False


def public_key(value):
    if not isinstance(value, str):
        return False
    if value.startswith('sb_publishable_') and len(value) >= 20:
        return True
    try:
        parts = value.split('.')
        if len(parts) != 3:
            return False
        payload = json.loads(base64.urlsafe_b64decode(parts[1] + '=' * (-len(parts[1]) % 4)))
        return isinstance(payload, dict) and payload.get('role') == 'anon'
    except (ValueError, TypeError, UnicodeDecodeError):
        return False


def production_errors(env):
    errors = []
    try:
        if not 1 <= int(env.get('FITORA_RATE_LIMIT', '120')) <= 10000:
            raise ValueError()
    except ValueError:
        errors.append('FITORA_RATE_LIMIT must be an integer from 1 to 10000')
    if not https_endpoint(env.get('SUPABASE_URL', '')):
        errors.append('SUPABASE_URL must be a real HTTPS endpoint')
    if not public_key(env.get('SUPABASE_ANON_KEY', '')):
        errors.append('SUPABASE_ANON_KEY must contain a publishable or legacy anon key, never a secret/service-role key')
    if 'CORS_ORIGINS' not in env:
        errors.append('CORS_ORIGINS must be explicit (empty for native-only deployments)')
    elif any(not https_endpoint(o.strip(), origin=True) for o in env['CORS_ORIGINS'].split(',') if o.strip()):
        errors.append('CORS_ORIGINS must list HTTPS origins without wildcards or paths')
    if env.get('AI_ENABLED', 'false').lower() == 'true':
        if not env.get('AI_API_KEY') or not env.get('AI_MODEL'):
            errors.append('Enabled AI requires AI_API_KEY and AI_MODEL')
        if not https_endpoint(env.get('AI_BASE_URL', 'https://api.openai.com/v1')):
            errors.append('AI_BASE_URL must use HTTPS without embedded credentials')
    try:
        if not 0 <= int(env.get('AI_DAILY_LIMIT', '5')) <= 5:
            raise ValueError()
    except ValueError:
        errors.append('AI_DAILY_LIMIT must be an integer from 0 to 5')
    return errors


@asynccontextmanager
async def lifespan(app):
    if os.getenv('FITORA_ENV', 'development') == 'production':
        errors = production_errors(os.environ)
        if errors:
            # Names and instructions only: configuration values never enter this error.
            raise RuntimeError('Invalid production configuration: ' + '; '.join(errors))
    if not logger.handlers:
        logger.addHandler(logging.StreamHandler())
    logger.setLevel(logging.INFO)
    async with httpx.AsyncClient(timeout=15, limits=httpx.Limits(
            max_connections=40, max_keepalive_connections=10, keepalive_expiry=20)) as client:
        app.state.upstream = client
        try:
            yield
        finally:
            app.state.upstream = None


class TimedClient:
    def __init__(self, client, timeout):
        self.client, self.timeout = client, timeout

    async def request(self, method, url, **kwargs):
        return await self.client.request(method, url, timeout=self.timeout, **kwargs)

    async def get(self, url, **kwargs):
        return await self.request('GET', url, **kwargs)

    async def post(self, url, **kwargs):
        return await self.request('POST', url, **kwargs)


@asynccontextmanager
async def service_client(app, timeout):
    client = getattr(app.state, 'upstream', None)
    if client is not None:
        yield TimedClient(client, timeout)
    else:
        # Supports isolated test clients and direct function tests without lifespan.
        async with httpx.AsyncClient(timeout=timeout) as temporary:
            yield temporary


def log_request(request, status, started):
    route = request.scope.get('route')
    logger.info(json.dumps({
        'request_id': request.state.request_id,
        'method': request.method,
        'route': getattr(route, 'path', '<unmatched>'),
        'status': status,
        'elapsed_headers_ms': round((time.perf_counter() - started) * 1000, 2),
    }))
