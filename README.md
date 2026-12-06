# FITORA
**Dress better. Discover your style.**

Android-first fashion application under active development. This repository contains a Flutter client, FastAPI backend, Supabase SQL migration and deterministic wardrobe recommendation engine. **This is a prerelease implementation, not a production-ready or commercially launched product.** See [development status](DEVELOPMENT_STATUS.md) for verification gaps.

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
python -m uvicorn app.main:app --app-dir backend --env-file .env --reload
```
API documentation: http://127.0.0.1:8000/docs. Health: /health. No development authentication bypass exists.

### Supabase
Create a project and apply `supabase/migrations/202612060001_core.sql` using the SQL editor or Supabase CLI migration workflow. Enable email/password authentication, configure confirmation redirects and production SMTP. Use the publishable/anon key and each user's token; never put a service-role key in the application. The private bucket is created by the migration. Verify ownership with two accounts before real-user use. No Supabase project was configured during initial development.

### Flutter / Android
Install Flutter stable and Android SDK using https://docs.flutter.dev/install. The SDK is not present in the initial environment. Generate native platform scaffolding without replacing `lib/`:
```powershell
cd mobile
flutter create --platforms=android --org com.fitora --project-name fitora .
flutter pub get
flutter run --dart-define=API_URL=https://YOUR_API --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLIC_KEY
flutter analyze
flutter test
flutter build apk --release --dart-define-from-file=config.public.json
flutter build appbundle --release --dart-define-from-file=config.public.json
```
Create ignored `config.public.json` containing only the three public settings. Release builds require a private signing keystore and Gradle signing configuration; do not distribute a debug-signed build. Follow https://docs.flutter.dev/deployment/android. HTTPS is required on devices; localhost on an Android emulator refers to the emulator itself. Camera permission/configuration must be added before camera capture is exposed; current photo flow uses the gallery.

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
