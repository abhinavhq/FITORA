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
  ThemeData get data {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: accent,
          brightness: dark ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: accent,
          surface: surface,
          onSurface: ink,
          onPrimary: accentForeground(accent),
        );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Manrope',
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      textTheme: TextTheme(
        displayLarge: TextStyle(
          fontFamily: 'Playfair',
          fontFamilyFallback: const ['serif'],
          fontSize: 58,
          height: 1.05,
          letterSpacing: -2.5,
          color: ink,
        ),
        headlineLarge: TextStyle(
          fontFamily: 'Playfair',
          fontFamilyFallback: const ['serif'],
          fontSize: 36,
          height: 1.12,
          letterSpacing: -1,
          color: ink,
        ),
        headlineMedium: TextStyle(
          fontFamily: 'Playfair',
          fontFamilyFallback: const ['serif'],
          fontSize: 28,
          color: ink,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
        bodyLarge: TextStyle(fontSize: 16, height: 1.5, color: ink),
        bodyMedium: TextStyle(fontSize: 14, height: 1.5, color: ink),
        bodySmall: TextStyle(fontSize: 12, color: muted),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.all(18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: muted.withValues(alpha: .25)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: muted.withValues(alpha: .25)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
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
    'Fashion Without Limits.',
    Color(0xFFFAF7F2),
    Color(0xFFFFFFFF),
    Color(0xFF141419),
    Color(0xFF67615A),
    Color(0xFF242126),
    Color(0xFFECE5DA),
    Color(0xFFD9C3A5),
  ),
  AtelierTheme(
    'Midnight Atelier',
    'Your after-hours creative space.',
    Color(0xFF101018),
    Color(0xFF191925),
    Color(0xFFF8F5FF),
    Color(0xFFABA7BD),
    Color(0xFFA89AFF),
    Color(0xFF393150),
    Color(0xFFECA5C8),
    dark: true,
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
