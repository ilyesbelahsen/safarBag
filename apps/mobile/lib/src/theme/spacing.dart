import 'package:material_ui/material_ui.dart';

import 'colors.dart';

abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double section = 32;
  static const double xxxl = 40;
  static const double max = 48;

  static const double screenMargin = lg;
  static const double cardGap = md;
  static const double sectionGap = section;
  static const double titleToContent = xl;
  static const double inputHeight = 56;
  static const double buttonHeight = 50;
  static const double navigationHeight = 68;
  static const double searchSummaryHeight = 58;
  static const double statisticIconDiameter = 40;
  static const double routeTimeColumnWidth = 56;
  static const double trailingBadgeMaxWidth = 120;
  static const double routeLineHeight = 36;
  static const double avatarStandardRadius = 21;
  static const double avatarProfileRadius = 48;
  static const double avatarCompactThreshold = 24;
  static const double verifiedIconSmall = 10;
  static const double verifiedIconLarge = 14;
}

abstract final class AppRadii {
  static const double small = 8;
  static const double badge = 10;
  static const double medium = 12;
  static const double large = 18;
  static const double card = 20;
  static const double dialog = 24;
  static const double navigation = 35;
  static const double pill = 999;
}

abstract final class AppShadows {
  static const floating = BoxShadow(
    color: AppColors.shadow,
    blurRadius: 8,
    offset: Offset(0, 3),
  );
}
