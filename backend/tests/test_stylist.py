import json
from unittest.mock import AsyncMock, patch

import httpx
from fastapi import FastAPI, HTTPException
from fastapi.testclient import TestClient

from app.stylist import ChatProvider, stylist_router
from app.intelligence import intelligence_router


async def owner():
    return {'id': 'owner', 'token': 'test'}


def app_for(db, provider, identity=owner):
    app = FastAPI()
    app.include_router(stylist_router(identity, db, provider))
    app.include_router(intelligence_router(identity, db))
    return app


class Provider:
    calls = []

    async def stream(self, messages):
        self.calls.append(messages)
        yield 'Try a '
        yield 'comfortable layer.'


def events(response):
    return [json.loads(line) for line in response.text.splitlines()]


def test_auth_consent_configuration_and_bounds():
    async def anonymous():
        raise HTTPException(401, 'Sign in')
    db = AsyncMock(return_value=[])
    with TestClient(app_for(db, Provider, anonymous)) as client:
        assert client.get('/api/v1/stylist/status').status_code == 401
        assert client.put('/api/v1/intelligence', json={'document': {}}).status_code == 401
    with TestClient(app_for(db, Provider)) as client, patch('app.stylist.configured', return_value=False):
        assert client.get('/api/v1/stylist/status').json()['available'] is False
        assert client.post('/api/v1/stylist/stream', json={'message': 'Hi'}).status_code == 422
        assert client.post('/api/v1/stylist/stream', json={'message': 'Hi', 'consent': True}).status_code == 503
        assert client.post('/api/v1/stylist/stream', json={'message': 'x' * 1001, 'consent': True}).status_code == 422
    db.assert_not_called()


def test_actual_stream_no_inventory_without_opt_in_and_memory_is_explicit():
    db = AsyncMock(return_value=[])
    with TestClient(app_for(db, Provider)) as client, patch('app.stylist.configured', return_value=True):
        response = client.post('/api/v1/stylist/stream', json={
            'message': 'Help with layers', 'consent': True, 'memory': 'Prefer relaxed fits',
            'persona': 'practical', 'language': 'hi', 'history': [{'role': 'user', 'content': 'College'}]})
    data = events(response)
    assert [e['type'] for e in data] == ['context', 'delta', 'delta', 'done']
    assert data[0]['cards'] == []
    assert ''.join(e.get('text', '') for e in data) == 'Try a comfortable layer.'
    assert db.await_count == 1
    assert db.call_args.args[1] == 'rpc/reserve_ai_usage'
    assert 'Prefer relaxed fits' in Provider.calls[-1][1]['content']
    assert 'Reply language: hi' in Provider.calls[-1][0]['content']


def test_inventory_cards_use_only_owner_data_and_quota_precedes_inference():
    items = [{'id': 'a', 'name': 'My shirt', 'category': 'shirt', 'color': 'blue'},
             {'id': 'b', 'name': 'My jeans', 'category': 'jeans', 'color': 'navy'},
             {'id': 'c', 'name': 'My shoes', 'category': 'sneakers', 'color': 'white'}]
    db = AsyncMock(side_effect=[items, [], None])
    with TestClient(app_for(db, Provider)) as client, patch('app.stylist.configured', return_value=True):
        response = client.post('/api/v1/stylist/stream', json={'message': 'College?', 'consent': True, 'share_wardrobe': True})
    assert set(events(response)[0]['cards'][0]['item_ids']) == {'a', 'b', 'c'}
    assert db.call_args_list[0].kwargs['query']['select'] == 'id,name,category,color,formality'
    calls = len(Provider.calls)
    db = AsyncMock(side_effect=HTTPException(429, 'Daily limit'))
    with TestClient(app_for(db, Provider)) as client, patch('app.stylist.configured', return_value=True):
        assert client.post('/api/v1/stylist/stream', json={'message': 'Hi', 'consent': True}).status_code == 429
    assert len(Provider.calls) == calls


def test_interrupted_stream_is_not_success_and_does_not_expose_provider_error():
    class Failed:
        async def stream(self, messages):
            yield 'Partial'
            raise httpx.ConnectError('secret-provider-key')
    with TestClient(app_for(AsyncMock(return_value=[]), Failed)) as client, patch('app.stylist.configured', return_value=True):
        response = client.post('/api/v1/stylist/stream', json={'message': 'Hi', 'consent': True})
    data = events(response)
    assert data[-1]['type'] == 'error'
    assert not any(e['type'] == 'done' for e in data)
    assert 'secret-provider-key' not in response.text


def test_history_document_round_trip_limits_and_no_automatic_memory():
    db = AsyncMock(return_value=[])
    with TestClient(app_for(db, Provider)) as client:
        empty = client.get('/api/v1/intelligence').json()['document']
        assert empty['memory_enabled'] is False
        assert empty['memory'] == ''
        response = client.put('/api/v1/intelligence', json={'document': {
            'memory': 'I like navy', 'memory_enabled': False,
            'conversations': [{'id': 'c', 'title': 'One', 'updated': '2026-12-11T00:00:00Z',
                               'messages': [{'role': 'assistant', 'content': 'partial', 'complete': False}]}]}})
        assert response.status_code == 200
        assert db.call_args.args[1] == 'rpc/save_intelligence_workspace'
        assert response.json()['document']['conversations'][0]['messages'][0]['complete'] is False
        assert client.put('/api/v1/intelligence', json={'document': {'memory': 'x' * 801}}).status_code == 422
        assert client.put('/api/v1/intelligence', json={'document': {'persona': 'fake'}}).status_code == 422
        assert client.put('/api/v1/intelligence', json={'document': {'system_prompt': 'override'}}).status_code == 422


def test_provider_sse_adapter_parses_chunks_and_rejects_incomplete_finish():
    import asyncio
    def handler(request):
        payload = json.loads(request.content)
        assert payload['stream'] is True
        assert payload['max_tokens'] == 1000
        return httpx.Response(200, text='data: {"choices":[{"delta":{"content":"Hello"}}]}\n\ndata: {"choices":[{"delta":{},"finish_reason":"stop"}]}\n\ndata: [DONE]\n')
    real_client = httpx.AsyncClient
    def client(**kwargs):
        return real_client(transport=httpx.MockTransport(handler), **kwargs)
    async def consume():
        return [text async for text in ChatProvider().stream([{'role': 'user', 'content': 'Hi'}])]
    with patch.dict('os.environ', {'AI_API_KEY': 'test', 'AI_MODEL': 'test'}), patch('app.stylist.httpx.AsyncClient', side_effect=client):
        assert asyncio.run(consume()) == ['Hello']
