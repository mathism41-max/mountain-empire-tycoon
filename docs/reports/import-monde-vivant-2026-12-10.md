# Fiche d'import : lot Art 2 « monde vivant » (chamois, crête, enfant au forfait), 2026-12-10

Auteur : art-blender-artist. Décisions : DEC-103 (monde vivant), DEC-115 (personnages R15 animés dans Blender), DEC-050 (aucun nom ni logo modélisé), DEC-025 (import après le « oui » du créateur pour ce lot).

**Statut de tout le lot : généré, exporté, FBX relus, KeyframeSequence relus** (Blender 5.3 headless, `rojo build` 7.7.1). **Rien n'est envoyé, importé ni vérifié en jeu.**

## 0. Ce qu'il faut envoyer (Studio Director, après le « oui » du créateur)

| Envoi Open Cloud | Fichier | Type |
|---|---|---|
| Modèle chamois | `assets/models/animals/chamois_live.fbx` | Model |
| Modèle crête | `assets/models/animals/chamois_crest.fbx` | Model |
| Modèle forfait | `assets/models/characters/kid_skipass.fbx` | Model |
| Image du pelage (512²) | `assets/textures/animals/MET_Animal_ChamoisLive_Color.png` | Image |
| Animation broute | `assets/animations/monde_vivant/MET_Anim_ChamoisLive_Graze.rbxm` | Animation |
| Animation alerte | `assets/animations/monde_vivant/MET_Anim_ChamoisLive_Alert.rbxm` | Animation |
| Animation fuite | `assets/animations/monde_vivant/MET_Anim_ChamoisLive_Flee.rbxm` | Animation |
| Animation course de l'enfant | `assets/animations/monde_vivant/Kid_RunEager.rbxm` | Animation |
| Animation « montre son forfait » | `assets/animations/monde_vivant/Kid_ShowPass.rbxm` | Animation |

3 modèles, 1 image, 5 animations. Triangles du lot : 1 043 (chamois) + 1 100 (crête) + 440 (forfait) = **2 583**.

## 1. Chamois `MET_Animal_ChamoisLive`

Chamois des Alpes adulte, taille réelle : 0,75 m au garrot (2,7 studs), 1,15 m du nez à la queue, cornes noires courtes en crochet. Robe brun-roux d'été, raie dorsale sombre, ventre et miroir clairs, bas des pattes noir, masque facial crème à bandes noires de la corne au museau. Low poly lissé (pas de « low poly plat », Art Bible §1), une seule image de couleur peinte par le script, partagée par les 6 pièces (`TextureID`, pas de SurfaceAppearance).

| Élément | Valeur |
|---|---|
| Triangles (FBX relu) | **1 043** (cible 800 à 1 200) |
| MeshParts | **6** : `Body` 225 (tronc, queue), `Neck` 80, `Head` 426 (tête, oreilles, cornes, yeux), `LegsFront` 132 (2 pattes avant), `LegsHind` 84 (2 cuisses et jarrets), `FeetHind` 96 (2 canons et sabots arrière) |
| Noms dans le FBX | `MET_Animal_ChamoisLive_<Pièce>` (renommés `<Pièce>` par la finition : ce sont les noms des Poses) |
| **Size attendue dans Studio** (X × Y × Z) | **1,23 × 4,59 × 4,09 studs** (au repos, cornes comprises) |
| Origine | au sol, au centre de l'emprise ; tête vers +Y Blender = −Z Roblox |
| Image | `MET_Animal_ChamoisLive_Color.png`, 512 × 512, 1 envoi |
| Collisions | aucune (le code teste la distance au joueur) |
| Sources | modélisé par script, aucune ressource extérieure, aucune référence copiée |

```lua
FinishImport({ name = "MET_Animal_ChamoisLive", folder = "Animals", x = 1.23, y = 4.59, z = 4.09, parts = 6 })
```

