# Import — Gare du village, étapes 2 et 3 (`MET_Village_Station_2`, `_3`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Station_2` bâtiment voyageurs 5 500 triangles, `MET_Village_Station_3` horloge et verrière 3 000 triangles, emprise 64 × 28 commune) et §3.1 plaques 8 (« Le bâtiment descend en place, salle éclairée ») et 14 (« L'horloge sonne, la verrière se pose, le train passe à 3 voitures » : la 3e voiture est le modèle `MET_Village_Train_Car` du lot 1, ajoutée par le code). Inspiration : planche 48 ; aucun texte.

Les deux étapes partagent la boîte `_Anchor` de l'étape 1 (64 × 32 × 28 studs) : même `FinishImport`, même pivot, elles s'ajoutent sans rien remplacer. La planche montre les 3 états sous le même angle (étape 1 relue depuis son FBX), puis le quai.

## Fichiers

- Script : `tools/blender/model_village_station23.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_station23.py -- . [--no-render]`
- Source : `assets/blender/village/station_2_3.blend`
- Export : `assets/models/village/station_2.fbx` (131 Ko) → `MET_Village_Station_2`
- Export : `assets/models/village/station_3.fbx` (87 Ko) → `MET_Village_Station_3`
- Image de contrôle : `assets/models/village/station_23_sheet.png`
- Finition Studio : `tools/blender/finish_village_station_2_3_studio.luau` (généré, non exécuté)

## `MET_Village_Station_2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **3084** (budget 5500) |
| MeshParts | 13 |
| Size dans Studio (X × Y × Z) | **64,00 × 32,00 × 28,00 studs** (17,92 × 8,96 × 7,84 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Station_2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Station_2_Concrete` | 436 | Concrete | #9A9A96 | — |
| `MET_Village_Station_2_Glass` | 216 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Station_2_Iron` | 300 | Metal | #2A2D33 | — |
| `MET_Village_Station_2_Light` | 24 | Neon | #FFB65C | — |
| `MET_Village_Station_2_Roof` | 188 | Slate | #3B3F46 | — |
| `MET_Village_Station_2_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Village_Station_2_Snow` | 600 | Snow | #F4F7FB | — |
| `MET_Village_Station_2_SnowShade` | 280 | Snow | #C9D6EA | — |
| `MET_Village_Station_2_Stone` | 60 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Station_2_Timber` | 252 | Wood | #4A3020 | — |
| `MET_Village_Station_2_WoodDark` | 136 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Station_2_WoodLight` | 540 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Bâtiment voyageurs posé derrière le quai de l'étape 1 (même pivot) : plancher au niveau du quai (2 studs), perron de 4 marches côté rue, porte du quai et guichet côté voie.
- `MET_Village_Station_2_Sign_WoodLight` : panneau vierge 6,8 × 1 studs sur l'avant-corps, face vers −Z (enseigne « Gare » posée par le jeu ; celle de l'abri de l'étape 1 peut alors être retirée ou gardée).
- Vitres `_Glass` allumées (salle éclairée, §3.1 plaque 8).
- `Ticket` : point devant le guichet côté quai ; `Door_Platform`, `Door_Street` : sorties des voyageurs ; `Lights_1`, `Lights_2` lanternes du perron, `Lights_3` sous la verrière à venir ; `Smoke_1` cheminée.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (0,00 ; 11,35 ; -11,86) | LookVector (0 ; 0 ; -1) |
| `Lights_1` | (-3,10 ; 5,40 ; -12,05) | — |
| `Lights_2` | (3,10 ; 5,40 ; -12,05) | — |
| `Lights_3` | (3,50 ; 8,00 ; 3,20) | — |
| `Ticket` | (3,50 ; 2,00 ; 3,60) | LookVector (0 ; 0 ; -1) |
| `Door_Platform` | (-4,00 ; 2,00 ; 3,80) | LookVector (0 ; 0 ; 1) |
| `Smoke_1` | (-6,50 ; 25,80 ; -1,00) | — |
| `Door_Street` | (0,00 ; 0,00 ; -13,60) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 6 Parts invisibles (Step_1, Step_2, Step_3, Step_4, Body, Bay) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 2.

## `MET_Village_Station_3`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1414** (budget 3000) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **64,00 × 32,00 × 28,00 studs** (17,92 × 8,96 × 7,84 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Station_3_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Station_3_GlassDark` | 12 | Glass | #2B3A4F | — |
| `MET_Village_Station_3_HourHand_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_Village_Station_3_Iron` | 778 | Metal | #2A2D33 | — |
| `MET_Village_Station_3_MinuteHand_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_Village_Station_3_Roof` | 12 | Slate | #3B3F46 | — |
| `MET_Village_Station_3_Snow` | 132 | Snow | #F4F7FB | — |
| `MET_Village_Station_3_SnowShade` | 96 | Snow | #C9D6EA | — |
| `MET_Village_Station_3_Timber` | 48 | Wood | #4A3020 | — |
| `MET_Village_Station_3_White` | 148 | SmoothPlastic | #F2F2EE | — |
| `MET_Village_Station_3_WoodLight` | 156 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Verrière au-dessus du quai : 4 colonnes de fonte (sur le quai, hors du chemin des 3 points `Alight_*` de l'étape 1), chevrons de fer, vitrage `_GlassDark` (Transparency 0,45 posée par la finition), lambrequin de bois découpé, neige sur le bas du vitrage, glaçons.
- Horloge du pignon (côté rue) : `MET_Village_Station_3_HourHand_Iron` et `_MinuteHand_Iron` sont des pièces à part ; le code les fait tourner autour de `ClockAxis` (LookVector = normale du cadran, vers −Z). Position de départ : 12 h 15. `Bell` : cloche au-dessus du pignon (« l'horloge sonne »).
- Horloge double suspendue sous la verrière (aiguilles fixes, décor).
- `Lights_1`, `Lights_2` : sous la verrière (PointLight chaudes).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `ClockAxis` | (0,00 ; 18,35 ; -12,20) | LookVector (0 ; 0 ; -1) |
| `Bell` | (0,00 ; 22,08 ; -11,40) | — |
| `Lights_1` | (-6,00 ; 9,70 ; 7,50) | — |
| `Lights_2` | (6,00 ; 9,70 ; 7,50) | — |

Collisions : dossier `Colliders`, 5 Parts invisibles (Column_-11, Column_-4, Column_+4, Column_+11, Canopy) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 3.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_Station_2", folder = "Village", x = 64, y = 32, z = 28, parts = 13 }`
   - `FinishImport { name = "MET_Village_Station_3", folder = "Village", x = 64, y = 32, z = 28, parts = 11 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_station_2_3_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.
- Pas d'intérieur : la salle éclairée est rendue par les vitres chaudes (et les PointLight des repères).
- La verrière est un seul panneau vitré : à vérifier en qualité basse (la transparence peut disparaître ; dans ce cas passer `GlassDark` à Transparency 0,3 ou en SmoothPlastic).
