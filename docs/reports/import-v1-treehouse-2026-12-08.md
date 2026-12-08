# Import — Cabane dans les arbres (`MET_Treehouse_1`, `_2`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/CONTENU_V1.md` §3.4 (cabane dans les arbres, D9, 2 plaques : « Plateforme et échelle » : plateforme accrochée aux sapins, échelle de corde ; « Cabane, toit et lanterne » : cabane, toit enneigé, lanterne allumée) et §4 (lot V1-0). Avantages à repérer pour le code : point d'apparition « Cabane », coffre de rangement, chocolat d'Émile en entrant. Emplacements `Treehouse_A` (−182 ; 90) et `_B` (−182 ; 150) cran 18, `_C` (150 ; 120) cran 6, emprise **24 × 24 studs** (`Config/ValleyTemplate`). Références : planche 14b (usure, forme, échelle) avec la lumière chaude de la planche 14 (consigne du créateur). Aucun texte, aucune marque.

Les deux étapes partagent la boîte `_Anchor` (24 × 46 × 24 studs) : même `FinishImport`, même pivot ; la cabane de l'étape 2 se pose sur la plateforme de l'étape 1 (platelage à 11 studs). Les sapins porteurs font partie du modèle (étape 1) : l'emplacement n'a pas besoin d'arbres existants. Planche : étape 1, étape 2 sous le même angle, vue de la caméra de construction (55°), arrière, gros plan de la porte ouverte ; silhouettes rouges = avatar de 5 studs (au sol et sur la terrasse).

## Fichiers

- Script : `tools/blender/model_v1_treehouse.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_v1_treehouse.py -- . [--no-render]`
- Source : `assets/blender/v1/treehouse.blend`
- Export : `assets/models/v1/treehouse_1.fbx` (143 Ko) → `MET_Treehouse_1`
- Export : `assets/models/v1/treehouse_2.fbx` (128 Ko) → `MET_Treehouse_2`
- Image de contrôle : `assets/models/v1/treehouse_sheet.png`
- Finition Studio : `tools/blender/finish_v1_treehouse_studio.luau` (généré, non exécuté)

