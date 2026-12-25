# API SafarBag

Backend NestJS/TypeScript de SafarBag. Le socle comprend l'authentification par
code e-mail, les jetons d'accès/rafraîchissement et la réservation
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

## Authentification

- `POST /api/v1/auth/otp/request` avec `{ "email": "..." }` envoie un code à 6 chiffres.
- `POST /api/v1/auth/otp/verify` avec `{ "email": "...", "code": "123456" }` retourne un jeton d'accès de 15 minutes et un jeton de rafraîchissement de 30 jours.
- `POST /api/v1/auth/refresh` avec `{ "refreshToken": "..." }` consomme le jeton et le remplace. La réutilisation d'un ancien jeton révoque toute sa famille.
- `GET /api/v1/me` nécessite `Authorization: Bearer <accessToken>` et retourne le statut d'identité du compte.

Les codes expirent après 10 minutes et 5 essais incorrects invalident le code.
Les envois sont limités à un par adresse toutes les 60 secondes, 5 par heure et
adresse et 10 par heure et IP. En développement et test, le code est écrit dans
la console ; en production, l'application exige un SMTP configuré et n'écrit
jamais le code dans les journaux. Configurez `SMTP_HOST`, `SMTP_PORT`,
`SMTP_SECURE`, `SMTP_USER`, `SMTP_PASSWORD` et `SMTP_FROM` avant tout démarrage en
production.

La connexion par e-mail prouve le contrôle de l'adresse, **pas l'identité**.
L'identité reste `UNVERIFIED` jusqu'à la vérification séparée ; elle est toujours
requise pour publier ou réserver.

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

Le service de réservation vérifie l'identité confirmée de l'expéditeur. Les
routes de réservation ne sont pas encore exposées ; lors de leur ajout, elles
devront dériver l'identifiant utilisateur du JWT validé et ne jamais faire
confiance à un identifiant fourni dans le corps HTTP.

Les paramètres économiques, le corridor, l'expiration des demandes, les
prestataires d'identité/paiement et la politique de remboursement restent à
confirmer avant d'implémenter les transitions financières.
