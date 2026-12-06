import 'package:flutter/material.dart';

Color garmentColor(String name) => switch (name.toLowerCase()) {
  'black' => const Color(0xFF303039),
  'navy' => const Color(0xFF3B4E67),
  'blue' => const Color(0xFF8AAAC4),
  'white' || 'cream' => const Color(0xFFECE8DF),
  'lavender' => const Color(0xFFB9A7D8),
  'green' || 'sage' => const Color(0xFF98AC91),
  'brown' => const Color(0xFF9E7358),
  'pink' => const Color(0xFFE4ADBC),
  'grey' => const Color(0xFF9A9CA3),
  _ => const Color(0xFFCCBCA9),
};

class Garment {
  final String id, name, category, color;
  final String? imagePath, imageUrl;
  final bool favorite, archived;
  final int formality;
  const Garment({
    required this.id,
    required this.name,
    required this.category,
    required this.color,
    this.imagePath,
    this.imageUrl,
    this.favorite = false,
    this.archived = false,
    this.formality = 2,
  });
  factory Garment.fromJson(Map<String, dynamic> j) => Garment(
    id: j['id'],
    name: j['name'],
    category: j['category'],
    color: j['color'],
    imagePath: j['image_path'],
    imageUrl: j['image_url'],
    favorite: j['favorite'] ?? false,
    archived: j['archived'] ?? false,
    formality: j['formality'] ?? 2,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'color': color,
    'image_path': imagePath,
    'favorite': favorite,
    'archived': archived,
    'formality': formality,
  };
  Map<String, dynamic> get payload =>
      Map<String, dynamic>.from(toJson())..remove('id');
  Garment copy({bool? favorite, bool? archived, String? imageUrl}) => Garment(
    id: id,
    name: name,
    category: category,
    color: color,
    imagePath: imagePath,
    imageUrl: imageUrl ?? this.imageUrl,
    favorite: favorite ?? this.favorite,
    archived: archived ?? this.archived,
    formality: formality,
  );
  String get group => switch (category) {
    'shirt' ||
    't-shirt' ||
    'polo' ||
    'sweater' ||
    'hoodie' ||
    'cardigan' ||
    'tank' => 'Tops',
    'jeans' ||
    'trousers' ||
    'shorts' ||
    'skirt' ||
    'cargo pants' ||
    'joggers' => 'Bottoms',
    'sneakers' ||
    'boots' ||
    'loafers' ||
    'sandals' ||
    'formal shoes' => 'Shoes',
    'jacket' || 'coat' || 'blazer' => 'Layers',
    _ => 'Accessories',
  };
}

const sampleWardrobe = [
  Garment(
    id: 'sample-shirt',
    name: 'The everyday Oxford',
    category: 'shirt',
    color: 'blue',
    favorite: true,
  ),
  Garment(
    id: 'sample-trousers',
    name: 'Relaxed pleat trousers',
    category: 'trousers',
    color: 'cream',
  ),
  Garment(
    id: 'sample-shoes',
    name: 'Sunday sneakers',
    category: 'sneakers',
    color: 'white',
  ),
  Garment(
    id: 'sample-knit',
    name: 'Lavender daydream',
    category: 'sweater',
    color: 'lavender',
    favorite: true,
  ),
  Garment(
    id: 'sample-jeans',
    name: 'Straight-leg denim',
    category: 'jeans',
    color: 'navy',
  ),
  Garment(
    id: 'sample-jacket',
    name: 'The field jacket',
    category: 'jacket',
    color: 'sage',
  ),
  Garment(
    id: 'sample-bag',
    name: 'Little city bag',
    category: 'bag',
    color: 'brown',
  ),
  Garment(
    id: 'sample-tee',
    name: 'Essential cotton tee',
    category: 't-shirt',
    color: 'black',
  ),
];

class CanvasPiece {
  final String itemId;
  final double x, y, scale, angle;
  const CanvasPiece(
    this.itemId, {
    this.x = .5,
    this.y = .5,
    this.scale = 1,
    this.angle = 0,
  });
  CanvasPiece copy({double? x, double? y, double? scale, double? angle}) =>
      CanvasPiece(
        itemId,
        x: x ?? this.x,
        y: y ?? this.y,
        scale: scale ?? this.scale,
        angle: angle ?? this.angle,
      );
  Map<String, dynamic> toJson() => {
    'item_id': itemId,
    'x': x,
    'y': y,
    'scale': scale,
    'angle': angle,
  };
  factory CanvasPiece.fromJson(Map<String, dynamic> j) => CanvasPiece(
    j['item_id'],
    x: (j['x'] as num).toDouble(),
    y: (j['y'] as num).toDouble(),
    scale: (j['scale'] as num).toDouble(),
    angle: (j['angle'] as num).toDouble(),
  );
}

class SavedLook {
  final String id, name;
  final List<String> itemIds;
  const SavedLook(this.id, this.name, this.itemIds);
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'item_ids': itemIds,
  };
  factory SavedLook.fromJson(Map<String, dynamic> j) => SavedLook(
    j['id'],
    j['name'],
    List<String>.from(
      j['item_ids'] ?? (j['outfit_items'] as List).map((i) => i['clothing_id']),
    ),
  );
}
