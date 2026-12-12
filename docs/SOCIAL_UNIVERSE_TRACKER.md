# Fashion Social Universe implementation tracker

Updated 12 December 2026. The [complete directive](SOCIAL_UNIVERSE_BRIEF.md) is preserved separately. Prior milestones remain intact; this tracker supersedes historical status summaries for this new brief. No quality score or full-product completion is claimed.

## Repository audit

The existing Flutter core/design/features boundary, FastAPI routers/provider boundaries, seven SQL migrations, dependency locks, native runners, CI workflow and regression suites were reviewed. The app has real local creative tools, authenticated service adapters and an explicit guest/account separation. The server uses user JWTs rather than a service role for ordinary data requests. Owner RLS and invoker document functions are supplied, but live execution is unverified. The existing immersive manifest contains no compatible assets. There is no public social schema, feed, user graph, messaging/media pipeline, moderation service or verified specialized try-on model.

Key debt found: a growing controller and historical status duplication; bounded wardrobe loads rather than complete pagination; no shared multi-worker request limiter; ordinary generators ignoring recorded laundry; private cloud/offline behavior still requiring live tests; store signing, privacy documentation and device profiling open. Incremental modules are retained rather than rewritten. Personal exports in `outputs/` are unrelated and excluded.

## Phased acceptance gates

| Phase | Measurable gate | State |
|---|---|---|
| 1. Production foundation | Existing catalog/features retained; request-size/rate/availability regressions pass; two-account auth/storage/RLS/export round trip; target-device performance baseline | Code and automated regressions implemented; live service and physical-device gates blocked |
| 2. Social foundation | Real profiles/posts/follows/comments/bookmarks; cursor pagination; cross-user public/private visibility; block/report/moderation and explicit publication consent tested together | Planned; no public publishing enabled |
| 3. Advanced social | Real video pipeline/captions, expiring story access, conversation authorization, requests/blocking, moderation and retention | Planned; needs media workers, delivery infrastructure and operational moderation |
| 4. Progression | Auditable non-repeatable event rewards, optional quests, real competition submissions/votes, no appearance ranking | Planned; no fabricated participation or XP |
| 5. AI intelligence | Provider-specific evaluation, owned-ID checks, explicit memory/consent, supported speech/vision/search capabilities | Existing streaming and vision boundaries preserved; additional models/evaluation pending |
| 6. Aesthetic experience | Screenshot review at phone/tablet/desktop, reduced-motion/large-text/screen-reader tasks, original licensed assets | Existing atmosphere/shader/motion retained; iterative expansion pending |
| 7. Virtual try-on | Licensed model/category support, consented private processing, evaluated output preservation/deletion/latency/cost | Blocked on implementation, model rights/resources and evaluation |
| 8. Universe | Licensed compatible rigs/garments/materials, renderer working slice and measured device resource budgets | Blocked on assets/renderer/device validation |
| 9. AR/VR | Runtime capability and permission checks; actual tracked/immersive sessions with safe exit tested on supported hardware | Not implemented |
| 10. Commercial release | Signed Android/iOS artifacts, live privacy/export/deletion checks, monitoring/backups, store policies, billing/refunds if enabled | Not release-ready |

## First implemented slice

- Added bounded process-local fixed-window admission for `/api/` requests, default 120 requests per peer per 60 seconds. Capacity is capped at 4,096 tracked peers; active entries are not evicted to bypass limits. Health and CORS preflight remain available. A 429 includes Retry-After and no-store headers.
- Added a 9 MiB transport body cap before multipart spooling, enforcing both declared and actual streamed bytes. Existing 8 MiB photograph and document schema bounds remain separate.
- Exposed Retry-After/request IDs to allowed browser origins. Raw forwarded headers are not trusted by the guard; production proxy trust must be constrained by server/edge configuration.
- Unified owner-recorded ready/laundry/drying/repair filtering for guest generation, Roulette/Remix, connected generation, and the AI Stylist's shared inventory/cards. Missing atelier data service/migration errors fail visibly rather than silently suggesting unavailable clothing. Manual Studio editing remains available for concepts.
- Added an availability explanation to Experiment Lab and guarded stale transfers before and after confirmation if availability or workspace changes. Empty ready-to-wear Studio selections show an actionable message instead of an empty suggestion. Existing locks, themes, drafts and owned item IDs are preserved.
- Added an opt-in two-account private-service verification command, with test-record cleanup and secret-redacted reports. Driver tests use MockTransport and do not validate real SQL policies.

## Verification and open gates

Local verification: 63 backend tests and 100 Flutter tests passed. Analyzer completed without errors/warnings; release web build passed. Browser navigation to Experiment Lab and availability text were inspected with no captured console warnings/errors. Native CI results remain separate. Host timing evidence is in PERFORMANCE.md; physical-device gates remain open. No new dependencies, public users, fake engagement, AI replies, 3D experiences or placeholder social buttons were added.

`python tools/verify_private_services.py` reports blocked because `integration.local.json` is absent. Follow [service verification setup](PRIVATE_SERVICE_VERIFICATION.md). It requires a disposable Supabase project with all seven migrations and two existing confirmed test accounts. Never paste passwords or provider keys into chat. The tool tests wardrobe/photo/export isolation, not every document policy, account deletion, SMTP, AI quality or app/device flows. Those remain explicit release gates.

The request guard is per process, resets on restart, and is not a distributed quota or DDoS service. Configure edge/shared quotas, worker concurrency, proxy trust, timeout/body limits, monitoring and provider budgets before public traffic. Do not expose public social features until publication consent, private-media separation, blocking, reporting, moderation operations, retention/deletion and appeal handling form a verified vertical slice.
