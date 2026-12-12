# Private service verification

Use a disposable Supabase **test project**, all seven migrations applied in order, and two existing confirmed email/password test accounts. Do not use personal accounts or production data. This opt-in tool writes only randomly identified probe garments and one tiny generated JPEG, then deletes those artifacts. Existing profiles, drafts, collections and wardrobe records are not modified.

Create ignored `integration.local.json` at the repository root:

```json
{
  "test_project": true,
  "supabase_url": "https://YOUR_PROJECT.supabase.co",
  "public_key": "YOUR_PUBLISHABLE_OR_LEGACY_ANON_KEY",
  "accounts": [
    {"email": "", "password": ""},
    {"email": "", "password": ""}
  ]
}
```

Keep the actual file and account credentials outside Git. Never use a service-role/secret key: that would invalidate owner-policy checks. `test_project: true` is an operator acknowledgement, not automatic detection that an endpoint is disposable. Use a different path with `--config` if needed; ensure it is excluded from source control too.

From PowerShell at the repository root, with backend dependencies installed:

```powershell
python tools/verify_private_services.py
python tools/verify_private_services.py --run
```

The first command validates configuration without network requests. `--run` signs in both accounts, refreshes their sessions, checks authenticated identities and reads the tables expected from migrations 001–007. It creates a garment as account A, confirms account B cannot read/change/insert it, uploads a generated private JPEG as A, checks owner signing and cross-account photo/signing denial, and verifies exports include the garment for A and exclude it for B. It performs direct Supabase calls so API filtering cannot conceal a broken wardrobe/storage policy. This follows Supabase's [private download boundary](https://supabase.com/docs/guides/storage/serving/downloads) and [storage signing contract](https://supabase.com/docs/reference/self-hosting-storage/generate-a-presigned-url-to-retrieve-an-object).

Reports contain static check labels, pass/fail/blocked state and cleanup status; they omit credentials, account IDs, email addresses, upstream bodies and signed URLs. A failure still attempts cleanup. Successful DELETE responses are followed by reads to check removal. If cleanup reports failure, inspect the test project for `FITORA isolation probe` clothing and `fitora-probe-*.jpg` objects; do not rerun indefinitely against an outage. Test account sessions are created; this tool does not delete accounts or existing sessions.

The automated MockTransport tests verify the driver's leak detection, cleanup failure detection and report redaction. They are not real Supabase/RLS evidence. The tool also does not establish isolation for every private document function, offline app sync, SMTP/recovery, account deletion, AI provider quality, end-to-end encryption, public-social authorization or physical-device behavior. Those require additional independent checks before release.
