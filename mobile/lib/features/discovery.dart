import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../design/components.dart';
import 'dialogs.dart';

const aesthetics = [
  (
    'Seoul Minimal',
    'Less noise. More intention.',
    'Build with soft neutrals, relaxed proportions and considered layers. Let one well-chosen texture bring depth.',
    ['shirt', 'trousers', 'sneakers'],
    0xFFE2E9DF,
  ),
  (
    'Quiet Luxury',
    'The art of quiet confidence.',
    'Start with considered basics, simple silhouettes and subtle tonal combinations. Brand names and price do not define this aesthetic.',
    ['sweater', 'trousers', 'loafers'],
    0xFFEDE4D6,
  ),
  (
    'Streetwear',
    'Your city. Your rules.',
    'Explore relaxed silhouettes, practical layers and expressive footwear. A single focal point can keep an oversized look coherent.',
    ['t-shirt', 'jeans', 'sneakers'],
    0xFFE1DDF1,
  ),
  (
    'Vintage',
    'Good stories never go out of style.',
    'Mix a characterful piece with everyday staples. Rewearing, repairing and secondhand discovery bring a personal history to a look.',
    ['shirt', 'jeans', 'jacket'],
    0xFFF0DCCD,
  ),
  (
    'Dark Academia',
    'A little poetry in the everyday.',
    'Try earthy tones, knitwear, structured layers and classic shoes. Adapt layers to the season rather than following a fixed uniform.',
    ['sweater', 'trousers', 'loafers'],
    0xFFDDE0D3,
  ),
  (
    'Coastal',
    'An easy, open-air feeling.',
    'Pair light colors with breathable layers where fabric is known. Relaxed shapes, pale blue and cream make a simple starting palette.',
    ['shirt', 'shorts', 'sandals'],
    0xFFDDEBF3,
  ),
];

class DiscoveryPage extends StatelessWidget {
  final AppController app;
  final VoidCallback openStudio;
  const DiscoveryPage({super.key, required this.app, required this.openStudio});
  @override
  Widget build(BuildContext context) => ListView(
    key: const PageStorageKey('discover-scroll'),
    padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
    children: [
      const Eyebrow('FOLLOW YOUR CURIOSITY'),
      const SizedBox(height: 12),
      Text(
        'A world of\npossibilities.',
        style: Theme.of(context).textTheme.displayLarge,
      ),
      const SizedBox(height: 16),
      const Text(
        'Find a feeling. Make it your own. Original styling notes to inspire what you already wear.',
      ),
      const SizedBox(height: 28),
      LayoutBuilder(
        builder: (context, box) => Wrap(
          spacing: 16,
          runSpacing: 20,
          children: [
            for (var i = 0; i < aesthetics.length; i++)
              SizedBox(
                width: box.maxWidth > 800
                    ? (box.maxWidth - 32) / 3
                    : box.maxWidth > 550
                    ? (box.maxWidth - 16) / 2
                    : box.maxWidth,
                child: InkWell(
                  borderRadius: BorderRadius.circular(28),
                  onTap: () => detail(context, i),
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Color(aesthetics[i].$5),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 220 + (i.isOdd ? 30 : 0),
                          child: LookComposition(
                            app.wardrobe
                                .where(
                                  (g) => aesthetics[i].$4.contains(g.category),
                                )
                                .take(3)
                                .toList(),
                            background: Colors.transparent,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '0${i + 1} / THE STYLE FILES',
                                style: const TextStyle(
                                  fontSize: 9,
                                  letterSpacing: 2,
                                  color: Color(0xFF514657),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                aesthetics[i].$1,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(color: const Color(0xFF302A38)),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                aesthetics[i].$2,
                                style: const TextStyle(
                                  color: Color(0xFF62536C),
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Icon(
                                Icons.north_east,
                                color: Color(0xFF514657),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      Text(
        'Curated styling principles, not live trends. Any illustrated pieces shown are from the current workspace; sample items are labeled in guest mode.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  );
  Future<void> detail(BuildContext context, int index) async {
    final story = aesthetics[index];
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (c) => Scaffold(
          appBar: AppBar(title: Text(story.$1)),
          body: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: SizedBox(
                  height: 350,
                  child: LookComposition(
                    app.wardrobe
                        .where((g) => story.$4.contains(g.category))
                        .take(3)
                        .toList(),
                    background: Color(story.$5),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Eyebrow('A FEELING, NOT A RULE'),
              const SizedBox(height: 12),
              Text(story.$2, style: Theme.of(c).textTheme.headlineLarge),
              const SizedBox(height: 20),
              Text(story.$3),
              const SectionTitle('Start with these essentials'),
              Wrap(
                spacing: 8,
                children: story.$4.map((s) => Chip(label: Text(s))).toList(),
              ),
              const SectionTitle('Find it in your wardrobe'),
              ...app.wardrobe
                  .where((g) => story.$4.contains(g.category) && !g.archived)
                  .map(
                    (g) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(g.name),
                      subtitle: Text('${g.color} ${g.category}'),
                      trailing: IconButton(
                        tooltip: 'Add to canvas',
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () {
                          app.addPiece(g);
                          ScaffoldMessenger.of(c).showSnackBar(
                            const SnackBar(
                              content: Text('Added to your Studio canvas.'),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  Navigator.pop(c);
                  openStudio();
                },
                child: const Text('Explore in Studio'),
              ),
              TextButton(
                onPressed: () async {
                  final styles = app.aesthetics.toSet();
                  final followed = styles.contains(story.$1);
                  followed ? styles.remove(story.$1) : styles.add(story.$1);
                  final success = await app.perform(
                    () => app.preferences(
                      name: app.displayName,
                      styles: styles.toList(),
                      palette: app.colors,
                      lifestyle: app.occasions,
                      silhouettes: app.fits,
                    ),
                  );
                  if (success && c.mounted)
                    await inform(
                      c,
                      followed
                          ? 'Aesthetic unfollowed'
                          : 'A little more inspiration',
                      followed
                          ? 'Removed from your chosen aesthetics.'
                          : 'Added ${story.$1} to your chosen aesthetics.',
                    );
                },
                child: Text(
                  app.aesthetics.contains(story.$1)
                      ? 'Unfollow this aesthetic'
                      : 'Follow this aesthetic',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
