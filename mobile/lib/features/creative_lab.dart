import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../core/creative.dart';
import '../core/fashion_catalog.dart';
import '../design/components.dart';
import '../design/cozy_illustrations.dart';
import '../design/motion.dart';
import '../design/tokens.dart';
import 'dialogs.dart';
import 'moodboards.dart';

Future<void> openCreativeLab(
  BuildContext context,
  AppController app,
  VoidCallback openStudio, {
  int section = 0,
  List<String> initialStyles = const [],
  List<String> initialColors = const [],
}) => Navigator.of(context).push(
  CozyPageRoute<void>(
    builder: (_) => CreativeLab(
      app: app,
      openStudio: openStudio,
      section: section,
      initialStyles: initialStyles,
      initialColors: initialColors,
    ),
  ),
);

class CreativeLab extends StatefulWidget {
  final AppController app;
  final VoidCallback openStudio;
  final int section;
  final List<String> initialStyles, initialColors;
  const CreativeLab({
    super.key,
    required this.app,
    required this.openStudio,
    this.section = 0,
    this.initialStyles = const [],
    this.initialColors = const [],
  });
  @override
  State<CreativeLab> createState() => _CreativeLabState();
}

class _CreativeLabState extends State<CreativeLab> {
  late int section;
  int seed = 0;
  double creativity = .5;
  String occasion = 'casual', mode = 'Roulette';
  List<String> styles = [], colors = [];
  final Set<String> locked = {};
  CreativeLook? result;
  String? error;
  bool busy = false;
  AppController get app => widget.app;
  @override
  void initState() {
    super.initState();
    section = widget.section;
    styles = List.of(widget.initialStyles);
    colors = List.of(widget.initialColors);
    generate();
  }

  void generate() {
    try {
      final previous = result?.ids ?? app.pieces.map((p) => p.itemId).toList();
      result = experiment(
        app.readyWardrobe,
        locked: locked,
        styles: styles,
        preferredColors: colors,
        occasion: occasion,
        creativity: creativity,
        seed: seed++,
        previous: previous,
      );
      error = result == null
          ? 'Use a ready-to-wear top, bottom and footwear, or a one-piece and footwear. Laundry, drying, repair and archived pieces are excluded; check your locks too.'
          : null;
    } on StateError catch (e) {
      result = null;
      error = e.message;
    }
  }

  Future<void> openResult() async {
    final look = result;
    if (look == null) return;
    final scope = app.workspace;
    final readyIds = app.readyWardrobe.map((g) => g.id).toSet();
    if (look.ids.any((id) => !readyIds.contains(id))) {
      setState(() {
        result = null;
        error =
            'A garment is no longer ready to wear. Generate a fresh combination.';
      });
      return;
    }
    if (app.pieces.isNotEmpty &&
        !await confirm(
          context,
          'Open this experiment in Studio?',
          'Your previous arrangement remains available through Undo.',
        ))
      return;
    if (!mounted) return;
    final currentIds = app.readyWardrobe.map((g) => g.id).toSet();
    if (scope != app.workspace ||
        look.ids.any((id) => !currentIds.contains(id))) {
      setState(() {
        result = null;
        error =
            'The workspace or garment availability changed. Generate a fresh combination.';
      });
      return;
    }
    app.arrange(look.ids);
    app.draftName = styles.isEmpty
        ? 'My fashion experiment'
        : styles.join(' + ');
    app.changed();
    Navigator.pop(context);
    widget.openStudio();
  }

