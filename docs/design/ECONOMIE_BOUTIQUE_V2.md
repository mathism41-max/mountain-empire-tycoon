# Économie de la boutique V2 : coffres, éclats, boutique du jour, album, quêtes, visiteurs légendaires, courses, skis

> **DEC-161 (2026-12-11) : sortie allégée.** Les chances par rareté, la pitié, les éclats et les prix de ce document ne changent pas. Ce qui change : la liste tirable passe à environ 40 objets (7 / 8 / 8 / 8 / 5 / 4), les 3 Limited de coffre sortent, et la boutique Robux tient en 6 produits (le coffre de l'aurore et le pass de saison passent en mise à jour). Liste, chiffres et drapeaux : `docs/design/SORTIE_ALLEGEE.md`. Les tableaux ci-dessous restent la référence complète pour les mises à jour.

Propriétaire : game-economy-designer · Relecteur : lead-luau-developer · Dernière mise à jour : 2026-12-09 (**v6 proposée, §17 : 106 objets de coffre (30 / 24 / 18 / 16 / 12 / 6), 11 catégories, une capacité par objet dès Épique (DEC-097 point 20), givré 2 %, diamant givré 1 sur 1 000 des Légendaires ou mieux, 3 objets secrets, simulée par `economy_chest_v6_sim.py` (24/24), à valider par le créateur ; v5 retirée par le créateur, DEC-097 point 12** ; v5 proposée, §16.6 : chaque rareté a ses objets propres, mobilier de rue en Commun seulement, motoneige Divine, DEC-097 point 10, à valider par le créateur** ; v4, §16.5 : hautes raretés = objets perso, décors spectaculaires et objets à utiliser, 3 points tranchés en DEC-097 point 10 ; v3 : catalogue de 96 objets de coffre, DEC-096, et échelle de prestige, DEC-097, §16** ; v2 : 7 raretés de DEC-091 ; §15 : prix par palier de la courbe B, DEC-093) · Statut : **simulée** (`tools/validation/economy_shop_v2_sim.py`, 57/57 contrôles) ; valeurs recopiées dans `Config/EconomyShop.luau` (contrôle K1 : recopie exacte). Drapeaux éteints, rien n'est branché.

Remplace le document `ECONOMIE_BOUTIQUE_V2.md` que Gemini n'a pas livré (lot G0 de `docs/gemini/PLAN_INTEGRATION_V2.md`). Cadre : **DEC-089** (coffres en argent du jeu, jamais en Robux pour l'instant ; chances affichées ; doublons → éclats → objet choisi ; skis avant les courses), **DEC-090** (quêtes du jour sans argent, ×2 à pied gardé), **DEC-091** (7 raretés : Commun, Rare, Épique, Légendaire, Mythique, Divine, Limited ; Limited = objets d'événements seulement, sans compte à rebours ; coffre le plus cher = « coffre de l'aurore »), D11 (aucun bonus ni multiplicateur vendu, primes minoritaires, plafond 35 %), DEC-009 (cosmétique seulement), **DEC-087** (une variante garde exactement la beauté de l'objet gratuit), DEC-043 (rythme constant), DEC-065 (sauvegarde 24 Ko), Audit « Boutique et fidélisation » (règles des coffres). Sources narratives : `docs/narrative/QUETES_V2.md`, `docs/narrative/CLIENTS_VIP_V2.md`.

**v5 (proposition, DEC-097 point 10) en une ligne** : un objet n'existe qu'à une seule rareté (seul le lance-boules monte d'Épique à Limited) ; bancs, lampadaires, façades, enseignes et drapeaux sont Communs seulement (les 6 dorés et 11 autres objets y descendent) ; Rare = laine, cuir, neige ; Épique = artisan et lueur chaude ; skis seulement Légendaires ; motoneige seulement Divine ; mêmes nombres par rareté, Config inchangée (§16.6).

**v4 (proposition, choix du créateur du 2026-12-09 ; points tranchés en DEC-097 point 10) en une ligne** : plus aucun mobilier de rue en Légendaire, Mythique, Divine ou Limited ; à la place, objets portés, décors spectaculaires (statue, montgolfière, aurore) et une 7e catégorie « Objets à utiliser » (lance-boules de neige d'Épique à Divine, cor des Alpes) ; mêmes nombres par rareté (96 + 4), donc chances, pitié, vitrine et Config inchangées ; 6 Légendaires déjà modélisés restent, 6 deviennent des achats de la station (§16.5).

**v3 (DEC-096, DEC-097) en une ligne** : **96 objets de coffre** (16 par catégorie : Commun 30, Rare 24, Épique 18, Légendaire 12, Mythique 8, Divine 4) + 4 Limited ; chances par rareté, pitié, éclats et prix **inchangés** ; le cadeau du jour 7 donne un **coffre de l'aurore** (avant : sommet) ; offre Mythique le **mercredi et le dimanche** (avant : dimanche) ; collection complète ≈ 1,7 fois plus longue ; liste des 42 objets à ajouter pour l'Art au §16.

**v2 (DEC-091) en une ligne** : Basique fusionnée dans Commun (prix 500 €), Divine remplace Céleste et reprend les chances de l'ancienne Aurore (3 objets), **54 objets de coffre** (9 par catégorie) + **4 Limited** d'événements (2 à Noël, 2 au carnaval, gagnés en jouant, jamais achetés) ; chances des coffres inchangées ; aucune page d'album Limited ; QH06 / QH12 tirées seulement avec 3 Fêtes en stock ; skis à la fin du chapitre 2 vers **25 min** (tranché pour la narration).

---

## 0. En bref

- **4 coffres** à prix fixe, **définis en minutes de revenu** (0,83 / 1,16 / 2,12 / 3,0 min à leur mise en vente, §2.2), soit avec la courbe actuelle : pin 500 €, alpin 1 500 €, sommet 4 500 €, aurore 12 000 €, mis en vente au fil de la partie (1 000e client, 4 000e client, hôtel, 30 000e client). Chacun coûte **0,8 à 3 min de revenu** quand il arrive.
- **7 raretés** (DEC-091) : 6 dans les coffres (**96 objets**, 16 par catégorie, DEC-096) et **Limited** (4 objets d'événements la 1re année), uniquement des apparences. Chances entières sur 10 000, affichées en % (total 100 %). **Pitié** affichée (« Épique ou mieux garanti au plus tard au 10e coffre alpin »). Doublon → **éclats** ; 4 doublons d'une rareté = l'objet voulu à l'atelier.
- **Coffre gratuit** : un coffre par cadeau du jour (pin, alpin le jour 5, **aurore le jour 7**), plus quêtes, visiteurs, chapitres, Guide, courses. Un joueur qui n'achète rien (1 h par jour) a **46 % de la collection en 4 semaines** (médiane de 200 parties) et **tout en un an** (médiane ; 9 parties sur 10, album non compté).
- **Limited** : gagnés **en jouant** pendant Noël et le carnaval (14 jours au moins), 2 objets par événement ; jamais en coffre, jamais en vitrine, aucun éclat, aucun achat, **aucun compte à rebours** ; 15 min par jour suffisent pour les deux.
- **Boutique du jour** : 6 vitrines, offre **-25 %** sur un Légendaire (Mythique le mercredi et le dimanche), **aucun compte à rebours** ; chaque objet revient en **28 jours au plus**. **Album** : pages complètes → coffres et éclats, **jamais d'argent**, aucune page Limited.
- **La marge D11 est presque pleine** : les primes déjà en jeu (trouvailles, cadeau du jour, objectifs, Guide) font déjà **27 %** de l'argent gagné à 1 h par jour, **35 %** à 30 min par jour. Donc : **quêtes du jour sans argent** (XP, éclats, coffre), argent seulement aux **quêtes de la semaine** (2, 3, 5 min), aux **visiteurs** (1 à 2 min, 1re fois seulement) et aux **courses** (0,5 / 1 / 2 min, 1re médaille seulement). Total des nouvelles primes : **5,2 %** des recettes (1 h par jour), part des primes au plus **28,8 %**.
- **Skis du joueur** : offerts par Marcel à la fin du chapitre 2 (≈ 25 min, repère de la narration, tranché au §8), **gratuits**, **88 à 103 min avant les courses** (chapitre 5, pistes du haut).

---

## 1. Courbe de revenu de référence (la même que toutes les simulations)

`economy_upgrades_sim.income` : table v4 avant 25 min, puis 393 € × (t / 25)^0,9 par minute (central ; prudent 0,7 ; rapide 1,1). Moments lus dans `economy_v1_content_sim` (Config actuelle).

| Moment (central) | 25 min | 40 min | 1 h | 1 h 30 | 2 h | 3 h | 4 h | 6 h | 8 h | 10 h |
|---|---|---|---|---|---|---|---|---|---|---|
| Revenu clients (€/min) | 393 | 600 | 864 | 1 245 | 1 613 | 2 323 | 3 009 | 4 334 | 5 615 | 6 864 |

Repères : 1 000e client 40 min 26 ; école ouverte 1 h 29 ; 4 000e client 1 h 34 ; cabane (chapitre 5) 1 h 57 ; hôtel 2 h 42 ; 30 000e client 5 h 29 ; hôtel niv. 2 7 h 30.

---

## 2. Coffres

### 2.1 Raretés et catalogue (96 objets de coffre + 4 Limited, DEC-096)

Liste et couleurs : **DEC-091** (créateur), source unique `Config/Rarities` (Lead). Teintes exactes : ui-ux.

| Rang | Rareté (affichée) | Id code | Couleur | Objets | Valeur de référence | Coffres | En boutique du jour |
|---|---|---|---|---|---|---|---|
| 1 | Commun | `Common` | vert | 30 (v2 : 20) | 500 € | oui | oui (2 vitrines) |
| 2 | Rare | `Rare` | bleu | 24 (12) | 2 500 € | oui | oui (2 vitrines) |
| 3 | Épique | `Epic` | violet | 18 (9) | 7 500 € | oui | oui (1 vitrine) |
| 4 | Légendaire | `Legendary` | or | 12 (6) | 20 000 € | oui | offre du jour (-25 %) |
| 5 | Mythique | `Mythic` | rouge brillant | 8 (4) | 50 000 € | oui | offre du mercredi et du dimanche (-25 %) |
| 6 | Divine | `Divine` | arc-en-ciel doré | 4 (3) | (150 000 €) | oui | jamais |
| 7 | Limited | `Limited` | noir caméléon brillant | 4 (1re année) | aucune (jamais vendue) | **jamais** | **jamais** |

- **Passage à 96 objets de coffre (DEC-096, v3)** : 16 par catégorie au lieu de 9, même pyramide. Les 54 objets déjà proposés gardent leur rareté ; les 42 ajouts et leur répartition sont au §16. Chaque rareté est nettement au-dessus de la précédente dans chaque catégorie (DEC-097, §16.1).
- **Passage de 8 à 7 raretés (DEC-091)** : Basique (12 objets, 300 €) et Commun (12, 800 €) deviennent **Commun : 20 objets à 500 €** (la vitrine la moins chère reste sous 1 min de revenu à l'ouverture de la boutique : 0,83 min). Céleste (2) et Aurore (1) deviennent **Divine : 3 objets** (chances Céleste + Aurore additionnées). Rare passe de 10 à 12 et Épique de 8 à 9 pour que les **54 objets de coffre** fassent **9 par catégorie** (6 catégories) : l'Art peut répartir sans reste.
- **Nom affiché** : DEC-091 écrit « Divin » ; `Config/Rarities` affiche « Divine » (accord avec « rareté »). Choix de texte pour ui-ux, sans effet économique.
- **Coffre le plus cher** : garde le nom « coffre de l'aurore » (id `Glow`), même si plus aucune rareté ne s'appelle Aurore.
- **Catégories** (6) : décor (variantes des décorations gratuites : bancs, sapins, lampadaires, transats, bonhommes de neige), façades (variantes d'apparence des bâtiments), tenues (avatar), skis (apparence des skis du joueur), effets (traces de ski, feux de la Fête, illuminations), enseignes et drapeaux (portique, drapeaux de piste). **16 objets de coffre par catégorie** (v2 : 9) ; les 4 Limited sont rangés dans une catégorie (au choix de l'Art) mais ne comptent pas dans sa page d'album (§3.3). Aucune activité absente du lancement (pas de snowboard, parapente, pêche). Aucun nom de marque (DEC-050).
- **Règle DEC-087 / D11 (non négociable)** : un objet de coffre est **une apparence d'un objet gratuit** et en garde **exactement** les effets : même beauté, même plafond, même satisfaction, même place. Des skis de coffre vont **à la même vitesse** que les skis offerts (courses équitables). Aucun objet de coffre n'existe sans son équivalent gratuit.
- **Exclusifs (hors coffres et hors boutique)** : souvenir de chaque visiteur légendaire, trophée d'or de chaque course, objet de fin de chapitre (plan Ultra point 7). Ils ne comptent ni dans les 96 ni parmi les Limited (ils n'ont pas de rareté de collection).

### 2.2 Les 4 coffres : prix et moment de vente

**Tous les prix de ce document sont définis en MINUTES de revenu** (2026-12-09, demande du Studio Director : une refonte de l'économie avec un multiplicateur global sur prix et revenus est à l'étude chez le créateur, non validée, elle touche D11). Règle : **euros = minutes × revenu clients du joueur central au moment d'ancrage, arrondi à 2 chiffres significatifs** (`derive_prices` dans la simulation). Ancrage : un coffre = sa mise en vente ; la vitrine et les valeurs de référence = l'ouverture de la boutique (1 000e client, 40:26, 606 €/min). Si la courbe de revenu change, on relance la simulation et on recopie les nouveaux euros : les minutes ne bougent pas. Les euros ci-dessous sont ceux de la courbe actuelle (et de `Config/EconomyShop`).

Prix fixes en jeu (simples à comprendre) ; chaque coffre n'est **mis en vente** qu'à son moment, mais on peut en **recevoir** plus tôt (cadeau du jour, quêtes).

| Coffre | Prix de référence (minutes) | Id | Prix (courbe actuelle) | En vente dès | Prix en minutes de revenu (central) à l'ouverture · 1 h · 2 h · 3 h · 6 h · 10 h | Prudent / rapide à l'ouverture |
|---|---|---|---|---|---|---|
| Coffre en pin | **0,83** | `Pine` | 500 € | 1 000e client (40 min) | 0,83 · 0,58 · 0,31 · 0,22 · 0,12 · 0,07 | 0,90 / 0,76 |
| Coffre alpin | **1,16** | `Alpine` | 1 500 € | 4 000e client (1 h 34) | 1,16 · — · 0,93 · 0,65 · 0,35 · 0,22 | 1,40 / 0,98 |
| Coffre du sommet | **2,12** | `Summit` | 4 500 € | hôtel fini (2 h 42) | 2,12 · — · — · 1,94 · 1,04 · 0,66 | 2,75 / 1,70 |
| Coffre de l'aurore | **3,0** | `Glow` | 12 000 € | 30 000e client (5 h 29) | 3,00 · — · — · — · 2,77 · 1,75 | 4,14 / 2,28 |

Les prix deviennent légers en fin de partie : c'est voulu, la collection devient le grand achat de l'après-contenu (§2.7).

> **2026-12-10 (prix définitifs, COFFRES_V7 §21)** : ces minutes sont ancrées chacune à la mise en vente du coffre. Avec la courbe B (prix = minutes × début du palier), il faut le **même ancrage que la vitrine** : pin **0,83**, alpin **2,5**, sommet **7,4**, aurore **20** min (`EconomyRenown.ShopMinutes.Chests`). Les euros de cette table (palier 0) ne changent pas.

### 2.3 Chances (sur 10 000 ; à afficher en % avant l'achat et avant l'ouverture)

| Coffre | Commun | Rare | Épique | Légendaire | Mythique | Divine | Limited | Total | Valeur / prix (avant v2) |
|---|---|---|---|---|---|---|---|---|---|
| Pin | 8 600 | 1 100 | 250 | 45 | 5 | 0 | 0 | 10 000 | 2,02 (1,97) |
| Alpin | 5 500 | 3 000 | 1 100 | 330 | 60 | 10 | 0 | 10 000 | 1,97 (2,01) |
| Sommet | 1 500 | 4 000 | 3 000 | 1 100 | 320 | 80 | 0 | 10 000 | 1,85 (1,85) |
| Aurore | 0 | 2 000 | 3 800 | 2 600 | 1 100 | 500 | 0 | 10 000 | 1,80 (1,82) |

- **v2** : Commun = Basique + Commun d'avant ; Divine = Céleste + Aurore d'avant. Les chances de chaque coffre pour les raretés Rare à Mythique sont **inchangées** ; la valeur attendue reste entre 1,80 et 2,02 (contrôle A2 : 1,5 à 2,2).
- **Limited : 0 partout, toujours** (DEC-091 ; `LiveChecks` refuse une chance Limited > 0).
- Dans une rareté, chaque objet a la même chance (affichée : « Rare : 30 %, soit 1,25 % pour chacun des 24 objets »).
- **Chance d'un objet précis (v3, 96 objets)** ; avant DEC-096, multiplier par 1,5 (Commun), 2 (Rare à Mythique) ou 1,33 (Divine) :

| Coffre | Commun (30) | Rare (24) | Épique (18) | Légendaire (12) | Mythique (8) | Divine (4) |
|---|---|---|---|---|---|---|
| Pin | 2,87 % | 0,46 % | 0,14 % | 0,038 % | 0,006 % | — |
| Alpin | 1,83 % | 1,25 % | 0,61 % | 0,28 % | 0,075 % | 0,025 % |
| Sommet | 0,50 % | 1,67 % | 1,67 % | 0,92 % | 0,40 % | 0,20 % |
| Aurore | — | 0,83 % | 2,11 % | 2,17 % | 1,38 % | 1,25 % |

  Un objet précis rare reste atteignable sans chance : boutique du jour (≤ 28 jours, §3.1) ou atelier (§2.5).
- **Mêmes chances quelle que soit l'origine du coffre** (gagné, acheté en euros du jeu, et plus tard en Robux si le créateur l'accepte en U6) : un coffre alpin est toujours le même coffre alpin.
- Valeur / prix ≈ 2 : en moyenne, un coffre « contient » deux fois son prix en valeur de boutique (doublons comptés), ce qui le rend attirant sans écraser la boutique du jour, qui vend l'objet **choisi**.

### 2.4 Pitié (anti-malchance), affichée

Un compteur **par type de coffre** ; « garanti au plus tard au N-ième coffre ». Le N-ième coffre sans cette rareté (ou mieux) est tiré parmi les raretés au moins égales, avec leurs chances relatives. Le compteur repart à 0 dès qu'on obtient la rareté ou mieux. Les coffres gratuits comptent (on ne perd rien).

| Coffre | Garantie 1 | Garantie 2 | Taux réels avec pitié (simulés, 200 000 tirages) |
|---|---|---|---|
| Pin | Épique ou mieux au 50e | — | Épique 3,21 %, Légendaire 0,55 %, Mythique 0,07 % |
| Alpin | Épique ou mieux au 10e | Légendaire ou mieux au 40e | Épique 13,47 %, Légendaire 4,62 %, Mythique 0,86 %, Divine 0,13 % |
| Sommet | Légendaire ou mieux au 10e | Mythique ou mieux au 40e | Légendaire 13,47 %, Mythique 4,49 %, Divine 1,13 % |
| Aurore | Mythique ou mieux au 10e | **Divine** ou mieux au 30e | Mythique 12,93 %, Divine 7,04 % |

v3 (DEC-096) : **mêmes seuils et mêmes taux réels** : la pitié porte sur une rareté, pas sur un objet, donc le nombre d'objets ne la change pas (contrôles A4 à A6 inchangés). v2 : mêmes seuils ; la garantie haute du coffre de l'aurore porte sur Divine (5 % de base, attente 20 coffres, seuil 30 = 1,5 fois l'attente). 7 compteurs de pitié, comme avant.

- Chaque seuil vaut au moins **1,4 fois l'attente moyenne** : c'est un filet contre la malchance, pas un raccourci (il sert dans 20 à 23 % des séries).
- **Jamais moins cher que la boutique** : la garantie la plus « rentable » (10 coffres alpins = 15 000 € pour un Épique) coûte plus que l'Épique en boutique (7 500 €). Corrige l'arbitrage relevé par le Lead (Mythique garanti à 15 000 € chez Gemini contre 30 000 € en boutique).
- **Affichage** : sous les chances, « Garanti : Épique ou mieux au plus tard au 10e coffre (encore 4) ». Le compteur restant est un attribut du joueur (`ChestPity`).

### 2.5 Éclats et atelier

| Rareté | Commun | Rare | Épique | Légendaire | Mythique | Divine | Limited |
|---|---|---|---|---|---|---|---|
| Éclats par doublon | 5 | 25 | 60 | 150 | 400 | 1 000 | **aucun** |
| Coût à l'atelier (objet choisi) | 20 | 100 | 240 | 600 | 1 600 | 4 000 | **jamais à l'atelier** |

- Règle simple à afficher : **« 4 doublons d'une rareté = l'objet de ton choix dans cette rareté »**. Les éclats sont communs à toutes les raretés (on peut fabriquer un Épique avec des doublons de Rares).
- **v2** : Commun prend les éclats de l'ancien Basique (5 / 20 : 1 % du prix de vitrine, comme Rare à Mythique) ; Divine garde ceux de Céleste (1 000 / 4 000).
- **Limited : valeur en éclats nulle.** Un Limited ne sort jamais d'un coffre, donc jamais en doublon ; un événement ne donne jamais un objet déjà possédé (il passe au suivant, sinon ne donne rien) ; l'atelier ne le propose jamais (sinon les éclats deviendraient une façon de rattraper un événement manqué, ce qui retirerait le sens de « Limited »).
- L'atelier ne propose que les objets **non possédés** de la collection des coffres (ni exclusifs, ni Limited).
- v3 (DEC-096) : valeurs inchangées. Avec deux fois plus d'objets, les doublons arrivent plus tard (les premières semaines donnent moins d'éclats) ; l'atelier sert surtout à finir les Mythiques et Divines.
- Contrôle A7 : fabriquer un Mythique avec les seuls doublons du coffre en pin coûte ≈ 84 900 € (170 coffres ; avant v2 ≈ 73 000 €), plus que le Mythique de la boutique (50 000 €) : l'atelier est le filet de fin de collection, pas une ferme.

### 2.6 Coffre gratuit et autres coffres gagnés en jouant

| Source | Coffres | Fréquence |
|---|---|---|
| **Cadeau du jour** (coffre gratuit) | pin les jours 1 à 4 et 6, **alpin le jour 5**, **aurore le jour 7** (v3, DEC-096 ; v2 : sommet) (remplacent les « décor » Commun et Rare actuels des jours 5 et 7) | 1 par cadeau (toutes les 20 h, rien n'est perdu : `DailyGiftService`, stock `collection.chests`) |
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

**96 objets de coffre (v3, DEC-096)** ; les Limited ne s'obtiennent pas par les coffres. Entre parenthèses : v2 (54 objets).

| Le joueur n'ouvre que… | Ouvertures (médiane) | Euros (médiane) | Minutes de revenu à 10 h | 9 joueurs sur 10 |
|---|---|---|---|---|
| des coffres en pin | 3 191 (1 959) | 1 595 500 € | 232 (143) | 3 449 |
| des coffres alpins | 866 (544) | 1 299 000 € | 189 (119) | 1 001 |
| des coffres du sommet | 275 (171) | 1 237 500 € | 180 (112) | 322 |
| des coffres de l'aurore | 106 (61) | 1 272 000 € | 185 (107) | 124 |

v3 : tout avoir coûte **≈ 1,7 fois plus** qu'en v2 (179 min de revenu à 10 h au moins cher, sommet + aurore ; v2 : 106) : environ **15 h de jeu** en y mettant 20 % des recettes (v2 : ≈ 9 h). C'est l'effet voulu d'un catalogue plus grand ; contrôle A9 (au moins 90 min) largement tenu. v2 : la collection se finissait un peu plus vite qu'en v1 (la Divine a 3 objets à 5 % dans le coffre de l'aurore, contre un objet Aurore à 1 %).

Joueur qui n'achète **rien** (1 h par jour, coffres gratuits seulement, album non compté) :
- **v3 (96 objets, cadeau du jour 7 = aurore)** : partie affichée : **15 %** (semaine 1), **25 %** (2), **41 %** (4), **61 %** (8), **70 %** (12), **85 %** (26), **95 %** (52). Sur 200 parties : **46 %** en 4 semaines (médiane ; 1 sur 10 sous 43 %), **100 % en un an** (médiane), **179 parties sur 200** ont tout en un an (contrôle A11 : au moins 160). Avec l'album compté (exploration, 200 parties) : 195 sur 200.
- **Sans changer le cadeau du jour 7** (sommet), 96 objets : 94 % en un an (médiane), **6 parties sur 200** complètes : il manque des Mythiques et des Divines. D'où le coffre de l'aurore au jour 7 : +52 coffres de l'aurore par an au lieu de 52 du sommet, aucun argent (D11 non touchée). Autres voies essayées : un coffre du sommet de plus par semaine (78 sur 200, insuffisant) ; quête de la semaine Difficile en aurore (165 sur 200, proche, mais elle touche `Config/Quests`).
- **v2 (54 objets)** : 24 / 54 / 69 / 76 / 87 / 100 %. Avant v2 : 22 / 55 / 75 / 85 / 100 %. Avant DEC-089 : 24 objets, 4 raretés, 82 ouvertures en médiane (PHASE4 §B4, DEC-029 point 9).

### 2.8 Ouverture et règles d'honnêteté (Audit, règles Roblox)

- Résultat **tiré par le serveur avant l'animation** (3 s, passable), envoyé par la `Notice` `ChestOpened` ; l'animation ne montre jamais un faux « presque gagné » (la bande s'arrête nettement sur l'objet obtenu, sans ralenti au bord d'un objet rare).
- Chances et pitié **affichées avant l'achat et avant l'ouverture**, en %, total 100 %.
- Ni échange, ni revente, ni don d'objet de coffre.
- Aucun achat Robux. Si le créateur ouvre un jour les coffres aux Robux (U6), l'achat Robux sera masqué quand `PolicyService:GetPolicyInfoForPlayerAsync` renvoie `ArePaidRandomItemsRestricted` ; les coffres resteront gagnables et achetables en euros du jeu.
- Aucun message qui pousse à acheter (« Plus que 2 coffres avant un Légendaire ! » interdit ; seule la ligne neutre de la pitié est affichée dans l'écran du coffre).

### 2.9 Limited : objets d'événements (DEC-091)

**Piliers** : gestion (jouer sa station pendant l'événement), exploration (décor de saison). **Objectif joueur** : rapporter de Noël et du carnaval un souvenir que personne ne peut acheter.

| Point | Valeur |
|---|---|
| Combien | **4 la 1re année** : 2 à Noël, 2 au carnaval (`ItemsPerRarity.Limited = 4`). Les années suivantes, 2 nouveaux par événement (ajout au catalogue, jamais de réédition). |
| Comment | **En jouant pendant l'événement**, deux objectifs : 1er objet = **45 minutes** du revenu de référence gagnées auprès des clients ; 2e objet = **150 minutes** (cumul depuis le début de l'événement). Même calcul que QJ20 / QH08 (revenu de référence du cadeau du jour, borné [20 € ; 60 € × niveau] par minute), donc le même effort à tout stade de la partie. Événement « Customer » seulement : une Fête compte, une prime non. |
| Quand | Noël et carnaval, **14 jours au moins** chacun. Comptage ouvert avec les quêtes (chapitre 1 fini et 25 min de station ouverte) : rien ne distrait des 25 premières minutes. Un joueur tout nouveau pendant l'événement a son 1er objet vers **1 h 11** de jeu. |
| Effort (simulé) | 15 min par jour : 1er objet au jour 3, 2e au jour 10 (sur 14). 30 min par jour : jours 2 et 5. 1 h par jour : jours 1 et 3. Contrôle L2 : objectif ≤ 75 % du temps de jeu de l'événement à 15 min par jour. |
| Ce qui est interdit | Chance en coffre (0 partout), vitrine, prix, éclats, atelier, échange, achat (euros du jeu ou Robux), compte à rebours (aucun minuteur, aucun « dernière chance », aucun « plus que 2 jours »). Texte autorisé : « Événement de Noël : joue pour gagner 2 objets Limited » et, dans le journal, la date de fin écrite une fois (sans décompte). |
| Valeur en éclats | **Aucune** (jamais en doublon ; §2.5). |
| Album | Section « Limited » qui montre les objets possédés et ceux de l'événement en cours ; **aucune page à compléter, aucune récompense** ; les événements passés non obtenus ne laissent **pas de case vide** (anti-frustration). Les pages de catégorie ne comptent pas les Limited (§3.3). |
| Effet de jeu | Aucun (apparence d'un objet gratuit, DEC-087, comme tous les objets de collection). |
| Argent | Aucun (pas de prime D11). |

**Ce qui ne rentre pas dans la structure actuelle du Lead** (`Config/EconomyShop`) : il n'y a pas encore de bloc « événements ». À créer par le Lead quand les événements seront codés (après G4) : `Events = { Christmas = { items = 2, goalsRefMinutes = { 45, 150 }, minDays = 14 }, Carnival = { … } }`, dates fixées dans la Config (jamais calculées par le client), champ de sauvegarde de la progression de l'événement en cours (≈ 19 octets, §9).

**Critères d'acceptation** : voir §11 (Limited).

---

## 3. Boutique du jour et album

### 3.1 Vitrine

- **6 vitrines**, identiques pour tous les joueurs du jour UTC : 2 Commun, 2 Rare, 1 Épique, 1 **offre du jour à -25 %** (Légendaire 15 000 € ; le **mercredi et le dimanche** UTC, Mythique 37 500 € ; v2 : dimanche seulement).
- Prix de référence **en minutes de revenu à l'ouverture de la boutique** (§2.2) : Commun **0,83**, Rare **4,13**, Épique **12,4**, Légendaire **33**, Mythique **82,5** ; Divine (valeur de référence seulement, jamais vendue) **248**. Avec la courbe actuelle : 500 €, 2 500 €, 7 500 €, 20 000 €, 50 000 € (150 000 €). **Divine et Limited : jamais en vitrine** (`Config/Rarities.inShop = false`, vérifié au démarrage par `LiveChecks`, pas par un prix nul).

| Rareté | Prix de référence (min) | Prix (courbe actuelle) | Minutes de revenu à 40 min · 1 h 30 · 3 h · 6 h · 10 h |
|---|---|---|---|
| Commun | 0,83 | 500 € (avant : Basique 300 €, Commun 800 €) | 0,8 · 0,4 · 0,2 · 0,1 · 0,1 |
| Rare | 4,13 | 2 500 € | 4,2 · 2,0 · 1,1 · 0,6 · 0,4 |
| Épique | 12,4 | 7 500 € | 12,5 · 6,0 · 3,2 · 1,7 · 1,1 |
| Légendaire (offre -25 %) | 33 × 0,75 | 15 000 € | 25 · 12 · 6,5 · 3,5 · 2,2 |
| Mythique (offre du mercredi et du dimanche, -25 %) | 82,5 × 0,75 | 37 500 € | 62 · 30 · 16 · 8,7 · 5,5 |

- **Rotation garantie** (pas de hasard au jour le jour) : chaque rareté a une liste mélangée une fois pour toutes ; chaque jour prend les objets suivants de la liste. Simulé sur 400 jours : **chaque objet revient en 28 jours au plus**. v3 (96 objets) : Commun 15 jours, Rare 12, Épique 18, Légendaire 17, **Mythique 28** (v2 : 10, 6, 9, ≈ 7, 28). Manquer un jour ne fait rien perdre.
- **La règle des 28 jours reste tenable avec 96 objets (DEC-096), à une condition** : l'offre Mythique passe à **2 jours par semaine** (mercredi et dimanche). Avec le dimanche seul, 8 Mythiques reviendraient en **56 jours** (contrôle B1 en échec). Conséquence : l'offre Légendaire passe de 6 à 5 jours par semaine (12 objets en 17 jours au plus). **Le Mythique est maintenant à la limite exacte (28 jours)** : ajouter un Mythique au catalogue demandera un 3e jour d'offre Mythique ou une 7e vitrine. Divine : jamais en vitrine (inchangé).
- **Pour le Lead** (structure) : `Shop.SundayOfferRarity` ne suffit plus ; ajouter par exemple `MythicOfferWeekdays = { 0, 3 }` (0 = dimanche, 3 = mercredi, jour UTC), lu par la rotation. Tant que ce champ n'existe pas, la valeur est seulement dans la simulation (`MYTHIC_OFFER_WD`) et en commentaire dans `Config/EconomyShop`.
- Un objet déjà possédé reste visible avec « Déjà dans ta collection » (pas achetable). Achat : `vérifier → TryDebit("Shop") → écrire`, sans yield.
- **Aucun compte à rebours, aucun message pressant.** Texte autorisé : « La vitrine change chaque jour. » Interdits : minuteur, « Dernière chance », « Plus que 2 h ».
- La boutique s'ouvre avec les coffres (1 000e client, ≈ 40 min).

### 3.2 Pourquoi ces prix

- Les premiers achats possibles valent moins d'une minute de revenu (Commun 0,8 min à l'ouverture de la boutique, contrôle B3) ; les Rares coûtent ≈ 2 min à 1 h 30 ; l'offre Légendaire est un « grand achat » à ≈ 12 min à 1 h 30 et ≈ 3,5 min à 6 h.
- Joueur qui met **5 %** de ses recettes en cosmétiques dès 40 min : hôtel +2 min, village +5 min, améliorations finies +12 min (6 h 29 → 6 h 40). Collectionneur à **10 %** : hôtel +5 min, améliorations +26 min (sous les 45 min de tolérance de DEC-064).
- Rythme DEC-043 : en comptant les coffres qu'il achète, le joueur n'a jamais plus de 3,3 min sans achat (5 % ou 10 %). Sans les compter, l'écart entre deux constructions monte de 3,9 à 4,5 min, **seulement entre 6 h 30 et 6 h 55** (dernières améliorations).

### 3.3 Album (« Album de la collection »)

**12 pages** : une par rareté **des coffres** (6) et une par catégorie (6). Page complète → récompense **une seule fois**, réclamée par un **indice entier** de page (liste fermée, ordre ci-dessous = bits sauvegardés, figé au lancement).

| N° | Page complète | Récompense |
|---|---|---|
| 1 | Commun (30 objets) | 1 coffre du sommet |
| 2 | Rare (24) | 2 coffres du sommet |
| 3 | Épique (18) | 1 coffre de l'aurore |
| 4 | Légendaire (12) | 2 coffres de l'aurore |
| 5 | Mythique (8) | 3 coffres de l'aurore |
| 6 | Divine (4) | 2 500 éclats + **cadre doré de l'album** (cosmétique) |
| 7 à 12 | Chaque catégorie (16 objets de coffre, v2 : 9 ; décor, façades, tenues, skis, effets, enseignes) | 1 coffre du sommet |

- **v3** : mêmes 12 pages et mêmes récompenses (aucune page n'est ajoutée : l'ordre des bits sauvegardés ne bouge pas). Les pages sont plus longues à finir ; elles ne sont pas comptées dans le joueur qui n'achète rien (prudent).
- **v2** : la page Basique (1 coffre alpin) disparaît avec la rareté ; la page Céleste devient Divine et reçoit aussi le cadre doré (qui était sur la page Aurore). **Aucune page Limited** : un joueur arrivé après un événement ne pourrait jamais la finir. Les pages de catégorie ne comptent **que les objets de coffre** : un Limited rangé dans « décor » ne bloque jamais la page décor (règle pour `ShopRules`, Lead).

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
- **Pourquoi pas d'argent au jour le jour** (le plan proposait 1 / 2 / 4 min par jour) : la simulation montre que les primes existantes prennent déjà 27,3 % de l'argent gagné (1 h par jour) et 34,8 % (30 min par jour). Avec 1 / 2 / 4 min par jour en plus, la part dépasse 35 % pour tous les rythmes courts et le serveur rognerait les trouvailles de Steve. Les quêtes du jour récompensent en XP, éclats et coffre : de vraies satisfactions, sans argent.
- **XP des quêtes : confirmée (2026-12-09)**. Source `"Quest"` = **part du niveau en cours** (`XpRules.PercentXp(xpShare, niveau)`, arrondi au-dessus, minimum 1), lue dans `Config/EconomyShop.Quests.Rewards[...].xpShare` (pas d'entrée dans `Xp.Pct`) : jour Facile **0,10**, Moyenne **0,20**, Difficile **0,30** ; semaine Facile **0,30**, Moyenne **0,50**, Difficile **0,80**. Repères de la même échelle (`Config/EconomyProgression.Xp.Pct`) : mission 0,30, fin de chapitre 0,50, étoile 0,50. Une quête du jour Difficile vaut une mission ; aucune quête ne donne un niveau entier. Total : 0,6 niveau par jour + 1,6 par semaine = **9 %** des niveaux gagnés pour 30 min par jour (5 % pour 1 h). Contrôles C6 (≤ 12 %) et C8 (cohérence avec `Xp.Pct`, lue dans la Config).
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
| QJ08 | F | Chocolat de Steve dans ta cabane | 1 | | |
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
| QH02 | **D** | Chocolats | **1 200 / 1 400 / 2 450 / 3 850** | 121-184 → 75 à 93 | **passe en Difficile** (objectifs ×3,5 ; avant : Facile 350 / 400 / 700 / 1 100) pour garder 2 quêtes socle de la semaine en Difficile (voir sous le tableau) |
| QH03 | F | Dame {n} pistes | 6 / 6 / 8 / 8 | | 3 nuits par heure |
| QH04 | F | Améliorations | 8 / 10 / 12 / 12 | | s'il reste {n} pastilles |
| QH05 | F | Chocolat de Steve {n} jours | 3 | | |
| QH06 | M | Lance {n} Fêtes | 2 / 2 / 3 / 3 | | **condition : au moins 3 Fêtes en stock au tirage** (voir sous le tableau) |
| QH07 | M | Skieurs de nuit | 450 / 500 / 850 / 1 300 | 80-103 → 45 à 63 | |
| QH08 | M | Argent des clients | k = **100** min | ≈ 100 | la narration proposait 90 |
| QH09 | M | Visites du Guide | — / 3 / 3 / 3 | | |
| QH10 | M | Pannes réparées | 3 / 4 / 4 / 4 | | |
| QH11 | D | Argent des clients | k = **200** min | ≈ 200 | la narration proposait 180 |
| QH12 | D | Skieurs pendant les Fêtes | 225 / 270 / 450 / 700 | 7 (trois Fêtes) | la narration proposait 6 000 au P3 (≈ 33 Fêtes) : impossible ; **condition : au moins 3 Fêtes en stock au tirage** |
| QH13 | D | Étapes de grands bâtiments | — / 5 / 5 / 4 | | s'il en reste {n} |
| QH14 | **M** | Pistes damées à la perfection | — / 4 / 5 / 6 | | **passe en Moyenne** (même raison que QJ24) |
| QH15 | D | Visiteurs exaucés | — / 3 / 4 / 4 | | ≈ 8 visites en 3 h 30, 70 % exaucées |

**Fêtes de la semaine (QH06, QH12 ; question 5 de `QUETES_V2.md`, corrigée le 2026-12-09)**. Constat : les deux quêtes étaient « socle » ; la seule source garantie de Fêtes est le cadeau du jour (jours 2 et 6 du cycle : **2 Fêtes par semaine** au plus) ; l'arbre en donne d'autres, mais seulement aux joueurs qui prennent ces compétences. QH06 demande 3 Fêtes aux paliers P3 / P4 et QH12 ≈ 3 Fêtes à tous les paliers (1,5 fois QJ27, qui en demande 2). Un joueur qui n'a que le cadeau du jour ne pouvait pas les finir.
- **Condition retenue : « au moins 3 Fêtes en stock au tirage »** pour QH06 et QH12 (nouvelle condition `PartyStock3`, sur le modèle de `PartyStock1` / `PartyStock2` de QJ14 / QJ27). Le stock est lu par le serveur au tirage (aucune donnée nouvelle à sauvegarder). Pour QH06 aux paliers P1 / P2 (objectif 2), la condition est plus stricte que nécessaire : jamais trop lâche, et une seule règle à coder.
- Les Fêtes lancées comptent pour toutes les quêtes actives à la fois (mêmes événements `PartyStarted` / `PartySkierWelcomed`) : QJ14, QJ27, QH06 et QH12 ne se disputent pas les Fêtes.
- Simulation D2 (joueur qui ne reçoit que les Fêtes du cadeau du jour, 52 semaines) : **avant**, QH06 impossible 49 semaines sur 52 et QH12 52 sur 52 ; **après**, 0 tirage impossible. Joueur qui garde ses Fêtes : les deux quêtes sont tirables 33 semaines sur 52 ; joueur qui lance chaque Fête tout de suite : jamais tirées (il reçoit d'autres quêtes de la semaine, rien n'est perdu).
- **Effet de bord corrigé** : `LiveChecks.Quests` exige au moins 2 quêtes « socle » (condition `Base`, objectif P1 > 0, événement émis) par cadence et difficulté. Sans QH12, la semaine en Difficile n'en garde qu'une (QH11) et la Config des quêtes serait refusée. Correction : **QH02 « Chocolats de la semaine » passe de Facile à Difficile**, objectifs ×3,5 (**1 200 / 1 400 / 2 450 / 3 850**, 121 à 184 min au début du palier pour le profil le plus lent, 75 à 93 min en fin de palier : dans la fourchette du contrôle D1 pour 3 h 30 visées). Quêtes socle au palier P1, avant → après (lu dans `Config/Quests`, contrôle D3) : semaine Facile 3 → 2 (QH01, QH03), Moyenne 3 → 2 (QH07, QH08), Difficile 2 → 2 (QH11, QH02) ; jour inchangé. Toujours 42 quêtes, dont 15 de la semaine (les tests du Lead comptent 42 et 15).
- Modification à faire par le Lead (ses fichiers) : `Types/Quest.QuestRequirement` + `"PartyStock3"` ; `Config/Quests` : `requires = "PartyStock3"` pour QH06 et QH12, QH02 en `"Hard"` avec les objectifs ci-dessus ; `QuestRules` (lot G5) : stock de Fêtes ≥ 3 au tirage.

Changements de difficulté (QJ24, QH14, QH02), palier P4 et condition de QH06 / QH12 : à reporter dans `QUETES_V2.md` par le narrative-designer (son fichier).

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
| Arrivée | **fin du chapitre 2** (mission Ch02M3 réussie, scène `SCENE_CH02_SKIS_D_EMILE.md`) : Marcel offre « les skis de Steve » vers **25 min** (joueur central ; 18 min au plus tôt, ≈ 30 min au plus tard) |
| Prix | **gratuit** (objet de l'histoire). Le ×2 à pied hors des pistes reste jusqu'à la motoneige (DEC-090) |
| Avance sur les courses | **88 min (rapide), 93 min (central), 103 min (prudent)** pour apprendre à skier sur ses propres pistes |
| Vitesse sur neige (studs/s) | plat (pas de patineur) **36** ; croisière en descente **55** ; maximum piste verte ou bleue **70**, rouge ou noire **80** |
| Montée raide | on marche skis à l'épaule (20, course 32) |
| Rappel à pied | marche 20, course 32, ×2 du début 40 (`Config/Movement`, codé) |

- Sur la neige, les skis vont aussi vite que le ×2 (plat 36, soit 90 % de 40) et plus vite en descente (55). Hors neige, le ×2 à pied est gardé (DEC-090).
- Valeurs pour `Config/Movement` (propriétaire : Lead, déjà reportées au lot G1) ; la scène existe : `docs/narrative/SCENE_CH02_SKIS_D_EMILE.md`.

**Écart avec la narration, tranché le 2026-12-09 : la narration a raison (≈ 25 min).** La v1 de ce document comptait la fin du chapitre 2 vers 36 à 41 min, une hypothèse d'avant DEC-049 / DEC-052 (chapitre 2 calé sur les sections 1 et 2 du télésiège de Steve, ouvert à la fin du carnet). Recalcul sur le parcours central (`economy_upgrades_sim`) : carnet 12:41 ; sections 1 et 2 achetées à 14:04 et 16:05 ; rumeurs du guichet (2.2) finies 180 s après le carnet ; empreintes + cinématique + scène des skis ≈ 2 min → **18 min au plus tôt** si le joueur y va tout de suite. Le repère de la narration (`CHAPITRE_02_PREMIERS_CLIENTS.md` §1 : ≈ 12:41 → ≈ 25 min) compte le joueur qui construit d'abord ; au plus tard, 2.3 s'ouvre de toute façon avec la section 3 (26:27) → ≈ 30 min. Retenu : **18 / 25 / 30 min** (rapide / central / prudent).
Conséquences : aucune valeur économique ne change (skis gratuits, pas de prime) ; l'avance sur les courses grandit (88 à 103 min au lieu de 70 à 92) ; les skis arrivent avant l'ouverture des quêtes (26 min), sans effet sur elles. Les trouvailles du chapitre 2 tombent avant 25 min (plafond 5 €, GDD §11.3) : la simulation garde ses moments de missions à partir de 28 min (chapitre 3 et suivants), ce qui surestime un peu la part des primes (prudent). Contrôle E4.

---

## 9. Garde-fous

| Garde-fou | Règle | Vérification |
|---|---|---|
| D11 | Aucun objet n'a d'effet de jeu ; aucun bonus ni multiplicateur ; primes nouvelles ≤ 10 min de revenu (max réel : 5 min, quête Difficile de la semaine) | C1, C5, §2.1 |
| Plafond 35 % | Raisons `"Quest"`, `"Vip"`, `"Race"` comptées dans `stats.bonusEarned` (`EconomyRules.CountsAsBonus`) et rognées par `StoryRules.BonusCap` | C2 à C4 |
| earnRate et largeCredit | Les 10 primes nouvelles en argent dépassent 300 € dès 1 h et parfois la moitié du seuil earnRate : elles passent par des **payeurs réservés** (`IssueQuestPayer`, `IssueVipPayer`, `IssueRacePayer`), montants bornés par la Config, **exclus des deux gardes comme la prime du Guide**. Les coffres et la boutique ne font que des débits (`"Chest"`, `"Shop"`, comptés dans `totalSpent`, jamais remboursés sauf échec technique) | G1, G2 ; `economy_earnrate_guard_check` inchangé (passe) |
| Temps sans achat (DEC-043) | Jamais plus de 4 min sans achat ; les cosmétiques ne retardent la station que de quelques minutes (5 %) à 26 min (10 %) | F1 à F3 |
| Limited (DEC-091) | Jamais en coffre, en vitrine, à l'atelier ; aucun éclat ; aucune page d'album ; gagnés en jouant 15 min par jour pendant l'événement ; aucun compte à rebours | L1 à L3, §2.9 |
| Sauvegarde (DEC-065) | + ≈ 585 octets (v3 : 100 objets en bits, +7 octets) : pire cas estimé **21 085 / 24 576** (base : 20 100 mesurés + 400 pour le lot village). Estimation du Lead au lot G1 (champs v16 au plafond du format, 96 objets) : 22 400, + 19 pour la progression d'événement = **22 419**. À mesurer par `RunAll` | H1 |

Détail sauvegarde (JSON compact estimé) : objets possédés en bits (100 objets dont 4 Limited, 23 o ; v2 : 58 objets, 16 o), objet posé par emplacement (220 o), 4 coffres en stock + éclats + 7 compteurs de pitié (58 o), boutique et 12 pages d'album (35 o), événement en cours (19 o), quêtes (140 o), visiteurs (37 o), courses (38 o), skis (15 o).

---

## 10. Valeurs pour la Config (à reporter par le Lead)

Module `src/shared/Config/EconomyShop.luau` (structure : Lead, lot G1 ; valeurs : ce document), qui **remplace** `EconomyAlpha.Chests`. **État au 2026-12-09 : valeurs v2 (7 raretés) recopiées par l'économie** ; contrôle K1 de la simulation : Config = simulation (objets par rareté, prix, mise en vente, chances, pitié, éclats, vitrine, album, récompenses des quêtes), 0 écart.
- `ItemsPerRarity` (v3, DEC-096, recopié) : Common 30, Rare 24, Epic 18, Legendary 12, Mythic 8, Divine 4, Limited 4 ;
- `DailyChests` (v3, recopié) : Pine ×4, Alpine, Pine, **Glow** (jour 7 ; v2 : Summit) ; contrôlé par K1 depuis la v3 ;
- `Shop` : offre Mythique le mercredi et le dimanche (champ à créer par le Lead, §3.1) ; `DuplicateShards` 5 / 25 / 60 / 150 / 400 / 1 000 ; `CraftShards` 20 / 100 / 240 / 600 / 1 600 / 4 000 (aucune entrée Limited) ;
- `Chests` : prix 50 000 / 150 000 / 450 000 / 1 200 000 centimes (= 0,83 / 1,16 / 2,12 / 3,0 min à la mise en vente), chances du §2.3, pitié du §2.4 (du plus bas au plus haut) ;
- `Shop.Prices` : Common 50 000, Rare 250 000, Epic 750 000, Legendary 2 000 000, Mythic 5 000 000 centimes ; 2 vitrines Commun ;
- `Album` : 12 pages (§3.3), cadre doré sur la page Divine, aucune page Limited ;
- `Quests.Rewards` (§4.1), `Vip` (§6), `Races` (§7) : inchangés.
- **`Provisional` reste à `true`** (consigne du Studio Director du 2026-12-09 : refonte de l'économie à l'étude chez le créateur). Pour le passer à `false` plus tard, le Lead doit aussi : appliquer la condition `PartyStock3` de QH06 / QH12 et QH02 en Difficile (§4.3) ; mettre à jour `tests/unit/LiveContracts.spec` (il attend « Provisional » pour chaque système) ; savoir que cela rend la Config des quêtes et des visiteurs utilisable par `LiveChecks`.
- **Hors de la structure actuelle** : le bloc des événements Limited (§2.9) n'existe pas encore ; à créer par le Lead quand les événements seront codés. Les prix restent des euros (centimes) dans la Config ; leur définition en minutes est dans ce document et la simulation (`CHEST_PRICE_MIN`, `SHOP_PRICE_MIN`).
- `Config/EconomyProgression.Daily.Days` : ajouter `chest` à chaque jour (pin ; jour 5 alpin ; jour 7 sommet) et retirer `decor` des jours 5 et 7 (lot G3, `EconomyShop.DailyChests`).

Vérifications au démarrage (`LiveChecks`, Lead) : chances = 10 000 par coffre ; chaque rareté tirable a au moins un objet ; prix entiers ; pitié ordonnée ; Divine et Limited absents de la vitrine ; Limited jamais dans un coffre.

---

## 11. Critères d'acceptation (testables)

- [ ] `ChestRules` : 10 000 tirages par coffre en Studio (graine fixe) donnent les taux réels du §2.4 à ± 1,5 point.
- [ ] La pitié se déclenche exactement au N-ième coffre sans la rareté (Épique+ au 10e coffre alpin), puis repart à 0 ; une rareté obtenue normalement remet aussi le compteur à 0.
- [ ] Un coffre gratuit et un coffre acheté du même type utilisent la même table de chances et le même compteur de pitié.
- [ ] Doublon → éclats du §2.5 ; l'atelier refuse un objet déjà possédé, un exclusif ou des éclats insuffisants ; il accepte un objet d'une rareté plus haute payé avec des éclats de doublons plus bas.
- [ ] Achat de coffre ou de vitrine sans assez d'argent : refusé, rien ne change (ni pitié, ni inventaire, ni vitrine) ; erreur simulée après le débit : remboursé (`"Refund"`).
- [ ] Une variante posée a la même beauté et le même plafond que l'objet gratuit (spec du lot beauté, DEC-087) ; des skis de coffre ont la même vitesse que les skis offerts.
- [ ] Deux horodatages du même jour UTC donnent la même vitrine ; mercredi et dimanche → Mythique ; sur 60 jours simulés, chaque objet de vitrine apparaît au moins une fois tous les 28 jours.
- [ ] Aucun texte de la boutique ne contient de minuteur ni de compte à rebours (relecture des `Strings.Shop.*` par le QA).
- [ ] Une page d'album se réclame une fois ; elle ne donne jamais d'argent.
- [ ] Quêtes : une quête du jour ne crédite jamais d'argent ; une quête de la semaine crédite k × référence bornée [20 € ; 60 € × niveau], arrondie à 10 € ; plafond D11 → montant réduit et affiché.
- [ ] Les primes `"Quest"`, `"Vip"`, `"Race"` augmentent `bonusEarned` et ne déclenchent ni « largeCredit » ni « earnRate ».
- [ ] Course : prime versée une seule fois par médaille et par piste ; une 2e médaille d'or ne paie rien.
- [ ] Visiteur : prime et coffre seulement à la 1re demande exaucée de ce visiteur ; visite suivante exaucée : 0 €.
- [ ] Skis : reçus à la réussite de Ch02M3 (vers 25 min au parcours central) ; sur la neige, vitesse mesurée en Play conforme au §8 (± 10 %) ; à pied hors des pistes, le ×2 reste (DEC-090).
- [ ] Limited : aucune chance Limited dans un coffre (Config refusée sinon) ; aucun prix Limited en vitrine ; l'atelier refuse un Limited ; un événement donne ses 2 objets aux objectifs de 45 et 150 minutes de revenu de référence gagnées pendant l'événement, une seule fois, jamais un objet déjà possédé ; aucun texte d'événement ne contient de minuteur (relecture QA des `Strings`).
- [ ] Album : aucune page Limited ; une page de catégorie se complète sans les Limited de sa catégorie ; la page Divine donne 2 500 éclats et le cadre doré.
- [ ] Quêtes : QH06 et QH12 ne sont jamais tirées avec moins de 3 Fêtes en stock ; QH02 est une quête de la semaine Difficile ; `LiveChecks.Quests` ne signale que « Provisional ».
- [ ] `economy_shop_v2_sim.py` : 57/57 (dont K1 : Config = simulation, coffres du cadeau du jour compris ; A11 : 200 parties du joueur qui n'achète rien) ; toutes les autres simulations `economy_*` inchangées.

---

## 12. Écarté ou hors lancement

Robux (coffres, objets, boosts) : rien avant la décision du créateur en U6 · fusion 3 → 1 de Gemini (remplacée par les éclats, DEC-089) · clés · titres · argent de l'album · prime de participation aux courses · compte à rebours de vitrine · quêtes « ouvre un coffre », « achète en boutique », « connecte-toi N jours », « joue avec un ami » · améliorations de skis payantes · objets de coffre liés à des activités absentes (snowboard, parapente, pêche, motoneige du joueur) · Limited achetables, en coffre ou réédités · boosts payants (×3 / ×4) et cosmétiques « flex » : à l'étude chez le créateur (touchent D11), **non simulés ici**.

---

## 13. Simulation

Commande (vérifiée le 2026-12-09, v3) : `py -3 -I -X utf8 tools/validation/economy_shop_v2_sim.py` → « TOUS LES CONTRÔLES PASSENT (57/57) » (v3 : A10 assoupli à 90 % en un an pour la partie affichée, A11 ajouté sur 200 parties, K1 vérifie aussi `DailyChests` ; avant / après au §2.7 et §3.1 ; v2 : 56/56) (v1 : 48/48 ; ajoutés : C8 parts d'XP, D2 Fêtes, D3 quêtes socle, E4 skis, L1 à L3 Limited, K1 Config = simulation). Déterministe (graines fixes), lecture seule de la Config (`EconomyShop`, `EconomyProgression`, `Quests`). Prix définis en minutes, euros dérivés (§2.2). Avant / après v2 : tableaux du §2.3 (valeur / prix), §2.5 (A7), §2.7 (collection), §4.3 (D2, D3), §8 (skis) ; §5 et F inchangés (aucune prime ni prix de coffre changé). Toutes les autres simulations `economy_*` relancées le même jour : inchangées (seule `Config/EconomyShop` a changé, aucune autre simulation ne la lit), `economy_sim.py` toujours en échec connu (« ElementOrder introuvable », relevé le 2026-12-08, hors de ce lot).

Hypothèses principales (à confirmer en Play) : moments des missions de l'histoire (§1 du script) ; taux de chocolats (20 %), de locations (50 %), de ventes du village (25 %), arrivées de nuit (moitié) ; 70 % des visiteurs exaucés ; médailles de course 10, 40 et 150 min après l'ouverture ; part des primes sans les objectifs du village (marge de 2 points gardée) ; joueur qui n'achète rien : coffres de l'album non comptés (prudent), visiteurs légendaires tous gardés sur l'hôtel niv. 2 dans le calcul des primes (V15 arrive en vrai au grand chalet, 6 h 08).

---

## 14. Points pour le créateur

Points 1 à 3 de la v1 : **tranchés** (DEC-090 : quêtes du jour sans argent, ×2 à pied gardé ; DEC-091 : 7 raretés, le nom « Aurore » est remplacé). Nouveaux points de la v2, à faire valider par le Studio Director (aucun ne change la vision) :
1. **Limited** : 2 objets par événement (Noël, carnaval), gagnés en jouant (45 et 150 minutes de revenu pendant 14 jours au moins), jamais réédités, sans page d'album ; la date de fin peut être écrite une fois dans le journal, sans décompte. **Recommandation : oui.**
2. **Commun à 500 €** (fusion de Basique 300 € et Commun 800 €), 54 objets de coffre (9 par catégorie). **Recommandation : oui.** (v3 : 96 objets, DEC-096.)
4. **v3 (DEC-096)**, à faire valider par le Studio Director : cadeau du jour 7 = **coffre de l'aurore** (au lieu du sommet) pour que le joueur qui n'achète rien finisse toujours la collection en un an (médiane) ; offre Mythique **2 jours par semaine** pour tenir la règle des 28 jours. **Recommandation : oui** pour les deux ; aucun des deux ne touche D11 (aucun argent).
5. **v4 (§16.5), à valider par le créateur** : nouvelle liste des hautes raretés (objets perso, décors spectaculaires, objets à utiliser), 7e catégorie « Objets à utiliser » (13e page d'album), réglage « Les boules de neige peuvent me toucher » par défaut « Amis seulement », 6 Légendaires modélisés déplacés vers les achats de la station. **Recommandation : oui.**
3. **Refonte de l'économie à l'étude** (multiplicateur global, boosts) : les prix de ce document sont en minutes de revenu, donc un multiplicateur global se reporte en relançant la simulation. Les boosts payants n'y sont pas simulés (D11 en vigueur).

## 15. Courbe B (DEC-093, étape 2) : prix par palier de renommée

Source : `ARGENT_QUI_ACCELERE.md` §20. Valeurs dans `Config/EconomyRenown.luau` (`ShopMinutes`, `Tiers[p].refStartCents`, `questRefCapCents`). **Enabled = false** : les prix de `EconomyShop` ci-dessus restent ceux du palier 0 (`Provisional = true` inchangé).

Règle : prix = minutes de recette du §2.2 et du §3.1 × revenu de début du palier du joueur, arrondi à 2 chiffres significatifs. La collection reste un objectif à chaque palier, et un coffre vaut toujours le même temps de jeu.

> **Remplacé pour les coffres le 2026-12-10** (COFFRES_V7 §21) : minutes 0,83 / 2,5 / 7,4 / 20, même ancrage que la vitrine. Les colonnes Alpin, Sommet et Aurore ci-dessous sont périmées ; prix par palier : COFFRES_V7 §21.2 ou `economy_chest_launch_sim.py`.

| Palier | Pin | Alpin | Sommet | Aurore | Commun | Rare | Épique | Légendaire | Mythique |
|---|---|---|---|---|---|---|---|---|---|
| 0 | prix actuels | | | | | | | | |
| 1 | 250 € | 350 € | 640 € | 900 € | 250 € | 1,2 k € | 3,7 k € | 9,9 k € | 25 k € |
| 2 | 2,5 k € | 3,5 k € | 6,4 k € | 9 k € | 2,5 k € | 12 k € | 37 k € | 99 k € | 250 k € |
| 3 | 21 k € | 29 k € | 53 k € | 75 k € | 21 k € | 100 k € | 310 k € | 820 k € | 2,1 M € |
| 4 | 170 k € | 230 k € | 420 k € | 600 k € | 170 k € | 830 k € | 2,5 M € | 6,6 M € | 16 M € |
| 5 | 1,2 M € | 1,7 M € | 3,2 M € | 4,5 M € | 1,2 M € | 6,2 M € | 19 M € | 50 M € | 120 M € |
| 6 | 8,3 M € | 12 M € | 21 M € | 30 M € | 8,3 M € | 41 M € | 120 M € | 330 M € | 820 M € |
| 7 | 50 M € | 70 M € | 130 M € | 180 M € | 50 M € | 250 M € | 740 M € | 2 Md € | 5 Md € |
| 8 | 420 M € | 580 M € | 1,1 Md € | 1,5 Md € | 420 M € | 2,1 Md € | 6,2 Md € | 16 Md € | 41 Md € |
| 9 | 3,7 Md € | 5,2 Md € | 9,5 Md € | 14 Md € | 3,7 Md € | 19 Md € | 56 Md € | 150 Md € | 370 Md € |
| 10 | 15 Md € | 21 Md € | 38 Md € | 54 Md € | 15 Md € | 74 Md € | 220 Md € | 590 Md € | 1,5 Bn € |

- **Quêtes** (§4) : objectifs en minutes de revenu (QH11 : 200 min) plafonnés par `Tiers[p].questRefCapCents` = 1,5 × revenu de fin du palier. Cette valeur remplace `RefCapPerLevelCents × niveau`. Les primes fixes en euros sont multipliées par `TierScale[p]`, **lu au moment du tirage de la quête et sauvegardé avec elle** (relecture QA m11 : sinon, attendre le palier suivant pour récupérer une quête rapporterait ×1,5 à ×2).
- **Visiteurs légendaires** (§6) : primes fixes × `TierScale[p]`. Les primes en minutes suivent la recette.
- **Part des primes D11 (§5)** : elle reste calculée en minutes de recette. Elle ne change donc pas, puisque les deux suivent la même échelle. Le nouveau simulateur ne l'a **pas** re-vérifiée : à faire quand le Lead branchera la couche B.

## 16. Catalogue de 96 objets (DEC-096) et échelle de prestige (DEC-097) : liste pour l'Art

### 16.1 Règle de prestige appliquée à la liste (DEC-097)
Dans **chaque catégorie**, chaque rareté est nettement au-dessus de la précédente : le Commun le plus beau reste sous le Rare le moins beau, et ainsi jusqu'à Divine. La rareté se voit dans l'objet lui-même (travail, matières, rareté réelle), pas seulement dans la couleur du cadre. Barème de l'Art (Art Bible §47.3, à compléter par la grille notée de DEC-097 point 2) :

| Rareté | Ce qui change (minimum) | Les ajouts de ce lot |
|---|---|---|
| Commun | autre couleur, autre bois, autre motif de la palette (variante légère) | 10 : recolorations et textures seulement |
| Rare | + un accessoire (coussin, jardinière, franges, lanière de cuir) | 12 : un accessoire posé sur un objet existant |
| Épique | fer forgé, sculpture, marqueterie : un vrai travail d'artisan | 9 : habillage nouveau sur la même emprise |
| Légendaire | **objet vraiment nouveau** : dorures, laiton, lanterne, gravure ; silhouette reconnaissable de loin | 6 : modèles nouveaux |
| Mythique | **forme unique et spectaculaire** (glace taillée, cristal, clocher) | 4 : modèles nouveaux |
| Divine | forme unique + une pièce `_Aurora` animée (arc-en-ciel doré) | 1 : effet nouveau |

Contraintes inchangées : DEC-087 (apparence d'un objet gratuit, mêmes effets, **même emprise**), DEC-050 (aucune marque, aucun texte), aucune PointLight ni particule permanente pour un objet posé (§47.3, DEC-082), mêmes taux de particules que l'effet gratuit, aucune activité absente du lancement (pas de snowboard, parapente, pêche). Les **noms et identifiants sont des noms de travail** (≤ 16 caractères, `IsCatalogId`), gelés seulement à la première sauvegarde publiée.

### 16.2 Répartition (16 par catégorie)

| Catégorie | Commun | Rare | Épique | Légendaire | Mythique | Divine | Total | Ajouts |
|---|---|---|---|---|---|---|---|---|
| `Decor` | 5 (+1) | 4 (+2) | 3 (+2) | 2 (+1) | 2 (+1) | 0 | 16 | 7 |
| `Facade` | 5 (+2) | 4 (+2) | 3 (+1) | 2 (+1) | 1 (+1) | 1 | 16 | 7 |
| `Outfit` | 5 (+2) | 4 (+2) | 3 (+1) | 2 (+1) | 2 (+1) | 0 | 16 | 7 |
| `Skis` | 5 (+2) | 4 (+2) | 3 (+2) | 2 (+1) | 1 | 1 | 16 | 7 |
| `Effect` | 5 (+2) | 4 (+2) | 3 (+1) | 2 (+1) | 1 | 1 (+1) | 16 | 7 |
| `Sign` | 5 (+1) | 4 (+2) | 3 (+2) | 2 (+1) | 1 (+1) | 1 | 16 | 7 |
| **Total** | **30 (+10)** | **24 (+12)** | **18 (+9)** | **12 (+6)** | **8 (+4)** | **4 (+1)** | **96** | **42** |

Le 4e Divin va aux **effets** (un feu d'artifice de la Fête se voit de toute la station et ne coûte qu'une texture de particules) ; décor et tenues prennent un 2e Mythique à la place.

### 16.3 Les 42 objets à ajouter (noms de travail)

**Décor** (`Decor`, 7)
| id | Nom | Rareté | Base | Idée |
|---|---|---|---|---|
| `DeckchairStripe` | Transat rayé | Commun | `Deckchair` | toile rayée crème et rouge, recoloration |
| `SnowmanSkier` | Bonhomme skieur | Rare | `Snowman` | + paire de vieux skis et bâtons plantés |
| `DeckchairFur` | Transat aux peaux | Rare | `Deckchair` | + peau et coussin de laine |
| `BenchCarved` | Banc sculpté | Épique | `Bench` | dossier sculpté de sapins et de chamois |
| `LampForged` | Lampadaire forgé | Épique | `Lamp` | fût de fer forgé à volutes, lanterne ajourée |
| `SleighBench` | Banc-traîneau doré | Légendaire | `Bench` | traîneau ancien sur patins dorés, lanterne de laiton à l'avant, couverture de velours ; même emprise que le banc |
| `LampIceCrystal` | Lampadaire de glace | Mythique | `Lamp` | colonne de glace taillée, lanterne de cristal (Neon, aucune PointLight) |

**Façades** (`Facade`, 7)
| id | Nom | Rareté | Base | Idée |
|---|---|---|---|---|
| `InnShutGreen` | Auberge vert sapin | Commun | `Inn1` | volets et porte vert sapin, recoloration |
| `GroomerOxblood` | Garage sang-de-bœuf | Commun | `Groomer` | bardage sang-de-bœuf, recoloration |
| `ShopAwning` | Boutique à l'auvent | Rare | `Shop1` | + auvent rayé et jardinières (réemploi lots A et F) |
| `CafeSkiRack` | Café aux râteliers | Rare | `Cafe` | + râteliers de vieux skis et luges contre la façade |
| `InnCarvedBalc` | Auberge aux balcons découpés | Épique | `Inn1` | balcons à planches découpées, consoles sculptées |
| `RentalMaster` | Location du maître artisan | Légendaire | `Rental` | frise peinte sous le toit, enseigne de fer forgé doré, lanternes de laiton |
| `CafeClockTower` | Café à l'horloge | Mythique | `Cafe` | clocheton à horloge peinte et cloche sur le faîte (habillage, même emprise au sol) |

**Tenues** (`Outfit`, 7) : accessoires rigides de préférence (les vêtements classiques attendent le gabarit officiel, §3.3 du catalogue de l'Art).
| id | Nom | Rareté | Idée |
|---|---|---|---|
| `BeanieGlacier` | Bonnet bleu glacier | Commun | recoloration du bonnet à pompon |
| `MittensKnit` | Moufles tricotées | Commun | moufles rouges à flocon (accessoires de mains) |
| `GogglesRetro` | Lunettes de glacier | Rare | verres ronds, œillères de cuir |
| `EarmuffsFur` | Cache-oreilles fourrés | Rare | arceau de laiton, fourrure claire |
| `PackGuide` | Sac de guide | Épique | sac de cuir et de toile, corde lovée, piolet de bois (dos) |
| `LanternStaff` | Bâton du veilleur | Légendaire | bâton sculpté à lanterne de laiton doré (main) |
| `CrownRockCrystal` | Couronne de cristal de roche | Mythique | couronne de cristaux de roche taillés sur cercle d'argent |

**Skis** (`Skis`, 7) : même modèle et même vitesse (§2.1) ; Commun et Rare = image du dessus, Épique et plus = pièces en plus.
| id | Nom | Rareté | Idée |
|---|---|---|---|
| `SkisBirch` | Skis de bouleau | Commun | bois de bouleau clair |
| `SkisNavy` | Skis bleu nuit | Commun | bleu nuit à filet crème |
| `SkisNordic` | Skis jacquard | Rare | motif de pull nordique + fixations de cuir |
| `SkisChamois` | Skis au chamois | Rare | chamois peint sur la spatule |
| `SkisMarquetry` | Skis en marqueterie | Épique | trois essences de bois, filets |
| `SkisEngraved` | Skis gravés | Épique | dessus gravé à l'acier, fixations de fer forgé |
| `SkisSilverWolf` | Skis au loup d'argent | Légendaire | incrustations d'argent, spatule sculptée en tête de loup, fixations ciselées |

**Effets** (`Effect`, 7) : mêmes taux de particules que l'effet gratuit.
| id | Nom | Rareté | Base | Idée |
|---|---|---|---|---|
| `TrailBlueMist` | Brume bleutée | Commun | `SkiTrail` | poudreuse teintée bleu glacier |
| `FireRedGreen` | Feu rouge et vert | Commun | `PartyFire` | couleurs du feu d'artifice |
| `TrailStars` | Traîne d'étoiles | Rare | `SkiTrail` | petites étoiles à 5 branches |
| `LightsBaubles` | Guirlandes de boules | Rare | `StreetLights` | boules de verre entre les ampoules |
| `FireComet` | Feu des comètes | Épique | `PartyFire` | fusées à longue traîne qui se croisent |
| `LightsGoldLamp` | Guirlandes de lanternes dorées | Légendaire | `StreetLights` | lanternes de laiton ajouré en guirlande (Neon, aucune PointLight) |
| `FireAurora` | Feu de l'aurore | **Divine** | `PartyFire` | bouquet final qui dessine une aurore boréale (arc-en-ciel doré), mêmes taux |

**Enseignes et drapeaux** (`Sign`, 7)
| id | Nom | Rareté | Base | Idée |
|---|---|---|---|---|
| `FlagChamois` | Drapeau chamois | Commun | `FlagPole` | chamois blanc sur toile brune |
| `FlagFringed` | Drapeau à franges | Rare | `FlagPole` | + franges et pompons |
| `PisteSignFir` | Panneaux aux branches | Rare | `PisteSign` | + branches de sapin et nœud rouge |
| `ArchCarved` | Arche sculptée | Épique | `WelcomeArch` | poteaux sculptés de chamois et de sapins |
| `GateIron` | Portique de fer forgé | Épique | `StartGate` | arceaux de fer forgé à volutes |
| `FlagGoldBanner` | Bannière brodée d'or | Légendaire | `FlagPole` | bannière de velours brodée d'or, mât à pommeau doré |
| `ArchIce` | Arche de glace | Mythique | `WelcomeArch` | arche de blocs de glace taillés, flocon de cristal au sommet |

### 16.4 Charge de production estimée et ordre conseillé
- **Variantes légères** : 10 Communs (recolorations ou images) et 12 Rares (un accessoire chacun, souvent un réemploi des lots A, C, F, K) : 22 objets sur 42.
- **Habillages nouveaux** : 9 Épiques. **Modèles vraiment nouveaux** : 6 Légendaires, 4 Mythiques, 1 Divin (effet).
- Ordre conseillé : d'abord les Communs et les Rares (ils sortent le plus souvent des coffres), puis un objet Légendaire et un Mythique par catégorie pour la planche comparative de DEC-097.
- Les doutes de prestige sont à trancher **par l'Art** sur la planche comparative par catégorie : un objet sous le palier de sa rareté est refait ou changé de rareté. **Changer de rareté change la répartition** : me le signaler pour relancer la simulation (les contrôles A et B dépendent du nombre d'objets par rareté, pas des objets eux-mêmes).

### 16.5 v4 (proposition, à valider par le créateur) : hautes raretés = objets perso + décors spectaculaires + objets à utiliser

**Statut : proposition, à valider par le créateur.** Rien n'est figé ; les identifiants restent des noms de travail (≤ 16 caractères, `IsCatalogId`). Remplace, **pour les seules raretés Légendaire, Mythique, Divine et Limited**, les lignes correspondantes de §16.2, §16.3, du catalogue de l'Art (`docs/reports/art-catalogue-cosmetiques-2026-12-09.md` §3 et §4) et de §2.9 ; Commun, Rare et Épique ne changent pas (sauf `CoatPisteur`, ci-dessous).

**Choix du créateur (2026-12-09, carte de décision)** : hautes raretés = « objets perso + décors spectaculaires ». Ce qu'on porte (tenue, skis, traînée, effet), ce qu'on utilise, et quelques pièces de décor uniques qu'on a envie de montrer (statue, aurore, montgolfière). **Plus aucun mobilier de rue banal ou utilitaire** (lampadaire, lanterne de rue, enseigne, façade, banc, poubelle, barrière, drapeau) en Légendaire, Mythique, Divine ou Limited. Ajout du créateur relayé le même jour : un **lance-boules de neige** à partir d'Épique, une capacité de plus à chaque rareté, habillé à la couleur de sa rareté ; « 1 ou 2 autres objets à utiliser du même esprit » si c'est pertinent.

#### 16.5.1 Ce qui ne change pas (aucune valeur de Config touchée)
- **Mêmes nombres par rareté** : Commun 30, Rare 24, Épique 18, Légendaire 12, Mythique 8, Divine 4 (**96 objets de coffre**), Limited 4. `Config/EconomyShop.ItemsPerRarity` reste juste ; chances par objet, pitié, éclats, vitrine (Mythique toujours à 28 jours), collection en un an : **inchangés**, car les contrôles A et B ne dépendent que du nombre d'objets par rareté (§16.4).
- **Sauvegarde** : toujours 100 objets en bits. Seuls ajouts possibles, si la proposition est validée : 1 bit d'album (13e page), l'objet à utiliser équipé (≈ 20 octets) et le réglage « peut être visé » (≈ 10 octets) : **≈ +30 octets**, pire cas ≈ 22 257 / 24 576 (DEC-065), à mesurer par `RunAll`.
- **D11 et DEC-009** : tout est cosmétique. Aucun objet ne change l'argent, les clients, la beauté ou la vitesse (des skis de coffre vont à la vitesse des skis offerts). Les « capacités » du lance-boules sont des **effets visuels et sonores sans conséquence** (§16.5.6).
- **DEC-087** : chaque objet est une apparence d'un objet gratuit ; un décor garde **l'emprise** et la beauté de sa base. **DEC-050** : aucune marque, aucun texte modélisé. Aucune activité absente du lancement (ni snowboard, ni parapente, ni pêche, ni luge à conduire). Rien n'est copié d'un autre jeu.
- **Signature de rareté** (DEC-097 points 5, 6 et 8 ; Art Bible §55.2, §55.3, §55.6) : Légendaire = **or + scintillement doré `Glint` + mouvement doux**, réagit à l'approche ou à l'usage (I ≥ 1) ; Mythique = **forme unique + liseré rouge braise + braises** (20 au plus) + crépitement, I ≥ 1 ; Divine = **pièce `_Aurora` arc-en-ciel doré animée + étincelles multicolores** + carillon, I = 2 ; Limited = **noir caméléon irisé + étoile de cristal**, I ≥ 1. Alignement de §16.1 demandé par DEC-097 point 8 : la ligne « aucune particule permanente pour un objet posé » de §16.1 ne vaut plus que pour Commun, Rare et Épique. **Objets portés** : leurs émetteurs comptent dans le plafond de §55.3 (6 objets scintillants au plus dans la vue, les objets du joueur lui-même en priorité ; à régler par le Lead et l'Art).

#### 16.5.2 Nouvelle répartition (7 catégories)

Les façades et les enseignes gardent leurs 12 objets Commun, Rare et Épique et n'ont plus de haute rareté. Une 7e catégorie, **`Gadget` (« Objets à utiliser »)**, reçoit le lance-boules et le cor des Alpes. `CoatPisteur` (Épique, vêtement jamais produit faute du gabarit officiel de Roblox) sort du catalogue pour libérer la place de l'Épique du lance-boules.

| Catégorie | Commun | Rare | Épique | Légendaire | Mythique | Divine | Total | Limited |
|---|---|---|---|---|---|---|---|---|
| `Decor` (décors spectaculaires) | 5 | 4 | 3 | 3 | 2 | 1 | 18 | 1 |
| `Facade` | 5 | 4 | 3 | 0 | 0 | 0 | 12 | 0 |
| `Outfit` (tenues) | 5 | 4 | 2 (−1) | 2 | 2 | 1 | 16 | 1 |
| `Skis` | 5 | 4 | 3 | 3 | 1 | 1 | 17 | 0 |
| `Effect` (traînées et feux) | 5 | 4 | 3 | 2 | 2 | 0 | 16 | 1 |
| `Sign` | 5 | 4 | 3 | 0 | 0 | 0 | 12 | 0 |
| `Gadget` (objets à utiliser, **nouvelle**) | 0 | 0 | 1 | 2 | 1 | 1 | 5 | 1 |
| **Total** | **30** | **24** | **18** | **12** | **8** | **4** | **96** | **4** |

- **Album** : une 13e page « Objets à utiliser » (5 objets, 1 coffre du sommet), ajoutée **à la fin** de la liste (l'ordre des bits ne bouge pas ; `Config/EconomyShop` accepte jusqu'à 30 pages). Les pages de catégorie ne font plus toutes 16 objets (12 à 18) : sans effet sur les chances. **À simuler à l'intégration** (`ALBUM_CATEGORIES` = 7 dans `economy_shop_v2_sim.py`, contrôle K1 sur la page ajoutée), avec le type `CatalogCategory` élargi par le Lead.
- **Nouvelles bases gratuites** (DEC-087 : pas d'objet de coffre sans équivalent gratuit), à créer par le Lead, prix et beauté à simuler par l'économie avant le code : `SnowSculpture` « Sculpture de neige » (décor gratuit, famille de beauté `Landmark`, **emprise 14 × 14 studs** comme le grand sapin, hauteur de repli 36 studs) ; `Snowball` « Boule de neige » (lancer à la main, action gratuite) ; `HandBell` « Cloche à main » (on la fait sonner, les visiteurs proches tournent la tête).

#### 16.5.3 Légendaire (12) : or, scintillement doré, mouvement doux

| Catégorie | Nom affiché | id | Ce qui le rend désirable et montre sa rareté | Base · emprise | Production |
|---|---|---|---|---|---|
| Décor | Sapin à l'étoile d'or | `FirGoldStar` | le plus grand sapin de la station (31 studs), étoile d'or qui tourne et accélère quand on approche, boules d'or, scintillement | `FirLarge` · 14 × 14 | **modélisé** (gardé) |
| Décor | Roi des neiges | `SnowmanKing` | bonhomme de neige couronné d'or, cape de velours, sceptre de glace qu'il lève quand on passe : drôle et unique | `Snowman` · 5,5 × 3 | à modéliser (était Mythique) |
| Décor | Statue d'or du chamois | `StatueChamois` | chamois de bronze doré sur un rocher, 4 lanternes de laiton dont les flammes vacillent ; le « monument » de la station | `SnowSculpture` · 14 × 14 | à modéliser |
| Tenue | Manteau de guide 1960 | `CoatLoden` | bâton de guide à lanterne qui s'allume la nuit et à l'arrêt, écussons d'or ; le manteau suit quand le gabarit existera | `PlayerOutfit` | **modélisé** (bâton, gardé) |
| Tenue | Chapeau tyrolien à l'edelweiss d'or | `HatTyrol` | feutre loden, plume de faisan, edelweiss d'or qui scintille à chaque saut | `PlayerOutfit` | **modélisé** (gardé) |
| Skis | Skis à la feuille d'or | `SkisGoldLeaf` | spatules gainées d'or, gravure dorée, fine traînée d'or au-dessus d'une vitesse | `PlayerSkis` | **modélisé** (gardé) |
| Skis | Skis ivoire et or | `SkisIvoryGold` | dessus ivoire, médaillons d'or, même traînée d'or | `PlayerSkis` | **modélisé** (gardé) |
| Skis | Skis au loup d'argent | `SkisSilverWolf` | spatule sculptée en tête de loup, incrustations d'argent, fixations ciselées d'or ; les yeux du loup brillent en descente | `PlayerSkis` | à modéliser |
| Effet | Feu d'artifice doré | `FireGolden` | pluie d'or en saule au-dessus de la station quand le joueur lance la Fête : tout le monde le voit | `PartyFire` | **modélisé** (image, gardé) |
| Effet | Traîne de comète dorée | `TrailGoldComet` | ruban d'or derrière les skis qui retombe en paillettes dans les virages | `SkiTrail` | à faire (image + Trail) |
| Objet à utiliser | Lance-boules doré | `LauncherGold` | **rafale de 3** boules à traînée dorée, laiton et bois verni, scintillement (§16.5.6) | `Snowball` | à modéliser |
| Objet à utiliser | Cor des Alpes doré | `HornGold` | on en joue (3 notes) : **l'écho revient de la montagne** une seconde après et les visiteurs proches applaudissent ; bagues d'or, pavillon peint | `HandBell` | à modéliser |

#### 16.5.4 Mythique (8) : forme unique, liseré et braises rouges

| Catégorie | Nom affiché | id | Ce qui le rend désirable et montre sa rareté | Base · emprise |
|---|---|---|---|---|
| Décor | Montgolfière captive | `Montgolfiere` | ballon rouge et crème amarré au sol (36 studs) qui monte et descend doucement ; le brûleur **rugit et crache des braises** quand on approche | `SnowSculpture` · 14 × 14 (rien ne dépasse l'emprise) |
| Décor | Cerf de glace au cœur de braise | `StatueIceStag` | grand cerf de glace taillée aux bois de cristal, **cœur rouge qui bat** et braises qui montent, crépitement | `SnowSculpture` · 14 × 14 |
| Tenue | Couronne de cristal de roche | `CrownRockCrystal` | cristaux taillés sur cercle d'argent, rubis central qui pulse, braises fines au saut | `PlayerOutfit` |
| Tenue | Écharpe de braise | `ScarfEmber` | laine rouge sombre dont les franges rougeoient ; braises au vent quand on court ou qu'on skie | `PlayerOutfit` |
| Skis | Skis braise | `SkisEmber` | laque rouge brillant à veines de braise, liseré lumineux sous la semelle, gerbe de braises dans les virages serrés | `PlayerSkis` |
| Effet | Sillage de braises | `TrailEmber` | traînée de braises rouges qui crépitent puis s'éteignent dans la neige | `SkiTrail` |
| Effet | Feu des braises | `FireEmberRain` | feu de la Fête en pluie de braises rouges et or qui crépite en retombant | `PartyFire` |
| Objet à utiliser | Lance-boules de braise | `LauncherEmber` | rafale de 3, **étincelles et braises à l'impact**, crépitement (§16.5.6) | `Snowball` |

#### 16.5.5 Divine (4) : aurore animée, étincelles multicolores

| Catégorie | Nom affiché | id | Ce qui le rend désirable et montre sa rareté | Base · emprise |
|---|---|---|---|---|
| Décor | Flèche de l'aurore | `AuroraSpire` | flèche de cristal de glace d'où **se déroule une petite aurore** (pièce `_Aurora` arc-en-ciel doré) ; elle s'intensifie et sonne un carillon quand un joueur s'approche ; la nuit, elle se voit de toute la vallée | `SnowSculpture` · 14 × 14 |
| Tenue | Cape de l'aurore | `CapeAurora` | cape rigide de velours nuit à liseré `_Aurora` animé ; étincelles multicolores quand on court ou qu'on saute | `PlayerOutfit` |
| Skis | Skis de l'aurore | `SkisAurora` | liseré `_Aurora` animé ; au-dessus d'une vitesse, **un ruban d'aurore** se déroule derrière les skis (reprend l'idée de l'ancien `TrailAurora`) | `PlayerSkis` |
| Objet à utiliser | Lance-boules de l'aurore | `LauncherAurora` | rafale de 3 **boules d'aurore qui tracent un arc lumineux** arc-en-ciel doré (1 s), impact en étincelles multicolores, carillon (§16.5.6) | `Snowball` |

#### 16.5.6 Le lance-boules de neige et les objets à utiliser (spécification)

**Piliers** : activités directes, social (jamais obligatoire, D1). **Objectif joueur** : un objet qu'on a plaisir à utiliser et à montrer, qui gagne une capacité visible à chaque rareté. **Déblocage** : la boule à la main (gratuite) avec les skis du joueur (fin du chapitre 2, ≈ 25 min) ; les lance-boules et le cor par les coffres, la vitrine et l'atelier comme les autres objets (à partir de 40 min).

| Version | id | Habillage (couleur de la rareté) | Tir | Impact |
|---|---|---|---|---|
| Main (gratuit) | `Snowball` | moufle | 1 boule, portée 40 studs | petite gerbe de neige |
| Épique | `LauncherPine` « Lance-boules en pin » | bois de pin, ressort et volutes de fer forgé, pierre violette | 1 boule plus tendue, portée 70 studs | gerbe plus grosse, « poc » de bois |
| Légendaire | `LauncherGold` | laiton doré, scintillement | **rafale de 3**, traînée dorée | gerbe + paillettes d'or |
| Mythique | `LauncherEmber` | laque rouge brillant, liseré rouge | rafale de 3, traînée de braises | **étincelles et braises**, crépitement |
| Divine | `LauncherAurora` | cristal et or, pièce `_Aurora` | rafale de 3, **arc lumineux** arc-en-ciel doré | étincelles multicolores, carillon |
| Limited (Noël) | `LtdNoelLauncher` « Lance-boules de la nuit de Noël » | fer noirci irisé, étoile de cristal | rafale de 3, boules-flocons de cristal | pluie de petites étoiles, grelots |

Règles :
- **Aucune conséquence pour la cible** : ni dégât, ni recul, ni ralentissement, ni chute, ni perte d'argent ou d'objet, ni écran masqué. Seul effet : une petite gerbe de neige sur l'avatar, visible de tous, et un son.
- **Ne pas être visé** : réglage dans les Paramètres « Les boules de neige peuvent me toucher » : Tout le monde / Amis seulement / Personne, **par défaut « Amis seulement »** (à confirmer par ui-ux). Une boule qui ne peut pas toucher un joueur le traverse.
- **Zones sans boules** (le lancer y est grisé) : intérieurs et comptoirs, files des remontées, mode construction, cinématiques et dialogues, **course en cours** (du départ à l'arrivée, pour tous les joueurs : courses équitables), personnages de l'histoire (Steve, Marcel, Léa : la boule fond avant de les toucher).
- **Seul aussi, c'est amusant** (D1) : les grands sapins lâchent la neige de leurs branches, le chapeau des bonshommes de neige saute puis revient, les visiteurs touchés se secouent en riant (au plus une réaction par visiteur toutes les 10 s, **aucun effet sur leur satisfaction** ni sur la recette). Rien n'est sauvegardé.
- **Cadence fixée par le serveur** : main 1 boule par seconde ; lanceurs 1 tir (ou 1 rafale) toutes les 1,5 s ; au plus 40 boules par minute et 6 boules en vol par joueur, 60 par serveur ; au-delà, refus silencieux. Le client envoie une intention (origine, direction), jamais un joueur touché : le serveur vérifie la cadence, l'origine (près du joueur) et la zone, et décide des touches.
- **Règles Roblox** : un jouet de neige, pas une arme (forme de jouet en bois et laiton, aucun canon, aucun viseur, aucun mot comme « fusil » ou « tuer »), aucun gain, aucun classement de touches.
- **Cor des Alpes** (`HornGold`, base `HandBell`) : on en joue une fois toutes les 5 s au plus ; 3 notes, **écho de la montagne** une seconde après, applaudissements des visiteurs à moins de 20 studs (3 au plus, aucun effet de jeu). Désactivé dans les mêmes zones (le son des cinématiques et des dialogues reste prioritaire).
- **Idée en réserve, non comptée** : une torche de la descente aux flambeaux (tradition alpine) comme futur objet Limited ou de saison.

Critères d'acceptation (testables) :
- [ ] Un joueur touché par chaque version (main à Divine et Limited) ne perd ni argent, ni objet, ni vitesse, ni position ; son écran n'est pas masqué (test en Play à 2 joueurs, `MET_Debug`).
- [ ] Avec le réglage « Personne », aucune boule ne touche ce joueur ; avec « Amis seulement », seuls ses amis le touchent.
- [ ] Le lancer est refusé dans chaque zone sans boules (liste ci-dessus), y compris pendant une course pour tous les joueurs du serveur.
- [ ] 100 demandes de tir en 10 s par un client modifié : le serveur accepte au plus 11 boules à la main (1 par seconde) ou 7 tirs au lance-boules (1 toutes les 1,5 s), jamais plus de 6 boules en vol.
- [ ] Une rafale du Légendaire, du Mythique et du Divin compte pour un seul tir dans la cadence.
- [ ] Toucher un visiteur ne change ni sa satisfaction ni la recette (comparaison de `stats` avant / après 50 touches).
- [ ] Le cor joue au plus une fois toutes les 5 s ; les applaudissements ne déclenchent ni prime ni XP.
- [ ] Aucun texte de l'objet ne contient « arme », « fusil », « tuer » (relecture des `Strings` par le QA).

#### 16.5.7 Limited (4) : noir caméléon irisé, 2 par événement (un perso, un décor ou un effet)

| Événement | Nom affiché | id | Catégorie | Ce qui le rend désirable | Base · emprise |
|---|---|---|---|---|---|
| Noël | Lance-boules de la nuit de Noël | `LtdNoelLauncher` | `Gadget` | rafale de 3 boules-flocons de cristal, pluie d'étoiles à l'impact, grelots | `Snowball` |
| Noël | Traîneau de la nuit de Noël | `LtdNoelSleigh` | `Decor` | grand traîneau de fer noirci irisé chargé de paquets, patins de cristal, étoile qui tourne et grelots quand on approche | `SnowSculpture` · 14 × 14 |
| Carnaval | Masque du carnaval | `LtdCarnivalMask` | `Outfit` | demi-masque noir irisé à plumes, les plumes ondulent au saut | `PlayerOutfit` |
| Carnaval | Serpentins du carnaval | `LtdCarnivalTrail` | `Effect` | traînée de serpentins noirs irisés et de confettis derrière les skis | `SkiTrail` |

Règles de §2.9 inchangées (gagnés en jouant, jamais en coffre, en vitrine, à l'atelier ni contre des Robux, aucun compte à rebours). `LtdNoelSkis` (skis noirs irisés à flocons d'argent) est **gardé pour le Noël de la 2e année** (jamais modélisé ; un Limited n'est jamais réédité, mais chaque événement en ajoute 2 nouveaux). `LtdNoelLantern` (un lampadaire) et `LtdCarnivalFlag` (un drapeau) sont retirés, conformément au choix du créateur.

#### 16.5.8 Ce que deviennent les objets retirés des hautes raretés

**Les 12 Légendaires déjà modélisés** (Art Bible §56, rien d'importé) :

| Objet | Décision | Pourquoi |
|---|---|---|
| `FirGoldStar`, `CoatLoden`, `HatTyrol`, `SkisGoldLeaf`, `SkisIvoryGold`, `FireGolden` | **restent Légendaires** | objets portés ou décor spectaculaire (grand sapin de 31 studs, feu d'artifice vu de toute la station) |
| `RestoChalet` | **achat de la station** : style extérieur acheté du restaurant, « Restaurant à la fresque » | c'est une façade ; elle devient un achat d'étape du village, comme les styles des chalets 2 et 3 (DEC-092) |
| `InnGoldSign` | **achat de la station** : style extérieur acheté de l'auberge, « Auberge à l'enseigne d'or » | idem (une enseigne) |
| `ArchLantern` (cas limite) | **achat de la station** : « Grande arche d'accueil », remplace l'arche offerte (une par vallée) | l'entrée de la station appartient à toute la station, pas à une collection ; elle fait un très bel achat d'étape |
| `LampCrown` | **achat de la station** : « Lampadaires à couronne de la place » | lampadaire : exclu des hautes raretés par le créateur |
| `LightsGolden` | **achat de la station** : niveau 2 de l'« Éclairage de la Grand-Rue » (`StreetLights`), « Guirlandes d'étoiles d'or » | guirlande d'éclairage |
| `FlagGold` | **achat de la station** : « Mât d'honneur de la place » | drapeau |

- **Pourquoi pas Épique** : notés 13 à 14 sur la grille de l'Art, ils dépassent le palier Épique (8 à 10) ; les descendre obligerait à retirer leur or, donc à refaire le travail. En achats de la station, ils restent tels quels.
- **Une seule retouche** pour ces 6 : **retirer l'émetteur `Glint`** (le scintillement est la signature des objets de collection à partir de Légendaire ; un achat de station n'a pas de rareté). L'or et le mouvement doux restent.
- **Prix et beauté** : non fixés ici. Ce sont des achats d'étape (1,1 à 4 min de revenu au moment visé, `ARGENT_QUI_ACCELERE` §4), à chiffrer et simuler (`economy_village_levels_sim.py`, `economy_beauty_sim.py`, `economy_satisfying_buys_sim.py`) quand le Studio Director confirme la destination. Aucun prix n'est changé dans ce lot.

**Objets nommés mais jamais modélisés** (aucun travail perdu) :

| Objet | Ancienne rareté | Devenir |
|---|---|---|
| `SnowmanKing` | Mythique | **Légendaire** (décor) |
| `CrownRockCrystal`, `SkisEmber` | Mythique | **restent Mythiques** |
| `SkisAurora` | Divine | **reste Divine** (prend le ruban d'aurore) |
| `SkisSilverWolf` | Légendaire | **reste Légendaire** |
| `TrailAurora` | Mythique | fondu dans `SkisAurora` (le nom « aurore » est réservé à Divine, pour la lisibilité des raretés) ; remplacé par `TrailEmber` |
| `SuitAurora` | Mythique | retiré (vêtement : gabarit officiel manquant ; « aurore » réservé à Divine) ; remplacé par `ScarfEmber` |
| `LanternStaff` | Légendaire | déjà couvert par le bâton de `CoatLoden` (doublon relevé par l'Art) |
| `LightsGoldLamp`, `FlagGoldBanner` | Légendaire | retirés (doublons de `LightsGolden` et `FlagGold`, mobilier de rue) |
| `SleighBench`, `RentalMaster`, `LampIceCrystal`, `CafeClockTower`, `ArchIce`, `StationAurora`, `GateAurora` | Légendaire à Divine | retirés du catalogue (banc, façade, lampadaire, arche, portique) ; `CafeClockTower` et `StationAurora` sont gardés comme **idées d'achats de la station** (café et gare du village) |
| `FireAurora` | Divine | retiré (la catégorie Effets n'a plus de Divine ; l'aurore Divine passe au décor) |
| `CoatPisteur` | Épique | retiré (jamais produit, gabarit manquant) : sa place va au `LauncherPine` |

**Mobilier de rue utile en Commun, Rare et Épique** : il reste où il est (`BenchBirch`, `LampLantern`, `BenchCastIron`, `LampDouble`, `BenchCarved`, `LampForged`, drapeaux, panneaux de piste, portiques, façades). C'est le « bas de collection » attendu, et chaque palier y reste visible (DEC-097).

#### 16.5.9 Pour l'Art : planches de référence à refaire
- **182d (Mythiques et Divines, 12)** : Montgolfière captive (`Montgolfiere`), Cerf de glace au cœur de braise (`StatueIceStag`), Couronne de cristal de roche (`CrownRockCrystal`), Écharpe de braise (`ScarfEmber`), Skis braise (`SkisEmber`), Sillage de braises (`TrailEmber`), Feu des braises (`FireEmberRain`), Lance-boules de braise (`LauncherEmber`) ; Flèche de l'aurore (`AuroraSpire`), Cape de l'aurore (`CapeAurora`), Skis de l'aurore (`SkisAurora`), Lance-boules de l'aurore (`LauncherAurora`).
- **182e (Limited, 4)** : Lance-boules de la nuit de Noël (`LtdNoelLauncher`), Traîneau de la nuit de Noël (`LtdNoelSleigh`), Masque du carnaval (`LtdCarnivalMask`), Serpentins du carnaval (`LtdCarnivalTrail`).
- **182f (Légendaires nouveaux et bases gratuites)** : Roi des neiges (`SnowmanKing`), Statue d'or du chamois (`StatueChamois`), Skis au loup d'argent (`SkisSilverWolf`), Traîne de comète dorée (`TrailGoldComet`), Cor des Alpes doré (`HornGold`) ; bases gratuites Sculpture de neige (`SnowSculpture`, 14 × 14) et Cloche à main (`HandBell`).
- **182g (lance-boules, une ligne de la même famille)** : Boule de neige à la main (`Snowball`, gratuit), Lance-boules en pin (`LauncherPine`, Épique), Lance-boules doré (`LauncherGold`, Légendaire), Lance-boules de braise (`LauncherEmber`, Mythique), Lance-boules de l'aurore (`LauncherAurora`, Divine), Lance-boules de la nuit de Noël (`LtdNoelLauncher`, Limited).

#### 16.5.10 Simulation
Aucune valeur de `Config/Economy*` n'a changé (mêmes nombres par rareté). Simulateurs relancés le 2026-12-09 sur la Config actuelle : `economy_shop_v2_sim.py` « TOUS LES CONTRÔLES PASSENT (57/57) » ; tous les autres `economy_*` passent, sauf `economy_sim.py` (échec connu « ElementOrder introuvable dans Economy.luau », relevé le 2026-12-08, hors de ce lot). À l'intégration : page d'album n° 13 et `ALBUM_CATEGORIES = 7` à simuler (K1), prix et beauté des 6 Légendaires devenus achats de la station et des bases `SnowSculpture`, `Snowball`, `HandBell` à chiffrer et simuler.

### 16.6 v5 (proposition, à valider par le créateur) : chaque rareté a ses objets propres (DEC-097 point 10)

**Statut : proposition, à valider par le créateur.** Remplace la liste de §16.5 (v4) pour **toutes** les raretés, Commun compris. De la v4, restent validés (DEC-097 point 10) : la 7e catégorie « Objets à utiliser », le réglage « Les boules de neige peuvent me toucher » par défaut sur « Amis seulement », le lance-boules (§16.5.6, spécification et critères inchangés). Le passage des 6 Légendaires en achats de la station est **refusé** : ils deviennent Communs.

#### 16.6.1 La règle appliquée
- **Un objet = une seule rareté.** « Objet » veut dire ce que le joueur reconnaît (un banc, des skis, une montgolfière, un bonnet), pas la base technique. Il n'y a donc ni « banc Rare », ni « skis Commun », ni « lampadaire Légendaire ». Un objet peut avoir plusieurs variantes, **toutes dans la même rareté** (3 paires de skis, toutes Légendaires).
- **Seule exception** : le lance-boules de neige, d'Épique à Limited (planche 182g, validé).
- **Mobilier de rue = Commun seulement** : bancs, lampadaires, transats, guirlandes de rue, drapeaux, panneaux, arches, portiques, façades et enseignes. Les catégories `Facade` et `Sign` n'existent qu'en Commun.
- **Palier Rare → Épique visible** (DEC-097 point 5) : Rare = **laine, cuir, toile, neige** (aucune lumière, aucun mouvement) ; Épique = **travail d'artisan** (fer forgé, laiton, bois sculpté, cuir travaillé) **et lueur chaude**, toujours sans mouvement. Légendaire = or, scintillement, mouvement doux ; Mythique = forme unique, braises ; Divine = aurore animée ; Limited = noir irisé (inchangé, §16.5.1).
- **Mêmes nombres par rareté** : 30, 24, 18, 12, 8, 4 (96 objets de coffre) + 4 Limited. Chances, pitié, vitrine, éclats, `Config/EconomyShop` : **inchangés**.
- **Objets déjà produits qui changent de rareté** : DEC-097 point 10 remplace ici la règle « les objets déjà produits gardent leur rareté » de DEC-096. L'Art les met au palier de leur nouvelle rareté (les descendre : retirer l'or, le scintillement, le mouvement ; les monter : un accessoire en plus).

#### 16.6.2 Répartition par catégorie et album

| Catégorie | Commun | Rare | Épique | Légendaire | Mythique | Divine | Total | Limited |
|---|---|---|---|---|---|---|---|---|
| `Decor` | 10 (mobilier) | 4 (bonshommes) | 3 (igloos) | 3 | 3 | 1 | 24 | 2 |
| `Facade` | 11 | – | – | – | – | – | 11 | – |
| `Sign` | 9 | – | – | – | – | – | 9 | – |
| `Outfit` | – | 15 | 9 | 2 | 3 | 1 | 30 | 1 |
| `Effect` | – | 5 (traînées) | 3 (gerbes) | 2 (feux) | 1 (réception) | – | 11 | – |
| `Skis` → **`Ride` « Glisse »** | – | – | – | 3 (skis) | – | 1 (motoneige) | 4 | – |
| `Gadget` « Objets à utiliser » | – | – | 3 | 2 | 1 | 1 | 7 | 1 |
| **Total** | **30** | **24** | **18** | **12** | **8** | **4** | **96** | **4** |

**Album** : toujours 13 pages (6 par rareté + 7 par catégorie, comme la v4 validée), mêmes récompenses. Ce qui change :
- Les pages **Façades** (11) et **Enseignes** (9) ne contiennent que des Communs : ce sont les deux premières pages qu'un joueur finit (récompense : 1 coffre du sommet), un bon objectif pour un nouveau joueur.
- La page **Glisse** n'a que 4 objets, dont la motoneige Divine : courte mais difficile. Les pages Décor (24), Tenues (30), Effets (11) et Objets à utiliser (7) demandent aussi une Divine ou une Mythique.
- La catégorie `Skis` est renommée `Ride` (« Glisse ») pour accueillir la motoneige ; l'indice de la page reste le même (bit sauvegardé inchangé).
- À simuler à l'intégration avec la v4 (K1 sur les 13 pages) ; le joueur qui n'achète rien ne compte pas l'album (prudent), donc A11 ne change pas.

**Sauvegarde** : 100 objets en bits (inchangé), 13 bits d'album, objet à utiliser équipé (≈ 20 o), réglage (≈ 10 o), apparence de motoneige (≈ 20 o) : **≈ +50 octets**, pire cas ≈ 22 277 / 24 576 (DEC-065), à mesurer par `RunAll`.

**Nouvelles bases gratuites** (DEC-087 : aucun objet de coffre sans équivalent gratuit ; à créer par le Lead, prix et beauté à simuler) : `SnowSculpture` « Sculpture de neige » (14 × 14, famille `Landmark`), `Igloo` « Igloo » (10 × 10, modèle `village/igloo` existant), `Snowball` (boule à la main), `HandBell` « Cloche à main », `PlayerSnowmobile` (la motoneige du joueur elle-même), `SkiSpray` et `JumpLand` (gerbe de virage et gerbe de réception gratuites de DEC-094 points 2 et 3).

#### 16.6.3 Commun (30) : le mobilier et les façades de la station
Recolorations et petits accessoires de la palette, rien qui brille ni ne bouge (palier 1 à 3).

| Objet | Variantes (nom affiché · id) |
|---|---|
| Bancs | Banc de bouleau `BenchBirch` · Banc de fonte `BenchCastIron` (était Rare) |
| Lampadaires | Lanterne basse `LampLantern` · Lampadaire double `LampDouble` (était Rare) · Lampadaire à couronne `LampCrown` (était Légendaire) |
| Transats | Transat au plaid `DeckchairPlaid` (était Épique) · Transat rayé `DeckchairStripe` |
| Guirlandes de rue | Guirlandes chaudes `LightsWarm` · Guirlandes de glaçons `LightsIcicle` (était Rare) · Guirlandes d'étoiles `LightsGolden` (était Légendaire) |
| Façades (11) | Location aux volets rouges `RentalShutRed` · Café à l'auvent rayé `CafeAwnStripe` · Boutique bleu glacier `ShopShutBlue` · Auberge vert sapin `InnShutGreen` · Garage sang-de-bœuf `GroomerOxblood` · Location aux balcons découpés `RentalCarved` (était Rare) · Auberge fleurie d'hiver `InnFlowerBox` (était Rare) · Café à ferme apparente `CafeAlpine` (était Épique) · Garage en bois brûlé `GroomerHangar` (était Épique) · Restaurant à la fresque `RestoChalet` (était Légendaire) · Auberge à l'enseigne `InnGoldSign` (était Légendaire) |
| Drapeaux | Drapeau sapin `FlagFir` · Drapeau flocon `FlagSnowflake` · Drapeau de la montagne `FlagMountain` · Drapeau brodé `FlagGold` (était Légendaire) |
| Panneaux, arches, portique | Panneaux de bois gravé `PisteSignWood` · Panneaux à cadre de fer `PisteSignIron` (était Épique) · Arche enguirlandée `ArchGarland` (était Rare) · Arche aux lanternes `ArchLantern` (était Légendaire) · Portique à bannières `GateBanners` (était Rare) |

Les 6 objets dorés sont ramenés à l'aspect Commun par l'Art (or remplacé par du bois, du laiton terne ou une couleur de la palette ; scintillement, étoile qui tourne et enseigne qui se balance retirés) ; leur nom affiché perd « d'or ».

#### 16.6.4 Rare (24) : laine, cuir, toile et neige
Un accessoire en matière textile ou naturelle, aucune lumière, aucun mouvement (palier 4 à 6).

| Objet | Variantes (nom affiché · id) | Pourquoi on le veut |
|---|---|---|
| Bonnets (4) | Bonnet à pompon `BeaniePompom` (était Commun, relevé : revers jacquard) · Bonnet bleu glacier `BeanieGlacier` · Bonnet à flocons `BeanieNordic` · Bonnet à oreillettes `BeanieEarflap` | le premier vrai look de skieur |
| Écharpes (3) | Écharpe rayée `ScarfStripe` (était Commun, relevée : franges) · Écharpe écossaise `ScarfTartan` · Grande écharpe tricotée `ScarfLongKnit` | flotte derrière soi en ski (mouvement physique de l'avatar, pas une animation de l'objet) |
| Moufles (2) | Moufles à flocon `MittensKnit` · Moufles de cuir fourrées `MittensLeather` | se voient à chaque geste |
| Cache-oreilles (2) | Cache-oreilles fourrés `EarmuffsFur` · Cache-oreilles tricotés `EarmuffsKnit` | silhouette ronde, reconnaissable |
| Lunettes de glacier (3) | Lunettes de glacier `GogglesRetro` · Lunettes ambrées `GogglesAmber` · Lunettes à œillères de cuir `GogglesLeather` | style de pionnier |
| Patins en bandoulière (1) | Patins en bandoulière `SkatesShoulder` | rappelle la patinoire du lac gelé |
| Traînées de neige (5) | Poudreuse `TrailSnowPuff` (était Commun) · Paillettes de givre `TrailSparkle` (était Commun) · Traîne de flocons `TrailFlakes` · Brume bleutée `TrailBlueMist` · Traîne d'étoiles `TrailStars` | sa signature dans la neige ; mêmes taux de particules que la trace gratuite |
| Bonshommes de neige (4) | Bonhomme tricoté `SnowmanScarf` (était Commun, relevé : moufles et luge) · Bonhomme skieur `SnowmanSkier` · Famille de bonshommes `SnowmanFamily` · Bonhomme pisteur `SnowmanPisteur` (gilet orange, sans croix) | le décor qui fait sourire ; même emprise que le bonhomme gratuit (5,5 × 3) |

#### 16.6.5 Épique (18) : le travail d'artisan et la lueur chaude
Fer forgé, laiton, bois sculpté, cuir travaillé, et une lueur ambre (lanterne, reflet de laiton) ; toujours sans mouvement (palier 8 à 10).

| Objet | Variantes (nom affiché · id) | Pourquoi on le veut |
|---|---|---|
| Chapkas (2) | Chapka `HatFur` (gardée) · Chapka arctique `HatFurArctic` (fourrure blanche, plaque de laiton) | look de grand froid |
| Sacs de montagne (3) | Sac de guide `PackGuide` (corde lovée, boucles de laiton) · Hotte d'osier `PackWicker` · Sac de cuir repoussé `PackLeather` | se voit de dos, toujours |
| Piolets portés (2) | Piolet de bois `IceAxeWood` · Piolet gravé `IceAxeEngraved` | l'objet des alpinistes, sur le sac |
| Raquettes portées (2) | Raquettes cintrées `SnowshoeBent` · Raquettes d'osier `SnowshoeWicker` | tradition de montagne |
| Gerbes de virage (3) | Gerbe d'or `SprayGoldDust` (reprend l'image de l'ancien `TrailGoldDust`) · Gerbe de glace `SprayIce` · Gerbe d'étoiles `SprayStars` | chaque virage serré se voit ; mêmes taux que la gerbe gratuite |
| Igloos (3) | Igloo aux lanternes `IglooLantern` · Igloo du trappeur `IglooTrapper` (peaux, lampe à pétrole) · Igloo à la porte forgée `IglooForged` | un vrai abri de neige avec une lueur chaude à l'intérieur ; même emprise que l'igloo gratuit (10 × 10) |
| Clarines (2) | Clarine sculptée `BellCarved` (collier de cuir brodé) · Clarine de laiton `BellClarine` | **à utiliser** : on la fait sonner, les visiteurs proches tournent la tête |
| Lance-boules (1) | Lance-boules en pin `LauncherPine` | **à utiliser** (§16.5.6) |

#### 16.6.6 Légendaire (12) : l'or qui scintille et bouge doucement

| Objet | Variantes (nom affiché · id) | Pourquoi on le veut |
|---|---|---|
| Skis (3) | Skis à la feuille d'or `SkisGoldLeaf` (modélisés) · Skis ivoire et or `SkisIvoryGold` (modélisés) · Skis au loup d'argent `SkisSilverWolf` | les seuls skis de la collection : traînée d'or au-dessus d'une vitesse, même vitesse que les skis offerts |
| Grand sapin de fête (1) | Sapin à l'étoile d'or `FirGoldStar` (modélisé) | 31 studs, l'étoile tourne plus vite quand on approche |
| Statue (1) | Statue d'or du chamois `StatueChamois` | le monument de la station ; `SnowSculpture` 14 × 14 |
| Horloge (1) | Horloge aux automates `ClockAutomaton` | à chaque heure du jeu, de petits personnages de bois doré sortent et dansent ; `SnowSculpture` 14 × 14 |
| Tenue de guide (1) | Manteau de guide 1960 `CoatLoden` (bâton modélisé) | la lanterne du bâton s'allume la nuit et à l'arrêt |
| Chapeau tyrolien (1) | Chapeau tyrolien à l'edelweiss d'or `HatTyrol` (modélisé) | l'edelweiss scintille à chaque saut |
| Feux de la Fête (2) | Feu d'artifice doré `FireGolden` (modélisé) · Feu des comètes d'or `FireGoldComet` (reprend l'idée de `FireComet`) | les seuls feux de la collection, vus de toute la station |
| Cor des Alpes (1) | Cor des Alpes doré `HornGold` | **à utiliser** : l'écho revient de la montagne, les visiteurs applaudissent |
| Lance-boules (1) | Lance-boules doré `LauncherGold` | rafale de 3 à traînée dorée |

#### 16.6.7 Mythique (8) : formes uniques et braises

| Objet | Nom affiché · id | Pourquoi on le veut |
|---|---|---|
| Montgolfière | Montgolfière captive `Montgolfiere` | 36 studs, monte et descend doucement, le brûleur rugit et crache des braises à l'approche ; `SnowSculpture` 14 × 14 |
| Brasero | Grand brasero des cimes `BrazierSummit` | trépied de fer forgé géant, flammes et braises qui montent, crépitement ; `SnowSculpture` 14 × 14 |
| Forge | Forge de braise `ForgeEmber` | enclume, soufflet et foyer rougeoyant ; le marteau frappe et fait jaillir des étincelles quand on approche ; `SnowSculpture` 14 × 14 |
| Couronne | Couronne de cristal de roche `CrownRockCrystal` | rubis qui pulse, braises fines au saut |
| Bottes | Bottes de braise `BootsEmber` | chaque pas laisse une braise qui s'éteint dans la neige |
| Médaillon | Médaillon de braise `AmuletEmber` | pierre rouge qui bat au rythme de la course |
| Réception de saut | Réception de braises `LandEmber` | à chaque réception de saut (DEC-094), un cercle de braises dans la neige ; mêmes taux que la gerbe gratuite |
| Lance-boules | Lance-boules de braise `LauncherEmber` | étincelles et braises à l'impact |

#### 16.6.8 Divine (4) : l'aurore

| Objet | Nom affiché · id | Pourquoi on le veut |
|---|---|---|
| Motoneige | **Motoneige de l'aurore** `SnowmobileAurora` | l'apparence de la motoneige du joueur : carrosserie nuit et cristal, liseré `_Aurora` animé, phare qui s'irise à l'accélération, ruban d'aurore dans la trace. **Même vitesse, même accélération, même tenue de route que la motoneige normale** (D11, DEC-009 : aucune différence de déplacement) |
| Flèche | Flèche de l'aurore `AuroraSpire` | une petite aurore se déroule au-dessus, carillon à l'approche, visible de toute la vallée la nuit ; `SnowSculpture` 14 × 14 |
| Cape | Cape de l'aurore `CapeAurora` | cape rigide à liseré `_Aurora`, étincelles multicolores à la course et au saut |
| Lance-boules | Lance-boules de l'aurore `LauncherAurora` | boules d'aurore qui tracent un arc lumineux |

**Point à trancher (motoneige)** : la motoneige du joueur est prévue « dans les mises à jour » (`PLAN_ULTRA.md`, ligne 27) et §12 excluait les objets de coffre « liés à une activité absente du lancement (… motoneige du joueur) ». Un objet tiré d'un coffre doit être utilisable. Deux voies : (a) la motoneige du joueur arrive au lancement (Lead) ; (b) la Motoneige de l'aurore n'entre dans les coffres qu'avec la mise à jour de la motoneige, et la Divine compte 3 objets au lancement. **Essai simulé le 2026-12-09** (copie de `economy_shop_v2_sim.py` avec Divine = 3, Config non modifiée) : tous les contrôles passent sauf K1, qui échoue comme prévu tant que la Config dit 4 (56/57) ; A10 : 41 % en 4 semaines, 97 % en un an ; A11 : 197 parties sur 200 complètes en un an (179 avec 4 Divines). Si (b) est retenue : `ItemsPerRarity.Divine = 3` au lancement, puis 4 avec la mise à jour. **Recommandation : (b)**, sauf si la motoneige est déjà prévue pour le lancement.

#### 16.6.9 Limited (4) : noir irisé, un objet que personne n'a ailleurs

| Événement | Nom affiché · id | Catégorie | Pourquoi on le veut |
|---|---|---|---|
| Noël | Lance-boules de la nuit de Noël `LtdNoelLauncher` | `Gadget` | boules-flocons de cristal, pluie d'étoiles, grelots |
| Noël | Traîneau de la nuit de Noël `LtdNoelSleigh` | `Decor` | grand traîneau de fer noirci irisé chargé de paquets, grelots à l'approche ; `SnowSculpture` 14 × 14 |
| Carnaval | Masque du carnaval `LtdCarnivalMask` | `Outfit` | demi-masque noir irisé à plumes qui ondulent au saut |
| Carnaval | Char du carnaval `LtdCarnivalFloat` | `Decor` | petit char de bois noir irisé, rubans et grosse tête de bonhomme de carnaval qui hoche à l'approche ; `SnowSculpture` 14 × 14 |

`LtdCarnivalTrail` (v4) est remplacé par le char : les traînées sont Rares. `LtdNoelSkis` reste retiré (les skis sont Légendaires).

#### 16.6.10 Ce que deviennent les objets déjà produits ou nommés

| Objet | Avant | v5 |
|---|---|---|
| `RestoChalet`, `InnGoldSign`, `ArchLantern`, `LampCrown`, `LightsGolden`, `FlagGold` | Légendaire | **Commun** (ramenés à l'aspect Commun par l'Art) |
| `BenchCastIron`, `LampDouble`, `RentalCarved`, `InnFlowerBox`, `ArchGarland`, `GateBanners`, `LightsIcicle` | Rare | **Commun** (mobilier, façade, enseigne) |
| `DeckchairPlaid`, `CafeAlpine`, `GroomerHangar`, `PisteSignIron` | Épique | **Commun** |
| `BeaniePompom`, `ScarfStripe`, `SnowmanScarf`, `TrailSnowPuff`, `TrailSparkle` | Commun | **Rare** (relevés d'un accessoire ou d'un second émetteur) |
| `TrailGoldDust` (image) | Épique | réemployée pour `SprayGoldDust` (Épique) |
| `FirGoldStar`, `CoatLoden`, `HatTyrol`, `SkisGoldLeaf`, `SkisIvoryGold`, `FireGolden`, `HatFur`, `TrailFlakes`, `LightsWarm`, drapeaux, `PisteSignWood`, façades recoloriées | — | **gardent leur rareté** |
| `SkisOak`, `SkisRedStripe`, `SkisFir` (images), `SkisGlacier` (image), `SkisRetro1960` (petit kit), `SkisCarbon` (image) | Commun à Épique | **mis en réserve** (gardés dans le dépôt, hors catalogue) : les skis n'existent qu'en Légendaire. Pourront servir de récompenses hors coffre si le créateur le veut |
| `FirRibbon` (petit sapin enrubanné) | Commun | **mis en réserve** : le sapin n'existe qu'en Légendaire (`FirGoldStar`) |
| `PartyLanterns` (image) | Épique | **mis en réserve** : les feux de la Fête n'existent qu'en Légendaire |
| `JacketRed`, `JacketNight`, `SweaterNordic`, `CoatPisteur` (vêtements jamais produits, gabarit manquant) | Commun à Épique | retirés |
| v3 et v4 non produits et sans place : `BenchCarved`, `LampForged`, `DeckchairFur`, `ShopAwning`, `CafeSkiRack`, `InnCarvedBalc`, `FlagChamois`, `FlagFringed`, `PisteSignFir`, `ArchCarved`, `GateIron`, `LightsBaubles`, `FireRedGreen`, `FireComet`, `SkisBirch`, `SkisNavy`, `SkisNordic`, `SkisChamois`, `SkisMarquetry`, `SkisEngraved`, `SkisEmber`, `SkisAurora`, `TrailGoldComet`, `TrailEmber`, `FireEmberRain`, `ScarfEmber`, `SnowmanKing`, `StatueIceStag`, `LtdCarnivalTrail`, `LtdNoelSkis` | — | retirés de la liste (rien de modélisé, aucun travail perdu) |

#### 16.6.11 Planches de référence (noms exacts)
- **182h (Rare et Épique, nouvelle)** : Rare : Bonnet à pompon (`BeaniePompom`), Bonnet bleu glacier (`BeanieGlacier`), Bonnet à flocons (`BeanieNordic`), Bonnet à oreillettes (`BeanieEarflap`), Écharpe rayée (`ScarfStripe`), Écharpe écossaise (`ScarfTartan`), Grande écharpe tricotée (`ScarfLongKnit`), Moufles à flocon (`MittensKnit`), Moufles de cuir fourrées (`MittensLeather`), Cache-oreilles fourrés (`EarmuffsFur`), Cache-oreilles tricotés (`EarmuffsKnit`), Lunettes de glacier (`GogglesRetro`), Lunettes ambrées (`GogglesAmber`), Lunettes à œillères de cuir (`GogglesLeather`), Patins en bandoulière (`SkatesShoulder`), Bonhomme tricoté (`SnowmanScarf`), Bonhomme skieur (`SnowmanSkier`), Famille de bonshommes (`SnowmanFamily`), Bonhomme pisteur (`SnowmanPisteur`) ; Épique : Chapka (`HatFur`), Chapka arctique (`HatFurArctic`), Sac de guide (`PackGuide`), Hotte d'osier (`PackWicker`), Sac de cuir repoussé (`PackLeather`), Piolet de bois (`IceAxeWood`), Piolet gravé (`IceAxeEngraved`), Raquettes cintrées (`SnowshoeBent`), Raquettes d'osier (`SnowshoeWicker`), Igloo aux lanternes (`IglooLantern`), Igloo du trappeur (`IglooTrapper`), Igloo à la porte forgée (`IglooForged`), Clarine sculptée (`BellCarved`), Clarine de laiton (`BellClarine`). Les traînées et gerbes (`TrailBlueMist`, `TrailStars`, `SprayIce`, `SprayStars`) sont des images de particules, sans planche.
- **182f (Légendaires nouveaux et bases gratuites)** : Statue d'or du chamois (`StatueChamois`), Horloge aux automates (`ClockAutomaton`), Skis au loup d'argent (`SkisSilverWolf`), Feu des comètes d'or (`FireGoldComet`), Cor des Alpes doré (`HornGold`) ; bases gratuites Sculpture de neige (`SnowSculpture`), Igloo (`Igloo`), Cloche à main (`HandBell`).
- **182d (Mythiques et Divines)** : Montgolfière captive (`Montgolfiere`), Grand brasero des cimes (`BrazierSummit`), Forge de braise (`ForgeEmber`), Couronne de cristal de roche (`CrownRockCrystal`), Bottes de braise (`BootsEmber`), Médaillon de braise (`AmuletEmber`), Réception de braises (`LandEmber`), Lance-boules de braise (`LauncherEmber`) ; Motoneige de l'aurore (`SnowmobileAurora`), Flèche de l'aurore (`AuroraSpire`), Cape de l'aurore (`CapeAurora`), Lance-boules de l'aurore (`LauncherAurora`).
- **182e (Limited)** : Lance-boules de la nuit de Noël (`LtdNoelLauncher`), Traîneau de la nuit de Noël (`LtdNoelSleigh`), Masque du carnaval (`LtdCarnivalMask`), Char du carnaval (`LtdCarnivalFloat`).
- **182g (lance-boules)** : inchangée (§16.5.9).
- **Retouches sans planche** (Art) : ramener à l'aspect Commun les 17 objets descendus en Commun ; relever les 5 objets montés en Rare.

#### 16.6.12 Simulation
Aucune valeur de `Config/Economy*` n'a changé (mêmes nombres par rareté). Simulateurs relancés le 2026-12-09 : voir le rapport du lot (même résultat que la v4). À l'intégration : 13 pages d'album et catégorie `Ride` (K1), prix et beauté des bases gratuites, et, si la voie (b) de la motoneige est retenue, Divine à 3 objets au lancement.

### 16.7 v5 retirée
La liste v5 (§16.6) a été **retirée par le créateur** (DEC-097 point 12, 2026-12-09 11:36 UTC). Elle reste écrite pour l'historique ; la référence est maintenant la v6 (§17), à valider.

---

## 17. Liste v6 des objets de coffre (proposition, à présenter au créateur)

**Statut : proposition simulée, à valider par le créateur. Rien n'est écrit en Config, rien n'est modélisé.** Sources : DEC-097 points 12 à 20 (réponses du créateur étape par étape), DEC-098 et `MODELES_STATION.md` annexe A (types d'emplacements), points 5, 8 et 10 (paliers visuels, particules dès Légendaire, chaque rareté a ses objets propres), D11. Simulation : `tools/validation/economy_chest_v6_sim.py` (24/24, §17.14).

### 17.1 Ce qui est repris tel quel, ce qui est nouveau
- **Validé par le créateur et repris exactement** : échelle de la glisse et ses vitesses (point 15) ; échelle des compagnons (point 15) ; 13 objets à utiliser et 5 easter eggs (point 17) ; boussole des sommets en Mythique et 3 objets secrets (points 16 et 17) ; monuments, émotes, titres, tenues réduites, effets, Communs moitié mobilier, moitié petits plaisirs (point 19) ; sac de 4 places (point 18) ; une capacité pour chaque objet Épique, Légendaire, Mythique et Divine, plus forte à chaque rareté (point 20) ; mobilier de rue en Commun seulement, particules dès Légendaire, mouvement dès Légendaire (points 5, 8, 10).
- **Nouveau dans ce document** : les nombres par rareté, chaque objet de complément (marqué **(idée nouvelle)**), les capacités détaillées, toutes les chances, les règles de recharge des objets secrets, les étoiles, la sauvegarde.
- **Écart à trancher** (question 3, §17.17) : le point 20 dit « les Communs et les Rares restent sans capacité ». Or le point 15 a validé la luge Rare (+5 %), la marmotte Rare (rapporte les boules de neige) et le lagopède Commun (suit et réagit). **Lecture retenue en attendant** : ces trois exceptions du point 15 restent ; tous les autres Communs et Rares n'ont aucune capacité.

### 17.2 Catégories et nombres par rareté
11 catégories (ids de travail pour `Types/Chest.CatalogCategory`, Lead) :

| Catégorie | id | Commun | Rare | Épique | Légendaire | Mythique | Divine | Total |
|---|---|---|---|---|---|---|---|---|
| Compagnons | `Companion` | 2 | 2 | 2 | 1 | 1 | 1 | 9 |
| Glisse | `Ride` | – | 2 | 2 | 2 | 1 | 1 | 8 |
| Objets à utiliser | `Gadget` | – | 2 | 3 | 3 | 3 | 2 | 13 |
| Monuments | `Monument` | – | – | – | 4 | 4 | 1 | 9 |
| Décor et mobilier | `Decor` | 10 | 3 | 3 | – | – | – | 16 |
| Façades et enseignes | `Facade` | 4 | – | – | – | – | – | 4 |
| Tenues | `Outfit` | – | 9 | 4 | 2 | 2 | 1 | 18 |
| Effets | `Effect` | – | 3 | 2 | 2 | 1 | – | 8 |
| Émotes | `Emote` | 3 | 3 | 2 | 1 | – | – | 9 |
| Titres | `Title` | 3 | – | – | 1 | – | – | 4 |
| Petits plaisirs (pin's, autocollants) | `Trinket` | 8 | – | – | – | – | – | 8 |
| **Total** | | **30** | **24** | **18** | **16** | **12** | **6** | **106** |

Hors coffres : **4 Limited** (§17.4.7) et **3 objets secrets** (§17.9).

**Pourquoi sortir du 30 / 24 / 18 / 12 / 8 / 4.** Les objets déjà validés par le créateur ne tiennent pas dans 12 Légendaires, 8 Mythiques et 4 Divines : rien qu'en objets validés, il y a 16 Légendaires (4 monuments, 2 tenues, skis, renard, feux, 3 objets à utiliser, émote et titre animés), 12 Mythiques et 6 Divines. Commun, Rare et Épique gardent leurs nombres. Total : **96 → 106**.

**Effet sur le temps de collection** (simulé, 200 parties, §17.14) :

| Joueur | v5 (96 objets) | v6 sans réglage | v6 avec le réglage proposé |
|---|---|---|---|
| Régulier, 1 h par jour, n'achète rien | tout en 46 semaines (médiane), 172 parties sur 200 en un an | **68 semaines** (9 sur 10 avant 78), 0 sur 200 en un an ; 42 % en 4 semaines, 93 % en un an | **47 semaines**, **168 sur 200** en un an |
| Peu actif, 30 min 4 jours par semaine | 85 % en un an | 79 % en un an, tout après 2 ans | inchangé (il ne fait pas la quête Difficile) |
| Très actif, 2 h par jour, 15 % des recettes en coffres | 2 semaines | 3 semaines (≈ 42 h de jeu) | inchangé |
| Tout acheter en coffres de l'aurore | 185 min de revenu à 10 h | **255 min** | inchangé |

**Réglage proposé** (question 2) : quête de la semaine Moyenne → **coffre du sommet** (au lieu d'alpin) et Difficile → **coffre de l'aurore** (au lieu du sommet). Aucun argent (D11 non touchée). Essais écartés : Difficile seule en aurore (111 sur 200, insuffisant) ; en plus, cadeau du jour 5 en aurore (200 sur 200, médiane 39 semaines : plus rapide que la v5, trop généreux).

**Très actif** : il finit la collection de base en 3 semaines, comme en v5 (2 semaines). Son objectif à long terme devient le givré (83 par an), les étoiles (les 106 objets à 3 étoiles en un an), le diamant givré et les objets secrets. C'est le rôle de ces surprises.

### 17.3 Profils de joueur utilisés (hypothèses)
| Profil | Temps de jeu | Coffres par an | D'où viennent les coffres |
|---|---|---|---|
| Peu actif | 30 min, 4 jours par semaine | ≈ 425 | 4 cadeaux du jour, 2 quêtes du jour Difficiles, quêtes de la semaine Facile et Moyenne |
| Régulier | 1 h par jour | ≈ 900 | calendrier gratuit de §2.6 (17 coffres par semaine) |
| Très actif | 2 h par jour | ≈ 4 200 | calendrier gratuit + 63 coffres de l'aurore achetés par semaine (15 % des recettes, ≈ 2 min de revenu le coffre sur la courbe B) |

### 17.4 Liste par rareté
Colonnes : nom affiché · id (PascalCase, 16 caractères au plus) · catégorie · ce qu'on voit · ce qu'il fait (Commun et Rare) ou **capacité** (Épique et plus, point 20) · type d'emplacement (`MODELES_STATION.md` annexe A, identifiants exacts ; « – » = objet porté, équipé ou utilisé, sans emplacement). Signature de rareté de l'Art Bible §55 et DEC-097 inchangée : Commun et Rare sans lumière, sans mouvement, sans particule ; Épique = travail d'artisan et lueur chaude, sans mouvement ; Légendaire = or, scintillement doré, mouvement doux ; Mythique = forme unique, braises ; Divine = aurore animée, étincelles multicolores.

**Force des capacités (point 20)**, une marche par rareté :

| Rareté | Palier de capacité | Ce qu'elle peut faire | Portée et recharge |
|---|---|---|---|
| Épique | 1 · confort | une petite facilité pour soi ou un ami proche : vue claire, abri, une place de sac, marche, glisse +10 % | ≤ 20 studs ; aucune téléportation |
| Légendaire | 2 · pratique et social | un repère, un appel ou une action partagée avec ses amis ; glisse +15 % ; saut plus haut | ≤ 60 studs, ou un repère vu dans toute la vallée |
| Mythique | 3 · fort | un déplacement nouveau (double saut, élan, passager, raccourci), une découverte, un effet sur le groupe | toute la vallée ; recharge ≥ 5 min pour les effets de groupe |
| Divine | 4 · spectaculaire | téléportation, vol plané, pont de lumière, grimper les pentes | tout le massif ; recharge ≥ 2 min |

#### 17.4.1 Commun (30) : le mobilier de la station et les petits plaisirs
Apparence seulement (sauf le lagopède, point 15). 14 objets de mobilier, façades et enseignes, 14 petits plaisirs, 2 compagnons.

| Nom affiché | id | Catégorie | Ce qu'on voit | Ce qu'il fait | Emplacement |
|---|---|---|---|---|---|
| Lagopède des neiges | `PalPtarmigan` | Compagnon | petit oiseau blanc qui trottine derrière soi | **suit et réagit** (point 15) : se cache dans la neige quand la dameuse passe, sautille aux émotes | – |
| Hermine | `PalStoat` | Compagnon | petite hermine blanche d'hiver, bout de queue noir (point 15 : « lagopède ou hermine ») | idem | – |
| Banc de fonte | `BenchCastIron` | Décor | banc à pieds de fonte noire, lattes de mélèze | – | `Bench` |
| Lampadaire à couronne | `LampCrown` | Décor | modélisé ; ramené à l'aspect Commun (laiton terne, sans scintillement) | – | `Lamp` |
| Borne-lanterne **(idée nouvelle)** | `PathLightLantern` | Décor | petite lanterne de fer sur un piquet de bois | – | `PathLight` |
| Guirlandes d'étoiles | `LightsGolden` | Décor | modélisées ; ampoules chaudes, sans scintillement | – | `Garland` |
| Transat au plaid | `DeckchairPlaid` | Décor | transat de bois et plaid écossais | – | `Deckchair` |
| Parasol à rayures **(idée nouvelle)** | `ParasolStripe` | Décor | parasol de toile rouge et crème | – | `Parasol` |
| Drapeau brodé | `FlagGold` | Décor | modélisé ; drapeau brodé, mât de bois | – | `Flag` |
| Arche aux lanternes | `ArchLantern` | Décor | modélisée ; arche de bois et lanternes éteintes le jour | – | `Arch` |
| Râtelier aux skis peints **(idée nouvelle)** | `SkiRackPainted` | Décor | râtelier de bois et vieux skis peints | – | `SmallDecor` |
| Sapin enrubanné | `FirRibbon` | Décor | petit sapin à rubans rouges (était en réserve) | – | `Fir` |
| Location aux volets rouges | `RentalShutRed` | Façade | volets et balcons rouges | – | `Facade` |
| Café à l'auvent rayé | `CafeAwnStripe` | Façade | auvent de toile rayée | – | `Facade` |
| Restaurant à la fresque | `RestoChalet` | Façade | modélisé ; fresque alpine, sans or | – | `Facade` |
| Auberge à l'enseigne | `InnGoldSign` | Façade (enseigne) | modélisée ; enseigne de fer, fixe | – | `Facade` |
| Pin's flocon **(idée nouvelle)** | `PinFlake` | Petit plaisir | pin's émaillé sur la veste | – | – |
| Pin's chamois **(idée nouvelle)** | `PinChamois` | Petit plaisir | idem | – | – |
| Pin's du télésiège de Steve **(idée nouvelle)** | `PinChairlift` | Petit plaisir | idem | – | – |
| Pin's edelweiss **(idée nouvelle)** | `PinEdelweiss` | Petit plaisir | idem | – | – |
| Autocollant « Sommet » **(idée nouvelle)** | `StickerPeak` | Petit plaisir | autocollant de casque (et sur la glisse) | – | – |
| Autocollant « Dameuse » **(idée nouvelle)** | `StickerGroomer` | Petit plaisir | idem | – | – |
| Autocollant « Chocolat chaud » **(idée nouvelle)** | `StickerCocoa` | Petit plaisir | idem | – | – |
| Autocollant « Cœur des neiges » **(idée nouvelle)** | `StickerHeart` | Petit plaisir | idem | – | – |
| Salut de la moufle **(idée nouvelle)** | `EmoteWave` | Émote | petite émote | – | – |
| Pouce levé **(idée nouvelle)** | `EmoteThumb` | Émote | petite émote | – | – |
| Se frotter les mains **(idée nouvelle)** | `EmoteRubHands` | Émote | petite émote | – | – |
| « Skieur du dimanche » **(idée nouvelle)** | `TitleSunday` | Titre | titre simple sous le nom | – | – |
| « Ami des marmottes » **(idée nouvelle)** | `TitleMarmot` | Titre | idem | – | – |
| « Buveur de chocolat » **(idée nouvelle)** | `TitleCocoa` | Titre | idem | – | – |

Types d'emplacement couverts en Commun : `Bench`, `Lamp`, `PathLight`, `Garland`, `Deckchair`, `Parasol`, `Flag`, `Arch`, `SmallDecor`, `Fir`, `Facade` (11 sur 15). `BenchBirch`, `LampLantern`, `LightsWarm`, `FlagFir`, `FlagSnowflake`, `PisteSignWood`, `ArchGarland`, `GateBanners`, `InnShutGreen`, etc. (v5) sortent du catalogue faute de place : ils peuvent devenir des **bases sans coffre** des emplacements (achats de la station), au choix du créateur.

#### 17.4.2 Rare (24) : laine, cuir, toile et neige
Apparence seulement, sauf la luge et la marmotte (point 15, question 3).

| Nom affiché | id | Catégorie | Ce qu'on voit | Ce qu'il fait | Emplacement |
|---|---|---|---|---|---|
| Marmotte | `PalMarmot` | Compagnon | marmotte qui court à côté de soi | **rapporte les boules de neige** (point 15) : court chercher la boule lancée et la rapporte (visuel, cadence de tir inchangée) + capacité Commun | – |
| Marmotte au bonnet tricoté **(idée nouvelle)** | `PalMarmotBeanie` | Compagnon | idem, petit bonnet de laine | idem | – |
| Luge en bois | `RideSledWood` | Glisse | luge de frêne à patins cintrés | **+5 %** de vitesse hors course (point 15) | – |
| Luge à patins rouges **(idée nouvelle)** | `RideSledRed` | Glisse | luge peinte, sangle de cuir | idem | – |
| Bonnet à pompon | `BeaniePompom` | Tenue | revers jacquard | – | – |
| Bonnet à flocons | `BeanieNordic` | Tenue | motif nordique | – | – |
| Bonnet à oreillettes | `BeanieEarflap` | Tenue | oreillettes et cordons | – | – |
| Écharpe rayée | `ScarfStripe` | Tenue | franges | – | – |
| Écharpe écossaise | `ScarfTartan` | Tenue | tartan rouge et vert | – | – |
| Moufles à flocon | `MittensKnit` | Tenue | laine tricotée | – | – |
| Moufles de cuir fourrées | `MittensLeather` | Tenue | cuir et fourrure | – | – |
| Lunettes de glacier | `GogglesRetro` | Tenue | verres ronds, œillères | – | – |
| Lunettes ambrées | `GogglesAmber` | Tenue | verres ambrés, sangle de cuir | – | – |
| Traîne de flocons | `TrailFlakes` | Effet | traînée de flocons derrière la glisse | – | – |
| Brume bleutée | `TrailBlueMist` | Effet | traînée de brume bleue | – | – |
| Traîne d'étoiles | `TrailStars` | Effet | petites étoiles de neige | – | – |
| Danse du chamois **(idée nouvelle)** | `DanceChamois` | Émote | danse sautillante | – | – |
| Valse des moufles **(idée nouvelle)** | `DanceWaltz` | Émote | valse | – | – |
| Gigue du bûcheron **(idée nouvelle)** | `DanceJig` | Émote | gigue | – | – |
| Thermos | `GadgetThermos` | Objet à utiliser | thermos à sangle de cuir | on boit : vapeur, soupir d'aise (aucun effet) | – |
| Pelle à igloo | `GadgetShovel` | Objet à utiliser | pelle de bois | on creuse : un petit mur de neige décoratif pendant 30 s, sans collision pour les autres | – |
| Bonhomme skieur | `SnowmanSkier` | Décor | bonhomme aux skis de bois **(repris de la v5, à revalider)** | – | `Snowman` |
| Famille de bonshommes | `SnowmanFamily` | Décor | trois bonshommes (repris de la v5, à revalider) | – | `Snowman` |
| Grand sapin aux nœuds de laine **(idée nouvelle)** | `BigFirWool` | Décor | grand sapin décoré de nœuds de laine rouge | – | `BigFir` |

#### 17.4.3 Épique (18) : le travail d'artisan, la lueur chaude, une capacité de confort

| Nom affiché | id | Catégorie | Ce qu'on voit | **Capacité** (palier 1) | Emplacement |
|---|---|---|---|---|---|
| Chouette harfang | `PalOwlSnowy` | Compagnon | chouette blanche aux yeux ambrés | **éclaire la nuit** (point 15) : lumière douce de 24 studs autour de soi + capacités Commun et Rare | – |
| Chouette à la lanterne **(idée nouvelle)** | `PalOwlLantern` | Compagnon | chouette brune portant une petite lanterne de laiton | idem | – |
| Snowboard de pin | `RideBoardPine` | Glisse | planche de bois verni, fixations de cuir | **+10 %** de vitesse hors course (point 15) | – |
| Snowboard gravé **(idée nouvelle)** | `RideBoardCarved` | Glisse | planche gravée au fer | idem | – |
| Chapka | `HatFur` | Tenue | modélisée ; fourrure et plaque de laiton | **vue claire dans la tempête** : la neige de la boule à neige (et une future tempête) ne brouille pas l'écran | – |
| Sac de guide | `PackGuide` | Tenue | corde lovée, boucles de laiton | **+1 place de sac** (5 au lieu de 4) | – |
| Sac aux raquettes | `PackSnowshoe` | Tenue | raquettes d'osier sanglées sur le sac | **raquettes** : +25 % à pied hors des pistes | – |
| Sac au piolet | `PackIceAxe` | Tenue | piolet de bois sur le sac | **piolet** : grimpe les courts raccourcis rocheux balisés (prises taillées, posées par l'Art) | – |
| Gerbe de glace | `SprayIce` | Effet | éclats de glace aux virages serrés | **carre de glace** : un virage serré fait perdre 30 % de vitesse en moins | – |
| Gerbe d'étoiles | `SprayStars` | Effet | étoiles dorées aux virages | **trace d'étoiles** : ta trace reste visible 60 s (au lieu de 10) pour guider tes amis | – |
| Chocolat partagé **(idée nouvelle)** | `EmoteCocoa` | Émote | on sort deux tasses fumantes | **émote à deux** : un ami à 10 studs peut la rejoindre | – |
| Bonhomme express **(idée nouvelle)** | `EmoteSnowman` | Émote | on roule un bonhomme en 3 s | le bonhomme reste **5 min** : repère que tes amis voient sur leur boussole | – |
| Appareil photo | `GadgetCamera` | Objet à utiliser | soufflet de cuir, laiton | **mode photo** (caméra libre à 30 studs, cadres) ; easter egg « carnet de nature » | – |
| Clarine | `GadgetCowbell` | Objet à utiliser | clarine de laiton, collier brodé | **appel** : ton compagnon accourt, tes amis à 60 studs voient d'où vient le son (10 s) ; easter egg « clarine et chamois » | – |
| Lance-boules en pin | `LauncherPine` | Objet à utiliser | §16.5.6 (planche 182g) | **portée 70 studs**, tir tendu (au lieu de 40 à la main) | – |
| Igloo aux lanternes | `IglooLantern` | Décor | igloo, lanternes de laiton, lueur chaude | **abri** : 4 places assises, toi et tes amis vous y réchauffez (vue claire 5 min après) et pouvez y faire des émotes | `Igloo` |
| Igloo à la porte forgée | `IglooForged` | Décor | porte de fer forgé, banc de peaux | idem | `Igloo` |
| Grand sapin aux lanternes **(idée nouvelle)** | `BigFirLantern` | Décor | grand sapin à lanternes de laiton allumées | **point de rendez-vous** : tes amis peuvent le choisir comme destination « Y aller » | `BigFir` |

#### 17.4.4 Légendaire (16) : l'or qui scintille et bouge, une capacité pratique ou sociale

| Nom affiché | id | Catégorie | Ce qu'on voit | **Capacité** (palier 2) | Emplacement |
|---|---|---|---|---|---|
| Renard au collier d'or | `PalFoxGold` | Compagnon | renard roux, collier d'or qui scintille | **flaire les secrets** (point 15) : s'arrête et pointe le museau vers la découverte cachée la plus proche (≤ 120 studs) ; ne montre jamais les gravures de la lanterne + capacités d'avant | – |
| Skis à la feuille d'or | `SkisGoldLeaf` | Glisse | modélisés ; spatules gainées d'or, traînée d'or | **+15 %** hors course (point 15) | – |
| Skis ivoire et or | `SkisIvoryGold` | Glisse | modélisés ; médaillons d'or | idem | – |
| Statue d'or du chamois | `StatueChamois` | Monument | chamois de bronze doré, 4 lanternes qui vacillent | **point d'apparition** : on peut réapparaître à la statue et y revenir d'un geste depuis sa vallée (recharge 2 min) | `Monument` |
| Horloge aux automates | `ClockAutomaton` | Monument | automates dorés qui dansent à chaque heure du jeu | **heure du rendez-vous** : une émote devant l'horloge invite tes amis du serveur à t'y rejoindre (« Y aller ») | `Monument` |
| Grand sapin à l'étoile d'or | `FirGoldStar` | Monument | modélisé ; 31 studs, l'étoile tourne plus vite quand on approche | **veillée** : 8 places assises autour ; vue claire dans la tempête 10 min pour ceux qui s'y sont assis | `Monument` (31 studs : trop haut pour `BigFir`, 30) |
| Carrousel de chevaux de bois | `Carousel` | Monument | chevaux de bois doré qui tournent | **on monte dessus** (point 19) : 6 places, toi, tes amis ou n'importe quel joueur | `Monument` |
| Manteau de guide 1960 | `CoatLoden` | Tenue | bâton à lanterne modélisé | **guide** : tes amis qui te suivent à moins de 20 studs vont aussi vite que toi (jamais plus vite que leur propre plafond) | – |
| Chapeau tyrolien à l'edelweiss d'or | `HatTyrol` | Tenue | modélisé ; l'edelweiss scintille au saut | **sauts plus hauts** : +25 % de hauteur de saut, à pied et sur la glisse | – |
| Feu d'artifice doré | `FireGolden` | Effet | modélisé ; pluie d'or en saule | **feu à la main** : on peut le lancer une fois toutes les 10 min, même sans Fête | – |
| Feu des comètes d'or **(idée nouvelle)** | `FireGoldComet` | Effet | comètes d'or qui se croisent | idem | – |
| Pluie d'or **(idée nouvelle)** | `EmoteGoldRain` | Émote | pluie de paillettes d'or autour de soi | **émote collective** : jusqu'à 6 joueurs proches la rejoignent | – |
| « Gardien de la vallée » **(idée nouvelle)** | `TitleKeeper` | Titre | titre animé, lettres d'or | **repère** : tes amis te voient à travers le relief (contour doré) jusqu'à 200 studs | – |
| Lanterne volante | `GadgetSkyLantern` | Objet à utiliser | lanterne de papier doré qui s'élève | **repère** : marque un lieu pour tes amis, visible de toute la vallée pendant 2 min ; easter egg « cloche de la chapelle » | – |
| Cor des Alpes doré | `HornGold` | Objet à utiliser | §16.5.6 ; bagues d'or | **appel de la montagne** : écho + tes amis du serveur voient d'où vient l'appel (15 s) ; easter egg « cor au sommet » | – |
| Lance-boules doré | `LauncherGold` | Objet à utiliser | §16.5.6 | **rafale de 3** | – |

#### 17.4.5 Mythique (12) : formes uniques et braises, une capacité forte

| Nom affiché | id | Catégorie | Ce qu'on voit | **Capacité** (palier 3) | Emplacement |
|---|---|---|---|---|---|
| Chamois de braise | `PalChamoisEmber` | Compagnon | chamois aux cornes rougeoyantes, braises au galop | **élan** (point 15) : +20 % pendant 2 s, recharge 15 s + capacités d'avant | – |
| Traîneau à chiens | `RideDogSled` | Glisse | traîneau de bois et 4 chiens | **+20 %** hors course et **Passager** (point 15) : un joueur qui accepte monte avec toi | – |
| Montgolfière captive | `Montgolfiere` | Monument | ballon rouge et crème, brûleur qui crache des braises | **on monte à bord** (point 19) avec 3 amis, à 60 studs ; d'en haut, les découvertes non trouvées de ta vallée scintillent 2 min | `Monument` |
| Grand brasero | `BrazierSummit` | Monument | trépied de fer forgé géant, flammes et braises | **feu de rassemblement** : tes amis peuvent se téléporter au brasero depuis toute ta vallée (une fois toutes les 5 min) | `Monument` |
| Forge de braise | `ForgeEmber` | Monument | enclume, soufflet, le marteau frappe à l'approche | **affûtage** : toi et tes amis à 20 studs, glisse +10 % pendant 10 min, une fois par heure | `Monument` |
| Grande roue des neiges | `SnowWheel` | Monument | roue aux nacelles givrées, liseré braise | **on monte dans les nacelles** (point 19), 6 nacelles ; d'en haut, les belvédères et raccourcis du massif sont marqués sur ta carte | `Monument` (40 studs de haut au plus : à vérifier par l'Art) |
| Couronne des cimes | `CrownRockCrystal` | Tenue | couronne de glace taillée, rubis qui pulse | **vision des cimes** : la nuit, tu vois comme en plein jour, et les découvertes non trouvées scintillent à 60 studs | – |
| Bottes de braise | `BootsEmber` | Tenue | chaque pas laisse une braise | **pas de braise** : +25 % à pied partout hors course, aucune glissade sur la glace | – |
| Réception de braises | `LandEmber` | Effet | cercle de braises à chaque réception | **double saut** hors course | – |
| Torche des flambeaux | `GadgetTorch` | Objet à utiliser | torche de pisteur, flammes et braises | **flambeaux** : lumière de 40 studs ; tes amis à 30 studs reçoivent une torche pendant ta descente ; easter egg « flambeaux de la piste noire » | – |
| Boussole des sommets | `GadgetCompass` | Objet à utiliser | boussole de laiton, aiguille de braise | **coffres cachés** (point 16) : 3 par semaine, visibles par toi seul (§17.9.4) | – |
| Lance-boules de braise | `LauncherEmber` | Objet à utiliser | §16.5.6 | rafale de 3, **portée 90 studs**, braises à l'impact | – |

#### 17.4.6 Divine (6) : l'aurore, une capacité spectaculaire

| Nom affiché | id | Catégorie | Ce qu'on voit | **Capacité** (palier 4) | Emplacement |
|---|---|---|---|---|---|
| Esprit de l'aurore | `PalAuroraSpirit` | Compagnon | loup de lumière translucide aux couleurs d'aurore (forme choisie par l'Art : se lit mieux en petit) | **emmène en un instant** (point 15) jusqu'à un ami du serveur ou jusqu'à l'objectif en cours (recharge 3 min) + capacités d'avant | – |
| Motoneige de l'aurore | `SnowmobileAurora` | Glisse | carrosserie nuit et givre, liseré `_Aurora`, ruban d'aurore dans la trace | **+25 %**, **Passager** et **Grimpe** (point 15) : remonte les pentes sans remontée | – |
| Flèche de l'aurore | `AuroraSpire` | Monument | flèche de glace taillée d'où se déroule une aurore, carillon | **phare de l'aurore** : toi et tes amis revenez à la flèche en un instant depuis tout le massif (recharge 2 min) ; la nuit, l'aurore se voit de toute la vallée | `Monument` |
| Cape de l'aurore | `CapeAurora` | Tenue | velours nuit, liseré `_Aurora`, étincelles | **vol plané** : en sautant d'une crête ou d'une bosse, on plane 6 s (chute ralentie) | – |
| Baguette d'aurore | `GadgetAuroraWand` | Objet à utiliser | baguette de glace taillée, aurore au bout | **pont de lumière** : un pont de 20 studs pendant 15 s, que tes amis peuvent emprunter (recharge 60 s) | – |
| Lance-boules de l'aurore | `LauncherAurora` | Objet à utiliser | §16.5.6 | rafale de 3, **arc lumineux, portée 110 studs** | – |

#### 17.4.7 Limited (4) : noir irisé, au niveau Légendaire au moins, donc avec une capacité
Règles de §2.9 inchangées (gagnés en jouant, jamais en coffre, en vitrine, à l'atelier ni en Robux).

| Événement | Nom affiché | id | Catégorie | **Capacité** | Emplacement |
|---|---|---|---|---|---|
| Noël | Lance-boules de la nuit de Noël | `LtdNoelLauncher` | Objet à utiliser | rafale de 3 boules-flocons (validé, planche 182g), portée 70 | – |
| Noël | Traîneau de la nuit de Noël **(idée nouvelle pour la v6)** | `LtdNoelSleigh` | Monument | on monte à bord à 4 ; grelots | `Monument` |
| Carnaval | Masque du carnaval **(idée nouvelle pour la v6)** | `LtdCarnivalMask` | Tenue | émote collective du carnaval (jusqu'à 8 joueurs) | – |
| Carnaval | Char du carnaval **(idée nouvelle pour la v6)** | `LtdCarnivalFloat` | Monument | défilé : on monte dessus à 4, il fait le tour de la place | `Monument` |

**Types d'emplacement par rareté (contrôle avec l'annexe A)** : chaque objet de décor ou monument utilise un type de l'annexe A, dans les raretés qu'elle attend : `Bench`, `Lamp`, `Flag`, `Arch` en Commun seulement ; `PathLight` en Commun ; `Fir`, `Garland`, `Deckchair`, `Parasol`, `SmallDecor` en Commun ; `Snowman` et `BigFir` en Rare ; `Igloo` et `BigFir` en Épique ; `Monument` à partir de Légendaire seulement ; `Facade` en Commun. Aucun type n'est inventé. Types sans objet de coffre à une rareté où l'annexe en attend : `Fir`, `Garland`, `Deckchair`, `Parasol`, `SmallDecor` en Rare et Épique ; `PathLight` en Rare ; `Igloo` et `BigFir` en Légendaire (ces rangs restent remplis par les bases gratuites).

### 17.5 Les échelles validées (rappel chiffré)
| Rareté | Glisse (vitesse hors course) | Compagnon (capacités cumulées) | Lance-boules |
|---|---|---|---|
| Commun | – | lagopède : suit et réagit | (main : 40 studs, gratuit) |
| Rare | luge en bois **+5 %** | marmotte : + rapporte les boules | – |
| Épique | snowboard **+10 %** | chouette : + éclaire la nuit | pin : portée 70 |
| Légendaire | skis **+15 %** | renard : + flaire les secrets | doré : rafale de 3 |
| Mythique | traîneau à chiens **+20 %**, Passager | chamois de braise : + élan | braise : + portée 90 |
| Divine | motoneige **+25 %**, Passager, Grimpe | esprit de l'aurore : + emmène en un instant | aurore : + arc, portée 110 |

Pourcentages de la vitesse des skis offerts (§8 : croisière 55, maximum 70 en vert et bleu, 80 en rouge et noir) : la Divine atteint 100 studs/s au plus sur rouge et noire.

### 17.6 Givré, diamant givré, objets secrets : chances
Tirés par le serveur **après** l'objet, à chaque ouverture, et **affichés avant l'ouverture** (même liste pour l'affichage et le tirage, total 100 % pour l'objet).

| Surprise | Règle | Chance | Très actif (≈ 4 200 coffres par an) | Régulier (≈ 900) | Peu actif (≈ 425) |
|---|---|---|---|---|---|
| **Givré** | l'objet tiré arrive en version givrée (apparence seulement) ; toutes raretés, tous coffres | **2 %** (1 sur 50) | 83 par an (1 tous les 4 jours) | 18 par an (1 toutes les 3 semaines) | 9 par an (1 toutes les 6 semaines) |
| **Diamant givré** | seulement si l'objet tiré est Légendaire ou mieux ; numéro de série par objet (n° 1, 2…) et annonce sur le serveur | **1 sur 1 000** des Légendaires ou mieux, soit par coffre : pin 1 sur 200 000, alpin 1 sur 25 000, sommet 1 sur 6 667, aurore 1 sur 2 381 | **1,4 par an** (1,5 avec la clé de glace) | 1 tous les 27 ans | 1 tous les 40 ans |
| **Objet secret** | un des secrets pas encore possédés, au hasard ; la ligne disparaît quand on a les 3 | pin 1 sur 13 000, alpin 1 sur 9 300, sommet 1 sur 5 100, aurore 1 sur 3 600 (même chance par minute de revenu payée : 1 sur 10 800) | **0,86 par an** | 1 tous les 10 ans | 1 tous les 31 ans |

**Nombre d'ouvertures pour un joueur qui joue peu** (moyennes) : un givré = 50 coffres, n'importe lesquels ; un diamant givré ≈ **2 240 coffres de l'aurore** (44,6 % de Légendaire ou mieux, pitié comprise), ou ≈ 1 000 Légendaires ou mieux tirés ; un objet secret ≈ **3 600 coffres de l'aurore** ou 13 000 coffres en pin. Ce sont des surprises de joueur très actif : pour les autres, ce sont des histoires qu'on entend sur le serveur.

- **1 sur 100 000** (proposition du créateur, point 14) : le très actif n'aurait un diamant que tous les 70 ans. Il a demandé de la baisser (point 15) : 1 sur 1 000 donne 1 ou 2 par an, comme demandé.
- **Pourquoi par minute payée pour les secrets** : sinon, ouvrir des coffres en pin (les moins chers) serait la meilleure « ferme » à secrets.
- **Boule à neige** : pendant sa neige, le **givré passe à 4 %** pour les coffres que son propriétaire ouvre ; le diamant et les secrets ne changent pas. L'écran du coffre affiche « Givré : 4 % (boule à neige) » tant qu'il neige.
- **Diamant déjà possédé sur cet objet** : le tirage donne 1 000 éclats à la place (jamais « rien »).
- **Givré sur un objet déjà givré** : doublon normal (étoile et éclats).
- **Numéro de série** : compteur global par objet (le Lead : `UpdateAsync` sur une clé de compteur, store `_DEV` en test). Si le compteur ne répond pas, l'objet est donné tout de suite, « n° en attente », et le numéro est attribué à la reconnexion suivante (jamais perdu, jamais en double).
- **Annonce** : sur le serveur seulement (« Léa a obtenu la Statue d'or du chamois en diamant givré, n° 3 »), une fois, sans son pour les joueurs en cinématique.

### 17.7 Étoiles des doublons et éclats
- **Un doublon donne une étoile ET ses éclats habituels** (§2.5 : 5 / 25 / 60 / 150 / 400 / 1 000). L'atelier ne change pas : 4 doublons d'une rareté = l'objet de ton choix, et la simulation des éclats reste juste.
- **3 étoiles au plus** (3 doublons, soit 4 exemplaires). Après 3 étoiles, un doublon ne donne plus que ses éclats.
- **3 étoiles = « effet d'étoile »**, dans le palier de la rareté (DEC-097) : Commun et Rare, une finition (étoile gravée, fil d'argent), sans lumière, sans mouvement ; Épique, une lueur chaude plus forte ; Légendaire et plus, une gerbe de particules en plus quand on l'utilise ou qu'on s'en approche. **Une étoile ne renforce jamais une capacité** (ni vitesse, ni portée, ni recharge).
- Un objet fabriqué à l'atelier arrive à 0 étoile ; l'atelier ne vend ni étoile, ni givré, ni diamant.
- Rythme simulé : en 2 ans, le régulier a **81 objets à 3 étoiles** (surtout des Communs et des Rares) ; le très actif a les 106 en un an.

### 17.8 Vitesses et capacités : voie B (points 14 et 20)
**Règles**
1. Les vitesses et les capacités **ne s'appliquent que hors course**. Du départ à l'arrivée d'une course, chaque joueur a la vitesse des skis offerts, sans élan, sans double saut, sans téléportation ni vol plané ; une glisse à moteur ou à chiens est remplacée par les skis au départ.
2. **Jamais d'effet sur l'argent, la recette, la réputation ni l'XP** : aucune capacité n'appelle un service d'argent, de visiteurs ou d'XP. Une capacité de découverte (renard, couronne, montgolfière) montre ce qui existe déjà ; elle n'ajoute aucune récompense.
3. **Cumul des vitesses** : glisse + boule à neige (+10 %) + forge (+10 %) + élan (+20 %, 2 s), **plafond +50 %** au total (120 studs/s au plus sur rouge et noire). À pied : bottes (+25 %) et raquettes (+25 % hors piste) au plus +50 % ; le ×2 du début (DEC-090) ne se cumule pas : le plus fort s'applique.
4. **Une seule capacité par emplacement d'équipement** : un compagnon, une glisse, une tête, un dos, un effet, un titre, un objet tenu ; deux sacs ne se cumulent pas.
5. **Le serveur décide** : vitesse maximale autorisée par joueur (pour la garde contre la triche), recharges, portées, zones interdites (cinématiques, dialogues, intérieurs, construction, course). Le client n'envoie que des intentions.
6. Téléportations (esprit de l'aurore, brasero, flèche, statue, horloge) : jamais vers la vallée d'un joueur qui refuse les visites, jamais pendant une course ni une cinématique.
7. Les capacités **montent avec la rareté** (tableau des paliers, §17.4) ; Commun et Rare n'en ont pas (sauf les exceptions du point 15, question 3).

### 17.9 Les objets secrets et la boussole
Objets secrets : hors coffres de rareté, ni vitrine, ni atelier, ni éclats, ni échange. Apparence au niveau Divine au moins. Chacun ne s'obtient qu'une fois.

#### 17.9.1 Lanterne de Steve (`SecretLantern`)
- Dès qu'on l'obtient, une **quête en 3 étapes** s'ouvre (textes : narrative-designer) : (1) allumer la lanterne aux vestiges de la station de Steve ; (2) trouver les **4 gravures**, toutes à moins de 60 studs des vestiges, **invisibles sans la lanterne allumée** (visibles à 15 studs d'elle) ; la flamme change de couleur quand on approche ; (3) les 4 gravures ouvrent la **cache secrète** sous l'ancien guichet : **1 coffre de l'aurore** (le plus rare, point 16) et une page du journal.
- **Une seule fois** par joueur. Durée visée : 8 à 12 min. Le renard ne montre pas les gravures.
- Ensuite, la lanterne reste un objet à utiliser : lumière chaude de 20 studs, et elle rallume les gravures (souvenir).
- Effet sur la collection : 1 coffre de l'aurore une fois, négligeable.

#### 17.9.2 Boule à neige de la vallée (`SecretSnowGlobe`)
- On la secoue : **il neige 10 min** sur sa vallée (tous les joueurs présents le voient), **recharge 2 h** par l'horloge du serveur, une charge au plus.
- Pendant la neige : **givré ×2** (2 % → 4 %) sur les coffres que le propriétaire ouvre ; **+10 % de vitesse** hors course pour lui et ses amis présents ; **5 flocons dorés** à attraper par joueur, **1 éclat chacun** (5 éclats). Un joueur ne ramasse les flocons que d'une neige toutes les 2 h, quelle que soit la vallée.
- **Réglage issu de la simulation** : à 24 éclats par neige (12 flocons de 2), les flocons faisaient 31 % des éclats du régulier et avançaient sa collection de 12 semaines ; 12 éclats : 18 %, 7 semaines ; **5 éclats : 8,6 %, 3 semaines**. Retenu : 5.
- Givré : un joueur qui garde tous ses coffres pour la neige double ses givrés (régulier 18 → 36 par an, très actif 83 → 167). Le diamant ne bouge pas (1,40 → 1,45, bruit de tirage). Pas de casse : le givré est une apparence et la collection givrée complète reste un objectif de plusieurs années.

#### 17.9.3 Clé de glace (`SecretIceKey`)
- Elle ouvre la **Salle de glace** (dans le massif commun, porte de glace scellée ; elle ne s'ouvre que pour le porteur et les amis qu'il emmène).
- **Variante B, recommandée** (question 1) : chaque semaine (lundi 00:00 UTC), **5 coffres** : 4 coffres du sommet + 1 « coffre de glace » **Légendaire ou mieux** (chances relatives de l'aurore : Légendaire 62 %, Mythique 26 %, Divine 12 %). C'est la lecture littérale de « 5 coffres qui donnent au moins un Légendaire ».
- **Ami** : chaque ami qui entre avec le porteur reçoit **1 coffre du sommet**, une fois par semaine au plus, quelle que soit la Salle de glace. Le porteur ne reçoit rien de plus.
- Coffres non pris : ils attendent dans la Salle de glace (5 au plus, aucune accumulation au-delà) ; rien n'est perdu, rien ne presse.
- **Simulation** : le très actif a déjà tout quand la clé arrive ; diamants 1,40 → 1,54 par an (variante A, 5 Légendaires ou mieux : 1,61 à 1,74). Un régulier **très chanceux** qui aurait la clé dès la semaine 4 finit la collection en **29 semaines** au lieu de 68 (variante A : 16 semaines). Cette chance est faible : 1,6 % d'avoir la clé dans ses 6 premiers mois. La variante A casse le rythme d'un chanceux ; la variante B le garde raisonnable.

#### 17.9.4 Boussole des sommets (`GadgetCompass`, Mythique, objet de coffre)
- Chaque lundi, **3 coffres cachés** apparaissent pour son seul propriétaire : **2 coffres en pin et 1 alpin**, sur 3 cachettes tirées dans une liste fixe (≥ 20 cachettes du massif et de sa vallée). L'aiguille pointe vers le plus proche ; elle vibre à 30 studs.
- Non trouvés : ils restent (3 au plus en attente).
- **Réglage issu de la simulation** : avec 2 alpins + 1 sommet, la collection du régulier avançait de 13 semaines ; avec **2 pin + 1 alpin**, de 4 semaines (68 → 64). Retenu : 2 pin + 1 alpin.

### 17.10 Sac de 4 places et parcours de l'objet gagné (points 17 et 18)
- **Collection** : illimitée, c'est le stock (rien ne se perd).
- **Sac** : 4 places, une par direction de la croix de la manette ; **5 avec le sac de guide** (la 5e se prend en maintenant une direction : à confirmer par ui-ux). Il reçoit les objets à utiliser.
- **Carte de révélation** (durée ≈ 3 s Commun → 8 s Divine, toujours passable, DEC-097 point 6) : **Poser** (décor ou monument : ouvre « Décorer » avec les emplacements libres du bon type en surbrillance ; s'il n'y en a pas, l'objet attend dans la Collection), **Équiper** (glisse, compagnon, tenue, effet, titre, émote dans la roue des 4 émotes), **Mettre dans le sac** (objets à utiliser ; sac plein : remplacer un objet, qui retourne dans la Collection), **Plus tard** (Collection).
- **Doublon** : une étoile (jusqu'à 3) et des éclats, sans prendre de place. **Givré** : l'apparence givrée se met ou s'enlève dans la Collection. **Diamant** : annonce sur le serveur, numéro de série affiché sur la carte et dans la Collection.

### 17.11 Les 5 easter eggs (point 17)
Chacun, la 1re fois : une page du « Carnet des secrets » et **1 coffre alpin** (5 en tout, négligeable). Aucun argent, aucune XP.

| Easter egg | Objet | Ce qu'il faut faire | Ce qui se passe |
|---|---|---|---|
| Cor au sommet au coucher du soleil | Cor des Alpes doré | jouer au sommet entre 17 h 30 et 18 h 30 (heure du jeu) | triple écho, la montagne « répond » par un chant |
| Carnet de nature | Appareil photo | photographier les 6 animaux sauvages (planche 163) | le carnet se complète, une page par animal |
| Clarine et chamois | Clarine | sonner près de la harde de chamois, à l'aube | les chamois s'approchent et te suivent 1 min |
| Cloche de la chapelle | Lanterne volante | lâcher la lanterne devant la chapelle, la nuit | la cloche sonne 3 coups, les lanternes du chemin s'allument (**la chapelle n'existe dans aucun document de conception : à placer par l'Art**) |
| Flambeaux de la piste noire | Torche des flambeaux | descendre la piste noire de nuit, torche allumée | des pisteurs bordent la piste avec des torches (descente aux flambeaux) |

### 17.12 Sauvegarde (DEC-065)
- **Le format actuel ne tient pas** : `collection.o` est une liste d'identifiants (≈ 19 octets chacun). Avec 139 objets la 1re année (106 de coffre, 4 Limited, ≈ 26 exclusifs, 3 secrets), plus les étoiles, le givré et les diamants en tables par identifiant, le pire cas monterait à **≈ 26 500 octets** (au-dessus de 24 576).
- **Format compact proposé** (Lead) : un **ordre figé du catalogue** (ajouts à la fin seulement) et des chaînes de bits en base 64 :

| Champ | Contenu | Octets (pire cas) |
|---|---|---|
| `o` | objets possédés, 1 bit par place (256 places) | 50 |
| `st` | étoiles, 2 bits par objet | 94 |
| `fr` | givré, 1 bit par objet | 51 |
| `dm` | diamants : 40 au plus × (indice 12 bits + numéro de série 24 bits) | 248 |
| `bg` | sac, 5 indices | 27 |
| `eq` | compagnon, glisse, objet tenu, titre, 4 émotes (indices) | 39 |
| `ln` | lanterne : étape 0 à 3 + 4 gravures en bits | 8 |
| `ky`, `kf` | clé : semaine, coffres pris, amis ; coffre d'ami reçu (semaine) | 30 |
| `gb` | boule : prochaine charge (horloge du serveur) | 16 |
| `bx`, `ee`, `cn` | boussole (semaine, 3 coffres en bits), easter eggs (5 bits), carnet de nature (6 bits) | 32 |
| **Ajouts** | | **595** |

- **Bilan** : pire cas v18 mesuré **23 035** octets ; `SaveV8.spec` y remplit déjà la liste `o` de 96 identifiants (≈ 1 824 octets), que le format compact remplace, ainsi que `gd` et `sm` (48 octets) : **≈ 21 758 / 24 576** (marge 2,8 Ko). Même si la liste n'était pas comptée : 23 630, sous le budget.
- **`Limits.SchemaMaxCosmetics` doit passer de 96 à 256** : la 1re année compte déjà 139 objets, 155 à 5 ans (4 Limited par an), plus les ajouts de saison. À 256, le coût en bits est de 43 caractères. À faire par le Lead **avec** le format compact (sinon 256 identifiants coûteraient ≈ 4,9 Ko).
- Champs de session, non sauvegardés : flocons ramassés, recharges des capacités, élan.

### 17.13 Vitrine, album et Config (à reporter seulement après validation)
- **Vitrine** : avec 12 Mythiques, l'offre Mythique sur 2 jours ferait revenir un Mythique en 42 jours (règle des 28 jours en échec). Proposé : **offre Mythique dimanche, mercredi et samedi**, Légendaire les 4 autres jours : 28 jours tout juste pour les deux (contrôle V3). Un 17e Légendaire ou un 13e Mythique demanderait une 7e vitrine.
- **Album** : 6 pages de rareté + 11 pages de catégorie = 17 pages (≤ 30, ajout à la fin ; le Lead remappe les bits des pages de catégorie, aucun profil de production n'existe).
- **Config, quand la v6 sera validée** (`Config/EconomyShop`, valeurs de l'économie) : `ItemsPerRarity` 30 / 24 / 18 / **16 / 12 / 6** ; jours de l'offre Mythique `{0, 3, 6}` ; récompenses des quêtes de la semaine Moyenne → `Summit`, Difficile → `Glow` (si la question 2 est acceptée) ; nouvelles valeurs `FrostChance = 0.02`, `DiamondChance = 0.001` (Légendaire ou mieux), `SecretChance` par coffre (13 000 / 9 300 / 5 100 / 3 600), `StarMax = 3`, objets secrets (§17.9). Chaque valeur aura son contrôle Config ↔ simulation (K1 du simulateur v2 et une section K du simulateur v6).
- **Aucune valeur de Config n'est changée aujourd'hui** : la v6 n'est pas validée. Le simulateur v2 garde ses 57/57 (Config à 96 objets).

### 17.14 Simulation
Commande (exécutée localement le 2026-12-09) : `py -3 -I -X utf8 tools/validation/economy_chest_v6_sim.py` → **« TOUS LES CONTRÔLES PASSENT (24/24) »** (≈ 70 s, graines fixes). Il réutilise `economy_shop_v2_sim.py` (chances, pitié, éclats, prix dérivés de la courbe) sans le modifier. Contrôles : V1 nombres et liste, V2 secrets par minute payée, V3 vitrine, V4 coût de la collection, V5 collection par profil (avant / après, réglage), V6 givré, diamant, secrets, V7 boule à neige, V8 clé de glace, V9 boussole, V10 vitesses, V11 sauvegarde.
Avant : `economy_shop_v2_sim.py` 57/57 (Config inchangée) ; il reste à 57/57 après ce lot.
Hypothèses à confirmer en Play ou par les mesures : 63 coffres de l'aurore par semaine pour le très actif ; une neige de boule par session ; calendrier gratuit de §2.6 ; album non compté (prudent).

### 17.15 Planches de référence pour l'Art (noms exacts ; numéros à confirmer par l'Art)
- **183a Compagnons** : Lagopède des neiges (`PalPtarmigan`), Lagopède moucheté (`PalPtarmiganGry`), Marmotte (`PalMarmot`), Marmotte au bonnet tricoté (`PalMarmotBeanie`), Chouette harfang (`PalOwlSnowy`), Chouette à la lanterne (`PalOwlLantern`), Renard au collier d'or (`PalFoxGold`), Chamois de braise (`PalChamoisEmber`), Esprit de l'aurore (`PalAuroraSpirit`). Base : animaux de la planche 163.
- **183b Glisse** : Luge en bois (`RideSledWood`), Luge à patins rouges (`RideSledRed`), Snowboard de pin (`RideBoardPine`), Snowboard gravé (`RideBoardCarved`), Skis à la feuille d'or (`SkisGoldLeaf`, modélisés), Skis ivoire et or (`SkisIvoryGold`, modélisés), Traîneau à chiens (`RideDogSled`), Motoneige de l'aurore (`SnowmobileAurora`).
- **183c Objets à utiliser et objets secrets** : Thermos (`GadgetThermos`), Pelle à igloo (`GadgetShovel`), Appareil photo (`GadgetCamera`), Clarine (`GadgetCowbell`), Lanterne volante (`GadgetSkyLantern`), Cor des Alpes doré (`HornGold`), Torche des flambeaux (`GadgetTorch`), Boussole des sommets (`GadgetCompass`), Baguette d'aurore (`GadgetAuroraWand`) ; Lanterne de Steve (`SecretLantern`), Boule à neige de la vallée (`SecretSnowGlobe`), Clé de glace (`SecretIceKey`). Les lance-boules restent sur la planche 182g.
- **183d Monuments** : Statue d'or du chamois (`StatueChamois`), Horloge aux automates (`ClockAutomaton`), Grand sapin à l'étoile d'or (`FirGoldStar`, modélisé), Carrousel de chevaux de bois (`Carousel`), Montgolfière captive (`Montgolfiere`), Grand brasero (`BrazierSummit`), Forge de braise (`ForgeEmber`), Grande roue des neiges (`SnowWheel`), Flèche de l'aurore (`AuroraSpire`) ; Limited : Traîneau de la nuit de Noël (`LtdNoelSleigh`), Char du carnaval (`LtdCarnivalFloat`).
- **183e Tenues** : Rare : bonnets (`BeaniePompom`, `BeanieNordic`, `BeanieEarflap`), écharpes (`ScarfStripe`, `ScarfTartan`), moufles (`MittensKnit`, `MittensLeather`), lunettes (`GogglesRetro`, `GogglesAmber`) ; Épique : Chapka (`HatFur`, modélisée), Sac de guide (`PackGuide`), Sac aux raquettes (`PackSnowshoe`), Sac au piolet (`PackIceAxe`) ; Légendaire : Manteau de guide 1960 (`CoatLoden`), Chapeau tyrolien (`HatTyrol`) ; Mythique : Couronne des cimes (`CrownRockCrystal`), Bottes de braise (`BootsEmber`) ; Divine : Cape de l'aurore (`CapeAurora`) ; Limited : Masque du carnaval (`LtdCarnivalMask`).
- **183f Communs** : Banc de fonte, Lampadaire à couronne, Borne-lanterne, Guirlandes d'étoiles, Transat au plaid, Parasol à rayures, Drapeau brodé, Arche aux lanternes, Râtelier aux skis peints, Sapin enrubanné, 4 façades ; 4 pin's et 4 autocollants (ids au §17.4.1).
- **183g Décor Rare et Épique** : Bonhomme skieur (`SnowmanSkier`), Famille de bonshommes (`SnowmanFamily`), Grand sapin aux nœuds de laine (`BigFirWool`), Igloo aux lanternes (`IglooLantern`), Igloo à la porte forgée (`IglooForged`), Grand sapin aux lanternes (`BigFirLantern`).
- **183h Givré et diamant givré** : le traitement givré et le traitement diamant (numéro gravé) sur 6 objets témoins, un par rareté.
- Sans planche (images, particules ou animations) : traînées, gerbes, feux, réception de braises, émotes, titres.

### 17.16 Critères d'acceptation (testables)
- [ ] La Config du catalogue compte 30 / 24 / 18 / 16 / 12 / 6 objets de coffre, chacun dans une seule rareté, et `economy_chest_v6_sim.py` passe (contrôle K à ajouter quand la Config sera écrite).
- [ ] **Point 20** : chaque objet Épique, Légendaire, Mythique et Divine du catalogue a un champ `capability` non vide ; aucun Commun ni Rare n'en a un, sauf la luge, la marmotte et le lagopède (si la question 3 garde ces exceptions) ; le palier de capacité de chaque objet est égal au rang de sa rareté (Épique 1 → Divine 4). Vérifié au démarrage par `LiveChecks`.
- [ ] Pendant une course (départ → arrivée), pour chaque glisse et chaque compagnon, la vitesse mesurée en Play est celle des skis offerts (± 2 %) ; élan, double saut, vol plané, téléportation et pont sont refusés.
- [ ] Hors course, la vitesse maximale mesurée de chaque glisse est celle du §17.5 (± 3 %) ; tous les bonus cumulés ne dépassent jamais +50 %.
- [ ] Utiliser chaque capacité 50 fois ne change ni le solde, ni `totalEarned`, ni la réputation, ni l'XP (comparaison de `stats` avant / après, `MET_Debug`).
- [ ] Une téléportation vers un ami qui refuse les visites, pendant une cinématique ou une course est refusée par le serveur.
- [ ] 100 000 ouvertures en Studio (graine fixe) : givré 2 % ± 0,2 ; diamant = 0,1 % des Légendaires ou mieux ± 0,03 ; secrets dans les proportions affichées ; jamais de diamant sur un Commun, Rare ou Épique.
- [ ] Les chances affichées (rareté, givré, diamant, secret) sont exactement celles du tirage ; pendant la neige de la boule, l'écran affiche 4 % de givré et le tirage utilise 4 %.
- [ ] Un joueur qui a les 3 objets secrets ne voit plus de ligne « objet secret » et n'en tire plus.
- [ ] Un doublon donne une étoile (jusqu'à 3) et ses éclats du §2.5 ; au-delà de 3 étoiles, les éclats seulement ; une étoile ne change aucune capacité.
- [ ] Diamant : numéro unique par objet, jamais en double entre deux serveurs (test de deux attributions simultanées) ; compteur indisponible → objet donné, numéro attribué plus tard.
- [ ] Boule à neige : 10 min de neige, recharge 2 h par l'horloge du serveur ; au plus 5 éclats de flocons par joueur et par 2 h.
- [ ] Clé de glace : 5 coffres par semaine (4 sommet + 1 Légendaire ou mieux), 5 en attente au plus ; un ami reçoit au plus 1 coffre du sommet par semaine.
- [ ] Lanterne : les gravures ne se voient qu'à 15 studs de la lanterne allumée ; la cache donne 1 coffre de l'aurore une seule fois.
- [ ] Boussole : 3 coffres par semaine (2 pin, 1 alpin), invisibles des autres joueurs, 3 en attente au plus.
- [ ] Sac : 4 places, 5 avec le sac de guide ; un objet retiré du sac retourne dans la Collection.
- [ ] Chaque décor et monument de coffre ne se pose que sur un emplacement de son type (annexe A) ; un `Monument` refuse tout objet sous Légendaire.
- [ ] Sauvegarde : pire cas mesuré par `SaveV8.spec` ≤ 24 576 octets avec 256 places de collection, 40 diamants et tous les champs du §17.12 au plafond.

### 17.17 Questions pour le créateur (3)
1. **Clé de glace** : « 5 coffres qui donnent au moins un Légendaire » veut-il dire (A) 5 coffres tous Légendaires ou mieux, ou (B) 5 coffres dont un Légendaire ou mieux garanti (4 du sommet + 1) ? Et le coffre « par ami » va-t-il à l'ami ? **Recommandation : B, et le coffre va à l'ami.** Avec A, un joueur chanceux finirait sa collection 52 semaines plus tôt.
2. **Collection plus grande (106 objets)** : on accepte les 106 et on garde « tout en un an » pour un joueur régulier qui n'achète rien. Pour cela, la quête de la semaine Moyenne donnerait un coffre du sommet et la Difficile un coffre de l'aurore, et l'offre Mythique passerait à 3 jours par semaine. **Recommandation : oui.** Sans ce réglage, il faut 68 semaines.
3. **Point 20 contre point 15** : « Communs et Rares sans capacité », mais la luge Rare (+5 %), la marmotte Rare et le lagopède Commun ont une capacité validée. On garde ces trois exceptions ? **Recommandation : oui.** L'échelle de la glisse et celle des compagnons commencent avant Épique ; leurs effets sont petits (+5 %, un geste visuel).
