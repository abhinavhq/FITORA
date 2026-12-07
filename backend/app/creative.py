"""Validated private creative collections; no inference or generated ownership."""
from typing import Annotated
from uuid import UUID
from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, ConfigDict, Field, field_validator
from .catalog import CATALOG

class StrictModel(BaseModel):
    model_config = ConfigDict(extra='forbid')

class Moodboard(StrictModel):
    id: str = Field(min_length=1,max_length=80,pattern=r'^[a-zA-Z0-9_-]+$')
    name: str = Field(min_length=1,max_length=80)
    note: str = Field(default='',max_length=1000)
    item_ids: list[UUID] = Field(default_factory=list,max_length=12)
    editorial_ids: list[str] = Field(default_factory=list,max_length=4)
    colors: list[str] = Field(default_factory=list,max_length=9)

    @field_validator('editorial_ids','colors')
    @classmethod
    def known_values(cls,value,info):
        allowed={look['id'] for look in CATALOG['looks']} if info.field_name=='editorial_ids' else set(CATALOG['colors'])
        if set(value)-allowed or len(value)!=len(set(value)): raise ValueError('Unknown or duplicate option')
        return value

class Fusion(StrictModel):
    id: str = Field(min_length=1,max_length=80,pattern=r'^[a-zA-Z0-9_-]+$')
    name: str = Field(min_length=1,max_length=80)
    styles: list[str] = Field(min_length=2,max_length=3)

    @field_validator('styles')
    @classmethod
    def known_styles(cls,value):
        if set(value)-{a['name'] for a in CATALOG['aesthetics']} or len(value)!=len(set(value)): raise ValueError('Choose distinct catalog aesthetics')
        return value

class CreativeDocument(StrictModel):
    boards: list[Moodboard] = Field(default_factory=list,max_length=20)
    fusions: list[Fusion] = Field(default_factory=list,max_length=20)
    recent_searches: list[str] = Field(default_factory=list,max_length=8)

    @field_validator('boards','fusions')
    @classmethod
    def unique_ids(cls,value):
        if len({v.id for v in value})!=len(value):raise ValueError('Duplicate collection identifier')
        return value

    @field_validator('recent_searches')
    @classmethod
    def bounded_searches(cls,value):
        if any(not s.strip() or len(s)>100 for s in value):raise ValueError('Search must contain 1–100 characters')
        return value

class CreativeRequest(StrictModel):
    document: CreativeDocument

def creative_router(identity,db):
    router=APIRouter(prefix='/api/v1/creative',tags=['Creative collections'])
    @router.get('')
    async def get(user:Annotated[dict,Depends(identity)]):
        rows=await db(user,'creative_workspaces',query={'limit':'1'})
        return {'document':rows[0]['document'] if rows else CreativeDocument().model_dump()}

    @router.put('')
    async def put(body:CreativeRequest,user:Annotated[dict,Depends(identity)]):
        ids={str(i) for b in body.document.boards for i in b.item_ids}
        if ids:
            rows=await db(user,'clothing_items',query={'select':'id','id':'in.('+','.join(sorted(ids))+')'})
            if {r['id'] for r in rows}!=ids:raise HTTPException(403,'Moodboard contains unavailable wardrobe items')
        doc=body.document.model_dump(mode='json')
        await db(user,'rpc/save_creative_workspace','POST',{'creative_document':doc})
        return {'document':doc}
    return router
