# Import — Collection v7, lot M3 : torche, dameuse dorée et 5 Légendaires — 2026-12-10

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Studio Director, 2026-12-10 (agent Art permanent, DEC-088) : lot M3 = `GadgetTorch` et `GroomerGold` (Mythiques), puis les **Légendaires qui sont des objets 3D sans modèle** (vérifiés dans `Config/Catalog` et l'audit v6), par ordre de visibilité en jeu. Mêmes règles que M1 et M2 : **aucun envoi Open Cloud, aucune insertion Studio**.

Légendaires du catalogue (22) : déjà modélisés (`PalFoxGold`, `SkisGoldLeaf`, `SkisIvoryGold`, `StatueChamois`, `ClockAutomaton`, `FirGoldStar`, `Carousel`, `HatTyrol` et le bâton de `CoatLoden`, `LauncherGold`) ; sans maillage (effets, émote, titre, aura, impact : `FireGolden`, `FireGoldComet`, `EmoteGoldRain`, `TitleKeeper`, `AuraPolarStar`, `ImpactAvalanche`) ; **recolorations du code** (`Groomer70s`, `SnowmobChrome`). Restaient **5 objets 3D sans modèle**, tous faits ici, dans l'ordre de visibilité : `SnowCannonGold` (posé au départ d'une piste), `GadgetSkyLantern` (s'élève, vue de toute la vallée), `RideSledTrain` (glisse), `HornGold` et `GearGrapple` (tenus).

**7 FBX** : 6 objets complets et 1 habillage (`GroomerGold`, même contrat que le kit de la dameuse : `PivotTo(dameuse:GetPivot())`). `GadgetTorch` reprend le dessin de la torche de piste `MET_KitSlope_Torch_A` (panier de lattes cerclé) en torche tenue : nouveau maillage (la torche de piste est d'un seul tenant, 7,3 studs).

Budgets : ≤ 2 000 triangles par objet (dameuse : habillage seul, la dameuse fait 7 662 triangles, budget véhicule 8 000), ≤ 5 MeshParts, une matière par MeshPart, collisions séparées. Signatures (Art Bible §55.2) : **Mythique** = laque rouge et liseré Neon `Ember`, braises ; **Légendaire** = or #E2B03C, cœur `GoldLight` #FFD27A ou lueur chaude, scintillement `Glint`, un mouvement doux. Aucune PointLight, aucun texte ni logo, aucune image nouvelle (bois clair et bois sombre reprennent les textures déjà envoyées).

**Cartes 512 × 512** (fond transparent, cadrage 3/4) : `assets/icons/collection/<Id>.png` pour les 7 objets (la dameuse est rendue recolorée avec son habillage).

## Fichiers

- Script : `tools/blender/model_collection_lotM3.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_collection_lotM3.py -- . [--no-render]`
- Source : `assets/blender/collection/collection_lotM3.blend`
- Export : `assets/models/collection/gadgettorch.fbx` (57 Ko) → `MET_Collection_GadgetTorch`
- Export : `assets/models/collection/groomergold.fbx` (54 Ko) → `MET_Collection_GroomerGold`
- Export : `assets/models/collection/snowcannongold.fbx` (87 Ko) → `MET_Collection_SnowCannonGold`
- Export : `assets/models/collection/gadgetskylantern.fbx` (38 Ko) → `MET_Collection_GadgetSkyLantern`
- Export : `assets/models/collection/ridesledtrain.fbx` (52 Ko) → `MET_Collection_RideSledTrain`
- Export : `assets/models/collection/horngold.fbx` (44 Ko) → `MET_Collection_HornGold`
- Export : `assets/models/collection/geargrapple.fbx` (52 Ko) → `MET_Collection_GearGrapple`
- Image de contrôle : `assets/models/collection/collection_lotM3_sheet.png`
- Image de contrôle : `assets/models/collection/collection_lotM3_porte.png`
- Image de contrôle : `assets/icons/collection/GadgetTorch.png`
- Image de contrôle : `assets/icons/collection/GroomerGold.png`
- Image de contrôle : `assets/icons/collection/SnowCannonGold.png`
- Image de contrôle : `assets/icons/collection/GadgetSkyLantern.png`
- Image de contrôle : `assets/icons/collection/RideSledTrain.png`
- Image de contrôle : `assets/icons/collection/HornGold.png`
- Image de contrôle : `assets/icons/collection/GearGrapple.png`
- Finition Studio : `tools/blender/finish_collection_lotM3_studio.luau` (généré, non exécuté)

## `MET_Collection_GadgetTorch`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **794** (budget 1200) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **0,91 × 3,57 × 0,91 studs** (0,25 × 1,00 × 0,25 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_GadgetTorch_Ember` | 162 | Neon | #E8343F | — |
| `MET_Collection_GadgetTorch_Flame_Fire` | 200 | Neon | #FF8A3A | — |
| `MET_Collection_GadgetTorch_Gold` | 112 | Metal | #E2B03C | — |
| `MET_Collection_GadgetTorch_Iron` | 240 | Metal | #2A2D33 | — |
| `MET_Collection_GadgetTorch_LacquerRed` | 80 | SmoothPlastic | #A3161F | — |

Pièces nommées pour le code :
- Torche de pisteur tenue (3,6 studs), d'après la torche de piste `MET_KitSlope_Torch_A` (même panier de lattes cerclé) : **manche de laque rouge** (`LacquerRed`) à **pommeau et viroles d'or** (`Gold`), **spirale de braise** autour du manche (`Ember`, Neon), coupelle, 6 lattes et 2 cercles de fer (`Iron`), 5 braises (`Ember`).
- Groupe `Flame` : 5 langues de flamme torsadées (`Fire`, Neon) ; vacillement proposé (Transparency 0 à 0,25, 8 Hz au plus, comme le brasero du lot M1).
- Repères : `Grip` (milieu du manche ; regard vers l'avant de l'avatar : la torche est tenue **debout**) = main droite (`RightGripAttachment`) ; `Fire` (lumière de 40 studs de la capacité `Torch`, code) ; braises `Ember_1`, `Ember_2` (Part séparée `Embers`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,00 ; 1,04 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Fire` | (0,00 ; 3,04 ; 0,00) | — |
| `Ember_1` | (0,00 ; 3,49 ; 0,00) | — |
| `Ember_2` | (0,20 ; 2,94 ; 0,00) | — |

Repères `Ember_1`, `Ember_2` : sous une Part invisible **séparée** `Embers` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HoldAttach` = "RightGripAttachment", `CollectionId` = "GadgetTorch", `Rarity` = "Mythic", `SlotType` = "Hold".

## `MET_Collection_GroomerGold`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **962** (budget 1500) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **13,60 × 11,55 × 25,54 studs** (3,81 × 3,23 × 7,15 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_GroomerGold_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_GroomerGold_Ember` | 264 | Neon | #E8343F | — |
| `MET_Collection_GroomerGold_Gold` | 606 | Metal | #E2B03C | — |
| `MET_Collection_GroomerGold_GoldLight` | 84 | Neon | #FFD27A | — |

Pièces nommées pour le code :
- **Habillage** de `MET_Vehicle_Groomer_A` (attribut `OverlayOf`), **même contrat que le kit de la dameuse** : boîte `_Anchor` symétrique = boîte de la dameuse (X ± 6,80, Y ± 12,77, Z 0 à 11,55 studs Blender), donc `piece:PivotTo(dameuse:GetPivot())` suffit. Pièces placées par **lancer de rayons sur le FBX de la dameuse** (rien ne flotte ni ne rentre dans la carrosserie).
- **Liseré de braise** (`Ember`, Neon) : 6 filets le long des flancs (cabine et compartiment moteur, à 5 studs du sol) et un cadre autour du toit.
- **Phares d'or** (capacité « Phares d'or », 3 passagers) : 3 projecteurs d'or à l'arrière du toit, lentilles `GoldLight` (Neon) tournées vers l'avant, braise au sommet ; repères `Beam_1` à `Beam_3` (faisceaux du code, la nuit).
- **Rambarde d'or** autour du plateau arrière (9 montants, 2 lisses) : les 3 passagers s'y tiennent debout (repères `Passenger_1` à `_3`, regard vers l'avant). **Soleil d'or à 12 rayons** et cœur de braise sur la lame.
- Recoloration du corps par le code (proposition, section « Recoloration de la dameuse ») : `_Primary` or, `_Secondary` laque rouge, `_Accent` obsidienne, `_Light` `GoldLight`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Beam_1` | (-2,20 ; 11,05 ; -3,95) | LookVector (0 ; 0 ; -1) |
| `Beam_2` | (0,00 ; 11,05 ; -3,95) | LookVector (0 ; 0 ; -1) |
| `Beam_3` | (2,20 ; 11,05 ; -3,95) | LookVector (0 ; 0 ; -1) |
| `Passenger_1` | (-2,30 ; 5,04 ; 5,00) | LookVector (0 ; 0 ; -1) |
| `Passenger_2` | (0,00 ; 5,04 ; 5,60) | LookVector (0 ; 0 ; -1) |
| `Passenger_3` | (2,30 ; 4,82 ; 5,00) | LookVector (0 ; 0 ; -1) |
| `Ember_1` | (-2,20 ; 11,63 ; -3,57) | — |
| `Ember_2` | (2,20 ; 11,63 ; -3,57) | — |
| `Ember_3` | (0,00 ; 2,10 ; -11,32) | — |

Repères `Ember_1`, `Ember_2`, `Ember_3` : sous une Part invisible **séparée** `Embers` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Vehicle_Groomer_A", `CollectionId` = "GroomerGold", `Rarity` = "Mythic", `SlotType` = "SkinGroomer".

## `MET_Collection_SnowCannonGold`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1686** (budget 2000) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **3,70 × 6,06 × 4,92 studs** (1,04 × 1,70 × 1,38 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_SnowCannonGold_Fan_Steel` | 86 | Metal | #8E959C | — |
| `MET_Collection_SnowCannonGold_Gold` | 904 | Metal | #E2B03C | — |
| `MET_Collection_SnowCannonGold_GoldLight` | 64 | Neon | #FFD27A | — |
| `MET_Collection_SnowCannonGold_Iron` | 444 | Metal | #2A2D33 | — |
| `MET_Collection_SnowCannonGold_Pearl` | 188 | SmoothPlastic | #F4EEDD | — |

Pièces nommées pour le code :
- Canon à ventilateur sur traîneau, posé au départ d'une piste (emplacement `SnowCannon`, 1 par piste) : patins, traverses, couronne d'orientation et mât de fer (`Iron`) ; **fourche, rotules et cerclages d'or** (`Gold`) ; **fût de nacre** (`Pearl`) incliné de 25° vers l'avant ; **couronne de 12 buses d'or** à la bouche ; grille arrière de fer.
- Groupe `Fan` : **turbine d'acier** à 6 pales (`Steel`) derrière la grille : elle tourne autour du repère `FanPivot` (axe du fût ; 1 tour par seconde proposé, arrêt au-delà de 120 studs).
- Signature Légendaire (§55.2) : or, **voyant `GoldLight`** (Neon) au sommet de la fourche, scintillement `Glint` (Part séparée `Glint` : couronne de buses et voyant). Repère `Spray` (bouche, regard selon l'axe du fût) : jet de neige du code.
- Collisions : 3 boîtes (`Base`, `Mast`, `Barrel`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Spray` | (0,00 ; 5,01 ; -1,43) | LookVector (0 ; 0 ; -1) |
| `FanPivot` | (0,00 ; 3,60 ; 1,61) | LookVector (0 ; 0 ; -1) |
| `Glint` | (0,00 ; 4,06 ; -1,86) | — |
| `Glint_2` | (-1,62 ; 4,83 ; 0,16) | — |

Repères `Glint`, `Glint_2` : sous une Part invisible **séparée** `Glint` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 3 Parts invisibles (Base, Mast, Barrel) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "SnowCannonGold", `Rarity` = "Legendary", `SlotType` = "SnowCannon".

## `MET_Collection_GadgetSkyLantern`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **462** (budget 800) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **1,44 × 2,63 × 1,44 studs** (0,40 × 0,74 × 0,40 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_GadgetSkyLantern_Fire` | 36 | Neon | #FF8A3A | — |
| `MET_Collection_GadgetSkyLantern_Gold` | 308 | Metal | #E2B03C | — |
| `MET_Collection_GadgetSkyLantern_PaperGold` | 118 | Neon | #F5C878 | — |

Pièces nommées pour le code :
- Lanterne volante de 2,6 studs : **papier doré allumé** (`PaperGold`, Neon #F5C878 : elle éclaire de l'intérieur), 5 côtes, anneau, 4 fils et gland d'or (`Gold`), brûleur et flamme (`Fire`, Neon).
- Usage (capacité `Beacon`) : tenue par l'anneau (`Grip`, main droite), puis **elle s'élève** et reste visible de toute la vallée 2 minutes (montée, balancement ± 6° et tour lent du code). Scintillement `Glint` (Part séparée).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,00 ; 0,45 ; 0,04) | LookVector (0 ; 0 ; -1) |
| `Flame` | (0,00 ; 0,45 ; 0,04) | — |
| `Glint` | (0,00 ; 2,30 ; 0,04) | — |
| `Glint_2` | (0,00 ; 0,36 ; 0,04) | — |

Repères `Glint`, `Glint_2` : sous une Part invisible **séparée** `Glint` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HoldAttach` = "RightGripAttachment", `CollectionId` = "GadgetSkyLantern", `Rarity` = "Legendary", `SlotType` = "Instant".

## `MET_Collection_RideSledTrain`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **794** (budget 1500) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **1,86 × 2,71 × 6,80 studs** (0,52 × 0,76 × 1,90 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_RideSledTrain_Gold` | 330 | Metal | #E2B03C | — |
| `MET_Collection_RideSledTrain_LacquerRed` | 36 | SmoothPlastic | #A3161F | — |
| `MET_Collection_RideSledTrain_Light` | 12 | Neon | #FFB65C | — |
| `MET_Collection_RideSledTrain_Rope` | 296 | Fabric | #9C8560 | — |
| `MET_Collection_RideSledTrain_WoodLight` | 120 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Luge de tête de 6,8 studs (la luge commune `MET_Glisse_Luge_A` en fait 4,5) : **patins d'or à crosse enroulée** et montants d'or (`Gold`), plateau de 7 lattes et dossier de bois clair (`WoodLight`, texture déjà envoyée), **flancs et proue de laque rouge** (`LacquerRed`), lisses d'or.
- **Lanterne de proue** (`Light`, Neon chaud) sur une hampe d'or ; scintillement `Glint` (Part séparée).
- **Attelage d'or** à l'arrière (barre et anneau) : repère `Hitch` (regard vers l'arrière) où le convoi de 3 joueurs s'accroche (capacité `Convoy`, code) ; corde lovée sur le plateau (+1 place de sac), corde de traction devant (`Rope`).
- Mêmes repères que la luge commune : `Seat`, `Runner_FL/FR/BL/BR`, `Rope`, `Trail` ; collision `Hull`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat` | (0,00 ; 0,94 ; 0,88) | LookVector (0 ; 0 ; -1) |
| `Runner_FL` | (-0,78 ; 0,02 ; -1,42) | LookVector (0 ; 0 ; -1) |
| `Runner_FR` | (0,78 ; 0,02 ; -1,42) | LookVector (0 ; 0 ; -1) |
| `Runner_BL` | (-0,78 ; 0,02 ; 2,18) | LookVector (0 ; 0 ; -1) |
| `Runner_BR` | (0,78 ; 0,02 ; 2,18) | LookVector (0 ; 0 ; -1) |
| `Rope` | (0,00 ; 0,07 ; -3,37) | — |
| `Trail` | (0,00 ; 0,07 ; 2,93) | — |
| `Hitch` | (0,00 ; 0,57 ; 3,21) | LookVector (0 ; 0 ; 1) |
| `Glint` | (0,00 ; 2,42 ; -1,92) | — |

Repères `Glint` : sous une Part invisible **séparée** `Glint` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 1 Parts invisibles (Hull) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `RidePose` = "Sled", `CollectionId` = "RideSledTrain", `Rarity` = "Legendary", `SlotType` = "Ride".

## `MET_Collection_HornGold`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **570** (budget 1500) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **1,40 × 4,36 × 9,58 studs** (0,39 × 1,22 × 2,68 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_HornGold_Gold` | 252 | Metal | #E2B03C | — |
| `MET_Collection_HornGold_LacquerRed` | 46 | SmoothPlastic | #A3161F | — |
| `MET_Collection_HornGold_WoodLight` | 272 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Cor des Alpes de 9,7 studs (un vrai fait 3,5 m : raccourci pour rester lisible à côté d'un avatar de 5 studs) : long tube conique de **bois clair** (`WoodLight`, texture déjà envoyée) qui descend de la bouche vers le sol, pavillon relevé posé sur la neige ; **embouchure et 4 bagues d'or** (`Gold`) ; **pavillon peint** de laque rouge (`LacquerRed`) à **edelweiss d'or** et cercle d'or.
- Modélisé dans le repère de l'avatar qui joue : `Mouth` (embouchure, devant la bouche), `Grip` (main droite sur le tube), `Bell` (pavillon : écho et notes du code) ; pose « Horn » à animer (Lead). Scintillement `Glint`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,00 ; 3,73 ; 3,65) | LookVector (0 ; 0 ; -1) |
| `Mouth` | (0,00 ; 4,21 ; 4,60) | LookVector (0 ; 0 ; -1) |
| `Bell` | (0,00 ; 0,85 ; -4,42) | LookVector (0 ; 1 ; -1) |
| `Glint` | (0,00 ; 1,39 ; -4,04) | — |

Repères `Glint` : sous une Part invisible **séparée** `Glint` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HoldAttach` = "RightGripAttachment", `HoldPose` = "Horn", `CollectionId` = "HornGold", `Rarity` = "Legendary", `SlotType` = "Instant".

## `MET_Collection_GearGrapple`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **680** (budget 1200) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **0,74 × 1,23 × 3,06 studs** (0,21 × 0,34 × 0,86 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_GearGrapple_Gold` | 204 | Metal | #E2B03C | — |
| `MET_Collection_GearGrapple_Hook_Gold` | 228 | Metal | #E2B03C | — |
| `MET_Collection_GearGrapple_Iron` | 88 | Metal | #2A2D33 | — |
| `MET_Collection_GearGrapple_Rope` | 136 | Fabric | #9C8560 | — |
| `MET_Collection_GearGrapple_WoodDark` | 24 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Lanceur de 2,8 studs : poignée et talon de **bois sombre** (`WoodDark`, texture déjà envoyée), boîtier, canon, pontet et axe de **fer** (`Iron`), **tambour de corde** (`Rope`) cerclé d'or, bagues et détente d'or.
- Groupe `Hook` : **grappin d'or à 3 griffes** (`Gold`) à la bouche ; le code le lance vers un rocher ou un pylône balisé (40 studs) en tirant une corde (Beam du code) depuis `Muzzle` ; `HookPivot` = départ du grappin.
- Repères : `Grip` (poignée, regard vers l'avant) = main droite (`RightGripAttachment`) ; scintillement `Glint`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (-0,05 ; 0,40 ; 0,91) | LookVector (0 ; 0 ; -1) |
| `Muzzle` | (-0,05 ; 0,86 ; -0,80) | LookVector (0 ; 0 ; -1) |
| `HookPivot` | (-0,05 ; 0,86 ; -0,80) | LookVector (0 ; 0 ; -1) |
| `Glint` | (-0,05 ; 0,86 ; -1,42) | — |

Repères `Glint` : sous une Part invisible **séparée** `Glint` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HoldAttach` = "RightGripAttachment", `CollectionId` = "GearGrapple", `Rarity` = "Legendary", `SlotType` = "Hold".

## Synthèse (mesurée sur les FBX relus)

| Modèle | Id | Rareté | Emplacement | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Prestige proposé (S/D/L/P/M/Son) |
|---|---|---|---|---|---|---|---|
| `MET_Collection_GadgetTorch` | `GadgetTorch` | Mythic | `Hold` | 0,91 × 3,57 × 0,91 | 794 / 1200 | 5 | 3/3/3/3/2/1 = 15 |
| `MET_Collection_GroomerGold` | `GroomerGold` | Mythic | `SkinGroomer` | 13,60 × 11,55 × 25,54 | 962 / 1500 | 3 (+ `_Anchor`) | 4/3/3/3/2/1 = 16 |
| `MET_Collection_SnowCannonGold` | `SnowCannonGold` | Legendary | `SnowCannon` | 3,70 × 6,06 × 4,92 | 1686 / 2000 | 5 | 3/4/2/2/1/1 = 13 |
| `MET_Collection_GadgetSkyLantern` | `GadgetSkyLantern` | Legendary | `Instant` | 1,44 × 2,63 × 1,44 | 462 / 800 | 3 | 2/4/3/2/1/0 = 12 |
| `MET_Collection_RideSledTrain` | `RideSledTrain` | Legendary | `Ride` | 1,86 × 2,71 × 6,80 | 794 / 1500 | 5 | 3/4/2/2/1/1 = 13 |
| `MET_Collection_HornGold` | `HornGold` | Legendary | `Instant` | 1,40 × 4,36 × 9,58 | 570 / 1500 | 3 | 3/4/2/1/1/1 = 12 |
| `MET_Collection_GearGrapple` | `GearGrapple` | Legendary | `Hold` | 0,74 × 1,23 × 3,06 | 680 / 1200 | 5 | 2/4/2/2/1/1 = 12 |

Total : **5948 triangles** pour 7 FBX. Dameuse dorée affichée : 7 662 (dameuse) + 954 (habillage) = **8616 triangles** (budget véhicule proposé 8 000 : **dépassé**, voir les limites).

Paliers (§55.2) : Légendaire 12 à 14, Mythique 15 à 17 ; notes proposées par l'Art (P, M et Son supposent les particules, mouvements et sons proposés : rien n'est codé).

## Clés et matières

Clés du lot (couleur et matière posées par la finition, table `EXTRA`) :

| Clé | Couleur | Matière | Usage |
|---|---|---|---|
| `Ember` | #E8343F | Neon | braise Mythique : lisere Neon rouge brillant (Art Bible §55.2) |
| `Fire` | #FF8A3A | Neon | flammes (reprise du lot M1) |
| `LacquerRed` | #A3161F | SmoothPlastic | laque rouge brillante (reprise du lot M2) |
| `Obsidian` | #1A1617 | SmoothPlastic | obsidienne brillante (reprise du lot M2) |
| `Pearl` | #F4EEDD | SmoothPlastic | nacre creme (reprise du lot M2) : fut du canon a neige dore |
| `Gold` | #E2B03C | Metal | or (reprise) |
| `GoldLight` | #FFD27A | Neon | coeur dore des Legendaires (Art Bible §55.2) : phares d'or, voyant |
| `PaperGold` | #F5C878 | Neon | papier dore allume de la lanterne volante |
| `Rope` | #9C8560 | Fabric | corde de chanvre (reprise) |

Textures reprises (SurfaceAppearance déjà envoyées) : `WoodLight` (luge, cor des Alpes), `WoodDark` (grappin).

## Recoloration de la dameuse (proposition)

La dameuse garde son maillage ; quand l'habillage est porté, le code recolore ses emplacements (`BuildingModels.ApplyColors` : `_Primary`, `_Secondary`, `_Accent`) et ses feux. Proposition de l'Art (fichier du **Lead**, aucun habillage de dameuse n'est encore codé) :

| Pièce de `MET_Vehicle_Groomer_A` | Couleur | Matière |
|---|---|---|
| `_Primary` | #E2B03C | Metal |
| `_Secondary` | #A3161F | SmoothPlastic |
| `_Accent` | #1A1617 | SmoothPlastic |
| `_Light` | #FFD27A | Neon |

Pose : `MET_Collection_GroomerGold:Clone()`, `PivotTo(dameuse:GetPivot())`, rangée avec les pièces du kit (`MET_GroomerKit`), sans collision ; soudée si la dameuse roule. Le kit de la dameuse (`CabPanorama`, `CabHeated`) change la cabine : à contrôler à l'import que le liseré et le cadre du toit suivent (ils sont posés sur la cabine d'origine).

## Mouvements

Mouvements et effets proposés (script client commun, §55.3 ; rien n'est codé) :

| Objet | Pièce ou groupe | Mouvement ou effet | Repère |
|---|---|---|---|
| `GadgetTorch` | `Flame` | vacillement ; lumière de 40 studs ; braises | `Fire`, `Ember_1`, `Ember_2` |
| `GroomerGold` | — | faisceaux d'or la nuit (3) ; braises au toit | `Beam_1` à `_3`, `Ember_1` à `_3` |
| `SnowCannonGold` | `Fan` | la turbine tourne (1 tour/s) ; jet de neige | `FanPivot`, `Spray` |
| `GadgetSkyLantern` | Model | monte, se balance ± 6°, tourne lentement (2 min) | `Flame`, `Glint` |
| `RideSledTrain` | — | traînée de neige ; la lanterne se balance ± 5° | `Trail`, `Hitch`, `Glint` |
| `HornGold` | — | 3 notes, écho 1 s après, applaudissements | `Bell`, `Mouth` |
| `GearGrapple` | `Hook` | le grappin part (40 studs) et tire la corde | `HookPivot`, `Muzzle` |

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Collection`) :
   - `FinishImport { name = "MET_Collection_GadgetTorch", folder = "Collection", x = 0.91, y = 3.57, z = 0.91, parts = 5 }`
   - `FinishImport { name = "MET_Collection_GroomerGold", folder = "Collection", x = 13.6, y = 11.55, z = 25.54, parts = 4 }`
   - `FinishImport { name = "MET_Collection_SnowCannonGold", folder = "Collection", x = 3.7, y = 6.06, z = 4.92, parts = 5 }`
   - `FinishImport { name = "MET_Collection_GadgetSkyLantern", folder = "Collection", x = 1.44, y = 2.63, z = 1.44, parts = 3 }`
   - `FinishImport { name = "MET_Collection_RideSledTrain", folder = "Collection", x = 1.86, y = 2.71, z = 6.8, parts = 5 }`
   - `FinishImport { name = "MET_Collection_HornGold", folder = "Collection", x = 1.4, y = 4.36, z = 9.58, parts = 3 }`
   - `FinishImport { name = "MET_Collection_GearGrapple", folder = "Collection", x = 0.74, y = 1.23, z = 3.06, parts = 5 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_collection_lotM3_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Ember`, `Fire`, `LacquerRed`, `Obsidian`, `Pearl`, `Gold`, `GoldLight`, `PaperGold` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; aucune capture Studio (qualité haute et basse, éclairage Realistic, à faire à l'import, DEC-025). Statut : **exécuté localement** (généré, exporté, FBX relus, planches et cartes rendues dans Blender). Aucun envoi Open Cloud.
- **Dameuse dorée** : l'habillage n'est visible que si le Lead le pose (code à écrire, même contrat que le kit) et recolore la dameuse. **Budget** : la dameuse seule fait déjà 7 662 triangles (budget proposé 8 000) ; avec l'habillage elle dépasse 8 000 (total dans la synthèse). À trancher : accepter pour un habillage Mythique rare (une dameuse par joueur), ou retirer la rambarde du plateau (environ 100 triangles) et le liseré des flancs.
- **Cor des Alpes** : 9,7 studs, posé au sol devant l'avatar ; il faut une pose « Horn » (Lead) pour que les mains et la bouche tombent juste. Sur un avatar Rthro (plus grand), l'embouchure est trop basse.
- **Torche, lanterne, grappin** : repère `Grip` regardant vers l'avant de l'avatar (même convention que la baguette et la boussole) ; à confirmer avec l'animation de tenue.
- **Canon à neige doré** : nouvel emplacement `SnowCannon` (COFFRES_V7 §5.5) ; la turbine (`Fan`) est une pièce séparée pour tourner.
- **Cartes** : rendus Blender (Eevee, fond transparent, 512 × 512), pas des captures Studio. Aucune image n'est envoyée.
- Particules, sons, mouvements et capacités : seulement des **repères** et des propositions ; rien n'est codé.
