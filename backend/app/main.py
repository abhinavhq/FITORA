import base64
import io
import os
import time
from uuid import uuid4
from typing import Annotated
import httpx
from fastapi import FastAPI, Depends, HTTPException, UploadFile
from .runtime import lifespan, service_client, log_request, public_key, https_endpoint
from .request_guard import RequestGuard
from fastapi.responses import JSONResponse
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from pydantic import BaseModel, Field
from PIL import Image, UnidentifiedImageError
from .engine import generate
from .availability import ready_inventory
from .ai import VisionProvider
from .studio import studio_router
from .style_finder import style_finder_router
from .creative import creative_router
from .lifestyle import lifestyle_router
from fastapi.middleware.cors import CORSMiddleware

production = os.getenv('FITORA_ENV', 'development') == 'production'
app = FastAPI(title='FITORA', version='0.4.0', lifespan=lifespan,
              docs_url=None if production else '/docs', redoc_url=None if production else '/redoc',
              openapi_url=None if production else '/openapi.json')
app.add_middleware(RequestGuard)
app.add_middleware(CORSMiddleware, allow_origins=os.getenv('CORS_ORIGINS', 'http://127.0.0.1:5173,http://localhost:5173').split(','),
                   allow_methods=['GET', 'POST', 'PUT', 'PATCH', 'DELETE'], allow_headers=['Authorization', 'Content-Type'],
                   expose_headers=['X-Request-ID', 'Retry-After'])
bearer = HTTPBearer(auto_error=False)

@app.middleware('http')
async def request_id(request, call_next):
    request.state.request_id = str(uuid4())
    started = time.perf_counter()
    try:
        response = await call_next(request)
    except Exception:
        log_request(request, 500, started)
        return JSONResponse(status_code=500, content={'detail': 'Unexpected server error. Please retry.', 'request_id': request.state.request_id}, headers={'X-Request-ID':request.state.request_id,'X-Content-Type-Options':'nosniff','Cache-Control':'no-store'})
    response.headers['X-Request-ID'] = request.state.request_id
    response.headers['X-Content-Type-Options'] = 'nosniff'
    if request.url.path.startswith('/api/'):
        response.headers['Cache-Control'] = 'no-store'
    log_request(request, response.status_code, started)
    return response

@app.get('/ready')
async def ready():
    supabase = https_endpoint(os.getenv('SUPABASE_URL', '')) and public_key(os.getenv('SUPABASE_ANON_KEY', ''))
    ai_enabled = os.getenv('AI_ENABLED', 'false').lower() == 'true'
    ai = not ai_enabled or bool(os.getenv('AI_API_KEY') and os.getenv('AI_MODEL'))
    return JSONResponse(status_code=200 if supabase and ai else 503, content={
        'status': 'ready' if supabase and ai else 'degraded',
        'checks': {'supabase_configuration': supabase, 'enabled_ai_configuration': ai},
        'verification': 'configuration_only',
    })


def config():
    url, key = os.getenv('SUPABASE_URL'), os.getenv('SUPABASE_ANON_KEY')
    if not url or not key:
        raise HTTPException(503, 'Supabase is not configured')
    return url.rstrip('/'), key

async def identity(credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer)]):
    if credentials is None:
        raise HTTPException(401, 'Sign in to continue')
    url, key = config()
    async with service_client(app, timeout=10) as client:
        try:
            response = await client.get(url + '/auth/v1/user', headers={'apikey': key, 'Authorization': 'Bearer ' + credentials.credentials})
            if response.status_code != 200:
                raise HTTPException(401, 'Session expired. Please sign in again')
            return {'id': response.json()['id'], 'token': credentials.credentials}
        except httpx.HTTPError:
            raise HTTPException(503, 'Authentication service unavailable')

User = Annotated[dict, Depends(identity)]

async def db(user, table, method='GET', data=None, query=None):
    url, key = config()
    async with service_client(app, timeout=15) as client:
        try:
            response = await client.request(method, url + '/rest/v1/' + table, params=query,
                headers={'apikey': key, 'Authorization': 'Bearer ' + user['token'], 'Prefer': 'return=representation'}, json=data)
            if response.status_code >= 400:
                raise HTTPException(502, 'Data operation failed; no success was recorded')
            return response.json() if response.content else None
        except httpx.HTTPError:
            raise HTTPException(503, 'Data service unavailable. Please retry')

class Clothing(BaseModel):
    name: str = Field(min_length=1, max_length=100)
    category: str = Field(min_length=1, max_length=80)
    color: str = Field(min_length=1, max_length=50)
    formality: int = Field(default=2, ge=1, le=5)
    favorite: bool = False
    archived: bool = False
    image_path: str | None = Field(default=None, max_length=200)

