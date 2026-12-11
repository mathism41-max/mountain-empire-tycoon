# Pass de saison 1 (299 R$), coffres nommés par rareté, bonus à deux, VIP plus fourni

> **DEC-161 (2026-12-11) : le pass de saison est décalé** à la 1re saison, environ 2 semaines après la sortie. À la sortie : aucun produit, aucun onglet, aucune XP de saison, aucune mention dans le jeu (liste de ce qui est caché : `docs/design/SORTIE_ALLEGEE.md` §3). Le contenu ci-dessous ne change pas. Le « bonus à deux » (§7) suit « inviter un ami », gardé à la sortie.

Version 1.0 · Dernière mise à jour : 2026-12-11 · Propriétaire : game-economy-designer · Relecteur : lead-luau-developer
Demande : DEC-148 (points 2, 3 et 4), audit `docs/reports/audit-revenir-acheter-2026-12-11.md` (parties 3 et 5).

**Statut : PROPOSITION.** Rien n'est codé. Aucune Config n'est changée. Aucun produit Robux n'existe. Chaque chiffre vient d'un simulateur exécuté localement le 2026-12-11 (§12).

Abréviations : « R$ » = Robux ; « min de recette » = minutes de recette du joueur au moment du don ; « min de vitrine » = valeur d'un objet de collection (repère de `economy_chest_launch_sim.py`).

---

## 0. En bref

- **Progression.** Le pass avance avec l'XP du jeu : **1 niveau gagné = 100 XP de saison**, plus les quêtes du jour et de la semaine. **20 paliers de 1 000 XP**, saison de **28 jours**. Plafond doux par jour, rattrapage gratuit la dernière semaine (XP ×2).
  - Joueur régulier (30 min par jour) : fini au **jour 19**. Joueur de 15 min par jour : fini au **jour 28**. Joueur de 2 h par jour : pas avant le **jour 11**.
