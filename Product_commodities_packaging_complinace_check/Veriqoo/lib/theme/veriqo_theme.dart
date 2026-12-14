import 'package:flutter/material.dart';
import 'app_tokens.dart';

export 'app_tokens.dart';

/// Semantic colour tokens for VERIQO's "Verdigris & Brass on Paper" system.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.canvas,
    required this.surface,
    required this.sunken,
    required this.raised,
    required this.hairline,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.brand,
    required this.brandContainer,
    required this.onBrand,
    required this.onBrandContainer,
    required this.brassFill,
    required this.brassText,
    required this.onBrassFill,
    required this.compliant,
    required this.compliantContainer,
    required this.onCompliantContainer,
    required this.violation,
    required this.violationContainer,
    required this.onViolationContainer,
    required this.onViolationSolid,
    required this.needsReview,
    required this.needsReviewContainer,
    required this.onNeedsReviewContainer,
    required this.info,
    required this.infoContainer,
    required this.onInfoContainer,
  });

  final Color canvas;
  final Color surface;
  final Color sunken;
  final Color raised;
  final Color hairline;
  final Color ink;
  final Color ink2;
  final Color ink3;

  final Color brand;
  final Color brandContainer;
  final Color onBrand;
  final Color onBrandContainer;

  final Color brassFill;
  final Color brassText;
  final Color onBrassFill;

  final Color compliant;
  final Color compliantContainer;
  final Color onCompliantContainer;

  final Color violation;
  final Color violationContainer;
  final Color onViolationContainer;
  final Color onViolationSolid;

  final Color needsReview;
  final Color needsReviewContainer;
  final Color onNeedsReviewContainer;

  final Color info;
  final Color infoContainer;
  final Color onInfoContainer;

  // Backwards-compatible aliases for incremental screen migration
  Color get surfaceSubtle => sunken;
  Color get border => hairline;
  Color get borderStrong => hairline;
  Color get inkSecondary => ink2;
  Color get muted => ink3;
  Color get primaryFill => brand;
  Color get primaryOnFill => onBrand;
  Color get success => compliant;
  Color get successBg => compliantContainer;
  Color get warning => needsReview;
  Color get warningBg => needsReviewContainer;
  Color get danger => violation;
  Color get dangerBg => violationContainer;
  Color get infoBg => infoContainer;

  static const light = AppColors(
    canvas: Color(0xFFF4F1EA),
    surface: Color(0xFFFBFAF6),
    sunken: Color(0xFFEAE6DA),
    raised: Color(0xFFFBFAF6),
    hairline: Color(0xFFDDD8CA),
    ink: Color(0xFF11201F),
    ink2: Color(0xFF46544F),
    ink3: Color(0xFF5E6B66),
    brand: Color(0xFF0E4A47),
    brandContainer: Color(0xFFD5E6E1),
    onBrand: Color(0xFFF4F1EA),
    onBrandContainer: Color(0xFF0E4A47),
    brassFill: Color(0xFFD9A441),
    brassText: Color(0xFF85570F),
    onBrassFill: Color(0xFF11201F),
    compliant: Color(0xFF117A68),
    compliantContainer: Color(0xFFD4EBE5),
    onCompliantContainer: Color(0xFF0B5F55),
    violation: Color(0xFF9C2410),
    violationContainer: Color(0xFFF6DAD2),
    onViolationContainer: Color(0xFF8F1F0A),
    onViolationSolid: Color(0xFFFBFAF6),
    needsReview: Color(0xFF8A5700),
    needsReviewContainer: Color(0xFFF5E4BF),
    onNeedsReviewContainer: Color(0xFF6E4400),
    info: Color(0xFF2D5A87),
    infoContainer: Color(0xFFD9E5F2),
    onInfoContainer: Color(0xFF1F4A73),
  );

  static const dark = AppColors(
    canvas: Color(0xFF0A1312),
    surface: Color(0xFF111D1C),
    sunken: Color(0xFF0E1817),
    raised: Color(0xFF182827),
    hairline: Color(0xFF243735),
    ink: Color(0xFFE9F0ED),
    ink2: Color(0xFFA9B9B4),
    ink3: Color(0xFF7F918C),
    brand: Color(0xFF6CCFBE),
    brandContainer: Color(0xFF113430),
    onBrand: Color(0xFF0A1312),
    onBrandContainer: Color(0xFFA6EFE2),
    brassFill: Color(0xFFE2B25C),
    brassText: Color(0xFFE2B25C),
    onBrassFill: Color(0xFF0A1312),
    compliant: Color(0xFF4DC594),
    compliantContainer: Color(0xFF10332A),
    onCompliantContainer: Color(0xFF8CE3BE),
    violation: Color(0xFFF2806A),
    violationContainer: Color(0xFF3D1812),
    onViolationContainer: Color(0xFFF9B4A6),
    onViolationSolid: Color(0xFF0A1312),
    needsReview: Color(0xFFE7B04A),
    needsReviewContainer: Color(0xFF38280B),
    onNeedsReviewContainer: Color(0xFFF5D085),
    info: Color(0xFF7FAEE0),
    infoContainer: Color(0xFF132A42),
    onInfoContainer: Color(0xFFB3D2F2),
  );

  @override
  AppColors copyWith({
    Color? canvas,
    Color? surface,
    Color? sunken,
    Color? raised,
    Color? hairline,
    Color? ink,
    Color? ink2,
    Color? ink3,
    Color? brand,
    Color? brandContainer,
    Color? onBrand,
    Color? onBrandContainer,
    Color? brassFill,
    Color? brassText,
    Color? onBrassFill,
    Color? compliant,
    Color? compliantContainer,
    Color? onCompliantContainer,
    Color? violation,
    Color? violationContainer,
    Color? onViolationContainer,
    Color? onViolationSolid,
    Color? needsReview,
    Color? needsReviewContainer,
    Color? onNeedsReviewContainer,
    Color? info,
    Color? infoContainer,
    Color? onInfoContainer,
  }) {
    return AppColors(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      sunken: sunken ?? this.sunken,
      raised: raised ?? this.raised,
      hairline: hairline ?? this.hairline,
      ink: ink ?? this.ink,
      ink2: ink2 ?? this.ink2,
      ink3: ink3 ?? this.ink3,
      brand: brand ?? this.brand,
      brandContainer: brandContainer ?? this.brandContainer,
      onBrand: onBrand ?? this.onBrand,
      onBrandContainer: onBrandContainer ?? this.onBrandContainer,
      brassFill: brassFill ?? this.brassFill,
      brassText: brassText ?? this.brassText,
      onBrassFill: onBrassFill ?? this.onBrassFill,
      compliant: compliant ?? this.compliant,
      compliantContainer: compliantContainer ?? this.compliantContainer,
      onCompliantContainer: onCompliantContainer ?? this.onCompliantContainer,
      violation: violation ?? this.violation,
      violationContainer: violationContainer ?? this.violationContainer,
      onViolationContainer: onViolationContainer ?? this.onViolationContainer,
      onViolationSolid: onViolationSolid ?? this.onViolationSolid,
      needsReview: needsReview ?? this.needsReview,
      needsReviewContainer: needsReviewContainer ?? this.needsReviewContainer,
      onNeedsReviewContainer: onNeedsReviewContainer ?? this.onNeedsReviewContainer,
      info: info ?? this.info,
      infoContainer: infoContainer ?? this.infoContainer,
      onInfoContainer: onInfoContainer ?? this.onInfoContainer,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      sunken: Color.lerp(sunken, other.sunken, t)!,
      raised: Color.lerp(raised, other.raised, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      ink2: Color.lerp(ink2, other.ink2, t)!,
      ink3: Color.lerp(ink3, other.ink3, t)!,
      brand: Color.lerp(brand, other.brand, t)!,
      brandContainer: Color.lerp(brandContainer, other.brandContainer, t)!,
      onBrand: Color.lerp(onBrand, other.onBrand, t)!,
      onBrandContainer: Color.lerp(onBrandContainer, other.onBrandContainer, t)!,
      brassFill: Color.lerp(brassFill, other.brassFill, t)!,
      brassText: Color.lerp(brassText, other.brassText, t)!,
      onBrassFill: Color.lerp(onBrassFill, other.onBrassFill, t)!,
      compliant: Color.lerp(compliant, other.compliant, t)!,
      compliantContainer: Color.lerp(compliantContainer, other.compliantContainer, t)!,
      onCompliantContainer: Color.lerp(onCompliantContainer, other.onCompliantContainer, t)!,
      violation: Color.lerp(violation, other.violation, t)!,
      violationContainer: Color.lerp(violationContainer, other.violationContainer, t)!,
      onViolationContainer: Color.lerp(onViolationContainer, other.onViolationContainer, t)!,
      onViolationSolid: Color.lerp(onViolationSolid, other.onViolationSolid, t)!,
      needsReview: Color.lerp(needsReview, other.needsReview, t)!,
      needsReviewContainer: Color.lerp(needsReviewContainer, other.needsReviewContainer, t)!,
      onNeedsReviewContainer: Color.lerp(onNeedsReviewContainer, other.onNeedsReviewContainer, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoContainer: Color.lerp(infoContainer, other.infoContainer, t)!,
      onInfoContainer: Color.lerp(onInfoContainer, other.onInfoContainer, t)!,
    );
  }
}

typedef VeriqoColors = AppColors;

extension AppThemeContext on BuildContext {
  AppColors get appColors => Theme.of(this).extension<AppColors>() ?? AppColors.light;
  AppColors get vColors => appColors;
}

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(Brightness.light, AppColors.light);
  static ThemeData dark() => _build(Brightness.dark, AppColors.dark);

  static ThemeData _build(Brightness brightness, AppColors c) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: c.brand,
      onPrimary: c.onBrand,
      primaryContainer: c.brandContainer,
      onPrimaryContainer: c.onBrandContainer,
      secondary: c.brassFill,
      onSecondary: c.onBrassFill,
      secondaryContainer: c.sunken,
      onSecondaryContainer: c.ink,
      tertiary: c.info,
      onTertiary: c.onBrand,
      tertiaryContainer: c.infoContainer,
      onTertiaryContainer: c.onInfoContainer,
      error: c.violation,
      onError: c.onViolationSolid,
      errorContainer: c.violationContainer,
      onErrorContainer: c.onViolationContainer,
      surface: c.surface,
      onSurface: c.ink,
      surfaceContainerLowest: isDark ? c.canvas : c.surface,
      surfaceContainerLow: c.canvas,
      surfaceContainer: c.sunken,
      surfaceContainerHigh: c.raised,
      surfaceContainerHighest: c.raised,
      outline: c.hairline,
      outlineVariant: c.hairline,
      onSurfaceVariant: c.ink2,
    );

    final textTheme = AppTypography.textTheme(ink: c.ink, ink2: c.ink2, ink3: c.ink3);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: c.canvas,
      textTheme: textTheme,
      extensions: [c],
      dividerTheme: DividerThemeData(color: c.hairline, thickness: 1, space: 1),
      iconTheme: IconThemeData(color: c.ink, size: 22),
      appBarTheme: AppBarTheme(
        backgroundColor: c.canvas,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.ui(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: c.ink,
          letterSpacing: -0.25,
        ),
        shape: Border(bottom: BorderSide(color: c.hairline)),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: c.hairline),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.brand,
          foregroundColor: c.onBrand,
          disabledBackgroundColor: c.sunken,
          disabledForegroundColor: c.ink3,
          minimumSize: const Size(48, 48),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
          textStyle: AppTypography.ui(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.brand,
          foregroundColor: c.onBrand,
          disabledBackgroundColor: c.sunken,
          disabledForegroundColor: c.ink3,
          minimumSize: const Size(48, 48),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
          textStyle: AppTypography.ui(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: c.surface,
          foregroundColor: c.ink,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: c.hairline),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
          textStyle: AppTypography.ui(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.brand,
          minimumSize: const Size(48, 48),
          textStyle: AppTypography.ui(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        hintStyle: AppTypography.ui(fontSize: 14, color: c.ink3),
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: BorderSide(color: c.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: BorderSide(color: c.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: BorderSide(color: c.brand, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? c.raised : c.ink,
        contentTextStyle: AppTypography.ui(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: isDark ? c.ink : c.surface,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.input)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: c.hairline),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.sunken,
        selectedColor: c.brandContainer,
        side: BorderSide(color: c.hairline),
        shape: const StadiumBorder(),
        labelStyle: AppTypography.ui(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.ink),
      ),
    );
  }
}

class VeriqoTheme {
  VeriqoTheme._();

  static TextStyle get tabularNumber => AppTypography.ui(tabular: true);
  static ThemeData light() => AppTheme.light();
  static ThemeData dark() => AppTheme.dark();
}

/// Official VERIQO instrument mark: Deep Verdigris diamond framed in Brass.
class VeriqoBrandMark extends StatelessWidget {
  const VeriqoBrandMark({super.key, this.subtitle, this.compact = false});

  final String? subtitle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final boxSize = compact ? 14.0 : 18.0;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.rotate(
          angle: 0.78539816339, // 45 degrees
          child: Container(
            width: boxSize,
            height: boxSize,
            decoration: BoxDecoration(
              color: c.brand,
              borderRadius: BorderRadius.circular(compact ? 3 : 4),
              border: Border.all(color: c.brassFill, width: 1.5),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'VERIQO',
                style: AppTypography.display(
                  fontSize: compact ? 17 : 20,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                  letterSpacing: 0.2,
                  height: 1.1,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: AppTypography.ui(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: c.ink3,
                    height: 1.2,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Hairline-bordered tonal surface panel with zero heavy shadow.
class VeriqoPanel extends StatelessWidget {
  const VeriqoPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.backgroundColor,
    this.borderColor,
    this.radius = AppRadius.card,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? c.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? c.hairline),
      ),
      child: child,
    );
  }
}
