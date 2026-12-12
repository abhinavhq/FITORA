# Device and immersive compatibility

Updated 2026-12-12. Flutter release preview is verified in a desktop browser; widget tests cover a 390px viewport at 140% text scale. The iOS 15+ Swift runner is now included, with an unsigned macOS CI build check. Physical Android/iPhone/iPad, camera, GPU/memory and headset tests are pending. Native builds are compilation evidence only. See the [production foundation](PRODUCTION_FOUNDATION.md) for signing and release gates.

| Experience | Current state | Required before enabling |
|---|---|---|
| Wardrobe, discovery, Style Finder, 2D Studio | Implemented | Runtime Flutter platform support; cloud configuration only for account services |
| Realistic avatar / genuine 3D dressing | Not implemented | Licensed rigged avatar + compatible garment assets, renderer integration, real device perf tests |
| Specialized virtual try-on | Not implemented | Provider-specific consent/upload/job/result/deletion integration and documented output limitations |
| AR placement | Not implemented | Runtime device certification/support check, permission handling, camera tracking and device tests |
| Headset VR | Not implemented | Genuine immersive session, input/controller support, locomotion comfort and headset tests |

A future model_viewer_plus adapter could display a real GLB in a WebView; that is a model viewer, not cloth simulation or headset VR. Its current capabilities are described by the [package](https://pub.dev/packages/model_viewer_plus). Evaluate native/engine rendering for rigged dressing before committing to it. The domain/renderer boundary is described in ARCHITECTURE.md.

ARCore support varies by certified model; check [Google's device list](https://developers.google.com/ar/devices) and runtime support. WebXR requires feature detection and an appropriate secure context/device: [MDN WebXR](https://developer.mozilla.org/en-US/docs/Web/API/WebXR_Device_API). Android XR has separate development paths and hardware requirements: [Android XR](https://developer.android.com/develop/xr). No universal AR/VR compatibility claim is made. Always retain the usable 2D Studio fallback.
