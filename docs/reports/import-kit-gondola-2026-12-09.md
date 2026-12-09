# Import — Cabine de télécabine (planche 153b) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Planche 153b « Kit remontées mécaniques » (et planche 07) : **seulement ce qui manquait**.
**Vérification préalable** (scripts et FBX relus) :
- **Poulie de renvoi : déjà visible.** `MET_KitChair_StationBottom_A` et `_StationTop_A` (`model_kit_chair.py`, fonction `bullwheel`, 3 paliers) : poulie horizontale à rayons à 9,7 studs (repère `Bullwheel`), carter et bras d'entraînement à la gare aval ; gares de `assets/models/lift/` : poulie de 2,8 m, carter moteur rouge, chariot de tension. Le moteur jaune isolé de la planche (n° 6) n'est donc pas refait.
- **Cabine d'opérateur : déjà faite.** Groupe `Cabin` de `MET_KitChair_StationBottom_A` (+ `_Look2`, `_Look1`) ; cabane du perchman vitrée de `MET_Lift_StationBottom_A`. Pylône, siège 4 places et perche : déjà faits.
- **Manquait : la cabine de télécabine moderne** (planche 07, « à faire » dans l'inventaire). Faite ici.
La vieille cabine verte `MET_Story_OldCabin_1` (vestige de l'histoire) n'est pas touchée.

## Fichiers

- Script : `tools/blender/model_kit_gondola.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_kit_gondola.py -- . [--no-render]`
- Source : `assets/blender/kit_gondola/kit_gondola.blend`
- Export : `assets/models/kit_gondola/gondola_cabin_a.fbx` (71 Ko) → `MET_KitGondola_Cabin_A`
- Image de contrôle : `assets/models/kit_gondola/kit_gondola_sheet.png`
- Finition Studio : `tools/blender/finish_kit_gondola_studio.luau` (généré, non exécuté)

## `MET_KitGondola_Cabin_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1238** (budget 1500) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **7,49 × 14,79 × 7,42 studs** (2,10 × 4,14 × 2,08 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitGondola_Cabin_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitGondola_Cabin_A_GlassDark` | 48 | Glass | #2B3A4F | — |
| `MET_KitGondola_Cabin_A_Iron` | 300 | Metal | #2A2D33 | — |
| `MET_KitGondola_Cabin_A_Red` | 426 | SmoothPlastic | #C8282E | — |
| `MET_KitGondola_Cabin_A_Rubber` | 164 | Rubber | #1C1C1E | — |
| `MET_KitGondola_Cabin_A_Steel` | 244 | Metal | #8E959C | — |
| `MET_KitGondola_Cabin_A_Timber` | 48 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Cabine de télécabine moderne **8 places** (2 banquettes de bois face à face) : caisse basse **rouge** à bas arrondi, bandeau pare-chocs sombre, **vitrage panoramique** teinté (`GlassDark`, transparence 0,35 posée par la finition, faces des deux côtés : on voit l'intérieur), montants rouges, toit bombé, **2 vantaux coulissants côté +X** (joint et bords `Iron`, poignées `Steel`), porte-skis d'acier à chaque bout avec skis rouges.
- Suspente cintrée vers +X (extérieur de la boucle, loin du pylône) et **pince** à 2 galets : **repère `Grip`** sur le câble, 14,60 studs au-dessus du bas de la cabine (attribut `GripDrop`) : CFrame de la cabine = CFrame du point de câble décalé de −GripDrop en Y, comme les sièges `MET_KitChair_Seat_*`. Sens de marche = −Z Roblox.
- Repères `Door` (quai, devant les portes, tourné vers la cabine), `Seat_A` et `Seat_B` (assises). Aucune collision (objet mobile, comme les sièges). Aucun logo, nom ni numéro (DEC-050).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,00 ; 14,60 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Door` | (4,80 ; 0,00 ; 0,00) | LookVector (-1 ; 0 ; 0) |
| `Seat_A` | (0,00 ; 1,80 ; -2,20) | LookVector (0 ; 0 ; 1) |
| `Seat_B` | (0,00 ; 1,80 ; 2,20) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `GripDrop` = 14.6.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |
|---|---|---|---|---|
| `MET_KitGondola_Cabin_A` | Cabine de télécabine moderne, suspente et pince | 7,49 × 14,79 × 7,42 | 1238 / 1500 | 7 |

Total : 1238 triangles. Y = hauteur ; Z = profondeur (avant vers −Z).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.KitGondola`) :
   - `FinishImport { name = "MET_KitGondola_Cabin_A", folder = "KitGondola", x = 7.49, y = 14.79, z = 7.42, parts = 7 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_kit_gondola_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- **Gare de télécabine non faite** (planche 08, prévue après l'alpha) : avec un câble à 14,60 studs au-dessus du bas de la cabine, les gares du télésiège (câble à 9,7 studs) ne conviennent pas ; une ligne de télécabine demande sa propre gare (câble ≈ 15 studs, quai au niveau du plancher). Les pylônes du télésiège (câble à 20 studs) peuvent porter la cabine : bas de cabine à ≈ 5,4 studs du sol au pylône.
- Pas de variantes palier 1 et 2 (planches 67b et 112) : à faire avec la gare, si la télécabine entre dans le jeu.
- Vitrage en faces simples doublées (pas d'épaisseur) ; à contrôler en qualité basse avec la transparence 0,35.

## Résultat de l'import (2026-12-09, Studio Director)

Statut : **importé dans Studio** (MET_Sandbox, place v373). Accord du créateur : « Oui », 2026-12-09 12:39 UTC (4 kits, 15 modèles).

| Modèle | Asset ID | Size mesurée (studs) | MeshParts | Finition |
|---|---|---|---|---|
| MET_KitGondola_Cabin_A | 110632743045344 | 7.49 × 14.79 × 7.42 | 7 | 0 collision, 4 repères |

- Envoi Open Cloud : un seul envoi par FBX, modération « Approved » pour tous.
- `FinishImport` : écart de taille ≤ 0,5 % sur les 3 axes, aucun quart de tour, aucune clé de palette inconnue ; rangés dans `ReplicatedStorage.MET_Assets.KitGondola` (dossier créé).
- Script de finition exécuté sur le dossier : sortie `[MET]` conforme aux nombres de collisions et de repères de cette fiche.
- Captures (copies sur sol temporaire, supprimées ensuite) : `docs/reports/import-kits-4-studio-2026-12-09.jpg` et `import-kits-4-studio-detail-2026-12-09.jpg` ; façades vers −Z, rien à l'envers. Capture en qualité basse non faite.
- `MET_ImportStaging` vide et retiré. Pas encore posés dans le monde ni vérifiés en jeu.

