# Étape « Embellir » des grands bâtiments du village (DEC-070)

Propriétaire : game-economy-designer · Relecteurs : lead-luau-developer (Config, sauvegarde), art-blender-artist (commande §5), ui-ux (menu du village) · Dernière mise à jour : 2026-12-08 · Statut : **v0.1, proposition** ; rien n'est codé dans `src/`.
Cadre : D1, D4, D11 (argent uniquement par les clients, aucun Robux), DEC-060, DEC-065 (24 Ko), DEC-068, DEC-070. Interface actuelle gardée.
Simulation (exécutée le 2026-12-08, Python 3 standard) : `PYTHONPATH=tools/validation py -3 -I -X utf8 tools/validation/economy_village_embellir_sim.py` : **20/20**. Scripts existants relancés sans changement : `economy_village_sim.py` 28/28, `economy_village_v2_sim.py` 23/23.

## 1. En bref (recommandation)
- **Forme** : une plaque « Embellir » **par bâtiment (ou famille de bâtiments), qui s'ouvre quand sa dernière étape est posée**. Elle se pose à côté de la plaque du bâtiment, ne compte pas dans les 25 plaques ni dans les 3 offres, et **ne bloque rien** (le lotissement 1 s'ouvre toujours aux 25 plaques).
- **7 plaques proposées**, 12 500 € au total (21 % du village), effet **beauté +3 et clients +0,5 %** chacune (+3,5 % au total), XP « décor » (5 %).
- **Prix** = **1 minute de recette** au moment où la plaque s'ouvre (arrondi à 50 €), de 1 300 € à 2 300 €.
- **Calendrier central (30 %)** : village complet **2 h 56 -> 3 h 10** (+14 min) ; lotissements **5 h 08 -> 5 h 19** ; grand chalet inchangé (6 h 08, autre porte-monnaie) ; premier Embellir (Gare) à **1 h 39**, dernier (Auberge) à **3 h 13**.
- **Sauvegarde** : nouveau champ `ve` (12 bits réservés, 7 utilisés), +10 octets : pire cas **19 944 sur 24 576**.

## 2. Bâtiments concernés (liste ouverte, priorité proposée)
Critères : bâtiment grand ou vu souvent, silhouette cubique, modèle déjà livré (`assets/models/village`). Le créateur enverra des photos : elles remplacent ou complètent cette liste (5 bits de `ve` sont réservés).

| Prio | Id (≤ 16 car.) | Bâtiment(s) | S'ouvre après | Pourquoi |
|---|---|---|---|---|
| P1 | `TrimInn` | Auberge (56 × 40 studs) | `Inn3` (n° 25, la finale) | le plus grand volume, cinématique « Le village renaît » |
| P1 | `TrimStation` | Gare (64 × 28) | `Station3` (n° 14) | 1re vue du joueur à l'arrivée du train |
| P1 | `TrimResto` | Restaurant (40 × 32) | `Resto2` (n° 18) | grand volume, terrasse |
| P1 | `TrimLodges` | 3 chalets d'hôtes (24 × 24) | `Lodge3` (n° 15) | le plus répété, très cubique ; une plaque pour les 3 |
| P2 | `TrimRink` | Patinoire (chalet des patins) | `Rink2` (n° 21) | grand, guirlandes déjà prévues |
| P2 | `TrimShops` | 3 boutiques + café (4 bâtiments) | `Shop3` (n° 19) | rue principale ; une plaque pour les 4 |
| P2 | `TrimIgloo` | 3 igloos + bar de glace + 2 igloos | `Igloo2` (n° 24) | peu cubique : lumières et neige seulement |
| P3, à décider avec les photos | `Trim…` | poste de secours, porte du village, maisons endormies (12) et de lotissement (36) | — | les 48 maisons coûteraient ~17 000 triangles (hors budget : voir §4) |

