# Import — Catalogue : objets Rare — 2026-12-09

Statut : **importé dans Studio** le 2026-12-09 (MET_Sandbox, version 355, voir « Résultat de l'import » en fin de fiche) ; pas vérifié en jeu. Préparation : généré, exporté, FBX relu dans Blender.

Suite du catalogue (agent Art permanent, DEC-088) : les **12 objets Rare** de la proposition `docs/reports/art-catalogue-cosmetiques-2026-12-09.md` (ids non gelés). Rare = **un accessoire en plus** (§47.3) : 4 nouvelles pièces, 3 images, 5 réemplois, 2 vêtements en attente du gabarit officiel.
Planches : `catalog_rare_sheet.png` (chaque pièce seule, silhouette d'avatar de 5 studs) et `catalog_rare_contexte.png` (guirlande sur l'arche d'accueil, skis 1960 et glacier, rideaux et glaçons à une fenêtre).

## Fichiers

- Script : `tools/blender/model_catalog_rare.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_catalog_rare.py -- . [--no-render]`
- Source : `assets/blender/catalog/catalog_rare.blend`
- Export : `assets/models/catalog/facade_curtains_a.fbx` (38 Ko) → `MET_Facade_Curtains_A`
- Export : `assets/models/catalog/decor_garland_icicle.fbx` (34 Ko) → `MET_Decor_Garland_Icicle`
- Export : `assets/models/catalog/decor_archgarland.fbx` (68 Ko) → `MET_Decor_ArchGarland`
- Export : `assets/models/catalog/skis_retro_kit.fbx` (31 Ko) → `MET_Skis_Retro_Kit`
- Image de contrôle : `assets/models/catalog/catalog_rare_sheet.png`
- Image de contrôle : `assets/models/catalog/catalog_rare_contexte.png`
- Finition Studio : `tools/blender/finish_catalog_rare_studio.luau` (généré, non exécuté)

## `MET_Facade_Curtains_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **556** (budget 700) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **4,75 × 4,97 × 1,24 studs** (1,33 × 1,39 × 0,35 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Facade_Curtains_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Facade_Curtains_A_Brass` | 172 | Metal | #B08D57 | — |
| `MET_Facade_Curtains_A_Curtain` | 352 | Fabric | #8E2A2A | — |
| `MET_Facade_Curtains_A_Rope` | 24 | Fabric | #9C8560 | — |

Pièces nommées pour le code :
- Pour une ouverture de 3,20 × 4,40 studs (fenêtre du kit village) : pivot au milieu du bas de la fenêtre, dans le plan de la vitre ; les rideaux sont **derrière** la vitre (vers +Z Roblox, côté intérieur). Pour une autre fenêtre, `Model:ScaleTo` par le code.
- `Curtain` : velours rouge auberge #8E2A2A (couleur posée par le code) ; embrasses `Rope`, tringle et pommeaux `Brass`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `WindowBottom` | (0,00 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Decor_Garland_Icicle`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **430** (budget 600) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **8,24 × 2,64 × 0,24 studs** (2,31 × 0,74 × 0,07 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Decor_Garland_Icicle_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Decor_Garland_Icicle_Iron` | 292 | Metal | #2A2D33 | — |
| `MET_Decor_Garland_Icicle_Lights_IceLight` | 130 | Neon | #BFE6FF | — |

Pièces nommées pour le code :
- Module de 8,00 studs entre `Hook_L` et `Hook_R` : le code les pose bout à bout sous les débords (mêmes points d'accroche que `LightsWarm`). `Lights_IceLight` : 12 glaçons bleu pâle (Neon), **aucune PointLight** (§47.3, budget PS5).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Hook_L` | (-4,00 ; 2,60 ; 0,00) | — |
| `Hook_R` | (4,00 ; 2,60 ; 0,00) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Decor_ArchGarland`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1352** (budget 1400) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **27,28 × 14,30 × 3,61 studs** (7,64 × 4,00 × 1,01 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Decor_ArchGarland_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Decor_ArchGarland_Fir` | 672 | Grass | #1F3B2D | — |
| `MET_Decor_ArchGarland_Red` | 672 | SmoothPlastic | #C8282E | — |

Pièces nommées pour le code :
- Se pose **au même CFrame** que `MET_Landmark_WelcomeArch_A` (pivot au sol au centre du passage) : 3 festons de sapin par face sous la poutre, 8 nœuds de ruban rouge, une spirale de sapin sur chaque poteau ; passage libre gardé (festons au-dessus des lanternes, 11,8 studs sous les lanternes inchangés).
- Aucune collision, aucune lumière en plus (§47.3).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Skis_Retro_Kit`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **344** (budget 500) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **1,30 × 0,64 × 5,22 studs** (0,36 × 0,18 × 1,46 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Skis_Retro_Kit_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Skis_Retro_Kit_Brass` | 48 | Metal | #B08D57 | — |
| `MET_Skis_Retro_Kit_Leather` | 288 | Leather | #6B4226 | — |

Pièces nommées pour le code :
- Se pose **au même CFrame** que `MET_Skis_Emile` (même boîte `_Anchor`, `FinishImport` avec `groundOffset = -0.05` comme les skis) : longues lanières de cuir croisées, boucles et butées de laiton. Avec l'image `MET_SkiTop_Retro1960.png` et la bande `Stripe` cachée.
- La spatule plus haute de la proposition n'est pas modélisée (elle changerait le modèle commun des skis) : l'allure « 1960 » tient au noyer verni, aux filets crème et aux lanières.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Objet du catalogue | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |
|---|---|---|---|---|
| `MET_Facade_Curtains_A` | `InnFlowerBox` (Rare, Facade) : rideaux d'auberge | 4,75 × 4,97 × 1,24 | 556 / 700 | 4 |
| `MET_Decor_Garland_Icicle` | `LightsIcicle` (Rare, Lights) : module de guirlande à glaçons | 8,24 × 2,64 × 0,24 | 430 / 600 | 3 |
| `MET_Decor_ArchGarland` | `ArchGarland` (Rare, Landmark) : guirlande de l'arche | 27,28 × 14,30 × 3,61 | 1352 / 1400 | 3 |
| `MET_Skis_Retro_Kit` | `SkisRetro1960` (Rare, Skis) : lanières et butées | 1,30 × 0,64 × 5,22 | 344 / 500 | 3 |

## Images

Images (**à envoyer**, une fois chacune, type Image ; dessinées par le script, aucune ressource extérieure) :

| Objet | Image | Usage |
|---|---|---|
| `SkisGlacier` | `assets/textures/skis/MET_SkiTop_Glacier.png` | dessus des skis (512 × 128), bande `Stripe` cachée |
| `SkisRetro1960` | `assets/textures/skis/MET_SkiTop_Retro1960.png` | dessus des skis (512 × 128), bande cachée, + `MET_Skis_Retro_Kit` |
| `TrailFlakes` | `assets/textures/fx/MET_FX_Snowflake6.png` | flocon à 6 branches (128 × 128, blanc transparent) : `ParticleEmitter.Texture` |

## Rare sans nouveau modèle

Rare sans nouveau modèle (finition ou code) :

| Objet | Réalisation |
|---|---|
| `BenchCastIron` | `MET_KitStreet_Bench_Cast` (lot F), tel quel |
| `LampDouble` | `MET_KitStreet_Lamp_Double` (lot F), tel quel |
| `RentalCarved` | `MET_KitIn_Railing_Carved_8` (lot C) aux balcons de la location, bout à bout |
| `InnFlowerBox` | `MET_KitStreet_Planter_Long` (lot F, houx et baies déjà modélisés) sous les fenêtres de l'auberge + `MET_Facade_Curtains_A` derrière chaque fenêtre éclairée |
| `GateBanners` | 2 × `MET_KitSlope_BannerPole_A` (lot D) de part et d'autre du portique de départ |
| `SkisGlacier` | image `MET_SkiTop_Glacier.png`, bande `Stripe` cachée |
| `TrailFlakes` | réglages de l'effet `SkiTrail` gratuit, image `MET_FX_Snowflake6.png`, couleur blanc bleuté #EAF6FF |

## Vêtements (non produits)

`JacketNight` (doudoune bleu nuit) et `SweaterNordic` (pull à flocons) sont des **vêtements classiques** (Shirt et Pants) : ils se dessinent sur le **gabarit officiel de Roblox** (585 × 559). Je ne l'ai pas téléchargé (règle : aucune ressource extérieure sans accord) et je ne veux pas en deviner les zones. Proposition : le Studio Director récupère le gabarit sur la documentation Roblox (Creator Hub, « Classic clothing », libre d'usage pour créer des vêtements), je dessine ensuite les deux images par script (palette : bleu nuit #1E2A44 et surpiqûres #3A4A6A ; pull crème #E6DCC3, flocons et bandes rouge #B8322C et vert sapin #2F5D43).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Catalog`) :
   - `FinishImport { name = "MET_Facade_Curtains_A", folder = "Catalog", x = 4.75, y = 4.97, z = 1.24, parts = 4 }`
   - `FinishImport { name = "MET_Decor_Garland_Icicle", folder = "Catalog", x = 8.24, y = 2.64, z = 0.24, parts = 3 }`
   - `FinishImport { name = "MET_Decor_ArchGarland", folder = "Catalog", x = 27.28, y = 14.3, z = 3.61, parts = 3 }`
   - `FinishImport { name = "MET_Skis_Retro_Kit", folder = "Catalog", x = 1.3, y = 0.64, z = 5.22, parts = 3 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_catalog_rare_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Curtain`, `IceLight`, `Leather`, `Brass` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Identifiants du catalogue : proposition de l'Art, pas encore dans `Config/EconomyShop` (game-economy-designer, Lead).
- Pose par le code (Lead) : rideaux derrière les fenêtres de l'auberge (mise à l'échelle si la fenêtre diffère), modules de glaçons entre les points d'accroche de `LightsWarm`, guirlande et kit des skis au CFrame de leur base.
- `JacketNight`, `SweaterNordic` : non produits (gabarit officiel à fournir, voir « Vêtements »).
- SkisRetro1960 : spatule haute non modélisée (voir la pièce).

## Résultat de l'import (Studio Director, 2026-12-09, après accord du créateur du 2026-12-09 09:28 UTC, « Ouiii », pour le lot chalets 2 et 3 + objets Rare)

### Envoi Open Cloud
Statut : **7 envoyés, 7 approuvés par la modération** (Open Cloud `POST /assets/v1/assets`, créateur 12118595570, un seul envoi par fichier) : 4 modèles (type Model) et 3 images (type **Image**). Aucun refus, aucun renvoi. Aucune clé API dans un fichier ni dans un log (jeton temporaire de Studio).

| Modèle | Asset ID |
|---|---|
| `MET_Facade_Curtains_A` | 134973688612526 |
| `MET_Decor_Garland_Icicle` | 134817924141941 |
| `MET_Decor_ArchGarland` | 131927254473783 |
| `MET_Skis_Retro_Kit` | 91636754951717 |

| Image | Asset ID |
|---|---|
| `assets/textures/skis/MET_SkiTop_Glacier.png` | 73706571271200 |
| `assets/textures/skis/MET_SkiTop_Retro1960.png` | 120076862169633 |
| `assets/textures/fx/MET_FX_Snowflake6.png` | 95975364325778 |

Les 3 IDs d'image ne sont posés nulle part (la finition n'en utilise aucun) : à reporter par le Lead dans la config des apparences de skis (`SkisGlacier`, `SkisRetro1960`) et de l'effet `TrailFlakes`. `tools/blender/finish_catalog_rare_studio.luau` non modifié.

### Dans Studio
Statut : **importé dans Studio** (MET_Sandbox, place sauvegardé en version 355). **Pas vérifié en jeu** (pas de Play) : pose par le code (Lead).
- Dossier `ReplicatedStorage.MET_Assets.Catalog` **créé** (il n'existait pas) ; les 4 modèles y sont rangés. `FinishImport` : **4 tailles exactes au centième** (4,75 × 4,97 × 1,24 ; 8,24 × 2,64 × 0,24 ; 27,28 × 14,30 × 3,61 ; 1,30 × 0,64 × 5,22), facteur 3,5714 à 3,5719, **MeshParts conformes pour les 4** (13 au total), aucun quart de tour, aucune MeshPart sans clé. `MET_Skis_Retro_Kit` avec `groundOffset = -0.05` (comme `MET_Skis_Emile`, d'après la fiche). Lien de package : aucun.
- Finition (`finish_catalog_rare_studio.luau`, sur les 4) : sortie `[MET] catalogue, objets Rare : 4 modèle(s) finis` ; total **0 SurfaceAppearance** (aucune clé texturée), **0 Part de collision** (prévu), **3 repères** (`WindowBottom`, `Hook_L`, `Hook_R`). Aucun avertissement. Aucune MeshPart ne collisionne.
- **Écart de couleur** : la fiche annonce `MET_Skis_Retro_Kit_Leather` en **#3B2A20**, mais la table `EXTRA` du script pose `Leather` = **#6B4226** (cuir plus clair) : c'est #6B4226 qui est dans Studio. **Tranché par l'Art (2026-12-09) : #6B4226** (cuir fauve, déjà dans Studio) ; fiche et script alignés (`model_catalog_rare.py` force `Leather` = #6B4226 dans sa palette ; `met_kit.PALETTE.Leather` reste #3B2A20 pour les tenues P7). Rien à changer dans Studio.
- Contrôle visuel : `docs/reports/import-catalog-rare-studio-2026-12-09.jpg` (copies sur un sol temporaire, caméra côté −Z : guirlande posée au même CFrame qu'une copie de `MET_Landmark_WelcomeArch_A` (festons sous la poutre, nœuds rouges, spirales sur les poteaux, passage libre), 3 modules de glaçons bout à bout (glaçons vers le bas), rideaux, lanières des skis seules (`MET_Skis_Emile` n'est pas dans le place, donc pas de contrôle de pose sur les skis). Copies et sol supprimés après. Une seule capture (qualité d'édition par défaut, pas de paire haute/basse).
- Mode d'insertion et de finition : comme les chalets 2 et 3.
- Aucun objet existant supprimé, renommé ni remplacé ; `MET_ImportStaging` vide ; pas de Play, pas de publication, aucun DataStore touché.
- Pas fait : `JacketNight`, `SweaterNordic` (gabarit officiel à fournir) ; pose sur les skis d'Émile (modèle absent du place) ; IDs du catalogue dans `Config/EconomyShop`.
