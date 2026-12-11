# Plan complet de la boutique Robux

> **DEC-161 (2026-12-11) : boutique de la sortie réduite à 6 produits** : pack Pionnier 99, VIP 199, Argent ×2 399, coffre du sommet 49, sommet ×5 199, clé de glace 249. **Le coffre de l'aurore (129 / 499 R$) et le pass de saison (299 R$) passent en mise à jour** ; le tampon « Meilleure affaire » va au lot de 5 du sommet. Raisons et contrôles : `docs/design/SORTIE_ALLEGEE.md` §2 et `tools/validation/economy_sortie_allegee_sim.py` (D1 à D6). Les tableaux ci-dessous restent la référence complète pour les mises à jour.

Dernière mise à jour : 2026-12-11 (DEC-148 : pass de saison 299 R$, VIP plus fourni, voir PASS_SAISON.md). Auteur : game-economy-designer. Demande : créateur, 2026-12-11 (DEC-134).

**Statut : PROPOSITION.** Rien n'est codé, aucune Config n'est changée, aucun produit Robux n'existe. Le seul prix déjà validé est le pack « Pionnier » à 99 Robux (DEC-107). Tout le reste attend l'accord du créateur, produit par produit.

Abréviation : « R$ » = Robux. « € » = argent du jeu.

---

## 1. Résumé d'une page

**Ce qu'on vend le 26/12.** Huit produits, pas plus.

| Rayon | Produit | Prix proposé | Pourquoi ce prix |
|---|---|---|---|
| Packs | **Pack Pionnier** (une seule fois) | **99 R$** (validé) | Prix d'appel. C'est vraiment la meilleure affaire de la boutique. |
| Pass | **Pass VIP** (titre doré, tag de chat) | 199 R$ | Marche du milieu. Contenu encore mince : voir §3.2. |
| Pass | **Argent ×2** (pour toujours) | 399 R$ | Prix fort du rayon. Il entre dans un paquet de 400 R$. |
| Coffres | Coffre du sommet | 49 R$ | Le plus petit achat possible. |
| Coffres | Coffre du sommet ×5 | 199 R$ | Remise réelle de 19 %. |
| Coffres | Coffre de l'aurore | 129 R$ | Sert de repère pour le lot. |
| Coffres | **Coffre de l'aurore ×5** | 499 R$ | Remise réelle de 23 %. Tampon « Meilleure affaire » (vrai, calculé). |
| Coffres | Clé de glace (Légendaire ou mieux) | 249 R$ | Le coffre de Steve. Prix haut du rayon. |

Un coffre acheté en Robux est **le même coffre** qu'un coffre gagné : mêmes chances, même garantie, même ouverture dans l'arène.

**Ce qui reste gratuit.** Tout le jeu. Tous les coffres se gagnent aussi en jouant (cadeau du jour, quêtes, argent du jeu). Les boosts ×3 à ×5 ne se vendent jamais.

**Comment on achète.** Croix droite ouvre la Boutique. L1 et R1 changent d'onglet. Croix sur un prix ouvre la fenêtre de Roblox. Deux pressions, jamais moins. Après l'achat : un tampon « À TOI », les récompenses volent vers le HUD, puis un écran « Merci » court et passable.

**Ce qu'on ressent.** Du bois, du laiton, des tampons, des grelots : le style du Carnet. Chaque étape a son animation et son son (§5 et §6). Aucune animation ne tourne en boucle pour attirer l'œil.

**Ce qu'on s'interdit.** Pas de fenêtre d'achat qui s'ouvre toute seule. Pas de faux prix barré. Pas de « presque gagné ». Pas de « dernière chance ». Un plafond de coffres Robux par jour (proposé : 5).

**Le calendrier.** Pour le 26/12 : les 8 produits, l'onglet « Pass », les boutons d'achat des coffres, le tampon et le vol vers le HUD, avec des sons provisoires. Après : l'onglet « À la une », l'offre de la semaine, le kiosque dans le village, les sons originaux, « Plus de place », les habillages exclusifs.

**Quatre alertes à lire avant de décider.**
1. **Coût réel d'une Divine.** Avec ces prix, la Divine garantie (30e coffre de l'aurore) coûte au pire 2 994 R$, environ 37 €. Une Divine précise coûte en moyenne environ 16 000 R$, soit environ 200 €. D'où le plafond par jour.
2. **Ce que l'argent réel achète.** Depuis DEC-134, des Robux donnent des objets tirés au hasard, dont certains donnent un avantage hors course (vitesse, compagnons, affiche). Ce n'est plus « cosmétique seulement » : il ne faut pas l'écrire dans la description du jeu.
3. **Utilité des objets.** Le sac, les compagnons et la pose par modèles sont encore éteints dans la Config. Vendre en Robux un objet qu'on ne peut ni poser ni équiper serait trompeur. À vérifier avant d'ouvrir la vente.
4. **Le gel est le 15 ou le 16/12.** Les coffres en Robux ajoutent un chemin d'argent réel à relire et à tester. Ils ont leur propre interrupteur : si un test échoue, on lance sans eux.

---

## 2. Cadre

### 2.1 Décisions suivies

| Décision | Ce qu'elle impose ici |
|---|---|
| DEC-134 | Coffres aussi achetables en Robux au lancement. Chances par objet avant l'achat, PolicyService, déclaration au questionnaire. Prix validés par le créateur avant toute création. |
| DEC-118 | Sortie le 26/12. Boutique = pack Pionnier, VIP, ×2. |
| DEC-101, DEC-107 D | Le pass ×2 est permis et gardé. Le prestige doit suivre vite. |
| DEC-107 | Pack à 99 R$, une fois, 7 jours réels (DEC-135, remplace 24 h). Prix lus avec `GetProductInfo`. |
| DEC-120, DEC-121 | Motoneige Pionnier en Divine dans le pack. VIP = titre doré et tag. |
| DEC-119, DEC-130 | Coffres de glace en cadeau. Coffres rares en vente. Réductions par quêtes et intempéries. |
| DEC-133 | Ouverture dans l'arène 3D. Obsidienne pour le Limited. |
| DEC-122 | Tout est passable. Réglage « Réduire les flashs ». |
| DEC-131 | Jusqu'au 26/12, seules entrent les choses déjà décidées et les corrections. |

### 2.2 Ce qui existe déjà

- Code, drapeau éteint : `Features.RobuxShop`, `RobuxShopService`, `RobuxPasses`, `RobuxShopView`, `PackCelebration`.
- Coffres : `ChestService`, `ChestBuyRules` (achat en €), `OddsView`, `ChestOddsView` (chances par objet), `RegionPolicyService.CheckPaidChest`, arène 3D.
- Onglets de la Boutique : « Cadeau du jour » et « Coffres » (`UI/ShopTabs`), ouverts par croix droite.
- Valeurs : `Config/Monetization` (pack, ×2, VIP, budget), `Config/EconomyShop` (chances, garanties).
- Simulateurs : `economy_robux_shop_sim.py` (28/28), `economy_chest_launch_sim.py` (20/20).
- Règles d'honnêteté de l'ouverture : `docs/ui/OUVERTURE_COFFRE.md` §1.

