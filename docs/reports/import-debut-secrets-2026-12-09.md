# Import — Secrets près du départ (technique 9) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Studio Director, technique 9 de DEC-110 ; `docs/reports/point-techniques-debut-2026-12-09.md` §5 (liste à faire relire par le narrative designer). Modélisés ici : secrets 1 (bonhomme tout frais), 2 (calendrier arrêté) et 4 (flocon gravé au pylône).
**Réutilisés sans nouveau modèle** (DEC-084) : secret 3 = `MET_Story_LanternBrass` (lanterne de laiton du lot J, repère `Handle` sur un clou ; fumée de mèche = ParticleEmitter du code) ; secret 5 = empreintes du guidage existantes (code), de la route jusqu'à la porte du vieux chalet.

## Fichiers

- Script : `tools/blender/model_debut_kit.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_debut_kit.py -- . [--no-render]`
- Source : `assets/blender/kit_debut/secrets.blend`
- Export : `assets/models/kit_debut/fresh_snowman.fbx` (60 Ko) → `MET_Secret_FreshSnowman`
- Export : `assets/models/kit_debut/calendar.fbx` (43 Ko) → `MET_Secret_Calendar`
- Export : `assets/models/kit_debut/pylon_carving.fbx` (34 Ko) → `MET_Secret_PylonCarving`
- Image de contrôle : `assets/models/kit_debut/debut_secrets_sheet.png`
- Finition Studio : `tools/blender/finish_debut_secrets_studio.luau` (généré, non exécuté)

## `MET_Secret_FreshSnowman`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **718** (budget 900) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **4,06 × 4,91 × 3,58 studs** (1,14 × 1,37 × 1,00 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Secret_FreshSnowman_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Secret_FreshSnowman_Bark` | 48 | Wood | #4A3222 | — |
| `MET_Secret_FreshSnowman_Fabric` | 132 | Fabric | #C8282E | — |
| `MET_Secret_FreshSnowman_Iron` | 100 | Metal | #2A2D33 | — |
| `MET_Secret_FreshSnowman_Orange` | 10 | SmoothPlastic | #E8772E | — |
| `MET_Secret_FreshSnowman_Snow` | 300 | Snow | #F4F7FB | — |
| `MET_Secret_FreshSnowman_SnowShade` | 120 | Snow | #C9D6EA | — |

Pièces nommées pour le code :
- Secret 1 « Il est tout frais… » : écharpe `_Fabric` du même rouge que celle de Steve ; miettes de neige fraîche autour (`_SnowShade`). Hauteur ≈ 5 studs, comme l'avatar. Repères `Inspect` (gros plan de la caméra, regard vers la face) et `Sparkle` (scintillement à moins de 20 studs).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Inspect` | (0,00 ; 4,25 ; -0,70) | LookVector (0 ; 0 ; -1) |
| `Sparkle` | (0,00 ; 4,90 ; -0,40) | — |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_Secret_Calendar`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **176** (budget 300) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **2,10 × 3,36 × 0,74 studs** (0,59 × 0,94 × 0,21 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Secret_Calendar_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Secret_Calendar_Iron` | 48 | Metal | #2A2D33 | — |
| `MET_Secret_Calendar_Page_Paper` | 12 | SmoothPlastic | #EDE3CF | — |
| `MET_Secret_Calendar_Paper` | 4 | SmoothPlastic | #EDE3CF | — |
| `MET_Secret_Calendar_Red` | 44 | SmoothPlastic | #C8282E | — |
| `MET_Secret_Calendar_Rope` | 24 | Fabric | #9C8560 | — |
| `MET_Secret_Calendar_Snow` | 24 | Snow | #F4F7FB | — |
| `MET_Secret_Calendar_Timber` | 12 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Objet **mural** : pivot en bas au centre du dos (posé contre un mur, face vers −Z). Fixer au mur du guichet, intérieur ou abri, à ≈ 4 studs du sol.
- Page vierge `MET_Secret_Calendar_Page_Paper` (1,9 × 2,3 studs) : grille du mois, jour entouré et « Ce soir. » écrits par le jeu en SurfaceGui sur la face **Front** (DEC-050). Repère `Page` au centre de la page. Le bandeau rouge du haut reste vierge (pas d'année ni de marque).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Page` | (0,00 ; 1,27 ; -0,13) | LookVector (0 ; 0 ; -1) |
| `Nail` | (0,00 ; 3,25 ; 0,00) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Secret_PylonCarving`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **348** (budget 500) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **1,80 × 2,80 × 0,40 studs** (0,50 × 0,78 × 0,11 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Secret_PylonCarving_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Secret_PylonCarving_CutWood` | 216 | Wood | #D9B98A | — |
| `MET_Secret_PylonCarving_Iron` | 80 | Metal | #2A2D33 | — |
| `MET_Secret_PylonCarving_Timber` | 44 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Planche murale (pivot en bas au centre du dos, face vers −Z) à fixer sur le côté du 1er pylône de la ligne de Steve, à ≈ 3 studs du sol. Entailles `_CutWood` (bois frais clair #D9B98A) : flocon et flèche vers le haut (le flocon de la carte, autorisé par la bible §12). Aucun texte.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Inspect` | (0,00 ; 1,40 ; -0,20) | LookVector (0 ; 0 ; -1) |
| `Sparkle` | (0,00 ; 2,30 ; -0,25) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Secrets`) :
   - `FinishImport { name = "MET_Secret_FreshSnowman", folder = "Secrets", x = 4.06, y = 4.91, z = 3.58, parts = 7 }`
   - `FinishImport { name = "MET_Secret_Calendar", folder = "Secrets", x = 2.1, y = 3.36, z = 0.74, parts = 8 }`
   - `FinishImport { name = "MET_Secret_PylonCarving", folder = "Secrets", x = 1.8, y = 2.8, z = 0.4, parts = 4 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_debut_secrets_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Brass`, `Canvas`, `Plumage`, `CutWood` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé.
- La liste des 5 secrets attend la relecture du narrative designer : si un secret change, le modèle peut changer aussi.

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
