# Import — Dameuse améliorable : pièces du kit et bandes damées — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande du Studio Director (2026-12-09, DEC-085) : `docs/design/DAMEUSE_AMELIORABLE.md` §10, couloir C : 8 pièces ajoutées sur la dameuse existante `MET_Vehicle_Groomer_A` (kit DEC-084, aucun nouveau véhicule, rouge #C8282E seule couleur vive) et la texture de stries `groom_tracks` en 4 largeurs (16, 19, 22, 25 studs).

Statut honnête : **généré + exporté + FBX relu dans Blender** (exécuté localement). Rien n'est importé, rien n'est vérifié en jeu. La dameuse elle-même n'est ni modifiée ni ré-envoyée.

## Fichiers

- Script : `tools/blender/model_groomer_kit.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_groomer_kit.py -- . [--no-render]`
- Source : `assets/blender/groomer_kit/groomer_kit.blend`
- Export : `assets/models/groomer_kit/track_cleats.fbx` (34 Ko) → `MET_GroomerKit_TrackCleats`
- Export : `assets/models/groomer_kit/tiller_fast.fbx` (44 Ko) → `MET_GroomerKit_TillerFast`
- Export : `assets/models/groomer_kit/v8_exhaust.fbx` (38 Ko) → `MET_GroomerKit_V8Exhaust`
- Export : `assets/models/groomer_kit/blade_wide.fbx` (50 Ko) → `MET_GroomerKit_BladeWide`
- Export : `assets/models/groomer_kit/tiller_wings.fbx` (65 Ko) → `MET_GroomerKit_TillerWings`
- Export : `assets/models/groomer_kit/finisher_wide.fbx` (62 Ko) → `MET_GroomerKit_FinisherWide`
- Export : `assets/models/groomer_kit/cab_heated.fbx` (53 Ko) → `MET_GroomerKit_CabHeated`
- Export : `assets/models/groomer_kit/cab_panorama.fbx` (32 Ko) → `MET_GroomerKit_CabPanorama`
- Export : `assets/models/groomer_kit/tracks_w16.fbx` (20 Ko) → `MET_GroomerKit_Tracks_W16`
- Export : `assets/models/groomer_kit/tracks_w19.fbx` (20 Ko) → `MET_GroomerKit_Tracks_W19`
- Export : `assets/models/groomer_kit/tracks_w22.fbx` (20 Ko) → `MET_GroomerKit_Tracks_W22`
- Export : `assets/models/groomer_kit/tracks_w25.fbx` (20 Ko) → `MET_GroomerKit_Tracks_W25`
- Image de contrôle : `assets/models/groomer_kit/groomer_kit_sheet.png`
- Finition Studio : `tools/blender/finish_groomer_kit_studio.luau` (généré, non exécuté)

