import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitora/core/atelier.dart';
import 'package:fitora/core/closet.dart';
import 'package:fitora/core/controller.dart';
import 'package:fitora/core/models.dart';
import 'package:fitora/features/digital_closet.dart';

Future<void> reveal(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 20 && finder.hitTestable().evaluate().isEmpty; i++) {
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -220));
    await tester.pumpAndSettle();
  }
  expect(finder.hitTestable(), findsOneWidget);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'ambientMotion': false}));

  testWidgets(
    'large sections reveal bounded batches without dropping wardrobe records',
    (tester) async {
      final app = AppController(await SharedPreferences.getInstance());
      app.wardrobe = [
        for (var i = 0; i < 25; i++)
          Garment(
            id: 'owned-$i',
            name: 'Owned piece $i',
            category: 'shirt',
            color: 'blue',
          ),
      ];
      await tester.pumpWidget(MaterialApp(home: DigitalClosetPage(app: app)));
      await tester.pumpAndSettle();
      await reveal(tester, find.byKey(const ValueKey('closet-piece-owned-0')));
      expect(find.byType(LongPressDraggable<String>), findsNWidgets(12));
      await reveal(tester, find.text('Show more pieces (13 remaining)'));
      await tester.tap(find.text('Show more pieces (13 remaining)'));
      await tester.pumpAndSettle();
      expect(find.byType(LongPressDraggable<String>), findsNWidgets(24));
      expect(app.wardrobe.length, 25);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );

  test(
    'moving a garment preserves uniqueness and never invents owned records',
    () {
      const layout = ClosetLayout();
      final first = layout
          .move('sample-shirt', 'daily')
          .move('sample-shirt', 'folded');
      expect(first.sections.first.itemIds, isEmpty);
      expect(first.sections[1].itemIds, ['sample-shirt']);
      final reordered = first
          .move('sample-trousers', 'folded')
          .move('sample-shirt', 'folded', index: 1);
      expect(reordered.sections[1].itemIds, [
        'sample-trousers',
        'sample-shirt',
      ]);
      final unknown = first.move('not-owned', 'daily');
      expect(unknown.contents(unknown.sections.first, sampleWardrobe), isEmpty);
      expect(
        first.unplaced(sampleWardrobe).any((g) => g.id == 'sample-shirt'),
        isFalse,
      );
      final archived = sampleWardrobe
          .map((g) => g.copy(archived: true))
          .toList();
      expect(first.contents(first.sections[1], archived), isEmpty);
      expect(first.contents(first.sections[1], const []), isEmpty);
      expect(first.sections[1].itemIds, [
        'sample-shirt',
      ]); // Do not discard unloaded references.
      expect(
        first.move('sample-shirt', null).unplaced(sampleWardrobe).length,
        sampleWardrobe.length,
      );
    },
  );

  test(
    'local layout persists per workspace and stale writers cannot overwrite',
    () async {
      final prefs = await SharedPreferences.getInstance();
      var scope = 'guest';
      final a = ClosetStore(prefs, scope, () => scope);
      final b = ClosetStore(prefs, scope, () => scope);
      final old = b.load();
      final saved = await a.save(a.load().move('sample-shirt', 'daily'));
      expect(saved.revision, 1);
      await expectLater(
        b.save(old.copy(palette: 'Midnight')),
        throwsStateError,
      );
      expect(b.load().sections.first.itemIds, ['sample-shirt']);
      scope = 'account';
      expect(() => a.load(), throwsStateError);
      await expectLater(a.save(saved), throwsStateError);
      expect(
        ClosetStore(prefs, scope, () => scope).load().sections.first.itemIds,
        isEmpty,
      );
    },
  );

  test(
    'invalid settings and corrupt stored data fail without replacement',
    () async {
      final base = const ClosetLayout().toJson();
      for (final row in [
        {...base, 'light': double.nan},
        {...base, 'light': 5},
        {...base, 'palette': 'unsupported'},
        {...base, 'sections': []},
        {
          ...base,
          'sections': [
            ClosetSection('a', 'A', 'rail', ['same']).toJson(),
            ClosetSection('b', 'B', 'shelf', ['same']).toJson(),
          ],
        },
      ]) {
        expect(() => ClosetLayout.fromJson(row), throwsFormatException);
      }
      final prefs = await SharedPreferences.getInstance();
      final store = ClosetStore(prefs, 'guest', () => 'guest');
      await prefs.setString(store.key, 'corrupt');
      await expectLater(
        store.save(const ClosetLayout()),
        throwsFormatException,
      );
      expect(prefs.getString(store.key), 'corrupt');
    },
  );

  testWidgets(
    'custom section names and furniture persist without modifying garments',
    (tester) async {
      final app = AppController(await SharedPreferences.getInstance());
      await tester.pumpWidget(MaterialApp(home: DigitalClosetPage(app: app)));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Add section'));
      await tester.tap(find.text('Add section'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Section name'),
        'Winter favorites',
      );
      await tester.tap(find.text('rail'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('shelf').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save section'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      final section = ClosetStore(
        app.prefs,
        app.workspace,
        () => app.workspace,
      ).load().sections.last;
      expect(section.name, 'Winter favorites');
      expect(section.furniture, 'shelf');
      expect(app.wardrobe.length, sampleWardrobe.length);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );

  testWidgets(
    'room palette and lighting controls save their actual selected values',
    (tester) async {
      final app = AppController(await SharedPreferences.getInstance());
      app.wardrobe = [];
      final store = ClosetStore(app.prefs, app.workspace, () => app.workspace);
      await tester.pumpWidget(MaterialApp(home: DigitalClosetPage(app: app)));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Room settings'));
      await tester.tap(find.text('Room settings'));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Linen'));
      await tester.tap(find.text('Linen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Midnight').last);
      await tester.pumpAndSettle();
      expect(store.load().palette, 'Midnight');
      await reveal(tester, find.byType(Slider));
      final box = tester.getRect(find.byType(Slider));
      await tester.tapAt(Offset(box.left + box.width * .9, box.center.dy));
      await tester.pumpAndSettle();
      expect(store.load().light, greaterThan(.8));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );

  testWidgets('accessible Organize action persists a real garment move', (
    tester,
  ) async {
    final app = AppController(await SharedPreferences.getInstance());
    app.wardrobe = [sampleWardrobe.first];
    await tester.pumpWidget(MaterialApp(home: DigitalClosetPage(app: app)));
    await tester.pumpAndSettle();
    await reveal(tester, find.byTooltip('Organize The everyday Oxford'));
    await tester.tap(find.byTooltip('Organize The everyday Oxford'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move to The everyday rail'));
    await tester.pumpAndSettle();
    expect(
      ClosetStore(
        app.prefs,
        app.workspace,
        () => app.workspace,
      ).load().sections.first.itemIds,
      ['sample-shirt'],
    );
    expect(app.wardrobe.single.id, 'sample-shirt');
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });

  testWidgets('long-press drag places a garment on the actual rail target', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 2300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final app = AppController(await SharedPreferences.getInstance());
    app.wardrobe = [sampleWardrobe.first];
    await tester.pumpWidget(MaterialApp(home: DigitalClosetPage(app: app)));
    await tester.pumpAndSettle();
    final source = find.byKey(const ValueKey('closet-piece-sample-shirt'));
    final target = find.byKey(const ValueKey('closet-zone-daily'));
    final gesture = await tester.startGesture(tester.getCenter(source));
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveTo(tester.getCenter(target));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(
      ClosetStore(
        app.prefs,
        app.workspace,
        () => app.workspace,
      ).load().sections.first.itemIds,
      ['sample-shirt'],
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });

  testWidgets(
    'phone with large text and recorded care filters remains usable',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final app = AppController(await SharedPreferences.getInstance());
      app.wardrobe = sampleWardrobe.take(2).toList();
      app.atelier = const AtelierState(
        laundry: [LaundryRecord('sample-shirt', status: 'repair')],
      );
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.4)),
            child: child!,
          ),
          home: DigitalClosetPage(app: app),
        ),
      );
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Care & repair'));
      await tester.tap(find.text('Care & repair'));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('The everyday Oxford'));
      expect(find.text('Relaxed pleat trousers'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );
}
