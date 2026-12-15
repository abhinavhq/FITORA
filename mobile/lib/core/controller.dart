import 'atmosphere.dart';
import 'style_signature.dart';
import 'local_write_queue.dart';
import 'atelier.dart';
import 'intelligence.dart';
import 'lifestyle.dart';
import 'creative.dart';
import 'cozy_state.dart';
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
    try {
      final settings = prefs.getString('atmosphere');
      if (settings != null)
        atmosphere = AtmosphereSettings.fromJson(jsonDecode(settings));
    } catch (_) {
      error =
          'Saved atmosphere settings could not be restored; defaults are active.';
    }
    welcomeDismissed = prefs.getBool('accountWelcomeDismissed') ?? false;
    themeName = prefs.getString('theme') ?? 'Editorial Dream';
    systemTheme = prefs.getBool('systemTheme') ?? false;
    reduceMotion = prefs.getBool('reduceMotion') ?? false;
    ambientMotion = prefs.getBool('ambientMotion') ?? true;
    offlineMode = prefs.getBool('offlineMode') ?? false;
    customAccent = Color(prefs.getInt('customAccent') ?? 0xFF96442D);
    guest = !configured || Supabase.instance.client.auth.currentSession == null;
    restoreWorkspace();
  }
  AtmosphereSettings atmosphere = const AtmosphereSettings();
  AtmosphereSettings? atmospherePreview;
  AtmosphereSettings get effectiveAtmosphere => atmospherePreview ?? atmosphere;
  void previewAtmosphere(AtmosphereSettings? value) {
    atmospherePreview = value;
    notifyListeners();
  }

  Future<void> setAtmosphere(AtmosphereSettings value) async {
    await prefs.setString('atmosphere', jsonEncode(value.toJson()));
    atmosphere = value;
    atmospherePreview = null;
    notifyListeners();
  }

  bool welcomeDismissed = false;
  Future<void> dismissWelcome() async {
    await prefs.setBool('accountWelcomeDismissed', true);
    welcomeDismissed = true;
    notifyListeners();
  }

  AtelierState atelier = const AtelierState();
  StyleSignature styleSignature = const StyleSignature();
  IntelligenceState intelligence = const IntelligenceState();
  LifestyleState lifestyle = const LifestyleState();
  CreativeWorkspace creative = const CreativeWorkspace();
  StyleChoices? styleChoices;
  List<Garment> wardrobe = [];
  List<SavedLook> saved = [];
  List<CanvasPiece> pieces = [];
  final List<List<CanvasPiece>> _undo = [], _redo = [];
  String themeName = 'Editorial Dream',
      displayName = '',
      draftName = 'Untitled edit',
      dailyMood = 'Golden Hour',
      weatherLabel = 'Golden Breeze',
      avatarId = 'mark';
  String? previewTheme;
  Color customAccent = const Color(0xFF96442D);
  int boardColor = 0xFFF0EBE5, streakDays = 1;
  bool guest = true,
      busy = false,
      systemTheme = false,
      reduceMotion = false,
      ambientMotion = true,
      offlineMode = false;
  List<CozyNotification> notifications = [...defaultCozyNotifications];
  List<CozyActivity> activityFeed = [];
  String? error;
  bool get motionReduced =>
      reduceMotion ||
      WidgetsBinding
          .instance
          .platformDispatcher
          .accessibilityFeatures
          .disableAnimations;
  bool get ambientEnabled =>
      ambientMotion && !motionReduced && !effectiveAtmosphere.lowPower;
  int get unreadNotifications => notifications.where((n) => !n.read).length;
  Set<String> get unlockedAchievements => {
    if (prefs.getString(key('lastActiveDay')) != null) 'cozy_ritual',
    if (wardrobe.where((g) => !g.archived).length >= 8) 'wardrobe_curator',
    if (saved.isNotEmpty) 'first_look',
    if (creative.boards.isNotEmpty) 'moodboard_weaver',
    if (creative.fusions.isNotEmpty) 'fusion_alchemist',
    if (themeName != 'Editorial Dream' || colors.isNotEmpty) 'palette_explorer',
  };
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
    styleSignature = const StyleSignature();
    atelier = const AtelierState();
    intelligence = const IntelligenceState();
    lifestyle = const LifestyleState();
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
      final atelierData = prefs.getString(key('atelier'));
      if (atelierData != null)
        atelier = AtelierState.fromJson(jsonDecode(atelierData));
      final pendingDesign = prefs.getString(key('atelierDraftLocal'));
      if (pendingDesign != null)
        atelier = atelier.copy(
          draft: GarmentDesign.fromJson(jsonDecode(pendingDesign)),
        );
      final intelligenceData = prefs.getString(key('intelligence'));
      if (intelligenceData != null)
        intelligence = IntelligenceState.fromJson(jsonDecode(intelligenceData));
      final lifestyleData = prefs.getString(key('lifestyle'));
      if (lifestyleData != null)
        lifestyle = LifestyleState.fromJson(jsonDecode(lifestyleData));
      final creativeData = prefs.getString(key('creative'));
      if (creativeData != null)
        creative = CreativeWorkspace.fromJson(jsonDecode(creativeData));
      final choices = prefs.getString(key('styleFinder'));
      if (choices != null)
        styleChoices = StyleChoices.fromJson(jsonDecode(choices));
      dailyMood = prefs.getString(key('dailyMood')) ?? 'Golden Hour';
      weatherLabel = prefs.getString(key('weatherLabel')) ?? 'Golden Breeze';
      avatarId = prefs.getString(key('avatarId')) ?? 'mark';
      final signatureData = prefs.getString(key('styleSignature'));
      try {
        if (signatureData != null) styleSignature = StyleSignature.fromJson(jsonDecode(signatureData));
      } catch (_) {
        error = 'Saved Style Signature could not be read. Its local data has not been replaced.';
      }
      streakDays = prefs.getInt(key('streakDays')) ?? 1;
      final savedNotes = prefs.getString(key('notifications'));
      notifications = savedNotes != null
          ? (jsonDecode(savedNotes) as List)
                .map(
                  (j) =>
                      CozyNotification.fromJson(Map<String, dynamic>.from(j)),
                )
                .toList()
          : [
              ...defaultCozyNotifications.where(
                (n) => guest || n.id != 'guest-note',
              ),
            ];
      final savedFeed = prefs.getString(key('activityFeed'));
      activityFeed = savedFeed != null
          ? (jsonDecode(savedFeed) as List)
                .map((j) => CozyActivity.fromJson(Map<String, dynamic>.from(j)))
                .toList()
          : [];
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
    try {
      final atelierRows = await api.get('/atelier');
      atelier = AtelierState.fromJson(
        Map<String, dynamic>.from(atelierRows['document']),
      );
      final pending = prefs.getString(key('atelierDraftLocal'));
      if (pending != null)
        atelier = atelier.copy(
          draft: GarmentDesign.fromJson(jsonDecode(pending)),
        );
    } catch (e) {
      error = 'Everyday workspace could not sync. ${FitoraApi.error(e)}';
    }
    final intelligenceRows = await api.get('/intelligence');
    intelligence = IntelligenceState.fromJson(
      Map<String, dynamic>.from(intelligenceRows['document']),
    );
    final lifestyleRows = await api.get('/lifestyle');
    lifestyle = LifestyleState.fromJson(
      Map<String, dynamic>.from(lifestyleRows['document']),
    );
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
    await recordActivity(
      editing ? 'Updated garment' : 'Added to wardrobe',
      '${result.name} · ${result.color} ${result.category}',
      'wardrobe',
    );
    notifyListeners();
  }

  Future<void> deleteGarment(Garment item) async {
    if (!guest) await api.delete('/wardrobe/${item.id}');
    wardrobe.removeWhere((g) => g.id == item.id);
    atelier = atelier.withoutItem(item.id);
    await prefs.setString(key('atelier'), jsonEncode(atelier.toJson()));
    lifestyle = lifestyle.withoutItem(item.id);
    await prefs.setString(key('lifestyle'), jsonEncode(lifestyle.toJson()));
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
    await recordActivity(
      'Saved outfit look',
      '$name (${ids.length} pieces)',
      'studio',
    );
    await pushNotification(
      'Outfit saved to your atelier',
      '$name is ready to revisit or remix anytime.',
      category: 'Studio',
    );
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

  List<Garment> get readyWardrobe =>
      wardrobe.where((g) => !g.archived && atelier.available(g.id)).toList();

  Future<List<Map<String, dynamic>>> generate(String occasion) async {
    if (!guest)
      return List<Map<String, dynamic>>.from(
        (await api.post('/outfits/generate', {
          'occasion': occasion,
        }))['outfits'],
      );
    final items = readyWardrobe;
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

  Future<void> setAmbientMotion(bool value) async {
    ambientMotion = value;
    await prefs.setBool('ambientMotion', value);
    notifyListeners();
  }

  Future<void> setOfflineMode(bool value) async {
    offlineMode = value;
    await prefs.setBool('offlineMode', value);
    notifyListeners();
  }

  Future<void> toggleDayNight(Brightness currentBrightness) async {
    if (currentBrightness == Brightness.dark) {
      await applyTheme('Golden Hour');
    } else {
      await applyTheme('Cozy Night');
    }
  }

  Future<void> setDailyMood(String mood) async {
    dailyMood = mood;
    await prefs.setString(key('dailyMood'), mood);
    await _bumpStreak();
    await recordActivity('Set daily mood', mood, 'mood');
    notifyListeners();
  }

  Future<void> setWeatherLabel(String label) async {
    weatherLabel = label;
    await prefs.setString(key('weatherLabel'), label);
    await recordActivity('Updated layering cue', label, 'weather');
    notifyListeners();
  }

  Future<void> setAvatar(String id) async {
    final scope = workspace;
    if (styleSignature.useAsEmblem) await saveStyleSignature(styleSignature.copy(useAsEmblem: false));
    await prefs.setString('workspace.$scope.avatarId', id);
    if (scope != workspace) throw StateError('Workspace changed. Reopen Profile.');
    avatarId = id;
    await recordActivity('Updated atelier emblem', id, 'profile');
    notifyListeners();
  }

  Future<void> saveStyleSignature(StyleSignature value, {String? expectedSnapshot}) {
    final scope = workspace;
    StyleSignature.fromJson(value.toJson());
    return localWrites.run(() async {
      if (scope != workspace) throw StateError('Workspace changed. Reopen Style Signature.');
      if (expectedSnapshot != null) {
        final raw = prefs.getString('workspace.$scope.styleSignature');
        final current = raw == null ? const StyleSignature() : StyleSignature.fromJson(jsonDecode(raw));
        if (jsonEncode(current.toJson()) != expectedSnapshot) {
          throw StateError('Signature changed. Reopen its editor before applying.');
        }
      }
      if (!await prefs.setString('workspace.$scope.styleSignature', jsonEncode(value.toJson()))) {
        throw StateError('Signature could not be saved. Check device storage.');
      }
      if (scope != workspace) throw StateError('Workspace changed. Reopen Style Signature.');
      styleSignature = value;
      notifyListeners();
    });
  }

  void refreshStyleSignature() {
    final raw = prefs.getString(key('styleSignature'));
    styleSignature = raw == null ? const StyleSignature() : StyleSignature.fromJson(jsonDecode(raw));
    notifyListeners();
  }

  Future<void> _bumpStreak() async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final last = prefs.getString(key('lastActiveDay'));
    if (last != today) {
      if (last != null) {
        final prev = DateTime.tryParse(last);
        final diff = prev == null
            ? 2
            : DateTime.parse(today).difference(prev).inDays;
        streakDays = diff == 1 ? streakDays + 1 : 1;
      } else {
        streakDays = 1;
      }
      await prefs.setInt(key('streakDays'), streakDays);
      await prefs.setString(key('lastActiveDay'), today);
    }
  }

  Future<void> recordActivity(String title, String detail, String kind) async {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    activityFeed = [
      CozyActivity(
        id: '${now.microsecondsSinceEpoch}',
        title: title,
        detail: detail,
        kind: kind,
        timeLabel: '$hh:$mm',
      ),
      ...activityFeed,
    ].take(25).toList();
    await prefs.setString(
      key('activityFeed'),
      jsonEncode(activityFeed.map((a) => a.toJson()).toList()),
    );
  }

  Future<void> pushNotification(
    String title,
    String body, {
    String category = 'Atelier',
  }) async {
    notifications = [
      CozyNotification(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        title: title,
        body: body,
        category: category,
        timeLabel: 'Just now',
      ),
      ...notifications,
    ].take(20).toList();
    await prefs.setString(
      key('notifications'),
      jsonEncode(notifications.map((n) => n.toJson()).toList()),
    );
  }

  Future<void> dismissNotification(String id) async {
    notifications = notifications.where((n) => n.id != id).toList();
    await prefs.setString(
      key('notifications'),
      jsonEncode(notifications.map((n) => n.toJson()).toList()),
    );
    notifyListeners();
  }

  Future<void> markAllNotificationsRead() async {
    notifications = [for (final n in notifications) n.copyWith(read: true)];
    await prefs.setString(
      key('notifications'),
      jsonEncode(notifications.map((n) => n.toJson()).toList()),
    );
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

  bool get hasPendingDesignDraft =>
      prefs.getString(key('atelierDraftLocal')) != null;
  Future<void> cacheDesignDraft(GarmentDesign design) async {
    final scope = workspace;
    await prefs.setString(
      'workspace.$scope.atelierDraftLocal',
      jsonEncode(design.toJson()),
    );
    if (scope != workspace)
      throw StateError('Workspace changed. Reopen the editor.');
    atelier = atelier.copy(draft: design);
    notifyListeners();
  }

  bool _savingAtelier = false;
  Future<void> saveAtelier(AtelierState document) async {
    if (_savingAtelier)
      throw StateError('An atelier change is still saving. Please retry.');
    if (document.designs.length > 20 ||
        document.capsules.length > 20 ||
        document.laundry.length > 300 ||
        document.wishlist.length > 100 ||
        document.journal.length > 200 ||
        utf8.encode(jsonEncode(document.toJson())).length > 1500000)
      throw StateError(
        'Workspace limit reached. Export and remove older entries.',
      );
    final allowed = <String>{
      ...wardrobe.map((g) => g.id),
      for (final c in atelier.capsules) ...c.itemIds,
      for (final e in atelier.journal) ...e.itemIds,
      ...atelier.laundry.map((l) => l.itemId),
    };
    final referenced = <String>{
      for (final c in document.capsules) ...c.itemIds,
      for (final e in document.journal) ...e.itemIds,
      ...document.laundry.map((l) => l.itemId),
    };
    if (!allowed.containsAll(referenced))
      throw StateError(
        'Some wardrobe references are no longer available. Reopen this form.',
      );
    if (document.versions.entries.any(
      (e) =>
          !document.designs.any((d) => d.id == e.key) ||
          e.value.length > 10 ||
          e.value.any((v) => v.design.id != e.key),
    ))
      throw StateError('Invalid design version history.');
    final scope = workspace;
    _savingAtelier = true;
    try {
      if (!guest) await api.put('/atelier', {'document': document.toJson()});
      if (scope != workspace)
        throw StateError('Workspace changed. Reopen the atelier.');
      await prefs.setString(
        'workspace.$scope.atelier',
        jsonEncode(document.toJson()),
      );
      atelier = document;
      final pending = prefs.getString('workspace.$scope.atelierDraftLocal');
      if (pending != null &&
          jsonEncode(document.draft?.toJson()) ==
              jsonEncode(jsonDecode(pending)))
        await prefs.remove('workspace.$scope.atelierDraftLocal');
      notifyListeners();
    } finally {
      _savingAtelier = false;
    }
  }

  FashionDna get fashionDna => FashionDna.calculate(
    settings: intelligence,
    aesthetics: aesthetics,
    colors: colors,
    finder: styleChoices,
    wardrobe: wardrobe,
    saved: saved,
    lifestyle: lifestyle,
  );
  bool _savingIntelligence = false;
  Future<void> saveIntelligence(IntelligenceState document) async {
    if (_savingIntelligence)
      throw StateError(
        'An intelligence change is still saving. Try again shortly.',
      );
    if (document.conversations.length > 10 ||
        document.moments.length > 12 ||
        document.conversations.any((c) => c.messages.length > 40) ||
        utf8.encode(jsonEncode(document.toJson())).length > 900000)
      throw StateError(
        'Export and remove older conversations or moments before adding more.',
      );
    final scope = workspace;
    _savingIntelligence = true;
    try {
      if (!guest)
        await api.put('/intelligence', {'document': document.toJson()});
      if (scope != workspace)
        throw StateError('Workspace changed. Reopen this feature.');
      await prefs.setString(
        'workspace.$scope.intelligence',
        jsonEncode(document.toJson()),
      );
      intelligence = document;
      notifyListeners();
    } finally {
      _savingIntelligence = false;
    }
  }

  bool _savingLifestyle = false;
  Future<void> saveLifestyle(LifestyleState document) async {
    if (_savingLifestyle)
      throw StateError(
        'A planner change is still saving. Try again in a moment.',
      );
    if (document.plans.length > 100 ||
        document.wears.length > 500 ||
        document.purchases.length > 300)
      throw StateError(
        'This workspace has reached its planner or log limit. Export and remove old records to make room.',
      );
    final scope = workspace;
    _savingLifestyle = true;
    try {
      if (!guest) await api.put('/lifestyle', {'document': document.toJson()});
      if (scope != workspace)
        throw StateError('The workspace changed. Reopen your planner.');
      await prefs.setString(
        'workspace.$scope.lifestyle',
        jsonEncode(document.toJson()),
      );
      lifestyle = document;
      notifyListeners();
    } finally {
      _savingLifestyle = false;
    }
  }

  Future<void> packForPlans(
    Set<String> planIds,
    String itemId,
    bool packed,
  ) async => saveLifestyle(
    lifestyle.copy(
      plans: [
        for (final p in lifestyle.plans)
          if (planIds.contains(p.id) && p.itemIds.contains(itemId))
            p.copy(
              packedIds: packed
                  ? {...p.packedIds, itemId}.toList()
                  : p.packedIds.where((id) => id != itemId).toList(),
            )
          else
            p,
      ],
    ),
  );
  Future<void> logPlan(OutfitPlan plan) async {
    if (plan.worn) return;
    if (plan.date.compareTo(calendarDate(DateTime.now())) > 0)
      throw StateError('Future plans cannot be marked worn yet.');
    if (plan.itemIds.isEmpty ||
        plan.itemIds.any((id) => !wardrobe.any((g) => g.id == id)))
      throw StateError(
        'This plan has unavailable pieces. Edit it before logging wear.',
      );
    final signature = (List<String>.of(plan.itemIds)..sort()).join('|');
    if (lifestyle.wears.any(
      (w) =>
          w.date == plan.date &&
          (List<String>.of(w.itemIds)..sort()).join('|') == signature,
    ))
      throw StateError('This outfit is already logged on that date.');
    final entry = WearEntry(
      'wear-${DateTime.now().microsecondsSinceEpoch}',
      plan.date,
      List.of(plan.itemIds),
      planId: plan.id,
    );
    await saveLifestyle(
      lifestyle.copy(
        plans: [
          for (final p in lifestyle.plans)
            p.id == plan.id ? p.copy(worn: true) : p,
        ],
        wears: [...lifestyle.wears, entry],
      ),
    );
  }

  Future<void> removeWear(WearEntry wear) async => saveLifestyle(
    lifestyle.copy(
      wears: lifestyle.wears.where((w) => w.id != wear.id).toList(),
      plans: [
        for (final p in lifestyle.plans)
          p.id == wear.planId ? p.copy(worn: false) : p,
      ],
    ),
  );
  Future<void> removePlan(OutfitPlan plan) async => saveLifestyle(
    lifestyle.copy(
      plans: lifestyle.plans.where((p) => p.id != plan.id).toList(),
      wears: [
        for (final w in lifestyle.wears)
          w.planId == plan.id ? WearEntry(w.id, w.date, w.itemIds) : w,
      ],
    ),
  );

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
