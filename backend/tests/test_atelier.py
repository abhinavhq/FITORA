from unittest.mock import AsyncMock
from fastapi import FastAPI, HTTPException
from fastapi.testclient import TestClient
from app.atelier import atelier_router

ITEM='10000000-0000-4000-8000-000000000001'

def client(db,authenticated=True):
    async def identity():
        if not authenticated: raise HTTPException(401,'Sign in')
        return {'id':'owner','token':'test'}
    app=FastAPI();app.include_router(atelier_router(identity,db));return TestClient(app)

def design():
    return {'id':'design-1','name':'My tee','collection':'First','template':'tee','pattern':'stripes','lettering':'FITORA','color':4288195729,'accent':4281348153,'length':.65,'width':.55,'sleeves':.4,'graphic_x':.5,'graphic_y':.4,'graphic_size':.12}

def test_auth_and_empty_workspace():
    db=AsyncMock(return_value=[])
    with client(db,False) as c:
        assert c.get('/api/v1/atelier').status_code==401
        assert c.put('/api/v1/atelier',json={'document':{}}).status_code==401
    db.assert_not_called()
    with client(db) as c:
        doc=c.get('/api/v1/atelier').json()['document']
        assert doc['designs']==[] and doc['draft'] is None

def test_designs_versions_and_actual_wardrobe_references_save_atomically():
    db=AsyncMock(side_effect=[[{'id':ITEM}],None])
    d=design()
    doc={'draft':d,'designs':[d],'versions':{'design-1':[{'saved_at':'2026-12-12T00:00:00Z','design':d}]},'capsules':[{'id':'c','name':'College','item_ids':[ITEM]}],'laundry':[{'item_id':ITEM,'status':'laundry','label':'Hand wash label','note':'My note'}],'journal':[{'id':'j','date':'2026-12-12','title':'A day','note':'Felt comfortable','item_ids':[ITEM]}],'wishlist':[{'id':'w','name':'Idea','category':'jacket','currency':'INR','amount_minor':None,'note':'Not a product listing','priority':'later'}]}
    with client(db) as c:
        result=c.put('/api/v1/atelier',json={'document':doc})
        assert result.status_code==200
        assert result.json()['document']['wishlist'][0]['amount_minor'] is None
        assert db.call_args.args[1]=='rpc/save_atelier_workspace'
    db=AsyncMock(return_value=[])
    with client(db) as c: assert c.put('/api/v1/atelier',json={'document':doc}).status_code==403
    assert db.await_count==1

def test_invalid_design_geometry_versions_status_money_and_refs_are_rejected():
    d=design();db=AsyncMock()
    invalid=[{'draft':dict(d,width=2)}, {'draft':dict(d,template='fake3d')}, {'draft':dict(d,color=-1)}, {'designs':[d,d]}, {'versions':{'missing':[]}}, {'designs':[d],'versions':{'design-1':[{'saved_at':'2026-12-12T00:00:00Z','design':dict(d,id='different')}] }}, {'laundry':[{'item_id':ITEM,'status':'unknown','label':'','note':''}]}, {'wishlist':[{'id':'w','name':'x','category':'','currency':'INR','amount_minor':1.5,'note':'','priority':'later'}]}, {'capsules':[{'id':'c','name':'x','item_ids':[ITEM,ITEM]}]}]
    with client(db) as c:
        for doc in invalid: assert c.put('/api/v1/atelier',json={'document':doc}).status_code==422
    db.assert_not_called()

def test_deleted_references_can_preserve_empty_capsule_and_journal_history():
    db=AsyncMock(return_value=None)
    with client(db) as c:
        assert c.put('/api/v1/atelier',json={'document':{'capsules':[{'id':'c','name':'Old capsule','item_ids':[]}],'journal':[{'id':'j','date':'2026-12-12','title':'History','note':'Preserved text','item_ids':[]}]}}).status_code==200
