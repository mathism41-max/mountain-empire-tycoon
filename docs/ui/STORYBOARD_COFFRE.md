# Storyboard plan par plan : ouverture d'un coffre dans la grotte de glace

Auteur : ui-ux, 2026-12-11. Statut : **document à valider par le créateur avant tout code** (aucun code modifié).
Décisions : DEC-133 (arène 3D, grotte de glace, obsidienne pour le Limited), **DEC-160** (même début pour toutes les raretés, couleur qui change au milieu, durées validées, « Passer » sur Croix), DEC-116 (séquences spéciales Mythique, Divin, Limited), DEC-122 (flashs : avertissement et réglage « Réduire les flashs » ; lot de coffres : 3 s au plus par ouverture), DEC-097 (échelle de prestige), DEC-103 (monde vivant), D12 (cinématiques complètes, courtes, désactivées).
Planche visuelle (croquis, 8 vignettes et frise des durées) : `docs/reports/storyboard-coffre-2026-12-11.jpg`.

## 0. Intention

Le joueur doit se sentir récompensé **par l'animation autant que par l'objet**. On garde le déroulé voulu par le créateur (clic, noir, ligne de lumière, arène, coffre qui s'ouvre, objets en cercle, roue, plongée de la caméra, rayons, révélation). On le fait **mieux que la vidéo de référence**, sans rien lui reprendre (ni image, ni son, ni texte), avec trois idées :
1. **Un suspense qui se lit** : la vidéo montre une roue qui tourne puis s'arrête ; chez nous, toute la grotte **monte d'une couleur à l'autre** pendant la roue (l'« escalier des couleurs »). Le joueur sait toujours où il en est et ne sait jamais où ça s'arrêtera.
2. **Une caméra qui raconte** : rapprochement pendant l'anticipation, petit à-coup à l'ouverture puis respiration, orbite pendant la roue, plongée en arc sur l'objet, léger ralenti à l'explosion.
3. **Le corps du joueur dans la boucle** : chaque temps fort a sa vibration de manette, synchronisée avec le son et la lumière.

Notes sur la vidéo (18 s, dont ~4 s de générique de fin ; images extraites à 2 par seconde) : clic dans la boutique à ~1 s ; noir et ligne rouge de ~2 à ~3,5 s ; arène et coffre sur socle hexagonal à ~3,5 s ; ouverture en éclair blanc à ~5,5 s ; objets en cercle de ~6 à ~9,5 s ; rayons au centre à ~10 s ; plongée de la caméra à ~10,5-11 s ; révélation sous une bulle à ~11,5 s. Ce qui lui manque et que nous ajoutons : anticipation (le coffre ne tremble pas), montée de la tension (la roue tourne à vitesse égale), différence entre raretés (même explosion pour tout), vibrations, et ralenti.

Le guide sons et VFX (lien claude.ai donné par le Studio Director) n'a pas pu être ouvert depuis cet agent (aucun outil de lecture des documents claude.ai disponible ici) : à recouper par le Studio Director, en particulier pour la liste des sons.

## 1. Conventions

- **t = 0** : l'appui qui confirme l'ouverture (Croix sur « Ouvrir » dans la Boutique). **Les durées validées vont de t = 0 à l'instant où l'objet est montré** (plan 12, objet net sur son socle, rareté et nom affichés). La révélation reste ensuite à l'écran jusqu'au choix du joueur (boutons).
- Tout ce qui précède l'escalier des couleurs (plans 1 à 6, **0 à 3,6 s**) est **identique pour toutes les raretés** : même coffre (celui qu'on a acheté ou gagné), même lumière blanche de glace, mêmes gestes, mêmes sons. Rien ne trahit la rareté avant 3,6 s.
- Couleurs de rareté : celles du jeu (`Config/Rarities`) : Commun vert, Rare bleu, Épique violet, Légendaire or, Mythique rouge, Divin arc-en-ciel doré, Limited noir caméléon (lueur violette). Lumière **neutre** avant l'escalier : blanc de glace (#DDF4FF).
- Vibrations : intensité de 0 à 1, multipliée par le réglage « Intensité des vibrations » ; seulement quand la manette est l'entrée active ; jamais deux vibrations qui se chevauchent (règles de `UI/Feedback`). Format : « intensité, durée ».
- Sons : on indique **quel son joue à quel moment** seulement. Les sons eux-mêmes sont choisis par le créateur dans des banques libres de droits, **sans chorale**. Les noms entre crochets sont des noms de travail (`[ChestDrop]`).
- Caméra : repères de l'Art dans la grotte (`CameraStart` large et haut, `CameraChest` près du coffre, `CameraZoom` révélation) ; un nouveau repère est proposé (`CameraHero`, plan 7).

## 2. Plans du tronc commun (identiques pour toutes les raretés)

### Plan 1 — Le clic et le noir (0,00 → 0,35 s)

