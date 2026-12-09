# Chapitre 1 — L'héritage (tutoriel)

Propriétaire : narrative-designer · Relecteur : Studio Director · Dernière mise à jour : 2026-12-09 · Statut : **v2.0 (généré ; document seulement, rien de ce qui change ici n'est codé ni vu en jeu)**

**v2.0 (2026-12-09)** : réécriture complète. Le chapitre suit enfin le Réveil (plaques de la voie Chantier, Léa, carnet de Steve) de `CINEMATIQUE_OUVERTURE_V2.md` **v2.3** (§4.1 et §4.2 de ce document-là, intégrés ici) et les **plans de Steve** de DEC-098 (`docs/design/MODELES_STATION.md`, `CARNET_PLANS_EMILE.md`). Retirés : guide de pose, objectifs 1 à 6 du modèle D3 comme étapes, « café neuf », « dégager » un vestige, toute réplique qui parle de poser « où tu veux », de déplacer ou de démolir (liste à l'annexe §11).
**Ce qui fait foi** : la planche plan par plan de l'ouverture (8 s) et de la cinématique du carnet (8 s), les bulles M1 à M10 de Marcel et les répliques de Léa sont dans `CINEMATIQUE_OUVERTURE_V2.md` (§1, §2, §3, §5) ; les 7 pages « Plus tard » du carnet sont dans `CARNET_PLANS_EMILE.md`. Ce document les cite sans les recopier.
Cadre : `docs/NARRATIVE_BIBLE.md` (même légende **[Audit]** / **[Ajout]** / **[Interprétation]** / **[DEC-0xx]**), D11, D12 (DEC-015, modifiée par DEC-043), D13 (DEC-028), DEC-030 (vestiges), DEC-031 (questions du chapitre 1), DEC-032 (argent des missions), DEC-043 (ouverture de 8 s, rythme constant), DEC-046 (Léa, patience, arbre au niveau 3), DEC-049 à DEC-053 (télésiège de Steve, buvette seul café, chapitre 2 ouvert au carnet, chevauchement), **DEC-098** (plans de Steve : plus de construction libre ; changer de plan gratuitement ; « Décorer pour moi »), GDD §10.7 et §11.3 (aucune prime nouvelle avant 25 min ; trouvailles plafonnées à 5 €), `docs/design/ARBRE_COMPETENCES_XP.md` §3.3 (ordre des plaques).

---

## 1. Résumé

**[Audit]** Arrivée dans la brume, Marcel accueille le joueur, première piste rouverte (tutoriel) ; le soir, une lueur bleue clignote au sommet. Indice : premier morceau de carte, avec un symbole en forme de flocon à six branches. S'ouvre au début du jeu. Cinématiques : « Prologue : la nuit de la fermeture » et « La première Lueur ».

**[DEC-043, Ajout]** Le chapitre **habille le Réveil sans le changer** : les plaques de la voie Chantier (piste de Steve, téléski de Steve, location, guichet, buvette, garage, carnet…) deviennent les étapes de deux missions ; Marcel parle en bulles d'une ligne, Léa arrive au guichet. Le chapitre se termine sur **le carnet de plans de Steve**, qui laisse le joueur **choisir le plan de sa station** (3 plans de Steve, 7 autres plus tard, DEC-098) et ouvre le chapitre 2, puis sur l'épilogue « La première Lueur ». Une mission secrète fait restaurer les vieux panneaux de Steve. Chaque mission se termine par une **trouvaille de Steve** (§4.4).

**Durée [DEC-031 point 3]** : ≈ 12 min 40 de Réveil + l'épilogue (≈ 1 à 2 min) = **14 à 15 min**. Le chapitre 1 sert de tutoriel ; il est volontairement plus court que les ≈ 2 h de l'audit.

---

## 2. Principes propres au chapitre 1 [Ajout]

1. **Les plaques et les empreintes bleues guident** (DEC-043). Pas de guide de pose, pas de bandeau d'objectif pendant les plaques : **une seule ligne de texte** à l'écran à la fois. Le nom de la mission n'apparaît que dans le journal.
2. **Aucune pression demandée par l'histoire avant le 1er achat.** La lettre de Steve va au journal sans pression ; Marcel parle en **bulles d'une ligne**, non bloquantes (règles : `CINEMATIQUE_OUVERTURE_V2.md` §5). Une **boîte de dialogue** (2 lignes au plus, passable d'une touche) n'apparaît qu'à un moment calme : embauche de Léa, page « Le flocon », après le carnet, après la Lueur.
3. **Argent [DEC-032, GDD §10.7 et §11.3]** : les étapes reprennent **les primes déjà prévues** du Réveil (primes aux paliers de skieurs servis, étude A1 §4.3) ; **aucune prime nouvelle**. En plus, chaque mission se termine par une trouvaille de Steve (5 € au plus avant 25 min de station ouverte ; souvent un souvenir). La **cagnotte de Steve** (20 €) est le cadeau du jour 1, habillé par l'histoire : ce n'est pas une prime de mission.
4. **Ordre libre** : une étape faite en avance est cochée en silence ; si plusieurs étapes se valident ensemble, seule la dernière réplique est jouée, les autres vont au journal.
5. **Jamais bloquant (D13)** : un joueur qui passe tout, désactive les cinématiques et ne lit aucune bulle finit le Réveil exactement de la même façon. Aucun bâtiment, aucun plan, aucun décor n'est verrouillé par l'histoire. **Choisir un plan n'est jamais demandé** : un joueur qui n'ouvre jamais l'onglet Modèles reste sur le plan n° 1 et l'histoire avance pareil.
6. **Moment calme** : une boîte de dialogue attend que le joueur ne soit ni dans un menu, ni dans une cinématique, ni dans le rideau de neige d'un changement de plan (au plus 20 s d'attente ; sinon elle va au journal avec une pastille « nouveau »).
7. **Construire avec les plans de Steve [DEC-098]** : aucun texte de l'histoire ne dit de poser « où tu veux », de déplacer ou de démolir. Les mots de l'histoire sont ceux du jeu : **plaque**, **plan de Steve**, **emplacement**, **poser** ou **ranger** un décor, **« Décorer pour moi »**, **changer de plan**. Les lieux de l'histoire (vestiges, gare, buvette, téléski et télésiège de Steve) sont des **points fixes** : ils ne bougent dans aucun plan (`MODELES_STATION.md` §2.3).

---

## 3. Déroulé du chapitre

Repères du joueur central (parcours conseillé de l'étude A1 et de l'ARBRE §3.3) ; ils servent à vérifier le rythme, **jamais de déclencheur** : chaque étape est réussie par l'état du jeu lu par le serveur (plaque achetée, skieurs servis).

| Temps | Jeu (plaque ou palier) | Histoire | Mission |
|---|---|---|---|
| 0:00 → 0:08 | Ouverture (8 s, `CINEMATIQUE_OUVERTURE_V2.md` §1) | Steve ferme sa station, la Lueur, Marcel tend la lettre ; cagnotte de Steve, lettre au journal | 1.1 s'ouvre |
| 0:08 | — | Bulle M1 de Marcel | 1.1 |
| ≈ 0:10 | `OpenSlope` « Rouvrir la piste de Steve » | Page « La piste » | 1.1 |
| ≈ 0:14 | `OpenTBar` : le téléski de Steve repart, **station ouverte** | Moment « La station rouvre » (§6.3) ; bulle de Marcel | 1.1 |
| ≈ 0:18 | `RentalCabin` : cabane de location | Bulle de Marcel ; page « Les skieurs » | 1.1 |
| ≈ 0:50 | 1er client au guichet | Bulle M6 | 1.1 |
| ≈ 5:09 | `HireTickets` : Léa embauchée | Boîte de Léa ; bulle de Marcel ; **trouvaille** | 1.1 → fin |
| ≈ 5 à 6 min | `CafeCrepes`, `CafeCounter` : la vieille buvette revit | Bulle de Marcel ; **page « Le flocon »** sous le comptoir | 1.2 |
| ≈ 6:40 | `DecorFlagPole` : mât et drapeau de Steve | Bulle de Marcel | 1.2 |
| libre | Palier 30 skieurs servis, `CafeStove` | — | 1.2 |
| libre | 1re étoile ; 1re bulle « Trop d'attente » ; `TBar4` | Bulles de Marcel ; page « La file » | 1.2 |
| dès ≈ 10 min | `OldSign1`, puis `OldSign2` ; 3e panneau caché | Mission secrète | 1.S |
| ≈ 11 min | `Garage`, `GroomerRestart` : la dameuse de Steve | Bulle de Marcel | 1.2 |
| libre | `StationFacade` : façade de la vieille gare ; palier 60 skieurs servis | Bulle de Marcel | 1.2 |
| ≈ 12:40 | `Notebook` : **le carnet de plans de Steve** (cinématique de 8 s, `CINEMATIQUE_OUVERTURE_V2.md` §2) | Choix du plan ouvert ; boîte de Marcel ; **trouvaille** ; **chapitre 2 ouvert** (DEC-052) | 1.2 → fin |
| ≈ 13:45 à 15 min | — | **La première Lueur** (épilogue), carte, question, **trouvaille**, fin du chapitre | 1.3 |

Argent du chapitre : les primes déjà prévues du Réveil (inchangées) + 4 trouvailles au plus (0 à 5 € chacune avant 25 min ; le plus souvent des souvenirs, GDD §11.3) + la cagnotte du jour 1.

---

## 4. L'enveloppe de Steve

Remise par Marcel dans l'ouverture (plan 3 : il tend la lettre). Contenu rangé dans le journal de quêtes (onglets « Lettre », « Journal », « Carte »), **sans pression demandée** : une pastille « nouveau » s'allume sur le bouton du journal.

### 4.1 La lettre [Audit pour la phrase finale, Ajout pour le reste]
Lue dans l'ouverture (on voit « Suis la Lueur bleue » sur le papier), puis rangée en entier dans le journal. Elle n'est **jamais** un écran à fermer avant de jouer.

| Français (référence) | Anglais (référence doublage) |
|---|---|
| À toi, mon petit-enfant, | To you, my grandchild, |
| Cette station, je l'ai construite de mes mains. Un soir, j'ai dû tout fermer. Un jour, tu sauras pourquoi. | I built this resort with my own two hands. One night, I had to close it all. One day, you will know why. |
| Elle est à toi maintenant. **Suis la Lueur bleue. Ne laisse personne l'atteindre avant toi.** | It is yours now. **Follow the Blue Glow. Let no one reach it before you.** |
| — Grand-père Steve | — Grandpa Steve |

*Jeu d'acteur (Steve, si la lettre est un jour lue à voix haute)* : voix âgée, douce, un sourire dans la voix sur « de mes mains », plus grave et lente sur la dernière phrase. Pas de tristesse appuyée.

*Indice loyal* **[Ajout]** : Steve écrit « Suis la Lueur » comme s'il savait qu'elle brillerait encore trente ans plus tard. C'est vrai : il a demandé à Marcel de l'allumer pour guider son héritier (secret du chapitre 8, bible §12). Les **empreintes bleues** du Réveil font écho à cette phrase, sans que personne ne les explique (`CINEMATIQUE_OUVERTURE_V2.md` §4.2 point 13).

### 4.2 Le journal de Steve (pages du chapitre 1) [Ajout]
Le journal s'ouvre sur des pages arrachées (on voit les bords déchirés) ; les pages restantes sont des conseils écrits au crayon. Elles se débloquent avec les plaques. Le journal est un petit livre, **distinct du carnet de plans** (grand cahier à dessin, sans secret).

| Page | Débloquée | Texte |
|---|---|---|
| « La piste » | `OpenSlope` acheté | « Une bonne piste descend toujours, sans jamais se presser. Soigne sa neige : la montagne fait le reste. » |
| « Les skieurs » | `RentalCabin` acheté | « Un skieur sans skis repart aussitôt. Un skieur qui a froid ne revient pas. Soigne les deux. » |
| « Le flocon » | `CafeCounter` acheté (comptoir de la buvette) | « Le flocon garde le chemin. Six branches, six… » *(la page est déchirée au milieu de la phrase)* |
| « La file » | `TBar4` acheté (perches doubles) | « Quand la file s'allonge, la montagne s'impatiente. Une perche plus rapide, et tout le monde sourit. » |

> La fin de la phrase du flocon est donnée au chapitre 4 (« …pierres. Va de l'une à l'autre : chaque flocon montre la suivante. », `CHAPITRE_04_GUIDE_DES_NEIGES.md`), proposition liée à la question Q-D de `CHAPITRES_02_07_RESUME.md` §6.

### 4.3 Le premier morceau de carte [Audit : symbole ; Ajout : présentation]
Un coin de carte dessiné à la main : le bas de la vallée, une ligne pointillée qui monte vers le haut du papier déchiré, et **un flocon à six branches** dessiné à l'encre bleue près du bord. Rien n'est écrit à côté. À la fin du chapitre (mission 1.3), le joueur comprend que le flocon est placé exactement là où la Lueur a clignoté. Le morceau de carte n'a **aucun lien** avec les cartes du menu Modèles (le mot « carte » n'y désigne que les cartes de l'interface, `CARNET_PLANS_EMILE.md` §2.3).

### 4.4 Les trouvailles de Steve [DEC-031 point 2, DEC-032 et GDD §11.3 pour la règle ; Ajout pour l'habillage]

**Règle (reprise du GDD, rien n'est fixé ici)** : à la fin de **chaque** mission de l'histoire (principale ou secrète), le serveur tire une trouvaille : **1 chance sur 2** d'argent ; **jamais deux missions de suite sans argent** ; montant = **2 min du revenu clients récent** ; plafonds : **5 € par trouvaille avant 25 min de station ouverte**, primes jamais au-dessus de **35 %** de l'argent gagné ; **sous 1 €, pas d'argent : c'est un souvenir**. Tout est calculé par le serveur, à la réussite de la mission.

**Habillage** : avant de fermer, Steve a caché des **enveloppes** un peu partout dans sa station, « pour le jour où quelqu'un la rouvrirait ». Sur chacune, de sa main : « Pour la station — É. ». Dedans :
- soit **les économies de Steve** (de l'argent) : retour DEC-020 (l'enveloppe s'ouvre, pièces, son, vibration, montant affiché) ;
- soit **un souvenir de Steve** : un objet montré en gros plan, qui rejoint la collection du musée. Le souvenir est un trésor en soi : **jamais** de « presque », jamais de « dommage ».

| Cas | Texte à l'écran (bannière de récompense, non bloquante) |
|---|---|
| Argent | **Trouvaille de Steve !** Une enveloppe « Pour la station ». Dedans : les économies de ton grand-père. **+{montant}** |
| Souvenir | **Trouvaille de Steve !** Une enveloppe « Pour la station ». Dedans : {souvenir}. Il rejoint ta collection pour le musée. |

**Où l'on trouve l'enveloppe au chapitre 1** (une phrase dans la bannière ou dans le journal)

| Mission | Lieu de l'enveloppe | Texte de lieu |
|---|---|---|
| 1.1 | Dans le vieux tiroir du guichet (Léa la trouve en s'installant) | « Léa l'a trouvée dans le vieux tiroir du guichet. » |
| 1.2 | Entre deux pages du carnet de plans | « Elle était glissée entre deux pages du carnet. » |
| 1.3 | Posée sur le quai de la vieille gare, là où Marcel se tenait avant sa ronde | « Elle t'attendait sur le quai de la gare. Qui l'a posée là ? » *(indice loyal : c'est Marcel)* |
| 1.S | Sous le troisième vieux panneau restauré | « Elle était glissée sous le vieux panneau. » |

**Souvenirs de Steve, dans l'ordre** : chaque trouvaille sans argent donne le **souvenir suivant de la liste** (la liste continue aux chapitres suivants ; identifiants sauvegardés par rang dans `Config/Story.Souvenirs`).
1. Le forfait n° 1 de la station, en carton, poinçonné.
2. Une tasse ébréchée de la vieille buvette.
3. Une boussole en laiton à l'aiguille un peu tordue.
4. L'écusson cousu de la station de Steve.

Journal (aide, honnête) : « Trouvailles de Steve : 1 chance sur 2 de contenir de l'argent ; jamais deux missions de suite sans argent. »

---

## 5. Missions

### Mission 1.1 — « Rouvrir la station de Steve »
- **Durée visée** : ≈ 5 min (0:00 → ≈ 5:09, ouverture comprise).
- **But** : rouvrir la piste et le téléski de Steve, louer des skis, servir ses premiers clients, trouver quelqu'un pour le guichet.
- **Déclencheur d'ouverture** : fin de l'ouverture (jouée, passée ou désactivée) au premier lancement. Profil plus ancien : §8.
- **Étapes** (cases du journal, dans n'importe quel ordre) : rouvrir la piste de Steve (`OpenSlope`) ; remettre le téléski de Steve en route (`OpenTBar`) ; construire la cabane de location (`RentalCabin`) ; servir ton 1er client ; embaucher Léa (`HireTickets`).
- **Condition de réussite** : `HireTickets` acheté (les autres étapes le précèdent forcément dans la voie Chantier).
- **Primes** : celles du Réveil, inchangées. **Trouvaille de Steve** à la réussite (§4.4).
- **Récompenses sans argent** : pages « La piste » et « Les skieurs ».

**Répliques** (bulles d'une ligne, sauf mention ; textes M1 à M10 et règles : `CINEMATIQUE_OUVERTURE_V2.md` §5)
- Fin de l'ouverture : M1 « Te voilà, {joueur} ! Marche sur la plaque, la piste se réveille ! » ; M2 à M5 si le joueur hésite.
- `OpenTBar` (station ouverte), après le moment « La station rouvre » : **Marcel** « La cloche du téléski… Trente ans que je ne l'avais pas entendue ! »
- `RentalCabin` : **Marcel** « La cabane de Steve ! Personne ne repartira sans skis. »
- 1er client et guichet : M6 à M8 ; M10 quand la plaque « Embaucher Léa » apparaît.
- `HireTickets` (boîte de dialogue au prochain moment calme) : **Léa** « Bonjour, {joueur} ! Moi, c'est Léa, du village. » / « Ma grand-mère vendait les forfaits ici, du temps de Steve ! » ; puis bulle de **Marcel** « Léa ! Ta grand-mère serait fière. Hum. » ; puis la **trouvaille** de la mission 1.1.

**Journal de quêtes — mission 1.1**
- *Avant* : « Grand-père Steve t'a laissé sa station, fermée depuis trente ans. Marcel, le gardien, t'attendait. Rouvre la piste et le téléski de Steve, et accueille tes premiers skieurs. »
- *Après* : « La cloche du téléski sonne à nouveau. Les skieurs louent leurs skis, et Léa tient le guichet comme sa grand-mère avant elle. Dans le vieux tiroir, une enveloppe de Steve t'attendait. »

---

### Mission 1.2 — « Une étoile au-dessus de la vallée »
- **Durée visée** : ≈ 7 min 30 (≈ 5:09 → ≈ 12:41).
- **But** : réchauffer les skieurs à la vieille buvette, faire flotter le drapeau de Steve, réveiller sa dameuse, gagner la première étoile, recevoir le carnet de plans.
- **Déclencheur d'ouverture** : mission 1.1 réussie.
- **Étapes** (cases du journal) : crêpes et comptoir de la vieille buvette (`CafeCrepes`, `CafeCounter`) ; mât et drapeau de Steve (`DecorFlagPole`) ; 30 skieurs servis ; poêle de la buvette (`CafeStove`) ; garage et dameuse de Steve (`Garage`, `GroomerRestart`) ; façade de la vieille gare (`StationFacade`) ; 60 skieurs servis ; **le carnet de Steve** (`Notebook`). La **1re étoile** et la page « La file » arrivent quand elles arrivent (étapes libres, jamais obligatoires).
- **Condition de réussite** : la plaque `Notebook` est foulée et sa cinématique jouée, passée, courte ou désactivée.
- **Primes** : celles du Réveil, inchangées. **Trouvaille de Steve** à la réussite (§4.4).
- **Récompenses sans argent** : pages « Le flocon » et « La file » ; **le choix du plan de la station** (DEC-098).

**Répliques**
- La plaque `CafeCrepes` apparaît : **Marcel** « Brr ! La vieille buvette de Steve servait le meilleur chocolat de la vallée. »
- `CafeCounter` : **Marcel** « La vieille buvette revit ! Attends… il y a quelque chose sous le comptoir. » → page « Le flocon ».
- Si le joueur ouvre la page « Le flocon » (ou au prochain moment calme ; boîte de dialogue) :
  > **Marcel** : Un flocon ? Hum. Ton grand-père dessinait partout.
  > Ne te casse pas la tête avec ça. Tes skieurs ont soif.
- `DecorFlagPole` : **Marcel** « Le drapeau de Steve flotte de nouveau… Hum. Un flocon dans l'œil. »
- 1re étoile (quand elle arrive) : **Marcel** « Une étoile ! La première depuis trente ans. »
- 1re bulle « Trop d'attente » au téléski : **Marcel** « Regarde cette file… Un téléski plus rapide ferait fondre tout ça. »
- `GroomerRestart` : **Marcel** « La vieille dameuse de Steve ronronne encore ! Elle va lisser ta piste. » *(aucune mention de Lina : chapitre 7)*
- `StationFacade` **[Ajout v2.0]** : **Marcel** « La vieille gare a retrouvé ses couleurs. Comme au premier jour ! »
- **Le carnet** (`Notebook`) : cinématique « Le carnet de Steve » (`CINEMATIQUE_OUVERTURE_V2.md` §2 : les 3 plans en fantômes, « Choisis ton plan ! »). Puis, au prochain moment calme, **une boîte de deux répliques** :
  > **Marcel** : Steve n'arrivait jamais à choisir. Alors il a dessiné sa station de plusieurs façons.
  > Choisis ton plan, {joueur}. Et change quand tu veux : rien ne se perd !

  > **Marcel** : Ce soir, si tu ne dors pas, regarde un peu la montagne.
  > Enfin… elle est jolie, la nuit. Hum.

  EN (référence, 1re boîte, réplique de la cinématique du carnet) : "Steve could never make up his mind. So he drew his resort in several ways." / "Choose your plan, {player}. Change whenever you like: nothing gets lost!"
  *Indice loyal (2e boîte)* : Marcel sait qu'il va se passer quelque chose là-haut (il va allumer la Lueur pour l'héritier). Il ne ment pas ; il en dit trop, puis se rattrape.
- Puis la **trouvaille** de la mission 1.2 (« Elle était glissée entre deux pages du carnet. »).

**Après le carnet** : les bulles d'indice de Marcel s'arrêtent (`CINEMATIQUE_OUVERTURE_V2.md` §5). Les plans 4 à 10 arriveront plus tard, chacun avec sa page « Plus tard » et une ligne de Marcel, sans cinématique (`CARNET_PLANS_EMILE.md` §2.2). L'histoire ne demande **jamais** de changer de plan ni de décorer.

**Journal de quêtes — mission 1.2**
- *Avant* : « Les skieurs ont froid et la file s'allonge. La vieille buvette de Steve pourrait reprendre du service. »
- *Après* : « Ta station a gagné sa première étoile. Sous le comptoir de la vieille buvette, une page de Steve parle d'un flocon qui “garde le chemin”. Marcel t'a confié le carnet de plans de Steve : trois façons de dessiner ta station, et sept pages “Plus tard”. Il a l'air d'en savoir plus qu'il ne le dit. »

---

### Mission 1.3 — « La première Lueur » (épilogue du chapitre 1)
- **Durée** : ≈ 2 min (cinématique + 1 dialogue + question). Plus courte que 5 min : c'est la fin du chapitre.
- **But** : voir la Lueur, comprendre que la carte y mène, se faire sa propre idée.
- **Déclencheur d'ouverture** [`CINEMATIQUE_OUVERTURE_V2.md` §4.2 point 11, DEC-053] : mission 1.2 réussie ; la cinématique part au **1er moment calme qui suit la 1re fermeture du menu Construire après le carnet**, et **au moins 60 s après la fin du carnet**. Repli : **3 min après le carnet**, au prochain moment calme. Jamais pendant l'Aperçu d'un plan ni pendant le rideau de neige d'un changement de plan. Deux cinématiques ne se suivent jamais à moins de 60 s.
- **Chevauchement [DEC-052, DEC-053]** : le chapitre 2 est déjà ouvert ; le journal le montre comme chapitre en cours, et la mission 1.3 reste listée sous le chapitre 1 avec la mention « Ce soir… » (rien à faire, elle arrive toute seule).
- **Condition de réussite** : cinématique « La première Lueur » jouée, passée ou désactivée (dans les trois cas la mission avance), puis dialogue de Marcel affiché ou passé. La question est **facultative**.
- **Primes** : aucune. **Trouvaille de Steve** à la réussite (§4.4). **Récompense** : le morceau de carte prend son sens, fin du chapitre.

**Après la cinématique**
> **Marcel** : Une lueur ? Là-haut ? Hum. Au village, certains disent que c'est la lune sur la glace.
> Il est tard. Moi, je vais faire ma ronde.

(Il s'éloigne avec sa lanterne vers les sapins, si le modèle existe ; sinon la boîte de dialogue suffit.) *Marcel ne ment pas : il rapporte ce que « certains disent » et esquive (bible §4.2).*

**Carte** : l'onglet « Carte » s'ouvre tout seul une fois (passable) : le morceau de carte est posé devant la montagne, et le flocon bleu tombe pile sur l'endroit où la Lueur a clignoté.
> **Texte à l'écran** : Le flocon de la carte… il est exactement là où la Lueur s'est allumée.

**Trouvaille** : l'enveloppe posée sur le quai de la vieille gare (§4.4).

**« Et toi, qu'en penses-tu ? »** (journal, facultatif, réponse modifiable, aucun effet de jeu)
> **Qui a allumé la Lueur bleue ce soir ?**
> - Marcel, le gardien
> - Quelqu'un d'autre, qui cherche la même chose que moi
> - Rien de magique : un reflet sur la glace
> - Je ne sais pas encore…

La réponse est gardée et rappelée au chapitre 8 (« Au chapitre 1, tu pensais que… »).

**Fin du chapitre** (carte de titre, une touche pour fermer)
> Fin du chapitre 1 — L'héritage. Le chapitre 2 a déjà commencé : Les premiers clients.
> EN : "End of Chapter 1 — The Legacy. Chapter 2 has already begun: The First Guests."

**Journal de quêtes — mission 1.3**
- *Avant* : « Ce soir… »
- *Après* : « Une lueur bleue a clignoté au sommet, puis s'est éteinte. Le flocon de ta carte montre le même endroit. Marcel, lui, est parti faire sa ronde… et une enveloppe t'attendait sur le quai. »

---

### Mission secrète 1.S — « Les vieux panneaux de Steve » (facultative)
- **Type** : secret d'exploration [Audit : « secrets d'exploration qui complètent le musée de la station »].
- **Durée** : 5 à 10 min, quand le joueur veut.
- **Déclencheur d'ouverture** : mission 1.1 réussie ; indice glissé par Marcel (réplique au hasard, §5.1).
- **Condition de réussite** [`CINEMATIQUE_OUVERTURE_V2.md` §4.2 point 6] : **restaurer** les 3 vieux panneaux de piste de Steve. Le vert (`OldSign1`) et le bleu (`OldSign2`) sont des plaques du parcours (5 € chacune). **Le rouge est caché** hors du parcours : sa plaque n'apparaît que quand le joueur passe à moins de ≈ 6 m (vraie exploration ; prix à fixer par l'économie, 5 € proposés). Les empreintes bleues ne mènent **jamais** au panneau caché. Les panneaux sont des points fixes : ils ne bougent dans aucun plan de Steve et aucun emplacement n'est à moins de 2 m (`MODELES_STATION.md` §2.3).
- **Primes** : aucune prime d'objectif. **Trouvaille de Steve** à la réussite (§4.4 ; 5 € au plus au chapitre 1). **Récompense** : page « Les noms des pistes » et 3 pièces pour le futur musée (les 3 panneaux).
- Page : « La Douce pour apprendre, la Sapinière pour flâner, le Rouge-Gorge pour les braves. »
- Ne contient **aucun** élément du code des couleurs du chapitre 4.

### 5.1 Répliques de Marcel quand on lui parle (chapitre 1, au hasard) [Ajout]
Seulement quand Marcel existe dans le monde (sinon rien : les bulles d'indice suffisent, `CINEMATIQUE_OUVERTURE_V2.md` §8 E3).
- « Ton grand-père parlait à sa montagne. Et parfois, j'avais l'impression qu'elle lui répondait. »
- « Ma lanterne ? Elle est vieille comme moi. Mais elle éclaire encore, c'est l'essentiel. »
- « Les vieux panneaux de Steve traînent encore quelque part sous la neige… » *(seulement si 1.S n'est pas finie)*
- « J'ai promis de… de garder la station propre, voilà. Hum. »
- « Le vieux télésiège de Steve ? Il dort. On le réveillera un jour. »
- « Le carnet de Steve ? Dix façons de dessiner une station. Il n'a jamais su choisir ! » *(après le carnet ; v2.0)*
- « Tout là-haut, sous la neige, il y a le refuge de Steve. Il y montait les nuits de tempête. » *(seulement si la ruine du refuge est visible depuis la vallée, voir §7)*

---

## 6. Scénarios des cinématiques

- **L'ouverture (8 s)** et **le carnet de Steve (8 s)** : planches complètes dans `CINEMATIQUE_OUVERTURE_V2.md` §1 et §2 (v2.3). Elles ne sont pas recopiées ici.
- Contrainte commune (`Config/Cinematics`) : caméra au plus 280 studs au-dessus du sol, cibles à moins de ~650 studs ; ancres **Valley**, **Station**, **Character**, **Massif**. Positions = **intentions** ; le Lead les règle en jeu. Toutes les lumières de nuit et de soir sont **locales** au joueur. La station continue de tourner, et elle suit **le plan choisi par le joueur** (D12 : sa vraie station).

### 6.1 Prologue : la nuit de la fermeture (consultable dans le journal)
**[Audit]** Flash-back d'il y a trente ans, en pleine tempête : Steve baisse le rideau de la gare, les lumières des pistes s'éteignent une à une, une lueur bleue s'allume au sommet. Retour au présent : arrivée dans la brume à bord d'une vieille cabine, puis le titre du jeu.
**[DEC-043]** Il n'est **plus joué au lancement** (l'ouverture de 8 s le remplace). Il apparaît dans le journal (« Voir : la nuit de la fermeture », pastille « nouveau ») **au moment du carnet**, jamais imposé. La planche ci-dessous (≈ 69 s) est la **matière de référence** : à recouper en ≈ 30 à 40 s, dans le style de l'ouverture, quand il sera produit (question 6 de `CINEMATIQUE_OUVERTURE_V2.md` §7).

**Partie A — Il y a trente ans** (image désaturée et froide, bandes noires un peu plus larges)

| N° | Durée | Caméra | Lieu | Lumière | Son | Texte / réplique (FR) | Anglais (référence) |
|---|---|---|---|---|---|---|---|
| A1 | 3 | Noir, puis fondu | — | Noir | Vent de tempête qui monte | Carte de texte : « Il y a trente ans… » | "Thirty years ago…" |
| A2 | 6 | Plan large lent, sous le front de neige, regard vers le haut de la vallée | Vallée du joueur, station de Steve **intacte** (version « passé » des vestiges, locale : gare, buvette éclairée, télésiège avec ses sièges) | Nuit, tempête de neige, lampadaires allumés le long de l'ancienne piste, fenêtres de la gare éclairées | Vent, neige, sièges du télésiège qui grincent au loin | — | — |
| A3 | 6 | Plan rapproché fixe, face à la vieille gare ; Steve **de dos** | Guichet de la gare | Lumière chaude du guichet, puis noir quand le rideau tombe | Rideau métallique qui grince puis claque ; **voix off de Steve**, à mi-voix | Steve : « Ce soir, on ferme. Pour toujours… ou presque. » | Steve: "Tonight, we close. Forever… or almost." |
| A4 | 8 | Travelling qui remonte le couloir de piste près du relief (≈ 150 studs au-dessus du sol) | Ancienne piste de Steve | Les lampadaires s'éteignent **un à un** devant la caméra, du bas vers le haut | Un « clac » sourd par lampadaire, de plus en plus lointain | — | — |
| A5 | 5 | Arrêt en haut de la vallée, regard vers le massif | Mur du cirque, sommet au loin | Tout est noir ; puis **une lueur bleue s'allume au sommet**, pulse deux fois lentement | Silence de 1 s, puis une note cristalline, deux fois | — | — |
| Transition | 1 | Tourbillon de neige qui remplit l'écran, fondu au blanc | — | Blanc | Souffle de vent qui retombe | — | — |

**Partie B — Aujourd'hui** (couleurs normales, jour)

| N° | Durée | Caméra | Lieu | Lumière | Son | Texte / réplique (FR) | Anglais (référence) |
|---|---|---|---|---|---|---|---|
| B1 | 6 | Caméra qui accompagne la **vieille cabine** sur son câble, elle sort de la brume | Ligne d'accès vers la vieille gare | Jour, brume (locale), soleil pâle | Grincement doux du câble, vent léger, premières notes du thème | Carte de texte : « Aujourd'hui » | "Today" |
| B2 | 6 | La cabine arrive en gare ; la caméra passe au-dessus et découvre **la station du joueur telle qu'elle est aujourd'hui** (v2.0 : le prologue se voit après le carnet ; les vestiges restaurés le sont, le vieux télésiège montre l'état de ses sections) | Vieille gare, panneau « STATION OUVERTE », vieux télésiège, buvette restaurée | Jour, brume qui se lève | Cabine qui s'arrête (petit choc), oiseau lointain | — | — |
| B3 | 5 | Survol du couloir de piste puis arrêt face au massif | Vallée du joueur, massif commun | Jour, ciel dégagé | Le thème monte | — | — |
| B4 | 6 | Demi-tour : toute la vallée en contrebas | Vallée du joueur | Jour | Thème, accord final | **Titre** : « Mountain Empire Tycoon », sous-titre « L'héritage de la montagne » | Title: "Mountain Empire Tycoon", subtitle "The Mountain's Legacy" |
| B5 | 7 | Descente vers le personnage ; Marcel attend sur le quai, lanterne à la main, une enveloppe dans l'autre | Quai de la vieille gare | Jour | Pas dans la neige, « Ho là ! » de Marcel ; puis **voix off de Steve** qui commence la lettre (sous-titrée) | Lettre §4.1, lignes 1 et 2 (sous-titres) | Letter §4.1, lines 1–2 |
| B6 | 10 | Caméra posée derrière le personnage ; **la lettre** s'affiche en insert (papier) | — | Jour | Voix off de Steve, fin de la lettre ; musique très douce | Lettre §4.1, lignes 3 et 4 (insert du papier) | Letter §4.1, lines 3–4 |

Fin : la caméra de jeu reprend la main sans saut ; rien d'autre ne se déclenche (le prologue revu ne donne ni prime ni trouvaille).
*Jeu d'acteur (Steve, A3)* : chuchoté, fatigué mais décidé ; un petit sourire sur « ou presque ».
**Version courte (≈ 19 s)** : A1 (2 s) → A3 (4 s) → A5 (4 s) → transition (1 s) → B4 titre (3 s) → B5 avec la dernière phrase de la lettre en sous-titre (5 s).
**Mouvements réduits** : A4 devient trois plans fixes reliés par des fondus ; B1 et B3 deviennent des plans fixes ; la Lueur pulse lentement (au plus 1 fois par seconde).
**Partie A revue** : les constructions du joueur sont **masquées localement** (on est trente ans plus tôt) ; la partie B montre la vraie station d'aujourd'hui, dans le plan choisi (D12).

### 6.2 La première Lueur
**[Audit]** Fin du chapitre 1. La caméra remonte la montagne jusqu'au sommet, où la lumière clignote puis s'éteint.
**Durée** : complète ≈ **41 s** ; courte ≈ **12 s**. Proposé : la resserrer à ≈ 30 s dans le style de l'ouverture (question 5 de `CINEMATIQUE_OUVERTURE_V2.md` §7) ; la planche ci-dessous reste la référence tant que rien n'est tranché.
**Fichier audio (v1)** : un seul : une réplique de Steve (extrait du journal) + ambiance + musique.

| N° | Durée | Caméra | Lieu | Lumière | Son | Texte / réplique (FR) | Anglais (référence) |
|---|---|---|---|---|---|---|---|
| L1 | 3 | Fondu depuis le noir | — | — | Cloche lointaine | Carte de texte : « Le soir venu… » | "That evening…" |
| L2 | 6 | Plan large lent sur **la station du joueur** (ancre Station, dans son plan), skieurs qui rentrent | Station du joueur (elle continue de tourner) | Crépuscule doré qui vire au bleu ; fenêtres de la **buvette restaurée** qui s'allument | Ambiance calme, chocolat qui coule, rires lointains | — | — |
| L3 | 5 | Plan moyen sur Marcel devant la vieille gare : il regarde le sommet, tapote sa lanterne, pose quelque chose sur le quai (l'enveloppe, à peine visible), puis s'éloigne vers les sapins | Vieille gare (point fixe de tous les plans) | Bleu du soir ; la lanterne de Marcel est **éteinte** | « Hum. », pas dans la neige | — | — |
| L4 | 12 | Travelling qui **remonte la montagne** près du relief : couloir de piste, haut de la vallée, puis pente du massif (ancre Massif) | Vallée puis massif | Nuit claire, étoiles, neige qui scintille | Le vent monte, la musique se tend doucement | **Voix off de Steve** : « Quand la Lueur brille, quelqu'un te montre le chemin. » | Steve: "When the Glow shines, someone is showing you the way." |
| L5 | 9 | Arrêt, regard vers le sommet : **la Lueur bleue s'allume, clignote trois fois lentement, puis s'éteint** | Sommet du massif | Seule source : la Lueur (pulsation lente, au plus 1 par seconde) | Trois notes cristallines, puis le silence et le vent | — | — |
| L6 | 6 | Retour derrière le personnage ; insert du **morceau de carte** levé devant la montagne : le flocon tombe pile sur le sommet | Vallée du joueur | Nuit | Une note douce | « Fin du chapitre 1 — L'héritage » | "End of Chapter 1 — The Legacy" |

*Jeu d'acteur (Steve, L4)* : comme on confie un secret à un enfant, calme, rassurant. La phrase est **vraie** (Marcel allume la Lueur pour guider l'héritier, secret du chapitre 8) et ne dit pas **qui** : elle ne doit jamais sonner inquiétante.
**Version courte (≈ 12 s)** : L3 (3 s) → L5 (6 s) → L6 (3 s).
**Mouvements réduits** : L4 devient deux plans fixes reliés par un fondu ; L5 sans zoom.
**Cinématiques désactivées** : pas de caméra ; la boîte de Marcel, puis l'insert de la carte (image fixe), puis la fin du chapitre. Résumé dans le journal : « Le soir venu, une lueur bleue a clignoté trois fois au sommet, puis s'est éteinte. Marcel n'était plus là. »
**Après la cinématique** : la lumière locale revient (fondu de 2 s) ; la station n'a jamais cessé de tourner.

### 6.3 « La station rouvre » (à `OpenTBar`, ≈ 0:14)
Proposé (`CINEMATIQUE_OUVERTURE_V2.md` §4.2 point 12, question 3 de son §7) : **pas de prise de caméra**, pour garder le rythme constant (DEC-043). Moment dans le monde : le panneau « STATION FERMÉE » se retourne en « STATION OUVERTE », la cloche du téléski sonne, bannière « La station rouvre ! » / "The resort is open again!" pendant 2 s. Si le créateur garde une cinématique de palier, la planche de 8 s de la v1.2 (P1 rideau levé, P2 cloche et première perche, P3 titre) reste disponible dans l'historique Git de ce fichier.

---

## 7. Les vestiges de Steve au chapitre 1 [DEC-030, DEC-031, DEC-051, DEC-052, DEC-098]

**Tous les vestiges sont des points fixes** : ils ont la même place dans les 10 plans de Steve, aucun emplacement de décor n'est à moins de 2 m (6 m des gravures de la lanterne), et changer de plan ne les touche jamais (`MODELES_STATION.md` §2.3). Comme rien ne se pose plus librement, **rien ne peut les chevaucher** : le « dégager » de la v1 disparaît.

| Vestige (D13) | Où | Au chapitre 1 | Plus tard |
|---|---|---|---|
| **Panneau** « STATION FERMÉE » | Près de la vieille gare | Se retourne en « STATION OUVERTE » à l'ouverture de la station (gratuit, automatique) | — |
| **Vieux panneaux de piste** (vert, bleu, rouge) | Vallée ; le rouge caché hors du parcours | Restaurés (mission 1.S) | Pièces du musée |
| **Vieille gare** | (−158 ; −60) m, `Config/Heritage` `OldStation` | Lieu de l'ouverture et du carnet ; façade restaurée par `StationFacade` ; Marcel y vit | Musée de la station (proposition) ; lanterne de Steve (`OBJETS_SECRETS_ET_EASTER_EGGS.md`) |
| **Vieille buvette de Steve** | (60 ; −70) m | **Restaurée en 3 plaques** (crêpes, comptoir, poêle) ; **seul café** ; ses emplacements de terrasse la suivent dans chaque plan | — |
| **Téléski de Steve** | Ligne `EmileTBar` | Remis en route par `OpenTBar` | Améliorations (pastilles) |
| **Vieux télésiège de Steve** | Ligne `EmileChair`, gares (−125 ; 10) et (−125 ; 330), 2e couloir | **Reste en ruine** ; un vieux siège pend à son câble | Sections 1 et 2 au **chapitre 2**, section 3 au **chapitre 3** avec « Le réveil du vieux télésiège » (DEC-049) |
| **Clôture de Steve** | `Config/Heritage` `Fence` | Décor fixe (v2.0 : ne se dégage plus) | — |
| **Refuge de Steve** (D9) | Plus haut sur la montagne, en ruine | Silhouette lointaine facultative (sinon il n'apparaît qu'au chapitre 8) | Rebâti en **chalet d'altitude « Refuge »** (D9), chapitre 8 |

---

## 8. Cas particuliers

- **Profil qui existait avant cette version** (place de test) : au chargement, la migration choisit **le plan de Steve le plus proche** de la station (`MODELES_STATION.md` §7) ; les étapes déjà faites sont **cochées en silence** (pages débloquées, **aucune prime versée deux fois**, **aucune trouvaille** pour une mission cochée en silence, DEC-030) ; la réplique d'embauche de Léa n'est pas jouée ; l'ouverture n'est pas imposée ; les plans déjà débloqués sont marqués « annoncés » (aucune page « Plus tard » rejouée). Si le carnet est déjà passé, la mission 1.3 s'ouvre au prochain moment calme (sa trouvaille est tirée, puisque le joueur la joue).
- **Clôture de Steve dégagée dans un ancien profil** : proposé au Lead de la **remettre** (gratuitement, sans message) : plus rien ne la chevauche et elle fait partie des points fixes. Aucun remboursement n'était dû (dégager valait 0 €).
- **Joueur qui ignore tout** : il passe les bulles et les boîtes ; les plaques fonctionnent comme aujourd'hui ; le chapitre finit quand même (1.3 avance même si la cinématique est passée ou désactivée). Ses trouvailles sont tirées et créditées normalement (la bannière n'exige aucune pression).
- **Joueur qui n'ouvre jamais l'onglet Modèles** : il reste sur le plan n° 1 ; la mission 1.3 part alors sur le repli (3 min après le carnet).
- **Changement de plan juste après le carnet** : la boîte de Marcel et la Lueur attendent la fin du rideau de neige (moment calme). Le quai de la vieille gare (enveloppe de 1.3) est un point fixe : il est toujours là.
- **Déconnexion au milieu d'une cinématique** : elle est considérée comme vue ; la mission reprend à l'étape suivante. Une trouvaille déjà tirée ne change pas à la reconnexion (GDD §11.6 point 7).
- **Serveur partagé** : chaque joueur voit sa propre Lueur, son propre Marcel, ses propres vestiges et ses propres enveloppes ; aucune scène n'est vue par les voisins.

---

## 9. Demandes aux autres agents (via le Studio Director)

### Lead Luau Developer
1. **`Config/Story`, chapitre 1** (aujourd'hui encore sur les objectifs du modèle D3 : `TraceSlope`, `OpenStation`, `BuildRental`, `BuildCafe`, `Star1`, `UpgradeLift`) : `Ch01M1` réussie à l'achat de `HireTickets` ; `Ch01M2` réussie quand la cinématique `Notebook` est vue (jouée, passée, courte ou désactivée) ; `Ch01M3` ouverte après `Ch01M2`, déclenchée au 1er moment calme après la 1re fermeture du menu Construire, au moins 60 s après le carnet, repli 180 s ; `Ch01MS` réussie quand `OldSign1`, `OldSign2` et le panneau rouge (plaque cachée, révélée à ≈ 6 m) sont achetés, au lieu de `clearVestiges`.
2. **Pages du journal** débloquées par les plaques : `OpenSlope`, `RentalCabin`, `CafeCounter`, `TBar4` (§4.2).
3. **Vestiges** : plus aucun « Dégager » (`clearable` ignoré ou retiré pour la clôture, les panneaux et la buvette) ; clôture remise dans les anciens profils (§8, proposition).
4. **Déclencheurs des bulles** : `CINEMATIQUE_OUVERTURE_V2.md` §5 et §6 ; nouvelles bulles de la v2.0 à `OpenTBar` et `StationFacade` ; la 2e boîte du carnet (« Ce soir… ») juste après la 1re.
5. **Moment calme** : exclure l'Aperçu et le rideau de neige d'un changement de plan.
6. **Noms neutres** des objets et clés (bible §12), comme avant.

### UI/UX
1. **Clés de textes** (`src/client/UI/Strings.luau`) : `Story.Ch01.Title`, `Story.Ch01.Question`, `Story.Ch01.Answers[1..4]`, `Story.Ch01.End` (« Fin du chapitre 1 — L'héritage. Le chapitre 2 a déjà commencé : Les premiers clients. »), `Story.Ch01.M1/M2/M3/MS.Title/JournalBefore/JournalAfter` (textes du §5, v2.0), `Story.Ch01.FlakePage` (2 lignes), `Story.Ch01.Star1` (une ligne), `Story.Ch01.Queue`, `Story.Ch01.Notebook.Marcel` (inchangée), `Story.Ch01.Notebook.Evening` (2 lignes, v2.0), `Story.Ch01.AfterGlow`, `Story.Marcel.TBarOpen` et `Story.Marcel.Facade` (v2.0), `Story.Marcel.Idle[1..7]` (§5.1, une de plus), `Story.JournalPages.*` (texte de « La piste » changé), `Story.Find.Place.Ch01.M1/M2/M3/MS` (lieux du §4.4), `Story.Letter.*`, `Story.Souvenirs[1..4]`, `Story.Find.*`, `Cinematic.Prologue.*`, `Cinematic.FirstGlow.*`, `Story.Ch01.ResortReopens` (bannière, §6.3).
2. **Clés à retirer** (v1) : `Story.Ch01.CafeNew`, `Story.Ch01.BuvetteCleared`, `Heritage.ClearWarning.Fence`, `Heritage.ClearWarning.Buvette`, `Heritage.Buvette.Repair`, `Heritage.Buvette.RepairBlocked`, et la 2e ligne de l'ancienne réplique `Star1` (« Pose ta décoration offerte où tu veux… »).
3. **Journal** : chevauchement des chapitres 1 et 2 (§5, mission 1.3) ; « Voir : la nuit de la fermeture » au carnet ; bannière de trouvaille et aide du §4.4.

### Game & Economy Design
- Trouvailles du chapitre 1 sous le plafond de 5 € (avant 25 min) avec la courbe actuelle ; prix du 3e panneau (5 € proposé, à simuler) ; moment de la 1re étoile avec la courbe du Réveil. Aucune valeur nouvelle demandée.

### Art & Blender Artist
- Inchangé : Marcel (lanterne, carnet à cordon rouge), Steve de dos (écharpe rouge), Léa, vieille gare (rideau, versions « passé » et « aujourd'hui »), vieille cabine, vieux télésiège (siège qui pend, sur le vrai vestige), vieux panneaux (3, versions vieillies), enveloppe et 4 souvenirs, effet de la Lueur, flocon à six branches, papier de la lettre et pages du journal, morceau de carte.

---

## 10. Questions ouvertes

Aucune nouvelle question en v2.0. Restent ouvertes (non tranchées, listées ailleurs pour ne pas les poser deux fois) : questions 3 (« La station rouvre » sans prise de caméra), 5 (Première Lueur resserrée à ≈ 30 s), 6 (prologue au journal) et 7 (lien de Léa) de `CINEMATIQUE_OUVERTURE_V2.md` §7 ; Q7, Q8, Q10, Q11, Q12 et Q-A à Q-E de la bible (§15) et de `CHAPITRES_02_07_RESUME.md` §6. Q9 (fin de la page du flocon) a une réponse proposée au chapitre 4 (Q-D).

---

## 11. Annexe : ce que la v2.0 retire (gardé pour mémoire)

- **Modèle D3** : guide de pose (« Ouvre la construction », « choisis Piste », « pose le départ »), tracé libre de la première piste, objectifs 1 à 6 (« Trace ta piste », « Construis le café »…) comme étapes et leurs primes (5, 10, 15, 30, 40, 40 €). Remplacés par les plaques du Réveil et leurs primes (DEC-043).
- **Accueil de Marcel en boîte de 2 lignes** fermée par l'ouverture de la construction : remplacé par la bulle M1.
- **« Tu as vu ? Celui-là est reparti. Pas de skis, pas de ski ! »** : la location est achetée avant le 1er skieur.
- **Choix « vieille buvette ou café neuf »** et ses répliques (« Joli café ! », « dans les planches de la vieille buvette ») : DEC-051, DEC-052.
- **« Pose ta décoration offerte où tu veux. Les jolis coins attirent du monde. »** (étape de la 1re étoile) : contraire à DEC-098 (plus de pose libre).
- **« Démolir le café-buvette la remet en ruine »** et **« Dégager un vestige »** (clôture, buvette, pose qui chevauche un vestige, textes d'aperçu) : la démolition et la pose libre n'existent plus (DEC-098) ; la buvette n'est pas dégageable (DEC-052).
- **Cinématique de palier « La station rouvre » (8 s)** : proposée en moment dans le monde (§6.3).
- **Comparaison avec l'arrivée `ArrivalFirst`** (33 s) : remplacée par l'ouverture de 8 s.
- Idées plus anciennes (v1.0, v1.1) : lettre de Darmont en épilogue (écartée par DEC-031 point 6, réutilisable au chapitre 6) ; vieux refuge réparé en café (remplacé par la vieille buvette) ; étapes sans aucun argent (remplacées par les trouvailles) ; « Ce soir, ne regarde pas trop le sommet » et « Tu as dû voir la lune sur la glace » (incohérentes avec la vérité de DEC-031 point 5).

## 12. Journal des changements
- **v2.0 (2026-12-09)** : réécriture complète sur le Réveil, le carnet de plans (`CINEMATIQUE_OUVERTURE_V2.md` v2.3, `CARNET_PLANS_EMILE.md`) et DEC-098 ; nouvelles conditions des missions (plaques), lieux des enveloppes, pages du journal, bulles `OpenTBar` et `StationFacade`, 2e boîte du carnet, réplique d'attente sur le carnet ; vestiges en points fixes, fin du « dégager » ; répliques de pose libre, de déplacement et de démolition retirées (§11).
- **v1.2 (2026-12-07)** : DEC-049 à DEC-052 (découpage, buvette, télésiège à x ≈ −125, fin du chapitre).
- **v1.1 (2026-12-06)** : télésiège de Steve, trouvailles de Steve, vieille buvette, vérité de la Lueur, épilogue Darmont retiré, repli de 1.3 à 5 min.
