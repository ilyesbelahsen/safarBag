import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

final localeControllerProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

class LocaleController extends Notifier<Locale> {
  @override
  Locale build() {
    final deviceLocale = PlatformDispatcher.instance.locale;
    if (deviceLocale.languageCode == 'ar') return const Locale('ar');
    return const Locale('fr');
  }

  void setLanguage(String languageCode) {
    if (languageCode == 'fr' || languageCode == 'ar') {
      state = Locale(languageCode);
    }
  }
}
