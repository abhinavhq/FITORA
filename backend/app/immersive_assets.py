"""Asset intake boundary. Passing this contract is not renderer/device certification."""
import hashlib
import json
import struct
from pathlib import Path
from typing import Literal
from pydantic import BaseModel, ConfigDict, Field, model_validator

class ImmersiveAsset(BaseModel):
    model_config=ConfigDict(extra='forbid')
    id: str=Field(pattern=r'^[a-z0-9_-]{1,80}$')
    version: int=Field(ge=1)
    kind: Literal['avatar','garment','environment']
    file: str=Field(min_length=1,max_length=240)
    sha256: str=Field(pattern=r'^[a-f0-9]{64}$')
    source: str=Field(min_length=1,max_length=500)
    license: str=Field(min_length=1,max_length=200)
    license_reference: str=Field(min_length=1,max_length=500)
    rig: str|None=None
    category: str|None=None
    body_presets: list[str]=Field(default_factory=list,max_length=20)
    layer: int=Field(default=0,ge=0,le=20)
    materials: list[str]=Field(default_factory=list,max_length=20)
    animations: list[str]=Field(default_factory=list,max_length=30)
    declared_triangles: int=Field(gt=0,le=150000)
    max_texture_dimension: int=Field(gt=0,le=4096)
    limitations: list[str]=Field(min_length=1,max_length=30)

    @model_validator(mode='after')
    def compatibility(self):
        if self.kind in ('avatar','garment') and (not self.rig or not self.body_presets):
            raise ValueError('Avatar and garment assets require an explicit rig and supported body presets')
        if self.kind=='garment' and not self.category:raise ValueError('Garments require a category')
        if not self.file.lower().endswith('.glb'):raise ValueError('Only packaged GLB assets are accepted at this boundary')
        return self

class AssetManifest(BaseModel):
    model_config=ConfigDict(extra='forbid')
    version: Literal[1]=1
    assets: list[ImmersiveAsset]=Field(default_factory=list,max_length=500)

    @model_validator(mode='after')
    def unique_ids(self):
        if len({a.id for a in self.assets})!=len(self.assets):raise ValueError('Duplicate asset identifier')
        return self

def validate_file(asset:ImmersiveAsset,root:Path):
    root=root.resolve();path=(root/asset.file).resolve()
    if not path.is_relative_to(root):raise ValueError('Asset path escapes its approved root')
    if path.stat().st_size>30*1024*1024:raise ValueError('Asset exceeds initial 30 MiB delivery budget')
    data=path.read_bytes()
    if hashlib.sha256(data).hexdigest()!=asset.sha256:raise ValueError('Asset hash mismatch')
    if len(data)<20:raise ValueError('Truncated GLB')
    magic,version,length=struct.unpack_from('<4sII',data)
    if magic!=b'glTF' or version!=2 or length!=len(data):raise ValueError('Invalid GLB envelope')
    size,kind=struct.unpack_from('<II',data,12)
    if kind!=0x4E4F534A or 20+size>len(data):raise ValueError('GLB JSON chunk is missing or truncated')
    doc=json.loads(data[20:20+size])
    if doc.get('asset',{}).get('version')!='2.0' or not doc.get('meshes'):raise ValueError('Renderable glTF 2.0 mesh data is required')
    for entry in doc.get('buffers',[])+doc.get('images',[]):
        if 'uri' in entry:raise ValueError('External asset references are not accepted; package data inside the GLB')
    return {'id':asset.id,'bytes':len(data),'status':'intake checks passed; geometry, rig, license and device review still required'}
