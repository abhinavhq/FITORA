"""A constrained, ownership-validated flat-lay document API."""
from typing import Annotated
from uuid import UUID
from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field, ConfigDict

class Piece(BaseModel):
    model_config = ConfigDict(extra='forbid', allow_inf_nan=False)
    item_id: UUID
    x: float = Field(ge=0, le=1)
    y: float = Field(ge=0, le=1)
    scale: float = Field(ge=.5, le=1.6)
    angle: float = Field(ge=-.8, le=.8)

class DraftDocument(BaseModel):
    model_config = ConfigDict(extra='forbid')
    name: str = Field(min_length=1, max_length=80)
    background: int = Field(ge=0, le=4294967295)
    pieces: list[Piece] = Field(max_length=30)

class DraftRequest(BaseModel):
    model_config = ConfigDict(extra='forbid')
    document: DraftDocument

def studio_router(identity, db):
    router = APIRouter(prefix='/api/v1/studio', tags=['Outfit Studio'])
    @router.get('/draft', description='Read the authenticated account’s latest flat-lay document.')
    async def get_draft(user: Annotated[dict, Depends(identity)]):
        return await db(user, 'outfit_drafts', query={'limit': '1'})

    @router.put('/draft', description='Replace the current draft after validating every clothing identifier against the account.')
    async def put_draft(body: DraftRequest, user: Annotated[dict, Depends(identity)]):
        ids = [str(piece.item_id) for piece in body.document.pieces]
        if len(ids) != len(set(ids)):
            raise HTTPException(422, 'A piece can appear only once in a flat lay')
        if ids:
            owned = await db(user, 'clothing_items', query={'select': 'id', 'id': 'in.(' + ','.join(ids) + ')', 'archived': 'eq.false'})
            if {row['id'] for row in owned} != set(ids):
                raise HTTPException(403, 'The draft contains unavailable clothing')
        return await db(user, 'rpc/save_studio_draft', 'POST', {'draft_document': body.document.model_dump(mode='json')})
    return router
