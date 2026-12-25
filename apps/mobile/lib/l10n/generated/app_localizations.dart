import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('fr'),
  ];

  /// No description provided for @appName.
  ///
  /// In fr, this message translates to:
  /// **'SafarBag'**
  String get appName;

  /// No description provided for @profileTitle.
  ///
  /// In fr, this message translates to:
  /// **'Profil'**
  String get profileTitle;

  /// No description provided for @loginTitle.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous par e-mail'**
  String get loginTitle;

  /// No description provided for @loginDescription.
  ///
  /// In fr, this message translates to:
  /// **'Recevez un code à usage unique pour accéder à votre compte.'**
  String get loginDescription;

  /// No description provided for @emailLabel.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail'**
  String get emailLabel;

  /// No description provided for @emailRequired.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez une adresse e-mail valide.'**
  String get emailRequired;

  /// No description provided for @sendCode.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer le code'**
  String get sendCode;

  /// No description provided for @codeSent.
  ///
  /// In fr, this message translates to:
  /// **'Un code de connexion a été envoyé à {email}.'**
  String codeSent(String email);

  /// No description provided for @codeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Code à 6 chiffres'**
  String get codeLabel;

  /// No description provided for @verifyCode.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get verifyCode;

  /// No description provided for @changeEmail.
  ///
  /// In fr, this message translates to:
  /// **'Modifier l’adresse e-mail'**
  String get changeEmail;

  /// No description provided for @searchTitle.
  ///
  /// In fr, this message translates to:
  /// **'Où souhaitez-vous aller ?'**
  String get searchTitle;

  /// No description provided for @departureCity.
  ///
  /// In fr, this message translates to:
  /// **'Ville de départ'**
  String get departureCity;

  /// No description provided for @arrivalCity.
  ///
  /// In fr, this message translates to:
  /// **'Ville d’arrivée'**
  String get arrivalCity;

  /// No description provided for @travelDate.
  ///
  /// In fr, this message translates to:
  /// **'Date du voyage'**
  String get travelDate;

  /// No description provided for @anyDate.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les dates'**
  String get anyDate;

  /// No description provided for @weightGrams.
  ///
  /// In fr, this message translates to:
  /// **'Poids souhaité (g)'**
  String get weightGrams;

  /// No description provided for @searchTrips.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher des trajets'**
  String get searchTrips;

  /// No description provided for @requiredField.
  ///
  /// In fr, this message translates to:
  /// **'Ce champ est obligatoire.'**
  String get requiredField;

  /// No description provided for @invalidWeight.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un poids positif en grammes.'**
  String get invalidWeight;

  /// No description provided for @searchResults.
  ///
  /// In fr, this message translates to:
  /// **'Trajets disponibles'**
  String get searchResults;

  /// No description provided for @noTrips.
  ///
  /// In fr, this message translates to:
  /// **'Aucun trajet trouvé'**
  String get noTrips;

  /// No description provided for @noTripsDescription.
  ///
  /// In fr, this message translates to:
  /// **'Essayez d’autres villes, une autre date ou un poids différent.'**
  String get noTripsDescription;

  /// No description provided for @tripDate.
  ///
  /// In fr, this message translates to:
  /// **'Départ le {date}'**
  String tripDate(String date);

  /// No description provided for @remainingCapacity.
  ///
  /// In fr, this message translates to:
  /// **'{weight} disponibles'**
  String remainingCapacity(String weight);

  /// No description provided for @pricePerKg.
  ///
  /// In fr, this message translates to:
  /// **'Prix : {price} / kg'**
  String pricePerKg(String price);

  /// No description provided for @holdLuggage.
  ///
  /// In fr, this message translates to:
  /// **'Soute'**
  String get holdLuggage;

  /// No description provided for @cabinLuggage.
  ///
  /// In fr, this message translates to:
  /// **'Cabine'**
  String get cabinLuggage;

  /// No description provided for @tripDetails.
  ///
  /// In fr, this message translates to:
  /// **'Détail du trajet'**
  String get tripDetails;

  /// No description provided for @origin.
  ///
  /// In fr, this message translates to:
  /// **'Départ'**
  String get origin;

  /// No description provided for @destination.
  ///
  /// In fr, this message translates to:
  /// **'Arrivée'**
  String get destination;

  /// No description provided for @available.
  ///
  /// In fr, this message translates to:
  /// **'Kilos disponibles'**
  String get available;

  /// No description provided for @luggageType.
  ///
  /// In fr, this message translates to:
  /// **'Type de bagage'**
  String get luggageType;

  /// No description provided for @identityStatus.
  ///
  /// In fr, this message translates to:
  /// **'Statut de vérification d’identité'**
  String get identityStatus;

  /// No description provided for @unverified.
  ///
  /// In fr, this message translates to:
  /// **'Non vérifiée'**
  String get unverified;

  /// No description provided for @pending.
  ///
  /// In fr, this message translates to:
  /// **'En cours de vérification'**
  String get pending;

  /// No description provided for @verified.
  ///
  /// In fr, this message translates to:
  /// **'Identité vérifiée'**
  String get verified;

  /// No description provided for @rejected.
  ///
  /// In fr, this message translates to:
  /// **'Vérification refusée'**
  String get rejected;

  /// No description provided for @emailAuthenticationNotice.
  ///
  /// In fr, this message translates to:
  /// **'La connexion par e-mail confirme uniquement l’accès à cette adresse. Elle ne vérifie pas votre identité.'**
  String get emailAuthenticationNotice;

  /// No description provided for @signOut.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter'**
  String get signOut;

  /// No description provided for @language.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get language;

  /// No description provided for @french.
  ///
  /// In fr, this message translates to:
  /// **'Français'**
  String get french;

  /// No description provided for @arabic.
  ///
  /// In fr, this message translates to:
  /// **'العربية'**
  String get arabic;

  /// No description provided for @loading.
  ///
  /// In fr, this message translates to:
  /// **'Chargement…'**
  String get loading;

  /// No description provided for @genericError.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue. Vérifiez votre connexion et réessayez.'**
  String get genericError;

  /// No description provided for @rateLimitError.
  ///
  /// In fr, this message translates to:
  /// **'Trop de demandes. Veuillez patienter avant de réessayer.'**
  String get rateLimitError;

  /// No description provided for @invalidCode.
  ///
  /// In fr, this message translates to:
  /// **'Le code est invalide ou a expiré. Demandez-en un nouveau.'**
  String get invalidCode;

  /// No description provided for @retry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get retry;

  /// No description provided for @loadMore.
  ///
  /// In fr, this message translates to:
  /// **'Voir plus de trajets'**
  String get loadMore;

  /// No description provided for @notFound.
  ///
  /// In fr, this message translates to:
  /// **'Trajet introuvable.'**
  String get notFound;

  /// No description provided for @requestFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’envoyer le code pour le moment.'**
  String get requestFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
