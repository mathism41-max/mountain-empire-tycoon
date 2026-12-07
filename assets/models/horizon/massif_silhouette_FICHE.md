# Fiche d'import — Silhouette du massif relief-3 (`MET_Horizon_Massif_*`)

Généré le 2026-12-08 par `tools/blender/model_massif_silhouette.py` (Blender 5.3 headless) sur le relief **relief-3** (`tools/blender/massif_relief.py`, contrôlé par `py -I tools/studio/check_relief_sync.py`). Statut : **généré et exporté** ; FBX **relu** dans une scène vide (triangles, positions, tailles et sondes ci-dessous mesurés sur le FBX relu). **Pas importé** : la silhouette en place dans `Workspace.MET_Map.Horizon.MassifSilhouetteMesh` est l'ancienne (relief-1, asset 125932037538758, importée le 2026-12-07).

## But

En qualité graphique moyenne et basse, le moteur ne dessine plus le terrain au-delà d'environ 700 à 1 500 studs : le massif disparaît et l'on voit une crête coupée nette. Ce maillage reproduit le relief de **toute la carte** et reste **partout sous la surface du terrain** (dans le maillage : neige ≥ 6 studs, roche ≥ 4 studs dessous ; dans Studio, abaissé en plus de 12 studs : neige ≥ 18, roche ≥ 16). Depuis le relief modelé (replat du grand chalet, rampe, village, tranchée et portails), l'ancienne silhouette relief-1 dépasse du terrain (mesuré ci-dessous) et le jeu la masque près de ces zones ; celle-ci suit le relief relief-3 : avec l'attribut `ReliefVersion = "relief-3"` sur le Model, le jeu ne la masque plus (`SilhouetteRules.MaskZones`).

