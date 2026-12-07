# Fiche d'import — Casiers à skis : banque de casiers bois et fer sous auvent (`MET_Bld_SkiLockers_A`)

Lot **P8** · famille `buildings` · généré le 2026-12-07 par `tools/blender/build_assets.py` (ski_lockers).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/buildings/ski_lockers.blend` |
| Export | `assets/models/buildings/ski_lockers.fbx` (82 Ko) — aperçu `ski_lockers_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . ski_lockers` |
| Triangles (FBX relu) | **1482** (budget 3000) — OK |
| Dimensions (m) | 3,36 × 1,68 × 2,36 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 12,00 × 6,00 × 8,42 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **12,00 × 8,42 × 6,00 studs** (tolérance ± 2 %) |
| Emprise du jeu (`Config/Buildings`) | 12 × 6 studs — tient dans l’emprise |
| Origine | au sol, au centre de l'emprise ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 11 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Bld_SkiLockers_A_Iron` | 378 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Bld_SkiLockers_A_Light` | 12 | Neon | #FFB65C | non | ampoules, bandeaux lumineux |
| `MET_Bld_SkiLockers_A_PisteBlue` | 48 | SmoothPlastic | #2F6FD6 | oui | panneau piste bleue |
| `MET_Bld_SkiLockers_A_Red` | 48 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |
| `MET_Bld_SkiLockers_A_Sign_WoodLight` | 44 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |
| `MET_Bld_SkiLockers_A_Snow` | 90 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Bld_SkiLockers_A_SnowShade` | 46 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Bld_SkiLockers_A_Stone` | 44 | Cobblestone | #8C8C88 | oui | soubassements, cheminees |
| `MET_Bld_SkiLockers_A_Timber` | 540 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Bld_SkiLockers_A_WoodDark` | 68 | WoodPlanks | #6B4528 | oui | bardage de chalet |
| `MET_Bld_SkiLockers_A_WoodLight` | 164 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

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
- Lecture : 10 portes de bois clair (5 hautes pour les skis, 5 petites pour les chaussures) dans un caisson de planches sombres sur socle de pierre, poignées et plaques de fer (sans numéro), auvent en appentis enneigé sur deux poteaux, banc pour chausser, deux paires de skis colorées (rouge, bleu) appuyées au pignon gauche : signe distinctif lisible de loin (Art Bible §22).
- Les portes sont fermées et font partie de la pièce `_WoodLight` : une porte animée demanderait une pièce à part (à demander à l'Art si le code veut ouvrir un casier).
- Banc à 1,6 stud de haut (assise d'avatar).

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `Recentrage (studs, repère Blender)` : x -0.00 ; y -0.00 (boîte englobante centrée sur le pivot)
- `Sign (Roblox, studs)` : panneau `MET_Bld_SkiLockers_A_Sign_WoodLight`, centre (+0,00 ; +6,68 ; -2,62), 3,4 × 0,75 studs, face vers −Z
- `LockerFront (Roblox, studs)` : devant des portes, au milieu : (+0,00 ; +0,30 ; -0,40) ; banc (assise) : (+0,00 ; +1,86 ; -1,40)
