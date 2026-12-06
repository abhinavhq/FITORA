import 'package:flutter/material.dart';
import '../core/models.dart';
import 'garment_art.dart';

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

class GarmentCard extends StatelessWidget {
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
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color:
                  background ??
                  Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: GarmentArt(garment),
                  ),
                ),
                if (favorite != null)
                  Positioned(
                    top: 3,
                    right: 3,
                    child: IconButton(
                      tooltip: garment.favorite
                          ? 'Remove favorite'
                          : 'Favorite piece',
                      onPressed: favorite,
                      icon: Icon(
                        garment.favorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 19,
                        color: Theme.of(context).colorScheme.primary,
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
            garment.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 3, 4, 2),
          child: Text(
            '${garment.color} · ${garment.category}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    ),
  );
}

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
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(32),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      children: [
        Icon(icon, size: 44, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 20),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 10),
        Text(body, textAlign: TextAlign.center),
        const SizedBox(height: 20),
        FilledButton(onPressed: onTap, child: Text(action)),
      ],
    ),
  );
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
