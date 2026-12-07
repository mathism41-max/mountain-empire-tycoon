# Chapitre 1 — L'héritage (tutoriel)

Propriétaire : narrative-designer · Dernière mise à jour : 2026-12-07 · Statut : **v1.2 (généré ; v1.1 + corrections de DEC-049 à DEC-052 ; réécriture complète en v2 prévue)**

> **Ce qui prime sur ce document (v1.2, 2026-12-07)** : depuis la refonte (DEC-040 à DEC-052), `docs/narrative/CINEMATIQUE_OUVERTURE_V2.md` **v2.2** fait foi pour l'ouverture (8 s, le prologue de 69 s n'est plus joué au lancement), le carnet d'Émile, Léa, les bulles de Marcel et le **nouveau découpage des missions** (§4.1 et §4.2 de ce document-là). Ici, le §3 (déroulé), les étapes b à g du §5 et les temps sont ceux du **modèle D3 (v1.1)**, gardés pour mémoire jusqu'à la réécriture v2. Corrections déjà faites ci-dessous :
> - **Découpage [DEC-052]** : le chapitre 1 couvre le Réveil (0:00 → ≈ 12:41) et se referme avec la mission 1.3 « La première Lueur » (≈ 13:45 à 15 min) ; le **chapitre 2 s'ouvre à la fin de la cinématique du carnet (≈ 12:41)** ; les deux se chevauchent ≈ 1 à 2 min (règles : `CINEMATIQUE_OUVERTURE_V2.md` §4.1).
> - **Buvette [DEC-051, DEC-052]** : restaurée en 3 plaques, seul café, **non dégageable** ; plus de « café neuf » (les deux chemins de l'étape e sont retirés).
> - **Télésiège d'Émile [DEC-049, DEC-051]** : vestige **à x ≈ −125**, dans le 2e couloir de remontée, ligne unique `EmileChair` ; sections 1 et 2 réparées au chapitre 2, section 3 au chapitre 3 avec sa cinématique.
> - **Fin du chapitre** (§5, mission 1.3) : « La suite de l'histoire arrive bientôt » devient « Le chapitre 2 a déjà commencé : Les premiers clients. »
Cadre : `docs/NARRATIVE_BIBLE.md` (même légende **[Audit]** / **[Ajout]** / **[Interprétation]** ; **[DEC-0xx]** = décision du créateur), D13 (DEC-028), D12 (DEC-015), D11, DEC-018 (station ouverte en 6 pressions au plus), DEC-020 (satisfaction), **DEC-030** (vestiges), **DEC-031** (questions du chapitre 1), GDD **v1.4** §5 et §10.5 (objectifs et primes), §10.7 (marge des primes), **§11** (vestiges, trouvailles d'Émile, E1 à E5).
Ce qui existe déjà en jeu (lu, non modifié) : objectifs `Config/Economy.Objectives` (13), guide de pose `Utilities/GuideRules` (étapes jusqu'à l'ouverture), cinématiques `ArrivalFirst` (33 s) et `ArrivalReturn` (`Config/Cinematics`, `CinematicController`), décor `Dressing_Abandoned` (`tools/studio/BuildMountain.luau`), kit importé (73 modèles, `docs/reports/import-kit-phase3-2026-12-06.md`).

**Changements de la v1.1** : vieille remontée d'Émile = **télésiège** (ruine au chapitre 1) ; **trouvailles d'Émile** à la fin de chaque mission (§4.4) ; le vestige de la vallée devient **la vieille buvette d'Émile** (100 €), distincte du **refuge** d'Émile (plus haut, chapitre 8) ; vérité de la Lueur (Marcel guide l'héritier) prise en compte dans les répliques de Marcel ; épilogue Darmont retiré (annexe §11) ; repli de la mission 1.3 à **5 min** ; accueil de Marcel fermé par la pression qui ouvre la construction, lettre envoyée au journal sans pression ; durées du prologue recalculées (§6.1).

---

## 1. Résumé

**[Audit]** Arrivée dans la brume, Marcel accueille le joueur, première piste rouverte (tutoriel) ; le soir, une lueur bleue clignote au sommet. Indice : premier morceau de carte, avec un symbole en forme de flocon à six branches. S'ouvre au début du jeu. Cinématiques : « Prologue : la nuit de la fermeture » et « La première Lueur ».

**[Ajout]** Le chapitre **habille la prise en main existante sans la changer** : les objectifs 1 à 6 du GDD (piste, ouverture, location, café, 1 étoile, téléski niv. 2), avec **leurs primes actuelles** (5, 10, 15, 30, 40, 40 €), deviennent les étapes de deux missions racontées par Marcel et par le journal d'Émile. Une troisième mission, courte, clôt le chapitre sur la première Lueur. Une mission secrète facultative fait explorer la vallée. Chaque mission se termine par une **trouvaille d'Émile** (§4.4).

**Durée [DEC-031 point 3]** : ≈ 11 min de jeu (temps du GDD §10.5) + ≈ 2 min de cinématiques et de dialogues = **13 à 15 min**. Le chapitre 1 sert de tutoriel ; il est volontairement plus court que les ≈ 2 h de l'audit.

---

## 2. Principes propres au chapitre 1 [Ajout]

1. **Le guide de pose reste maître jusqu'à l'ouverture.** De l'arrivée à l'ouverture (0:00 → 1:30), `GuideRules` affiche ses étapes (ouvre la construction, choisis Piste, pose le départ…). L'histoire ne parle **qu'avant** (accueil) et **après** (réussite) : jamais pendant la pose.
2. **Aucune pression obligatoire pour l'histoire avant l'ouverture [GDD §11.1, DEC-018]** : la lettre d'Émile va au journal sans pression ; l'accueil de Marcel se ferme par la pression qui ouvre la construction (Triangle sur manette, l'action « Construire » sur PC et mobile) ; seul passer le prologue coûte une pression, facultative. Pire cas : 6 pressions jusqu'à l'ouverture.
3. **Une seule ligne d'objectif** : la carte d'objectif existante garde son texte du GDD (« Trace ta piste »…). L'histoire ajoute seulement le **nom de la mission** au-dessus (petit, discret) et les dialogues de Marcel.
4. **Argent [DEC-031 point 2, GDD §11.3]** : les étapes reprennent les primes des objectifs existants, versées une seule fois par le système d'objectifs. En plus, **chaque mission se termine par une trouvaille d'Émile** (1 chance sur 2 d'argent, jamais deux missions de suite sans argent, plafonds du GDD). Les pages, le morceau de carte et les pièces du musée sont toujours donnés en plus. Aucune autre somme.
5. **Ordre libre respecté** : les objectifs se valident dans n'importe quel ordre (GDD §5). Une étape réussie en avance est cochée en silence ; quand plusieurs étapes se valident ensemble, seul le dernier dialogue est joué, les autres vont dans le journal.
6. **Jamais bloquant** : un joueur qui passe tous les dialogues, désactive les cinématiques et ne parle jamais à Marcel finit le tutoriel exactement comme aujourd'hui. Aucun bâtiment n'est verrouillé par l'histoire. Dégager un vestige n'est **jamais nécessaire** pour ouvrir la station (§7).
7. **Moment calme** : un dialogue attend que le joueur ne soit ni en mode construction, ni dans un menu, ni dans une cinématique (au plus 20 s d'attente, sinon il va directement dans le journal avec une pastille « nouveau »). Exception : l'accueil de Marcel (étape a), affiché avec la ligne du guide et fermé par l'ouverture de la construction.

---

## 3. Déroulé du chapitre

| Temps (GDD §10.5) | Jeu (objectif, prime existante) | Histoire | Mission |
|---|---|---|---|
| 0:00 | Arrivée | **Prologue** (≈ 69 s, court ≈ 19 s) ; lettre d'Émile (dans la cinématique, puis au journal) ; Marcel accueille | 1.1 s'ouvre |
| 0:00–0:50 | Objectif 1 « Trace ta piste » (**5 €**) | Guide de pose ; puis réplique de Marcel | 1.1 |
| 0:50–1:30 | Objectif 2 « Installe le téléski et ouvre ta station » (**10 €**) | Cinématique de palier **« La station rouvre »** (≈ 8 s) : le panneau se retourne, Marcel lève le rideau de la gare | 1.1 |
| 1:30–4:36 | Objectif 3 « Construis la location » (**15 €**) | Marcel montre le skieur qui repart ; **trouvaille** de fin de mission | 1.1 → fin |
| 4:36–8:24 | Objectif 4 « Construis le café » (**30 €**) | Choix : **réparer la vieille buvette d'Émile (100 €)** ou construire un café neuf ; page de journal du flocon | 1.2 |
| 8:24–9:50 | Objectif 5 « 1 étoile » (**40 €**) | Première étoile depuis trente ans | 1.2 |
| 9:50–10:56 | Objectif 6 « Améliore le téléski » (**40 €**) | Marcel conseille de « regarder un peu la montagne ce soir » ; **trouvaille** | 1.2 → fin |
| ≈ 11:00–13:00 | — (objectif 7 et suivants affichés normalement) | **La première Lueur** (≈ 41 s, court ≈ 12 s) ; Marcel esquive ; morceau de carte ; question du chapitre ; **trouvaille** | 1.3 |
| libre, dès 4:36 | — | Mission secrète **« Les vieux panneaux d'Émile »** (facultative) ; **trouvaille** | 1.S |

Argent du chapitre : **140 €** de primes d'objectif (objectifs 1 à 6, déjà prévus par le GDD) + trouvailles. D'après la simulation du GDD (§11.3), au chapitre 1 les trouvailles sont presque toujours des **souvenirs** (la marge D11 du début est déjà prise par les primes) ; la mission secrète peut donner **5 €** au plus. Valeur attendue : **0 à 5 €**.

---

## 4. L'enveloppe d'Émile

Remise par Marcel à la fin du prologue. Contenu rangé dans le journal de quêtes (onglets « Lettre », « Journal », « Carte »), **sans pression demandée** : une pastille « nouveau » s'allume sur le bouton du journal.

### 4.1 La lettre [Audit pour la phrase finale, Ajout pour le reste]
Montrée dans le prologue (insert sur papier, voix off d'Émile en anglais), puis rangée dans le journal. Elle n'est **jamais** un écran à fermer avant de jouer.

| Français (référence) | Anglais (référence doublage) |
|---|---|
| À toi, mon petit-enfant, | To you, my grandchild, |
| Cette station, je l'ai construite de mes mains. Un soir, j'ai dû tout fermer. Un jour, tu sauras pourquoi. | I built this resort with my own two hands. One night, I had to close it all. One day, you will know why. |
| Elle est à toi maintenant. **Suis la Lueur bleue. Ne laisse personne l'atteindre avant toi.** | It is yours now. **Follow the Blue Glow. Let no one reach it before you.** |
| — Grand-père Émile | — Grandpa Émile |

*Jeu d'acteur (Émile)* : voix âgée, douce, un sourire dans la voix sur « de mes mains », plus grave et lente sur la dernière phrase. Pas de tristesse appuyée.

*Indice loyal* **[Ajout]** : Émile écrit « Suis la Lueur » comme s'il savait qu'elle brillerait encore trente ans plus tard. C'est vrai : il a demandé à Marcel de l'allumer pour guider son héritier (secret du chapitre 8, bible §12).

### 4.2 Le journal d'Émile (pages du chapitre 1) [Ajout]
Le journal s'ouvre sur des pages arrachées (on voit les bords déchirés) ; les pages restantes sont des conseils, écrits au crayon, qui reprennent ce que la prise en main enseigne. Elles se débloquent au fil des étapes.

| Page | Débloquée | Texte |
|---|---|---|
| « La piste » | À l'ouverture de la mission 1.1 | « Une bonne piste descend toujours, sans jamais se presser. Commence simple : un départ, une arrivée. La montagne fait le reste. » |
| « Les skieurs » | Objectif 3 réussi | « Un skieur sans skis repart aussitôt. Un skieur qui a froid ne revient pas. Soigne les deux. » |
| « Le flocon » | Objectif 4 réussi (buvette réparée ou café neuf) | « Le flocon garde le chemin. Six branches, six… » *(la page est déchirée au milieu de la phrase)* |
| « La file » | Objectif 6 réussi | « Quand la file s'allonge, la montagne s'impatiente. Une perche plus rapide, et tout le monde sourit. » |

> Note : la fin de la phrase « Six branches, six… » devra être donnée dans un chapitre suivant. Proposition à valider : « six branches, comme les six vallées du massif » (le monde compte 6 vallées, D1). Sinon, la phrase sera raccourcie à « Le flocon garde le chemin. » (question Q9).

### 4.3 Le premier morceau de carte [Audit : symbole ; Ajout : présentation]
Un coin de carte dessiné à la main : le bas de la vallée, une ligne pointillée qui monte vers le haut du papier déchiré, et **un flocon à six branches** dessiné à l'encre bleue près du bord. Rien n'est écrit à côté. À la fin du chapitre (mission 1.3), le joueur comprend que le flocon est placé exactement là où la Lueur a clignoté.

### 4.4 Les trouvailles d'Émile [DEC-031 point 2 et GDD §11.3 pour la règle ; Ajout pour l'habillage]

**Règle (reprise du GDD, rien n'est fixé ici)** : à la fin de **chaque** mission de l'histoire (principale ou secrète), le serveur tire une trouvaille : **1 chance sur 2** d'argent ; **jamais deux missions de suite sans argent** ; montant = **2 min du revenu clients récent** ; plafonds : **5 € par trouvaille avant 25 min de station ouverte**, primes jamais au-dessus de **35 %** de l'argent gagné ; **sous 1 €, pas d'argent : c'est un souvenir**. Tout est calculé par le serveur, à la réussite de la mission.

**Habillage** : avant de fermer, Émile a caché des **enveloppes** un peu partout dans sa station, « pour le jour où quelqu'un la rouvrirait ». Sur chacune, de sa main : « Pour la station — É. ». À la fin d'une mission, le joueur en trouve une. Dedans, il y a :
- soit **les économies d'Émile** (de l'argent) : retour DEC-020 (l'enveloppe s'ouvre, pièces, son, vibration, montant affiché) ;
- soit **un souvenir d'Émile** : un objet montré en gros plan, qui rejoint la collection du musée. Le souvenir est présenté comme un trésor en soi : **jamais** de « presque », jamais de « dommage ».

| Cas | Texte à l'écran (bannière de récompense, non bloquante) |
|---|---|
| Argent | **Trouvaille d'Émile !** Une enveloppe « Pour la station ». Dedans : les économies de ton grand-père. **+{montant}** |
| Souvenir | **Trouvaille d'Émile !** Une enveloppe « Pour la station ». Dedans : {souvenir}. Il rejoint ta collection pour le musée. |

**Où l'on trouve l'enveloppe au chapitre 1** (une phrase dans la bannière ou dans le journal, sans dialogue obligatoire)

| Mission | Lieu de l'enveloppe | Texte de lieu |
|---|---|---|
| 1.1 | Derrière le guichet de la gare historique (Marcel la tend) | « Marcel l'a trouvée derrière le vieux guichet. » |
| 1.2 | Coincée dans un siège du vieux télésiège d'Émile | « Elle était coincée dans un vieux siège du télésiège d'Émile. » |
| 1.3 | Posée sur le quai de la gare, là où Marcel se tenait avant sa ronde | « Elle t'attendait sur le quai de la gare. Qui l'a posée là ? » *(indice loyal : c'est Marcel)* |
| 1.S | Sous le troisième vieux panneau dégagé | « Elle était glissée sous le vieux panneau. » |

**Souvenirs d'Émile, dans l'ordre** : chaque trouvaille sans argent donne le **souvenir suivant de la liste** (aucun souvenir n'est jamais « raté » parce qu'une enveloppe contenait de l'argent ; la liste continue aux chapitres suivants).
1. Le forfait n° 1 de la station, en carton, poinçonné.
2. Une tasse ébréchée de la vieille buvette.
3. Une boussole en laiton à l'aiguille un peu tordue.
4. L'écusson cousu de la station d'Émile.

Journal (aide, honnête) : « Trouvailles d'Émile : 1 chance sur 2 de contenir de l'argent ; jamais deux missions de suite sans argent. » (Formulation proposée à l'UI/UX ; celle du GDD, « jamais deux missions de suite sans trouvaille », peut faire croire qu'un souvenir n'est pas une trouvaille.)

---

## 5. Missions

### Mission 1.1 — « Rouvrir la station d'Émile »
- **Durée visée** : ≈ 5 min (0:00 → 4:36, prologue compris).
- **But** : rouvrir la station et faire en sorte que plus aucun skieur ne reparte.
- **Déclencheur d'ouverture** : fin du prologue (jouée, passée ou désactivée) au premier lancement. Pour une sauvegarde qui existait avant l'histoire : voir §8 (rattrapage).
- **Condition de réussite** : objectifs `TraceSlope`, `OpenStation` et `BuildRental` réussis.
- **Primes** : celles des objectifs, inchangées : **5 € + 10 € + 15 €**. **Trouvaille d'Émile** à la réussite (§4.4).
- **Récompenses sans argent** : pages « La piste » et « Les skieurs ».

**Étape a — Accueil** (dès la fin du prologue, **une seule boîte**, affichée au-dessus de la ligne du guide ; elle se ferme quand le joueur ouvre la construction, ou avec la touche « avancer » ; aucune pression n'est exigée par elle)
> **Marcel** : Te voilà enfin, {joueur} ! Je suis Marcel, le gardien de la station de ton grand-père.
> Elle dort, mais elle n'est pas morte. Une piste, un téléski, et elle se réveille !

Ensuite, la ligne du guide reste seule (« Ouvre la construction… »). Aucun autre dialogue jusqu'à la pose de la piste.

**Étape b — Objectif 1 « Trace ta piste »** (prime 5 €)
- Réussite (dès que le joueur quitte le mode construction ou à l'étape suivante du guide, sans interrompre la pose du téléski) :
> **Marcel** : Belle trace ! Émile aurait dit : « Elle a du caractère, celle-là. »
>
> **Marcel** : Maintenant, il faut monter les skieurs là-haut.

> Si le joueur enchaîne directement sur le téléski (cas normal, le guide l'y invite), cette réplique est **sautée** et rangée dans le journal : on ne coupe pas l'élan du tutoriel.

**Étape c — Objectif 2 « Installe le téléski et ouvre ta station »** (prime 10 €)
- À l'ouverture : cinématique de palier **« La station rouvre »** (§6.3), puis :
> **Marcel** : Tu entends ? La cloche du téléski… Trente ans que je n'avais pas entendu ça.
>
> **Marcel** : Hum. Bon ! Les skieurs arrivent. Va les accueillir.

- Vestiges : le panneau « STATION FERMÉE » devient « STATION OUVERTE » ; le rideau de la gare historique est levé (gratuit, automatique, sans choix).

**Étape d — Objectif 3 « Plus personne ne repart : construis la location »** (prime 15 €)
- Ouverture du dialogue : au premier visiteur qui repart avec la bulle « Pas de skis à louer ! » (déjà codée), au prochain moment calme :
> **Marcel** : Tu as vu ? Celui-là est reparti. Pas de skis, pas de ski !
>
> **Marcel** : Ton grand-père louait des skis juste à côté de la gare. Construis une location.
- Réussite :
> **Marcel** : Plus personne ne repart. Émile serait fier de toi.
>
> **Marcel** : Tiens, j'ai trouvé ça derrière le vieux guichet. C'est l'écriture d'Émile.
- Puis la **trouvaille** de la mission 1.1 (§4.4).

**Journal de quêtes — mission 1.1**
- *Avant* : « Grand-père Émile t'a laissé sa station, fermée depuis trente ans. Marcel, le gardien, t'attendait. Rouvre la station et accueille tes premiers skieurs. »
- *Après* : « La cloche du téléski sonne à nouveau. Les skieurs louent leurs skis et ne repartent plus. Marcel a retourné le vieux panneau, et une enveloppe d'Émile t'attendait derrière le guichet. »

---

### Mission 1.2 — « Une étoile au-dessus de la vallée »
- **Durée visée** : ≈ 6 min 30 (4:36 → 10:56).
- **But** : réchauffer les skieurs, gagner la première étoile, faire fondre la file.
- **Déclencheur d'ouverture** : mission 1.1 réussie.
- **Condition de réussite** : objectifs `BuildCafe`, `Star1` et `UpgradeLift` réussis.
- **Primes** : celles des objectifs, inchangées : **30 € + 40 € + 40 €**. **Trouvaille d'Émile** à la réussite (§4.4).
- **Récompenses sans argent** : pages « Le flocon » et « La file ».

**Étape e — Objectif 4 « Réchauffe tes skieurs : construis le café »** (prime 30 €)
- Ouverture :
> **Marcel** : Brr. Tes skieurs ont froid. Autrefois, la vieille buvette d'Émile servait le meilleur chocolat de la vallée.
>
> **Marcel** : Tu peux la remettre en état… ou construire un café tout neuf. C'est toi qui choisis.

- ~~**Deux chemins, même objectif**~~ **(retiré en v1.2 : DEC-051, DEC-052 ; seul reste « La vieille buvette revit ! Attends… il y a quelque chose sous le comptoir. », au comptoir réparé)** (`BuildCafe` réussi dans les deux cas, prime 30 € une seule fois) **[DEC-031 point 4, GDD §11.1]** :
  - **Réparer la vieille buvette** : **100 €** (le prix d'un café neuf), elle devient le café niv. 1 **à sa place fixe**. Le bouton « Réparer » est grisé, avec la raison, si un café existe déjà. Réussite :
    > **Marcel** : La vieille buvette revit ! Attends… il y a quelque chose sous le comptoir.
  - **Construire un café neuf** (comme aujourd'hui, n'importe où dans la zone constructible). La buvette reste en ruine. Réussite :
    > **Marcel** : Joli café ! Tiens, j'ai trouvé ça dans la vieille buvette. C'est l'écriture d'Émile.
  - Si la buvette a été **dégagée** avant (choix du joueur, ou pose qui la chevauchait) : même réplique que le café neuf, avec « dans les planches de la vieille buvette ».
- Dans tous les cas, le joueur reçoit la **page « Le flocon »** (jamais perdue, jamais bloquée par le choix).
- Si le joueur ouvre la page devant Marcel (ou au prochain dialogue) :
> **Marcel** : Un flocon ? Hum. Ton grand-père dessinait partout.
>
> **Marcel** : Ne te casse pas la tête avec ça. Tes skieurs ont soif.

**Étape f — Objectif 5 « Atteins 1 étoile de réputation »** (prime 40 €)
- Ouverture (quand l'objectif devient la ligne affichée) :
> **Marcel** : Au village, on parle déjà de ta station. Continue comme ça, et tu auras ta première étoile !
- Réussite (après le retour de palier existant) :
> **Marcel** : Une étoile ! La première depuis trente ans.
>
> **Marcel** : Pose ta décoration offerte où tu veux. Les jolis coins attirent du monde.

**Étape g — Objectif 6 « Fais fondre la file : améliore le téléski »** (prime 40 €)
- Ouverture (à la première bulle « Trop d'attente… », déjà codée, ou quand l'objectif devient la ligne affichée) :
> **Marcel** : Regarde cette file… Tes skieurs s'impatientent.
>
> **Marcel** : Un téléski plus rapide ferait fondre tout ça.
- Réussite :
> **Marcel** : Voilà qui tourne rond ! Quelle journée…
>
> **Marcel** : Ce soir, si tu ne dors pas, regarde un peu la montagne. Enfin… elle est jolie, la nuit. Hum.
- *Indice loyal* : Marcel sait qu'il va se passer quelque chose là-haut (il va allumer la Lueur pour l'héritier). Il ne ment pas ; il en dit trop, puis se rattrape.
- Puis la **trouvaille** de la mission 1.2 (§4.4).

**Journal de quêtes — mission 1.2**
- *Avant* : « Les skieurs ont froid et la file s'allonge. La vieille buvette d'Émile pourrait reprendre du service. »
- *Après* : « Ta station a gagné sa première étoile. Dans la vieille buvette, une page d'Émile parle d'un flocon qui “garde le chemin”. Marcel a l'air d'en savoir plus qu'il ne le dit. »

---

### Mission 1.3 — « La première Lueur »
- **Durée** : ≈ 2 min (cinématique + 1 dialogue + question). Plus courte que 5 min : c'est la fin du chapitre.
- **But** : voir la Lueur, comprendre que la carte y mène, se faire sa propre idée.
- **Déclencheur d'ouverture** : mission 1.2 réussie, **ou** (repli, pour qu'aucun joueur ne reste coincé) **5 min après l'objectif 5 « 1 étoile »** si le téléski n'est toujours pas amélioré **[GDD §11.4 E3, `Story.Ch1GlowFallbackSeconds` = 300]**. La cinématique part au prochain moment calme. En cas de repli, la mission 1.2 reste ouverte et réussissable ensuite (sa trouvaille arrive alors à sa réussite).
- **Condition de réussite** : cinématique « La première Lueur » jouée, passée ou désactivée (dans les trois cas la mission avance), puis dialogue de Marcel affiché ou passé. La question est **facultative** : y répondre n'est pas nécessaire pour finir le chapitre.
- **Primes** : aucune prime d'objectif. **Trouvaille d'Émile** à la réussite (§4.4 ; au chapitre 1, presque toujours un souvenir). **Récompense** : le morceau de carte prend son sens, fin du chapitre.

**Après la cinématique**
> **Marcel** : Une lueur ? Là-haut ? Hum. Au village, certains disent que c'est la lune sur la glace.
>
> **Marcel** : Il est tard. Moi, je vais faire ma ronde.

(Il s'éloigne avec sa lanterne vers les sapins, si le modèle existe ; sinon la boîte de dialogue suffit.) *Marcel ne ment pas : il rapporte ce que « certains disent » et esquive (bible §4.2).*

**Carte** : l'onglet « Carte » s'ouvre tout seul une fois (passable) : le morceau de carte est posé devant la montagne, et le flocon bleu tombe pile sur l'endroit où la Lueur a clignoté.
> **Texte à l'écran** : Le flocon de la carte… il est exactement là où la Lueur s'est allumée.

**Trouvaille** : l'enveloppe posée sur le quai de la gare (§4.4).

**« Et toi, qu'en penses-tu ? »** (journal, facultatif, réponse modifiable, aucun effet de jeu)
> **Qui a allumé la Lueur bleue ce soir ?**
> - Marcel, le gardien
> - Quelqu'un d'autre, qui cherche la même chose que moi
> - Rien de magique : un reflet sur la glace
> - Je ne sais pas encore…

La réponse est gardée et rappelée au chapitre 8 (« Au chapitre 1, tu pensais que… »).

**Fin du chapitre** (carte de titre, une touche pour fermer)
> Fin du chapitre 1 — L'héritage. Le chapitre 2 a déjà commencé : Les premiers clients. *(v1.2, DEC-052 ; EN : "End of Chapter 1 — The Legacy. Chapter 2 has already begun: The First Guests.")*

**Journal de quêtes — mission 1.3**
- *Avant* : « La nuit tombe sur ta station. »
- *Après* : « Une lueur bleue a clignoté au sommet, puis s'est éteinte. Le flocon de ta carte montre le même endroit. Marcel, lui, est parti faire sa ronde… et une enveloppe t'attendait sur le quai. »

---

### Mission secrète 1.S — « Les vieux panneaux d'Émile » (facultative)
- **Type** : secret d'exploration [Audit : « secrets d'exploration qui complètent le musée de la station »].
- **Durée** : 5 à 10 min, quand le joueur veut.
- **Déclencheur d'ouverture** : mission 1.1 réussie ; indice glissé par Marcel (réplique au hasard, §5.1).
- **Condition de réussite** : trouver 3 vieux panneaux de piste à moitié enfouis dans la neige de la vallée (un vert, un bleu, un rouge ; modèles du kit `MET_Sign_Piste_Green/Blue/Red`, version vieillie à prévoir par l'Art). Interaction « Dégager le panneau » (une pression, gratuite, GDD §11.1). Les panneaux ne sont ni sur le tracé conseillé, ni dans le couloir du téléski, ni dans la zone d'apparition.
- **Primes** : aucune prime d'objectif. **Trouvaille d'Émile** à la réussite (§4.4 ; d'après le GDD, 5 € au plus au chapitre 1). **Récompense** : page « Les noms des pistes » et 3 pièces pour le futur musée (les 3 panneaux).
- Page : « La Douce pour apprendre, la Sapinière pour flâner, le Rouge-Gorge pour les braves. »
- Ne contient **aucun** élément du code des couleurs du chapitre 4.

### 5.1 Répliques de Marcel quand on lui parle (chapitre 1, au hasard) [Ajout]
- « Ton grand-père parlait à sa montagne. Et parfois, j'avais l'impression qu'elle lui répondait. »
- « Ma lanterne ? Elle est vieille comme moi. Mais elle éclaire encore, c'est l'essentiel. »
- « Les vieux panneaux d'Émile traînent encore quelque part sous la neige… » *(seulement si 1.S n'est pas finie)*
- « J'ai promis de… de garder la station propre, voilà. Hum. »
- « Le vieux télésiège d'Émile ? Il dort. On le réveillera un jour. » *(après l'ouverture)*
- « Tout là-haut, sous la neige, il y a le refuge d'Émile. Il y montait les nuits de tempête. » *(seulement si la ruine du refuge est visible depuis la vallée, voir §7)*

---

## 6. Scénarios des cinématiques

Contrainte commune (`Config/Cinematics`) : caméra au plus 280 studs au-dessus du sol, cibles à moins de ~650 studs, aucun plan vu du ciel ; ancres existantes **Valley**, **Station**, **Character**, **Massif**. Les positions données sont des **intentions** ; le Lead les règle en jeu. Durées en secondes. Toutes les lumières de nuit et de soir sont **locales** au joueur (la station des autres et le serveur ne changent pas).

### 6.1 Prologue : la nuit de la fermeture
**[Audit]** Flash-back d'il y a trente ans, en pleine tempête : Émile baisse le rideau de la gare, les lumières des pistes s'éteignent une à une, une lueur bleue s'allume au sommet. Retour au présent : arrivée dans la brume à bord d'une vieille cabine, puis le titre du jeu. Au premier lancement, D12 ajoute : lettre d'héritage, accueil par le gardien, lancement du tutoriel.
**Durée** (recalculée en v1.1 : la v1.0 annonçait 61 s par erreur) : complète ≈ **69 s** (flash-back 29 s + arrivée 40 s, dans la fourchette D12 de 20 à 40 s pour l'arrivée) ; courte ≈ **19 s**.
**Fichier audio (v1, alpha)** : un seul, en anglais : voix d'Émile (plan A3 et lettre) + vent + musique.

**Partie A — Il y a trente ans** (image désaturée et froide, bandes noires un peu plus larges)

| N° | Durée | Caméra | Lieu | Lumière | Son | Texte / réplique (FR) | Anglais (référence) |
|---|---|---|---|---|---|---|---|
| A1 | 3 | Noir, puis fondu | — | Noir | Vent de tempête qui monte | Carte de texte : « Il y a trente ans… » | "Thirty years ago…" |
| A2 | 6 | Plan large lent, sous le front de neige, regard vers le haut de la vallée (= clé 1 de `ArrivalFirst`) | Vallée du joueur, station d'Émile **intacte** (version « passé » des vestiges, locale : gare, buvette éclairée, télésiège avec ses sièges) | Nuit, tempête de neige (particules), lampadaires allumés le long de l'ancienne piste, fenêtres de la gare éclairées | Vent, neige, sièges du télésiège qui grincent au loin | — | — |
| A3 | 6 | Plan rapproché fixe, face à la gare historique ; Émile **de dos** | Guichet de la gare | Lumière chaude du guichet, puis noir quand le rideau tombe | Rideau métallique qui grince puis claque ; **voix off d'Émile**, à mi-voix | Émile : « Ce soir, on ferme. Pour toujours… ou presque. » | Émile: "Tonight, we close. Forever… or almost." |
| A4 | 8 | Travelling qui remonte le couloir de piste près du relief (≈ 150 studs au-dessus du sol, = clés 1 → 3 de `ArrivalFirst`) | Ancienne piste d'Émile | Les lampadaires s'éteignent **un à un** devant la caméra, du bas vers le haut | Un « clac » sourd par lampadaire, de plus en plus lointain | — | — |
| A5 | 5 | Arrêt en haut de la vallée, regard vers le massif (= clé 4 de `ArrivalFirst`, `stop`) | Mur du cirque, sommet au loin | Tout est noir ; puis **une lueur bleue s'allume au sommet**, pulse deux fois lentement | Silence de 1 s, puis une note cristalline, deux fois | — | — |
| Transition | 1 | Tourbillon de neige qui remplit l'écran, fondu au blanc | — | Blanc | Souffle de vent qui retombe | — | — |

**Partie B — Aujourd'hui** (couleurs normales, jour, brume dense au fond de la vallée)

| N° | Durée | Caméra | Lieu | Lumière | Son | Texte / réplique (FR) | Anglais (référence) |
|---|---|---|---|---|---|---|---|
| B1 | 6 | Caméra qui accompagne la **vieille cabine** sur son câble, elle sort de la brume | Ligne d'accès vers la gare historique | Jour, brume épaisse (brouillard local), soleil pâle | Grincement doux du câble, vent léger, premières notes du thème | Carte de texte : « Aujourd'hui » | "Today" |
| B2 | 6 | La cabine arrive en gare ; la caméra passe au-dessus et découvre les **vestiges** | Gare historique, panneau « STATION FERMÉE », pylônes rouillés du **vieux télésiège** (un siège se balance au vent), **vieille buvette** effondrée | Jour, brume qui se lève | Cabine qui s'arrête (petit choc), grincement du siège, oiseau lointain | — | — |
| B3 | 5 | Survol du couloir de piste **vide** puis arrêt face au massif (clés 2 → 4 de `ArrivalFirst`, de jour) | Vallée du joueur, massif commun | Jour, ciel dégagé | Le thème monte | — | — |
| B4 | 6 | Demi-tour : toute la vallée en contrebas (= clé 5 de `ArrivalFirst`) | Vallée du joueur | Jour | Thème, accord final | **Titre** : « Mountain Empire Tycoon », sous-titre « L'héritage de la montagne » | Title: "Mountain Empire Tycoon", subtitle "The Mountain's Legacy" |
| B5 | 7 | Descente vers le personnage (= clé 6 de `ArrivalFirst`, `LAND_CAMERA`) ; Marcel attend sur le quai, lanterne à la main, une enveloppe dans l'autre | Quai de la gare historique | Jour | Pas dans la neige, « Ho là ! » de Marcel ; puis **voix off d'Émile** qui commence la lettre (sous-titrée) | Lettre §4.1, lignes 1 et 2 (sous-titres) | Letter §4.1, lines 1–2 |
| B6 | 10 | Caméra posée derrière le personnage ; **la lettre** s'affiche en insert (papier) | — | Jour | Voix off d'Émile, fin de la lettre ; musique très douce | Lettre §4.1, lignes 3 et 4 (insert du papier) | Letter §4.1, lines 3–4 |

Fin : la caméra de jeu reprend la main sans saut ; la lettre va au journal (pastille « nouveau », aucune pression) ; l'accueil de Marcel (mission 1.1, étape a) s'affiche au-dessus de la ligne du guide.

*Jeu d'acteur (Émile, A3)* : chuchoté, fatigué mais décidé ; un petit sourire sur « ou presque ».

**Version courte (≈ 19 s)** : A1 (2 s) → A3 (4 s) → A5 (4 s) → transition (1 s) → B4 titre (3 s) → B5 atterrissage, avec la dernière phrase de la lettre en sous-titre (« Suis la Lueur bleue. Ne laisse personne l'atteindre avant toi. ») (5 s). La lettre complète va ensuite au journal, sans pression.

**Mouvements réduits** : A4 devient trois plans fixes reliés par des fondus (bas, milieu, haut de la piste), un lampadaire s'éteignant dans chacun ; B1 et B3 deviennent des plans fixes ; aucune profondeur de champ qui « respire » ; la Lueur pulse lentement (au plus 1 fois par seconde).

**Cinématiques désactivées** : pas de caméra. Fondu depuis le noir sur le personnage ; une bannière non bloquante (5 s, aucune pression) montre « Une lettre d'Émile : « Suis la Lueur bleue. Ne laisse personne l'atteindre avant toi. » » ; la lettre complète va au journal ; puis l'accueil de Marcel et le guide. Le prologue est marqué « vu » et reste disponible dans le journal (« Revoir le prologue »). Résumé dans le journal : « Il y a trente ans, en pleine tempête, grand-père Émile a fermé sa station en une seule nuit. Ce soir-là, une lueur bleue s'est allumée au sommet. »

**Prologue revu plus tard (depuis le journal)** : la station du joueur existe alors. Pendant la partie A, ses constructions sont **masquées localement** (on est trente ans plus tôt) ; la partie B montre la vraie station d'aujourd'hui (règle D12).

**Ce qui change par rapport à la cinématique d'arrivée déjà codée (`ArrivalFirst`, 33 s, vallée vierge, DEC-016)**
| Aujourd'hui | Avec D13 |
|---|---|
| Vallée vierge, aucun vestige | Vestiges d'Émile visibles (gare, vieux télésiège, vieille buvette, panneau) |
| Un seul passage de jour | Le **même trajet de caméra joué deux fois** : la nuit (partie A, flash-back) puis le jour (partie B) — les clés existantes servent de base |
| Titre « Ta vallée t'attend » | Titre du jeu + « L'héritage de la montagne » |
| Message « Bienvenue ! Suis le guide en bas de l'écran. » | Lettre d'Émile (dans la cinématique, puis au journal, sans pression), puis accueil de Marcel, puis le guide |
| Pas de personnage | Marcel sur le quai (modèle Art ; repli : portrait dans la boîte de dialogue) |
| — | Cabine, lumières de nuit, lueur au sommet, rideau de la gare (accessoires locaux) |
| Retour (`ArrivalReturn`) | **Inchangé** |

### 6.2 La première Lueur
**[Audit]** Fin du chapitre 1. La caméra remonte la montagne jusqu'au sommet, où la lumière clignote puis s'éteint.
**Durée** : complète ≈ **41 s** ; courte ≈ **12 s**.
**Fichier audio (v1)** : un seul : une réplique d'Émile (extrait du journal) + ambiance + musique.

| N° | Durée | Caméra | Lieu | Lumière | Son | Texte / réplique (FR) | Anglais (référence) |
|---|---|---|---|---|---|---|---|
| L1 | 3 | Fondu depuis le noir | — | — | Cloche lointaine | Carte de texte : « Le soir venu… » | "That evening…" |
| L2 | 6 | Plan large lent sur **la station du joueur** (ancre Station), skieurs qui rentrent | Station du joueur (elle continue de tourner) | Crépuscule doré qui vire au bleu ; fenêtres du café (ou de la buvette réparée) qui s'allument | Ambiance calme, chocolat qui coule, rires lointains | — | — |
| L3 | 5 | Plan moyen sur Marcel devant la gare : il regarde le sommet, tapote sa lanterne, pose quelque chose sur le quai (l'enveloppe, à peine visible), puis s'éloigne vers les sapins | Gare historique | Bleu du soir ; la lanterne de Marcel est **éteinte** | « Hum. », pas dans la neige | — | — |
| L4 | 12 | Travelling qui **remonte la montagne** près du relief : couloir de piste, haut de la vallée, puis pente du massif (ancre Massif, au plus près possible du sommet sans dépasser les limites de rendu) | Vallée puis massif | Nuit claire, étoiles, neige qui scintille | Le vent monte, la musique se tend doucement | **Voix off d'Émile** : « Quand la Lueur brille, quelqu'un te montre le chemin. » | Émile: "When the Glow shines, someone is showing you the way." |
| L5 | 9 | Arrêt, regard vers le sommet : **la Lueur bleue s'allume, clignote trois fois lentement, puis s'éteint** | Sommet du massif | Seule source : la Lueur (pulsation lente, au plus 1 par seconde) | Trois notes cristallines, puis le silence et le vent | — | — |
| L6 | 6 | Retour derrière le personnage ; insert du **morceau de carte** levé devant la montagne : le flocon tombe pile sur le sommet | Vallée du joueur | Nuit | Une note douce | « Fin du chapitre 1 — L'héritage » | "End of Chapter 1 — The Legacy" |

*Jeu d'acteur (Émile, L4)* : comme on confie un secret à un enfant, calme, rassurant. La phrase est **vraie** (Marcel allume la Lueur pour guider l'héritier, secret du chapitre 8) et ne dit pas **qui** : elle ne doit jamais sonner inquiétante.

**Version courte (≈ 12 s)** : L3 (3 s) → L5 (6 s) → L6 (3 s).
**Mouvements réduits** : L4 devient deux plans fixes (haut de la vallée, pente du massif) reliés par un fondu ; L5 sans zoom.
**Cinématiques désactivées** : pas de caméra ; la boîte de Marcel, puis l'insert de la carte (image fixe), puis la fin du chapitre. Résumé dans le journal : « Le soir venu, une lueur bleue a clignoté trois fois au sommet, puis s'est éteinte. Marcel n'était plus là. »
**Après la cinématique** : la lumière locale revient au jour (fondu de 2 s) ; la station n'a jamais cessé de tourner.

### 6.3 Annexe : cinématique de palier « La station rouvre » (≈ 8 s, proposition) [Ajout]
Couvre les deux paliers D12 « Première piste ouverte » et « Première remontée mécanique », qui tombent au même instant dans le tutoriel. Elle part **après** l'ouverture : elle ne compte pas dans les pressions jusqu'à l'ouverture (DEC-018).

| N° | Durée | Caméra | Contenu | Son | Texte (FR / EN) |
|---|---|---|---|---|---|
| P1 | 2,5 | Plan fixe sur la gare historique | Marcel lève le rideau du guichet (rime avec le plan A3 du prologue) ; le panneau « STATION FERMÉE » se retourne : « STATION OUVERTE » | Rideau qui remonte, « Ho là ! » | — |
| P2 | 3,5 | Plan sur la gare aval du téléski du joueur | La cloche sonne, la première perche part | Cloche, cliquetis | — |
| P3 | 2 | Même plan, léger recul | Titre | Accord bref | « La station rouvre ! » / "The resort is open again!" |

Version courte : P1 + titre (4 s). Désactivée : le panneau et le rideau changent sans caméra, le titre s'affiche 2 s.

---

## 7. Les vestiges d'Émile au chapitre 1 [DEC-030, DEC-031, GDD §11.1]

| Vestige (D13) | Décor existant | Au chapitre 1 | Plus tard |
|---|---|---|---|
| **Panneaux** | Panneau rouge « STATION FERMÉE » | Se retourne en « STATION OUVERTE » à l'ouverture (gratuit, automatique) ; ne se dégage pas | Les 3 vieux panneaux de piste (mission 1.S), dégagés gratuitement |
| **Gare** (historique) | **Absente** (à créer par l'Art) | Lieu du prologue et de l'accueil ; rideau levé à l'ouverture (automatique, gratuit) ; Marcel y vit ; **ne se dégage pas**, hors des zones constructibles | Musée de la station (proposition) |
| **Vieille buvette d'Émile** | Cabane cassée au toit penché, à (60, −70) m | v1.2 [DEC-051, DEC-052] : **restaurée en 3 plaques** pendant le Réveil (crêpes, comptoir, poêle) ; **seul café** ; **ne se dégage pas** (v1.1 : réparable 100 € ou dégageable) | Démolir le café-buvette la remet en ruine (réparable de nouveau, prime jamais repayée) |
| **Vieux télésiège d'Émile** | Vieux pylône penché + bras ; vestige placé **à x ≈ −125, dans le 2e couloir de remontée** (DEC-051 ; avant : x = 112 dans `Config/Heritage`, et (70, 60) m dans le décor d'origine) | **Reste en ruine** au chapitre 1 : le joueur répare le téléski d'Émile. Un vieux siège pend à un câble. **Ne se dégage jamais** (vestige de l'histoire) | Sur sa ligne unique `EmileChair` : sections 1 et 2 réparées au **chapitre 2**, section 3 au **chapitre 3** avec la cinématique « Le réveil du vieux télésiège » (DEC-049) ; 200 / 400 / 600 € (étude §4.4), soit le prix du neuf |
| Clôture | 5 poteaux penchés + rail | Décor ; dégageable (0 €) | — |
| **Refuge d'Émile** (D9) | **Absent** (à créer par l'Art) | Pas dans la vallée : **plus haut sur la montagne**, en ruine. Facultatif au chapitre 1 : silhouette visible de loin si les limites de rendu le permettent (sinon il n'apparaît qu'au chapitre 8) | Rebâti par le joueur en **chalet d'altitude « Refuge »** (D9), palier du chapitre 8 |

**Dégager un vestige** (le « remplacer » de D13) **[GDD §11.1, E2]** (v1.2 : ne concerne plus que la clôture ; les vieux panneaux sont restaurés, la buvette et le télésiège ne se dégagent jamais, DEC-051, DEC-052) : gratuit, remboursé 0 €, ne rapporte jamais rien (ni argent, ni prime, ni objectif). **Jamais nécessaire pour ouvrir** : aucun vestige sur le tracé conseillé, le téléski conseillé ni la zone d'apparition. Une pose valide qui chevauche un vestige dégageable le **dégage à la même pression**, et l'aperçu le dit avant (« La clôture d'Émile sera dégagée » ; « La vieille buvette sera dégagée : tu ne pourras plus la réparer »). Aucun dialogue pendant la pose. Un vestige dégagé n'empêche jamais l'histoire d'avancer (Marcel trouve la page « Le flocon » même si la buvette a été dégagée).

---

## 8. Cas particuliers

- **Sauvegarde qui existait avant l'histoire** (joueurs de la place de test) : au chargement, les étapes dont l'objectif est déjà réussi sont cochées en silence (pages débloquées, **aucune prime versée deux fois**, et **aucune trouvaille tirée pour une mission cochée en silence** : rien n'est payé rétroactivement, DEC-030). Le prologue n'est pas imposé : une pastille « Nouveau : le prologue » dans le journal invite à le voir. Si les objectifs 1 à 6 sont tous réussis, la mission 1.3 s'ouvre au prochain moment calme (sa trouvaille est tirée normalement, puisque le joueur la joue).
- **Vestiges et station déjà construite [DEC-030]** : un vestige qui touche un objet déjà construit est « dégagé », sans argent ; jamais de chevauchement, jamais de démolition imposée.
- **Joueur qui ignore tout** : il passe les dialogues ; la carte d'objectif fonctionne comme aujourd'hui ; le chapitre finit quand même (la mission 1.3 avance même si la cinématique est passée ou désactivée). Ses trouvailles sont tirées et créditées normalement (la bannière n'exige aucune pression).
- **Déconnexion au milieu d'une cinématique** : la cinématique est considérée comme vue ; la mission reprend à l'étape suivante. Une trouvaille déjà tirée ne change pas à la reconnexion (GDD §11.6 point 7).
- **Serveur partagé** : chaque joueur voit sa propre Lueur, son propre Marcel, ses propres vestiges et ses propres enveloppes ; aucune scène n'est vue par les voisins.

---

## 9. Demandes aux autres agents

### Lead Luau Developer
1. **Vestiges (plan validé, DEC-030 ; schéma v7 après la tranche B)** : état par vestige (`ruine`, `réparé`, `dégagé`) ; vieille buvette réparable en café à place fixe (GDD §11.1) ; vieux télésiège jamais dégageable, **à x ≈ −125** dans le 2e couloir de remontée (DEC-051), sur sa ligne `EmileChair` ; dégagement automatique à la pose qui chevauche, avec texte d'aperçu ; aucun vestige sur le tracé conseillé, le téléski conseillé ni la zone d'apparition.
2. **Progression de l'histoire dans la sauvegarde** : chapitre en cours, état de chaque mission et étape, pages de journal, morceaux de carte, souvenirs (index du prochain souvenir), secrets trouvés, réponses aux questions « Et toi, qu'en penses-tu ? », cinématiques d'histoire vues (`Prologue`, `FirstGlow`, `ResortReopens`), dialogues déjà lus.
3. **Trouvailles d'Émile** (GDD §11.3 et §11.5, `StoryFinds.*`) : tirage et montant par le serveur à la réussite de chaque mission, dans la même écriture de sauvegarde ; aucune trouvaille pour une mission cochée en silence au rattrapage (§8) ; renvoyer au client le résultat (`Money` + montant, ou `Souvenir` + identifiant) pour la bannière.
4. **Déclencheurs** lus côté serveur sur l'état du jeu : objectifs `TraceSlope`, `OpenStation`, `BuildRental`, `BuildCafe`, `Star1`, `UpgradeLift` ; premier visiteur reparti faute de location ; première bulle « Trop d'attente… » ; repli de la mission 1.3 (**300 s** après `Star1`, `Story.Ch1GlowFallbackSeconds`). Côté client : « moment calme » ; l'accueil de Marcel se ferme par l'action qui ouvre la construction.
5. **Outil de caméra** : genres `Story` et `Milestone` dans `Config/Cinematics` ; plans `Prologue` (69 s, remplace `ArrivalFirst` au premier lancement), `FirstGlow`, `ResortReopens` ; lumière locale restaurée à la fin ; accessoires locaux (lampadaires qui s'éteignent, cabine, rideau, panneau qui se retourne, version « passé » des vestiges dont le télésiège avec ses sièges, siège qui se balance) ; masquage local de la station pendant un flash-back revu ; cartes de texte, inserts de la lettre et de la carte ; sous-titres minutés.
6. **Lueur visible de loin** : à vérifier en Studio à qualité basse (bible §10.4).
7. **Noms neutres** des objets et clés (bible §12) : par exemple `Heritage_Buvette`, `Heritage_OldChairlift`, `SummitSite`, `Ch08_Reveal` ; jamais de nom qui dit qui allume la Lueur.

### UI/UX
1. **Boîte de dialogue** : portrait, nom, 2 à 3 lignes, une touche pour avancer, une pour tout passer, jamais pendant la pose, jamais par-dessus la ligne du guide ; l'accueil de Marcel s'affiche **au-dessus** de la ligne du guide et se ferme par l'ouverture de la construction.
2. **Journal de quêtes** : onglets Histoire (chapitre, missions, les 3 grandes questions, la 3e masquée jusqu'au chapitre 6), Lettre, Journal (pages d'Émile), Carte, **Souvenirs** (collection du musée), Cinématiques (« Revoir »), question « Et toi, qu'en penses-tu ? ». Pastille « nouveau ».
3. **Bannière de trouvaille** (non bloquante, DEC-020) : enveloppe qui s'ouvre ; argent (pièces, son, vibration, montant) ou souvenir (objet en gros plan) ; texte d'aide du §4.4.
4. **Bouton « Réparer »** sur la vieille buvette : prix 100 €, grisé avec la raison si un café existe ; textes d'aperçu du dégagement (§7).
5. **Carte d'objectif** : texte actuel ; nom de la mission en petit au-dessus. **Écran de lettre** (insert), **bannière de lettre** (cinématiques désactivées), cartes de titre.
6. **Paramètres** : proposition « Dialogues de l'histoire : affichés / journal seulement ».
7. **Clés de textes** proposées (`src/client/UI/Strings.luau`) : `Story.Ch01.Title`, `Story.Ch01.Question`, `Story.Ch01.Answers[1..4]`, `Story.Ch01.End`, `Story.Ch01.M1.Title/JournalBefore/JournalAfter`, idem `M2`, `M3`, `MS` ; dialogues `Story.Ch01.<Étape>.<Moment>` (étapes `Welcome`, `TraceSlope`, `OpenStation`, `BuildRental`, `BuildCafe`, `BuvetteRepaired`, `CafeNew`, `BuvetteCleared`, `FlakePage`, `Star1`, `UpgradeLift`, `AfterGlow` ; moments `Intro`, `Done`) ; `Story.Letter.*`, `Story.LetterBanner`, `Story.JournalPages.*`, `Story.Marcel.Idle[1..6]` ; `Story.Find.Money`, `Story.Find.Souvenir`, `Story.Find.Help`, `Story.Find.Place.Ch01.M1/M2/M3/MS`, `Story.Souvenirs[1..4]` ; `Heritage.Buvette.Repair`, `Heritage.Buvette.RepairBlocked`, `Heritage.ClearWarning.Fence`, `Heritage.ClearWarning.Buvette` ; `Cinematic.Prologue.*`, `Cinematic.FirstGlow.*`, `Cinematic.ResortReopens.Title`.
8. **Sous-titres** : utiliser notre texte français de référence plutôt que la traduction automatique de l'anglais (à vérifier).

### Game & Economy Design
Réponses reçues (GDD §11, E1 à E5) : intégrées ci-dessus. Il reste à confirmer :
- **Rattrapage** : aucune trouvaille tirée pour une mission cochée en silence sur un ancien profil (§8), cohérent avec DEC-030 ?
- **Souvenirs** : un souvenir n'a aucune valeur en argent ni en beauté au chapitre 1 (collection seulement) ; à revoir quand le musée existera.

### Art & Blender Artist
- **Marcel** (lanterne, manteau, moustache blanche, enveloppe à la main) et **Émile** (silhouette de dos pour le prologue, écharpe rouge, raquettes pour plus tard).
- **Gare historique** : version « aujourd'hui » (rideau baissé) et « il y a trente ans » (guichet éclairé), rideau mobile.
- **Vieille cabine** et son câble d'accès.
- **Vieille buvette d'Émile** : ruine (remplace la cabane cassée, à (60, −70) m) et version **réparée en café**, pièces recolorables comme le café (GDD §11.1 point 3).
- **Vieux télésiège d'Émile** : pylônes rouillés **à x ≈ −125**, dans le 2e couloir de remontée (DEC-051), câble, un siège qui pend (c'est ce siège que montre le plan 3 de l'ouverture) ; version « passé » intacte pour le prologue ; version réparée au chapitre 3 (alpha).
- **Refuge d'Émile** en ruine, plus haut sur la montagne (chapitre 8 ; silhouette lointaine facultative au chapitre 1).
- **Panneau** « STATION FERMÉE / STATION OUVERTE » (deux faces), **vieux panneaux de piste** (versions vieillies de `MET_Sign_Piste_Green/Blue/Red`), **lampadaires anciens** (variante de `MET_Decor_Lamp_A`).
- **Enveloppe d'Émile** (« Pour la station — É. ») et les **4 souvenirs** du §4.4 (icônes 2D ou petits modèles).
- **Effet de la Lueur bleue** (pulsation lente, sans flash) et **flocon à six branches** (carte et journal).
- 2D pour l'UI/UX : papier de la lettre, pages du journal, morceau de carte.
- Plus tard : grotte gelée, Grotte de Cristal, photo d'Émile avec l'homme en costume.

---

## 10. Questions ouvertes pour le créateur (classées par importance)

Q1 à Q6 sont tranchées (DEC-031, intégrées en v1.1).

1. **Q11 — Durée des chapitres 2 et 3** : avec le contenu de l'alpha, le GDD (§11.4, E5) prévoit ≈ 20 à 30 min chacun, au lieu des ≈ 2 h de l'audit. Accepter ces chapitres plus courts, ou ajouter des missions secondaires pour les allonger ? (v1.2 : le **début** du chapitre 2 est fixé à la fin du carnet, ≈ 12:41, DEC-052 ; sa durée reste ouverte.)
2. **Q12 — Titre de la cinématique 4** : l'audit l'appelle « Le réveil du vieux téléski » ; avec DEC-031 c'est un télésiège. Je propose « Le réveil du vieux télésiège ». D'accord ?
3. **Q7 — Chapitres 4 et 5 sans cinématique d'histoire** : les terminer avec les cinématiques de palier (« Nouvelle note du Guide des Neiges », « Cabane dans les arbres ») ?
4. **Q8 — Grotte gelée et Grotte de Cristal** : la grotte gelée est-elle l'entrée de la Grotte de Cristal (paroi de glace qui cède au chapitre 9) ?
5. **Q9 — La page « Six branches, six… »** : la compléter plus tard par « comme les six vallées du massif », ou la raccourcir ?
6. **Q10 — Noms** : l'inspecteur et le père de Victor ont-ils un nom ? Je peux en proposer.

---

## 11. Annexe : idées écartées (gardées pour mémoire)

- **Lettre de Darmont Resorts en épilogue du chapitre 1** (écartée par DEC-031 point 6 : Darmont n'apparaît qu'au chapitre 6). L'idée : au lendemain de la Lueur, une lettre à en-tête propose de racheter « votre station en ruine » ; Marcel : « Ils écrivent tous les ans. Je m'en sers pour allumer le poêle. » Réutilisable au chapitre 6 (par exemple, Marcel retrouve un paquet de vieilles lettres jamais ouvertes quand Victor arrive).
- **Le vieux téléski d'Émile réparé dès le chapitre 1** (écarté par DEC-031 point 1 : la vieille remontée est un télésiège, réparée au chapitre 3). *(v1.2 : la refonte fait bien remettre en route le téléski d'Émile pendant le Réveil ; le télésiège, lui, se répare aux chapitres 2 et 3, DEC-049.)*
- **Choix « vieille buvette ou café neuf »** (v1.1, étape e ; retiré par DEC-051 et DEC-052 : la buvette restaurée est le seul café et n'est pas dégageable).
- **Le « vieux refuge » réparé en café** (remplacé par la vieille buvette, DEC-031 point 4 : le refuge garde son rôle au chapitre 8).
- **Étapes d'histoire sans aucun argent au chapitre 1** (remplacé par les trouvailles d'Émile, DEC-031 point 2).
- **Réplique « Ce soir, ne regarde pas trop le sommet »** et **« Tu as dû voir la lune sur la glace »** (v1.0) : remplacées, car incohérentes avec la vérité de DEC-031 point 5 (Marcel veut que l'héritier voie la Lueur) et parce que Marcel esquive sans mentir.