## `MET_GroomerKit_TrackCleats`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **622** (budget 1500) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **13,60 × 3,47 × 25,54 studs** (3,81 × 0,97 × 7,15 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_GroomerKit_TrackCleats_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_GroomerKit_TrackCleats_Steel` | 614 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Crampons d'acier posés sur les 39 crampons de chaque chenille (mêmes positions que le modèle de base, un peu plus larges et plus hauts : ils les recouvrent ; boîtes sans face intérieure, posées sur la bande). Les crampons du brin inférieur sont coupés au sol (z = 0) comme ceux de la dameuse.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_GroomerKit_TillerFast`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **524** (budget 1500) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **13,60 × 5,87 × 31,83 studs** (3,81 × 1,64 × 8,91 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_GroomerKit_TillerFast_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_GroomerKit_TillerFast_Iron` | 48 | Metal | #2A2D33 | — |
| `MET_GroomerKit_TillerFast_Rubber` | 40 | Rubber | #1C1C1E | — |
| `MET_GroomerKit_TillerFast_Spray_Snow` | 160 | Snow | #F4F7FB | — |
| `MET_GroomerKit_TillerFast_Steel` | 268 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Fraise haute vitesse : 4 couronnes de dents d'acier plus longues entre les 5 de la dameuse, moteur hydraulique sur le carter et ses 2 flexibles.
- Gerbe de neige : groupe `Spray` (8 mottes, **caché par défaut**) ; le code le montre pendant le damage. Mieux : des ParticleEmitter du code sur les repères `Spray_1` à `Spray_3` (regard vers l'arrière et le haut) ; le groupe `Spray` sert alors de repli pour la qualité basse.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Spray_1` | (-3,57 ; 1,96 ; 12,48) | LookVector (0 ; 1 ; 1) |
| `Spray_2` | (0,00 ; 1,96 ; 12,48) | LookVector (0 ; 1 ; 1) |
| `Spray_3` | (3,57 ; 1,96 ; 12,48) | LookVector (0 ; 1 ; 1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_GroomerKit_V8Exhaust`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **476** (budget 1500) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **13,60 × 10,60 × 25,54 studs** (3,81 × 2,97 × 7,15 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_GroomerKit_V8Exhaust_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_GroomerKit_V8Exhaust_Chrome` | 156 | Metal | #D5D9DE | — |
| `MET_GroomerKit_V8Exhaust_Iron` | 240 | Metal | #2A2D33 | — |
| `MET_GroomerKit_V8Exhaust_Steel` | 72 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Double échappement chromé (une pile de chaque côté du compartiment moteur) : la pile gauche **gaine** l'échappement de la dameuse, la droite est nouvelle ; pare-chaleur d'acier, colliers, clapet de pluie, attache sur la paroi de cabine.
- Fumée (PIS-07, « dameuse chauffée ») : repères `Smoke_1` (gauche, au-dessus de l'échappement d'origine) et `Smoke_2` ; sans cette pièce, la fumée PIS-07 garde la position de `Smoke_1` (sortie du tuyau d'origine, 7 cm plus bas).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (-2,50 ; 10,46 ; -2,09) | LookVector (0 ; 1 ; 0) |
| `Smoke_2` | (2,50 ; 10,46 ; -2,09) | LookVector (0 ; 1 ; 0) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_GroomerKit_BladeWide`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **664** (budget 1500) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **16,17 × 4,61 × 26,91 studs** (4,53 × 1,29 × 7,53 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_GroomerKit_BladeWide_Accent` | 432 | Metal | #3A3E44 | — |
| `MET_GroomerKit_BladeWide_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_GroomerKit_BladeWide_Rams_Iron` | 100 | Metal | #2A2D33 | — |
| `MET_GroomerKit_BladeWide_Rams_Steel` | 100 | Metal | #8E959C | — |
| `MET_GroomerKit_BladeWide_Steel` | 24 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Rallonges de lame boulonnées au bout des ailes (+0.36 m de chaque côté, même angle de 28°) : lame de 4.48 m = 16.0 studs (base 13.4). Moule et rambarde en `_Accent` : **recolorés avec la lame** (emplacement 3) si la pièce est rangée dans le Model de la dameuse.
- Groupe `Rams` (vérins de la « lame 12 voies », palier L4) : visible par défaut ; le code le cache aux paliers L1 à L3.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_GroomerKit_TillerWings`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **872** (budget 1500) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **22,00 × 3,09 × 25,54 studs** (6,16 × 0,87 × 7,15 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_GroomerKit_TillerWings_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_GroomerKit_TillerWings_WingL_Iron` | 160 | Metal | #2A2D33 | — |
| `MET_GroomerKit_TillerWings_WingL_Primary` | 136 | SmoothPlastic | #C8282E | — |
| `MET_GroomerKit_TillerWings_WingL_Rubber` | 56 | Rubber | #1C1C1E | — |
| `MET_GroomerKit_TillerWings_WingL_Steel` | 80 | Metal | #8E959C | — |
| `MET_GroomerKit_TillerWings_WingR_Iron` | 160 | Metal | #2A2D33 | — |
| `MET_GroomerKit_TillerWings_WingR_Primary` | 136 | SmoothPlastic | #C8282E | — |
| `MET_GroomerKit_TillerWings_WingR_Rubber` | 56 | Rubber | #1C1C1E | — |
| `MET_GroomerKit_TillerWings_WingR_Steel` | 80 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Ailes de fraise (carter rouge `_Primary` recoloré avec la carrosserie, tambour, couronne de dents, peigne, charnière, vérin de repli) : **modélisées dépliées** ; fraise de 6.16 m = 22.0 studs (base 11.4).
- Repliées (garage, palier L2) : tourner chaque pièce du groupe `WingL` de −90° et du groupe `WingR` de +90° autour de l'axe Z du repère `Hinge_L` / `Hinge_R` (formule dans la section « Pose sur la dameuse ») ; largeur repliée ≈ 16.7 studs, l'aile monte à ≈ 7.9 studs.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Hinge_L` | (-5,71 ; 2,64 ; 10,52) | LookVector (0 ; 0 ; -1) |
| `Hinge_R` | (5,71 ; 2,64 ; 10,52) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `FoldDegrees` = 90.

## `MET_GroomerKit_FinisherWide`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **656** (budget 1500) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **21,86 × 2,28 × 26,72 studs** (6,12 × 0,64 × 7,48 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_GroomerKit_FinisherWide_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_GroomerKit_FinisherWide_CombC_Iron` | 44 | Metal | #2A2D33 | — |
| `MET_GroomerKit_FinisherWide_CombC_Rubber` | 120 | Rubber | #1C1C1E | — |
| `MET_GroomerKit_FinisherWide_CombC_Steel` | 80 | Metal | #8E959C | — |
| `MET_GroomerKit_FinisherWide_CombWingL_Iron` | 44 | Metal | #2A2D33 | — |
| `MET_GroomerKit_FinisherWide_CombWingL_Rubber` | 56 | Rubber | #1C1C1E | — |
| `MET_GroomerKit_FinisherWide_CombWingR_Iron` | 44 | Metal | #2A2D33 | — |
| `MET_GroomerKit_FinisherWide_CombWingR_Rubber` | 56 | Rubber | #1C1C1E | — |
| `MET_GroomerKit_FinisherWide_RollerC_Iron` | 68 | Metal | #2A2D33 | — |
| `MET_GroomerKit_FinisherWide_RollerWingL_Iron` | 68 | Metal | #2A2D33 | — |
| `MET_GroomerKit_FinisherWide_RollerWingR_Iron` | 68 | Metal | #2A2D33 | — |

Pièces nommées pour le code :
- Peigne de finition large (palier L3) posé 4 cm derrière le peigne de la dameuse : partie centrale `CombC` (couvre le peigne d'origine) et parties latérales `CombWingL` / `CombWingR` qui suivent les ailes de fraise (même charnière `Hinge_L` / `Hinge_R`) ; ressorts d'acier vers le carter.
- Rouleau finisseur (palier L4) : `RollerC`, `RollerWingL`, `RollerWingR` ; visible par défaut, le code cache les groupes `Roller*` au palier L3. Le rouleau dépasse l'arrière de la dameuse de 0.77 m (garage : il reste ≈ -2.03 stud jusqu'au mur).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Hinge_L` | (-5,71 ; 2,64 ; 10,52) | LookVector (0 ; 0 ; -1) |
| `Hinge_R` | (5,71 ; 2,64 ; 10,52) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `FoldDegrees` = 90.

## `MET_GroomerKit_CabHeated`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **412** (budget 1500) |
| MeshParts | 10 |
| Size dans Studio (X × Y × Z) | **13,60 × 13,78 × 25,54 studs** (3,81 × 3,86 × 7,15 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_GroomerKit_CabHeated_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_GroomerKit_CabHeated_Defrost_Brass` | 96 | Metal | #B08D57 | — |
| `MET_GroomerKit_CabHeated_Fog_Fog` | 72 | SmoothPlastic | #E8EEF3 | — |
| `MET_GroomerKit_CabHeated_Iron` | 44 | Metal | #2A2D33 | — |
| `MET_GroomerKit_CabHeated_Light` | 48 | Neon | #FFB65C | — |
| `MET_GroomerKit_CabHeated_Radio_Iron` | 28 | Metal | #2A2D33 | — |
| `MET_GroomerKit_CabHeated_Radio_Light` | 12 | Neon | #FFB65C | — |
| `MET_GroomerKit_CabHeated_Radio_Rubber` | 44 | Rubber | #1C1C1E | — |
| `MET_GroomerKit_CabHeated_Radio_Steel` | 48 | Metal | #8E959C | — |
| `MET_GroomerKit_CabHeated_Voyant_Light` | 12 | Neon | #FFB65C | — |

Pièces nommées pour le code :
- Poste de radio au plafond (écran ambré `_Light`, 2 boutons) et antenne fouet sur le toit (arrière droit) : groupe `Radio`.
- Voyant de chauffage sur le pupitre : groupe `Voyant` (`_Light`, Neon ambre) ; aérotherme à grille lumineuse contre la paroi arrière.
- Vitres chauffantes : filaments de cuivre (`_Brass`) sur la vitre arrière, groupe `Defrost`.
- Buée : groupe `Fog` (6 voiles à l'intérieur des vitres, transparence 0,55), **caché par défaut** ; à la montée en cabine le code le montre puis l'efface en 3 à 5 s (« buée puis vitres claires », §2.4).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Radio` | (0,00 ; 9,64 ; -7,20) | LookVector (0 ; 0 ; 1) |
| `Voyant` | (1,43 ; 5,86 ; -8,02) | — |
| `Antenna` | (2,68 ; 13,79 ; -2,70) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_GroomerKit_CabPanorama`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **208** (budget 1500) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **13,60 × 11,25 × 25,54 studs** (3,81 × 3,15 × 7,15 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_GroomerKit_CabPanorama_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_GroomerKit_CabPanorama_GlassDark` | 12 | Glass | #2B3A4F | — |
| `MET_GroomerKit_CabPanorama_Iron` | 60 | Metal | #2A2D33 | — |
| `MET_GroomerKit_CabPanorama_Leds_Iron` | 92 | Metal | #2A2D33 | — |
| `MET_GroomerKit_CabPanorama_Leds_LedWhite` | 36 | Neon | #EEF4FF | — |

Pièces nommées pour le code :
- Toit vitré (vitrage fumé `_GlassDark` dans un cadre de fer à 3 montants) posé sur le toit rouge, entre les 2 gyrophares de la dameuse et devant la place réservée au gyrophare PIS-03.
- Barre de LED blanches (`_LedWhite`, Neon) au-dessus des phares de travail, 2 feux de travail arrière : groupe `Leds`. Aucune lumière dans le modèle (décision QA M2) : SpotLight éventuelle du client sur `LedBar` / `RearLeds`.
- C'est le **palier visuel** de la dameuse (§2.4).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `LedBar` | (0,00 ; 11,11 ; -8,95) | LookVector (0 ; 0 ; -1) |
| `RearLeds` | (0,00 ; 10,21 ; -2,66) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_GroomerKit_Tracks_W16`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **74** (budget 300) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **15,95 × 0,23 × 16,00 studs** (4,47 × 0,06 × 4,48 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_GroomerKit_Tracks_W16_Groom` | 12 | Snow | #F4F7FB | SurfaceAppearance `groom_tracks` (2,24 m) |
| `MET_GroomerKit_Tracks_W16_SnowShade` | 62 | Snow | #C9D6EA | — |

Pièces nommées pour le code :
- Bande damée de 16 studs de large (stries 14.9 + 2 bourrelets de neige) sur 16 studs de long, à poser bout à bout derrière la dameuse ; 2 images de stries exactement sur la longueur (raccord invisible). Collision : aucune (effet au sol).
- Palier → bande : L1 16, L2 19, L3 22, L4 25 studs (§2.2). Sur la pente, le code aligne la bande sur la normale du relief.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_GroomerKit_Tracks_W19`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **74** (budget 300) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **18,95 × 0,23 × 16,00 studs** (5,31 × 0,06 × 4,48 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_GroomerKit_Tracks_W19_Groom` | 12 | Snow | #F4F7FB | SurfaceAppearance `groom_tracks` (2,24 m) |
| `MET_GroomerKit_Tracks_W19_SnowShade` | 62 | Snow | #C9D6EA | — |

Pièces nommées pour le code :
- Bande damée de 19 studs de large (stries 17.9 + 2 bourrelets de neige) sur 16 studs de long, à poser bout à bout derrière la dameuse ; 2 images de stries exactement sur la longueur (raccord invisible). Collision : aucune (effet au sol).
- Palier → bande : L1 16, L2 19, L3 22, L4 25 studs (§2.2). Sur la pente, le code aligne la bande sur la normale du relief.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_GroomerKit_Tracks_W22`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **74** (budget 300) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **21,95 × 0,23 × 16,00 studs** (6,15 × 0,06 × 4,48 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_GroomerKit_Tracks_W22_Groom` | 12 | Snow | #F4F7FB | SurfaceAppearance `groom_tracks` (2,24 m) |
| `MET_GroomerKit_Tracks_W22_SnowShade` | 62 | Snow | #C9D6EA | — |

Pièces nommées pour le code :
- Bande damée de 22 studs de large (stries 20.9 + 2 bourrelets de neige) sur 16 studs de long, à poser bout à bout derrière la dameuse ; 2 images de stries exactement sur la longueur (raccord invisible). Collision : aucune (effet au sol).
- Palier → bande : L1 16, L2 19, L3 22, L4 25 studs (§2.2). Sur la pente, le code aligne la bande sur la normale du relief.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_GroomerKit_Tracks_W25`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **74** (budget 300) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **24,95 × 0,23 × 16,00 studs** (6,99 × 0,06 × 4,48 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_GroomerKit_Tracks_W25_Groom` | 12 | Snow | #F4F7FB | SurfaceAppearance `groom_tracks` (2,24 m) |
| `MET_GroomerKit_Tracks_W25_SnowShade` | 62 | Snow | #C9D6EA | — |

Pièces nommées pour le code :
- Bande damée de 25 studs de large (stries 23.9 + 2 bourrelets de neige) sur 16 studs de long, à poser bout à bout derrière la dameuse ; 2 images de stries exactement sur la longueur (raccord invisible). Collision : aucune (effet au sol).
- Palier → bande : L1 16, L2 19, L3 22, L4 25 studs (§2.2). Sur la pente, le code aligne la bande sur la normale du relief.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## Pose sur la dameuse (contrat pour le Lead)

Chaque pièce est un Model séparé **dans le repère de la dameuse** : son pivot (centre de la boîte, au sol, forcé par les 2 tétraèdres `_Anchor`) coïncide avec celui de `MET_Vehicle_Groomer_A`.

```lua
local piece = MET_Assets.Vehicles.MET_GroomerKit_BladeWide:Clone()
piece:PivotTo(groomer:GetPivot())     -- aucune autre valeur à régler
piece.Parent = groomer                  -- recoloration : ApplyColors trouve _Primary / _Accent dans les descendants
-- souder (WeldConstraint vers la racine de la dameuse) si la dameuse roule avec des pièces non ancrées
```

- Pièces : aucune collision (MeshParts `CanCollide = false`, aucune Part dans `Colliders`). La dameuse garée garde ses propres collisions.
- **Ailes repliables** (`TillerWings`, et les groupes `CombWing*` / `RollerWing*` de `FinisherWide`) : modélisées dépliées. Pour les replier, chaque MeshPart dont le nom contient `WingL` tourne de −90° (`WingR` : +90°) autour de l'axe Z du repère `Hinge_L` (`Hinge_R`), orienté comme le pivot :

```lua
local h = markers.Hinge_R.WorldCFrame          -- Hinge_L pour WingL, avec math.rad(-90)
part.CFrame = h * CFrame.Angles(0, 0, math.rad(90)) * h:Inverse() * part.CFrame
```

- Repères des charnières (repère du pivot, studs) : `Hinge_L` (-5,71 ; 2,64 ; 10,52), `Hinge_R` (5,71 ; 2,64 ; 10,52).
- Groupes cachés par défaut par la finition : `Spray` (gerbe), `Fog` (buée). Groupes visibles par défaut que le code cache selon le palier : `Rams` (lame 12 voies, L4), `RollerC` / `RollerWing*` (rouleau, L4).
- Recentrage de la dameuse mesuré sur son FBX : décalage Y = 0.305 m (contrôle : boîte de la dameuse centrée à 0.0000 m).

## Paliers → pièces (DAMEUSE_AMELIORABLE §2)

| Axe | Palier | Pièce(s) visibles | Groupes à cacher |
|---|---|---|---|
| Vitesse | V1 | `TrackCleats` | — |
| Vitesse | V2 | + `TillerFast` | `Spray` hors damage |
| Vitesse | V3 | + `V8Exhaust` | — |
| Largeur | L1 (16 studs) | `BladeWide` | `Rams` |
| Largeur | L2 (19) | + `TillerWings` **repliées** | `Rams` |
| Largeur | L3 (22) | + ailes dépliées en damage, `FinisherWide` | `Rams`, `RollerC`, `RollerWing*` |
| Largeur | L4 (25) | tout | — |
| Confort | C3 | `CabHeated` | `Fog` (montré puis effacé à la montée en cabine) |
| Confort | C4 | + `CabPanorama` | — |

Bandes de stries derrière la dameuse : L0 garde l'effet actuel ; `Tracks_W16` (L1), `W19` (L2), `W22` (L3), `W25` (L4). Largeur hors tout de la machine : lame 16,0 studs, fraise dépliée 22.0, repliée ≈ 16.7 studs : la bande de L4 (25) est plus large que la machine (choix de la spec, à signaler).

## Compatibilité avec l'arbre (PIS-03, PIS-07, PIS-11)

Zones réservées aux objets déjà livrés (repère du pivot de la dameuse, Roblox, studs) ; intersection des boîtes contrôlée par le script (sortie `COMPAT`) :

| Objet de l'arbre | Pivot à poser (x ; y ; z) | Orientation | Intersections avec le kit |
|---|---|---|---|
| `MET_Tree_GroomerWinch` (PIS-11 : treuil soudé sur le plateau arrière, potence vers l'avant (au-dessus du moteur)) | (0,00 ; 4,82 ; 4,98) | identité (avant −Z) | aucune |
| `MET_Tree_Beacon` (PIS-03 : gyrophare au milieu de l'arrière du toit (entre l'antenne et le toit vitré)) | (0,00 ; 10,43 ; -3,77) | identité (avant −Z) | aucune |
| fumée PIS-07 (`MET_Tree_EngineHeater` reste au garage) | repères `Smoke_1` / `Smoke_2` de `V8Exhaust` | regard vers le haut | — |

Le treuil occupe le plateau arrière (aucune pièce du kit n'y va) ; le gyrophare PIS-03 se pose au milieu de l'arrière du toit, entre l'antenne de `CabHeated` (arrière droit) et le toit vitré de `CabPanorama` (qui commence 0,08 m devant).

## Texture `groom_tracks`

Texture procédurale créée par le script (aucune image externe, aucune IA) : `assets/textures/met/groom_tracks/groom_tracks_diff_1k_met.png`, `assets/textures/met/groom_tracks/groom_tracks_nor_gl_1k_met.png`, `assets/textures/met/groom_tracks/groom_tracks_rough_1k_met.png` (1024 px, RVB 8 bits, normale OpenGL, raccordable dans les 2 sens). 1 image = 2.24 m = 8 studs, 32 stries par image (une tous les 7 cm).
SurfaceAppearance sur les pièces `_Groom` des 4 bandes : **3 envois d'images** puis coller les IDs dans `MAPS.Groom` du script de finition (laissé vide : la finition avertit au lieu de poser une image absente).
Si le code préfère une `Texture` sur une Part (sans normale) : `ColorMap` seule, `StudsPerTileU = StudsPerTileV = 8`.

## Budget

| Pièce | Triangles (FBX relu, ancres comprises) | Budget |
|---|---|---|
| `MET_GroomerKit_TrackCleats` | 622 | 1500 |
| `MET_GroomerKit_TillerFast` | 524 | 1500 |
| `MET_GroomerKit_V8Exhaust` | 476 | 1500 |
| `MET_GroomerKit_BladeWide` | 664 | 1500 |
| `MET_GroomerKit_TillerWings` | 872 | 1500 |
| `MET_GroomerKit_FinisherWide` | 656 | 1500 |
| `MET_GroomerKit_CabHeated` | 412 | 1500 |
| `MET_GroomerKit_CabPanorama` | 208 | 1500 |

Dameuse complète (base 7662 + 8 pièces, sans les ancres) : **11968 triangles** pour un plafond de 12 000 (OK). Bandes damées : 74, 74, 74, 74 triangles.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Vehicles`) :
   - `FinishImport { name = "MET_GroomerKit_TrackCleats", folder = "Vehicles", x = 13.6, y = 3.47, z = 25.54, parts = 2 }`
   - `FinishImport { name = "MET_GroomerKit_TillerFast", folder = "Vehicles", x = 13.6, y = 5.87, z = 31.83, parts = 5 }`
   - `FinishImport { name = "MET_GroomerKit_V8Exhaust", folder = "Vehicles", x = 13.6, y = 10.6, z = 25.54, parts = 4 }`
   - `FinishImport { name = "MET_GroomerKit_BladeWide", folder = "Vehicles", x = 16.17, y = 4.61, z = 26.91, parts = 5 }`
   - `FinishImport { name = "MET_GroomerKit_TillerWings", folder = "Vehicles", x = 22, y = 3.09, z = 25.54, parts = 9 }`
   - `FinishImport { name = "MET_GroomerKit_FinisherWide", folder = "Vehicles", x = 21.86, y = 2.28, z = 26.72, parts = 11 }`
   - `FinishImport { name = "MET_GroomerKit_CabHeated", folder = "Vehicles", x = 13.6, y = 13.78, z = 25.54, parts = 10 }`
   - `FinishImport { name = "MET_GroomerKit_CabPanorama", folder = "Vehicles", x = 13.6, y = 11.25, z = 25.54, parts = 5 }`
   - `FinishImport { name = "MET_GroomerKit_Tracks_W16", folder = "Vehicles", x = 15.95, y = 0.23, z = 16, parts = 2 }`
   - `FinishImport { name = "MET_GroomerKit_Tracks_W19", folder = "Vehicles", x = 18.95, y = 0.23, z = 16, parts = 2 }`
   - `FinishImport { name = "MET_GroomerKit_Tracks_W22", folder = "Vehicles", x = 21.95, y = 0.23, z = 16, parts = 2 }`
   - `FinishImport { name = "MET_GroomerKit_Tracks_W25", folder = "Vehicles", x = 24.95, y = 0.23, z = 16, parts = 2 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_groomer_kit_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Primary`, `Accent`, `Chrome`, `LedWhite`, `Fog`, `Brass`, `Groom` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Les ailes et la gerbe sont des pièces rigides : le repli est une rotation faite par le code (formule ci-dessus) ; la gerbe en maillage est un repli, des particules du code sur `Spray_*` rendront mieux.
- La bande L4 (25 studs) est plus large que la machine (22 studs ailes dépliées) : garder, ou plafonner la bande à 22 (décision game design).
- Pièces sans collision : si le créateur veut que la lame élargie bloque l'avatar au garage, ajouter une Part (le garage de 20 studs laisse 2 studs de chaque côté de la lame de 16).
- Les `_Primary` / `_Accent` du kit ne suivent la couleur choisie que s'ils sont rangés dans le Model de la dameuse (ApplyColors parcourt ses descendants : à confirmer par le Lead).

## Envoi Open Cloud (Studio Director, 2026-12-09, après accord du créateur DEC-086)
Statut : **15 envoyés, 15 approuvés par la modération** (Open Cloud `POST /assets/v1/assets`, créateur 12118595570) : 12 modèles (type Model) et 3 images (type Image). Aucun refus, aucune limite de débit. Le filtre de texte de Roblox a remplacé par des `#` le nom affiché de 10 modèles (`displayName` de l'asset seulement) ; sans conséquence : les modèles sont rangés sous leur vrai nom dans Studio.

| Modèle | Asset ID |
|---|---|
| `MET_GroomerKit_TrackCleats` | 78315334812159 |
| `MET_GroomerKit_TillerFast` | 114531307918348 |
| `MET_GroomerKit_V8Exhaust` | 86104584621512 |
| `MET_GroomerKit_BladeWide` | 82094230236830 |
| `MET_GroomerKit_TillerWings` | 77695510146900 |
| `MET_GroomerKit_FinisherWide` | 106678322324598 |
| `MET_GroomerKit_CabHeated` | 70564014757129 |
| `MET_GroomerKit_CabPanorama` | 112097247019634 |
| `MET_GroomerKit_Tracks_W16` | 75359958101388 |
| `MET_GroomerKit_Tracks_W19` | 125676463674600 |
| `MET_GroomerKit_Tracks_W22` | 128383031055914 |
| `MET_GroomerKit_Tracks_W25` | 76150984155690 |

| Image `groom_tracks` | Asset ID |
|---|---|
| `groom_tracks_diff_1k_met.png` (ColorMap) | 89733793488346 |
| `groom_tracks_nor_gl_1k_met.png` (NormalMap) | 116960762862147 |
| `groom_tracks_rough_1k_met.png` (RoughnessMap) | 105378263032606 |

IDs collés dans `MAPS.Groom` de `tools/blender/finish_groomer_kit_studio.luau` (seule modification du fichier).

## Dans Studio (Studio Director, 2026-12-09)
Statut : **importé dans Studio** (MET_Sandbox, place sauvegardé en version 334). **Pas vérifié en jeu** : aucun code ne pose encore ces pièces sur la dameuse (le Lead doit les brancher selon « Pose sur la dameuse » et les paliers).
- `insert_asset` des 12 modèles dans `MET_ImportStaging`, puis `FinishImport` vers `ReplicatedStorage.MET_Assets.Vehicles` (dossier existant, à côté de `MET_Vehicle_Groomer_A`) : **12 tailles dans ± 2 %**, **nombre de MeshParts conforme pour les 12**, aucun quart de tour, lien de package coupé, aucune clé de palette inconnue. Plus grands écarts : les 4 bandes `Tracks_W*` sont 0,4 à 0,6 % trop petites en X et Z (ex. `W25` 24,84 x 0,23 x 15,93 au lieu de 24,95 x 0,23 x 16,00 ; facteur 3,556 au lieu de 3,571, dû à la mise à l'échelle sur une hauteur de 0,23 stud arrondie) ; `FinisherWide` 21,82 x 2,28 x 26,67 au lieu de 21,86 x 2,28 x 26,72 (0,2 %). Les autres au centième près. Non corrigé (dans la tolérance) ; le Lead peut poser les bandes bout à bout tous les 15,93 studs ou les étirer de 0,45 %.
- Finition (contenu de `tools/blender/finish_groomer_kit_studio.luau`, collé avec la sélection posée sur les 12 modèles) : sortie `[MET] kit de la dameuse : 12 modèle(s) finis`, une ligne `[MET] <nom>` par modèle ; total **4 SurfaceAppearance** (une `_Groom` par bande), **0 Part de collision** (prévu : pièces sans collision), **14 repères** (`Spray_1..3`, `Smoke_1..2`, `Hinge_L/R` x 2, `Radio`, `Voyant`, `Antenna`, `LedBar`, `RearLeds`), 2 groupes cachés (`Spray` de `TillerFast`, `Fog` de `CabHeated`), attribut `FoldDegrees` = 90 sur `TillerWings` et `FinisherWide`. Aucune SurfaceAppearance refusée, aucun avertissement d'IDs vides.
- Contrôle visuel : `docs/reports/import-groomer-kit-studio-2026-12-09.jpg` (copie temporaire sur un plateau de neige provisoire, supprimée après) : deux `MET_Vehicle_Groomer_A` équipées au même pivot, l'une en « vitesse + confort » (`TrackCleats`, `TillerFast`, `V8Exhaust`, `CabHeated`), l'autre en « largeur » (`TrackCleats`, `BladeWide`, `TillerWings`, `FinisherWide`, `CabPanorama`), et les 4 bandes derrière. Pièces bien placées sur la machine, avant vers −Z, rien à l'envers. Stries des bandes peu lisibles à cette distance. Une seule capture (qualité d'édition par défaut), pas de paire haute/basse qualité.
- `MET_ImportStaging` vidé, aucun autre objet du place modifié, pas de Play, pas de publication.
