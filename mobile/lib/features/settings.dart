import 'atmosphere_studio.dart';
import 'project_backup.dart';
import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../design/components.dart';
import '../design/cozy_illustrations.dart';
import '../design/motion.dart';
import '../design/tokens.dart';
import 'workflows.dart';

Future<void> openCozySettings(BuildContext context, AppController app) =>
    Navigator.of(
      context,
    ).push(CozyPageRoute<void>(builder: (_) => CozySettingsPage(app: app)));

class CozySettingsPage extends StatelessWidget {
  final AppController app;
  const CozySettingsPage({super.key, required this.app});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: app,
    builder: (context, _) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final palette = app.palette(Theme.of(context).brightness);
      return MotionPreferences(
        reduced: app.motionReduced,
        ambient: app.ambientEnabled,
        child: Scaffold(
          appBar: AppBar(title: const Text('Atmosphere & Settings')),
          body: CozyBackdrop(
            showDust: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.inventory_2_outlined),
                  title: const Text('Project Backup'),
                  subtitle: const Text('Export and review local Magazine, Closet and Signature projects'),
                  onTap: () => openProjectBackup(context, app),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.auto_awesome_outlined),
                  title: const Text('Personalize Atmosphere Studio'),
                  subtitle: const Text(
                    'Typography, ambient scenes, presets and Today shortcuts',
                  ),
                  onTap: () => openAtmosphereStudio(context, app),
                ),
                const Eyebrow('MAKE YOURSELF AT HOME'),
                const SizedBox(height: 10),
                Text(
                  'Cozy controls.',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 20),
                CozyStaggerReveal(
                  index: 0,
                  child: CozyGlassCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        _CozyToggleTile(
                          icon: isDark
                              ? Icons.nights_stay_rounded
                              : Icons.wb_sunny_rounded,
                          title: isDark
                              ? 'Cozy Night mode'
                              : 'Golden Hour day mode',
                          subtitle:
                              'Switch smoothly between warm cream light and deep espresso night.',
                          value: isDark,
                          onChanged: (_) =>
                              app.toggleDayNight(Theme.of(context).brightness),
                        ),
                        const Divider(height: 24),
                        _CozyToggleTile(
                          icon: Icons.blur_on_rounded,
                          title: 'Ambient dust & steam',
                          subtitle:
                              'Gentle floating blobs, sunlight dust motes, and tea steam.',
                          value: app.ambientMotion,
                          onChanged: app.setAmbientMotion,
                        ),
                        const Divider(height: 24),
                        _CozyToggleTile(
                          icon: Icons.accessibility_new_rounded,
                          title: 'Reduced motion',
                          subtitle:
                              'Keep transitions calm, immediate, and free of bounce.',
                          value: app.reduceMotion,
                          onChanged: app.motion,
                        ),
                        const Divider(height: 24),
                        _CozyToggleTile(
                          icon: Icons.cloud_off_rounded,
                          title: 'Offline quiet mode',
                          subtitle:
                              'Preview offline workspace indicator; local edits stay on-device.',
                          value: app.offlineMode,
                          onChanged: app.setOfflineMode,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                CozyStaggerReveal(
                  index: 1,
                  child: CozyGlassCard(
                    onTap: () => showThemeStudio(context, app),
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Icon(Icons.palette_outlined, color: palette.accent),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Theme studio',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              Text(
                                '${palette.name} · ${palettes.length} curated palettes + custom hue',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                CozyStaggerReveal(
                  index: 2,
                  child: CozyGlassCard(
                    onTap: () => showOnboarding(context, app),
                    padding: const EdgeInsets.all(18),
                    child: const Row(
                      children: [
                        Icon(Icons.tune_rounded),
                        SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Style preferences',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              Text('Revisit your consultation steps anytime.'),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right),
                      ],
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

class _CozyToggleTile extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _CozyToggleTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reduced = motionDisabled(context);
    return InkWell(
      borderRadius: BorderRadius.circular(CozyRadius.sm),
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 19, color: scheme.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Semantics(
              toggled: value,
              label: title,
              child: AnimatedContainer(
                duration: reduced ? Duration.zero : MotionTokens.medium,
                curve: MotionTokens.easeOutCubic,
                width: 52,
                height: 30,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: value
                      ? scheme.primary
                      : scheme.primaryContainer.withValues(alpha: .75),
                  borderRadius: BorderRadius.circular(CozyRadius.pill),
                ),
                child: AnimatedAlign(
                  duration: reduced ? Duration.zero : MotionTokens.medium,
                  curve: MotionTokens.easeOutBack,
                  alignment: value
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .12),
                          blurRadius: 6,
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
    );
  }
}