| Début | Fin | Ce qu'on voit | Caméra | Lumière et VFX | Son | Vibration |
|---|---|---|---|---|---|---|
| 0,00 | 0,10 | Le bouton « Ouvrir » s'enfonce (échelle 0,96) et le coffre de la carte fait un petit bond. | Caméra du monde, inchangée. | Le bouton prend la couleur de glace. | `[UiConfirm]` clic net et lourd. | 0,25, 40 ms |
| 0,10 | 0,35 | L'image du monde **se resserre vers le centre** (vignette noire qui se ferme en 0,25 s, courbe In Quad), le HUD disparaît sous le noir. | Inchangée. | Fondu au noir complet à 0,35 s. | `[WhooshIn]` souffle qui aspire, le bruit du monde se coupe. | — |

### Plan 2 — La ligne de glace qui se fend (0,35 → 0,80 s)

| Début | Fin | Ce qu'on voit | Caméra | Lumière et VFX | Son | Vibration |
|---|---|---|---|---|---|---|
| 0,35 | 0,55 | Sur le noir, une **ligne de lumière bleu glace** traverse l'écran depuis le centre, avec quelques micro-éclats de givre qui s'en détachent. | — | Ligne fine (0,6 % de la hauteur), dégradé blanc au centre, bleu aux bouts ; 6 éclats 2D au plus. | `[IceCrack]` craquement sec de glace. | 0,3, 60 ms |
| 0,55 | 0,80 | La ligne **se fend comme de la glace** : l'image de la grotte s'ouvre vers le haut et le bas à partir de la ligne. | La caméra est déjà sur `CameraStart` (large, haute). | Ouverture en 0,25 s, courbe Out Quint. | `[CaveAmbience]` démarre (vent dans la glace, gouttes, très bas). | — |

Mieux que la vidéo : la ligne n'est pas un simple trait, c'est la glace de la grotte qu'on fend pour entrer.

### Plan 3 — Le coffre tombe sur le socle hexagonal (0,80 → 1,40 s)

| Début | Fin | Ce qu'on voit | Caméra | Lumière et VFX | Son | Vibration |
|---|---|---|---|---|---|---|
| 0,80 | 1,05 | La grotte de glace, le socle hexagonal vide au centre, les runes au sol éteintes. Le coffre **tombe du haut de l'image** (chute accélérée). | La caméra **descend** de `CameraStart` vers `CameraChest` (le mouvement durera jusqu'à 2,1 s, courbe InOut Sine). | Éclats flottants qui montent et descendent ; givre ambiant (2 émetteurs, débit 4). | `[ChestDrop]` sifflement qui descend. | — |
| 1,05 | 1,05 | **Impact** : le coffre touche le socle, petit tassement (écrasé 6 %, puis rebond). | **Petite secousse** : 0,15 s, 2 oscillations, 0,12 stud. | Bouffée de neige au pied (8 particules), le premier cercle de runes s'allume en blanc. | `[ChestImpact]` choc sourd (bois ou métal selon le coffre). | 0,6, 120 ms (gros moteur) |
| 1,05 | 1,40 | Le coffre se stabilise. | La descente continue. | — | — | — |

Le coffre posé est **celui du genre de coffre ouvert** (Pin, Alpin, Sommet, Aurore, Clé de glace, glace du cadeau du jour), pas celui de la rareté gagnée : il n'annonce rien (DEC-160 point 2).

### Plan 4 — Anticipation : le coffre tremble, la caméra se rapproche (1,40 → 2,10 s)

