# AI and asset cost boundaries

Updated 2026-12-07. No current vendor price or monthly bill is claimed. Obtain current provider pricing before deployment.

Style Finder, category lookup, editorial browsing and deterministic inventory outfits have **zero inference calls**. The twelve bundled images were generated once during development with the built-in image_gen tool; no generation credential or recurring image endpoint is bundled into the application. Build-time asset generation charges/subscription usage are separate from runtime operating cost.

Existing recognition/Fit Check uses the configured vision provider only after consent. Estimate monthly inference cost as successful + failed billable requests multiplied by measured per-request input/output cost, then add retries, private storage, egress and hosting. Measure image resizing/tokenization, model and response length with a real deployment before assigning INR budgets. Existing usage controls are not a full audited production spending guard; live limits and billing alerts remain release work.

Specialized virtual try-on would add per-job provider cost and private result storage/egress; use an asynchronous job with bounded retries and explicit user request. Do not automatically generate expensive try-on output from every preference swipe. Future avatar/3D work has asset licensing, authoring/retargeting and GPU/device-testing costs even when runtime inference is absent. AR/VR adds device validation and ongoing platform maintenance.

Deployment gates: set service-side quotas and billing alerts, measure p50/p95 latency and failure cost, test retry idempotency and consent/deletion, then document verified unit cost with date/currency/provider. No paid provider was provisioned in this milestone.
