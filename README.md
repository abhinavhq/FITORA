# FITORA INFINITY

## Nexus update — 15 December 2026

**Project Library** connects existing creative work: search/filter actual Magazine editions, garment designs and drafts, moodboards, the current outfit canvas, saved Closet layout and Style Signature. Resume their existing editors from **Create hub → Project Library** or universal search. Records are alphabetical, scoped to the active workspace and shown in batches; this does not add cloud sync or fake recency data.

**Project Backup version 2** adds per-document SHA-256 checksums and byte counts over canonical validated content. Corrupted content or invalid manifests are rejected before restore. Legacy version 1 remains readable with a clear no-checksum notice; re-export upgrades it. Checksums are not encryption, creator authentication or a complete account backup. Existing Magazine Signature snapshots, guest functionality and all earlier tools remain available.

Read the [Nexus tracker](docs/NEXUS_TRACKER.md), [acceptance criteria](docs/NEXUS_ACCEPTANCE_CRITERIA.md), [design rules](docs/NEXUS_DESIGN_SYSTEM.md), [architecture](docs/NEXUS_ARCHITECTURE.md) and [seven-brief registry](docs/MASTER_FEATURE_REGISTRY.md). The full roadmap remains unfinished. Live Supabase/model services, cross-device synchronization, physical devices, signing and store release remain separate gates.

