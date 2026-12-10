import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitora/main.dart';
import 'package:fitora/core/controller.dart';
import 'package:fitora/design/motion.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'ambientMotion': false}));
  testWidgets(
    'First launch opens login and guest choice persists without changing the wardrobe',
    (tester) async {
      final prefs = await SharedPreferences.getInstance(),
          app = AppController(await SharedPreferences.getInstance());
      final ids = app.wardrobe.map((g) => g.id).toList();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appProvider.overrideWithValue(app)],
          child: const FitoraApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Welcome back.'), findsOneWidget);
      expect(find.text('Email address'), findsOneWidget);
      await tester.ensureVisible(find.text('Continue as guest'));
      await tester.tap(find.text('Continue as guest'));
      await tester.pumpAndSettle();
      expect(find.text('Fashion\nwithout limits.'), findsOneWidget);
      expect(app.wardrobe.map((g) => g.id), ids);
      expect(app.guest, isTrue);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
      final restored = AppController(prefs);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appProvider.overrideWithValue(restored)],
          child: const FitoraApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Welcome back.'), findsNothing);
      expect(find.text('Fashion\nwithout limits.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      restored.dispose();
    },
  );
  testWidgets(
    'Entrance progresses once and reduced motion skips the transition',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: MotionEntrance(child: Text('Arrival'))),
      );
      expect(
        tester
            .widget<FadeTransition>(find.byType(FadeTransition).last)
            .opacity
            .value,
        lessThan(1),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FadeTransition>(find.byType(FadeTransition).last)
            .opacity
            .value,
        1,
      );
      await tester.pumpWidget(
        const MaterialApp(
          home: MotionEntrance(reduced: true, child: Text('Immediate')),
        ),
      );
      await tester.pump();
      expect(
        tester
            .widget<FadeTransition>(find.byType(FadeTransition).last)
            .opacity
            .value,
        1,
      );
    },
  );
  testWidgets(
    'Press feedback preserves tapping and respects system reduced motion',
    (tester) async {
      var taps = 0;
      Widget view(bool reduced) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Center(
            child: MotionPress(
              child: TextButton(
                onPressed: () => taps++,
                child: const Text('Select garment'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpWidget(view(false));
      final pointer = await tester.startGesture(
        tester.getCenter(find.text('Select garment')),
      );
      await tester.pump();
      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
        .98,
      );
      await pointer.up();
      await tester.pumpAndSettle();
      expect(taps, 1);
      await tester.pumpWidget(view(true));
      final reducedPointer = await tester.startGesture(
        tester.getCenter(find.text('Select garment')),
      );
      await tester.pump();
      expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).duration,
        Duration.zero,
      );
      await reducedPointer.up();
      await tester.pumpAndSettle();
      expect(taps, 2);
    },
  );
}
