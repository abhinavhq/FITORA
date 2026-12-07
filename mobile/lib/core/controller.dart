import 'creative.dart';
import 'fashion_catalog.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../design/tokens.dart';
import 'api.dart';
import 'models.dart';

class AppController extends ChangeNotifier {
  final SharedPreferences prefs;
  final FitoraApi api;
  AppController(this.prefs, {FitoraApi? api}) : api = api ?? FitoraApi() {
    themeName = prefs.getString('theme') ?? 'Editorial Dream';
    systemTheme = prefs.getBool('systemTheme') ?? false;
    reduceMotion = prefs.getBool('reduceMotion') ?? false;
    customAccent = Color(prefs.getInt('customAccent') ?? 0xFF5946C8);
    guest = !configured || Supabase.instance.client.auth.currentSession == null;
    restoreWorkspace();
  }
  CreativeWorkspace creative = const CreativeWorkspace();
  StyleChoices? styleChoices;
  List<Garment> wardrobe = [];
  List<SavedLook> saved = [];
  List<CanvasPiece> pieces = [];
  final List<List<CanvasPiece>> _undo = [], _redo = [];
  String themeName = 'Editorial Dream',
      displayName = '',
      draftName = 'Untitled edit';
  String? previewTheme;
  Color customAccent = const Color(0xFF5946C8);
  int boardColor = 0xFFF0EBE5;
  bool guest = true, busy = false, systemTheme = false, reduceMotion = false;
  String? error;
  bool get motionReduced =>
      reduceMotion ||
      WidgetsBinding
          .instance
          .platformDispatcher
          .accessibilityFeatures
          .disableAnimations;
  List<String> aesthetics = [], colors = [], occasions = [], fits = [];
  Timer? _autosave;
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  String get workspace =>
      guest ? 'guest' : Supabase.instance.client.auth.currentUser!.id;
  String key(String suffix) => 'workspace.$workspace.$suffix';
  AtelierTheme palette(Brightness system) {
    final name =
        previewTheme ??
        (systemTheme
            ? (system == Brightness.dark
                  ? 'Midnight Atelier'
                  : 'Editorial Dream')
            : themeName);
    return name == 'Personal Atelier'
        ? customPalette(customAccent)
        : palettes.firstWhere(
            (p) => p.name == name,
            orElse: () => palettes.first,
          );
  }

  void restoreWorkspace() {
    creative = const CreativeWorkspace();
    styleChoices = null;
    wardrobe = guest ? [...sampleWardrobe] : [];
    saved = [];
    pieces = [];
    _undo.clear();
    _redo.clear();
    try {
      if (guest && prefs.getString(key('wardrobe')) != null)
        wardrobe = (jsonDecode(prefs.getString(key('wardrobe'))!) as List)
            .map((j) => Garment.fromJson(j))
            .toList();
      if (guest && prefs.getString(key('saved')) != null)
        saved = (jsonDecode(prefs.getString(key('saved'))!) as List)
            .map((j) => SavedLook.fromJson(j))
            .toList();
      final draft = prefs.getString(key('draft'));
      if (draft != null) {
        final data = jsonDecode(draft);
        pieces = (data['pieces'] as List)
            .map((j) => CanvasPiece.fromJson(j))
            .toList();
        draftName = data['name'] ?? 'Untitled edit';
        boardColor = data['background'] ?? 0xFFF0EBE5;
      }
      aesthetics = prefs.getStringList(key('aesthetics')) ?? [];
      colors = prefs.getStringList(key('colors')) ?? [];
      occasions = prefs.getStringList(key('occasions')) ?? [];
      fits = prefs.getStringList(key('fits')) ?? [];
      displayName = prefs.getString(key('name')) ?? '';
      final creativeData = prefs.getString(key('creative'));
      if (creativeData != null)
        creative = CreativeWorkspace.fromJson(jsonDecode(creativeData));
      final choices = prefs.getString(key('styleFinder'));
      if (choices != null)
        styleChoices = StyleChoices.fromJson(jsonDecode(choices));
    } catch (_) {
      error =
          'A local draft could not be restored. Your server wardrobe has not been changed.';
    }
  }

