# Avis — spécification fonctionnelle

## Éligibilité et publication

- Après la livraison confirmée d'une réservation, l'expéditeur et le voyageur peuvent chacun déposer un avis pour l'autre.
- Un avis contient une note entière de 1 à 5 et un commentaire facultatif de 500 caractères au plus.
- Chaque participant ne peut déposer qu'un avis par réservation. Un avis n'est ni modifiable ni remplaçable.
- L'avis peut être déposé jusqu'à 14 jours après la livraison. L'heure de livraison est enregistrée séparément des mises à jour ultérieures de la réservation.
- Tant que les deux avis ne sont pas déposés, chaque avis reste invisible au destinataire et aux visiteurs publics. Les deux avis deviennent visibles dès que les deux participants ont noté, ou à l'échéance des 14 jours.
- Le retrait par l'administration masque l'avis et l'exclut des agrégats. Les données de l'avis et le motif du retrait sont conservés pour l'audit.

## Présentation

- Les cartes de trajet, le détail du trajet et le profil public affichent la moyenne et le nombre d'avis publiés et non retirés.
- Sans avis publié, l'interface affiche « Nouveau ».
- « Avis » dans « Compte » présente les avis reçus et donnés. Un avis donné avant sa publication est identifié comme en attente.
- Les participants peuvent signaler un avis publié. L'administration peut rejeter le signalement ou retirer l'avis avec un motif obligatoire, journalisé.
- À la livraison, les deux participants reçoivent une notification générique les invitant à noter. Elle ne révèle aucune information sensible sur l'écran verrouillé.

## Accès et données

- Seuls les participants à une réservation peuvent consulter son état de notation et y déposer un avis.
- Un avis ne peut être créé que pour une réservation livrée, dans le délai, par un participant et une seule fois.
- Les listes reçues et données sont limitées à l'utilisateur authentifié ; les avis non publiés ne sont jamais retournés comme avis reçus.
- L'API valide la note, la longueur du commentaire et du motif, et applique l'unicité en base pour empêcher les créations concurrentes.
