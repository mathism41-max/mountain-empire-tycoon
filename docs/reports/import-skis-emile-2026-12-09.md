# Import — Skis d'Émile et bâton (skis du joueur, base `PlayerSkis`) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Lead Luau (via le Studio Director), skis du joueur (DEC-089 point 3, DEC-090) ; contrat lu dans `src/shared/Utilities/SkiModels.luau` (lecture seule) et `docs/TechnicalArchitecture.md` « Skis du joueur » ; allure d'après `docs/narrative/SCENE_CH02_SKIS_D_EMILE.md` §7. C'est aussi la base de collection `PlayerSkis` (`docs/reports/art-catalogue-cosmetiques-2026-12-09.md` §3.4) : les 3 skis Commun du catalogue sont livrés en images du dessus (voir « Variantes »).

Aucune planche de référence pour ces skis : allure d'époque (skis de bois des années 1950-1960 à spatule haute et fixation à câble), sans marque ni logo (DEC-050). Images du dessus dessinées par le script (numpy), aucune ressource extérieure.

## Fichiers

- Script : `tools/blender/model_skis_emile.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_skis_emile.py -- . [--no-render]`
- Source : `assets/blender/skis/skis_emile.blend`
- Export : `assets/models/skis/skis_emile.fbx` (72 Ko) → `MET_Skis_Emile`
- Export : `assets/models/skis/pole_emile.fbx` (46 Ko) → `MET_Skis_Emile_Pole`
- Image de contrôle : `assets/models/skis/skis_emile_sheet.png`
- Image de contrôle : `assets/models/skis/skis_emile_poses.png`
- Image de contrôle : `assets/models/skis/skis_emile_variantes.png`
- Finition Studio : `tools/blender/finish_skis_emile_studio.luau` (généré, non exécuté)

