# Import — Héritage de Steve (calendrier v3, DEC-147) — 2026-12-11

Statut : **généré, exporté, FBX relus dans Blender** (exécuté localement). **Rien n'est envoyé ni importé dans Studio**, rien n'est vérifié en jeu. Le « oui » du créateur est obligatoire **avant chaque lot** (DEC-025).

Commande : Studio Director, DEC-147 (`docs/design/CALENDRIER_SEMAINES.md` v3.0) : skis de Steve en 5 skins (J4 Rare → J5 Épique → J6 Légendaire → J7 Mythique → J14 Divin), cabine-œuf (J8), traînée de poudreuse (J9 Épique → J11 Légendaire → J13 Mythique → J14 Divin), chien de Steve **Mythique** (J14). Famille « Héritage de Steve » : calendrier seulement.

Couleurs de rareté : `src/shared/Config/Rarities.luau` (Rare #4682DC, Épique #9650C8, Légendaire #E2B03C, Mythique #DC323C, proposé #E8343F par l'Art Bible §47.2, Divin = arc-en-ciel doré à 7 clés) ; signatures dans le monde : Art Bible §47.3 et §55 (budget PS5 §55.3). Aucun vêtement (DEC-100), aucun nom, aucun logo, aucun texte modélisé (DEC-050) ; tout est modélisé ou dessiné par le script, rien n'est copié ni téléchargé.

## Résumé par lot

| Lot | Contenu | Envois Open Cloud | Triangles | MeshParts |
|---|---|---|---|---|
| HS-1 Skis de Steve | 5 skins (images) + `MET_Skis_Steve_Aurora` (carres Divines) | 1 Model + 11 Images | 232 (en plus des 940 des skis) | 2 |
| HS-2 Traînée de poudreuse | 4 skins = réglages de particules (code) | 2 Images (`PowderTrail`, `CrystalShard`) + `FrostSparkle` et `FireworkSpark` s'ils ne sont pas encore envoyés | 0 | 0 |
| HS-3 Cabine-œuf | `MET_Heritage_EggCabin` (monument) | 1 Model | 1988 | 14 |
| HS-4 Chien de Steve | `MET_Companion_SteveDog` + 2 animations neuves (3 réutilisées) | 1 Model + 2 Animations | 942 | 6 |

## Fichiers

- Script : `tools/blender/model_heritage_steve.py` (+ `heritage_steve_tex.py` images, `heritage_steve_docs.py` fiche et finition), régénérable : `blender --background --factory-startup --python tools/blender/model_heritage_steve.py -- . [--no-render]`
- Source : `assets/blender/heritage_steve/heritage_steve.blend`
- Export : `assets/models/heritage_steve/skis_steve_aurora.fbx` (25 Ko), `assets/models/heritage_steve/egg_cabin.fbx` (120 Ko), `assets/models/heritage_steve/steve_dog.fbx` (180 Ko)
- Animation : `assets/models/heritage_steve/anim_steve_dog_sit.fbx`
- Animation : `assets/models/heritage_steve/anim_steve_dog_joy.fbx`
- Images : `assets/textures/skis/MET_SkiTop_SteveRare.png`, `assets/textures/skis/MET_SkiTop_SteveEpic.png`, `assets/textures/skis/MET_SkiTop_SteveLegendary.png`, `assets/textures/skis/MET_SkiTop_SteveLegendary_Metal.png`, `assets/textures/skis/MET_SkiTop_SteveLegendary_Rough.png`, `assets/textures/skis/MET_SkiTop_SteveMythic.png`, `assets/textures/skis/MET_SkiTop_SteveMythic_Metal.png`, `assets/textures/skis/MET_SkiTop_SteveMythic_Rough.png`, `assets/textures/skis/MET_SkiTop_SteveDivine.png`, `assets/textures/skis/MET_SkiTop_SteveDivine_Metal.png`, `assets/textures/skis/MET_SkiTop_SteveDivine_Rough.png`
- Images de particules : `assets/textures/fx/MET_FX_PowderTrail.png` (256 × 64), `assets/textures/fx/MET_FX_CrystalShard.png` (128 × 128)
- Données pour le code : `assets/models/heritage_steve/ski_skins.json`, `trail_skins.json`, `*_parts.json`
- Finition Studio : `tools/blender/finish_heritage_steve_studio.luau` (généré, **non exécuté**)
- Planche (avatar de 5 studs) : `docs/reports/heritage-steve-planche-2026-12-11.jpg`

## Lot HS-1 — Skis en bois de Steve, 5 skins de rareté

Base : `MET_Skis_Emile` (déjà livré, 940 triangles, 10 MeshParts, 1,30 × 0,64 × 5,22 studs) : **aucun nouveau modèle de skis**. Un skin = une image du dessus (512 × 128, UV dédiées de `MET_Skis_Emile_SkiTop`) + la couleur et la matière de la bande `Stripe`. Plus la rareté monte, plus il y a de détails et de matières (§47.3) ; le mouvement commence à Légendaire.

| Skin (jour) | Dessus | Bande `Stripe` | Pose de l'image | Effet porté |
|---|---|---|---|---|
| **Rare** (J4) | laque bleue, double filet crème, flocons ; `MET_SkiTop_SteveRare.png` | #E6DCC3 SmoothPlastic | `MeshPart.TextureID` (couleur blanche) | aucun (Commun à Épique : aucune particule, Art Bible §47.3) |
| **Épique** (J5) | laque violette, filets de laiton, volutes de fer forgé ; `MET_SkiTop_SteveEpic.png` | #B08D57 Metal | `MeshPart.TextureID` (couleur blanche) | aucun |
| **Légendaire** (J6) | bois verni, feuille d'or gravée d'étoiles, soleil d'or ; scintillement Glint aux spatules ; `MET_SkiTop_SteveLegendary.png`, `MET_SkiTop_SteveLegendary_Metal.png`, `MET_SkiTop_SteveLegendary_Rough.png` | #E2B03C Metal | `SurfaceAppearance` (ColorMap + MetalnessMap + RoughnessMap) clonée | scintillement `Glint` : 1 `ParticleEmitter` par ski aux repères `Tip_L`, `Tip_R` (image `MET_FX_FrostSparkle`, teinte #FFD27A, `Rate` 1,5, durée 0,6 à 1 s), à moins de 80 studs, qualité ≥ 4 |
| **Mythique** (J7) | laque rouge, flammes d'or à cœur de braise, liseré Neon rouge ; braises aux talons ; `MET_SkiTop_SteveMythic.png`, `MET_SkiTop_SteveMythic_Metal.png`, `MET_SkiTop_SteveMythic_Rough.png` | #E8343F Neon | `SurfaceAppearance` (ColorMap + MetalnessMap + RoughnessMap) clonée | braises : 1 émetteur par ski, Attachment créé par le code à `Boot_L` / `Boot_R` + (0 ; 0,15 ; +2,30) (talon), `MET_FX_FireworkSpark` teinte #E8343F → #FF7A5C, `Rate` 3, 10 vivantes au plus par ski (20 par objet, §55.3) |
| **Divin** (J14) | nacre, dégradé de l'aurore, rayons d'or, soleil de cristal ; carres d'aurore animées et poussière de cristal ; `MET_SkiTop_SteveDivine.png`, `MET_SkiTop_SteveDivine_Metal.png`, `MET_SkiTop_SteveDivine_Rough.png` | #E9BF52 Metal | `SurfaceAppearance` (ColorMap + MetalnessMap + RoughnessMap) clonée | carres d'aurore (`MET_Skis_Steve_Aurora`, pièce `_Aurora` animée) + poussière de cristal aux repères `Dust_L`, `Dust_R` (talons) et éclats aux repères `Glint_L`, `Glint_R` (spatules), image `MET_FX_CrystalShard`, 7 couleurs, `Rate` 2 par repère, 16 vivantes au plus par objet |

- Rare et Épique : laque mate-satinée, aucune particule. Légendaire, Mythique, Divin : **brillance réelle** (cartes de métal et de rugosité : or métallique, laque très brillante), ce qui est le « brillant » demandé.
- Bande Mythique en **Neon rouge** #E8343F : c'est le liseré de braise de la signature Mythique (§55.2), sans animation. Divin : bande d'or pâle ; **la** pièce animée est `_Aurora` (une seule par objet, §47.3).
- Le code (Lead) : `MET_Assets.Skis.MET_SkiSkins_Steve.<id>` (créé par la finition) donne `TextureID` ou la `SurfaceAppearance` « SkiTop » à cloner sur `MET_Skis_Emile_SkiTop`, puis `StripeColor`, `StripeMaterial`, `Fx`, `Overlay`. Sans image envoyée, la pièce garde le miel #D29A55 : la paire reste juste.
- 5 identifiants de skin à sauvegarder hors de l'ordre des coffres (CALENDRIER_SEMAINES « Sauvegarde » : environ 11 identifiants ; budget DEC-065 à vérifier par le Lead).

### `MET_Skis_Steve_Aurora`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **232** (budget 400) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **1,30 × 0,64 × 5,22 studs** (0,36 × 0,18 × 1,46 m) |
| Sous le sol | non |
| Fichier | `assets/models/heritage_steve/skis_steve_aurora.fbx` (25 Ko) |

| MeshPart | Triangles | Matière Roblox | Couleur |
|---|---|---|---|
| `MET_Skis_Steve_Aurora_Anchor` | 8 | SmoothPlastic | #F4F7FB |
| `MET_Skis_Steve_Aurora_Aurora` | 224 | Neon | #F0C85A |

- `MET_Skis_Steve_Aurora_Aurora` : **la** pièce animée Divine (Art Bible §47.3) : carres lumineuses sur les deux chants de chaque ski (du talon à la pointe) et un cristal à facettes au bout de chaque spatule. Neon ; couleur qui parcourt les 7 clés de l'aurore (script client commun aux objets Divins, 10 mises à jour/s au plus, figé au-delà de 120 studs et si « réduire les mouvements »).
- Se pose **sur** `MET_Skis_Emile` : même boîte `_Anchor` (1,30 × 0,64 × 5,22 studs), même `groundOffset` (−0,05) donc **même pivot** : `aurora:PivotTo(skis:GetPivot())` puis soudure (`WeldConstraint`) à la pièce racine des skis. Les deux pièces sont silencieuses.
- Repères `Glint_L`, `Glint_R` (au-dessus des cristaux) et `Dust_L`, `Dust_R` (talons) sous une Part **séparée** `Glint` (coupée en qualité basse, §55.3).

Repères (Attachments, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Regard |
|---|---|---|
| `Glint_L` | (-0,45 ; 0,53 ; -2,44) | LookVector (0 ; 0 ; -1) |
| `Dust_L` | (-0,45 ; 0,13 ; 2,35) | LookVector (0 ; 0 ; 1) |
| `Glint_R` | (0,45 ; 0,53 ; -2,44) | LookVector (0 ; 0 ; -1) |
| `Dust_R` | (0,45 ; 0,13 ; 2,35) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, **0 Parts invisibles** (aucune) ; aucune MeshPart ne collisionne.
Attributs posés par la finition : `Rarity` = "Divine", `OverlayOf` = "MET_Skis_Emile".

Ligne d'import : `FinishImport { name = "MET_Skis_Steve_Aurora", folder = "Skis", x = 1.3, y = 0.64, z = 5.22, parts = 2, groundOffset = -0.05 }`

Pose : `aurora:PivotTo(skis:GetPivot())` (même boîte `_Anchor`, même `groundOffset`), soudure à la pièce racine des skis, pièces silencieuses comme les skis (`SkiModels.Create`). Visible seulement avec le skin Divin.

## Lot HS-2 — Traînée de poudreuse de Steve, 4 skins

Aucun modèle : la traînée est faite par le code (Lead) avec le système de neige des skis déjà en place (`Config/SkiFeel` : `SprayTexture`, `SprayColor`, `TrailLifetime`, `TrailHalfWidth`, `TrailTransparency`, `FxRange` 160, `FxMaxSkiers` 8). Un skin remplace la couleur de la gerbe, ajoute un **ruban** (`Trail` entre deux Attachments par ski, image `MET_FX_PowderTrail`) et, dès Légendaire, **un** émetteur d'accent. Valeurs proposées (Art) ; la Config et le code sont au Lead. Données : `assets/models/heritage_steve/trail_skins.json`.

| Skin (jour) | Ruban `Trail.Color` | `LightEmission` | Transparence (début → fin) | `Lifetime` | Largeur (studs) | Gerbe `SprayColor` | Accent |
|---|---|---|---|---|---|---|---|
| **Épique** (J9) | `ColorSequence.new({ ColorSequenceKeypoint.new(0.000, Color3.fromHex("F4F7FB")), ColorSequenceKeypoint.new(1.000, Color3.fromHex("CDB8EE")) })` | 0,00 | 0,35 → 1,00 | 1,6 s | 0,75 | #E8DEFA | aucun |
| **Légendaire** (J11) | `ColorSequence.new({ ColorSequenceKeypoint.new(0.000, Color3.fromHex("FFF6DE")), ColorSequenceKeypoint.new(1.000, Color3.fromHex("F0C85A")) })` | 0,15 | 0,30 → 1,00 | 1,8 s | 0,80 | #FFF1CF | scintillement Glint doré (même image et teinte que §55.3) : `MET_FX_FrostSparkle.png`, teinte #FFD27A, `Rate` 6, durée 0,6 à 1,0 s, taille 0,15 à 0,35, 8 vivantes au plus, `LightEmission` 0,6 |
| **Mythique** (J13) | `ColorSequence.new({ ColorSequenceKeypoint.new(0.000, Color3.fromHex("FFE4DC")), ColorSequenceKeypoint.new(0.500, Color3.fromHex("E8343F")), ColorSequenceKeypoint.new(1.000, Color3.fromHex("FF7A5C")) })` | 0,25 | 0,30 → 1,00 | 1,8 s | 0,80 | #FFE9E3 | braises montantes (20 au plus, §55.3), accélération +2 en Y : `MET_FX_FireworkSpark.png`, teinte #FF7A5C → #E8343F, `Rate` 10, durée 0,8 à 1,3 s, taille 0,12 à 0,25, 18 vivantes au plus, `LightEmission` 0,8 |
| **Divin** (J14) | `7 clés de l’aurore (§47.2)` | 0,45 | 0,25 → 1,00 | 2,0 s | 0,85 | #FFFFFF | poussière de cristal aux 7 couleurs de l'aurore, rotation lente (RotSpeed ±40) : `MET_FX_CrystalShard.png`, teinte #F0C85A → #F6C3A0 → #EFB3C8 …, `Rate` 8, durée 0,8 à 1,4 s, taille 0,15 à 0,30, 16 vivantes au plus, `LightEmission` 0,7 |

Notes :
- Épique : poudreuse recolorée : ruban et gerbe blancs teintés de violet pâle (« effet de base recoloré », aucune particule ajoutée : le mouvement commence à Légendaire, DEC-097).
- Légendaire : ruban crème qui finit en or, scintillement doré dans la gerbe.
- Mythique : ruban qui rougit comme une braise, braises qui montent derrière le skieur.
- Divin : ruban arc-en-ciel doré (7 clés), éclats de cristal ; la couleur du ruban glisse lentement (Offset de la ColorSequence, même script que la pièce `_Aurora`).
- **Budget PS5 et mobile** : un ruban et un émetteur d'accent par ski au plus ; accents à moins de 80 studs et en qualité ≥ 4 ; au plus 8 skieurs avec effets (`FxMaxSkiers`) ; émission proportionnelle à la vitesse comme la gerbe actuelle (rien à l'arrêt). **« Réduire les mouvements »** : ruban gardé (couleur figée), accents coupés.
- Images : `MET_FX_PowderTrail.png` (256 × 64, blanc, alpha granuleux : `Trail.Texture`, `TextureMode` Stretch, `TextureLength` 4) et `MET_FX_CrystalShard.png` (128 × 128) sont neuves ; `MET_FX_FrostSparkle` et `MET_FX_FireworkSpark` (lot Commun) sont réutilisées : **aucun ID trouvé dans le dépôt**, à envoyer avec ce lot si elles ne l'ont pas été.
- La planche montre une **maquette Blender** (boules de neige et éclats) : le rendu réel sera celui des particules Roblox, à capturer dans Studio.

## Lot HS-3 — Cabine-œuf de Steve (monument)

### `MET_Heritage_EggCabin`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1988** (budget 4000 ; monument : entre accessoire (2 000) et bâtiment du village (2 500 à 5 500)) |
| MeshParts | 14 |
| Size dans Studio (X × Y × Z) | **9,26 × 14,61 × 10,80 studs** (2,59 × 4,09 × 3,02 m) |
| Sous le sol | non |
| Fichier | `assets/models/heritage_steve/egg_cabin.fbx` (120 Ko) |

| MeshPart | Triangles | Matière Roblox | Couleur |
|---|---|---|---|
| `MET_Heritage_EggCabin_Anchor` | 8 | SmoothPlastic | #F4F7FB |
| `MET_Heritage_EggCabin_Brass` | 12 | Metal | #B08D57 |
| `MET_Heritage_EggCabin_CabinRed` | 444 | SmoothPlastic | #B8262E |
| `MET_Heritage_EggCabin_Cream` | 524 | SmoothPlastic | #E6DCC3 |
| `MET_Heritage_EggCabin_Glass` | 52 | SmoothPlastic | #FFB65C |
| `MET_Heritage_EggCabin_Iron` | 432 | Metal | #2A2D33 |
| `MET_Heritage_EggCabin_Light` | 104 | Neon | #FFB65C |
| `MET_Heritage_EggCabin_PhotoPrint` | 12 | SmoothPlastic | #D9CCB0 |
| `MET_Heritage_EggCabin_Snow` | 120 | Snow | #F4F7FB |
| `MET_Heritage_EggCabin_SnowShade` | 20 | Snow | #C9D6EA |
| `MET_Heritage_EggCabin_Steel` | 108 | Metal | #8E959C |
| `MET_Heritage_EggCabin_Stone` | 56 | Cobblestone (SurfaceAppearance `rustic_stone_wall_02` déjà envoyée) | #8C8C88 |
| `MET_Heritage_EggCabin_Timber` | 72 | Wood | #4A3020 |
| `MET_Heritage_EggCabin_WoodLight` | 24 | Wood (SurfaceAppearance `rough_wood` déjà envoyée) | #8A5A34 |

- Cabine-œuf 2 places des années 1960, laque rouge `CabinRed` (#B8262E), ceinture et calotte crème `Cream`, **porte ouverte** à 100° sur la droite (on entre et on s'assoit : passage libre de 2,5 studs), coque doublée à l'intérieur (crème, épaisseur 0,14 stud), banquette de bois au fond, plancher, plafonnier, photo encadrée au-dessus du dossier, suspente (collier, tige, pince) sur un tronçon de câble tendu entre deux poteaux de fer coiffés de lanternes ; socle de pierre, marche, berceau de fer, plaque de laiton **vierge** (texte en SurfaceGui, DEC-050), neige sur le toit et aux coins du socle.
- Vitres (`_Glass`, 12 carreaux dont 2 sur la porte) : **éteintes le jour** (verre sombre, transparence 0,45 : on voit la banquette et la photo), attribut `GlowColor` #FFB65C pour la nuit (même mécanisme que les chalets). `_Light` : ampoules des 2 lanternes et plafonnier (Neon) : à allumer la nuit par le code.
- Repères : `Seat_L`, `Seat_R` (assise, regard vers la porte), `Door` (sur la marche), `Plaque` (plaque du socle, SurfaceGui), `Initials` (haut du dossier : initiales gravées, SurfaceGui de l'ui-ux), `Photo` (cadre au-dessus du dossier : image de Steve posée par le jeu, `Decal` ou SurfaceGui), `LampIn`, `Lantern_L`, `Lantern_R` (ampoules), `Grip` (pince, regard = sens du câble), `PhotoSpot` (au sol à 8 studs devant le socle : où les clients se placent pour la photo, regard vers la cabine).

Repères (Attachments, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Regard |
|---|---|---|
| `Seat_L` | (-0,80 ; 3,35 ; 1,75) | LookVector (0 ; 0 ; -1) |
| `Seat_R` | (0,80 ; 3,35 ; 1,75) | LookVector (0 ; 0 ; -1) |
| `Door` | (0,00 ; 0,60 ; -4,80) | LookVector (0 ; 0 ; 1) |
| `Plaque` | (2,55 ; 0,63 ; -4,26) | LookVector (0 ; 0 ; -1) |
| `Initials` | (0,00 ; 4,90 ; 2,36) | LookVector (0 ; 0 ; -1) |
| `Photo` | (0,00 ; 5,85 ; 2,76) | LookVector (0 ; 0 ; -1) |
| `LampIn` | (0,00 ; 8,26 ; 0,00) | LookVector (0 ; -1 ; 0) |
| `Lantern_L` | (-4,10 ; 13,73 ; 0,00) | — |
| `Lantern_R` | (4,10 ; 13,73 ; 0,00) | — |
| `Grip` | (0,00 ; 12,60 ; 0,00) | LookVector (1 ; 0 ; 0) |
| `PhotoSpot` | (0,00 ; 0,00 ; -12,20) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, **12 Parts invisibles** (`Plinth`, `Step`, `Floor`, `WallL`, `WallR`, `WallBack`, `WallFrontL`, `WallFrontR`, `Roof`, `Bench`, `PostL`, `PostR`) ; aucune MeshPart ne collisionne.
Attributs posés par la finition : `Monument` = "SteveEggCabin", `Family` = "SteveHeritage", `NightLights` = true.

Ligne d'import : `FinishImport { name = "MET_Heritage_EggCabin", folder = "Heritage", x = 9.26, y = 14.61, z = 10.8, parts = 14 }`

- **Monument sans skin de rareté** (CALENDRIER_SEMAINES), aucune particule, aucune PointLight posée par l'Art (DEC-082) ; le soir, le code allume `_Glass` (attribut `GlowColor` #FFB65C, comme les chalets) et passe `_Light` en Neon (lanternes et plafonnier). Une PointLight douce au repère `LampIn` reste un choix du Lead.
- **Monde vivant (DEC-103)** : proposé au Lead : petit balancement de la cabine sur sa pince quand un joueur s'assoit (2°, 1,5 s, coupé si « réduire les mouvements »), flash et réplique des clients au repère `PhotoSpot`, neige qui glisse du toit (une fois par jour). Rien de cela n'est dans le modèle.
- Emplacement fixe sur la place : contrôle `economy_construction_spots_check.py` à faire par le Lead (emprise du socle 9,20 × 9,60 studs avec la marche ; poteaux à ±4,1 studs ; hauteur 14,61 studs).
- Initiales et photo : **SurfaceGui / Decal de l'ui-ux** aux repères `Initials` et `Photo` (aucun texte ni visage modélisé) ; la plaque du socle aussi (`Plaque`).

## Lot HS-4 — Chien de Steve, compagnon Mythique

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **942** (budget compagnon 2 500) |
| MeshParts | 6 (budget 6) : `MET_Companion_SteveDog_Anchor`, `MET_Companion_SteveDog_DogNose`, `MET_Companion_SteveDog_Ember`, `MET_Companion_SteveDog_DogCoat`, `MET_Companion_SteveDog_DogLight`, `MET_Companion_SteveDog_Fabric` |
| Os | 17 (mêmes noms et même pose de repos que `MET_Animal_SledDog_Run`) |
| Influences par sommet | 3 au plus (limite Roblox 4) |
| Size (MeshParts seules, sans `_Anchor`) | **0,83 × 2,59 × 3,18 studs** |
| Size avec `_Anchor` | 0,83 × 2,59 × 3,59 studs |
| Sous le sol | non |
| Fichier | `assets/models/heritage_steve/steve_dog.fbx` (180 Ko) |

| MeshPart | Triangles | Couleur, matière |
|---|---|---|
| `MET_Companion_SteveDog_Anchor` | 8 | #F4F7FB invisible |
| `MET_Companion_SteveDog_DogNose` | 120 | #1E1B1A SmoothPlastic |
| `MET_Companion_SteveDog_Ember` | 113 | #E8343F Neon |
| `MET_Companion_SteveDog_DogCoat` | 217 | #7E3B27 Fabric |
| `MET_Companion_SteveDog_DogLight` | 373 | #F1E6D6 Fabric |
| `MET_Companion_SteveDog_Fabric` | 111 | #5E1A1E Leather |

- **Un vrai chien** : même chien nordique que le chenil et l'attelage (géométrie du chien debout), **sans harnais**. Rareté Mythique par la **teinte** et un **accent** : robe roux cuivre profond #7E3B27 (un husky rouge existe vraiment), masque crème chaud, collier de cuir rouge sombre à **liseré de braise** (Neon #E8343F) et **médaillon de braise** sur la gorge. Aucun habit, aucun texte, aucun nom modélisé (nom : narration).
- **Braises** (signature Mythique, §55.3) : 1 `ParticleEmitter` parenté **à l'os `Neck`** (un Bone est un Attachment), position du repère `Medallion`, image `MET_FX_FireworkSpark` #E8343F → #FF7A5C, `Rate` 2, 8 vivantes au plus, durée 0,8 à 1,2 s, taille 0,08 à 0,15, accélération +1,5 en Y ; à moins de 40 studs ; coupé si « réduire les mouvements ». Rien sur le corps : le chien reste crédible.

| Animation | Fichier ou ID | Durée | Boucle | Os animés | État |
|---|---|---|---|---|---|
| `Idle` | `rbxassetid://76309488601937` (`MET_Anim_SledDog_Idle`) | 2 s | oui | 17 | **déjà envoyée** (Approved, fiche import-glisse), réutilisée telle quelle |
| `Walk` | `rbxassetid://110233750580544` (`MET_Anim_SledDog_Walk`) | 1 s | oui | 17 | **déjà envoyée** (Approved, fiche import-glisse), réutilisée telle quelle |
| `Run` | `rbxassetid://122673191710625` (`MET_Anim_SledDog_Run`) | 0,53 s | oui | 17 | **déjà envoyée** (Approved, fiche import-glisse), réutilisée telle quelle |
| `Sit` | `assets/models/heritage_steve/anim_steve_dog_sit.fbx` | 2,00 s (60 images à 30 i/s) | oui | 17 | **neuve, à envoyer** |
| `Joy` | `assets/models/heritage_steve/anim_steve_dog_joy.fbx` | 1,50 s (45 images à 30 i/s) | non (une fois, priorité Action) | 17 | **neuve, à envoyer** |

- `Sit` : assis, arrière-train posé, pattes avant droites, queue couchée sur le côté qui balaie doucement, respiration et regard qui tourne. Mesure Blender de la pose : pattes avant à 0,08 stud, jarrets à 0,08, pieds arrière à 0,11, point le plus bas du maillage à 0,00 stud (0 = sol).
- `Joy` : deux bonds sur place (0,84 stud), queue qui fouette, tête levée, deux petits aboiements (hochements). Proposé au Lead : à l'arrivée du joueur, à l'ouverture d'un cadeau.
- `CompanionController` joue déjà `Idle`, `Walk`, `Run` (dossier `Animations`) ; `Sit` (après 6 s d'attente, proposition) et `Joy` demandent du code (Lead).
- **Action manuelle (créateur ou Studio Director avec son accord)** : publier les 2 animations neuves (`anim_steve_dog_sit.fbx`, `anim_steve_dog_joy.fbx`, type **Animation**, par Open Cloud), puis reporter leurs IDs dans la table `ANIMS` de la finition.

Import (Studio Director, après le « oui »), skill `import-blender-roblox` §2 bis :
1. Envoyer `assets/models/heritage_steve/steve_dog.fbx` (type Model) et les 2 FBX d'animation (type Animation).
2. **Pas de `FinishImport`** : `ScaleTo(1 / 0,28)` si le modèle arrive à 1 m = 1 stud ; mesure sur les MeshParts seules : **0,83 × 2,59 × 3,18 studs** attendus (± 2 %).
3. Sélectionner le modèle et coller `finish_heritage_steve_studio.luau` : demi-tour automatique si la tête arrive vers +Z (os `Tail2` mesuré), sortie `[MET] MET_Companion_SteveDog : 17 os, 5 animations, sens : …` (3 tant que Sit et Joy n'ont pas d'ID). Contrôle visuel obligatoire.
4. Contrôle : `KeyframeSequenceProvider:GetKeyframeSequenceAsync` (noms des Poses = noms des os), `Animator:LoadAnimation` + `StepAnimations` en Édition (`Length > 0`) pour Sit et Joy.
5. Rangement proposé : `ReplicatedStorage.MET_Assets.Companions.MET_Companion_SteveDog` ; entrée `Config/Companions` (Lead) : `walkStuds` 4, `runStuds` 16 comme le chien de traîneau.

## Checklist d'import (Studio Director, DEC-025, un « oui » par lot)

1. Instance Studio = **MET_Sandbox** ; Open Cloud `POST /assets/v1/assets`, un seul envoi par fichier ; images en `assetType "Image"`, animations en `"Animation"` ; noter chaque Asset ID ici.
2. `insert_asset` dans `Workspace.MET_ImportStaging`, retirer tout `PackageLink`.
3. `FinishImport { name = "MET_Skis_Steve_Aurora", folder = "Skis", x = 1.3, y = 0.64, z = 5.22, parts = 2, groundOffset = -0.05 }` (HS-1)
4. `FinishImport { name = "MET_Heritage_EggCabin", folder = "Heritage", x = 9.26, y = 14.61, z = 10.8, parts = 14 }` (HS-3)
5. Chien (HS-4) : procédure §2 bis ci-dessus (pas de `FinishImport`).
6. Reporter les IDs d'images dans la table `SKINS` de la finition (HS-1) et les IDs `Sit`, `Joy` dans `ANIMS` (HS-4) ; sélectionner les modèles rangés et coller `tools/blender/finish_heritage_steve_studio.luau`. Sorties attendues : `[MET] MET_Heritage_EggCabin : 2 SurfaceAppearance, 12 Parts de collision, 11 repères, 0 pièces cachées, 1 vitres éteintes` (une MeshPart `_Glass` pour les 12 carreaux), `[MET] MET_Skis_Steve_Aurora : 0 SurfaceAppearance, 0 Parts de collision, …`, la ligne du chien, `[MET] MET_SkiSkins_Steve : 5 skins, …`.
7. Captures sur une copie (supprimée après) : façade (porte) vers −Z, rien à l'envers, vitres et images visibles, skis Divins avec la carre posée au même pivot ; **qualité haute et basse**, éclairage Realistic ; jour et nuit pour la cabine.
8. `save_place`, version notée ici ; `MET_ImportStaging` vide ; commit des fiches avec des chemins précis.

Clés hors palette posées par la finition (table `EXTRA`) : `CabinRed`, `PhotoPrint`, `Aurora`, `Ember`, et les clés déjà connues des lots précédents (`Cream`, `SkiWood`, `SkiTop`, `SkiSole`, `SkiEngrave`, `Brass`…).

## Limites

- Rien n'est envoyé ni importé ; aucune capture Studio. Les planches sont des rendus Blender (EEVEE) : le rendu Roblox (Neon, brillance des SurfaceAppearance, qualité basse) reste à vérifier à l'import.
- Traînée : réglages proposés seulement ; l'aspect final dépend du code de la gerbe (Lead). La maquette de la planche n'est pas une capture de particules.
- Chien : animations vérifiées seulement dans Blender (planche, mesure de la pose assise) ; la pose assise est obtenue par rotation des os d'un chien modélisé debout : la croupe et les cuisses se déforment un peu (visible de très près). Normales personnalisées : prise en compte par l'importeur non vérifiée (déjà signalé au chenil).
- Skins des skis : l'existence de `MetalnessMap` / `RoughnessMap` sur une SurfaceAppearance créée par la barre de commande est protégée par un `pcall` ; Rare et Épique passent par `TextureID` (aucune SurfaceAppearance).
- Cabine : collisions en boîtes (porte libre de 2,5 studs) ; l'avatar de 5 studs passe la porte de face, à vérifier en Play. La porte est figée ouverte (aucune charnière animée).
- `MET_FX_FrostSparkle` et `MET_FX_FireworkSpark` : aucun Asset ID trouvé dans le dépôt (lot Commun non envoyé ?).

## Résultat de l'import (Studio Director, 2026-12-11 ~09:30 UTC, accord du créateur : « Oui, tu peux tout publier »)

Statut : **importé dans Studio** (MET_Sandbox), **place non sauvegardé** (save_place refusé par le contrôle automatique : le créateur doit faire Ctrl+S dans Studio). Pas encore vu en Play.

| Asset | ID | Modération |
|---|---|---|
| MET_Heritage_EggCabin (Model) | 90138382925557 | Approved |
| MET_Skis_Steve_Aurora (Model) | 70593202653265 | Approved |
| MET_Companion_SteveDog (Model) | 109775993692103 | Approved |
| MET_SteveDog_Sit (Animation) | 124162505284303 | Approved |
| MET_SteveDog_Joy (Animation) | 74990050457350 | Approved |
| MET_SkiTop_SteveRare / Epic | 128921238009920 / 79911397736480 | Approved |
| MET_SkiTop_SteveLegendary (+Metal, Rough) | 91261694392351 / 102611788775940 / 100673253272873 | Approved |
| MET_SkiTop_SteveMythic (+Metal, Rough) | 95598618789561 / 77691311544177 / 140315459935659 | Approved |
| MET_SkiTop_SteveDivine (+Metal, Rough) | 81794108829502 / 88947509596285 / 111556635314598 | Approved |
| MET_FX_CrystalShard | 105441913310308 | Approved |
| MET_FX_PowderTrail | 124378623309467 | Approved |
| MET_FX_FrostSparkle | 75941510255542 | Approved |
| MET_FX_FireworkSpark | 74966291248093 | Approved |

- FinishImport : cabine 9,26 × 14,61 × 10,80 (14/14 MeshParts) → `MET_Assets.Heritage` ; skis Aurora 1,31 × 0,64 × 5,25 (2/2) → `MET_Assets.Skis`.
- Chien : ScaleTo(1/0,28), hauteur 2,59 studs ; rangé `MET_Assets.Companions.MET_Companion_SteveDog`.
- Finition : `[MET] MET_Heritage_EggCabin : 2 SA, 12 collisions, 11 repères, 1 vitres éteintes` ; `MET_Skis_Steve_Aurora : 0 SA` ; `MET_Companion_SteveDog : 17 os, 5 animations, sens : demi-tour fait (z=-1.15)` ; `MET_SkiSkins_Steve : 5 skins, 3 SurfaceAppearance`.
- Animations : Sit 61 images clés (2,00 s), Joy 46 (1,50 s), lues par KeyframeSequenceProvider.
- Contrôle visuel (copies sur sol temporaire, supprimées) : cabine façade vers la caméra, lanternes allumées, chien à l'endroit. `MET_ImportStaging` vide.
- IDs des images de particules à brancher par le Lead (traînée, éclats).
