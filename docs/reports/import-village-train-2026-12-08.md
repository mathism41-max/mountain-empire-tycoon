# Import — Petit train du village (`MET_Village_Train_Loco`, `MET_Village_Train_Car`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Train`, locomotive de montagne + voiture répétée ×2 / ×3, 12 × 40 studs, 6 000 triangles pour locomotive + 3 voitures) ; plaques 2 (le train s'arrête), 7 (plus de monde), 13 (3e voiture). Inspiration : planche 48 (automotrice rouge à deux cabines, voiture crème et rouge) ; aucun numéro, aucun nom, aucune marque.

Deux modèles : `MET_Village_Train_Loco` (automotrice à deux cabines : on n'a jamais à la retourner) et `MET_Village_Train_Car` (posée 1, 2 ou 3 fois par le code). Pivot de chacun = **milieu des deux bogies, au niveau du dessus du rail** ; LookVector = sens de marche ; géométrie symétrique, donc `FinishImport` (centre de la boîte, au sol) donne exactement ce pivot.

## Fichiers

- Script : `tools/blender/model_village_train.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_train.py -- . [--no-render]`
- Source : `assets/blender/village/train.blend`
- Export : `assets/models/village/train_loco.fbx` (87 Ko) → `MET_Village_Train_Loco`
- Export : `assets/models/village/train_car.fbx` (63 Ko) → `MET_Village_Train_Car`
- Image de contrôle : `assets/models/village/train_sheet.png`
- Finition Studio : `tools/blender/finish_village_train_studio.luau` (généré, non exécuté)

## `MET_Village_Train_Loco`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2168** (budget 2200) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **10,70 × 15,40 × 19,20 studs** (3,00 × 4,31 × 5,38 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Train_Loco_Cream` | 36 | SmoothPlastic | #E6DCC3 | — |
| `MET_Village_Train_Loco_Glass` | 240 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Train_Loco_Iron` | 968 | Metal | #2A2D33 | — |
| `MET_Village_Train_Loco_Light` | 120 | Neon | #FFB65C | — |
| `MET_Village_Train_Loco_Red` | 44 | SmoothPlastic | #C8282E | — |
| `MET_Village_Train_Loco_Snow` | 108 | Snow | #F4F7FB | — |
| `MET_Village_Train_Loco_Steel` | 572 | Metal | #8E959C | — |
| `MET_Village_Train_Loco_White` | 80 | SmoothPlastic | #F2F2EE | — |

Pièces nommées pour le code :
- Demi-longueur hors tampons : **9,60 studs** (attribut `HalfLength`) ; écartement **4,00 studs** entre axes des rails (attribut `Gauge`).
- `_Light` : 3 feux à chaque bout (Neon) ; `Lights_1` à `Lights_3` = bout avant (+LookVector), `Lights_4` à `Lights_6` = bout arrière. Pour un phare : une SpotLight sur `Lights_1` (≤ 16 studs).
- `_Glass` : vitres chaudes #FFB65C (cabines et compartiment éclairés).
- Aucune collision (train animé côté client : il ne doit pas pousser les joueurs).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_5` | (-3,00 ; 4,90 ; 8,80) | LookVector (0 ; 0 ; 1) |
| `Lights_6` | (3,00 ; 4,90 ; 8,80) | LookVector (0 ; 0 ; 1) |
| `Lights_4` | (0,00 ; 11,75 ; 8,80) | LookVector (0 ; 0 ; 1) |
| `Lights_2` | (-3,00 ; 4,90 ; -8,80) | LookVector (0 ; 0 ; -1) |
| `Lights_3` | (3,00 ; 4,90 ; -8,80) | LookVector (0 ; 0 ; -1) |
| `Lights_1` | (0,00 ; 11,75 ; -8,80) | LookVector (0 ; 0 ; -1) |
| `Coupler_Front` | (0,00 ; 3,05 ; -9,60) | LookVector (0 ; 0 ; -1) |
| `Coupler_Rear` | (0,00 ; 3,05 ; 9,60) | LookVector (0 ; 0 ; 1) |
| `Door_1` | (6,00 ; 0,00 ; -4,90) | LookVector (1 ; 0 ; 0) |
| `Door_2` | (-6,00 ; 0,00 ; -4,90) | LookVector (-1 ; 0 ; 0) |
| `Door_3` | (6,00 ; 0,00 ; 4,90) | LookVector (1 ; 0 ; 0) |
| `Door_4` | (-6,00 ; 0,00 ; 4,90) | LookVector (-1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HalfLength` = 9.6, `Gauge` = 4.

## `MET_Village_Train_Car`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1260** (budget 1270) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **10,70 × 13,99 × 23,00 studs** (3,00 × 3,92 × 6,44 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Train_Car_Cream` | 12 | SmoothPlastic | #E6DCC3 | — |
| `MET_Village_Train_Car_Glass` | 192 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Train_Car_Iron` | 584 | Metal | #2A2D33 | — |
| `MET_Village_Train_Car_Red` | 12 | SmoothPlastic | #C8282E | — |
| `MET_Village_Train_Car_Rubber` | 24 | Rubber | #1C1C1E | — |
| `MET_Village_Train_Car_Snow` | 32 | Snow | #F4F7FB | — |
| `MET_Village_Train_Car_Steel` | 404 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Demi-longueur hors tampons : **11,50 studs** (attribut `HalfLength`).
- `_Cream` : caisse haute crème (clé ajoutée au kit, couleur posée par la finition) ; caisse basse `_Red` comme la locomotive.
- Aucune collision (train animé côté client).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Coupler_Front` | (0,00 ; 3,05 ; -11,50) | LookVector (0 ; 0 ; -1) |
| `Coupler_Rear` | (0,00 ; 3,05 ; 11,50) | LookVector (0 ; 0 ; 1) |
| `Door_1` | (6,00 ; 0,00 ; -8,90) | LookVector (1 ; 0 ; 0) |
| `Door_2` | (-6,00 ; 0,00 ; -8,90) | LookVector (-1 ; 0 ; 0) |
| `Door_3` | (6,00 ; 0,00 ; 8,90) | LookVector (1 ; 0 ; 0) |
| `Door_4` | (-6,00 ; 0,00 ; 8,90) | LookVector (-1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HalfLength` = 11.5, `Gauge` = 4.

## Voie et attelage (pour le Lead et le futur module de voie)

- **Écartement : 4 studs entre axes des rails** (roues à x = ±2 du pivot), sommet du rail à y = 0 du pivot, comme l'origine du portail de tunnel (« niveau du rail »). Le module de voie `MET_Village_TrackTunnel` (§9) reprendra ces cotes : rails à ±2 studs de l'axe, champignon 0,3 stud, traverses de 6,8 × 0,8 studs.
- Largeur de caisse 10,4 studs (gabarit du portail : 12 × 16 ; pantographe replié à 15,5 studs).
- **Chaîner les véhicules** : distance entre pivots = `HalfLength` du véhicule de devant + `HalfLength` de celui de derrière (tampons au contact). Locomotive puis voitures vers l'arrière (−LookVector). Repères `Coupler_Front` / `Coupler_Rear` au centre des attelages.
- Longueur hors tampons : locomotive + 1 voiture ≈ 41 studs (commande : 40), + 3 voitures ≈ 85 studs. Le quai de la gare mesure 64 studs : avec 3 voitures, la locomotive et la 1re voiture s'arrêtent le long du quai (choix de mise en scène, comme une vraie gare de montagne), ou le code centre la rame.
- `Door_1` à `Door_4` : points au sol à 1 stud des portes (2 de chaque côté), tournés vers l'extérieur : les voyageurs apparaissent là, du côté du quai.
- Animation côté client (§10 : 0 octet réseau) : `PivotTo` le long de l'axe de la voie ; roues non séparées (trop petites pour être vues tourner à 20 studs/s).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_Train_Loco", folder = "Village", x = 10.7, y = 15.4, z = 19.2, parts = 8 }`
   - `FinishImport { name = "MET_Village_Train_Car", folder = "Village", x = 10.7, y = 13.99, z = 23, parts = 7 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_train_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : la clé `Cream` (train) est ajoutée à `met_kit.PALETTE` et à `tools/blender/apply_palette_studio.luau` (régénéré) ; la copie Studio `tools/studio/ApplyPalette.luau` n'est pas modifiée (le script de finition pose la couleur lui-même, ApplyPalette affiche seulement un avertissement « clé inconnue » pour `_Cream`).
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates (aucune texture PBR : peinture lisse, comme un vrai matériel roulant) ; occlusion ambiante non cuite.
- Les rails et traverses de la planche sont un aperçu (rendu seulement), pas le module de voie.
- Roues fixes (pas de pièces séparées pour les faire tourner) : à ajouter seulement si le créateur le demande.
