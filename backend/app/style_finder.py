from typing import Annotated, Literal
from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, ConfigDict, Field, field_validator
from .catalog import CATALOG, style_result

class StyleState(BaseModel):
    model_config = ConfigDict(extra='forbid')
    votes: dict[str, Literal['like','pass','skip']] = Field(default_factory=dict, max_length=4)
    colors: list[str] = Field(default_factory=list, max_length=9)
    fits: list[str] = Field(default_factory=list, max_length=10)
    occasions: list[str] = Field(default_factory=list, max_length=8)
    saved_looks: list[str] = Field(default_factory=list, max_length=4)
    enabled: bool = True

    @field_validator('votes')
    @classmethod
    def known_votes(cls, value):
        if set(value) - {look['id'] for look in CATALOG['looks']}:
            raise ValueError('Unknown inspiration look')
        return value

    @field_validator('colors','fits','occasions','saved_looks')
    @classmethod
    def known_choices(cls, value, info):
        allowed = {look['id'] for look in CATALOG['looks']} if info.field_name == 'saved_looks' else set(CATALOG[info.field_name])
        if len(value) != len(set(value)) or set(value) - allowed:
            raise ValueError('Unknown or duplicate choice')
        return value

class StyleSubmission(BaseModel):
    model_config = ConfigDict(extra='forbid')
    state: StyleState
    apply_profile: bool = False

def style_finder_router(identity, db):
    router = APIRouter(prefix='/api/v1', tags=['Style Finder'])

    @router.get('/catalog')
    async def catalog():
        return CATALOG

    @router.get('/style-finder')
    async def get_style(user: Annotated[dict, Depends(identity)]):
        rows = await db(user, 'style_finder_profiles', query={'limit':'1'})
        state = rows[0]['state'] if rows else StyleState().model_dump()
        return {'state': state, 'result': style_result(state)}

    @router.put('/style-finder')
    async def save_style(body: StyleSubmission, user: Annotated[dict, Depends(identity)]):
        state = body.state.model_dump()
        result = style_result(state)
        if body.apply_profile and (not state['enabled'] or not result['scores']):
            raise HTTPException(422, 'Like an editorial and enable personalization before applying preferences')
        await db(user, 'rpc/save_style_finder', 'POST', {'preferences_state':state,
            'style_names':[row['name'] for row in result['scores'][:3]], 'apply_profile':body.apply_profile})
        return {'state':state, 'result':result}

    @router.delete('/style-finder')
    async def reset_style(user: Annotated[dict, Depends(identity)]):
        await db(user, 'style_finder_profiles', 'DELETE')
        return {'reset':True}

    return router
