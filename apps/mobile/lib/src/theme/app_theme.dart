import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'spacing.dart';
import 'typography.dart';

abstract final class AppTheme {
  static final ColorScheme colorScheme = ColorScheme.dark(
    primary: AppColors.action,
    onPrimary: AppColors.onAction,
    secondary: AppColors.accent,
    onSecondary: AppColors.onAction,
    surface: AppColors.card,
    onSurface: AppColors.textPrimary,
    error: AppColors.error,
    onError: AppColors.background,
    surfaceContainerHighest: AppColors.elevated,
    onSurfaceVariant: AppColors.textSecondary,
    primaryContainer: AppColors.action,
    onPrimaryContainer: AppColors.onAction,
    secondaryContainer: AppColors.selection,
    onSecondaryContainer: AppColors.textPrimary,
    outline: AppColors.border,
    outlineVariant: AppColors.borderCard,
  );

  static final ThemeData dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    splashFactory: InkRipple.splashFactory,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppColors.backgroundSearch,
    fontFamily: AppTypography.family,
    fontFamilyFallback: const [AppTypography.arabicFallback],
    textTheme: AppTypography.textTheme,
    iconTheme: const IconThemeData(color: AppColors.icon, size: 24),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.backgroundSearch,
      foregroundColor: AppColors.textPrimary,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 56,
      iconTheme: IconThemeData(color: AppColors.icon, size: 24),
      titleTextStyle: AppTypography.identity,
    ),
    cardTheme: CardThemeData(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        side: const BorderSide(color: AppColors.borderCard),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.input,
      constraints: const BoxConstraints(minHeight: AppSpacing.inputHeight),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.medium),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.medium),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.medium),
        borderSide: const BorderSide(color: AppColors.accent, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.medium),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.medium),
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),
      labelStyle: AppTypography.secondary,
      hintStyle: AppTypography.secondary.copyWith(color: AppColors.textMuted),
      prefixIconColor: AppColors.icon,
      suffixIconColor: AppColors.icon,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.action,
        foregroundColor: AppColors.onAction,
        disabledBackgroundColor: AppColors.card,
        disabledForegroundColor: AppColors.textDisabled,
        minimumSize: const Size(0, AppSpacing.buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        shape: const StadiumBorder(),
        elevation: 0,
        textStyle: AppTypography.button,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.action,
        foregroundColor: AppColors.onAction,
        disabledBackgroundColor: AppColors.card,
        disabledForegroundColor: AppColors.textDisabled,
        minimumSize: const Size(0, AppSpacing.buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        shape: const StadiumBorder(),
        elevation: 0,
        textStyle: AppTypography.button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.accent,
        disabledForegroundColor: AppColors.textDisabled,
        minimumSize: const Size(0, AppSpacing.buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        shape: const StadiumBorder(),
        side: const BorderSide(color: AppColors.borderCard),
        textStyle: AppTypography.button,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.accent,
        disabledForegroundColor: AppColors.textDisabled,
        minimumSize: const Size(0, AppSpacing.buttonHeight),
        shape: const StadiumBorder(),
        textStyle: AppTypography.button,
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: AppColors.accent,
      unselectedLabelColor: AppColors.icon,
      indicatorColor: AppColors.accent,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: Colors.transparent,
      labelStyle: AppTypography.button,
      unselectedLabelStyle: AppTypography.button,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.selection,
      disabledColor: AppColors.card,
      selectedColor: AppColors.action,
      secondarySelectedColor: AppColors.selection,
      labelStyle: AppTypography.secondary.copyWith(
        color: AppColors.textPrimary,
      ),
      secondaryLabelStyle: AppTypography.secondary.copyWith(
        color: AppColors.textPrimary,
      ),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.badge),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
    ),
    badgeTheme: const BadgeThemeData(
      backgroundColor: AppColors.action,
      textColor: AppColors.onAction,
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      largeSize: 28,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.elevated,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.dialog),
        side: const BorderSide(color: AppColors.borderCard),
      ),
      titleTextStyle: AppTypography.sectionTitle,
      contentTextStyle: AppTypography.body,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppColors.elevated,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.dialog),
        ),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: AppColors.icon,
      textColor: AppColors.textPrimary,
      minVerticalPadding: AppSpacing.sm,
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.divider,
      thickness: 1,
      space: 24,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.accent,
      linearTrackColor: AppColors.divider,
      circularTrackColor: AppColors.divider,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.elevated,
      contentTextStyle: AppTypography.secondary.copyWith(
        color: AppColors.textPrimary,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.medium),
      ),
    ),
  );

  static ThemeData forLocale(Locale locale) {
    if (locale.languageCode != 'ar') return dark;
    return dark.copyWith(
      textTheme: AppTypography.arabicTextTheme,
      dialogTheme: dark.dialogTheme.copyWith(
        titleTextStyle: AppTypography.sectionTitle.copyWith(letterSpacing: 0),
      ),
    );
  }
}
