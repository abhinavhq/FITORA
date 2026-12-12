# FITORA asset manifest

| Asset | Source / rights | Representation |
|---|---|---|
| FITORA ribbon mark and wordmark | Original code and composition created for this project | Vector brand symbol |
| Guest shirts, trousers, footwear, bags and jackets | Original Flutter CustomPainter geometry in `mobile/lib/design/garment_art.dart` | Stylized 2D illustrations, not product photographs or 3D models |
| Theme palettes and editorial compositions | Original project design | Application interface |
| Playfair Display | Google Fonts / SIL Open Font License, bundled Playfair-OFL.txt | Offline editorial typography |
| Manrope | Google Fonts / SIL Open Font License, bundled Manrope-OFL.txt | Offline functional typography |
| User clothing photographs | Uploaded by the user, private Storage | Actual garment imagery; no training authorization implied |

No merchant catalogs, avatar rigs, Rive/Lottie files or 3D assets have been bundled. The new photographic assets below supersede the original illustration-only guest presentation. Do not imply representative illustration is an exact replica or physical fit preview. Future assets must include origin, license, attribution, file hash, triangle count, texture sizes and Android performance results before shipping.

Font sources: https://github.com/google/fonts/tree/main/ofl/playfairdisplay and https://github.com/google/fonts/tree/main/ofl/manrope . The binaries are unmodified and their licenses ship with the app.


## Living Fashion photographs
`mobile/assets/living/` contains 12 original PNG outputs from the built-in image_gen tool, generated 2026-12-07: editorial-{quiet,street,coastal,vintage}.png and garment-{oxford,trousers,sneakers,knit,jeans,jacket,bag,tee}.png. They are AI-generated fictional editorial/sample imagery, not licensed merchant inventory, actual user garments or evidence of physical fit. No third-party brand/person identity was requested. Original outputs were copied unchanged; Flutter performs display cropping. Generation mode, exact prompts and final file paths are recorded in [LIVING_IMAGE_PROMPTS.json](docs/LIVING_IMAGE_PROMPTS.json). No claim of exclusivity or cleared commercial rights is made. Before commercial release review output rights and branding/likeness; rigged 3D assets require their own provenance.


## Infinity additions
No new raster/merchant/3D content is introduced. The existing original AI-generated editorials and sample images are reused with explicit source/ownership labels in moodboards and experiments. Actual before/after and creative-browser screenshots are saved under docs/screenshots/infinity-*.jpg. The future 3D manifest is empty; typed metadata and file-intake checks are architecture, not distributed models or a working renderer. Independent license/geometry/rig/device review is still required.


## Cozy interface illustrations and motion
`mobile/lib/design/cozy_illustrations.dart` adds original code-drawn decorative illustrations, backdrops and ambient effects. They are 2D interface decoration, not realistic garment replicas, avatar models or 3D scenes. Existing AI-generated sample/editorial photos retain their source labels. No additional third-party model or image download is bundled by this update.


## Garment Creator concept templates — 12 December 2026

The tee, hoodie, dress and trouser illustrations are original procedural Flutter canvas paths implemented in `mobile/lib/features/garment_creator.dart`. Patterns and lettering are rendered from user controls using existing bundled fonts. They are 2D concepts, with no downloaded textures, proprietary silhouettes, sewing-pattern claim or compatible 3D garment assets.
