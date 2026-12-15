import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../core/controller.dart';
import '../core/style_signature.dart';
import '../core/export_card.dart'
    if (dart.library.js_interop) '../core/export_card_web.dart'
    as output;
import '../design/components.dart';
import '../design/motion.dart';
import '../design/style_signature.dart';

Future<void> openStyleSignature(BuildContext context, AppController app) =>
    Navigator.of(
      context,
    ).push(CozyPageRoute<void>(builder: (_) => StyleSignaturePage(app: app)));

class StyleSignaturePage extends StatefulWidget {
  final AppController app;
  final Future<void> Function(Uint8List, String, String)? exporter;
  const StyleSignaturePage({super.key, required this.app, this.exporter});
  @override
  State<StyleSignaturePage> createState() => _StyleSignaturePageState();
}

class _StyleSignaturePageState extends State<StyleSignaturePage>
    with SingleTickerProviderStateMixin {
  late final scope = widget.app.workspace;
  late StyleSignature draft = widget.app.styleSignature;
  late String appliedSnapshot;
  late final monogram = TextEditingController(text: draft.monogram);
  late final pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );
  final previewKey = GlobalKey();
  final history = <StyleSignature>[];
  bool animate = false, busy = false, saved = false;
  String? error;
  bool get sameWorkspace => scope == widget.app.workspace;
  @override
  void initState() {
    super.initState();
    appliedSnapshot = jsonEncode(widget.app.styleSignature.toJson());
    widget.app.addListener(syncMotion);
  }

  void syncMotion() {
    if (animate && sameWorkspace && widget.app.ambientEnabled) {
      if (!pulse.isAnimating) pulse.repeat(reverse: true);
    } else {
      pulse.stop();
      pulse.value = 0;
    }
  }

  void change(StyleSignature next, {bool fields = false}) {
    if (!sameWorkspace || busy) return;
    setState(() {
      history.add(draft);
      if (history.length > 40) history.removeAt(0);
      draft = next;
      saved = false;
      error = null;
      if (fields) monogram.text = draft.monogram;
    });
  }

  Future<void> apply() async {
    if (!sameWorkspace || busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (jsonEncode(widget.app.styleSignature.toJson()) != appliedSnapshot) {
        throw StateError('Signature changed in another editor.');
      }
      await widget.app.saveStyleSignature(
        draft,
        expectedSnapshot: appliedSnapshot,
      );
      if (mounted && sameWorkspace)
        setState(() {
          appliedSnapshot = jsonEncode(draft.toJson());
          saved = true;
        });
    } catch (_) {
      if (mounted)
        setState(
          () => error =
              'Signature was not applied. If another editor or restore changed it, reopen this screen. Otherwise check device storage and retry.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> export(bool svg) async {
    if (!sameWorkspace || busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      StyleSignature.fromJson(draft.toJson());
      Uint8List bytes;
      if (svg) {
        bytes = Uint8List.fromList(utf8.encode(draft.svg()));
      } else {
        await WidgetsBinding.instance.endOfFrame;
        final boundary =
            previewKey.currentContext!.findRenderObject()
                as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2.5);
        try {
          bytes = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!.buffer.asUint8List();
        } finally {
          image.dispose();
        }
      }
      if (!sameWorkspace) throw StateError('Workspace changed');
      await (widget.exporter ?? output.exportBytes)(
        bytes,
        'fitora-style-signature.${svg ? 'svg' : 'png'}',
        svg ? 'image/svg+xml' : 'image/png',
      );
    } catch (_) {
      if (mounted)
        setState(
          () => error = 'Export failed. Keep this workspace open and retry.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget colorChoices(bool accent) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final color in signatureColors.entries)
        ChoiceChip(
          avatar: CircleAvatar(radius: 8, backgroundColor: Color(color.value)),
          label: Text(color.key),
          selected: (accent ? draft.accent : draft.ink) == color.value,
          onSelected: busy
              ? null
              : (_) => change(
                  accent
                      ? draft.copy(accent: color.value)
                      : draft.copy(ink: color.value),
                ),
        ),
    ],
  );
  @override
  void dispose() {
    widget.app.removeListener(syncMotion);
    pulse.dispose();
    monogram.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Style Signature')),
    body: ListenableBuilder(
      listenable: widget.app,
      builder: (context, _) => !sameWorkspace
          ? const Center(
              child: Text(
                'Workspace changed. Return and reopen Style Signature.',
              ),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 950),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    const Eyebrow('FITORA IDENTITY / YOUR ORIGINAL MARK'),
                    const SizedBox(height: 12),
                    Text(
                      'A signature,\nentirely yours.',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Create a personal 2D emblem from original geometry and your own monogram. Preview changes stay here until Apply. This is a local creative mark, not a public profile, avatar or personality assessment.',
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6DFD5),
                          border: Border.all(color: const Color(0xFF786C60)),
                          borderRadius: BorderRadius.circular(28),
                        ),
                        child: AnimatedBuilder(
                          animation: pulse,
                          builder: (context, child) => Transform.scale(
                            scale: 1 + pulse.value * .03,
                            child: child,
                          ),
                          child: RepaintBoundary(
                            key: previewKey,
                            child: SignatureArt(draft),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          onPressed: busy ? null : apply,
                          child: const Text('Apply signature'),
                        ),
                        OutlinedButton(
                          onPressed: busy ? null : () => export(false),
                          child: const Text('Export PNG'),
                        ),
                        OutlinedButton(
                          onPressed: busy ? null : () => export(true),
                          child: const Text('Export SVG'),
                        ),
                        IconButton(
                          tooltip: 'Undo signature change',
                          onPressed: busy || history.isEmpty
                              ? null
                              : () => setState(() {
                                  draft = history.removeLast();
                                  monogram.text = draft.monogram;
                                  saved = false;
                                }),
                          icon: const Icon(Icons.undo),
                        ),
                      ],
                    ),
                    if (busy) const LinearProgressIndicator(),
                    if (saved)
                      const Text(
                        'Applied on this device. Your profile uses it only when the emblem option is enabled.',
                      ),
                    if (error != null)
                      Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: monogram,
                      maxLength: 3,
                      enabled: !busy,
                      decoration: const InputDecoration(
                        labelText: 'Monogram',
                        helperText:
                            'Up to three simple letters, numbers or symbols.',
                      ),
                      onChanged: (s) => change(draft.copy(monogram: s)),
                    ),
                    DropdownButtonFormField<String>(
                      key: ValueKey('frame-${draft.frame}'),
                      initialValue: draft.frame,
                      decoration: const InputDecoration(
                        labelText: 'Emblem frame',
                      ),
                      items: [
                        for (final s in signatureFrames)
                          DropdownMenuItem(value: s, child: Text(s)),
                      ],
                      onChanged: busy
                          ? null
                          : (s) => change(draft.copy(frame: s)),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      key: ValueKey('symbol-${draft.symbol}'),
                      initialValue: draft.symbol,
                      decoration: const InputDecoration(
                        labelText: 'Original symbol',
                      ),
                      items: [
                        for (final s in signatureSymbols)
                          DropdownMenuItem(value: s, child: Text(s)),
                      ],
                      onChanged: busy
                          ? null
                          : (s) => change(draft.copy(symbol: s)),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      key: ValueKey('font-${draft.font}'),
                      initialValue: draft.font,
                      decoration: const InputDecoration(
                        labelText: 'Monogram typography',
                      ),
                      items: [
                        for (final s in signatureFonts)
                          DropdownMenuItem(value: s, child: Text(s)),
                      ],
                      onChanged: busy
                          ? null
                          : (s) => change(draft.copy(font: s)),
                    ),
                    const SizedBox(height: 20),
                    const SectionTitle('Ink color'),
                    colorChoices(false),
                    const SizedBox(height: 20),
                    const SectionTitle('Motif color'),
                    colorChoices(true),
                    const SizedBox(height: 18),
                    Text('Line weight: ${draft.weight.toStringAsFixed(1)}'),
                    Slider(
                      value: draft.weight,
                      min: 1,
                      max: 4,
                      divisions: 6,
                      label: draft.weight.toStringAsFixed(1),
                      onChanged: busy
                          ? null
                          : (v) => change(draft.copy(weight: v)),
                    ),
                    Text('Rotation: ${draft.rotation.round()}°'),
                    Slider(
                      value: draft.rotation,
                      min: -30,
                      max: 30,
                      divisions: 12,
                      label: '${draft.rotation.round()}°',
                      onChanged: busy
                          ? null
                          : (v) => change(draft.copy(rotation: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Transparent background'),
                      value: draft.transparent,
                      subtitle: const Text(
                        'The preview mat is excluded from export. Turn off for a porcelain paper background.',
                      ),
                      onChanged: busy
                          ? null
                          : (v) => change(draft.copy(transparent: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Use as my profile emblem'),
                      value: draft.useAsEmblem,
                      subtitle: const Text(
                        'Existing emblem choices remain available in Profile.',
                      ),
                      onChanged: busy
                          ? null
                          : (v) => change(draft.copy(useAsEmblem: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Animate this preview'),
                      value: animate,
                      subtitle: const Text(
                        'Editor-only breathing preview. Follows ambient motion, reduced motion and low power; exports stay static.',
                      ),
                      onChanged: busy || !widget.app.ambientEnabled
                          ? null
                          : (v) {
                              setState(() => animate = v);
                              syncMotion();
                            },
                    ),
                    const Text(
                      'Local-only settings, separate from server privacy exports. SVG keeps editable text and may use a fallback font outside FITORA. No external image, font, script or tracking URL is embedded.',
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
    ),
  );
}
