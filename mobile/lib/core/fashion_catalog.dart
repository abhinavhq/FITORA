import 'catalog_data.g.dart';

String normalizeCategory(String value) => value
    .toLowerCase()
    .trim()
    .replaceAll('-', ' ')
    .replaceAll(RegExp(r'\s+'), ' ');

class FashionCatalog {
  static final groups = List<Map<String, dynamic>>.from(
    fashionCatalogData['groups'] as List,
  );
  static final looks = List<Map<String, dynamic>>.from(
    fashionCatalogData['looks'] as List,
  );
  static final aesthetics = List<Map<String, dynamic>>.from(
    fashionCatalogData['aesthetics'] as List,
  );
  static final colors = List<String>.from(fashionCatalogData['colors'] as List);
  static final fits = List<String>.from(fashionCatalogData['fits'] as List);
  static final occasions = List<String>.from(
    fashionCatalogData['occasions'] as List,
  );
  static final categories = groups
      .expand((g) => List<String>.from(g['items']))
      .toList();
  static final Map<String, String> _canonical = {
    for (final name in categories) normalizeCategory(name): name,
    for (final name in categories) normalizeCategory('${name}s'): name,
    for (final entry in (fashionCatalogData['aliases'] as Map).entries)
      normalizeCategory(entry.key): entry.value,
  };
  static String canonical(String category) =>
      _canonical[normalizeCategory(category)] ?? category.toLowerCase().trim();
  static String group(String category) {
    final id = canonical(category);
    for (final g in groups) {
      if ((g['items'] as List).contains(id)) return g['name'];
    }
    return 'Other';
  }

  static String role(String category) {
    final id = canonical(category);
    final override = (fashionCatalogData['role_overrides'] as Map)[id];
    if (override != null) return override;
    for (final g in groups) {
      if ((g['items'] as List).contains(id)) return g['role'];
    }
    return 'other';
  }
}

class StyleChoices {
  final Map<String, String> votes;
  final List<String> colors, fits, occasions, savedLooks;
  final bool enabled;
  const StyleChoices({
    this.votes = const {},
    this.colors = const [],
    this.fits = const [],
    this.occasions = const [],
    this.savedLooks = const [],
    this.enabled = true,
  });
  factory StyleChoices.fromJson(Map<String, dynamic> j) => StyleChoices(
    votes: Map<String, String>.from(j['votes'] ?? {}),
    colors: List<String>.from(j['colors'] ?? []),
    fits: List<String>.from(j['fits'] ?? []),
    occasions: List<String>.from(j['occasions'] ?? []),
    savedLooks: List<String>.from(j['saved_looks'] ?? []),
    enabled: j['enabled'] ?? true,
  );
  Map<String, dynamic> toJson() => {
    'votes': votes,
    'colors': colors,
    'fits': fits,
    'occasions': occasions,
    'saved_looks': savedLooks,
    'enabled': enabled,
  };
  List<StyleScore> get scores {
    if (!enabled) return [];
    final raw = <String, int>{};
    for (final look in FashionCatalog.looks) {
      final vote = votes[look['id']];
      if (vote != 'like' && vote != 'pass') continue;
      final liked = vote == 'like';
      raw.update(
        look['aesthetic'],
        (v) => v + (liked ? 2 : -1),
        ifAbsent: () => liked ? 2 : -1,
      );
      for (final tag in List<String>.from(look['tags'])) {
        raw.update(
          tag,
          (v) => v + (liked ? 1 : -1),
          ifAbsent: () => liked ? 1 : -1,
        );
      }
    }
    final entries = raw.entries.where((e) => e.value > 0).toList()
      ..sort(
        (a, b) => a.value == b.value
            ? a.key.compareTo(b.key)
            : b.value.compareTo(a.value),
      );
    final total = entries.fold<int>(0, (sum, e) => sum + e.value);
    return entries.map((e) => StyleScore(e.key, e.value, total)).toList();
  }
}

class StyleScore {
  final String name;
  final int points, total;
  const StyleScore(this.name, this.points, this.total);
  double get share => total == 0 ? 0 : points / total;
  String get percentage => '${(share * 100).toStringAsFixed(1)}%';
}
