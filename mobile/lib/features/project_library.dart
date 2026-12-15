import 'dart:convert';
import '../core/style_signature.dart';
import 'package:flutter/material.dart';
import '../core/controller.dart';
import '../core/magazine.dart';
import '../core/closet.dart';
import '../core/project_library.dart';
import '../design/components.dart';
import '../design/motion.dart';
import 'magazine.dart';
import 'garment_creator.dart';
import 'moodboards.dart';
import 'studio.dart';
import 'style_signature.dart';
import 'digital_closet.dart';

Future<void> openProjectLibrary(BuildContext context, AppController app) =>
    Navigator.of(
      context,
    ).push(CozyPageRoute<void>(builder: (_) => ProjectLibraryPage(app: app)));

class ProjectLibraryPage extends StatefulWidget {
  final AppController app;
  const ProjectLibraryPage({super.key, required this.app});
  @override
  State<ProjectLibraryPage> createState() => _ProjectLibraryPageState();
}

class _ProjectLibraryPageState extends State<ProjectLibraryPage> {
  late final scope = widget.app.workspace;
  final query = TextEditingController();
  ProjectKind? filter;
  int visible = 20;
  String? issue;
  bool opening = false;
  AppController get app => widget.app;
  bool get sameScope => scope == app.workspace;
  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  List<ProjectEntry> index(List<String> warnings) {
    final rows = <ProjectEntry>[
      for (final design in app.atelier.designs)
        ProjectEntry(
          ProjectKind.design,
          design.id,
          design.name,
          '${design.collection} · ${design.template} · ${app.atelier.versions[design.id]?.length ?? 0} saved revisions',
        ),
      if (app.atelier.draft case final draft?)
        ProjectEntry(
          ProjectKind.designDraft,
          draft.id,
          draft.name,
          'Current working design · ${draft.template}',
        ),
      for (final board in app.creative.boards)
        ProjectEntry(
          ProjectKind.moodboard,
          board.id,
          board.name,
          '${board.itemIds.length} garment references · ${board.note}',
        ),
      if (app.pieces.isNotEmpty)
        ProjectEntry(
          ProjectKind.studio,
          'current',
          app.draftName,
          '${app.pieces.length} placed garments · current 2D canvas',
        ),
    ];
    try {
      for (final edition in MagazineStore(
        app.prefs,
        scope,
        () => app.workspace,
      ).load()) {
        rows.add(
          ProjectEntry(
            ProjectKind.magazine,
            edition.id,
            edition.title.isEmpty ? 'Untitled edition' : edition.title,
            '${edition.pages.length} ${edition.pages.length == 1 ? 'page' : 'pages'} · ${edition.revisions.length} saved revisions · local only',
          ),
        );
      }
    } catch (_) {
      warnings.add(
        'Magazine data could not be indexed. Its saved data has not been changed.',
      );
    }
    try {
      if (app.prefs.containsKey('workspace.$scope.closet.v1')) {
        final closet = ClosetStore(
          app.prefs,
          scope,
          () => app.workspace,
        ).load();
        rows.add(
          ProjectEntry(
            ProjectKind.closet,
            'current',
            'My Digital Closet',
            '${closet.sections.length} sections · ${closet.palette} · local layout',
          ),
        );
      }
    } catch (_) {
      warnings.add(
        'Closet data could not be indexed. Its saved data has not been changed.',
      );
    }
    if (app.prefs.containsKey('workspace.$scope.styleSignature')) {
      try {
        // Validate the saved source rather than indexing a corrupt default.
        final raw = app.prefs.getString('workspace.$scope.styleSignature')!;
        final signature = StyleSignature.fromJson(jsonDecode(raw));
        rows.add(
          ProjectEntry(
            ProjectKind.signature,
            'current',
            'My Style Signature',
            '${signature.monogram} · ${signature.frame} · local only',
          ),
        );
      } catch (_) {
        warnings.add(
          'Style Signature data could not be indexed. Its saved data has not been changed.',
        );
      }
    }
    return rows;
  }

