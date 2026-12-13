import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitora/core/controller.dart';
import 'package:fitora/core/style_signature.dart';
import 'package:fitora/design/style_signature.dart';
import 'package:fitora/features/style_signature.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'ambientMotion': false}));
  test('invalid geometry and unsafe metadata are rejected', () {
    for (final entry in <String, dynamic>{'rotation': double.nan, 'weight': 9, 'ink': 0, 'frame': 'remote', 'monogram': 'ABCD', 'version': 2}.entries) {
      expect(() => StyleSignature.fromJson({...const StyleSignature().toJson(), entry.key: entry.value}), throwsFormatException);
    }
    expect(() => StyleSignature.fromJson({...const StyleSignature().toJson(), 'url': 'https://example.com'}), throwsFormatException);
  });
  test('SVG escapes user text and emits genuine editable geometry', () {
    final svg = const StyleSignature(monogram: '<&"', frame: 'Diamond', symbol: 'Leaf', rotation: 20).svg();
    expect(svg, contains('&lt;&amp;&quot;'));
    expect(svg, contains('50,5 95,50'));
    expect(svg, contains('rotate(20.00)'));
    expect(svg, isNot(contains('<script')));
    expect(svg, isNot(contains('href=')));
  });
  test('save uses isolated local storage and legacy emblems remain selectable', () async {
    final prefs = await SharedPreferences.getInstance();
    final app = AppController(prefs);
    await app.saveStyleSignature(const StyleSignature(monogram: 'AY', useAsEmblem: true));
    final stored = StyleSignature.fromJson(jsonDecode(prefs.getString('workspace.guest.styleSignature')!));
    expect(stored.monogram, 'AY');
    expect(stored.useAsEmblem, isTrue);
    await app.setAvatar('leaf');
    expect(app.styleSignature.useAsEmblem, isFalse);
    expect(app.styleSignature.monogram, 'AY');
    expect(app.avatarId, 'leaf');
    app.dispose();
  });
  testWidgets('renderer preserves transparent pixels and responds to customization', (tester) async {
    final key = GlobalKey();
    Future<List<int>> render(StyleSignature signature) async {
      await tester.pumpWidget(MaterialApp(home: Center(child: RepaintBoundary(key: key, child: SignatureArt(signature)))));
      await tester.pumpAndSettle();
      return (await tester.runAsync(() async {
        final image = await (key.currentContext!.findRenderObject() as RenderRepaintBoundary).toImage();
        try { return (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List().toList(); }
        finally { image.dispose(); }
      }))!;
    }
    final original = await render(const StyleSignature());
    expect(original[3], 0);
    final changed = await render(const StyleSignature(frame: 'Diamond', symbol: 'Leaf', ink: 0xFF17191D, rotation: 25));
    expect(changed, isNot(equals(original)));
    final paper = await render(const StyleSignature(transparent: false));
    expect(paper[3], 255);
  });
  testWidgets('phone editor exports real SVG without applying draft implicitly', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final app = AppController(await SharedPreferences.getInstance());
    String? exported;
    await tester.pumpWidget(MaterialApp(home: StyleSignaturePage(app: app, exporter: (bytes, name, mime) async { exported = utf8.decode(bytes); expect(mime, 'image/svg+xml'); })));
    await tester.pumpAndSettle();
    for (var i = 0; i < 12 && find.byType(TextField).evaluate().isEmpty; i++) { await tester.drag(find.byType(Scrollable).first, const Offset(0, -200)); await tester.pumpAndSettle(); }
    await tester.enterText(find.byType(TextField).first, 'AY');
    await tester.pumpAndSettle();
    final button = find.text('Export SVG');
    for (var i = 0; i < 12 && button.hitTestable().evaluate().isEmpty; i++) { await tester.drag(find.byType(Scrollable).first, const Offset(0, 200)); await tester.pumpAndSettle(); }
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(exported, contains('>AY</text>'));
    expect(app.styleSignature.monogram, 'F');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });
}
