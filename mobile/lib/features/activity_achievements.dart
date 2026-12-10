import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../core/cozy_state.dart';
import '../design/components.dart';
import '../design/cozy_illustrations.dart';
import '../design/motion.dart';
import '../design/tokens.dart';

Future<void> openActivityAndStreaks(BuildContext context, AppController app) =>
    Navigator.of(context).push(
      CozyPageRoute<void>(
        builder: (_) => ActivityAndAchievementsPage(app: app),
      ),
    );

class ActivityAndAchievementsPage extends StatefulWidget {
  final AppController app;
  const ActivityAndAchievementsPage({super.key, required this.app});

  @override
  State<ActivityAndAchievementsPage> createState() =>
      _ActivityAndAchievementsPageState();
}

class _ActivityAndAchievementsPageState
    extends State<ActivityAndAchievementsPage> {
  int _burst = 0;

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final scheme = Theme.of(context).colorScheme;
        final unlocked = app.unlockedAchievements;
        return MotionPreferences(
          reduced: app.motionReduced,
          ambient: app.ambientEnabled,
          child: Scaffold(
            appBar: AppBar(title: const Text('Rituals & Activity')),
          body: CozyBackdrop(
            showDust: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
              children: [
                CozyStaggerReveal(
                  index: 0,
                  child: CozyGlassCard(
                    padding: const EdgeInsets.all(22),
                    child: Row(
                      children: [
                        CozyParticleBurst(
                          burstKey: _burst,
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Icon(
                              Icons.local_fire_department_rounded,
                              size: 28,
                              color: scheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Eyebrow('STYLE RITUAL STREAK'),
                              const SizedBox(height: 4),
                              Text(
                                '${app.streakDays} ${app.streakDays == 1 ? 'day' : 'days'} in your atelier',
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${unlocked.length} of ${cozyAchievements.length} keepsake badges earned',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SectionTitle('Keepsake badges'),
                LayoutBuilder(
                  builder: (context, box) {
                    final cols = box.maxWidth > 680 ? 3 : 2;
                    final width = (box.maxWidth - (cols - 1) * 12) / cols;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (var i = 0; i < cozyAchievements.length; i++)
                          SizedBox(
                            width: width,
                            child: CozyStaggerReveal(
                              index: i + 1,
                              child: _AchievementCard(
                                item: cozyAchievements[i],
                                earned: unlocked.contains(
                                  cozyAchievements[i].id,
                                ),
                                onCelebrate: () {
                                  setState(() => _burst++);
                                  showCozyToast(
                                    context,
                                    unlocked.contains(cozyAchievements[i].id)
                                        ? '${cozyAchievements[i].title} unlocked!'
                                        : cozyAchievements[i].description,
                                    success: unlocked.contains(
                                      cozyAchievements[i].id,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SectionTitle('Recent atelier activity'),
                if (app.activityFeed.isEmpty)
                  CozyGlassCard(
                    child: Text(
                      'No activity recorded yet. Favorite a garment, set today’s mood, or save a look in Studio.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  )
                else
                  for (var i = 0; i < app.activityFeed.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: CozyStaggerReveal(
                        index: i,
                        child: CozyGlassCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          borderRadius: CozyRadius.md,
                          child: Row(
                            children: [
                              Icon(
                                _kindIcon(app.activityFeed[i].kind),
                                size: 20,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      app.activityFeed[i].title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      app.activityFeed[i].detail,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                app.activityFeed[i].timeLabel,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
          ),
        );
      },
    );
  }

  IconData _kindIcon(String kind) => switch (kind) {
    'wardrobe' => Icons.checkroom_outlined,
    'studio' => Icons.auto_awesome_outlined,
    'mood' => Icons.wb_twilight_outlined,
    'weather' => Icons.air_outlined,
    'profile' => Icons.person_outline,
    _ => Icons.history_rounded,
  };
}

class _AchievementCard extends StatelessWidget {
  final CozyAchievement item;
  final bool earned;
  final VoidCallback onCelebrate;
  const _AchievementCard({
    required this.item,
    required this.earned,
    required this.onCelebrate,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CozyGlassCard(
      onTap: onCelebrate,
      padding: const EdgeInsets.all(16),
      tint: earned ? scheme.primaryContainer.withValues(alpha: .55) : null,
      child: Opacity(
        opacity: earned ? 1 : .62,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(item.icon, size: 22, color: scheme.primary),
                const Spacer(),
                if (earned)
                  CozyCheckmark(color: scheme.primary, size: 16)
                else
                  Icon(Icons.lock_outline, size: 15, color: scheme.onSurfaceVariant),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              item.title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              item.description,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
