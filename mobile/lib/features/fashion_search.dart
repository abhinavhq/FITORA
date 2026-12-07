import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../core/creative.dart';
import '../core/fashion_catalog.dart';
import '../design/components.dart';
import '../design/garment_art.dart';
import 'creative_lab.dart';
import 'moodboards.dart';
import 'workflows.dart';

Future<void> openFashionSearch(
  BuildContext context,
  AppController app,
  VoidCallback openStudio,
) => Navigator.of(context).push(
  MaterialPageRoute<void>(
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

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Search your fashion universe')),
    body: AnimatedBuilder(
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
            Text(
              'Find a piece. Follow a feeling.',
              style: Theme.of(context).textTheme.headlineLarge,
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
            Wrap(
              spacing: 6,
              children: [
                for (final kind in [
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
                  for (final s in [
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
              if (hits.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Text(
                    'No match yet. Try a color, category, saved name or aesthetic. Archived items are excluded.',
                  ),
                ),
              for (final hit in hits)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  leading: hit.garment != null
                      ? SizedBox(
                          width: 56,
                          height: 64,
                          child: GarmentArt(hit.garment!),
                        )
                      : Icon(
                          hit.kind == 'Styles'
                              ? Icons.explore_outlined
                              : hit.kind == 'Moodboards'
                              ? Icons.dashboard_outlined
                              : Icons.bookmark_outline,
                        ),
                  title: Text(hit.title),
                  subtitle: Text(
                    '${hit.kind} · ${hit.subtitle}',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.north_east, size: 18),
                  onTap: () => open(hit),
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
  );
}
