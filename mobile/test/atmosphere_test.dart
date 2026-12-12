import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitora/core/atmosphere.dart';
import 'package:fitora/core/controller.dart';
import 'package:fitora/features/atmosphere_studio.dart';
import 'package:fitora/design/atmosphere_layer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'ambientMotion': false}));
  test(
    'Versioned imports reject unknown keys, duplicates and unsafe scale values',
    () {
      final original = const AtmosphereSettings(
        scene: 'rain',
        textScale: 1.2,
        shortcuts: ['create', 'planner'],
      ).toJson();
      expect(
        AtmosphereSettings.fromJson(jsonDecode(jsonEncode(original))).scene,
        'rain',
      );
      for (final invalid in [
        {...original, 'remote_url': 'https://example.com'},
        {...original, 'schema': 2},
        {...original, 'text_scale': .5},
        {...original, 'text_scale': double.nan},
        {
          ...original,
          'shortcuts': ['create', 'create'],
        },
        {...original, 'scene': 'unimplemented'},
      ]) {
        expect(
          () => AtmosphereSettings.fromJson(invalid),
          throwsFormatException,
        );
      }
      expect(
        const AtmosphereTextScaler(TextScaler.linear(2), 1.3).scale(20),
        52,
      );
    },
  );
  test(
    'Preview is reversible, apply persists, and low power disables ambient loops',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      app.ambientMotion = true;
      expect(app.ambientEnabled, isTrue);
      app.previewAtmosphere(
        const AtmosphereSettings(scene: 'snow', lowPower: true),
      );
      expect(app.ambientEnabled, isFalse);
      expect(prefs.getString('atmosphere'), isNull);
      app.previewAtmosphere(null);
      expect(app.ambientEnabled, isTrue);
      await app.setAtmosphere(
        const AtmosphereSettings(
          scene: 'petals',
          typography: 'modern',
          lowPower: true,
          shortcuts: ['everyday', 'create'],
        ),
      );
      final restored = AppController(prefs);
      expect(restored.atmosphere.scene, 'petals');
      expect(restored.atmosphere.shortcuts, ['everyday', 'create']);
      expect(restored.ambientEnabled, isFalse);
      expect(restored.themeName, app.themeName);
      app.dispose();
      restored.dispose();
    },
  );
  testWidgets(
    'Static scenes preserve controls and settle without an animation loop',
    (tester) async {
      var taps = 0;
      for (final scene in ['none', 'rain', 'snow', 'petals', 'fireflies']) {
        await tester.pumpWidget(
          MaterialApp(
            home: AtmosphereLayer(
              scene: scene,
              animate: false,
              child: Scaffold(
                body: TextButton(
                  onPressed: () => taps++,
                  child: const Text('Still usable'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Still usable'));
        expect(tester.takeException(), isNull);
      }
      expect(taps, 5);
    },
  );
  testWidgets('Studio previews scene, applies settings and preserves theme', (
    tester,
  ) async {
    final app = AppController(await SharedPreferences.getInstance());
    final theme = app.themeName;
    await tester.pumpWidget(MaterialApp(home: AtmosphereStudioPage(app: app)));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('rain'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('rain'));
    await tester.tap(find.text('rain'));
    await tester.pumpAndSettle();
    expect(app.effectiveAtmosphere.scene, 'rain');
    expect(app.atmosphere.scene, 'none');
    await tester.tap(find.byTooltip('Apply atmosphere settings'));
    await tester.pumpAndSettle();
    expect(app.atmosphere.scene, 'rain');
    expect(app.themeName, theme);
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });
}
