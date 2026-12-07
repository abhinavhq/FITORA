# FITORA 3.0 performance verification

This milestone has functional verification, not a physical-device performance certification.

- Local Flutter SDK: stable 3.50.2 / Dart 3.14.2. Release web compilation succeeds. Wasm compatibility dry run passed on the first full build; the preview ships JavaScript/CanvasKit, not a claim of Wasm runtime verification.
- The first full browser build compiled in 139.4 seconds; the font update build compiled in 99.9 seconds on this development machine. These are build times, not application latency.
- Browser review confirmed actual user-facing rendering, tab changes, Studio entry and theme preview. No console errors were observed during that review.
- Rendering remains 2D Flutter canvas. No concurrent 3D scenes, model downloads or generative inference are used in guest mode.
- Typed immutable canvas pieces, a forty-step history limit, thirty-piece server document limit, downscaled photo uploads and debounced draft writes constrain resource use. Native sharing writes temporary files through the platform plugin; mobile cache cleanup requires beta review.
- Phone layout at 390 logical pixels and 140% text scaling is widget-tested. This is not a substitute for real Android accessibility and performance testing.

Before beta: measure p50/p95 frame build/raster times on a physical mid-range Android device using Flutter DevTools, startup to interactive, image decode memory, 100-item wardrobe scrolling, offline recovery and upload latency. Set a device-specific baseline before claiming 60 FPS. Before any 3D activation, record asset triangles, texture memory, load time, camera interaction frame times, thermal behavior and 2D fallback.


## Living Fashion measurement
The 12 original PNGs total 27,979,732 bytes (26.68 MiB). This is a known delivery-size limitation: files are original generation outputs, with no production image compression/thumbnail pipeline yet. Flutter requests screen images as used; the hero uses a bounded decode width. Release web compilation completed locally in 38.2 seconds for the first Living Fashion build. This is build duration, not runtime performance. No measured phone FPS, GPU memory, p95 load time or network-throttled benchmark is claimed. Before public release create optimized delivery variants, review visual fidelity, bound decoding for thumbnails, and profile low/mid-range Android devices. Genuine 3D needs separate LOD/texture/draw-call and sustained thermal budgets.
