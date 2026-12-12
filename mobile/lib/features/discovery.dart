import 'trend_radar.dart';
import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../core/fashion_catalog.dart';
import '../design/components.dart';
import '../design/motion.dart';
import '../design/tokens.dart';
import 'style_finder.dart';

class DiscoveryPage extends StatefulWidget {
  final AppController app;
  final VoidCallback openStudio;
  const DiscoveryPage({super.key, required this.app, required this.openStudio});
  @override
  State<DiscoveryPage> createState() => _DiscoveryPageState();
}

class _DiscoveryPageState extends State<DiscoveryPage> {
  String query = '';
  Future<void> detail(Map<String, dynamic> story) async {
    final essentials = List<String>.from(story['essentials']);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (c) => Scaffold(
          appBar: AppBar(title: Text(story['name'])),
          body: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Eyebrow('A FEELING, NOT A RULE'),
              const SizedBox(height: 16),
              Text(
                story['description'],
                style: Theme.of(c).textTheme.headlineMedium,
              ),
              AnimatedBuilder(
                animation: widget.app,
                builder: (c, _) => Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    icon: Icon(
                      widget.app.aesthetics.contains(story['name'])
                          ? Icons.check
                          : Icons.add,
                    ),
                    label: Text(
                      widget.app.aesthetics.contains(story['name'])
                          ? 'Following style'
                          : 'Follow style',
                    ),
                    onPressed: widget.app.busy
                        ? null
                        : () async {
                            final styles = List<String>.of(
                              widget.app.aesthetics,
                            );
                            if (styles.contains(story['name'])) {
                              styles.remove(story['name']);
                            } else {
                              if (styles.length >= 10) {
                                ScaffoldMessenger.of(c).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Follow up to 10 styles. Edit your preferences to make room.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              styles.add(story['name']);
                            }
                            final ok = await widget.app.perform(
                              () => widget.app.preferences(
                                name: widget.app.displayName,
                                styles: styles,
                                palette: widget.app.colors,
                                lifestyle: widget.app.occasions,
                                silhouettes: widget.app.fits,
                              ),
                            );
                            if (!ok && c.mounted)
                              ScaffoldMessenger.of(c).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    widget.app.error ??
                                        'Could not save your preference.',
                                  ),
                                ),
                              );
                          },
                  ),
                ),
              ),
              const SectionTitle('Start with these essentials'),
              Wrap(
                spacing: 8,
                children: essentials.map((s) => Chip(label: Text(s))).toList(),
              ),
              const SectionTitle('Find it in your wardrobe'),
              if (!widget.app.wardrobe.any(
                (g) =>
                    !g.archived &&
                    essentials.contains(FashionCatalog.canonical(g.category)),
              ))
                const Text(
                  'No matching pieces yet. These are suggestions, not a shopping requirement.',
                ),
              ...widget.app.wardrobe
                  .where(
                    (g) =>
                        !g.archived &&
                        essentials.contains(
                          FashionCatalog.canonical(g.category),
                        ),
                  )
                  .map(
                    (g) => ListTile(
                      title: Text(g.name),
                      subtitle: Text(g.category),
                      trailing: IconButton(
                        tooltip: 'Add to canvas',
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () {
                          widget.app.addPiece(g);
                          ScaffoldMessenger.of(c).showSnackBar(
                            const SnackBar(
                              content: Text('Added to your Studio canvas.'),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(c);
                  widget.openStudio();
                },
                child: const Text('Open Studio'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(24, 8, 24, 112),
    children: [
      const Eyebrow('THE STYLE FILES'),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () =>
              openTrendRadar(context, widget.app, widget.openStudio),
          icon: const Icon(Icons.explore_outlined),
          label: const Text('Trend Radar · researched 11 Dec 2026'),
        ),
      ),
      const SizedBox(height: 16),
      Text(
        'Discover your next chapter.',
        style: Theme.of(context).textTheme.displayLarge,
      ),
      const SizedBox(height: 16),
      const Text(
        'Original editorials. Open possibilities. Wear a feeling in your own way.',
      ),
      const SizedBox(height: 20),
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          onPressed: () => openStyleFinder(context, widget.app),
          icon: const Icon(Icons.explore_outlined),
          label: const Text('Find My Style'),
        ),
      ),
      const SizedBox(height: 28),
      LayoutBuilder(
        builder: (c, box) => Wrap(
          spacing: 16,
          runSpacing: 24,
          children: [
            for (var i = 0; i < FashionCatalog.looks.length; i++)
              SizedBox(
                width: box.maxWidth > 700
                    ? (box.maxWidth - 16) / 2
                    : box.maxWidth,
                child: CozyStaggerReveal(
                  index: i,
                  child: MotionPress(
                    hoverGlow: Theme.of(c).colorScheme.secondary,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(CozyRadius.lg),
                      onTap: () => detail(
                        FashionCatalog.aesthetics.firstWhere(
                          (s) =>
                              s['name'] == FashionCatalog.looks[i]['aesthetic'],
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(CozyRadius.lg),
                            child: AspectRatio(
                              aspectRatio: 1.15,
                              child: Image.asset(
                                'assets/runtime/${(FashionCatalog.looks[i]['image'] as String).replaceAll('.png', '.webp')}',
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            FashionCatalog.looks[i]['title'],
                            style: Theme.of(c).textTheme.headlineMedium,
                          ),
                          Text(FashionCatalog.looks[i]['description']),
                          const SizedBox(height: 6),
                          Text(
                            'AI-generated editorial',
                            style: Theme.of(c).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      const SectionTitle('Explore every direction'),
      TextField(
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'Search aesthetics or essentials',
        ),
        onChanged: (s) => setState(() => query = s.toLowerCase()),
      ),
      const SizedBox(height: 16),
      for (final story in FashionCatalog.aesthetics.where(
        (s) => '${s['name']} ${s['description']} ${s['essentials']}'
            .toLowerCase()
            .contains(query),
      ))
        ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          title: Text(story['name']),
          subtitle: Text(story['description']),
          trailing: const Icon(Icons.north_east),
          onTap: () => detail(story),
        ),
      const Text(
        'Curated styling principles, not live trends or merchant listings.',
      ),
    ],
  );
}
