# Import — Collection v6, lot 1 : 12 objets Commun et Rare (Décor et Façade) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Studio Director, 2026-12-09 (agent Art permanent, DEC-088) : modèles de la collection v6 (`docs/design/ECONOMIE_BOUTIQUE_V2.md` §17.4, ids de `src/shared/Config/Catalog.luau`, noms de `src/client/UI/Strings.luau`). Audit complet des 113 objets : `docs/reports/art-collection-v6-audit-2026-12-09.md`.

**Lot 1** : les 12 objets Commun et Rare de catégorie Décor et Façade qui demandaient un modèle (7 à adapter des Légendaires v5 ramenés à l'aspect Commun, 5 à modéliser). **Contrat de pose proposé** (Lead) : un objet posé **remplace** la base sans coffre de son emplacement, même pivot (au sol, au centre de l'emprise), façade vers −Z Roblox ; les 2 façades sont des **habillages** posés au pivot du bâtiment (attribut `OverlayOf`). Chaque Model porte les attributs `CollectionId`, `Rarity` et `SlotType` (posés par la finition).

**Nom et rangement** : `MET_Collection_<Id>` dans `ReplicatedStorage.MET_Assets.Collection` ; `FinishImport` range un modèle sous son nom, donc le chemin réel est `MET_Assets.Collection.MET_Collection_<Id>` (le code le trouve par `Collection["MET_Collection_" .. id]` ou par l'attribut `CollectionId`).

## Fichiers

- Script : `tools/blender/model_collection_lot1.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_collection_lot1.py -- . [--no-render]`
- Source : `assets/blender/collection/collection_lot1.blend`
- Export : `assets/models/collection/pathlightlantern.fbx` (31 Ko) → `MET_Collection_PathLightLantern`
- Export : `assets/models/collection/parasolstripe.fbx` (39 Ko) → `MET_Collection_ParasolStripe`
- Export : `assets/models/collection/skirackpainted.fbx` (52 Ko) → `MET_Collection_SkiRackPainted`
- Export : `assets/models/collection/lampcrown.fbx` (38 Ko) → `MET_Collection_LampCrown`
- Export : `assets/models/collection/lightsgolden.fbx` (40 Ko) → `MET_Collection_LightsGolden`
- Export : `assets/models/collection/flaggold.fbx` (50 Ko) → `MET_Collection_FlagGold`
- Export : `assets/models/collection/archlantern.fbx` (53 Ko) → `MET_Collection_ArchLantern`
- Export : `assets/models/collection/inngoldsign.fbx` (34 Ko) → `MET_Collection_InnGoldSign`
- Export : `assets/models/collection/restochalet.fbx` (32 Ko) → `MET_Collection_RestoChalet`
- Export : `assets/models/collection/snowmanskier.fbx` (53 Ko) → `MET_Collection_SnowmanSkier`
- Export : `assets/models/collection/snowmanfamily.fbx` (71 Ko) → `MET_Collection_SnowmanFamily`
- Export : `assets/models/collection/bigfirwool.fbx` (64 Ko) → `MET_Collection_BigFirWool`
- Image de contrôle : `assets/models/collection/collection_lot1_sheet.png`
- Image de contrôle : `assets/models/collection/collection_lot1_contexte.png`
- Finition Studio : `tools/blender/finish_collection_lot1_studio.luau` (généré, non exécuté)

## `MET_Collection_PathLightLantern`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **228** (budget 600) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **1,06 × 3,95 × 0,94 studs** (0,30 × 1,11 × 0,26 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_PathLightLantern_Iron` | 102 | Metal | #2A2D33 | — |
| `MET_Collection_PathLightLantern_Light` | 12 | Neon | #FFB65C | — |
| `MET_Collection_PathLightLantern_Snow` | 26 | Snow | #F4F7FB | — |
| `MET_Collection_PathLightLantern_WoodLight` | 88 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Piquet de mélèze équarri (`WoodLight`), 2 équerres et **petite lanterne de fer forgé** (`Iron`, vitre `Light` = lumière de la borne de base gardée, aucune PointLight), neige sur le toit de la lanterne et au pied (`Snow`).
- Repère `Light` : centre de la vitre (le code peut y poser la lueur de nuit de la borne de base).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Light` | (0,00 ; 3,01 ; 0,00) | — |

Collisions : dossier `Colliders`, 1 Parts invisibles (Post) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "PathLightLantern", `Rarity` = "Common", `SlotType` = "PathLight".

## `MET_Collection_ParasolStripe`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **310** (budget 600) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **7,76 × 8,48 × 7,76 studs** (2,17 × 2,37 × 2,17 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_ParasolStripe_Fabric` | 12 | Fabric | #C8282E | — |
| `MET_Collection_ParasolStripe_FabricCream` | 12 | Fabric | #EDE3CF | — |
| `MET_Collection_ParasolStripe_Iron` | 20 | Metal | #2A2D33 | — |
| `MET_Collection_ParasolStripe_Snow` | 14 | Snow | #F4F7FB | — |
| `MET_Collection_ParasolStripe_Timber` | 252 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Mât de bois (`Timber`, 8 baleines et coulisse lisibles de dessous), pied lesté de fer (`Iron`), **toile à 8 pans alternés rouge et crème** (`Fabric` #C8282E, `FabricCream` #EDE3CF, lambrequin), neige au sommet. Aucune lumière.
- Emprise au sol : le pied (1 × 1 stud) ; la toile (7,8 studs) déborde comme celle du parasol de base `MET_Decor_Parasol_A` (9,7 studs), qui dépasse lui-même les 4 × 4 de l'annexe A.
- Collision : le pied et le bas du mât seulement (on passe sous la toile).

Collisions : dossier `Colliders`, 1 Parts invisibles (Pole) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "ParasolStripe", `Rarity` = "Common", `SlotType` = "Parasol".

## `MET_Collection_SkiRackPainted`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **847** (budget 900) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **7,32 × 5,54 × 2,91 studs** (2,05 × 1,55 × 0,81 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_SkiRackPainted_Iron` | 192 | Metal | #2A2D33 | — |
| `MET_Collection_SkiRackPainted_PaintFir` | 60 | Wood | #3C6B4E | — |
| `MET_Collection_SkiRackPainted_Red` | 116 | SmoothPlastic | #C8282E | — |
| `MET_Collection_SkiRackPainted_Snow` | 132 | Snow | #F4F7FB | — |
| `MET_Collection_SkiRackPainted_WoodLight` | 347 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Râtelier de mélèze (`WoodLight` : 2 montants, pieds, jambes de force, lisse haute, planche de pied) et **4 paires de vieux skis de bois** adossées, spatules recourbées vers l'avant : peints en rouge (`Red`), en vert sapin (`PaintFir`, la peinture des objets d'Émile) et bois verni ; fixations à câble en fer (`Iron`). Neige sur la lisse.
- Une seule couleur vive (le rouge) en plus du bois et de la neige (Art Bible §20). Collision : une boîte.

Collisions : dossier `Colliders`, 1 Parts invisibles (Rack) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "SkiRackPainted", `Rarity` = "Common", `SlotType` = "SmallDecor".

## `MET_Collection_LampCrown`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **464** (budget 600) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **1,57 × 12,94 × 1,57 studs** (0,44 × 3,62 × 0,44 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_LampCrown_Brass` | 220 | Metal | #B08D57 | — |
| `MET_Collection_LampCrown_Iron` | 218 | Metal | #2A2D33 | — |
| `MET_Collection_LampCrown_Light` | 12 | Neon | #FFB65C | — |
| `MET_Collection_LampCrown_Snow` | 14 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Lampadaire de fer (`Iron`, même dessin que le lampadaire de base, lanterne agrandie de 15 %), **couronne de laiton terne** (`Brass` #B08D57, Metal) à 8 fleurons autour du toit, épi et pomme de laiton, 2 bagues au pied et au milieu. Vitre `Light` = lumière de la base gardée ; **aucun or, aucune étoile, aucun scintillement** (aspect Commun, ECONOMIE_BOUTIQUE_V2 §17.4.1). Repère `Light` : centre de la vitre.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Light` | (0,00 ; 11,20 ; 0,00) | — |

Collisions : dossier `Colliders`, 1 Parts invisibles (Post) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "LampCrown", `Rarity` = "Common", `SlotType` = "Lamp".

## `MET_Collection_LightsGolden`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **592** (budget 600) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **8,24 × 2,64 × 0,28 studs** (2,31 × 0,74 × 0,08 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_LightsGolden_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_LightsGolden_Brass` | 252 | Metal | #B08D57 | — |
| `MET_Collection_LightsGolden_Iron` | 236 | Metal | #2A2D33 | — |
| `MET_Collection_LightsGolden_Light` | 96 | Neon | #FFB65C | — |

Pièces nommées pour le code :
- Module de 8,00 studs entre `Hook_L` et `Hook_R`, **mêmes accroches et même boîte `_Anchor`** que `LightsWarm` et `MET_Decor_Garland_Star` (posé bout à bout, autant de modules que la portée l'exige, 20 studs au plus) : fil de fer, 7 **étoiles de laiton terne** (`Brass`), 8 ampoules chaudes (`Light` #FFB65C). Aucune grande étoile, aucun or, aucun scintillement.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Hook_L` | (-4,00 ; 2,60 ; 0,00) | — |
| `Hook_R` | (4,00 ; 2,60 ; 0,00) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "LightsGolden", `Rarity` = "Common", `SlotType` = "Garland".

## `MET_Collection_FlagGold`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **732** (budget 900) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **6,78 × 21,60 × 1,62 studs** (1,90 × 6,05 × 0,45 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_FlagGold_Fabric` | 284 | Fabric | #C8282E | — |
| `MET_Collection_FlagGold_FabricCream` | 256 | Fabric | #EDE3CF | — |
| `MET_Collection_FlagGold_Iron` | 144 | Metal | #2A2D33 | — |
| `MET_Collection_FlagGold_Snow` | 20 | Snow | #F4F7FB | — |
| `MET_Collection_FlagGold_WoodLight` | 28 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Mât de mélèze (`WoodLight`, 21 studs), sabot, anneaux, taquet et pomme de fer (`Iron`), **toile de laine rouge ondulée** (`Fabric`, fermée, lisible des deux côtés) **brodée de crème** (`FabricCream` : bordure haute, basse et du bord libre, edelweiss à 6 pétales et cœur rouge au centre), neige au pied. Aucun texte, aucun or.
- Objet complet : remplace le mât de base `MET_Decor_FlagPole_A` sur l'emplacement `Flag` (pas d'image à envoyer). Collision : le mât (Part simple).

Collisions : dossier `Colliders`, 1 Parts invisibles (Mast) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "FlagGold", `Rarity` = "Common", `SlotType` = "Flag".

## `MET_Collection_ArchLantern`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1032** (budget 2000) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **30,60 × 19,63 × 4,74 studs** (8,57 × 5,50 × 1,33 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_ArchLantern_Iron` | 384 | Metal | #2A2D33 | — |
| `MET_Collection_ArchLantern_Lanterns_Light` | 48 | Neon | #FFB65C | — |
| `MET_Collection_ArchLantern_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Collection_ArchLantern_Snow` | 204 | Snow | #F4F7FB | — |
| `MET_Collection_ArchLantern_Timber` | 352 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- **Remplace** l'arche de base `MET_Landmark_WelcomeArch_A` sur l'emplacement `Arch` (et le portique des pistes du haut) : 2 poteaux équarris sur semelles (`Timber`), jambes de force, poutre, **petit toit à deux pans enneigé** au faîte, panneau vierge à deux faces posé sur la poutre (`Sign_WoodLight`, texte du jeu en SurfaceGui, DEC-050 ; repères `Sign`, `SignBack`).
- **4 lanternes de fer** (2 sur potence contre les poteaux, 2 suspendues sous la poutre) ; vitres dans le groupe `Lanterns` (`Lanterns_Light`) : **éteintes le jour**, allumées la nuit par le code (comme les autres `Light`). Aucun or, aucune étoile, aucun scintillement.
- Passage libre : 22,9 studs de large au sol, 11,4 de haut sous les 2 lanternes suspendues (13,8 sous la poutre). Collisions : 2 poteaux et la poutre.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (0,00 ; 16,45 ; -0,13) | LookVector (0 ; 0 ; -1) |
| `SignBack` | (0,00 ; 16,45 ; 0,13) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 3 Parts invisibles (PostL, PostR, Beam) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "ArchLantern", `Rarity` = "Common", `SlotType` = "Arch".

## `MET_Collection_InnGoldSign`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **308** (budget 600) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **56,00 × 32,00 × 40,00 studs** (15,68 × 8,96 × 11,20 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_InnGoldSign_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_InnGoldSign_Iron` | 200 | Metal | #2A2D33 | — |
| `MET_Collection_InnGoldSign_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Collection_InnGoldSign_Snow` | 56 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Habillage de `MET_Village_Inn_1` (même pivot : boîte `_Anchor` centrée sur l'auberge, même hauteur) : **enseigne de fer fixe** au coin avant gauche, à l'étage : platine, potence, contre-fiche, une volute, panneau vierge `Sign_WoodLight` tenu par 2 tiges rigides (il ne se balance pas : aspect Commun), cadre de fer plat, neige sur la potence et le panneau.
- Le panneau est lu le long de la rue (repères `Sign` vers +X et `SignBack` vers −X Roblox, texte en SurfaceGui). Aucune collision (au-dessus de 6,9 studs), aucun or, aucune lumière ajoutée.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (-20,72 ; 7,75 ; -8,48) | LookVector (1 ; 0 ; 0) |
| `SignBack` | (-20,88 ; 7,75 ; -8,48) | LookVector (-1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Village_Inn_1", `CollectionId` = "InnGoldSign", `Rarity` = "Common", `SlotType` = "Facade".

## `MET_Collection_RestoChalet`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **269** (budget 600) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **40,00 × 27,00 × 32,00 studs** (11,20 × 7,56 × 8,96 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_RestoChalet_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_RestoChalet_Roof_Fresco` | 9 | Plaster | #FFFFFF | — |
| `MET_Collection_RestoChalet_Roof_WoodLight` | 52 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Collection_RestoChalet_Timber` | 200 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Habillage de `MET_Village_Resto_1` (même pivot : boîte `_Anchor` centrée sur le restaurant, même hauteur). Groupe `Roof` (caché avec le toit de la base quand le module d'étage est posé, DEC-087) : **fresque alpine peinte** du pignon (`Roof_Fresco`, 4 panneaux autour de la fenêtre, UV dédiées sur 21,2 × 8,43 studs, image `MET_Facade_RestoFresco.png` : soleil, sommets, sapins, guirlande de fleurs, **peinte, sans or**), moulure et épi de bois tourné (`Roof_WoodLight`).
- Rez : **cadre de bois sculpté et fronton** autour de l'enseigne existante (`Timber` ; texte toujours en SurfaceGui). Aucune lumière ajoutée, aucun or, aucune collision.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Village_Resto_1", `CollectionId` = "RestoChalet", `Rarity` = "Common", `SlotType` = "Facade".

## `MET_Collection_SnowmanSkier`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **818** (budget 1200) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **5,12 × 6,02 × 5,23 studs** (1,43 × 1,69 × 1,46 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_SnowmanSkier_Fabric` | 144 | Fabric | #C8282E | — |
| `MET_Collection_SnowmanSkier_Iron` | 200 | Metal | #2A2D33 | — |
| `MET_Collection_SnowmanSkier_Orange` | 8 | SmoothPlastic | #E8772E | — |
| `MET_Collection_SnowmanSkier_Snow` | 320 | Snow | #F4F7FB | — |
| `MET_Collection_SnowmanSkier_WoodLight` | 146 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Bonhomme de 3 boules de neige (`Snow`) **sur une paire de skis de frêne** à spatules recourbées et fixations à câble (`WoodLight`, `Iron`), bras en branches qui tiennent 2 bâtons de bois à rondelle de fer ; **bonnet à pompon et écharpe de laine rouge** (`Fabric`), nez-carotte (`Orange`), yeux, bouche et boutons de charbon (`Iron`).
- Aspect Rare (Art Bible §55) : accessoire de laine et skis (S 2, D 2), aucune lumière, aucun mouvement. Regard vers −Z Roblox. Collision : une boîte (le corps).

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "SnowmanSkier", `Rarity` = "Rare", `SlotType` = "Snowman".

## `MET_Collection_SnowmanFamily`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1404** (budget 1500) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **5,45 × 5,14 × 4,69 studs** (1,53 × 1,44 × 1,31 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_SnowmanFamily_Fabric` | 292 | Fabric | #C8282E | — |
| `MET_Collection_SnowmanFamily_FabricCream` | 68 | Fabric | #EDE3CF | — |
| `MET_Collection_SnowmanFamily_Iron` | 240 | Metal | #2A2D33 | — |
| `MET_Collection_SnowmanFamily_Orange` | 24 | SmoothPlastic | #E8772E | — |
| `MET_Collection_SnowmanFamily_Snow` | 780 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Trois bonshommes de neige (`Snow`) tournés vers −Z Roblox : **le père** au bonnet à pompon et à l'écharpe de laine rouge (`Fabric`), **la mère** à l'écharpe et au bandeau de laine crème (`FabricCream`) et au petit nœud rouge, **l'enfant** devant, bonnet et écharpe rouges ; nez-carottes (`Orange`), charbon (`Iron`).
- Aspect Rare (Art Bible §55) : laine et neige, aucune lumière, aucun mouvement. Collisions : 3 boîtes.

Collisions : dossier `Colliders`, 3 Parts invisibles (Father, Mother, Child) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "SnowmanFamily", `Rarity` = "Rare", `SlotType` = "Snowman".

## `MET_Collection_BigFirWool`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1014** (budget 1600) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **13,29 × 28,07 × 13,73 studs** (3,72 × 7,86 × 3,84 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_BigFirWool_Bark` | 28 | Wood | #4A3222 | — |
| `MET_Collection_BigFirWool_Fabric` | 546 | Fabric | #C8282E | — |
| `MET_Collection_BigFirWool_Fir` | 154 | Grass | #1F3B2D | — |
| `MET_Collection_BigFirWool_Snow` | 286 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Grand sapin enneigé à 7 couronnes dentelées (`Fir`, `Snow`, tronc `Bark`), décoré de **16 nœuds de laine rouge** (`Fabric` : deux boucles, nœud et deux pans) au bord des étages et d'un grand nœud au sommet, à la place d'une étoile.
- Aspect Rare (Art Bible §55) : accessoire textile, aucune lumière, aucun mouvement (les ampoules et l'étoile restent aux sapins Épique et Légendaire). Collision : le tronc.

Collisions : dossier `Colliders`, 1 Parts invisibles (Trunk) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "BigFirWool", `Rarity` = "Rare", `SlotType` = "BigFir".

## Synthèse (mesurée sur les FBX relus)

| Modèle | Id | Rareté | Emplacement | Size Studio X × Y × Z (studs) | Limite de l'emplacement (L × P × H) | Tient | Triangles / budget | MeshParts | Prestige proposé (S/D/L/P/M/Son) |
|---|---|---|---|---|---|---|---|---|---|
| `MET_Collection_PathLightLantern` | `PathLightLantern` | Common | `PathLight` | 1,06 × 3,95 × 0,94 | 2 × 2 × 4 | oui | 228 / 600 | 4 | 1/1/1/0/0/0 = 3 |
| `MET_Collection_ParasolStripe` | `ParasolStripe` | Common | `Parasol` | 7,76 × 8,48 × 7,76 | pied ≤ 4 × 4, toile ≤ celle de la base (9,71), hauteur ≤ 10 | oui | 310 / 600 | 5 | 1/1/0/0/0/0 = 2 |
| `MET_Collection_SkiRackPainted` | `SkiRackPainted` | Common | `SmallDecor` | 7,32 × 5,54 × 2,91 | 9 × 5 × 6 | oui | 847 / 900 | 5 | 1/2/0/0/0/0 = 3 |
| `MET_Collection_LampCrown` | `LampCrown` | Common | `Lamp` | 1,57 × 12,94 × 1,57 | 3 × 3 × 13 | oui | 464 / 600 | 4 | 1/1/1/0/0/0 = 3 |
| `MET_Collection_LightsGolden` | `LightsGolden` | Common | `Garland` | 8,24 × 2,64 × 0,28 | module ≤ 20 de long, ≤ 12 de haut | oui | 592 / 600 | 4 | 1/1/1/0/0/0 = 3 |
| `MET_Collection_FlagGold` | `FlagGold` | Common | `Flag` | 6,78 × 21,60 × 1,62 | 7 × 3 × 23 | oui | 732 / 900 | 5 | 0/2/0/0/0/0 = 2 |
| `MET_Collection_ArchLantern` | `ArchLantern` | Common | `Arch` | 30,60 × 19,63 × 4,74 | 32 × 8 × 22 | oui | 1032 / 2000 | 5 | 1/1/1/0/0/0 = 3 |
| `MET_Collection_InnGoldSign` | `InnGoldSign` | Common | `Facade` | 56,00 × 32,00 × 40,00 | habillage (emprise du bâtiment) | oui | 308 / 600 | 4 | 1/1/0/0/0/0 = 2 |
| `MET_Collection_RestoChalet` | `RestoChalet` | Common | `Facade` | 40,00 × 27,00 × 32,00 | habillage (emprise du bâtiment) | oui | 269 / 600 | 4 | 1/2/0/0/0/0 = 3 |
| `MET_Collection_SnowmanSkier` | `SnowmanSkier` | Rare | `Snowman` | 5,12 × 6,02 × 5,23 | 6 × 6 × 8 | oui | 818 / 1200 | 5 | 2/2/0/0/0/0 = 4 |
| `MET_Collection_SnowmanFamily` | `SnowmanFamily` | Rare | `Snowman` | 5,45 × 5,14 × 4,69 | 6 × 6 × 8 | oui | 1404 / 1500 | 5 | 2/2/0/0/0/0 = 4 |
| `MET_Collection_BigFirWool` | `BigFirWool` | Rare | `BigFir` | 13,29 × 28,07 × 13,73 | 14 × 14 × 30 | oui | 1014 / 1600 | 4 | 2/2/0/0/0/0 = 4 |

Total : **8018 triangles** pour 12 modèles, 54 MeshParts. Paliers (§55.2) : Commun 1 à 3, Rare 4 à 6 ; ordre tenu dans la catégorie Décor (Commun ≤ 3 < Rare ≥ 4). Notes proposées par l'Art, à revoir avec la planche.

## Bases remplacées ou habillées

| Objet | Base sans coffre remplacée (même emplacement) | Base relue (studs, X × Y × hauteur) |
|---|---|---|
| `PathLightLantern` | `MET_Decor_BollardLight_A` | 0,93 × 0,93 × 3,07 |
| `ParasolStripe` | `MET_Decor_Parasol_A` | 9,71 × 9,71 × 9,36 |
| `SkiRackPainted` | `MET_Decor_SkiRack_A` | 8,93 × 2,07 × 5,94 |
| `LampCrown` | `MET_Decor_Lamp_A` | 1,57 × 1,57 × 12,21 |
| `FlagGold` | `MET_Decor_FlagPole_A` | 6,38 × 1,79 × 22,57 |
| `ArchLantern` | `MET_Landmark_WelcomeArch_A` | 31,07 × 5,89 × 22,21 |
| `SnowmanSkier, SnowmanFamily` | `MET_Decor_Snowman_A` | 5,24 × 3,00 × 6,64 |
| `BigFirWool` | `MET_Tree_Fir_L` | 14,41 × 14,62 × 28,82 |
| `InnGoldSign` | `MET_Village_Inn_1 (habillé)` | 56,00 × 40,00 × 32,00 |
| `RestoChalet` | `MET_Village_Resto_1 (habillé)` | 40,00 × 32,00 × 27,00 |

`LightsGolden` : même module et mêmes accroches que `LightsWarm` (`village_kit.garland`) et `MET_Decor_Garland_Star` (8 studs entre `Hook_L` et `Hook_R`, même boîte `_Anchor` de 8,24 × 2,64).

## Image à envoyer

- **`MET_Facade_RestoFresco.png`** (`assets/textures/catalog/`, 1024 × 416, déjà générée par `model_catalog_legendary.py`, **jamais envoyée**) : à envoyer **une fois** (type Image) avec ce lot, puis poser son ID en `TextureID` (couleur blanche) sur `MET_Collection_RestoChalet_Roof_Fresco`. La fresque est peinte (soleil ocre, sommets, sapins, fleurs), sans dorure : elle convient à l'aspect Commun. Sans elle, la pièce reste en enduit blanc (`Plaster`).
- Aucune autre image : le bois `WoodLight` reprend la texture `rough_wood` déjà envoyée (SurfaceAppearance de la finition).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Collection`) :
   - `FinishImport { name = "MET_Collection_PathLightLantern", folder = "Collection", x = 1.06, y = 3.95, z = 0.94, parts = 4 }`
   - `FinishImport { name = "MET_Collection_ParasolStripe", folder = "Collection", x = 7.76, y = 8.48, z = 7.76, parts = 5 }`
   - `FinishImport { name = "MET_Collection_SkiRackPainted", folder = "Collection", x = 7.32, y = 5.54, z = 2.91, parts = 5 }`
   - `FinishImport { name = "MET_Collection_LampCrown", folder = "Collection", x = 1.57, y = 12.94, z = 1.57, parts = 4 }`
   - `FinishImport { name = "MET_Collection_LightsGolden", folder = "Collection", x = 8.24, y = 2.64, z = 0.28, parts = 4 }`
   - `FinishImport { name = "MET_Collection_FlagGold", folder = "Collection", x = 6.78, y = 21.6, z = 1.62, parts = 5 }`
   - `FinishImport { name = "MET_Collection_ArchLantern", folder = "Collection", x = 30.6, y = 19.63, z = 4.74, parts = 5 }`
   - `FinishImport { name = "MET_Collection_InnGoldSign", folder = "Collection", x = 56, y = 32, z = 40, parts = 4 }`
   - `FinishImport { name = "MET_Collection_RestoChalet", folder = "Collection", x = 40, y = 27, z = 32, parts = 4 }`
   - `FinishImport { name = "MET_Collection_SnowmanSkier", folder = "Collection", x = 5.12, y = 6.02, z = 5.23, parts = 5 }`
   - `FinishImport { name = "MET_Collection_SnowmanFamily", folder = "Collection", x = 5.45, y = 5.14, z = 4.69, parts = 5 }`
   - `FinishImport { name = "MET_Collection_BigFirWool", folder = "Collection", x = 13.29, y = 28.07, z = 13.73, parts = 4 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_collection_lot1_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Brass`, `Fresco` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; aucune capture Studio (qualité haute et basse, éclairage Realistic, à faire à l'import, DEC-025). Statut : **exécuté localement** (généré, exporté, FBX relus).
- Le contrat de pose (objet complet qui remplace la base, habillage pour les façades, attributs `CollectionId`, `Rarity`, `SlotType`) est une **proposition de l'Art** : aucun code ne pose encore ces modèles (Lead).
- Vitres `Light` (borne, lampadaire, arche, guirlande) : Neon en permanence après la finition ; « éteintes le jour » suppose que le code les passe en verre éteint de jour, comme pour les autres lumières (à confirmer par le Lead).
- `BigFirWool`, `SnowmanFamily` et `ArchLantern` dépassent les 600 triangles visés (sous les 2 000) : formes rondes et objet de 30 studs ; à alléger si la mesure PS5 le demande (moins de segments sur les boules).
- Les 7 objets « à adapter » reprennent l'idée des Légendaires v5 du même nom (`MET_Decor_LampCrown`, `MET_Decor_Garland_Star`, `MET_Decor_FlagPole_GoldTop`, `MET_Landmark_WelcomeArch_Lantern`, `MET_Facade_InnGoldSign`, `MET_Facade_RestoChalet`) : ceux-ci, jamais importés, ne correspondent plus à la v6 (ils sont Communs) ; ne pas les envoyer.

## Résultat de l'import (2026-12-09, 15:17 à 15:30 UTC, Studio Director, accord du créateur à 15:17 UTC)

Statut : **importé dans Studio** (MET_Sandbox, version **392** du place). Pas encore vérifié en jeu : la pose sur les emplacements n'est pas encore branchée.

| Objet | Asset ID | Size après FinishImport |
|---|---|---|
| `MET_Collection_PathLightLantern` | 113445334838029 | 1,06 × 3,95 × 0,94 |
| `MET_Collection_ParasolStripe` | 134212319821681 | 7,76 × 8,48 × 7,76 |
| `MET_Collection_SkiRackPainted` | 87133414134421 | 7,32 × 5,54 × 2,91 |
| `MET_Collection_LampCrown` | 79171648042669 | 1,57 × 12,94 × 1,57 |
| `MET_Collection_LightsGolden` | 139091333633097 | 8,24 × 2,64 × 0,28 |
| `MET_Collection_FlagGold` | 104877400963267 | 6,78 × 21,60 × 1,62 |
| `MET_Collection_ArchLantern` | 91682647806969 | 30,60 × 19,63 × 4,74 |
| `MET_Collection_InnGoldSign` | 119585654091023 | 56,00 × 32,00 × 40,00 |
| `MET_Collection_RestoChalet` | 134696858529634 | 40,00 × 27,00 × 32,00 |
| `MET_Collection_SnowmanSkier` | 88625862719461 | 5,12 × 6,02 × 5,23 |
| `MET_Collection_SnowmanFamily` | 101039394863798 | 5,44 × 5,14 × 4,69 |
| `MET_Collection_BigFirWool` | 117686258911012 | 13,29 × 28,07 × 13,72 |

- Les 12 envois sont tous modérés « Approved ».
- Le dossier `MET_Assets.Collection` a été créé. Écarts de taille : 0,01 stud au plus. Le nombre de MeshParts correspond à la fiche pour les 12 objets.
- La finition a donné « 12 modèle(s) finis ». Chaque objet a ses SurfaceAppearance, ses collisions et ses repères, comme prévu par la table `SPECS`.
- Captures : `import-collection-lot1-studio-2026-12-09.jpg` (qualité haute) et `import-collection-lot1-studio-bas-2026-12-09.jpg` (qualité basse). Les 10 décors autonomes sont posés à côté d'un repère d'avatar de 5 studs.
  - Rendu conforme à la planche.
  - Lisible en qualité basse.
  - Les bonshommes de neige restent visibles sur la neige grâce aux bonnets rouges et aux ombres.
  - Les 2 habillages de façade n'ont pas été posés : ils se montent sur un bâtiment.
- Pas fait :
  - l'essai des habillages `InnGoldSign` et `RestoChalet` sur leur bâtiment ;
  - la pose sur un emplacement de plan, qui attend le branchement des modèles de station par le Lead.
