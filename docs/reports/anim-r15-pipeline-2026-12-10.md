# Chaîne d'animation R15 : Blender vers Roblox (DEC-115), 2026-12-10

Auteur : art-blender-artist. Ce qui est prouvé : les fichiers sont **générés** et **exécutés localement** (Blender 5.3 et Rojo 7.7.1).
Ce qui reste à faire : rien n'est encore **importé dans Studio** ni **vérifié en jeu**. C'est l'étape du Studio Director (section 6).

## 1. Ce qui est livré

| Élément | Fichier |
|---|---|
| Rig R15 (16 os aux noms exacts des pièces, 15 pièces + HumanoidRootPart, blocs de lecture) | `assets/blender/characters/r15_rig.blend`, construit par `tools/blender/r15_rig.py` |
| Valeurs du rig (tailles, C0 / C1, `measured: false`) | `assets/blender/characters/r15_rig_values.json` |
| Outils communs (IK, IK analytique des jambes, scène neutre, MP4, planche) | `tools/blender/r15_anim.py` |
| Exporteur maison : action Blender vers KeyframeSequence `.model.json`, puis `.rbxm` | `tools/blender/export_r15_animation.py` |
| Animation 1 : Steve jeune serre le boulon (4 s, boucle, Action) | `tools/blender/anim_r15_emileyoung_tightenbolt.py`, `assets/blender/characters/anim_emileyoung_tightenbolt.blend`, `assets/animations/r15/EmileYoung_TightenBolt.rbxm` (+ `.model.json`) |
| Animation 2 : course (0,667 s, boucle, Movement) | `tools/blender/anim_r15_run.py`, `assets/blender/characters/anim_run_r15.blend`, `assets/animations/r15/Run_R15.rbxm` (+ `.model.json`) |
| Aperçus 640 × 360 sur fond neutre, et planches | `assets/animations/r15/preview/EmileYoung_TightenBolt.mp4` et `_planche.png`, `Run_R15.mp4` (3 boucles) et `_planche.png` |

Les identifiants gardent « EmileYoung » (DEC-112). Le nom affiché dans le jeu est Steve.

## 2. Commandes (relançables)

```
blender --background --factory-startup --python tools/blender/r15_rig.py -- .
blender --background --factory-startup --python tools/blender/anim_r15_emileyoung_tightenbolt.py -- . --preview
blender --background --factory-startup --python tools/blender/anim_r15_run.py -- . --preview
blender --background --factory-startup assets/blender/characters/<anim>.blend --python tools/blender/export_r15_animation.py -- .
```

Blender se trouve ici : `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`.
Rojo est cherché dans le PATH, sinon dans `%LOCALAPPDATA%\RobloxTools\bin\rojo.exe`.
ffmpeg (winget) sert pour le MP4.

## 3. Rig R15 : valeurs et sources

- **Hiérarchie et noms** des articulations Motor6D :
  - Root : HumanoidRootPart vers LowerTorso.
  - Waist : vers UpperTorso.
  - Neck : vers Head.
  - Left/Right Shoulder, Elbow, Wrist.
  - Left/Right Hip, Knee, Ankle.

  Ces noms correspondent au rig R15 standard. Les C0 et C1 sont de pures translations, sans rotation.
- **Les positions ne figurent pas dans la doc officielle.** La page des spécifications du corps ne donne pas les C0 et C1 du rig par défaut.
  - Centres des pièces : recalés sur **TemplateR15.rbxm**, tel que relevé dans le fichier `operators/template_r15_bones.json` de l'add-on RBXMonkey 3.1.3.
  - Contrôle : écart maximal mesuré de **0,00033 stud** sur les 15 pièces (comparaison scriptée, section 7).
  - Le partage de chaque articulation entre C0 et C1 vient des attachments R15 classiques. Il reste **à confirmer** par le relevé Studio ci-dessous.
- **Échelle** : 1 stud = 0,28 m. Le personnage mesure 5,1 studs.
- **Axes** :
  - Roblox (x, y, z) correspond à Blender (x, −z, y) × 0,28.
  - Le personnage regarde +Y dans Blender, c'est-à-dire −Z dans Roblox.

**Relevé Studio à faire une fois** : il ne modifie rien. Dans Studio, ouvrir Avatar > Rig Builder > R15 > Block Rig, sélectionner le rig, puis coller ceci dans la barre de commande :

