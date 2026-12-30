# Déploiement de la bêta SafarBag

Cette procédure déploie l'API NestJS, le back-office Next.js, PostgreSQL et
Caddy sur un hôte Linux avec Docker Compose. Caddy termine TLS et obtient
automatiquement les certificats HTTPS. Aucun port PostgreSQL, API ou admin
n'est publié directement sur Internet.

## 1. Préparer l'hôte et le DNS

1. Installer Docker Engine avec le plugin Docker Compose.
2. Créer un enregistrement DNS `A` pour le domaine de l'application vers
   l'adresse publique du serveur. N'ajouter un enregistrement `AAAA` que si
   l'hôte est réellement joignable en IPv6.
3. Autoriser les ports TCP 80 et 443 (et UDP 443 pour HTTP/3) dans le pare-feu
   et chez l'hébergeur. Garder PostgreSQL (5432), l'API (3000) et l'admin
   (3001) privés.
4. Cloner le dépôt et se placer à sa racine.

## 2. Configurer les secrets et le domaine

Copier le modèle local, ignoré par Git :

```sh
cp deploy/.env.production.example deploy/.env.production
chmod 600 deploy/.env.production
```

Définir dans `deploy/.env.production` :

- `DOMAIN` : domaine DNS public, sans schéma ni chemin.
- `POSTGRES_DB`, `POSTGRES_USER` et `POSTGRES_PASSWORD`.
- `DATABASE_URL` : même base, avec le mot de passe encodé pour une URL. Le
  modèle utilise un mot de passe hexadécimal, qui ne nécessite pas d'encodage.
- `JWT_ACCESS_SECRET` et `AUTH_HASH_SECRET` : deux valeurs aléatoires distinctes
  d'au moins 32 octets.
- `SMTP_HOST`, `SMTP_PORT`, `SMTP_SECURE`, `SMTP_USER`, `SMTP_PASSWORD` et
  `SMTP_FROM`.

Générer les secrets sur le serveur avec `openssl rand -hex 32`. Ne pas coller
de secrets dans un ticket, le dépôt ou les journaux. Le fichier réel
`.env.production` est ignoré par Git. Le fichier d'exemple ne contient que des
valeurs de remplacement.

## 3. Construire et démarrer

Depuis la racine du dépôt :

```sh
docker compose --env-file deploy/.env.production \
  -f deploy/compose.production.yaml up -d --build
```

Le service `migrate` attend que PostgreSQL soit prêt et exécute
`prisma migrate deploy` avant que l'API démarre. Une erreur de migration
bloque le démarrage de l'API au lieu de laisser tourner une version incohérente.
Caddy ne route que `/api/admin` vers Next.js, les autres `/api/*` vers l'API et
le reste vers le back-office. Ouvrir `https://<DOMAIN>` pour le back-office ;
l'application mobile utilise `https://<DOMAIN>/api/v1/`.

L'API rejoint aussi un réseau de sortie non publié pour pouvoir joindre le
serveur SMTP. Ce réseau n'expose aucun port entrant ; l'API reste joignable par
Caddy sur le réseau privé backend.

L'API ne fait confiance qu'à l'adresse exacte `172.31.0.2`, attribuée au
conteneur Caddy sur le réseau privé Compose. Le pool dynamique Docker est limité
à `172.31.0.128/25` pour réserver cette adresse fixe à Caddy. `TRUSTED_PROXY_IP`
est vérifiée en production et n'accepte ni `*`, ni une plage réseau. Ne pas
changer l'adresse du proxy ni le pool IPAM sans modifier conjointement le réseau
Compose et la configuration de l'API.

Contrôles utiles :

```sh
docker compose --env-file deploy/.env.production \
  -f deploy/compose.production.yaml ps
docker compose --env-file deploy/.env.production \
  -f deploy/compose.production.yaml logs --tail=100 api admin caddy migrate
```

## 4. Persistance des photos

Les photos de profil sont actuellement normalisées en JPEG puis stockées dans
la colonne `bytea` de PostgreSQL. Elles résident donc dans le volume persistant
`postgres_data`, pas dans la couche éphémère du conteneur API. Les sauvegardes
PostgreSQL ci-dessous contiennent aussi les photos. Ne supprimer ni le volume
ni les sauvegardes lors d'une mise à jour de conteneur.

## 5. Sauvegarder et restaurer PostgreSQL

Créer un dump personnalisé, horodaté et accessible uniquement au propriétaire :

```sh
bash deploy/backup-db.sh
```

Les fichiers sont écrits dans `deploy/backups/` (ignoré par Git). Copier les
copies hors de l'hôte et les chiffrer pour le stockage à long terme. Effectuer
des tests de restauration réguliers dans un environnement isolé.

