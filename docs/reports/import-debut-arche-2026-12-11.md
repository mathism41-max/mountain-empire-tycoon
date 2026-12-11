# Import — Arche d'entrée du nouveau début (`MET_Landmark_WelcomeArch_B`) — 2026-12-11

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : nouveau début (DEC-137, **DEC-139** : l'arche est belle dès le début), lot 2 du chiffrage. **Modèle : planche technique 228** (face, côté, dessus, enseigne) ; états de la planche 214 (case 9 au départ, case 10 au niveau 10). **Dimensions et couches : plan précis du Lead** (`docs/design/NOUVEAU_DEBUT_PLAN_PRECIS.md` §2 et §5.1 ; couches `ArchLayer` de `src/shared/Types/NewStart.luau`).

Planches de contrôle : `arche_planche.png` (en haut : planche 228 et rendu de face au niveau 0 ; en bas : case 9 / niveau 0, case 10 / niveau 10 au soir), `arche_niveaux.png` (niveaux 0 à 10), `arche_vues.png` (côté, arrière côté place, dessus) ; silhouettes rouges = avatar de 5 studs (une dans la voie d'entrée, une dans la voie de sortie). Aucun texte, aucune marque : montagne et flocons sculptés en relief des deux côtés.

**Un seul modèle** : base `Case9` (6 MeshParts) + **8 couches** (1 MeshPart chacune) que la finition **cache** (Transparency 1) et que le code montre : **14 MeshParts**. Pivot = milieu du passage, au sol (boîte symétrique). L'ancienne `MET_Landmark_WelcomeArch_A` est gardée.

## Fichiers

- Script : `tools/blender/model_debut_arche.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_debut_arche.py -- . [--no-render]`
- Source : `assets/blender/debut_place/debut_arche.blend`
- Export : `assets/models/debut_place/arche.fbx` (190 Ko) → `MET_Landmark_WelcomeArch_B`
- Image de contrôle : `assets/models/debut_place/arche_planche.png`
- Image de contrôle : `assets/models/debut_place/arche_niveaux.png`
- Image de contrôle : `assets/models/debut_place/arche_vues.png`
- Finition Studio : `tools/blender/finish_debut_arche_studio.luau` (généré, non exécuté)

## `MET_Landmark_WelcomeArch_B`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **5264** (budget 6000) |
| MeshParts | 14 |
| Size dans Studio (X × Y × Z) | **56,90 × 36,20 × 12,40 studs** (15,93 × 10,14 × 3,47 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Landmark_WelcomeArch_B_DecoratedFirs_Light` | 480 | Neon | #FFB65C | — |
| `MET_Landmark_WelcomeArch_B_FamilySign_WoodLight` | 108 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Landmark_WelcomeArch_B_Garlands_Light` | 1072 | Neon | #FFB65C | — |
| `MET_Landmark_WelcomeArch_B_Glass` | 24 | SmoothPlastic | #FFB65C | — |
| `MET_Landmark_WelcomeArch_B_Iron` | 588 | Metal | #2A2D33 | — |
| `MET_Landmark_WelcomeArch_B_LitSign_Light` | 108 | Neon | #FFB65C | — |
| `MET_Landmark_WelcomeArch_B_PartnerFlags_Fabric` | 136 | Fabric | #C8282E | — |
| `MET_Landmark_WelcomeArch_B_Poster_WoodLight` | 84 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Landmark_WelcomeArch_B_PotFirs_Fir` | 308 | Grass | #1F3B2D | — |
| `MET_Landmark_WelcomeArch_B_Snow` | 804 | Snow | #F4F7FB | — |
| `MET_Landmark_WelcomeArch_B_Speaker_WoodDark` | 40 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Landmark_WelcomeArch_B_Stone` | 312 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Landmark_WelcomeArch_B_WoodDark` | 384 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Landmark_WelcomeArch_B_WoodLight` | 816 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Niveau 0 — `Case9` : Arche de la case 9 (planche 228) : charpente, toit enneigé, piliers et murets en pierre, poutre-enseigne sculptée, jambes de force, 2 lanternes sur potence **éteintes**, bacs vides pleins de neige.
- Niveau 1 — `PillarLanterns` (2 lumières) : Lanternes allumées : vitres `_Glass` en Neon chaud (attribut `GlowColor`) + 2 PointLight aux repères `Lantern_Left` / `Lantern_Right` ; flamme douce.
- Niveau 2 — `Poster` : Grande affiche suspendue sous la poutre basse (`…_Poster_WoodLight`) ; image posée par le jeu en SurfaceGui au repère `Poster` (aucun texte modélisé).
- Niveau 3 — `Speaker`, `PotFirs` : Haut-parleur en bois sur le poteau gauche (`…_Speaker_WoodDark`, radio douce au repère `Speaker`) et 2 petits sapins dans les bacs (`…_PotFirs_Fir`).
- Niveau 4 —  : La navette devient un car (modèle de la navette, hors de l'arche).
- Niveau 5 — `FamilySign` : Panneau « Forfait famille » à droite, devant le muret (`…_FamilySign_WoodLight`) ; affiche en SurfaceGui au repère `FamilySign`.
- Niveau 6 — `Garlands` (2 lumières) : Guirlandes lumineuses sur la charpente : 4 rives du toit et poutre basse (`…_Garlands_Light`) ; 2 PointLight faibles aux repères `Garland_Left` / `Garland_Right` ; scintillement.
- Niveau 7 — `StopShelter` (1 lumière) : Abri de l'arrêt décoré (modèle `MET_Place_ShuttleShelter_A`, couche `Decor` : lanterne, guirlande, petits sapins) ; sa lumière est dans l'abri.
- Niveau 8 — `LitSign` (1 lumière) : Enseigne éclairée par en dessous : 3 projecteurs et réglette sous l'enseigne (`…_LitSign_Light`) + 1 SpotLight vers le haut au repère `SignUp`.
- Niveau 9 — `DecoratedFirs` (1 lumière) : Sapins en pot décorés : guirlande, boules lumineuses, étoile (`…_DecoratedFirs_Light`) ; 1 PointLight au repère `Firs` ; la navette devient le petit train ; scintillement.
- Niveau 10 — `PartnerFlags`, `NightGlow` (1 lumière) : Drapeaux des partenaires (vierges) sur les murets (`…_PartnerFlags_Fabric`), qui ondulent ; ambiance de nuit de la case 10 : halo chaud au sol (`Glow`), neige qui scintille (`SnowFx`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `SignFront` | (0,00 ; 20,75 ; -3,00) | LookVector (0 ; 0 ; -1) |
| `SignUp` | (0,00 ; 16,60 ; -3,95) | LookVector (0 ; 1 ; 0) |
| `Lantern_Right` | (-18,75 ; 13,50 ; -4,65) | — |
| `Lantern_Left` | (18,75 ; 13,50 ; -4,65) | — |
| `Poster` | (0,00 ; 15,00 ; -2,48) | LookVector (0 ; 0 ; -1) |
| `Speaker` | (15,40 ; 19,50 ; -1,80) | LookVector (-1 ; 0 ; 0) |
| `FamilySign` | (-23,25 ; 4,40 ; -2,95) | LookVector (0 ; 0 ; -1) |
| `Garland_Left` | (10,31 ; 26,00 ; 0,00) | — |
| `Garland_Right` | (-10,31 ; 26,00 ; 0,00) | — |
| `Firs` | (0,00 ; 8,00 ; -4,10) | — |
| `Flag_Right` | (-26,80 ; 15,40 ; 0,00) | — |
| `Flag_Left` | (26,80 ; 15,40 ; 0,00) | — |
| `Pass_In` | (7,00 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; 1) |
| `Pass_Out` | (-7,00 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Glow` | (0,00 ; 0,60 ; 0,00) | — |
| `SnowFx` | (0,00 ; 38,00 ; 0,00) | — |

Collisions : dossier `Colliders`, 11 Parts invisibles (Pillar_Right, Wall_Right, Posts_Right, Pillar_Left, Wall_Left, Posts_Left, Strut_Right, Strut_Left, Planter_Right, Planter_Left, Opt_FamilySign) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `MET_Layers` = "0:Case9;1:PillarLanterns;2:Poster;3:Speaker,PotFirs;5:FamilySign;6:Garlands;7:StopShelter;8:LitSign;9:DecoratedFirs;10:PartnerFlags,NightGlow".

## Niveau → couche (plan précis §5.1 ; Welcome1 à Welcome10, mêmes prix et gains)

| Niveau | Couches (`ArchLayer`) | MeshPart | Lumières | Ce qui change |
|---|---|---|---|---|
| 0 | `Case9` | — | 0 | Arche de la case 9 (planche 228) : charpente, toit enneigé, piliers et murets en pierre, poutre-enseigne sculptée, jambes de force, 2 lanternes sur potence **éteintes**, bacs vides pleins de neige. |
| 1 | `PillarLanterns` | vitres `_Glass` | 2 | Lanternes allumées : vitres `_Glass` en Neon chaud (attribut `GlowColor`) + 2 PointLight aux repères `Lantern_Left` / `Lantern_Right` ; flamme douce. |
| 2 | `Poster` | `…_Poster_*` | 0 | Grande affiche suspendue sous la poutre basse (`…_Poster_WoodLight`) ; image posée par le jeu en SurfaceGui au repère `Poster` (aucun texte modélisé). |
| 3 | `Speaker`, `PotFirs` | `…_Speaker_*`, `…_PotFirs_*` | 0 | Haut-parleur en bois sur le poteau gauche (`…_Speaker_WoodDark`, radio douce au repère `Speaker`) et 2 petits sapins dans les bacs (`…_PotFirs_Fir`). |
| 4 | — | — | 0 | La navette devient un car (modèle de la navette, hors de l'arche). |
| 5 | `FamilySign` | `…_FamilySign_*` | 0 | Panneau « Forfait famille » à droite, devant le muret (`…_FamilySign_WoodLight`) ; affiche en SurfaceGui au repère `FamilySign`. |
| 6 | `Garlands` | `…_Garlands_*` | 2 | Guirlandes lumineuses sur la charpente : 4 rives du toit et poutre basse (`…_Garlands_Light`) ; 2 PointLight faibles aux repères `Garland_Left` / `Garland_Right` ; scintillement. |
| 7 | `StopShelter` | — | 1 | Abri de l'arrêt décoré (modèle `MET_Place_ShuttleShelter_A`, couche `Decor` : lanterne, guirlande, petits sapins) ; sa lumière est dans l'abri. |
| 8 | `LitSign` | `…_LitSign_*` | 1 | Enseigne éclairée par en dessous : 3 projecteurs et réglette sous l'enseigne (`…_LitSign_Light`) + 1 SpotLight vers le haut au repère `SignUp`. |
| 9 | `DecoratedFirs` | `…_DecoratedFirs_*` | 1 | Sapins en pot décorés : guirlande, boules lumineuses, étoile (`…_DecoratedFirs_Light`) ; 1 PointLight au repère `Firs` ; la navette devient le petit train ; scintillement. |
| 10 | `PartnerFlags`, `NightGlow` | `…_PartnerFlags_*` | 1 | Drapeaux des partenaires (vierges) sur les murets (`…_PartnerFlags_Fabric`), qui ondulent ; ambiance de nuit de la case 10 : halo chaud au sol (`Glow`), neige qui scintille (`SnowFx`). |

Total des lumières : **7 dans l'arche + 1 dans l'abri = 8** (`maxLights` = 8).
Attribut `MET_Layers` posé sur le Model (niveau:couches). Montrer une couche : `Transparency = 0` sur la MeshPart `…_<Couche>_<Clé>`. `Colliders.Opt_FamilySign` est créé **solide** par la finition : le code le met à `CanCollide = false` tant que le panneau est caché. `PillarLanterns` : vitres `_Glass` (éteintes par la finition, couleur chaude rangée dans l'attribut `GlowColor`).

## Emprise réelle et écarts avec le plan précis (à arbitrer par le Lead)

- **Piliers** 5 × 5 studs (2 × 2 m) centrés à x = ±18,75 studs (±7,5 m) : **passage libre 32,5 studs = 13 m** (voies d'entrée et de sortie aux repères `Pass_In` x = +7, `Pass_Out` x = −7 studs). Hauteur libre sous la poutre basse : 17 studs (4,8 m) ; sous l'affiche (niveau 2) : 13,3 studs.
- **Au sol**, la planche 228 ajoute de chaque côté un **muret bas** (4 studs, jusqu'à x = ±25,25) et le pied des **jambes de force** (sabot de fer à x = ±27,4) : emprise au sol **≈ 56,4 × 5,6 studs (22,6 × 2,2 m)**, plus large que la réserve de 17 × 3 m. Le muret et le sabot côté −X passent à ≈ 0,5 m de la plaque skieurs (8,5 ; −79) en z (pas de chevauchement, mais moins que l'écart de 1 m).
- **Proportions** : la planche 228 a un passage d'environ 7 m ; le plan précis en demande 13 m. Le modèle garde les éléments et l'épaisseur des bois de la planche, élargis à 13 m (toit plus large, hauteur 36 studs = 10 m).
- Proposition : réserve de l'arche portée à **23 × 3 m** et plaque skieurs décalée de 1 m vers −X ; ou bien, si la réserve doit rester à 17 m, retirer les murets et poser les jambes de force sur les piliers (à demander à l'Art).

## Pour le code (Lead) : effets du monde vivant (DEC-103)

- **Scène de croissance** (~2 s, DEC-137 point 5) : la couche passe de Transparency 1 à 0 en fondu, petit nuage de neige (ParticleEmitter, 12 particules) au centre de la couche ; rien en « réduire les mouvements ».
- **Mouvements** (`ArchMotion`) : flamme douce des lanternes (`Flicker`), scintillement des guirlandes et des sapins (`Twinkle` : variation lente de la Transparency entre 0 et 0,15), drapeaux qui ondulent (`Sway` : rotation de ±4° autour du mât, repères `Flag_*`) ; tout est fixe en « réduire les mouvements ».
- **Niveau 10** : neige légère à `SnowFx`, halo chaud au sol (`Glow`, Range 18, Brightness 0,6).
- **Haut-parleur** : son d'ambiance (radio douce) au repère `Speaker`, volume faible, rayon 30 studs.

## Budget

- Triangles ≤ **6 000** (mesurés ci-dessus sur le FBX relu) ; MeshParts : **14**.
- Textures : aucune nouvelle image. SurfaceAppearance déjà envoyées : `rough_wood` (charpente, relief, affiches), `wood_plank_wall` (voliges, enseigne, bacs, haut-parleur), `rustic_stone_wall_02` (piliers, murets).
- Collisions : 11 boîtes (piliers, poteaux, murets, pieds des jambes de force, bacs, panneau).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Landmarks`) :
   - `FinishImport { name = "MET_Landmark_WelcomeArch_B", folder = "Landmarks", x = 56.9, y = 36.2, z = 12.4, parts = 14 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_debut_arche_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ni envoyé ; aucune capture Studio (qualités haute et basse, éclairage Realistic, à faire à l'import, après le « oui » du créateur pour ce lot).
- L'emprise au sol dépasse la réserve du plan précis (voir la section « Emprise réelle »).
- Les drapeaux des partenaires sont rouges (une seule matière par MeshPart) et vierges.
- Le rendu du soir ajoute 4 lampes de rendu seulement : dans le jeu, la lueur vient des lumières du code.
- Occlusion ambiante non cuite ; neige et glaçons en matière Snow (pas de texture).

## Résultat de l'import (Studio Director, 2026-12-11 vers 05:50 heure de Paris, accord du créateur : « Non, je trouve ça beau. On repeaufinera tout dans Roblox Studio. Mais c'est parfait comme ça. »)

Statut : **importé dans Studio** (MET_Sandbox, version du place 552). Pas encore vérifié en jeu (le code du nouveau début est derrière `Features.NewStart = false`).

Envoi Open Cloud `POST /assets/v1/assets`, type Model, créateur 12118595570, un seul envoi par FBX ; tous **Approved**. Insertion par `InsertService:LoadAsset` dans `MET_ImportStaging` (vide après), `FinishImport` (± 2 %), puis finition : le corps des scripts `finish_*_studio.luau` étant identique, il est rangé une fois dans `ServerStorage.DevTools.FinishKit` et appelé avec la table SPECS du lot (Selection non utilisée).

| Modèle | Asset ID | Taille après FinishImport | MeshParts | Finition |
|---|---|---|---|---|
| `MET_Landmark_WelcomeArch_B` → Landmarks | 88860294942688 | 56,89 × 36,20 × 12,40 | 14 / 14 | 6 SurfaceAppearance, 11 collisions, 16 repères, 8 pièces de couches cachées, 1 vitre éteinte, attribut `MET_Layers` |

Capture : `import-debut-studio-arche-2026-12-11.jpg` (façade vers −Z, à l'endroit, niveau 0 : lanternes éteintes). Qualité basse non capturée.
