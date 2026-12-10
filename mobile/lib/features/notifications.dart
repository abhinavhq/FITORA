import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../design/components.dart';
import '../design/cozy_illustrations.dart';
import '../design/motion.dart';
import '../design/tokens.dart';

Future<void> openNotificationsCenter(BuildContext context, AppController app) =>
    Navigator.of(context).push(
      CozyPageRoute<void>(builder: (_) => NotificationsCenterPage(app: app)),
    );

class NotificationsCenterPage extends StatelessWidget {
  final AppController app;
  const NotificationsCenterPage({super.key, required this.app});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: app,
    builder: (context, _) {
      final scheme = Theme.of(context).colorScheme;
      final items = app.notifications;
      return MotionPreferences(
        reduced: app.motionReduced,
        ambient: app.ambientEnabled,
        child: Scaffold(
          appBar: AppBar(
          title: const Text('Quiet updates'),
          actions: [
            if (items.any((n) => !n.read))
              TextButton.icon(
                onPressed: () async {
                  await app.markAllNotificationsRead();
                  if (context.mounted) {
                    showCozyToast(context, 'All caught up.');
                  }
                },
                icon: const Icon(Icons.done_all_rounded, size: 18),
                label: const Text('Mark read'),
              ),
          ],
        ),
        body: CozyBackdrop(
          showDust: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
            children: [
              const Eyebrow('NOTIFICATIONS CENTER'),
              const SizedBox(height: 10),
              Text(
                'Gentle notes from your atelier.',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 6),
              Text(
                'Swipe a card sideways to tuck it away.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 22),
              if (items.isEmpty)
                EmptyState(
                  title: 'A quiet evening.',
                  body:
                      'No new updates right now. Save a look or set today’s mood to see notes here.',
                  action: 'Back to Today',
                  onTap: () => Navigator.pop(context),
                  icon: Icons.notifications_none_rounded,
                )
              else
                for (var i = 0; i < items.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: CozyStaggerReveal(
                      key: ValueKey(items[i].id),
                      index: i,
                      child: CozySwipeDismiss(
                        onDismissed: () async {
                          await app.dismissNotification(items[i].id);
                          if (context.mounted) {
                            showCozyToast(
                              context,
                              'Notification tucked away.',
                            );
                          }
                        },
                        child: CozyGlassCard(
                          padding: const EdgeInsets.all(18),
                          borderRadius: CozyRadius.lg,
                          tint: items[i].read
                              ? scheme.surface
                              : scheme.primaryContainer.withValues(alpha: .55),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: scheme.primary.withValues(alpha: .12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  items[i].read
                                      ? Icons.mark_email_read_outlined
                                      : Icons.auto_awesome_outlined,
                                  size: 19,
                                  color: scheme.primary,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Eyebrow(items[i].category),
                                        const Spacer(),
                                        Text(
                                          items[i].timeLabel,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      items[i].title,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(items[i].body),
                                  ],
                                ),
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
        ),
      );
    },
  );
}
