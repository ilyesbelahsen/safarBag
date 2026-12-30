# API SafarBag

Backend NestJS/TypeScript de SafarBag. Le socle comprend l'authentification
par mot de passe, la vérification par code e-mail, les jetons d'accès/rafraîchissement et la réservation
transactionnelle de capacité.

## Prérequis

- Node.js 22.22.3 ou supérieur
- npm 10 ou supérieur
- Podman avec le fournisseur `podman compose`

## Démarrage local

Depuis la racine du dépôt, lancez PostgreSQL. Le mot de passe du compose est
réservé au développement local et le port est lié à l'interface loopback :

```powershell
podman compose up -d
```

Depuis `apps/api` :

```powershell
npm ci
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
# Remplacer JWT_ACCESS_SECRET et AUTH_HASH_SECRET par deux secrets aléatoires distincts (32 caractères minimum).
npm run prisma:migrate:deploy
npm run start:dev
```

L'URL de santé est `GET http://localhost:3000/api/v1/health`. La documentation
OpenAPI est exposée en dehors de l'environnement `production` à
`http://localhost:3000/docs`.

Pour appeler l'API depuis un aperçu Flutter Web sur le réseau local, définissez
`CORS_ORIGINS` dans `.env` avec l'origine exacte du navigateur, par exemple
`http://<IP_DU_PC>:8080` (remplacez `<IP_DU_PC>` par l'adresse IPv4 du PC).
Plusieurs origines peuvent être séparées par des virgules. Les jokers (`*`)
sont refusés.

Le déploiement de bêta avec Docker, proxy HTTPS, migrations et sauvegardes est
décrit dans [la procédure de déploiement](../../docs/deploiement-beta.md).

## Authentification

- `POST /api/v1/auth/register/email-code/request` demande un code de vérification.
- `POST /api/v1/auth/register/email-code/verify` échange l'adresse et le code à 6 chiffres contre un jeton de vérification temporaire.
- `POST /api/v1/auth/register` crée un compte après vérification de l'adresse ; le corps contient le jeton, le prénom, le nom, la date de naissance, la civilité, le téléphone et un mot de passe.
- `POST /api/v1/auth/password/login` avec `{ "email": "...", "password": "..." }` retourne un jeton d'accès et un jeton de rafraîchissement.
- `POST /api/v1/auth/password/reset/request` demande un code de réinitialisation. La réponse ne révèle pas si un compte existe.
- `POST /api/v1/auth/password/reset` valide le code et définit le nouveau mot de passe ; les comptes historiques peuvent définir leur premier mot de passe de cette manière.
- `POST /api/v1/auth/refresh` avec `{ "refreshToken": "..." }` consomme le jeton et le remplace. La réutilisation d'un ancien jeton révoque toute sa famille.
- `GET /api/v1/me` nécessite `Authorization: Bearer <accessToken>` et retourne le statut d'identité du compte.

Les mots de passe doivent contenir au moins 10 caractères et sont hachés avec
Argon2id. Les essais de connexion sont limités à 10 par adresse et 30 par IP
sur 15 minutes. Les codes expirent après 10 minutes et 5 essais incorrects
invalident le code.
Les envois sont limités à un par adresse toutes les 60 secondes, 5 par heure et
adresse et 10 par heure et IP. En développement, le code est écrit dans la
console ; dans tous les autres environnements, il n'est jamais écrit dans les
journaux. En production, l'application exige un SMTP configuré. Configurez
`SMTP_HOST`, `SMTP_PORT`, `SMTP_SECURE`, `SMTP_USER`, `SMTP_PASSWORD` et
`SMTP_FROM` avant tout démarrage en production.

La vérification par e-mail prouve le contrôle de l'adresse, **pas l'identité**.
Le compte peut demander une vérification manuelle avec
`POST /api/v1/me/identity-verification`. Son statut passe à `PENDING` ; après
un refus motivé, il peut envoyer une nouvelle demande. Une identité `VERIFIED`
reste requise pour publier ou réserver.

Pour les tests locaux uniquement, après avoir créé un compte avec le parcours
d'inscription et vérifié son adresse par code, une commande réservée à
`NODE_ENV=development` peut marquer ce compte comme
vérifié :

```powershell
$env:NODE_ENV = "development"
npm run dev:verify-user -- test@example.com
```

La commande refuse de s'exécuter en production et ne crée pas de compte.

## Administration

Les routes `/api/v1/admin/*` exigent une session d’administration et contrôlent
en base le rôle `ADMIN`, l’état du compte et la session à chaque requête. La
session opaque expire après 30 minutes ; le back-office la conserve dans un
cookie `HttpOnly` et protège les écritures contre les requêtes CSRF.

Il n’existe aucune inscription administrateur. Pour créer le premier
administrateur, inscrivez d’abord un compte normal, vérifiez son e-mail et
définissez son mot de passe, puis
exécutez depuis `apps/api` sur un serveur autorisé :

```powershell
npm run prisma:generate
npm run admin:grant -- --email admin@example.com --actor "opérateur ou référence de ticket"
```

La commande n’accepte qu’un compte SafarBag existant et consigne l’action dans
`admin_audit_logs`. N’ajoutez jamais de secret au dépôt. Les détails de
lancement de l’interface se trouvent dans
[apps/admin/README.md](../admin/README.md).

- Identité : les comptes demandent leur vérification depuis l’application
  mobile ; la décision et le motif de refus sont gérés manuellement. Aucun
  document d’identité n’est téléversé ni conservé.
- Signalements : la fiche expose uniquement le message signalé avec au plus
  trois messages avant et après, ou les dix derniers messages pour un
  signalement de conversation. La note de modération reste privée.
- Litiges : la clôture définitive exige une note interne ; seul le résultat
  est publié dans la conversation. Une capacité est restituée seulement si le
  trajet est futur et si aucune prise en charge n’a été enregistrée.
- Suspension : elle révoque les jetons de rafraîchissement et les sessions
  d’administration du compte, bloque ses requêtes authentifiées et masque ses
  trajets de la recherche. Les réservations en cours ne sont pas annulées et
  restent visibles dans la fiche d’administration.

## Trajets

- `POST /api/v1/trips` publie un trajet pour l'utilisateur authentifié ; seul un
  compte `VERIFIED` est accepté.
- `GET /api/v1/trips/search?departure=Paris&arrival=Lyon&date=2027-01-15&grams=2500&page=1&limit=20`
  recherche les trajets publiés. `grams` et `totalGrams` sont en grammes
  entiers ; la date de recherche est au format `YYYY-MM-DD`.
- `GET /api/v1/trips/:id` retourne les informations publiques d'un trajet publié.
- `GET /api/v1/me/trips` liste les trajets de l'utilisateur authentifié.
- `POST /api/v1/trips/:id/cancel` annule un trajet appartenant à l'utilisateur,
  uniquement s'il n'a pas de réservation acceptée.

La recherche et le détail n'exposent ni l'identifiant, ni l'e-mail, ni le statut
d'identité du voyageur. La création refuse les dates passées, un poids nul ou
négatif, et les prix négatifs. Le prix zéro reste possible.

## Vérifications

```powershell
npm test
npm run test:e2e
npm run test:integration
npm run build
npm run lint
```

Le test d'intégration requiert la base démarrée, le fichier `.env` configuré et
la migration appliquée. Les tests de réservation et d'authentification créent
des données temporaires isolées puis les nettoient.
Pour arrêter PostgreSQL sans supprimer son volume de données : `npm run db:down`.

## Réservations

`BookingsService.request` crée une demande sans bloquer la capacité. À
l'acceptation, `BookingsService.accept` vérifie le rôle du voyageur, réclame la
transition `REQUESTED → ACCEPTED` et décrémente les grammes par une mise à jour
conditionnelle (`remainingGrams >= demande`), dans une même transaction SQL.
Une capacité insuffisante annule aussi la transition d'état. Les poids sont
stockés en grammes entiers et les prix en centimes, jamais en nombres flottants.

L’API est l’unique autorité pour la réservation et les montants. Les
identifiants de compte sont toujours dérivés du JWT authentifié, jamais d’un
identifiant fourni par l’application.
