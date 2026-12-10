# Import — Collection v7, lot M2 : boussole, 2 lance-boules, motoneige de l'aurore — 2026-12-10

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Studio Director, 2026-12-10 (agent Art permanent, DEC-088, demande du créateur) : lot M2 = `GadgetCompass`, `LauncherEmber`, `LauncherAurora`, `SnowmobileAurora`, même méthode et mêmes contrôles que le lot M1. Travail préparatoire : **aucun envoi Open Cloud, aucune insertion Studio**.

**Méthode des kits (DEC-084) : 3 FBX pour 4 objets.**
- `MET_Collection_LauncherMythKit` : **kit d'ornements**. Les 2 lance-boules sont des **variantes du kit du lot 3** (`MET_Collection_LauncherKit`, même corps, mêmes MeshId : la note du lot 3 le prévoyait) ; la finition clone le kit du lot 3, le recolore et y ajoute le groupe d'ornements `Ember` ou `Aurora` de ce kit. **Le lot 3 doit être importé et fini avant** (le kit M2 est rangé dans le même dossier `MET_Assets.Collection`).
- `MET_Collection_GadgetCompass` : objet complet (nouveau maillage).
- `MET_Collection_SnowmobileAurora` : **habillage** de `MET_Vehicle_Snowmobile` (déjà importé, v370 ; attribut `OverlayOf`, même pivot). Le corps de la motoneige garde son maillage : sa recoloration est une **proposition** pour `Config/Snowmobile.Skins.SnowmobileAurora` (fichier du Lead).

Budgets : ≤ 2 000 triangles par objet affiché (variantes : corps du lot 3 + ornements), une matière par MeshPart. Signatures (Art Bible §55.2, §55.3, §47.3) : **Mythique** = laque rouge brillante et liseré Neon `Ember` #E8343F, repères de braises ; **Divin** = **une seule pièce `_Aurora`** (couleur animée par le code sur les 7 clés de l'arc-en-ciel doré), nacre crème, or et cristal, repères `Glint` et poussière de cristal. Aucune PointLight, aucun texte ni logo, aucune image nouvelle.

**Cartes 512 × 512** (fond transparent, cadrage 3/4) : `assets/icons/collection/<Id>.png` pour les 4 objets, rendues **composées** comme la finition les assemble (lance-boules : corps du lot 3 recoloré + ornements ; motoneige : corps recoloré selon la proposition + habillage).

## Fichiers

- Script : `tools/blender/model_collection_lotM2.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_collection_lotM2.py -- . [--no-render]`
- Source : `assets/blender/collection/collection_lotM2.blend`
- Export : `assets/models/collection/launchermythkit.fbx` (78 Ko) → `MET_Collection_LauncherMythKit`
- Export : `assets/models/collection/gadgetcompass.fbx` (57 Ko) → `MET_Collection_GadgetCompass`
- Export : `assets/models/collection/snowmobileaurora.fbx` (47 Ko) → `MET_Collection_SnowmobileAurora`
- Image de contrôle : `assets/models/collection/collection_lotM2_sheet.png`
- Image de contrôle : `assets/models/collection/collection_lotM2_porte.png`
- Image de contrôle : `assets/icons/collection/LauncherEmber.png`
- Image de contrôle : `assets/icons/collection/LauncherAurora.png`
- Image de contrôle : `assets/icons/collection/GadgetCompass.png`
- Image de contrôle : `assets/icons/collection/SnowmobileAurora.png`
- Finition Studio : `tools/blender/finish_collection_lotM2_studio.luau` (généré, non exécuté)

