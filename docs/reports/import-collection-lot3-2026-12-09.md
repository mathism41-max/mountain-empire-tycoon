# Import — Collection v6, lot 3 : 12 objets portés et tenus (priorité Noël), 4 kits — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Studio Director, 2026-12-09 (agent Art permanent, DEC-088) : lot 3 de la collection v6, **priorité Noël**, dans l'ordre de l'audit `docs/reports/art-collection-v6-audit-2026-12-09.md` : le maillage de base du lance-boules (**LauncherPine**) et **LtdNoelLauncher** (à livrer avant le 25 décembre), les maillages de base partagés (sac commun des 3 sacs, MittensKnit), les **4 pin's sur un seul maillage**, puis les variantes simples de l'ordre de l'audit : **LauncherGold** et **MittensLeather**. **12 objets, 4 FBX.** LauncherEmber (Mythique) et LauncherAurora (Divin, ailes et pièce `_Aurora`) sont gardés pour le lot 4.

**Méthode des kits (DEC-084)** : chaque FBX est un **kit** (`MET_Collection_<Famille>Kit`) = maillage de base partagé + groupes propres à chaque variante. Le kit est importé une fois ; le script de finition le **clone** en objets de la collection `MET_Collection_<Id>` (rangés à côté de lui dans `ReplicatedStorage.MET_Assets.Collection`), retire les groupes des autres variantes et le repère `_Anchor`, recolore par clé et renomme les pièces. Les objets d'une même famille partagent donc **les mêmes MeshId** : 4 envois Open Cloud pour 12 objets, mémoire partagée sur PS5. Le kit lui-même (attribut `CollectionKit` = true, sans `CollectionId`) n'est pas un objet de la collection : il reste comme source.

**Prêts à attacher à l'avatar** (repères, Attachments sous `Markers`, gardés par les clones) : `Grip` pour le lance-boules (main droite ; attribut `HoldAttach` = "RightGripAttachment"), `BodyBackAttachment` pour les sacs, `LeftGripAttachment` / `RightGripAttachment` pour les moufles (orientation des mains R15), `BodyFrontAttachment` pour les pin's (attribut `BodyAttach` = nom de l'Attachment de l'avatar). Rien n'est soudé : le montage en `Accessory` ou en `Tool` est fait par le code (Lead), comme les couvre-chefs (`StaffOutfits`).

Aucune marque, aucun logo, aucun texte (DEC-050). **Aucune image nouvelle** : motifs des pin's et flocon des moufles en relief, couleurs de la palette ; le bois `WoodLight` (raquettes, piolet) reprend la texture déjà envoyée.

## Fichiers

- Script : `tools/blender/model_collection_lot3.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_collection_lot3.py -- . [--no-render]`
- Source : `assets/blender/collection/collection_lot3.blend`
- Export : `assets/models/collection/launcherkit.fbx` (101 Ko) → `MET_Collection_LauncherKit`
- Export : `assets/models/collection/packkit.fbx` (97 Ko) → `MET_Collection_PackKit`
- Export : `assets/models/collection/mittenskit.fbx` (74 Ko) → `MET_Collection_MittensKit`
- Export : `assets/models/collection/pinkit.fbx` (66 Ko) → `MET_Collection_PinKit`
- Image de contrôle : `assets/models/collection/collection_lot3_sheet.png`
- Image de contrôle : `assets/models/collection/collection_lot3_porte.png`
- Finition Studio : `tools/blender/finish_collection_lot3_studio.luau` (généré, non exécuté)

## `MET_Collection_LauncherKit`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1756** (budget 2400) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **0,85 × 1,69 × 3,27 studs** (0,24 × 0,47 × 0,92 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_LauncherKit_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_LauncherKit_Forged` | 552 | Metal | #2A2D33 | — |
| `MET_Collection_LauncherKit_GemViolet` | 128 | Neon | #9650C8 | — |
| `MET_Collection_LauncherKit_Iron` | 292 | Metal | #2A2D33 | — |
| `MET_Collection_LauncherKit_Noel_Crystal` | 48 | Ice | #BFE9FF | — |
| `MET_Collection_LauncherKit_Noel_Fabric` | 244 | Fabric | #C8282E | — |
| `MET_Collection_LauncherKit_Noel_Holly` | 180 | SmoothPlastic | #1F5A32 | — |
| `MET_Collection_LauncherKit_Pine` | 304 | Wood | #C99A5B | — |

