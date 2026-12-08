# Import — Bar d'altitude (`MET_AltBar_1`, `_2`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/CONTENU_V1.md` §3.3 (bar d'altitude, 2 plaques : « Terrasse et comptoir » : terrasse en bois, comptoir, parasols repliés ; « Chalet, poêle, ouverture » : chalet, fumée du poêle, braseros, 2 skieurs s'arrêtent avec un bol) et §4 (lot V1-0). Emplacements `AltBar_A` (−164 ; 345), `AltBar_B` (−164 ; 310), `AltBar_C` (−164 ; 275), cran 18, emprise **32 × 24 studs** (`Config/ValleyTemplate`), à 40-70 m de la gare amont du télésiège (terrasse à modeler). Aucun texte, aucune marque.

Les deux étapes partagent la boîte `_Anchor` (32 × 22 × 24 studs) : même `FinishImport`, même pivot ; le chalet de l'étape 2 se pose sur la terrasse de l'étape 1 (platelage à 0,8 stud). La planche montre les deux états sous le même angle (étape 1 avec les tas du grand chalet aux repères), la vue de la caméra de construction et l'arrière ; silhouette rouge = avatar de 5 studs.

## Fichiers

- Script : `tools/blender/model_v1_altbar.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_v1_altbar.py -- . [--no-render]`
- Source : `assets/blender/v1/altbar.blend`
- Export : `assets/models/v1/altbar_1.fbx` (90 Ko) → `MET_AltBar_1`
- Export : `assets/models/v1/altbar_2.fbx` (151 Ko) → `MET_AltBar_2`
- Image de contrôle : `assets/models/v1/altbar_sheet.png`
- Finition Studio : `tools/blender/finish_v1_altbar_studio.luau` (généré, non exécuté)

## `MET_AltBar_1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1682** (budget 3000) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **32,00 × 22,00 × 24,00 studs** (8,96 × 6,16 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_AltBar_1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_AltBar_1_Fabric` | 44 | Fabric | #C8282E | — |
| `MET_AltBar_1_Iron` | 318 | Metal | #2A2D33 | — |
| `MET_AltBar_1_Light` | 12 | Neon | #FFB65C | — |
| `MET_AltBar_1_Red` | 48 | SmoothPlastic | #C8282E | — |
| `MET_AltBar_1_Snow` | 68 | Snow | #F4F7FB | — |
| `MET_AltBar_1_SnowShade` | 80 | Snow | #C9D6EA | — |
| `MET_AltBar_1_Timber` | 640 | Wood | #4A3020 | — |
| `MET_AltBar_1_White` | 48 | SmoothPlastic | #F2F2EE | — |
| `MET_AltBar_1_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_AltBar_1_WoodLight` | 404 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Terrasse en bois 32 × 16 studs sur pilotis bas (platelage à 0,8 stud), garde-corps enneigés sur la droite, l'arrière et l'avant (sauf les deux marches et la place de la plaque, x de −4,8 à 5,4 laissé à la rambarde basse derrière la plaque).
- Comptoir extérieur en madriers (face à la terrasse), étagère, 2 tonneaux cerclés, caisse ; lanterne `Lights_1` ; repère `Counter` (où se tient le serveur).
- 2 tables à bancs avec **parasols repliés** (toile rouge roulée).
- **Chantier du chalet** : 4 piquets d'implantation à tête rouge et cordeau blanc sur la moitié gauche de la terrasse (cachés par les murs de l'étape 2) ; `Pile_1` = `MET_SummitChalet_Piles_A` (pierres), `Pile_2` = `MET_SummitChalet_Piles_B` (rondins), posés par le code **sur la terrasse** (repère à 0,8 stud), retirés à l'étape 2 (le chalet prend leur place).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_1` | (12,20 ; 4,80 ; 8,40) | — |
| `Pile_1` | (-11,00 ; 0,80 ; 6,50) | LookVector (0 ; 0 ; -1) |
| `Pile_2` | (-3,50 ; 0,80 ; 7,00) | LookVector (0 ; 0 ; -1) |
| `Counter` | (8,50 ; 0,80 ; 6,40) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 11 Parts invisibles (Deck, StepR, StepL, Rail_1, Rail_2, Rail_3, Rail_4, Counter, Shelf, Table_1, Table_2) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 1.

