import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// Consistent motion design tokens across FITORA.
class MotionTokens {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
  static const Duration delight = Duration(milliseconds: 600);
  static const Duration theme = Duration(milliseconds: 240);

  static const Curve easeOutBack = Curves.easeOutBack;
  static const Curve easeOutCubic = Curves.easeOutCubic;
  static const Curve gentle = Curves.easeInOutCubic;

  /// spring(mass: 1, stiffness: 80, damping: 12)
  static const SpringDescription spring = SpringDescription(
    mass: 1,
    stiffness: 80,
    damping: 12,
  );
}

class MotionPreferences extends InheritedWidget {
  final bool reduced;
  final bool ambient;
  const MotionPreferences({
    super.key,
    required this.reduced,
    this.ambient = true,
    required super.child,
  });

  static bool of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<MotionPreferences>()
          ?.reduced ??
      false;

  static bool ambientOf(BuildContext context) {
    final prefs = context
        .dependOnInheritedWidgetOfExactType<MotionPreferences>();
    final reduced = prefs?.reduced ?? false;
    final ambient = prefs?.ambient ?? true;
    return ambient && !motionDisabled(context, reduced: reduced);
  }

  @override
  bool updateShouldNotify(MotionPreferences oldWidget) =>
      oldWidget.reduced != reduced || oldWidget.ambient != ambient;
}

bool motionDisabled(BuildContext context, {bool reduced = false}) =>
    reduced ||
    MotionPreferences.of(context) ||
    MediaQuery.disableAnimationsOf(context);

/// One finite entrance. Never loops or delays an action.
class MotionEntrance extends StatefulWidget {
  final Widget child;
  final bool reduced;
  final Duration duration;
  final Offset offset;
  const MotionEntrance({
    super.key,
    required this.child,
    this.reduced = false,
    this.duration = MotionTokens.slow,
    this.offset = const Offset(0, .025),
  });
  @override
  State<MotionEntrance> createState() => _MotionEntranceState();
}

class _MotionEntranceState extends State<MotionEntrance>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  bool started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    updateMotion();
  }

  @override
  void didUpdateWidget(covariant MotionEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    updateMotion();
  }

  void updateMotion() {
    if (motionDisabled(context, reduced: widget.reduced)) {
      controller.value = 1;
      started = true;
    } else if (!started) {
      started = true;
      controller.forward();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: controller.drive(CurveTween(curve: Curves.easeOut)),
    child: SlideTransition(
      position: controller.drive(
        Tween(
          begin: widget.offset,
          end: Offset.zero,
        ).chain(CurveTween(curve: MotionTokens.easeOutCubic)),
      ),
      child: widget.child,
    ),
  );
}

/// Keeps InkWell/keyboard semantics on the child while adding pointer feedback.
class MotionPress extends StatefulWidget {
  final Widget child;
  final bool reduced;
  final Color? hoverGlow;
  final double borderRadius;
  const MotionPress({
    super.key,
    required this.child,
    this.reduced = false,
    this.hoverGlow,
    this.borderRadius = 24,
  });
  @override
  State<MotionPress> createState() => _MotionPressState();
}

