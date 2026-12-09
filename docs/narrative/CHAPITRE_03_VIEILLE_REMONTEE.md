# Chapitre 3 — La vieille remontée

Propriétaire : narrative-designer · Relecteur : Studio Director · Dernière mise à jour : 2026-12-08 · Statut : **v1.0 (généré ; document seulement, rien n'est codé ni vu en jeu)**
Cadre : `docs/NARRATIVE_BIBLE.md` v1.3, D13, D12, D9 (site du sommet secret jusqu'à sa découverte), DEC-031 (la vieille remontée de Steve est un télésiège), **DEC-049** (section 3 au chapitre 3, avec sa cinématique), DEC-051 (vestige à x ≈ −125, 2e couloir, ligne `EmileChair`), **DEC-059** et `docs/design/GRAND_CHALET.md` §2 (sentier ouvert par la section 3, pierre de Steve, indice de Marcel 20 min après), GDD §11.3. Règles communes : `CHAPITRES_02_07_RESUME.md` §2.

---

## 1. Résumé

**[Audit]** Réparation de la première remontée de Steve *(DEC-031 : un télésiège)*. Indice : une photo de Steve avec un homme en costume, datée de la veille de la fermeture ; deuxième morceau de carte. Cinématique de fin : n° 4 « Le réveil du vieux télésiège » (titre proposé, Q12) : engrenages, poussière, premier siège qui repart, soleil qui perce ; gros plan sur la photo mystérieuse.

**[Interprétation]** La bible (§6.3) disait « s'ouvre avec la section 3 et se termine par la cinématique » : les deux tombent au même achat. Je propose : le chapitre **s'ouvre quand la plaque de la section 3 est proposée** (section 2 achetée et chapitre 2 fini), et **se termine** avec la cinématique déclenchée par l'achat de la section 3 (DEC-049).

**[Ajout]** Deux missions principales : payer le haut de la ligne, puis « La photo » (cinématique, dialogue, morceau de carte, question). Une mission secrète, **« La pierre de Steve »**, habille la découverte du site du sommet, qui existe déjà dans le jeu (`GRAND_CHALET.md` §2) : l'histoire ajoute seulement un flocon gravé sur la pierre et une page de journal. Une mission secondaire, **« La deuxième piste »**, donne un nom de Steve à la 2e piste du joueur.

**Durée** : ≈ 5 à 10 min de missions principales (joueur central : section 3 vers 26 min) + 5 à 10 min de mission secrète. Très court face aux ≈ 2 h de l'audit (Q11).

**Argent** : la section 3 est un **achat** (prix de l'économie, inchangé). Les missions se terminent par une **trouvaille de Steve** (règle du GDD §11.3 ; après 25 min de station ouverte, le plafond de 5 € ne s'applique plus). La mission « La deuxième piste » reprend la prime de l'objectif existant `SecondSlopeColor` (versée une seule fois par le système d'objectifs). Aucune prime nouvelle.

---

## 2. Déroulé du chapitre

| Repère (indicatif) | Jeu | Histoire | Mission |
|---|---|---|---|
| section 2 achetée + chapitre 2 fini | Plaque « section 3 » visible | Message d'une ligne « Chapitre 3 : La vieille remontée » | 3.1 |
| ≈ 26:00 | Section 3 achetée ; le télésiège repart ; le portillon de la gare du haut s'ouvre (GRAND_CHALET §2.2) | **Cinématique « Le réveil du vieux télésiège »** ; photo ; 2e morceau de carte ; Marcel ; question | 3.2 → fin du chapitre |
| ≈ 28 à 34 min (central) | Découverte du site du sommet (pierre de Steve, cinématique de palier de 8 s déjà prévue) | Flocon gravé sur la pierre ; page de journal | 3.S |
| quand la 2e piste est débloquée | Objectif `SecondSlopeColor` | Marcel donne un nom de Steve à la piste | 3.A |

---

## 3. Missions

### Mission 3.1 — « Le haut de la ligne »
- **Durée visée** : ≈ 3 à 6 min (le temps de réunir le prix de la section 3).
- **But** : réparer le dernier tronçon du vieux télésiège.
- **Déclencheur d'ouverture** : section 2 achetée **et** chapitre 2 fini (sinon, l'achat de la section 3 ouvre le chapitre lui-même, voir §7).
- **Condition de réussite** : section 3 de `EmileChair` achetée.
- **Prime** : aucune prime nouvelle (achat). Pas de trouvaille à cette mission : l'enveloppe arrive avec la photo (mission 3.2), pour ne pas doubler les bannières au même instant.
- **Si le joueur ignore la mission** : le télésiège reste à l'arrêt, le sentier du sommet reste fermé (règle du grand chalet, pas de l'histoire) ; tout le reste du jeu continue.

