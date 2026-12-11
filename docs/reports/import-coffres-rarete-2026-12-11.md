# Import — Coffres par rareté (peau du coffre acheté, DEC-160 point 6) — 2026-12-11

Statut : **généré, exporté, FBX relu** (exécuté localement dans Blender 5.3). **Rien n'est envoyé sur Roblox ni importé dans Studio**, pas vérifié en jeu. Import seulement après le « oui » du créateur pour ce lot (DEC-025).

Commande : Studio Director, 2026-12-11. Référence de **style** : les 3 vues générées par le créateur (`assets/references/coffres-rarete-2026-12-11/vue1.png`, `vue2.png`, `vue3.png`) ; modèles faits de zéro dans Blender (aucun maillage de la référence repris), aucun texte, logo ni marque (DEC-050). Contrat identique aux coffres de `tools/blender/model_chests.py` (lu par `ArenaScene.rig`).

## Fichiers

- Script : `tools/blender/model_rarity_chests.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_rarity_chests.py -- . [--no-render]`
- Source : `assets/blender/rarity_chests/rarity_chests.blend`
- Export : `assets/models/rarity_chests/chest_common_a.fbx` (67 Ko) → `MET_ChestRarity_Common_A`
- Export : `assets/models/rarity_chests/chest_rare_a.fbx` (71 Ko) → `MET_ChestRarity_Rare_A`
- Export : `assets/models/rarity_chests/chest_epic_a.fbx` (82 Ko) → `MET_ChestRarity_Epic_A`
- Export : `assets/models/rarity_chests/chest_legendary_a.fbx` (86 Ko) → `MET_ChestRarity_Legendary_A`
- Export : `assets/models/rarity_chests/chest_mythic_a.fbx` (91 Ko) → `MET_ChestRarity_Mythic_A`
- Export : `assets/models/rarity_chests/chest_divine_a.fbx` (97 Ko) → `MET_ChestRarity_Divine_A`
- Export : `assets/models/rarity_chests/chest_limited_a.fbx` (91 Ko) → `MET_ChestRarity_Limited_A`
- Image : `docs/reports/coffres-rarete-planche-2026-12-11.png`
- Image : `assets/models/rarity_chests/compare_ref.png`
- Finition Studio : `tools/blender/finish_rarity_chests_studio.luau` (généré, non exécuté)
- Nouvelles clés de palette (`tools/blender/met_kit.py`, `PALETTE`) : `WoodGreen`, `IronBlue`, `IronViolet`, `Gilt`, `GiltDeep`, `Ruby`, `RubyLight`, `RubyGlow`, `Nacre`, `Prism`, `ObsidianDark`, `IronNight`, `Violet`, `Amethyst`.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rareté | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Ouverture 0 → 115,5° |
|---|---|---|---|---|---|
| `MET_ChestRarity_Common_A` | Commun | 4,95 × 4,00 × 3,58 | 1474 / 3000 | 7 | rien ne traverse |
| `MET_ChestRarity_Rare_A` | Rare | 5,20 × 4,23 × 3,67 | 1890 / 3000 | 6 | rien ne traverse |
| `MET_ChestRarity_Epic_A` | Épique | 5,74 × 4,65 × 4,08 | 2344 / 3000 | 6 | rien ne traverse |
| `MET_ChestRarity_Legendary_A` | Légendaire | 6,16 × 5,27 × 4,25 | 2572 / 3000 | 6 | rien ne traverse |
| `MET_ChestRarity_Mythic_A` | Mythique | 7,27 × 5,74 × 5,17 | 2370 / 3000 | 7 | rien ne traverse |
| `MET_ChestRarity_Divine_A` | Divin | 8,43 × 6,39 × 4,54 | 2662 / 4500 | 6 | rien ne traverse |
| `MET_ChestRarity_Limited_A` | Limited | 6,84 × 6,08 × 4,75 | 2350 / 4500 | 8 | rien ne traverse |

**7 coffres** : 15662 triangles en tout ; hauteur de 4,00 à 6,39 studs (avatar : 5 studs) ; les coffres actuels de l'arène font 4,0 à 5,4 studs de haut : le Divin (ailes) et le Limited (cimier) les dépassent, le Divin fait 8,4 studs de large avec ses ailes (cadrage de la caméra à vérifier).

## Contrôle de l'ouverture (fait dans Blender)

