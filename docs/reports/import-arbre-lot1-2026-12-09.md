# Import — Arbre de compétences v2, lot 1 (objets visibles) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/ARBRE_COMPETENCES_XP.md` §7.1 « Art (lot 1) » et §2.3 bis (arbre v2, DEC-074, signatures validées DEC-080). Objets visibles du lot 1 (Accueil, Remontées, Services, Pistes). Le Lead pose chaque modèle sur son emplacement fixe (affiché si la compétence est acquise) ; le Studio Director fait le lien entre ces noms et les emplacements du Lead.

**Conventions communes à tous les modèles** :
- **Pivot = centre de la boîte englobante, au sol** (boîte forcée symétrique par 2 micro-tétraèdres `_Anchor` invisibles) : `FinishImport` donne exactement l'origine du script, donc les repères ci-dessous sont justes.
- **Façade / avant = −Z Roblox (LookVector du pivot)** = +Y Blender, convention de tout le kit (Art Bible §21). Pour qu'un objet « regarde » un point : `CFrame.lookAt(position, cible)`. Si un emplacement du Lead attend l'avant vers +Z, tourner le modèle de 180° autour de Y (`* CFrame.Angles(0, math.pi, 0)`).
- Une MeshPart par matière et par groupe (`<Modèle>_<Groupe>_<Clé>`), couleurs et matières posées par `tools/blender/apply_palette_studio.luau` puis la finition générée ; aucune MeshPart ne collisionne (Parts invisibles du dossier `Colliders`).
- Aucun texte, aucun chiffre, aucune marque modélisés (DEC-050) : enseignes, ardoise et plaques sont **vierges**.
- Véhicules : couleurs gardées (DEC-077 ne vise que les bâtiments de palier 1). Bois naturels partout ailleurs, une seule couleur vive par objet (§20).

Statut honnête : **généré + exporté + FBX relu dans Blender**. Rien n'est importé, rien n'est vérifié en jeu.

## Fichiers

- Script : `tools/blender/model_tree_lot1.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_tree_lot1.py -- . [--no-render]`
- Source : `assets/blender/tree/lot1.blend`
- Export : `assets/models/tree/emile_bus.fbx` (123 Ko) → `MET_Tree_EmileBus`
- Export : `assets/models/tree/coach.fbx` (93 Ko) → `MET_Tree_Coach`
- Export : `assets/models/tree/shuttle_bus.fbx` (83 Ko) → `MET_Tree_ShuttleBus`
- Export : `assets/models/tree/minibus.fbx` (88 Ko) → `MET_Tree_Minibus`
- Export : `assets/models/tree/rush_lever.fbx` (51 Ko) → `MET_Tree_RushLever`
- Export : `assets/models/tree/beacon.fbx` (26 Ko) → `MET_Tree_Beacon`
- Export : `assets/models/tree/piste_lamp.fbx` (41 Ko) → `MET_Tree_PisteLamp`
- Export : `assets/models/tree/counter_bell.fbx` (52 Ko) → `MET_Tree_CounterBell`
- Export : `assets/models/tree/tourist_kiosk.fbx` (87 Ko) → `MET_Tree_TouristKiosk`
- Export : `assets/models/tree/ticket_kiosks.fbx` (63 Ko) → `MET_Tree_TicketKiosks`
- Export : `assets/models/tree/dish_board.fbx` (56 Ko) → `MET_Tree_DishBoard`
- Export : `assets/models/tree/mulled_cauldron.fbx` (90 Ko) → `MET_Tree_MulledCauldron`
- Export : `assets/models/tree/snow_cannon.fbx` (88 Ko) → `MET_Tree_SnowCannon`
- Export : `assets/models/tree/view_table.fbx` (53 Ko) → `MET_Tree_ViewTable`
- Image de contrôle : `assets/models/tree/lot1_sheet.png`
- Finition Studio : `tools/blender/finish_tree_lot1_studio.luau` (généré, non exécuté)

