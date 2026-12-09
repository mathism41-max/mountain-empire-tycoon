# Import — Coffres de la boutique v2 (ouverture dans le monde) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu. Import seulement après le « oui » du créateur pour ce lot (DEC-025).

Commande : Studio Director, agent Art permanent (DEC-088). Sources : `docs/ui/OUVERTURE_COFFRE.md` §2 et §12 (contrat de `ChestOpening`), `docs/design/ECONOMIE_BOUTIQUE_V2.md` §2.2 (4 coffres : `Pine`, `Alpine`, `Summit`, `Glow` = coffre de l'aurore), Art Bible §46 (clés `Silver`, `NightWood`, `Crystal`, `Aurora`) et §47 (raretés).

**Crescendo de rareté** lisible à trois indices : **taille** (hauteur 3,0 → 4,0 studs, largeur 3,5 → 5,1), **silhouette** (couvercle plat → voûte → voûte haute givrée sur socle de pierre → voûte de glace à cimier de cristaux sur socle de glace) et **matière** (pin clair et fer → bois sombre, fer et edelweiss → pierre, bois, argent et givre → glace, bois nuit, argent et lueur aurorale).

Ces 4 modèles sont **dédiés à la scène d'ouverture** (4 à 6 MeshParts, contrat `Base` / `Lid` / `Hinge` / `Glow`). Les coffres du kit des récompenses (`MET_KitReward_Chest_*`, Art Bible §46, 11 à 16 MeshParts) restent des objets de décor (podium, fin de chapitre) ; ils ne sont pas remplacés.

## Fichiers

- Script : `tools/blender/model_chests.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_chests.py -- . [--no-render]`
- Source : `assets/blender/chests/chests.blend`
- Export : `assets/models/chests/chest_pine_a.fbx` (42 Ko) → `MET_Chest_Pine_A`
- Export : `assets/models/chests/chest_alpine_a.fbx` (66 Ko) → `MET_Chest_Alpine_A`
- Export : `assets/models/chests/chest_summit_a.fbx` (68 Ko) → `MET_Chest_Summit_A`
- Export : `assets/models/chests/chest_glow_a.fbx` (78 Ko) → `MET_Chest_Glow_A`
- Image de contrôle : `assets/models/chests/chests_sheet.png`
- Image de contrôle : `assets/models/chests/chests_lowq.png`
- Finition Studio : `tools/blender/finish_chests_studio.luau` (généré, non exécuté)

## Synthèse (mesurée sur les FBX relus)

| Modèle | Coffre | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Planche (rareté du lit) |
|---|---|---|---|---|---|
| `MET_Chest_Pine_A` | coffre en pin (`Pine`) | 3,52 × 3,02 × 2,65 | 844 / 2000 | 4 | Rare |
| `MET_Chest_Alpine_A` | coffre alpin (`Alpine`) | 4,56 × 3,36 × 2,86 | 1430 / 2000 | 6 | Épique |
| `MET_Chest_Summit_A` | coffre du sommet (`Summit`) | 4,90 × 3,80 × 3,50 | 1534 / 2000 | 6 | Légendaire |
| `MET_Chest_Glow_A` | coffre de l'aurore (`Glow`) | 5,06 × 4,01 × 3,47 | 1822 / 2000 | 6 | Divine |

**4 coffres** : 5630 triangles en tout ; hauteur mesurée de 3,02 à 4,01 studs (avatar : 5 studs). Aucune boîte `_Anchor` : le centre de la boîte englobante est à l'origine (vérifié à la relecture : colonne « centre » ci-dessous).

## `MET_Chest_Pine_A` — coffre en pin

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **844** (budget 2000) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **3,52 × 3,02 × 2,65 studs** (0,99 × 0,85 × 0,74 m) |
| Centre de la boîte (X ; Y Blender, studs) | 0,000 ; 0,000 |
| Sous le sol | non |

| MeshPart (FBX) | Triangles | Matière Roblox | Couleur | Nom après finition |
|---|---|---|---|---|
| `MET_Chest_Pine_A_Base_WoodLight` | 276 | Wood + SurfaceAppearance `rough_wood` | #8A5A34 | `Base` (PrimaryPart, Attachment `Hinge`) |
| `MET_Chest_Pine_A_Glow_Light` | 60 | Neon | #16171D au repos | `Glow` (+ PointLight `LidLight`) |
| `MET_Chest_Pine_A_Hinge_Iron` | 380 | Metal | #2A2D33 | `HingeIron` |
| `MET_Chest_Pine_A_Lid_WoodLight` | 128 | Wood + SurfaceAppearance `rough_wood` | #8A5A34 | `Lid.LidWoodLight` (PrimaryPart du couvercle) |

Petit coffre bas en **pin clair** (`WoodLight`, texture bois brut déjà envoyée), sur deux patins, couvercle **plat** à 4 planches et 2 traverses, lèvre avant ; **ferrures simples** en fer : équerres d'angle, plaque de serrure, 2 charnières. 4 MeshParts : le plus simple des quatre.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `LidHinge` | (0,00 ; 2,49 ; 1,23) | axes du modèle (rotation autour de X) |
| `GlowCenter` | (0,00 ; 2,20 ; 0,02) | — |
| `BeamOrigin` | (0,00 ; 2,77 ; 0,02) | LookVector (0 ; 1 ; 0) |

Collisions : dossier `Colliders`, 1 Part invisible `Body` (caisse, socle et couvercle fermé) ; aucune MeshPart ne collisionne (ChestOpening coupe aussi les collisions du clone).

## `MET_Chest_Alpine_A` — coffre alpin

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1430** (budget 2000) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **4,56 × 3,36 × 2,86 studs** (1,28 × 0,94 × 0,80 m) |
| Centre de la boîte (X ; Y Blender, studs) | 0,000 ; 0,000 |
| Sous le sol | non |

| MeshPart (FBX) | Triangles | Matière Roblox | Couleur | Nom après finition |
|---|---|---|---|---|
| `MET_Chest_Alpine_A_Base_WoodDark` | 360 | WoodPlanks + SurfaceAppearance `wood_plank_wall` | #6B4528 | `Base` (PrimaryPart, Attachment `Hinge`) |
| `MET_Chest_Alpine_A_Glow_Light` | 60 | Neon | #16171D au repos | `Glow` (+ PointLight `LidLight`) |
| `MET_Chest_Alpine_A_Hinge_Iron` | 572 | Metal | #2A2D33 | `HingeIron` |
| `MET_Chest_Alpine_A_Lid_Iron` | 168 | Metal | #2A2D33 | `Lid.LidIron` |
| `MET_Chest_Alpine_A_Lid_WoodDark` | 192 | WoodPlanks + SurfaceAppearance `wood_plank_wall` | #6B4528 | `Lid.LidWoodDark` (PrimaryPart du couvercle) |
| `MET_Chest_Alpine_A_Lid_WoodLight` | 78 | Wood + SurfaceAppearance `rough_wood` | #8A5A34 | `Lid.LidWoodLight` |

Coffre moyen en **bois sombre** (`WoodDark`, planches texturées déjà envoyées), couvercle en **voûte**, **ferrures de fer** (bandes, cornières, montants, 2 cerclages sur le couvercle, poignées, pieds, moraillon), **3 edelweiss sculptés** en relief dans le bois (2 sur la face avant, 1 grand sur le couvercle, **incrusté de bois clair** `WoodLight` pour rester lisible en qualité basse). 6 MeshParts.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `LidHinge` | (0,00 ; 2,37 ; 1,34) | axes du modèle (rotation autour de X) |
| `GlowCenter` | (0,00 ; 2,08 ; 0,03) | — |
| `BeamOrigin` | (0,00 ; 2,65 ; 0,03) | LookVector (0 ; 1 ; 0) |

Collisions : dossier `Colliders`, 1 Part invisible `Body` (caisse, socle et couvercle fermé) ; aucune MeshPart ne collisionne (ChestOpening coupe aussi les collisions du clone).

## `MET_Chest_Summit_A` — coffre du sommet

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1534** (budget 2000) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **4,90 × 3,80 × 3,50 studs** (1,37 × 1,06 × 0,98 m) |
| Centre de la boîte (X ; Y Blender, studs) | 0,000 ; 0,000 |
| Sous le sol | non |

| MeshPart (FBX) | Triangles | Matière Roblox | Couleur | Nom après finition |
|---|---|---|---|---|
| `MET_Chest_Summit_A_Base_Stone` | 264 | Cobblestone + SurfaceAppearance `rustic_stone_wall_02` | #8C8C88 | `BaseStone` |
| `MET_Chest_Summit_A_Base_WoodDark` | 204 | WoodPlanks + SurfaceAppearance `wood_plank_wall` | #6B4528 | `Base` (PrimaryPart, Attachment `Hinge`) |
| `MET_Chest_Summit_A_Glow_Light` | 60 | Neon | #16171D au repos | `Glow` (+ PointLight `LidLight`) |
| `MET_Chest_Summit_A_Hinge_Silver` | 598 | Metal | #D5DBE3 | `HingeSilver` |
| `MET_Chest_Summit_A_Lid_Snow` | 204 | Snow | #F4F7FB | `Lid.LidSnow` |
| `MET_Chest_Summit_A_Lid_WoodDark` | 204 | WoodPlanks + SurfaceAppearance `wood_plank_wall` | #6B4528 | `Lid.LidWoodDark` (PrimaryPart du couvercle) |

Grand coffre **bois et pierre** : socle à gradin et 4 piliers d'angle en **pierre** (`Stone`, texture déjà envoyée), caisse en bois sombre, **ferrures d'argent** (`Silver` : chapeaux pointus des piliers, 2 bandes, serrure ouvragée, flocon en applique sur la face avant, charnières), couvercle en voûte haute couvert de **givre** (`Snow` : croûte irrégulière, congères, 6 glaçons au bord avant). 6 MeshParts.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `LidHinge` | (0,00 ; 2,52 ; 1,41) | axes du modèle (rotation autour de X) |
| `GlowCenter` | (0,00 ; 2,23 ; 0,00) | — |
| `BeamOrigin` | (0,00 ; 2,80 ; 0,00) | LookVector (0 ; 1 ; 0) |

Collisions : dossier `Colliders`, 1 Part invisible `Body` (caisse, socle et couvercle fermé) ; aucune MeshPart ne collisionne (ChestOpening coupe aussi les collisions du clone).

## `MET_Chest_Glow_A` — coffre de l'aurore

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1822** (budget 2000) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **5,06 × 4,01 × 3,47 studs** (1,42 × 1,12 × 0,97 m) |
| Centre de la boîte (X ; Y Blender, studs) | 0,000 ; 0,000 |
| Sous le sol | non |

| MeshPart (FBX) | Triangles | Matière Roblox | Couleur | Nom après finition |
|---|---|---|---|---|
| `MET_Chest_Glow_A_Base_Crystal` | 148 | Ice | #BFE9FF | `BaseCrystal` |
| `MET_Chest_Glow_A_Base_NightWood` | 204 | Wood | #1E2A4A | `Base` (PrimaryPart, Attachment `Hinge`) |
| `MET_Chest_Glow_A_Glow_Light` | 60 | Neon | #16171D au repos | `Glow` (+ PointLight `LidLight`) |
| `MET_Chest_Glow_A_Hinge_Silver` | 998 | Metal | #D5DBE3 | `HingeSilver` |
| `MET_Chest_Glow_A_Lid_Aurora` | 360 | Neon | #59E8B5 | `Lid.LidAurora` |
| `MET_Chest_Glow_A_Lid_Crystal` | 52 | Ice | #BFE9FF | `Lid.LidCrystal` (PrimaryPart du couvercle) |

Le plus grand et le plus haut : **glace et bois**. Socle de glace à facettes et 4 piliers de **cristal** hexagonaux à pointe (`Crystal`, matière Ice), caisse en **bois nuit** (`NightWood`), ferrures d'**argent** (bandes, serrure ouvragée, 3 flocons, charnières), couvercle de **glace** à facettes et **cimier de 3 cristaux**, **lueur aurorale** au repos : 2 rubans ondulants et 2 liserés Neon `Aurora` sur le couvercle. 6 MeshParts.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `LidHinge` | (0,00 ; 2,52 ; 1,49) | axes du modèle (rotation autour de X) |
| `GlowCenter` | (0,00 ; 2,23 ; 0,00) | — |
| `BeamOrigin` | (0,00 ; 2,80 ; 0,00) | LookVector (0 ; 1 ; 0) |

Collisions : dossier `Colliders`, 1 Part invisible `Body` (caisse, socle et couvercle fermé) ; aucune MeshPart ne collisionne (ChestOpening coupe aussi les collisions du clone).

## Contrat pour le code (ChestOpening, OUVERTURE_COFFRE §12)

- Rangement : `ReplicatedStorage.MET_Assets.Chests.<Pine|Alpine|Summit|Glow>` : `FinishImport` range `MET_Chest_<Genre>_A`, puis la finition **renomme le Model en son genre** (`RENAME_TO_KIND = true`) ; nom d'origine dans l'attribut `MET_AssetName`, genre dans `ChestKind`, angle conseillé dans `LidOpenDeg` (105).
- `PrimaryPart` = `Base` (bois de la caisse), `PivotOffset` réglé pour que le pivot reste au sol, au centre, face avant (serrure) vers −Z.
- `Hinge` : **Attachment** sous `Base`, sur l'axe des charnières (arrière du couvercle, en bas), axes du modèle : `CFrame.Angles(angle, 0, 0)` avec un angle **positif** lève le bord avant (vérifié dans Blender : couvercle ouvert à 105° sur la planche). Aucune autre pièce ne s'appelle `Hinge` ni `Lid` (les ferrures s'appellent `HingeIron` / `HingeSilver`).
- `Lid` : **Model** (pièces `Lid<Clé>`), `PrimaryPart` = pièce principale, pivot **sur la charnière**.
- `Glow` : une MeshPart Neon : le **lit lumineux** dans la caisse (visible couvercle ouvert) et la **fente** de 0,07 stud entre la caisse et le couvercle (« fente lumineuse » de §2, en retrait de 0,05 stud). Au repos : Neon éteint #16171D (invisible couvercle fermé, simple joint sombre) ; `ChestOpening` pose la couleur de la rareté (`setLight`). PointLight `LidLight` (Brightness 0, Range 12, sans ombre) déjà posée.
- `Markers` : `LidHinge` (= charnière), `GlowCenter` (dessus du lit lumineux), `BeamOrigin` (au-dessus du lit, LookVector vers le haut) pour `RarityBeam`.
- Coffre de l'aurore : rubans `LidAurora` (Neon `Aurora` #59E8B5) **allumés au repos** ; teinte animable par le code si voulu (même script que les objets Divins, Art Bible §47.3).

## Checklist d'import (Studio Director, DEC-025, après le « oui » du créateur)

1. Créer `ReplicatedStorage.MET_Assets.Chests` s'il n'existe pas (FinishImport ne crée pas le dossier).
2. Open Cloud `POST /assets/v1/assets` : **un seul envoi par FBX** (type Model, 4 envois), puis `insert_asset` dans `Workspace.MET_ImportStaging`. Aucune image nouvelle (SurfaceAppearance = IDs déjà envoyés).
3. `FinishImport` (contrôle ± 2 %) :
   - `FinishImport { name = "MET_Chest_Pine_A", folder = "Chests", x = 3.52, y = 3.02, z = 2.65, parts = 4 }`
   - `FinishImport { name = "MET_Chest_Alpine_A", folder = "Chests", x = 4.56, y = 3.36, z = 2.86, parts = 6 }`
   - `FinishImport { name = "MET_Chest_Summit_A", folder = "Chests", x = 4.9, y = 3.8, z = 3.5, parts = 6 }`
   - `FinishImport { name = "MET_Chest_Glow_A", folder = "Chests", x = 5.06, y = 4.01, z = 3.47, parts = 6 }`
4. Sélectionner les 4 Models, coller `tools/blender/finish_chests_studio.luau` ; sortie attendue : une ligne `[MET] MET_Chest_<Genre>_A -> <Genre> : n MeshParts, n SurfaceAppearance, couvercle n pièce(s), 1 Part(s) de collision, 3 repères` par coffre, puis `4 modèle(s) finis`.
5. Palette : `Silver`, `NightWood`, `Crystal`, `Aurora` ne sont pas dans la copie Studio d'ApplyPalette : la finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut signaler « clé inconnue », sans conséquence.
6. Contrôle : barre de commande client de OUVERTURE_COFFRE §13 (`O.Play({ kind = "Summit", … })`) pour chaque genre : le coffre sort de la neige face au joueur, la fente prend la couleur, le couvercle bascule vers l'arrière sur sa charnière (pas vers l'avant, pas autour du centre).
7. Captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5), coffre à côté d'un avatar ; image `docs/reports/import-coffres-studio-<date>.jpg`.