### 1.1 Rig : pourquoi des pièces rigides et des Motor6D

Choix : **6 MeshParts rigides reliées par 6 Motor6D**, un `AnimationController` + `Animator`, et des animations **KeyframeSequence** (comme les personnages R15 du projet). Pas de Humanoid, pas de maillage skinné. C'est le plus robuste dans Roblox, pour quatre raisons :

1. **Même chaîne que les R15** déjà publiés (Motor6D, Poses nommées comme les pièces, `.model.json` puis `rojo build`). Aucune nouveauté côté code.
2. **Aucun os importé.** Les modèles skinnés du 2026-12-09 ont posé trois pièges : sens de la tête variable selon l'import, `RootPart` de 7 studs qui fausse `FinishImport`, `Animator` absent. Ici le script de finition **mesure** les pièces réellement importées, en déduit les articulations, et corrige lui-même le sens s'il le faut.
3. **Coût PS5 et mobile** : pas de skinning à calculer, 6 MeshParts, une seule image partagée.
4. **Repli sans animation publiée** : le code peut écrire `Motor6D.Transform` lui-même (section 1.4).

Contrepartie assumée : les pattes avant sont d'une pièce (pas de genou). Les deux pattes de chaque paire bougent ensemble : c'est l'allure de **bonds** du chamois en fuite dans la pente.

Articulations (C0 et C1 **sans rotation**, axes du modèle : X droite, Y haut, −Z avant ; studs, depuis le pivot au sol) :

| Motor6D (sous Part1) | Part0 → Part1 | Position au repos |
|---|---|---|
| `RootJoint` | `RootPart` → `Body` | (0 ; 2,303 ; 0,291) |
| `NeckJoint` | `Body` → `Neck` | (0 ; 2,374 ; −0,709) |
| `HeadJoint` | `Neck` → `Head` | (0 ; 3,589 ; −1,280) |
| `FrontJoint` | `Body` → `LegsFront` | (0 ; 2,160 ; −0,637) |
| `HipJoint` | `Body` → `LegsHind` | (0 ; 2,231 ; 1,256) |
| `HockJoint` | `LegsHind` → `FeetHind` | (0 ; 1,017 ; 1,470) |

`RootPart` : Part invisible ancrée, au pivot (sol, centre), `PrimaryPart` du modèle. Les 6 MeshParts ne sont pas ancrées, `Massless`, sans collision, requête ni contact. Les poses : `RootPart` > `Body` > (`Neck` > `Head`, `LegsFront`, `LegsHind` > `FeetHind`).

### 1.2 Les 3 mouvements

| Animation | Fichier | Durée | Boucle | Priorité | Keyframes | `.rbxm` | Marqueurs (KeyframeMarker) |
|---|---|---|---|---|---|---|---|
| `MET_Anim_ChamoisLive_Graze` | `…/MET_Anim_ChamoisLive_Graze.rbxm` | 4,0 s | oui | Idle | 121 | 11 922 o | `Bite` à 0,50 s, 1,20 s, 1,90 s |
| `MET_Anim_ChamoisLive_Alert` | `…/MET_Anim_ChamoisLive_Alert.rbxm` | 3,0 s | oui | Movement | 91 | 12 233 o | `Whistle` à 0,20 s |
| `MET_Anim_ChamoisLive_Flee` | `…/MET_Anim_ChamoisLive_Flee.rbxm` | 0,8 s | oui | Action | 25 | 4 486 o | `HoofHind` à 0,00 s (valeur `Hind`), `HoofFront` à 0,367 s (`Front`) |

