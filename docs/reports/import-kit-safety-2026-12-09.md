# Import — Kit sécurité et balisage (planche 158b) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Planche 158b « Kit sécurité et balisage de piste » : **seulement ce qui manquait** au projet.
**Déjà au projet, non refait** : filets et matelas de pylône (`lift/pylon_pad`, planche 22, kit des pistes), barrière de file d'attente (`lift/queue_barrier`, `queue_gate`), jalon de piste `MET_Sign_Marker_A`.
**Corrections imposées** : **croix blanche sur fond orange** (jamais de croix rouge sur fond blanc, emblème protégé) ; texte « SOS » et pictogramme posés par le jeu sur un panneau vierge ; aucun logo (DEC-050).
**Jalon jaune et noir** : `MET_Sign_Marker_A` ne peut pas l'obtenir par recoloration (une pièce `_Accent` et une seule bague blanche : on n'obtient qu'un jalon jaune à bague blanche) : variante dédiée, 2 MeshParts.

## Fichiers

- Script : `tools/blender/model_kit_safety.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_kit_safety.py -- . [--no-render]`
- Source : `assets/blender/kit_safety/kit_safety.blend`
- Export : `assets/models/kit_safety/rescue_sled_a.fbx` (50 Ko) → `MET_KitSafety_RescueSled_A`
- Export : `assets/models/kit_safety/sos_post_a.fbx` (41 Ko) → `MET_KitSafety_SOSPost_A`
- Export : `assets/models/kit_safety/danger_pole_a.fbx` (22 Ko) → `MET_KitSafety_DangerPole_A`
- Image de contrôle : `assets/models/kit_safety/kit_safety_sheet.png`
- Finition Studio : `tools/blender/finish_kit_safety_studio.luau` (généré, non exécuté)

## `MET_KitSafety_RescueSled_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **764** (budget 1200) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **3,33 × 3,00 × 15,04 studs** (0,93 × 0,84 × 4,21 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSafety_RescueSled_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSafety_RescueSled_A_Orange` | 192 | SmoothPlastic | #E8772E | — |
| `MET_KitSafety_RescueSled_A_Rubber` | 180 | Rubber | #1C1C1E | — |
| `MET_KitSafety_RescueSled_A_Steel` | 336 | Metal | #8E959C | — |
| `MET_KitSafety_RescueSled_A_White` | 48 | SmoothPlastic | #F2F2EE | — |

