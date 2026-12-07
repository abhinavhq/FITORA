"""Validate the future renderer's local asset intake contract without enabling a fake renderer."""
import json
import sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'backend'))
from app.immersive_assets import AssetManifest,validate_file

def main():
    source=ROOT/'immersive/asset_manifest.json'
    manifest=AssetManifest.model_validate_json(source.read_text(encoding='utf-8'))
    results=[validate_file(asset,source.parent) for asset in manifest.assets]
    print(json.dumps({'metadata_contract_passed':len(results),'assets':results,'rendering_available':False}))
    if not results:print('No licensed compatible 3D assets are bundled. 3D, avatar dressing, AR and VR remain unavailable.')

if __name__=='__main__':main()
