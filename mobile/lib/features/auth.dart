import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/api.dart';
import '../core/controller.dart';
import '../design/components.dart';
import '../design/cozy_illustrations.dart';
import '../design/garment_art.dart';
import '../design/motion.dart';
import '../design/tokens.dart';

/// Production adapter; tests inject a gateway without authenticating a real user.
abstract class AccountGateway {
  bool get available;
  Future<void> signIn(String email, String password);
  Future<bool> signUp(String email, String password);
  Future<void> resetPassword(String email);
}

class SupabaseAccountGateway implements AccountGateway {
  @override
  bool get available => configured;
  @override
  Future<void> signIn(String email, String password) async {
    await Supabase.instance.client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  @override
  Future<bool> signUp(String email, String password) async =>
      (await Supabase.instance.client.auth.signUp(
        email: email,
        password: password,
      )).session !=
      null;
  @override
  Future<void> resetPassword(String email) =>
      Supabase.instance.client.auth.resetPasswordForEmail(email);
}

Future<void> showAuth(BuildContext context, AppController app) => Navigator.of(
  context,
).push(CozyPageRoute<void>(builder: (_) => LoginPage(app: app)));

enum AccountMode { signIn, register, recovery }

class LoginPage extends StatefulWidget {
  final AppController app;
  final AccountGateway? gateway;
  final Future<void> Function()? onContinueGuest;
  final Future<void> Function()? onAuthenticated;
  const LoginPage({
    super.key,
    required this.app,
    this.gateway,
    this.onContinueGuest,
    this.onAuthenticated,
  });
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  var form = GlobalKey<FormState>();
  final email = TextEditingController(),
      password = TextEditingController(),
      confirmation = TextEditingController();
  final emailFocus = FocusNode(),
      passwordFocus = FocusNode(),
      confirmFocus = FocusNode();
  late final AccountGateway gateway =
      widget.gateway ?? SupabaseAccountGateway();
  AccountMode mode = AccountMode.signIn;
  bool busy = false, visible = false, typing = false, curtainReveal = false;
  int shakeCount = 0, successBurst = 0;
  Offset pointer = const Offset(0.5, 0.35);
  String? error, message;

  bool get registering => mode == AccountMode.register;
  bool get recovering => mode == AccountMode.recovery;
  bool get emailValid => emailError(email.text) == null;
  bool get passwordValid =>
      password.text.isNotEmpty && (!registering || password.text.length >= 8);
  bool get anyFocused =>
      emailFocus.hasFocus || passwordFocus.hasFocus || confirmFocus.hasFocus;

