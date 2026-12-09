# Chapitre 2 — Les premiers clients

Propriétaire : narrative-designer · Relecteur : Studio Director · Dernière mise à jour : 2026-12-09 · Statut : **v1.3 (généré ; document seulement, rien n'est codé ni vu en jeu)** · v1.3 : mission 2.1 sans « télésiège neuf » ni onglet Pistes : le télésiège de Steve se rouvre dans l'onglet Bâtir, sur sa ligne fixe (DEC-098), table de clés pour l'ui-ux au §9 · v1.2 : mission 2.S adaptée aux emplacements de décor des plans de Steve (DEC-098, `docs/design/MODELES_STATION.md`) · v1.1 : scène « Les skis de Steve » à la fin de 2.3 (DEC-071, DEC-089, DEC-090), détail dans `docs/narrative/SCENE_CH02_SKIS_D_EMILE.md`
Cadre : `docs/NARRATIVE_BIBLE.md` v1.3 (même légende **[Audit]** / **[Ajout]** / **[Interprétation]** / **[DEC-0xx]**), D13 (DEC-028), D12 (DEC-015), D11, DEC-031, **DEC-049** (sections 1 et 2 du télésiège de Steve au chapitre 2), **DEC-052** et **DEC-053** (chapitre 2 ouvert à la fin du carnet, ≈ 12:41, chevauchement avec la fin du chapitre 1), DEC-056 (message d'une ligne de 4 s pour les trouvailles et les ouvertures de chapitre), GDD §10.7 et §11.3 (aucune prime nouvelle avant 25 min ; trouvailles plafonnées à 5 €). Règles communes aux chapitres 2 à 7 : `docs/narrative/CHAPITRES_02_07_RESUME.md` §2.
Modèle de format : `docs/narrative/CHAPITRE_01_HERITAGE.md`.

---

## 1. Résumé

**[Audit]** Les clients reviennent avec des rumeurs sur « la bête des neiges ». Indice : des empreintes géantes qui s'arrêtent net au milieu d'une pente. Cinématique de fin : n° 3 « Les empreintes » (au crépuscule, un long plan suit les empreintes jusqu'à leur arrêt net ; la neige tombe, une ombre passe entre les sapins).

**[DEC-049, DEC-052]** Le chapitre s'ouvre à la fin de la cinématique du carnet de Steve (≈ 12:41). Il contient les **sections 1 et 2** du vieux télésiège de Steve (réparations « techniques » : aucun siège ne repart encore).

**[Ajout]** Trois missions courtes. La première habille les deux réparations du télésiège. La deuxième fait entendre les rumeurs au guichet, là où le joueur encaisse lui-même ses clients (DEC-042). La troisième envoie le joueur voir les empreintes géantes, puis joue la cinématique. Une mission secrète facultative (« Le banc des habitués ») présente le premier habitué de la station.

**Durée** : ≈ 12 à 15 min de jeu (joueur central : ≈ 12:41 → ≈ 25 min). C'est plus court que les ≈ 2 h de l'audit, car le chapitre se cale sur le télésiège de Steve (DEC-049). Voir la question Q11 (`CHAPITRES_02_07_RESUME.md` §6, point 5).

**Argent** : le chapitre tombe **avant 25 min de station ouverte**. Aucune prime nouvelle (GDD §10.7, D13). Les réparations du télésiège sont des **achats** (prix de l'économie, inchangés). Chaque mission se termine par une **trouvaille de Steve** (règle du GDD §11.3, donc 5 € au plus à ce moment ; le plus souvent un souvenir).

---

## 2. Déroulé du chapitre

Repères du joueur central (`docs/design/VILLAGE.md` §1.2, `GRAND_CHALET.md` §2.2) ; ils servent à vérifier le rythme, jamais de déclencheur.

| Repère (indicatif) | Jeu | Histoire | Mission |
|---|---|---|---|
| ≈ 12:41 | Fin du carnet de Steve | Message d'une ligne « Chapitre 2 : Les premiers clients » (déjà codé, `Strings.Story.Ch02.Opened`) | 2.1 et 2.2 s'ouvrent |
| ≈ 13:45 à 15:00 | — | Épilogue du chapitre 1 : « La première Lueur » (DEC-053). Les dialogues du chapitre 2 attendent la fin | — |
| ≈ 13:44 | Plaque « section 1 » du télésiège de Steve achetée | Réplique de Marcel | 2.1 |
| libre | Clients encaissés au guichet | 3 rumeurs sur la bête des neiges | 2.2 |
| section 2 achetée | Plaque « section 2 » | Réplique de Marcel ; trouvaille | 2.1 → fin |
| 2.1 et 2.2 finies | — | Des clients ont vu des traces : le joueur va voir | 2.3 |
| sur place | — | **Cinématique « Les empreintes »**, Marcel offre **les skis de Steve**, question, trouvaille, fin du chapitre | 2.3 → fin |
| libre, dès 2.2 | — | Mission secrète « Le banc des habitués » | 2.S |

---

## 3. Missions

### Mission 2.1 — « Les sièges de Steve »
- **Durée visée** : ≈ 6 à 10 min (le temps de payer les deux sections).
- **But** : rouvrir le chantier du vieux télésiège de Steve **sur sa vieille ligne**, puis remettre en état le bas et le milieu de la ligne.
- **Déclencheur d'ouverture** : ouverture du chapitre 2 (fin du carnet, jouée, passée, courte ou désactivée).
- **Ce que fait le joueur** (v1.3, DEC-098 : la station suit les plans de Steve, plus de pose libre ni d'onglet Pistes) :
  1. **Rouvrir le chantier** : menu Construire, onglet **Bâtir**, carte « Télésiège de Steve » ; la construction guidée le pose **sur sa ligne `EmileChair`** (2e couloir, gares (−125 ; 10) et (−125 ; 330)), la même dans les 10 plans (`MODELES_STATION.md` §2.2). Le joueur ne choisit ni l'endroit ni le tracé. Dans l'histoire, ce n'est pas un télésiège neuf : c'est **le vieux télésiège de Steve remis en chantier** (le vestige en ruine laisse place au chantier, mêmes pylônes).
  2. **Section 1**, puis **section 2** : dans les améliorations du télésiège (ligne « Sections », prix de l'économie inchangés).
- **Guidage** : « Y aller » dans le journal ouvre Construire › Bâtir sur la carte du télésiège (étape 1), puis ses améliorations (étapes 2 et 3). Aucun nom de touche dans les répliques.
- **Condition de réussite** : sections 1 et 2 achetées sur le télésiège posé sur la ligne `EmileChair` (état lu par le serveur, voir §9).
- **Prime** : aucune prime nouvelle (avant 25 min). Prix des sections : ceux de l'économie, inchangés. **Trouvaille de Steve** à la réussite (règle d'économie).
- **Récompense sans argent** : page de journal « Le télésiège ».
- **Si le joueur ignore la mission** : le télésiège reste en ruine ; rien d'autre n'est bloqué. La mission 2.3 ne s'ouvre pas, donc le chapitre ne finit pas (l'histoire attend le joueur, sans rappel insistant : au plus une réplique de Marcel toutes les 10 min, dans ses répliques au hasard).

**Ouverture** (au premier moment calme après « La première Lueur », ou 60 s après le carnet si la Lueur est déjà passée)
> **Marcel** : Le vieux télésiège de Steve… Trente ans qu'il dort, mais ses pylônes tiennent encore debout.
> On rouvre son chantier, sur sa vieille ligne ? Puis trois tronçons à remettre en état.

**Chantier rouvert** (bulle d'une ligne)
> **Marcel** : Le chantier est ouvert ! On commence par le bas de la ligne.

**Section 1 achetée**
> **Marcel** : Les poulies tournent ! Bon, aucun siège ne bouge encore. Patience.
> Ton grand-père disait : « Une remontée, ça se réveille doucement. »

**Section 2 achetée**
> **Marcel** : Deux tronçons sur trois ! Il ne manque plus que le haut de la ligne.
> Tiens, une enveloppe de Steve, coincée dans la gare du bas.

Puis la trouvaille (§6).

**Page « Le télésiège »** (journal de Steve, débloquée à la section 2)
> « Mon télésiège porte quatre skieurs à la fois. Je l'ai monté avec Marcel, pylône par pylône. Quand il chante, c'est que tout va bien. »

**Journal de quêtes**
- *Avant* : « Le vieux télésiège de Steve dort dans le deuxième couloir. Ses pylônes tiennent encore. Marcel propose de rouvrir son chantier sur sa vieille ligne, puis de le remettre en état, tronçon par tronçon. »
- *Étapes* (cases) : « Rouvre le chantier du télésiège de Steve » · « Répare la section 1 » · « Répare la section 2 ».
- *Après* : « Le bas et le milieu de la ligne sont réparés. Les poulies tournent, mais aucun siège ne repart encore. Il reste le haut de la ligne. »

---

### Mission 2.2 — « Les rumeurs du guichet »
- **Durée visée** : ≈ 5 min.
- **But** : entendre ce que racontent les clients.
- **Déclencheur d'ouverture** : ouverture du chapitre 2 (en même temps que 2.1 ; les rumeurs commencent après « La première Lueur »).
- **Condition de réussite** : le serveur a envoyé **3 rumeurs** (une à chacun des 3 prochains clients encaissés, par le joueur ou par Léa, au plus une par minute). La condition est l'envoi par le serveur, jamais une déclaration du client. Si le joueur est loin du guichet, la rumeur va au journal (« Un client racontait… »). La mission ne peut donc pas être ratée.
- **Prime** : aucune prime nouvelle. **Trouvaille de Steve** à la réussite.
- **Si le joueur ignore la mission** : elle se finit toute seule avec les encaissements (même ceux de Léa).

**Les 3 rumeurs** (bulle d'une ligne au-dessus du client, 4 s ; dans l'ordre)
1. « Au village, on dit qu'une bête énorme vit là-haut ! »
2. « Mon grand-père l'appelait la bête des neiges. Il n'y croyait pas… enfin, presque. »
3. « Ce matin, j'ai vu des traces gigantesques au-dessus des sapins ! »

**Rumeurs au hasard ensuite** (toute la suite du jeu, au plus une toutes les 5 min, réglage « Dialogues de l'histoire » respecté)
- « Elle a peur des skieurs, paraît-il. Ou c'est l'inverse ? »
- « Si tu la croises, fais-lui un signe. On ne sait jamais ! »
- « Moi, je crois que c'est un lapin. Un très, très gros lapin. »
- « Ma petite sœur dit que la bête adore le chocolat chaud. »

**Léa** (si elle est embauchée ; bulle facultative, au premier moment calme après la rumeur 3)
> **Léa** : Mamie Jo dit que la bête des neiges passait déjà du temps de Steve !
> Elle dit aussi qu'il ne faut pas en avoir peur. Juste ouvrir l'œil.

**Réussite**
> **Marcel** : La bête des neiges ? Hum. Les histoires de la vallée ont la vie dure.
> Moi, en trente ans, je n'ai jamais vu que des traces. Jamais de bête.

*Indice loyal* : Marcel dit vrai (il n'a vu que des traces). La phrase relira très bien au chapitre 9 (les empreintes étaient les raquettes spéciales de Steve).

**Journal de quêtes**
- *Avant* : « Les clients reviennent, et ils parlent beaucoup. Tends l'oreille au guichet. »
- *Après* : « Au guichet, tout le monde parle de la bête des neiges. Un client a vu des traces gigantesques au-dessus des sapins. Marcel, lui, dit qu'il n'a jamais vu que des traces. »

---

### Mission 2.3 — « Les empreintes »
- **Durée visée** : ≈ 5 min (marche, cinématique, dialogue, question).
- **But** : voir les empreintes de ses propres yeux.
- **Déclencheur d'ouverture** : missions 2.1 et 2.2 réussies. **Repli** : si la section 3 du télésiège est achetée avant (le joueur va vite), 2.3 s'ouvre tout de suite (voir §8).
- **Ce qui apparaît** : une ligne d'**empreintes géantes** (accessoire **local**, vu seulement par ce joueur), sur la pente qui borde le 2e couloir, entre la lisière de la forêt et le vieux télésiège de Steve. Proposition de lieu (intention, réglée par le Lead) : départ en lisière vers (−170 ; 150) m, montée vers (−150 ; 230) m, **arrêt net** au milieu de la pente, sur une neige lisse, sans rocher ni arbre autour. Jamais sur une piste, un couloir de remontée ou une plaque.
- **Guidage** : une réplique de Marcel donne la direction. Les **empreintes bleues** de la Lueur peuvent mener jusqu'au **premier** pas géant, puis s'effacer (elles ne se mélangent jamais aux géantes, ouverture v2 §4.2 point 13).
- **Condition de réussite** : le joueur arrive à moins de 10 m d'une empreinte géante (position lue par le serveur), puis la cinématique est jouée, passée ou désactivée, puis le dialogue de Marcel est affiché ou passé. La question est facultative.
- **Prime** : aucune prime nouvelle. **Trouvaille de Steve** à la réussite.

**Ouverture**
> **Marcel** : Un client jure avoir vu des traces énormes, près de la forêt, à côté du vieux télésiège.
> Va donc voir. Moi, mes genoux préfèrent le guichet.

**Si le joueur n'y est pas allé 5 min plus tard** (une seule fois)
> **Marcel** : Les traces sont toujours là-haut, près de la forêt du deuxième couloir. Prends un bonnet !

**Après la cinématique : scène « Les skis de Steve »** (v1.1, détail et cas particuliers : `SCENE_CH02_SKIS_D_EMILE.md`)
Marcel monte jusqu'au joueur, lanterne éteinte à la main, de vieux skis sur l'épaule, et les plante dans la neige.
> **Marcel** : Des traces qui s'arrêtent net, au milieu de la pente ? Hum. La neige garde bien ses secrets.
> Tu vas plus vite que mes genoux, alors je t'ai monté quelque chose.

> **Marcel** : Les skis de Steve. Je les ai fartés chaque hiver… au cas où.
> Sur la neige, tu iras bien plus vite qu'à pied. Allez, chausse !

Invite **« [Carré] Chausser les skis »** (PS5 Carré, clavier E, bouton tactile) : « clac, clac », vibration double légère, « Tu as reçu les skis de Steve ! »
> **Marcel** : Ho là ! Tu as la même allure que lui.
> Descends doucement, {joueur}. Moi, je vais faire ma ronde.

Les skis sont à lui dès la réussite de 2.3, même s'il ne les chausse pas (ils se chaussent tout seuls sur la neige ensuite) ; le ×2 à pied hors des pistes reste jusqu'à la motoneige (DEC-090).

*Indices loyaux* : la ronde de Marcel, encore (secret du chapitre 8) ; « fartés chaque hiver… au cas où » (il attendait l'héritier, chapitre 8). Il ne dit rien de faux.

**Après la question** : message d'une ligne (4 s) « Fin du chapitre 2 — Les premiers clients. » puis, si le chapitre 3 est ouvert, « Chapitre 3 : La vieille remontée ».

**Journal de quêtes**
- *Avant* : « Des traces gigantesques au-dessus des sapins ? Il faut aller voir. »
- *Après* : « Les empreintes montaient depuis la forêt… puis s'arrêtaient net, au milieu de la pente, comme si celui qui les faisait s'était envolé. Une ombre est passée entre les sapins. Marcel t'a offert les skis de Steve, puis il est parti faire sa ronde. »

---

### Mission secrète 2.S — « Le banc des habitués » (facultative)
- **Type** : mission secondaire d'un habitué [Audit : « missions secondaires confiées par les habitués »].
- **Durée** : 5 à 10 min, quand le joueur veut ; reste ouverte après la fin du chapitre.
- **Déclencheur d'ouverture** : mission 2.2 réussie. Un **vieux client** apparaît parfois près de la buvette, sur le banc du Réveil (`Bench1`, emplacement fixe de tous les plans, `MODELES_STATION.md` §3.3) ou debout à côté s'il est vide : **Firmin** [Ajout], qui skiait ici du temps de Steve (modèle de visiteur réaliste existant, avec un bonnet rouge délavé).
- **Condition de réussite** (v1.2, DEC-098 : plus de pose libre) : parler à Firmin (proximité), puis **remplir un emplacement « Banc » du front de neige autre que `Bench1`**. Ce sont les 3 emplacements de banc qui s'ouvrent avec le carnet (étape E1 de `MODELES_STATION.md` §3.2 ; les 10 plans en ont 3 à cette étape). Tout ce qui remplit l'emplacement compte : la base « Banc » achetée, un banc de la Collection, ou « Décorer pour moi ». État lu par le serveur. Firmin s'assoit sur le banc rempli le plus important du plan.
- **Déjà fait** : si un de ces emplacements est déjà rempli quand le joueur parle à Firmin (par exemple après « Décorer pour moi »), Firmin s'y rend aussitôt : réplique « Déjà fait » ci-dessous, la mission est réussie.
- **Guidage** : après la réplique, le journal propose « Y aller » : il ouvre l'onglet **Décor** sur l'emplacement de banc vide le plus important du front de neige, présélectionné. Aucun repère au sol en plus (règle des emplacements : contour visible seulement en mode Décor).
- **Prime** : aucune prime nouvelle. Le banc s'achète au prix du décor d'aujourd'hui (base « Banc », `Config/Economy`), comme n'importe quel décor. **Trouvaille de Steve** à la réussite.

> **Firmin** : J'ai skié ici à six ans, mon petit. Ton grand-père m'a appris le chasse-neige !
> Il me faudrait un banc à moi, face aux pistes, pour regarder les skieurs. Comme avant.

Réussite :
> **Firmin** : Parfait ! Je reviendrai tous les jours, tu verras.
> Et si tu croises la bête des neiges, dis-lui bonjour de la part de Firmin.

Déjà fait (un banc du front de neige est déjà posé) :
> **Firmin** : Oh ! Tu y avais déjà pensé ? Steve aussi devinait tout.
> Et si tu croises la bête des neiges, dis-lui bonjour de la part de Firmin.

Ensuite, Firmin s'assoit parfois sur ce banc (au plus une fois par jour de jeu, simple figurant).
- **Changement de plan** : le banc suit son rang (`MODELES_STATION.md` §4.2) ; Firmin va sur le banc rempli le plus important du nouveau plan. La mission reste réussie.
- **Banc rangé** : la mission reste réussie (rien ne se retire). Firmin prend un autre banc rempli du front de neige ; s'il n'y en a aucun, il ne vient pas ce jour-là.

**Journal** — *Avant* : « Un vieux monsieur regarde les skieurs, près de la buvette. Il aimerait un banc face aux pistes. » · *Après* : « Firmin, le premier habitué, a retrouvé son banc, face aux pistes. Ton grand-père lui a appris à skier. »

---

## 4. Indices et théories

| Élément | Ce que le joueur voit | Vérité (bible §12) |
|---|---|---|
| Empreintes géantes | Ovales, très grandes, espacées comme des pas ; elles **ne brillent jamais** ; elles partent de la forêt et s'arrêtent net sur une neige lisse | Raquettes spéciales de Steve (chapitre 9). **Interdit avant** : montrer les raquettes de Steve de près |
| Ombre entre les sapins | Une forme floue derrière les troncs, une branche qui lâche sa neige | Jamais expliquée ici. Aucune forme claire, aucun œil, aucun bruit menaçant |
| Ronde de Marcel | Il part « faire sa ronde » à la nuit tombée | Il allume la Lueur (chapitre 8) |
| Skis de Steve « fartés chaque hiver… au cas où » | Marcel a préparé les skis pendant trente ans | Il attendait l'héritier (chapitre 8) ; gravure « La montagne se monte à pied… » : Steve montait à pied (raquettes, chapitre 9, jamais montrées) |
| « Je n'ai jamais vu que des traces » | Marcel | Vrai, et relu au chapitre 9 |

**Les nuits de Lueur** [Ajout, règle commune, `CHAPITRES_02_07_RESUME.md` §2.4] : à partir de ce chapitre, la Lueur peut pulser au sommet **certaines nuits** (local, lent, jamais de flash). Les empreintes géantes de 2.3 apparaissent de préférence **le matin qui suit une nuit de Lueur** (un joueur très attentif peut relier les deux).

**« Et toi, qu'en penses-tu ? »** (journal, facultatif, réponse modifiable, aucun effet de jeu)
> **Qui (ou quoi) laisse des empreintes qui s'arrêtent net ?**
> - La bête des neiges, bien sûr !
> - Quelqu'un qui marche avec de drôles de chaussures
> - Un tour du vent et de la neige
> - Je ne sais pas encore…

Réponse gardée, rappelée au chapitre 9 (« Au chapitre 2, tu pensais que… »).

---

## 5. Cinématique de fin : n° 3 « Les empreintes »

**[Audit]** Au crépuscule, un long plan suit les empreintes géantes jusqu'à leur arrêt net ; la neige tombe, une ombre passe entre les sapins.
**Durée** : complète ≈ **40 s** ; courte ≈ **12 s**. **Doublée en anglais** (une des 10, un seul fichier audio : une réplique de Steve + vent + musique).
Contraintes : caméra près du relief (≤ 280 studs au-dessus du sol, ici ≤ 40), cibles à moins de 650 studs, aucun plan vu du ciel ; lumière de crépuscule **locale** (le serveur et les autres joueurs ne changent pas) ; la station continue de tourner. Coordonnées = intentions, réglées par le Lead.

| N° | Durée | Caméra | Lieu | Lumière | Son | Texte / réplique (FR) | Anglais (référence) |
|---|---|---|---|---|---|---|---|
| E1 | 3 | Fondu depuis le noir | — | — | Vent doux, cloche lointaine du téléski | Carte : « Au crépuscule… » | "At dusk…" |
| E2 | 5 | Plan large lent sur la **vraie station**, les skieurs rentrent | Front de neige | Crépuscule doré qui vire au bleu ; fenêtres de la buvette allumées | Rires lointains, cliquetis du téléski | — | — |
| E3 | 12 | **Travelling bas** (3 à 6 studs au-dessus de la neige) qui suit les empreintes depuis la lisière, en montant la pente | Pente du 2e couloir | Bleu du soir, ombres longues | Crissement de neige à chaque empreinte, vent qui monte | — | — |
| E4 | 8 | La caméra **s'arrête sur la dernière empreinte**, puis monte doucement : au-dessus, la neige est **intacte** | Milieu de la pente | Bleu profond | Silence d'une seconde, puis **voix off de Steve** | Steve : « Il y a des traces qu'on suit… et des traces qu'on laisse. » | Steve: "Some tracks you follow… and some tracks you leave behind." |
| E5 | 7 | Plan fixe vers la lisière ; **la neige commence à tomber** ; au fond, flou, **une ombre passe entre deux sapins** ; une branche lâche sa neige | Lisière de la forêt | Nuit tombante | Souffle de neige qui tombe de la branche, un craquement lointain (doux) | — | — |
| E6 | 5 | Retour derrière le personnage, dans la neige qui tombe | Près des empreintes | Nuit | Une note douce | « Fin du chapitre 2 — Les premiers clients » | "End of Chapter 2 — The First Guests" |

*Jeu d'acteur (Steve, E4)* : calme, un sourire dans la voix, comme une devinette qu'on offre à un enfant. Jamais inquiétant.
*Indice loyal* : la phrase est vraie (Steve a laissé ces traces, avec ses raquettes, chapitre 9) et ne dit pas comment.

**Version courte (≈ 12 s)** : E3 (4 s, accéléré) → E4 (4 s, avec la réplique) → E6 (4 s).
**Mouvements réduits** : E3 devient trois plans fixes reliés par des fondus (bas, milieu, haut des traces) ; E4 sans montée de caméra ; neige à densité réduite.
**Cinématiques désactivées** : pas de caméra ; la neige tombe localement 5 s ; la réplique de Steve s'affiche en bannière non bloquante (« Steve : … ») ; puis Marcel. Résumé dans le journal : « Au crépuscule, les empreintes géantes montaient de la forêt et s'arrêtaient net au milieu de la pente. La neige s'est mise à tomber, et une ombre est passée entre les sapins. »
**Revoir plus tard** : depuis le journal (« Revoir « Les empreintes » ») ; les empreintes (accessoire local) sont recréées le temps de la cinématique.
**Après la cinématique** : fondu de 2 s vers la lumière du moment ; les empreintes restent visibles **jusqu'à la prochaine aube**, puis s'effacent (on peut revenir les voir).

---

## 6. Trouvailles de Steve du chapitre 2

Règle du GDD §11.3 (rien n'est fixé ici) : avant 25 min de station ouverte, 5 € au plus par trouvaille ; sous 1 €, c'est un souvenir.

| Mission | Lieu de l'enveloppe | Texte de lieu |
|---|---|---|
| 2.1 | Dans la gare du bas du vieux télésiège | « Elle était coincée dans la gare du bas du vieux télésiège. » |
| 2.2 | Sous le comptoir du guichet | « Elle dormait sous le comptoir du guichet. » |
| 2.3 | Sous le vieux banc au bord de la piste, en redescendant | « Elle était glissée sous un vieux banc, au bord de la piste. » |
| 2.S | Dans la poche du manteau de Firmin (Steve la lui avait confiée) | « Firmin l'avait gardée trente ans dans sa poche. » |

Souvenirs : on continue la liste ordonnée (`CHAPITRES_02_07_RESUME.md` §3).

---

## 7. Secrets à ne pas montrer (rappel de la bible §12)

- **Raquettes de Steve** : jamais montrées de près (chapitre 9). Les empreintes sont ovales et grandes, sans détail de cordage ni de cadre.
- **L'ombre** : jamais de forme claire ; aucun nom d'objet qui la décrit (`Ch02_Shadow`, jamais `Beast` ni `Marcel`).
- **Marcel et la Lueur** : il part en ronde ; on ne le voit jamais monter, ni porter sa lanterne allumée vers le sommet.
- **Noms neutres** des clés et des objets : `Ch02_Prints`, `Ch02_Shadow`, `Story.Ch02.*` ; jamais `Snowshoes`, `EmilePrints`, `BeastTruth`.
- **Darmont** : absent (DEC-031). Les rumeurs ne parlent d'aucune entreprise.

---

## 8. Cas particuliers

- **Chevauchement avec le chapitre 1** (DEC-053) : pendant « La première Lueur » et son dialogue, aucun dialogue du chapitre 2 ; les rumeurs commencent après. Le journal montre le chapitre 2 comme chapitre en cours.
- **Joueur rapide** : s'il achète la section 3 avant la fin de 2.3, la cinématique du chapitre 3 (« Le réveil du vieux télésiège ») passe **en premier**, car elle est liée à l'achat ; 2.3 s'ouvre tout de suite et reste à faire (au moins 60 s entre deux cinématiques). Les deux chapitres se chevauchent, comme les chapitres 1 et 2 ; la carte de fin du chapitre 2 dit alors « Le chapitre 3 a déjà commencé : La vieille remontée. »
- **Sauvegarde qui existait avant le chapitre 2** : sections déjà achetées = étapes cochées en silence, **sans trouvaille** (comme au chapitre 1, §8) ; 2.2 et 2.3 se jouent normalement.
- **Serveur partagé** : chaque joueur voit ses propres empreintes, sa propre ombre et sa propre neige ; rien n'est vu par les voisins.

---

## 9. Demandes aux autres agents (via le Studio Director)

**Lead Luau**
- `Config/Story` : missions `Ch02.M1`, `M2`, `M3`, `MS`, déclencheurs du §3 (sections de `EmileChair` ; 3 prochains encaissements ; proximité de 10 m des empreintes ; proximité de Firmin ; banc posé), repli « section 3 achetée ».
- **2.1 (v1.3, DEC-098)** : ce que le serveur compte. **Étape 1** : un objet de genre `Chair` (`EconomySummit.GateLiftKind`) existe dans `station.buildings` ou `station.lifts` **sur la ligne `EmileChair`** (construit par `BuildKind`, onglet Bâtir ; jamais ailleurs, un seul). **Réussite** : grandeur `ChairSections >= 2`, déjà calculée par `StoryFacts` (pastilles de la ligne `EconomySummit.GateLine` de ce télésiège) ; `Ch02M1` ne change pas (`facts = { ChairSections >= 2 }`). Proposé pour les cases du journal : une grandeur `ChairBuilt` (0 ou 1). Changer de plan ne déplace pas le télésiège (ligne fixe) et garde ses sections. Un profil qui avait posé un télésiège ailleurs (onglet Pistes) : la migration le met sur `EmileChair` avec ses sections (`MODELES_STATION.md` §7), rien à refaire.
- **2.S (v1.2, DEC-098)** : aujourd'hui `Ch02MS` se réussit avec `facts = { Benches >= 1 }`, déjà vrai pour presque tous les joueurs (le banc `Bench1` s'achète au Réveil). Proposé : une grandeur `FrontBenches` = nombre d'emplacements de type `Bench` remplis dans le front de neige, **sans compter `Bench1`**, et `facts = { FrontBenches >= 1 }`. Repli si la zone n'est pas connue du serveur : `Benches >= 2`. Le choix de Firmin (banc rempli le plus important) se lit dans l'ordre d'importance des emplacements du plan (`StationModelSpec`).
- Rumeurs : émises par le serveur aux encaissements, au plus une par minute ; puis la liste au hasard (une toutes les 5 min au plus).
- Accessoires locaux : `Ch02_Prints` (≈ 25 empreintes, effacées à l'aube suivante), `Ch02_Shadow` (ombre floue, plan E5), neige locale.
- Cinématique `Footprints` (genre `Story`) : plans E1 à E6, courte, mouvements réduits, désactivée ; lumière locale restaurée à la fin.
- Figurant Firmin (visiteur réaliste existant, bonnet rouge), une fois par jour de jeu au plus.
- Skis du joueur donnés à la réussite de `Ch02M3` ; figurant local Marcel et skis plantés `Ch02_Skis` ; invite « Chausser » : `SCENE_CH02_SKIS_D_EMILE.md` §9.

**UI/UX, mission 2.1** (v1.3 ; remplace les textes « Pose un télésiège neuf (Triangle, onglet Pistes) ») :

| Clé | Texte FR |
|---|---|
| `Story.Ch02.M1.Title` | Les sièges de Steve *(inchangé)* |
| `Story.Ch02.M1.Goal` | Rouvre le chantier du télésiège de Steve, puis répare les sections 1 et 2 |
| `Story.Ch02.M1.Before` | Le vieux télésiège de Steve dort dans le deuxième couloir. Ses pylônes tiennent encore. Marcel propose de rouvrir son chantier sur sa vieille ligne, puis de le remettre en état, tronçon par tronçon. |
| `Story.Ch02.M1.After` | Le bas et le milieu de la ligne sont réparés. Les poulies tournent, mais aucun siège ne repart encore. Il reste le haut de la ligne. *(inchangé)* |
| `Story.Ch02.M1.Steps[1..3]` | Rouvre le chantier du télésiège de Steve · Répare la section 1 · Répare la section 2 |
| `Story.Ch02.M1.Open[1]` | Marcel : Le vieux télésiège de Steve… Trente ans qu'il dort, mais ses pylônes tiennent encore debout. *(inchangé)* |
| `Story.Ch02.M1.Open[2]` | Marcel : On rouvre son chantier, sur sa vieille ligne ? Puis trois tronçons à remettre en état. |
| `Story.Ch02.M1.Built` | Marcel : Le chantier est ouvert ! On commence par le bas de la ligne. |
| `Story.Ch02.M1.Section1[1..2]` | réplique « Section 1 achetée » du §3 *(inchangée)* |
| `Story.Ch02.M1.Done[1..2]` | réplique « Section 2 achetée » du §3 *(inchangée)* |
| `Story.Ch02.M1.Goto` | Y aller (ouvre Construire › Bâtir sur la carte « Télésiège de Steve », puis ses améliorations) |
| `Heritage.Locked.OldChairlift` (avant le carnet) | Il dort sous la rouille. Son tour viendra après le carnet de Steve. |
| `Heritage.Ready.OldChairlift` (après le carnet, chantier pas encore rouvert) | Le vieux télésiège de Steve t'attend : rouvre son chantier dans Construire › Bâtir. |

**UI/UX** (`Strings.luau`) : `Story.Ch02.M1/M2/M3/MS.Title/JournalBefore/JournalAfter` ; dialogues `Story.Ch02.<Étape>.<Moment>` (`ChairOpen`, `Section1`, `Section2`, `RumorsDone`, `PrintsOpen`, `PrintsNudge`, `AfterPrints`, `FirminIntro`, `FirminDone`, `FirminAlready` [v1.2]) ; `Story.Ch02.MS.Goto` (« Y aller » : ouvre l'onglet Décor sur l'emplacement de banc conseillé, v1.2) ; `Story.Ch02.Rumors[1..3]`, `Story.Rumors.Idle[1..4]` ; `Story.Lea.Ch02Rumor` ; `Story.JournalPages.Chairlift` ; `Story.Ch02.Skis.*` (`SCENE_CH02_SKIS_D_EMILE.md` §8) ; `Story.Ch02.Question`, `Story.Ch02.Answers[1..4]`, `Story.Ch02.End`, `Story.Ch02.EndCh3Started` ; `Story.Find.Place.Ch02.M1/M2/M3/MS` ; `Cinematic.Footprints.*` et `Strings.CinematicEnglish.Footprints.*`.

**Game & Economy** : aucune valeur nouvelle. Confirmer que les trouvailles du chapitre 2 tombent bien sous le plafond de 5 € (avant 25 min) avec la courbe actuelle.

**Art** : empreintes géantes (décalque ou petite pièce, sans détail de raquette) ; ombre floue ; Firmin = variante d'un visiteur P9 (bonnet rouge délavé, aucun nouveau modèle si possible) ; skis et bâtons de Steve (`SCENE_CH02_SKIS_D_EMILE.md` §7).
