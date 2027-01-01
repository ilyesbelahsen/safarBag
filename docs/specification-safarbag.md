# SafarBag : spécification et architecture

Version 2.0 — administration, vérification manuelle de l’identité et modération.

## 1. Vision et périmètre

Une place de marché qui relie un voyageur disposant de kilos libres à un expéditeur, au profit d’un récepteur. Promesse : **« Vos affaires voyagent avec quelqu’un de confiance. »**

**MVP** : recherche et trajets disponibles dans tous les pays, interface en
français et en arabe, prix en euros, particuliers majeurs uniquement. Les
paiements restent soumis à la disponibilité réglementaire de Stripe Connect
dans les pays concernés.

**Hors MVP** : suivi de vol automatique, comptes professionnels, assurance intégrée, plusieurs devises et traitement des paiements.

## 2. Rôles

| Rôle | Actions | Accès |
| --- | --- | --- |
| Voyageur | Publie un trajet, accepte, inspecte, transporte, est payé | Application, identité vérifiée |
| Expéditeur | Cherche, réserve, déclare, suit | Application, identité vérifiée |
| Récepteur | Confirme la réception | Lien web sécurisé, application facultative |
| Administrateur | Vérifie les identités, traite les signalements, clôt les litiges et suspend les comptes | Back-office web protégé |

Un même compte peut être voyageur et expéditeur.

## 3. Parcours et états

### Mode invité et authentification différée

- L’application mobile s’ouvre sur la recherche. Sans compte, l’utilisateur peut
  rechercher un trajet, consulter les résultats et le détail public, choisir la
  langue, et remplir les formulaires de réservation et de publication.
- La connexion est demandée uniquement lors de l’envoi d’une réservation, de la
  publication d’un trajet ou de l’ouverture de « Vos trajets » et du profil
  personnel. Les demandes envoyées et reçues sont regroupées dans « Vos
  trajets ». La fermeture de l’écran de connexion ramène à l’écran précédent.
- Après une connexion réussie depuis un formulaire, l’application revient au
  formulaire sans effacer la saisie et sans soumettre l’action. L’utilisateur
  doit confirmer une seconde fois.
- La connexion demande l’adresse e-mail, puis le mot de passe. L’inscription
  est un parcours plein écran en six étapes : e-mail et code de vérification,
  prénom/nom, date de naissance, civilité, mot de passe, puis téléphone avec
  indicatif international. Une progression et un retour permettent de corriger
  les étapes sans perdre les valeurs saisies.
- L’inscription exige une adresse vérifiée et un âge minimum de 18 ans. Un code
  à usage unique par e-mail vérifie l’adresse ; il ne constitue pas une
  vérification d’identité. Le téléphone demeure non vérifié tant qu’aucun
  parcours SMS n’existe.
- « Mot de passe oublié » envoie un code à usage unique par e-mail. La réponse
  est identique que l’adresse corresponde ou non à un compte. Les comptes
  historiques peuvent définir leur premier mot de passe via ce parcours.
- Une déconnexion ou l’expiration de session ramène à la recherche en mode
  invité et retire les écrans et données privés.
- La connexion e-mail authentifie le compte mais ne vérifie pas l’identité.
  Une identité `VERIFIED` est toujours requise pour publier et réserver, et
  cette règle est appliquée par l’API comme par l’application mobile.

1. Le voyageur publie : villes, date, numéro de vol, catégories acceptées,
   lieux de remise et, facultativement, l’option « Réservation instantanée »
   (désactivée par défaut). Il active au moins une des trois options de bagage
   (soute, cabine, sac à dos). Chaque option activée est soit un bagage complet
   (poids maximal et prix fixe), soit une capacité au kilo (kilos disponibles
   et prix au kilo).
2. L’expéditeur choisit une option disponible du trajet et son poids, puis
   déclare le contenu (photos, valeur) et le récepteur. Un bagage complet se
   réserve en une seule fois ; les options au kilo partagent leur capacité.
3. Si l’option instantanée est activée, la réservation est acceptée immédiatement
   et la capacité est débitée dans la même transaction. Sinon, la demande reste
   en attente pendant 24 h ; le voyageur peut l’accepter ou la refuser. La
   capacité de l’option choisie n’est débitée qu’à l’acceptation. La réservation
   enregistre si la réponse du voyageur a été consultée par l’expéditeur.
4. Le récapitulatif propose Apple Pay, carte bancaire et PayPal, mais aucun
   moyen de paiement n’est activé et aucune donnée bancaire n’est collectée.
   « Réserver » crée la réservation sans débit : le message indique « Aucun
   montant débité ». En instantané, elle est confirmée ; sinon elle est en
   attente d’acceptation. L’annulation d’une réservation acceptée restitue la
   capacité de l’option une seule fois, dans la même transaction.