Pièces nommées pour le code :
- **Kit, pas un objet de la collection** : le script de finition en tire `LauncherPine`, `LauncherGold` et `LtdNoelLauncher` (clones : mêmes MeshId). Base commune (sans groupe) : corps en pin `Pine` (canon, tromblon, boîtier, crosse, poignée pistolet, garde et poignée avant), mécanique `Iron` (ressort, tige, âme du tromblon, guidon, pontet, détente, plaque de couche, chape), fer forgé `Forged` (lèvre, 3 bagues, 2 médaillons, 6 volutes), pierre `GemViolet` (Neon, une de chaque côté).
- Groupe `Noel` (gardé seulement par `LtdNoelLauncher`) : 3 feuilles de houx `Holly`, 3 baies et un nœud à 2 pans de ruban rouge `Fabric`, **étoile de cristal** `Crystal` dressée sur le canon (transparence 0,25).
- Repères : `Grip` (milieu de la poignée pistolet, regard vers la bouche) = point de la main droite (`RightGripAttachment`) ; `SupportGrip` (poignée avant, main gauche) ; `Muzzle` (sortie des boules, regard vers l'avant).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,01 ; 0,40 ; 0,37) | LookVector (0 ; 0 ; -1) |
| `SupportGrip` | (0,01 ; 0,48 ; -0,81) | LookVector (0 ; 0 ; -1) |
| `Muzzle` | (0,01 ; 1,05 ; -1,68) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionKit` = true.

## `MET_Collection_PackKit`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1650** (budget 3200) |
| MeshParts | 10 |
| Size dans Studio (X × Y × Z) | **2,20 × 2,43 × 2,43 studs** (0,62 × 0,68 × 0,68 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_PackKit_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_PackKit_Brass` | 168 | Metal | #B08D57 | — |
| `MET_Collection_PackKit_Canvas` | 136 | Fabric | #8C7B57 | — |
| `MET_Collection_PackKit_IceAxe_Steel` | 62 | Metal | #8E959C | — |
| `MET_Collection_PackKit_IceAxe_WoodLight` | 20 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Collection_PackKit_LeatherDark` | 368 | Leather | #3E2C22 | — |
| `MET_Collection_PackKit_Light` | 12 | Neon | #FFB65C | — |
| `MET_Collection_PackKit_Rope_Rope` | 364 | Fabric | #9C8560 | — |
| `MET_Collection_PackKit_Snowshoes_Rope` | 176 | Fabric | #9C8560 | — |
| `MET_Collection_PackKit_Snowshoes_WoodLight` | 336 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- **Kit, pas un objet de la collection** : la finition en tire `PackGuide`, `PackSnowshoe` et `PackIceAxe` (clones : le sac commun garde les mêmes MeshId). Sac commun (sans groupe) : corps de toile `Canvas`, fond, rabat, sangles, bretelles et passant de piolet en cuir `LeatherDark`, boucles et **lanterne de laiton** `Brass` à verre ambre `Light` (Neon, aucune PointLight : signature Épique « fer et lueur chaude »).
- Groupes : `Rope` (corde de chanvre lovée sur le rabat, 2 liens, un brin qui pend ; `PackGuide`), `Snowshoes` (2 raquettes cintrées en frêne `WoodLight`, laçage de cuir cru et sangles `Rope` ; `PackSnowshoe`), `IceAxe` (manche de frêne `WoodLight`, tête, pique et virole d'acier `Steel` ; `PackIceAxe`).
- Repère `BodyBackAttachment` : milieu du dos du torse R15 (bretelles à 1,0 stud devant, par-dessus les épaules). Orientation neutre (regard −Z Roblox), comme le bâton de guide.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `BodyBackAttachment` | (0,06 ; 1,10 ; -0,12) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionKit` = true.

## `MET_Collection_MittensKit`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1464** (budget 2000) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **4,69 × 1,44 × 1,76 studs** (1,31 × 0,40 × 0,49 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_MittensKit_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_MittensKit_LeftFur_Fur` | 192 | Fabric | #D8CBB0 | — |
| `MET_Collection_MittensKit_LeftKnit_FabricCream` | 300 | Fabric | #EDE3CF | — |
| `MET_Collection_MittensKit_Left_WoolRed` | 236 | Fabric | #B3262E | — |
| `MET_Collection_MittensKit_RightFur_Fur` | 192 | Fabric | #D8CBB0 | — |
| `MET_Collection_MittensKit_RightKnit_FabricCream` | 300 | Fabric | #EDE3CF | — |
| `MET_Collection_MittensKit_Right_WoolRed` | 236 | Fabric | #B3262E | — |

Pièces nommées pour le code :
- **Kit, pas un objet de la collection** : la finition en tire `MittensKnit` et `MittensLeather`. Coques communes : groupes `Left` et `Right` (moufle et pouce, clé `WoolRed`, recolorée en cuir fauve `LeatherTan` pour MittensLeather).
- Groupes `LeftKnit` / `RightKnit` : poignet côtelé et **flocon en relief** crème `FabricCream` sur le dos de la main (aucune image) ; `LeftFur` / `RightFur` : revers de fourrure `Fur`.
- Paire posée comme sur un avatar R15 debout (mains à ±1,5 stud). Repères `RightGripAttachment` et `LeftGripAttachment` : **même position et même orientation que les Attachments des mains R15** (0,15 stud sous le centre de la main, rotation −90° autour de X) : un `Accessory` par main (`Handle` = la coque) se pose seul.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `RightGripAttachment` | (1,50 ; 0,45 ; 0,00) | — |
| `LeftGripAttachment` | (-1,50 ; 0,45 ; 0,00) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionKit` = true.

## `MET_Collection_PinKit`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **738** (budget 1600) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **0,50 × 0,51 × 0,11 studs** (0,14 × 0,14 × 0,03 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_PinKit_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_PinKit_Chairlift_PaintFir` | 48 | Wood | #3C6B4E | — |
| `MET_Collection_PinKit_Chairlift_Pewter` | 36 | Metal | #8F8B82 | — |
| `MET_Collection_PinKit_Chairlift_White` | 24 | SmoothPlastic | #F2F2EE | — |
| `MET_Collection_PinKit_Chamois_Hide` | 80 | SmoothPlastic | #7A5232 | — |
| `MET_Collection_PinKit_Chamois_InkDark` | 40 | SmoothPlastic | #2A2420 | — |
| `MET_Collection_PinKit_Edelweiss_White` | 136 | SmoothPlastic | #F2F2EE | — |
| `MET_Collection_PinKit_Edelweiss_Yellow` | 48 | SmoothPlastic | #F2C230 | — |
| `MET_Collection_PinKit_EnamelNight` | 14 | SmoothPlastic | #1B2A4E | — |
| `MET_Collection_PinKit_Flake_White` | 180 | SmoothPlastic | #F2F2EE | — |
| `MET_Collection_PinKit_Pewter` | 124 | Metal | #8F8B82 | — |

Pièces nommées pour le code :
- **Kit, pas un objet de la collection** : un seul pin's (plaque et sertissure en étain `Pewter`, d'un seul tour, émail `EnamelNight`) ; la finition en tire les 4 pin's et recolore l'émail. **Aucune image** : motifs en relief (0,024 à 0,034 stud) aux couleurs de la palette.
- Groupes : `Flake` (flocon `White`) ; `Chamois` (chamois de profil `Hide`, cornes en crochet et museau `InkDark`) ; `Chairlift` (sommet enneigé `White`, câble et suspente `Pewter`, siège du télésiège d'Émile vert sapin `PaintFir`, sans marque) ; `Edelweiss` (9 pétales sur 2 rangs `White`, cœur `Yellow`).
- Repères : `BodyFrontAttachment` (à 0,5 stud vers +X et 0,35 sous le pin's : posé sur l'Attachment du torse R15, le pin's tombe **à gauche de la poitrine**, 0,35 stud au-dessus du centre) ; `PinBack` (centre du dos, pour un sac ou un autre support).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `BodyFrontAttachment` | (0,50 ; -0,09 ; 0,05) | LookVector (0 ; 0 ; -1) |
| `PinBack` | (0,00 ; 0,26 ; 0,05) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionKit` = true.

## Objets de la collection tirés des kits (mesurés sur les FBX relus)

| Objet (Model) | Id | Rareté | Emplacement | Kit | Triangles / budget | MeshParts | Size des MeshParts X × Y × Z (studs) | Prestige proposé (S/D/L/P/M/Son) |
|---|---|---|---|---|---|---|---|---|
| `MET_Collection_LauncherPine` | `LauncherPine` | Epic | `Hold` | `MET_Collection_LauncherKit` | 1276 / 2000 | 4 | 0,82 × 1,45 × 3,27 | 3/3/2/0/0/1 = 9 |
| `MET_Collection_LauncherGold` | `LauncherGold` | Legendary | `Hold` | `MET_Collection_LauncherKit` | 1276 / 2000 | 4 | 0,82 × 1,45 × 3,27 | 3/4/2/2/1/0 = 12 |
| `MET_Collection_LtdNoelLauncher` | `LtdNoelLauncher` | Limited | `Hold` | `MET_Collection_LauncherKit` | 1748 / 2000 | 7 | 0,85 × 1,69 × 3,27 | 3/4/3/2/3/1 = 16 |
| `MET_Collection_PackGuide` | `PackGuide` | Epic | `Back` | `MET_Collection_PackKit` | 1048 / 2000 | 5 | 2,03 × 2,43 × 2,42 | 3/3/2/0/0/0 = 8 |
| `MET_Collection_PackSnowshoe` | `PackSnowshoe` | Epic | `Back` | `MET_Collection_PackKit` | 1196 / 2000 | 6 | 2,20 × 2,19 × 2,42 | 3/3/2/0/0/0 = 8 |
| `MET_Collection_PackIceAxe` | `PackIceAxe` | Epic | `Back` | `MET_Collection_PackKit` | 766 / 2000 | 6 | 2,08 × 2,23 × 2,43 | 3/3/2/0/0/0 = 8 |
| `MET_Collection_MittensKnit` | `MittensKnit` | Rare | `Hands` | `MET_Collection_MittensKit` | 1072 / 1200 | 4 | 4,39 × 1,44 × 1,58 | 2/2/0/0/0/0 = 4 |
| `MET_Collection_MittensLeather` | `MittensLeather` | Rare | `Hands` | `MET_Collection_MittensKit` | 856 / 1200 | 4 | 4,69 × 1,37 × 1,76 | 2/3/0/0/0/0 = 5 |
| `MET_Collection_PinFlake` | `PinFlake` | Common | `Badge` | `MET_Collection_PinKit` | 318 / 600 | 3 | 0,50 × 0,50 × 0,08 | 1/1/0/0/0/0 = 2 |
| `MET_Collection_PinChamois` | `PinChamois` | Common | `Badge` | `MET_Collection_PinKit` | 258 / 600 | 4 | 0,50 × 0,50 × 0,09 | 1/1/0/0/0/0 = 2 |
| `MET_Collection_PinChairlift` | `PinChairlift` | Common | `Badge` | `MET_Collection_PinKit` | 246 / 600 | 5 | 0,50 × 0,50 × 0,09 | 1/1/0/0/0/0 = 2 |
| `MET_Collection_PinEdelweiss` | `PinEdelweiss` | Common | `Badge` | `MET_Collection_PinKit` | 322 / 600 | 4 | 0,50 × 0,50 × 0,11 | 1/1/0/0/0/0 = 2 |

Total des 12 objets : **10382 triangles** (les clones partagent les maillages : la mémoire réelle est celle des 4 kits, **5608 triangles**). Budgets : accessoire ≤ 2 000 (§23), visé < 600 pour les petits objets ; pin's ≤ 600, moufles ≤ 1 200 la paire.

Size des MeshParts = boîte des pièces visibles gardées (FBX relu), **sans** la Part `Markers` (0,2 stud au pivot) ni `_Anchor` (retiré des clones). Le pivot des clones est celui du kit (au sol, au centre de la boîte du kit).

Pièces de chaque objet (nom après la finition, triangles) :

- `MET_Collection_LauncherPine` : `Forged` 552, `GemViolet` 128, `Iron` 292, `Pine` 304. Rôle : lance-boules en pin (Épique) : pin verni, ressort et volutes de fer forgé, **pierre violette** (Neon).
- `MET_Collection_LauncherGold` : `Brass` 552, `Gold` 304, `GoldDark` 292, `GoldLight` 128. Rôle : lance-boules doré (Légendaire) : corps d'or, volutes de laiton, mécanique d'or sombre, **cœur `GoldLight`** (il respire : M 1), scintillement `Glint`.
- `MET_Collection_LtdNoelLauncher` : `Crystal` 128, `Iris` 552, `Iron` 292, `NightIron` 304, `Noel_Crystal` 48, `Noel_Fabric` 244, `Noel_Holly` 180. Rôle : lance-boules de la nuit de Noël (Limited) : **fer noirci irisé** (`NightIron`, Reflectance 0,25), lisérés `Iris` (teinte qui glisse, code), pierres et **étoile de cristal**, houx, baies et nœud rouges.
- `MET_Collection_PackGuide` : `Brass` 168, `Canvas` 136, `LeatherDark` 368, `Light` 12, `Rope_Rope` 364. Rôle : sac de guide : toile et cuir, boucles de laiton, lanterne ambre, **corde lovée** sur le rabat.
- `MET_Collection_PackSnowshoe` : `Brass` 168, `Canvas` 136, `LeatherDark` 368, `Light` 12, `Snowshoes_Rope` 176, `Snowshoes_WoodLight` 336. Rôle : sac aux raquettes : sac commun + **2 raquettes cintrées** à laçage de cuir cru sanglées à l'arrière.
- `MET_Collection_PackIceAxe` : `Brass` 168, `Canvas` 136, `IceAxe_Steel` 62, `IceAxe_WoodLight` 20, `LeatherDark` 368, `Light` 12. Rôle : sac au piolet : sac commun + **piolet de bois** (manche de frêne, tête d'acier) en travers, dans son passant.
- `MET_Collection_MittensKnit` : `LeftKnit_FabricCream` 300, `Left_WoolRed` 236, `RightKnit_FabricCream` 300, `Right_WoolRed` 236. Rôle : moufles à flocon : laine rouge, poignet côtelé crème, **flocon en relief** sur le dos de chaque main.
- `MET_Collection_MittensLeather` : `LeftFur_Fur` 192, `Left_LeatherTan` 236, `RightFur_Fur` 192, `Right_LeatherTan` 236. Rôle : moufles de cuir fourrées : coques de cuir fauve, **revers de fourrure** crème.
- `MET_Collection_PinFlake` : `EnamelNight` 14, `Flake_White` 180, `Pewter` 124. Rôle : pin's flocon : émail bleu nuit, flocon blanc.
- `MET_Collection_PinChamois` : `Chamois_Hide` 80, `Chamois_InkDark` 40, `Cream` 14, `Pewter` 124. Rôle : pin's chamois : émail crème, chamois brun aux cornes noires.
- `MET_Collection_PinChairlift` : `Chairlift_PaintFir` 48, `Chairlift_Pewter` 36, `Chairlift_White` 24, `EnamelSky` 14, `Pewter` 124. Rôle : pin's du télésiège d'Émile : émail bleu ciel, sommet, câble, siège vert sapin.
- `MET_Collection_PinEdelweiss` : `Edelweiss_White` 136, `Edelweiss_Yellow` 48, `EnamelFir` 14, `Pewter` 124. Rôle : pin's edelweiss : émail vert sapin, fleur blanche à cœur jaune.

## Clés et matières

Clés du lot (couleur et matière posées par la finition : table `EXTRA` pour les kits, table `VARIANTS` pour les recolorations) :

| Clé | Couleur | Matière | Usage |
|---|---|---|---|
| `Pine` | #C99A5B | Wood | pin clair verni : corps du lance-boules en pin (Epique) |
| `Forged` | #2A2D33 | Metal | fer forge des volutes, bagues et levre (meme couleur que Iron, piece a part pour les variantes) |
| `GemViolet` | #9650C8 | Neon | pierre violette du lance-boules en pin (lueur Epique) |
| `GoldDark` | #B8862B | Metal | or sombre : mecanique du lance-boules dore (ressort, pontet) |
| `Holly` | #1F5A32 | SmoothPlastic | feuilles de houx (Noel) |
| `Canvas` | #8C7B57 | Fabric | toile de sac kaki chaud |
| `WoolRed` | #B3262E | Fabric | laine rouge tricotee des moufles |
| `LeatherTan` | #8A5A36 | Leather | cuir fauve des moufles fourrees |
| `Pewter` | #8F8B82 | Metal | etain mat des pin's (Commun : rien qui brille) |
| `EnamelNight` | #1B2A4E | SmoothPlastic | email bleu nuit (pin's flocon) |
| `EnamelSky` | #7FB2DA | SmoothPlastic | email bleu ciel (pin's du telesiege) |
| `EnamelFir` | #2F5A3E | SmoothPlastic | email vert sapin (pin's edelweiss) |
| `Hide` | #7A5232 | SmoothPlastic | robe brune du chamois (pin's) |
| `InkDark` | #2A2420 | SmoothPlastic | cornes noires du chamois (pin's) |

Reprises : `Gold`, `Brass`, `GoldLight`, `NightIron` (Reflectance 0,25), `Iris`, `Crystal` (transparence 0,25), `LeatherDark`, `Fur`, `Rope`, `Cream`, `Iron`, `Steel`, `Fabric`, `FabricCream`, `White`, `Yellow`, `PaintFir`, `Light`, `WoodLight` (SurfaceAppearance déjà envoyée).

## Repères de port et montage

Repères de port (Attachments ; position dans le repère du pivot, axes Roblox, studs) :

| Kit | Repère | Rôle | Montage proposé (Lead) |
|---|---|---|---|
| `LauncherKit` | `Grip` (0,01 ; 0,40 ; 0,37) | milieu de la poignée pistolet ; LookVector = vers la bouche, UpVector = haut | `Tool` : `Handle` = pièce `_Pine` (ou `_Gold`, `_NightIron`), `Tool.Grip` = CFrame du repère dans le repère du Handle (la main droite R15 tient la poignée, le canon part dans l'axe de l'avant-bras) ; ou soudure à `RightGripAttachment` (même règle) |
| `LauncherKit` | `SupportGrip` (0,01 ; 0,48 ; -0,81) | poignée avant | main gauche (animation ou IK), facultatif |
| `LauncherKit` | `Muzzle` (0,01 ; 1,05 ; -1,68) | sortie des boules, regard vers l'avant | départ des boules et des effets (code) |
| `PackKit` | `BodyBackAttachment` (0,06 ; 1,10 ; -0,12) | milieu du dos du torse R15, orientation neutre | `Accessory` : `Handle` = `_Canvas`, autres pièces soudées, Attachment du même nom recopié sur le Handle |
| `MittensKit` | `RightGripAttachment` (1,50 ; 0,45 ; 0,00) | 0,15 stud sous le centre de la main R15, rotation −90° autour de X (comme les mains R15) | 2 `Accessory` (un par main) : `Handle` = coque `_Right_WoolRed` / `_Left_WoolRed` (ou `_LeatherTan`), poignet ou revers soudé |
| `MittensKit` | `LeftGripAttachment` (-1,50 ; 0,45 ; 0,00) | 0,15 stud sous le centre de la main R15, rotation −90° autour de X (comme les mains R15) | 2 `Accessory` (un par main) : `Handle` = coque `_Right_WoolRed` / `_Left_WoolRed` (ou `_LeatherTan`), poignet ou revers soudé |
| `PinKit` | `BodyFrontAttachment` (0,50 ; -0,09 ; 0,05) | décalé : le pin's tombe à gauche de la poitrine (−X Roblox), 0,35 au-dessus du centre | `Accessory` : `Handle` = `_Pewter`, émail et motif soudés |
| `PinKit` | `PinBack` (0,00 ; 0,26 ; 0,05) | centre du dos du pin's | pose sur un sac ou un autre support |

Contrôle dans Blender : planche `collection_lot3_porte.png` = 3 avatars R15 « bloc » (5,2 studs, bras levés en avant comme l'animation de l'outil) équipés **aux repères** de cette fiche : poignée dans la main droite, moufles sur les mains, pin's à gauche de la poitrine, sacs au dos. Avatars Rthro ou à proportions différentes : les accessoires rigides ne se redimensionnent pas seuls (limite connue, comme les couvre-chefs).

## Signatures et suite

Signatures (Art Bible §55) : `LauncherGold` a un repère `Glint` (Part séparée `Glint`, scintillement validé DEC-097 point 8) et un cœur `GoldLight` qui peut respirer (Transparency, script commun) ; `LtdNoelLauncher` a un repère `Glint` sur l'étoile de cristal et des lisérés `Iris` dont la teinte glisse (même script que le traîneau de Noël, lot 2) ; grelots et « poc » de bois : sons proposés à ui-ux et au son. Épique et en dessous : aucune particule, aucun mouvement. Aucune PointLight (DEC-082) : la lanterne des sacs et la pierre violette sont en Neon.

Pour le lot 4 : `LauncherEmber` = variante du même kit (recoloration laque rouge + lisérés `Ember`, aucun nouvel envoi) ; `LauncherAurora` demande des pièces en plus (ailes, auréole, pièce `_Aurora`) : nouveau groupe dans le kit, donc un nouvel envoi du kit ou un petit FBX d'ornements.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Collection`) :
   - `FinishImport { name = "MET_Collection_LauncherKit", folder = "Collection", x = 0.85, y = 1.69, z = 3.27, parts = 8 }`
   - `FinishImport { name = "MET_Collection_PackKit", folder = "Collection", x = 2.2, y = 2.43, z = 2.43, parts = 10 }`
   - `FinishImport { name = "MET_Collection_MittensKit", folder = "Collection", x = 4.69, y = 1.44, z = 1.76, parts = 7 }`
   - `FinishImport { name = "MET_Collection_PinKit", folder = "Collection", x = 0.5, y = 0.51, z = 0.11, parts = 11 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_collection_lot3_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Pine`, `Forged`, `GemViolet`, `Gold`, `GoldDark`, `Brass`, `GoldLight`, `NightIron`, `Iris`, `Crystal`, `Holly`, `Canvas`, `LeatherDark`, `WoolRed`, `LeatherTan`, `Fur`, `Pewter`, `EnamelNight`, `EnamelSky`, `EnamelFir`, `Hide`, `InkDark` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; aucune capture Studio (qualité haute et basse, éclairage Realistic, à faire à l'import, DEC-025). Statut : **exécuté localement** (généré, exporté, FBX relus, planches rendues dans Blender).
- **Bloc de variantes de la finition non exécuté dans Studio** : il clone les kits finis et renomme les pièces ; à contrôler à l'import sur un kit (sortie `[MET] <objet> : n MeshParts gardées, n retirées`, nombre de MeshParts par objet égal à la fiche). `FinishImport` mesure le **kit** (toutes les pièces) ; les tailles des objets sont données à titre de contrôle.
- **Orientation des Attachments des mains** (moufles) : reprise des Attachments `RightGripAttachment` / `LeftGripAttachment` des mains R15 (0,15 stud sous le centre, −90° autour de X), de mémoire de l'API Roblox, **non vérifiée** dans Studio : à comparer avec l'avatar de test avant le montage en Accessory.
- Les moufles sont taillées pour les mains « bloc » R15 (1 × 0,3 × 1) : section intérieure ≥ 1 × 1, donc grosses moufles de dessin animé, qui dépassent de 0,45 stud sous la main (les doigts) ; poignet ouvert (le bras y entre). Sur un avatar Rthro aux mains fines, elles flottent autour de la main. Pas de déformation (accessoires rigides).
- Les sacs sont taillés pour le torse R15 (2 × 1,6 × 1) : bretelles à 1,0 stud devant le dos ; sur un torse plus épais, elles entrent dans le torse.
- Lance-boules : la planche 182g montre un Épique **violet** ; la spécification (§16.5.6) et le nom (« en pin ») demandent **bois de pin, fer forgé, pierre violette** : l'Art a suivi la spécification. À trancher par le créateur si la planche doit primer (recoloration seule, sans nouvel envoi).
- Pin's de 0,5 stud : lisible de près (vue très rapprochée de la planche), simple tache de couleur à 20 studs. Le chamois et le télésiège sont des silhouettes simplifiées (relief plat), pas des gravures fines.
- Kit des sacs : la boîte d'import (`FinishImport`) contient les raquettes et le piolet ; le pivot des 3 sacs est donc le même (centre du kit), pas le centre de chaque sac : le repère `BodyBackAttachment` est juste pour les trois.

## Choix du créateur (2026-12-09)
- **LauncherPine est violet**, comme sur la planche 182g : le violet est la couleur de l'Épique.
- Le corps (clé `Pine`) devient `Violet` 7B3FB0 en SmoothPlastic, et la pierre (clé `GemViolet`) devient `VioletLight` D2A8FF en Neon.
- C'est une simple recoloration dans le script de finition, sans nouvel envoi. La planche Blender montre encore l'ancienne couleur bois.
