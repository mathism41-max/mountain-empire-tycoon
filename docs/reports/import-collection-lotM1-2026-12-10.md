# Import — Collection v7, lot M1 : 8 objets 3D Mythiques et Divins — 2026-12-10

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Studio Director, 2026-12-10 (agent Art permanent, DEC-088, demande du créateur) : **les plus rares d'abord** : parmi les 15 Mythiques et 8 Divins, les objets qui sont des **objets 3D** (pas les auras, effets, titres, cadres ni impacts). Travail préparatoire : **rien n'entre dans la version jouée ce soir**.

**8 objets, 8 FBX** : `BrazierSummit`, `SnowWheel`, `Montgolfiere`, `ForgeEmber` (monuments), `GearParaglider` (Mythiques), `AuroraSpire`, `GearAuroraBoard`, `GadgetAuroraWand` (Divins). Choix : `RideDogSled` (`MET_Glisse_DogSled_A`) et `PalAuroraSpirit` (`AuroraWolf`, compagnons) ont **déjà un modèle importé** (audit du 2026-12-09) : pas de nouveau maillage, seulement leur **carte** (rendu des FBX du dépôt).

Budget demandé : **≤ 2 000 triangles (visé < 1 500) et ≤ 5 MeshParts par objet**, une matière par MeshPart, collisions séparées (Parts simples de la finition). Signatures (Art Bible §55.2, §55.3) : **Mythique** = forme unique, liseré Neon rouge brillant `Ember` #E8343F, repères de braises (Part séparée `Embers`) ; **Divin** = **une seule pièce `_Aurora`** (Neon, couleur animée par le code sur les 7 clés de l'arc-en-ciel doré, §47.2), cristal et or, repères `Glint` et poussière de cristal. Aucune PointLight (DEC-082), aucun texte ni logo (DEC-050), aucune image nouvelle (pierre et bois sombre reprennent les textures déjà envoyées).