Pièces nommées pour le code :
- Traîneau de secours (akja) des pisteurs : coque **orange** à étrave relevée (coque fermée : extérieur, intérieur, liston), main courante `Steel` tout autour sur supports, **3 sangles** sombres à boucles, 2 brancards de traction à poignées en T, corde lovée. **Croix blanche sur fond orange** (`White`) aux deux flancs avant : jamais de croix rouge sur fond blanc (emblème protégé).
- Repères : `Patient` (blessé allongé, tête vers l'avant), `Pull` (place du pisteur qui tire, au bout des brancards, tourné vers le traîneau). Collision : `Hull` (coque seule, pas les brancards). Longueur 9,4 studs (2,6 m) + brancards ; s'attelle aussi derrière `MET_Vehicle_Snowmobile` (non modélisé ici).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Patient` | (0,00 ; 1,00 ; 0,50) | LookVector (0 ; 0 ; -1) |
| `Pull` | (0,00 ; 0,00 ; -7,60) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Hull) ; aucune MeshPart ne collisionne.

## `MET_KitSafety_SOSPost_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **356** (budget 800) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **3,12 × 8,37 × 2,40 studs** (0,87 × 2,34 × 0,67 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSafety_SOSPost_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSafety_SOSPost_A_Iron` | 36 | Metal | #2A2D33 | — |
| `MET_KitSafety_SOSPost_A_Red` | 44 | SmoothPlastic | #C8282E | — |
| `MET_KitSafety_SOSPost_A_Sign_Red` | 12 | SmoothPlastic | #C8282E | — |
| `MET_KitSafety_SOSPost_A_Snow` | 132 | Snow | #F4F7FB | — |
| `MET_KitSafety_SOSPost_A_Timber` | 124 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Borne d'appel SOS : poteau de bois à jambes de force, abri à toit à deux pans **enneigé**, armoire **rouge** (`Red`). **Porte vierge** `MET_KitSafety_SOSPost_A_Sign_Red` (1,9 × 2,15 studs, face avant) : le jeu y pose « SOS » et le pictogramme de téléphone en SurfaceGui (Face = Front, texte blanc) ; **aucun texte modélisé**.
- Repères : `Sign` (centre de la porte, tourné vers l'avant), `Use` (place du visiteur qui appelle, tourné vers la borne). Collisions : `Post` et `Box`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Use` | (0,00 ; 0,00 ; -2,20) | LookVector (0 ; 0 ; 1) |
| `Sign` | (0,00 ; 5,82 ; -0,79) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Post, Box) ; aucune MeshPart ne collisionne.

## `MET_KitSafety_DangerPole_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **162** (budget 200) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **0,22 × 6,32 × 0,22 studs** (0,06 × 1,77 × 0,06 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSafety_DangerPole_A_PisteBlack` | 90 | SmoothPlastic | #1A1A1A | — |
| `MET_KitSafety_DangerPole_A_Yellow` | 72 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- Jalon de danger à **bandes alternées jaunes et noires** (`Yellow`, `PisteBlack`), 6,3 studs (1,75 m) : à planter par paires ou en ligne devant un obstacle, un pylône, un croisement. `MET_Sign_Marker_A` ne peut pas l'obtenir par recoloration (une seule pièce `_Accent` et une seule bague blanche). 2 MeshParts, sans collision, sans `_Anchor` (pièce répétée ; pivot au pied, centré).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |
|---|---|---|---|---|
| `MET_KitSafety_RescueSled_A` | Traîneau de secours (akja), croix blanche sur fond orange | 3,33 × 3,00 × 15,04 | 764 / 1200 | 5 |
| `MET_KitSafety_SOSPost_A` | Borne d'appel SOS, porte vierge pour le texte du jeu | 3,12 × 8,37 × 2,40 | 356 / 800 | 6 |
| `MET_KitSafety_DangerPole_A` | Jalon de danger à bandes jaunes et noires | 0,22 × 6,32 × 0,22 | 162 / 200 | 2 |

Total : 1282 triangles. Y = hauteur ; Z = profondeur (avant vers −Z).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.KitSafety`) :
   - `FinishImport { name = "MET_KitSafety_RescueSled_A", folder = "KitSafety", x = 3.33, y = 3, z = 15.04, parts = 5 }`
   - `FinishImport { name = "MET_KitSafety_SOSPost_A", folder = "KitSafety", x = 3.12, y = 8.37, z = 2.4, parts = 6 }`
   - `FinishImport { name = "MET_KitSafety_DangerPole_A", folder = "KitSafety", x = 0.22, y = 6.32, z = 0.22, parts = 2 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_kit_safety_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Texte « SOS » et pictogramme : SurfaceGui à poser par le code (Lead ou UI) sur `_Sign_Red`, Face = Front.
- Traîneau non attelé : pas de point d'attelage modélisé sur la motoneige ; repère `Pull` pour un pisteur à pied.

## Résultat de l'import (2026-12-09, Studio Director)

Statut : **importé dans Studio** (MET_Sandbox, place v373). Accord du créateur : « Oui », 2026-12-09 12:39 UTC (4 kits, 15 modèles).

| Modèle | Asset ID | Size mesurée (studs) | MeshParts | Finition |
|---|---|---|---|---|
| MET_KitSafety_RescueSled_A | 136847705952606 | 3.33 × 3.00 × 15.04 | 5 | 1 collision, 2 repères |
| MET_KitSafety_SOSPost_A | 106172565650954 | 3.12 × 8.37 × 2.40 | 6 | 2 collisions, 2 repères |
| MET_KitSafety_DangerPole_A | 84032267140726 | 0.22 × 6.32 × 0.22 | 2 | 0 collision |

- Envoi Open Cloud : un seul envoi par FBX, modération « Approved » pour tous.
- `FinishImport` : écart de taille ≤ 0,5 % sur les 3 axes, aucun quart de tour, aucune clé de palette inconnue ; rangés dans `ReplicatedStorage.MET_Assets.KitSafety` (dossier créé).
- Script de finition exécuté sur le dossier : sortie `[MET]` conforme aux nombres de collisions et de repères de cette fiche.
- Captures (copies sur sol temporaire, supprimées ensuite) : `docs/reports/import-kits-4-studio-2026-12-09.jpg` et `import-kits-4-studio-detail-2026-12-09.jpg` ; façades vers −Z, rien à l'envers. Capture en qualité basse non faite.
- `MET_ImportStaging` vide et retiré. Pas encore posés dans le monde ni vérifiés en jeu.

