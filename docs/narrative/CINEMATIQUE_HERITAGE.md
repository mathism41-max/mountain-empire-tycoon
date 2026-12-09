# Cinématique « L'héritage de Steve » : découpage plan par plan (DEC-109)

Propriétaire : narrative-designer · Relecteur : Studio Director · Date : 2026-12-09 · Statut : **généré** (document seulement ; rien n'est en jeu).

**Sources** :
- DEC-108, DEC-109 et DEC-104 (filtres d'image) ;
- `docs/reports/point-tuto-scenario-2026-12-09.md` (grande réparation du téléski vers 9 min) ;
- `docs/reports/point-cinematique-heritage-2026-12-09.md` (musique, 10 risques, plan de travail) ;
- format des planches : `docs/narrative/CINEMATIQUE_OUVERTURE_V2.md` ;
- moteur : `src/shared/Config/CinematicShots.luau` et `src/shared/Utilities/ShotRules.luau`.

**Légende** :
- **[Script]** : script validé par le créateur (DEC-109), gardé tel quel sur le fond ;
- **[Studio]** : choix du Studio Director (musique) ;
- **[Interprétation]** : lecture proposée d'un point du script ;
- **[Ajout]** : détail proposé ici, à valider.

**Originalité** : personnages, lieux, gestes et sons sont propres à Mountain Empire. Le procédé « hier puis aujourd'hui, avec le même geste » est une grammaire générale du montage. Rien n'est repris d'un autre jeu, d'un film ou d'un livre.

---

## 0. En bref

| | |
|---|---|
| **Quand** | Juste après la **grande réparation du téléski de Steve** (3e étape payée, vers 9 min). Le serveur répare **avant** le lancement : la cinématique ne décide de rien (risque 8). |
| **Durée** | **45,0 s** en 8 plans [Script]. Les limites de plan peuvent glisser de ± 0,5 s pour tomber sur la musique (§3). |
| **Vue par** | Le seul joueur concerné. La station continue de tourner : Léa sert, les clients skient (D12). |
| **Texte à l'écran** | **Un seul** : « Il y a 30 ans… » / "30 years ago…" [Script]. Aucune voix, aucun sous-titre. |
| **Passable** | Toujours, par le chemin de sortie commun (risque 8 : fondu au noir de 0,5 s, état final identique). |
| **Remplace** | La cinématique de 21 s rejouée à la réparation (DEC-108). Repli au gel du 14/12 au soir : DEC-109. |
| **Idée de mise en scène** | **Le passé arrive par des fondus**, comme un souvenir. **Le présent repart sur des coupes franches**, calées sur les accents du son. Les deux époques **riment** : même boulon (plans 3 et 6), même levier (plans 5 et 7), même pylône (plans 5 et 6). |

---

## 1. Vocabulaire de la planche

### 1.1 Repères (notation de ShotRules, ce n'est pas du code)
- `at("Sujet", x, y, z)` : studs dans le repère du sujet. x va à sa droite, y vers le haut, **z derrière lui** (un z négatif est devant). La position du sujet est son pied, au sol, sauf mention contraire.
- `valley(x, z, y)` : x et z en mètres dans le repère de la vallée, y en studs au-dessus du sol.
- Toutes les valeurs de caméra sont des **propositions à caler en Studio** par le Lead, comme pour l'ouverture.

**Sujets nouveaux, fournis par la scène client** (proposition : `client/Cinematic/HeritageScene`) :

| Sujet | Où | Face (−Z) |
|---|---|---|
| `TBarFoot` | Pied du **mât de la poulie motrice** du téléski de Steve (gare aval de la ligne `EmileTBar`), au sol | Vers l'aval, côté file et levier. +Z = la ligne qui monte |
| `Bolt` | Tête du **boulon du palier de la poulie**, sur le mât, à environ 3,8 studs du sol (proposition : `at("TBarFoot", 0, 3.8, -0.7)`) | Vers la personne qui le serre |
| `Lever` | Pied du **levier de commande**, sur le flanc de la cabane moteur, à gauche du mât (proposition : `at("TBarFoot", -5, 0, -1.5)`) | Vers la personne qui le tire |
| `Counter` | Le **guichet d'accueil**, `ValleyTemplate.Spots.Counter`, soit (20, −60) m, cran 0 | Vers le parking (aval) |
| `Bench` | Place du **banc de Steve**, devant le guichet (proposition : `at("Counter", 4, 0, -4)`) | Vers l'aval |
| `OldWindow` | Centre de la vitre de la **fenêtre du vieux chalet** (choix du bâtiment : question Q2) | Vers l'extérieur, côté téléski |

Personnages au boulon : Steve jeune (plan 3), puis la copie de l'avatar (plan 6), les pieds à `at("Bolt", 0.2, -3.8, -1.7)`, tournés vers +Z (vers le mât).

### 1.2 Courbes de caméra (celles de ShotRules)
- **Coup** : départ très rapide, long freinage.
- **Glisse** : départ doux, freinage très long.
- **Dérive** : vitesse constante, lente.
- **Fixe** : caméra immobile.

Ici, **aucun Coup** : la cinématique est calme. Aucun roulis, sauf 0 à 2° indiqués.

### 1.3 Transitions
| Nom | Ce qu'on voit | Réglage proposé |
|---|---|---|
| **Fondu au noir (FN)** | L'image descend au noir, puis remonte | Noir opaque à 100 %. Le noir n'est pas un flash : il est sans danger pour les yeux |
| **Fondu flou (FF)** | L'image se brouille doucement, la coupe a lieu au plus flou, puis l'image suivante se précise. C'est notre **fondu enchaîné** | `BlurEffect.Size` de 0 à 20, puis de 20 à 0 ; un voile de la couleur de l'étalonnage monte à 25 % au même moment. La coupe tombe au milieu, sur la grille de 0,25 s |
| **Fondu sur place (FP)** | La caméra ne bouge pas ; le monde change sous nos yeux (lumière, neige, personnages) | Transparence des accessoires de 0 à 1 (ou de 1 à 0) et lumière interpolées en 0,5 s |
| **Coupe (C)** | Coupe franche, toujours sur un accent du son | Seulement **dans** un plan du présent (plans 5 et 7), jamais entre deux époques |

**Pourquoi un fondu flou et pas un vrai fondu enchaîné** : Roblox n'a qu'une caméra. Il ne peut pas mélanger deux images prises de deux endroits. Le fondu flou en donne l'effet sans saut visible.
**Repli** : si le flou n'est pas disponible sur un appareil, le FF devient un fondu au noir de même durée.

### 1.4 Zone sûre (tous formats)
Roblox garde l'angle de vue **vertical**. Une tablette en 4/3 voit donc **75 %** de la largeur du 16/9, et un téléphone en 19,5/9 en voit **122 %**.

**Règle** : chaque élément clé reste dans un rectangle centré qui fait :
- **44 % de la largeur du 16/9**, soit les 60 % centraux du 4/3 ;
- **60 % de la hauteur visible**, entre les bandes noires.

Dans les planches, les positions sont données en écart au centre : x de −22 à +22 %, y de −30 à +30 %, le négatif étant à gauche et en haut.

**Avec cette règle, aucun élargissement en 4/3 n'est nécessaire.**
- Le risque 7 prévoyait d'élargir le champ en 4/3. Cela rapetisserait l'enfant (plan 3c) et la silhouette (plan 8b). Je propose de **ne pas élargir** et de vérifier plutôt chaque sujet clé avec `WorldToViewportPoint`.
- **Deux plans ont un léger zoom selon le format**, parce que leur sujet est petit :
  - **3c (l'enfant)** : angle de vue × 0,92 sur les écrans de 2:1 et plus (téléphones) ;
  - **8b (la silhouette)** : angle de vue × 0,95 en 4/3 et × 0,9 au-delà de 2:1.

**Bandes noires** : 10 % en haut et en bas en 16/9 et en 4/3, 3 % sur les écrans de 2:1 et plus (sinon l'image d'un téléphone devient une fente). Elles disparaissent sous le noir final.

---

## 2. Planche plan par plan

Total des coupes et changements de plan : 12,0 · 15,25 · 18,0 · 25,0 · 27,25 · 31,0 · 36,0 · 38,25 · 39,75 · 42,0 · 43,25 s. Il y a toujours au moins 1 s entre deux coupes, et au plus 2 coupes par seconde (`ShotRules.MinCutGap`).

### Plan 1 « Il y a 30 ans… » (0,0 → 5,0 s) [Script]

| | |
|---|---|
| **Temps** | 0,0 : noir total. 0,25 : **1re note de piano**. 1,0 : le texte entre en fondu (0,75 s). 1,75 à 3,75 : il est tenu. 3,75 à 4,5 : il sort en fondu (0,75 s). 4,0 : l'ambiance du plan 2 arrive avant l'image (son « en avance »). 4,5 à 5,0 : noir sans texte |
| **Cadrage** | Écran noir. Derrière le noir, la caméra est déjà posée au **départ du plan 2** (Fixe), pour que le décor ait le temps de se charger (risque 3) |
| **Texte** | « Il y a 30 ans… » / "30 years ago…". Blanc cassé (#F4F1EA), petit (environ 3,5 % de la hauteur de l'écran), centré, un peu sous le milieu, police du « Carnet de Steve » (DEC-076, choix de l'UI/UX). **Nouveau style « Fondu »** (ni Mots 12 ni Rebond 12) : entrée et sortie en fondu, sans mouvement |
| **Lumière** | Aucune (noir) |
| **Animations** | Aucune |
| **Sons** | Le piano seul (« My Mother B »). À partir de 4,0, l'ambiance du plan 2 monte de −24 à −12 dB : vent léger, ronron lointain du téléski, rires très lointains |
| **Transition** | **Fondu depuis le noir** de 5,0 à 6,5 s (plan 2) |

### Plan 2 « La station de Steve » (5,0 → 12,0 s) [Script]

| | |
|---|---|
| **Temps** | 5,0 à 6,5 : **l'image se révèle comme une vieille photo** [Ajout], d'abord surexposée et chaude, puis elle se pose. 6,0, 8,25 et 10,5 : rires lointains. De 6,5 à 11,5, la caméra descend. 10,0 : **Steve jeune** devient lisible, petit, au pied du mât, en train de travailler. 11,75 à 12,25 : fondu flou |
| **Sujet** | La vallée vivante, puis la gare aval du téléski de Steve |
| **Caméra** | Plan `H2`, sans coupe (`cut = false` : la caméra est déjà là). **Glisse** (départ doux, `soft` 0,35) de 5,0 à 12,0 en passant par 3 points : `valley(-5, -125, 90)` → `valley(10, -70, 40)` → `at("TBarFoot", 12, 8, -24)`. Le regard va de `valley(25, 10, 5)` à `at("TBarFoot", 0, 4, 0)`. Angle de vue de 55° à 45°. Roulis 0° |
| **Profondeur de champ** | Aucune jusqu'à 10,0, puis un léger flou au loin (`FarIntensity` 0,15), net sur la gare |
| **Zone sûre** | La ligne du téléski et la gare aval entre x 0 et +15 %. Steve à x −5 %, y +10 % à partir de 10,0 |
| **Lumière** | Étalonnage **G1 « Photo dorée »** (§4). Révélation : `ColorCorrection.Brightness` de +0,35 à +0,04 et `Saturation` de −0,6 à −0,35, de 5,0 à 6,5 |
| **Ce qu'on voit** | La piste de Steve damée, 8 à 10 skieurs qui descendent, le téléski qui tourne avec des skieurs sur les perches, de la fumée sur la cheminée de la buvette, le guichet ouvert avec 3 clients. **Cadre tourné vers le téléski et la buvette** : la gare historique et le vieux télésiège restent hors champ, sinon on verrait leurs ruines dans le passé |
| **Animations** | Steve jeune : `Heritage_EmileYoung_TightenBolt` en boucle, vu de loin. Skieurs : accessoires déplacés par la scène, avec `Heritage_Skier_TBarRide` sur les perches |
| **Sons** | Vent léger de jour, ronron et cliquetis du téléski (en boucle), glisse de skis, rires lointains (sans mots), petite cloche du guichet à 9,0 |
| **Transition** | **Fondu flou FF1** de 11,75 à 12,25, coupe à 12,0, voile doré à 25 % |

### Plan 3 « Les mains de Steve » (12,0 → 18,0 s) [Script]

Trois sous-plans : les mains, le sourire (sans coupe), puis l'enfant.

| Sous-plan | Temps | Cadrage et mouvement | Ce qui se passe |
|---|---|---|---|
| **3a Les mains** (`H3a`, coupe sous le flou) | 12,0 → 13,75 | **Gros plan** de côté, sur les mains de Steve serrant le boulon avec une clé. Caméra en **Dérive** de `at("Bolt", 1.3, 0.3, -1.9)` à `at("Bolt", 1.2, 0.25, -1.7)` : elle avance de 0,2 stud. Regard sur `at("Bolt", -0.1, -0.05, -0.2)`. Angle de vue de 32° | 12,5 : 1er quart de tour (« cronk »). 13,25 : 2e quart de tour. 13,6 : il relâche la clé et lève la tête |
| **3b Le sourire** (`H3b`, sans coupe) | 13,75 → 15,25 | **Glisse** qui monte des mains au visage, de `at("Bolt", 1.2, 0.25, -1.7)` à `at("Bolt", 2.3, 1.5, -0.3)`. Le regard passe du boulon aux yeux, `at("Bolt", 0.2, 1.3, -1.7)`. Angle de vue de 32° à 36° : visage de trois quarts face | 14,25 : **il sourit** (changement de visage, voir §6) et tourne la tête vers le haut de la ligne. Il a entendu l'enfant |
| **3c L'enfant** (`H3c`, **coupe** à 15,25 sur un temps) | 15,25 → 18,0 | **Par-dessus l'épaule gauche de Steve**, vers le haut de la ligne. Dérive de `at("Bolt", -0.9, 1.7, -3.3)` à `at("Bolt", -0.8, 1.8, -3.0)`. Le regard suit l'enfant, de `at("TBarFoot", 1.5, 3.5, 14)` à `at("TBarFoot", 2, 4.5, 20)`. Angle de vue de 40° (× 0,92 sur téléphone) | 15,25 : un enfant vient de partir sur une perche, à 6 studs. 15,5 : il se retourne et fait signe 3 fois (jusqu'à 16,75). 16,5 : **la main de Steve entre au premier plan** et répond d'un petit geste (jusqu'à 17,5). 17,5 à 18,0 : l'enfant s'éloigne |

| | |
|---|---|
| **Profondeur de champ** | 3a : mise au point à 2 studs, `InFocusRadius` 0,8, `FarIntensity` 0,6, `NearIntensity` 0,3. 3b : la mise au point suit le visage (3 studs). 3c : mise au point sur l'enfant (environ 10 studs, rayon 4), épaule et main de Steve floues au premier plan (`NearIntensity` 0,7) |
| **Zone sûre** | 3a : mains et boulon au centre (x 0 %, y +5 %). 3b : visage à x −5 %, y −10 %. 3c : enfant à x +10 %, y −5 % ; main de Steve à x −18 %, y +5 % (dans la zone : son geste est un élément clé) |
| **Lumière** | G1 « Photo dorée », avec un contre-jour plus doux : le soleil est placé derrière la ligne (la scène fixe la direction du soleil) |
| **Animations** | Steve jeune : `Heritage_EmileYoung_TightenBolt` (3a), `Heritage_EmileYoung_LookUpSmile` (3b), `Heritage_EmileYoung_WaveBack` (3c). Enfant : `Heritage_Child_TBarRide_Wave`. La perche et l'enfant avancent avec le câble, déplacés par la scène |
| **Accessoires** | La **clé de Steve** dans sa main droite [Ajout : on la retrouve au plan 6], ses gants de cuir, la perche |
| **Sons** | « Cronk » de la clé à 12,5 et 13,25. Ronron du téléski. Petit rire d'enfant lointain, sans mot, à 15,5 |
| **Transition** | **Fondu flou FF2** de 17,75 à 18,25, coupe à 18,0. Pendant le flou, l'étalonnage passe de G1 à G2 |

### Plan 4 « Les hivers passent » (18,0 → 25,0 s) [Script]

**[Interprétation]** « Les saisons défilent » devient **plusieurs hivers successifs**, chacun avec son temps et sa lumière. Cela respecte l'hiver permanent du jeu (question Q4).
**[Interprétation]** « Son guichet » est le **guichet d'accueil**, celui où le joueur encaisse depuis le début : c'était celui de Steve.

| | |
|---|---|
| **Cadrage** | **Un seul plan fixe**, large, devant le guichet, depuis l'aval, avec la pente et le téléski au fond. Plan `H4` en **Dérive** très lente de `at("Counter", -9, 5, -30)` à `at("Counter", -7.5, 4.6, -26.5)`. Le regard passe de `at("Counter", 1, 6, 8)` à `at("Counter", 2, 4, 0)`, il descend un peu vers le banc à la fin. Angle de vue de 50° à 46°. Profondeur de champ presque nette (mise au point à 26 studs, `FarIntensity` 0,1) |
| **Zone sûre** | Guichet à x −5 %. Banc et Steve âgé à x +8 %, y +15 %. La pente au fond entre y −30 et −10 % |

Les hivers changent par **fondu sur place** (FP), sans bouger la caméra :

| Hiver | Temps | Ce qu'on voit | Étalonnage |
|---|---|---|---|
| **H1** | 18,0 → 19,5 | 4 clients font la queue. **Steve jeune**, derrière le comptoir, tend un forfait (18,5). Ses skis sont posés contre le mur [Ajout facultatif, rappel du chapitre 2]. 8 skieurs sur la pente | G2a : la fin de l'or, déjà moins saturé |
| FP | 19,25 → 19,75 | Les clients s'effacent, la lumière se couvre | |
| **H2** | 19,5 → 21,0 | 1 seul client. Steve jeune attend, accoudé au comptoir. 3 skieurs sur la pente. Brume | G2b : ciel couvert, gris |
| FP | 20,75 → 21,25 | Steve et le client s'effacent, la neige commence à tomber | |
| **H3** | 21,0 → 22,5 | Personne. Le volet du guichet est à moitié baissé. Il neige. **Des nappes de neige recouvrent la piste** (les traces de dameuse disparaissent). Le téléski tourne encore, **à vide** | G2c : gris froid |
| FP | 22,25 → 22,75 | Steve âgé apparaît sur le banc, la neige s'épaissit sur le banc et le toit | |
| **H4** | 22,5 → 25,0 | **Steve âgé, seul sur le banc**, les mains sur les genoux. 24,0 : il lève la tête vers la pente vide. 24,5 : la lumière baisse vers le soir | G2d : crépuscule gris-bleu |

| | |
|---|---|
| **Animations** | Steve jeune : `Heritage_EmileYoung_GiveTicket` (H1), `Heritage_EmileYoung_LeanWait` (H2). Steve âgé : `Heritage_EmileOld_BenchSit` (H4), avec le marqueur `LookUp` à 24,0 |
| **Sons** | H1 : brouhaha léger, « tchac » du tampon du forfait (18,6). H2 : vent, une seule paire de skis. H3 : neige qui tombe, vent plus creux. H4 : vent seul, le ronron du téléski au loin. Chaque fondu sur place passe dans un léger souffle |
| **Particules** | Neige qui tombe en H3 et H4. **Le plan tient sans elles** : les nappes de neige, le volet baissé et le banc vide portent le sens |
| **Transition** | **Fondu au noir FN1** : sortie de 24,75 à 25,0, noir tenu de 25,0 à 25,25, entrée de 25,25 à 25,75 |

### Plan 5 « La dernière nuit » (25,0 → 31,0 s) [Script]

Les temps sont donnés pour un accord final de « My Mother B » à **29,25 s**. Tous les temps de 26,25 à 31,0 suivent l'accord mesuré (§3).

| Sous-plan | Temps | Cadrage et mouvement | Ce qui se passe |
|---|---|---|---|
| **5a Le levier** (`H5a`, coupe sous le noir) | 25,0 → 27,25 | **Plan moyen** de trois quarts sur la cabane moteur et le levier, la lanterne accrochée au mur. Dérive de `at("Lever", 7, 4.5, -11)` à `at("Lever", 6, 4.2, -9.5)`. Regard sur `at("Lever", -0.5, 3.2, 0)`. Angle de vue de 45°. Mise au point à 11 studs, la ligne qui monte dans le noir est floue | 25,5 : Steve âgé entre dans le cercle de la lanterne. 26,25 : il arrive au levier. 26,5 : il le saisit à deux mains. 26,75 : il tire. **27,0 : « clac »** |
| **5b La poulie s'arrête** (`H5b`, **coupe** à 27,25, juste après le clac) | 27,25 → 29,5 | **Contre-plongée** près du mât, sur la poulie. Fixe à `at("TBarFoot", 3, 1.2, -6)`, regard sur `at("TBarFoot", 0, 7.5, 0)`. Angle de vue de 42°. Steve est flou au fond à gauche, près du levier | 27,25 à 29,25 : la poulie ralentit (courbe douce), les perches se balancent, le câble grince de plus en plus. **29,25 : arrêt, sur l'accord final** |
| **5c Au revoir** (`H5c`, sans coupe) | 29,5 → 31,0 | **Glisse** vers le mât à hauteur de main, de `at("TBarFoot", 3, 1.2, -6)` à `at("TBarFoot", 2.2, 3.6, -3.0)`. Le regard descend vers `at("TBarFoot", 0, 4.4, -0.5)`. **Bascule de point** de la poulie (6 studs) à la main (2,5 studs) | 29,5 : Steve fait un pas vers le mât. **30,0 : il pose la main gantée à plat sur le pylône.** 30,25 : il baisse la tête, et son pouce caresse le métal une fois. L'accord se tient |

| | |
|---|---|
| **Zone sûre** | 5a : levier et Steve à x −8 %, lanterne à x +10 %. 5b : poulie à x 0 %, y −15 %. 5c : main sur le mât à x 0 %, y 0 % ; l'écharpe rouge à x +12 % |
| **Lumière** | **G3 « Nuit bleue »** (§4). La lanterne (`PointLight` chaude, portée 16) est la seule source chaude ; l'écharpe rouge est la seule couleur vive. **Pas de tempête ni de Lueur** : neige fine qui s'épaissit à la fin [Interprétation, Q1] |
| **Animations** | Steve âgé : `Heritage_EmileOld_Walk` (25,5 → 26,25), `Heritage_EmileOld_PullLever` (marqueur `Click` à 27,0), `Heritage_EmileOld_StepToPylon_HandOn` (marqueurs `Touch` à 30,0 et `Bow` à 30,25) |
| **Accessoires** | Lanterne en laiton, levier propre (état « passé »), gants de cuir, écharpe rouge |
| **Sons** | Vent de nuit, chuintement de la lanterne, pas dans la neige. **Clac métallique à 27,0.** Ronron du moteur qui descend et grincement du câble qui monte jusqu'à l'arrêt (29,25). Petit « tap » du gant sur le métal à 30,0. Puis seulement l'accord qui se tient et le vent |
| **Transition** | **Fondu au noir FN2** de 30,5 à 31,0, sur la note tenue. 30,75 à 31,0 : silence (vent seul) |

### Plan 6 « Aujourd'hui » (31,0 → 36,0 s) [Script]

| Sous-plan | Temps | Cadrage et mouvement | Ce qui se passe |
|---|---|---|---|
| **6a Le pylône rouillé** (`H6a`, coupe sous le noir) | 31,0 → 33,0 | **Fondu depuis le noir** de 31,0 à 31,75. Descente lente le long du mât rouillé, de la poulie au boulon. Dérive de `at("Bolt", 0.9, 3.6, -2.2)` à `at("Bolt", 0.9, 0.5, -1.4)`. Le regard passe de `at("Bolt", 0, 3.4, 0)` à `at("Bolt", 0, 0, 0)`. Angle de vue de 34° | Rouille, stalactites de glace sur la poulie, neige sur le palier. Le même endroit qu'au plan 3, trente ans plus tard |
| **6b Les mains du joueur** (`H6b`, sans coupe) | 33,0 → 36,0 | **La caméra recule** [Script]. Glisse de 33,0 à 34,25 jusqu'au **cadre exact du plan 3a**, `at("Bolt", 1.3, 0.3, -1.9)` (**raccord** : même cadre que 12,0 s, couleurs du présent), puis Dérive jusqu'à `at("Bolt", 1.8, 0.8, -3.4)` à 36,0. Le regard va de `at("Bolt", 0, 0, 0)` à `at("Bolt", -0.1, -0.2, -0.7)`. Angle de vue de 34° à 40° | 33,5 : pendant que la caméra recule, les **mains gantées du joueur** apparaissent dans le cadre, déjà sur la clé. 34,25 : 1er quart de tour (« cronk », écailles de rouille). 35,0 : 2e quart de tour. 35,5 : la main tapote le palier, comme Steve |

| | |
|---|---|
| **Profondeur de champ** | La mise au point suit le boulon (de 1,8 à 3,5 studs), avec un flou au loin (`FarIntensity` 0,6) |
| **Zone sûre** | Boulon et mains au centre (x 0 à −8 %, y 0 à +10 %) |
| **Lumière** | **G4 « Matin froid »** (§4). Même heure que la fin, mais le soleil est caché par un nuage. À partir de 35,5, un premier réchauffement très léger |
| **Animations** | Copie de l'avatar : `Heritage_Player_TightenBolt` (marqueurs `Grip` 33,5, `Turn1` 34,25, `Turn2` 35,0, `Pat` 35,5) |
| **Les mains du joueur** | Voir §5.2 : bras de la copie de l'avatar, tout le reste caché, **gants de travail** (même modèle que ceux de Steve, mais plus usés [Ajout]) |
| **Accessoires** | La **même clé** qu'au plan 3, plus vieille [Ajout]. Palier, poulie et mât rouillés (état « présent ») |
| **Sons** | Le piano revient, puis les cordes (« Returning Hope »). Vent froid, grincement de la rouille, « cronk » à 34,25 et 35,0 (plus sourd qu'au plan 3), écailles qui tombent, petit « tap » à 35,5 |
| **Transition** | **Fondu flou court FF3** de 35,85 à 36,15, coupe à 36,0 |

### Plan 7 « Le levier » (36,0 → 42,0 s) [Script]

| Sous-plan | Temps | Cadrage et mouvement | Ce qui se passe |
|---|---|---|---|
| **7a La main sur le levier** (`H7a`, coupe sous le flou) | 36,0 → 38,25 | **Raccord** avec le plan 5a : même levier, même angle, plus près, de jour. **Fixe** à `at("Lever", 2.4, 3.8, -4.4)`, regard sur `at("Lever", 0, 3.0, 0)`. Angle de vue de 38°. Deux petites secousses : 0,1 stud pendant 0,15 s à 37,5, puis 0,08 stud pendant 0,12 s à 37,9 | 36,0 : la main gantée entre dans le cadre. 36,25 : elle saisit le levier. **36,75 : elle le baisse, « clac »**, et la neige glisse du levier. **36,75 à 37,5 : silence** [Script], avec le vent seul. **37,5 : le moteur toussote** (bouffée de fumée sombre en haut à gauche). 37,9 : il toussote encore. 38,2 : il démarre |
| **7b La poulie repart** (`H7b`, **coupe** à 38,25, au démarrage du moteur) | 38,25 → 39,75 | **Contre-plongée en contre-jour** sous la poulie, le soleil derrière elle. **Orbite** lente de 8° autour de `at("TBarFoot", 0, 7.5, 0)`, avec le départ à `at("TBarFoot", 2.5, 3.0, -5)`. Angle de vue de 40° | 38,25 : la poulie se met à tourner (vitesse normale à 39,5). Le câble tremble, **la neige tombe du câble en poudre dorée**. **Ralenti à 50 %** de 38,5 à 39,25, puis retour de temps. 38,25 à 39,75 : **le soleil perce**, l'image passe du froid à l'or |
| **7c Les perches et les lampes** (`H7c`, **coupe** à 39,75) | 39,75 → 41,0 | **Le long de la ligne**, depuis le pied du mât vers le haut de la pente. Dérive de `at("TBarFoot", -5, 3, 6)` à `at("TBarFoot", -6, 4, 4)`. Regard sur `at("TBarFoot", 0, 8, 70)`. Angle de vue de 50° | **Les perches repartent une à une** : elles sortent de leurs enrouleurs et prennent le câble à 39,75, 40,0, 40,25, etc. **Les lampes de la ligne s'allument** du bas vers le haut, une par quart de seconde : 40,0 · 40,25 · 40,5 · 40,75 · 41,0 · 41,25 |
| **7d La montée** (`H7d`, sans coupe) | 41,0 → 42,0 | **Glisse** qui monte au-dessus de la ligne, jusqu'à `at("TBarFoot", -12, 26, -14)`. Regard sur `at("TBarFoot", 0, 6, 60)`. Angle de vue de 50° à 55° | La ligne entière tourne, toutes ses lampes allumées |

| | |
|---|---|
| **Échange des modèles** | Plans 6, 7a et 7b : **gare aval rouillée locale** (le vrai téléski est caché chez ce joueur). **À la coupe de 39,75**, on retire les accessoires rouillés et on montre le **vrai téléski réparé** : la poudre dorée fait la magie, le plan suivant montre le résultat |
| **Profondeur de champ** | 7a : mise au point à 4,5 studs, `FarIntensity` 0,5. 7b : 6 studs, `FarIntensity` 0,3. 7c et 7d : presque net (40 studs, `FarIntensity` 0,15) |
| **Zone sûre** | 7a : main et levier à x +5 %, y 0 % ; la fumée à x −15 %, y −25 % (secondaire). 7b : poulie au centre. 7c : la ligne monte du centre-bas (x 0 %, y +25 %) vers le centre-haut (x +5 %, y −25 %) |
| **Lumière** | De G4 « Matin froid » à **G5 « Or chaud »**, de 38,25 à 39,75 (§4). Lampes : `PointLight` chaudes, sans ombre en qualité basse |
| **Animations** | Copie de l'avatar : `Heritage_Player_PullLever` (marqueurs `Grip` 36,25, `Click` 36,75) |
| **Sons** | Clac du levier à 36,75 et **la musique qui s'efface presque** (§3). Toux du moteur à 37,5 et 37,9, démarrage et ronron à 38,2. Chuintement de la neige qui tombe du câble, scintillement très doux pendant le ralenti. Cliquetis des perches, un par perche. Petit « tink » électrique à chaque lampe. 41,0 : cris de joie lointains des premiers skieurs, sans mots |
| **Particules** | La poudre dorée est **divisée par 3 en qualité basse**. **Le plan 7b tient sans elle** : la poulie qui tourne, le soleil qui perce, le câble qui tremble et le son portent le moment |
| **Transition** | **Fondu flou court FF4** de 41,85 à 42,15, coupe à 42,0 |

### Plan 8 « L'héritage » (42,0 → 45,0 s) [Script]

| Sous-plan | Temps | Cadrage et mouvement | Ce qui se passe |
|---|---|---|---|
| **8a La vallée** (`H8a`, coupe sous le flou) | 42,0 → 43,25 | **Plan large**, haut, au-dessus de la ligne, regard vers le bas de la vallée. Dérive de `at("TBarFoot", 14, 42, 70)` à `at("TBarFoot", 12, 40, 64)`. Regard sur `at("TBarFoot", -10, 0, -110)`. Angle de vue de 55°. Tout est net | Le **vrai** téléski tourne, lampes allumées. **Les premiers skieurs montent** vers la caméra. En bas, la vraie station du joueur avec Léa et ses clients. Si le vieux chalet est dans l'axe, sa fenêtre est un petit point chaud |
| **8b La fenêtre** (`H8b`, coupe sous le flou FF5, de 43,1 à 43,4) | 43,25 → 45,0 | **Téléobjectif** sur la fenêtre du vieux chalet, depuis l'extérieur, en légère plongée, à environ 24 m. Dérive de `at("OldWindow", 10, 5, -86)` à `at("OldWindow", 9.5, 4.8, -84)`. Regard sur `at("OldWindow", 0, -0.3, 0)`. Angle de vue de 27° (× 0,95 en 4/3, × 0,9 sur téléphone). Mise au point sur la vitre (85 studs, rayon 15), un léger flou devant | 43,25 : **une silhouette âgée** à la fenêtre, à contre-jour d'une lampe chaude. Elle tient le bord du rideau et regarde vers le téléski. Seule touche de couleur : **un peu de rouge à l'écharpe**. **Elle reste bien visible de 43,4 à 44,5.** 44,5 : elle **recule d'un pas**, et le rideau retombe (jusqu'à 44,75). **La lampe reste allumée.** 44,6 à 45,0 : fondu au noir |

| | |
|---|---|
| **« Disparaît »** [Interprétation] | La silhouette **recule dans la pièce** et le rideau retombe. **Pas d'effacement en transparence** : pas d'effet de fantôme, rien qui puisse faire peur à un enfant, et le mystère reste entier (Q3) |
| **Zone sûre et lisibilité** | Fenêtre à x −6 %, y +12 %. Silhouette d'au moins **7 % de la hauteur visible** en 16/9 et de **8 % sur téléphone**. Contrôle en jeu (risque 7) : si la fenêtre sort de la zone ou fait moins de 6 %, l'angle de vue se resserre de 2° en 2°, jusqu'à 20° au plus serré |
| **Lumière** | G5 « Or chaud ». Dans la fenêtre : une `PointLight` chaude (#FFB65C, portée 10) derrière la silhouette et un fond intérieur sombre, pour un contraste fort même en tout petit |
| **Animations** | Steve âgé (la silhouette) : `Heritage_EmileOld_WindowWatch` (43,25 → 44,5), puis `Heritage_EmileOld_WindowStepBack` (44,5 → 45,0) |
| **Sons** | 8a : ronron du téléski, cliquetis des perches, joie lointaine des skieurs, la musique en fondu de sortie. 8b : **aucun bruitage** ; la fin de la musique et le vent léger. À 45,0, silence |
| **Fin** | 45,0 : noir. **Chemin de sortie commun** (risque 8) : l'interface, la lumière du jeu (fondu de 1 s sous le noir), les autres joueurs et la caméra de jeu reviennent. La caméra est derrière le personnage, **face au téléski réparé**. Le noir s'ouvre en 0,75 s |
| **Option** | **+0,5 s** pour ce plan (total 45,5 s) si la fin naturelle de la musique le permet : la silhouette serait visible 1,6 s au lieu de 1,1 s. C'est ma recommandation pour les enfants (Q7) |

---

## 3. Musique et points de synchronisation [Studio]

**Principe (risque 1)** : **la caméra suit l'horloge de la musique**. Les instants ci-dessous sont **voulus** ; le Lead les mesure sur l'enveloppe de volume (`AudioAnalyzer.RmsLevel`), puis il déplace les **plans** pour qu'ils tombent sur la musique, et jamais l'inverse. Les débuts de plan restent sur la grille de 0,25 s, mais les instants des accessoires peuvent tomber entre deux pas de la grille.

### 3.1 Les deux réglages libres du Lead
1. **D1, le retard de départ de « My Mother B »** (de −1 à +2 s). On le choisit pour que **l'accord final tombe à 29,25 s** sur l'horloge de la cinématique. Le plan 1 est noir pendant 5 s : un départ décalé ne se voit pas. Le texte entre toujours **0,75 s après la 1re note**.
2. **D2, le point d'entrée dans « Returning Hope »** (de 0 à 16 s dans le morceau). On le choisit pour que :
   - la 1re note tombe à 31,0 ;
   - les cordes soient pleines vers 34,25 (le raccord des mains) ;
   - le sommet soit entre 38,25 et 41,5.

   Si l'entrée tombe au milieu d'une phrase, on ajoute un fondu d'entrée de 0,5 s.

### 3.2 Points de synchronisation

| # | Instant voulu | Ce qui doit coïncider | Tolérance |
|---|---|---|---|
| M1 | 0,25 | 1re note de piano, sur le noir | Fixée par D1 |
| M2 | 1,0 | Entrée du texte : 0,75 s après M1, ou au début de la mélodie | ± 0,5 |
| M3 | 5,0 | Début de la révélation du plan 2, sur un début de phrase | ± 0,5 (le plan 1 s'allonge ou se raccourcit) |
| M4 | 12,0 | Coupe sur les mains (FF1), sur un temps fort | ± 0,5 |
| M5 | 18,0 | Passage au gris (FF2), idéalement là où l'harmonie s'assombrit | ± 0,5 |
| M6 | 25,0 | Passage à la nuit (FN1), sur un début de phrase | ± 0,5 |
| **M7** | **29,25** | **Accord final de « My Mother B » = arrêt de la poulie.** Le clac du levier est **2,25 s avant** l'accord, et la main sur le pylône **0,75 s après** | **± 0,1** (via D1). Si D1 ne suffit pas, tout le plan 5 glisse de ± 0,5 s |
| M8 | 30,75 → 31,0 | Fin de résonance de l'accord, puis silence | ± 0,25 |
| **M9** | **31,0** | **1re note de « Returning Hope » = ouverture au noir du présent** | **± 0,1** (via D2) |
| M10 | 34,25 | Cordes pleines = raccord exact avec le cadre du plan 3a | ± 0,5 |
| **M11** | **36,75 → 38,25** | **Le silence** [Script] : la musique s'efface presque (volume à 12 %, soit −18 dB, en 0,25 s) au clac du levier, et elle reste basse pendant les deux toux. À 38,25, au démarrage du moteur, elle **remonte en 0,5 s**. Si le morceau a sa propre respiration à moins de 0,5 s de là, on la prend à la place | Clac, toux et remontée gardent leurs écarts entre eux. L'ensemble peut glisser de ± 0,5 |
| M12 | 38,25 → 41,5 | Sommet de la musique : poudre dorée, perches, lampes | ± 0,5 |
| M13 | 43,0 → 45,0 | Fondu de sortie (2 s), jusqu'au silence à 45,0. **Si D2 fait tomber la fin naturelle du morceau entre 44,5 et 45,5, on la garde** et le fondu ne dure que la dernière seconde | ± 0,5 (et l'option de +0,5 s du plan 8) |

**Ce qui ne glisse jamais** : le noir de 0 s, l'ouverture au noir du présent (31,0, qui suit M9) et la fin au noir.
**Volume** :
- musique à 0,5, multipliée par le réglage « Musique » du joueur ;
- ambiances 12 dB sous la musique ;
- les bruitages clés (clac, toux, grincement, « cronk ») passent devant.

Si le joueur a coupé la musique, l'image suit l'horloge interne, avec les mêmes instants.
**Remarque** : « Returning Hope » sert déjà à l'ouverture actuelle (`CinematicShots.MusicId`). Retrouver ce thème à la réparation en fait le **thème de l'espoir** de la station : c'est voulu.

---

## 4. Lumière et étalonnage

Pendant 45 s, la lumière du jeu est **figée chez ce joueur**. La cinématique pose ses propres effets, à son nom (risque 4) ; les préréglages de DEC-104 sont suspendus, puis rétablis en fondu de 1 s sous le noir final. Les valeurs sont des points de départ, à régler en Studio et à juger sur PS5.

| Étalonnage | Plans | `ColorCorrection` (Brightness, Contrast, Saturation, TintColor) | Autres effets | Heure, ciel |
|---|---|---|---|---|
| **G1 Photo dorée** | 2, 3 | +0,04 · +0,12 · **−0,35** · #FFE0B0 | Bloom 0,7 (taille 28, seuil 0,9). SunRays 0,12. Atmosphere : densité 0,32, brume 1,8, couleur #F2D7A8, éblouissement 0,4. **Vignette** à 25 % | 16 h 15, soleil bas, ciel clair |
| **G2a Hiver 1** | 4 (H1) | +0,02 · +0,08 · −0,45 · #F3E6CF | Bloom 0,5 | 15 h 30 |
| **G2b Hiver 2** | 4 (H2) | 0 · +0,05 · −0,6 · #E2E2E0 | Atmosphere : densité 0,45 (brume) ; SunRays 0 | Couvert |
| **G2c Hiver 3** | 4 (H3) | −0,02 · +0,05 · −0,7 · #DCE2EA | Neige qui tombe | Couvert, neige |
| **G2d Hiver 4** | 4 (H4) | −0,05 · +0,05 · **−0,75** · #D2DAE6 | Bloom 0,3 | 17 h 15, crépuscule gris-bleu |
| **G3 Nuit bleue** | 5 | −0,04 · +0,18 · −0,3 · #BFD3FF | Ambient #2A3550, OutdoorAmbient #34425F. Bloom 0,9 (taille 30, seuil 0,85) pour le halo de la lanterne. Lanterne : `PointLight` #FFB65C, portée 16, ombres sur PS5, sans ombre en qualité basse | 21 h 30, lune, neige fine |
| **G4 Matin froid** | 6, 7a | −0,02 · +0,10 · −0,25 · #D3E3F7 | SunRays 0. Atmosphere : densité 0,38, couleur #C9D6E6. Bloom 0,4. Lumière du soleil baissée (« nuage ») | 16 h 30 |
| **G5 Or chaud** | 7b → 8 | +0,03 · +0,14 · **+0,08** · #FFE6C2 (#FFEBD0 au plan 8) | SunRays 0,22 (étalement 0,8). Bloom 0,9 (taille 30, seuil 0,85). Atmosphere : couleur #F5D9AE, brume 1,5, éblouissement 0,6. Lumière du soleil rétablie | 16 h 30, le soleil perce |

- **Vignette sans image à envoyer** [Ajout] : quatre bandes dégradées (`UIGradient`) sur les bords, à 25 % au plus, seulement pour le passé (plans 2 et 3). Pas de grain de film : il demanderait une image à envoyer.
- **Direction du soleil** : la scène la fixe à chaque plan (contre-jour aux plans 3 et 7b). Comme la lumière appartient à la cinématique, on peut le faire sans toucher au cycle du jeu.
- **Profondeur de champ** (DEC-104 : seulement en cinématique) : coupée en qualité basse. Chaque plan reste lisible sans elle.

---

## 5. Règles de tournage

### 5.1 Ce qui est caché, et quand (chez ce joueur seulement)
- **Toute la cinématique** :
  - les autres joueurs, leurs étiquettes et leurs véhicules (`LocalTransparencyModifier = 1`, risque 2) ;
  - le vrai personnage du joueur ;
  - toute l'interface et les notifications (risque 5).
- **Plans 2 à 5 (le passé)** : tout ce que le joueur a construit est caché, ainsi que Léa et les vrais clients. Restent :
  - le terrain et les sapins ;
  - le vrai téléski réparé (il ressemble au téléski de Steve dans sa jeunesse ; l'étalonnage fait le reste) ;
  - les accessoires du passé : guichet de Steve dans son état d'origine, buvette au passé, skieurs, Steve, l'enfant.

  La gare historique et le vieux télésiège restent **hors champ**.
- **Plans 6 à 7b** : le vrai téléski est caché ; la gare aval rouillée locale est à sa place.
- **À partir de 7c** : la vraie station du joueur, telle qu'elle est (D12), avec Léa et les clients. Si aucun vrai client n'est sur les premières perches, **3 skieurs locaux** les prennent, pour que « les premiers skieurs montent » soit toujours vrai à l'image.
- Le serveur ne bouge rien. La station tourne : Léa sert, et la patience de 60 s (DEC-046) dépasse les 45 s de la cinématique (à vérifier par la QA, §9).

### 5.2 Filmer les mains du joueur (plans 6 et 7)
1. On part de la **copie locale de l'avatar** (`Props.AvatarCopy`), placée là où se tenait Steve. On ne déplace jamais le vrai personnage.
2. On cache toute la copie (`LocalTransparencyModifier = 1`), sauf `LeftLowerArm`, `LeftHand`, `RightLowerArm` et `RightHand` : on voit les manches et la peau de l'avatar du joueur, c'est donc bien lui.
3. On soude **deux gants de travail** (accessoires de l'Art) sur les mains, à la taille de chaque main. Le joueur porte les **mêmes gants que Steve**, plus usés [Ajout]. Ils cachent les mains de forme bizarre de certains avatars.
4. **Calage sur le boulon** : les bras n'ont pas tous la même longueur. On pose la copie, on joue l'animation jusqu'au marqueur `Grip`, on lit la position de `RightHand`, puis on place **le palier rouillé local** pour que le boulon soit dans la clé. Ce palier n'existe qu'en gros plan, donc ce petit décalage ne se voit jamais.
5. **Repli** :
   - si l'avatar n'a pas de bras R15 standard (bras plus de 1,6 fois ou moins de 0,6 fois la taille standard, avatar R6, vêtement en couches qui déborde), on utilise des **bras neutres** (`MET_Rig_PlayerArms`) aux couleurs du haut de l'avatar ;
   - si la copie échoue, la même scène est jouée avec les bras neutres, sans message.
6. La caméra ne montre **jamais au-dessus du coude**.

### 5.3 Réglage allégé pour les petits appareils
| | Haute (PS5, PC) | Moyenne | Basse (téléphone) |
|---|---|---|---|
| Poudre dorée (7b) | × 1 | × 0,5 | **× 0,33** |
| Neige qui tombe (4, 5), fumée (2, 7a), écailles de rouille (6) | × 1 | × 0,5 | × 0,33 |
| Lampes de la ligne et lanterne | Ombres | Sans ombre | Sans ombre, portée × 0,75 |
| Profondeur de champ | Oui | Oui | Non |
| Fondu flou | Oui | Oui | Oui (sinon fondu au noir) |

**Aucun plan ne tient grâce aux seules particules.**
- Le plan 4 tient par les nappes de neige, le volet et le banc.
- Le plan 7b tient par la poulie, le soleil qui perce et le son.

Cible (risque 10) : au moins 30 images par seconde sur téléphone au plan 7, et 60 sur PS5.

### 5.4 « Réduire les mouvements »
Les coupes, les fondus (au noir, flous et sur place) et le ralenti restent : ce ne sont pas des mouvements de caméra. Chaque plan devient une **image fixe** prise à son `restAt`.

| Plan ShotRules | Début | Coupe | `restAt` | `reducedFade` | Image fixe montrée |
|---|---|---|---|---|---|
| H1 Noir | 0,0 | — | 0,0 | — | Noir et texte |
| H2 La station de Steve | 5,0 | non | 8,5 | 1,5 | La vallée vivante et le téléski, à mi-descente |
| H3a Les mains | 12,0 | oui | 12,75 | — | Les mains sur le boulon |
| H3b Le sourire | 13,75 | non | 14,75 | — | Le visage qui sourit |
| H3c L'enfant | 15,25 | oui | 16,75 | — | L'enfant qui fait signe, la main de Steve |
| H4 Les hivers | 18,0 | oui | 23,75 | — | Le guichet et le banc (les hivers passent quand même en fondu sur place) |
| H5a Le levier | 25,0 | oui | 26,5 | 0,5 | Steve au levier, sous la lanterne |
| H5b La poulie s'arrête | 27,25 | oui | 28,5 | — | La poulie et les perches |
| H5c Au revoir | 29,5 | non | 30,25 | — | La main sur le pylône |
| H6a Le pylône rouillé | 31,0 | oui | 32,0 | 0,75 | Le palier rouillé |
| H6b Les mains du joueur | 33,0 | non | 34,5 | — | Les mains gantées sur le boulon |
| H7a La main sur le levier | 36,0 | oui | 36,5 | — | La main sur le levier (pas de secousse) |
| H7b La poulie repart | 38,25 | oui | 39,0 | — | La poulie en contre-jour |
| H7c Les perches et les lampes | 39,75 | oui | 41,0 | — | La ligne et ses lampes |
| H7d La montée | 41,0 | non | 41,75 | — | La ligne vue d'en haut |
| H8a La vallée | 42,0 | oui | 42,5 | — | La vallée et le téléski qui tourne |
| H8b La fenêtre | 43,25 | oui | 43,75 | — | La fenêtre et la silhouette |

**Autres réglages ShotRules** :
- ralenti `{ from = 38.5, to = 39.25, rate = 0.5 }` (seul ralenti) ;
- aucun flash coloré, aucune rafale ;
- une seule ligne de texte ;
- bandes noires de 0 à 12 %.

`ShotRules.Check` doit donc passer sans problème avec ces données.

### 5.5 Réglage « Cinématiques »
- **Complètes** : la version de 45 s.
- **Courtes** [Ajout] : **plans 6, 7 et 8 seulement** (14 s), avec la piste 2 et les mêmes points M9 à M13. Entrée par un fondu au noir de 0,5 s depuis l'image de jeu. On garde le cœur du moment (le geste du joueur, la renaissance, la silhouette) ; le souvenir de Steve reste au journal.
- **Désactivées** : aucune prise de caméra. Dans le jeu, le téléski redémarre avec ses vrais effets (la poulie tourne, les lampes s'allument, poudre × 0,33) et un bruitage. Bannière non bloquante de 3 s : « Le téléski de Steve tourne de nouveau ! » / "Steve's T-bar lift is running again!"
- **Revoir** : « L'héritage de Steve » / "Steve's Legacy" s'ajoute aux souvenirs du journal (risque 9), avec une pastille « nouveau ». Le revoir passe par le même lecteur, avec la station telle qu'elle est ce jour-là.

---

## 6. Modèles et accessoires nécessaires

J'ai cherché dans `assets/blender/`, `assets/models/`, `src/client/Cinematic/Props.luau` (table `ASSETS`) et `src/shared/Config/Heritage.luau`.

**Rappel de DEC-073 (point 6)** : les PNJ sont de **vrais personnages Roblox**, c'est-à-dire des avatars R15 habillés avec le catalogue, gratuit de préférence. Les personnages ci-dessous suivent donc cette règle. Les modèles fixes de l'Art servent de référence d'apparence.

| # | Modèle ou accessoire | Plans | Existe déjà ? | Ce qu'il faut |
|---|---|---|---|---|
| 1 | **Steve jeune** (environ 35 ans : cheveux bruns, bonnet bleu marine, écharpe rouge signal, veste de travail anthracite, gants de cuir) | 2, 3, 4 (H1, H2) | **Non** | Avatar R15 habillé avec le catalogue, plus l'écharpe rouge si le catalogue n'en a pas une bonne. **Deux visages** : neutre et sourire, changés au marqueur `Smile`. Ce choix marche partout ; une tête dynamique est possible mais pas nécessaire |
| 2 | **Steve âgé** (environ 65 ans : cheveux gris, manteau anthracite, même écharpe un peu passée, gants de cuir) | 4 (H4), 5, 8b | **En partie** : `MET_Char_Emile_A` (`assets/blender/characters/npc_emile.blend`, importé en P7 d'après `Props.luau`), mais **fixe, sans os, vu de dos** | Avatar R15 habillé selon la palette de `MET_Char_Emile_A`. Visage neutre. Il sert aussi pour la silhouette de la fenêtre |
| 3 | **L'enfant** (casque, masque, petits skis) | 3c | **En partie** : `MET_NPC_Child_A` (`npc_child.blend`, fixe, sans os) | Avatar R15 enfant (petite échelle), skis en accessoires soudés aux pieds |
| 4 | **Skieurs du passé** (8 à 10, plus 3 pour les perches du plan 8) | 2, 4, 8a | **Oui** : `MET_NPC_Skier_A` (`ASSETS.Skier`) et les clients du jeu | Réutiliser, déplacés par la scène. Pour ceux des perches : la pose `Heritage_Skier_TBarRide` sur des avatars R15 |
| 5 | **Gare aval du téléski de Steve : gros plan poulie, palier et boulon**, en 2 états (**passé** peint et propre, **présent** rouillé et enneigé, avec stalactites) | 3, 5, 6, 7b | **Non**. `MET_Lift_StationBottom_A` (P1, 1 020 triangles) est trop simple pour un gros plan ; `MET_Story_Pulley_Bent` est la poulie **tordue du télésiège** | Nouveau kit « gros plan » (`MET_Heritage_TBarDrive_A`), 2 états. Le boulon et le palier sont des pièces nommées |
| 6 | **Mât de la poulie (le pylône touché par Steve)**, 2 états | 5, 6 | **En partie** : `lift_pylon.blend` (P1) | État passé et état rouillé, dans le même kit que le n° 5 |
| 7 | **Levier de commande et son boîtier**, 2 états | 5, 7a | **Non** | Nouveau (`MET_Heritage_TBarLever_A`). Le manche est une pièce à part, qui pivote |
| 8 | **Cabane moteur** avec pot d'échappement (fumée) | 5, 7a | **En partie** : `MET_Story_Motor_Rusty` (moteur rouillé du télésiège, kit `kit_story`, généré, non importé) et `MET_Tree_LiftMotor` (moteur révisé) | Vérifier si on peut les réutiliser pour le téléski. Sinon, une petite cabane en bois avec le levier sur son flanc |
| 9 | **Clé de Steve** (clé plate ancienne, en acier) [Ajout] | 3, 6 | **Non** | Petit accessoire, 2 états (neuve, puis usée). Tenue par `RightHand` |
| 10 | **Gants de travail** (cuir sombre), pour Steve et pour la copie de l'avatar | 3, 5, 6, 7 | **Non** (le cuir des gants de `MET_Char_Emile_A` donne la couleur) | Accessoire, 2 états (neufs, usés), avec une version « main fermée » facultative pour la prise |
| 11 | **Bras neutres** du joueur (repli) | 6, 7 | **Non** | Petit rig R15 des avant-bras et des mains (`MET_Rig_PlayerArms`) |
| 12 | **Perches et enrouleurs** | 2, 3, 5, 7c | **Oui** : `lift_tbar_extended.blend` et `lift_tbar_retracted.blend` | Réutiliser (rentrées, puis sorties, au plan 7c) |
| 13 | **Lampes de la ligne** (sur chaque pylône) | 7c, 7d, 8 | **Non** sur le téléski | **À ajouter au vrai modèle du téléski restauré**, pour qu'elles restent après la cinématique (sinon le joueur les verrait disparaître). Elles s'allument le soir dans le jeu |
| 14 | **Lanterne** accrochée à la cabane moteur | 5 | **Oui** : `MET_Story_LanternBrass` (`kit_story`, généré, non importé) | Réutiliser |
| 15 | **Banc de Steve** | 4 | **Oui** : `assets/models/decor/bench.fbx` (`decor/bench.blend`) | Réutiliser, avec une **couche de neige** à ajouter (petit accessoire, fondu sur place) |
| 16 | **Guichet de Steve, état d'origine** | 4 | **Oui** : `assets/models/buildings/ticket_booth.fbx` (le modèle de base) | Réutiliser. Le vrai guichet du joueur, peut-être amélioré, est caché pendant le passé |
| 17 | **Volet du guichet** (à moitié baissé en H3) | 4 | **Oui** : `MET_Prop_MetalCurtain` (`ASSETS.Curtain`) | Réutiliser, à la bonne taille |
| 18 | **Forfait** (petit carton) | 4 (H1) | **Non** | Pièce simple (`Props.Part`), sans texte lisible |
| 19 | **Skis de Steve** contre le mur du guichet [Ajout facultatif] | 4 (H1) | **Oui** : `assets/blender/skis/skis_emile.blend` | Réutiliser |
| 20 | **Buvette au passé** (cheminée qui fume) | 2 | **En partie** : `MET_Heritage_Buvette_Ruin` (ruine) et le café restauré | Montrer le café restauré pendant le passé, même si le joueur ne l'a pas encore réparé |
| 21 | **Nappes de neige** sur la piste et congères | 4 | **Non** | Grandes surfaces de neige à bords doux, en fondu sur place (Lead ou Art) |
| 22 | **Câble avec neige** en gros plan | 5, 7b | **Non** | Simple cylindre avec une couche de neige qui tombe en poudre (Lead) |
| 23 | **Fenêtre habitée du vieux chalet** : cadre, vitre, rideau qui retombe, lampe, fond intérieur sombre | 8b | **Non** | Petit kit à poser dans la fenêtre du bâtiment choisi (Q2). Le bâtiment existe déjà : gare historique `MET_Heritage_OldStation` (`heritage/oldstation.blend`) ou café |
| 24 | **Poudre dorée, neige qui tombe** | 4, 5, 7b | **Oui** : `Props.Powder` et `Props.Snowstorm` | Réutiliser, avec la couleur dorée et les quantités du §5.3 |
| 25 | **Fumée** (cheminée, pot d'échappement) | 2, 7a | Non (simple émetteur) | Émetteur de particules (Lead) |

---

## 7. Animations R15 à produire (outil d'animation de Studio)

Les marqueurs (`GetMarkerReachedSignal`) servent à caler les sons et les changements d'accessoires. Les durées tiennent dans leur plan. Les animations de Steve, de l'enfant et des skieurs se font sur des rigs R15 standard. Celles du joueur doivent rester justes sur **tous les corps R15** : on les fait sur un rig standard et on les vérifie sur un avatar petit, puis sur un grand.

| # | Nom | Durée | Geste | Marqueurs |
|---|---|---|---|---|
| A1 | `Heritage_EmileYoung_TightenBolt` | 1,75 s (en boucle de loin au plan 2) | Debout face au mât, main gauche à plat sur le mât, main droite sur la clé. Deux quarts de tour appuyés, l'épaule qui pousse. À la fin, il relâche et lève la tête | `Turn1` 0,5 · `Turn2` 1,25 · `Release` 1,6 |
| A2 | `Heritage_EmileYoung_LookUpSmile` | 1,5 s | La tête se lève et tourne vers le haut de la ligne, à droite. Les épaules se détendent, il garde la clé dans la main | `Smile` 0,5 (changement de visage) |
| A3 | `Heritage_EmileYoung_WaveBack` | 1,25 s | La main gauche monte à hauteur d'épaule, deux petits signes, puis redescend à moitié. La droite garde la clé | `Wave` 0,3 |
| A4 | `Heritage_Child_TBarRide_Wave` | 2,0 s | L'enfant est sur la perche, la main gauche tient la barre. Il se retourne, fait trois grands signes du bras droit, puis se remet face à la pente | `Turn` 0,25 · `Wave1` 0,6 |
| A5 | `Heritage_Skier_TBarRide` | 2,0 s, en boucle | Un adulte sur la perche, la main sur la barre, un léger rebond | — |
| A6 | `Heritage_EmileYoung_GiveTicket` | 1,5 s | Derrière le comptoir, il tend un forfait, petit signe de tête, puis sa main revient | `Give` 0,4 |
| A7 | `Heritage_EmileYoung_LeanWait` | 3,0 s, en boucle | Accoudé au comptoir, il regarde de côté, soupire une fois | — |
| A8 | `Heritage_EmileOld_BenchSit` | 2,5 s | Assis, les mains sur les genoux, il respire lentement, tête un peu basse. Il lève la tête vers la pente | `LookUp` 1,5 |
| A9 | `Heritage_EmileOld_Walk` | 1,4 s, en boucle | Marche lente, le dos un peu voûté, les pas dans la neige | `Step` à chaque pas |
| A10 | `Heritage_EmileOld_PullLever` | 1,0 s | Les deux mains prennent le levier, il penche le corps et tire vers le bas, puis il tient | `Grip` 0,25 · `Click` 0,75 |
| A11 | `Heritage_EmileOld_StepToPylon_HandOn` | 1,5 s | Un pas vers le mât. Il pose la main droite à plat, à hauteur d'épaule, baisse la tête, et son pouce caresse le métal une fois | `Touch` 0,5 · `Bow` 0,75 |
| A12 | `Heritage_EmileOld_WindowWatch` | 1,25 s | Debout à la fenêtre, une main tient le bord du rideau. Il incline légèrement la tête, il regarde | — |
| A13 | `Heritage_EmileOld_WindowStepBack` | 0,5 s | Il lâche le rideau et recule d'un pas dans la pièce | `Release` 0,1 |
| A14 | `Heritage_Player_TightenBolt` | 2,5 s | Avant-bras et mains seulement. Les deux mains sur la clé, deux quarts de tour appuyés, puis la main droite tapote le palier | `Grip` 0,25 · `Turn1` 1,0 · `Turn2` 1,75 · `Pat` 2,25 |
| A15 | `Heritage_Player_PullLever` | 1,0 s | La main droite entre, saisit le levier et le baisse d'un coup sec | `Grip` 0,25 · `Click` 0,75 |

**Total** : 15 animations (A5 peut reprendre une pose existante si les skieurs du jeu en ont une). Pour toutes : **priorité Action**, **première pose posée avant le fondu d'entrée** de leur plan (risque 6). Leur envoi sur le compte du créateur demande son accord (plan de travail, 10-11/12).

---

## 8. Textes et clés (pour l'UI/UX)

| Clé | FR | EN |
|---|---|---|
| `Cinematic.Heritage.Years` | Il y a 30 ans… | 30 years ago… |
| `Cinematic.Heritage.Banner` (seulement « désactivées ») | Le téléski de Steve tourne de nouveau ! | Steve's T-bar lift is running again! |
| `Journal.Memories.Heritage.Title` | L'héritage de Steve | Steve's Legacy |
| `Journal.Memories.Heritage.Watch` | Revoir | Watch again |

L'indication « Passer » reprend la clé existante des cinématiques.

---

## 9. Ce que la planche demande aux autres agents (via le Studio Director)

**Lead Luau** :
- **ShotRules** (nouveaux champs de `Sequence`) :
  - `fades` : fondu au noir en mode normal (aujourd'hui, le noir n'existe qu'en mouvements réduits) ;
  - `blurs` : fondu flou, avec un voile de couleur à 25 % au plus ;
  - `grades` : étalonnages nommés G1 à G5, interpolés ;
  - musique à **deux pistes**, avec D1 et D2, l'abaissement de volume M11 et le fondu de sortie ;
  - style de texte **« Fondu »** et place **« Centre »** ;
  - bandes noires et angle de vue **selon le format** (§1.4) ;
  - contrôle de cadre sur le sujet clé (`WorldToViewportPoint`).
- **Scène `HeritageScene`** :
  - les sujets du §1.1 ;
  - ce qui est caché au §5.1 ;
  - l'échange « rouillé → vrai téléski » à 39,75 ;
  - le calage du boulon sur la main (§5.2) ;
  - les 3 skieurs de secours aux perches ;
  - la direction du soleil fixée par plan ;
  - la version courte et la désactivation (§5.5) ;
  - le souvenir rejouable au journal.
- `ShotRules.Check` doit passer sur `Heritage` et `HeritageShort`.

**UI/UX** :
- les clés du §8 ;
- le style « Fondu » pour « Il y a 30 ans… », avec la police du Carnet de Steve ;
- la vignette en dégradés, sans image ;
- les bandes noires selon le format ;
- l'entrée « Souvenirs » du journal.

**Art** :
- les n° 5, 6, 7, 9, 10, 11, 21 et 23 du §6, à faire ;
- les n° 8 et 20, à vérifier ;
- **les lampes de la ligne sur le vrai modèle du téléski restauré** (n° 13) ;
- avec le Studio Director, l'habillage R15 de Steve jeune, de Steve âgé et de l'enfant (DEC-073).

Le « oui » du créateur est demandé avant chaque import.

**Économie** : rien (aucun argent dans la cinématique).

**QA** :
- les 10 preuves du risque 1 au risque 10 ;
- vérifier qu'**aucun client ne repart** pendant les 45 s (Léa seule au guichet, patience de 60 s) ;
- captures de 3c et 8b en 16/9, 4/3 et 19,5/9.

---

## 10. Questions pour le créateur (classées)

1. **La chronologie (la plus importante).** L'audit dit : « **il y a trente ans**, il a tout fermé **du jour au lendemain, sans explication** ». Le script montre « Il y a 30 ans… », puis plusieurs hivers où les skieurs se raréfient, puis la fermeture. On peut comprendre que la station a fermé **après** ces 30 ans, et **faute de clients**. Or la vraie raison, révélée au chapitre 9, est la Grotte de Cristal.
   - **Ma proposition** : garder le script tel quel. Le déclin est vrai, mais il n'explique pas la fermeture d'une seule nuit, qui reste un mystère. On l'écrira plus tard dans le journal (« Les clients venaient moins. Mais ce n'est pas pour ça que j'ai fermé. »).
   - **Autre choix** : en H2 et H3, garder les skieurs et ne faire vieillir que Steve.
   - Le plan 5 montre une nuit calme, sans tempête et sans Lueur. Est-ce la **même nuit** que le prologue (« La nuit de la fermeture ») ? Je propose oui, juste avant : la neige s'épaissit à la fin.
2. **Le « vieux chalet » : quel bâtiment ?** Il faut une fenêtre tournée vers le téléski.
   - **Ma recommandation** : la **gare historique de Steve** (elle a l'air d'un vieux chalet, planche 30). Sa fenêtre côté est regarde le front de neige, elle ne se dégage jamais, et ce n'est pas un café plein de clients.
   - **Autre choix** : le grenier de la **vieille buvette**, plus proche du téléski (environ 80 m).
3. **Qui est la silhouette ?**
   - La bible dit que Steve « n'apparaît jamais au présent » (un ajout de ma part, pas de l'audit). Mais DEC-108 montre Steve **au présent** : il tend la lettre dans le plan de 6 s, et il parle sur la carte de quête et dans une bulle (« Reviens demain… »). Or, dans la bible et dans l'ouverture v2, c'est **Marcel** qui donne la lettre.
   - **Steve est-il vivant aujourd'hui ?** La réponse change les chapitres 8 à 10. Je n'ai rien tranché.
   - Ma mise en scène garde le mystère : une silhouette à contre-jour, un peu de rouge, elle recule, **sans effet de fantôme**.
   - Dites-moi si la touche de rouge (qui désigne Steve) vous va, ou si vous préférez une silhouette sans couleur, qui pourrait aussi être Marcel.
4. **« Les saisons » = plusieurs hivers** (temps, brume, neige, crépuscule), pour garder l'hiver permanent. D'accord ?
5. **Les mêmes gants et la même clé** pour Steve et pour le joueur [Ajout] : on les garde ? La clé pourrait plus tard entrer au musée de la station.
6. **« Son guichet » = le guichet d'accueil** du joueur (l'ancien guichet de Steve, comme dans DEC-108), et non le guichet à rideau de la gare historique. D'accord ?
7. **+0,5 s au plan 8** (45,5 s au total), pour que la silhouette reste visible 1,6 s au lieu de 1,1 s ? Je le recommande pour les enfants, si la fin de la musique le permet.