```lua
local rig = game.Selection:Get()[1]
local hrp = rig.HumanoidRootPart
local floor = math.huge
for _, n in { "LeftFoot", "RightFoot" } do
	local f = rig[n]
	floor = math.min(floor, f.Position.Y - f.Size.Y / 2)
end
local out = { measured = true, source = "releve Studio Rig Builder R15 Block", sizes = {}, motors = {},
	hrp_center = { 0, hrp.Position.Y - floor, 0 }, units = "studs" }
for _, p in rig:GetChildren() do
	if p:IsA("BasePart") then out.sizes[p.Name] = { p.Size.X, p.Size.Y, p.Size.Z } end
end
for _, m in rig:GetDescendants() do
	if m:IsA("Motor6D") then
		table.insert(out.motors, { motor = m.Name, part0 = m.Part0.Name, part1 = m.Part1.Name,
			c0 = { m.C0.X, m.C0.Y, m.C0.Z }, c1 = { m.C1.X, m.C1.Y, m.C1.Z } })
	end
end
print(game:GetService("HttpService"):JSONEncode(out))
```

Copier la sortie dans `assets/blender/characters/r15_rig_values.json`. Il faut garder l'ordre parent avant enfant des motors : Root, Waist, Neck, épaules, coudes, poignets, hanches, genoux, chevilles. Relancer ensuite les quatre commandes. Le rig et les exports se recalent tout seuls.

## 4. Conversion vers Roblox (sources officielles)

**Sources** : dépôt officiel Roblox/creator-docs, `content/en-us/reference/engine/` :
- `classes/Pose.yaml`, `classes/Keyframe.yaml`, `classes/KeyframeSequence.yaml`, `classes/Motor6D.yaml` ;
- `enums/PoseEasingStyle.yaml`, `enums/PoseEasingDirection.yaml`, `enums/AnimationPriority.yaml`.

Ce sont les pages https://create.roblox.com/docs/reference/engine/classes/Pose et suivantes.

- **KeyframeSequence > Keyframe (Time) > Pose « HumanoidRootPart » > Poses imbriquées** selon les articulations. Chaque Pose porte le nom de la Part1 de son Motor6D.
- **Pose.CFrame** est appliqué à `Motor6D.Transform` : `Part1 = Part0 · C0 · Transform · C1⁻¹`. L'animation ne change ni C0 ni C1.
- **Calcul par os et par image**, après IK et contraintes (depsgraph évalué) :
  - `D = pose.matrix · rest⁻¹` ;
  - `T = J⁻¹ · D_parent⁻¹ · D · J`, où J est la translation au point d'articulation ;
  - changement d'axes : rotation `C·R·Cᵀ` et translation `C·t / 0,28`, avec `C = ((1,0,0),(0,0,1),(0,−1,0))`.
- **HumanoidRootPart** : Pose identité, Weight 0. Le déplacement du personnage reste au jeu.
- **Échantillonnage** à 30 images par seconde, une Keyframe par image, `EasingStyle` Linear (0), `EasingDirection` In (0). Les courbes de Blender sont ainsi reproduites telles quelles, sans dépendre des easings de Roblox. Le coût est un fichier plus gros : 50 Ko pour 4 s.
- **Enums utilisés** :
  - Priority : Idle 0, Movement 1, Action 2, Action2 3, Action3 4, Action4 5, Core 1000 ;
  - Loop : booléen.
- **Format Rojo** vérifié, par exemple : `"CFrame": {"CFrame": {"position": [...], "orientation": [[ligne1],[ligne2],[ligne3]]}}` et `"Priority": {"Enum": 2}`.
  - `rojo build` exige un fichier de projet. L'exporteur en crée un temporaire, dont le nom donne le nom de l'instance racine.
- **Réglages par animation** : ils sont portés par l'armature (`met_anim_name`, `met_anim_start`, `met_anim_end`, `met_anim_loop`, `met_anim_priority`). L'exporteur est générique pour toute future animation R15.

## 5. Add-on RBXMonkey : décision

L'add-on « RBXMonkey » 3.1.3 (GPL-3.0, github.com/Cautioned/Blender-Animations-Plugin) a été examiné. **Il ne fait pas ce travail en ligne de commande** :
- ses opérateurs d'export (`object.rbxanims_bake`, `object.rbxanims_bake_file`) écrivent dans le presse-papiers, ou dans un fichier `.rbxanim` (JSON compressé) destiné à son propre plugin Studio ;
- son `core/rbxm.py` lit les `.rbxm` mais ne les écrit pas.

**Ce que nous faisons donc :**
- l'exporteur maison est la voie principale ;
- l'add-on sert seulement de **seconde source** pour les proportions R15 (TemplateR15) ;
- **sa connexion OAuth à Roblox et son plugin Studio ne sont pas utilisés**, car la publication passe par Open Cloud (Studio Director) ;
- aucun code de l'add-on n'est copié dans nos scripts, et sa licence GPL ne touche pas nos animations.

## 6. Ce que le Studio Director envoie et teste

1. Publier par Open Cloud, **type Animation**, un envoi par fichier :
   - `assets/animations/r15/EmileYoung_TightenBolt.rbxm` : KeyframeSequence « EmileYoung_TightenBolt », Loop, Priority Action ;
   - `assets/animations/r15/Run_R15.rbxm` : KeyframeSequence « Run_R15 », Loop, Priority Movement.

   Aucune clé n'est écrite dans les fichiers.
