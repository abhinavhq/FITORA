import 'package:flutter/material.dart';

class CozyNotification {
  final String id, title, body, category, timeLabel;
  final bool read;
  const CozyNotification({
    required this.id,
    required this.title,
    required this.body,
    this.category = 'Atelier',
    this.timeLabel = 'Just now',
    this.read = false,
  });

  CozyNotification copyWith({bool? read}) => CozyNotification(
    id: id,
    title: title,
    body: body,
    category: category,
    timeLabel: timeLabel,
    read: read ?? this.read,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'category': category,
    'time_label': timeLabel,
    'read': read,
  };

  factory CozyNotification.fromJson(Map<String, dynamic> j) => CozyNotification(
    id: j['id'] as String,
    title: j['title'] as String,
    body: j['body'] as String,
    category: j['category'] as String? ?? 'Atelier',
    timeLabel: j['time_label'] as String? ?? 'Recently',
    read: j['read'] as bool? ?? false,
  );
}

class CozyActivity {
  final String id, title, detail, kind, timeLabel;
  const CozyActivity({
    required this.id,
    required this.title,
    required this.detail,
    required this.kind,
    required this.timeLabel,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'detail': detail,
    'kind': kind,
    'time_label': timeLabel,
  };

  factory CozyActivity.fromJson(Map<String, dynamic> j) => CozyActivity(
    id: j['id'] as String,
    title: j['title'] as String,
    detail: j['detail'] as String,
    kind: j['kind'] as String? ?? 'studio',
    timeLabel: j['time_label'] as String? ?? 'Today',
  );
}

class CozyAchievement {
  final String id, title, description, badge;
  final IconData icon;
  const CozyAchievement({
    required this.id,
    required this.title,
    required this.description,
    required this.badge,
    required this.icon,
  });
}

const List<CozyAchievement> cozyAchievements = [
  CozyAchievement(
    id: 'cozy_ritual',
    title: 'Golden Hour Ritual',
    description: 'Set your daily mood or layering weather cue.',
    badge: 'Warmth',
    icon: Icons.wb_twilight_rounded,
  ),
  CozyAchievement(
    id: 'wardrobe_curator',
    title: 'Curated Closet',
    description: 'Keep 8 or more active garments in your workspace.',
    badge: 'Closet',
    icon: Icons.checkroom_rounded,
  ),
  CozyAchievement(
    id: 'first_look',
    title: 'First Composition',
    description: 'Assemble and save an outfit in the 2D Studio.',
    badge: 'Studio',
    icon: Icons.auto_awesome_rounded,
  ),
  CozyAchievement(
    id: 'moodboard_weaver',
    title: 'Moodboard Weaver',
    description: 'Compose a moodboard with notes, garments, or palettes.',
    badge: 'Mood',
    icon: Icons.collections_bookmark_rounded,
  ),
  CozyAchievement(
    id: 'fusion_alchemist',
    title: 'Aesthetic Alchemist',
    description: 'Create and save a hybrid Aesthetic Fusion.',
    badge: 'Fusion',
    icon: Icons.blur_on_rounded,
  ),
  CozyAchievement(
    id: 'palette_explorer',
    title: 'Atmosphere Maker',
    description: 'Personalize your theme or custom color palette.',
    badge: 'Theme',
    icon: Icons.palette_rounded,
  ),
];

class CozyMoodOption {
  final String name, cue, suggestion;
  final IconData icon;
  const CozyMoodOption(this.name, this.cue, this.suggestion, this.icon);
}

const List<CozyMoodOption> cozyMoods = [
  CozyMoodOption(
    'Golden Hour',
    'Warm sun & soft linen',
    'Try cream trousers with a relaxed layer.',
    Icons.wb_sunny_outlined,
  ),
  CozyMoodOption(
    'Warm & Slow',
    'Soft knitwear & quiet tea',
    'Reach for your favorite textured sweater.',
    Icons.local_cafe_outlined,
  ),
  CozyMoodOption(
    'Crisp & Tailored',
    'Clean lines & structured calm',
    'Pair an Oxford shirt with tailored bottoms.',
    Icons.dry_cleaning_outlined,
  ),
  CozyMoodOption(
    'Rainy Day Knit',
    'Cozy outerwear & grounded tones',
    'Layer a field jacket over soft cotton.',
    Icons.umbrella_outlined,
  ),
  CozyMoodOption(
    'Candlelight Evening',
    'Dim lamps & deep espresso tones',
    'Switch to Cozy Night theme and rich hues.',
    Icons.nights_stay_outlined,
  ),
];

class CozyWeatherPreset {
  final String label, temperature, layerCue;
  final IconData icon;
  const CozyWeatherPreset(
    this.label,
    this.temperature,
    this.layerCue,
    this.icon,
  );
}

const List<CozyWeatherPreset> cozyWeatherPresets = [
  CozyWeatherPreset(
    'Golden Breeze',
    '21°C',
    'Breathable shirt + light outer layer',
    Icons.wb_twilight_rounded,
  ),
  CozyWeatherPreset(
    'Warm Afternoon',
    '26°C',
    'Single cotton layer & relaxed sneakers',
    Icons.wb_sunny_rounded,
  ),
  CozyWeatherPreset(
    'Rainy Tea',
    '16°C',
    'Field jacket + comfortable denim',
    Icons.grain_rounded,
  ),
  CozyWeatherPreset(
    'Crisp Evening',
    '13°C',
    'Knit sweater + structured outerwear',
    Icons.nights_stay_rounded,
  ),
];

class CozyAvatarOption {
  final String id, label;
  final IconData icon;
  const CozyAvatarOption(this.id, this.label, this.icon);
}

const List<CozyAvatarOption> cozyAvatars = [
  CozyAvatarOption('mark', 'FITORA Mark', Icons.auto_awesome),
  CozyAvatarOption('cup', 'Warm Tea', Icons.local_cafe_outlined),
  CozyAvatarOption('leaf', 'Sage Leaf', Icons.eco_outlined),
  CozyAvatarOption('sun', 'Golden Sun', Icons.wb_sunny_outlined),
  CozyAvatarOption('moon', 'Cozy Moon', Icons.nightlight_outlined),
  CozyAvatarOption('initial', 'Monogram', Icons.person_outline),
];

const List<CozyNotification> defaultCozyNotifications = [
  CozyNotification(
    id: 'welcome-cozy',
    title: 'Welcome to Golden Hour',
    body:
        'Your private atelier is ready. Set today’s mood or explore the Studio.',
    category: 'Atelier',
    timeLabel: 'Today',
  ),
  CozyNotification(
    id: 'guest-note',
    title: 'Local guest workspace active',
    body:
        'Guest edits remain on this device and are kept separate from signed-in accounts.',
    category: 'Workspace',
    timeLabel: 'Today',
  ),
  CozyNotification(
    id: 'studio-tip',
    title: 'Tip: Lock & Remix',
    body:
        'In the Creative Lab, lock one favorite garment and spin Fashion Roulette around it.',
    category: 'Studio',
    timeLabel: 'Guide',
  ),
];
