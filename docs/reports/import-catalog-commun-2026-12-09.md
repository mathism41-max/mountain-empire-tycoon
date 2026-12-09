# Import — Catalogue : bases et premiers objets Commun — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Studio Director (agent Art permanent, DEC-088) : objets de base du catalogue s'ils sont des modèles, puis premiers objets cosmétiques, **Commun d'abord**. Source : `docs/reports/art-catalogue-cosmetiques-2026-12-09.md` (proposition ; identifiants non gelés, à valider par le game-economy-designer et le Lead).

**Bases du catalogue** (§5 de la proposition) : `PlayerSkis` = `MET_Skis_Emile` (fiche `import-skis-emile-2026-12-09.md`) ; `PisteSign` = `MET_Sign_Piste_*` et `StartGate` = `MET_KitSlope_StartGate_A` (déjà modélisés) ; `PlayerOutfit` n'est pas un modèle (tenue du joueur) ; `SkiTrail` et `PartyFire` sont des effets : leurs images de particules sont livrées ici.

## Fichiers

- Script : `tools/blender/model_catalog_commun.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_catalog_commun.py -- . [--no-render]`
- Source : `assets/blender/catalog/catalog_commun.blend`
- Export : `assets/models/catalog/decor_firsmall_ribbon.fbx` (59 Ko) → `MET_Decor_FirSmall_Ribbon`
- Export : `assets/models/catalog/decor_snowman_knit.fbx` (93 Ko) → `MET_Decor_Snowman_Knit`
- Export : `assets/models/catalog/acc_beaniepompom.fbx` (36 Ko) → `MET_Acc_BeaniePompom`
- Export : `assets/models/catalog/acc_scarfstripe.fbx` (33 Ko) → `MET_Acc_ScarfStripe`
- Export : `assets/models/catalog/decor_flagcloth_a.fbx` (21 Ko) → `MET_Decor_FlagCloth_A`
- Image de contrôle : `assets/models/catalog/catalog_commun_sheet.png`
- Image de contrôle : `assets/models/catalog/catalog_commun_drapeaux.png`
- Finition Studio : `tools/blender/finish_catalog_commun_studio.luau` (généré, non exécuté)

## `MET_Decor_FirSmall_Ribbon`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **782** (budget 1100) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **5,77 × 10,96 × 6,01 studs** (1,62 × 3,07 × 1,68 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Decor_FirSmall_Ribbon_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Decor_FirSmall_Ribbon_Bark` | 28 | Wood | #4A3222 | — |
| `MET_Decor_FirSmall_Ribbon_Fabric` | 504 | Fabric | #C8282E | — |
| `MET_Decor_FirSmall_Ribbon_Fir` | 88 | Grass | #1F3B2D | — |
| `MET_Decor_FirSmall_Ribbon_Snow` | 154 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Même sapin que `MET_Tree_Fir_S` (mêmes paramètres) + 6 nœuds de ruban rouge (clé `Fabric`) sur les 3 étages du bas. Même emprise que la base `FirSmall`.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Decor_Snowman_Knit`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1538** (budget 1800) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **5,24 × 6,37 × 3,00 studs** (1,47 × 1,78 × 0,84 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Decor_Snowman_Knit_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Decor_Snowman_Knit_Bark` | 44 | Wood | #4A3222 | — |
| `MET_Decor_Snowman_Knit_Fabric` | 356 | Fabric | #C8282E | — |
| `MET_Decor_Snowman_Knit_FabricCream` | 336 | Fabric | #EDE3CF | — |
| `MET_Decor_Snowman_Knit_Iron` | 180 | Metal | #2A2D33 | — |
| `MET_Decor_Snowman_Knit_Orange` | 14 | SmoothPlastic | #E8772E | — |
| `MET_Decor_Snowman_Knit_Rope` | 28 | Fabric | #9C8560 | — |
| `MET_Decor_Snowman_Knit_Snow` | 536 | Snow | #F4F7FB | — |
| `MET_Decor_Snowman_Knit_Straw` | 36 | Fabric | #C9A45E | — |

