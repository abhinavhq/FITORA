# Golden Hour Cozy Update

The application adopts a "golden hour at home" design language: warm cream `#FAF3E8` and linen `#FFFDF9` surfaces, deep espresso `#2B1E18` ink, rich terracotta `#96442D`, muted sage `#557354`, dusty rose `#9E5A64`, and warm amber `#D4944A`. Dark mode features `Cozy Night` (`#181210` / `#251C18` with warm amber candlelight accents).

Motion tokens are standardized in `mobile/lib/design/motion.dart`:
- Durations: `150ms` (fast), `250ms` (medium), `400ms` (slow), `600ms` (delight), `240ms` (theme).
- Curves and physics: `Curves.easeOutBack`, `Curves.easeOutCubic`, and `SpringDescription(mass: 1, stiffness: 80, damping: 12)`.
- Reusable components: `CozySpringPop`, `CozyStaggerReveal`, `CozyTypewriterHeading`, `CozyShake`, `CozyCheckmark`, `CozyParticleBurst`, `CozySkeletonShimmer`, `CozySwipeDismiss`, `CozyParallaxHeader`, `CozyCurtainReveal`, `CozyGlassCard`, `CozyBackdrop`, and `CozyCornerScene`.

# Infinity composition update

Today adds a universal search entry and an obsidian Infinity editorial section. The creative lab prioritizes the actual composition and garment locks, with tune controls in an expandable panel; explanations disclose the rule-based method. Moodboards use varied editorial and garment image sizes with source labels. The hero uses a contained image on wide layouts so full silhouettes remain visible. Thirty-one presets include every requested Infinity theme name while preserving existing selections. Personal accent editing and motion settings remain; other advanced appearance settings are deferred.

## Previous design records

# Living Fashion design update

The signature palette is Porcelain #FAF7F2, Obsidian #141419 and Champagne #D9C3A5. Playfair editorial headlines contrast with Manrope interface text. Photographic stories replace the prior pastel hero; a dark scrim protects white copy. Twenty preset palettes and the personal accent retain live preview/apply/cancel and calculated foreground contrast. All text must grow naturally with accessibility scaling.

Four editorials and eight sample garment photographs are AI-generated and labeled. Actual wardrobe uploads take precedence; illustration fallback is explicit. Avoid implying merchant availability, ownership or exact physical fit. See ASSET_MANIFEST.md.

## Earlier component foundations

# Fashion in Motion

FITORA 3.0 pairs bundled Playfair Display editorial headings with Manrope functional text. The default canvas is warm #FFF9F5, ink #201C2C, lavender #B9A7F8, blush #F5B8D0, peach #FFD0B5, mint #B5E8D5 and primary action #5946C8. Midnight Atelier uses #101018/#191925 with lavender #A89AFF. Theme definitions centralize canvas, surface, text, muted text, primary and decorative colors.

Spacing: 4, 8, 12, 16, 24, 32, 48. Radius: 12 controls, 24 panels, 32 editorial heroes. Minimum touch targets: 48 logical pixels. Section labels are compact uppercase; display headlines are reserved for editorial contexts. Utility forms use ordinary title sizes. Theme changes animate for 240ms unless reduced motion is requested. Text scaling remains enabled.

Original garment illustrations are created with Flutter vector painting and explicitly described as illustrations. They provide offline guest content and image-error fallbacks. Uploaded garments use their actual photographs. No flat art is represented as a 3D asset.

Reusable design surfaces: brand mark/wordmark, editorial section heading, pill action, garment art, clothing card, outfit composition, empty state, theme swatch and dock navigation. An internal gallery exposes real components for review. Every visible action either performs its task or clearly describes an unavailable integration.

Theme Studio includes twenty named palettes and a custom accent palette. Preview applies actual tokens globally; cancel restores the prior selection, apply saves it. System mode selects Editorial Dream or Midnight Atelier by device brightness. Arbitrary accents derive readable foregrounds using calculated luminance.
