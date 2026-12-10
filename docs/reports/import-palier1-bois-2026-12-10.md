# Import — Paliers manquants de la V1 : tapis roulant, canon à neige, location — 2026-12-10

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Studio Director, 2026-12-10 (lot Art suivant, agent Art permanent DEC-088) : modèles des paliers visuels qui manquaient pour la V1 du 26/12. Palier 1 « blocs couleur bois » (DEC-077, planche 112 = modèle du palier 1) : clés `Block*` (SmoothPlastic, bruns unis, gris pierre), neige, **une seule touche chaude par objet**, jamais de couleur vive (les planches 111 et 114 ne servent que pour les formes) ; aucun texte ni marque modélisé (DEC-050).

**Contrats lus dans le code avant de modéliser** :
- Tapis : `Config/V1Look` (`ground.carpet = School/MET_School_Carpet_A`, repère `Carpet_1`), `SchoolController.CARPET_MARKS` (positions des repères), `V1Service` (pose au repère). Le tapis n'a **pas de versions** dans le code aujourd'hui (pas de `lookAssets`, pas de cible `Look`) : les versions 1 et 3 sont prêtes à brancher (voir « Branchement proposé »).
- Canon à neige : seul `Tree/MET_Tree_SnowCannon` (bois, ≈ palier 2) est cité (`Config/SkillVisuals`, enveloppe 7,26 × 9,41 × 7,49) ; `MET_Equip_SnowCannon_A` (P2, ≈ palier 3) n'est branché nulle part.
- Location : `Config/Buildings.Rental` (emprise 20 × 14, `assets` = `_L1_V3` puis `_L1`, `levelAssets[2]` = `_L2_V2`, `signs`, recoloration `Customization.Recolorable.Rental`). La location n'a **pas de versions** (`LookRules.TargetOfKind` renvoie nil, « ex. la location »).

## Fichiers

- Script : `tools/blender/model_palier1_bois.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_palier1_bois.py -- . [--no-render]`
- Source : `assets/blender/kit_palier1/palier1_bois.blend`
- Export : `assets/models/kit_palier1/carpet_look1.fbx` (97 Ko) → `MET_School_Carpet_A_Look1`
- Export : `assets/models/kit_palier1/snow_cannon_look1.fbx` (70 Ko) → `MET_Equip_SnowCannon_A_Look1`
- Export : `assets/models/kit_palier1/rental_l1_look1.fbx` (82 Ko) → `MET_Building_Rental_L1_Look1`
- Export : `assets/models/kit_palier1/carpet_look3.fbx` (200 Ko) → `MET_School_Carpet_A_Look3`
- Export : `assets/models/kit_palier1/tbar_pylon_look1.fbx` (44 Ko) → `MET_Lift_Pylon_A_Look1`
- Export : `assets/models/kit_palier1/tbar_hanger_look1.fbx` (27 Ko) → `MET_Lift_TBarHanger_A_Look1`
- Image de contrôle : `docs/reports/img/import-palier1-bois-carpet-look1-2026-12-10.png`
- Image de contrôle : `docs/reports/img/import-palier1-bois-snow-cannon-look1-2026-12-10.png`
- Image de contrôle : `docs/reports/img/import-palier1-bois-rental-l1-look1-2026-12-10.png`
- Image de contrôle : `docs/reports/img/import-palier1-bois-carpet-look3-2026-12-10.png`
- Image de contrôle : `docs/reports/img/import-palier1-bois-tbar-pylon-look1-2026-12-10.png`
- Image de contrôle : `docs/reports/img/import-palier1-bois-tbar-hanger-look1-2026-12-10.png`
- Finition Studio : `tools/blender/finish_palier1_bois_studio.luau` (généré, non exécuté)

