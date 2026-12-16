import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Semantic colors that adapt automatically to Light and Dark mode.
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.emerald,
    required this.emeraldSoftBg,
    required this.sky,
    required this.skySoftBg,
    required this.amber,
    required this.amberSoftBg,
    required this.danger,
    required this.dangerSoftBg,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.cycleGoalBg,
    required this.cycleGoalBorder,
    required this.cycleStepBg,
    required this.cycleStepBorder,
    required this.cycleDoneBg,
    required this.cycleDoneBorder,
  });

  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color emerald;
  final Color emeraldSoftBg;
  final Color sky;
  final Color skySoftBg;
  final Color amber;
  final Color amberSoftBg;
  final Color danger;
  final Color dangerSoftBg;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color cycleGoalBg;
  final Color cycleGoalBorder;
  final Color cycleStepBg;
  final Color cycleStepBorder;
  final Color cycleDoneBg;
  final Color cycleDoneBorder;

  static const light = AppPalette(
    background: Color(0xFFF4F7FB),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFEEF3F9),
    border: Color(0xFFE2E8F0),
    emerald: Color(0xFF059669),
    emeraldSoftBg: Color(0xFFD1FAE5),
    sky: Color(0xFF0284C7),
    skySoftBg: Color(0xFFE0F2FE),
    amber: Color(0xFFD97706),
    amberSoftBg: Color(0xFFFEF3C7),
    danger: Color(0xFFDC2626),
    dangerSoftBg: Color(0xFFFEE2E2),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF94A3B8),
    cycleGoalBg: Color(0xFFEFF6FF),
    cycleGoalBorder: Color(0xFFBFDBFE),
    cycleStepBg: Color(0xFFECFDF5),
    cycleStepBorder: Color(0xFFA7F3D0),
    cycleDoneBg: Color(0xFFFFFBEB),
    cycleDoneBorder: Color(0xFFFDE68A),
  );

  static const dark = AppPalette(
    background: Color(0xFF0B1018),
    surface: Color(0xFF131B26),
    surfaceElevated: Color(0xFF1C2636),
    border: Color(0xFF283446),
    emerald: Color(0xFF34D399),
    emeraldSoftBg: Color(0xFF0E3127),
    sky: Color(0xFF38BDF8),
    skySoftBg: Color(0xFF0F2B3F),
    amber: Color(0xFFFBBF24),
    amberSoftBg: Color(0xFF2D220B),
    danger: Color(0xFFF87171),
    dangerSoftBg: Color(0xFF35161A),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFF94A3B8),
    textMuted: Color(0xFF64748B),
    cycleGoalBg: Color(0xFF0F1B30),
    cycleGoalBorder: Color(0xFF23385C),
    cycleStepBg: Color(0xFF0D261D),
    cycleStepBorder: Color(0xFF1A4D3B),
    cycleDoneBg: Color(0xFF291F0C),
    cycleDoneBorder: Color(0xFF564015),
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? emerald,
    Color? emeraldSoftBg,
    Color? sky,
    Color? skySoftBg,
    Color? amber,
    Color? amberSoftBg,
    Color? danger,
    Color? dangerSoftBg,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? cycleGoalBg,
    Color? cycleGoalBorder,
    Color? cycleStepBg,
    Color? cycleStepBorder,
    Color? cycleDoneBg,
    Color? cycleDoneBorder,
  }) =>
      AppPalette(
        background: background ?? this.background,
        surface: surface ?? this.surface,
        surfaceElevated: surfaceElevated ?? this.surfaceElevated,
        border: border ?? this.border,
        emerald: emerald ?? this.emerald,
        emeraldSoftBg: emeraldSoftBg ?? this.emeraldSoftBg,
        sky: sky ?? this.sky,
        skySoftBg: skySoftBg ?? this.skySoftBg,
        amber: amber ?? this.amber,
        amberSoftBg: amberSoftBg ?? this.amberSoftBg,
        danger: danger ?? this.danger,
        dangerSoftBg: dangerSoftBg ?? this.dangerSoftBg,
        textPrimary: textPrimary ?? this.textPrimary,
        textSecondary: textSecondary ?? this.textSecondary,
        textMuted: textMuted ?? this.textMuted,
        cycleGoalBg: cycleGoalBg ?? this.cycleGoalBg,
        cycleGoalBorder: cycleGoalBorder ?? this.cycleGoalBorder,
        cycleStepBg: cycleStepBg ?? this.cycleStepBg,
        cycleStepBorder: cycleStepBorder ?? this.cycleStepBorder,
        cycleDoneBg: cycleDoneBg ?? this.cycleDoneBg,
        cycleDoneBorder: cycleDoneBorder ?? this.cycleDoneBorder,
      );

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      border: Color.lerp(border, other.border, t)!,
      emerald: Color.lerp(emerald, other.emerald, t)!,
      emeraldSoftBg: Color.lerp(emeraldSoftBg, other.emeraldSoftBg, t)!,
      sky: Color.lerp(sky, other.sky, t)!,
      skySoftBg: Color.lerp(skySoftBg, other.skySoftBg, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      amberSoftBg: Color.lerp(amberSoftBg, other.amberSoftBg, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoftBg: Color.lerp(dangerSoftBg, other.dangerSoftBg, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      cycleGoalBg: Color.lerp(cycleGoalBg, other.cycleGoalBg, t)!,
      cycleGoalBorder: Color.lerp(cycleGoalBorder, other.cycleGoalBorder, t)!,
      cycleStepBg: Color.lerp(cycleStepBg, other.cycleStepBg, t)!,
      cycleStepBorder: Color.lerp(cycleStepBorder, other.cycleStepBorder, t)!,
      cycleDoneBg: Color.lerp(cycleDoneBg, other.cycleDoneBg, t)!,
      cycleDoneBorder: Color.lerp(cycleDoneBorder, other.cycleDoneBorder, t)!,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}

/// Focus Reset adaptive Material 3 Light & Dark theme optimized for Android & iOS.
class FocusResetTheme {
  FocusResetTheme._();

  static ThemeData buildLightTheme() => _buildTheme(
        brightness: Brightness.light,
        palette: AppPalette.light,
      );

  static ThemeData buildDarkTheme() => _buildTheme(
        brightness: Brightness.dark,
        palette: AppPalette.dark,
      );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required AppPalette palette,
  }) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: palette.emerald,
      onPrimary: isDark ? const Color(0xFF04261B) : Colors.white,
      primaryContainer: palette.emeraldSoftBg,
      onPrimaryContainer: palette.emerald,
      secondary: palette.sky,
      onSecondary: isDark ? const Color(0xFF062538) : Colors.white,
      secondaryContainer: palette.skySoftBg,
      onSecondaryContainer: palette.sky,
      tertiary: palette.amber,
      onTertiary: isDark ? const Color(0xFF2B1B04) : Colors.white,
      tertiaryContainer: palette.amberSoftBg,
      onTertiaryContainer: palette.amber,
      error: palette.danger,
      onError: Colors.white,
      errorContainer: palette.dangerSoftBg,
      onErrorContainer: palette.danger,
      surface: palette.surface,
      onSurface: palette.textPrimary,
      surfaceContainerLowest: palette.background,
      surfaceContainerLow: palette.surface,
      surfaceContainer: palette.surface,
      surfaceContainerHigh: palette.surfaceElevated,
      surfaceContainerHighest: palette.surfaceElevated,
      onSurfaceVariant: palette.textSecondary,
      outline: palette.border,
      outlineVariant: palette.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.background,
      extensions: [palette],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: ZoomPageTransitionsBuilder(),
          TargetPlatform.linux: ZoomPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surface,
        hintStyle: TextStyle(color: palette.textMuted),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.emerald, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: palette.emeraldSoftBg,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? palette.emerald : palette.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? palette.emerald : palette.textSecondary,
            size: 22,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: palette.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.surface,
        selectedColor: palette.emeraldSoftBg,
        side: BorderSide(color: palette.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        labelStyle: TextStyle(
          fontSize: 12.5,
          color: palette.textPrimary,
        ),
      ),
      dividerTheme: DividerThemeData(color: palette.border, thickness: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: palette.border),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? palette.surfaceElevated : palette.textPrimary,
        contentTextStyle: TextStyle(
          color: isDark ? palette.textPrimary : Colors.white,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}

/// Constrains content width cleanly on tablets/desktops while staying full-width on phones.
class ResponsiveContainer extends StatelessWidget {
  const ResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth = 760,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );
}
