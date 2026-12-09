# Paliers visuels achetés objet par objet (DEC-056, DEC-058)

Propriétaire : game-economy-designer · Relecteur : lead-luau-developer · Dernière mise à jour : 2026-12-07 · Statut : **proposée, v1.2** (v3 = 10 × v2 et exceptions confirmées par le créateur, 19h24 UTC ; PNJ réalistes dès le départ, sans plaque, DEC-058)
Cadre : DEC-056 (3 versions, achat objet par objet, sortie de neige) ; précision du créateur du 2026-12-07 (19h03 UTC) : **chaque passage de version s'achète par une plaque payante devant l'objet**, qui fait ressortir l'objet de la neige comme un achat. **DEC-058 : les PNJ (visiteurs et employés) sont réalistes dès leur arrivée ou leur embauche, sans plaque d'apparence.** D11 (argent des skieurs), DEC-043 (rythme constant), DEC-050 (plaques carrées, lueur verte), DEC-055 (remboursement). Aucun Robux : tout s'achète avec l'argent du jeu.
Simulation : `PYTHONPATH=tools/validation py -3 -X utf8 tools/validation/economy_visual_tiers_sim.py` (exécutée le 2026-12-07 après DEC-058, sans les 4 lignes PNJ : **10 contrôles sur 10 passent**).

## 0. En bref
- **3 versions** par objet : **1 = blocs** (greybox actuelle), **2 = bois et détails** (style du kit de la phase 3, couleurs de la palette, sans texture photo), **3 = réaliste** (niveau des lots P8 et P9, textures PBR).
- **Une plaque d'apparence** (payante) devant l'objet fait passer à la version suivante. L'objet s'enfonce dans la neige et ressort dans sa nouvelle version, avec le son et les pièces d'un achat.
- **Rien ne change pendant le Réveil** (0 à 12:41) : les plaques d'apparence apparaissent avec le carnet de Steve. Les 10 premières minutes restent identiques.
- **Prix** : version 2 de 10 à 150 €, version 3 = **10 × la version 2** (le créateur : « un peu moins long pour réaliste »). Simulé : toutes les versions 2 vers **29 min 30**, tout en réaliste vers **1 h 33** (scénario central, 17 objets et 34 plaques depuis DEC-058).
- **PNJ (DEC-058)** : visiteurs, Léa et chaque employé sont **réalistes dès le départ** (modèles P9). Ils n'ont **ni version 1, ni version 2, ni plaque d'apparence**.
- **Effet** : surtout visuel, plus un **petit bonus de beauté** (+4 au lieu par version, plafond 100 inchangé) et l'XP d'une pastille.
- **Techniquement** : une ligne « Apparence » de 2 pastilles dans les sous-améliorations existantes, pas un 2e système (§2.2).

## 1. Objets concernés et modèles à produire

