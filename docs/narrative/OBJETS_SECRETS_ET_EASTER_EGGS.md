# Objets secrets et easter eggs : textes et mise en scène

Propriétaire : narrative-designer · Créé le 2026-12-09 · Statut : **généré** (document seulement ; rien n'est en jeu, rien n'est dans `Strings.luau`).
Cadre : DEC-097 points 15 à 21 (`docs/Decisions.md`) ; `docs/design/ECONOMIE_BOUTIQUE_V2.md` §17.6 (diamant givré), §17.9 (objets secrets), §17.11 (easter eggs) ; `docs/NARRATIVE_BIBLE.md` v1.5 (§2, §4.2, §5, §12, §12 bis).
**Les chiffres (chances, durées, recharges, récompenses) sont ceux de l'économie.** Ce document n'en fixe aucun ; il écrit les textes, les déclencheurs et les lieux.

Légende : **[Spec]** repris de §17 ou d'une décision ; **[Ajout]** proposé ici, à valider ; **[Question]** à trancher (§7).

Règles d'écriture suivies partout :
- au plus **90 caractères par ligne** (contrôle en §8), une ou deux lignes par message, lisibles à la manette ;
- aucun mot d'arme, aucune moquerie, rien qui fasse peur ;
- adresse neutre (« toi », `{joueur}`), aucun accord qui donne un genre au joueur ;
- **secrets de la bible (§12)** : jamais « Lueur », jamais « grotte » ni « cristal » à l'écran, aucune source de lumière bleue qui pulse, rien sur la fermeture, Darmont ou la carte.

---

## 1. Quête de la lanterne de Steve (`SecretLantern`)

### 1.1 Résumé
**[Spec]** Dès que le joueur obtient la lanterne, une quête en 3 étapes s'ouvre, **une seule fois** : (1) allumer la lanterne aux vestiges de Steve ; (2) trouver 4 gravures à moins de 60 studs des vestiges, invisibles sans la lanterne allumée (visibles à 15 studs d'elle) ; la flamme change de couleur quand on approche ; (3) ouvrir la cache sous l'ancien guichet : 1 coffre de l'aurore et une page du journal. Durée visée : 8 à 12 min. Le renard ne montre pas les gravures.

**[Ajout] Le lieu** : tout se passe autour de la **gare historique de Steve** (`Config/Heritage` `OldStation`, (−158 ; −60) m, jamais dégageable, présente dans toute vallée de joueur). Son **guichet au rideau métallique** est « l'ancien guichet » : c'est celui que ferme Steve dans le prologue et derrière lequel Marcel trouve l'enveloppe du chapitre 1. Ce n'est **pas** le comptoir où le joueur encaisse ses clients (20 ; −60). Dans tous les textes : « la vieille gare » ou « la gare de Steve », jamais « la gare » seule (risque de confusion avec la gare du village, CINEMATIQUES_VILLAGE C6).

**[Ajout] Pourquoi les gravures sont invisibles** (explication du monde, jamais affichée en entier) : Steve les a gravées si légèrement que seule la lumière rasante de sa lanterne les fait ressortir. C'est un tour d'artisan, pas de la magie ; la page de la cache le dit avec ses mots.

**[Ajout] Comment la lanterne arrive** : la carte de révélation dit qu'elle était au fond du coffre, enveloppée dans une vieille écharpe rouge (l'écharpe de Steve, Art Bible et bible §4.2). Aucun texte n'explique comment elle est arrivée là : c'est un trésor, pas une énigme de plus.

**Sans spoiler** : la quête parle d'accueil, de chaleur et de lanterne. Elle ne dit rien de la Lueur, du sommet, de la fermeture, de la carte ni de Darmont. Elle peut se jouer à n'importe quel chapitre, même si le joueur ignore l'histoire (D13 : jamais obligatoire, rien n'est verrouillé).

