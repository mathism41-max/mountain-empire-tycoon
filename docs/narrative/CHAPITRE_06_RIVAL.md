# Chapitre 6 — Le rival

Propriétaire : narrative-designer · Relecteur : Studio Director · Dernière mise à jour : 2026-12-08 · Statut : **v1.0 (généré ; document seulement, rien n'est codé ni vu en jeu)**
Cadre : `docs/NARRATIVE_BIBLE.md` v1.3, D13, D12, D11 (l'argent vient des clients), D1 (les vallées voisines appartiennent à d'autres joueurs), **DEC-031** (Darmont n'apparaît qu'ici), DEC-050 (aucune marque réelle ; « Darmont Resorts » est une entreprise inventée), `docs/design/PHASE4_ALPHA_SPEC.md` A2 (hôtel), `docs/design/ARBRE_COMPETENCES_XP.md` (la Fête ×2), objectif existant `BuildHotel`. Règles communes : `CHAPITRES_02_07_RESUME.md` §2. Idée reprise de l'annexe du chapitre 1 (§11) : le paquet de vieilles lettres de Darmont Resorts.

---

## 1. Résumé

**[Audit]** Victor Darmont fait une offre de rachat, puis ouvre une station concurrente en face ; il faut le battre en réputation, en clients et en événements. Indice : l'homme en costume de la photo est le **père de Victor**. S'ouvre avec : l'hôtel. Cinématique : n° 5 « L'arrivée de Darmont » (hélicoptère sur le plateau, Victor lunettes noires ; le soir, les lumières de sa station s'allument en face).

**[Interprétation, Q-E]** La cinématique n° 5 raconte le **début** de la rivalité (l'offre, puis la station d'en face). Je la place donc **au début** du chapitre (comme le prologue ouvre le chapitre 1), et non à la fin comme le disait la bible v1.2 §6.2. Le chapitre se termine par une courte cinématique **sans voix**, « La montre », qui montre la révélation de l'audit (la montre de Victor est celle de la photo).

**[Ajout]**
- Avant l'hélicoptère, Marcel ressort **trente ans de lettres** de Darmont Resorts, jamais ouvertes. La 3e grande question de l'histoire apparaît dans le journal : « Pourquoi une grande entreprise veut-elle racheter une station en ruine ? »
- **Le défi Darmont** : trois manches (réputation, clients, fête), chacune contre un **chiffre affiché** par Victor sur une grande affiche. **Darmont ne prend jamais rien au joueur** : aucun client volé, aucune perte, aucune défaite définitive ; on retente tout de suite (Q-C).
- Victor est un **adversaire sportif**, jamais cruel (bible §4.2).

**Durée** : ≈ 45 min à 1 h 15 (trois manches de 5 à 15 min, entre lesquelles le joueur joue librement).

**Argent** : la mission 6.1 suit l'objectif existant `BuildHotel` (sa prime, selon la règle d'économie, est versée par le système d'objectifs au moment où l'hôtel ouvre le chapitre). Chaque mission se termine par une **trouvaille de Steve**. Une éventuelle **prime de victoire** par manche n'est **pas** fixée ici : c'est une proposition au game-economy-designer (§8).

---

## 2. Déroulé du chapitre

| Moment | Jeu | Histoire | Mission |
|---|---|---|---|
| hôtel construit + chapitre 5 fini | Palier D12 « Premier hôtel » (8 s) | Message d'une ligne « Chapitre 6 : Le rival » | 6.1 |
| ≈ 2 à 5 min plus tard | — | Les lettres jamais ouvertes ; **cinématique n° 5 « L'arrivée de Darmont »** ; réponse du joueur | 6.1 → fin |
| libre | Jeu normal | L'affiche de Darmont ; trois manches | 6.2 |
| 3 manches gagnées | — | Victor vient en personne ; **cinématique « La montre »** ; question | 6.3 → fin du chapitre |
| une nuit, depuis un point haut | — | Observer la station d'en face | 6.S |

---

## 3. La station d'en face [Ajout ; à régler par le Lead et l'Art]

- **Où** : « en face » = **sur l'horizon**, de l'autre côté du village, au-delà du bord de la carte, dans le décor lointain (`Config/DistantView`). **Jamais dans une vallée voisine** : elles appartiennent à d'autres joueurs (D1) ou montrent le décor abandonné.
- **Ce qu'on voit** : de jour, une silhouette de grands bâtiments modernes au loin ; **le soir et la nuit**, une rangée de lumières dorées. Les lumières ne s'allument **que pour les joueurs dont le chapitre 6 est ouvert** (effet local, comme la Lueur).
- **Aucun nom affiché dans le monde**, aucune enseigne lisible de loin. Le nom « Darmont Resorts » n'apparaît que dans les dialogues, sur les lettres et sur l'affiche (entreprise inventée, aucun lien avec une vraie marque).
- **Contrainte de rendu** (bible §10.4) : au-delà de ≈ 700 studs en qualité basse, rien n'est dessiné. Les lumières doivent rester visibles comme la Lueur (même solution technique, demande au Lead).

---

## 4. Missions

### Mission 6.1 — « L'offre »
- **Durée visée** : ≈ 5 à 8 min.
- **But** : découvrir qui veut racheter la station, et lui répondre.
- **Déclencheur d'ouverture** : ouverture du chapitre 6 (hôtel construit, objectif `BuildHotel`, et chapitre 5 fini).
- **Condition de réussite** : dialogue des lettres affiché ou passé ; cinématique n° 5 jouée, passée ou désactivée ; **réponse à Victor** choisie (les deux réponses refusent, seul le ton change).
- **Prime** : aucune prime nouvelle (la prime de `BuildHotel` est déjà versée par le système d'objectifs). **Trouvaille de Steve** à la réussite.

**Étape a — Les lettres** (au premier moment calme après l'ouverture du chapitre)
> **Marcel** : Un hôtel ! Maintenant, ta station se voit de loin. Hum… trop loin, peut-être.
> Regarde ce que j'ai retrouvé sous le guichet : des lettres de Darmont Resorts. Une par an, depuis trente ans.
>
> **Marcel** : Ils veulent racheter la station. Je ne les ai jamais ouvertes : je m'en sers pour allumer le poêle.
> Une station en ruine, pendant trente ans… Pourquoi s'y intéresser autant ? Hum.

Le journal affiche la **3e grande question** (jusqu'ici « ??? ») : « Pourquoi une grande entreprise veut-elle racheter une station en ruine ? »

**Étape b — Cinématique n° 5 « L'arrivée de Darmont »** (§5), au prochain moment calme, au moins 60 s après le palier de l'hôtel.

**Étape c — La réponse** (juste après la cinématique, boîte avec deux choix ; le joueur reste silencieux, le choix s'affiche comme une action)
> **Victor** : Alors ? Votre prix sera le mien.
> - *Secouer la tête* : « Cette station n'est pas à vendre. »
> - *Sourire* : « Merci… mais non merci. »

Réponse de Victor (même texte dans les deux cas, en ajoutant « Poli, en plus. » après le 2e choix) :
> **Victor** : Pas à vendre ? Charmant. Tout le monde dit ça… au début.
> Alors on se reverra. En face.

Puis, à la nuit suivante (ou tout de suite si c'est déjà la nuit) : les lumières de la station d'en face s'allument (§3), et :
> **Marcel** : Tu as vu, là-bas, sur l'horizon ? Il a construit sa station juste en face. Hum.
> Ne t'en fais pas. Une station, ce n'est pas du béton : ce sont des gens contents.

**Journal de quêtes**
- *Avant* : « Ton hôtel attire du monde… et pas seulement des skieurs. »
- *Après* : « Victor Darmont, le patron de Darmont Resorts, est arrivé en hélicoptère pour racheter ta station. Tu as refusé. Le soir même, les lumières de sa station se sont allumées, en face, sur l'horizon. »

---

### Mission 6.2 — « Le défi Darmont » (trois manches)
- **Durée visée** : 5 à 15 min **par manche** ; entre deux manches, le joueur joue librement.
- **But** : montrer que la station de Steve est la meilleure de la vallée.
- **Déclencheur d'ouverture** : mission 6.1 réussie. Une **grande affiche** de Darmont Resorts apparaît (local) : près de la porte du village si le village est ouvert, sinon à l'entrée des visiteurs de la station. Elle affiche **le chiffre de Darmont** pour la manche en cours.
- **Ordre** : les trois manches s'ouvrent une par une (la suivante quand la précédente est gagnée).
- **Le chiffre de Darmont** : fixé par le **serveur** au début de chaque manche, d'après la station **du joueur** (règle et valeurs : game-economy-designer, §8), pour qu'il soit **toujours battable** en jouant normalement, sans farmer. Il ne monte jamais pendant une manche.
- **Si le joueur ne gagne pas** : rien ne se passe ; Victor change seulement une phrase sur l'affiche, et la manche recommence tout de suite. **Aucun client volé, aucune perte d'argent, de réputation ou de note.** La station d'en face est un décor.
- **Prime** : **trouvaille de Steve** à chaque manche gagnée (trois missions, donc trois trouvailles). Prime de victoire : proposition à l'économie (§8), rien de fixé.

| Manche | Objectif affiché (une ligne) | Condition (état lu par le serveur) | Victor sur l'affiche (avant → après) |
|---|---|---|---|
| **1. La réputation** | « Dépasse la réputation de Darmont Resorts : {cible} » | La réputation de la station atteint la cible (valeur de réputation existante) | « Darmont Resorts : la station la plus aimée de la vallée. » → « Hum. Coup de chance. » |
| **2. Les clients** | « Accueille plus de clients que Darmont en 10 minutes : {cible} » | Clients accueillis pendant une fenêtre de 10 min (compteur existant `skiersWelcomed`) ≥ cible ; la fenêtre démarre quand le joueur appuie sur « Commencer » dans le journal, ou toute seule au prochain moment calme | « 10 minutes, {cible} clients. Qui dit mieux ? » → « Charmant. Vraiment charmant. » |
| **3. La fête** | « Fais une plus belle fête que Darmont : {cible} clients pendant ta Fête » | Une Fête (système existant, ×2) lancée par le joueur, avec au moins {cible} clients accueillis pendant sa durée | « Ce soir, gala chez Darmont ! » → « … Je reviendrai. En personne. » |

**Répliques** (au prochain moment calme après chaque manche gagnée)
- Manche 1 : **Marcel** : « Ta station est plus aimée que la sienne ! Les gens d'ici ne se trompent pas. »
- Manche 2 : **Léa** (ou Marcel) : « Le guichet n'a jamais vu autant de monde ! Il paraît que chez Darmont, ils attendent encore. »
- Manche 3 : **Marcel** : « Quelle fête ! Steve aurait dansé. Hum… moi aussi, un peu. »

**Si le joueur n'a pas de Fête en stock pour la manche 3** : Marcel le dit une fois (« Une Fête, ça se garde pour les grands soirs. Le cadeau du jour en donne parfois. ») ; la manche attend, sans pression. *(À vérifier par l'économie : un joueur doit pouvoir obtenir une Fête en jouant, sans Robux, dans un délai raisonnable.)*

**Journal de quêtes**
- *Avant* : « Darmont a affiché ses chiffres sur une grande affiche. Montre-lui ce que vaut la station de Steve : la réputation, les clients, la fête. »
- *Après* : « Trois manches, trois victoires ! La station de Steve est plus aimée, plus fréquentée et plus joyeuse que celle de Darmont. Victor a annoncé qu'il viendrait en personne. »

---

### Mission 6.3 — « La montre »
- **Durée visée** : ≈ 3 à 5 min.
- **But** : recevoir la visite de Victor… et comprendre qui il est.
- **Déclencheur d'ouverture** : mission 6.2 réussie. Victor attend **devant l'affiche** (figurant local, lunettes noires, long manteau).
- **Condition de réussite** : parler à Victor (proximité 6 m) ; cinématique « La montre » jouée, passée ou désactivée ; dialogue de Marcel affiché ou passé. Question facultative.
- **Prime** : aucune prime nouvelle. **Trouvaille de Steve** à la réussite.

**Victor** (avant la cinématique)
> **Victor** : Bravo. Vraiment. Vous ressemblez à votre grand-père : têtu comme une montagne.
> Mon père le connaissait bien, vous savez. Il venait ici, autrefois.

Puis la cinématique « La montre » (§6).

**Victor** (après la cinématique)
> **Victor** : Mon père disait que le sommet de cette montagne valait plus que toutes mes stations réunies.
> Je n'ai jamais compris pourquoi. Mais je compte bien le découvrir. Bonne soirée, {joueur}.

**Texte à l'écran** (bannière, 4 s) : La montre de Victor… c'est la même que sur la photo de Steve !

**Marcel** (au prochain moment calme)
> **Marcel** : Le père de Victor… Hum. Oui. Il est venu ici, la veille de la fermeture.
> Il y a des choses que ton grand-père voulait te dire lui-même. Continue de suivre son chemin.

*Marcel ne ment pas : il confirme ce que le joueur a compris, et ne dit pas pourquoi Steve a fermé (chapitre 9).*

**Révélation** : le journal remplace « l'homme en costume » par « **le père de Victor Darmont** » sous la photo. La 3e grande question reçoit une **réponse partielle** : « Le père de Victor voulait quelque chose, au sommet. » (réponse complète au chapitre 9). Rappel de la théorie du chapitre 3 : « Au chapitre 3, tu pensais que l'homme de la photo était… ».

**« Et toi, qu'en penses-tu ? »**
> **Que voulait vraiment le père de Victor ?**
> - La station de Steve
> - Quelque chose de caché au sommet
> - La Lueur bleue
> - Je ne sais pas encore…

Réponse rappelée au chapitre 9.

**Fin du chapitre** : « Fin du chapitre 6 — Le rival. »

**Journal** — *Avant* : « Victor Darmont est venu en personne. » · *Après* : « Victor a sorti une montre de gousset : la même que celle de l'homme de la photo. L'homme en costume était son père. Il voulait quelque chose, au sommet. Et Victor compte bien découvrir quoi. »

---

### Mission secrète 6.S — « Les lumières d'en face » (facultative)
- **Durée** : 5 à 10 min.
- **Déclencheur** : mission 6.1 réussie ; la nuit.
- **Condition** : être, **de nuit**, sur un point haut de sa vallée qui regarde l'horizon (gare du haut, cabane dans les arbres, belvédère du grand chalet s'il existe), et y rester 10 s (lu par le serveur : position et heure du jour).
- **Ce qu'on voit** (local) : une **petite lumière** part de la station d'en face, glisse vers le massif, et disparaît derrière une crête. Un bourdonnement très lointain.
- **Prime** : aucune prime nouvelle. **Trouvaille de Steve**.
> **Texte à l'écran** : Une motoneige quitte la station d'en face… vers le sommet. Comme les traces du rocher fendu.

**Journal** — *Après* : « De nuit, une motoneige est partie de la station de Darmont vers le sommet. Les traces du rocher fendu, c'était donc lui. »

*Rappel de la théorie du chapitre 5* (« Qui d'autre cherche le chemin du flocon ? ») dans le journal.

---

## 5. Cinématique n° 5 : « L'arrivée de Darmont » (ouvre le chapitre)

**[Audit]** Hélicoptère sur le plateau, Victor Darmont lunettes noires ; le soir, les lumières de sa station s'allument en face.
**Durée** : complète ≈ **45 s** ; courte ≈ **14 s**. **Doublée en anglais** (un fichier : répliques de Victor + rotor + musique).
**Plateau** : une zone plate et dégagée du **front de neige**, près de l'hôtel (aucun bâtiment ni plaque dessous ; le Lead choisit le point). L'hélicoptère est un **accessoire local** : noir, une bande dorée, un **monogramme « D » doré** inventé (aucune vraie marque, DEC-050).
Contraintes : caméra près du sol (≤ 40 studs ici), aucun plan vu du ciel ; l'hélicoptère part vers le haut **hors du cadre** (on garde la caméra au sol et on regarde monter). La station continue de tourner ; les vrais clients ne sont pas ralentis.

| N° | Durée | Caméra | Ce qu'on voit | Son | Réplique / texte (FR) | Anglais (référence) |
|---|---|---|---|---|---|---|
| D1 | 4 | Plan large sur la vraie station de jour ; les clients lèvent la tête | Ombre qui passe sur la neige | « Tchop-tchop » du rotor qui grossit | — | — |
| D2 | 6 | Plan bas devant le plateau | L'hélicoptère se pose ; **rafale de neige** soulevée (≤ 70 %) | Rotor fort, puis qui ralentit | — | — |
| D3 | 5 | Plan bas sur la porte | La porte s'ouvre ; une chaussure brillante se pose dans la neige (**Ralenti** court, retour de temps) ; Victor descend, lunettes noires, long manteau | « Crounch » de neige, rotor qui s'arrête | — | — |
| D4 | 9 | Plan moyen, Victor face à la caméra (le personnage du joueur de dos, au premier plan) | Victor enlève un gant, sourit | Musique légère, un peu moqueuse | Victor : « Victor Darmont. Darmont Resorts. » / « Jolie petite station. Je l'achète. Votre prix sera le mien. » | Victor: "Victor Darmont. Darmont Resorts." / "Charming little resort. I'll buy it. Name your price." |
| D5 | 5 | Contrechamp : le personnage, Marcel à côté de lui (bras croisés, si son modèle existe) | Victor attend la réponse ; il remet ses lunettes | Claquement de doigts de Victor | — | — |
| D6 | 4 | Carte de texte | — | Vent | « Le soir même… » | "That same evening…" |
| D7 | 8 | Plan large, depuis le front de neige, regard vers l'horizon (au-delà du village) | Crépuscule **local** ; sur l'horizon, les **lumières dorées** de la station d'en face s'allument **une à une** | Une note grave par groupe de lumières | — | — |
| D8 | 4 | Retour derrière le personnage | — | Accord | « Chapitre 6 — Le rival » | "Chapter 6 — The Rival" |

*La réponse du joueur n'est **pas** dans la cinématique* : elle vient juste après (étape c), pour que le joueur la choisisse. La cinématique montre seulement Victor qui attend.
*Jeu d'acteur (Victor, D4)* : sûr de lui, charmeur, rapide ; un sourire constant ; jamais méchant. « Votre prix sera le mien » dit comme une évidence.

**Version courte (≈ 14 s)** : D2 (3 s) → D4 (6 s, les deux répliques) → D7 (3 s) → D8 (2 s).
**Mouvements réduits** : plans fixes ; pas de ralenti en D3 ; rafale à 40 %.
**Désactivée** : pas de caméra ; bannière « Un hélicoptère s'est posé : Victor Darmont veut racheter ta station. » ; les répliques de Victor en boîte de dialogue ; puis l'étape c. Les lumières d'en face s'allument à la nuit. Résumé : « Victor Darmont, le patron de Darmont Resorts, est arrivé en hélicoptère pour racheter ta station. Le soir même, les lumières de sa station se sont allumées, en face. »

---

## 6. Cinématique de fin : « La montre » (courte, sans voix) [Ajout, Q7 et Q-E]

**Durée** : complète ≈ **30 s** ; courte ≈ **8 s**. **Sans voix** (les répliques de Victor sont dans les boîtes de dialogue autour de la scène).

| N° | Durée | Caméra | Ce qu'on voit | Son | Texte (FR) | Anglais (référence) |
|---|---|---|---|---|---|---|
| W1 | 6 | Plan rapproché sur Victor, devant l'affiche | Il sort de sa poche une **montre de gousset** au couvercle gravé d'un aigle ; il l'ouvre | Cliquetis de chaîne, « clic » du couvercle | — | — |
| W2 | 4 | Très gros plan sur la chaîne qui brille (**Ralenti**) | — | Tic-tac | — | — |
| W3 | 8 | **Fondu enchaîné** vers l'insert de la photo du chapitre 3 (style flash-back) : la même chaîne brille sur le gilet de l'homme au chapeau ; les deux images se superposent une seconde | — | Tic-tac, une note | « La même montre… » | "The same watch…" |
| W4 | 7 | Retour sur Victor, de profil | Il referme la montre et lève les yeux vers la montagne (le sommet reste **hors champ**, on voit seulement son regard) | Vent | — | — |
| W5 | 5 | Retour derrière le personnage ; Victor s'éloigne vers l'hélicoptère | — | Rotor lointain, accord | « Fin du chapitre 6 — Le rival » | "End of Chapter 6 — The Rival" |

**Version courte (≈ 8 s)** : W1 (2 s) → W3 (4 s) → W5 (2 s).
**Mouvements réduits** : pas de ralenti ; fondu plus long entre W2 et W3.
**Désactivée** : insert fixe des deux montres côte à côte (photo et Victor), avec « La même montre… » ; puis Victor et Marcel. Résumé : « Victor a ouvert sa montre de gousset. La même chaîne brillait sur la photo de Steve : l'homme en costume était son père. »

---

## 7. Trouvailles de Steve du chapitre 6

| Mission | Lieu | Texte de lieu |
|---|---|---|
| 6.1 | Dans le paquet de lettres de Darmont | « Elle était cachée au milieu des lettres de Darmont. Steve, lui, l'avait écrite à la main. » |
| 6.2 (manche 1) | Sous le paillasson de l'hôtel | « Elle t'attendait sous le paillasson de l'hôtel. » |
| 6.2 (manche 2) | Dans le tiroir-caisse du guichet | « Elle était au fond du tiroir-caisse. » |
| 6.2 (manche 3) | Accrochée à une guirlande de la Fête | « Elle pendait à une guirlande de la Fête. » |
| 6.3 | Tombée de l'affiche de Darmont quand Victor est parti | « Elle était coincée derrière l'affiche de Darmont. » |
| 6.S | Dans la neige du point haut | « Elle était plantée dans la neige, face à l'horizon. » |

*Remarque* : 6.2 compte **trois** missions (une par manche), donc trois tirages, dans la règle normale (jamais deux missions de suite sans argent).

---

## 8. Demandes aux autres agents (via le Studio Director)

**Game & Economy** (aucune valeur fixée ici)
- **Cibles des trois manches** : règle à écrire pour qu'elles soient battables en jouant normalement, sans farmer, à partir de la station **du joueur** (proposition de principe : un peu au-dessus de sa moyenne récente, jamais au-dessus de ce que sa station peut faire). Réputation : valeur ; clients : sur 10 min ; Fête : clients pendant une Fête.
- **Prime de victoire** par manche : oui ou non ? Si oui, montant selon D11 et la marge des primes. Par défaut : **aucune**, seulement les trouvailles de Steve.
- **Accès à une Fête** pour la manche 3 sans Robux (cadeau du jour, arbre « Événements et Fête ») : délai attendu au moment du chapitre 6.

**Lead Luau** : ouverture du chapitre à « hôtel construit + chapitre 5 fini » ; 3e grande question démasquée (journal) ; cinématique `DarmontArrives` (doublée) et `TheWatch` (sans voix) ; accessoires locaux : hélicoptère, Victor (figurant), affiche (texte variable), lumières de la station d'en face sur l'horizon (local, nuit, chapitre ≥ 6, visibles de loin comme la Lueur) ; manches de 6.2 (état serveur : cible fixée au début, fenêtre de 10 min, Fête lancée et clients comptés) ; point haut de 6.S (zones et heure) ; réponse de 6.1 gardée (1 bit, pour un rappel futur).

**UI/UX** : boîte de dialogue **à deux choix** (6.1 c), lisible à la manette ; affiche de Darmont (texte dans le monde, chiffre de la manche) ; ligne d'objectif des manches (une seule ligne, DEC-020) ; bouton « Commencer » de la manche 2 dans le journal ; révélation dans le journal (légende de la photo qui change, réponse partielle à la 3e question) ; textes `Story.Ch06.*`, `Story.Victor.*`, `Story.Ch06.Rounds[1..3].*`, `Story.Ch06.Poster.*` ; `Cinematic.DarmontArrives.*` et `Cinematic.TheWatch.*` FR et EN.

**Art** : **Victor Darmont** (quarante ans, lunettes noires, long manteau sombre, écharpe claire, gants de cuir ; sourire) ; montre de gousset à couvercle gravé d'un aigle (et la même chaîne sur la photo du chapitre 3) ; hélicoptère noir à bande dorée et monogramme « D » inventé ; affiche (panneau sur pieds) ; silhouette et lumières de la station d'en face pour l'horizon.
