# Fiche d'import — Léa, l'accueil (doudoune Nuit, bonnet rouge, crayon) (`MET_Char_Lea_A`)

Lot **P9** · famille `characters` · généré le 2026-12-07 par `tools/blender/build_assets.py` (npc_lea).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/characters/npc_lea.blend` |
| Export | `assets/models/characters/npc_lea.fbx` (172 Ko) — aperçu `npc_lea_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . npc_lea` |
| Triangles (FBX relu) | **3970** (budget 4000) — OK |
| Dimensions (m) | 0,70 × 0,34 × 1,57 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 2,49 × 1,20 × 5,60 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **2,49 × 5,60 × 1,20 studs** (tolérance ± 2 %) |
| Origine | au sol, entre les pieds (pivot du personnage), face avant = −Z Roblox ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 15 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Char_Lea_A_Body_DownNight` | 964 | Fabric | #1B2A4E | non | doudoune Nuit de Lea (accueil) |
| `MET_Char_Lea_A_Body_Fabric` | 372 | Fabric | #C8282E | non | toiles rouges : parasols, drapeaux, banderoles |
| `MET_Char_Lea_A_Body_FabricCream` | 216 | Fabric | #EDE3CF | non | toiles claires : transats, banderoles |
| `MET_Char_Lea_A_Body_HairBrown` | 468 | SmoothPlastic | #5B3A29 | non | cheveux chatains (Lea) |
| `MET_Char_Lea_A_Body_Leather` | 332 | Leather | #3B2A20 | non | cuir sombre : bottes, gants, ceinture, boutons, carnet |
| `MET_Char_Lea_A_Body_Paper` | 44 | SmoothPlastic | #EDE3CF | non | papier creme du plan d'Emile (plaque d'emplacement) |
| `MET_Char_Lea_A_Body_Skin` | 446 | SmoothPlastic | #DEB296 | non | peau des personnages (visage, oreilles, nez) |
| `MET_Char_Lea_A_Body_WoolCharcoal` | 216 | Fabric | #3A3A40 | non | laine anthracite : manteau d'Emile, bonnet et pantalon de Marcel |
| `MET_Char_Lea_A_Body_Yellow` | 20 | SmoothPlastic | #F2C230 | non | canon a neige, signalisation |
| `MET_Char_Lea_A_Clipboard_Paper` | 12 | SmoothPlastic | #EDE3CF | non | papier creme du plan d'Emile (plaque d'emplacement) |
| `MET_Char_Lea_A_Clipboard_WoodLight` | 88 | Wood | #8A5A34 | non | balcons, cadres, mobilier |
| `MET_Char_Lea_A_LeftArm_DownNight` | 260 | Fabric | #1B2A4E | non | doudoune Nuit de Lea (accueil) |
| `MET_Char_Lea_A_LeftArm_Skin` | 136 | SmoothPlastic | #DEB296 | non | peau des personnages (visage, oreilles, nez) |
| `MET_Char_Lea_A_RightArm_DownNight` | 260 | Fabric | #1B2A4E | non | doudoune Nuit de Lea (accueil) |
| `MET_Char_Lea_A_RightArm_Skin` | 136 | SmoothPlastic | #DEB296 | non | peau des personnages (visage, oreilles, nez) |

## Collisions

- Décor sans collision : **CanCollide = false**, CanTouch = false, CanQuery = false sur toutes les pièces.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus (envoi Open Cloud depuis Studio, un seul envoi par objet, aucune clé dans les fichiers).
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Contrôle : comparer la Size du Model au tableau (± 2 %), puis captures en qualité haute et basse (éclairage Realistic).

## Notes

- **Léa** (DEC-046, Art Bible §29 : accueil = doudoune `Night`, bonnet rouge et crayon), même finition qu'Émile et Marcel (lot P7) : statique (pas d'os), **découpée pour `Props.PoseArm`** : chaque bras est une pièce à part, manche verticale dont le **haut de la boîte englobante est l'épaule** ; les mains (`LeftHand`, `RightHand`) et le porte-bloc (`Clipboard`, `ClipboardSheet`) portent `HeldBy` et suivent le bras.
- Tenue : **doudoune matelassée Nuit** #1B2A4E (clé `DownNight`, Fabric) à col montant et fermeture éclair, pantalon de laine anthracite, après-ski en cuir à revers de fourrure crème, **bonnet rouge** à revers et pompon (clé `Fabric` #C8282E, comme `MET_Char_Beanie_A`), **crayon jaune** glissé dans le revers au-dessus de l'oreille droite (pointe taillée couleur bois), cheveux châtains (`HairBrown`) : mèches autour du visage et natte basse attachée d'un lien rouge. **Badge vierge** (`Paper`) sur un cordon rouge : le prénom viendra d'un SurfaceGui (aucun texte en géométrie). **Porte-bloc** dans la main gauche (feuille crème, pince en bois).
- Visage tourné vers le joueur (elle encaisse au guichet) : yeux, sourcils, nez, sourire ; lisible à 10 studs.
- Une seule couleur vive : le rouge du bonnet, du cordon et du lien (même rouge) ; le jaune du crayon est un détail.
- **Noms des MeshParts** : `<Modèle>_<Pièce>_<Clé>` ; après la palette, `tools/blender/finish_p9_studio.luau` renomme les pièces (`LeftArm`, `RightArm`, `LeftHand`, `RightHand`, `Clipboard`, `ClipboardSheet`), pose le pivot entre les pieds et coupe les collisions.
- Collisions : aucune (PNJ derrière le comptoir ; le comptoir porte sa propre collision).

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `pivot` : origine Blender = au sol **entre les pieds**. Depuis le pivot posé par FinishImport (sol, centre de l'emprise), décaler de (-0,00 ; 0 ; +0,00) studs, axes Roblox (fait par `finish_p9_studio.luau`)
- `épaule gauche (studs, axes Roblox, depuis le pivot entre les pieds)` : (-0,95 ; +3,90 ; +0,02)
- `épaule droite (studs, axes Roblox, depuis le pivot entre les pieds)` : (+0,95 ; +3,90 ; +0,02)
- `badge (studs, axes Roblox)` : centre (+0,00 ; +3,25 ; -0,59), 0,40 × 0,50 studs, face vers −Z : SurfaceGui « Léa »
- `hauteur` : 5,60 studs (sommet du pompon)
