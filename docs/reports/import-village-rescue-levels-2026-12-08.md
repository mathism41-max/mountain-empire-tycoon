# Import — Poste de secours, niveaux 2 et 3 (`MET_Village_Rescue_2`, `MET_Village_Rescue_3`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Demande du Studio Director (2026-12-08, photo du test PS5 du créateur) : le poste de secours actuel (`MET_Village_Rescue`, `docs/reports/import-village-rescue-*.md`) devient le **niveau 1** ; niveaux 2 et 3 « plus grands, plus beaux, réaliste stylisé », sur la logique des bâtiments à niveaux existants (location : un modèle complet par niveau qui remplace le précédent, `Config/Buildings` `levelAssets` ; buvette : versions au même pivot). Aucun texte, aucun emblème officiel (croix grecque blanche générique, comme le niv. 1).

- **Niv. 2 `MET_Village_Rescue_2`, « poste agrandi »** (28 × 22 studs, budget 5 000) : chalet à étage, pignon sur rue, rez peint en rouge sur soubassement de pierre, étage et pignon en madriers, balcon à planches découpées et enseigne pendue dessous, croix sur le pignon et pastille sur le toit, porte à deux battants, garage de la motoneige (porte sectionnelle à hublots, projecteur), abri de la barquette, brancard, skis, antenne radio, cheminée, banc.
- **Niv. 3 `MET_Village_Rescue_3`, « centre de secours »** (32 × 24 studs, budget 7 500) : chalet plus haut, balcon sur toute la façade, garage à deux portes avec antenne, **tour de guet** de pierre à vigie vitrée éclairée, toit en pavillon et manche à air rouge et blanche (repère visible de tout le village), abri de la barquette et **niche du chien d'avalanche** sur le côté gauche.

Planches : `rescue_levels_sheet.png` (niv. 1 / 2 / 3, même caméra et même cadrage : la croissance se lit) et `rescue_levels_back.png` (3/4 arrière). Rendus Blender, pas des captures Studio.

## Fichiers

- Script : `tools/blender/model_village_rescue_levels.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_rescue_levels.py -- . [--no-render]`
- Source : `assets/blender/village/rescue_levels.blend`
- Export : `assets/models/village/rescue_2.fbx` (178 Ko) → `MET_Village_Rescue_2`
- Export : `assets/models/village/rescue_3.fbx` (205 Ko) → `MET_Village_Rescue_3`
- Image de contrôle : `assets/models/village/rescue_levels_sheet.png`
- Image de contrôle : `assets/models/village/rescue_levels_back.png`
- Finition Studio : `tools/blender/finish_village_rescue_levels_studio.luau` (généré, non exécuté)

