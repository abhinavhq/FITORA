import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../design/motion.dart';
import '../design/tokens.dart';

Future<void> showThemeStudio(BuildContext context, AppController app) async {
  var selected = app.themeName, system = app.systemTheme, applied = false;
  final originalAccent = app.customAccent;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => StatefulBuilder(
      builder: (c, update) => SizedBox(
        height: MediaQuery.sizeOf(c).height * .84,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Set the mood.', style: Theme.of(c).textTheme.headlineLarge),
              const SizedBox(height: 8),
              const Text(
                'A whole new world, in your colors. Preview it everywhere.',
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.wb_sunny_outlined, size: 16),
                    label: const Text('Golden Hour'),
                    onPressed: () {
                      update(() {
                        selected = 'Golden Hour';
                        system = false;
                      });
                      app.preview('Golden Hour');
                    },
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.nights_stay_outlined, size: 16),
                    label: const Text('Cozy Night'),
                    onPressed: () {
                      update(() {
                        selected = 'Cozy Night';
                        system = false;
                      });
                      app.preview('Cozy Night');
                    },
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Follow my device'),
                value: system,
                onChanged: (v) => update(() => system = v),
              ),
              Expanded(
                child: ListView(
                  children: [
                    for (final palette in [
                      ...palettes,
                      customPalette(app.customAccent),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: MotionPress(
                          child: Material(
                            color: palette.canvas,
                            borderRadius: BorderRadius.circular(18),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () {
                                update(() {
                                  selected = palette.name;
                                  system = false;
                                });
                                app.preview(palette.name);
                              },
                              child: AnimatedContainer(
                                duration: MotionTokens.fast,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    width: selected == palette.name ? 2 : 1,
                                    color: selected == palette.name
                                        ? palette.accent
                                        : palette.muted.withValues(alpha: .2),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: palette.accent,
                                      radius: 18,
                                      child: selected == palette.name
                                          ? CozyCheckmark(
                                              color: accentForeground(
                                                palette.accent,
                                              ),
                                              size: 18,
                                            )
                                          : null,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            palette.name,
                                            style: TextStyle(
                                              color: palette.ink,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            palette.mood,
                                            style: TextStyle(
                                              color: palette.muted,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      width: 22,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color: palette.soft,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Container(
                                      width: 22,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color: palette.secondary,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    const Text('Personal accent hue'),
                    Slider(
                      value: HSLColor.fromColor(app.customAccent).hue,
                      min: 0,
                      max: 360,
                      onChanged: (v) {
                        update(() {
                          app.customAccent = HSLColor.fromAHSL(
                            1,
                            v,
                            .55,
                            .47,
                          ).toColor();
                          selected = 'Personal Atelier';
                          system = false;
                        });
                        app.preview(selected);
                      },
                    ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(c),
                        child: const Text('Cancel preview'),
                      ),
                      const Spacer(),
                      FilledButton(
                        onPressed: () async {
                          await app.applyTheme(selected, system: system);
                          applied = true;
                          if (c.mounted) {
                            showCozyToast(context, 'Applied $selected.');
                            Navigator.pop(c);
                          }
                        },
                        child: const Text('Make it mine'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  if (!applied) {
    app.customAccent = originalAccent;
    app.preview(null);
  }
}
