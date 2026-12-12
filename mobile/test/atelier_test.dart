import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitora/core/atelier.dart';
import 'package:fitora/core/controller.dart';
import 'package:fitora/core/models.dart';
import 'package:fitora/core/lifestyle.dart';
import 'package:fitora/features/garment_creator.dart';
import 'package:fitora/features/everyday.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'ambientMotion': false}));
  test(
    'Capsules enumerate owned structure, respect laundry/archive, and cap output',
    () {
      final ids = sampleWardrobe.map((g) => g.id).toSet();
      final base = capsuleOutfits(sampleWardrobe, ids, const AtelierState());
      expect(base.length, 6);
      expect(base.every((look) => look.every(ids.contains)), isTrue);
      expect(
        capsuleOutfits(
          sampleWardrobe,
          ids,
          const AtelierState(
            laundry: [LaundryRecord('sample-shoes', status: 'drying')],
          ),
        ),
        isEmpty,
      );
      final dress = Garment(
        id: 'dress',
        name: 'Dress',
        category: 'dress',
        color: 'navy',
      );
      expect(
        capsuleOutfits(
          [dress, sampleWardrobe[2]],
          {'dress', 'sample-shoes'},
          const AtelierState(),
        ).single,
        ['dress', 'sample-shoes'],
      );
      final many = [
        for (var i = 0; i < 30; i++)
          Garment(id: 't$i', name: 'T', category: 'shirt', color: 'blue'),
        for (var i = 0; i < 30; i++)
          Garment(id: 'b$i', name: 'B', category: 'trousers', color: 'cream'),
        sampleWardrobe[2],
      ];
      expect(
        capsuleOutfits(
          many,
          many.map((g) => g.id).toSet(),
          const AtelierState(),
        ).length,
        50,
      );
    },
  );
  test(
    'Recaps count distinct recorded days within selected month/year only',
    () {
      const state = LifestyleState(
        wears: [
          WearEntry('a', '2026-12-01', ['a', 'b']),
          WearEntry('b', '2026-12-01', ['a']),
          WearEntry('c', '2026-12-02', ['a']),
          WearEntry('d', '2026-11-30', ['b']),
        ],
      );
      expect(wearRecap(state, '2026-12'), {'a': 2, 'b': 1});
      expect(wearRecap(state, '2026')['b'], 2);
      expect(wearRecap(state, '2027'), isEmpty);
    },
  );
  test(
    'Atelier restores designs, history, notes and wishlist; deletion prunes only owned refs',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      const d = GarmentDesign(id: 'd', lettering: 'MY EDIT');
      await app.saveAtelier(
        const AtelierState(
          draft: d,
          designs: [d],
          versions: {
            'd': [DesignVersion('2026-12-12T00:00:00Z', d)],
          },
          capsules: [
            Capsule('c', 'Capsule', ['sample-shirt', 'sample-shoes']),
          ],
          laundry: [
            LaundryRecord(
              'sample-shirt',
              status: 'laundry',
              label: 'Actual label',
            ),
          ],
          wishlist: [WishlistEntry('w', 'Future idea', amountMinor: 12345)],
          journal: [
            JournalEntry('j', '2026-12-12', 'A day', 'My words', [
              'sample-shirt',
            ]),
          ],
        ),
      );
      final restored = AppController(prefs);
      expect(restored.atelier.draft!.lettering, 'MY EDIT');
      expect(restored.atelier.versions['d']!.length, 1);
      expect(restored.atelier.wishlist.single.amountMinor, 12345);
      await restored.deleteGarment(restored.wardrobe.first);
      expect(restored.atelier.capsules.single.itemIds, ['sample-shoes']);
      expect(restored.atelier.journal.single.itemIds, isEmpty);
      expect(restored.atelier.journal.single.note, 'My words');
      expect(restored.atelier.laundry, isEmpty);
      expect(restored.atelier.designs.length, 1);
      expect(restored.atelier.wishlist.length, 1);
      app.dispose();
      restored.dispose();
    },
  );
  test(
    'A pending local draft survives restart and clears only after a successful save',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      const draft = GarmentDesign(id: 'offline-design', lettering: 'KEEP THIS');
      await app.cacheDesignDraft(draft);
      expect(app.hasPendingDesignDraft, isTrue);
      final restored = AppController(prefs);
      expect(restored.atelier.draft!.lettering, 'KEEP THIS');
      expect(restored.hasPendingDesignDraft, isTrue);
      await restored.saveAtelier(restored.atelier);
      expect(restored.hasPendingDesignDraft, isFalse);
      app.dispose();
      restored.dispose();
    },
  );
  testWidgets('Every design control changes actual rendered pixels', (
    tester,
  ) async {
    final key = GlobalKey();
    Future<List<int>> pixels(GarmentDesign d) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: key,
              child: SizedBox(width: 300, height: 330, child: GarmentCanvas(d)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      return (await tester.runAsync(() async {
        final image = await boundary.toImage();
        try {
          final bytes = await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          return bytes!.buffer.asUint8List();
        } finally {
          image.dispose();
        }
      }))!;
    }

    const d = GarmentDesign(id: 'd');
    final baseline = await pixels(d);
    for (final changed in [
      d.copy(template: 'hoodie'),
      d.copy(template: 'dress'),
      d.copy(template: 'trousers'),
      d.copy(pattern: 'stripes'),
      d.copy(pattern: 'dots'),
      d.copy(pattern: 'check'),
      d.copy(color: 0xFF8AAAC4),
      d.copy(accent: 0xFF96442D),
      d.copy(length: .2),
      d.copy(width: .2),
      d.copy(sleeves: .9),
      d.copy(lettering: 'MY EDIT'),
    ]) {
      expect(await pixels(changed), isNot(orderedEquals(baseline)));
    }
  });
  testWidgets('Creator saves real version, autosaves and supports undo/redo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final app = AppController(await SharedPreferences.getInstance());
    await tester.pumpWidget(MaterialApp(home: GarmentCreatorPage(app: app)));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('hoodie'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('hoodie'));
    await tester.tap(find.text('hoodie'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(app.atelier.draft!.template, 'hoodie');
    await tester.ensureVisible(find.byTooltip('Undo design'));
    await tester.tap(find.byTooltip('Undo design'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(app.atelier.draft!.template, 'tee');
    await tester.tap(find.byTooltip('Redo design'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save version'));
    await tester.pumpAndSettle();
    expect(app.atelier.designs.single.template, 'hoodie');
    expect(app.atelier.versions.values.single.length, 1);
    expect(app.wardrobe.length, 8);
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });
  testWidgets(
    'Wishlist validates money and saves an actual unpriced idea on a narrow screen',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final app = AppController(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        MaterialApp(
          home: EverydayPage(app: app, openStudio: () {}, section: 2),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Add wishlist idea'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add wishlist idea'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Name or title'),
        'A considered jacket',
      );
      await tester.scrollUntilVisible(
        find.text('Save entry'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save entry'));
      await tester.tap(find.text('Save entry'));
      await tester.pumpAndSettle();
      expect(app.atelier.wishlist.single.name, 'A considered jacket');
      expect(app.atelier.wishlist.single.amountMinor, isNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );
}
