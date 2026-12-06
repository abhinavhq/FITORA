# FITORA development status
Updated 2026-12-06. **Phase 0 foundation and initial Phase 1 source are implemented; the MVP is incomplete and not ready for production users.**

## Completed implementation
- Saved architecture, repository layout, executable database schema, API contract, design tokens, roadmap, external requirements, test strategy and cost model in docs/FOUNDATION.md.
- Async FastAPI API with Supabase server-side session validation and user-token database access. No insecure local authentication shortcut.
- Wardrobe create/list/update/delete, input validation, private image upload with size/type checks and JPEG re-encoding to strip original metadata.
- Inventory-only deterministic outfit generation, saved outfits using a transactional database function, ownership checks and RLS policies.
- Real configurable vision adapter with schema validation, photo consent gate, timeout, configuration errors and an atomic daily quota. No fake inference responses.
- Fit Check persistence/history/deletion API, image deletion API, JSON data export API.
- Flutter source for authentication, small aesthetic preference flow, Today, wardrobe, manual add/delete, gallery recognition/review, generation, same-category replacement, saving and Fit Check display. Five destinations; Discover explicitly explains its pending availability.
- Secure mobile session persistence implementation; light/dark themes; configurable endpoints; no embedded secrets.
- Backend Dockerfile, CI definition, Flutter smoke test and Android scaffolding/build instructions.

## In progress / not verified
- Flutter analysis, widget test and Android debug APK build passed on GitHub Actions with Flutter 3.50.2. Local Flutter/Dart/Android SDK remain absent. Native Android scaffolding is generated in CI and is not committed. Visual rendering, physical-device behavior and release signing are not verified.
- SQL has not been executed against Supabase. Authentication, RLS, Storage, persistence across app restarts and transactional functions require live integration tests.
- AI provider interface is implemented but real image recognition/feedback quality, latency, token/cost reporting and provider privacy agreements are unverified. No credentials were supplied.
- GitHub Actions backend and mobile jobs passed for commit 8cb24a4. Docker build remains unverified because Docker is absent.

## Pending core features and known limitations
- Account deletion and full privacy UI, retention enforcement, consent audit records and image/AI cache deduplication.
- Orphan photo cleanup when a user cancels recognition review; Fit Check photo lifecycle. Do not process sensitive images in this prerelease.
- Clothing cards do not yet render private thumbnails; no crop/rotate/background removal, multi-upload, collections, category taxonomy, search/filter or wardrobe editing UI.
- Current generator requires a top, bottom and shoes; dresses and extended layering are not supported. Ranking is a small deterministic baseline, not a validated fashion model. Generation reads at most 300 items and wardrobe UI at most 50.
- Photo association is saved on recognized clothing; no rollback across Storage and database deletion. A database failure after storage deletion can leave a clothing row with an unavailable image.
- User-controlled context/preferences beyond aesthetics, automatic onboarding routing, camera capture, full Today personalization, item locks, shares, feedback and wear tracking.
- Global spending caps and per-feature cost metering, emergency operator controls, general API rate limiting, idempotency, structured monitoring and dependency security scan. Daily quota is hard-capped at five requests in SQL; failed AI attempts consume a request and quota errors currently map to a data-operation error.
- Offline wardrobe cache/sync, pagination UI, request cancellation, retry/backoff and robust auth navigation transitions.
- Subscription verification, stylist conversations, Style DNA, discovery, shopping and calendar remain deferred.
- Original icon/splash/photo assets and complete Play legal/store preparation remain pending.

## Test results
- Executed: `python -m pytest backend/tests -q` with PYTHONPATH=backend: **16 passed in 0.70s** after latest backend changes.
- Five deterministic engine tests plus eleven API/schema tests cover auth-required access, ownership path rejection, consent, upload invalidity/size, valid inventory IDs, empty inventory, schema bounds and OpenAPI generation.
- Python compileall passed before final privacy additions; API tests import and exercise the updated module.
- Sandbox test runs stalled because Windows asyncio local socket creation was blocked. Stalled processes were stopped; tests passed when run with approved execution permissions.
- Latest test session: 16 backend tests passed locally in 0.66s; GitHub backend job passed; Flutter analyze, widget test and Android debug APK build passed. Four real HTTP smoke checks passed: health 200, docs 200, OpenAPI 200 and unauthenticated wardrobe 401. Live Supabase tests, provider calls, E2E flow and physical-device/release tests: **not executed**. CI run: https://github.com/abhinavhq/FITORA/actions/runs/47664814866 . Artifact: fitora-debug-apk. This build has no service configuration embedded and displays configuration instructions until rebuilt with public environment defines.

## Architectural decisions
- Preserve RLS by forwarding the user's verified access token rather than using a service-role key for ordinary data access.
- Use PostgREST and transactional SQL functions instead of adding an ORM and a second database connection pool.
- Keep AI optional and fail closed; manual wardrobe and deterministic combinations work without inference once Supabase is configured.
- Defer commerce and future phases until all core acceptance criteria pass. Do not advertise this as a complete production application.

## External configuration requirements
Supabase URL/public key/project, applied migration, email SMTP/redirects, HTTPS API host, AI endpoint/key/model and retention agreement, provider-side spending cap, Flutter stable/Android SDK, physical Android device, signing keys and Play account for release. Never put AI or service-role keys in mobile defines.

## Next implementation steps
1. Install Flutter stable locally, commit the verified Android scaffold and dependency lockfile, add release INTERNET permission and run signed release/device checks. CI fixes resolved the MultipartFile import collision and prevented regeneration of the template MyApp test.
2. Apply schema to a disposable Supabase project and run two-account ownership/storage/persistence tests.
3. Finish private image lifecycle, account deletion/export UI, offline cache and complete wardrobe editing.
4. Configure and benchmark a real vision model with explicit consent and spending controls, then validate every MVP acceptance criterion on Android.

