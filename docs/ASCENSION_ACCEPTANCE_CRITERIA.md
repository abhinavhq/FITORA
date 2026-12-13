# Ascension acceptance criteria

- Preserve all previous wardrobe, Studio, Magazine, Closet, planner, intelligence, authentication and privacy behavior. Run the complete Flutter/backend suites.
- Changes to Signature geometry, color and rotation must change rendered pixels. Transparent export must preserve alpha; paper mode must produce an opaque background.
- SVG must contain editable geometry, escaped user text and no external scripts/resources. Validate bounded schema, finite numbers and known presets before saving/export.
- Draft edits must not alter applied Profile state until explicit Apply. Legacy emblem selection must remain available and preserve the saved signature for future reuse.
- Persist by active workspace. Reject writes if workspace changes during queued work. Storage failure must produce a visible error rather than a success state.
- Verify phone interaction and exported bytes with widget tests; build release web and run Android/unsigned iOS CI. Treat compilation separately from physical-device testing.
- Registry generation must be deterministic, retain source locations and pass `python tools/build_feature_registry.py --check`. Never interpret indexed requirement counts as delivered features.
- Public social, cloud identity, native AR/VR, realistic try-on, commerce and store release require their own implementation, external prerequisites and acceptance evidence. This slice cannot close those gates.
