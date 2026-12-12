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


## Infinity host-engine measurements — 2026-12-07
Synthetic inventory benchmark under Flutter's Dart test runner, ten measured iterations after warm-up. The first implementation (24 candidates per role, repeated score/identity computation in sort) measured 652.684 ms median / 923.866 ms maximum for 100 items. Precomputing score/identity reduced that to 234.204 / 255.293 ms. A 16-per-role bound reduced a subsequent isolated run to 58.955 / 81.469 ms. The final full regression run measured 74.105 / 94.020 ms for 100-item experiments and 3.393 / 8.914 ms for search across 1,000 synthetic garments plus the guide index. Host load varies; these are medians/maxima, not Android p95 or frame-rate measurements. The candidate cap and ranking method are disclosed in the interface.

Run `flutter test test/creative_performance_test.dart` in mobile to reproduce. Release-browser and physical Android frame/memory/latency profiling are pending. No 60 FPS, VR frame-rate or image-delivery performance is inferred from these host timings.


## Intelligence workload boundaries — 11 December 2026

The Stylist reads at most 100 active wardrobe metadata records and caps each generator role at 12 candidates before constructing up to 3 cards. Server concurrency is bounded to four active model streams per process; deployments with multiple workers need shared rate/spending controls. Context/output/event bounds, connection/read timeouts, a 75-second stream deadline and transport cancellation limit work. These are implementation limits, not measured Android frame rates or latency guarantees. Model latency, proxy buffering, web download behavior and physical Android sharing need their stated integration checks. Existing host search/creative measurements above remain historical measurements of those workloads.

## Social Universe foundation host baseline — 12 December 2026

Windows/Python host, 100 synthetic garments cycling shirt/jeans/sneakers, one warm-up and ten generator samples: median **45.516 ms**, nearest-rank p95 **50.699 ms** (maximum of this small sample). `WindowBudget.admit` averaged **0.260 microseconds** across 10,000 calls on one synthetic peer. These are small host baselines, not improvement comparisons, statistical guarantees, HTTP throughput, target Android/iOS FPS, startup, memory or battery measurements. The runtime WebP asset optimization now totals 1,081,922 bytes; the original PNG section above is historical. Physical-device benchmarks remain required.
