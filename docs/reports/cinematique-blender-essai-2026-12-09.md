# Cinématique animée dans Blender, rejouée dans Roblox : essai sur le plan 2 de « L'héritage » (2026-12-09)

Statut : **généré, exécuté localement** (scène Blender, aperçu vidéo, module Luau exporté et relu). **Rien n'est joué dans Roblox** : le lecteur n'existe pas encore, il est à coder par le Lead. Ce n'est **pas vérifié en jeu**.

Demande : le créateur veut pouvoir faire des cinématiques 3D animées dans Blender puis les rejouer dans Roblox. Le Studio Director a commandé un essai sur un seul plan de 8 s : le plan 2, « Steve au boulon ».

## Fichiers

| Rôle | Chemin |
|---|---|
| Script de la scène (régénérable, rien à la main) | `tools/blender/cine_heritage_shot2.py` |
| Exporteur maison (générique, sans module externe) | `tools/blender/export_cinematic_camera.py` |
| Scène Blender (533 Ko) | `assets/blender/cinematics/heritage_shot2.blend` |
| Aperçu vidéo à valider par le créateur | `assets/blender/cinematics/preview/heritage_shot2_preview.mp4` : H.264, 640 × 288, 241 images à 30 images/s (8 s), 471 Ko, sans son |
| Planche de 6 images (t = 0 ; 0,7 ; 2,5 ; 4,5 ; 6 ; 8 s) | `assets/blender/cinematics/preview/shot2_planche.png` |
| Module de données exporté | `src/shared/Config/CinematicTracks/HeritageShot2Track.luau` : 33 694 octets, 484 lignes |

Le module n'est pas dans `Config/Cinematics/`, car ce dossier entrerait en conflit avec `Config/Cinematics.luau` (`ModuleNames.spec`).

Commandes (Blender 5.3 hors PATH) :

```
blender --background --factory-startup --python tools/blender/cine_heritage_shot2.py -- . [--stills] [--video]
blender --background --factory-startup assets/blender/cinematics/heritage_shot2.blend --python tools/blender/export_cinematic_camera.py -- .
```

## Méthode

### 1. Scène
La scène utilise les vrais modèles du dépôt, posés dans le **repère du kit** (`HeritageLiftRules`) :

- **Poulie d'Émile** (`pulley_new.fbx`) à l'origine.
- **Cabane du levier** en (−17 ; −5), avec un demi-tour (`CabinYaw`).
- **5 lanternes** (`oldstreetlamp.fbx`) :
  - côté +7, aux distances 8 + 12 k ;
  - échelle 0,6, tournées vers la ligne, comme `TrackModels.heritageLamp`.
- **2 pylônes** (`lift_pylon.fbx`) :
  - un tous les 100 studs (`PylonSpacing` de 40 m de jeu) ;
  - réduits à 0,826 pour que leurs brins tombent à ±4,13 studs (`PylonScale`).
- **Câbles** : ils partent des repères `CableDropLeft` et `CableDropRight`.
- **Steve jeune** (`emile_young_r15_v2.fbx` et son atlas de couleurs) :
  - posé au repère `Stand` de la poulie ;
  - dans la pose `BoltReach` de `Config/HeritageCinematic`, figée (pas d'animation de personnage dans cet essai).
- **Décor** : sapins du kit (`fir_snow_xl.fbx`) et sommets simples au fond.
- **Lumière** : « photo dorée » (G1), soleil bas et chaud.
- **Sol supposé** : plat autour de la poulie, puis une pente de 18 % au-delà de 15 studs.

### 2. Animation (skill motion-design)
Chaque grandeur a sa propre F-courbe, avec peu de clés. Les poignées de Bézier sont réglées à la main, en part de la durée du segment.

**Caméra**
- **Montage** : une orbite (un arc vrai autour du boulon), plus un bras (distance et hauteur), une cible suivie (contrainte Track To) et la focale.
- **Départ** : exactement la caméra actuelle du plan 2 (`HeritageScene`, kit (−6,4 ; 5 ; 0,9), regard vers (0 ; 4,2 ; −4,8), angle de vue vertical de 45°). La relecture le confirme : regard (0,744 ; −0,093 ; −0,662).
- **Anticipation (0 à 0,7 s)** : petit recul de 4° et la caméra descend de 0,2 stud avant de partir.
- **Arc principal (0,7 à 8 s)** : de 141° à 238° autour du boulon, en passant derrière l'épaule de Steve.
  - La grue monte de 0,6 à 2,7 studs au-dessus du boulon, et la ligne du téléski se révèle.
  - Départ lent (poignée de sortie à 38 % de la durée) et long ralenti à l'arrivée (poignée d'entrée à 55 %).
