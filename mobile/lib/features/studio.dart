import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';
import '../core/controller.dart';
import '../design/components.dart';
import '../design/garment_art.dart';
import '../design/motion.dart';
import 'creative_lab.dart';
import 'workflows.dart';

class StudioPage extends StatefulWidget {
  final AppController app;
  const StudioPage({super.key, required this.app});
  @override
  State<StudioPage> createState() => _StudioPageState();
}

class _StudioPageState extends State<StudioPage> {
  final canvasKey = GlobalKey();
  int? selected;
  bool exporting = false;
  String category = 'All';
  AppController get app => widget.app;
  Future<void> export() async {
    await app.perform(() async {
      setState(() => exporting = true);
      try {
        await WidgetsBinding.instance.endOfFrame;
        final boundary =
            canvasKey.currentContext!.findRenderObject()
                as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        if (bytes == null)
          throw StateError('Could not export this canvas. Please retry.');
        await SharePlus.instance.share(
          ShareParams(
            sharePositionOrigin: const Rect.fromLTWH(1, 1, 1, 1),
            files: [
              XFile.fromData(bytes.buffer.asUint8List(), mimeType: 'image/png'),
            ],
            fileNameOverrides: ['FITORA-look.png'],
            title: app.draftName,
          ),
        );
      } finally {
        if (mounted) setState(() => exporting = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (selected != null && selected! >= app.pieces.length) selected = null;
    final palette = app.palette(Theme.of(context).brightness);
    return ListView(
      key: const PageStorageKey('studio-scroll'),
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 112),
      children: [
        const Eyebrow('AN OPEN CANVAS. YOUR POINT OF VIEW.'),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                'The outfit studio.',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
            ),
            IconButton(
              tooltip: 'Studio help',
              onPressed: () => inform(
                context,
                'Make room for your ideas',
                'Tap a piece in the tray to add it. Drag to position, then use the controls to resize, rotate or reorder. Drafts save on this device automatically. Flat-lay photographs and illustration fallbacks are 2D; 3D and avatar modes are not available yet.',
              ),
              icon: const Icon(Icons.help_outline),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            TextButton.icon(
              onPressed: () => openCreativeLab(context, app, () {}),
              icon: const Icon(Icons.shuffle, size: 18),
              label: const Text('Experiment Lab'),
            ),
            Chip(
              label: Text(app.guest ? 'Sample flat lay' : 'Editorial flat lay'),
              avatar: const Icon(Icons.layers_outlined, size: 16),
            ),
            TextButton.icon(
              onPressed: app.canUndo
                  ? () {
                      app.undo();
                      setState(() => selected = null);
                    }
                  : null,
              icon: const Icon(Icons.undo, size: 20),
              label: const Text('Undo'),
            ),
            TextButton.icon(
              onPressed: app.canRedo
                  ? () {
                      app.redo();
                      setState(() => selected = null);
                    }
                  : null,
              icon: const Icon(Icons.redo, size: 20),
              label: const Text('Redo'),
            ),
            TextButton.icon(
              onPressed: () {
                app.arrange();
                setState(() => selected = null);
              },
              icon: const Icon(Icons.auto_awesome_mosaic_outlined, size: 20),
              label: const Text('Arrange'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth > 900;
            final board = Column(
              children: [
                RepaintBoundary(
                  key: canvasKey,
                  child: AspectRatio(
                    aspectRatio: wide ? .92 : 1.08,
                    child: LayoutBuilder(
                      builder: (context, box) => AnimatedContainer(
                        duration: app.motionReduced
                            ? Duration.zero
                            : MotionTokens.medium,
                        clipBehavior: Clip.hardEdge,
                        decoration: BoxDecoration(
                          color: Color(app.boardColor),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: palette.cozyShadow,
                        ),
                        child: Stack(
                          children: [
                            Positioned(
                              top: 24,
                              left: 24,
                              child: Row(
                                children: [
                                  const BrandMark(
                                    size: 20,
                                    color: Color(0xFF67596C),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    app.draftName.toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 9,
                                      letterSpacing: 2,
                                      color: Color(0xFF67596C),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (app.pieces.isEmpty)
                              Positioned.fill(
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(40),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.gesture,
                                          size: 54,
                                          color: Color(0xFF8D7B9A),
                                        ),
                                        const SizedBox(height: 20),
                                        Text(
                                          'Start with a piece.\nSee where it takes you.',
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context)
                                              .textTheme
                                              .headlineMedium
                                              ?.copyWith(
                                                color: const Color(0xFF67596C),
                                              ),
                                        ),
                                        const SizedBox(height: 12),
                                        FilledButton.icon(
                                          onPressed: pickPiece,
                                          icon: const Icon(Icons.add),
                                          label: const Text('Add a piece'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            for (var i = 0; i < app.pieces.length; i++)
                              ...pieceWidget(i, box),
                            const Positioned(
                              bottom: 18,
                              left: 24,
                              child: Text(
                                'YOUR STYLE. YOUR WORLD. YOUR FITORA.',
                                style: TextStyle(
                                  fontSize: 8,
                                  letterSpacing: 1.5,
                                  color: Color(0xFF67596C),
                                ),
                              ),
                            ),
                            if (app.guest)
                              const Positioned(
                                bottom: 18,
                                right: 20,
                                child: Text(
                                  'SAMPLE',
                                  style: TextStyle(
                                    fontSize: 8,
                                    color: Color(0xFF67596C),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final color in [
                      0xFFF0EBE5,
                      0xFFE9E0F4,
                      0xFFE2EBE5,
                      0xFFF6E0DD,
                      0xFFDCE7EF,
                    ])
                      Semantics(
                        label: 'Canvas background ${color.toRadixString(16)}',
                        selected: app.boardColor == color,
                        button: true,
                        child: InkWell(
                          onTap: () {
                            app.boardColor = color;
                            app.changed();
                          },
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 48,
                            height: 48,
                            padding: const EdgeInsets.all(7),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Color(color),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: app.boardColor == color
                                      ? palette.accent
                                      : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
            final tray = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('Your wardrobe tray'),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children:
                        [
                              'All',
                              'Tops',
                              'Bottoms',
                              'Shoes',
                              'Layers',
                              'Accessories',
                            ]
                            .map(
                              (g) => Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(g),
                                  selected: category == g,
                                  onSelected: (_) =>
                                      setState(() => category = g),
                                ),
                              ),
                            )
                            .toList(),
                  ),
                ),
                const SizedBox(height: 16),
                if (app.wardrobe.isEmpty)
                  OutlinedButton(
                    onPressed: () => editGarment(context, app),
                    child: const Text('Add your first piece'),
                  ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: app.wardrobe
                      .where(
                        (g) =>
                            !g.archived &&
                            (category == 'All' || g.group == category),
                      )
                      .map((g) {
                        final added = app.pieces.any((p) => p.itemId == g.id);
                        return Tooltip(
                          message:
                              '${g.name}${added ? ' · already on canvas' : ' · add to canvas'}',
                          child: Material(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              onTap: added
                                  ? null
                                  : () {
                                      app.addPiece(g);
                                      setState(
                                        () => selected = app.pieces.length - 1,
                                      );
                                    },
                              borderRadius: BorderRadius.circular(16),
                              child: SizedBox(
                                width: 88,
                                height: 105,
                                child: Stack(
                                  children: [
                                    Positioned.fill(
                                      child: Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: GarmentArt(g),
                                      ),
                                    ),
                                    if (added)
                                      Positioned(
                                        right: 4,
                                        top: 4,
                                        child: Icon(
                                          Icons.check_circle,
                                          color: palette.accent,
                                          size: 17,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      })
                      .toList(),
                ),
                const SizedBox(height: 24),
                Text(
                  'Thoughtful combinations start with curiosity.',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => generateLooks(context, app, () {}),
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: Text(
                    app.guest
                        ? 'Explore sample combinations'
                        : 'Generate from my wardrobe',
                  ),
                ),
              ],
            );
            return wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: board),
                      const SizedBox(width: 28),
                      Expanded(flex: 2, child: tray),
                    ],
                  )
                : Column(children: [board, controls(), tray]);
          },
        ),
        if (MediaQuery.sizeOf(context).width > 948) controls(),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton.icon(
              onPressed: app.busy ? null : () => saveLookDialog(context, app),
              icon: const Icon(Icons.bookmark_border),
              label: const Text('Save outfit'),
            ),
            OutlinedButton.icon(
              onPressed: app.pieces.isEmpty || app.busy ? null : export,
              icon: const Icon(Icons.ios_share),
              label: const Text('Export PNG'),
            ),
            TextButton(
              onPressed: () => app.perform(app.persistDraft),
              child: const Text('Sync draft'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          app.guest
              ? 'Draft autosaves locally · Sample wardrobe · No AI or 3D simulation'
              : 'Draft autosaves on this device and syncs to your private account.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  List<Widget> pieceWidget(int i, BoxConstraints box) {
    final piece = app.pieces[i],
        found = app.wardrobe.where((g) => g.id == piece.itemId);
    if (found.isEmpty) return [];
    final size = box.maxWidth * .38 * piece.scale;
    return [
      Positioned(
        left: piece.x * box.maxWidth - size / 2,
        top: piece.y * box.maxHeight - size / 2,
        width: size,
        height: size,
        child: Draggable<String>(
          key: ValueKey('canvas-piece-${piece.itemId}'),
          data: piece.itemId,
          feedback: SizedBox(
            width: size,
            height: size,
            child: Material(
              color: Colors.transparent,
              child: Transform.rotate(
                angle: piece.angle,
                child: GarmentArt(found.first),
              ),
            ),
          ),
          childWhenDragging: SizedBox(width: size, height: size),
          onDragStarted: () {
            app.checkpoint();
            setState(() => selected = i);
          },
          onDragEnd: (details) {
            final render =
                canvasKey.currentContext!.findRenderObject() as RenderBox;
            final center = render.globalToLocal(
              details.offset + Offset(size / 2, size / 2),
            );
            app.updatePiece(
              i,
              app.pieces[i].copy(
                x: (center.dx / box.maxWidth).clamp(.08, .92),
                y: (center.dy / box.maxHeight).clamp(.1, .9),
              ),
            );
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => selected = i),
            child: Transform.rotate(
              angle: piece.angle,
              child: AnimatedContainer(
                duration: app.motionReduced ? Duration.zero : MotionTokens.fast,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: selected == i && !exporting
                      ? [
                          BoxShadow(
                            color: app
                                .palette(Theme.of(context).brightness)
                                .secondary
                                .withValues(alpha: .32),
                            blurRadius: 16,
                          ),
                        ]
                      : null,
                  border: selected == i && !exporting
                      ? Border.all(
                          color: app
                              .palette(Theme.of(context).brightness)
                              .accent,
                          width: 1.8,
                        )
                      : null,
                ),
                child: CozySpringPop(
                  reduced: app.motionReduced,
                  child: GarmentArt(found.first),
                ),
              ),
            ),
          ),
        ),
      ),
    ];
  }

  Future<void> pickPiece() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => SizedBox(
        height: MediaQuery.sizeOf(c).height * .65,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SectionTitle('Start with something you love'),
            ...app.wardrobe
                .where(
                  (g) =>
                      !g.archived && !app.pieces.any((p) => p.itemId == g.id),
                )
                .map(
                  (g) => ListTile(
                    leading: SizedBox(
                      width: 54,
                      height: 54,
                      child: GarmentArt(g),
                    ),
                    title: Text(g.name),
                    subtitle: Text('${g.color} · ${g.category}'),
                    trailing: const Icon(Icons.add_circle_outline),
                    onTap: () {
                      app.addPiece(g);
                      setState(() => selected = app.pieces.length - 1);
                      Navigator.pop(c);
                    },
                  ),
                ),
            if (app.wardrobe.isEmpty)
              const Text('Add clothing in your wardrobe first.'),
          ],
        ),
      ),
    );
  }

  Widget controls() {
    if (selected == null || selected! >= app.pieces.length)
      return const SizedBox.shrink();
    final index = selected!, piece = app.pieces[index];
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.zoom_out_map, size: 18),
              const SizedBox(width: 8),
              const Text('Size'),
              Expanded(
                child: Slider(
                  min: .5,
                  max: 1.6,
                  value: piece.scale.clamp(.5, 1.6),
                  onChangeStart: (_) => app.checkpoint(),
                  onChanged: (v) =>
                      app.updatePiece(index, app.pieces[index].copy(scale: v)),
                ),
              ),
              const SizedBox(width: 8),
              Text('${(piece.scale * 100).round()}%'),
            ],
          ),
          Row(
            children: [
              const Icon(Icons.rotate_right, size: 18),
              const SizedBox(width: 8),
              const Text('Angle'),
              Expanded(
                child: Slider(
                  min: -.8,
                  max: .8,
                  value: piece.angle.clamp(-.8, .8),
                  onChangeStart: (_) => app.checkpoint(),
                  onChanged: (v) =>
                      app.updatePiece(index, app.pieces[index].copy(angle: v)),
                ),
              ),
              IconButton(
                tooltip: 'Bring to front',
                onPressed: () {
                  app.bringForward(index);
                  setState(() => selected = app.pieces.length - 1);
                },
                icon: const Icon(Icons.flip_to_front),
              ),
              IconButton(
                tooltip: 'Remove from canvas',
                onPressed: () {
                  app.removePiece(index);
                  setState(() => selected = null);
                },
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
