# FITORA foundation

## Architecture overview
Android-first Flutter client → versioned asynchronous FastAPI modular monolith → Supabase Auth, PostgreSQL/PostgREST and private Storage. The API forwards the user's verified bearer token to PostgREST so database row-level security remains active. No service-role key is needed for ordinary wardrobe operations. AI processing is optional, explicitly consented, server-only and fails closed when unconfigured.

## Repository structure
`mobile/lib`: Flutter UI, navigation and API client. `backend/app`: API, provider adapter and deterministic recommendation engine. `backend/tests`: core and API tests. `supabase/migrations`: schema and storage policies. `.github/workflows`: CI. `docs`: contracts and operational instructions.

## Database schema
Profiles hold editable onboarding preferences. Clothing records belong to an authenticated user; outfits reference clothing through normalized outfit_items. Fit checks and AI usage belong to their creator. Every exposed table has RLS. Cross-owner outfit references are rejected by a trigger. Storage uses a private wardrobe bucket with a user-id path prefix. See the executable SQL migration for constraints, indexes and deletion behavior.

## API contract
Bearer Supabase access token required except GET /health. GET/PUT /api/v1/profile; GET/POST /api/v1/wardrobe; PATCH/DELETE /api/v1/wardrobe/{id}; POST /api/v1/outfits/generate; GET/POST /api/v1/outfits; POST /api/v1/images; POST /api/v1/analyze; POST /api/v1/fit-check. Interactive schemas: /docs, machine contract: /openapi.json. Pagination uses limit/offset, capped at 100. AI errors return 503; invalid data 422; absent authentication 401. Images are validated and re-encoded before private storage. AI never chooses wardrobe IDs.

## Design system
Background #F8F7F4, ink #111111, muted #777777, paper #FFFFFF, sage #A8B5A2. Dark: #101010/#191919/#F5F5F5/#A0A0A0/#B7C5AE. Editorial serif headings with system sans body. Spacing 4/8/12/16/24/32/48; rounded cards 20, controls 12. Large touch targets, semantic labels and platform text scaling. No imagery implying user ownership before an upload. Original monogram is typographic until final brand assets exist.

## Implementation roadmap
0: contracts, schema, CI, configuration. 1a: auth → onboarding → manual wardrobe → deterministic generation → saved outfits. 1b: private photo upload → real AI recognition review → Fit Check. 1c: replacement, deletion/export, quotas, offline sync, security hardening and physical-device acceptance. Beta before subscription/discovery expansion. Future navigation displays explicit availability information rather than fabricated content.

## Required external services and environment
Supabase project, SMTP configuration, confirmed email redirect URLs, storage migration, HTTPS API host. Vision provider supporting OpenAI-compatible chat completions with JSON output; model quality/privacy evaluation remains pending. Android SDK, Flutter stable and Play developer account for release. See .env.example; no secrets belong in Flutter defines. Flutter uses only API_URL, SUPABASE_URL and SUPABASE_ANON_KEY.

## Testing strategy
Pure engine tests verify real IDs, category completeness, filters, duplicates and empty wardrobes. API tests override authentication and persistence only in isolated tests. RLS requires two live Supabase accounts before launch. Flutter analyze/widget tests and Android debug builds run in CI; release signing and physical-device tests remain manual gates. Verify consent, upload corruption/size, token expiry, provider failure, account deletion and retry behavior before beta.

## Initial infrastructure cost estimate
Planning allowance, not a quote: Supabase Free for development; Pro starts at $25/month before extras (https://supabase.com/pricing). Budget $5–20/month for an initial API host, subject to vendor selection. AI cost = image/text input tokens × provider input rate + output tokens × output rate. At an assumed $0.002–0.02 per analysis, 10,000 analyses cost $20–200; these are sensitivity assumptions, not measured provider prices. Set hard upstream project spending limits before enabling AI. No unlimited tier. Compare Gemini, OpenAI and other compatible vendors using a consented fashion evaluation set for quality, JSON validity, p95 latency, retention and measured per-request cost. Current rate source: https://ai.google.dev/gemini-api/docs/pricing.

## Sources checked
https://docs.flutter.dev/install · https://riverpod.dev/docs/introduction/getting_started · https://pub.dev/packages/go_router · https://supabase.com/docs/guides/auth/signing-keys · https://fastapi.tiangolo.com/tutorial/sql-databases/
Package resolution and mutual compatibility still require executable Flutter verification. Network restrictions prevented local Python package installation on the first attempt.
