# Import — La station se réveille à chaque achat (technique 7) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Studio Director, technique 7 de DEC-110 ; `docs/reports/point-techniques-debut-2026-12-09.md` §4 : « l'Art fournit la bâche, l'enseigne et les marches enneigées ». La forme sous la bâche est le panneau de piste **déjà importé** (`MET_Sign_Piste_<Couleur>`, 2,07 × 6,87 × 0,41 studs) : la bâche est faite à sa mesure, même pivot. Les autres réveils du tableau (volet de la location, voitures, Léa, perches, pièces rouillées) utilisent des modèles existants et le code.

## Fichiers

- Script : `tools/blender/model_debut_kit.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_debut_kit.py -- . [--no-render]`
- Source : `assets/blender/kit_debut/reveil.blend`
- Export : `assets/models/kit_debut/start_tarp.fbx` (33 Ko) → `MET_Wake_StartTarp`
- Export : `assets/models/kit_debut/start_tarp_fallen.fbx` (29 Ko) → `MET_Wake_StartTarp_Fallen`
- Export : `assets/models/kit_debut/station_sign.fbx` (50 Ko) → `MET_Wake_StationSign`
- Export : `assets/models/kit_debut/snowy_steps.fbx` (43 Ko) → `MET_Wake_SnowySteps`
- Image de contrôle : `assets/models/kit_debut/debut_reveil_sheet.png`
- Finition Studio : `tools/blender/finish_debut_reveil_studio.luau` (généré, non exécuté)

