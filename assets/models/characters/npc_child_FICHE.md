# Fiche d'import — Visiteur : enfant (casque, masque, petits skis) (`MET_NPC_Child_A`)

Lot **P9** · famille `characters` · généré le 2026-12-07 par `tools/blender/build_assets.py` (npc_child).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/characters/npc_child.blend` |
| Export | `assets/models/characters/npc_child.fbx` (100 Ko) — aperçu `npc_child_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . npc_child` |
| Triangles (FBX relu) | **2144** (budget 2500) — OK |
| Dimensions (m) | 0,51 × 0,88 × 1,08 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 1,84 × 3,13 × 3,85 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **1,84 × 3,85 × 3,13 studs** (tolérance ± 2 %) |
| Origine | au sol sous les skis, entre les pieds (pivot du personnage), face avant = −Z Roblox ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 8 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_NPC_Child_A_Body_Gear` | 416 | Fabric | #2B2D33 | non | pantalon de ski, chaussures, gants, sangles, sac (sombre) |
| `MET_NPC_Child_A_Body_Helmet` | 200 | SmoothPlastic | #F2F2EE | non | casque des visiteurs (couleur posee par le code) |
| `MET_NPC_Child_A_Body_Jacket` | 632 | Fabric | #2F6FD6 | non | veste des visiteurs (couleur posee par le code) |
| `MET_NPC_Child_A_Body_Lens` | 68 | SmoothPlastic | #2E3F66 | non | ecran du masque de ski (bleu nuit reflechissant) |
| `MET_NPC_Child_A_Body_Skin` | 180 | SmoothPlastic | #DEB296 | non | peau des personnages (visage, oreilles, nez) |
| `MET_NPC_Child_A_LeftLeg_Gear` | 196 | Fabric | #2B2D33 | non | pantalon de ski, chaussures, gants, sangles, sac (sombre) |
| `MET_NPC_Child_A_RightLeg_Gear` | 196 | Fabric | #2B2D33 | non | pantalon de ski, chaussures, gants, sangles, sac (sombre) |
| `MET_NPC_Child_A_Skis_SkiBase` | 256 | SmoothPlastic | #1B2A4E | non | skis et fixations (couleur posee par le code) |

## Collisions

- Décor sans collision : **CanCollide = false**, CanTouch = false, CanQuery = false sur toutes les pièces.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus (envoi Open Cloud depuis Studio, un seul envoi par objet, aucune clé dans les fichiers).
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Contrôle : comparer la Size du Model au tableau (± 2 %), puis captures en qualité haute et basse (éclairage Realistic).

## Notes

- **Figurant de visiteur** (VisitorController) : **sans Humanoid, sans os, sans animation** (décision du lot P9, voir Art Bible §31) : le code clone le modèle (pool), ancre une pièce racine et soude les autres, comme les Parts d'aujourd'hui.
- **Pièces** (après `finish_p9_studio.luau`) : `Jacket` (veste, **recolorée par le code**), `Helmet` ou `Beanie` (**recoloré**), `Skin`, `Gear` (pantalon des hanches, gants, monture, sac : sombre), `Lens` (écran du masque), `LeftLeg` / `RightLeg` (pantalon + chaussure ; **haut de la boîte = hanche**, même convention que `Props.PoseArm`), `Skis` (**recolorables**, attribut `HeldBy = LeftLeg` : assis, les skis suivent la **position** du pied gauche mais restent presque horizontaux, spatules baissées de 15°), `Poles` (bâtons). À pied : masquer `Skis` et `Poles` (comme `figure.skis` aujourd'hui) et abaisser de la semelle.
- Collisions : aucune (CanCollide, CanQuery, CanTouch = false ; CastShadow = false conseillé, comme les figurants actuels).
- Matières : `Jacket` et `Beanie` en Fabric, `Gear` Fabric, `Helmet`, `Lens`, `SkiBase` SmoothPlastic, bâtons `Iron` (Metal) ; pas de texture (Art Bible §21). Aucun logo, aucun texte, aucune marque.
- Même maillage pour tous les visiteurs d'un archétype (clones) : Roblox regroupe les maillages identiques au rendu.
- **Budget : 2 500 triangles et 9 MeshParts au plus par visiteur** (Art Bible §31 : ≈ un avatar R15 simple). 15 visiteurs visibles (D3) ≈ 36 000 triangles ; plafond de 40 ≈ 100 000. `RenderFidelity = Automatic` : le moteur simplifie les visiteurs lointains. Coût à mesurer en jeu par le QA (non vérifié).
- **Enfant** (familles, Art Bible §9) : même construction que le skieur, **réduite à 0,68** avec une **tête 1,22 fois plus grosse** (proportions d'enfant lisibles de loin), casque + masque, **pas de bâtons** (pièce `Poles` absente : le code doit l'accepter), skis courts.
- Couleurs conseillées : veste vive (jaune #F2B134, vert #3E9B5A, violet #7A4FB5), casque d'une autre couleur vive.

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `pivot` : origine Blender = au sol (dessous des skis) **entre les pieds**. Depuis le pivot posé par FinishImport (sol, centre de l'emprise), décaler de (-0,00 ; 0 ; +0,19) studs, axes Roblox (fait par `finish_p9_studio.luau`)
- `semelle (studs)` : 0,09 au-dessus du pivot (épaisseur des skis et des fixations) : à pied, skis masqués, abaisser le modèle de 0,09 stud
- `hanche Left (studs, axes Roblox, depuis le pivot)` : (-0,24 ; +1,69 ; -0,05) = haut de la boîte de la jambe
- `hanche Right (studs, axes Roblox, depuis le pivot)` : (+0,24 ; +1,69 ; -0,05) = haut de la boîte de la jambe
- `hauteur` : 3,84 studs
