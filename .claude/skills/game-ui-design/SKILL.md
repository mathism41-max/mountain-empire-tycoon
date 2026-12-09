---
name: game-ui-design
description: "Règles de conception d'interface Roblox multi-plateforme (manette PS5 d'abord, puis PC et mobile) : hiérarchie, tailles, navigation, pile d'écrans, états, accessibilité, intégration Luau. À utiliser pour concevoir ou coder un écran ; la skill roblox-ui donne les pièges techniques."
---
# UI de jeu Roblox

> **Mise à jour du 2026-12-09** (Studio Director) : passage à « manette PS5 d'abord » (agent ui-ux, D10 ; l'ancienne version disait « mobile d'abord ») et ajout de la section « Principes d'écran » réécrite d'après `game-ui-ux` du dépôt gamedev-skills/awesome-gamedev-agent-skills (licence Apache 2.0, fichiers `LICENSE-awesome-gamedev-agent-skills-Apache-2.0.txt` et `NOTICE-awesome-gamedev-agent-skills.txt` dans ce dossier ; texte **modifié** : exemples Godot et Unity retirés, règles transposées à Roblox). Style visuel : « Carnet d'Émile » (DEC-076), pas de marque (DEC-050).

## Plateformes
- Concevoir **manette PS5 d'abord** (télé, navigation par sélection `GuiService.SelectedObject`, marge d'overscan sur tous les bords), puis vérifier PC (souris) et mobile (tactile).
- Présentation choisie par `UserInputService.PreferredInput` (jamais par `TouchEnabled`) ; mise en page console par `ViewportDisplaySize` (`IsTenFootInterface` est déprécié).
- Cibles tactiles ≥ 44×44 px ; texte ≥ 14 px sur mobile (TextScaled avec `UITextSizeConstraint`, attention aux `UIScale` : voir `roblox-ui`).
- Respecter les zones sûres (`ScreenGui.ScreenInsets = CoreUISafeInsets` pour l'interactif).

## Hiérarchie
- HUD permanent minimal, emplacements de la planche 101 (DEC-076) : zone des boutons Roblox libre en haut à gauche avec Paramètres juste à côté ; argent, réputation et niveau en haut au centre (petites barres qui se remplissent) ; Boutique, Construire, Carte, Améliorations, Quêtes sur le bord gauche ; barre d'objets en bas.
- Un seul panneau modal à la fois ; fermeture par bouton, Échap et B / Rond (manette).
- Couleurs d'état cohérentes : succès, avertissement, erreur, neutre (définies dans `docs/ui/`).

## Principes d'écran (d'après `game-ui-ux`, Apache 2.0, modifié)
- **Ancres et conteneurs** : chaque élément s'accroche à un bord, un coin ou au centre ; les rangées et grilles (`UIListLayout`, `UIGridLayout`, `UIFlexItem`) placent les enfants. Une position en pixels fixes n'est juste qu'à une résolution.
- **Une seule règle d'échelle** pour toute l'interface (référence 1920×1080, mise à l'échelle par `UIScale` ou Scale), HUD accroché aux coins vers l'extérieur.
- **Zone sûre** pour ce qui compte (argent, minuteries, invites) ; le décor peut déborder. Recalculer au changement de taille.
- **Navigation manette sur chaque écran** : un contrôle sélectionné à l'ouverture, voisins corrigés là où Roblox se trompe (`NextSelection*`), style de sélection distinct du survol, sélection enfermée dans la fenêtre ouverte (`SelectionGroup`). À la fermeture d'une fenêtre, la sélection revient à l'écran du dessous ; jamais un écran sans rien de sélectionné. La souris peut déplacer la sélection, mais ne doit jamais la laisser vide.
- **Pile d'écrans** : ouvrir = empiler, retour = dépiler ; seul l'écran du haut reçoit les entrées. Pas d'empilement de booléens (`menuOuvert`, `confirmOuvert`…), qui casse au 3e calque.
- **HUD piloté par des événements** (attributs, `GetPropertyChangedSignal`, remotes du contrôleur) et non par une boucle qui relit l'état à chaque image ; poser la valeur initiale une fois à la connexion (un signal ne rejoue pas l'état).
- **Accessibilité** : texte par défaut ≥ 26 px à 1080p sur console et télé, ≥ 18 px sur PC, agrandissable à 200 % (option Taille d'interface des Paramètres) ; contraste ≥ 4,5:1 pour le texte (3:1 pour le gros texte et les visuels clés) ; jamais la couleur seule pour porter une information (pistes : couleur + symbole, Art Bible §24).
- **Longueur des textes** : prévoir ≈ +30 % (traductions futures) ; conteneurs qui s'adaptent au contenu ; textes dans les tables `Strings`.
- **Pause** : les animations de menu ne dépendent pas du temps du jeu accéléré ou arrêté.

## Construction technique
- `ScreenGui` par écran, `ResetOnSpawn = false`.
- Mise en page par `UIListLayout`/`UIGridLayout` + `UIPadding` ; tailles en Scale avec `UIAspectRatioConstraint`.
- L'UI émet des intentions vers un contrôleur client, qui appelle les Remotes. **Aucune** validation d'autorité dans l'UI.
- Textes centralisés (table de chaînes) pour la future localisation.

## Livrable d'un écran
Objectif, données affichées, actions, états (vide, chargement, erreur, succès), navigation manette, maquette (ASCII ou image), limites de longueur des textes.

## Vérification
1. Mesurer d'abord (`AbsolutePosition` / `AbsoluteSize` de tout ce qui peut se chevaucher), puis capturer.
2. Device Simulator de Studio (console, PC, tablette, téléphone ; skill MCP `rbx-device-simulator-lua`) ; vérifier que `PreferredInput` est bien celui visé.
3. Parcours complet à la manette seule : tout écran où rien n'est sélectionné ou d'où la sélection s'échappe est un défaut.
4. Le test final reste celui du créateur sur PS5 ; sinon demander un test manuel.
