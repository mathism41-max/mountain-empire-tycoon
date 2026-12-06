# Point phase 3 : vraie montagne, échelle 2,5, pistes (2026-12-06)

Statut : **vérifié en jeu** dans Studio (place de test, entrées clavier simulées), sauf mention contraire. Accord du propriétaire : DEC-024. Place sauvegardée avant (v53) puis après chaque génération (v55, v57, v58).

## Fait
- Échelle `World.StudsPerMeter = 2,5` (valeurs de jeu inchangées en mètres). Vallée 1000 × 1400 studs.
- `tools/studio/BuildMountain.luau` : massif commun (sommet 891 studs), 6 vallées (nord retournées), terrain plein (115 M cellules, `TerrainVoxels` 27 Mo dans Studio), roche 15 %, horizon 458 pièces (repli en formes simples tant que les modèles de l'Art ne sont pas importés), silhouette du massif (340 pièces sous le terrain), lumière de l'Art Bible §27.4, Baseplate retirée. 17,4 s.
- Pistes : largeur selon la difficulté (≥ 32 studs), bords, jalons ; piste conseillée 133 pièces.
- Caméra de construction bornée à 260 studs au-dessus du sol visé (constante `BUILD_CAMERA_MAX_HEIGHT`).
- HUD : taille d'interface = seul réglage du joueur (plus de réduction 0,85 à l'écran de référence).

## Vérifications réelles
- `RunAll` en Play : **12 specs, 202 réussis, 0 échoué**.
- Profil remis à neuf, B, E, Entrée : piste tracée avec jalons, téléski posé, **station ouverte en 3 pressions** (captures `img/phase3-construction-piste-teleski.jpg`, `img/phase3-vue-a-pied.jpg`).
- Anciennes piste et téléski de test retirés au chargement et remboursés (71,60 € + 100,00 €).
- Édition : massif sans trous (`img/phase3-montagne-massif.jpg`).

## Limite importante (non résolue)
- **Dans le Play de Studio piloté à distance, rien n'est dessiné au-delà de ~700 studs de la caméra** (terrain, horizon, silhouette), quelle que soit la brume ou le rayon de streaming (3072 testé, remis à 1024). La qualité graphique de cette session est « Automatique » et ne peut pas être changée depuis le jeu. Conséquence : le massif et l'horizon **n'ont pas pu être vus en jeu** ; ils sont visibles en Édition. À vérifier par le propriétaire sur son écran (Studio au premier plan, application Roblox, PS5) et par le QA aux qualités 1, 5 et 10 sur PC et mobile. Sur appareil faible, l'horizon peut ne pas s'afficher : limite du moteur à mesurer.
- Les modèles de l'Art (sapins, bâtiments, horizon) ne sont pas importés (D7 : import par le propriétaire, `assets/models/IMPORT_PHASE3.md`).