  Future<bool> perform(Future<void> Function() action) async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (e) {
      error = FitoraApi.error(e);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    if (guest) return;
    final rows = await api.get('/wardrobe?limit=100');
    wardrobe = (rows as List).map((j) => Garment.fromJson(j)).toList();
    saved = ((await api.get('/outfits')) as List)
        .map((j) => SavedLook.fromJson(j))
        .toList();
    final profile = await api.get('/profile') as List;
    if (profile.isNotEmpty) {
      final p = profile.first['preferences'];
      displayName = p['display_name'] ?? '';
      aesthetics = List<String>.from(p['aesthetics'] ?? []);
      colors = List<String>.from(p['colors'] ?? []);
      fits = List<String>.from(p['fits'] ?? []);
      occasions = List<String>.from(p['occasions'] ?? []);
    }
    final creativeRows = await api.get('/creative');
    creative = CreativeWorkspace.fromJson(
      Map<String, dynamic>.from(creativeRows['document']),
    );
    final finder = await api.get('/style-finder');
    styleChoices = StyleChoices.fromJson(
      Map<String, dynamic>.from(finder['state']),
    );
    final restored = prefs.getString(key('draft'));
    if (restored == null) {
      final drafts = await api.get('/studio/draft');
      if (drafts is List && drafts.isNotEmpty) {
        final d = drafts.first['document'];
        pieces = (d['pieces'] as List)
            .map((p) => CanvasPiece.fromJson(p))
            .toList();
        draftName = d['name'];
        boardColor = d['background'];
      }
    }
    notifyListeners();
  }

  Future<void> enterAccount() async {
    _autosave?.cancel();
    guest = false;
    restoreWorkspace();
    await refresh();
  }

  Future<void> signOut() async {
    _autosave?.cancel();
    await Supabase.instance.client.auth.signOut();
    guest = true;
    restoreWorkspace();
    notifyListeners();
  }

  Future<void> persistWardrobe() async {
    if (guest)
      await prefs.setString(
        key('wardrobe'),
        jsonEncode(wardrobe.map((g) => g.toJson()).toList()),
      );
  }

  Future<void> saveGarment(Garment item, {bool editing = false}) async {
    var result = item;
    if (!guest) {
      final rows = editing
          ? await api.patch('/wardrobe/${item.id}', item.payload)
          : await api.post('/wardrobe', item.payload);
      result = Garment.fromJson((rows as List).first);
    }
    final index = wardrobe.indexWhere((g) => g.id == item.id);
    if (index < 0) {
      wardrobe.add(result);
    } else {
      wardrobe[index] = result;
    }
    await persistWardrobe();
    notifyListeners();
  }

  Future<void> deleteGarment(Garment item) async {
    if (!guest) await api.delete('/wardrobe/${item.id}');
    wardrobe.removeWhere((g) => g.id == item.id);
    creative = creative.copy(
      boards: [
        for (final b in creative.boards)
          Moodboard(
            id: b.id,
            name: b.name,
            note: b.note,
            itemIds: b.itemIds.where((id) => id != item.id).toList(),
            editorialIds: b.editorialIds,
            colors: b.colors,
          ),
      ],
    );
    await prefs.setString(key('creative'), jsonEncode(creative.toJson()));
    pieces.removeWhere((p) => p.itemId == item.id);
    await persistWardrobe();
    await persistDraft();
    notifyListeners();
  }

  Future<void> saveLook(String name) async {
    final ids = pieces.map((p) => p.itemId).toSet().toList();
    if (ids.isEmpty)
      throw StateError('Add at least one piece to your canvas first.');
    if (ids.any((id) => !wardrobe.any((g) => g.id == id && !g.archived)))
      throw StateError(
        'Some pieces are no longer in your wardrobe. Update the canvas first.',
      );
    if (guest) {
      saved.add(
        SavedLook(DateTime.now().microsecondsSinceEpoch.toString(), name, ids),
      );
      await prefs.setString(
        key('saved'),
        jsonEncode(saved.map((o) => o.toJson()).toList()),
      );
    } else {
      await api.post('/outfits', {'name': name, 'item_ids': ids});
      await refresh();
    }
    draftName = name;
    await persistDraft();
    notifyListeners();
  }

