from unittest.mock import AsyncMock
from fastapi import FastAPI,HTTPException
from fastapi.testclient import TestClient
from app.creative import creative_router

ITEM='10000000-0000-4000-8000-000000000001'

def setup_client(db,authenticated=True):
    async def identity():
        if not authenticated:raise HTTPException(401,'Sign in')
        return {'id':'owner','token':'test'}
    app=FastAPI();app.include_router(creative_router(identity,db));return TestClient(app)

def test_requires_auth_and_empty_state_is_valid():
    db=AsyncMock(return_value=[])
    with setup_client(db,False) as client:
        assert client.get('/api/v1/creative').status_code==401
        assert client.put('/api/v1/creative',json={'document':{}}).status_code==401
        db.assert_not_called()
    with setup_client(db) as client:
        assert client.get('/api/v1/creative').json()['document']=={'boards':[],'fusions':[],'recent_searches':[]}

def test_validated_collections_persist_only_owned_references():
    db=AsyncMock(side_effect=[[{'id':ITEM}],None])
    document={'boards':[{'id':'b','name':'My notes','item_ids':[ITEM],'editorial_ids':['quiet']}],'fusions':[{'id':'f','name':'Hybrid','styles':['Vintage','Minimalism']}],'recent_searches':['blue shirt']}
    with setup_client(db) as client:
        response=client.put('/api/v1/creative',json={'document':document})
        assert response.status_code==200
        assert db.call_args.args[1:3]==('rpc/save_creative_workspace','POST')
        assert db.call_args.args[3]['creative_document']['boards'][0]['item_ids']==[ITEM]
    db=AsyncMock(return_value=[])
    with setup_client(db) as client:
        assert client.put('/api/v1/creative',json={'document':document}).status_code==403
        assert db.await_count==1

def test_bounds_unknown_options_and_duplicate_collections_rejected():
    db=AsyncMock()
    invalid=[{'boards':[{'id':'b','name':'N','editorial_ids':['fake']}]},{'fusions':[{'id':'f','name':'N','styles':['Vintage','fake']}]},{'recent_searches':['x'*101]},{'boards':[{'id':'b','name':'A'},{'id':'b','name':'B'}]},{'boards':[{'id':str(i),'name':'N'} for i in range(21)]}]
    with setup_client(db) as client:
        for doc in invalid:assert client.put('/api/v1/creative',json={'document':doc}).status_code==422
    db.assert_not_called()
