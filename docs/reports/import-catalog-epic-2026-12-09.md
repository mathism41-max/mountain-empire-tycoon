# Import — Catalogue : objets Épiques — 2026-12-09

Statut : **importé dans Studio** le 2026-12-09 (MET_Sandbox, version 358, voir « Résultat de l'import » en fin de fiche) ; pas vérifié en jeu. Préparation : généré, exporté, FBX relu dans Blender.

Suite du catalogue (agent Art permanent, DEC-088) : les **9 objets Épiques** de la proposition `docs/reports/art-catalogue-cosmetiques-2026-12-09.md` (ids non gelés). Épique = **fer forgé et sculpture** (§47.3) : 6 nouveaux modèles (1 objet complet, 4 habillages posés sur leur base, 1 accessoire), 3 images, 1 vêtement en attente du gabarit officiel.
Planches : `catalog_epic_sheet.png` (chaque pièce seule, silhouette d'avatar de 5 studs), `catalog_epic_contexte.png` (transat de base et Épique côte à côte, habillages posés sur les cafés L1 et L2, le garage v3 en bois brûlé, les 4 panneaux de piste, la chapka sur une tête R15, les skis carbone) et `catalog_epic_particules.png` (les 2 images de particules sur fond de nuit).

## Fichiers

- Script : `tools/blender/model_catalog_epic.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_catalog_epic.py -- . [--no-render]`
- Source : `assets/blender/catalog/catalog_epic.blend`
- Export : `assets/models/catalog/decor_deckchair_plaid.fbx` (68 Ko) → `MET_Decor_Deckchair_Plaid`
- Export : `assets/models/catalog/facade_cafealpine_l1.fbx` (39 Ko) → `MET_Facade_CafeAlpine_L1`
- Export : `assets/models/catalog/facade_cafealpine_l2.fbx` (39 Ko) → `MET_Facade_CafeAlpine_L2`
- Export : `assets/models/catalog/facade_groomerhangar.fbx` (69 Ko) → `MET_Facade_GroomerHangar`
- Export : `assets/models/catalog/acc_hatfur.fbx` (48 Ko) → `MET_Acc_HatFur`
- Export : `assets/models/catalog/sign_pisteiron_frame.fbx` (38 Ko) → `MET_Sign_PisteIron_Frame`
- Image de contrôle : `assets/models/catalog/catalog_epic_sheet.png`
- Image de contrôle : `assets/models/catalog/catalog_epic_contexte.png`
- Image de contrôle : `assets/models/catalog/catalog_epic_particules.png`
- Finition Studio : `tools/blender/finish_catalog_epic_studio.luau` (généré, non exécuté)

## `MET_Decor_Deckchair_Plaid`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1128** (budget 1200) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **2,32 × 2,88 × 4,24 studs** (0,65 × 0,81 × 1,19 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Decor_Deckchair_Plaid_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Decor_Deckchair_Plaid_FabricCream` | 80 | Fabric | #EDE3CF | — |
| `MET_Decor_Deckchair_Plaid_PlaidGreen` | 112 | Fabric | #2F4F3A | — |
| `MET_Decor_Deckchair_Plaid_PlaidRed` | 80 | Fabric | #9E2B2B | — |
| `MET_Decor_Deckchair_Plaid_Timber` | 136 | Wood | #4A3020 | — |
| `MET_Decor_Deckchair_Plaid_WoodLight` | 712 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Remplace le modèle de la base `Deckchair` (`MET_Decor_Deckchair_A`, 2,29 × 2,64 × 4,26) : même emprise (2,5 × 4,5), dossier vers +Z Roblox comme la base. Pieds tournés à bague sombre, accoudoirs à volute sculptée, fronton festonné, plaid écossais (`PlaidRed` + bandes `PlaidGreen`) drapé sur l'assise et le dossier, coussin crème.
- Aucune collision propre (même règle que la base : décor traversable, `Config/Buildings` teste l'emprise).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Facade_CafeAlpine_L1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **564** (budget 1600) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **21,72 × 16,51 × 14,32 studs** (6,08 × 4,62 × 4,01 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Facade_CafeAlpine_L1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Facade_CafeAlpine_L1_Plaster` | 16 | Plaster | #ECE6DA | — |
| `MET_Facade_CafeAlpine_L1_Timber` | 212 | Wood | #4A3020 | — |
| `MET_Facade_CafeAlpine_L1_WoodLight` | 328 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Habillage de `MET_Building_Cafe_L1` (même pivot : boîte `_Anchor` centrée sur la base, même hauteur) : sur chacun des deux pignons latéraux, enduit clair `Plaster` et **ferme apparente** sombre (entrait, arbalétriers, contrefiches, poinçon à pendentif sculpté), **rives découpées** (7 dents par rampant) et épi de faitage.
- Ne touche ni la façade, ni l'auvent, ni les fenêtres des pignons (ferme au-dessus du haut des murs).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Building_Cafe_L1".

## `MET_Facade_CafeAlpine_L2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **564** (budget 1600) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **24,72 × 15,85 × 15,94 studs** (6,92 × 4,44 × 4,46 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Facade_CafeAlpine_L2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Facade_CafeAlpine_L2_Plaster` | 16 | Plaster | #ECE6DA | — |
| `MET_Facade_CafeAlpine_L2_Timber` | 212 | Wood | #4A3020 | — |
| `MET_Facade_CafeAlpine_L2_WoodLight` | 328 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Habillage de `MET_Building_Cafe_L2` (même pivot : boîte `_Anchor` centrée sur la base, même hauteur) : sur chacun des deux pignons latéraux, enduit clair `Plaster` et **ferme apparente** sombre (entrait, arbalétriers, contrefiches, poinçon à pendentif sculpté), **rives découpées** (7 dents par rampant) et épi de faitage.
- Ne touche ni la façade, ni l'auvent, ni les fenêtres des pignons (ferme au-dessus du haut des murs). Si l'embellissement `MET_Building_Cafe_L2_Trim` est aussi posé, ces rives passent devant les siennes.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Building_Cafe_L2".

## `MET_Facade_GroomerHangar`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1716** (budget 2000) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **20,00 × 20,00 × 28,00 studs** (5,60 × 5,60 × 7,84 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Facade_GroomerHangar_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Facade_GroomerHangar_Iron` | 1252 | Metal | #2A2D33 | — |
| `MET_Facade_GroomerHangar_Lanterns_Light` | 24 | Neon | #FFB65C | — |
| `MET_Facade_GroomerHangar_Timber` | 120 | Wood | #4A3020 | — |
| `MET_Facade_GroomerHangar_WoodDark` | 312 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Habillage du garage **versions 2 et 3** (`MET_Building_GroomerGarage_A_Look2` et `MET_Building_GroomerGarage_A` ont la même boîte 20 × 20 × 28) : 2 portes de grange **à chevrons** rangées ouvertes contre les côtés, à l'extérieur (rail, chariots, consoles), pentures à volute et poignées de fer forgé ; 2 lanternes de fer forgé aux poteaux arrière (groupe `Lanterns`, Neon #FFB65C, aucune PointLight).
- **Bois brûlé** : règle de palette du style (comme les chalets, §51.4) : `tint` #4A3B33 sur toutes les pièces `WoodDark` du garage **et** de l'habillage (attribut `WoodTint`) ; le bandeau rouge reste rouge.
- Côtés et façade restent ouverts (règle du garage : aucun avatar coincé) : les portes sont à l'extérieur des poteaux (x de 9,3 à 9,85 sur 10), entre y 4,4 et 12 ; Parts de collision `DoorL`, `DoorR`.

Collisions : dossier `Colliders`, 2 Parts invisibles (DoorL, DoorR) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Building_GroomerGarage_A", `WoodTint` = "4A3B33".

## `MET_Acc_HatFur`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **736** (budget 800) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **1,72 × 1,23 × 1,69 studs** (0,48 × 0,34 × 0,47 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Acc_HatFur_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Acc_HatFur_FurHat` | 404 | Fabric | #8A6A4E | — |
| `MET_Acc_HatFur_LeatherDark` | 324 | Leather | #3E2C22 | — |

Pièces nommées pour le code :
- Chapka à rabats relevés (catalogue `HatFur`) : revers et rabats en fausse fourrure `FurHat` (bord bosselé), calotte de cuir `LeatherDark`, lacet noué sur le dessus. Accessoire rigide : `Handle` = `MET_Acc_HatFur_FurHat`, autres pièces soudées ; Attachment `HatAttachment` au repère du même nom (même tour de tête que `MET_Acc_BeaniePompom` : rayon intérieur 0,70 stud).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `HatAttachment` | (0,00 ; 0,55 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Sign_PisteIron_Frame`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **672** (budget 700) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **2,93 × 6,88 × 0,88 studs** (0,82 × 1,93 × 0,25 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Sign_PisteIron_Frame_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Sign_PisteIron_Frame_Iron` | 664 | Metal | #2A2D33 | — |

Pièces nommées pour le code :
- Cadre de fer forgé posé **par-dessus** chacun des 4 panneaux `MET_Sign_Piste_{Green,Blue,Red,Black}` (même panneau, même poteau ; même pivot : boîte `_Anchor` centrée sur la base, même hauteur) : cadre carré, 6 volutes, 2 consoles en C sous le panneau, 2 bagues et un pied de fonte. Couleur et symbole de la piste inchangés (lisibilité daltonisme).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Sign_Piste_*".

## Synthèse (mesurée sur les FBX relus)

| Modèle | Objet du catalogue | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |
|---|---|---|---|---|
| `MET_Decor_Deckchair_Plaid` | `DeckchairPlaid` (Épique, Decor) : transat sculpté au plaid | 2,32 × 2,88 × 4,24 | 1128 / 1200 | 6 |
| `MET_Facade_CafeAlpine_L1` | `CafeAlpine` (Épique, Facade) : café niv. 2 (base `Cafe_L1`) | 21,72 × 16,51 × 14,32 | 564 / 1600 | 4 |
| `MET_Facade_CafeAlpine_L2` | `CafeAlpine` (Épique, Facade) : café niv. 3 (base `Cafe_L2`) | 24,72 × 15,85 × 15,94 | 564 / 1600 | 4 |
| `MET_Facade_GroomerHangar` | `GroomerHangar` (Épique, Facade) : garage en bois brûlé | 20,00 × 20,00 × 28,00 | 1716 / 2000 | 5 |
| `MET_Acc_HatFur` | `HatFur` (Épique, Outfit) : chapka | 1,72 × 1,23 × 1,69 | 736 / 800 | 3 |
| `MET_Sign_PisteIron_Frame` | `PisteSignIron` (Épique, Sign) : cadre de fer forgé des panneaux de piste | 2,93 × 6,88 × 0,88 | 672 / 700 | 2 |

## Bases des habillages

Boîtes des bases relues dans les FBX du dépôt (studs Blender, X × Y × hauteur) ; chaque habillage a la même hauteur et le même centre en plan :

| Base | Boîte |
|---|---|
| `assets/models/buildings/cafe_l1.fbx` | (-10,93 ; -8,39 ; -0,00) → (10,29 ; 5,93 ; 16,51) |
| `assets/models/buildings/cafe_l2.fbx` | (-11,96 ; -8,09 ; -0,00) → (11,96 ; 7,86 ; 15,85) |
| `assets/models/buildings/groomer_garage.fbx` | (-10,00 ; -14,00 ; -0,00) → (10,00 ; 14,00 ; 20,00) |
| `assets/models/buildings/groomer_garage_look2.fbx` | (-10,00 ; -14,00 ; -0,00) → (10,00 ; 14,00 ; 20,00) |
| `assets/models/signage/sign_piste_green.fbx` | (-1,04 ; -0,12 ; -0,00) → (1,04 ; 0,29 ; 6,88) |

## Images

Images (**à envoyer**, une fois chacune, type Image ; dessinées par le script, aucune ressource extérieure) :

| Objet | Image | Usage |
|---|---|---|
| `SkisCarbon` | `assets/textures/skis/MET_SkiTop_Carbon.png` | dessus des skis (512 × 128) : serge de carbone, deux filets et un losange dorés ; bande `Stripe` cachée |
| `PartyLanterns` | `assets/textures/fx/MET_FX_PaperLantern.png` | lanterne de papier allumée (128 × 128, couleurs dans l'image) : `ParticleEmitter.Texture` de la Fête |
| `TrailGoldDust` | `assets/textures/fx/MET_FX_GoldDust.png` | paillettes d'or (128 × 128, couleurs dans l'image) : `ParticleEmitter.Texture` de la trace |

## Effets de particules

Réglages proposés (Lead ; **mêmes taux et durées que l'effet gratuit**, budget PS5) :

- `PartyLanterns` (base `PartyFire`) : `Texture` = lanterne de papier, `Color` blanc (couleurs dans l'image), `LightEmission` 0,6, `Size` 1,2 → 1,5, `Speed` 3 à 5 vers le haut, `Acceleration` (0 ; 1 ; 0), `Drag` 0,4, `Lifetime` 6 à 8 s, `Rotation` −10 à 10, `RotSpeed` −15 à 15 (léger balancement), `Transparency` 0 → 1 en fin de vie.
- `TrailGoldDust` (base `SkiTrail`) : `Texture` = paillettes d'or, `Color` blanc, `LightEmission` 0,8, `Size` 0,4 → 0, `Lifetime` 0,6 à 1 s, `Speed` 0,5 à 1,5, `SpreadAngle` (25 ; 25), `Transparency` 0,1 → 1.
- `SkisCarbon` : image du dessus sur `MET_Skis_Emile_SkiTop` (comme les autres skis), bande `Stripe` cachée.

## Vêtement (non produit)

`CoatPisteur` (veste orange à bandes réfléchissantes, sans croix) : **vêtement classique** (Shirt + Pants) sur le gabarit officiel de Roblox, toujours pas fourni (même demande que `JacketNight` et `SweaterNordic` au lot Rare). Le brassard prévu au catalogue n'a de sens qu'avec la veste : pas produit seul.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Catalog`) :
   - `FinishImport { name = "MET_Decor_Deckchair_Plaid", folder = "Catalog", x = 2.32, y = 2.88, z = 4.24, parts = 6 }`
   - `FinishImport { name = "MET_Facade_CafeAlpine_L1", folder = "Catalog", x = 21.72, y = 16.51, z = 14.32, parts = 4 }`
   - `FinishImport { name = "MET_Facade_CafeAlpine_L2", folder = "Catalog", x = 24.72, y = 15.85, z = 15.94, parts = 4 }`
   - `FinishImport { name = "MET_Facade_GroomerHangar", folder = "Catalog", x = 20, y = 20, z = 28, parts = 5 }`
   - `FinishImport { name = "MET_Acc_HatFur", folder = "Catalog", x = 1.72, y = 1.23, z = 1.69, parts = 3 }`
   - `FinishImport { name = "MET_Sign_PisteIron_Frame", folder = "Catalog", x = 2.93, y = 6.88, z = 0.88, parts = 2 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_catalog_epic_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `PlaidRed`, `PlaidGreen`, `FurHat`, `LeatherDark`, `Brass` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Identifiants du catalogue : proposition de l'Art, pas encore dans `Config/EconomyShop` (game-economy-designer, Lead).
- Pose par le code (Lead) : chaque habillage au pivot de sa base (`PivotTo(base:GetPivot())`) ; le café a 2 habillages (un par version du café) ; le garage, un seul pour les versions 2 et 3, plus la règle « bois brûlé » ; le cadre des panneaux est le même pour les 4 couleurs.
- Garage : la teinte « bois brûlé » #4A3B33 n'est qu'un rendu Blender (multiplication) : à vérifier dans Studio sur la `SurfaceAppearance` `wood_plank_wall`.
- Version 1 des bâtiments (blocs) : pas d'habillage (le style s'applique à partir de la version 2).
- `CoatPisteur` : non produit (voir « Vêtement »).

## Résultat de l'import (Studio Director, 2026-12-09, après accord du créateur du 2026-12-09 09:51 UTC, « 1. Oui », pour les chiens et les objets Épiques)

### Envoi Open Cloud
Statut : **9 envoyés, 9 approuvés par la modération** (Open Cloud `POST /assets/v1/assets`, créateur 12118595570, un seul envoi par fichier) : 6 modèles (type Model) et 3 images (type **Image**). Aucun refus, aucun renvoi. Aucune clé API dans un fichier ni dans un log (jeton temporaire de Studio).

| Modèle | Asset ID |
|---|---|
| `MET_Decor_Deckchair_Plaid` | 84281754207611 |
| `MET_Facade_CafeAlpine_L1` | 106736220752877 |
| `MET_Facade_CafeAlpine_L2` | 110271631287198 |
| `MET_Facade_GroomerHangar` | 87085613638947 |
| `MET_Acc_HatFur` | 133163495781639 |
| `MET_Sign_PisteIron_Frame` | 137740854243304 |

| Image | Asset ID |
|---|---|
| `assets/textures/skis/MET_SkiTop_Carbon.png` | 78605661098550 |
| `assets/textures/fx/MET_FX_PaperLantern.png` | 117078165528225 |
| `assets/textures/fx/MET_FX_GoldDust.png` | 100869698261852 |

- `MET_Facade_GroomerHangar` : modèle **approuvé**, mais le filtre de texte de Roblox a remplacé son nom affiché et sa description par des « ### » (texte anglais « … groomer garage overlay »). Sans effet sur le modèle ni sur son ID ; le nom peut être corrigé par le créateur dans le Creator Dashboard s'il le souhaite. Aucun renvoi.
- Les 3 IDs d'image ne sont posés nulle part (la finition n'en utilise aucun) : à reporter par le Lead dans la config des apparences de skis (`SkisCarbon`) et des effets `PartyLanterns`, `TrailGoldDust`. `tools/blender/finish_catalog_epic_studio.luau` non modifié.

### Dans Studio
Statut : **importé dans Studio** (MET_Sandbox, place sauvegardé en version 358). **Pas vérifié en jeu** (pas de Play) : pose par le code (Lead).
- Les 6 modèles sont rangés dans `ReplicatedStorage.MET_Assets.Catalog` (dossier existant, 4 → 10). `FinishImport` : tailles mesurées 2,32 × 2,88 × 4,24 ; 21,71 × 16,51 × 14,32 ; 24,71 × 15,85 × 15,94 ; 20,00 × 20,00 × 28,01 ; 1,73 × 1,23 × 1,70 ; 2,93 × 6,88 × 0,88 (écart maximal 0,01 stud, soit 0,6 % sur la chapka ; tous dans les ± 2 %), facteur 3,5691 à 3,5834, **MeshParts conformes pour les 6** (24 au total), aucun quart de tour, aucune MeshPart sans clé, rotation d'insertion 0. Lien de package : aucun.
- Finition (`finish_catalog_epic_studio.luau`, sur les 6) : sortie `[MET] catalogue, objets Épiques : 6 modèle(s) finis` ; total **4 SurfaceAppearance** (`WoodLight` du transat et des 2 cafés, `WoodDark` du garage), **2 Parts de collision** (`DoorL`, `DoorR` du garage), **1 repère** (`HatAttachment`), 0 pièce cachée ; attributs `OverlayOf` (4 habillages) et `WoodTint` = "4A3B33" (garage) posés. Aucun avertissement. Aucune MeshPart ne collisionne. Couleurs et matières relues par clé : conformes à la fiche.
- Contrôle visuel : `docs/reports/import-catalog-epic-studio-2026-12-09.jpg` (copies sur un sol de neige temporaire, caméra côté −Z ; de droite à gauche à l'écran : garage `GroomerGarage_A` + habillage (portes à chevrons ouvertes contre les côtés, lanternes), panneau vert + cadre de fer, cadre seul, transat de base, transat au plaid (dossier vers +Z comme la base), chapka, 2 chiens debout) et `docs/reports/import-catalog-epic-studio-cafe-2026-12-09.jpg` (pignon latéral du café L2 avec son habillage : enduit, ferme apparente, rives découpées, épi). Habillages bien calés sur leur base (même pivot), rien à l'envers. Copies et sol supprimés après. Une seule série de captures (qualité d'édition par défaut, pas de paire haute/basse). Teinte « bois brûlé » (`WoodTint`) non testée : aucun code de style ne l'applique encore.
- Mode d'insertion et de finition : comme les chalets 2 et 3 (`InsertService:LoadAsset` dans `MET_ImportStaging`, `FinishImport` tel quel, script de finition exécuté sur la sélection des 6 modèles, mêmes tables et même boucle que le fichier).
- Aucun objet existant supprimé, renommé ni remplacé ; `MET_ImportStaging` vide ; pas de Play, pas de publication, aucun DataStore touché.
- Pas fait : `CoatPisteur` (gabarit officiel à fournir) ; `Handle` et soudures de la chapka en Accessory (code ou Studio Director plus tard) ; IDs du catalogue dans `Config/EconomyShop` et des images dans la config (Lead).
