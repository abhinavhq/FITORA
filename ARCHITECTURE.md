# FITORA 3.0 architecture

The existing Flutter / Riverpod / GoRouter / Dio client and FastAPI / Supabase backend are retained. The initial audit found a working backend test suite, a successful CI debug APK, and a single-file frontend with limited interaction. Live authentication, RLS and AI are still unverified without credentials.

The new client separates `core` (typed models, state, API and persistence), `design` (tokens, illustration and reusable components), and `features` (Today, wardrobe, Studio, discovery, profile, authentication). GoRouter handles the application entry; the main dock preserves tab state. Existing endpoints remain supported.

Guest mode is an explicitly labeled local sample workspace, never a fallback that pretends live requests succeeded. Guest wardrobe edits, theme preferences and Studio drafts persist locally. Live mode uses authenticated backend calls; failures are visible. Personal and guest workspaces are isolated by account. AI is never simulated.

Studio is a real 2D flat-lay editor: normalized coordinates, position, scale, rotation, layer order, undo/redo and debounced draft persistence. PNG export captures the actual Flutter canvas. It makes no claims about physical fit or 3D reconstruction. A later isolated GLB viewer will require a licensed asset catalog and physical Android testing before activation.

Supabase remains the source of truth for private wardrobe data. Versioned migrations add Studio drafts and settings with ownership policies. Private image URLs are signed with the user's token; provider keys remain server-only. Current open release gates remain documented in DEVELOPMENT_STATUS.md.