5. À la remise, y compris pour une réservation instantanée, le voyageur inspecte
   le colis ouvert et peut le refuser avec un motif obligatoire. Le refus annule
   la réservation et restitue atomiquement la capacité. Sinon, il confirme la prise en
   charge dans l’application. L’e-mail du récepteur est obligatoire. SafarBag
   génère alors un code aléatoire à 6 chiffres, le hache avec une clé serveur et
   l’envoie uniquement au récepteur.
6. À la livraison, le voyageur saisit le code communiqué par le récepteur.
   Seul un code valide, non expiré et non consommé fait passer la réservation à
   `DELIVERED`.
7. Un litige peut être ouvert par l’expéditeur ou le voyageur après la prise en
   charge et avant la livraison validée. Le récepteur, qui n’a pas de compte,
   contacte l’expéditeur. Avant la prise en charge, utiliser l’annulation ;
   après, l’annulation simple est impossible.

Le code expire après 30 jours. Un nouveau code invalide le précédent. Au plus
10 e-mails délivrés sont permis par réservation (envoi initial compris), avec
un délai minimal d’une minute et trois envois réussis par heure. Un envoi
échoué ne consomme pas le plafond total. Les 15 erreurs de saisie sont cumulées
sur toute la réservation et ne sont pas remises à zéro lors d’un renvoi. Après
la quinzième erreur, la saisie et les renvois sont bloqués et l’ouverture d’un
litige est proposée. Ni l’expéditeur ni le voyageur ne peuvent lire le code
depuis l’application ou l’API.

`DEMANDÉE → ACCEPTÉE → PAYÉE → PRISE_EN_CHARGE → LIVRÉE → VERSÉE → CLOSE`

Sorties : `REFUSÉE`, `EXPIRÉE`, `ANNULÉE`, `REFUSED_AT_INSPECTION`, `LITIGE`, `REMBOURSÉE`.

## 4. Règles métier

| Sujet | Règle proposée |
| --- | --- |
| Commission | Taux configurable (15 % par défaut), ajouté au prix de transport et payé par l’expéditeur |
| Date de vol | 75 jours maximum après le paiement |
| Annulation par l’expéditeur | Plus de 48 h avant la remise : remboursement hors commission. Ensuite : 50 % du prix au voyageur |
| Annulation par le voyageur ou vol annulé | Remboursement intégral |
| Refus à l’inspection | Remboursement intégral, motif obligatoire |
| Récepteur absent | Relances, puis litige après 72 h |
| Code non saisi | Pas de versement automatique, examen par le support |
| Valeur déclarée | 300 € maximum au lancement |
| Options de bagage | Au plus une option par type et par trajet : soute, cabine ou sac à dos ; au moins une option active à la publication |
| Mode bagage complet | Un prix fixe et un poids maximal ; une réservation acceptée rend l’option indisponible jusqu’à restitution |
| Mode au kilo | Un prix au kilo et une capacité ; une réservation acceptée décrémente les kilos de cette option |
| Réservation instantanée | Option désactivée par défaut ; si activée sur le trajet, la demande est immédiatement acceptée et la capacité de l’option est débitée atomiquement |
| Poids | Pour une demande normale, la capacité de l’option choisie est débitée à l'acceptation dans une transaction conditionnelle ; une demande en attente ne réserve pas de capacité |
| Batteries | Interdites pour l’option soute |
| Calcul des prix | L’API calcule et enregistre transport, frais et total en centimes ; le taux de frais est configurable (15 % par défaut), chaque étape est arrondie au centime |
| Demande de réservation | L'expéditeur et le voyageur doivent avoir une identité vérifiée ; contenu déclaré et contact du récepteur obligatoires |
| Expiration, refus et annulation | Une demande normale expire sans réponse sous 24 h ; l'annulation d'une réservation acceptée ou le refus motivé à l'inspection restitue les kilos atomiquement et une seule fois |
| Paiement | Apple Pay, carte et PayPal sont affichés comme choix, sans collecte de données ni débit tant que le paiement n'est pas activé |
| Code de livraison | E-mail du récepteur obligatoire ; code à 6 chiffres haché, valable 30 jours, usage unique ; 15 erreurs cumulées maximum |
| Renvoi du code | Nouveau code invalide l'ancien ; 10 envois réussis par réservation au maximum, un par minute et trois par heure ; échec e-mail non comptabilisé |
| Litige après remise | L'expéditeur ou le voyageur peut ouvrir un litige entre `PICKED_UP` et `DELIVERED`, avec motif obligatoire ; pas d'annulation simple après prise en charge |
| Catégories | Refuser les catégories interdites de la section 5 ; les batteries sont interdites en soute |

