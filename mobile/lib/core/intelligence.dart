import 'fashion_catalog.dart';
import 'models.dart';
import 'lifestyle.dart';

class ChatTurn {
  final String role, content;
  final bool complete;
  const ChatTurn(this.role, this.content, {this.complete = true});
  factory ChatTurn.fromJson(Map<String, dynamic> j) =>
      ChatTurn(j['role'], j['content'], complete: j['complete'] ?? true);
  Map<String, dynamic> toJson() => {
    'role': role,
    'content': content,
    'complete': complete,
  };
}

class StyleConversation {
  final String id, title, updated;
  final List<ChatTurn> messages;
  const StyleConversation(this.id, this.title, this.updated, this.messages);
  factory StyleConversation.fromJson(Map<String, dynamic> j) =>
      StyleConversation(j['id'], j['title'], j['updated'], [
        for (final m in j['messages'])
          ChatTurn.fromJson(Map<String, dynamic>.from(m)),
      ]);
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'updated': updated,
    'messages': messages.map((m) => m.toJson()).toList(),
  };
}

class DnaMoment {
  final Map<String, bool> sources;
  final String date, label;
  final Map<String, int> styles;
  final List<String> colors;
  final int pieces, savedLooks, wearDays;
  const DnaMoment({
    this.sources = const {},
    required this.date,
    required this.label,
    required this.styles,
    required this.colors,
    required this.pieces,
    required this.savedLooks,
    required this.wearDays,
  });
  factory DnaMoment.fromJson(Map<String, dynamic> j) => DnaMoment(
    sources: Map<String, bool>.from(j['sources'] ?? {}),
    date: j['date'],
    label: j['label'],
    styles: Map<String, int>.from(j['styles']),
    colors: List<String>.from(j['colors']),
    pieces: j['pieces'],
    savedLooks: j['saved_looks'],
    wearDays: j['wear_days'],
  );
  Map<String, dynamic> toJson() => {
    'sources': sources,
    'date': date,
    'label': label,
    'styles': styles,
    'colors': colors,
    'pieces': pieces,
    'saved_looks': savedLooks,
    'wear_days': wearDays,
  };
}

class IntelligenceState {
  final String memory, persona, language;
  final bool memoryEnabled, includeProfile, includeFinder, includeWardrobe;
  final List<StyleConversation> conversations;
  final List<DnaMoment> moments;
  const IntelligenceState({
    this.memory = '',
    this.persona = 'warm',
    this.language = 'auto',
    this.memoryEnabled = false,
    this.includeProfile = true,
    this.includeFinder = true,
    this.includeWardrobe = true,
    this.conversations = const [],
    this.moments = const [],
  });
  factory IntelligenceState.fromJson(Map<String, dynamic> j) =>
      IntelligenceState(
        memory: j['memory'] ?? '',
        persona: j['persona'] ?? 'warm',
        language: j['language'] ?? 'auto',
        memoryEnabled: j['memory_enabled'] ?? false,
        includeProfile: j['include_profile'] ?? true,
        includeFinder: j['include_finder'] ?? true,
        includeWardrobe: j['include_wardrobe'] ?? true,
        conversations: [
          for (final c in j['conversations'] ?? [])
            StyleConversation.fromJson(Map<String, dynamic>.from(c)),
        ],
        moments: [
          for (final m in j['moments'] ?? [])
            DnaMoment.fromJson(Map<String, dynamic>.from(m)),
        ],
      );
  Map<String, dynamic> toJson() => {
    'memory': memory,
    'persona': persona,
    'language': language,
    'memory_enabled': memoryEnabled,
    'include_profile': includeProfile,
    'include_finder': includeFinder,
    'include_wardrobe': includeWardrobe,
    'conversations': conversations.map((c) => c.toJson()).toList(),
    'moments': moments.map((m) => m.toJson()).toList(),
  };
  IntelligenceState copy({
    String? memory,
    String? persona,
    String? language,
    bool? memoryEnabled,
    bool? includeProfile,
    bool? includeFinder,
    bool? includeWardrobe,
    List<StyleConversation>? conversations,
    List<DnaMoment>? moments,
  }) => IntelligenceState(
    memory: memory ?? this.memory,
    persona: persona ?? this.persona,
    language: language ?? this.language,
    memoryEnabled: memoryEnabled ?? this.memoryEnabled,
    includeProfile: includeProfile ?? this.includeProfile,
    includeFinder: includeFinder ?? this.includeFinder,
    includeWardrobe: includeWardrobe ?? this.includeWardrobe,
    conversations: conversations ?? this.conversations,
    moments: moments ?? this.moments,
  );
}

class FashionDna {
  final Map<String, bool> sources;
  final Map<String, int> styles, categories, wardrobeColors;
  final List<String> signatureColors;
  final int pieces, savedLooks, wearDays;
  const FashionDna(
    this.sources,
    this.styles,
    this.categories,
    this.wardrobeColors,
    this.signatureColors,
    this.pieces,
    this.savedLooks,
    this.wearDays,
  );
  int get styleTotal => styles.values.fold(0, (a, b) => a + b);
  factory FashionDna.calculate({
    required IntelligenceState settings,
    required List<String> aesthetics,
    required List<String> colors,
    required StyleChoices? finder,
    required List<Garment> wardrobe,
    required List<SavedLook> saved,
    required LifestyleState lifestyle,
  }) {
    final scores = <String, int>{},
        groups = <String, int>{},
        garmentColors = <String, int>{};
    if (settings.includeProfile) {
      for (final name in aesthetics.toSet()) {
        scores[name] = 3;
      }
    }
    if (settings.includeFinder) {
      for (final s in finder?.scores ?? <StyleScore>[]) {
        scores.update(s.name, (v) => v + s.points, ifAbsent: () => s.points);
      }
    }
    final active = settings.includeWardrobe
        ? wardrobe.where((g) => !g.archived).toList()
        : <Garment>[];
    for (final g in active) {
      groups.update(g.group, (v) => v + 1, ifAbsent: () => 1);
      garmentColors.update(g.color, (v) => v + 1, ifAbsent: () => 1);
    }
    final sorted = scores.entries.toList()
      ..sort(
        (a, b) => b.value == a.value
            ? a.key.compareTo(b.key)
            : b.value.compareTo(a.value),
      );
    return FashionDna(
      {
        'profile': settings.includeProfile,
        'finder': settings.includeFinder,
        'wardrobe': settings.includeWardrobe,
      },
      Map.fromEntries(sorted),
      groups,
      garmentColors,
      settings.includeProfile ? List.of(colors.toSet()) : [],
      active.length,
      settings.includeWardrobe ? saved.length : 0,
      settings.includeWardrobe
          ? lifestyle.wears.map((w) => w.date).toSet().length
          : 0,
    );
  }
  DnaMoment snapshot(String label) => DnaMoment(
    sources: sources,
    date: DateTime.now().toUtc().toIso8601String(),
    label: label,
    styles: styles,
    colors: signatureColors,
    pieces: pieces,
    savedLooks: savedLooks,
    wearDays: wearDays,
  );
}
