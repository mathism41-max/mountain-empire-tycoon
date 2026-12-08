# Import — Chalet d'hôtes du village (`MET_Village_Lodge`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Lodge`, chalet d'hôtes, 24 × 24 studs, 4 000 triangles, 3 exemplaires) ; plaques 4, 9 et 14 (« Volets qui s'ouvrent, fumée, une famille sort avec ses skis »). Inspiration : planches 45 et 77 ; aucun texte.

Contenu : rez en pierre, étage en madriers, poteaux d'angle et ceinture, toit à 35° enneigé dont le pignon avance au-dessus d'un balcon filant à balustres découpés, porte en planches, 8 fenêtres à volets (deux états), porte-fenêtre, fenêtre de pignon, cheminée, lanterne, skis contre le mur, bois de chauffage, congères. La planche montre les deux états (volets fermés et vitres éteintes / volets ouverts et vitres chaudes).

## Fichiers

- Script : `tools/blender/model_village_lodge.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_lodge.py -- . [--no-render]`
- Source : `assets/blender/village/lodge.blend`
- Export : `assets/models/village/lodge.fbx` (142 Ko) → `MET_Village_Lodge`
- Image de contrôle : `assets/models/village/lodge_sheet.png`
- Finition Studio : `tools/blender/finish_village_lodge_studio.luau` (généré, non exécuté)

## `MET_Village_Lodge`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **3208** (budget 4000) |
| MeshParts | 16 |
| Size dans Studio (X × Y × Z) | **24,00 × 28,00 × 24,00 studs** (6,72 × 7,84 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Lodge_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Lodge_Bark` | 140 | Wood | #4A3222 | — |
| `MET_Village_Lodge_Concrete` | 280 | Concrete | #9A9A96 | — |
| `MET_Village_Lodge_Glass` | 168 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Lodge_Iron` | 138 | Metal | #2A2D33 | — |
| `MET_Village_Lodge_PisteBlue` | 33 | SmoothPlastic | #2F6FD6 | — |
| `MET_Village_Lodge_Red` | 33 | SmoothPlastic | #C8282E | — |
| `MET_Village_Lodge_Roof` | 88 | Slate | #3B3F46 | — |
| `MET_Village_Lodge_ShuttersClosed_WoodDark` | 192 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Lodge_ShuttersOpen_WoodDark` | 192 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Lodge_Snow` | 480 | Snow | #F4F7FB | — |
| `MET_Village_Lodge_SnowShade` | 320 | Snow | #C9D6EA | — |
| `MET_Village_Lodge_Stone` | 24 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Lodge_Timber` | 324 | Wood | #4A3020 | — |
| `MET_Village_Lodge_WoodDark` | 20 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Lodge_WoodLight` | 768 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Volets : `MET_Village_Lodge_ShuttersClosed_WoodDark` (8 fenêtres, volets fermés) et `MET_Village_Lodge_ShuttersOpen_WoodDark` (les mêmes, rabattus contre le mur). La finition cache `ShuttersOpen` (Transparency 1) : état de départ « fermé ». **Effet d'achat** : passer `ShuttersClosed` à Transparency 1 et `ShuttersOpen` à 0 (fondu de 0,4 s ou bascule nette), puis allumer les vitres.
- `_Glass` (vitres + lanterne) : éteintes par la finition (Glass #2B3A4F), lueur rangée dans l'attribut `GlowColor` = #FFB65C : pour allumer, `Color = GlowColor`, `Material = Neon` (ou SmoothPlastic si trop fort en qualité basse). Attribut du Model `State` = "Closed" à tenir à jour par le code.
- `Smoke_1` : sortie de la cheminée (ParticleEmitter ≤ 10/s) ; `Lights_1` lanterne de la porte, `Lights_2` devant la porte-fenêtre du balcon, `Lights_3` devant la fenêtre du pignon (PointLight chaudes, à allumer avec les vitres).
- `Door` : point au sol devant la porte, tourné vers la rue (la famille qui sort avec ses skis).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (5,00 ; 26,20 ; 4,00) | — |
| `Lights_1` | (2,30 ; 4,80 ; -8,05) | — |
| `Lights_2` | (0,00 ; 12,40 ; -7,60) | — |
| `Lights_3` | (0,00 ; 20,00 ; -9,70) | — |
| `Door` | (0,00 ; 0,00 ; -9,20) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 5 Parts invisibles (BalconyDeck, BalconyRail, Body, Step, Firewood) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `State` = "Closed".

## Écart à la commande

- §9 demande « 2 variantes de toit » pour les 3 chalets d'hôtes ; la commande du lot 1 ne les cite pas. Une seule toiture ici. Variante proposée pour plus tard (peu coûteuse) : faîtage parallèle à la rue (même corps, autre `gable_roof`), ou toit à croupe.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_Lodge", folder = "Village", x = 24, y = 28, z = 24, parts = 16 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_lodge_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : la clé `Cream` (train) est ajoutée à `met_kit.PALETTE` et à `tools/blender/apply_palette_studio.luau` (régénéré) ; la copie Studio `tools/studio/ApplyPalette.luau` n'est pas modifiée (le script de finition pose la couleur lui-même, ApplyPalette affiche seulement un avertissement « clé inconnue » pour `_Cream`).
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.
- Pas d'intérieur (fenêtres opaques) : la lumière vient de la couleur des vitres et des PointLight des repères.
