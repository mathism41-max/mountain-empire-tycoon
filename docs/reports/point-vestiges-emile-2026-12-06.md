# Point : vestiges d'Émile, trouvailles et sauvegarde v7 (2026-12-06)

Statut : **vérifié en jeu** (Studio, place MET_Sandbox, store MET_PlayerData_DEV), modèles greybox. Code : lead-luau-developer ; vérification : Studio Director.

## Vérifications réelles
- Synchronisation Rojo : 36 fichiers comparés (taille sans `\r`), tous identiques.
- Tests unitaires en Play : `[UnitTests] 22 spec(s) : 318 réussi(s), 0 échoué(s)`.
- Migration réelle : `[PlayerData] Profil 12118595570 migré du schéma v6 au v7 (réécrit au chargement)`.
- Vestiges : 8 modèles dans `Station/Heritage`, tous « Ruin » au départ.
- Réparation de la vieille buvette : refusée station fermée (`Locked`) ; station ouverte, à côté : café posé (id 34), 180 € → 110 € (−100 € + prime BuildCafe 30 €), objectif BuildCafe réussi.
- Démolition du café : 100 € remboursés, la buvette revient en ruine.
- Sapin posé sur la clôture : `heritageCleared = ["Fence"]` dans la même réponse, clôture « Cleared », 3 € débités.
- `StoryAck` avant la mission 1.3 : aucun effet.
- Missions 1.1, 1.2, 1.3 (accusé FirstGlow) et 1.S : toutes « Done », 4 souvenirs, 0 € (plafond D11 déjà pris par les primes d'objectif : conforme au GDD §11.3 et à DEC-032).
- Station ouverte : panneau « STATION OUVERTE », rideau de la gare levé (transparence 1).
- Profil remis à neuf (ResetProfile) avant l'arrêt.

![Vestiges greybox](vestiges-greybox.jpg)

## Non vérifié
- Le survol des vestiges dans la cinématique d'arrivée (39 s) n'a pas été regardé en jeu ; seul le test unitaire de l'ancre « Vestiges » passe.
- Aucune interface : les actions sont branchées côté serveur et contrôleurs, pas encore à l'écran (liste pour l'ui-ux dans le rapport du Lead).

## Points ouverts
- Repli de la mission 1.3 : le client envoie l'accusé FirstGlow 8 s après l'ouverture, tant que la scène de la Lueur n'existe pas (le GDD prévoit 5 min, `Story.Ch1GlowFallbackSeconds`).
- QA : relecture sécurité de HeritageRepair, HeritageClear, StoryEvent et CinematicSeen (qui termine maintenant la 1.3).
- Revenu récent en mémoire seulement (perdu à la reconnexion) ; mission cochée sans trouvaille si le serveur plante avant la sauvegarde.
- Art : gare historique (avec `Curtain`), panneau à deux faces, buvette ruine et café, clôture, vieux télésiège, 3 vieux panneaux de piste, sous `MET_Assets/Heritage`.
