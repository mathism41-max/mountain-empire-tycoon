# Fiche d'import — Silhouette du massif (`MET_Horizon_Massif_*`)

Fiche régénérée le 2026-12-07 par `tools/blender/model_massif_silhouette.py --finish-only` (FBX, .blend et aperçus inchangés ; triangles, positions et tailles ci-dessous mesurés sur le FBX relu dans une scène vide). Statut : **importé dans Studio** — MET_Sandbox, 2026-12-07, asset id **125932037538758** (Studio Director) ; silhouette **déjà en place** dans `Workspace.MET_Map.Horizon.MassifSilhouetteMesh`, contrôlée par captures en Édition (orientation, abaissement, qualité moyenne). Pas vérifié en jeu (playtest).

## But

En qualité graphique moyenne et basse, le moteur ne dessine plus le terrain au-delà d'environ 700 à 1 500 studs : depuis le bas d'une vallée, le massif (sommet ≈ 2 000 studs du spawn) disparaît et l'on voit une crête coupée nette. Ce maillage reproduit le relief de **toute la carte** (massif, 6 vallées, cirques, contreforts) et reste **partout sous la surface du terrain** (dans le maillage : neige ≥ 6 studs, roche ≥ 4 studs dessous ; dans Studio, abaissé en plus de 12 studs : neige ≥ 18, roche ≥ 16) : invisible quand le terrain est dessiné (qualité maximale), il prend le relais quand il ne l'est plus.

