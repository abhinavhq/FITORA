import 'project_library.dart';
import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../core/creative.dart';
import '../core/fashion_catalog.dart';
import '../design/components.dart';
import '../design/cozy_illustrations.dart';
import '../design/garment_art.dart';
import '../design/motion.dart';
import '../design/tokens.dart';
import 'creative_lab.dart';
import 'moodboards.dart';
import 'magazine.dart';
import 'digital_closet.dart';
import 'workflows.dart';

Future<void> openFashionSearch(
  BuildContext context,
  AppController app,
  VoidCallback openStudio,
) => Navigator.of(context).push(
  CozyPageRoute<void>(
    builder: (_) => FashionSearchPage(app: app, openStudio: openStudio),
  ),
);

class FashionSearchPage extends StatefulWidget {
  final AppController app;
  final VoidCallback openStudio;
  const FashionSearchPage({
    super.key,
    required this.app,
    required this.openStudio,
  });
  @override
  State<FashionSearchPage> createState() => _FashionSearchPageState();
}

class _FashionSearchPageState extends State<FashionSearchPage> {
  final query = TextEditingController();
  String filter = 'All';
  String? error;
  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  Future<void> remember(String value) async {
    try {
      await widget.app.rememberSearch(value);
    } catch (_) {
      if (mounted)
        setState(
          () => error =
              'Results are available. Recent search could not be synced. Try again.',
        );
    }
  }