2. Test dans MET_Sandbox :
   - poser un R15 « bloc » du Rig Builder, avec un Humanoid ou un AnimationController et un Animator ;
   - `Animator:LoadAnimation(anim):Play()` avec l'id renvoyé ;
   - vérifier visuellement les points suivants :
     - sens : le personnage regarde vers l'avant (−Z), le buste se penche vers l'avant et non vers l'arrière ;
     - pas de membre retourné ;
     - la boucle ne saute pas ;
     - le boulon se trouve à environ 2 studs devant et 3,35 studs du sol (à adapter à la vraie poulie).
3. Même test sur un avatar de joueur. Les nouveaux avatars passent par l'**AvatarJointUpgrade** (AnimationConstraint au lieu de Motor6D, voir `Motor6D.yaml`) : les KeyframeSequences restent faites pour être lues par l'Animator. C'est à confirmer en jeu.
4. Envoyer à l'Art les captures et ce qui cloche. Un correctif ne demande que de relancer les commandes de la section 2.

## 7. Vérifications faites (sorties réelles)

- **Rig** : `R15_RIG bones=16 parts=19 height=5.100 studs`. Comparaison avec TemplateR15 : `MAX_CENTER_ERR_vs_TemplateR15 0.00033`.
- **Boulon** :
  - `IK_REACH max_ecart_poignet_cible=0.005 studs` : les mains tiennent la clé de 1,0 à 3,25 s ;
  - `ROJO 0 Built project to EmileYoung_TightenBolt.rbxm` ;
  - `EXPORT_R15 keyframes=121 poses=1815 length=4.0000s loop=True priority=Action(2) rbxm=50386B` ;
  - `CHECK fk_reread_max_err=0.00001 studs loop_gap_first_last=0.00000`.
- **Course** :
  - `LEG_IK ecart_max_cheville_cible=0.145 studs` : jambe tendue à la poussée, voulu ;
  - `ROJO 0 Built project to Run_R15.rbxm` ;
  - `EXPORT_R15 keyframes=21 poses=315 length=0.6667s loop=True priority=Movement(1) rbxm=8335B` ;
  - `CHECK fk_reread_max_err=0.00001 studs loop_gap_first_last=0.00001`.
- **Relecture du fichier** : `fk_reread` relit le `.model.json` écrit, recompose chaque pièce avec la formule de Roblox, puis la compare à Blender.
- **En-tête du `.rbxm`** : `<roblox!`, binaire écrit par Rojo.

## 8. Choix d'animation (skill motion-design)

- **Boulon (4 s)** :
  - anticipation : il se grandit et ses bras reculent ;
  - pas du pied droit en arc ;
  - hanches en avant et plus basses, buste penché, prise de la clé ;
  - deux tours : départ lent puis le boulon cède, en Quint ease-in puis Sine ease-out ;
  - entre les deux, retour au cliquet ;
  - le 2e tour est plus fort ;
  - pause où il relève la tête ;
  - il se redresse avec un léger dépassement vers l'arrière.

  Le clip revient exactement à la pose de départ.
- **Course (20 images)** : buste très penché (−36° au total), grands balancements de bras opposés aux jambes, genoux hauts, talon qui remonte derrière, rebond marqué (hanches de −0,36 à +0,15 stud), phase d'envol, contacts francs.
  - La lisibilité vient des poses, sans flou de mouvement (il n'existe pas dans Roblox).
  - Le clip est sur place : la vitesse au sol qui va avec est d'environ 9 studs/s. À caler sur WalkSpeed, ou ajuster `AnimationTrack:AdjustSpeed`.
  - Les traits sont repris des vidéos de référence du créateur, sans copier leur animation.
- Jambes de la course : IK analytique, clé image par image (`r15_anim.bake_two_bone`). Le solveur IK de Blender pliait parfois à l'envers une jambe droite au repos.

## 9. Limites

- C0 et C1 sont à confirmer par le relevé Studio (section 3). Les rotations exportées n'en dépendent pas. Seules les translations de LowerTorso dépendent de la hauteur des hanches.
- Rien n'est encore vu dans Roblox : sens des axes, avatars à AnimationConstraint et vitesse de course sont à vérifier en jeu.
- Les accessoires (boulon, clé, poulie) existent seulement dans l'aperçu. La clé en jeu sera un objet soudé à la main droite (RightHand), à fournir plus tard. La hauteur du boulon de la vraie poulie (BoltTop 4,37 pour l'ancien Steve de 5,5 studs) doit être ramenée au R15 : environ 3,35 studs.
- La course est un premier jet de 0,667 s. Le style pourra être poussé après un retour du créateur sur la vidéo.
