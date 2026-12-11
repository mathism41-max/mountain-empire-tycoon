# Calendrier des cadeaux du jour (propositions, DEC-110)

> **DEC-161 (2026-12-11) : le cadeau du jour est gardé à la sortie, au moins le calendrier des 7 premiers jours.** Le classement de la semaine, le rendez-vous du samedi et le cadeau de groupe passent après la sortie. Les coffres des jours 4 à 7 tirent dans la liste de 40 objets. Détail : `docs/design/SORTIE_ALLEGEE.md` §4.

Version 0.3 · 2026-12-10 (§10 : DEC-119 appliquée ; §11 : décision du 10/12 soir, jour 1 = Fête de 5 min, Épique+ au 2e cadeau) · Propriétaire : game-economy-designer · Relecteur : lead-luau-developer
Statut : jours 1 et 2 **décidés** (DEC-119 puis §11, valeurs dans la Config de la branche de l'économie, à brancher par le Lead le 11/12) ; jours 3 à 7 et jalons : propositions, en attente du créateur.
Demande du créateur : « il faut que le cadeau du jour 2 soit exceptionnel. On va décider ensemble de ce cadeau, ainsi que des autres. »
Simulateur : `py -3 -I -X utf8 tools/validation/economy_daily_gifts_sim.py [-v]` (51 contrôles depuis le §11, tous passent, exécuté le 2026-12-10 ; 40 avec DEC-119 ; 24 le 2026-12-09).
Cadre : D11 (l'argent vient des clients, aucun multiplicateur vendu), DEC-110 A (bonnet de Steve au jour 1), COFFRES_V7 §13 (coffres du calendrier), §17 (pack « Pionnier »), §18 (budget des multiplicateurs), ACCUEIL_10_MIN v1.1.

---

## 0. En bref

- **Jour 2 recommandé : A, « le chien de Steve »**. C'est un bouvier bernois qui attend à la gare depuis le départ de Steve. Il devient le compagnon du joueur et le suit partout dans la station.
  - Il n'a aucun effet sur l'argent. Il n'est jamais vendu et jamais dans un coffre.
  - L'écran de fin du jour 1 annonce : « **Demain : quelqu'un t'attend à la gare.** », avec la silhouette du chien.
  - Repli si l'Art ne peut pas le livrer avant le lancement : **B, la cabine-œuf de Steve**. Le chien passe alors au 30e cadeau.
- **La 1re semaine devient unique** : jours 1 à 7, une seule fois, avec la tenue de Steve en 3 pièces et un sommet au jour 7. Les semaines suivantes reprennent le cycle actuel, sans les vitesses invisibles.
- **Deux jalons** s'ajoutent : au 14e et au 30e cadeau ouvert. Ils comptent les cadeaux ouverts, pas les jours de suite : un jour manqué ne fait toujours rien perdre.
- **Argent** : exactement le même qu'aujourd'hui sur 30 cadeaux, soit 119,3 min de recette. Le calendrier recommandé ne change que des objets sans effet de simulation.
- **Réveil** : la Fête actuelle du jour 2 paie **37 %** des plaques qui restent avant le carnet à un joueur parti juste après l'accueil. Le chien, lui, ne paie rien.

---

## 1. Le calendrier actuel, jour par jour

Il est lu dans `EconomyProgression.Daily` et `EconomyShop.DailyChests`. Il tourne sur 7 jours, puis recommence au jour 1. Les coffres seront donnés quand ils ouvriront (lot G3).

| Jour | Contenu (Config) | Coffre | Ce que le joueur voit |
|---|---|---|---|
| 1 | 3 min de recette (au moins 20 €), vitesse 5 min | pin | 20 € ; la vitesse est **invisible** (le déplacement ×2 est déjà actif). DEC-110 A : la vitesse devient le bonnet de Steve |
| 2 | Fête de 3 min | pin | une Fête en réserve |
| 3 | 5 min (au moins 30 €) | pin | de l'argent |
| 4 | vitesse 5 min | pin | **rien** (vitesse invisible) |
| 5 | décor Commun | alpin dans la Config ; **aurore** dans COFFRES_V7 §13 (écart à reporter par le Lead) | un décor à poser |
| 6 | 5 min (au moins 30 €) + Fête 3 min | pin | argent + Fête |
| 7 | 10 min (au moins 60 €) + décor Rare | aurore | argent + décor rare |

### 1.1 Valeur au moment où le cadeau tombe

On compte en minutes de recette et en euros, en supposant que la Fête est prise tout de suite. « P » donne le palier de la courbe B. « t » est le temps de jeu cumulé à l'ouverture.

Hypothèses :
- le cadeau du jour 1 tombe à 8:45, à la fin de l'accueil ;
- le cadeau du jour N s'ouvre au début de la N-ième session ;
- 5 profils :
  - **départ rapide** : 1re session de 8:45, puis 15 min par jour ;
  - **court** : 20 min par jour ;
  - **central** : 30 min par jour ;
  - **long** : 60 min par jour ;
  - **très actif** : 2 h par jour.

| Jour | Départ rapide | Court | Central | Long | Très actif |
|---|---|---|---|---|---|
| 1 | 8,8 min, P0 : 0,3 min = **20 €** | 20 € | 20 € | 20 € | 20 € |
| 2 | 8,8 min, P0 : 3 min = **202 €** | 20 min, P1 : 2 324 € | 30 min, P2 : 9 000 € | 60 min, P3 : 75 000 € | 2 h, P4 : 600 000 € |
| 3 | 24 min, P1 : 5 min = 5 527 € | 29 528 € | 134 406 € | 1,05 M€ | 12,45 M€ |
| 4 | **0** | **0** | **0** | **0** | **0** |
| 5 | 0 (décor) | 0 | 0 | 0 | 0 |
| 6 | 8 min = 279 670 € | 683 837 € | 3,13 M€ | 87,42 M€ | 4 157 M€ |
| 7 | 10 min = 625 435 € | 2,58 M€ | 7,64 M€ | 238,74 M€ | 9 815 M€ |

À retenir :
- **Les cadeaux d'argent ne surprennent personne** : ils valent toujours entre 3 et 10 minutes de recette.
- **Les jours 1, 4 et 5 sont vides ou presque.** Au jour 1, 20 € ne pèsent rien face à une recette de 68 €/min. Le jour 4 ne donne rien de visible. Le jour 5 donne un seul décor.
- **Le jour 2 actuel tombe mal pour le départ rapide.** Ce joueur ouvre son cadeau avant le carnet, et la Fête lui paie 37 % du reste du Réveil (§6.2).

---

## 2. Ce qui rend un cadeau « exceptionnel » ici

Toutes les propositions suivent ces règles :
1. **Il se voit et il dure.** Un objet présent à chaque session vaut mieux qu'un nombre qui fond en 4 secondes. Pour le joueur central, 9 000 € au jour 2 représentent 3 minutes de recette.
2. **Il a une histoire.** Il vient de Steve ou de Marcel et prolonge le bonnet du jour 1. Il prépare la question ouverte du chapitre 1.
3. **Il ne touche pas à l'argent.** Il n'a aucun effet de simulation, sauf la Fête déjà prévue. Le pilier construction + gestion (D4) et le budget des multiplicateurs, déjà plein en permanents (§18 de COFFRES_V7), restent intacts.
4. **Il ne double pas le pack Pionnier.** Il ne donne ni ×2, ni gros crédit, ni véhicule, ni enseigne dorée : la motoneige et l'enseigne dorée sont réservées au pack (COFFRES_V7 §17.1).
5. **Il ne vend aucune chance.** Les chocolats de chance du calendrier sont gagnés et ne s'achètent jamais. Aucun coffre n'est vendu en Robux.
6. **Il n'est donné qu'une fois.** Les objets uniques ne tombent que pendant la 1re semaine et aux jalons. Le cycle des semaines suivantes ne les redonne jamais.

---

## 3. Jour 2 : 4 propositions

Pour chaque proposition, la valeur économique est mesurée au moment du cadeau du jour 2 : à 8,8 min de jeu pour le départ rapide, à 30 min (P2) pour le joueur central.

### A. Le chien de Steve (recommandé)

**Ce que le joueur voit et ressent**
- **Fin du jour 1** : « Demain : quelqu'un t'attend à la gare. », avec une silhouette assise, une queue et deux oreilles.
- **À l'ouverture**, une scène de 5 s :
  - Marcel est sur le quai avec un bouvier bernois et dit : « Il n'a pas quitté la gare depuis que Steve est parti. Je crois qu'il t'a choisi. » ;
  - le chien court vers le joueur et s'assoit.
- **Ensuite, le chien suit le joueur partout dans la station** :
  - il se couche près du guichet quand le joueur sert ;
  - il aboie de joie aux grands achats, quand la station se réveille (technique 7 de DEC-110) ;
  - les clients le caressent en passant (technique 10) ;
  - il saute dans la neige pendant la Fête.
- **Pendant une course**, il attend à l'arrivée.
- **Il peut être rangé** dans sa niche à la gare, depuis les Paramètres.
- **Nom** : à choisir par le Narrative Designer. Proposition provisoire : « Gaspard ».

**Valeur pour l'économie**
- **0 €**, aucun effet de simulation : capacité `Follow` de valeur 0, comme les compagnons Communs du catalogue.
- Il est exclusif : jamais vendu, jamais dans un coffre.

**Effet simulé**
- Argent sur 30 cadeaux : identique au calendrier actuel, 119,3 min.
- Réveil du départ rapide : 0 % des plaques restantes payées.
- Aucun palier sauté.
- Pack : il ne touche ni l'argent, ni le ×2, ni la motoneige.

**Coût de production** (estimations, à confirmer par l'Art et le Lead)
- **Art, environ 2 jours d'agent** :
  - modèle stylisé ;
  - rig quadrupède (nouveau pour l'équipe) ;
  - 6 animations : marche, course, assis, couché, joie (queue et aboiement), caresse ;
  - **action manuelle** : publier les 6 animations.
- **Code, environ 1,5 jour** :
  - suiveur côté client, qui se téléporte au joueur s'il est à plus de 40 m ;
  - 1 identifiant sauvegardé ;
  - type de cadeau « compagnon » ;
  - scène d'arrivée ;
  - interaction avec les clients.
- **UI, environ 0,5 jour** : écran « Demain », bouton « Ranger ».
- **Avantage** : cela avance une partie de la MàJ 5 (compagnons). Le même suiveur servira aux 9 compagnons des coffres.

**Pourquoi je le recommande**
- Sur Roblox, un compagnon est la récompense que les joueurs attachent le plus à leur avatar.
- C'est le seul cadeau qui se voit à chaque seconde de chaque session.
- Il donne une raison affective de revenir : « il m'attend ».
- Il ne coûte rien à l'économie.
- Il donne envie des compagnons des coffres sans les rendre inutiles : on n'en équipe qu'un à la fois.

**Risques**
- Le rig et les animations quadrupèdes sont une première pour l'Art. Le repli est B.
- Le chien ne doit jamais gêner la file du guichet : il ne bloque pas les clients et passe à travers eux.

### B. La cabine-œuf de Steve

**Ce que le joueur voit et ressent**
- **Fin du jour 1** : « Demain : la vieille cabine de Steve redescend à la station. »
- **À l'ouverture** : la cabine rouge des années 60, restaurée par Marcel, se pose sur un socle de la place.
- **Ensuite** :
  - on peut s'asseoir dedans : on y voit les initiales gravées et une photo de Steve ;
  - elle s'allume la nuit ;
  - les clients s'y prennent en photo, avec un flash et une petite réplique.

**Valeur pour l'économie** : 0 €. C'est un monument sans beauté comptée, pour garder un effet nul.

**Effet simulé** : identique à A.

**Coût de production**
- Art : environ 1 jour, pour 1 modèle et l'éclairage.
- Code : environ 0,5 jour. Il réutilise le mécanisme existant de décor offert (`ConstructionService.GrantGift`), avec un emplacement fixe à ajouter au gabarit (contrôle `economy_construction_spots_check.py`) et la photo des clients.
- UI : environ 0,25 jour.
- **C'est l'option la moins chère.**

**Limite** : elle est très visible, mais elle reste à sa place. On ne la voit que sur la place, alors que le chien accompagne le joueur.

### C. La clé de glace de Steve (coffre garanti Légendaire ou mieux)

**Ce que le joueur voit et ressent**
- **Fin du jour 1** : « Demain : la clé de glace de Steve. »
- **À l'ouverture** : un coffre de glace s'ouvre et donne au moins un objet Légendaire. Les chances (Légendaire 62 %, Mythique 26 %, Divin 12 %) viennent de `EconomyShop.IceChestOdds`.

**Valeur pour l'économie** : 0 €, puisque l'objet est cosmétique. La collection, elle, change.

**Effet simulé**
- Le joueur régulier qui complète sa collection en un an passe de 169 à **177 parties sur 200**. La médiane ne bouge pas : semaine 47.
- Avec les clés des jours 14 et 30 en plus, il gagne 2 semaines. C'est trop par rapport à la règle W6b (« pas plus vite », COFFRES_V7 §3.5).

**Coût de production**
- Art : environ 0,25 jour, pour l'icône de la clé.
- Code : environ 0,25 jour, **si les coffres de la MàJ 1 sont prêts**.
- Dépendance : le coffre du cadeau doit pouvoir s'ouvrir même si la boutique n'est pas encore ouverte (elle ouvre au 1 000e client).

**Limites**
- Le gain est tiré au hasard, donc l'annonce « Demain » reste vague.
- Le joueur ne connaît pas encore les coffres au jour 2.
- Le lien avec Steve est faible.
- **Meilleur placement : le jalon du 14e cadeau** (§4).

### D. Les skis en bois de Steve

**Ce que le joueur voit et ressent**
- **Fin du jour 1** : « Demain : les skis de Steve. »
- **Ensuite** : le joueur skie sur des skis en bois verni avec des fixations à câble, qui laissent une traînée de poudreuse.

**Valeur pour l'économie** : 0 €. La glisse est exclusive, sans aucun bonus de vitesse.

**Effet simulé** : identique à A.

**Coût de production**
- Art : environ 0,5 jour.
- Code : environ 0,5 jour, pour une glisse sans effet et une traînée.

**Limites**
- On ne les voit qu'à ski. Or, au jour 2, beaucoup de joueurs skient encore peu.
- Ils risquent de doubler les récompenses des chapitres (PLAN_ULTRA point 7 : « tenue, skis, décor »).
- **Meilleur placement : le sommet du jour 7** (§4).

### Pistes écartées (chiffrées)

| Piste | Pourquoi elle est écartée |
|---|---|
| **Remontée ou piste offerte** (1re section du télésiège de Steve, 200 €) | C'est de l'argent déguisé, au mauvais niveau pour tout le monde. Pour le départ rapide, cela paie **36 % du reste du Réveil**. Pour le joueur central (3 000 €/min), cela vaut **4 secondes** de recette. Cela retire aussi un achat satisfaisant et une étape de l'histoire (chapitres 2 et 3). |
| **PNJ employé offert** | Un employé qui encaisse est un facteur d'argent **permanent**, alors que ce budget est plein (×2,20, COFFRES_V7 §18). Un PNJ sans effet devient un compagnon : c'est A. |
| **Fête ou ×2** (jour 2 actuel) | On ne la voit pas sur l'écran « Demain ». Elle tombe dans la fenêtre de 24 h du pack Pionnier, qui vend lui-même un ×2. Elle paie 37 % du reste du Réveil au départ rapide. |
| **Argent** (10 min ou plus) | Il dévalorise le pack Pionnier : celui-ci vaut 20 min, le même jour. Une telle somme fond en quelques secondes et ne surprend personne (§1.1). |
| **Véhicule** (luge à moteur, motoneige) | La motoneige est l'exclusivité du pack (COFFRES_V7 §17.1). |

---

## 4. Jours 3 à 7, puis 14e et 30e cadeau : 2 options par jour

La 1re semaine n'est donnée **qu'une fois**. Les coffres du calendrier v7 (pin, pin, pin, pin, aurore, pin, aurore) s'ajoutent chaque jour et ne changent pas. Le crescendo va jusqu'au jour 7 : petite attention, tenue, coffre, tenue complète, puis grand cadeau.

| Jour | Option A | Option B | Écran de la veille « Demain : … » | Argent |
|---|---|---|---|---|
| 1 (validé, DEC-110) | bonnet de Steve + 20 € | — | — | 20 € |
| 2 | **chien de Steve** (§3 A) | cabine-œuf (§3 B) | « quelqu'un t'attend à la gare » | 0 |
| 3 | **5 min de recette + photo de Steve encadrée** (décor exclusif dans la gare : Steve jeune devant son téléski) | 5 min + Fête de 3 min | « une photo retrouvée dans le grenier de Marcel » | 5 min (+ 3 min en B) |
| 4 (remplace la vitesse) | Fête de 3 min + 2 chocolats chauds de chance | **Fête de 3 min + écharpe de Steve** (tenue 2/3) | « l'écharpe de Steve » | 3 min (Fête) |
| 5 | **coffre de l'aurore + décor Commun** (actuel v7) | coffre de l'aurore + titre « Ami de Marcel » | « un coffre de l'aurore » | 0 |
| 6 | 5 min + Fête de 3 min (actuel) | **5 min + Fête de 3 min + veste rouge de Steve** (tenue complète) | « la veste de Steve » | 8 min |
| 7 (sommet) | 10 min + décor Rare + coffre de l'aurore + cabine-œuf + titre « Héritier de Steve » | **10 min + décor Rare + coffre de l'aurore + skis en bois de Steve + titre « Héritier de Steve »** | « le grand cadeau de la semaine » | 10 min |
| 14e cadeau (en plus du cadeau du jour) | **clé de glace** (Légendaire ou mieux garanti) | cloche de l'ancienne gare (décor Épique exclusif, sonne au 100e client de la session) | « la clé de glace de Steve » | 0 |
| 30e cadeau (en plus) | **cabine-œuf de Steve** (ou statue de Steve sculptée par Marcel si la cabine est déjà donnée) + titre « Gardien de la vallée » | clé de glace + cadre « Carnet de Steve » | « Marcel a une surprise » | 0 |

**En gras : la combinaison recommandée** (2 A, 3 A, 4 B, 5 A, 6 B, 7 B, 14 A, 30 A).
- La tenue de Steve se complète en 3 cadeaux : bonnet au jour 1, écharpe au jour 4, veste au jour 6. Elle se termine juste avant les skis du jour 7.
- Si le jour 2 prend **B** (la cabine), le **chien passe au 30e cadeau**. Le 7A ne reprend alors pas la cabine.

### 4.1 Semaines suivantes (cycle, à partir du 8e cadeau)
- Le cycle actuel est gardé, à 2 changements près :
  - **jour 1** : 3 min de recette, sans la vitesse invisible ;
  - **jour 4** : 2 chocolats chauds de chance à la place de la vitesse.
- La Fête au jour 4 du cycle a été simulée : elle ajoute **9 min de recette sur 30 cadeaux, soit +7,5 %**. Elle reste dans les limites : aucun palier sauté, Fête de 30 min par jour au plus. Mais elle donne plus d'argent qu'aujourd'hui. Je propose les chocolats, qui ne donnent pas d'argent. **C'est au créateur de trancher.**
- Les jalons suivants (60e, 100e cadeau…) sont hors de cette demande. À voir avec le pass de saison, qui est en conception.

---

## 5. Coûts de production (estimations)

| Option | Art | Code | UI | Action manuelle du créateur |
|---|---|---|---|---|
| 2 A chien | ~2 j (rig quadrupède, 6 animations) | ~1,5 j | ~0,5 j | publier 6 animations |
| 2 B / 30 A cabine-œuf | ~1 j | ~0,5 j (GrantGift + emplacement fixe) | ~0,25 j | — |
| 2 C / 14 A clé de glace | ~0,25 j (icône) | ~0,25 j si les coffres sont prêts | — | — |
| 2 D / 7 B skis en bois | ~0,5 j | ~0,5 j | — | — |
| photo, écharpe, veste (3, 4 B, 6 B) | ~1 j pour les 3 (accessoires d'avatar + 1 cadre) | ~0,25 j (identifiants exclusifs) | — | — |
| cloche (14 B), statue (30 A bis) | ~0,5 j chacune | ~0,25 j | — | — |
| écrans « Demain : … » | — | — | ~0,5 j pour toute la semaine | — |

- Les objets exclusifs sont sauvegardés **hors de l'ordre figé des coffres**, comme les objets du pack, à raison d'environ 10 identifiants.
- Le Lead doit vérifier le budget de sauvegarde (DEC-065, 24 576 octets).

---

## 6. Simulation (exécutée le 2026-12-09)

Commande : `PYTHONIOENCODING=utf-8 py -3 -I -X utf8 tools/validation/economy_daily_gifts_sim.py`, sortie `24/24 contrôles OK`, code 0.

### 6.1 Argent sur 30 cadeaux et avance sur la courbe B

Chaque case donne les minutes de recette données, puis l'avance totale. L'avance est comptée jusqu'à la fin du contenu (29 h). Le contenu finit en 26 h 37 pour le joueur central.

| Scénario | Départ rapide | Court | Central | Long | Très actif |
|---|---|---|---|---|---|
| Actuel | 119,3 min, +107,0 | 119,3, +112,2 | 119,3, +113,0 | 119,3, +110,7 | 119,3, +57,1 |
| **Recommandé** | **119,3, +110,7** | **119,3, +112,5** | **119,3, +115,0** | **119,3, +110,7** | **119,3, +57,2** |
| Jour 2 = remontée offerte | 122,3, +110,7 | 119,6, +112,6 | 119,4, +115,2 | 119,3, +110,7 | 119,3, +57,2 |
| Jour 2 = Fête (actuel) | 122,3, +110,7 | 122,3, +116,4 | 122,3, +117,9 | 122,3, +113,0 | 122,3, +60,1 |
| Autres options (3B 4A 5B 6A 7A 14B 30B) | 122,3, +111,9 | 122,3, +116,1 | 122,3, +117,7 | 122,3, +112,8 | 122,3, +59,9 |
| Recommandé, jour 4 du cycle = Fête | 128,3, +121,2 | 128,3, +121,4 | 128,3, +123,6 | 128,3, +119,0 | 128,3, +60,1 |

Les options B, C et D du jour 2 donnent exactement les mêmes chiffres que le recommandé, car elles ne versent pas d'argent.

- **Recommandé** : la même somme qu'aujourd'hui. L'avance se décale de +0,1 à +3,7 min, parce que la Fête passe du jour 2 au jour 4, où elle compte sur la courbe. Cela fait moins de 0,3 % du contenu.
- **Pire palier raccourci par un seul cadeau** : 20,4 % (départ rapide, 5 min au jour 3 en P1), contre 20,4 % aujourd'hui. **Aucun palier sauté.**

### 6.2 Réveil (joueur parti à la fin de l'accueil)

- Le carnet tombe à 13:35. Il reste 4,8 min de Réveil, soit **22 plaques pour 551 €**. La recette à 8:45 est d'environ 68 €/min.
- Le chien, la cabine, la clé et les skis paient 0 % de ces plaques. La remontée offerte en paie 36,3 %. La Fête actuelle en paie **36,7 %**.
- `BoostService` ne bloque pas la Fête avant le carnet : ce joueur peut donc la lancer pendant le Réveil.

### 6.3 Pack Pionnier, boosts, chance

| Contrôle | Résultat |
|---|---|
| P1. Jours 1 et 2 (fenêtre de 24 h du pack) : au plus 3 min de recette, aucun ×2 | 0,30 min (les 20 € du jour 1), OK |
| P2. 1re semaine sous 60 % de la valeur du pack (20 min + 30 min de ×2) | 26,3 min sur 50, OK |
| P3. Aucun véhicule ni exclusivité du pack | OK |
| B1. Fête offerte d'au plus 30 min par jour, aucun ×3 à ×5 | OK |
| B2. Plus aucune vitesse invisible | OK |
| B3. Les chocolats viennent seulement d'un cadeau gagné | OK |

### 6.4 Collection (moteur v7, 200 parties)

| Variante | Régulier : semaine médiane de fin | Régulier : parties complètes en 1 an | Petit joueur |
|---|---|---|---|
| Calendrier v7 (référence, identique à COFFRES_V7) | 47 | 169/200 | jamais en 2 ans (inchangé) |
| Jour 2 = clé de glace | 47 | 177/200 | inchangé |
| **Recommandé (clé au 14e cadeau)** | **47** | **170/200** | inchangé |
| Clés aux 14e et 30e cadeaux | 46 | 180/200 | inchangé |
| Clés aux 2e, 14e et 30e cadeaux | 45 (**trop rapide**) | 183/200 | inchangé |

Le contrôle K0 confirme que le moteur reproduit `economy_chest_v7_sim` sans ajout : semaine 47, 169/200.

### 6.5 Autres simulateurs relancés (Config inchangée)

| Simulateur | Résultat |
|---|---|
| `skilltree_xp_sim.py` | tous les contrôles passent |
| `economy_progression_check.py` | 44 contrôles passent |
| `economy_onboarding_sim.py` | 20 contrôles passent |
| `economy_chest_v7_sim.py` | 28/28 |
| `economy_robux_shop_sim.py` | 25/25 |
| `economy_accel_sim.py` | tous les contrôles passent |

### 6.6 Hors simulation

Plusieurs points ne sont pas simulés :
- le plaisir réel d'un compagnon ;
- la lisibilité de l'écran « Demain » ;
- la gêne éventuelle du chien dans la file.

Ils sont à juger sur PS5. La beauté d'un décor seul est négligée.

---

## 7. Questions pour le créateur

1. **Jour 2** : A (chien, recommandé), B (cabine-œuf), C (clé de glace) ou D (skis) ?
2. **Tenue de Steve en 3 pièces** : bonnet (jour 1), écharpe (jour 4), veste (jour 6). Oui ou non ?
3. **Jour 7** : skis en bois (7 B, recommandé) ou cabine-œuf (7 A) ?
4. **Jour 4 des semaines suivantes** : 2 chocolats de chance (recommandé, aucun argent en plus) ou une Fête de 3 min (+7,5 % d'argent offert) ?
5. **Jalons** : 14e cadeau, clé de glace ou cloche ? 30e cadeau, cabine-œuf ou statue, ou bien clé de glace et cadre ?
6. **Nom du chien** : au Narrative Designer, avec ton accord.

---

## 8. Valeurs pour la Config (à reporter par le Lead **après le choix**, forme décidée par le Lead)

- `Daily.FirstWeek` (nouveau) : les 7 cadeaux de la 1re semaine, donnés une seule fois.
  - On les reconnaît au nombre de cadeaux ouverts (`streak` ≤ 7).
  - Nouveaux champs :
    - `companion` (identifiant exclusif) ;
    - `cosmetic` (identifiant exclusif ; le bonnet de DEC-110 l'utilise déjà) ;
    - `monument` (identifiant + emplacement fixe) ;
    - `iceKeys` (nombre) ;
    - `title` (identifiant).
- `Daily.Days` (cycle à partir du 8e cadeau) :
  - jour 1 : `{ moneyMinutes = 3, moneyMinCents = 2000 }`, sans `speedSeconds` ;
  - jour 4 : `{ luckCocoa = 2 }` (ou `{ partySeconds = 180 }` si la question 4 est tranchée pour la Fête) ;
  - les autres jours restent inchangés.
- `Daily.Milestones` (nouveau) : `{ [14] = <choix>, [30] = <choix> }`, donnés en plus du cadeau du jour au N-ième cadeau ouvert.
- `EconomyShop.DailyChests` : jour 5 = `"Glow"` (COFFRES_V7 §13, pas encore reporté).
- `SIM.DAILY` de `skilltree_xp_sim.py` et `DAY2` / `OPTIONS` / `RECO` / `proposed_cycle` de `economy_daily_gifts_sim.py` : à mettre à jour par game-economy-designer en même temps, pour garder les contrôles Config ↔ sim.

---

## 9. Critères d'acceptation (testables)

- [ ] Fin de la 1re session, après l'accueil : l'écran de fin affiche « Demain : » avec l'image du cadeau du jour 2 choisi, en français et en anglais.
- [ ] Cadeau du jour 2 ouvert pendant le Réveil (profil `_DEV` parti à 8:45) : le solde est inchangé, au centime près ; aucune plaque ne devient payable du fait du cadeau.
- [ ] Le 8e cadeau ouvert donne le jour 1 du cycle (3 min, au moins 20 €), jamais le bonnet. Le 9e donne la Fête, jamais le chien. Chaque objet unique est reçu une seule fois, même après une reconnexion ou un changement de serveur.
- [ ] Les jalons 14 et 30 se déclenchent au 14e et au 30e cadeau **ouvert**, même avec des jours manqués entre deux, et s'ajoutent au cadeau du cycle de ce jour-là.
- [ ] Le compagnon et les objets exclusifs ont un effet nul :
  - la recette d'une minute de référence est identique, au centime près, avec et sans eux (test `_DEV`) ;
  - ils ne sont ni vendus, ni dans un coffre, ni dans la vitrine, ni à l'atelier.
- [ ] Le chien ne bloque jamais un client ni la file. À plus de 40 m, il rejoint le joueur. Rangé, il disparaît, et la sauvegarde garde ce choix.
- [ ] Plus aucun cadeau ne donne de vitesse.
- [ ] `economy_daily_gifts_sim.py`, `skilltree_xp_sim.py` et `economy_progression_check.py` passent avec la Config appliquée.

---

## 10. DEC-119 appliquée : coffres de glace des 1er et 2e cadeaux (2026-12-10)

> **Remplacé en partie par le §11** (décision du 2026-12-10 soir) : le 1er cadeau ne donne plus de coffre de glace (Fête de 5 min), l'Épique+ passe au 2e cadeau, la clé au 3e. Les critères du §10.5 sur les 1er, 2e et 8e cadeaux sont remplacés par ceux du §11.5.

Choix du créateur (DEC-119) : **jour 1 = B** (coffre de glace de Steve, Épique ou mieux), **jour 2 = B** (clé de glace, Légendaire ou mieux). Les propositions A (chien) et D (skis) des §3 et §4 ne sont pas au calendrier pour l'instant ; les jours 3 à 7 restent ceux de la Config, en attendant la réponse du créateur.
Simulateur : `economy_daily_gifts_sim.py`, section 7 (contrôles I1 à I4, W1 à W3, C3, P4) et section 6 (I1c à I1e, Config ↔ sim), 200 parties ; exécuté localement le 2026-12-10 : « 40/40 contrôles OK ».

### 10.1 Calendrier de la 1re semaine (une seule fois par profil)

| Cadeau ouvert | Contenu | Coffre du cycle | Argent |
|---|---|---|---|
| 1er (fin de l'accueil, 8:45, ou 2e session) | **coffre de glace de Steve, Épique ou mieux**, ouvert avec une mise en scène ; les 20 € de Steve (`FirstEverDay1Cents`) | **remplacé** par le coffre de glace | 20 € |
| 2e | **clé de glace de Steve** (coffre Légendaire ou mieux), seule | **remplacé** par la clé | 0 (la Fête du cycle n'est **pas** donnée ce jour-là) |
| 3e à 7e | cycle actuel de la Config (`EconomyProgression.Daily`, jours 3 à 7) | pin, pin, aurore, pin, aurore | inchangé |
| 14e, 30e | **rien en plus** (la clé de glace du 14e cadeau, proposée au §4, est retirée) | cycle | inchangé |

Semaines suivantes : le cycle de la Config, inchangé (jour 1 = 3 min de recette, jour 2 = Fête de 3 min, etc.).

### 10.2 Chances des deux coffres de glace (même famille : le coffre de l'aurore sans les raretés sous le plancher)

| Coffre | Épique | Légendaire | Mythique | Divine | Config |
|---|---|---|---|---|---|
| 1er cadeau : coffre de glace « Épique ou mieux » | **47,5 %** | **32,5 %** | **13,75 %** | **6,25 %** | `EconomyShop.IceChestEpicOdds = { Epic = 3 800, Legendary = 2 600, Mythic = 1 100, Divine = 500 }` (total 8 000 : pourcentages exacts) |
| 2e cadeau : clé de glace « Légendaire ou mieux » | – | **61,9 %** | **26,19 %** | **11,9 %** | `EconomyShop.IceChestOdds` (inchangé, total 4 200 ; DEC-119 l'arrondit à 62 / 26 / 12 %) |

- Aucun objet secret, aucune pitié ; les Limited de coffre aux chances de l'aurore (1 sur 6 000 chacun), comme le coffre « Légendaire ou mieux » de Noël (COFFRES_V7 §3.8). Chances par objet : `CHANCES_PAR_OBJET.md` §3.
- **« Moins que le jour 2, mais fort »** (I3, I4) : Légendaire ou mieux 52,5 % au 1er cadeau contre 100 % au 2e ; valeur moyenne d'un doublon 195 éclats contre 317, et 161 pour un coffre de l'aurore ordinaire : le 1er cadeau vaut plus qu'un coffre de l'aurore, moins que la clé.
- **Essai écarté** : chances du sommet à partir d'Épique (65 / 25 / 8 / 2 %). Le 1er cadeau aurait valu 128 éclats en moyenne, **moins** qu'un coffre de l'aurore ordinaire du 5e cadeau.
- Config : `EconomyShop.FirstGiftIce = { "Epic", "Legendary" }` (plancher du coffre de glace du N-ième cadeau ouvert). Champs ajoutés par l'économie, **à brancher par le Lead** (`DailyGiftService`, `ChestRules.Odds` avec le plancher Épique, `LiveChecks` : la vérification actuelle de `IceChestOdds` exige « Légendaire ou mieux », il faut une règle « plancher Épique » pour `IceChestEpicOdds`).

### 10.3 Règle « pas plus vite » (COFFRES_V7 §3.5) et compensation

Joueur régulier, coffres gratuits seulement, 200 parties ; « moyenne » = semaine moyenne de fin de collection.

| Variante | Médiane | Complètes en 1 an | Moyenne | Écart à la référence (moyenne) |
|---|---|---|---|---|
| Calendrier v7 (référence) | sem. 47 | 169/200 | 47,4 | – |
| DEC-119, glace **en plus** du pin | sem. 46 | 176/200 | 46,8 | +0,6 sem. |
| **DEC-119, glace à la place du pin (retenu)** | **sem. 47** | 182/200 | **46,6** | **+0,8 sem.** |
| Retenu + clé au 14e cadeau | sem. 46 | 185/200 | 45,7 | +1,7 sem. (trop rapide) |
| Retenu + clés aux 14e et 30e | sem. 46 | 186/200 | 45,8 | +1,6 sem. (trop rapide) |

- **Compensation appliquée** : (1) les coffres de glace **remplacent** le pin du cycle des 1er et 2e cadeaux ; (2) la clé de glace du 14e cadeau (§4, 14 A) est **retirée**. L'avance reste sous 1 semaine (W1) ; avec la clé du 14e, elle dépasserait 1 semaine (W2).
- Le bruit entre variantes est d'environ ±0,3 semaine (200 parties) : « en plus » et « à la place » ne se distinguent pas vraiment ; « à la place » est retenu parce qu'il donne 2 coffres de moins, à coup sûr, et un seul coffre par cadeau (plus clair à l'écran).
- Le petit joueur (4 cadeaux par semaine) ne finit toujours pas en 2 ans : inchangé.

### 10.4 Argent, Réveil, pack

- **Argent** : 116,3 min de recette sur 30 cadeaux, contre 119,3 aujourd'hui (la Fête du 2e cadeau disparaît une fois) ; aucun palier sauté, pire palier raccourci 20,4 % (départ rapide, inchangé) (C3).
- **Réveil** : le 2e cadeau ne donne aucun argent (0 % des plaques restantes).
- **Pack « Pionnier »** (fenêtre de 24 h) : les 1er et 2e cadeaux donnent 20 € en tout, aucun ×2, aucune Fête (P4).

### 10.5 Critères d'acceptation (DEC-119)

- [ ] Profil neuf : le 1er cadeau ouvert donne 20 € (± 1 centime) et un coffre de glace Épique ou mieux, **pas** de coffre en pin ; le 2e donne la clé de glace, **ni** pin **ni** Fête.
- [ ] 1 000 ouvertures forcées en Studio (graine fixe) du coffre de glace Épique+ : jamais sous Épique ; répartition 47,5 / 32,5 / 13,75 / 6,25 % ± 4 écarts-types ; les compteurs de pitié ne bougent pas.
- [ ] Le 8e cadeau donne le jour 1 du cycle (3 min de recette, au moins 20 €), jamais un coffre de glace ; le 9e la Fête. Après une reconnexion ou un changement de serveur, aucun coffre de glace n'est redonné.
- [ ] Le 14e cadeau ne donne rien de plus que le cycle.
- [ ] Chances affichées avant l'ouverture des deux coffres de glace (bouton « Détails », CHANCES_PAR_OBJET).

---

## 11. Décision du créateur du 2026-12-10 soir : jour 1 = Fête ×2 de 5 min, coffre Épique+ au jour 2 (valeurs dans la Config, à brancher le 11/12)

Décision (transmise par le Studio Director, numéro DEC à attribuer) : (1) le cadeau du jour 1 devient une **Fête ×2 pendant 5 minutes** ; (2) le coffre de glace **Épique ou mieux** quitte le 1er cadeau pour le **2e**. Raison : le coffre de bienvenue de Marcel (DEC-130 §2, `Config/EarlyMoments.Chest` : le même coffre de glace Épique+, vers 10:00 de jeu) faisait doublon avec celui du 1er cadeau (deux coffres rares en 2 minutes).
**Rien n'entre dans la version jouée le 10/12** : Config modifiée sur la branche de l'économie seulement.
Simulateur : `economy_daily_gifts_sim.py`, section 8 (contrôles J1 à J9) ; sections 1 à 7 gardées sur le cycle d'avant (`CYCLE_DEC119`, figé). Exécuté localement le 2026-12-10 : « 51/51 contrôles OK ».

### 11.1 Ce qui change

| | Avant (DEC-119, DEC-120) | Après |
|---|---|---|
| **Cycle, jour 1** (chaque semaine) | 3 min de recette (≥ 20 €) | **Fête ×2 de 5 min** (300 s), rien d'autre |
| Cycle, jours 2 à 7 | — | **inchangés** (jour 2 : Fête de 3 min ; jours 3 à 7 en attente du créateur) |
| **1er cadeau ouvert** (fin de l'accueil) | 20 € de Steve + coffre de glace Épique+ | **20 € de Steve + Fête ×2 de 5 min** (+ le pin du cycle) ; aucun coffre de glace |
| **2e cadeau ouvert** | clé de glace (Légendaire+), seule | **coffre de glace Épique+, seul** (remplace le pin ; ni argent ni Fête ce jour-là) |
| **3e cadeau ouvert** | cycle (5 min de recette, ≥ 30 €) | **clé de glace (Légendaire+), seule** (la clé de DEC-119 recule d'un cadeau) |
| 14e cadeau | clé de glace en plus (DEC-120) | inchangé |

Réponses aux questions du Studio Director :
- **Argent du jour 1** : retiré du cycle (la Fête de 5 min vaut déjà 5 min de recette à qui joue pendant la Fête, plus que les 3 min d'avant). Les **20 € de Steve restent** au tout 1er cadeau (récit, `FirstEverDay1Cents` ; `DailyRules.MoneyFor` les donne déjà quel que soit le contenu du jour 1).
- **Fête de 180 s du jour 2** : **gardée** dans le cycle (semaines suivantes : Fête de 5 min le jour 1, de 3 min le jour 2, de 3 min le jour 6). Au 2e cadeau ouvert de la vie du profil, elle n'est pas donnée : le coffre Épique+ est seul.
- **Le jour 2, en plus du coffre** : rien au 2e cadeau ouvert (le coffre est tout le cadeau, même règle que la clé de DEC-119 : une seule révélation, « bande qui défile » de DEC-130).
- **Essai écarté** : descendre les 3 min de recette du jour 1 au jour 2 (et retirer la Fête du jour 2). Même recette dans ce simulateur, mais l'argent tombait à la 2e session au lieu des 20 € fixes du 1er jour : `economy_shop_v2_sim.py` C4 (1 h par jour, chanceux aux trouvailles) passait de 34,3 % à **38,0 % de primes** (plafond D11 : 35 %). La Fête n'est pas une prime (elle multiplie ce que paient les clients).
- **La clé de glace de DEC-119** (Légendaire+, ancien 2e cadeau) passe au **3e cadeau**. Les deux coffres rares ne tombent jamais le même jour et l'escalade est gardée (Épique+ puis Légendaire+ : 195 puis 317 éclats de valeur moyenne). **À confirmer par le créateur** : il n'a parlé que du coffre Épique+ ; variante B ci-dessous.

### 11.2 Chiffres (simulation exécutée le 2026-12-10)

| Contrôle | Résultat |
|---|---|
| Recette sur 30 cadeaux (Fête prise tout de suite, cas le plus fort) | **116,3 → 124,3 min (+6,9 %)**, tous profils ; garde-fou J5 : +10 % au plus |
| Paliers (C1 / J5) | aucun palier sauté ; pire palier raccourci 14,8 % (départ rapide, contre 20,4 % avant) |
| Pack « Pionnier » (24 h) | 1er + 2e cadeaux = 5,28 min de recette (contre 0,28 avant ; le pack donne 20 min + 30 min de ×2) ; 1re semaine 23,3 min (< 60 % du pack) |
| **Réveil** (rejoué seconde par seconde, `economy_onboarding_sim` avec la Fête) | cadeau à 8:20 ; **carnet à 10:45 au lieu de 13:10 (−2 min 25 s)** ; 163 € de clients en plus ; le coffre de Marcel (10:00) tombe toujours avant le carnet |
| Collection (régulier, 200 parties) | **identique** à avant : 3 coffres de glace au calendrier, avance moyenne +1,70 semaine (+1,85 avec le coffre de Marcel compté en plus) ; garde-fou DEC-120 : 2,5 semaines |
| D11 | Fête ×2 gagnée (jamais ×3, jamais vendue), 300 s ≤ reste max 540 s et ≤ 1 800 s par jour |

**Point à montrer au créateur (DEC-124 : « ne corrige pas sans moi ce qui changerait beaucoup les choses »)** : la Fête du tout 1er cadeau, prise tout de suite, **coupe la fin du Réveil de moitié** (4 min 50 → 2 min 25 entre le cadeau et le carnet). Elle remplit le creux d'épargne d'avant le carnet (moins de temps mort) mais avance le carnet d'environ 2 min 30. Trois façons de la donner :
- **A (recommandée, la plus simple)** : la Fête démarre à l'ouverture, 5 min, compte à rebours visible. Carnet vers 10:45.
- B : au tout 1er cadeau seulement, la Fête va dans la réserve ; le joueur la lance quand il veut (badge sur la réserve).
- C : au tout 1er cadeau seulement, la Fête démarre d'elle-même à l'achat du carnet.

### 11.3 Variante B pour la clé de glace (si le créateur ne veut qu'un coffre de glace dans la 1re semaine)

Le 2e cadeau garde la **clé de glace seule** (Légendaire+, DEC-119) et le coffre Épique+ disparaît du calendrier (le joueur l'a déjà reçu de Marcel). Config : `FirstGiftIce = { [2] = "Legendary" }`. Collection : avance moyenne +1,15 semaine (au lieu de +1,70). Argent : identique à 11.2.

### 11.4 Valeurs posées dans la Config (branche de l'économie)

- `EconomyProgression.Daily.Days[1] = { day = 1, partySeconds = 300 }` (avant : `moneyMinutes = 3, moneyMinCents = 2000`) ; `Days[2]` à `Days[7]` inchangés.
- `EconomyShop.FirstGiftIce = { [2] = "Epic", [3] = "Legendary" }` (table à trous : index 1 vide).
- Inchangés : `FirstEverDay1Cents = 2000`, `IceKeyMilestones = { 14 }`, `Boosts.Party` (×2, 180 s, reste max 540 s, 1 800 s par jour), `IceChestEpicOdds`, `IceChestOdds`.
- Simulateurs alignés : `economy_shop_v2_sim.py` (argent des jours 3, 6, 7 ; 20 € au tout 1er cadeau ; Fêtes en réserve aux jours 2 et 6, celle du jour 1 démarrant à l'ouverture), `skilltree_xp_sim.py` (`DAILY`, lu par `economy_progression_check.py`), `economy_onboarding_sim.py` (option `gift_party_s`, sans effet par défaut).

### 11.5 Critères d'acceptation (testables)

- [ ] Profil neuf : le 1er cadeau ouvert donne 20 € (± 0), une Fête ×2 de **300 s exactement** (pas 180 s + arbre), le coffre du cycle et **aucun** coffre de glace ; l'aperçu du cadeau affiche « 20 € + Fête 5 min ».
- [ ] Le 2e cadeau ouvert donne le coffre de glace Épique+ seul (ni argent, ni Fête) ; le 3e la clé de glace seule ; le 4e le jour 4 du cycle.
- [ ] Le 8e cadeau donne la Fête de 5 min (cycle, jour 1), sans argent ni coffre de glace ; le 9e la Fête de 3 min (cycle, jour 2).
- [ ] Une Fête déjà active est prolongée sans dépasser `MaxRemainingSeconds` (540 s) ; le temps de Fête compte dans `DailyCapSeconds` ; jamais ×3 (Fête + Coup de feu : le plus fort des deux).
- [ ] Après une reconnexion ou un changement de serveur, aucun coffre de glace n'est redonné (numéro de cadeau = `streak`).
- [ ] Le coffre de bienvenue de Marcel (10:00) et le 1er cadeau ne donnent jamais deux coffres de glace dans la même session.