- **Broute** : cou baissé, le museau descend à environ 18 cm du sol, devant les pattes avant. Il donne trois coups de dents, la tête tirant un peu de côté, puis mâchonne. Il relève la tête à demi en mâchant (2,5 à 3,75 s) et redescend. Le corps respire. Les sabots restent posés (écart mesuré : 0,8 cm au plus).
- **Alerte** : cou tendu presque à la verticale, tête haute. Le regard pivote d'environ 30° d'un côté, puis de 16° de l'autre, avec deux coups de nez (il flaire). Le poids passe sur l'arrière et la respiration s'accélère. Début égal à fin : boucle propre. Sabots au sol (calcul : 0,5 cm au plus).
- **Fuite au galop avec bonds** : jouée sur place, c'est le code qui avance le modèle. Un cycle dure 0,8 s :
  - poussée des pattes arrière, tendues ;
  - grand bond où le corps monte de 0,47 stud, nez puis croupe ;
  - réception sur les pattes avant ;
  - les pattes arrière se replient sous le corps, et l'animal se cabre légèrement.

  **Vitesse au sol à vitesse 1 : 5,0 m/s = 17,9 studs/s** (sabots en appui sans glisser). Pour une autre vitesse v : `AdjustSpeed(v / 17.9)`.
  - Mesures : sabot arrière en appui exact. Sabot avant en appui : 1,9 cm d'écart au plus.
  - En vol, un sabot peut descendre de **2,3 cm** sous le sol. Ça ne se voit pas dans la neige.
- Relecture de chaque fichier (cinématique Roblox `Part0 * C0 * Transform * C1⁻¹` contre Blender) : écart maximal de **0,00001 stud**. Écart entre la première et la dernière image : 0.

### 1.3 Lecture conseillée (Lead, client seulement)

- **Broute** en boucle, départ à un instant au hasard (`TimePosition`).
- Joueur à moins de 35 studs : **Alerte**, avec un fondu de 0,25 s.
- Joueur à moins de 18 studs, ou qui court : **Fuite**, fondu de 0,1 s.
  - Le modèle avance par `PivotTo`, loin du joueur et vers l'amont.
  - Il disparaît au-delà de 120 studs ; le groupe revient sur la crête au bout de 60 s environ.
- **Monde vivant (DEC-103)** :
  - `HoofHind` et `HoofFront` : petite gerbe de neige de 4 à 6 particules aux sabots, avec le repère `HeadPoint` décalé ou la position de `LegsFront`/`FeetHind`.
  - `Whistle` : sifflement d'alarme du chamois, depuis `Markers.HeadPoint`.
  - `Bite` : petit bruit d'herbe, audible à moins de 25 studs seulement.
- **Réduire les mouvements** : pas de galop. Il reste en Alerte 1 s, puis s'efface en 0,6 s (transparence), et revient plus tard.
- **Budget PS5** :
  - animer seulement à moins de 120 studs (`AnimateStuds` des R15) ;
  - au-delà, pose figée ;
  - 4 chamois et la crête : environ 5 300 triangles, environ 35 instances.

### 1.4 Repli sans animation publiée (mouvement par CFrame)

