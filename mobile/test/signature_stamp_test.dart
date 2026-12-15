import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitora/core/controller.dart';
import 'package:fitora/core/magazine.dart';
import 'package:fitora/core/style_signature.dart';
import 'package:fitora/design/style_signature.dart';
import 'package:fitora/features/magazine.dart';
import 'package:fitora/features/style_signature.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'ambientMotion': false}));

  test(
    'legacy pages remain unstamped and snapshots round-trip through revisions',
    () {
      const page = MagazinePage(id: 'p');
      expect(page.toJson().containsKey('signature'), isFalse);
      expect(MagazinePage.fromJson(page.toJson()).signature, isNull);
      final stamped = page.copy(
        signature: const StyleSignature(monogram: 'AY'),
      );
      final edition = MagazineEdition(
        id: 'e',
        pages: [stamped],
        revisions: [
          MagazineRevision('Old mark', '2026-12-15T00:00:00Z', [stamped]),
        ],
      );
      final restored = MagazineEdition.fromJson(
        jsonDecode(jsonEncode(edition.toJson())),
      );
      expect(restored.pages.single.signature!.monogram, 'AY');
      expect(restored.revisions.single.pages.single.signature!.monogram, 'AY');
      expect(stamped.copy(clearSignature: true).signature, isNull);
      expect(
        () => MagazinePage.fromJson({
          ...page.toJson(),
          'signature': {'version': 9},
        }),
        throwsFormatException,
      );
    },
  );

  testWidgets(
    'snapshot stamp changes actual rendered output and survives later profile edits',
    (tester) async {
      tester.view.physicalSize = const Size(760, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final app = AppController(await SharedPreferences.getInstance());
      await tester.runAsync(() async {
        for (final font in {
          'Playfair': 'PlayfairDisplay.ttf',
          'Manrope': 'Manrope.ttf',
        }.entries) {
          final loader = FontLoader(font.key)
            ..addFont(rootBundle.load('assets/fonts/${font.value}'));
          await loader.load();
        }
        await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      });
      await app.saveStyleSignature(const StyleSignature(monogram: 'AY'));
      final stamped = MagazinePage(id: 'p', signature: app.styleSignature);
      final key = GlobalKey();
      Future<List<int>> render(MagazinePage page) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: RepaintBoundary(
                key: key,
                child: MagazineCanvas(
                  edition: MagazineEdition(id: 'e', pages: [page]),
                  index: 0,
                  wardrobe: const [],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        return (await tester.runAsync(() async {
          final image =
              await (key.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage();
          try {
            return (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!.buffer.asUint8List().toList();
          } finally {
            image.dispose();
          }
        }))!;
      }

      final plain = await render(stamped.copy(clearSignature: true));
      final marked = await render(stamped);
      expect(marked, isNot(equals(plain)));
      expect(find.byType(SignatureArt), findsOneWidget);
      await app.saveStyleSignature(const StyleSignature(monogram: 'NEW'));
      expect(await render(stamped), marked);
      await tester.runAsync(() async {
        await Directory('../docs/screenshots').create(recursive: true);
        await File(
          '../docs/screenshots/eternity-magazine-stamp.png',
        ).writeAsBytes(marked);
      });
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );

  testWidgets(
    'an old Signature editor cannot overwrite a restore or another editor',
    (tester) async {
      final app = AppController(await SharedPreferences.getInstance());
      await tester.pumpWidget(MaterialApp(home: StyleSignaturePage(app: app)));
      await tester.pumpAndSettle();
      await app.saveStyleSignature(const StyleSignature(monogram: 'NEW'));
      await tester.pumpAndSettle();
      for (
        var i = 0;
        i < 10 && find.text('Apply signature').hitTestable().evaluate().isEmpty;
        i++
      ) {
        await tester.dragFrom(const Offset(10, 400), const Offset(0, -120));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Apply signature'));
      await tester.pumpAndSettle();
      expect(app.styleSignature.monogram, 'NEW');
      expect(find.textContaining('Signature was not applied'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );

  testWidgets(
    'Magazine switch stamps, updates and removes an applied signature with autosave',
    (tester) async {
      final app = AppController(await SharedPreferences.getInstance());
      await app.saveStyleSignature(const StyleSignature(monogram: 'AY'));
      final store = MagazineStore(
        app.prefs,
        app.workspace,
        () => app.workspace,
      );
      const edition = MagazineEdition(
        id: 'e',
        pages: [MagazinePage(id: 'p')],
      );
      await store.save(edition);
      await tester.pumpWidget(
        MaterialApp(
          home: MagazineEditor(app: app, store: store, initial: edition),
        ),
      );
      await tester.pumpAndSettle();
      final toggle = find.widgetWithText(
        SwitchListTile,
        'Stamp my Style Signature',
      );
      for (var i = 0; i < 20 && toggle.hitTestable().evaluate().isEmpty; i++) {
        await tester.dragFrom(const Offset(10, 400), const Offset(0, -220));
        await tester.pumpAndSettle();
      }
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(store.load().single.pages.single.signature!.monogram, 'AY');
      await app.saveStyleSignature(const StyleSignature(monogram: 'NEW'));
      await tester.pumpAndSettle();
      expect(store.load().single.pages.single.signature!.monogram, 'AY');
      final update = find.text('Update stamp from current Signature');
      for (var i = 0; i < 10 && update.hitTestable().evaluate().isEmpty; i++) {
        await tester.dragFrom(const Offset(10, 400), const Offset(0, -120));
        await tester.pumpAndSettle();
      }
      await tester.tap(update);
      await tester.pumpAndSettle();
      expect(store.load().single.pages.single.signature!.monogram, 'NEW');
      for (var i = 0; i < 10 && toggle.hitTestable().evaluate().isEmpty; i++) {
        await tester.dragFrom(const Offset(10, 400), const Offset(0, 120));
        await tester.pumpAndSettle();
      }
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(store.load().single.pages.single.signature, isNull);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );
}