### 2.3 Contrôle demandé : rien ne vend un multiplicateur interdit

**Résultat : aucun nouveau multiplicateur dans ce plan.** Contrôles M1 et M2 du nouveau simulateur (§13).

- Seuls deux produits touchent la recette, et ils sont déjà décidés : le pass ×2 (permanent) et le ×2 de 30 min du pack.
- Le VIP garde un facteur d'argent de 1.
- Le budget des multiplicateurs permanents est plein (×2,20). Tout nouveau facteur vendu est donc refusé d'office.
- Les boosts ×3, ×4 et ×5 restent gagnés en jeu seulement. Aucun coffre n'en contient aujourd'hui.

**Contradictions trouvées. Je ne corrige rien, je signale.**

| N° | Contradiction | Qui tranche |
|---|---|---|
| C-A | La skill `tycoon-economy-balancing` §1, la fiche de mon rôle, l'audit (« uniquement cosmétique ») et le critère 16 du GDD disent encore « aucun multiplicateur vendu ». DEC-101, DEC-107 D et DEC-118 disent le contraire. Les textes sont en retard sur les décisions. | Studio Director (skill, agent) ; moi pour le GDD, sur demande |
| C-B | Règle du Studio du 2026-12-09 (DEC-107) : « aucun boost de chance dans un produit Robux ». Or le chocolat chaud de chance (Commun) sort des coffres. Avec DEC-134, un produit Robux peut donc donner de la chance, au hasard. Le contrôle R4 de `economy_robux_shop_sim.py` et l'en-tête de `Config/Monetization` l'affirment encore. Roblox l'accepte si l'effet est chiffré et les chances mises à jour, ce qui est déjà fait. | Créateur (question 5) |
| C-C | Garde-fou de DEC-097 point 14 : « les coffres ne seront jamais vendus en Robux et aucun bonus ne touche l'argent ». DEC-134 le remplace. Conséquence : des Robux donnent, au hasard, de la vitesse hors course, des compagnons à capacités, le canon à neige doré et l'affiche (+20 % de clients pendant 15 min). L'effet sur l'argent est négligeable (M2 : environ 2 200 R$ par minute de recette gagnée). L'effet sur l'image ne l'est pas. | Créateur (question 5) |
| C-D | DEC-130 point 5 : réductions pendant les intempéries. En Robux, c'est contraire à la règle de Roblox : une remise offerte « pour un temps très court » n'est pas loyale. | Proposé : ces réductions restent en € seulement |
| C-E | DEC-129 point 6 : « l'utilité des coffres sera trouvée plus tard ». `Features.Bag`, `ItemsV7`, `Companions` et `StationModels` sont à `false` le 2026-12-11. | Lead (état réel au 26/12), puis créateur |
| C-F | Les 5 Limited de coffre (1 sur 6 000 par coffre de l'aurore) ne sont pas encore dans la Config. Le jour où ils y entrent, un Limited précis vaut en moyenne environ 600 000 R$. | Plafond obligatoire avant ce jour (§9.2) |

---

## 3. Le contenu

### 3.1 Grille de prix par palier

Les prix les plus courants des pass sur Roblox, mesurés le 4 décembre 2026 sur 2 722 jeux, sont 99, 199, 299, 149, 399, 49, 249 et 499 R$. La plupart des jeux se tiennent entre 100 et 300 R$. Je reste sur ces marches.

| Palier | Produit | Quand | Rôle du prix |
|---|---|---|---|
| 49 R$ | Coffre du sommet | 26/12 | **Porte d'entrée.** Le premier achat doit être petit. |
| 99 R$ | Pack Pionnier | 26/12 | **Prix d'appel.** 2,5 fois moins cher par minute de recette que le meilleur lot de coffres (contrôle G7). |
| 129 R$ | Coffre de l'aurore | 26/12 | **Repère.** Il rend le lot de 5 lisible : 129 à l'unité, 100 dans le lot. Ce n'est pas un piège : même valeur par Robux que les autres coffres à l'unité (G5). |
| 149 R$ | Habillage de motoneige exclusif | après | Cosmétique direct, sans hasard. |
| 199 R$ | Pass VIP ; coffre du sommet ×5 | 26/12 | **Milieu.** Le double du pack, la moitié du ×2. |
| 249 R$ | Clé de glace | 26/12 | **Ancre haute** des coffres à l'unité. Légendaire ou mieux garanti. |
| 299 R$ | Pass « Plus de place » | après | Confort. |
| 399 R$ | Pass Argent ×2 | 26/12 | **Ancre du rayon Pass.** À côté, le VIP paraît abordable. |
| ~~399 R$~~ **299 R$** | Pass de saison (piste dorée) | saison 1, mise à jour 1 | **DEC-148** : 299 R$, piste gratuite à côté. Contenu proposé : `PASS_SAISON.md` (cosmétiques exclusifs + coffres Épique minimum). « Plus de place » doit alors quitter la marche 299 du rayon Pass. |
| 499 R$ | Coffre de l'aurore ×5 | 26/12 | **Meilleure affaire** des coffres (G6). |
| 799 R$ | Lot « Grand domaine » (contenu fixe, sans hasard) | à étudier | Seulement avec des chiffres réels. |
| 1 000 à 1 500 R$ | Rien | — | Voir ci-dessous. |

**Pourquoi rien au-dessus de 499 R$ au lancement.** Le public est jeune. Le contenu dure 29 h. Sur les 174 grands jeux étudiés qui vendent des pass, 12 seulement ont un pass dans les quatre paliers. Un prix à 1 500 R$ sans contenu à la hauteur abîme l'image. Ce palier attend le pass de saison et de vrais chiffres.

**Les paniers.** Un paquet de 400 R$ paie le pack, le VIP et un coffre du sommet (347 R$), ou le pass ×2 seul (399 R$). Un paquet de 800 R$ paie le pack, le VIP et le ×2 (697 R$). Contrôle G3.

**Prix par région.** Je recommande d'activer la tarification gérée de Roblox (« Managed pricing ») pour les pass. Roblox annonce 26 % de joueurs payants en plus avec les prix par région (chiffre de Roblox, avril 2025, non vérifié chez nous). Le jeu lit déjà ses prix avec `GetProductInfo` : rien à changer dans le code. C'est une action du créateur dans Creator Hub.

### 3.2 Offre de départ : le pack Pionnier

Contenu inchangé (DEC-107, DEC-120) : 20 min de recette (50 000 € au moins), clients ×2 pendant 30 min de jeu, motoneige Pionnier, enseigne dorée, 3 thermos.

- **Une seule présentation.** À la fin du Réveil, une petite carte dit « Steve a une offre de bienvenue ». Elle ne bloque rien. La Boutique ne s'ouvre pas toute seule.
- **Fenêtre.** **7 jours réels** (DEC-135, qui remplace les 24 h de DEC-107 ; question 4 tranchée). Un enfant doit souvent demander à un parent : 24 h ne laissent pas ce temps. Le minuteur reste vrai et ne repart jamais.
- **Objets exclusifs pour toujours.** Règle déjà posée : jamais en coffre, en saison ni en événement.

### 3.3 Les pass

| Pass | Contenu au 26/12 | Prix | Remarque |
|---|---|---|---|
| **VIP** | Titre doré, tag « VIP » dans le chat ; **DEC-148 (A5, avant la sortie)** : + traînée dorée à ski et habillage de motoneige « Nuit d'or » (recoloration dans `Config/Snowmobile.Skins`), sans effet de jeu ; contrôle V1 de `economy_robux_prices_sim.py` (`PASS_SAISON.md` §8) | 199 R$ | Le belvédère arrive à la mise à jour 1. |
| **Argent ×2** | Clients ×2 pour toujours ; primes, cadeaux et hors ligne aussi | 399 R$ | Il divise par deux la durée du contenu : 29 h deviennent environ 14 h 40. Le prestige doit sortir dans les deux semaines. |
| Plus de place (après) | 5e place de sac, +20 décors, 2e garage | 299 R$ | Dépend du sac et des véhicules, encore éteints. |

Aucun lot « VIP + ×2 » au lancement. Roblox ne sait pas vendre deux pass en un. Un joueur qui en a déjà un paierait deux fois.

### 3.4 Les coffres en Robux

**Principe.** Un produit Robux ajoute N coffres **à la réserve**. Ce sont les coffres normaux. Ils s'ouvrent par le chemin normal. Il n'y a pas de « coffre Robux » à part.

| Produit | Coffres | Prix | Par coffre | Remise |
|---|---|---|---|---|
| Coffre du sommet | 1 | 49 R$ | 49 | — |
| Coffre du sommet ×5 | 5 | 199 R$ | 39,8 | −19 % |
| Coffre de l'aurore | 1 | 129 R$ | 129 | — |
| Coffre de l'aurore ×5 | 5 | 499 R$ | 99,8 | −23 % |
| Clé de glace | 1 | 249 R$ | 249 | — |

**D'où viennent ces prix.** Un coffre a une valeur attendue, en minutes de vitrine : sommet 13,75, aurore 35,59, clé de glace 71,56. À l'unité, un Robux achète la même valeur partout : entre 3,48 et 3,62 R$ par minute, écart de 4 % (contrôle G5). Aucun coffre n'est un piège. Le lot de l'aurore descend à 2,80 : c'est lui qui porte le tampon.

**Pourquoi ces trois coffres.** DEC-130 parle des coffres « les plus rares ». Le pin et l'alpin restent en € : ils sont trop peu chers pour valoir un achat réel. Le coffre de glace « Épique ou mieux » reste un cadeau.

**Règles.**
- Mêmes chances, même garantie, même compteur que les coffres gagnés ou achetés en €.
- En vente seulement après l'ouverture du coffre de bienvenue (vers 8 à 10 min). Jamais pendant le Réveil.
- Réserve pleine (99) : refus **avant** la fenêtre de Roblox. Un coffre payé n'est jamais perdu.
- Plafond par jour : §9.2.
- Joueur restreint (PolicyService) : rayon masqué, message bienveillant, chemins gratuits ouverts.
- Les prix « extrêmes » en € des coffres rares (DEC-130 point 3) ne sont pas encore fixés. Ils devront donner au Robux un taux cohérent avec celui-ci.

### 3.5 Premier achat, offres tournantes, mise en avant (après le lancement)

| Idée | Règle | Quand |
|---|---|---|
| **Cadeau du premier achat** | Au premier achat Robux, quel qu'il soit : un titre « Ami de la vallée » et un mot de Steve. Contenu fixe, sans hasard, sans minuteur. | Mise à jour 1 |
| **Offre de la semaine** | Un cosmétique direct, du lundi au dimanche, à son prix normal. Il revient au plus tôt 8 semaines après, et c'est écrit. | Mise à jour 1 |
| **Promotion** | Vraie remise datée, 3 jours au moins. Un même produit est en promotion 7 jours sur 28 au plus. Jamais deux fois de suite. | Plus tard |
| **À la une du jour** | Change seulement l'ordre d'affichage. Aucun prix ne bouge. | Mise à jour 1 |
| **Vitrine du jour** | Elle existe déjà, en € du jeu (`Features.Shop`). La rotation quotidienne reste gratuite. | Selon les chiffres |
| **Soldes d'intempérie, réductions de quête** | En € seulement (C-D). | Avec DEC-130 |
| **Semaine d'ouverture** | Titre « Pionnier de la première heure » offert à tous ceux qui jouent du 26/12 au 1/1. Gratuit. | 26/12 si le temps le permet |

### 3.6 Cosmétiques possibles avec les assets existants

Vente directe, sans hasard. Aucun n'existe déjà dans un coffre (règle « chaque rareté a ses objets propres »).

| Cosmétique | Ce qu'il réutilise | Effort |
|---|---|---|
| Habillages de motoneige exclusifs (2 ou 3) | Recoloration par Config, comme Pionnier, Flammes et Chrome | Art : couleurs à valider en Play |
| Titres exclusifs | Système du titre VIP | Texte seulement |
| Enseignes de guichet | Enseigne dorée du pack | Art : variantes de matière |
| Traînées à ski | Traînées existantes (flocons, brume, étoiles) recolorées | Petit |

Pas de vêtement (DEC-100). Pas de cadre de nom sous Mythique (DEC-100).

---

## 4. Le parcours d'achat

### 4.1 D'où on ouvre la boutique

| Entrée | Détail | Quand |
|---|---|---|
| **HUD** | Médaillon « Boutique », croix droite (touche R, bouton tactile). Existe déjà. | 26/12 |
| **Carte de fin du Réveil** | « Steve a une offre de bienvenue ». Une fois. Ne bloque rien. | 26/12 |
| **Tampon « ×2 »** près du revenu par minute | Immobile. Ouvre l'onglet Pass. Une pastille, une seule fois. | Mise à jour 1 |
| **Marcel**, à son comptoir | Il offre le coffre de bienvenue : il devient « monsieur coffres ». « Parler à Marcel » ouvre l'onglet Coffres. | Mise à jour 1 |
| **Boutique de souvenirs** du village | « Regarder la vitrine » ouvre l'onglet Style. Une enseigne en bois, aucun panneau « PROMO » dans le monde. | Mise à jour 1 |

**Jamais** : à l'arrivée dans le jeu, pendant le Réveil, après un refus « il te manque X € », après une ouverture de coffre.

### 4.2 Les onglets

| Onglet | Contenu | Ouvert d'office quand |
|---|---|---|
| **Cadeau du jour** | Cadeau, boosts gagnés. Gratuit. Existe. | Le cadeau est prêt |
| **À la une** | Pack Pionnier, meilleure affaire, rappel du gratuit | Sinon (mise à jour 1) |
| **Coffres** | Réserve, ouvrir, acheter en € ou en Robux, chances | — |
| **Pass** | VIP, Argent ×2 | — |
| **Style** | Cosmétiques directs | Après le lancement |

Le gratuit est toujours le premier onglet. Au 26/12, sans « À la une » : Cadeau du jour, Coffres, Pass. Le pack s'affiche en tête de l'onglet Pass.

### 4.3 Maquette de l'écran principal (onglet « À la une »)

```
+== BOUTIQUE ============================================== [Rond] Fermer ==+
| [L1]  Cadeau du jour (o) |  À LA UNE  |  Coffres  |  Pass  |  Style  [R1] |
+---------------------------------------------------------------------------+
| (punaise)  PACK PIONNIER        (punaise)  | COFFRES                      |
| Une seule fois          Encore 6 j 04 h    | Coffre de l'aurore x5        |
| +--------------+  20 min de recette        | [tampon] MEILLEURE AFFAIRE   |
| | motoneige 3D |  Clients x2, 30 min       | 499 R$  (100 R$ pièce)       |
| | qui tourne   |  Motoneige Pionnier       | À l'unité : 129 R$           |
| +--------------+  Enseigne dorée           | [Carré] Détails              |
|                   3 thermos de vitesse     | ---------------------------- |
|           [  Croix   99 R$  ]              | PASS                         |
| ------------------------------------------ | Argent x2           399 R$   |
| GRATUIT AUJOURD'HUI                        | Pass VIP            199 R$   |
| Cadeau du jour prêt · Quêtes : 2 coffres   | Mes achats                   |
+-- [Croix] Acheter  [Carré] Détails  [L1][R1] Onglets  [Rond] Fermer ------+
```

Le minuteur du pack dépend de la question 4. Maquette de l'onglet « Coffres » (26/12) :

```
+== BOUTIQUE ============================================== [Rond] Fermer ==+
| [L1]  Cadeau du jour  |  COFFRES  |  Pass                           [R1]  |
+---------------------------------------------------------------------------+
| MES COFFRES                            | CHANCES · coffre de l'aurore     |
| > Coffre de l'aurore    2 en réserve   | Rare 20 %       Mythique 11 %    |
|     [ Ouvrir ]   < 1 >                 | Épique 38 %     Divin 5 %        |
|   Coffre du sommet      0 en réserve   | Légendaire 26 %                  |
|   Clé de glace          0 en réserve   | [Carré] Détails (chaque objet)   |
+---------------------------------------------------------------------------+
| EN PRENDRE D'AUTRES · coffre de l'aurore                                  |
| [ 1 200 000 € ]    [ 1 · 129 R$ ]    [ 5 · 499 R$ ] <- MEILLEURE AFFAIRE  |
| En Robux aujourd'hui : 0 sur 5                                            |
+-- [Croix] Ouvrir ou acheter  [Carré] Détails  [Triangle] Derniers --------+
```

La sélection d'entrée est toujours sur un coffre **en réserve**, jamais sur un bouton d'achat (règle existante : aucun achat par habitude).

### 4.4 Parcours à la manette PS5

```
HUD
 |  croix droite
 v
BOUTIQUE  (onglet Cadeau du jour si le cadeau est prêt, sinon À la une)
 |  L1 / R1 : onglet        croix ou stick : carte        Rond : fermer, toujours
 |  la carte choisie se déplie toute seule : contenu ligne par ligne, prix
 |
 +-- [Carré] Détails  -->  CHANCES de chaque objet (total 100 %)  --Rond--> retour
 |
 +-- [Croix] sur le prix
        |   refus AVANT la fenêtre : réserve pleine, plafond du jour, région, déjà acheté
        v
     FENÊTRE DE ROBLOX  (c'est elle, la confirmation ; elle marche à la manette)
        |-- Annuler  -->  retour à la carte. Aucun message, aucune relance.
        +-- Acheter  -->  « Patiente... »  (le serveur traite le reçu)
               v
            TAMPON « À TOI »  -->  les récompenses volent vers le HUD
               v
            MERCI  (1,5 à 4 s, passable dès la 1re image)
               |-- pack   : célébration de Steve (existante), puis le jeu
               |-- pass   : l'effet se voit tout de suite dans le monde, puis le jeu
               +-- coffre : [Croix] Ouvrir maintenant  -->  ARÈNE 3D
                            [Rond]  Plus tard           -->  réserve
```

- Deux pressions pour acheter : Croix sur le prix, puis la fenêtre de Roblox. Pas de troisième écran de confirmation : la fenêtre de Roblox en est une, avec le prix réel.
- Rond ferme depuis partout, en une pression.
- Rien n'est jamais sans sélection à la manette.
- Souris et toucher : boutons de prix de 52 px de référence au moins.
- Sur PS5, les Robux s'achètent dans le PlayStation Store. Un achat réel sur PS5 est obligatoire avant le lancement.

### 4.5 L'écran de remerciement

| Achat | Ce qu'on voit | Durée |
|---|---|---|
| Pack | `PackCelebration` existante : Steve, confettis, pièces sur la plaque d'argent, ticket de la motoneige | 12 s au plus |
| Argent ×2 | Le revenu par minute du HUD double en roulant, éclat doré | 2 s |
| VIP | La caméra tourne 1,5 s autour du joueur, le titre doré s'allume lettre par lettre | 2,5 s |
| Coffres | Les coffres tombent un par un dans la réserve, avec un rebond. Le bouton « Ouvrir maintenant » est choisi. | 1,5 s |
| Premier achat (mise à jour 1) | En plus : carte manuscrite de Steve, « Merci. Ça aide la station. » | +2 s |

Tout se passe avec Croix, Rond ou « Passer ». Le texte remercie. Il ne propose jamais un autre achat.

---

## 5. Le juice : animations et effets

Style : Carnet d'Émile (DEC-076). Bois gravé, papier, punaises, laiton, tampons encrés. Outil : `UI/Motion` (skill `motion-design`).

| Étape | Ce qu'on voit | Durée | Mode calme |
|---|---|---|---|
| **Ouverture** | La planche monte du bas. Trois punaises se plantent en cascade. Les cartes se posent de gauche à droite. | 0,25 s + 3 × 40 ms | Fondu seul |
| **Changement d'onglet** | L'intercalaire se soulève, la page tourne. | 0,2 s | Fondu |
| **Sélection** | La carte se lève de 4 px, penche d'un degré, son ombre grandit. Un liseré de laiton se dessine. L'objet 3D tourne lentement. Vibration très courte. | 0,12 s | Liseré seul |
| **Prix barré** | Le prix à l'unité s'écrit. Un trait de crayon brun le barre. Le prix du lot se tamponne à côté. | 0,35 s | Affiché d'emblée |
| **« Meilleure affaire »** | Un tampon encré frappe une fois, penché de 6°, avec un petit rebond. Puis il ne bouge plus. | 0,18 s | Affiché d'emblée |
| **Appui sur le prix** | Le bouton de laiton s'enfonce. Un éclat de givre part du bord. | 0,08 s | Changement de teinte |
| **Attente** | « Patiente… », un flocon tourne. | selon Roblox | Texte seul |
| **Achat confirmé** | Tampon vert « À TOI » (ou « REÇU ») qui frappe la carte. La carte tressaute de 3 px. Vibration courte et franche. | 0,25 s | Tampon sans secousse |
| **Vol vers le HUD** | Les icônes quittent la carte en arc et rejoignent leur place : billets vers la plaque d'argent, coffres vers le médaillon Boutique, motoneige vers son médaillon. À l'arrivée, le médaillon gonfle de 8 % et le compteur roule. | 0,6 s, 60 ms entre deux | Compteur qui roule seul |
| **Célébration** | Selon l'achat, §4.5. | 1,5 à 12 s | Sans confettis ni caméra |
| **Fermeture** | La planche redescend. | 0,2 s | Fondu |

**Règles du juice.**
- Une animation qui attire l'œil joue **une fois** par ouverture. Rien ne clignote, rien ne pulse en boucle.
- Le prix barré n'existe que dans deux cas : un lot comparé à son unité, ou une promotion datée. Jamais une « valeur » inventée.
- Un seul tampon « Meilleure affaire » par onglet. Il est posé par le calcul (contrôle G6), pas à la main.
- Le minuteur du pack est en encre calme. Pas de rouge, pas de battement.
- Tout respecte « Réduire les mouvements », « Réduire les flashs » et les effets visuels « Désactivés ».
- Budget : 60 images par seconde sur PS5. Les objets 3D des cartes ne tournent que sur la carte choisie.

---

## 6. Les sons

Famille sonore du jeu : bois, laiton, grelots, cloches alpines, neige. Rien d'électronique, aucun son de casino.

**Trois sources permises.**
1. **Enregistrement maison** au téléphone. C'est le plus sûr : le son nous appartient.
2. **Bibliothèque audio de Roblox** (Toolbox, créateur « Roblox »), comme pour les sons actuels.
3. **Sons sous licence CC0** (domaine public), licence relue et notée pour chaque fichier.

Aucun son tiré d'un autre jeu. L'envoi d'un son sur le compte est une action du créateur.

| Clé proposée | Moment | Description | Durée | Comment l'obtenir | Provisoire |
|---|---|---|---|---|---|
| `ShopBell` | Ouverture | Clochette de porte de magasin de village, une note claire, puis le bois qui glisse | 0,5 s | Maison : petite clochette. Toolbox : « shop door bell » | `UiOpen` |
| `UiTab` | Onglet | Page de carnet qui tourne | 0,3 s | Existe | — |
| `UiMove` | Sélection | Tic de bois très léger | 0,05 s | Existe | — |
| `ShopPencil` | Prix barré | Trait de crayon sur du papier, sec | 0,2 s | Maison : crayon gras sur carton | `Tick` grave |
| `ShopStamp` | Tampon | Tampon encreur sur papier épais : un coup mat, un peu de bois dessous | 0,2 s | Maison : tampon sur un bloc posé sur une table | `Place` aigu |
| `ShopPress` | Appui sur le prix | Bouton de laiton qui s'enfonce, clic grave et court | 0,1 s | Maison : interrupteur ancien. Toolbox : « brass click » | `UiConfirm` |
| `ShopTill` | Achat confirmé | Tiroir-caisse en bois qui s'ouvre, une clochette de comptoir, pas de « ka-ching » métallique | 0,6 s | Maison : tiroir et sonnette de comptoir | `Purchase` |
| `ShopCoinFly` | Chaque objet qui vole | Petite pièce, un demi-ton plus haut à chaque objet | 0,15 s | Existe : `Coin`, hauteur réglée | `Coin` |
| `ShopLand` | Arrivée au HUD | Pièce qui tombe dans un bol en bois | 0,2 s | Maison : pièce dans un bol | `Reward` court |
| `ShopChestDrop` | Coffre dans la réserve | Coffre de bois posé dans la neige, ferrures qui tintent | 0,4 s | Maison : boîte en bois sur un tapis | `ChestThud` |
| `ShopX2Roll` | Revenu qui double | Compteur mécanique qui défile, puis une cloche | 1,2 s | Maison : cliquet. Toolbox : « counter tick » | `PadHold` puis `Star` |
| `ShopVipGlow` | Titre VIP | Scintillement doré qui monte, grelots fins | 1 s | Toolbox : « sparkle rise » | `BoostGet` |
| `ShopThanks` | Merci | Quatre notes montantes de cloches alpines et un accord d'accordéon, chaleureux | 1,5 s | À composer ou à trouver en CC0 | `JoyFanfare` |
| `UiClose` | Fermeture | Bois qui se pose | 0,3 s | Existe | — |

**Mixage.** Les sons de la boutique passent sous la musique sans la couper. `ShopTill` et `ShopThanks` sont les deux seuls sons forts. Vibrations manette : courte à la sélection, franche au tampon.

Au 26/12 : les sons provisoires de la dernière colonne, avec une hauteur différente. C'est la méthode déjà suivie pour les coffres.

---

## 7. Le lien avec l'arène 3D

- **Après un achat de coffres.** « Ouvrir maintenant » lance la transition existante : écran noir, ligne de lumière, grotte de glace. Aucun écran entre les deux.
- **Un lot de 5.** Aujourd'hui, l'arène sert pour un coffre seul, et les bandes pour 2 à 10. Je propose : le premier coffre du lot dans l'arène, puis le choix entre « Ouvrir les 4 autres » (bandes, 3 s chacune) et « Un par un ».
- **Sur la carte du coffre.** Le coffre s'affiche en 3D, dans son habit de l'arène. Il tourne quand la carte est choisie.
- **Égalité.** Un coffre payé en Robux a la même mise en scène qu'un coffre gagné. Ni plus belle, ni plus longue, ni plus chanceuse.
- **Honnêteté de la roue.** Les objets du cercle sont tirés selon les vraies chances. La roue ne passe pas exprès près d'un objet rare. C'est déjà la règle des bandes ; elle doit valoir pour l'arène (critère 13).
- **Après la révélation.** Le bouton principal est « Continuer ». « Ouvrir le suivant » n'apparaît que si la réserve n'est pas vide. Aucun bouton d'achat dans l'arène.
- **Limited.** L'arène d'obsidienne (DEC-133 point 6) attend l'entrée des Limited de coffre dans la Config, donc le plafond (C-F).

---

## 8. Les codes des meilleures boutiques Roblox

**Limite honnête de la recherche (2026-12-11).** J'ai trouvé les règles officielles de Roblox et une mesure de prix sur 2 722 jeux. Je n'ai trouvé **aucun chiffre de conversion fiable** pour un jeu précis du top. Les conseils de blogs sont marqués « avis ». Rien n'a été copié : ni interface, ni texte, ni image.

### 8.1 Ce qui revient

| Code | Source | Ce qu'on en fait |
|---|---|---|
| Une offre de départ vue dans les premières minutes | Roblox (définition du « Starter Pack ») | Pack Pionnier, montré une fois après le Réveil |
| Une échelle de prix lisible, sans trou ni doublon | Mesure de 2 722 jeux, 4 déc. 2026 | 49, 99, 129, 199, 249, 399, 499 |
| La plupart des pass entre 100 et 300 R$ | Même mesure (37,5 % des pass des 200 plus grands jeux) | VIP à 199 ; ×2 juste au-dessus |
| Les achats répétables pèsent le plus dans les grands jeux | Avis de tiers, non vérifié | Les coffres jouent ce rôle |
| Une boutique « intégrée, expliquée, accueillante », qui change | Roblox (principes de la boutique) | Style Carnet, contenu ligne par ligne, offre de la semaine |
| Une icône au HUD et des entrées dans le monde | Notre étude des tycoons (`ETUDE_TYCOONS_ROBLOX.md`) | Médaillon, Marcel, boutique de souvenirs |
| Montrer l'objet, pas une « valeur » | Roblox (descriptions exactes) | Objet en 3D sur la carte |
| Une voie gratuite à côté de la voie payante | Roblox (pass de saison) | Onglet gratuit en premier, coffres gagnables |
| Des prix adaptés à la région | Roblox | Tarification gérée, au choix du créateur |

### 8.2 Les règles de Roblox, lues le 2026-12-11

**Objets aléatoires payants.**
- Sont concernés les objets payés en Robux, **directement ou par une monnaie du jeu** qu'on peut acheter en Robux. Nos coffres en € le sont donc déjà depuis le pack.
- Il faut montrer toutes les issues et leurs chances réelles, en pourcentages, total 100 %, **avant** l'achat.
- Liste trop longue : elle s'ouvre par un bouton qui porte un **mot** (« Détails »). Un simple « (i) » ne suffit pas.
- Arrondi permis à quatre décimales après le premier chiffre non nul, avec une mention.
- La garantie et les bonus de chance sont des « modificateurs » : effet chiffré, chances mises à jour quand ils sont actifs.
- Objet qu'on ne peut avoir qu'une fois : les chances restantes sont recalculées pour ce joueur.
- `PolicyService:GetPolicyInfoForPlayerAsync()` → `ArePaidRandomItemsRestricted` : le joueur restreint ne touche à aucun coffre payant. Solutions permises : chemin gratuit, masquer, bloquer avec un message.
- Depuis août 2024, les moins de 18 ans du Royaume-Uni sont restreints. Un jeu qui déclare des coffres payants sans utiliser PolicyService leur devient invisible. Roblox ne publie pas la liste des pays : on ne code jamais de liste à la main.
- Il faut le déclarer dans le questionnaire du jeu. **Action du créateur.**

**Présentation loyale** (page « Monetization » de Roblox).
- Une remise doit être réelle : un objet « toujours en solde » au même prix ne l'est pas.
- Une remise offerte pour un temps très court n'est pas loyale.
- Pas de fausse rareté, pas de faux « bientôt épuisé ».
- Pas de minuteur inexact, ni de minuteur qui repart pour le même objet.
- Pas de message pressant envers les mineurs : « Voir l'objet » plutôt que « PRENDS-LE VITE ».

**Discovery** (page « Discovery » de Roblox).
- Les signaux les plus importants : part des joueurs qui lancent le jeu après l'avoir vu, départs avant 60 s et entre 61 et 180 s, jours joués (jour 1, jours 2 à 7, jours 8 à 28), temps de jeu (60 min par jour comptées au plus).
- Signaux importants, au second rang : jours joués avec des amis, sessions sérieuses, **jours avec un achat** et **Robux dépensés par joueur**.
- Tout se compte en moyenne par joueur venu des recommandations.
- Un titre ou une miniature qui promet des Robux ou une récompense est pénalisé.

Cela confirme le plan de lancement validé le 2026-12-10 : le retour quotidien d'abord, les Robux ensuite.

### 8.3 Ce qu'il ne faut pas faire

D'après Roblox et deux études de l'Université de Sydney (2025 et mai 2026 ; la seconde relève des achats trompeurs dans 14 des 15 jeux étudiés) :

- prix « de valeur » gonflés et faux prix barrés ;
- fenêtres d'achat qui cachent le coût réel ;
- chances cachées ou vagues ;
- images de « presque gagné » ;
- relance d'achat après une perte ;
- fausse urgence ;
- progression bloquée sans achat ;
- achat présenté comme nécessaire.

Notre boutique ne doit cocher aucune de ces cases. C'est aussi ce qui protège le jeu si Roblox ou un régulateur durcit les règles.

---

## 9. L'éthique et l'image

### 9.1 Ce qui reste gratuit

- Tout le jeu, du Réveil au palier 10. Aucune progression n'attend un achat.
- Tous les genres de coffres : cadeau du jour, quêtes, coffre de bienvenue, argent du jeu.
- Les mêmes chances et la même garantie pour tous.
- Les boosts ×3, ×4 et ×5 : gagnés seulement.
- La Fête, le cadeau du jour, les quêtes, les classements.
- Dans les pays restreints : tous les chemins gratuits.

### 9.2 Limites de pression

1. **Pas d'ouverture automatique** de la Boutique. Une seule carte pour le pack, après le Réveil.
2. **Pas de relance.** Après « Annuler », rien. Après « il te manque X € », jamais de proposition en Robux.
3. **Plafond de coffres en Robux : 5 par jour, dont 2 clés de glace.** Au plus 885 R$ par jour, environ 11 €. La Divine garantie demande alors 6 jours au moins. Message neutre : « Tes 5 coffres Robux du jour sont pris. Les coffres en € et les cadeaux restent ouverts. » Variante : 10 par jour, 1 770 R$ (question 3).
4. **Le coût de la garantie est dit** dans « Détails » : « Divin garanti au 30e coffre de l'aurore ».
5. **Limited de coffre** : pas de vente en Robux sans plafond, et une décision à part du créateur ce jour-là (C-F).
6. **Minuteurs vrais**, en temps réel, qui ne repartent jamais.
7. **Mots neutres** : « Acheter », « Voir », « Détails ». Pas de majuscules criées. Pas de « dernière chance », pas de culpabilisation.
8. **Aucun achat dans l'arène** ni sur l'écran de révélation.
9. **« Mes achats »** : les derniers reçus, lisibles par un parent.
10. **Fermé en cas de doute** : PolicyService en panne = joueur traité comme restreint.
11. **Honnêteté de la description.** Ne pas écrire « cosmétique seulement » dans la fiche du jeu : le ×2 et certains objets de coffre ne le sont pas (C-C).

### 9.3 Ce que ce plan coûte en ventes

Le plafond par jour et l'absence de fenêtre automatique font perdre des ventes à court terme. Je les recommande quand même : le public est jeune, et un jeu neuf ne survit pas à une réputation de piège. Les chiffres réels diront s'il faut bouger le plafond.

---

## 10. Le découpage

Les durées sont des estimations en jours d'agent, non mesurées.

### 10.1 Pour le 26/12 (gel le 15 ou le 16/12)

| Lot | Travail | Lead | ui-ux | Art | Son | QA |
|---|---|---|---|---|---|---|
| A. Coffres en Robux | 5 produits ; reçu qui ajoute à la réserve, une seule fois ; PolicyService avant l'offre et au reçu ; refus avant la fenêtre ; plafond du jour ; interrupteur à part ; suivi | 1,5 à 2 j | — | — | — | 1 j |
| B. Onglet Pass et boutons d'achat | Onglet « Pass » dans `ShopTabs` (réemploi de `RobuxShopView`) ; boutons « R$ » dans `ChestPicker` et `ChestOddsView` ; états restreint, plafond, réserve pleine | 0,5 j | 1 à 1,5 j | — | — | 0,5 j |
| C. Tampon, vol vers le HUD, merci | Pour les pass et les coffres (le pack a déjà sa célébration) | 0,25 j | 1 j | — | — | — |
| D. Sons provisoires | Clés du §6 branchées sur des sons existants | — | 0,25 j | — | 0,25 j | — |
| E. Images des produits | 8 icônes pour Creator Hub ; rendu de la motoneige Pionnier | — | — | 0,5 à 1 j | — | — |
| F. Valeurs | `Config/Monetization` : produits de coffres, plafond ; contrôle Config ↔ simulateur | — | — | — | — | — |
| **Total** | | **2,25 à 2,75 j** | **2,25 à 2,75 j** | **0,5 à 1 j** | **0,25 j** | **1,5 j** |

Économie (moi), lot F : 0,25 j, après l'accord sur les prix.

**Actions du créateur.** Accord sur chaque produit (nom, prix, image). Création des produits, ou accord pour que le Studio les crée hors vente. Questionnaire du jeu. Un achat réel sur PC, téléphone et PS5.

**Règle de secours.** Les coffres en Robux ont leur propre interrupteur. Si un test critique échoue au gel (reçu en double, reçu perdu, PolicyService, plafond), on lance avec le pack et les pass, et les coffres en Robux suivent à la mise à jour 1. Même règle que pour le pack.

### 10.2 Mise à jour 1 (une à deux semaines après)

| Travail | Lead | ui-ux | Art | Son | Autre |
|---|---|---|---|---|---|
| Onglet « À la une », offre de la semaine, onglet « Style » | 1,5 j | 1,5 j | — | — | — |
| Cadeau du premier achat, « Mes achats » | 0,5 j | 0,5 j | — | — | Narration : 0,25 j |
| Marcel et la boutique de souvenirs comme entrées | 0,5 j | 0,5 j | 0,5 j | — | — |
| Sons originaux (11 sons) | — | 0,25 j | — | 1 j | Créateur : envoi des sons |
| Habillages de motoneige, titres, enseignes | 0,5 j | 0,25 j | 1 à 2 j | — | — |
| Belvédère VIP, « Plus de place » | à chiffrer par le Lead | | | | |
| **Prestige** (obligatoire à cause du ×2) | à chiffrer | | | | Économie : spec et simulation |

### 10.3 Plus tard, selon les chiffres

Pass de saison avec piste gratuite. Packs d'événement. Limited de coffre avec plafond. Lot « Grand domaine ». Cadeau à un ami.

---

## 11. Critères d'acceptation (testables)

- [ ] 1. Aucun prix en Robux n'est écrit dans le code : tout vient de `GetProductInfo`.
- [ ] 2. Un reçu de coffres crédité deux fois ne donne les coffres qu'une fois. Un reçu sans profil chargé répond `NotProcessedYet`.
- [ ] 3. Joueur restreint (Player Emulator) : aucun bouton d'achat de coffre, en € comme en Robux ; les coffres gratuits s'ouvrent.
- [ ] 4. PolicyService en échec : le joueur est traité comme restreint.
- [ ] 5. Avant chaque achat de coffre, « Détails » montre chaque objet et sa chance ; le total fait 100 % (mention d'arrondi comprise).
- [ ] 6. 100 000 ouvertures simulées côté serveur : les fréquences collent aux chances affichées, pour des coffres payés en Robux comme pour les autres.
- [ ] 7. Le 6e coffre Robux du jour est refusé avant la fenêtre de Roblox, avec le message neutre. Le compteur repart à minuit UTC.
- [ ] 8. Réserve à 99 : l'achat est refusé avant la fenêtre de Roblox.
- [ ] 9. Boutique entière à la manette seule : L1 et R1, croix, Croix, Carré, Rond. Jamais d'écran sans sélection.
- [ ] 10. À l'ouverture de l'onglet Coffres, la sélection est sur un coffre en réserve, jamais sur un prix.
- [ ] 11. La Boutique ne s'ouvre jamais seule : ni à l'arrivée, ni après un refus, ni après une ouverture de coffre.
- [ ] 12. Un seul tampon « Meilleure affaire » par onglet, et le simulateur confirme qu'il est vrai.
- [ ] 13. Arène : les objets du cercle suivent les vraies chances ; aucun arrêt « presque gagné » (test sur 10 000 tirages).
- [ ] 14. Aucun bouton d'achat dans l'arène ni sur la révélation.
- [ ] 15. « Réduire les mouvements » : aucune animation de la boutique, les sons restent.
- [ ] 16. Chaque objet tiré d'un coffre payé peut être posé, équipé ou utilisé le jour du lancement. Sinon la vente en Robux reste éteinte.
- [ ] 17. Minuteur du pack : temps réel du serveur, il survit à une reconnexion, il ne repart jamais.
- [ ] 18. Un achat réel réussi sur PC, sur téléphone et sur PS5.
- [ ] 19. Suivi : ouverture, onglet vu, produit vu, « Détails » ouvert, achat lancé, annulé, crédité.
- [ ] 20. Aucun texte de la boutique ne contient de mot pressant (liste testée par la spec).

---

## 12. Idées écartées

| Idée | Pourquoi non |
|---|---|
| Vendre de l'argent du jeu en Robux (« sacs d'€ ») | Raccourcit encore un contenu de 29 h, déjà divisé par deux par le ×2. Non simulé. À revoir après le prestige. |
| Vendre des boosts ×3 à ×5 | Interdit (DEC-093 : gagnés seulement). |
| Un bonus d'argent dans le VIP | Le budget des multiplicateurs permanents est plein. |
| Soldes éclair en Robux pendant les intempéries | Remise trop courte pour être loyale selon Roblox. En € seulement. |
| Fenêtre d'offre à chaque arrivée | Pousse au départ avant 60 s, signal le plus lourd de Discovery. |
| « Valeur : 500 R$ » sur une carte | Prix de valeur gonflé : pratique relevée comme trompeuse. |
| Valeur en R$ affichée sur les cadeaux gratuits | Le gratuit reste hors du langage de l'argent réel. |
| Chances ou mise en scène meilleures pour les coffres payés | Contraire à « mêmes chances pour tous ». |
| Un produit à 1 000 R$ ou plus au lancement | Voir §3.1. |
| Lot « VIP + ×2 » | Double paiement pour celui qui a déjà un pass. |
| Vendre le pin et l'alpin en Robux | Trop peu chers en €. |

---

## 13. Vérifications effectuées (2026-12-11)

| Commande | Résultat |
|---|---|
| `py -3 -I -X utf8 tools/validation/economy_robux_prices_sim.py` (nouveau) | `TOUS LES CONTRÔLES PASSENT (16/16)` |
| `py -3 -I -X utf8 tools/validation/economy_chest_launch_sim.py` | `TOUS LES CONTRÔLES PASSENT (20/20)` |
| `py -3 -I -X utf8 tools/validation/economy_robux_shop_sim.py` | `TOUS LES CONTRÔLES PASSENT (28/28)` |

Le nouveau simulateur lit `Config/EconomyShop` et `Config/Monetization` sans les modifier. Il vérifie la grille (G1 à G7), les multiplicateurs (M1, M2), l'exposition d'un joueur (E1 à E3) et l'accord avec la Config (K1 à K4).

**Non vérifié.**
- Le taux « 400 R$ ≈ 5 € » est un ordre de grandeur. Il change selon la plateforme et le pays.
- Les règles de Roblox ont été lues par résumé de page, pas mot à mot. À relire en entier avant la mise en ligne.
- Aucun chiffre de vente : le jeu n'est pas publié. Les prix sont des hypothèses à tester.
- Rien n'a été lancé dans Studio. Aucune maquette n'a été vue en jeu.
- L'état réel de ce qu'un objet tiré permet de faire au 26/12 (C-E) : à confirmer par le Lead.

---

## 14. Questions pour le créateur

1. **Les prix.** Valides-tu la grille : VIP 199, Argent ×2 399, sommet 49 et 199 les 5, aurore 129 et 499 les 5, clé de glace 249 ? (Le pack reste à 99.)
2. **Les coffres vendus.** Sommet, aurore et clé de glace, comme proposé ? Ou seulement une partie ?
3. **Le plafond par jour.** 5 coffres Robux par jour dont 2 clés (recommandé), 10 par jour, ou aucun plafond ?
4. **Le pack Pionnier.** *Tranché (DEC-135) : 7 jours réels.*
5. **Ce que les Robux peuvent donner au hasard.** Un coffre payé peut donner le chocolat de chance, l'affiche (+20 % de clients, 15 min) et des objets plus rapides hors course. On l'assume et on corrige les textes (A, recommandé), ou on sort le chocolat et l'affiche de tous les coffres pour les donner par les quêtes (B) ?

---

## 15. Sources (consultées le 2026-12-11)

Officielles :
- [Roblox, objets aléatoires payants](https://create.roblox.com/docs/production/monetization/paid-random-items)
- [Roblox, monétisation : présentation loyale, tarification gérée, PolicyService](https://create.roblox.com/docs/production/monetization)
- [Roblox, principes de la boutique et du pass de saison](https://create.roblox.com/docs/production/game-design/monetization-foundations)
- [Roblox, Discovery : signaux des recommandations](https://create.roblox.com/docs/discovery)
- [Roblox, juin 2026 : rétention mesurée sur 28 jours](https://about.roblox.com/newsroom/2026/06/optimizing-discovery-great-games-reach-millions-players-roblox)
- [DevForum, restriction des moins de 18 ans au Royaume-Uni](https://devforum.roblox.com/t/update-on-paid-random-items-restriction-for-uk-users-under-18/3072183)
- [DevForum, tarification gérée](https://devforum.roblox.com/t/managed-pricing-one-system-for-better-pricing-and-earnings-growth/4684738)
- [Roblox, prix par région (avril 2025)](https://corp.roblox.com/newsroom/2025/04/roblox-launches-regional-pricing-for-in-experience-items)

Mesure de tiers (prix affichés, pas de ventes) :
- [ROLearn, échelle de prix des pass, relevé du 4 décembre 2026](https://rolearn.dev/insights/gamepass-pricing-ladder)

Études :
- [Université de Sydney, mai 2026](https://www.sydney.edu.au/news-opinion/news/2026/05/17/inside-the-pay-to-play-world-of-roblox-targeting-children-.html)
- [Université de Sydney, mars 2025](https://www.sydney.edu.au/news-opinion/news/2025/03/24/literally-just-child-gambling-study-urges-swift-regulation-of-roblox.html)

Avis de tiers, non vérifié :
- [RoWatcher, stratégies de monétisation 2026](https://rowatcher.com/news/roblox-monetization-strategies-that-actually-work-in-2026)

Documents du projet : `docs/Decisions.md` (DEC-097 à DEC-134), `docs/design/COFFRES_V7.md` §17 à §22, `docs/design/CHANCES_PAR_OBJET.md`, `docs/design/ARGENT_QUI_ACCELERE.md` §11, `docs/gemini/RELECTURE_COFFRES_LANCEMENT.md`, `docs/ui/LANCEMENT_BOUTIQUE_QUETES.md`, `docs/ui/COFFRES_ACHAT_UI.md`, `docs/ui/OUVERTURE_COFFRE.md`, `docs/reports/point-boutique-robux-lancement-2026-12-09.md`, `docs/reports/qa-sensibles-fable-2026-12-11.md`.