  Future<void> open(ProjectEntry entry) async {
    if (opening || !sameScope) return;
    setState(() {
      opening = true;
      issue = null;
    });
    try {
      final current = index(
        [],
      ).where((row) => row.key == entry.key).firstOrNull;
      if (current == null)
        throw StateError(
          'Project is no longer available. Refresh the library.',
        );
      switch (entry.kind) {
        case ProjectKind.magazine:
          final store = MagazineStore(app.prefs, scope, () => app.workspace);
          final edition = store.load().firstWhere((e) => e.id == entry.id);
          await Navigator.of(context).push(
            CozyPageRoute<void>(
              builder: (_) =>
                  MagazineEditor(app: app, store: store, initial: edition),
            ),
          );
        case ProjectKind.design:
          final design = app.atelier.designs.firstWhere(
            (d) => d.id == entry.id,
          );
          await openGarmentCreator(context, app, design: design);
        case ProjectKind.designDraft:
          await openGarmentCreator(context, app);
        case ProjectKind.moodboard:
          await editMoodboard(
            context,
            app,
            existing: app.creative.boards.firstWhere((b) => b.id == entry.id),
          );
        case ProjectKind.studio:
          await Navigator.of(context).push(
            CozyPageRoute<void>(
              builder: (_) => ListenableBuilder(
                listenable: app,
                builder: (context, _) => Scaffold(
                  appBar: AppBar(title: const Text('Resume outfit draft')),
                  body: sameScope
                      ? StudioPage(app: app)
                      : const Center(
                          child: Text('Workspace changed. Close this editor.'),
                        ),
                ),
              ),
            ),
          );
        case ProjectKind.closet:
          await openDigitalCloset(context, app);
        case ProjectKind.signature:
          await openStyleSignature(context, app);
      }
    } catch (_) {
      if (mounted)
        setState(
          () => issue =
              'Project could not be opened. Check the active workspace and reload. Saved data has not been replaced.',
        );
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Project Library'),
      actions: [
        IconButton(
          tooltip: 'Refresh project library',
          onPressed: opening
              ? null
              : () => setState(() {
                  visible = 20;
                  issue = null;
                }),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        if (!sameScope)
          return const Center(
            child: Text(
              'Workspace changed. Return and reopen Project Library.',
            ),
          );
        final warnings = <String>[];
        final projects = index(warnings);
        final results = searchProjects(projects, query.text, kind: filter);
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Eyebrow('THE THREAD BETWEEN YOUR IDEAS'),
                const SizedBox(height: 12),
                Text(
                  'Pick up where\nyou left a thought.',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your existing projects, connected. Resume the real editor. Existing editor autosave and draft rules still apply. Only the active workspace and currently loaded records are indexed.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: query,
                  maxLength: 100,
                  decoration: InputDecoration(
                    labelText: 'Search your projects',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      tooltip: 'Clear project search',
                      onPressed: () => setState(() {
                        query.clear();
                        visible = 20;
                      }),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                  onChanged: (_) => setState(() => visible = 20),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('All projects'),
                      selected: filter == null,
                      onSelected: (_) => setState(() {
                        filter = null;
                        visible = 20;
                      }),
                    ),
                    for (final kind in ProjectKind.values)
                      ChoiceChip(
                        label: Text(ProjectEntry(kind, '', '', '').typeLabel),
                        selected: filter == kind,
                        onSelected: (_) => setState(() {
                          filter = kind;
                          visible = 20;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${results.length} matching ${results.length == 1 ? 'project' : 'projects'} · alphabetical, not a recency ranking',
                ),
                const Text(
                  'Magazine, Closet and Signature remain local-only. Other project types follow their existing guest/account storage. This library does not add synchronization or include more data in Project Backup.',
                ),
                for (final warning in warnings)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      warning,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (issue != null)
                  Text(
                    issue!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                if (results.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Text(
                      projects.isEmpty
                          ? 'No saved projects yet. Create an edition, design or moodboard, or save a local layout/signature first.'
                          : 'No projects match these words and filters. Clear search or choose another type.',
                    ),
                  ),
                for (final row in results.take(visible))
                  ListTile(
                    key: ValueKey('project-${row.key}'),
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    leading: Icon(switch (row.kind) {
                      ProjectKind.magazine => Icons.auto_stories_outlined,
                      ProjectKind.moodboard => Icons.dashboard_outlined,
                      ProjectKind.studio => Icons.checkroom_outlined,
                      ProjectKind.closet => Icons.door_sliding_outlined,
                      ProjectKind.signature => Icons.draw_outlined,
                      _ => Icons.design_services_outlined,
                    }),
                    title: Text(row.title),
                    subtitle: Text(
                      '${row.typeLabel} · ${row.detail}',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.arrow_forward),
                    onTap: opening ? null : () => open(row),
                  ),
                if (results.length > visible)
                  TextButton(
                    onPressed: () => setState(() => visible += 20),
                    child: Text(
                      'Show more projects (${results.length - visible} remaining)',
                    ),
                  ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    ),
  );
}
