# Import — Village d'igloos (`MET_Village_Igloo`, `MET_Village_IceBar`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Igloo` 10 × 10 studs, 600 triangles, 5 exemplaires ; `MET_Village_IceBar` 16 × 12, 1 500 triangles) et §3.1 plaques 23 (« Trois igloos se montent bloc par bloc, entrées éclairées ») et 24 (« Bar de glace bleuté qui s'allume, deux igloos de plus, clients assis sur les peaux »). Emprise `V_Igloo_A` (−140 ; −255) cran 18 / `V_Igloo_B` (140 ; −255) cran 6, 48 × 40. Inspiration : planche 40 ; aucun texte (pas de panneau « Village d'igloos »).

Planche : l'igloo, le bar, puis la disposition proposée des étapes 1 et 2 dans l'emprise (vue haute).

## Fichiers

- Script : `tools/blender/model_village_igloo.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_igloo.py -- . [--no-render]`
- Source : `assets/blender/village/igloo.blend`
- Export : `assets/models/village/igloo.fbx` (46 Ko) → `MET_Village_Igloo`
- Export : `assets/models/village/icebar.fbx` (82 Ko) → `MET_Village_IceBar`
- Image de contrôle : `assets/models/village/igloo_sheet.png`
- Finition Studio : `tools/blender/finish_village_igloo_studio.luau` (généré, non exécuté)

## `MET_Village_Igloo`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **397** (budget 600) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **10,00 × 6,00 × 10,00 studs** (2,80 × 1,68 × 2,80 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Igloo_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Igloo_FabricCream` | 12 | Fabric | #EDE3CF | — |
| `MET_Village_Igloo_Glass` | 24 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Igloo_Ice` | 101 | Ice | #B4D7EC | — |
| `MET_Village_Igloo_Snow` | 68 | Snow | #F4F7FB | — |
| `MET_Village_Igloo_SnowShade` | 184 | Snow | #C9D6EA | — |

Pièces nommées pour le code :
- Dôme de 8,4 studs de diamètre et 5,6 de haut : 47 blocs de glace (clé `Ice`, posée par la finition) en 5 assises décalées sur un dôme de joints `SnowShade` ; entrée voûtée en neige tassée (3,9 × 3,9), intérieur chaud (`_Glass` #FFB65C, allumé), peau claire au sol, fenêtre de glace éclairée côté +X.
- `Lights_1` : dans l'entrée (PointLight chaude) ; `Entry` : devant l'entrée, tourné vers l'extérieur. L'entrée se traverse (collisions séparées : murs et linteau du tunnel), l'intérieur est fermé.
- « Trois igloos se montent bloc par bloc » : les blocs forment une seule pièce `_Ice` ; l'effet peut faire monter la pièce (ou la passer de Transparency 1 à 0) après le dôme de joints.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_1` | (0,00 ; 1,60 ; -3,40) | — |
| `Entry` | (0,00 ; 0,00 ; -5,60) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 5 Parts invisibles (Dome, DomeTop, TunnelL, TunnelR, TunnelTop) ; aucune MeshPart ne collisionne.

## `MET_Village_IceBar`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1240** (budget 1500) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **16,00 × 7,00 × 12,00 studs** (4,48 × 1,96 × 3,36 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_IceBar_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_IceBar_BarGlow_Glow` | 48 | Neon | #6FD0FF | — |
| `MET_Village_IceBar_FabricCream` | 112 | Fabric | #EDE3CF | — |
| `MET_Village_IceBar_GlassDark` | 120 | Glass | #2B3A4F | — |
| `MET_Village_IceBar_Ice` | 568 | Ice | #B4D7EC | — |
| `MET_Village_IceBar_Iron` | 156 | Metal | #2A2D33 | — |
| `MET_Village_IceBar_Light` | 24 | Neon | #FFB65C | — |
| `MET_Village_IceBar_Snow` | 64 | Snow | #F4F7FB | — |
| `MET_Village_IceBar_SnowPack` | 44 | Snow | #EEF3FA | — |
| `MET_Village_IceBar_SnowShade` | 24 | Snow | #C9D6EA | — |
| `MET_Village_IceBar_Timber` | 24 | Wood | #4A3020 | — |
| `MET_Village_IceBar_WoolBrown` | 48 | Fabric | #6B4528 | — |

