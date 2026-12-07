# Future renderer asset boundary

No compatible 3D assets are bundled and no renderer is enabled. `asset_manifest.json` is intentionally empty, not a sample boutique or avatar.

`backend/app/immersive_assets.py` defines metadata required for future intake: unique versioned ID, packaged GLB file, hash, source/license reference, category, rig/body compatibility for avatars and garments, layer, material/animation names, declared complexity, texture bound and limitations. The validator rejects paths outside the approved local asset root, mismatched hashes, oversized/truncated files, invalid GLB envelopes and unpackaged external references.

Run `python tools/validate_immersive_assets.py`. These intake checks do not verify the license claim, actual triangle/texture counts, geometry quality, skinning or garment fit. Add an official glTF validator, independent provenance review, rig/body compatibility evaluation, LODs and actual Android renderer/device profiling before distributing any asset. No downloaded asset is trusted solely because its metadata validates.

The mobile UI/business logic retains clothing IDs and scene intents; a future adapter owns loading, camera/input, render quality and release/disposal. Avatar/garment systems, specialized try-on jobs, camera AR and immersive headset sessions remain separate integrations. The first supported vertical slice must select a real garment, dress a compatible rig, move the camera, recover from an asset failure and return to the existing 2D Studio without losing its draft. No fake success endpoint or unavailable-mode button is introduced.