## `MET_Treehouse_1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2548** (budget 3500) |
| MeshParts | 17 |
| Size dans Studio (X × Y × Z) | **24,00 × 46,00 × 24,00 studs** (6,72 × 12,88 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Treehouse_1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Treehouse_1_Bark` | 192 | Wood | #4A3222 | — |
| `MET_Treehouse_1_Fir` | 330 | Grass | #1F3B2D | — |
| `MET_Treehouse_1_Iron` | 218 | Metal | #2A2D33 | — |
| `MET_Treehouse_1_Light` | 12 | Neon | #FFB65C | — |
| `MET_Treehouse_1_Rope` | 64 | Fabric | #9C8560 | — |
| `MET_Treehouse_1_Snow` | 420 | Snow | #F4F7FB | — |
| `MET_Treehouse_1_SnowShade` | 140 | Snow | #C9D6EA | — |
| `MET_Treehouse_1_Stone` | 44 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Treehouse_1_Timber` | 564 | Wood | #4A3020 | — |
| `MET_Treehouse_1_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Treehouse_1_WoodLight` | 228 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Treehouse_1_Worksite_Iron` | 68 | Metal | #2A2D33 | — |
| `MET_Treehouse_1_Worksite_Rope` | 24 | Fabric | #9C8560 | — |
| `MET_Treehouse_1_Worksite_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_Treehouse_1_Worksite_Timber` | 72 | Wood | #4A3020 | — |
| `MET_Treehouse_1_Worksite_WoodLight` | 108 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- **3 sapins porteurs** (troncs nus jusqu'à 25 studs, moignons de branches coupées, couronnes dentelées à 5 étages enneigés, sommets à 44, 42,5 et 41 studs) et un poteau d'angle avant droit sur socle de pierre ; la plateforme (20 × 14,6 studs, platelage à **11 studs**, 3,1 m) repose sur deux poutres maîtresses boulonnées aux troncs (plaques de fer) avec jambes de force.
- Garde-corps enneigé sur les 4 côtés, ouvert à l'avant droit (x de 5,2 à 8) pour l'**échelle de corde** (cordes `Rope`, barreaux de bois, piquet d'amarrage) ; collision `LadderTruss` = **TrussPart** invisible 2 × 12 × 2 (l'avatar grimpe) ; repères `LadderBottom`, `LadderTop`.
- Chantier : 4 poteaux d'angle de la cabane (repris dans les murs de l'étape 2) ; pièces `MET_Treehouse_1_Worksite_*` (pile de planches et chevalet sur la plateforme, palan et seau sur le sapin droit, planches au sol) : **le code les cache à l'étape 2** ; lanterne de chantier `Lights_1` pendue au sapin avant gauche.
- `Platform` : milieu de la terrasse avant (où le joueur arrive en haut de l'échelle).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_1` | (-6,80 ; 16,35 ; -3,40) | — |
| `LadderBottom` | (6,60 ; 0,00 ; -6,20) | LookVector (0 ; 0 ; 1) |
| `LadderTop` | (6,60 ; 11,00 ; -3,60) | LookVector (0 ; 0 ; -1) |
| `Platform` | (-1,00 ; 11,00 ; -2,40) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 11 Parts invisibles (Trunk_1, Trunk_2, Trunk_3, Stilt, Deck, Rail_B, Rail_L, Rail_R, Rail_F1, Rail_F2, LadderTruss) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 1.

## `MET_Treehouse_2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2220** (budget 3500) |
| MeshParts | 16 |
| Size dans Studio (X × Y × Z) | **24,00 × 46,00 × 24,00 studs** (6,72 × 12,88 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Treehouse_2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Treehouse_2_Bark` | 180 | Wood | #4A3222 | — |
| `MET_Treehouse_2_Fabric` | 12 | Fabric | #C8282E | — |
| `MET_Treehouse_2_Glass` | 24 | SmoothPlastic | #FFB65C | — |
| `MET_Treehouse_2_GlassDark` | 12 | Glass | #2B3A4F | — |
| `MET_Treehouse_2_Iron` | 450 | Metal | #2A2D33 | — |
| `MET_Treehouse_2_Leather` | 36 | Leather | #3B2A20 | — |
| `MET_Treehouse_2_Light` | 36 | Neon | #FFB65C | — |
| `MET_Treehouse_2_Roof` | 88 | Slate | #3B3F46 | — |
| `MET_Treehouse_2_Rust` | 36 | CorrodedMetal | #8B4A2B | — |
| `MET_Treehouse_2_Snow` | 298 | Snow | #F4F7FB | — |
| `MET_Treehouse_2_SnowShade` | 168 | Snow | #C9D6EA | — |
| `MET_Treehouse_2_Timber` | 492 | Wood | #4A3020 | — |
| `MET_Treehouse_2_White` | 56 | SmoothPlastic | #F2F2EE | — |
| `MET_Treehouse_2_WoodDark` | 152 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Treehouse_2_WoodLight` | 172 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Cabane de vieilles planches sombres 10 × 8 studs (2,8 × 2,2 m) sur la moitié arrière de la plateforme, **creuse et visitable** : porte ouverte de 3 × 6,9 studs (vantail rabattu dedans, pentures rouillées), plafond à 7,5 studs ; poteaux d'angle, lisses, planches de rapiéçage clouées en biais, une planche qui pend (usure de la planche 14b).
- Toit à 40° (pignon vers la terrasse, faîtage à ≈ 23,8 studs), neige épaisse, glaçons ; fenêtre chaude à croisillon à gauche de la porte et sur le côté droit (vue depuis l'échelle), fenêtre de grenier éteinte ; **lanterne allumée** à droite de la porte (`Lights_2`), lanterne pendue au plafond (`Lights_3`).
- Intérieur : poêle à braises chaudes et conduit à travers le versant gauche (`Smoke_1`) ; **coffre de rangement** cerclé de fer contre le mur du fond (repère `Chest`, face à la porte) ; table du **chocolat d'Émile** (casserole, 2 tasses, repère `Cocoa`), tabouret, tapis rouge.
- Terrasse : bûches contre le mur gauche, tonneau, congères. **`Spawn`** : point d'apparition « Cabane » sur la terrasse face à la porte (LookVector vers −Z, l'avatar regarde la vallée) ; `Door` ; **`InsideZone`** + attribut `InsideSize` (Vector3, studs) : boîte de détection « entrer dans la cabane » (boost du chocolat, une fois par jour, CONTENU_V1 §3.4).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_2` | (2,90 ; 15,73 ; -1,55) | — |
| `Lights_3` | (-1,80 ; 16,25 ; 4,10) | — |
| `Smoke_1` | (-4,70 ; 25,30 ; 6,20) | — |
| `Chest` | (1,40 ; 12,30 ; 5,05) | LookVector (0 ; 0 ; -1) |
| `Cocoa` | (-3,70 ; 14,20 ; 3,20) | LookVector (0 ; 0 ; -1) |
| `Spawn` | (0,40 ; 11,00 ; -2,60) | LookVector (0 ; 0 ; -1) |
| `Door` | (0,40 ; 11,00 ; -1,10) | LookVector (0 ; 0 ; -1) |
| `InsideZone` | (-1,00 ; 14,75 ; 3,70) | — |

Collisions : dossier `Colliders`, 18 Parts invisibles (WallF_1, WallF_2, WallF_3, WallF_4, WallF_5, WallF_6, WallB_1, WallL_7, WallR_8, WallR_9, WallR_10, WallR_11, Stove, Chest, Table, Firewood, Barrel, Roof) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 2, `InsideSize` = Vector3.new(8.90, 7.30, 6.90).

## Pour le code (Lead) : grimper, apparaître, ranger

- **Échelle** : la collision `LadderTruss` est une **TrussPart** invisible (2 × 12 × 2 studs, posée par le script de finition) : l'avatar grimpe sans script. Les cordes et barreaux ne collisionnent pas.
- **Apparition « Cabane »** : repère `Spawn` de `MET_Treehouse_2` (sur la terrasse, 2 studs devant la porte, regard vers la vallée).
- **Coffre** : repère `Chest` (devant le coffre, à hauteur de main) pour le ProximityPrompt « Ranger / Reposer ».
- **Chocolat d'Émile** : boîte `InsideZone` (centre) × attribut `InsideSize` du Model ; repère `Cocoa` sur la casserole (vapeur posée par le code si voulu).
- Étape 2 : cacher les pièces `MET_Treehouse_1_Worksite_*` (planches, chevalet, palan, seau).

## Sol en pente

- Les emplacements de crête sont **provisoires** (terrasses à modeler, `Config/ValleyTemplate`). Le modèle suppose un sol plat sous l'emprise : troncs, poteau et échelle partent de 0. Sur une pente, enfoncer le modèle d'au plus 1 stud ou modeler une petite terrasse (les troncs ne descendent pas sous 0).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Treehouse`) :
   - `FinishImport { name = "MET_Treehouse_1", folder = "Treehouse", x = 24, y = 46, z = 24, parts = 17 }`
   - `FinishImport { name = "MET_Treehouse_2", folder = "Treehouse", x = 24, y = 46, z = 24, parts = 16 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_v1_treehouse_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite ; pas de mousse (la planche 14b en montre : à faire en texture si le créateur la veut).
- Fumée du poêle et vapeur du chocolat : repères seulement (`Smoke_1`, `Cocoa`).
- Décoration de l'intérieur (30 objets) : après la V1 (CONTENU_V1 §3.4) ; la cabane reste sobre.
