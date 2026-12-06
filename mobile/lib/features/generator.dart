import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../design/components.dart';
import 'dialogs.dart';

Future<void> generateLooks(
  BuildContext context,
  AppController app,
  VoidCallback openStudio,
) async {
  final occasion = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (c) => Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'What’s the occasion?',
            style: Theme.of(c).textTheme.headlineMedium,
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                [
                      'casual',
                      'college',
                      'work',
                      'date',
                      'travel',
                      'interview',
                      'formal',
                    ]
                    .map(
                      (s) => ActionChip(
                        label: Text(s),
                        onPressed: () => Navigator.pop(c, s),
                      ),
                    )
                    .toList(),
          ),
          const SizedBox(height: 24),
          Text(
            app.guest
                ? 'Deterministic sample combinations. No AI request is made.'
                : 'Combinations use clothing in your real wardrobe.',
            style: Theme.of(c).textTheme.bodySmall,
          ),
        ],
      ),
    ),
  );
  if (occasion == null) return;
  List<Map<String, dynamic>> results = [];
  final success = await app.perform(() async {
    results = await app.generate(occasion);
  });
  if (!success || !context.mounted) return;
  if (results.isEmpty) {
    await inform(
      context,
      'A few essentials first',
      'Add at least a top, bottom and pair of shoes to generate a complete combination.',
    );
    return;
  }
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (c) => Scaffold(
        appBar: AppBar(title: const Text('Your next possibilities')),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Eyebrow(
              app.guest
                  ? 'SAMPLE WARDROBE COMBINATIONS'
                  : 'FROM YOUR REAL WARDROBE',
            ),
            const SizedBox(height: 12),
            Text(
              'A fresh way to\nput it together.',
              style: Theme.of(c).textTheme.headlineLarge,
            ),
            const SizedBox(height: 24),
            for (final look in results)
              Padding(
                padding: const EdgeInsets.only(bottom: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: SizedBox(
                        height: 350,
                        child: LookComposition(
                          app.wardrobe
                              .where(
                                (g) =>
                                    (look['item_ids'] as List).contains(g.id),
                              )
                              .toList(),
                          background: app.palette(Theme.of(c).brightness).soft,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      look['name'],
                      style: Theme.of(c).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(look['explanation']),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () async {
                        if (app.pieces.isNotEmpty &&
                            !await confirm(
                              c,
                              'Replace the current canvas?',
                              'Your current arrangement will remain available through Undo.',
                            ))
                          return;
                        app.arrange(List<String>.from(look['item_ids']));
                        app.draftName = look['name'];
                        app.changed();
                        if (c.mounted) Navigator.pop(c);
                        openStudio();
                      },
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Make it yours in Studio'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