## `MET_Collection_LauncherMythKit`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1204** (budget 1600) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **1,53 × 1,88 × 4,12 studs** (0,43 × 0,53 × 1,15 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_LauncherMythKit_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_LauncherMythKit_Aurora_Aurora` | 196 | Neon | #59E8B5 | — |
| `MET_Collection_LauncherMythKit_Aurora_Crystal` | 96 | Ice | #BFE9FF | — |
| `MET_Collection_LauncherMythKit_Aurora_Gold` | 408 | Metal | #E2B03C | — |
| `MET_Collection_LauncherMythKit_Ember_Ember` | 184 | Neon | #E8343F | — |
| `MET_Collection_LauncherMythKit_Ember_LacquerRed` | 312 | SmoothPlastic | #A3161F | — |

Pièces nommées pour le code :
- **Kit d'ornements, pas un objet de la collection** (attribut `CollectionKit`) : la finition en tire `LauncherEmber` et `LauncherAurora` en clonant `MET_Collection_LauncherKit` (lot 3, **mêmes MeshId**, aucun nouvel envoi du corps), puis en y ajoutant le groupe d'ornements de la variante (mêmes MeshId que ce kit).
- Même pivot que le kit du lot 3 : boîte `_Anchor` symétrique autour du pivot (X ± 0,77, Y ± 2,06, Z 0 à 1,88 studs Blender), ornements posés dans le repère du script du lot 3 (canon selon +Y, axe à 1,05 stud).
- Groupe `Ember` (LauncherEmber, Mythique) : **couronne de 6 flammes** de laque rouge (`LacquerRed`) torsadées à la bouche, 6 langues intérieures de braise (`Ember`, Neon), **crête de 3 ailerons en flamme** sur le canon et un panache sur la crosse (`LacquerRed`), **liseré de braise** de chaque côté du canon (`Ember`).
- Groupe `Aurora` (LauncherAurora, Divin) : **ailes de cristal** (2 × 6 plumes, `Crystal`, Transparency 0,25) nées des médaillons, **auréole d'or** au-dessus du boîtier, **soleil d'or** à 8 rayons autour du tromblon (`Gold`) ; **une seule pièce `_Aurora`** : ruban en spirale (2 tours) autour du canon.
- Repères des variantes (Parts séparées posées par la finition) : `Embers` (`Ember_1` bouche, `Ember_2` crête) ; `Glint` (`Glint` auréole, `Glint_2` soleil) et `Dust` (`Dust_L`, `Dust_R` bouts d'ailes).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionKit` = true.

## `MET_Collection_GadgetCompass`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **928** (budget 1200) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **1,18 × 1,28 × 1,93 studs** (0,33 × 0,36 × 0,54 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_GadgetCompass_Ember` | 130 | Neon | #E8343F | — |
| `MET_Collection_GadgetCompass_Gold` | 380 | Metal | #E2B03C | — |
| `MET_Collection_GadgetCompass_LacquerRed` | 350 | SmoothPlastic | #A3161F | — |
| `MET_Collection_GadgetCompass_Needle_Ember` | 8 | Neon | #E8343F | — |
| `MET_Collection_GadgetCompass_Obsidian` | 60 | SmoothPlastic | #1A1617 | — |

Pièces nommées pour le code :
- Boussole de savonnette de 1,1 stud : **boîtier et couvercle de laque rouge brillante** (`LacquerRed`), couvercle **ouvert à 105°** (intérieur tourné vers l'avant), **lunette, charnière, bélière et rose des vents à 8 branches d'or** (`Gold`), cadran d'**obsidienne** (`Obsidian`).
- Signature Mythique : **liseré de braise** autour du flanc et **flamme de braise** incrustée dans le couvercle (`Ember`, Neon) ; braises aux repères `Ember_1` et `Ember_2` (Part séparée `Embers`).
- Groupe `Needle` : **aiguille de braise** (`Ember`, Neon), pièce séparée ; le code la tourne autour de l'axe vertical du repère `NeedlePivot` vers la cible (capacité `Compass`, 3 cibles).
- Repères : `Grip` (dessous du boîtier, regard vers la bélière) = main droite (`RightGripAttachment`, comme la baguette du lot M1) ; `NeedlePivot`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,00 ; 0,02 ; -0,07) | LookVector (0 ; 0 ; -1) |
| `NeedlePivot` | (0,00 ; 0,34 ; -0,07) | LookVector (0 ; 0 ; -1) |
| `Ember_1` | (0,00 ; 0,57 ; -0,17) | — |
| `Ember_2` | (0,00 ; 0,82 ; 0,67) | — |

Repères `Ember_1`, `Ember_2` : sous une Part invisible **séparée** `Embers` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HoldAttach` = "RightGripAttachment", `CollectionId` = "GadgetCompass", `Rarity` = "Mythic", `SlotType` = "Instant".

## `MET_Collection_SnowmobileAurora`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **724** (budget 900) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **4,52 × 4,54 × 12,20 studs** (1,27 × 1,27 × 3,42 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_SnowmobileAurora_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_SnowmobileAurora_Aurora` | 248 | Neon | #59E8B5 | — |
| `MET_Collection_SnowmobileAurora_Crystal` | 88 | Ice | #BFE9FF | — |
| `MET_Collection_SnowmobileAurora_Gold` | 380 | Metal | #E2B03C | — |

Pièces nommées pour le code :
- **Habillage** de `MET_Vehicle_Snowmobile` (attribut `OverlayOf`) : même boîte `_Anchor` que la motoneige (X ± 2,26, Y ± 6,10, Z 0 à 4,54 studs Blender) donc **même pivot** ; le code soude ses pièces sur la motoneige (même CFrame de pivot) et recolore le corps (couleurs proposées dans la section « Recoloration du corps »).
- **Une seule pièce `_Aurora`** : 2 rubans qui ondulent le long des flancs, de la calandre au repose-pied, et se relèvent en virgule à l'arrière. **Ailes de cristal** (2 × 5 plumes, `Crystal`, Transparency 0,25) nées du haut des bandes latérales, vers l'arrière, hors des mains du pilote.
- **Or** (`Gold`) : arête du capot, **soleil à 8 rayons** sur la calandre (cœur de cristal), embouts des spatules et du guidon, rotules des ailes. Aucun texte ni logo.
- Repères (Parts séparées) : `Glint` (soleil de la calandre) ; `Dust` (`Dust_L`, `Dust_R` bouts d'ailes) ; `Trails` (`Trail_L`, `Trail_R` : poussière de cristal derrière la chenille en roulant).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Glint` | (0,00 ; 1,33 ; -5,05) | — |
| `Dust_L` | (-2,20 ; 2,80 ; -1,00) | — |
| `Dust_R` | (2,20 ; 2,80 ; -1,00) | — |
| `Trail_L` | (-0,60 ; 0,60 ; 5,90) | — |
| `Trail_R` | (0,60 ; 0,60 ; 5,90) | — |

Repères `Glint` : sous une Part invisible **séparée** `Glint` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Repères `Dust_L`, `Dust_R` : sous une Part invisible **séparée** `Dust` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Repères `Trail_L`, `Trail_R` : sous une Part invisible **séparée** `Trails` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Vehicle_Snowmobile", `CollectionId` = "SnowmobileAurora", `Rarity` = "Divine", `SlotType` = "Ride".

## Synthèse (mesurée sur les FBX relus)

| Objet | Id | Rareté | Emplacement | FBX | Size Studio X × Y × Z (studs) | Triangles affichés / budget | MeshParts affichées | Prestige proposé (S/D/L/P/M/Son) |
|---|---|---|---|---|---|---|---|---|
| `MET_Collection_LauncherEmber` | `LauncherEmber` | Mythic | `Hold` | launcherkit (lot 3) + launchermythkit | dans la boîte du kit d'ornements (1,53 × 1,88 × 4,12) | 1772 / 2000 (1276 + 496) | 6 (4 + 2) | 3/4/3/3/2/1 = 16 |
| `MET_Collection_LauncherAurora` | `LauncherAurora` | Divine | `Hold` | launcherkit (lot 3) + launchermythkit | dans la boîte du kit d'ornements (1,53 × 1,88 × 4,12) | 1976 / 2000 (1276 + 700) | 7 (4 + 3) | 3/4/4/3/3/2 = 19 |
| `MET_Collection_GadgetCompass` | `GadgetCompass` | Mythic | `Instant` | gadgetcompass.fbx | 1,18 × 1,28 × 1,93 | 928 / 1200 | 5 | 3/3/3/3/2/1 = 15 |
| `MET_Collection_SnowmobileAurora` | `SnowmobileAurora` | Divine | `Ride` | snowmobile (v370) + snowmobileaurora.fbx | 4,52 × 4,54 × 12,20 | 1984 (1268 + 716 ; habillage 716 / 900) | 6 + 3 | 4/4/4/3/3/2 = 20 |

Kit d'ornements `MET_Collection_LauncherMythKit` : 1204 triangles, 6 MeshParts (dont `_Anchor`), Size 1,53 × 1,88 × 4,12 studs ; il reste dans `MET_Assets.Collection` comme source (attribut `CollectionKit`, sans `CollectionId`).

Les lance-boules ont **6 ou 7 MeshParts** affichées (corps du lot 3 en 4 pièces + 2 ou 3 ornements) : au-dessus de la limite de 5 des monuments, mais **aucun maillage unique en plus** pour le corps (mêmes MeshId que `LauncherPine`, `LauncherGold`, `LtdNoelLauncher`). Paliers (§55.2) : Mythique 15 à 17, Divin 18 à 22 ; notes proposées par l'Art (P, M et Son supposent les particules, mouvements et sons proposés : rien n'est codé).

## Clés et matières

Clés du lot (couleur et matière posées par la finition, table `EXTRA`, ou par la table des variantes) :

| Clé | Couleur | Matière | Usage |
|---|---|---|---|
| `Ember` | #E8343F | Neon | braise Mythique : lisere Neon rouge brillant (Art Bible §55.2) |
| `Fire` | #FF8A3A | Neon | coeur de braise (reprise du lot M1) : pierres du lance-boules de braise |
| `LacquerRed` | #A3161F | SmoothPlastic | laque rouge brillante (Mythique) : flammes, boitier de la boussole |
| `Obsidian` | #1A1617 | SmoothPlastic | obsidienne brillante : corps du lance-boules de braise, cadran |
| `Pearl` | #F4EEDD | SmoothPlastic | nacre creme lumineuse (Divin, §47.3) : corps du lance-boules de l'aurore |
| `Gold` | #E2B03C | Metal | or (reprise des lots K, 2, 3 et M1) |
| `GoldDark` | #B8862B | Metal | or sombre (reprise du lot 3) : mecanique du lance-boules de l'aurore |
| `Crystal` | #BFE9FF | Ice | cristal de glace (reprise) : Transparency 0,25 |
| `Aurora` | #59E8B5 | Neon | piece de l'aurore (Divin) : couleur animee par le code, 7 cles §47.2 |

Recolorations des variantes (clé du kit du lot 3 → clé de la variante) :

| Variante | Pine | Forged | Iron | GemViolet |
|---|---|---|---|---|
| `LauncherEmber` | `Obsidian` | `Ember` | inchangé | `Fire` |
| `LauncherAurora` | `Pearl` | `Gold` | `GoldDark` | `Crystal` |

## Recoloration du corps de la motoneige (proposition)

Le corps de la motoneige n'est pas remodelé : le code le recolore quand l'habillage est porté (`Config/Snowmobile.Skins.SnowmobileAurora`, fichier du **Lead** ; couleurs actuelles provisoires). Proposition de l'Art (crème lumineuse, or, nuit, comme la planche des Divins §47.3), utilisée pour la carte et la planche :

| Pièce de `MET_Vehicle_Snowmobile` | Couleur | Matière |
|---|---|---|
| `_Red` | #F4EEDD | SmoothPlastic |
| `_Steel` | #E2B03C | Metal |
| `_Iron` | #1B2A4E | SmoothPlastic |
| `_Light` | #B5E8CF | Neon |

Pièces `_Rubber` (chenille, selle) et `_Glass` (pare-brise) inchangées. Soudure proposée (Lead) : cloner les MeshParts de `MET_Collection_SnowmobileAurora` (sans `_Anchor`), `CFrame = pivotMotoneige * pivotHabillage:ToObjectSpace(part.CFrame)`, `WeldConstraint` sur la pièce principale, `Massless = true`, `CanCollide/CanQuery/CanTouch = false` (la collision reste celle de la motoneige).

## Mouvements

Mouvements et effets proposés (script client commun, §55.3 ; rien n'est codé) :

| Objet | Pièce ou groupe | Mouvement ou effet | Repère |
|---|---|---|---|
| `LauncherEmber` | — | braises à la bouche à chaque tir, petite fumée rouge | `Ember_1`, `Ember_2` |
| `LauncherAurora` | `_Aurora` | couleur sur les 7 clés ; poussière de cristal au tir | `Glint`, `Dust_L`, `Dust_R` |
| `GadgetCompass` | `Needle` | l'aiguille tourne vers la cible (amortie, 0,3 s) ; braises à l'ouverture | `NeedlePivot`, `Ember_1` |
| `SnowmobileAurora` | `_Aurora` | couleur sur les 7 clés ; poussière de cristal derrière la chenille en roulant | `Trail_L`, `Trail_R` |

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Collection`) :
   - `FinishImport { name = "MET_Collection_LauncherMythKit", folder = "Collection", x = 1.53, y = 1.88, z = 4.12, parts = 6 }`
   - `FinishImport { name = "MET_Collection_GadgetCompass", folder = "Collection", x = 1.18, y = 1.28, z = 1.93, parts = 5 }`
   - `FinishImport { name = "MET_Collection_SnowmobileAurora", folder = "Collection", x = 4.52, y = 4.54, z = 12.2, parts = 4 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_collection_lotM2_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Ember`, `Fire`, `LacquerRed`, `Obsidian`, `Pearl`, `Gold`, `GoldDark`, `Crystal`, `Aurora` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; aucune capture Studio (qualité haute et basse, éclairage Realistic, à faire à l'import, DEC-025). Statut : **exécuté localement** (généré, exporté, FBX relus, planches et cartes rendues dans Blender). Aucun envoi Open Cloud.
- **Dépendance au lot 3** : `LauncherEmber` et `LauncherAurora` n'existent qu'après l'import et la finition du lot 3 (`MET_Collection_LauncherKit`, pas encore importé au 2026-12-10). Sans lui, la finition M2 avertit et ne crée pas les variantes (le kit d'ornements reste importé seul).
- **Bloc des variantes non exécuté dans Studio** : à contrôler à l'import (2 modèles, ornements en place sur le corps, aucune pièce `Noel`).
- **Motoneige** : l'habillage n'est visible que si le Lead le soude sur la motoneige (code à écrire) ; les couleurs du corps sont une proposition (la table actuelle du Lead est turquoise et violette). Les ailes dépassent la largeur de la motoneige (X ± 2,26 au lieu de ± 1,98 studs) : la boîte `_Anchor` de l'habillage est élargie symétriquement, le pivot ne bouge pas ; la collision reste celle de la motoneige.
- **Boussole** : l'aiguille est une pièce séparée (groupe `Needle`) pour que le code la tourne ; sans code, elle pointe vers l'avant.
- **Pièce `_Aurora`** : couleur par défaut #59E8B5 tant que le script commun des Divins n'existe pas ; les cartes montrent l'arc-en-ciel doré (rendu Blender).
- **Cartes** : rendus Blender (Eevee, fond transparent, 512 × 512), pas des captures Studio. Aucune image n'est envoyée.
