# Interface de la dameuse améliorable (DEC-085)

Propriétaire : ui-ux · Relecteur : lead-luau-developer · Dernière mise à jour : 2026-12-09 (QA m1 : cycle inconnu, ligne grisée de nuit) · Statut : **généré** (stylua, `check_top_locals`, `rojo build` des deux projets ; `GroomerUi.spec` et Play non exécutés).

Spécification : `docs/design/DAMEUSE_AMELIORABLE.md` v0.1 §2 et §10 « UI/UX » ; contrat du Lead : section « Dameuse améliorable » de `docs/TechnicalArchitecture.md`. Règles pures : `src/client/UI/GroomerSheetRules.luau` (testées par `tests/unit/GroomerUi.spec.luau`). Style Carnet de Steve (DEC-076) inchangé : on réutilise le panneau d'améliorations et l'écran de conduite existants.

## 1. Panneau du garage (`UI/UpgradePanel`)
- Carré devant le garage, **le jour** : panneau « Ta dameuse » (sans niveau de bâtiment), 3 lignes : **Vitesse** (3 pastilles), **Largeur damée** (4), **Confort** (4). Pastilles, prix, croix haut / bas, Croix = acheter, Rond = fermer : comme les autres bâtiments.
- **La nuit**, l'invite « Améliorer » du garage est retirée : Carré y fait sortir la dameuse (invite « Damer la piste » de `GroomerScreen`). Avant, les deux invites prenaient Carré au même endroit.
  - **Nuit = nuit connue** (QA m1, 2026-12-09) : `RefonteView.DayIn()` renvoie les minutes avant le jour seulement si le cycle est publié ET que la phase permet de damer (`GroomerRules.CanStartIn`). Cycle **inconnu** (attributs de `Workspace` absents ou invalides) = comportement **de jour** : le panneau du garage reste proposé. Règles pures : `GroomerSheetRules.CycleWait(state)` → (minutes avant la nuit, minutes avant le jour), `GarageOffered(dayIn)`. `RefonteView.NightIn()` garde son sens (« Damer : nuit dans N min » grisé, le jour seulement).
  - **Ligne grisée de nuit** : devant le garage, à **droite** du bouton « Damer la piste » (au-dessus : l'invite des vestiges à −176 ; dessous : l'invite du HUD), « Améliorer la dameuse : de jour (dans N min) » (`Strings.Groomer.UpgradeAtDay`, `GroomerSheetRules.NightUpgradeLine`). Un `TextLabel` : ni touche, ni clic, ni sélection. Mise à jour toutes les 0,5 s ; absente le jour et si le cycle est inconnu.
- Sous les pastilles, **avant → après en unités du jeu** (calculé avec `GroomerRules.Machine`, `ExpectedSeconds`, `DriveSpeed`, `WearFactor`, mêmes plafonds que le serveur) :
  - Vitesse : « Piste bleue : 63 s → 56 s » (piste de la prochaine sortie, sinon la plus longue ; sans piste : « Vitesse : 22 → 24 km/h »).
  - Largeur : « Reste damée +8 % plus longtemps », puis « +8 % → +18 % » (plancher d'usure 0,5 compris avec l'arbre).
  - Confort : « Régulateur · sortie 10 → 8 s », « Enchaînement · sortie 8 → 6 s » (« Déjà appris » si Lina l'a appris : mission `Ch07M1` faite).
- **Porte de niveau du joueur** : `playerLevel` (attribut `Level`) passé à `UpgradeRules.CheckStep` ; bouton « 🔒 Niv. 16 » ; refus du serveur : « 🔒 S'ouvre au niveau 16 (tu es niveau 12). »
- **Ligne d'aide** sous les 3 lignes : la ligne choisie à la manette (ou survolée à la souris), sinon la première à compléter : nom de la pièce (crampons d'acier, lame élargie…), ce que fait le régulateur avec la vraie touche (« une pression sur R2 »), l'enchaînement, la porte.
- Icônes des effets : vitesse ⏱, largeur ❄, confort 🚜 (plus d'étoile par défaut : corrige l'échec `U1Ui2.spec` du Play).

## 2. Écran de conduite (`UI/GroomerScreen`)
- Titre : « Piste 2 / 5 · bleue » pendant un enchaînement (`leg`, `legs`), sinon « Dameuse · piste bleue ».
- Voyant à droite de la ligne d'état : « ● Régulateur » (fond vert, engagé) ou « ○ Régulateur » (prêt) ; absent sans Confort 1. Jamais la couleur seule.
- Ligne d'état : « Appuie une fois sur R2 : la dameuse avance seule » ; « La dameuse avance seule. Rappuie sur R2 pour t'arrêter. » ; transfert (état `Boarding` avec `leg > 1`) : « En route vers la piste suivante… » ; fin : « Dernière piste finie ! Retour au garage… ».
- Aides : « R2 : une pression : régulateur · maintenir : avancer » ; « Rond : quitter (les pistes damées le restent) » pendant un enchaînement.
- Tactile : le bouton « Avancer » devient « Régulateur » puis « Arrêter » (une touche brève engage ou coupe, comme R2 ; `GroomerController` décide).
- Textes de fin : `Strings.Groomer.DoneChain` (« 3 pistes damées ! »), `Strings.Groomer.LinaChain` (**provisoire**, à réécrire par le narrative-designer).

## 3. Pas encore fait (à arbitrer)
- **Choix de la caméra (Confort 4)** : demande une action d'entrée (`InputActions`) et la caméra de conduite (`GroomerController`), zone du Lead ; l'aide de C4 ne la promet pas.
- **Cabine chauffée (C3)** : radio et vibration adoucie non codées ; l'aide ne dit que « sort du garage plus vite ».
- **Spec §2** (« Carré devant le garage », sans heure) : l'écart « de jour seulement » est à reporter par le game-economy-designer (QA m1).
- **Mobile** : la ligne grisée, à droite du bouton, peut approcher le bouton de saut de Roblox sur un petit téléphone ; à vérifier en Play (émulateur).
- Temps « Damée » en minutes (« 20 → 22 min ») : dépend du trafic ; on affiche le pourcentage exact du facteur d'usure.
