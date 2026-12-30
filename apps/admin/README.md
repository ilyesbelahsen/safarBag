# SafarBag administration

Back-office Next.js/TypeScript, interface en français. Il ne se connecte
jamais directement à PostgreSQL : les pages passent par les routes serveur de
l’application, qui transmettent les requêtes à l’API SafarBag. L’API contrôle
le rôle `ADMIN` à chaque appel.

## Prérequis et lancement local

- Node.js 22 ou supérieur et npm 10 ou supérieur
- L’API SafarBag démarrée et sa migration d’administration appliquée

Depuis `apps/admin` :

```powershell
npm ci
if (-not (Test-Path .env.local)) { Copy-Item .env.example .env.local }
npm run dev
```

Le back-office démarre sur `http://localhost:3001` (l’API reste sur le port
3000). La commande de production `npm start` utilise également le port 3001.
L’URL côté serveur est configurable avec `SAFARBAG_API_URL` (par défaut
`http://localhost:3000/api/v1`). Ne préfixez pas cette variable par
`NEXT_PUBLIC_` : l’adresse de l’API est utilisée exclusivement côté serveur.

## Premier administrateur

1. Créez un compte SafarBag normal, vérifiez son adresse e-mail et définissez
   son mot de passe. Aucun
   formulaire ou endpoint d’inscription administrateur n’existe.
2. Depuis `apps/api`, appliquez les migrations et générez Prisma Client :

   ```powershell
   npm run prisma:migrate:deploy
   npm run prisma:generate
   ```

3. Sur un serveur de confiance, attribuez le rôle à ce compte avec la commande
   documentée dans le [README de l’API](../api/README.md) :

   ```powershell
   npm run admin:grant -- --email admin@example.com --actor "opérateur ou référence de ticket"
   ```

   La commande ne crée pas de compte et journalise l’attribution. Elle doit
   être exécutée par un opérateur autorisé ayant accès au serveur et à la base.
4. Connectez-vous avec l’e-mail et le mot de passe existants.

## Sécurité

- Le cookie de session est `HttpOnly`, `SameSite=Strict` et limité à 30 minutes ;
  le flag `Secure` est activé en production. Le jeton de session n’est jamais
  transmis au navigateur JavaScript.
- Les écritures vérifient l’origine et un jeton CSRF à double soumission.
- La session est opaque et sa valeur n’est stockée qu’hachée par l’API. Une
  déconnexion la révoque côté serveur.
- En production, publiez le back-office uniquement en HTTPS et configurez
  `SAFARBAG_API_URL` dans l’environnement serveur.
- La vérification d’identité est manuelle pendant la bêta : ne demandez,
  téléversez ou stockez aucune pièce d’identité dans le back-office ou
  l’application.

## Tests et build

```powershell
npm test
npm run build
```

Pour le déploiement de production avec Docker et proxy HTTPS, suivre
[la procédure de déploiement bêta](../../docs/deploiement-beta.md).