Le code peut écrire `Motor6D.Transform` à chaque image : rotations en axes du modèle, tangage autour de X (> 0 : le nez ou le sabot monte vers l'avant), puis translation éventuelle du corps. Valeurs de départ, tirées du script :

- **Broute** : `NeckJoint` −111,3°, `HeadJoint` +66,3° (museau à 18 cm du sol). Ajouter au cou ±3° sur 4 s, et à la tête −5° par coup de dents.
- **Alerte** : `NeckJoint` +21°, `HeadJoint` +12°, `RootJoint` +2,5° de tangage. Lacet de la tête ±30°, réparti à 35 % sur le cou et 55 % sur la tête.
- **Fuite** : à éviter en repli. Il faudrait recalculer les appuis : le script le fait dans `Motion.flee`.

### 1.5 Script de finition

`tools/blender/finish_monde_vivant_chamois_studio.luau`. Le lancer sur la sélection, après `FinishImport`. Il fait les opérations suivantes :

- renomme les 6 pièces ;
- mesure l'échelle (hauteur contre 4,59 studs) ;
- vérifie le sens (tête vers −Z du pivot, sinon demi-tour) ;
- recale l'origine sur le centre mesuré du corps ;
- crée `RootPart`, les 6 `Motor6D`, l'`AnimationController` + `Animator` et `Markers.HeadPoint` ;
- pose `TextureID`, à remplir en tête du script après l'envoi de l'image.

Sortie attendue : `[MET] MET_Animal_ChamoisLive : sens juste (tete a -Z) ; echelle 1.000 ; ecart des pieces 0.00x stud ; 6 Motor6D, RootPart, Animator`. Un écart des pièces supérieur à 0,05 stud signale une pièce mal placée : contrôle visuel.

**À contrôler dans Studio** (MET_Sandbox) :

- `Animator:LoadAnimation` des 3 clips, puis `StepAnimations` en Édition ;
- cou qui descend devant les pattes, sabots sur le sol, aucune pièce retournée ;
- captures en qualité haute et basse, éclairage Realistic.

## 2. Crête du groupe `MET_Animal_ChamoisCrest`

Arête rocheuse à facettes de 11 m. La neige est posée en calottes. Il y a 4 replats plats, un par chamois, et des touffes d'herbe sèche devant les brouteurs. Les chamois **ne sont pas dans le modèle** : le code clone `MET_Animal_ChamoisLive` sur chaque repère. Le même maillage sert 4 fois, ce qui économise la PS5.

| Élément | Valeur |
|---|---|
| Triangles (FBX relu) | **1 100** (décor ≤ 2 000) : `_Rock` 770, `_Snow` 240, `_DryGrass` 90 |
| MeshParts | 3 |
| **Size attendue** (X × Y × Z) | **43,41 × 8,71 × 15,36 studs** |
| Matières | `Rock` (#7A7D84, Rock), `Snow` (palette), `DryGrass` (nouvelle clé #A68A55, Grass, couleur posée par la finition) |
| Collisions | aucune. Si le joueur peut y monter, ajouter 3 boîtes (à demander) |

```lua
FinishImport({ name = "MET_Animal_ChamoisCrest", folder = "Animals", x = 43.41, y = 8.71, z = 15.36, parts = 3 })
```

Repères (Attachments sous la Part `Markers`, posés par la finition ; studs, repère du pivot ; cap 0 = −Z) :

| Repère | Position | Cap | Attribut `Anim` | Attribut `Scale` |
|---|---|---|---|---|
| `Chamois1` | (−12,166 ; 7,321 ; −0,318) | 25° | Graze | 1 |
| `Chamois2` | (−4,130 ; 8,643 ; 0,932) | −160° (guetteur, regarde vers l'arrière) | Alert | 1 |
| `Chamois3` | (4,441 ; 7,929 ; −0,853) | 75° | Graze | 1 |
| `Chamois4` | (11,584 ; 6,786 ; 1,111) | −35° | Graze | 0,8 (jeune : `ScaleTo(0.8)`) |

Pose d'un chamois : `clone:PivotTo(markers.CFrame * attachment.CFrame)`. Le pivot du chamois est au sol, sous le centre de l'emprise. La finition vérifie chaque repère par un rayon sur la roche, avant de couper `CanQuery`. Un écart de plus de 0,3 stud signale un miroir ou un quart de tour.

## 3. Enfant visiteur au forfait

### 3.1 L'enfant : gabarit R15, pas un modèle importé

L'enfant est un **personnage R15 du jeu** : gabarit `CharacterRigs`, `Players:CreateHumanoidModelFromDescriptionAsync`, puis `Model:ScaleTo`. Ce n'est pas un FBX. Sur la planche, il arrive à environ 0,7 fois la hauteur de l'avatar de 5 studs (estimé à l'œil, non mesuré). Le Lead peut ajouter cette apparence nommée, sur le modèle de `Child` :

```lua
KidPass = { skin = Color3.fromHex("EAC09E"), jacket = Color3.fromHex("F2701D"), pants = Color3.fromHex("1B2A4E"),
	height = 0.9, width = 0.8, bodyType = 0, proportion = 0, head = 0, torso = 0, leftArm = 0, rightArm = 0,
	leftLeg = 0, rightLeg = 0, shirtId = 0, pantsId = 0, accessories = {}, scale = 0.75 },
```

La veste est orange vif, le pantalon de ski bleu nuit. Pas de bonnet, de casque ni de masque, selon la règle du créateur du 2026-12-10. Une vraie combinaison de ski (Shirt et Pants classiques faits par nous) reste à décider.

### 3.2 Forfait `MET_Prop_SkiPass_A`

Petite carte plastifiée avec cordon :

- carte **blanche vierge** ;
- pochette colorée, recolorable par le code ;
- languette et boucle de cordon rouge avec fermoir.

Le texte est posé par le jeu (SurfaceGui vierge), sans aucun nom ni logo (DEC-050). Le forfait est plus grand qu'un vrai, pour rester lisible dans la main d'un enfant réduit.

| Élément | Valeur |
|---|---|
| Triangles (FBX relu) | **440** : `_White` 60 (carte), `_Accent` 200 (pochette), `_Red` 180 (cordon) |
| MeshParts | 3 |
| **Size attendue** (X × Y × Z) | **1,10 × 1,50 × 0,09 studs** (rig à l'échelle 1 ; carte 0,98 × 0,64) |
| Origine | milieu du bas de la pochette ; face imprimable vers −Z ; le cordon en haut |
| Collisions | aucune |

```lua
FinishImport({ name = "MET_Prop_SkiPass_A", folder = "Characters", x = 1.10, y = 1.50, z = 0.09, parts = 3 })
```

Script de finition : `tools/blender/finish_monde_vivant_kid_studio.luau`. Il fait les opérations suivantes :

- pose les couleurs ;
- coupe les collisions ;
- crée `Markers.Grip` (0 ; 0,1 ; 0) ;
- pose l'attribut `HandOffset` ;
- crée sur la face imprimable (trouvée par le calcul) une `SurfaceGui` `PassGui` vierge, avec deux `TextLabel` vides, `Title` et `Sub`.

**Dans la main** : `pass:PivotTo(RightHand.CFrame * HandOffset)`, avec `HandOffset = CFrame.new(0, -0.02, 0) * CFrame.Angles(math.pi, 0, 0)` pour le rig à l'échelle 1.

- Pour l'enfant réduit : `pass:ScaleTo(s)` et la position de `HandOffset` multipliée par `s`.
- Ensuite : `WeldConstraint` de chaque pièce à la main, `Anchored = false`, `Massless = true`.
- La carte part vers le bout des doigts. Sa face imprimable est tournée vers l'avant quand le bras est levé (clip ShowPass).

### 3.3 Les 2 animations R15

Même chaîne que les clips R15 du projet : rig `r15_rig.py`, outils `r15_anim.py`, export `export_r15_animation.py --out-dir assets/animations/monde_vivant`. Les clips sont dans un script à part : `tools/blender/anim_r15_kid_pass.py`.

| Clip | Fichier | Durée | Boucle | Priorité | Keyframes | `.rbxm` | Aperçu |
|---|---|---|---|---|---|---|---|
| Kid_RunEager | `assets/animations/monde_vivant/Kid_RunEager.rbxm` | 0,533 s (16 images) | oui | Movement | 17 | 6 670 o | `preview/Kid_RunEager.mp4` (3 boucles), `_planche.png` |
| Kid_ShowPass | `assets/animations/monde_vivant/Kid_ShowPass.rbxm` | 2,5 s (75 images) | non | Action | 76 | 40 722 o | `preview/Kid_ShowPass.mp4`, `_planche.png` |

- **Kid_RunEager** : l'enfant court vers le joueur, tout content.
  - Petits pas rapides (cadence d'enfant), gros rebond, buste droit.
  - Tête relevée : il regarde le joueur, plus grand que lui.
  - Bras qui pompent, coudes ouverts ; le bras du forfait monte un peu plus haut devant.
  - Pieds à plat (repos du pied R15 compensé).
  - **Vitesse au sol à vitesse 1 : 5,5 studs/s** pour le rig à l'échelle 1, soit environ 3,7 studs/s pour le gabarit réduit (jambes à 0,675).
  - Relecture : `CHECK fk_reread_max_err=0.00001 studs loop_gap_first_last=0.00000` ; jambe tendue à la poussée (`LEG_IK` 0,033 stud).
- **Kid_ShowPass** : il tend et montre fièrement son forfait.
  - Anticipation : il se ramasse, forfait serré contre la poitrine (0,28 s).
  - Il brandit le forfait devant lui, à hauteur du visage (0,72 s, léger dépassement). La face imprimable est tournée vers le joueur, un peu vers le haut ; le cordon est en l'air.
  - Main gauche sur la hanche, torse bombé, menton levé.
  - Coup d'œil au forfait, puis retour vers le joueur ; deux petits rebonds de fierté ; le forfait frétille (±9°).
  - Pose tenue dès 2,0 s. **Pour tenir : `TimePosition = 2.45` puis `AdjustSpeed(0)`** (comme `Marcel_OfferChest`).
  - Pieds plantés. Relecture : `CHECK fk_reread_max_err=0.00002 studs` ; `ARM_IK` 0,000 ; `LEG_IK` 0,048 stud.
  - Première et dernière image différentes (0,91) : c'est voulu, la pose finale est tenue.
- **Réduire les mouvements** :
  - la course est remplacée par `Walk_R15` ;
  - ShowPass est joué directement à `TimePosition 2.45` avec un fondu de 0,3 s (pas de rebonds).
- **Monde vivant** : petit crissement de neige aux appuis de la course (images 1 et 9, soit 0 et 0,267 s de la boucle). Ce sont des sons du code, l'export R15 partagé ne pose pas de marqueurs.

## 4. Planches de contrôle (avatar de 5 studs)

- Chamois :
  - `assets/models/animals/chamois_live_sheet.png` : avatar de 5 studs ; chamois au repos, broute, alerte, et deux images de fuite ;
  - `chamois_live_closeup.png` : trois-quarts, masque et cornes ;
  - `chamois_live_graze_frames.png`, `chamois_live_alert_frames.png` et `chamois_live_flee_frames.png` : 6 images par mouvement ;
  - `chamois_live_herd.png` : les 4 chamois sur la crête, avec l'avatar.
- Enfant :
  - `assets/models/characters/kid_skipass_sheet.png` : l'enfant (gabarit Child) qui tient son forfait, à côté de l'avatar adulte de 5,1 studs ;
  - `kid_skipass_closeup.png` ;
  - `kid_skipass_preview.png` : le forfait seul.

## 5. Reproduire

```
blender --background --factory-startup --python tools/blender/model_chamois_live.py -- . --render
blender --background --factory-startup --python tools/blender/anim_r15_kid_pass.py -- . Pass
blender --background --factory-startup --python tools/blender/anim_r15_kid_pass.py -- . Run --preview
blender --background --factory-startup --python tools/blender/anim_r15_kid_pass.py -- . ShowPass --preview
blender --background --factory-startup assets/blender/characters/anim_kid_run.blend --python tools/blender/export_r15_animation.py -- . --out-dir assets/animations/monde_vivant
blender --background --factory-startup assets/blender/characters/anim_kid_showpass.blend --python tools/blender/export_r15_animation.py -- . --out-dir assets/animations/monde_vivant
```

## 6. Limites connues

- Rien n'a été vu dans Studio. Le premier import vérifiera :
  - que les `KeyframeMarker` passent bien la publication ;
  - que `Model:ScaleTo` met à l'échelle les translations des animations (chamois jeune à 0,8, enfant à 0,75). Sinon, l'enfant et le jeune chamois rebondissent un peu plus haut que prévu (quelques centièmes de stud).
- Le `HandOffset` du forfait est calé sur la main R15 « bloc ». Avec d'autres pièces de corps, il faut l'ajuster à l'œil en Play.
- Le galop est un bond « cheval à bascule » (pattes rigides) : lisible de loin, il n'a pas la souplesse d'un vrai galop.

## 7. Résultat de l'import (à remplir par le Studio Director)

Envois et Asset IDs, tailles mesurées, sortie des deux scripts de finition, captures haute et basse qualité : à compléter.

## Résultat de l'import (Studio Director, 2026-12-10 soir, accord permanent du créateur « Oui pour animation et l'import dorénavant »)

Statut : **importé dans Studio** (MET_Sandbox, place version 514). Non vérifié en jeu (le comportement n'est pas encore codé).

| Envoi | Asset ID | Modération |
|---|---|---|
| Modèle MET_Animal_ChamoisLive | 92284991492098 | Approved |
| Modèle MET_Animal_ChamoisCrest | 122984090050774 | Approved |
| Modèle MET_Prop_SkiPass_A | 116112963345554 | Approved |
| Image MET_Animal_ChamoisLive_Color | 102930894528500 | Approved (`TEXTURE_ID` rempli dans le script de finition) |
| 5 animations (`assets/animations/monde_vivant/`) | — | **Non envoyées** : ce dossier n'est pas autorisé pour les envois dans les paramètres MCP de Studio. Le créateur doit l'ajouter (Assistant Settings → MCP Permissions). Rien n'a été copié pour contourner. |

- FinishImport : chamois 1,23 × 4,59 × 4,09 (6/6) ; crête 43,39 × 8,71 × 15,36 (3/3) ; forfait 1,10 × 1,50 × 0,09 (3/3). Rangés dans `MET_Assets.Animals` et `MET_Assets.Characters`.
- Finition : chamois « sens juste, échelle 1,000, écart 0,002 stud, 6 Motor6D, RootPart, Animator » ; forfait « face imprimable Back, Grip, HandOffset, PassGui vierge ». Crête : le script signale « REPERES DECALES » (contrôle par rayon peu fiable : il touche toujours le même sommet à Y 508,64) ; la capture montre pourtant les 4 chamois debout sur les sommets de la crête. À revoir par l'Art si le Play montre un chamois dans la roche.
- Capture : `docs/reports/import-monde-vivant-studio-2026-12-10.jpg` (crête, 4 chamois, avatar rouge de 5 studs).
- `MET_ImportStaging` vide ; scripts temporaires supprimés.
- Note pour l'Art : `model_chamois_live.py` régénère encore `TEXTURE_ID = ""` ; reporter l'ID à la prochaine génération.

### Animations publiées (2026-12-10, après autorisation du dossier par le créateur)

| Clip | Asset ID | Modération |
|---|---|---|
| MET_Anim_ChamoisLive_Graze | 116194927942558 | Approved |
| MET_Anim_ChamoisLive_Alert | 100843688701302 | Approved |
| MET_Anim_ChamoisLive_Flee | 89884117351421 | Approved |
| Kid_RunEager | 133277011532571 | Approved |
| Kid_ShowPass | 90268770202066 | Approved |

Branchées dans `Config/Chamois.Clips` et `Config/KidPass.Clips`. Play : `ChamoisFallback = false` (les clips se chargent), l'enfant lève son forfait lisible (`play-enfant-animation-forfait-2026-12-10.jpg`), E ouvre la carte « Forfait journée » (`play-carte-forfait-2026-12-10.jpg`). RunAll 169 specs, 1970/0. Statut : **vérifié en jeu** (Studio).
