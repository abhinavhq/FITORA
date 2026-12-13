import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitora/core/controller.dart';
import 'package:fitora/core/magazine.dart';
import 'package:fitora/core/magazine_pdf.dart';
import 'package:fitora/core/models.dart';
import 'package:fitora/features/magazine.dart';

MagazineEdition edition(String id) => MagazineEdition(
  id: id,
  pages: [MagazinePage(id: 'p_$id')],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'ambientMotion': false}));

  test(
    'drafts remain workspace scoped and concurrent writes preserve editions',
    () async {
      final prefs = await SharedPreferences.getInstance();
      var current = 'guest';
      final guest = MagazineStore(prefs, current, () => current);
      await Future.wait([guest.save(edition('a')), guest.save(edition('b'))]);
      expect(guest.load().map((e) => e.id).toSet(), {'a', 'b'});
      current = 'account';
      final account = MagazineStore(prefs, current, () => current);
      expect(account.load(), isEmpty);
      await expectLater(guest.save(edition('foreign')), throwsStateError);
      expect(() => guest.load(), throwsStateError);
      await account.save(edition('private'));
      current = 'guest';
      expect(guest.load().length, 2);
      expect(guest.load().any((e) => e.id == 'private'), isFalse);
    },
  );

  testWidgets(
    'JSON import rejects malformed input and restores an editable copy',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      final store = MagazineStore(prefs, app.workspace, () => app.workspace);
      await tester.pumpWidget(MaterialApp(home: MagazineLibrary(app: app)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Import editable JSON'));
      await tester.pumpAndSettle();
      final field = find.widgetWithText(TextField, 'Magazine JSON');
      await tester.enterText(field, 'not-json');
      await tester.tap(find.text('Import as copy'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Invalid or unsupported magazine'),
        findsOneWidget,
      );
      expect(store.load(), isEmpty);
      final source = edition('original').copy(title: 'A real backup');
      await tester.enterText(field, jsonEncode(source.toJson()));
      await tester.tap(find.text('Import as copy'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(store.load().single.title, 'A real backup');
      expect(store.load().single.id, isNot('original'));
      expect(store.load().single.pages.single.id, 'p_original');
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );

  test(
    'validation bounds pages, references, revisions and corrupt libraries without overwriting',
    () async {
      final original = edition('a').toJson();
      for (final malformed in [
        {...original, 'pages': []},
        {...original, 'pages': List.filled(7, original['pages'][0])},
        {...original, 'revisions': List.filled(7, {})},
        {
          ...original,
          'pages': [
            {
              ...original['pages'][0],
              'item_ids': ['a', 'a'],
            },
          ],
        },
        {
          ...original,
          'pages': [
            {...original['pages'][0], 'layout': 'unknown'},
          ],
        },
      ]) {
        expect(
          () => MagazineEdition.fromJson(malformed),
          throwsFormatException,
        );
      }
      final prefs = await SharedPreferences.getInstance();
      final store = MagazineStore(prefs, 'guest', () => 'guest');
      await prefs.setString(store.key, 'corrupt');
      await expectLater(store.save(edition('safe')), throwsFormatException);
      expect(prefs.getString(store.key), 'corrupt');
    },
  );

  test(
    'library limit does not delete existing drafts and failures do not poison save queue',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final store = MagazineStore(prefs, 'guest', () => 'guest');
      for (var i = 0; i < 10; i++) {
        await store.save(edition('e$i'));
      }
      await expectLater(store.save(edition('over')), throwsStateError);
      expect(store.load().length, 10);
      await store.remove('e0');
      await store.save(edition('replacement'));
      expect(store.load().map((e) => e.id), contains('replacement'));
    },
  );

  testWidgets(
    'all original compositions render long text at phone width without overflow',
    (tester) async {
      tester.view.reset();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final layout in magazineLayouts) {
        for (final ids in [
          <String>[],
          sampleWardrobe.take(4).map((g) => g.id).toList(),
        ]) {
          final doc = MagazineEdition(
            id: 'test',
            pages: [
              MagazinePage(
                id: 'p',
                layout: layout,
                heading: 'A headline with a personal point of view ' * 2,
                body: 'An actual written memory. ' * 20,
                itemIds: ids,
              ),
            ],
          );
          await tester.pumpWidget(
            MaterialApp(
              home: Center(
                child: FittedBox(
                  child: MagazineCanvas(
                    edition: doc,
                    index: 0,
                    wardrobe: sampleWardrobe,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '$layout / ${ids.length} garments',
          );
        }
      }
    },
  );

  testWidgets(
    'editor autosaves words, supports undo/redo and stores a restorable revision',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      final store = MagazineStore(prefs, app.workspace, () => app.workspace);
      final doc = edition('a');
      await store.save(doc);
      await tester.pumpWidget(
        MaterialApp(
          home: MagazineEditor(app: app, store: store, initial: doc),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.widgetWithText(TextField, 'Edition title'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Edition title'),
        'My autumn issue',
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(store.load().single.title, 'My autumn issue');
      await tester.scrollUntilVisible(
        find.byTooltip('Undo magazine change'),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byTooltip('Undo magazine change'));
      await tester.pumpAndSettle();
      expect(store.load().single.title, 'My personal edit');
      await tester.tap(find.byTooltip('Redo magazine change'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save revision'));
      await tester.pumpAndSettle();
      expect(store.load().single.revisions.single.title, 'My autumn issue');
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );

  testWidgets(
    'page capture produces real PNG and a parseable multi-page PDF structure',
    (tester) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: key,
              child: MagazineCanvas(
                edition: edition('pdf'),
                index: 0,
                wardrobe: const [],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final png = (await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1);
        try {
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          return data!.buffer.asUint8List();
        } finally {
          image.dispose();
        }
      }))!;
      expect(png.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
      final pdf = await tester.runAsync(() => magazinePdf([png, png]));
      final structure = latin1.decode(pdf!);
      expect(structure, startsWith('%PDF-'));
      expect(RegExp(r'/Type\s*/Page\b').allMatches(structure).length, 2);
      expect(structure, contains('%%EOF'));
      await tester.runAsync(() async {
        final proof = File('../.tooling/magazine-proof.pdf');
        await proof.parent.create(recursive: true);
        await proof.writeAsBytes(pdf);
        await File('../.tooling/magazine-proof.png').writeAsBytes(png);
      });
      await expectLater(magazinePdf(<Uint8List>[]), throwsArgumentError);
    },
  );
}
