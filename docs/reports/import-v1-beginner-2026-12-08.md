# Import — Terrain des débutants et tapis (`MET_School_Ground_A`, `MET_School_Carpet_A`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/CONTENU_V1.md` §3.2 (« Le terrain des débutants et son tapis (≈ 40 × 60 m, tapis de 50 m) sont une zone fixe à côté de chaque emplacement », plaque 1 à 1 500 € : « Le terrain se dame d'un coup, le tapis s'allume et se met à tourner, 2 débutants montent dessus ») et §7 n° 8 (emplacement `School_A/B` trop petit, zone absente du gabarit). Lot V1-0. Aucun texte, aucune marque.

Deux modèles : la butte damée avec son balisage (`MET_School_Ground_A`) et le tapis (`MET_School_Carpet_A`), posé par le code au repère `Carpet_1` de la butte (le même tapis resservira pour le 2e tapis de l'école niv. 2, repère `Carpet_2`). **Le relief du jeu n'est pas modifié (D2)** : la butte est un modèle posé sur le sol plat de la zone Building, comme la butte de la piste de luge (`MET_Bld_SledRun_A`). La planche montre la vue de la caméra de construction, le profil (pente de 8 %) et le bas du tapis ; silhouettes rouges = avatars de 5 studs.

## Fichiers

- Script : `tools/blender/model_v1_beginner.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_v1_beginner.py -- . [--no-render]`
- Source : `assets/blender/v1/beginner.blend`
- Export : `assets/models/v1/beginner_ground.fbx` (155 Ko) → `MET_School_Ground_A`
- Export : `assets/models/v1/beginner_carpet.fbx` (94 Ko) → `MET_School_Carpet_A`
- Image de contrôle : `assets/models/v1/beginner_sheet.png`
- Finition Studio : `tools/blender/finish_v1_beginner_studio.luau` (généré, non exécuté)

## `MET_School_Ground_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **3796** (budget 4000) |
| MeshParts | 14 |
| Size dans Studio (X × Y × Z) | **100,00 × 14,00 × 150,00 studs** (28,00 × 3,92 × 42,00 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_School_Ground_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_School_Ground_A_Bark` | 60 | Wood | #4A3222 | — |
| `MET_School_Ground_A_FabricGreen` | 24 | Fabric | #2FA84F | — |
| `MET_School_Ground_A_Fir` | 162 | Grass | #1F3B2D | — |
| `MET_School_Ground_A_Groomed_SnowShade` | 1242 | Snow | #C9D6EA | — |
| `MET_School_Ground_A_Iron` | 224 | Metal | #2A2D33 | — |
| `MET_School_Ground_A_PisteGreen` | 436 | SmoothPlastic | #2FA84F | — |
| `MET_School_Ground_A_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_School_Ground_A_Snow` | 118 | Snow | #F4F7FB | — |
| `MET_School_Ground_A_SnowPack` | 350 | Snow | #EEF3FA | — |
| `MET_School_Ground_A_SnowShade` | 60 | Snow | #C9D6EA | — |
| `MET_School_Ground_A_Timber` | 84 | Wood | #4A3020 | — |
| `MET_School_Ground_A_White` | 628 | SmoothPlastic | #F2F2EE | — |
| `MET_School_Ground_A_WoodLight` | 356 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Butte de neige damée `MET_School_Ground_A_SnowPack` (100 × 150 studs, 40 × 60 m de la carte) : replat d'arrivée de 17 studs (entrée, côté −Z Roblox), **pente régulière de 8 %** sur 108 studs, replat de départ de 13 studs à 8,64 studs de haut, talus de neige à ≈ 40° sur les côtés et à l'arrière. Surface à 0,25 stud au-dessus du sol (bord à 0) pour ne pas scintiller avec le terrain.
- Stries de damage `MET_School_Ground_A_Groomed_SnowShade` (une pièce) : « le terrain se dame d'un coup » = le code cache la pièce à la pose, puis la révèle (fondu ou balayage de `GroomFrom` à `GroomTo`).
- Balisage : 22 piquets à tête verte et corde blanche (x = ±37 studs) ; slalom d'enfants (6 piquets à boule verte) ; 2 arches légères (tube blanc, lests de fer, bandeau de toile verte) ; 3 petits sapins à l'entrée ; panneau d'entrée avec enseigne vierge `MET_School_Ground_A_Sign_WoodLight` (6,2 × 2,2 studs, repère `Sign`, SurfaceGui « Débutants » ou « Jardin des neiges ») et pastille verte (cercle des pistes vertes).
- `Carpet_1` : pivot de `MET_School_Carpet_A` (x = +33 studs) ; `Carpet_2` : place symétrique réservée au 2e tapis de l'école niv. 2 (CONTENU_V1 §3.6). `Start` (replat du haut), `Finish` (replat du bas), `Beginner_1` à `_4` (élèves sur la pente), `Instructor`, `Entrance`.
- Collisions : la pente est faite de 6 plaques inclinées à 8 % (`Slope_1..6`), plus le replat `Top`, le talus `BankBack` et les talus latéraux `BankL_*`/`BankR_*` (Parts inclinées) ; écart avec la surface visible ≤ 0,3 stud sur le dessus.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (-22,00 ; 4,60 ; -71,21) | LookVector (0 ; 0 ; -1) |
| `Carpet_1` | (33,00 ; 0,00 ; -7,00) | LookVector (0 ; 0 ; -1) |
| `Carpet_2` | (-33,00 ; 0,00 ; -7,00) | LookVector (0 ; 0 ; -1) |
| `Entrance` | (0,00 ; 0,25 ; -74,00) | LookVector (0 ; 0 ; -1) |
| `Start` | (-10,00 ; 8,89 ; 56,00) | LookVector (0 ; 0 ; -1) |
| `Finish` | (-6,00 ; 0,25 ; -64,00) | LookVector (0 ; 0 ; -1) |
| `Beginner_1` | (-14,00 ; 2,01 ; -36,00) | LookVector (0 ; 0 ; -1) |
| `Beginner_2` | (0,00 ; 3,13 ; -22,00) | LookVector (0 ; 0 ; -1) |
| `Beginner_3` | (-10,00 ; 5,21 ; 4,00) | LookVector (0 ; 0 ; -1) |
| `Beginner_4` | (4,00 ; 6,49 ; 20,00) | LookVector (0 ; 0 ; -1) |
| `Instructor` | (-4,00 ; 0,89 ; -50,00) | LookVector (0 ; 0 ; 1) |
| `GroomFrom` | (0,00 ; 0,25 ; -73,00) | LookVector (0 ; 0 ; 1) |
| `GroomTo` | (0,00 ; 8,89 ; 63,00) | LookVector (0 ; 0 ; 1) |
| `Lights_1` | (-22,00 ; 6,00 ; -72,50) | — |

Collisions : dossier `Colliders`, 25 Parts invisibles (Slope_1, Slope_2, BankL_2, BankR_2, Slope_3, BankL_3, BankR_3, Slope_4, BankL_4, BankR_4, Slope_5, BankL_5, BankR_5, Slope_6, BankL_6, BankR_6, Top, BankL_Top, BankR_Top, BankBack, Arch_1L, Arch_1R, Arch_2L, Arch_2R, SignPosts) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 1.

## `MET_School_Carpet_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2100** (budget 2500) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **11,00 × 14,00 × 134,00 studs** (3,08 × 3,92 × 37,52 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_School_Carpet_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_School_Carpet_A_Belt_Rubber` | 140 | Rubber | #1C1C1E | — |
| `MET_School_Carpet_A_Iron` | 84 | Metal | #2A2D33 | — |
| `MET_School_Carpet_A_RailLight_Light` | 280 | Neon | #FFB65C | — |
| `MET_School_Carpet_A_Red` | 12 | SmoothPlastic | #C8282E | — |
| `MET_School_Carpet_A_Rubber` | 12 | Rubber | #1C1C1E | — |
| `MET_School_Carpet_A_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_School_Carpet_A_Steel` | 1336 | Metal | #8E959C | — |
| `MET_School_Carpet_A_Yellow` | 184 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- Bande `MET_School_Carpet_A_Belt_Rubber` (3,2 studs de large, 120 studs à plat, ≈ 48 m de la carte) qui suit la butte : 8 studs à plat, la pente de 8 %, 4 studs sur le replat du haut. « Le tapis se met à tourner » : le code pose un `Beam` à texture qui défile entre les repères `Belt_0` → `Belt_1` → `Belt_2` → `Belt_3` (TextureSpeed), ou une vitesse sur les Parts de collision `Belt_1..3` (AssemblyLinearVelocity le long de la plaque).
- Bordures d'aluminium et bandeaux `MET_School_Carpet_A_RailLight_Light` (deux rubans, une pièce) : « le tapis s'allume » (le code peut les laisser en SmoothPlastic sombre avant l'achat).
- Carters jaunes d'entraînement (bas, avec tapis d'embarquement) et de renvoi (haut), pupitre de commande à bouton d'arrêt rouge, barre d'arrêt de sécurité au sommet ; galerie de 7 arceaux d'acier légers sur la moitié basse (pas de bâche).
- `RideStart`, `RideEnd` (LookVector = sens de montée), `Exit` (sortie sur le replat), `Queue_1` à `_3` (file d'attente), `Lights_1`, `Lights_2` (PointLight des carters).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Belt_0` | (0,00 ; 0,87 ; -59,00) | — |
| `Belt_1` | (0,00 ; 1,05 ; -49,00) | — |
| `Belt_2` | (0,00 ; 9,19 ; 53,00) | — |
| `Belt_3` | (0,00 ; 9,51 ; 61,00) | — |
| `RideStart` | (0,00 ; 0,85 ; -58,00) | LookVector (0 ; 0 ; 1) |
| `RideEnd` | (0,00 ; 9,49 ; 60,50) | LookVector (0 ; 0 ; 1) |
| `Exit` | (-5,00 ; 8,89 ; 63,00) | LookVector (-1 ; 0 ; 0) |
| `Queue_1` | (0,00 ; 0,25 ; -63,40) | LookVector (0 ; 0 ; 1) |
| `Queue_2` | (0,00 ; 0,25 ; -65,20) | LookVector (0 ; 0 ; 1) |
| `Queue_3` | (0,00 ; 0,25 ; -66,80) | LookVector (0 ; 0 ; 1) |
| `Lights_1` | (0,00 ; 2,85 ; -60,60) | — |
| `Lights_2` | (0,00 ; 11,49 ; 62,50) | — |

Collisions : dossier `Colliders`, 12 Parts invisibles (Belt_1, KerbL_1, KerbR_1, Belt_2, KerbL_2, KerbR_2, Belt_3, KerbL_3, KerbR_3, HousingBottom, HousingTop, Console) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 1.

## Zone proposée pour le terrain des débutants (à reporter par le Lead dans `Config/ValleyTemplate`)

- **Rectangle** (repère local de la vallée, mètres, comme `ValleyTemplate`) : **x de −150 à −110, z de −86 à −26** (40 × 60 m = 100 × 150 studs), centre **(−130 ; −56)**, modèle au **cran 0** (entrée et replat d'arrivée côté −Z, vers le village ; on monte vers la montagne). Tapis le long du bord est (x ≈ −116,8 m), de z ≈ −82,4 à −34,4.
- Pourquoi là : c'est le seul rectangle libre de 40 × 60 m du front de neige (zone `Building`, déjà plate, sans bruit) : aucun emplacement, aucune allée, aucun vestige dedans. Voisins : gare historique (−158 ; −60) à 3 m du bord ouest ; piste de luge `Sled_A` (x −109 à −101) à 1 m du bord est ; hôtel `Hotel_A` (z ≤ −91,2) à 5 m au sud ; allée A5 (z = −12, vers le télésiège) à 11 m au nord. Entre la gare d'Émile et son télésiège : l'école d'Émile renaît à côté de ses vestiges.
- Emplacements de l'école conseillés autour de cette zone (choix A/B gardé, DEC-048) : `School_A` **(−75 ; −75) au cran 6** au lieu de 18 (même place, façade tournée vers le terrain ; sortie à 24 m du bord du terrain, sans croiser `Sled_A`) ; `School_B` **(−130 ; −101) au cran 12** au lieu de (100 ; −85) (au pied du terrain, façade vers lui ; à 7,6 m de `Hotel_A`). Rien n'est sauvegardé pour l'école aujourd'hui (genre refusé par le serveur) : changer ces valeurs ne casse aucune sauvegarde. À vérifier par le Lead avec `economy_construction_spots_check.py`.
- Si le créateur préfère garder `School_B` à droite (100 ; −85) : il n'y a pas de rectangle libre de 40 × 60 m de ce côté (luge `Sled_B`, hôtel `Hotel_B`, garage `Groomer_C`, crête droite dès x = 120 au-dessus de z = 40) ; il faudrait un terrain partagé (celui-ci) ou une forme `Sculpt` de plus (régénération de la carte, accord du créateur).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.School`) :
   - `FinishImport { name = "MET_School_Ground_A", folder = "School", x = 100, y = 14, z = 150, parts = 14 }`
   - `FinishImport { name = "MET_School_Carpet_A", folder = "School", x = 11, y = 14, z = 134, parts = 9 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_v1_beginner_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates (aucune texture PBR : neige, acier, caoutchouc) ; le défilement du tapis et le damage sont des effets du code (repères fournis), non vérifiés.
- Collisions approchées : 6 plaques pour la pente (la surface visible est adoucie aux deux coudes, écart ≤ 0,3 stud) ; les talus latéraux sont des plans, un avatar qui marche sur le bord peut s'enfoncer de quelques dixièmes de stud.
- La surface est à 0,25 stud au-dessus du sol plat : si le terrain du jeu n'est pas exactement à 0 sous la zone, la neige du terrain peut percer par endroits (à voir à l'import).
