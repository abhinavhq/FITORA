# Nexus acceptance criteria

- Preserve existing tests, catalog/theme counts, editor behavior, guest separation and native runners. Re-run baseline, full regression and required builds.
- Index only actual loaded/saved projects; do not invent recency, ownership, timestamps, social activity or synchronization. ID collisions across project kinds must remain distinct.
- Search must match every query word across title/detail/type, filters must change results, visible rows must be batched, and refresh/editor return must read current sources.
- Each advertised resume route must use the real existing project or current draft. Re-resolve IDs before navigation and show an error if missing. Do not duplicate editions or silently overwrite unrelated projects.
- Workspace changes must hide the old library and moodboard contents and prevent saving old selections into another workspace. Corrupt local modules must warn without deleting their raw data or hiding valid unrelated projects.
- Version 2 archives require exact per-module manifest coverage, canonical byte counts and SHA-256 checksums. Content changes and invalid manifests must fail before restoration. Whitespace/key reordering must preserve verification.
- Version 1 remains compatible but cannot claim checksum verification; re-export produces validated version 2. Unknown versions and mixed legacy/integrity claims must fail.
- Explain that checksums are not authentication/encryption and do not protect creator/date metadata or prevent malicious recomputation. Preserve explicit review, confirmation, size bounds and current three-module coverage.
- Test actual editor navigation/save, privacy transitions, empty/error states and 390px/140% text. Inspect actual screenshots and refine defects; measure performance before claiming benchmarks.
- Analyzer must have no errors/warnings; disclose informational notices. Run full Flutter/backend suites, registry/evidence drift checks, release web, Android debug/signing guard and unsigned iOS CI. Compilation is separate from devices and live services.
- Full social, AI orchestration, realistic try-on, licensed immersive assets, cloud sync and store readiness remain separate gates. Do not classify them complete because this navigation/recovery milestone passes.
