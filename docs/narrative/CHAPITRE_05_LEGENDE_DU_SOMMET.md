# Chapitre 5 — La légende du sommet

Propriétaire : narrative-designer · Relecteur : Studio Director · Dernière mise à jour : 2026-12-09 · Statut : **v1.1 (généré ; document seulement, rien n'est codé ni vu en jeu)** · v1.1 : positions des pierres (points fixes F1 des plans de Steve, DEC-098) vérifiées, pierre 1 décrite sans la cabane, pierre 4 = la pierre de Steve existante
Cadre : `docs/NARRATIVE_BIBLE.md` v1.3, D13, D12, **D9** (cabane dans les arbres ; son « carnet du gardien qui signale les découvertes cachées proches »), D1 (chacun sa vallée, massif commun), `docs/design/PHASE4_ALPHA_SPEC.md` B3 (cabane : 1 étoile + argent du jeu ; carnet du gardien à 150 m) et A2 (bar d'altitude près de la gare du haut), `docs/design/GRAND_CHALET.md` §2 (pierre de Steve), objectifs existants `Serve200Chocolates`, `BuildAltitudeBar`, `BuyTreehouse`. Règles communes : `CHAPITRES_02_07_RESUME.md` §2.

---

## 1. Résumé

**[Audit]** Le joueur suit le symbole flocon à travers la montagne. Indice : troisième morceau de carte et des **traces de motoneige récentes** : quelqu'un d'autre cherche. S'ouvre avec : la cabane dans les arbres. Pas de cinématique d'histoire dans la liste de l'audit (Q7).

**[Ajout]**
- La règle vient du chapitre 4 : « Six branches, six pierres. Chaque flocon montre la suivante. » Sur chaque pierre, un flocon gravé a **une branche plus longue** qui pointe vers la pierre suivante. On peut le suivre « à l'œil », sans carte ni flèche à l'écran.
- La cabane apporte l'aide : **le carnet du gardien** (avantage de D9) signale les découvertes proches. Dans l'histoire, c'est le **vieux carnet de ronde de Marcel**, qu'il prête au joueur (faux suspect : pourquoi son carnet connaît-il les pierres ?).
- La 6e pierre pointe vers une **fente dans un rocher** : le **3e morceau de carte** y est caché. Autour, la neige a été fouillée et des **traces de motoneige toutes fraîches** partent vers l'autre versant. Quelqu'un d'autre cherche (sans nom : Darmont n'apparaît qu'au chapitre 6, DEC-031).
- Fin : courte cinématique **sans voix** « Les traces » (≈ 35 s, proposition pour Q7).

**Durée** : ≈ 30 à 45 min de missions (marche et exploration comprises), réparties sur une ou deux sessions.

**Argent** : aucune prime nouvelle. Chaque mission se termine par une **trouvaille de Steve** (règle d'économie). La mission secondaire du bar d'altitude reprend les objectifs existants `Serve200Chocolates` et `BuildAltitudeBar` et leurs primes. La cabane elle-même **ne paie aucune prime** (règle de l'alpha : non remboursable).

---

## 2. Déroulé du chapitre

| Moment | Jeu | Histoire | Mission |
|---|---|---|---|
| cabane achetée + chapitre 4 fini | Palier D12 « Cabane dans les arbres » (8 s) | Message d'une ligne « Chapitre 5 : La légende du sommet » | 5.1 |
| première visite de la cabane | Carnet du gardien (avantage D9) | Marcel prête son carnet ; 1re pierre à la lisière de la forêt | 5.1 → fin |
| exploration | — | Pierres 2 à 6 | 5.2 |
| 6e pierre | — | Fente, 3e morceau de carte, traces de motoneige ; **cinématique « Les traces »** ; question | 5.3 → fin du chapitre |
| libre | Bar d'altitude | Le chocolat de Steve en altitude | 5.A |
| une nuit de Lueur | — | Nouvelles empreintes géantes | 5.S |

---

## 3. Les six pierres [Ajout ; positions v1.1 : proposées par l'Art, relues par la narration, points fixes F1 des plans de Steve]

Toutes dans **la vallée du joueur** (gabarit commun : chaque joueur a les siennes, au même endroit ; personne ne gêne personne), sauf la 6e, au bord du massif commun. La 5e est sur la crête du cirque de la vallée, au-dessus du replat (hors du gabarit des constructions, mais pas encore dans le massif commun). Toutes **accessibles au stick seul**, sans saut ni passage de précision, hors des pistes, des couloirs de remontée et des emplacements. Modèle : `MET_Landmark_Cairn_A` (existant) avec une plaque gravée du **même flocon** que la pierre de Steve (`MET_Summit_Cairn_A`).

| N° | Lieu | Position (x ; z, m, repère de la vallée) | Repère | Branche longue vers |
|---|---|---|---|---|
| 1 | Lisière de la forêt, à gauche des pistes, au-dessus du front de neige | (−178 ; 120) | Entre les places A et B de la cabane dans les arbres ; **le texte ne dépend pas de la cabane** (4 plans sur 10 la mettent à droite, place C, à ≈ 330 m) | Pierre 2 |
| 2 | Près de la gare du bas du vieux télésiège de Steve (−125 ; 10) | (−143 ; −6), à ≈ 24 m de la gare | À côté des vieux sièges empilés | Pierre 3 |
| 3 | Près de la gare du haut (−125 ; 330), au bord du replat du bar d'altitude | (−160 ; 327), entre les places A et B du bar, à ≈ 30 m du portillon du sentier (−132 ; 338) | À côté de la gare du haut, près du portillon du sentier du sommet | Pierre 4 |
| 4 | **La pierre de Steve**, déjà dans le jeu (`Config/Summit.Cairn`, `MET_Summit_Cairn_A`) : aucune pierre en plus | **(0 ; 514)** | Déjà trouvée par beaucoup de joueurs (chapitre 3, mission 3.S) : elle compte d'office | Pierre 5 |
| 5 | Au-dessus du replat, sur la crête du cirque, par un passage en pente douce | (15 ; 575), à ≈ 37 m derrière le replat (bord arrière z = 538) | Un vieux jalon de bois à côté | Pierre 6 |
| 6 | Au pied d'un gros rocher fendu, au bord du massif commun, **en direction du sommet** sans l'atteindre | (−40 ; 650) | Neige fouillée, traces de motoneige | La fente du rocher |

- **Découverte** : comme les découvertes cachées de l'alpha (B4) : le **serveur** regarde la position (≤ 8 m) ; aucune Remote de réclamation. Chaque pierre trouvée fait **briller une branche** du flocon dans l'onglet « Carte » du journal (6 branches = 6 pierres).
- **Ordre libre** : on peut trouver les pierres dans n'importe quel ordre ; l'histoire suit le nombre trouvé.
- **La 6e pierre est au bord du massif commun** : le rocher et la pierre existent pour tout le monde (décor identique), mais la fente, la boîte et les traces de motoneige sont des **accessoires locaux** de chaque joueur au chapitre 5. Un visiteur d'une autre vallée ne voit rien de spécial.
- **Jamais** au sommet même, jamais près de l'endroit où brille la Lueur (secret des chapitres 8 et 9).

---

## 4. Missions

### Mission 5.1 — « Le carnet du gardien »
- **Durée visée** : ≈ 5 à 10 min.
- **But** : recevoir le carnet de Marcel et trouver la 1re pierre.
- **Déclencheur d'ouverture** : ouverture du chapitre 5 (cabane achetée, chapitre 4 fini).
- **Condition de réussite** : pierre 1 trouvée (ou déjà 1 pierre trouvée, hors pierre de Steve).
- **Prime** : aucune prime nouvelle. **Trouvaille de Steve** à la réussite.

**Ouverture** (au premier passage dans la cabane, ou au prochain moment calme si le joueur n'y va pas dans les 3 min)
> **Marcel** : Tiens, prends mon vieux carnet de ronde. Je l'ai posé dans ta cabane.
> Trente ans de rondes, tout est dedans. S'il y a une pierre à flocon près de toi, il te le dira.
>
> **Marcel** : Comment je connais les pierres ? Hum. On marche beaucoup, quand on est gardien.

*Indice loyal* : Marcel marche la nuit (ses rondes vers la Lueur, chapitre 8). Il dit vrai.

**Le carnet** : c'est l'avantage existant de la cabane (D9, B3 : direction des découvertes cachées à moins de 150 m). L'histoire ajoute les pierres à la liste de ce qu'il signale, et lui donne une couverture « Carnet de ronde — Marcel ».

**Pierre 1 trouvée**
> **Texte à l'écran** (4 s) : Un flocon gravé… avec une branche plus longue que les autres. Elle montre la vieille ligne du télésiège.

**Aide si la pierre 1 n'est pas trouvée en 10 min** (v1.1 ; la cabane peut être loin de la pierre, place C) :
> **Marcel** : Mon carnet parle d'une pierre à la lisière de la forêt, à gauche des pistes. Au-dessus du front de neige.

**Journal** — *Avant* : « Marcel t'a prêté son vieux carnet de ronde. Il est rangé dans ta cabane. » · *Après* : « À la lisière de la forêt, une pierre à flocon. Une de ses branches est plus longue : elle montre la pierre suivante. »

---

### Mission 5.2 — « Six pierres »
- **Durée visée** : ≈ 15 min (marche comprise ; avec le sprint et le boost de vitesse, DEC-061).
- **But** : suivre le flocon de pierre en pierre.
- **Déclencheur d'ouverture** : mission 5.1 réussie.
- **Condition de réussite** : 5 pierres trouvées sur 6 (la 6e est la mission 5.3).
- **Prime** : aucune prime nouvelle. **Trouvaille de Steve** à la réussite.
- **Aide si le joueur tourne en rond** (au plus une par 10 min) : une réplique de Marcel qui décrit le lieu de la prochaine pierre, sans flèche :
  - Pierre 2 : « Les vieux sièges empilés, en bas du télésiège de Steve… Il aimait s'y asseoir. »
  - Pierre 3 : « Près de la gare du haut, à côté du portillon du sentier. »
  - Pierre 4 : (réplique du grand chalet déjà prévue, si le site n'est pas découvert) « Steve montait souvent au-dessus de la gare du haut. Il disait que la plus belle vue de la vallée était là-haut. »
  - Pierre 5 : « Au-dessus du replat, il y a un vieux jalon tout seul, sur la crête. »

**À la 3e pierre trouvée**
> **Marcel** : Trois pierres déjà ! Steve serait content : il disait qu'on ne connaît une montagne qu'à pied.
> Ne monte jamais plus haut que les pierres, hein. Le sommet, c'est pour plus tard.

*Indice loyal* : Marcel protège le sommet (Lueur, grotte). Il ne dit pas pourquoi.

**À la 5e pierre** (sur la crête, au-dessus du replat)
> **Texte à l'écran** : D'ici, la branche longue montre un gros rocher fendu, plus haut, au bord du massif.

**Journal** — *Avant* : « Six branches, six pierres. Chaque flocon montre la suivante. » · *Après* : « Cinq pierres trouvées : à la lisière de la forêt, au pied du vieux télésiège, au départ du sentier, sur le replat de Steve et sur la crête. La dernière branche montre un rocher fendu, plus haut. »

---

### Mission 5.3 — « Quelqu'un d'autre cherche »
- **Durée visée** : ≈ 5 min (marche, cinématique, question).
- **But** : trouver ce que cache le rocher fendu.
- **Déclencheur d'ouverture** : mission 5.2 réussie.
- **Condition de réussite** : le joueur arrive à moins de 8 m de la 6e pierre ; cinématique jouée, passée ou désactivée ; dialogue de Marcel affiché ou passé. La question est facultative.
- **Prime** : aucune prime nouvelle. **Trouvaille de Steve** à la réussite.
- **Récompense sans argent** : **3e morceau de carte**.

**Ce qu'on trouve** (dans la cinématique) : dans la fente du rocher, une **boîte en fer** comme celle du télésiège, bien enfoncée. Dedans, le 3e morceau de carte. Autour du rocher, la neige a été **creusée à plusieurs endroits**, et des **traces de motoneige toutes fraîches** tournent autour du rocher, puis repartent vers l'autre versant. Celui qui cherchait n'a pas trouvé la fente.

**Le 3e morceau de carte** : il se colle au-dessus du 2e. On y voit les six pierres reliées par la ligne pointillée, qui **continue vers le haut** du papier, au-delà du rocher fendu, puis s'arrête au bord déchiré. Aucun mot.
> **Texte à l'écran** : La ligne pointillée continue plus haut… mais la carte est encore déchirée.

**Après la cinématique** (ligne du bas, le joueur est loin de Marcel)
> **Marcel** : Des traces de motoneige, tout là-haut ? Hum. Ça, ce n'est pas moi : je n'ai jamais su conduire ces engins.
> Quelqu'un d'autre suit le flocon, {joueur}. Ton grand-père l'avait écrit : ne laisse personne l'atteindre avant toi.

*Indice loyal* : « Ça, ce n'est pas moi » laisse entendre que Marcel monte là-haut autrement (à pied, en raquettes ?). C'est vrai, et c'est ce qui fait de lui un si bon faux suspect.

**« Et toi, qu'en penses-tu ? »**
> **Qui d'autre cherche le chemin du flocon ?**
> - Marcel, pendant ses rondes
> - Un chasseur de trésor venu d'ailleurs
> - Quelqu'un qui a connu Steve
> - Je ne sais pas encore…

Réponse rappelée au chapitre 6 (les traces mènent à Darmont) et au chapitre 9.

**Fin du chapitre** : « Fin du chapitre 5 — La légende du sommet. »

**Journal** — *Avant* : « La dernière branche montre un rocher fendu, au bord du massif. » · *Après* : « Dans la fente du rocher, Steve avait caché le troisième morceau de carte. Autour, la neige était fouillée, et des traces de motoneige toutes fraîches repartaient vers l'autre versant. Quelqu'un d'autre cherche. »

---

### Mission secondaire 5.A — « Le chocolat d'altitude » (facultative)
- **Durée** : 5 à 15 min.
- **Déclencheur** : chapitre 5 ouvert **et** le bar d'altitude débloqué (contenu V1 ; aujourd'hui objectif `Serve200Chocolates` et télésiège).
- **Condition** : objectif existant `BuildAltitudeBar` réussi.
- **Prime** : celle de `BuildAltitudeBar` (et de `Serve200Chocolates` si elle n'est pas encore réussie), selon la règle d'économie. **Trouvaille de Steve**.
> **Marcel** : Steve montait un thermos de chocolat à la gare du haut, pour les pisteurs. Ils l'adoraient.
> Un bar là-haut, ce serait comme au bon vieux temps.
Réussite :
> **Marcel** : Un chocolat à la gare du haut ! Les pisteurs de Steve en auraient pleuré de joie.

**Journal** — *Avant* : « Steve montait du chocolat chaud à la gare du haut. » · *Après* : « Le bar d'altitude sert le chocolat de Steve, tout en haut du vieux télésiège. »

### Mission secrète 5.S — « Les empreintes reviennent » (facultative)
- **Durée** : 5 à 10 min.
- **Déclencheur** : chapitre 5 ouvert ; **le matin qui suit une nuit de Lueur** (règle commune §2.4), une nouvelle ligne d'empreintes géantes (local) apparaît, cette fois **sur la crête** près de la pierre 5. Rien ne l'annonce, sauf une rumeur au guichet : « Les traces de la bête sont revenues, près de la crête ! »
- **Condition** : s'approcher à 10 m des nouvelles empreintes.
- **Prime** : aucune prime nouvelle. **Trouvaille de Steve**.
> **Texte à l'écran** : Les mêmes empreintes géantes… Elles montent vers le sommet, puis s'arrêtent net, encore une fois.
- Ne montre rien de plus ; ces empreintes s'effacent à l'aube suivante. *(Pour le chapitre 9 : elles suivent le chemin des rondes de Marcel ; jamais dit ici.)*

**Journal** — *Après* : « Les empreintes géantes sont revenues, sur la crête, après une nuit où la Lueur brillait. Elles s'arrêtent net, comme la première fois. »

---

## 5. Cinématique de fin : « Les traces » (courte, sans voix) [Ajout, Q7]

**Durée** : complète ≈ **35 s** ; courte ≈ **10 s**. **Sans voix** (sous-titres seulement, hors des 10 doublées).
Contraintes : caméra près du relief (le rocher est haut : rester à ≤ 60 studs au-dessus du sol local), cibles à moins de 650 studs, **aucun plan vers le sommet du massif** (la Lueur et la suite restent hors champ). Lumière du moment.

| N° | Durée | Caméra | Ce qu'on voit | Son | Texte à l'écran (FR) | Anglais (référence) |
|---|---|---|---|---|---|---|
| C1 | 5 | Plan rapproché sur le rocher fendu, la 6e pierre au premier plan | Le flocon de la pierre ; sa branche longue pointe la fente | Vent d'altitude | — | — |
| C2 | 6 | Gros plan dans la fente | La main du personnage (ou un plan sans main) tire une boîte en fer ; le couvercle s'ouvre : le 3e morceau de carte | Raclement de métal, papier | — | — |
| C3 | 6 | Insert de la carte | Le 3e morceau se colle au-dessus des deux autres ; les six pierres s'allument une à une sur le papier ; la ligne pointillée continue vers le bord déchiré | Six petites notes | « Le chemin continue… plus haut. » | "The path goes on… higher up." |
| C4 | 8 | La caméra recule et descend près du sol | Autour du rocher : **trous dans la neige**, et des **traces de chenille de motoneige** toutes fraîches qui tournent autour du rocher | Silence ; puis, très loin, un **bourdonnement de moteur** | — | — |
| C5 | 6 | Plan bas qui suit les traces jusqu'à une bosse de la crête | Les traces passent la bosse et disparaissent vers l'autre versant | Le moteur s'éloigne et s'éteint | « Quelqu'un d'autre cherche. » | "Someone else is searching." |
| C6 | 4 | Retour derrière le personnage, face aux traces | — | Accord grave mais doux | « Fin du chapitre 5 — La légende du sommet » | "End of Chapter 5 — The Legend of the Summit" |

**Version courte (≈ 10 s)** : C3 (4 s) → C4 (3 s) → C6 (3 s).
**Mouvements réduits** : plans fixes reliés par des fondus ; pas de travelling en C5.
**Désactivée** : le morceau de carte s'affiche en insert fixe ; bannière « Des traces de motoneige toutes fraîches tournent autour du rocher. Quelqu'un d'autre cherche. » ; puis Marcel. Résumé : « Dans la fente du rocher, le troisième morceau de carte. Autour, des traces de motoneige toutes fraîches : quelqu'un d'autre cherche. »
**Après** : les traces de motoneige restent visibles (local) jusqu'à la fin de la session, puis disparaissent.

---

## 6. Trouvailles de Steve du chapitre 5

| Mission | Lieu | Texte de lieu |
|---|---|---|
| 5.1 | Entre les pages du carnet de Marcel | « Elle était glissée entre les pages du carnet de ronde. » |
| 5.2 | Sous la pierre 5, sur la crête | « Elle était coincée sous la pierre de la crête. » |
| 5.3 | Au fond de la fente du rocher | « Elle était tout au fond de la fente, là où personne n'avait cherché. » |
| 5.A | Derrière le comptoir du bar d'altitude | « Elle t'attendait derrière le comptoir du bar d'altitude. » |
| 5.S | Dans la neige, à côté de la dernière empreinte | « Elle dépassait de la neige, près de la dernière empreinte. » |

---

## 7. Secrets à ne pas montrer

- **Qui** conduit la motoneige (Darmont, chapitre 6) : aucun logo, aucune couleur de marque sur les traces ; aucun nom de clé `Darmont…` (utiliser `Ch05_SledTracks`).
- La **destination** de la ligne pointillée ; le mot « grotte » (chapitre 8), le mot « cristal » (chapitre 9).
- Le **sommet** : aucun plan ne le cadre ; aucune pierre n'y mène ; la 6e pierre est à bonne distance de l'endroit de la Lueur.
- Les raquettes de Steve (chapitre 9) : les nouvelles empreintes n'ont toujours aucun détail.
- Lina (chapitre 7) : non citée comme gardienne d'un morceau.

---

## 8. Demandes aux autres agents (via le Studio Director)

**Lead Luau** : ouverture du chapitre à « cabane achetée + chapitre 4 fini » ; 6 pierres = 6 découvertes serveur (≤ 8 m, comme B4), état gardé dans la progression de l'histoire (6 bits) ; la pierre 4 = le bit « site découvert » du grand chalet (`gc`), sans double compte ; le carnet du gardien de la cabane signale aussi les pierres non trouvées ; accessoires locaux `Ch05_RockBox`, `Ch05_SledTracks`, `Ch05_DugSnow`, `Ch05_NewPrints` ; cinématique `SledTracks` (sans voix) ; vérifier que la pierre 6 et la pierre 5 sont joignables au stick et que la Lueur reste **hors** de leur champ ; positions des pierres : tableau §3 (v1.1, proposées par l'Art) ; **pierre 4 = `Config/Summit.Cairn` (0 ; 514)**, pas une 2e pierre à (0 ; 505), qui serait à 1 m du point d'arrivée du sentier (`Summit.Arrival`, (0 ; 504)) ; pierres 5 et 6 hors du gabarit (relief du massif) : vérifier en Play l'accès au stick seul (passage en pente douce depuis le replat pour la 5) ; contrôle F1 et test 20 de `MODELES_STATION.md` sur les 6 positions.

**UI/UX** : onglet « Carte » : un flocon dont les branches s'allument (pierres trouvées) ; couverture du carnet « Carnet de ronde — Marcel » ; textes `Story.Ch05.*`, `Story.Stones.Found[1..6]`, `Story.Marcel.StoneHints[1..5]` (la 1 ajoutée en v1.1), `Story.Rumors.NewPrints` ; `Cinematic.SledTracks.*` FR et EN.

**Game & Economy** : aucune valeur nouvelle ; confirmer que la cabane (prix et condition dans `CONTENU_V1.md`) ouvre bien ce chapitre « avec les revenus des clients, sans farmer » (D13).

**Art** : plaque « flocon à branche longue » pour `MET_Landmark_Cairn_A` (6 variantes d'orientation, ou une plaque tournée par le code) ; rocher fendu ; boîte en fer (réutiliser celle du chapitre 3) ; décalques de traces de chenille de motoneige et de neige creusée ; couverture du carnet de ronde.
