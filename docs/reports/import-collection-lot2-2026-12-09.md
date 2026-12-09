# Import — Collection v6, lot 2 : 9 objets (Commun, Épique, Légendaire, Limited), 10 modèles — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Studio Director, 2026-12-09 (agent Art permanent, DEC-088) : lot 2 de la collection v6, dans l'ordre de l'audit `docs/reports/art-collection-v6-audit-2026-12-09.md` : les 5 décors « à adapter » (DeckchairPlaid, RentalShutRed, IglooLantern, IglooForged, BigFirLantern), puis **LtdNoelSleigh** (Limited de Noël, à livrer avant le 25 décembre) et les 3 monuments Légendaires (StatueChamois, ClockAutomaton, Carousel). Après eux, l'ordre de l'audit ne contient plus de décor Épique ou Légendaire (les suivants sont Mythiques, Divin et Limited du carnaval) : le lot s'arrête à **9 objets, 10 modèles** (RentalShutRed a un habillage par niveau de la location).

Même contrat de pose que le lot 1 : un objet posé **remplace** la base sans coffre de son emplacement (même pivot, au sol, au centre de l'emprise ; façade vers −Z Roblox) ; RentalShutRed est un **habillage** posé au pivot du bâtiment (attribut `OverlayOf`). Chaque Model porte `CollectionId`, `Rarity` et `SlotType`. Les repères des capacités (places assises, apparition, rendez-vous) sont des **propositions** pour le Lead.

**Nom et rangement** : `MET_Collection_<Id>` (et `MET_Collection_RentalShutRed_L1` / `_L2`) dans `ReplicatedStorage.MET_Assets.Collection`.

## Fichiers

- Script : `tools/blender/model_collection_lot2.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_collection_lot2.py -- . [--no-render]`
- Source : `assets/blender/collection/collection_lot2.blend`
- Export : `assets/models/collection/deckchairplaid.fbx` (33 Ko) → `MET_Collection_DeckchairPlaid`
- Export : `assets/models/collection/rentalshutred_l1.fbx` (41 Ko) → `MET_Collection_RentalShutRed_L1`
- Export : `assets/models/collection/rentalshutred_l2.fbx` (52 Ko) → `MET_Collection_RentalShutRed_L2`
- Export : `assets/models/collection/igloolantern.fbx` (76 Ko) → `MET_Collection_IglooLantern`
- Export : `assets/models/collection/iglooforged.fbx` (95 Ko) → `MET_Collection_IglooForged`
- Export : `assets/models/collection/bigfirlantern.fbx` (84 Ko) → `MET_Collection_BigFirLantern`
- Export : `assets/models/collection/ltdnoelsleigh.fbx` (113 Ko) → `MET_Collection_LtdNoelSleigh`
- Export : `assets/models/collection/statuechamois.fbx` (129 Ko) → `MET_Collection_StatueChamois`
- Export : `assets/models/collection/clockautomaton.fbx` (150 Ko) → `MET_Collection_ClockAutomaton`
- Export : `assets/models/collection/carousel.fbx` (181 Ko) → `MET_Collection_Carousel`
- Image de contrôle : `assets/models/collection/collection_lot2_sheet.png`
- Image de contrôle : `assets/models/collection/collection_lot2_contexte.png`
- Finition Studio : `tools/blender/finish_collection_lot2_studio.luau` (généré, non exécuté)

## `MET_Collection_DeckchairPlaid`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **384** (budget 800) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **2,13 × 2,70 × 4,08 studs** (0,60 × 0,76 × 1,14 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_DeckchairPlaid_PlaidGreen` | 36 | Fabric | #2F4F3A | — |
| `MET_Collection_DeckchairPlaid_PlaidRed` | 52 | Fabric | #9E2B2B | — |
| `MET_Collection_DeckchairPlaid_WoodLight` | 296 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Remplace la base `Deckchair` (`MET_Decor_Deckchair_A`) : même emprise, dossier vers +Z Roblox comme la base. Transat de mélèze simple (`WoodLight` : longerons, pieds droits, 7 lattes d'assise, 5 lattes de dossier) et **plaid écossais jeté sur le dossier** (`PlaidRed`, 2 bandes et une traverse `PlaidGreen`).
- Aspect Commun (Art Bible §55.2) : **pas de coussin, de volute, de fronton ni de pied tourné** (ils restent à l'ancien transat Épique `MET_Decor_Deckchair_Plaid`, à ne plus envoyer). Aucune lumière. Aucune collision propre (comme la base).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "DeckchairPlaid", `Rarity` = "Common", `SlotType` = "Deckchair".

## `MET_Collection_RentalShutRed_L1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **336** (budget 600) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **16,49 × 14,66 × 12,46 studs** (4,62 × 4,10 × 3,49 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_RentalShutRed_L1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_RentalShutRed_L1_Fir` | 32 | Grass | #1F3B2D | — |
| `MET_Collection_RentalShutRed_L1_Iron` | 48 | Metal | #2A2D33 | — |
| `MET_Collection_RentalShutRed_L1_PaintRed` | 116 | Wood | #A8322D | — |
| `MET_Collection_RentalShutRed_L1_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_Collection_RentalShutRed_L1_Timber` | 88 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Habillage de `MET_Building_Rental_L1_V3` (location niveau 1 ; même pivot : boîte `_Anchor` centrée sur le bâtiment, même hauteur) : **2 volets de bois peints en rouge** (`PaintRed`) ouverts à plat contre le mur de part et d'autre de la fenêtre, traverses, pentures de fer (`Iron`), cœur découpé (`Timber`, sombre) ; **jardinière rouge** sous l'appui, brins de sapin (`Fir`) et neige.
- Volets étroits (0,24 m) : la fenêtre est serrée entre la porte, le poteau d'angle et les skis posés contre le mur. Aucune lumière, aucune collision.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Building_Rental_L1_V3", `CollectionId` = "RentalShutRed", `Rarity` = "Common", `SlotType` = "Facade".

## `MET_Collection_RentalShutRed_L2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **864** (budget 1200) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **19,68 × 17,83 × 13,90 studs** (5,51 × 4,99 × 3,89 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_RentalShutRed_L2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_RentalShutRed_L2_Fir` | 56 | Grass | #1F3B2D | — |
| `MET_Collection_RentalShutRed_L2_Iron` | 144 | Metal | #2A2D33 | — |
| `MET_Collection_RentalShutRed_L2_PaintRed` | 304 | Wood | #A8322D | — |
| `MET_Collection_RentalShutRed_L2_Snow` | 88 | Snow | #F4F7FB | — |
| `MET_Collection_RentalShutRed_L2_Timber` | 264 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Habillage de `MET_Building_Rental_L2_V2` (location niveau 2 ; même pivot que le bâtiment) : **6 volets rouges** (`PaintRed`, traverses, pentures `Iron`, cœur découpé `Timber`) aux 2 fenêtres de la façade et à la petite fenêtre du mur latéral, **2 jardinières rouges** fleuries de sapin sous les fenêtres de façade (peu profondes : les râteliers à skis sont juste devant).
- Pas de volets aux 2 fenêtres du pignon (trop rapprochées). Aucune lumière, aucune collision.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Building_Rental_L2_V2", `CollectionId` = "RentalShutRed", `Rarity` = "Common", `SlotType` = "Facade".

## `MET_Collection_IglooLantern`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1365** (budget 2000) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **9,00 × 7,55 × 10,02 studs** (2,52 × 2,11 × 2,81 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_IglooLantern_Brass` | 286 | Metal | #B08D57 | — |
| `MET_Collection_IglooLantern_Fur` | 80 | Fabric | #D8CBB0 | — |
| `MET_Collection_IglooLantern_Ice` | 104 | Ice | #B4D7EC | — |
| `MET_Collection_IglooLantern_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_Collection_IglooLantern_Light` | 48 | Neon | #FFB65C | — |
| `MET_Collection_IglooLantern_Snow` | 657 | Snow | #F4F7FB | — |
| `MET_Collection_IglooLantern_SnowShade` | 178 | Snow | #C9D6EA | — |

Pièces nommées pour le code :
- **Coque d'igloo creuse** commune aux deux igloos Épiques (kit) : dôme de blocs de neige (`Snow`, joints d'assises `SnowShade`), **porche en arc** de 2,6 studs de large et 5,55 de haut (un avatar de 5 studs y passe debout), intérieur de 4 studs de rayon et 6,25 de haut.
- Habillage aux lanternes : **2 piliers de blocs de glace** (`Ice`) portant de grandes **lanternes de laiton allumées** (`Brass`, vitres `Light` #FFB65C), une lanterne suspendue sous la voûte et une petite sur la table de glace (la lueur chaude se voit par la porte), banquette de neige en arc et **4 peaux de mouton** (`Fur`), épi de laiton.
- Aspect Épique (§55.2) : laiton, glace taillée, lueur chaude ; aucun mouvement, aucune particule, aucune PointLight.
- Repères `Seat_1` à `Seat_4` (sur les peaux, regard vers la porte) et `Entrance` (devant le porche) pour la capacité « abri » (4 places). Collisions : 13 boîtes en anneau (2 rangs, la porte reste libre) et les 2 piédroits du porche.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat_1` | (-2,43 ; 1,70 ; 1,80) | LookVector (1 ; 0 ; -0) |
| `Seat_2` | (-0,99 ; 1,70 ; 3,08) | LookVector (0 ; 0 ; -1) |
| `Seat_3` | (0,99 ; 1,70 ; 3,08) | LookVector (-0 ; 0 ; -1) |
| `Seat_4` | (2,43 ; 1,70 ; 1,80) | LookVector (-1 ; 0 ; -0) |
| `Entrance` | (0,00 ; 0,00 ; -5,94) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 15 Parts invisibles (Wall_1, Wall_2, Wall_3, Wall_4, Wall_5, Wall_6, Wall_7, Wall_8, Wall_9, WallHigh_1, WallHigh_2, WallHigh_3, WallHigh_4, PorchL, PorchR) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "IglooLantern", `Rarity` = "Epic", `SlotType` = "Igloo".

## `MET_Collection_IglooForged`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1940** (budget 2000) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **9,00 × 7,60 × 10,60 studs** (2,52 × 2,13 × 2,97 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_IglooForged_Bark` | 92 | Wood | #4A3222 | — |
| `MET_Collection_IglooForged_FurBrown` | 96 | Fabric | #8A6A4E | — |
| `MET_Collection_IglooForged_Iron` | 981 | Metal | #2A2D33 | — |
| `MET_Collection_IglooForged_Light` | 60 | Neon | #FFB65C | — |
| `MET_Collection_IglooForged_Snow` | 497 | Snow | #F4F7FB | — |
| `MET_Collection_IglooForged_SnowShade` | 178 | Snow | #C9D6EA | — |
| `MET_Collection_IglooForged_WoodLight` | 36 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Même **coque d'igloo creuse** que `IglooLantern` (kit), habillée de **fer forgé** (`Iron`) : cadre en arc sur la face du porche, **porte forgée à deux vantaux** (barreaux, traverse, volute, fleuron au sommet) ouverte vers l'extérieur et rabattue à 20° de la façade, 2 **lanternes de fer forgé** sur consoles à volute (vitres `Light`), épi de fer au sommet.
- Intérieur : **banc de rondins couvert de peaux brunes** (`WoodLight`, `Bark`, `FurBrown`) et **brasero de fer** à braises chaudes (`Light`, Neon : la lueur se voit par la porte ; aucune particule, aucune PointLight).
- Aspect Épique (§55.2) : fer forgé et lueur chaude, aucun mouvement (la porte est fixe). Repères `Seat_1` à `Seat_4` et `Entrance`, collisions comme `IglooLantern` (la porte ouverte n'a pas de collision).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat_1` | (-2,38 ; 1,50 ; 2,07) | LookVector (1 ; 0 ; -0) |
| `Seat_2` | (-0,97 ; 1,50 ; 3,32) | LookVector (0 ; 0 ; -1) |
| `Seat_3` | (0,97 ; 1,50 ; 3,32) | LookVector (-0 ; 0 ; -1) |
| `Seat_4` | (2,38 ; 1,50 ; 2,07) | LookVector (-1 ; 0 ; -0) |
| `Entrance` | (0,00 ; 0,00 ; -5,65) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 15 Parts invisibles (Wall_1, Wall_2, Wall_3, Wall_4, Wall_5, Wall_6, Wall_7, Wall_8, Wall_9, WallHigh_1, WallHigh_2, WallHigh_3, WallHigh_4, PorchL, PorchR) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "IglooForged", `Rarity` = "Epic", `SlotType` = "Igloo".

## `MET_Collection_BigFirLantern`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1734** (budget 2000) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **12,90 × 29,16 × 13,33 studs** (3,61 × 8,16 × 3,73 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_BigFirLantern_Bark` | 28 | Wood | #4A3222 | — |
| `MET_Collection_BigFirLantern_Brass` | 580 | Metal | #B08D57 | — |
| `MET_Collection_BigFirLantern_Fir` | 154 | Grass | #1F3B2D | — |
| `MET_Collection_BigFirLantern_Iron` | 512 | Metal | #2A2D33 | — |
| `MET_Collection_BigFirLantern_Light` | 168 | Neon | #FFB65C | — |
| `MET_Collection_BigFirLantern_Snow` | 292 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Grand sapin enneigé à 7 couronnes (`Fir`, `Snow`, tronc `Bark` : même dessin que `BigFirWool`), **14 lanternes de laiton allumées** (`Brass`, vitres `Light` #FFB65C) suspendues à des crochets de fer sous le bord des étages, **épi de fer forgé à volutes et lanterne au sommet** (pas d'étoile : elle reste aux Légendaires).
- Aspect Épique (§55.2) : laiton, fer forgé, la lumière dessine la silhouette ; aucun mouvement, aucune particule, aucune PointLight. Repère `Meet` (point de rendez-vous « Y aller » de la capacité, devant le sapin). Collision : le tronc.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Meet` | (0,00 ; 0,00 ; -7,50) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Trunk) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "BigFirLantern", `Rarity` = "Epic", `SlotType` = "BigFir".

## `MET_Collection_LtdNoelSleigh`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2180** (budget 4000) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **12,55 × 10,00 × 12,32 studs** (3,51 × 2,80 × 3,45 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_LtdNoelSleigh_Bells_Copper` | 240 | Metal | #B06A3B | — |
| `MET_Collection_LtdNoelSleigh_Bells_Velvet` | 72 | Fabric | #3A1F4F | — |
| `MET_Collection_LtdNoelSleigh_Copper` | 320 | Metal | #B06A3B | — |
| `MET_Collection_LtdNoelSleigh_Crystal` | 264 | Ice | #BFE9FF | — |
| `MET_Collection_LtdNoelSleigh_GiftTeal` | 24 | Fabric | #0F6B6B | — |
| `MET_Collection_LtdNoelSleigh_GiftViolet` | 36 | Fabric | #4B2A7A | — |
| `MET_Collection_LtdNoelSleigh_Iris_Iris` | 396 | Neon | #4B2A7A | — |
| `MET_Collection_LtdNoelSleigh_NightIron` | 484 | Foil | #16161C | — |
| `MET_Collection_LtdNoelSleigh_Snow` | 104 | Snow | #F4F7FB | — |
| `MET_Collection_LtdNoelSleigh_Star_Crystal` | 36 | Ice | #BFE9FF | — |
| `MET_Collection_LtdNoelSleigh_Star_Iris` | 28 | Neon | #4B2A7A | — |
| `MET_Collection_LtdNoelSleigh_Velvet` | 176 | Fabric | #3A1F4F | — |

Pièces nommées pour le code :
- **Objet Limited de Noël** (à livrer avant le 25 décembre). Grand traîneau à 4 places : flancs à col de cygne, tablier cintré, dos et plancher en **fer noirci irisé** (`NightIron`, matière `Foil`, Reflectance 0,25 posée par la finition) ; **liseré Neon `Iris`** sur le bord des flancs et du tablier (groupe `Iris` : teinte qui glisse entre violet #4B2A7A, sarcelle #0F6B6B, vert #1F6B3A et cuivre #7A4A22, script commun aux objets Divins et Limited, §47.3) ; **patins de cristal** (`Crystal`, transparence 0,25) ; 2 banquettes de velours nuit (`Velvet`).
- **Chargé de 5 paquets** (`GiftViolet`, `GiftTeal`, rubans et nœuds de cuivre `Copper`) ; **étoile de cristal à cœur irisé** au bout d'un mât cintré (groupe `Star` : tourne, 1 tour en 8 s ; repère `StarPivot`) ; **grelots de cuivre** sur une courroie de velours (groupe `Bells` : tintent et bougent à l'approche, I 1).
- Repères : `Seat_1` à `Seat_4` (banquettes, regard vers l'avant), `Board` (montée à bord, côté gauche), `Glint` (étoile, sous la Part séparée `Glint`). Pas de marque, pas de texte (DEC-050). Collisions : caisse et patins.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat_1` | (-1,25 ; 2,85 ; -0,99) | LookVector (0 ; 0 ; -1) |
| `Seat_2` | (1,25 ; 2,85 ; -0,99) | LookVector (0 ; 0 ; -1) |
| `Seat_3` | (-1,25 ; 2,85 ; 2,11) | LookVector (0 ; 0 ; -1) |
| `Seat_4` | (1,25 ; 2,85 ; 2,11) | LookVector (0 ; 0 ; -1) |
| `StarPivot` | (0,00 ; 8,95 ; -4,29) | LookVector (0 ; 0 ; -1) |
| `Board` | (-3,95 ; 0,00 ; 0,11) | LookVector (0 ; 0 ; -1) |
| `Glint` | (0,00 ; 9,55 ; -4,29) | — |

Repères `Glint` : sous une Part invisible **séparée** `Glint` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 2 Parts invisibles (Hull, Runners) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "LtdNoelSleigh", `Rarity` = "Limited", `SlotType` = "Monument".

## `MET_Collection_StatueChamois`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2800** (budget 4000) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **12,40 × 15,98 × 12,40 studs** (3,47 × 4,47 × 3,47 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_StatueChamois_Brass` | 456 | Metal | #B08D57 | — |
| `MET_Collection_StatueChamois_Flame_GoldLight` | 48 | Neon | #FFD27A | — |
| `MET_Collection_StatueChamois_Gold` | 1792 | Metal | #E2B03C | — |
| `MET_Collection_StatueChamois_Iron` | 80 | Metal | #2A2D33 | — |
| `MET_Collection_StatueChamois_Rock` | 76 | Rock | #7A7D84 | — |
| `MET_Collection_StatueChamois_Snow` | 216 | Snow | #F4F7FB | — |
| `MET_Collection_StatueChamois_Stone` | 132 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- **Chamois de bronze doré** (`Gold`) d'environ 6 studs au garrot et 10 de haut aux cornes, dressé sur un rocher (`Rock`), la patte avant droite posée sur une pierre plus haute, tête tournée vers la vallée ; socle de pierre à marche, dé et corniche (`Stone`, texture déjà envoyée), plaque d'or vierge en façade (aucun texte, DEC-050), neige.
- **4 lanternes de laiton** sur fûts de fer aux angles : vitres `GoldLight` dans le groupe `Flame` (la flamme vacille : Transparency animée par le script commun, §55.3).
- Repères : `Glint` (tête, sous la Part séparée `Glint`) et `Spawn` (point d'apparition de la capacité, devant le socle, regard vers −Z Roblox). Collisions : marche, dé, rocher (le chamois n'en a pas).
- Forme organique faite de volumes simples (ellipsoïdes, membres effilés) : silhouette stylisée lisible de loin (cornes en crochet, pattes fines), **pas une sculpture réaliste** ; voir les limites.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Glint` | (0,91 ; 14,84 ; -3,12) | — |
| `Spawn` | (0,00 ; 0,00 ; -8,50) | LookVector (0 ; 0 ; -1) |

Repères `Glint` : sous une Part invisible **séparée** `Glint` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 3 Parts invisibles (Plinth, Die, Rock) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "StatueChamois", `Rarity` = "Legendary", `SlotType` = "Monument".

## `MET_Collection_ClockAutomaton`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **3020** (budget 4000) |
| MeshParts | 14 |
| Size dans Studio (X × Y × Z) | **10,60 × 28,25 × 11,35 studs** (2,97 × 7,91 × 3,18 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_ClockAutomaton_Automatons_Gold` | 928 | Metal | #E2B03C | — |
| `MET_Collection_ClockAutomaton_Bell_Gold` | 56 | Metal | #E2B03C | — |
| `MET_Collection_ClockAutomaton_GlassDark` | 36 | Glass | #2B3A4F | — |
| `MET_Collection_ClockAutomaton_Gold` | 588 | Metal | #E2B03C | — |
| `MET_Collection_ClockAutomaton_GoldLight` | 72 | Neon | #FFD27A | — |
| `MET_Collection_ClockAutomaton_Hands_Gold` | 52 | Metal | #E2B03C | — |
| `MET_Collection_ClockAutomaton_Iron` | 168 | Metal | #2A2D33 | — |
| `MET_Collection_ClockAutomaton_Plaster` | 92 | Plaster | #ECE6DA | — |
| `MET_Collection_ClockAutomaton_Roof` | 18 | Slate | #3B3F46 | — |
| `MET_Collection_ClockAutomaton_Snow` | 238 | Snow | #F4F7FB | — |
| `MET_Collection_ClockAutomaton_Stone` | 132 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Collection_ClockAutomaton_Timber` | 288 | Wood | #4A3020 | — |
| `MET_Collection_ClockAutomaton_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Collection_ClockAutomaton_WoodLight` | 340 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Tour d'horloge alpine : socle et fût de pierre (`Stone`), corps de planches (`WoodDark`) à poteaux d'angle (`Timber`), corniches (`WoodLight`), toit en pavillon enneigé (`Roof`, `Snow`), clocheton à **cloche d'or** (groupe `Bell`, repère `BellPivot` : elle bat à l'heure), flèche, boule et étoile d'or.
- **Cadran sans chiffres** (enduit `Plaster`, lunette et 12 repères d'or, **halo `GoldLight`**) ; aiguilles d'or dans le groupe `Hands` (repère `HandsPivot`, axe vers −Z Roblox) ; 2 lanternes dorées sur consoles de fer.
- **Balcon des automates** en demi-lune (garde-corps de bois liseré d'or, 2 portes en arc) : **4 automates de bois doré** (2 danseurs au chapeau, 2 danseuses en jupe) sur un plateau tournant (groupe `Automatons`, repère `AutomatonPivot`) : à chaque heure du jeu, le plateau tourne et les personnages dansent (code).
- Repères `Glint` (au-dessus du cadran, Part séparée `Glint`) et `Gather` (devant l'horloge, pour l'émote de rendez-vous). Collisions : socle et tour.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Glint` | (0,00 ; 16,40 ; -3,22) | — |
| `HandsPivot` | (0,00 ; 13,70 ; -3,03) | LookVector (0 ; 0 ; -1) |
| `AutomatonPivot` | (0,00 ; 9,30 ; -3,42) | LookVector (0 ; 0 ; -1) |
| `BellPivot` | (0,00 ; 24,45 ; 0,38) | LookVector (0 ; 0 ; -1) |
| `Gather` | (0,00 ; 0,00 ; -8,62) | LookVector (0 ; 0 ; 1) |

Repères `Glint` : sous une Part invisible **séparée** `Glint` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 2 Parts invisibles (Plinth, Tower) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "ClockAutomaton", `Rarity` = "Legendary", `SlotType` = "Monument".

## `MET_Collection_Carousel`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **3942** (budget 4500) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **13,74 × 19,20 × 13,82 studs** (3,85 × 5,38 × 3,87 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_Carousel_Rotor_Fabric` | 380 | Fabric | #C8282E | — |
| `MET_Collection_Carousel_Rotor_FabricCream` | 344 | Fabric | #EDE3CF | — |
| `MET_Collection_Carousel_Rotor_Gold` | 2548 | Metal | #E2B03C | — |
| `MET_Collection_Carousel_Rotor_GoldLight` | 288 | Neon | #FFD27A | — |
| `MET_Collection_Carousel_Rotor_Snow` | 22 | Snow | #F4F7FB | — |
| `MET_Collection_Carousel_Rotor_WoodLight` | 136 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Collection_Carousel_Snow` | 40 | Snow | #F4F7FB | — |
| `MET_Collection_Carousel_Stone` | 184 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- Carrousel de 13,7 studs de diamètre (tient dans la base 14 × 14) : socle de pierre (`Stone`, fixe) ; **tout le haut tourne** (groupe `Rotor`, repère `RotorPivot`) : plancher de bois, colonne centrale à bagues d'or et miroirs `GoldLight`, **6 chevaux de bois doré** (`Gold`, crinière et selle rouges `Fabric`, tapis crème) sur poteaux d'or, chapiteau à frise crème, lambrequins festonnés et toit conique **rayé rouge et crème**, **18 ampoules dorées** (`GoldLight`), boule, flèche et fanion au sommet.
- Repères `Seat_1` à `Seat_6` (sur la selle de chaque cheval, regard dans le sens de rotation) pour la capacité « on monte dessus » ; `Glint` (boule du sommet, Part séparée `Glint`). Collisions : socle (2 boîtes en octogone) et colonne ; les chevaux n'en ont pas (le code assoit les joueurs).
- Chevaux faits de volumes simples (enveloppes convexes, membres effilés) au galop de manège : silhouette lisible, **pas une sculpture fine** ; voir les limites.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat_1` | (0,00 ; 4,84 ; -5,00) | LookVector (1 ; 0 ; 0) |
| `Seat_2` | (-4,33 ; 5,34 ; -2,50) | LookVector (0 ; 0 ; -1) |
| `Seat_3` | (-4,33 ; 4,84 ; 2,50) | LookVector (-0 ; 0 ; -1) |
| `Seat_4` | (-0,00 ; 5,34 ; 5,00) | LookVector (-1 ; 0 ; -0) |
| `Seat_5` | (4,33 ; 4,84 ; 2,50) | LookVector (-0 ; 0 ; 1) |
| `Seat_6` | (4,33 ; 5,34 ; -2,50) | LookVector (0 ; 0 ; 1) |
| `RotorPivot` | (0,00 ; 0,85 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Glint` | (0,00 ; 17,30 ; 0,00) | — |

Repères `Glint` : sous une Part invisible **séparée** `Glint` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 3 Parts invisibles (Base, Base45, Column) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "Carousel", `Rarity` = "Legendary", `SlotType` = "Monument".

## Synthèse (mesurée sur les FBX relus)

| Modèle | Id | Rareté | Emplacement | Size Studio X × Y × Z (studs) | Limite (L × P × H) | Tient | Triangles / budget | MeshParts | Prestige proposé (S/D/L/P/M/Son) |
|---|---|---|---|---|---|---|---|---|---|
| `MET_Collection_DeckchairPlaid` | `DeckchairPlaid` | Common | `Deckchair` | 2,13 × 2,70 × 4,08 | 4 × 6 × 4 | oui | 384 / 800 | 3 | 1/2/0/0/0/0 = 3 |
| `MET_Collection_RentalShutRed_L1` | `RentalShutRed` | Common | `Facade` | 16,49 × 14,66 × 12,46 | habillage (emprise du bâtiment) | oui | 336 / 600 | 6 | 1/1/0/0/0/0 = 2 |
| `MET_Collection_RentalShutRed_L2` | `RentalShutRed` | Common | `Facade` | 19,68 × 17,83 × 13,90 | habillage (emprise du bâtiment) | oui | 864 / 1200 | 6 | 1/1/0/0/0/0 = 2 |
| `MET_Collection_IglooLantern` | `IglooLantern` | Epic | `Igloo` | 9,00 × 7,55 × 10,02 | 12 × 12 × 8 (igloo gratuit : 10 × 10) | oui | 1365 / 2000 | 7 | 3/3/2/0/0/0 = 8 |
| `MET_Collection_IglooForged` | `IglooForged` | Epic | `Igloo` | 9,00 × 7,60 × 10,60 | 12 × 12 × 8 (igloo gratuit : 10 × 10) ; dépasse 10 × 10 | oui | 1940 / 2000 | 7 | 3/3/2/0/0/0 = 8 |
| `MET_Collection_BigFirLantern` | `BigFirLantern` | Epic | `BigFir` | 12,90 × 29,16 × 13,33 | 14 × 14 × 30 | oui | 1734 / 2000 | 6 | 2/3/3/0/0/0 = 8 |
| `MET_Collection_LtdNoelSleigh` | `LtdNoelSleigh` | Limited | `Monument` | 12,55 × 10,00 × 12,32 | base 14 × 14 (emplacement 24 × 24), ≤ 40 de haut | oui | 2180 / 4000 | 12 | 3/4/3/2/3/0 = 15 |
| `MET_Collection_StatueChamois` | `StatueChamois` | Legendary | `Monument` | 12,40 × 15,98 × 12,40 | base 14 × 14 (emplacement 24 × 24), ≤ 40 de haut | oui | 2800 / 4000 | 7 | 4/4/2/2/1/0 = 13 |
| `MET_Collection_ClockAutomaton` | `ClockAutomaton` | Legendary | `Monument` | 10,60 × 28,25 × 11,35 | base 14 × 14 (emplacement 24 × 24), ≤ 40 de haut | oui | 3020 / 4000 | 14 | 3/4/3/2/2/0 = 14 |
| `MET_Collection_Carousel` | `Carousel` | Legendary | `Monument` | 13,74 × 19,20 × 13,82 | base 14 × 14 (emplacement 24 × 24), ≤ 40 de haut | oui | 3942 / 4500 | 8 | 3/4/3/2/2/0 = 14 |

Total : **18565 triangles** pour 10 modèles, 76 MeshParts. Paliers (§55.2) : Commun 1 à 3, Épique 8 à 10, Légendaire 12 à 14, Limited ≥ 12 (D = 4, M ≥ 3). Notes proposées par l'Art, à revoir avec la planche.

Budgets : décor ≤ 2 000 (§23) ; les **monuments** (emplacement 24 × 24 × 40, objets héros montables) sont budgétés comme un petit bâtiment du village PS5 (2 500 à 5 500, §23), avec 6 monuments au plus par plan (MODELES_STATION, annexe A).

## Clés et matières

Nouvelles clés (couleur et matière posées par la finition, table `EXTRA`) :

| Clé | Couleur | Matière | Usage |
|---|---|---|---|
| `PaintRed` | #A8322D | Wood | bois peint rouge : volets et jardinieres de la location |
| `Fur` | #D8CBB0 | Fabric | peaux de mouton : coussins de l'igloo aux lanternes |
| `FurBrown` | #8A6A4E | Fabric | peaux brunes : banc de l'igloo a la porte forgee |
| `NightIron` | #16161C | Foil | fer noirci irise (Limited) : Reflectance 0,25 posee par la finition |
| `Iris` | #4B2A7A | Neon | liseré irise (Limited) : teinte qui glisse violet, sarcelle, vert, cuivre (code) |
| `Velvet` | #3A1F4F | Fabric | velours nuit violine : banquettes du traineau (Limited) |
| `GiftViolet` | #4B2A7A | Fabric | papier des paquets : violet de la palette Limited |
| `GiftTeal` | #0F6B6B | Fabric | papier des paquets : sarcelle de la palette Limited |
| `Copper` | #B06A3B | Metal | cuivre : rubans des paquets, grelots (Limited) |

Reprises : `Brass`, `Gold`, `GoldLight`, `PlaidRed`, `PlaidGreen`, `Crystal`, `Ice`.

La finition pose aussi **Reflectance 0,25** sur `NightIron` (Limited, §47.3) et **Transparency 0,25** sur `Crystal`. À vérifier en qualité basse dans Studio (§47.4 : rendu de `Foil` sombre).

Aucune image à envoyer : le bois `WoodLight` / `WoodDark` et la pierre `Stone` reprennent les textures déjà envoyées (SurfaceAppearance de la finition).

## Mouvements

Groupes animables (script client commun, §55.3 ; rien n'est codé) :

| Modèle | Groupe | Mouvement proposé | Repère |
|---|---|---|---|
| `LtdNoelSleigh` | `Star` | rotation lente (1 tour en 8 s) | `StarPivot` |
| `LtdNoelSleigh` | `Iris` | teinte Neon qui glisse (violet, sarcelle, vert, cuivre, 12 s) | — |
| `LtdNoelSleigh` | `Bells` | grelots qui tintent et oscillent ± 6° à l'approche (I 1) | — |
| `StatueChamois` | `Flame` | flamme qui vacille (Transparency 0 à 0,35) | — |
| `ClockAutomaton` | `Hands` | aiguilles à l'heure du jeu (axe vers −Z Roblox) | `HandsPivot` |
| `ClockAutomaton` | `Automatons` | à chaque heure du jeu : le plateau tourne d'un tour en 6 s | `AutomatonPivot` |
| `ClockAutomaton` | `Bell` | la cloche bat ± 20° à l'heure | `BellPivot` |
| `Carousel` | `Rotor` | rotation (1 tour en 12 s quand des joueurs sont assis, sinon lente) | `RotorPivot` |

Les Épiques (igloos, grand sapin aux lanternes) ne bougent pas (§55.2 : M = 0).

## Bases remplacées ou habillées

| Objet | Base remplacée ou habillée | Base relue (studs, X × Y × hauteur) |
|---|---|---|
| `DeckchairPlaid` | `MET_Decor_Deckchair_A` | 2,29 × 4,26 × 2,64 |
| `RentalShutRed_L1` | `MET_Building_Rental_L1_V3 (habillé)` | 16,49 × 12,46 × 14,66 |
| `RentalShutRed_L2` | `MET_Building_Rental_L2_V2 (habillé)` | 19,68 × 13,90 × 17,83 |
| `IglooLantern, IglooForged` | `MET_Decor_GardenIgloo_A` | 7,69 × 10,06 × 5,90 |
| `BigFirLantern` | `MET_Tree_Fir_L` | 14,41 × 14,62 × 28,82 |
| `LtdNoelSleigh, StatueChamois, ClockAutomaton, Carousel` | `MET_Landmark_SnowSculpture_A` | 14,00 × 14,00 × 32,70 |

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Collection`) :
   - `FinishImport { name = "MET_Collection_DeckchairPlaid", folder = "Collection", x = 2.13, y = 2.7, z = 4.08, parts = 3 }`
   - `FinishImport { name = "MET_Collection_RentalShutRed_L1", folder = "Collection", x = 16.49, y = 14.66, z = 12.46, parts = 6 }`
   - `FinishImport { name = "MET_Collection_RentalShutRed_L2", folder = "Collection", x = 19.68, y = 17.83, z = 13.9, parts = 6 }`
   - `FinishImport { name = "MET_Collection_IglooLantern", folder = "Collection", x = 9, y = 7.55, z = 10.02, parts = 7 }`
   - `FinishImport { name = "MET_Collection_IglooForged", folder = "Collection", x = 9, y = 7.6, z = 10.6, parts = 7 }`
   - `FinishImport { name = "MET_Collection_BigFirLantern", folder = "Collection", x = 12.9, y = 29.16, z = 13.33, parts = 6 }`
   - `FinishImport { name = "MET_Collection_LtdNoelSleigh", folder = "Collection", x = 12.55, y = 10, z = 12.32, parts = 12 }`
   - `FinishImport { name = "MET_Collection_StatueChamois", folder = "Collection", x = 12.4, y = 15.98, z = 12.4, parts = 7 }`
   - `FinishImport { name = "MET_Collection_ClockAutomaton", folder = "Collection", x = 10.6, y = 28.25, z = 11.35, parts = 14 }`
   - `FinishImport { name = "MET_Collection_Carousel", folder = "Collection", x = 13.74, y = 19.2, z = 13.82, parts = 8 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_collection_lot2_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Brass`, `Gold`, `GoldLight`, `PlaidRed`, `PlaidGreen`, `PaintRed`, `Fur`, `FurBrown`, `Crystal`, `NightIron`, `Iris`, `Velvet`, `GiftViolet`, `GiftTeal`, `Copper` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; aucune capture Studio (qualité haute et basse, éclairage Realistic, à faire à l'import, DEC-025). Statut : **exécuté localement** (généré, exporté, FBX relus).
- **Formes organiques** (chamois, chevaux, automates) : faites de volumes simples (ellipsoïdes, enveloppes convexes, membres effilés). La silhouette se lit de loin (cornes en crochet du chamois, galop de manège), mais ce **n'est pas une sculpture fine** : de près, le chamois et les chevaux restent stylisés et un peu raides. Si le créateur veut un vrai niveau « statue », il faut un sculpteur 3D (modèle fait à la main) ou une ressource libre de droits vérifiée ; l'Art ne le force pas.
- **Igloos** : la coque creuse (booléens exacts dans Blender) laisse entrer un avatar de 5 studs ; les places assises sont des repères (`Seat_*`) : le code doit créer les sièges. Ils dépassent l'igloo gratuit en hauteur (7,6 contre 5,9) mais tiennent dans l'emplacement 12 × 12 × 8 (au sol : 9,0 × 10,0 pour IglooLantern, 9,0 × 10,6 pour IglooForged à cause des vantaux ouverts, contre 7,7 × 10,1 pour l'igloo gratuit).
- **RentalShutRed** : les bâtiments de la location n'ont ni volets ni balcon ; l'habillage ajoute des volets ouverts et des jardinières (pas de balcon). Au niveau 1, les volets sont étroits (place limitée) ; les skis posés contre le mur passent devant. Les versions v1 (`MET_Building_Rental_L1`) n'ont pas d'habillage.
- **Limited** : le noir irisé repose sur `Foil` + Reflectance et sur le script de teinte du liseré (Lead) ; le rendu de `Foil` sombre en qualité basse est à vérifier (§47.4). Sans le script, le liseré reste violet #4B2A7A.
- Les mouvements (étoile, grelots, automates, aiguilles, cloche, carrousel, flammes) ne sont que des **groupes nommés** : aucun code ne les anime encore (Lead). Les capacités (abri, rendez-vous, apparition, montée à bord) sont décrites dans ECONOMIE_BOUTIQUE_V2 §17.4 et restent à coder.
- L'ancien transat Épique `MET_Decor_Deckchair_Plaid` (et sa V2) ne correspond plus à la v6 (Commun) : ne pas l'envoyer.

## Résultat de l'import (2026-12-09, 15:34 à 15:45 UTC, Studio Director, accord du créateur à 15:33 UTC)

Statut : **importé dans Studio** (MET_Sandbox, version **395** du place). Pas vérifié en jeu.

| Objet | Asset ID | Size après FinishImport |
|---|---|---|
| `MET_Collection_DeckchairPlaid` | 79291577505091 | 2,13 × 2,70 × 4,09 |
| `MET_Collection_RentalShutRed_L1` | 125903173174458 | 16,48 × 14,66 × 12,46 |
| `MET_Collection_RentalShutRed_L2` | 108018078354301 | 19,69 × 17,83 × 13,91 |
| `MET_Collection_IglooLantern` | 96710174836563 | 9,00 × 7,55 × 10,02 |
| `MET_Collection_IglooForged` | 113773478166709 | 9,00 × 7,60 × 10,60 |
| `MET_Collection_BigFirLantern` | 126813784920833 | 12,90 × 29,16 × 13,32 |
| `MET_Collection_LtdNoelSleigh` | 119445008002742 | 12,55 × 10,00 × 12,32 |
| `MET_Collection_StatueChamois` | 80799097381672 | 12,40 × 15,98 × 12,40 |
| `MET_Collection_ClockAutomaton` | 117447173022975 | 10,60 × 28,25 × 11,35 |
| `MET_Collection_Carousel` | 84973080815502 | 13,74 × 19,20 × 13,82 |

- Les 10 envois sont « Approved ». Écart de taille : 0,01 stud au plus. Le nombre de MeshParts est conforme pour les 10 modèles.
- La finition a donné « 10 modèle(s) finis », avec les collisions et les repères de la table `SPECS` : les igloos ont 15 collisions et 5 repères, le carrousel en a 7. `MET_Assets.Collection` compte maintenant 22 modèles.
- Captures : `import-collection-lot2-studio-2026-12-09.jpg` (qualité haute) et `import-collection-lot2-studio-bas-2026-12-09.jpg` (qualité basse).
  - Les 8 décors autonomes sont posés à côté du repère d'avatar.
  - Le rendu est conforme à la planche.
  - Le noir irisé du traîneau reste lisible en qualité basse, avec le liseré violet fixe tant qu'aucun script de teinte n'existe.
  - Les habillages `RentalShutRed` n'ont pas été posés sur la location.
- Pas fait : l'essai des habillages sur leur bâtiment, ni aucune animation (rotor, automates, grelots, étoile). Ces animations sont du code du Lead, prévu par DEC-099.