class _MotionPressState extends State<MotionPress> {
  bool pressed = false, hovered = false;
  @override
  Widget build(BuildContext context) {
    final disabled = motionDisabled(context, reduced: widget.reduced);
    return MouseRegion(
      onEnter: (_) => setState(() => hovered = true),
      onExit: (_) => setState(() => hovered = false),
      child: Listener(
        onPointerDown: (_) => setState(() => pressed = true),
        onPointerUp: (_) => setState(() => pressed = false),
        onPointerCancel: (_) => setState(() => pressed = false),
        child: AnimatedContainer(
          duration: disabled ? Duration.zero : MotionTokens.fast,
          curve: MotionTokens.easeOutCubic,
          decoration: widget.hoverGlow != null && hovered && !disabled
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  boxShadow: [
                    BoxShadow(
                      color: widget.hoverGlow!.withValues(alpha: .22),
                      blurRadius: 20,
                      spreadRadius: 1,
                    ),
                  ],
                )
              : null,
          child: AnimatedScale(
            scale: disabled
                ? 1
                : pressed
                ? .98
                : hovered
                ? 1.015
                : 1,
            duration: disabled ? Duration.zero : MotionTokens.fast,
            curve: MotionTokens.easeOutCubic,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Reusable spring pop utility (equivalent to useSpringPop) using spring(1, 80, 12).
class CozySpringPop extends StatefulWidget {
  final Widget child;
  final bool trigger;
  final Duration delay;
  final double initialScale;
  final bool reduced;
  const CozySpringPop({
    super.key,
    required this.child,
    this.trigger = true,
    this.delay = Duration.zero,
    this.initialScale = .84,
    this.reduced = false,
  });

  @override
  State<CozySpringPop> createState() => _CozySpringPopState();
}

class _CozySpringPopState extends State<CozySpringPop>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController.unbounded(vsync: this);
  bool _launched = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant CozySpringPop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger && !oldWidget.trigger) _launched = false;
    _sync();
  }

  void _sync() {
    if (motionDisabled(context, reduced: widget.reduced)) {
      controller.value = 1;
      _launched = true;
      return;
    }
    if (!widget.trigger || _launched) return;
    _launched = true;
    controller.value = 0;
    if (widget.delay == Duration.zero) {
      _runSpring();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) _runSpring();
      });
    }
  }

  void _runSpring() {
    final sim = SpringSimulation(MotionTokens.spring, 0, 1, 0.2);
    controller.animateWith(sim);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, child) {
      final t = controller.value;
      final opacity = t.clamp(0.0, 1.0);
      final scale = widget.initialScale + (1 - widget.initialScale) * t;
      return Opacity(
        opacity: opacity,
        child: Transform.scale(scale: scale.clamp(0.5, 1.18), child: child),
      );
    },
    child: widget.child,
  );
}

/// Reusable stagger reveal utility (equivalent to useStaggerReveal).
class CozyStaggerReveal extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration stepDelay;
  final Duration duration;
  final Offset offset;
  final bool reduced;
  const CozyStaggerReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.stepDelay = const Duration(milliseconds: 55),
    this.duration = MotionTokens.slow,
    this.offset = const Offset(0, 18),
    this.reduced = false,
  });

  @override
  State<CozyStaggerReveal> createState() => _CozyStaggerRevealState();
}

class _CozyStaggerRevealState extends State<CozyStaggerReveal>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeStart();
  }

  @override
  void didUpdateWidget(covariant CozyStaggerReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    _maybeStart();
  }

  void _maybeStart() {
    if (motionDisabled(context, reduced: widget.reduced)) {
      controller.value = 1;
      _started = true;
      return;
    }
    if (_started) return;
    _started = true;
    final cappedIndex = widget.index.clamp(0, 10);
    final delay = widget.stepDelay * cappedIndex;
    if (delay == Duration.zero) {
      controller.forward();
    } else {
      Future<void>.delayed(delay, () {
        if (mounted) controller.forward();
      });
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, child) {
      final eased = MotionTokens.easeOutCubic.transform(controller.value);
      final dx = widget.offset.dx * (1 - eased);
      final dy = widget.offset.dy * (1 - eased);
      final scale = 0.97 + 0.03 * eased;
      return Opacity(
        opacity: controller.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(dx, dy),
          child: Transform.scale(scale: scale, child: child),
        ),
      );
    },
    child: widget.child,
  );
}

/// Letter-by-letter heading reveal while keeping full text accessible to Semantics and finders.
class CozyTypewriterHeading extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final Duration duration;
  final Duration delay;
  final bool reduced;
  const CozyTypewriterHeading(
    this.text, {
    super.key,
    this.style,
    this.duration = MotionTokens.delight,
    this.delay = const Duration(milliseconds: 140),
    this.reduced = false,
  });

  @override
  State<CozyTypewriterHeading> createState() => _CozyTypewriterHeadingState();
}

