# Import — Bases des modèles de station : igloo de jardin, sculpture de neige, emplacement vide — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Studio Director, DEC-098 point 3 (bases manquantes des modèles de station, `docs/design/MODELES_STATION.md` annexe A). Les valeurs de points, de famille et de prix des deux bases sont celles proposées par le game-economy-designer (`tools/validation/economy_station_models_check.py`, `PENDING`), à simuler à leur création ; l'Art ne fixe que la forme et l'emprise.

## Fichiers

- Script : `tools/blender/model_station_bases.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_station_bases.py -- . [--no-render]`
- Source : `assets/blender/decor/station_bases.blend`
- Export : `assets/models/decor/garden_igloo_a.fbx` (57 Ko) → `MET_Decor_GardenIgloo_A`
- Export : `assets/models/decor/snow_sculpture_a.fbx` (79 Ko) → `MET_Landmark_SnowSculpture_A`
- Export : `assets/models/decor/slot_pile_a.fbx` (24 Ko) → `MET_Decor_SlotPile_A`
- Image de contrôle : `assets/models/decor/station_bases_sheet.png`
- Finition Studio : `tools/blender/finish_station_bases_studio.luau` (généré, non exécuté)

## `MET_Decor_GardenIgloo_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **754** (budget 1400) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **7,69 × 5,90 × 10,06 studs** (2,15 × 1,65 × 2,82 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Decor_GardenIgloo_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Decor_GardenIgloo_A_Fabric` | 1 | Fabric | #C8282E | — |
| `MET_Decor_GardenIgloo_A_GlassDark` | 27 | Glass | #2B3A4F | — |
| `MET_Decor_GardenIgloo_A_Snow` | 272 | Snow | #F4F7FB | — |
| `MET_Decor_GardenIgloo_A_SnowShade` | 426 | Snow | #C9D6EA | — |
| `MET_Decor_GardenIgloo_A_WoodLight` | 20 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Dôme de neige à 5 assises (joints à l'ombre, `SnowShade`), tunnel d'entrée vers +Y (façade), ouverture sombre `GlassDark`, fanion rouge `Fabric` sur un bâton `WoodLight`, trois boules de neige. Collisions simples dans `Colliders` : 5 boîtes inscrites dans le dôme (couche basse en croix `Dome_Low`, `Dome_LowX`, `Dome_LowY` jusqu'à 1,2 stud, `Dome_Mid` jusqu'à 2,4, `Dome_Top` jusqu'à 3,3 ; aucun coin ne dépasse du dôme) et 1 dans le tunnel (`Tunnel`, 2,44 × 1,25 × 2,4) ; les MeshParts, les boules et le fanion ne collisionnent pas. (Avant le 2026-12-09 : aucune collision, igloo traversable.)

Collisions : dossier `Colliders`, 6 Parts invisibles (Dome_Low, Dome_LowX, Dome_LowY, Dome_Mid, Dome_Top, Tunnel) ; aucune MeshPart ne collisionne.

## `MET_Landmark_SnowSculpture_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1840** (budget 3200) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **14,00 × 32,70 × 14,00 studs** (3,92 × 9,16 × 3,92 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Landmark_SnowSculpture_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Landmark_SnowSculpture_A_Ice` | 104 | Ice | #B4D7EC | — |
| `MET_Landmark_SnowSculpture_A_Snow` | 1564 | Snow | #F4F7FB | — |
| `MET_Landmark_SnowSculpture_A_SnowShade` | 164 | Snow | #C9D6EA | — |

Pièces nommées pour le code :
- Socle de neige à deux gradins (14 × 14 puis 11,2 × 11,2 studs), plaque de glace vierge en façade (aucun texte, DEC-050) ; marmotte en sentinelle sculptée dans la neige (corps, cuisses, pieds, bras, tête, museau, oreilles), yeux et truffe de glace (`Ice`), ventre et incisives en `SnowShade`. Collisions simples dans `Colliders` : socle + boîte du corps ; toutes les MeshParts sans collision.

Collisions : dossier `Colliders`, 2 Parts invisibles (Socle, Corps) ; aucune MeshPart ne collisionne.

## `MET_Decor_SlotPile_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **88** (budget 200) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **2,47 × 0,55 × 2,30 studs** (0,69 × 0,15 × 0,64 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Decor_SlotPile_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Decor_SlotPile_A_Snow` | 40 | Snow | #F4F7FB | — |
| `MET_Decor_SlotPile_A_SnowShade` | 40 | Snow | #C9D6EA | — |

Pièces nommées pour le code :
- Petit tas de neige tassée (deux congères), sans piquet : marque d'un emplacement libre (DEC-098). Sans collision, CastShadow désactivé conseillé (jusqu'à 180 par plan).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Size Studio X × Y × Z (studs) | Limite | Triangles / budget | MeshParts |
|---|---|---|---|---|---|
| `MET_Decor_GardenIgloo_A` | base `GardenIgloo` (type `Igloo`) | 7,69 × 5,90 × 10,06 | 12 × 12 × 8 (type `Igloo`) ; économie 10 × 10 × 7 | 754 / 1400 | 6 |
| `MET_Landmark_SnowSculpture_A` | base `SnowSculpture` (type `Monument`) | 14,00 × 32,70 × 14,00 | 24 × 24 × 40 (type `Monument`) ; économie 14 × 14 × 36 | 1840 / 3200 | 4 |
| `MET_Decor_SlotPile_A` | emplacement vide (tas de neige, sans piquet) | 2,47 × 0,55 × 2,30 | plus petit que tous les types (le plus petit : borne 2 × 2) | 88 / 200 | 3 |

## Branchement

Branchement proposé (Lead, game-economy-designer) :

- `GardenIgloo` : `kitDecor("GardenIgloo", …, "Decor/MET_Decor_GardenIgloo_A")`, emprise 10 × 10 ;
- `SnowSculpture` : `Landmarks/MET_Landmark_SnowSculpture_A`, emprise 14 × 14 ;
- emplacement vide : `Decor/MET_Decor_SlotPile_A`, posé par le code au centre de chaque emplacement libre, sans collision, `CastShadow = false`, jamais sélectionnable comme objet.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Decor`) :
   - `FinishImport { name = "MET_Decor_GardenIgloo_A", folder = "Decor", x = 7.69, y = 5.9, z = 10.06, parts = 6 }`
   - `FinishImport { name = "MET_Landmark_SnowSculpture_A", folder = "Landmarks", x = 14, y = 32.7, z = 14, parts = 4 }`
   - `FinishImport { name = "MET_Decor_SlotPile_A", folder = "Decor", x = 2.47, y = 0.55, z = 2.3, parts = 3 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_station_bases_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Marmotte sculptée : formes simples arrondies (assumées pour une sculpture de neige), lisible de loin ; aucun détail fin cuit dans une carte de normales (neige unie, matériau Snow de Roblox).
- Le tas de l'emplacement vide est très léger mais répété : à mesurer en jeu avec 180 tas (MeshPart unique réutilisée, aucun script dedans).

## Résultat de l'import (2026-12-09, 14:20 à 14:40 UTC, Studio Director, accord du créateur à 14:19 UTC)

Statut : **importé dans Studio** (MET_Sandbox, version **384** du place). Pas encore vérifié en jeu.

| Objet | Asset ID | Modération |
|---|---|---|
| `MET_Decor_GardenIgloo_A` | 70543712689075 | Approved |
| `MET_Landmark_SnowSculpture_A` | 73885389543221 | Approved |
| `MET_Decor_SlotPile_A` | 123585843945003 | Approved |

- `FinishImport` :
  - igloo : 7,68 × 5,90 × 10,05 (−0,1 %) ;
  - sculpture : 14,00 × 32,70 × 14,00 ;
  - tas : 2,47 × 0,55 × 2,30.
- Rangement : `MET_Assets.Decor` pour l'igloo et le tas, `MET_Assets.Landmarks` pour la sculpture.
- Finition :
  - igloo : 1 SurfaceAppearance, 0 collision ;
  - sculpture : 0 SurfaceAppearance, 2 collisions ;
  - tas : rien.
- **À corriger par l'Art** : la fiche dit « la boîte du dôme suffit », mais aucune collision n'est posée sur l'igloo. Les joueurs le traversent tant qu'aucune boîte n'est ajoutée.
- Capture : `import-bases-studio-2026-12-09.jpg`. La sculpture se lit comme un ours : le créateur la garde ainsi (« C’est bon pour l’ours », 2026-12-09 14:19 UTC).

### Correctif des collisions de l'igloo (2026-12-09, Studio Director)
- Le dossier `Colliders`, resté vide après le premier passage, a été supprimé.
- La nouvelle finition (commit 9e5c3d3) a ensuite été appliquée.
- L'igloo a maintenant 6 Parts de collision invisibles : `Dome_Low`, `Dome_LowX`, `Dome_LowY`, `Dome_Mid`, `Dome_Top` et `Tunnel`.
- Place enregistré en **version 385**.