## Limites

- Rien n'est importé ni vu dans Studio : orientation de la charnière, sens d'ouverture et rendu Neon / Ice à confirmer au premier essai (point 6 de la checklist).
- `chests_lowq.png` est une **approximation** de la qualité basse (couleurs plates, petite image) faite dans Blender, pas une capture Roblox.
- Le givre du coffre du sommet est en matière `Snow` (opaque) ; la glace du coffre de l'aurore en `Ice` sans transparence (choix sûr en qualité basse).
- Edelweiss et flocons : relief simple (bractées en pyramides), pas de sculpture fine ; la lisibilité de l'edelweiss sombre sur bois sombre dépend de la lumière (vérifier en Studio).
- Aucun son, aucune animation dans le FBX : l'ouverture est jouée par `ChestOpening`.

## Résultat de l'import (2026-12-09, 14:36 à 14:45 UTC, Studio Director, accord du créateur à 14:36 UTC)

Statut : **importé dans Studio** (MET_Sandbox, version **388** du place). Pas encore vérifié en jeu : `ChestOpening.Play` n'est pas encore branché.

| Objet | Asset ID | Modération | Taille après FinishImport | Rangé sous |
|---|---|---|---|---|
| `MET_Chest_Pine_A` | 116258945573141 | Approved | 3,52 × 3,02 × 2,65 | `MET_Assets.Chests.Pine` |
| `MET_Chest_Alpine_A` | 79059559930146 | Approved | 4,56 × 3,36 × 2,86 | `MET_Assets.Chests.Alpine` |
| `MET_Chest_Summit_A` | 112947147984610 | Approved | 4,90 × 3,80 × 3,50 | `MET_Assets.Chests.Summit` |
| `MET_Chest_Glow_A` | 122376023871180 | Approved | 5,06 × 4,01 × 3,47 | `MET_Assets.Chests.Glow` |

