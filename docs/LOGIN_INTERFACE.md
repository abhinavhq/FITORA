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


## Login-first entry and motion update
New installations and existing installations without a saved entry choice open the login interface. Continue as guest persists `accountWelcomeDismissed` and reveals the existing workspace; it does not import, delete or rewrite wardrobe contents. Returning guests retain their choice, and can still open Sign in from the header. Authenticated sessions open their account workspace.

Finite motion adds a 420ms login entrance, 220ms account-form resizing and tab/selection transitions, plus 150ms card hover/press feedback. These are state-driven interactions, not looping decoration. Profile reduced motion and the system disable-animations preference skip motion; the same keyboard/tap semantics remain available. Existing Studio transformations are unchanged.

All 60 Flutter tests passed locally. New coverage verifies initial login, guest-choice persistence across restoration without inventory changes, entrance completion/reduced-motion bypass, and actual pointer tap behavior with press feedback disabled by system settings. Existing login validation/recovery, wardrobe, Studio and phone/text-scale regressions remain in the suite.


## Resumed combined animation update — 2026-12-10
The current workspace also contains a warm cozy visual treatment, spring/stagger/typewriter effects, optional ambient dust/steam, day/night themes, local notification tips, activity/badges and atmosphere controls. These edits are retained with the login-first flow. Ambient loops can be disabled in Settings and are suppressed by reduced motion; earlier finite-only motion notes describe the prior implementation. Layering temperatures are explicitly labeled example presets, not live weather. Local activity and notification state are device/workspace data, not push notifications or cloud-synced analytics. The offline indicator is a preview setting, not a network-disconnection control. Live Supabase account flows remain unverified.
