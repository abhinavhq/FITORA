import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitora/main.dart';
import 'package:fitora/core/controller.dart';

Future<AppController> workspace() async {
  SharedPreferences.setMockInitialValues({
    'accountWelcomeDismissed': true,
    'ambientMotion': false,
  });
  return AppController(await SharedPreferences.getInstance());
}

void main() {
  testWidgets(
    'Guest sees the real workspace and can navigate to wardrobe and Studio',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final app = await workspace();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appProvider.overrideWithValue(app)],
          child: const FitoraApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('GUEST'), findsOneWidget);
      expect(find.text('Fashion\nwithout limits.'), findsOneWidget);
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back.'), findsOneWidget);
      expect(find.text('Email address'), findsOneWidget);
      await tester.ensureVisible(find.text('Continue as guest'));
      await tester.tap(find.text('Continue as guest'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wardrobe').last);
      await tester.pumpAndSettle();
      expect(find.text('Your wardrobe.'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'lavender');
      await tester.pumpAndSettle();
      expect(find.text('Lavender daydream'), findsOneWidget);
      expect(find.text('Straight-leg denim'), findsNothing);
      await tester.tap(find.text('Studio').last);
      await tester.pumpAndSettle();
      expect(find.text('The outfit studio.'), findsOneWidget);
      await tester.tap(find.byTooltip('The everyday Oxford · add to canvas'));
      await tester.pumpAndSettle();
      expect(app.pieces.single.itemId, 'sample-shirt');
      final originalX = app.pieces.single.x;
      await tester.drag(
        find.byKey(const ValueKey('canvas-piece-sample-shirt')),
        const Offset(60, 45),
      );
      await tester.pumpAndSettle();
      expect(app.pieces.single.x, greaterThan(originalX));
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(app.pieces.single.x, originalX);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(app.pieces, isEmpty);
      await tester.tap(find.text('Redo'));
      await tester.pumpAndSettle();
      expect(app.pieces.length, 1);
      await tester.scrollUntilVisible(
        find.text('Save outfit'),
        350,
        scrollable: find
            .descendant(
              of: find.byKey(const PageStorageKey('studio-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Save outfit'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'My first edit');
      await tester.tap(find.text('Save outfit').last);
      await tester.pumpAndSettle();
      expect(app.saved.single.name, 'My first edit');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );
  testWidgets(
    'Small screen and large text do not overflow the initial dashboard',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final app = await workspace();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appProvider.overrideWithValue(app)],
          child: const FitoraApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      expect(find.text('Hello, individual.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );
  testWidgets('Theme preview updates the application and cancel restores it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final app = await workspace();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appProvider.overrideWithValue(app)],
        child: const FitoraApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Theme studio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Midnight Atelier'));
    await tester.pumpAndSettle();
    expect(app.previewTheme, 'Midnight Atelier');
    expect(
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
      Brightness.dark,
    );
    await tester.tap(find.text('Cancel preview'));
    await tester.pumpAndSettle();
    expect(app.previewTheme, isNull);
    expect(
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
      Brightness.light,
    );
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });
}
