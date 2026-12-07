# Fiche d'import — Fanions, version 3 (réaliste) (`MET_Decor_Bunting_A`)

Lot **V1** · famille `decor` · généré le 2026-12-07 par `tools/blender/build_assets.py` (bunting).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/decor/bunting.blend` |
| Export | `assets/models/decor/bunting.fbx` (59 Ko) — aperçu `bunting_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . bunting` |
| Triangles (FBX relu) | **592** (budget 600) — OK |
| Dimensions (m) | 3,36 × 0,56 × 1,91 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 12,00 × 2,02 × 6,83 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **12,00 × 6,83 × 2,02 studs** (tolérance ± 2 %) |
| Emprise du jeu (`Config/Buildings`) | 12 × 2 studs — tient dans l’emprise |
| Origine | au sol, au centre de l'emprise ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 8 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Decor_Bunting_A_Bark` | 84 | Wood | #4A3222 | oui | troncs, souches, buches |
| `MET_Decor_Bunting_A_Fabric` | 64 | Fabric | #C8282E | non | toiles rouges : parasols, drapeaux, banderoles |
| `MET_Decor_Bunting_A_FabricBlue` | 64 | Fabric | #2F6FD6 | non | fanions en toile bleus (version 3) |
| `MET_Decor_Bunting_A_FabricGreen` | 48 | Fabric | #2FA84F | non | fanions en toile verts (version 3) |
| `MET_Decor_Bunting_A_Light` | 32 | Neon | #FFB65C | non | ampoules, bandeaux lumineux |
| `MET_Decor_Bunting_A_Snow` | 60 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Decor_Bunting_A_SnowShade` | 60 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Decor_Bunting_A_Timber` | 180 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus (envoi Open Cloud depuis Studio, un seul envoi par objet, aucune clé dans les fichiers).
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Contrôle : comparer la Size du Model au tableau (± 2 %), puis captures en qualité haute et basse (éclairage Realistic).

## Notes

- Genre de décor `Bunting` (fanions, bouton `DecorBunting` du Réveil, emplacement `Bunting1`). **Emprise proposée : 12 × 2 studs** (à déclarer dans `Config/Buildings` par le Lead). Pivot au sol au centre, la guirlande court selon X.
- Couleurs : celles des pistes (vert, bleu, rouge), jamais de jaune (Art Bible §20, planche 42). Aucun texte.
- Décor fin : seuls les poteaux sont solides (`_WoodLight`, `_Bark`, `_Timber`) ; fanions, corde, neige et ampoules traversables.
- **Version 3** : poteaux en rondins (`_Bark`) à bout taillé, pied en croix, chapeaux de neige arrondis, corde de chanvre continue, 11 fanions de toile (`_Fabric`, `_FabricBlue`, `_FabricGreen`, nouvelles clés de palette) légèrement pliés par le vent, petites ampoules chaudes entre les fanions (contraste chaud/froid la nuit).
- Nouvelles clés de palette `FabricBlue` #2F6FD6 et `FabricGreen` #2FA84F (matière Fabric) : `tools/blender/apply_palette_studio.luau` est régénéré ; recopier dans `tools/studio/ApplyPalette.luau` avant l'import.

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `Recentrage (studs, repère Blender)` : x -0.00 ; y -0.00 (boîte englobante centrée sur le pivot)
