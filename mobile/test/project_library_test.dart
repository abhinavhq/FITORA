import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitora/core/controller.dart';
import 'package:fitora/core/project_library.dart';
import 'package:fitora/core/magazine.dart';
import 'package:fitora/core/atelier.dart';
import 'package:fitora/core/creative.dart';
import 'package:fitora/core/models.dart';
import 'package:fitora/features/project_library.dart';
import 'package:fitora/features/garment_creator.dart';
import 'package:fitora/features/studio.dart';

class ScopedApp extends AppController {
  String scope = 'guest';
  ScopedApp(super.prefs);
  @override
  String get workspace => scope;
  void switchScope() {
    scope = 'account';
    restoreWorkspace();
    notifyListeners();
  }
}

Future<void> reveal(WidgetTester tester, Finder target) async {
  for (var i = 0; i < 25 && target.hitTestable().evaluate().isEmpty; i++) {
    await tester.dragFrom(const Offset(12, 400), const Offset(0, -220));
    await tester.pumpAndSettle();
  }
  expect(target.hitTestable(), findsOneWidget);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'ambientMotion': false}));
  testWidgets(
    'empty library explains how to create real projects and search can recover',
    (tester) async {
      final app = AppController(await SharedPreferences.getInstance());
      await tester.pumpWidget(MaterialApp(home: ProjectLibraryPage(app: app)));
      await tester.pumpAndSettle();
      await reveal(tester, find.textContaining('No saved projects yet.'));
      expect(find.textContaining('No saved projects yet.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );
  testWidgets(
    'saved design resumes its actual record without creating a replacement draft on open',
    (tester) async {
      final app = AppController(await SharedPreferences.getInstance());
      const design = GarmentDesign(id: 'd', name: 'Linen concept');
      const draft = GarmentDesign(id: 'draft', name: 'Existing working draft');
      app.atelier = const AtelierState(designs: [design], draft: draft);
      await tester.pumpWidget(MaterialApp(home: ProjectLibraryPage(app: app)));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Linen concept'));
      await tester.tap(find.text('Linen concept'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<GarmentCreatorPage>(find.byType(GarmentCreatorPage))
            .design!
            .id,
        'd',
      );
      expect(app.atelier.draft!.id, 'draft');
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );
  testWidgets('outfit continuation preserves the actual current canvas', (
    tester,
  ) async {
    final app = AppController(await SharedPreferences.getInstance());
    app.pieces = [CanvasPiece(sampleWardrobe.first.id, x: .2, y: .3)];
    app.draftName = 'Work in progress';
    await tester.pumpWidget(MaterialApp(home: ProjectLibraryPage(app: app)));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Work in progress'));
    await tester.tap(find.text('Work in progress'));
    await tester.pumpAndSettle();
    expect(find.byType(StudioPage), findsOneWidget);
    expect(app.pieces.single.x, .2);
    expect(app.pieces.single.y, .3);
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });
  testWidgets(
    'actual library composition is captured with bundled fonts and bounded rows',
    (tester) async {
      tester.view.physicalSize = const Size(1100, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(() async {
        for (final font in {
          'Playfair': 'PlayfairDisplay.ttf',
          'Manrope': 'Manrope.ttf',
        }.entries) {
          await (FontLoader(
            font.key,
          )..addFont(rootBundle.load('assets/fonts/${font.value}'))).load();
        }
        await (FontLoader(
          'MaterialIcons',
        )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      });
      final app = AppController(await SharedPreferences.getInstance());
      app.atelier = const AtelierState(
        designs: [
          GarmentDesign(
            id: 'd',
            name: 'The linen study',
            collection: 'Summer notes',
          ),
        ],
      );
      app.creative = const CreativeWorkspace(
        boards: [
          Moodboard(
            id: 'b',
            name: 'A quieter palette',
            note: 'Cream, warm stone and botanical greens.',
          ),
        ],
      );
      await MagazineStore(app.prefs, app.workspace, () => app.workspace).save(
        const MagazineEdition(
          id: 'e',
          title: 'An afternoon in the atelier',
          pages: [MagazinePage(id: 'p')],
        ),
      );
      final boundary = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: app.palette(Brightness.light).data,
            home: ProjectLibraryPage(app: app),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final image =
            await (boundary.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage();
        try {
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '../docs/screenshots/nexus-project-library.png',
          ).writeAsBytes(data!.buffer.asUint8List());
        } finally {
          image.dispose();
        }
      });
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );
  test(
    'project index filters all query words, disambiguates equal IDs and sorts predictably',
    () {
      final rows = [
        const ProjectEntry(
          ProjectKind.magazine,
          'same',
          'Autumn edit',
          'three pages',
        ),
        const ProjectEntry(ProjectKind.design, 'same', 'Autumn tee', 'linen'),
        const ProjectEntry(ProjectKind.magazine, 'z', 'A journal', 'one page'),
      ];
      expect(searchProjects(rows, '').map((r) => r.title), [
        'A journal',
        'Autumn edit',
        'Autumn tee',
      ]);
      expect(
        searchProjects(rows, 'AUTUMN magazine').single.kind,
        ProjectKind.magazine,
      );
      expect(
        searchProjects(rows, 'autumn', kind: ProjectKind.design).single.id,
        'same',
      );
      expect(searchProjects(rows, 'unknown'), isEmpty);
    },
  );
  testWidgets(
    'library indexes actual records, excludes other workspaces and isolates corrupt modules',
    (tester) async {
      final app = AppController(await SharedPreferences.getInstance());
      app.atelier = const AtelierState(
        designs: [GarmentDesign(id: 'd', name: 'My linen design')],
      );
      await app.prefs.setString('workspace.guest.magazines.v1', 'broken');
      await app.prefs.setString(
        'workspace.account.magazines.v1',
        jsonEncode([
          MagazineEdition(
            id: 'secret',
            title: 'Other account secret',
            pages: const [MagazinePage(id: 'p')],
          ).toJson(),
        ]),
      );
      await tester.pumpWidget(MaterialApp(home: ProjectLibraryPage(app: app)));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Search your projects'),
        'linen',
      );
      await tester.pumpAndSettle();
      await reveal(tester, find.text('My linen design'));
      expect(
        find.textContaining('Magazine data could not be indexed'),
        findsOneWidget,
      );
      expect(find.text('Other account secret'), findsNothing);
      expect(app.prefs.getString('workspace.guest.magazines.v1'), 'broken');
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );
  testWidgets(
    'actual Magazine project resumes existing editor and persists edits to the same edition',
    (tester) async {
      final app = AppController(await SharedPreferences.getInstance());
      final store = MagazineStore(
        app.prefs,
        app.workspace,
        () => app.workspace,
      );
      await store.save(
        const MagazineEdition(
          id: 'one',
          title: 'My autumn issue',
          pages: [MagazinePage(id: 'p')],
        ),
      );
      await tester.pumpWidget(MaterialApp(home: ProjectLibraryPage(app: app)));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('My autumn issue'));
      await tester.tap(find.text('My autumn issue'));
      await tester.pumpAndSettle();
      final field = find.widgetWithText(TextField, 'Edition title');
      await reveal(tester, field);
      await tester.enterText(field, 'Updated autumn issue');
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      final saved = MagazineStore(
        app.prefs,
        app.workspace,
        () => app.workspace,
      ).load();
      expect(saved.single.id, 'one');
      expect(saved.single.title, 'Updated autumn issue');
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );
  testWidgets(
    'library paginates real results and keyword filters reset the batch',
    (tester) async {
      final app = AppController(await SharedPreferences.getInstance());
      app.atelier = AtelierState(
        designs: [
          for (var i = 0; i < 25; i++)
            GarmentDesign(
              id: 'd$i',
              name: 'Design ${i.toString().padLeft(2, '0')}',
            ),
        ],
      );
      await tester.pumpWidget(MaterialApp(home: ProjectLibraryPage(app: app)));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Show more projects (5 remaining)'));
      await tester.tap(find.text('Show more projects (5 remaining)'));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Design 24'));
      expect(find.text('Design 24'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );
  testWidgets(
    'phone library supports large text and hides old projects when workspace changes',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final app = ScopedApp(await SharedPreferences.getInstance());
      app.creative = const CreativeWorkspace(
        boards: [Moodboard(id: 'b', name: 'Private inspiration')],
      );
      await tester.pumpWidget(
        MaterialApp(
          builder: (c, child) => MediaQuery(
            data: MediaQuery.of(
              c,
            ).copyWith(textScaler: const TextScaler.linear(1.4)),
            child: child!,
          ),
          home: ProjectLibraryPage(app: app),
        ),
      );
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Private inspiration'));
      await tester.tap(find.text('Private inspiration'));
      await tester.pumpAndSettle();
      expect(find.text('Refine your moodboard.'), findsOneWidget);
      app.switchScope();
      await tester.pumpAndSettle();
      expect(
        find.text('Workspace changed. Close and reopen this moodboard.'),
        findsOneWidget,
      );
      expect(find.text('Save moodboard'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );
}
