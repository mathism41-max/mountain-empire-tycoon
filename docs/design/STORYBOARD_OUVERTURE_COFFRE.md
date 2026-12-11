# Storyboard : refaire l'ouverture du coffre (version courte et version longue)

Auteur : art-blender-artist, 2026-12-11. Statut : **document à valider par le créateur avant tout code** (aucun code, aucun Blender, aucun envoi).
Objectif du créateur : monter la note du jeu vers 8/10 (DEC-161) avec une ouverture de coffre plus belle **et** qu'on peut rejouer 100 fois sans se lasser.
Planche visuelle (croquis, pas un rendu du jeu) : `docs/design/storyboard-coffre.png` (générée par `tools/blender/make_storyboard_coffre.py`).

## 0. À lire d'abord : ce que ce document change

Le jeu a déjà une ouverture complète, validée par le créateur (DEC-160) : 5,5 s (Commun) jusqu'à 15 s (Limited), avec « l'escalier des couleurs », décrite dans `docs/ui/STORYBOARD_COFFRE.md`. À ce moment-là, le créateur avait dit que « 3 s est trop court pour cette animation ».

La demande d'aujourd'hui est différente : **une version courte d'environ 3 s pour Commun, Rare et Épique, une version longue de 6 à 8 s pour Légendaire, Mythique et Divin**. Ce n'est donc **pas une contradiction cachée, mais un changement de durées** : si le créateur dit oui, les durées de DEC-160 sont remplacées (point à confirmer, question 1). Le 3 s d'aujourd'hui n'est pas l'ancienne animation compressée : c'est une animation **pensée pour durer 3 s** (on garde les meilleurs gestes, on enlève l'attente).

Ce qu'on garde de DEC-160 : le décor (grotte de glace), le coffre du genre acheté (il n'annonce rien), les 8 objets en cercle, la roue, l'escalier des couleurs (en version longue), le bouton « Passer » sur Rond, les lots de coffres sans noir entre deux, les réglages d'accessibilité. Rien n'est supprimé : l'ancienne version longue peut rester en réglage « Cinématiques complètes » (question 1).

## 1. Principes (pourquoi ça se rejoue 100 fois)

1. **Le début est le même pour tout le monde** (0 à 1,5 s) : le joueur s'habitue à un rythme sec. Rien n'annonce la rareté avant la fin de ce début.
2. **Chaque seconde a un rôle** : un son, une vibration, un changement visible. Pas de « temps mort » : l'attente est faite de mouvement (la roue), pas de silence.
3. **Plus c'est rare, plus on ajoute des étages**, on ne rallonge pas le même plan. Commun = 1 geste ; Légendaire = l'escalier des couleurs ; Mythique et Divin = l'escalier + un moment « type animé ».
4. **L'objet gagné reste lisible** : nom et rareté en gros, sur un fond calme, et il **reste à l'écran jusqu'au choix du joueur** (ses boutons). Dans un lot de coffres : au moins 1,2 s avant le coffre suivant (Rond pour passer plus vite).
5. **Aucun truc visuel** (voir §6).

