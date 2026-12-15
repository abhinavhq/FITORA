# FITORA 3.0 architecture

The existing Flutter / Riverpod / GoRouter / Dio client and FastAPI / Supabase backend are retained. The initial audit found a working backend test suite, a successful CI debug APK, and a single-file frontend with limited interaction. Live authentication, RLS and AI are still unverified without credentials.

The new client separates `core` (typed models, state, API and persistence), `design` (tokens, illustration and reusable components), and `features` (Today, wardrobe, Studio, discovery, profile, authentication). GoRouter handles the application entry; the main dock preserves tab state. Existing endpoints remain supported.

Guest mode is an explicitly labeled local sample workspace, never a fallback that pretends live requests succeeded. Guest wardrobe edits, theme preferences and Studio drafts persist locally. Live mode uses authenticated backend calls; failures are visible. Personal and guest workspaces are isolated by account. AI is never simulated.

Studio is a real 2D flat-lay editor: normalized coordinates, position, scale, rotation, layer order, undo/redo and debounced draft persistence. PNG export captures the actual Flutter canvas. It makes no claims about physical fit or 3D reconstruction. A later isolated GLB viewer will require a licensed asset catalog and physical Android testing before activation.

Supabase remains the source of truth for private wardrobe data. Versioned migrations add Studio drafts and settings with ownership policies. Private image URLs are signed with the user's token; provider keys remain server-only. Current open release gates remain documented in DEVELOPMENT_STATUS.md.


## Living Fashion catalog and preference boundary
`backend/app/data/fashion_catalog.json` is canonical. `python tools/sync_catalog.py` emits the committed Dart map; CI runs `--check`. Category role overrides allow regional garments and one-pieces without deleting unknown custom categories. Inventory generation retains real item identifiers only and bounds returned candidates.

`StyleChoices` is a typed workspace document, separate from manually applied profile preferences. Client and backend implement the same transparent scoring contract. `PUT /api/v1/style-finder` validates known look IDs/options; the invoker RPC atomically upserts owner-scoped JSON and optionally merges profile keys. Reset deletes only the exploration document. Privacy exports include it. RLS/auth remain required, with no service-role access in the client.

Future immersive boundary: keep wardrobe IDs and scene selections in Flutter/domain services, pass only versioned scene/asset identifiers to a renderer adapter, and return camera/selection events. Renderer assets need provenance, scale, rig/skin compatibility, garment attachment data, LODs and memory budgets. A renderer failure must return to the working 2D Studio; a WebView model viewer must never be labeled headset VR. Specialized try-on is an asynchronous consented private-image job (upload, provider adapter, status, expiring result, deletion), separate from inventory recognition. No provider or renderer is wired yet; avoid placeholder success responses.


## Infinity creative/search modules
`core/creative.dart` owns typed moodboards, named fusions, real-data search and bounded inventory experimentation. `features/creative_lab.dart`, `fashion_search.dart` and `moodboards.dart` expose working routes without replacing existing Studio or AI/photo workflows. Search explicitly uses loaded data. Experiment scoring is precomputed per candidate; creativity adjusts the ranked pool, with a 16-item per-role cap and locked references preserved. The controller serializes collection saves and scopes local writes to the initiating workspace.

`backend/app/creative.py` validates collection document bounds and owner-visible wardrobe IDs; migration 004 adds owner RLS, an invoker save function, clothing-deletion reference cleanup and privacy export. Actual cloud schema execution is not claimed. `immersive_assets.py` and `immersive/asset_manifest.json` form an intake boundary only; the renderer/provider/hardware integrations are not implemented.


## Intelligence slice 1

`core/intelligence.dart` separates explicit memory/history/snapshots from derived Fashion DNA. The controller serializes saves and checks workspace identity before committing local state. A conversation screen is bound to its initiating workspace and cancels/hides when accounts change. Guest documents remain local; connected saves use authenticated owner documents and migration 006, which extends export.

`backend/app/stylist.py` loads optional owner wardrobe context itself and reserves existing atomic daily usage before external inference. Its configurable `ChatProvider` consumes actual compatible SSE deltas; NDJSON events distinguish context, text, clean completion and safe failure. Server-owned deterministic cards never use model-generated garment IDs. Native transport uses Dio; web transport uses Fetch/ReadableStream plus AbortController. Both support cancellation. Memory is passed only from an explicitly enabled user note; chat never silently updates long-term preferences. No photos, voice, fake inference, 3D or social service are introduced by this slice. Live verification remains a release gate.


## Creative/everyday and atmosphere modules

`core/atelier.dart` holds typed design concepts/versions, capsules, laundry records, wishlist ideas and journal entries. `features/garment_creator.dart` renders original 2D paths through Flutter canvas, with visible control changes, undo/redo and bounded version history. The controller caches draft edits in a separate scoped local key before a cloud save. Pending drafts are restored over the cloud draft until a matching successful save clears the cache. Guest/account documents remain isolated. Concept designs never become owned garment records automatically.

`backend/app/atelier.py` validates schemas and bounded owner references; migration 007 adds owner RLS, invoker storage, clothing-reference cleanup and export inclusion. `features/everyday.dart` computes available capsule combinations and distinct-day recaps from recorded data, then hands only current actual IDs to Studio. No merchant, weather or material inference is introduced.

`core/atmosphere.dart` owns validated versioned visual settings separately from cloud wardrobe documents. MaterialApp applies supported text themes/scaling and a pointer-transparent, finite-density ambient overlay; low power and reduced motion stop loops. Existing palettes remain authoritative. Live previews are separate from persisted settings, and import accepts only supported fields. Today renders the selected ordered shortcuts to implemented destinations.


## Eternity local-project recovery boundary

`core/project_backup.dart` validates a versioned, size-bounded archive of Magazine/Closet/Signature only. The UI exports selected saved documents through existing download/share helpers; import uses explicit pasted JSON and a review/confirmation. Restore writes one workspace-prefixed preference key inside `localWrites`, rechecks the reviewed raw snapshot, and never calls a cloud API. Closet revisions advance; Magazine stores and Signature editors reject stale writes from the same running app. Independent caches/tabs/processes and power-loss durability are not coordinated. No new package or migration is added.

Magazine pages optionally contain a validated `StyleSignature` snapshot. Older JSON omits it and remains compatible. Revisions and JSON copies preserve the snapshot; the shared Canvas renders it in PNG/raster PDF. Explicit update/remove avoid profile edits rewriting history. Canvas text styling is self-contained for export.

The reviewed `tools/feature_families.json` consolidates shared future systems and evidence scope. `build_feature_registry.py` retains all six briefs' original wording/contexts, validates evidence paths and produces deterministic Markdown/JSON. An umbrella status is never inherited by narrower unmapped requirements.


## Nexus continuation and archive integrity

The [Nexus architecture](docs/NEXUS_ARCHITECTURE.md) adds a typed read-only project index over existing records and existing editor routes. It has no duplicate project store and no cloud-completeness claim. The moodboard sheet now guards its initiating workspace independently.

Project Backup exports version 2 canonical per-module SHA-256 manifests while retaining explicitly unverified version 1 import. The already locked `crypto` 3.0.8 becomes direct. Archive content scope and confirmed single-document restore semantics remain unchanged; hashing is not authentication/encryption. No endpoint, migration or native permission is added.
