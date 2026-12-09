# Import — Véhicules de la station (planche 178) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Planche 178 « Véhicules de la station » : motoneige, quad à chenilles, minibus navette, dépanneuse de neige, chasse-neige. Peinture unie (pas de texture), roues fixes, comme les véhicules de l'arbre (lot 1).
**Réemploi** : le minibus navette reprend la géométrie de `MET_Tree_Minibus` (`build_minibus`, option galerie) ; la dameuse existe déjà (`assets/models/vehicles/groomer.fbx` et `groomer_kit`) et n'est pas refaite. La motoneige et le quad couvrent aussi les planches 02, 03 et 72 (encore « à faire » dans l'inventaire).
**Aucun logo, nom ni texte** (DEC-050) : le logo de la motoneige de la planche ressemble à une vraie marque, « ALPIKA » n'est pas le nom du jeu, l'écusson de la dépanneuse est omis ; formes génériques inventées.

## Fichiers

- Script : `tools/blender/model_vehicles_station.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_vehicles_station.py -- . [--no-render]`
- Source : `assets/blender/vehicles/vehicles_station.blend`
- Export : `assets/models/vehicles/snowmobile.fbx` (71 Ko) → `MET_Vehicle_Snowmobile`
- Export : `assets/models/vehicles/track_quad.fbx` (73 Ko) → `MET_Vehicle_TrackQuad`
- Export : `assets/models/vehicles/shuttle_van.fbx` (102 Ko) → `MET_Vehicle_ShuttleVan`
- Export : `assets/models/vehicles/tow_truck.fbx` (86 Ko) → `MET_Vehicle_TowTruck`
- Export : `assets/models/vehicles/snow_plow.fbx` (97 Ko) → `MET_Vehicle_SnowPlow`
- Image de contrôle : `assets/models/vehicles/vehicles_station_sheet.png`
- Finition Studio : `tools/blender/finish_vehicles_station_studio.luau` (généré, non exécuté)

