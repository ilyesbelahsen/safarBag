import 'package:material_ui/material_ui.dart';

import 'colors.dart';

abstract final class AppTypography {
  static const family = 'Inter';
  static const arabicFallback = 'NotoSansArabic';

  static const displayTitle = TextStyle(
    fontFamily: family,
    fontFamilyFallback: [arabicFallback],
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    color: AppColors.textPrimary,
  );
  static const sectionTitle = TextStyle(
    fontFamily: family,
    fontFamilyFallback: [arabicFallback],
    fontSize: 24,
    height: 30 / 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    color: AppColors.textPrimary,
  );
  static const price = TextStyle(
    fontFamily: family,
    fontFamilyFallback: [arabicFallback],
    fontSize: 22,
    height: 27 / 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    color: AppColors.textPrimary,
  );
  static const identity = TextStyle(
    fontFamily: family,
    fontFamilyFallback: [arabicFallback],
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );
  static const cardTitle = TextStyle(
    fontFamily: family,
    fontFamilyFallback: [arabicFallback],
    fontSize: 17,
    height: 23 / 17,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );
  static const body = TextStyle(
    fontFamily: family,
    fontFamilyFallback: [arabicFallback],
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );
  static const button = TextStyle(
    fontFamily: family,
    fontFamilyFallback: [arabicFallback],
    fontSize: 16,
    height: 20 / 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );
  static const secondary = TextStyle(
    fontFamily: family,
    fontFamilyFallback: [arabicFallback],
    fontSize: 14,
    height: 19 / 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );
  static const caption = TextStyle(
    fontFamily: family,
    fontFamilyFallback: [arabicFallback],
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
  );
  static const badge = TextStyle(
    fontFamily: family,
    fontFamilyFallback: [arabicFallback],
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );
  static const statisticLabel = TextStyle(
    fontFamily: family,
    fontFamilyFallback: [arabicFallback],
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );
  static const navigationLabel = TextStyle(
    fontFamily: family,
    fontFamilyFallback: [arabicFallback],
    fontSize: 11,
    height: 14 / 11,
    fontWeight: FontWeight.w500,
  );

  static const textTheme = TextTheme(
    displayLarge: displayTitle,
    displayMedium: sectionTitle,
    displaySmall: price,
    headlineLarge: sectionTitle,
    headlineMedium: displayTitle,
    headlineSmall: price,
    titleLarge: cardTitle,
    titleMedium: body,
    titleSmall: secondary,
    bodyLarge: body,
    bodyMedium: secondary,
    bodySmall: caption,
    labelLarge: button,
    labelMedium: badge,
    labelSmall: caption,
  );

  static final arabicTextTheme = textTheme.copyWith(
    displayLarge: displayTitle.copyWith(letterSpacing: 0),
    displayMedium: sectionTitle.copyWith(letterSpacing: 0),
    displaySmall: price.copyWith(letterSpacing: 0),
    headlineLarge: sectionTitle.copyWith(letterSpacing: 0),
    headlineMedium: displayTitle.copyWith(letterSpacing: 0),
    headlineSmall: price.copyWith(letterSpacing: 0),
  );
}
