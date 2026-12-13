# Evolution acceptance criteria

Targets are gates, not quality scores or completion claims. See [tracker](EVOLUTION_TRACKER.md) for current scope.

| Area | Acceptance evidence |
|---|---|
| Preservation | Existing Flutter/backend suites, taxonomy synchronization, theme/catalog retention and unchanged migration data; Android/iOS/web compile checks |
| Digital Closet integrity | No garment appears twice after moves; render only active loaded wardrobe IDs; retain unloaded placements; deleting furniture never deletes wardrobe data |
| Closet interactions | Real pointer long-press/drop changes persisted placement; accessible menu performs equivalent movement and reordering; section edits and palette/light controls visibly update the room |
| Closet persistence/privacy | Guest/account keys isolated; workspace changes prevent mutation; stale writers fail rather than overwrite; invalid JSON is not replaced; save errors remain visible |
| Visual quality | Original, readable furniture/layout language; actual browser screenshots at desktop and phone; no stretched garment imagery; no assertion that 2D is 3D |
| Accessibility | 390px at 140% text without overflow, semantic tooltips and non-drag actions; reduced-motion route behavior; physical screen-reader/keyboard task audit before release |
| Performance | Bounded section/reference counts, lazy section rendering and reused image cache; measured actual startup/frame/memory/battery on representative Android hardware before FPS or battery claims |
| Live services | Real Supabase migrations/auth/storage/export and cross-account read/write denial with separate test accounts; configured AI failures and cancellation; no simulated successful integration |
| Lens/AI intelligence | Explicit photo consent, deletion/retention, evaluated model/category/confidence behavior, owned/concept/merchant distinction, real outputs and error handling |
| Companions/voice | Original or licensed assets/voices, controls change rendered behavior, genuine provider speech/conversation, interruption/hide/disable, user-controlled memory; no fabricated character intelligence |
| Social | Real stored accounts/content; publication consent, private-media separation, block/report/moderation and visibility tests in the same slice; no fabricated engagement |
| Immersive/try-on | Licensed compatible assets/models, actual rendering/tracking/output, capability detection, 2D fallback, physical device validation and documented fit limitations |
| Magazine/media | Real downloadable outputs, explicit raster-PDF limitations, scoped drafts, image/deletion/error checks and existing JSON backup tests |
| Release | Signed artifacts, device tests, privacy/support/store documentation, monitoring/backups and actual beta feedback; no claim of store readiness from compilation alone |

Evidence must identify the tested commit and distinguish local tests, mocked service tests, live integration checks and physical-device validation. Blocked requirements remain open even when independent slices pass.
