import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

final localeControllerProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

class LocaleController extends Notifier<Locale> {
  @override
  Locale build() {
    final languageCode = PlatformDispatcher.instance.locale.languageCode;
    if (languageCode == 'ar' || languageCode == 'en') {
      return Locale(languageCode);
    }
    return const Locale('fr');
  }

  void setLanguage(String languageCode) {
    if (languageCode == 'fr' || languageCode == 'ar' || languageCode == 'en') {
      state = Locale(languageCode);
    }
  }
}
