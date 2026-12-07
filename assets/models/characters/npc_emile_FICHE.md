# Fiche d'import — Émile de dos (cinématique d'ouverture, plan 1) (`MET_Char_Emile_A`)

Lot **P7** · famille `characters` · généré le 2026-12-07 par `tools/blender/build_assets.py` (npc_emile).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/characters/npc_emile.blend` |
| Export | `assets/models/characters/npc_emile.fbx` (129 Ko) — aperçu `npc_emile_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . npc_emile` |
| Triangles (FBX relu) | **2972** (budget 4000) — OK |
| Dimensions (m) | 0,73 × 0,38 × 1,57 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 2,62 × 1,36 × 5,62 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **2,62 × 5,62 × 1,36 studs** (tolérance ± 2 %) |
| Origine | au sol, entre les pieds (pivot du personnage), face avant = −Z Roblox ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 10 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Char_Emile_A_Body_Fabric` | 364 | Fabric | #C8282E | non | toiles rouges : parasols, drapeaux, banderoles |
| `MET_Char_Emile_A_Body_HairGrey` | 144 | SmoothPlastic | #8F8B84 | non | cheveux gris vus de dos (Emile, Marcel) |
| `MET_Char_Emile_A_Body_Leather` | 328 | Leather | #3B2A20 | non | cuir sombre : bottes, gants, ceinture, boutons, carnet |
| `MET_Char_Emile_A_Body_Skin` | 352 | SmoothPlastic | #DEB296 | non | peau des personnages (visage, oreilles, nez) |
| `MET_Char_Emile_A_Body_WoolCharcoal` | 772 | Fabric | #3A3A40 | non | laine anthracite : manteau d'Emile, bonnet et pantalon de Marcel |
| `MET_Char_Emile_A_Body_WoolNavy` | 420 | Fabric | #2B3A55 | non | laine bleu marine : bonnet et pantalon d'Emile |
| `MET_Char_Emile_A_LeftArm_Leather` | 132 | Leather | #3B2A20 | non | cuir sombre : bottes, gants, ceinture, boutons, carnet |
| `MET_Char_Emile_A_LeftArm_WoolCharcoal` | 164 | Fabric | #3A3A40 | non | laine anthracite : manteau d'Emile, bonnet et pantalon de Marcel |
| `MET_Char_Emile_A_RightArm_Leather` | 132 | Leather | #3B2A20 | non | cuir sombre : bottes, gants, ceinture, boutons, carnet |
| `MET_Char_Emile_A_RightArm_WoolCharcoal` | 164 | Fabric | #3A3A40 | non | laine anthracite : manteau d'Emile, bonnet et pantalon de Marcel |

## Collisions

- Décor sans collision : **CanCollide = false**, CanTouch = false, CanQuery = false sur toutes les pièces.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus (envoi Open Cloud depuis Studio, un seul envoi par objet, aucune clé dans les fichiers).
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Contrôle : comparer la Size du Model au tableau (± 2 %), puis captures en qualité haute et basse (éclairage Realistic).

## Notes

- Personnage de cinématique (CINEMATIQUE_OUVERTURE_V2 §8, écart E4) : remplace le mannequin de `Props.Mannequin`. Statique (pas d'os), mais **découpé pour `Props.PoseArm`** : chaque bras est une pièce à part, manche verticale dont le **haut de la boîte englobante est l'articulation de l'épaule** (Props tourne le bras autour de ce point, axe X). Une sphère d'épaule du corps cache la coupe de la manche à tous les angles (0° à 165°).
- **Noms des MeshParts** : `<Modèle>_<Pièce>_<Clé>` (pièces `Body`, `LeftArm`, `RightArm`…). La palette s'applique comme d'habitude (FinishImport → ApplyPalette, la clé est le dernier mot) ; **ensuite** `tools/blender/finish_cinematic_p7_studio.luau` renomme les pièces comme Props les attend (`LeftArm`, `RightArm`, `LeftHand`/`RightHand` avec l'attribut `HeldBy`), pose le pivot **au sol entre les pieds** (FinishImport le met au centre de l'emprise) et coupe toutes les collisions.
- **Chemin attendu par le code** : `Props.ASSETS` (src/client/Cinematic/Props.luau) cherche aujourd'hui `Characters/MET_NPC_Emile_Back` et `Characters/MET_NPC_Marcel`. Le nom demandé pour ce lot est `MET_Char_…_A` : le Lead met la table à jour (`Characters/MET_Char_Emile_A`, `Characters/MET_Char_Marcel_A`), ou bien le Studio Director range le modèle sous l'ancien nom. À trancher avant l'import.
- Collisions : aucune (accessoire local de cinématique ; Props rend de toute façon les pièces inertes).
- Matières : laine `Fabric`, cuir `Leather`, peau et cheveux `SmoothPlastic` ; pas de texture (Art Bible §21). Aucun logo, aucun texte, aucune marque.
- **Émile** (NARRATIVE_BIBLE §4.2, §8 E4) : grand (5,6 studs), manteau de laine anthracite aux genoux, pantalon et bonnet à revers bleu marine, bottes et gants de cuir. **Touche rouge de dos** : écharpe `Fabric` #C8282E enroulée haut, dont les deux pans (franges au bout) tombent dans le dos. **Jamais de visage** : bonnet bas sur le front, écharpe remontée sur le nez ; de dos on voit la nuque, les oreilles et les cheveux gris.
- Dos travaillé (c'est l'angle de la caméra) : martingale boutonnée à la taille, fente du manteau, plis de l'ourlet.
- Pièces Props : `LeftArm`, `RightArm` (manches) ; `LeftHand`, `RightHand` (gants, `HeldBy` = le bras). Pose du plan 1 : `PoseArm(…, 165)` puis 20 (les deux bras), testé seulement par le calcul (sphère d'épaule).

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `pivot` : origine Blender = au sol **entre les pieds**. Depuis le pivot posé par FinishImport (sol, centre de l'emprise), décaler de (-0,00 ; 0 ; +0,01) studs, axes Roblox (fait par `finish_cinematic_p7_studio.luau`)
- `épaule gauche (studs, axes Roblox, depuis le pivot entre les pieds)` : (-1,00 ; +4,08 ; +0,02)
- `épaule droite (studs, axes Roblox, depuis le pivot entre les pieds)` : (+1,00 ; +4,08 ; +0,02)
- `hauteur` : 5,62 studs (sommet du bonnet)
