"""Explicit memory, conversation history and user-saved DNA moments. No inferred traits."""
from datetime import datetime
from typing import Annotated, Literal
from fastapi import APIRouter, Depends
from pydantic import BaseModel, ConfigDict, Field, model_validator


class Strict(BaseModel):
    model_config = ConfigDict(extra='forbid')


class Turn(Strict):
    role: Literal['user', 'assistant']
    content: str = Field(min_length=1, max_length=8000)
    complete: bool = True


class Conversation(Strict):
    id: str = Field(min_length=1, max_length=80, pattern=r'^[a-zA-Z0-9_-]+$')
    title: str = Field(min_length=1, max_length=80)
    updated: datetime
    messages: list[Turn] = Field(max_length=40)


class Moment(Strict):
    sources: dict[str, bool] = Field(default_factory=dict, max_length=3)
    date: datetime
    label: str = Field(min_length=1, max_length=60)
    styles: dict[str, int] = Field(max_length=100)
    colors: list[str] = Field(max_length=15)
    pieces: int = Field(ge=0, le=10000)
    saved_looks: int = Field(ge=0, le=10000)
    wear_days: int = Field(ge=0, le=10000)

    @model_validator(mode='after')
    def bounded_styles(self):
        if set(self.sources) - {'profile', 'finder', 'wardrobe'}:
            raise ValueError('Unknown source')
        if any(not 0 < len(k) <= 80 or not 0 < v <= 10000 for k, v in self.styles.items()):
            raise ValueError('Invalid style score')
        if any(len(c) > 50 for c in self.colors):
            raise ValueError('Invalid palette')
        return self


class IntelligenceDocument(Strict):
    memory: str = Field(default='', max_length=800)
    persona: Literal['warm', 'editorial', 'practical'] = 'warm'
    language: Literal['auto', 'en', 'hi', 'ja', 'ko'] = 'auto'
    memory_enabled: bool = False
    include_profile: bool = True
    include_finder: bool = True
    include_wardrobe: bool = True
    conversations: list[Conversation] = Field(default_factory=list, max_length=10)
    moments: list[Moment] = Field(default_factory=list, max_length=12)

    @model_validator(mode='after')
    def unique_conversations(self):
        if len({c.id for c in self.conversations}) != len(self.conversations):
            raise ValueError('Duplicate conversation')
        if len(self.model_dump_json().encode()) > 900000:
            raise ValueError('Workspace is too large; export and remove old conversations')
        return self


class Submission(Strict):
    document: IntelligenceDocument


def intelligence_router(identity, db):
    router = APIRouter(prefix='/api/v1/intelligence', tags=['Fashion DNA and memory'])

    @router.get('')
    async def get(user: Annotated[dict, Depends(identity)]):
        rows = await db(user, 'intelligence_workspaces', query={'limit': '1'})
        return {'document': rows[0]['document'] if rows else IntelligenceDocument().model_dump(mode='json')}

    @router.put('')
    async def put(body: Submission, user: Annotated[dict, Depends(identity)]):
        document = body.document.model_dump(mode='json')
        await db(user, 'rpc/save_intelligence_workspace', 'POST', {'intelligence_document': document})
        return {'document': document}

    return router
