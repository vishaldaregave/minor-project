import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// 4pt grid spacing tokens.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

/// Shape radius tokens.
abstract final class AppRadius {
  static const double card = 16;
  static const double input = 12;
  static const double button = 12;
  static const double pill = 999;
}

/// Motion timing and curve tokens.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration standard = Duration(milliseconds: 220);
  static const Duration emphasis = Duration(milliseconds: 260);
  static const Curve curve = Curves.easeOut;

  static Duration effective(BuildContext context, Duration duration) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
  }
}

/// Centralized typography system:
/// - Display: Fraunces (sparingly for screen titles, key numerals, verdict headline)
/// - UI: Instrument Sans (body >= 14sp, labels >= 12sp)
/// - Data: IBM Plex Mono (extracted values, MRP, E-numbers, batch codes, rule IDs)
/// - Fallback: Noto Sans Devanagari for bilingual Indian labels
abstract final class AppTypography {
  static List<String> get _devanagariFallback {
    final family = GoogleFonts.notoSansDevanagari().fontFamily;
    return family != null ? <String>[family] : const <String>[];
  }

  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static TextStyle display({
    double fontSize = 26,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double height = 1.2,
    double letterSpacing = -0.5,
  }) {
    return GoogleFonts.fraunces(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontFeatures: tabularFigures,
    ).copyWith(fontFamilyFallback: _devanagariFallback);
  }

  static TextStyle ui({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double height = 1.45,
    double? letterSpacing,
    bool tabular = false,
  }) {
    return GoogleFonts.instrumentSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontFeatures: tabular ? tabularFigures : null,
    ).copyWith(fontFamilyFallback: _devanagariFallback);
  }

  static TextStyle mono({
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double height = 1.4,
    double? letterSpacing,
  }) {
    return GoogleFonts.ibmPlexMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontFeatures: tabularFigures,
    ).copyWith(fontFamilyFallback: _devanagariFallback);
  }

  static TextTheme textTheme({
    required Color ink,
    required Color ink2,
    required Color ink3,
  }) {
    return TextTheme(
      displaySmall: display(fontSize: 28, fontWeight: FontWeight.w600, color: ink),
      headlineMedium: display(fontSize: 22, fontWeight: FontWeight.w600, color: ink),
      headlineSmall: ui(fontSize: 18, fontWeight: FontWeight.w700, color: ink, letterSpacing: -0.3),
      titleLarge: ui(fontSize: 18, fontWeight: FontWeight.w700, color: ink, letterSpacing: -0.25),
      titleMedium: ui(fontSize: 15, fontWeight: FontWeight.w600, color: ink, letterSpacing: -0.15),
      titleSmall: ui(fontSize: 13, fontWeight: FontWeight.w600, color: ink2),
      bodyLarge: ui(fontSize: 15, fontWeight: FontWeight.w400, color: ink),
      bodyMedium: ui(fontSize: 14, fontWeight: FontWeight.w400, color: ink2),
      bodySmall: ui(fontSize: 12, fontWeight: FontWeight.w500, color: ink3),
      labelLarge: ui(fontSize: 14, fontWeight: FontWeight.w600, color: ink),
      labelMedium: ui(fontSize: 12, fontWeight: FontWeight.w600, color: ink2),
      labelSmall: ui(fontSize: 12, fontWeight: FontWeight.w500, color: ink3),
    );
  }
}
