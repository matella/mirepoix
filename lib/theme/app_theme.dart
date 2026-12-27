import 'package:flutter/material.dart';

/// App version injected by CI from pubspec.yaml via --dart-define.
class AppVersion {
  static const String version = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.0.0',
  );
  static const String build = String.fromEnvironment(
    'APP_BUILD',
    defaultValue: '1',
  );
  static String get label =>
      build.isEmpty ? 'v$version' : 'v$version ($build)';
}

/// Exact Google Stitch "Heirloom Kitchen" palette tokens (Light & Dark).
class HeirloomColors extends ThemeExtension<HeirloomColors> {
  const HeirloomColors({
    required this.canvas,
    required this.surface,
    required this.surfaceLow,
    required this.border,
    required this.ink,
    required this.inkMuted,
    required this.terracotta,
    required this.terracottaDeep,
    required this.terracottaSoft,
    required this.sage,
    required this.sageSoft,
    required this.onAccent,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceLow;
  final Color border;
  final Color ink;
  final Color inkMuted;
  final Color terracotta;
  final Color terracottaDeep;
  final Color terracottaSoft;
  final Color sage;
  final Color sageSoft;
  final Color onAccent;

  static const HeirloomColors light = HeirloomColors(
    canvas: Color(0xFFFAF6F0),
    surface: Color(0xFFFFFFFF),
    surfaceLow: Color(0xFFF3ECE2),
    border: Color(0xFFE8DFD3),
    ink: Color(0xFF1E1B18),
    inkMuted: Color(0xFF6B655E),
    terracotta: Color(0xFFB84A2E),
    terracottaDeep: Color(0xFF973319),
    terracottaSoft: Color(0xFFFCE9E3),
    sage: Color(0xFF3D6B52),
    sageSoft: Color(0xFFE6F2EC),
    onAccent: Color(0xFFFFFFFF),
  );

  static const HeirloomColors dark = HeirloomColors(
    canvas: Color(0xFF171412),
    surface: Color(0xFF211D1A),
    surfaceLow: Color(0xFF2B2521),
    border: Color(0xFF362F2A),
    ink: Color(0xFFF6F1EA),
    inkMuted: Color(0xFFA89E94),
    terracotta: Color(0xFFDF7356),
    terracottaDeep: Color(0xFFC85B3E),
    terracottaSoft: Color(0xFF3A231C),
    sage: Color(0xFF7BB193),
    sageSoft: Color(0xFF1E3026),
    onAccent: Color(0xFF171412),
  );

  static HeirloomColors of(BuildContext context) {
    return Theme.of(context).extension<HeirloomColors>() ?? light;
  }

  @override
  HeirloomColors copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceLow,
    Color? border,
    Color? ink,
    Color? inkMuted,
    Color? terracotta,
    Color? terracottaDeep,
    Color? terracottaSoft,
    Color? sage,
    Color? sageSoft,
    Color? onAccent,
  }) {
    return HeirloomColors(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceLow: surfaceLow ?? this.surfaceLow,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      terracotta: terracotta ?? this.terracotta,
      terracottaDeep: terracottaDeep ?? this.terracottaDeep,
      terracottaSoft: terracottaSoft ?? this.terracottaSoft,
      sage: sage ?? this.sage,
      sageSoft: sageSoft ?? this.sageSoft,
      onAccent: onAccent ?? this.onAccent,
    );
  }

  @override
  HeirloomColors lerp(ThemeExtension<HeirloomColors>? other, double t) {
    if (other is! HeirloomColors) return this;
    return HeirloomColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceLow: Color.lerp(surfaceLow, other.surfaceLow, t)!,
      border: Color.lerp(border, other.border, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      terracotta: Color.lerp(terracotta, other.terracotta, t)!,
      terracottaDeep: Color.lerp(terracottaDeep, other.terracottaDeep, t)!,
      terracottaSoft: Color.lerp(terracottaSoft, other.terracottaSoft, t)!,
      sage: Color.lerp(sage, other.sage, t)!,
      sageSoft: Color.lerp(sageSoft, other.sageSoft, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
    );
  }
}

class MirepoixTheme {
  static const String serifFont = 'Georgia';
  static const List<String> serifFallback = <String>[
    'Playfair Display',
    'Times New Roman',
    'serif',
  ];

  static TextStyle display(
    BuildContext context, {
    double size = 26,
    FontWeight weight = FontWeight.w600,
    Color? color,
    double height = 1.2,
  }) {
    final c = HeirloomColors.of(context);
    return TextStyle(
      fontFamily: serifFont,
      fontFamilyFallback: serifFallback,
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: -0.3,
      color: color ?? c.ink,
    );
  }

  static ThemeData build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final palette = isDark ? HeirloomColors.dark : HeirloomColors.light;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: palette.terracotta,
      onPrimary: palette.onAccent,
      secondary: palette.sage,
      onSecondary: palette.onAccent,
      error: const Color(0xFFBA1A1A),
      onError: Colors.white,
      surface: palette.surface,
      onSurface: palette.ink,
      outline: palette.border,
      outlineVariant: palette.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.canvas,
      dividerColor: palette.border,
      extensions: <ThemeExtension<dynamic>>[palette],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.canvas,
        foregroundColor: palette.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: serifFont,
          fontFamilyFallback: serifFallback,
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: palette.ink,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: palette.border, width: 1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.terracotta,
          foregroundColor: palette.onAccent,
          elevation: 0,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.ink,
          elevation: 0,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          side: BorderSide(color: palette.border, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: palette.terracotta, width: 1.5),
        ),
      ),
    );
  }
}
