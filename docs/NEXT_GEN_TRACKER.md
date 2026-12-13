# NEXT GEN implementation tracker

Updated 13 December 2026. The [full directive](NEXT_GEN_BRIEF.md) extends the [Social Universe tracker](SOCIAL_UNIVERSE_TRACKER.md); neither roadmap is complete.

## Audit and chosen slice

Retained Flutter core/design/features, the FastAPI/Supabase boundaries, native runners, taxonomy, themes and existing tests. Live Supabase and device gates remain unresolved. Magazine is an independent, unblocked signature slice built on existing wardrobe/journal content rather than fake social content. No prior workspace data or schema is reset, and no cloud migration is required for this local feature.

Composition: original warm editorial paper, oversized Playfair headlines, asymmetric garment layouts, clear private-draft labels and restrained controls. Editor controls retain normal accessibility scaling; the fixed print canvas has fixed typography to preserve export layout. All three layouts are tested at phone width with long text and zero/four garment references.

## Implemented

- Magazine library: at most 10 editions, isolated guest/account local keys, safe corrupt-data handling and serialized writes across library/editor instances.
- Editor: 1–6 pages, Cover/Editorial/Contact sheet, Terra/Ink/Sage palettes, title/headline/note editing, up to four actual wardrobe references per page, optional real journal text, page ordering/removal, 40-step undo/redo, 500ms debounced autosave and six explicit revisions.
- Export: actual Flutter canvas PNG and multi-page raster PDF, image disposal, preloading/error handling, workspace checks before exporting, existing web download/native sharing adapters.
- Editable JSON backup/import: validated bounds, import as a new local copy, no creation of owned clothing, no network requests or embedded signed URLs.
- Navigation: Create hub and universal-search entry; no new primary dock destination.
- Dependency: pdf 3.13.1, Apache-2.0; pure Dart for Android/iOS/web. Flutter lockfile includes transitive packages. No printing plugin or remote rendering service added.

## Verification boundary

Final local regression run passed 107 Flutter tests and 63 backend tests. The seven Magazine tests include the final JSON import and artifact-writing checks. Analysis and web/native build results are recorded separately; test passage is not proof of physical-device or live-service behavior. New tests cover isolation, write serialization, corrupt-data preservation, capacity recovery, long-text layouts, autosave, undo/redo, revisions, real PNG bytes and PDF page structure. Backend code and all seven migrations are unchanged in this slice.

PDF pages are images: no selectable/tagged text. Native compute can isolate PDF encoding; web remains on the UI thread, bounded to six pages. Preview truncation is explicit. A generated PDF structure check is not independent parser/device/share verification. Physical devices, native sharing and all cloud integration remain separate gates. Local drafts are not encrypted independently of the device profile and are excluded from server privacy exports; delete local editions or clear app/site storage to remove them.

## Remaining phases and gates

| Phase | Required evidence / remaining scope |
|---|---|
| Foundation | Live two-account Supabase/auth/storage/RLS/export, physical-device profiling and accessibility audit |
| Social | Genuine profiles/feed/posting/follows/comments/messages, consent, blocking/reporting/moderation and verified visibility together |
| Signature creative | Magazine collaboration/publishing, freeform drag editing, image import/cropping, richer Archive, real-time Style Duet |
| Advanced creative | Fabric Lab, Designer Pro, collection builder, genuine media rendering/Cinema |
| AI | Evaluated multimodal/semantic/voice tools, provider setup, costs, consent and deletion |
| Living aesthetics | Authored environments, icons, typography and audio with licensing, performance and reduced-motion controls |
| Play | Actual optional games, transparent learning/progression, saved progress; no fabricated participants |
| Lifestyle | Authorized calendar/weather/widgets/share integrations and platform testing |
| Immersive | Licensed compatible assets, renderer, genuine try-on, AR/VR and physical-device validation |
| Commercial/beta | Real user feedback, signed builds, privacy policies, monitoring, store/payment compliance |

No 100/100 implementation scores are assigned. Workspaces remain private/local unless the user explicitly exports; an export is not social publishing.
