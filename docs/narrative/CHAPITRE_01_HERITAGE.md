# Chapitre 1 — L'héritage (tutoriel)

Propriétaire : narrative-designer · Dernière mise à jour : 2026-12-06 · Statut : **v1.0 (généré, à valider par le créateur)**
Cadre : `docs/NARRATIVE_BIBLE.md` (même légende **[Audit]** / **[Ajout]** / **[Interprétation]**), D13 (DEC-028), D12 (DEC-015), D11, GDD v1.3 §5 et §10.5 (objectifs et primes), §10.7 (marge des primes), DEC-018 (pose en quelques pressions), DEC-020 (satisfaction).
Ce qui existe déjà en jeu (lu, non modifié) : objectifs `Config/Economy.Objectives` (13), guide de pose `Utilities/GuideRules` (étapes jusqu'à l'ouverture), cinématiques `ArrivalFirst` (33 s) et `ArrivalReturn` (`Config/Cinematics`, `CinematicController`), décor `Dressing_Abandoned` (`tools/studio/BuildMountain.luau`), kit importé (73 modèles, `docs/reports/import-kit-phase3-2026-12-06.md`).

---

## 1. Résumé

**[Audit]** Arrivée dans la brume, Marcel accueille le joueur, première piste rouverte (tutoriel) ; le soir, une lueur bleue clignote au sommet. Indice : premier morceau de carte, avec un symbole en forme de flocon à six branches. S'ouvre au début du jeu. Cinématiques : « Prologue : la nuit de la fermeture » et « La première Lueur ».

**[Ajout]** Le chapitre **habille la prise en main existante sans la changer** : les objectifs 1 à 6 du GDD (piste, ouverture, location, café, 1 étoile, téléski niv. 2), avec **leurs primes actuelles** (5, 10, 15, 30, 40, 40 €), deviennent les étapes de deux missions racontées par Marcel et par le journal d'Émile. Une troisième mission, courte et sans argent, clôt le chapitre sur la première Lueur. Une mission secrète facultative fait explorer la vallée.

**Durée** : ≈ 11 min de jeu (temps du GDD §10.5) + ≈ 2 min de cinématiques et de dialogues = **13 à 15 min**. L'audit vise ≈ 2 h par chapitre : le chapitre 1 est volontairement court parce qu'il sert de tutoriel (question Q3).

---

## 2. Principes propres au chapitre 1 [Ajout]

