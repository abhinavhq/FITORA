import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fitora/design/tokens.dart';

void main() {
  for (final palette in palettes) {
    test('${palette.name} has readable action labels and body text', () {
      final scheme = palette.data.colorScheme;
      expect(
        contrastRatio(scheme.primary, scheme.onPrimary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrastRatio(palette.canvas, palette.ink),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrastRatio(palette.surface, palette.muted),
        greaterThanOrEqualTo(4.5),
      );
    });
  }
  test(
    'Personal accent foreground stays readable across hue and lightness',
    () {
      for (var hue = 0.0; hue < 360; hue += 15) {
        for (var lightness = .05; lightness < 1; lightness += .05) {
          final background = HSLColor.fromAHSL(1, hue, .6, lightness).toColor();
          expect(
            contrastRatio(background, accentForeground(background)),
            greaterThanOrEqualTo(4.5),
          );
        }
      }
    },
  );
}