Hors liste : fontaine, sapin, kiosque, lampadaires (déjà non cubiques). Règle de famille : la plaque décore **tous** les bâtiments de la famille, présents et futurs ; elle s'ouvre à la **dernière** plaque de la famille (« fin de construction »).
Bits de `ve` dans l'**ordre d'ouverture central** (jamais réordonner) : 0 `TrimStation`, 1 `TrimLodges`, 2 `TrimResto`, 3 `TrimShops`, 4 `TrimRink`, 5 `TrimIgloo`, 6 `TrimInn`, 7 à 11 réservés.

## 3. Forme dans l'économie : pourquoi « une plaque par bâtiment » et pas « après le village »
| | A. une plaque dès la dernière étape (**recommandé**) | B. lot de plaques après le village complet (comme DEC-068) |
|---|---|---|
| Ressenti | le bâtiment fini devient beau tout de suite ; 7 petites satisfactions réparties de 1 h 39 à 3 h 13 | tout le village reste cubique jusqu'à 2 h 56, puis on enchaîne |
| Retard du village / des lotissements | +14 min / +11 min | 0 / selon l'ordre (lotissements d'abord : +11 min aussi) |
| Complexité | un 2e champ `ve` + une section « Embellir » dans le menu | idem |
| Lien avec la demande du créateur | oui (« fin de construction ») | non |

Aucune des deux ne casse le rythme. A l'emporte parce qu'elle répond à la demande. Alternative écartée : étendre `vl` aux bits 6 à 17 (même coût en octets, mais l'assainissement de `vl` écarte les bits ≥ 6 et on mélangerait deux sens) ; `vg` n'a plus que le bit 31, inutilisable (`bit32`).
**Sauvegarde** : `ve` entier, bit n = Embellir n, schéma +1 (migration `ve = 0`, aucun gain rétroactif, garde contre la re-migration comme `vl`). Assainissement : valeur illisible -> 0, bits ≥ 12 écartés ; un Embellir dont le bâtiment n'est pas fini est **gardé** (on ne retire jamais un achat) et signalé. `vg` et `vl` ne changent pas. Taille : `,"ve":4095` = 10 octets au pire ; 19 926 (DEC-065) + 8 (`vl`) + 10 = **19 944 octets**, marge 4 632 ; le Lead refait la mesure avec les champs de la V1.
**Réseau et règle D11** : achat par la Remote existante `PadBuy` (plaque `Pad_Village_<Id>`), mêmes contrôles serveur que les lotissements (profil chargé, bâtiment fini, personnage à 12 studs, prix lu dans la Config, état avant argent). Argent débité seulement au serveur ; **aucun Robux, aucun effet payant** ; jouable seul (D1).

## 4. Prix, effet et équilibre (simulation centrale, 30 % des recettes dans le porte-monnaie du village)
| Embellir | S'ouvre (central) | Prix | = minutes de recette | Acheté (moins cher d'abord) |
|---|---|---|---|---|
| `TrimStation` Gare | 1 h 36 | 1 300 € | 0,98 | 1 h 39 |
| `TrimLodges` Chalets | 1 h 46 | 1 400 € | 0,97 | 1 h 49 |
| `TrimResto` Restaurant | 2 h 08 | 1 650 € | 0,96 | 2 h 11 |
| `TrimShops` Boutiques, café | 2 h 18 | 1 750 € | 0,96 | 2 h 21 |
| `TrimRink` Patinoire | 2 h 35 | 1 900 € | 0,94 | 2 h 38 |
| `TrimIgloo` Igloos | 3 h 00 | 2 200 € | 0,95 | 3 h 03 |
| `TrimInn` Auberge | 3 h 10 | 2 300 € | 0,94 | 3 h 13 |
| **Total** | | **12 500 €** | | 21 % du village, 6,5 % des trois postes (village + lotissements + Embellir) |