- **Recouvrement des mouvements** : la cible suit avec environ 0,25 s de retard (follow-through), la hauteur part avant la distance, et l'angle de vue passe de 45° à 48°.
- **Mise au point** : sur le boulon, puis bascule vers la ligne entre 5,0 et 6,2 s.

**Remontée qui repart**
- Une seule grandeur, « câble déroulé », pilote la roue et la perche.
- **Déroulé** :
  - immobile jusqu'à 3,6 s ;
  - anticipation : le câble recule de 0,12 stud ;
  - démarrage en accélération (Quad In) jusqu'à 5 studs/s ;
  - vitesse constante ensuite (Linear, comme un câble mécanique).
- **Roue** : elle tourne de « câble / 4,13 » radians, soit 231° au total.
- **Perche** :
  - accrochée au brin montant (gauche), elle part à 14 studs de la poulie ;
  - au démarrage, son bas reste en arrière, la dépasse puis s'amortit (+12°, −4,5°, +1,6°, 0) : follow-through.
- **Interprétation** : la consigne disait « la cabine qui bouge ». Un téléski n'a pas de cabine, donc c'est la perche (et la roue) qui bougent. Si la vieille cabine n° 1 (`MET_Story_OldCabin_1`) était visée, elle s'ajoute de la même façon.

**Lanterne n° 1**
- Elle s'allume à 5,5 s, après le démarrage : deux pulsations douces (0,55 puis 0,18), puis montée en Cubic Out jusqu'à 1 à 6,7 s.
- Pas de clignotement rapide (accessibilité).
- Les 4 autres lanternes restent éteintes.

**Repères de temps** (pour les sons) : `BoltLastTurn` 3,2 s, `LiftStart` 3,6 s, `CableMoving` 4,0 s, `LampOn` 5,5 s, `End` 8,0 s.

### 3. Export
- L'exporteur lit le manifeste `scene["met_cine"]`, qui est écrit par le script de la scène. Il sert donc pour toute autre cinématique : il suffit d'un autre script de scène avec son manifeste.
- Il échantillonne chaque image, après contraintes, parents et drivers (depsgraph évalué). Il relève :
  - la caméra : position, orientation, angle de vue, mise au point ;
  - les objets nommés : pivot et échelle ;
  - des valeurs quelconques (chemin RNA × facteur) ;
  - les repères de la timeline, qui deviennent `Events`.

## Conversion des repères

- **Ancre** : `MET_Anchor_PulleyFoot`, le pied de la poulie. Dans le jeu, c'est `kitFoot` de `HeritageScene` et de `TrackModels.buildHeritage` : LookVector vers l'aval, +Z vers le haut de la ligne. Toutes les données sont relatives à cette ancre.
- **Positions** : Blender (x, y, z) en mètres devient Roblox (X, Y, Z) = (x, z, −y) / 0,28, en studs. Y est en haut, et la façade +Y de Blender correspond à −Z dans Roblox.
- **Orientation de la caméra** : Rr = C · Rb. Les deux logiciels font regarder la caméra le long de son −Z local, avec le haut en +Y local.
- **Orientation d'un modèle** : Rr = C · Rb · Cᵀ. La matrice C vaut ((1, 0, 0), (0, 0, 1), (0, −1, 0)).
- **Rotations stockées** : en quaternions (qx, qy, qz, qw), avec un signe continu d'une image à l'autre. Côté Roblox : `CFrame.new(x, y, z, qx, qy, qz, qw)`.
- **Angle de vue** : c'est l'angle **vertical** d'un écran plein en 16/9 (`Camera.FieldOfView`). L'aperçu est rendu à 640 × 288, avec le même angle horizontal : c'est exactement la partie visible entre les bandes noires du jeu (`Framing.Letterbox` = 0,1 par bande).

## Le module `HeritageShot2Track`

- Le format est documenté en tête du fichier. Les tableaux sont plats, une valeur par image, et le bloc de données est encadré par `-- stylua: ignore start/end`.
- Contenu :
  - `Camera` : `Pos`, `Rot`, `Fov`, `Focus` ;
  - `Objects.Perche` : modèle `MET_Cine_Perche_New` (dossier Cinematic), `Scale` 0,34, `Pos`, `Rot` ;
  - `Values` : `WheelDeg`, `CableTravel`, `LampGlow`, plus `ValueDocs` ;
  - `Events`.
- Le module est profondément gelé, en `--!strict`. Nouvelle catégorie de fichier : un fichier de **données générées** sous `src/`, avec l'art-blender-artist comme propriétaire indiqué dans l'en-tête. L'écriture a été autorisée pour ce seul fichier par le Studio Director, et la règle de propriété est à confirmer.
- **Taille** : 33,7 Ko pour 8 s, soit environ 4,2 Ko par seconde de plan.
  - Une cinématique de 44 s ferait environ 185 Ko.
  - Pour réduire : échantillonner à 15 images/s (le lecteur interpole), ou ne garder que les images clés.