Le couvercle est tourné autour de la charnière aux angles 2,5, 5,0, 15,0, 30,0, 45,0, 60,0, 75,0, 90,0, 105,0, 115,5° (105° de `ChestArenaMotion.LidOpenDeg` × 1,0999, dépassement maximal de l'`OutBack` de `ChestArenaRules.TrunkPose` ; 2,5° et 5° = tremblements) et testé contre toutes les pièces fixes (caisse, socle, ferrures, lueur) par arbres BVH. Contacts admis : quand l'une des deux faces est à moins de 0,45 stud de l'axe (nœuds et pattes de charnière, dessous du couvercle posé sur l'axe : ils se touchent par construction).

| Coffre | Contacts hors de l'axe (tous angles) | Point le plus bas du couvercle ouvert (z, studs) | Recul maximal (y, studs) |
|---|---|---|---|
| Commun | 0 | 2,14 | -4,04 |
| Rare | 0 | 2,23 | -4,19 |
| Épique | 0 | 2,50 | -4,53 |
| Légendaire | 0 | 2,64 | -4,83 |
| Mythique | 0 | 2,76 | -5,26 |
| Divin | 0 | 2,86 | -5,72 |
| Limited | 0 | 2,83 | -5,65 |

## `MET_ChestRarity_Common_A` — Commun

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1474** (budget 3000) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **4,95 × 4,00 × 3,58 studs** (1,39 × 1,12 × 1,00 m) |
| Centre de la boîte (X ; Y Blender, studs) | 0,000 ; 0,000 |
| Sous le sol | non |

| MeshPart (FBX) | Triangles | Matière Roblox | Couleur | Nom après finition |
|---|---|---|---|---|
| `MET_ChestRarity_Common_A_Base_WoodGreen` | 252 | Wood | #5E9447 | `Base` (PrimaryPart, Attachment `Hinge`) |
| `MET_ChestRarity_Common_A_Base_WoodLight` | 188 | Wood + SurfaceAppearance `rough_wood` | #8A5A34 | `BaseWoodLight` |
| `MET_ChestRarity_Common_A_Glow_Light` | 60 | Neon | #16171D au repos | `Glow` (+ PointLight `LidLight`) |
| `MET_ChestRarity_Common_A_Hinge_Iron` | 360 | Metal | #2A2D33 | `HingeIron` |
| `MET_ChestRarity_Common_A_Lid_Iron` | 232 | Metal | #2A2D33 | `Lid.LidIron` |
| `MET_ChestRarity_Common_A_Lid_WoodGreen` | 168 | Wood | #5E9447 | `Lid.LidWoodGreen` (PrimaryPart du couvercle) |
| `MET_ChestRarity_Common_A_Lid_WoodLight` | 214 | Wood + SurfaceAppearance `rough_wood` | #8A5A34 | `Lid.LidWoodLight` |

