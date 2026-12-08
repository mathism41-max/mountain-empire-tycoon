# Import — Grand sapin illuminé du village (`MET_Village_Tree`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Tree`, grand sapin à guirlandes, 12 × 12 × 30 studs, 2 500 triangles) et §3.1 plaque 12 (« Guirlandes qui s'allument de bas en haut, étoile au sommet »). Position `V_Tree` (−12 ; −206), cran 0.

Contenu : socle octogonal de pierre (banc), tronc, 9 étages de branches enneigées, 90 ampoules en spirale réparties en 5 groupes du bas vers le haut, 22 boules rouges et or, étoile à 5 branches, 5 paquets au pied. La planche montre le sapin éteint et allumé.

## Fichiers

- Script : `tools/blender/model_village_tree.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_tree.py -- . [--no-render]`
- Source : `assets/blender/village/tree.blend`
- Export : `assets/models/village/tree.fbx` (155 Ko) → `MET_Village_Tree`
- Image de contrôle : `assets/models/village/tree_sheet.png`
- Finition Studio : `tools/blender/finish_village_tree_studio.luau` (généré, non exécuté)

## `MET_Village_Tree`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2466** (budget 2500) |
| MeshParts | 19 |
| Size dans Studio (X × Y × Z) | **12,00 × 30,00 × 12,00 studs** (3,36 × 8,40 × 3,36 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Tree_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Tree_Bark` | 28 | Wood | #4A3222 | — |
| `MET_Village_Tree_Concrete` | 28 | Concrete | #9A9A96 | — |
| `MET_Village_Tree_Cream` | 12 | SmoothPlastic | #E6DCC3 | — |
| `MET_Village_Tree_FabricBlue` | 12 | Fabric | #2F6FD6 | — |
| `MET_Village_Tree_Fir` | 212 | Grass | #1F3B2D | — |
| `MET_Village_Tree_Garland1_Light` | 216 | Neon | #FFB65C | — |
| `MET_Village_Tree_Garland2_Light` | 216 | Neon | #FFB65C | — |
| `MET_Village_Tree_Garland3_Light` | 216 | Neon | #FFB65C | — |
| `MET_Village_Tree_Garland4_Light` | 216 | Neon | #FFB65C | — |
| `MET_Village_Tree_Garland5_Light` | 216 | Neon | #FFB65C | — |
| `MET_Village_Tree_Iron` | 20 | Metal | #2A2D33 | — |
| `MET_Village_Tree_PaintFir` | 12 | Wood | #3C6B4E | — |
| `MET_Village_Tree_Red` | 268 | SmoothPlastic | #C8282E | — |
| `MET_Village_Tree_Snow` | 380 | Snow | #F4F7FB | — |
| `MET_Village_Tree_Star_Light` | 62 | Neon | #FFB65C | — |
| `MET_Village_Tree_Stone` | 28 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Tree_White` | 48 | SmoothPlastic | #F2F2EE | — |
| `MET_Village_Tree_Yellow` | 268 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- Ampoules en 5 MeshParts du bas vers le haut : `MET_Village_Tree_Garland1_Light` … `_Garland5_Light` (18 ampoules chacune, Neon #FFB65C). **Effet d'achat** : les allumer l'une après l'autre (0,3 s d'écart), puis `MET_Village_Tree_Star_Light` ; avant l'achat, le code peut les passer en SmoothPlastic sombre (sapin « éteint »). Attribut `Lit` à tenir par le code.
- Repères `Garland_1` à `Garland_5` (axe du sapin, au milieu de chaque groupe) et `Star` : PointLight chaudes (2 ou 3 au plus, budget de lumières du village §10).
- Boules rouges et or, paquets au pied : décor fixe. Le socle octogonal sert de banc (collision).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Garland_1` | (0,00 ; 5,06 ; 0,00) | — |
| `Garland_2` | (0,00 ; 9,58 ; 0,00) | — |
| `Garland_3` | (0,00 ; 14,10 ; 0,00) | — |
| `Garland_4` | (0,00 ; 18,62 ; 0,00) | — |
| `Garland_5` | (0,00 ; 23,14 ; 0,00) | — |
| `Star` | (0,00 ; 28,60 ; 0,00) | — |

Collisions : dossier `Colliders`, 3 Parts invisibles (Base, Base45, Trunk) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Lit` = false.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_Tree", folder = "Village", x = 12, y = 30, z = 12, parts = 19 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_tree_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates (aiguilles en matière Grass de la palette `Fir`) ; occlusion ambiante non cuite.
- Silhouette en cônes étoilés (comme les sapins du kit) : pas de branches détaillées une à une.