- **Effet** : beauté du village +3 (valeur écrite, non branchée comme celle de la fontaine, DEC-043 lot 1) et **clients +0,5 %** (facteur du taux d'arrivée, comme les lotissements). Ni commerce, ni satisfaction, ni patience. XP « Step » (5 % du niveau) : 3,35 -> 3,70 niveaux pour tout le village.
- **Rentabilité** : 1 minute de recette pour +0,5 % = **190 min**. Plus lente que toute plaque du village (12 à 105 min), plus rapide que les lotissements (~650 min) : un placement de milieu de partie, jamais le meilleur.
- **Pas de stratégie dominante** (recettes cumulées à 6 h, effets en plus de la courbe) : « moins cher d'abord » = « Embellir dès qu'ouvert » = 1 270 269 € ; « Embellir tout à la fin » 1 262 590 € (écart 0,6 %) ; sans Embellir 1 247 136 € (Embellir ajoute +1,2 à +1,9 %, jamais négatif).
- **Effets cumulés** : clients du village 33 % + 3,5 % = 36,5 % (≤ 40 %) ; nouveaux bonus (lotissements 6 + étoiles 3 + Embellir 3,5) = 12,5 % (plafond proposé 12,5 %, ancien plafond 9 % de DEC-068 relevé de 3,5 points).
- **Autres profils** : prudent 25 % village 3 h 49 -> 4 h 11 (+21 min) ; rapide 30 % 2 h 33 -> 2 h 44 ; pressé 100 % 1 h 40 -> 1 h 47 (lotissements 2 h 47 -> 2 h 53). Les 5 premiers écarts du village (2,1 / 2,5 / 3,1 / 3,4 / 3,6 min) ne bougent pas ; le plus grand écart entre deux achats (lotissement 6) passe de 32,0 à 30,9 min.
- **Budget d'affichage** : plaque Embellir = 1 plaque visible de plus au plus (jamais plus de 2 ouvertes en même temps dans le déroulé central).
- **Triangles** : Embellir +17 700 ; village + lotissements 189 232 -> **206 932** ; plafond proposé **210 000** (demande au Lead / QA de mesurer sur PS5, repli : détails coupés au-delà de 200 studs). Plafond par bâtiment, étapes comprises : 13 000 -> **16 000** (l'auberge passe à 15 500).

## 5. Commande à l'Art (art-blender-artist)
Règles communes : modèle **additif** `MET_Village_<Nom>_Trim`, **même origine que le bâtiment** (centre de l'emprise, au sol, façade vers -Z) et même repère que les étapes, rien du bâtiment n'est remplacé ; nommé en `_Trim`, maillages fusionnés (≤ 3 MeshPart par modèle, ≤ 30 instances en tout pour le village) ; **lumières en Neon `#FFB65C`**, aucun PointLight de plus (plafond 24 du village) ; neige = maillage blanc posé sur les rebords ; aucun texte modélisé ; réaliste stylisé premium (Art Bible), cartes PBR séparées (DEC-033). Pour casser l'aspect cubique : au moins 3 éléments saillants de ≥ 1 stud hors du volume, la ligne de toit rompue (lucarne, pignon, cheminée, débords), et deux plans de profondeur sur chaque façade. Planche de contrôle avant / après par bâtiment, même angle. Apparition à l'achat : les détails sortent en 0,4 s (`AppearSeconds`), guirlandes allumées de bas en haut, rien d'autre côté code.

| Modèle | Ce qu'on ajoute | Triangles | Exemplaires |
|---|---|---|---|
| `MET_Village_Inn_Trim` | balcons filants en bois sur 3 faces, garde-corps découpés ; volets à lamelles aux fenêtres ; 2 lucarnes ; chevrons apparents et débords de toit ; 2 cheminées de pierre ; guirlande d'ampoules sous l'avant-toit ; neige sur toit, balcons et appuis (`Lights_Inn_*`) | 3 500 | 1 |
| `MET_Village_Station_Trim` | frises de bois chantournées aux avant-toits, auvent de quai à poteaux sculptés, lanternes de quai, cadre d'horloge en pierre, guirlande sous la verrière, neige sur le toit et les bancs | 2 400 | 1 |
| `MET_Village_Resto_Trim` | volets, jardinières sous les fenêtres, auvent de la terrasse avec poteaux, lanterne d'entrée, pignon à encorbellement, neige sur la cheminée et la terrasse, guirlande | 1 800 | 1 |
| `MET_Village_Lodge_Trim` | volets à lamelles, petit balcon en façade, lucarne (2 variantes de toit), pignon débordant, guirlande de porche, neige sur les rebords, pile de bois | 1 200 | 3 |
| `MET_Village_Rink_Trim` | guirlandes d'ampoules (2 lignes), mâts à fanions, auvent des patins avec chevrons, bancs de bord, neige sur le toit et le rebord de la glace | 1 500 | 1 |
| `MET_Village_Shop_Trim` | auvent à lambrequin (3 couleurs de toile), jardinières, volets, enseigne en fer forgé (sans texte), neige sur l'auvent | 700 | 3 |
| `MET_Village_Cafe_Trim` | auvent et lambrequin, guirlande de terrasse, jardinières, neige sur les parasols | 900 | 1 |
| `MET_Village_Igloo_Trim` / `_IceBar_Trim` | anneau de lumières à l'entrée, bloc de glace sculpté en frise, neige soufflée ; bar : rangée de bougies de glace | 300 / 400 | 5 / 1 |
| **Total** | | **17 700** | |

Planche pour les P3 (maisons) : un seul modèle `MET_Village_House_Trim` ≤ 350 triangles serait nécessaire (48 x 350 = 16 800, hors budget) : à décider avec les photos du créateur.

## 6. Critères d'acceptation (testables)
- [ ] Config : 7 Embellir, ids ≤ 16 caractères, prix entiers multiples de 50 € et croissants dans l'ordre des bits, effet clients 0,5 % et beauté 3 ; la simulation `economy_village_embellir_sim.py` passe (20/20) après tout changement de prix.
- [ ] Un Embellir n'est achetable que si la dernière plaque de son bâtiment est possédée, une seule fois, avec le prix de la Config ; sinon refus serveur sans débit.
- [ ] Le lotissement 1 s'ouvre aux 25 plaques, avec ou sans Embellir ; aucun Embellir n'occupe une des 3 offres du village.
- [ ] Migration : `ve = 0` sur une sauvegarde existante, aller-retour exact de 0 à 4095, re-migration refusée, pire cas < 24 576 octets (`SaveV8.spec`) ; `vg` et `vl` inchangés.
- [ ] Effet visible en moins de 10 s après l'achat (détails sortis, lumières allumées) ; plus de plaque une fois acheté.
- [ ] Triangles : chaque `_Trim` ≤ son budget (§5), village complet avec lotissements et Embellir ≤ 210 000 ; aucun PointLight ajouté.
- [ ] Aucun Robux, aucun effet hors clients, jouable seul (D1, D11).

## 7. Questions pour le créateur (à trancher avec ses photos)
1. **Quels bâtiments** : la liste P1/P2 (7 plaques) te convient-elle, ou veux-tu en ajouter (poste de secours, maisons) selon tes photos ?
2. **Chalets et boutiques plus tôt ?** Avec « fin de construction », les chalets restent unis jusqu'à 1 h 46 et les boutiques jusqu'à 2 h 18. On peut ouvrir ces deux plaques dès la 1re maison de la famille, pour un prix plus bas (~700 €). Recommandation : attendre tes photos, puis décider (changement simple, même total).
3. **Plaques en plus ou en moins** : accepté de relever le plafond de triangles à 210 000 et le plafond de bonus de clients à 12,5 % ?

## 8. Hors périmètre
Embellir par choix de style (palettes) ; décors libres ; tout produit Robux (D11) ; boutique (feu vert du propriétaire absent).
