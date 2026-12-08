# Import — Lampadaire de la Grand-Rue (`MET_Village_StreetLamp`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_StreetLamp`, lampadaire en fer forgé, 2 × 2 × 10 studs, 200 triangles, 16 exemplaires `V_Lights` le long de la Grand-Rue) et §3.1 plaque 22. Inspiration : planche 77 ; aucun texte. Ampoule = repère `Lights_1`.

## Fichiers

- Script : `tools/blender/model_village_streetlamp.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_streetlamp.py -- . [--no-render]`
- Source : `assets/blender/village/streetlamp.blend`
- Export : `assets/models/village/streetlamp.fbx` (26 Ko) → `MET_Village_StreetLamp`
- Image de contrôle : `assets/models/village/streetlamp_sheet.png`
- Finition Studio : `tools/blender/finish_village_streetlamp_studio.luau` (généré, non exécuté)

## `MET_Village_StreetLamp`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **176** (budget 200) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **2,00 × 10,00 × 2,00 studs** (0,56 × 2,80 × 0,56 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_StreetLamp_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_StreetLamp_Glass` | 12 | SmoothPlastic | #FFB65C | — |
| `MET_Village_StreetLamp_Iron` | 156 | Metal | #2A2D33 | — |

Pièces nommées pour le code :
- Vitre de la lanterne `MET_Village_StreetLamp_Glass` : éteinte par la finition (Glass #2B3A4F), lueur rangée dans l'attribut `GlowColor` = #FFB65C. Plaque 22 « 16 lampadaires qui s'allument l'un après l'autre en descendant la rue » : pour chaque copie, `Color = GlowColor`, `Material = Neon` et une PointLight au repère `Lights_1` (centre de la vitre) ; attribut `Lit` à tenir à jour.
- Pivot = pied du mât (centre de la boîte 2 × 2) ; potence vers −Z (LookVector) : tourner chaque copie pour que la lanterne penche au-dessus de la rue.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_1` | (0,00 ; 7,55 ; -0,66) | — |

Collisions : dossier `Colliders`, 2 Parts invisibles (Base, Pole) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Lit` = false.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_StreetLamp", folder = "Village", x = 2, y = 10, z = 2, parts = 3 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_streetlamp_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Pas de volutes (budget de 200 triangles × 16 copies) : la potence a une simple console oblique.
- 16 PointLight pour la rue sur ≤ 24 par village (§10) : le Lead peut n'en allumer qu'une sur deux et garder la vitre Neon sur toutes.
