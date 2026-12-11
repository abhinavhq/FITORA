import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../core/lifestyle.dart';
import '../design/components.dart';
import '../design/garment_art.dart';
import 'dialogs.dart';

Future<void> openPlanner(BuildContext context, AppController app) =>
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => PlannerPage(app: app)));

class PlannerPage extends StatefulWidget {
  final AppController app;
  const PlannerPage({super.key, required this.app});
  @override
  State<PlannerPage> createState() => _PlannerPageState();
}

class _PlannerPageState extends State<PlannerPage> {
  int section = 0;
  String? error;
  bool saving = false, weekOnly = false, mostUsed = false;
  DateTime weekStart = DateTime.now().subtract(
    Duration(days: DateTime.now().weekday - 1),
  );
  String? selectedDay;
  AppController get app => widget.app;
  Future<void> action(Future<void> Function() work) async {
    if (saving) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await work();
    } catch (e) {
      if (mounted)
        setState(
          () => error = e is StateError
              ? e.message
              : 'Could not save. Check your connection and try again.',
        );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> editPlan({OutfitPlan? existing}) async {
    final title = TextEditingController(text: existing?.title ?? ''),
        occasion = TextEditingController(
          text: existing?.occasion ?? 'Everyday',
        );
    var date = existing == null
        ? DateTime.now()
        : DateTime.parse(existing.date);
    final selected = List<String>.of(existing?.itemIds ?? []);
    String? issue;
    bool pending = false;
    final route = ModalBottomSheetRoute<void>(
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => StatefulBuilder(
        builder: (c, update) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(c).height * .85,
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
                        ? 'Plan a possibility.'
                        : 'Edit your plan.',
                    style: Theme.of(c).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: title,
                    maxLength: 80,
                    decoration: const InputDecoration(labelText: 'Plan title'),
                  ),
                  TextField(
                    controller: occasion,
                    maxLength: 60,
                    decoration: const InputDecoration(
                      labelText: 'Occasion or trip',
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(calendarDate(date)),
                    trailing: const Icon(Icons.calendar_month_outlined),
                    onTap: pending
                        ? null
                        : () async {
                            final value = await showDatePicker(
                              context: c,
                              initialDate: date,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(DateTime.now().year + 5),
                            );
                            if (value != null) update(() => date = value);
                          },
                  ),
                  if (app.saved.isNotEmpty)
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final look in app.saved)
                          ActionChip(
                            label: Text('Use ${look.name}'),
                            onPressed: pending
                                ? null
                                : () => update(() {
                                    selected.clear();
                                    selected.addAll(
                                      look.itemIds
                                          .where(
                                            (id) => app.wardrobe.any(
                                              (g) => g.id == id && !g.archived,
                                            ),
                                          )
                                          .take(30),
                                    );
                                  }),
                          ),
                      ],
                    ),
                  const SizedBox(height: 12),
                  const Text(
                    'Choose up to 30 pieces you own. A plan can be a complete outfit or a packing list.',
                  ),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final g in app.wardrobe.where(
                        (g) => !g.archived || selected.contains(g.id),
                      ))
                        FilterChip(
                          label: Text(
                            '${g.name}${g.archived ? ' · archived' : ''}',
                          ),
                          selected: selected.contains(g.id),
                          onSelected: pending
                              ? null
                              : (v) => update(() {
                                  if (v && selected.length < 30) {
                                    selected.add(g.id);
                                  } else if (!v) {
                                    selected.remove(g.id);
                                  }
                                }),
                        ),
                    ],
                  ),
                  if (issue != null)
                    Text(
                      issue!,
                      style: TextStyle(color: Theme.of(c).colorScheme.error),
                    ),
                  if (pending) const LinearProgressIndicator(),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: pending
                        ? null
                        : () async {
                            if (title.text.trim().isEmpty || selected.isEmpty) {
                              update(
                                () => issue =
                                    'Name the plan and choose at least one piece.',
                              );
                              return;
                            }
                            update(() {
                              pending = true;
                              issue = null;
                            });
                            final plan = OutfitPlan(
                              id:
                                  existing?.id ??
                                  'plan-${DateTime.now().microsecondsSinceEpoch}',
                              date: calendarDate(date),
                              title: title.text.trim(),
                              occasion: occasion.text.trim().isEmpty
                                  ? 'Everyday'
                                  : occasion.text.trim(),
                              itemIds: List.of(selected),
                              packedIds: (existing?.packedIds ?? [])
                                  .where(selected.contains)
                                  .toList(),
                            );
                            try {
                              await app.saveLifestyle(
                                app.lifestyle.copy(
                                  plans: [
                                    ...app.lifestyle.plans.where(
                                      (p) => p.id != plan.id,
                                    ),
                                    plan,
                                  ],
                                ),
                              );
                              if (c.mounted) Navigator.pop(c);
                            } catch (_) {
                              if (c.mounted)
                                update(
                                  () => issue =
                                      'Could not save. Your selections remain here; try again.',
                                );
                            } finally {
                              if (c.mounted) update(() => pending = false);
                            }
                          },
                    child: const Text('Save plan'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await Navigator.of(context).push(route);
    await route.completed;
    title.dispose();
    occasion.dispose();
  }

  Future<void> purchase(String id) async {
    final old = app.lifestyle.purchases
        .where((p) => p.itemId == id)
        .firstOrNull;
    final amount = TextEditingController(
      text: old == null ? '' : (old.amountMinor / 100).toStringAsFixed(2),
    );
    var currency = old?.currency ?? 'INR';
    String? issue;
    final route = DialogRoute<PurchaseRecord>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, update) => AlertDialog(
          title: const Text('Record your purchase cost'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Optional, self-reported. No merchant price is fetched. Currencies are never added or converted.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Amount paid',
                    hintText: '0.00',
                  ),
                ),
                DropdownButton<String>(
                  value: currency,
                  items: [
                    for (final code in ['INR', 'USD', 'EUR', 'GBP'])
                      DropdownMenuItem(value: code, child: Text(code)),
                  ],
                  onChanged: (v) => update(() => currency = v!),
                ),
                if (issue != null) Text(issue!),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final value = parseMoneyMinor(amount.text);
                if (value == null) {
                  update(
                    () => issue =
                        'Enter a non-negative amount with at most two decimals.',
                  );
                  return;
                }
                Navigator.pop(c, PurchaseRecord(id, value, currency));
              },
              child: const Text('Save cost'),
            ),
          ],
        ),
      ),
    );
    final value = await Navigator.of(context).push(route);
    await route.completed;
    amount.dispose();
    if (value != null)
      await action(
        () => app.saveLifestyle(
          app.lifestyle.copy(
            purchases: [
              ...app.lifestyle.purchases.where((p) => p.itemId != id),
              value,
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Your wardrobe, in real life')),
    body: AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final plans = List<OutfitPlan>.of(app.lifestyle.plans)
          ..sort((a, b) => a.date.compareTo(b.date));
        final visiblePlans = plans
            .where(
              (p) =>
                  (!weekOnly ||
                      (p.date.compareTo(calendarDate(weekStart)) >= 0 &&
                          p.date.compareTo(
                                calendarDate(
                                  weekStart.add(const Duration(days: 6)),
                                ),
                              ) <=
                              0)) &&
                  (selectedDay == null || p.date == selectedDay),
            )
            .toList();
        final packingIds = visiblePlans
            .expand((p) => p.itemIds)
            .toSet()
            .toList();
        final active = app.wardrobe.where((g) => !g.archived).toList()
          ..sort(
            (a, b) => mostUsed
                ? app.lifestyle
                      .wearCount(b.id)
                      .compareTo(app.lifestyle.wearCount(a.id))
                : app.lifestyle
                      .wearCount(a.id)
                      .compareTo(app.lifestyle.wearCount(b.id)),
          );
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Eyebrow('PLAN. REWEAR. MAKE IT YOURS.'),
            const SizedBox(height: 14),
            Text(
              'More life in every piece.',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 12),
            Text(
              app.guest
                  ? 'Sample workspace · your plans and wear records stay on this device.'
                  : 'Private workspace · your plans and wear records are account-scoped.',
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < 3; i++)
                  ChoiceChip(
                    label: Text(
                      [
                        'Planner & packing',
                        'Wardrobe insights',
                        'Wear history',
                      ][i],
                    ),
                    selected: section == i,
                    onSelected: (_) => setState(() => section = i),
                  ),
              ],
            ),
            if (saving) const LinearProgressIndicator(),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 20),
            if (section == 0) ...[
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All plans'),
                    selected: !weekOnly,
                    onSelected: (_) => setState(() {
                      weekOnly = false;
                      selectedDay = null;
                    }),
                  ),
                  ChoiceChip(
                    label: const Text('Weekly view'),
                    selected: weekOnly,
                    onSelected: (_) => setState(() => weekOnly = true),
                  ),
                ],
              ),
              if (weekOnly) ...[
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Previous week',
                      onPressed: () => setState(() {
                        weekStart = weekStart.subtract(const Duration(days: 7));
                        selectedDay = null;
                      }),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Text(
                        '${calendarDate(weekStart)} – ${calendarDate(weekStart.add(const Duration(days: 6)))}',
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next week',
                      onPressed: () => setState(() {
                        weekStart = weekStart.add(const Duration(days: 7));
                        selectedDay = null;
                      }),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    for (var i = 0; i < 7; i++)
                      ChoiceChip(
                        label: Text(
                          '${['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][i]} ${weekStart.add(Duration(days: i)).day}',
                        ),
                        selected:
                            selectedDay ==
                            calendarDate(weekStart.add(Duration(days: i))),
                        onSelected: (v) => setState(
                          () => selectedDay = v
                              ? calendarDate(weekStart.add(Duration(days: i)))
                              : null,
                        ),
                      ),
                  ],
                ),
              ],
              if (visiblePlans.length > 1)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    'Combined packing list · ${packingIds.length} unique pieces',
                  ),
                  children: [
                    for (final id in packingIds)
                      CheckboxListTile(
                        title: Text(
                          app.wardrobe
                                  .where((g) => g.id == id)
                                  .firstOrNull
                                  ?.name ??
                              'Unavailable piece',
                        ),
                        value: visiblePlans
                            .where((p) => p.itemIds.contains(id))
                            .every((p) => p.packedIds.contains(id)),
                        onChanged: saving
                            ? null
                            : (v) => action(
                                () => app.packForPlans(
                                  visiblePlans.map((p) => p.id).toSet(),
                                  id,
                                  v ?? false,
                                ),
                              ),
                      ),
                  ],
                ),
              const SizedBox(height: 12),

              FilledButton.icon(
                onPressed: saving ? null : () => editPlan(),
                icon: const Icon(Icons.add),
                label: const Text('Plan an outfit or trip'),
              ),
              if (visiblePlans.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Text(
                    'Choose a date and pieces from your wardrobe. Planned outfits do not count as worn until you confirm.',
                  ),
                ),
              for (final plan in visiblePlans)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${plan.date} · ${plan.occasion}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        plan.title,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      SizedBox(
                        height: 210,
                        child: LookComposition(
                          app.wardrobe
                              .where((g) => plan.itemIds.contains(g.id))
                              .toList(),
                          background: Theme.of(
                            context,
                          ).colorScheme.surfaceContainerLow,
                        ),
                      ),
                      Text(
                        '${plan.packedIds.length}/${plan.itemIds.length} packed · ${plan.worn ? 'Wear recorded' : 'Not yet worn'}',
                      ),
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: const Text('Packing checklist'),
                        children: [
                          if (plan.itemIds.isEmpty)
                            const Text(
                              'The referenced pieces were removed. Edit this plan.',
                            ),
                          for (final id in plan.itemIds)
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                app.wardrobe
                                        .where((g) => g.id == id)
                                        .firstOrNull
                                        ?.name ??
                                    'Unavailable piece',
                              ),
                              value: plan.packedIds.contains(id),
                              onChanged: saving
                                  ? null
                                  : (v) => action(
                                      () => app.saveLifestyle(
                                        app.lifestyle.copy(
                                          plans: [
                                            for (final p in app.lifestyle.plans)
                                              p.id == plan.id
                                                  ? p.copy(
                                                      packedIds: v == true
                                                          ? [...p.packedIds, id]
                                                          : p.packedIds
                                                                .where(
                                                                  (i) =>
                                                                      i != id,
                                                                )
                                                                .toList(),
                                                    )
                                                  : p,
                                          ],
                                        ),
                                      ),
                                    ),
                            ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          FilledButton(
                            onPressed: saving || plan.worn
                                ? null
                                : () => action(() => app.logPlan(plan)),
                            child: Text(
                              plan.worn ? 'Recorded' : 'Mark as worn',
                            ),
                          ),
                          TextButton(
                            onPressed: saving || plan.worn
                                ? null
                                : () => editPlan(existing: plan),
                            child: const Text('Edit plan'),
                          ),
                          TextButton(
                            onPressed: saving
                                ? null
                                : () async {
                                    if (await confirm(
                                      context,
                                      'Remove this plan?',
                                      'Recorded wear remains in history.',
                                    ))
                                      await action(() => app.removePlan(plan));
                                  },
                            child: const Text('Remove plan'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
            if (section == 1) ...[
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Least recorded'),
                    selected: !mostUsed,
                    onSelected: (_) => setState(() => mostUsed = false),
                  ),
                  ChoiceChip(
                    label: const Text('Most recorded'),
                    selected: mostUsed,
                    onSelected: (_) => setState(() => mostUsed = true),
                  ),
                ],
              ),

              Text(
                '${(app.lifestyle.utilization(app.wardrobe) * 100).toStringAsFixed(0)}% of active pieces have a recorded wear-day',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              const Text(
                'Based only on your explicit logs, not inferred usage. Missing history does not mean a garment has never been worn. Cost per wear uses recorded price divided by distinct recorded wear-days.',
              ),
              for (final g in active) ...[
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  leading: SizedBox(
                    width: 60,
                    height: 70,
                    child: GarmentArt(g),
                  ),
                  title: Text(g.name),
                  subtitle: Text(
                    '${app.lifestyle.wearCount(g.id)} recorded wear-days${app.lifestyle.costPerWear(g.id) == null ? ' · cost per wear unavailable' : ' · ${app.lifestyle.purchases.firstWhere((p) => p.itemId == g.id).currency} ${app.lifestyle.costPerWear(g.id)!.toStringAsFixed(2)} / wear-day'}',
                  ),
                  trailing: IconButton(
                    tooltip: 'Record cost for ${g.name}',
                    onPressed: saving ? null : () => purchase(g.id),
                    icon: const Icon(Icons.edit_note),
                  ),
                ),
                if (app.lifestyle.purchases.any((p) => p.itemId == g.id))
                  TextButton(
                    onPressed: saving
                        ? null
                        : () => action(
                            () => app.saveLifestyle(
                              app.lifestyle.copy(
                                purchases: app.lifestyle.purchases
                                    .where((p) => p.itemId != g.id)
                                    .toList(),
                              ),
                            ),
                          ),
                    child: const Text('Remove recorded cost'),
                  ),
              ],
            ],
            if (section == 2) ...[
              if (app.lifestyle.wears.isEmpty)
                const Text(
                  'No wear logged yet. Confirm a past or today’s plan to begin.',
                ),
              for (final wear in app.lifestyle.wears.reversed)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  title: Text(wear.date),
                  subtitle: Text(
                    wear.itemIds
                        .map(
                          (id) =>
                              app.wardrobe
                                  .where((g) => g.id == id)
                                  .firstOrNull
                                  ?.name ??
                              'Removed piece',
                        )
                        .join(' · '),
                  ),
                  trailing: IconButton(
                    tooltip: 'Remove wear record',
                    icon: const Icon(Icons.undo),
                    onPressed: saving
                        ? null
                        : () async {
                            if (await confirm(
                              context,
                              'Undo this wear record?',
                              'Wear-day counts and cost-per-wear will be recalculated.',
                            ))
                              await action(() => app.removeWear(wear));
                          },
                  ),
                ),
            ],
          ],
        );
      },
    ),
  );
}
