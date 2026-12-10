import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitora/core/controller.dart';
import 'package:fitora/core/fashion_catalog.dart';
import 'package:fitora/features/style_finder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'ambientMotion': false}));
  test('Catalog aliases and real vote shares agree with backend contract', () {
    expect(FashionCatalog.canonical(' Tees '), 't-shirt');
    expect(FashionCatalog.role('sari'), 'one_piece');
    expect(FashionCatalog.role('kurta'), 'top');
    expect(FashionCatalog.group('bespoke category'), 'Other');
    expect(const StyleChoices().scores, isEmpty);
    expect(
      const StyleChoices(votes: {'quiet': 'skip', 'street': 'pass'}).scores,
      isEmpty,
    );
    final scores = const StyleChoices(votes: {'quiet': 'like'}).scores;
    expect(scores.first.name, 'Quiet Luxury');
    expect(scores.first.share, .5);
    expect(scores.fold<double>(0, (v, s) => v + s.share), 1);
    expect(
      const StyleChoices(votes: {'quiet': 'like'}, enabled: false).scores,
      isEmpty,
    );
  });
  test(
    'Exploration persists, applies explicitly and resets independently',
    () async {
      final prefs = await SharedPreferences.getInstance(),
          app = AppController(await SharedPreferences.getInstance());
      const choices = StyleChoices(
        votes: {'quiet': 'like'},
        colors: ['cream'],
        fits: ['Tailored'],
      );
      await app.saveStyleChoices(choices);
      expect(app.aesthetics, isEmpty);
      final restored = AppController(prefs);
      expect(restored.styleChoices!.votes, choices.votes);
      await restored.saveStyleChoices(choices, apply: true);
      expect(restored.aesthetics.first, 'Quiet Luxury');
      await restored.resetStyleChoices();
      expect(restored.styleChoices, isNull);
      expect(restored.aesthetics.first, 'Quiet Luxury');
      app.dispose();
      restored.dispose();
    },
  );
  testWidgets('Finder accepts votes and reaches calculated reveal', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final app = AppController(await SharedPreferences.getInstance());
    await tester.pumpWidget(MaterialApp(home: StyleFinderPage(app: app)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Love this'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Your emerging Style DNA.'), findsOneWidget);
    expect(find.text('Quiet Luxury · 50.0%'), findsOneWidget);
    expect(app.aesthetics, isEmpty);
    app.dispose();
  });
}
