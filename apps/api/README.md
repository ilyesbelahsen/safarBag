# API Passe-Valise

Socle backend NestJS/TypeScript du MVP. Le périmètre implémenté est volontairement
limité à la structure de l'API, au modèle PostgreSQL initial et à la réservation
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
npm run prisma:migrate:deploy
npm run start:dev
```

L'URL de santé est `GET http://localhost:3000/api/v1/health`. La documentation
OpenAPI est exposée en dehors de l'environnement `production` à
`http://localhost:3000/docs`.

## Vérifications

```powershell
npm test
npm run test:e2e
npm run test:integration
npm run build
npm run lint
```

Le test d'intégration requiert la base démarrée, le fichier `.env` configuré et
la migration appliquée. Il crée des données temporaires isolées puis les nettoie.
Pour arrêter PostgreSQL sans supprimer son volume de données : `npm run db:down`.

## Réservations

`BookingsService.request` crée une demande sans bloquer la capacité. À
l'acceptation, `BookingsService.accept` vérifie le rôle du voyageur, réclame la
transition `REQUESTED → ACCEPTED` et décrémente les grammes par une mise à jour
conditionnelle (`remainingGrams >= demande`), dans une même transaction SQL.
Une capacité insuffisante annule aussi la transition d'état. Les poids sont
stockés en grammes entiers et les prix en centimes, jamais en nombres flottants.

Le service vérifie l'identité confirmée de l'expéditeur. Il n'est pas encore
exposé par un contrôleur : aucun endpoint de création de réservation ne doit
faire confiance à un identifiant d'utilisateur fourni dans le corps HTTP. Il
sera raccordé après la mise en place de l'authentification et d'une identité
issue d'un jeton validé.

Les paramètres économiques, le corridor, l'expiration des demandes, les
prestataires d'identité/paiement et la politique de remboursement restent à
confirmer avant d'implémenter les transitions financières.