La restauration remplace les objets de la base configurée et exige de taper
`RESTORE` explicitement :

```sh
bash deploy/restore-db.sh deploy/backups/safarbag-<horodatage>.dump
```

Remplacer `safarbag-<horodatage>.dump` par le nom réel du dump, sans taper les
chevrons.

Vérifier soigneusement le fichier et la base cible avant de confirmer. Faire
une sauvegarde de l'état courant avant toute restauration de production.

## 6. Signer l'APK de bêta hors de Git

Utiliser un JDK 17 ou supérieur (`keytool`). Créer une clé de bêta dans un
répertoire privé, en dehors du dépôt ; saisir les mots de passe aux invites
`keytool` et les conserver dans un gestionnaire de secrets :

```sh
mkdir -p "$HOME/.safarbag"
chmod 700 "$HOME/.safarbag"
keytool -genkeypair -v \
  -keystore "$HOME/.safarbag/safarbag-beta.p12" \
  -storetype PKCS12 \
  -alias safarbag-beta -keyalg RSA -keysize 3072 -validity 10000
```

La clé générée pour ce poste est conservée dans
`$HOME/.safarbag/safarbag-beta.p12`; son fichier de paramètres protégé par les
permissions Windows de l'utilisateur courant est
`$HOME/.safarbag/beta-signing.env`. Conserver une copie chiffrée et sûre de la
clé et de ses mots de passe : perdre la clé empêche de signer les mises à jour
compatibles de cette application.

Exporter dans l'environnement du terminal sans inscrire les mots de passe dans
l'historique du shell :

```sh
read -rsp 'Mot de passe du keystore : ' BETA_KEYSTORE_PASSWORD; echo
read -rsp 'Mot de passe de la clé : ' BETA_KEY_PASSWORD; echo
export BETA_KEYSTORE_PASSWORD BETA_KEY_PASSWORD
export BETA_KEYSTORE_PATH="$HOME/.safarbag/safarbag-beta.p12"
export BETA_KEY_ALIAS='safarbag-beta'
```

Sous PowerShell, remplacer `export NOM=...` par `$env:NOM = '...'` et utiliser
un chemin Windows pour `BETA_KEYSTORE_PATH`. Ne jamais utiliser la clé de
débogage pour une version de bêta. Gradle refuse `assembleRelease` si les quatre
variables ne sont pas fournies, et le `.gitignore` racine exclut les keystores,
fichiers `key.properties` et sauvegardes locales.

Pour charger localement le fichier de paramètres protégé dans PowerShell sans
afficher les mots de passe :

```powershell
Get-Content "$HOME\.safarbag\beta-signing.env" | ForEach-Object {
  $separator = $_.IndexOf('=')
  if ($separator -gt 0) {
    Set-Item "Env:$($_.Substring(0, $separator))" $_.Substring($separator + 1)
  }
}
```

Construire et vérifier l'APK :

```sh
cd apps/mobile
flutter build apk --release \
  --dart-define=API_BASE_URL=https://<DOMAIN>/api/v1/
apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk
```

Pour signer automatiquement dans GitHub Actions, configurer les secrets du
dépôt `BETA_KEYSTORE_BASE64`, `BETA_KEYSTORE_PASSWORD`, `BETA_KEY_ALIAS` et
`BETA_KEY_PASSWORD`, ainsi que la variable non secrète `BETA_API_BASE_URL`.
`BETA_KEYSTORE_BASE64` est le contenu Base64 du keystore privé. Le workflow ne
produit ni n'archive d'APK signé tant que ces secrets et l'URL ne sont pas
configurés ; le keystore n'est jamais commité.

## 7. Intégration continue

`.github/workflows/ci.yml` s'exécute sur les pull requests, les push vers
`main`/`feat/**` et manuellement. Il lance lint, tests et builds API/admin,
analyse et tests Flutter, build APK debug, et construit les images de
production. Avec les secrets de bêta configurés, il construit et publie
l'APK signé comme artefact de workflow.

Activer la protection de branche `main` sur les contrôles `api`, `admin`,
`mobile` et `container-images` avant d'autoriser les merges.

## 8. Mise à jour

Après revue du changement et sauvegarde :

```sh
git pull --ff-only
docker compose --env-file deploy/.env.production \
  -f deploy/compose.production.yaml up -d --build
```

Compose reconstruit les images, applique les migrations puis remplace les
conteneurs. Le volume PostgreSQL et les volumes de certificats Caddy restent en
place. Contrôler `ps` et les journaux avant de déclarer le déploiement terminé.
