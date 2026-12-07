from unittest.mock import AsyncMock
import pytest
from fastapi import FastAPI, HTTPException
from fastapi.testclient import TestClient
from app.catalog import CATALOG, canonical, role, style_result
from app.engine import generate
from app.style_finder import style_finder_router

def test_taxonomy_and_custom_categories():
    assert canonical(' Tees ') == 't-shirt'
    assert canonical('sari') == 'saree'
    assert role('kurta') == 'top'
    assert role('dhoti') == 'bottom'
    assert role('saree') == 'one_piece'
    assert canonical('My bespoke piece') == 'my bespoke piece'
    assert role('My bespoke piece') == 'other'
    assert len(CATALOG['aesthetics']) >= 30

def test_dress_outfits_only_use_active_inventory():
    items = [dict(id='dress',category='dress',color='cream'),dict(id='shoes',category='trainers',color='white'),dict(id='old',category='dress',color='black',archived=True)]
    result = generate(items)
    assert len(result) == 1
    assert result[0]['item_ids'] == ['dress','shoes']
    assert result[0]['score'] == 95

def test_scoring_is_choice_based_and_normalized():
    assert style_result({'votes':{}})['scores'] == []
    assert style_result({'votes':{'quiet':'skip','street':'pass'}})['scores'] == []
    result=style_result({'votes':{'quiet':'like'}})
    assert result['scores'][0] == {'name':'Quiet Luxury','points':2,'share':0.5}
    assert sum(s['share'] for s in result['scores']) == pytest.approx(1)
    assert style_result({'votes':{'quiet':'like'},'enabled':False})['scores'] == []

def test_authenticated_api_persists_validated_state_and_recomputes_result():
    db=AsyncMock(return_value=[])
    async def identity(): return {'id':'owner','token':'test'}
    app=FastAPI(); app.include_router(style_finder_router(identity,db))
    with TestClient(app) as client:
        bad=client.put('/api/v1/style-finder',json={'state':{'votes':{'invented':'like'}}})
        assert bad.status_code == 422
        assert not db.called
        result=client.put('/api/v1/style-finder',json={'state':{'votes':{'quiet':'like'},'colors':['cream']},'apply_profile':True})
        assert result.status_code == 200
        args=db.call_args.args
        assert args[1:3] == ('rpc/save_style_finder','POST')
        assert args[3]['style_names'][0] == 'Quiet Luxury'
        assert args[3]['apply_profile'] is True
        assert client.delete('/api/v1/style-finder').json() == {'reset':True}

def test_private_style_state_requires_auth_but_catalog_is_public():
    async def denied(): raise HTTPException(401,'Sign in')
    db=AsyncMock()
    app=FastAPI();app.include_router(style_finder_router(denied,db))
    with TestClient(app) as client:
        assert client.get('/api/v1/catalog').status_code == 200
        for method in ['get','put','delete']:
            response=getattr(client,method)('/api/v1/style-finder',**({'json':{'state':{}}} if method=='put' else {}))
            assert response.status_code == 401
        db.assert_not_called()