## `MET_Village_Rescue_2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **3741** (budget 5000) |
| MeshParts | 20 |
| Size dans Studio (X × Y × Z) | **28,00 × 22,00 × 22,00 studs** (7,84 × 6,16 × 6,16 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Rescue_2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Rescue_2_Concrete` | 196 | Concrete | #9A9A96 | — |
| `MET_Village_Rescue_2_Cross_White` | 48 | SmoothPlastic | #F2F2EE | — |
| `MET_Village_Rescue_2_FabricCream` | 44 | Fabric | #EDE3CF | — |
| `MET_Village_Rescue_2_Glass` | 168 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Rescue_2_Iron` | 210 | Metal | #2A2D33 | — |
| `MET_Village_Rescue_2_Light` | 24 | Neon | #FFB65C | — |
| `MET_Village_Rescue_2_Orange` | 6 | SmoothPlastic | #E8772E | — |
| `MET_Village_Rescue_2_PisteRed` | 33 | SmoothPlastic | #D63A3A | — |
| `MET_Village_Rescue_2_Red` | 144 | SmoothPlastic | #C8282E | — |
| `MET_Village_Rescue_2_Roof` | 188 | Slate | #3B3F46 | — |
| `MET_Village_Rescue_2_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Village_Rescue_2_Snow` | 584 | Snow | #F4F7FB | — |
| `MET_Village_Rescue_2_SnowShade` | 192 | Snow | #C9D6EA | — |
| `MET_Village_Rescue_2_Steel` | 80 | Metal | #8E959C | — |
| `MET_Village_Rescue_2_Stone` | 120 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Rescue_2_Timber` | 288 | Wood | #4A3020 | — |
| `MET_Village_Rescue_2_White` | 512 | SmoothPlastic | #F2F2EE | — |
| `MET_Village_Rescue_2_WoodDark` | 40 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Rescue_2_WoodLight` | 812 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Emprise proposée **28 × 22 studs** (niv. 1 : 24 × 20), pivot au centre, façade sur la même ligne que le niv. 1 (y Blender 3,4 = 3,4 studs devant le pivot côté rue) : la plaque et la sortie devant la façade ne bougent pas ; le bâtiment grandit vers l'arrière et sur les côtés.
- Croix : `…_Cross_White` (2 croix : pignon de façade et pastille du pan +X) — même règle que le niv. 1 (`VillageDetailsController.setupCross` passe les pièces `_Cross_` en Neon, sans PointLight).
- Enseigne vierge `…_Sign_WoodLight` (5 × 1 studs) pendue sous le balcon, face −Z (texte « Secours » posé par le jeu, comme au niv. 1).
- Repères gardés du niv. 1 : `Sign`, `Lights_1`, `Lights_Cross`, `Door`, `Sled` (+ `Lights_CrossRoof`, `Smoke_1`, `Lights_2`, `Garage_1`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_CrossRoof` | (0,43 ; 16,93 ; 3,40) | — |
| `Lights_Cross` | (-4,00 ; 13,50 ; -4,90) | LookVector (0 ; 0 ; -1) |
| `Lights_1` | (-7,06 ; 4,80 ; -4,45) | — |
| `Sign` | (-4,00 ; 7,98 ; -5,30) | LookVector (0 ; 0 ; -1) |
| `Smoke_1` | (-8,00 ; 19,40 ; 6,00) | — |
| `Lights_2` | (7,00 ; 6,05 ; -2,85) | — |
| `Garage_1` | (7,00 ; 0,00 ; -5,40) | LookVector (0 ; 0 ; -1) |
| `Sled` | (12,45 ; 0,00 ; 3,60) | LookVector (0 ; 0 ; -1) |
| `Door` | (-4,00 ; 0,00 ; -6,20) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 7 Parts invisibles (ShedPostF, ShedPostB, Bench, Sled, Body, Garage, Step) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CrossLit` = false, `RescueLevel` = 2.

## `MET_Village_Rescue_3`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **4716** (budget 7500) |
| MeshParts | 20 |
| Size dans Studio (X × Y × Z) | **32,00 × 30,00 × 24,00 studs** (8,96 × 8,40 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Rescue_3_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Rescue_3_Concrete` | 208 | Concrete | #9A9A96 | — |
| `MET_Village_Rescue_3_Cross_White` | 48 | SmoothPlastic | #F2F2EE | — |
| `MET_Village_Rescue_3_FabricCream` | 44 | Fabric | #EDE3CF | — |
| `MET_Village_Rescue_3_Glass` | 192 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Rescue_3_Iron` | 234 | Metal | #2A2D33 | — |
| `MET_Village_Rescue_3_Light` | 36 | Neon | #FFB65C | — |
| `MET_Village_Rescue_3_Orange` | 6 | SmoothPlastic | #E8772E | — |
| `MET_Village_Rescue_3_PisteRed` | 34 | SmoothPlastic | #D63A3A | — |
| `MET_Village_Rescue_3_Red` | 176 | SmoothPlastic | #C8282E | — |
| `MET_Village_Rescue_3_Roof` | 282 | Slate | #3B3F46 | — |
| `MET_Village_Rescue_3_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Village_Rescue_3_Snow` | 758 | Snow | #F4F7FB | — |
| `MET_Village_Rescue_3_SnowShade` | 238 | Snow | #C9D6EA | — |
| `MET_Village_Rescue_3_Steel` | 116 | Metal | #8E959C | — |
| `MET_Village_Rescue_3_Stone` | 120 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Rescue_3_Timber` | 360 | Wood | #4A3020 | — |
| `MET_Village_Rescue_3_White` | 600 | SmoothPlastic | #F2F2EE | — |
| `MET_Village_Rescue_3_WoodDark` | 84 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Rescue_3_WoodLight` | 1128 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Emprise proposée **32 × 24 studs** (niv. 1 : 24 × 20), pivot au centre, façade sur la même ligne que le niv. 1 (y Blender 3,4 = 3,4 studs devant le pivot côté rue) : la plaque et la sortie devant la façade ne bougent pas ; le bâtiment grandit vers l'arrière et sur les côtés.
- Croix : `…_Cross_White` (2 croix : pignon de façade et pastille du pan +X) — même règle que le niv. 1 (`VillageDetailsController.setupCross` passe les pièces `_Cross_` en Neon, sans PointLight).
- Enseigne vierge `…_Sign_WoodLight` (5 × 1 studs) pendue sous le balcon, face −Z (texte « Secours » posé par le jeu, comme au niv. 1).
- Repères gardés du niv. 1 : `Sign`, `Lights_1`, `Lights_Cross`, `Door`, `Sled` (+ `Lights_CrossRoof`, `Smoke_1`, `Lights_2`, `Lights_3`, `Garage_1`, `Garage_2`, `Lights_Tower`, `Windsock`, `Kennel`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_CrossRoof` | (-0,09 ; 18,33 ; 3,90) | — |
| `Lights_Cross` | (-5,00 ; 14,80 ; -4,90) | LookVector (0 ; 0 ; -1) |
| `Lights_1` | (-8,25 ; 4,80 ; -4,45) | — |
| `Sign` | (-5,00 ; 7,98 ; -5,30) | LookVector (0 ; 0 ; -1) |
| `Smoke_1` | (-1,00 ; 21,00 ; 7,50) | — |
| `Lights_2` | (5,85 ; 6,05 ; -2,85) | — |
| `Garage_1` | (5,85 ; 0,00 ; -5,40) | LookVector (0 ; 0 ; -1) |
| `Lights_3` | (11,15 ; 6,05 ; -2,85) | — |
| `Garage_2` | (11,15 ; 0,00 ; -5,40) | LookVector (0 ; 0 ; -1) |
| `Kennel` | (-14,20 ; 0,00 ; 6,00) | LookVector (0 ; 0 ; -1) |
| `Sled` | (-14,50 ; 0,00 ; 0,50) | LookVector (0 ; 0 ; -1) |
| `Lights_Tower` | (-10,70 ; 21,00 ; 7,70) | — |
| `Windsock` | (-10,70 ; 29,15 ; 7,70) | LookVector (1 ; 0 ; 0) |
| `Door` | (-5,00 ; 0,00 ; -6,20) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 9 Parts invisibles (ShedPostF, ShedPostB, Kennel, Bench, Sled, Tower, Body, Garage, Step) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CrossLit` = false, `RescueLevel` = 3.

## Pour le Lead : branchement des niveaux

- Les 3 modèles partagent le **même pivot** (origine au sol, au centre de l'emprise, façade vers −Z) : remplacer le modèle du niveau précédent au même CFrame, comme la location niv. 1 → niv. 2.
- **Emprises** à déclarer (ValleyTemplate `Rescue`, aujourd'hui `villageSite(13, -275.2, 6, 24, 20, 8)`) : niv. 2 **28 × 22**, niv. 3 **32 × 24** studs, centre inchangé. La façade reste à 3,4 studs devant le pivot à tous les niveaux (marche jusqu'à 5,2) : la bande avant de 8 studs où se pose la plaque (`plaque = centre + façade × (demi-profondeur − 4)`) reste libre. Attention : avec la profondeur 22 ou 24, cette formule recule la plaque de 1 ou 2 studs vers la façade ; pour garder la plaque au même endroit qu'au niv. 1, garder `d = 20` pour la plaque.
- Voisins (mesurés sur ValleyTemplate) : `Lodge2` à 13,6 m (34 studs) dans l'axe de la largeur, écart restant 10 → 6 studs au niv. 3 ; restaurant `V_Resto_B` à 36 → 32 studs. Rien ne déborde côté rue.
- Croix : 2 pièces `_Cross_` (pignon + toit), même attribut `CrossLit`. Lumières : aucune PointLight posée par le modèle ; repères `Lights_*` fournis si le budget de lumières du village le permet.
- Économie des niveaux (prix, effet, plaques) : à demander au Game & Economy Designer.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_Rescue_2", folder = "Village", x = 28, y = 22, z = 22, parts = 20 }`
   - `FinishImport { name = "MET_Village_Rescue_3", folder = "Village", x = 32, y = 30, z = 24, parts = 20 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_rescue_levels_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Rouge, blanc, vitres et lumières en couleurs plates ; bois et pierre texturés (images déjà envoyées).
- Pas d'intérieur : vitres chaudes opaques. Le chien d'avalanche n'est pas modélisé (repère `Kennel`).
- La manche à air est fixe (pointe vers +X) : la faire tourner serait du code (repère `Windsock`).
