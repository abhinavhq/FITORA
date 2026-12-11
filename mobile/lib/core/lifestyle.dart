import 'models.dart';

class OutfitPlan {
  final String id, date, title, occasion;
  final List<String> itemIds, packedIds;
  final bool worn;
  const OutfitPlan({
    required this.id,
    required this.date,
    required this.title,
    this.occasion = 'Everyday',
    required this.itemIds,
    this.packedIds = const [],
    this.worn = false,
  });
  factory OutfitPlan.fromJson(Map<String, dynamic> j) => OutfitPlan(
    id: j['id'],
    date: j['date'],
    title: j['title'],
    occasion: j['occasion'] ?? 'Everyday',
    itemIds: List<String>.from(j['item_ids']),
    packedIds: List<String>.from(j['packed_ids'] ?? []),
    worn: j['worn'] ?? false,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date,
    'title': title,
    'occasion': occasion,
    'item_ids': itemIds,
    'packed_ids': packedIds,
    'worn': worn,
  };
  OutfitPlan copy({List<String>? packedIds, bool? worn}) => OutfitPlan(
    id: id,
    date: date,
    title: title,
    occasion: occasion,
    itemIds: itemIds,
    packedIds: packedIds ?? this.packedIds,
    worn: worn ?? this.worn,
  );
}

class WearEntry {
  final String id, date;
  final List<String> itemIds;
  final String? planId;
  const WearEntry(this.id, this.date, this.itemIds, {this.planId});
  factory WearEntry.fromJson(Map<String, dynamic> j) => WearEntry(
    j['id'],
    j['date'],
    List<String>.from(j['item_ids']),
    planId: j['plan_id'],
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date,
    'item_ids': itemIds,
    'plan_id': planId,
  };
}

class PurchaseRecord {
  final String itemId, currency;
  final int amountMinor;
  const PurchaseRecord(this.itemId, this.amountMinor, this.currency);
  factory PurchaseRecord.fromJson(Map<String, dynamic> j) =>
      PurchaseRecord(j['item_id'], j['amount_minor'], j['currency']);
  Map<String, dynamic> toJson() => {
    'item_id': itemId,
    'amount_minor': amountMinor,
    'currency': currency,
  };
}

class LifestyleState {
  final List<OutfitPlan> plans;
  final List<WearEntry> wears;
  final List<PurchaseRecord> purchases;
  const LifestyleState({
    this.plans = const [],
    this.wears = const [],
    this.purchases = const [],
  });
  factory LifestyleState.fromJson(Map<String, dynamic> j) => LifestyleState(
    plans: (j['plans'] as List? ?? [])
        .map((p) => OutfitPlan.fromJson(Map<String, dynamic>.from(p)))
        .toList(),
    wears: (j['wears'] as List? ?? [])
        .map((p) => WearEntry.fromJson(Map<String, dynamic>.from(p)))
        .toList(),
    purchases: (j['purchases'] as List? ?? [])
        .map((p) => PurchaseRecord.fromJson(Map<String, dynamic>.from(p)))
        .toList(),
  );
  Map<String, dynamic> toJson() => {
    'plans': plans.map((p) => p.toJson()).toList(),
    'wears': wears.map((p) => p.toJson()).toList(),
    'purchases': purchases.map((p) => p.toJson()).toList(),
  };
  LifestyleState copy({
    List<OutfitPlan>? plans,
    List<WearEntry>? wears,
    List<PurchaseRecord>? purchases,
  }) => LifestyleState(
    plans: plans ?? this.plans,
    wears: wears ?? this.wears,
    purchases: purchases ?? this.purchases,
  );
  int wearCount(String id) => wears
      .where((w) => w.itemIds.contains(id))
      .map((w) => w.date)
      .toSet()
      .length;
  double? costPerWear(String id) {
    final record = purchases.where((p) => p.itemId == id).firstOrNull;
    final count = wearCount(id);
    return record == null || count == 0
        ? null
        : record.amountMinor / 100 / count;
  }

  double utilization(List<Garment> wardrobe) {
    final active = wardrobe.where((g) => !g.archived).toList();
    return active.isEmpty
        ? 0
        : active.where((g) => wearCount(g.id) > 0).length / active.length;
  }

  LifestyleState withoutItem(String id) => copy(
    plans: [
      for (final p in plans)
        OutfitPlan(
          id: p.id,
          date: p.date,
          title: p.title,
          occasion: p.occasion,
          itemIds: p.itemIds.where((v) => v != id).toList(),
          packedIds: p.packedIds.where((v) => v != id).toList(),
          worn: p.worn,
        ),
    ],
    wears: [
      for (final w in wears)
        WearEntry(
          w.id,
          w.date,
          w.itemIds.where((v) => v != id).toList(),
          planId: w.planId,
        ),
    ],
    purchases: purchases.where((p) => p.itemId != id).toList(),
  );
}

String calendarDate(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
int? parseMoneyMinor(String value) {
  if (!RegExp(r'^\d{1,8}(\.\d{1,2})?$').hasMatch(value.trim())) return null;
  final parts = value.trim().split('.');
  final minor =
      int.parse(parts[0]) * 100 +
      (parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0);
  return minor <= 1000000000 ? minor : null;
}
