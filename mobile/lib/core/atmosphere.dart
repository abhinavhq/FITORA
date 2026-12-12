import 'package:flutter/material.dart';

const featureNames = {
  'stylist': 'Talk to FITORA',
  'dna': 'Fashion DNA',
  'create': 'Create hub',
  'everyday': 'Everyday wardrobe',
  'planner': 'Outfit Planner',
  'trends': 'Trend Radar',
  'search': 'Fashion search',
};

class AtmosphereSettings {
  final String typography, scene;
  final double textScale;
  final bool lowPower, haptics;
  final List<String> shortcuts;
  const AtmosphereSettings({
    this.typography = 'original',
    this.scene = 'none',
    this.textScale = 1,
    this.lowPower = false,
    this.haptics = true,
    this.shortcuts = const ['stylist', 'dna'],
  });
  factory AtmosphereSettings.fromJson(Map<String, dynamic> j) {
    const keys = {
      'schema',
      'typography',
      'scene',
      'text_scale',
      'low_power',
      'haptics',
      'shortcuts',
    };
    if (j.keys.any((k) => !keys.contains(k)) || j['schema'] != 1)
      throw const FormatException('Unsupported atmosphere format.');
    final type = j['typography'],
        scene = j['scene'],
        scale = j['text_scale'],
        low = j['low_power'],
        haptics = j['haptics'],
        shortcuts = j['shortcuts'];
    if (!['original', 'modern', 'literary'].contains(type) ||
        !['none', 'rain', 'snow', 'petals', 'fireflies'].contains(scene) ||
        scale is! num ||
        !scale.isFinite ||
        scale < 1 ||
        scale > 1.3 ||
        low is! bool ||
        haptics is! bool ||
        shortcuts is! List ||
        shortcuts.length > 7 ||
        shortcuts.toSet().length != shortcuts.length ||
        shortcuts.any((s) => !featureNames.containsKey(s)))
      throw const FormatException('Invalid atmosphere settings.');
    return AtmosphereSettings(
      typography: type,
      scene: scene,
      textScale: scale.toDouble(),
      lowPower: low,
      haptics: haptics,
      shortcuts: List<String>.from(shortcuts),
    );
  }
  Map<String, dynamic> toJson() => {
    'schema': 1,
    'typography': typography,
    'scene': scene,
    'text_scale': textScale,
    'low_power': lowPower,
    'haptics': haptics,
    'shortcuts': shortcuts,
  };
  AtmosphereSettings copy({
    String? typography,
    String? scene,
    double? textScale,
    bool? lowPower,
    bool? haptics,
    List<String>? shortcuts,
  }) => AtmosphereSettings(
    typography: typography ?? this.typography,
    scene: scene ?? this.scene,
    textScale: textScale ?? this.textScale,
    lowPower: lowPower ?? this.lowPower,
    haptics: haptics ?? this.haptics,
    shortcuts: shortcuts ?? this.shortcuts,
  );
  ThemeData apply(ThemeData theme) => typography == 'original'
      ? theme
      : theme.copyWith(
          textTheme: theme.textTheme.apply(
            fontFamily: typography == 'modern' ? 'Manrope' : 'Playfair',
          ),
          primaryTextTheme: theme.primaryTextTheme.apply(
            fontFamily: typography == 'modern' ? 'Manrope' : 'Playfair',
          ),
        );
}

class AtmosphereTextScaler extends TextScaler {
  final TextScaler base;
  final double factor;
  const AtmosphereTextScaler(this.base, this.factor);
  @override
  double scale(double fontSize) => base.scale(fontSize) * factor;
  @override
  double get textScaleFactor => base.textScaleFactor * factor;
}
