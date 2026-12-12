import 'paper_shader.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'motion.dart';

/// Subtle deterministic paper/linen grain overlay.
class CozyGrainOverlay extends StatelessWidget {
  final double opacity;
  const CozyGrainOverlay({super.key, this.opacity = 0.032});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = (isDark ? Colors.white : const Color(0xFF4B382C)).withValues(
      alpha: opacity,
    );
    final fallback = CustomPaint(
      painter: _GrainPainter(color: color),
      child: const SizedBox.expand(),
    );
    return IgnorePointer(
      child: RepaintBoundary(
        child: ShaderPreferences.of(context)
            ? PaperShader(color: color, fallback: fallback)
            : fallback,
      ),
    );
  }
}

class _GrainPainter extends CustomPainter {
  final Color color;
  static final List<Offset> _points = List.generate(320, (i) {
    final x = ((i * 73 + 19) % 101) / 101.0;
    final y = ((i * 137 + 43) % 103) / 103.0;
    return Offset(x, y);
  });

  const _GrainPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var i = 0; i < _points.length; i++) {
      final p = _points[i];
      canvas.drawCircle(
        Offset(p.dx * size.width, p.dy * size.height),
        i.isEven ? 0.85 : 0.55,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GrainPainter old) => old.color != color;
}

/// Animated golden-hour background: gradient mesh, floating organic blobs,
/// drifting dust motes in sunlight, and optional pointer-following warm glow.
class CozyBackdrop extends StatefulWidget {
  final Widget child;
  final Offset pointerOffset;
  final bool showDust;
  final bool showCursorGlow;
  const CozyBackdrop({
    super.key,
    required this.child,
    this.pointerOffset = Offset.zero,
    this.showDust = true,
    this.showCursorGlow = false,
  });

  @override
  State<CozyBackdrop> createState() => _CozyBackdropState();
}

class _CozyBackdropState extends State<CozyBackdrop>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MotionPreferences.ambientOf(context)) {
      if (!controller.isAnimating) controller.repeat();
    } else {
      controller.stop();
      controller.value = .25;
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = scheme.primary;
    final secondary = scheme.secondary;
    final soft = scheme.primaryContainer;

    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: controller,
              builder: (context, _) => CustomPaint(
                painter: _CozyMeshPainter(
                  t: controller.value,
                  canvasColor: Theme.of(context).scaffoldBackgroundColor,
                  primary: primary,
                  secondary: secondary,
                  soft: soft,
                  isDark: isDark,
                  pointer: widget.pointerOffset,
                  showDust: widget.showDust,
                  showCursorGlow: widget.showCursorGlow,
                ),
              ),
            ),
          ),
        ),
        const Positioned.fill(child: CozyGrainOverlay()),
        widget.child,
      ],
    );
  }
}

class _CozyMeshPainter extends CustomPainter {
  final double t;
  final Color canvasColor, primary, secondary, soft;
  final bool isDark, showDust, showCursorGlow;
  final Offset pointer;

  const _CozyMeshPainter({
    required this.t,
    required this.canvasColor,
    required this.primary,
    required this.secondary,
    required this.soft,
    required this.isDark,
    required this.pointer,
    required this.showDust,
    required this.showCursorGlow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final phase = t * math.pi * 2;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(math.sin(phase) * 0.25 - 0.8, -1),
          end: Alignment(0.8 - math.cos(phase) * 0.25, 1),
          colors: [
            canvasColor,
            Color.lerp(canvasColor, soft, isDark ? .26 : .42)!,
            Color.lerp(canvasColor, secondary, isDark ? .12 : .10)!,
          ],
        ).createShader(Offset.zero & size),
    );

    // Organic floating blobs with subtle parallax shift.
    final px = (pointer.dx - 0.5) * 28;
    final py = (pointer.dy - 0.5) * 22;

