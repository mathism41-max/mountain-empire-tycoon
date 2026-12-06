# Fiche d'import — Arche d'accueil de la station (`MET_Landmark_WelcomeArch_A`)

Lot **P4** · famille `landmarks` · généré le 2026-12-06 par `tools/blender/build_assets.py` (welcome_arch).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/landmarks/welcome_arch.blend` |
| Export | `assets/models/landmarks/welcome_arch.fbx` (60 Ko) — aperçu `welcome_arch_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . welcome_arch` |
| Triangles (FBX relu) | **828** (budget 4000) — OK |
| Dimensions (m) | 8,70 × 1,65 × 6,22 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 31,07 × 5,89 × 22,21 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **31,07 × 22,21 × 5,89 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre du passage ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 9 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Landmark_WelcomeArch_A_Iron` | 36 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Landmark_WelcomeArch_A_Light` | 24 | Neon | #FFB65C | non | ampoules, bandeaux lumineux |
| `MET_Landmark_WelcomeArch_A_Roof` | 88 | Slate | #3B3F46 | oui | rives et sous-faces de toit |
| `MET_Landmark_WelcomeArch_A_Snow` | 204 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Landmark_WelcomeArch_A_SnowShade` | 88 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Landmark_WelcomeArch_A_Stone` | 88 | Cobblestone | #8C8C88 | oui | soubassements, cheminees |
| `MET_Landmark_WelcomeArch_A_Timber` | 136 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Landmark_WelcomeArch_A_White` | 144 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |
| `MET_Landmark_WelcomeArch_A_WoodDark` | 20 | WoodPlanks | #6B4528 | oui | bardage de chalet |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Passage libre de 6 m × 3,3 m sous les lanternes (≈ 21,4 × 11,8 studs) : visiteurs et futur chemin d'accès. Piliers de pierre, poteaux et poutre en bois sombre, petit toit enneigé, deux lanternes chaudes.
- Panneau central en bois avec un emblème blanc provisoire (deux sommets et un soleil, dessin original) sur les deux faces. Le logo officiel (version blanche, DEC-006) et le nom de la station viendront plus tard en Decal / SurfaceGui sur ce panneau (import d'image par le propriétaire). Aucun texte en géométrie.
