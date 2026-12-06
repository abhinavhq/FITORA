import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitora/core/controller.dart';
import 'package:fitora/core/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'Studio undo/redo, deduplication and draft survive restoration',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      app.addPiece(sampleWardrobe[0]);
      app.addPiece(sampleWardrobe[0]);
      expect(app.pieces.length, 1);
      app.addPiece(sampleWardrobe[1]);
      app.undo();
      expect(app.pieces.length, 1);
      app.redo();
      expect(app.pieces.length, 2);
      app.checkpoint();
      app.updatePiece(0, app.pieces[0].copy(x: .7, angle: .3));
      await app.persistDraft();
      final restored = AppController(prefs);
      expect(restored.pieces[0].x, .7);
      expect(restored.pieces[0].angle, .3);
      app.dispose();
      restored.dispose();
    },
  );
  test(
    'Only actual sample inventory can be saved and all changes persist',
    () async {
      final prefs = await SharedPreferences.getInstance(),
          app = AppController(await SharedPreferences.getInstance());
      app.pieces = [const CanvasPiece('not-owned')];
      expect(() => app.saveLook('Invalid'), throwsStateError);
      app.pieces = [];
      app.addPiece(sampleWardrobe.first);
      await app.saveLook('My sample look');
      final restored = AppController(prefs);
      expect(restored.saved.single.name, 'My sample look');
      expect(restored.saved.single.itemIds, ['sample-shirt']);
      app.dispose();
      restored.dispose();
    },
  );
  test('Theme preview is reversible and application is persistent', () async {
    final prefs = await SharedPreferences.getInstance(),
        app = AppController(await SharedPreferences.getInstance());
    app.preview('Cherry Blossom');
    expect(app.previewTheme, 'Cherry Blossom');
    expect(prefs.getString('theme'), isNull);
    app.preview(null);
    expect(app.themeName, 'Editorial Dream');
    await app.applyTheme('Midnight Atelier');
    final restored = AppController(prefs);
    expect(restored.themeName, 'Midnight Atelier');
    app.dispose();
    restored.dispose();
  });
  test('Guest generation never invents sample clothing', () async {
    final app = AppController(await SharedPreferences.getInstance());
    final results = await app.generate('casual');
    expect(results, isNotEmpty);
    for (final result in results) {
      expect(
        (result['item_ids'] as List).every(
          (id) => app.wardrobe.any((g) => g.id == id),
        ),
        isTrue,
      );
    }
    app.wardrobe.clear();
    expect(await app.generate('casual'), isEmpty);
    app.dispose();
  });
}