class Preferences(BaseModel):
    display_name: str = Field(default='', max_length=80)
    aesthetics: list[str] = Field(default_factory=list, max_length=10)
    colors: list[str] = Field(default_factory=list, max_length=15)
    occasions: list[str] = Field(default_factory=list, max_length=12)
    fits: list[str] = Field(default_factory=list, max_length=12)
    country: str = Field(default='IN', max_length=2)
    currency: str = Field(default='INR', max_length=3)
    onboarding_complete: bool = True

class GenerateRequest(BaseModel):
    occasion: str = Field(default='casual', pattern='^(casual|work|formal|interview|college|date|travel)$')

class SaveOutfit(BaseModel):
    name: str = Field(min_length=1, max_length=100)
    item_ids: list[str] = Field(min_length=1, max_length=12)

class AnalyzeRequest(BaseModel):
    image_path: str = Field(max_length=200)
    consent: bool

@app.get('/health')
async def health():
    return {'status': 'ok', 'version': '0.4.0'}

@app.get('/api/v1/profile')
async def profile(user: User):
    return await db(user, 'profiles', query={'id': 'eq.' + user['id']})

@app.put('/api/v1/profile')
async def update_profile(body: Preferences, user: User):
    return await db(user, 'rpc/save_profile', 'POST', {'preferences': body.model_dump()})

@app.get('/api/v1/wardrobe')
async def wardrobe(user: User, limit: int = 50, offset: int = 0):
    return await db(user, 'clothing_items', query={'order': 'created_at.desc', 'limit': str(max(1, min(limit, 100))), 'offset': str(max(0, offset))})

@app.post('/api/v1/wardrobe', status_code=201)
async def add_clothing(body: Clothing, user: User):
    if body.image_path and (not body.image_path.startswith(user['id'] + '/') or '..' in body.image_path):
        raise HTTPException(403, 'Image does not belong to this account')
    return await db(user, 'clothing_items', 'POST', {**body.model_dump(), 'user_id': user['id']})

@app.patch('/api/v1/wardrobe/{item_id}')
async def edit_clothing(item_id: str, body: Clothing, user: User):
    if body.image_path and (not body.image_path.startswith(user['id'] + '/') or '..' in body.image_path):
        raise HTTPException(403, 'Image does not belong to this account')
    return await db(user, 'clothing_items', 'PATCH', body.model_dump(), {'id': 'eq.' + item_id})

@app.delete('/api/v1/wardrobe/{item_id}')
async def delete_clothing(item_id: str, user: User):
    rows = await db(user, 'clothing_items', query={'id': 'eq.' + item_id})
    if rows and rows[0].get('image_path'):
        await remove_images(user, [rows[0]['image_path']])
    return await db(user, 'clothing_items', 'DELETE', query={'id': 'eq.' + item_id})

@app.post('/api/v1/outfits/generate')
async def generate_outfits(body: GenerateRequest, user: User):
    items = await db(user, 'clothing_items', query={'archived': 'eq.false', 'limit': '300'})
    items = await ready_inventory(db, user, items)
    outfits = generate(items, body.occasion)
    return {'outfits': outfits, 'message': '' if outfits else 'Add a top, bottom and shoes, or a one-piece and shoes, marked ready to wear. Laundry, drying, repair and archived pieces are excluded.'}

@app.get('/api/v1/outfits')
async def outfits(user: User):
    return await db(user, 'outfits', query={'select': '*,outfit_items(clothing_id)', 'order': 'created_at.desc', 'limit': '100'})

@app.post('/api/v1/outfits', status_code=201)
async def save_outfit(body: SaveOutfit, user: User):
    return await db(user, 'rpc/save_outfit', 'POST', {'outfit_name': body.name, 'clothing_ids': body.item_ids})

@app.post('/api/v1/images', status_code=201)
async def upload_image(file: UploadFile, user: User):
    raw = await file.read(8 * 1024 * 1024 + 1)
    if len(raw) > 8 * 1024 * 1024:
        raise HTTPException(413, 'Image must be smaller than 8 MB')
    try:
        Image.MAX_IMAGE_PIXELS = 20_000_000
        with Image.open(io.BytesIO(raw)) as image:
            if image.format not in {'JPEG', 'PNG', 'WEBP'}:
                raise ValueError()
            image.thumbnail((1600, 1600))
            output = io.BytesIO()
            image.convert('RGB').save(output, format='JPEG', quality=85)
    except (UnidentifiedImageError, ValueError, OSError, Image.DecompressionBombError):
        raise HTTPException(422, 'Upload a valid JPEG, PNG or WebP photograph')
    path = user['id'] + '/' + str(uuid4()) + '.jpg'
    url, key = config()
    try:
        async with service_client(app, timeout=30) as client:
            response = await client.post(url + '/storage/v1/object/wardrobe/' + path,
                headers={'apikey': key, 'Authorization': 'Bearer ' + user['token'], 'Content-Type': 'image/jpeg'}, content=output.getvalue())
            if response.status_code >= 400:
                raise HTTPException(503, 'Image upload failed. Please retry')
    except httpx.HTTPError:
        raise HTTPException(503, 'Image upload failed. Please retry')
    return {'image_path': path}

