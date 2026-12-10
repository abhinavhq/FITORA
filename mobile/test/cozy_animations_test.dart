import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitora/core/controller.dart';
import 'package:fitora/design/motion.dart';
import 'package:fitora/features/activity_achievements.dart';
import 'package:fitora/features/auth.dart';
import 'package:fitora/features/notifications.dart';
import 'package:fitora/features/settings.dart';
import 'package:fitora/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('MotionTokens expose consistent durations and spring(1, 80, 12)', () {
    expect(MotionTokens.fast, const Duration(milliseconds: 150));
    expect(MotionTokens.medium, const Duration(milliseconds: 250));
    expect(MotionTokens.slow, const Duration(milliseconds: 400));
    expect(MotionTokens.delight, const Duration(milliseconds: 600));
    expect(MotionTokens.easeOutBack, Curves.easeOutBack);
    expect(MotionTokens.spring.mass, 1);
    expect(MotionTokens.spring.stiffness, 80);
    expect(MotionTokens.spring.damping, 12);
  });

  testWidgets('CozySpringPop and CozyStaggerReveal animate and respect reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MotionPreferences(
          reduced: false,
          child: Column(
            children: [
              CozySpringPop(child: Text('Pop')),
              CozyStaggerReveal(index: 1, child: Text('Stagger')),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Pop'), findsOneWidget);
    expect(find.text('Stagger'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: MotionPreferences(
          reduced: true,
          child: CozySpringPop(child: Text('ReducedPop')),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('ReducedPop'), findsOneWidget);
  });

  testWidgets('LoginPage runs live ambient cozy animations without errors', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final app = AppController(await SharedPreferences.getInstance());
    expect(app.ambientMotion, isTrue);

    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(app: app),
      ),
    );
    // Pump across entrance sequence (spring logo + typewriter + stagger)
    await tester.pump(const Duration(milliseconds: 160));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Welcome back.'), findsOneWidget);
    expect(find.text('Continue as guest'), findsOneWidget);
    expect(tester.takeException(), isNull);
    app.dispose();
  });

  testWidgets('Today dashboard mood, weather, and day/night switcher work', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      'accountWelcomeDismissed': true,
      'ambientMotion': false,
    });
    final app = AppController(await SharedPreferences.getInstance());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appProvider.overrideWithValue(app)],
        child: const FitoraApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Warm & Slow'));
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();
    expect(app.dailyMood, 'Warm & Slow');
    expect(app.activityFeed.first.detail, 'Warm & Slow');

    await tester.tap(find.text('Night'));
    await tester.pumpAndSettle();
    expect(app.themeName, 'Cozy Night');
    expect(
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
      Brightness.dark,
    );

    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });

  testWidgets('Notifications center, swipe-to-dismiss, settings, and achievements work', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'ambientMotion': false});
    final prefs = await SharedPreferences.getInstance();
    final app = AppController(prefs);

    await tester.pumpWidget(
      MaterialApp(
        home: NotificationsCenterPage(app: app),
      ),
    );
    await tester.pumpAndSettle();
    final initialCount = app.notifications.length;
    expect(initialCount, greaterThan(0));

    await tester.tap(find.text('Mark read'));
    await tester.pump(const Duration(milliseconds: 2600));
    await tester.pumpAndSettle();
    expect(app.unreadNotifications, 0);

    await tester.drag(
      find.text(app.notifications.first.title),
      const Offset(240, 0),
    );
    await tester.pump(const Duration(milliseconds: 2600));
    await tester.pumpAndSettle();
    expect(app.notifications.length, initialCount - 1);

    await tester.pumpWidget(
      MaterialApp(
        home: ActivityAndAchievementsPage(app: app),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Keepsake badges'), findsOneWidget);
    expect(find.text('Golden Hour Ritual'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: CozySettingsPage(app: app),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Offline quiet mode'));
    await tester.pumpAndSettle();
    expect(app.offlineMode, isTrue);

    final restored = AppController(prefs);
    expect(restored.offlineMode, isTrue);
    expect(restored.notifications.length, initialCount - 1);
    app.dispose();
    restored.dispose();
  });
}
