import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../core/creative.dart';
import '../core/fashion_catalog.dart';
import '../core/models.dart';
import '../design/garment_art.dart';
import 'dialogs.dart';

Future<void> editMoodboard(
  BuildContext context,
  AppController app, {
  Moodboard? existing,
}) async {
  final scope = app.workspace;
  final name = TextEditingController(text: existing?.name ?? ''),
      note = TextEditingController(text: existing?.note ?? '');
  final items = List<String>.of(existing?.itemIds ?? []),
      editorials = List<String>.of(existing?.editorialIds ?? []),
      colors = List<String>.of(existing?.colors ?? []);
  bool saving = false;
  String? error;
  final route = ModalBottomSheetRoute<void>(
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => ListenableBuilder(
      listenable: app,
      builder: (c, _) => scope != app.workspace
          ? const SafeArea(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Workspace changed. Close and reopen this moodboard.',
                ),
              ),
            )
          : StatefulBuilder(
              builder: (c, update) => SafeArea(
                child: SizedBox(
                  height: MediaQuery.sizeOf(c).height * .88,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      24,
                      12,
                      24,
                      MediaQuery.viewInsetsOf(c).bottom + 24,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          existing == null
                              ? 'Compose a moodboard.'
                              : 'Refine your moodboard.',
                          style: Theme.of(c).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: name,
                          maxLength: 80,
                          decoration: const InputDecoration(
                            labelText: 'Moodboard name',
                          ),
                        ),
                        TextField(
                          controller: note,
                          maxLength: 1000,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'The feeling, in your words',
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Editorial inspiration · AI-generated fictional imagery',
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final look in FashionCatalog.looks)
                              SizedBox(
                                width: 130,
                                child: Column(
                                  children: [
                                    AspectRatio(
                                      aspectRatio: 1,
                                      child: Image.asset(
                                        'assets/runtime/${(look['image'] as String).replaceAll('.png', '.webp')}',
                                        fit: BoxFit.cover,
                                        cacheWidth: 300,
                                      ),
                                    ),
                                    FilterChip(
                                      label: Text(
                                        look['aesthetic'],
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      selected: editorials.contains(look['id']),
                                      onSelected: saving
                                          ? null
                                          : (v) => update(
                                              () => v
                                                  ? editorials.add(look['id'])
                                                  : editorials.remove(
                                                      look['id'],
                                                    ),
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Text('Wardrobe pieces · up to 12'),
                        Wrap(
                          spacing: 6,
                          children: [
                            for (final g in app.wardrobe)
                              FilterChip(
                                label: Text(
                                  '${g.name}${g.archived ? ' · archived' : ''}',
                                ),
                                selected: items.contains(g.id),
                                onSelected: saving
                                    ? null
                                    : (v) => update(() {
                                        if (v && items.length < 12) {
                                          items.add(g.id);
                                        } else if (!v) {
                                          items.remove(g.id);
                                        }
                                      }),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Text('Palette'),
                        Wrap(
                          spacing: 6,
                          children: [
                            for (final color in FashionCatalog.colors)
                              FilterChip(
                                avatar: CircleAvatar(
                                  radius: 8,
                                  backgroundColor: garmentColor(color),
                                ),
                                label: Text(color),
                                selected: colors.contains(color),
                                onSelected: saving
                                    ? null
                                    : (v) => update(
                                        () => v
                                            ? colors.add(color)
                                            : colors.remove(color),
                                      ),
                              ),
                          ],
                        ),
                        if (error != null)
                          Text(
                            error!,
                            style: TextStyle(
                              color: Theme.of(c).colorScheme.error,
                            ),
                          ),
                        if (saving) const LinearProgressIndicator(),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: saving
                              ? null
                              : () async {
                                  if (name.text.trim().isEmpty) {
                                    update(
                                      () =>
                                          error = 'Give your moodboard a name.',
                                    );
                                    return;
                                  }
                                  if (existing == null &&
                                      app.creative.boards.length >= 20) {
                                    update(
                                      () => error =
                                          'Save up to 20 moodboards. Remove one to make room.',
                                    );
                                    return;
                                  }
                                  update(() {
                                    saving = true;
                                    error = null;
                                  });
                                  final board = Moodboard(
                                    id:
                                        existing?.id ??
                                        'board-${DateTime.now().microsecondsSinceEpoch}',
                                    name: name.text.trim(),
                                    note: note.text.trim(),
                                    itemIds: items
                                        .where(
                                          (id) => app.wardrobe.any(
                                            (g) => g.id == id,
                                          ),
                                        )
                                        .toList(),
                                    editorialIds: editorials,
                                    colors: colors,
                                  );
                                  try {
                                    if (scope != app.workspace)
                                      throw StateError('Workspace changed.');
                                    await app.saveCreative(
                                      app.creative.copy(
                                        boards: [
                                          ...app.creative.boards.where(
                                            (b) => b.id != board.id,
                                          ),
                                          board,
                                        ],
                                      ),
                                    );
                                    if (c.mounted) Navigator.pop(c);
                                  } catch (_) {
                                    if (c.mounted)
                                      update(
                                        () => error =
                                            'Could not save. Your selections are still here. Try again.',
                                      );
                                  } finally {
                                    if (c.mounted) update(() => saving = false);
                                  }
                                },
                          child: const Text('Save moodboard'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    ),
  );
  await Navigator.of(context).push(route);
  await route.completed;
  name.dispose();
  note.dispose();
}

class MoodboardTile extends StatelessWidget {
  final Moodboard board;
  final AppController app;
  const MoodboardTile({super.key, required this.board, required this.app});
  @override
  Widget build(BuildContext context) {
    final images = FashionCatalog.looks
        .where((s) => board.editorialIds.contains(s['id']))
        .toList();
    final garments = app.wardrobe
        .where((g) => board.itemIds.contains(g.id))
        .toList();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  board.name,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              IconButton(
                tooltip: 'Edit ${board.name}',
                onPressed: () => editMoodboard(context, app, existing: board),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete ${board.name}',
                onPressed: () async {
                  if (!await confirm(
                    context,
                    'Delete this moodboard?',
                    'Its notes and references will be removed. Your wardrobe remains available.',
                  ))
                    return;
                  try {
                    await app.saveCreative(
                      app.creative.copy(
                        boards: app.creative.boards
                            .where((b) => b.id != board.id)
                            .toList(),
                      ),
                    );
                  } catch (_) {
                    if (context.mounted)
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Could not delete. Try again.'),
                        ),
                      );
                  }
                },
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          if (board.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(board.note),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final look in images)
                SizedBox(
                  width: 150,
                  height: 190,
                  child: Image.asset(
                    'assets/runtime/${(look['image'] as String).replaceAll('.png', '.webp')}',
                    fit: BoxFit.cover,
                    cacheWidth: 400,
                    semanticLabel:
                        'AI-generated ${look['aesthetic']} editorial',
                  ),
                ),
              for (final g in garments)
                SizedBox(
                  width: 120,
                  height: 150,
                  child: Column(
                    children: [
                      Expanded(child: GarmentArt(g)),
                      Text(
                        g.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (images.isNotEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'AI-generated editorial inspiration · not owned garments',
                style: TextStyle(fontSize: 11),
              ),
            ),
          Wrap(
            spacing: 8,
            children: [
              for (final color in board.colors)
                Chip(
                  avatar: CircleAvatar(
                    radius: 8,
                    backgroundColor: garmentColor(color),
                  ),
                  label: Text(color),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
