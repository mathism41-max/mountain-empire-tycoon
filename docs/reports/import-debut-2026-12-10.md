# Import — Début premium : gare du téléski, guichet niveau 1, panneau d'accueil v1 — 2026-12-10

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Studio Director, 2026-12-10 (essai en partie neuve : trois objets des 2 premières minutes ont l'air de blocs provisoires). Palier 1 « couleurs bois » (DEC-077, Art Bible §32.1) : clés `Block*` (SmoothPlastic, bruns unis, gris pierre), neige, **une seule touche chaude par objet** ; aucun texte ni marque modélisé (DEC-050).

**Ce qui est dessiné aujourd'hui (lu dans le code)** :
- Gare du téléski après « Relancer le téléski » (`OpenTBar`) : `Utilities/TrackModels.CreateLift`, branche greybox (`BottomBase` 12 × 1 × 12 gris métal, `BottomHouse` 7 × 6 × 7 brun, `BottomRoof` 8,5 × 0,8 × 8,5 blanc ; gare amont 9 / 5 / 6,5). Les modèles de l'Art (`MET_Cine_Pulley_New`, `MET_Cine_LeverCabin_New`, lanternes, pylônes) ne sont posés qu'**après la grande réparation** (`HeritageLiftRules.IsRestored`). `MET_Lift_StationBottom_A` / `_StationTop_A` (kit P1, importés le 2026-12-06, `import-kit-phase3-2026-12-06.md`) ne sont branchés nulle part, mais ce sont des gares modernes en acier à carter rouge, de 21,5 × 23,5 studs : ni palier 1, ni le socle de 12.
- Guichet (`Counter_Tickets`, niveau 1) : `Services/CounterService.makeModel`, bureau 3 × 1,1 × 1 m (7,5 × 2,75 × 2,5 studs) et tapis bleu 4 × 3 studs. `MET_Building_TicketBooth_A` (importé le 2026-12-06) est une cabane fermée, déjà jugée inadaptée (Art Bible §32.3 : Léa et le tapis tomberaient derrière la vitre).
- Panneau d'accueil (`WelcomeSign`, version 1, avant la plaque `Welcome1`) : même `makeModel`, poteau 1,5 × 7,5 × 1,5 studs brun et planche 7,5 × 3,5. Les versions 2 et 3 existent (`MET_Sign_Welcome_A_Look2`, `MET_Sign_Welcome_A`) ; `LookRules.FixtureAssets.WelcomeSign` n'a pas d'entrée `[1]` et `signAsset` s'arrête à la version 2.

## Fichiers

- Script : `tools/blender/model_debut_premium.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_debut_premium.py -- . [--no-render]`
- Source : `assets/blender/kit_debut/debut.blend`
- Export : `assets/models/kit_debut/tbar_station_bottom_look1.fbx` (68 Ko) → `MET_Lift_StationBottom_A_Look1`
- Export : `assets/models/kit_debut/tbar_station_top_look1.fbx` (45 Ko) → `MET_Lift_StationTop_A_Look1`
- Export : `assets/models/kit_debut/counter_l1.fbx` (56 Ko) → `MET_Building_Counter_L1`
- Export : `assets/models/kit_debut/counter_mat_l1.fbx` (20 Ko) → `MET_Building_Counter_Mat_L1`
- Export : `assets/models/kit_debut/welcome_sign_look1.fbx` (50 Ko) → `MET_Sign_Welcome_A_Look1`
- Image de contrôle : `docs/reports/img/import-debut-planche-2026-12-10.png`
- Finition Studio : `tools/blender/finish_debut_studio.luau` (généré, non exécuté)

## `MET_Lift_StationBottom_A_Look1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **976** (budget 2500) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **12,06 × 8,27 × 12,00 studs** (3,38 × 2,32 × 3,36 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Lift_StationBottom_A_Look1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Lift_StationBottom_A_Look1_BlockDark` | 156 | SmoothPlastic | #6B4528 | — |
| `MET_Lift_StationBottom_A_Look1_BlockIron` | 276 | SmoothPlastic | #2A2D33 | — |
| `MET_Lift_StationBottom_A_Look1_BlockLight` | 172 | SmoothPlastic | #8A5A34 | — |
| `MET_Lift_StationBottom_A_Look1_BlockStone` | 12 | SmoothPlastic | #8C8C88 | — |
| `MET_Lift_StationBottom_A_Look1_BlockTimber` | 180 | SmoothPlastic | #4A3020 | — |
| `MET_Lift_StationBottom_A_Look1_Glass` | 12 | SmoothPlastic | #FFB65C | — |
| `MET_Lift_StationBottom_A_Look1_Pane` | 12 | Glass | #CFE3F0 | — |
| `MET_Lift_StationBottom_A_Look1_Snow` | 148 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Pivot = **point de la ligne** (centre de la poulie au sol) : poser au `stationCFrame(shape.bottom, shape.bottomHeight, 0)` de `TrackModels.CreateLift`, à la place de `BottomBase`, `BottomHouse` et `BottomRoof` (même socle 12 × 12, dessus du plancher à 0,8).
- Poulie : jante de 2,28 à 2,75 studs de rayon, à **8 studs** (hauteur du câble des gares) : les câbles du code (±2,5) passent dans sa gorge. Repères `Bullwheel`, `CableUp` (−X, perches), `CableDown` (+X).
- Cabane du perchman côté câble descendant (+X), en aval : fenêtre chaude `_Glass` vers l'arrivée (seule touche chaude, DEC-077), vitre claire `_Pane` vers le couloir, porte côté +X. Repère `WindowGlow` pour une lumière de nuit (aucune PointLight dans le modèle).
- Main courante du couloir d'embarquement côté −X, **sans collision** (rien ne gêne les skieurs).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Bullwheel` | (0,00 ; 8,00 ; 0,00) | — |
| `CableUp` | (-2,50 ; 8,00 ; 0,00) | — |
| `CableDown` | (2,50 ; 8,00 ; 0,00) | — |
| `Boarding` | (-2,50 ; 0,80 ; 2,00) | LookVector (0 ; 0 ; -1) |
| `Operator` | (3,75 ; 0,80 ; 3,60) | LookVector (-1 ; 0 ; 0) |
| `WindowGlow` | (3,75 ; 3,90 ; 5,90) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 3 Parts invisibles (Deck, Mast, Shelter) ; aucune MeshPart ne collisionne.

## `MET_Lift_StationTop_A_Look1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **528** (budget 1500) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **9,00 × 8,26 × 9,00 studs** (2,52 × 2,31 × 2,52 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Lift_StationTop_A_Look1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Lift_StationTop_A_Look1_BlockIron` | 296 | SmoothPlastic | #2A2D33 | — |
| `MET_Lift_StationTop_A_Look1_BlockLight` | 48 | SmoothPlastic | #8A5A34 | — |
| `MET_Lift_StationTop_A_Look1_BlockStone` | 12 | SmoothPlastic | #8C8C88 | — |
| `MET_Lift_StationTop_A_Look1_BlockTimber` | 120 | SmoothPlastic | #4A3020 | — |
| `MET_Lift_StationTop_A_Look1_Snow` | 44 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Pivot = point de la ligne en haut (centre de la poulie au sol) : à la place de `TopBase`, `TopHouse`, `TopRoof` (socle 9 × 9). Les câbles arrivent du côté −Y Blender (+Z Roblox, l'aval) ; le portique de tension et son contrepoids sont à l'amont (côté −Z Roblox).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Bullwheel` | (0,00 ; 8,00 ; 0,00) | — |
| `CableUp` | (-2,50 ; 8,00 ; 0,00) | — |
| `CableDown` | (2,50 ; 8,00 ; 0,00) | — |
| `Unload` | (-2,50 ; 0,80 ; 2,50) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 3 Parts invisibles (Deck, Mast, Frame) ; aucune MeshPart ne collisionne.

## `MET_Building_Counter_L1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **448** (budget 2500) |
| MeshParts | 10 |
| Size dans Studio (X × Y × Z) | **8,50 × 9,25 × 9,40 studs** (2,38 × 2,59 × 2,63 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Building_Counter_L1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Building_Counter_L1_BlockDark` | 72 | SmoothPlastic | #6B4528 | — |
| `MET_Building_Counter_L1_BlockIron` | 48 | SmoothPlastic | #2A2D33 | — |
| `MET_Building_Counter_L1_BlockLight` | 36 | SmoothPlastic | #8A5A34 | — |
| `MET_Building_Counter_L1_BlockStone` | 48 | SmoothPlastic | #8C8C88 | — |
| `MET_Building_Counter_L1_BlockTimber` | 144 | SmoothPlastic | #4A3020 | — |
| `MET_Building_Counter_L1_Light` | 12 | Neon | #FFB65C | — |
| `MET_Building_Counter_L1_Pane` | 12 | Glass | #CFE3F0 | — |
| `MET_Building_Counter_L1_Sign_BlockLight` | 12 | SmoothPlastic | #8A5A34 | — |
| `MET_Building_Counter_L1_Snow` | 56 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Pivot = **point du guichet** (`ValleyTemplate.Spots.Counter`, centre du bureau greybox) ; face clients (−Z Roblox) à 1,25 stud devant le pivot, comme le greybox (7,5 × 2,75 × 2,5). La file d'attente et le tapis (10 studs derrière) ne bougent pas.
- Léa : repère `Staff` (0 ; 0,2 ; +2,375) = `Config/Characters.StaffPlaces.Tickets` (0,95 m × 2,5) ; plancher de 0,2 stud, toit à plus de 8 studs au-dessus d'elle.
- Enseigne **vierge** `MET_Building_Counter_L1_Sign_BlockLight` (5,8 × 0,85 studs, face −Z) : texte (« Billets », Strings) posé par le jeu en SurfaceGui, jamais modélisé (DEC-050). Repère `Sign`.
- Vitre claire `_Pane` (transparence 0,45 par la finition) avec une fente de 0,75 stud au-dessus du plateau : repère `TicketSlot` (passage du billet).
- Calendrier du secret (`StartKitController.buildCalendar`) : la paroi **+X est pleine** et affleure la boîte englobante (x = 4,25) : il se pose à plat dessus à 4 studs du sol. Repère `Calendar` en plus.
- Une lanterne `_Light` (Neon) sur le poteau avant gauche : seule touche chaude (DEC-077). Repère `Lamp`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Staff` | (0,00 ; 0,20 ; 2,38) | LookVector (0 ; 0 ; -1) |
| `TicketSlot` | (0,00 ; 3,20 ; -1,30) | LookVector (0 ; 0 ; -1) |
| `Sign` | (0,00 ; 7,03 ; -1,40) | LookVector (0 ; 0 ; -1) |
| `Calendar` | (4,28 ; 4,00 ; 0,00) | LookVector (1 ; 0 ; 0) |
| `Lamp` | (-3,95 ; 5,60 ; -1,90) | — |

Collisions : dossier `Colliders`, 3 Parts invisibles (Desk, SideL, SideR) ; aucune MeshPart ne collisionne.

## `MET_Building_Counter_Mat_L1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **108** (budget 300) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **4,00 × 0,20 × 3,00 studs** (1,12 × 0,06 × 0,84 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Building_Counter_Mat_L1_BlockLight` | 84 | SmoothPlastic | #8A5A34 | — |
| `MET_Building_Counter_Mat_L1_BlockTimber` | 24 | SmoothPlastic | #4A3020 | — |

Pièces nommées pour le code :
- Même emprise que le tapis greybox (4 × 3 studs), posé au même point (`ValleyTemplate.Spots.CounterMat`), **sans collision** (comme le tapis actuel). Teinte bois : aucune couleur vive (DEC-077) ; si le joueur doit mieux le repérer, l'anneau ou la lueur du guidage restent au code (ui-ux).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Stand` | (0,00 ; 0,20 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Sign_Welcome_A_Look1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **720** (budget 800) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **8,90 × 8,58 × 1,40 studs** (2,49 × 2,40 × 0,39 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Sign_Welcome_A_Look1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Sign_Welcome_A_Look1_BlockLight` | 216 | SmoothPlastic | #8A5A34 | — |
| `MET_Sign_Welcome_A_Look1_BlockStone` | 24 | SmoothPlastic | #8C8C88 | — |
| `MET_Sign_Welcome_A_Look1_BlockTimber` | 168 | SmoothPlastic | #4A3020 | — |
| `MET_Sign_Welcome_A_Look1_Sign_BlockLight` | 12 | SmoothPlastic | #8A5A34 | — |
| `MET_Sign_Welcome_A_Look1_Snow` | 292 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Version 1 de `WelcomeSign` (DEC-056 : même emprise et même pivot que `MET_Sign_Welcome_A_Look2`, 9,00 × 9,54 × 2,26) ; planche **vierge** `MET_Sign_Welcome_A_Look1_Sign_BlockLight` 6,8 × 3,0 studs, centre (0 ; 5,40 ; +0,05) Roblox comme la version 2 : à ajouter à `SIGN_BOARDS` de `CounterService` (texte « Bienvenue » posé par le jeu, DEC-050).
- Deux rondins (Ø 1 stud) au lieu du gros poteau carré du greybox ; lisses en rondin, semelles de pierre enneigées, bouts sciés brun clair. Aucune touche chaude (DEC-077).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (0,00 ; 5,40 ; -0,10) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 3 Parts invisibles (PostL, PostR, Board) ; aucune MeshPart ne collisionne.

## Branchement proposé (Lead)

Aucun fichier de `src/` n'est modifié. Propositions pour le **lead-luau-developer**, après l'import :
1. **Téléski** (`TrackModels.CreateLift`, branche `not useKit and not heritage`) : si `MET_Assets.Lift.MET_Lift_StationBottom_A_Look1` existe, le cloner au `stationCFrame(shape.bottom, shape.bottomHeight, 0)` (pivot = point de la ligne, façade −Z vers l'amont) à la place de `BottomBase`, `BottomHouse`, `BottomRoof` ; idem `_StationTop_A_Look1` pour `TopBase`, `TopHouse`, `TopRoof`. Copie ancrée, MeshParts sans collision, `Colliders` gardés. Les câbles, perches et fondations ne changent pas (poulie à 8 studs, gorge à ±2,5). Les emplacements de couleur (`slots` : BottomHouse, BottomRoof, BottomBase) n'existent plus sur le modèle : soit on ne personnalise pas la gare au palier 1, soit `ApplyColors` vise `_BlockDark` / `_BlockLight`. La fondation R3 (greybox `Metal`) peut prendre la couleur `BlockTimber`.
2. **Guichet** (`CounterService.makeModel`, branche `else`, niveau 1 seulement) : cloner `MET_Assets.Buildings.MET_Building_Counter_L1` au point `Counter` (pivot au centre du bureau, sans rotation, comme le greybox) et `MET_Building_Counter_Mat_L1` au point `CounterMat` ; `PrimaryPart` = une pièce du modèle (ex. `_Sign_BlockLight`). Aux niveaux 2 à 4, garder les pièces actuelles (`addLevelPieces` + `MET_Building_Counter_Trim`) : leurs murs se superposeraient aux parois du niveau 1. Texte « Billets » sur l'enseigne vierge si ui-ux le souhaite.
3. **Panneau d'accueil** : `LookRules.FixtureAssets.WelcomeSign[1] = { "Signage/MET_Sign_Welcome_A_Look1" }`, boucle de `signAsset` jusqu'à 1 (et non 2), entrée `MET_Sign_Welcome_A_Look1_Sign_BlockLight` ajoutée à `SIGN_BOARDS`.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Lift`) :
   - `FinishImport { name = "MET_Lift_StationBottom_A_Look1", folder = "Lift", x = 12.06, y = 8.27, z = 12, parts = 9 }`
   - `FinishImport { name = "MET_Lift_StationTop_A_Look1", folder = "Lift", x = 9, y = 8.26, z = 9, parts = 6 }`
   - `FinishImport { name = "MET_Building_Counter_L1", folder = "Buildings", x = 8.5, y = 9.25, z = 9.4, parts = 10 }`
   - `FinishImport { name = "MET_Building_Counter_Mat_L1", folder = "Buildings", x = 4, y = 0.2, z = 3, parts = 2 }`
   - `FinishImport { name = "MET_Sign_Welcome_A_Look1", folder = "Signage", x = 8.9, y = 8.58, z = 1.4, parts = 6 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_debut_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `BlockDark`, `BlockLight`, `BlockTimber`, `BlockStone`, `BlockIron`, `Pane` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé : statut **généré, exporté, FBX relu**. Captures Studio en qualité haute et basse (éclairage Realistic) à faire à l'import, avec un Play pour voir les câbles du code passer dans la gorge de la poulie.
- « Le poteau gauche du panneau STATION DE STEVE » est interprété comme le **poteau greybox du panneau d'accueil** (1,5 × 7,5 studs, `CounterService`), posé 16 studs devant le portique `MET_Wake_StationSign` dont les poteaux sont fins. À confirmer par une capture : si c'est autre chose, ce lot ne le corrige pas.
- Écart assumé avec le tableau §32.1 (palier 1 = « dalle de toit plate ») : la cabane du perchman et le guichet ont un toit en pente, pour ne plus lire « cube » (retour du créateur). Couleurs et matières restent celles du palier 1.
- Les SurfaceAppearance ne sont pas utilisées (palier 1 sans grain, DEC-077) : la finition n'en posera aucune.
- Tapis `MET_Building_Counter_Mat_L1` : 0,2 stud de haut seulement ; si `FinishImport` (mise à l'échelle sur la hauteur) s'écarte de plus de 2 % en X ou en Z, le recaler sur sa largeur (4 studs), comme le tapis d'embarquement du kit P1 (`import-kit-phase3-2026-12-06.md`).
- Les clés `Block*`, `BlockIron` et `Pane` ne sont pas dans la copie Studio d'ApplyPalette : la finition les pose (table `EXTRA`) ; un avertissement « clé inconnue » d'ApplyPalette est sans conséquence.

## Résultat de l'import (Studio Director, 2026-12-10, accord permanent du créateur « Oui pour animation et l'import dorénavant »)

- Envois Open Cloud (type Model, un envoi par FBX), tous **Approved** :
  - `MET_Lift_StationBottom_A_Look1` : 93819402164781
  - `MET_Lift_StationTop_A_Look1` : 71195261208158
  - `MET_Building_Counter_L1` : 139892360805880
  - `MET_Building_Counter_Mat_L1` : 80217536809870
  - `MET_Sign_Welcome_A_Look1` : 86100001704340
- `InsertService:LoadAsset` dans `MET_ImportStaging`, puis `FinishImport` : facteurs 3,571 à 3,573, tailles après = tailles attendues (écart max 0,01 stud), MeshParts 9 / 6 / 10 / 2 / 6 comme prévu, orientation « ok ». Tapis : 4,00 × 0,20 × 3,00, pas de recalage nécessaire.
- Finition (équivalent de `finish_debut_studio.luau`, exécuté en Édition sur les 5 modèles rangés) : 0 SurfaceAppearance (palier 1 sans grain), Colliders 3 / 3 / 3 / 0 / 3, Markers posés, couleurs `Block*`, `BlockIron`, `Pane` posées.
- Contrôle visuel sur copies (supprimées) : façades vers −Z (vitre du guichet, planche du panneau), rien à l'envers. Capture en qualité par défaut seulement.
- `save_place` : version **469** (TeamCreate, MET_Sandbox). `MET_ImportStaging` vide.
- Statut : **importé dans Studio**. Pas encore branché dans le jeu (3 branchements Lead ci-dessus), donc pas « vérifié en jeu ».
