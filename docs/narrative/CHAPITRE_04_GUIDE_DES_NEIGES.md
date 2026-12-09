# Chapitre 4 — Le Guide des Neiges

Propriétaire : narrative-designer · Relecteur : Studio Director · Dernière mise à jour : 2026-12-08 · Statut : **v1.0 (généré ; document seulement, rien n'est codé ni vu en jeu)**
Cadre : `docs/NARRATIVE_BIBLE.md` v1.3 (§7 : le code doit se résoudre avec les seules couleurs des pistes), D13, D12, D11, `docs/design/PHASE4_ALPHA_SPEC.md` A5 (Guide des Neiges : inspecteur incognito au carnet rouge, visites toutes les 25 min ± 5, flocons de 1 à 5, primes du Guide), objectifs existants `GuideFlakes2`, `Welcome200Skiers`, `BuildSchool`, `OpenThirdSlope` (`Config/EconomyAlpha`), GDD §11.3. Règles communes : `CHAPITRES_02_07_RESUME.md` §2.

---

## 1. Résumé

**[Audit]** L'inspecteur du Guide des Neiges, ancien ami de Steve, remet une page du journal. Indice : une phrase codée avec les couleurs des pistes, que les joueurs malins peuvent déchiffrer avant le jeu. S'ouvre avec : « Réputation de départ ». Pas de cinématique d'histoire dans la liste de l'audit (question Q7).

**[Interprétation]** « Réputation de départ » = **la première note du Guide des Neiges** (la première visite de l'inspecteur est terminée, quel que soit le nombre de flocons). C'est aussi un palier de D12 (« Nouvelle note du Guide des Neiges »).

**[Ajout]**
- L'inspecteur se présente : **Augustin Vallier** (nom proposé, Q10, voir `CHAPITRES_02_07_RESUME.md` §6, point 10). Il attend que la station « ait retrouvé sa place » (2 flocons) pour remettre la page.
- **Le code des couleurs** : la page dit qu'une **boîte de Steve** s'ouvre avec quatre couleurs de pistes, « en comptant comme on apprend à skier ». Vert = 1, bleu = 2, rouge = 3, noir = 4. Les joueurs qui connaissent l'ordre des pistes trouvent tout de suite ; les autres ont des indices de plus en plus clairs, puis la solution. **Le mystère ne bloque jamais.**
- Dans la boîte : **l'autre moitié de la page « Le flocon »** du chapitre 1 (« Six branches, six… » → « …pierres ») : c'est la règle du chapitre 5. Cette réponse ferme la question Q9.
- Fin du chapitre : courte cinématique **sans voix** « La boîte de Steve » (≈ 30 s, sous-titres seulement), en plus des 10 cinématiques doublées (proposition pour Q7).

**Durée** : ≈ 30 à 60 min de jeu, rythmée par les visites du Guide (une toutes les 25 min environ). Les missions elles-mêmes durent 5 à 15 min ; entre deux, le joueur joue librement. Voir §8 (demande à l'économie).

**Argent** : la mission 4.2 reprend l'objectif existant `GuideFlakes2` et **la prime du Guide** pour 2 flocons (selon la règle d'économie). Les missions secondaires reprennent `BuildSchool` et `OpenThirdSlope` et leurs primes. Chaque mission se termine par une **trouvaille de Steve**. Aucune prime nouvelle.

---

## 2. Déroulé du chapitre

| Moment | Jeu | Histoire | Mission |
|---|---|---|---|
| 1re note du Guide terminée + chapitre 3 fini | Palier « Nouvelle note du Guide des Neiges » (8 s, D12) | Message d'une ligne « Chapitre 4 : Le Guide des Neiges » | 4.1 |
| 1 à 5 min plus tard | L'inspecteur attend sur la terrasse de la buvette | Il se présente | 4.1 → fin |
| jusqu'à 2 flocons | Visites du Guide (A5) | Conseils de Marcel par critère | 4.2 |
| 2 flocons atteints | Prime du Guide (existante) | L'inspecteur remet la page codée | 4.2 → fin ; 4.3 s'ouvre |
| code trouvé | — | **Cinématique « La boîte de Steve »** ; demi-page ; question | 4.3 → fin du chapitre |
| libre | École de ski ; 3e piste | Missions secondaires | 4.A1, 4.A2 |

---

## 3. Missions

### Mission 4.1 — « L'homme au carnet rouge »
- **Durée visée** : ≈ 5 min.
- **But** : rencontrer l'inspecteur du Guide des Neiges.
- **Déclencheur d'ouverture** : ouverture du chapitre 4.
- **Ce qui apparaît** : l'**inspecteur**, assis à une table de la terrasse de la vieille buvette, carnet rouge à la main (figurant **local**, vu par ce joueur seulement ; ce n'est **pas** l'inspecteur qui note, il ne change aucune note). Il reste là tant que le joueur ne lui a pas parlé.
- **Condition de réussite** : le joueur parle à l'inspecteur (proximité de 6 m + touche d'interaction ; le serveur vérifie la distance).
- **Prime** : aucune prime nouvelle. **Trouvaille de Steve** à la réussite.

**Ouverture**
> **Marcel** : Tu as vu le monsieur au carnet rouge, l'autre jour ? C'était l'inspecteur du Guide des Neiges.
> Il est revenu. Il t'attend à la buvette… Steve et lui étaient de vieux amis.

**L'inspecteur** (deux boîtes, la 2e après une touche)
> **L'inspecteur** : Bonjour. Vous devez être {joueur}, le petit-enfant de Steve. Vous avez son regard.
> Augustin Vallier, inspecteur du Guide des Neiges. Et autrefois, l'ami de votre grand-père.
>
> **L'inspecteur** : Steve m'a confié une page de son journal, il y a trente ans. « Pour celui qui rouvrira ma station », m'a-t-il dit.
> « Quand elle aura retrouvé sa place. » Deux flocons du Guide : voilà ce que j'appelle retrouver sa place. Je repasserai.

*Ton* : poli, précis, il **vouvoie** le joueur, humour discret (bible §4.2).

**Journal de quêtes**
- *Avant* : « Un monsieur au carnet rouge t'attend à la buvette. »
- *Après* : « Augustin Vallier, l'inspecteur du Guide des Neiges, était l'ami de Steve. Il garde une page de son journal, et il la donnera quand ta station aura 2 flocons du Guide. »

---

### Mission 4.2 — « Deux flocons »
- **Durée visée** : 5 à 15 min de jeu actif (le temps d'améliorer la station), plus l'attente d'une visite du Guide (voir §8).
- **But** : obtenir 2 flocons du Guide des Neiges.
- **Déclencheur d'ouverture** : mission 4.1 réussie.
- **Condition de réussite** : objectif existant `GuideFlakes2` réussi (si la station a déjà 2 flocons ou plus, la mission se coche tout de suite).
- **Prime** : **la prime du Guide** pour 2 flocons, selon la règle d'économie (versée une seule fois par le Guide). **Trouvaille de Steve** à la réussite.

**Conseils de Marcel** (un seul, au prochain moment calme après chaque visite du Guide, d'après le **critère le plus bas** de la note ; textes courts, aucun chiffre)
- Pistes : « L'inspecteur regarde la neige de près. Un petit coup de dameuse, cette nuit ? »
- Remontées : « Il n'aime pas les files d'attente. Améliore tes remontées ! »
- Accueil : « Il compte les sourires à la location. Soigne l'accueil ! »
- Restauration : « Un chocolat chaud, ça compte aussi pour le Guide. »
- Beauté : « Quelques sapins, un banc, des lanternes… Le Guide aime les jolies stations. »

**Réussite** (l'inspecteur revient à la buvette, puis parle quand le joueur s'approche ; s'il ne vient pas dans les 3 min, le dialogue passe sur la ligne du bas)
> **L'inspecteur** : Deux flocons. Steve serait fier. Voici sa page, comme promis.
> Je l'ai lue cent fois sans la comprendre. Peut-être que vous, vous y arriverez.

**La page de l'inspecteur** [Audit : page du journal, phrase codée ; Ajout : texte]. Écrite au crayon par Steve. Les quatre couleurs sont de **petits carrés de couleur**, dessinés comme sur les panneaux de piste :

> « Ma boîte dort au chaud, sous le poêle.
> Elle s'ouvre avec : ■ rouge ■ vert ■ noir ■ bleu.
> Compte comme on apprend à skier. »

**Journal de quêtes**
- *Avant* : « Pour retrouver sa place, ta station doit obtenir 2 flocons du Guide des Neiges. »
- *Après* : « Deux flocons ! L'inspecteur t'a remis une page de Steve, avec quatre couleurs de pistes. Lui ne l'a jamais comprise. »

---

### Mission 4.3 — « Le code des couleurs »
- **Durée visée** : 5 à 15 min.
- **But** : trouver la boîte de Steve et l'ouvrir.
- **Déclencheur d'ouverture** : mission 4.2 réussie.
- **La boîte** : une **boîte en fer à cadenas**, sous le poêle de la vieille buvette (le poêle est l'une des 3 plaques de la restauration de la buvette ; « au chaud, sous le poêle » = la buvette, le seul endroit de Steve qui a un poêle). Elle n'apparaît qu'au chapitre 4 (accessoire local).
- **Le cadenas** : **4 molettes**, chacune de 1 à 4. Manette : gauche / droite pour choisir la molette, haut / bas pour changer le chiffre, Croix pour essayer, Rond pour quitter. Clavier et tactile : mêmes gestes (flèches, touches à l'écran). Une seule ligne de texte : « Ma boîte s'ouvre avec : rouge, vert, noir, bleu. »
- **Solution** : **3 – 1 – 4 – 2** (rouge = 3, vert = 1, noir = 4, bleu = 2 : de la plus facile à la plus difficile, comme on apprend à skier).
- **Condition de réussite** : la bonne combinaison, vérifiée par le **serveur** (le client envoie 4 chiffres ; jamais la solution dans le client).
- **Erreur** : un petit « clic » et la molette revient ; **aucune pénalité**, aucune attente, aucun compteur d'échecs visible.
- **Prime** : aucune prime nouvelle. **Trouvaille de Steve** à la réussite.

**Aide, de plus en plus claire (le mystère ne bloque jamais)**
1. Après 2 essais faux, ou 3 min devant la page (au prochain moment calme) :
   > **Marcel** : Comment on apprend à skier ? D'abord la piste la plus facile… puis la suivante. Hum.
2. Après 6 min, une note de l'inspecteur apparaît dans le journal :
   > « Les débutants commencent par la verte. Vert = 1. — A. V. »
3. Dès l'aide 1, un bouton « **Voir la solution** » apparaît sous la page, dans le journal (il ne s'affiche jamais tout seul) : « Vert 1, bleu 2, rouge 3, noir 4 : la boîte s'ouvre avec 3 – 1 – 4 – 2. »

**Pourquoi ce code** : il se résout **avec les seules couleurs des pistes** (bible §7), sans avoir fait la mission secrète du chapitre 1 ; l'ordre vert, bleu, rouge, noir est l'ordre de difficulté des pistes (GDD §5), affiché dans le menu des pistes (demande à l'UI/UX, §8). Un joueur malin le trouve dès qu'il lit la page : c'est le « déchiffrer avant le jeu » de l'audit. Les joueurs peuvent en débattre sur Discord sans qu'un oubli ne bloque personne.

**Dans la boîte** : l'**autre moitié** de la page « Le flocon » (chapitre 1), qui se recolle dans le journal :
> « Le flocon garde le chemin. Six branches, six… **…pierres. Va de l'une à l'autre : chaque flocon montre la suivante.** »

Puis la cinématique « La boîte de Steve » (§5), la question et la fin du chapitre.

**Après la cinématique**
> **Marcel** : Six pierres… Ton grand-père aimait les jeux de piste. Hum.
> Il y en a une là-haut, au-dessus de la gare du haut. Les autres… cherche bien.

*(Si la pierre de Steve est déjà trouvée, 2e ligne : « Tu en as déjà trouvé une, au-dessus de la gare du haut. Les autres… cherche bien. ») Marcel ne ment pas : il ne dit pas tout.*

**« Et toi, qu'en penses-tu ? »**
> **Pourquoi Steve a-t-il arraché des pages de son journal ?**
> - Pour protéger un secret
> - Pour que je fasse le chemin moi-même
> - Parce que quelqu'un d'autre les cherchait
> - Je ne sais pas encore…

*(Remplace la question proposée par la bible v1.2, « Qu'as-tu lu dans les couleurs des pistes ? », qui n'a plus de sens une fois le code résolu.)* Réponse rappelée au chapitre 9.

**Fin du chapitre** : « Fin du chapitre 4 — Le Guide des Neiges. »

**Journal de quêtes**
- *Avant* : « Une boîte de Steve dort “au chaud, sous le poêle”. Elle s'ouvre avec quatre couleurs de pistes. »
- *Après* : « Rouge, vert, noir, bleu : 3, 1, 4, 2. La boîte s'est ouverte. Dedans, l'autre moitié de la page du flocon : six branches, six pierres. Chaque flocon montre la suivante. »

---

### Mission secondaire 4.A1 — « Les enfants du village » (facultative)
- **Durée** : 5 à 15 min.
- **Déclencheur** : chapitre 4 ouvert **et** l'école de ski débloquée (contenu V1 ; objectif `Welcome200Skiers` aujourd'hui).
- **Condition** : objectif existant `BuildSchool` réussi.
- **Prime** : celle de `BuildSchool`, selon la règle d'économie. **Trouvaille de Steve**.
> **Léa** : Les enfants du village voudraient apprendre à skier. Mamie Jo dit que Steve leur donnait des cours !
> (Si Léa n'est pas embauchée : **Marcel** : Du temps de Steve, les enfants du village apprenaient ici. Une école de ski, ce serait bien.)
Réussite :
> **Marcel** : Une école de ski ! Ton grand-père aurait enfilé son bonnet de moniteur.

**Journal** — *Avant* : « Les enfants du village veulent apprendre à skier. » · *Après* : « L'école de ski est ouverte. Les petits skieurs du village sont revenus. »

### Mission secondaire 4.A2 — « La piste du haut » (facultative)
- **Durée** : 5 à 15 min.
- **Déclencheur** : chapitre 4 ouvert **et** la 3e piste débloquée (contenu V1 ; elle part de la gare du haut du télésiège, DEC-051).
- **Condition** : objectif existant `OpenThirdSlope` réussi.
- **Prime** : celle de `OpenThirdSlope`, selon la règle d'économie. **Trouvaille de Steve**.
- Même habillage que la mission 3.A (Marcel rend à la piste un nom de Steve d'après sa couleur).

---

## 4. Indices et théories

| Élément | Ce que le joueur voit | Vérité |
|---|---|---|
| L'inspecteur | Ami de Steve, garde une page | Steve lui a confié une page, pas le secret (bible §4.2) |
| « Quand elle aura retrouvé sa place » | Condition de l'inspecteur | Steve voulait que la page arrive à quelqu'un qui aime vraiment la station |
| Six pierres | Règle du chapitre 5 | Le chemin du flocon (chapitre 5) |
| Pages arrachées | Steve les a confiées à des amis | Pour que personne ne remonte le chemin trop vite (bible §4.2) |

**Faux suspect (Marcel)** : il connaît l'emplacement d'une pierre et « cherche bien » sans en dire plus. Il ne ment jamais.

---

## 5. Cinématique de fin : « La boîte de Steve » (courte, sans voix) [Ajout, Q7]

**Pourquoi** : D13 veut une cinématique à la fin de **chaque** chapitre ; l'audit n'en donne pas au chapitre 4 (Q7). Proposition : une scène courte de **≈ 30 s**, **sans voix** (sous-titres seulement : elle ne compte pas dans les 10 cinématiques doublées et n'ajoute aucun fichier audio de voix), dans le style de l'ouverture.
**Durée** : complète ≈ **30 s** ; courte ≈ **8 s**.

| N° | Durée | Caméra | Ce qu'on voit | Son | Texte à l'écran (FR) | Anglais (référence) |
|---|---|---|---|---|---|---|
| B1 | 5 | Très gros plan fixe sur le cadenas | Les molettes tournent une à une : **3, 1, 4, 2**, chacune avec un éclat de sa couleur (rouge, vert, noir, bleu) | « Clic » par molette, puis un « clac » plus grave | — | — |
| B2 | 5 | Plan rapproché, légère plongée | Le couvercle s'ouvre ; une demi-page pliée se soulève dans l'air chaud du poêle (**Ralenti** court) | Souffle du poêle, papier | — | — |
| B3 | 8 | Insert du journal | Les deux moitiés de la page se rejoignent ; la phrase se complète mot à mot | Note douce, crayon | « Six branches, six pierres. Chaque flocon montre la suivante. » | "Six branches, six stones. Each snowflake points to the next." |
| B4 | 8 | Sortie de la buvette, la caméra remonte la vallée près du relief et regarde la montagne | La vraie station au soleil couchant ; très haut, au-dessus de la gare du haut, un petit éclat de lumière **dorée** sur une pierre (si la pierre de Steve est découverte ; sinon, seulement la montagne) | La musique monte doucement | — | — |
| B5 | 4 | Retour derrière le personnage | — | Accord final | « Fin du chapitre 4 — Le Guide des Neiges » | "End of Chapter 4 — The Snow Guide" |

**Version courte (≈ 8 s)** : B1 (3 s) → B3 (3 s) → B5 (2 s).
**Mouvements réduits** : B4 en plan fixe sur la montagne ; pas de ralenti en B2.
**Désactivée** : la demi-page se recolle dans le journal (insert fixe), puis Marcel. Résumé : « Rouge, vert, noir, bleu : la boîte de Steve s'est ouverte. L'autre moitié de la page disait : six branches, six pierres. »
**Lumière** : celle du moment, sauf B4 (coucher de soleil **local**, rendu à la fin).

**Palier D12 « Nouvelle note du Guide des Neiges »** (8 s, qui ouvre le chapitre) : propositions de textes, si l'UI/UX ou le Lead le souhaitent : titre « Le Guide des Neiges t'a noté ! » / "The Snow Guide has rated you!" ; sous-titre « {n} flocon(s) » / "{n} snowflake(s)". La plaque à l'entrée de la station s'allume avec ses flocons.

---

## 6. Trouvailles de Steve du chapitre 4

| Mission | Lieu | Texte de lieu |
|---|---|---|
| 4.1 | L'inspecteur la sort de son carnet rouge | « L'inspecteur l'avait glissée dans son carnet rouge. » |
| 4.2 | Sous la plaque du Guide, à l'entrée | « Elle était cachée derrière la plaque du Guide des Neiges. » |
| 4.3 | Au fond de la boîte de Steve | « Elle était au fond de la boîte de Steve, sous la demi-page. » |
| 4.A1 | Dans le casier du moniteur de l'école | « Elle t'attendait dans un vieux casier de moniteur. » |
| 4.A2 | Sous le panneau de départ de la piste du haut | « Elle était coincée sous le panneau de départ. » |

---

## 7. Secrets à ne pas montrer

- Le mot « **grotte** », le mot « **cristal** » ; la destination du chemin du flocon.
- L'inspecteur **ne connaît pas** le secret (bible §4.2) : il ne fait jamais d'allusion à la Lueur, à Darmont ni à la fermeture.
- Darmont : absent (DEC-031).
- La **solution du code** n'est jamais dans le client (vérification serveur) ; noms neutres `Ch04_Box`, `Ch04_Lock`.

---

## 8. Demandes aux autres agents (via le Studio Director)

**Game & Economy**
- **Durée de la mission 4.2** : une visite du Guide arrive toutes les 25 min ± 5 (A5). Pour garder la mission dans 5 à 15 min, je propose : **quand la mission 4.2 est active, la prochaine visite du Guide arrive dans les 5 à 10 min** (changement de calendrier seulement, aucune somme, aucune note changée). À valider ou à remplacer par une autre règle.
- Le Guide des Neiges fait-il bien partie de la V1 (`CONTENU_V1.md`) ? L'hôtel en dépend déjà (3 flocons, `EconomyAlpha`), et tout ce chapitre aussi.

**Lead Luau** : ouverture du chapitre à la fin de la 1re visite notée du Guide (+ chapitre 3 fini) ; figurant local de l'inspecteur à la buvette (4.1, 4.2) ; objectif `GuideFlakes2` comme condition de 4.2 ; boîte et cadenas (4.3) : Remote d'essai `StoryLockTry` (4 entiers de 1 à 4, débit 2 / 0,5, vérifiée par le serveur, aucune récompense en argent hors trouvaille), indices au temps et au nombre d'essais (compteur en mémoire de session) ; cinématique `EmileBox` (genre `Story`, sans voix) ; demi-page = page de journal `FlakeHalf`.

**UI/UX** : écran du cadenas (4 molettes, manette d'abord, lisible à la télé, couleurs **et** formes pour le daltonisme : carré vert, carré bleu, losange rouge, losange noir comme sur les panneaux, si la charte le permet) ; bouton « Voir la solution » dans le journal ; **légende des 4 couleurs dans l'ordre de difficulté** (vert, bleu, rouge, noir) visible dans le menu des pistes (condition du code, bible §7) ; textes `Story.Ch04.*`, `Story.Inspector.*`, `Story.Ch04.Lock.*`, `Story.Ch04.Hints[1..3]`, `Story.Ch04.Solution`, `Story.Marcel.GuideTips.*` ; textes du palier « Nouvelle note » (§5).

**Art** : l'inspecteur (soixante-dix ans, manteau long, écharpe grise, **carnet rouge**, lunettes rondes) ; boîte en fer à cadenas à 4 molettes ; page de l'inspecteur et demi-page « Le flocon » (2D).