Pièces nommées pour le code :
- Bar de glace : plancher de neige damée, mur du fond en 4 assises de blocs de glace (joints de neige), étagères de glace et bouteilles, comptoir en blocs avec plateau de glace, 4 tabourets de glace à peau claire, 2 bancs de glace couverts de peaux brunes, 2 lanternes sur poteaux.
- « Bar de glace bleuté qui s'allume » : `MET_Village_IceBar_BarGlow_Glow` (Neon #6FD0FF, clé de la charte déjà dans la palette) sous les étagères, sous le plateau et au pied du comptoir, une pièce : l'allumer d'un coup ; `Lights_1` : PointLight bleutée devant le comptoir ; `Lights_2`, `Lights_3` lanternes chaudes des poteaux.
- `Seat_1` à `Seat_4` : tabourets (face au comptoir) ; `Seat_5` à `Seat_8` : bancs à peaux (« clients assis sur les peaux ») ; `Server` : derrière le comptoir, tourné vers les clients.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat_1` | (-3,90 ; 2,55 ; -2,30) | LookVector (0 ; 0 ; 1) |
| `Seat_2` | (-1,30 ; 2,55 ; -2,30) | LookVector (0 ; 0 ; 1) |
| `Seat_3` | (1,30 ; 2,55 ; -2,30) | LookVector (0 ; 0 ; 1) |
| `Seat_4` | (3,90 ; 2,55 ; -2,30) | LookVector (0 ; 0 ; 1) |
| `Seat_5` | (-6,70 ; 2,10 ; 1,00) | LookVector (1 ; 0 ; 0) |
| `Seat_6` | (-6,70 ; 2,10 ; -1,80) | LookVector (1 ; 0 ; 0) |
| `Seat_7` | (6,70 ; 2,10 ; 1,00) | LookVector (-1 ; 0 ; 0) |
| `Seat_8` | (6,70 ; 2,10 ; -1,80) | LookVector (-1 ; 0 ; 0) |
| `Lights_2` | (-7,10 ; 5,65 ; -5,00) | — |
| `Lights_3` | (7,10 ; 5,65 ; -5,00) | — |
| `Lights_1` | (0,00 ; 2,30 ; -1,40) | — |
| `Server` | (0,00 ; 0,30 ; 2,40) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 11 Parts invisibles (Stool_1, Stool_2, Stool_3, Stool_4, BenchL, BenchR, Lantern_2, Lantern_3, Floor, Wall, Counter) ; aucune MeshPart ne collisionne.

## Disposition proposée dans l'emprise (pour le Lead)

Repère de l'emprise `V_Igloo_A` / `_B` (48 × 40 studs, centre au sol, côté rue = −Z Roblox, comme les autres bâtiments) ; `CFrame` relatif au pivot de l'emprise, prêt pour `PivotTo(empriseCFrame * cf)`.

| Copie | Étape (plaque) | Modèle | Position Roblox (x ; z, studs) | Cap | CFrame relatif |
|---|---|---|---|---|---|
| Igloo_1 | 1 (23) | `MET_Village_Igloo` | (-15,0 ; 8,0) | -28° | `CFrame.new(-15, 0, 8, 0.8829, 0, -0.4695, 0, 1, 0, 0.4695, 0, 0.8829)` |
| Igloo_2 | 1 (23) | `MET_Village_Igloo` | (0,0 ; 12,0) | 0° | `CFrame.new(0, 0, 12, 1, 0, 0, 0, 1, 0, 0, 0, 1)` |
| Igloo_3 | 1 (23) | `MET_Village_Igloo` | (15,0 ; 8,0) | 28° | `CFrame.new(15, 0, 8, 0.8829, 0, 0.4695, 0, 1, 0, -0.4695, 0, 0.8829)` |
| IceBar | 2 (24) | `MET_Village_IceBar` | (0,0 ; -7,0) | 0° | `CFrame.new(0, 0, -7, 1, 0, 0, 0, 1, 0, 0, 0, 1)` |
| Igloo_4 | 2 (24) | `MET_Village_Igloo` | (-17,0 ; -10,0) | -15° | `CFrame.new(-17, 0, -10, 0.9659, 0, -0.2588, 0, 1, 0, 0.2588, 0, 0.9659)` |
| Igloo_5 | 2 (24) | `MET_Village_Igloo` | (17,0 ; -10,0) | 15° | `CFrame.new(17, 0, -10, 0.9659, 0, 0.2588, 0, 1, 0, -0.2588, 0, 0.9659)` |

Les 3 igloos de l'étape 1 forment un arc au fond de l'emprise, entrées tournées vers le centre ; l'étape 2 ajoute le bar au centre (comptoir côté rue) et 2 igloos de part et d'autre. Rien ne se chevauche (planche, vues 3 et 4).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_Igloo", folder = "Village", x = 10, y = 6, z = 10, parts = 6 }`
   - `FinishImport { name = "MET_Village_IceBar", folder = "Village", x = 16, y = 7, z = 12, parts = 12 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_igloo_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Glace en couleur plate (matière Roblox Ice, clé `Ice` posée par la finition), sans texture ; les joints des blocs sont de la géométrie (dôme `SnowShade` visible entre les blocs). À vérifier en qualité basse.
- Les blocs de l'igloo sont des faces simples orientées vers l'extérieur : l'intérieur du dôme n'est pas modélisé (on ne voit que l'entrée éclairée).
- Le bar n'a pas de toit (bar de plein air, comme la planche 40).