## `MET_AltBar_2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2444** (budget 4500) |
| MeshParts | 20 |
| Size dans Studio (X × Y × Z) | **32,00 × 22,00 × 24,00 studs** (8,96 × 6,16 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_AltBar_2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_AltBar_2_Bark` | 72 | Wood | #4A3222 | — |
| `MET_AltBar_2_Concrete` | 44 | Concrete | #9A9A96 | — |
| `MET_AltBar_2_Fire_Light` | 20 | Neon | #FFB65C | — |
| `MET_AltBar_2_Garland_Light` | 120 | Neon | #FFB65C | — |
| `MET_AltBar_2_Glass` | 60 | SmoothPlastic | #FFB65C | — |
| `MET_AltBar_2_Iron` | 662 | Metal | #2A2D33 | — |
| `MET_AltBar_2_Light` | 24 | Neon | #FFB65C | — |
| `MET_AltBar_2_PisteBlue` | 56 | SmoothPlastic | #2F6FD6 | — |
| `MET_AltBar_2_Red` | 28 | SmoothPlastic | #C8282E | — |
| `MET_AltBar_2_Roof` | 132 | Slate | #3B3F46 | — |
| `MET_AltBar_2_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_AltBar_2_Snow` | 254 | Snow | #F4F7FB | — |
| `MET_AltBar_2_SnowShade` | 220 | Snow | #C9D6EA | — |
| `MET_AltBar_2_Stone` | 36 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_AltBar_2_Timber` | 288 | Wood | #4A3020 | — |
| `MET_AltBar_2_Wine` | 36 | SmoothPlastic | #5A1A26 | — |
| `MET_AltBar_2_WoodDark` | 68 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_AltBar_2_WoodLight` | 244 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_AltBar_2_Yellow` | 28 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- Petit chalet 16 × 9 studs sur la moitié gauche de la terrasse : soubassement de pierre, madriers, toit à 35° enneigé à pignon vers la terrasse, rives, glaçons.
- **Guichet de service** éclairé sur le pignon (baie à petits bois, tablette sur consoles, auvent enneigé), lanternes `Lights_2`, `Lights_3` ; enseigne vierge `MET_AltBar_2_Sign_WoodLight` (7 × 1,6 studs, repère `Sign`, SurfaceGui « Bar d'altitude ») sous la fenêtre du pignon ; porte côté comptoir.
- **Conduit du poêle** sur le versant gauche, repère `Smoke_1` (fumée posée par le code).
- Sur le comptoir de l'étape 1 : marmite de vin chaud (`Steam_1`) et 4 bols. 2 **braseros** sur la terrasse (bûches, flamme `MET_AltBar_2_Fire_Light`, repères `Fire_1`, `Fire_2` pour flammes et chaleur).
- Guirlande `MET_AltBar_2_Garland_Light` du coin du chalet au poteau avant droit, `Lights_4` ; skis et bâtons plantés dans la neige devant la terrasse (signe distinctif vu de loin).
- Repères `Skier_1`, `Skier_2` : les 2 skieurs « avec un bol » (PNJ posés par le code, budget D3).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_2` | (-11,90 ; 4,93 ; 0,95) | — |
| `Lights_3` | (-0,70 ; 4,93 ; 0,95) | — |
| `Sign` | (-6,30 ; 11,05 ; 1,68) | LookVector (0 ; 0 ; -1) |
| `Smoke_1` | (-10,80 ; 16,60 ; 8,00) | — |
| `Steam_1` | (5,60 ; 5,60 ; 8,80) | — |
| `Fire_1` | (2,50 ; 4,00 ; -1,80) | — |
| `Fire_2` | (13,20 ; 4,00 ; 3,60) | — |
| `Lights_4` | (8,85 ; 7,80 ; -1,00) | — |
| `Skier_1` | (4,60 ; 0,80 ; -0,60) | LookVector (-1 ; 0 ; 0) |
| `Skier_2` | (11,00 ; 0,80 ; 1,50) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 8 Parts invisibles (Chalet, Roof, ServiceShelf, DoorStep, Brazier_1, Brazier_2, GarlandPost, Skis) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 2.

## Chantier entre les deux étapes : réutilisation, pas de nouveau modèle

- Tas `MET_SummitChalet_Piles_A` (117276744028781) et `_Piles_B` (117778312502310), déjà importés, aux repères `Pile_1`, `Pile_2` de `MET_AltBar_1` (posés **sur la terrasse**, à 0,8 stud). Aucun échafaudage : le chalet est bas (sablière à 9,5 studs). **Aucun envoi Open Cloud de plus.**
- Les piquets d'implantation font partie de l'étape 1 et disparaissent d'eux-mêmes dans les murs de l'étape 2.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.AltBar`) :
   - `FinishImport { name = "MET_AltBar_1", folder = "AltBar", x = 32, y = 22, z = 24, parts = 11 }`
   - `FinishImport { name = "MET_AltBar_2", folder = "AltBar", x = 32, y = 22, z = 24, parts = 20 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_v1_altbar_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.
- Flammes, fumée et vapeur : repères seulement (`Fire_*`, `Smoke_1`, `Steam_1`), effets du code.
- Le sol des emplacements d'altitude est encore à modeler (CONTENU_V1 §3.3) : le modèle suppose un sol plat sous toute l'emprise (pilotis de 0,35 stud seulement).
