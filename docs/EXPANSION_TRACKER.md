# FITORA INFINITY expansion tracker

Updated 12 December 2026. The [complete user brief](EXPANSION_BRIEF.md) is retained as the product roadmap. This tracker records implementation, not a quality score. Existing features must remain working as each slice is added.

## Current delivery: Intelligence slice 1

| Capability | State | Evidence or dependency |
|---|---|---|
| Fashion DNA calculations | Implemented; local automated verification | Selected profile points, positive Style Finder points, separate wardrobe counts, source controls; no psychological inference |
| DNA visual card and style moments | Implemented; local tests/browser checks, file validation pending | Animated evidence bars, PNG export entry, up to 12 manual snapshots, delete controls; no invented past timeline |
| Conversational Stylist | Implemented; awaiting external verification | Real provider SSE to NDJSON, native and browser streaming transports, cancellation, explicit consent, bounded history, tones and languages |
| Stylist inventory cards | Implemented; automated verification | Server-owned active wardrobe subset; bounded deterministic combinations; Studio handoff; independent of model prose |
| Explicit assistant memory | Implemented; local automated verification | User-written note only, off by default, edit/disable/clear; never automatically extracted |
| Cloud history, memory and DNA moments | Implemented; awaiting external verification | Migration 006, authenticated endpoints, owner RLS, export inclusion; requires real two-account tests |
| AI voice, assistant appearance, image chat | Planned | Native/web speech permission handling, licensed voices, actual vision adapter and consent/retention lifecycle |
| Advanced Fit Check, scanner, recreation, color and silhouette analysis | Partial/planned | Existing vision recognition/Fit Check preserved; richer schemas, suitable models and live evaluations required |
| Shopping Advisor and weather | Planned | Verified merchant/weather adapters, explicit location, user prices and opt-in data transfer; no fabricated listings or forecasts |

## Preserved foundation

Flutter/FastAPI/Supabase, guest/account isolation, 79 guides, 148 categories, 34 themes, login/registration, existing photo recognition/Fit Check, 2D Studio transforms/undo/redo/autosave/PNG export, Roulette, Remix, Fusion, moodboards, search, planner, packing, wear history, cost per wear, Trend Radar, activity, notifications and motion/accessibility controls remain supported. Taxonomy and theme counts have not been inflated with duplicate entries.

## Milestones and remaining work

| Phase | Scope retained from the brief | Next dependency or acceptance gate |
|---|---|---|
| 0 Foundation | Bugs, Supabase verification, performance baselines, asset pipelines, feature flags, test infrastructure | Development Supabase project, SMTP/redirects, two accounts, physical budget/mid-range Android; production signing and observable deployment |
| 1 Intelligence | Advanced Fit Check, DNA evolution, recreation, color analysis, scanner, shopping, weather, wardrobe gaps | Provider configuration and real evaluation cases; hallucination, photo/privacy, spending and latency gates. No streaming retries that silently duplicate paid requests |
| 2 Creative | Atmosphere Studio, encyclopedia, Garment Creator, Time Machine, Wrapped, lookbooks, advanced Studio, 3D Avatar | Define screen composition and interactions before code; licensed templates/media; real editable exports. Genuine 3D requires rigged assets, morphs, garment attachments and device benchmarks |
| 3 Immersive | Walk-in wardrobe, specialized try-on, photography, runway, AR Magic Mirror | Compatible renderer, licensed optimized scenes/garments/poses; consented private-image jobs, retention/deletion; tracking APIs, real cameras and devices |
| 4 Social | Feed, creators, clubs, invited shared wardrobes, Style Match, battles, arcade, multiplayer runway | Authentication, granular authorization, reporting/blocking, moderation, abuse limits and isolation tests before public publishing |
| 5 Multiverse | Interactive worlds, boutiques, cultural discovery, Passport, multiplayer and optional VR | Stable core 3D, progressive loading and hardware measurements; licensed cultural content/assets; VR only after core validation |