**Ouverture**
> **Marcel** : Le dernier tronçon, tout en haut. Après ça, les sièges de Steve pourront repartir.
> Tu te souviens du siège qui pendait au câble, le premier jour ? Il attend ce moment depuis trente ans.

**Si la plaque attend depuis 8 min** (une seule fois)
> **Marcel** : Le haut de la ligne t'attend, {joueur}. Les vieux sièges ont hâte de revoir des skieurs.

**Journal de quêtes**
- *Avant* : « Il ne manque plus que le haut de la ligne. Après, les vieux sièges de Steve pourront repartir. »
- *Après* : « Le dernier tronçon est réparé. Le vieux télésiège s'est remis à chanter. »

---

### Mission 3.2 — « La photo »
- **Durée** : ≈ 2 à 3 min (cinématique, dialogue, carte, question).
- **But** : réveiller le télésiège et trouver ce que Steve avait caché sous le vieux siège.
- **Déclencheur d'ouverture** : section 3 achetée. La cinématique part au **prochain moment calme** (jamais pendant un menu ni une autre cinématique ; au moins 60 s après la précédente).
- **Condition de réussite** : cinématique jouée, passée ou désactivée, puis dialogue de Marcel affiché ou passé. La question est facultative.
- **Prime** : aucune prime nouvelle. **Trouvaille de Steve** à la réussite.
- **Récompenses sans argent** : la **photo** (onglet « Lettre » du journal, ou un onglet « Photos » si l'UI/UX le préfère) et le **2e morceau de carte**.

**Ce qu'on trouve** [Ajout] : sous le siège qui pendait au câble depuis le chapitre 1, une **petite boîte en fer** tombe dans la neige à l'arrivée en gare du haut. Dedans : la photo, le 2e morceau de carte et une enveloppe « Pour la station — É. ».

**La photo** [Audit : Steve avec un homme en costume, datée de la veille de la fermeture ; Ajout : détails]
- Noir et blanc un peu jauni. Steve, plus jeune, devant la gare du bas du télésiège, son écharpe autour du cou, souriant à moitié.
- À côté de lui, **un homme en costume sombre et chapeau**, visage **dans l'ombre** du chapeau (contre-jour). Seul détail net : **une chaîne de montre de gousset** qui brille sur son gilet (indice du chapitre 6).
- Au dos, au crayon, de la main de Steve : une date, et « La veille. — É. ».
- **Interdit** (bible §12) : le visage de l'homme, un logo, un nom, une initiale.

**Après la cinématique**
> **Marcel** : Cette photo… Hum. Cet homme-là, Steve recevait beaucoup de monde, à l'époque.
> La date ? C'était la veille de la fermeture. Range bien ça, {joueur}. Les vieilles photos n'aiment pas le froid.

*Indice loyal* : Marcel ne ment pas. Il confirme la date, mais il esquive la question de l'homme (faux suspect).

**Le 2e morceau de carte** [Audit : 2e morceau ; Ajout : dessin]
- Il se colle au bord du 1er dans l'onglet « Carte » (animation courte, passable). On y voit, dessinés à la main : la ligne du vieux télésiège (trois tronçons), sa gare du haut, puis la **ligne pointillée** qui continue vers le haut du papier, et **un petit tas de pierres** dessiné au-dessus de la gare du haut. Aucun mot, aucune flèche.
- Texte à l'écran : « La ligne pointillée continue au-dessus de la gare du haut. »
- *Point à vérifier (D9)* : ce dessin est un indice d'exploration, au même niveau que la réplique de Marcel du grand chalet ; il ne marque aucun lieu sur une carte du jeu. Si le Studio Director juge que c'est trop, retirer le tas de pierres et garder la seule ligne pointillée.

**« Et toi, qu'en penses-tu ? »**
> **Qui est l'homme en costume sur la photo ?**
> - Un vieil ami de Steve
> - Quelqu'un qui voulait la station
> - Marcel, plus jeune, avec un chapeau
> - Je ne sais pas encore…

Réponse rappelée au chapitre 6 (révélation : le père de Victor).

**Fin du chapitre** : message d'une ligne (4 s) « Fin du chapitre 3 — La vieille remontée. » Le chapitre 4 s'ouvre plus tard, avec la première note du Guide des Neiges (voir chapitre 4).

**Journal de quêtes**
- *Avant* : « Le vieux télésiège va repartir. »
- *Après* : « Le siège qui pendait au câble est reparti le premier. Sous lui, une boîte en fer : une photo de Steve avec un homme en costume, prise la veille de la fermeture, et un deuxième morceau de carte. Marcel connaît la date… mais pas le nom de l'homme. Ou il ne veut pas le dire. »

---

### Mission secrète 3.S — « La pierre de Steve » (facultative)
- **Type** : secret d'exploration (habillage d'un système existant : `GRAND_CHALET.md` §2).
- **Durée** : 5 à 10 min (monter le sentier, ≈ 35 s de marche depuis la gare du haut).
- **Déclencheur d'ouverture** : section 3 achetée (le portillon s'ouvre). Le journal montre seulement « Mission secrète : ??? » tant que la pierre n'est pas trouvée (D9 : rien ne signale le site).
- **Condition de réussite** : **découverte du site du sommet** (le serveur la déclenche déjà à 15 studs de la pierre). Rien de plus à faire.
- **Prime** : aucune prime nouvelle. **Trouvaille de Steve** à la réussite.
- **Ce que l'histoire ajoute** : sur la plaque de la pierre de Steve, **le motif gravé est le flocon à six branches** (demande à l'Art, la spec du chalet dit seulement « motif, sans texte ») ; la page de journal « La pierre » ; un texte de journal. **Aucune** autre aide que la réplique de Marcel déjà prévue 20 min après l'ouverture du sentier.
- **Ordre** : la cinématique de palier de la découverte (8 s) passe d'abord, puis le message d'une ligne existant (« Le replat de Steve : ton grand chalet peut naître ici. »), puis, au moins 20 s après, le texte d'histoire ci-dessous.

