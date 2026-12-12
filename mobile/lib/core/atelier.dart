import 'models.dart';
import 'fashion_catalog.dart';
import 'lifestyle.dart';

class GarmentDesign {
  final String id, name, collection, template, pattern, lettering;
  final int color, accent;
  final double length, width, sleeves, graphicX, graphicY, graphicSize;
  const GarmentDesign({
    required this.id,
    this.name = 'Untitled design',
    this.collection = 'My collection',
    this.template = 'tee',
    this.pattern = 'solid',
    this.lettering = '',
    this.color = 0xFF98AC91,
    this.accent = 0xFF303039,
    this.length = .65,
    this.width = .55,
    this.sleeves = .45,
    this.graphicX = .5,
    this.graphicY = .42,
    this.graphicSize = .12,
  });
  factory GarmentDesign.fromJson(Map<String, dynamic> j) => GarmentDesign(
    id: j['id'],
    name: j['name'],
    collection: j['collection'],
    template: j['template'],
    pattern: j['pattern'],
    lettering: j['lettering'],
    color: j['color'],
    accent: j['accent'],
    length: (j['length'] as num).toDouble(),
    width: (j['width'] as num).toDouble(),
    sleeves: (j['sleeves'] as num).toDouble(),
    graphicX: (j['graphic_x'] as num).toDouble(),
    graphicY: (j['graphic_y'] as num).toDouble(),
    graphicSize: (j['graphic_size'] as num).toDouble(),
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'collection': collection,
    'template': template,
    'pattern': pattern,
    'lettering': lettering,
    'color': color,
    'accent': accent,
    'length': length,
    'width': width,
    'sleeves': sleeves,
    'graphic_x': graphicX,
    'graphic_y': graphicY,
    'graphic_size': graphicSize,
  };
  GarmentDesign copy({
    String? id,
    String? name,
    String? collection,
    String? template,
    String? pattern,
    String? lettering,
    int? color,
    int? accent,
    double? length,
    double? width,
    double? sleeves,
    double? graphicX,
    double? graphicY,
    double? graphicSize,
  }) => GarmentDesign(
    id: id ?? this.id,
    name: name ?? this.name,
    collection: collection ?? this.collection,
    template: template ?? this.template,
    pattern: pattern ?? this.pattern,
    lettering: lettering ?? this.lettering,
    color: color ?? this.color,
    accent: accent ?? this.accent,
    length: length ?? this.length,
    width: width ?? this.width,
    sleeves: sleeves ?? this.sleeves,
    graphicX: graphicX ?? this.graphicX,
    graphicY: graphicY ?? this.graphicY,
    graphicSize: graphicSize ?? this.graphicSize,
  );
}

class DesignVersion {
  final String savedAt;
  final GarmentDesign design;
  const DesignVersion(this.savedAt, this.design);
  factory DesignVersion.fromJson(Map<String, dynamic> j) => DesignVersion(
    j['saved_at'],
    GarmentDesign.fromJson(Map<String, dynamic>.from(j['design'])),
  );
  Map<String, dynamic> toJson() => {
    'saved_at': savedAt,
    'design': design.toJson(),
  };
}

class Capsule {
  final String id, name;
  final List<String> itemIds;
  const Capsule(this.id, this.name, this.itemIds);
  factory Capsule.fromJson(Map<String, dynamic> j) =>
      Capsule(j['id'], j['name'], List<String>.from(j['item_ids']));
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'item_ids': itemIds,
  };
}

class LaundryRecord {
  final String itemId, status, label, note;
  const LaundryRecord(
    this.itemId, {
    this.status = 'ready',
    this.label = '',
    this.note = '',
  });
  factory LaundryRecord.fromJson(Map<String, dynamic> j) => LaundryRecord(
    j['item_id'],
    status: j['status'],
    label: j['label'],
    note: j['note'],
  );
  Map<String, dynamic> toJson() => {
    'item_id': itemId,
    'status': status,
    'label': label,
    'note': note,
  };
}

class WishlistEntry {
  final String id, name, category, currency, note, priority;
  final int? amountMinor;
  const WishlistEntry(
    this.id,
    this.name, {
    this.category = '',
    this.currency = 'INR',
    this.amountMinor,
    this.note = '',
    this.priority = 'considering',
  });
  factory WishlistEntry.fromJson(Map<String, dynamic> j) => WishlistEntry(
    j['id'],
    j['name'],
    category: j['category'],
    currency: j['currency'],
    amountMinor: j['amount_minor'],
    note: j['note'],
    priority: j['priority'],
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'currency': currency,
    'amount_minor': amountMinor,
    'note': note,
    'priority': priority,
  };
}

class JournalEntry {
  final String id, date, title, note;
  final List<String> itemIds;
  const JournalEntry(this.id, this.date, this.title, this.note, this.itemIds);
  factory JournalEntry.fromJson(Map<String, dynamic> j) => JournalEntry(
    j['id'],
    j['date'],
    j['title'],
    j['note'],
    List<String>.from(j['item_ids']),
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date,
    'title': title,
    'note': note,
    'item_ids': itemIds,
  };
}

