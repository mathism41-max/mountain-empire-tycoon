# Fiche d'import — Point photo : grand cadre de bois face à la montagne (`MET_Bld_PhotoSpot_A`)

Lot **P8** · famille `buildings` · généré le 2026-12-07 par `tools/blender/build_assets.py` (photo_spot).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/buildings/photo_spot.blend` |
| Export | `assets/models/buildings/photo_spot.fbx` (108 Ko) — aperçu `photo_spot_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . photo_spot` |
| Triangles (FBX relu) | **1704** (budget 3000) — OK |
| Dimensions (m) | 3,36 × 2,80 × 2,76 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 12,00 × 10,00 × 9,85 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **12,00 × 9,85 × 10,00 studs** (tolérance ± 2 %) |
| Emprise du jeu (`Config/Buildings`) | 12 × 10 studs — tient dans l’emprise |
| Origine | au sol, au centre de l'emprise ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 14 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Bld_PhotoSpot_A_Bark` | 28 | Wood | #4A3222 | oui | troncs, souches, buches |
| `MET_Bld_PhotoSpot_A_Fabric` | 128 | Fabric | #C8282E | non | toiles rouges : parasols, drapeaux, banderoles |
| `MET_Bld_PhotoSpot_A_Fir` | 192 | Grass | #1F3B2D | non | aiguilles de sapin |
| `MET_Bld_PhotoSpot_A_GlassDark` | 28 | Glass | #2B3A4F | non | vitrages eteints |
| `MET_Bld_PhotoSpot_A_Iron` | 130 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Bld_PhotoSpot_A_Leather` | 56 | Leather | #3B2A20 | non | cuir sombre : bottes, gants, ceinture, boutons, carnet |
| `MET_Bld_PhotoSpot_A_Light` | 76 | Neon | #FFB65C | non | ampoules, bandeaux lumineux |
| `MET_Bld_PhotoSpot_A_Sign_WoodLight` | 44 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |
| `MET_Bld_PhotoSpot_A_Snow` | 308 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Bld_PhotoSpot_A_SnowShade` | 46 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Bld_PhotoSpot_A_Timber` | 300 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Bld_PhotoSpot_A_White` | 16 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |
| `MET_Bld_PhotoSpot_A_WoodDark` | 132 | WoodPlanks | #6B4528 | oui | bardage de chalet |
| `MET_Bld_PhotoSpot_A_WoodLight` | 220 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus (envoi Open Cloud depuis Studio, un seul envoi par objet, aucune clé dans les fichiers).
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Contrôle : comparer la Size du Model au tableau (± 2 %), puis captures en qualité haute et basse (éclairage Realistic).

## Notes

- Petit endroit de la construction encadrée (B6, `CONSTRUCTION_ENCADREE` §5.5) : se pose sur un emplacement par `BuildingModels.Create` (copie de `ReplicatedStorage.MET_Assets.Buildings.<Nom>`, pivot au sol au centre de l'emprise). Le code doit encore déclarer `asset = "Buildings/<Nom>"` dans `Config/Buildings` (lead-luau-developer).
- **Aucun texte en géométrie** : le panneau `<Nom>_Sign_WoodLight` est vierge, face avant vers −Z Roblox ; le mot (traduisible) viendra d'un SurfaceGui (`signs = { { part = "<Nom>_Sign_WoodLight", text = …, facing = Vector3.new(0, 0, -1) } }`).
- Ampoules et lanternes : pièce `_Light` (Neon) ; aucune `PointLight` dans le modèle (le code peut en ajouter une, Art Bible §29 : une seule par objet).
- Modèle **recentré** : la boîte englobante est centrée sur le pivot (FinishImport pose le pivot au centre de la boîte).
- Pas de pièce recolorable (`_Primary`…) : les couleurs viennent de la palette du kit.
- Lecture : terrasse de planches `WoodDark`, grand cadre `WoodLight` à moulure `Timber` (ouverture 6,8 × 5,4 studs), cimier en écu avec l'emblème de montagne blanc (logo de la station sans texte, DEC-006), bouquets de sapin, noeud rouge et ampoules chaudes aux deux coins hauts, appareil photo d'époque sur trépied tourné vers le cadre.
- Usage : l'avatar se place **derrière** le cadre (repère « PhotoStand ») ; le photographe est devant (repère « CameraPoint »). La traverse basse du cadre est à 1,6 stud : on pose « en buste », comme sur les cadres des stations.
- La terrasse fait 0,6 stud de haut : marche franchissable par l'avatar.

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `Recentrage (studs, repère Blender)` : x -0.00 ; y -0.00 (boîte englobante centrée sur le pivot)
- `Sign (Roblox, studs)` : panneau `MET_Bld_PhotoSpot_A_Sign_WoodLight`, centre (-4,15 ; +4,20 ; -2,75), 2,9 × 1,4 studs, face avant tournée vers −Z (12° vers le centre)
- `PhotoStand (Roblox, studs)` : où se place l'avatar photographié : (+0,60 ; +0,60 ; +2,20) (sur la terrasse, derrière le cadre)
- `CameraPoint (Roblox, studs)` : appareil sur trépied : (+3,30 ; +4,20 ; -3,90) ; un visiteur qui photographie se place à (+1,60 ; +0,00 ; -3,90)
- `FrameCenter (Roblox, studs)` : centre de l'ouverture du cadre : (+0,00 ; +5,00 ; +0,60)
