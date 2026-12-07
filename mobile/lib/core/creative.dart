import 'dart:math';
import 'fashion_catalog.dart';
import 'models.dart';

class Moodboard {
  final String id, name, note;
  final List<String> itemIds, editorialIds, colors;
  const Moodboard({
    required this.id,
    required this.name,
    this.note = '',
    this.itemIds = const [],
    this.editorialIds = const [],
    this.colors = const [],
  });
  factory Moodboard.fromJson(Map<String, dynamic> j) => Moodboard(
    id: j['id'],
    name: j['name'],
    note: j['note'] ?? '',
    itemIds: List<String>.from(j['item_ids'] ?? []),
    editorialIds: List<String>.from(j['editorial_ids'] ?? []),
    colors: List<String>.from(j['colors'] ?? []),
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'note': note,
    'item_ids': itemIds,
    'editorial_ids': editorialIds,
    'colors': colors,
  };
}

class StyleFusion {
  final String id, name;
  final List<String> styles;
  const StyleFusion(this.id, this.name, this.styles);
  factory StyleFusion.fromJson(Map<String, dynamic> j) =>
      StyleFusion(j['id'], j['name'], List<String>.from(j['styles']));
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'styles': styles};
}

class CreativeWorkspace {
  final List<Moodboard> boards;
  final List<StyleFusion> fusions;
  final List<String> recentSearches;
  const CreativeWorkspace({
    this.boards = const [],
    this.fusions = const [],
    this.recentSearches = const [],
  });
  factory CreativeWorkspace.fromJson(Map<String, dynamic> j) =>
      CreativeWorkspace(
        boards: (j['boards'] as List? ?? [])
            .map((b) => Moodboard.fromJson(Map<String, dynamic>.from(b)))
            .toList(),
        fusions: (j['fusions'] as List? ?? [])
            .map((b) => StyleFusion.fromJson(Map<String, dynamic>.from(b)))
            .toList(),
        recentSearches: List<String>.from(j['recent_searches'] ?? []),
      );
  Map<String, dynamic> toJson() => {
    'boards': boards.map((b) => b.toJson()).toList(),
    'fusions': fusions.map((f) => f.toJson()).toList(),
    'recent_searches': recentSearches,
  };
  CreativeWorkspace copy({
    List<Moodboard>? boards,
    List<StyleFusion>? fusions,
    List<String>? recentSearches,
  }) => CreativeWorkspace(
    boards: boards ?? this.boards,
    fusions: fusions ?? this.fusions,
    recentSearches: recentSearches ?? this.recentSearches,
  );
}

class CreativeLook {
  final List<Garment> garments;
  final String explanation;
  const CreativeLook(this.garments, this.explanation);
  List<String> get ids => garments.map((g) => g.id).toList();
}