**Cartes 512 × 512** (fond transparent, cadrage 3/4) : `assets/icons/collection/<Id>.png`, pour la future bande d'ouverture des coffres. Sur les cartes des Divins, la pièce `_Aurora` montre les 7 clés de l'arc-en-ciel doré réparties le long de la pièce (instantané de l'animation) ; dans le jeu, la pièce a une couleur à la fois.

Cartes des 3 Mythiques et Divins **déjà modélisés** (même cadrage, même éclairage, FBX du dépôt relus, rien de remodelé) : `PalChamoisEmber`, `RideDogSled` (traîneau et 4 chiens `MET_Animal_SledDog_Standing` aux repères `Dog_*`), `PalAuroraSpirit` (loup translucide) : `tools/blender/render_collection_cards.py` (réutilisable pour les cartes de tous les objets qui ont déjà un modèle).

## Fichiers

- Script : `tools/blender/model_collection_lotM1.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_collection_lotM1.py -- . [--no-render]`
- Source : `assets/blender/collection/collection_lotM1.blend`
- Export : `assets/models/collection/braziersummit.fbx` (92 Ko) → `MET_Collection_BrazierSummit`
- Export : `assets/models/collection/snowwheel.fbx` (62 Ko) → `MET_Collection_SnowWheel`
- Export : `assets/models/collection/montgolfiere.fbx` (64 Ko) → `MET_Collection_Montgolfiere`
- Export : `assets/models/collection/forgeember.fbx` (55 Ko) → `MET_Collection_ForgeEmber`
- Export : `assets/models/collection/gearparaglider.fbx` (60 Ko) → `MET_Collection_GearParaglider`
- Export : `assets/models/collection/auroraspire.fbx` (68 Ko) → `MET_Collection_AuroraSpire`
- Export : `assets/models/collection/gearauroraboard.fbx` (58 Ko) → `MET_Collection_GearAuroraBoard`
- Export : `assets/models/collection/gadgetaurorawand.fbx` (48 Ko) → `MET_Collection_GadgetAuroraWand`
- Image de contrôle : `assets/models/collection/collection_lotM1_sheet.png`
- Image de contrôle : `assets/models/collection/collection_lotM1_porte.png`
- Image de contrôle : `assets/icons/collection/BrazierSummit.png`
- Image de contrôle : `assets/icons/collection/SnowWheel.png`
- Image de contrôle : `assets/icons/collection/Montgolfiere.png`
- Image de contrôle : `assets/icons/collection/ForgeEmber.png`
- Image de contrôle : `assets/icons/collection/GearParaglider.png`
- Image de contrôle : `assets/icons/collection/AuroraSpire.png`
- Image de contrôle : `assets/icons/collection/GearAuroraBoard.png`
- Image de contrôle : `assets/icons/collection/GadgetAuroraWand.png`
- Finition Studio : `tools/blender/finish_collection_lotM1_studio.luau` (généré, non exécuté)

## `MET_Collection_BrazierSummit`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1492** (budget 2000) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **12,37 × 17,01 × 12,20 studs** (3,46 × 4,76 × 3,42 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_BrazierSummit_Ember` | 232 | Neon | #E8343F | — |
| `MET_Collection_BrazierSummit_Flame_Fire` | 420 | Neon | #FF8A3A | — |
| `MET_Collection_BrazierSummit_Iron` | 716 | Metal | #2A2D33 | — |
| `MET_Collection_BrazierSummit_Snow` | 40 | Snow | #F4F7FB | — |
| `MET_Collection_BrazierSummit_Stone` | 84 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- Grand brasero de 13,2 studs de large (tient dans la base 14 × 14) : socle octogonal de pierre à 3 gradins (`Stone`, texture déjà envoyée) aux joints soulignés de **braise** (`Ember`, Neon #E8343F) ; **trépied de fer forgé géant** (`Iron`) : 3 jambes cambrées à taille fine, volutes aux pieds et sous la vasque, anneau de ceinture, vasque à lèvre épaisse ; veines et lèvre de braise, lit de braises (`Ember`).
- Groupe `Flame` (`Fire`, Neon #FF8A3A) : grande flamme torsadée, langue centrale et 8 flammes penchées vers l'extérieur ; mouvement proposé : vacillement de la Transparency (0 à 0,3) et léger balancement (code).
- Repères : `Fire` (cœur de la flamme : son de crépitement) ; `Ember_1` à `Ember_3` sous la Part séparée `Embers` (braises qui montent, 20 particules au plus, §55.3) ; `Arrival_1` à `Arrival_4` (arrivée de la téléportation « feu de rassemblement », au sol à 8,4 studs du centre, regard vers le brasero : proposition pour le Lead).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Fire` | (0,06 ; 12,40 ; 0,00) | — |
| `Ember_1` | (0,06 ; 14,20 ; 0,00) | — |
| `Ember_2` | (0,96 ; 13,20 ; -0,50) | — |
| `Ember_3` | (-0,74 ; 13,60 ; 0,60) | — |
| `Arrival_1` | (4,26 ; 0,80 ; -7,27) | LookVector (-0 ; 0 ; 1) |
| `Arrival_2` | (0,06 ; 0,80 ; -8,40) | LookVector (-0 ; 0 ; 1) |
| `Arrival_3` | (-4,14 ; 0,80 ; -7,27) | LookVector (0 ; 0 ; 1) |
| `Arrival_4` | (0,06 ; 0,80 ; 8,40) | LookVector (0 ; 0 ; -1) |

Repères `Ember_1`, `Ember_2`, `Ember_3` : sous une Part invisible **séparée** `Embers` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 7 Parts invisibles (Tier1, Tier1_45, Tier2, Tier2_45, Tier3, Tier3_45, Bowl) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "BrazierSummit", `Rarity` = "Mythic", `SlotType` = "Monument".

## `MET_Collection_SnowWheel`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1172** (budget 2000) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **20,64 × 27,56 × 9,85 studs** (5,78 × 7,72 × 2,76 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_SnowWheel_Cabin_Frost` | 152 | Ice | #CFE6F5 | — |
| `MET_Collection_SnowWheel_Iron` | 172 | Metal | #2A2D33 | — |
| `MET_Collection_SnowWheel_Rotor_Ember` | 284 | Neon | #E8343F | — |
| `MET_Collection_SnowWheel_Rotor_Iron` | 540 | Metal | #2A2D33 | — |
| `MET_Collection_SnowWheel_WoodDark` | 24 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Grande roue de 20,6 studs de diamètre et 27,5 de haut (emplacement Monument 24 × 24 × 40) : châssis fixe de fer (`Iron` : 2 portiques en A, longrines, paliers, axe) et quai d'embarquement en bois sombre à 2 marches (`WoodDark`, texture déjà envoyée).
- Groupe `Rotor` (tourne autour du repère `RotorPivot`, axe = LookVector) : 2 jantes, 24 rayons, moyeu et 6 axes de nacelles (`Rotor_Iron`) ; **liseré de braise** (`Rotor_Ember`, Neon #E8343F) : bande sur le pourtour des jantes, hexagramme dans chaque jante, rosace du moyeu et 12 lampes aux axes.
- Groupe `Cabin` (`Cabin_Frost`, glace givrée) : **une seule nacelle** dans le FBX, au pivot du bas (`Cabin_1`) : cuve ouverte, banquette, 4 montants, toit givré à épi, étrier jusqu'à l'axe. **La finition la recopie** aux pivots `Cabin_2` à `Cabin_6` (pièces `_Cabin2_Frost` … `_Cabin6_Frost`, même MeshId : une seule image du maillage en mémoire). Animation proposée : le `Rotor` tourne (1 tour en 40 s, plus vite quand des joueurs sont assis) ; chaque nacelle suit son repère `Cabin_k` **en translation seule** (elle reste verticale).
- Repères : `Seat_1` à `Seat_6` (banquette de chaque nacelle, regard vers l'avant) ; `Board` (quai, arrivée des joueurs) ; `Ember_1`, `Ember_2` (rosaces du moyeu, sous la Part séparée `Embers`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `RotorPivot` | (0,00 ; 17,20 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Board` | (0,00 ; 0,60 ; -3,40) | LookVector (0 ; 0 ; 1) |
| `Ember_1` | (0,00 ; 17,20 ; -2,90) | — |
| `Ember_2` | (0,00 ; 17,20 ; 2,90) | — |
| `Cabin_1` | (0,00 ; 7,20 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Seat_1` | (0,00 ; 2,00 ; 0,75) | LookVector (0 ; 0 ; -1) |
| `Cabin_2` | (8,66 ; 12,20 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Seat_2` | (8,66 ; 7,00 ; 0,75) | LookVector (0 ; 0 ; -1) |
| `Cabin_3` | (8,66 ; 22,20 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Seat_3` | (8,66 ; 17,00 ; 0,75) | LookVector (0 ; 0 ; -1) |
| `Cabin_4` | (0,00 ; 27,20 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Seat_4` | (0,00 ; 22,00 ; 0,75) | LookVector (0 ; 0 ; -1) |
| `Cabin_5` | (-8,66 ; 22,20 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Seat_5` | (-8,66 ; 17,00 ; 0,75) | LookVector (0 ; 0 ; -1) |
| `Cabin_6` | (-8,66 ; 12,20 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Seat_6` | (-8,66 ; 7,00 ; 0,75) | LookVector (0 ; 0 ; -1) |

Repères `Ember_1`, `Ember_2` : sous une Part invisible **séparée** `Embers` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 8 Parts invisibles (Deck, Step, Sill_B, Leg_LB, Leg_RB, Sill_F, Leg_LF, Leg_RF) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CabinCount` = 6, `CollectionId` = "SnowWheel", `Rarity` = "Mythic", `SlotType` = "Monument".

## `MET_Collection_Montgolfiere`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1110** (budget 2000) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **13,76 × 36,00 × 13,76 studs** (3,85 × 10,08 × 3,85 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_Montgolfiere_Ember` | 138 | Neon | #E8343F | — |
| `MET_Collection_Montgolfiere_EmberRed` | 152 | Fabric | #B3202A | — |
| `MET_Collection_Montgolfiere_FabricCream` | 272 | Fabric | #EDE3CF | — |
| `MET_Collection_Montgolfiere_Iron` | 312 | Metal | #2A2D33 | — |
| `MET_Collection_Montgolfiere_WoodLight` | 236 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Montgolfière de 36 studs (13,7 de large : tient dans la base 14 × 14) : **enveloppe à 16 fuseaux alternés** rouge braise (`EmberRed`) et crème (`FabricCream`), bouche ouverte ; **liseré de braise** (`Ember`, Neon #E8343F) : ceinture à l'équateur et 8 gouttes, couronne au sommet, collerette de la bouche, veilleuse du brûleur.
- Nacelle d'osier de 5 × 5 studs (`WoodLight`, texture déjà envoyée) à bourrelet, 6 sacs de lest (`FabricCream`) ; brûleur de fer (`Iron`) : 4 montants, cadre, serpentin, 2 bouteilles, **16 câbles** jusqu'à la bouche.
- **Tout le modèle monte et descend** (capacité « on monte à bord », 60 studs ; mouvement proposé : ± 0,6 stud au repos, 4 s) : aucune pièce fixe, le code déplace le Model par son pivot (`BalloonPivot`). Amarres : **pas de maillage** (elles s'allongeraient) : 4 `Beam` ou `RopeConstraint` du code entre `Tether_k` (au sol, à 6,6 studs en diagonale, dans l'emplacement 24 × 24) et `TetherTop_k` (coins de la nacelle).
- Repères : `Burner` (flamme du brûleur, regard vers le haut : `Fire` ou particules du code quand il rugit), `Ember_1`, `Ember_2` (braises, Part séparée `Embers`), `Seat_1` à `Seat_4` (4 places debout dans la nacelle), `Board` (marchepied, devant). Collisions : fond et 4 parois de la nacelle (on se tient dedans).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Burner` | (0,00 ; 6,20 ; 0,00) | LookVector (0 ; 1 ; 0) |
| `Ember_1` | (0,00 ; 7,00 ; 0,00) | — |
| `Ember_2` | (0,00 ; 9,50 ; 0,00) | — |
| `Board` | (0,00 ; 0,00 ; -3,40) | LookVector (0 ; 0 ; 1) |
| `BalloonPivot` | (0,00 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Seat_1` | (-1,20 ; 0,30 ; -1,20) | LookVector (0 ; 0 ; -1) |
| `Seat_2` | (1,20 ; 0,30 ; -1,20) | LookVector (0 ; 0 ; -1) |
| `Seat_3` | (-1,20 ; 0,30 ; 1,20) | LookVector (0 ; 0 ; -1) |
| `Seat_4` | (1,20 ; 0,30 ; 1,20) | LookVector (0 ; 0 ; -1) |
| `TetherTop_1` | (2,55 ; 2,30 ; -2,55) | — |
| `Tether_1` | (6,60 ; 0,00 ; -6,60) | — |
| `TetherTop_2` | (-2,55 ; 2,30 ; -2,55) | — |
| `Tether_2` | (-6,60 ; 0,00 ; -6,60) | — |
| `TetherTop_3` | (-2,55 ; 2,30 ; 2,55) | — |
| `Tether_3` | (-6,60 ; 0,00 ; 6,60) | — |
| `TetherTop_4` | (2,55 ; 2,30 ; 2,55) | — |
| `Tether_4` | (6,60 ; 0,00 ; 6,60) | — |

Repères `Ember_1`, `Ember_2` : sous une Part invisible **séparée** `Embers` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 5 Parts invisibles (Floor, Wall_X, Wall_x, Wall_Y, Wall_y) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "Montgolfiere", `Rarity` = "Mythic", `SlotType` = "Monument".

## `MET_Collection_ForgeEmber`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **850** (budget 2000) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **13,40 × 13,67 × 11,60 studs** (3,75 × 3,83 × 3,25 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_ForgeEmber_Ember` | 176 | Neon | #E8343F | — |
| `MET_Collection_ForgeEmber_Hammer_Iron` | 56 | Metal | #2A2D33 | — |
| `MET_Collection_ForgeEmber_Iron` | 234 | Metal | #2A2D33 | — |
| `MET_Collection_ForgeEmber_LeatherDark` | 152 | Leather | #3E2C22 | — |
| `MET_Collection_ForgeEmber_Stone` | 232 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- Forge de 13,4 × 11,6 studs (base 14 × 14), cheminée à 13,6 : dalle, foyer massif, billot et cheminée de pierre (`Stone`, texture déjà envoyée) ; **hotte de fer**, enclume (pied, taille, table, bigorne, talon), buse, cadre du soufflet et pinces (`Iron`) ; **soufflet de cuir** (`LeatherDark`).
- **Braise** (`Ember`, Neon #E8343F) : lit de braises du foyer, gueule de la tuyère, **fer porté au rouge** sur l'enclume, **liseré sur les arêtes et le bord de la hotte**, couronne de la cheminée.
- Groupe `Hammer` (`Hammer_Iron`, grand marteau de fer) : il **frappe** en tournant autour du repère `HammerPivot` (axe = LookVector, ± 35°, 0,5 s par coup, à l'approche) ; à chaque coup, gerbe d'étincelles au repère `Strike`.
- Repères : `Fire` (foyer : crépitement, souffle du soufflet), `Ember_1` à `Ember_3` (étincelles de l'enclume, braises du foyer et de la cheminée, Part séparée `Embers`), `SharpenCenter` (centre de la zone d'affûtage de 20 studs, devant la forge). Collisions : dalle, foyer, cheminée, billot, soufflet.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `HammerPivot` | (0,30 ; 4,10 ; -1,70) | LookVector (0 ; 0 ; -1) |
| `Strike` | (2,45 ; 3,75 ; -1,65) | LookVector (0 ; 1 ; 0) |
| `Fire` | (-2,60 ; 3,50 ; 2,40) | LookVector (0 ; 1 ; 0) |
| `Ember_1` | (2,45 ; 3,85 ; -1,60) | — |
| `Ember_2` | (-2,60 ; 3,70 ; 2,40) | — |
| `Ember_3` | (-2,60 ; 13,80 ; 2,60) | — |
| `SharpenCenter` | (0,00 ; 0,50 ; -2,50) | LookVector (0 ; 0 ; -1) |

Repères `Ember_1`, `Ember_2`, `Ember_3` : sous une Part invisible **séparée** `Embers` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 5 Parts invisibles (Slab, Hearth, Chimney, AnvilBlock, Bellows) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "ForgeEmber", `Rarity` = "Mythic", `SlotType` = "Monument".

## `MET_Collection_GearParaglider`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **796** (budget 2000) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **13,59 × 12,07 × 4,27 studs** (3,81 × 3,38 × 1,20 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_GearParaglider_Ember` | 168 | Neon | #E8343F | — |
| `MET_Collection_GearParaglider_EmberRed` | 176 | Fabric | #B3202A | — |
| `MET_Collection_GearParaglider_FabricCream` | 160 | Fabric | #EDE3CF | — |
| `MET_Collection_GearParaglider_LeatherDark` | 196 | Leather | #3E2C22 | — |
| `MET_Collection_GearParaglider_Rope` | 96 | Fabric | #9C8560 | — |

Pièces nommées pour le code :
- Parapente déployé : aile en arc de 15 studs d'envergure (corde 4,1 au centre, 1,5 aux bouts), **caissons alternés** rouge braise (`EmberRed`) et crème (`FabricCream`), bouts d'aile fermés ; **bord d'attaque de braise** et stabilos (`Ember`, Neon #E8343F), chevron en forme de cime sur l'extrados (aucun logo).
- 16 suspentes de chanvre (`Rope`, rangs A et C) jusqu'aux élévateurs ; sellette de cuir (`LeatherDark`) : dossier, assise, bretelles, ventrale, élévateurs et poignées de frein, taillée pour le torse R15 (2 × 2 × 1).
- Repères : `BodyBackAttachment` (milieu du dos du torse R15, regard vers l'avant) : un `Accessory` (Handle = dossier `_LeatherDark`) se pose seul ; `WingCenter` ; `Ember_L`, `Ember_R` (bouts d'aile : traînée de braises, Part séparée `Embers`). Mouvement proposé : l'aile se balance de ± 4° en roulis selon le virage (code).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `BodyBackAttachment` | (0,00 ; 1,29 ; 0,26) | LookVector (0 ; 0 ; -1) |
| `WingCenter` | (0,00 ; 11,49 ; -0,44) | LookVector (0 ; 0 ; -1) |
| `Ember_L` | (-6,65 ; 9,13 ; -1,12) | — |
| `Ember_R` | (6,65 ; 9,13 ; -1,12) | — |

Repères `Ember_L`, `Ember_R` : sous une Part invisible **séparée** `Embers` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `BodyAttach` = "BodyBackAttachment", `CollectionId` = "GearParaglider", `Rarity` = "Mythic", `SlotType` = "Hold".

## `MET_Collection_AuroraSpire`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1102** (budget 2000) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **11,58 × 23,25 × 12,60 studs** (3,24 × 6,51 × 3,53 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_AuroraSpire_Aurora` | 292 | Neon | #59E8B5 | — |
| `MET_Collection_AuroraSpire_Crystal` | 294 | Ice | #BFE9FF | — |
| `MET_Collection_AuroraSpire_Gold` | 416 | Metal | #E2B03C | — |
| `MET_Collection_AuroraSpire_Snow` | 40 | Snow | #F4F7FB | — |
| `MET_Collection_AuroraSpire_Stone` | 60 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- Flèche de l'aurore de 22,6 studs de haut (base 14 × 14) : socle hexagonal de pierre à 3 gradins (`Stone`, texture déjà envoyée) ; **flèche de cristal facettée** (`Crystal`, Ice, Transparency 0,25), grappe de 8 cristaux au pied, 3 éclats flottants ; **or** (`Gold`) : 3 bagues, couronne de 6 griffes, **carillon de 3 clochettes**, halo à 12 rayons sous la pointe.
- **Une seule pièce `_Aurora`** (Neon, Art Bible §47.3) : rideau d'aurore en hélice (1,6 tour, de 3,4 à 1,7 studs du centre, largeur qui ondule et s'affine), cœur lumineux dans le cristal (visible à travers) et filet dans le joint du socle. Couleur par défaut #59E8B5 ; le script commun des Divins la fait parcourir les 7 clés de l'arc-en-ciel doré (§47.2).
- Repères : `Glint` (pointe, Part séparée `Glint`) ; `Dust_1`, `Dust_2` (poussière de cristal, Part séparée `Dust`, coupée en qualité basse) ; `Chime` (carillon : son à l'approche) ; `AuroraCenter` ; `Arrival_1` à `Arrival_4` (« phare de l'aurore » : arrivée de la téléportation, au sol à 7,8 studs, regard vers la flèche).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Glint` | (0,06 ; 23,05 ; 0,00) | — |
| `Chime` | (0,06 ; 12,35 ; 0,00) | — |
| `Dust_1` | (0,06 ; 3,85 ; 0,00) | — |
| `Dust_2` | (0,06 ; 17,85 ; 0,00) | — |
| `AuroraCenter` | (0,06 ; 12,85 ; 0,00) | — |
| `Arrival_1` | (3,96 ; 0,75 ; -6,75) | LookVector (-0 ; 0 ; 1) |
| `Arrival_2` | (0,06 ; 0,75 ; -7,80) | LookVector (-0 ; 0 ; 1) |
| `Arrival_3` | (-3,84 ; 0,75 ; -6,75) | LookVector (0 ; 0 ; 1) |
| `Arrival_4` | (0,06 ; 0,75 ; 7,80) | LookVector (0 ; 0 ; -1) |

Repères `Glint` : sous une Part invisible **séparée** `Glint` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Repères `Dust_1`, `Dust_2` : sous une Part invisible **séparée** `Dust` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 10 Parts invisibles (Tier1_0, Tier1_1, Tier1_2, Tier2_0, Tier2_1, Tier2_2, Tier3_0, Tier3_1, Tier3_2, Spire) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "AuroraSpire", `Rarity` = "Divine", `SlotType` = "Monument".

## `MET_Collection_GearAuroraBoard`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **972** (budget 2000) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **3,82 × 1,34 × 9,40 studs** (1,07 × 0,38 × 2,63 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_GearAuroraBoard_Aurora` | 248 | Neon | #59E8B5 | — |
| `MET_Collection_GearAuroraBoard_Crystal` | 72 | Ice | #BFE9FF | — |
| `MET_Collection_GearAuroraBoard_Gold` | 412 | Metal | #E2B03C | — |
| `MET_Collection_GearAuroraBoard_Lacquer` | 64 | SmoothPlastic | #1B2A4E | — |
| `MET_Collection_GearAuroraBoard_LeatherDark` | 176 | Leather | #3E2C22 | — |

Pièces nommées pour le code :
- Planche de 6,1 studs (1,7 de large) à spatule et talon relevés : dessus de **laque bleu nuit** (`Lacquer`), **carres et bouts d'or** (`Gold`), **semelle de cristal** (`Crystal`, Transparency 0,25) ; fixations d'or à sangles de cuir (`LeatherDark`), en travers, ouverture en canard ± 12° ; filigrane d'or (2 volutes, étoile à 8 branches) ; 2 ailerons de cristal sous le talon.
- **Une seule pièce `_Aurora`** : quille lumineuse sous la semelle, 2 ailes de 3 plumes et **2 traînes ondulantes** de 3,4 studs derrière le talon (couleur animée par le code, 7 clés §47.2).
- Repères (convention de la planche de pin, fiche glisse) : `Seat` (centre du dessus ; l'avatar se tient de profil, regard vers +X Roblox), `Foot_Front`, `Foot_Back`, `Nose` (sens du vol = −Z Roblox), `Trail_L`, `Trail_R` (bouts des traînes : poussière de cristal, Part séparée `Trails`), `Glint` (Part séparée `Glint`). Attribut `RidePose` = "Board". Aucune collision (objet porté).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat` | (0,00 ; 0,60 ; -1,65) | LookVector (1 ; 0 ; 0) |
| `Foot_Front` | (0,00 ; 0,60 ; -2,60) | LookVector (1 ; 0 ; 0) |
| `Foot_Back` | (0,00 ; 0,60 ; -0,70) | LookVector (1 ; 0 ; 0) |
| `Nose` | (0,00 ; 1,16 ; -4,70) | LookVector (0 ; 0 ; -1) |
| `Trail_L` | (-0,60 ; 0,95 ; 4,65) | — |
| `Trail_R` | (0,60 ; 0,95 ; 4,65) | — |
| `Glint` | (0,00 ; 0,65 ; -1,65) | — |

Repères `Glint` : sous une Part invisible **séparée** `Glint` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Repères `Trail_L`, `Trail_R` : sous une Part invisible **séparée** `Trails` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `RidePose` = "Board", `CollectionId` = "GearAuroraBoard", `Rarity` = "Divine", `SlotType` = "Hold".

## `MET_Collection_GadgetAuroraWand`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **642** (budget 1200) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **1,55 × 1,55 × 3,87 studs** (0,43 × 0,43 × 1,08 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_GadgetAuroraWand_Aurora` | 164 | Neon | #59E8B5 | — |
| `MET_Collection_GadgetAuroraWand_Crystal` | 40 | Ice | #BFE9FF | — |
| `MET_Collection_GadgetAuroraWand_Gold` | 358 | Metal | #E2B03C | — |
| `MET_Collection_GadgetAuroraWand_Lacquer` | 80 | SmoothPlastic | #1B2A4E | — |

Pièces nommées pour le code :
- Baguette de 3,6 studs : manche galbé de **laque bleu nuit** (`Lacquer`), pommeau, 2 viroles, tige et **spirale d'or** (`Gold`) ; à la pointe, **étoile de cristal** à 10 branches (`Crystal`, Transparency 0,25) dans un **soleil d'or** (anneau et 8 rayons).
- **Une seule pièce `_Aurora`** : cœur de l'étoile (visible à travers le cristal) et **anneau en orbite** incliné (couleur animée par le code ; rotation proposée de l'anneau : 1 tour en 3 s, script commun).
- Repères : `Grip` (milieu du manche, regard vers la pointe) = main droite (`RightGripAttachment`, comme le lance-boules du lot 3) ; `Tip` (départ du pont de lumière) ; `Glint` (Part séparée `Glint`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,00 ; 0,78 ; 0,87) | LookVector (0 ; 0 ; -1) |
| `Tip` | (0,00 ; 0,78 ; -1,43) | LookVector (0 ; 0 ; -1) |
| `Glint` | (0,00 ; 0,78 ; -1,43) | — |

Repères `Glint` : sous une Part invisible **séparée** `Glint` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HoldAttach` = "RightGripAttachment", `CollectionId` = "GadgetAuroraWand", `Rarity` = "Divine", `SlotType` = "Instant".

## Synthèse (mesurée sur les FBX relus)

| Modèle | Id | Rareté | Emplacement | Size Studio X × Y × Z (studs) | Limite | Tient | Triangles / budget | MeshParts | Prestige proposé (S/D/L/P/M/Son) |
|---|---|---|---|---|---|---|---|---|---|
| `MET_Collection_BrazierSummit` | `BrazierSummit` | Mythic | `Monument` | 12,37 × 17,01 × 12,20 | emplacement 24 × 24 × 40 | oui | 1492 / 2000 | 5 | 4/3/3/3/2/1 = 16 |
| `MET_Collection_SnowWheel` | `SnowWheel` | Mythic | `Monument` | 20,64 × 27,56 × 9,85 | emplacement 24 × 24 × 40 (dépasse la base 14 × 14 de la sculpture) | oui | 1172 / 2000 | 5 | 4/3/3/3/2/1 = 16 |
| `MET_Collection_Montgolfiere` | `Montgolfiere` | Mythic | `Monument` | 13,76 × 36,00 × 13,76 | emplacement 24 × 24 × 40 | oui | 1110 / 2000 | 5 | 4/3/3/3/2/1 = 16 |
| `MET_Collection_ForgeEmber` | `ForgeEmber` | Mythic | `Monument` | 13,40 × 13,67 × 11,60 | emplacement 24 × 24 × 40 | oui | 850 / 2000 | 5 | 3/4/3/3/2/1 = 16 |
| `MET_Collection_GearParaglider` | `GearParaglider` | Mythic | `Hold` | 13,59 × 12,07 × 4,27 | objet porté ou tenu | oui | 796 / 2000 | 5 | 4/3/3/3/2/1 = 16 |
| `MET_Collection_AuroraSpire` | `AuroraSpire` | Divine | `Monument` | 11,58 × 23,25 × 12,60 | emplacement 24 × 24 × 40 | oui | 1102 / 2000 | 5 | 4/4/4/3/3/2 = 20 |
| `MET_Collection_GearAuroraBoard` | `GearAuroraBoard` | Divine | `Hold` | 3,82 × 1,34 × 9,40 | objet porté ou tenu | oui | 972 / 2000 | 5 | 4/4/4/3/3/2 = 20 |
| `MET_Collection_GadgetAuroraWand` | `GadgetAuroraWand` | Divine | `Instant` | 1,55 × 1,55 × 3,87 | objet porté ou tenu | oui | 642 / 1200 | 4 | 3/4/4/3/3/2 = 19 |

Total : **8136 triangles** pour 8 modèles, 39 MeshParts. Grande roue **après la finition** (5 nacelles recopiées, même MeshId) : 1932 triangles affichés, 10 MeshParts, **5 maillages uniques**.

Paliers (§55.2) : Mythique 15 à 17 (S ≥ 3, L ≥ 3, P ≥ 3, M ≥ 2, son ≥ 1), Divin 18 à 22 (L = 4, P ≥ 3, M ≥ 3, son 2). Notes proposées par l'Art, à revoir avec la planche ; P, M et Son supposent les particules, mouvements et sons proposés (code et son : rien n'est fait).

## Clés et matières

Clés du lot (couleur et matière posées par la finition, table `EXTRA`) :

| Clé | Couleur | Matière | Usage |
|---|---|---|---|
| `Ember` | #E8343F | Neon | braise Mythique : liseré Neon rouge brillant (Art Bible §55.2) |
| `Fire` | #FF8A3A | Neon | flammes et braises des braseros (Art Bible §29) |
| `EmberRed` | #B3202A | Fabric | toile rouge braise : caissons de l'aile du parapente |
| `Frost` | #CFE6F5 | Ice | glace givree : nacelles de la grande roue des neiges |
| `Crystal` | #BFE9FF | Ice | cristal de glace (reprise des lots K et 2) : Transparency 0,25 |
| `Gold` | #E2B03C | Metal | or (reprise des lots K et 2) |
| `Aurora` | #59E8B5 | Neon | piece de l'aurore (Divin) : couleur animee par le code, 7 cles §47.2 |
| `Lacquer` | #1B2A4E | SmoothPlastic | laque bleu nuit : dessus de la planche, manche de la baguette |
| `LeatherDark` | #3E2C22 | Leather | cuir sombre (reprise du lot 3) : sellette, elevateurs, sangles |
| `Rope` | #9C8560 | Fabric | suspentes de chanvre (reprise) |

La finition pose **Transparency 0,25** sur `Crystal`. Textures reprises (SurfaceAppearance déjà envoyées) : `Stone` (socles), `WoodDark` (quai de la grande roue).

## Mouvements

Groupes et pièces animables (script client commun, §55.3 ; rien n'est codé) :

| Modèle | Pièce ou groupe | Mouvement proposé | Repère |
|---|---|---|---|
| `BrazierSummit` | `Flame` | vacillement (Transparency 0 à 0,3, 8 Hz au plus) | `Fire` |
| `BrazierSummit` | — | braises qui montent (20 particules au plus, à moins de 80 studs) | `Ember_1` à `_3` |
| `Montgolfiere` | Model | monte et descend (± 0,6 stud, 4 s) ; à bord : monte à 60 studs (capacité) | `BalloonPivot` |
| `Montgolfiere` | — | le brûleur rugit et crache des braises à l'approche (flamme et particules du code) | `Burner`, `Ember_1`, `Ember_2` |
| `ForgeEmber` | `Hammer` | le marteau frappe (± 35° autour de l'axe, 0,5 s) à l'approche ; étincelles | `HammerPivot`, `Strike` |
| `SnowWheel` | `Rotor` | rotation autour de l'axe (1 tour en 40 s ; plus vite avec des passagers) | `RotorPivot` |
| `SnowWheel` | `Cabin`, `Cabin2` … `Cabin6` | translation avec leur repère `Cabin_k` (restent verticales) | `Cabin_1` à `_6` |
| `GearParaglider` | Model | roulis ± 4° selon le virage ; braises aux bouts d'aile en vol | `Ember_L`, `Ember_R` |
| `AuroraSpire` | `_Aurora` | couleur sur les 7 clés (4 s par tour) ; s'intensifie à l'approche (I 2) | `AuroraCenter` |
| `AuroraSpire` | — | poussière de cristal, carillon à l'approche | `Dust_1`, `Dust_2`, `Chime` |
| `GearAuroraBoard` | `_Aurora` | couleur sur les 7 clés ; poussière de cristal aux traînes en vol | `Trail_L`, `Trail_R` |
| `GadgetAuroraWand` | `_Aurora` | couleur sur les 7 clés ; l'anneau tourne (1 tour en 3 s) | `Tip` |

## Nacelles de la grande roue (finition)

La finition de ce lot contient un bloc en plus (après la finition commune) : pour `MET_Collection_SnowWheel`, elle recopie les MeshParts du groupe `Cabin` aux repères `Cabin_2` à `Cabin_6` (translation seule, noms `…_Cabin<k>_Frost`), sans rien refaire si les copies existent. Sortie attendue : `[MET] MET_Collection_SnowWheel : 5 nacelles recopiées (5 MeshParts)`.

`FinishImport` mesure le modèle **avant** ce bloc (une nacelle) : valeurs de la checklist ci-dessous.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Collection`) :
   - `FinishImport { name = "MET_Collection_BrazierSummit", folder = "Collection", x = 12.37, y = 17.01, z = 12.2, parts = 5 }`
   - `FinishImport { name = "MET_Collection_SnowWheel", folder = "Collection", x = 20.64, y = 27.56, z = 9.85, parts = 5 }`
   - `FinishImport { name = "MET_Collection_Montgolfiere", folder = "Collection", x = 13.76, y = 36, z = 13.76, parts = 5 }`
   - `FinishImport { name = "MET_Collection_ForgeEmber", folder = "Collection", x = 13.4, y = 13.67, z = 11.6, parts = 5 }`
   - `FinishImport { name = "MET_Collection_GearParaglider", folder = "Collection", x = 13.59, y = 12.07, z = 4.27, parts = 5 }`
   - `FinishImport { name = "MET_Collection_AuroraSpire", folder = "Collection", x = 11.58, y = 23.25, z = 12.6, parts = 5 }`
   - `FinishImport { name = "MET_Collection_GearAuroraBoard", folder = "Collection", x = 3.82, y = 1.34, z = 9.4, parts = 5 }`
   - `FinishImport { name = "MET_Collection_GadgetAuroraWand", folder = "Collection", x = 1.55, y = 1.55, z = 3.87, parts = 4 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_collection_lotM1_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Ember`, `Fire`, `EmberRed`, `Frost`, `Crystal`, `Gold`, `Aurora`, `Lacquer`, `LeatherDark` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; aucune capture Studio (qualité haute et basse, éclairage Realistic, à faire à l'import, DEC-025). Statut : **exécuté localement** (généré, exporté, FBX relus, planches et cartes rendues dans Blender). Aucun envoi Open Cloud.
- **Grande roue** : elle ne tient pas dans la base 14 × 14 de la sculpture de neige (20,6 studs de large), mais tient dans l'emplacement Monument **24 × 24 × 40** (MODELES_STATION annexe A) ; en tournant, une nacelle va jusqu'à 11,9 studs du centre (< 12). Si le créateur veut 14 × 14 pour tous les monuments, la roue doit passer à 4 nacelles et 6 studs de rayon (trop petite pour s'y asseoir) : à trancher.
- **Grande roue, budget** : 5 MeshParts dans le FBX, mais **10 MeshParts après la finition** (5 nacelles recopiées, même MeshId, nécessaire pour qu'elles restent verticales quand la roue tourne). Variante possible : roue fixe, 6 nacelles dans une seule MeshPart (5 MeshParts au total, plus d'animation).
- **Bloc de recopie des nacelles non exécuté dans Studio** (comme tous les scripts de finition de ce lot) : à contrôler à l'import (6 nacelles visibles, verticales, au bout des 6 axes).
- **Montgolfière** : tout le modèle bouge (aucune pièce fixe) ; les amarres ne sont pas modélisées (elles s'allongeraient quand le ballon monte) : 4 `Beam` ou `RopeConstraint` du code entre les repères `Tether_k` et `TetherTop_k`. Enveloppe en toile simple (vue des deux côtés seulement si le moteur rend les faces arrière : la bouche est ouverte vers le bas, l'intérieur peut paraître vide en qualité basse).
- **Forge** : le marteau est en fer (manche compris) pour tenir en 5 MeshParts ; le soufflet ne bouge pas (proposition : il peut s'écraser en Size par le code).
- **Parapente** : aile stylisée de 15 studs d'envergure (un vrai parapente ferait ~ 40 studs) ; sellette taillée pour le torse R15 bloc ; sur un avatar Rthro, la sellette flotte ou entre dans le torse (accessoire rigide, comme les sacs du lot 3). Pas d'état « plié » : dans le sac, seule la carte le montre.
- **Planche volante** : posture « de profil » reprise de la planche de pin (`RidePose` = "Board") ; à confirmer avec l'animation de vol (Lead).
- **Pièce `_Aurora`** : la couleur par défaut (#59E8B5, comme le loup et le coffre de l'aurore) reste fixe tant que le script commun des Divins n'existe pas. Les cartes montrent l'arc-en-ciel doré (rendu Blender).
- **Cartes** : rendus Blender (Eevee, fond transparent, 512 × 512), pas des captures Studio : le Neon de Roblox brille un peu différemment. Aucune image n'est envoyée.
- Particules, sons, mouvements et capacités (téléportations, places assises, vol) : seulement des **repères** et des propositions ; rien n'est codé.
