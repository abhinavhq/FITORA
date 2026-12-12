import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitora/core/atelier.dart';
import 'package:fitora/core/controller.dart';
import 'package:fitora/core/creative.dart';
import 'package:fitora/features/creative_lab.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'ambientMotion': false}));

  testWidgets(
    'availability changed during confirmation preserves the Studio draft',
    (tester) async {
      final app = AppController(await SharedPreferences.getInstance());
      app.arrange(['sample-shirt']);
      var opened = false;
      await tester.pumpWidget(
        MaterialApp(
          home: CreativeLab(app: app, openStudio: () => opened = true),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Open in Studio'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Open in Studio'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm'), findsOneWidget);
      await app.saveAtelier(
        app.atelier.copy(
          laundry: [const LaundryRecord('sample-shoes', status: 'drying')],
        ),
      );
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(opened, isFalse);
      expect(app.pieces.map((p) => p.itemId), ['sample-shirt']);
      expect(
        find.textContaining('workspace or garment availability changed'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );

  test(
    'guest generation respects persistent laundry and restoring ready',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      expect(await app.generate('casual'), isNotEmpty);
      for (final status in ['laundry', 'drying', 'repair']) {
        await app.saveAtelier(
          app.atelier.copy(
            laundry: [LaundryRecord('sample-shoes', status: status)],
          ),
        );
        expect(await app.generate('casual'), isEmpty);
        expect(experiment(app.readyWardrobe), isNull);
        expect(
          AppController(prefs).readyWardrobe.any((g) => g.id == 'sample-shoes'),
          isFalse,
        );
      }
      await app.saveAtelier(
        app.atelier.copy(
          laundry: [const LaundryRecord('sample-shoes', status: 'ready')],
        ),
      );
      expect(await app.generate('casual'), isNotEmpty);
      expect(experiment(app.readyWardrobe), isNotNull);
      app.dispose();
    },
  );

  testWidgets('lab explains availability with no fabricated combination', (
    tester,
  ) async {
    final app = AppController(await SharedPreferences.getInstance());
    await app.saveAtelier(
      app.atelier.copy(
        laundry: [const LaundryRecord('sample-shoes', status: 'repair')],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: CreativeLab(app: app, openStudio: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('ready to style'), findsOneWidget);
    expect(find.textContaining('Use a ready-to-wear'), findsOneWidget);
    expect(find.text('Open in Studio'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });
}
