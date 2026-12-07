# Fiche d'import — Silhouette du massif (`MET_Horizon_Massif_*`)

Généré le 2026-12-07 par `tools/blender/model_massif_silhouette.py` (Blender 5.3 headless). Statut : **généré et exporté** ; FBX **relu** dans une scène vide (triangles, positions et tailles ci-dessous mesurés sur le FBX relu). **Pas importé dans Studio, pas vérifié en jeu.**

## But

En qualité graphique moyenne et basse, le moteur ne dessine plus le terrain au-delà d'environ 700 à 1 500 studs : depuis le bas d'une vallée, le massif (sommet ≈ 2 000 studs du spawn) disparaît et l'on voit une crête coupée nette. Ce maillage reproduit le relief de **toute la carte** (massif, 6 vallées, cirques, contreforts) et reste **partout sous la surface du terrain** (neige ≥ 6 studs, roche ≥ 4 studs dessous) : invisible quand le terrain est dessiné (qualité maximale), il prend le relais quand il ne l'est plus.

| Élément | Valeur |
|---|---|
| Source | `assets/blender/horizon/massif_silhouette.blend` (régénérable, aucun réglage à la main) |
| Export | `assets/models/horizon/massif_silhouette.fbx` (621 Ko) — aperçus `massif_silhouette_valley1.png` (vue du spawn de la vallée 1 vers le sommet), `massif_silhouette_top.png` (vue de dessus) |
| Reproduire | `blender --background --factory-startup --python tools/blender/model_massif_silhouette.py -- .` |
| Relief | `tools/blender/massif_relief.py` : miroir exact de BuildMountain (RELIEF + massif + bord), bruit `math.noise` porté (Perlin amélioré de référence). Contrôle : sommet calculé 895,2 studs à (−425, 75), mesuré dans Studio 895 (Studio Director). |
| Triangles (FBX relu) | **24747** au total, 20 MeshParts ; **max 3783 par module** (budget 4000, Art Bible §23) — OK |
| Taille | 10 modules (3 rangées de 3, 4 et 3) ; plus grande pièce 1 961,3 studs (limite 2 048) — OK |
| Sous le terrain (contrôle indépendant, 60 000 rayons verticaux tirés au hasard) | neige : écart max -6,01 studs (exigé ≤ −6) ; roche : -4,04 studs (exigé ≤ −4) ; points sans maillage : 0 — OK |
| Roche | surcouche `RockFar` relevée de 2 studs sur les triangles dont plus de 50 % des colonnes sont en Rock, Slate ou Basalt (règle `materialAt`) ; 14,6 % des colonnes de la carte sont rocheuses |
| Orientation | toutes les faces vers le haut (vers l'extérieur pour la jupe du bord de carte) ; un seul côté visible, comme le terrain |

## Pièces et placement exact (studs, repère monde de BuildMountain)

Chaque MeshPart a une orientation nulle ; sa **Position** est le centre de sa boîte englobante. Le script de finition les pose.

| MeshPart | Triangles | Position (X, Y, Z) | Size (X, Y, Z) |
|---|---|---|---|
| `MET_Horizon_Massif_R1C1_RockFar` | 82 | -1 545,1 ; 111,2 ; -1 813,4 | 1 257,8 × 230,5 × 1 665,5 |
| `MET_Horizon_Massif_R1C1_SnowFar` | 1703 | -1 449,3 ; 41,5 ; -1 961,3 | 1 449,3 × 375,0 × 1 961,3 |
| `MET_Horizon_Massif_R1C2_RockFar` | 290 | -42,9 ; 107,5 ; -1 866,0 | 1 260,0 × 225,8 × 1 770,7 |
| `MET_Horizon_Massif_R1C2_SnowFar` | 1737 | 0,0 ; 36,2 ; -1 961,3 | 1 449,3 × 364,4 × 1 961,3 |
| `MET_Horizon_Massif_R1C3_RockFar` | 75 | 1 741,7 ; 100,4 ; -1 547,3 | 864,5 × 209,3 × 1 133,2 |
| `MET_Horizon_Massif_R1C3_SnowFar` | 1755 | 1 449,3 ; 41,5 ; -1 961,3 | 1 449,3 × 375,0 × 1 961,3 |
| `MET_Horizon_Massif_R2C1_RockFar` | 765 | -1 630,5 ; 385,2 ; -0,0 | 1 087,0 × 612,8 × 1 961,3 |
| `MET_Horizon_Massif_R2C1_SnowFar` | 2255 | -1 630,5 ; 271,8 ; -0,0 | 1 087,0 × 835,6 × 1 961,3 |
| `MET_Horizon_Massif_R2C2_RockFar` | 1626 | -543,5 ; 481,1 ; -0,0 | 1 087,0 × 804,3 × 1 961,3 |
| `MET_Horizon_Massif_R2C2_SnowFar` | 2157 | -543,5 ; 479,1 ; -0,0 | 1 087,0 × 804,3 × 1 961,3 |
| `MET_Horizon_Massif_R2C3_RockFar` | 1573 | 543,5 ; 424,8 ; -0,0 | 1 087,0 × 684,0 × 1 961,3 |
| `MET_Horizon_Massif_R2C3_SnowFar` | 2170 | 543,5 ; 420,9 ; -0,0 | 1 087,0 × 687,8 × 1 961,3 |
| `MET_Horizon_Massif_R2C4_RockFar` | 628 | 1 630,5 ; 319,8 ; -0,0 | 1 087,0 × 473,0 × 1 961,3 |
| `MET_Horizon_Massif_R2C4_SnowFar` | 2203 | 1 630,5 ; 204,2 ; -0,0 | 1 087,0 × 700,3 × 1 961,3 |
| `MET_Horizon_Massif_R3C1_RockFar` | 81 | -1 702,3 ; 108,2 ; 1 893,3 | 943,3 × 227,6 × 1 825,4 |
| `MET_Horizon_Massif_R3C1_SnowFar` | 1768 | -1 449,3 ; 39,0 ; 1 961,3 | 1 449,3 × 370,0 × 1 961,3 |
| `MET_Horizon_Massif_R3C2_RockFar` | 285 | 37,0 ; 105,9 ; 1 491,1 | 1 261,8 × 222,9 × 1 020,9 |
| `MET_Horizon_Massif_R3C2_SnowFar` | 1757 | 0,0 ; 37,4 ; 1 961,3 | 1 449,3 × 366,8 × 1 961,3 |
| `MET_Horizon_Massif_R3C3_RockFar` | 85 | 1 790,1 ; 106,5 ; 1 865,1 | 767,8 × 215,5 × 1 768,9 |
| `MET_Horizon_Massif_R3C3_SnowFar` | 1752 | 1 449,3 ; 45,5 ; 1 961,3 | 1 449,3 × 383,0 × 1 961,3 |

## Réglages dans Studio (posés par `tools/blender/finish_massif_silhouette_studio.luau`)

- Model `MassifSilhouetteMesh` dans `Workspace.MET_Map.Horizon` : **ModelStreamingMode = Persistent**, **LevelOfDetail = Disabled**.
- Chaque MeshPart : Anchored, **CanCollide / CanQuery / CanTouch = false**, **CastShadow = false**, **RenderFidelity = Precise**, SmoothPlastic, `SnowFar` #DCE6F3 / `RockFar` (couleur de la palette, voir Art Bible §27.5 pour la proposition plus contrastée).
- **Size et Position exactes** depuis le tableau (la mise à l'échelle par l'unité « Mètre » de l'importeur n'est pas utilisée pour le placement).

## Import (Studio Director, DEC-025, accord du créateur requis)

1. **Avant import**, dans la barre de commande (lecture seule) : coller `tools/blender/probe_massif_relief_studio.luau` ; il compare le relief calculé ici à la vraie surface du terrain (rayons). Écart attendu ≤ 2 studs partout ; sinon **ne pas importer** et me renvoyer la sortie.
2. Dans **MET_Sandbox** : importer `massif_silhouette.fbx` (un seul envoi), unité Mètre, « Fusionner » décoché, Anchored.
3. Sélectionner le Model importé, coller `tools/blender/finish_massif_silhouette_studio.luau`.
4. Retirer la silhouette en WedgePart (`MET_Map.Horizon.MassifSilhouette`, option `MASSIF_SILHOUETTE` de BuildMountain, propriétaire Lead) : double emploi.
5. Captures depuis le spawn de la vallée 1 vers le sommet, en qualité **maximale** (le maillage ne doit jamais se voir), **moyenne (10)** et **basse** (le massif doit apparaître à la place de la crête coupée), éclairage Realistic, avant/après.

## Limites

- Le relief est recopié de `BuildMountain.luau` : **toute modification du relief par le Lead impose de relancer ce script** (et de ré-importer).
- La surface rendue par le moteur (lissage des voxels) peut s'écarter de quelques studs des hauteurs de colonnes sur les arêtes vives : marge de 4 studs ; si de la roche perce en qualité maximale, relancer avec une marge plus grande (constante `MARGIN`).
- Couleurs plates (pas de texture) : la transition terrain → silhouette se fait là où le moteur arrête le terrain ; l'`Atmosphere` adoucit l'écart.