| Élément | Valeur |
|---|---|
| Source | `assets/blender/horizon/massif_silhouette.blend` (régénérable, aucun réglage à la main) |
| Export | `assets/models/horizon/massif_silhouette.fbx` (632 Ko) — aperçus `massif_silhouette_valley1.png` (vue du spawn de la vallée 1 vers le sommet), `massif_silhouette_top.png` (vue de dessus) |
| Reproduire | `blender --background --factory-startup --python tools/blender/model_massif_silhouette.py -- .` (tout) ; `--finish-only` : seulement cette fiche et le script de finition ; sonde seule : `tools/blender/check_massif_silhouette_zones.py -- . <fbx>` |
| Relief | `tools/blender/massif_relief.py` (relief-3) : miroir de BuildMountain (RELIEF + Sculpt des 6 vallées + massif + bord), bruit `math.noise` porté. Sommet de la carte calculé : **813,7 studs** en (-470 ; 62) |
| Triangles (FBX relu) | **25019** au total, 20 MeshParts ; **max 3507 par module** (budget 4000, Art Bible §23) — OK |
| Taille | 10 modules (3 rangées de 3, 4 et 3) ; plus grande pièce 1 961,3 studs (limite 2 048) — OK |
| Sous le terrain, toute la carte (60 000 rayons verticaux au hasard, avant l'abaissement Studio) | neige : écart max -6,01 studs (exigé ≤ −6) ; roche : -4,03 studs (exigé ≤ −4) ; points sans maillage : 0 — OK |
| Roche | surcouche `RockFar` relevée de 2 studs sur les triangles dont plus de 50 % des colonnes sont en Rock, Slate ou Basalt (règle `materialAt`) ; 14,3 % des colonnes de la carte sont rocheuses |
| Orientation | toutes les faces vers le haut (vers l'extérieur pour la jupe du bord de carte) ; un seul côté visible, comme le terrain |

## Sonde des zones modelées (hors Studio, `check_massif_silhouette_zones.py`)

Grille fine dans les 6 vallées (pas 0,8 m ; 1,6 m au village), rayons verticaux sur le FBX relu ; dessus du maillage **abaissé de 12 studs comme dans la place**. Valeurs en studs, négatif = sous le terrain. « Colonnes » = comparé à la surface interpolée entre les centres de colonnes de voxels (valeurs écrites par BuildMountain ; exigé ≤ −18 neige, ≤ −16 roche) ; « formule » = comparé à la formule continue du relief (information : entre deux colonnes elle peut passer un peu sous l'interpolation) ; « prudent » = comparé à la surface la plus basse à 4 studs autour (lissage des voxels, pied des façades) : doit rester **négatif**.

| Zone (6 vallées) | Points | Neige colonnes / formule | Roche colonnes / formule | Prudent | Pire vallée (prudent) | Résultat |
|---|---|---|---|---|---|---|
| replat | 158166 | -17,99 / -17,32 | -16,04 / -15,59 | -10,16 | 4 (-10,16) | OK |
| rampe | 65154 | -17,95 / -17,36 | -16,21 / -15,60 | -11,97 | 6 (-11,97) | OK |
| village | 236430 | -18,03 / -17,97 | -16,07 / -15,97 | -10,64 | 1 (-10,64) | OK |
| portail ouest | 25704 | -18,01 / -17,98 | -16,01 / -15,98 | -5,80 | 2 (-5,80) | OK |
| portail est | 25704 | -18,04 / -17,99 | -16,52 / -16,35 | -6,66 | 4 (-6,66) | OK |

Pour comparaison, l'ancienne silhouette relief-1 (asset 125932037538758) sur le même relief relief-3, même sonde (prudent, studs ; positif = au-dessus du terrain) : replat **+442** ; rampe **+254** ; village **+54** ; portail ouest **+50** ; portail est **+56**.

## Pièces et placement exact (studs, repère monde de BuildMountain)

**Position** = centre de la boîte englobante mesuré sur le FBX relu. Le script de finition pose `CFrame.new(Position − (0, sink, 0)) * CFrame.Angles(0, math.pi, 0)` avec sink = 12 studs (colonne « Y dans Studio »), ou l'abaissement plus fort mesuré sur l'ancienne silhouette s'il a été augmenté à la main. Le demi-tour se fait autour du centre : X, Z et Size sont inchangés.

| MeshPart | Triangles | Position (X, Y, Z) | Y dans Studio | Size (X, Y, Z) |
|---|---|---|---|---|
| `MET_Horizon_Massif_R1C1_RockFar` | 150 | -1 449,3 ; 75,2 ; -1 841,9 | 63,2 | 1 449,3 × 302,7 × 1 722,4 |
| `MET_Horizon_Massif_R1C1_SnowFar` | 1657 | -1 449,3 ; 41,5 ; -1 961,3 | 29,5 | 1 449,3 × 375,1 × 1 961,3 |
| `MET_Horizon_Massif_R1C2_RockFar` | 432 | 0,0 ; 68,0 ; -1 866,0 | 56,0 | 1 449,3 × 307,4 × 1 770,7 |
| `MET_Horizon_Massif_R1C2_SnowFar` | 1557 | 0,0 ; 36,9 ; -1 961,3 | 24,9 | 1 449,3 × 365,7 × 1 961,3 |
| `MET_Horizon_Massif_R1C3_RockFar` | 133 | 1 449,3 ; 60,8 ; -1 832,9 | 48,8 | 1 449,3 × 292,9 × 1 704,5 |
| `MET_Horizon_Massif_R1C3_SnowFar` | 1772 | 1 449,3 ; 41,5 ; -1 961,3 | 29,5 | 1 449,3 × 375,0 × 1 961,3 |
| `MET_Horizon_Massif_R2C1_RockFar` | 733 | -1 630,5 ; 351,6 ; -0,0 | 339,6 | 1 087,0 × 545,4 × 1 961,3 |
| `MET_Horizon_Massif_R2C1_SnowFar` | 2590 | -1 630,5 ; 238,2 ; -0,0 | 226,2 | 1 087,0 × 768,3 × 1 961,3 |
| `MET_Horizon_Massif_R2C2_RockFar` | 1392 | -543,5 ; 433,9 ; -0,0 | 421,9 | 1 087,0 × 710,5 × 1 961,3 |
| `MET_Horizon_Massif_R2C2_SnowFar` | 2115 | -543,5 ; 431,9 ; -0,0 | 419,9 | 1 087,0 × 710,5 × 1 961,3 |
| `MET_Horizon_Massif_R2C3_RockFar` | 1317 | 543,5 ; 396,5 ; -0,0 | 384,5 | 1 087,0 × 635,7 × 1 961,3 |
| `MET_Horizon_Massif_R2C3_SnowFar` | 2104 | 543,5 ; 394,5 ; -0,0 | 382,5 | 1 087,0 × 635,7 × 1 961,3 |
| `MET_Horizon_Massif_R2C4_RockFar` | 680 | 1 630,5 ; 298,1 ; -0,0 | 286,1 | 1 087,0 × 430,4 × 1 961,3 |
| `MET_Horizon_Massif_R2C4_SnowFar` | 2537 | 1 630,5 ; 185,1 ; -0,0 | 173,1 | 1 087,0 × 662,1 × 1 961,3 |
| `MET_Horizon_Massif_R3C1_RockFar` | 152 | -1 449,3 ; 74,3 ; 1 893,9 | 62,3 | 1 449,3 × 296,6 × 1 826,6 |
| `MET_Horizon_Massif_R3C1_SnowFar` | 1779 | -1 449,3 ; 39,0 ; 1 961,3 | 27,0 | 1 449,3 × 369,9 × 1 961,3 |
| `MET_Horizon_Massif_R3C2_RockFar` | 450 | 0,0 ; 64,9 ; 1 882,6 | 52,9 | 1 449,3 × 305,2 × 1 803,8 |
| `MET_Horizon_Massif_R3C2_SnowFar` | 1589 | 0,0 ; 37,5 ; 1 961,3 | 25,5 | 1 449,3 × 367,1 × 1 961,3 |
| `MET_Horizon_Massif_R3C3_RockFar` | 145 | 1 449,3 ; 66,4 ; 1 865,1 | 54,4 | 1 449,3 × 296,1 × 1 768,9 |
| `MET_Horizon_Massif_R3C3_SnowFar` | 1735 | 1 449,3 ; 46,0 ; 1 961,3 | 34,0 | 1 449,3 × 384,0 × 1 961,3 |

## Réglages dans Studio (posés par `tools/blender/finish_massif_silhouette_studio.luau`)

- Model `MassifSilhouetteMesh` dans `Workspace.MET_Map.Horizon`, **attribut `ReliefVersion = "relief-3"`** (le script refuse de tourner si `MET_Map.ReliefVersion` est différent).
- **Recopié depuis l'actuel `Horizon.MassifSilhouetteMesh`** (pièce par pièce, même nom) : `Color`, `Material`, `MaterialVariant`, `Transparency`, `Reflectance`, `CastShadow`, `CanCollide`, `CanQuery`, `CanTouch`, `Anchored`, `Locked`, `RenderFidelity`, `CollisionFidelity`, attributs, tags ; sur le Model : `ModelStreamingMode`, `LevelOfDetail`, attributs (sauf `ReliefVersion`), tags. `DoubleSided` ne se règle qu'à l'import : un écart est seulement signalé.
- Valeurs attendues (celles de l'import du 2026-12-07, posées par défaut avant la recopie) : Model **ModelStreamingMode = Persistent**, **LevelOfDetail = Disabled** ; chaque MeshPart Anchored, **CanCollide / CanQuery / CanTouch = false**, **CastShadow = false**, **RenderFidelity = Precise**, SmoothPlastic, `SnowFar` #DCE6F3 / `RockFar` #4E596B (DEC-046, Art Bible §27.5).
- **Abaissement** : 12 studs, ou celui mesuré sur l'ancienne silhouette s'il est plus fort et identique sur toutes ses pièces (Y d'origine dans `massif_silhouette_relief1_parts.json`).
- L'ancienne silhouette part dans **`ServerStorage.MET_Backup.MassifSilhouetteMesh_relief-1`** (retour arrière) ; à supprimer après l'accord du créateur.

## Import pas à pas (Studio Director, DEC-025, accord du créateur requis)

1. **MET_Sandbox**, mode Édition, carte régénérée en relief-3 : enregistrer une copie de la place (ou noter la version).
2. **Sonde (lecture seule)** : coller `tools/blender/probe_massif_relief_studio.luau` dans la barre de commande. Attendu : `ReliefVersion relief-3`, bruit < 1e-6, aucun point hors tolérance (3 studs sur terrain doux, un peu plus sur pente, fixé point par point ; 138 points dont replat, rampe, village, tranchée, parvis et crête des portails des 6 vallées), puis « Relief conforme ». Le point historique du sommet (−425 ; 75) est attendu à **701,9** studs (et non plus 895 : voir Limites). Sinon **ne pas importer**, renvoyer la sortie à l'Art.
3. **Import** Open Cloud de `assets/models/horizon/massif_silhouette.fbx` (un seul envoi), puis insertion dans la place ; le Model doit contenir **20 MeshParts** `MET_Horizon_Massif_R?C?_SnowFar / _RockFar` (unité Mètre, pièces non fusionnées).
4. **Finition** : sélectionner le Model importé, coller `tools/blender/finish_massif_silhouette_studio.luau`. Attendu dans la sortie : « 20 MeshPart(s) placées (attendu 20), réglages recopiés sur 20, manquantes 0, inconnues 0, abaissement 12,00 studs » (ou plus si l'ancienne était plus basse), « Attribut ReliefVersion = relief-3 ; ancienne silhouette : ServerStorage.MET_Backup.MassifSilhouetteMesh_relief-1 », aucune ligne « Propriété non recopiée » (si `RenderFidelity` ou `CollisionFidelity` y figure, la régler à la main comme sur l'ancienne).
5. **Contrôle** : `workspace.MET_Map.Horizon.MassifSilhouetteMesh:GetAttribute("ReliefVersion")` = `"relief-3"` ; une seule `MassifSilhouetteMesh` dans `Horizon`. Ctrl + S.
6. **Captures** (éclairage Realistic), qualité **maximale** (le maillage ne doit jamais se voir), **moyenne** et **basse** : spawn de la vallée 1 vers le sommet ; replat du grand chalet ; haut de la rampe ; village vers la tranchée et un portail ; vérifier qu'aucune pièce ne perce la neige et que le relief est à l'endroit. En Play, le masque local ne doit plus rien cacher (attributs égaux).
7. **Retour arrière** : Ctrl + Z juste après le script ; sinon remettre `ServerStorage.MET_Backup.MassifSilhouetteMesh_relief-1` dans `Horizon` sous le nom `MassifSilhouetteMesh` et retirer la nouvelle.

## Limites

- Le relief est recopié de `BuildMountain.luau` : **toute modification du relief impose de relancer ce script** (et de ré-importer) ; `check_relief_sync.py` doit être vert avant.
- La surface rendue par le moteur (lissage des voxels) peut s'écarter de quelques studs des hauteurs de colonnes sur les arêtes vives et au pied des façades des portails : la sonde « prudent » en tient compte (4 studs autour), la marge totale est de 18 studs pour la neige. Non mesuré dans Studio en qualité basse.
- Constat sur le miroir du relief (relief-3) : le sommet naturel du massif, 895,2 studs en (−425 ; 75), est ramené à **701,9 studs** par le relief modelé (talus de déblai autour du replat de la vallée 5, au nord ; plafond calculé 279,2 m au-dessus des fronts de neige) ; le point le plus haut de la carte devient 813,7 studs en (-470 ; 62). La silhouette suit ce relief ; la sonde Studio le confirme ou l'infirme (point « carte (-425, 75) »).
- Le demi-tour Y compense l'importeur 3D (constaté le 2026-12-07) : mêmes axes FBX que l'export précédent, à revérifier par capture.
- Couleurs plates (pas de texture) : la transition terrain → silhouette se fait là où le moteur arrête le terrain ; l'`Atmosphere` adoucit l'écart.
