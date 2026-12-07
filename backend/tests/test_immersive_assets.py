import hashlib
from pathlib import Path
import pytest
from pydantic import ValidationError
from app.immersive_assets import AssetManifest,ImmersiveAsset,validate_file

def asset(**overrides):
    data=dict(id='candidate',version=1,kind='garment',file='candidate.glb',sha256='0'*64,source='Test fixture',license='Test-only',license_reference='Not distributable',rig='test-rig',category='shirt',body_presets=['test-body'],declared_triangles=100,max_texture_dimension=512,limitations=['Test fixture; not approved for rendering'])
    return ImmersiveAsset(**(data|overrides))

def test_no_assets_does_not_imply_render_support():
    assert AssetManifest().assets==[]
    with pytest.raises(ValidationError):asset(rig=None)
    with pytest.raises(ValidationError):asset(declared_triangles=500000)
    with pytest.raises(ValidationError):AssetManifest(assets=[asset(),asset()])

def test_asset_intake_rejects_path_escape_hash_mismatch_and_fake_glb(tmp_path):
    with pytest.raises(ValueError,match='escapes'):validate_file(asset(file='../outside.glb'),tmp_path)
    data=b'not a real model';(tmp_path/'candidate.glb').write_bytes(data)
    with pytest.raises(ValueError,match='hash'):validate_file(asset(),tmp_path)
    with pytest.raises(ValueError,match='Truncated'):validate_file(asset(sha256=hashlib.sha256(data).hexdigest()),tmp_path)
