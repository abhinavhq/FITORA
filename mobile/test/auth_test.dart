import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitora/core/controller.dart';
import 'package:fitora/features/auth.dart';

class TestAccountGateway implements AccountGateway {
  @override
  bool available = true;
  int signIns = 0, registrations = 0, resets = 0;
  String? lastEmail;
  bool automaticSession = false;
  Object? failure;
  Completer<void>? pending;
  @override
  Future<void> signIn(String email, String password) async {
    signIns++;
    lastEmail = email;
    if (failure != null) throw failure!;
    await pending?.future;
  }

  @override
  Future<bool> signUp(String email, String password) async {
    registrations++;
    lastEmail = email;
    return automaticSession;
  }

  @override
  Future<void> resetPassword(String email) async {
    resets++;
    lastEmail = email;
  }
}

Future<AppController> launch(
  WidgetTester tester,
  TestAccountGateway gateway, {
  Future<void> Function()? onAuthenticated,
}) async {
  SharedPreferences.setMockInitialValues({'ambientMotion': false});
  final app = AppController(await SharedPreferences.getInstance());
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (c) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(c).push(
              MaterialPageRoute<void>(
                builder: (_) => LoginPage(
                  app: app,
                  gateway: gateway,
                  onAuthenticated: onAuthenticated,
                ),
              ),
            ),
            child: const Text('Open account'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open account'));
  await tester.pumpAndSettle();
  return app;
}

Future<void> showSubmit(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pump();
}

void main() {
  testWidgets(
    'Unconfigured builds show the interface and honest service status',
    (tester) async {
      final gateway = TestAccountGateway()..available = false;
      final app = await launch(tester, gateway);
      expect(find.text('Email address'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(
        find.textContaining('Account services are not connected'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Sign in to FITORA'),
            )
            .onPressed,
        isNull,
      );
      await showSubmit(tester, 'Continue as guest');
      await tester.pumpAndSettle();
      expect(find.text('Open account'), findsOneWidget);
      expect(app.guest, isTrue);
      expect(gateway.signIns, 0);
      app.dispose();
    },
  );
  testWidgets('Validation and password reveal work before a request', (
    tester,
  ) async {
    final gateway = TestAccountGateway();
    final app = await launch(tester, gateway);
    await showSubmit(tester, 'Sign in to FITORA');
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(
      tester
          .widget<TextField>(
            find.descendant(
              of: find.byKey(const ValueKey('login-password')),
              matching: find.byType(TextField),
            ),
          )
          .obscureText,
      isFalse,
    );
    expect(find.byTooltip('Hide password'), findsOneWidget);
    expect(gateway.signIns, 0);
    app.dispose();
  });
  testWidgets(
    'Sign-in errors recover and successful retry enters the workspace',
    (tester) async {
      final gateway = TestAccountGateway()
        ..failure = StateError('Unable to sign in. Check your details.');
      var entered = 0;
      final app = await launch(
        tester,
        gateway,
        onAuthenticated: () async {
          entered++;
        },
      );
      await tester.enterText(
        find.byKey(const ValueKey('login-email')),
        'person@example.test',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login-password')),
        'valid-password',
      );
      await showSubmit(tester, 'Sign in to FITORA');
      await tester.pumpAndSettle();
      expect(
        find.text('Unable to sign in. Check your details.'),
        findsOneWidget,
      );
      expect(entered, 0);
      gateway.failure = null;
      await showSubmit(tester, 'Sign in to FITORA');
      await tester.pumpAndSettle();
      expect(entered, 1);
      expect(gateway.signIns, 2);
      expect(find.text('Open account'), findsOneWidget);
      app.dispose();
    },
  );
  testWidgets(
    'Registration validates matching passwords and requests email confirmation',
    (tester) async {
      final gateway = TestAccountGateway();
      final app = await launch(tester, gateway);
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('login-email')),
        'person@example.test',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login-password')),
        'valid-password',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login-confirmation')),
        'different-password',
      );
      await showSubmit(tester, 'Create my account');
      await tester.pumpAndSettle();
      expect(find.text('Passwords do not match.'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('login-confirmation')),
        'valid-password',
      );
      await showSubmit(tester, 'Create my account');
      await tester.pumpAndSettle();
      expect(
        find.text('Check your email to confirm your account, then sign in.'),
        findsOneWidget,
      );
      expect(gateway.registrations, 1);
      app.dispose();
    },
  );
  testWidgets(
    'Recovery validates email, preserves it and reports generic confirmation',
    (tester) async {
      final gateway = TestAccountGateway();
      final app = await launch(tester, gateway);
      await tester.enterText(
        find.byKey(const ValueKey('login-email')),
        'person@example.test',
      );
      await showSubmit(tester, 'Forgot password?');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('login-password')), findsNothing);
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('login-email')))
            .controller!
            .text,
        'person@example.test',
      );
      await showSubmit(tester, 'Send reset email');
      await tester.pumpAndSettle();
      expect(gateway.resets, 1);
      expect(find.textContaining('If an account exists'), findsOneWidget);
      app.dispose();
    },
  );
  testWidgets('Pending authentication disables repeat submission', (
    tester,
  ) async {
    final gateway = TestAccountGateway()..pending = Completer<void>();
    final app = await launch(tester, gateway, onAuthenticated: () async {});
    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'person@example.test',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'valid-password',
    );
    await showSubmit(tester, 'Sign in to FITORA');
    expect(gateway.signIns, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    gateway.pending!.complete();
    await tester.pumpAndSettle();
    app.dispose();
  });
  testWidgets('Phone and large text keep login and registration scrollable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final app = await launch(tester, TestAccountGateway());
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create my account'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    app.dispose();
  });
}