class _CozyTypewriterHeadingState extends State<CozyTypewriterHeading>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  String _lastText = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync(reset: _lastText != widget.text);
  }

  @override
  void didUpdateWidget(covariant CozyTypewriterHeading oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync(reset: oldWidget.text != widget.text);
  }

  void _sync({required bool reset}) {
    _lastText = widget.text;
    if (motionDisabled(context, reduced: widget.reduced)) {
      controller.value = 1;
      return;
    }
    if (reset) {
      controller.value = 0;
      Future<void>.delayed(widget.delay, () {
        if (mounted) controller.forward(from: 0);
      });
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.text,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final t = MotionTokens.easeOutCubic.transform(controller.value);
          final count = (widget.text.length * t).ceil().clamp(
            0,
            widget.text.length,
          );
          final shown = widget.text.substring(0, count);
          final hidden = widget.text.substring(count);
          return ExcludeSemantics(
            child: Text.rich(
              TextSpan(
                style: widget.style,
                children: [
                  TextSpan(text: shown),
                  if (hidden.isNotEmpty)
                    TextSpan(
                      text: hidden,
                      style: const TextStyle(color: Colors.transparent),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Subtle horizontal shake triggered when [triggerCount] increments.
class CozyShake extends StatefulWidget {
  final Widget child;
  final int triggerCount;
  final bool reduced;
  const CozyShake({
    super.key,
    required this.child,
    required this.triggerCount,
    this.reduced = false,
  });

  @override
  State<CozyShake> createState() => _CozyShakeState();
}

class _CozyShakeState extends State<CozyShake>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: MotionTokens.slow,
  );

  @override
  void didUpdateWidget(covariant CozyShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.triggerCount > oldWidget.triggerCount &&
        !motionDisabled(context, reduced: widget.reduced)) {
      controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, child) {
      final dx =
          math.sin(controller.value * math.pi * 5) *
          8 *
          (1 - controller.value);
      return Transform.translate(offset: Offset(dx, 0), child: child);
    },
    child: widget.child,
  );
}

/// Self-drawing animated checkmark using vector path extraction.
class CozyCheckmark extends StatefulWidget {
  final Color color;
  final double size;
  final double strokeWidth;
  final bool animate;
  const CozyCheckmark({
    super.key,
    required this.color,
    this.size = 20,
    this.strokeWidth = 2.2,
    this.animate = true,
  });

  @override
  State<CozyCheckmark> createState() => _CozyCheckmarkState();
}

class _CozyCheckmarkState extends State<CozyCheckmark>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: MotionTokens.medium,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.animate || motionDisabled(context)) {
      controller.value = 1;
    } else {
      controller.forward();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => CustomPaint(
      size: Size.square(widget.size),
      painter: _CheckPainter(
        progress: MotionTokens.easeOutCubic.transform(controller.value),
        color: widget.color,
        strokeWidth: widget.strokeWidth,
      ),
    ),
  );
}

class _CheckPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;
  const _CheckPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * .20, size.height * .54)
      ..lineTo(size.width * .42, size.height * .76)
      ..lineTo(size.width * .82, size.height * .28);
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final extracted = metrics.first.extractPath(
      0,
      metrics.first.length * progress.clamp(0.0, 1.0),
    );
    canvas.drawPath(
      extracted,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _CheckPainter old) =>
      old.progress != progress || old.color != color;
}

/// Particle / heart burst when [burstKey] increments.
class CozyParticleBurst extends StatefulWidget {
  final Widget child;
  final int burstKey;
  final List<Color> colors;
  final bool hearts;
  const CozyParticleBurst({
    super.key,
    required this.child,
    required this.burstKey,
    this.colors = const [
      Color(0xFF96442D),
      Color(0xFFD4944A),
      Color(0xFFC98A92),
      Color(0xFF6F8B6D),
    ],
    this.hearts = false,
  });

  @override
  State<CozyParticleBurst> createState() => _CozyParticleBurstState();
}

class _CozyParticleBurstState extends State<CozyParticleBurst>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: MotionTokens.delight,
  );

  @override
  void didUpdateWidget(covariant CozyParticleBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.burstKey > oldWidget.burstKey && !motionDisabled(context)) {
      controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    alignment: Alignment.center,
    children: [
      widget.child,
      Positioned.fill(
        child: IgnorePointer(
          child: AnimatedBuilder(
            animation: controller,
            builder: (context, _) {
              if (controller.value == 0 || controller.isDismissed) {
                return const SizedBox.shrink();
              }
              return CustomPaint(
                painter: _BurstPainter(
                  progress: controller.value,
                  colors: widget.colors,
                  hearts: widget.hearts,
                ),
              );
            },
          ),
        ),
      ),
    ],
  );
}

