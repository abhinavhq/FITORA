import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/api.dart';
import '../core/controller.dart';
import '../design/components.dart';
import '../design/garment_art.dart';
import 'dialogs.dart';

Future<void> showAuth(BuildContext context, AppController app) async {
  if (!configured) {
    await inform(
      context,
      'Connect your private wardrobe',
      'The guest workspace is ready to explore. To use a personal account, build FITORA with API_URL, SUPABASE_URL and SUPABASE_ANON_KEY. Backend .env settings do not configure the mobile app. Setup instructions are in the repository README.',
    );
    return;
  }
  await Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => _Auth(app: app)));
}

class _Auth extends StatefulWidget {
  final AppController app;
  const _Auth({required this.app});
  @override
  State<_Auth> createState() => _AuthState();
}

class _AuthState extends State<_Auth> {
  final form = GlobalKey<FormState>(),
      email = TextEditingController(),
      password = TextEditingController();
  bool register = false, busy = false;
  String? error;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (register) {
        await Supabase.instance.client.auth.signUp(
          email: email.text.trim(),
          password: password.text,
        );
        if (mounted)
          await inform(
            context,
            'Your next chapter awaits',
            'Check your email to confirm your address, then sign in.',
          );
      } else {
        await Supabase.instance.client.auth.signInWithPassword(
          email: email.text.trim(),
          password: password.text,
        );
        await widget.app.enterAccount();
        if (mounted) Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) setState(() => error = FitoraApi.error(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: ListView(
          padding: const EdgeInsets.all(28),
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: BrandMark(size: 52),
            ),
            const SizedBox(height: 24),
            const Eyebrow('YOUR PRIVATE FASHION WORLD'),
            const SizedBox(height: 16),
            Text(
              register ? 'Make yourself\nat home.' : 'Welcome\nback to you.',
              style: Theme.of(context).textTheme.displayLarge,
            ),
            const SizedBox(height: 24),
            Form(
              key: form,
              child: Column(
                children: [
                  TextFormField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                      labelText: 'Email address',
                    ),
                    validator: (v) => v == null || !v.contains('@')
                        ? 'Enter your email address.'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: password,
                    obscureText: true,
                    autofillHints: const [AutofillHints.password],
                    decoration: const InputDecoration(labelText: 'Password'),
                    validator: (v) => v == null || v.length < 8
                        ? 'Use at least 8 characters.'
                        : null,
                  ),
                ],
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: busy ? null : submit,
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(register ? 'Create my account' : 'Sign in'),
            ),
            TextButton(
              onPressed: () => setState(() {
                register = !register;
                error = null;
              }),
              child: Text(
                register
                    ? 'Already feel at home? Sign in'
                    : 'New here? Create an account',
              ),
            ),
            TextButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (email.text.trim().isEmpty) {
                        setState(
                          () => error = 'Enter your email address first.',
                        );
                        return;
                      }
                      setState(() => busy = true);
                      try {
                        await Supabase.instance.client.auth
                            .resetPasswordForEmail(email.text.trim());
                        if (context.mounted)
                          await inform(
                            context,
                            'Check your inbox',
                            'If your account exists, a reset email will arrive. Your Supabase project must have a configured password-reset redirect.',
                          );
                      } catch (e) {
                        if (mounted) setState(() => error = FitoraApi.error(e));
                      } finally {
                        if (mounted) setState(() => busy = false);
                      }
                    },
              child: const Text('Forgot your password?'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Continue exploring as a guest'),
            ),
          ],
        ),
      ),
    ),
  );
}