| Élément | Valeur |
|---|---|
| Source | `assets/blender/horizon/massif_silhouette.blend` (régénérable, aucun réglage à la main) |
| Export | `assets/models/horizon/massif_silhouette.fbx` (621 Ko) — aperçus `massif_silhouette_valley1.png` (vue du spawn de la vallée 1 vers le sommet), `massif_silhouette_top.png` (vue de dessus) |
| Reproduire | `blender --background --factory-startup --python tools/blender/model_massif_silhouette.py -- .` (tout) ; ajouter `--finish-only` pour ne réécrire que cette fiche et le script de finition |
| Relief | `tools/blender/massif_relief.py` : miroir exact de BuildMountain (RELIEF + massif + bord), bruit `math.noise` porté (Perlin amélioré de référence). Contrôle : sommet calculé 895,2 studs à (−425, 75), mesuré dans Studio 895 (Studio Director). |
| Triangles (FBX relu) | **24747** au total, 20 MeshParts ; **max 3783 par module** (budget 4000, Art Bible §23) — OK |
| Taille | 10 modules (3 rangées de 3, 4 et 3) ; plus grande pièce 1 961,3 studs (limite 2 048) — OK |
| Sous le terrain (contrôle indépendant dans Blender, 60 000 rayons verticaux tirés au hasard, avant l'abaissement Studio) | neige : écart max -6,01 studs (exigé ≤ −6) ; roche : -4,04 studs (exigé ≤ −4) ; points sans maillage : 0 — OK |
| Roche | surcouche `RockFar` relevée de 2 studs sur les triangles dont plus de 50 % des colonnes sont en Rock, Slate ou Basalt (règle `materialAt`) ; 14,6 % des colonnes de la carte sont rocheuses |
| Orientation | toutes les faces vers le haut (vers l'extérieur pour la jupe du bord de carte) ; un seul côté visible, comme le terrain |

## Pièces et placement exact (studs, repère monde de BuildMountain)

**Position** = centre de la boîte englobante mesuré sur le FBX relu. Dans Studio, le script de finition pose `CFrame.new(Position − (0, STUDIO_SINK, 0)) * CFrame.Angles(0, math.pi, 0)` : **Y abaissé de 12 studs** (colonne « Y dans Studio ») et **demi-tour autour de Y** (l'importeur 3D retourne chaque pièce, constaté par capture le 2026-12-07). Le demi-tour se fait autour du centre : X, Z et Size sont inchangés.

| MeshPart | Triangles | Position (X, Y, Z) | Y dans Studio | Size (X, Y, Z) |
|---|---|---|---|---|
| `MET_Horizon_Massif_R1C1_RockFar` | 82 | -1 545,1 ; 111,2 ; -1 813,4 | 99,2 | 1 257,8 × 230,5 × 1 665,5 |
| `MET_Horizon_Massif_R1C1_SnowFar` | 1703 | -1 449,3 ; 41,5 ; -1 961,3 | 29,5 | 1 449,3 × 375,0 × 1 961,3 |
| `MET_Horizon_Massif_R1C2_RockFar` | 290 | -42,9 ; 107,5 ; -1 866,0 | 95,5 | 1 260,0 × 225,8 × 1 770,7 |
| `MET_Horizon_Massif_R1C2_SnowFar` | 1737 | 0,0 ; 36,2 ; -1 961,3 | 24,2 | 1 449,3 × 364,4 × 1 961,3 |
| `MET_Horizon_Massif_R1C3_RockFar` | 75 | 1 741,7 ; 100,4 ; -1 547,3 | 88,4 | 864,5 × 209,3 × 1 133,2 |
| `MET_Horizon_Massif_R1C3_SnowFar` | 1755 | 1 449,3 ; 41,5 ; -1 961,3 | 29,5 | 1 449,3 × 375,0 × 1 961,3 |
| `MET_Horizon_Massif_R2C1_RockFar` | 765 | -1 630,5 ; 385,2 ; -0,0 | 373,2 | 1 087,0 × 612,8 × 1 961,3 |
| `MET_Horizon_Massif_R2C1_SnowFar` | 2255 | -1 630,5 ; 271,8 ; -0,0 | 259,8 | 1 087,0 × 835,6 × 1 961,3 |
| `MET_Horizon_Massif_R2C2_RockFar` | 1626 | -543,5 ; 481,1 ; -0,0 | 469,1 | 1 087,0 × 804,3 × 1 961,3 |
| `MET_Horizon_Massif_R2C2_SnowFar` | 2157 | -543,5 ; 479,1 ; -0,0 | 467,1 | 1 087,0 × 804,3 × 1 961,3 |
| `MET_Horizon_Massif_R2C3_RockFar` | 1573 | 543,5 ; 424,8 ; -0,0 | 412,8 | 1 087,0 × 684,0 × 1 961,3 |
| `MET_Horizon_Massif_R2C3_SnowFar` | 2170 | 543,5 ; 420,9 ; -0,0 | 408,9 | 1 087,0 × 687,8 × 1 961,3 |
| `MET_Horizon_Massif_R2C4_RockFar` | 628 | 1 630,5 ; 319,8 ; -0,0 | 307,8 | 1 087,0 × 473,0 × 1 961,3 |
| `MET_Horizon_Massif_R2C4_SnowFar` | 2203 | 1 630,5 ; 204,2 ; -0,0 | 192,2 | 1 087,0 × 700,3 × 1 961,3 |
| `MET_Horizon_Massif_R3C1_RockFar` | 81 | -1 702,3 ; 108,2 ; 1 893,3 | 96,2 | 943,3 × 227,6 × 1 825,4 |
| `MET_Horizon_Massif_R3C1_SnowFar` | 1768 | -1 449,3 ; 39,0 ; 1 961,3 | 27,0 | 1 449,3 × 370,0 × 1 961,3 |
| `MET_Horizon_Massif_R3C2_RockFar` | 285 | 37,0 ; 105,9 ; 1 491,1 | 93,9 | 1 261,8 × 222,9 × 1 020,9 |
| `MET_Horizon_Massif_R3C2_SnowFar` | 1757 | 0,0 ; 37,4 ; 1 961,3 | 25,4 | 1 449,3 × 366,8 × 1 961,3 |
| `MET_Horizon_Massif_R3C3_RockFar` | 85 | 1 790,1 ; 106,5 ; 1 865,1 | 94,5 | 767,8 × 215,5 × 1 768,9 |
| `MET_Horizon_Massif_R3C3_SnowFar` | 1752 | 1 449,3 ; 45,5 ; 1 961,3 | 33,5 | 1 449,3 × 383,0 × 1 961,3 |

## Réglages dans Studio (posés par `tools/blender/finish_massif_silhouette_studio.luau`)

- Model `MassifSilhouetteMesh` dans `Workspace.MET_Map.Horizon` : **ModelStreamingMode = Persistent**, **LevelOfDetail = Disabled**.
- Chaque MeshPart : Anchored, **CanCollide / CanQuery / CanTouch = false**, **CastShadow = false**, **RenderFidelity = Precise**, SmoothPlastic, `SnowFar` #DCE6F3 / `RockFar` #4E596B (validé DEC-046, Art Bible §27.5).
- **Size et Position exactes** depuis le tableau, Y − `STUDIO_SINK` (12), **demi-tour autour de Y** (la mise à l'échelle par l'unité « Mètre » de l'importeur n'est pas utilisée pour le placement).

## Import (Studio Director, DEC-025, accord du créateur requis)

**Fait le 2026-12-07** dans MET_Sandbox : asset id **125932037538758**, Model en place dans `Workspace.MET_Map.Horizon.MassifSilhouetteMesh`, pièces retournées d'un demi-tour autour de Y et abaissées de 12 studs (les deux corrections sont maintenant dans le script de finition). Rien à refaire pour ce FBX. Procédure pour un **nouvel** FBX (relief modifié) :

1. **Avant import**, dans la barre de commande (lecture seule) : coller `tools/blender/probe_massif_relief_studio.luau` ; il compare le relief calculé ici à la vraie surface du terrain (rayons). Écart attendu ≤ 2 studs partout ; sinon **ne pas importer** et me renvoyer la sortie.
2. Dans **MET_Sandbox** : importer `massif_silhouette.fbx` (un seul envoi), unité Mètre, « Fusionner » décoché, Anchored.
3. Sélectionner le Model importé, coller `tools/blender/finish_massif_silhouette_studio.luau` (pose aussi le demi-tour Y et l'abaissement).
4. Retirer la silhouette en WedgePart (`MET_Map.Horizon.MassifSilhouette`, option `MASSIF_SILHOUETTE` de BuildMountain, propriétaire Lead) : double emploi.
5. Captures depuis le spawn de la vallée 1 vers le sommet, en qualité **maximale** (le maillage ne doit jamais se voir), **moyenne (10)** et **basse** (le massif doit apparaître à la place de la crête coupée), éclairage Realistic, avant/après ; vérifier l'orientation (relief à l'endroit) et qu'aucun bord ne perce la neige.

## Limites

- Le relief est recopié de `BuildMountain.luau` : **toute modification du relief par le Lead impose de relancer ce script** (et de ré-importer).
- La surface rendue par le moteur (lissage des voxels) peut s'écarter de quelques studs des hauteurs de colonnes sur les arêtes vives : marge de 4 studs dans le maillage, insuffisante une fois la roche foncée (des bords, surtout la jupe sud du bord de carte, perçaient la neige le 2026-12-07) ; d'où l'abaissement de 12 studs dans Studio (`STUDIO_SINK`), sans perte visible en qualité moyenne. Non mesuré en qualité basse. Si un bord perce encore, augmenter `STUDIO_SINK` (Studio seulement) ou `MARGIN` (nouvel export).
- Le demi-tour Y compense l'importeur 3D, pas une erreur du maillage : un nouvel export avec d'autres axes FBX imposerait de revérifier l'orientation par capture avant de poser.
- Couleurs plates (pas de texture) : la transition terrain → silhouette se fait là où le moteur arrête le terrain ; l'`Atmosphere` adoucit l'écart.