    void drawBlob(
      Offset center,
      double rx,
      double ry,
      Color color,
      double rot,
    ) {
      final path = Path();
      const steps = 28;
      for (var i = 0; i <= steps; i++) {
        final a = (i / steps) * math.pi * 2;
        final wobble = 1 + 0.11 * math.sin(a * 3 + phase + rot);
        final x = center.dx + math.cos(a) * rx * wobble;
        final y = center.dy + math.sin(a) * ry * wobble;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26),
      );
    }

    drawBlob(
      Offset(
        size.width * .18 + math.sin(phase) * 22 + px * .6,
        size.height * .20 + math.cos(phase) * 16 + py * .6,
      ),
      size.shortestSide * .28,
      size.shortestSide * .22,
      secondary.withValues(alpha: isDark ? .14 : .20),
      0.4,
    );

    drawBlob(
      Offset(
        size.width * .84 + math.cos(phase * 1.1) * 18 - px * .8,
        size.height * .76 + math.sin(phase * .9) * 20 - py * .8,
      ),
      size.shortestSide * .32,
      size.shortestSide * .25,
      primary.withValues(alpha: isDark ? .14 : .12),
      1.9,
    );

    // Cursor-following warm lamp glow.
    if (showCursorGlow && pointer != Offset.zero) {
      final glowCenter = Offset(
        pointer.dx * size.width,
        pointer.dy * size.height,
      );
      canvas.drawCircle(
        glowCenter,
        140,
        Paint()
          ..shader = RadialGradient(
            colors: [
              secondary.withValues(alpha: isDark ? .18 : .22),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: glowCenter, radius: 140)),
      );
    }

    // Drifting dust particles in golden-hour sunlight.
    if (showDust) {
      for (var i = 0; i < 18; i++) {
        final baseX = ((i * 59 + 11) % 100) / 100.0;
        final baseY = ((i * 83 + 29) % 100) / 100.0;
        final driftX = math.sin(phase + i * 1.3) * 18;
        final dy = (baseY - (t * (0.25 + (i % 3) * 0.1))) % 1.0;
        final y = (dy < 0 ? dy + 1 : dy) * size.height;
        final x = baseX * size.width + driftX;
        final twinkle = 0.28 + 0.36 * (0.5 + 0.5 * math.sin(phase * 2 + i));
        canvas.drawCircle(
          Offset(x, y),
          1.4 + (i % 3) * 0.7,
          Paint()..color = secondary.withValues(alpha: twinkle),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CozyMeshPainter old) =>
      old.t != t ||
      old.pointer != pointer ||
      old.isDark != isDark ||
      old.primary != primary;
}

/// Interactive cozy illustration (steaming tea cup + swaying plant + sunlit window)
/// that reacts to login/form states (focused, typing, valid, error).
class CozyCornerScene extends StatefulWidget {
  final bool focused;
  final bool typing;
  final bool valid;
  final bool hasError;
  final double size;
  const CozyCornerScene({
    super.key,
    this.focused = false,
    this.typing = false,
    this.valid = false,
    this.hasError = false,
    this.size = 112,
  });

  @override
  State<CozyCornerScene> createState() => _CozyCornerSceneState();
}

class _CozyCornerSceneState extends State<CozyCornerScene>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MotionPreferences.ambientOf(context)) {
      if (!controller.isAnimating) controller.repeat();
    } else {
      controller.stop();
      controller.value = .35;
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedScale(
      scale: motionDisabled(context)
          ? 1
          : widget.valid
          ? 1.05
          : widget.focused
          ? 1.02
          : 1.0,
      duration: MotionTokens.medium,
      curve: MotionTokens.easeOutBack,
      child: SizedBox(
        width: widget.size,
        height: widget.size * 0.82,
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) => CustomPaint(
            painter: _CozyScenePainter(
              t: controller.value,
              primary: scheme.primary,
              secondary: scheme.secondary,
              ink: scheme.onSurface,
              soft: scheme.primaryContainer,
              focused: widget.focused,
              typing: widget.typing,
              valid: widget.valid,
              hasError: widget.hasError,
            ),
          ),
        ),
      ),
    );
  }
}

