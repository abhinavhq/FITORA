# Fashion DNA and FITORA Stylist

## Screen and interaction design

DNA uses a single editorial portrait with labelled evidence bars and a selected palette, followed by transparent source switches, separate wardrobe composition and manually saved style moments. Percentages describe positive style points only. Layout is a centered, scrollable column that wraps controls on phones. Finite bar animation respects reduced motion. PNG export captures the actual card. Removing a moment never resets wardrobe/preferences.

The Stylist uses a quiet typographic conversation layout, selectable response text, a bounded prompt composer and explicit transfer controls. History, new conversation and preferences are in its app bar; a small global entry sits above the dock. Unconfigured guest mode explains service availability and offers working DNA/preferences controls without fake responses. Stop cancels the transport; partial text remains labelled incomplete. Inventory cards are separate from AI prose and hand actual available garment IDs to Studio.

## Setup

1. Apply migrations 001–006 in order to a development Supabase project. Migration 006 stores owner-scoped conversations, explicit memory, DNA source choices and snapshots; it extends private data export. Never replace production data with a fresh schema.
2. Configure the existing public client defines and backend Supabase variables. Configure `AI_ENABLED=true`, `AI_BASE_URL`, `AI_API_KEY` and `AI_MODEL` on the backend only. The selected endpoint/model must support OpenAI-compatible Chat Completions streaming and `max_tokens`. No model or price is assumed.
3. The existing `reserve_ai_usage` RPC shares an atomic per-user daily request cap with vision (at most 5/day). Failed/interrupted requests can consume quota. Configure provider-side hard spending limits; request caps and output bounds are not a monetary budget or global distributed rate limiter.
4. Build the Flutter client. Open Today → Talk to FITORA, or the global sparkle entry. Sign in with a connected account, check service, choose whether to share garment metadata, and explicitly consent before sending.
5. Verify two-account cloud isolation, restart history, exports/deletion, cancellation, provider failures, multilingual output quality and actual incremental delivery behind the deployment proxy. Proxy buffering must be disabled for the stream route. Browser Fetch consumes a ReadableStream; native clients use Dio response streaming.

## API

- `GET /api/v1/stylist/status`: authenticated configuration availability, protocol and photo capability. This reports configuration, not provider health; no paid probe runs.
- `POST /api/v1/stylist/stream`: authenticated JSON with `message` (1–1000 chars), `history` (up to 10 user/assistant messages, total 20,000 chars), `consent`, `share_wardrobe`, explicit `memory` (up to 800 chars), `persona` (`warm`, `editorial`, `practical`), `language` (`auto`, `en`, `hi`, `ja`, `ko`) and supported `occasion`.
- Output: UTF-8 `application/x-ndjson`, one JSON event per line. `context` contains independently generated inventory cards and loaded-item count; `delta` carries actual model text; `done` means clean provider completion; `error` means the answer is incomplete. No synthetic streaming replies or success on failed inference.
- `GET/PUT /api/v1/intelligence`: typed workspace document containing preferences, conversations and DNA moments. PUT wraps it in `{"document": ...}`. Bounds: 10 conversations, 40 messages each, 12 snapshots and a 900KB validated payload. Save errors remain visible. API schema is available at `/docs`.

Wardrobe context comes from the authenticated server database, not claimed client ownership. At most 100 active metadata records are sent when opted in, without photographs; cards cap candidates per role to bound combinatorics. This is a subset, not a complete-wardrobe guarantee. Cards are not automatically purchased, saved or logged as worn. AI prose may be wrong and has separate live evaluation gates.

## Memory, privacy and retention

Memory is user-written, off by default and included only when enabled. Tone/language are request preferences, not inferred psychological labels. User text, recent conversation and optionally wardrobe metadata go to the configured provider after consent. The app never automatically learns long-term memory from chat. Disabling future memory does not retract prior transmissions. Clearing the note and saving removes it from the current workspace document; history must be managed separately.

Guest intelligence documents persist locally under the guest workspace. Connected documents use owner-authenticated storage plus a scoped device cache. Existing account deletion cascades the new database row; live verification and provider retention/deletion procedures are still required. Privacy export includes the intelligence document. PNG cards and explicit sharing are user-driven; the app does not publish to social networks.

## Supported scope

Implemented code: Fashion DNA, manual snapshots/card export, typed memory/history, real text streaming transport and inventory-to-Studio integration. Live services, share-sheet behavior on physical Android and model quality are not certified by mock tests. Voice, image chat, specialized try-on, advanced vision tools, realistic avatars, AR/VR and social functionality remain tracked in [the expansion roadmap](EXPANSION_TRACKER.md).
