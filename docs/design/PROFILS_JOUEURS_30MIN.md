# Les 30 premières minutes : un bon moment pour chaque façon de jouer

Propriétaire : game-economy-designer. Version 1.0, 2026-12-09.
**À valider par le créateur avant tout code.**

Demande du créateur (2026-12-09) : « Il y a plusieurs styles de gameplay. Il faut que tous soient agréables […]
sans leur dire d'obligatoirement aller ici, ici et là. »

**Base de départ.**
- **ACCUEIL_10_MIN v1.1**, validé par DEC-110 : Léa à 2:30, réparation en 3 étapes, choix A, B et C.
- La cinématique « L'héritage de Steve » de 45 s (DEC-109).
- Les 10 techniques de DEC-110, avec les précisions de `docs/reports/point-techniques-debut-2026-12-09.md` :
  - une seule clé de Steve sur le chemin ;
  - 5 secrets d'environ 10 s ;
  - une réparation jouée de 3 s ;
  - une navette de 15 à 20 clients.

Simulateur : `tools/validation/economy_player_profiles_sim.py` (35 contrôles, dont 1 qui échoue volontairement : voir
§7). Statut : **généré et exécuté localement**. Rien n'est codé, rien n'est vérifié en jeu.

---

## Résumé (à lire en premier)

**Ce qu'on a fait.** On a rejoué 9 façons de jouer, seconde par seconde, sur 30 min. Pour chacune, on a compté les
**temps morts** : les secondes où le joueur n'a rien d'agréable à faire. Par exemple : attendre devant une plaque,
rester à un guichet vide, errer sans rien de nouveau à voir.

**Ce qu'on a trouvé.**
1. **Ton pote avait raison de s'ennuyer.** L'attentiste passe **22 min sur 30** à attendre devant les plaques
   (1 346 s), en 17 attentes de plus de 20 s. La plus longue dure 2 min, avant la section 2 du télésiège. Les autres
   profils n'ont que 35 à 70 s de temps morts.
2. **Le lecteur d'histoire attend aussi** devant les étapes de la grande réparation : 2 min en tout (166 s).
3. **L'enfant qui ne lit pas** perd 4 min en distractions loin des plaques (256 s).
4. **Le joueur pressé saute tout l'accueil.** À son 1er retour, le gain hors ligne lui donne **563 €**. Il achète
   d'un coup tout le reste du Réveil et a le carnet à 7 min de jeu, au lieu de 13 à 14 min.
5. **Le décorateur n'a aucun décor avant 8:26** : les petits plus sont cachés jusqu'à la réparation.

**Ce qu'on propose.** 7 ajustements, plus 4 techniques de DEC-110 simulées. Résultats :
- **8 profils sur 9 ont au plus 42 s de temps morts sur 30 min**, sans aucun temps mort de plus de 16 s d'affilée ;
- **personne n'attend plus de 20 s devant une plaque** ;
- **l'enfant reste à 94 s** : avec 5 secrets seulement, ses dernières distractions ne trouvent plus rien. Il en
  faudrait 8 pour descendre à 49 s (§9).

Les 3 plus efficaces :
- **La jauge sur la plaque** : l'argent se remplit à vue, avec « dans 25 s ». L'attentiste passe de 1 346 s à 38 s.
- **Le joueur sert en priorité quand il est au guichet** : le caissier passe de 70 s à 42 s, l'optimiseur de 49 s à
  31 s.
