# Creative, everyday and atmosphere tools

Updated 12 December 2026. This implementation extends the existing Flutter/FastAPI/Supabase app without replacing its catalog, palettes, Studio or intelligence tools.

## Product composition and behavior

Create is an editorial hub with working routes to existing Outfit Studio/Experiment Lab, a 2D Garment Creator and everyday wardrobe tools. Saved design collections show actual rendered concepts rather than placeholder media. No disabled immersive destinations imply that 3D or try-on is implemented.

Garment Creator uses four original code-drawn templates. Shape, length, sleeve, base/detail color, print and lettering controls change the rendered canvas. Explicit undo/redo keeps up to 60 states; saved concepts retain the last 10 explicitly saved versions. Draft edits debounce into a scoped local cache before cloud synchronization. A failed cloud write leaves a labelled pending local draft that survives restart and cloud refresh; it is cleared only after the matching draft is successfully saved. Concepts never enter the owned wardrobe automatically. PNG export captures the actual canvas with bounded waits. These templates are visual concepts, not manufacturing patterns, material simulation or fit guarantees.

Everyday uses a scrollable editorial layout with separate capsules, laundry/care, wishlist, journal and recap sections. Capsules preserve actual selected IDs, allow up to 12 pieces and display at most 50 top/bottom/footwear or one-piece/footwear combinations. Archived, missing and recorded unavailable garments are excluded from generation and rechecked before Studio handoff. Other existing generators have not silently changed their filtering behavior.

Laundry status and care labels are user-entered. The app does not infer fabric or prescribe cleaning methods. Wishlist prices are optional exact minor-unit values in INR/USD/EUR/GBP, with separate totals and explicit unknown prices. Wishlist ideas are not merchant listings. Journal notes can reference owned garments but do not create wear logs. Fashion Wrapped selects recorded months/years, counts distinct wear dates, displays recorded garment days and exports a recap card; missing history is unknown, and purchase amounts without purchase dates cannot establish period spending.

Atmosphere Studio previews changes globally before Apply. Cancel/back discards the preview. It preserves all existing palettes, offers original/modern/literary themed text, multiplies OS text scaling by 1–1.3, renders subtle rain/snow/petal/firefly overlays, stops ambient loops in low-power/reduced-motion modes and controls primary-navigation haptics. Today shortcuts can be selected and reordered. Up to 10 local presets can be saved and settings JSON copied/imported; unsupported keys, versions, scenes, shortcut IDs, duplicate shortcuts and invalid scale values are rejected. No imported remote URLs, scripts, credentials or media are accepted. Ambient scenes are decoration, not weather information.

## Setup and data contract

Apply migrations 001–007 in timestamp order. Migration 007 adds `atelier_workspaces` with owner RLS, an invoker save function, reference checks, clothing-deletion pruning and private export inclusion. No existing table is replaced. Live SQL execution is not verified by mocked API tests.

- `GET /api/v1/atelier` returns a typed owner document or empty defaults.
- `PUT /api/v1/atelier` accepts `{"document": ...}`. Limits: 20 saved concepts, 10 versions per design, 20 capsules, 300 laundry records, 100 wishlist ideas, 200 journal entries and a 1.5MB API payload. Unknown fields are rejected.
- Owned UUID references are validated server-side in bounded batches. Guest IDs stay in their separate local workspace. Deleting a garment prunes capsule, laundry and journal references while preserving journal text and unrelated concepts/wishlist ideas.
- Guest privacy export includes the atelier document. Cloud export includes the table row. Account deletion cascades the owner row. Atmosphere settings/presets are device-local visual preferences and have their own JSON export.

## Reproduce verification

```powershell
cd D:\FITORA
$env:PYTHONPATH = 'backend'
python -m pytest backend/tests -q
cd mobile
..\.tooling\flutter\bin\flutter.bat test --no-pub
..\.tooling\flutter\bin\flutter.bat analyze --no-pub --no-fatal-infos
..\.tooling\flutter\bin\flutter.bat build web --release --no-pub --no-wasm-dry-run
```

Tests cover ownership rejection, bounds/history/schema validation, deletion-safe history, availability-aware inventory combinations, distinct-day recaps, scoped persistence, actual rendered pixel changes, autosave/undo/redo, optional wishlist prices, narrow-screen interaction, reversible appearance, import validation and low-power behavior. Tests do not prove live provider quality, RLS isolation or physical Android behavior.

## Remaining dependencies

The current local service configuration is missing/placeholder despite the user reporting external services ready. A working local configuration path or deployment location is needed; never paste secret keys into chat or Git. Live Supabase, AI, exported-file/share-sheet behavior and physical-device profiling remain release gates. Photo journaling, texture uploads, freeform pattern construction, 3D garments/avatars, advanced photography/runway, specialized try-on, AR/VR, social/moderation, merchant/weather feeds and audio remain tracked work, not represented by these 2D tools.
