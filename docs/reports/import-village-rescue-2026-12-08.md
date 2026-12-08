# Import — Poste de secours du village (`MET_Village_Rescue`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/VILLAGE.md` v1.1 §9 (`MET_Village_Rescue`, poste de secours, 24 × 20 studs, 3 000 triangles), §3.1 plaque 6 (« Pastille à croix blanche qui s'allume sur le toit rouge, un pisteur sort et salue ») et §5.4 ; DEC-063. Position `V_Rescue` (22 ; −290), cran 6. Aucun texte, aucun emblème officiel.

Contenu : bâtiment à un niveau sur soubassement de pierre, murs peints en rouge signalétique, angles et encadrements blancs, toit à 26° enneigé (égout côté rue), pastille rouge à croix blanche dans le pan avant (lisible de la rue et du dessus), porte vitrée à deux battants sous un auvent, enseigne vierge, lanterne, appentis latéral avec barquette de secours rouge et brancard orange, skis du pisteur, congères. Hauteur 16 studs (bâtiment bas, comme demandé).

## Fichiers

- Script : `tools/blender/model_village_rescue.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_rescue.py -- . [--no-render]`
- Source : `assets/blender/village/rescue.blend`
- Export : `assets/models/village/rescue.fbx` (123 Ko) → `MET_Village_Rescue`
- Image de contrôle : `assets/models/village/rescue_sheet.png`
- Finition Studio : `tools/blender/finish_village_rescue_studio.luau` (généré, non exécuté)

## `MET_Village_Rescue`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1645** (budget 3000) |
| MeshParts | 19 |
| Size dans Studio (X × Y × Z) | **24,00 × 16,00 × 20,00 studs** (6,72 × 4,48 × 5,60 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Rescue_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Rescue_Concrete` | 44 | Concrete | #9A9A96 | — |
| `MET_Village_Rescue_Cross_White` | 24 | SmoothPlastic | #F2F2EE | — |
| `MET_Village_Rescue_FabricCream` | 44 | Fabric | #EDE3CF | — |
| `MET_Village_Rescue_Glass` | 60 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Rescue_Iron` | 198 | Metal | #2A2D33 | — |
| `MET_Village_Rescue_Light` | 12 | Neon | #FFB65C | — |
| `MET_Village_Rescue_Orange` | 12 | SmoothPlastic | #E8772E | — |
| `MET_Village_Rescue_PisteRed` | 33 | SmoothPlastic | #D63A3A | — |
| `MET_Village_Rescue_Red` | 92 | SmoothPlastic | #C8282E | — |
| `MET_Village_Rescue_Roof` | 112 | Slate | #3B3F46 | — |
| `MET_Village_Rescue_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Village_Rescue_Snow` | 208 | Snow | #F4F7FB | — |
| `MET_Village_Rescue_SnowShade` | 172 | Snow | #C9D6EA | — |
| `MET_Village_Rescue_Steel` | 34 | Metal | #8E959C | — |
| `MET_Village_Rescue_Stone` | 48 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Rescue_Timber` | 120 | Wood | #4A3020 | — |
| `MET_Village_Rescue_White` | 368 | SmoothPlastic | #F2F2EE | — |
| `MET_Village_Rescue_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Pastille : disque `MET_Village_Rescue_Red` (Ø 6,6 studs, liseré blanc) dans le plan du pan de toit côté rue ; croix `MET_Village_Rescue_Cross_White` (4,2 × 4,2 studs, matière SmoothPlastic). **« La croix s'allume »** : passer `_Cross_White` en `Material = Neon` (même couleur #F2F2EE) et allumer une PointLight blanche sur `Lights_Cross` ; attribut `CrossLit` à tenir par le code.
- Façade : murs `_Red` (#C8282E, SmoothPlastic, couleur plate : aucune texture PBR sur la peinture), poteaux d'angle, bandeau et encadrements `_White`, couvre-joints `_Timber`.
- `MET_Village_Rescue_Sign_WoodLight` : panneau vierge (5,6 × 1 studs) sur l'auvent, face vers −Z (enseigne « Secours » posée par le jeu).
- `Door` : point au sol devant la porte à deux battants (le pisteur sort et salue) ; `Sled` : barquette sous l'abri ; `Lights_1` lanterne de la porte.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_Cross` | (-3,00 ; 13,98 ; -1,82) | — |
| `Sign` | (-3,40 ; 9,55 ; -5,55) | LookVector (0 ; 0 ; -1) |
| `Lights_1` | (0,00 ; 5,20 ; -4,45) | — |
| `Door` | (-3,40 ; 0,00 ; -6,20) | LookVector (0 ; 0 ; -1) |
| `Sled` | (7,90 ; 0,00 ; 1,20) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 6 Parts invisibles (Body, Step, ShedBack, ShedPostF, ShedPostB, Sled) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CrossLit` = false.

## Lecture de la commande

- « Toit rouge » (§3.1) et « pastille à croix blanche sur le toit » (§9) : le toit reste enneigé comme tout le village ; le rouge lisible du dessus est la **pastille** (disque rouge de 6,6 studs cerclé de blanc) posée sur la neige du pan avant. Si le créateur veut un toit rouge déneigé, c'est un changement de clé (`roof_key`) et de neige dans le script.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_Rescue", folder = "Village", x = 24, y = 16, z = 20, parts = 19 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_rescue_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Rouge et blanc en couleurs plates (SmoothPlastic) ; occlusion ambiante non cuite.
- Pas d'intérieur : vitres chaudes opaques.
