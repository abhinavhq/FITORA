import asyncio
from concurrent.futures import ThreadPoolExecutor

from fastapi import FastAPI, Request
from fastapi.testclient import TestClient
from app.request_guard import RequestGuard, WindowBudget


def service(budget=None, max_body=100):
    app = FastAPI()
    app.add_middleware(RequestGuard, budget=budget, max_body=max_body)

    @app.post('/api/write')
    async def write(request: Request):
        await request.body()
        return {'written': True}

    @app.get('/health')
    async def health():
        return {'ok': True}
    return app


def test_budget_expiry_capacity_and_atomic_admission():
    now = [0.0]
    budget = WindowBudget(limit=2, capacity=2, clock=lambda: now[0])
    assert budget.admit('a') == budget.admit('a') == 0
    assert budget.admit('a') == 60
    assert budget.admit('b') == 0
    assert budget.admit('new-peer') == 60
    assert len(budget.entries) == 2
    now[0] = 60
    assert budget.admit('new-peer') == 0
    parallel = WindowBudget(limit=10)
    with ThreadPoolExecutor(max_workers=8) as pool:
        assert list(pool.map(lambda _: parallel.admit('one'), range(100))).count(0) == 10


def test_limit_returns_retry_headers_without_forwarded_header_bypass():
    with TestClient(service(WindowBudget(limit=1))) as client:
        assert client.post('/api/write', content=b'{}').status_code == 200
        response = client.post('/api/write', content=b'{}', headers={'X-Forwarded-For': 'new-peer'})
        assert response.status_code == 429
        assert response.headers['retry-after'] == '60'
        assert response.headers['cache-control'] == 'no-store'
        assert client.get('/health').status_code == 200


def test_declared_oversize_rejected_before_endpoint():
    with TestClient(service()) as client:
        response = client.post('/api/write', content=b'a' * 101)
        assert response.status_code == 413
        assert 'written' not in response.text


def test_chunked_or_lying_length_cannot_bypass_transport_cap():
    async def run():
        messages = iter([{'type': 'http.request', 'body': b'a' * 60, 'more_body': True},
                         {'type': 'http.request', 'body': b'b' * 60, 'more_body': False}])
        responses = []

        async def receive():
            return next(messages)

        async def send(message):
            responses.append(message)

        await service()({'type': 'http', 'asgi': {'version': '3.0'}, 'http_version': '1.1',
                         'scheme': 'http', 'method': 'POST', 'path': '/api/write', 'raw_path': b'/api/write',
                         'query_string': b'', 'headers': [(b'content-length', b'1')],
                         'client': ('peer', 1), 'server': ('test', 80)}, receive, send)
        assert responses[0]['status'] == 413
        assert b'written' not in b''.join(r.get('body', b'') for r in responses)
    asyncio.run(run())
