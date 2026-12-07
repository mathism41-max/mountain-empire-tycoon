# Fiche d'import — Gare historique d'Émile, en ruine (`MET_Heritage_OldStation`)

Famille `heritage` · généré le 2026-12-07 par `tools/blender/model_heritage_oldstation.py` (procédure « Remodélisation réaliste », DEC-034) d'après la planche 30 du créateur (ruines de la station d'Émile, 1962) et la planche 14b (usure). Remplace, après accord du créateur, le greybox de `HeritageModels` (gare historique, chapitre 1 : prologue, accueil de Marcel, rideau levé à l'ouverture). **Ne modifie rien dans `src/`.**

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas importé dans Studio, pas vérifié en jeu.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/heritage/oldstation.blend` (matériaux PBR de prévisualisation, textures en chemins relatifs) |
| Export | `assets/models/heritage/oldstation.fbx` (261 Ko) — aperçu `oldstation_preview.png` — comparatifs `docs/reports/vestiges/gare-vs-planche30.png`, `docs/reports/vestiges/gare-avant-apres.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/model_heritage_oldstation.py -- .` |
| Triangles (FBX relu) | **5756** (budget bâtiment 10000) — OK ; greybox : 11 pièces |
| Dimensions (m) | 6,68 × 9,44 × 4,97 (X × Y × Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 23,84 × 33,71 × 17,74 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **23,84 × 17,74 × 33,71 studs** (tolérance ± 2 %) |
| Emprise (`Config/Heritage.Specs.OldStation.size`) | 24 × 36 studs (X, Z) — tient dans l’emprise ; hauteur du greybox : 18 studs |
| Origine | au sol, au centre de l'emprise (boîte englobante recentrée en X et Y) ; min Z = -0,000 m |
| Orientation | **+X Blender = +X Roblox = rideau** (face vers le front de neige, comme le greybox) ; **−Y Blender = +Z Roblox = poulie** (amont) ; +Y Blender = −Z Roblox = pignon de la porte et du panneau ; après l'insertion et le demi-tour de `FinishImport` |
| Maillages | 11 objets (un par matière), triangulés, pas d'os ; UV **à l'échelle réelle** dans le sens du fil du bois |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | SurfaceAppearance | Usage |
|---|---|---|---|---|---|
| `MET_Heritage_OldStation_Curtain` | 252 | CorrodedMetal | #6B5A4A | non (matière Roblox) | rideau métallique à lames SEUL ; **renommé « Curtain »** par le script de finition (HeritageModels.SetOpen le rend invisible à l'ouverture) |
| `MET_Heritage_OldStation_Glass` | 12 | Neon | #FFB65C | non (matière Roblox) | lanterne de Marcel, allumée (Neon) |
| `MET_Heritage_OldStation_GlassDark` | 40 | Glass | #2B3A4F | non (matière Roblox) | petits carreaux de la porte, éclats de vitre, fenêtre condamnée |
| `MET_Heritage_OldStation_Iron` | 234 | Metal | #2A2D33 | non (matière Roblox) | câble cassé, pentures, poignée, clous, lanterne |
| `MET_Heritage_OldStation_Rust` | 644 | CorrodedMetal | #7A4A2E | non (matière Roblox) | grande poulie horizontale, potence, coffre et glissières du rideau (métal rouillé, matière Roblox CorrodedMetal) |
| `MET_Heritage_OldStation_Sign` | 12 | Wood | #8A6446 | oui (`rough_wood`) — images de WoodLight | panneau d'époque SEUL (planche de bois sur le pignon de la porte ; cible d'un SurfaceGui, texte non modélisé) |
| `MET_Heritage_OldStation_Snow` | 1186 | Snow | #F4F7FB | non (matière Roblox) | neige des pans (le pan effondré n'en a plus), faîtière, rebords, débris, quai, appuis |
| `MET_Heritage_OldStation_SnowShade` | 258 | Snow | #C9D6EA | non (matière Roblox) | congères au pied des murs, glaçons |
| `MET_Heritage_OldStation_Stone` | 364 | Cobblestone | #8C8C88 | oui (`rustic_stone_wall_02`) | soubassement de 80 cm, marches, pierres tombées, socle de la potence |
| `MET_Heritage_OldStation_WoodDark` | 584 | WoodPlanks | #6B4528 | oui (`wood_plank_wall`) | bardage en planches larges (≈ 21 cm, comme la location niveau 1), pignons en planches verticales, voligeage, plancher, planches arrachées et tombées |
| `MET_Heritage_OldStation_WoodLight` | 2170 | Wood | #8A5A34 | oui (`rough_wood`) | poteaux, sablières, pannes, chevrons (entiers et cassés), rives, porte, encadrements, quai, comptoir |

## SurfaceAppearance : **aucun nouvel envoi d'image**

Les images sont celles de la location (v2, V3, niveau 2), déjà sur Roblox (envoi en `assetType "Image"`, IDs dans `rental_l1_v2_FICHE.md`). Planches larges comme la location niveau 1 V3. Le métal rouillé utilise la matière Roblox `CorrodedMetal` (aucune image).

| MeshPart | ColorMap | NormalMap (OpenGL) | RoughnessMap | 1 répétition |
|---|---|---|---|---|
| `MET_Heritage_OldStation_WoodDark` | 117065670730789 | 112264497717864 | 74853260293236 | 2,330 m |
| `MET_Heritage_OldStation_WoodLight` | 74725062607424 | 137362725913208 | 76947827820908 | 0,500 m |
| `MET_Heritage_OldStation_Stone` | 130650596302026 | 133584089845373 | 82038028687924 | 1,500 m |
| `MET_Heritage_OldStation_Sign` | 74725062607424 | 137362725913208 | 76947827820908 | 0,500 m |

### Textures Poly Haven proposées (NON téléchargées, NON envoyées ; décision du créateur)

| Usage | Proposition Poly Haven (CC0) | Pourquoi |
|---|---|---|
| Bardage plus gris et plus usé (planche 14b) | `weathered_planks` | bois grisé et fendu ; à confirmer dans le catalogue Poly Haven avant tout téléchargement |
| Soubassement en gros blocs gris (planches 30 et 31) | `castle_brick_broken_06 ou stone_brick_wall_001` | blocs de granit plus gros que `rustic_stone_wall_02` ; idem, à confirmer |
| Poulie et potence rouillées | `rusty_metal_02` | rouille plus riche que `CorrodedMetal` ; seulement si la qualité basse le justifie |

## Contrat avec le code (lecture seule de `src/`)

- `HeritageModels.Create` copie `ReplicatedStorage.MET_Assets.Heritage.MET_Heritage_OldStation` s'il existe, le pose pivot au centre de l'emprise, et met toutes ses pièces ancrées, sans collision ni contact.
- `HeritageModels.SetOpen` rend invisible toute BasePart nommée exactement **`Curtain`** : le script de finition renomme `MET_Heritage_OldStation_Curtain` en `Curtain`. Le coffre, les glissières et le comptoir restent visibles (station ouverte = guichet levé).
- Le script de finition met aussi `CanQuery = false` (contrat « sans requête » des vestiges, que `fromAsset` ne pose pas) et `CollisionFidelity = Box`.
- Attachments de repère créés sous la pièce `_Stone` (aucun code ne les lit aujourd'hui ; proposés au Lead) :
  - `MET_Quai` : (8.92, 1.61, -9.29) studs dans le repère du Model
  - `MET_Guichet` : (3.67, 1.61, -9.29) studs dans le repère du Model
  - `MET_Lantern` : (-7.75, 6.32, -15.36) studs dans le repère du Model
  - `MET_Sign` : (-1.65, 12.36, -14.72) studs dans le repère du Model

## Checklist d'import (Studio Director, DEC-025, dans MET_Sandbox uniquement)

1. Envoyer le `.fbx` (un seul envoi), `insert_asset`, « Fusionner » décoché.
2. `FinishImport` avec `{ name = "MET_Heritage_OldStation", folder = "Heritage", x = 23.84, y = 17.74, z = 33.71, parts = 11 }` (crée le dossier `MET_Assets.Heritage` s'il manque : à vérifier).
3. Sélectionner le Model rangé, coller `tools/blender/finish_heritage_oldstation_studio.luau` (Curtain, matières, 4 SurfaceAppearance, attaches).
4. Dans une vallée de test : vérifier la pose par `HeritageService` (pivot, orientation : rideau vers le front de neige), puis `SetOpen(true)` : seul le rideau disparaît.
5. Captures `Lighting.LightingStyle = Realistic`, qualité haute **et** basse, avec le greybox à côté, de jour et de nuit (lanterne).
6. Ne garder ce modèle dans `MET_Assets.Heritage` qu'après accord du créateur (sa présence remplace le greybox pour tous).

## Notes

- Référence : planche du créateur `assets/references/objets/30_ruines-station-emile.jpg` (image générée, **référence seulement**). Le panneau est une planche nue : « STATION ÉMILE – 1962 » n'est pas modélisé ; le texte viendra d'un SurfaceGui (proposition au Lead / UI). Aucun logo ni marque (le bandeau « ALPIKA » de la planche est ignoré).
- Différences avec la planche : la face qui donne sur le front de neige (+X, imposée par `Config/Heritage`) porte le rideau du guichet et le quai demandés par l'histoire (« Émile baisse le rideau de la gare », « le quai de la gare ») ; l'effondrement du toit et la poulie y sont placés pour être vus en arrivant, alors que la planche les montre de l'autre côté. Pas de pylône à côté de la gare : les pylônes sont le vestige `OldChairlift`, posé ailleurs.

## Repères (mètres, repère Blender ; studs = m / 0,28)

- `rideau` : MeshPart `MET_Heritage_OldStation_Curtain` (à renommer « Curtain » pour HeritageModels.SetOpen) : rideau à lames sur la face +X, baie y = 0.55 à 2.65 m, z = 0.80 à 2.55 m ; coffre et glissières restent quand il est levé
- `panneau` : MeshPart `MET_Heritage_OldStation_Sign` seule : planche 1.55 × 0.48 m sur le pignon de la porte (face −Z Roblox), z = 3.22–3.70 m ; cible d'un SurfaceGui (texte non modélisé)
- `porte` : pignon +Y Blender (−Z Roblox), centre x = -0.95 m, seuil 0.45 m, 0.88 × 1.95 m (≈ 7.0 studs)
- `poulie` : horizontale, Ø 2.40 m, axe à z = 2.55 m, côté amont (+Z Roblox), au coin de la face +X
- `toit` : deux pans de 32°, faîtage selon Z Roblox ; pan +X effondré sur 3.10 m côté poulie
