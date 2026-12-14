# Économie DEC-172 : le joueur moyen, moment par moment

Dernière mise à jour : 2026-12-14. Auteur : game-economy-designer. Statut : **simulation exécutée localement** ; la Config `EconomyMult.luau` correspond à ce document (contrôle R5), non vérifié en jeu.
Commande : `py -3 -I -X utf8 tools/validation/economy_multiplicative_sim.py` (valeurs : `src/shared/Config/EconomyMult.luau`) ; les variantes ci-dessous : option `--lisser` (la Config ne change pas, pas de `--write`).

**Version retenue : A, chemin réel du télésiège** (DEC-178, choix du créateur du 2026-12-14, 9 h 09) : le carnet ouvre le palier 1, la 2e piste puis la pose du télésiège (120 000) puis ses sections sont des achats dans l'ordre jouable. Les chiffres ci-dessous sont ceux de cette version (14,6 k €/s à 17 min, 1,4 Md €/s à 1 h, fin à 1:24:34). Elle remplace l'ouvreur « 1re section à 7:50 » du lot 0 bis, inatteignable dans le jeu.

**Version D(a)** (DEC-173, choix du créateur du 2026-12-13) : plafonds d'argent actuels, un achat toutes les 30 s et remboursé en 4,5 min après 1 h, **contenu fini vers 1 h 25**. La renaissance et la grande montagne viendront plus tard. Config générée : `src/shared/Config/EconomyMult.luau` (7 paliers : les 4 de DEC-171, puis 3 paliers de 12, 12 et 10 achats ; contrôle R5 vert). `SpendFactor` reste à 2. Les sections « Lisser le passage d'1 h » et « Variante D » plus bas sont l'historique du choix ; le grand tableau « moment par moment » plus bas est celui de l'ancienne version (3 h 30).

## Version retenue A (D(a) avec le chemin réel du télésiège) : le joueur moyen, de 5 min à 1 h 25

1. **Jusqu'à 1 h, rien ne change** : 14,6 k €/s à 17 min, 1,4 Md €/s à 1 h, un achat toutes les 11 à 19 s, remboursé en 3 à 4,7 min.
2. **Après 1 h, le rythme reste rapide** : un achat toutes les 30 s environ, remboursé en 5 min au plus (4,8 min en médiane), mais **chaque achat double presque la recette toutes les 3 minutes** : en 25 minutes, de 1,4 Md à 322 Md €/s.
3. **Tout est acheté à 1 h 25** (joueur moyen ; 1 h 08 pour le rapide, 1 h 40 pour celui qui améliore peu) ; après, il n'y a plus rien à acheter, jusqu'à la renaissance ou la grande montagne.

## Lot 0 bis (13/12) : les vrais objets, et ce qui a été décidé

