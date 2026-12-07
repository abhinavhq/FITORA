# FITORA INFINITY quality acceptance criteria

Every category targets excellent quality. No 100/100 score is assigned. Acceptance is evidence-based and incomplete until its gates pass. These are project targets, not claims about current performance.

| Category | Acceptance gate | Current evidence / remaining work |
|---|---|---|
| Visual realism and premium UI | Actual screenshots at phone/tablet/desktop sizes; original imagery; no stretched media; design review with 5 users | Photographic base and new compositions; visual review in progress; user evaluation pending |
| Creative outfit interactions | Locked items retained, active identifiers only, complete required roles; undoable transfer to Studio | Automated invariant tests; browser journey required |
| Unique brand identity | Consistent logo/wordmark/fonts/motion across app, launch and store assets | Existing brand assets preserved; expanded store/motion identity pending |
| Fashion variety | At least 75 distinct curated guides; custom category support; editable metadata | 79 curated guides and 148 categories; richer garment variations pending |
| Motion | State transitions communicate purpose; reduced motion honored; no task blocked by animation | Existing reduced motion; modal lifecycle regression tested; cinematic motion pending |
| Personalized discovery | Results traceable to real choices; inspect/edit/reset/disable; no invented percentages | Existing choice-based finder tested; richer preference signals pending |
| Realistic 3D environments | Licensed assets pass intake + geometry/rig review; working selection/dressing; measured Android load/memory/FPS | Intake contract only; no renderer or compatible assets supplied |
| AI virtual try-on | Authorized specialized provider; evaluated garment/identity preservation, latency, cost and deletion | No provider credentials or validated dataset; unavailable |
| AR | Runtime support and permissions; tracked accessory placement verified on supported physical devices | Unavailable; hardware/implementation pending |
| VR | Genuine immersive session, controllers/seated/exit controls and comfort tests on headset | Unavailable; headset/renderer implementation pending |
| UX and entertainment | Five-user task completion >=90%, clear recovery and no purchasing pressure | Functional tools implemented; usability evaluation pending |
| AI intelligence | Owned-ID validation, structured outputs, consent, traceable explanation; provider evaluation set | Existing vision adapter; live provider evaluation pending; new experiments are explicitly rule-based |
| Performance | Search p95 <100ms for 1,000 loaded records; experiment p95 <250ms for 100 items on target Android; 60 FPS where capable; defined VR-specific targets | Local engine benchmark to be recorded; physical-device/browser profiling pending |
| Accessibility | WCAG AA contrast; keyboard/screen-reader tasks; 390px at 140% text without overflow; reduced motion | Contrast/widget coverage; full assistive-tech audit pending |
| Security and privacy | Two-account isolation; RLS; bounded payloads; consent; export/delete verification | Mocked authorization/ownership tests, migrations; live RLS/deletion audit pending |
| Reliability | Relevant regression tests and Android/web builds pass; offline/errors/retries verified; no indefinite loading | CI and local checks reported per commit; real service interruption tests pending |
| Commercial sustainability | Measured per-request cost + margin/quotas; validated demand/pricing; verified billing/refunds | No billing integration or customer validation; hypothetical pricing is not a shipped offer |

## Milestone completion
A milestone requires code, working routes/interactions, appropriate tests, screenshots, known limitations and reproducible verification. Compilation is not physical-device validation. Asset metadata validation is not a functioning 3D experience. Cloud persistence is not verified until the migration and two-account round trips run against a configured project.
