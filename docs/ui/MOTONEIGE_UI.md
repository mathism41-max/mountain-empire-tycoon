# Motoneige du joueur : interface (DEC-097 points 12, 14 et 27)

Statut : **généré** le 2026-12-09 (ui-ux). Rien n'est vu en Play. Éteint tant que l'attribut `SnowmobileReady` est faux et qu'aucune motoneige d'ami n'est proche (drapeau `Config/Features.Snowmobile` éteint, DEC-097 point 27).
Code : `src/client/UI/SnowmobileUi.luau` (écran), `SnowmobileUiRules.luau` (règles pures), `Strings.Snowmobile`, branchement dans `Refonte.luau`. Tests : `tests/unit/SnowmobileUi.spec.luau` (écrits, **non exécutés**).
Sources : `Controllers/SnowmobileController` (API `GetStatus`, `StateChanged`, `RequestSummon`, `RequestExit`, `SetTouchThrottle`, `SetTouchBrake`), relecture QA `docs/reports/security-snowball-snowmobile-2026-12-09.md` (M4, m6, m10, m11).

## 1. Écrans
| État | Ce qu'on voit | Touches |
|---|---|---|
| À pied, une motoneige d'ami avec une place libre tout près | invite **distincte** « ◯ Monter derrière Léa » (papier bordé de cuir, en bas au centre, au-dessus de l'invite du HUD) | Rond / H ; clic, toucher |
| À pied, sinon | rien (Rond / H sort sa propre motoneige si elle est débloquée) | Rond / H |
| Conducteur | cartouche en bas au centre : « Motoneige », vitesse « 52 km/h » (chiffres, « Marche arrière · 12 km/h » en recul), barre de vitesse, aides **R2 Accélérer · L2 Freiner · stick Diriger · ◯ Descendre** (glyphes PS5 ; au clavier « Z / Haut : Accélérer »…) | contexte d'entrée `Snowmobile` |
| Passager | « Derrière Léa » + « ◯ Descendre » | Rond / X |

```
                ┌cuir──────────────────────────────────────────┐
                │ Motoneige                             52 km/h │
                │ ▓▓▓▓▓▓▓▓▓▓▓▓▓░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░ │
                │  [R2] Accélérer  [L2] Freiner  [◎] Diriger  [◯] Descendre │
                └──────────────────────────────────────────────┘
```
- Vitesse : `SnowmobileSpeed` (studs/s) × 0,28 × 3,6 (1 stud = 0,28 m), arrondie ; barre = vitesse / `HardMaxSpeed`. Jamais la couleur seule : chiffres et mots.
- Caché pendant une fenêtre, un menu, une révélation ou une cinématique ; revient ensuite.
- Le HUD reste visible (argent, réputation). Pendant la balade : aucune invite Carré, aucun guidage, aucune fenêtre qui s'ouvre seule (`Refonte` : état « bloqué »), **sac caché et touches du sac inactives** (L2 / R2 conduisent, QA m11), **pas de lancer de boule** (point 27), pas d'ouverture de coffre (« Descends de la motoneige pour ouvrir ton coffre. »).

## 2. Tactile
- « Accélérer » (150 × 110) et « Freiner » maintenus, en bas à droite ; ◀ ▶ (96 × 96) en bas à gauche **seulement si** le contrôleur expose `SetTouchSteer` (à ajouter, §4) ; « Descendre » en haut à droite. Cibles ≥ 44 px.
- Les commandes tactiles de Roblox (stick, saut) sont cachées pendant la balade (`GuiService.TouchControlsEnabled`), puis rendues à leur valeur d'avant.

## 3. Objectifs de pressions (DEC-018)
Prendre sa motoneige : **1** (Rond). Monter derrière un ami : **1** (Rond, l'invite dit chez qui). Descendre : **1** (Rond). Aucune fenêtre.

## 4. À brancher ou à décider (Lead)
1. **`SnowmobileController.SetTouchSteer(value: number)`** (-1, 0, 1), lu dans `updateDrive` quand le stick ne donne rien : sans lui, pas de direction au tactile (les boutons ◀ ▶ restent cachés).
2. QA m6, choix proposé : l'invite rend le choix visible ; la priorité (place d'un ami avant sa propre motoneige) reste celle du contrôleur. Variante si le créateur la préfère : priorité à sa propre motoneige quand `SnowmobileReady`, et « Monter derrière » sur un appui long.
3. QA m7 (le conducteur ferme sa place) : une ligne « Place derrière : ouverte / fermée » (Triangle) peut s'ajouter au cartouche dès que le serveur expose l'attribut et l'intention.
4. QA m14 (b) : les commentaires de `InputActions.luau` (l. 82-86) et de `SnowmobileController.luau` (l. 11) disent encore « L2 » pour l'appel : c'est Rond.
5. `SnowballController` : `SetBusy("Dialogue")` est maintenant appelé par `Refonte` (répliques de Marcel et des chapitres, `Notices.StoryShowing`).

## 5. Contrôles en Play (Studio Director)
1. `MET_Debug SnowmobileOn` puis `SnowmobileStart` : cartouche, vitesse qui monte avec R2, « Marche arrière » avec L2, aides en glyphes PS5 ; sac invisible, L2 ne le déplie pas ; R1 ne lance rien.
2. Deuxième joueur près de la motoneige (place libre) : invite « Monter derrière <nom> » ; Rond monte ; cartouche « Derrière <nom> ».
3. Device Simulator téléphone : boutons tactiles, stick et saut cachés pendant la balade puis rendus.
4. Ouvrir Paramètres pendant la balade : le cartouche se cache, puis revient.