/// Local metadata-based experimentation. No inference, invented inventory or fit guarantee.
CreativeLook? experiment(
  List<Garment> inventory, {
  Set<String> locked = const {},
  List<String> styles = const [],
  List<String> preferredColors = const [],
  String occasion = 'casual',
  double creativity = .5,
  int seed = 0,
  List<String> previous = const [],
}) {
  final active = inventory.where((g) => !g.archived).toList();
  if (locked.any((id) => !active.any((g) => g.id == id)))
    throw StateError(
      'A locked garment is unavailable. Unlock it and try again.',
    );
  final essentials = FashionCatalog.aesthetics
      .where((a) => styles.contains(a['name']))
      .expand((a) => List<String>.from(a['essentials']))
      .map(FashionCatalog.canonical)
      .toSet();
  final target = ['work', 'interview', 'formal'].contains(occasion) ? 4 : 2;
  final weights = {
    for (final g in active)
      g.id:
          -2.0 * (g.formality - target).abs() +
          (preferredColors.contains(g.color) ? 3 : 0) +
          (essentials.contains(FashionCatalog.canonical(g.category)) ? 4 : 0),
  };
  double score(List<Garment> gs) =>
      gs.fold<double>(0, (value, g) => value + weights[g.id]!);
  final byRole = <String, List<Garment>>{};
  for (final g in active) {
    byRole.putIfAbsent(FashionCatalog.role(g.category), () => []).add(g);
  }
  final locks = active.where((g) => locked.contains(g.id)).toList();
  final lockedRoles = locks
      .map((g) => FashionCatalog.role(g.category))
      .toList();
  if (lockedRoles.toSet().length != lockedRoles.length ||
      (lockedRoles.contains('one_piece') &&
          (lockedRoles.contains('top') || lockedRoles.contains('bottom'))))
    throw StateError(
      'Lock one garment per role. A one-piece replaces the top and bottom.',
    );
  if (lockedRoles.any((r) => r == 'other'))
    throw StateError(
      'This category has no outfit role yet. Use it freely in Studio.',
    );
  List<Garment> pool(String r) {
    final items = (byRole[r] ?? [])
        .where((g) => !lockedRoles.contains(r) || locked.contains(g.id))
        .toList();
    items.sort((a, b) {
      final delta = weights[b.id]!.compareTo(weights[a.id]!);
      return delta != 0 ? delta : a.id.compareTo(b.id);
    });
    return items.take(16).toList();
  }

  final candidates = <List<Garment>>[];
  final extras = locks
      .where(
        (g) => [
          'outerwear',
          'accessory',
        ].contains(FashionCatalog.role(g.category)),
      )
      .toList();
  if (!lockedRoles.contains('one_piece')) {
    for (final t in pool('top')) {
      for (final b in pool('bottom')) {
        for (final s in pool('footwear')) {
          candidates.add([t, b, s, ...extras]);
        }
      }
    }
  }
  if (!lockedRoles.contains('top') && !lockedRoles.contains('bottom')) {
    for (final d in pool('one_piece')) {
      for (final s in pool('footwear')) {
        candidates.add([d, s, ...extras]);
      }
    }
  }
  if (candidates.isEmpty) return null;
  String signature(List<Garment> gs) =>
      (gs.map((g) => g.id).toList()..sort()).join('|');
  // Score and canonicalize each candidate once, rather than inside every sort comparison.
  final ranked =
      candidates
          .map(
            (gs) => (garments: gs, weight: score(gs), signature: signature(gs)),
          )
          .toList()
        ..sort((a, b) {
          final delta = b.weight.compareTo(a.weight);
          return delta != 0 ? delta : a.signature.compareTo(b.signature);
        });
  final count = max(
    1,
    (1 + (ranked.length - 1) * creativity.clamp(0, 1)).round(),
  );
  var choices = ranked.take(count).toList();
  final old = (List<String>.of(previous)..sort()).join('|');
  final different = choices.where((g) => g.signature != old).toList();
  if (different.isNotEmpty) choices = different;
  final selected = choices[Random(seed).nextInt(choices.length)].garments;
  final changed = selected.where((g) => !previous.contains(g.id)).length;
  final matches = selected
      .where((g) => essentials.contains(FashionCatalog.canonical(g.category)))
      .length;
  return CreativeLook(
    selected,
    '${selected.length} active wardrobe pieces; ${locked.length} locked. Ranked by recorded formality${preferredColors.isEmpty ? '' : ', selected colors'}${styles.isEmpty ? '' : ', $matches category matches for ${styles.join(' + ')}'}. Creativity widens the candidate pool. Up to 16 highest-ranked pieces per role are considered to keep experiments responsive.${previous.isEmpty ? '' : ' $changed replacements from the previous look.'} Styling guidance uses recorded metadata; fabric, weather and physical fit are not inferred.',
  );
}

class FashionHit {
  final String kind, id, title, subtitle, indexText;
  final Garment? garment;
  final SavedLook? look;
  final Map<String, dynamic>? guide;
  final Moodboard? board;
  const FashionHit(
    this.kind,
    this.id,
    this.title,
    this.subtitle,
    this.indexText, {
    this.garment,
    this.look,
    this.guide,
    this.board,
  });
}

List<FashionHit> searchFashion(
  String query,
  List<Garment> garments,
  List<SavedLook> looks,
  CreativeWorkspace workspace,
) {
  final q = query.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\s-]'), ' ');
  final tokens = q
      .split(RegExp(r'\s+'))
      .where(
        (s) =>
            s.isNotEmpty &&
            !{
              'my',
              'a',
              'an',
              'the',
              'for',
              'with',
              'show',
              'me',
              'find',
              'and',
              'in',
              'of',
              'to',
            }.contains(s),
      )
      .map(
        (s) => s == 'office'
            ? 'work'
            : s == 'trainers'
            ? 'sneakers'
            : s == 'tees'
            ? 't-shirt'
            : s,
      )
      .toList();
  if (tokens.isEmpty) return [];
  final index = <FashionHit>[
    for (final g in garments.where((g) => !g.archived))
      FashionHit(
        'Wardrobe',
        g.id,
        g.name,
        '${g.color} · ${g.category}',
        '${g.name} ${g.color} ${g.category} ${FashionCatalog.canonical(g.category)} ${g.formality >= 4 ? 'work formal interview' : 'casual everyday'}',
        garment: g,
      ),
    for (final l in looks)
      FashionHit(
        'Outfits',
        l.id,
        l.name,
        '${l.itemIds.length} wardrobe pieces',
        '${l.name} ${garments.where((g) => l.itemIds.contains(g.id)).map((g) => '${g.color} ${g.category}').join(' ')}',
        look: l,
      ),
    for (final a in FashionCatalog.aesthetics)
      FashionHit(
        'Styles',
        a['name'],
        a['name'],
        a['description'],
        '${a['name']} ${a['description']} ${(a['essentials'] as List).join(' ')}',
        guide: a,
      ),
    for (final b in workspace.boards)
      FashionHit(
        'Moodboards',
        b.id,
        b.name,
        b.note,
        '${b.name} ${b.note} ${b.colors.join(' ')}',
        board: b,
      ),
    for (final f in workspace.fusions)
      FashionHit(
        'Fusions',
        f.id,
        f.name,
        f.styles.join(' + '),
        '${f.name} ${f.styles.join(' ')}',
      ),
  ];
  return index
      .where(
        (hit) => tokens.every((t) => hit.indexText.toLowerCase().contains(t)),
      )
      .toList();
}
