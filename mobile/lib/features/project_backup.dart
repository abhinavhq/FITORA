import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/controller.dart';
import '../core/project_backup.dart';
import '../core/export_card.dart'
    if (dart.library.js_interop) '../core/export_card_web.dart'
    as output;
import '../design/components.dart';

Future<void> openProjectBackup(BuildContext context, AppController app) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ProjectBackupPage(app: app)),
    );

class ProjectBackupPage extends StatefulWidget {
  final AppController app;
  final Future<void> Function(Uint8List, String, String)? exporter;
  const ProjectBackupPage({super.key, required this.app, this.exporter});
  @override
  State<ProjectBackupPage> createState() => _ProjectBackupPageState();
}

class _ProjectBackupPageState extends State<ProjectBackupPage> {
  late final store = ProjectBackupStore(
    widget.app.prefs,
    widget.app.workspace,
    () => widget.app.workspace,
  );
  final input = TextEditingController();
  final selected = projectModules.keys.toSet();
  ProjectBackup? reviewed;
  final snapshots = <String, String?>{};
  String? module, error, notice;
  bool busy = false;
  bool get sameScope => store.scope == widget.app.workspace;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void invalidate() => setState(() {
    reviewed = null;
    snapshots.clear();
    module = null;
    notice = null;
    error = null;
  });
  void review() {
    if (busy || !sameScope) return;
    try {
      final backup = ProjectBackup.decode(input.text);
      snapshots.clear();
      for (final key in backup.modules.keys) {
        snapshots[key] = store.snapshot(key);
      }
      setState(() {
        reviewed = backup;
        module = backup.modules.keys.first;
        error = null;
        notice = null;
      });
    } catch (_) {
      setState(() {
        reviewed = null;
        module = null;
        error =
            'Backup could not be reviewed. Use supported FITORA project JSON, up to 2 MB.';
      });
    }
  }

  Future<void> export() async {
    if (busy || !sameScope) return;
    setState(() {
      busy = true;
      error = null;
      notice = null;
    });
    try {
      final backup = await store.export(selected);
      store.checkScope();
      await (widget.exporter ?? output.exportBytes)(
        Uint8List.fromList(utf8.encode(backup.encode())),
        'fitora-local-projects.json',
        'application/json',
      );
      if (mounted && sameScope)
        setState(
          () => notice =
              'Backup handed to download/share. Keep the file somewhere private.',
        );
    } catch (_) {
      if (mounted)
        setState(
          () => error =
              'Export failed. Save a selected project first and check device storage. No backup was confirmed.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> restore() async {
    final backup = reviewed, selectedModule = module;
    if (busy || !sameScope || backup == null || selectedModule == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Replace ${projectModules[selectedModule]}?'),
        content: const Text(
          'This replaces the selected local document, including its saved revisions. Other projects and cloud records stay unchanged. Export your current projects first if you need an undo copy.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Replace local project'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || !sameScope) return;
    setState(() {
      busy = true;
      error = null;
      notice = null;
    });
    try {
      await store.restore(backup, selectedModule, snapshots[selectedModule]);
      if (sameScope && selectedModule == 'signature')
        widget.app.refreshStyleSignature();
      if (mounted && sameScope)
        setState(() {
          reviewed = null;
          module = null;
          snapshots.clear();
          notice =
              'Selected local project restored. Reopen its editor to see the restored version.';
        });
    } catch (e) {
      if (mounted)
        setState(
          () => error = e is StateError
              ? e.message.toString()
              : 'Restore failed. Review the backup again; no successful restore was confirmed.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Project Backup')),
    body: ListenableBuilder(
      listenable: widget.app,
      builder: (context, _) => !sameScope
          ? const Center(
              child: Text(
                'Workspace changed. Return and reopen Project Backup.',
              ),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    const Eyebrow('YOUR WORK, WITH YOU'),
                    const SizedBox(height: 12),
                    Text(
                      'Keep a little\nof your world.',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'A portable local-project archive for Magazine, Closet layouts and Style Signature. New exports include SHA-256 content checksums to detect accidental corruption. This is a manual backup, separate from cloud sync and server privacy exports.',
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'The file contains private writing, monograms and garment reference IDs. It is not encrypted. Wardrobe records, photographs, outfit drafts, journals, AI chats, account details and theme settings are excluded. Referenced clothing must already exist in the destination workspace.',
                    ),
                    for (final entry in projectModules.entries)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(entry.value),
                        value: selected.contains(entry.key),
                        onChanged: busy
                            ? null
                            : (v) => setState(() {
                                if (v == true) {
                                  selected.add(entry.key);
                                } else {
                                  selected.remove(entry.key);
                                }
                              }),
                      ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton.icon(
                        onPressed: busy || selected.isEmpty ? null : export,
                        icon: const Icon(Icons.download_outlined),
                        label: const Text('Export selected projects'),
                      ),
                    ),
                    const Divider(height: 40),
                    Text(
                      'Restore with a review.',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Paste the JSON from an exported backup. Review first, then replace one selected document. Other documents are not touched. Close other tabs/editors first; cross-tab writes are not coordinated.',
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const ValueKey('backup-json'),
                      controller: input,
                      enabled: !busy,
                      minLines: 4,
                      maxLines: 7,
                      maxLength: backupLimit,
                      decoration: const InputDecoration(
                        labelText: 'Backup JSON',
                        alignLabelWithHint: true,
                      ),
                      onChanged: (_) => invalidate(),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: busy
                              ? null
                              : () async {
                                  final data = await Clipboard.getData(
                                    Clipboard.kTextPlain,
                                  );
                                  if (!mounted || !sameScope) return;
                                  if ((data?.text?.length ?? 0) > backupLimit) {
                                    setState(
                                      () => error =
                                          'Clipboard backup exceeds the 2 MB limit.',
                                    );
                                    return;
                                  }
                                  input.text = data?.text ?? '';
                                  invalidate();
                                },
                          child: const Text('Paste from clipboard'),
                        ),
                        OutlinedButton(
                          onPressed: busy ? null : review,
                          child: const Text('Review backup'),
                        ),
                      ],
                    ),
                    if (reviewed != null) ...[
                      Text(
                        reviewed!.integrityChecked
                            ? 'Content checksums verified. This does not prove who created the file; it is not encryption.'
                            : 'Legacy version 1: no content checksums. Review the source carefully; exporting again upgrades the archive format.',
                      ),
                      const SizedBox(height: 20),
                      Text('Exported ${reviewed!.createdAt}'),
                      for (final key in reviewed!.modules.keys)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(projectModules[key]!),
                          subtitle: Text(
                            '${reviewed!.summary(key)}. ${snapshots[key] == null ? 'No existing saved document.' : 'Replaces an existing local document.'}',
                          ),
                        ),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        key: ValueKey(reviewed),
                        initialValue: module,
                        decoration: const InputDecoration(
                          labelText: 'Document to restore',
                        ),
                        items: [
                          for (final key in reviewed!.modules.keys)
                            DropdownMenuItem(
                              value: key,
                              child: Text(
                                projectModules[key]!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: busy
                            ? null
                            : (v) => setState(() => module = v),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FilledButton(
                          onPressed: busy ? null : restore,
                          child: const Text('Restore selected document'),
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
                    if (notice != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(notice!),
                      ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    ),
  );
}
