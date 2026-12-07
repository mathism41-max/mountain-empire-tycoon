# Fiche d'import — Stand de vin chaud : chalet-comptoir, chaudron, guirlandes (`MET_Bld_MulledWine_A`)

Lot **P8** · famille `buildings` · généré le 2026-12-07 par `tools/blender/build_assets.py` (mulled_wine).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/buildings/mulled_wine.blend` |
| Export | `assets/models/buildings/mulled_wine.fbx` (149 Ko) — aperçu `mulled_wine_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . mulled_wine` |
| Triangles (FBX relu) | **2694** (budget 5000) — OK |
| Dimensions (m) | 3,92 × 3,36 × 2,90 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 14,00 × 12,01 × 10,36 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **14,00 × 10,36 × 12,01 studs** (tolérance ± 2 %) |
| Emprise du jeu (`Config/Buildings`) | 14 × 12 studs — tient dans l’emprise |
| Origine | au sol, au centre de l'emprise ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 18 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Bld_MulledWine_A_Bark` | 36 | Wood | #4A3222 | oui | troncs, souches, buches |
| `MET_Bld_MulledWine_A_Fabric` | 12 | Fabric | #C8282E | non | toiles rouges : parasols, drapeaux, banderoles |
| `MET_Bld_MulledWine_A_Fir` | 258 | Grass | #1F3B2D | non | aiguilles de sapin |
| `MET_Bld_MulledWine_A_Glass` | 24 | SmoothPlastic | #FFB65C | non | fenetres eclairees (Neon la nuit) |
| `MET_Bld_MulledWine_A_GlassDark` | 400 | Glass | #2B3A4F | non | vitrages eteints |
| `MET_Bld_MulledWine_A_Iron` | 434 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Bld_MulledWine_A_Light` | 176 | Neon | #FFB65C | non | ampoules, bandeaux lumineux |
| `MET_Bld_MulledWine_A_PisteBlack` | 24 | SmoothPlastic | #1A1A1A | oui | panneau piste noire |
| `MET_Bld_MulledWine_A_Red` | 148 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |
| `MET_Bld_MulledWine_A_Roof` | 88 | Slate | #3B3F46 | oui | rives et sous-faces de toit |
| `MET_Bld_MulledWine_A_Sign_WoodLight` | 44 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |
| `MET_Bld_MulledWine_A_Snow` | 252 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Bld_MulledWine_A_SnowShade` | 46 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Bld_MulledWine_A_Timber` | 308 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Bld_MulledWine_A_White` | 80 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |
| `MET_Bld_MulledWine_A_Wine` | 44 | SmoothPlastic | #5A1A26 | non | vin chaud dans le chaudron |
| `MET_Bld_MulledWine_A_WoodDark` | 88 | WoodPlanks | #6B4528 | oui | bardage de chalet |
| `MET_Bld_MulledWine_A_WoodLight` | 232 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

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
- Lecture : chalet-comptoir de planches sombres à pignon vers l'allée, volet de bois relevé en auvent (neige dessus, lambrequin rouge), guirlandes de sapin à ampoules chaudes le long du volet et des rives du pignon, chaudron de fer pendu à un trépied au-dessus d'un feu de bûches, devant le stand à droite (vin `_Wine`, braises `_Light`), tasses rouges et blanches, étagères à bouteilles, tonneau-mange-debout et ardoise vierge devant.
- Comptoir à 3,6 studs (hauteur de taille d'avatar), passage sous le volet : 5,7 studs au bord.
- Nouvelle clé de palette `Wine` (#5A1A26, SmoothPlastic) pour la surface du vin.

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `Recentrage (studs, repère Blender)` : x -0.00 ; y -0.00 (boîte englobante centrée sur le pivot)
- `Sign (Roblox, studs)` : panneau `MET_Bld_MulledWine_A_Sign_WoodLight`, centre (+0,00 ; +7,25 ; -2,12), 4,6 × 1,2 studs, face vers −Z (pignon)
- `CounterFront (Roblox, studs)` : client au comptoir : (+0,00 ; +0,00 ; -3,30) ; dessus du comptoir z = 3,85
- `Cauldron (Roblox, studs)` : centre de la surface du vin : (+4,30 ; +2,69 ; -4,75) (vapeur éventuelle : ParticleEmitter posé par le code)