Ces chiffres sont des hypothèses à tester.

## 5. Confiance et conformité

- Identité `VERIFIED` requise avant toute publication ou réservation ; pendant
  la bêta, la demande se fait dans l’application et la vérification manuelle
  hors application. Aucune pièce d’identité n’est demandée, téléversée ou
  stockée par SafarBag.
- La connexion par e-mail prouve uniquement le contrôle de l'adresse ; elle ne vaut pas vérification d'identité.
- Interdits : liquides dangereux, batteries en soute, médicaments, espèces, tabac, alcool, denrées périssables, armes, stupéfiants, contrefaçons, plis fermés non inspectables.
- Le voyageur peut toujours refuser. Une case rappelle qu’il répond de ses bagages devant la douane.
- Messagerie interne, signalement, blocage, suppression de compte dans l’application.
- RGPD : consentement, durée de conservation limitée, pièces d’identité conservées chez le prestataire de vérification.

### Profil et fermeture du compte

- Le profil sépare « À propos de vous » et « Compte ». L’e-mail est vérifié
  par un code à usage unique ; le téléphone reste non vérifié tant qu’un
  parcours SMS distinct n’existe pas. Le badge « Profil vérifié » dépend
  uniquement de la vérification d’identité.
- La photo est un JPEG ou PNG de 5 Mo maximum. L’API vérifie le contenu et
  limite l’entrée à 4096 × 4096 pixels, recadre et réencode au format carré
  512 × 512 sans conserver les métadonnées.
- La fermeture du compte est refusée lorsqu’une réservation associée est
  `ACCEPTED`, `PAID`, `PICKED_UP` ou `DISPUTED`. Les demandes `REQUESTED`
  sont annulées et les trajets publiés non terminés sont annulés. Les
  identifiants, coordonnées, photo et préférences sont effacés ; les trajets,
  réservations, statuts et montants sont conservés sous forme anonymisée.
  Les messages, descriptions, motifs libres et commentaires identifiants
  sont neutralisés, les coordonnées du récepteur et les jetons d’accès sont
  supprimés ou révoqués.
- Les recherches récentes locales sont effacées après la fermeture réussie
  du compte. Les préférences e-mail marketing et actualités sont facultatives
  et désactivées par défaut ; elles ne désactivent pas les messages
  transactionnels. Le choix du thème est conservé sur l’appareil.
- Les litiges ouverts et les signalements non traités ne sont jamais purgés.
  À compter de la clôture du litige ou du traitement du signalement, les
  dossiers sont purgés après 365 jours. Cette durée est configurable par
  `PROFILE_CASE_RETENTION_DAYS` (1 à 3650 jours) ; la valeur par défaut est
  365. Les dossiers sans date de clôture/traitement restent conservés.
- Cette description est une base produit : la politique de confidentialité
  complète et ses bases légales doivent être validées avant le lancement.

**À valider par un juriste avant lancement** : légalité dans les pays desservis, douanes, conditions des compagnies aériennes, assurance, statut de la plateforme, obligations fiscales de déclaration des vendeurs.

## 6. Expérience et identité visuelle

**Ton** : chaleureux, simple, rassurant, au vouvoiement. Une action principale par écran.

| Élément | Choix |
| --- | --- |
| Couleur principale | Corail `#E8603C`, texte foncé sur les boutons |
| Secondaire | Bleu nuit `#1F2A44` |
| Fond | Crème `#FFF8F1` |
| Succès | Vert `#2E8B6A` |
| Police | Nunito, corps 16 pt minimum |
| Formes | Cartes arrondies (16 pt), illustrations sobres, mode sombre |

**Navigation mobile** : Rechercher, Publier, Vos trajets, Messages, Profil.

En mode invité, la recherche, les résultats, le détail public, le choix de
langue et la préparation des formulaires restent accessibles. L’authentification
intervient au moment de confirmer une action ou d’ouvrir une destination privée ;
elle ne déclenche jamais automatiquement la confirmation.

