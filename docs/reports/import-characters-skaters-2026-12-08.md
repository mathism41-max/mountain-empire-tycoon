# Import — Patineurs enfants de la patinoire (`MET_Char_SkaterKid_A`, `_B`, `_C`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Demande du Studio Director (2026-12-08, photo du test PS5 du créateur : « des enfants qui patinent » = silhouettes de 2 pièces) : 3 patineurs enfants simples mais lisibles, ≤ 600 triangles chacun.

Lecture du code actuel : `VillageDetailsController.updateFigures` crée un patineur par repère `Skate_<n>` de la patinoire (au plus `Village.Details.MaxSkaters` = 6), avec `figure()` (buste + boule, couleur de `Details.Colors`) ; `stepSkaters` le déplace chaque image par `PivotTo(VillageArtRules.OrbitPose(...))` (cercle autour de `Center`, 9 studs/s, regard le long de la tangente). Créés à moins de 300 studs de la caméra, retirés au-delà. Les modèles ci-dessous respectent ce contrat (pivot aux pieds, avant −Z) : ils remplacent `figure()` sans rien changer d'autre.

Planche `skaters_sheet.png` : à gauche la silhouette actuelle (même échelle), puis A, B, C ; vue de face 3/4 et de dos 3/4. Rendu Blender, pas une capture Studio.

## Fichiers

- Script : `tools/blender/model_village_skaters.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_skaters.py -- . [--no-render]`
- Source : `assets/blender/characters/skaters.blend`
- Export : `assets/models/characters/skater_kid_a.fbx` (50 Ko) → `MET_Char_SkaterKid_A`
- Export : `assets/models/characters/skater_kid_b.fbx` (49 Ko) → `MET_Char_SkaterKid_B`
- Export : `assets/models/characters/skater_kid_c.fbx` (49 Ko) → `MET_Char_SkaterKid_C`
- Image de contrôle : `assets/models/characters/skaters_sheet.png`
- Finition Studio : `tools/blender/finish_characters_skaters_studio.luau` (généré, non exécuté)

## `MET_Char_SkaterKid_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **524** (budget 600) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **2,01 × 3,77 × 2,78 studs** (0,56 × 1,06 × 0,78 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Char_SkaterKid_A_Beanie` | 144 | Fabric | #C8282E | — |
| `MET_Char_SkaterKid_A_Gear` | 140 | Fabric | #2B2D33 | — |
| `MET_Char_SkaterKid_A_Jacket` | 136 | Fabric | #2F6FD6 | — |
| `MET_Char_SkaterKid_A_Skin` | 80 | SmoothPlastic | #DEB296 | — |
| `MET_Char_SkaterKid_A_Steel` | 24 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Variante A : veste `Jacket`, bonnet, écharpe et moufles `Beanie`, pantalon et patins `Gear`, lames `Steel`, visage `Skin`. Pivot sous les lames (glace), avant vers −Z.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Skater` = "A".

## `MET_Char_SkaterKid_B`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **524** (budget 600) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **3,45 × 3,74 × 1,43 studs** (0,97 × 1,05 × 0,40 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Char_SkaterKid_B_Fabric` | 136 | Fabric | #C8282E | — |
| `MET_Char_SkaterKid_B_FabricCream` | 144 | Fabric | #EDE3CF | — |
| `MET_Char_SkaterKid_B_Gear` | 140 | Fabric | #2B2D33 | — |
| `MET_Char_SkaterKid_B_Skin` | 80 | SmoothPlastic | #DEB296 | — |
| `MET_Char_SkaterKid_B_Steel` | 24 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Variante B : veste `Fabric`, bonnet, écharpe et moufles `FabricCream`, pantalon et patins `Gear`, lames `Steel`, visage `Skin`. Pivot sous les lames (glace), avant vers −Z.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Skater` = "B".

## `MET_Char_SkaterKid_C`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **524** (budget 600) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **1,49 × 3,07 × 2,41 studs** (0,42 × 0,86 × 0,67 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Char_SkaterKid_C_FabricBlue` | 144 | Fabric | #2F6FD6 | — |
| `MET_Char_SkaterKid_C_Gear` | 140 | Fabric | #2B2D33 | — |
| `MET_Char_SkaterKid_C_Skin` | 80 | SmoothPlastic | #DEB296 | — |
| `MET_Char_SkaterKid_C_Steel` | 24 | Metal | #8E959C | — |
| `MET_Char_SkaterKid_C_Yellow` | 136 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- Variante C : veste `Yellow`, bonnet, écharpe et moufles `FabricBlue`, pantalon et patins `Gear`, lames `Steel`, visage `Skin`. Pivot sous les lames (glace), avant vers −Z.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Skater` = "C".

## Pour le Lead : branchement

- Dans `updateFigures`, pour le patineur k : cloner `MET_Assets.Characters.MET_Char_SkaterKid_<A|B|C>` (k = 1 → A, 2 → B, 3 → C, puis on recommence), le préfixer `Detail_`, `PivotTo(start)` ; le reste ne change pas (`stepSkaters` fait `item.model:PivotTo(...)`). Repli : `figure()` si le modèle est absent de `MET_Assets`.
- Toutes les MeshParts : `Anchored`, `CanCollide`, `CanQuery`, `CanTouch` = false, `CastShadow` = false (6 patineurs en mouvement : ombres inutiles) ; le script de finition le fait pour les collisions et l'ancrage.
- Couleurs : fixes par variante (clés de palette). Pour varier davantage, le code peut recolorer la MeshPart dont le nom finit par la clé de veste (`_Jacket`, `_Fabric`, `_Yellow`) avec `Details.Colors`.
- Mouvement : modèles statiques (aucun os). Un léger balancement (rotation de ± 4° autour de l'avant, période ~1,2 s) dans `stepSkaters` rendrait la poussée plus vivante : facultatif, côté code.
- Coût : 6 patineurs × 5 MeshParts = 30 instances locales au plus (contre 12 Parts aujourd'hui), ~3 000 triangles, seulement à moins de 300 studs de la caméra.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Characters`) :
   - `FinishImport { name = "MET_Char_SkaterKid_A", folder = "Characters", x = 2.01, y = 3.77, z = 2.78, parts = 5 }`
   - `FinishImport { name = "MET_Char_SkaterKid_B", folder = "Characters", x = 3.45, y = 3.74, z = 1.43, parts = 5 }`
   - `FinishImport { name = "MET_Char_SkaterKid_C", folder = "Characters", x = 1.49, y = 3.07, z = 2.41, parts = 5 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_characters_skaters_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates (tissus, peau, acier), pas de texture ; visage réduit à deux yeux.
- Poses figées : la glisse vient du déplacement du code.
