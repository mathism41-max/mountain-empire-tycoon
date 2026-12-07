# Fiche d'import — Bonnet de laine du personnel (crayon de Léa à part) (`MET_Char_Beanie_A`)

Lot **P5** · famille `characters` · généré le 2026-12-07 par `tools/blender/build_assets.py` (char_beanie).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/characters/char_beanie.blend` |
| Export | `assets/models/characters/char_beanie.fbx` (25 Ko) — aperçu `char_beanie_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . char_beanie` |
| Triangles (FBX relu) | **238** (budget 300) — OK |
| Dimensions (m) | 0,42 × 0,41 × 0,25 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 1,49 × 1,46 × 0,90 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **1,49 × 0,90 × 1,46 studs** (tolérance ± 2 %) |
| Origine | repère de tête (centre de la tête à 1 stud au-dessus de z = 0) ; min Z = 0,314 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 2 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Char_Beanie_A_Fabric` | 208 | Fabric | #C8282E | non | toiles rouges : parasols, drapeaux, banderoles |
| `MET_Char_Beanie_A_Yellow` | 30 | SmoothPlastic | #F2C230 | non | canon a neige, signalisation |

## Collisions

- Décor sans collision : **CanCollide = false**, CanTouch = false, CanQuery = false sur toutes les pièces.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus (envoi Open Cloud depuis Studio, un seul envoi par objet, aucune clé dans les fichiers).
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Contrôle : comparer la Size du Model au tableau (± 2 %), puis captures en qualité haute et basse (éclairage Realistic).

## Notes

- Accessoire de PNJ R15 (fiche §B) : couleur du corps par `BodyColors`, **un couvre-chef par métier**. Repère commun aux 3 accessoires : tête R15 de 1,2 × 1,2 × 1,2 studs ; ils s'emboîtent (casque + masque) sans réglage.
- **Montage en Accessory** (Studio Director, après import et palette) : créer un `Accessory`, y mettre la MeshPart « poignée » renommée `Handle`, ajouter dans `Handle` une `Attachment` nommée **`HatAttachment`** à la position donnée dans les repères ; souder les autres MeshParts à `Handle` (WeldConstraint) ; toutes les pièces **Anchored = false**, Massless = true, CanCollide/CanTouch/CanQuery = false (le script de palette ancre tout : décocher Anchored ensuite).
- Variante sans Accessory (PNJ fixes) : souder les pièces à `Head` avec le décalage « centre de la poignée depuis le centre de la tête ».
- Ajustement : l'ajustement sur la vraie tête des PNJ (R15 par défaut, HeadScale) n'est **pas vérifié** ; si besoin, agrandir toutes les pièces du même facteur (Size) et la position de l'Attachment avec.
- Bonnet à revers `_Fabric` recoloré par le code : Léa `Red` #C8282E, location `PisteBlue` #2F6FD6, perchman `Orange` #E8772E.
- `_Yellow` = **crayon de Léa** glissé dans le revers au-dessus de l'oreille droite (CINEMATIQUE_OUVERTURE_V2) : supprimer cette pièce pour les autres PNJ.
- Bord bas à +0,12 stud du centre de la tête (au-dessus des yeux), sommet à 0,42 stud au-dessus du crâne (bonnet un peu haut, comme sur la planche 44).

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `poignée` : `MET_Char_Beanie_A_Fabric` (renommée `Handle`)
- `HatAttachment (Position dans Handle, studs, axes Roblox)` : (+0,000 ; +0,030 ; -0,020)
- `centre de la poignée depuis le centre de la tête (soudure à Head, studs, axes Roblox)` : (+0,000 ; +0,570 ; +0,020)
