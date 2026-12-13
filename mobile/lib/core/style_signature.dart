import 'dart:math' as math;

const signatureFrames = ['Halo', 'Seal', 'Diamond', 'None'];
const signatureSymbols = ['Spark', 'Ribbon', 'Leaf', 'None'];
const signatureFonts = ['Playfair', 'Manrope'];
const signatureColors = <String, int>{
  'Terracotta': 0xFF96442D,
  'Espresso': 0xFF30231E,
  'Sage': 0xFF557354,
  'Indigo': 0xFF3A4268,
  'Rose': 0xFF9E5A64,
  'Gold': 0xFF8D6428,
  'Porcelain': 0xFFF4EDE1,
  'Ink': 0xFF17191D,
};

class StyleSignature {
  final String monogram, frame, symbol, font;
  final int ink, accent;
  final double weight, rotation;
  final bool transparent, useAsEmblem;
  const StyleSignature({
    this.monogram = 'F',
    this.frame = 'Halo',
    this.symbol = 'Spark',
    this.font = 'Playfair',
    this.ink = 0xFF96442D,
    this.accent = 0xFF557354,
    this.weight = 2,
    this.rotation = 0,
    this.transparent = true,
    this.useAsEmblem = false,
  });
  StyleSignature copy({
    String? monogram,
    String? frame,
    String? symbol,
    String? font,
    int? ink,
    int? accent,
    double? weight,
    double? rotation,
    bool? transparent,
    bool? useAsEmblem,
  }) => StyleSignature(
    monogram: monogram ?? this.monogram,
    frame: frame ?? this.frame,
    symbol: symbol ?? this.symbol,
    font: font ?? this.font,
    ink: ink ?? this.ink,
    accent: accent ?? this.accent,
    weight: weight ?? this.weight,
    rotation: rotation ?? this.rotation,
    transparent: transparent ?? this.transparent,
    useAsEmblem: useAsEmblem ?? this.useAsEmblem,
  );
  Map<String, dynamic> toJson() => {
    'version': 1,
    'monogram': monogram,
    'frame': frame,
    'symbol': symbol,
    'font': font,
    'ink': ink,
    'accent': accent,
    'weight': weight,
    'rotation': rotation,
    'transparent': transparent,
    'use_as_emblem': useAsEmblem,
  };
  factory StyleSignature.fromJson(Map<String, dynamic> j) {
    final allowed = const StyleSignature().toJson().keys.toSet();
    bool color(dynamic c) =>
        c is int && c >= 0 && c <= 0xFFFFFFFF && c >> 24 == 255;
    if (j.keys.any((k) => !allowed.contains(k)) ||
        j['version'] != 1 ||
        j['monogram'] is! String ||
        (j['monogram'] as String).runes.length > 3 ||
        RegExp(r'[\x00-\x1f]').hasMatch(j['monogram']) ||
        !signatureFrames.contains(j['frame']) ||
        !signatureSymbols.contains(j['symbol']) ||
        !signatureFonts.contains(j['font']) ||
        !color(j['ink']) ||
        !color(j['accent']) ||
        j['weight'] is! num ||
        !(j['weight'] as num).isFinite ||
        j['weight'] < 1 ||
        j['weight'] > 4 ||
        j['rotation'] is! num ||
        !(j['rotation'] as num).isFinite ||
        j['rotation'] < -30 ||
        j['rotation'] > 30 ||
        j['transparent'] is! bool ||
        j['use_as_emblem'] is! bool) {
      throw const FormatException('Invalid Style Signature');
    }
    return StyleSignature(
      monogram: j['monogram'],
      frame: j['frame'],
      symbol: j['symbol'],
      font: j['font'],
      ink: j['ink'],
      accent: j['accent'],
      weight: (j['weight'] as num).toDouble(),
      rotation: (j['rotation'] as num).toDouble(),
      transparent: j['transparent'],
      useAsEmblem: j['use_as_emblem'],
    );
  }

  /// Shared normalized geometry for actual Canvas and SVG export.
  List<List<double>> get symbolPoints => switch (symbol) {
    'Spark' => List.generate(16, (i) {
      final angle = -math.pi / 2 + i * math.pi / 8;
      final radius = i.isEven ? (i % 4 == 0 ? 17.0 : 12.0) : 5.0;
      return [50 + math.cos(angle) * radius, 31 + math.sin(angle) * radius];
    }),
    'Ribbon' => [
      [34, 41],
      [43, 18],
      [66, 24],
      [49, 31],
      [61, 39],
      [35, 46],
    ],
    'Leaf' => [
      [34, 43],
      [35, 27],
      [48, 17],
      [66, 16],
      [65, 32],
      [53, 43],
    ],
    _ => [],
  };
  String svg() {
    StyleSignature.fromJson(toJson());
    String hex(int c) => '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    String xml(String value) => value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
    final border = switch (frame) {
      'Halo' => '<circle cx="50" cy="50" r="43"/>',
      'Seal' => '<rect x="7" y="7" width="86" height="86" rx="15"/>',
      'Diamond' => '<polygon points="50,5 95,50 50,95 5,50"/>',
      _ => '',
    };
    final points = symbolPoints
        .map((p) => '${p[0].toStringAsFixed(3)},${p[1].toStringAsFixed(3)}')
        .join(' ');
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" width="600" height="600" role="img" aria-label="FITORA Style Signature">'
        '${transparent ? '' : '<rect width="100" height="100" fill="#f4ede1"/>'}'
        '<g transform="translate(50 50) scale(0.8) rotate(${rotation.toStringAsFixed(2)}) translate(-50 -50)">'
        '<g fill="none" stroke="${hex(ink)}" stroke-width="${weight.toStringAsFixed(2)}">$border</g>'
        '${points.isEmpty ? '' : '<polygon points="$points" fill="${hex(accent)}" fill-opacity="0.24" stroke="${hex(accent)}" stroke-width="${weight.toStringAsFixed(2)}" stroke-linejoin="round"/>'}'
        '<text x="50" y="72" text-anchor="middle" font-family="${xml(font)}" font-size="24" fill="${hex(ink)}">${xml(monogram)}</text>'
        '</g></svg>';
  }
}
