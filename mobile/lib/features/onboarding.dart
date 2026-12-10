import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../core/models.dart';
import '../design/components.dart';
import '../design/cozy_illustrations.dart';
import '../design/motion.dart';
import '../design/tokens.dart';

Future<void> showOnboarding(BuildContext context, AppController app) =>
    Navigator.of(context).push(
      CozyPageRoute<void>(builder: (_) => _Onboarding(app: app)),
    );

class _Onboarding extends StatefulWidget {
  final AppController app;
  const _Onboarding({required this.app});
  @override
  State<_Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<_Onboarding> {
  int step = 0;
  int _burst = 0;
  late final name = TextEditingController(text: widget.app.displayName);
  late final styles = widget.app.aesthetics.toSet(),
      colors = widget.app.colors.toSet(),
      occasions = widget.app.occasions.toSet(),
      fits = widget.app.fits.toSet();

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Widget choices(List<String> options, Set<String> selected) => Wrap(
    spacing: 10,
    runSpacing: 12,
    children: [
      for (var i = 0; i < options.length; i++)
        CozyStaggerReveal(
          index: i,
          stepDelay: const Duration(milliseconds: 30),
          child: FilterChip(
            label: Text(options[i]),
            selected: selected.contains(options[i]),
            onSelected: (v) => setState(() {
              v ? selected.add(options[i]) : selected.remove(options[i]);
            }),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reduced = motionDisabled(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('A little more you'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Skip'),
          ),
        ],
      ),
      body: CozyBackdrop(
        showDust: false,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Row(
                children: [
                  for (var i = 0; i < 5; i++)
                    AnimatedContainer(
                      duration: reduced ? Duration.zero : MotionTokens.medium,
                      curve: MotionTokens.easeOutBack,
                      margin: const EdgeInsets.only(right: 8),
                      width: step == i ? 28 : 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: i <= step
                            ? scheme.primary
                            : scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(CozyRadius.pill),
                      ),
                    ),
                  const Spacer(),
                  CozyCornerScene(
                    size: 68,
                    focused: true,
                    valid: styles.isNotEmpty || colors.isNotEmpty,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Eyebrow('YOUR STYLE CONSULTATION · ${step + 1} / 5'),
              const SizedBox(height: 16),
              AnimatedSwitcher(
                duration: reduced ? Duration.zero : MotionTokens.medium,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0.04, 0),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                child: Column(
                  key: ValueKey(step),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (step == 0) ...[
                      Text(
                        'What feels\nlike you?',
                        style: Theme.of(context).textTheme.displayLarge,
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Pick a few directions. You don’t have to fit into just one.',
                      ),
                      const SizedBox(height: 22),
                      TextField(
                        controller: name,
                        maxLength: 80,
                        decoration: const InputDecoration(
                          labelText: 'What should we call you? (optional)',
                        ),
                      ),
                      const SizedBox(height: 18),
                      choices(const [
                        'Minimalism',
                        'Streetwear',
                        'Quiet Luxury',
                        'Vintage',
                        'Korean Fashion',
                        'Dark Academia',
                        'Workwear',
                        'Coastal',
                      ], styles),
                    ],
                    if (step == 1) ...[
                      Text(
                        'Your color\nworld.',
                        style: Theme.of(context).textTheme.displayLarge,
                      ),
                      const SizedBox(height: 24),
                      CozyParticleBurst(
                        burstKey: _burst,
                        child: Wrap(
                          spacing: 14,
                          runSpacing: 18,
                          children: const [
                            'cream',
                            'black',
                            'blue',
                            'navy',
                            'lavender',
                            'pink',
                            'sage',
                            'brown',
                            'grey',
                          ].map((s) {
                            final selected = colors.contains(s);
                            return Semantics(
                              selected: selected,
                              button: true,
                              label: s,
                              child: MotionPress(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: () => setState(() {
                                    if (selected) {
                                      colors.remove(s);
                                    } else {
                                      colors.add(s);
                                      _burst++;
                                    }
                                  }),
                                  child: SizedBox(
                                    width: 82,
                                    child: Column(
                                      children: [
                                        AnimatedContainer(
                                          duration: reduced
                                              ? Duration.zero
                                              : MotionTokens.fast,
                                          curve: MotionTokens.easeOutBack,
                                          width: 64,
                                          height: 64,
                                          decoration: BoxDecoration(
                                            color: garmentColor(s),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            border: Border.all(
                                              color: selected
                                                  ? scheme.primary
                                                  : Colors.transparent,
                                              width: 3,
                                            ),
                                          ),
                                          child: selected
                                              ? Center(
                                                  child: CozyCheckmark(
                                                    color: accentForeground(
                                                      garmentColor(s),
                                                    ),
                                                    size: 22,
                                                  ),
                                                )
                                              : null,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(s),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                    if (step == 2) ...[
                      Text(
                        'Dress for\nyour everyday.',
                        style: Theme.of(context).textTheme.displayLarge,
                      ),
                      const SizedBox(height: 24),
                      choices(const [
                        'College',
                        'Work',
                        'Casual',
                        'Dates',
                        'Parties',
                        'Travel',
                        'Formal events',
                        'Everyday wear',
                      ], occasions),
                    ],
                    if (step == 3) ...[
                      Text(
                        'How do you\nlike it to feel?',
                        style: Theme.of(context).textTheme.displayLarge,
                      ),
                      const SizedBox(height: 24),
                      choices(const [
                        'Oversized',
                        'Relaxed',
                        'Regular',
                        'Slim',
                        'Tailored',
                        'Layered',
                        'Minimal',
                      ], fits),
                    ],
                    if (step == 4) ...[
                      Text(
                        'An evolving\npoint of view.',
                        style: Theme.of(context).textTheme.displayLarge,
                      ),
                      const SizedBox(height: 24),
                      CozyGlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              styles.isEmpty
                                  ? 'Your style is an open canvas.'
                                  : styles.join(' · '),
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              colors.isEmpty
                                  ? 'Every color is a possibility.'
                                  : 'Your chosen palette: ${colors.join(', ')}.',
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'This is a reflection of your selections, not a permanent label. You can change or reset it whenever you like.',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 36),
              Row(
                children: [
                  if (step > 0)
                    TextButton(
                      onPressed: () => setState(() => step--),
                      child: const Text('Back'),
                    ),
                  const Spacer(),
                  MotionPress(
                    child: FilledButton(
                      onPressed: widget.app.busy
                          ? null
                          : () async {
                              if (step < 4) {
                                setState(() => step++);
                                return;
                              }
                              final success = await widget.app.perform(
                                () => widget.app.preferences(
                                  name: name.text.trim(),
                                  styles: styles.toList(),
                                  palette: colors.toList(),
                                  lifestyle: occasions.toList(),
                                  silhouettes: fits.toList(),
                                ),
                              );
                              if (success && context.mounted) {
                                showCozyToast(
                                  context,
                                  'Style preferences saved.',
                                );
                                Navigator.pop(context);
                              }
                            },
                      child: Text(step < 4 ? 'Continue' : 'Save my style'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