class _CozyScenePainter extends CustomPainter {
  final double t;
  final Color primary, secondary, ink, soft;
  final bool focused, typing, valid, hasError;
  const _CozyScenePainter({
    required this.t,
    required this.primary,
    required this.secondary,
    required this.ink,
    required this.soft,
    required this.focused,
    required this.typing,
    required this.valid,
    required this.hasError,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final phase = t * math.pi * 2;

    // Warm window glow behind cup & plant.
    final windowRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * .08, h * .08, w * .84, h * .76),
      const Radius.circular(18),
    );
    canvas.drawRRect(
      windowRect,
      Paint()
        ..color = (hasError ? Colors.redAccent : secondary).withValues(
          alpha: focused ? .26 : .14,
        ),
    );

    // Table surface line.
    canvas.drawLine(
      Offset(w * .06, h * .84),
      Offset(w * .94, h * .84),
      Paint()
        ..color = ink.withValues(alpha: .28)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    // Swaying terracotta potted plant on the left.
    final sway = math.sin(phase) * (valid ? 4.5 : 2.5);
    final potPath = Path()
      ..moveTo(w * .16, h * .64)
      ..lineTo(w * .32, h * .64)
      ..lineTo(w * .29, h * .84)
      ..lineTo(w * .19, h * .84)
      ..close();
    canvas.drawPath(potPath, Paint()..color = primary.withValues(alpha: .88));

    final stemPaint = Paint()
      ..color = const Color(0xFF5D7D5C)
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final leafFill = Paint()
      ..color = valid ? const Color(0xFF6B8F69) : const Color(0xFF7B9B79);

    void drawLeaf(Offset base, double angle, double len) {
      final tip = Offset(
        base.dx + math.cos(angle) * len + sway * .6,
        base.dy + math.sin(angle) * len,
      );
      canvas.drawLine(base, tip, stemPaint);
      canvas.save();
      canvas.translate(tip.dx, tip.dy);
      canvas.rotate(angle + math.pi / 2);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 9, height: 15),
        leafFill,
      );
      canvas.restore();
    }

    drawLeaf(Offset(w * .24, h * .64), -math.pi * .65, h * .24);
    drawLeaf(Offset(w * .24, h * .64), -math.pi * .48, h * .30);
    drawLeaf(Offset(w * .24, h * .64), -math.pi * .32, h * .22);

    // Ceramic tea/coffee cup on the right.
    final cupRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * .48, h * .54, w * .28, h * .30),
      bottomLeft: const Radius.circular(14),
      bottomRight: const Radius.circular(14),
      topLeft: const Radius.circular(4),
      topRight: const Radius.circular(4),
    );
    canvas.drawRRect(cupRect, Paint()..color = soft);
    canvas.drawRRect(
      cupRect,
      Paint()
        ..color = ink.withValues(alpha: .35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    // Cup handle.
    canvas.drawArc(
      Rect.fromLTWH(w * .73, h * .59, w * .10, h * .16),
      -math.pi / 2,
      math.pi,
      false,
      Paint()
        ..color = ink.withValues(alpha: .35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    // Rising steam wisps (livelier while typing or valid).
    final steamSpeed = typing ? 2 : 1;
    final steamPaint = Paint()
      ..color = (valid ? secondary : ink).withValues(alpha: focused ? .42 : .24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 3; i++) {
      final xBase = w * (.54 + i * .07);
      final rise = (t * steamSpeed + i * .3) % 1.0;
      final steamPath = Path()
        ..moveTo(xBase, h * .49 - rise * 6)
        ..quadraticBezierTo(
          xBase + math.sin(phase + i) * 5,
          h * .38 - rise * 10,
          xBase - math.cos(phase + i) * 4,
          h * .27 - rise * 14,
        );
      canvas.drawPath(steamPath, steamPaint);
    }

    // Small golden star/sparkle when form input is valid.
    if (valid) {
      final center = Offset(w * .82, h * .24);
      final spark = Paint()..color = secondary;
      canvas.drawCircle(center, 3.2, spark);
      canvas.drawLine(
        center.translate(-6, 0),
        center.translate(6, 0),
        spark..strokeWidth = 1.6,
      );
      canvas.drawLine(
        center.translate(0, -6),
        center.translate(0, 6),
        spark..strokeWidth = 1.6,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CozyScenePainter old) =>
      old.t != t ||
      old.focused != focused ||
      old.typing != typing ||
      old.valid != valid ||
      old.hasError != hasError;
}

/// Custom cozy steaming cup / candle / plant loader.
enum CozyLoaderKind { cup, candle, plant }

class CozyLoader extends StatefulWidget {
  final CozyLoaderKind kind;
  final String? label;
  final double size;
  const CozyLoader({
    super.key,
    this.kind = CozyLoaderKind.cup,
    this.label,
    this.size = 44,
  });

  @override
  State<CozyLoader> createState() => _CozyLoaderState();
}

class _CozyLoaderState extends State<CozyLoader>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MotionPreferences.ambientOf(context)) {
      if (!controller.isAnimating) controller.repeat();
    } else {
      controller.stop();
      controller.value = .5;
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: widget.size,
          height: widget.size,
          child: AnimatedBuilder(
            animation: controller,
            builder: (context, _) => CustomPaint(
              painter: _CozyLoaderPainter(
                t: controller.value,
                kind: widget.kind,
                primary: scheme.primary,
                secondary: scheme.secondary,
                soft: scheme.primaryContainer,
              ),
            ),
          ),
        ),
        if (widget.label != null) ...[
          const SizedBox(height: 8),
          Text(widget.label!, style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  }
}

class _CozyLoaderPainter extends CustomPainter {
  final double t;
  final CozyLoaderKind kind;
  final Color primary, secondary, soft;
  const _CozyLoaderPainter({
    required this.t,
    required this.kind,
    required this.primary,
    required this.secondary,
    required this.soft,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final phase = t * math.pi * 2;
    switch (kind) {
      case CozyLoaderKind.cup:
        final fill = 0.25 + 0.65 * (0.5 - 0.5 * math.cos(phase));
        final cup = RRect.fromRectAndCorners(
          Rect.fromLTWH(w * .22, h * .38, w * .52, h * .46),
          bottomLeft: const Radius.circular(12),
          bottomRight: const Radius.circular(12),
        );
        canvas.drawRRect(cup, Paint()..color = soft);
        canvas.save();
        canvas.clipRRect(cup);
        canvas.drawRect(
          Rect.fromLTWH(w * .22, h * (.84 - .46 * fill), w * .52, h * .46),
          Paint()..color = primary.withValues(alpha: .78),
        );
        canvas.restore();
        for (var i = 0; i < 2; i++) {
          final x = w * (.38 + i * .18);
          canvas.drawLine(
            Offset(x + math.sin(phase + i) * 2.5, h * .30),
            Offset(x - math.cos(phase + i) * 2.5, h * .14),
            Paint()
              ..color = secondary
              ..strokeWidth = 2
              ..strokeCap = StrokeCap.round,
          );
        }
      case CozyLoaderKind.candle:
        final flicker = 1 + math.sin(phase * 2) * .16;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * .34, h * .46, w * .32, h * .42),
            const Radius.circular(6),
          ),
          Paint()..color = soft,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(w * .5, h * .30),
            width: w * .18 * flicker,
            height: h * .24 * flicker,
          ),
          Paint()..color = secondary,
        );
      case CozyLoaderKind.plant:
        final grow = 0.4 + 0.6 * (0.5 - 0.5 * math.cos(phase));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * .32, h * .64, w * .36, h * .24),
            const Radius.circular(6),
          ),
          Paint()..color = primary,
        );
        final stem = Path()
          ..moveTo(w * .5, h * .64)
          ..quadraticBezierTo(
            w * (.5 + math.sin(phase) * .08),
            h * (.64 - .28 * grow),
            w * .5,
            h * (.64 - .42 * grow),
          );
        canvas.drawPath(
          stem,
          Paint()
            ..color = const Color(0xFF5D7D5C)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _CozyLoaderPainter old) => old.t != t;
}
