# Import — Embellir du village : restaurant et café (`MET_Village_Resto_Trim`, `MET_Village_Cafe_Trim`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/VILLAGE_EMBELLIR.md` §5 (DEC-070) : `MET_Village_Resto_Trim` (1 800 triangles) et `MET_Village_Cafe_Trim` (900 triangles), modèles **additifs** posés par-dessus le bâtiment fini, même origine et même `_Anchor`. Demande du créateur après le test PS5 du 2026-12-08 : bâtiments « cubiques », grands aplats, vitres orange pleines.

Règles tenues : au plus 3 MeshParts visibles par modèle (`_WoodLight`, `_Snow`, `_Garland_Light`) + `_Anchor` invisible ; lumières en Neon #FFB65C, **aucune PointLight** ; neige = maillage blanc sur les rebords ; aucun texte. Pour casser l'aspect cubique : éléments saillants de plus d'un stud (balcons 2,2, auvents 1,4, bandeau et consoles, jardinières), ligne de toit rompue (rives découpées, épi, abouts de chevrons), deux plans de profondeur par façade (petits-bois devant les vitres, linteaux, volets).

Planches : `resto_trim_sheet.png` et `cafe_trim_sheet.png` = **avant** (bâtiment actuel seul) / **après** (avec le Trim) sous le même angle, puis un 3/4 de côté. Rendu Blender (EEVEE), pas une capture Studio.

## Fichiers

- Script : `tools/blender/model_embellir_village.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_embellir_village.py -- . [--no-render]`
- Source : `assets/blender/village/embellir.blend`
- Export : `assets/models/village/resto_trim.fbx` (63 Ko) → `MET_Village_Resto_Trim`
- Export : `assets/models/village/cafe_trim.fbx` (46 Ko) → `MET_Village_Cafe_Trim`
- Image de contrôle : `assets/models/village/resto_trim_sheet.png`
- Image de contrôle : `assets/models/village/cafe_trim_sheet.png`
- Finition Studio : `tools/blender/finish_village_embellir_studio.luau` (généré, non exécuté)

## `MET_Village_Resto_Trim`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1564** (budget 1800) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **40,00 × 27,00 × 32,00 studs** (11,20 × 7,56 × 8,96 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Resto_Trim_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Resto_Trim_Garland_Light` | 112 | Neon | #FFB65C | — |
| `MET_Village_Resto_Trim_Snow` | 296 | Snow | #F4F7FB | — |
| `MET_Village_Resto_Trim_WoodLight` | 1148 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Pose : même pivot que `MET_Village_Resto_1` et `_2` (boîte `_Anchor` commune 40 × 27 × 32), par-dessus l'étape 2. Rien n'est remplacé.
- `MET_Village_Resto_Trim_Garland_Light` : 14 ampoules (2 guirlandes de balcon), une seule pièce Neon #FFB65C ; aucune PointLight.
- Contenu : 2 balcons de l'étage (planches découpées, consoles, jardinières, neige), bandeau du pignon à encorbellement sur 6 consoles, rives découpées (lambrequin, 2 × 8 dents), 14 abouts de chevrons, petits-bois des baies (4 × 3 carreaux) et de la cuisine, 5 linteaux enneigés, volets à écharpe à l'arrière, écharpes sur les volets de l'étage, 3 jardinières, 2 congères sur la terrasse.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `TrimOf` = "MET_Village_Resto_1".

## `MET_Village_Cafe_Trim`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **826** (budget 900) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **28,00 × 24,00 × 22,00 studs** (7,84 × 6,72 × 6,16 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Cafe_Trim_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Cafe_Trim_Garland_Light` | 96 | Neon | #FFB65C | — |
| `MET_Village_Cafe_Trim_Snow` | 112 | Snow | #F4F7FB | — |
| `MET_Village_Cafe_Trim_WoodLight` | 610 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Pose : même pivot que `MET_Village_Cafe` (boîte `_Anchor` commune 28 × 24 × 22). Rien n'est remplacé.
- `MET_Village_Cafe_Trim_Garland_Light` : 12 ampoules sous les rives du pignon, une seule pièce Neon #FFB65C ; aucune PointLight (la guirlande de la terrasse existe déjà).
- Contenu : 2 auvents de bois au-dessus des vitrines (lambrequin découpé, consoles, neige), petits-bois des vitrines (4 × 3 carreaux), rives découpées du pignon (2 × 6 dents) et épi de faîtage, 10 abouts de chevrons, 2 jardinières, écharpes des volets de l'étage, neige sur les 2 parasols, congère.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `TrimOf` = "MET_Village_Cafe".

## Pose par le code (pour le Lead)

- À l'achat de `TrimResto` / `TrimShops` (le café est dans la famille des boutiques, §2) : cloner le Trim et `PivotTo` le **même CFrame** que le modèle du bâtiment (le restaurant : celui de `MET_Village_Resto_1`, l'étape 2 partage la boîte). Apparition 0,4 s (`AppearSeconds`), comme les étapes.
- La guirlande est **une seule pièce** Neon : « allumée de bas en haut » n'est pas possible sur une pièce unique (limite de 3 MeshParts). Proposition : l'allumer d'un coup après la sortie des détails ; si l'effet « de bas en haut » est voulu, il faut 2 pièces de lumière (4 MeshParts au lieu de 3) : à arbitrer par le Studio Director.
- Vitres éteintes / allumées : gérées par le code sur les `_Glass` du bâtiment ; le Trim n'a aucune vitre (les petits-bois en bois clair sont devant les vitres existantes et restent visibles allumées comme éteintes).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_Resto_Trim", folder = "Village", x = 40, y = 27, z = 32, parts = 4 }`
   - `FinishImport { name = "MET_Village_Cafe_Trim", folder = "Village", x = 28, y = 24, z = 22, parts = 4 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_embellir_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Bois clair texturé (`rough_wood`, déjà envoyé) ; neige et ampoules en couleurs plates ; occlusion non cuite.
- Le restaurant a été modélisé avec sa terrasse (étape 2) : le Trim suppose les deux étapes posées (c'est le cas quand la plaque s'ouvre, après `Resto2`).
