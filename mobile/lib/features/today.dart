import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../design/components.dart';
import 'workflows.dart';
import 'style_finder.dart';
import 'creative_lab.dart';
import 'fashion_search.dart';

class TodayPage extends StatelessWidget {
  final AppController app;
  final ValueChanged<int> navigate;
  const TodayPage({super.key, required this.app, required this.navigate});
  @override
  Widget build(BuildContext context) {
    final palette = app.palette(Theme.of(context).brightness),
        text = Theme.of(context).textTheme;
    return ListView(
      key: const PageStorageKey('today-scroll'),
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 16,
          runSpacing: 8,
          children: [
            Text(
              app.displayName.isEmpty
                  ? 'A fresh day. A fresh perspective.'
                  : 'A little inspiration, ${app.displayName}.',
              style: text.bodySmall,
            ),
            const Eyebrow('THE DAILY EDIT'),
          ],
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: () => openFashionSearch(context, app, () => navigate(2)),
          icon: const Icon(Icons.search),
          label: const Text('Search your fashion universe'),
        ),
        const SizedBox(height: 16),
        Stack(
          children: [
            Positioned.fill(
              child: LayoutBuilder(
                builder: (c, box) => Container(
                  color: const Color(0xFF101014),
                  alignment: Alignment.centerRight,
                  child: Image.asset(
                    'assets/living/editorial-quiet.png',
                    fit: BoxFit.contain,
                    width: box.maxWidth > 800
                        ? box.maxWidth * .6
                        : box.maxWidth,
                    height: double.infinity,
                    cacheWidth: 1200,
                  ),
                ),
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xEE101014), Color(0x22101014)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 520),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Eyebrow(
                      'THE LIVING FASHION EDIT',
                      color: Colors.white,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Fashion\nwithout limits.',
                      style: text.displayLarge?.copyWith(
                        color: Colors.white,
                        fontSize: 54,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Discover yourself through style.',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () => openStyleFinder(context, app),
                      icon: const Icon(Icons.explore_outlined),
                      label: const Text('Find My Style'),
                    ),
                    TextButton(
                      onPressed: () =>
                          generateLooks(context, app, () => navigate(2)),
                      child: const Text(
                        'Build an outfit from my wardrobe →',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'AI-generated editorial · inspiration, not owned items',
                      style: TextStyle(color: Colors.white, fontSize: 10),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (app.guest)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'GUEST EXPLORATION · AI-generated sample garment photographs. Samples are not your personal wardrobe.',
              style: text.bodySmall,
            ),
          ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: palette.ink),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'THE INFINITY EDIT',
                style: TextStyle(
                  color: palette.canvas,
                  fontSize: 10,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'What if you wore it\na different way?',
                style: text.headlineMedium?.copyWith(color: palette.canvas),
              ),
              const SizedBox(height: 12),
              Text(
                'Lock a favorite. Remix the rest. Collect a new point of view.',
                style: TextStyle(color: palette.canvas),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in [
                    (0, 'Fashion Roulette'),
                    (1, 'Aesthetic Fusion'),
                    (2, 'Moodboards'),
                  ])
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.canvas,
                        side: BorderSide(color: palette.canvas),
                      ),
                      onPressed: () => openCreativeLab(
                        context,
                        app,
                        () => navigate(2),
                        section: entry.$1,
                      ),
                      child: Text(entry.$2),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SectionTitle('Your style, in motion'),
        LayoutBuilder(
          builder: (context, box) => Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _Quick(
                'The outfit\nstudio',
                'Your ideas, assembled.',
                Icons.gesture_rounded,
                palette.soft,
                (box.maxWidth - 12) / 2,
                () => navigate(2),
              ),
              _Quick(
                'A second\nopinion',
                'Meet your AI Fit Check.',
                Icons.auto_awesome_outlined,
                palette.dark ? palette.surface : const Color(0xFFDDEEE8),
                (box.maxWidth - 12) / 2,
                () => analyzePhoto(context, app, fit: true),
              ),
            ],
          ),
        ),
        SectionTitle(
          'Your wardrobe, reimagined',
          action: 'View all ↗',
          onTap: () => navigate(1),
        ),
        if (app.wardrobe.isEmpty)
          EmptyState(
            title: 'Your story starts here.',
            body:
                'Add a few pieces you own. We’ll help you see them differently.',
            action: 'Add your first piece',
            onTap: () => editGarment(context, app),
          )
        else
          SizedBox(
            height: 240,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: app.wardrobe.where((g) => !g.archived).take(6).length,
              separatorBuilder: (_, i) => const SizedBox(width: 14),
              itemBuilder: (context, i) {
                final g = app.wardrobe.where((g) => !g.archived).toList()[i];
                return SizedBox(
                  width: 168,
                  child: GarmentCard(
                    g,
                    background: i.isEven
                        ? palette.soft.withValues(alpha: .5)
                        : palette.surface,
                    onTap: () => showGarment(context, app, g),
                  ),
                );
              },
            ),
          ),
        const SectionTitle('A note from the atelier'),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: palette.accent, width: 3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Great style isn’t more.\nIt’s more possibilities.',
                style: text.headlineMedium,
              ),
              const SizedBox(height: 12),
              const Text(
                'Start with one piece you love. Change its companion, add a contrasting texture, and see what happens. You already have a place to begin.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Quick extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  final Color color;
  final double width;
  final VoidCallback action;
  const _Quick(
    this.title,
    this.subtitle,
    this.icon,
    this.color,
    this.width,
    this.action,
  );
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Material(
      color: color,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 24),
                  const Spacer(),
                  const Icon(Icons.north_east, size: 16),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.headlineMedium?.copyWith(fontSize: 25),
              ),
              const SizedBox(height: 6),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    ),
  );
}