La barre de navigation mobile comporte cinq onglets : **Rechercher**,
**Publier**, **Vos trajets**, **Messages** et **Profil**. « Vos trajets » présente
une seule liste combinant les trajets publiés et les réservations, chacun
identifié par le rôle « Voyageur » ou « Expéditeur ». Les filtres sont « À venir »,
« Passés » et « Annulés » ; les demandes à traiter et les réponses non consultées
sont signalées par une pastille. **Messages** affiche également une pastille de
messages non lus. Chaque filtre présente « Gains estimés »
et « Trajets au total » ; le nombre total est indépendant du filtre. L’API
calcule les gains en centimes à partir des réservations acceptées et de leur
poids (`prixParKiloEnCentimes × grammes / 1 000`, arrondi au centime),
uniquement pour les trajets passés non annulés. Les réservations
annulées, refusées, expirées ou remboursées ne contribuent pas au montant.

La publication se fait dans un parcours plein écran, une étape par écran :
départ, arrivée, date et heures obligatoires de départ et d’arrivée, options de
bagage, numéro de vol, puis récapitulatif modifiable. Les options proposées
sont « Soute », « Cabine » et « Sac à dos » ; les champs de capacité et de prix
ne sont affichés que pour les options activées. Chaque option choisit « Bagage
complet » ou « Au kilo » et renseigne les champs associés. Les villes de départ et d’arrivée
doivent être différentes. le numéro de vol est obligatoire pour les nouveaux
trajets et validé avant publication ; l’option « Réservation instantanée » est
facultative, désactivée par défaut et communiquée avec le trajet public. Une fermeture avec saisie demande confirmation, et
les données restent présentes lors du retour aux étapes précédentes ou de la
connexion. Après la connexion, la publication nécessite une nouvelle action
explicite de l’utilisateur. Les dates passées sont désactivées.

Les résultats affichent un résumé de recherche réouvrant celle-ci avec ses
critères, le nombre de trajets, puis les cartes avec trajet, options de bagage
disponibles et aperçu public du voyageur. Les prix visibles sont les montants
à payer, frais inclus, sans détail ni prix au kilo du voyageur. Avec un poids
recherché, la carte et le détail affichent l’option compatible la moins chère ;
sans poids, ils affichent « Dès X € ». Ce prix indicatif compare chaque option
sur une base commune de 1 kg : prix au kilo pour 1 kg ou prix fixe du bagage
complet, frais inclus. Le détail présente la date, les heures locales de départ
et d’arrivée (ou « non précisée » si absentes), les options de bagage et le
voyageur ; les avis inexistants sont affichés comme « Nouveau », sans note
calculée. La barre d’action fixe propose « Contacter » et « Réserver ». Le profil public n’expose que le prénom, la photo, la
description, le statut de vérification d’identité et les données d’avis. Le
nom complet, les coordonnées et le numéro de vol ne sont jamais exposés aux
invités par les routes publiques.

« Réserver » ouvre un écran plein écran récapitulant le trajet, l’option et le
poids, les colis, le récepteur et uniquement le prix final calculé par l’API,
frais inclus. Si un poids a été recherché, il est repris sans le redemander et
un lien « Modifier » permet de l’ajuster ; sans poids de recherche, l’écran le
demande. Un message facultatif au voyageur est ajouté à la conversation privée
du trajet, sous les mêmes limites de fréquence. Aucun moyen de paiement n’est
collecté ou débité ; l’écran affiche « Aucun montant débité ». Le bouton
« Réserver » déclenche la réservation, confirmée en instantané ou en attente
d’acceptation du voyageur.

Les états vides précisent le filtre courant et proposent « Rechercher votre
prochain trajet ». Les sélecteurs de départ et d’arrivée sont des écrans plein
écran avec recherche et suggestions, ouverts avec le clavier. Le calendrier est
également plein écran et désactive les dates passées.

L’onglet **Messages** et les conversations exigent une connexion. Chaque
expéditeur peut contacter le voyageur avant réservation ; une conversation
unique est conservée par trajet et expéditeur, puis réutilisée et associée à
la réservation sans perdre l’historique. Seuls l’expéditeur et le voyageur
peuvent consulter ou envoyer des messages. La liste est triée par dernier
message et affiche les non-lus ; l’historique est paginé et actualisé
périodiquement, sans WebSocket. Un participant peut signaler un message reçu
ou la conversation depuis son menu, ou bloquer l’autre participant. Le
blocage interdit les nouveaux messages dans les deux sens. Le motif de
signalement est obligatoire, le commentaire est facultatif (500 caractères
maximum), le signalement reste privé et une même cible ne peut pas être
signalée deux fois par la même personne.

Le catalogue embarqué est mondial et provient de GeoNames `cities15000`. Il
comprend les identifiants GeoNames, les noms principaux, les noms français et
arabes disponibles, le pays et la population. Les résultats s’affichent sous la
forme « Ville, Pays », sont recherchables sans accents en français ou en arabe,
puis classés par correspondance (exacte, préfixe, partielle) et population
décroissante. L’application affiche l’attribution GeoNames. Publication et
recherche utilisent les mêmes identifiants de ville.

