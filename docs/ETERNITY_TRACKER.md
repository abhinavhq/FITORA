# Eternity implementation tracker

Updated 15 December 2026. The [full brief](ETERNITY_BRIEF.md) is an ongoing master roadmap, not a completed release. [Acceptance criteria](ETERNITY_ACCEPTANCE_CRITERIA.md) and [design rules](ETERNITY_DESIGN_SYSTEM.md) apply to this milestone. All earlier trackers remain authoritative for their existing features and external gates.

## Repository audit and verified baseline

Reviewed the Flutter core/design/features boundaries, all feature entry points, local persistence and workspace keys, seven Supabase migrations, backend endpoints/provider adapters, existing tests, asset manifests, CI and release/privacy/performance documentation. Existing architecture, 79 guides, 148 categories, 34 themes and guest functionality are preserved. Fresh baseline on 15 December: **121 Flutter tests and 64 backend tests passed**. Earlier native build evidence is [Ascension CI](https://github.com/abhinavhq/FITORA/actions/runs/49136209926). It is historical evidence, not live auth, device or production validation.

The source registry previously indexed only headings/bullets, used exact text matching and left all source entries planned. The revised generator includes prose and explicit semantic umbrella aliases, preserves every occurrence's wording/location, validates evidence paths, supports all eight requested status labels and leaves unmapped requirements planned. Shared families consolidate Companion/Muse, Camera/Lens/Vision, World/Dreamscape/Multiverse/Sanctuary, Play/Gameverse, Atmosphere/Aura, AI/Intelligence, Cinema/Motion and Creator OS/FITORA OS. These mappings establish shared boundaries; they do not deliver unimplemented subfeatures. Full individual reconciliation remains open.

## Phase 1 — local recovery and conflict protection

Implemented **Settings → Project Backup**, a dependency-free manual archive for saved Magazine editions (including revisions), Digital Closet layout and Style Signature. It deliberately addresses an existing recovery gap rather than introducing a disconnected first feature from the new roadmap.

- Explicit export selection; typed schema validation; 2 MB UTF-8 envelope bound; canonical fields only. Sessions and arbitrary preferences are never copied. User writing, monograms and garment reference IDs are private content intentionally included in selected exports.
- Paste JSON or use an explicit clipboard action; review date, document counts and replacement scope; select exactly one document and confirm replacement. The existing project is not changed by parsing/review/cancel.
- Restore compares the exact reviewed local snapshot inside the shared write queue and checks initiating workspace. It never changes other modules, wardrobe records or server data. Corrupt source data is preserved on failed export; an explicitly reviewed replacement can repair a selected corrupt document.
- Closet restore increments the destination revision so old editors cannot overwrite it. Magazine stores reject stale local writers. Signature editors compare the applied snapshot before saving. These protections cover editors using the same running app/cache; independent tabs/processes are not coordinated.
- Each restore changes one preference document. No multi-document transaction, independent encryption, guaranteed OS power-loss durability, automatic backup or cloud sync is claimed. Export current projects first for an undo copy.

## Phase 3 — finish existing Signature integration

Magazine pages can explicitly stamp a snapshot of the applied Style Signature, update it from Profile or remove it. The snapshot travels with the page, saved revisions, editable JSON and project backups. It renders in actual PNG/PDF exports. Later Profile changes do not rewrite existing pages or historical revisions. Older pages remain unstamped and load without migration. This finishes the previously documented Magazine integration gap; camera/video/public identity integration remains planned.

## Files, dependencies and data

New: project backup domain/UI/tests, Signature integration tests, reviewed family manifest, Eternity brief/tracker/acceptance/design rules. Modified: Settings, controller Signature refresh, Magazine model/store/editor, Signature conflict guard, registry generator/tests, README and architecture/development status. No package, native permission, model download, backend endpoint or SQL migration is introduced. Existing schemas are extended only by an optional validated page Signature snapshot. Existing data is not bulk rewritten.

## Verification record

Fresh baseline: 121 Flutter / 64 backend tests passed. Final local regression: **135 Flutter tests and 69 backend tests passed**. Analyzer passed with no errors/warnings (informational notices remain). Both release web compilation/Wasm dry run and the final layout-fix rebuild passed. Registry drift and whitespace checks passed. Fourteen new Flutter tests cover actual export bytes, import review/cancel/confirm, real rendered stamp differences, revision snapshots, queued stale writes, workspace guards and corrupt-data preservation. Five additional backend cases validate registry semantic aliases, source coverage, status/evidence constraints and unsafe/ambiguous manifests.

The 390px/140% text-scale test exposed a restore-selector overflow; `isExpanded` and ellipsis fixed it and the focused suite passed afterward. Snapshot testing exposed a lazily initialized Signature guard; initialization now occurs at editor creation and comparison runs again inside the shared write queue. Actual Magazine capture inspection exposed inherited text decoration; the print canvas now defines its own default typography. The corrected [actual Flutter-rendered stamped page](screenshots/eternity-magazine-stamp.png) was inspected with bundled fonts; it is widget-render evidence, not a photograph or a physical-device screenshot.

Browser review of the final web build covered the actual Settings entry, desktop and 390px backup layout, disposable guest JSON review, confirmation, successful restore UI state and export handoff feedback; captured console warnings/errors were empty. The sandbox preview initially timed out; the host-local preview worked without changing firewall/security settings. A browser-tool download-event timeout prevented verifying the downloaded file on disk, so this milestone claims actual export bytes in tests and browser handoff feedback, not completed disk-download verification. For commit `daf9992`, [GitHub Actions](https://github.com/abhinavhq/FITORA/actions/runs/49570693014) completed the mobile and backend jobs successfully: 135 Flutter tests, 69 backend tests, Android debug APK, unsigned-release rejection and release web build. The iOS job remained queued without a runner at the last check; the earlier feature run also remained queued for iOS. Consequently this milestone has no new successful iOS build result. The historical Ascension iOS result does not substitute for this pending gate. The private-service validator returned blocked because the test configuration file is missing/invalid; no credentials or live RLS claims were substituted. No FPS, battery, AI quality, security certification or production-readiness score is claimed. Automated workspace/queue tests are local behavior checks, not live two-account RLS evidence.

## Consolidated next phases and blockers

| Phase | Current state / exact next gate |
|---|---|
| Production foundation | Local recovery improved; actual Supabase test project/public key/two confirmed test accounts needed for [private-service verification](PRIVATE_SERVICE_VERIFICATION.md); SMTP/recovery/deletion, full document isolation, backup/retention and device profiling remain open |
| Social | Public/private profiles, feed, posting, follows, comments, messages, communities and moderation remain planned; no fake activity is seeded |
| Identity | Local Signature/Profile/Magazine implemented; Passport, Aura, cards and constellation remain planned |
| Vision / AI | Existing photo acquisition and real configurable recognition/streaming adapters preserved; segmentation, live preview/search, new evaluated agents/models and live provider evidence remain open |
| Virtual try-on | Blocked by compatible licensed model, consented image-job pipeline, compute, evaluation images/metrics and actual-device quality checks |
| Avatar / Muse | Shared future character system; no licensed rig/garment catalog, renderer, voice pipeline or visemes available |
| Sanctuary | Functional 2D apartment, placement and links to actual projects remain planned; Closet is still 2D organization, not a room renderer |
| Social 2.0 | Relay, collaboration, mentorship and shared environments need foundational authorization/moderation first |
| Motion / Pro | One future timeline/rendering system; no GIF/video/cloth simulation/CAD claims. Licensed audio and compatible processing/rigs are required |
| Atlas / Circular | Sourced culture/history content, Passport, repair/upcycling/resale tools remain planned; existing care/wear data preserved |
| Gameverse | Games/progression remain planned; fictional finances must stay separate from commerce |
| Immersive | Licensed assets, renderer, capability checks, devices and performance evidence needed for genuine 3D/AR/VR |
| FITORA OS | Native widgets, calendar, browser extension and plugin sandbox remain planned with least-privilege platform contracts |
| Marketplace | Requires licensing/moderation/delivery plus payments, tax/refund/fraud requirements; no checkout placeholders |
| Release | Physical Android/iOS review, security/accessibility audits, signing, monitoring, beta feedback and store compliance remain open |

Next unblocked implementation work includes a shared typed project inventory/resume boundary, accessible keyboard/large-text audit, and staged 2D Sanctuary links to actual saved projects. Cloud synchronization must be evaluated against configured development services, not simulated locally. Do not call Eternity complete after this milestone.