**Exceptions, réalistes dès le départ** (pas de plaque d'apparence) :
- **La location de skis, à tous ses niveaux**. C'est la lecture retenue pour « le grand chalet » : c'est le seul chalet du Réveil, et il est déjà réaliste (niv. 1 `MET_Building_Rental_L1_V3`, niv. 2 `MET_Building_Rental_L2_V2`). Ses niveaux changent la taille du bâtiment (DEC-036), pas sa finition. Le niveau 3 (grand chalet de luxe, planche 31) sera fait directement en réaliste.
- **Le grand chalet du sommet** (D9, avancé avant l'alpha par DEC-057, spec `GRAND_CHALET.md` validée par DEC-059) : réaliste dès le 1er bloc. La précision de DEC-056 confirme que c'est **lui** le « grand chalet réaliste dès l'étape 1 ».
- **La dameuse** (véhicule déjà réaliste, importé, conduit par le joueur) : **confirmé par le créateur** (« garde la dameuse », 2026-12-07). **Marcel et Steve** (personnages des cinématiques, déjà réalistes) : confirmés par le Studio Director.
- **Tous les PNJ (DEC-058)** : visiteurs, Léa et chaque futur employé apparaissent **directement en version réaliste** (modèles P9), dès leur arrivée ou leur embauche. Aucune plaque d'apparence pour eux.
- **Hors périmètre pour l'instant** : les vestiges de Steve (ils ont déjà leur passage « ruine → restauré »), les pistes, la forêt et l'horizon (décor du monde, jamais acheté).

Légende : ✓ = existe (importé dans Studio sauf mention) ; **à faire** = à produire par l'Art.

| Objet | Clé | Version 1 (blocs) | Version 2 (bois et détails) | Version 3 (réaliste) | Ce que l'Art doit produire |
|---|---|---|---|---|---|
| Guichet de Steve | objet fixe `Counter` | ✓ greybox du serveur | ✓ kit `MET_Building_TicketBooth_A`, à recaler sur le comptoir et le tapis | à faire (planche 32) | v3 ; vérifier que la v2 du kit va avec le comptoir |
| Panneau d'accueil | objet fixe `WelcomeSign` | ✓ greybox | à faire | à faire | v2 et v3 |
| Téléski de Steve (gares, pylônes, perches) | objet `TBar` | ✓ repli greybox de `TrackModels` | ✓ kit lot 1 (`MET_Lift_StationBottom_A`, `StationTop_A`, `Pylon_A`, `TBar_*`) | à faire | v3 (4 pièces) |
| Vieille buvette | objet `Cafe` | ✓ greybox | ✓ kit `MET_Building_Cafe_L2` (avec cheminée), à accorder à la buvette de Steve | à faire | v3 ; avis sur la v2 du kit |
| Garage de la dameuse | objet `Groomer` | ✓ greybox | à faire (`MET_Building_GroomerGarage_A` attendu par le code, jamais livré) | à faire | v2 et v3 |
| Point photo, casiers à skis, piste de luge, stand de vin chaud | objets (B6) | ✓ greybox | à faire (le plus simple : partir des modèles P8, sans textures photo, détails réduits) | ✓ P8 (importés, branchés) | v2 des 4 |
| Télésiège de Steve, une fois réparé | objet `Chair` | ✓ greybox des vestiges | à faire | à faire (planches 27, 28, 05, 06) ; siège P7 ✓ | gares et pylône v2 et v3 |
| Sapins (petit sapin) | genre `FirSmall` | ✓ greybox `Tree` | ✓ kit `MET_Tree_Fir_S` | à faire | v3 |
| Bancs | genre `Bench` | ✓ greybox | ✓ kit `MET_Decor_Bench_A` | à faire | v3 |
| Fanions | genre `Bunting` | à faire (genre neuf de B2) | à faire | à faire | v2 et v3 (v1 en blocs : Lead) |
| Lanternes | genre `Lamp` | ✓ greybox | ✓ kit `MET_Decor_Lamp_A` | à faire | v3 |
| Luges en bois, mâts et drapeaux, transats et parasols | genres `SledWood`, `FlagPole`, `Deckchair` | blocs à faire (aujourd'hui une simple boîte de repli : Lead) | ✓ kit | à faire | v3 des 3 |
| Autres décors du kit (grand sapin, sapin enneigé, râtelier, borne, bonhomme de neige, tas de bois, arche) | genres | blocs à faire (Lead) | ✓ kit | à faire | v3, plus tard (après les objets du Réveil) |
| Léa, puis chaque employé | employé | **aucune** (DEC-058) | **aucune** (DEC-058) | ✓ P9 Léa (branchée au guichet, commit 2984cd7) | modèle réaliste des futurs postes seulement |
| Visiteurs (tous) | global `Visitors` | **aucune** (DEC-058 ; blocs gardés seulement en secours si un modèle manque) | **aucune** (DEC-058) | ✓ P9 skieur, enfant, touriste, expert (branchés, commit 2984cd7) | rien |

**Conséquence visible au prochain test** : les objets qui montrent déjà un modèle de l'Art à leur construction (petits endroits P8, décor du kit, téléski du kit) **sortiront d'abord en blocs**. C'est voulu par DEC-056 : la station montre l'avancée du joueur.

Définition des versions pour l'Art (à confirmer dans l'Art Bible) : la v2 garde la silhouette de la v3, avec des couleurs de la palette, les matériaux Roblox (bois, pierre) et des détails modélisés simples, environ la moitié du budget de triangles de la v3. La v3 suit les budgets de l'Art Bible §23 et les cartes PBR séparées (DEC-033). Les 3 versions d'un objet ont **la même emprise et le même pivot** : pas de collision nouvelle, pas d'emplacement refusé.

## 2. Mécanique

### 2.1 Pour le joueur
- **Où** : une plaque carrée (DEC-050 : 6 × 6 studs pour le décor, 8 × 8 pour les bâtiments et les remontées) posée **devant l'objet**, sur le côté de la façade, jamais sur une allée. Pour un genre de décor : devant le plus ancien exemplaire. **Aucune plaque pour les PNJ** (DEC-058) : ni devant le guichet pour Léa, ni à l'entrée de la vallée pour les visiteurs.
- **Ce qu'elle affiche** : en petit au-dessus, « Bois · 25 € » ou « Réaliste · 500 € », et l'aperçu de l'effet « +4 Beauté (Café) ». Lueur verte quand le joueur peut payer (DEC-050). Rester 0,5 s sur la plaque au-delà de 50 €, comme pendant le Réveil.
- **Quand** : à partir du carnet de Steve (12:41), jamais pendant le Réveil ni pendant une cinématique.
- **Combien à la fois** : **3 plaques d'apparence visibles au plus** dans la vallée : **les versions 2 restantes d'abord** (la station passe d'abord toute en bois), puis les moins chères. Le menu « Ma station » liste tous les objets avec leur version et leur prix ; « Montrer » fait apparaître la plaque de cet objet (elle remplace la 3e) et pose la flèche de guidage. Le menu ne vend rien : on achète sur la plaque, comme l'a choisi le créateur.
- **L'achat** : l'objet s'enfonce dans la neige et ressort dans sa nouvelle version (même effet, même son et mêmes vibrations qu'un bâtiment acheté sur une plaque du Réveil). Pour un genre de décor, tous les exemplaires ressortent l'un après l'autre (0,1 s d'écart).
- **Ordre** : version 3 seulement après la version 2 du même objet. **Une plaque n'est jamais proposée si le modèle de la version visée n'est pas importé** (on ne vend jamais un changement invisible).
- **Objet par objet** : chaque bâtiment, remontée et petit endroit a sa propre plaque. **Le décor s'achète par genre** (« Bancs en bois » : tous les bancs, ceux d'aujourd'hui et ceux posés ensuite), sinon 40 bancs feraient 80 plaques. Les PNJ ne s'achètent pas (DEC-058).

### 2.2 Lien avec les niveaux existants (recommandation)
**Recommandation : ne pas utiliser les niveaux 2 et 3, mais ajouter une ligne « Apparence » de 2 pastilles dans les sous-améliorations existantes** (`EconomyProgression.Upgrades`). Ce n'est pas un 2e système : c'est une ligne de plus dans le système des pastilles.

Pourquoi pas les niveaux :
- Les niveaux portent déjà du jeu : la location niv. 2 ouvre un poste et change de bâtiment ; le poêle de la buvette (niv. 2) s'achète à 8:33, pendant le Réveil ; le téléski niv. 2 demande 12 pastilles (bien après 25 min). Lier l'apparence aux niveaux changerait le Réveil ou bloquerait la version 2 du téléski pendant longtemps.
- Le guichet, le panneau d'accueil et le décor **n'ont pas de niveaux**. Ils ont, ou peuvent avoir, des lignes : le guichet et le panneau en ont déjà.

Ce que la ligne réutilise sans rien écrire de neuf : l'achat d'une pastille (Remote `StepBuy`, `UpgradeRules.CheckStep`), la sauvegarde (`upgrades`), le remboursement (DEC-055 compte déjà les pastilles des lignes), l'XP « pastille » (5 % du niveau), la plaque qui achète une pastille (effet `Step` des boutons du Réveil, avec `target` et `line`).

Ce que le Lead doit ajouter (proposition, il tranche) :
1. Un effet `Look` (sans effet de jeu) lu par le choix du modèle : `lookAssets[2]` et `lookAssets[3]` dans `Config/Buildings`, sur le modèle de `levelAssets`. Règle : **la version choisit le modèle ; le niveau ne change plus le modèle**, sauf pour la location (exception, §1). Le badge « NIV. n » reste.
2. Des clés partagées, comme la ligne commune des petits endroits (`SharedFixture`) : une par genre de décor (plus de clé pour les visiteurs ni pour les employés, DEC-058).
3. Une 3e voie de plaques, `Look`, créée à partir des lignes « Apparence » (pas de nouvelle entrée dans `Pads`, qui reste la liste fixe des 43 boutons du Réveil).
4. Le téléski niv. 2 garde « satisfaction +1 » mais perd `Look=Renovated` : l'apparence passe par la ligne.
5. Profils existants : tous les objets démarrent en version 1, rien n'est offert après coup (seulement la place de test `_DEV` aujourd'hui).

### 2.3 Effet en jeu : petit bonus de beauté (recommandé)
- **+4 points de beauté par version au-dessus de 1** (v2 : +4 ; v3 : +8) au lieu de beauté où se trouve l'objet (GDD §10.3 : à 30 m au plus ; pour un genre de décor, une fois par lieu où il y a au moins un exemplaire). Les PNJ ne donnent pas de beauté (ils ne sont dans aucun lieu).
- Le **plafond de 100 par lieu ne change pas**, ni le terme de satisfaction (au plus +10). L'apparence fait donc atteindre plus tôt ce que le décor donne déjà, jamais plus. Simulé : une buvette seule passe de 0 à 8 de beauté (station +2,7, satisfaction +0,27) ; un pied des pistes avec sapin, banc et lanterne passe de 87 à 100 (plafond).
- Pourquoi pas « purement cosmétique » : la règle validée de la phase 3 est « décorer devient utile, pas seulement joli » (DEC-027) ; un « +4 Beauté » sur la plaque donne une raison simple d'acheter, sans créer de nouvelle source d'argent (D11 respectée).
- **XP** : comme une pastille (5 % du niveau en cours). 34 plaques en 3 h donnent environ **1,7 niveau de plus** (le joueur central est au niveau 60 à 3 h).

## 3. Prix et moment

### 3.1 Tableau des prix (centimes entiers pour la Config ; version 3 = 10 × version 2)

| Objet | Disponible | Version 2 | Version 3 |
|---|---|---|---|
| Guichet de Steve | carnet (12:41) | 25 € | 250 € |
| Panneau d'accueil | carnet | 20 € | 200 € |
| Téléski de Steve | carnet | 60 € | 600 € |
| Vieille buvette | carnet | 50 € | 500 € |
| Garage de la dameuse | carnet | 40 € | 400 € |
| Point photo | construit (≈ 14:01) | 30 € | 300 € |
| Casiers à skis | construit (≈ 14:14) | 20 € | 200 € |
| Piste de luge des enfants | construite (≈ 14:36) | 40 € | 400 € |
| Stand de vin chaud | construit (≈ 15:54) | 60 € | 600 € |
| Télésiège de Steve | 3 sections réparées (≈ 26 min) | 150 € | 1 500 € |
| Chaque genre de décor (sapins, bancs, fanions, lanternes, luges, mâts, transats et parasols ; plus tard les autres décors du kit) | dès qu'un exemplaire existe | 10 € | 100 € |
| ~~Léa, puis chaque employé~~ | — | **retiré (DEC-058)** | **retiré** |
| ~~Visiteurs (tous)~~ | — | **retiré (DEC-058)** | **retiré** |
| **Total des objets du Réveil et du carnet (17 objets, 34 plaques)** | | **565 €** | **5 650 €** |

Avant DEC-058 : 21 objets, 42 plaques, 755 € et 7 550 €. Les 4 lignes retirées (Léa 30 € / 300 €, employé de la buvette et employé de la location 30 € / 300 € chacun, visiteurs 100 € / 1 000 €) valaient 190 € en version 2 et 1 900 € en version 3. Aucun autre prix ne change.

### 3.2 Simulation (exécutée localement le 2026-12-07, après DEC-058)
Modèle : recettes des skieurs de la courbe v4 (0 à 25 min), puis les 3 scénarios d'`ARBRE_COMPETENCES_XP.md` §4 ; primes et boosts non comptés ; le joueur met une part de ses recettes dans l'apparence et prend la moins chère des plaques visibles (versions 2 d'abord). Ce n'est pas un miroir du serveur.

| Cas | 1re plaque | Toutes les versions 2 | 1re version 3 | Tout en réaliste | Retard imposé au reste de la progression à 15 / 20 / 25 / 30 min |
|---|---|---|---|---|---|
| **Central, 10 % des recettes** | 13:21 | **29:32** | 31:40 | **1 h 33** | 0,2 / 0,5 / 1,0 / 1,3 min |
| Central, 20 % | 13:03 | 27:41 | 22:01 | 1 h 05 | 0,4 / 1,0 / 1,9 / 2,5 min |
| Central, joueur « pressé » (tout dans l'apparence jusqu'aux v2) | 12:45 | 26:07 | 17:51 | 1 h 04 | 1,6 / 1,8 / 2,6 / 3,3 min |
| Prudent, 10 % | 13:21 | 29:37 | 31:49 | 1 h 43 | 0,2 / 0,5 / 1,0 / 1,3 min |
| Rapide, 10 % | 13:21 | 29:28 | 31:31 | 1 h 26 | 0,2 / 0,5 / 1,0 / 1,2 min |

**Avant / après DEC-058** (central, 10 %) : toutes les versions 2 **33:28 → 29:32** ; tout en réaliste **1 h 48 → 1 h 33**. Joueur pressé : 30:00 → 26:07 et 1 h 13 → 1 h 04 ; retard maximal 3,6 → 3,3 min.

- **Les 10 premières minutes ne bougent pas** : aucune plaque d'apparence avant 12:41 (contrôle 1). Les 43 boutons, leurs prix, Léa à 5:10 et le carnet à 12:42 restent ceux d'ARBRE §3.3.
- **Rythme** : une plaque d'apparence toutes les 0,5 à 3,5 min de 13 à 30 min (les versions 2, petits prix), puis une toutes les **3,8 min** en moyenne (au plus 12,4) jusqu'à 1 h 33. Elles s'ajoutent aux autres achats sans les remplacer.
- **Ordre simulé (central)** : décors (13 à 16 min), casiers, panneau, guichet, point photo, garage, luge, buvette, vin chaud, téléski (26 min), télésiège (29:32) ; puis les versions 3 dans le même ordre, de 31:40 (bancs) à 1 h 21 (téléski) et 1 h 33 (télésiège).
- **Coût** : les 5 650 € de versions 3 valent **2,6 %** des recettes du scénario central sur 3 h.
- **Réglage retenu** : version 3 = 10 × version 2 (créateur : « un peu moins long pour réaliste » ; essais du Studio Director à 8, 10 et 12 ×). Avec 20 ×, tout en réaliste arrivait à 2 h 32 (central) ; avec 10 ×, 1 h 48, puis 1 h 33 sans les PNJ. Une plaque n'apparaît que si le modèle existe : le vrai rythme dépendra aussi des livraisons de l'Art.
- **Contrôle 3 ajusté** : le scénario rapide finit maintenant à 1 h 26. Le seuil « pas avant 1 h 30 » passe à « pas avant 1 h 15 » : la liste est plus courte, ce n'est pas un prix trop bas. Aucun prix n'a été relevé pour compenser, puisque le créateur voulait un passage au réaliste « un peu moins long ».
- **Changement de règle avec 10 ×** : les versions 3 du décor (100 €) devenaient moins chères que la version 2 du télésiège (150 €). Avec « les 3 moins chères », la dernière version 2 arrivait à 45 min et le joueur pressé perdait 4,7 min de progression. D'où la règle « versions 2 d'abord » (§2.1).

## 4. PNJ (DEC-058 : réalistes dès le départ, sans plaque)
- **Visiteurs** : les 4 types (skieur, enfant, touriste, expert) arrivent **directement en version réaliste** (modèles P9). Il n'y a **pas de plaque** « Visiteurs mieux équipés » ni « Visiteurs réalistes », et rien à acheter.
- **Léa et chaque employé** : chacun apparaît à son poste **modélisé dès son embauche** (Léa au guichet). Chaque futur employé suit la même règle : son modèle réaliste doit exister avant que son poste ouvre. **Pas de plaque d'apparence.** Les couvre-chefs du lot P5 restent posés sur le modèle.
- **Marcel et Steve** : réalistes dès le départ (exception confirmée, §1).
- **Ce que DEC-058 ne change pas** : les 3 versions de DEC-056 restent valables pour les bâtiments, les remontées, le décor et les petits endroits. Les PNJ ne donnaient déjà aucune beauté : l'économie de la beauté est intacte.
- **Performance (QA, à mesurer)** : 15 visiteurs visibles en réaliste ≈ 15 × 2 100 à 2 500 triangles ≈ 37 000 triangles. En qualité graphique basse, un affichage simplifié reste possible côté client si la QA mesure un vrai problème (DEC-058 ; aujourd'hui désactivé : `Config/Characters.LowQualityBlocks = false`). C'est un choix d'affichage seulement, sans effet de jeu et sans achat.

## 5. Ordre de production proposé
1. **Lead, sans attendre l'Art** : ligne « Apparence », voie de plaques `Look` après le carnet, sortie de neige, bonus de beauté, versions 1 en blocs pour tous les genres (dont fanions, luges, mâts, transats et les décors du kit qui n'ont qu'une boîte de repli), versions 2 branchées sur les modèles du kit déjà importés (guichet, téléski, buvette, sapin, banc, lanterne, luge, mât, transat), versions 3 des 4 petits endroits (P8). Valeurs : les prix du §3.1, à reporter dans `EconomyProgression` (je peux les écrire dès que le Lead a posé la structure).
2. **Art, lot V1** (ce que le joueur achète entre 13 et 25 min) : versions 2 des 4 petits endroits (partir de P8), du panneau d'accueil et du garage ; fanions v1 à v3. Avis sur la v2 du kit pour le guichet et la buvette.
3. ~~Lot V2 (versions 2 de Léa et des visiteurs)~~ : **supprimé par DEC-058**. P9 (Léa et 4 visiteurs) est branché en réaliste. Pour chaque futur poste : un modèle réaliste seulement.
4. **Art, lot V3** (versions 3 dans l'ordre d'achat simulé, de 31 min à 1 h 33) : bancs, fanions, transats, sapins, mâts, lanternes, luges, panneau, guichet (planche 32), garage, buvette, téléski. Puis le télésiège de Steve (v2 et v3) et la location niv. 3 (réaliste).
5. **QA** : mesure de performance des visiteurs réalistes sur PS5 et sur un mobile d'entrée de gamme ; relecture sécurité de l'achat par plaque (prix lu par le serveur, version suivante seulement, modèle présent).

## 6. Critères d'acceptation (testables)
- [ ] Aucune plaque d'apparence n'apparaît avant la fin du carnet de Steve ; les 43 boutons du Réveil et leurs prix sont inchangés.
- [ ] Un objet neuf apparaît en version 1 (sauf les exceptions du §1 : location, grand chalet du sommet, dameuse, Marcel, Steve, et tous les PNJ).
- [ ] Les visiteurs et chaque employé (Léa dès son embauche) apparaissent directement avec leur modèle réaliste ; aucune plaque d'apparence de PNJ n'existe, ni dans la vallée, ni dans « Ma station » (DEC-058).
- [ ] Au plus 3 plaques d'apparence sont visibles à la fois dans la vallée : les versions 2 restantes d'abord, puis les moins chères ; « Montrer » dans « Ma station » fait apparaître celle de l'objet choisi.
- [ ] La plaque est devant l'objet, hors des allées, et indique la version visée, le prix et le gain de beauté.
- [ ] L'achat débite exactement le prix de la Config (prix lu par le serveur), passe l'objet à la version suivante, joue la sortie de neige, donne l'XP d'une pastille.
- [ ] La version 3 n'est jamais proposée avant la version 2 ; aucune plaque n'est proposée si le modèle visé n'est pas importé.
- [ ] Une plaque de genre de décor change tous les exemplaires du genre, y compris ceux posés ensuite.
- [ ] Déplacer un objet garde sa version ; démolir un objet rembourse ses pastilles d'apparence (DEC-055) ; une apparence de genre n'est jamais remboursée et n'est jamais perdue.
- [ ] La beauté d'un lieu gagne 4 points par version au-dessus de 1 de chaque objet du lieu, sans dépasser 100.
- [ ] La version est sauvegardée et retrouvée au retour (même modèle, même beauté).
- [ ] Les 3 versions d'un objet ont la même emprise : aucun emplacement accepté en version 1 n'est refusé en version 3.
- [ ] La simulation `economy_visual_tiers_sim.py` passe (10 contrôles) après tout changement de prix.

## 7. Question pour le créateur (une seule, non bloquante)
Dameuse, Marcel et Steve : confirmés réalistes dès le départ (2026-12-07). Tous les PNJ : réalistes dès le départ (DEC-058). Le « grand chalet réaliste dès l'étape 1 » est le grand chalet du sommet (précision de DEC-056, spec validée par DEC-059). Reste en attente de l'avis du créateur : **le chalet de location** garde-t-il son exception « réaliste à tous ses niveaux » (provisoire, précision de DEC-056) ? Sans réponse, l'exception est gardée.

## 8. Journal
- **v1.0 (2026-12-07)** : spec initiale (v3 = 20 × v2, tout en réaliste à 2 h 32).
- **v1.1 (2026-12-07)** : v3 = 10 × v2 (1 h 48) ; règle des plaques visibles « versions 2 d'abord » ; contrôle 2 ramené à 1 h 30 - 3 h ; dameuse, Marcel et Steve confirmés réalistes dès le départ.
- **v1.2 (2026-12-07)** : DEC-058, PNJ réalistes dès le départ. Les 4 lignes PNJ (Léa, employé de la buvette, employé de la location, visiteurs) sont retirées des prix et de la simulation : 17 objets, 34 plaques, 565 € / 5 650 €. Central 10 % : toutes les v2 à 29:32, tout en réaliste à 1 h 33 (avant : 33:28 et 1 h 48). Contrôle 3 (rapide) ramené à « pas avant 1 h 15 ». Lot V2 de l'Art supprimé. 10 contrôles sur 10 passent.
