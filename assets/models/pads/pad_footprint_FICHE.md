# Fiche d'import — Empreinte de guidage (1,1 × 1,8 studs) (`MET_Pad_Footprint_A`)

Lot **P5** · famille `pads` · généré le 2026-12-07 par `tools/blender/build_assets.py` (pad_footprint).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/pads/pad_footprint.blend` |
| Export | `assets/models/pads/pad_footprint.fbx` (21 Ko) — aperçu `pad_footprint_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . pad_footprint` |
| Triangles (FBX relu) | **99** (budget 100) — OK |
| Dimensions (m) | 0,39 × 0,59 × 0,02 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 1,40 × 2,11 × 0,08 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **1,40 × 0,08 × 2,11 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre de l'empreinte ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 2 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Pad_Footprint_A_Glow` | 53 | Neon | #6FD0FF | non | Lueur de la charte : empreintes et fleche de guidage |
| `MET_Pad_Footprint_A_Night` | 46 | SmoothPlastic | #1B2A4E | non | contour Nuit des empreintes (transparence 0,4 posee par le code) |

## Collisions

- Décor sans collision : **CanCollide = false**, CanTouch = false, CanQuery = false sur toutes les pièces.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus (envoi Open Cloud depuis Studio, un seul envoi par objet, aucune clé dans les fichiers).
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Contrôle : comparer la Size du Model au tableau (± 2 %), puis captures en qualité haute et basse (éclairage Realistic).

## Notes

- Guidage (Art Bible §29, fiche §A.6) : `_Glow` en Neon `Glow` #6FD0FF (cyan de la charte, distinct du bleu des pistes) ; `_Night` = contour #1B2A4E en SmoothPlastic, **Transparency 0,4 posée par le code** (le script de palette ne la règle pas). Contraste du contour sur la neige ≈ 13:1.
- Pose : à plat, bas du modèle à +0,05 stud au-dessus de la neige (ou au ras si le terrain est irrégulier). Le dessus de `_Glow` est à 0,08 stud, celui du contour à 0,06 (0,02 plus bas, 0,15 plus large). Pas de face de dessous (jamais vue).
- Orientation : la pointe (orteils ou flèche) vers +Y Blender = **−Z Roblox (LookVector)** : `CFrame.lookAt(pos, cible)`.
- Vague de brillance et fondu : uniquement par `Transparency` de `_Glow` (boucle existante à 10 Hz), aucun Tween par empreinte.
- Semelle et talon séparés (lecture « chaussure ») ; forme **symétrique** : la même empreinte sert au pied gauche et au pied droit (une MeshPart ne se met pas en miroir), le quinconce ±0,6 suffit à lire la marche.
- Budget : `_Glow` ≤ 60 (fiche §A.5), contour en plus ; 18 empreintes ≈ 1 800 triangles côté client, seulement pendant le Réveil.
