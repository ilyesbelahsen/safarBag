import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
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
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @appName.
  ///
  /// In fr, this message translates to:
  /// **'SafarBag'**
  String get appName;

  /// No description provided for @pushNotificationsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Notifications sur cet appareil'**
  String get pushNotificationsTitle;

  /// No description provided for @pushNotificationsDescription.
  ///
  /// In fr, this message translates to:
  /// **'Activez les alertes pour vos messages et réservations. Les aperçus restent privés sur l’écran verrouillé.'**
  String get pushNotificationsDescription;

  /// No description provided for @pushSetupUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'La configuration Firebase des notifications est indisponible.'**
  String get pushSetupUnavailable;

  /// No description provided for @pushMessages.
  ///
  /// In fr, this message translates to:
  /// **'Nouveaux messages'**
  String get pushMessages;

  /// No description provided for @pushBookingUpdates.
  ///
  /// In fr, this message translates to:
  /// **'Demandes et réservations'**
  String get pushBookingUpdates;

  /// No description provided for @pushPrivatePreviewNote.
  ///
  /// In fr, this message translates to:
  /// **'Les notifications n’affichent ni le texte des messages ni les détails personnels sur l’écran verrouillé.'**
  String get pushPrivatePreviewNote;

  /// No description provided for @pushPermissionDenied.
  ///
  /// In fr, this message translates to:
  /// **'Autorisez les notifications dans les réglages de l’appareil.'**
  String get pushPermissionDenied;

  /// No description provided for @pushNotificationUpdateFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de mettre à jour les notifications. Réessayez.'**
  String get pushNotificationUpdateFailed;

  /// No description provided for @profileTitle.
  ///
  /// In fr, this message translates to:
  /// **'Profil'**
  String get profileTitle;

  /// No description provided for @navSearch.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher'**
  String get navSearch;

  /// No description provided for @navPublish.
  ///
  /// In fr, this message translates to:
  /// **'Publier'**
  String get navPublish;

  /// No description provided for @navMessages.
  ///
  /// In fr, this message translates to:
  /// **'Messages'**
  String get navMessages;

  /// No description provided for @inboxTitle.
  ///
  /// In fr, this message translates to:
  /// **'Boîte de réception'**
  String get inboxTitle;

  /// No description provided for @loginTitle.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous par e-mail'**
  String get loginTitle;

  /// No description provided for @close.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get close;

  /// No description provided for @loginDescription.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous avec votre adresse e-mail et votre mot de passe.'**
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

  /// No description provided for @authContinueWithEmail.
  ///
  /// In fr, this message translates to:
  /// **'Continuer avec une adresse e-mail'**
  String get authContinueWithEmail;

  /// No description provided for @authNotMember.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore membre ? Inscription'**
  String get authNotMember;

  /// No description provided for @authBack.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get authBack;

  /// No description provided for @authNext.
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get authNext;

  /// No description provided for @authPasswordTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get authPasswordTitle;

  /// No description provided for @authPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get authPassword;

  /// No description provided for @authForgotPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe oublié'**
  String get authForgotPassword;

  /// No description provided for @authRegistrationTitle.
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte'**
  String get authRegistrationTitle;

  /// No description provided for @authRegistrationProgress.
  ///
  /// In fr, this message translates to:
  /// **'Étape {current} sur {total}'**
  String authRegistrationProgress(int current, int total);

  /// No description provided for @authRegistrationCodeSent.
  ///
  /// In fr, this message translates to:
  /// **'Un code de vérification a été envoyé à {email}.'**
  String authRegistrationCodeSent(String email);

  /// No description provided for @authVerifyEmail.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier l’adresse'**
  String get authVerifyEmail;

  /// No description provided for @authRequestCode.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer le code'**
  String get authRequestCode;

  /// No description provided for @authNameTitle.
  ///
  /// In fr, this message translates to:
  /// **'Comment vous appelez-vous ?'**
  String get authNameTitle;

  /// No description provided for @authFirstName.
  ///
  /// In fr, this message translates to:
  /// **'Prénom'**
  String get authFirstName;

  /// No description provided for @authLastName.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get authLastName;

  /// No description provided for @authBirthDateTitle.
  ///
  /// In fr, this message translates to:
  /// **'Quelle est votre date de naissance ?'**
  String get authBirthDateTitle;

  /// No description provided for @authBirthDate.
  ///
  /// In fr, this message translates to:
  /// **'Date de naissance (AAAA-MM-JJ)'**
  String get authBirthDate;

  /// No description provided for @authInvalidBirthDate.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez une date de naissance valide.'**
  String get authInvalidBirthDate;

  /// No description provided for @authMinimumAge.
  ///
  /// In fr, this message translates to:
  /// **'Vous devez avoir au moins 18 ans.'**
  String get authMinimumAge;

  /// No description provided for @authSalutationTitle.
  ///
  /// In fr, this message translates to:
  /// **'Comment souhaitez-vous être appelé(e) ?'**
  String get authSalutationTitle;

  /// No description provided for @authSalutation.
  ///
  /// In fr, this message translates to:
  /// **'Civilité'**
  String get authSalutation;

  /// No description provided for @authMadame.
  ///
  /// In fr, this message translates to:
  /// **'Madame'**
  String get authMadame;

  /// No description provided for @authMonsieur.
  ///
  /// In fr, this message translates to:
  /// **'Monsieur'**
  String get authMonsieur;

  /// No description provided for @authPreferNotToSay.
  ///
  /// In fr, this message translates to:
  /// **'Je préfère ne pas le dire'**
  String get authPreferNotToSay;

  /// No description provided for @authPasswordRules.
  ///
  /// In fr, this message translates to:
  /// **'Le mot de passe doit contenir au moins 10 caractères.'**
  String get authPasswordRules;

  /// No description provided for @authPhoneTitle.
  ///
  /// In fr, this message translates to:
  /// **'Quel est votre numéro de téléphone ?'**
  String get authPhoneTitle;

  /// No description provided for @authPhone.
  ///
  /// In fr, this message translates to:
  /// **'Numéro de téléphone avec indicatif'**
  String get authPhone;

  /// No description provided for @authInvalidPhone.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un numéro international valide, par exemple +33612345678.'**
  String get authInvalidPhone;

  /// No description provided for @authPhoneUnverified.
  ///
  /// In fr, this message translates to:
  /// **'Ce numéro reste non vérifié.'**
  String get authPhoneUnverified;

  /// No description provided for @authRegister.
  ///
  /// In fr, this message translates to:
  /// **'Créer mon compte'**
  String get authRegister;

  /// No description provided for @authInvalidCredentials.
  ///
  /// In fr, this message translates to:
  /// **'L’adresse e-mail ou le mot de passe est incorrect.'**
  String get authInvalidCredentials;

  /// No description provided for @authResetPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get authResetPassword;

  /// No description provided for @authResetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser le mot de passe'**
  String get authResetTitle;

  /// No description provided for @authResetRequest.
  ///
  /// In fr, this message translates to:
  /// **'Si cette adresse peut recevoir des e-mails, un code lui sera envoyé.'**
  String get authResetRequest;

  /// No description provided for @authResetCodeSent.
  ///
  /// In fr, this message translates to:
  /// **'Si cette adresse peut recevoir des e-mails, un code a été envoyé à {email}.'**
  String authResetCodeSent(String email);

  /// No description provided for @authResetCode.
  ///
  /// In fr, this message translates to:
  /// **'Code à 6 chiffres'**
  String get authResetCode;

  /// No description provided for @authNewPassword.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau mot de passe'**
  String get authNewPassword;

  /// No description provided for @authResetSubmit.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer le mot de passe'**
  String get authResetSubmit;

  /// No description provided for @authResetSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Votre mot de passe a été mis à jour. Vous pouvez vous connecter.'**
  String get authResetSuccess;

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

  /// No description provided for @citySearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une ville'**
  String get citySearchHint;

  /// No description provided for @citySearchPrompt.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez une ville ou un pays.'**
  String get citySearchPrompt;

  /// No description provided for @citySearchNoResults.
  ///
  /// In fr, this message translates to:
  /// **'Aucune ville trouvée.'**
  String get citySearchNoResults;

  /// No description provided for @selectCity.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une ville'**
  String get selectCity;

  /// No description provided for @geoNamesAttribution.
  ///
  /// In fr, this message translates to:
  /// **'Données géographiques : GeoNames (geonames.org).'**
  String get geoNamesAttribution;

  /// No description provided for @chooseTravelDate.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une date'**
  String get chooseTravelDate;

  /// No description provided for @selectDate.
  ///
  /// In fr, this message translates to:
  /// **'Choisir'**
  String get selectDate;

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

  /// No description provided for @recentSearchesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Recherches récentes'**
  String get recentSearchesTitle;

  /// No description provided for @clearRecentSearches.
  ///
  /// In fr, this message translates to:
  /// **'Tout effacer'**
  String get clearRecentSearches;

  /// No description provided for @removeRecentSearch.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cette recherche'**
  String get removeRecentSearch;

  /// No description provided for @recentSearchLoadFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger l’historique des recherches.'**
  String get recentSearchLoadFailed;

  /// No description provided for @recentSearchSaveFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’enregistrer l’historique. La recherche continue.'**
  String get recentSearchSaveFailed;

  /// No description provided for @anyWeight.
  ///
  /// In fr, this message translates to:
  /// **'Tous les poids'**
  String get anyWeight;

  /// No description provided for @kilogramsUnit.
  ///
  /// In fr, this message translates to:
  /// **'kg'**
  String get kilogramsUnit;

  /// No description provided for @recentSearchDetails.
  ///
  /// In fr, this message translates to:
  /// **'Date : {date} · Poids : {weight}'**
  String recentSearchDetails(String date, String weight);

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

  /// No description provided for @searchSummary.
  ///
  /// In fr, this message translates to:
  /// **'{origin} → {destination} · {date} · {weight}'**
  String searchSummary(
    String origin,
    String destination,
    String date,
    String weight,
  );

  /// No description provided for @tripCountFound.
  ///
  /// In fr, this message translates to:
  /// **'{count} trajets trouvés'**
  String tripCountFound(String count);

  /// No description provided for @today.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd’hui'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In fr, this message translates to:
  /// **'Demain'**
  String get tomorrow;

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

  /// No description provided for @backpackLuggage.
  ///
  /// In fr, this message translates to:
  /// **'Sac à dos'**
  String get backpackLuggage;

  /// No description provided for @fullLuggageOption.
  ///
  /// In fr, this message translates to:
  /// **'Bagage complet'**
  String get fullLuggageOption;

  /// No description provided for @perKiloLuggageOption.
  ///
  /// In fr, this message translates to:
  /// **'Au kilo'**
  String get perKiloLuggageOption;

  /// No description provided for @enableLuggageOption.
  ///
  /// In fr, this message translates to:
  /// **'Proposer cette option'**
  String get enableLuggageOption;

  /// No description provided for @enableAtLeastOneLuggageOption.
  ///
  /// In fr, this message translates to:
  /// **'Activez au moins une option de bagage.'**
  String get enableAtLeastOneLuggageOption;

  /// No description provided for @maxBagWeightKg.
  ///
  /// In fr, this message translates to:
  /// **'Poids maximal autorisé (kg)'**
  String get maxBagWeightKg;

  /// No description provided for @availableBagWeightKg.
  ///
  /// In fr, this message translates to:
  /// **'Kilos disponibles (kg)'**
  String get availableBagWeightKg;

  /// No description provided for @maxWeightSummary.
  ///
  /// In fr, this message translates to:
  /// **'Max. {weight} kg'**
  String maxWeightSummary(String weight);

  /// No description provided for @remainingWeightSummary.
  ///
  /// In fr, this message translates to:
  /// **'{weight} kg disponibles'**
  String remainingWeightSummary(String weight);

  /// No description provided for @fullBagPrice.
  ///
  /// In fr, this message translates to:
  /// **'Prix du bagage entier'**
  String get fullBagPrice;

  /// No description provided for @bookingLuggageOption.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez une option de bagage'**
  String get bookingLuggageOption;

  /// No description provided for @reserveBooking.
  ///
  /// In fr, this message translates to:
  /// **'Réserver'**
  String get reserveBooking;

  /// No description provided for @luggageOptionUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Cette option n’est plus disponible.'**
  String get luggageOptionUnavailable;

  /// No description provided for @luggageOptionReserved.
  ///
  /// In fr, this message translates to:
  /// **'Réservée'**
  String get luggageOptionReserved;

  /// No description provided for @bookingQuoteUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de calculer le prix. Vérifiez votre connexion et réessayez.'**
  String get bookingQuoteUnavailable;

  /// No description provided for @fromPrice.
  ///
  /// In fr, this message translates to:
  /// **'Dès {price}'**
  String fromPrice(String price);

  /// No description provided for @tripDetails.
  ///
  /// In fr, this message translates to:
  /// **'Détail du trajet'**
  String get tripDetails;

  /// No description provided for @notSpecified.
  ///
  /// In fr, this message translates to:
  /// **'Non précisée'**
  String get notSpecified;

  /// No description provided for @notProvided.
  ///
  /// In fr, this message translates to:
  /// **'Non renseigné'**
  String get notProvided;

  /// No description provided for @arrivalDate.
  ///
  /// In fr, this message translates to:
  /// **'Date d’arrivée'**
  String get arrivalDate;

  /// No description provided for @arrivalTime.
  ///
  /// In fr, this message translates to:
  /// **'Heure d’arrivée'**
  String get arrivalTime;

  /// No description provided for @arrivalDateBeforeDeparture.
  ///
  /// In fr, this message translates to:
  /// **'La date d’arrivée ne peut pas précéder celle du départ.'**
  String get arrivalDateBeforeDeparture;

  /// No description provided for @tripTimesRequired.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez une heure de départ et une heure d’arrivée.'**
  String get tripTimesRequired;

  /// No description provided for @contactTraveler.
  ///
  /// In fr, this message translates to:
  /// **'Contacter'**
  String get contactTraveler;

  /// No description provided for @cannotContactYourself.
  ///
  /// In fr, this message translates to:
  /// **'Vous ne pouvez pas vous contacter vous-même.'**
  String get cannotContactYourself;

  /// No description provided for @contactUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Contact indisponible. Le trajet n’est plus accessible ou un blocage empêche cet échange.'**
  String get contactUnavailable;

  /// No description provided for @publicTravelerProfile.
  ///
  /// In fr, this message translates to:
  /// **'Profil du voyageur'**
  String get publicTravelerProfile;

  /// No description provided for @travelerNameUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Voyageur'**
  String get travelerNameUnavailable;

  /// No description provided for @newTraveler.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau'**
  String get newTraveler;

  /// No description provided for @travelerRating.
  ///
  /// In fr, this message translates to:
  /// **'{rating}/5 - {count} avis'**
  String travelerRating(String rating, String count);

  /// No description provided for @reviewCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} avis'**
  String reviewCount(String count);

  /// No description provided for @publicAverageRatingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Note moyenne sur 5'**
  String get publicAverageRatingTitle;

  /// No description provided for @publicNoRating.
  ///
  /// In fr, this message translates to:
  /// **'Aucune note'**
  String get publicNoRating;

  /// No description provided for @reviewRatingExcellent.
  ///
  /// In fr, this message translates to:
  /// **'Excellent'**
  String get reviewRatingExcellent;

  /// No description provided for @reviewRatingGood.
  ///
  /// In fr, this message translates to:
  /// **'Bien'**
  String get reviewRatingGood;

  /// No description provided for @reviewRatingCorrect.
  ///
  /// In fr, this message translates to:
  /// **'Correct'**
  String get reviewRatingCorrect;

  /// No description provided for @reviewRatingDisappointing.
  ///
  /// In fr, this message translates to:
  /// **'Décevant'**
  String get reviewRatingDisappointing;

  /// No description provided for @reviewRatingVeryDisappointing.
  ///
  /// In fr, this message translates to:
  /// **'Très décevant'**
  String get reviewRatingVeryDisappointing;

  /// No description provided for @publicProfileAge.
  ///
  /// In fr, this message translates to:
  /// **'{age} ans'**
  String publicProfileAge(int age);

  /// No description provided for @publicProfileMemberSince.
  ///
  /// In fr, this message translates to:
  /// **'Membre depuis {date}'**
  String publicProfileMemberSince(String date);

  /// No description provided for @publicProfileVerifiedTitle.
  ///
  /// In fr, this message translates to:
  /// **'{name} a un profil vérifié'**
  String publicProfileVerifiedTitle(String name);

  /// No description provided for @publicProfileUnverifiedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Le profil de {name} n’est pas encore vérifié'**
  String publicProfileUnverifiedTitle(String name);

  /// No description provided for @publicProfileMeet.
  ///
  /// In fr, this message translates to:
  /// **'Faites connaissance avec {name}'**
  String publicProfileMeet(String name);

  /// No description provided for @publicProfileNoDescription.
  ///
  /// In fr, this message translates to:
  /// **'Aucune description pour le moment.'**
  String get publicProfileNoDescription;

  /// No description provided for @publicProfileIdentity.
  ///
  /// In fr, this message translates to:
  /// **'Pièce d’identité'**
  String get publicProfileIdentity;

  /// No description provided for @publicProfileCompletedTrips.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 trajet publié et complété} one{1 trajet publié et complété} other{{count} trajets publiés et complétés}}'**
  String publicProfileCompletedTrips(int count);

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

  /// No description provided for @identityDocumentLabel.
  ///
  /// In fr, this message translates to:
  /// **'Pièce d’identité'**
  String get identityDocumentLabel;

  /// No description provided for @identityDocumentMissing.
  ///
  /// In fr, this message translates to:
  /// **'Manquante'**
  String get identityDocumentMissing;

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

  /// No description provided for @english.
  ///
  /// In fr, this message translates to:
  /// **'Anglais'**
  String get english;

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

  /// No description provided for @publishTrip.
  ///
  /// In fr, this message translates to:
  /// **'Publier un trajet'**
  String get publishTrip;

  /// No description provided for @publishStepOriginTitle.
  ///
  /// In fr, this message translates to:
  /// **'D’où partez-vous ?'**
  String get publishStepOriginTitle;

  /// No description provided for @publishStepDestinationTitle.
  ///
  /// In fr, this message translates to:
  /// **'Où allez-vous ?'**
  String get publishStepDestinationTitle;

  /// No description provided for @publishStepScheduleTitle.
  ///
  /// In fr, this message translates to:
  /// **'Quand voyagez-vous ?'**
  String get publishStepScheduleTitle;

  /// No description provided for @publishStepLuggageTitle.
  ///
  /// In fr, this message translates to:
  /// **'Quels bagages pouvez-vous transporter ?'**
  String get publishStepLuggageTitle;

  /// No description provided for @publishStepFlightTitle.
  ///
  /// In fr, this message translates to:
  /// **'Quel est votre numéro de vol ?'**
  String get publishStepFlightTitle;

  /// No description provided for @publishStepInstantBookingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Proposez-vous la réservation instantanée ?'**
  String get publishStepInstantBookingTitle;

  /// No description provided for @publishStepReviewTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez votre trajet'**
  String get publishStepReviewTitle;

  /// No description provided for @myTrips.
  ///
  /// In fr, this message translates to:
  /// **'Vos trajets'**
  String get myTrips;

  /// No description provided for @myBookings.
  ///
  /// In fr, this message translates to:
  /// **'Demandes'**
  String get myBookings;

  /// No description provided for @travelerRole.
  ///
  /// In fr, this message translates to:
  /// **'Voyageur'**
  String get travelerRole;

  /// No description provided for @senderRole.
  ///
  /// In fr, this message translates to:
  /// **'Expéditeur'**
  String get senderRole;

  /// No description provided for @newBookingRequest.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle demande'**
  String get newBookingRequest;

  /// No description provided for @tripListTab.
  ///
  /// In fr, this message translates to:
  /// **'Trajets'**
  String get tripListTab;

  /// No description provided for @upcomingTrips.
  ///
  /// In fr, this message translates to:
  /// **'À venir'**
  String get upcomingTrips;

  /// No description provided for @pastTrips.
  ///
  /// In fr, this message translates to:
  /// **'Passés'**
  String get pastTrips;

  /// No description provided for @cancelledTrips.
  ///
  /// In fr, this message translates to:
  /// **'Annulés'**
  String get cancelledTrips;

  /// No description provided for @realizedEarnings.
  ///
  /// In fr, this message translates to:
  /// **'Gains réalisés'**
  String get realizedEarnings;

  /// No description provided for @tripsTotal.
  ///
  /// In fr, this message translates to:
  /// **'Trajets au total'**
  String get tripsTotal;

  /// No description provided for @noUpcomingTrips.
  ///
  /// In fr, this message translates to:
  /// **'Vous n’avez aucun trajet à venir.'**
  String get noUpcomingTrips;

  /// No description provided for @noLuggageReserved.
  ///
  /// In fr, this message translates to:
  /// **'Aucun bagage réservé pour ce trajet.'**
  String get noLuggageReserved;

  /// No description provided for @luggageReserved.
  ///
  /// In fr, this message translates to:
  /// **'Des bagages sont réservés pour ce trajet.'**
  String get luggageReserved;

  /// No description provided for @noPastTrips.
  ///
  /// In fr, this message translates to:
  /// **'Vous n’avez aucun trajet passé.'**
  String get noPastTrips;

  /// No description provided for @noCancelledTrips.
  ///
  /// In fr, this message translates to:
  /// **'Vous n’avez aucun trajet annulé.'**
  String get noCancelledTrips;

  /// No description provided for @searchNextTrip.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher votre prochain trajet'**
  String get searchNextTrip;

  /// No description provided for @identityRequiredTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vérification d’identité requise'**
  String get identityRequiredTitle;

  /// No description provided for @publishIdentityNotice.
  ///
  /// In fr, this message translates to:
  /// **'Votre identité n’est pas vérifiée. La connexion par e-mail confirme uniquement l’accès à votre adresse, pas votre identité. Une vérification séparée est nécessaire pour publier un trajet.'**
  String get publishIdentityNotice;

  /// No description provided for @bookingIdentityNotice.
  ///
  /// In fr, this message translates to:
  /// **'Votre identité n’est pas vérifiée. La connexion par e-mail ne vérifie pas votre identité. Une vérification séparée est nécessaire pour envoyer une demande de réservation.'**
  String get bookingIdentityNotice;

  /// No description provided for @guestPublishNotice.
  ///
  /// In fr, this message translates to:
  /// **'Vous pouvez préparer votre trajet sans compte. Connectez-vous pour le publier. Une identité vérifiée reste obligatoire.'**
  String get guestPublishNotice;

  /// No description provided for @guestBookingNotice.
  ///
  /// In fr, this message translates to:
  /// **'Vous pouvez préparer votre demande sans compte. Connectez-vous pour l’envoyer. Une identité vérifiée reste obligatoire.'**
  String get guestBookingNotice;

  /// No description provided for @acceptRequiresBothVerified.
  ///
  /// In fr, this message translates to:
  /// **'Pour accepter une demande, l’expéditeur et le voyageur doivent tous deux avoir une identité vérifiée. La connexion par e-mail ne suffit pas.'**
  String get acceptRequiresBothVerified;

  /// No description provided for @departureTime.
  ///
  /// In fr, this message translates to:
  /// **'Heure de départ'**
  String get departureTime;

  /// No description provided for @publishStepProgress.
  ///
  /// In fr, this message translates to:
  /// **'Étape {current} sur {total}'**
  String publishStepProgress(String current, String total);

  /// No description provided for @publishWizardContinue.
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get publishWizardContinue;

  /// No description provided for @publishWizardBack.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get publishWizardBack;

  /// No description provided for @publishWizardCloseConfirmation.
  ///
  /// In fr, this message translates to:
  /// **'Quitter la publication ?'**
  String get publishWizardCloseConfirmation;

  /// No description provided for @publishWizardCloseMessage.
  ///
  /// In fr, this message translates to:
  /// **'Votre saisie ne sera pas enregistrée.'**
  String get publishWizardCloseMessage;

  /// No description provided for @publishWizardKeepEditing.
  ///
  /// In fr, this message translates to:
  /// **'Continuer la saisie'**
  String get publishWizardKeepEditing;

  /// No description provided for @publishWizardDiscard.
  ///
  /// In fr, this message translates to:
  /// **'Quitter'**
  String get publishWizardDiscard;

  /// No description provided for @publishWizardReview.
  ///
  /// In fr, this message translates to:
  /// **'Récapitulatif du trajet'**
  String get publishWizardReview;

  /// No description provided for @instantBooking.
  ///
  /// In fr, this message translates to:
  /// **'Réservation instantanée'**
  String get instantBooking;

  /// No description provided for @instantBookingDescription.
  ///
  /// In fr, this message translates to:
  /// **'La réservation est confirmée immédiatement et les kilos sont décomptés dès la validation.'**
  String get instantBookingDescription;

  /// No description provided for @enabled.
  ///
  /// In fr, this message translates to:
  /// **'Activée'**
  String get enabled;

  /// No description provided for @disabled.
  ///
  /// In fr, this message translates to:
  /// **'Désactivée'**
  String get disabled;

  /// No description provided for @publishWizardEditHint.
  ///
  /// In fr, this message translates to:
  /// **'Touchez une ligne pour la modifier.'**
  String get publishWizardEditHint;

  /// No description provided for @sameCities.
  ///
  /// In fr, this message translates to:
  /// **'Les villes de départ et d’arrivée doivent être différentes.'**
  String get sameCities;

  /// No description provided for @flightNumberLabel.
  ///
  /// In fr, this message translates to:
  /// **'Numéro de vol'**
  String get flightNumberLabel;

  /// No description provided for @flightNumberFormatHint.
  ///
  /// In fr, this message translates to:
  /// **'Exemple : AF1234 ou RYR123'**
  String get flightNumberFormatHint;

  /// No description provided for @invalidFlightNumber.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un numéro de vol valide, par exemple AF1234.'**
  String get invalidFlightNumber;

  /// No description provided for @totalCapacityGrams.
  ///
  /// In fr, this message translates to:
  /// **'Capacité totale (grammes)'**
  String get totalCapacityGrams;

  /// No description provided for @pricePerKgLabel.
  ///
  /// In fr, this message translates to:
  /// **'Prix par kilo'**
  String get pricePerKgLabel;

  /// No description provided for @travelerPricePerKg.
  ///
  /// In fr, this message translates to:
  /// **'Prix du voyageur par kilo'**
  String get travelerPricePerKg;

  /// No description provided for @invalidPrice.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un montant positif ou nul avec au plus deux décimales.'**
  String get invalidPrice;

  /// No description provided for @departureMustBeFuture.
  ///
  /// In fr, this message translates to:
  /// **'La date et l’heure du départ doivent être dans le futur.'**
  String get departureMustBeFuture;

  /// No description provided for @tripPublished.
  ///
  /// In fr, this message translates to:
  /// **'Trajet publié.'**
  String get tripPublished;

  /// No description provided for @tripPublishFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de publier le trajet. Vérifiez les informations et réessayez.'**
  String get tripPublishFailed;

  /// No description provided for @noMyTrips.
  ///
  /// In fr, this message translates to:
  /// **'Vous n’avez pas encore publié de trajet.'**
  String get noMyTrips;

  /// No description provided for @tripStatus.
  ///
  /// In fr, this message translates to:
  /// **'Statut'**
  String get tripStatus;

  /// No description provided for @tripStatusPublished.
  ///
  /// In fr, this message translates to:
  /// **'Publié'**
  String get tripStatusPublished;

  /// No description provided for @tripStatusCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Annulé'**
  String get tripStatusCancelled;

  /// No description provided for @tripStatusCompleted.
  ///
  /// In fr, this message translates to:
  /// **'Terminé'**
  String get tripStatusCompleted;

  /// No description provided for @tripStatusPaused.
  ///
  /// In fr, this message translates to:
  /// **'En pause'**
  String get tripStatusPaused;

  /// No description provided for @tripStatusDraft.
  ///
  /// In fr, this message translates to:
  /// **'Brouillon'**
  String get tripStatusDraft;

  /// No description provided for @tripStatusUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Statut inconnu'**
  String get tripStatusUnknown;

  /// No description provided for @cancelTrip.
  ///
  /// In fr, this message translates to:
  /// **'Annuler le trajet'**
  String get cancelTrip;

  /// No description provided for @cancelTripConfirmation.
  ///
  /// In fr, this message translates to:
  /// **'Les demandes et réservations en cours seront annulées et les personnes concernées prévenues dans la conversation. Un trajet ne peut plus être annulé après la prise en charge d’un colis.'**
  String get cancelTripConfirmation;

  /// No description provided for @keepTrip.
  ///
  /// In fr, this message translates to:
  /// **'Garder le trajet'**
  String get keepTrip;

  /// No description provided for @tripCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Trajet annulé.'**
  String get tripCancelled;

  /// No description provided for @tripCancelledPeople.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Trajet annulé. Personne n’a été prévenu.} one{Trajet annulé. 1 personne a été prévenue dans la conversation.} other{Trajet annulé. {count} personnes ont été prévenues dans la conversation.}}'**
  String tripCancelledPeople(int count);

  /// No description provided for @tripHasAcceptedBooking.
  ///
  /// In fr, this message translates to:
  /// **'Ce trajet comporte une réservation acceptée et ne peut pas être annulé.'**
  String get tripHasAcceptedBooking;

  /// No description provided for @sentBookings.
  ///
  /// In fr, this message translates to:
  /// **'Envoyées'**
  String get sentBookings;

  /// No description provided for @receivedBookings.
  ///
  /// In fr, this message translates to:
  /// **'Reçues'**
  String get receivedBookings;

  /// No description provided for @noSentBookings.
  ///
  /// In fr, this message translates to:
  /// **'Vous n’avez pas encore envoyé de demande.'**
  String get noSentBookings;

  /// No description provided for @noReceivedBookings.
  ///
  /// In fr, this message translates to:
  /// **'Vous n’avez pas encore reçu de demande.'**
  String get noReceivedBookings;

  /// No description provided for @loadMoreBookings.
  ///
  /// In fr, this message translates to:
  /// **'Voir plus de réservations'**
  String get loadMoreBookings;

  /// No description provided for @noConversations.
  ///
  /// In fr, this message translates to:
  /// **'Aucune conversation pour le moment. Vous pouvez contacter un voyageur depuis le détail d’un trajet.'**
  String get noConversations;

  /// No description provided for @noMessagesYet.
  ///
  /// In fr, this message translates to:
  /// **'Aucun message. Vous pouvez commencer la conversation.'**
  String get noMessagesYet;

  /// No description provided for @conversationTripObsolete.
  ///
  /// In fr, this message translates to:
  /// **'Votre trajet est peut-être obsolète. Veuillez lancer une nouvelle recherche.'**
  String get conversationTripObsolete;

  /// No description provided for @loadMoreConversations.
  ///
  /// In fr, this message translates to:
  /// **'Voir plus de conversations'**
  String get loadMoreConversations;

  /// No description provided for @loadOlderMessages.
  ///
  /// In fr, this message translates to:
  /// **'Charger les messages précédents'**
  String get loadOlderMessages;

  /// No description provided for @messageInputHint.
  ///
  /// In fr, this message translates to:
  /// **'Écrire un message'**
  String get messageInputHint;

  /// No description provided for @messageContactInfoBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Les messages ne peuvent pas contenir de numéro de téléphone, d’adresse e-mail ou de lien.'**
  String get messageContactInfoBlocked;

  /// No description provided for @messageSafetyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Bonnes pratiques de messagerie'**
  String get messageSafetyTitle;

  /// No description provided for @messageSafetyNotice.
  ///
  /// In fr, this message translates to:
  /// **'Pour votre sécurité, gardez vos échanges dans SafarBag. Ne partagez pas votre numéro de téléphone, votre adresse e-mail ni d’URL.'**
  String get messageSafetyNotice;

  /// No description provided for @sendMessage.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer'**
  String get sendMessage;

  /// No description provided for @reportConversation.
  ///
  /// In fr, this message translates to:
  /// **'Signaler la conversation'**
  String get reportConversation;

  /// No description provided for @reportMessage.
  ///
  /// In fr, this message translates to:
  /// **'Signaler ce message'**
  String get reportMessage;

  /// No description provided for @reportReason.
  ///
  /// In fr, this message translates to:
  /// **'Motif obligatoire'**
  String get reportReason;

  /// No description provided for @reportScam.
  ///
  /// In fr, this message translates to:
  /// **'Arnaque ou paiement hors application'**
  String get reportScam;

  /// No description provided for @reportProhibitedItem.
  ///
  /// In fr, this message translates to:
  /// **'Objet interdit'**
  String get reportProhibitedItem;

  /// No description provided for @reportHarassment.
  ///
  /// In fr, this message translates to:
  /// **'Insultes ou harcèlement'**
  String get reportHarassment;

  /// No description provided for @reportOther.
  ///
  /// In fr, this message translates to:
  /// **'Autre'**
  String get reportOther;

  /// No description provided for @reportCommentHint.
  ///
  /// In fr, this message translates to:
  /// **'Commentaire facultatif'**
  String get reportCommentHint;

  /// No description provided for @reportPrivacyNotice.
  ///
  /// In fr, this message translates to:
  /// **'Votre signalement est privé et ne sera pas communiqué à l’autre participant.'**
  String get reportPrivacyNotice;

  /// No description provided for @submitReport.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer le signalement'**
  String get submitReport;

  /// No description provided for @reportSubmitted.
  ///
  /// In fr, this message translates to:
  /// **'Votre signalement a été enregistré en privé.'**
  String get reportSubmitted;

  /// No description provided for @reportDuplicate.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez déjà signalé cette cible.'**
  String get reportDuplicate;

  /// No description provided for @blockTraveler.
  ///
  /// In fr, this message translates to:
  /// **'Bloquer ce voyageur'**
  String get blockTraveler;

  /// No description provided for @blockTravelerConfirmation.
  ///
  /// In fr, this message translates to:
  /// **'Vous ne pourrez plus échanger de messages avec cette personne.'**
  String get blockTravelerConfirmation;

  /// No description provided for @travelerBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Voyageur bloqué. L’envoi de messages est désactivé.'**
  String get travelerBlocked;

  /// No description provided for @conversationBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Cette conversation est bloquée. Vous pouvez lire l’historique, mais pas envoyer de message.'**
  String get conversationBlocked;

  /// No description provided for @bookingSummaryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Récapitulatif de la réservation'**
  String get bookingSummaryTitle;

  /// No description provided for @bookingWeight.
  ///
  /// In fr, this message translates to:
  /// **'Poids à transporter'**
  String get bookingWeight;

  /// No description provided for @modify.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get modify;

  /// No description provided for @forWeight.
  ///
  /// In fr, this message translates to:
  /// **'{amount} pour {weight}'**
  String forWeight(String amount, String weight);

  /// No description provided for @bookingTransport.
  ///
  /// In fr, this message translates to:
  /// **'Transport'**
  String get bookingTransport;

  /// No description provided for @bookingServiceFee.
  ///
  /// In fr, this message translates to:
  /// **'Frais SafarBag ({rate} %)'**
  String bookingServiceFee(String rate);

  /// No description provided for @bookingTotalPrice.
  ///
  /// In fr, this message translates to:
  /// **'Total, frais compris'**
  String get bookingTotalPrice;

  /// No description provided for @bookingNoPayment.
  ///
  /// In fr, this message translates to:
  /// **'Aucun montant débité.'**
  String get bookingNoPayment;

  /// No description provided for @bookingInstantConfirmed.
  ///
  /// In fr, this message translates to:
  /// **'Réservation confirmée. Aucun montant débité.'**
  String get bookingInstantConfirmed;

  /// No description provided for @bookingOptionalMessage.
  ///
  /// In fr, this message translates to:
  /// **'Message au voyageur (facultatif)'**
  String get bookingOptionalMessage;

  /// No description provided for @paymentApplePay.
  ///
  /// In fr, this message translates to:
  /// **'Apple Pay'**
  String get paymentApplePay;

  /// No description provided for @paymentCard.
  ///
  /// In fr, this message translates to:
  /// **'Carte bancaire'**
  String get paymentCard;

  /// No description provided for @paymentPayPal.
  ///
  /// In fr, this message translates to:
  /// **'PayPal'**
  String get paymentPayPal;

  /// No description provided for @requestBooking.
  ///
  /// In fr, this message translates to:
  /// **'Réserver'**
  String get requestBooking;

  /// No description provided for @sendBookingRequest.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer la demande'**
  String get sendBookingRequest;

  /// No description provided for @bookingRequestSent.
  ///
  /// In fr, this message translates to:
  /// **'Demande envoyée, en attente d’acceptation.'**
  String get bookingRequestSent;

  /// No description provided for @bookingRequestFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’envoyer la demande. Vérifiez les informations et réessayez.'**
  String get bookingRequestFailed;

  /// No description provided for @bookingStatus.
  ///
  /// In fr, this message translates to:
  /// **'Statut'**
  String get bookingStatus;

  /// No description provided for @bookingSummary.
  ///
  /// In fr, this message translates to:
  /// **'{weight} · valeur déclarée : {amount}'**
  String bookingSummary(String weight, String amount);

  /// No description provided for @bookingStatusRequested.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get bookingStatusRequested;

  /// No description provided for @bookingStatusAccepted.
  ///
  /// In fr, this message translates to:
  /// **'Acceptée'**
  String get bookingStatusAccepted;

  /// No description provided for @bookingStatusRejected.
  ///
  /// In fr, this message translates to:
  /// **'Refusée'**
  String get bookingStatusRejected;

  /// No description provided for @bookingStatusRefusedAtInspection.
  ///
  /// In fr, this message translates to:
  /// **'Refusée à l’inspection'**
  String get bookingStatusRefusedAtInspection;

  /// No description provided for @bookingStatusExpired.
  ///
  /// In fr, this message translates to:
  /// **'Expirée'**
  String get bookingStatusExpired;

  /// No description provided for @bookingStatusCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Annulée'**
  String get bookingStatusCancelled;

  /// No description provided for @bookingStatusPaid.
  ///
  /// In fr, this message translates to:
  /// **'Payée'**
  String get bookingStatusPaid;

  /// No description provided for @bookingStatusPickedUp.
  ///
  /// In fr, this message translates to:
  /// **'Récupérée'**
  String get bookingStatusPickedUp;

  /// No description provided for @bookingStatusDelivered.
  ///
  /// In fr, this message translates to:
  /// **'Livrée'**
  String get bookingStatusDelivered;

  /// No description provided for @bookingStatusTransferred.
  ///
  /// In fr, this message translates to:
  /// **'Transférée'**
  String get bookingStatusTransferred;

  /// No description provided for @bookingStatusClosed.
  ///
  /// In fr, this message translates to:
  /// **'Clôturée'**
  String get bookingStatusClosed;

  /// No description provided for @bookingStatusDisputed.
  ///
  /// In fr, this message translates to:
  /// **'En litige'**
  String get bookingStatusDisputed;

  /// No description provided for @bookingStatusRefunded.
  ///
  /// In fr, this message translates to:
  /// **'Remboursée'**
  String get bookingStatusRefunded;

  /// No description provided for @recipient.
  ///
  /// In fr, this message translates to:
  /// **'Récepteur'**
  String get recipient;

  /// No description provided for @recipientName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du récepteur'**
  String get recipientName;

  /// No description provided for @recipientPhoneOptional.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone du récepteur (facultatif)'**
  String get recipientPhoneOptional;

  /// No description provided for @invalidEmail.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez une adresse e-mail valide.'**
  String get invalidEmail;

  /// No description provided for @phoneInternationalFormat.
  ///
  /// In fr, this message translates to:
  /// **'Format international, par exemple +33612345678'**
  String get phoneInternationalFormat;

  /// No description provided for @invalidPhone.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un numéro au format international.'**
  String get invalidPhone;

  /// No description provided for @parcelWeightGrams.
  ///
  /// In fr, this message translates to:
  /// **'Poids du colis (grammes)'**
  String get parcelWeightGrams;

  /// No description provided for @invalidBookingWeight.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un poids positif ne dépassant pas {capacity} kg.'**
  String invalidBookingWeight(String capacity);

  /// No description provided for @parcelItems.
  ///
  /// In fr, this message translates to:
  /// **'Contenu du colis'**
  String get parcelItems;

  /// No description provided for @parcelItem.
  ///
  /// In fr, this message translates to:
  /// **'Article'**
  String get parcelItem;

  /// No description provided for @addParcel.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un article'**
  String get addParcel;

  /// No description provided for @removeParcel.
  ///
  /// In fr, this message translates to:
  /// **'Retirer l’article'**
  String get removeParcel;

  /// No description provided for @parcelDescription.
  ///
  /// In fr, this message translates to:
  /// **'Description de l’article'**
  String get parcelDescription;

  /// No description provided for @parcelCategory.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie'**
  String get parcelCategory;

  /// No description provided for @declaredValue.
  ///
  /// In fr, this message translates to:
  /// **'Valeur déclarée'**
  String get declaredValue;

  /// No description provided for @declaredValueLimit.
  ///
  /// In fr, this message translates to:
  /// **'La valeur déclarée totale ne peut pas dépasser 300 €.'**
  String get declaredValueLimit;

  /// No description provided for @prohibitedCategoriesNotice.
  ///
  /// In fr, this message translates to:
  /// **'Les liquides dangereux, médicaments, espèces, tabac, alcool, denrées périssables, armes, stupéfiants, contrefaçons et courriers scellés sont interdits. Les batteries sont interdites en soute.'**
  String get prohibitedCategoriesNotice;

  /// No description provided for @categoryClothing.
  ///
  /// In fr, this message translates to:
  /// **'Vêtements'**
  String get categoryClothing;

  /// No description provided for @categoryBooks.
  ///
  /// In fr, this message translates to:
  /// **'Livres'**
  String get categoryBooks;

  /// No description provided for @categoryElectronics.
  ///
  /// In fr, this message translates to:
  /// **'Électronique'**
  String get categoryElectronics;

  /// No description provided for @categoryToys.
  ///
  /// In fr, this message translates to:
  /// **'Jouets'**
  String get categoryToys;

  /// No description provided for @categoryPersonalEffects.
  ///
  /// In fr, this message translates to:
  /// **'Effets personnels'**
  String get categoryPersonalEffects;

  /// No description provided for @categoryBatteries.
  ///
  /// In fr, this message translates to:
  /// **'Batteries (cabine uniquement)'**
  String get categoryBatteries;

  /// No description provided for @categoryOther.
  ///
  /// In fr, this message translates to:
  /// **'Autre'**
  String get categoryOther;

  /// No description provided for @acceptBooking.
  ///
  /// In fr, this message translates to:
  /// **'Accepter'**
  String get acceptBooking;

  /// No description provided for @rejectBooking.
  ///
  /// In fr, this message translates to:
  /// **'Refuser'**
  String get rejectBooking;

  /// No description provided for @cancelBooking.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancelBooking;

  /// No description provided for @rejectBookingConfirmation.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer le refus de cette demande ?'**
  String get rejectBookingConfirmation;

  /// No description provided for @cancelBookingConfirmation.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer l’annulation de cette réservation ? Les kilos seront restitués si elle avait été acceptée.'**
  String get cancelBookingConfirmation;

  /// No description provided for @keepBooking.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get keepBooking;

  /// No description provided for @bookingUpdated.
  ///
  /// In fr, this message translates to:
  /// **'Réservation mise à jour.'**
  String get bookingUpdated;

  /// No description provided for @bookingActionConflict.
  ///
  /// In fr, this message translates to:
  /// **'Cette réservation a changé ou ne peut plus être modifiée. Actualisez la liste.'**
  String get bookingActionConflict;

  /// No description provided for @recipientEmailLabel.
  ///
  /// In fr, this message translates to:
  /// **'E-mail du récepteur'**
  String get recipientEmailLabel;

  /// No description provided for @recipientEmailRequired.
  ///
  /// In fr, this message translates to:
  /// **'L’adresse e-mail du récepteur est obligatoire pour lui envoyer le code de livraison.'**
  String get recipientEmailRequired;

  /// No description provided for @confirmPickup.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer la prise en charge'**
  String get confirmPickup;

  /// No description provided for @refuseAtInspection.
  ///
  /// In fr, this message translates to:
  /// **'Refuser à l’inspection'**
  String get refuseAtInspection;

  /// No description provided for @refusalReason.
  ///
  /// In fr, this message translates to:
  /// **'Motif du refus'**
  String get refusalReason;

  /// No description provided for @inspectionRefusalSaved.
  ///
  /// In fr, this message translates to:
  /// **'Colis refusé à l’inspection. Les kilos ont été restitués.'**
  String get inspectionRefusalSaved;

  /// No description provided for @confirmPickupAfterInspection.
  ///
  /// In fr, this message translates to:
  /// **'Confirmez uniquement après avoir inspecté le colis. Un code à 6 chiffres sera envoyé au récepteur. Après la prise en charge, l’annulation simple est impossible.'**
  String get confirmPickupAfterInspection;

  /// No description provided for @pickupConfirmed.
  ///
  /// In fr, this message translates to:
  /// **'Prise en charge confirmée. Le code a été envoyé au récepteur.'**
  String get pickupConfirmed;

  /// No description provided for @pickupRequiresRecipientEmail.
  ///
  /// In fr, this message translates to:
  /// **'Une adresse e-mail du récepteur est nécessaire pour confirmer la prise en charge.'**
  String get pickupRequiresRecipientEmail;

  /// No description provided for @deliveryCodeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Code à 6 chiffres du récepteur'**
  String get deliveryCodeLabel;

  /// No description provided for @verifyDeliveryCode.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer la livraison'**
  String get verifyDeliveryCode;

  /// No description provided for @deliveryConfirmed.
  ///
  /// In fr, this message translates to:
  /// **'Livraison confirmée.'**
  String get deliveryConfirmed;

  /// No description provided for @deliveryCodeInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Code incorrect. Chaque erreur compte dans la limite de 15 tentatives.'**
  String get deliveryCodeInvalid;

  /// No description provided for @sendNewDeliveryCode.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer un nouveau code'**
  String get sendNewDeliveryCode;

  /// No description provided for @resendDeliveryCodeConfirmation.
  ///
  /// In fr, this message translates to:
  /// **'Un nouveau code sera envoyé au récepteur et invalidera l’ancien.'**
  String get resendDeliveryCodeConfirmation;

  /// No description provided for @deliveryCodeSent.
  ///
  /// In fr, this message translates to:
  /// **'Un nouveau code a été envoyé au récepteur.'**
  String get deliveryCodeSent;

  /// No description provided for @deliveryAttemptsExhausted.
  ///
  /// In fr, this message translates to:
  /// **'Les 15 tentatives de cette réservation sont épuisées. Ouvrez un litige pour continuer.'**
  String get deliveryAttemptsExhausted;

  /// No description provided for @deliverySendsExhausted.
  ///
  /// In fr, this message translates to:
  /// **'La limite de 10 envois pour cette réservation est atteinte.'**
  String get deliverySendsExhausted;

  /// No description provided for @deliveryActionLimitReached.
  ///
  /// In fr, this message translates to:
  /// **'Limite atteinte : vérifiez les tentatives ou les envois, ou ouvrez un litige.'**
  String get deliveryActionLimitReached;

  /// No description provided for @deliveryEmailFailed.
  ///
  /// In fr, this message translates to:
  /// **'L’e-mail n’a pas pu être envoyé. La prise en charge reste enregistrée ; réessayez d’envoyer le code.'**
  String get deliveryEmailFailed;

  /// No description provided for @openDispute.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir un litige'**
  String get openDispute;

  /// No description provided for @disputeReason.
  ///
  /// In fr, this message translates to:
  /// **'Motif du litige'**
  String get disputeReason;

  /// No description provided for @disputeOpened.
  ///
  /// In fr, this message translates to:
  /// **'Le litige a été ouvert.'**
  String get disputeOpened;

  /// No description provided for @profileAboutYou.
  ///
  /// In fr, this message translates to:
  /// **'À propos de vous'**
  String get profileAboutYou;

  /// No description provided for @profileAccount.
  ///
  /// In fr, this message translates to:
  /// **'Compte'**
  String get profileAccount;

  /// No description provided for @profileVerified.
  ///
  /// In fr, this message translates to:
  /// **'Profil vérifié'**
  String get profileVerified;

  /// No description provided for @profileNotVerified.
  ///
  /// In fr, this message translates to:
  /// **'Profil non vérifié'**
  String get profileNotVerified;

  /// No description provided for @savingsToDate.
  ///
  /// In fr, this message translates to:
  /// **'Économies jusqu’ici'**
  String get savingsToDate;

  /// No description provided for @savingsUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Bientôt disponible'**
  String get savingsUnavailable;

  /// No description provided for @personalInformation.
  ///
  /// In fr, this message translates to:
  /// **'Informations personnelles'**
  String get personalInformation;

  /// No description provided for @editPersonalInformation.
  ///
  /// In fr, this message translates to:
  /// **'Modifier les informations personnelles'**
  String get editPersonalInformation;

  /// No description provided for @editProfilePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la photo de profil'**
  String get editProfilePhoto;

  /// No description provided for @verification.
  ///
  /// In fr, this message translates to:
  /// **'Vérification'**
  String get verification;

  /// No description provided for @verificationVerified.
  ///
  /// In fr, this message translates to:
  /// **'Vérifié'**
  String get verificationVerified;

  /// No description provided for @verificationUnverified.
  ///
  /// In fr, this message translates to:
  /// **'Non vérifié'**
  String get verificationUnverified;

  /// No description provided for @identityPending.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get identityPending;

  /// No description provided for @identityRejected.
  ///
  /// In fr, this message translates to:
  /// **'Refusée'**
  String get identityRejected;

  /// No description provided for @identityPendingHelp.
  ///
  /// In fr, this message translates to:
  /// **'Votre demande est en cours de traitement.'**
  String get identityPendingHelp;

  /// No description provided for @identityRequest.
  ///
  /// In fr, this message translates to:
  /// **'Demander la vérification'**
  String get identityRequest;

  /// No description provided for @identityRequestHelp.
  ///
  /// In fr, this message translates to:
  /// **'La vérification se fait manuellement, hors de l’application. Aucun document d’identité n’est envoyé ni stocké ici.'**
  String get identityRequestHelp;

  /// No description provided for @identityRequestFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’envoyer la demande. Vérifiez votre connexion et réessayez.'**
  String get identityRequestFailed;

  /// No description provided for @shortDescription.
  ///
  /// In fr, this message translates to:
  /// **'Courte description'**
  String get shortDescription;

  /// No description provided for @noDescription.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez quelques mots pour vous présenter.'**
  String get noDescription;

  /// No description provided for @nameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom affiché'**
  String get nameLabel;

  /// No description provided for @phoneLabel.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get phoneLabel;

  /// No description provided for @postalAddress.
  ///
  /// In fr, this message translates to:
  /// **'Adresse postale'**
  String get postalAddress;

  /// No description provided for @save.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get save;

  /// No description provided for @profileUpdated.
  ///
  /// In fr, this message translates to:
  /// **'Vos informations ont été enregistrées.'**
  String get profileUpdated;

  /// No description provided for @profileUpdateFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’enregistrer vos informations.'**
  String get profileUpdateFailed;

  /// No description provided for @photoRequirements.
  ///
  /// In fr, this message translates to:
  /// **'JPEG ou PNG, 5 Mo maximum. La photo est recadrée au format carré 512 × 512 et réencodée sans métadonnées.'**
  String get photoRequirements;

  /// No description provided for @choosePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une photo'**
  String get choosePhoto;

  /// No description provided for @removePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la photo'**
  String get removePhoto;

  /// No description provided for @photoTooLarge.
  ///
  /// In fr, this message translates to:
  /// **'La photo ne doit pas dépasser 5 Mo.'**
  String get photoTooLarge;

  /// No description provided for @photoInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez une image JPEG ou PNG valide (dimensions maximales : 4096 × 4096).'**
  String get photoInvalid;

  /// No description provided for @photoUpdated.
  ///
  /// In fr, this message translates to:
  /// **'La photo de profil a été mise à jour.'**
  String get photoUpdated;

  /// No description provided for @photoRemoved.
  ///
  /// In fr, this message translates to:
  /// **'La photo de profil a été supprimée.'**
  String get photoRemoved;

  /// No description provided for @communicationPreferences.
  ///
  /// In fr, this message translates to:
  /// **'Préférences de communication'**
  String get communicationPreferences;

  /// No description provided for @productUpdates.
  ///
  /// In fr, this message translates to:
  /// **'Actualités et nouveautés du produit'**
  String get productUpdates;

  /// No description provided for @promotionalEmails.
  ///
  /// In fr, this message translates to:
  /// **'Offres et communications promotionnelles'**
  String get promotionalEmails;

  /// No description provided for @transactionalEmailNote.
  ///
  /// In fr, this message translates to:
  /// **'Ces choix ne désactivent pas les e-mails nécessaires aux connexions et aux réservations.'**
  String get transactionalEmailNote;

  /// No description provided for @theme.
  ///
  /// In fr, this message translates to:
  /// **'Thème'**
  String get theme;

  /// No description provided for @themeLight.
  ///
  /// In fr, this message translates to:
  /// **'Clair'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In fr, this message translates to:
  /// **'Sombre'**
  String get themeDark;

  /// No description provided for @themeSystem.
  ///
  /// In fr, this message translates to:
  /// **'Système'**
  String get themeSystem;

  /// No description provided for @reviews.
  ///
  /// In fr, this message translates to:
  /// **'Avis'**
  String get reviews;

  /// No description provided for @reviewsReceived.
  ///
  /// In fr, this message translates to:
  /// **'Avis reçus'**
  String get reviewsReceived;

  /// No description provided for @reviewsGiven.
  ///
  /// In fr, this message translates to:
  /// **'Avis donnés'**
  String get reviewsGiven;

  /// No description provided for @noReviewsYet.
  ///
  /// In fr, this message translates to:
  /// **'Aucun avis pour le moment.'**
  String get noReviewsYet;

  /// No description provided for @reviewBooking.
  ///
  /// In fr, this message translates to:
  /// **'Noter cette réservation'**
  String get reviewBooking;

  /// No description provided for @reviewRating.
  ///
  /// In fr, this message translates to:
  /// **'Votre note'**
  String get reviewRating;

  /// No description provided for @reviewComment.
  ///
  /// In fr, this message translates to:
  /// **'Commentaire facultatif'**
  String get reviewComment;

  /// No description provided for @reviewCommentHint.
  ///
  /// In fr, this message translates to:
  /// **'Décrivez votre expérience sans partager d’informations sensibles.'**
  String get reviewCommentHint;

  /// No description provided for @submitReview.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer mon avis'**
  String get submitReview;

  /// No description provided for @reviewAlreadySubmitted.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez déjà noté cette réservation. Un avis ne peut pas être modifié.'**
  String get reviewAlreadySubmitted;

  /// No description provided for @reviewPeriodEnded.
  ///
  /// In fr, this message translates to:
  /// **'La période de notation de 14 jours est terminée ou la réservation n’est pas livrée.'**
  String get reviewPeriodEnded;

  /// No description provided for @reviewPending.
  ///
  /// In fr, this message translates to:
  /// **'En attente de l’avis de l’autre participant ou de la fin du délai de 14 jours.'**
  String get reviewPending;

  /// No description provided for @reviewPublished.
  ///
  /// In fr, this message translates to:
  /// **'Avis publié'**
  String get reviewPublished;

  /// No description provided for @reviewRemoved.
  ///
  /// In fr, this message translates to:
  /// **'Avis retiré par l’administration'**
  String get reviewRemoved;

  /// No description provided for @reportReview.
  ///
  /// In fr, this message translates to:
  /// **'Signaler cet avis'**
  String get reportReview;

  /// No description provided for @reviewReportReason.
  ///
  /// In fr, this message translates to:
  /// **'Motif du signalement'**
  String get reviewReportReason;

  /// No description provided for @submitReviewReport.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer le signalement'**
  String get submitReviewReport;

  /// No description provided for @reviewReportSent.
  ///
  /// In fr, this message translates to:
  /// **'Signalement envoyé à l’administration.'**
  String get reviewReportSent;

  /// No description provided for @help.
  ///
  /// In fr, this message translates to:
  /// **'Aide'**
  String get help;

  /// No description provided for @payoutMethod.
  ///
  /// In fr, this message translates to:
  /// **'Mode de virement'**
  String get payoutMethod;

  /// No description provided for @payoutStatusNotStarted.
  ///
  /// In fr, this message translates to:
  /// **'À configurer'**
  String get payoutStatusNotStarted;

  /// No description provided for @payoutStatusPending.
  ///
  /// In fr, this message translates to:
  /// **'Vérification en cours'**
  String get payoutStatusPending;

  /// No description provided for @payoutStatusActionRequired.
  ///
  /// In fr, this message translates to:
  /// **'Informations requises'**
  String get payoutStatusActionRequired;

  /// No description provided for @payoutStatusActive.
  ///
  /// In fr, this message translates to:
  /// **'Actif'**
  String get payoutStatusActive;

  /// No description provided for @payoutStatusClosed.
  ///
  /// In fr, this message translates to:
  /// **'Compte fermé'**
  String get payoutStatusClosed;

  /// No description provided for @payoutStatusUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Statut indisponible'**
  String get payoutStatusUnavailable;

  /// No description provided for @payoutCountryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Pays du compte de virement'**
  String get payoutCountryTitle;

  /// No description provided for @payoutCountryLabel.
  ///
  /// In fr, this message translates to:
  /// **'Pays'**
  String get payoutCountryLabel;

  /// No description provided for @payoutContinue.
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get payoutContinue;

  /// No description provided for @payoutSetupFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de configurer le virement. Réessayez.'**
  String get payoutSetupFailed;

  /// No description provided for @transfersReceived.
  ///
  /// In fr, this message translates to:
  /// **'Virements reçus'**
  String get transfersReceived;

  /// No description provided for @paymentMethod.
  ///
  /// In fr, this message translates to:
  /// **'Mode de paiement'**
  String get paymentMethod;

  /// No description provided for @paymentsAndRefunds.
  ///
  /// In fr, this message translates to:
  /// **'Paiements et remboursements'**
  String get paymentsAndRefunds;

  /// No description provided for @comingSoon.
  ///
  /// In fr, this message translates to:
  /// **'Bientôt disponible'**
  String get comingSoon;

  /// No description provided for @terms.
  ///
  /// In fr, this message translates to:
  /// **'Conditions générales'**
  String get terms;

  /// No description provided for @dataProtection.
  ///
  /// In fr, this message translates to:
  /// **'Protection des données'**
  String get dataProtection;

  /// No description provided for @closeMyAccount.
  ///
  /// In fr, this message translates to:
  /// **'Fermer mon compte'**
  String get closeMyAccount;

  /// No description provided for @closeAccountTitle.
  ///
  /// In fr, this message translates to:
  /// **'Fermer votre compte ?'**
  String get closeAccountTitle;

  /// No description provided for @closeAccountWarning.
  ///
  /// In fr, this message translates to:
  /// **'La fermeture est définitive. Les données personnelles seront supprimées ou anonymisées. Les trajets et réservations seront conservés sous forme anonymisée. La fermeture est refusée tant qu’une réservation est acceptée, payée, prise en charge ou en litige.'**
  String get closeAccountWarning;

  /// No description provided for @cancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancel;

  /// No description provided for @accountClosed.
  ///
  /// In fr, this message translates to:
  /// **'Votre compte a été fermé.'**
  String get accountClosed;

  /// No description provided for @accountClosedLocalDataError.
  ///
  /// In fr, this message translates to:
  /// **'Compte fermé, mais l’historique local n’a pas pu être effacé.'**
  String get accountClosedLocalDataError;

  /// No description provided for @closeAccountBlocked.
  ///
  /// In fr, this message translates to:
  /// **'Terminez ou résolvez vos réservations en cours avant de fermer le compte.'**
  String get closeAccountBlocked;

  /// No description provided for @closeAccountFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de fermer le compte. Réessayez.'**
  String get closeAccountFailed;

  /// No description provided for @helpBody.
  ///
  /// In fr, this message translates to:
  /// **'Pour toute question sur une réservation, utilisez la conversation liée à celle-ci. N’envoyez jamais de code de livraison ou d’informations de paiement dans un message.'**
  String get helpBody;

  /// No description provided for @termsBody.
  ///
  /// In fr, this message translates to:
  /// **'Le document contractuel complet doit être validé et publié avant le lancement du service. Le parcours de réservation ne collecte actuellement aucun paiement.'**
  String get termsBody;

  /// No description provided for @privacyPolicyBody.
  ///
  /// In fr, this message translates to:
  /// **'SafarBag utilise les données nécessaires au profil, aux trajets, aux réservations et à la sécurité. Les photos JPEG/PNG sont réencodées en carré 512 × 512 et leurs métadonnées sont supprimées. À la fermeture du compte, les identifiants sont effacés ou anonymisés ; les trajets, réservations, statuts et montants sont conservés sous forme anonymisée, les textes libres identifiants sont neutralisés et les contacts des récepteurs sont supprimés. Les litiges ouverts et les signalements non traités ne sont pas purgés. Après clôture du litige ou traitement du signalement, ils sont purgés après 365 jours (durée configurable par l’exploitant). La politique juridique complète doit être validée avant lancement.'**
  String get privacyPolicyBody;

  /// No description provided for @searchByWeight.
  ///
  /// In fr, this message translates to:
  /// **'Au poids'**
  String get searchByWeight;

  /// No description provided for @searchFullBag.
  ///
  /// In fr, this message translates to:
  /// **'Bagage complet'**
  String get searchFullBag;

  /// No description provided for @searchWhatToSend.
  ///
  /// In fr, this message translates to:
  /// **'Que voulez-vous envoyer ?'**
  String get searchWhatToSend;

  /// No description provided for @luggageNothing.
  ///
  /// In fr, this message translates to:
  /// **'Rien'**
  String get luggageNothing;

  /// No description provided for @luggagePerKilo.
  ///
  /// In fr, this message translates to:
  /// **'Au kilo'**
  String get luggagePerKilo;

  /// No description provided for @luggageComplete.
  ///
  /// In fr, this message translates to:
  /// **'Complet'**
  String get luggageComplete;

  /// No description provided for @luggageSelectionRequired.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez au moins un bagage à envoyer.'**
  String get luggageSelectionRequired;

  /// No description provided for @modifyLuggageSearch.
  ///
  /// In fr, this message translates to:
  /// **'Modifier les bagages'**
  String get modifyLuggageSearch;

  /// No description provided for @confirmLuggageSelection.
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get confirmLuggageSelection;

  /// No description provided for @bookingPriceChanged.
  ///
  /// In fr, this message translates to:
  /// **'Le prix a changé. Le nouveau montant est de {amount}. Voulez-vous continuer ?'**
  String bookingPriceChanged(String amount);

  /// No description provided for @luggageSelectionSummary.
  ///
  /// In fr, this message translates to:
  /// **'{selection}'**
  String luggageSelectionSummary(String selection);

  /// No description provided for @searchWeightKg.
  ///
  /// In fr, this message translates to:
  /// **'Poids souhaité (kg)'**
  String get searchWeightKg;

  /// No description provided for @chooseFullBagTypes.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez un ou plusieurs types de bagage'**
  String get chooseFullBagTypes;

  /// No description provided for @selectBagType.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez au moins un type de bagage.'**
  String get selectBagType;

  /// No description provided for @searchWeightSummary.
  ///
  /// In fr, this message translates to:
  /// **'Au poids : {weight} {unit}'**
  String searchWeightSummary(String weight, String unit);

  /// No description provided for @searchFullBagSummary.
  ///
  /// In fr, this message translates to:
  /// **'Bagage complet : {types}'**
  String searchFullBagSummary(String types);

  /// No description provided for @viewMore.
  ///
  /// In fr, this message translates to:
  /// **'Voir plus'**
  String get viewMore;

  /// No description provided for @editTrip.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le trajet'**
  String get editTrip;

  /// No description provided for @saveChanges.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get saveChanges;

  /// No description provided for @tripItinerarySection.
  ///
  /// In fr, this message translates to:
  /// **'Itinéraire'**
  String get tripItinerarySection;

  /// No description provided for @tripDateAndTimesSection.
  ///
  /// In fr, this message translates to:
  /// **'Date et heures'**
  String get tripDateAndTimesSection;

  /// No description provided for @addLuggageOption.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une option de bagage'**
  String get addLuggageOption;

  /// No description provided for @activeBookingsLockOption.
  ///
  /// In fr, this message translates to:
  /// **'Cette option est engagée et ne peut pas être retirée.'**
  String get activeBookingsLockOption;

  /// No description provided for @tripLockedFieldsExplanation.
  ///
  /// In fr, this message translates to:
  /// **'Des demandes ou réservations existent : les villes, la date, les heures et le vol sont verrouillés. Vous pouvez ajouter une option ou augmenter la capacité disponible. Les prix des réservations existantes ne changent pas.'**
  String get tripLockedFieldsExplanation;

  /// No description provided for @capacityCannotDecrease.
  ///
  /// In fr, this message translates to:
  /// **'La capacité ne peut pas être inférieure à {minimum} kg tant que cette option est engagée.'**
  String capacityCannotDecrease(String minimum);

  /// No description provided for @unsavedTripChangesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifications non enregistrées'**
  String get unsavedTripChangesTitle;

  /// No description provided for @unsavedTripChangesMessage.
  ///
  /// In fr, this message translates to:
  /// **'Quitter sans enregistrer vos modifications ?'**
  String get unsavedTripChangesMessage;

  /// No description provided for @discardChanges.
  ///
  /// In fr, this message translates to:
  /// **'Quitter sans enregistrer'**
  String get discardChanges;

  /// No description provided for @tripUpdated.
  ///
  /// In fr, this message translates to:
  /// **'Trajet modifié.'**
  String get tripUpdated;

  /// No description provided for @tripUpdateFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’enregistrer les modifications du trajet.'**
  String get tripUpdateFailed;

  /// No description provided for @tripUpdateConflict.
  ///
  /// In fr, this message translates to:
  /// **'Une demande ou une réservation empêche cette modification.'**
  String get tripUpdateConflict;

  /// No description provided for @tripRequestsAndBookings.
  ///
  /// In fr, this message translates to:
  /// **'Demandes et réservations'**
  String get tripRequestsAndBookings;

  /// No description provided for @completeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Complet'**
  String get completeLabel;

  /// No description provided for @luggageOptionAvailable.
  ///
  /// In fr, this message translates to:
  /// **'Disponible'**
  String get luggageOptionAvailable;

  /// No description provided for @cancelMyBooking.
  ///
  /// In fr, this message translates to:
  /// **'Annuler ma réservation'**
  String get cancelMyBooking;

  /// No description provided for @tripCannotCancelPickedUp.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’annuler ce trajet : un colis a déjà été pris en charge.'**
  String get tripCannotCancelPickedUp;

  /// No description provided for @tripCancellationPeople.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucune personne ne sera concernée.} one{1 personne sera prévenue dans la conversation.} other{{count} personnes seront prévenues dans la conversation.}}'**
  String tripCancellationPeople(int count);

  /// No description provided for @arrivalMustFollowDeparture.
  ///
  /// In fr, this message translates to:
  /// **'L’heure d’arrivée doit suivre l’heure de départ.'**
  String get arrivalMustFollowDeparture;

  /// No description provided for @confirm.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer'**
  String get confirm;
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
      <String>['ar', 'en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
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