## `MET_Tree_EmileBus`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2968** (budget 4500) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **9,42 × 12,75 × 32,00 studs** (2,64 × 3,57 × 8,96 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_EmileBus_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_EmileBus_Cream` | 156 | SmoothPlastic | #E6DCC3 | — |
| `MET_Tree_EmileBus_GlassDark` | 372 | Glass | #2B3A4F | — |
| `MET_Tree_EmileBus_Iron` | 740 | Metal | #2A2D33 | — |
| `MET_Tree_EmileBus_Leather` | 88 | Leather | #3B2A20 | — |
| `MET_Tree_EmileBus_Light` | 72 | Neon | #FFB65C | — |
| `MET_Tree_EmileBus_Red` | 592 | SmoothPlastic | #C8282E | — |
| `MET_Tree_EmileBus_Rubber` | 208 | Rubber | #1C1C1E | — |
| `MET_Tree_EmileBus_Steel` | 520 | Metal | #8E959C | — |
| `MET_Tree_EmileBus_Timber` | 44 | Wood | #4A3020 | — |
| `MET_Tree_EmileBus_WoodLight` | 168 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Demi-longueur hors pare-chocs : **16,00 studs** (attribut `HalfLength`) ; avant = LookVector (−Z Roblox).
- `Door_1` : point au sol à 1,5 stud de la porte des voyageurs (côté droit, +X), tourné vers l'extérieur : les skieurs descendent là (~10 visibles, DEC-073).
- `Lights_FL` / `Lights_FR` : phares (SpotLight ≤ 20 studs si le code les allume) ; `Exhaust` : fumée froide au démarrage.
- Collision : une seule Part `Hull` (boîte de la caisse) pour le véhicule garé ; le code peut la désactiver pendant le trajet (PivotTo côté client, comme le petit train). Roues fixes (non séparées).
- Signature de l'Accueil (ACC-SB, le car d'Émile) : rouge et crème des années 1960, capot avant, calandre et pare-chocs chromés (`_Steel`), lanterneaux de toit, galerie avec skis de bois (`_WoodLight`), valises et malle. Aucun logo, aucune plaque lisible.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Door_1` | (5,50 ; 0,00 ; -6,30) | LookVector (1 ; 0 ; 0) |
| `Lights_FL` | (-3,10 ; 4,70 ; -13,90) | LookVector (0 ; 0 ; -1) |
| `Lights_FR` | (3,10 ; 4,70 ; -13,90) | LookVector (0 ; 0 ; -1) |
| `Exhaust` | (-2,50 ; 1,57 ; 16,00) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Hull) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HalfLength` = 16.

## `MET_Tree_Coach`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2132** (budget 4000) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **10,22 × 13,70 × 40,00 studs** (2,86 × 3,84 × 11,20 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_Coach_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_Coach_CarBlue` | 276 | SmoothPlastic | #2C5AA0 | — |
| `MET_Tree_Coach_GlassDark` | 240 | Glass | #2B3A4F | — |
| `MET_Tree_Coach_Iron` | 876 | Metal | #2A2D33 | — |
| `MET_Tree_Coach_Light` | 88 | Neon | #FFB65C | — |
| `MET_Tree_Coach_Red` | 24 | SmoothPlastic | #C8282E | — |
| `MET_Tree_Coach_Rubber` | 312 | Rubber | #1C1C1E | — |
| `MET_Tree_Coach_Steel` | 216 | Metal | #8E959C | — |
| `MET_Tree_Coach_White` | 92 | SmoothPlastic | #F2F2EE | — |

