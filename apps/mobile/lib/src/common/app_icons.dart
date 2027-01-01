import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

abstract final class AppIcons {
  static const search = LucideIcons.search;
  static const publish = LucideIcons.circlePlus;
  static const add = LucideIcons.plus;
  static const close = LucideIcons.x;
  static const delete = LucideIcons.trash2;
  static const logout = LucideIcons.logOut;
  static const edit = LucideIcons.pencil;
  static const trips = LucideIcons.footprints;
  static const messages = LucideIcons.messageCircle;
  static const profile = LucideIcons.userRound;
  static const mail = LucideIcons.mail;
  static const phone = LucideIcons.phone;
  static const lock = LucideIcons.lock;
  static const camera = LucideIcons.camera;
  static const image = LucideIcons.image;
  static const house = LucideIcons.house;
  static const languages = LucideIcons.languages;
  static const star = LucideIcons.star;
  static const flag = LucideIcons.flag;
  static const help = LucideIcons.circleHelp;
  static const badge = LucideIcons.badgeCheck;
  static const wallet = LucideIcons.wallet;
  static const savings = LucideIcons.piggyBank;
  static const plane = LucideIcons.plane;
  static const bank = LucideIcons.landmark;
  static const card = LucideIcons.creditCard;
  static const receipt = LucideIcons.receipt;
  static const document = LucideIcons.fileText;
  static const shield = LucideIcons.shield;
  static const send = LucideIcons.send;
  static const info = LucideIcons.info;
  static const error = LucideIcons.circleAlert;
  static const calendar = LucideIcons.calendarDays;
  static const calendarCheck = LucideIcons.calendarCheck;
  static const chevronLeft = LucideIcons.chevronLeft;
  static const chevronRight = LucideIcons.chevronRight;
  static const verified = LucideIcons.shieldCheck;
  static const location = LucideIcons.mapPin;
  static const locationOff = LucideIcons.mapPinOff;
  static const filters = LucideIcons.slidersHorizontal;
  static const clock = LucideIcons.clock;
  static const luggage = LucideIcons.luggage;
  static const backpack = LucideIcons.backpack;

  static IconData back(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl
      ? chevronRight
      : chevronLeft;

  static IconData forward(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl
      ? chevronLeft
      : chevronRight;
}
