# Evolution implementation tracker

Updated 13 December 2026. The [full brief](EVOLUTION_BRIEF.md) extends the [Social Universe](SOCIAL_UNIVERSE_TRACKER.md) and [NEXT GEN](NEXT_GEN_TRACKER.md) roadmaps; neither is complete. [Acceptance criteria](EVOLUTION_ACCEPTANCE_CRITERIA.md) define evidence rather than quality scores.

## Repository audit and continuity

Reviewed the current architecture, feature boundaries, local persistence, development/design/acceptance documents, seven migration contracts, API surfaces, asset boundaries, tests and CI. Existing baseline is 107 Flutter and 63 backend tests. The Magazine commit `63f6e70` passed all [CI jobs](https://github.com/abhinavhq/FITORA/actions/runs/49129708050), including Android debug, unsigned iOS release, release web and unsigned Android release rejection. Live Supabase/RLS, specialized models, licensed 3D assets and physical-device evidence remain missing. No legacy feature, taxonomy, palette or private cloud schema is removed.

Digital Closet Twin is the chosen unblocked slice: existing wardrobe records and actual care/wear data can support a useful 2D organization experience without fabricating models, camera recognition, community data or merchant inventory. No new package or native capability is introduced.

## Implemented slice

- Original 2D closet surfaces: a hanging rail with drawn hangers, folded shelf and accessory cabinet; Linen, Sage and Midnight room palettes, with a visual tint slider. These are illustrations and layout metadata, not 3D furniture or physical lighting.
- Up to 12 editable named sections, furniture choices and section ordering. Removing a section returns its displayed garments to the unplaced area without deleting clothing.
- Real long-press drag between section targets plus accessible Organize menu actions for placement/unplacing and earlier/later ordering.
- Current loaded wardrobe remains authoritative. Archived/removed/unloaded IDs are not rendered; retained placements allow partially loaded records or unarchived garments to return without silently losing organization. Garment concepts are never inserted into owned inventory.
- Search by name/color/category; favorites, ready-to-wear, care/repair and recorded-wear filters. “Unworn in records” means no logged wear-days, not an inference about actual garment use.
- Local workspace-scoped persistence with schema bounds, revision conflicts, visible errors and corrupt-data preservation. Layouts are not cloud-synced or included in server exports; clearing device/site data removes them. No separate encryption or privacy certification is claimed.
- Shared local write queue extracted from Magazine without changing its persisted schema. It serializes closet/Magazine writes, clears completed futures and recovers after failed operations.
- Entry points in Wardrobe and universal search; existing primary navigation remains intact.

## Verification

Local regression: 116 Flutter tests and 63 backend tests passed. Tests cover placement invariants, real-record visibility, archived/unloaded references, workspace separation, stale-writer conflicts, corrupted storage, accessible placement, actual long-press drop and narrow/large-text views. Magazine regressions are rerun for the queue extraction. Analyzer completed with no errors/warnings (informational notices remain), and the initial release web build passed. Browser review covered desktop and 390px layouts, Organize placement and reload persistence with no captured console warnings/errors. A subsequent polish pass moved room controls into progressive disclosure; 16 focused closet/Magazine tests passed afterward. Final native CI is recorded separately; compilation is not physical-device or live-service validation.

## Remaining phases

| Phase | State / dependencies |
|---|---|
| Production foundation | Existing hardening preserved; live two-account service tests, privacy review, signing and device profiling remain open |
| Social completion | Public/private profiles, feeds, posting, follows, messages, communities and moderation remain unimplemented |
| Lens/Camera | Existing configured image-recognition adapter preserved; live preview, segmentation, embeddings, visual search and advanced photography need implementation/evaluation |
| Companion | No animated AI character or licensed voice integration; optional original 2D character is a future independent slice |
| Fashion intelligence | Existing explicit DNA/provider streaming retained; Oracle/Genome/Translator/agents require separate evidence and consented integrations |
| Creative experiences | First 2D closet delivered in code; Blueprint, Time Capsule, freeform vision boards, richer Encyclopedia/Simulator/Creator OS remain planned |
| Aesthetic evolution | Existing shaders/themes/reduced motion preserved; spatial effects, authored environments/audio and richer personalization remain planned |
| Virtual try-on | No specialized model deployment or validated output; do not represent existing samples as try-on |
| Dreamscape/3D/AR/VR | Requires genuine compatible assets, renderer, capabilities and hardware validation |
| Play/Connect | Real games and consented real-world/community data remain future work; no fabricated activity |
| Production release | Beta users, accessibility/device/security reviews, monitoring, signed artifacts and store compliance required |

No phase is assigned an unsupported 100/100 implementation score. The entire Evolution roadmap is not complete.

Closet sections reveal garments in batches of 12. This bounds initial card construction; it is not a measured FPS/battery improvement. Room settings are progressively disclosed so the wardrobe stays the main focus.
