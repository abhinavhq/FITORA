import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitora/core/controller.dart';
import 'package:fitora/core/lifestyle.dart';
import 'package:fitora/core/models.dart';
import 'package:fitora/features/planner.dart';
import 'package:fitora/features/trend_radar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'ambientMotion': false}));
  test('Money uses exact minor units and rejects unsupported input', () {
    expect(parseMoneyMinor('123.45'), 12345);
    expect(parseMoneyMinor('0'), 0);
    expect(parseMoneyMinor('2.5'), 250);
    for (final input in ['-1', 'NaN', '1.234', '1e4', '', '10000001']) {
      expect(parseMoneyMinor(input), isNull);
    }
  });
  test(
    'Only distinct recorded wear-days affect utilization and cost per wear',
    () {
      const state = LifestyleState(
        wears: [
          WearEntry('a', '2026-12-01', ['sample-shirt']),
          WearEntry('b', '2026-12-01', ['sample-shirt', 'sample-jeans']),
          WearEntry('c', '2026-12-02', ['sample-shirt']),
        ],
        purchases: [PurchaseRecord('sample-shirt', 10000, 'INR')],
      );
      expect(state.wearCount('sample-shirt'), 2);
      expect(state.costPerWear('sample-shirt'), 50);
      expect(state.costPerWear('sample-shoes'), isNull);
      expect(state.utilization(sampleWardrobe), .25);
      expect(
        const LifestyleState(
          purchases: [PurchaseRecord('sample-shirt', 10000, 'INR')],
        ).costPerWear('sample-shirt'),
        isNull,
      );
      expect(state.withoutItem('sample-shirt').purchases, isEmpty);
    },
  );
  test(
    'Plans, packing, explicit wear and purchases restore; undo recalculates',
    () async {
      final prefs = await SharedPreferences.getInstance(),
          app = AppController(await SharedPreferences.getInstance());
      final today = calendarDate(DateTime.now());
      final plan = OutfitPlan(
        id: 'p',
        date: today,
        title: 'My day',
        itemIds: ['sample-shirt', 'sample-shoes'],
        packedIds: ['sample-shirt'],
      );
      await app.saveLifestyle(
        LifestyleState(
          plans: [plan],
          purchases: const [PurchaseRecord('sample-shirt', 5000, 'INR')],
        ),
      );
      expect(app.lifestyle.wearCount('sample-shirt'), 0);
      await app.logPlan(plan);
      expect(app.lifestyle.wearCount('sample-shirt'), 1);
      expect(app.lifestyle.costPerWear('sample-shirt'), 50);
      final restored = AppController(prefs);
      expect(restored.lifestyle.plans.single.packedIds, ['sample-shirt']);
      expect(restored.lifestyle.plans.single.worn, isTrue);
      await restored.removeWear(restored.lifestyle.wears.single);
      expect(restored.lifestyle.plans.single.worn, isFalse);
      expect(restored.lifestyle.costPerWear('sample-shirt'), isNull);
      await restored.deleteGarment(restored.wardrobe.first);
      expect(restored.lifestyle.plans.single.itemIds, ['sample-shoes']);
      expect(restored.lifestyle.purchases, isEmpty);
      app.dispose();
      restored.dispose();
    },
  );
  test('Future and duplicate wear cannot inflate analytics', () async {
    final app = AppController(await SharedPreferences.getInstance());
    final future = OutfitPlan(
      id: 'f',
      date: calendarDate(DateTime.now().add(const Duration(days: 2))),
      title: 'Future',
      itemIds: ['sample-shirt'],
    );
    await app.saveLifestyle(LifestyleState(plans: [future]));
    await expectLater(app.logPlan(future), throwsStateError);
    expect(app.lifestyle.wears, isEmpty);
    final today = OutfitPlan(
      id: 'p',
      date: calendarDate(DateTime.now()),
      title: 'Today',
      itemIds: ['sample-shirt'],
    );
    await app.saveLifestyle(LifestyleState(plans: [today]));
    await app.logPlan(today);
    await expectLater(app.logPlan(today), throwsStateError);
    expect(app.lifestyle.wears.length, 1);
    app.dispose();
  });
  test(
    'Combined packing updates selected plans without counting wears',
    () async {
      final app = AppController(await SharedPreferences.getInstance());
      final plans = [
        for (final id in ['a', 'b', 'c'])
          OutfitPlan(
            id: id,
            date: calendarDate(DateTime.now()),
            title: id,
            itemIds: ['sample-shirt'],
          ),
      ];
      await app.saveLifestyle(LifestyleState(plans: plans));
      await app.packForPlans({'a', 'b'}, 'sample-shirt', true);
      await app.packForPlans({'a', 'b'}, 'sample-shirt', true);
      expect(app.lifestyle.plans[0].packedIds, ['sample-shirt']);
      expect(app.lifestyle.plans[1].packedIds, ['sample-shirt']);
      expect(app.lifestyle.plans[2].packedIds, isEmpty);
      expect(app.lifestyle.wears, isEmpty);
      await app.packForPlans({'a'}, 'sample-shirt', false);
      expect(app.lifestyle.plans[0].packedIds, isEmpty);
      expect(app.lifestyle.plans[1].packedIds, ['sample-shirt']);
      app.dispose();
    },
  );
  testWidgets('Planner saves real selections and keeps the unworn state', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final app = AppController(await SharedPreferences.getInstance());
    await tester.pumpWidget(MaterialApp(home: PlannerPage(app: app)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plan an outfit or trip'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Plan title'),
      'Test trip',
    );
    await tester.tap(find.text('The everyday Oxford'));
    await tester.ensureVisible(find.text('Save plan'));
    await tester.tap(find.text('Save plan'));
    await tester.pumpAndSettle();
    expect(app.lifestyle.plans.single.title, 'Test trip');
    expect(app.lifestyle.plans.single.itemIds, ['sample-shirt']);
    expect(app.lifestyle.wears, isEmpty);
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });
  testWidgets(
    'Weekly navigation filters plans on a narrow large-text display',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final app = AppController(await SharedPreferences.getInstance());
      await app.saveLifestyle(
        LifestyleState(
          plans: [
            OutfitPlan(
              id: 'now',
              date: calendarDate(DateTime.now()),
              title: 'This week outfit',
              itemIds: ['sample-shirt'],
            ),
            OutfitPlan(
              id: 'later',
              date: calendarDate(DateTime.now().add(const Duration(days: 30))),
              title: 'Later outfit',
              itemIds: ['sample-shirt'],
            ),
          ],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.4)),
            child: child!,
          ),
          home: PlannerPage(app: app),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Weekly view'));
      await tester.tap(find.text('Weekly view'));
      await tester.pumpAndSettle();
      expect(find.text('This week outfit'), findsOneWidget);
      expect(find.text('Later outfit'), findsNothing);
      await tester.ensureVisible(find.byTooltip('Next week'));
      await tester.tap(find.byTooltip('Next week'));
      await tester.pumpAndSettle();
      expect(find.text('This week outfit'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );
  testWidgets('Dated trend research opens a real wardrobe experiment', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final app = AppController(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      MaterialApp(
        home: TrendRadarPage(app: app, openStudio: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Signals, not rules.'), findsOneWidget);
    expect(find.text('RESEARCHED 11 DECEMBER 2026'), findsOneWidget);
    await tester.tap(find.text('Try with my wardrobe').first);
    await tester.pumpAndSettle();
    expect(find.text('The Experiment Lab'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });
}
