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
  String get loginTitle => 'Connectez-vous par e-mail';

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
  String get travelDate => 'Date du voyage';

  @override
  String get anyDate => 'Toutes les dates';

  @override
  String get weightGrams => 'Poids souhaité (g)';

  @override
  String get searchTrips => 'Rechercher des trajets';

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
}
