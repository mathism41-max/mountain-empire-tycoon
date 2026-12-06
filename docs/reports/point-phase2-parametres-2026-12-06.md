# Point phase 2 : écran Paramètres et collisions (2026-12-06)

Statut : **vérifié en jeu** (Studio, place de test, entrées clavier simulées), sauf mention contraire. Commits ecc76a4 → 4cced3c.

## Fait
- Sauvegarde des réglages : champ `settings` (schéma v4, migration v3 → v4), Remote `SettingsSave` validée par le serveur (1 envoi / 5 s, sans effet sur le jeu), `SettingsController` (Lead).
- Écran Paramètres, 7 onglets : Graphismes, Contrôles, Audio, Interface, Confort, Cinématiques, Mode geek (UI/UX). Ouverture : P, croix bas à la manette (exploration), engrenage du HUD.
- Collisions (risques QA R1-R3) : pose refusée près du point d'apparition (`SpawnArea`) et sur un avatar (`OnAvatar`) ; hauteur mesurée aux 4 coins + centre, refus `TooSteep` au-delà de 3 studs, fondations en pierre ; figurants rangés hors du Workspace.

## Vérifications réelles
- `RunAll` en Play : **11 specs, 187 réussis, 0 échoué**.
- Profil migré v3 → v4 au chargement ; réglage modifié côté client (vibration, musique) relu par le serveur après l'envoi groupé ; valeur invalide refusée (`Invalid:controls.vibrationIntensity`) ; valeurs remises par défaut ensuite.
- P ouvre l'écran (capture `img/phase2-parametres.jpg`), flèche droite passe le préréglage Moyen → Élevé avec les détails, P ferme.
- `Place Rental` sur le point d'apparition refusé `SpawnArea`.
- Partie neuve : B, E, Entrée → station ouverte en 3 pressions (aussi après avoir ouvert/fermé les Paramètres).
- Constaté : **Options / Start est réservé par Roblox** (ouvre le menu Roblox) → Paramètres à la manette déplacés sur la croix bas.

## Non vérifié / limites
- Croix bas : l'entrée simulée de l'outil n'arrive pas comme une manette ; à tester sur PS5.
- Après ouverture puis fermeture du **menu Roblox** (Échap), la première Entrée est perdue (la deuxième pose). Pas reproduit avec notre écran Paramètres ; probablement le menu Roblox qui garde le focus. À revoir sur appareil réel.
- Les détails graphiques, la musique, l'ambiance, le champ de vision, le daltonisme et les cinématiques sont enregistrés mais pas encore appliqués au monde (pas encore de météo, musique ni cinématiques).
- Un visiteur immobile empêche de construire là où il se tient (conséquence voulue de `OnAvatar`).
