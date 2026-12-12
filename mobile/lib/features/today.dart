import '../core/atmosphere.dart';
import 'create_hub.dart';
import 'everyday.dart';
import 'fashion_dna.dart';
import 'stylist.dart';
import 'planner.dart';
import 'trend_radar.dart';
import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../core/cozy_state.dart';
import '../design/components.dart';
import '../design/motion.dart';
import '../design/tokens.dart';
import 'activity_achievements.dart';
import 'creative_lab.dart';
import 'fashion_search.dart';
import 'style_finder.dart';
import 'workflows.dart';

class TodayPage extends StatefulWidget {
  final AppController app;
  final ValueChanged<int> navigate;
  const TodayPage({super.key, required this.app, required this.navigate});

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  final scroll = ScrollController();
  int moodBurst = 0;

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void shortcut(String feature) {
    final app = widget.app;
    switch (feature) {
      case 'stylist':
        openStylist(context, app, () => widget.navigate(2));
      case 'dna':
        openFashionDna(context, app);
      case 'create':
        openCreateHub(context, app, () => widget.navigate(2));
      case 'everyday':
        openEveryday(context, app, () => widget.navigate(2));
      case 'planner':
        openPlanner(context, app);
      case 'trends':
        openTrendRadar(context, app, () => widget.navigate(2));
      case 'search':
        openFashionSearch(context, app, () => widget.navigate(2));
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Soft morning light';
    if (hour < 16) return 'Warm afternoon calm';
    if (hour < 20) return 'Golden hour at home';
    return 'Quiet evening glow';
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final palette = app.palette(Theme.of(context).brightness);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final currentMood = cozyMoods.firstWhere(
      (m) => m.name == app.dailyMood,
      orElse: () => cozyMoods.first,
    );
    final weatherIndex = cozyWeatherPresets.indexWhere(
      (w) => w.label == app.weatherLabel,
    );
    final currentWeather =
        cozyWeatherPresets[weatherIndex < 0 ? 0 : weatherIndex];

    return ListView(
      controller: scroll,
      key: const PageStorageKey('today-scroll'),
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 112),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final feature in app.effectiveAtmosphere.shortcuts)
              TextButton(
                onPressed: () => shortcut(feature),
                child: Text(featureNames[feature]!),
              ),
          ],
        ),
        CozyStaggerReveal(
          index: 0,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Eyebrow('THE DAILY EDIT'),
                    const SizedBox(height: 6),
                    Text(
                      app.displayName.isEmpty
                          ? '${_greeting()}.'
                          : '${_greeting()}, ${app.displayName}.',
                      style: CozyTypography.scriptAccent(
                        context,
                        color: palette.ink,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              MotionPress(
                child: ActionChip(
                  avatar: Icon(
                    isDark
                        ? Icons.wb_sunny_outlined
                        : Icons.nights_stay_outlined,
                    size: 16,
                  ),
                  label: Text(isDark ? 'Day' : 'Night'),
                  onPressed: () =>
                      app.toggleDayNight(Theme.of(context).brightness),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        CozyStaggerReveal(
          index: 1,
          child: MotionPress(
            hoverGlow: scheme.secondary,
            borderRadius: CozyRadius.md,
            child: OutlinedButton.icon(
              onPressed: () =>
                  openFashionSearch(context, app, () => widget.navigate(2)),
              icon: const Icon(Icons.search),
              label: const Text('Search your fashion universe'),
            ),
          ),
        ),
        const SizedBox(height: 16),
        CozyStaggerReveal(
          index: 2,
          child: LayoutBuilder(
            builder: (context, box) {
              final twoCol = box.maxWidth > 680;
              final moodCard = CozyParticleBurst(
                burstKey: moodBurst,
                child: CozyGlassCard(
                  padding: const EdgeInsets.all(18),
                  tint: scheme.primaryContainer.withValues(alpha: .55),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            currentMood.icon,
                            size: 20,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(child: Eyebrow('DAILY MOOD')),
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => openActivityAndStreaks(context, app),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              child: Text(
                                '${app.streakDays}d ritual',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.primary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      AnimatedSwitcher(
                        duration: app.motionReduced
                            ? Duration.zero
                            : MotionTokens.medium,
                        child: Column(
                          key: ValueKey(currentMood.name),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(currentMood.name, style: text.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              '${currentMood.cue} · ${currentMood.suggestion}',
                              style: text.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final mood in cozyMoods)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(
                                    mood.name,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  selected: mood.name == app.dailyMood,
                                  onSelected: (_) async {
                                    setState(() => moodBurst++);
                                    await app.setDailyMood(mood.name);
                                    if (context.mounted) {
                                      showCozyToast(
                                        context,
                                        'Mood set to ${mood.name}.',
                                      );
                                    }
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );

              final weatherCard = CozyGlassCard(
                padding: const EdgeInsets.all(18),
                onTap: () async {
                  final nextIndex =
                      (weatherIndex + 1) % cozyWeatherPresets.length;
                  await app.setWeatherLabel(
                    cozyWeatherPresets[nextIndex].label,
                  );
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          currentWeather.icon,
                          size: 20,
                          color: scheme.secondary,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(child: Eyebrow('LAYERING PRESET')),
                        Text(
                          'Example ${currentWeather.temperature}',
                          style: text.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    AnimatedSwitcher(
                      duration: app.motionReduced
                          ? Duration.zero
                          : MotionTokens.medium,
                      child: Column(
                        key: ValueKey(currentWeather.label),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(currentWeather.label, style: text.titleMedium),
                          const SizedBox(height: 2),
                          Text(
                            '${currentWeather.layerCue} · tap to switch cue',
                            style: text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );

              if (twoCol) {
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 3, child: moodCard),
                      const SizedBox(width: 12),
                      Expanded(flex: 2, child: weatherCard),
                    ],
                  ),
                );
              }
              return Column(
                children: [moodCard, const SizedBox(height: 12), weatherCard],
              );
            },
          ),
        ),
        const SizedBox(height: 18),
        CozyStaggerReveal(
          index: 3,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(CozyRadius.xl),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CozyParallaxHeader(
                    controller: scroll,
                    child: LayoutBuilder(
                      builder: (c, box) => Container(
                        color: const Color(0xFF191311),
                        alignment: Alignment.centerRight,
                        child: Image.asset(
                          'assets/runtime/editorial-quiet.webp',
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
                ),
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xEE181210), Color(0x28181210)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 490),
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
                        const SizedBox(height: 18),
                        Text(
                          'Fashion\nwithout limits.',
                          style: text.displayLarge?.copyWith(
                            color: Colors.white,
                            fontSize: 52,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Discover yourself through style.',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                        const SizedBox(height: 22),
                        MotionPress(
                          child: FilledButton.icon(
                            onPressed: () => openStyleFinder(context, app),
                            icon: const Icon(Icons.explore_outlined),
                            label: const Text('Find My Style'),
                          ),
                        ),
                        TextButton(
                          onPressed: () => generateLooks(
                            context,
                            app,
                            () => widget.navigate(2),
                          ),
                          child: const Text(
                            'Build an outfit from my wardrobe →',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                        const SizedBox(height: 10),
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
          ),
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
        CozyStaggerReveal(
          index: 4,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: palette.ink,
              borderRadius: BorderRadius.circular(CozyRadius.xl),
              boxShadow: palette.cozyShadow,
            ),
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
                const SizedBox(height: 14),
                Text(
                  'What if you wore it\na different way?',
                  style: text.headlineMedium?.copyWith(color: palette.canvas),
                ),
                const SizedBox(height: 10),
                Text(
                  'Lock a favorite. Remix the rest. Collect a new point of view.',
                  style: TextStyle(color: palette.canvas),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in const [
                      (0, 'Fashion Roulette'),
                      (1, 'Aesthetic Fusion'),
                      (2, 'Moodboards'),
                    ])
                      MotionPress(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: palette.canvas,
                            side: BorderSide(color: palette.canvas),
                          ),
                          onPressed: () => openCreativeLab(
                            context,
                            app,
                            () => widget.navigate(2),
                            section: entry.$1,
                          ),
                          child: Text(entry.$2),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => openPlanner(context, app),
              icon: const Icon(Icons.calendar_month_outlined),
              label: const Text('Planner & wear insights'),
            ),
            OutlinedButton.icon(
              onPressed: () =>
                  openTrendRadar(context, app, () => widget.navigate(2)),
              icon: const Icon(Icons.explore_outlined),
              label: const Text('Trend Radar · 2027'),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            TextButton.icon(
              onPressed: () =>
                  openCreateHub(context, app, () => widget.navigate(2)),
              icon: const Icon(Icons.draw_outlined),
              label: const Text('Create hub'),
            ),
            TextButton.icon(
              onPressed: () =>
                  openEveryday(context, app, () => widget.navigate(2)),
              icon: const Icon(Icons.inventory_2_outlined),
              label: const Text('Everyday wardrobe'),
            ),
          ],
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
                () => widget.navigate(2),
              ),
              _Quick(
                'A second\nopinion',
                'Meet your AI Fit Check.',
                Icons.auto_awesome_outlined,
                palette.dark ? palette.surface : CozyPaletteColors.sageSoft,
                (box.maxWidth - 12) / 2,
                () => analyzePhoto(context, app, fit: true),
              ),
            ],
          ),
        ),
        SectionTitle(
          'Your wardrobe, reimagined',
          action: 'View all ↗',
          onTap: () => widget.navigate(1),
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
                  child: CozyStaggerReveal(
                    index: i,
                    child: GarmentCard(
                      g,
                      background: i.isEven
                          ? palette.soft.withValues(alpha: .55)
                          : palette.surface,
                      onTap: () => showGarment(context, app, g),
                    ),
                  ),
                );
              },
            ),
          ),
        const SectionTitle('A note from the atelier'),
        CozyGlassCard(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.only(left: 16),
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
    child: MotionPress(
      hoverGlow: Theme.of(context).colorScheme.secondary,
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
    ),
  );
}
