# Économie de la boutique V2 : coffres, éclats, boutique du jour, album, quêtes, visiteurs légendaires, courses, skis

Propriétaire : game-economy-designer · Relecteur : lead-luau-developer · Dernière mise à jour : 2026-12-09 (**v5 proposée, §16.6 : chaque rareté a ses objets propres, mobilier de rue en Commun seulement, motoneige Divine, DEC-097 point 10, à valider par le créateur** ; v4, §16.5 : hautes raretés = objets perso, décors spectaculaires et objets à utiliser, 3 points tranchés en DEC-097 point 10 ; v3 : catalogue de 96 objets de coffre, DEC-096, et échelle de prestige, DEC-097, §16** ; v2 : 7 raretés de DEC-091 ; §15 : prix par palier de la courbe B, DEC-093) · Statut : **simulée** (`tools/validation/economy_shop_v2_sim.py`, 57/57 contrôles) ; valeurs recopiées dans `Config/EconomyShop.luau` (contrôle K1 : recopie exacte). Drapeaux éteints, rien n'est branché.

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
- **Pourquoi pas d'argent au jour le jour** (le plan proposait 1 / 2 / 4 min par jour) : la simulation montre que les primes existantes prennent déjà 27,3 % de l'argent gagné (1 h par jour) et 34,8 % (30 min par jour). Avec 1 / 2 / 4 min par jour en plus, la part dépasse 35 % pour tous les rythmes courts et le serveur rognerait les trouvailles d'Émile. Les quêtes du jour récompensent en XP, éclats et coffre : de vraies satisfactions, sans argent.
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
| QH02 | **D** | Chocolats | **1 200 / 1 400 / 2 450 / 3 850** | 121-184 → 75 à 93 | **passe en Difficile** (objectifs ×3,5 ; avant : Facile 350 / 400 / 700 / 1 100) pour garder 2 quêtes socle de la semaine en Difficile (voir sous le tableau) |
| QH03 | F | Dame {n} pistes | 6 / 6 / 8 / 8 | | 3 nuits par heure |
| QH04 | F | Améliorations | 8 / 10 / 12 / 12 | | s'il reste {n} pastilles |
| QH05 | F | Chocolat d'Émile {n} jours | 3 | | |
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
| Arrivée | **fin du chapitre 2** (mission Ch02M3 réussie, scène `SCENE_CH02_SKIS_D_EMILE.md`) : Marcel offre « les skis d'Émile » vers **25 min** (joueur central ; 18 min au plus tôt, ≈ 30 min au plus tard) |
| Prix | **gratuit** (objet de l'histoire). Le ×2 à pied hors des pistes reste jusqu'à la motoneige (DEC-090) |
| Avance sur les courses | **88 min (rapide), 93 min (central), 103 min (prudent)** pour apprendre à skier sur ses propres pistes |
| Vitesse sur neige (studs/s) | plat (pas de patineur) **36** ; croisière en descente **55** ; maximum piste verte ou bleue **70**, rouge ou noire **80** |
| Montée raide | on marche skis à l'épaule (20, course 32) |
| Rappel à pied | marche 20, course 32, ×2 du début 40 (`Config/Movement`, codé) |

- Sur la neige, les skis vont aussi vite que le ×2 (plat 36, soit 90 % de 40) et plus vite en descente (55). Hors neige, le ×2 à pied est gardé (DEC-090).
- Valeurs pour `Config/Movement` (propriétaire : Lead, déjà reportées au lot G1) ; la scène existe : `docs/narrative/SCENE_CH02_SKIS_D_EMILE.md`.

**Écart avec la narration, tranché le 2026-12-09 : la narration a raison (≈ 25 min).** La v1 de ce document comptait la fin du chapitre 2 vers 36 à 41 min, une hypothèse d'avant DEC-049 / DEC-052 (chapitre 2 calé sur les sections 1 et 2 du télésiège d'Émile, ouvert à la fin du carnet). Recalcul sur le parcours central (`economy_upgrades_sim`) : carnet 12:41 ; sections 1 et 2 achetées à 14:04 et 16:05 ; rumeurs du guichet (2.2) finies 180 s après le carnet ; empreintes + cinématique + scène des skis ≈ 2 min → **18 min au plus tôt** si le joueur y va tout de suite. Le repère de la narration (`CHAPITRE_02_PREMIERS_CLIENTS.md` §1 : ≈ 12:41 → ≈ 25 min) compte le joueur qui construit d'abord ; au plus tard, 2.3 s'ouvre de toute façon avec la section 3 (26:27) → ≈ 30 min. Retenu : **18 / 25 / 30 min** (rapide / central / prudent).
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
- **Zones sans boules** (le lancer y est grisé) : intérieurs et comptoirs, files des remontées, mode construction, cinématiques et dialogues, **course en cours** (du départ à l'arrivée, pour tous les joueurs : courses équitables), personnages de l'histoire (Émile, Marcel, Léa : la boule fond avant de les toucher).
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
