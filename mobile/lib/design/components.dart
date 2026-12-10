import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/models.dart';
import 'cozy_illustrations.dart';
import 'garment_art.dart';
import 'motion.dart';
import 'tokens.dart';

class SectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onTap;
  const SectionTitle(this.title, {super.key, this.action, this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 30, bottom: 16),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.headlineMedium),
        ),
        if (action != null) TextButton(onPressed: onTap, child: Text(action!)),
      ],
    ),
  );
}

class Eyebrow extends StatelessWidget {
  final String text;
  final Color? color;
  const Eyebrow(this.text, {super.key, this.color});
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(
      fontSize: 10,
      letterSpacing: 2,
      fontWeight: FontWeight.w700,
      color: color ?? Theme.of(context).colorScheme.primary,
    ),
  );
}

/// Warm glassmorphism card with subtle inner border and cozy elevation shadow.
class CozyGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? tint;
  final VoidCallback? onTap;
  const CozyGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = CozyRadius.lg,
    this.tint,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = (tint ?? scheme.surface).withValues(
      alpha: isDark ? .76 : .84,
    );
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: baseColor,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: (isDark ? Colors.white : scheme.primary).withValues(
                alpha: isDark ? .12 : .10,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? .26 : .05),
                blurRadius: 22,
                spreadRadius: -4,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
    if (onTap == null) return card;
    return MotionPress(
      hoverGlow: scheme.secondary,
      borderRadius: borderRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        child: card,
      ),
    );
  }
}

/// Animated garment card with hover glow, spring press, and heart particle burst on favorite.
class GarmentCard extends StatefulWidget {
  final Garment garment;
  final VoidCallback onTap;
  final VoidCallback? favorite;
  final Color? background;
  const GarmentCard(
    this.garment, {
    super.key,
    required this.onTap,
    this.favorite,
    this.background,
  });

  @override
  State<GarmentCard> createState() => _GarmentCardState();
}

class _GarmentCardState extends State<GarmentCard> {
  int _heartBurst = 0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MotionPress(
      reduced: MotionPreferences.of(context),
      hoverGlow: scheme.secondary,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: widget.background ?? scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: scheme.primary.withValues(alpha: .08),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .04),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: GarmentArt(widget.garment),
                      ),
                    ),
                    if (widget.favorite != null)
                      Positioned(
                        top: 3,
                        right: 3,
                        child: CozyParticleBurst(
                          burstKey: _heartBurst,
                          hearts: true,
                          colors: [
                            scheme.primary,
                            scheme.secondary,
                            CozyPaletteColors.dustyRose,
                          ],
                          child: IconButton(
                            tooltip: widget.garment.favorite
                                ? 'Remove favorite'
                                : 'Favorite piece',
                            onPressed: () {
                              if (!widget.garment.favorite) {
                                setState(() => _heartBurst++);
                              }
                              widget.favorite!();
                            },
                            icon: AnimatedSwitcher(
                              duration: MotionTokens.fast,
                              transitionBuilder: (child, anim) =>
                                  ScaleTransition(scale: anim, child: child),
                              child: Icon(
                                widget.garment.favorite
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                key: ValueKey(widget.garment.favorite),
                                size: 19,
                                color: scheme.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
              child: Text(
                widget.garment.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 3, 4, 2),
              child: Text(
                '${widget.garment.color} · ${widget.garment.category}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Illustrated cozy empty state with warm scene and friendly copy.
class EmptyState extends StatelessWidget {
  final String title, body, action;
  final VoidCallback onTap;
  final IconData icon;
  const EmptyState({
    super.key,
    required this.title,
    required this.body,
    required this.action,
    required this.onTap,
    this.icon = Icons.checkroom_rounded,
  });
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MotionEntrance(
      child: CozyGlassCard(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                const CozyCornerScene(size: 112),
                Positioned(
                  top: 4,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 16, color: scheme.primary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 10),
            Text(body, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            MotionPress(
              child: FilledButton(onPressed: onTap, child: Text(action)),
            ),
          ],
        ),
      ),
    );
  }
}

class LookComposition extends StatelessWidget {
  final List<Garment> garments;
  final Color background;
  const LookComposition(this.garments, {super.key, required this.background});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Container(
      color: background,
      child: Stack(
        children: [
          for (var i = 0; i < garments.length && i < 5; i++)
            Positioned(
              left: constraints.maxWidth * ([.04, .43, .47, .02, .57][i]),
              top: constraints.maxHeight * ([.04, .22, .61, .55, .01][i]),
              width: constraints.maxWidth * (i < 2 ? .55 : .4),
              height: constraints.maxHeight * (i < 2 ? .66 : .38),
              child: Transform.rotate(
                angle: [-.11, .08, -.10, .12, .18][i],
                child: GarmentArt(garments[i]),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Counting-up animated numeric stat for Profile and Dashboard.
class CozyAnimatedStat extends StatelessWidget {
  final int value;
  final String label;
  const CozyAnimatedStat({super.key, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final reduced = motionDisabled(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: reduced ? Duration.zero : MotionTokens.delight,
      curve: MotionTokens.easeOutCubic,
      builder: (context, v, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${v.round()}',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
