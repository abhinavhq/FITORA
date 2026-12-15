import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitora/core/closet.dart';
import 'package:fitora/core/controller.dart';
import 'package:fitora/core/local_write_queue.dart';
import 'package:fitora/core/magazine.dart';
import 'package:fitora/core/project_backup.dart';
import 'package:fitora/core/style_signature.dart';
import 'package:fitora/features/project_backup.dart';

MagazineEdition edit(String id) => MagazineEdition(
  id: id,
  pages: [MagazinePage(id: 'page_$id', heading: 'My private writing')],
);

Future<void> reveal(
  WidgetTester tester,
  Finder target, {
  bool up = false,
}) async {
  for (var i = 0; i < 25 && target.hitTestable().evaluate().isEmpty; i++) {
    final area = tester.getRect(find.byType(Scrollable).first);
    await tester.dragFrom(Offset(area.left + 4, area.center.dy), Offset(0, up ? 200 : -200));
    await tester.pumpAndSettle();
  }
  expect(target.hitTestable(), findsOneWidget);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'ambientMotion': false}));

  test(
    'archive exports only selected canonical documents, never arbitrary preferences',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth.token', 'DO_NOT_EXPORT');
      await prefs.setString('workspace.guest.wardrobe', 'DO_NOT_EXPORT');
      await prefs.setString(
        'workspace.guest.closet.v1',
        jsonEncode({
          ...const ClosetLayout().toJson(),
          'secret': 'DO_NOT_EXPORT',
        }),
      );
      await prefs.setString(
        'workspace.account.styleSignature',
        jsonEncode(const StyleSignature(monogram: 'ZZ').toJson()),
      );
      final store = ProjectBackupStore(prefs, 'guest', () => 'guest');
      final backup = await store.export({'closet'});
      expect(backup.modules.keys, ['closet']);
      expect(backup.encode(), isNot(contains('DO_NOT_EXPORT')));
      expect(backup.encode(), isNot(contains('ZZ')));
      expect(ProjectBackup.decode(backup.encode()).modules, backup.modules);
      await expectLater(store.export({'signature'}), throwsStateError);
    },
  );

  test(
    'untrusted archives reject unknown types, versions, oversized or malformed content',
    () {
      final valid =
          jsonDecode(
                ProjectBackup.create({
                  'signature': const StyleSignature().toJson(),
                }).encode(),
              )
              as Map<String, dynamic>;
      for (final change in <Map<String, dynamic>>[
        {'version': 3},
        {'format': 'other'},
        {'created_at': 'bad'},
        {'token': 'secret'},
        {
          'modules': {'auth': {}},
        },
        {'modules': {}},
        {
          'modules': {
            'signature': {...const StyleSignature().toJson(), 'weight': 99},
          },
        },
      ]) {
        expect(
          () => ProjectBackup.decode(jsonEncode({...valid, ...change})),
          throwsFormatException,
        );
      }
      expect(
        () => ProjectBackup.decode('x' * (backupLimit + 1)),
        throwsFormatException,
      );
      expect(() => ProjectBackup.decode('{broken'), throwsFormatException);
    },
  );

  test(
    'restoration changes one document, invalidates old closet editors and preserves inventory',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final closet = ClosetStore(prefs, 'guest', () => 'guest');
      final old = await closet.save(const ClosetLayout());
      await prefs.setString('workspace.guest.wardrobe', 'owned-records');
      await prefs.setString(
        'workspace.guest.styleSignature',
        jsonEncode(const StyleSignature(monogram: 'AY').toJson()),
      );
      final vault = ProjectBackupStore(prefs, 'guest', () => 'guest');
      final backup = ProjectBackup.create({
        'closet': const ClosetLayout(palette: 'Midnight').toJson(),
        'signature': const StyleSignature().toJson(),
      });
      await vault.restore(backup, 'closet', vault.snapshot('closet'));
      expect(closet.load().palette, 'Midnight');
      expect(closet.load().revision, old.revision + 1);
      await expectLater(closet.save(old), throwsStateError);
      expect(prefs.getString('workspace.guest.wardrobe'), 'owned-records');
      expect(
        jsonDecode(
          prefs.getString('workspace.guest.styleSignature')!,
        )['monogram'],
        'AY',
      );
    },
  );

  test(
    'reviewed restore cannot overwrite edits queued before commit',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final vault = ProjectBackupStore(prefs, 'guest', () => 'guest');
      final reviewed = vault.snapshot('signature');
      final backup = ProjectBackup.create({
        'signature': const StyleSignature().toJson(),
      });
      final edit = localWrites.run(() async {
        await prefs.setString(
          vault.key('signature'),
          jsonEncode(const StyleSignature(monogram: 'NEW').toJson()),
        );
      });
      final restore = vault.restore(backup, 'signature', reviewed);
      await edit;
      await expectLater(restore, throwsStateError);
      expect(jsonDecode(vault.snapshot('signature')!)['monogram'], 'NEW');
    },
  );

  test(
    'workspace changes reject old reviews and never write into another account',
    () async {
      final prefs = await SharedPreferences.getInstance();
      var scope = 'guest';
      final vault = ProjectBackupStore(prefs, scope, () => scope);
      final backup = ProjectBackup.create({
        'signature': const StyleSignature().toJson(),
      });
      scope = 'account';
      await expectLater(
        vault.restore(backup, 'signature', null),
        throwsStateError,
      );
      expect(() => vault.snapshot('signature'), throwsStateError);
      expect(prefs.getString('workspace.account.styleSignature'), isNull);
      expect(prefs.getString('workspace.guest.styleSignature'), isNull);
    },
  );

  test(
    'Signature rejects edits that become stale while queued behind a restore',
    () async {
      final app = AppController(await SharedPreferences.getInstance());
      final vault = ProjectBackupStore(
        app.prefs,
        app.workspace,
        () => app.workspace,
      );
      final expected = jsonEncode(app.styleSignature.toJson());
      final restoring = vault.restore(
        ProjectBackup.create({
          'signature': const StyleSignature(monogram: 'NEW').toJson(),
        }),
        'signature',
        null,
      );
      final stale = app.saveStyleSignature(
        const StyleSignature(monogram: 'OLD'),
        expectedSnapshot: expected,
      );
      await restoring;
      await expectLater(stale, throwsStateError);
      app.refreshStyleSignature();
      expect(app.styleSignature.monogram, 'NEW');
      app.dispose();
    },
  );

  testWidgets(
    'export action returns genuine selected JSON with a privacy-bounded payload',
    (tester) async {
      final app = AppController(await SharedPreferences.getInstance());
      await app.saveStyleSignature(const StyleSignature(monogram: 'AY'));
      ProjectBackup? exported;
      await tester.pumpWidget(
        MaterialApp(
          home: ProjectBackupPage(
            app: app,
            exporter: (bytes, name, mime) async {
              expect(name, 'fitora-local-projects.json');
              expect(mime, 'application/json');
              exported = ProjectBackup.decode(utf8.decode(bytes));
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Export selected projects'));
      await tester.tap(find.text('Export selected projects'));
      await tester.pumpAndSettle();
      expect(exported!.modules.keys, ['signature']);
      expect(exported!.modules['signature']['monogram'], 'AY');
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );

  test(
    'Magazine rejects stale writers after a restore rather than losing restored pages',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final magazine = MagazineStore(prefs, 'guest', () => 'guest');
      await magazine.save(edit('before'));
      final vault = ProjectBackupStore(prefs, 'guest', () => 'guest');
      final backup = ProjectBackup.create({
        'magazines': [edit('restored').toJson()],
      });
      await vault.restore(backup, 'magazines', vault.snapshot('magazines'));
      await expectLater(magazine.save(edit('stale')), throwsStateError);
      expect(magazine.load().single.id, 'restored');
    },
  );

  test(
    'invalid data is preserved on failed export and explicit replacement repairs selected data',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final vault = ProjectBackupStore(prefs, 'guest', () => 'guest');
      await prefs.setString(vault.key('closet'), 'corrupt but preserved');
      await expectLater(vault.export({'closet'}), throwsFormatException);
      expect(vault.snapshot('closet'), 'corrupt but preserved');
      await vault.restore(
        ProjectBackup.create({'closet': const ClosetLayout().toJson()}),
        'closet',
        vault.snapshot('closet'),
      );
      expect(
        ClosetLayout.fromJson(jsonDecode(vault.snapshot('closet')!)).revision,
        1,
      );
    },
  );

  testWidgets(
    'phone review requires explicit confirmation and cancellation changes nothing',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final app = AppController(await SharedPreferences.getInstance());
      final backup = ProjectBackup.create({
        'signature': const StyleSignature(monogram: 'AY').toJson(),
      });
      await tester.pumpWidget(MaterialApp(builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.4)), child: child!), home: ProjectBackupPage(app: app)));
      await reveal(tester, find.byKey(const ValueKey('backup-json')));
      await tester.enterText(
        find.byKey(const ValueKey('backup-json')),
        backup.encode(),
      );
      await reveal(tester, find.text('Review backup'));
      await tester.tap(find.text('Review backup'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Backup could not be reviewed'), findsNothing);
      await reveal(tester, find.text('Restore selected document'));
      await tester.tap(find.text('Restore selected document'));
      await tester.pumpAndSettle();
      expect(find.text('Replace Style Signature?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(app.styleSignature.monogram, 'F');
      await reveal(tester, find.text('Restore selected document'));
      await tester.tap(find.text('Restore selected document'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Replace local project'));
      await tester.pumpAndSettle();
      expect(app.styleSignature.monogram, 'AY');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );
}
