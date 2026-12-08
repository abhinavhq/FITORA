# Login interface — 2026-12-08

The header now exposes Sign in for guests; Profile provides the same account entry. The login interface remains visible in unconfigured builds, with a clear service-unavailable state and disabled submission. Guest exploration stays available without claiming a successful login.

## Implemented
- Responsive account screen with editorial imagery on wide layouts and a scrollable phone layout.
- Email/password login, account creation with password confirmation, password visibility, keyboard submission and autofill hints.
- Forgot-password mode with email validation and generic reset-email confirmation.
- Inline provider errors/retry, pending-request feedback, and disabled repeat submission/mode changes while a request is pending.
- Registration handles both confirmation-required responses and immediately established sessions. Successful authentication calls the existing account workspace transition; guest data is not merged into the private account.
- Production actions use Supabase. An injectable gateway is used only in automated tests; no production fake account or authentication bypass is added.

## Verification
All 57 Flutter tests passed locally, including seven new account tests for unavailable services, validation/password visibility, sign-in failure and successful retry, registration confirmation/password mismatch, recovery, pending submission and 390px/140% text layout. The existing app journey now verifies header entry into the visible form and return to the unchanged guest workspace. Real email delivery, account creation, authenticated cloud hydration and password-reset redirects still require verification against a configured Supabase project. No real credentials are entered during UI testing.

Use the connected frontend instructions in README.md for actual account access. Password reset sends an email through Supabase; completing recovery depends on the project's configured redirect destination.


The release web build passed. Actual browser review verified the header entry, visible unavailable-service state, switching between sign-in/registration/recovery, and return to the guest workspace. Wide and 390px phone screenshots are in docs/screenshots/login-desktop.jpg and login-phone.jpg. Account submission was not attempted against a live provider.