  @override
  void initState() {
    super.initState();
    for (final node in [emailFocus, passwordFocus, confirmFocus]) {
      node.addListener(() {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    confirmation.dispose();
    emailFocus.dispose();
    passwordFocus.dispose();
    confirmFocus.dispose();
    super.dispose();
  }

  String? emailError(String? value) =>
      value == null ||
          !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())
      ? 'Enter a valid email address.'
      : null;

  void changeMode(AccountMode value) {
    if (busy) return;
    setState(() {
      mode = value;
      error = null;
      message = null;
      password.clear();
      confirmation.clear();
      visible = false;
      form = GlobalKey<FormState>();
    });
  }

  Future<void> _playCurtainThen(Future<void> Function() next) async {
    if (!widget.app.motionReduced && widget.app.ambientEnabled) {
      setState(() => curtainReveal = true);
      await Future<void>.delayed(MotionTokens.medium);
    }
    await next();
  }

  Future<void> finishSignIn() async {
    TextInput.finishAutofillContext();
    setState(() => successBurst++);
    await _playCurtainThen(() async {
      await (widget.onAuthenticated ?? widget.app.enterAccount)();
      if (mounted) {
        if (widget.onContinueGuest != null) {
          await widget.app.dismissWelcome();
        } else {
          Navigator.pop(context);
        }
      }
    });
  }

  Future<void> continueAsGuest() async {
    if (busy) return;
    await _playCurtainThen(() async {
      if (widget.onContinueGuest != null) {
        await widget.onContinueGuest!();
      } else if (mounted) {
        Navigator.pop(context);
      }
    });
  }

  Future<void> submit() async {
    if (busy || !gateway.available) return;
    if (!form.currentState!.validate()) {
      setState(() => shakeCount++);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
      message = null;
    });
    try {
      if (recovering) {
        await gateway.resetPassword(email.text.trim());
        if (mounted) {
          setState(() {
            successBurst++;
            message =
                'If an account exists for this address, a password reset email will arrive. Follow its link to continue.';
          });
        }
      } else if (registering) {
        final signedIn = await gateway.signUp(email.text.trim(), password.text);
        if (signedIn) {
          await finishSignIn();
        } else if (mounted) {
          changeAfterRegistration();
        }
      } else {
        await gateway.signIn(email.text.trim(), password.text);
        await finishSignIn();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = FitoraApi.error(e);
          shakeCount++;
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void changeAfterRegistration() {
    setState(() {
      mode = AccountMode.signIn;
      password.clear();
      confirmation.clear();
      successBurst++;
      message = 'Check your email to confirm your account, then sign in.';
    });
  }

  Widget _glowField({required bool focused, required Widget child}) {
    final scheme = Theme.of(context).colorScheme;
    final reduced = widget.app.motionReduced;
    return AnimatedContainer(
      duration: reduced ? Duration.zero : MotionTokens.medium,
      curve: MotionTokens.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CozyRadius.md + 2),
        boxShadow: focused && !reduced
            ? [
                BoxShadow(
                  color: scheme.secondary.withValues(alpha: .28),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: child,
    );
  }

  Widget formPanel(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reduced = widget.app.motionReduced;
    final heading = recovering
        ? 'A fresh start.'
        : registering
        ? 'Make it yours.'
        : 'Welcome back.';
    return AutofillGroup(
      child: CozyGlassCard(
        padding: const EdgeInsets.all(28),
        borderRadius: CozyRadius.xl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CozySpringPop(
                  reduced: reduced,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const BrandMark(size: 36),
                  ),
                ),
                const Spacer(),
                CozyCornerScene(
                  size: 92,
                  focused: anyFocused,
                  typing: typing,
                  valid: emailValid && (recovering || passwordValid),
                  hasError: error != null,
                ),
              ],
            ),
            const SizedBox(height: 18),
            CozyStaggerReveal(
              index: 0,
              reduced: reduced,
              child: const Eyebrow('YOUR PRIVATE FASHION WORLD'),
            ),
            const SizedBox(height: 12),
            CozyTypewriterHeading(
              heading,
              reduced: reduced,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 10),
            CozyStaggerReveal(
              index: 1,
              reduced: reduced,
              child: Text(
                recovering
                    ? 'Enter your email and we’ll send a recovery link.'
                    : registering
                    ? 'Create a personal account for your wardrobe and creative collections.'
                    : 'Sign in to your wardrobe, saved looks and creative collections.',
              ),
            ),
            const SizedBox(height: 20),
            if (!recovering)
              CozyStaggerReveal(
                index: 2,
                reduced: reduced,
                child: Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Sign in'),
                      selected: !registering,
                      onSelected: busy
                          ? null
                          : (_) => changeMode(AccountMode.signIn),
                    ),
                    ChoiceChip(
                      label: const Text('Create account'),
                      selected: registering,
                      onSelected: busy
                          ? null
                          : (_) => changeMode(AccountMode.register),
                    ),
                  ],
                ),
              ),
            if (!gateway.available)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: .65),
                    borderRadius: BorderRadius.circular(CozyRadius.md),
                  ),
                  child: const Text(
                    'Account services are not connected in this build. You can explore as a guest; sign-in will be available in a connected build.',
                  ),
                ),
              ),
            const SizedBox(height: 16),
            CozyShake(
              triggerCount: shakeCount,
              reduced: reduced,
              child: AnimatedSize(
                duration: reduced ? Duration.zero : MotionTokens.medium,
                alignment: Alignment.topCenter,
                curve: MotionTokens.easeOutCubic,
                child: Form(
                  key: form,
                  child: Column(
                    children: [
                      CozyStaggerReveal(
                        index: 3,
                        reduced: reduced,
                        child: _glowField(
                          focused: emailFocus.hasFocus,
                          child: TextFormField(
                            key: const ValueKey('login-email'),
                            controller: email,
                            focusNode: emailFocus,
                            enabled: !busy,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: recovering
                                ? TextInputAction.done
                                : TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            autocorrect: false,
                            enableSuggestions: false,
                            maxLength: 254,
                            decoration: InputDecoration(
                              labelText: 'Email address',
                              prefixIcon: const Icon(Icons.mail_outline),
                              suffixIcon: emailValid
                                  ? Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: CozyCheckmark(
                                        color: scheme.primary,
                                        size: 18,
                                      ),
                                    )
                                  : null,
                              counterText: '',
                            ),
                            onChanged: (_) => setState(() => typing = true),
                            validator: emailError,
                            onFieldSubmitted: recovering
                                ? (_) => submit()
                                : null,
                          ),
                        ),
                      ),
                      if (!recovering) ...[
                        const SizedBox(height: 16),
                        CozyStaggerReveal(
                          index: 4,
                          reduced: reduced,
                          child: _glowField(
                            focused: passwordFocus.hasFocus,
                            child: TextFormField(
                              key: const ValueKey('login-password'),
                              controller: password,
                              focusNode: passwordFocus,
                              enabled: !busy,
                              obscureText: !visible,
                              autocorrect: false,
                              enableSuggestions: false,
                              autofillHints: [
                                registering
                                    ? AutofillHints.newPassword
                                    : AutofillHints.password,
                              ],
                              textInputAction: registering
                                  ? TextInputAction.next
                                  : TextInputAction.done,
                              decoration: InputDecoration(
                                labelText: 'Password',
                                helperText: registering
                                    ? 'Use at least 8 characters.'
                                    : null,
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (passwordValid)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          right: 2,
                                        ),
                                        child: CozyCheckmark(
                                          color: scheme.primary,
                                          size: 16,
                                        ),
                                      ),
                                    IconButton(
                                      tooltip: visible
                                          ? 'Hide password'
                                          : 'Show password',
                                      onPressed: () =>
                                          setState(() => visible = !visible),
                                      icon: Icon(
                                        visible
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              onChanged: (_) => setState(() => typing = true),
                              validator: (v) => v == null || v.isEmpty
                                  ? 'Enter your password.'
                                  : registering && v.length < 8
                                  ? 'Use at least 8 characters.'
                                  : null,
                              onFieldSubmitted: registering
                                  ? null
                                  : (_) => submit(),
                            ),
                          ),
                        ),
                        if (registering) ...[
                          const SizedBox(height: 16),
                          _glowField(
                            focused: confirmFocus.hasFocus,
                            child: TextFormField(
                              key: const ValueKey('login-confirmation'),
                              controller: confirmation,
                              focusNode: confirmFocus,
                              enabled: !busy,
                              obscureText: !visible,
                              autocorrect: false,
                              enableSuggestions: false,
                              autofillHints: const [AutofillHints.newPassword],
                              textInputAction: TextInputAction.done,
                              decoration: InputDecoration(
                                labelText: 'Confirm password',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon:
                                    confirmation.text.isNotEmpty &&
                                        confirmation.text == password.text
                                    ? Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: CozyCheckmark(
                                          color: scheme.primary,
                                          size: 18,
                                        ),
                                      )
                                    : null,
                              ),
                              onChanged: (_) => setState(() => typing = true),
                              validator: (v) => v != password.text
                                  ? 'Passwords do not match.'
                                  : null,
                              onFieldSubmitted: (_) => submit(),
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer.withValues(alpha: .45),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(error!, style: TextStyle(color: scheme.error)),
                  ),
                ),
              ),
            if (message != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Semantics(
                  liveRegion: true,
                  child: Row(
                    children: [
                      CozyCheckmark(color: scheme.primary, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(message!)),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 22),
            CozySpringPop(
              delay: const Duration(milliseconds: 220),
              reduced: reduced,
              child: CozyParticleBurst(
                burstKey: successBurst,
                child: SizedBox(
                  width: double.infinity,
                  child: MotionPress(
                    reduced: reduced,
                    child: FilledButton(
                      onPressed: busy || !gateway.available ? null : submit,
                      child: AnimatedSwitcher(
                        duration: reduced ? Duration.zero : MotionTokens.fast,
                        child: busy
                            ? const SizedBox(
                                key: ValueKey('busy'),
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                recovering
                                    ? 'Send reset email'
                                    : registering
                                    ? 'Create my account'
                                    : 'Sign in to FITORA',
                                key: ValueKey(mode),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (!recovering && !registering)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: busy
                      ? null
                      : () => changeMode(AccountMode.recovery),
                  child: const Text('Forgot password?'),
                ),
              ),
            if (recovering)
              TextButton(
                onPressed: busy ? null : () => changeMode(AccountMode.signIn),
                child: const Text('Back to sign in'),
              ),
            const SizedBox(height: 12),
            Center(
              child: MotionPress(
                reduced: reduced,
                child: TextButton(
                  onPressed: busy ? null : continueAsGuest,
                  child: const Text('Continue as guest'),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Guest edits stay in their own workspace and are not automatically imported into an account.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduced = widget.app.motionReduced;
    final ambient = widget.app.ambientEnabled;
    final px = (pointer.dx - 0.5) * 16;
    final py = (pointer.dy - 0.5) * 12;

    return MotionPreferences(
      reduced: reduced,
      ambient: ambient,
      child: PopScope(
        canPop: !busy,
        child: Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            automaticallyImplyLeading: widget.onContinueGuest == null,
            title: const Text('Your FITORA account'),
          ),
          extendBodyBehindAppBar: true,
          body: CozyCurtainReveal(
            trigger: curtainReveal,
            child: LayoutBuilder(
              builder: (context, constraints) => MouseRegion(
                onHover: (e) {
                  if (constraints.maxWidth <= 0 || constraints.maxHeight <= 0) {
                    return;
                  }
                  setState(() {
                    pointer = Offset(
                      (e.localPosition.dx / constraints.maxWidth).clamp(0, 1),
                      (e.localPosition.dy / constraints.maxHeight).clamp(0, 1),
                    );
                  });
                },
                child: CozyBackdrop(
                  pointerOffset: pointer,
                  showDust: true,
                  showCursorGlow: true,
                  child: SafeArea(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1050),
                          child: constraints.maxWidth > 800
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Transform.translate(
                                        offset: reduced
                                            ? Offset.zero
                                            : Offset(-px * .6, -py * .6),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            CozyRadius.xl,
                                          ),
                                          child: Stack(
                                            children: [
                                              SizedBox(
                                                height: 690,
                                                width: double.infinity,
                                                child: Image.asset(
                                                  'assets/runtime/editorial-vintage.webp',
                                                  fit: BoxFit.cover,
                                                  cacheWidth: 900,
                                                  semanticLabel:
                                                      'AI-generated fashion editorial',
                                                ),
                                              ),
                                              Positioned(
                                                left: 20,
                                                right: 20,
                                                bottom: 20,
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        CozyRadius.md,
                                                      ),
                                                  child: const ColoredBox(
                                                    color: Color(0xCC1B1411),
                                                    child: Padding(
                                                      padding: EdgeInsets.all(
                                                        18,
                                                      ),
                                                      child: Text(
                                                        'Fashion Without Limits.\nGolden hour warmth · AI-generated editorial inspiration',
                                                        style: TextStyle(
                                                          color: Colors.white,
                                                          height: 1.6,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 40),
                                    Expanded(
                                      child: Transform.translate(
                                        offset: reduced
                                            ? Offset.zero
                                            : Offset(px * .35, py * .35),
                                        child: formPanel(context),
                                      ),
                                    ),
                                  ],
                                )
                              : ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 480,
                                  ),
                                  child: formPanel(context),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
