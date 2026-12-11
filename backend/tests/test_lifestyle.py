from datetime import date, timedelta
from unittest.mock import AsyncMock
from fastapi import FastAPI, HTTPException
from fastapi.testclient import TestClient
from app.lifestyle import lifestyle_router
ITEM = '10000000-0000-4000-8000-000000000001'
OTHER = '10000000-0000-4000-8000-000000000002'

def client(db, authenticated=True):

    async def identity():
        if not authenticated:
            raise HTTPException(401, 'Sign in')
        return {'id': 'owner', 'token': 'test'}
    app = FastAPI()
    app.include_router(lifestyle_router(identity, db))
    return TestClient(app)

def plan(**values):
    return dict(id='plan-1', date=date.today().isoformat(), title='My day', item_ids=[ITEM], **values)

def test_auth_and_empty_workspace():
    db = AsyncMock(return_value=[])
    with client(db, False) as c:
        assert c.get('/api/v1/lifestyle').status_code == 401
        assert c.put('/api/v1/lifestyle', json={'document': {}}).status_code == 401
        db.assert_not_called()
    with client(db) as c:
        assert c.get('/api/v1/lifestyle').json() == {'document': {'plans': [], 'wears': [], 'purchases': []}}

def test_owned_plan_purchase_and_wear_persist_atomically():
    db = AsyncMock(side_effect=[[{'id': ITEM}], None])
    document = {'plans': [plan(worn=True)], 'wears': [{'id': 'wear-1', 'date': date.today().isoformat(), 'item_ids': [ITEM], 'plan_id': 'plan-1'}], 'purchases': [{'item_id': ITEM, 'amount_minor': 12345, 'currency': 'INR'}]}
    with client(db) as c:
        response = c.put('/api/v1/lifestyle', json={'document': document})
        assert response.status_code == 200
        assert db.call_args.args[1:3] == ('rpc/save_lifestyle_workspace', 'POST')
        assert db.call_args.args[3]['lifestyle_document']['purchases'][0]['amount_minor'] == 12345
    db = AsyncMock(return_value=[])
    with client(db) as c:
        assert c.put('/api/v1/lifestyle', json={'document': document}).status_code == 403
    assert db.await_count == 1

def test_inconsistent_wear_packing_money_and_future_logs_are_rejected():
    db = AsyncMock()
    bad = [{'plans': [plan(worn=True)]}, {'plans': [plan(packed_ids=[OTHER])]}, {'plans': [plan(), plan()]}, {'wears': [{'id': 'w', 'date': (date.today() + timedelta(days=3)).isoformat(), 'item_ids': [ITEM]}]}, {'wears': [{'id': 'w', 'date': date.today().isoformat(), 'item_ids': [ITEM], 'plan_id': 'missing'}]}, {'purchases': [{'item_id': ITEM, 'amount_minor': -1, 'currency': 'INR'}]}, {'purchases': [{'item_id': ITEM, 'amount_minor': 1.5, 'currency': 'INR'}]}, {'purchases': [{'item_id': ITEM, 'amount_minor': 100, 'currency': 'FAKE'}]}, {'plans': [dict(plan(), date='2027-02-30')]}]
    with client(db) as c:
        for doc in bad:
            assert c.put('/api/v1/lifestyle', json={'document': doc}).status_code == 422
    db.assert_not_called()

def test_deleted_item_history_can_be_empty_without_fabricating_references():
    db = AsyncMock(return_value=None)
    document = {'plans': [dict(plan(worn=True), item_ids=[])], 'wears': [{'id': 'w', 'date': date.today().isoformat(), 'item_ids': [], 'plan_id': 'plan-1'}]}
    with client(db) as c:
        assert c.put('/api/v1/lifestyle', json={'document': document}).status_code == 200