  Future<void> deleteLook(SavedLook look) async {
    if (!guest) await api.delete('/outfits/${look.id}');
    saved.removeWhere((s) => s.id == look.id);
    if (guest)
      await prefs.setString(
        key('saved'),
        jsonEncode(saved.map((o) => o.toJson()).toList()),
      );
    notifyListeners();
  }

  Future<List<Map<String, dynamic>>> generate(String occasion) async {
    if (!guest)
      return List<Map<String, dynamic>>.from(
        (await api.post('/outfits/generate', {
          'occasion': occasion,
        }))['outfits'],
      );
    final items = wardrobe.where((g) => !g.archived).toList();
    final tops = items.where((g) => FashionCatalog.role(g.category) == 'top'),
        bottoms = items.where(
          (g) => FashionCatalog.role(g.category) == 'bottom',
        ),
        shoes = items.where(
          (g) => FashionCatalog.role(g.category) == 'footwear',
        );
    final combinations = <Map<String, dynamic>>[];
    for (final dress in items.where(
      (g) => FashionCatalog.role(g.category) == 'one_piece',
    )) {
      for (final shoe in shoes) {
        combinations.add({
          'name': '$occasion, considered',
          'item_ids': [dress.id, shoe.id],
          'explanation':
              'A one-piece and footwear combination from your current workspace.',
        });
        if (combinations.length == 5) return combinations;
      }
    }
    for (final top in tops) {
      for (final bottom in bottoms) {
        for (final shoe in shoes) {
          combinations.add({
            'name': '$occasion, considered',
            'item_ids': [top.id, bottom.id, shoe.id],
            'explanation':
                'A complete top, bottom and footwear combination from the sample wardrobe. Try changing a piece in Studio to make the composition your own.',
          });
          if (combinations.length == 5) return combinations;
        }
      }
    }
    return combinations;
  }

  void checkpoint() {
    _undo.add(List.of(pieces));
    if (_undo.length > 40) _undo.removeAt(0);
    _redo.clear();
  }

  void undo() {
    if (!canUndo) return;
    _redo.add(List.of(pieces));
    pieces = _undo.removeLast();
    changed();
  }

  void redo() {
    if (!canRedo) return;
    _undo.add(List.of(pieces));
    pieces = _redo.removeLast();
    changed();
  }

  void addPiece(Garment garment) {
    if (pieces.length >= 30) {
      error =
          'A canvas can hold up to 30 pieces. Remove one before adding another.';
      notifyListeners();
      return;
    }
    if (pieces.any((p) => p.itemId == garment.id)) return;
    checkpoint();
    pieces.add(
      CanvasPiece(
        garment.id,
        x: .3 + (pieces.length % 2) * .4,
        y: .25 + (pieces.length % 3) * .22,
      ),
    );
    changed();
  }

  void updatePiece(int index, CanvasPiece piece) {
    pieces[index] = piece;
    changed();
  }

  void removePiece(int index) {
    checkpoint();
    pieces.removeAt(index);
    changed();
  }

  void bringForward(int index) {
    checkpoint();
    final p = pieces.removeAt(index);
    pieces.add(p);
    changed();
  }

  void arrange([List<String>? ids]) {
    checkpoint();
    final available = ids ?? pieces.map((p) => p.itemId).toList();
    final columns = available.length > 6 ? 3 : 2;
    final rows = (available.length / columns).ceil();
    pieces = [
      for (var i = 0; i < available.length; i++)
        CanvasPiece(
          available[i],
          x: (i % columns + .5) / columns,
          y: rows <= 1 ? .45 : .22 + (i ~/ columns) * .58 / (rows - 1),
          scale: available.length > 6
              ? .65
              : available.length > 4
              ? .85
              : 1,
        ),
    ];
    changed();
  }