## `MET_School_Carpet_A_Look1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2072** (budget 2500) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **11,00 × 14,00 × 134,00 studs** (3,08 × 3,92 × 37,52 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_School_Carpet_A_Look1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_School_Carpet_A_Look1_Belt_Rubber` | 140 | Rubber | #1C1C1E | — |
| `MET_School_Carpet_A_Look1_BlockDark` | 24 | SmoothPlastic | #6B4528 | — |
| `MET_School_Carpet_A_Look1_BlockIron` | 12 | SmoothPlastic | #2A2D33 | — |
| `MET_School_Carpet_A_Look1_BlockLight` | 348 | SmoothPlastic | #8A5A34 | — |
| `MET_School_Carpet_A_Look1_BlockStone` | 48 | SmoothPlastic | #8C8C88 | — |
| `MET_School_Carpet_A_Look1_BlockTimber` | 616 | SmoothPlastic | #4A3020 | — |
| `MET_School_Carpet_A_Look1_RailLight_Light` | 280 | Neon | #FFB65C | — |
| `MET_School_Carpet_A_Look1_Rubber` | 12 | Rubber | #1C1C1E | — |
| `MET_School_Carpet_A_Look1_Sign_BlockSand` | 12 | SmoothPlastic | #C4A06E | — |
| `MET_School_Carpet_A_Look1_Snow` | 572 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Même contrat que `MET_School_Carpet_A` (palier 2, en jeu) : boîte `_Anchor` 11 × 14 × 134 studs, pivot = repère `Carpet_1` de la butte `MET_School_Ground_A`, bande `*_Belt_Rubber` au même profil (8 studs à plat, pente de 8 %, replat), repères `Belt_0..3`, `RideStart`, `RideEnd`, `Exit`, `Queue_1..3`, `Lights_1..2` aux mêmes positions (`SchoolController.CARPET_MARKS`), collisions de la bande et des carters identiques, rubans `*_RailLight_Light` (allumés par `SchoolController`). Remplacement sans toucher au code des routes.
- Palier 1 (DEC-077) : bordures et carters en blocs bruns, tambours en bloc gris pierre, pupitre brun à bouton sombre, **une seule touche chaude** (les rubans `RailLight`). Aucun jaune ni rouge.
- Portique d'entrée sur la file (entre `Queue_1` et `Queue_2`) : socles de pierre, poteaux de bloc clair, linteau sombre, planche **vierge** `MET_School_Carpet_A_Look1_Sign_BlockSand` (brun sable) (6,6 × 1,8 studs, face −Z Roblox) pour le texte « Tapis débutants » (SurfaceGui, Strings ; DEC-050). Repère `Sign`. Passage libre de 5,4 studs entre les poteaux.
- Tunnel : 8 cadres de blocs tous les 10 studs sur la moitié basse, dalles plates en escalier (6 studs au-dessus de la bande), neige sur chaque dalle ; **sans collision** (comme les arceaux du palier 2), seuls le portique (`PortalL`, `PortalR`, `PortalTop`) en a.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Belt_0` | (0,00 ; 0,87 ; -59,00) | — |
| `Belt_1` | (0,00 ; 1,05 ; -49,00) | — |
| `Belt_2` | (0,00 ; 9,19 ; 53,00) | — |
| `Belt_3` | (0,00 ; 9,51 ; 61,00) | — |
| `RideStart` | (0,00 ; 0,85 ; -58,00) | LookVector (0 ; 0 ; 1) |
| `RideEnd` | (0,00 ; 9,49 ; 60,50) | LookVector (0 ; 0 ; 1) |
| `Exit` | (-5,00 ; 8,89 ; 63,00) | LookVector (-1 ; 0 ; 0) |
| `Queue_1` | (0,00 ; 0,25 ; -63,40) | LookVector (0 ; 0 ; 1) |
| `Queue_2` | (0,00 ; 0,25 ; -65,20) | LookVector (0 ; 0 ; 1) |
| `Queue_3` | (0,00 ; 0,25 ; -66,80) | LookVector (0 ; 0 ; 1) |
| `Lights_1` | (0,00 ; 2,85 ; -60,60) | — |
| `Lights_2` | (0,00 ; 11,49 ; 62,50) | — |
| `Sign` | (0,00 ; 9,95 ; -65,90) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 15 Parts invisibles (Belt_1, KerbL_1, KerbR_1, Belt_2, KerbL_2, KerbR_2, Belt_3, KerbL_3, KerbR_3, HousingBottom, HousingTop, Console, PortalL, PortalR, PortalTop) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 1.

## `MET_Equip_SnowCannon_A_Look1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **736** (budget 1200) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **5,60 × 9,51 × 7,47 studs** (1,57 × 2,66 × 2,09 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Equip_SnowCannon_A_Look1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Equip_SnowCannon_A_Look1_BlockDark` | 12 | SmoothPlastic | #6B4528 | — |
| `MET_Equip_SnowCannon_A_Look1_BlockIron` | 48 | SmoothPlastic | #2A2D33 | — |
| `MET_Equip_SnowCannon_A_Look1_BlockLight` | 48 | SmoothPlastic | #8A5A34 | — |
| `MET_Equip_SnowCannon_A_Look1_BlockSand` | 12 | SmoothPlastic | #C4A06E | — |
| `MET_Equip_SnowCannon_A_Look1_BlockStone` | 12 | SmoothPlastic | #8C8C88 | — |
| `MET_Equip_SnowCannon_A_Look1_Fan_BlockStone` | 76 | SmoothPlastic | #8C8C88 | — |
| `MET_Equip_SnowCannon_A_Look1_Head_BlockDark` | 160 | SmoothPlastic | #6B4528 | — |
| `MET_Equip_SnowCannon_A_Look1_Head_BlockLight` | 28 | SmoothPlastic | #8A5A34 | — |
| `MET_Equip_SnowCannon_A_Look1_Head_BlockStone` | 100 | SmoothPlastic | #8C8C88 | — |
| `MET_Equip_SnowCannon_A_Look1_Head_Light` | 12 | Neon | #FFB65C | — |
| `MET_Equip_SnowCannon_A_Look1_Snow` | 220 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Même contrat que `MET_Tree_SnowCannon` (version 2, `Config/SkillVisuals`) : tête orientable = groupe `Head` (`_Head_*`), à tourner autour de l'axe vertical de `HeadPivot` (centre du plateau tournant) ; hélice = groupe `Fan` (`_Fan_BlockStone`), à faire tourner autour de `FanAxis` (LookVector) et avec la tête ; `Nozzle` : sortie du nuage de neige (ParticleEmitter vers l'avant, 15° vers le haut). Le nuage « en cubes » de la planche est un effet du jeu (particules carrées), pas un maillage.
- Palier 1 (DEC-077) : socle de pierre, tour brun foncé à piliers d'angle clairs, chapeau sable, fût octogonal brun clair à bandes sombres, buse grise ; **aucun jaune, bleu ni rouge** (la planche 111 ne sert que pour les formes). Une seule touche chaude : le gyrophare `_Head_Light` (repère `Beacon`, clignotement possible côté jeu ; respecter « réduire les mouvements »).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `HeadPivot` | (0,00 ; 4,90 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Nozzle` | (0,00 ; 8,31 ; -4,07) | LookVector (0 ; 0 ; -1) |
| `FanAxis` | (0,00 ; 8,01 ; -2,96) | LookVector (0 ; 0 ; -1) |
| `Beacon` | (0,00 ; 8,61 ; 1,19) | — |

Collisions : dossier `Colliders`, 2 Parts invisibles (Tower, Head) ; aucune MeshPart ne collisionne.

## `MET_Building_Rental_L1_Look1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1028** (budget 4000) |
| MeshParts | 13 |
| Size dans Studio (X × Y × Z) | **17,34 × 13,22 × 13,49 studs** (4,86 × 3,70 × 3,78 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Building_Rental_L1_Look1_Accent` | 48 | SmoothPlastic | #4A3020 | — |
| `MET_Building_Rental_L1_Look1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Building_Rental_L1_Look1_BlockDark` | 116 | SmoothPlastic | #6B4528 | — |
| `MET_Building_Rental_L1_Look1_BlockIron` | 96 | SmoothPlastic | #2A2D33 | — |
| `MET_Building_Rental_L1_Look1_BlockLight` | 148 | SmoothPlastic | #8A5A34 | — |
| `MET_Building_Rental_L1_Look1_BlockSand` | 60 | SmoothPlastic | #C4A06E | — |
| `MET_Building_Rental_L1_Look1_BlockStone` | 84 | SmoothPlastic | #8C8C88 | — |
| `MET_Building_Rental_L1_Look1_BlockTimber` | 184 | SmoothPlastic | #4A3020 | — |
| `MET_Building_Rental_L1_Look1_Light` | 12 | Neon | #FFB65C | — |
| `MET_Building_Rental_L1_Look1_Primary` | 12 | SmoothPlastic | #5A3B26 | — |
| `MET_Building_Rental_L1_Look1_Secondary` | 72 | SmoothPlastic | #A27A52 | — |
| `MET_Building_Rental_L1_Look1_Sign_BlockSand` | 12 | SmoothPlastic | #C4A06E | — |
| `MET_Building_Rental_L1_Look1_Snow` | 176 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Version palier 1 « blocs couleur bois » (DEC-077) de la location, niveau 1 : même emprise que `MET_Building_Rental_L1_V3` (20 × 14 studs de `Config/Buildings.Rental`), pivot au sol au centre, façade −Z Roblox. Formes de la planche 31 (cabane à pignon en façade) et du « Stand » de la planche 64b (grand comptoir ouvert, étagères de matériel). Aucune couleur vive.
- Enseigne **vierge** `MET_Building_Rental_L1_Look1_Sign_BlockSand` (6,0 × 1,5 studs) sur le pignon : à ajouter à `signs` de `Config/Buildings.Rental` (texte « Location », DEC-050). Repère `Sign`.
- Recoloration (`Customization.Recolorable.Rental`, `CustomizeRules.SlotOfName`) : `_Primary` = porte, `_Secondary` = encadrements du comptoir et de la porte, `_Accent` = planches de rive ; bruns du palier 1 par défaut, SmoothPlastic (aucune texture qui masquerait la couleur).
- Repères : `Customer` (client au comptoir, face au bâtiment), `Staff` (loueur derrière le comptoir, face aux clients), `Door`, `Lamp` (PointLight chaude la nuit si le jeu l'allume ; seule touche chaude). Collisions : `Body` (murs) et `Counter` (comptoir) ; skis, chevalet et lanterne sans collision.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (0,00 ; 9,40 ; -4,85) | LookVector (0 ; 0 ; -1) |
| `Door` | (-3,80 ; 0,00 ; -6,10) | LookVector (0 ; 0 ; -1) |
| `Customer` | (2,75 ; 0,00 ; -6,70) | LookVector (0 ; 0 ; 1) |
| `Staff` | (2,75 ; 0,70 ; -2,30) | LookVector (0 ; 0 ; -1) |
| `Lamp` | (-6,15 ; 6,47 ; -5,00) | — |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body, Counter) ; aucune MeshPart ne collisionne.

## `MET_School_Carpet_A_Look3`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **5506** (budget 6000) |
| MeshParts | 14 |
| Size dans Studio (X × Y × Z) | **11,00 × 14,00 × 134,00 studs** (3,08 × 3,92 × 37,52 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_School_Carpet_A_Look3_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_School_Carpet_A_Look3_Belt_Rubber` | 140 | Rubber | #1C1C1E | — |
| `MET_School_Carpet_A_Look3_Iron` | 808 | Metal | #2A2D33 | — |
| `MET_School_Carpet_A_Look3_Light` | 336 | Neon | #FFB65C | — |
| `MET_School_Carpet_A_Look3_Pane` | 850 | Glass | #CFE3F0 | — |
| `MET_School_Carpet_A_Look3_RailLight_Light` | 280 | Neon | #FFB65C | — |
| `MET_School_Carpet_A_Look3_Rubber` | 12 | Rubber | #1C1C1E | — |
| `MET_School_Carpet_A_Look3_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_School_Carpet_A_Look3_Snow` | 408 | Snow | #F4F7FB | — |
| `MET_School_Carpet_A_Look3_SnowShade` | 72 | Snow | #C9D6EA | — |
| `MET_School_Carpet_A_Look3_Steel` | 624 | Metal | #8E959C | — |
| `MET_School_Carpet_A_Look3_Stone` | 88 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_School_Carpet_A_Look3_WoodDark` | 472 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_School_Carpet_A_Look3_WoodLight` | 1364 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Même contrat que `MET_School_Carpet_A` (palier 2, en jeu) : boîte `_Anchor` 11 × 14 × 134 studs, pivot = repère `Carpet_1` de la butte `MET_School_Ground_A`, bande `*_Belt_Rubber` au même profil (8 studs à plat, pente de 8 %, replat), repères `Belt_0..3`, `RideStart`, `RideEnd`, `Exit`, `Queue_1..3`, `Lights_1..2` aux mêmes positions (`SchoolController.CARPET_MARKS`), collisions de la bande et des carters identiques, rubans `*_RailLight_Light` (allumés par `SchoolController`). Remplacement sans toucher au code des routes.
- Palier 3 (planche 114) : portique de bois sur piliers de pierre (textures PBR déjà envoyées `rough_wood`, `wood_plank_wall`, `rustic_stone_wall_02` : **aucune nouvelle image**), toit à pignon enneigé et glaçons, deux lanternes (repères `Lantern_L`, `Lantern_R`), guirlande lumineuse sous le linteau et le long des 3 premiers modules (ampoules dans `_Light`), tourniquets d'acier de part et d'autre du couloir (décor, sans collision, passage de 3 studs).
- Enseigne **vierge** `MET_School_Carpet_A_Look3_Sign_WoodLight` (5,8 × 1,3 studs, face −Z Roblox, SurfaceAppearance `rough_wood`) : texte « Tapis débutants » posé par le jeu (DEC-050), repère `Sign`. Planchette suspendue sous le linteau : vierge, non nommée (décor).
- Galerie vitrée en berceau sur 72 studs (10 arcs de bois tous les 8 studs, 5,9 studs de dégagement au-dessus de la bande), soubassement de planches, vitres claires `_Pane` (transparence 0,45 par la finition), neige sur le faîte ; **sans collision**.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Belt_0` | (0,00 ; 0,87 ; -59,00) | — |
| `Belt_1` | (0,00 ; 1,05 ; -49,00) | — |
| `Belt_2` | (0,00 ; 9,19 ; 53,00) | — |
| `Belt_3` | (0,00 ; 9,51 ; 61,00) | — |
| `RideStart` | (0,00 ; 0,85 ; -58,00) | LookVector (0 ; 0 ; 1) |
| `RideEnd` | (0,00 ; 9,49 ; 60,50) | LookVector (0 ; 0 ; 1) |
| `Exit` | (-5,00 ; 8,89 ; 63,00) | LookVector (-1 ; 0 ; 0) |
| `Queue_1` | (0,00 ; 0,25 ; -63,40) | LookVector (0 ; 0 ; 1) |
| `Queue_2` | (0,00 ; 0,25 ; -65,20) | LookVector (0 ; 0 ; 1) |
| `Queue_3` | (0,00 ; 0,25 ; -66,80) | LookVector (0 ; 0 ; 1) |
| `Lights_1` | (0,00 ; 2,85 ; -60,60) | — |
| `Lights_2` | (0,00 ; 11,49 ; 62,50) | — |
| `Sign` | (0,00 ; 10,00 ; -66,55) | LookVector (0 ; 0 ; -1) |
| `Lantern_L` | (-3,60 ; 5,85 ; -65,95) | — |
| `Lantern_R` | (3,60 ; 5,85 ; -65,95) | — |

Collisions : dossier `Colliders`, 15 Parts invisibles (Belt_1, KerbL_1, KerbR_1, Belt_2, KerbL_2, KerbR_2, Belt_3, KerbL_3, KerbR_3, HousingBottom, HousingTop, Console, PortalL, PortalR, PortalTop) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 1.

## `MET_Lift_Pylon_A_Look1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **388** (budget 800) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **6,60 × 12,18 × 2,80 studs** (1,85 × 3,41 × 0,78 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Lift_Pylon_A_Look1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Lift_Pylon_A_Look1_BlockDark` | 12 | SmoothPlastic | #6B4528 | — |
| `MET_Lift_Pylon_A_Look1_BlockIron` | 132 | SmoothPlastic | #2A2D33 | — |
| `MET_Lift_Pylon_A_Look1_BlockSand` | 12 | SmoothPlastic | #C4A06E | — |
| `MET_Lift_Pylon_A_Look1_BlockStone` | 124 | SmoothPlastic | #8C8C88 | — |
| `MET_Lift_Pylon_A_Look1_BlockTimber` | 12 | SmoothPlastic | #4A3020 | — |
| `MET_Lift_Pylon_A_Look1_Snow` | 88 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Remplace le pylône greybox du téléski avant la grande réparation (`TrackModels.CreateLift`, branche `not useKit` : `Pylon_n` 1,2 × 13 × 1,2 et `Crossbar_n`). Pivot = pied du pylône (`stationCFrame(pylon, ground, 0)`, −Z Roblox vers l'amont). Câbles du code à ±2,5 studs, posés sur les galets à **12,3 studs** (`supports.y = ground + CABLE_HEIGHT + 0,3`) ; attribut `CableHeight` = 12,3 (même convention que le kit du télésiège, `kitCableHeight`).
- Palier 1 (DEC-077) : mât de bois en bloc, matelas de protection **sable** au lieu du rouge de la planche 66, échelle côté aval, traverse brun foncé enneigée, balanciers sombres à galets gris. Aucune touche chaude (objet de ligne, répété).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `CableUp` | (-2,50 ; 12,30 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `CableDown` | (2,50 ; 12,30 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Mast, Footing) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CableHeight` = 12.3.

## `MET_Lift_TBarHanger_A_Look1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **68** (budget 200) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **1,80 × 5,40 × 0,60 studs** (0,50 × 1,51 × 0,17 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Lift_TBarHanger_A_Look1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Lift_TBarHanger_A_Look1_BlockDark` | 24 | SmoothPlastic | #6B4528 | — |
| `MET_Lift_TBarHanger_A_Look1_BlockIron` | 24 | SmoothPlastic | #2A2D33 | — |
| `MET_Lift_TBarHanger_A_Look1_BlockSand` | 12 | SmoothPlastic | #C4A06E | — |

Pièces nommées pour le code :
- Remplace les pièces greybox `Hanger` (0,2 × 5 × 0,2) et `Bar` (1,8 × 0,25 × 0,25) du téléski avant la grande réparation. Pivot = **bas de la barre** : poser à `head − (0 ; 5,15 ; 0)` (repère `Cable` = point du câble), barre en travers de la ligne (X Roblox). Sans collision, comme aujourd'hui ; 1 perche tous les 24 studs : 3 MeshParts et ≈ 70 triangles seulement.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Cable` | (0,00 ; 5,15 ; 0,00) | — |
| `Bar` | (0,00 ; 0,15 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## Branchement proposé (Lead)

Aucun fichier de `src/` n'est modifié. Propositions pour le **lead-luau-developer**, après l'import :
1. **Tapis** : `V1Look` pose un seul modèle (`ground.carpet`). Pour les paliers, soit une liste par version (`carpetLooks = { [1] = "School/MET_School_Carpet_A_Look1", [2] = "School/MET_School_Carpet_A", [3] = "School/MET_School_Carpet_A_Look3" }`) choisie par une cible `Look` « Carpet » (prix : game-economy-designer), soit le palier 1 en modèle de départ. Même pivot, mêmes repères, mêmes collisions : `SchoolController` n'a rien à changer.
2. **Canon à neige** : versions par le nommage habituel (3 = `Equipment/MET_Equip_SnowCannon_A`, 2 = `Tree/MET_Tree_SnowCannon`, 1 = `Equipment/MET_Equip_SnowCannon_A_Look1`). Même enveloppe (≈ 5,6 × 9,5 × 7,5 contre 7,26 × 9,41 × 7,49), mêmes repères `HeadPivot`, `Nozzle`, `FanAxis`, mêmes groupes `Head` et `Fan` : il peut remplacer `Tree/MET_Tree_SnowCannon` dans `SkillVisuals` aux premiers rangs (taille de `SkillVisuals` à ajuster : `Vector3.new(5.6, 9.51, 7.47)`), ou servir de canon posé au palier 1 si une cible `Look` « SnowCannon » est créée.
3. **Location** : la location garde un modèle par **niveau** (pas de versions). Deux choix, à trancher par le Studio Director avec le créateur : (a) `MET_Building_Rental_L1_Look1` devient le modèle du niveau 1 au début de partie (`assets = { "Buildings/MET_Building_Rental_L1_Look1", "Buildings/MET_Building_Rental_L1_V3", ... }`), la V3 réaliste venant avec une cible `Look` « Rental » ; (b) ajouter `lookAssets = { [1] = ..._L1_Look1, [3] = ..._L1_V3 }` (attention : `BuildingModels` ne prend alors plus le modèle par niveau). Dans les deux cas, ajouter à `signs` : `{ part = "MET_Building_Rental_L1_Look1_Sign_BlockSand", text = "Location", facing = Vector3.new(0, 0, -1) }`. Size 17,34 × 13,22 × 13,49 : tient dans l'emprise 20 × 14.
4. **Téléski palier 1** (planche 66) : les gares sont faites (commit 49c9627, `TBarStationAssets`), mais la ligne reste en greybox avant la grande réparation. Dans `TrackModels.CreateLift`, branche `not useKit` (téléski) : si `MET_Assets.Lift.MET_Lift_Pylon_A_Look1` existe, `placeKit` au `stationCFrame(pylon, ground, 0)` à la place de `Pylon_n` et `Crossbar_n` (appui du câble inchangé : `ground + 12,3`, attribut `CableHeight`) ; si `MET_Lift_TBarHanger_A_Look1` existe, une copie par perche, pivot à `head − (0 ; 5,15 ; 0)`, orientée comme `stationCFrame` (barre en travers de la ligne), à la place de `Hanger` et `Bar`. Attention : `MET_Lift_Pylon_A` (sans suffixe) est le pylône du téléski **restauré** (`HeritageLiftRules.Assets.Pylon`), ce n'est pas la version 3 de ce pylône.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.School`) :
   - `FinishImport { name = "MET_School_Carpet_A_Look1", folder = "School", x = 11, y = 14, z = 134, parts = 11 }`
   - `FinishImport { name = "MET_Equip_SnowCannon_A_Look1", folder = "Equipment", x = 5.6, y = 9.51, z = 7.47, parts = 12 }`
   - `FinishImport { name = "MET_Building_Rental_L1_Look1", folder = "Buildings", x = 17.34, y = 13.22, z = 13.49, parts = 13 }`
   - `FinishImport { name = "MET_School_Carpet_A_Look3", folder = "School", x = 11, y = 14, z = 134, parts = 14 }`
   - `FinishImport { name = "MET_Lift_Pylon_A_Look1", folder = "Lift", x = 6.6, y = 12.18, z = 2.8, parts = 7 }`
   - `FinishImport { name = "MET_Lift_TBarHanger_A_Look1", folder = "Lift", x = 1.8, y = 5.4, z = 0.6, parts = 4 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_palier1_bois_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `BlockDark`, `BlockLight`, `BlockTimber`, `BlockStone`, `BlockIron`, `Pane`, `BlockSand`, `Primary`, `Secondary`, `Accent` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé : statut **généré, exporté, FBX relu**. Captures Studio en qualité haute et basse (éclairage Realistic) à faire à l'import, sur la butte `MET_School_Ground_A`, avec un Play pour voir les élèves monter sous le tunnel.
- Les clés `Block*`, `BlockIron`, `Pane`, `Primary`, `Secondary` et la valeur brune d'`Accent` ne sont pas dans la copie Studio d'ApplyPalette : la finition les pose (table `EXTRA`) ; un avertissement « clé inconnue » est sans conséquence.
- Les SurfaceAppearance ne sont pas utilisées au palier 1 (blocs lisses, DEC-077).

## Résultat de l'import (Studio Director, 2026-12-10 soir, accord permanent d'import du créateur)

Statut : **importé dans Studio** (MET_Sandbox, version du place 509). Pas encore branché par le code (Lead en cours), donc pas vérifié en jeu.

| Modèle | Asset ID | Modération | Taille après FinishImport | MeshParts | Dossier |
|---|---|---|---|---|---|
| `MET_School_Carpet_A_Look1` | 135265903067582 | Approved | 11,00 × 14,00 × 134,00 | 11 / 11 | School |
| `MET_Equip_SnowCannon_A_Look1` | 105710760205788 | Approved | 5,60 × 9,51 × 7,47 | 12 / 12 | Equipment |
| `MET_Building_Rental_L1_Look1` | 123412979633668 | Approved | 17,33 × 13,22 × 13,49 | 13 / 13 | Buildings |
| `MET_School_Carpet_A_Look3` | 117553591348538 | Approved | 11,00 × 14,00 × 134,00 | 14 / 14 | School |
| `MET_Lift_Pylon_A_Look1` | 110362731740821 | Approved | 6,60 × 12,18 × 2,80 | 7 / 7 | Lift |
| `MET_Lift_TBarHanger_A_Look1` | 135088733988948 | Approved | 1,80 × 5,40 × 0,60 | 4 / 4 | Lift |

- Finition : tapis L1 15 collisions, 13 repères ; canon 2 / 4 ; location 2 / 5 ; tapis L3 4 SurfaceAppearance, 15 / 15 ; pylône 2 / 2 ; perche 0 / 2. Aucune pièce restée en gris par défaut.
- Capture de contrôle (copies sur un sol temporaire, supprimées) : `import-palier1-bois-studio-2026-12-10.jpg` : façades vers −Z, porte de la location à droite, rien à l'envers. `MET_ImportStaging` vide.
