import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitora/core/creative.dart';
import 'package:fitora/core/controller.dart';
import 'package:fitora/core/models.dart';
import 'package:fitora/core/fashion_catalog.dart';
import 'package:fitora/features/creative_lab.dart';
import 'package:fitora/features/fashion_search.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'ambientMotion': false}));
  test(
    'Roulette preserves locked pieces and complete active inventory across seeds',
    () {
      final signatures = <String>{};
      for (var seed = 0; seed < 30; seed++) {
        final result = experiment(
          [...sampleWardrobe, sampleWardrobe.first.copy(archived: true)],
          locked: {'sample-shirt'},
          creativity: 1,
          seed: seed,
        )!;
        expect(result.ids, contains('sample-shirt'));
        expect(
          result.garments.map((g) => FashionCatalog.role(g.category)).toSet(),
          containsAll(['top', 'bottom', 'footwear']),
        );
        expect(result.garments.every((g) => !g.archived), isTrue);
        expect(result.ids.toSet().length, result.ids.length);
        signatures.add((result.ids..sort()).join('|'));
      }
      expect(signatures.length, greaterThan(1));
    },
  );
  test(
    'One-piece locks replace top and bottom; invalid locks explain recovery',
    () {
      const dress = Garment(
        id: 'dress',
        name: 'My dress',
        category: 'dress',
        color: 'cream',
      );
      final result = experiment([...sampleWardrobe, dress], locked: {'dress'})!;
      expect(result.ids, containsAll(['dress', 'sample-shoes']));
      expect(result.ids.length, 2);
      expect(
        () => experiment(sampleWardrobe, locked: {'missing'}),
        throwsStateError,
      );
      expect(
        () => experiment(
          [...sampleWardrobe, dress],
          locked: {'dress', 'sample-shirt'},
        ),
        throwsStateError,
      );
      expect(experiment([sampleWardrobe.first]), isNull);
    },
  );
  test(
    'Focused remix ranks recorded formality and colors without inventing clothing',
    () {
      const formal = Garment(
        id: 'formal-shirt',
        name: 'Formal shirt',
        category: 'shirt',
        color: 'white',
        formality: 4,
      );
      final result = experiment(
        [...sampleWardrobe, formal],
        occasion: 'formal',
        creativity: 0,
      )!;
      expect(result.ids, contains('formal-shirt'));
      expect(result.explanation, contains('recorded formality'));
      final colored = experiment(
        sampleWardrobe,
        preferredColors: ['lavender'],
        creativity: 0,
      )!;
      expect(colored.ids, contains('sample-knit'));
    },
  );
  test(
    'Search indexes actual garments, saved looks, guides and private collections',
    () {
      const board = Moodboard(
        id: 'b',
        name: 'Weekend cream',
        note: 'Soft layers',
        colors: ['cream'],
      );
      const workspace = CreativeWorkspace(
        boards: [board],
        fusions: [
          StyleFusion('f', 'My hybrid', ['Vintage', 'Minimalism']),
        ],
      );
      expect(
        searchFashion(
          'my blue shirt',
          sampleWardrobe,
          [],
          workspace,
        ).where((h) => h.kind == 'Wardrobe').single.id,
        'sample-shirt',
      );
      expect(
        searchFashion(
          'Weekend cream',
          sampleWardrobe,
          [],
          workspace,
        ).single.board,
        board,
      );
      expect(
        searchFashion('my hybrid', sampleWardrobe, [], workspace).single.kind,
        'Fusions',
      );
      expect(
        searchFashion(
          'blueshirtthatdoesnotexist',
          sampleWardrobe,
          [],
          workspace,
        ),
        isEmpty,
      );
      expect(
        searchFashion(
          'lavender',
          [sampleWardrobe[3].copy(archived: true)],
          [],
          const CreativeWorkspace(),
        ).where((h) => h.kind == 'Wardrobe'),
        isEmpty,
      );
      expect(
        searchFashion(
          'for work',
          [
            const Garment(
              id: 'f',
              name: 'Office piece',
              category: 'shirt',
              color: 'white',
              formality: 4,
            ),
          ],
          [],
          workspace,
        ).any((h) => h.id == 'f'),
        isTrue,
      );
      expect(FashionCatalog.aesthetics.length, greaterThanOrEqualTo(75));
    },
  );
  test(
    'Collections restore, recent searches deduplicate, deleted clothing is pruned',
    () async {
      final prefs = await SharedPreferences.getInstance(),
          app = AppController(await SharedPreferences.getInstance());
      await app.saveCreative(
        const CreativeWorkspace(
          boards: [
            Moodboard(id: 'b', name: 'My board', itemIds: ['sample-shirt']),
          ],
          fusions: [
            StyleFusion('f', 'My fusion', ['Vintage', 'Minimalism']),
          ],
        ),
      );
      await app.rememberSearch('blue shirt');
      await app.rememberSearch('Vintage');
      await app.rememberSearch('blue shirt');
      final restored = AppController(prefs);
      expect(restored.creative.boards.single.name, 'My board');
      expect(restored.creative.fusions.single.styles.length, 2);
      expect(restored.creative.recentSearches, ['blue shirt', 'Vintage']);
      await restored.deleteGarment(restored.wardrobe.first);
      expect(restored.creative.boards.single.itemIds, isEmpty);
      app.dispose();
      restored.dispose();
    },
  );
  testWidgets('Moodboard editor saves actual notes and palette', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final app = AppController(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      MaterialApp(
        home: CreativeLab(app: app, openStudio: () {}, section: 2),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create moodboard'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Moodboard name'),
      'My weekend',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'The feeling, in your words'),
      'Airy layers',
    );
    await tester.scrollUntilVisible(
      find.text('Save moodboard'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Save moodboard'));
    await tester.pumpAndSettle();
    expect(app.creative.boards.single.name, 'My weekend');
    expect(app.creative.boards.single.note, 'Airy layers');
    app.dispose();
  });
  testWidgets('Universal search shows real matching wardrobe results', (
    tester,
  ) async {
    final app = AppController(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      MaterialApp(
        home: FashionSearchPage(app: app, openStudio: () {}),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'my blue shirt');
    await tester.pumpAndSettle();
    expect(find.text('The everyday Oxford'), findsOneWidget);
    expect(find.text('Lavender daydream'), findsNothing);
    app.dispose();
  });
}