Verification: **149 Flutter tests and 69 backend tests passed**; analyzer passed with informational notices, and release web compiled successfully. Browser review confirmed desktop/390px project discovery and resuming a real saved edition; the new scope guard passed a 140% text-scale widget flow. The previously pending [Eternity iOS job](https://github.com/abhinavhq/FITORA/actions/runs/49570693014) has succeeded; all three historical jobs passed. [Nexus CI](https://github.com/abhinavhq/FITORA/actions/runs/49578401577) for `fe50474` passed mobile/backend jobs, including Android debug and release web; **Nexus iOS remains queued and unverified**. Remaining gates are recorded in the tracker.

**Fashion Without Limits.**

Discover. Create. Connect. Play. Learn. Express. Evolve.

A fashion and lifestyle application built with Flutter, FastAPI and Supabase, with Android, iOS and web runners. Explore your style, organize a wardrobe and create outfits in an interactive 2D Studio. A clearly labeled guest workspace works without service credentials.

**Version:** 0.4.0+4 · **Status:** prerelease. Login, creative tools, outfit planning, wear insights and a dated Trend Radar are implemented. Android debug, unsigned iOS release and release web builds have passed CI; live service validation and the full social/immersive roadmap remain unfinished. See [development status](DEVELOPMENT_STATUS.md) and [quality acceptance criteria](QUALITY_ACCEPTANCE_CRITERIA.md).

![Actual FITORA application screenshot](docs/screenshots/infinity-after.jpg)

## What works today

| Experience | Available functionality |
|---|---|
| Today and Discover | Photographic editorials, 79 curated aesthetic guides, wardrobe highlights and working feature navigation |
| Find My Style | Five-stage discovery, like/pass/skip choices, colors, silhouettes, occasions and transparent preference shares |
| Wardrobe | Manual add/edit/delete, category suggestions, custom categories, search, favorites and archive; shared 148-category taxonomy |
| Digital Closet Twin | Lightweight 2D rails/shelves/cabinets, custom sections, drag/drop and accessible move controls, recorded care/wear filters, room palettes and local layout persistence |
| Studio | Drag, resize, rotate, layering, automatic arrangement, undo/redo, draft autosave, saved outfits and canvas PNG export |
| Universal search | Actual loaded clothing, saved outfits, guides, moodboards and fusions; filters, suggestions and recent searches |
| Fashion Roulette and Style Remix | Ready-to-wear inventory combinations, garment locks, occasion/style/color controls, explanations and guarded Studio handoff |
| Aesthetic Fusion | Name and save combinations of two or three curated styles, then try them in the lab |
| Moodboards | Create, edit and remove boards containing wardrobe references, editorial inspiration, notes and palettes |
| Create hub and Garment Creator | Four original 2D templates, shape/color/print/lettering controls, undo/redo, local draft cache, saved versions, duplication and PNG export |
| Everyday wardrobe | Capsules from owned garments, recorded laundry/care status, entered-price wishlist, style journal and recorded-data monthly/yearly recaps |
| Atmosphere Studio | Reversible typography/text-size/ambient-scene preview, low-power mode, navigation haptics, ordered Today shortcuts and validated JSON presets |
| FITORA Magazine | Optional snapshot Style Signature stamps, local editorial editions, three page compositions/palettes, wardrobe references, journal notes, autosave, undo/redo, six saved revisions, PNG/PDF export and editable JSON backup/import |
| Project Library | Search/filter actual creative projects and resume existing editors; workspace guards, alphabetic ordering and batches of 20 |
| Project Backup | Version 2 SHA-256 manifests, legacy version 1 compatibility, selected local Magazine/Closet/Signature JSON archives; validated review, confirmed single-document restore, workspace and stale-writer checks |
| Style Signature | Profile → Style Signature: monogram, frame/motif, bundled fonts, ink/accent, line weight, rotation, transparency, 40-step draft undo, optional profile emblem and PNG/SVG export |
| Fashion DNA | Explainable style points, selected palette, wardrobe composition, source controls, manual style moments and PNG card export |
| AI Stylist | Real provider streaming, explicit consent/memory, bounded history, tones/languages and inventory-to-Studio cards; live service verification pending |
| Planner and packing | Outfit dates, weekly/day filters, saved-look selection and combined packing lists |
| Wardrobe insights | Explicit wear logs with undo, wardrobe utilization and per-garment cost per wear from entered prices |
| Trend Radar | Dated 2027 research signals, inspectable sources and working wardrobe experiments |
| Personalization | 34 theme presets, personal accent, live preview/apply/cancel, system theme and reduced motion |
| Login interface | Visible Sign in entry, email/password login, account creation, password visibility and reset-email flow; guest access remains available |
| Configured services | Authentication, private wardrobe/photo storage, cloud documents, vision recognition, Fit Check and data export; live verification remains pending |

Roulette, Remix, search and Style Finder use explicit choices and deterministic rules, with **no AI inference calls**. They never invent owned clothing. Ranking uses recorded metadata and does not guarantee physical fit, fabric performance or weather suitability. Guest imagery is labeled as AI-generated sample/editorial content; it is not merchant inventory or evidence of ownership.

## Back up and restore local projects

1. Open **Profile → Atmosphere & settings → Project Backup**.
2. Select saved Magazine editions, Closet layout and/or Style Signature, then choose **Export selected projects**. Keep the downloaded/shared JSON file in a private location and confirm it was saved before relying on it.
3. To restore, open your backup file as text, paste its JSON into **Backup JSON**, then choose **Review backup**. Supported archives are limited to 2 MB. New version 2 files must pass their content checksum/byte-count checks; version 1 files are explicitly labeled as lacking checksums. These checks do not authenticate the creator or encrypt the file.
4. Review the date, document counts and replacement notice. Select one document, choose **Restore selected document**, and confirm. Export the current version first if you need an undo copy.
5. Reopen the relevant editor. If the project changed after review, review again before restoring.

Restore replaces one local document at a time, including its saved revisions; it does not merge projects or change server records. Close other tabs/editors first. Garment references require matching wardrobe records in the destination workspace. These archives exclude wardrobe records, photographs, outfit drafts, journals, AI conversations, account details and theme settings; they are not a complete account backup or automatic cloud sync.

To add a Signature to a Magazine page, open its editor and enable **Stamp my Style Signature**. **Update stamp from current Signature** explicitly refreshes the copy; turning the switch off removes it. Existing page stamps and revisions retain their original mark when Profile changes.

## Continue an existing project

Open **Create hub → Project Library**, or open universal search and choose **Project Library**. Search by title, project details or type; combine words and use the type filters. Select a result to resume its real editor. Magazine edits update the same edition; design editors retain their existing working-draft rules. Refresh rereads local sources, and returning from an editor updates the list.

Only loaded records and saved local documents in the active workspace appear. Empty or corrupt modules are identified without replacing saved data. The library does not claim a remote-complete index, recency ranking, cross-device sync or expanded backup coverage. Changing workspace hides the old library and open moodboard contents.

## Create your Style Signature

Open **Profile → Style Signature**, edit the preview, then choose **Apply signature** to save it on this device. Enable **Use as my profile emblem** before applying to display it in Profile. Existing emblem choices remain available.

**Export PNG** saves the rendered 600 × 600 image; **Export SVG** produces editable vector geometry and text. Exporting a draft does not apply it to Profile. Transparent background is supported; SVG viewers may substitute fonts. Preview animation is optional and follows motion/power settings.

Signatures are local to the active guest/account workspace. They are not cloud-synced or included in server privacy exports. Magazine can explicitly save a snapshot stamp; later Profile edits do not alter it. Project Backup can export and restore the local applied Signature. Clearing app/site data removes local settings. See the [Eternity tracker](docs/ETERNITY_TRACKER.md) for backup scope, remaining integrations and device-validation gates.

## Run from Windows PowerShell

### 1. Open the frontend

Use Python and the Flutter version pinned in [CI](.github/workflows/ci.yml), currently **3.50.2**. Flutter must be on `PATH`, or installed locally at `.tooling/flutter`. The SDK and generated web build are not committed.

From your existing checkout:

```powershell
cd D:\FITORA
python tools/run_preview.py --rebuild --port 5173
```

Open [http://127.0.0.1:5173](http://127.0.0.1:5173/). Keep the terminal open; **Ctrl+C** stops the preview. This command rebuilds the real Flutter interface before serving it and can take a few minutes. For a faster restart of an unchanged build, omit `--rebuild`. Choose **Continue as guest** on the login screen. Guest exploration needs no `.env`, Supabase project or AI key. The backend API documentation is separate from the application interface.

After changing Flutter code, rebuild:

```powershell
cd D:\FITORA
python tools/run_preview.py --rebuild --port 5173
```

If port 5173 is already occupied, use the existing preview or choose another port:

```powershell
python tools/run_preview.py --rebuild --port 5174
```

Then open [http://127.0.0.1:5174](http://127.0.0.1:5174/). Different hostnames or ports have separate guest storage. Clearing browser/site data removes local guest edits.

### 2. Start the backend when using connected services

Use **Python 3.12** as in CI. Run from the repository root so `.env` and the backend path resolve correctly:

```powershell
cd D:\FITORA
python -m venv .venv
.venv\Scripts\python.exe -m pip install -r backend/requirements.lock.txt
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
notepad .env
```

Fill in your own service settings using [.env.example](.env.example). Keep `AI_ENABLED=false` until the provider, consent, retention and spending controls are configured. Then run:

```powershell
.venv\Scripts\python.exe -m uvicorn app.main:app --app-dir backend --env-file .env --host 127.0.0.1 --port 8001
```

- Health: [http://127.0.0.1:8001/health](http://127.0.0.1:8001/health)
- Readiness: [http://127.0.0.1:8001/ready](http://127.0.0.1:8001/ready) — configuration checks only; returns 503 when required settings are missing
- Developer API documentation: [http://127.0.0.1:8001/docs](http://127.0.0.1:8001/docs)
- User interface: the separate Flutter frontend on port **5173**

Port 8001 avoids the default port 8000 socket-permission issue encountered during local setup. If another port is needed, update the frontend's `API_URL` to match. Private endpoints require authentication; there is no development authentication bypass.

### 3. Configure Supabase and the connected frontend

Create a development Supabase project and apply **all seven migrations in timestamp order**:

1. [Core wardrobe/auth policies](supabase/migrations/202612060001_core.sql)
2. [Studio drafts](supabase/migrations/202612060002_studio.sql)
3. [Style Finder](supabase/migrations/202612070003_style_finder.sql)
4. [Creative collections and export](supabase/migrations/202612070004_creative.sql)
5. [Planner, wear history and purchase records](supabase/migrations/202612110005_lifestyle.sql)
6. [Fashion DNA, conversations and explicit memory](supabase/migrations/202612110006_intelligence.sql)
7. [Design concepts and everyday wardrobe tools](supabase/migrations/202612120007_atelier.sql)

Configure email authentication, confirmation/reset redirects and SMTP. Verify ownership policies, exports and deletion behavior with two accounts before using personal data. These migrations have not been verified against a live project during this milestone.

Create `mobile/config.public.json` locally; Git ignores it:

```json
{
  "API_URL": "http://127.0.0.1:8001",
  "SUPABASE_URL": "https://YOUR_PROJECT.supabase.co",
  "SUPABASE_ANON_KEY": "YOUR_PUBLISHABLE_OR_LEGACY_ANON_KEY"
}
```

`API_URL` is the backend origin, without `/api/v1`. Include only public client settings here. Keep AI keys and service-role credentials on the backend.

In another terminal, use your Flutter executable:

```powershell
cd D:\FITORA\mobile
flutter pub get --enforce-lockfile
flutter run -d chrome --web-port 5173 --dart-define-from-file=config.public.json
```

Stop an existing preview first if it uses port 5173. The simple preview launcher builds the guest configuration; use the command above for a connected development client. Backend `CORS_ORIGINS` must include the frontend origin.

### Open the login interface

The login screen appears on first launch. Choose **Continue as guest** to enter the sample workspace; the app remembers that choice. You can reopen login using **Sign in** in the application header, or **Sign in or create an account** in Profile. The form is visible even in guest-only builds. If account services are not connected, it explains that limitation and disables account submission; it never simulates authentication. Real sign-in requires the connected frontend configuration above. Guest edits are not automatically imported into an account. See [login interface verification](docs/LOGIN_INTERFACE.md).

## Android builds

Install the Android SDK and a compatible Java toolchain, then check the setup with `flutter doctor`. From `mobile/`:

```powershell
flutter pub get --enforce-lockfile
flutter run --dart-define-from-file=config.public.json
flutter build apk --debug
```

For a physical phone, set `API_URL` to an HTTPS backend reachable from that phone. `127.0.0.1` on the phone or emulator refers to that device, not the Windows computer. Camera permissions, installation and performance still need physical-device testing.

Production build commands, **after configuring release signing**, are:

```powershell
flutter build apk --release --dart-define-from-file=config.public.json
flutter build appbundle --release --dart-define-from-file=config.public.json
```

The [Gradle configuration](mobile/android/app/build.gradle.kts) refuses release tasks until private upload signing is configured in `mobile/android/key.properties`. Copy the blank `key.properties.example` and configure your own keystore locally. Debug signing is never used for release. Run `python tools/release_preflight.py --target android` from the repository root before building. Signing files and keystores stay outside Git. Store submission, billing and legal requirements remain open.

## iOS builds

The Swift runner targets **iOS 15 or later**. Use **macOS with Xcode** for native builds; Windows can run the web preview but cannot build an iOS archive. From `mobile/` on a Mac:

```sh
flutter pub get --enforce-lockfile
flutter build ios --release --no-codesign
```

This matches the unsigned CI compilation check. For distribution, register the final bundle ID and Apple development team, configure signing in `ios/Runner.xcworkspace`, supply your public client configuration, and build:

```sh
flutter build ipa --release --dart-define-from-file=config.public.json
```

Camera/photo purpose descriptions, original branded icons and an iPad share anchor are included. Signing, physical iPhone/iPad tests, SDK privacy review and App Store submission remain required. See the [release guide](docs/PRODUCTION_FOUNDATION.md).

## Verification

The latest application commit, [`b40b324`](https://github.com/abhinavhq/FITORA/commit/b40b324302f2d75226888920d5507a84b1c68d63), passed [all GitHub Actions jobs](https://github.com/abhinavhq/FITORA/actions/runs/49132625429) on **13 December 2026**.

- **63 backend tests** and **116 Flutter tests** passed, including nine closet and seven Magazine regressions.
- Flutter analysis completed with no errors or warnings; informational SDK/style notices remain.
- **Android debug APK**, **unsigned iOS release** on macOS, and **release web** builds passed.
- CI verified that Android release tasks fail without private signing configuration.
- Browser checks covered login-first entry, guest access, dashboard and optimized wardrobe imagery, including a 390px phone layout. No warning/error console entries were captured in that flow.
- Asset delivery dropped from **27,979,732 bytes** of source PNGs to **1,081,922 bytes** of runtime WebP images (**96.13% smaller**). Originals remain in the repository. This is not a measured FPS, battery or startup-speed claim.

Download available debug APK and web-preview artifacts from the [verified workflow run](https://github.com/abhinavhq/FITORA/actions/runs/49132625429). GitHub artifacts require appropriate access and expire. The iOS build is unsigned and is not an installable IPA. Successful builds do not establish physical-device performance, live integration correctness or store readiness. Earlier milestone counts below are historical snapshots; the current totals are 63 backend and 116 Flutter tests.

Reproduce checks from the repository root:

```powershell
$env:PYTHONPATH = 'backend'
python -m pytest backend/tests -q
python tools/optimize_assets.py --check
python tools/sync_catalog.py --check
python tools/validate_immersive_assets.py
cd mobile
flutter pub get --enforce-lockfile
flutter analyze --no-fatal-infos
flutter test
flutter build web --release --no-wasm-dry-run
```

Install the backend requirements into the Python environment used for these commands. If Flutter is installed only inside this checkout, use `..\.tooling\flutter\bin\flutter.bat` from `mobile/` instead of `flutter`.

Host measurements for 100-item experiments and 1,000-item search are in [PERFORMANCE.md](docs/PERFORMANCE.md). They do not establish Android frame rates or VR performance. See the [test report](docs/TEST_REPORT.md) for coverage and limits.

## Interface motion & Cozy Design System

FITORA uses a warm, golden-hour design language (`Golden Hour` warm cream/terracotta/sage/espresso in light mode and `Cozy Night` deep umber/amber candlelight in dark mode) paired with a unified motion system in `mobile/lib/design/motion.dart`:

- **Motion tokens (`MotionTokens`)**: `fast` (150ms), `medium` (250ms), `slow` (400ms), `delight` (600ms), `easeOutBack`, `easeOutCubic`, and `spring(1, 80, 12)`.
- **Reusable primitives**: `CozySpringPop`, `CozyStaggerReveal`, `CozyParallaxHeader`, `CozyTypewriterHeading`, `CozyShake`, `CozyCheckmark`, `CozyParticleBurst`, `CozySkeletonShimmer`, `CozySwipeDismiss`, `CozyCurtainReveal`, and `CozyPageRoute`.
- **Login & onboarding**: Animated organic blobs, drifting sunlight dust motes, cursor-following lamp glow, reactive steaming tea cup & swaying plant illustration (`CozyCornerScene`), spring logo pop, letter-by-letter heading reveal, error shake, valid checkmarks, and radial curtain transition.
- **Cozy features**: Personalized Today dashboard (animated greeting, daily mood card, selectable example layering cues, ritual streak), Notifications center with spring swipe-to-dismiss, Activity feed & keepsake badges, editable Profile emblem & counting stats, Fuzzy-highlighted Universal Search, and Atmosphere & Settings (Day/Night switcher, ambient motion toggle, reduced motion, offline quiet mode preview).
- **Accessibility**: Reduced motion (Profile, Settings, or system accessibility setting) makes transitions immediate and disables ambient loops while retaining the tested text/action contrast behavior. Automated contrast checks do not constitute full accessibility certification.

## Architecture and repository map

| Location | Purpose |
|---|---|
| `mobile/` | Flutter client, Android and iOS runners, web runner, custom shader and tests |
| `backend/app/` | FastAPI endpoints, validation, inventory ranking and AI adapter |
| `backend/app/data/fashion_catalog.json` | Canonical clothing and style catalog |
| `supabase/migrations/` | Private data schema, ownership policies and document functions |
| `tools/` | Preview launcher, catalog generation and asset intake checks |
| `immersive/` | Future 3D asset contract; intentionally empty asset manifest |
| `docs/` | Milestone reports, performance evidence and screenshots |

After editing the canonical catalog, run `python tools/sync_catalog.py` and commit the generated Dart data. CI checks for drift. The catalog is bundled into the client; arbitrary live catalog updates without rebuilding are not implemented.

Read [architecture](ARCHITECTURE.md), [design system](DESIGN_SYSTEM.md), [implementation plan](IMPLEMENTATION_PLAN.md), [asset provenance](ASSET_MANIFEST.md), [device compatibility](DEVICE_COMPATIBILITY.md), [AI costs](AI_COST_ANALYSIS.md) and the [INFINITY milestone report](docs/INFINITY_MILESTONE.md).

## What remains unfinished

- Genuine avatar customization/dressing, real-time 3D boutiques/worlds/runways, specialized virtual try-on, camera AR and headset VR. No compatible licensed 3D assets or renderer are bundled; asset intake validation is not a working 3D experience.
- Voice/multimodal Stylist, richer personalization, Style Battle, expanded garment variants, automated usage inference and other advanced creative workflows. Explicit planning and wear analytics are available now.
- Full icon packs, environment audio, scheduled themes, and 3D environments. Atmosphere Studio already supports typography, scenes, low power, shortcuts and local presets.
- Live Supabase/RLS/export/deletion verification, real AI quality evaluation, physical Android profiling and broader accessibility/end-to-end/golden testing.
- Owner-managed release signing, subscriptions, store readiness and commercial validation. Optimized WebP delivery images are now bundled; original PNGs remain as sources.

No feature is assigned an unsupported “100/100” score. External services, assets and hardware are documented dependencies, not simulated successful integrations.

## Backend deployment

```powershell
docker build -t fitora-api backend
```

Provide backend secrets at runtime and deploy behind HTTPS. The container listens on port 8000, runs as a non-root user and defaults to `FITORA_ENV=production`. Production startup requires a real HTTPS Supabase endpoint, a publishable/anon key, explicit HTTPS `CORS_ORIGINS` (empty for native-only deployments), and valid enabled-AI settings. Developer API documentation is disabled in production. Structured request logs omit raw queries and bodies; container access logging is disabled. `/ready` checks configuration only, not live provider/database availability. Apply migrations before traffic, configure allowed origins, and establish backups, monitoring and spending limits. Complete privacy, retention/deletion and live service verification before accepting real users' personal photographs. No provider secrets belong in the mobile build.


## Login and motion behavior

First launch opens the account interface; Continue as guest is remembered without rewriting wardrobe data. Activity, notifications, emblems and mood controls are local workspace features. Layering temperatures are example presets. Settings can disable ambient loops, and reduced motion also disables them. The offline indicator preview does not disconnect the network. Live Supabase authentication requires a connected build and separate verification.

## Planning and trend update — 11 December 2026

Planner, packing and wardrobe insights work locally for guests. Plans never count as wears until explicitly logged. Costs use entered purchase prices and distinct recorded wear days; missing inputs stay unknown and currencies are never combined. The dated Trend Radar links research to experiments with existing wardrobe pieces. See [research and feature decisions](docs/TRENDS_2026_2027.md). Connected storage requires migration 005 and live verification.

Open **Profile → Planner & wear insights** to create plans, pack selected garments, log wear or enter purchase prices. Use **Discover → Trend Radar** for the dated research snapshot and wardrobe experiments. Weekly/day filters narrow the plans and combined packing list. You can undo wear records; missing prices or wear history remain unknown.

## Ultimate expansion — Intelligence slice 1

Open **Today → Talk to FITORA** or the global sparkle entry for Stylist conversations. A connected account and configured backend provider are required; guest mode never generates sample AI replies. Text/history transfer requires explicit consent, wardrobe metadata is optional, and user-written memory is off by default. Incomplete responses stay labelled incomplete. Inventory cards use server-owned garment references and are separate from model prose.

Open **Profile → Fashion DNA** to inspect preference points, source switches, wardrobe composition, manually saved style moments and card export. These are explainable recorded signals, not psychological judgments. Existing 79 guides, 148 categories, 34 themes and creative/planning tools are preserved.

Apply migration 006 for connected intelligence storage. See [setup and API contracts](docs/INTELLIGENCE.md), the [full expansion brief](docs/EXPANSION_BRIEF.md) and [implementation/dependency tracker](docs/EXPANSION_TRACKER.md). This is the first intelligence slice; realistic 3D/try-on/AR/VR, public social, voice and other expansion milestones remain unfinished.


Intelligence verification: **40 backend tests passed**, a full **81-test Flutter run passed**, and all **8 intelligence tests** passed after adding further stream/privacy cases (84 distinct cases in the resulting suite). Analyzer: no errors/warnings; informational notices remain. Release web build and browser DNA/navigation/persistence checks passed. Final exported-file, live provider/Supabase and physical-device verification remain pending. See [test evidence and limits](docs/TEST_REPORT.md).

## Creative and everyday update — 12 December 2026

Open **Profile → Create hub & design collections** for Garment Creator, saved concept collections, the existing Studio and Experiment Lab. Garment Creator edits actual vector-rendered 2D templates; concepts are kept separate from owned clothing. The editor caches drafts locally before cloud sync, preserves undo/redo and the last 10 explicitly saved versions, and exports the rendered canvas.

Open **Profile → Everyday wardrobe** for capsules, laundry/care records, optional entered-price wishlists, style memories and Fashion Wrapped. Capsules use up to 12 selected garments and exclude recorded laundry/drying/repair items; generated combinations are capped at 50. The later Social Universe foundation extends ready-to-wear filtering to ordinary generation, Roulette/Remix and shared Stylist inventory. Diary entries never count as wears automatically. Recaps count distinct logged wear dates; prices are never fabricated or converted across currencies.

Open **Profile → Atmosphere & Settings → Personalize Atmosphere Studio** for live preview/apply/cancel, themed typography, additional accessibility text scale, subtle scene overlays, low-power behavior, Today shortcut ordering and local JSON preset import/export. All 34 original themes remain available. These are visual controls, not 3D graphics-quality settings or live weather.

Apply migration 007 for connected creative/everyday documents. [Setup and limits](docs/CREATIVE_EVERYDAY.md) describe cloud validation, deletion pruning, exports and remaining dependencies. Live credentials are not present in this checkout; configured service locations are still required for live integration tests.

Creative/everyday verification: **44 backend tests and 95 Flutter tests passed**; final analyzer has no errors/warnings, and the final release web build passed. Browser inspection confirmed actual shape/print/color changes and saved design versions. See the [test report](docs/TEST_REPORT.md) for verification limits.

## Production foundation (0.4.0)

The incremental [production audit and release guide](docs/PRODUCTION_FOUNDATION.md) covers the custom paper shader with canvas fallback, optimized images, configuration guards, pooled backend connections, iOS runner and release requirements. Local verification: **52 backend tests, 97 Flutter tests, analyzer with no errors/warnings, and release web build**. Android debug, unsigned iOS release, release web and the unsigned-release rejection check also passed [CI](https://github.com/abhinavhq/FITORA/actions/runs/48985481664). These checks do not establish store readiness. Rive/Lottie assets, Unity/AR integrations, specialized PyTorch/OpenCV models and optional Rust modules are not bundled; adoption depends on compatible assets, evaluation and measured need.

## Social Universe directive — first foundation slice

The [new master brief](docs/SOCIAL_UNIVERSE_BRIEF.md) and [phased acceptance tracker](docs/SOCIAL_UNIVERSE_TRACKER.md) preserve the full social/AI/immersive scope. The first implementation adds bounded API request admission and transport sizes, ready-to-wear filtering across generators and AI inventory context, and an opt-in [two-account private-service verification tool](docs/PRIVATE_SERVICE_VERIFICATION.md). Local checks: **63 backend and 100 Flutter tests passed**, analyzer has no errors/warnings, release web build passed, and browser inspection verified Experiment Lab navigation and availability text with no captured console warnings/errors. Android debug, unsigned iOS release, web release and the signing guard passed the [CI run for that milestone](https://github.com/abhinavhq/FITORA/actions/runs/48991736661).

Configure `FITORA_RATE_LIMIT` (default 120 requests per peer per 60 seconds). This is a bounded per-process guard, not a shared multi-worker quota; production still needs edge/shared enforcement and constrained proxy trust. The 9 MiB transport cap supplements the 8 MiB photo cap. Laundry/drying/repair/archived pieces are excluded from ordinary generation, Roulette/Remix and shared Stylist inventory; manual Studio compositions remain editable.

Live Supabase checks are **blocked** until an ignored `integration.local.json` supplies a disposable test project and two existing confirmed test accounts. `python tools/verify_private_services.py` validates configuration; add `--run` to execute remote probe checks. Public feeds, social posting, messages, moderation, specialized try-on and immersive worlds remain unimplemented.

## Current delivery boundary

The first Social Universe foundation slice is implemented and verified; the complete Social Universe is **not finished**. Public feeds/posts, following, comments, messaging, communities, moderation operations, specialized try-on and 3D/AR/VR are not shipped. The app currently provides a private fashion workspace and real local creative tools, with connected service adapters awaiting live verification. Store signing, physical-device profiling and store compliance remain open.

For current acceptance gates use the [Evolution tracker](docs/EVOLUTION_TRACKER.md) and [acceptance criteria](docs/EVOLUTION_ACCEPTANCE_CRITERIA.md), alongside the earlier [Social Universe tracker](docs/SOCIAL_UNIVERSE_TRACKER.md); earlier milestone sections above retain their original test counts as history. For local integration testing use the [private-service verification guide](docs/PRIVATE_SERVICE_VERIFICATION.md). Keep credentials in ignored local files; never commit the actual configuration or personal exports.

## NEXT GEN — FITORA Magazine (13 December 2026)

Open **Profile → Create hub & design collections → FITORA Magazine**, or find Magazine through universal search. Create up to **10 local editions**, with **1–6 pages** each. Choose Cover, Editorial or Contact sheet composition and Terra, Ink or Sage paper palettes; edit headlines and notes, select up to four wardrobe pieces per page, reuse a real journal entry, reorder pages, undo/redo changes and save/restore up to six revisions.

Drafts autosave on this device under the active guest/account workspace. **They do not sync to Supabase and are not included in server-side privacy exports.** Clearing app/site storage removes them. Use **Export editable JSON** to back up a draft and **Import editable JSON** to restore a new copy. Import does not create owned garments; references from a different workspace may be unavailable. Draft JSON contains your written content and garment identifiers, so share it intentionally.

**Export page PNG** captures the selected rendered page; **Export edition PDF** creates a real multi-page PDF. Web uses downloads and Android/iOS use the platform share action. PDF pages are raster images, so text is not selectable or tagged for accessibility. Long text can be truncated to fit the printed composition: check the preview. Guest sample photographs stay labeled as AI-generated. Exports fail visibly when a referenced garment was removed or a required photograph cannot load.

The PDF engine uses the pure-Dart [pdf package](https://pub.dev/packages/pdf), version 3.13.1 under Apache-2.0, with the resolved dependency lock committed. No new native plugin or online PDF service is required. Native PDF encoding uses Flutter's compute boundary; web processing remains bounded to six pages and runs on the web UI thread.

See the [full NEXT GEN brief](docs/NEXT_GEN_BRIEF.md) and [implementation tracker](docs/NEXT_GEN_TRACKER.md). Magazine cloud collaboration, public publishing, arbitrary image import/cropping, freeform drag editing, cinema/video rendering, Fabric Lab and the rest of the NEXT GEN roadmap are not completed by this slice. Existing social/AI/immersive release gates remain open.

Magazine verification on 13 December 2026: **107 Flutter tests and 63 backend tests passed**. Seven Magazine regressions cover persistence/isolation, bounds and corrupt data, capacity recovery, layouts, editing/revisions, editable JSON import, and actual PNG/PDF generation. Current native build verification is recorded in GitHub Actions; earlier build links above refer to their named commits.

## Evolution — Digital Closet Twin

Open **Wardrobe → Open Digital Closet Twin**, or use the **Digital Closet Twin** entry in universal search. Organize actual active loaded wardrobe records into up to **12 named sections**, choose rail/shelf/cabinet furniture, long-press and drag pieces between targets, or use each garment's **Organize** menu for accessible placement, unplacing and earlier/later ordering. Removing a section never deletes wardrobe records.

Search by name/color/category and filter favorites, ready-to-wear, care/repair or recorded wear history. Counts come from recorded data: “Unworn in records” does not mean a garment has never been worn. Archived, removed and unloaded records are hidden; placements are retained so partial loads or later unarchiving do not silently erase organization. Concepts are not displayed as owned clothing.

Linen, Sage and Midnight palettes and the visual-lighting slider change the illustrated room. This is **2D organization**, not 3D rendering, accurate lighting, fabric simulation or virtual try-on. Layouts save under the active local guest/account workspace and are **not synced to Supabase or included in server exports**. Clearing device/site data removes them. Conflicting editors within the same running app must reload instead of silently overwriting a newer arrangement. Cross-tab/process transactional synchronization is not implemented; avoid simultaneous layout editing in multiple tabs. Corrupt stored layouts are preserved for recovery rather than replaced.

See the [Evolution brief](docs/EVOLUTION_BRIEF.md), [implementation tracker](docs/EVOLUTION_TRACKER.md) and [acceptance criteria](docs/EVOLUTION_ACCEPTANCE_CRITERIA.md). All previous Social Universe/NEXT GEN roadmaps remain open. Lens, advanced Camera, AI companions/voices, Blueprint, Time Capsule, genuine social/try-on/3D/AR/VR and production/device gates are not completed by this slice.

Evolution local regression: **116 Flutter tests and 63 backend tests passed**. Nine closet tests include actual drag/drop, accessible organization, custom sections/furniture, room controls, narrow/large-text rendering, state validation, workspace isolation and stale-write protection. Magazine tests also passed after extracting its existing local-write serialization into a shared queue. Android debug APK, unsigned iOS release, release web and the Android signing guard all passed the [Evolution CI run](https://github.com/abhinavhq/FITORA/actions/runs/49132625429). Browser checks verified desktop/390px layouts, real garment placement, persistence after reload, progressively disclosed room controls and palette selection with no captured console warnings/errors. Physical-device performance, native installation/sharing and live Supabase remain separate gates.

Closet sections reveal garments in batches of 12. This bounds initial card construction; it is not a measured FPS/battery improvement. Room settings are progressively disclosed so the wardrobe stays the main focus.
