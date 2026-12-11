import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitora/core/controller.dart';
import 'package:fitora/core/fashion_catalog.dart';
import 'package:fitora/core/intelligence.dart';
import 'package:fitora/core/lifestyle.dart';
import 'package:fitora/core/models.dart';
import 'package:fitora/features/fashion_dna.dart';
import 'package:fitora/features/stylist.dart';
import 'package:fitora/core/api.dart';
import 'package:dio/dio.dart';

class FixtureStylistApi extends FitoraApi {
  final bool fail;
  Map<String, dynamic>? sent;
  FixtureStylistApi({this.fail = false});
  @override
  Future<dynamic> get(String path) async => {'available': true};
  @override
  Future<dynamic> put(String path, dynamic data) async => data;
  @override
  Stream<Map<String, dynamic>> stylistEvents(
    Map<String, dynamic> body,
    CancelToken cancel,
  ) async* {
    sent = body;
    yield {
      'type': 'context',
      'cards': [
        {
          'item_ids': ['sample-shirt', 'sample-trousers', 'sample-shoes'],
        },
        {
          'item_ids': ['foreign-item'],
        },
      ],
    };
    yield {'type': 'delta', 'text': 'Fixture styling response.'};
    if (fail) {
      yield {'type': 'error', 'message': 'Fixture provider interrupted.'};
    } else {
      yield {'type': 'done'};
    }
  }
}

