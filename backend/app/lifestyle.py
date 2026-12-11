"""Owner-scoped planning and explicitly recorded wear/purchase data."""
from datetime import date, datetime, timezone, timedelta
from typing import Annotated, Literal
from uuid import UUID
from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

class Strict(BaseModel):
    model_config = ConfigDict(extra='forbid')

class Plan(Strict):
    id: str = Field(min_length=1, max_length=80, pattern='^[a-zA-Z0-9_-]+$')
    date: date
    title: str = Field(min_length=1, max_length=80)
    occasion: str = Field(default='Everyday', min_length=1, max_length=60)
    item_ids: list[UUID] = Field(max_length=30)
    packed_ids: list[UUID] = Field(default_factory=list, max_length=30)
    worn: bool = False

    @model_validator(mode='after')
    def packing(self):
        if len(set(self.item_ids)) != len(self.item_ids) or len(set(self.packed_ids)) != len(self.packed_ids) or set(self.packed_ids) - set(self.item_ids):
            raise ValueError('Packing references must be unique planned garments')
        return self

class Wear(Strict):
    id: str = Field(min_length=1, max_length=80, pattern='^[a-zA-Z0-9_-]+$')
    date: date
    item_ids: list[UUID] = Field(max_length=30)
    plan_id: str | None = Field(default=None, max_length=80)

    @field_validator('date')
    @classmethod
    def not_future(cls, value):
        if value > datetime.now(timezone(timedelta(hours=14))).date():
            raise ValueError('Wear records cannot be in the future')
        return value

    @field_validator('item_ids')
    @classmethod
    def unique_items(cls, value):
        if len(set(value)) != len(value):
            raise ValueError('Duplicate garment')
        return value

class Purchase(Strict):
    item_id: UUID
    amount_minor: int = Field(ge=0, le=1000000000, strict=True)
    currency: Literal['INR', 'USD', 'EUR', 'GBP']

class LifestyleDocument(Strict):
    plans: list[Plan] = Field(default_factory=list, max_length=100)
    wears: list[Wear] = Field(default_factory=list, max_length=500)
    purchases: list[Purchase] = Field(default_factory=list, max_length=300)

    @model_validator(mode='after')
    def consistent(self):
        for rows in (self.plans, self.wears):
            if len({r.id for r in rows}) != len(rows):
                raise ValueError('Duplicate record identifier')
        if len({p.item_id for p in self.purchases}) != len(self.purchases):
            raise ValueError('Duplicate purchase record')
        plan_ids = {p.id for p in self.plans}
        logged = [w.plan_id for w in self.wears if w.plan_id]
        if len(logged) != len(set(logged)) or set(logged) - plan_ids:
            raise ValueError('Invalid or duplicate plan wear record')
        by_plan = {w.plan_id: w for w in self.wears if w.plan_id}
        for p in self.plans:
            w = by_plan.get(p.id)
            if p.worn != (w is not None) or (w and (w.date != p.date or set(w.item_ids) != set(p.item_ids))):
                raise ValueError('Plan wear status must match its wear record')
        return self

class Submission(Strict):
    document: LifestyleDocument

def lifestyle_router(identity, db):
    router = APIRouter(prefix='/api/v1/lifestyle', tags=['Planner and wear records'])

    @router.get('')
    async def get(user: Annotated[dict, Depends(identity)]):
        rows = await db(user, 'lifestyle_workspaces', query={'limit': '1'})
        return {'document': rows[0]['document'] if rows else LifestyleDocument().model_dump()}

    @router.put('')
    async def put(body: Submission, user: Annotated[dict, Depends(identity)]):
        doc = body.document
        ids = {str(i) for rows in (doc.plans, doc.wears) for r in rows for i in r.item_ids} | {str(p.item_id) for p in doc.purchases}
        if ids:
            ordered = sorted(ids)
            owned_ids = set()
            for start in range(0, len(ordered), 100):
                batch = ordered[start:start + 100]
                owned = await db(user, 'clothing_items', query={'select': 'id', 'id': 'in.(' + ','.join(batch) + ')'})
                owned_ids.update((r['id'] for r in owned))
            if owned_ids != ids:
                raise HTTPException(403, 'Document contains unavailable wardrobe items')
        document = doc.model_dump(mode='json')
        await db(user, 'rpc/save_lifestyle_workspace', 'POST', {'lifestyle_document': document})
        return {'document': document}
    return router
