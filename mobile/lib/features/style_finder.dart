import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../core/fashion_catalog.dart';
import '../core/models.dart';
import '../design/cozy_illustrations.dart';
import '../design/motion.dart';
import '../design/tokens.dart';

Future<void> openStyleFinder(BuildContext context, AppController app) =>
    Navigator.of(context).push(
      CozyPageRoute<void>(builder: (_) => StyleFinderPage(app: app)),
    );

class StyleFinderPage extends StatefulWidget {
  final AppController app;
  const StyleFinderPage({super.key, required this.app});
  @override
  State<StyleFinderPage> createState() => _StyleFinderPageState();
}

class _StyleFinderPageState extends State<StyleFinderPage> {
  int step = 0, lookIndex = 0;
  late Map<String, String> votes;
  late List<String> colors, fits, occasions, saved;
  late bool enabled;
  bool saving = false;
  String? error;
  @override
  void initState() {
    super.initState();
    final old = widget.app.styleChoices ?? const StyleChoices();
    votes = Map.of(old.votes);
    colors = List.of(old.colors);
    fits = List.of(old.fits);
    occasions = List.of(old.occasions);
    saved = List.of(old.savedLooks);
    enabled = old.enabled;
  }

  StyleChoices get choices => StyleChoices(
    votes: votes,
    colors: colors,
    fits: fits,
    occasions: occasions,
    savedLooks: saved,
    enabled: enabled,
  );
  Future<void> save(bool apply) async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.app.saveStyleChoices(choices, apply: apply);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              apply
                  ? 'Style choices applied to your profile.'
                  : 'Style exploration saved.',
            ),
          ),
        );
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted)
        setState(
          () =>
              error = 'Could not save. Your choices are still here; try again.',
        );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget chips(List<String> options, List<String> selected) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: options
        .map(
          (s) => FilterChip(
            avatar: step == 1
                ? CircleAvatar(radius: 9, backgroundColor: garmentColor(s))
                : null,
            label: Text(s),
            selected: selected.contains(s),
            onSelected: (value) =>
                setState(() => value ? selected.add(s) : selected.remove(s)),
          ),
        )
        .toList(),
  );
  @override
  Widget build(BuildContext context) {
    final look = FashionCatalog.looks[lookIndex];
    final scores = choices.scores;
    return MotionPreferences(
      reduced: widget.app.motionReduced,
      ambient: widget.app.ambientEnabled,
      child: Scaffold(
        appBar: AppBar(title: const Text('Find My Style')),
      body: CozyBackdrop(
        showDust: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Row(
                  children: [
                    for (var i = 0; i < 5; i++)
                      AnimatedContainer(
                        duration: motionDisabled(context)
                            ? Duration.zero
                            : MotionTokens.medium,
                        curve: MotionTokens.easeOutBack,
                        margin: const EdgeInsets.only(right: 6),
                        width: step == i ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i <= step
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(CozyRadius.pill),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              Text(
                '0${step + 1} / 05 · YOUR STYLE, YOUR CHOICES',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Text(
                [
                  'What catches your eye?',
                  'Choose your colors.',
                  'Find your silhouette.',
                  'Dress for your life.',
                  'Your emerging Style DNA.',
                ][step],
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 12),
              const Text(
                'No right answers. Explore freely; apply preferences only when you choose.',
              ),
              const SizedBox(height: 24),
              if (step == 0) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(CozyRadius.lg),
                  child: SizedBox(
                    height: 390,
                    child: AnimatedSwitcher(
                      duration: motionDisabled(context)
                          ? Duration.zero
                          : MotionTokens.medium,
                      child: Image.asset(
                        'assets/runtime/${(look['image'] as String).replaceAll('.png', '.webp')}',
                        key: ValueKey(look['id']),
                        semanticLabel:
                            'AI-generated ${look['aesthetic']} styling editorial',
                        cacheWidth: 1000,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                const Text(
                  'AI-generated editorial · styling inspiration',
                  style: TextStyle(fontSize: 11),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(look['title']),
                  subtitle: Text(
                    '${lookIndex + 1} of ${FashionCatalog.looks.length} · ${votes[look['id']] ?? 'Unrated'}',
                  ),
                  trailing: IconButton(
                    tooltip: saved.contains(look['id'])
                        ? 'Remove saved inspiration'
                        : 'Save inspiration',
                    icon: Icon(
                      saved.contains(look['id'])
                          ? Icons.bookmark
                          : Icons.bookmark_outline,
                    ),
                    onPressed: () => setState(
                      () => saved.contains(look['id'])
                          ? saved.remove(look['id'])
                          : saved.add(look['id']),
                    ),
                  ),
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    for (final vote in ['pass', 'skip', 'like'])
                      OutlinedButton(
                        onPressed: () => setState(() {
                          votes[look['id']] = vote;
                          if (lookIndex < FashionCatalog.looks.length - 1) {
                            lookIndex++;
                          } else {
                            step = 1;
                          }
                        }),
                        child: Text(
                          {
                            'pass': 'Pass',
                            'skip': 'Skip',
                            'like': 'Love this',
                          }[vote]!,
                        ),
                      ),
                  ],
                ),
                Wrap(
                  children: [
                    for (var i = 0; i < FashionCatalog.looks.length; i++)
                      TextButton(
                        onPressed: () => setState(() => lookIndex = i),
                        child: Text(
                          '${i + 1}${votes.containsKey(FashionCatalog.looks[i]['id']) ? ' ✓' : ''}',
                        ),
                      ),
                  ],
                ),
              ],
              if (step == 1) chips(FashionCatalog.colors, colors),
              if (step == 2) chips(FashionCatalog.fits, fits),
              if (step == 3) chips(FashionCatalog.occasions, occasions),
              if (step == 4) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Personalize from my choices'),
                  value: enabled,
                  onChanged: (v) => setState(() => enabled = v),
                ),
                if (scores.isEmpty)
                  const Text(
                    'No positive preference signal yet. Like an editorial to begin, or keep exploring without personalization.',
                  ),
                for (final score in scores)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${score.name} · ${score.percentage}'),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(value: score.share),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                Text(
                  '${votes.values.where((v) => v == "like" || v == "pass").length} rated editorials. This small starting sample can change as you explore.',
                ),
                const SizedBox(height: 12),
                const Text(
                  'How it works: Love adds 2 points to the main aesthetic and 1 to each secondary tag. Pass subtracts 1 from each. Skip adds 0. Positive points become preference shares. Colors, fits and occasions are saved separately; they do not inflate these scores.',
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: saving || !enabled || scores.isEmpty
                      ? null
                      : () => save(true),
                  child: const Text('Apply to my profile'),
                ),
                TextButton(
                  onPressed: saving ? null : () => save(false),
                  child: const Text('Save exploration only'),
                ),
                TextButton(
                  onPressed: saving
                      ? null
                      : () async {
                          setState(() => saving = true);
                          try {
                            await widget.app.resetStyleChoices();
                            if (mounted) {
                              setState(() {
                                votes.clear();
                                colors.clear();
                                fits.clear();
                                occasions.clear();
                                saved.clear();
                                step = 0;
                                lookIndex = 0;
                                enabled = true;
                              });
                            }
                          } catch (_) {
                            if (mounted)
                              setState(
                                () => error = 'Could not reset. Try again.',
                              );
                          } finally {
                            if (mounted) setState(() => saving = false);
                          }
                        },
                  child: const Text('Reset exploration'),
                ),
                const Text(
                  'Reset removes exploration data. Preferences already applied to your profile remain editable in Profile.',
                ),
              ],
              if (saving) const LinearProgressIndicator(),
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 24),
              Row(
                children: [
                  if (step > 0)
                    TextButton(
                      onPressed: saving ? null : () => setState(() => step--),
                      child: const Text('Back'),
                    ),
                  const Spacer(),
                  if (step < 4)
                    FilledButton(
                      onPressed: () => setState(() => step++),
                      child: const Text('Continue'),
                    ),
                ],
              ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}
