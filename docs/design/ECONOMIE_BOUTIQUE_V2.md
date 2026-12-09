# Économie de la boutique V2 : coffres, éclats, boutique du jour, album, quêtes, visiteurs légendaires, courses, skis

Propriétaire : game-economy-designer · Relecteur : lead-luau-developer · Dernière mise à jour : 2026-12-09 · Statut : **proposée, simulée** (`tools/validation/economy_shop_v2_sim.py`, 48/48 contrôles). Rien n'est codé.

Remplace le document `ECONOMIE_BOUTIQUE_V2.md` que Gemini n'a pas livré (lot G0 de `docs/gemini/PLAN_INTEGRATION_V2.md`). Cadre : **DEC-089** (coffres en argent du jeu, jamais en Robux pour l'instant ; chances affichées ; 8 raretés ; doublons → éclats → objet choisi ; skis avant les courses), D11 (aucun bonus ni multiplicateur vendu, primes minoritaires, plafond 35 %), DEC-009 (cosmétique seulement), **DEC-087** (une variante garde exactement la beauté de l'objet gratuit), DEC-043 (rythme constant), DEC-065 (sauvegarde 24 Ko), Audit « Boutique et fidélisation » (règles des coffres). Sources narratives : `docs/narrative/QUETES_V2.md`, `docs/narrative/CLIENTS_VIP_V2.md`.

---

## 0. En bref

- **4 coffres** à prix fixe en euros du jeu : pin 500 €, alpin 1 500 €, sommet 4 500 €, aurore 12 000 €, mis en vente au fil de la partie (1 000e client, 4 000e client, hôtel, 30 000e client). Chacun coûte **0,8 à 3 min de revenu** quand il arrive.
- **8 raretés**, **55 objets** au lancement, uniquement des apparences. Chances entières sur 10 000, affichées en % (total 100 %). **Pitié** affichée (« Épique ou mieux garanti au plus tard au 10e coffre alpin »). Doublon → **éclats** ; 4 doublons d'une rareté = l'objet voulu à l'atelier.
- **Coffre gratuit** : un coffre par cadeau du jour (pin, alpin le jour 5, sommet le jour 7), plus quêtes, visiteurs, chapitres, Guide, courses. Un joueur qui n'achète rien a **55 % de la collection en 4 semaines** (1 h par jour) et **tout en un an**.
- **Boutique du jour** : 6 vitrines, offre **-25 %** sur un Légendaire (Mythique le dimanche), **aucun compte à rebours** ; chaque objet revient en **28 jours au plus**. **Album** : pages complètes → coffres et éclats, **jamais d'argent**.
- **La marge D11 est presque pleine** : les primes déjà en jeu (trouvailles, cadeau du jour, objectifs, Guide) font déjà **27 %** de l'argent gagné à 1 h par jour, **35 %** à 30 min par jour. Donc : **quêtes du jour sans argent** (XP, éclats, coffre), argent seulement aux **quêtes de la semaine** (2, 3, 5 min), aux **visiteurs** (1 à 2 min, 1re fois seulement) et aux **courses** (0,5 / 1 / 2 min, 1re médaille seulement). Total des nouvelles primes : **5,2 %** des recettes (1 h par jour), part des primes au plus **28,8 %**.
- **Skis du joueur** : offerts par Marcel à la fin du chapitre 2 (≈ 38 min), **gratuits**, **70 à 92 min avant les courses** (chapitre 5, pistes du haut).

---

## 1. Courbe de revenu de référence (la même que toutes les simulations)

`economy_upgrades_sim.income` : table v4 avant 25 min, puis 393 € × (t / 25)^0,9 par minute (central ; prudent 0,7 ; rapide 1,1). Moments lus dans `economy_v1_content_sim` (Config actuelle).

| Moment (central) | 25 min | 40 min | 1 h | 1 h 30 | 2 h | 3 h | 4 h | 6 h | 8 h | 10 h |
|---|---|---|---|---|---|---|---|---|---|---|
| Revenu clients (€/min) | 393 | 600 | 864 | 1 245 | 1 613 | 2 323 | 3 009 | 4 334 | 5 615 | 6 864 |

Repères : 1 000e client 40 min 26 ; école ouverte 1 h 29 ; 4 000e client 1 h 34 ; cabane (chapitre 5) 1 h 57 ; hôtel 2 h 42 ; 30 000e client 5 h 29 ; hôtel niv. 2 7 h 30.

---

## 2. Coffres

### 2.1 Raretés et catalogue (55 objets)

| Rang | Rareté (affichée) | Id code | Objets | Valeur de référence | En boutique du jour |
|---|---|---|---|---|---|
| 1 | Basique | `Basic` | 12 | 300 € | oui |
| 2 | Commun | `Common` | 12 | 800 € | oui |
| 3 | Rare | `Rare` | 10 | 2 500 € | oui |
| 4 | Épique | `Epic` | 8 | 7 500 € | oui |
| 5 | Légendaire | `Legendary` | 6 | 20 000 € | offre du jour (-25 %) |
| 6 | Mythique | `Mythic` | 4 | 50 000 € | offre du dimanche (-25 %) |
| 7 | Céleste | `Celestial` | 2 | (120 000 €) | jamais |
| 8 | Aurore | `Aurora` | 1 | (300 000 €) | jamais |

- **Nom de la 8e rareté** : « Aurore » au lieu de « Lueur bleue » (Gemini) : la Lueur est le secret des chapitres 8 à 10 (bible §12). Voir point créateur n° 3.
- **Catégories** (6) : décor (variantes des décorations gratuites : bancs, sapins, lampadaires, transats, bonhommes de neige), façades (variantes d'apparence des bâtiments), tenues (avatar), skis (apparence des skis du joueur), effets (traces de ski, feux de la Fête, illuminations), enseignes et drapeaux (portique, drapeaux de piste). Répartition par catégorie : à l'Art (≈ 9 par catégorie). Aucune activité absente du lancement (pas de snowboard, parapente, pêche). Aucun nom de marque (DEC-050).
- **Règle DEC-087 / D11 (non négociable)** : un objet de coffre est **une apparence d'un objet gratuit** et en garde **exactement** les effets : même beauté, même plafond, même satisfaction, même place. Des skis de coffre vont **à la même vitesse** que les skis offerts (courses équitables). Aucun objet de coffre n'existe sans son équivalent gratuit.
- **Exclusifs (hors coffres et hors boutique)** : souvenir de chaque visiteur légendaire, trophée d'or de chaque course, objet de fin de chapitre (plan Ultra point 7). Ils ne comptent pas dans les 55.

### 2.2 Les 4 coffres : prix et moment de vente

Prix fixes (simples à comprendre) ; chaque coffre n'est **mis en vente** qu'à son moment, mais on peut en **recevoir** plus tôt (cadeau du jour, quêtes).

| Coffre | Id | Prix | En vente dès | Prix en minutes de revenu (central) à l'ouverture · 1 h · 2 h · 3 h · 6 h · 10 h | Prudent / rapide à l'ouverture |
|---|---|---|---|---|---|
| Coffre en pin | `Pine` | 500 € | 1 000e client (40 min) | 0,83 · 0,58 · 0,31 · 0,22 · 0,12 · 0,07 | 0,90 / 0,76 |
| Coffre alpin | `Alpine` | 1 500 € | 4 000e client (1 h 34) | 1,16 · — · 0,93 · 0,65 · 0,35 · 0,22 | 1,40 / 0,98 |
| Coffre du sommet | `Summit` | 4 500 € | hôtel fini (2 h 42) | 2,12 · — · — · 1,94 · 1,04 · 0,66 | 2,75 / 1,70 |
| Coffre de l'aurore | `Glow` | 12 000 € | 30 000e client (5 h 29) | 3,00 · — · — · — · 2,77 · 1,75 | 4,14 / 2,28 |

Les prix deviennent légers en fin de partie : c'est voulu, la collection devient le grand achat de l'après-contenu (§2.7).

### 2.3 Chances (sur 10 000 ; à afficher en % avant l'achat et avant l'ouverture)

| Coffre | Basique | Commun | Rare | Épique | Légendaire | Mythique | Céleste | Aurore | Total | Valeur / prix |
|---|---|---|---|---|---|---|---|---|---|---|
| Pin | 5 600 | 3 000 | 1 100 | 250 | 45 | 5 | 0 | 0 | 10 000 | 1,97 |
| Alpin | 1 500 | 4 000 | 3 000 | 1 100 | 330 | 60 | 10 | 0 | 10 000 | 2,01 |
| Sommet | 0 | 1 500 | 4 000 | 3 000 | 1 100 | 320 | 70 | 10 | 10 000 | 1,85 |
| Aurore | 0 | 0 | 2 000 | 3 800 | 2 600 | 1 100 | 400 | 100 | 10 000 | 1,82 |

- Dans une rareté, chaque objet a la même chance (affichée : « Rare : 30 %, soit 3 % pour chacun des 10 objets »).
- **Mêmes chances quelle que soit l'origine du coffre** (gagné, acheté en euros du jeu, et plus tard en Robux si le créateur l'accepte en U6) : un coffre alpin est toujours le même coffre alpin.
- Valeur / prix ≈ 2 : en moyenne, un coffre « contient » deux fois son prix en valeur de boutique (doublons comptés), ce qui le rend attirant sans écraser la boutique du jour, qui vend l'objet **choisi**.

### 2.4 Pitié (anti-malchance), affichée

Un compteur **par type de coffre** ; « garanti au plus tard au N-ième coffre ». Le N-ième coffre sans cette rareté (ou mieux) est tiré parmi les raretés au moins égales, avec leurs chances relatives. Le compteur repart à 0 dès qu'on obtient la rareté ou mieux. Les coffres gratuits comptent (on ne perd rien).

| Coffre | Garantie 1 | Garantie 2 | Taux réels avec pitié (simulés, 200 000 tirages) |
|---|---|---|---|
| Pin | Épique ou mieux au 50e | — | Épique 3,21 %, Légendaire 0,55 %, Mythique 0,07 % |
| Alpin | Épique ou mieux au 10e | Légendaire ou mieux au 40e | Épique 13,47 %, Légendaire 4,62 %, Mythique 0,86 %, Céleste 0,13 % |
| Sommet | Légendaire ou mieux au 10e | Mythique ou mieux au 40e | Légendaire 13,47 %, Mythique 4,49 %, Céleste 1,00 %, Aurore 0,13 % |
| Aurore | Mythique ou mieux au 10e | Céleste ou mieux au 30e | Mythique 12,93 %, Céleste 5,64 %, Aurore 1,40 % |

- Chaque seuil vaut au moins **1,4 fois l'attente moyenne** : c'est un filet contre la malchance, pas un raccourci (il sert dans 20 à 23 % des séries).
- **Jamais moins cher que la boutique** : la garantie la plus « rentable » (10 coffres alpins = 15 000 € pour un Épique) coûte plus que l'Épique en boutique (7 500 €). Corrige l'arbitrage relevé par le Lead (Mythique garanti à 15 000 € chez Gemini contre 30 000 € en boutique).
- **Affichage** : sous les chances, « Garanti : Épique ou mieux au plus tard au 10e coffre (encore 4) ». Le compteur restant est un attribut du joueur (`ChestPity`).

### 2.5 Éclats et atelier

| Rareté | Basique | Commun | Rare | Épique | Légendaire | Mythique | Céleste | Aurore |
|---|---|---|---|---|---|---|---|---|
| Éclats par doublon | 5 | 10 | 25 | 60 | 150 | 400 | 1 000 | 2 500 |
| Coût à l'atelier (objet choisi) | 20 | 40 | 100 | 240 | 600 | 1 600 | 4 000 | 10 000 |

- Règle simple à afficher : **« 4 doublons d'une rareté = l'objet de ton choix dans cette rareté »**. Les éclats sont communs à toutes les raretés (on peut fabriquer un Épique avec des doublons de Rares).
- L'atelier ne propose que les objets **non possédés** de la collection des coffres (pas les exclusifs).
- Contrôle : fabriquer un Mythique avec les seuls doublons du coffre en pin coûte ≈ 73 000 €, plus que le Mythique de la boutique (50 000 €) : l'atelier est le filet de fin de collection, pas une ferme.

### 2.6 Coffre gratuit et autres coffres gagnés en jouant

| Source | Coffres | Fréquence |
|---|---|---|
| **Cadeau du jour** (coffre gratuit) | pin les jours 1 à 4 et 6, **alpin le jour 5**, **sommet le jour 7** (remplacent les « décor » Commun et Rare actuels des jours 5 et 7) | 1 par cadeau (toutes les 20 h, rien n'est perdu : `DailyGiftService`, stock `collection.chests`) |
| Quête du jour Difficile | pin | 1 par jour |
| Quêtes de la semaine | pin (Facile), alpin (Moyenne), sommet (Difficile) | 3 par semaine |
| Fin des chapitres 2 à 7 | alpin + l'objet exclusif du chapitre | 6 en tout |
| Guide des Neiges (2 à 5 flocons, 1re fois) | alpin | 4 en tout |
| Visiteur légendaire (1re demande exaucée) | pin / alpin / sommet / aurore selon sa rareté | 15 en tout |
| Course : 1re médaille d'or d'une piste | sommet + trophée exclusif | 2 en tout |
| Pages de l'album (§3.3) | alpin à aurore, ou éclats | une fois par page |

- Les coffres reçus **avant** la mise en vente des coffres (1 000e client) sont gardés en stock et s'ouvrent dès l'ouverture : aucun coffre perdu, aucune distraction pendant les 40 premières minutes.
- La pitié s'applique aussi aux coffres gratuits (recommandation de la relecture : le joueur ne perd rien).
- « Clés » de Gemini : **supprimées** ; partout où Gemini donnait des clés, le jeu donne un coffre en stock.

### 2.7 Collection : combien d'ouvertures pour tout avoir (400 parties simulées, atelier compris)

| Le joueur n'ouvre que… | Ouvertures (médiane) | Euros (médiane) | Minutes de revenu à 10 h | 9 joueurs sur 10 |
|---|---|---|---|---|
| des coffres en pin | 2 192 | 1 096 000 € | 160 | 2 375 |
| des coffres alpins | 666 | 999 000 € | 146 | 785 |
| des coffres du sommet | 218 | 981 000 € | 143 | 279 |
| des coffres de l'aurore | 63 | 756 000 € | 110 | 93 |

Joueur qui n'achète **rien** (1 h par jour, coffres gratuits seulement) : 20 coffres la 1re semaine ; collection à **22 %** (semaine 1), **55 %** (semaine 4), **75 %** (semaine 8), **85 %** (semaine 12), **100 %** (semaine 52). Avant : 24 objets, 4 raretés, 82 ouvertures en médiane (PHASE4 §B4, DEC-029 point 9, remplacé par DEC-089).

### 2.8 Ouverture et règles d'honnêteté (Audit, règles Roblox)

- Résultat **tiré par le serveur avant l'animation** (3 s, passable), envoyé par la `Notice` `ChestOpened` ; l'animation ne montre jamais un faux « presque gagné » (la bande s'arrête nettement sur l'objet obtenu, sans ralenti au bord d'un objet rare).
- Chances et pitié **affichées avant l'achat et avant l'ouverture**, en %, total 100 %.
- Ni échange, ni revente, ni don d'objet de coffre.
- Aucun achat Robux. Si le créateur ouvre un jour les coffres aux Robux (U6), l'achat Robux sera masqué quand `PolicyService:GetPolicyInfoForPlayerAsync` renvoie `ArePaidRandomItemsRestricted` ; les coffres resteront gagnables et achetables en euros du jeu.
- Aucun message qui pousse à acheter (« Plus que 2 coffres avant un Légendaire ! » interdit ; seule la ligne neutre de la pitié est affichée dans l'écran du coffre).

---

## 3. Boutique du jour et album

### 3.1 Vitrine

- **6 vitrines**, identiques pour tous les joueurs du jour UTC : 2 Basique ou Commun, 2 Rare, 1 Épique, 1 **offre du jour à -25 %** (Légendaire 15 000 € ; le dimanche UTC, Mythique 37 500 €).
- Prix (fixes) : Basique 300 €, Commun 800 €, Rare 2 500 €, Épique 7 500 €, Légendaire 20 000 €, Mythique 50 000 €. Céleste et Aurore : jamais en vitrine (vérifié par la Config au démarrage, pas par un prix nul).

| Rareté | Prix | Minutes de revenu à 40 min · 1 h 30 · 3 h · 6 h · 10 h |
|---|---|---|
| Basique | 300 € | 0,5 · 0,2 · 0,1 · 0,1 · 0,0 |
| Commun | 800 € | 1,3 · 0,6 · 0,3 · 0,2 · 0,1 |
| Rare | 2 500 € | 4,2 · 2,0 · 1,1 · 0,6 · 0,4 |
| Épique | 7 500 € | 12,5 · 6,0 · 3,2 · 1,7 · 1,1 |
| Légendaire (offre) | 15 000 € | 25 · 12 · 6,5 · 3,5 · 2,2 |
| Mythique (offre du dimanche) | 37 500 € | 62 · 30 · 16 · 8,7 · 5,5 |

- **Rotation garantie** (pas de hasard au jour le jour) : chaque rareté a une liste mélangée une fois pour toutes ; chaque jour prend les objets suivants de la liste. Simulé sur 400 jours : **chaque objet revient en 28 jours au plus** (Mythique : un dimanche sur 4). Manquer un jour ne fait rien perdre.
- Un objet déjà possédé reste visible avec « Déjà dans ta collection » (pas achetable). Achat : `vérifier → TryDebit("Shop") → écrire`, sans yield.
- **Aucun compte à rebours, aucun message pressant.** Texte autorisé : « La vitrine change chaque jour. » Interdits : minuteur, « Dernière chance », « Plus que 2 h ».
- La boutique s'ouvre avec les coffres (1 000e client, ≈ 40 min).

### 3.2 Pourquoi ces prix

- Les premiers achats possibles valent moins d'une minute de revenu (Basique 0,5 min) ; les Rares coûtent ≈ 2 min à 1 h 30 ; l'offre Légendaire est un « grand achat » à ≈ 12 min à 1 h 30 et ≈ 3,5 min à 6 h.
- Joueur qui met **5 %** de ses recettes en cosmétiques dès 40 min : hôtel +2 min, village +5 min, améliorations finies +12 min (6 h 29 → 6 h 40). Collectionneur à **10 %** : hôtel +5 min, améliorations +26 min (sous les 45 min de tolérance de DEC-064).
- Rythme DEC-043 : en comptant les coffres qu'il achète, le joueur n'a jamais plus de 3,3 min sans achat (5 % ou 10 %). Sans les compter, l'écart entre deux constructions monte de 3,9 à 4,5 min, **seulement entre 6 h 30 et 6 h 55** (dernières améliorations).

### 3.3 Album (« Album de la collection »)

Une page par rareté (8) et par catégorie (6). Page complète → récompense **une seule fois**, réclamée par un **indice entier** de page (liste fermée).

| Page complète | Récompense |
|---|---|
| Basique | 1 coffre alpin |
| Commun | 1 coffre du sommet |
| Rare | 2 coffres du sommet |
| Épique | 1 coffre de l'aurore |
| Légendaire | 2 coffres de l'aurore |
| Mythique | 3 coffres de l'aurore |
| Céleste | 2 500 éclats |
| Aurore | cadre doré de l'album (cosmétique, rien d'autre) |
| Chaque catégorie (×6) | 1 coffre du sommet |

**Aucun argent** dans l'album (choix de l'économie, alors que Gemini donnait 600 € à 25 000 €) : avec des coffres à prix fixe, « acheter des coffres pour toucher la prime de page » deviendrait une boucle rentable en fin de partie, et la marge D11 est déjà prise (§5). Conséquence pour le Lead : pas de payeur `IssueAlbumPayer`, pas de raison `"Album"`. Les titres de Gemini (« Collectionneur d'Or ») n'existent pas dans le jeu : retirés.

---

## 4. Quêtes (42 quêtes de `QUETES_V2.md`)

### 4.1 Récompenses par difficulté

| Type | Difficulté | Argent (min du revenu de référence) | XP (part du niveau suivant) | Objet | Durée visée |
|---|---|---|---|---|---|
| Du jour | Facile | **0** | 0,10 | 10 éclats | 5 min |
| Du jour | Moyenne | **0** | 0,20 | 25 éclats | 15 min |
| Du jour | Difficile | **0** | 0,30 | 1 coffre en pin | 35 min |
| De la semaine | Facile | 2 | 0,30 | 1 coffre en pin | 1 h cumulée |
| De la semaine | Moyenne | 3 | 0,50 | 1 coffre alpin | 2 h cumulées |
| De la semaine | Difficile | 5 | 0,80 | 1 coffre du sommet | 3 h 30 cumulées |

- **Revenu de référence** : celui du cadeau du jour (`daily.refCentsPerMin`, moyenne des 5 dernières minutes de station ouverte), **borné entre 20 €/min et 60 € × niveau du joueur** (même enveloppe que la garde earnRate §4 ter) : une Fête lancée juste avant ne double pas la prime. Montant calculé à la réclamation, arrondi à 10 € en dessous.
- **Pourquoi pas d'argent au jour le jour** (le plan proposait 1 / 2 / 4 min par jour) : la simulation montre que les primes existantes prennent déjà 27,3 % de l'argent gagné (1 h par jour) et 34,8 % (30 min par jour). Avec 1 / 2 / 4 min par jour en plus, la part dépasse 35 % pour tous les rythmes courts et le serveur rognerait les trouvailles d'Émile. Les quêtes du jour récompensent en XP, éclats et coffre : de vraies satisfactions, sans argent.
- XP des quêtes : 0,6 niveau par jour + 1,6 par semaine = **9 %** des niveaux gagnés pour 30 min par jour (5 % pour 1 h). Source XP nouvelle `"Quest"` (`ProgressService.AwardFixed`), montants à mettre dans la Config de l'arbre.
- Réclamation automatique au changement de jour ou de semaine (aucune perte) ; plafond D11 : si `StoryRules.BonusCap` est atteint, l'argent de la quête est réduit et la carte le dit (« Plafond des primes atteint : 4 200 € au lieu de 6 000 € ») ; XP et objets restent entiers.
- Relance gratuite d'une quête du jour par jour (question 3 de QUETES_V2) : aucun effet économique, d'accord.

### 4.2 Paliers : un 4e palier

Les objectifs du palier P3 (« 6 000 clients et plus ») deviennent gratuits vers 10 h (le revenu double entre 2 h et 6 h). Ajout d'un **P4 « Station de légende » : 30 000 clients et plus (≈ 5 h 30)**. Paliers lus au tirage sur `stats.skiersWelcomed` : P1 < 1 000 ; P2 1 000 à 5 999 ; P3 6 000 à 29 999 ; P4 ≥ 30 000.

### 4.3 Objectifs recalés (P1 / P2 / P3 / P4)

« Simulé » : durée attendue au **début** du palier pour le profil le plus lent, et à la **fin** du palier pour le central (contrôle D1 : entre 0,3 et 1,6 fois la durée visée). Taux utilisés (hypothèses, à confirmer en Play) : chocolats 20 % des clients ; locations 50 % (`NoGearShare`) ; nuit = 5 min sur 20 avec moitié moins d'arrivées ; ventes du village 25 % des clients ; élèves : `V1.School` (tapis) ; Fête = 3 min aux arrivées normales.

**Du jour** (27)

| Id | Diff. | Quête | Objectifs retenus P1 / P2 / P3 / P4 | Simulé (min) | Note |
|---|---|---|---|---|---|
| QJ01 | F | Accueille {n} skieurs | 150 / 180 / 300 / 450 | 5 → 2 à 4 | |
| QJ02 | F | Sers {n} chocolats | 30 / 35 / 60 / 90 | 5 → 2 à 4 | |
| QJ03 | F | Encaisse {n} forfaits toi-même | 10 / 12 / 15 / 15 | non simulé | seulement si la file n'est pas vide au tirage |
| QJ04 | F | Achète {n} améliorations | 2 / 2 / 3 / 3 | non simulé | s'il reste {n} pastilles (achats toutes les ≈ 3,5 min) |
| QJ05 | F | Dame une piste cette nuit | 1 / 1 / 1 / 1 | | |
| QJ06 | F | Pose {n} décorations | 3 / 3 / 4 / 4 | | gardées 2 min |
| QJ07 | F | Lance le Coup de feu | 1 / 1 / 1 / 1 | | 2 demanderait 12 min (recharge 600 s) : trop long pour Facile |
| QJ08 | F | Chocolat d'Émile dans ta cabane | 1 | | |
| QJ09 | F | Améliore ta dameuse | 1 | | |
| QJ10 | M | Skieurs de nuit | 50 / 60 / 100 / 160 | 12-13 → 6 à 9 | |
| QJ11 | M | Loue {n} paires de skis | 200 / 250 / 400 / 650 | 12-13 → 6 à 9 | la narration proposait 30 / 60 / 150 : trop facile (2 min) |
| QJ12 | M | Dame {n} pistes | 2 / 2 / 3 / 3 | | une nuit toutes les 20 min |
| QJ13 | M | Construis {n} plaques | 2 / 2 / 2 / 2 | | s'il reste {n} plaques |
| QJ14 | M | Skieurs pendant une Fête | 75 / 90 / 150 / 230 | 2 (une Fête) | |
| QJ15 | M | Élèves à l'école | — / 200 / 250 / 320 | 15-20 → 12 à 15 | **disponible quand l'école est ouverte (étape 3)**, pas à l'étape 1 |
| QJ16 | M | Clients du village | — / 120 / 200 / 320 | 12-13 → 6 | |
| QJ17 | M | Répare une panne | 1 / 1 / 1 / 1 | | pannes toutes les 20 à 30 min |
| QJ18 | M | Descentes chronométrées | — / 2 / 3 / 3 | | quand les courses existent |
| QJ19 | D | Accueille {n} skieurs | 1 000 / 1 200 / 2 000 / 3 000 | 27-31 → 14 à 21 | |
| QJ20 | D | Gagne {n} € auprès des clients | k = **30** min de référence | ≈ 30 | la narration proposait 25 |
| QJ21 | D | Visite du Guide des Neiges | 1 | | une visite toutes les 25 ± 5 min |
| QJ22 | D | Étapes du village | — / 2 / 2 / 2 | | s'il reste {n} plaques |
| QJ23 | D | Bloc du grand chalet | — / 1 / 1 / 1 | | |
| QJ24 | **M** | Dame une piste à la perfection | — / 1 / 2 / 2 | | **passe en Moyenne** : une piste damée en entier est à 100 (`Snow.Groomed`, remontées arrêtées pendant le damage) ; 95 est donc atteignable sans l'arbre et sans difficulté |
| QJ25 | D | Exauce un visiteur légendaire | — / 1 / 1 / 1 | | une visite / 25 min, 70 % exaucées → ≈ 36 min |
| QJ26 | D | Nuits à l'hôtel | — / — / 40 / 80 | | 24 chambres × 0,85 = 20 nuits par aube (20 min) ; 44 chambres au P4 |
| QJ27 | D | Skieurs pendant les Fêtes | 150 / 180 / 300 / 460 | 5 (deux Fêtes) | au moins 2 Fêtes en stock au tirage |

**De la semaine** (15)

| Id | Diff. | Quête | Objectifs retenus P1 / P2 / P3 / P4 | Simulé (min) | Note |
|---|---|---|---|---|---|
| QH01 | F | Skieurs de la semaine | 1 800 / 2 000 / 3 500 / 5 500 | 45-55 → 24 à 36 | la narration proposait 20 000 au P3 (≈ 5 h) |
| QH02 | F | Chocolats | 350 / 400 / 700 / 1 100 | 44-55 → 24 à 35 | |
| QH03 | F | Dame {n} pistes | 6 / 6 / 8 / 8 | | 3 nuits par heure |
| QH04 | F | Améliorations | 8 / 10 / 12 / 12 | | s'il reste {n} pastilles |
| QH05 | F | Chocolat d'Émile {n} jours | 3 | | |
| QH06 | M | Lance {n} Fêtes | 2 / 2 / 3 / 3 | | le cadeau du jour en donne 2 par semaine |
| QH07 | M | Skieurs de nuit | 450 / 500 / 850 / 1 300 | 80-103 → 45 à 63 | |
| QH08 | M | Argent des clients | k = **100** min | ≈ 100 | la narration proposait 90 |
| QH09 | M | Visites du Guide | — / 3 / 3 / 3 | | |
| QH10 | M | Pannes réparées | 3 / 4 / 4 / 4 | | |
| QH11 | D | Argent des clients | k = **200** min | ≈ 200 | la narration proposait 180 |
| QH12 | D | Skieurs pendant les Fêtes | 225 / 270 / 450 / 700 | 7 (trois Fêtes) | la narration proposait 6 000 au P3 (≈ 33 Fêtes) : impossible |
| QH13 | D | Étapes de grands bâtiments | — / 5 / 5 / 4 | | s'il en reste {n} |
| QH14 | **M** | Pistes damées à la perfection | — / 4 / 5 / 6 | | **passe en Moyenne** (même raison que QJ24) |
| QH15 | D | Visiteurs exaucés | — / 3 / 4 / 4 | | ≈ 8 visites en 3 h 30, 70 % exaucées |

Changements de difficulté (QJ24, QH14) et palier P4 : à reporter dans `QUETES_V2.md` par le narrative-designer (son fichier).

---

## 5. Part des primes D11 (contrôle central de ce document)

Part des primes dans l'argent gagné, **sans** plafond appliqué (pour voir s'il serait atteint) ; joueur central ; trouvailles en moyenne (2 missions sur 3). « Avant » = primes existantes seules.

| Rythme | Max dès 1 h, avant | Max dès 1 h, après | À 10 h de jeu | Nouvelles primes (part des recettes) |
|---|---|---|---|---|
| 10 h d'affilée | 27,3 % | 28,1 % | 7,9 % | 3,8 % |
| 2 h par jour | 27,3 % | 28,1 % | 8,5 % | 3,8 % |
| **1 h par jour** | 27,3 % | **28,8 %** | 13,3 % | **5,2 %** (quêtes 2,4 ; visiteurs 1,9 ; courses 0,9) |
| 30 min par jour | **34,8 %** | 35,5 % | 17,2 % | 6,5 % |
| 15 min par jour | **38,9 %** | 41,4 % | 22,8 % | 4,9 % |

- 1 h par jour et toujours chanceux aux trouvailles : 34,3 % (sous 35 %).
- **Constat** : pour les joueurs à sessions courtes (30 min ou moins par jour), **les primes déjà en jeu** (cadeau du jour ≈ 3,3 min de revenu par jour, trouvailles 2 min par mission) dépassent déjà 33 %. Le plafond du serveur (`BonusCap`, 35 %) les rogne déjà ; les nouvelles primes n'y ajoutent que 0,7 à 2,5 points avant plafond. Rien à changer dans ce lot ; à surveiller dans les mesures de la porte G4.

---

## 6. Visiteurs légendaires (`CLIENTS_VIP_V2.md`)

- **Fréquence** : à partir du 1 000e client, une visite toutes les **25 ± 5 min de station ouverte**, une seule à la fois, jamais pendant une cinématique ni pendant les 25 premières minutes ; un visiteur jamais venu passe avant un visiteur déjà venu. **Durée de visite : 5 min.**
- **Le visiteur est un client** : il dépense comme **5 clients** (recette `"Customer"`, comptée dans le revenu normal, pas une prime). Aucune perte s'il n'est pas exaucé ; il reviendra.
- **Demande exaucée, 1re fois seulement** (tampon de l'album) : prime + coffre + souvenir exclusif. Visites suivantes exaucées : pas de prime (le plaisir de le revoir, la quête `VipSatisfied` compte).

| Rareté | Visiteurs | Arrive dès (central) | Prime (1re fois) | Coffre |
|---|---|---|---|---|
| Remarquable | V01 à V06 | 1 000e client (40 min) | 1 min | pin |
| Rare | V07 à V10 | 1 h 30 (1re note du Guide, école pour V08) | 1 min | alpin |
| Épique | V11 à V13 | hôtel fini (2 h 42) | 1,5 min | sommet |
| Légendaire | V14, V15 | hôtel niv. 2 (7 h 30) ; grand chalet (6 h 08) | 2 min | aurore |

**Chiffres des demandes** ({n}, faisables en moins de 60 % de la visite dès l'arrivée possible, profil le plus lent) :

| Visiteur | Demande | {n} | Temps attendu |
|---|---|---|---|
| V01 Papi Gaston | chocolats servis | 4 (texte) | 0,6 min |
| V03 Odile Ferrand | file du téléski au plus {n} skieurs pendant 2 min | 6 | à mesurer en Play |
| V04 Marius Calès | paires de skis louées | 35 | 1,9 min |
| V05 Bastien Roux | clients du village | 20 | 2,1 min |
| V06 Rosalie Pelote | décorations posées (gardées 2 min) | 2 | à poser dans les 3 premières minutes |
| V08 Mme Lamarre | élèves à l'école | 12 | 2,7 min |

Réputation : **aucun effet chiffré** au lancement (la note du Guide ne doit pas dépendre d'un hasard de visite).

---

## 7. Courses

- **Pistes** : la rouge et la noire du haut (étape pistes U3, DEC-073), départ au portique (DEC-078). Ouverture proposée : **avec la 1re piste du haut, au chapitre 5** (cabane achevée : 1 h 46 rapide, 1 h 57 central, 2 h 12 prudent).
- **Primes** : seulement à la **1re médaille de chaque niveau, par piste** (au plus 3 primes par piste, à vie) : **bronze 0,5 min, argent 1 min, or 2 min** du revenu de référence ; l'or donne aussi 1 coffre du sommet et le **trophée exclusif** de la piste. Total à vie : **7 min** (2 pistes). Aucune prime de participation (les 40 € par descente de Gemini sont supprimés).
- **Temps des médailles** : mesurés en Play sur les vraies pistes avec les skis offerts (temps de référence d'une bonne descente du développeur) : or = référence × 1,10 ; argent × 1,25 ; bronze × 1,45 ; sous le temps minimal anti-triche du Lead, la course est invalide.
- Les apparences de skis ne changent pas la vitesse (§2.1) ; aucune amélioration de skis payante au lancement.

---

## 8. Skis du joueur (DEC-089 point 3)

| Point | Valeur proposée |
|---|---|
| Arrivée | **fin du chapitre 2** (mission Ch02M3 réussie) : Marcel offre « les skis d'Émile » (≈ 36 à 41 min selon le profil) |
| Prix | **gratuit** (objet de l'histoire). Ils retirent la vitesse ×2 du début (DEC-071) : faire payer pour perdre le ×2 serait mal vécu |
| Avance sur les courses | **70 min (rapide), 80 min (central), 92 min (prudent)** pour apprendre à skier sur ses propres pistes |
| Vitesse sur neige (studs/s) | plat (pas de patineur) **36** ; croisière en descente **55** ; maximum piste verte ou bleue **70**, rouge ou noire **80** |
| Montée raide | on marche skis à l'épaule (20, course 32) |
| Rappel à pied | marche 20, course 32, ×2 du début 40 (`Config/Movement`, codé) |

- Sur la neige, les skis vont aussi vite que le ×2 (plat 36, soit 90 % de 40) et plus vite en descente (55). **Hors neige** (rues pavées du village, intérieurs), le joueur retombe à la course (32 au lieu de 40) : voir point créateur n° 2.
- Valeurs pour `Config/Movement` (propriétaire : Lead) ; le moment exact est une scène à écrire par le narrative-designer (aucune scène de skis n'existe encore au chapitre 2).

---

## 9. Garde-fous

| Garde-fou | Règle | Vérification |
|---|---|---|
| D11 | Aucun objet n'a d'effet de jeu ; aucun bonus ni multiplicateur ; primes nouvelles ≤ 10 min de revenu (max réel : 5 min, quête Difficile de la semaine) | C1, C5, §2.1 |
| Plafond 35 % | Raisons `"Quest"`, `"Vip"`, `"Race"` comptées dans `stats.bonusEarned` (`EconomyRules.CountsAsBonus`) et rognées par `StoryRules.BonusCap` | C2 à C4 |
| earnRate et largeCredit | Les 10 primes nouvelles en argent dépassent 300 € dès 1 h et parfois la moitié du seuil earnRate : elles passent par des **payeurs réservés** (`IssueQuestPayer`, `IssueVipPayer`, `IssueRacePayer`), montants bornés par la Config, **exclus des deux gardes comme la prime du Guide**. Les coffres et la boutique ne font que des débits (`"Chest"`, `"Shop"`, comptés dans `totalSpent`, jamais remboursés sauf échec technique) | G1, G2 ; `economy_earnrate_guard_check` inchangé (passe) |
| Temps sans achat (DEC-043) | Jamais plus de 4 min sans achat ; les cosmétiques ne retardent la station que de quelques minutes (5 %) à 26 min (10 %) | F1 à F3 |
| Sauvegarde (DEC-065) | + ≈ 560 octets : pire cas estimé **21 060 / 24 576** (base : 20 100 mesurés + 400 pour le lot village en cours). À mesurer par `SaveV15.spec` | H1 |

Détail sauvegarde (JSON compact estimé) : objets possédés en bits (16 o), objet posé par emplacement (220 o), 4 coffres en stock + éclats + 7 compteurs de pitié (58 o), boutique (36 o), quêtes (140 o), visiteurs (37 o), courses (38 o), skis (15 o).

---

## 10. Valeurs pour la Config (à reporter par le Lead)

Nouveau module proposé `src/shared/Config/EconomyShop.luau` (structure : Lead ; valeurs : ce document), qui **remplace** `EconomyAlpha.Chests` (4 raretés, 70/22/7/1 %, jamais branché) :
- `Rarities` (ordre du §2.1, ajout à la fin seulement), `ItemsPerRarity`, `DuplicateShards`, `CraftShards` (§2.5) ;
- `Chests[kind] = { Price (centimes), Unlock, Odds (sur 10 000), Pity = { { Floor, Nth } } }` (§2.2 à §2.4) ;
- `Shop = { Prices, OfferDiscountPercent = 25, Slots, RotationMaxDays = 28 }`, `Album` (§3.3) ;
- `Quests = { Rewards (§4.1), RefFloorCents = 2_000, RefCapPerLevelCents = 6_000, Paliers = { 1_000, 6_000, 30_000 } }` et les objectifs du §4.3 dans `Config/Quests` ;
- `Vip` (§6), `Races` (§7) ;
- `Config/EconomyProgression.Daily.Days` : ajouter `chest` à chaque jour (pin ; jour 5 alpin ; jour 7 sommet) et retirer `decor` des jours 5 et 7.

Vérifications au démarrage (`ConfigChecks`) : chances = 10 000 par coffre ; chaque rareté tirable a au moins un objet ; prix entiers ; pitié du plus haut au plus bas ; Céleste et Aurore absents de la vitrine.

---

## 11. Critères d'acceptation (testables)

- [ ] `ChestRules` : 10 000 tirages par coffre en Studio (graine fixe) donnent les taux réels du §2.4 à ± 1,5 point.
- [ ] La pitié se déclenche exactement au N-ième coffre sans la rareté (Épique+ au 10e coffre alpin), puis repart à 0 ; une rareté obtenue normalement remet aussi le compteur à 0.
- [ ] Un coffre gratuit et un coffre acheté du même type utilisent la même table de chances et le même compteur de pitié.
- [ ] Doublon → éclats du §2.5 ; l'atelier refuse un objet déjà possédé, un exclusif ou des éclats insuffisants ; il accepte un objet d'une rareté plus haute payé avec des éclats de doublons plus bas.
- [ ] Achat de coffre ou de vitrine sans assez d'argent : refusé, rien ne change (ni pitié, ni inventaire, ni vitrine) ; erreur simulée après le débit : remboursé (`"Refund"`).
- [ ] Une variante posée a la même beauté et le même plafond que l'objet gratuit (spec du lot beauté, DEC-087) ; des skis de coffre ont la même vitesse que les skis offerts.
- [ ] Deux horodatages du même jour UTC donnent la même vitrine ; dimanche → Mythique ; sur 60 jours simulés, chaque objet de vitrine apparaît au moins une fois tous les 28 jours.
- [ ] Aucun texte de la boutique ne contient de minuteur ni de compte à rebours (relecture des `Strings.Shop.*` par le QA).
- [ ] Une page d'album se réclame une fois ; elle ne donne jamais d'argent.
- [ ] Quêtes : une quête du jour ne crédite jamais d'argent ; une quête de la semaine crédite k × référence bornée [20 € ; 60 € × niveau], arrondie à 10 € ; plafond D11 → montant réduit et affiché.
- [ ] Les primes `"Quest"`, `"Vip"`, `"Race"` augmentent `bonusEarned` et ne déclenchent ni « largeCredit » ni « earnRate ».
- [ ] Course : prime versée une seule fois par médaille et par piste ; une 2e médaille d'or ne paie rien.
- [ ] Visiteur : prime et coffre seulement à la 1re demande exaucée de ce visiteur ; visite suivante exaucée : 0 €.
- [ ] Skis : reçus à la réussite de Ch02M3, la vitesse ×2 du début disparaît au même moment ; vitesse mesurée en Play conforme au §8 (± 10 %).
- [ ] `economy_shop_v2_sim.py` : 48/48 ; toutes les autres simulations `economy_*` inchangées.

---

## 12. Écarté ou hors lancement

Robux (coffres, objets, boosts) : rien avant la décision du créateur en U6 · fusion 3 → 1 de Gemini (remplacée par les éclats, DEC-089) · clés · titres · argent de l'album · prime de participation aux courses · compte à rebours de vitrine · quêtes « ouvre un coffre », « achète en boutique », « connecte-toi N jours », « joue avec un ami » · améliorations de skis payantes · objets de coffre liés à des activités absentes (snowboard, parapente, pêche, motoneige du joueur).

---

## 13. Simulation

Commande (vérifiée le 2026-12-09) : `py -3 -I -X utf8 tools/validation/economy_shop_v2_sim.py` → « TOUS LES CONTRÔLES PASSENT (48/48) ». Déterministe (graines fixes), lecture seule de la Config. Avant / après : colonnes « avant » du §5 (primes existantes seules) et §3.2 (station sans cosmétiques). Toutes les autres simulations `economy_*` relancées le même jour : inchangées (aucune Config modifiée), `economy_sim.py` toujours en échec connu (« ElementOrder introuvable », relevé le 2026-12-08, hors de ce lot).

Hypothèses principales (à confirmer en Play) : moments des missions de l'histoire (§1 du script) ; taux de chocolats (20 %), de locations (50 %), de ventes du village (25 %), arrivées de nuit (moitié) ; 70 % des visiteurs exaucés ; médailles de course 10, 40 et 150 min après l'ouverture ; part des primes sans les objectifs du village (marge de 2 points gardée) ; joueur qui n'achète rien : coffres de l'album non comptés (prudent), visiteurs légendaires tous gardés sur l'hôtel niv. 2 dans le calcul des primes (V15 arrive en vrai au grand chalet, 6 h 08).

---

## 14. Points pour le créateur (3)

1. **Quêtes du jour sans argent** (XP, éclats, coffre en pin), argent seulement aux quêtes de la semaine (2, 3 et 5 min de revenu), parce que les primes déjà en jeu prennent presque toute la marge de 35 %. **Recommandation : oui.** Sinon, il faudrait baisser les trouvailles d'Émile ou le cadeau du jour.
2. **Skis et vitesse ×2** : les skis arrivent à la fin du chapitre 2 et retirent le ×2 (DEC-071). Sur la neige ils vont aussi vite ou plus vite ; mais à pied hors neige (rues du village, intérieurs), le joueur passe de 40 à 32. **Recommandation : garder le ×2 à pied hors des pistes jusqu'à la motoneige**, et ne retirer le ×2 que là où les skis sont chaussés.
3. **Nom de la 8e rareté : « Aurore »** au lieu de « Lueur bleue », pour ne pas dévoiler le secret des chapitres 8 à 10. **Recommandation : Aurore** (à confirmer avec le narrative-designer).
