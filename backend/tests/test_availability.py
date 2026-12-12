import json
from unittest.mock import AsyncMock, patch
from uuid import uuid4
from fastapi import FastAPI, HTTPException
from fastapi.testclient import TestClient
from app.main import app, identity
from app.stylist import stylist_router


async def owner():
    return {'id': 'owner', 'token': 'test-only'}


def fixture():
    ids = [str(uuid4()) for _ in range(3)]
    items = [dict(id=i, name=c, category=c, color='navy') for i, c in zip(ids, ['shirt', 'jeans', 'sneakers'])]
    doc = {'laundry': [{'item_id': ids[2], 'status': 'drying', 'label': '', 'note': ''}]}
    return items, doc


def test_generator_honors_owner_laundry_and_restores_ready_items():
    items, doc = fixture()
    app.dependency_overrides[identity] = owner
    try:
        with TestClient(app) as client:
            for status, expected in [('drying', 0), ('repair', 0), ('laundry', 0), ('ready', 1)]:
                doc['laundry'][0]['status'] = status
                db = AsyncMock(side_effect=[items, [{'document': doc}]])
                with patch('app.main.db', db):
                    response = client.post('/api/v1/outfits/generate', json={})
                assert response.status_code == 200
                assert len(response.json()['outfits']) == expected
                assert db.call_args_list[1].args[0]['id'] == 'owner'
    finally:
        app.dependency_overrides.clear()


def test_availability_failure_is_not_silently_ignored():
    app.dependency_overrides[identity] = owner
    try:
        items, _ = fixture()
        with TestClient(app) as client, patch('app.main.db', AsyncMock(side_effect=[items, HTTPException(503, 'Unavailable')])):
            response = client.post('/api/v1/outfits/generate', json={})
            assert response.status_code == 503
            assert 'outfits' not in response.json()
    finally:
        app.dependency_overrides.clear()


def test_stylist_does_not_send_unavailable_garments_to_provider():
    items, doc = fixture()
    observed = []
    class Provider:
        async def stream(self, messages):
            observed.append(messages)
            yield 'Use your ready pieces.'
    db = AsyncMock(side_effect=[items, [{'document': doc}], None])
    api = FastAPI()
    api.include_router(stylist_router(owner, db, Provider))
    with TestClient(api) as client, patch('app.stylist.configured', return_value=True):
        response = client.post('/api/v1/stylist/stream', json={'message': 'Help', 'consent': True, 'share_wardrobe': True})
    assert response.status_code == 200
    context = json.loads(observed[0][1]['content'].split('\n', 1)[1])
    assert len(context['loaded_inventory']) == 2
    assert items[2]['id'] not in json.dumps(context)
    assert context['inventory_combinations'] == []
