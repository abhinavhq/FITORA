import 'project_library.dart';
import 'package:flutter/material.dart';
import '../core/atelier.dart';
import '../core/controller.dart';
import '../core/api.dart';
import '../design/components.dart';
import 'garment_creator.dart';
import 'creative_lab.dart';
import 'everyday.dart';
import 'magazine.dart';

Future<void> openCreateHub(
  BuildContext context,
  AppController app,
  VoidCallback openStudio,
) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => CreateHubPage(app: app, openStudio: openStudio),
  ),
);

class CreateHubPage extends StatefulWidget {
  final AppController app;
  final VoidCallback openStudio;
  const CreateHubPage({super.key, required this.app, required this.openStudio});
  @override
  State<CreateHubPage> createState() => _CreateHubPageState();
}

class _CreateHubPageState extends State<CreateHubPage> {
  late String scope;
  String? error;
  bool busy = false;
  AppController get app => widget.app;
  @override
  void initState() {
    super.initState();
    scope = app.workspace;
  }

  Future<void> act(Future<void> Function() work) async {
    setState(() => busy = true);
    try {
      if (scope != app.workspace) throw StateError('Workspace changed.');
      await work();
    } catch (e) {
      if (mounted) setState(() => error = FitoraApi.error(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Create / your atelier')),
    body: ListenableBuilder(
      listenable: app,
      builder: (context, _) => scope != app.workspace
          ? const Center(
              child: Text('Workspace changed. Return and reopen Create.'),
            )
          : Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.folder_open_outlined), title: const Text('Project Library'), subtitle: const Text('Search and resume your actual editions, designs and drafts'), onTap: () => openProjectLibrary(context, app)),
                    const Eyebrow('AN IDEA IS ONLY THE BEGINNING'),
                    const SizedBox(height: 12),
                    Text(
                      'Make something\nonly you would make.',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.auto_stories_outlined),
                      title: const Text('FITORA Magazine'),
                      subtitle: const Text(
                        'Private editorial editions · page layouts, revisions, PNG and PDF',
                      ),
                      trailing: const Icon(Icons.north_east),
                      onTap: () => openMagazine(context, app),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.checkroom),
                      title: const Text('Outfit Studio'),
                      subtitle: const Text(
                        'Your real 2D wardrobe canvas, transforms, layering and exports',
                      ),
                      trailing: const Icon(Icons.north_east),
                      onTap: () {
                        Navigator.of(context).popUntil((r) => r.isFirst);
                        widget.openStudio();
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.draw_outlined),
                      title: const Text('Garment Creator Lab'),
                      subtitle: const Text(
                        'Original 2D concepts · shapes, color, prints, lettering and versions',
                      ),
                      trailing: const Icon(Icons.north_east),
                      onTap: () => openGarmentCreator(context, app),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.shuffle),
                      title: const Text('Experiment Lab'),
                      subtitle: const Text(
                        'Roulette, Remix, aesthetic fusions and moodboards',
                      ),
                      trailing: const Icon(Icons.north_east),
                      onTap: () =>
                          openCreativeLab(context, app, widget.openStudio),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.inventory_2_outlined),
                      title: const Text('Everyday wardrobe'),
                      subtitle: const Text(
                        'Capsules, laundry, wishlist, style journal and Fashion Wrapped',
                      ),
                      trailing: const Icon(Icons.north_east),
                      onTap: () =>
                          openEveryday(context, app, widget.openStudio),
                    ),
                    const SizedBox(height: 24),
                    const SectionTitle('Your design collections'),
                    const Text(
                      'Saved 2D concepts are separate from owned clothing. Opening or duplicating one never adds a garment to your wardrobe.',
                    ),
                    if (error != null)
                      Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    if (busy) const LinearProgressIndicator(),
                    if (app.atelier.designs.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          'Save a version in Garment Creator to start a collection.',
                        ),
                      ),
                    for (final collection
                        in app.atelier.designs
                            .map((d) => d.collection)
                            .toSet()) ...[
                      SectionTitle(collection),
                      for (final design in app.atelier.designs.where(
                        (d) => d.collection == collection,
                      ))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                height: 260,
                                child: AspectRatio(
                                  aspectRatio: 1,
                                  child: GarmentCanvas(design),
                                ),
                              ),
                              Text(
                                design.name,
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineSmall,
                              ),
                              Text(
                                '${design.template} · ${design.pattern} · ${(app.atelier.versions[design.id] ?? []).length} saved versions',
                              ),
                              Wrap(
                                spacing: 8,
                                children: [
                                  TextButton(
                                    onPressed: () => openGarmentCreator(
                                      context,
                                      app,
                                      design: design,
                                    ),
                                    child: const Text('Edit design'),
                                  ),
                                  TextButton(
                                    onPressed: busy
                                        ? null
                                        : () => act(() async {
                                            final duplicate = design.copy(
                                              id: 'design-${DateTime.now().microsecondsSinceEpoch}',
                                              name:
                                                  '${design.name.length > 68 ? design.name.substring(0, 68) : design.name} copy',
                                            );
                                            await app.saveAtelier(
                                              app.atelier.copy(
                                                designs: [
                                                  duplicate,
                                                  ...app.atelier.designs,
                                                ],
                                              ),
                                            );
                                          }),
                                    child: const Text('Duplicate design'),
                                  ),
                                  TextButton(
                                    onPressed: busy
                                        ? null
                                        : () async {
                                            final yes = await showDialog<bool>(
                                              context: context,
                                              builder: (c) => AlertDialog(
                                                title: const Text(
                                                  'Remove saved design and versions?',
                                                ),
                                                content: const Text(
                                                  'An existing draft remains available separately.',
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () =>
                                                        Navigator.pop(c, false),
                                                    child: const Text('Cancel'),
                                                  ),
                                                  TextButton(
                                                    onPressed: () =>
                                                        Navigator.pop(c, true),
                                                    child: const Text('Remove'),
                                                  ),
                                                ],
                                              ),
                                            );
                                            if (yes == true)
                                              await act(() async {
                                                final versions =
                                                    Map<
                                                        String,
                                                        List<DesignVersion>
                                                      >.from(
                                                        app.atelier.versions,
                                                      )
                                                      ..remove(design.id);
                                                await app.saveAtelier(
                                                  app.atelier.copy(
                                                    designs: app.atelier.designs
                                                        .where(
                                                          (d) =>
                                                              d.id != design.id,
                                                        )
                                                        .toList(),
                                                    versions: versions,
                                                  ),
                                                );
                                              });
                                          },
                                    child: const Text('Remove saved design'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
    ),
  );
}
