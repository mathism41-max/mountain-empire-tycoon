# Fiche d'import : compagnons (lot B de l'échelle des objets de coffre), 2026-12-09

Statut : **généré, exporté, FBX relus** (exécuté localement dans Blender 5.3). **Rien n'est importé** dans Studio. L'envoi des modèles, des images et des animations sur le compte du créateur se fera **seulement après son « oui » pour ce lot** (DEC-025) ; l'agent Art n'importe rien.

Décision : DEC-097 points 15 (étape 2a : un compagnon par rareté, une capacité de plus à chaque rareté) et 20 (capacité pour chaque objet à partir d'Épique). Script : `tools/blender/model_companions.py` ; fichier Blender : `assets/blender/companions/companions.blend` ; finition : `tools/blender/finish_companions_studio.luau`.

Méthode : celle des animaux de décor (Art Bible §57) : lofts d'anneaux, **une MeshPart skinnée** par compagnon avec une image de couleur 512² peinte par le script, squelette simple, animations par images clés, une par FBX. Chouette et chamois reprennent la géométrie de `model_animals.py` à la taille compagnon ; marmotte et renard en reprennent les couleurs mais sont **remodelés à quatre pattes** pour marcher et courir (la marmotte de décor est dressée, le renard assis). Aucune ressource extérieure.

**Leçons du §2 bis appliquées** : tête vers −Z Roblox (+Y Blender), **pas de demi-tour** ; une **pièce fixe `_Anchor`** (boîte invisible au sol, non skinnée) dans chaque FBX pour que le 3D Importer crée la **RootPart** du squelette même sans socle (le renard de décor, seul sans socle, était arrivé sans RootPart et couché) ; pas de `FinishImport` (mesure sur les MeshParts sans `_Anchor`).

**Esprit de l'aurore : le loup plutôt que l'aigle.** Raisons : (1) en petit, la silhouette du loup (oreilles dressées, museau, queue en panache) se lit sous tous les angles, alors que les ailes d'un aigle, une fois translucides, deviennent deux lames fines presque invisibles ; (2) il marche au sol à côté du joueur comme les autres compagnons, dans le champ de la caméra, au lieu de voler au-dessus de l'avatar, hors du cadre ; (3) sa capacité (« emmène jusqu'à un ami ou un objectif ») se lit naturellement : il part devant et ouvre le chemin ; (4) il réutilise le squelette et les animations des quadrupèdes (Idle, Walk, Run, Joy), sans cinquième animation.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Compagnon | Rareté | Capacité (DEC-097) | Size Studio X × Y × Z (studs, sans `_Anchor`) | Triangles / 2 500 | MeshParts / 6 | Os | Influences max |
|---|---|---|---|---|---|---|---|---|
| `MET_Companion_Ptarmigan` | lagopède | Commun | suit et réagit | 0,76 × 1,24 × 1,84 | 884 | 2 | 8 | 2 |
| `MET_Companion_Ermine` | hermine | Commun | suit et réagit | 0,48 × 0,90 × 2,27 | 1680 | 2 | 17 | 3 |
| `MET_Companion_Marmot` | marmotte | Rare | rapporte les boules de neige | 1,00 × 1,03 × 2,49 | 1928 | 2 | 17 | 3 |
| `MET_Companion_Owl` | chouette | Épique | éclaire la nuit | 1,02 × 1,59 × 1,06 | 1390 | 4 | 9 | 2 |
| `MET_Companion_Fox` | renard | Légendaire | flaire les secrets | 0,67 × 1,91 × 4,01 | 1920 | 4 | 18 | 3 |
| `MET_Companion_EmberChamois` | chamois de braise | Mythique | petit élan hors course | 0,82 × 2,84 × 2,51 | 1622 | 3 | 16 | 3 |
| `MET_Companion_AuroraWolf` | esprit de l'aurore (loup) | Divine | emmène jusqu'à un ami ou un objectif | 0,99 × 2,66 × 4,08 | 1812 | 3 | 17 | 3 |

Total : 11236 triangles pour 7 compagnons. Un seul compagnon suit le joueur à la fois. Y = hauteur ; Z = longueur (tête vers −Z). Taille réelle des animaux à la taille compagnon : lagopède alpin en plumage d'hiver : 0,36 m (×1,35) ; hermine en pelage d'hiver : blanche, bout de queue noir (0,55 m avec la queue, ×1,8) ; marmotte des Alpes à quatre pattes, écharpe tricotée rouge (0,75 m avec la queue, ×1,3) ; chouette type harfang avec lanterne de fer forgé (0,58 m, ×0,72) ; renard roux debout, collier d'or et médaille à étoile (1,15 m avec la queue) ; chamois de braise : pelage de charbon veiné de braise, cornes et crinière de braise (×0,62) ; esprit de l'aurore : loup translucide, crinière d'aurore (0,75 m aux oreilles, 1,15 m avec la queue).

## Pièces de chaque compagnon

- `MET_Companion_Ptarmigan` : `MET_Companion_Ptarmigan_Anchor` (12), `MET_Companion_Ptarmigan_Skin` (872). Os : `Root`, `Body`, `Head`, `Tail`, `Wing.L`, `Leg.L`, `Wing.R`, `Leg.R`. Repères (studs, repère du pivot) : `HeadPoint` (0,00 ; 1,11 ; -0,58), `Carry` (0,00 ; 1,04 ; -0,82).
- `MET_Companion_Ermine` : `MET_Companion_Ermine_Anchor` (12), `MET_Companion_Ermine_Skin` (1668). Os : `Root`, `Hips`, `Spine`, `Neck`, `Head`, `Ear.L`, `Ear.R`, `LegF1.L`, `LegF2.L`, `LegF1.R`, `LegF2.R`, `Tail1`, `Tail2`, `LegB1.L`, `LegB2.L`, `LegB1.R`, `LegB2.R`. Repères (studs, repère du pivot) : `HeadPoint` (0,00 ; 0,71 ; -0,72), `Carry` (0,00 ; 0,67 ; -0,99).
- `MET_Companion_Marmot` : `MET_Companion_Marmot_Anchor` (12), `MET_Companion_Marmot_Skin` (1916). Os : `Root`, `Hips`, `Spine`, `Neck`, `Head`, `Ear.L`, `Ear.R`, `LegF1.L`, `LegF2.L`, `LegF1.R`, `LegF2.R`, `Tail1`, `Tail2`, `LegB1.L`, `LegB2.L`, `LegB1.R`, `LegB2.R`. Repères (studs, repère du pivot) : `HeadPoint` (0,00 ; 0,76 ; -0,75), `Carry` (0,00 ; 0,72 ; -1,14).
- `MET_Companion_Owl` : `MET_Companion_Owl_Anchor` (12), `MET_Companion_Owl_Light` (20), `MET_Companion_Owl_Skin` (1146), `MET_Companion_Owl_Iron` (212). Os : `Root`, `Body`, `Head`, `Lid.L`, `Lid.R`, `Wing.L`, `Wing.R`, `Foot.L`, `Foot.R`. Repères (studs, repère du pivot) : `HeadPoint` (0,00 ; 1,29 ; 0,00), `LightPoint` (0,00 ; 0,61 ; -0,53), `Carry` (0,00 ; 1,19 ; -0,31).
- `MET_Companion_Fox` : `MET_Companion_Fox_Anchor` (12), `MET_Companion_Fox_Skin` (1668), `MET_Companion_Fox_Gold` (200), `MET_Companion_Fox_GoldLight` (40). Os : `Root`, `Hips`, `Spine`, `Neck`, `Head`, `Ear.L`, `Ear.R`, `Medal`, `LegF1.L`, `LegF2.L`, `LegF1.R`, `LegF2.R`, `Tail1`, `Tail2`, `LegB1.L`, `LegB2.L`, `LegB1.R`, `LegB2.R`. Repères (studs, repère du pivot) : `HeadPoint` (0,00 ; 1,48 ; -0,99), `Glint` (0,00 ; 1,01 ; -1,00), `Carry` (0,00 ; 1,36 ; -1,55).
- `MET_Companion_EmberChamois` : `MET_Companion_EmberChamois_Anchor` (12), `MET_Companion_EmberChamois_Skin` (1336), `MET_Companion_EmberChamois_Ember` (274). Os : `Root`, `Hips`, `Spine`, `Neck`, `Head`, `Ear.L`, `Ear.R`, `LegF1.L`, `LegF2.L`, `LegF1.R`, `LegF2.R`, `Tail`, `LegB1.L`, `LegB2.L`, `LegB1.R`, `LegB2.R`. Repères (studs, repère du pivot) : `HeadPoint` (0,00 ; 2,22 ; -1,00), `Embers` (0,00 ; 1,78 ; 0,00), `Carry` (0,00 ; 2,01 ; -1,31).
- `MET_Companion_AuroraWolf` : `MET_Companion_AuroraWolf_Anchor` (12), `MET_Companion_AuroraWolf_Skin` (1668), `MET_Companion_AuroraWolf_Aurora` (132). Os : `Root`, `Hips`, `Spine`, `Neck`, `Head`, `Ear.L`, `Ear.R`, `LegF1.L`, `LegF2.L`, `LegF1.R`, `LegF2.R`, `Tail1`, `Tail2`, `LegB1.L`, `LegB2.L`, `LegB1.R`, `LegB2.R`. Repères (studs, repère du pivot) : `HeadPoint` (0,00 ; 2,18 ; -1,29), `Sparkle` (0,00 ; 1,97 ; 0,00), `Carry` (0,00 ; 2,06 ; -1,96).

`Carry` : point où le compagnon tient un objet (bout du museau ou du bec : la marmotte qui rapporte une boule de neige, par exemple). Les repères sont fixes (pose de repos) ; pour un effet qui suit le corps, le code parente l'émetteur directement à l'os indiqué par l'attribut `<Repère>Bone` (un `Bone` est un Attachment).

## Signature de rareté et prestige (Art Bible §55, catégorie « Compagnons »)

| Compagnon | Rareté | S/D/L/P/M/Son | Total | Palier | I | Signature visible sur l'animal |
|---|---|---|---|---|---|---|
| lagopède | Commun | 1/1/0/0/0/0 | 2 | 1–3 | 0 | plumage d'hiver naturel (blanc, rectrices noires, caroncule rouge) |
| hermine | Commun | 1/1/0/0/0/0 | 2 | 1–3 | 0 | pelage d'hiver naturel (blanc, bout de queue noir) |
| marmotte | Rare | 2/2/0/0/0/0 | 4 | 4–6 | 0 | **écharpe tricotée rouge** à rayures crème, nouée, 2 pans (accessoire textile) |
| chouette | Épique | 3/3/2/0/0/0 | 8 | 8–10 | 0 | **lanterne de fer forgé à cœur ambre** pendue au cou, chaînette de fer (fer forgé + lueur chaude) |
| renard | Légendaire | 3/4/3/2/1/0 | 13 | 12–14 | 1 | **collier d'or et médaille à étoile lumineuse** (`GoldLight`) qui se balance ; scintillement `Glint` sur la médaille |
| chamois de braise | Mythique | 3/3/3/3/2/1 | 15 | 15–17 | 1 | **pelage de charbon veiné de braise**, cornes et crinière de braise Neon #E8343F, sabots rougeoyants ; braises (code) |
| esprit de l'aurore (loup) | Divine | 4/4/4/3/3/2 | 20 | 18–22 | 2 | **corps translucide** (verre, transparence 0,35), voiles d'aurore et poussière d'étoiles peints, **crinière `Aurora`** à couleur animée, yeux lumineux |

Ordre tenu : Commun 2 < Rare 4 < Épique 8 < Légendaire 13 < Mythique 15 < Divine 20. **M (mouvement)** ne compte pas la marche des compagnons (usage de base, comme s'asseoir sur un banc) : il note un mouvement **en plus** (médaille qui se balance, braises qui palpitent, couleur de l'aurore qui parcourt la crinière). Épique et en dessous : M = 0, aucune particule (§55.3).

## Animations (une par fichier FBX)

| Animation | Fichier | Durée | Images (relues) | Boucle |
|---|---|---|---|---|
| `MET_Anim_Companion_Ptarmigan_Idle` | `assets/models/companions/anim_ptarmigan_idle.fbx` | 4,00 s (120 images à 30 i/s) | [[2, 122]] | oui |
| `MET_Anim_Companion_Ptarmigan_Walk` | `assets/models/companions/anim_ptarmigan_walk.fbx` | 0,80 s (24 images à 30 i/s) | [[2, 26]] | oui |
| `MET_Anim_Companion_Ptarmigan_Run` | `assets/models/companions/anim_ptarmigan_run.fbx` | 0,40 s (12 images à 30 i/s) | [[2, 14]] | oui |
| `MET_Anim_Companion_Ptarmigan_Joy` | `assets/models/companions/anim_ptarmigan_joy.fbx` | 1,50 s (45 images à 30 i/s) | [[2, 47]] | non (une fois) |
| `MET_Anim_Companion_Ptarmigan_Fly` | `assets/models/companions/anim_ptarmigan_fly.fbx` | 0,53 s (16 images à 30 i/s) | [[2, 18]] | oui |
| `MET_Anim_Companion_Ermine_Idle` | `assets/models/companions/anim_ermine_idle.fbx` | 4,00 s (120 images à 30 i/s) | [[2, 122]] | oui |
| `MET_Anim_Companion_Ermine_Walk` | `assets/models/companions/anim_ermine_walk.fbx` | 0,80 s (24 images à 30 i/s) | [[2, 26]] | oui |
| `MET_Anim_Companion_Ermine_Run` | `assets/models/companions/anim_ermine_run.fbx` | 0,40 s (12 images à 30 i/s) | [[2, 14]] | oui |
| `MET_Anim_Companion_Ermine_Joy` | `assets/models/companions/anim_ermine_joy.fbx` | 1,50 s (45 images à 30 i/s) | [[2, 47]] | non (une fois) |
| `MET_Anim_Companion_Marmot_Idle` | `assets/models/companions/anim_marmot_idle.fbx` | 4,00 s (120 images à 30 i/s) | [[2, 122]] | oui |
| `MET_Anim_Companion_Marmot_Walk` | `assets/models/companions/anim_marmot_walk.fbx` | 0,80 s (24 images à 30 i/s) | [[2, 26]] | oui |
| `MET_Anim_Companion_Marmot_Run` | `assets/models/companions/anim_marmot_run.fbx` | 0,47 s (14 images à 30 i/s) | [[2, 16]] | oui |
| `MET_Anim_Companion_Marmot_Joy` | `assets/models/companions/anim_marmot_joy.fbx` | 1,50 s (45 images à 30 i/s) | [[2, 47]] | non (une fois) |
| `MET_Anim_Companion_Owl_Idle` | `assets/models/companions/anim_owl_idle.fbx` | 4,00 s (120 images à 30 i/s) | [[2, 122]] | oui |
| `MET_Anim_Companion_Owl_Walk` | `assets/models/companions/anim_owl_walk.fbx` | 0,80 s (24 images à 30 i/s) | [[2, 26]] | oui |
| `MET_Anim_Companion_Owl_Run` | `assets/models/companions/anim_owl_run.fbx` | 0,40 s (12 images à 30 i/s) | [[2, 14]] | oui |
| `MET_Anim_Companion_Owl_Joy` | `assets/models/companions/anim_owl_joy.fbx` | 1,50 s (45 images à 30 i/s) | [[2, 47]] | non (une fois) |
| `MET_Anim_Companion_Owl_Fly` | `assets/models/companions/anim_owl_fly.fbx` | 0,53 s (16 images à 30 i/s) | [[2, 18]] | oui |
| `MET_Anim_Companion_Fox_Idle` | `assets/models/companions/anim_fox_idle.fbx` | 4,00 s (120 images à 30 i/s) | [[2, 122]] | oui |
| `MET_Anim_Companion_Fox_Walk` | `assets/models/companions/anim_fox_walk.fbx` | 1,00 s (30 images à 30 i/s) | [[2, 32]] | oui |
| `MET_Anim_Companion_Fox_Run` | `assets/models/companions/anim_fox_run.fbx` | 0,53 s (16 images à 30 i/s) | [[2, 18]] | oui |
| `MET_Anim_Companion_Fox_Joy` | `assets/models/companions/anim_fox_joy.fbx` | 1,50 s (45 images à 30 i/s) | [[2, 47]] | non (une fois) |
| `MET_Anim_Companion_EmberChamois_Idle` | `assets/models/companions/anim_ember_chamois_idle.fbx` | 4,00 s (120 images à 30 i/s) | [[2, 122]] | oui |
| `MET_Anim_Companion_EmberChamois_Walk` | `assets/models/companions/anim_ember_chamois_walk.fbx` | 1,00 s (30 images à 30 i/s) | [[2, 32]] | oui |
| `MET_Anim_Companion_EmberChamois_Run` | `assets/models/companions/anim_ember_chamois_run.fbx` | 0,47 s (14 images à 30 i/s) | [[2, 16]] | oui |
| `MET_Anim_Companion_EmberChamois_Joy` | `assets/models/companions/anim_ember_chamois_joy.fbx` | 1,50 s (45 images à 30 i/s) | [[2, 47]] | non (une fois) |
| `MET_Anim_Companion_AuroraWolf_Idle` | `assets/models/companions/anim_aurora_wolf_idle.fbx` | 4,00 s (120 images à 30 i/s) | [[2, 122]] | oui |
| `MET_Anim_Companion_AuroraWolf_Walk` | `assets/models/companions/anim_aurora_wolf_walk.fbx` | 1,00 s (30 images à 30 i/s) | [[2, 32]] | oui |
| `MET_Anim_Companion_AuroraWolf_Run` | `assets/models/companions/anim_aurora_wolf_run.fbx` | 0,53 s (16 images à 30 i/s) | [[2, 18]] | oui |
| `MET_Anim_Companion_AuroraWolf_Joy` | `assets/models/companions/anim_aurora_wolf_joy.fbx` | 1,50 s (45 images à 30 i/s) | [[2, 47]] | non (une fois) |

- `Idle` : respiration, tête qui regarde à droite puis à gauche, oreilles, queue (chouette : clignement).
- `Walk` : pas en séquence latérale (oiseaux : dandinement, pattes alternées) ; `Run` : galop (renard, loup, chamois) ou bonds (hermine, marmotte ; oiseaux : petits bonds ailes entrouvertes).
- `Joy` : deux bonds sur place, queue qui fouette, tête levée (oiseaux : en battant des ailes). Priorité Action, une fois.
- `Fly` (lagopède, chouette) : vol battu en boucle, pattes repliées ; **aucun déplacement dans l'animation** : le code porte l'oiseau en l'air (hauteur et trajectoire).
- Rotations d'os seulement, plus la hauteur de `Root` (rebond, bonds) : pas d'échelle animée. Vitesse de lecture de `Walk` et `Run` à régler par le code sur la vitesse réelle du compagnon.

## Procédure d'import (Studio Director, après le « oui » du créateur)

1. Envoyer les 7 images `assets/textures/companions/MET_Companion_*_Color.png` (type Image) et noter les IDs dans la table `TEXTURES` de `finish_companions_studio.luau`.
2. Envoyer les 7 modèles `assets/models/companions/<clé>.fbx` (type Model, un envoi chacun), insérer dans `MET_ImportStaging`. **Pas de `FinishImport`** : `ScaleTo(1 / 0,28)` si le modèle arrive à 1 m = 1 stud, contrôle de la taille sur les MeshParts **sans** `_Anchor` (tableau ci-dessus, ± 2 %). **Pas de demi-tour** : contrôle visuel, tête vers −Z. Vérifier qu'une RootPart existe ; sinon, translation seule puis rotation autour d'un point choisi (§2 bis).
3. Envoyer les 30 animations `anim_<clé>_<action>.fbx` (type **Animation**, directement par Open Cloud), coller les IDs dans la table `ANIMS`, puis sélectionner les modèles et coller le script : sortie `[MET] <nom> : n os, n animations, texture=true` par modèle.
4. Contrôle des animations en Édition : `KeyframeSequenceProvider:GetKeyframeSequenceAsync` (noms des Poses = noms des os), `Animator:LoadAnimation` + `Animator:StepAnimations` (`Length > 0`).
5. Rangement : `ReplicatedStorage.MET_Assets.Companions.<Modèle>`. Captures en qualité haute et basse, éclairage Realistic, à côté d'un avatar (`adaptations-roblox-realisme` §5).

## À vérifier à l'import (non vérifié ici)

- **Plusieurs MeshParts skinnées sur un même squelette** (marmotte non concernée ; chouette : lanterne ; renard : collier et médaille ; chamois : braise ; loup : crinière) : première fois dans le projet (les animaux de décor n'avaient qu'une MeshPart skinnée). À vérifier sur le renard avant les autres. Repli : coller l'accessoire à l'os par une `RigidConstraint` (pièces rigides) dans la finition.
- La RootPart créée grâce à `_Anchor` (comportement constaté avec les socles des animaux de décor, pas encore avec une boîte seule).
- Le loup en `Glass` transparent sur un maillage skinné texturé : rendu en qualité basse (le verre devient opaque et plat) ; repli : `SmoothPlastic`, transparence 0,25 et crinière Neon.

## Pour le Lead et ui-ux (rien de codé ici)

- Suivi : un seul compagnon actif, à 4 à 6 studs derrière l'avatar, sur le côté ; les oiseaux peuvent voler (`Fly`) à hauteur d'épaule. Aucune collision (tout est sans collision), ancré et déplacé par `PivotTo`, ou désancré avec `AlignPosition` / `AlignOrientation` sur la RootPart.
- Effets proposés (budget §55.3) : `Glint` sur la médaille du renard (os `Medal`) ; braises (20 particules au plus) sur le chamois (os `Spine`) ; poussière de cristal sur le loup (os `Spine`) et couleur de la pièce `_Aurora` qui parcourt les 7 clés (§47.2). La lanterne de la chouette (« éclaire la nuit ») : **aucune PointLight n'est posée par l'Art** (DEC-082) ; une lumière pour le seul compagnon du joueur est une décision du Lead (repère `LightPoint`, os `Body`).
- Capacités (DEC-097 points 14, 15, 20) : hors course seulement, jamais d'effet sur l'argent, la recette, la réputation ni l'XP.

## Planches

- `assets/models/companions/companions_sheet.png`
- `assets/models/companions/companions_closeups.png`
- `assets/models/companions/companions_poses.png`

## Limites

- Rien d'importé, aucune capture Studio ; animations vérifiées seulement dans Blender (poses clés sur `companions_poses.png`).
- Pelage et plumage peints (image 512², bruit de poil) ; pas de poils en géométrie, pas de carte de normales (budget PS5).
- Ailes des oiseaux : une seule pièce rigide par aile (pas de plumes séparées) ; ouvertes en vol, elles restent courtes (style réaliste stylisé). Le contact des pattes avec le sol est approché (pas de cinématique inverse).
- Aucun son (à proposer par ui-ux et le son : cri bref à la joie, battements d'ailes, crépitement du chamois, carillon de l'aurore, §55.6).

## Résultat de l'import (Studio Director, 2026-12-09, « oui » du créateur à 13:16 UTC)

Statut : **importé dans Studio** (MET_Sandbox, version 378). Pas encore « vérifié en jeu » : aucun code ne fait encore suivre un compagnon.

| Modèle | Asset ID (Model) | Image (couleur) | Size de la peau mesurée (studs) |
|---|---|---|---|
| `MET_Companion_Ptarmigan` | 129540553632028 | 138363524342907 | 0,76 × 1,24 × 1,84 |
| `MET_Companion_Ermine` | 108589198820414 | 137217910229000 | 0,48 × 0,90 × 2,27 |
| `MET_Companion_Marmot` | 92289457378510 | 108231294368099 | 1,00 × 1,03 × 2,49 |
| `MET_Companion_Owl` | 77733055599870 | 73531355357920 | 1,02 × 1,59 × 0,83 (peau seule ; 1,06 avec la lanterne) |
| `MET_Companion_Fox` | 110537825643027 | 91642236982063 | 0,67 × 1,91 × 4,01 |
| `MET_Companion_EmberChamois` | 97461763846519 | 123533878315572 | 0,82 × 2,64 × 2,51 (peau seule ; 2,84 avec les cornes) |
| `MET_Companion_AuroraWolf` | 105854064179867 | 128720340775154 | 0,99 × 2,66 × 4,08 |

Animations (type Animation, toutes « Approved ») :

| Compagnon | Idle | Walk | Run | Joy | Fly |
|---|---|---|---|---|---|
| Ptarmigan | 129229902986189 | 107752000494222 | 139933965394612 | 113457931251891 | 86779919802678 |
| Ermine | 125926206515906 | 120229116976511 | 122483971977452 | 134322696555952 | – |
| Marmot | 108241007052258 | 72943342866192 | 71462491288233 | 114864375550525 | – |
| Owl | 78647987650030 | 105993403300818 | 96245721416669 | 116157224202526 | 122816511707153 |
| Fox | 137142660727755 | 109408415651927 | 83473777620088 | 96581483543668 | – |
| EmberChamois | 80584110087215 | 99596021026468 | 81380848083655 | 106392238716668 | – |
| AuroraWolf | 104691026750483 | 87404360763850 | 138389848838539 | 133863661148133 | – |

Constats :
- **Échelle** : arrivés à 1 m = 1 stud, `ScaleTo(1/0,28)` ; tailles conformes au tableau (écart < 1 %).
- **RootPart** : créée par l'importeur pour les 7 (la boîte `_Anchor` seule suffit).
- **Plusieurs MeshParts sur un squelette** : vérifié sur le renard (animation Run et Joy, capture `import-compagnons-renard-squelette-2026-12-09.jpg`) : le collier et la médaille suivent le cou. Aucun repli nécessaire.
- **Orientation, écart à la fiche** : les 7 arrivent **tête vers +Z** (et non −Z). Correction dans la finition : demi-tour de toutes les pièces, puis `RootPart.PivotOffset = CFrame.Angles(0, π, 0)` pour que le pivot du modèle regarde la tête (`GetPivot().LookVector` = avant du compagnon) ; attribut `MET_FacadeFix = "180"`. Les repères `Markers` sont posés après, sur ce pivot. À corriger dans `model_companions.py` pour un prochain lot (Art).
- **Animator absent** : l'importeur crée un `AnimationController` sans `Animator`, et la finition ne l'ajoutait pas. Ajouté à la main sur les 7 (et le chien de traîneau). À corriger dans les scripts de finition (Art).
- Sortie de la finition : `[MET] <nom> : n os, n animations, texture=true` pour les 7, `compagnons finis : 7`.
- Loup en `Glass` 0,35 : reste lisible en qualité basse (capture `import-compagnons-studio-basse-2026-12-09.jpg`), pas de repli.
- Rangement : `ReplicatedStorage.MET_Assets.Companions`. `MET_ImportStaging` vide. Captures : `import-compagnons-studio-2026-12-09.jpg` (haute), `import-compagnons-studio-basse-2026-12-09.jpg` (basse).

### Corrections des générateurs (Art, 2026-12-09, après l'import ; rien n'a été réexporté)

- Cause étudiée sur les FBX du dépôt (dump des nœuds par `io_scene_fbx.parse_fbx`) : réglages d'axes **identiques** pour les animaux de décor, les compagnons et le chien (GlobalSettings Y haut, nœuds racines à −90° en X, mêmes poses de liaison). Deux différences seulement : (a) le **premier nœud racine** du fichier (ordre alphabétique) est `_Rig` chez les animaux à socle (`Rig` < `Skin` < `Socle`), mais une **pièce fixe `_Anchor`** chez les compagnons et le chien, comme chez les bâtiments, qui arrivent tous avec un demi-tour ; (b) l'os `Root` est décalé en hauteur chez les animaux à socle. Hypothèse la plus probable : (a). **Non prouvée** (aucun banc d'import fait par l'Art).
- Correction qui ne dépend pas de cette hypothèse : `finish_companions_studio.luau` (régénéré par `model_companions.py`, fonctions communes dans `tools/blender/rig_finish.py`) **mesure** le sens sur un os de repère (table `FRONT` : l'os le plus loin du centre, souvent la queue, avec son Z attendu) et fait le demi-tour seulement s'il est inversé ; puis pivot au sol au milieu du corps (`LookVector` = avant), `MET_FacadeFix = "180"`, repères posés sur ce pivot. Sortie : `[MET] <nom> : … sens : <sens juste | demi-tour fait | demi-tour déjà fait>`.
- L'`Animator` est ajouté même quand l'`AnimationController` existe déjà.
- Relancer ce script sur les 7 compagnons déjà finis est sans risque pour le sens (`MET_FacadeFix` déjà posé) ; il replace seulement le pivot au sol, au milieu du corps.