Pièces nommées pour le code :
- Demi-longueur hors pare-chocs : **20,00 studs** (attribut `HalfLength`) ; avant = LookVector (−Z Roblox).
- `Door_1` : point au sol à 1,5 stud de la porte des voyageurs (côté droit, +X), tourné vers l'extérieur : les skieurs descendent là (~10 visibles, DEC-073).
- `Lights_FL` / `Lights_FR` : phares (SpotLight ≤ 20 studs si le code les allume) ; `Exhaust` : fumée froide au démarrage.
- Collision : une seule Part `Hull` (boîte de la caisse) pour le véhicule garé ; le code peut la désactiver pendant le trajet (PivotTo côté client, comme le petit train). Roues fixes (non séparées).
- Autocar à 3 essieux (essieu suiveur), soutes à bagages entre les essieux (joints `_Iron`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Door_1` | (5,90 ; 0,00 ; -17,95) | LookVector (1 ; 0 ; 0) |
| `Lights_FL` | (-3,40 ; 2,80 ; -19,80) | LookVector (0 ; 0 ; -1) |
| `Lights_FR` | (3,40 ; 2,80 ; -19,80) | LookVector (0 ; 0 ; -1) |
| `Exhaust` | (-3,00 ; 1,35 ; 20,05) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Hull) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HalfLength` = 20.

## `MET_Tree_ShuttleBus`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1688** (budget 3500) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **10,32 × 11,40 × 34,00 studs** (2,89 × 3,19 × 9,52 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_ShuttleBus_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_ShuttleBus_GlassDark` | 252 | Glass | #2B3A4F | — |
| `MET_Tree_ShuttleBus_Iron` | 624 | Metal | #2A2D33 | — |
| `MET_Tree_ShuttleBus_Light` | 88 | Neon | #FFB65C | — |
| `MET_Tree_ShuttleBus_Red` | 24 | SmoothPlastic | #C8282E | — |
| `MET_Tree_ShuttleBus_Rubber` | 208 | Rubber | #1C1C1E | — |
| `MET_Tree_ShuttleBus_Steel` | 144 | Metal | #8E959C | — |
| `MET_Tree_ShuttleBus_White` | 68 | SmoothPlastic | #F2F2EE | — |
| `MET_Tree_ShuttleBus_Yellow` | 272 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- Demi-longueur hors pare-chocs : **17,00 studs** (attribut `HalfLength`) ; avant = LookVector (−Z Roblox).
- `Door_1` : point au sol à 1,5 stud de la porte des voyageurs (côté droit, +X), tourné vers l'extérieur : les skieurs descendent là (~10 visibles, DEC-073).
- `Lights_FL` / `Lights_FR` : phares (SpotLight ≤ 20 studs si le code les allume) ; `Exhaust` : fumée froide au démarrage.
- Collision : une seule Part `Hull` (boîte de la caisse) pour le véhicule garé ; le code peut la désactiver pendant le trajet (PivotTo côté client, comme le petit train). Roues fixes (non séparées).
- `Door_2` : porte du milieu (même côté).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Door_1` | (5,80 ; 0,00 ; -14,55) | LookVector (1 ; 0 ; 0) |
| `Lights_FL` | (-3,30 ; 2,30 ; -16,80) | LookVector (0 ; 0 ; -1) |
| `Lights_FR` | (3,30 ; 2,30 ; -16,80) | LookVector (0 ; 0 ; -1) |
| `Exhaust` | (-3,00 ; 1,15 ; 17,05) | LookVector (0 ; 0 ; 1) |
| `Door_2` | (5,80 ; 0,00 ; 0,00) | LookVector (1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Hull) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HalfLength` = 17.

## `MET_Tree_Minibus`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1820** (budget 2800) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **8,62 × 10,00 × 19,04 studs** (2,41 × 2,80 × 5,33 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_Minibus_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_Minibus_GlassDark` | 144 | Glass | #2B3A4F | — |
| `MET_Tree_Minibus_Iron` | 764 | Metal | #2A2D33 | — |
| `MET_Tree_Minibus_Light` | 88 | Neon | #FFB65C | — |
| `MET_Tree_Minibus_PisteGreen` | 24 | SmoothPlastic | #2FA84F | — |
| `MET_Tree_Minibus_Red` | 24 | SmoothPlastic | #C8282E | — |
| `MET_Tree_Minibus_Rubber` | 208 | Rubber | #1C1C1E | — |
| `MET_Tree_Minibus_Steel` | 168 | Metal | #8E959C | — |
| `MET_Tree_Minibus_White` | 392 | SmoothPlastic | #F2F2EE | — |

Pièces nommées pour le code :
- Demi-longueur hors pare-chocs : **9,50 studs** (attribut `HalfLength`) ; avant = LookVector (−Z Roblox).
- `Door_1` : point au sol à 1,5 stud de la porte des voyageurs (côté droit, +X), tourné vers l'extérieur : les skieurs descendent là (~10 visibles, DEC-073).
- `Lights_FL` / `Lights_FR` : phares (SpotLight ≤ 20 studs si le code les allume) ; `Exhaust` : fumée froide au démarrage.
- Collision : une seule Part `Hull` (boîte de la caisse) pour le véhicule garé ; le code peut la désactiver pendant le trajet (PivotTo côté client, comme le petit train). Roues fixes (non séparées).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Door_1` | (5,10 ; 0,00 ; -2,40) | LookVector (1 ; 0 ; 0) |
| `Lights_FL` | (-2,00 ; 3,80 ; -9,30) | LookVector (0 ; 0 ; -1) |
| `Lights_FR` | (2,00 ; 3,80 ; -9,30) | LookVector (0 ; 0 ; -1) |
| `Exhaust` | (-2,20 ; 1,25 ; 9,55) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Hull) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HalfLength` = 9.5.

## `MET_Tree_RushLever`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **470** (budget 800) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **1,78 × 7,23 × 2,95 studs** (0,50 × 2,02 × 0,83 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_RushLever_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_RushLever_Beacon_Orange` | 66 | SmoothPlastic | #E8772E | — |
| `MET_Tree_RushLever_Concrete` | 44 | Concrete | #9A9A96 | — |
| `MET_Tree_RushLever_Iron` | 92 | Metal | #2A2D33 | — |
| `MET_Tree_RushLever_Lever_Red` | 76 | SmoothPlastic | #C8282E | — |
| `MET_Tree_RushLever_Lever_Steel` | 40 | Metal | #8E959C | — |
| `MET_Tree_RushLever_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_Tree_RushLever_Steel` | 100 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Levier : groupe `Lever` (`_Lever_Steel`, `_Lever_Red`), position de repos **relevé** (incliné de 21° vers l'avant) ; le tirer = rotation autour de l'axe X du repère `LeverPivot` (LookVector = axe de rotation), environ −110° pour l'abaisser.
- Gyrophare : groupe `Beacon` (`_Beacon_Orange`) ; pendant l'Heure de pointe, le code passe la pièce en Neon et fait tourner une SpotLight orange posée sur `Beacon_1`.
- `Prompt` : point au sol devant le levier pour l'invite « Tirer le levier » (Carré).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `LeverPivot` | (0,00 ; 3,95 ; -0,72) | LookVector (1 ; 0 ; 0) |
| `LeverTip` | (0,00 ; 5,40 ; -1,27) | — |
| `Beacon_1` | (0,55 ; 6,80 ; 0,20) | — |
| `Prompt` | (0,00 ; 0,00 ; -2,30) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Post) ; aucune MeshPart ne collisionne.

## `MET_Tree_Beacon`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **182** (budget 300) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **1,00 × 1,74 × 1,00 studs** (0,28 × 0,49 × 0,28 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_Beacon_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_Beacon_Beacon_Orange` | 66 | SmoothPlastic | #E8772E | — |
| `MET_Tree_Beacon_Iron` | 108 | Metal | #2A2D33 | — |

Pièces nommées pour le code :
- À poser sur le toit ou l'auvent de chaque gare (socle de 1 × 1 stud, au sol du modèle). Groupe `Beacon` et repère `Beacon_1` comme sur le levier. Aucune collision.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Beacon_1` | (0,00 ; 1,25 ; 0,00) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Tree_PisteLamp`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **312** (budget 500) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **1,90 × 17,00 × 6,24 studs** (0,53 × 4,76 × 1,75 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_PisteLamp_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_PisteLamp_Concrete` | 28 | Concrete | #9A9A96 | — |
| `MET_Tree_PisteLamp_Iron` | 104 | Metal | #2A2D33 | — |
| `MET_Tree_PisteLamp_Lamp_Light` | 12 | Neon | #FFB65C | — |
| `MET_Tree_PisteLamp_Snow` | 116 | Snow | #F4F7FB | — |
| `MET_Tree_PisteLamp_Timber` | 44 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Mât de bois de 17 studs, projecteur tourné vers +Y Blender (−Z Roblox) : poser le lampadaire au bord de la piste, LookVector vers la piste. `_Lamp_Light` : verre du projecteur, éteint le jour par le code (Material SmoothPlastic gris) et allumé à la nocturne (Neon) avec une SpotLight sur `Light_1` (dirigée vers le bas et la piste, Range ≈ 40 studs, Angle ≈ 100°). Prévu pour de nombreuses copies.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Light_1` | (0,00 ; 15,50 ; -2,55) | LookVector (0 ; -1 ; -0) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Mast) ; aucune MeshPart ne collisionne.

## `MET_Tree_CounterBell`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **432** (budget 900) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **1,40 × 8,25 × 5,62 studs** (0,39 × 2,31 × 1,57 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_CounterBell_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_CounterBell_Bell_Brass` | 208 | Metal | #B08D57 | — |
| `MET_Tree_CounterBell_Bell_Iron` | 56 | Metal | #2A2D33 | — |
| `MET_Tree_CounterBell_Bell_Rope` | 32 | Fabric | #9C8560 | — |
| `MET_Tree_CounterBell_Snow` | 8 | Snow | #F4F7FB | — |
| `MET_Tree_CounterBell_Stone` | 44 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Tree_CounterBell_Timber` | 68 | Wood | #4A3020 | — |
| `MET_Tree_CounterBell_WoodDark` | 8 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Cloche : groupe `Bell` (`_Bell_Brass`, `_Bell_Iron`, `_Bell_Rope`) à balancer autour de l'axe X du repère `BellPivot` (± 25°) quand on sonne ; `Ring_1` pour le son ; `Prompt` : point au sol devant la corde pour l'invite « Sonner » (Carré). À poser à côté du guichet, potence vers la file.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `BellPivot` | (0,00 ; 7,05 ; -1,80) | LookVector (1 ; 0 ; 0) |
| `Ring_1` | (0,00 ; 6,45 ; -1,80) | — |
| `Prompt` | (0,00 ; 0,00 ; -3,20) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Post) ; aucune MeshPart ne collisionne.

## `MET_Tree_TouristKiosk`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **918** (budget 2000) |
| MeshParts | 15 |
| Size dans Studio (X × Y × Z) | **9,90 × 18,60 × 9,10 studs** (2,77 × 5,21 × 2,55 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_TouristKiosk_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_TouristKiosk_Brass` | 20 | Metal | #B08D57 | — |
| `MET_Tree_TouristKiosk_Flag_Fabric` | 12 | Fabric | #C8282E | — |
| `MET_Tree_TouristKiosk_Flag_White` | 16 | SmoothPlastic | #F2F2EE | — |
| `MET_Tree_TouristKiosk_Iron` | 162 | Metal | #2A2D33 | — |
| `MET_Tree_TouristKiosk_Light` | 12 | Neon | #FFB65C | — |
| `MET_Tree_TouristKiosk_Paper` | 168 | SmoothPlastic | #EDE3CF | — |
| `MET_Tree_TouristKiosk_Roof` | 6 | Slate | #3B3F46 | — |
| `MET_Tree_TouristKiosk_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Tree_TouristKiosk_Snow` | 6 | Snow | #F4F7FB | — |
| `MET_Tree_TouristKiosk_SnowShade` | 128 | Snow | #C9D6EA | — |
| `MET_Tree_TouristKiosk_Stone` | 88 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Tree_TouristKiosk_Timber` | 108 | Wood | #4A3020 | — |
| `MET_Tree_TouristKiosk_WoodDark` | 60 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Tree_TouristKiosk_WoodLight` | 80 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- `_Sign_WoodLight` : enseigne vierge (« Office du tourisme » posé par le jeu en SurfaceGui, face avant).
- `_Flag_Fabric` / `_Flag_White` : drapeau de la station (toile rouge, montagne blanche, sans texte), groupe séparé si le code veut l'animer.
- `Visitor` : point au sol devant le comptoir, tourné vers le kiosque ; `Light_1` : ampoule de la lanterne.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Light_1` | (2,85 ; 4,65 ; -3,95) | — |
| `Visitor` | (0,00 ; 0,00 ; -4,60) | LookVector (0 ; 0 ; 1) |
| `Flag_1` | (-4,30 ; 18,20 ; 2,30) | — |

Collisions : dossier `Colliders`, 3 Parts invisibles (Body, Counter, Pole) ; aucune MeshPart ne collisionne.

## `MET_Tree_TicketKiosks`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **568** (budget 800) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **5,50 × 5,42 × 1,74 studs** (1,54 × 1,52 × 0,49 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_TicketKiosks_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_TicketKiosks_Concrete` | 88 | Concrete | #9A9A96 | — |
| `MET_Tree_TicketKiosks_Iron` | 136 | Metal | #2A2D33 | — |
| `MET_Tree_TicketKiosks_Light` | 24 | Neon | #FFB65C | — |
| `MET_Tree_TicketKiosks_Screen1_Screen` | 12 | Neon | #8FD3F5 | — |
| `MET_Tree_TicketKiosks_Screen2_Screen` | 12 | Neon | #8FD3F5 | — |
| `MET_Tree_TicketKiosks_Snow` | 88 | Snow | #F4F7FB | — |
| `MET_Tree_TicketKiosks_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Tree_TicketKiosks_Steel` | 24 | Metal | #8E959C | — |
| `MET_Tree_TicketKiosks_Timber` | 48 | Wood | #4A3020 | — |
| `MET_Tree_TicketKiosks_WoodDark` | 88 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- `_Screen1_Screen` / `_Screen2_Screen` : écrans (Neon bleu clair) ; `_Light` : bandeau chaud sous le chapeau. `Screen_1`, `Screen_2` : centre des écrans (inclinés de 15°) ; `Visitor_1`, `Visitor_2` : point au sol devant chaque borne.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Screen_1` | (-1,80 ; 3,86 ; -0,76) | LookVector (0 ; 0 ; -1) |
| `Visitor_1` | (-1,80 ; 0,00 ; -2,20) | LookVector (0 ; 0 ; 1) |
| `Screen_2` | (1,80 ; 3,86 ; -0,76) | LookVector (0 ; 0 ; -1) |
| `Visitor_2` | (1,80 ; 0,00 ; -2,20) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Kiosk1, Kiosk2) ; aucune MeshPart ne collisionne.

## `MET_Tree_DishBoard`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **530** (budget 600) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **4,70 × 7,85 × 1,80 studs** (1,32 × 2,20 × 0,50 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_DishBoard_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_DishBoard_Board_Chalk` | 12 | SmoothPlastic | #2E3833 | — |
| `MET_Tree_DishBoard_Iron` | 78 | Metal | #2A2D33 | — |
| `MET_Tree_DishBoard_Light` | 12 | Neon | #FFB65C | — |
| `MET_Tree_DishBoard_Snow` | 8 | Snow | #F4F7FB | — |
| `MET_Tree_DishBoard_Timber` | 136 | Wood | #4A3020 | — |
| `MET_Tree_DishBoard_White` | 36 | SmoothPlastic | #F2F2EE | — |
| `MET_Tree_DishBoard_WoodDark` | 8 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Tree_DishBoard_WoodLight` | 232 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- `_Board_Chalk` : ardoise vierge, face avant = face **Front** de la MeshPart (−Z Roblox) : le jeu y pose le plat du jour en SurfaceGui (texte crème façon craie). Repère `Board` au centre de la face.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Board` | (0,00 ; 3,35 ; -0,20) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Board) ; aucune MeshPart ne collisionne.

