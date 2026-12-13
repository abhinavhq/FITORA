import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../design/components.dart';
import '../design/motion.dart';
import 'workflows.dart';
import 'digital_closet.dart';

class WardrobePage extends StatefulWidget {
  final AppController app;
  const WardrobePage({super.key, required this.app});
  @override
  State<WardrobePage> createState() => _WardrobePageState();
}

class _WardrobePageState extends State<WardrobePage> {
  String query = '', group = 'All';
  bool compact = false;
  @override
  Widget build(BuildContext context) {
    final app = widget.app,
        palette = widget.app.palette(Theme.of(context).brightness);
    final items = app.wardrobe
        .where(
          (g) =>
              (group == 'Archived' ? g.archived : !g.archived) &&
              (group == 'All' ||
                  group == 'Archived' ||
                  (group == 'Favorites' ? g.favorite : g.group == group)) &&
              '${g.name} ${g.category} ${g.color}'.toLowerCase().contains(
                query.toLowerCase(),
              ),
        )
        .toList();
    return RefreshIndicator(
      onRefresh: () async {
        await app.perform(app.refresh);
        if (context.mounted) {
          showCozyToast(context, 'Wardrobe refreshed.');
        }
      },
      child: ListView(
        key: const PageStorageKey('wardrobe-scroll'),
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 112),
        children: [
          const Eyebrow('THE THINGS YOU LOVE'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Your wardrobe.',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ),
              IconButton(
                tooltip: compact ? 'Editorial grid' : 'Compact grid',
                onPressed: () => setState(() => compact = !compact),
                icon: Icon(
                  compact ? Icons.grid_view : Icons.view_module_outlined,
                ),
              ),
              IconButton.filled(
                tooltip: 'Add clothing',
                onPressed: () => editGarment(context, app),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${app.wardrobe.where((g) => !g.archived).length} pieces. Endless ways to wear them.${app.guest ? ' Sample workspace.' : ''}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => openDigitalCloset(context, app),
            icon: const Icon(Icons.door_sliding_outlined),
            label: const Text('Open Digital Closet Twin'),
          ),
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Find a piece, color, or category…',
            ),
            onChanged: (v) => setState(() => query = v),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children:
                  [
                        'All',
                        'Tops',
                        'Bottoms',
                        'Layers',
                        'One-pieces',
                        'Traditional',
                        'Active & lounge',
                        'Other',
                        'Shoes',
                        'Accessories',
                        'Favorites',
                        'Archived',
                      ]
                      .map(
                        (g) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(g),
                            selected: group == g,
                            onSelected: (_) => setState(() => group = g),
                          ),
                        ),
                      )
                      .toList(),
            ),
          ),
          const SizedBox(height: 24),
          if (items.isEmpty)
            EmptyState(
              title: 'A little room for possibility.',
              body: query.isNotEmpty
                  ? 'No pieces match this search. Try another color or category.'
                  : 'Add your clothing, one favorite at a time.',
              action: 'Add a piece',
              onTap: () => editGarment(context, app),
            )
          else
            LayoutBuilder(
              builder: (context, box) {
                final columns = box.maxWidth > 1000
                    ? (compact ? 6 : 4)
                    : box.maxWidth > 650
                    ? (compact ? 4 : 3)
                    : (compact ? 3 : 2);
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 24,
                    childAspectRatio: compact ? .7 : .73,
                  ),
                  itemBuilder: (context, i) => CozyStaggerReveal(
                    key: ValueKey('wardrobe-${items[i].id}'),
                    index: i,
                    stepDelay: const Duration(milliseconds: 35),
                    child: GarmentCard(
                      items[i],
                      background: i % 3 == 0
                          ? palette.soft.withValues(alpha: .45)
                          : palette.surface,
                      onTap: () => showGarment(context, app, items[i]),
                      favorite: () => app.perform(
                        () => app.saveGarment(
                          items[i].copy(favorite: !items[i].favorite),
                          editing: true,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => analyzePhoto(context, app),
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: const Text('Add from a photograph'),
          ),
        ],
      ),
    );
  }
}