No phase is permanently omitted. Rain/Tokyo/Seoul/Paris/cozy/vintage/cyberpunk scenes, inclusive avatar/body/hair/material controls, fashion collections, film/video tools and choreography, encyclopedia cultural histories, games, diary/recaps, thrift/wishlist/budgets, capsule/laundry/care/packing tools, complete theme customization and dashboard/navigation customization all remain in the full brief. They are **planned**, not implemented by displaying navigation placeholders.

## Integration boundaries and release gates

- Existing `VisionProvider` handles recognition/Fit Check. `ChatProvider` is a separate configurable OpenAI-compatible streaming adapter; it does not provide speech, image generation, segmentation, embeddings or specialized try-on. Additional adapters must declare real supported capabilities and fail unavailable otherwise.
- `immersive/asset_manifest.json` and its validator remain asset intake only. A future renderer accepts versioned scene/asset IDs and reports actual supported customization. Keep the working 2D Studio as fallback; do not label it avatar dressing or fit simulation.
- A try-on job needs person + garment selection, explicit photograph consent, private uploads, provider job IDs/status/results, expiring media, cancellation/deletion and retention enforcement. No try-on provider or model is active.
- No production account credentials or paid provider are supplied in this checkout. Configure server-only keys and provider hard spending limits; do not send personal photographs until real consent, isolation and deletion checks pass.
- AI prose is uncertain and cannot be made trustworthy merely by a prompt. Inventory cards have deterministic ownership checks; live evaluations must test unsupported ownership claims, culturally appropriate suggestions, budget accuracy and refusal to invent prices/actions.
- App history deletion removes workspace records; it cannot promise deletion of already transmitted provider records. Local account caches and guest history are device storage, not encrypted conversational vaults.
- CI can validate code and builds. Physical-device frame times, memory, thermal/battery behavior, camera/AR and headset VR require measured hardware evidence. No 60 FPS or realism claims are made.

## Sources for the implemented streaming boundary

- [OpenAI Chat API reference](https://developers.openai.com/api/reference/resources/chat): configurable compatible chat streaming; deploy only with a model that supports the chosen parameters.
- [HTTPX async streaming](https://www.python-httpx.org/async/): async response consumption and connection lifecycle.
- [FastAPI custom responses](https://fastapi.tiangolo.com/advanced/custom-response/): streaming response transport. The app protocol is documented in [Intelligence setup](INTELLIGENCE.md).


## Creative/everyday delivery — 12 December 2026

| Capability | Implementation state | Verification boundary |
|---|---|---|
| Garment Creator | Working 2D concept editor: tee/hoodie/dress/trousers, dimensions, preset colors, prints, graphic lettering/position/size, undo/redo, draft cache, 10 saved versions, duplication and export | Rendered pixel changes tested. Not sewing patterns, garment manufacture, 3D assets, fabric simulation or fit validation |
| Create hub | Working navigation to real tools and saved concept collections | No decorative destinations for unimplemented immersive experiences |
| Capsule wardrobes | Actual owned references, up to 12 selections, 50 structural combinations, ready-status filtering and Studio handoff | Not an AI assessment or proof of aesthetic/physical compatibility |
| Laundry/care | User-recorded ready/laundry/drying/repair states and copied care labels/notes | No automatic fabric inference, washing prescription, background notifications or universal generator filtering |
| Wishlist | Add/edit/remove ideas, priorities, optional entered prices and separate currency totals | No merchant feed, authenticity claims, invented availability or price-drop monitoring |
| Journal / Wrapped | Dated notes with selected garments; monthly/yearly distinct wear-day recap and PNG export | Photo journaling, inferred history, spending dates and cinematography remain unimplemented |
| Atmosphere Studio | Preview/apply/cancel typography, added text scale, scenes, low power, navigation haptics, selected/reordered shortcuts, local presets and validated JSON import/export | Existing palettes preserved; individual-screen layouts, icon packs, audio, theme scheduling and 3D graphics presets remain planned |
| Private atelier documents | Typed API, ownership checks, deletion pruning and export inclusion through migration 007 | Live SQL/RLS requires actual service configuration and real test accounts |

On 12 December the user said services were ready. A non-secret configuration check still found missing/placeholder Supabase URL/key, AI key/model and absent mobile public configuration. A request for the working file path or deployment location remains pending; no live service success is claimed.
