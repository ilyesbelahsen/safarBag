# SafarBag : refonte du style (Flutter)

## 0. Consigne

Remplace **entièrement** le style actuel de `apps/mobile` par celui décrit ici. L'ancienne charte (corail, crème, Nunito) est abandonnée.

- Ne change ni la logique, ni l'API, ni la base, ni la navigation, ni les textes.
- Les valeurs viennent de l'analyse de deux captures (environ 402 × 874 dp). Les dimensions et la police sont des estimations.
- Si les captures sont jointes, elles priment sur ce document. Signale les écarts.
- Ne reprends aucun logo, nom, illustration ou contenu de l'application capturée.
- **Thème sombre uniquement.** Force le mode sombre et masque le réglage de thème.

## 1. Couleurs

| Token | Hex | Usage |
|---|---|---|
| `background` | `#131313` | Fond par défaut, profil |
| `backgroundSearch` | `#171B20` | Recherche, résultats, détail |
| `header` | `#2F2F30` | Barre à onglets supérieure |
| `card` | `#25282B` | Cartes de trajet et de contenu |
| `elevated` | `#30353A` | Feuilles, dialogues, menus |
| `navigation` | `#303030` | Barre inférieure |
| `navigationActive` | `#171819` | Fond de l'onglet actif |
| `input` | `#202326` | Champs de saisie |
| `accent` | `#A78BFA` | Liens, onglet actif, contours d'avatar |
| `action` | `#6D4AE0` | Boutons pleins, texte blanc |
| `selection` | `#54409E` | Sélection, badge secondaire |
| `onAction` | `#FFFFFF` | Texte sur bouton plein |
| `textPrimary` | `#F3F5FA` | Titres, contenu |
| `textSecondary` | `#BFC8D8` | Descriptions |
| `textMuted` | `#929BAA` | Détails |
| `textDisabled` | `#55585B` | Éléments désactivés seulement |
| `icon` | `#C4CEDD` | Icônes secondaires |
| `timeline` | `#D5DCE5` | Ligne d'itinéraire |
| `border` | `#353535` | Bordures générales |
| `borderCard` | `#3B3E41` | Contour des cartes |
| `divider` | `#292929` | Séparateurs |
| `success` | `#55C98B` | Vérifié, confirmé |
| `warning` | `#FF9566` | Disponibilité limitée, en attente |
| `badgeBg` / `badgeText` | `#E4D8FF` / `#301044` | Badge « Nouveau » |
| `error` | `#FF6B6B` | Erreurs (ajouté, absent des captures) |

Les boutons pleins utilisent toujours `action`, pas `accent` : le texte blanc y reste lisible.

## 2. Typographie