class _BurstPainter extends CustomPainter {
  final double progress;
  final List<Color> colors;
  final bool hearts;
  const _BurstPainter({
    required this.progress,
    required this.colors,
    required this.hearts,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final eased = MotionTokens.easeOutCubic.transform(progress);
    final alpha = (1 - progress).clamp(0.0, 1.0);
    final center = size.center(Offset.zero);
    const count = 10;
    for (var i = 0; i < count; i++) {
      final angle = (math.pi * 2 / count) * i + (i.isEven ? .15 : -.1);
      final radius = (18 + (i % 3) * 10) * eased;
      final p = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius - (eased * 8),
      );
      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: alpha);
      final r = (3.4 - eased * 1.4).clamp(1.2, 4.0);
      if (hearts && i % 2 == 0) {
        final path = Path()
          ..moveTo(p.dx, p.dy + r)
          ..cubicTo(
            p.dx - r * 1.6,
            p.dy - r * .3,
            p.dx - r * .8,
            p.dy - r * 1.6,
            p.dx,
            p.dy - r * .6,
          )
          ..cubicTo(
            p.dx + r * .8,
            p.dy - r * 1.6,
            p.dx + r * 1.6,
            p.dy - r * .3,
            p.dx,
            p.dy + r,
          );
        canvas.drawPath(path, paint);
      } else {
        canvas.drawCircle(p, r, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter old) => old.progress != progress;
}

/// Warm shimmer skeleton placeholder.
class CozySkeletonShimmer extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;
  const CozySkeletonShimmer({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius = 18,
  });

  @override
  State<CozySkeletonShimmer> createState() => _CozySkeletonShimmerState();
}

class _CozySkeletonShimmerState extends State<CozySkeletonShimmer>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MotionPreferences.ambientOf(context)) {
      if (!controller.isAnimating) controller.repeat();
    } else {
      controller.stop();
      controller.value = .45;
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
    final base = scheme.primaryContainer.withValues(alpha: .55);
    final highlight = scheme.surface;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          gradient: LinearGradient(
            begin: Alignment(-1.4 + controller.value * 2.8, -0.2),
            end: Alignment(-0.4 + controller.value * 2.8, 0.2),
            colors: [base, highlight, base],
          ),
        ),
      ),
    );
  }
}

/// Swipe-to-dismiss card wrapper with spring(1, 80, 12) snap-back physics.
class CozySwipeDismiss extends StatefulWidget {
  final Widget child;
  final VoidCallback onDismissed;
  final double threshold;
  const CozySwipeDismiss({
    super.key,
    required this.child,
    required this.onDismissed,
    this.threshold = 110,
  });

  @override
  State<CozySwipeDismiss> createState() => _CozySwipeDismissState();
}

class _CozySwipeDismissState extends State<CozySwipeDismiss>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController.unbounded(vsync: this);
  double dragX = 0;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _snapBack() {
    if (motionDisabled(context)) {
      setState(() => dragX = 0);
      return;
    }
    final sim = SpringSimulation(MotionTokens.spring, dragX, 0, 0);
    controller.animateWith(sim);
    void sync() => setState(() => dragX = controller.value);
    controller.addListener(sync);
    controller.animateWith(sim).whenCompleteOrCancel(() {
      if (mounted) controller.removeListener(sync);
    });
  }

  @override
  Widget build(BuildContext context) {
    final progress = (dragX.abs() / widget.threshold).clamp(0.0, 1.0);
    return GestureDetector(
      onHorizontalDragUpdate: (d) => setState(() => dragX += d.delta.dx),
      onHorizontalDragEnd: (_) {
        if (dragX.abs() >= widget.threshold) {
          widget.onDismissed();
        } else {
          _snapBack();
        }
      },
      child: Opacity(
        opacity: (1 - progress * 0.55).clamp(0.35, 1.0),
        child: Transform.translate(
          offset: Offset(dragX, 0),
          child: Transform.rotate(
            angle: (dragX / 900).clamp(-0.08, 0.08),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Parallax scroll offset header.
class CozyParallaxHeader extends StatelessWidget {
  final ScrollController controller;
  final double maxOffset;
  final Widget child;
  const CozyParallaxHeader({
    super.key,
    required this.controller,
    this.maxOffset = 28,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, child) {
      if (motionDisabled(context) || !controller.hasClients) {
        return child!;
      }
      final offset = (controller.offset * 0.14).clamp(-maxOffset, maxOffset);
      return Transform.translate(offset: Offset(0, offset), child: child);
    },
    child: child,
  );
}

/// Smooth cozy page route: fade + gentle slide + subtle scale.
class CozyPageRoute<T> extends PageRouteBuilder<T> {
  CozyPageRoute({required WidgetBuilder builder, super.settings})
    : super(
        transitionDuration: MotionTokens.slow,
        reverseTransitionDuration: MotionTokens.medium,
        pageBuilder: (context, animation, secondaryAnimation) => builder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (motionDisabled(context)) return child;
          final curved = CurvedAnimation(
            parent: animation,
            curve: MotionTokens.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.03),
                end: Offset.zero,
              ).animate(curved),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.985, end: 1).animate(curved),
                child: child,
              ),
            ),
          );
        },
      );
}