Le Lead a mesuré la vraie base du jeu : elle monte de **x37** du carnet à « tout acheté » (pas x12), mais seuls 187 achats sur 437 la font monter ; 250 n'ont aucun effet de base. Le générateur donne donc **un objet réel à chaque rang** de l'échelle de prix D(a) et règle son bonus objet par objet : bonus = (gain visé / croissance de base de l'objet) - 1, jamais négatif. Un objet qui fait déjà monter la recette de 12 % n'ajoute presque rien en bonus ; un objet sans effet de base porte tout le bonus. Résultat : 14,6 k €/s à 17 min, 1,4 Md €/s à 1 h, fin à 1:24:42, comme avant.

1. **Ouvreurs (remplacés le 14/12 par l'option A : le palier 1 s'ouvre par CARNET, voir plus bas)** : palier 1 = 1re section du télésiège (`UP:Chair/Sections#1`), palier 2 = 2e section (`#2`), palier 3 = 3e section (`#3`), palier 4 = fondation du gros oeuvre (`GC:Ground`), palier 5 = toit (`GC:Roof`), palier 6 = salon (`GC:Lounge`), palier 7 = suite (`GC:Suite`). **Deux changements par rapport à la proposition du Lead** : le palier 2 s'ouvre par la 2e section et non la 3e (la 3e porte à elle seule x1,77 de base : le saut du palier 2 serait inférieur à 1) ; le palier 4 s'ouvre par `GC:Ground` et non par la porte du village (`VIL:Gate` demande 1 000 clients ; le joueur moyen n'en a que ~790 à 39 min). La porte du village devient un achat du palier 4, `GC:Found` et `GC:Frame` des achats du palier 3.
2. **16 objets à portes de 15 k à 65 k clients** (12 niveaux de commerces du village, école et hôtel niveau 2) : **hors échelle**, ni clé ni bonus, prix et portes inchangés. Un joueur n'y arrive pas en 1 h 25. Un cas reste possible : **15 de ces objets font monter la base de x1,33 au total** s'ils sont achetés après la fin à leur prix actuel (le seizième ne la fait pas monter). C'est un petit cadeau de fin de partie, pas un trou (contrôle R8).
3. **Apparences (2 versions pour 24 cibles) et styles de l'après-chalet** : **pas de clé**, donc pas de bonus ; ils restent cosmétiques et achetables hors échelle. Même chose pour les constructions libres de pistes et la dameuse. Le +3,8 % de beauté de ces objets n'est pas compensé.
4. **Carnet** : reste **gratuit** et sans bonus propre ; le palier 1 s'ouvre à 7:50 quand le joueur achète la 1re section du télésiège (43,2 k).
5. **Hôtel** (3 flocons du Guide, 6 000 clients) : placé au palier 6, jamais avant 1:10:00.
6. **À signaler au Lead** : (a) le bonus affiché dans l'interface est celui de la clé (`Gains`) ; pour un objet qui monte aussi la base, l'effet réel est plus fort que le bonus (le panneau d'accueil du début donne +12 % de base et 0 % de bonus). (b) Le test R4b (la recette de base avant bonus doit rester sous 50 % du plafond hors ligne `MaxOfflineRefCents`, 1,5 M par minute) **passe pour l'échelle** (595 k, 40 %), mais si un joueur achète aussi les 15 objets à portes, la base complète fait 1,08 M par minute (72 % du plafond ; 36 % avec un plafond de 3 M). Pas de blocage aujourd'hui ; à décider par le Lead avant d'ouvrir les 16 objets (fichier `Limits.luau`). (c) `base_curve_dec173.revenue` donne un résultat qui dépend de l'ordre d'itération de `owned` (plaques de commerce qui s'écrasent) : à trier côté Lead.

## Le vrai chemin du télésiège : option A retenue (DEC-178, 14/12), Config écrite

Dans le jeu, le télésiège ne se pose qu'après une **2e piste** (objectif « Accueille 100 skieurs », puis tracé à environ 8 000), coûte **120 000** de pose, et seulement ensuite viennent ses 3 sections. La Config écrite le 13/12 (ouvreur du palier 1 = 1re section à 7:50) est donc inatteignable. Commande : `py -3 -I -X utf8 tools/validation/economy_multiplicative_sim.py --chaine` (ne change ni la Config ni le code de sortie).

**Option A (retenue par le créateur, écrite dans `EconomyMult.luau`) : le carnet ouvre le palier 1, comme dans le tableau vu par le créateur.**
1. Le carnet (gratuit, fin du Réveil) donne le saut à 6:20. Juste après : la 2e piste (8 000, achat hors échelle, sans clé : base x1,26) ; le palier 1 devient 21 achats dont la **pose du télésiège au rang à 129 000** (le prix réel est 120 000) puis la **1re section au rang à 147 000** ; la 2e section ouvre le palier 2 à 16:02 (665 k), la 3e le palier 3 à 25:11. Atteignable : le 100e skieur arrive avant le carnet et le palier 2 s'ouvre à la même heure qu'avant (16:03).
2. Ce qui change dans le palier 1 : le saut tombe à x1,56 (la 2e piste apporte déjà x1,26 de base) et l'écart entre achats passe de 19 s à 22,6 s, parce que le carnet gratuit avançait tout de 90 s (sans ce réglage : 23,4 k €/s à 17 min). Remboursement médian du palier 1 : 3,9 min (limite 4).
3. Résultat, joueur moyen : **14,6 k €/s à 17 min, 1,4 Md €/s à 1 h, fin à 1:24:34, remboursement 4,8 min après 1 h, un achat toutes les 28 s**. R1 à R9 et R5 passent (10 sur 10), aucun seuil desserré (D9 : le prix 0 n'est admis que pour l'ouvreur gratuit du palier 1, au plus un) ; D7b et D8 de DEC-171 échouaient déjà.

**Option B (écartée) : le palier 1 s'ouvre par la 1re section (43,2 k) après le vrai chemin.** Il s'ouvre alors à **11:06** et le joueur n'a que **6,1 k €/s à 17 min** (1 h : 694 M €/s, fin 1:27:57) : la pose à 120 000 avant tout bonus coûte plus de 3 minutes. Cible de 17 min manquée : non retenue.

**Ce que la Config écrit pour A** : `Opener = "CARNET"` (lu par MultRules : fin du Réveil), pose du télésiège sous `LVL:Chair#1` (MultRules lit `level >= 1` du premier télésiège ; **`BUILD:Chair` ne marcherait pas** : il ne lit que les bâtiments, pas les remontées), `UP:Chair/Sections#1` achat du palier 1. La 2e piste n'a pas de clé (construction libre) ; sa base entre dans le saut. `OpenerPrice` du palier 1 = 0 (D9 adapté : le prix 0 est admis pour ce seul ouvreur). Limites : la 3e piste (+0,21 de base, construction libre, après le télésiège) n'est pas modélisée ; le gain de la 2e piste (+0,36) vient de l'inventaire du Lead, pas mesuré en jeu.

Estimations de la simulation (joueur glouton parfait) ; mêmes unités que plus bas (Md = milliard, Bn = mille milliards). « Entre deux achats » : moyenne sur ±30 s jusqu'à 10 min, ±1 min après. Depuis le lot 0 bis (13/12) chaque rang a un objet réel de l'inventaire du Lead (voir la section suivante).

| Moment | €/s | En poche | Entre deux achats | Remboursement | Ce qu'on achète (objets réels depuis le lot 0 bis) | Moment marquant |
|---|---|---|---|---|---|---|
| **5 min** | 283 | 1,1 k | 12 s | non calculé (plaques) | Plaques du début (arche, comptoir du café) : 2,6 k à 3,7 k | Léa arrive vers 6 min |
| **10 min** | 2,85 k | 17 k | 23 s | 3,9 min | Palier 1 (ouvert à 6:20 par **le carnet**, gratuit) : 2e piste, panneaux d'accueil, vin chaud, casiers, spot photo, location, petits décors ; 51 k à 67 k | Le carnet double la recette (x1,56 de saut, plus x1,26 de la 2e piste) |
| **17 min** | **14,6 k** | 154 k | 16 s | 2,8 min | Palier 2 (ouvert à 16:02 par **la 2e section du télésiège**, 665 k) : 171 k à 665 k | **Cible : 14 600 €/s à 17 min** ; télésiège posé (129 k) et 1re section (147 k) vers 13 min |
| **20 min** | 37,8 k | 486 k | 19 s | 3,2 min | Palier 2 : 525 k à 921 k | « Tout acheter » devient utile |
| **30 min** | 861 k | 9,6 M | 18 s | 3,8 min | Palier 3 (ouvert à 25:11 par **la 3e section**, 9,7 M ; puis fondations et charpente du grand chalet) : 11,8 M à 18,9 M | Le télésiège complet attire x1,8 de skieurs |
| **40 min** | 9,3 M | 25 M | 11 s | 3,0 min | Palier 4 (ouvert à 39:25 par **le gros oeuvre du chalet**, 421 M) : places, plaques du village, personnel, 85 M à 421 M | Le palier le plus long : 100 achats |
| **50 min** | 153 M | 698 M | 14 s | 3,9 min | Palier 4 : 1,7 Md à 2,6 Md (village, bar d'altitude, école, cafés, remontées) | x16 en 10 minutes |
| **1 h** | **1,4 Md** | 19 Md | 17 s | 4,8 min | Palier 4, fin : 20 Md à 29 Md | Dernier achat du palier 4 à 1:03 |
| **1 h 10** | 12,7 Md | 95 Md | 31 s | 4,8 min | Palier 5 (ouvert à 1:04 par **le toit du chalet**, 239 Md) : guichet, spa, cheminées ; palier 6 (**le salon**, 1,27 Bn) : verrière, hôtel | Le rythme tombe à 30 s : gros achats +8 à +11 % |
| **1 h 20** | 125 Md | 415 Md | 35 s | 4,4 min | Palier 7 (ouvert à 1:19 par **la suite du chalet**, 6,7 Bn) : refuge puis lac, 2,75 Bn à 10,6 Bn | Dernier palier |
| **1 h 25** | **322 Md** | 8,2 Bn | 35 s | 4,8 min | Palier 7, derniers achats : 9,2 Bn à 10,6 Bn | **Tout est acheté à 1:24:34** (le moyen) |

\* Fenêtres courtes autour d'un palier : la médiane de tout le temps après 1 h est de 4,8 min (limite 5 min). Plus gros prix : 1,06e13, solde maximal 37 % de 1e14 ; le solde atteint 1e14 environ 5 min après la fin du contenu s'il n'y a plus rien à acheter.

**Ce qui a été réglé pour faire tenir les contrôles** : le dernier palier compte 10 achats au lieu de 12. Avec 12, le solde saturait le plafond de 1e14 seulement 4,2 min après la fin (seuil : 5 min, écrit avant). C'est la proposition qui a bougé, jamais le seuil. Les contrôles D4, D5 et D6 de DEC-171 (fin à 3-6 h, pas de pente molle, marge sur 9e15) sont retirés : ils décrivaient l'ancienne cible (DEC-173). Restent en échec comme avant : D7b (« améliore peu » à 11,7 % du moyen à 1 h) et D8 (creux du palier 0 à 2:00).

## Lisser le passage d'1 h (3 variantes, en attente du choix du créateur)

**Le problème** (valeurs actuelles, joueur moyen) : un achat toutes les 16 s et un remboursement de 3,6 min avant 1 h, puis un achat toutes les 100 à 120 s et un remboursement de 25 à 90 min après. L'écart saute ×6,5 et le remboursement ×10,6 d'une demi-heure à l'autre. La cible de 17 min (14,6 k €/s) est gardée dans les 3 variantes (paliers 1 et 2 inchangés). Tout est estimé par simulation.

**Une règle qu'on ne peut pas contourner** : la recette ne peut pas dépasser 2,5e13 € par achat ni 1e14 € en poche. Si l'on rembourse vite, on arrive vite au bout du contenu ; si l'on veut un contenu long, il faut des remboursements longs. Lisser veut donc dire : soit des remboursements qui s'allongent doucement, soit un contenu plus court.

| | Actuel | **A, rampe** | **B, petits gains** | **C, gros achats** |
|---|---|---|---|---|
| €/s à 17 min | 14,6 k | 14,6 k | 14,6 k | 14,6 k |
| €/s à 1 h | 1,4 Md | **51,5 M** | 1,4 Md | 1,4 Md |
| €/s à 1 h 30 | 6,4 Md | 469 M | 6,5 Md | 30,4 Md |
| €/s à 2 h | 15,7 Md | 2,25 Md | 23,8 Md | 128 Md |
| Écart médian entre achats : 0-1 h / 1-1 h 30 / 1 h 30-2 h / 2 h-fin | 16 / 98 / 120 / 115 s | 20 / 40 / 60 / 91 s | 16 / 38 / 40 / 40 s | 16 / 86 / 147 s / fini |
| Remboursement médian : mêmes fenêtres | 3,6 / 25 / 66 / 90 min | 4,2 / 15 / 25 / 52 min | 3,6 / 53 / 65 / 94 min | 3,6 / 8 / 11 min / fini |
| Fin du contenu (moyen) | 3 h 31 | 3 h 37 | 3 h 17 | **1 h 47** |
| Marge sous 2^53 (10 min de recette finale) | ×85 | ×262 | ×102 | ×117 |
| Solde max des 4 profils / 1e14 | 50 % | 13 % | 23 % | 36 % |
| Pire saut d'un écart à l'autre / du remboursement | ×6,5 / ×10,6 | **×1,4 / ×1,9** | ×2,3 / **×11,6** | **×5,9** / ×2,0 |
| R1 (cible d'origine complète) | OK | ÉCHEC (1 h) | OK | ÉCHEC (fin) |
| R2 (prix et solde) / R3 (64 pastilles par ligne) | OK / OK | OK / OK | OK / OK | OK / OK |
| Pas de cassure (V2) | ÉCHEC | **OK** | ÉCHEC | ÉCHEC |

**A, rampe** : les écarts passent doucement de 15 s à 90 s et les remboursements de 4 à 60 min, du palier 3 au palier 9. Plus de marche, mais le joueur gagne moins vite : 51 M €/s à 1 h au lieu de 1,4 Md. Le contenu dure à peu près pareil (3 h 37) et la recette finale est plus basse (57 Md €/s), donc la mise à jour garde plus de marge.

**B, petits gains** : on garde un achat toutes les 40 s après 1 h, mais chaque achat rapporte 3 fois moins (1,2 % au lieu de 3,5 % au palier 5). L'écart ne saute plus, **le remboursement saute toujours** (3,6 puis 53 min) : le joueur ne voit pas de marche dans le rythme mais voit le prix monter sans que ça rapporte. 374 achats d'après le carnet (contre 264) : à la limite des lignes (63 par ligne sur 6).

**C, gros achats** : après 1 h, 15 achats seulement mais de +15 à +25 %, remboursés en 8 à 12 min. Le remboursement est lisse, **mais le contenu est fini à 1 h 47** et le grand écart (16 s puis 86 s) reste. Seule la montagne en mise à jour la rallongerait.

**Ma recommandation : A.** C'est la seule variante qui passe le contrôle « pas de cassure », avec les mêmes marges de sécurité et le même nombre de lignes. Le prix à payer est assumé : le premier palier de 1 h est moins spectaculaire (51 M €/s au lieu de 1,4 Md), c'est le 17 min (14,6 k €/s) qui reste la vitrine. Si le créateur tient aux 1,4 Md à 1 h, la seule voie est B, avec sa marche de remboursement.

Seuils des contrôles écrits avant l'exécution (`D172` et `DV` dans le simulateur, jamais desserrés) ; les 3 variantes ont été réglées par essais avant de lire les contrôles. R1 échoue forcément pour A et C : lisser change le 1 h ou la fin.

## Variante D : remboursement de 5 min au plus après 1 h (demande du créateur)

**Règle de la variante** : paliers 1 à 4 inchangés (14,6 k €/s à 17 min, 1,4 Md €/s à 1 h). Après 1 h : un achat toutes les 30 s, chaque achat +11 % et remboursé en 4,5 min, un saut ×1,5 à chaque palier (12 achats, ouvreur à 1,5 min de recette). Simulation du joueur moyen ; option `--lisser`, la Config ne change pas.

**Le résultat en une phrase : ce rythme brûle le contenu très vite**, parce que la recette double toutes les 3 minutes environ. Les plafonds d'argent arrivent donc 25 à 40 minutes après 1 h.

| | (a) plafonds actuels (prix 2,5e13, poche 1e14) | (b) plafond relevé à 9e15 | (c) renaissance, 5 boucles sur les plafonds actuels | (c) renaissance sur 9e15 |
|---|---|---|---|---|
| Paliers ajoutés après le palier 4 | 3 | 5 | 2 par boucle | 4 par boucle |
| **Fin du contenu** (moyen) | **1 h 26** | **1 h 41** | 1 boucle = 78 min (8 min de début + 70) ; 5 boucles ≈ **6 h** | boucle de 85 min (93 min la 1re) ; 5 boucles ≈ **7 h 10** |
| €/s à 1 h / 1 h 30 / 2 h | 1,4 Md / 397 Md / 397 Md (fini) | 1,4 Md / 1,12 Bn / 11,2 Bn (1 Bn = mille milliards) | idem (a) | idem (b) |
| Écart médian entre achats après 1 h | 28 s | 28 à 32 s | 28 s | 28 à 32 s |
| Remboursement médian après 1 h | 4,8 min | 4,6 à 4,8 min | 4,8 min | 4,6 à 4,8 min |
| Multiplicateur par boucle | sans objet | sans objet | **×1,78 au plus** | **×2,18 au plus** |
| 2^53 sur 5 boucles | sans objet | tient (plus gros prix : 4 % de 2^53) | **tient** : plus gros prix de la boucle 5 = 0,28 % de 2^53 (c'est le plafond 1e14 qui limite) | **tient** : 17,5 % de 2^53 (limite 25 %) |
| Contrôles de la variante | tous OK | tous OK | OK | OK |

Dans les cas (a) et (b), une fois le contenu fini, la recette ne bouge plus (c'est la valeur de la dernière colonne).

**À propos du multiplicateur de renaissance** : pour garder 5 min de remboursement, les prix doivent monter aussi vite que les gains. Alors **n'importe quel multiplicateur** garde 5 min ; seule la limite d'argent borne sa valeur (×1,78 ou ×2,18 pour 5 boucles). Revers : si les prix suivent, le joueur ne se sent pas plus fort. Si les prix ne suivent pas, le remboursement tombe à 5 ÷ M minutes et les boucles raccourcissent. Une renaissance doit donc offrir autre chose (décors, apparences, titres, nouveau contenu) en plus du chiffre. Hypothèse : le palier 0 (les 8 premières minutes) n'est pas rejoué.

**Mon avis** :
1. Avec ce rythme, la voie qui donne le plus de temps de jeu est la **renaissance** (6 à 7 h pour 5 boucles) ; relever le plafond à 9e15 ne donne que **15 minutes** de plus (1 h 26 → 1 h 41), parce que la recette double toutes les 3 minutes.
2. Coût en code : (a) presque rien (des paliers en données, déjà dans le plan) ; (b) une nouvelle version de schéma, `MaxCents` à 9e15, test d'aller-retour JSON, gardes d'argent à revoir, accord du créateur ; (c) un compteur de renaissances sauvegardé (donc une version de schéma), la remise à zéro des achats, l'échelle des prix dans `MultRules.PriceFor`, l'interface, les gardes, plus les tests : environ 2 lots du Lead et 1 d'interface.
3. Je recommande (c) sur les plafonds actuels : 6 h de jeu, 2^53 respecté, pas de plafond à relever, à condition de donner à la renaissance des récompenses qui se voient. Sinon, la variante A (rampe) garde 3 h 37 sans renaissance.

## En 3 lignes (ancienne version DEC-171)

1. **Pendant la 1re heure, le joueur moyen achète toutes les 11 à 19 secondes** ; chaque achat se rembourse en 3 à 4 minutes et fait grimper les euros par seconde de plus en plus vite : 14 600 €/s à 17 min, **1,4 milliard €/s à 1 h**.
2. **Après 1 h, il n'y a plus que 5 gros paliers** (un toutes les 30 minutes) avec des petits achats toutes les 2 minutes à peu près ; les achats se remboursent en 1 à 2 heures.
3. **Tout le contenu du lancement est acheté vers 3 h 30** (2 h 50 pour un joueur rapide, 4 h 10 pour celui qui améliore peu) ; ensuite il n'y a plus rien à acheter, en attendant la grande montagne en mise à jour.

## Comment lire les chiffres

- Joueur moyen = celui qui achète dès qu'il peut (c'est le « central » des simulateurs). **Tous les chiffres viennent de la simulation : ce sont des estimations**, pas des mesures en jeu.
- Unités : k = mille ; M = million ; **Md = milliard** ; **Bn = mille milliards**. Les €/s sont ceux affichés (Fête, boosts, pourboires et car doré ne sont pas comptés).
- « En poche » = l'argent que le joueur a juste à ce moment-là, avant son prochain achat. « Entre deux achats » = moyenne sur une fenêtre autour du moment (30 s de chaque côté jusqu'à 10 min, 1 min jusqu'à 1 h, 10 min après). « Remboursement » = médiane du prix divisé par les €/s que l'achat ajoute.
- « Ce qu'on achète » : avant le carnet, ce sont les **plaques** de l'ordre conseillé (`EconomyNewStart.Order`). Après le carnet, le tableau dit le **palier** et le nombre d'**achats** ; **quel objet précis** (quelle amélioration, quel bâtiment) correspond à chaque achat n'est pas encore décidé : c'est le travail suivant (voir « Ce qui manque »).
- Calage : la recette réelle du jeu monte aussi avec les arrivées de skieurs (environ ×12 entre le carnet et le plateau). Les gains des achats ont été réduits d'autant pour que le total retombe sur la cible. Cette croissance de ×12 est une **hypothèse** : à mesurer en jeu.

## Le tableau de l'ancienne version DEC-171 (3 h 30, remplacée par D(a))

| Moment | €/s | En poche | Entre deux achats | Remboursement | Ce qu'on achète | Moment marquant |
|---|---|---|---|---|---|---|
| **5 min** | 283 | 1,1 k | 12 s | non calculé (plaques du début) | Plaques de l'arche et du début (vers Welcome6, Welcome7, comptoir du café) : 2,6 k à 3,7 k chacune | Léa (l'employée du guichet) arrive vers 6 min : la recette est déjà à 300 €/s |
| **10 min** | 2,14 k | 20,8 k | 18 s | 2,9 min | **Palier 1** (le carnet est acheté à 7:50) : 4 achats dans la fenêtre, 29 k à 43 k chacun | Le carnet ouvre le palier 1 : la recette double d'un coup (×2,08) puis monte à chaque achat |
| **17 min** | **14,6 k** | 49 k | 16 s | 2,7 min | **Palier 2** s'ouvre à 16:09 (ouvreur à 665 k) puis 6 achats de 171 k à 665 k | **Cible du créateur : 14 600 €/s à 17 min** (le jeu actuel fait 800) |
| **20 min** | 37,8 k | 214 k | 19 s | 3,2 min | Palier 2 : 6 achats de 525 k à 921 k | Un achat toutes les 19 s : « Tout acheter » devient utile |
| **30 min** | 861 k | 3,4 M | 18 s | 3,7 min | **Palier 3** (ouvert à 25:18, saut ×2) : 7 achats de 10,7 M à 18,9 M | La recette est passée au million en un quart d'heure |
| **40 min** | 8,8 M | 57 M | 11 s | 3,0 min | **Palier 4** s'ouvre à 39:32 (ouvreur à 421 M, saut ×1,67) puis 8 achats de 85 M à 421 M | Le palier le plus long : 100 petits achats, un toutes les 11 à 17 s |
| **50 min** | 144 M | 1,65 Md | 14 s | 3,9 min | Palier 4 : 9 achats de 1,6 Md à 2,6 Md | La recette est multipliée par 16 en 10 minutes |
| **1 h** | **1,4 Md** | 9,2 Md | 17 s | 4,7 min | Palier 4, fin : 7 achats de 19 Md à 27 Md | Fin de la phase « mitraillette » (le dernier achat du palier 4 est à 1:03) |
| **1 h 30** | 6,4 Md | 402 Md | 131 s | 61 min | **Palier 5** (1:05 à 1:34) : 7 achats de 660 Md à 1,1 Bn ; le **palier 6** s'ouvre à 1:36 | Changement de rythme : un achat toutes les 2 min, des gros paliers plutôt que des petits |
| **2 h** | 15,7 Md | 224 Md | 134 s | 73 min | Palier 6 : 7 achats de 1,7 Bn à 2,5 Bn ; **palier 7** à 2:07 | 15,7 Md €/s : 55 millions de fois la recette de 5 min |
| **2 h 30** | 35,8 Md | 909 Md | 125 s | 82 min | Palier 7 : 7 achats de 3,7 Bn à 5,7 Bn ; **palier 8** à 2:37 | Un saut ×1,6 ou ×1,7 toutes les 30 min |
| **3 h** | 81 Md | 8,9 Bn | 120 s | 102 min | Palier 8 : 6 achats de 8,8 Bn à 13,5 Bn ; **palier 9** à 3:05 (dernier) | Dernier palier du contenu du lancement |
| **3 h 30** | 174 Md | 10 Bn | 132 s | 144 min | Palier 9, derniers achats de 18,9 Bn à 24,9 Bn | **Tout est acheté à 3:31** : recette finale ≈ 176 Md €/s. Il ne reste que la mise à jour (grande montagne, sommet) |

## Ce qui est sûr, ce qui est estimé

- **Sûr (contrôles passés, 6 sur 6 de `economy_multiplicative_sim.py`)** : la recette réelle (base du jeu × bonus) retombe sur la cible : 14,6 k €/s à 17 min, 1,4 Md €/s à 1 h, contenu fini à 3 h 31, remboursement 3,0 et 3,7 min ; plus gros prix 2,49e13 sous le plafond de l'argent (1e14).
- **Estimé** : toutes les heures, les poches, les écarts, les remboursements (simulation d'un joueur glouton parfait). Un vrai joueur sera plus lent, surtout si la manette lui fait perdre quelques secondes par achat.
- **Pas tenu, gardé visible** : le joueur qui améliore peu fait 11,7 % du moyen à 1 h (seuil 15 %) ; le creux du palier 0 vers 2:00 (94 s sans achat) reste à vérifier en jeu.
- **Fragile** : si la base du jeu monte plus vite que prévu (plateau de skieurs atteint en 40 achats au lieu de 85), la recette à 17 min passe de 14,6 k à 924 k €/s ; s'il monte plus lentement (120 achats), elle tombe à 6 k €/s. Il faut **mesurer en jeu** la vraie courbe des arrivées avant d'allumer.

## Ce qui manque avant le code

1. Faire correspondre chaque achat de ce tableau à un objet réel du jeu (plaque, ligne d'amélioration, bâtiment, bloc du grand chalet) : c'est la suite du lot 0.
2. Mesurer en jeu la courbe de la base (arrivées et dépense) après le carnet.
3. `Limits.MaxOfflineRefCents` (1,5 M par minute) ne doit jamais voir la recette multipliée : l'attribut `IncomePerMinute` reste avant le bonus (consigne écrite dans `EconomyMult.luau`).
