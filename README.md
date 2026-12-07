# FITORA
**Fashion Without Limits.**

Android-first fashion application under active development. This repository contains a Flutter client, FastAPI backend, Supabase SQL migrations and deterministic wardrobe recommendation engine. **This is a prerelease implementation, not a production-ready or commercially launched product.** See [development status](DEVELOPMENT_STATUS.md) for verification gaps.

## FITORA INFINITY creative milestone

Explore universal search, Fashion Roulette with garment locks, metadata-based Style Remix, named Aesthetic Fusions and editable Moodboards. The catalog now includes 79 curated aesthetic guides and 31 theme presets. See [what works and what remains](docs/INFINITY_MILESTONE.md) and [quality acceptance criteria](QUALITY_ACCEPTANCE_CRITERIA.md). These tools make no AI calls; immersive/avatar/try-on/AR/VR features remain unavailable.

## Open the actual application

The Flutter interface now works in a clearly labeled guest workspace without Supabase or AI credentials. It includes Today, searchable/editable sample wardrobe, outfit combinations, a flat-lay Studio, saved outfits, curated discovery and 31 named themes plus a personal accent palette.

```powershell
cd D:\FITORA
python tools/run_preview.py
```

Open http://127.0.0.1:5173 . This is the user interface; `/docs` on the backend is a separate developer API tool. Keep the preview terminal open. Use `python tools/run_preview.py --rebuild` after Flutter source changes. The launcher uses the project-local Flutter SDK when present, otherwise Flutter on PATH. A clean checkout needs Flutter stable installed first. The SDK itself is not committed.

Guest edits and drafts remain on this device and are never mixed into a signed-in account. Private photos and AI require service configuration and all Supabase migrations. No AI responses or 3D interactions are simulated.

The 3.0 architecture and milestones are in [ARCHITECTURE.md](ARCHITECTURE.md), [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md), [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md), and [ASSET_MANIFEST.md](ASSET_MANIFEST.md).

## Living Fashion milestone

Photographic Today and Discover, a five-stage Find My Style flow, transparent choice-derived preference shares, 30 searchable aesthetics and a shared 148-category clothing catalog are implemented. Guest choices persist locally; signed-in persistence uses the third migration, and creative collections use the fourth migration. Original AI-generated editorial/sample photographs are explicitly labeled. Genuine 3D, avatar dressing, virtual try-on, AR and VR remain future integrations. See [milestone report](docs/LIVING_FASHION.md).

## Start here
Read [architecture, database, API, design, roadmap, services, environment, testing and cost plan](docs/FOUNDATION.md).

### Backend
Python 3.12 or newer:
```powershell
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r backend/requirements.txt
Copy-Item .env.example .env
# Fill your project settings; keep AI disabled until limits and privacy are reviewed.
python -m uvicorn app.main:app --app-dir backend --env-file .env --host 127.0.0.1 --port 8001
```
API documentation: http://127.0.0.1:8001/docs. Health: /health. No development authentication bypass exists.

### Supabase
Create a project and apply all files in `supabase/migrations/` in timestamp order using the SQL editor or Supabase CLI migration workflow. Enable email/password authentication, configure confirmation redirects and production SMTP. Use the publishable/anon key and each user's token; never put a service-role key in the application. The private bucket is created by the migration. Verify ownership with two accounts before real-user use. No Supabase project was configured during initial development.

### Flutter / Android
Install Flutter stable and Android SDK using https://docs.flutter.dev/install. Native Android and web platform scaffolding is committed. Flutter was installed locally under `.tooling/flutter` during development; that SDK is ignored by Git. On a clean machine install Flutter, then run:
```powershell
cd mobile
flutter pub get
flutter run --dart-define=API_URL=https://YOUR_API --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLIC_KEY
flutter analyze
flutter test
flutter build apk --release --dart-define-from-file=config.public.json
flutter build appbundle --release --dart-define-from-file=config.public.json
```
Create ignored `config.public.json` containing only the three public settings. Release builds require a private signing keystore and Gradle signing configuration; do not distribute a debug-signed build. Follow https://docs.flutter.dev/deployment/android. HTTPS is required on devices; localhost on an Android emulator refers to the emulator itself. The photo workflow offers gallery and camera capture; physical-device permissions and camera behavior still require verification.

### Tests
```powershell
$env:PYTHONPATH = 'backend'
python -m pytest backend/tests -q
```
Tests use isolated dependency overrides for API boundaries. They do not prove live Supabase RLS, real provider quality, or Android compatibility.

### Deployment
Build with `docker build -t fitora-api backend`. Run behind a managed HTTPS ingress with environment secrets and health checks. Apply SQL before traffic. Enable provider-side budget caps, monitoring, backups and restore drills. Do not enable AI for real users until global spending controls, retention/deletion and data-processing agreements are complete. Backend uses timeouts and RLS-preserving calls; no provider credentials are delivered to mobile.

### External configuration required
Supabase account/project and SMTP; vision-provider account/key/model, retention settings and cost limits; Flutter/Android SDK and physical device; HTTPS hosting and secrets; Play Console, signing and store legal disclosures at launch. Current dependency ranges are compatibility candidates; resolve and commit Flutter lockfile after successful SDK verification. Python tested versions are in `backend/requirements.lock.txt`.
