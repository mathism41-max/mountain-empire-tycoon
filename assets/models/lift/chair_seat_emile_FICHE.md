# Fiche d'import — Vieux siège 2 places du télésiège d'Émile, pendu à sa pince (`MET_Lift_ChairSeat_A`)

Lot **P7** · famille `lift` · généré le 2026-12-07 par `tools/blender/build_assets.py` (chair_seat_emile).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/lift/chair_seat_emile.blend` |
| Export | `assets/models/lift/chair_seat_emile.fbx` (60 Ko) — aperçu `chair_seat_emile_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . chair_seat_emile` |
| Triangles (FBX relu) | **1124** (budget 1500) — OK |
| Dimensions (m) | 1,20 × 0,58 × 1,79 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 4,29 × 2,09 × 6,39 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **4,29 × 6,39 × 2,09 studs** (tolérance ± 2 %) |
| Origine | axe du siège au sol (le cadre commence 0,35 stud au-dessus) ; pivot voulu = la pince (voir repères) ; min Z = 0,099 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 4 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Lift_ChairSeat_A_Iron` | 316 | Metal | #2A2D33 | non | fer forge, poulies, quincaillerie |
| `MET_Lift_ChairSeat_A_PaintFir` | 396 | Wood | #3C6B4E | non | peinture vert sapin des objets d'epoque d'Emile (telesiege 1962) |
| `MET_Lift_ChairSeat_A_Rust` | 324 | CorrodedMetal | #8B4A2B | non | fer rouille : pince et suspente du vieux siege |
| `MET_Lift_ChairSeat_A_Snow` | 88 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |

## Collisions

- Décor sans collision : **CanCollide = false**, CanTouch = false, CanQuery = false sur toutes les pièces.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus (envoi Open Cloud depuis Studio, un seul envoi par objet, aucune clé dans les fichiers).
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Contrôle : comparer la Size du Model au tableau (± 2 %), puis captures en qualité haute et basse (éclairage Realistic).

## Notes

- Vestige du télésiège d'Émile (1962) à x ≈ −125 (DEC-051), et siège qui se balance au plan 3 de l'ouverture (écart E2 : le siège montré doit être celui du vestige). Référence : planche 52 (siège double, lattes vertes, cadre de tube, « bois fendu »), sans aucun texte ni plaque.
- Pièces : `_PaintFir` (lattes de bois peint vert sapin #3C6B4E, Art Bible §29 : première utilisation, clé ajoutée), `_Iron` (cadre en tube : côtés, accoudoirs, traverses), `_Rust` (suspente et pince rouillées, CorrodedMetal), `_Snow` (neige tassée sur l'assise et sur la pince). Une latte du dossier est cassée (deux morceaux, un trou).
- Le câble passe dans la pince **le long de l'axe avant/arrière** (Y Blender = Z Roblox) : les passagers regardent dans le sens du câble. Le câble n'est pas modélisé (le code pose le sien).
- **Pivot à la pince** : FinishImport pose le pivot au sol au centre ; `finish_cinematic_p7_studio.luau` le remonte sur le centre du câble dans la pince (repère ci-dessous). Pour balancer le siège, le code fait `siege:PivotTo(pointDuCable * CFrame.Angles(angle, 0, 0))` : tout le modèle tourne autour du câble.
- **Code actuel** (`Props.HangingSeat`) : il cherche `Props/MET_Prop_OldChairSeat`, ne déplace pas le modèle de l'Art et balance seulement des pièces nommées `Seat` et `Hanger` enfants directs : à adapter par le Lead (PivotTo ci-dessus). Le script de finition renomme quand même `_PaintFir` → `Seat`, `_Rust` → `Hanger`.
- Collisions : aucune (le siège pend au-dessus de la neige ; accessoire local en cinématique).

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `pivot` : depuis le pivot posé par FinishImport (sol, centre de l'emprise), décaler de (+0,00 ; +6,17 ; -0,05) studs, axes Roblox, pour le poser sur le câble (fait par `finish_cinematic_p7_studio.luau`)
- `pince (centre du câble)` : (+0,00 ; +6,52 ; +0,15) studs depuis l'origine Blender ; le câble passe le long de l'axe Z Roblox (avant/arrière)
- `places` : 2 places de 2,05 studs (lattes de 4,10 studs) ; assise à 0,62 stud au-dessus de l'origine (0,27 au-dessus du bas du cadre), 5,9 studs sous le câble