/// Warm radial curtain reveal overlay when entering the workspace.
class CozyCurtainReveal extends StatefulWidget {
  final Widget child;
  final bool trigger;
  final VoidCallback? onCompleted;
  const CozyCurtainReveal({
    super.key,
    required this.child,
    required this.trigger,
    this.onCompleted,
  });

  @override
  State<CozyCurtainReveal> createState() => _CozyCurtainRevealState();
}

class _CozyCurtainRevealState extends State<CozyCurtainReveal>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: MotionTokens.delight,
  );

  @override
  void didUpdateWidget(covariant CozyCurtainReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger && !oldWidget.trigger) {
      if (motionDisabled(context)) {
        widget.onCompleted?.call();
      } else {
        controller.forward(from: 0).whenComplete(() {
          if (mounted) widget.onCompleted?.call();
        });
      }
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      if (widget.trigger)
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: controller,
              builder: (context, _) => CustomPaint(
                painter: _CurtainPainter(
                  progress: MotionTokens.easeOutCubic.transform(
                    controller.value,
                  ),
                  color: Theme.of(context).scaffoldBackgroundColor,
                  glow: Theme.of(context).colorScheme.secondary,
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class _CurtainPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color glow;
  const _CurtainPainter({
    required this.progress,
    required this.color,
    required this.glow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final maxR = math.sqrt(size.width * size.width + size.height * size.height) * 0.72;
    final radius = maxR * progress;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: (progress * 1.15).clamp(0.0, 0.96)),
            glow.withValues(alpha: (progress * 0.45).clamp(0.0, 0.45)),
            Colors.transparent,
          ],
          stops: const [0.0, 0.72, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius + 1)),
    );
  }

  @override
  bool shouldRepaint(covariant _CurtainPainter old) => old.progress != progress;
}

/// Bouncy cozy toast with self-drawing checkmark.
void showCozyToast(
  BuildContext context,
  String message, {
  IconData? icon,
  bool success = true,
}) {
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) {
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(message)));
    return;
  }
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (c) => _CozyToastOverlay(
      message: message,
      icon: icon,
      success: success,
      onDismiss: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

class _CozyToastOverlay extends StatefulWidget {
  final String message;
  final IconData? icon;
  final bool success;
  final VoidCallback onDismiss;
  const _CozyToastOverlay({
    required this.message,
    this.icon,
    required this.success,
    required this.onDismiss,
  });

  @override
  State<_CozyToastOverlay> createState() => _CozyToastOverlayState();
}

class _CozyToastOverlayState extends State<_CozyToastOverlay>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: MotionTokens.slow,
  );
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();
    controller.forward();
    _dismissTimer = Timer(const Duration(milliseconds: 2200), () async {
      if (!mounted) return;
      await controller.reverse();
      if (mounted) widget.onDismiss();
    });
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reduced = motionDisabled(context);
    final curved = CurvedAnimation(
      parent: controller,
      curve: MotionTokens.easeOutBack,
      reverseCurve: Curves.easeIn,
    );
    return Positioned(
      left: 20,
      right: 20,
      bottom: 96,
      child: SafeArea(
        child: IgnorePointer(
          child: Center(
            child: FadeTransition(
              opacity: reduced
                  ? const AlwaysStoppedAnimation(1)
                  : controller,
              child: SlideTransition(
                position: reduced
                    ? const AlwaysStoppedAnimation(Offset.zero)
                    : Tween<Offset>(
                        begin: const Offset(0, 0.35),
                        end: Offset.zero,
                      ).animate(curved),
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 420),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surface.withValues(alpha: .96),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: scheme.primary.withValues(alpha: .2),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .10),
                          blurRadius: 22,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.success)
                          CozyCheckmark(color: scheme.primary, size: 20)
                        else
                          Icon(
                            widget.icon ?? Icons.info_outline,
                            size: 20,
                            color: scheme.primary,
                          ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            widget.message,
                            style: TextStyle(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