- Le dossier `MET_Assets.Chests` a été créé. Les tailles correspondent à la fiche, sans écart, et le nombre de MeshParts est conforme.
- Sortie de la finition :

  | Coffre | MeshParts | SurfaceAppearance | Pièces du couvercle |
  |---|---|---|---|
  | Pine | 4 | 2 | 1 |
  | Alpine | 6 | 3 | 3 |
  | Summit | 6 | 3 | 2 |
  | Glow | 6 | 0 | 2 |

  Chaque coffre a aussi 1 collision et 3 repères, et les 4 sont renommés selon leur genre. Les 5 « clés de palette inconnues » du coffre Glow sont attendues : la table `EXTRA` les pose.
- Contrôle visuel sur des copies, supprimées ensuite :
  - le couvercle `Lid` a été tourné de +105° autour de son pivot, et il bascule bien **vers l'arrière** sur la charnière ;
  - le lit `Glow` prend la couleur de la rareté et se voit couvercle ouvert ;
  - les rubans d'aurore sont allumés au repos.
- Captures : `import-coffres-studio-2026-12-09.jpg` (qualité haute) et `import-coffres-studio-bas-2026-12-09.jpg` (qualité basse). Les 4 coffres restent bien distincts en qualité basse.
- Pas fait : l'essai par `O.Play` (§13 de OUVERTURE_COFFRE), qui attend le branchement de `ChestOpenKind` par le Lead.
