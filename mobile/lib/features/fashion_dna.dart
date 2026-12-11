import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../core/export_card.dart'
    if (dart.library.js_interop) '../core/export_card_web.dart'
    as card_export;
import '../core/controller.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../design/components.dart';
import 'onboarding.dart';
import 'style_finder.dart';

Future<void> openFashionDna(BuildContext context, AppController app) =>
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => FashionDnaPage(app: app)));

class FashionDnaPage extends StatefulWidget {
  final AppController app;
  const FashionDnaPage({super.key, required this.app});
  @override
  State<FashionDnaPage> createState() => _FashionDnaPageState();
}

class _FashionDnaPageState extends State<FashionDnaPage> {
  final cardKey = GlobalKey();
  bool saving = false;
  String? error;
  AppController get app => widget.app;
  Future<void> act(Future<void> Function() action) async {
    if (saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => error = FitoraApi.error(e));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> export() async {
    await Scrollable.ensureVisible(cardKey.currentContext!, alignment: 0);
    await WidgetsBinding.instance.endOfFrame.timeout(
      const Duration(seconds: 3),
    );
    final boundary =
        cardKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary
        .toImage(pixelRatio: 2)
        .timeout(const Duration(seconds: 15));
    final data = await image
        .toByteData(format: ui.ImageByteFormat.png)
        .timeout(const Duration(seconds: 10));
    image.dispose();
    if (data == null) throw StateError('The card could not be exported.');
    await card_export.exportPng(
      data.buffer.asUint8List(),
      'FITORA-Fashion-DNA.png',
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Fashion DNA')),
    body: AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final dna = app.fashionDna, state = app.intelligence;
        final scheme = Theme.of(context).colorScheme;
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Eyebrow('A STYLE PORTRAIT. ALWAYS YOURS.'),
                const SizedBox(height: 12),
                Text(
                  'A point of view,\nstill becoming.',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 14),
                Text(
                  app.guest
                      ? 'Sample workspace · choices and recorded actions, not a personality test.'
                      : 'Your choices and recorded actions, not a personality test.',
                ),
                const SizedBox(height: 24),
                RepaintBoundary(
                  key: cardKey,
                  child: Container(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'FITORA / FASHION DNA',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 22),
                        if (dna.styles.isEmpty)
                          const Text(
                            'Your next chapter is unwritten. Choose styles or explore Find My Style to add evidence.',
                          ),
                        for (final entry in dna.styles.entries.take(6))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${entry.key} · ${entry.value} points · ${(entry.value / dna.styleTotal * 100).round()}% of positive style points',
                                ),
                                const SizedBox(height: 7),
                                TweenAnimationBuilder<double>(
                                  tween: Tween(
                                    begin: 0,
                                    end: entry.value / dna.styleTotal,
                                  ),
                                  duration: app.motionReduced
                                      ? Duration.zero
                                      : const Duration(milliseconds: 450),
                                  builder: (_, value, _) =>
                                      LinearProgressIndicator(
                                        value: value,
                                        minHeight: 5,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 8),
                        const Text('Selected signature palette'),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final color in dna.signatureColors)
                              Chip(
                                avatar: CircleAvatar(
                                  backgroundColor: garmentColor(color),
                                  radius: 9,
                                ),
                                label: Text(color),
                              ),
                          ],
                        ),
                        if (dna.signatureColors.isEmpty)
                          const Text('No included color selections.'),
                        const SizedBox(height: 20),
                        Text(
                          state.includeWardrobe
                              ? '${dna.pieces} active pieces · ${dna.savedLooks} saved outfits · ${dna.wearDays} recorded wear dates'
                              : 'Wardrobe and recorded activity sources excluded.',
                        ),
                        if (app.guest)
                          const Text(
                            'Sample wardrobe data. Not evidence of personal ownership.',
                          ),
                        const SizedBox(height: 12),
                        Text(
                          'A snapshot of explicit evidence · ${DateTime.now().toLocal().toIso8601String().substring(0, 10)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: saving ? null : () => act(export),
                      icon: const Icon(Icons.ios_share),
                      label: const Text('Export DNA card'),
                    ),
                    FilledButton.icon(
                      onPressed: saving || state.moments.length >= 12
                          ? null
                          : () => act(
                              () => app.saveIntelligence(
                                state.copy(
                                  moments: [
                                    ...state.moments,
                                    dna.snapshot(
                                      'Style moment ${state.moments.length + 1}',
                                    ),
                                  ],
                                ),
                              ),
                            ),
                      icon: const Icon(Icons.bookmark_add_outlined),
                      label: const Text('Save a style moment'),
                    ),
                    TextButton(
                      onPressed: () => showOnboarding(context, app),
                      child: const Text('Edit my preferences'),
                    ),
                    TextButton(
                      onPressed: () => openStyleFinder(context, app),
                      child: const Text('Explore Find My Style'),
                    ),
                  ],
                ),
                if (saving) const LinearProgressIndicator(),
                if (error != null)
                  Text(error!, style: TextStyle(color: scheme.error)),
                const SizedBox(height: 26),
                const SectionTitle('The evidence behind the portrait'),
                const Text(
                  'Each selected profile aesthetic contributes 3 points. Find My Style contributes its positive vote points (like: +2 for the main aesthetic and +1 per tag; pass: −1; nonpositive totals excluded). Shares describe these points only. Wardrobe counts never imply an aesthetic, personality or preference.',
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Include selected preferences'),
                  value: state.includeProfile,
                  onChanged: saving
                      ? null
                      : (v) => act(
                          () => app.saveIntelligence(
                            state.copy(includeProfile: v),
                          ),
                        ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Include Find My Style votes'),
                  value: state.includeFinder,
                  onChanged: saving
                      ? null
                      : (v) => act(
                          () => app.saveIntelligence(
                            state.copy(includeFinder: v),
                          ),
                        ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Include wardrobe and recorded activity'),
                  value: state.includeWardrobe,
                  onChanged: saving
                      ? null
                      : (v) => act(
                          () => app.saveIntelligence(
                            state.copy(includeWardrobe: v),
                          ),
                        ),
                ),
                const SizedBox(height: 16),
                const SectionTitle('Wardrobe composition'),
                const Text(
                  'Counts of loaded, active garments; separate from the preference points above.',
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final e in dna.categories.entries)
                      Chip(label: Text('${e.key} · ${e.value}')),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final e in dna.wardrobeColors.entries)
                      Chip(label: Text('${e.key} · ${e.value} pieces')),
                  ],
                ),
                const SizedBox(height: 22),
                const SectionTitle('Your style moments'),
                const Text(
                  'Up to 12 manually saved snapshots. Source switches affect the current portrait; existing moments retain their original evidence until removed.',
                ),
                if (state.moments.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Save a moment to begin your evolution timeline.',
                    ),
                  ),
                for (final moment in state.moments.reversed)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.timeline),
                    title: Text(moment.label),
                    subtitle: Text(
                      '${DateTime.parse(moment.date).toLocal().toString().substring(0, 16)}\n${moment.styles.keys.take(3).join(' · ')}\n${moment.sources['wardrobe'] == false ? 'Wardrobe source excluded' : '${moment.pieces} pieces · ${moment.savedLooks} looks · ${moment.wearDays} wear dates'}',
                    ),
                    isThreeLine: true,
                    trailing: IconButton(
                      tooltip: 'Remove ${moment.label}',
                      onPressed: saving
                          ? null
                          : () async {
                              final confirmed = await showDialog<bool>(
                                context: context,
                                builder: (c) => AlertDialog(
                                  title: const Text(
                                    'Remove this style moment?',
                                  ),
                                  content: const Text(
                                    'This saved snapshot will be removed. Your wardrobe and preferences stay available.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(c, false),
                                      child: const Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.pop(c, true),
                                      child: const Text('Remove'),
                                    ),
                                  ],
                                ),
                              );
                              if (confirmed == true)
                                await act(
                                  () => app.saveIntelligence(
                                    state.copy(
                                      moments: state.moments
                                          .where((m) => m != moment)
                                          .toList(),
                                    ),
                                  ),
                                );
                            },
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