## `MET_Skis_Emile`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **940** (budget 1200) |
| MeshParts | 10 |
| Size dans Studio (X × Y × Z) | **1,30 × 0,64 × 5,22 studs** (0,36 × 0,18 × 1,46 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Skis_Emile_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Skis_Emile_Binding_Iron` | 200 | Metal | #2A2D33 | — |
| `MET_Skis_Emile_Binding_Leather` | 24 | Leather | #3B2A20 | — |
| `MET_Skis_Emile_Binding_Rubber` | 24 | Rubber | #1C1C1E | — |
| `MET_Skis_Emile_Binding_Steel` | 216 | Metal | #8E959C | — |
| `MET_Skis_Emile_Engraving_SkiEngrave` | 2 | Wood | #D8B07A | — |
| `MET_Skis_Emile_SkiSole` | 50 | Wood | #3B2A1E | — |
| `MET_Skis_Emile_SkiTop` | 52 | SmoothPlastic | #D29A55 | — |
| `MET_Skis_Emile_SkiWood` | 328 | Wood | #C48A48 | — |
| `MET_Skis_Emile_Stripe_Red` | 36 | SmoothPlastic | #C8282E | — |

Pièces nommées pour le code :
- `Stripe` : bande rouge signal (clé `Red`) du talon à mi-spatule ; couleur ou visibilité posées par le code selon l'apparence (voir « Variantes »).
- `Engraving` : plaque claire sous le ski droit, juste avant la spatule (clé `SkiEngrave`) ; la gravure « La montagne se monte à pied et se descend en chantant. — É. » est une SurfaceGui (face `Bottom`) posée par l'ui-ux, jamais modélisée.
- `Binding` : fixations à câble (butée et joues de fer, courroie de cuir, câble, ressort, levier avant, talonnière).
- `MET_Skis_Emile_SkiTop` : dessus des deux skis, **UV dédiées** (u = longueur du talon à la pointe, v = largeur) : reçoit l'image `MET_SkiTop_<Variante>.png` (512 × 128) en ColorMap.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Boot_L` | (-0,45 ; 0,12 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Tip_L` | (-0,45 ; 0,63 ; -2,58) | LookVector (0 ; 0 ; -1) |
| `Engraving` | (0,45 ; 0,00 ; -1,35) | LookVector (0 ; -1 ; 0) |
| `Boot_R` | (0,45 ; 0,12 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Tip_R` | (0,45 ; 0,63 ; -2,58) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `SkiLength` = 4.96, `SkiGap` = 0.90.

## `MET_Skis_Emile_Pole`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **404** (budget 500) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **0,53 × 0,57 × 3,74 studs** (0,15 × 0,16 × 1,05 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Skis_Emile_Pole_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Skis_Emile_Pole_Brass` | 28 | Metal | #B08D57 | — |
| `MET_Skis_Emile_Pole_Iron` | 28 | Metal | #2A2D33 | — |
| `MET_Skis_Emile_Pole_Leather` | 284 | Leather | #3B2A20 | — |
| `MET_Skis_Emile_Pole_SkiWood` | 28 | Wood | #C48A48 | — |
| `MET_Skis_Emile_Pole_Steel` | 28 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Un seul bâton (le code en clone deux) : fût de bois miel effilé, poignée et dragonne de cuir, virole de laiton, rondelle de cuir à croisillon, collier de fer, pointe d'acier.
- Repères : `Grip` (centre de la poignée, regard vers la pointe) pour la main, `Tip` (pointe), `Basket` (rondelle).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,00 ; 0,30 ; 1,64) | LookVector (0 ; 0 ; -1) |
| `Tip` | (0,00 ; 0,30 ; -1,85) | LookVector (0 ; 0 ; -1) |
| `Basket` | (0,00 ; 0,30 ; -1,49) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `PoleLength` = 3.70.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |
|---|---|---|---|
| `MET_Skis_Emile` | 1,30 × 0,64 × 5,22 | 940 / 1200 | 10 |
| `MET_Skis_Emile_Pole` | 0,53 × 0,57 × 3,74 | 404 / 500 | 6 |

Longueur d'un ski 4,96 studs (greybox du Lead : 4,4) ; entraxe 0,90 stud (greybox : 0,55) ; largeur 0,30 à 0,37 stud ; spatule relevée de 0,6 stud (courbe de rayon 0,9 stud, 72°).
Un joueur porte une paire et peut en avoir deux bâtons : ≈ 940 + 2 × 404 triangles par joueur.

## Contrat avec SkiModels (Lead)

- **Pivot** : `FinishImport` avec `groundOffset = -0.05` : le pivot est alors **0,05 stud au-dessus de la semelle**, au centre de la paire, exactement comme la greybox (`THICKNESS / 2`) : `SkiModels.WornOffset("Skis")` pose la semelle au niveau des pieds sans changement de code.
- **Spatules vers −Z** Roblox (façade +Y Blender) ; à plat ; les deux skis dans un seul Model ; pièces nommées `MET_Skis_Emile[_<Groupe>]_<Clé>` (une MeshPart par matière). `SkiModels.Create` rend toutes les pièces silencieuses.
- Repères (Part `Markers`) : `Boot_L`, `Boot_R` (centre de la chaussure, sur la fixation), `Tip_L`, `Tip_R` (pointe des spatules), `Engraving` (centre de la plaque de la gravure, regard vers le bas).
- Attributs : `SkiLength` (longueur d'un ski, studs), `SkiGap` (entraxe) ; bâton : `PoleLength`.
- **À signaler au Lead (proposition, pas une modification)** : le pivot est au centre de la chaussure, à 2,35 studs du talon et 2,61 de la pointe ; `SkiModels.Planted` lève la paire de `LENGTH / 2 - 0,6` = 1,6 (`LENGTH = 4,4`) : le talon s'enfonce donc de 0,75 stud (0,6 voulu), acceptable ; pour un réglage exact, lire l'attribut `SkiLength` au lieu de la constante. Les bâtons sont un **modèle à part** (`MET_Skis_Emile_Pole`, un bâton) pour ne pas finir à plat sous les pieds en mode `"Skis"` : à souder à la main (`Grip`), au dos avec les skis (`Carry`) ou plantés à côté des skis dans la scène du chapitre 2 (voir `skis_emile_poses.png`).

## Variantes du catalogue (dessus des skis)

Le dessus des deux skis est **une seule MeshPart** `MET_Skis_Emile_SkiTop` aux UV dédiées : une variante = une image 512 × 128 en `SurfaceAppearance.ColorMap` (ou `MeshPart.TextureID`) + la couleur ou la visibilité du groupe `Stripe`. Images dans `assets/textures/skis/` (**à envoyer**, une fois chacune, type Image ; aucune n'est envoyée) :

| Apparence (id proposé) | Image | Bande `Stripe` |
|---|---|---|
| `PlayerSkis (base)` | `MET_SkiTop_Emile.png` — apparence de base : bois verni miel (planche des skis d'Émile) | #C8282E |
| `SkisOak` | `MET_SkiTop_Oak.png` — SkisOak (Commun) : chêne clair à maillures | cachée (Transparency 1) |
| `SkisRedStripe` | `MET_SkiTop_RedStripe.png` — SkisRedStripe (Commun) : laque blanche (la bande rouge reste la pièce `Stripe`) | #C8282E |
| `SkisFir` | `MET_SkiTop_Fir.png` — SkisFir (Commun) : vert sapin, sapins blancs, filets crème | cachée (Transparency 1) |

Sans image (avant l'envoi), la pièce `_SkiTop` garde la couleur #D29A55 (miel) : la paire reste juste.
Les autres skis du catalogue (Rare et plus) réutilisent le même modèle ; `SkisRetro1960` (« spatule et fixations ») est déjà proche de cette paire : prévoir plutôt une autre courroie (groupe `Binding`).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Skis`) :
   - `FinishImport { name = "MET_Skis_Emile", folder = "Skis", x = 1.3, y = 0.64, z = 5.22, parts = 10 }`
   - `FinishImport { name = "MET_Skis_Emile_Pole", folder = "Skis", x = 0.53, y = 0.57, z = 3.74, parts = 6 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_skis_emile_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `SkiWood`, `SkiTop`, `SkiSole`, `SkiEngrave`, `Brass` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Les images du dessus ne sont pas envoyées : 4 envois d'image à faire (un par fichier), puis poser l'ID par apparence (code ou finition) ; la finition générée ne pose pas d'image.
- Texte de la gravure : SurfaceGui (ui-ux), pas d'image ni de texte modélisé ; à vérifier en gros plan dans Studio (face `Bottom` de la plaque, sens de lecture).
- Aucune animation de glisse (publication manuelle, voir TechnicalArchitecture) ; les skis restent parallèles et à plat sous le personnage (soudés à la racine).
- Échelle : skis plus longs que la greybox (avatar de 5 studs ; un ski ancien arrive à la hauteur du visage) ; si les pointes traversent trop la neige en pente dans Studio, le script se régénère avec un `Y_TAIL` et un `Y_BEND` plus courts.
