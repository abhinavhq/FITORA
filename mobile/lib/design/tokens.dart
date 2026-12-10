import 'package:flutter/material.dart';

double contrastRatio(Color first, Color second) {
  final a = first.computeLuminance(), b = second.computeLuminance();
  return ((a > b ? a : b) + .05) / ((a > b ? b : a) + .05);
}

/// Keep normal-sized labels readable for preset and user-selected accents.
Color accentForeground(Color background) {
  const ink = Color(0xFF201C2C);
  if (contrastRatio(background, ink) >= 4.5) return ink;
  return contrastRatio(background, Colors.white) >= 4.5
      ? Colors.white
      : Colors.black;
}

class CozyRadius {
  static const double sm = 14;
  static const double md = 18;
  static const double lg = 22;
  static const double xl = 28;
  static const double pill = 999;
}

class CozySpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
}

class CozyPaletteColors {
  static const warmCream = Color(0xFFFAF3E8);
  static const warmLinen = Color(0xFFFFFDF9);
  static const terracotta = Color(0xFF96442D);
  static const terracottaSoft = Color(0xFFF3DDD5);
  static const sage = Color(0xFF557354);
  static const sageSoft = Color(0xFFE1EAD9);
  static const dustyRose = Color(0xFF9E5A64);
  static const dustyRoseSoft = Color(0xFFF5E2E5);
  static const amber = Color(0xFFD4944A);
  static const amberSoft = Color(0xFFFBEAD2);
  static const espresso = Color(0xFF2B1E18);
  static const cozyNightCanvas = Color(0xFF181210);
  static const cozyNightSurface = Color(0xFF251C18);
}

class CozyTypography {
  static const List<String> friendlySansFallback = [
    'Nunito',
    'Quicksand',
    'Plus Jakarta Sans',
    'sans-serif',
  ];

  static TextStyle? scriptAccent(BuildContext context, {Color? color}) =>
      Theme.of(context).textTheme.headlineMedium?.copyWith(
        fontFamily: 'Playfair',
        fontStyle: FontStyle.italic,
        letterSpacing: -0.3,
        color: color,
      );
}

class AtelierTheme {
  final String name, mood;
  final Color canvas, surface, ink, muted, accent, soft, secondary;
  final bool dark;
  const AtelierTheme(
    this.name,
    this.mood,
    this.canvas,
    this.surface,
    this.ink,
    this.muted,
    this.accent,
    this.soft,
    this.secondary, {
    this.dark = false,
  });

  List<BoxShadow> get cozyShadow => [
    BoxShadow(
      color: (dark ? Colors.black : ink).withValues(alpha: dark ? .32 : .06),
      blurRadius: 24,
      spreadRadius: -4,
      offset: const Offset(0, 10),
    ),
    BoxShadow(
      color: accent.withValues(alpha: dark ? .10 : .04),
      blurRadius: 12,
      offset: const Offset(0, 2),
    ),
  ];

  List<BoxShadow> get cozyGlow => [
    BoxShadow(
      color: (dark ? secondary : accent).withValues(alpha: dark ? .22 : .18),
      blurRadius: 26,
      spreadRadius: 1,
      offset: const Offset(0, 6),
    ),
  ];

  ThemeData get data {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: accent,
          brightness: dark ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: accent,
          surface: surface,
          onSurface: ink,
          onSurfaceVariant: muted,
          primaryContainer: soft,
          onPrimaryContainer: accentForeground(soft),
          secondary: secondary,
          onPrimary: accentForeground(accent),
        );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Manrope',
      fontFamilyFallback: CozyTypography.friendlySansFallback,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      textTheme: TextTheme(
        displayLarge: TextStyle(
          fontFamily: 'Playfair',
          fontFamilyFallback: const ['serif'],
          fontSize: 54,
          height: 1.06,
          letterSpacing: -2.0,
          color: ink,
        ),
        headlineLarge: TextStyle(
          fontFamily: 'Playfair',
          fontFamilyFallback: const ['serif'],
          fontSize: 34,
          height: 1.14,
          letterSpacing: -0.8,
          color: ink,
        ),
        headlineMedium: TextStyle(
          fontFamily: 'Playfair',
          fontFamilyFallback: const ['serif'],
          fontSize: 26,
          height: 1.2,
          color: ink,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
        bodyLarge: TextStyle(fontSize: 16, height: 1.55, color: ink),
        bodyMedium: TextStyle(fontSize: 14, height: 1.55, color: ink),
        bodySmall: TextStyle(fontSize: 12, height: 1.4, color: muted),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CozyRadius.lg),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CozyRadius.md),
          borderSide: BorderSide(color: muted.withValues(alpha: .22)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CozyRadius.md),
          borderSide: BorderSide(color: muted.withValues(alpha: .22)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CozyRadius.md),
          borderSide: BorderSide(color: accent, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(CozyRadius.md),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(CozyRadius.md),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        side: BorderSide(color: muted.withValues(alpha: .16)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CozyRadius.pill),
        ),
        selectedColor: soft,
        backgroundColor: surface,
      ),
      dividerColor: muted.withValues(alpha: .15),
    );
  }
}

