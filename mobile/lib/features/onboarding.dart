import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../core/models.dart';
import '../design/components.dart';

Future<void> showOnboarding(BuildContext context, AppController app) =>
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => _Onboarding(app: app)));

class _Onboarding extends StatefulWidget {
  final AppController app;
  const _Onboarding({required this.app});
  @override
  State<_Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<_Onboarding> {
  int step = 0;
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
    children: options
        .map(
          (s) => FilterChip(
            label: Text(s),
            selected: selected.contains(s),
            onSelected: (v) => setState(() {
              v ? selected.add(s) : selected.remove(s);
            }),
          ),
        )
        .toList(),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('A little more you'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Skip'),
        ),
      ],
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          LinearProgressIndicator(value: (step + 1) / 5, minHeight: 3),
          const SizedBox(height: 30),
          Eyebrow('YOUR STYLE CONSULTATION · ${step + 1} / 5'),
          const SizedBox(height: 20),
          if (step == 0) ...[
            Text(
              'What feels\nlike you?',
              style: Theme.of(context).textTheme.displayLarge,
            ),
            const SizedBox(height: 20),
            const Text(
              'Pick a few directions. You don’t have to fit into just one.',
            ),
            const SizedBox(height: 24),
            TextField(
              controller: name,
              maxLength: 80,
              decoration: const InputDecoration(
                labelText: 'What should we call you? (optional)',
              ),
            ),
            const SizedBox(height: 20),
            choices([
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
            Wrap(
              spacing: 14,
              runSpacing: 18,
              children:
                  [
                        'cream',
                        'black',
                        'blue',
                        'navy',
                        'lavender',
                        'pink',
                        'sage',
                        'brown',
                        'grey',
                      ]
                      .map(
                        (s) => Semantics(
                          selected: colors.contains(s),
                          button: true,
                          label: s,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => setState(() {
                              colors.contains(s)
                                  ? colors.remove(s)
                                  : colors.add(s);
                            }),
                            child: SizedBox(
                              width: 82,
                              child: Column(
                                children: [
                                  Container(
                                    width: 64,
                                    height: 64,
                                    decoration: BoxDecoration(
                                      color: garmentColor(s),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: colors.contains(s)
                                            ? Theme.of(
                                                context,
                                              ).colorScheme.primary
                                            : Colors.transparent,
                                        width: 3,
                                      ),
                                    ),
                                    child: colors.contains(s)
                                        ? Icon(
                                            Icons.check,
                                            color:
                                                garmentColor(
                                                      s,
                                                    ).computeLuminance() >
                                                    .4
                                                ? Colors.black
                                                : Colors.white,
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
                      )
                      .toList(),
            ),
          ],
          if (step == 2) ...[
            Text(
              'Dress for\nyour everyday.',
              style: Theme.of(context).textTheme.displayLarge,
            ),
            const SizedBox(height: 24),
            choices([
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
            choices([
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
            const SizedBox(height: 16),
            const Text(
              'This is a reflection of your selections, not a permanent label. You can change or reset it whenever you like.',
            ),
          ],
          const SizedBox(height: 40),
          Row(
            children: [
              if (step > 0)
                TextButton(
                  onPressed: () => setState(() => step--),
                  child: const Text('Back'),
                ),
              const Spacer(),
              FilledButton(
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
                        if (success && context.mounted)
                          Navigator.pop(context);
                        else if (context.mounted)
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                widget.app.error ??
                                    'Could not save preferences.',
                              ),
                            ),
                          );
                      },
                child: Text(step == 4 ? 'Make it my world' : 'Continue'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