- **L'aide pour l'enfant** (« Y aller » au bout de 20 s, et l'oiseau guide) : il passe de 256 s à 182 s, puis à 94 s
  avec les secrets.

**La navette** (2e « waouh ») : **une seule fois suffit**, aucun client ne repart.
- Après le carnet, le guichet sert 53 à 77 clients/min.
- 20 clients passent en 16 à 23 s, sous les 30 s de rafale prévues.
- **Léa seule** n'y arriverait pas : 20 clients d'un coup feraient partir 5 clients. Il ne faut donc **jamais** la
  faire venir avant le 2e guichet. Le carnet le garantit.

**Le coût pour l'économie est minime.**
- Léa ne bouge pas (2:26).
- La réparation avance de 12 s, le carnet de 17 s et la section 3 du télésiège de 25 s.
- Ce qui s'ajoute vient seulement des clients (D11) :
  - un pourboire de 0,20 € par client servi par le joueur, soit 14 € en 30 min ;
  - la navette, environ 218 €.

**Ce qu'on ne retient pas.**
- Les clients par groupes : ils allongent les guichets vides.
- Un petit achat de décor pendant l'attente : il est contraire à DEC-110 et n'a presque aucun effet.

**À trancher par toi (§9).**
- Le gain hors ligne pendant l'accueil (30 min au plus).
- Les 2 vestiges offerts.
- Le nombre de secrets : 5 ou 8.
- Le moment de la navette.
- Le moment de la fin de chapitre.

---

## 1. Comment on a mesuré

### 1.1 Une seconde est « agréable », « neutre » ou « morte »
| Agréable | Neutre | Morte |
|---|---|---|
| Acheter (4 s) | Marcher vers un but | Attendre devant une plaque |
| Encaisser un client soi-même (dans les 4 s) | Chercher la plaque suivante avec le faisceau | Rester à un guichet vide |
| Regarder une cinématique, lire une ligne de Steve | Attendre devant une plaque payable dans 20 s au plus, si la jauge le montre | Errer sans rien de nouveau |
| Explorer tant qu'il reste du nouveau | Regarder Léa servir, voir un client arriver dans les 8 s | Être distrait loin de tout (l'enfant) |
| Poser un décor, inspecter un secret | | |

Le joueur passif, quand il est absent, n'est compté nulle part.

### 1.2 Le modèle (hypothèses écrites)
- **Avant le carnet** : même physique que `economy_onboarding_sim.py`. On a vérifié l'écart : Léa à 4 s près,
  réparation à 6 s, carnet à 7 s. La cinématique compte 45 s au lieu de 21 s.
- **Après le carnet** : on prend la recette du joueur central (`economy_upgrades_sim.py`), décalée de l'avance ou
  du retard du profil. Le joueur achète dans le catalogue des améliorations, le moins cher d'abord, et il épargne pour
  les sections du télésiège.
- **Pas comptés** (chiffres prudents) : boosts gratuits (Fête, vitesse), coffres, cadeaux de retour.
- **Hypothèses à mesurer en Play** :
  - à pied, 3 min de choses nouvelles à voir dans la vallée, 7 min avec les curiosités ;
  - à ski après le carnet, 5 min de nouveauté, 10 min avec les pistes à découvrir ;
  - environ 10 s par secret ;
  - un enfant met 8 s à trouver la plaque suivante et se laisse distraire 30 s, une fois sur 4 ;
  - après le carnet, rester au guichet est compté agréable (environ 24 clients/min).
- Les chiffres servent à **comparer des versions entre elles**, pas à prédire chaque seconde.

---

## 2. Les 9 profils

| Profil | Ce qu'il fait | Ce qui le motive | Ce qui l'ennuie |
|---|---|---|---|
| **L'attentiste** (vu chez ton pote) | Se poste devant la plaque suivante et attend que l'argent monte. | Acheter « la grosse chose » qu'il vise. Voir l'objectif se rapprocher. | Ne pas savoir combien de temps il reste. Rien qui bouge pendant l'attente. |
| **L'optimiseur** (toi) | Achète dès qu'il peut ce qui fait rentrer plus d'argent ; sinon il aide au guichet. | Voir ses rentrées grimper. | Avoir l'argent sans rien d'utile à acheter. Un guichet où Léa fait tout. |
| **Le caissier** | Reste au guichet à encaisser. Il part acheter seulement quand il a de quoi payer 2 plaques. | Le geste d'encaisser, le « +5 € », le son de caisse. | Un guichet vide. Léa qui lui « vole » les clients. |
| **L'explorateur** | Part 90 s se balader, revient acheter, repart. | Découvrir la vallée, les vestiges, les animaux ; skier. | Revoir ce qu'il a déjà vu. |
| **Le lecteur d'histoire** | Suit le faisceau et la quête, lit chaque ligne de Steve. | Savoir ce qui est arrivé à Steve ; finir la quête. | Une étape de quête trop chère : il attend devant. |
| **Le décorateur** | Achète d'abord le décor et l'apparence ; pose et déplace ses objets. | Rendre sa station belle. | Rien à poser pendant longtemps. |
| **Le pressé** (téléphone) | Sessions de 5 min, 3 h d'absence entre deux : 6 sessions pour 30 min de jeu. | Une victoire par session. | Une session sans progrès visible. |
| **L'hésitant** (enfant de 9 à 14 ans, ajouté) | Ne lit pas ; met du temps à trouver la plaque suivante ; se laisse distraire. | Bouger, voir des choses réagir. | Ne pas savoir où aller. |
| **Le passif** (AFK, ajouté) | Embauche Léa, puis laisse tourner le jeu 15 min sans y toucher. Roblox le déconnecte au bout de 20 min sans rien faire. | Revenir à un tas d'argent. | Revenir sans rien trouver, ou avoir perdu des clients. |