class AtelierState {
  final GarmentDesign? draft;
  final List<GarmentDesign> designs;
  final Map<String, List<DesignVersion>> versions;
  final List<Capsule> capsules;
  final List<LaundryRecord> laundry;
  final List<WishlistEntry> wishlist;
  final List<JournalEntry> journal;
  const AtelierState({
    this.draft,
    this.designs = const [],
    this.versions = const {},
    this.capsules = const [],
    this.laundry = const [],
    this.wishlist = const [],
    this.journal = const [],
  });
  factory AtelierState.fromJson(Map<String, dynamic> j) => AtelierState(
    draft: j['draft'] == null
        ? null
        : GarmentDesign.fromJson(Map<String, dynamic>.from(j['draft'])),
    designs: [
      for (final d in j['designs'] ?? [])
        GarmentDesign.fromJson(Map<String, dynamic>.from(d)),
    ],
    versions: {
      for (final e in (j['versions'] as Map? ?? {}).entries)
        e.key: [
          for (final v in e.value)
            DesignVersion.fromJson(Map<String, dynamic>.from(v)),
        ],
    },
    capsules: [
      for (final c in j['capsules'] ?? [])
        Capsule.fromJson(Map<String, dynamic>.from(c)),
    ],
    laundry: [
      for (final l in j['laundry'] ?? [])
        LaundryRecord.fromJson(Map<String, dynamic>.from(l)),
    ],
    wishlist: [
      for (final w in j['wishlist'] ?? [])
        WishlistEntry.fromJson(Map<String, dynamic>.from(w)),
    ],
    journal: [
      for (final e in j['journal'] ?? [])
        JournalEntry.fromJson(Map<String, dynamic>.from(e)),
    ],
  );
  Map<String, dynamic> toJson() => {
    'draft': draft?.toJson(),
    'designs': designs.map((d) => d.toJson()).toList(),
    'versions': {
      for (final e in versions.entries)
        e.key: e.value.map((v) => v.toJson()).toList(),
    },
    'capsules': capsules.map((c) => c.toJson()).toList(),
    'laundry': laundry.map((l) => l.toJson()).toList(),
    'wishlist': wishlist.map((w) => w.toJson()).toList(),
    'journal': journal.map((e) => e.toJson()).toList(),
  };
  AtelierState copy({
    GarmentDesign? draft,
    List<GarmentDesign>? designs,
    Map<String, List<DesignVersion>>? versions,
    List<Capsule>? capsules,
    List<LaundryRecord>? laundry,
    List<WishlistEntry>? wishlist,
    List<JournalEntry>? journal,
  }) => AtelierState(
    draft: draft ?? this.draft,
    designs: designs ?? this.designs,
    versions: versions ?? this.versions,
    capsules: capsules ?? this.capsules,
    laundry: laundry ?? this.laundry,
    wishlist: wishlist ?? this.wishlist,
    journal: journal ?? this.journal,
  );
  bool available(String id) =>
      !laundry.any((l) => l.itemId == id && l.status != 'ready');
  AtelierState withoutItem(String id) => copy(
    capsules: [
      for (final c in capsules)
        Capsule(c.id, c.name, c.itemIds.where((i) => i != id).toList()),
    ],
    laundry: laundry.where((l) => l.itemId != id).toList(),
    journal: [
      for (final e in journal)
        JournalEntry(
          e.id,
          e.date,
          e.title,
          e.note,
          e.itemIds.where((i) => i != id).toList(),
        ),
    ],
  );
}

List<List<String>> capsuleOutfits(
  List<Garment> wardrobe,
  Set<String> selected,
  AtelierState state,
) {
  final active = wardrobe
      .where(
        (g) => selected.contains(g.id) && !g.archived && state.available(g.id),
      )
      .toList();
  List<Garment> role(String r) =>
      active.where((g) => FashionCatalog.role(g.category) == r).toList();
  final result = <List<String>>[];
  for (final shoe in role('footwear')) {
    for (final top in role('top')) {
      for (final bottom in role('bottom')) {
        result.add([top.id, bottom.id, shoe.id]);
        if (result.length == 50) return result;
      }
    }
    for (final one in role('one_piece')) {
      result.add([one.id, shoe.id]);
      if (result.length == 50) return result;
    }
  }
  return result;
}

Map<String, int> wearRecap(LifestyleState lifestyle, String period) {
  final dates = <String, Set<String>>{};
  for (final w in lifestyle.wears.where((w) => w.date.startsWith(period))) {
    for (final id in w.itemIds) {
      dates.putIfAbsent(id, () => {}).add(w.date);
    }
  }
  final entries =
      dates.entries.map((e) => MapEntry(e.key, e.value.length)).toList()..sort(
        (a, b) => a.value == b.value
            ? a.key.compareTo(b.key)
            : b.value.compareTo(a.value),
      );
  return Map.fromEntries(entries);
}