| Écran | Contenu essentiel |
| --- | --- |
| Accueil | Recherche de départ et d’arrivée par ville GeoNames, date, poids |
| Sélecteur de ville | Écran plein écran, suggestions globales, nom et pays localisés |
| Calendrier | Écran plein écran ; aucune date passée sélectionnable |
| Résultats | Trajets filtrés par les identifiants GeoNames, date, kilos et prix |
| Détail du trajet | Règles, lieux de remise, avis, bouton « Réserver » |
| Réservation | Écran plein : colis, récepteur, moyen de paiement inactif, récapitulatif et bouton unique |
| Suivi | Frise des états et prochaine action |
| Publication | Ville de départ et d’arrivée partagées avec la recherche |
| Vos trajets | Liste unique des trajets et réservations avec rôles, filtres, demandes à traiter, réponses non consultées et résumé calculé par l’API |
| Messages | Conversations privées par réservation, non-lus, historique paginé, envoi et signalement |

Accessibilité : contraste AA, cibles de 44 pt, lecteur d’écran, états jamais signalés par la seule couleur.

## 7. Architecture technique

```
App Flutter (iOS, Android)    Web récepteur et admin
            \                  /
             API REST (NestJS, HTTPS) ← back-office Next.js
     /          |           |            \
PostgreSQL   Redis     Stockage S3   Services externes
             (files)    (photos)    Stripe, FCM, e-mail, SMS
```

Monolithe modulaire : `auth`, `users`, `trips`, `bookings`, `payments`, `messaging`, `reviews`, `notifications`, `disputes`, `admin`.

| Couche | Choix |
| --- | --- |
| Mobile | Flutter, Riverpod, go\_router |
| Web | Next.js/TypeScript ; appels au back-office uniquement via l’API, sans accès direct à la base |
| API | NestJS (TypeScript), Prisma, documentation OpenAPI |
| Données | PostgreSQL, Redis et BullMQ |
| Paiement et identité | Stripe Connect à venir ; vérification manuelle hors application pendant la bêta |
| Hébergement | Conteneurs dans une région européenne |
| Qualité | GitHub Actions, tests, Sentry, journaux structurés |

## 8. Modèle de données

| Table | Champs principaux |
| --- | --- |
| users | id, nom, email, téléphone, statut\_identité, motif de refus, rôle, état et motif de suspension |
| email\_otps | id, email\_key, code\_hash, essais, expiration, date\_consommation |
| otp\_send\_events | clés hachées de l'adresse et de l'IP, date d'envoi |
| refresh\_tokens | utilisateur, famille, hash, expiration, rotation, révocation |
| cities | id GeoNames, nom principal, code pays, population, identifiant de fuseau IANA |
| trips | id, voyageur\_id, départ/arrivée (identifiants de villes), date/heure locale de départ et d’arrivée, date\_vol UTC, numéro\_vol, instant\_booking (false par défaut), statut ; les anciens champs de bagage sont conservés pour compatibilité |
| trip\_luggage\_options | id, trip\_id, type (HOLD/CABIN/BACKPACK), mode (FULL/PER\_KILO), poids maximal ou kilos total/restant, prix fixe ou prix au kilo ; unicité (trip\_id, type) |
| bookings | id, trip\_id, option\_bagage\_id, sender\_id, grams, transport\_amount\_cents, service\_fee\_cents, total\_amount\_cents, declared\_value\_cents, statut, prise\_en\_charge, expires\_at, sender\_viewed\_at, inspection\_refusal\_reason |
| recipients | id, booking\_id, nom, téléphone, email |
| booking\_delivery\_codes | booking\_id, hash du code, expiration, erreurs cumulées, envois réussis |
| delivery\_code\_email\_sends | booking\_id, date de chaque envoi réussi |
| booking\_disputes | booking\_id, auteur, motif, date d’ouverture, décision définitive, note interne et administrateur |
| parcel\_items | id, booking\_id, description, catégorie, valeur déclarée |
| payments | id, booking\_id, payment\_intent\_id, transfer\_id, statut |
| conversations | id, trip\_id, sender\_id, traveler\_id, date ; unicité (trip\_id, sender\_id) |
| messages | id, conversation\_id, auteur\_id, texte, lu\_le, date |
| message\_reports | conversation, message facultatif, auteur, motif, commentaire, résultat, note interne et administrateur |
| admin\_sessions | administrateur, hash du jeton opaque, expiration à 30 minutes, révocation |
| admin\_audit\_logs | acteur, action, type et identifiant de cible, date ; notes internes séparées |
| user\_blocks | blocker\_id, blocked\_id, date |
| reviews | id, booking\_id, auteur\_id, cible\_id, note, texte |
| disputes | id, booking\_id, motif, preuves, décision |
| audit\_log | id, acteur, action, objet, date |