  Future<void> fusion() async {
    final name = TextEditingController();
    final selected = <String>[];
    String? issue;
    String filter = "";
    final route = DialogRoute<StyleFusion>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, update) => AlertDialog(
          title: const Text('Create an aesthetic fusion'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: name,
                    maxLength: 80,
                    decoration: const InputDecoration(
                      labelText: 'Name your hybrid style',
                    ),
                  ),
                  const Text(
                    'Choose two or three directions. Category matches guide experiments; no garment appearance is altered.',
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Find an aesthetic',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (s) => update(() => filter = s.toLowerCase()),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final a in FashionCatalog.aesthetics.where(
                        (a) => (a['name'] as String).toLowerCase().contains(
                          filter,
                        ),
                      ))
                        FilterChip(
                          label: Text(a['name']),
                          selected: selected.contains(a['name']),
                          onSelected: (v) => update(() {
                            if (v && selected.length < 3) {
                              selected.add(a['name']);
                            } else if (!v) {
                              selected.remove(a['name']);
                            }
                          }),
                        ),
                    ],
                  ),
                  if (issue != null) Text(issue!),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (name.text.trim().isEmpty || selected.length < 2) {
                  update(
                    () => issue = 'Name your fusion and choose 2–3 styles.',
                  );
                  return;
                }
                Navigator.pop(
                  c,
                  StyleFusion(
                    'fusion-${DateTime.now().microsecondsSinceEpoch}',
                    name.text.trim(),
                    selected,
                  ),
                );
              },
              child: const Text('Save fusion'),
            ),
          ],
        ),
      ),
    );
    final value = await Navigator.of(context).push(route);
    await route.completed;
    name.dispose();
    if (!mounted) return;
    if (value == null) return;
    setState(() => busy = true);
    try {
      if (app.creative.fusions.length >= 20)
        throw StateError('Save up to 20 fusions. Remove one to make room.');
      await app.saveCreative(
        app.creative.copy(fusions: [...app.creative.fusions, value]),
      );
    } catch (e) {
      if (mounted)
        setState(
          () => error = e is StateError
              ? e.message
              : 'Could not save your fusion. Try again.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => MotionPreferences(
    reduced: app.motionReduced,
    ambient: app.ambientEnabled,
    child: Scaffold(
      appBar: AppBar(title: const Text('The Experiment Lab')),
      body: CozyBackdrop(
        showDust: false,
        child: AnimatedBuilder(
          animation: app,
          builder: (c, _) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Eyebrow('DISCOVER. CREATE. EXPERIMENT. EXPRESS.'),
              const SizedBox(height: 14),
              Text(
                'A different side of you.',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 12),
              Text(
                app.guest
                    ? 'Working with your sample workspace. Rule-based experiments, no AI calls or purchases.'
                    : 'Working with your loaded wardrobe. Rule-based experiments, no AI calls or purchases.',
              ),
              const SizedBox(height: 20),
              Text(
                '${app.readyWardrobe.length} ready to style · Laundry, drying, repair and archived pieces stay out of suggestions.',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (var i = 0; i < 3; i++)
                    ChoiceChip(
                      label: Text(
                        ['Play & remix', 'Aesthetic fusions', 'Moodboards'][i],
                      ),
                      selected: section == i,
                      onSelected: (_) => setState(() {
                        section = i;
                        error = null;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              if (section == 0) ...[
                Wrap(
                  spacing: 8,
                  children: [
                    for (final name in ['Roulette', 'Style Remix'])
                      ChoiceChip(
                        label: Text(name),
                        selected: mode == name,
                        onSelected: (_) => setState(() => mode = name),
                      ),
                  ],
                ),
                if (mode == 'Style Remix') ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Use your Studio look as a starting point, then change the occasion or aesthetic. Only real replacements in your wardrobe can be suggested.',
                  ),
                  TextButton.icon(
                    onPressed: app.pieces.isEmpty
                        ? null
                        : () => setState(() {
                            locked.clear();
                            final ids = app.pieces
                                .map((p) => p.itemId)
                                .toList();
                            result = CreativeLook(
                              app.readyWardrobe
                                  .where(
                                    (g) => ids.contains(g.id) && !g.archived,
                                  )
                                  .toList(),
                              'Ready-to-wear pieces from your Studio. Unavailable pieces are excluded. Choose a direction and remix.',
                            );
                            error = result!.garments.isEmpty
                                ? 'No current Studio pieces are ready to wear. Update care status or generate another combination.'
                                : null;
                            if (error != null) result = null;
                          }),
                    icon: const Icon(Icons.layers_outlined),
                    label: const Text('Use current Studio look'),
                  ),
                ],
                const SizedBox(height: 16),
                if (result != null) ...[
                  const SizedBox(height: 24),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(CozyRadius.lg),
                    child: SizedBox(
                      height: 340,
                      child: AnimatedSwitcher(
                        duration: motionDisabled(context)
                            ? Duration.zero
                            : MotionTokens.medium,
                        child: LookComposition(
                          result!.garments,
                          key: ValueKey(result!.ids.join('-')),
                          background: app
                              .palette(Theme.of(context).brightness)
                              .soft,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Lock a piece to keep it in the next combination.',
                  ),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final g in result!.garments)
                        FilterChip(
                          label: Text(g.name),
                          avatar: Icon(
                            locked.contains(g.id)
                                ? Icons.lock
                                : Icons.lock_open,
                            size: 16,
                          ),
                          selected: locked.contains(g.id),
                          onSelected: (v) => setState(
                            () => v ? locked.add(g.id) : locked.remove(g.id),
                          ),
                        ),
                    ],
                  ),
                  if (locked.isNotEmpty)
                    TextButton(
                      onPressed: () => setState(locked.clear),
                      child: const Text('Unlock all'),
                    ),
                  const SizedBox(height: 12),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text('Why this combination'),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(result!.explanation),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: openResult,
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Open in Studio'),
                  ),
                ],
                FilledButton.icon(
                  onPressed: () => setState(generate),
                  icon: const Icon(Icons.shuffle),
                  label: Text(
                    mode == 'Roulette'
                        ? 'Explore another combination'
                        : 'Remix this look',
                  ),
                ),
                const SizedBox(height: 12),
                ExpansionTile(
                  key: const PageStorageKey('experiment-controls'),
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Tune this experiment'),
                  subtitle: Text(
                    '$occasion · ${styles.isEmpty ? 'any style' : styles.join(' + ')}',
                  ),
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: occasion,
                      decoration: const InputDecoration(labelText: 'Occasion'),
                      items: [
                        for (final s in [
                          'casual',
                          'college',
                          'work',
                          'date',
                          'travel',
                          'interview',
                          'formal',
                        ])
                          DropdownMenuItem(value: s, child: Text(s)),
                      ],
                      onChanged: (s) => setState(() => occasion = s!),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      key: ValueKey(styles.join('|')),
                      initialValue: styles.length == 1
                          ? styles.first
                          : 'Any direction',
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Style direction',
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: 'Any direction',
                          child: Text('Any direction'),
                        ),
                        for (final s in FashionCatalog.aesthetics)
                          DropdownMenuItem(
                            value: s['name'] as String,
                            child: Text(s['name']),
                          ),
                      ],
                      onChanged: (s) => setState(
                        () => styles = s == 'Any direction' ? [] : [s!],
                      ),
                    ),
                    if (styles.length > 1)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text('Fusion active: ${styles.join(' + ')}'),
                      ),
                    const SizedBox(height: 16),
                    const Text('Color preferences · optional'),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final s in FashionCatalog.colors)
                          FilterChip(
                            label: Text(s),
                            selected: colors.contains(s),
                            onSelected: (v) => setState(
                              () => v ? colors.add(s) : colors.remove(s),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Creativity · ${creativity < .34
                          ? 'Focused'
                          : creativity < .7
                          ? 'Exploratory'
                          : 'Unexpected'}',
                    ),
                    Slider(
                      value: creativity,
                      min: 0,
                      max: 1,
                      divisions: 10,
                      semanticFormatterCallback: (v) =>
                          '${(v * 100).round()} percent candidate variety',
                      onChanged: (v) => setState(() => creativity = v),
                    ),
                  ],
                ),
              ],
              if (section == 1) ...[
                const Text('Two perspectives. One personal direction.'),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: busy ? null : fusion,
                  icon: const Icon(Icons.add),
                  label: const Text('Create fusion'),
                ),
                if (app.creative.fusions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'Combine two or three curated aesthetics and save your own hybrid.',
                    ),
                  ),
                for (final f in app.creative.fusions)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    title: Text(f.name),
                    subtitle: Text(f.styles.join(' + ')),
                    onTap: () => setState(() {
                      styles = List.of(f.styles);
                      section = 0;
                      generate();
                    }),
                    trailing: IconButton(
                      tooltip: 'Remove ${f.name}',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: busy
                          ? null
                          : () async {
                              if (!await confirm(
                                context,
                                'Remove this fusion?',
                                'The saved name and selected styles will be removed.',
                              ))
                                return;
                              try {
                                await app.saveCreative(
                                  app.creative.copy(
                                    fusions: app.creative.fusions
                                        .where((s) => s.id != f.id)
                                        .toList(),
                                  ),
                                );
                              } catch (_) {
                                if (mounted)
                                  setState(
                                    () => error =
                                        'Could not remove this fusion. Try again.',
                                  );
                              }
                            },
                    ),
                  ),
              ],
              if (section == 2) ...[
                const Text(
                  'Collect a feeling using editorials, wardrobe pieces and your own notes.',
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => editMoodboard(context, app),
                  icon: const Icon(Icons.add),
                  label: const Text('Create moodboard'),
                ),
                for (final b in app.creative.boards)
                  MoodboardTile(board: b, app: app),
                if (app.creative.boards.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'Your first moodboard starts with one piece or one idea.',
                    ),
                  ),
              ],
              if (busy) const LinearProgressIndicator(),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
