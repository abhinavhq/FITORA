import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../core/atelier.dart';
import '../core/controller.dart';
import '../core/api.dart';
import '../core/export_card.dart'
    if (dart.library.js_interop) '../core/export_card_web.dart'
    as output;
import '../design/components.dart';

Future<void> openGarmentCreator(
  BuildContext context,
  AppController app, {
  GarmentDesign? design,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => GarmentCreatorPage(app: app, design: design),
  ),
);

class GarmentCanvas extends StatelessWidget {
  final GarmentDesign design;
  const GarmentCanvas(this.design, {super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    label:
        '2D ${design.template} design, ${design.pattern}, graphic ${design.lettering}',
    child: CustomPaint(
      painter: GarmentPainter(design),
      size: const Size(500, 550),
    ),
  );
}

class GarmentPainter extends CustomPainter {
  final GarmentDesign d;
  GarmentPainter(this.d);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xFFF5F0E8), BlendMode.src);
    canvas.save();
    canvas.scale(size.width, size.height);
    final w = .16 + d.width * .13,
        bottom = .58 + d.length * .28,
        sleeve = .08 + d.sleeves * .16;
    final p = Path();
    if (d.template == 'trousers') {
      p.moveTo(.5 - w, .18);
      p.lineTo(.5 + w, .18);
      p.lineTo(.5 + w + .03, bottom);
      p.lineTo(.54, bottom);
      p.lineTo(.5, .43);
      p.lineTo(.46, bottom);
      p.lineTo(.5 - w - .03, bottom);
      p.close();
    } else {
      p.moveTo(.5 - w, .23);
      p.lineTo(.40, .18);
      p.quadraticBezierTo(.5, .28, .60, .18);
      p.lineTo(.5 + w, .23);
      p.lineTo(.5 + w + .12, .23 + sleeve);
      p.lineTo(.5 + w + .04, .28 + sleeve);
      p.lineTo(.5 + w, .32);
      p.lineTo(d.template == 'dress' ? 0.5 + w + .10 : .5 + w, bottom);
      p.lineTo(d.template == 'dress' ? 0.5 - w - .10 : .5 - w, bottom);
      p.lineTo(.5 - w, .32);
      p.lineTo(.5 - w - .04, .28 + sleeve);
      p.lineTo(.5 - w - .12, .23 + sleeve);
      p.close();
    }
    canvas.drawPath(p, Paint()..color = Color(d.color));
    canvas.save();
    canvas.clipPath(p);
    final detail = Paint()..color = Color(d.accent).withValues(alpha: .45);
    if (d.pattern == 'stripes') {
      for (double y = 0; y < 1; y += .045) {
        canvas.drawRect(Rect.fromLTWH(0, y, 1, .012), detail);
      }
    }
    if (d.pattern == 'dots') {
      for (double x = 0; x < 1; x += .06) {
        for (double y = 0; y < 1; y += .06) {
          canvas.drawCircle(Offset(x, y), .009, detail);
        }
      }
    }
    if (d.pattern == 'check') {
      for (int x = 0; x < 20; x++) {
        for (int y = 0; y < 20; y++) {
          if ((x + y).isEven)
            canvas.drawRect(Rect.fromLTWH(x * .05, y * .05, .05, .05), detail);
        }
      }
    }
    canvas.restore();
    canvas.drawPath(
      p,
      Paint()
        ..color = Color(d.accent)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .004,
    );
    if (d.template == 'hoodie') {
      canvas.drawOval(
        const Rect.fromLTWH(.40, .12, .20, .17),
        Paint()..color = Color(d.color),
      );
      canvas.drawOval(
        const Rect.fromLTWH(.40, .12, .20, .17),
        Paint()
          ..color = Color(d.accent)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .004,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(.39, bottom - .16, .61, bottom - .05),
          const Radius.circular(.02),
        ),
        Paint()..color = Color(d.accent).withValues(alpha: .25),
      );
    }
    if (d.lettering.isNotEmpty) {
      canvas.save();
      canvas.clipPath(p);
      canvas.scale(1 / size.width, 1 / size.height);
      final text = TextPainter(
        text: TextSpan(
          text: d.lettering,
          style: TextStyle(
            color: Color(d.accent),
            fontSize: size.width * d.graphicSize,
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width * .75);
      text.paint(
        canvas,
        Offset(
          size.width * d.graphicX - text.width / 2,
          size.height * d.graphicY - text.height / 2,
        ),
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(GarmentPainter old) => old.d != d;
}

class GarmentCreatorPage extends StatefulWidget {
  final AppController app;
  final GarmentDesign? design;
  const GarmentCreatorPage({super.key, required this.app, this.design});
  @override
  State<GarmentCreatorPage> createState() => _GarmentCreatorPageState();
}

class _GarmentCreatorPageState extends State<GarmentCreatorPage> {
  late GarmentDesign design;
  late String scope;
  late final TextEditingController name, collection, lettering;
  final canvasKey = GlobalKey();
  final undo = <GarmentDesign>[], redo = <GarmentDesign>[];
  Timer? timer;
  bool dirty = false, busy = false;
  int revision = 0;
  String? error;
  AppController get app => widget.app;
  @override
  void initState() {
    super.initState();
    scope = app.workspace;
    design =
        widget.design ??
        app.atelier.draft ??
        GarmentDesign(id: 'design-${DateTime.now().microsecondsSinceEpoch}');
    name = TextEditingController(text: design.name);
    collection = TextEditingController(text: design.collection);
    lettering = TextEditingController(text: design.lettering);
  }

  @override
  void dispose() {
    timer?.cancel();
    name.dispose();
    collection.dispose();
    lettering.dispose();
    super.dispose();
  }

  void change(GarmentDesign value, {bool record = true}) {
    if (record) {
      undo.add(design);
      if (undo.length > 60) undo.removeAt(0);
      redo.clear();
    }
    setState(() {
      design = value;
      dirty = true;
      revision++;
      error = null;
    });
    timer?.cancel();
    timer = Timer(const Duration(milliseconds: 650), flush);
  }

  void restore(GarmentDesign value) {
    change(value, record: false);
    name.text = value.name;
    collection.text = value.collection;
    lettering.text = value.lettering;
  }

  Future<void> flush() async {
    timer?.cancel();
    if (busy || !dirty) return;
    if (app.workspace != scope) {
      setState(() => error = 'Workspace changed. Reopen this editor.');
      return;
    }
    final rev = revision;
    setState(() => busy = true);
    try {
      await app.cacheDesignDraft(design);
      if (mounted && rev == revision) setState(() => dirty = false);
      await app.saveAtelier(app.atelier.copy(draft: design));
    } catch (e) {
      if (mounted) setState(() => error = FitoraApi.error(e));
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (dirty && error == null)
          timer = Timer(const Duration(milliseconds: 650), flush);
      }
    }
  }

  Future<void> saveVersion() async {
    if (busy) return;
    timer?.cancel();
    if (name.text.trim().isEmpty || collection.text.trim().isEmpty) {
      setState(() => error = 'Name your design and collection.');
      return;
    }
    setState(() => busy = true);
    try {
      if (app.workspace != scope)
        throw StateError('Workspace changed. Reopen this editor.');
      final state = app.atelier;
      await app.saveAtelier(
        state.copy(
          draft: design,
          designs: [design, ...state.designs.where((d) => d.id != design.id)],
          versions: {
            ...state.versions,
            design.id: <DesignVersion>[
              ...state.versions[design.id] ?? <DesignVersion>[],
              DesignVersion(DateTime.now().toUtc().toIso8601String(), design),
            ].reversed.take(10).toList().reversed.toList(),
          },
        ),
      );
      if (mounted) setState(() => dirty = false);
    } catch (e) {
      if (mounted) setState(() => error = FitoraApi.error(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> export() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await Scrollable.ensureVisible(canvasKey.currentContext!);
      await WidgetsBinding.instance.endOfFrame.timeout(
        const Duration(seconds: 3),
      );
      final boundary =
          canvasKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary
          .toImage(pixelRatio: 2)
          .timeout(const Duration(seconds: 15));
      try {
        final bytes = await image
            .toByteData(format: ui.ImageByteFormat.png)
            .timeout(const Duration(seconds: 10));
        if (bytes == null) throw StateError('Could not capture the design.');
        await output.exportPng(bytes.buffer.asUint8List(), 'FITORA-design.png');
      } finally {
        image.dispose();
      }
    } catch (e) {
      if (mounted) setState(() => error = FitoraApi.error(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) => PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (popped, result) async {
        if (!popped) {
          await flush();
          if (mounted && !dirty) Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Garment Creator / 2D')),
        body: app.workspace != scope
            ? const Center(
                child: Text('Workspace changed. Return and reopen the editor.'),
              )
            : Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      const Eyebrow('DRAW A POSSIBILITY. MAKE IT YOURS.'),
                      const SizedBox(height: 12),
                      Text(
                        'From an idea\nto your own edit.',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Original 2D concept templates. These are not sewing patterns, manufactured garments, 3D clothing or validated fit previews.',
                      ),
                      const SizedBox(height: 18),
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: RepaintBoundary(
                            key: canvasKey,
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: GarmentCanvas(design),
                            ),
                          ),
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          IconButton(
                            tooltip: 'Undo design',
                            onPressed: undo.isEmpty || busy
                                ? null
                                : () {
                                    redo.add(design);
                                    restore(undo.removeLast());
                                  },
                            icon: const Icon(Icons.undo),
                          ),
                          IconButton(
                            tooltip: 'Redo design',
                            onPressed: redo.isEmpty || busy
                                ? null
                                : () {
                                    undo.add(design);
                                    restore(redo.removeLast());
                                  },
                            icon: const Icon(Icons.redo),
                          ),
                          FilledButton(
                            onPressed: busy ? null : saveVersion,
                            child: const Text('Save version'),
                          ),
                          OutlinedButton(
                            onPressed: busy ? null : export,
                            child: const Text('Export design PNG'),
                          ),
                          TextButton(
                            onPressed: busy ? null : flush,
                            child: const Text('Sync draft'),
                          ),
                        ],
                      ),
                      Text(
                        busy
                            ? 'Saving or exporting…'
                            : dirty
                            ? 'Unsaved changes'
                            : (app.hasPendingDesignDraft
                                  ? 'Draft saved locally · cloud sync pending'
                                  : app.atelier.draft?.id==design.id ? 'Draft saved in this workspace' : 'Edit this concept to autosave a draft'),
                      ),
                      if (error != null)
                        Text(
                          error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      const SizedBox(height: 16),
                      TextField(
                        enabled: !busy,
                        controller: name,
                        maxLength: 80,
                        decoration: const InputDecoration(
                          labelText: 'Design name',
                        ),
                        onChanged: (v) => change(design.copy(name: v)),
                      ),
                      TextField(
                        enabled: !busy,
                        controller: collection,
                        maxLength: 60,
                        decoration: const InputDecoration(
                          labelText: 'Collection name',
                        ),
                        onChanged: (v) => change(design.copy(collection: v)),
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final template in [
                            'tee',
                            'hoodie',
                            'dress',
                            'trousers',
                          ])
                            ChoiceChip(
                              label: Text(template),
                              selected: design.template == template,
                              onSelected: busy
                                  ? null
                                  : (_) =>
                                        change(design.copy(template: template)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final pattern in [
                            'solid',
                            'stripes',
                            'dots',
                            'check',
                          ])
                            ChoiceChip(
                              label: Text(pattern),
                              selected: design.pattern == pattern,
                              onSelected: busy
                                  ? null
                                  : (_) =>
                                        change(design.copy(pattern: pattern)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text('Base color'),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final c in {
                            0xFF98AC91: 'sage',
                            0xFF8AAAC4: 'blue',
                            0xFFECE8DF: 'cream',
                            0xFF303039: 'black',
                            0xFFB9A7D8: 'lavender',
                            0xFFE4ADBC: 'pink',
                          }.entries)
                            ChoiceChip(
                              avatar: CircleAvatar(
                                backgroundColor: Color(c.key),
                                radius: 8,
                              ),
                              label: Text(c.value),
                              selected: design.color == c.key,
                              onSelected: busy
                                  ? null
                                  : (_) => change(design.copy(color: c.key)),
                            ),
                        ],
                      ),
                      const Text('Detail / print color'),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final c in {
                            0xFF303039: 'ink',
                            0xFFF5F0E8: 'paper',
                            0xFF96442D: 'terracotta',
                            0xFF3B4E67: 'navy',
                          }.entries)
                            ChoiceChip(
                              label: Text(c.value),
                              selected: design.accent == c.key,
                              onSelected: busy
                                  ? null
                                  : (_) => change(design.copy(accent: c.key)),
                            ),
                        ],
                      ),
                      slider(
                        'Garment length',
                        design.length,
                        (v) => change(design.copy(length: v)),
                      ),
                      slider(
                        'Garment width',
                        design.width,
                        (v) => change(design.copy(width: v)),
                      ),
                      if (design.template != 'trousers')
                        slider(
                          'Sleeve extension',
                          design.sleeves,
                          (v) => change(design.copy(sleeves: v)),
                        ),
                      TextField(
                        enabled: !busy,
                        controller: lettering,
                        maxLength: 30,
                        decoration: const InputDecoration(
                          labelText: 'Graphic lettering',
                        ),
                        onChanged: (v) => change(design.copy(lettering: v)),
                      ),
                      slider(
                        'Graphic horizontal position',
                        design.graphicX,
                        (v) => change(design.copy(graphicX: v)),
                        min: .1,
                        max: .9,
                      ),
                      slider(
                        'Graphic vertical position',
                        design.graphicY,
                        (v) => change(design.copy(graphicY: v)),
                        min: .1,
                        max: .9,
                      ),
                      slider(
                        'Graphic size',
                        design.graphicSize,
                        (v) => change(design.copy(graphicSize: v)),
                        min: .04,
                        max: .25,
                      ),
                      if ((app.atelier.versions[design.id] ?? []).isNotEmpty)
                        ExpansionTile(
                          title: const Text('Saved version history'),
                          children: [
                            for (final version
                                in app.atelier.versions[design.id]!.reversed)
                              ListTile(
                                title: Text(version.design.name),
                                subtitle: Text(
                                  DateTime.parse(
                                    version.savedAt,
                                  ).toLocal().toString().substring(0, 16),
                                ),
                                trailing: TextButton(
                                  onPressed: busy
                                      ? null
                                      : () {
                                          undo.add(design);
                                          redo.clear();
                                          restore(version.design);
                                        },
                                  child: const Text('Restore'),
                                ),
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
  Widget slider(
    String title,
    double value,
    ValueChanged<double> change, {
    double min = 0,
    double max = 1,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title),
      Slider(
        label: '${(value * 100).round()}%',
        value: value,
        min: min,
        max: max,
        onChanged: busy ? null : change,
      ),
    ],
  );
}