Montants en centimes. La migration crée une option « Au kilo » correspondant
aux champs historiques de chaque trajet et lie les réservations existantes à
cette option, sans supprimer les colonnes historiques. Le tarif de frais est
configuré par `BOOKING_FEE_RATE_BASIS_POINTS` (1 500 par défaut). Pour le mode
au kilo, le transport est arrondi au centime depuis `(prixKgCentimes × grammes
+ 500) / 1 000` ; les frais sont arrondis depuis `(transportCentimes × tauxBps
+ 5 000) / 10 000`. Pour un bagage complet, le prix fixe constitue le transport.
L’API est l’unique autorité de calcul ; elle enregistre les trois montants dans
la réservation et fournit le devis affiché par l’application.

Les instants de départ sont stockés en UTC ; les chaînes de départ et d’arrivée conservent les heures murales locales saisies pour
chaque ville. La conversion du départ utilise le fuseau IANA GeoNames de la
ville d’origine ; une heure locale inexistante lors d’un changement d’heure
est refusée.

## 9. API principale

| Route | Rôle |
| --- | --- |
| `POST /api/v1/auth/register/email-code/request`, `POST /api/v1/auth/register/email-code/verify` | Demander et vérifier le code d’inscription |
| `POST /api/v1/auth/register` | Créer un compte après vérification de l’adresse e-mail |
| `POST /api/v1/auth/password/login` | Connexion par e-mail et mot de passe |
| `POST /api/v1/auth/password/reset/request`, `POST /api/v1/auth/password/reset` | Demander le code et réinitialiser le mot de passe |
| `POST /api/v1/auth/refresh` | Rotation du jeton de rafraîchissement |
| `GET /api/v1/me` | Profil du compte authentifié |
| `POST /api/v1/me/identity-verification` | Demander ou renouveler une demande de vérification manuelle |
| `GET /api/v1/trips/search` | Recherche publique par `originCityId` et `destinationCityId`, sans authentification ni données personnelles |
| `GET /api/v1/trips/{id}` | Détail public, sans authentification ni données personnelles |
| `GET /api/v1/trips/{id}/quote?grams={grammes}` | Devis serveur pour une option compatible, frais inclus |
| `GET /api/v1/travelers/{id}`, `GET /api/v1/travelers/{id}/photo` | Profil et photo publics, champs explicitement autorisés uniquement |
| `POST /api/v1/trips` | Publier un trajet avec au moins une option de bagage unique par type ; authentification et identité vérifiée requises ; `instantBooking` est facultatif et désactivé par défaut |
| `GET /api/v1/me/trips?filter=UPCOMING\|PAST\|CANCELLED` | Trajets filtrés et résumé (`estimatedEarningsCents`, `totalTrips`) du voyageur connecté |
| `GET /api/v1/me/activity-summary` | Compteurs de demandes reçues à traiter, réponses envoyées non consultées et messages non lus |
| `POST /api/v1/trips/{id}/cancel` | Annuler son trajet s'il n'a pas de réservation acceptée |
| `POST /api/v1/bookings` | Réserver une option du trajet : authentification et identité vérifiée de l’expéditeur et du voyageur, option, kilos, contenu et e-mail du récepteur obligatoires ; l’API calcule et persiste les montants ; message facultatif envoyé dans la conversation du trajet ; l’option du trajet décide entre acceptation instantanée et demande de 24 h |
| `GET /api/v1/me/bookings/sent`, `GET /api/v1/me/bookings/received` | Lister les demandes envoyées ou reçues |
| `POST /api/v1/me/bookings/sent/mark-responses-seen` | Marquer comme consultées les réponses de réservation visibles par l’expéditeur |
| `GET /api/v1/bookings/{id}` | Consulter une réservation, participants uniquement |
| `POST /api/v1/bookings/{id}/accept`, `/reject`, `/cancel`, `/refuse-at-inspection` | Décider ou annuler, participants uniquement ; acceptation et restitution de capacité réalisées dans une transaction |
| `POST /api/v1/bookings/{id}/pickup` | Voyageur : confirmer la prise en charge après inspection et envoyer le code au récepteur |
| `POST /api/v1/bookings/{id}/delivery-code/resend` | Voyageur : envoyer un nouveau code sous les limites de fréquence et de réservation |
| `POST /api/v1/bookings/{id}/confirm-delivery` | Voyageur : vérifier le code fourni par le récepteur et marquer la livraison |
| `POST /api/v1/bookings/{id}/disputes` | Expéditeur ou voyageur : ouvrir un litige après prise en charge, motif obligatoire |
| `POST /api/v1/admin/auth/login`, `GET /api/v1/admin/auth/me`, `POST /api/v1/admin/auth/logout` | Session d’administration opaque de 30 minutes ; connexion avec le compte existant |
| `/api/v1/admin/identity`, `/api/v1/admin/reports`, `/api/v1/admin/disputes`, `/api/v1/admin/suspensions`, `/api/v1/admin/audit` | Routes d’administration ; rôle vérifié sur chaque requête et actions auditées |
| `POST /api/v1/bookings/{id}/reviews` | Avis après la clôture (hors de cette tranche) |
| `POST /bookings/{id}/pay` | Réservé à une tranche future ; aucun paiement n’est créé dans le périmètre actuel |
| `GET /api/v1/me/messages/conversations?page&limit` | Conversations du compte, triées par activité récente avec compteur de non-lus |
| `POST /api/v1/me/messages/trips/{tripId}/conversation` | Ouvrir ou reprendre la conversation privée avant/après réservation |
| `GET /api/v1/messages/conversations/{conversationId}/messages?beforeId&limit`, `POST /api/v1/messages/conversations/{conversationId}/messages` | Historique paginé et envoi ; participants uniquement |
| `POST /api/v1/messages/conversations/{conversationId}/reports`, `POST /api/v1/messages/conversations/{conversationId}/block` | Signalement privé et blocage ; participants uniquement |
| `GET /api/v1/bookings/{id}/messages`, `POST /api/v1/bookings/{id}/messages`, `POST /api/v1/bookings/{id}/reports` | Routes de compatibilité vers la conversation associée à la réservation |
| `POST /webhooks/stripe` | Événements de paiement |