Pièces nommées pour le code :
- Même corps que `MET_Decor_Snowman_A` (sphères, carotte, yeux, boutons, bras) ; bonnet tricoté rouge à revers et pompon crème, écharpe rayée rouge et crème à deux pans frangés, balai de paille contre le bras droit. Même emprise que la base `Snowman` (le balai déborde de 0,9 stud).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Acc_BeaniePompom`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **528** (budget 700) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **1,53 × 1,29 × 1,53 studs** (0,43 × 0,36 × 0,43 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Acc_BeaniePompom_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Acc_BeaniePompom_Fabric` | 380 | Fabric | #C8282E | — |
| `MET_Acc_BeaniePompom_FabricCream` | 140 | Fabric | #EDE3CF | — |

Pièces nommées pour le code :
- Bonnet rouge à revers côtelé, rayure et pompon crème (catalogue `BeaniePompom`). Accessoire rigide : `Handle` = `MET_Acc_BeaniePompom_Fabric`, autres pièces soudées ; Attachment `HatAttachment` au repère du même nom (haut d'une tête R15 de 1,2 stud).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `HatAttachment` | (0,00 ; 0,55 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Acc_ScarfStripe`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **354** (budget 600) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **1,66 × 0,45 × 1,78 studs** (0,46 × 0,13 × 0,50 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Acc_ScarfStripe_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Acc_ScarfStripe_FabricCream` | 169 | Fabric | #EDE3CF | — |
| `MET_Acc_ScarfStripe_FabricFir` | 177 | Fabric | #2F5D43 | — |

Pièces nommées pour le code :
- Écharpe rayée crème et vert sapin, un pan frangé devant (catalogue `ScarfStripe`). Accessoire rigide : Attachment `NeckAttachment` au repère du même nom (base du cou, R15).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `NeckAttachment` | (0,00 ; 0,35 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Decor_FlagCloth_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **92** (budget 200) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **6,43 × 22,57 × 1,79 studs** (1,80 × 6,32 × 0,50 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Decor_FlagCloth_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Decor_FlagCloth_A_FlagCloth` | 84 | Fabric | #C8282E | — |

Pièces nommées pour le code :
- Toile seule, à la place exacte de la toile du mât `MET_Decor_FlagPole_A` ; boîte `_Anchor` = boîte du mât entier : après `FinishImport`, `toile:PivotTo(mat:GetPivot())` la pose juste. Cacher alors les pièces `_Fabric` et `_White` du mât. Une variante = une image en `ColorMap` sur `_FlagCloth` (UV dédiées : u le long de la toile, v en hauteur).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Objet du catalogue | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |
|---|---|---|---|---|
| `MET_Decor_FirSmall_Ribbon` | `FirRibbon` (Commun, Decor) : petit sapin enrubanné | 5,77 × 10,96 × 6,01 | 782 / 1100 | 5 |
| `MET_Decor_Snowman_Knit` | `SnowmanScarf` (Commun, Decor) : bonhomme tricoté | 5,24 × 6,37 × 3,00 | 1538 / 1800 | 9 |
| `MET_Acc_BeaniePompom` | `BeaniePompom` (Commun, Outfit) : bonnet à pompon | 1,53 × 1,29 × 1,53 | 528 / 700 | 3 |
| `MET_Acc_ScarfStripe` | `ScarfStripe` (Commun, Outfit) : écharpe rayée | 1,66 × 0,45 × 1,78 | 354 / 600 | 3 |
| `MET_Decor_FlagCloth_A` | toile des drapeaux `FlagFir`, `FlagSnowflake`, `FlagMountain` (Commun, Sign) | 6,43 × 22,57 × 1,79 | 92 / 200 | 2 |

## Images

Images (**à envoyer**, une fois chacune, type Image ; dessinées par le script, aucune ressource extérieure) :

| Objet | Image | Contenu |
|---|---|---|
| `FlagFir` | `assets/textures/catalog/MET_Flag_Fir.png` (600 × 400) | toile, `ColorMap` de `MET_Decor_FlagCloth_A_FlagCloth` |
| `FlagSnowflake` | `assets/textures/catalog/MET_Flag_Snowflake.png` (600 × 400) | toile, `ColorMap` de `MET_Decor_FlagCloth_A_FlagCloth` |
| `FlagMountain` | `assets/textures/catalog/MET_Flag_Mountain.png` (600 × 400) | toile, `ColorMap` de `MET_Decor_FlagCloth_A_FlagCloth` |
| `SkiTrail (base)` | `assets/textures/fx/MET_FX_SnowSpray.png` (128 × 128, transparente, blanche) | gerbe de neige irrégulière (base) ; `ParticleEmitter.Texture`, couleur par `Color` |
| `TrailSnowPuff` | `assets/textures/fx/MET_FX_SnowPuff.png` (128 × 128, transparente, blanche) | poudreuse plus ronde et plus douce ; `ParticleEmitter.Texture`, couleur par `Color` |
| `TrailSparkle` | `assets/textures/fx/MET_FX_FrostSparkle.png` (128 × 128, transparente, blanche) | paillette de givre à 4 branches ; `ParticleEmitter.Texture`, couleur par `Color` |
| `PartyFire (base)` | `assets/textures/fx/MET_FX_FireworkSpark.png` (128 × 128, transparente, blanche) | étincelle de feu d'artifice (cœur chaud) ; `ParticleEmitter.Texture`, couleur par `Color` |
| `SkisOak`, `SkisRedStripe`, `SkisFir` | `assets/textures/skis/MET_SkiTop_*.png` (512 × 128) | dessus des skis (fiche des skis d'Émile) |

## Commun sans nouveau modèle

Les autres Commun ne demandent **aucun nouveau modèle** (finition ou code) :

| Objet | Réalisation |
|---|---|
| `BenchBirch` | `MET_Decor_Bench_A` : `_WoodLight` en #E7DCC7 (bouleau), matière Wood ; pieds `_Iron` inchangés |
| `LampLantern` | `MET_KitStreet_Lamp_Low` (lot F), tel quel |
| `RentalShutRed` | volets du kit village n° 1 recolorés #C8282E sur la location |
| `CafeAwnStripe` | auvent rayé de la boulangerie (lot A) sur le café |
| `ShopShutBlue` | volets et porte de la boutique en #6FA8D6 (bleu glacier) |
| `PisteSignWood` | `MET_Sign_Piste_*` : panneau en `WoodLight` (texture du kit), pastille de couleur gardée |
| `LightsWarm` | `village_kit.garland` (ampoules #FFB65C), tel quel |
| `SkisOak`, `SkisRedStripe`, `SkisFir` | image du dessus + bande `Stripe` (fiche des skis d'Émile) |

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Catalog`) :
   - `FinishImport { name = "MET_Decor_FirSmall_Ribbon", folder = "Catalog", x = 5.77, y = 10.96, z = 6.01, parts = 5 }`
   - `FinishImport { name = "MET_Decor_Snowman_Knit", folder = "Catalog", x = 5.24, y = 6.37, z = 3, parts = 9 }`
   - `FinishImport { name = "MET_Acc_BeaniePompom", folder = "Catalog", x = 1.53, y = 1.29, z = 1.53, parts = 3 }`
   - `FinishImport { name = "MET_Acc_ScarfStripe", folder = "Catalog", x = 1.66, y = 0.45, z = 1.78, parts = 3 }`
   - `FinishImport { name = "MET_Decor_FlagCloth_A", folder = "Catalog", x = 6.43, y = 22.57, z = 1.79, parts = 2 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_catalog_commun_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `FlagCloth`, `FabricFir`, `Straw` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Identifiants du catalogue : proposition de l'Art, pas encore dans `Config/EconomyShop` (game-economy-designer, Lead).
- Accessoires de tenue : rigides, taillés pour une tête R15 de 1,2 stud ; avatars très différents (Rthro, têtes dynamiques) : à vérifier en Studio, mise à l'échelle par le code si besoin. Création de l'`Accessory` (Handle + soudures + Attachment) : Lead.
- Drapeaux : la toile d'origine du mât (`_Fabric` + chevron `_White`) doit être cachée par le code quand une variante est posée ; le mât P2 a été importé à part : vérifier que les deux pivots coïncident (boîte du mât, voir le modèle).
- Particules : réglages (taux, taille, durée) à reprendre de l'effet gratuit, jamais plus de particules (§3.5 de la proposition, budget PS5).