Petit coffre de **planches peintes en vert** (`WoodGreen`), cadre de **bois clair** (`WoodLight` : bas de caisse, montants d'angle, bandeau haut, joues et bordures du couvercle), **fer** simple (`Iron` : 2 cerclages sur le couvercle prolongés par 2 montants rivetés, équerres basses, moraillon, serrure, charnières). Couvercle bombé à 6 planches.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `LidHinge` | (-0,01 ; 2,37 ; 1,69) | axes du modèle (rotation autour de X) |
| `GlowCenter` | (-0,01 ; 2,08 ; 0,03) | — |
| `BeamOrigin` | (-0,01 ; 2,65 ; 0,03) | LookVector (0 ; 1 ; 0) |

LidLight : `MET_OpenBrightness` = 1.0, Range = 8. Collisions : dossier `Colliders`, 1 Part invisible `Body` (socle, caisse et couvercle fermé).

## `MET_ChestRarity_Rare_A` — Rare

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1890** (budget 3000) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **5,20 × 4,23 × 3,67 studs** (1,46 × 1,18 × 1,03 m) |
| Centre de la boîte (X ; Y Blender, studs) | 0,000 ; 0,000 |
| Sous le sol | non |

| MeshPart (FBX) | Triangles | Matière Roblox | Couleur | Nom après finition |
|---|---|---|---|---|
| `MET_ChestRarity_Rare_A_Base_WoodLight` | 252 | Wood + SurfaceAppearance `rough_wood` | #8A5A34 | `Base` (PrimaryPart, Attachment `Hinge`) |
| `MET_ChestRarity_Rare_A_Glow_Light` | 60 | Neon | #16171D au repos | `Glow` (+ PointLight `LidLight`) |
| `MET_ChestRarity_Rare_A_Hinge_Iron` | 236 | Metal | #2A2D33 | `HingeIron` |
| `MET_ChestRarity_Rare_A_Hinge_IronBlue` | 608 | Metal | #3E6FB8 | `HingeIronBlue` |
| `MET_ChestRarity_Rare_A_Lid_IronBlue` | 470 | Metal | #3E6FB8 | `Lid.LidIronBlue` |
| `MET_ChestRarity_Rare_A_Lid_WoodLight` | 264 | Wood + SurfaceAppearance `rough_wood` | #8A5A34 | `Lid.LidWoodLight` (PrimaryPart du couvercle) |

Coffre de **bois** (`WoodLight`, texture `rough_wood` déjà envoyée) aux **ferrures bleues** épaisses (`IronBlue` : socle plat, 2 bandes, cornières, 2 montants, 2 cerclages, bordures du couvercle, **moraillon haut à deux anneaux** « en 8 », poignées latérales en anneau), **clous de fer** sombres (`Iron`) sur les bandes et les montants.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `LidHinge` | (0,00 ; 2,49 ; 1,72) | axes du modèle (rotation autour de X) |
| `GlowCenter` | (0,00 ; 2,20 ; 0,01) | — |
| `BeamOrigin` | (0,00 ; 2,77 ; 0,01) | LookVector (0 ; 1 ; 0) |

LidLight : `MET_OpenBrightness` = 1.5, Range = 9. Collisions : dossier `Colliders`, 1 Part invisible `Body` (socle, caisse et couvercle fermé).

## `MET_ChestRarity_Epic_A` — Épique

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2344** (budget 3000) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **5,74 × 4,65 × 4,08 studs** (1,61 × 1,30 × 1,14 m) |
| Centre de la boîte (X ; Y Blender, studs) | 0,000 ; 0,000 |
| Sous le sol | non |

| MeshPart (FBX) | Triangles | Matière Roblox | Couleur | Nom après finition |
|---|---|---|---|---|
| `MET_ChestRarity_Epic_A_Base_WoodLight` | 252 | Wood + SurfaceAppearance `rough_wood` | #8A5A34 | `Base` (PrimaryPart, Attachment `Hinge`) |
| `MET_ChestRarity_Epic_A_Glow_Light` | 60 | Neon | #16171D au repos | `Glow` (+ PointLight `LidLight`) |
| `MET_ChestRarity_Epic_A_Hinge_IronViolet` | 1216 | Metal | #8C4FCB | `HingeIronViolet` |
| `MET_ChestRarity_Epic_A_Lid_Amethyst` | 14 | Neon | #A77BFF | `Lid.LidAmethyst` |
| `MET_ChestRarity_Epic_A_Lid_IronViolet` | 518 | Metal | #8C4FCB | `Lid.LidIronViolet` |
| `MET_ChestRarity_Epic_A_Lid_WoodLight` | 284 | Wood + SurfaceAppearance `rough_wood` | #8A5A34 | `Lid.LidWoodLight` (PrimaryPart du couvercle) |

Coffre de **bois** sur **socle débordant** à gradin et pieds, **ferrures violettes** épaisses (`IronViolet` : 2 bandes, cornières biseautées, **2 piliers en Y** devant et derrière, **fleurons pointus** aux 4 angles de la façade, poignées en anneau, 2 cerclages, arcs intérieurs des joues), **médaillon hexagonal** à gemme violette (`Amethyst`, Neon) au bord du couvercle.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `LidHinge` | (0,00 ; 2,77 ; 1,88) | axes du modèle (rotation autour de X) |
| `GlowCenter` | (0,00 ; 2,48 ; 0,07) | — |
| `BeamOrigin` | (0,00 ; 3,05 ; 0,07) | LookVector (0 ; 1 ; 0) |

LidLight : `MET_OpenBrightness` = 2.0, Range = 10. Collisions : dossier `Colliders`, 1 Part invisible `Body` (socle, caisse et couvercle fermé).

## `MET_ChestRarity_Legendary_A` — Légendaire

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2572** (budget 3000) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **6,16 × 5,27 × 4,25 studs** (1,72 × 1,48 × 1,19 m) |
| Centre de la boîte (X ; Y Blender, studs) | 0,000 ; 0,000 |
| Sous le sol | non |

| MeshPart (FBX) | Triangles | Matière Roblox | Couleur | Nom après finition |
|---|---|---|---|---|
| `MET_ChestRarity_Legendary_A_Base_GiltDeep` | 252 | Metal | #B8862C | `Base` (PrimaryPart, Attachment `Hinge`) |
| `MET_ChestRarity_Legendary_A_Glow_Light` | 60 | Neon | #16171D au repos | `Glow` (+ PointLight `LidLight`) |
| `MET_ChestRarity_Legendary_A_Hinge_Gilt` | 1244 | Metal + Reflectance 0,10 | #E9B949 | `HingeGilt` |
| `MET_ChestRarity_Legendary_A_Hinge_GiltDeep` | 20 | Metal | #B8862C | `HingeGiltDeep` |
| `MET_ChestRarity_Legendary_A_Lid_Gilt` | 698 | Metal + Reflectance 0,10 | #E9B949 | `Lid.LidGilt` |
| `MET_ChestRarity_Legendary_A_Lid_GiltDeep` | 298 | Metal | #B8862C | `Lid.LidGiltDeep` (PrimaryPart du couvercle) |

Coffre **tout en or** : panneaux et planches d'**or foncé** (`GiltDeep`), cadre d'**or brillant** (`Gilt` : socle débordant à gradin, 3 bandes, cornières biseautées, **piliers en Y**, **fleurons** d'angle, poignées, 3 cerclages, arcs des joues, médaillon hexagonal à gemme d'or foncé, **2 pommeaux** au sommet des joues).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `LidHinge` | (0,00 ; 2,92 ; 1,91) | axes du modèle (rotation autour de X) |
| `GlowCenter` | (0,00 ; 2,63 ; 0,05) | — |
| `BeamOrigin` | (0,00 ; 3,20 ; 0,05) | LookVector (0 ; 1 ; 0) |

LidLight : `MET_OpenBrightness` = 2.5, Range = 12. Collisions : dossier `Colliders`, 1 Part invisible `Body` (socle, caisse et couvercle fermé).

## `MET_ChestRarity_Mythic_A` — Mythique

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2370** (budget 3000) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **7,27 × 5,74 × 5,17 studs** (2,04 × 1,61 × 1,45 m) |
| Centre de la boîte (X ; Y Blender, studs) | 0,000 ; 0,000 |
| Sous le sol | non |

| MeshPart (FBX) | Triangles | Matière Roblox | Couleur | Nom après finition |
|---|---|---|---|---|
| `MET_ChestRarity_Mythic_A_Base_Ruby` | 204 | Glass + Reflectance 0,15 | #9B1426 | `Base` (PrimaryPart, Attachment `Hinge`) |
| `MET_ChestRarity_Mythic_A_Glow_Light` | 60 | Neon | #16171D au repos | `Glow` (+ PointLight `LidLight`) |
| `MET_ChestRarity_Mythic_A_Hinge_RubyGlow` | 24 | Neon | #FF4A3A | `HingeRubyGlow` |
| `MET_ChestRarity_Mythic_A_Hinge_RubyLight` | 1120 | Metal | #D8343E | `HingeRubyLight` |
| `MET_ChestRarity_Mythic_A_Lid_Ruby` | 234 | Glass + Reflectance 0,15 | #9B1426 | `Lid.LidRuby` (PrimaryPart du couvercle) |
| `MET_ChestRarity_Mythic_A_Lid_RubyGlow` | 14 | Neon | #FF4A3A | `Lid.LidRubyGlow` |
| `MET_ChestRarity_Mythic_A_Lid_RubyLight` | 714 | Metal | #D8343E | `Lid.LidRubyLight` |

Coffre **rouge rubis** (`Ruby`, matière Glass opaque brillante) à cadre **rouge clair** métallique (`RubyLight` : socle débordant, 2 bandes, cornières, **ogives** sur la façade, 3 nervures du couvercle, **losange à chevrons** autour du rubis, **pointes** : 2 cornes au sommet des joues, 2 pointes avant du couvercle, 4 pointes d'angle, 4 pieds en diamant), **rubis lumineux** (`RubyGlow`, Neon : gros rubis du couvercle, 4 clous en losange).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `LidHinge` | (0,00 ; 3,02 ; 1,91) | axes du modèle (rotation autour de X) |
| `GlowCenter` | (0,00 ; 2,73 ; 0,00) | — |
| `BeamOrigin` | (0,00 ; 3,30 ; 0,00) | LookVector (0 ; 1 ; 0) |

LidLight : `MET_OpenBrightness` = 3.0, Range = 13. Collisions : dossier `Colliders`, 1 Part invisible `Body` (socle, caisse et couvercle fermé).

## `MET_ChestRarity_Divine_A` — Divin

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2662** (budget 4500) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **8,43 × 6,39 × 4,54 studs** (2,36 × 1,79 × 1,27 m) |
| Centre de la boîte (X ; Y Blender, studs) | 0,000 ; 0,000 |
| Sous le sol | non |

| MeshPart (FBX) | Triangles | Matière Roblox | Couleur | Nom après finition |
|---|---|---|---|---|
| `MET_ChestRarity_Divine_A_Base_Nacre` | 204 | Glass + Reflectance 0,25 | #EEE6F3 | `Base` (PrimaryPart, Attachment `Hinge`) |
| `MET_ChestRarity_Divine_A_Glow_Light` | 60 | Neon | #16171D au repos | `Glow` (+ PointLight `LidLight`) |
| `MET_ChestRarity_Divine_A_Hinge_Gilt` | 1032 | Metal + Reflectance 0,10 | #E9B949 | `HingeGilt` |
| `MET_ChestRarity_Divine_A_Lid_Gilt` | 854 | Metal + Reflectance 0,10 | #E9B949 | `Lid.LidGilt` |
| `MET_ChestRarity_Divine_A_Lid_Nacre` | 498 | Glass + Reflectance 0,25 | #EEE6F3 | `Lid.LidNacre` (PrimaryPart du couvercle) |
| `MET_ChestRarity_Divine_A_Lid_Prism` | 14 | Neon + `MET_ColorCycle = "Divine"` | #D9C8F5 | `Lid.LidPrism` |

Coffre de **nacre** (`Nacre`, matière Glass opaque, Reflectance 0,25 ; l'irisation de la référence n'est pas reproductible sans texture) et d'**or** (`Gilt` : socle débordant, bandes, cornières, fleurons, éventail de plumes sur la façade et sur le couvercle, nervures, poignées), **2 ailes** de plumes d'or et de nacre qui jaillissent des joues, **2 cornes** de nacre, **gemme prisme** (`Prism`, Neon, teinte animée par le code : `MET_ColorCycle = "Divine"`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `LidHinge` | (0,00 ; 3,12 ; 2,01) | axes du modèle (rotation autour de X) |
| `GlowCenter` | (0,00 ; 2,83 ; 0,05) | — |
| `BeamOrigin` | (0,00 ; 3,40 ; 0,05) | LookVector (0 ; 1 ; 0) |

LidLight : `MET_OpenBrightness` = 4.0, Range = 16. Collisions : dossier `Colliders`, 1 Part invisible `Body` (socle, caisse et couvercle fermé).

## `MET_ChestRarity_Limited_A` — Limited

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2350** (budget 4500) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **6,84 × 6,08 × 4,75 studs** (1,92 × 1,70 × 1,33 m) |
| Centre de la boîte (X ; Y Blender, studs) | 0,000 ; 0,000 |
| Sous le sol | non |

| MeshPart (FBX) | Triangles | Matière Roblox | Couleur | Nom après finition |
|---|---|---|---|---|
| `MET_ChestRarity_Limited_A_Base_ObsidianDark` | 204 | Glass + Reflectance 0,25 | #1B1724 | `Base` (PrimaryPart, Attachment `Hinge`) |
| `MET_ChestRarity_Limited_A_Glow_Light` | 60 | Neon | #16171D au repos | `Glow` (+ PointLight `LidLight`) |
| `MET_ChestRarity_Limited_A_Hinge_IronNight` | 1012 | Metal | #2E2B3B | `HingeIronNight` |
| `MET_ChestRarity_Limited_A_Hinge_Violet` | 60 | Neon + `MET_ColorCycle = "Limited"` | #9A5CFF | `HingeViolet` |
| `MET_ChestRarity_Limited_A_Lid_Amethyst` | 54 | Neon | #A77BFF | `Lid.LidAmethyst` |
| `MET_ChestRarity_Limited_A_Lid_IronNight` | 546 | Metal | #2E2B3B | `Lid.LidIronNight` |
| `MET_ChestRarity_Limited_A_Lid_ObsidianDark` | 234 | Glass + Reflectance 0,25 | #1B1724 | `Lid.LidObsidianDark` (PrimaryPart du couvercle) |
| `MET_ChestRarity_Limited_A_Lid_Violet` | 180 | Neon + `MET_ColorCycle = "Limited"` | #9A5CFF | `Lid.LidViolet` |

Coffre d'**obsidienne** noire brillante (`ObsidianDark`, matière Glass opaque, Reflectance 0,25), **fer noirci** (`IronNight` : socle débordant, bandes, cornières, fleurons, chevrons d'éclats sur la caisse et le couvercle, nervures, poignées), **liserés violets** (`Violet`, Neon, teinte animée : `MET_ColorCycle = "Limited"`), **cristal** central et **cimier de 3 cristaux** + 2 cristaux sur les joues (`Amethyst`, Neon).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `LidHinge` | (0,00 ; 3,12 ; 2,11) | axes du modèle (rotation autour de X) |
| `GlowCenter` | (0,00 ; 2,83 ; 0,10) | — |
| `BeamOrigin` | (0,00 ; 3,40 ; 0,10) | LookVector (0 ; 1 ; 0) |

LidLight : `MET_OpenBrightness` = 4.0, Range = 16. Collisions : dossier `Colliders`, 1 Part invisible `Body` (socle, caisse et couvercle fermé).

## Contrat pour le code (Lead Luau)

- Rangement : `ReplicatedStorage.MET_Assets.RarityChests.<Common|Rare|Epic|Legendary|Mythic|Divine|Limited>` : `FinishImport` range `MET_ChestRarity_<Rareté>_A`, puis la finition **renomme le Model en sa rareté** (attribut `MET_AssetName` = nom d'origine, `ChestRarity`, `LidOpenDeg` = 105).
- **Dossier distinct** des coffres actuels de l'arène (`MET_Assets.ChestArena.Chests`) : rien n'est remplacé. Pour s'en servir, le Lead fait pointer `ArenaScene.Chest` vers `MET_Assets.RarityChests` avec la rareté **achetée** (DEC-160 point 6) ; mêmes noms (`Hinge`, `Lid`, `Glow`, `LidLight`, `MET_OpenBrightness`, `MET_ColorCycle`, `GlowCenter`) : aucun autre changement de code attendu.
- `PrimaryPart` = `Base` ; pivot au sol, au centre, façade (serrure) vers −Z.
- `Hinge` : Attachment sous `Base`, sur l'axe des charnières ; `CFrame.Angles(angle, 0, 0)`, angle **positif** = le bord avant se lève (vérifié dans Blender : planche, rangée du bas à 105°).
- `Lid` : Model (pièces `Lid<Clé>`), PrimaryPart = coque principale, pivot sur la charnière. Les ailes et cornes (Divin), cornes et chevrons (Mythique), cimier (Limited) sont dans `Lid` : ils partent avec le couvercle.
- `Glow` : lit lumineux + fente de 0,07 stud sous le couvercle ; Neon éteint au repos.

## Checklist d'import (Studio Director, DEC-025, après le « oui » du créateur)

1. Créer `ReplicatedStorage.MET_Assets.RarityChests` (FinishImport ne crée pas le dossier).
2. Open Cloud `POST /assets/v1/assets` : **un seul envoi par FBX** (type Model, 7 envois), `insert_asset` dans `Workspace.MET_ImportStaging`. **Aucune image nouvelle** (SurfaceAppearance `rough_wood` déjà envoyée).
3. `FinishImport` (contrôle ± 2 %) :
   - `FinishImport { name = "MET_ChestRarity_Common_A", folder = "RarityChests", x = 4.95, y = 4, z = 3.58, parts = 7 }`
   - `FinishImport { name = "MET_ChestRarity_Rare_A", folder = "RarityChests", x = 5.2, y = 4.23, z = 3.67, parts = 6 }`
   - `FinishImport { name = "MET_ChestRarity_Epic_A", folder = "RarityChests", x = 5.74, y = 4.65, z = 4.08, parts = 6 }`
   - `FinishImport { name = "MET_ChestRarity_Legendary_A", folder = "RarityChests", x = 6.16, y = 5.27, z = 4.25, parts = 6 }`
   - `FinishImport { name = "MET_ChestRarity_Mythic_A", folder = "RarityChests", x = 7.27, y = 5.74, z = 5.17, parts = 7 }`
   - `FinishImport { name = "MET_ChestRarity_Divine_A", folder = "RarityChests", x = 8.43, y = 6.39, z = 4.54, parts = 6 }`
   - `FinishImport { name = "MET_ChestRarity_Limited_A", folder = "RarityChests", x = 6.84, y = 6.08, z = 4.75, parts = 8 }`
4. Sélectionner les 7 Models, coller `tools/blender/finish_rarity_chests_studio.luau` ; sortie attendue : une ligne `[MET] MET_ChestRarity_<Rareté>_A -> <Rareté> : n MeshParts, …, 1 Part(s) de collision, 3 repères` par coffre, puis `7 modèle(s) finis`.
5. ApplyPalette peut signaler « clé inconnue » pour les 14 nouvelles clés (sa copie Studio n'est pas régénérée) : sans conséquence, la finition pose couleur, matière et Reflectance (table `EXTRA`).
6. Contrôle : ouvrir un coffre de chaque rareté dans l'arène (après branchement par le Lead) : le couvercle bascule vers l'arrière sur sa charnière, rien ne traverse, la fente prend la couleur.
7. Captures en qualité **haute et basse**, éclairage Realistic, à côté d'un avatar ; image `docs/reports/import-coffres-rarete-studio-2026-12-11.jpg`.

## Écarts avec la référence et limites

- **Irisation** (nacre du Divin, reflets caméléon de Limited) : impossible sans texture ; rendue par la matière Glass opaque + Reflectance, et par les pièces Neon à teinte animée (`Prism`, `Violet`). À juger dans Studio.
- **Ornements gravés** (volutes en relief, gravures des panneaux d'or, filigranes) : remplacés par des plaques simples (fleurons, chevrons, plumes) et des joints de panneaux ; pas de sculpture fine ni de carte de normales.
- **Bois peint** du Commun : couleur unie sur matière Wood (pas de texture peinte usée).
- La planche est un rendu Blender (EEVEE) ; les matières Glass, Metal et Neon de Roblox rendront différemment, surtout en qualité basse : captures Studio obligatoires (point 7).
- Rien n'est importé : orientation, sens d'ouverture et tailles restent à confirmer dans Studio.

## Résultat de l'import (2026-12-11, Studio Director, oui du créateur 13:31 UTC)
Statut : **importé dans Studio** (MET_Sandbox, place non enregistré : Ctrl+S du créateur).

| Coffre | Asset ID | Modération | Taille mesurée (studs) | MeshParts | SurfaceAppearance |
|---|---|---|---|---|---|
| Common | 138293385283823 | Approved | 4,95 × 4,00 × 3,58 | 7 | 2 |
| Rare | 139035971245670 | Approved | 5,20 × 4,23 × 3,67 | 6 | 2 |
| Epic | 112851488934876 | Approved | 5,75 × 4,65 × 4,08 | 6 | 2 |
| Legendary | 126842377268427 | Approved | 6,16 × 5,27 × 4,25 | 6 | 0 |
| Mythic | 126528154152375 | Approved | 7,26 × 5,74 × 5,16 | 7 | 0 |
| Divine | 88524809631260 | Approved | 8,44 × 6,39 × 4,54 | 6 | 0 |
| Limited | 87237365590226 | Approved | 6,84 × 6,08 × 4,75 | 8 | 0 |

Rangement : `ReplicatedStorage.MET_Assets.RarityChests.<Rareté>` (7 Models finis : Base, Hinge, Lid, Glow + LidLight, Colliders, Markers). Finition exécutée par execute_luau (copie du script, sans enregistrement d'annulation). MET_ImportStaging vide. Capture (qualité de l'éditeur seulement, coffres pairs ouverts à 105°) : `docs/reports/import-coffres-rarete-studio-2026-12-11.jpg`. Non fait : captures en qualité basse, contrôle dans l'arène (branchement par le Lead).
