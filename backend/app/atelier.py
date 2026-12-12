"""Private design concepts and user-recorded everyday wardrobe tools."""
from datetime import date, datetime
from typing import Annotated, Literal
from uuid import UUID
from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, ConfigDict, Field, model_validator

class Strict(BaseModel):
    model_config = ConfigDict(extra='forbid')

class Design(Strict):
    id: str = Field(min_length=1, max_length=80, pattern=r'^[a-zA-Z0-9_-]+$')
    name: str = Field(min_length=1, max_length=80)
    collection: str = Field(min_length=1, max_length=60)
    template: Literal['tee','hoodie','dress','trousers']
    pattern: Literal['solid','stripes','dots','check']
    lettering: str = Field(max_length=30)
    color: int = Field(ge=0, le=4294967295, strict=True)
    accent: int = Field(ge=0, le=4294967295, strict=True)
    length: float = Field(ge=0, le=1)
    width: float = Field(ge=0, le=1)
    sleeves: float = Field(ge=0, le=1)
    graphic_x: float = Field(ge=.1, le=.9)
    graphic_y: float = Field(ge=.1, le=.9)
    graphic_size: float = Field(ge=.04, le=.25)

class Version(Strict):
    saved_at: datetime
    design: Design

class Capsule(Strict):
    id: str = Field(min_length=1, max_length=80)
    name: str = Field(min_length=1, max_length=80)
    item_ids: list[UUID] = Field(max_length=12)

class Laundry(Strict):
    item_id: UUID
    status: Literal['ready','laundry','drying','repair']
    label: str = Field(max_length=1000)
    note: str = Field(max_length=300)

class Wish(Strict):
    id: str = Field(min_length=1,max_length=80)
    name: str = Field(min_length=1,max_length=80)
    category: str = Field(max_length=80)
    currency: Literal['INR','USD','EUR','GBP']
    amount_minor: int | None = Field(default=None,ge=0,le=1000000000,strict=True)
    note: str = Field(max_length=500)
    priority: Literal['considering','priority','later']

class Journal(Strict):
    id: str = Field(min_length=1,max_length=80)
    date: date
    title: str = Field(min_length=1,max_length=80)
    note: str = Field(max_length=2000)
    item_ids: list[UUID] = Field(max_length=30)

class AtelierDocument(Strict):
    draft: Design | None = None
    designs: list[Design] = Field(default_factory=list,max_length=20)
    versions: dict[str,list[Version]] = Field(default_factory=dict,max_length=20)
    capsules: list[Capsule] = Field(default_factory=list,max_length=20)
    laundry: list[Laundry] = Field(default_factory=list,max_length=300)
    wishlist: list[Wish] = Field(default_factory=list,max_length=100)
    journal: list[Journal] = Field(default_factory=list,max_length=200)

    @model_validator(mode='after')
    def bounded(self):
        for rows in (self.designs,self.capsules,self.wishlist,self.journal):
            if len({r.id for r in rows}) != len(rows): raise ValueError('Duplicate identifier')
        if len({l.item_id for l in self.laundry}) != len(self.laundry): raise ValueError('Duplicate laundry record')
        if set(self.versions)-{d.id for d in self.designs}: raise ValueError('Version without design')
        for key, versions in self.versions.items():
            if len(versions)>10 or any(v.design.id!=key for v in versions): raise ValueError('Invalid design version')
        for row in [*self.capsules,*self.journal]:
            if len(set(row.item_ids))!=len(row.item_ids): raise ValueError('Duplicate garment reference')
        if len(self.model_dump_json().encode())>1500000: raise ValueError('Document too large')
        return self

class Submission(Strict):
    document: AtelierDocument

def atelier_router(identity,db):
    router=APIRouter(prefix='/api/v1/atelier',tags=['Designs and everyday wardrobe'])
    @router.get('')
    async def get(user:Annotated[dict,Depends(identity)]):
        rows=await db(user,'atelier_workspaces',query={'limit':'1'})
        return {'document':rows[0]['document'] if rows else AtelierDocument().model_dump(mode='json')}
    @router.put('')
    async def put(body:Submission,user:Annotated[dict,Depends(identity)]):
        doc=body.document
        ids={str(i) for r in [*doc.capsules,*doc.journal] for i in r.item_ids}|{str(l.item_id) for l in doc.laundry}
        ordered=sorted(ids);owned=set()
        for start in range(0,len(ordered),100):
            rows=await db(user,'clothing_items',query={'select':'id','id':'in.('+','.join(ordered[start:start+100])+')'})
            owned.update(r['id'] for r in rows)
        if ids!=owned: raise HTTPException(403,'Workspace contains unavailable wardrobe references')
        document=doc.model_dump(mode='json')
        await db(user,'rpc/save_atelier_workspace','POST',{'atelier_document':document})
        return {'document':document}
    return router
