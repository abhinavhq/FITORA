import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/api.dart';
import '../core/controller.dart';
import '../design/components.dart';
import '../design/garment_art.dart';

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
).push(MaterialPageRoute<void>(builder: (_) => LoginPage(app: app)));

enum AccountMode { signIn, register, recovery }

class LoginPage extends StatefulWidget {
  final AppController app;
  final AccountGateway? gateway;
  final Future<void> Function()? onAuthenticated;
  const LoginPage({
    super.key,
    required this.app,
    this.gateway,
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
  late final AccountGateway gateway =
      widget.gateway ?? SupabaseAccountGateway();
  AccountMode mode = AccountMode.signIn;
  bool busy = false, visible = false;
  String? error, message;
  bool get registering => mode == AccountMode.register;
  bool get recovering => mode == AccountMode.recovery;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    confirmation.dispose();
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

  Future<void> finishSignIn() async {
    TextInput.finishAutofillContext();
    await (widget.onAuthenticated ?? widget.app.enterAccount)();
    if (mounted) Navigator.pop(context);
  }

  Future<void> submit() async {
    if (busy || !gateway.available || !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
      message = null;
    });
    try {
      if (recovering) {
        await gateway.resetPassword(email.text.trim());
        if (mounted)
          setState(
            () => message =
                'If an account exists for this address, a password reset email will arrive. Follow its link to continue.',
          );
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
      if (mounted) setState(() => error = FitoraApi.error(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void changeAfterRegistration() {
    setState(() {
      mode = AccountMode.signIn;
      password.clear();
      confirmation.clear();
      message = 'Check your email to confirm your account, then sign in.';
    });
  }

  Widget formPanel(BuildContext context) => AutofillGroup(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BrandMark(size: 42),
        const SizedBox(height: 24),
        const Eyebrow('YOUR PRIVATE FASHION WORLD'),
        const SizedBox(height: 14),
        Text(
          recovering
              ? 'A fresh start.'
              : registering
              ? 'Make it yours.'
              : 'Welcome back.',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 12),
        Text(
          recovering
              ? 'Enter your email and we’ll send a recovery link.'
              : registering
              ? 'Create a personal account for your wardrobe and creative collections.'
              : 'Sign in to your wardrobe, saved looks and creative collections.',
        ),
        const SizedBox(height: 24),
        if (!recovering)
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Sign in'),
                selected: !registering,
                onSelected: busy ? null : (_) => changeMode(AccountMode.signIn),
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
        if (!gateway.available)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Account services are not connected in this build. You can explore as a guest; sign-in will be available in a connected build.',
              ),
            ),
          ),
        const SizedBox(height: 16),
        Form(
          key: form,
          child: Column(
            children: [
              TextFormField(
                key: const ValueKey('login-email'),
                controller: email,
                enabled: !busy,
                keyboardType: TextInputType.emailAddress,
                textInputAction: recovering
                    ? TextInputAction.done
                    : TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                autocorrect: false,
                enableSuggestions: false,
                maxLength: 254,
                decoration: const InputDecoration(
                  labelText: 'Email address',
                  prefixIcon: Icon(Icons.mail_outline),
                  counterText: '',
                ),
                validator: emailError,
                onFieldSubmitted: recovering ? (_) => submit() : null,
              ),
              if (!recovering) ...[
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('login-password'),
                  controller: password,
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
                    suffixIcon: IconButton(
                      tooltip: visible ? 'Hide password' : 'Show password',
                      onPressed: () => setState(() => visible = !visible),
                      icon: Icon(
                        visible
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                  ),
                  validator: (v) => v == null || v.isEmpty
                      ? 'Enter your password.'
                      : registering && v.length < 8
                      ? 'Use at least 8 characters.'
                      : null,
                  onFieldSubmitted: registering ? null : (_) => submit(),
                ),
                if (registering) ...[
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const ValueKey('login-confirmation'),
                    controller: confirmation,
                    enabled: !busy,
                    obscureText: !visible,
                    autocorrect: false,
                    enableSuggestions: false,
                    autofillHints: const [AutofillHints.newPassword],
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'Confirm password',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                    validator: (v) =>
                        v != password.text ? 'Passwords do not match.' : null,
                    onFieldSubmitted: (_) => submit(),
                  ),
                ],
              ],
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Semantics(
              liveRegion: true,
              child: Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
        if (message != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Semantics(liveRegion: true, child: Text(message!)),
          ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: busy || !gateway.available ? null : submit,
            child: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    recovering
                        ? 'Send reset email'
                        : registering
                        ? 'Create my account'
                        : 'Sign in to FITORA',
                  ),
          ),
        ),
        if (!recovering && !registering)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: busy ? null : () => changeMode(AccountMode.recovery),
              child: const Text('Forgot password?'),
            ),
          ),
        if (recovering)
          TextButton(
            onPressed: busy ? null : () => changeMode(AccountMode.signIn),
            child: const Text('Back to sign in'),
          ),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: const Text('Continue as guest'),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Guest edits stay in their own workspace and are not automatically imported into an account.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('Your FITORA account')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1050),
                child: box.maxWidth > 800
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Stack(
                              children: [
                                SizedBox(
                                  height: 690,
                                  width: double.infinity,
                                  child: Image.asset(
                                    'assets/living/editorial-vintage.png',
                                    fit: BoxFit.cover,
                                    cacheWidth: 900,
                                    semanticLabel:
                                        'AI-generated fashion editorial',
                                  ),
                                ),
                                const Positioned(
                                  left: 20,
                                  right: 20,
                                  bottom: 20,
                                  child: ColoredBox(
                                    color: Color(0xCC101014),
                                    child: Padding(
                                      padding: EdgeInsets.all(16),
                                      child: Text(
                                        'Fashion Without Limits.\nAI-generated editorial inspiration',
                                        style: TextStyle(
                                          color: Colors.white,
                                          height: 1.7,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 48),
                          Expanded(child: formPanel(context)),
                        ],
                      )
                    : ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: formPanel(context),
                      ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