## Ce que le Lead doit coder (lecteur)

1. **Temps → image** : `f = clamp(t * Fps, 0, Frames - 1)`, `i = floor(f)`, `u = f - i`. Pour l'image k (à partir de 0), la position est `Pos[3k + 1..3k + 3]` et l'orientation `Rot[4k + 1..4k + 4]`.
2. **Caméra** :
   - `camera.CFrame = ancre * CFrame.new(p, q)[i]:Lerp(CFrame.new(p, q)[i + 1], u)` ;
   - `FieldOfView` : Lerp de `Fov` (ou `SimulatedFov` quand le format est simulé) ;
   - `DepthOfFieldEffect.FocusDistance` : Lerp de `Focus`, seulement sur les tiers où `dof` est actif.
   - Esquisse :
     ```lua
     local function frameCF(track, k: number): CFrame
         local p, q = track.Camera.Pos, track.Camera.Rot
         return CFrame.new(p[3 * k + 1], p[3 * k + 2], p[3 * k + 3], q[4 * k + 1], q[4 * k + 2], q[4 * k + 3], q[4 * k + 4])
     end
     ```
3. **Ancre réelle** : `kitFoot`, calculé comme dans `HeritageScene` (pivot de `HeritagePulley` si le téléski est restauré, sinon `CFrame.lookAt(liftBottom, liftBottom - up)`).
   - `HeritageScene` relève une caméra fixe à au moins 1,5 stud au-dessus du sol (`lifted`). Ici, la caméra reste entre 4,6 et 6,9 studs au-dessus de l'ancre.
   - À contrôler sur un vrai terrain en pente.
4. **Objets** :
   - **Perche** : `modele:ScaleTo(Scale)`, puis `modele:PivotTo(ancre * CFrame…)`. Il vaut mieux poser les perches sur le **vrai** câble du jeu avec `Values.CableTravel` (le câble de la scène Blender n'est qu'une approximation).
   - **Roue** : pièces `*_Wheel_*` de la poulie, tournées de `WheelDeg` autour du repère `HubAxis` : `hub * CFrame.Angles(0, math.rad(deg), 0) * hub:Inverse() * repos`. Signe positif autour de +Y : le brin gauche monte.
   - **Lanterne** : `LampGlow` (0 à 1) sur `HeritageLamp_1` : passer en Neon au-dessus d'un seuil, ou interpoler la couleur, et régler `PointLight.Brightness` à environ 2,2 × glow.
5. **Sons** : jouer chaque `Event` à `at`, sur l'horloge de la musique, comme `Foley`. Propositions :
   - cliquet à `BoltLastTurn` ;
   - grincement du moteur à `LiftStart` ;
   - nappe du câble à partir de `CableMoving` ;
   - petit déclic chaud à `LampOn`.
6. **Réduire les mouvements** : caméra figée sur la 1re image (ou la dernière), fondu seulement ; la roue et la perche continuent.
7. **Tests** : la `Duration` vaut `(Frames - 1) / Fps`, et la norme des quaternions est proche de 1. Un spec pur sur le module suffit.

## Limites et points à trancher

- **Contradiction possible avec la règle v2 de la cinématique** (en-tête de `Config/HeritageCinematic`, plans v2 après le refus de la v1) : « caméra fixe ; au plus une avancée très lente de 2 studs ». Cet essai fait un arc de 97° et déplace la caméra d'environ 13 studs. C'est voulu pour tester la méthode, mais **le créateur doit dire si une caméra qui bouge lui convient** pour « L'héritage ». L'amplitude se règle sur 3 clés (orbite 238° → par exemple 170°).
- **La lumière de Roblox est différente** : EEVEE (AgX, ombres douces) contre Future/Realistic et l'étalonnage G1 du jeu. L'aperçu juge le mouvement et le cadrage, pas les couleurs finales. La lanterne allumée de jour (16 h 15) se voit peu, aussi bien dans l'aperçu que dans le jeu.
- **Terrain supposé** : plat autour de la poulie, puis pente de 18 %. Dans le jeu, le relief réel décale les lanternes, les pylônes et le câble. Seule la caméra, proche de la poulie, reste fiable par rapport à l'ancre. La perche exportée suit le câble de la scène : utiliser `CableTravel` sur le vrai câble.
- **Steve ne bouge pas** dans l'aperçu. Dans le jeu, il garde sa pose et son geste de serrage (`Strokes.EmileBolt`).
- **Rien n'est vérifié dans Studio** : ni le module requis, ni la caméra jouée. Il faut d'abord le lecteur (Lead), puis un Play avec captures en qualité haute et basse.
- **Aperçu** : sans son ni sous-titre ; 241 images, rendues en environ 1 minute.