## `MET_Tree_MulledCauldron`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1101** (budget 1600) |
| MeshParts | 13 |
| Size dans Studio (X × Y × Z) | **8,40 × 7,70 × 5,20 studs** (2,35 × 2,16 × 1,46 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_MulledCauldron_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_MulledCauldron_Bark` | 60 | Wood | #4A3222 | — |
| `MET_Tree_MulledCauldron_Fire_Fire` | 20 | Neon | #FF8A3A | — |
| `MET_Tree_MulledCauldron_Garland_Light` | 108 | Neon | #FFB65C | — |
| `MET_Tree_MulledCauldron_Iron` | 386 | Metal | #2A2D33 | — |
| `MET_Tree_MulledCauldron_Red` | 56 | SmoothPlastic | #C8282E | — |
| `MET_Tree_MulledCauldron_Snow` | 20 | Snow | #F4F7FB | — |
| `MET_Tree_MulledCauldron_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Tree_MulledCauldron_Stone` | 175 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Tree_MulledCauldron_Timber` | 84 | Wood | #4A3020 | — |
| `MET_Tree_MulledCauldron_White` | 56 | SmoothPlastic | #F2F2EE | — |
| `MET_Tree_MulledCauldron_Wine` | 44 | SmoothPlastic | #5A1A26 | — |
| `MET_Tree_MulledCauldron_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- `_Fire_Fire` : braises (Neon orange) ; `Fire_1` pour une PointLight et des étincelles, `Smoke_1` pour la vapeur au-dessus du vin (`_Wine`).
- `_Garland_Light` : 9 ampoules, allumées le soir par le code (comme les autres guirlandes) ; `Garland_1` = ampoule du milieu.
- `Server` : place du serveur, derrière le chaudron, tourné vers l'avant.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (0,00 ; 3,30 ; 0,00) | LookVector (0 ; 1 ; 0) |
| `Fire_1` | (0,00 ; 0,40 ; 0,00) | — |
| `Garland_1` | (0,00 ; 5,79 ; -1,60) | — |
| `Server` | (0,00 ; 0,00 ; 2,60) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 4 Parts invisibles (Pot, Table, Post1, Post2) ; aucune MeshPart ne collisionne.

## `MET_Tree_SnowCannon`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1197** (budget 2000) |
| MeshParts | 13 |
| Size dans Studio (X × Y × Z) | **7,26 × 9,41 × 7,49 studs** (2,03 × 2,63 × 2,10 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_SnowCannon_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_SnowCannon_Fan_Steel` | 108 | Metal | #8E959C | — |
| `MET_Tree_SnowCannon_Head_Iron` | 284 | Metal | #2A2D33 | — |
| `MET_Tree_SnowCannon_Head_Timber` | 48 | Wood | #4A3020 | — |
| `MET_Tree_SnowCannon_Head_WoodDark` | 44 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Tree_SnowCannon_Iron` | 48 | Metal | #2A2D33 | — |
| `MET_Tree_SnowCannon_Red` | 12 | SmoothPlastic | #C8282E | — |
| `MET_Tree_SnowCannon_Rubber` | 72 | Rubber | #1C1C1E | — |
| `MET_Tree_SnowCannon_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Tree_SnowCannon_Snow` | 72 | Snow | #F4F7FB | — |
| `MET_Tree_SnowCannon_Steel` | 44 | Metal | #8E959C | — |
| `MET_Tree_SnowCannon_Timber` | 233 | Wood | #4A3020 | — |
| `MET_Tree_SnowCannon_WoodLight` | 180 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Tête orientable : groupe `Head` (`_Head_WoodDark`, `_Head_Iron`, `_Head_Timber`) à tourner autour de l'axe vertical du repère `HeadPivot` (centre du plateau tournant) ; hélice : groupe `Fan` (`_Fan_Steel`) à faire tourner autour de l'axe de `FanAxis` (LookVector), et à tourner aussi avec la tête.
- `Nozzle` : sortie du nuage de neige (ParticleEmitter orienté selon son LookVector : vers l'avant, 15° vers le haut).
- `_Sign_WoodLight` : petit panneau vierge sur l'entretoise avant (texte éventuel en SurfaceGui).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `HeadPivot` | (0,00 ; 4,80 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Nozzle` | (0,00 ; 8,08 ; -3,09) | LookVector (0 ; 0 ; -1) |
| `FanAxis` | (0,00 ; 7,92 ; -2,49) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Tower, Head) ; aucune MeshPart ne collisionne.

