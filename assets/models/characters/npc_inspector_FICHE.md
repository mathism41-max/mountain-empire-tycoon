# Fiche d'import — PNJ : inspecteur du Guide des Neiges, version provisoire (manteau, chapeau, carnet rouge) (`MET_NPC_Inspector_A`)

Lot **V10** · famille `characters` · généré le 2026-12-08 par `tools/blender/build_assets.py` (npc_inspector).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/characters/npc_inspector.blend` |
| Export | `assets/models/characters/npc_inspector.fbx` (122 Ko) — aperçu `npc_inspector_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . npc_inspector` |
| Triangles (FBX relu) | **2460** (budget 2500) — OK |
| Dimensions (m) | 0,85 × 1,48 × 1,56 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 3,03 × 5,30 × 5,56 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **3,03 × 5,56 × 5,30 studs** (tolérance ± 2 %) |
| Origine | au sol sous les skis, entre les pieds (pivot du personnage), face avant = −Z Roblox ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 11 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_NPC_Inspector_A_Body_Beanie` | 144 | Fabric | #C8282E | non | bonnet et echarpe tricotes des visiteurs (couleur posee par le code) |
| `MET_NPC_Inspector_A_Body_Gear` | 336 | Fabric | #2B2D33 | non | pantalon de ski, chaussures, gants, sangles, sac (sombre) |
| `MET_NPC_Inspector_A_Body_Hair` | 188 | SmoothPlastic | #D2CFC8 | non | cheveux, sourcils et moustache blancs des anciens |
| `MET_NPC_Inspector_A_Body_Helmet` | 148 | SmoothPlastic | #F2F2EE | non | casque des visiteurs (couleur posee par le code) |
| `MET_NPC_Inspector_A_Body_Jacket` | 580 | Fabric | #2F6FD6 | non | veste des visiteurs (couleur posee par le code) |
| `MET_NPC_Inspector_A_Body_Red` | 44 | SmoothPlastic | #C8282E | non | rouge signaletique : filets, secours, enseignes |
| `MET_NPC_Inspector_A_Body_Skin` | 252 | SmoothPlastic | #DEB296 | non | peau des personnages (visage, oreilles, nez) |
| `MET_NPC_Inspector_A_LeftLeg_Gear` | 196 | Fabric | #2B2D33 | non | pantalon de ski, chaussures, gants, sangles, sac (sombre) |
| `MET_NPC_Inspector_A_Poles_Iron` | 120 | Metal | #2A2D33 | non | fer forge, poulies, quincaillerie |
| `MET_NPC_Inspector_A_RightLeg_Gear` | 196 | Fabric | #2B2D33 | non | pantalon de ski, chaussures, gants, sangles, sac (sombre) |
| `MET_NPC_Inspector_A_Skis_SkiBase` | 256 | SmoothPlastic | #1B2A4E | non | skis et fixations (couleur posee par le code) |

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
- **Inspecteur du Guide des Neiges, VERSION PROVISOIRE** (CONTENU_V1 §3.10 ; planche 63) : construit comme un visiteur (mêmes pièces, skis et bâtons compris, masqués à pied) pour que le code puisse « donner l'allure de l'inspecteur » à l'un des 15 figurants. Long **manteau** jusqu'aux genoux (pièce `Jacket`, à recolorer en bleu nuit #2B3A55), **chapeau à bord** et ruban (pièce `Helmet`, à recolorer #1B2A4E), écharpe (pièce `Beanie`, conseillé #7A4A2E, le tartan viendra plus tard), lunettes rondes (monture dans `Gear`, pas de pièce `Lens`), cheveux gris et **moustache blanche** (`Hair`), **carnet rouge** dans la main gauche (`Red`, signe distinctif de loin, CONTENU_V1 §3.10), stylo dans la main droite. **11 MeshParts** (2 de plus que le budget des visiteurs : `Hair` pour la moustache et `Red` pour le carnet) : un seul inspecteur visible à la fois.
- Limites de la version provisoire : pas d'insigne au flocon, pas de boutons dorés ni de rangée de boutons, visage sans expression (planche 63 : version finale à faire après validation du Guide des Neiges) ; la jupe du manteau ne suit pas les jambes quand le code les balance (légère traversée).

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `pivot` : origine Blender = au sol (dessous des skis) **entre les pieds**. Depuis le pivot posé par FinishImport (sol, centre de l'emprise), décaler de (-0,00 ; 0 ; +0,31) studs, axes Roblox (fait par `finish_p9_studio.luau`)
- `semelle (studs)` : 0,13 au-dessus du pivot (épaisseur des skis et des fixations) : à pied, skis masqués, abaisser le modèle de 0,13 stud
- `hanche Left (studs, axes Roblox, depuis le pivot)` : (-0,35 ; +2,48 ; -0,08) = haut de la boîte de la jambe
- `hanche Right (studs, axes Roblox, depuis le pivot)` : (+0,35 ; +2,48 ; -0,08) = haut de la boîte de la jambe
- `hauteur` : 5,56 studs