## `MET_Wake_StartTarp`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **268** (budget 600) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **3,00 × 7,15 × 1,23 studs** (0,84 × 2,00 × 0,34 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Wake_StartTarp_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Wake_StartTarp_Canvas` | 148 | Fabric | #7C7A62 | — |
| `MET_Wake_StartTarp_Rope` | 52 | Fabric | #9C8560 | — |
| `MET_Wake_StartTarp_Snow` | 60 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Bâche posée sur `MET_Sign_Piste_<Couleur>` : **même pivot** (pied du poteau) et même orientation que le panneau. Réveil « Ouvrir la piste » : le code fait glisser ce modèle vers le bas et de côté (≈ 0,6 s), puis le remplace par `MET_Wake_StartTarp_Fallen` posé dans la neige (repère `Knot` = d'où part la corde, pour le petit nuage de neige).
- Pièce `_Anchor` (invisible) : boîte posée au sol pour que le pivot de FinishImport tombe au pied du poteau et non sous la bâche.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Knot` | (0,95 ; 4,55 ; -0,25) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Wake_StartTarp_Fallen`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **234** (budget 400) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **3,37 × 0,63 × 2,19 studs** (0,94 × 0,18 × 0,61 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Wake_StartTarp_Fallen_Canvas` | 178 | Fabric | #7C7A62 | — |
| `MET_Wake_StartTarp_Fallen_Rope` | 32 | Fabric | #9C8560 | — |
| `MET_Wake_StartTarp_Fallen_SnowShade` | 24 | Snow | #C9D6EA | — |

Pièces nommées pour le code :
- Bâche tombée : posée au sol à ≈ 2 studs du panneau, côté aval ; aucune collision (on marche dessus).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Wake_StationSign`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **792** (budget 1200) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **19,00 × 11,81 × 2,60 studs** (5,32 × 3,31 × 0,73 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Wake_StationSign_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Wake_StationSign_Glass` | 324 | SmoothPlastic | #FFB65C | — |
| `MET_Wake_StationSign_Sign_Night` | 12 | SmoothPlastic | #1B2A4E | — |
| `MET_Wake_StationSign_Snow` | 92 | Snow | #F4F7FB | — |
| `MET_Wake_StationSign_Timber` | 356 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Face vierge `MET_Wake_StationSign_Sign_Night` (15,4 × 2,9 studs, bleu Nuit) : nom de la station posé par le jeu en SurfaceGui sur la face **Front** (côté −Z), lettre par lettre au réveil « Venir 3 » (DEC-050 : aucun texte modélisé). Repère `SignFace` au centre de la face.
- 9 ampoules `_Glass` éteintes par la finition (Glass #2B3A4F, attribut `GlowColor` = #FFB65C) : le code les rallume une à une (Neon + `GlowColor`), repères `Bulb_1` à `Bulb_9` de gauche à droite ; attribut `Lit` à tenir à jour. Pas de PointLight dans le modèle (budget de lumières de la vallée).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `SignFace` | (0,00 ; 9,15 ; -0,24) | LookVector (0 ; 0 ; -1) |
| `Bulb_1` | (-7,00 ; 10,98 ; -0,72) | — |
| `Bulb_2` | (-5,25 ; 10,98 ; -0,72) | — |
| `Bulb_3` | (-3,50 ; 10,98 ; -0,72) | — |
| `Bulb_4` | (-1,75 ; 10,98 ; -0,72) | — |
| `Bulb_5` | (0,00 ; 10,98 ; -0,72) | — |
| `Bulb_6` | (1,75 ; 10,98 ; -0,72) | — |
| `Bulb_7` | (3,50 ; 10,98 ; -0,72) | — |
| `Bulb_8` | (5,25 ; 10,98 ; -0,72) | — |
| `Bulb_9` | (7,00 ; 10,98 ; -0,72) | — |

Collisions : dossier `Colliders`, 2 Parts invisibles (PostL, PostR) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Lit` = false.

## `MET_Wake_SnowySteps`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **672** (budget 800) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **6,60 × 4,17 × 6,20 studs** (1,85 × 1,17 × 1,74 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Wake_SnowySteps_SnowA_Snow` | 92 | Snow | #F4F7FB | — |
| `MET_Wake_SnowySteps_SnowB_Snow` | 92 | Snow | #F4F7FB | — |
| `MET_Wake_SnowySteps_SnowC_Snow` | 92 | Snow | #F4F7FB | — |
| `MET_Wake_SnowySteps_SnowD_Snow` | 92 | Snow | #F4F7FB | — |
| `MET_Wake_SnowySteps_Timber` | 304 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- 4 marches de 0,9 × 1,5 studs, 6 studs de large ; **le haut est à l'arrière** (+Z Roblox) : poser la dernière marche contre la porte. Hauteur de palier : 3,6 studs.
- Neige par marche : groupes `SnowA` (marche du bas) à `SnowD` (marche du haut), pièces `MET_Wake_SnowySteps_SnowA_Snow`… Réveil « Venir 4 à 8 » : le code cache une couche par achat (Transparency 1 + petit nuage de neige au repère `Step_k`). État importé : tout enneigé.
- Collisions : 4 boîtes `Step1` à `Step4` (bois, sans la neige : les pieds s'enfoncent un peu, voulu).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Step_1` | (0,00 ; 0,90 ; -2,25) | — |
| `Step_2` | (0,00 ; 1,80 ; -0,75) | — |
| `Step_3` | (0,00 ; 2,70 ; 0,75) | — |
| `Step_4` | (0,00 ; 3,60 ; 2,25) | — |

Collisions : dossier `Colliders`, 4 Parts invisibles (Step1, Step2, Step3, Step4) ; aucune MeshPart ne collisionne.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Wake`) :
   - `FinishImport { name = "MET_Wake_StartTarp", folder = "Wake", x = 3, y = 7.15, z = 1.23, parts = 4 }`
   - `FinishImport { name = "MET_Wake_StartTarp_Fallen", folder = "Wake", x = 3.37, y = 0.63, z = 2.19, parts = 3 }`
   - `FinishImport { name = "MET_Wake_StationSign", folder = "Wake", x = 19, y = 11.81, z = 2.6, parts = 5 }`
   - `FinishImport { name = "MET_Wake_SnowySteps", folder = "Wake", x = 6.6, y = 4.17, z = 6.2, parts = 5 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_debut_reveil_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Brass`, `Canvas`, `Plumage`, `CutWood` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé.
- La bâche couvre la forme du panneau **vert** de la planche ; les 4 panneaux de piste ont la même taille (CATALOGUE), à vérifier sur le noir en Studio.
- L'enseigne n'a pas de PointLight (budget) : ampoules Neon seulement, le Lead peut en ajouter une au centre.

## Résultat de l'import (Studio Director, 2026-12-10 00:05 heure de Mathis)
Statut : **importé dans Studio** (MET_Sandbox, place version 432). Pas encore vérifié en jeu. Accord : « Oui pour animation et l'import dorénavant » (créateur).
Kit du début, 9 modèles, tous approuvés par la modération :
| Modèle | Asset | Taille mesurée (studs) |
|---|---|---|
| MET_Story_SteveKey | 109235792402303 | 3,54 × 0,25 × 1,00 (X +2 %, arrondi d'un objet plat mis à l'échelle sur 0,25) |
| MET_Wake_StartTarp | 118818722174241 | 3,00 × 7,15 × 1,23 |
| MET_Wake_StartTarp_Fallen | 74047416137341 | 3,37 × 0,63 × 2,19 |
| MET_Wake_StationSign | 128465786565305 | 19,00 × 11,81 × 2,60 |
| MET_Wake_SnowySteps | 102955800757205 | 6,60 × 4,17 × 6,20 |
| MET_Secret_FreshSnowman | 106815558881019 | 4,06 × 4,91 × 3,58 |
| MET_Secret_Calendar | 106614817927607 | 2,10 × 3,36 × 0,74 |
| MET_Secret_PylonCarving | 82730447992812 | 1,80 × 2,80 × 0,40 |
| MET_Animal_Chough | 110585507116552 | 5,79 × 1,79 × 2,99 |
- FinishImport : nombres de MeshParts conformes, aucune clé de palette inconnue, aucun demi-tour retiré, liens de package coupés. Dossiers créés : `MET_Assets.Wake`, `Secrets`, `Story` (Animals existait).
- Finitions (`tools/studio/FinishDebut_*.luau`, copies exactes des scripts de l'Art) : sorties `[MET]` : souvenir 1, réveil 4, secrets 3, oiseau 1 modèle(s) finis (repères, collisions, ampoules éteintes de l'enseigne).
- Capture : `import-debut-studio-2026-12-10.jpg`. Aperçu supprimé, `MET_ImportStaging` vide.
