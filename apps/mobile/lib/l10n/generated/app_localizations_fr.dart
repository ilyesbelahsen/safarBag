// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'SafarBag';

  @override
  String get pushNotificationsTitle => 'Notifications sur cet appareil';

  @override
  String get pushNotificationsDescription =>
      'Activez les alertes pour vos messages et réservations. Les aperçus restent privés sur l’écran verrouillé.';

  @override
  String get pushSetupUnavailable =>
      'La configuration Firebase des notifications est indisponible.';

  @override
  String get pushMessages => 'Nouveaux messages';

  @override
  String get pushBookingUpdates => 'Demandes et réservations';

  @override
  String get pushPrivatePreviewNote =>
      'Les notifications n’affichent ni le texte des messages ni les détails personnels sur l’écran verrouillé.';

  @override
  String get pushPermissionDenied =>
      'Autorisez les notifications dans les réglages de l’appareil.';

  @override
  String get pushNotificationUpdateFailed =>
      'Impossible de mettre à jour les notifications. Réessayez.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get navSearch => 'Rechercher';

  @override
  String get navPublish => 'Publier';

  @override
  String get navMessages => 'Messages';

  @override
  String get inboxTitle => 'Boîte de réception';

  @override
  String get loginTitle => 'Connectez-vous par e-mail';

  @override
  String get close => 'Fermer';

  @override
  String get loginDescription =>
      'Connectez-vous avec votre adresse e-mail et votre mot de passe.';

  @override
  String get emailLabel => 'Adresse e-mail';

  @override
  String get emailRequired => 'Saisissez une adresse e-mail valide.';

  @override
  String get sendCode => 'Envoyer le code';

  @override
  String codeSent(String email) {
    return 'Un code de connexion a été envoyé à $email.';
  }

  @override
  String get codeLabel => 'Code à 6 chiffres';

  @override
  String get verifyCode => 'Se connecter';

  @override
  String get changeEmail => 'Modifier l’adresse e-mail';

  @override
  String get authContinueWithEmail => 'Continuer avec une adresse e-mail';

  @override
  String get authNotMember => 'Pas encore membre ? Inscription';

  @override
  String get authBack => 'Retour';

  @override
  String get authNext => 'Continuer';

  @override
  String get authPasswordTitle => 'Mot de passe';

  @override
  String get authPassword => 'Mot de passe';

  @override
  String get authForgotPassword => 'Mot de passe oublié';

  @override
  String get authRegistrationTitle => 'Créer un compte';

  @override
  String authRegistrationProgress(int current, int total) {
    return 'Étape $current sur $total';
  }

  @override
  String authRegistrationCodeSent(String email) {
    return 'Un code de vérification a été envoyé à $email.';
  }

  @override
  String get authVerifyEmail => 'Vérifier l’adresse';

  @override
  String get authRequestCode => 'Envoyer le code';

  @override
  String get authNameTitle => 'Comment vous appelez-vous ?';

  @override
  String get authFirstName => 'Prénom';

  @override
  String get authLastName => 'Nom';

  @override
  String get authBirthDateTitle => 'Quelle est votre date de naissance ?';

  @override
  String get authBirthDate => 'Date de naissance (AAAA-MM-JJ)';

  @override
  String get authInvalidBirthDate => 'Saisissez une date de naissance valide.';

  @override
  String get authMinimumAge => 'Vous devez avoir au moins 18 ans.';

  @override
  String get authSalutationTitle => 'Comment souhaitez-vous être appelé(e) ?';

  @override
  String get authSalutation => 'Civilité';

  @override
  String get authMadame => 'Madame';

  @override
  String get authMonsieur => 'Monsieur';

  @override
  String get authPreferNotToSay => 'Je préfère ne pas le dire';

  @override
  String get authPasswordRules =>
      'Le mot de passe doit contenir au moins 10 caractères.';

  @override
  String get authPhoneTitle => 'Quel est votre numéro de téléphone ?';

  @override
  String get authPhone => 'Numéro de téléphone avec indicatif';

  @override
  String get authInvalidPhone =>
      'Saisissez un numéro international valide, par exemple +33612345678.';

  @override
  String get authPhoneUnverified => 'Ce numéro reste non vérifié.';

  @override
  String get authRegister => 'Créer mon compte';

  @override
  String get authInvalidCredentials =>
      'L’adresse e-mail ou le mot de passe est incorrect.';

  @override
  String get authResetPassword => 'Mot de passe';

  @override
  String get authResetTitle => 'Réinitialiser le mot de passe';

  @override
  String get authResetRequest =>
      'Si cette adresse peut recevoir des e-mails, un code lui sera envoyé.';

  @override
  String authResetCodeSent(String email) {
    return 'Si cette adresse peut recevoir des e-mails, un code a été envoyé à $email.';
  }

  @override
  String get authResetCode => 'Code à 6 chiffres';

  @override
  String get authNewPassword => 'Nouveau mot de passe';

  @override
  String get authResetSubmit => 'Enregistrer le mot de passe';

  @override
  String get authResetSuccess =>
      'Votre mot de passe a été mis à jour. Vous pouvez vous connecter.';

  @override
  String get searchTitle => 'Où souhaitez-vous aller ?';

  @override
  String get departureCity => 'Ville de départ';

  @override
  String get arrivalCity => 'Ville d’arrivée';

  @override
  String get citySearchHint => 'Rechercher une ville';

  @override
  String get citySearchPrompt => 'Saisissez une ville ou un pays.';

  @override
  String get citySearchNoResults => 'Aucune ville trouvée.';

  @override
  String get selectCity => 'Choisir une ville';

  @override
  String get geoNamesAttribution =>
      'Données géographiques : GeoNames (geonames.org).';

  @override
  String get chooseTravelDate => 'Choisir une date';

  @override
  String get selectDate => 'Choisir';

  @override
  String get travelDate => 'Date du voyage';

  @override
  String get anyDate => 'Toutes les dates';

  @override
  String get weightGrams => 'Poids souhaité (g)';

  @override
  String get searchTrips => 'Rechercher des trajets';

  @override
  String get recentSearchesTitle => 'Recherches récentes';

  @override
  String get clearRecentSearches => 'Tout effacer';

  @override
  String get removeRecentSearch => 'Supprimer cette recherche';

  @override
  String get recentSearchLoadFailed =>
      'Impossible de charger l’historique des recherches.';

  @override
  String get recentSearchSaveFailed =>
      'Impossible d’enregistrer l’historique. La recherche continue.';

  @override
  String get anyWeight => 'Tous les poids';

  @override
  String get kilogramsUnit => 'kg';

  @override
  String recentSearchDetails(String date, String weight) {
    return 'Date : $date · Poids : $weight';
  }

  @override
  String get requiredField => 'Ce champ est obligatoire.';

  @override
  String get invalidWeight => 'Saisissez un poids positif en grammes.';

  @override
  String get searchResults => 'Trajets disponibles';

  @override
  String get noTrips => 'Aucun trajet trouvé';

  @override
  String get noTripsDescription =>
      'Essayez d’autres villes, une autre date ou un poids différent.';

  @override
  String tripDate(String date) {
    return 'Départ le $date';
  }

  @override
  String searchSummary(
    String origin,
    String destination,
    String date,
    String weight,
  ) {
    return '$origin → $destination · $date · $weight';
  }

  @override
  String tripCountFound(String count) {
    return '$count trajets trouvés';
  }

  @override
  String get today => 'Aujourd’hui';

  @override
  String get tomorrow => 'Demain';

  @override
  String remainingCapacity(String weight) {
    return '$weight disponibles';
  }

  @override
  String pricePerKg(String price) {
    return 'Prix : $price / kg';
  }

  @override
  String get holdLuggage => 'Soute';

  @override
  String get cabinLuggage => 'Cabine';

  @override
  String get backpackLuggage => 'Sac à dos';

  @override
  String get fullLuggageOption => 'Bagage complet';

  @override
  String get perKiloLuggageOption => 'Au kilo';

  @override
  String get enableLuggageOption => 'Proposer cette option';

  @override
  String get enableAtLeastOneLuggageOption =>
      'Activez au moins une option de bagage.';

  @override
  String get maxBagWeightKg => 'Poids maximal autorisé (kg)';

  @override
  String get availableBagWeightKg => 'Kilos disponibles (kg)';

  @override
  String maxWeightSummary(String weight) {
    return 'Max. $weight kg';
  }

  @override
  String remainingWeightSummary(String weight) {
    return '$weight kg disponibles';
  }

  @override
  String get fullBagPrice => 'Prix du bagage entier';

  @override
  String get bookingLuggageOption => 'Choisissez une option de bagage';

  @override
  String get reserveBooking => 'Réserver';

  @override
  String get luggageOptionUnavailable => 'Cette option n’est plus disponible.';

  @override
  String get luggageOptionReserved => 'Réservée';

  @override
  String get bookingQuoteUnavailable =>
      'Impossible de calculer le prix. Vérifiez votre connexion et réessayez.';

  @override
  String fromPrice(String price) {
    return 'Dès $price';
  }

  @override
  String get tripDetails => 'Détail du trajet';

  @override
  String get notSpecified => 'Non précisée';

  @override
  String get notProvided => 'Non renseigné';

  @override
  String get arrivalDate => 'Date d’arrivée';

  @override
  String get arrivalTime => 'Heure d’arrivée';

  @override
  String get arrivalDateBeforeDeparture =>
      'La date d’arrivée ne peut pas précéder celle du départ.';

  @override
  String get tripTimesRequired =>
      'Sélectionnez une heure de départ et une heure d’arrivée.';

  @override
  String get contactTraveler => 'Contacter';

  @override
  String get cannotContactYourself =>
      'Vous ne pouvez pas vous contacter vous-même.';

  @override
  String get contactUnavailable =>
      'Contact indisponible. Le trajet n’est plus accessible ou un blocage empêche cet échange.';

  @override
  String get publicTravelerProfile => 'Profil du voyageur';

  @override
  String get travelerNameUnavailable => 'Voyageur';

  @override
  String get newTraveler => 'Nouveau';

  @override
  String travelerRating(String rating, String count) {
    return '$rating/5 - $count avis';
  }

  @override
  String reviewCount(String count) {
    return '$count avis';
  }

  @override
  String get publicAverageRatingTitle => 'Note moyenne sur 5';

  @override
  String get publicNoRating => 'Aucune note';

  @override
  String get reviewRatingExcellent => 'Excellent';

  @override
  String get reviewRatingGood => 'Bien';

  @override
  String get reviewRatingCorrect => 'Correct';

  @override
  String get reviewRatingDisappointing => 'Décevant';

  @override
  String get reviewRatingVeryDisappointing => 'Très décevant';

  @override
  String publicProfileAge(int age) {
    return '$age ans';
  }

  @override
  String publicProfileMemberSince(String date) {
    return 'Membre depuis $date';
  }

  @override
  String publicProfileVerifiedTitle(String name) {
    return '$name a un profil vérifié';
  }

  @override
  String publicProfileUnverifiedTitle(String name) {
    return 'Le profil de $name n’est pas encore vérifié';
  }

  @override
  String publicProfileMeet(String name) {
    return 'Faites connaissance avec $name';
  }

  @override
  String get publicProfileNoDescription => 'Aucune description pour le moment.';

  @override
  String get publicProfileIdentity => 'Pièce d’identité';

  @override
  String publicProfileCompletedTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trajets publiés et complétés',
      one: '1 trajet publié et complété',
      zero: '0 trajet publié et complété',
    );
    return '$_temp0';
  }

  @override
  String get origin => 'Départ';

  @override
  String get destination => 'Arrivée';

  @override
  String get available => 'Kilos disponibles';

  @override
  String get luggageType => 'Type de bagage';

  @override
  String get identityDocumentLabel => 'Pièce d’identité';

  @override
  String get identityDocumentMissing => 'Manquante';

  @override
  String get unverified => 'Non vérifiée';

  @override
  String get pending => 'En cours de vérification';

  @override
  String get verified => 'Identité vérifiée';

  @override
  String get rejected => 'Vérification refusée';

  @override
  String get signOut => 'Se déconnecter';

  @override
  String get language => 'Langue';

  @override
  String get french => 'Français';

  @override
  String get arabic => 'العربية';

  @override
  String get english => 'Anglais';

  @override
  String get loading => 'Chargement…';

  @override
  String get genericError =>
      'Une erreur est survenue. Vérifiez votre connexion et réessayez.';

  @override
  String get rateLimitError =>
      'Trop de demandes. Veuillez patienter avant de réessayer.';

  @override
  String get invalidCode =>
      'Le code est invalide ou a expiré. Demandez-en un nouveau.';

  @override
  String get retry => 'Réessayer';

  @override
  String get loadMore => 'Voir plus de trajets';

  @override
  String get notFound => 'Trajet introuvable.';

  @override
  String get requestFailed => 'Impossible d’envoyer le code pour le moment.';

  @override
  String get publishTrip => 'Publier un trajet';

  @override
  String get publishStepOriginTitle => 'D’où partez-vous ?';

  @override
  String get publishStepDestinationTitle => 'Où allez-vous ?';

  @override
  String get publishStepScheduleTitle => 'Quand voyagez-vous ?';

  @override
  String get publishStepLuggageTitle =>
      'Quels bagages pouvez-vous transporter ?';

  @override
  String get publishStepFlightTitle => 'Quel est votre numéro de vol ?';

  @override
  String get publishStepInstantBookingTitle =>
      'Proposez-vous la réservation instantanée ?';

  @override
  String get publishStepReviewTitle => 'Vérifiez votre trajet';

  @override
  String get myTrips => 'Vos trajets';

  @override
  String get myBookings => 'Demandes';

  @override
  String get travelerRole => 'Voyageur';

  @override
  String get senderRole => 'Expéditeur';

  @override
  String get newBookingRequest => 'Nouvelle demande';

  @override
  String get tripListTab => 'Trajets';

  @override
  String get upcomingTrips => 'À venir';

  @override
  String get pastTrips => 'Passés';

  @override
  String get cancelledTrips => 'Annulés';

  @override
  String get realizedEarnings => 'Gains réalisés';

  @override
  String get tripsTotal => 'Trajets au total';

  @override
  String get noUpcomingTrips => 'Vous n’avez aucun trajet à venir.';

  @override
  String get noLuggageReserved => 'Aucun bagage réservé pour ce trajet.';

  @override
  String get luggageReserved => 'Des bagages sont réservés pour ce trajet.';

  @override
  String get noPastTrips => 'Vous n’avez aucun trajet passé.';

  @override
  String get noCancelledTrips => 'Vous n’avez aucun trajet annulé.';

  @override
  String get searchNextTrip => 'Rechercher votre prochain trajet';

  @override
  String get identityRequiredTitle => 'Vérification d’identité requise';

  @override
  String get publishIdentityNotice =>
      'Votre identité n’est pas vérifiée. La connexion par e-mail confirme uniquement l’accès à votre adresse, pas votre identité. Une vérification séparée est nécessaire pour publier un trajet.';

  @override
  String get bookingIdentityNotice =>
      'Votre identité n’est pas vérifiée. La connexion par e-mail ne vérifie pas votre identité. Une vérification séparée est nécessaire pour envoyer une demande de réservation.';

  @override
  String get guestPublishNotice =>
      'Vous pouvez préparer votre trajet sans compte. Connectez-vous pour le publier. Une identité vérifiée reste obligatoire.';

  @override
  String get guestBookingNotice =>
      'Vous pouvez préparer votre demande sans compte. Connectez-vous pour l’envoyer. Une identité vérifiée reste obligatoire.';

  @override
  String get acceptRequiresBothVerified =>
      'Pour accepter une demande, l’expéditeur et le voyageur doivent tous deux avoir une identité vérifiée. La connexion par e-mail ne suffit pas.';

  @override
  String get departureTime => 'Heure de départ';

  @override
  String publishStepProgress(String current, String total) {
    return 'Étape $current sur $total';
  }

  @override
  String get publishWizardContinue => 'Continuer';

  @override
  String get publishWizardBack => 'Retour';

  @override
  String get publishWizardCloseConfirmation => 'Quitter la publication ?';

  @override
  String get publishWizardCloseMessage =>
      'Votre saisie ne sera pas enregistrée.';

  @override
  String get publishWizardKeepEditing => 'Continuer la saisie';

  @override
  String get publishWizardDiscard => 'Quitter';

  @override
  String get publishWizardReview => 'Récapitulatif du trajet';

  @override
  String get instantBooking => 'Réservation instantanée';

  @override
  String get instantBookingDescription =>
      'La réservation est confirmée immédiatement et les kilos sont décomptés dès la validation.';

  @override
  String get enabled => 'Activée';

  @override
  String get disabled => 'Désactivée';

  @override
  String get publishWizardEditHint => 'Touchez une ligne pour la modifier.';

  @override
  String get sameCities =>
      'Les villes de départ et d’arrivée doivent être différentes.';

  @override
  String get flightNumberLabel => 'Numéro de vol';

  @override
  String get flightNumberFormatHint => 'Exemple : AF1234 ou RYR123';

  @override
  String get invalidFlightNumber =>
      'Saisissez un numéro de vol valide, par exemple AF1234.';

  @override
  String get totalCapacityGrams => 'Capacité totale (grammes)';

  @override
  String get pricePerKgLabel => 'Prix par kilo';

  @override
  String get travelerPricePerKg => 'Prix du voyageur par kilo';

  @override
  String get invalidPrice =>
      'Saisissez un montant positif ou nul avec au plus deux décimales.';

  @override
  String get departureMustBeFuture =>
      'La date et l’heure du départ doivent être dans le futur.';

  @override
  String get tripPublished => 'Trajet publié.';

  @override
  String get tripPublishFailed =>
      'Impossible de publier le trajet. Vérifiez les informations et réessayez.';

  @override
  String get noMyTrips => 'Vous n’avez pas encore publié de trajet.';

  @override
  String get tripStatus => 'Statut';

  @override
  String get tripStatusPublished => 'Publié';

  @override
  String get tripStatusCancelled => 'Annulé';

  @override
  String get tripStatusCompleted => 'Terminé';

  @override
  String get tripStatusPaused => 'En pause';

  @override
  String get tripStatusDraft => 'Brouillon';

  @override
  String get tripStatusUnknown => 'Statut inconnu';

  @override
  String get cancelTrip => 'Annuler le trajet';

  @override
  String get cancelTripConfirmation =>
      'Les demandes et réservations en cours seront annulées et les personnes concernées prévenues dans la conversation. Un trajet ne peut plus être annulé après la prise en charge d’un colis.';

  @override
  String get keepTrip => 'Garder le trajet';

  @override
  String get tripCancelled => 'Trajet annulé.';

  @override
  String tripCancelledPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Trajet annulé. $count personnes ont été prévenues dans la conversation.',
      one: 'Trajet annulé. 1 personne a été prévenue dans la conversation.',
      zero: 'Trajet annulé. Personne n’a été prévenu.',
    );
    return '$_temp0';
  }

  @override
  String get tripHasAcceptedBooking =>
      'Ce trajet comporte une réservation acceptée et ne peut pas être annulé.';

  @override
  String get sentBookings => 'Envoyées';

  @override
  String get receivedBookings => 'Reçues';

  @override
  String get noSentBookings => 'Vous n’avez pas encore envoyé de demande.';

  @override
  String get noReceivedBookings => 'Vous n’avez pas encore reçu de demande.';

  @override
  String get loadMoreBookings => 'Voir plus de réservations';

  @override
  String get noConversations =>
      'Aucune conversation pour le moment. Vous pouvez contacter un voyageur depuis le détail d’un trajet.';

  @override
  String get noMessagesYet =>
      'Aucun message. Vous pouvez commencer la conversation.';

  @override
  String get conversationTripObsolete =>
      'Votre trajet est peut-être obsolète. Veuillez lancer une nouvelle recherche.';

  @override
  String get loadMoreConversations => 'Voir plus de conversations';

  @override
  String get loadOlderMessages => 'Charger les messages précédents';

  @override
  String get messageInputHint => 'Écrire un message';

  @override
  String get messageContactInfoBlocked =>
      'Les messages ne peuvent pas contenir de numéro de téléphone, d’adresse e-mail ou de lien.';

  @override
  String get messageSafetyTitle => 'Bonnes pratiques de messagerie';

  @override
  String get messageSafetyNotice =>
      'Pour votre sécurité, gardez vos échanges dans SafarBag. Ne partagez pas votre numéro de téléphone, votre adresse e-mail ni d’URL.';

  @override
  String get sendMessage => 'Envoyer';

  @override
  String get reportConversation => 'Signaler la conversation';

  @override
  String get reportMessage => 'Signaler ce message';

  @override
  String get reportReason => 'Motif obligatoire';

  @override
  String get reportScam => 'Arnaque ou paiement hors application';

  @override
  String get reportProhibitedItem => 'Objet interdit';

  @override
  String get reportHarassment => 'Insultes ou harcèlement';

  @override
  String get reportOther => 'Autre';

  @override
  String get reportCommentHint => 'Commentaire facultatif';

  @override
  String get reportPrivacyNotice =>
      'Votre signalement est privé et ne sera pas communiqué à l’autre participant.';

  @override
  String get submitReport => 'Envoyer le signalement';

  @override
  String get reportSubmitted => 'Votre signalement a été enregistré en privé.';

  @override
  String get reportDuplicate => 'Vous avez déjà signalé cette cible.';

  @override
  String get blockTraveler => 'Bloquer ce voyageur';

  @override
  String get blockTravelerConfirmation =>
      'Vous ne pourrez plus échanger de messages avec cette personne.';

  @override
  String get travelerBlocked =>
      'Voyageur bloqué. L’envoi de messages est désactivé.';

  @override
  String get conversationBlocked =>
      'Cette conversation est bloquée. Vous pouvez lire l’historique, mais pas envoyer de message.';

  @override
  String get bookingSummaryTitle => 'Récapitulatif de la réservation';

  @override
  String get bookingWeight => 'Poids à transporter';

  @override
  String get modify => 'Modifier';

  @override
  String forWeight(String amount, String weight) {
    return '$amount pour $weight';
  }

  @override
  String get bookingTransport => 'Transport';

  @override
  String bookingServiceFee(String rate) {
    return 'Frais SafarBag ($rate %)';
  }

  @override
  String get bookingTotalPrice => 'Total, frais compris';

  @override
  String get bookingNoPayment => 'Aucun montant débité.';

  @override
  String get bookingInstantConfirmed =>
      'Réservation confirmée. Aucun montant débité.';

  @override
  String get bookingOptionalMessage => 'Message au voyageur (facultatif)';

  @override
  String get paymentApplePay => 'Apple Pay';

  @override
  String get paymentCard => 'Carte bancaire';

  @override
  String get paymentPayPal => 'PayPal';

  @override
  String get requestBooking => 'Réserver';

  @override
  String get sendBookingRequest => 'Envoyer la demande';

  @override
  String get bookingRequestSent => 'Demande envoyée, en attente d’acceptation.';

  @override
  String get bookingRequestFailed =>
      'Impossible d’envoyer la demande. Vérifiez les informations et réessayez.';

  @override
  String get bookingStatus => 'Statut';

  @override
  String bookingSummary(String weight, String amount) {
    return '$weight · valeur déclarée : $amount';
  }

  @override
  String get bookingStatusRequested => 'En attente';

  @override
  String get bookingStatusAccepted => 'Acceptée';

  @override
  String get bookingStatusRejected => 'Refusée';

  @override
  String get bookingStatusRefusedAtInspection => 'Refusée à l’inspection';

  @override
  String get bookingStatusExpired => 'Expirée';

  @override
  String get bookingStatusCancelled => 'Annulée';

  @override
  String get bookingStatusPaid => 'Payée';

  @override
  String get bookingStatusPickedUp => 'Récupérée';

  @override
  String get bookingStatusDelivered => 'Livrée';

  @override
  String get bookingStatusTransferred => 'Transférée';

  @override
  String get bookingStatusClosed => 'Clôturée';

  @override
  String get bookingStatusDisputed => 'En litige';

  @override
  String get bookingStatusRefunded => 'Remboursée';

  @override
  String get recipient => 'Récepteur';

  @override
  String get recipientName => 'Nom du récepteur';

  @override
  String get recipientPhoneOptional => 'Téléphone du récepteur (facultatif)';

  @override
  String get invalidEmail => 'Saisissez une adresse e-mail valide.';

  @override
  String get phoneInternationalFormat =>
      'Format international, par exemple +33612345678';

  @override
  String get invalidPhone => 'Saisissez un numéro au format international.';

  @override
  String get parcelWeightGrams => 'Poids du colis (grammes)';

  @override
  String invalidBookingWeight(String capacity) {
    return 'Saisissez un poids positif ne dépassant pas $capacity kg.';
  }

  @override
  String get parcelItems => 'Contenu du colis';

  @override
  String get parcelItem => 'Article';

  @override
  String get addParcel => 'Ajouter un article';

  @override
  String get removeParcel => 'Retirer l’article';

  @override
  String get parcelDescription => 'Description de l’article';

  @override
  String get parcelCategory => 'Catégorie';

  @override
  String get declaredValue => 'Valeur déclarée';

  @override
  String get declaredValueLimit =>
      'La valeur déclarée totale ne peut pas dépasser 300 €.';

  @override
  String get prohibitedCategoriesNotice =>
      'Les liquides dangereux, médicaments, espèces, tabac, alcool, denrées périssables, armes, stupéfiants, contrefaçons et courriers scellés sont interdits. Les batteries sont interdites en soute.';

  @override
  String get categoryClothing => 'Vêtements';

  @override
  String get categoryBooks => 'Livres';

  @override
  String get categoryElectronics => 'Électronique';

  @override
  String get categoryToys => 'Jouets';

  @override
  String get categoryPersonalEffects => 'Effets personnels';

  @override
  String get categoryBatteries => 'Batteries (cabine uniquement)';

  @override
  String get categoryOther => 'Autre';

  @override
  String get acceptBooking => 'Accepter';

  @override
  String get rejectBooking => 'Refuser';

  @override
  String get cancelBooking => 'Annuler';

  @override
  String get rejectBookingConfirmation =>
      'Confirmer le refus de cette demande ?';

  @override
  String get cancelBookingConfirmation =>
      'Confirmer l’annulation de cette réservation ? Les kilos seront restitués si elle avait été acceptée.';

  @override
  String get keepBooking => 'Retour';

  @override
  String get bookingUpdated => 'Réservation mise à jour.';

  @override
  String get bookingActionConflict =>
      'Cette réservation a changé ou ne peut plus être modifiée. Actualisez la liste.';

  @override
  String get recipientEmailLabel => 'E-mail du récepteur';

  @override
  String get recipientEmailRequired =>
      'L’adresse e-mail du récepteur est obligatoire pour lui envoyer le code de livraison.';

  @override
  String get confirmPickup => 'Confirmer la prise en charge';

  @override
  String get refuseAtInspection => 'Refuser à l’inspection';

  @override
  String get refusalReason => 'Motif du refus';

  @override
  String get inspectionRefusalSaved =>
      'Colis refusé à l’inspection. Les kilos ont été restitués.';

  @override
  String get confirmPickupAfterInspection =>
      'Confirmez uniquement après avoir inspecté le colis. Un code à 6 chiffres sera envoyé au récepteur. Après la prise en charge, l’annulation simple est impossible.';

  @override
  String get pickupConfirmed =>
      'Prise en charge confirmée. Le code a été envoyé au récepteur.';

  @override
  String get pickupRequiresRecipientEmail =>
      'Une adresse e-mail du récepteur est nécessaire pour confirmer la prise en charge.';

  @override
  String get deliveryCodeLabel => 'Code à 6 chiffres du récepteur';

  @override
  String get verifyDeliveryCode => 'Confirmer la livraison';

  @override
  String get deliveryConfirmed => 'Livraison confirmée.';

  @override
  String get deliveryCodeInvalid =>
      'Code incorrect. Chaque erreur compte dans la limite de 15 tentatives.';

  @override
  String get sendNewDeliveryCode => 'Envoyer un nouveau code';

  @override
  String get resendDeliveryCodeConfirmation =>
      'Un nouveau code sera envoyé au récepteur et invalidera l’ancien.';

  @override
  String get deliveryCodeSent => 'Un nouveau code a été envoyé au récepteur.';

  @override
  String get deliveryAttemptsExhausted =>
      'Les 15 tentatives de cette réservation sont épuisées. Ouvrez un litige pour continuer.';

  @override
  String get deliverySendsExhausted =>
      'La limite de 10 envois pour cette réservation est atteinte.';

  @override
  String get deliveryActionLimitReached =>
      'Limite atteinte : vérifiez les tentatives ou les envois, ou ouvrez un litige.';

  @override
  String get deliveryEmailFailed =>
      'L’e-mail n’a pas pu être envoyé. La prise en charge reste enregistrée ; réessayez d’envoyer le code.';

  @override
  String get openDispute => 'Ouvrir un litige';

  @override
  String get disputeReason => 'Motif du litige';

  @override
  String get disputeOpened => 'Le litige a été ouvert.';

  @override
  String get profileAboutYou => 'À propos de vous';

  @override
  String get profileAccount => 'Compte';

  @override
  String get profileVerified => 'Profil vérifié';

  @override
  String get profileNotVerified => 'Profil non vérifié';

  @override
  String get savingsToDate => 'Économies jusqu’ici';

  @override
  String get savingsUnavailable => 'Bientôt disponible';

  @override
  String get personalInformation => 'Informations personnelles';

  @override
  String get editPersonalInformation =>
      'Modifier les informations personnelles';

  @override
  String get editProfilePhoto => 'Modifier la photo de profil';

  @override
  String get verification => 'Vérification';

  @override
  String get verificationVerified => 'Vérifié';

  @override
  String get verificationUnverified => 'Non vérifié';

  @override
  String get identityPending => 'En attente';

  @override
  String get identityRejected => 'Refusée';

  @override
  String get identityPendingHelp => 'Votre demande est en cours de traitement.';

  @override
  String get identityRequest => 'Demander la vérification';

  @override
  String get identityRequestHelp =>
      'La vérification se fait manuellement, hors de l’application. Aucun document d’identité n’est envoyé ni stocké ici.';

  @override
  String get identityRequestFailed =>
      'Impossible d’envoyer la demande. Vérifiez votre connexion et réessayez.';

  @override
  String get shortDescription => 'Courte description';

  @override
  String get noDescription => 'Ajoutez quelques mots pour vous présenter.';

  @override
  String get nameLabel => 'Nom affiché';

  @override
  String get phoneLabel => 'Téléphone';

  @override
  String get postalAddress => 'Adresse postale';

  @override
  String get save => 'Enregistrer';

  @override
  String get profileUpdated => 'Vos informations ont été enregistrées.';

  @override
  String get profileUpdateFailed =>
      'Impossible d’enregistrer vos informations.';

  @override
  String get photoRequirements =>
      'JPEG ou PNG, 5 Mo maximum. La photo est recadrée au format carré 512 × 512 et réencodée sans métadonnées.';

  @override
  String get choosePhoto => 'Choisir une photo';

  @override
  String get removePhoto => 'Supprimer la photo';

  @override
  String get photoTooLarge => 'La photo ne doit pas dépasser 5 Mo.';

  @override
  String get photoInvalid =>
      'Choisissez une image JPEG ou PNG valide (dimensions maximales : 4096 × 4096).';

  @override
  String get photoUpdated => 'La photo de profil a été mise à jour.';

  @override
  String get photoRemoved => 'La photo de profil a été supprimée.';

  @override
  String get communicationPreferences => 'Préférences de communication';

  @override
  String get productUpdates => 'Actualités et nouveautés du produit';

  @override
  String get promotionalEmails => 'Offres et communications promotionnelles';

  @override
  String get transactionalEmailNote =>
      'Ces choix ne désactivent pas les e-mails nécessaires aux connexions et aux réservations.';

  @override
  String get theme => 'Thème';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get themeSystem => 'Système';

  @override
  String get reviews => 'Avis';

  @override
  String get reviewsReceived => 'Avis reçus';

  @override
  String get reviewsGiven => 'Avis donnés';

  @override
  String get noReviewsYet => 'Aucun avis pour le moment.';

  @override
  String get reviewBooking => 'Noter cette réservation';

  @override
  String get reviewRating => 'Votre note';

  @override
  String get reviewComment => 'Commentaire facultatif';

  @override
  String get reviewCommentHint =>
      'Décrivez votre expérience sans partager d’informations sensibles.';

  @override
  String get submitReview => 'Envoyer mon avis';

  @override
  String get reviewAlreadySubmitted =>
      'Vous avez déjà noté cette réservation. Un avis ne peut pas être modifié.';

  @override
  String get reviewPeriodEnded =>
      'La période de notation de 14 jours est terminée ou la réservation n’est pas livrée.';

  @override
  String get reviewPending =>
      'En attente de l’avis de l’autre participant ou de la fin du délai de 14 jours.';

  @override
  String get reviewPublished => 'Avis publié';

  @override
  String get reviewRemoved => 'Avis retiré par l’administration';

  @override
  String get reportReview => 'Signaler cet avis';

  @override
  String get reviewReportReason => 'Motif du signalement';

  @override
  String get submitReviewReport => 'Envoyer le signalement';

  @override
  String get reviewReportSent => 'Signalement envoyé à l’administration.';

  @override
  String get help => 'Aide';

  @override
  String get payoutMethod => 'Mode de virement';

  @override
  String get payoutStatusNotStarted => 'À configurer';

  @override
  String get payoutStatusPending => 'Vérification en cours';

  @override
  String get payoutStatusActionRequired => 'Informations requises';

  @override
  String get payoutStatusActive => 'Actif';

  @override
  String get payoutStatusClosed => 'Compte fermé';

  @override
  String get payoutStatusUnavailable => 'Statut indisponible';

  @override
  String get payoutCountryTitle => 'Pays du compte de virement';

  @override
  String get payoutCountryLabel => 'Pays';

  @override
  String get payoutContinue => 'Continuer';

  @override
  String get payoutSetupFailed =>
      'Impossible de configurer le virement. Réessayez.';

  @override
  String get transfersReceived => 'Virements reçus';

  @override
  String get paymentMethod => 'Mode de paiement';

  @override
  String get paymentsAndRefunds => 'Paiements et remboursements';

  @override
  String get comingSoon => 'Bientôt disponible';

  @override
  String get terms => 'Conditions générales';

  @override
  String get dataProtection => 'Protection des données';

  @override
  String get closeMyAccount => 'Fermer mon compte';

  @override
  String get closeAccountTitle => 'Fermer votre compte ?';

  @override
  String get closeAccountWarning =>
      'La fermeture est définitive. Les données personnelles seront supprimées ou anonymisées. Les trajets et réservations seront conservés sous forme anonymisée. La fermeture est refusée tant qu’une réservation est acceptée, payée, prise en charge ou en litige.';

  @override
  String get cancel => 'Annuler';

  @override
  String get accountClosed => 'Votre compte a été fermé.';

  @override
  String get accountClosedLocalDataError =>
      'Compte fermé, mais l’historique local n’a pas pu être effacé.';

  @override
  String get closeAccountBlocked =>
      'Terminez ou résolvez vos réservations en cours avant de fermer le compte.';

  @override
  String get closeAccountFailed => 'Impossible de fermer le compte. Réessayez.';

  @override
  String get helpBody =>
      'Pour toute question sur une réservation, utilisez la conversation liée à celle-ci. N’envoyez jamais de code de livraison ou d’informations de paiement dans un message.';

  @override
  String get termsBody =>
      'Le document contractuel complet doit être validé et publié avant le lancement du service. Le parcours de réservation ne collecte actuellement aucun paiement.';

  @override
  String get privacyPolicyBody =>
      'SafarBag utilise les données nécessaires au profil, aux trajets, aux réservations et à la sécurité. Les photos JPEG/PNG sont réencodées en carré 512 × 512 et leurs métadonnées sont supprimées. À la fermeture du compte, les identifiants sont effacés ou anonymisés ; les trajets, réservations, statuts et montants sont conservés sous forme anonymisée, les textes libres identifiants sont neutralisés et les contacts des récepteurs sont supprimés. Les litiges ouverts et les signalements non traités ne sont pas purgés. Après clôture du litige ou traitement du signalement, ils sont purgés après 365 jours (durée configurable par l’exploitant). La politique juridique complète doit être validée avant lancement.';

  @override
  String get searchByWeight => 'Au poids';

  @override
  String get searchFullBag => 'Bagage complet';

  @override
  String get searchWhatToSend => 'Que voulez-vous envoyer ?';

  @override
  String get luggageNothing => 'Rien';

  @override
  String get luggagePerKilo => 'Au kilo';

  @override
  String get luggageComplete => 'Complet';

  @override
  String get luggageSelectionRequired =>
      'Choisissez au moins un bagage à envoyer.';

  @override
  String get modifyLuggageSearch => 'Modifier les bagages';

  @override
  String get confirmLuggageSelection => 'Continuer';

  @override
  String bookingPriceChanged(String amount) {
    return 'Le prix a changé. Le nouveau montant est de $amount. Voulez-vous continuer ?';
  }

  @override
  String luggageSelectionSummary(String selection) {
    return '$selection';
  }

  @override
  String get searchWeightKg => 'Poids souhaité (kg)';

  @override
  String get chooseFullBagTypes => 'Choisissez un ou plusieurs types de bagage';

  @override
  String get selectBagType => 'Sélectionnez au moins un type de bagage.';

  @override
  String searchWeightSummary(String weight, String unit) {
    return 'Au poids : $weight $unit';
  }

  @override
  String searchFullBagSummary(String types) {
    return 'Bagage complet : $types';
  }

  @override
  String get viewMore => 'Voir plus';

  @override
  String get editTrip => 'Modifier le trajet';

  @override
  String get saveChanges => 'Enregistrer';

  @override
  String get tripItinerarySection => 'Itinéraire';

  @override
  String get tripDateAndTimesSection => 'Date et heures';

  @override
  String get addLuggageOption => 'Ajouter une option de bagage';

  @override
  String get activeBookingsLockOption =>
      'Cette option est engagée et ne peut pas être retirée.';

  @override
  String get tripLockedFieldsExplanation =>
      'Des demandes ou réservations existent : les villes, la date, les heures et le vol sont verrouillés. Vous pouvez ajouter une option ou augmenter la capacité disponible. Les prix des réservations existantes ne changent pas.';

  @override
  String capacityCannotDecrease(String minimum) {
    return 'La capacité ne peut pas être inférieure à $minimum kg tant que cette option est engagée.';
  }

  @override
  String get unsavedTripChangesTitle => 'Modifications non enregistrées';

  @override
  String get unsavedTripChangesMessage =>
      'Quitter sans enregistrer vos modifications ?';

  @override
  String get discardChanges => 'Quitter sans enregistrer';

  @override
  String get tripUpdated => 'Trajet modifié.';

  @override
  String get tripUpdateFailed =>
      'Impossible d’enregistrer les modifications du trajet.';

  @override
  String get tripUpdateConflict =>
      'Une demande ou une réservation empêche cette modification.';

  @override
  String get tripRequestsAndBookings => 'Demandes et réservations';

  @override
  String get completeLabel => 'Complet';

  @override
  String get luggageOptionAvailable => 'Disponible';

  @override
  String get cancelMyBooking => 'Annuler ma réservation';

  @override
  String get tripCannotCancelPickedUp =>
      'Impossible d’annuler ce trajet : un colis a déjà été pris en charge.';

  @override
  String tripCancellationPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personnes seront prévenues dans la conversation.',
      one: '1 personne sera prévenue dans la conversation.',
      zero: 'Aucune personne ne sera concernée.',
    );
    return '$_temp0';
  }

  @override
  String get arrivalMustFollowDeparture =>
      'L’heure d’arrivée doit suivre l’heure de départ.';

  @override
  String get confirm => 'Confirmer';
}
