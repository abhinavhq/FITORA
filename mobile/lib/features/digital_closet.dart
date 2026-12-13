import 'package:flutter/material.dart';
import '../core/closet.dart';
import '../core/controller.dart';
import '../core/models.dart';
import '../design/components.dart';
import '../design/garment_art.dart';
import '../design/motion.dart';
import 'dialogs.dart';
import 'workflows.dart';

Future<void> openDigitalCloset(BuildContext context, AppController app) =>
    Navigator.of(
      context,
    ).push(CozyPageRoute<void>(builder: (_) => DigitalClosetPage(app: app)));

class DigitalClosetPage extends StatefulWidget {
  final AppController app;
  const DigitalClosetPage({super.key, required this.app});
  @override
  State<DigitalClosetPage> createState() => _DigitalClosetPageState();
}

class _DigitalClosetPageState extends State<DigitalClosetPage> {
  late final store = ClosetStore(
    widget.app.prefs,
    widget.app.workspace,
    () => widget.app.workspace,
  );
  ClosetLayout? layout;
  String query = '', filter = 'All pieces';
  String? error;
  bool busy = false;
  double? lightPreview;
  final visibleCounts = <String, int>{};
  AppController get app => widget.app;
  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    try {
      layout = store.load();
      error = null;
    } catch (_) {
      error =
          'Closet layout could not be read. Existing data has not been replaced.';
    }
  }

  Future<void> save(ClosetLayout next) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final saved = await store.save(next);
      if (mounted && store.scope == app.workspace)
        setState(() => layout = saved);
    } catch (e) {
      if (mounted)
        setState(
          () => error = e is StateError
              ? e.message
              : 'Layout save failed. Reload and retry.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> move(String id, String? target, {int? index}) async {
    if (layout == null || busy) return;
    if (!app.wardrobe.any((g) => g.id == id && !g.archived)) {
      setState(
        () =>
            error = 'This garment is no longer in the active loaded wardrobe.',
      );
      return;
    }
    await save(layout!.move(id, target, index: index));
  }

  Future<void> section([ClosetSection? existing]) async {
    final name = TextEditingController(
      text: existing?.name ?? 'My new section',
    );
    String furniture = existing?.furniture ?? 'rail';
    String? issue;
    final changed = await showDialog<ClosetSection>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(
            existing == null ? 'Add a closet section' : 'Edit closet section',
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: name,
                    maxLength: 60,
                    decoration: const InputDecoration(
                      labelText: 'Section name',
                    ),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: furniture,
                    decoration: const InputDecoration(
                      labelText: 'Furniture style',
                    ),
                    items: [
                      for (final type in closetFurniture)
                        DropdownMenuItem(value: type, child: Text(type)),
                    ],
                    onChanged: (s) => update(() => furniture = s!),
                  ),
                  if (issue != null) Text(issue!),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (name.text.trim().isEmpty) {
                  update(() => issue = 'Enter a section name.');
                  return;
                }
                Navigator.pop(
                  context,
                  ClosetSection(
                    existing?.id ??
                        'section_${DateTime.now().microsecondsSinceEpoch}',
                    name.text.trim(),
                    furniture,
                    existing?.itemIds ?? [],
                  ),
                );
              },
              child: const Text('Save section'),
            ),
          ],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    name.dispose();
    if (!mounted || changed == null || layout == null) return;
    await save(
      layout!.copy(
        sections: existing == null
            ? [...layout!.sections, changed]
            : [
                for (final s in layout!.sections)
                  s.id == changed.id ? changed : s,
              ],
      ),
    );
  }

  bool matches(Garment g) {
    if (!'${g.name} ${g.color} ${g.category}'.toLowerCase().contains(
      query.toLowerCase(),
    ))
      return false;
    return switch (filter) {
      'Favorites' => g.favorite,
      'Ready to wear' => app.atelier.available(g.id),
      'Care & repair' => !app.atelier.available(g.id),
      'Unworn in records' => app.lifestyle.wearCount(g.id) == 0,
      'Worn in records' => app.lifestyle.wearCount(g.id) > 0,
      _ => true,
    };
  }

  Widget tile(Garment g, ClosetSection? section, int position) {
    final label =
        app.atelier.laundry
            .where((l) => l.itemId == g.id)
            .firstOrNull
            ?.status ??
        'ready';
    final card = SizedBox(
      width: 140,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (section?.furniture == 'rail')
              const CustomPaint(size: Size(100, 25), painter: _HangerPainter()),
            SizedBox(height: 128, child: GarmentArt(g)),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
              child: Text(
                g.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            Text(
              '$label · ${app.lifestyle.wearCount(g.id)} recorded wear-days',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Inspect ${g.name}',
                  icon: const Icon(Icons.info_outline),
                  onPressed: () => showGarment(context, app, g),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Organize ${g.name}',
                  enabled: !busy,
                  icon: const Icon(Icons.drive_file_move_outline),
                  onSelected: (target) {
                    if (target == '__earlier') {
                      move(g.id, section!.id, index: position - 1);
                    } else if (target == '__later') {
                      move(g.id, section!.id, index: position + 1);
                    } else if (target == '__unplaced') {
                      move(g.id, null);
                    } else {
                      move(g.id, target);
                    }
                  },
                  itemBuilder: (_) => [
                    if (section != null && position > 0)
                      const PopupMenuItem(
                        value: '__earlier',
                        child: Text('Move earlier in section'),
                      ),
                    if (section != null &&
                        position < section.itemIds.length - 1)
                      const PopupMenuItem(
                        value: '__later',
                        child: Text('Move later in section'),
                      ),
                    if (section != null)
                      const PopupMenuItem(
                        value: '__unplaced',
                        child: Text('Move to unplaced'),
                      ),
                    for (final s in layout!.sections)
                      PopupMenuItem(
                        value: s.id,
                        child: Text('Move to ${s.name}'),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
    return LongPressDraggable<String>(
      key: ValueKey('closet-piece-${g.id}'),
      data: g.id,
      maxSimultaneousDrags: busy ? 0 : 1,
      feedback: Material(
        elevation: 12,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(width: 120, height: 140, child: GarmentArt(g)),
      ),
      childWhenDragging: Opacity(opacity: .35, child: card),
      child: card,
    );
  }

  Widget zone(
    ClosetSection? section,
    List<Garment> items,
    Color room,
    Color ink,
  ) {
    final shown = items.where(matches).toList();
    final zoneId = section?.id ?? 'unplaced';
    final count = visibleCounts[zoneId] ?? 12;
    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => !busy,
      onAcceptWithDetails: (details) => move(details.data, section?.id),
      builder: (context, candidates, _) => Container(
        key: ValueKey('closet-zone-${section?.id ?? 'unplaced'}'),
        margin: const EdgeInsets.only(bottom: 24),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: candidates.isNotEmpty
              ? Color.lerp(room, const Color(0xFFD7AE7B), .35)
              : room,
          border: Border.all(
            color: ink.withValues(alpha: .25),
            width: candidates.isNotEmpty ? 3 : 1,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${section?.name ?? 'Not placed yet'} · ${shown.length}',
                    style: TextStyle(
                      fontFamily: 'Playfair',
                      color: ink,
                      fontSize: 24,
                    ),
                  ),
                ),
                if (section != null)
                  PopupMenuButton<String>(
                    tooltip: 'Manage ${section.name}',
                    enabled: !busy,
                    icon: Icon(Icons.more_horiz, color: ink),
                    onSelected: (action) async {
                      if (action == 'edit') {
                        this.section(section);
                        return;
                      }
                      if (action == 'up') {
                        final rows = [...layout!.sections];
                        final i = rows.indexWhere((s) => s.id == section.id);
                        rows.removeAt(i);
                        rows.insert(i - 1, section);
                        save(layout!.copy(sections: rows));
                        return;
                      }
                      if (await confirm(
                        context,
                        'Remove this section?',
                        'Garments stay in your wardrobe and return to the unplaced area.',
                      )) {
                        if (mounted)
                          save(
                            layout!.copy(
                              sections: layout!.sections
                                  .where((s) => s.id != section.id)
                                  .toList(),
                            ),
                          );
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit name & furniture'),
                      ),
                      if (layout!.sections.first.id != section.id)
                        const PopupMenuItem(
                          value: 'up',
                          child: Text('Move section earlier'),
                        ),
                      if (layout!.sections.length > 1)
                        const PopupMenuItem(
                          value: 'remove',
                          child: Text('Remove section'),
                        ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (section?.furniture == 'rail')
              Container(
                height: 4,
                decoration: BoxDecoration(
                  color: ink.withValues(alpha: .45),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            const SizedBox(height: 10),
            if (shown.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  items.isEmpty
                      ? 'Drop a wardrobe piece here, or use its Organize menu.'
                      : 'No pieces in this section match the current view.',
                  style: TextStyle(color: ink),
                ),
              ),
            Wrap(
              spacing: 10,
              runSpacing: 14,
              children: [
                for (final g in shown.take(count))
                  tile(
                    g,
                    section,
                    section == null ? 0 : section.itemIds.indexOf(g.id),
                  ),
              ],
            ),
            if (shown.length > count)
              TextButton(
                onPressed: () =>
                    setState(() => visibleCounts[zoneId] = count + 12),
                child: Text(
                  'Show more pieces (${shown.length - count} remaining)',
                ),
              ),
            if (section?.furniture == 'shelf') ...[
              const SizedBox(height: 14),
              Container(height: 10, color: ink.withValues(alpha: .22)),
            ],
            if (section?.furniture == 'cabinet') ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: Divider(color: ink)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Icon(Icons.circle_outlined, size: 12, color: ink),
                  ),
                  Expanded(child: Divider(color: ink)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Digital Closet Twin')),
    body: ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        if (store.scope != app.workspace)
          return const Center(
            child: Text('Workspace changed. Return and reopen your closet.'),
          );
        if (layout == null)
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(error ?? 'Layout unavailable'),
                TextButton(
                  onPressed: () => setState(reload),
                  child: const Text('Retry loading layout'),
                ),
              ],
            ),
          );
        final base = switch (layout!.palette) {
          'Sage' => const Color(0xFFDCE4D7),
          'Midnight' => const Color(0xFF292A27),
          _ => const Color(0xFFF0E6D5),
        };
        final light = lightPreview ?? layout!.light;
        final room = Color.lerp(Colors.black, base, .65 + light * .35)!;
        final ink = layout!.palette == 'Midnight'
            ? const Color(0xFFF5EDDF)
            : const Color(0xFF30271F);
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Eyebrow('YOUR REAL WARDROBE / A ROOM OF ITS OWN'),
            const SizedBox(height: 12),
            Text(
              'A place for\nevery favorite.',
              style: Theme.of(
                context,
              ).textTheme.displaySmall?.copyWith(fontFamily: 'Playfair'),
            ),
            const SizedBox(height: 12),
            Text(
              app.guest
                  ? '2D sample closet. Guest photographs are AI-generated examples, not your owned clothing.'
                  : '2D view of your loaded wardrobe. Concepts never appear as owned clothing.',
            ),
            const Text(
              'Long-press to drag, or use Organize. Layout saves only on this device.',
            ),
            const SizedBox(height: 14),
            if (busy)
              const LinearProgressIndicator(
                semanticsLabel: 'Saving closet layout',
              ),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: busy || layout!.sections.length >= 12
                      ? null
                      : () => section(),
                  icon: const Icon(Icons.add),
                  label: const Text('Add section'),
                ),
                TextButton(
                  onPressed: busy ? null : () => setState(reload),
                  child: const Text('Reload layout'),
                ),
              ],
            ),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Search this closet',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (s) => setState(() => query = s),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final label in [
                  'All pieces',
                  'Favorites',
                  'Ready to wear',
                  'Care & repair',
                  'Unworn in records',
                  'Worn in records',
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: filter == label,
                    onSelected: (_) => setState(() => filter = label),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            ExpansionTile(
              key: const PageStorageKey('closet-room-settings'),
              tilePadding: EdgeInsets.zero,
              title: const Text('Room settings'),
              subtitle: Text(
                '${layout!.palette} · visual light ${(light * 100).round()}%',
              ),
              children: [
                const Text(
                  'Room color and lighting are illustrative effects, not a physical simulation.',
                ),
                DropdownButtonFormField<String>(
                  key: ValueKey(layout!.palette),
                  initialValue: layout!.palette,
                  decoration: const InputDecoration(labelText: 'Room palette'),
                  items: [
                    for (final p in closetPalettes)
                      DropdownMenuItem(value: p, child: Text(p)),
                  ],
                  onChanged: busy
                      ? null
                      : (p) => save(layout!.copy(palette: p)),
                ),
                const SizedBox(height: 8),
                Text('Visual lighting: ${(light * 100).round()}%'),
                Slider(
                  value: light,
                  min: .2,
                  max: 1,
                  divisions: 4,
                  label: '${(light * 100).round()}%',
                  onChanged: busy
                      ? null
                      : (value) => setState(() => lightPreview = value),
                  onChangeEnd: busy
                      ? null
                      : (value) async {
                          await save(layout!.copy(light: value));
                          if (mounted) setState(() => lightPreview = null);
                        },
                ),
              ],
            ),
            const SizedBox(height: 20),
            zone(null, layout!.unplaced(app.wardrobe), room, ink),
            for (final s in layout!.sections)
              zone(s, layout!.contents(s, app.wardrobe), room, ink),
            const Text(
              'Only active loaded wardrobe records are displayed. Archived/removed/unloaded records are hidden; saved placements are retained in case they become available again. “Unworn” means no wear-day recorded, not proof an item has never been worn.',
            ),
            const SizedBox(height: 40),
          ],
        );
      },
    ),
  );
}

class _HangerPainter extends CustomPainter {
  const _HangerPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF96704E)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;
    final x = size.width / 2;
    canvas.drawPath(
      Path()
        ..moveTo(x, 7)
        ..quadraticBezierTo(x + 8, -1, x + 3, -3)
        ..quadraticBezierTo(x - 2, -6, x - 3, 0),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(x, 7)
        ..lineTo(x - 30, 22)
        ..lineTo(x + 30, 22)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
