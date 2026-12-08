# Import — Maison endormie du village (`MET_Village_HouseSleeping`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_HouseSleeping`, maison endormie, volets fermés **et** ouverts, cheminée, 24 × 24 studs, 2 000 triangles, 12 exemplaires) et §2.3 (`V_House_1` à `V_House_12`, décor fixe tourné vers la rue).

Contenu : rez en pierre, étage en madriers, toit à 38° chargé de neige (faîtage parallèle à la rue : silhouette différente des boutiques et des chalets d'hôtes), glaçons, porte en planches, 3 fenêtres de façade à volets en deux états, petites fenêtres de pignon, fenêtre arrière close, cheminée, lanterne, congère devant la porte, bois sous la neige. La planche montre les deux états (endormie / réveillée).

## Fichiers

- Script : `tools/blender/model_village_house_sleeping.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_house_sleeping.py -- . [--no-render]`
- Source : `assets/blender/village/house_sleeping.blend`
- Export : `assets/models/village/house_sleeping.fbx` (117 Ko) → `MET_Village_HouseSleeping`
- Image de contrôle : `assets/models/village/house_sleeping_sheet.png`
- Finition Studio : `tools/blender/finish_village_house_sleeping_studio.luau` (généré, non exécuté)

## `MET_Village_HouseSleeping`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1934** (budget 2000) |
| MeshParts | 17 |
| Size dans Studio (X × Y × Z) | **24,00 × 21,00 × 24,00 studs** (6,72 × 5,88 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_HouseSleeping_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_HouseSleeping_Back_WoodDark` | 24 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_HouseSleeping_Bark` | 140 | Wood | #4A3222 | — |
| `MET_Village_HouseSleeping_Concrete` | 196 | Concrete | #9A9A96 | — |
| `MET_Village_HouseSleeping_Drift_Snow` | 40 | Snow | #F4F7FB | — |
| `MET_Village_HouseSleeping_Drift_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Village_HouseSleeping_Glass` | 96 | SmoothPlastic | #FFB65C | — |
| `MET_Village_HouseSleeping_Iron` | 138 | Metal | #2A2D33 | — |
| `MET_Village_HouseSleeping_Roof` | 88 | Slate | #3B3F46 | — |
| `MET_Village_HouseSleeping_ShuttersClosed_WoodDark` | 72 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_HouseSleeping_ShuttersOpen_WoodDark` | 72 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_HouseSleeping_Snow` | 320 | Snow | #F4F7FB | — |
| `MET_Village_HouseSleeping_SnowShade` | 296 | Snow | #C9D6EA | — |
| `MET_Village_HouseSleeping_Stone` | 24 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_HouseSleeping_Timber` | 204 | Wood | #4A3020 | — |
| `MET_Village_HouseSleeping_WoodDark` | 20 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_HouseSleeping_WoodLight` | 156 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Volets : `MET_Village_HouseSleeping_ShuttersClosed_WoodDark` (3 fenêtres de façade, fermés) et `..._ShuttersOpen_WoodDark` (rabattus). La finition cache `ShuttersOpen`. Réveil : cacher `ShuttersClosed`, montrer `ShuttersOpen`, cacher `MET_Village_HouseSleeping_Drift_*` (congère devant la porte), allumer les vitres, démarrer la fumée.
- `_Back_WoodDark` : volets toujours fermés de la fenêtre arrière (non pilotés).
- `_Glass` (fenêtres, imposte, lanterne) : éteintes par la finition ; attribut `GlowColor` = #FFB65C (allumer : `Color = GlowColor`, `Material = Neon`). Attribut du Model `State` = "Sleeping".
- `Smoke_1` sortie de la cheminée ; `Lights_1` lanterne, `Lights_2` devant la fenêtre du rez (PointLight au réveil seulement, budget de 24 lumières par village : pas une par maison endormie).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (4,50 ; 20,20 ; -1,20) | — |
| `Lights_1` | (-2,85 ; 4,40 ; -7,55) | — |
| `Lights_2` | (2,60 ; 4,00 ; -7,10) | — |
| `Door` | (-5,00 ; 0,00 ; -8,70) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body, Firewood) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `State` = "Sleeping".

## Performance (12 exemplaires)

- 12 maisons = 12 × le nombre de triangles ci-dessus, mais un seul maillage par MeshPart (mémoire partagée).
- Pas de PointLight sur les maisons endormies ; au réveil, 1 lumière au plus par maison (budget de 24 par village, §10).
- Si la mesure PS5 est défavorable (§10) : fusionner en une seule MeshPart par état est possible (perte des textures PBR sur la pierre et le bois).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_HouseSleeping", folder = "Village", x = 24, y = 21, z = 24, parts = 17 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_house_sleeping_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : la clé `Cream` (train) est ajoutée à `met_kit.PALETTE` et à `tools/blender/apply_palette_studio.luau` (régénéré) ; la copie Studio `tools/studio/ApplyPalette.luau` n'est pas modifiée (le script de finition pose la couleur lui-même, ApplyPalette affiche seulement un avertissement « clé inconnue » pour `_Cream`).
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.
- Une seule silhouette pour 12 maisons : la variété viendra de l'orientation, de la position et de l'état ; une 2e variante (toit à croupe ou pignon sur rue) est peu coûteuse si le créateur la veut.
