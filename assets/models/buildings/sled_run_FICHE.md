# Fiche d'import — Piste de luge des enfants : butte, départ en bois, barrières (`MET_Bld_SledRun_A`)

Lot **P8** · famille `buildings` · généré le 2026-12-07 par `tools/blender/build_assets.py` (sled_run).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/buildings/sled_run.blend` |
| Export | `assets/models/buildings/sled_run.fbx` (121 Ko) — aperçu `sled_run_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . sled_run` |
| Triangles (FBX relu) | **2706** (budget 3000) — OK |
| Dimensions (m) | 4,48 × 15,68 × 3,21 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 16,00 × 56,00 × 11,47 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **16,00 × 11,47 × 56,00 studs** (tolérance ± 2 %) |
| Emprise du jeu (`Config/Buildings`) | 16 × 56 studs — tient dans l’emprise |
| Origine | au sol, au centre de l'emprise ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 12 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Bld_SledRun_A_Fabric` | 72 | Fabric | #C8282E | non | toiles rouges : parasols, drapeaux, banderoles |
| `MET_Bld_SledRun_A_Iron` | 102 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Bld_SledRun_A_Light` | 12 | Neon | #FFB65C | non | ampoules, bandeaux lumineux |
| `MET_Bld_SledRun_A_PisteBlue` | 24 | SmoothPlastic | #2F6FD6 | oui | panneau piste bleue |
| `MET_Bld_SledRun_A_Red` | 156 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |
| `MET_Bld_SledRun_A_Sign_WoodLight` | 44 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |
| `MET_Bld_SledRun_A_Snow` | 44 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Bld_SledRun_A_SnowPack` | 492 | Snow | #EEF3FA | oui | neige damee SOLIDE : butte de la piste de luge (on marche dessus) |
| `MET_Bld_SledRun_A_Timber` | 636 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Bld_SledRun_A_WoodDark` | 176 | WoodPlanks | #6B4528 | oui | bardage de chalet |
| `MET_Bld_SledRun_A_WoodLight` | 924 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |
| `MET_Bld_SledRun_A_Yellow` | 24 | SmoothPlastic | #F2C230 | oui | canon a neige, signalisation |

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
- Sens : **départ en haut à l'arrière (+Z Roblox)**, bas de piste vers l'avant (−Z Roblox), comme la greybox `buildSledRun` et l'emplacement (« façade vers −Z : bas de la piste »).
- Butte `_SnowPack` (neige damée **solide**, nouvelle clé de palette) : couloir creusé de 4,8 studs entre deux bourrelets, pente douce (13° au plus), aire d'arrêt plate de 14 studs, matelas `_Red` au bout. Collision Default (décomposition convexe) : l'avatar marche sur la butte ; à vérifier en jeu (couloir creux).
- Plate-forme de départ à 6,2 studs sur échafaudage (8 poteaux, croix de Saint-André, mur de soutènement côté butte), garde-corps, escalier de 11 marches sur la droite, portique avec panneau vierge, lèvre de départ en bois clair, 1 luge prête sur la plate-forme et 1 au bas de la piste.
- Le couloir est décalé de 1,6 stud vers la gauche (−X) pour laisser la place à l'escalier : voir les repères.

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `Recentrage (studs, repère Blender)` : x -0.00 ; y -0.00 (boîte englobante centrée sur le pivot)
- `Sign (Roblox, studs)` : panneau `MET_Bld_SledRun_A_Sign_WoodLight`, centre (-1,60 ; +9,55 ; +21,35), 4,2 × 1,1 studs, face vers −Z (bas de la piste)
- `SledStart (Roblox, studs)` : départ (plate-forme, bord de la lèvre) : (-1,60 ; +6,20 ; +21,50)
- `SledEnd (Roblox, studs)` : fin de glissade (aire d'arrêt, devant les matelas) : (-1,60 ; +0,29 ; -23,00)
- `SledLane (Roblox, studs)` : axe du couloir x = -1,60 ; hauteur du fond : z=+18,0 → 5,38, z=+9,5 → 4,15, z=+1,5 → 2,36, z=-6,5 → 0,81, z=-14,0 → 0,25, z=-23,0 → 0,19
- `StairsFoot (Roblox, studs)` : pied de l'escalier : (+6,40 ; +0,00 ; +4,20) ; haut : (+6,40 ; +6,20 ; +21,60)