class FixtureAccount extends AppController {
  String scope = 'fixture-account';
  FixtureAccount(super.prefs, {required super.api}) {
    guest = false;
    wardrobe = List.of(sampleWardrobe);
  }
  @override
  String get workspace => scope;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'ambientMotion': false}));
  testWidgets(
    'Changing workspace hides open conversations and memory editors',
    (tester) async {
      final app = FixtureAccount(
        await SharedPreferences.getInstance(),
        api: FixtureStylistApi(),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: StylistPage(app: app, openStudio: () {}),
        ),
      );
      await tester.pumpAndSettle();
      app.scope = 'different-account';
      app.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.text('Workspace changed'), findsOneWidget);
      expect(find.text('Ask your stylist'), findsNothing);
      app.scope = 'fixture-account';
      app.intelligence = const IntelligenceState(
        memory: 'Fixture private note',
      );
      await tester.pumpWidget(
        MaterialApp(home: StylistPreferencesPage(app: app)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fixture private note'), findsOneWidget);
      app.scope = 'different-account';
      app.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.text('Workspace changed'), findsOneWidget);
      expect(find.text('Fixture private note'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );
  for (final failed in [false, true]) {
    testWidgets(
      'Configured fixture stream ${failed ? 'retains incomplete failure' : 'saves completion and hands actual IDs to Studio'}',
      (tester) async {
        tester.view.physicalSize = const Size(1100, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final api = FixtureStylistApi(fail: failed);
        final app = FixtureAccount(
          await SharedPreferences.getInstance(),
          api: api,
        );
        app.intelligence = const IntelligenceState(
          memory: 'Do not send this disabled memory',
        );
        var studioOpened = false;
        await tester.pumpWidget(
          MaterialApp(
            home: StylistPage(app: app, openStudio: () => studioOpened = true),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.text('Send this conversation to the configured AI provider'),
        );
        await tester.tap(find.text('Include wardrobe names and attributes'));
        await tester.enterText(
          find.widgetWithText(TextField, 'Ask your stylist'),
          'What can I rewear?',
        );
        await tester.ensureVisible(find.text('Send to stylist'));
        await tester.tap(find.text('Send to stylist'));
        await tester.pumpAndSettle();
        expect(api.sent!['memory'], '');
        expect(api.sent!['consent'], isTrue);
        expect(api.sent!['share_wardrobe'], isTrue);
        expect(
          app.intelligence.conversations.single.messages.last.complete,
          !failed,
        );
        expect(find.text('Fixture styling response.'), findsOneWidget);
        if (failed) {
          expect(find.text('FITORA / INCOMPLETE'), findsOneWidget);
          expect(find.text('Open combination in Studio'), findsNothing);
        } else {
          expect(find.text('Open combination in Studio'), findsOneWidget);
          await tester.ensureVisible(find.text('Open combination in Studio'));
          await tester.tap(find.text('Open combination in Studio'));
          await tester.pumpAndSettle();
          expect(studioOpened, isTrue);
          expect(app.pieces.map((p) => p.itemId).toSet(), {
            'sample-shirt',
            'sample-trousers',
            'sample-shoes',
          });
        }
        await tester.pumpWidget(const SizedBox());
        app.dispose();
      },
    );
  }
  test(
    'DNA uses explicit points, separates inventory, and respects source controls',
    () {
      final look = FashionCatalog.looks.first;
      final finder = StyleChoices(votes: {look['id']: 'like'});
      FashionDna calculate(IntelligenceState settings) => FashionDna.calculate(
        settings: settings,
        aesthetics: ['Vintage', 'Vintage'],
        colors: ['navy', 'navy'],
        finder: finder,
        wardrobe: [
          sampleWardrobe.first,
          sampleWardrobe[1].copy(archived: true),
        ],
        saved: [],
        lifestyle: const LifestyleState(
          wears: [
            WearEntry('a', '2026-12-10', ['sample-shirt']),
            WearEntry('b', '2026-12-10', ['sample-shirt']),
          ],
        ),
      );
      final dna = calculate(const IntelligenceState());
      expect(
        dna.styles['Vintage'],
        3 +
            (finder.scores
                    .where((s) => s.name == 'Vintage')
                    .firstOrNull
                    ?.points ??
                0),
      );
      expect(
        dna.styleTotal,
        3 + finder.scores.fold(0, (sum, s) => sum + s.points),
      );
      expect(dna.pieces, 1);
      expect(dna.wearDays, 1);
      expect(dna.signatureColors, ['navy']);
      final excluded = calculate(
        const IntelligenceState(
          includeProfile: false,
          includeFinder: false,
          includeWardrobe: false,
        ),
      );
      expect(excluded.styles, isEmpty);
      expect(excluded.categories, isEmpty);
      expect(excluded.signatureColors, isEmpty);
      expect(excluded.pieces, 0);
    },
  );
  test(
    'Explicit memory, partial history and style moments restore without overwriting wardrobe',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      expect(app.intelligence.memoryEnabled, isFalse);
      final moment = app.fashionDna.snapshot('My beginning');
      await app.saveIntelligence(
        app.intelligence.copy(
          memory: 'Loose fits',
          memoryEnabled: false,
          persona: 'practical',
          moments: [moment],
          conversations: [
            const StyleConversation('c', 'A question', '2026-12-11T00:00:00Z', [
              ChatTurn('user', 'Hello'),
              ChatTurn('assistant', 'Partial', complete: false),
            ]),
          ],
        ),
      );
      final restored = AppController(prefs);
      expect(restored.intelligence.memory, 'Loose fits');
      expect(restored.intelligence.memoryEnabled, isFalse);
      expect(
        restored.intelligence.conversations.single.messages.last.complete,
        isFalse,
      );
      expect(restored.intelligence.moments.single.label, 'My beginning');
      expect(restored.wardrobe.length, sampleWardrobe.length);
      await restored.saveIntelligence(
        restored.intelligence.copy(memory: '', conversations: []),
      );
      expect(restored.intelligence.moments.length, 1);
      app.dispose();
      restored.dispose();
    },
  );
  test('Intelligence limits reject excess history before writing', () async {
    final app = AppController(await SharedPreferences.getInstance());
    await expectLater(
      app.saveIntelligence(
        app.intelligence.copy(
          conversations: [
            for (var i = 0; i < 11; i++)
              StyleConversation('c$i', 'Title', '2026-12-11T00:00:00Z', []),
          ],
        ),
      ),
      throwsStateError,
    );
    expect(app.intelligence.conversations, isEmpty);
    app.dispose();
  });
  testWidgets('Fashion DNA saves real moments at phone width and large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final app = AppController(await SharedPreferences.getInstance());
    app.aesthetics = ['Vintage'];
    app.colors = ['navy'];
    app.reduceMotion = true;
    await tester.pumpWidget(
      MaterialApp(
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(
            c,
          ).copyWith(textScaler: const TextScaler.linear(1.4)),
          child: child!,
        ),
        home: FashionDnaPage(app: app),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Save a style moment'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save a style moment'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save a style moment'));
    await tester.pumpAndSettle();
    expect(app.intelligence.moments.single.styles['Vintage'], 3);
    expect(app.intelligence.moments.single.colors, ['navy']);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });
  testWidgets(
    'Guest stylist exposes no fake reply and memory is explicitly editable',
    (tester) async {
      final app = AppController(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        MaterialApp(
          home: StylistPage(app: app, openStudio: () {}),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('No sample AI replies'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Send to stylist'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Send to stylist'),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.byTooltip('Stylist preferences and memory'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'What should FITORA remember?'),
        'Prefer rewearing navy layers',
      );
      await tester.scrollUntilVisible(
        find.text('Save preferences'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save preferences'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save preferences'));
      await tester.pumpAndSettle();
      expect(app.intelligence.memory, 'Prefer rewearing navy layers');
      expect(app.intelligence.memoryEnabled, isFalse);
      expect(app.intelligence.conversations, isEmpty);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );
}