**Périmètre actuel** : aucune création de paiement, collecte de carte ou d’IBAN,
capture, retenue, remboursement financier ou versement n’est effectuée. Un
refus à l’inspection annule la réservation et restitue uniquement la capacité
du trajet ; le paiement éventuel reste à concevoir et à implémenter.

## 10. Paiement et sécurité

- Paiement avec 3-D Secure, encaissé par la plateforme, puis transfert au voyageur après validation (modèle « separate charges and transfers »).
- Stripe limite la rétention des fonds en versement manuel à [90 jours dans la plupart des pays](https://docs.stripe.com/connect/manual-payouts). Faire confirmer le montage retenu par Stripe et un juriste.
- Les voyageurs doivent résider dans un pays pris en charge par Stripe Connect ; l’ouverture mondiale du catalogue ne signifie pas que les paiements sont disponibles dans chaque pays.
- La réservation des kilos et leur restitution utilisent des transactions avec verrou et mise à jour conditionnelle pour empêcher les dépassements de capacité ou les restitutions en double. Le refus à l’inspection reste disponible après acceptation instantanée.
- Mot de passe d’au moins 10 caractères, haché avec Argon2id. La connexion
  applique une limite de 10 essais par adresse et 30 par IP sur 15 minutes ;
  les compteurs conservent uniquement des identifiants hachés.
- Code de vérification/réinitialisation à 6 chiffres, haché avec un secret
  serveur, valable 10 minutes, à usage unique et limité à 5 essais. Les
  demandes sont limitées à une par adresse par minute, 5 par heure et adresse,
  et 10 par heure et IP.
- Limites d'envoi : une demande par adresse toutes les 60 secondes, 5 par heure et adresse, 10 par heure et IP. Les clés IP et e-mail des compteurs sont hachées.
- Jeton d'accès JWT valable 15 minutes ; jeton de rafraîchissement opaque valable 30 jours, stocké haché et renouvelé à chaque usage. La réutilisation d'un ancien jeton révoque sa famille.
- Le code n'est affiché dans les journaux qu'en développement ; en production, l'envoi passe par SMTP et aucun code ne doit être journalisé.
- La connexion e-mail ne remplace pas la vérification d'identité.
- Contrôle d'accès par réservation, limitation de débit et chiffrement. Le
  rôle administrateur est attribué uniquement par une commande exécutée sur
  le serveur ; aucune inscription ou promotion publique n’existe.
- Une conversation est unique par trajet et expéditeur, peut précéder une réservation et lui est associée ensuite sans perte d’historique. L’accès est réservé à l’expéditeur et au voyageur ; l’ouverture est limitée à 10 nouvelles conversations par heure et l’envoi à 10 messages par minute et par utilisateur. La lecture marque comme lus les messages de la page affichée ; listes et conversations sont actualisées périodiquement, sans WebSocket.
- Un participant peut bloquer l’autre ; aucun nouveau message n’est alors accepté dans l’un ou l’autre sens. Les signalements sont limités à 20 par minute. Ils exigent un motif (arnaque/paiement hors application, objet interdit, insultes/harcèlement ou autre), acceptent un commentaire facultatif de 500 caractères maximum et ne sont pas communiqués à l’autre participant. Un auteur ne peut pas signaler deux fois la même conversation ou le même message.

### Administration et modération

- L’application web Next.js/TypeScript est en français et ne communique qu’avec
l’API. Chaque route `/api/v1/admin/*` vérifie en base le rôle administrateur,
l’état du compte et une session opaque dont le hash est stocké, valable
30 minutes. Le back-office utilise un cookie `HttpOnly`, `SameSite=Strict`,
`Secure` en production, et une protection CSRF sur les écritures.
- Le premier administrateur est un compte existant promu par une commande
serveur auditée ; la route d’inscription publique ne peut jamais attribuer
le rôle. Aucune clé ou aucun secret n’est stocké dans Git.
- Identité : états `UNVERIFIED`, `PENDING`, `VERIFIED` et `REJECTED`. Le motif
de refus est enregistré ; l’utilisateur peut refaire une demande. Pendant
la bêta, le contrôle est manuel hors application et aucun document n’est
collecté ou conservé.
- Signalements : la liste ne donne pas accès aux conversations complètes. Une
fiche de message contient uniquement le message signalé et au plus trois
messages de contexte de chaque côté ; une fiche de conversation se limite
aux dix derniers messages. La clôture est « traité » ou « rejeté » avec une
note interne obligatoire.
- Litiges : la clôture définitive exige une décision « livrée » ou « annulée »
et une note interne obligatoire. Seule la décision est envoyée aux
participants dans la conversation ; la note reste privée. Une annulation
restitue la capacité uniquement si le trajet n’a pas eu lieu et si la prise
en charge n’a pas été enregistrée.
- Suspension : motif obligatoire et réactivation possible. Les jetons de
rafraîchissement et sessions d’administration sont révoqués ; les requêtes
authentifiées sont bloquées et les trajets exclus de la recherche. Les
réservations en cours ne sont jamais annulées automatiquement et restent
visibles dans le dossier administrateur.
- Toute connexion ou action d’administration est journalisée (acteur, action,
cible, date). Un administrateur ne peut ni examiner ni traiter un dossier
qui le concerne.

## 11. Exigences non fonctionnelles

- Réponse de l’API sous 500 ms pour 95 % des requêtes.
- Disponibilité visée de 99,5 %, sauvegarde quotidienne avec test de restauration.
- Android et iOS : versions à fixer selon les publics ciblés.
- Catalogue géographique : téléchargement GeoNames `cities15000.zip`,
  `alternateNamesV2.zip` et `countryInfo.txt` depuis
  `https://download.geonames.org/export/dump/`, génération de l’asset mobile et
  des migrations avec `apps/api/scripts/generate-geonames-data.py`. Les fuseaux
  horaires IANA du jeu GeoNames permettent de convertir l’heure locale de
  départ en instant UTC sans dépendre du fuseau du téléphone.
  Les données sont sous licence Creative Commons Attribution (CC-BY) ;
  conserver l’attribution dans l’application. Une migration de données
  existantes n’associe automatiquement que les noms de ville non ambigus ; les
  anciennes chaînes ambiguës restent visibles mais sans identifiant jusqu’à
  correction explicite. Ne pas modifier une migration déjà appliquée : toute
  mise à jour ultérieure du catalogue doit ajouter une nouvelle migration.

## 12. Feuille de route

Estimation indicative pour un développeur à plein temps.

| Phase | Durée | Livrable |
| --- | --- | --- |
| 0. Validation | 3 semaines | Entretiens, avis juridique, maquettes |
| 1. Socle | 3 semaines | Comptes, identité, design system |
| 2. Mise en relation | 4 semaines | Trajets, recherche, réservation, messages |
| 3. Transaction | 4 semaines | Paiement, inspection, code, litiges |
| 4. Finition | 3 semaines | Avis, back-office, tests, sécurité |
| 5. Bêta et stores | 3 semaines | 30 à 50 utilisateurs, publication |

**Indicateurs** : trajets publiés, demandes acceptées, livraisons validées, taux de litige, utilisateurs qui reviennent.

**Critère de sortie du MVP** : un envoi complet réussit, et chaque annulation, refus et litige aboutit au bon remboursement.
