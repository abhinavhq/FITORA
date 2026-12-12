import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import '../core/export_card.dart'
    if (dart.library.js_interop) '../core/export_card_web.dart'
    as output;
import 'package:flutter/material.dart';
import '../core/atelier.dart';
import '../core/controller.dart';
import '../core/api.dart';
import '../core/lifestyle.dart';
import '../design/components.dart';

Future<void> openEveryday(
  BuildContext context,
  AppController app,
  VoidCallback openStudio, {
  int section = 0,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) =>
        EverydayPage(app: app, openStudio: openStudio, section: section),
  ),
);

class EverydayPage extends StatefulWidget {
  final AppController app;
  final VoidCallback openStudio;
  final int section;
  const EverydayPage({
    super.key,
    required this.app,
    required this.openStudio,
    this.section = 0,
  });
  @override
  State<EverydayPage> createState() => _EverydayPageState();
}

class _EverydayPageState extends State<EverydayPage> {
  final recapKey = GlobalKey();
  late int section;
  late String scope;
  bool busy = false;
  String? error;
  String period = calendarDate(DateTime.now()).substring(0, 7);
  AppController get app => widget.app;
  @override
  void initState() {
    super.initState();
    section = widget.section;
    scope = app.workspace;
  }

  Future<void> act(Future<void> Function() work) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (scope != app.workspace) throw StateError('Workspace changed.');
      await work();
    } catch (e) {
      if (mounted) setState(() => error = FitoraApi.error(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> exportRecap() => act(() async {
    await Scrollable.ensureVisible(recapKey.currentContext!);
    await WidgetsBinding.instance.endOfFrame.timeout(
      const Duration(seconds: 3),
    );
    final boundary =
        recapKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary
        .toImage(pixelRatio: 2)
        .timeout(const Duration(seconds: 15));
    try {
      final bytes = await image
          .toByteData(format: ui.ImageByteFormat.png)
          .timeout(const Duration(seconds: 10));
      if (bytes == null) throw StateError('Could not capture the recap.');
      if (scope != app.workspace)
        throw StateError('Workspace changed. Reopen the recap.');
      await output.exportPng(bytes.buffer.asUint8List(), 'FITORA-wrapped.png');
    } finally {
      image.dispose();
    }
  });
  Future<void> edit(String kind, {Map<String, dynamic>? current}) async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => EverydayEditor(app: app, kind: kind, current: current),
      ),
    );
    if (result == null || !mounted) return;
    await act(() async {
      final s = app.atelier;
      if (kind == 'capsule') {
        final c = Capsule.fromJson(result);
        await app.saveAtelier(
          s.copy(capsules: [c, ...s.capsules.where((v) => v.id != c.id)]),
        );
      }
      if (kind == 'wish') {
        final w = WishlistEntry.fromJson(result);
        await app.saveAtelier(
          s.copy(wishlist: [w, ...s.wishlist.where((v) => v.id != w.id)]),
        );
      }
      if (kind == 'journal') {
        final e = JournalEntry.fromJson(result);
        await app.saveAtelier(
          s.copy(journal: [e, ...s.journal.where((v) => v.id != e.id)]),
        );
      }
      if (kind == 'laundry') {
        final l = LaundryRecord.fromJson(result);
        await app.saveAtelier(
          s.copy(laundry: [l, ...s.laundry.where((v) => v.itemId != l.itemId)]),
        );
      }
    });
  }

  Future<void> remove(String label, Future<void> Function() work) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Remove $label?'),
        content: const Text('This entry will be removed from this workspace.'),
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
    if (yes == true) await act(work);
  }

  void studio(List<String> ids) {
    final usable = app.wardrobe
        .where((g) => !g.archived && app.atelier.available(g.id))
        .map((g) => g.id)
        .toSet();
    if (!ids.every(usable.contains)) {
      setState(
        () => error =
            'Some pieces are no longer ready to wear. Regenerate the capsule.',
      );
      return;
    }
    app.arrange(ids);
    Navigator.of(context).popUntil((r) => r.isFirst);
    widget.openStudio();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Wardrobe / everyday')),
    body: ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        if (scope != app.workspace)
          return const Center(
            child: Text('Workspace changed. Return and reopen everyday tools.'),
          );
        final state = app.atelier;
        final active = app.wardrobe.where((g) => !g.archived).toList();
        final recaps = wearRecap(app.lifestyle, period);
        final periods = <String>{
          calendarDate(DateTime.now()).substring(0, 7),
          calendarDate(DateTime.now()).substring(0, 4),
          for (final w in app.lifestyle.wears) w.date.substring(0, 7),
          for (final w in app.lifestyle.wears) w.date.substring(0, 4),
        }.toList()..sort((a, b) => b.compareTo(a));
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Eyebrow('MORE LIFE IN WHAT YOU ALREADY HAVE'),
                const SizedBox(height: 12),
                Text(
                  'Little rituals.\nA wardrobe that works.',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 12),
                Text(
                  app.guest
                      ? 'Local sample workspace · no live shopping, prices or inferred wear.'
                      : 'Private workspace · user-recorded availability, plans and memories.',
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < 5; i++)
                      ChoiceChip(
                        label: Text(
                          [
                            'Capsules',
                            'Laundry & care',
                            'Wishlist',
                            'Style journal',
                            'Fashion Wrapped',
                          ][i],
                        ),
                        selected: section == i,
                        onSelected: (_) => setState(() => section = i),
                      ),
                  ],
                ),
                if (busy) const LinearProgressIndicator(),
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                const SizedBox(height: 20),
                if (section == 0) ...[
                  const SectionTitle('A small wardrobe. More possibilities.'),
                  const Text(
                    'Select up to 12 actual pieces. Combinations use ready, active garments only and require top + bottom + footwear, or a one-piece + footwear. These are structural combinations, not fit or aesthetic guarantees. At most 50 are displayed.',
                  ),
                  TextButton.icon(
                    onPressed: busy ? null : () => edit('capsule'),
                    icon: const Icon(Icons.add),
                    label: const Text('Create capsule'),
                  ),
                  if (state.capsules.isEmpty)
                    const Text(
                      'Create a capsule from pieces already in your wardrobe.',
                    ),
                  for (final capsule in state.capsules)
                    ExpansionTile(
                      title: Text(capsule.name),
                      subtitle: Text(
                        '${capsule.itemIds.length} selected pieces · ${capsuleOutfits(active, capsule.itemIds.toSet(), state).length} available combinations (50 maximum)',
                      ),
                      children: [
                        Wrap(
                          spacing: 8,
                          children: [
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => edit(
                                      'capsule',
                                      current: capsule.toJson(),
                                    ),
                              child: const Text('Edit capsule'),
                            ),
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => remove(
                                      capsule.name,
                                      () => app.saveAtelier(
                                        app.atelier.copy(
                                          capsules: app.atelier.capsules
                                              .where((c) => c.id != capsule.id)
                                              .toList(),
                                        ),
                                      ),
                                    ),
                              child: const Text('Remove capsule'),
                            ),
                          ],
                        ),
                        for (final ids in capsuleOutfits(
                          active,
                          capsule.itemIds.toSet(),
                          state,
                        ))
                          ListTile(
                            title: Text(
                              ids
                                  .map(
                                    (id) => active
                                        .firstWhere((g) => g.id == id)
                                        .name,
                                  )
                                  .join(' + '),
                            ),
                            trailing: IconButton(
                              tooltip: 'Open capsule outfit in Studio',
                              onPressed: () => studio(ids),
                              icon: const Icon(Icons.north_east),
                            ),
                          ),
                      ],
                    ),
                ],
                if (section == 1) ...[
                  const SectionTitle('Ready when you are.'),
                  const Text(
                    'Status is manually recorded. Capsule generation excludes laundry, drying and repair pieces. Other existing generators retain their current behavior. Care notes reproduce your own label; no fabric or washing method is inferred.',
                  ),
                  for (final garment in active)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(garment.name),
                      subtitle: Text(
                        '${state.laundry.where((l) => l.itemId == garment.id).firstOrNull?.status ?? 'ready'} · ${state.laundry.where((l) => l.itemId == garment.id).firstOrNull?.label ?? 'Care label not recorded'}',
                      ),
                      trailing: IconButton(
                        tooltip: 'Update care for ${garment.name}',
                        onPressed: busy
                            ? null
                            : () => edit(
                                'laundry',
                                current:
                                    (state.laundry
                                                .where(
                                                  (l) => l.itemId == garment.id,
                                                )
                                                .firstOrNull ??
                                            LaundryRecord(garment.id))
                                        .toJson(),
                              ),
                        icon: const Icon(Icons.local_laundry_service_outlined),
                      ),
                    ),
                ],
                if (section == 2) ...[
                  const SectionTitle('Consider it. No rush.'),
                  const Text(
                    'A private list of ideas, not merchant inventory. All prices are optional and user-entered; availability and authenticity are not verified. Currency totals stay separate.',
                  ),
                  TextButton.icon(
                    onPressed: busy ? null : () => edit('wish'),
                    icon: const Icon(Icons.add),
                    label: const Text('Add wishlist idea'),
                  ),
                  for (final currency in ['INR', 'USD', 'EUR', 'GBP'])
                    if (state.wishlist.any(
                      (w) => w.currency == currency && w.amountMinor != null,
                    ))
                      Text(
                        '$currency ${(state.wishlist.where((w) => w.currency == currency).fold<int>(0, (s, w) => s + (w.amountMinor ?? 0)) / 100).toStringAsFixed(2)} entered total',
                      ),
                  Text(
                    '${state.wishlist.where((w) => w.amountMinor == null).length} ideas have no price recorded.',
                  ),
                  for (final wish in state.wishlist)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(wish.name),
                      subtitle: Text(
                        '${wish.priority} · ${wish.category}\n${wish.amountMinor == null ? 'Price unknown' : '${wish.currency} ${(wish.amountMinor! / 100).toStringAsFixed(2)} entered'}\n${wish.note}',
                      ),
                      isThreeLine: true,
                      onTap: busy
                          ? null
                          : () => edit('wish', current: wish.toJson()),
                      trailing: IconButton(
                        tooltip: 'Remove wishlist idea',
                        onPressed: busy
                            ? null
                            : () => remove(
                                wish.name,
                                () => app.saveAtelier(
                                  app.atelier.copy(
                                    wishlist: app.atelier.wishlist
                                        .where((w) => w.id != wish.id)
                                        .toList(),
                                  ),
                                ),
                              ),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ),
                ],
                if (section == 3) ...[
                  const SectionTitle('The way it felt.'),
                  const Text(
                    'Notes and selected wardrobe pieces form your own style diary. Journal entries do not log wear automatically. Personal photo journaling is not implemented here.',
                  ),
                  TextButton.icon(
                    onPressed: busy ? null : () => edit('journal'),
                    icon: const Icon(Icons.add),
                    label: const Text('Write a style memory'),
                  ),
                  for (final entry in (List<JournalEntry>.of(
                    state.journal,
                  )..sort((a, b) => b.date.compareTo(a.date))))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.date,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                          Text(
                            entry.title,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          Text(entry.note),
                          if (entry.itemIds.isNotEmpty)
                            SizedBox(
                              height: 180,
                              child: LookComposition(
                                app.wardrobe
                                    .where((g) => entry.itemIds.contains(g.id))
                                    .toList(),
                                background: Theme.of(
                                  context,
                                ).colorScheme.surfaceContainerLow,
                              ),
                            ),
                          Wrap(
                            children: [
                              TextButton(
                                onPressed: busy
                                    ? null
                                    : () => edit(
                                        'journal',
                                        current: entry.toJson(),
                                      ),
                                child: const Text('Edit memory'),
                              ),
                              TextButton(
                                onPressed: busy
                                    ? null
                                    : () => remove(
                                        entry.title,
                                        () => app.saveAtelier(
                                          app.atelier.copy(
                                            journal: app.atelier.journal
                                                .where((e) => e.id != entry.id)
                                                .toList(),
                                          ),
                                        ),
                                      ),
                                child: const Text('Remove memory'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
                if (section == 4) ...[
                  const SectionTitle('Your recorded chapter.'),
                  const Text(
                    'A recap of explicit wear logs only. Missing records stay missing; these totals do not establish real-world usage, sustainability savings or monthly spending.',
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: period,
                    decoration: const InputDecoration(
                      labelText: 'Recap month or year',
                    ),
                    items: [
                      for (final p in periods)
                        DropdownMenuItem(value: p, child: Text(p)),
                    ],
                    onChanged: (v) => setState(() => period = v!),
                  ),
                  const SizedBox(height: 18),
                  RepaintBoundary(
                    key: recapKey,
                    child: Container(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Eyebrow('FITORA / FASHION WRAPPED'),
                          const SizedBox(height: 12),
                          Text(
                            period,
                            style: Theme.of(context).textTheme.headlineLarge,
                          ),
                          Text(
                            '${app.lifestyle.wears.where((w) => w.date.startsWith(period)).map((w) => w.date).toSet().length} recorded outfit dates · ${recaps.length} pieces with recorded wear',
                          ),
                          const SizedBox(height: 18),
                          for (final e in recaps.entries.take(5))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Text(
                                '${app.wardrobe.where((g) => g.id == e.key).firstOrNull?.name ?? 'Removed garment'} · ${e.value} recorded days',
                              ),
                            ),
                          if (recaps.isEmpty)
                            const Text(
                              'No wear history recorded for this period.',
                            ),
                          const SizedBox(height: 16),
                          Text(
                            app.guest
                                ? 'Sample workspace · explicit logs only.'
                                : 'Explicit wear logs only. Missing history is unknown.',
                          ),
                        ],
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: busy ? null : exportRecap,
                    icon: const Icon(Icons.ios_share),
                    label: const Text('Export recap PNG'),
                  ),
                  if (recaps.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        'No wear history recorded in this period. Log a worn outfit in Planner to begin.',
                      ),
                    ),
                  for (final e in recaps.entries)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        app.wardrobe
                                .where((g) => g.id == e.key)
                                .firstOrNull
                                ?.name ??
                            'Removed garment',
                      ),
                      subtitle: Text('${e.value} distinct recorded wear-days'),
                      trailing: Text('${e.value}'),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    ),
  );
}

class EverydayEditor extends StatefulWidget {
  final AppController app;
  final String kind;
  final Map<String, dynamic>? current;
  const EverydayEditor({
    super.key,
    required this.app,
    required this.kind,
    this.current,
  });
  @override
  State<EverydayEditor> createState() => _EverydayEditorState();
}

class _EverydayEditorState extends State<EverydayEditor> {
  late final TextEditingController title, note, label, amount, category;
  late String scope, date, currency, priority, status;
  late Set<String> selected;
  String? error;
  @override
  void initState() {
    super.initState();
    final j = widget.current ?? {};
    scope = widget.app.workspace;
    title = TextEditingController(text: j['name'] ?? j['title'] ?? '');
    note = TextEditingController(text: j['note'] ?? '');
    label = TextEditingController(text: j['label'] ?? '');
    amount = TextEditingController(
      text: j['amount_minor'] == null
          ? ''
          : ((j['amount_minor'] as int) / 100).toStringAsFixed(2),
    );
    category = TextEditingController(text: j['category'] ?? '');
    date = j['date'] ?? calendarDate(DateTime.now());
    currency = j['currency'] ?? 'INR';
    priority = j['priority'] ?? 'considering';
    status = j['status'] ?? 'ready';
    selected = Set<String>.from(j['item_ids'] ?? []);
  }

  @override
  void dispose() {
    for (final c in [title, note, label, amount, category]) {
      c.dispose();
    }
    super.dispose();
  }

  void save() {
    if (scope != widget.app.workspace) {
      setState(() => error = 'Workspace changed. Reopen this form.');
      return;
    }
    if (widget.kind != 'laundry' && title.text.trim().isEmpty) {
      setState(() => error = 'Add a name or title.');
      return;
    }
    if (widget.kind == 'capsule' &&
        (selected.isEmpty || selected.length > 12)) {
      setState(() => error = 'Choose 1–12 pieces.');
      return;
    }
    final price = amount.text.trim().isEmpty
        ? null
        : parseMoneyMinor(amount.text.trim());
    if (widget.kind == 'wish' &&
        amount.text.trim().isNotEmpty &&
        price == null) {
      setState(
        () => error =
            'Enter a nonnegative price with at most two decimal places.',
      );
      return;
    }
    final id =
        widget.current?['id'] ??
        '${widget.kind}-${DateTime.now().microsecondsSinceEpoch}';
    Navigator.pop(context, switch (widget.kind) {
      'capsule' => Capsule(id, title.text.trim(), selected.toList()).toJson(),
      'wish' => WishlistEntry(
        id,
        title.text.trim(),
        category: category.text.trim(),
        currency: currency,
        amountMinor: price,
        note: note.text.trim(),
        priority: priority,
      ).toJson(),
      'journal' => JournalEntry(
        id,
        date,
        title.text.trim(),
        note.text.trim(),
        selected.toList(),
      ).toJson(),
      _ => LaundryRecord(
        widget.current!['item_id'],
        status: status,
        label: label.text.trim(),
        note: note.text.trim(),
      ).toJson(),
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.app,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: Text(
          {
            'capsule': 'Capsule collection',
            'wish': 'Wishlist idea',
            'journal': 'Style memory',
            'laundry': 'Laundry & care',
          }[widget.kind]!,
        ),
      ),
      body: scope != widget.app.workspace
          ? const Center(
              child: Text('Workspace changed. Return and reopen this form.'),
            )
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                if (widget.kind != 'laundry')
                  TextField(
                    controller: title,
                    maxLength: 80,
                    decoration: const InputDecoration(
                      labelText: 'Name or title',
                    ),
                  ),
                if (widget.kind == 'journal')
                  TextButton.icon(
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: DateTime.parse(date),
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now(),
                      );
                      if (d != null && mounted)
                        setState(() => date = calendarDate(d));
                    },
                    icon: const Icon(Icons.calendar_month),
                    label: Text(date),
                  ),
                if (widget.kind == 'wish') ...[
                  TextField(
                    controller: category,
                    maxLength: 80,
                    decoration: const InputDecoration(
                      labelText: 'Category idea',
                    ),
                  ),
                  TextField(
                    controller: amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Optional entered price',
                    ),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: currency,
                    decoration: const InputDecoration(labelText: 'Currency'),
                    items: [
                      for (final c in ['INR', 'USD', 'EUR', 'GBP'])
                        DropdownMenuItem(value: c, child: Text(c)),
                    ],
                    onChanged: (v) => setState(() => currency = v!),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: priority,
                    decoration: const InputDecoration(labelText: 'Priority'),
                    items: [
                      for (final p in ['considering', 'priority', 'later'])
                        DropdownMenuItem(value: p, child: Text(p)),
                    ],
                    onChanged: (v) => setState(() => priority = v!),
                  ),
                ],
                if (widget.kind == 'laundry') ...[
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: const InputDecoration(
                      labelText: 'Recorded availability',
                    ),
                    items: [
                      for (final s in ['ready', 'laundry', 'drying', 'repair'])
                        DropdownMenuItem(value: s, child: Text(s)),
                    ],
                    onChanged: (v) => setState(() => status = v!),
                  ),
                  TextField(
                    controller: label,
                    maxLength: 1000,
                    minLines: 2,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Copy your actual care label',
                    ),
                  ),
                  const Text(
                    'Follow the manufacturer’s label. This app does not identify fabric or prescribe a washing method.',
                  ),
                ],
                if (widget.kind != 'capsule')
                  TextField(
                    controller: note,
                    maxLength: widget.kind == 'journal'
                        ? 2000
                        : widget.kind == 'wish'
                        ? 500
                        : 300,
                    minLines: 2,
                    maxLines: 6,
                    decoration: const InputDecoration(labelText: 'Your notes'),
                  ),
                if (widget.kind == 'capsule' || widget.kind == 'journal') ...[
                  Text(
                    'Select actual wardrobe pieces (${selected.length}/${widget.kind == 'capsule' ? 12 : 30})',
                  ),
                  for (final g in widget.app.wardrobe.where(
                    (g) => !g.archived || selected.contains(g.id),
                  ))
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(g.name),
                      subtitle: Text(
                        widget.app.atelier.available(g.id)
                            ? 'Ready'
                            : 'Not ready · excluded from capsule generation',
                      ),
                      value: selected.contains(g.id),
                      onChanged: (v) => setState(() {
                        if (v == true) {
                          if (selected.length <
                              (widget.kind == 'capsule' ? 12 : 30))
                            selected.add(g.id);
                        } else {
                          selected.remove(g.id);
                        }
                      }),
                    ),
                ],
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                FilledButton(onPressed: save, child: const Text('Save entry')),
              ],
            ),
    ),
  );
}
