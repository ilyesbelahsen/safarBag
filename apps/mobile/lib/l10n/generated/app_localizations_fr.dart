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
  String get profileTitle => 'Profil';

  @override
  String get navSearch => 'Rechercher';

  @override
  String get navPublish => 'Publier';

  @override
  String get navMessages => 'Messages';

  @override
  String get loginTitle => 'Connectez-vous par e-mail';

  @override
  String get close => 'Fermer';

  @override
  String get loginDescription =>
      'Recevez un code à usage unique pour accéder à votre compte.';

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
  String get tripDetails => 'Détail du trajet';

  @override
  String get origin => 'Départ';

  @override
  String get destination => 'Arrivée';

  @override
  String get available => 'Kilos disponibles';

  @override
  String get luggageType => 'Type de bagage';

  @override
  String get identityStatus => 'Statut de vérification d’identité';

  @override
  String get unverified => 'Non vérifiée';

  @override
  String get pending => 'En cours de vérification';

  @override
  String get verified => 'Identité vérifiée';

  @override
  String get rejected => 'Vérification refusée';

  @override
  String get emailAuthenticationNotice =>
      'La connexion par e-mail confirme uniquement l’accès à cette adresse. Elle ne vérifie pas votre identité.';

  @override
  String get signOut => 'Se déconnecter';

  @override
  String get language => 'Langue';

  @override
  String get french => 'Français';

  @override
  String get arabic => 'العربية';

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
  String get myTrips => 'Vos trajets';

  @override
  String get myBookings => 'Demandes';

  @override
  String get tripListTab => 'Trajets';

  @override
  String get upcomingTrips => 'À venir';

  @override
  String get pastTrips => 'Passés';

  @override
  String get cancelledTrips => 'Annulés';

  @override
  String get estimatedEarnings => 'Gains estimés';

  @override
  String get tripsTotal => 'Trajets au total';

  @override
  String get noUpcomingTrips => 'Vous n’avez aucun trajet à venir.';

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
  String get cancelTrip => 'Annuler le trajet';

  @override
  String get cancelTripConfirmation =>
      'Les demandes en attente seront également annulées. Un trajet avec une réservation acceptée ne peut pas être annulé.';

  @override
  String get keepTrip => 'Garder le trajet';

  @override
  String get tripCancelled => 'Trajet annulé.';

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
      'Aucune conversation pour le moment. Elles apparaîtront ici à la suite de vos réservations.';

  @override
  String get noMessagesYet =>
      'Aucun message. Vous pouvez commencer la conversation.';

  @override
  String get loadMoreConversations => 'Voir plus de conversations';

  @override
  String get loadOlderMessages => 'Charger les messages précédents';

  @override
  String get messageInputHint => 'Écrire un message';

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
  String get requestBooking => 'Demander une réservation';

  @override
  String get sendBookingRequest => 'Envoyer la demande';

  @override
  String get bookingRequestSent => 'Demande de réservation envoyée.';

  @override
  String get bookingRequestFailed =>
      'Impossible d’envoyer la demande. Vérifiez les informations et réessayez.';

  @override
  String get bookingStatus => 'Statut';

  @override
  String bookingSummary(String weight, String amount) {
    return '$weight kg · valeur déclarée : $amount';
  }

  @override
  String get bookingStatusRequested => 'En attente';

  @override
  String get bookingStatusAccepted => 'Acceptée';

  @override
  String get bookingStatusRejected => 'Refusée';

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
}
