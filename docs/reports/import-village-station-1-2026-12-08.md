# Import — Gare du village, étape 1/3 : quai et abri (`MET_Village_Station_1`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Station_1`, 64 × 28, 3 000 triangles) et §3.1 plaque 2 (« Gare : quai et abri », 400 €). Inspiration : planche 48 (gare et petit train) ; aucun texte ni marque modélisés.

Contenu : quai de pierre (64 × 12 studs, dessus à 2 studs, nez de quai en pierre taillée, ligne de sécurité blanche), escalier de pierre à gauche, rampe à 11° à droite avec garde-corps en bois, abri en bois sur soubassement de pierre (toit enneigé, glaçons, banc, lanterne), 2 lampadaires en fer forgé, banc de quai, chariot à bagages (malle, valises, vieux skis en bois), congères.

## Fichiers

- Script : `tools/blender/model_village_station1.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_station1.py -- . [--no-render]`
- Source : `assets/blender/village/station_1.blend`
- Export : `assets/models/village/station_1.fbx` (146 Ko) → `MET_Village_Station_1`
- Image de contrôle : `assets/models/village/station_1_sheet.png`
- Finition Studio : `tools/blender/finish_village_station_1_studio.luau` (généré, non exécuté)

## `MET_Village_Station_1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **3122** (budget 3200) |
| MeshParts | 16 |
| Size dans Studio (X × Y × Z) | **64,00 × 32,00 × 28,00 studs** (17,92 × 8,96 × 7,84 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Station_1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Station_1_Concrete` | 380 | Concrete | #9A9A96 | — |
| `MET_Village_Station_1_FabricCream` | 44 | Fabric | #EDE3CF | — |
| `MET_Village_Station_1_Iron` | 650 | Metal | #2A2D33 | — |
| `MET_Village_Station_1_Leather` | 88 | Leather | #3B2A20 | — |
| `MET_Village_Station_1_Light` | 36 | Neon | #FFB65C | — |
| `MET_Village_Station_1_Roof` | 88 | Slate | #3B3F46 | — |
| `MET_Village_Station_1_Rubber` | 112 | Rubber | #1C1C1E | — |
| `MET_Village_Station_1_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Village_Station_1_Snow` | 564 | Snow | #F4F7FB | — |
| `MET_Village_Station_1_SnowShade` | 400 | Snow | #C9D6EA | — |
| `MET_Village_Station_1_Stone` | 56 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Station_1_Timber` | 372 | Wood | #4A3020 | — |
| `MET_Village_Station_1_White` | 12 | SmoothPlastic | #F2F2EE | — |
| `MET_Village_Station_1_WoodDark` | 36 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Station_1_WoodLight` | 232 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- `MET_Village_Station_1_Sign_WoodLight` : panneau vierge de l'enseigne « Gare » (6 × 1,5 studs), face vers −Z ; SurfaceGui `Face = Front`.
- `_Light` : ampoules (Neon #FFB65C) de l'abri et des 2 lampadaires ; les PointLight se posent sur `Lights_1` à `Lights_3`.
- `_Anchor` : repère de la boîte commune des 3 étapes (rendu invisible par la finition).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_1` | (-26,50 ; 7,70 ; 8,20) | — |
| `Sign` | (-26,50 ; 8,00 ; 4,84) | LookVector (0 ; 0 ; -1) |
| `Lights_2` | (-13,50 ; 8,50 ; 5,60) | — |
| `Lights_3` | (13,50 ; 8,50 ; 5,60) | — |
| `TrackAxis` | (0,00 ; 0,00 ; 20,40) | LookVector (1 ; 0 ; 0) |
| `Alight_1` | (-4,00 ; 2,00 ; 10,50) | LookVector (0 ; 0 ; -1) |
| `Alight_2` | (0,00 ; 2,00 ; 10,50) | LookVector (0 ; 0 ; -1) |
| `Alight_3` | (4,00 ; 2,00 ; 10,50) | LookVector (0 ; 0 ; -1) |
| `Exit_Stairs` | (-18,00 ; 0,00 ; -1,50) | LookVector (0 ; 0 ; -1) |
| `Exit_Ramp` | (21,00 ; 0,00 ; -9,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 20 Parts invisibles (Platform, Step1, Step2, CheekL, CheekR, Ramp, RampRailL, RampRailR, EndRailL, EndRailR, ShelterBack, ShelterSideL, ShelterSideR, ShelterPostL, ShelterPostR, ShelterBench, Lamp2, Lamp3, Bench, Cart) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 1, `CommonBox` = Vector3.new(64, 32, 28).

## Repère commun des 3 étapes de la gare

- Origine = **centre de l'emprise 64 × 28, au sol**, façade (côté rue) vers **−Z Roblox** ; le quai et la voie sont du côté **+Z** du modèle. Avec le cran 12 de `V_Station_A/B` (façade vers +Z de la vallée), le quai regarde la voie (z = −358 m).
- Boîte commune **64 × 32 × 28 studs** (X × Y × Z) portée par le repère `_Anchor` (2 micro-tétraèdres aux coins (−32 ; 0 ; 14) et (32 ; 32 ; −14)) : les étapes 2 et 3 porteront le même repère, donc `FinishImport` avec x = 64, y = 32, z = 28 donne le même pivot aux trois étapes. Le code pose les 3 étapes au même CFrame.
- Volumes réservés (repère Roblox du pivot) : **étape 2** (bâtiment voyageurs) x de −12 à 12, z de −12 à 2, plancher à y = 2, haut ≤ 32 ; **étape 3** (verrière au-dessus du quai) x de −12 à 12, z de 2 à 13, y de 9 à 15, plus l'horloge sur le pignon de l'étape 2. L'escalier (x de −21 à −15), la rampe (x de 17 à 25) et l'abri (x de −31 à −22) restent en dehors : les étapes s'ajoutent sans rien remplacer.
- **Voie** : axe du rail à **z = +20,4** du pivot (bord du quai à z = +14, train de 10,4 studs de large : 1,2 stud de jeu ; gabarit 12 : 0,4). Repère `TrackAxis`. Avec la gare centrée à z = −342 m et la voie à z = −358 m (VILLAGE.md §2.3, provisoire), l'écart est de 40 studs (à 2,5 studs/m) : **proposition au Lead** de centrer la gare à **z ≈ −349,8 m** (358 − 20,4/2,5) pour que le quai longe la voie, ou de garder −342 m et d'ajouter un parvis (19,6 studs de vide).
- Rail : sommet à y = 0 (niveau du pivot, comme le portail de tunnel) ; écartement du train : roues à x = ±2 studs de l'axe (voir la fiche du train).

## Ce que le code utilise (plaque 2 : « le petit train s'arrête, 3 voyageurs descendent »)

- `TrackAxis` : point de l'axe de la voie au droit du milieu du quai ; arrêter le pivot de la locomotive à `TrackAxis` ± la demi-longueur du train pour centrer le train sur le quai.
- `Alight_1` à `Alight_3` : points d'apparition des voyageurs sur le quai (dessus du quai, y = 2), tournés vers la rue ; `Exit_Stairs` et `Exit_Ramp` : bas de l'escalier et de la rampe, côté rue (chemin vers la Grand-Rue).
- `Sign` : centre de la face avant du panneau vierge (enseigne « Gare »).
- `Lights_1` à `Lights_3` : PointLight chaudes #FFB65C (≤ 16 studs, sans ombre, budget de 24 par village).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_Station_1", folder = "Village", x = 64, y = 32, z = 28, parts = 16 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_station_1_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : la clé `Cream` (train) est ajoutée à `met_kit.PALETTE` et à `tools/blender/apply_palette_studio.luau` (régénéré) ; la copie Studio `tools/studio/ApplyPalette.luau` n'est pas modifiée (le script de finition pose la couleur lui-même, ApplyPalette affiche seulement un avertissement « clé inconnue » pour `_Cream`).
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` (la dalle et la pierre taillée = matière Concrete de Roblox) ; occlusion ambiante non cuite.
- La planche montre en transparence les volumes réservés aux étapes 2 (bleu) et 3 (orange) et le gabarit du train (rouge) : ce ne sont pas des modèles.
- La position de la gare par rapport à la voie (§2.3) reste à caler par le Lead (voir le repère commun).