Police **Inter**, embarquée dans les assets (pas de téléchargement à l'exécution). Pour l'arabe, police de repli **Noto Sans Arabic**, embarquée aussi, sans interlettrage négatif.

| Style | Taille / interligne (sp) | Graisse | Interlettrage |
|---|---|---|---|
| `displayTitle` | 28 / 34 | 700 | -0,5 |
| `sectionTitle` | 24 / 30 | 700 | -0,3 |
| `price` | 22 / 27 | 700 | -0,3 |
| `identity` | 18 / 24 | 600 | 0 |
| `cardTitle` | 17 / 23 | 600 | 0 |
| `body` | 16 / 22 | 500 | 0 |
| `button` | 16 / 20 | 600 | 0 |
| `secondary` | 14 / 19 | 400 | 0 |
| `caption` | 12 / 16 | 500 | 0 |

## 3. Espacements, formes, ombres

- Espacements : 2, 4, 8, 12, 16, 20, 24, 32, 40, 48.
- Marge d'écran : 16. Entre cartes : 12. Entre sections : 32. Titre vers contenu : 20.
- Rayons : 8 (petit), 10 (badge), 12 (moyen), 18 (statistiques, barre de recherche), 20 (carte), 24 (grand), 999 (pilule).
- Bordures : 1 dp.
- Cartes et boutons **sans ombre**. Éléments flottants : `#40000000`, flou 8, décalage (0, 3).

## 4. Composants

Crée ces composants partagés et utilise-les partout.

**Barre supérieure à onglets** : hauteur 84 hors zone système, fond `header`, texte 16/600, actif `accent`, inactif `icon`, indicateur de 2 dp sous l'onglet actif. Écrans sans onglets : barre simple, retour et titre, fond de l'écran.

**Barre inférieure** : flottante, marge latérale 20, hauteur 68, rayon 35, fond `navigation`. Cinq entrées inchangées, icône 24, libellé 11/500. Actif : fond `navigationActive`, icône et libellé `accent`. Inactif : blanc. Respecte la zone système et ajoute une marge basse au contenu pour qu'il ne soit jamais masqué.

**Carte de trajet** : fond `card`, contour `borderCard`, rayon 20, marge interne 16.
```
08:00  ○  Ville de départ            Prix
4 h    │
12:00  ○  Ville d'arrivée
(avatar) Prénom · note            indicateur
```
Heures 16/600, durée `caption`, villes `cardTitle`, ligne 2 dp `timeline`, cercles vides de 9 dp, 36 dp entre les étapes. Trajet complet : contenu en `textDisabled` avec le mot « Complet ».

**Barre de recherche résumée** : hauteur 58, fond `background`, rayon 18, retour, trajet sur deux lignes, action `accent`.

**Carte de statistiques** : fond `background`, contour `#242424`, rayon 18, hauteur minimale 72. Deux colonnes : icône 24 dans un cercle sombre de 40, valeur 22/700, description 13.

**Boutons** : hauteur 50, pilule, 16/600, icône 22 à 8 dp du texte. Principal : fond `action`. Secondaire : texte `accent`, sans contour. Destructif : texte `error`. Désactivé : fond `card`, texte `textDisabled`.

**Champs** : hauteur 56, fond `input`, rayon 12, contour `border`. Focus : contour `accent` 2 dp. Erreur : contour `error` et message dessous.

**Badges** : hauteur 28, marge latérale 10, rayon 10, 13/600. « Nouveau » : `badgeBg`. Mise en avant : `action`. Secondaire : `selection`.

**Avatars** : ronds, 42 (standard), 96 (profil), `BoxFit.cover`, contour `accent` 2 dp. Pastille de vérification en bas à droite, uniquement si le profil est vérifié.

**Listes** : séparateur `divider`, ligne d'au moins 56.

**Icônes** : style contour Lucide (vérifie la compatibilité du paquet Flutter choisi). Recherche `search`, publier `circle-plus`, trajets `footprints`, messages `message-circle`, profil `user-round`, retour `chevron-left`, vérifié `shield-check`, lieu `map-pin`, filtres `sliders-horizontal`, attente `clock`, bagage `luggage`, sac à dos `backpack`.

## 5. Application aux écrans

- Recherche, résultats, détail : fond `backgroundSearch`, cartes et barre résumée.
- Profil : fond `background`, onglets, grand avatar, carte de statistiques.
- Vos trajets : mêmes cartes, filtres en onglets, statut en badge.
- Publication et réservation : plein écran, champs et bouton principal fixe en bas.
- Messages : liste avec avatars ; bulles envoyées `action`, reçues `card`.
- Connexion, dialogues, calendrier, choix de ville, états vides, erreurs, chargement : dérivés des mêmes tokens.

## 6. Règles

- Aucune couleur, taille de police ou rayon codé en dur hors du thème.
- Fichiers dans `lib/src/theme/` (couleurs, typographie, espacements, `app_theme.dart`) et composants dans `lib/src/common/`.
- Cibles tactiles de 48 dp, texte agrandi sans débordement, arabe en RTL (flèches et itinéraire inversés).
- Aucun statut indiqué par la seule couleur.

## 7. Ordre et livraison

1. Branche `feat/redesign` depuis `main` à jour.
2. Thème et composants.
3. Écrans, groupe par groupe (section 5).
4. `flutter analyze` et `flutter test` réussis.
5. Vérifie en 360 et 402 dp de large, en français et en arabe.
6. Commit sans push. Liste les écarts et ce que tu n'as pas pu vérifier.