1. **Le guide de pose reste maître jusqu'à l'ouverture.** De l'arrivée à l'ouverture (0:00 → 1:30), `GuideRules` affiche ses étapes (ouvre la construction, choisis Piste, pose le départ…). L'histoire ne parle **qu'avant** (accueil) et **après** (réussite) : jamais pendant la pose.
2. **Une seule ligne d'objectif** : la carte d'objectif existante garde son texte du GDD (« Trace ta piste »…). L'histoire ajoute seulement le **nom de la mission** au-dessus (petit, discret) et les dialogues de Marcel.
3. **Aucune prime nouvelle** (règle des 25 premières minutes, GDD §10.7) : chaque prime du chapitre est **celle d'un objectif existant**, versée par le système d'objectifs actuel, une seule fois. Les étapes purement narratives donnent des **pages, un morceau de carte ou une pièce du musée**, jamais d'argent (question Q2).
4. **Ordre libre respecté** : les objectifs se valident dans n'importe quel ordre (GDD §5). Une étape réussie en avance est cochée en silence ; quand plusieurs étapes se valident ensemble, seul le dernier dialogue est joué, les autres vont dans le journal.
5. **Jamais bloquant** : un joueur qui passe tous les dialogues, désactive les cinématiques et ne parle jamais à Marcel finit le tutoriel exactement comme aujourd'hui. Aucun bâtiment n'est verrouillé par l'histoire.
6. **Moment calme** : un dialogue attend que le joueur ne soit ni en mode construction, ni dans un menu, ni dans une cinématique (au plus 20 s d'attente, sinon il va directement dans le journal avec une pastille « nouveau »).

---

## 3. Déroulé du chapitre

| Temps (GDD §10.5) | Jeu (objectif, prime existante) | Histoire | Mission |
|---|---|---|---|
| 0:00 | Arrivée | **Prologue** (≈ 61 s, court ≈ 19 s) ; lettre d'Émile ; Marcel accueille | 1.1 s'ouvre |
| 0:00–0:50 | Objectif 1 « Trace ta piste » (**5 €**) | Guide de pose ; puis réplique de Marcel | 1.1 |
| 0:50–1:30 | Objectif 2 « Installe le téléski et ouvre ta station » (**10 €**) | Cinématique de palier **« La station rouvre »** (≈ 8 s) : le panneau se retourne, Marcel lève le rideau de la gare | 1.1 |
| 1:30–4:36 | Objectif 3 « Construis la location » (**15 €**) | Marcel montre le skieur qui repart | 1.1 → fin |
| 4:36–8:24 | Objectif 4 « Construis le café » (**30 €**) | Choix : **réparer le vieux refuge** ou construire un café neuf ; page de journal du flocon | 1.2 |
| 8:24–9:50 | Objectif 5 « 1 étoile » (**40 €**) | Première étoile depuis trente ans | 1.2 |
| 9:50–10:56 | Objectif 6 « Améliore le téléski » (**40 €**) | Marcel conseille de « ne pas regarder le sommet ce soir » | 1.2 → fin |
| ≈ 11:00–13:00 | — (objectif 7 et suivants affichés normalement) | **La première Lueur** (≈ 41 s, court ≈ 12 s) ; Marcel esquive ; morceau de carte ; question du chapitre | 1.3 |
| libre, dès 4:36 | — | Mission secrète **« Les vieux panneaux d'Émile »** (facultative) | 1.S |

Total des primes du chapitre : **140 €**, toutes déjà prévues par le GDD (objectifs 1 à 6). Aucune autre somme.

---

## 4. L'enveloppe d'Émile

Remise par Marcel à la fin du prologue. Contenu rangé dans le journal de quêtes (onglets « Lettre », « Journal », « Carte »).

### 4.1 La lettre [Audit pour la phrase finale, Ajout pour le reste]
Affichée sur une feuille de papier, voix off d'Émile en anglais (cinématique), texte passable d'une touche.

| Français (référence) | Anglais (référence doublage) |
|---|---|
| À toi, mon petit-enfant, | To you, my grandchild, |
| Cette station, je l'ai construite de mes mains. Un soir, j'ai dû tout fermer. Un jour, tu sauras pourquoi. | I built this resort with my own two hands. One night, I had to close it all. One day, you will know why. |
| Elle est à toi maintenant. **Suis la Lueur bleue. Ne laisse personne l'atteindre avant toi.** | It is yours now. **Follow the Blue Glow. Let no one reach it before you.** |
| — Grand-père Émile | — Grandpa Émile |

*Jeu d'acteur (Émile)* : voix âgée, douce, un sourire dans la voix sur « de mes mains », plus grave et lente sur la dernière phrase. Pas de tristesse appuyée.

### 4.2 Le journal d'Émile (pages du chapitre 1) [Ajout]
Le journal s'ouvre sur des pages arrachées (on voit les bords déchirés) ; les pages restantes sont des conseils, écrits au crayon, qui reprennent ce que la prise en main enseigne. Elles se débloquent au fil des étapes.

| Page | Débloquée | Texte |
|---|---|---|
| « La piste » | À l'ouverture de la mission 1.1 | « Une bonne piste descend toujours, sans jamais se presser. Commence simple : un départ, une arrivée. La montagne fait le reste. » |
| « Les skieurs » | Objectif 3 réussi | « Un skieur sans skis repart aussitôt. Un skieur qui a froid ne revient pas. Soigne les deux. » |
| « Le flocon » | Objectif 4 réussi (refuge réparé ou café neuf) | « Le flocon garde le chemin. Six branches, six… » *(la page est déchirée au milieu de la phrase)* |
| « La file » | Objectif 6 réussi | « Quand la file s'allonge, la montagne s'impatiente. Une perche plus rapide, et tout le monde sourit. » |

> Note : la fin de la phrase « Six branches, six… » devra être donnée dans un chapitre suivant. Proposition à valider : « six branches, comme les six vallées du massif » (le monde compte 6 vallées, D1). Sinon, la phrase sera raccourcie à « Le flocon garde le chemin. » (question Q9).

### 4.3 Le premier morceau de carte [Audit : symbole ; Ajout : présentation]
Un coin de carte dessiné à la main : le bas de la vallée, une ligne pointillée qui monte vers le haut du papier déchiré, et **un flocon à six branches** dessiné à l'encre bleue près du bord. Rien n'est écrit à côté. À la fin du chapitre (mission 1.3), le joueur comprend que le flocon est placé exactement là où la Lueur a clignoté.

---

## 5. Missions

### Mission 1.1 — « Rouvrir la station d'Émile »
- **Durée visée** : ≈ 5 min (0:00 → 4:36, prologue compris).
- **But** : rouvrir la station et faire en sorte que plus aucun skieur ne reparte.
- **Déclencheur d'ouverture** : fin du prologue (jouée, passée ou désactivée) au premier lancement. Pour une sauvegarde qui existait avant l'histoire : voir §8 (rattrapage).
- **Condition de réussite** : objectifs `TraceSlope`, `OpenStation` et `BuildRental` réussis.
- **Primes** : celles des objectifs, inchangées : **5 € + 10 € + 15 €**.
- **Récompenses sans argent** : pages « La piste » et « Les skieurs ».

**Étape a — Accueil** (après le prologue, moment calme, avant d'ouvrir la construction)
> **Marcel** : Te voilà enfin, {joueur} ! Je suis Marcel, le gardien. Trente ans que je veille sur la station de ton grand-père.
>
> **Marcel** : Elle dort, mais elle n'est pas morte. Une piste, un téléski, et elle se réveille. On commence ?

Ensuite, la ligne du guide prend le relais (« Ouvre la construction… »). Aucun autre dialogue jusqu'à la pose de la piste.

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

**Journal de quêtes — mission 1.1**
- *Avant* : « Grand-père Émile t'a laissé sa station, fermée depuis trente ans. Marcel, le gardien, t'attendait. Rouvre la station et accueille tes premiers skieurs. »
- *Après* : « La cloche du téléski sonne à nouveau. Les skieurs louent leurs skis et ne repartent plus. Marcel a retourné le vieux panneau. »

---

### Mission 1.2 — « Une étoile au-dessus de la vallée »
- **Durée visée** : ≈ 6 min 30 (4:36 → 10:56).
- **But** : réchauffer les skieurs, gagner la première étoile, faire fondre la file.
- **Déclencheur d'ouverture** : mission 1.1 réussie.
- **Condition de réussite** : objectifs `BuildCafe`, `Star1` et `UpgradeLift` réussis.
- **Primes** : celles des objectifs, inchangées : **30 € + 40 € + 40 €**.
- **Récompenses sans argent** : pages « Le flocon » et « La file ».

**Étape e — Objectif 4 « Réchauffe tes skieurs : construis le café »** (prime 30 €)
- Ouverture :
> **Marcel** : Brr. Tes skieurs ont froid. Autrefois, le vieux refuge servait le meilleur chocolat de la vallée.
>
> **Marcel** : Tu peux le remettre en état… ou construire un café tout neuf. C'est toi qui choisis.

- **Deux chemins, même objectif** (`BuildCafe` réussi dans les deux cas, prime 30 € une seule fois) :
  - **Réparer le vieux refuge** : le refuge effondré devient le café niv. 1, à sa place fixe. **Prix, place et règles : décision d'économie à prendre** (voir §9, E1). Réussite :
    > **Marcel** : Le vieux refuge revit ! Attends… il y a quelque chose sous le comptoir.
  - **Construire un café neuf** (comme aujourd'hui, n'importe où dans la zone constructible). Le refuge reste en ruine (réparable plus tard ou retiré, §7). Réussite :
    > **Marcel** : Joli café ! Tiens, j'ai trouvé ça dans le vieux refuge. C'est l'écriture d'Émile.
- Dans les deux cas, le joueur reçoit la **page « Le flocon »** (jamais perdue, jamais bloquée par le choix).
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
> **Marcel** : Ce soir, ne regarde pas trop le sommet. Enfin… je veux dire : va te reposer.

**Journal de quêtes — mission 1.2**
- *Avant* : « Les skieurs ont froid et la file s'allonge. Le vieux refuge d'Émile pourrait reprendre du service. »
- *Après* : « Ta station a gagné sa première étoile. Dans le refuge, une page d'Émile parle d'un flocon qui “garde le chemin”. Marcel a l'air d'en savoir plus qu'il ne le dit. »

---

### Mission 1.3 — « La première Lueur »
- **Durée** : ≈ 2 min (cinématique + 1 dialogue + question). Plus courte que 5 min : c'est la fin du chapitre.
- **But** : voir la Lueur, comprendre que la carte y mène, se faire sa propre idée.
- **Déclencheur d'ouverture** : mission 1.2 réussie, **ou** (repli pour qu'aucun joueur ne reste coincé) objectif 5 réussi depuis 8 min sans que l'objectif 6 le soit (valeur à confirmer, §9 E3). La cinématique part au prochain moment calme.
- **Condition de réussite** : cinématique « La première Lueur » jouée, passée ou désactivée (dans les trois cas la mission avance), puis dialogue de Marcel affiché ou passé. La question est **facultative** : y répondre n'est pas nécessaire pour finir le chapitre.
- **Prime** : **aucune** (règle des 25 premières minutes ; question Q2). **Récompense** : l'indice du morceau de carte et la fin du chapitre.

**Après la cinématique**
> **Marcel** : Une lueur ? Là-haut ? Tu as dû voir la lune sur la glace.
>
> **Marcel** : Il est tard. Moi, je vais faire ma ronde.

(Il s'éloigne avec sa lanterne vers les sapins, si le modèle existe ; sinon la boîte de dialogue suffit.)

**Carte** : l'onglet « Carte » s'ouvre tout seul une fois (passable) : le morceau de carte est posé devant la montagne, et le flocon bleu tombe pile sur l'endroit où la Lueur a clignoté.
> **Texte à l'écran** : Le flocon de la carte… il est exactement là où la Lueur s'est allumée.

**« Et toi, qu'en penses-tu ? »** (journal, facultatif, réponse modifiable, aucun effet de jeu)
> **Qui a allumé la Lueur bleue ce soir ?**
> - Marcel, le gardien
> - Quelqu'un d'autre, qui cherche la même chose que moi
> - Rien de magique : un reflet sur la glace
> - Je ne sais pas encore…

La réponse est gardée et rappelée au chapitre 8 (« Au chapitre 1, tu pensais que… »).

**Fin du chapitre** (carte de titre, une touche pour fermer)
> Fin du chapitre 1 — L'héritage. La suite de l'histoire arrive bientôt.

> **[Ajout à valider, question Q6]** Épilogue facultatif (une boîte, au lendemain de la Lueur, c'est-à-dire à la connexion suivante) : une lettre à en-tête de **Darmont Resorts** propose de racheter « votre station en ruine ». Marcel : « Ils écrivent tous les ans. Je m'en sers pour allumer le poêle. » Cela pose dès le chapitre 1 la troisième question de l'histoire, sans rien révéler du père de Victor.

**Journal de quêtes — mission 1.3**
- *Avant* : « La nuit tombe sur ta station. »
- *Après* : « Une lueur bleue a clignoté au sommet, puis s'est éteinte. Le flocon de ta carte montre le même endroit. Marcel, lui, est parti faire sa ronde… »

---

### Mission secrète 1.S — « Les vieux panneaux d'Émile » (facultative)
- **Type** : secret d'exploration [Audit : « secrets d'exploration qui complètent le musée de la station »].
- **Durée** : 5 à 10 min, quand le joueur veut.
- **Déclencheur d'ouverture** : mission 1.1 réussie ; indice glissé par Marcel (réplique au hasard, §5.1).
- **Condition de réussite** : trouver 3 vieux panneaux de piste à moitié enfouis dans la neige de la vallée (un vert, un bleu, un rouge ; modèles du kit `MET_Sign_Piste_Green/Blue/Red`, version vieillie à prévoir par l'Art). Interaction « Dégager le panneau » (une pression).
- **Prime** : **aucune**. **Récompense** : page « Les noms des pistes » et 3 pièces pour le futur musée.
- Page : « La Douce pour apprendre, la Sapinière pour flâner, le Rouge-Gorge pour les braves. »
- Ne contient **aucun** élément du code des couleurs du chapitre 4.

### 5.1 Répliques de Marcel quand on lui parle (chapitre 1, au hasard) [Ajout]
- « Ton grand-père parlait à sa montagne. Et parfois, j'avais l'impression qu'elle lui répondait. »
- « Ma lanterne ? Elle est vieille comme moi. Mais elle éclaire encore, c'est l'essentiel. »
- « Les vieux panneaux d'Émile traînent encore quelque part sous la neige… » *(seulement si 1.S n'est pas finie)*
- « J'ai promis de… de garder la station propre, voilà. Hum. »

---

## 6. Scénarios des cinématiques

Contrainte commune (`Config/Cinematics`) : caméra au plus 280 studs au-dessus du sol, cibles à moins de ~650 studs, aucun plan vu du ciel ; ancres existantes **Valley**, **Station**, **Character**, **Massif**. Les positions données sont des **intentions** ; le Lead les règle en jeu. Durées en secondes. Toutes les lumières de nuit et de soir sont **locales** au joueur (la station des autres et le serveur ne changent pas).

### 6.1 Prologue : la nuit de la fermeture
**[Audit]** Flash-back d'il y a trente ans, en pleine tempête : Émile baisse le rideau de la gare, les lumières des pistes s'éteignent une à une, une lueur bleue s'allume au sommet. Retour au présent : arrivée dans la brume à bord d'une vieille cabine, puis le titre du jeu. Au premier lancement, D12 ajoute : lettre d'héritage, accueil par le gardien, lancement du tutoriel.
**Durée** : complète ≈ **61 s** (flash-back 28 s + arrivée 33 s, dans la fourchette D12 de 20 à 40 s pour l'arrivée) ; courte ≈ **19 s**.
**Fichier audio (v1, alpha)** : un seul, en anglais : voix d'Émile (plan 3 et lettre) + vent + musique.

**Partie A — Il y a trente ans** (image désaturée et froide, bandes noires un peu plus larges)

| N° | Durée | Caméra | Lieu | Lumière | Son | Texte / réplique (FR) | Anglais (référence) |
|---|---|---|---|---|---|---|---|
| A1 | 3 | Noir, puis fondu | — | Noir | Vent de tempête qui monte | Carte de texte : « Il y a trente ans… » | "Thirty years ago…" |
| A2 | 6 | Plan large lent, sous le front de neige, regard vers le haut de la vallée (= clé 1 de `ArrivalFirst`) | Vallée du joueur, station d'Émile **intacte** (version « passé » des vestiges, locale) | Nuit, tempête de neige (particules), lampadaires allumés le long de l'ancienne piste, fenêtres de la gare éclairées | Vent, neige, grincement de câble au loin | — | — |
| A3 | 6 | Plan rapproché fixe, face à la gare historique ; Émile **de dos** | Guichet de la gare | Lumière chaude du guichet, puis noir quand le rideau tombe | Rideau métallique qui grince puis claque ; **voix off d'Émile**, à mi-voix | Émile : « Ce soir, on ferme. Pour toujours… ou presque. » | Émile: "Tonight, we close. Forever… or almost." |
| A4 | 8 | Travelling qui remonte le couloir de piste près du relief (≈ 150 studs au-dessus du sol, = clés 1 → 3 de `ArrivalFirst`) | Ancienne piste d'Émile | Les lampadaires s'éteignent **un à un** devant la caméra, du bas vers le haut | Un « clac » sourd par lampadaire, de plus en plus lointain | — | — |
| A5 | 5 | Arrêt en haut de la vallée, regard vers le massif (= clé 4 de `ArrivalFirst`, `stop`) | Mur du cirque, sommet au loin | Tout est noir ; puis **une lueur bleue s'allume au sommet**, pulse deux fois lentement | Silence de 1 s, puis une note cristalline, deux fois | — | — |
| Transition | 1 | Tourbillon de neige qui remplit l'écran, fondu au blanc | — | Blanc | Souffle de vent qui retombe | — | — |

**Partie B — Aujourd'hui** (couleurs normales, jour, brume dense au fond de la vallée)

| N° | Durée | Caméra | Lieu | Lumière | Son | Texte / réplique (FR) | Anglais (référence) |
|---|---|---|---|---|---|---|---|
| B1 | 6 | Caméra qui accompagne la **vieille cabine** sur son câble, elle sort de la brume | Ligne d'accès vers la gare historique | Jour, brume épaisse (brouillard local), soleil pâle | Grincement doux du câble, vent léger, premières notes du thème | Carte de texte : « Aujourd'hui » | "Today" |
| B2 | 6 | La cabine arrive en gare ; la caméra passe au-dessus et découvre les **vestiges** | Gare historique, panneau « STATION FERMÉE », vieux pylône penché, refuge effondré | Jour, brume qui se lève | Cabine qui s'arrête (petit choc), oiseau lointain | — | — |
| B3 | 7 | Survol du couloir de piste **vide** puis arrêt face au massif (clés 2 → 4 de `ArrivalFirst`, de jour) | Vallée du joueur, massif commun | Jour, ciel dégagé | Le thème monte | — | — |
| B4 | 6 | Demi-tour : toute la vallée en contrebas (= clé 5 de `ArrivalFirst`) | Vallée du joueur | Jour | Thème, accord final | **Titre** : « Mountain Empire Tycoon », sous-titre « L'héritage de la montagne » | Title: "Mountain Empire Tycoon", subtitle "The Mountain's Legacy" |
| B5 | 7 | Descente vers le personnage (= clé 6 de `ArrivalFirst`, `LAND_CAMERA`) ; Marcel attend sur le quai, lanterne à la main | Quai de la gare historique | Jour | Pas dans la neige, « Ho là ! » de Marcel (exclamation) | — | — |
| B6 | 8 | Caméra posée derrière le personnage ; **la lettre** s'affiche en insert (papier) | — | Jour | **Voix off d'Émile** lisant la lettre (version anglaise) ; musique très douce | Lettre §4.1 (texte complet à l'écran) | Letter §4.1 |

Fin : la caméra de jeu reprend la main sans saut ; le dialogue d'accueil de Marcel (mission 1.1, étape a) s'affiche, puis le guide.

*Jeu d'acteur (Émile, A3)* : chuchoté, fatigué mais décidé ; un petit sourire sur « ou presque ».

**Version courte (≈ 19 s)** : A1 (2 s) → A3 (4 s) → A5 (4 s) → transition (1 s) → B4 titre (4 s) → B5 atterrissage (4 s). La lettre s'affiche ensuite comme document à l'écran (texte seul, passable).

**Mouvements réduits** : A4 devient trois plans fixes reliés par des fondus (bas, milieu, haut de la piste), un lampadaire s'éteignant dans chacun ; B1 et B3 deviennent des plans fixes ; aucune profondeur de champ qui « respire » ; la Lueur pulse lentement (au plus 1 fois par seconde).

**Cinématiques désactivées** : pas de caméra. Fondu depuis le noir sur le personnage, puis la lettre (texte, passable), puis l'accueil de Marcel, puis le guide. Le prologue est marqué « vu » et reste disponible dans le journal (« Revoir le prologue »). Résumé dans le journal : « Il y a trente ans, en pleine tempête, grand-père Émile a fermé sa station en une seule nuit. Ce soir-là, une lueur bleue s'est allumée au sommet. »

**Prologue revu plus tard (depuis le journal)** : la station du joueur existe alors. Pendant la partie A, ses constructions sont **masquées localement** (on est trente ans plus tôt) ; la partie B montre la vraie station d'aujourd'hui (règle D12).

**Ce qui change par rapport à la cinématique d'arrivée déjà codée (`ArrivalFirst`, 33 s, vallée vierge, DEC-016)**
| Aujourd'hui | Avec D13 |
|---|---|
| Vallée vierge, aucun vestige | Vestiges d'Émile visibles (gare, vieux pylône, refuge effondré, panneau) |
| Un seul passage de jour | Le **même trajet de caméra joué deux fois** : la nuit (partie A, flash-back) puis le jour (partie B) — les clés existantes servent de base |
| Titre « Ta vallée t'attend » | Titre du jeu + « L'héritage de la montagne » |
| Message « Bienvenue ! Suis le guide en bas de l'écran. » | Lettre d'Émile, puis accueil de Marcel, puis le guide |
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
| L2 | 6 | Plan large lent sur **la station du joueur** (ancre Station), skieurs qui rentrent | Station du joueur (elle continue de tourner) | Crépuscule doré qui vire au bleu ; fenêtres du café qui s'allument | Ambiance calme, chocolat qui coule, rires lointains | — | — |
| L3 | 5 | Plan moyen sur Marcel devant la gare : il regarde le sommet, tapote sa lanterne, puis s'éloigne vers les sapins | Gare historique | Bleu du soir ; la lanterne de Marcel est **éteinte** | « Hum. », pas dans la neige | — | — |
| L4 | 12 | Travelling qui **remonte la montagne** près du relief : couloir de piste, haut de la vallée, puis pente du massif (ancre Massif, au plus près possible du sommet sans dépasser les limites de rendu) | Vallée puis massif | Nuit claire, étoiles, neige qui scintille | Le vent monte, la musique se tend doucement | **Voix off d'Émile** : « Quand la Lueur brille, quelqu'un veille sur la montagne. » | Émile: "When the Glow shines, someone is watching over the mountain." |
| L5 | 9 | Arrêt, regard vers le sommet : **la Lueur bleue s'allume, clignote trois fois lentement, puis s'éteint** | Sommet du massif | Seule source : la Lueur (pulsation lente, au plus 1 par seconde) | Trois notes cristallines, puis le silence et le vent | — | — |
| L6 | 6 | Retour derrière le personnage ; insert du **morceau de carte** levé devant la montagne : le flocon tombe pile sur le sommet | Vallée du joueur | Nuit | Une note douce | « Fin du chapitre 1 — L'héritage » | "End of Chapter 1 — The Legacy" |

*Jeu d'acteur (Émile, L4)* : comme on confie un secret à un enfant, calme, rassurant (la phrase est **vraie** : c'est Marcel qui veille ; elle ne doit pas sonner inquiétante).

**Version courte (≈ 12 s)** : L3 (3 s) → L5 (6 s) → L6 (3 s).
**Mouvements réduits** : L4 devient deux plans fixes (haut de la vallée, pente du massif) reliés par un fondu ; L5 sans zoom.
**Cinématiques désactivées** : pas de caméra ; la boîte de Marcel, puis l'insert de la carte (image fixe), puis la fin du chapitre. Résumé dans le journal : « Le soir venu, une lueur bleue a clignoté trois fois au sommet, puis s'est éteinte. Marcel n'était plus là. »
**Après la cinématique** : la lumière locale revient au jour (fondu de 2 s) ; la station n'a jamais cessé de tourner.

### 6.3 Annexe : cinématique de palier « La station rouvre » (≈ 8 s, proposition) [Ajout]
Couvre les deux paliers D12 « Première piste ouverte » et « Première remontée mécanique », qui tombent au même instant dans le tutoriel.

| N° | Durée | Caméra | Contenu | Son | Texte (FR / EN) |
|---|---|---|---|---|---|
| P1 | 2,5 | Plan fixe sur la gare historique | Marcel lève le rideau du guichet (rime avec le plan A3 du prologue) ; le panneau « STATION FERMÉE » se retourne : « STATION OUVERTE » | Rideau qui remonte, « Ho là ! » | — |
| P2 | 3,5 | Plan sur la gare aval du téléski du joueur | La cloche sonne, la première perche part | Cloche, cliquetis | — |
| P3 | 2 | Même plan, léger recul | Titre | Accord bref | « La station rouvre ! » / "The resort is open again!" |

Version courte : P1 + titre (4 s). Désactivée : le panneau et le rideau changent sans caméra, le titre s'affiche 2 s.

---

## 7. Les vestiges d'Émile au chapitre 1

| Vestige (D13) | Décor existant | Au chapitre 1 | Plus tard | Décision à prendre |
|---|---|---|---|---|
| **Panneaux** | Panneau rouge « STATION FERMÉE » | Se retourne en « STATION OUVERTE » à l'ouverture (gratuit, automatique) | Les 3 vieux panneaux de piste (mission 1.S) | — |
| **Gare** (historique) | **Absente** (à créer par l'Art) | Lieu du prologue et de l'accueil ; rideau levé à l'ouverture (automatique) ; Marcel y vit | Musée de la station (proposition) | Emplacement (Lead + Art), hors des zones constructibles |
| **Refuge** | Cabane cassée au toit penché | **Réparable en café** au choix (étape e) ; sinon reste en ruine | Lien possible avec le chalet « refuge » D9 (ch. 8) | Prix et règles de la réparation (Économie, E1) ; lien avec D9 (créateur, Q4) |
| **Téléski** d'Émile | Vieux pylône penché + bras | **Reste en ruine** : le joueur pose son propre téléski (objectif 2, inchangé). Marcel : « Le vieux téléski d'Émile ? Il dort. On le réveillera un jour. » (réplique au hasard, après l'ouverture) | Réparé au chapitre 3 (audit) | Créateur (Q1) ; le Lead vérifie qu'il ne gêne pas le couloir de remontée |
| Clôture | 5 poteaux penchés + rail | Décor | — | Retirable ? (Économie, E2) |

**« Remplacer »** (D13 : le joueur répare **ou remplace**) : proposition = le joueur peut **retirer** un vestige qui le gêne (sauf la gare historique, lieu de l'histoire), sans argent dans un sens ni dans l'autre ; un vestige retiré n'empêche jamais l'histoire d'avancer (Marcel trouve la page du refuge même si le refuge a été retiré). À trancher par l'Économie (E2) et le créateur.

---

## 8. Cas particuliers

- **Sauvegarde qui existait avant l'histoire** (joueurs de la place de test) : au chargement, les étapes dont l'objectif est déjà réussi sont cochées en silence (pages débloquées, **aucune prime versée deux fois** : les primes viennent du système d'objectifs, qui sait déjà qu'elles sont payées). Le prologue n'est pas imposé : une pastille « Nouveau : le prologue » dans le journal invite à le voir. Si les objectifs 1 à 6 sont tous réussis, la mission 1.3 s'ouvre au prochain moment calme.
- **Vestiges et station déjà construite** : si une construction du joueur occupe la place d'un vestige, ce vestige n'apparaît pas (jamais de chevauchement, jamais de démolition imposée).
- **Joueur qui ignore tout** : il passe les dialogues ; la carte d'objectif fonctionne comme aujourd'hui ; le chapitre finit quand même (la mission 1.3 avance même si la cinématique est passée ou désactivée).
- **Déconnexion au milieu d'une cinématique** : la cinématique est considérée comme vue ; la mission reprend à l'étape suivante.
- **Serveur partagé** : chaque joueur voit sa propre Lueur, son propre Marcel et ses propres vestiges ; aucune scène n'est vue par les voisins.

---

## 9. Demandes aux autres agents

### Lead Luau Developer
1. **Plan d'intégration des vestiges à proposer au créateur avant de coder** (DEC-028) : garder le décor dans la vallée du joueur (aujourd'hui `ValleyService` le range dans ServerStorage quand la vallée est occupée), un état par vestige (`ruine`, `réparé`, `retiré`) sauvegardé, aucun chevauchement avec les zones et les constructions, collisions de l'avatar sans piège (DEC-020). Vérifier que le vieux pylône ne gêne pas le couloir de remontée.
2. **Progression de l'histoire dans la sauvegarde** (migration de schéma) : chapitre en cours, état de chaque mission et étape, pages de journal, morceaux de carte, secrets trouvés, réponses aux questions « Et toi, qu'en penses-tu ? » (par chapitre, modifiables), cinématiques d'histoire vues (`Prologue`, `FirstGlow`, `ResortReopens`), dialogues déjà lus. Rien de tout cela ne crédite d'argent.
3. **Déclencheurs** lus côté serveur sur l'état du jeu (jamais une déclaration du client) : objectifs `TraceSlope`, `OpenStation`, `BuildRental`, `BuildCafe`, `Star1`, `UpgradeLift` ; premier visiteur reparti faute de location ; première bulle « Trop d'attente… » ; repli de la mission 1.3 (objectif 5 réussi depuis N min, E3). Côté client : « moment calme » (ni construction, ni menu, ni cinématique ; 20 s au plus, sinon direction journal).
4. **Outil de caméra** : nouveau genre `Story` (et `Milestone` pour « La station rouvre ») dans `Config/Cinematics` ; plans `Prologue` (remplace `ArrivalFirst` au premier lancement), `FirstGlow`, `ResortReopens` ; lumière locale (nuit de tempête, crépuscule, nuit claire) restaurée à la fin ; accessoires locaux (lampadaires qui s'éteignent un à un, cabine sur un câble, rideau, panneau qui se retourne, version « passé » des vestiges) ; masquage local de la station du joueur pendant un flash-back revu ; cartes de texte, insert de la lettre et de la carte ; sous-titres minutés ; une piste audio par cinématique (v1).
5. **Lueur visible de loin** : le sommet est à ≈ 650-750 studs du haut de la vallée et au-delà de la distance de rendu en qualité réduite ; proposer une solution (lueur dessinée en interface toujours visible, ou plan caméra plus proche) et la vérifier en Studio à qualité basse.
6. **Réparer le refuge en café** (si le créateur l'accepte) : la réparation réussit `BuildCafe` comme une pose normale (prime 30 € une seule fois), à la place fixe du refuge.
7. **Rattrapage des anciennes sauvegardes** (§8) et **noms neutres** des objets et clés (bible §12 : aucun secret dans un nom d'Instance).

### UI/UX
1. **Boîte de dialogue** : portrait, nom, 2 à 3 lignes, une touche pour avancer (Croix / clic / toucher), une pour tout passer (Rond / Échap / bouton « Passer »), jamais pendant la pose, jamais par-dessus la ligne du guide ; exclamation sonore du personnage à l'ouverture ; lisible à 2-3 m (console).
2. **Journal de quêtes** : onglets Histoire (chapitre, missions, les 3 grandes questions), Lettre, Journal (pages d'Émile, bords déchirés), Carte (morceaux assemblés), Cinématiques (« Revoir »), question « Et toi, qu'en penses-tu ? » (choix + « Je ne sais pas encore », modifiable). Pastille « nouveau ».
3. **Carte d'objectif** : garder le texte actuel ; ajouter le nom de la mission en petit au-dessus.
4. **Écran de lettre et insert de carte** (papier, police manuscrite lisible), **cartes de titre** de chapitre et de fin.
5. **Paramètres** : proposition « Dialogues de l'histoire : affichés / journal seulement ».
6. **Clés de textes** proposées (dans `src/client/UI/Strings.luau`) : `Story.Ch01.Title`, `Story.Ch01.Question`, `Story.Ch01.Answers[1..4]`, `Story.Ch01.End`, `Story.Ch01.M1.Title/JournalBefore/JournalAfter`, idem `M2`, `M3`, `MS` ; dialogues `Story.Ch01.<Étape>.<Moment>` (étapes `Welcome`, `TraceSlope`, `OpenStation`, `BuildRental`, `BuildCafe`, `RefugeRepaired`, `CafeNew`, `FlakePage`, `Star1`, `UpgradeLift`, `AfterGlow` ; moments `Intro`, `Done`) avec 1 à 3 lignes ; `Story.Letter.*`, `Story.JournalPages.*`, `Story.Marcel.Idle[1..4]`, `Cinematic.Prologue.*`, `Cinematic.FirstGlow.*`, `Cinematic.ResortReopens.Title`. Les textes `Cinematic.ArrivalTitle` et `Cinematic.Welcome` actuels ne servent plus au premier lancement.
7. **Sous-titres** : utiliser notre texte français de référence pour le français plutôt que la traduction automatique de l'anglais (à vérifier).

### Game & Economy Design (valeurs à trancher, aucune fixée ici)
- **E1 — Réparer le refuge** : prix comparé au café neuf (100 €). Recommandation narrative : **même prix** (aucun effet sur la simulation, la session des 10 minutes ne bouge pas) ; un prix plus bas avancerait les « 4 éléments » (8:24) et doit être simulé. Et : remboursement à la démolition, beauté du lieu, place fixe.
- **E2 — Retirer un vestige** : gratuit et sans remboursement ? Le retrait peut-il rapporter quoi que ce soit (non, recommandé) ?
- **E3 — Repli de la mission 1.3** : délai après l'objectif 5 si le téléski n'est jamais amélioré (8 min proposé).
- **E4 — Étapes sans argent** : confirmer qu'aucune étape narrative du chapitre 1 ne verse d'argent (marge des primes, §10.7), et préparer l'échelle des primes de mission pour les chapitres 2 et suivants (après 25 min, « quelques minutes de revenus », D11).
- **E5 — Rythme** : ouverture des chapitres 2 et 3 (leurs paliers « Première piste » et « Premier téléski » sont atteints dès le chapitre 1).

### Art & Blender Artist
- **Marcel** (personnage, lanterne, manteau, moustache blanche) et **Émile** (silhouette de dos pour le prologue, écharpe rouge, raquettes pour plus tard).
- **Gare historique** : version « aujourd'hui » (abandonnée, rideau baissé) et version « il y a trente ans » (intacte, guichet éclairé), rideau mobile.
- **Vieille cabine** et son câble d'accès (pylônes anciens).
- **Refuge effondré** (remplace la cabane cassée) et sa version **réparée en café**.
- **Vieux téléski d'Émile** (pylônes rouillés le long d'une ligne), **panneau** « STATION FERMÉE / STATION OUVERTE » (deux faces), **vieux panneaux de piste** (versions vieillies de `MET_Sign_Piste_Green/Blue/Red`), **lampadaires anciens** de l'ancienne piste (variante de `MET_Decor_Lamp_A`).
- **Effet de la Lueur bleue** au sommet (pulsation lente, sans flash) et **symbole du flocon à six branches** (dessin pour la carte et le journal).
- 2D pour l'UI/UX : papier de la lettre, pages du journal, morceau de carte.
- Plus tard (chapitres suivants) : grotte gelée, Grotte de Cristal, photo d'Émile avec l'homme en costume.

---

## 10. Questions ouvertes pour le créateur (classées par importance)

1. **Q1 — Le téléski d'Émile** : au chapitre 1, le joueur pose **son propre** téléski (tutoriel inchangé) et le vieux téléski d'Émile reste en ruine jusqu'au chapitre 3 (« La vieille remontée »). D'accord ? Et la cinématique 4 parle d'un « premier siège qui repart » : est-ce un téléski (perches) ou un télésiège (sièges) ?
2. **Q2 — Pas d'argent pour les étapes d'histoire du chapitre 1** : l'audit dit « chaque mission donne une prime », mais aucune prime nouvelle n'est possible avant 25 min (marge à 39,7 %). Je propose : les missions 1.1 et 1.2 reprennent les primes des objectifs 1 à 6 ; la mission 1.3 et le secret 1.S ne donnent que des pages, un indice et des pièces du musée. D'accord ?
3. **Q3 — Longueur du chapitre 1** : ≈ 13 à 15 min (le tutoriel) au lieu de ≈ 2 h. D'accord, ou faut-il l'étirer jusqu'aux objectifs 7 à 13 (≈ 40 min) ?
4. **Q4 — Le vieux refuge** : peut-on le réparer pour en faire le café (au choix du joueur) ? Et ce refuge d'Émile est-il le même que le chalet « refuge » de D9 qui ouvre le chapitre 8 ?
5. **Q5 — Pourquoi Marcel allume la Lueur** : l'audit dit « par promesse ». Quel est le but de la promesse : guider l'héritier vers le sommet, éloigner les curieux, ou autre chose ? (Nécessaire avant d'écrire les indices du chapitre 2.)
6. **Q6 — Darmont dès le chapitre 1** : une lettre d'offre de Darmont Resorts (« votre station en ruine ») en épilogue du chapitre 1, pour poser la 3e question dès le début ? Ou Darmont n'apparaît qu'au chapitre 6 ?
7. **Q7 — Chapitres 4 et 5 sans cinématique d'histoire** : les terminer avec les cinématiques de palier (« Nouvelle note du Guide des Neiges », « Cabane dans les arbres ») ?
8. **Q8 — Grotte gelée et Grotte de Cristal** : la grotte gelée est-elle l'entrée de la Grotte de Cristal (paroi de glace qui cède au chapitre 9) ?
9. **Q9 — La page « Six branches, six… »** : la compléter plus tard par « comme les six vallées du massif », ou la raccourcir ?
10. **Q10 — Noms** : l'inspecteur et le père de Victor ont-ils un nom ? Je peux en proposer.