| Début | Fin | Ce qu'on voit | Caméra | Lumière et VFX | Son | Vibration |
|---|---|---|---|---|---|---|
| 1,40 | 1,60 | 1er tremblement (petit). Un filet de lumière blanche passe par la fente du couvercle. | **Rapprochement** lent : champ de vision 50° → 44° jusqu'à 2,1 s. | 2e cercle de runes allumé. | `[ChestRattle]` 1 (grave). Une **pulsation basse** commence (battement sourd, sans voix). | 0,3, 80 ms |
| 1,70 | 1,85 | 2e tremblement, plus fort ; le couvercle se soulève d'un cheveu. | Micro-secousse 0,05 stud. | Lumière plus forte dans les fentes, 3e cercle de runes. | `[ChestRattle]` 2 (un ton plus haut). | 0,4, 80 ms |
| 1,92 | 2,05 | 3e tremblement, le plus fort, **plus rapproché** (les tremblements accélèrent : 0,30 s, puis 0,22 s d'écart). | Micro-secousse 0,08 stud. | 4e cercle de runes : tout le sol est allumé en blanc. | `[ChestRattle]` 3 (encore plus haut), la pulsation accélère. | 0,5, 80 ms |
| 2,05 | 2,10 | Le coffre se **tasse** (anticipation : il s'écrase de 8 % avant d'exploser). | Arrêt net du rapprochement. | Les lumières baissent d'un coup (−30 %) : on retient son souffle. | Silence de 50 ms. | — |

### Plan 5 — L'ouverture (2,10 → 2,45 s)

| Début | Fin | Ce qu'on voit | Caméra | Lumière et VFX | Son | Vibration |
|---|---|---|---|---|---|---|
| 2,10 | 2,20 | Le couvercle **saute** en arrière ; une **colonne de lumière blanche de glace** jaillit jusqu'au plafond. | **À-coup** : champ de vision −4° en 0,08 s… | Colonne (Beam), 1 émission de 20 éclats de givre blancs, le cadre hexagonal derrière le coffre s'allume. Éclair : non (on le garde pour l'explosion finale). | `[LidBurst]` loquet qui claque + souffle + scintillement. | 0,7, 150 ms (gros moteur) |
| 2,20 | 2,45 | La colonne se stabilise et respire. | … puis **respiration** : retour +3° en 0,5 s (Out Quint), la caméra commence à reculer. | La colonne pulse doucement. | Traîne du scintillement. | — |

### Plan 6 — Les objets jaillissent et se posent en cercle (2,45 → 3,60 s)

| Début | Fin | Ce qu'on voit | Caméra | Lumière et VFX | Son | Vibration |
|---|---|---|---|---|---|---|
| 2,45 | 2,80 | **8 objets sortent du coffre l'un après l'autre** (40 ms d'écart, cascade de 0,3 s) en **arcs** au-dessus de la grotte, chacun avec une petite traîne de givre. Les 8 petits socles **montent du sol**. | **Recul** vers un plan large (entre `CameraStart` et `CameraChest`), courbe Out Cubic. | Traînes (Trail) blanches, courtes (0,25 s). Objets encore **sans couleur de rareté** (silhouettes éclairées en blanc). | 8 `[ItemWhoosh]` courts, décalés. | — |
| 2,80 | 3,10 | Chaque objet **se pose** sur son socle (petit rebond, Back Out, dépassement 10 %) et se met à **tourner sur lui-même** lentement. | Plan large stable. | Chaque socle s'allume en blanc au moment où son objet se pose. | 8 `[ItemLand]` tintements de cristal, **notes montantes** (une gamme). | 0,15, 30 ms tous les 2 objets |
| 3,10 | 3,60 | Le cercle est complet, le coffre ouvert au centre, la colonne de lumière. **La roue démarre et accélère** (détail au plan 7, encore identique pour toutes les raretés). | Début d'une **orbite** lente (8° au total jusqu'à la fin de la roue). | Voir plan 7. | Voir plan 7. | Voir plan 7. |

Les objets du cercle (sauf l'objet gagné) sont des leurres choisis d'après les **chances affichées du coffre**, sans biais (`Types/ChestArena`).

## 3. Plans qui changent selon la rareté

### Plan 7 — La roue accélère, puis l'escalier des couleurs (3,10 → fin de l'escalier)

C'est le cœur de la scène. **La roue démarre à 3,10 s pour toutes les raretés** et **accélère jusqu'à 3,60 s** (montée qui accélère : les tics sont de plus en plus rapprochés). Puis, roue à pleine vitesse, la lumière de toute la grotte (cadre hexagonal, runes, socle central, colonne, lueur du coffre) **monte d'une couleur à l'autre**, marche par marche, et **s'arrête sur la couleur de la rareté gagnée**.

Horaire des marches, **le même pour tout le monde** (une marche n'arrive à la même seconde que pour les raretés qui l'atteignent) :

| Marche | Couleur | Début | Fin | Avant la marche |
|---|---|---|---|---|
| 1 | Commun, vert | 3,60 | 4,00 | — |
| 2 | Rare, bleu | 4,00 | 4,40 | — |
| 3 | Épique, violet | 4,40 | 4,80 | — |
| 4 | Légendaire, or | 5,10 | 5,60 | souffle retenu 4,80 → 5,10 |
| 5 | Mythique, rouge | 5,90 | 6,40 | souffle retenu 5,60 → 5,90 |
| 6 | Divin, arc-en-ciel doré | 6,70 | 7,20 | souffle retenu 6,40 → 6,70 |
| 7 | Limited, obsidienne | 7,70 | 8,70 | **long** souffle retenu 7,20 → 7,70 |

Détail d'une marche et du souffle retenu :

| Moment | Ce qu'on voit | Caméra | Lumière et VFX | Son | Vibration |
|---|---|---|---|---|---|
| Accélération 3,10 → 3,60 | La roue des 8 socles prend de la vitesse ; les objets laissent une légère traîne. | Orbite lente, petite montée. | Le cadre hexagonal tourne plus vite avec la roue. | `[WheelSpin]` ronronnement qui **monte en hauteur** ; `[WheelTick]` à chaque socle qui passe devant, de plus en plus serrés. | Grondement continu qui monte de 0,15 à 0,3. |
| Une marche (0,40 s ; 0,50 s dès l'or) | **Toute la grotte change de couleur** : un anneau de couleur part du socle central et court sur le sol, puis monte dans le cadre et les arches. Les socles des raretés **dépassées** pâlissent un peu. | **À-coup** −2° de champ de vision puis respiration (0,25 s). Dès l'or : micro-secousse 0,05 stud. | Onde de couleur au sol (anneau Neon qui s'élargit, 0,3 s), lumière du coffre et colonne à la nouvelle couleur ; 6 étincelles de la couleur sur le cadre. | `[ColorStep]` une note de cloche de glace, **un ton plus haut à chaque marche** (gamme qui monte), sur la pulsation qui accélère. | **Battement de cœur** : 2 coups (0,35 puis 0,5 ; 60 et 80 ms, 80 ms d'écart), un peu plus fort à chaque marche. |
| Souffle retenu (0,30 s ; 0,50 s avant l'obsidienne) | La roue continue, mais **la lumière baisse** et les objets ne brillent plus qu'à peine. | La caméra s'immobilise. | Lumières −40 % en 0,1 s. | **Tous les sons baissent d'un coup** (sauf la pulsation, très basse). | **Rien** (le contraste fait l'effet). |

Règles d'honnêteté et de confort de l'escalier :
- Il n'y a **jamais de fausse marche** : pas de couleur qui commence à monter puis retombe, pas de souffle retenu qui ne mène à rien. Le souffle retenu n'arrive que si la marche suivante arrive (c'est un vrai signal, pas un piège « presque gagné »).
- **Au plus 2,5 changements de couleur par seconde** (une marche toutes les 0,4 s au plus vite) : en dessous du seuil des 3 flashs par seconde. En ouverture rapide, pas d'escalier (voir §6).
- Divin : la 6e marche est **arc-en-ciel qui tourne** (teinte animée déjà prévue, 4 s par tour) ; le changement de teinte reste lent, ce n'est pas un clignotement.

**Marche 7 (Limited) — « la grotte gèle en noir »** (7,20 → 8,70 s) :

| Moment | Ce qu'on voit | Caméra | Lumière et VFX | Son | Vibration |
|---|---|---|---|---|---|
| 7,20 → 7,70 | Long souffle retenu ; la lumière arc-en-ciel s'éteint presque ; un **craquement noir** apparaît sous le socle central. | Immobile, très léger rapprochement (−1°). | Lumières −60 %. | Silence, puis `[DeepIceGroan]` grondement grave de glace. | Grondement 0,2 qui monte à 0,5. |
| 7,70 → 8,70 | Une **onde d'obsidienne** part du socle et noircit, dans l'ordre, le sol, les runes, les arches, les murs, les éclats flottants (la glace devient obsidienne brillante, veines violettes qui s'allument). | Lent recul (+4°) pour voir toute la grotte changer. | Anneau sombre qui s'élargit ; chaque pièce passe au look obsidienne quand l'onde la touche (attributs `MET_Obsidian_*` déjà posés par l'Art) ; veines violettes Neon. | `[ObsidianSpread]` crépitement qui court, de la gauche à la droite. | Roulement 0,5 pendant 0,6 s. |

Si le coffre ouvert est lui-même un coffre Limited, la grotte est en obsidienne **dès le début** (DEC-133 point 6) et la marche 7 garde seulement son onde de lumière violette.

### Plan 8 — La roue ralentit et s'arrête sur l'objet gagné (fin de l'escalier → début de la plongée)

| Moment | Ce qu'on voit | Caméra | Lumière et VFX | Son | Vibration |
|---|---|---|---|---|---|
| Ralentissement | La roue **décélère** (longue courbe sans à-coup) ; les socles qui ne sont pas de la couleur gagnée **pâlissent**. | L'orbite ralentit avec la roue et revient face au socle de devant. | — | Le ronronnement **descend** ; les tics s'espacent. | — |
| Arrêt | La roue s'arrête **pile** sur l'objet gagné, au socle de devant ; il est le seul à rester pleinement allumé. | Arrêt doux. | Son socle s'allume fort dans la couleur de la rareté. | `[WheelStop]` « clac » franc. | 0,4, 60 ms |

### Plan 9 — La plongée sur l'objet (durée 0,5 à 0,8 s)

| Moment | Ce qu'on voit | Caméra | Lumière et VFX | Son | Vibration |
|---|---|---|---|---|---|
| Plongée | Les autres objets s'assombrissent ; l'objet gagné **monte un peu** au-dessus de son socle. | La caméra **fond sur l'objet en arc** (pas en ligne droite) : elle descend et se termine **un peu en contre-plongée**, champ de vision 50° → 38° (Out Quint), légère inclinaison de 3° qui se redresse à l'arrivée. | Lumière de l'objet qui monte ; fond un peu plus sombre (vignette 3D douce) pour isoler l'objet. | `[DiveWhoosh]` souffle qui monte. | Rampe de 0,2 à 0,6. |

### Plan 10 — L'explosion de la rareté et le léger ralenti (durée 0,5 à 1,3 s)

| Moment | Ce qu'on voit | Caméra | Lumière et VFX | Son | Vibration |
|---|---|---|---|---|---|
| Explosion (0,0 s) | **Explosion propre à la rareté** (tableau ci-dessous) autour de l'objet. Rayons. | **Secousse** selon la rareté (0,06 stud au Commun → 0,25 au Divin et au Limited). | Éclair blanc dès Légendaire (une montée, une descente, jamais de clignotement ; « Réduire les flashs » : pas de blanc). | `[RarityBurst<Rareté>]` + `[IceShatter]`. | Selon la rareté, de 0,5 (150 ms) à 1,0 (400 ms qui s'éteint). |
| **Léger ralenti** (0,4 à 0,6 s) | Les particules et les rayons **ralentissent jusqu'à 35 %** de leur vitesse, l'objet tourne au ralenti ; puis tout reprend sa vitesse (InOut Sine). | La caméra **respire** : petit recul (+2°) pendant le ralenti. | Particules `TimeScale` 0,35 → 1. | La traîne du son est **étouffée et réverbérée** pendant le ralenti, puis revient claire. | — |

Explosions par rareté (budget : une émission de 60 particules au plus, 12 rayons au plus) :

| Rareté | Forme de l'explosion | Particules | Rayons | Ralenti |
|---|---|---|---|---|
| Commun | Petite gerbe de flocons verts et **anneau de givre** au sol. | 12 | 6 | 0,40 s |
| Rare | **Étoile d'éclats de glace bleue** qui partent en ligne droite. | 18 | 6 | 0,40 s |
| Épique | **Spirale montante** d'étincelles violettes (2 bras). | 24 | 8 | 0,45 s |
| Légendaire | **Pluie de paillettes d'or** qui retombe + colonne d'or + éclair blanc. | 32 | 10 | 0,50 s |
| Mythique | **Onde de choc rouge** au sol (anneau qui s'élargit) + **braises** qui montent + éclair. | 40 | 12 | 0,50 s |
| Divin | **Prisme** : rayons arc-en-ciel qui tournent + **aurore** qui ondule au plafond (2 Beams) + paillettes pastel + éclair. | 48 | 12 | 0,60 s |
| Limited | **Implosion puis explosion** : éclats d'obsidienne aspirés vers l'objet (0,2 s), puis soufflés ; reflets caméléon ; veines violettes du sol qui pulsent une fois + éclair. | 48 | 12 | 0,60 s |

### Plan 11 — Séquence spéciale (Mythique, Divin, Limited seulement, DEC-116)

Place réservée dans le temps validé : **Mythique 1,7 s, Divin 2,4 s, Limited 2,8 s**, juste après l'explosion et avant la révélation.

| Moment | Ce qu'on voit | Caméra | Lumière et VFX | Son | Vibration |
|---|---|---|---|---|---|
| Entrée (0,4 s) | L'avatar R15 du joueur **apparaît en bas des marches** du socle, dans un tourbillon de givre de la couleur de la rareté. | Recul pour cadrer l'avatar et l'objet. | Aura de la rareté (particules dessinées, DEC-116). | `[SpecialIn]` | 0,3, 80 ms |
| Geste (Mythique 1,0 s, Divin 1,6 s, Limited 2,0 s) | **Geste animé dans Blender**, scénarisé avec le créateur (DEC-116 : « que l'on va scripter ensemble »). Pistes à discuter : Mythique « braise » (attrape l'objet dans une gerbe de feu froid), Divin « aurore » (lève l'objet vers l'aurore du plafond), Limited « éclipse » (l'obsidienne se referme autour de lui puis éclate). | Mouvement choisi avec le geste ; **arrêt sur image** de 0,2 s sur le coup final. | Traînées, flash de couleur (pas blanc), secousse. | `[SpecialHit<Rareté>]` | Coup final 0,8, 200 ms |
| Sortie (0,3 s) | L'avatar s'efface en givre, l'objet revient sur son socle. | Retour au cadrage de révélation. | — | — | — |

**Si l'animation R15 n'est pas prête au lancement** : la même place est remplie par une séquence de l'objet seul (Mythique : anneau de braises qui monte autour de lui ; Divin : l'aurore balaie le plafond et descend sur lui ; Limited : les éclats d'obsidienne tournent autour de lui puis s'y incrustent). Même durée, mêmes vibrations.

### Plan 12 — La révélation (à la durée validée ; reste jusqu'au choix du joueur)

| Moment | Ce qu'on voit | Caméra | Lumière et VFX | Son | Vibration |
|---|---|---|---|---|---|
| Instant de l'objet | **L'objet en 3D, net, sur son socle**, qui **tourne sur lui-même** (1 tour en 6 s). En haut : la **rareté** criée (« ÉPIQUE »). En bas : la carte compacte avec le **nom** et les **boutons** (Équiper / Poser maintenant / Sac / Plus tard). | Cadrage de révélation (objet à ~24 % de la hauteur de l'écran, un peu au-dessus du centre), **respiration** : orbite ±2° et champ de vision ±0,5° sur 4 s (InOut Sine). | Socle et objet dans la couleur de la rareté ; givre ambiant ; teinte animée au Divin et au Limited. | `[RevealSting<Rareté>]` (le son de la rareté, déjà dans le jeu, provisoire) puis **le son propre de l'objet** en boucle douce (`[ItemLoop<objet>]` ; à défaut, un scintillement de la rareté). | 0,2, 60 ms quand le nom apparaît |
| Attente | Rien ne bouge sauf la rotation de l'objet, la respiration et le givre. | — | — | `[CaveAmbience]`. | — |
| Choix du joueur | Bouton choisi : fondu au noir 0,35 s, retour au monde (rayon de lumière dès Légendaire, déjà prévu). | Caméra rendue. | — | Son du bouton. | 0,25, 40 ms |

## 4. Durées détaillées par rareté (secondes depuis l'appui)

| Rareté | Tronc commun (plans 1-6) | Roue qui accélère | Escalier (marches) | Ralentit et s'arrête (plan 8) | Plongée (plan 9) | Explosion et ralenti (plan 10) | Séquence spéciale (plan 11) | **Objet montré** |
|---|---|---|---|---|---|---|---|---|
| Commun | 0 → 3,6 | 3,1 → 3,6 | 3,6 → 4,0 (1) | 4,0 → 4,5 | 4,5 → 5,0 | 5,0 → 5,5 | — | **5,5** |
| Rare | 0 → 3,6 | 3,1 → 3,6 | 3,6 → 4,4 (2) | 4,4 → 5,2 | 5,2 → 5,8 | 5,8 → 6,5 | — | **6,5** |
| Épique | 0 → 3,6 | 3,1 → 3,6 | 3,6 → 4,8 (3) | 4,8 → 6,0 | 6,0 → 6,7 | 6,7 → 7,5 | — | **7,5** |
| Légendaire | 0 → 3,6 | 3,1 → 3,6 | 3,6 → 5,6 (4) | 5,6 → 7,0 | 7,0 → 7,8 | 7,8 → 9,0 | — | **9,0** |
| Mythique | 0 → 3,6 | 3,1 → 3,6 | 3,6 → 6,4 (5) | 6,4 → 7,7 | 7,7 → 8,4 | 8,4 → 9,3 | 9,3 → 11,0 | **11,0** |
| Divin | 0 → 3,6 | 3,1 → 3,6 | 3,6 → 7,2 (6) | 7,2 → 8,6 | 8,6 → 9,4 | 9,4 → 10,6 | 10,6 → 13,0 | **13,0** |
| Limited | 0 → 3,6 | 3,1 → 3,6 | 3,6 → 8,7 (7) | 8,7 → 10,1 | 10,1 → 10,9 | 10,9 → 12,2 | 12,2 → 15,0 | **15,0** |

La roue démarre à la fin du plan 6, quand le dernier objet est posé ; son accélération fait encore partie du tronc commun. Le ralentissement est plus long pour les raretés hautes (le suspense est déjà monté). Toutes les valeurs sont des réglages de Config, à ajuster au premier Play sans changer les totaux validés.

## 5. Passer (Rond) et plusieurs coffres

**Passer** (**Rond** à la manette, décision du créateur, DEC-160 point 5 : la Croix ne passe plus rien dans l'arène ; aussi Espace et Entrée au clavier, bouton « Passer » en bas à droite à la souris et au toucher) :
- Pendant les plans 1 à 11 : **coupe le tourbillon et montre tout de suite l'objet**. Déroulé : fondu court 0,15 s (vers le blanc de glace, ou vers le noir si « Réduire les flashs »), la grotte prend **directement** la couleur gagnée (et le look obsidienne si Limited), caméra au cadrage de révélation, **explosion raccourcie à 0,4 s sans ralenti** (on garde la récompense), puis révélation. **Objet montré moins de 0,6 s après l'appui.**
- L'appui qui a ouvert le coffre ne passe rien (garde de 0,35 s déjà en place).
- Pendant la révélation d'un coffre seul, Croix active le bouton principal de la carte (comportement actuel de la carte). Dans un lot, les cartes n'ont pas de bouton : Rond passe au coffre suivant, puis « ◯ Continuer » mène au résumé.
- ~~Question au créateur : Rond ou seulement Croix ?~~ **Tranché (11:51 UTC) : Rond seulement** ; les guides, eux, se passent toujours avec la Croix (DEC-157).

**Plusieurs coffres à la suite** (lot, ou réglage « Ouverture rapide ») : **3 s au plus par coffre, révélation comprise** (DEC-122).

| Début | Fin | Ce qui se passe |
|---|---|---|
| 0,0 | 0,2 | Premier coffre : noir et ligne de glace raccourcis. **Coffres suivants : pas de noir**, on reste dans la grotte. |
| 0,2 | 0,6 | Le coffre tombe (ou le suivant tombe à la place du précédent) et s'ouvre aussitôt (un seul tremblement). |
| 0,6 | 1,1 | Les objets jaillissent, la roue tourne déjà. |
| 1,1 | 1,1 | **Un seul changement de couleur**, directement à la rareté gagnée (pas d'escalier : il ferait trop de changements par seconde). |
| 1,1 | 1,7 | Ralentit et s'arrête. |
| 1,7 | 2,0 | Plongée courte. |
| 2,0 | 2,5 | Explosion de la rareté, sans ralenti, sans séquence spéciale. |
| 2,5 | 3,0 | Objet montré, puis coffre suivant (ou résumé du lot). |

Aujourd'hui, 2 à 10 coffres passent par les bandes et le résumé (`docs/ui/OUVERTURE_COFFRE.md` §4). Garder la grotte ouverte d'un coffre à l'autre est une **proposition à confirmer** par le créateur (elle remplacerait les bandes pour les lots).

## 6. Accessibilité et réglages

| Réglage | Ce qui change |
|---|---|
| **Réduire les mouvements** (jeu ou Roblox) | Aucune secousse, aucun à-coup, aucune orbite, aucun ralenti, pas de plongée (la caméra **coupe** au cadrage de révélation), roue arrêtée d'emblée, escalier remplacé par **un fondu de couleur** de 0,15 s vers la rareté gagnée, objet qui ne tourne pas. Environ 4 s jusqu'à l'objet. |
| **Réduire les flashs** (DEC-122) | Aucun éclair blanc ; explosion à montée lente et pic bas ; marches de l'escalier en fondu de teinte **sans saut de luminosité** ; souffle retenu sans baisse brutale ; fondu de « Passer » vers le noir. |
| Effets visuels Réduits / Désactivés | Particules × 0,4 / aucune ; rayons gardés en Réduits, retirés en Désactivés ; ondes de couleur gardées (ce sont des pièces, pas des particules). |
| Cinématiques courtes (D12) | Même scène en version « ouverture rapide » (§5), séquence spéciale comprise mais raccourcie à 1 s. |
| Cinématiques désactivées (D12) | Comme « Passer » dès le départ : fondu, explosion courte, objet. |
| Vibrations désactivées ou intensité | Respectées (règles de `UI/Feedback`). Aucune vibration sur téléphone. |
| Qualité graphique basse, téléphone | Particules × 0,5, aurore et lumières d'ambiance coupées, une seule lumière (l'objet gagné). |

Budget PS5 et téléphone (Art Bible §55.3, `Config/ChestArena.Particles`) : 3 émetteurs actifs au plus en même temps, une émission ≤ 60 particules, ≤ 150 particules vivantes à tout moment ; 12 rayons au plus (pièces réutilisées) ; 2 Beams au plus (colonne, aurore) ; 2 PointLights animées au plus (coffre, objet gagné) en plus de celles de la grotte ; aucune boucle par image pour l'interface. Mesure au MicroProfiler au premier Play.

## 7. Ce qui change par rapport au code actuel (liste pour le Lead Luau)

Le code actuel (`Config/ChestArena`, `Utilities/ChestArenaRules`, `Controllers/ChestArenaController`, `client/ChestArena/*`) sert de base ; rien n'est réécrit de zéro.

1. **Durées** : aujourd'hui la scène dure ≈ 9,7 s (Commun) à ≈ 16,2 s (Divin, Limited) **sans** la transition (`Config.Timings`, commentaire du fichier). Les remplacer par l'horaire du §4 : **objet montré à 5,5 / 6,5 / 7,5 / 9 / 11 / 13 / 15 s depuis l'appui, transition comprise**. Test unitaire : `revealAt` = durée validée ± 0,05 s pour chaque rareté.
2. **Même début** : `ChestLookFrom = "Kind"` et `KindChest` complété pour **tous** les genres de coffre (Pin, Alpin, Sommet, Aurore, Clé de glace, glace du cadeau du jour) ; grotte en glace au départ même pour un objet Limited (`ChestArenaRules.Look`), sauf coffre Limited.
3. **Mouvements du coffre** : `land` (0,94 s) et `open` (1,05 à 1,85 s selon la rareté, `Config/ChestArenaMotion`) doivent devenir **les mêmes pour toutes les raretés** et tenir dans les plans 3 à 5 (chute 0,25 s, 3 tremblements qui accélèrent, tassement, saut du couvercle). À demander à l'Art (`tools/blender/anim_chest_arena.py`) ou à obtenir en jouant le clip du genre de coffre à vitesse ajustée.
4. **Couleur neutre jusqu'à l'escalier** : lueur du coffre à `LightOn`, `PedGlow`, `HaloRarity`, runes, teintes animées (`Cycles`) et `SetRarityColor` restent en **blanc de glace** jusqu'à la 1re marche (aujourd'hui la couleur de la rareté est posée dès l'ouverture).
5. **Nouvelle phase « Climb »** (escalier) et nouvelle forme de la roue : accélère (3,1 → 3,6), pleine vitesse pendant l'escalier, puis ralentit et s'arrête pile sur l'objet gagné. `WheelEase` actuelle (un seul élan qui ralentit) à remplacer par une courbe en 3 parties. Contrat `Types/ChestArena.ArenaPhase` à compléter (« Climb », et « Zoom » qui devient la plongée).
6. **Ondes de couleur** : un anneau Neon réutilisé qui s'élargit au sol à chaque marche ; socles des raretés dépassées qui pâlissent ; souffle retenu (lumières −40 %, sons baissés) seulement avant une marche qui arrive vraiment.
7. **Limited au milieu** : bascule glace → obsidienne **pendant** la scène, pièce par pièce selon la distance au socle (attributs `MET_Obsidian_*` déjà posés par la finition de l'Art sur la même grotte).
8. **Caméra** : rapprochement pendant les tremblements, à-coup et respiration (champ de vision), orbite pendant la roue, **plongée en arc** avec fin en légère contre-plongée (nouveau repère `CameraHero` à demander à l'Art, repli sur `CameraZoom`), secousse dont l'amplitude dépend de la rareté, respiration à la révélation.
9. **Léger ralenti** : horloge de la scène qui avance à 35 % pendant 0,4-0,6 s après l'explosion (tous les mouvements scriptés lisent cette horloge) et `ParticleEmitter.TimeScale` 0,35 → 1. Les durées validées sont du temps réel, ralenti compris.
10. **Explosions par rareté** : 7 recettes (§3, plan 10) avec l'émetteur d'explosion existant + 2 ajouts au plus (aurore du Divin en Beams, implosion du Limited) ; budgets du §6.
11. **Objet en 3D qui tourne** : aujourd'hui l'objet est une image (`BillboardGui`) au-dessus d'une pierre. Il faut le **modèle 3D de l'objet** (modèles du catalogue de l'Art, `assets/models/catalog/`) cloné sur le socle et tourné lentement ; repli si le modèle manque : médaillon de glace à deux faces avec l'image de l'objet. Budget : ~6 000 triangles restants pour les 8 objets (fiche d'import de l'arène) : pour les leurres, versions simplifiées ou médaillons.
12. **Son propre de l'objet** : boucle douce à la révélation, coupée à la fermeture ; source à définir avec l'Art (colonne « Son » des notes de prestige, Art Bible §55.4) ; à défaut, scintillement de la rareté.
13. **Vibrations** : l'arène n'en a aucune aujourd'hui. Ajouter les repères du storyboard en passant par `UI/Feedback` (impulsions déjà prévues). Note du créateur : **HapticService serait remplacé par HapticEffect** ; `UI/Feedback` utilise déjà `HapticEffect` (type Custom, courbe) avec repli sur `HapticService:SetMotor` : **à vérifier par le Lead sur PS5** (un défaut de `HapticEffect` est signalé sur le DevForum, d'où le repli). Les grondements continus (roue, plongée) demandent une courbe longue, pas une suite d'impulsions.
14. **Sons** : nouveaux repères (`[UiConfirm]`, `[WhooshIn]`, `[IceCrack]`, `[CaveAmbience]`, `[ChestDrop]`, `[ChestImpact]`, `[ChestRattle]` ×3, pulsation, `[LidBurst]`, `[ItemWhoosh]`, `[ItemLand]` en gamme, `[WheelSpin]`, `[WheelTick]`, `[ColorStep]` en gamme, `[DeepIceGroan]`, `[ObsidianSpread]`, `[WheelStop]`, `[DiveWhoosh]`, `[RarityBurst<Rareté>]`, `[IceShatter]`, `[SpecialIn]`, `[SpecialHit<Rareté>]`, `[RevealSting<Rareté>]`, `[ItemLoop]`) ; sons choisis par le créateur (banques libres de droits, sans chorale) ; étouffement pendant le ralenti. Les clés actuelles (`Config.ChestArena.Sounds`, `UI/FeedbackSounds`) servent de provisoire.
15. **Passer** : `Skip()` saute déjà à la révélation ; ajouter le fondu de 0,15 s, la couleur finale posée d'un coup (et l'obsidienne), l'explosion raccourcie sans ralenti, et la fin de la séquence spéciale.
16. **Ouverture rapide** : pas d'escalier (un seul changement de couleur, règle des 3 flashs par seconde), pas de ralenti ni de séquence spéciale ; si le créateur valide, grotte gardée ouverte entre deux coffres d'un lot (nouveau mode du contrôleur).
17. **Séquence spéciale** : `specialSeconds` devient une durée fixe par rareté (1,7 / 2,4 / 2,8 s) **incluse** dans le total validé (aujourd'hui elle s'ajoute, jusqu'à 4 s) ; repli sans R15 décrit au plan 11.
18. **Révélation** (`UI/RarityReveal`, côté ui-ux) : carte et titre à l'instant de l'objet (aujourd'hui 0,5 s après l'éclatement) ; rien d'autre ne change (zone libre au centre, boutons en bas).

## 8. Les 3 moments signature (pour le créateur)

1. **L'escalier des couleurs** : au milieu de la roue, toute la grotte monte d'une couleur à l'autre, marche après marche, avec un battement de cœur dans la manette à chaque marche et un souffle retenu avant chaque marche à partir de l'or : on ne sait jamais où elle va s'arrêter.
2. **La plongée au ralenti** : la caméra fond en arc sur l'objet gagné, l'explosion de sa rareté éclate, puis tout ralentit une demi-seconde, le son s'étouffe, et l'objet apparaît net sur son socle en tournant sur lui-même.
3. **La grotte qui gèle en noir** : quand on gagne un Limited, après un long silence, une onde d'obsidienne part du socle et noircit toute la grotte de glace, veines violettes allumées, avant même qu'on voie l'objet.

## 9. Questions au créateur (avant le code)

1. Valider le principe de l'**escalier des couleurs** (la rareté se dévoile marche par marche au milieu de la roue).
2. ~~**Rond** passe aussi la scène, ou seulement Croix ?~~ Tranché : **Rond seulement** (DEC-160 point 5).
3. **Lots de coffres** : garder la grotte ouverte d'un coffre à l'autre (§5) au lieu des bandes ?
4. **Séquences spéciales** (plan 11) : les trois pistes (braise, aurore, éclipse) sont-elles un bon point de départ pour les scénariser ensemble ?
