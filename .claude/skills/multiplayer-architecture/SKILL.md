---
name: multiplayer-architecture
description: "Architecture multijoueur Roblox : modèle de parcelles par serveur, permissions, réplication, catalogue de Remotes, visites et coopération. À utiliser pour concevoir une interaction entre joueurs ou un nouveau flux réseau."
---
# Architecture multijoueur

## Modèle de serveur
- Chaque serveur héberge N parcelles (une par joueur présent). Les stations sont sauvegardées par joueur ; une visite = charger la station d'un ami dans une parcelle du serveur où il se trouve, ou téléporter (TeleportService) vers son serveur.
- Décision finale à enregistrer dans `docs/Decisions.md` avant implémentation.

## Permissions (matrice)
| Rôle | Voir | Skier | Construire | Gérer finances | Inviter |
|---|---|---|---|---|---|
| Propriétaire | ✓ | ✓ | ✓ | ✓ | ✓ |
| Co-gérant | ✓ | ✓ | ✓ | ✗ | ✗ |
| Ami visiteur | ✓ | ✓ | ✗ | ✗ | ✗ |
| Inconnu | ✓ | ✓ | ✗ | ✗ | ✗ |
Chaque action serveur vérifie la permission via un seul module (`src/server/Permissions`).

## Réseau
- Catalogue unique des Remotes avec schéma ; pas de Remote créée ailleurs.
- Remotes groupées par domaine (Build, Economy, Lift...) ; `UnreliableRemoteEvent` pour les données cosmétiques fréquentes.
- Le serveur réplique l'état via attributs/valeurs ou événements agrégés (pas un événement par visiteur).

## Anti-abus
- Pas de collision bloquante entre joueurs sur les parcelles d'autrui ; aucun objet d'un joueur ne peut être placé sur la parcelle d'un autre sans permission.
- Rate limit sur invitations, chat de station, défis.

## Tests
Studio → onglet Test → « Clients et serveur » avec 2 à 4 joueurs ; consigner les résultats dans `tests/manual/`.