async def analyze(body, user, fit=False):
    if not body.consent:
        raise HTTPException(422, 'Consent is required before external AI processing')
    if not body.image_path.startswith(user['id'] + '/') or '..' in body.image_path:
        raise HTTPException(403, 'Image does not belong to this account')
    if os.getenv('AI_ENABLED', 'false').lower() != 'true' or not os.getenv('AI_API_KEY') or not os.getenv('AI_MODEL'):
        raise HTTPException(503, 'AI is not configured. You can add clothing manually')
    # Atomic database reservation; failed requests still consume a slot to prevent abuse.
    await db(user, 'rpc/reserve_ai_usage', 'POST', {'daily_limit': int(os.getenv('AI_DAILY_LIMIT', '5'))})
    url, key = config()
    try:
        async with service_client(app, timeout=15) as client:
            response = await client.get(url + '/storage/v1/object/authenticated/wardrobe/' + body.image_path,
                headers={'apikey': key, 'Authorization': 'Bearer ' + user['token']})
            response.raise_for_status()
        data_url = 'data:image/jpeg;base64,' + base64.b64encode(response.content).decode()
        result = await VisionProvider().analyze(data_url, fit)
        if fit:
            await db(user, 'fit_checks', 'POST', {'user_id': user['id'], 'feedback': result})
        return result
    except (httpx.HTTPError, RuntimeError, ValueError, KeyError):
        raise HTTPException(503, 'AI analysis unavailable. Your wardrobe is still available')

@app.post('/api/v1/analyze')
async def recognize(body: AnalyzeRequest, user: User):
    return await analyze(body, user)

@app.post('/api/v1/fit-check')
async def fit_check(body: AnalyzeRequest, user: User):
    return await analyze(body, user, True)

async def remove_images(user, paths):
    if any(not path.startswith(user['id'] + '/') or '..' in path for path in paths):
        raise HTTPException(403, 'Image does not belong to this account')
    url, key = config()
    try:
        async with service_client(app, timeout=20) as client:
            response = await client.request('DELETE', url + '/storage/v1/object/wardrobe',
                headers={'apikey': key, 'Authorization': 'Bearer ' + user['token']}, json={'prefixes': paths})
            response.raise_for_status()
    except httpx.HTTPError:
        raise HTTPException(503, 'Image deletion failed. Please retry')

@app.delete('/api/v1/images')
async def delete_image(body: AnalyzeRequest, user: User):
    await remove_images(user, [body.image_path])
    return {'deleted': True}

@app.get('/api/v1/fit-check')
async def fit_history(user: User):
    return await db(user, 'fit_checks', query={'order': 'created_at.desc', 'limit': '100'})

@app.delete('/api/v1/fit-check/{check_id}')
async def delete_fit_check(check_id: str, user: User):
    return await db(user, 'fit_checks', 'DELETE', query={'id': 'eq.' + check_id})

@app.delete('/api/v1/outfits/{outfit_id}')
async def delete_outfit(outfit_id: str, user: User):
    return await db(user, 'outfits', 'DELETE', query={'id': 'eq.' + outfit_id})

@app.get('/api/v1/privacy/export')
async def export_data(user: User):
    # Database function aggregates all rows so the normal page cap cannot truncate exports.
    return await db(user, 'rpc/export_my_data', 'POST', {})

@app.post('/api/v1/images/signed-url', tags=['Private images'])
async def signed_image(body: AnalyzeRequest, user: User):
    if not body.image_path.startswith(user['id'] + '/') or '..' in body.image_path:
        raise HTTPException(403, 'Image does not belong to this account')
    url, key = config()
    try:
        async with service_client(app, timeout=15) as client:
            response = await client.post(url + '/storage/v1/object/sign/wardrobe/' + body.image_path,
                headers={'apikey': key, 'Authorization': 'Bearer ' + user['token']}, json={'expiresIn': 300})
            response.raise_for_status()
            signed = response.json()['signedURL']
            if not signed.startswith('/object/sign/'):
                raise ValueError('Unexpected storage URL')
            return {'url': url + '/storage/v1' + signed, 'expires_in': 300}
    except (httpx.HTTPError, ValueError, KeyError):
        raise HTTPException(503, 'Private photograph could not be loaded. Please retry')

app.include_router(studio_router(identity, db))
app.include_router(style_finder_router(identity, db))

app.include_router(creative_router(identity, db))

app.include_router(lifestyle_router(identity, db))

from .stylist import stylist_router
from .intelligence import intelligence_router
app.include_router(stylist_router(identity, db))
app.include_router(intelligence_router(identity, db))

from .atelier import atelier_router
app.include_router(atelier_router(identity, db))
