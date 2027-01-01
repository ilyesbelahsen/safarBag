# Notifications push SafarBag

Les notifications utilisent des aperçus génériques : le texte des messages, les
raisons de litige et les données personnelles ne sont jamais inclus dans les
notifications système. L’API enregistre les jetons par compte et les retire à
la déconnexion. Les événements restent dans la file PostgreSQL jusqu’à
l’acceptation par FCM, avec reprises exponentielles en cas d’erreur.

## Firebase

1. Créer ou sélectionner le projet Firebase de l’environnement et activer
   Firebase Cloud Messaging ainsi que l’API FCM HTTP v1.
2. Enregistrer les applications avec les identifiants exacts :
   - Android : `com.safarbag.safarbag_mobile`
   - iOS : `com.safarbag.safarbagMobile`
3. Dans les paramètres du projet, relever l’API key, le project ID, le sender
   ID et les deux app IDs. Ce sont des paramètres client publics, pas des
   identifiants de service. L’application transmet l’identifiant Firebase
   Installation obtenu par FCM à l’API.
4. Créer un compte de service dédié à l’API avec le rôle minimal permettant
   l’envoi FCM. Fournir son JSON au processus API dans le secret
   `FIREBASE_SERVICE_ACCOUNT_JSON`. Ne pas ajouter ce JSON, une clé privée,
   `GoogleService-Info.plist` ou `google-services.json` au dépôt.
5. Déployer la migration Prisma avant de démarrer l’API. En production,
   l’API refuse de démarrer si `FIREBASE_SERVICE_ACCOUNT_JSON` est absent ou
   mal formé. En développement sans FCM, laisser cette variable vide dans
   `.env`. Si FCM est activé, sa valeur doit être le JSON complet du compte de
   service (avec `project_id`, `client_email` et `private_key`), et non l’API
   key ou le contenu d’un fichier de configuration mobile. Sans identifiants
   serveur, les événements restent en attente.

## Apple Developer et APNs

1. Dans Apple Developer, activer la capacité **Push Notifications** pour
   l’identifiant `com.safarbag.safarbagMobile`. Le projet Xcode active aussi
   les modes **Background fetch** et **Remote notifications**.
2. Créer une clé d’authentification APNs, télécharger le fichier `.p8` et
   conserver son Key ID et le Team ID Apple.
3. Dans Firebase Console, ouvrir les paramètres de l’application iOS et
   téléverser cette clé APNs en renseignant le Key ID et le Team ID.
4. Régénérer le profil de provisioning App Store après l’activation de la
   capacité. Vérifier que l’intégration App Store Connect et le profil utilisés
   par Codemagic ciblent le même Bundle ID et incluent l’entitlement APNs.
5. Garder le fichier `.p8` hors du dépôt et ne pas l’intégrer à l’application.

## Codemagic

Créer le groupe d’environnement `firebase-push` et y définir
`FIREBASE_IOS_API_KEY`, `FIREBASE_ANDROID_API_KEY`, `FIREBASE_PROJECT_ID`,
`FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_IOS_APP_ID` et
`FIREBASE_ANDROID_APP_ID` avec les valeurs publiques du projet. Les clés API
peuvent différer entre les deux applications. Le workflow iOS transmet la clé
iOS et les valeurs communes à Flutter via `--dart-define`; une compilation
Android doit transmettre la clé Android et son App ID.
Le compte de service Firebase serveur et la clé APNs ne doivent pas être placés
dans ce groupe de build mobile.

Les builds locaux peuvent fournir ces `--dart-define` pour la plateforme ciblée. Sans
configuration Firebase, l’application reste utilisable, mais les notifications
push ne sont pas activées.
