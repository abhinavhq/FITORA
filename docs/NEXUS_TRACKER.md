# Nexus implementation tracker

Updated 15 December 2026. The [full brief](NEXUS_BRIEF.md) remains an ongoing consolidated roadmap. This milestone extends existing recovery and project continuation rather than adding disconnected Genesis/Spatial placeholder screens. See [acceptance](NEXUS_ACCEPTANCE_CRITERIA.md), [design](NEXUS_DESIGN_SYSTEM.md) and [architecture](NEXUS_ARCHITECTURE.md).

## Audit and baseline

Reviewed Flutter core/design/features, existing domain models, actual editor entry points, controller workspace/cache behavior, backend architecture/provider boundaries, seven SQL migrations, assets, tests, CI and prior architecture/security/device/roadmap documents. The frontend/backend foundation, all existing features, 79 guides, 148 categories and 34 themes are preserved. Fresh baseline: **135 Flutter tests and 69 backend tests passed**. All three jobs in the [Eternity CI run](https://github.com/abhinavhq/FITORA/actions/runs/49570693014) have now succeeded, including the previously pending unsigned iOS build. That is compile/test evidence, not physical-device or live-service verification.

## Implemented: shared Project Library

- Entry points in Create hub and universal search. The primary navigation remains unchanged.
- Indexes actual Magazine editions, saved garment designs, current garment design draft, moodboards, nonempty current outfit canvas, saved Closet layout and saved Style Signature. No fake projects, timestamps, popularity or recency ranking.
- Multiword case-insensitive search, project-type filters, stable alphabetical ordering, collision-safe kind/ID keys, and batches of 20 visible results. The index uses loaded domain records and bounded local documents; this is not remote pagination or large-dataset performance evidence.
- Each row opens the existing editor with the actual project ID/current document. Opening an edition does not duplicate it; Magazine autosave persists edits to the same edition. Other editors retain their existing autosave/draft rules. Opening a saved garment concept and editing it can replace the working design draft under those existing rules.
- Reloads local sources on Refresh and when returning from an editor. Corrupt Magazine/Closet/Signature data produces a module-specific warning while other projects remain accessible; source data is not overwritten.
- Captures the initiating workspace, hides its contents when workspace changes and re-resolves IDs before opening. The moodboard sheet now also hides old content and rejects saves after workspace changes. This is local scope protection, not live RLS evidence.

## Implemented: archive integrity and compatibility

New Project Backup exports use version 2 with a manifest containing each selected module's canonical UTF-8 byte count and SHA-256 checksum. Stable key ordering and typed canonicalization make verification independent of whitespace/key order. Valid-content tampering, missing/extra manifest entries and unsupported formats fail before restore review. Bounds, explicit review/confirmation, single-document replacement and stale-write protections remain.

Version 1 archives remain readable and are explicitly labeled as lacking checksums. Re-export upgrades them to version 2. The review distinguishes checksum-verified content from legacy content.

Checksums detect accidental changes to the validated project content. They do not authenticate the creator or metadata, prevent malicious recomputation, encrypt private text, or establish complete account backup. Unknown document fields stripped by canonical validators are not covered. Coverage remains Magazine/Closet/Signature only; no cloud synchronization or additional data category is silently introduced. Optional authenticated encryption and expanded archive coverage remain planned.

## Changes and dependencies

New: typed project index/search, library UI, library and archive-integrity tests, five Nexus documents. Modified: Create hub/search, moodboard scope guard, Project Backup model/review, registry generator/family manifest, README and architecture/development status. No backend endpoint, SQL migration, native permission, renderer or AI adapter is added.

The already locked `crypto` **3.0.8** package is promoted from transitive to direct dependency for its SHA-256 implementation. Its local license is BSD-style with redistribution conditions; no new package version or package download is introduced by the offline resolution. Uses pure Dart for existing Android/iOS/web targets. No handwritten hash, encryption algorithm or unsupported security claim is added. Physical-device resource consumption remains unmeasured.

## Verification and current limits

Baseline passed. Focused tests verify content integrity/legacy upgrade, search/filter semantics, cross-kind identifier collisions, corrupt-module preservation, batching, actual Magazine navigation/edit/save, and 390px/140% text with account-change hiding in a real moodboard sheet. Final local regression: **149 Flutter tests and 69 backend tests passed**. Static analysis passed with no errors/warnings; informational notices remain. Release web compiled successfully, including the final route integration with FITORA's reduced-motion-aware transitions. Registry drift and whitespace checks passed. Fourteen new Flutter tests cover archive integrity and real continuation workflows. No backend contract or migration changed.

The [actual Flutter Project Library capture](screenshots/nexus-project-library.png) uses the production widget with bundled fonts and labeled test records, not a design mockup or personal account data. Browser review of the release build covered the universal-search entry, honest empty state, creating/saving a real disposable edition, indexing it, and resuming that same editor at desktop and 390px widths. Captured console warnings/errors were empty. The widget suite separately verifies 390px/140% text and account-change hiding. A screenshot refinement removed the test-only debug banner; singular page/project labels were corrected after browser review. No physical-device screen-reader or performance certification is inferred.

The private-service validator still reports missing/invalid test configuration. No real credentials, RLS success, provider result or measured FPS/battery/latency benchmark is claimed. [Nexus CI](https://github.com/abhinavhq/FITORA/actions/runs/49578401577) for feature commit `fe50474` passed its mobile and backend jobs: 149 Flutter tests, 69 backend tests, Android debug APK, unsigned-release rejection and release web. The iOS job remained queued without a runner at the last check; current Nexus iOS compilation is therefore pending. The successful historical Eternity iOS build is not substituted for this result.

The first interaction tests exposed a background progress animation while awaiting editor closure; it was removed. Magazine autosave tests wait for the actual existing 500ms debounce. Backup review tests re-find controls after dialog focus restoration. No acceptance criterion is weakened.

## Consolidated roadmap and continuation

The [seven-brief registry](MASTER_FEATURE_REGISTRY.md) preserves all prior requirements and reviewed shared families. Nexus Cortex uses the existing AI provider boundary; Persona shares identity; Rewind shares archival services; Genesis/Atelier Pro share design; Fabricverse shares materials; Pulse/Collective share social authorization; Spatial shares environment systems; Dreams shares appropriate game/narrative infrastructure; Experience Engine shares personalization; Portal shares integration boundaries. These relationships do not imply new AI, collaboration, avatars, games or external integrations are implemented.

Phase 1 remains open: configure a disposable Supabase test project/public key/two confirmed accounts in ignored `integration.local.json` per [private-service instructions](PRIVATE_SERVICE_VERIFICATION.md), apply all seven migrations and verify live auth/RLS/storage/document ownership, export/deletion and recovery. No usable test configuration has been supplied. Physical Android/iOS devices, signing/store credentials and production review remain required. Never commit secret configuration or personal exports.

Next unblocked work: expand typed archive coverage with per-category validation/privacy review; add authenticated archive encryption using a reviewed cross-platform cryptographic implementation; test command navigation and project linking; strengthen conflict recovery. Follow with configured live-service checks. Social/moderation, evaluated generative/try-on models, licensed characters/assets/voices, genuine 3D/AR/VR, commercial services and device integrations remain unfinished with their prior gates intact. Nexus is not complete.
