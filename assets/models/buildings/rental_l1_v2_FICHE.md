# Fiche d'import — Location de skis, niveau 1, version 2 réaliste (`MET_Building_Rental_L1_V2`)

Lot **P1** · famille `buildings` · généré le 2026-12-06 par `tools/blender/remodel_rental_l1_v2.py` (procédure « Remodélisation réaliste », DEC-034). **Ne remplace pas** `MET_Building_Rental_L1` (v1 conservée telle quelle).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas importé dans Studio, pas vérifié en jeu.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/buildings/rental_l1_v2.blend` (matériaux PBR de prévisualisation, textures en chemins relatifs) |
| Export | `assets/models/buildings/rental_l1_v2.fbx` (274 Ko) — aperçu `rental_l1_v2_preview.png` — comparatif `docs/reports/chalet-test/blender-avant-apres.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/remodel_rental_l1_v2.py -- .` |
| Triangles (FBX relu) | **6166** (budget 10000) — OK ; v1 : 1166 |
| Dimensions (m) | 5,54 × 3,87 × 4,74 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 19,79 × 13,82 × 16,94 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **19,79 × 16,94 × 13,82 studs** (tolérance ± 2 %) |
| Emprise du jeu (`Config/Buildings`) | 20 × 14 studs — tient dans l’emprise |
| Origine | au sol, au centre de l'emprise (boîte englobante recentrée en X et Y) ; min Z = -0,000 m |
| Orientation | façade (porte vitrée, vitrines, enseigne) côté **+Y Blender = −Z Roblox** (LookVector), comme la v1 |
| Maillages | 15 objets (un par matière), triangulés, pas d'os, pas d'animation ; UV **à l'échelle réelle**, projetées face par face dans le sens du fil du bois (elles dépassent 0–1 : la texture se répète) |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox (repli) | Color (repli) | SurfaceAppearance | CanCollide | Usage |
|---|---|---|---|---|---|---|
| `MET_Building_Rental_L1_V2_Fabric` | 48 | Fabric | #C8282E | non (matière Roblox) | non | voiles des deux fanions (oriflammes) |
| `MET_Building_Rental_L1_V2_Glass` | 36 | SmoothPlastic | #FFB65C | non (matière Roblox) | non | fond lumineux de la boîte de vitrine, fenêtres latérales (chaudes ; Neon la nuit) |
| `MET_Building_Rental_L1_V2_GlassDark` | 48 | Glass | #2B3A4F | non (matière Roblox) | non | vitres des vitrines et de la porte : **Transparency = 0,6 à poser** (l'intérieur éclairé se voit derrière) |
| `MET_Building_Rental_L1_V2_Iron` | 308 | Metal | #2A2D33 | non (matière Roblox) | oui | applique à col de cygne, lanternes, poignées, mâts et pieds des fanions, ferrures de l'enseigne |
| `MET_Building_Rental_L1_V2_Light` | 60 | Neon | #FFB65C | non (matière Roblox) | non | applique de l'enseigne, deux lanternes |
| `MET_Building_Rental_L1_V2_PisteBlack` | 318 | SmoothPlastic | #1A1A1A | non (matière Roblox) | oui | skis noirs |
| `MET_Building_Rental_L1_V2_PisteBlue` | 174 | SmoothPlastic | #2F6FD6 | non (matière Roblox) | oui | skis bleus, snowboard |
| `MET_Building_Rental_L1_V2_PisteGreen` | 108 | SmoothPlastic | #2FA84F | non (matière Roblox) | oui | skis verts |
| `MET_Building_Rental_L1_V2_PisteRed` | 216 | SmoothPlastic | #D63A3A | non (matière Roblox) | oui | skis rouges |
| `MET_Building_Rental_L1_V2_Red` | 12 | SmoothPlastic | #C8282E | oui (`rough_wood`) — mêmes images que WoodLight | oui | panneau d'enseigne SEUL (cible du SurfaceGui ; habillé en bois, voir SurfaceAppearance) |
| `MET_Building_Rental_L1_V2_Snow` | 600 | Snow | #F4F7FB | non (matière Roblox) | non | neige des pans (corniche arrondie), faîtière, appuis, chapeau de cheminée |
| `MET_Building_Rental_L1_V2_SnowShade` | 292 | Snow | #C9D6EA | non (matière Roblox) | non | congères au pied des murs, glaçons |
| `MET_Building_Rental_L1_V2_Stone` | 576 | Cobblestone | #8C8C88 | oui (`rustic_stone_wall_02`) | oui | piliers d'angle, plinthe et seuil, murets, cheminée |
| `MET_Building_Rental_L1_V2_WoodDark` | 468 | WoodPlanks | #6B4528 | oui (`wood_plank_wall`) | oui | murs et pignons en planches horizontales, allèges des vitrines, volets, voligeage sous le toit, boîte de vitrine, cadre de l'enseigne |
| `MET_Building_Rental_L1_V2_WoodLight` | 2902 | Wood | #8A5A34 | oui (`rough_wood`) | oui | charpente (chevrons, pannes, planches de rive et d'égout, jambes de force, consoles), poteaux et linteau de façade, vantaux et dormants, râteliers, étagères |

## SurfaceAppearance (à poser par le Studio Director après l'envoi des images)

Une SurfaceAppearance par MeshPart texturée, enfant de la MeshPart. Toutes les images sont des PNG 1024 × 1024, 8 bits RVB sans alpha (copies `_met` des cartes Poly Haven CC0, dont les originaux 16 bits restent à côté). **Pas de réglage de tuilage dans Roblox** : la répétition est déjà dans les UV du FBX (colonne « 1 répétition »). Pas de MetalnessMap : métal = 0 partout (bois et pierre).

| MeshPart | ColorMap | NormalMap (OpenGL) | RoughnessMap | MetalnessMap | 1 répétition | Densité |
|---|---|---|---|---|---|---|
| `MET_Building_Rental_L1_V2_WoodDark` | `assets/textures/polyhaven/wood_plank_wall/wood_plank_wall_diff_1k_met.png` | `assets/textures/polyhaven/wood_plank_wall/wood_plank_wall_nor_gl_1k_met.png` | `assets/textures/polyhaven/wood_plank_wall/wood_plank_wall_rough_1k_met.png` | — (aucune) | 1,553 m = 5,55 studs | 659 px/m |
| `MET_Building_Rental_L1_V2_WoodLight` | `assets/textures/polyhaven/rough_wood/rough_wood_diff_1k_met.png` | `assets/textures/polyhaven/rough_wood/rough_wood_nor_gl_1k_met.png` | `assets/textures/polyhaven/rough_wood/rough_wood_rough_1k_met.png` | — (aucune) | 0,500 m = 1,79 studs | 2048 px/m |
| `MET_Building_Rental_L1_V2_Stone` | `assets/textures/polyhaven/rustic_stone_wall_02/rustic_stone_wall_02_diff_1k_met.png` | `assets/textures/polyhaven/rustic_stone_wall_02/rustic_stone_wall_02_nor_gl_1k_met.png` | `assets/textures/polyhaven/rustic_stone_wall_02/rustic_stone_wall_02_rough_1k_met.png` | — (aucune) | 1,500 m = 5,36 studs | 683 px/m |
| `MET_Building_Rental_L1_V2_Red` | `assets/textures/polyhaven/rough_wood/rough_wood_diff_1k_met.png` | `assets/textures/polyhaven/rough_wood/rough_wood_nor_gl_1k_met.png` | `assets/textures/polyhaven/rough_wood/rough_wood_rough_1k_met.png` | — (aucune) | 0,500 m = 1,79 studs | 2048 px/m |

Réglages communs : `AlphaMode = Overlay` (défaut, les PNG n'ont pas d'alpha), `ColorMap` en sRGB (défaut). Nombre d'images à envoyer : **9** (3 jeux × couleur, normale, rugosité) ; l'enseigne réutilise les 3 images de WoodLight (aucun envoi de plus). Option Art Bible : enseigne rouge (#C8282E) en retirant sa SurfaceAppearance — au choix du créateur.

Cartes couleur teintées (teinte calée sur la palette de l'Art Bible, gain par canal sur la moyenne ; source CC0 inchangée à côté) :

- `assets/textures/polyhaven/wood_plank_wall/wood_plank_wall_diff_1k_met.png` : moyenne d'origine #42332D → #6A4630 (gains R, V, B = [1.597, 1.386, 1.077]).
- `assets/textures/polyhaven/rough_wood/rough_wood_diff_1k_met.png` : moyenne d'origine #6A6257 → #8A6446 (gains R, V, B = [1.297, 1.022, 0.802]).

## Collisions

- Pièces solides (WoodDark, WoodLight, Stone, Iron, Red, PisteRed, PisteBlue, PisteGreen, PisteBlack) : **CollisionFidelity = Default** (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés — murs, chevrons, râteliers —, une boîte englobante bloquerait l'entrée et les abords). Pièces décoratives (Snow, SnowShade, Glass, GlassDark, Light, Fabric) : CanCollide = false.
- **Attention** : `tools/blender/apply_palette_studio.luau` ne connaît pas encore ce modèle et poserait `Box` sur les pièces solides. Après lui, coller dans la barre de commande (modèle sélectionné) :
  `for _, p in game:GetService("Selection"):Get()[1]:GetDescendants() do if p:IsA("MeshPart") and p.CanCollide then p.CollisionFidelity = Enum.CollisionFidelity.Default end if p.Name:match("_GlassDark$") then p.Transparency = 0.6 end end`
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Checklist d'import (Studio Director, DEC-025, dans MET_Sandbox uniquement)

1. Importer le `.fbx` (un seul envoi) : unité **Mètre** ; Anchored ; « Fusionner » décoché (une MeshPart par matière) ; pas de rig.
2. Vérifier la Size du Model : **19,79 × 16,94 × 13,82 studs** (± 2 %), et les 15 MeshParts.
3. Sélectionner le Model, coller `tools/blender/apply_palette_studio.luau` (matières et couleurs de repli, ancrage), puis la ligne de collisions ci-dessus.
4. Envoyer les 9 images du tableau SurfaceAppearance (un envoi par image) et créer les 4 SurfaceAppearance (WoodDark, WoodLight, Stone, Red).
5. Captures `Lighting.LightingStyle = Realistic` en qualité haute **et** basse, à côté de la v1, même angle de trois-quarts avant.
6. Contrôler : sens des normales (le relief des planches doit paraître éclairé du même côté que le soleil ; sinon la carte n'est pas en OpenGL), taille des planches (≈ 14 cm, environ un demi-stud), joints des planches horizontaux et continus d'un pan de mur à l'autre, pierres de 5 à 20 cm.
7. Ne remplacer la v1 dans le jeu qu'après accord du créateur ; garder la v1.

## Notes

- Références : planche du créateur `assets/references/objets/09_location-skis.png` (principale : pignon en façade, piliers et soubassement en pierre, planches sombres, pannes apparentes, enseigne en bois, vitrines, râteliers, fanions) ; `chalet_01_face.png` à `chalet_04_detail.png` (matières, volets, planches découpées). Images générées par le créateur, références seulement : rien n'en est copié dans le modèle ni dans les textures.
- Proportions adaptées à l'emprise 20 × 14 studs (la planche montre un bâtiment plus grand) : un pignon en façade, deux vitrines étroites encadrant une porte vitrée à deux vantaux, l'enseigne sous le pignon, deux râteliers, deux fanions.
- Forme : piliers d'angle en pierre, plinthe et murets en pierre, murs en planches horizontales, toit à deux pans de 33° avec chevrons apparents sous les égouts, voligeage, planches d'égout et grosses planches de rive, cinq pannes qui traversent le pignon avec jambes de force et consoles, neige épaisse en corniche arrondie avec faîtière et glaçons, fenêtres latérales encastrées à volets, appuis enneigés, cheminée en pierre à chapeau sur piles, applique à col de cygne, lanternes.
- Texte « LOCATION DE SKIS », logo montagne et marque de la planche : **non modélisés** (SurfaceGui côté jeu, aucune marque sur le modèle).
- Balcon : **pas de balcon d'étage**. La planche principale (09) n'en a pas, un balcon sous le pignon cacherait l'enseigne, et le pignon en façade avec balcon est la signature du niveau 2 (Art Bible §22). Le style des balcons découpés des chalets 01 à 04 est repris sur les joues des râteliers. À trancher par le créateur (voir rapport).
- Vitrines : boîte de vitrine éclairée de 0,85 m de profondeur derrière des vitres `GlassDark` transparentes (skis au mur, étagères de chaussures, comptoir) : on voit un intérieur au lieu d'un aplat de couleur. Le fond `Glass` reste chaud (contraste chaud/froid de l'Art Bible §1).
- Enseigne : la face Front de la MeshPart `_Red` doit correspondre à la façade (FBX exporté en Forward −Z) — à vérifier à l'import avant d'y poser le SurfaceGui.
- Pas de carte d'occlusion (Roblox n'en a pas) ; rien n'a été cuit dans la couleur.
- La couleur de repli (Color) est ignorée par Roblox quand une SurfaceAppearance est présente.

## Repères (mètres, repère Blender ; studs = m / 0,28)

- `porte` : porte vitrée à deux vantaux, centre x = 0, seuil z = 0.15 m, largeur 1.30 m × hauteur 2.00 m (≈ 7.1 studs)
- `enseigne` : MeshPart `MET_Building_Rental_L1_V2_Red` seule : panneau 1.62 × 0.50 m, face avant (+Y Blender = Face Front Roblox) à z = 2.70–3.20 m ; cible du SurfaceGui « LOCATION DE SKIS » (texte non modélisé)
- `toit` : deux pans de 33°, faîtage selon la profondeur (pignon en façade), débords : égouts 0.36 m, pignon avant 0.60 m, arrière 0.28 m

## Import réel (Studio Director, 2026-12-06/07)
Statut : **importé dans Studio** (MET_Sandbox, version de place 100), textures visibles en qualité haute et basse ; pas vérifié en jeu (pas posé par le joueur, la construction utilise encore la v1). Rangé à `ReplicatedStorage.MET_Assets.Buildings.MET_Building_Rental_L1_V2` ; copie de comparaison dans `Workspace.MET_TestCompare` (x -1224, à côté de la v1). Size mesurée 19,79 × 16,94 × 13,83 studs, 15 MeshParts, facteur 3,5726. DEC-036 : ce modèle devient la base du **niveau 2**.

| Asset | ID Roblox |
|---|---|
| Modèle FBX | 137662813941995 |
| wood_plank_wall couleur / normale / rugosité | 117065670730789 / 112264497717864 / 74853260293236 |
| rough_wood couleur / normale / rugosité | 74725062607424 / 137362725913208 / 76947827820908 |
| rustic_stone_wall_02 couleur / normale / rugosité | 130650596302026 / 133584089845373 / 82038028687924 |
| (Decal envoyé par erreur de type, inutilisé) | 111383877592394 |

Envoi : `assetType: "Image"` (donne directement un ID d'image utilisable par SurfaceAppearance). Les textures mettent environ une minute à s'afficher après l'envoi.