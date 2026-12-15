import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../core/controller.dart';
import '../core/magazine.dart';
import '../core/magazine_pdf.dart';
import '../core/models.dart';
import '../core/export_card.dart'
    if (dart.library.js_interop) '../core/export_card_web.dart'
    as output;
import '../design/components.dart';
import '../design/garment_art.dart';
import '../design/style_signature.dart';
import 'dialogs.dart';

int _serial = 0;
String _id() => 'edit_${DateTime.now().microsecondsSinceEpoch}_${_serial++}';

Future<void> openMagazine(BuildContext context, AppController app) =>
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => MagazineLibrary(app: app)));

/// Original print composition shared by the screen and raster export.
class MagazineCanvas extends StatelessWidget {
  final MagazineEdition edition;
  final int index;
  final List<Garment> wardrobe;
  const MagazineCanvas({
    super.key,
    required this.edition,
    required this.index,
    required this.wardrobe,
  });
  @override
  Widget build(BuildContext context) {
    final page = edition.pages[index];
    final ink = page.palette == 'Ink'
        ? const Color(0xFFF8F2E6)
        : const Color(0xFF30231E);
    final paper = page.palette == 'Ink'
        ? const Color(0xFF282923)
        : page.palette == 'Sage'
        ? const Color(0xFFE3E8DD)
        : const Color(0xFFF4EDE1);
    final accent = page.palette == 'Ink'
        ? const Color(0xFFD8B28C)
        : const Color(0xFF96442D);
    final garments = [
      for (final id in page.itemIds)
        wardrobe.where((g) => g.id == id).firstOrNull,
    ];
    Widget art(Garment? g) => Container(
      color: const Color(0xFFF8F4ED),
      padding: const EdgeInsets.all(12),
      child: g == null
          ? const Center(
              child: Text(
                'Piece unavailable',
                style: TextStyle(color: Color(0xFF30231E)),
              ),
            )
          : GarmentArt(g),
    );
    return DefaultTextStyle(
      style: TextStyle(
        fontFamily: 'Manrope',
        fontSize: 14,
        color: ink,
        decoration: TextDecoration.none,
      ),
      child: MediaQuery.withNoTextScaling(
        child: SizedBox(
          width: 540,
          height: 756,
          child: ColoredBox(
            color: paper,
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'FITORA / MAGAZINE',
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          color: ink,
                          fontSize: 12,
                          letterSpacing: 3,
                        ),
                      ),
                      Text(
                        'PRIVATE EDITION',
                        style: TextStyle(
                          color: ink,
                          fontSize: 9,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Divider(color: ink, height: 1),
                  ),
                  Text(
                    page.heading.isEmpty
                        ? 'An unfinished thought.'
                        : page.heading,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Playfair',
                      color: ink,
                      fontSize: page.layout == 'Cover' ? 48 : 34,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (page.layout == 'Editorial' && page.body.isNotEmpty)
                    Text(
                      page.body,
                      maxLines: 9,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: ink, fontSize: 13, height: 1.5),
                    ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: garments.isEmpty
                        ? Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(28),
                            decoration: BoxDecoration(
                              border: Border.all(color: accent),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: SizedBox(
                                width: 360,
                                height: 220,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Icon(
                                      Icons.auto_stories_outlined,
                                      size: 48,
                                      color: accent,
                                    ),
                                    Text(
                                      'YOUR STYLE.\nYOUR STORY.',
                                      style: TextStyle(
                                        color: accent,
                                        fontFamily: 'Playfair',
                                        fontSize: 32,
                                      ),
                                    ),
                                    Text(
                                      'Choose wardrobe pieces or keep this as a text-led page.',
                                      style: TextStyle(
                                        color: ink,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : page.layout == 'Contact sheet'
                        ? LayoutBuilder(
                            builder: (context, bounds) {
                              final rows = (garments.length / 2).ceil();
                              return GridView.count(
                                physics: const NeverScrollableScrollPhysics(),
                                padding: EdgeInsets.zero,
                                crossAxisCount: 2,
                                mainAxisSpacing: 10,
                                crossAxisSpacing: 10,
                                childAspectRatio:
                                    ((bounds.maxWidth - 10) / 2) /
                                    ((bounds.maxHeight - (rows - 1) * 10) /
                                        rows),
                                children: garments.map(art).toList(),
                              );
                            },
                          )
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(flex: 3, child: art(garments.first)),
                              if (garments.length > 1) ...[
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 2,
                                  child: Column(
                                    children: [
                                      for (
                                        var i = 1;
                                        i < garments.length;
                                        i++
                                      ) ...[
                                        Expanded(child: art(garments[i])),
                                        if (i < garments.length - 1)
                                          const SizedBox(height: 10),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                  ),
                  const SizedBox(height: 18),
                  if (page.layout != 'Editorial' && page.body.isNotEmpty)
                    Text(
                      page.body,
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: ink, fontSize: 13, height: 1.4),
                    ),
                  const SizedBox(height: 14),
                  Text(
                    edition.title.isEmpty ? 'Untitled edition' : edition.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: accent,
                      fontFamily: 'Playfair',
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          garments.any(
                                (g) => g != null && samplePhoto(g) != null,
                              )
                              ? 'AI-generated samples · editorial inspiration'
                              : 'Loaded photos / illustrations · private edition',
                          style: TextStyle(color: ink, fontSize: 9),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '${index + 1} / ${edition.pages.length}',
                        style: TextStyle(color: ink, fontSize: 11),
                      ),
                      if (page.signature != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: SignatureArt(page.signature!, size: 48),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MagazineLibrary extends StatefulWidget {
  final AppController app;
  const MagazineLibrary({super.key, required this.app});
  @override
  State<MagazineLibrary> createState() => _MagazineLibraryState();
}

class _MagazineLibraryState extends State<MagazineLibrary> {
  late final store = MagazineStore(
    widget.app.prefs,
    widget.app.workspace,
    () => widget.app.workspace,
  );
  List<MagazineEdition> editions = [];
  String? error;
  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    try {
      editions = store.load();
      error = null;
    } catch (_) {
      error =
          'Magazine drafts could not be read. Existing local data has not been replaced.';
    }
  }

  Future<void> edit([MagazineEdition? edition]) async {
    try {
      store.checkScope();
      final next =
          edition ??
          MagazineEdition(
            id: _id(),
            pages: [MagazinePage(id: _id())],
          );
      if (edition == null) await store.save(next);
      if (!mounted) return;
      store.checkScope();
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              MagazineEditor(app: widget.app, store: store, initial: next),
        ),
      );
      if (mounted) setState(reload);
    } catch (_) {
      if (mounted)
        setState(
          () => error =
              'Could not open or save this edition. Check workspace and storage limits.',
        );
    }
  }

  Future<void> importDraft() async {
    final input = TextEditingController();
    String? issue;
    final imported = await showDialog<MagazineEdition>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Import an editable draft'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Paste an exported FITORA magazine JSON file. Import creates a new local copy. Wardrobe references only work in their original workspace.',
                  ),
                  TextField(
                    controller: input,
                    minLines: 4,
                    maxLines: 8,
                    maxLength: 200000,
                    decoration: const InputDecoration(
                      labelText: 'Magazine JSON',
                    ),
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
                try {
                  final draft = MagazineEdition.fromJson(
                    Map<String, dynamic>.from(jsonDecode(input.text)),
                  );
                  Navigator.pop(
                    context,
                    MagazineEdition(
                      id: _id(),
                      title: draft.title,
                      pages: draft.pages,
                      revisions: draft.revisions,
                    ),
                  );
                } catch (_) {
                  update(
                    () => issue =
                        'Invalid or unsupported magazine file. Nothing has been imported.',
                  );
                }
              },
              child: const Text('Import as copy'),
            ),
          ],
        ),
      ),
    );
    // The dialog may retain its TextField through the closing animation.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    input.dispose();
    if (imported == null || !mounted) return;
    try {
      await store.save(imported);
      if (mounted) setState(reload);
    } catch (_) {
      if (mounted)
        setState(
          () => error =
              'Import could not be saved. Check workspace and library limits.',
        );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('FITORA Magazine')),
    body: ListenableBuilder(
      listenable: widget.app,
      builder: (context, _) => store.scope != widget.app.workspace
          ? const Center(
              child: Text('Workspace changed. Return and reopen Magazine.'),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1000),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    const Eyebrow('A PRIVATE PRESS / YOUR POINT OF VIEW'),
                    const SizedBox(height: 16),
                    Text(
                      'An edition\nonly you could make.',
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Turn wardrobe pieces and your own words into an editorial keepsake. Local drafts only; nothing is published or synced. Back up important work with an export.',
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: error == null && editions.length < 10
                          ? () => edit()
                          : null,
                      icon: const Icon(Icons.add),
                      label: const Text('Create an edition'),
                    ),
                    OutlinedButton(
                      onPressed: error == null && editions.length < 10
                          ? importDraft
                          : null,
                      child: const Text('Import editable JSON'),
                    ),
                    if (error != null)
                      Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    const SizedBox(height: 24),
                    if (editions.isEmpty && error == null)
                      const Text(
                        'Your first edition starts with a blank page. No invented memories or statistics.',
                      ),
                    for (final e in editions)
                      Card(
                        child: ListTile(
                          title: Text(
                            e.title.isEmpty ? 'Untitled edition' : e.title,
                          ),
                          subtitle: Text(
                            '${e.pages.length} ${e.pages.length == 1 ? 'page' : 'pages'} · ${e.revisions.length} saved revisions · on this device',
                          ),
                          onTap: () => edit(e),
                          trailing: IconButton(
                            tooltip: 'Delete edition',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              if (!await confirm(
                                context,
                                'Delete this local edition?',
                                'Export it first if you need a copy. This removes this edition and its revisions.',
                              ))
                                return;
                              try {
                                await store.remove(e.id);
                                if (mounted) setState(reload);
                              } catch (_) {
                                if (mounted)
                                  setState(
                                    () => error =
                                        'Deletion failed. Reopen Magazine and try again.',
                                  );
                              }
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    ),
  );
}

class MagazineEditor extends StatefulWidget {
  final AppController app;
  final MagazineStore store;
  final MagazineEdition initial;
  final Future<void> Function(Uint8List, String, String)? exporter;
  const MagazineEditor({
    super.key,
    required this.app,
    required this.store,
    required this.initial,
    this.exporter,
  });
  @override
  State<MagazineEditor> createState() => _MagazineEditorState();
}

class _MagazineEditorState extends State<MagazineEditor> {
  late MagazineEdition edition = widget.initial;
  final title = TextEditingController(),
      heading = TextEditingController(),
      body = TextEditingController();
  final previewKey = GlobalKey();
  final undo = <MagazineEdition>[], redo = <MagazineEdition>[];
  Timer? debounce;
  int selected = 0, revision = 0;
  bool busy = false, dirty = false, leaving = false;
  String? error;
  MagazinePage get page => edition.pages[selected];
  @override
  void initState() {
    super.initState();
    fields();
  }

  void fields() {
    title.text = edition.title;
    heading.text = page.heading;
    body.text = page.body;
  }

  void change(MagazineEdition next, {bool refresh = false}) {
    try {
      widget.store.checkScope();
    } catch (_) {
      setState(() => error = 'Workspace changed. Reopen Magazine.');
      return;
    }
    setState(() {
      undo.add(edition);
      if (undo.length > 40) undo.removeAt(0);
      redo.clear();
      edition = next;
      revision++;
      dirty = true;
      error = null;
      selected = selected.clamp(0, edition.pages.length - 1);
      if (refresh) fields();
    });
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 500), save);
  }

  void updatePage(MagazinePage next) => change(
    edition.copy(
      pages: [
        for (var i = 0; i < edition.pages.length; i++)
          i == selected ? next : edition.pages[i],
      ],
    ),
  );
  Future<void> save() async {
    debounce?.cancel();
    final version = revision, snapshot = edition;
    try {
      await widget.store.save(snapshot);
      if (mounted &&
          revision == version &&
          widget.store.scope == widget.app.workspace)
        setState(() {
          dirty = false;
          error = null;
        });
    } catch (_) {
      if (mounted)
        setState(
          () => error =
              'Draft not saved. Check workspace or device storage, then retry.',
        );
    }
  }

  Future<void> leave() async {
    if (busy || leaving) return;
    await save();
    if (!mounted || dirty) return;
    setState(() => leaving = true);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) Navigator.pop(context);
  }

  Future<void> closeChangedWorkspace() async {
    setState(() => leaving = true);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) Navigator.pop(context);
  }

  Future<void> exportDraft() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await save();
      widget.store.checkScope();
      await (widget.exporter ?? output.exportBytes)(
        Uint8List.fromList(utf8.encode(jsonEncode(edition.toJson()))),
        'fitora-${edition.id}.json',
        'application/json',
      );
    } catch (_) {
      if (mounted)
        setState(
          () => error =
              'Editable export failed. Retry while this workspace is open.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void history(bool backwards) {
    final from = backwards ? undo : redo, to = backwards ? redo : undo;
    if (from.isEmpty) return;
    setState(() {
      to.add(edition);
      edition = from.removeLast();
      selected = selected.clamp(0, edition.pages.length - 1);
      fields();
      revision++;
      dirty = true;
    });
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 500), save);
  }

  Future<void> export(bool pdf) async {
    if (busy) return;
    final original = selected;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await save();
      if (dirty) throw StateError('Save before export');
      final images = <Uint8List>[];
      final indices = pdf
          ? List.generate(edition.pages.length, (i) => i)
          : [selected];
      for (final index in indices) {
        widget.store.checkScope();
        for (final id in edition.pages[index].itemIds) {
          final g = widget.app.wardrobe.where((g) => g.id == id).firstOrNull;
          if (g == null)
            throw StateError(
              'A selected garment was removed. Update this page first.',
            );
          final ImageProvider? image = g.imageUrl != null
              ? NetworkImage(g.imageUrl!)
              : samplePhoto(g) != null
              ? AssetImage(samplePhoto(g)!)
              : null;
          if (image != null) {
            var failed = false;
            await precacheImage(
              image,
              context,
              onError: (_, _) => failed = true,
            ).timeout(const Duration(seconds: 20));
            if (failed)
              throw StateError(
                'A photo could not load. Retry or remove it from the page.',
              );
          }
        }
        if (!mounted) return;
        widget.store.checkScope();
        setState(() => selected = index);
        await WidgetsBinding.instance.endOfFrame;
        final boundary =
            previewKey.currentContext!.findRenderObject()
                as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        try {
          images.add(
            (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!.buffer.asUint8List(),
          );
        } finally {
          image.dispose();
        }
      }
      final bytes = pdf ? await compute(magazinePdf, images) : images.single;
      widget.store.checkScope();
      await (widget.exporter ?? output.exportBytes)(
        bytes,
        'fitora-${edition.id}${pdf ? '' : '-${original + 1}'}.${pdf ? 'pdf' : 'png'}',
        pdf ? 'application/pdf' : 'image/png',
      );
    } catch (e) {
      if (mounted)
        setState(
          () => error = e is StateError
              ? e.message
              : 'Export failed. Your local draft is still available.',
        );
    } finally {
      if (mounted)
        setState(() {
          busy = false;
          selected = original.clamp(0, edition.pages.length - 1);
          fields();
        });
    }
  }

  @override
  void dispose() {
    debounce?.cancel();
    title.dispose();
    heading.dispose();
    body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: leaving,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) leave();
    },
    child: Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: leave),
        title: const Text('The editorial desk'),
      ),
      body: ListenableBuilder(
        listenable: widget.app,
        builder: (context, _) => widget.store.scope != widget.app.workspace
            ? Center(
                child: TextButton(
                  onPressed: closeChangedWorkspace,
                  child: const Text('Workspace changed. Close editor.'),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const Eyebrow('FITORA MAGAZINE / PRIVATE DRAFT'),
                  const SizedBox(height: 12),
                  Text(
                    dirty ? 'Saving changes…' : 'Saved on this device',
                    semanticsLabel: dirty
                        ? 'Unsaved changes'
                        : 'Saved on this device',
                  ),
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  if (dirty && error != null)
                    TextButton(
                      onPressed: save,
                      child: const Text('Retry save'),
                    ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      IconButton(
                        tooltip: 'Undo magazine change',
                        onPressed: !busy && undo.isNotEmpty
                            ? () => history(true)
                            : null,
                        icon: const Icon(Icons.undo),
                      ),
                      IconButton(
                        tooltip: 'Redo magazine change',
                        onPressed: !busy && redo.isNotEmpty
                            ? () => history(false)
                            : null,
                        icon: const Icon(Icons.redo),
                      ),
                      OutlinedButton(
                        onPressed: busy
                            ? null
                            : () {
                                change(
                                  edition.copy(
                                    revisions: [
                                      MagazineRevision(
                                        edition.title,
                                        DateTime.now()
                                            .toUtc()
                                            .toIso8601String(),
                                        edition.pages,
                                      ),
                                      ...edition.revisions,
                                    ].take(6).toList(),
                                  ),
                                );
                              },
                        child: const Text('Save revision'),
                      ),
                      FilledButton(
                        onPressed: busy ? null : () => export(false),
                        child: const Text('Export page PNG'),
                      ),
                      OutlinedButton(
                        onPressed: busy ? null : () => export(true),
                        child: const Text('Export edition PDF'),
                      ),
                      OutlinedButton(
                        onPressed: busy ? null : exportDraft,
                        child: const Text('Export editable JSON'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Private, local-only edition. Exporting opens a download/share action; nothing is published. Preview text may be truncated to fit the printed page. PDF pages are images, not tagged/selectable text.',
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: SizedBox(
                      width: 540,
                      height: 390,
                      child: FittedBox(
                        child: RepaintBoundary(
                          key: previewKey,
                          child: MagazineCanvas(
                            edition: edition,
                            index: selected,
                            wardrobe: widget.app.wardrobe,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < edition.pages.length; i++)
                        ChoiceChip(
                          label: Text('Page ${i + 1}'),
                          selected: selected == i,
                          onSelected: busy
                              ? null
                              : (_) => setState(() {
                                  selected = i;
                                  fields();
                                }),
                        ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: busy || edition.pages.length >= 6
                            ? null
                            : () {
                                change(
                                  edition.copy(
                                    pages: [
                                      ...edition.pages,
                                      MagazinePage(
                                        id: _id(),
                                        layout: 'Editorial',
                                      ),
                                    ],
                                  ),
                                );
                                setState(() {
                                  selected = edition.pages.length - 1;
                                  fields();
                                });
                              },
                        child: const Text('Add page'),
                      ),
                      TextButton(
                        onPressed: busy || selected == 0
                            ? null
                            : () {
                                final rows = [...edition.pages];
                                final item = rows.removeAt(selected);
                                rows.insert(selected - 1, item);
                                change(edition.copy(pages: rows));
                                setState(() {
                                  selected--;
                                  fields();
                                });
                              },
                        child: const Text('Move page earlier'),
                      ),
                      TextButton(
                        onPressed: busy || edition.pages.length == 1
                            ? null
                            : () async {
                                if (await confirm(
                                  context,
                                  'Remove this page?',
                                  'You can undo this change in the editor.',
                                )) {
                                  if (!mounted) return;
                                  change(
                                    edition.copy(
                                      pages: [...edition.pages]
                                        ..removeAt(selected),
                                    ),
                                    refresh: true,
                                  );
                                }
                              },
                        child: const Text('Remove page'),
                      ),
                    ],
                  ),
                  TextField(
                    controller: title,
                    enabled: !busy,
                    maxLength: 80,
                    decoration: const InputDecoration(
                      labelText: 'Edition title',
                    ),
                    onChanged: (s) => change(edition.copy(title: s)),
                  ),
                  TextField(
                    controller: heading,
                    enabled: !busy,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'Page headline',
                    ),
                    onChanged: (s) => updatePage(page.copy(heading: s)),
                  ),
                  TextField(
                    controller: body,
                    enabled: !busy,
                    maxLength: 600,
                    minLines: 3,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: 'Your editorial note',
                    ),
                    onChanged: (s) => updatePage(page.copy(body: s)),
                  ),
                  DropdownButtonFormField<String>(
                    key: ValueKey('layout-$selected-${page.layout}'),
                    initialValue: page.layout,
                    decoration: const InputDecoration(
                      labelText: 'Page composition',
                    ),
                    items: [
                      for (final s in magazineLayouts)
                        DropdownMenuItem(value: s, child: Text(s)),
                    ],
                    onChanged: busy
                        ? null
                        : (s) => updatePage(page.copy(layout: s)),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: ValueKey('palette-$selected-${page.palette}'),
                    initialValue: page.palette,
                    decoration: const InputDecoration(
                      labelText: 'Paper palette',
                    ),
                    items: [
                      for (final s in magazinePalettes)
                        DropdownMenuItem(value: s, child: Text(s)),
                    ],
                    onChanged: busy
                        ? null
                        : (s) => updatePage(page.copy(palette: s)),
                  ),
                  const SizedBox(height: 20),
                  const SectionTitle('Choose up to four wardrobe pieces'),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Stamp my Style Signature'),
                    subtitle: const Text(
                      'Saves a copy on this page and its revisions. Later profile changes do not change this stamp. Included in PNG, PDF and editable backups.',
                    ),
                    value: page.signature != null,
                    onChanged: busy
                        ? null
                        : (v) => updatePage(
                            page.copy(
                              signature: v ? widget.app.styleSignature : null,
                              clearSignature: !v,
                            ),
                          ),
                  ),
                  if (page.signature != null)
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => updatePage(
                              page.copy(signature: widget.app.styleSignature),
                            ),
                      child: const Text('Update stamp from current Signature'),
                    ),
                  const Text(
                    'Sample photos stay labeled as samples in the chooser. Items without loaded photographs use illustrations. Removed references must be replaced before exporting.',
                  ),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final g in widget.app.wardrobe.where(
                        (g) => !g.archived,
                      ))
                        FilterChip(
                          label: Text(
                            '${g.name}${widget.app.guest ? ' · sample' : ''}',
                          ),
                          selected: page.itemIds.contains(g.id),
                          onSelected: busy
                              ? null
                              : (v) {
                                  if (v && page.itemIds.length >= 4) return;
                                  updatePage(
                                    page.copy(
                                      itemIds: v
                                          ? [...page.itemIds, g.id]
                                          : page.itemIds
                                                .where((id) => id != g.id)
                                                .toList(),
                                    ),
                                  );
                                },
                        ),
                    ],
                  ),
                  for (final id in page.itemIds.where(
                    (id) => !widget.app.wardrobe.any((g) => g.id == id),
                  ))
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => updatePage(
                              page.copy(
                                itemIds: page.itemIds
                                    .where((i) => i != id)
                                    .toList(),
                              ),
                            ),
                      child: const Text('Remove unavailable reference'),
                    ),
                  if (widget.app.atelier.journal.isNotEmpty) ...[
                    const SectionTitle('Use a real journal entry'),
                    for (final entry in widget.app.atelier.journal.take(10))
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => updatePage(
                                page.copy(
                                  heading: entry.title.take(100),
                                  body: '${entry.date}\n${entry.note}'.take(
                                    600,
                                  ),
                                ),
                              ),
                        child: Text('${entry.date} · ${entry.title}'),
                      ),
                  ],
                  if (edition.revisions.isNotEmpty) ...[
                    const SectionTitle('Saved revisions'),
                    for (final saved in edition.revisions)
                      ListTile(
                        title: Text(
                          saved.title.isEmpty
                              ? 'Untitled edition'
                              : saved.title,
                        ),
                        subtitle: Text(saved.savedAt),
                        trailing: TextButton(
                          onPressed: busy
                              ? null
                              : () => change(
                                  edition.copy(
                                    title: saved.title,
                                    pages: saved.pages,
                                  ),
                                  refresh: true,
                                ),
                          child: const Text('Restore'),
                        ),
                      ),
                  ],
                  const SizedBox(height: 40),
                ],
              ),
      ),
    ),
  );
}

extension on String {
  String take(int count) => length > count ? substring(0, count) : this;
}