Deux profils ne sont pas simulés :
- le **collectionneur**, qui veut trouver les 5 secrets ; les ajustements S et E le servent ;
- le **joueur social**, qui visite les vallées voisines. Rien ne doit exiger un autre joueur (D1).

**À retenir.** Avant le carnet, il n'y a qu'une plaque visible par voie. **Tous les profils achètent donc les mêmes
choses, dans le même ordre.** Ils ne diffèrent que par le **moment** de l'achat et par **ce qu'ils font entre deux
achats**. C'est exactement ce que tu as vu : la même partie, vécue de deux façons.

---

## 3. Ce qui se passe aujourd'hui (simulé)

Temps morts sur 30 min, en secondes. Entre parenthèses, le plus long temps mort d'affilée.

| Profil | Config actuelle | Accueil v1.1 sans ajustement | Principale cause (v1.1) |
|---|---|---|---|
| L'attentiste | 1 331 (115) | **1 346 (123)** | 17 attentes de plus de 20 s devant les plaques, dont 2:03 avant la section 2 du télésiège et 1:41 avant la section 3 |
| L'optimiseur | 20 (4) | 49 (9) | guichet vide entre 1:12 et 2:26, pendant qu'il épargne 30 € pour Léa |
| Le caissier | 22 (3) | 70 (15) | guichet vide : Léa sert avant lui |
| L'explorateur | 32 (16) | 35 (16) | plus rien de nouveau à pied dès 5:03 ; il rentre au guichet |
| Le lecteur d'histoire | 16 (4) | **166 (55)** | 119 s devant les étapes de la réparation (pylône, câble) |
| Le décorateur | 14 (4) | 49 (9) | 1er décor à 8:26 seulement (petits plus cachés jusqu'à la réparation) |
| Le pressé | 15 (4) | 46 (9) | **563 € hors ligne au 1er retour** : carnet à 7:06 de jeu, l'accueil est sauté |
| L'hésitant | 240 (30) | **256 (30)** | 240 s de distractions loin des plaques |
| Le passif | 18 (4) | 36 (9) | aucun client perdu pendant son absence ; il revient à 18:00 avec 463 € |

L'accueil v1.1 a un peu plus de temps morts que la Config actuelle, pour deux raisons :
- l'encaissement à la main prend 2,5 s (choix B) ;
- Léa coûte 30 € à 2:26, au lieu d'arriver après 20 petits achats.

C'est le prix d'un début plus lisible, et les ajustements du §4 le compensent.

Repères de l'accueil v1.1 (optimiseur, simulé) :
- Léa à 2:26 ;
- 1re amélioration à 2:57 ;
- réparation 3/3 à 8:26, puis 45 s de cinématique ;
- carnet à 13:42 ;
- sections du télésiège à 15:07, 17:14 et 27:46.

---

## 4. Les ajustements

### 4.1 Effet de chacun, seul (accueil v1.1)
Temps morts sur 30 min : avant → avec l'ajustement seul.

| Code | Ajustement | Effet mesuré | Coût pour l'économie (optimiseur) | Qui le code |
|---|---|---|---|---|
| **J** | **Jauge sur la plaque.** L'argent s'y remplit à vue, avec « dans 25 s ». Au-delà de 20 s, le joueur sait qu'il peut aller ailleurs. Le « petit aperçu fantôme » du point-techniques §4 s'y ajoute bien. | **Attentiste 1 346 → 38** ; lecteur d'histoire 166 → 47 | aucun | ui-ux (jauge et texte sur le panneau) ; Lead (temps estimé sur les recettes des 60 dernières secondes) |
| **G** | **Le patron sert en priorité.** Quand le joueur est au guichet, il sert le client et Léa prend le surplus. **Pourboire de 0,20 €** par client servi à la main après Léa, avec « Merci patron ! » (point-techniques §8). | **Caissier 70 → 42** ; optimiseur 49 → 31 ; pressé 46 → 31 ; décorateur 49 → 31 | +14 € en 30 min ; réparation −12 s ; carnet −17 s | Lead (`CounterService`) ; économie (valeur du pourboire) |
| **S** | **5 secrets** près du départ (DEC-110 n° 9, point-techniques §5), environ 10 s chacun, sans argent. | Hésitant 256 → 131 ; lecteur d'histoire 166 → 131 ; attentiste 1 346 → 1 296 ; optimiseur 49 → 42 | aucun | narrative-designer ; Art ; Lead ; ui-ux (page « Trouvailles ») |
| **H** | **Aide « Y aller »** si aucun achat depuis 20 s alors que la plaque est payable. | **Hésitant 256 → 182** | aucun | ui-ux (le bouton existe déjà) |
| **B** | **L'oiseau guide** (DEC-110 n° 4). L'enfant trouve la plaque en 5 s au lieu de 8 s, et l'oiseau vient le chercher au bout de 15 s. | **Hésitant 256 → 183** | aucun | Art (oiseau) ; Lead (trajet) ; ui-ux (réglage) |
| **E** | **Curiosités de la vallée** : vestiges à inspecter, animaux, puis pistes à découvrir à ski. | **Explorateur 35 → 16** ; avec les secrets, nouveauté à pied jusqu'à 12:53 au lieu de 5:03 | aucun | narrative-designer ; Art ; Lead |
| **D** | **2 vestiges de Steve offerts à poser** : un banc et une lanterne, sans effet d'argent. | Décorateur 49 → 43 ; **1er décor à 2:27 au lieu de 8:26** | aucun | Lead ; Art (modèles existants) |
| **O** | **Hors ligne pendant le Réveil** : l'absence compte **30 min au plus** au lieu de 2 h, jusqu'au carnet. | Pressé : 1er retour 563 € → 141 €, carnet 7:06 → 10:21 de jeu | moins d'argent pour le pressé avant le carnet ; rien après | économie (Config) ; Lead (`OfflineRules`) |
| **W** | **La réparation se joue** (DEC-110 n° 1) : maintien de R2 pendant 3 s, pylônes qui s'allument. | Un pic de plaisir de 3 s ; temps morts presque inchangés | aucun | Lead ; ui-ux ; Art |
| **M** | **La navette** (DEC-110 n° 6) : 20 clients d'un coup, **2 min après la section 2 du télésiège** (vers 18:55-21:40, jamais avant 15:00 ni après 25:00). | Aucun client perdu (§4.3) | **+218 €**, environ 40 s de recette ; section 3 −17 s | Lead (`VisitorService`) ; Art (navette) ; son |
| N | Variante du Studio : la navette à l'achat de la « grande navette » (Transport 5, 169 €), au plus tard à 25:00. | Mêmes temps morts. Mais **seul le pressé achète cette pastille avant 30 min** (19:09). Pour les 8 autres profils, c'est toujours 25:00. | +250 € ; section 3 −2 s | idem |
| R | Clients par groupes de 3 (même moyenne). **Non retenu.** | **Pire partout** : optimiseur 49 → 157, caissier 70 → 138 | réparation +18 s | — |
| P | Un petit achat de décor pendant une attente. **Non retenu.** | Presque nul (attentiste 1 346 → 1 349) | réparation +16 s | — (contraire à DEC-110 : avant la réparation, seulement des plaques qui apprennent une base) |

Sur le pourboire :
- à 0,50 €, la réparation avançait de 23 s, au-delà de la tolérance de ±15 s ;
- sans aucun pourboire, les temps morts sont les mêmes. Il ne sert qu'à donner une raison d'aller au guichet (« l'action
  directe rapporte plus que l'automatisation »), en plus de l'XP ×3 des clients servis à la main.

### 4.2 Classement par effet et par coût
| Rang | Ajustement | Effet | Coût de travail | Coût pour l'économie |
|---|---|---|---|---|
| 1 | **J** jauge sur la plaque | très fort (attentiste −97 %, histoire −72 %) | faible : une jauge et un texte | nul |
| 2 | **G** le patron sert en priorité | fort (caissier −40 %, optimiseur −37 %) | faible : l'ordre de service au guichet | très faible |
| 3 | **O** hors ligne plafonné pendant le Réveil | fort pour le pressé (il ne saute plus l'accueil) | très faible : une valeur et une règle | négatif (moins d'argent) |
| 4 | **H** « Y aller » au bout de 20 s | moyen (hésitant −29 %) | très faible | nul |
| 5 | **S** 5 secrets | moyen (hésitant −49 %, histoire −21 % seuls ; avec les autres, ils ferment les derniers trous) | moyen : 5 objets, textes, inspection | nul |
| 6 | **D** 2 vestiges à poser | faible en secondes, fort pour le décorateur (son 1er décor arrive 6 min plus tôt) | faible | nul |
| 7 | **B** l'oiseau guide | moyen (hésitant −29 %) ; il double H | moyen (Art) | nul |
| 8 | **E** curiosités de la vallée | moyen (explorateur −54 %) | moyen à fort (contenu) | nul |
| 9 | **M** la navette | le « waouh », sans aucune perte | moyen | +218 € payés par les clients (D11) |
| 10 | **W** la réparation qui se joue | du plaisir, sans gain en temps morts | faible | nul |

### 4.3 La navette : Léa suffit-elle ?
Pire cas : 20 clients d'un coup. Patience : 60 s, plus 10 s par amélioration « Amabilité » ou « Confort de la file ».

| Profil | Heure (variante M) | Joueur au guichet | Clients perdus | Perdus sans le joueur | Attente max | Patience | Guichet (clients/min) | Rafale de caisse | Argent en plus |
|---|---|---|---|---|---|---|---|---|---|
| Optimiseur | 18:55 | oui | 0 | 0 | 15 s | 90 s | 77 | 16 s | 218 € |
| Explorateur | 21:37 | non | 0 | 0 | 22 s | 80 s | 53 | 23 s | 226 € |
| Pressé | 15:44 | oui | 0 | 0 | 15 s | 100 s | 77 | 16 s | 218 € |
| Passif | 25:00 | oui | 0 | 0 | 15 s | 60 s | 77 | 16 s | 188 € |

**Tests de résistance**

| Cas | Clients perdus | Attente max | Navette servie en |
|---|---|---|---|
| Navette dès le carnet (13:29), sans le joueur et sans amélioration de patience | **0** | 22 s pour 60 s de patience | 23 s (guichet à 53 clients/min, contre 14 arrivées/min) |
| **Léa seule** (1 guichet sans équipement, 15/min), 20 clients | **5** | 60 s | 60 s |
| Léa seule, 15 clients | 0 | 59 s, à la limite | 60 s |

**Réponse.** **Un seul voyage suffit**, à condition que la navette arrive **après le carnet** : à ce moment, il y a 2
guichets, la caisse et le terminal. Les 30 s de rafale de caisse sont tenues : 16 à 23 s.

Avant le 2e guichet, Léa seule ne suffirait pas. Il ne faut **jamais** déclencher la navette avant le carnet.

**Le moment.** Je recommande **M : 2 min après la section 2 du télésiège**, vers 19 min.
- La règle N (« à l'achat de la grande navette ») tombe en pratique toujours à 25:00, et les joueurs qui partent
  avant ne voient jamais le « waouh ».
- M arrive en plein milieu de la fenêtre 15-30 min, juste quand commence l'épargne de la section 3.

---

## 5. Les 10 techniques de DEC-110, profil par profil

| N° | Technique (précisions du point-techniques) | Profils servis | Temps morts comblés | Simulée ? |
|---|---|---|---|---|
| 1 | La réparation se joue : 3 s de maintien sur R2 vers 8:20 | lecteur d'histoire, optimiseur, hésitant | aucun en secondes ; c'est un pic de plaisir juste avant la cinématique | oui (W) |
| 2 | **Un seul souvenir** : la clé de Steve, sur le chemin obligatoire vers 0:16 (3 s d'inspection) | lecteur d'histoire, hésitant (il ne peut pas la rater) | aucun : elle est sur le chemin, elle n'occupe pas une attente. Elle donne du sens à la réparation et à la cinématique | non (3 s, sans effet sur les temps) |
| 3 | Fin de chapitre vers 30 à 40 min : récompense et lettre scellée | tous, surtout le lecteur d'histoire et le pressé | l'épargne de la section 3 du télésiège (jusqu'à 1:41 sans achat pour l'attentiste sans jauge) | moment seulement (voir plus bas) |
| 4 | Oiseau guide en plus du faisceau | hésitant ; explorateur (il montre le retour) | distractions de l'enfant (256 → 183 s) | oui (B) |
| 5 | Sons et vibrations à chaque action | caissier (chaque « ding »), attentiste (la jauge qui monte) | ils rendent agréables les **secondes neutres** : 1 027 s chez l'attentiste avec les ajustements | non (ni temps ni argent) |
| 6 | 2e « waouh » : navette de 15 à 20 clients, 30 s de rafale de caisse | tous ; caissier et optimiseur au guichet | le creux d'épargne entre les sections 2 et 3 du télésiège | oui (M et N), §4.3 |
| 7 | La station se réveille à chaque achat | optimiseur, décorateur, attentiste (grâce à l'aperçu fantôme) | chaque achat devient visible : 83 à 156 en 30 min selon le profil | non |
| 8 | Le télésiège de Steve visible au loin, caméra de 2 s vers 1:00 | explorateur (un but), lecteur d'histoire | il donne une direction à la balade | non (2 s) |
| 9 | 5 secrets à moins de 60 studs du départ, environ 10 s chacun, sans argent | **attentiste**, explorateur, hésitant | les attentes devant la plaque, les guichets vides, les distractions de l'enfant | oui (S) |
| 10 | Clients chaleureux (1 sur 6 parle ; « Merci patron ! ») | caissier, optimiseur | les secondes au guichet | non |

**Fin de chapitre (n° 3).** Je propose de la placer à la **section 3 du télésiège de Steve**. C'est déjà l'ouvreur du
palier 2 de la courbe B.

Moments simulés avec les ajustements :

| Profil | Section 3 |
|---|---|
| Pressé | 24:34 |
| Optimiseur | 27:21 |
| Caissier | 27:45 |
| Explorateur | 27:54 |
| Hésitant | 28:03 |
| Décorateur | 28:52 |
| Passif | après 30:00 |

C'est un peu avant la fenêtre de 30 à 40 min.

Récompense, sans argent de plus :
- une **Fête** de 3 min et une **Vitesse** : la fin de chapitre en donne déjà (ARBRE §3.2) ;
- la **lettre scellée** de Steve.

Le GDD place aujourd'hui la section 3 au **début** du chapitre 3 (§9).

---

## 6. Le plan des 30 premières minutes (avec les ajustements)

**Règle d'or : on ne force jamais.** Le faisceau et l'oiseau montrent la plaque suivante. Tout le reste est
facultatif : les secrets, la quête, le guichet, la balade. Chaque profil trouve son plaisir à côté du chemin.

### 6.1 Ce qui guide chacun, sans contrainte
| Profil | Ce qui le guide | Ce qui le récompense |
|---|---|---|
| Attentiste | La **jauge** et « dans 25 s » ; l'aperçu fantôme de ce qu'il va gagner ; un **secret** qui scintille à moins de 20 studs pendant qu'il attend | La plaque s'allume quand la jauge est pleine : son, vibration, la station qui se réveille |
| Optimiseur | Le faisceau ; le « +€/min » de chaque achat | Ses rentrées qui grimpent ; la navette |
| Caissier | L'anneau au-dessus du guichet ; Léa qui lui laisse le client | « +5 € » et pourboire, « ding », « Merci patron ! », la rafale de la navette |
| Explorateur | Le télésiège visible au loin ; l'oiseau ; les secrets et les curiosités | Trouvailles du carnet (« 3 / 5 »), animaux, pistes à découvrir à ski |
| Lecteur d'histoire | La carte de quête ; la clé de Steve ; la jauge sur l'étape de quête | Les lignes de Steve, la réparation jouée avec la clé, la cinématique, la lettre scellée |
| Décorateur | La 1re amélioration du guichet (2:57) ; les 2 vestiges à poser | Le décor qui se débloque à la réparation ; le mode construction après le carnet |
| Pressé | Une victoire claire par session ; le chiffre réel du gain hors ligne | Une petite rafale d'achats au retour, sans sauter l'accueil (O) |
| Hésitant | L'oiseau ; « Y aller » au bout de 20 s | Les secrets trouvés « par hasard » quand il s'éloigne |
| Passif | Rien à faire : la station tourne avec Léa | 463 € au retour à 18:00, sans aucun client perdu |

### 6.2 Les frises (simulées, accueil v1.1 avec les ajustements recommandés)
| Profil | 0-3 min | 3-10 min | 10-15 min | 15-30 min | Temps morts (avant → après) |
|---|---|---|---|---|---|
| **Attentiste** | 8 achats ; Léa 2:23 ; 1re amélioration 2:51 | Réparation 3/3 à 8:14 ; il attend avec la jauge ou visite un secret | Carnet 13:28 ; section 1 à 14:57 | Section 2 à 17:08 ; navette 19:08 ; section 3 à 27:21 | 1 346 → **35 s** (plus long : 12 s) |
| **Optimiseur** | 8 achats ; Léa 2:26 ; 1re amélioration 2:57 | Réparation 8:14 ; 35 achats à 10:00 | Carnet 13:25 ; section 1 à 14:50 | Section 2 à 16:55 ; navette 18:55 ; section 3 à 27:21 ; 91 achats | 49 → **31 s** (8) |
| **Caissier** | 6 achats ; Léa 3:07 (il encaisse d'abord) | Réparation 8:51 | Carnet 13:51 | Section 2 à 17:18 ; navette 19:18, il est au guichet ; section 3 à 27:45 | 70 → **42 s** (15) |
| **Explorateur** | 7 achats ; Léa 2:45 ; 1re balade | Balades et achats en alternance ; réparation 10:05 | Plus rien de nouveau à pied à 12:53 ; carnet 14:59 et les skis | Pistes à découvrir jusqu'à 27:30 ; navette 21:37 ; section 3 à 27:54 | 35 → **32 s** (16) |
| **Lecteur d'histoire** | 8 achats ; la clé de Steve ; carte de quête à 3:00 | Réparation jouée avec la clé, cinématique 8:14 | Carnet 13:25 | Lignes de mission ; section 3 et lettre scellée à 27:25 | 166 → **29 s** (8) |
| **Décorateur** | 1re amélioration 3:10 ; 2 vestiges posés | Le décor s'ouvre à la réparation (8:17) | Carnet 14:35 : mode construction | Il pose et déplace ; section 3 à 28:52 | 49 → **29 s** (8) ; 1er décor 8:26 → 2:27 |
| **Pressé** | Session 1 : Léa 2:26, 1re amélioration | Session 2 : 143 € hors ligne, réparation 6:04 | Session 3 : carnet 10:21 | Sessions 4 à 6 : 4 200 à 6 700 € hors ligne par retour, après le carnet ; navette 15:44 ; section 3 à 24:34 | 46 → **31 s** (8) |
| **Hésitant** | 7 achats ; Léa 2:44 (au lieu de 2:59) | Réparation 8:34 (au lieu de 9:13) ; secrets trouvés en se perdant | Carnet 14:01 | Section 3 à 28:03 | 256 → **94 s** (15) ; 49 s avec 8 secrets |
| **Passif** | 8 achats ; Léa 2:26 | Absent de 3:26 à 18:00 | Absent | Retour avec 463 € : rafale, réparation 18:44, carnet 21:53, navette 25:00 | 36 → **31 s** (8) |

Le détail est dans le simulateur : plaque par plaque, argent en poche minute par minute, cause de chaque temps mort.
Commande : `py -3 -I -X utf8 tools/validation/economy_player_profiles_sim.py -v` (ou `--profil attentiste`).

---

## 7. Cibles et critères d'acceptation (testables)

Contrôlés par le simulateur, sur l'accueil v1.1 avec les ajustements recommandés J, G, S, E, D, B, H, W, M et O :
1. Chaque profil, sauf le passif, a **au plus 60 s** de temps morts sur 30 min et **aucun temps mort de plus de 30 s
   d'affilée**.
   - **Échoue pour l'hésitant (94 s)** avec 5 secrets. Il passe avec 8 secrets (49 s).
   - Le contrôle reste en échec tant que tu n'as pas tranché (§9).
2. **Aucune attente de plus de 20 s** devant une plaque, pour tous les profils.
3. Pour l'optimiseur, les grands repères bougent peu :
   - Léa et la réparation à ±15 s ;
   - le carnet à ±30 s ;
   - la section 3 du télésiège à ±60 s.
4. Les pourboires restent sous 5 % des recettes du caissier.
5. Aucun client perdu pendant l'absence du passif ni pendant la navette.
6. Le décorateur a sa 1re satisfaction (décor ou apparence) avant 3:00.

À vérifier en Play (`_DEV`, entonnoir de DEC-107 G enrichi) :
- [ ] **Jauge** : au-dessus de chaque plaque qu'on ne peut pas encore payer, l'argent se remplit, avec « dans N s ».
  N se recalcule toutes les 2 s et reste à ±5 s du temps réel quand la recette ne change pas.
- [ ] **Patron prioritaire** : le joueur est sur le tapis et Léa est embauchée. Tant qu'un seul client attend, c'est
  le joueur qui le sert. « +0,20 € » s'affiche, crédité comme « Customer », ×2 pendant la Fête.
- [ ] **Secrets** : 5 secrets à moins de 60 studs du départ, dont au moins 2 visibles depuis les plaques 4 à 7. Chacun se
  trouve une seule fois (drapeau sauvegardé) et ne rapporte aucun argent.
- [ ] **Navette** : une seule fois, après le carnet, entre 15:00 et 25:00. Le compteur `counterLeft` reste à 0 pendant
  les 3 min qui suivent, et les 20 clients sont servis en 30 s au plus.
- [ ] **Hors ligne pendant le Réveil** : une absence de 3 h avant le carnet compte 30 min au plus. Après le carnet,
  c'est 2 h comme aujourd'hui.
- [ ] **Entonnoir à ajouter** (proposition à l'analyste-statistiques et au Lead), en secondes :
  - temps passé devant une plaque sans acheter ;
  - temps à un guichet vide ;
  - secrets trouvés ;
  - gain hors ligne au 1er retour.

  On saura ainsi quels profils existent vraiment, et dans quelle proportion.

---

## 8. Limites

- **Le modèle n'est pas le jeu.**
  - Les budgets de nouveauté et la durée des secrets sont des hypothèses.
  - Après le carnet, rester au guichet est compté agréable. C'est généreux et il faut le mesurer.
- **Après le carnet**, la recette suit la courbe du joueur central. Les écarts entre profils sont donc surtout des
  décalages dans le temps.
- Les sons, les vibrations, les répliques des clients et la station qui se réveille ne se chiffrent pas. Ils rendent
  agréables les secondes neutres.
- Les boosts gratuits ne sont pas comptés : tous les temps sont prudents.

---

## 9. Points à signaler au Studio Director (avant tout code)

1. **Gain hors ligne pendant le Réveil (O).** On compte 30 min d'absence au plus avant le carnet, au lieu de 2 h. Cela
   change l'application de DEC-066 : **accord du créateur nécessaire.** Sans O, le pressé reçoit 563 € à son 1er retour
   et passe la grande réparation et Léa en une seule rafale.
2. **Les 2 vestiges offerts (D).** Ce ne sont ni des plaques ni des achats, mais ils arrivent avant la réparation.
   DEC-110 veut « seulement des plaques qui apprennent une base » avant la réparation. Deux possibilités :
   - les offrir à Léa (2:26) ;
   - les offrir avec la 1re amélioration du guichet (2:57), qui apprend « embellir ». C'est la variante sûre.

   **Au créateur de choisir.**
3. **5 secrets ou 8 ?** Avec 5 secrets (point-techniques), l'enfant garde 94 s de temps morts, au-dessus de la cible de
   60 s. Avec 3 secrets de plus, il tombe à 49 s. L'oiseau qui vient le chercher au bout de 10 s au lieu de 15 s ne
   suffit pas seul (71 s). Tous les autres profils sont dans la cible avec 5 secrets.
4. **Le moment de la navette.** La règle « à l'achat de la grande navette » (Transport 5, 169 €) donne en pratique
   toujours 25:00 : seul le pressé l'achète avant 30 min. Je recommande **2 min après la section 2 du télésiège**
   (vers 19 min), toujours après le carnet. Un seul voyage suffit (§4.3).
5. **Fin de chapitre (n° 3).**
   - DEC-110 la veut vers 30 à 40 min.
   - La section 3 du télésiège tombe entre 24:34 et 28:52 selon le profil.
   - Le GDD la place au début du chapitre 3.

   Il faut décider quel chapitre se termine là, avec le narrative-designer.
6. **La cinématique de la réparation dure 45 s** (DEC-109). ACCUEIL_10_MIN v1.1 compte encore 21 s, avec le cadeau et
   la patience à 8:45. Avec 45 s, ils passent vers 9:10, et le carnet glisse de 7 s. Rien n'est bloquant.
7. **L'épargne des sections 2 et 3 du télésiège**, après le carnet, peut durer 2 min sans achat (attentiste sans
   jauge). La jauge et la navette la comblent. Je ne change aucun prix ici.
8. **Récompenses quotidiennes et calendrier** : je n'y ai pas touché, un autre agent s'en occupe. Le seul lien est le
   20 € du jour 1 (choix A de DEC-110) : il est donné à la fin de l'accueil, ou au 2e retour pour le pressé.
