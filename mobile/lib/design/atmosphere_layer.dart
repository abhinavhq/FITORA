import 'dart:math' as math;
import 'package:flutter/material.dart';

class AtmosphereLayer extends StatefulWidget {
  final String scene;
  final bool animate;
  final Widget child;
  const AtmosphereLayer({
    super.key,
    required this.scene,
    required this.animate,
    required this.child,
  });
  @override
  State<AtmosphereLayer> createState() => _AtmosphereLayerState();
}

class _AtmosphereLayerState extends State<AtmosphereLayer>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );
  void sync() {
    if (widget.animate && widget.scene != 'none') {
      if (!controller.isAnimating) controller.repeat();
    } else {
      controller.stop();
      controller.value = 0;
    }
  }

  @override
  void initState() {
    super.initState();
    sync();
  }

  @override
  void didUpdateWidget(AtmosphereLayer old) {
    super.didUpdateWidget(old);
    sync();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.child,
      if (widget.scene != 'none')
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: AnimatedBuilder(
                animation: controller,
                builder: (context, _) => CustomPaint(
                  painter: AtmospherePainter(
                    widget.scene,
                    controller.value,
                    Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class AtmospherePainter extends CustomPainter {
  final String scene;
  final double t;
  final Color color;
  AtmospherePainter(this.scene, this.t, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: .12)
      ..strokeWidth = 1;
    for (var i = 0; i < 20; i++) {
      final x = ((i * 0.61803398875 + t * .08) % 1) * size.width;
      final y =
          ((i * .38196601125 + t * (scene == 'rain' ? 3 : 1)) % 1) *
          size.height;
      if (scene == 'rain') {
        canvas.drawLine(Offset(x, y), Offset(x - 4, y + 15), paint);
      }
      if (scene == 'snow') {
        canvas.drawCircle(Offset(x, y), 2 + i % 3, paint);
      }
      if (scene == 'petals') {
        canvas.save();
        canvas.translate(x + math.sin(t * math.pi * 2 + i) * 18, y);
        canvas.rotate(t * math.pi * 2 + i);
        canvas.drawOval(const Rect.fromLTWH(-3, -6, 6, 12), paint);
        canvas.restore();
      }
      if (scene == 'fireflies') {
        canvas.drawCircle(
          Offset(x, y),
          2,
          Paint()
            ..color = color.withValues(
              alpha: .05 + .1 * (math.sin(t * math.pi * 2 + i) + 1) / 2,
            ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(AtmospherePainter old) =>
      old.t != t || old.scene != scene || old.color != color;
}