## `MET_Tree_ViewTable`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **496** (budget 900) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **4,27 × 4,46 × 3,87 studs** (1,20 × 1,25 × 1,08 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_ViewTable_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_ViewTable_Brass` | 122 | Metal | #B08D57 | — |
| `MET_Tree_ViewTable_Concrete` | 60 | Concrete | #9A9A96 | — |
| `MET_Tree_ViewTable_Iron` | 154 | Metal | #2A2D33 | — |
| `MET_Tree_ViewTable_Snow` | 16 | Snow | #F4F7FB | — |
| `MET_Tree_ViewTable_SnowShade` | 80 | Snow | #C9D6EA | — |
| `MET_Tree_ViewTable_Stone` | 56 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- Plateau de laiton (`_Brass`) incliné de 20° vers l'avant (+Y Blender = −Z Roblox) : à poser face à la vallée, le visiteur se tient au repère `Viewer`. Rayons gravés et reliefs de sommets, aucun nom (les noms éventuels viendront d'une SurfaceGui).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Viewer` | (0,00 ; 0,00 ; -3,00) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Table) ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Compétence | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |
|---|---|---|---|---|---|
| `MET_Tree_EmileBus` | ACC-SB ★ Le car d'Émile (signature, niv. 40) | 9,42 × 12,75 × 32,00 | 2968 / 4500 | 11 | `assets/models/tree/emile_bus.fbx` |
| `MET_Tree_Coach` | ACC-SA ★ Car du week-end (autocar bleu) | 10,22 × 13,70 × 40,00 | 2132 / 4000 | 9 | `assets/models/tree/coach.fbx` |
| `MET_Tree_ShuttleBus` | ACC-12 ◆ Navette de la gare (bus jaune) | 10,32 × 11,40 × 34,00 | 1688 / 3500 | 9 | `assets/models/tree/shuttle_bus.fbx` |
| `MET_Tree_Minibus` | ACC-03 ◆ Navette du ski-club (minibus) | 8,62 × 10,00 × 19,04 | 1820 / 2800 | 9 | `assets/models/tree/minibus.fbx` |
| `MET_Tree_RushLever` | REM-SB ★ Heure de pointe : levier rouge + gyrophare (1 par gare) | 1,78 × 7,23 × 2,95 | 470 / 800 | 8 | `assets/models/tree/rush_lever.fbx` |
| `MET_Tree_Beacon` | REM-SB ★ gyrophare seul, à poser sur les gares | 1,00 × 1,74 × 1,00 | 182 / 300 | 3 | `assets/models/tree/beacon.fbx` |
| `MET_Tree_PisteLamp` | PIS-SB ★ Ski de nuit : lampadaire de piste (nombreuses copies) | 1,90 × 17,00 × 6,24 | 312 / 500 | 6 | `assets/models/tree/piste_lamp.fbx` |
| `MET_Tree_CounterBell` | ACC-SB ★ la cloche du guichet (appelle le car d'Émile) | 1,40 × 8,25 × 5,62 | 432 / 900 | 8 | `assets/models/tree/counter_bell.fbx` |
| `MET_Tree_TouristKiosk` | ACC-09 ◆ Office du tourisme (kiosque et drapeau, au parking) | 9,90 × 18,60 × 9,10 | 918 / 2000 | 15 | `assets/models/tree/tourist_kiosk.fbx` |
| `MET_Tree_TicketKiosks` | ACC-10 Bornes de forfaits (2 bornes, à côté du guichet) | 5,50 × 5,42 × 1,74 | 568 / 800 | 11 | `assets/models/tree/ticket_kiosks.fbx` |
| `MET_Tree_DishBoard` | SER-SA ★ Plat du jour (ardoise devant la buvette) | 4,70 × 7,85 × 1,80 | 530 / 600 | 9 | `assets/models/tree/dish_board.fbx` |
| `MET_Tree_MulledCauldron` | SER-09 ◆ Vin chaud maison (chaudron et guirlande) | 8,40 × 7,70 × 5,20 | 1101 / 1600 | 13 | `assets/models/tree/mulled_cauldron.fbx` |
| `MET_Tree_SnowCannon` | PIS-06 ◆ / PIS-12 ◆ / PIS-SA ★ canons à neige (version bois, planche 111) | 7,26 × 9,41 × 7,49 | 1197 / 2000 | 13 | `assets/models/tree/snow_cannon.fbx` |
| `MET_Tree_ViewTable` | PIS-09 ◆ Panorama noté (table d'orientation au sommet) | 4,27 × 4,46 × 3,87 | 496 / 900 | 7 | `assets/models/tree/view_table.fbx` |

Total : **14814 triangles** pour 14 modèles. Y = hauteur ; Z = profondeur (avant vers −Z). Pivot de chacun : centre de la boîte, au sol (y = 0).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Tree`) :
   - `FinishImport { name = "MET_Tree_EmileBus", folder = "Tree", x = 9.42, y = 12.75, z = 32, parts = 11 }`
   - `FinishImport { name = "MET_Tree_Coach", folder = "Tree", x = 10.22, y = 13.7, z = 40, parts = 9 }`
   - `FinishImport { name = "MET_Tree_ShuttleBus", folder = "Tree", x = 10.32, y = 11.4, z = 34, parts = 9 }`
   - `FinishImport { name = "MET_Tree_Minibus", folder = "Tree", x = 8.62, y = 10, z = 19.04, parts = 9 }`
   - `FinishImport { name = "MET_Tree_RushLever", folder = "Tree", x = 1.78, y = 7.23, z = 2.95, parts = 8 }`
   - `FinishImport { name = "MET_Tree_Beacon", folder = "Tree", x = 1, y = 1.74, z = 1, parts = 3 }`
   - `FinishImport { name = "MET_Tree_PisteLamp", folder = "Tree", x = 1.9, y = 17, z = 6.24, parts = 6 }`
   - `FinishImport { name = "MET_Tree_CounterBell", folder = "Tree", x = 1.4, y = 8.25, z = 5.62, parts = 8 }`
   - `FinishImport { name = "MET_Tree_TouristKiosk", folder = "Tree", x = 9.9, y = 18.6, z = 9.1, parts = 15 }`
   - `FinishImport { name = "MET_Tree_TicketKiosks", folder = "Tree", x = 5.5, y = 5.42, z = 1.74, parts = 11 }`
   - `FinishImport { name = "MET_Tree_DishBoard", folder = "Tree", x = 4.7, y = 7.85, z = 1.8, parts = 9 }`
   - `FinishImport { name = "MET_Tree_MulledCauldron", folder = "Tree", x = 8.4, y = 7.7, z = 5.2, parts = 13 }`
   - `FinishImport { name = "MET_Tree_SnowCannon", folder = "Tree", x = 7.26, y = 9.41, z = 7.49, parts = 13 }`
   - `FinishImport { name = "MET_Tree_ViewTable", folder = "Tree", x = 4.27, y = 4.46, z = 3.87, parts = 7 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_tree_lot1_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `CarBlue`, `Screen`, `Chalk`, `Brass`, `Fire` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé dans Studio ; pas de capture en qualité haute et basse (à faire à l'import, DEC-025).
- Véhicules en peinture unie (pas de texture PBR, comme le petit train) ; roues non séparées (pas de rotation des roues) ; portes non animées (les skieurs apparaissent au repère `Door_1`).
- Le canon à neige suit la planche 111 palier 2 pour les formes (tour de bois, tonneau cerclé, hélice) ; le nuage de neige est un effet du jeu (ParticleEmitter sur `Nozzle`), pas un maillage.
- Textures PBR des pièces `_WoodDark`, `_WoodLight`, `_Stone` : images Poly Haven CC0 déjà envoyées (IDs de `rental_l1_v2_FICHE.md`), posées par la finition ; aucun nouvel envoi d'image.
- Personnages des compétences (saisonnier, pisteur, photographe, mécaniciens, serveur) : hors de ce lot (PNJ habillés en vêtements du catalogue, DEC-073), comme décidé pour le moniteur.

## Envoi Open Cloud (Studio Director, 2026-12-09, après accord du créateur)
Statut : **envoyés et approuvés par la modération** (Open Cloud `POST /assets/v1/assets`).

| Modèle | Asset ID |
|---|---|
| `MET_Tree_EmileBus` | 107036845330127 |
| `MET_Tree_Coach` | 71689208050801 |
| `MET_Tree_ShuttleBus` | 123468861326359 |
| `MET_Tree_Minibus` | 90122841854893 |
| `MET_Tree_RushLever` | 117227820399600 |
| `MET_Tree_Beacon` | 71392785481156 |
| `MET_Tree_PisteLamp` | 109774546458287 |
| `MET_Tree_CounterBell` | 89993645833496 |
| `MET_Tree_TouristKiosk` | 104452506556833 |
| `MET_Tree_TicketKiosks` | 78512146400630 |
| `MET_Tree_DishBoard` | 119031082434659 |
| `MET_Tree_MulledCauldron` | 138340350383301 |
| `MET_Tree_SnowCannon` | 100886193907339 |
| `MET_Tree_ViewTable` | 82447204121200 |
| Icône `MET_Icon_Banknote` (Image) | 108817597489004 |

## Dans Studio (Studio Director, 2026-12-09)
Statut : **importé dans Studio** (MET_Sandbox). Pas encore vérifié en jeu (les emplacements du Lead attendent ces modèles).
- `insert_asset` des 14 modèles dans `MET_ImportStaging`, puis `FinishImport` (dossier `MET_Assets.Tree` créé) : les 14 tailles mesurées sont exactement celles attendues, nombre de MeshParts conforme, aucune clé de palette inconnue, demi-tour de 180° retiré à l'import, liens de package coupés.
- Finition (contenu de `finish_tree_lot1_studio.luau`, collé avec la sélection posée sur les 14 modèles) : 16 SurfaceAppearance, 20 Parts de collision invisibles, 42 repères (Attachments sous `Markers`), attribut `HalfLength` sur les 4 véhicules.
- Contrôle visuel : `docs/reports/import-arbre-lot1-studio-2026-12-09.jpg` (les 14 modèles en ligne, avant tourné vers la caméra : la convention « avant = −Z » est confirmée). Aperçu supprimé après la capture.
- Icône `MET_Icon_Banknote` : image 108817597489004, à brancher par ui-ux sur la clé MoneyCoin d'`Icons.luau`.