> **Texte à l'écran** (bannière non bloquante, 4 s) : Sur la pierre de Steve, un flocon à six branches est gravé. Le même que sur ta carte.

**Page « La pierre »** (journal de Steve)
> « D'ici, je vois toute ma vallée. Un jour, quelqu'un construira ici quelque chose de grand. Moi, j'y ai seulement posé une pierre. »

**Journal** — *Avant* : « ??? » · *Après* : « Au-dessus de la gare du haut, un sentier menait à un replat. Steve y avait posé une pierre, avec un flocon gravé. Le même flocon que sur ta carte. »

*Note pour la suite* : la pierre de Steve est **l'une des six pierres** du chapitre 5 (« six branches, six pierres », chapitre 4). Si le joueur l'a déjà trouvée, elle compte d'office au chapitre 5.

---

### Mission secondaire 3.A — « La deuxième piste » (facultative)
- **Durée** : 5 à 15 min selon le moment où la 2e piste est débloquée (contenu de la V1, `docs/design/CONTENU_V1.md`).
- **Déclencheur d'ouverture** : la 2e piste devient constructible (contenu V1) **et** mission 3.1 réussie. Reste ouverte dans les chapitres suivants.
- **Condition de réussite** : objectif existant `SecondSlopeColor` réussi (« Ouvre une 2e piste d'une autre couleur »).
- **Prime** : celle de l'objectif `SecondSlopeColor`, selon la règle d'économie (versée une seule fois par le système d'objectifs). **Trouvaille de Steve** à la réussite.
- **Ce que l'histoire ajoute** : Marcel donne à la piste **un nom de Steve**, d'après sa couleur (page « Les noms des pistes » du chapitre 1 : la Douce pour la verte, la Sapinière pour la bleue, le Rouge-Gorge pour la rouge). Le nom s'affiche dans le journal ; il ne change aucun nom de clé.

> **Marcel** : Une deuxième piste ! Du temps de Steve, la {couleur} s'appelait « {nom} ».
> Si tu veux, on lui rend son nom. Ça lui ferait plaisir, au vieux.

(Si la couleur est noire : « Steve n'a jamais donné de nom à sa piste noire. Il disait qu'elle devait le gagner. » Le joueur peut garder « Piste 2 ».)

**Journal** — *Avant* : « Une piste, c'est bien. Deux, c'est une vraie station. » · *Après* : « Ta deuxième piste a retrouvé un nom de Steve. »

---

## 4. Indices et théories

| Élément | Ce que le joueur voit | Vérité (bible §12) |
|---|---|---|
| Photo de la veille | Steve + homme en costume, visage dans l'ombre, chaîne de montre | Le père de Victor Darmont (chapitre 6). Il voulait exploiter le sommet ; Steve a fermé pour protéger ce qu'il y a là-haut (chapitre 9) |
| Phrase de Steve (cinématique) | « Ce soir-là, j'ai fait le bon choix. Un jour, tu comprendras. » | Vraie ; renvoie à la lettre (« Un jour, tu sauras pourquoi ») |
| Marcel et la date | Il confirme la date, esquive le nom | Il sait (faux suspect) |
| Ligne pointillée | Continue au-dessus de la gare du haut | Le chemin du flocon (chapitre 5) |
| Flocon sur la pierre | Même flocon que la carte | 1re des six pierres (chapitres 4 et 5) |

---

## 5. Cinématique de fin : n° 4 « Le réveil du vieux télésiège »

**[Audit]** Engrenages, poussière, premier siège qui repart, soleil qui perce ; gros plan sur la photo mystérieuse. **[DEC-031]** Le siège qui pendait au câble depuis le chapitre 1 repart le premier (rime avec l'ouverture).
**Titre** : « Le réveil du vieux télésiège » (Q12, toujours ouverte : l'audit dit « téléski »).
**Durée** : complète ≈ **45 s** ; courte ≈ **14 s**. **Doublée en anglais** (un fichier : une réplique de Steve + mécanique + musique).
Contraintes : comme au chapitre 2 (§5). Le vestige est **à x ≈ −125**, dans le 2e couloir ; la gare du haut est vers (−125 ; 330) m (GRAND_CHALET §2.2). La **vraie** ligne repart (ce n'est pas une copie) ; la boîte en fer est un accessoire local.

| N° | Durée | Caméra | Lieu | Lumière | Son | Texte / réplique (FR) | Anglais (référence) |
|---|---|---|---|---|---|---|---|
| T1 | 4 | Très gros plan **fixe** sur les engrenages de la gare du bas ; la poussière tombe quand ils tremblent | Gare du bas du vieux télésiège | Jour gris, rais de lumière dans la poussière | Grincement, « clonk » métallique, moteur qui toussote puis démarre | — | — |
| T2 | 5 | Plan bas le long du câble ; il se tend et **la neige tombe du câble** en longue ligne (**Ralenti** de 0,4 s, retour de temps) | Ligne, tronçon 1 | Jour gris | Câble qui vibre, pluie de neige | — | — |
| T3 | 9 | **Le siège qui pendait** sursaute, puis repart ; la caméra l'accompagne de près, en montant (travelling près du relief) | Ligne, tronçons 1 à 3 | Les nuages s'ouvrent : **le soleil perce**, rayons dorés sur la ligne | Le télésiège « chante » (cliquetis régulier), la musique se lève | — | — |
| T4 | 6 | Plan large depuis la pente : **tous les sièges** défilent ; les premiers skieurs de la file montent | Vue de la ligne entière | Soleil | Cliquetis, rires lointains | — | — |
| T5 | 6 | Gare du haut : le vieux siège arrive ; **une petite boîte en fer** tombe de dessous dans la neige et s'ouvre | Gare du haut | Soleil | « Pof » dans la neige, couvercle qui s'ouvre | — | — |
| T6 | 10 | **Insert** de la photo (style flash-back : désaturé, froid, bandes noires plus larges) ; lent zoom vers l'homme au chapeau, qui reste dans l'ombre ; la chaîne de montre brille une fois | — | Photo | Musique très douce ; **voix off de Steve** | Steve : « Ce soir-là, j'ai fait le bon choix. Un jour, tu comprendras. » | Steve: "That night, I made the right choice. One day, you'll understand." |
| T7 | 5 | Retour derrière le personnage, le télésiège tourne derrière lui | Front de neige ou pied de la ligne | Jour | Accord final | « Fin du chapitre 3 — La vieille remontée » | "End of Chapter 3 — The Old Lift" |

*Jeu d'acteur (Steve, T6)* : grave mais tendre, sans tristesse appuyée ; une petite pause après « le bon choix ».
*Option (à valider par le Studio Director, D9)* : un plan de 2 s entre T5 et T6 où la chaîne du portillon de la gare du haut tombe. C'est déjà vrai dans le monde (le portillon s'ouvre), mais je le laisse **hors** de la version de base pour ne rien signaler du site secret.

**Version courte (≈ 14 s)** : T3 (4 s) → T5 (3 s) → T6 (5 s, avec la réplique) → T7 (2 s).
**Mouvements réduits** : T3 en deux plans fixes (bas et haut de la ligne) reliés par un fondu ; pas de zoom en T6 (photo fixe).
**Cinématiques désactivées** : pas de caméra ; le télésiège repart (c'est le vrai jeu) ; bannière « Une boîte en fer est tombée du vieux siège : une photo et un morceau de carte. » ; la photo s'affiche en insert fixe (une touche pour fermer, ou 5 s) ; puis Marcel. Résumé dans le journal : « Le vieux télésiège s'est réveillé. Le siège qui pendait au câble est reparti le premier. Sous lui, une boîte : une photo de Steve avec un homme en costume, prise la veille de la fermeture. »

---

## 6. Trouvailles de Steve du chapitre 3

| Mission | Lieu de l'enveloppe | Texte de lieu |
|---|---|---|
| 3.2 | Dans la boîte en fer, avec la photo | « Elle était dans la boîte en fer, sous le vieux siège. » |
| 3.S | Au pied de la pierre de Steve | « Elle était calée au pied de la pierre de Steve. » |
| 3.A | Dans la cabane de la gare du haut | « Elle t'attendait dans la cabane de la gare du haut. » |

---

## 7. Cas particuliers

- **Section 3 achetée avant la fin du chapitre 2** : la cinématique du chapitre 3 passe (elle est liée à l'achat), le chapitre 3 s'ouvre à ce moment, et la mission 2.3 reste à faire (chevauchement, comme les chapitres 1 et 2). La carte de fin du chapitre 2 dit alors « Le chapitre 3 a déjà commencé : La vieille remontée. »
- **Site du sommet découvert avant la mission 3.S** : impossible (le sentier s'ouvre avec la section 3).
- **Joueur qui ignore l'histoire** : la découverte du site, le sentier et le grand chalet fonctionnent **sans** l'histoire (`GRAND_CHALET.md`) ; la mission 3.S se coche simplement en plus.
- **Sauvegarde ancienne** : section 3 déjà achetée = mission 3.1 cochée en silence ; la mission 3.2 se joue au prochain moment calme (photo, carte, trouvaille).

---

## 8. Secrets à ne pas montrer

- Le **visage** de l'homme, un **nom**, une **initiale**, un **logo** sur la photo (chapitre 6).
- Le mot « **grotte** » (chapitre 8), le mot « **cristal** » (chapitre 9).
- La destination de la ligne pointillée.
- Noms neutres : `Ch03_TinBox`, `Ch03_Photo`, `MapPiece2` ; jamais `DarmontPhoto`, `FatherPhoto`.

---

## 9. Demandes aux autres agents (via le Studio Director)

**Lead Luau** : `Config/Story` missions `Ch03.M1`, `M2`, `MS`, `MA` ; ouverture du chapitre à « plaque de la section 3 proposée + chapitre 2 fini », ou à l'achat de la section 3 ; cinématique `ChairWakes` (genre `Story`, plans T1 à T7, courte, mouvements réduits, désactivée) ; accessoire local `Ch03_TinBox` ; mission 3.S cochée par l'événement de découverte du site existant (aucune Remote nouvelle) ; nom de la 2e piste gardé dans la progression de l'histoire (un index de 0 à 3, pas de texte libre).

**UI/UX** : `Story.Ch03.*` (même schéma qu'au chapitre 2 ; étapes `TopOpen`, `TopNudge`, `AfterPhoto`, `StoneFound`, `SlopeName`, `SlopeNameBlack`) ; insert de la **photo** (image fixe, une touche pour fermer) ; animation « le 2e morceau se colle au 1er » dans l'onglet Carte ; `Story.JournalPages.Stone` ; `Story.SlopeNames[1..3]` ; `Cinematic.ChairWakes.*` FR et EN.

**Game & Economy** : aucune valeur nouvelle ; confirmer l'ordre « section 3 puis sentier » et le moment où la 2e piste est débloquée dans `CONTENU_V1.md` (la mission 3.A s'y accroche, sans heure fixe).

**Art** : boîte en fer ; photo (image 2D : Steve, homme au chapeau dans l'ombre, chaîne de montre de gousset nette, pas de visage) ; **flocon à six branches gravé** sur la plaque de `MET_Summit_Cairn_A` (le même dessin que la carte) ; 2e morceau de carte (ligne du télésiège, gare du haut, pointillés, petit tas de pierres).