- **Piste gratuite, alléchante.** 6 coffres (3 Communs, 2 Rares, 1 Épique), 2 boosts ×3 de 15 min, 5 Fêtes, 8 chocolats de chance, 400 éclats, et au palier 20 la **lanterne de la saison 1** (décor) avec un titre.
- **Piste dorée, 299 R$.** **9 cosmétiques exclusifs** (habillage de motoneige et sa version nuit, traînée et sa version or, enseigne, monument de la place, cadre de nom Mythique, fanions, **compagnon renard polaire** au palier 20) et **6 coffres Épique minimum** : 3 Coffres Épiques, **2 Coffres Légendaires (aurore)**, 1 Coffre Mythique (clé de glace). Plus 800 éclats et une Fête de 5 min.
- **Valeur.** Les coffres seuls valent 654 R$ au prix de la boutique (2,2 fois le pass). Avec les cosmétiques, la piste dorée vaut environ **6,6 fois** son prix (repères jamais affichés).
- **Argent.** La piste dorée ajoute 12,3 min de recette : le joueur central finit le contenu **12 min plus tôt** (0,7 % des 29 h). La piste gratuite le fait finir **80 min plus tôt**. Aucune récompense ne raccourcit un palier de renommée de plus de 9,5 % (règle : 25 %).
- **Hasard payant.** Les coffres dorés sont des objets aléatoires payants. Chances affichées avant l'achat. Joueur restreint par PolicyService : **variante sans hasard**, chaque coffre devient les éclats d'**un objet de sa rareté, au choix**.
- **Coffres nommés par rareté.** Pin = **Coffre Commun**, alpin = **Coffre Rare**, sommet = **Coffre Épique**, aurore = **Coffre Légendaire**, coffre de glace Épique+ = **Coffre Légendaire de glace**, clé de glace = **Coffre Mythique**. Règle : le nom donne la rareté qu'on obtient (ou mieux) au moins une fois sur trois. Aucun coffre ne mérite « Divin ».
- **Bonus à deux** (choix du créateur) : **1 Coffre Commun par jour** pour chacun. **Aucun argent** : effet nul sur les 29 h. Gardes contre les comptes secondaires au §7.
- **VIP plus fourni** : traînée dorée et habillage « Nuit d'or ». Il ne fait pas d'ombre au pass (repères 347 R$ contre 1 141 R$ de cosmétiques du pass).
- **Un point à trancher (question 1).** La garde de collection de DEC-120 (2,5 semaines d'avance au plus) est déjà prise à 1,55 semaine par le calendrier v3. Des coffres sur la piste gratuite, répétés à chaque saison, la dépassent (+3,9 semaines avec le coffre des amis). Je ne desserre rien : c'est au créateur de choisir.

---

## 1. Cadre

| Décision | Ce qu'elle impose ici |
|---|---|
| DEC-148 point 1 | Les cadeaux quotidiens restent gratuits, sans piste payante. Le pass n'y touche pas. |
| DEC-148 point 2 | 299 R$, progression en jouant (XP), piste gratuite alléchante, piste dorée avec cosmétiques exclusifs et coffres Épique minimum, dont un coffre de l'aurore. PolicyService et chances affichées. Lancement avec la saison 1. |
| DEC-147 | Jamais d'objet « Héritage de Steve » (skis, traînée, chien, cabine-œuf) hors du calendrier. |
| DEC-093, DEC-144 point 7 | Boosts ×3 à ×5 gagnés seulement, jamais vendus ; ≤ ×5 à la fois. |
| DEC-107, DEC-138 | Aucune chance dans un produit Robux, sauf le coffre de l'aurore (exception DEC-138, filtré par PolicyService). |
| DEC-045 | Aucune XP vendue, aucun multiplicateur d'XP. |
| DEC-100 | Aucun vêtement ; aucun cadre de nom sous Mythique. |
| DEC-110 | Un jour manqué ne fait rien perdre. |
| DEC-120 | Garde de collection : au plus 2,5 semaines d'avance pour le joueur régulier (voir question 1). |

---

## 2. Progression : l'XP de saison

### 2.1 Comment on gagne de l'XP de saison

| Source | XP de saison | Remarque |
|---|---|---|
| **Niveau de jeu gagné** | **100** par niveau (calcul en part du niveau : XP gagnée ÷ XP du niveau × 100) | Même effort au niveau 10 et au niveau 200 (ARBRE_COMPETENCES_XP §1.1). |
| Quête du jour | Facile 75, Moyenne 100, Difficile 150 | 3 par jour (QUETES_V2). |
| Quête de la semaine | Facile 300, Moyenne 400, Difficile 500 | 3 par semaine. |
| Se connecter, Robux, boosts, cadeau du jour | **0** | On récompense le jeu, pas la visite. Aucune XP vendue (DEC-045). |

- **Plafond doux, par jour UTC.** Les 1 000 premières XP de saison venues des niveaux comptent en entier (environ 40 min de jeu). Au-delà, elles comptent pour 25 %. Les quêtes ne sont jamais plafonnées.
- **Rattrapage, gratuit pour tous.** Jours 22 à 28 : toute l'XP de saison compte double.
- **Paliers.** 20 paliers de 1 000 XP. Le compteur ne descend jamais.

### 2.2 Rythme simulé

| Profil | Paliers 5 / 10 / 15 / 20 atteints au jour |
|---|---|
| 15 min par jour | 9 / 17 / 24 / **28** (rattrapage compris) |
| 20 min par jour | 7 / 14 / 21 / 25 |
| **30 min par jour (central)** | 5 / 10 / 14 / **19** |
| 1 h par jour | 4 / 7 / 10 / 13 |
| 2 h par jour | 3 / 6 / 8 / **11** |
| 30 min un jour sur deux | fini au jour 27 |
| Nouveau joueur arrivé le 1er jour de la saison | fini au jour 18 |
| Niveaux 25 % plus lents (sensibilité) | central au jour 22 ; 15 min par jour : palier 17 |
| Propriétaire du pass Argent ×2 (hypothèse : niveaux 25 % plus rapides) | central au jour 16 |

**Hypothèse à mesurer en Play.** Le rythme des niveaux après 10 h de jeu (15 par heure) n'est pas simulé par l'arbre. Si les niveaux ralentissent nettement à la fin du contenu, les quêtes portent le pass (un joueur d'1 h par jour atteindrait alors environ le palier 17 avec les quêtes seules). Mesure à faire par l'analyste après la sortie.

### 2.3 Règles

- **Achat en cours de saison.** Les paliers dorés déjà franchis sont donnés tout de suite. Simulé : toute la piste dorée d'un coup ne raccourcit aucun palier de renommée de plus de 9,5 %.
- **Récompenses données seules.** Un palier franchi donne sa récompense sans bouton « Réclamer » : rien ne se perd à la fin de la saison.
- **Fin de saison.** Les objets exclusifs ne reviennent pas. C'est écrit dès le premier écran du pass (« Saison 1 : jusqu'au JJ/MM »), minuteur vrai, en temps réel du serveur.
- **Mots.** « Piste dorée », « Voir », « Détails ». Jamais « dernière chance ». Le pass ne s'ouvre jamais tout seul.
- **Pause** d'une semaine entre deux saisons (guide Roblox).

---

## 3. Piste gratuite (pour tous)

| Palier | Récompense | Argent (min de recette) |
|---|---|---|
| 1 | Coffre Commun (pin) | 0 |
| 2 | Fête 3 min | 3 |
| 3 | 2 chocolats de chance | 0 |
| 4 | Coffre Rare (alpin) | 0,3 |
| 5 | 60 éclats | 0 |
| 6 | Fête 5 min | 5 |
| 7 | 60 éclats | 0 |
| 8 | 2 chocolats + 40 éclats | 0 |
| 9 | Coffre Commun + 40 éclats | 0 |
| 10, mi-saison | **boost ×3 de 15 min** + Coffre Rare | 30,3 |
| 11 | Fête 3 min + 60 éclats | 3 |
| 12 | 2 chocolats | 0 |
| 13 | 100 éclats | 0 |
| 14 | Fête 5 min | 5 |
| 15 | **Coffre Épique (sommet)** | 1,0 |
| 16 | 2 chocolats + Coffre Commun | 0 |
| 17 | 80 éclats | 0 |
| 18 | Fête 5 min + 60 éclats | 5 |
| 19 | 100 éclats | 0 |
| 20 | **Lanterne de la saison 1** (décor de la place, s'allume la nuit) + titre « Saison 1 » + **boost ×3 de 15 min** | 30 |

Total : 82,6 min de recette, soit **80 min d'avance** pour le joueur central (le contenu de 29 h se finit 1 h 20 plus tôt). Les boosts ×3 sont ceux de la Config (`EconomyRenown.Boosts.Earned`) : gagnés, jamais vendus. La lanterne n'a aucun effet de jeu (ni beauté, ni argent).

---

## 4. Piste dorée (299 R$)

### 4.1 Contenu

Thème de travail : **« Givre »** (argent glacé et bleu de glace). Il se distingue du doré du VIP et du vert-violet de l'aurore. Nom à confirmer par la narration.

| Palier | Récompense | Famille |
|---|---|---|
| 1 | **Habillage de motoneige « Givre »** | exclusif |
| 2 | Coffre Épique (sommet) | coffre |
| 3 | 150 éclats | — |
| 4 | **Traînée de givre** (à ski) | exclusif |
| 5 | Coffre Épique | coffre |
| 6 | 150 éclats | — |
| 7 | **Enseigne de guichet « Givre »** | exclusif |
| 8 | **Coffre Légendaire (aurore)** | coffre |
| 9 | Habillage « Givre », **version nuit** (liserés lumineux) | exclusif |
| 10 | **Sculpture de glace de la place** (monument, éclairée la nuit) | exclusif |
| 11 | Coffre Épique | coffre |
| 12 | 200 éclats | — |
| 13 | **Cadre de nom « Givre »** (Mythique, DEC-100) | exclusif |
| 14 | **Coffre Légendaire (aurore)** | coffre |
| 15 | Fête 5 min | — |
| 16 | **Fanions « Givre »** autour de la place | exclusif |
| 17 | **Coffre Mythique (clé de glace)** | coffre |
| 18 | Traînée de givre, **version or** | exclusif |
| 19 | 300 éclats | — |
| 20 | **Renard polaire de la saison 1** (compagnon) | exclusif |

- Un objet à chaque palier. Les cosmétiques tombent aux paliers 1, 4, 7, 10, 13, 16, 18 et 20 : le joueur voit tout de suite ce qu'il a payé.
- **Aucun** objet de Steve, **aucun** boost ×3 ou plus, **aucun** chocolat de chance, **aucun** argent versé d'un coup. Le coffre de glace Épique+ n'y est pas : sa table de bonus est celle de l'aurore (chance), et l'exception DEC-138 ne couvre que le coffre de l'aurore.
- Les cosmétiques exclusifs n'ont **aucun effet de simulation** (ni argent, ni beauté, ni vitesse).
- Les coffres dorés **ne comptent pas** dans le plafond de 5 coffres Robux par jour : le plafond limite des achats, et le pass est un seul achat de 299 R$ par saison.

### 4.2 Ce qu'apportent les coffres, en minutes de recette

| Coffre | Nombre | Argent attendu du bonus, par coffre | Valeur de collection, par coffre |
|---|---|---|---|
| Coffre Épique (sommet) | 3 | 1,02 min | 13,75 min de vitrine |
| Coffre Légendaire (aurore) | 2 | 0,45 min | 35,59 min de vitrine |
| Coffre Mythique (clé de glace) | 1 | 3,30 min | 71,56 min de vitrine |
| **Total des coffres** | 6 | **7,3 min de recette** | 184 min de vitrine |
| Avec la Fête de 5 min | | **12,3 min de recette** | |

- Argent des bonus borné par le plafond existant : 6 min par jour (`ChestBonus.DailyMoneyTenths`).
- Règle « ≤ 25 % d'un palier » : la plus grosse récompense dorée (ou toute la piste d'un coup, achat tardif) raccourcit un palier de renommée de **9,5 %** au plus. Aucun palier sauté.
- Effet sur les 29 h : la piste dorée fait finir le joueur central **12 min plus tôt** (0,7 %). Ce n'est pas un produit d'argent : 24 R$ par minute de recette, contre 1,98 pour le pack Pionnier.

### 4.3 Objets aléatoires payants et PolicyService

**Ce que le jeu fait déjà (code lu le 2026-12-11).** Ce n'est pas une règle d'âge écrite dans le jeu. `RegionPolicyService` lit `PolicyService:GetPolicyInfoForPlayerAsync()` côté serveur, à l'arrivée, avec de nouveaux essais (0, 5, 20 s, puis toutes les 60 s). Seul `ArePaidRandomItemsRestricted == false` ouvre l'achat (`Utilities/PolicyRules`). Réponse absente, en échec ou mal formée : le joueur est **restreint**. Restreint : tout achat de coffre en € est refusé (« RegionRestricted ») ; les coffres **gagnés** s'ouvrent toujours. Roblox décide qui est restreint (pays et âge, par exemple les moins de 18 ans au Royaume-Uni) ; le jeu ne garde ni pays ni âge. La note « 16 ans » de PEGI est une classification, pas une règle du code.

**Ce que le pass doit faire.**
1. Avant l'achat, l'écran du pass montre les 6 coffres dorés. Chaque coffre a son bouton « Détails » avec ses chances par objet (total 100 %), comme dans la boutique.
2. **Joueur restreint : variante sans hasard, au même prix.** L'écran montre la variante avant l'achat. Chaque coffre doré devient :

| Coffre doré | Variante sans hasard | Valeur comparée au coffre |
|---|---|---|
| Coffre Épique | 240 éclats (= 1 objet Épique **au choix** à l'atelier) + 40 éclats | 1,06 |
| Coffre Légendaire (aurore) | 600 éclats (1 objet Légendaire au choix) + 120 éclats | 1,11 |
| Coffre Mythique | 1 600 éclats (1 objet Mythique au choix) + Grande Fête de 6 min | 1,15 |

   - Le joueur choisit l'objet : rien n'est tiré. L'atelier existe déjà (`CraftShards`).
   - Aucune chance (pas d'aurore boréale ni de chocolat) dans la variante.
3. **Le choix se fait au moment où le palier est donné**, avec l'état PolicyService de ce moment. Un joueur qui devient restreint en cours de saison reçoit la variante pour les paliers suivants.
4. Les coffres de la **piste gratuite** sont gagnés : ils restent des coffres pour tous.

---

## 5. Coffres nommés par leur rareté (DEC-148 point 4)

### 5.1 La règle proposée

**Le nom d'un coffre = la plus haute rareté qu'il donne (ou dépasse) au moins une fois sur trois.** Elle se vérifie dans la Config, sans rien changer aux chances. Le nom est toujours suivi d'une ligne vraie : « Épique ou mieux : 45 % ».

| Id (inchangé) | Nom d'aujourd'hui | **Nom proposé** | Rareté du nom, ou mieux | Garanti à chaque ouverture | Garantie (pitié) |
|---|---|---|---|---|---|
| `Pine` | Coffre en pin | **Coffre Commun** | 100 % | Commun | Épique au 50e |
| `Alpine` | Coffre alpin | **Coffre Rare** | 45,0 % | Commun | Épique au 10e, Légendaire au 40e |
| `Summit` | Coffre du sommet | **Coffre Épique** | 45,0 % | Commun | Légendaire au 10e, Mythique au 40e |
| `Glow` | Coffre de l'aurore | **Coffre Légendaire** | 42,0 % | Rare | Mythique au 10e, Divin au 30e |
| coffre de glace `Epic` | Coffre de glace · Épique ou mieux | **Coffre Légendaire de glace** (sceau « Épique garanti ») | 52,5 % | Épique | aucune |
| coffre de glace `Legendary` | Clé de glace · Légendaire ou mieux | **Coffre Mythique** (sceau « Légendaire garanti ») | 38,1 % | Légendaire | aucune |

- **Régularité utile** : chaque coffre de bois donne sa rareté (ou mieux) environ 45 fois sur 100, et la rareté suivante 15 fois sur 100. L'échelle Commun, Rare, Épique, Légendaire, Mythique se lit d'un coup d'œil.
- **Le coffre de glace Épique+** (2e cadeau, coffre de bienvenue de Marcel) ne correspond à aucune rareté libre : il est meilleur que l'aurore en tout point, mais pas assez pour « Mythique » (20 %). Solution : le même nom que l'aurore, avec « de glace » et un sceau « Épique garanti ». Il n'est jamais vendu.
- **Aucun coffre « Divin ».** Le meilleur (clé de glace) donne un Divin 11,9 fois sur 100. Créer un vrai Coffre Divin demanderait un nouveau coffre : hors de cette proposition.
- **« Clé de glace » disparaît des coffres.** Bon effet de bord : l'objet secret `SecretIceKey` (« Clé de glace », qui ouvre la Salle de glace) n'aura plus le même nom qu'un coffre.

### 5.2 Le risque, et la variante B

- **Risque.** Un « Coffre Épique » donne un objet Commun 15 fois sur 100, et il est vendu 49 R$. Le joueur peut se sentir trompé. Parade : la ligne « Épique ou mieux : 45 % » est collée au nom partout (carte, bouton d'achat, réserve), et « Détails » donne chaque objet.
- **Variante B (la plus stricte).** Seuls les coffres qui **garantissent** une rareté portent son nom (« Coffre Épique » = coffre de glace Épique+, « Coffre Légendaire » = clé de glace). Les quatre coffres de bois gardent un nom de thème (par exemple le jeu A de `docs/narrative/NOMS_COFFRES_PROPOSITIONS.md` : Flocon, Bourrasque, Tempête, Aurore). Plus sûre, mais moins « parlante ».
- **Note pour la narration** : `NOMS_COFFRES_PROPOSITIONS.md` réservait les mots de rareté aux objets. La décision du créateur les donne aussi aux coffres : un « Coffre Rare » peut donner un objet Commun. C'est la limite de toute variante A.

### 5.3 Ce qu'il faut changer (textes seulement, identifiants et sauvegarde inchangés)

| Endroit | Clés | Propriétaire |
|---|---|---|
| `src/client/UI/Strings.luau` | `Strings.Chest.Kinds` (Pine, Alpine, Summit, Glow, ligne ~4638) ; `Strings.Joy.Chests` (mêmes 4 clés, lues par `MilestoneChest`, ~4888) ; `Strings.Refonte` : `IceChest`, `IceKey` (~2741) ; `Strings.Chest.Ice` : `Epic`, `Legendary`, `Other` (~4739) ; `Strings.Story` : dialogue `MarcelChest` (« un coffre de glace », ~1865) ; `Strings.Potions.Refusals.Empty` (« le coffre aurore peut t'en offrir une », ~6179) ; commentaire de `Many` | ui-ux |
| Ligne « Rareté ou mieux : N % » sous chaque nom | calculée depuis les chances de la Config (jamais écrite à la main) | ui-ux, Lead |
| `src/client/UI/LaunchUiDemo.luau` | texte de démonstration « 1 coffre en pin · XP » | ui-ux |
| Boutique Robux (Creator Hub) | noms des 5 produits de coffres : Coffre Épique, Coffre Épique ×5, Coffre Légendaire, Coffre Légendaire ×5, Coffre Mythique ; icônes | créateur (action manuelle) |
| Commentaires de `Config/Monetization.luau`, `Config/EconomyShop.luau` | anciens noms dans les commentaires (sans effet) | Lead |
| Documents actifs | `PLAN_BOUTIQUE.md`, `BONUS_COFFRES.md`, `CALENDRIER_SEMAINES.md`, `CHANCES_PAR_OBJET.md`, `COFFRES_V7.md` (ajout d'un tableau de correspondance) ; `docs/ui/COFFRES_ACHAT_UI.md`, `COFFRES_CHANCES_UI.md`, `OUVERTURE_COFFRE.md`, `LANCEMENT_BOUTIQUE_QUETES.md` | économie (mes documents), ui-ux |
| Historique | 44 documents citent les anciens noms : on ne les réécrit pas. Le tableau du §5.1 fait foi. | — |
| Textes anglais | même correspondance (Common Chest, Rare Chest…) | ui-ux |

---

## 6. Valeur de la piste dorée comparée à 299 R$

Prix de **repère** d'un cosmétique s'il était vendu à part : jamais affichés (une « valeur » gonflée est une pratique trompeuse, PLAN_BOUTIQUE §12). Base : habillage de motoneige 149 R$ (PLAN_BOUTIQUE §3.1).

| Partie | Repère |
|---|---|
| 6 coffres au prix de la boutique (3 × 49, 2 × 129, 1 × 249) | 654 R$ (2,2 × le pass) |
| 9 cosmétiques exclusifs (149 + 49 + 99 + 49 + 99 + 199 + 149 + 99 + 249) | 1 141 R$ |
| 800 éclats (au taux de l'atelier) | ≈ 156 R$ |
| Fête de 5 min (au taux du pack) | ≈ 10 R$ |
| **Total** | **≈ 1 961 R$, soit 6,6 × 299 R$** |

- Les cosmétiques seuls valent plus que le prix : le pass n'est pas qu'un lot de coffres.
- Les coffres seuls restent sous 2,5 × le prix : la boutique de coffres ne paraît pas chère à côté.
- Contrôles S1 à S5 et V1 ajoutés à `economy_robux_prices_sim.py` (§12).
- Échelle du rayon Pass : VIP 199 < **saison 299** < Argent ×2 399. Conséquence : le pass « Plus de place » prévu à 299 R$ (PLAN_BOUTIQUE §3.3) doit changer de marche le jour où il sortira (par exemple 249).

---

## 7. Bonus à deux (A2) : un coffre par jour pour les deux

**Forme choisie par le créateur** : quand deux amis jouent ensemble, chacun reçoit **1 Coffre Commun (pin) par jour**.

| Point | Proposition |
|---|---|
| Coffre | **Coffre Commun (pin)**. Sa table de bonus ne verse aucun argent (vitesse, éclats, chocolat). |
| Effet sur les 29 h | **0 min.** Aucun argent, aucun boost d'argent. |
| Effet sur la collection | Ami présent 2 jours sur 7 : environ +1,3 semaine d'avance par an. Abus, 7 jours sur 7 : environ +1,7 semaine de plus (bruit de tirage ±0,3). |
| Plafond | 1 coffre par joueur et par jour UTC, **quel que soit le nombre d'amis**. Plusieurs comptes secondaires ne s'additionnent pas. |
| Condition de jeu | Les deux sont sur le même serveur et jouent **ensemble au moins 10 min actives** ce jour-là (une action dans les 2 dernières minutes compte comme actif ; Roblox déconnecte après 20 min sans rien faire). |
| Ami vérifié | `Player:IsFriendsWith` côté serveur. Roblox ne donne pas la date d'une amitié : on vérifie le compte à la place. |
| Protection contre les comptes secondaires | Le compte de l'ami a **au moins 30 jours** (`Player.AccountAge`, côté serveur) **et** au moins **2 h de station ouverte** dans notre jeu (sa sauvegarde est chargée sur le même serveur). Un compte neuf créé pour l'occasion ne compte pas. |
| Seul | Rien n'est retiré à qui joue seul (D1). Le coffre est un plus, jamais une condition. |
| Suivi | Événement analytique « coffre des amis » (nombre par jour, part des joueurs) pour l'analyste. |

**Risque d'abus.** Faible : le gain maximal d'un tricheur est un Coffre Commun par jour, sans argent. Les gardes ci-dessus suffisent ; je ne propose pas de vérification plus lourde.

---

## 8. VIP plus fourni (A5)

| Contenu | Effet de jeu | Repère |
|---|---|---|
| Titre doré et tag « VIP » dans le chat (existe) | aucun | 99 R$ |
| **Traînée dorée** à ski (recoloration d'une traînée existante) | aucun | 99 R$ |
| **Habillage de motoneige « Nuit d'or »** (noir et or, phares chauds ; recoloration par `Config/Snowmobile.Skins`) | aucun | 149 R$ |

- Prix inchangé : 199 R$. Facteur d'argent du VIP : 1 (contrôle K2).
- **Pas d'ombre au pass** (contrôle V1) : aucun objet commun ; repères du VIP 347 R$ contre 1 141 R$ de cosmétiques du pass ; prix du VIP sous celui du pass ; ni coffre, ni boost, ni XP.
- Couleurs séparées : le VIP est **or et noir** (permanent), la saison est **givre** (argent et bleu glacé, une saison). On ne mélange jamais.
- Famille « Boutique » : ces objets ne sortent jamais d'un coffre ni du calendrier.

---

## 9. Cosmétiques à créer (liste pour l'Art)

Estimations en jours d'agent, non mesurées.

| Objet | Ce qui existe | À faire | Art | Code / UI |
|---|---|---|---|---|
| Habillage de motoneige « Givre » | recoloration par Config (comme Pionnier, Flammes, Chrome) | couleurs argent et bleu glacé, validées en Play | 0,25 j | Lead 0,1 j |
| Version nuit de l'habillage | matière `Neon` déjà utilisée (aurore) | liserés lumineux | 0,25 j | 0,1 j |
| Traînée de givre, et version or | `TrailFlakes`, `TrailBlueMist`, `TrailStars` | 2 réglages de particules | 0,35 j | 0,1 j |
| Enseigne de guichet « Givre » | enseigne dorée du pack | variante de matière (givre, glace) | 0,5 j | 0,1 j |
| Sculpture de glace de la place (monument) | rien | nouveau modèle, glace translucide, éclairée la nuit | 1 à 1,5 j | 0,5 j (emplacement fixe) |
| Cadre de nom « Givre » (Mythique) | cadres `FrameEmberIce`, `FrameAurora` | texture du cadre | 0,25 j | ui-ux 0,25 j |
| Fanions « Givre » | rien | guirlande de fanions autour de la place | 0,5 j | 0,25 j |
| Renard polaire (compagnon) | suivi des compagnons (`CompanionService`) ; renard doré `PalFoxGold` (rig à vérifier) | pelage blanc, animations Idle, Walk, Sit, Joy ; **action manuelle** : publier les animations | 0,75 à 1,5 j | 0,5 j |
| Lanterne de la saison 1 (piste gratuite) | lanternes du décor | variante « saison 1 », s'allume la nuit | 0,5 j | 0,1 j |
| **Total Art** | | | **≈ 4,4 à 5,6 j** | |
| VIP : traînée dorée, « Nuit d'or » | traînées et habillages existants | 2 recolorations | 0,5 j | 0,25 j |

Écran du pass (ui-ux, à chiffrer par elle) : deux pistes côte à côte, la gratuite toujours visible, 40 cases, « Détails » sur chaque coffre doré, variante sans hasard pour les joueurs restreints. Service du pass et sauvegarde (XP de saison, paliers reçus, achat, variante donnée) : Lead, à chiffrer. Un package Roblox « Season Pass » (bêta) peut servir de base : à évaluer par le Lead.

---

## 10. Critères d'acceptation (testables en `_DEV`)

- [ ] Un niveau de jeu gagné donne 100 XP de saison (en part du niveau) ; les quêtes donnent 75 / 100 / 150 et 300 / 400 / 500 ; rien d'autre n'en donne.
- [ ] Au-delà de 1 000 XP de saison venues des niveaux dans un jour UTC, les niveaux comptent pour 25 % ; les quêtes, toujours en entier.
- [ ] Jours 22 à 28 : toute l'XP de saison compte double, pour tous, sans achat.
- [ ] Aucun produit Robux, aucun boost et aucun pass ne donne d'XP de saison.
- [ ] Achat au jour 25 avec 18 paliers franchis : les 18 récompenses dorées arrivent tout de suite, une seule fois, même après une reconnexion.
- [ ] Un reçu du pass traité deux fois ne donne la piste dorée qu'une fois.
- [ ] Joueur restreint (Player Emulator, ou PolicyService en échec) : l'écran montre la variante sans hasard avant l'achat ; aux paliers 2, 5, 8, 11, 14 et 17, il reçoit les éclats et le bonus fixe, jamais un coffre.
- [ ] Joueur non restreint : chaque coffre doré a son bouton « Détails » avant l'achat ; le total des chances fait 100 %.
- [ ] Les objets dorés ne sortent jamais d'un coffre, de la vitrine, de l'atelier ni du calendrier ; leur effet est nul (la recette d'une minute de référence est la même au centime près avec et sans eux).
- [ ] Aucun objet Héritage de Steve dans aucune piste.
- [ ] Fin de saison : les objets non reçus ne se donnent plus ; aucun écran ne dit « dernière chance » ; le minuteur suit l'horloge du serveur.
- [ ] Coffre des amis : un seul par jour UTC et par joueur, même avec 3 amis ; refusé si l'ami a un compte de moins de 30 jours ou moins de 2 h de station ; refusé sous 10 min de jeu actif ensemble.
- [ ] Les nouveaux noms de coffres s'affichent partout (Boutique, réserve, ouverture, cadeau du jour, quêtes, Marcel) ; la ligne « Rareté ou mieux : N % » est calculée depuis la Config ; la sauvegarde d'un profil existant se charge sans changement.
- [ ] `economy_season_pass_sim.py` et `economy_robux_prices_sim.py` passent.

---

## 11. Questions pour le créateur

1. **Collection (DEC-120).** Le calendrier v3 prend déjà 1,55 des 2,5 semaines d'avance permises. Si chaque saison donne 6 coffres gratuits, plus le coffre des amis, l'avance monte à **+3,9 semaines par an**. Que préfères-tu ?
   - **A (recommandé)** : on garde ces coffres gratuits et on relève la garde à 4 semaines **pour les saisons**, parce que chaque saison pourra aussi ajouter des objets à collectionner.
   - **B** : on garde 2,5 semaines ; la piste gratuite n'a plus de coffres (Fêtes, boosts, chocolats, éclats, lanterne).
2. **Noms des coffres.** Variante A (§5.1 : Commun, Rare, Épique, Légendaire, Légendaire de glace, Mythique, avec « Épique ou mieux : 45 % » collé au nom) ou variante B (§5.2 : seuls les coffres qui garantissent une rareté en portent le nom) ? Veux-tu garder un petit nom de thème sous le nom (par exemple « Coffre Légendaire · aurore ») ?
3. **Piste gratuite.** Deux boosts ×3 de 15 min (paliers 10 et 20) font finir le contenu 1 h plus tôt pour tout le monde. On les garde tous les deux, ou un seul (au palier 20) ?
4. **Thème de la saison 1.** « Givre » (argent et bleu glacé) et un renard polaire comme compagnon, ça te va ?
5. **Bonus à deux.** Gardes proposées : compte de l'ami d'au moins 30 jours, au moins 2 h de jeu chez nous, 10 min de jeu ensemble, 1 coffre par jour au plus. D'accord ?

---

## 12. Vérifications (exécutées localement le 2026-12-11)

| Commande | Résultat |
|---|---|
| `py -3 -I -X utf8 tools/validation/economy_season_pass_sim.py` (nouveau, 200 parties) | `TOUS LES CONTRÔLES PASSENT (12/12) ; à trancher par le créateur : M5` (code de sortie 1 tant que M5 n'est pas tranché) |
| `py -3 -I -X utf8 tools/validation/economy_robux_prices_sim.py` (contrôles S1 à S5 et V1 ajoutés) | `TOUS LES CONTRÔLES PASSENT (22/22)` (avant : 16/16) |
| `py -3 -I -X utf8 tools/validation/economy_calendar_weeks_sim.py` | `18/18 contrôles OK` (inchangé) |
| `py -3 -I -X utf8 tools/validation/economy_robux_shop_sim.py` | `TOUS LES CONTRÔLES PASSENT (28/28)` (inchangé) |
| `py -3 -I -X utf8 tools/validation/economy_chest_launch_sim.py` | `TOUS LES CONTRÔLES PASSENT (20/20)` (inchangé) |
| `py -3 -I -X utf8 tools/validation/economy_accel_sim.py` | `TOUS LES CONTRÔLES PASSENT` (inchangé) |

Extraits de `economy_season_pass_sim.py` :

```
  central         30 min/j | 5 / 10 / 14 / 19 | XP du 1er jour 1021
 [OK] X1 joueur central (30 min par jour) : 20 paliers entre le jour 15 et le jour 23 (environ 3 semaines) : jour 19
 [OK] X2 joueur de 15 min par jour : 20 paliers avant la fin (jour 28), rattrapage compris : jour 28
 [OK] X3 très actif (2 h par jour) : pas avant le jour 10 (plafond doux) : jour 11
  central        | gratuite  82.6 min de recette -> avance  79.6 min | + dorée  12.3 min -> avance  12.1 min | pire palier  7.8 %
 [OK] M1 ... pire 9.5 %, sautés 0
 [OK] M2 piste dorée : le joueur central finit le contenu moins de 1 % plus tôt (29 h = 1 740 min) : 12.1 min (piste gratuite : 79.6 min)
 [OK] A1 le coffre des amis ne verse aucun argent : effet sur les 29 h nul (0 min) : 0.00 min par coffre
  calendrier v3 seul                 | médiane sem.  46, 186/200 en 1 an, moyenne  45.9 (avance +1.55 sem.)
  + piste gratuite (saison 1 seule)  | médiane sem.  44, 191/200 en 1 an, moyenne  44.7 (avance +2.78 sem.)
  + piste gratuite                   | médiane sem.  44, 199/200 en 1 an, moyenne  43.4 (avance +4.03 sem.)
  + amis 2 j/7 (sans pass)           | médiane sem.  45, 193/200 en 1 an, moyenne  44.6 (avance +2.85 sem.)
  + gratuite + amis 2 j/7            | médiane sem.  44, 192/200 en 1 an, moyenne  43.5 (avance +3.91 sem.)
  + gratuite + amis 7 j/7            | médiane sem.  42, 200/200 en 1 an, moyenne  41.7 (avance +5.70 sem.)
  + gratuite + dorée (acheteur)      | médiane sem.  35, 200/200 en 1 an, moyenne  35.4 (avance +12.04 sem.)
 [À TRANCHER] M5 DEC-120 : ... +3.91 sem.
 [OK] F1 ... Summit 1.06, Glow 1.11, IceKey 1.15
```

**Non vérifié.**
- Rythme des niveaux au-delà de 10 h de jeu (hypothèse : 15 par heure) ; effet réel du pass Argent ×2 sur l'XP.
- Les saisons suivantes sont supposées identiques à la saison 1 (pour la collection sur un an).
- Bruit de tirage de la collection : environ ±0,3 semaine à 200 parties.
- Rien n'a été lancé dans Studio. Les prix de repère des cosmétiques sont des hypothèses, jamais affichées.
- Les règles Roblox (objets aléatoires payants, pass de saison) ont été relues par résumé dans PLAN_BOUTIQUE et l'audit, pas mot à mot.