### 1.2 Titre et textes du journal
- **Titre de la quête** : **La lanterne de Steve**
- *Journal, avant* (2 lignes) : « La lanterne de grand-père a refait surface. » / « Marcel dit qu'elle voit ce que les yeux ne voient pas. »
- *Journal, après* (2 lignes) : « Steve avait gravé quatre phrases autour de sa vieille gare. » / « Sous le guichet, il t'avait gardé une surprise. »
- Rangement : section **« Secrets »** du journal, hors des chapitres (elle ne compte dans aucun chapitre et n'en retarde aucun).

### 1.3 Les 3 étapes (objectif affiché, une ligne)

| Étape | Objectif affiché | Condition de réussite (serveur) | Durée visée |
|---|---|---|---|
| 1 | **Allume la lanterne de Steve près de sa vieille gare.** | Lanterne utilisée (allumée) par son propriétaire, dans **sa** vallée, à moins de 40 studs du centre de `OldStation` | 1 à 2 min (trajet compris) |
| 2 | **Trouve les gravures de Steve autour de la vieille gare ({n}/4).** | Chaque gravure compte quand le joueur, lanterne allumée, s'en approche à moins de 15 studs et qu'elle s'est affichée **2 s** (le temps de la lire) | 5 à 8 min |
| 3 | **Ouvre la cachette sous le vieux guichet.** | Action (Carré / E / toucher) sur la latte du plancher derrière le comptoir, après les 4 gravures | 1 à 2 min (coffre et page compris) |

Messages courts de l'étape 1 (une ligne, en bulle) :
- Allumée loin de la gare, dans sa vallée : « La flamme reste toute petite. Elle attend la vieille gare. »
- Allumée dans la vallée d'un autre joueur : « Ce n'est pas la gare de Steve. La lanterne veut rentrer chez toi. »
- Réussite : « La flamme grandit. Quelque chose, ici, l'attendait. »

Messages de l'étape 2 :
- À chaque gravure : « Une gravure de Steve ! ({n}/4) » (la phrase gravée s'affiche en même temps, §1.4).
- À la 4e : « Les quatre phrases sont là. Le vieux guichet t'attend. »

Message de l'étape 3 :
- Ouverture : « Une latte se soulève. Dessous, une boîte de Steve. »

### 1.4 Les 4 gravures

**[Ajout] Signe de chaque gravure** : une **petite lanterne** gravée, suivie de 1 à 4 **encoches** (son numéro). Pas de flocon à six branches : ce symbole est réservé au chemin du chapitre 5.
Le joueur les trouve **dans n'importe quel ordre** ; le journal les range toujours de I à IV, et le message se lit d'un trait quand les 4 sont trouvées.

| N° | Texte gravé (une ligne) | Où la placer (description, à régler par l'Art) | Indice du journal (§1.5) |
|---|---|---|---|
| I | « Une station, ce n'est pas des câbles et des planches. » | **Sur la vieille poutre tombée au pied de la grande poulie rouillée**, côté amont de la gare, à hauteur des yeux une fois debout à côté | « Là où le câble faisait demi-tour. » |
| II | « C'est une fenêtre allumée pour ceux qui ont froid. » | **Sous le long banc de bois du quai**, devant le rideau du guichet (face au front de neige) ; on la lit en se penchant, lanterne basse | « Là où l'on attendait, assis, la vieille cabine. » |
| III | « Si tu lis ces mots, tu as rallumé la mienne. » | **Sur une grosse pierre du soubassement, à l'arrière de la gare** (côté opposé au quai, face à la forêt), au ras de la neige | « Derrière, là où personne ne passe jamais. » |
| IV | « Garde-la allumée. Sous le guichet, je t'ai laissé de quoi continuer. — É. » | **Sur une borne de pierre au bord du chemin**, à mi-chemin entre la porte de la gare et le panneau « Station fermée » (≈ 40 studs de la gare) ; si aucun rocher n'est là, l'Art en pose un | « Là où le chemin dit au revoir à la gare. » |

**Le message complet**, affiché dans le journal quand les 4 sont trouvées :
> Une station, ce n'est pas des câbles et des planches.
> C'est une fenêtre allumée pour ceux qui ont froid.
> Si tu lis ces mots, tu as rallumé la mienne.
> Garde-la allumée. Sous le guichet, je t'ai laissé de quoi continuer. — É.

Lecture voulue : « la mienne » = ma fenêtre allumée, ma station. C'est un message sur l'accueil, cohérent avec Steve (« ma montagne », note d'espoir) ; il ne parle d'aucune lumière au sommet.

**Toutes les gravures sont à moins de 60 studs de la gare de Steve, la cache comprise** ; elles couvrent ses quatre côtés (amont, quai, arrière, chemin), pour qu'on tourne autour de la ruine comme Steve faisait sa ronde.

### 1.5 La flamme et l'aide (le mystère ne bloque jamais)
**[Ajout]** La flamme se règle sur la gravure non trouvée la plus proche :

| Distance | Flamme | Son | Vibration |
|---|---|---|---|
| plus de 30 studs | ambre, petite et calme | — | — |
| 15 à 30 studs | **or**, plus haute | léger tintement de verre | — |
| moins de 15 studs | **blanc chaud**, elle crépite ; la gravure apparaît en fondu (1 s) | crépitement doux | une brève (réglable, DEC-020) |

- **Jamais de bleu** dans la flamme ni sur les gravures (le bleu est celui de la Lueur, bible §12 et §12 bis). Changement de couleur lent, au plus une pulsation par seconde, aucun flash.
- **Aide progressive** : après **2 min** sans nouvelle gravure, l'indice de la plus proche s'affiche dans le journal et en rappel sous l'objectif (« Indice : Là où le câble faisait demi-tour. ») ; après **2 min** de plus, la flamme **penche** doucement vers elle. Les indices restent ensuite dans le journal.
- Les capacités de découverte (renard au collier d'or, couronne, montgolfière) **ne montrent pas** les gravures : seule la lanterne les révèle (spec pour le renard ; extension proposée aux deux autres).
- Les gravures sont **locales** : seul le porteur de la lanterne les voit. Ses amis ne voient rien (ils peuvent l'accompagner).

### 1.6 La cache et la page du journal
**[Ajout] La cache** : derrière le comptoir du guichet, une latte du plancher plus claire que les autres porte la petite lanterne gravée. À l'étape 3 elle se soulève : une **boîte en fer** de Steve. Dedans, **le coffre de l'aurore** [Spec] et **une page volante de son journal**. Aucun argent (§17.8 règle 2 : un objet de coffre ne touche jamais l'argent) : pas de trouvaille de Steve ici.

**Page volante du journal de Steve — « Le soir de la lanterne »** (rangée dans le journal, onglet « Pages », marquée « page volante » pour ne pas la confondre avec les **pages arrachées** de l'histoire) :
> Grosse journée. La file du guichet descendait jusqu'à la buvette.
> Ce soir, j'ai fait le tour de la gare avec ma lanterne, comme chaque soir.
> Je compte les skis rangés. Quand il n'en manque aucun, je souffle la flamme.
> J'ai gravé quatre phrases autour de la gare. Seule ma lanterne sait les lire.
> Un jour, cette lanterne passera dans d'autres mains. Ces mots seront pour elles.
> Ce qu'on bâtit avec les mains, on le garde avec le cœur. — É.

La page n'a pas de date (rien sur les années ni sur la fermeture).

### 1.7 Marcel (2 répliques au plus)
Marcel reste à la gare de Steve. Ses deux répliques sont des boîtes de dialogue (2 lignes, passables d'une touche), jouées au premier « moment calme » (bible §9), jamais pendant la pose ni un menu ; si le joueur est loin, elles vont au journal.

| Quand | Marcel |
|---|---|
| La quête s'ouvre (lanterne obtenue) | « Ho là ! La lanterne de Steve… Je la croyais perdue depuis trente ans. » / « Allume-la près de sa vieille gare. Il disait qu'elle voyait ce que les yeux ne voient pas. » |
| Après l'étape 3 | « Hum. Il t'a laissé un mot, hein ? Il en cachait partout, ce vieux renard. » / « Garde-la allumée, {joueur}. Ça lui ferait plaisir. » |

Exclamations sonores : « Ho là ! », puis « Hum. » (bible §4.2). Marcel ne parle ni de sa propre lanterne, ni de « ronde », ni de « promesse » (indices du faux suspect gardés pour l'histoire).

### 1.8 Après la quête
- **[Spec]** La lanterne reste un objet à utiliser (lumière chaude de 20 studs) et **rallume les gravures** quand on la porte près de la gare.
- Bulle quand on rallume une gravure déjà trouvée (au plus une fois par visite) : « Les mots de Steve brillent encore. »
- La quête ne se rejoue pas ; la cache reste ouverte et vide (« La boîte de Steve est vide. Tu as déjà tout trouvé. »).

### 1.9 Carte de révélation et description
- **Nom affiché** : Lanterne de Steve
- **Description** (2 lignes) : « Sa vieille lanterne de laiton, un É gravé sur le chapeau. » / « Elle voit ce que les yeux ne voient pas. »
- **Sous-titre de la carte** : « Trouvée au fond du coffre, enveloppée dans une écharpe rouge. »

---

## 2. Les 5 easter eggs (§17.11)

**[Spec]** Chacun, la 1re fois : une page du « Carnet des secrets » et 1 coffre alpin. Aucun argent, aucune XP. **[Ajout]** Chaque réussite affiche **un message** (une ligne, au moment même) et ajoute **une page** au Carnet (titre + 1 ou 2 lignes). Les fois suivantes, l'effet se rejoue (c'est un plaisir) mais sans message ni récompense. Hors course et hors cinématique (§17.8 règle 5).

### 2.1 Cor au sommet au coucher du soleil (`HornGold`)
- **Déclencheur** : jouer du Cor des Alpes doré à moins de 60 studs du **point le plus haut du massif commun** (`MET_Map.Massif.Summit`), quand l'heure du jeu est entre **17 h 30 et 18 h 30** (plateau « Coucher » de `Config/DayLighting` : 17,4 à 18,5 h, ≈ 80 s réelles).
- **Ce qui se passe** : trois échos de plus en plus lointains, puis la montagne « répond » : un air de cor doux revient de l'autre versant (son seul, **sans voix**). Les joueurs à moins de 100 studs l'entendent ; la récompense va à celui qui a joué.
- **Message** : « Le soleil se couche, et la montagne te répond. »
- **Page du Carnet** — *La montagne qui chante* : « Steve disait que la montagne répond à qui lui joue un air au coucher du soleil. »
- Garde-fou : aucune lumière ni effet sur le sommet lui-même (le sommet est le lieu de la Lueur, bible §12).

### 2.2 Carnet de nature (`GadgetCamera`)
- **Déclencheur** : en mode photo, cadrer un **animal sauvage** de la planche 163, assez près (proposé : il occupe au moins 1/10 de la hauteur de l'image, à moins de 40 studs). Une page par animal ; l'easter egg se déclenche à la 6e. **Les compagnons des joueurs ne comptent pas** (renard, chouette, chamois de braise…).
- **Message à chaque animal** : « Nouvelle page du carnet de nature ! ({n}/6) »
- **Pages du carnet** (une ligne chacune) :

| Animal | Ligne de la page |
|---|---|
| Chamois | « Le chamois : il saute de rocher en rocher sans jamais glisser. » |
| Bouquetin | « Le bouquetin : ses cornes racontent son âge, un anneau par année. » |
| Renard | « Le renard : sa queue lui sert d'écharpe quand il dort dans la neige. » |
| Marmotte | « La marmotte : elle siffle pour prévenir toute sa famille. » |
| Oiseaux sur la branche | « Les petits oiseaux : ils gonflent leurs plumes pour rester au chaud. » |
| Chouette | « La chouette : elle chasse sans bruit, ses plumes sont douces comme la neige. » |

- **Message à la 6e** : « Ton carnet de nature est complet. Steve aurait adoré. »
- **Page du Carnet des secrets** — *Le carnet de nature* : « Six animaux, six portraits. La montagne a ses habitants, et tu les connais tous. »

*Note* : la page de la chouette dit « chasse » au sens de l'animal qui se nourrit ; si l'on veut zéro ambiguïté pour les plus jeunes, variante : « La chouette : elle vole sans un bruit, ses plumes sont douces comme la neige. » **Variante recommandée.**

### 2.3 Clarine et chamois (`GadgetCowbell`)
- **Déclencheur** : sonner la clarine à moins de 40 studs de la **harde de chamois**, entre **6 h et 8 h** (heure du jeu : aube puis début du matin, ≈ 100 s réelles ; l'aube seule, 6 h à 7 h, ne dure que ≈ 25 s, trop court pour s'y rendre).
- **Ce qui se passe** : les chamois relèvent la tête, s'approchent, puis suivent le joueur **1 min** à distance polie (ils ne bloquent jamais le passage), puis repartent vers leurs rochers.
- **Message** : « Les chamois s'approchent : la clarine leur plaît. Ils te suivent un moment. »
- **Page du Carnet** — *Le réveil des chamois* : « Steve disait qu'à l'aube, les chamois suivent le son d'une clarine. Il avait raison. »
- **[Question 3]** La harde n'a pas encore de lieu : proposé, un **pierrier ensoleillé du massif commun**, visible de loin, à l'écart des pistes, du chemin du flocon (ch. 5) et du sommet.

### 2.4 Cloche de la chapelle (`GadgetSkyLantern`)

**La chapelle n'existe dans aucun document d'histoire** ; mais l'Art a déjà un modèle (`MET_Landmark_Chapel_A`, chapelle d'alpage à clocher, 1 502 triangles, lot P4, **généré et exporté, pas importé**, fiche `assets/models/landmarks/chapel_FICHE.md`, avec une lanterne à la porte), et le GDD la range parmi les **repères du massif** (GDD l.382, Art Bible §26 n° 5).

**[Ajout] Proposition de lieu** : dans le **massif commun**, sur un **replat en lisière de forêt, à mi-pente**, visible depuis les vallées des joueurs, au bout d'un **chemin de raquettes** bordé de **8 à 10 bornes-lanternes** éteintes. À l'écart du sommet, du chemin du flocon (ch. 5), du vieux télésiège de Steve et des pistes de course. Nom proposé : **la chapelle de la Combe** (combe = petit vallon). Ce n'est qu'un repère d'alpage : aucun texte religieux.

**[Ajout] Sa petite histoire, liée à Steve** : bien avant la station, les bergers l'avaient bâtie sur le replat. Steve y a remonté une cloche. De son temps, chaque soir, **trois coups** voulaient dire « dernière descente : tout le monde rentre au chaud », et Steve allumait les lanternes du chemin pour que personne ne se perde. Depuis la fermeture, la cloche se tait (rien n'explique pourquoi : on reste loin du secret du ch. 9).

- **Déclencheur** : lâcher la Lanterne volante à moins de 20 studs de la porte de la chapelle, **la nuit** (19 h à 7 h, heure du jeu).
- **Ce qui se passe** : la lanterne monte devant le clocher ; la cloche sonne **3 coups** lents ; les bornes-lanternes du chemin s'allument **une à une**, de la chapelle vers la vallée (lumière ambre), pendant 2 min. Les joueurs à moins de 100 studs voient et entendent ; la récompense va à celui qui a lâché la lanterne.
- **Message** : « Trois coups de cloche : la dernière descente. Les lanternes du chemin s'allument. »
- **Page du Carnet** — *La cloche du soir* : « Du temps de Steve, la cloche du soir ramenait tous les skieurs au chaud. » / « Et lui, il allumait les lanternes du chemin, une à une. »
- Ambre seulement, jamais de bleu ; sonnerie douce, volume réglé avec les effets sonores.

### 2.5 Flambeaux de la piste noire (`GadgetTorch`)
- **Déclencheur** : descendre **une piste noire** (porte de départ → arrivée, ou haut → bas du tracé si la piste n'a pas de portes), **la nuit**, la Torche des flambeaux allumée tout du long. **Pas pendant une course** chronométrée (§17.8 règle 1) : la descente se fait en ski libre.
- **Ce qui se passe** : dès le premier virage, des **pisteurs** apparaissent au bord de la piste, torche levée, tous les 30 à 40 studs, et forment une haie de lumière jusqu'en bas (effet local, vu par le joueur et ses amis qui descendent avec lui, à moins de 30 studs) ; ils saluent au passage, puis s'éteignent doucement.
- **Message** (à l'arrivée) : « Descente aux flambeaux ! Les pisteurs ont éclairé la noire pour toi. »
- **Page du Carnet** — *La descente aux flambeaux* : « Chaque hiver, Steve et ses pisteurs descendaient la noire, torches à la main. » / « C'était leur façon de fêter la neige. »

---

## 3. Boule à neige de la vallée (`SecretSnowGlobe`)

**[Spec]** On la secoue : il neige 10 min sur sa vallée (tous les joueurs présents la voient), recharge 2 h ; givré à 4 % pour le propriétaire ; +10 % de vitesse hors course pour lui et ses amis présents ; 5 flocons dorés à 1 éclat chacun, une neige toutes les 2 h par joueur.

| Moment | Qui le voit | Texte |
|---|---|---|
| **Annonce sur le serveur** (début de la neige) | tous les joueurs du serveur, **si la vallée accepte les visites** ; sinon les amis seulement | « Il neige de l'or sur la vallée de {joueur} ! Flocons dorés pendant 10 min. » |
| Variante courte (si la ligne dépasse 90 caractères) | idem | « Neige dorée chez {joueur} : 10 min ! » |
| Le propriétaire secoue la boule | lui | « Tu as secoué la boule à neige : il neige sur ta vallée pendant 10 min ! » |
| Un joueur présent dans la vallée | lui | « Il neige ! Attrape les flocons dorés. ({n}/5) » |
| 5 flocons attrapés | lui | « Cinq flocons dorés : +5 éclats ! » |
| Flocons déjà pris dans les 2 dernières heures | lui | « Tu as déjà tes flocons dorés. Les prochains dans {temps}. » |
| Bonus de vitesse | propriétaire et amis présents | « Neige légère : +10 % de glisse hors course. » |
| Écran du coffre | propriétaire | « Givré : 4 % (boule à neige) » **[Spec, §17.6]** |
| Fin de la neige | propriétaire | « La neige s'arrête. La boule sera prête dans {temps}. » |
| Charge revenue | propriétaire | « Ta boule à neige est prête. » |

- **Description de l'objet** (2 lignes) : « Une boule de verre où dort ta vallée. » / « Secoue-la : il neige, et quelques flocons d'or tombent avec la neige. »
- « Neige dorée » est un nom d'usage : la neige reste blanche, ce sont les **5 flocons** qui sont dorés (Art : or chaud, jamais bleu).

---

## 4. Clé de glace (`SecretIceKey`)

### 4.1 Le nom du lieu : pas de « grotte » à l'écran
La spec l'appelle « **grotte de glace** ». Or la bible (§12) interdit le mot **« grotte » à l'écran avant le chapitre 8**, et la carte de l'histoire mène justement à une « grotte gelée » (ch. 8), puis à la Grotte de Cristal (ch. 9). Un joueur qui obtient la clé au chapitre 2 ne doit ni lire ce mot ni croire qu'il a trouvé le lieu de l'histoire.
**[Ajout] Nom affiché proposé : « la Salle de glace »** (identifiant de travail neutre : `IceHall`). « Grotte de glace » reste le nom des documents de conception. **[Question 1]**

Consignes pour l'Art (pour qu'on ne la confonde jamais avec le lieu de l'histoire) : glace blanche et vert d'eau, cascade gelée, stalactites, lanternes de laiton **ambre** à l'intérieur ; **aucun cristal taillé, aucune lumière bleue qui pulse**, aucune paroi qui « s'illumine en bleu » (image réservée à la cinématique 9). Placée dans le massif commun **loin** du sommet et du chemin du flocon.

### 4.2 Textes

| Moment | Qui le voit | Texte |
|---|---|---|
| Approche de la porte, **sans** la clé | tout joueur | « Une porte de glace, scellée. Au centre, une serrure en forme de flocon de givre. » / « Il faudrait une clé qui ne fond jamais. » |
| Approche **avec** la clé (bouton) | le porteur | « Ouvrir avec la clé de glace » |
| Ouverture | le porteur et ses amis proches | « La glace chante, et la porte s'ouvre. » |
| Invitation d'un ami | l'ami | « {joueur} t'ouvre la porte de glace. Entrer ? » |
| **Entrée dans la Salle de glace** | celui qui entre | « La Salle de glace. Ici, l'hiver garde ses trésors. » |
| Coffres du porteur | le porteur | « Coffres à prendre cette semaine : {n}/5 » |
| Plus de coffres | le porteur | « La Salle est vide pour cette semaine. Nouveaux coffres dans {temps}. » |
| Coffre de l'ami | l'ami | « Un coffre du sommet t'attend : c'est ta part de la semaine. » |
| Ami déjà servi | l'ami | « Ta part de la semaine est déjà prise. Reviens dans {temps}. » |
| Sortie | tous | « La porte de glace se referme doucement derrière toi. » |

- « Serrure en forme de flocon de givre » : un flocon **simple** (pas à six branches gravées comme le symbole du ch. 5) ; l'Art peut préférer une serrure en étoile de givre. Si le doute subsiste, remplacer par « une serrure étroite et brillante ».
- **Description de l'objet** (2 lignes) : « Une clé taillée dans une glace qui ne fond jamais. » / « Quelque part dans le massif, une porte l'attend. »
- Les nombres (5 coffres, 4 du sommet + 1 Légendaire ou mieux, 1 par ami et par semaine) suivent la **variante B recommandée** ; la variante A ne change que la ligne « Coffres à prendre ». En attente du créateur (§17.17 question 1).

---

## 5. Annonce du diamant givré (§17.6)

**[Spec]** Annonce sur le serveur seulement, une fois, sans son pour les joueurs en cinématique.

| Cas | Texte |
|---|---|
| **Modèle** | « {joueur} a obtenu {objet} en diamant givré, n° {numero} ! » |
| **Variante courte** (si le modèle dépasse 90 caractères une fois rempli) | « {joueur} : diamant givré n° {numero} ! » |
| Numéro en attente (compteur indisponible) | « {joueur} a obtenu {objet} en diamant givré ! » (courte : « {joueur} : un diamant givré ! ») |
| Pour le gagnant (sa carte, pas sur le serveur) | « Diamant givré ! {objet}, n° {numero}, rien qu'à toi. » |
| Gagnant, numéro attribué à la reconnexion | « Ton diamant givré a reçu son numéro : n° {numero}. » |

Règle de choix : le serveur remplit le modèle ; s'il dépasse 90 caractères (nom Roblox long + nom d'objet long, p. ex. « Chapeau tyrolien à l'edelweiss d'or »), il envoie la variante courte. `{objet}` = nom affiché avec son article (« la Statue d'or du chamois », « le Carrousel… ») : à fournir par le catalogue (UI/UX), sinon le nom seul.

---

## 6. Clés de textes proposées (UI/UX, `src/client/UI/Strings.luau`)

Préfixes neutres (bible §12 : une clé ne dévoile rien) :
- `Secret.Lantern.Title`, `.JournalBefore`, `.JournalAfter`, `.Step1`…`.Step3`, `.Step1.Far`, `.Step1.OtherValley`, `.Step1.Done`, `.Found` ({n}), `.AllFound`, `.CacheOpen`, `.CacheEmpty`, `.Relit`, `.Engraving1`…`.Engraving4`, `.Hint1`…`.Hint4`, `.Page.Title`, `.Page.Body`, `.Marcel.Open`, `.Marcel.Done`, `.Card.Desc`, `.Card.Sub`.
- `Secret.Globe.Announce`, `.AnnounceShort`, `.Shaken`, `.Catch` ({n}), `.CaughtAll`, `.AlreadyCaught` ({temps}), `.Speed`, `.End` ({temps}), `.Ready`, `.Card.Desc`.
- `Secret.IceKey.DoorLocked`, `.DoorOpenPrompt`, `.DoorOpened`, `.FriendInvite`, `.HallEnter`, `.HallCount` ({n}), `.HallEmpty` ({temps}), `.FriendChest`, `.FriendDone` ({temps}), `.Exit`, `.Card.Desc`, `.PlaceName`.
- `EasterEgg.Horn.*`, `EasterEgg.Nature.*` (`.Chamois`, `.Ibex`, `.Fox`, `.Marmot`, `.Birds`, `.Owl`, `.Complete`), `EasterEgg.Cowbell.*`, `EasterEgg.Chapel.*`, `EasterEgg.Torches.*` (chacun : `.Message`, `.PageTitle`, `.PageBody`).
- `Chest.Diamond.Announce`, `.AnnounceShort`, `.AnnouncePending`, `.AnnouncePendingShort`, `.Owner`, `.OwnerNumbered`.

Aucune réplique de ce document n'est une réplique de cinématique : pas de version anglaise de doublage à écrire (D13). La traduction passe par la table de traduction habituelle.

---

## 7. Questions pour le créateur (classées)

1. **« Grotte de glace » → « Salle de glace » à l'écran ?** La bible interdit « grotte » avant le chapitre 8, et l'histoire a déjà sa grotte gelée (ch. 8) et sa Grotte de Cristal (ch. 9). **Recommandation : oui**, « la Salle de glace », sans cristal ni lumière bleue.
2. **La chapelle de la Combe** dans le massif commun, au bout d'un chemin de bornes-lanternes, avec la cloche du soir de Steve ? **Recommandation : oui** (le modèle existe déjà).
3. **La harde de chamois** sur un pierrier du massif commun, fenêtre de **6 h à 8 h** au lieu de « l'aube » seule (25 s réelles) ? **Recommandation : oui.**
4. **Hors de mon périmètre, signalé seulement** : la **« Couronne de cristal »** (Mythique, §17.4.5) affiche le mot « cristal », que la bible garde pour le chapitre 9 (Grotte de Cristal) ; « cristal » apparaît aussi dans les descriptions de la Flèche, de la Motoneige et de la Baguette de l'aurore. Proposé : **« Couronne des cimes »** et « glace » ou « verre de givre » dans les descriptions. À trancher avec l'économie (propriétaire du catalogue).

---

## 8. Demandes aux autres agents

- **Art** : (a) placer les 4 gravures et la latte de la cache sur `MET_Heritage_OldStation` (poutre tombée près de la poulie ; dessous du banc du quai ; pierre du soubassement arrière ; borne de pierre sur le chemin du panneau), petite lanterne gravée + 1 à 4 encoches, invisibles par défaut ; (b) chapelle `MET_Landmark_Chapel_A` à importer (après le « oui », DEC-025), replat du massif commun, cloche visible, 8 à 10 bornes-lanternes ; (c) pierrier des chamois ; (d) Salle de glace (porte scellée, intérieur sans cristal ni bleu pulsé) ; (e) flocons dorés, flamme ambre / or / blanc chaud ; (f) pisteurs à torche (silhouettes simples, locaux).
- **Lead** : quête `SecretLantern` dans la sauvegarde (`ln` du §17.12 : étape 0 à 3 + 4 bits) ; conditions serveur du §1.3 (distance à `OldStation`, 15 studs + 2 s, action sur la latte) ; aide à 2 et 4 min ; gravures **exclues** des capacités de découverte (renard, couronne, montgolfière) ; easter eggs : zones et fenêtres horaires du §2 (heure du cycle serveur), compagnons exclus du carnet de nature, course exclue des flambeaux, bits `ee` et `cn` ; annonces : choix modèle / variante courte à 90 caractères, annonce de la boule seulement si les visites sont ouvertes (sinon amis), sans son en cinématique.
- **UI/UX** : clés du §6 ; section « Secrets » et onglet « Pages » (page volante) du journal ; Carnet des secrets (5 pages) et carnet de nature (6 pages) ; article de chaque nom d'objet pour `{objet}`.
- **Économie** : aucune valeur nouvelle ; confirmer que la quête de la lanterne **ne donne pas** de trouvaille de Steve (aucun argent) ; trancher le nom de la Couronne (question 4).

### Contrôle des longueurs
Toutes les lignes affichées de ce document (objectifs, gravures, page, répliques, messages, annonces) font **au plus 90 caractères** une fois les variables remplacées par une valeur courte ; les deux annonces qui peuvent dépasser (boule à neige, diamant) ont une variante courte. Contrôle exécuté localement le 2026-12-09 : script de la session (texte entre « », variables remplacées par `Joueur_12345`, « la Statue d'or du chamois », 4, 12, « 1 h 20 ») → « trop longues: 0 ».

## 9. Journal des changements
- **v1.0 (2026-12-09)** : création. Quête de la lanterne (titre, 3 objectifs, 4 gravures et leur message, aide, cache, page volante, 2 répliques de Marcel) ; 5 easter eggs (déclencheurs, effets, messages, pages du Carnet ; chapelle de la Combe proposée) ; boule à neige, clé de glace (« Salle de glace »), diamant givré ; clés de textes ; 4 questions.