  void returnToStudio() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    widget.openStudio();
  }

  Future<void> open(FashionHit hit) async {
    await remember(query.text);
    if (!mounted) return;
    final app = widget.app;
    if (hit.garment != null) {
      await showGarment(context, app, hit.garment!);
      return;
    }
    if (hit.look != null) {
      if (app.pieces.isNotEmpty &&
          !await confirm(
            context,
            'Open this saved look?',
            'Your current arrangement remains available through Undo.',
          ))
        return;
      if (!mounted) return;
      app.arrange(
        hit.look!.itemIds
            .where((id) => app.wardrobe.any((g) => g.id == id && !g.archived))
            .toList(),
      );
      app.draftName = hit.title;
      app.changed();
      Navigator.pop(context);
      widget.openStudio();
      return;
    }
    if (hit.guide != null) {
      final guide = hit.guide!,
          essentials = List<String>.from(hit.guide!['essentials']);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (c) => Scaffold(
            appBar: AppBar(title: Text(hit.title)),
            body: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Eyebrow('THE STYLE FILES'),
                const SizedBox(height: 18),
                Text(
                  guide['description'],
                  style: Theme.of(c).textTheme.headlineMedium,
                ),
                const SectionTitle('Explore the essentials'),
                if (query.text.isEmpty || 'closet wardrobe room organize'.contains(query.text.toLowerCase()))
                  ListTile(
                    leading: const Icon(Icons.door_sliding_outlined),
                    title: const Text('Digital Closet Twin'),
                    subtitle: const Text('Organize your loaded wardrobe in a private 2D room'),
                    onTap: () => openDigitalCloset(context, app),
                  ),
                Wrap(
                  spacing: 8,
                  children: [for (final s in essentials) Chip(label: Text(s))],
                ),
                const SectionTitle('From your wardrobe'),
                for (final g in app.wardrobe.where(
                  (g) =>
                      !g.archived &&
                      essentials.contains(FashionCatalog.canonical(g.category)),
                ))
                  ListTile(
                    title: Text(g.name),
                    trailing: IconButton(
                      tooltip: 'Add to Studio',
                      onPressed: () {
                        app.addPiece(g);
                        ScaffoldMessenger.of(c).showSnackBar(
                          const SnackBar(
                            content: Text('Added to your Studio canvas.'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add),
                    ),
                  ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => openCreativeLab(c, app, returnToStudio),
                  child: const Text('Experiment with your wardrobe'),
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }
    if (hit.board != null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (c) => Scaffold(
            appBar: AppBar(title: Text(hit.title)),
            body: AnimatedBuilder(
              animation: app,
              builder: (c, _) {
                final current = app.creative.boards
                    .where((b) => b.id == hit.id)
                    .firstOrNull;
                return ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    if (current != null)
                      MoodboardTile(board: current, app: app)
                    else
                      const Text('This moodboard has been removed.'),
                  ],
                );
              },
            ),
          ),
        ),
      );
      return;
    }
    await openCreativeLab(context, app, returnToStudio, section: 1);
  }

  Widget _highlightedText(String text, String rawQuery, BuildContext context) {
    final trimmed = rawQuery.trim().toLowerCase();
    if (trimmed.isEmpty) return Text(text);
    final lower = text.toLowerCase();
    final terms = trimmed
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
    final ranges = <(int, int)>[];
    for (final term in terms) {
      var idx = lower.indexOf(term);
      while (idx != -1) {
        ranges.add((idx, idx + term.length));
        idx = lower.indexOf(term, idx + term.length);
      }
    }
    if (ranges.isEmpty) {
      // Fuzzy character-sequence highlight fallback.
      var cursor = 0;
      for (var i = 0; i < text.length && cursor < trimmed.length; i++) {
        if (lower[i] == trimmed[cursor]) {
          ranges.add((i, i + 1));
          cursor++;
        }
      }
      if (cursor < trimmed.length) return Text(text);
    }
    ranges.sort((a, b) => a.$1.compareTo(b.$1));
    final merged = <(int, int)>[];
    for (final r in ranges) {
      if (merged.isEmpty || r.$1 > merged.last.$2) {
        merged.add(r);
      } else if (r.$2 > merged.last.$2) {
        merged[merged.length - 1] = (merged.last.$1, r.$2);
      }
    }
    final scheme = Theme.of(context).colorScheme;
    final spans = <TextSpan>[];
    var pos = 0;
    for (final r in merged) {
      if (r.$1 > pos) spans.add(TextSpan(text: text.substring(pos, r.$1)));
      spans.add(
        TextSpan(
          text: text.substring(r.$1, r.$2),
          style: TextStyle(
            backgroundColor: scheme.secondary.withValues(alpha: .32),
            color: scheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      pos = r.$2;
    }
    if (pos < text.length) spans.add(TextSpan(text: text.substring(pos)));
    return RichText(
      text: TextSpan(
        style: Theme.of(context).textTheme.bodyLarge,
        children: spans,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MotionPreferences(
    reduced: widget.app.motionReduced,
    ambient: widget.app.ambientEnabled,
    child: Scaffold(
      appBar: AppBar(title: const Text('Search your fashion universe')),
    body: CozyBackdrop(
      showDust: false,
      child: AnimatedBuilder(
        animation: widget.app,
        builder: (c, _) {
          final app = widget.app,
              hits = searchFashion(
                query.text,
                app.wardrobe,
                app.saved,
                app.creative,
              ).where((h) => filter == 'All' || h.kind == filter).toList();
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              MotionEntrance(
                child: Text(
                  'Find a piece. Follow a feeling.',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: query,
                maxLength: 100,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Search clothing, looks, styles and moodboards',
                  hintText: 'Try “my blue shirt” or “for work”',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    tooltip: 'Clear search',
                    onPressed: () => setState(query.clear),
                    icon: const Icon(Icons.close),
                  ),
                ),
                onChanged: (_) => setState(() => error = null),
                onSubmitted: remember,
              ),
              if (query.text.isEmpty || 'project library resume draft design'.contains(query.text.toLowerCase()))
                ListTile(leading: const Icon(Icons.folder_open_outlined), title: const Text('Project Library'), subtitle: const Text('Search and resume existing creative projects'), onTap: () => openProjectLibrary(context, app)),
              if (query.text.isEmpty || 'magazine editorial edition'.contains(query.text.toLowerCase()))
                ListTile(
                  leading: const Icon(Icons.auto_stories_outlined),
                  title: const Text('FITORA Magazine'),
                  subtitle: const Text('Create private editorial editions and export PNG/PDF'),
                  onTap: () => openMagazine(context, app),
                ),
              Wrap(
                spacing: 6,
                children: [
                  for (final kind in const [
                    'All',
                    'Wardrobe',
                    'Outfits',
                    'Styles',
                    'Moodboards',
                    'Fusions',
                  ])
                    ChoiceChip(
                      label: Text(kind),
                      selected: kind == filter,
                      onSelected: (_) => setState(() => filter = kind),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (query.text.trim().isEmpty) ...[
                const SectionTitle('A place to begin'),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final s in const [
                      'blue shirt',
                      'Quiet Luxury',
                      'work',
                      'Vintage',
                    ])
                      ActionChip(
                        label: Text(s),
                        onPressed: () => setState(() => query.text = s),
                      ),
                  ],
                ),
                if (app.creative.recentSearches.isNotEmpty) ...[
                  const SectionTitle('Recent searches'),
                  for (final s in app.creative.recentSearches)
                    ListTile(
                      leading: const Icon(Icons.history),
                      title: Text(s),
                      onTap: () => setState(() => query.text = s),
                    ),
                  TextButton(
                    onPressed: () async {
                      try {
                        await app.saveCreative(
                          app.creative.copy(recentSearches: []),
                        );
                      } catch (_) {
                        if (mounted)
                          setState(
                            () => error =
                                'Could not clear recent searches. Try again.',
                          );
                      }
                    },
                    child: const Text('Clear recent searches'),
                  ),
                ],
              ] else ...[
                Text(
                  '${hits.length} matching results · ${app.guest ? 'sample workspace' : 'loaded private workspace'}',
                ),
                const SizedBox(height: 8),
                if (hits.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Text(
                      'No match yet. Try a color, category, saved name or aesthetic. Archived items are excluded.',
                    ),
                  ),
                for (var i = 0; i < hits.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: CozyStaggerReveal(
                      key: ValueKey('${hits[i].kind}-${hits[i].id}'),
                      index: i,
                      stepDelay: const Duration(milliseconds: 35),
                      child: CozyGlassCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        borderRadius: CozyRadius.md,
                        onTap: () => open(hits[i]),
                        child: Row(
                          children: [
                            if (hits[i].garment != null)
                              SizedBox(
                                width: 52,
                                height: 60,
                                child: GarmentArt(hits[i].garment!),
                              )
                            else
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  hits[i].kind == 'Styles'
                                      ? Icons.explore_outlined
                                      : hits[i].kind == 'Moodboards'
                                      ? Icons.dashboard_outlined
                                      : Icons.bookmark_outline,
                                ),
                              ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _highlightedText(
                                    hits[i].title,
                                    query.text,
                                    context,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${hits[i].kind} · ${hits[i].subtitle}',
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.north_east, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 24),
              Text(
                'Search matches words and a small synonym set in actual loaded records. “For work” uses recorded formality; this is not an AI or live shopping search.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    ),
    ),
  );
}
