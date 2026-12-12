# Production foundation — 0.4.0

## Audit and architecture decisions

The existing app already uses Flutter, Riverpod, Supabase and a FastAPI service. Its private wardrobe, outfit studio, garment concepts, planning, laundry, wishlist, journal, recommendations and accessibility settings are preserved. Replacing these with another scaffold would lose working behavior. This pass keeps the architecture incremental.

| Area inspected | Finding | Implemented change |
|---|---|---|
| Mobile assets | Twelve source PNGs total 27,979,732 bytes | Runtime WebP derivatives total 1,081,922 bytes (96.13% smaller); originals retained, excluded from runtime bundle |
| Visual identity | Existing ribbon mark and warm editorial palette | Matching cream/terracotta web/native identity, original iOS app icons and launch images |
| Rendering | Existing painted grain and reduced-motion controls | Compiled Flutter fragment shader, cached program, disposed shader instances, canvas fallback, low-power opt-out; no animation ticker added |
| Android release | Release configuration used debug signing | Release task guard requires private signing; blank properties example; cleartext disallowed in release, enabled only in development variants |
| iOS | No native runner | Official Flutter 3.50.2 Swift runner, iOS 15 target, camera/photo purpose descriptions, branded icons, iPad share origin; macOS CI unsigned release build |
| Backend lifecycle | Repeated per-operation client construction | Worker-scoped bounded HTTP connection pool, per-operation timeouts, orderly shutdown |
| Deployment | No production startup checks | Explicit production configuration validation, HTTPS/public-key guards, explicit CORS, optional AI configuration checks; Docker installs pinned direct dependencies |
| Operations | Request IDs existed without structured request summaries | Route-template/status/header-latency logs, no query/body/auth content, safe unexpected-error responses, private API responses marked no-store |
| Release configuration | Mobile defines could contain arbitrary values | Read-only preflight rejects cleartext endpoints, credential URLs, secret/service-role keys and unsupported fields without printing values |

The dependency lock remains enforced. No additional Flutter packages were needed. Rive/Lottie need authored and licensed animation assets before adoption; existing Flutter motion remains functional. Unity, ARCore/ARKit and Rust are deferred until compatible assets, device profiling and an actual feature justify their cost. No PyTorch/OpenCV model is bundled: ordinary inventory ranking and configured provider assistance remain available, but specialized recognition/virtual try-on require licensed models, evaluation data, deployment resources and explicit quality testing. A placeholder model or empty engine integration would not provide those capabilities.

## Run and verify

From the repository root in PowerShell:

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

Local results on 12 December 2026: 52 backend tests, 97 Flutter tests, no analyzer errors or warnings (SDK/style informational notices remain), successful release web build. Asset validation confirms dimensions and WebP format. Shader failure/disposal and public configuration secret rejection have regression tests. Byte reduction is an asset measurement, not a measured startup/FPS/battery claim. CI separately checks Android debug and unsigned iOS release builds.

For a credential-free guest preview: `python tools/run_preview.py --port 5173`. For the development backend: `python -m uvicorn app.main:app --app-dir backend --env-file .env --host 127.0.0.1 --port 8001`. Do not overwrite a configured `.env` when restarting.

## Production service configuration

Set `FITORA_ENV=production`, a real HTTPS `SUPABASE_URL`, a publishable or legacy anon key in `SUPABASE_ANON_KEY`, and explicit `CORS_ORIGINS` (comma-separated HTTPS origins, empty for native-only). If enabling AI, configure `AI_ENABLED=true`, HTTPS `AI_BASE_URL`, backend-only `AI_API_KEY`, `AI_MODEL`, and `AI_DAILY_LIMIT` between 0 and 5. Production startup refuses incomplete configuration; API documentation is disabled in production.

`/health` reports process health. `/ready` returns 200 or 503 based on Supabase and enabled-AI configuration only; it does not contact providers or establish database/schema readiness. Structured `fitora.requests` log records contain route templates and time to response headers, not total streaming duration. The container disables Uvicorn access logs so raw URLs/queries do not bypass the structured request log. Configure reverse proxies to redact queries too. Infrastructure must still collect logs, monitor failures, enforce request/concurrency limits, protect transport and set budgets. Direct dependency versions are pinned; the Python file is not a hashed transitive lock.

Apply all seven Supabase migrations to a test project, then verify sign-up/session refresh, storage ownership, cross-user RLS denial, private document sync, export and deletion using separate accounts. Configure SMTP, recovery/deep links, storage policies, retention and backups. The checked local environment lacks usable service configuration; no live authentication, RLS or AI provider result is claimed.

Only `API_URL`, `SUPABASE_URL` and a public `SUPABASE_ANON_KEY` belong in `mobile/config.public.json`. It is ignored by Git. Never bundle provider keys, Supabase secrets or service-role keys. See [Supabase API key guidance](https://supabase.com/docs/guides/getting-started/api-keys).

## Native release gates

Android: register the final application ID, create and securely back up an upload keystore, fill ignored `mobile/android/key.properties`, and run `python tools/release_preflight.py --target android`. Then build an app bundle from `mobile/` with `flutter build appbundle --release --dart-define-from-file=config.public.json`. The guard prevents the previous debug-signed release behavior. Follow [Flutter Android deployment](https://docs.flutter.dev/deployment/android) for signing and store delivery.

iOS: use macOS/Xcode, register the final bundle ID and Apple development team, configure signing/capabilities and public defines, test on physical iPhone/iPad, then archive with `flutter build ipa --release --dart-define-from-file=config.public.json`. Windows cannot validate an iOS archive. CI's `--no-codesign` build is a compilation check, not a distributable IPA. See [Flutter iOS deployment](https://docs.flutter.dev/deployment/ios).

Before either store submission: verify camera/photo selection and denial, secure token storage/session cleanup, sharing on iPad, offline/reconnect and real migrations; profile low-memory devices and frame timings; test screen readers and large text; complete privacy policy, data safety/App Privacy disclosures, SDK required-reason privacy review, account deletion, support URLs, age/content rating and store screenshots. No store approval or physical-device certification is implied.

The shader follows [Flutter fragment shader packaging](https://docs.flutter.dev/ui/design/graphics/fragment-shaders). Unsupported renderers keep the existing canvas effect. Actual 3D assets, avatar fitting, AR, realistic cloth/try-on and commercial model evaluation remain explicitly unavailable rather than simulated.

Browser verification of the release web build covered login-first entry, guest transition, dashboard and wardrobe image rendering; no warning/error console entries were captured in that flow. Live account services remained explicitly unavailable in the unconfigured build.

Native evidence: the [0.4.0 iOS CI job](https://github.com/abhinavhq/FITORA/actions/runs/48985036205/job/150666424943) successfully built an unsigned iOS release on macOS. A 390px browser inspection also confirmed the dashboard reflows into a phone layout; this is not physical-device evidence.
