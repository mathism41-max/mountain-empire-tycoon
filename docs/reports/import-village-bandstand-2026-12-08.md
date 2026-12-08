# Import — Kiosque à musique du village (`MET_Village_Bandstand`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Bandstand`, kiosque, 20 × 20 studs, 3 000 triangles) et §3.1 plaque 17 (« Le kiosque se pose, une musique douce démarre sur la place »). Position `V_Bandstand` (12 ; −230), cran 0 (marches vers −Z). Inspiration : planche 77 ; aucun texte, aucune marque.

## Fichiers

- Script : `tools/blender/model_village_bandstand.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_bandstand.py -- . [--no-render]`
- Source : `assets/blender/village/bandstand.blend`
- Export : `assets/models/village/bandstand.fbx` (109 Ko) → `MET_Village_Bandstand`
- Image de contrôle : `assets/models/village/bandstand_sheet.png`
- Finition Studio : `tools/blender/finish_village_bandstand_studio.luau` (généré, non exécuté)

## `MET_Village_Bandstand`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2500** (budget 3000) |
| MeshParts | 10 |
| Size dans Studio (X × Y × Z) | **20,00 × 18,50 × 20,00 studs** (5,60 × 5,18 × 5,60 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Bandstand_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Bandstand_Concrete` | 212 | Concrete | #9A9A96 | — |
| `MET_Village_Bandstand_Iron` | 498 | Metal | #2A2D33 | — |
| `MET_Village_Bandstand_Light` | 48 | Neon | #FFB65C | — |
| `MET_Village_Bandstand_Roof` | 14 | Slate | #3B3F46 | — |
| `MET_Village_Bandstand_Snow` | 214 | Snow | #F4F7FB | — |
| `MET_Village_Bandstand_SnowShade` | 176 | Snow | #C9D6EA | — |
| `MET_Village_Bandstand_Stone` | 28 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Bandstand_Timber` | 672 | Wood | #4A3020 | — |
| `MET_Village_Bandstand_WoodLight` | 630 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Kiosque octogonal : socle de pierre (rayon 8,6 studs, plancher à 2 studs), 2 marches côté place, 8 poteaux sur dés de pierre avec consoles, garde-corps à planches découpées ouvert côté marches, toit octogonal enneigé (débord à 9,9 studs), épi de faîtage en fer.
- `Lights_1` à `Lights_4` : lanternes pendues sous la sablière (allumées, Neon #FFB65C) ; `Music` : source du son au centre (« une musique douce démarre », portée ≤ 150 studs, §10) ; `Musician_1` à `Musician_3` : places des musiciens devant les pupitres (PNJ posés facultatifs) ; `Steps` : pied des marches.
- Collisions : socle octogonal exact en 4 bandes (`Base_1` à `Base_4`), marches, poteaux, garde-corps ; le toit n'a pas de collision (hors d'atteinte).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_1` | (4,31 ; 8,50 ; -4,31) | — |
| `Lights_2` | (-4,31 ; 8,50 ; -4,31) | — |
| `Lights_3` | (-4,31 ; 8,50 ; 4,31) | — |
| `Lights_4` | (4,31 ; 8,50 ; 4,31) | — |
| `Musician_1` | (-2,31 ; 2,00 ; 2,76) | LookVector (1 ; 0 ; -1) |
| `Musician_2` | (0,00 ; 2,00 ; 3,60) | LookVector (-0 ; 0 ; -1) |
| `Musician_3` | (2,31 ; 2,00 ; 2,76) | LookVector (-1 ; 0 ; -1) |
| `Music` | (0,00 ; 6,00 ; 0,00) | — |
| `Steps` | (0,00 ; 0,00 ; -10,95) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 21 Parts invisibles (Post_1, Post_2, Post_3, Post_4, Post_5, Post_6, Post_7, Post_8, Rail_1, Rail_3, Rail_4, Rail_5, Rail_6, Rail_7, Rail_8, Base_1, Base_2, Base_3, Base_4, Step_1, Step_2) ; aucune MeshPart ne collisionne.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_Bandstand", folder = "Village", x = 20, y = 18.5, z = 20, parts = 10 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_bandstand_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.
- Toit octogonal en facettes nettes (couverture) et neige lissée : à vérifier en qualité basse.