## `MET_Vehicle_Snowmobile`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1276** (budget 1500) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **3,95 × 4,54 × 12,20 studs** (1,11 × 1,27 × 3,42 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Vehicle_Snowmobile_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Vehicle_Snowmobile_Glass` | 12 | SmoothPlastic | #FFB65C | — |
| `MET_Vehicle_Snowmobile_Iron` | 344 | Metal | #2A2D33 | — |
| `MET_Vehicle_Snowmobile_Light` | 88 | Neon | #FFB65C | — |
| `MET_Vehicle_Snowmobile_Red` | 264 | SmoothPlastic | #C8282E | — |
| `MET_Vehicle_Snowmobile_Rubber` | 240 | Rubber | #1C1C1E | — |
| `MET_Vehicle_Snowmobile_Steel` | 320 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Motoneige de service 2 places : capot **rouge**, carénages et chenille noirs, 2 skis à **poignées rouges**, suspensions à triangles, pare-brise teinté (`Glass`, transparence 0,45), selle et dossier passager, galerie arrière avec **jerrican rouge** et coffre noir. **Aucun logo ni nom** (celui de la planche ressemble à une vraie marque).
- Repères : `Seat` (pilote), `Lights_F` (phare), `Exhaust`. Collision : une boîte `Hull`. Remplace le besoin des planches 02 et 72 (motoneige) ; le traîneau de la planche 02 n'est pas fait (à demander).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat` | (0,00 ; 2,55 ; 0,80) | LookVector (0 ; 0 ; -1) |
| `Lights_F` | (0,00 ; 1,85 ; -4,60) | LookVector (0 ; 0 ; -1) |
| `Exhaust` | (0,60 ; 1,20 ; 5,90) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Hull) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HalfLength` = 5.75.

## `MET_Vehicle_TrackQuad`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1504** (budget 1800) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **4,94 × 5,22 × 8,44 studs** (1,38 × 1,46 × 2,36 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Vehicle_TrackQuad_Amber` | 28 | Neon | #FFA41C | — |
| `MET_Vehicle_TrackQuad_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Vehicle_TrackQuad_Iron` | 460 | Metal | #2A2D33 | — |
| `MET_Vehicle_TrackQuad_Light` | 88 | Neon | #FFB65C | — |
| `MET_Vehicle_TrackQuad_Rubber` | 228 | Rubber | #1C1C1E | — |
| `MET_Vehicle_TrackQuad_Steel` | 336 | Metal | #8E959C | — |
| `MET_Vehicle_TrackQuad_Yellow` | 356 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- Quad de service **à chenilles** : 4 chenilles triangulaires (caoutchouc, galets d'acier, flasques noirs, moyeu jaune), garde-boue et capot **jaunes**, châssis noir, selle, guidon et rétroviseurs, **porte-bagages** avant et arrière, pare-buffle et treuil, coffre arrière, **arceau** et gyrophare orange (`Amber`, Neon). Aucun logo.
- Repères : `Seat`, `Lights_F`, `Exhaust`. Collision : une boîte `Hull`. Couvre la planche 03 (quad de service).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat` | (0,00 ; 3,05 ; 0,60) | LookVector (0 ; 0 ; -1) |
| `Lights_F` | (0,00 ; 2,40 ; -4,00) | LookVector (0 ; 0 ; -1) |
| `Exhaust` | (0,80 ; 1,60 ; 4,00) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Hull) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HalfLength` = 4.4.

## `MET_Vehicle_ShuttleVan`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2280** (budget 3400) |
| MeshParts | 10 |
| Size dans Studio (X × Y × Z) | **8,62 × 10,93 × 19,04 studs** (2,41 × 3,06 × 5,33 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Vehicle_ShuttleVan_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Vehicle_ShuttleVan_CarBlue` | 112 | SmoothPlastic | #2C5AA0 | — |
| `MET_Vehicle_ShuttleVan_GlassDark` | 144 | Glass | #2B3A4F | — |
| `MET_Vehicle_ShuttleVan_Iron` | 964 | Metal | #2A2D33 | — |
| `MET_Vehicle_ShuttleVan_Light` | 88 | Neon | #FFB65C | — |
| `MET_Vehicle_ShuttleVan_Red` | 108 | SmoothPlastic | #C8282E | — |
| `MET_Vehicle_ShuttleVan_Rubber` | 208 | Rubber | #1C1C1E | — |
| `MET_Vehicle_ShuttleVan_Steel` | 168 | Metal | #8E959C | — |
| `MET_Vehicle_ShuttleVan_Timber` | 88 | Wood | #4A3020 | — |
| `MET_Vehicle_ShuttleVan_White` | 392 | SmoothPlastic | #F2F2EE | — |

Pièces nommées pour le code :
- Demi-longueur hors pare-chocs : **9,50 studs** (attribut `HalfLength`) ; avant = LookVector (−Z Roblox).
- `Door_1` : point au sol à 1,5 stud de la porte des voyageurs (côté droit, +X), tourné vers l'extérieur : les skieurs descendent là (~10 visibles, DEC-073).
- `Lights_FL` / `Lights_FR` : phares (SpotLight ≤ 20 studs si le code les allume) ; `Exhaust` : fumée froide au démarrage.
- Collision : une seule Part `Hull` (boîte de la caisse) pour le véhicule garé ; le code peut la désactiver pendant le trajet (PivotTo côté client, comme le petit train). Roues fixes (non séparées).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Door_1` | (5,10 ; 0,00 ; -2,40) | LookVector (1 ; 0 ; 0) |
| `Lights_FL` | (-2,00 ; 3,80 ; -9,30) | LookVector (0 ; 0 ; -1) |
| `Lights_FR` | (2,00 ; 3,80 ; -9,30) | LookVector (0 ; 0 ; -1) |
| `Exhaust` | (-2,20 ; 1,25 ; 9,55) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Hull) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HalfLength` = 9.5.

## `MET_Vehicle_TowTruck`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1736** (budget 4000) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **8,30 × 9,58 × 21,90 studs** (2,32 × 2,68 × 6,13 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Vehicle_TowTruck_Amber` | 176 | Neon | #FFA41C | — |
| `MET_Vehicle_TowTruck_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Vehicle_TowTruck_GlassDark` | 36 | Glass | #2B3A4F | — |
| `MET_Vehicle_TowTruck_Iron` | 572 | Metal | #2A2D33 | — |
| `MET_Vehicle_TowTruck_Light` | 88 | Neon | #FFB65C | — |
| `MET_Vehicle_TowTruck_Red` | 216 | SmoothPlastic | #C8282E | — |
| `MET_Vehicle_TowTruck_Rubber` | 208 | Rubber | #1C1C1E | — |
| `MET_Vehicle_TowTruck_Steel` | 184 | Metal | #8E959C | — |
| `MET_Vehicle_TowTruck_Yellow` | 248 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- Demi-longueur hors pare-chocs : **10,90 studs** (attribut `HalfLength`) ; avant = LookVector (−Z Roblox).
- `Door_1` : point au sol à 1,5 stud de la porte des voyageurs (côté droit, +X), tourné vers l'extérieur : les skieurs descendent là (~10 visibles, DEC-073).
- `Lights_FL` / `Lights_FR` : phares (SpotLight ≤ 20 studs si le code les allume) ; `Exhaust` : fumée froide au démarrage.
- Collision : une seule Part `Hull` (boîte de la caisse) pour le véhicule garé ; le code peut la désactiver pendant le trajet (PivotTo côté client, comme le petit train). Roues fixes (non séparées).
- Dépanneuse de neige : pick-up 4×4 **jaune**, cabine 2 places, rampe de 4 gyrophares orange (`Amber`), caisse de service à coffres, **chevrons rouges** sur les flancs, **grue** (tourelle, flèche, vérin, câble, crochet) et potence de remorquage basse, pare-buffle et treuil. **Aucun écusson ni texte** (celui de la planche est omis).
- Le repère `Door_1` est le point au sol devant la portière droite (pas de voyageurs).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Door_1` | (5,00 ; 0,00 ; -3,00) | LookVector (1 ; 0 ; 0) |
| `Lights_FL` | (-2,70 ; 3,90 ; -9,95) | LookVector (0 ; 0 ; -1) |
| `Lights_FR` | (2,70 ; 3,90 ; -9,95) | LookVector (0 ; 0 ; -1) |
| `Exhaust` | (-2,00 ; 1,60 ; 9,80) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Hull) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HalfLength` = 10.9.

## `MET_Vehicle_SnowPlow`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2100** (budget 5000) |
| MeshParts | 10 |
| Size dans Studio (X × Y × Z) | **14,16 × 12,20 × 36,68 studs** (3,96 × 3,42 × 10,27 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Vehicle_SnowPlow_Amber` | 132 | Neon | #FFA41C | — |
| `MET_Vehicle_SnowPlow_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Vehicle_SnowPlow_GlassDark` | 36 | Glass | #2B3A4F | — |
| `MET_Vehicle_SnowPlow_Iron` | 708 | Metal | #2A2D33 | — |
| `MET_Vehicle_SnowPlow_Light` | 88 | Neon | #FFB65C | — |
| `MET_Vehicle_SnowPlow_Orange` | 336 | SmoothPlastic | #E8772E | — |
| `MET_Vehicle_SnowPlow_Red` | 120 | SmoothPlastic | #C8282E | — |
| `MET_Vehicle_SnowPlow_Rubber` | 312 | Rubber | #1C1C1E | — |
| `MET_Vehicle_SnowPlow_Steel` | 312 | Metal | #8E959C | — |
| `MET_Vehicle_SnowPlow_White` | 48 | SmoothPlastic | #F2F2EE | — |

Pièces nommées pour le code :
- Demi-longueur hors pare-chocs : **15,00 studs** (attribut `HalfLength`) ; avant = LookVector (−Z Roblox).
- `Door_1` : point au sol à 1,5 stud de la porte des voyageurs (côté droit, +X), tourné vers l'extérieur : les skieurs descendent là (~10 visibles, DEC-073).
- `Lights_FL` / `Lights_FR` : phares (SpotLight ≤ 20 studs si le code les allume) ; `Exhaust` : fumée froide au démarrage.
- Collision : une seule Part `Hull` (boîte de la caisse) pour le véhicule garé ; le code peut la désactiver pendant le trajet (PivotTo côté client, comme le petit train). Roues fixes (non séparées).
- Chasse-neige : camion **6×6 orange**, capot court, cabine 2 places, échappement vertical, rampe de 3 gyrophares, **benne saleuse** à renforts et bâche grise, épandeur arrière, bandes rouges et blanches, **lame biaise** courbe (versoir orange, couteau d'acier, chandelles de repérage) sur son bâti. Aucun logo ni texte.
- Lame : partie fixe du modèle (pas de groupe animable) ; elle dépasse l'avant de 4 studs et déborde de 3 studs à gauche et à droite : la boîte `Hull` ne couvre que le camion, une 2e boîte `Blade` couvre la lame.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Door_1` | (5,70 ; 0,00 ; -6,00) | LookVector (1 ; 0 ; 0) |
| `Lights_FL` | (-3,00 ; 5,90 ; -12,70) | LookVector (0 ; 0 ; -1) |
| `Lights_FR` | (3,00 ; 5,90 ; -12,70) | LookVector (0 ; 0 ; -1) |
| `Exhaust` | (3,75 ; 11,60 ; -4,00) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Hull, Blade) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HalfLength` = 15.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |
|---|---|---|---|---|
| `MET_Vehicle_Snowmobile` | Motoneige de service (planches 178, 02, 72) | 3,95 × 4,54 × 12,20 | 1276 / 1500 | 7 |
| `MET_Vehicle_TrackQuad` | Quad à chenilles (planches 178, 03) | 4,94 × 5,22 × 8,44 | 1504 / 1800 | 7 |
| `MET_Vehicle_ShuttleVan` | Minibus navette : géométrie de `MET_Tree_Minibus` + galerie, bande bleu nuit | 8,62 × 10,93 × 19,04 | 2280 / 3400 | 10 |
| `MET_Vehicle_TowTruck` | Dépanneuse de neige (pick-up à grue) | 8,30 × 9,58 × 21,90 | 1736 / 4000 | 9 |
| `MET_Vehicle_SnowPlow` | Chasse-neige (camion 6×6, lame et saleuse) | 14,16 × 12,20 × 36,68 | 2100 / 5000 | 10 |

Total : 8896 triangles. Y = hauteur ; Z = longueur (avant vers −Z).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Vehicles`) :
   - `FinishImport { name = "MET_Vehicle_Snowmobile", folder = "Vehicles", x = 3.95, y = 4.54, z = 12.2, parts = 7 }`
   - `FinishImport { name = "MET_Vehicle_TrackQuad", folder = "Vehicles", x = 4.94, y = 5.22, z = 8.44, parts = 7 }`
   - `FinishImport { name = "MET_Vehicle_ShuttleVan", folder = "Vehicles", x = 8.62, y = 10.93, z = 19.04, parts = 10 }`
   - `FinishImport { name = "MET_Vehicle_TowTruck", folder = "Vehicles", x = 8.3, y = 9.58, z = 21.9, parts = 9 }`
   - `FinishImport { name = "MET_Vehicle_SnowPlow", folder = "Vehicles", x = 14.16, y = 12.2, z = 36.68, parts = 10 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_vehicles_station_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `CarBlue`, `Screen`, `Chalk`, `Brass`, `Fire`, `Amber` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Chaînes à neige, traîneau de la motoneige (planche 02) et bagages détaillés : non faits (à demander si utiles).
- Transparence du pare-brise de la motoneige (`Glass`, 0,45) posée par la finition ; gyrophares `Amber` en Neon (à animer par le code si besoin).

## Résultat de l'import (Studio Director, 2026-12-09, « oui » du créateur à 11:27 UTC)

Statut : **importé dans Studio** (MET_Sandbox, v370). Envois (tous « Approved ») : Snowmobile 123224757918721, TrackQuad 116633386783394, ShuttleVan 89312626786748, TowTruck 84610964595439, SnowPlow 97306595124495. `FinishImport` : tailles conformes (écart max 0,01 stud), MeshParts 7, 7, 10, 9, 10 comme prévu, rangement `ReplicatedStorage.MET_Assets.Vehicles`. Finition : 1 Part de collision par véhicule (2 pour le chasse-neige), 3 à 4 repères. Capture (façades vers −Z) : `docs/reports/import-vehicles-station-studio-2026-12-09.jpg`.
