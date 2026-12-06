# Point : interface de la phase 3 branchée (2026-12-06)

Statut : **vérifié en jeu** pour le panneau de la station, le catalogue et l'aide ; **non vérifié** pour le nuancier et l'écran de la dameuse (demandent la manette ou la visée). Code : lead-luau-developer (10 points de `docs/ui/PHASE3_UI.md` §6) ; vérification : Studio Director.

## Vérifications réelles
- Synchronisation Rojo : 11 fichiers comparés ; `InputActions` manqué par Rojo puis resynchronisé.
- Tests en Play : `[UnitTests] 22 spec(s) : 320 réussi(s), 0 échoué(s)` ; `[Client] 12/12 module(s)` ; aucun avertissement `[Ui]`, `[Hud]` ni `[Input]`.
- Cinématique d'arrivée (profil neuf) : le survol passe sur le vieux télésiège d'Émile (`cinematique-vestiges.jpg`).
- Touche N en exploration : panneau compact puis vue complète (`ui-phase3-panneau.jpg`) ; attribut `ServiceDetail` = `100,50,0,0`, identique aux barres Attente / Accueil / Restauration / Entretien.
- Aide d'exploration : « B : construire · P : paramètres · N : détails de la station ».
- Mode construction : catalogue défilant par familles (`ui-phase3-catalogue.jpg`) ; flèche gauche depuis la première entrée revient à la dernière (l'arche).

## Défauts mineurs pour l'ui-ux
- Vue complète du panneau : « Pas encore de piste » affiché deux fois, la dernière ligne déborde du cadre.
- Catalogue : la dernière entrée (Arche) reste coupée au bord droit, le défilement ne la centre pas.
- Points signalés par le Lead : `GroomerScreen` ne suit pas un changement de taille d'interface en cours de partie ; `StationPanel` n'affiche pas l'aide de sa touche ; `PaletteScreen` lit les touches hors du système d'actions.

## À tester par le créateur (manette PS5)
Nuancier : R3 sur un bâtiment, Carré applique sans démolir, Rond ferme sans quitter la construction. Dameuse : Carré loin du garage lance la conduite. Croix haut : bascule du panneau.