Conventions : t = 0 à l'appui sur « Ouvrir ». « Objet lisible » = le nom, la rareté et les boutons sont affichés (c'est la durée annoncée). Vibrations : intensité de 0 à 1, durée en millisecondes, manette seulement (réglages de `UI/Feedback`). Les couleurs sont celles de `Config/Rarities` (Commun vert, Rare bleu, Épique violet #9650C8, Légendaire or, Mythique rouge, Divin nacre arc-en-ciel doré, Limited violet nuit). Avant la couleur gagnée, la lumière est le **blanc de glace** (#DDF4FF).

### Les 4 sons retenus par le créateur, et où ils vont

| Son retenu | Où il joue |
|---|---|
| **Souffle de la caméra** | à l'appui (aspiration, 0,00 s) ; à la plongée sur l'objet (un peu plus aigu) ; en version « type animé », sur la pluie de traits |
| **Craquement de glace** | quand la ligne de glace se fend (0,15 s) ; en long, un craquement grave (même son, joué plus lentement) avant l'obsidienne du Limited |
| **Chute du coffre** | de 0,55 s à l'impact (0,80 s) ; les deux tremblements : même son, très bas et très court (coups sourds) |
| **Tic de la roue** | à chaque objet qui passe devant la caméra, de plus en plus espacés quand la roue ralentit ; le dernier tic est le « clac » d'arrêt ; en version longue, le même tic **un ton plus haut à chaque marche** de l'escalier |

Déjà branchés dans le jeu et gardés : les **sons de révélation** (Shimmering pour Commun/Rare, Level Up 08 pour Épique/Légendaire, Magic Boom pour Mythique/Divin, Epic Hybrid Logo pour Limited), calés sur leur impact mesuré : l'explosion tombe pile sur leur « boum ».

**Manques à dire honnêtement** : aucun son retenu pour le **couvercle** ni pour le **ding de couleur** (`assets/audio/candidats/coffre/PISTES_ROBLOX.md`). En attendant : couvercle = chute du coffre aiguë + souffle ; ding de couleur = le tic de la roue monté d'un ton. À écouter par le créateur ; aucun agent n'a écouté ces pistes.

## 2. Le début commun (0 → 1,5 s), identique pour les 7 raretés

| Temps | Ce qu'on voit et la caméra | Son | Vibration | Lumière et couleur |
|---|---|---|---|---|
| 0,00 → 0,15 | Le bouton s'enfonce, l'image se resserre vers le centre jusqu'au noir. Caméra du monde. (Dans un lot, **pas de noir** : le coffre précédent remonte.) | Souffle de la caméra (aspiration) | 0,25 / 40 ms | Blanc de glace |
| 0,15 → 0,40 | Sur le noir, une ligne de lumière bleu glace traverse l'écran, quelques éclats de givre. | Craquement de glace | 0,3 / 60 ms | Ligne blanc-bleu |
| 0,40 → 0,55 | La grotte s'ouvre à partir de la ligne. Caméra large et haute. | (le son du craquement finit) | — | Grotte en blanc de glace |
| 0,55 → 0,80 | Le coffre (celui du genre acheté) tombe d'un coup sur le socle hexagonal. La caméra descend vers lui. | Chute du coffre, impact à 0,80 s | à l'impact : 0,6 / 120 ms | Neige au pied (8 particules) |
| 0,80 → 1,05 | Deux tremblements vifs (0,90 s et 1,00 s), un filet de lumière dans les fentes. Léger rapprochement de la caméra (champ 50° → 45°). | Coups sourds (chute très basse) | 0,3 puis 0,4 / 80 ms | Filet blanc |
| 1,05 | Le couvercle saute, colonne de lumière blanche jusqu'au plafond. À-coup de caméra (−4° en 0,08 s). | Couvercle (provisoire, voir ci-dessus) | 0,7 / 150 ms | Colonne blanche (pas un flash) |
| 1,05 → 1,45 | Les 8 objets jaillissent en arcs (25 ms d'écart), les socles montent du sol, chaque objet se pose en rebondissant. La caméra recule vers le plan large. La roue démarre à 1,20 s. | Souffle léger par objet ; ding de pose en gamme (provisoire) | tap 0,15 / 30 ms tous les 2 objets, puis grondement 0,15 → 0,3 | Objets sans couleur (blancs) |

Les 7 autres objets du cercle sont des leurres tirés **selon les chances affichées** du coffre (déjà le cas dans le code).

## 3. Version COURTE : Commun, Rare, Épique (2,6 / 3,0 / 3,4 s)

Après le début commun, tout tient en 4 gestes : la roue tourne, **un seul fondu** vers la couleur gagnée, la roue s'arrête, l'explosion.

| Plan | Commun | Rare | Épique | Ce qu'on voit et la caméra | Son | Vibration |
|---|---|---|---|---|---|---|
| Roue | 1,2 → 2,05 | 1,2 → 2,3 | 1,2 → 2,6 | Les 8 objets tournent, caméra en plan large avec une petite orbite. | Tic de la roue à chaque objet, de plus en plus espacés | grondement 0,15 → 0,3 |
| Fondu de couleur (0,2 s) | 1,6 | 1,85 | 2,15 | **Toute la grotte** passe en douceur du blanc de glace à la couleur gagnée (vert, bleu, violet) ; un anneau de couleur court sur le sol. C'est le seul changement de couleur : pas d'escalier. | un tic plus haut (provisoire) | 1 tap 0,35 / 60 ms |
| Arrêt (« clac ») | 2,05 | 2,30 | 2,60 | La roue s'arrête pile sur l'objet gagné, les autres pâlissent. | dernier tic, plus franc | 0,4 / 60 ms |
| Plongée (0,2 s) | 2,05 → 2,25 | 2,3 → 2,5 | 2,6 → 2,85 | La caméra fond sur l'objet (champ 50° → 34°), léger roulis de 3° qui se redresse. | Souffle de la caméra | rampe 0,2 → 0,6 |
| Explosion | 2,25 | 2,50 | 2,85 | Explosion propre à la rareté (voir §5). Sans flash blanc : seulement la couleur. | Son de révélation de la rareté | selon la rareté (0,5 / 150 ms à 0,7 / 220 ms) |
| Objet lisible | 2,6 | 3,0 | 3,4 | L'objet en 3D tourne lentement ; **rareté en gros** puis **nom**, boutons en bas. Reste jusqu'au choix. Épique : un petit ralenti de 0,2 s après l'explosion. | — (le son de révélation finit) | 0,2 / 60 ms à l'apparition du nom |

Ce qui change par rareté : la couleur, la forme de l'explosion (Commun : gerbe de flocons verts ; Rare : étoile d'éclats de glace bleue ; Épique : spirale d'étincelles violettes), la force de la secousse (0,06 / 0,09 / 0,12 stud), et 0,4 s de plus à chaque cran.

## 4. Version LONGUE : Légendaire, Mythique, Divin (6 / 7 / 8 s), Limited (8,5 s)

Même début, puis **l'escalier des couleurs** (celui que le créateur a validé) : la grotte monte de couleur en couleur, une marche toutes les 0,4 s, jusqu'à la rareté gagnée. Un souffle retenu (lumières −40 %, sons étouffés) précède les marches or, rouge et divin.

| Plan | Légendaire | Mythique | Divin | Limited |
|---|---|---|---|---|
| Escalier : marches Commun, Rare, Épique | 1,5 → 2,7 | 1,5 → 2,7 | 1,5 → 2,7 | 1,5 → 2,7 |
| Marche or (précédée d'un souffle retenu de 0,25 s) | 2,95 → 3,45 | 2,95 → 3,45 | 2,95 → 3,45 | 2,95 → 3,45 |
| Marche rouge (souffle retenu 0,25 s) | — | 3,7 → 4,2 | 3,7 → 4,2 | 3,7 → 4,2 |
| Marche divine, arc-en-ciel doré (souffle retenu 0,25 s) | — | — | 4,45 → 4,95 | 4,45 → 4,95 |
| Limited : la grotte gèle en noir (souffle retenu + onde d'obsidienne) | — | — | — | 5,2 → 6,0 |
| La roue ralentit, « clac » d'arrêt | 4,2 | 4,85 | 5,5 | 6,3 |
| Plongée sur l'objet | 4,2 → 4,75 | 4,85 → 5,3 | 5,5 → 5,9 | 6,3 → 6,7 |
| **Explosion** (1 flash blanc doux) | 4,75 | 5,3 | 5,9 | 6,7 |
| Ralenti léger (0,5 s) | 4,75 → 5,25 | 5,3 → 5,8 | 5,9 → 6,4 | 6,7 → 7,2 |
| Moment « type animé » (voir §7) | — (sobre, V1) | 5,3 → 6,5 | 5,9 → 7,2 | 6,7 → 7,9 |
| **Objet lisible** (nom + rareté + boutons) | **6,0** | **7,0** | **8,0** | **8,5** |

Détail des gestes (valables pour les 4) :

| Plan | Ce qu'on voit et la caméra | Son | Vibration | Lumière et couleur |
|---|---|---|---|---|
| Marche | Un anneau de couleur part du socle et court sur le sol, puis monte dans les arches. À-coup de champ −2° puis respiration ; dès l'or, micro-secousse. Les socles des raretés dépassées pâlissent. | Tic de la roue un ton plus haut à chaque marche (provisoire) | battement de cœur (2 coups, 0,35 puis 0,5) | La grotte prend la couleur de la marche |
| Souffle retenu | La roue continue, la lumière baisse, la caméra s'immobilise. N'arrive **que** si la marche suivante arrive vraiment. | Tous les sons baissent | rien | lumières −40 % |
| Limited : l'obsidienne | Onde sombre qui noircit sol, runes, arches ; veines violettes. | Craquement de glace joué lentement | roulement 0,5 / 600 ms | Violet nuit |
| Arrêt et plongée | Comme la version courte, mais la roue ralentit plus longtemps (0,65 à 0,8 s) pour que le suspense retombe doucement. | Tic (clac) puis souffle de la caméra | 0,4 / 60 ms puis rampe 0,2 → 0,6 | — |
| Explosion | Explosion de la rareté (§5) + **1 seul flash blanc doux** (quelques images, puis la couleur), secousse de 0,16 à 0,25 stud. | Son de révélation (Level Up 08, Magic Boom, Epic Hybrid Logo) | 0,8 / 260 ms à 1,0 / 200 ms + 0,6 / 200 ms | Flash blanc → couleur |
| Objet lisible | L'objet net, qui tourne ; rareté criée en gros, nom dessous. Rien d'autre ne bouge (respiration de caméra ±2°). | — | 0,2 / 60 ms | Socle et objet dans la couleur |

Ce qui change par rareté : le nombre de marches (4, 5, 6, 7), l'explosion (Légendaire : pluie de paillettes d'or ; Mythique : onde de choc rouge et braises ; Divin : rayons arc-en-ciel et aurore ; Limited : implosion puis explosion), le ralenti (0,5 s, puis 0,6 s au Divin et au Limited), la longueur du moment final.

## 5. Explosions (inchangées, déjà dans le jeu)

Commun gerbe verte (12 particules) ; Rare étoile bleue (18) ; Épique spirale violette (24) ; Légendaire paillettes d'or (32) ; Mythique onde de choc rouge et braises (40) ; Divin prisme et aurore (48) ; Limited implosion puis explosion (48). Budget PS5 et téléphone inchangé (Art Bible §55.3) : une émission de 60 particules au plus, 150 vivantes au plus, 12 rayons.

## 6. Contraintes et comment on les respecte

| Contrainte | Comment |
|---|---|
| **1 flash blanc doux au plus** | Version courte : aucun flash blanc (seulement la couleur). Version longue : un seul, à l'explosion, quelques images puis la couleur (déjà : `Flash.whiteSeconds`). Le coup final du moment « type animé » est **coloré, pas blanc**. La colonne du couvercle est une lumière fixe, pas un flash. Au plus 2,5 changements de couleur par seconde. |
| **« Réduire les mouvements »** | Plus de secousse, d'à-coup, d'orbite, de ralenti ni de plongée : la caméra **coupe** (coffre, plan large, objet). La roue est arrêtée d'emblée, l'escalier devient **un fondu de couleur de 0,15 s**, le moment « type animé » devient un fondu de couleur avec le mot de la rareté. Durée : environ 2,5 s (courte) et 4 s (longue). |
| **« Réduire les flashs »** | Pas de blanc : l'explosion monte lentement, les marches sont des fondus de teinte, le fondu de « Passer » va vers le noir. |
| **Lisible sur un téléphone** | L'objet gagné occupe un tiers de la hauteur de l'image ; la rareté est le plus gros texte de l'écran ; le nom est en dessous, sur un fond uni ; les boutons font au moins la taille tactile habituelle (ui-ux). La plongée serre le cadre : sur petit écran, on ne voit plus que l'objet. Aucune vibration sur téléphone ; particules × 0,5 en qualité basse. |
| **L'objet reste lisible** | Il reste affiché jusqu'au choix du joueur (coffre seul). Dans un lot : au moins 1,2 s (au lieu de 0,5 s aujourd'hui), « Passer » (Rond) pour aller plus vite. |
| **Pas de hasard truqué** | Le résultat est **tiré par le serveur avant** l'animation ; elle ne le change jamais. Interdits : fausse marche d'escalier (une couleur qui monte puis retombe), roue qui dépasse l'objet gagné puis revient, « presque Légendaire » joué exprès, souffle retenu qui ne mène à rien. Les leurres suivent les chances affichées. Les chances de chaque objet restent affichées **avant l'achat** (DEC-134) ; proposition : rappeler « chance : 1 sur X » en petit sous le nom à la révélation. |
| **Passer** | Déjà en place : Rond, l'objet est montré en moins de 0,6 s (fondu 0,15 s + explosion courte 0,4 s). |

## 7. Trois variantes pour le moment de la révélation (le créateur choisit)

Le « moment de la révélation » = ce qui se passe entre l'arrêt de la roue et l'objet lisible. La planche (§4) les montre côte à côte.

- **V1 « La plongée »** : la roue s'arrête (clac), la caméra fond sur l'objet gagné, l'explosion éclate, l'objet apparaît net et tourne. C'est ce qui existe, resserré. Coût : 0 jour de plus. Sobre et efficace ; je la propose pour Commun, Rare, Épique et Légendaire.
- **V2 « Les autres se brisent »** : après le clac, les 7 autres objets **éclatent en glace d'un coup** (en cascade, craquement de glace), le gagnant reste seul dans la lumière, la caméra avance doucement, puis l'explosion. Très lisible sur téléphone (il ne reste que l'objet) et satisfaisant. Coût : environ +1 jour.
- **V3 « Type animé »** (inspirée de la vidéo de référence que le créateur a aimée) : le fond se noircit autour de l'objet, une **pluie de traits lumineux** accélère, on **coupe en gros plan** (bandes de cinéma), un **grand coup en croissant** de la couleur de la rareté traverse l'écran et **tranche le mot de la rareté** en lettres espacées (« M Y T H I Q U E »), pose finale sur fond de couleur. Un seul flash blanc doux, coup final coloré. Elle remplit la place de la « séquence spéciale » de DEC-116 (1,2 s) **sans** personnage. Coût : environ +2,5 jours (dont ½ jour d'interface pour le mot). Je la propose pour **Mythique, Divin et Limited**.

Ma recommandation : **V1 pour les 4 premières raretés, V3 pour les 3 plus rares** (plus c'est rare, plus on ajoute un étage). Si le budget est serré : V1 partout, et V2 à la place de V3 pour Mythique et Divin.

Le geste d'un personnage R15 (DEC-115, DEC-116) reste un projet séparé, à scénariser avec le créateur : il viendrait **en plus** de V3 ou à sa place, et pourrait rallonger Mythique et Divin d'environ 2 s (question 3).

## 8. Ce qui existe déjà et ce qui est à faire

Lu dans `Config/ChestArena`, `Controllers/ChestArenaController`, `Utilities/ChestArenaRules` (lecture, rien modifié).

| Élément | État |
|---|---|
| Grotte, socle, 8 socles, coffre du genre acheté, roue, escalier des couleurs, plongée, explosions par rareté, ralenti, flash, rayons, aurore, braises | **Existe** (horaires de DEC-160 : 5,5 à 15 s) |
| Version enchaînée de 3 s par coffre (un seul changement de couleur, sans noir) | **Existe** (`Chain`) : c'est la base de la version courte |
| « Passer » (Rond, < 0,6 s), « Réduire les mouvements » (≈ 4 s), « Réduire les flashs », effets, qualité basse | **Existe** |
| Vibrations : clés IceCrack, Impact, Rattle, Lid, ItemLand, WheelRumble, Heartbeat, WheelStop, Dive, SpecialHit, une par rareté à l'explosion | **Existe** (à recaler sur les nouveaux temps) |
| Sons de révélation par rareté, calés sur leur impact | **Existe et branché** |
| Les 4 sons retenus (chute, glace, tic, souffle) | **Manque** : les emplacements existent mais sont **vides** (`Sounds`, `id` vide) ; envoi Open Cloud après le « oui » du créateur |
| Nouveaux horaires : début commun 1,5 s, deux familles (courte / longue), durées 2,6 à 8,5 s | **À faire** |
| Escalier condensé (marches 0,4 s, souffles retenus de 0,25 s) sur le début raccourci | **À faire** (réglages + tests des horaires) |
| Objet lisible plus longtemps en lot (1,2 s), rappel « chance 1 sur X » | **À faire**, petit |
| Réduire les mouvements : 2,5 s (court) et 4 s (long) | **À faire**, petit |
| V2 (les autres se brisent) | **À faire** si choisie |
| V3 (type animé : traits, gros plan, croissant, mot tranché, pose finale) | **À faire** si choisie |
| Geste R15 (Mythique, Divin, Limited) | **Hors de ce document** (DEC-116) |

Estimation en jours de code (Lead Luau sauf indication) :

| Lot | Jours |
|---|---|
| A. Version courte et longue en V1 (horaires, tests, vibrations recalées, rappel des chances, Réduire les mouvements) | 2 |
| A'. Branchement des 4 sons + réglage des volumes (après le « oui » pour l'envoi) | 0,5 |
| A''. Interface de la carte (rareté en gros, lisible sur téléphone) : ui-ux | 0,5 |
| Play de validation en qualité haute et basse + mesures (QA) | 0,5 |
| **Total A (le minimum)** | **3,5** |
| B. + V2 (les autres se brisent) | +1 |
| C. + V3 (type animé), dont ½ jour ui-ux | +2,5 |
| Geste R15 (Art + Lead) | à chiffrer à part (environ 4) |

Recommandation complète (A + V3) : environ **6 jours**, avant le gel du 26/12. L'Art n'a **rien à modéliser** pour A, B et C (tout est fait avec le décor et les effets déjà là).

## 9. Questions au créateur (3 au plus)

1. **Durées** : on remplace les durées de DEC-160 (5,5 à 15 s) par celles-ci (≈ 3 s et 6 à 8,5 s) ? Et l'ancienne version longue, on la garde en réglage « Cinématiques complètes » (sans coût de code) ou on la retire ?
2. **Révélation** : V1, V2 ou V3 ? Ma recommandation : V1 pour Commun à Légendaire, V3 pour Mythique, Divin et Limited.
3. **Geste du personnage (R15)** : on le garde pour plus tard et on sort avec V3 seul, ou on prévoit déjà ~2 s de plus pour Mythique et Divin ?

## Décisions du créateur (2026-12-11, 21 h 32)
1. Toutes les ouvertures durent **environ 8 s ou plus**, Commun, Rare et Épique compris (la longueur de la cinématique Limited actuelle est la bonne). La version courte de 3 s est abandonnée ; les durées de DEC-160 restent la référence, plutôt vers le haut.
2. Révélation **« type animé » (V3) pour Légendaire, Mythique et Divin** (et Limited) ; V1 « la plongée », allongée, pour Commun, Rare et Épique.
3. Geste du personnage : **l avatar du joueur** fait une pose pendant la séquence animée (Légendaire, Mythique, Divin, Limited) ; choix du créateur à 22 h 42 (« Fais » sur la recommandation).

### Mise à jour du créateur (2026-12-11, 22 h 52)
- Chaque rareté est **allongée d'environ ×1,2 à ×1,5**. Tout reste passable, mais la plupart des joueurs regarderont l'animation en entier (sauf quand on enchaîne les coffres).
- Le **« type animé » (V3) est reporté à plus tard**, à creuser ; le geste de l'avatar, lié à V3, part avec lui. Pour la sortie, toutes les raretés utilisent **V1 « la plongée »**, allongée, avec plus d'étages pour les plus rares.
- Durées de travail proposées par le Studio Director (au milieu de la fourchette, environ ×1,35 sur une base de 8 s) : Commun 8 s, Rare 9 s, Épique 10 s, Légendaire 11,5 s, Mythique 13 s, Divin 14,5 s, Limited 15 s. Le bouton « passer » reste dispo dès 1,5 s, et une version courte sert seulement à l'ouverture en série.
