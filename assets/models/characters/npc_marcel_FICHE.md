# Fiche d'import — Marcel, le gardien (lanterne, carnet au cordon rouge) (`MET_Char_Marcel_A`)

Lot **P7** · famille `characters` · généré le 2026-12-07 par `tools/blender/build_assets.py` (npc_marcel).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/characters/npc_marcel.blend` |
| Export | `assets/models/characters/npc_marcel.fbx` (175 Ko) — aperçu `npc_marcel_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . npc_marcel` |
| Triangles (FBX relu) | **3984** (budget 4000) — OK |
| Dimensions (m) | 0,81 × 0,47 × 1,56 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 2,88 × 1,66 × 5,57 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **2,88 × 5,57 × 1,66 studs** (tolérance ± 2 %) |
| Origine | au sol, entre les pieds (pivot du personnage), face avant = −Z Roblox ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 15 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Char_Marcel_A_Body_Hair` | 216 | SmoothPlastic | #D2CFC8 | non | cheveux, sourcils et moustache blancs des anciens |
| `MET_Char_Marcel_A_Body_HairGrey` | 144 | SmoothPlastic | #8F8B84 | non | cheveux gris vus de dos (Emile, Marcel) |
| `MET_Char_Marcel_A_Body_Leather` | 512 | Leather | #3B2A20 | non | cuir sombre : bottes, gants, ceinture, boutons, carnet |
| `MET_Char_Marcel_A_Body_Skin` | 416 | SmoothPlastic | #DEB296 | non | peau des personnages (visage, oreilles, nez) |
| `MET_Char_Marcel_A_Body_WoolBrown` | 864 | Fabric | #6B4528 | non | gros manteau de laine brun de Marcel |
| `MET_Char_Marcel_A_Body_WoolCharcoal` | 500 | Fabric | #3A3A40 | non | laine anthracite : manteau d'Emile, bonnet et pantalon de Marcel |
| `MET_Char_Marcel_A_Cord_Fabric` | 220 | Fabric | #C8282E | non | toiles rouges : parasols, drapeaux, banderoles |
| `MET_Char_Marcel_A_Lantern_Cage` | 260 | Metal | #2A2D33 | non | cage de lanterne (fer, sans collision) |
| `MET_Char_Marcel_A_Lantern_Light` | 116 | Neon | #FFB65C | non | ampoules, bandeaux lumineux |
| `MET_Char_Marcel_A_LeftArm_Leather` | 132 | Leather | #3B2A20 | non | cuir sombre : bottes, gants, ceinture, boutons, carnet |
| `MET_Char_Marcel_A_LeftArm_WoolBrown` | 164 | Fabric | #6B4528 | non | gros manteau de laine brun de Marcel |
| `MET_Char_Marcel_A_Notebook_Leather` | 132 | Leather | #3B2A20 | non | cuir sombre : bottes, gants, ceinture, boutons, carnet |
| `MET_Char_Marcel_A_Notebook_Paper` | 12 | SmoothPlastic | #EDE3CF | non | papier creme du plan d'Emile (plaque d'emplacement) |
| `MET_Char_Marcel_A_RightArm_Leather` | 132 | Leather | #3B2A20 | non | cuir sombre : bottes, gants, ceinture, boutons, carnet |
| `MET_Char_Marcel_A_RightArm_WoolBrown` | 164 | Fabric | #6B4528 | non | gros manteau de laine brun de Marcel |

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
- **Marcel** (NARRATIVE_BIBLE §4.2) : 70 ans, trapu, un peu voûté (tête en avant), 5,5 studs. Gros manteau de laine brun `WoolBrown` #6B4528 à mi-mollet, col relevé, ceinture et boutons de cuir, pantalon et bonnet à pompon anthracite `WoolCharcoal`, **moustache blanche** et sourcils broussailleux `Hair`, yeux en cuir sombre. Distinct d'Émile : silhouette plus large et plus basse, manteau brun long, pompon, lanterne, carnet.
- **Lanterne** (pièce `Lantern`) dans la main gauche : globe `_Light` (Neon chaud #FFB65C) + armature `_Cage` (fer, sans collision). Le script de finition ajoute la PointLight du mannequin (Range 10, Brightness 1,5) et `HeldBy = LeftArm`. Dans la scène du carnet (mannequin sans lanterne), le code peut cacher `Lantern` et `LanternFrame`.
- **Carnet** (pièces `Notebook` = couverture et dos en cuir, `NotebookPages` = tranche papier) sous le bras gauche, **ficelé du cordon rouge** `Cord` (une seule MeshPart : un tour autour du carnet, nœud et deux brins sur la tranche avant) que `NotebookScene` fait tomber en K1. Tous : `HeldBy = LeftArm` (ils suivent `PoseArm(rig, "Left", 75)`).
- L'épaule gauche est plus écartée (1,18 contre 1,04 stud) : le carnet est coincé entre le bras et le torse.

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `pivot` : origine Blender = au sol **entre les pieds**. Depuis le pivot posé par FinishImport (sol, centre de l'emprise), décaler de (+0,08 ; 0 ; +0,11) studs, axes Roblox (fait par `finish_cinematic_p7_studio.luau`)
- `épaule gauche (studs, axes Roblox, depuis le pivot entre les pieds)` : (-1,18 ; +3,98 ; +0,02)
- `épaule droite (studs, axes Roblox, depuis le pivot entre les pieds)` : (+1,04 ; +3,96 ; +0,02)
- `hauteur` : 5,57 studs (sommet du bonnet)
- `lanterne` : pied de l'axe à (-1,21 ; +1,00 ; -0,02) ; globe de 1,17 à 1,54 stud de haut, PointLight au centre du globe
- `carnet` : centre (-0,87 ; +3,42 ; -0,08), 0,16 × 1,05 × 1,50 studs (épaisseur × hauteur × largeur, axes Roblox)