const palettes = [
  AtelierTheme(
    'Editorial Dream',
    'Golden hour at home · warm cream & terracotta.',
    Color(0xFFFAF3E8),
    Color(0xFFFFFDF9),
    Color(0xFF2B1E18),
    Color(0xFF6C584E),
    Color(0xFF96442D),
    Color(0xFFEFE3D3),
    Color(0xFFD4944A),
  ),
  AtelierTheme(
    'Midnight Atelier',
    'Cozy night · deep espresso & amber candlelight.',
    Color(0xFF181210),
    Color(0xFF251C18),
    Color(0xFFF7EFE6),
    Color(0xFFC1AFA3),
    Color(0xFFE2A55B),
    Color(0xFF3D2E25),
    Color(0xFFC98A92),
    dark: true,
  ),
  AtelierTheme(
    'Golden Hour',
    'Soft blankets, warm tea & afternoon sun.',
    Color(0xFFFBF2E4),
    Color(0xFFFFFDF8),
    Color(0xFF2E211B),
    Color(0xFF69564C),
    Color(0xFF9C4930),
    Color(0xFFF3E2CA),
    Color(0xFFD4944A),
  ),
  AtelierTheme(
    'Cozy Night',
    'Warm umber, dim lamps & quiet evenings.',
    Color(0xFF17110F),
    Color(0xFF261D19),
    Color(0xFFF8F0E7),
    Color(0xFFC5B3A6),
    Color(0xFFE5A95E),
    Color(0xFF3E2D24),
    Color(0xFFD5969E),
    dark: true,
  ),
  AtelierTheme(
    'Sage & Linen',
    'Muted sage leaves & unbleached linen.',
    Color(0xFFF5F3EC),
    Color(0xFFFFFEFA),
    Color(0xFF242B24),
    Color(0xFF5D675C),
    Color(0xFF4F6F4E),
    Color(0xFFE1EAD9),
    Color(0xFFC98A92),
  ),
  AtelierTheme(
    'Tokyo Neon',
    'An electric point of view.',
    Color(0xFF15131F),
    Color(0xFF242133),
    Color(0xFFF9F4FF),
    Color(0xFFC1B7CF),
    Color(0xFFF2A1D1),
    Color(0xFF51334D),
    Color(0xFF91DDE8),
    dark: true,
  ),
  AtelierTheme(
    'Seoul Minimal',
    'A quiet kind of confidence.',
    Color(0xFFF4F5F2),
    Color(0xFFFFFFFF),
    Color(0xFF26312C),
    Color(0xFF66716A),
    Color(0xFF426854),
    Color(0xFFDDE8DF),
    Color(0xFFC1CBBB),
  ),
  AtelierTheme(
    'Cherry Blossom',
    'Find your softer side.',
    Color(0xFFFFF5F7),
    Color(0xFFFFFFFF),
    Color(0xFF3C2431),
    Color(0xFF7F6673),
    Color(0xFF9D3C65),
    Color(0xFFF8DCE7),
    Color(0xFFF1ADC9),
  ),
  AtelierTheme(
    'Ocean Breeze',
    'Room to breathe.',
    Color(0xFFF1FAFC),
    Color(0xFFFFFFFF),
    Color(0xFF163640),
    Color(0xFF55727A),
    Color(0xFF216E84),
    Color(0xFFD3EDF2),
    Color(0xFFA1D8CF),
  ),
  AtelierTheme(
    'Vintage Film',
    'Old soul. New stories.',
    Color(0xFFFAF1E3),
    Color(0xFFFFFAF1),
    Color(0xFF3C3028),
    Color(0xFF786754),
    Color(0xFF8A4B32),
    Color(0xFFEED6BA),
    Color(0xFFC7BB8C),
  ),
  AtelierTheme(
    'Dark Academia',
    'A well-read wardrobe.',
    Color(0xFF1C201D),
    Color(0xFF282E28),
    Color(0xFFF5ECDC),
    Color(0xFFBEB3A0),
    Color(0xFFD8BF91),
    Color(0xFF4B4937),
    Color(0xFF9AA78B),
    dark: true,
  ),
  AtelierTheme(
    'Matcha Garden',
    'Grounded in your own rhythm.',
    Color(0xFFF4F7EA),
    Color(0xFFFFFFFF),
    Color(0xFF293622),
    Color(0xFF62745B),
    Color(0xFF496A36),
    Color(0xFFDDE8C8),
    Color(0xFFC4CCA1),
  ),
  AtelierTheme(
    'Sunset Boulevard',
    'Golden-hour energy.',
    Color(0xFFFFF4EC),
    Color(0xFFFFFFFF),
    Color(0xFF492B2B),
    Color(0xFF865F59),
    Color(0xFFA94536),
    Color(0xFFFFDDC8),
    Color(0xFFF1B999),
  ),
  AtelierTheme(
    'Cyber Fashion',
    'Explore another dimension.',
    Color(0xFF101E24),
    Color(0xFF192B33),
    Color(0xFFEAFBFF),
    Color(0xFFA2C3CC),
    Color(0xFF91DDE8),
    Color(0xFF274853),
    Color(0xFFAAA5E8),
    dark: true,
  ),
  AtelierTheme(
    'Quiet Luxury',
    'Considered, never complicated.',
    Color(0xFFF6F3ED),
    Color(0xFFFFFEFB),
    Color(0xFF342E27),
    Color(0xFF756D62),
    Color(0xFF6E5A40),
    Color(0xFFE7DDCB),
    Color(0xFFC5BDA8),
  ),
  AtelierTheme(
    'Soft Gothic',
    'Romance in the shadows.',
    Color(0xFF201820),
    Color(0xFF302331),
    Color(0xFFFFF1FC),
    Color(0xFFC4A9BC),
    Color(0xFFE3A2C1),
    Color(0xFF56334D),
    Color(0xFFADA0D3),
    dark: true,
  ),
  AtelierTheme(
    'Blue Hour',
    'Between day and possibility.',
    Color(0xFFF0F2FD),
    Color(0xFFFFFFFF),
    Color(0xFF252E50),
    Color(0xFF657196),
    Color(0xFF465CA0),
    Color(0xFFDCE2F8),
    Color(0xFFB8C9EC),
  ),
  AtelierTheme(
    'Parisian Luxury',
    'Tailored to your own story.',
    Color(0xFFFAF7F2),
    Color(0xFFFFFFFF),
    Color(0xFF221D1A),
    Color(0xFF625F5B),
    Color(0xFF43352B),
    Color(0xFFE9DFD0),
    Color(0xFFD9C3A5),
  ),
  AtelierTheme(
    'Scandinavian Studio',
    'Simple forms. Open possibilities.',
    Color(0xFFF4F5F0),
    Color(0xFFFFFFFF),
    Color(0xFF24302C),
    Color(0xFF625F5B),
    Color(0xFF3E6155),
    Color(0xFFDDE6DF),
    Color(0xFFD9C3A5),
  ),
  AtelierTheme(
    'Desert Luxe',
    'Warm light, considered texture.',
    Color(0xFFFBF3E8),
    Color(0xFFFFFFFF),
    Color(0xFF3B2B24),
    Color(0xFF625F5B),
    Color(0xFF7A4A34),
    Color(0xFFEDDBC5),
    Color(0xFFD9C3A5),
  ),
  AtelierTheme(
    'Urban Concrete',
    'Find your rhythm in the city.',
    Color(0xFFF1F1F0),
    Color(0xFFFFFFFF),
    Color(0xFF23272A),
    Color(0xFF625F5B),
    Color(0xFF46545C),
    Color(0xFFDDDFDF),
    Color(0xFFD9C3A5),
  ),
  AtelierTheme(
    'Retro Pop',
    'A playful point of view.',
    Color(0xFFFFF7ED),
    Color(0xFFFFFFFF),
    Color(0xFF342437),
    Color(0xFF625F5B),
    Color(0xFF923858),
    Color(0xFFF1D7DE),
    Color(0xFFD9C3A5),
  ),
  AtelierTheme(
    'Monochrome',
    'Form, light and possibility.',
    Color(0xFFFAFAFA),
    Color(0xFFFFFFFF),
    Color(0xFF151515),
    Color(0xFF625F5B),
    Color(0xFF202020),
    Color(0xFFE4E4E4),
    Color(0xFFD9C3A5),
  ),
  AtelierTheme(
    'Tokyo After Dark',
    'City lights. Your point of view.',
    Color(0xFF15131F),
    Color(0xFF242133),
    Color(0xFFF9F4FF),
    Color(0xFFC1B7CF),
    Color(0xFFF2A1D1),
    Color(0xFF51334D),
    Color(0xFF91DDE8),
    dark: true,
  ),
  AtelierTheme(
    'Seoul Studio',
    'Clean layers, personal expression.',
    Color(0xFFF4F5F2),
    Color(0xFFFFFFFF),
    Color(0xFF26312C),
    Color(0xFF66716A),
    Color(0xFF426854),
    Color(0xFFDDE8DF),
    Color(0xFFC1CBBB),
  ),
  AtelierTheme(
    'Light Academia',
    'A lighter chapter.',
    Color(0xFFFBF6EA),
    Color(0xFFFFFFFF),
    Color(0xFF342C27),
    Color(0xFF706553),
    Color(0xFF786247),
    Color(0xFFEBE1CD),
    Color(0xFFCBBBA0),
  ),
  AtelierTheme(
    'Cyberpunk',
    'An imagined future, your way.',
    Color(0xFF101E24),
    Color(0xFF192B33),
    Color(0xFFEAFBFF),
    Color(0xFFA2C3CC),
    Color(0xFF91DDE8),
    Color(0xFF274853),
    Color(0xFFAAA5E8),
    dark: true,
  ),
  AtelierTheme(
    'Chrome Future',
    'Precision with a softer edge.',
    Color(0xFFF3F4F6),
    Color(0xFFFFFFFF),
    Color(0xFF20242D),
    Color(0xFF626976),
    Color(0xFF475570),
    Color(0xFFDFE3EB),
    Color(0xFFC5C8D0),
  ),
  AtelierTheme(
    'Gothic Romance',
    'Texture, shadow and expression.',
    Color(0xFF201820),
    Color(0xFF302331),
    Color(0xFFFFF1FC),
    Color(0xFFC4A9BC),
    Color(0xFFE3A2C1),
    Color(0xFF56334D),
    Color(0xFFADA0D3),
    dark: true,
  ),
  AtelierTheme(
    'Scandinavian Minimal',
    'Room for what matters.',
    Color(0xFFF4F5F0),
    Color(0xFFFFFFFF),
    Color(0xFF24302C),
    Color(0xFF625F5B),
    Color(0xFF3E6155),
    Color(0xFFDDE6DF),
    Color(0xFFD9C3A5),
  ),
  AtelierTheme(
    'Aurora',
    'Color at the edge of night.',
    Color(0xFF142324),
    Color(0xFF203637),
    Color(0xFFEFFCF8),
    Color(0xFFACC9C4),
    Color(0xFFA7E8CF),
    Color(0xFF2E5550),
    Color(0xFFA78BFA),
    dark: true,
  ),
  AtelierTheme(
    'Celestial Night',
    'An open sky of possibilities.',
    Color(0xFF12182C),
    Color(0xFF202942),
    Color(0xFFF4F4FF),
    Color(0xFFB2BED9),
    Color(0xFFACB9FF),
    Color(0xFF36436A),
    Color(0xFFC5C8D0),
    dark: true,
  ),
  AtelierTheme(
    'Royal Heritage',
    'Jewel tones, considered detail.',
    Color(0xFFFBF6F0),
    Color(0xFFFFFFFF),
    Color(0xFF382333),
    Color(0xFF786074),
    Color(0xFF642C42),
    Color(0xFFEADCE5),
    Color(0xFFD9C3A5),
  ),
  AtelierTheme(
    'Velvet Noir',
    'A quiet depth.',
    Color(0xFF161216),
    Color(0xFF292129),
    Color(0xFFFFF4FA),
    Color(0xFFC5B2BF),
    Color(0xFFF1A7C5),
    Color(0xFF503845),
    Color(0xFFD9C3A5),
    dark: true,
  ),
];

AtelierTheme customPalette(Color accent) => AtelierTheme(
  'Personal Atelier',
  'A world in your colors.',
  const Color(0xFFFFF9F5),
  Colors.white,
  const Color(0xFF201C2C),
  const Color(0xFF716B7C),
  HSLColor.fromColor(accent).withLightness(.36).toColor(),
  accent.withValues(alpha: .2),
  accent,
);
