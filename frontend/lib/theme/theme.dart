import 'package:material_ui/material_ui.dart';
import 'tokens.dart';

/// Tema Material 3 BussnApp berbasis palet krem hangat & emas-amber dari gambar acuan.
abstract final class BussnTheme {
  static ThemeData light() {
    const colorScheme = ColorScheme.light(
      primary: BussnColors.primary,
      onPrimary: BussnColors.textPrimary,
      primaryContainer: BussnColors.primarySoft,
      onPrimaryContainer: BussnColors.textPrimary,
      secondary: BussnColors.amberCard,
      onSecondary: BussnColors.textPrimary,
      secondaryContainer: BussnColors.surfaceNav,
      onSecondaryContainer: BussnColors.textPrimary,
      surface: BussnColors.bgWarm,
      onSurface: BussnColors.textPrimary,
      onSurfaceVariant: BussnColors.textMuted,
      error: BussnColors.scoreRed,
      onError: BussnColors.textOnDark,
      outline: BussnColors.border,
      outlineVariant: BussnColors.track,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: BussnTypography.fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: BussnColors.bg,
      splashFactory: InkSparkle.splashFactory,
      textTheme: const TextTheme(
        displayLarge: BussnTypography.display48,
        headlineLarge: BussnTypography.h1_32,
        headlineMedium: BussnTypography.h2_24,
        headlineSmall: BussnTypography.h3_20,
        titleMedium: BussnTypography.title16,
        bodyMedium: BussnTypography.body14,
        bodySmall: BussnTypography.caption12,
        labelLarge: BussnTypography.body14Medium,
        labelSmall: BussnTypography.caption12,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: BussnColors.surfaceNav,
        foregroundColor: BussnColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: BussnTypography.title16,
      ),
      dividerTheme: const DividerThemeData(
        color: BussnColors.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BussnColors.surfaceInput,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: BussnSpacing.lg,
          vertical: 14,
        ),
        hintStyle: BussnTypography.body14.copyWith(
          color: BussnColors.textMuted,
        ),
        helperMaxLines: 2,
        errorMaxLines: 3,
        errorStyle: BussnTypography.caption12.copyWith(
          color: BussnColors.scoreRedText,
          fontWeight: FontWeight.w600,
        ),
        border: OutlineInputBorder(
          borderRadius: BussnRadius.inputAll,
          borderSide: const BorderSide(color: BussnColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BussnRadius.inputAll,
          borderSide: const BorderSide(color: BussnColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BussnRadius.inputAll,
          borderSide: const BorderSide(
            color: BussnColors.primaryPressed,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BussnRadius.inputAll,
          borderSide: const BorderSide(
            color: BussnColors.scoreRed,
            width: 1.5,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BussnRadius.inputAll,
          borderSide: const BorderSide(
            color: BussnColors.scoreRed,
            width: 1.8,
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return BussnColors.textPrimary;
          }
          return BussnColors.surface;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return BussnColors.primary;
          }
          return BussnColors.track;
        }),
        trackOutlineColor: WidgetStateProperty.all(BussnColors.borderStrong),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: BussnColors.bgWarm,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BussnRadius.sheetTop),
      ),
    );
  }
}
