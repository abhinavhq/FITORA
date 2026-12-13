import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'local_write_queue.dart';
import 'models.dart';

const closetFurniture = ['rail', 'shelf', 'cabinet'];
const closetPalettes = ['Linen', 'Sage', 'Midnight'];

class ClosetSection {
  final String id, name, furniture;
  final List<String> itemIds;
  const ClosetSection(
    this.id,
    this.name,
    this.furniture, [
    this.itemIds = const [],
  ]);
  ClosetSection copy({
    String? name,
    String? furniture,
    List<String>? itemIds,
  }) => ClosetSection(
    id,
    name ?? this.name,
    furniture ?? this.furniture,
    List.unmodifiable(itemIds ?? this.itemIds),
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'furniture': furniture,
    'item_ids': itemIds,
  };
}

class ClosetLayout {
  final int revision;
  final String palette;
  final double light;
  final List<ClosetSection> sections;
  const ClosetLayout({
    this.revision = 0,
    this.palette = 'Linen',
    this.light = .8,
    this.sections = const [
      ClosetSection('daily', 'The everyday rail', 'rail'),
      ClosetSection('folded', 'Folded favorites', 'shelf'),
      ClosetSection('details', 'The finishing touches', 'cabinet'),
    ],
  });
  ClosetLayout copy({
    int? revision,
    String? palette,
    double? light,
    List<ClosetSection>? sections,
  }) => ClosetLayout(
    revision: revision ?? this.revision,
    palette: palette ?? this.palette,
    light: light ?? this.light,
    sections: List.unmodifiable(sections ?? this.sections),
  );
  Map<String, dynamic> toJson() => {
    'version': 1,
    'revision': revision,
    'palette': palette,
    'light': light,
    'sections': sections.map((s) => s.toJson()).toList(),
  };
  factory ClosetLayout.fromJson(Map<String, dynamic> j) {
    if (j['version'] != 1 ||
        j['revision'] is! int ||
        j['revision'] < 0 ||
        !closetPalettes.contains(j['palette']) ||
        j['light'] is! num ||
        !(j['light'] as num).isFinite ||
        j['light'] < .2 ||
        j['light'] > 1 ||
        j['sections'] is! List ||
        (j['sections'] as List).isEmpty ||
        (j['sections'] as List).length > 12) {
      throw const FormatException('Invalid closet layout');
    }
    final ids = <String>{}, placed = <String>{};
    final sections = <ClosetSection>[];
    for (final section in j['sections']) {
      if (section is! Map ||
          section['id'] is! String ||
          !RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(section['id']) ||
          !ids.add(section['id']) ||
          section['name'] is! String ||
          section['name'].trim().isEmpty ||
          section['name'].length > 60 ||
          !closetFurniture.contains(section['furniture']) ||
          section['item_ids'] is! List ||
          section['item_ids'].length > 300) {
        throw const FormatException('Invalid closet section');
      }
      final items = <String>[];
      for (final id in section['item_ids']) {
        if (id is! String || id.isEmpty || id.length > 80 || !placed.add(id))
          throw const FormatException('Invalid or duplicate garment reference');
        items.add(id);
      }
      sections.add(
        ClosetSection(
          section['id'],
          section['name'],
          section['furniture'],
          List.unmodifiable(items),
        ),
      );
    }
    if (placed.length > 300)
      throw const FormatException('Placement limit reached');
    return ClosetLayout(
      revision: j['revision'],
      palette: j['palette'],
      light: (j['light'] as num).toDouble(),
      sections: List.unmodifiable(sections),
    );
  }
  ClosetLayout move(String itemId, String? sectionId, {int? index}) {
    if (sectionId != null && !sections.any((s) => s.id == sectionId))
      throw StateError('Section no longer exists');
    return copy(
      sections: [
        for (final section in sections)
          () {
            final items = section.itemIds.where((id) => id != itemId).toList();
            if (section.id == sectionId)
              items.insert(
                (index ?? items.length).clamp(0, items.length),
                itemId,
              );
            return section.copy(itemIds: items);
          }(),
      ],
    );
  }

  List<Garment> unplaced(List<Garment> wardrobe) {
    final placed = sections.expand((s) => s.itemIds).toSet();
    return wardrobe
        .where((g) => !g.archived && !placed.contains(g.id))
        .toList();
  }

  List<Garment> contents(ClosetSection section, List<Garment> wardrobe) {
    final current = {
      for (final g in wardrobe.where((g) => !g.archived)) g.id: g,
    };
    return [
      for (final id in section.itemIds)
        if (current.containsKey(id)) current[id]!,
    ];
  }
}

class ClosetStore {
  final SharedPreferences prefs;
  final String scope;
  final String Function() currentScope;
  ClosetStore(this.prefs, this.scope, this.currentScope);
  String get key => 'workspace.$scope.closet.v1';
  void checkScope() {
    if (scope != currentScope())
      throw StateError('Workspace changed. Reopen your closet.');
  }

  ClosetLayout load() {
    checkScope();
    final value = prefs.getString(key);
    return value == null
        ? const ClosetLayout()
        : ClosetLayout.fromJson(Map<String, dynamic>.from(jsonDecode(value)));
  }

  Future<ClosetLayout> save(ClosetLayout next) => localWrites.run(() async {
    checkScope();
    ClosetLayout.fromJson(next.toJson());
    if (load().revision != next.revision)
      throw StateError(
        'Another editor changed this layout. Reload before trying again.',
      );
    final saved = next.copy(revision: next.revision + 1);
    if (!await prefs.setString(key, jsonEncode(saved.toJson())))
      throw StateError('Layout could not be saved. Check device storage.');
    return saved;
  });
}
