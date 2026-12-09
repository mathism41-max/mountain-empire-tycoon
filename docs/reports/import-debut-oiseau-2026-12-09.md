# Import — Oiseau des montagnes qui guide (technique 4) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Studio Director, technique 4 de DEC-110 (« un oiseau des montagnes qui guide, en plus du faisceau, sans toucher aux pas au sol »). Espèce : **chocard à bec jaune**, l'oiseau des cimes alpines (noir, bec jaune, pattes rouges) : silhouette lisible de loin sur la neige. ≈ 2 fois la taille réelle (envergure ≈ 5,8 studs). Ce n'est pas `MET_Animal_Birds` (mésanges et rouge-gorge de 0,14 m sur une branche, squelette) : trop petits pour guider.

## Fichiers

- Script : `tools/blender/model_debut_kit.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_debut_kit.py -- . [--no-render]`
- Source : `assets/blender/kit_debut/oiseau.blend`
- Export : `assets/models/kit_debut/chough.fbx` (45 Ko) → `MET_Animal_Chough`
- Image de contrôle : `assets/models/kit_debut/debut_oiseau_sheet.png`
- Finition Studio : `tools/blender/finish_debut_oiseau_studio.luau` (généré, non exécuté)

## `MET_Animal_Chough`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **374** (budget 600) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **5,79 × 1,79 × 2,99 studs** (1,62 × 0,50 × 0,84 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Animal_Chough_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Animal_Chough_Plumage` | 180 | SmoothPlastic | #1A1A20 | — |
| `MET_Animal_Chough_Red` | 48 | SmoothPlastic | #C8282E | — |
| `MET_Animal_Chough_White` | 40 | SmoothPlastic | #F2F2EE | — |
| `MET_Animal_Chough_WingL_Plumage` | 44 | SmoothPlastic | #1A1A20 | — |
| `MET_Animal_Chough_WingR_Plumage` | 44 | SmoothPlastic | #1A1A20 | — |
| `MET_Animal_Chough_Yellow` | 10 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- **Pas de squelette** : 5 MeshParts dont 2 ailes séparées `MET_Animal_Chough_WingL_Plumage` et `…_WingR_Plumage`, articulées par le code autour des repères `WingL` / `WingR` (Attachments à l'épaule, LookVector = vers l'avant de l'oiseau). Pose importée = ailes déployées (vol plané).
- Battement (vol) : `aile.CFrame = epaule * CFrame.Angles(0, 0, ±a) * epaule:Inverse() * repos`, a de −35° à +35°, signe opposé pour les deux ailes, ≈ 3 battements par seconde puis plané. Ailes repliées (posé, ex. sur la clé) : `CFrame.Angles(0, ±math.rad(85), 0)` dans le même repère (aile vers l'arrière, le long du dos ; +85° à gauche, −85° à droite) ; voir la planche.
- Réduire les mouvements : planer seulement (pas de battement), trajets plus lents. Pivot = entre les pattes (repère `Feet`) pour se poser ; `Head` pour orienter le regard. Aucune collision.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `WingL` | (-0,30 ; 1,25 ; -0,06) | LookVector (0 ; 0 ; -1) |
| `WingR` | (0,30 ; 1,25 ; -0,06) | LookVector (0 ; 0 ; -1) |
| `Head` | (0,00 ; 1,45 ; -0,85) | LookVector (0 ; 0 ; -1) |
| `Feet` | (0,00 ; 0,00 ; -0,10) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Animals`) :
   - `FinishImport { name = "MET_Animal_Chough", folder = "Animals", x = 5.79, y = 1.79, z = 2.99, parts = 7 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_debut_oiseau_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Brass`, `Canvas`, `Plumage`, `CutWood` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé.
- Animation à coder (CFrame des ailes) : aucune Animation à envoyer.
- Plumage uni (SmoothPlastic noir) : pas de texture de plumes.

## Résultat de l'import (Studio Director, 2026-12-10 00:05 heure de Mathis)
Statut : **importé dans Studio** (MET_Sandbox, place version 432). Pas encore vérifié en jeu. Accord : « Oui pour animation et l'import dorénavant » (créateur).
Kit du début, 9 modèles, tous approuvés par la modération :
| Modèle | Asset | Taille mesurée (studs) |
|---|---|---|
| MET_Story_SteveKey | 109235792402303 | 3,54 × 0,25 × 1,00 (X +2 %, arrondi d'un objet plat mis à l'échelle sur 0,25) |
| MET_Wake_StartTarp | 118818722174241 | 3,00 × 7,15 × 1,23 |
| MET_Wake_StartTarp_Fallen | 74047416137341 | 3,37 × 0,63 × 2,19 |
| MET_Wake_StationSign | 128465786565305 | 19,00 × 11,81 × 2,60 |
| MET_Wake_SnowySteps | 102955800757205 | 6,60 × 4,17 × 6,20 |
| MET_Secret_FreshSnowman | 106815558881019 | 4,06 × 4,91 × 3,58 |
| MET_Secret_Calendar | 106614817927607 | 2,10 × 3,36 × 0,74 |
| MET_Secret_PylonCarving | 82730447992812 | 1,80 × 2,80 × 0,40 |
| MET_Animal_Chough | 110585507116552 | 5,79 × 1,79 × 2,99 |
- FinishImport : nombres de MeshParts conformes, aucune clé de palette inconnue, aucun demi-tour retiré, liens de package coupés. Dossiers créés : `MET_Assets.Wake`, `Secrets`, `Story` (Animals existait).
- Finitions (`tools/studio/FinishDebut_*.luau`, copies exactes des scripts de l'Art) : sorties `[MET]` : souvenir 1, réveil 4, secrets 3, oiseau 1 modèle(s) finis (repères, collisions, ampoules éteintes de l'enseigne).
- Capture : `import-debut-studio-2026-12-10.jpg`. Aperçu supprimé, `MET_ImportStaging` vide.
