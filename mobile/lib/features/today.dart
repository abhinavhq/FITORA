import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../design/components.dart';
import 'workflows.dart';

class TodayPage extends StatelessWidget {
  final AppController app;
  final ValueChanged<int> navigate;
  const TodayPage({super.key, required this.app, required this.navigate});
  @override
  Widget build(BuildContext context) {
    final palette = app.palette(Theme.of(context).brightness),
        text = Theme.of(context).textTheme;
    final garments = app.wardrobe.where((g) => !g.archived).take(3).toList();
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
        LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth > 680;
            final copy = Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Eyebrow(
                    app.guest
                        ? 'YOUR SAMPLE STYLE WORLD'
                        : 'A WARDROBE OF POSSIBILITIES',
                    color: const Color(0xFF514270),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'A little more\nyou.',
                    style: text.displayLarge?.copyWith(
                      color: const Color(0xFF30233F),
                      fontSize: wide ? 66 : 52,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'New combinations. Unexpected favorites.\nA creative space for your everyday style.',
                    style: TextStyle(
                      color: Color(0xFF62536C),
                      height: 1.6,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () =>
                        generateLooks(context, app, () => navigate(2)),
                    icon: const Icon(Icons.auto_awesome, size: 18),
                    label: const Text('Find my next outfit'),
                  ),
                ],
              ),
            );
            final art = SizedBox(
              height: wide ? 390 : 300,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: LookComposition(
                      garments,
                      background: Colors.transparent,
                    ),
                  ),
                  const Positioned(
                    right: 16,
                    bottom: 14,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color(0xFFECE7F4),
                        borderRadius: BorderRadius.all(Radius.circular(20)),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        child: Text(
                          'a fresh point of view ✧',
                          style: TextStyle(
                            color: Color(0xFF514270),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
            return Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFE6DEFA),
                    Color(0xFFF7E5E6),
                    Color(0xFFFFEBD8),
                  ],
                ),
              ),
              child: wide
                  ? Row(
                      children: [
                        Expanded(child: copy),
                        Expanded(child: art),
                      ],
                    )
                  : Column(children: [copy, art]),
            );
          },
        ),
        if (app.guest)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              'GUEST EXPLORATION · Original garment illustrations. Sample items are not your personal wardrobe.',
              style: text.bodySmall?.copyWith(fontSize: 10, height: 1.5),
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