  void changed() {
    notifyListeners();
    _autosave?.cancel();
    _autosave = Timer(const Duration(milliseconds: 600), () async {
      try {
        await persistDraft();
      } catch (_) {
        error =
            'Draft is saved on this device. Cloud sync failed; use Sync draft to retry.';
        notifyListeners();
      }
    });
  }

  Map<String, dynamic> get draft => {
    'name': draftName,
    'background': boardColor,
    'pieces': pieces.map((p) => p.toJson()).toList(),
  };
  Future<void> persistDraft() async {
    await prefs.setString(key('draft'), jsonEncode(draft));
    if (!guest) await api.put('/studio/draft', {'document': draft});
  }

  Future<void> applyTheme(String name, {bool system = false}) async {
    themeName = name;
    previewTheme = null;
    systemTheme = system;
    await prefs.setString('theme', name);
    await prefs.setBool('systemTheme', system);
    await prefs.setInt('customAccent', customAccent.toARGB32());
    notifyListeners();
  }

  void preview(String? name) {
    previewTheme = name;
    notifyListeners();
  }

  Future<void> motion(bool value) async {
    reduceMotion = value;
    await prefs.setBool('reduceMotion', value);
    notifyListeners();
  }

  Future<void> preferences({
    required String name,
    required List<String> styles,
    required List<String> palette,
    required List<String> lifestyle,
    required List<String> silhouettes,
  }) async {
    if (!guest)
      await api.put('/profile', {
        'display_name': name,
        'aesthetics': styles,
        'colors': palette,
        'occasions': lifestyle,
        'fits': silhouettes,
        'country': 'IN',
        'currency': 'INR',
      });
    displayName = name;
    aesthetics = styles;
    colors = palette;
    occasions = lifestyle;
    fits = silhouettes;
    await prefs.setString(key('name'), name);
    for (final entry in {
      'aesthetics': styles,
      'colors': palette,
      'occasions': lifestyle,
      'fits': silhouettes,
    }.entries) {
      await prefs.setStringList(key(entry.key), entry.value);
    }
    notifyListeners();
  }

  bool _savingCreative = false;
  Future<void> saveCreative(CreativeWorkspace document) async {
    if (_savingCreative)
      throw StateError('A collection is still saving. Try again in a moment.');
    final scope = workspace;
    _savingCreative = true;
    try {
      if (!guest) await api.put('/creative', {'document': document.toJson()});
      if (scope != workspace)
        throw StateError(
          'The workspace changed while saving. Reopen your collection.',
        );
      await prefs.setString(
        'workspace.$scope.creative',
        jsonEncode(document.toJson()),
      );
      creative = document;
      notifyListeners();
    } finally {
      _savingCreative = false;
    }
  }

  Future<void> rememberSearch(String query) async {
    final value = query.trim();
    if (value.isEmpty) return;
    await saveCreative(
      creative.copy(
        recentSearches: [
          value,
          ...creative.recentSearches.where((s) => s != value),
        ].take(8).toList(),
      ),
    );
  }

  Future<void> saveStyleChoices(
    StyleChoices state, {
    bool apply = false,
  }) async {
    if (!guest)
      await api.put('/style-finder', {
        'state': state.toJson(),
        'apply_profile': apply,
      });
    await prefs.setString(key('styleFinder'), jsonEncode(state.toJson()));
    styleChoices = state;
    if (apply && state.enabled) {
      aesthetics = state.scores.take(3).map((s) => s.name).toList();
      colors = List.of(state.colors);
      fits = List.of(state.fits);
      occasions = List.of(state.occasions);
      for (final e in {
        'aesthetics': aesthetics,
        'colors': colors,
        'fits': fits,
        'occasions': occasions,
      }.entries) {
        await prefs.setStringList(key(e.key), e.value);
      }
    }
    notifyListeners();
  }

  Future<void> resetStyleChoices() async {
    if (!guest) await api.delete('/style-finder');
    await prefs.remove(key('styleFinder'));
    styleChoices = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _autosave?.cancel();
    super.dispose();
  }
}
