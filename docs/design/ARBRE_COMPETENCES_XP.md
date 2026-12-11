# Arbre de compétences, XP du joueur et chiffres des maquettes (DEC-045)

Propriétaire : game-economy-designer · Relecteurs : lead-luau-developer (faisabilité, Config), ui-ux (écran de l'arbre) · Dernière mise à jour : 2026-12-09 (**version 2 : valeurs de l'atelier, DEC-074**) · Statut : forme et XP **validées par le créateur le 2026-12-07 (DEC-046)** ; points laissés à l'économie par DEC-047 tranchés au §3.8 ; **effets des 112 compétences et signatures B revus après l'atelier du 2026-12-08 (DEC-074)** : tableaux du §2.3 remplacés. **Config v2, lot 1 fusionnée par le Lead le 2026-12-09** (commits 8e924a2, 56ffac0 : Accueil, Remontées, Services, Pistes) ; Équipe, Fêtes, Réputation gardent les valeurs v1. Révision 2.2 du même jour : référence v1 figée pour la simulation, chance du serveur en terrasse, garde-fou `earnRate` proportionnel (§4 ter).

## Journal des versions
| Version | Date | Changement |
|---|---|---|
| 1 | 2026-12-07 | Arbre de 128 compétences, XP, niveaux, cadeau du jour, boutons au sol (DEC-045 à DEC-047). |
| **2** | **2026-12-09** | **Atelier « que chaque achat se voie » (DEC-074)** : §2.3 remplacé par les valeurs retenues (force A « même puissance » ; petits achats = un petit chiffre + un objet qui apparaît ; un **palier ◆** tous les 3 maillons ; le **saisonnier** au palier 6 de l'Accueil). Signatures A aux niveaux **10 à 26** (avant 15 à 45), signatures B aux niveaux **40 à 70** (avant 60 à 120), toujours des niveaux ronds (2 ❄ ce niveau-là : le prix d'une signature). **Les 7 signatures B deviennent des « game changers »** (§2.3 bis) : le car de Steve, l'Heure de pointe au levier (60 s), le service en terrasse, les nocturnes, la polyvalence, la Grande Fête aux lanternes, les ambassadeurs. Vitesse des Fêtes remplacée par des éléments de Fête tant que les skis ne sont pas débloqués. Capacité des remontées sur **toutes** les remontées ; vitesse de l'Équipe sur les **3 postes**. Plafonds du §2.2 inchangés, 3 plafonds ajoutés pour des chiffres nouveaux et une ligne « signatures B » bornée. Simulation : `tools/validation/economy_skilltree_feel_sim.py` (§4 bis). Lot 1 au lancement (Accueil, Remontées, Services, Pistes) ; Équipe, Fêtes, Réputation juste après ; Village plus tard. |
| 2.2 | 2026-12-09 | Après la fusion de la v2 dans la Config : `economy_skilltree_feel_sim.py` compare à une **référence v1 figée** (`tools/validation/economy_skilltree_v1_reference.luau`, copie du commit 4c98c73) et vérifie que la Config porte bien l'arbre retenu (15 contrôles). Service en terrasse : `BaseSharePoints` **45** (et non 30), achats de l'arbre à l'encaissement confirmés (§2.3 bis, « Précisions pour le code »). Garde-fou `earnRate` proportionnel au niveau (§4 ter, `economy_earnrate_guard_check.py`). |
| 2.1 | 2026-12-09 | Arbre v2 validé (DEC-080) : `SIG_A_LEVEL` / `SIG_B_LEVEL` de `skilltree_xp_sim.py` passés aux valeurs v2 (§7.1 point 6) ; arbre complet à **6 h 16** au lieu de 6 h 48 (central), 4 h 54 au lieu de 5 h 13 (rapide), rythme inchangé. Guichet : simulation alignée sur la Config du 2026-12-08 (15 clients/min, Rapidité +25 %, commit a3084b0). |
Cadre : D1 à D14, DEC-040 à DEC-045 (`docs/Decisions.md`) ; maquettes validées `docs/ui/REFONTE_UI.md` et `docs/ui/maquettes/` ; étude `docs/design/ETUDE_TYCOONS_ROBLOX.md` (ce document **remplace son §4.11** et son calendrier de 5 jours du §4.10 d).
Simulation : `py -I -X utf8 tools/validation/skilltree_xp_sim.py` (ajouter `-v` pour le détail). **Exécutée localement le 2026-12-07 : « TOUS LES CONTRÔLES PASSENT ».**
Contrôle de la Config : `py -I -X utf8 tools/validation/economy_progression_check.py` (relit le fichier Luau et le compare à la simulation et à la timeline v4). **Exécuté localement le 2026-12-09** : 43 / 44 dans le dossier principal (seul « niveaux des signatures A / B » échoue tant que la Config porte la v1) ; **44 / 44** sur une copie de la Config avec `SignatureLevel` v2 (§3.7).

---

## 0. En bref

1. **L'XP vient de la station qui tourne** : chaque **client qui paie** donne de l'XP (1 XP, **3 XP si tu encaisses toi-même**), chaque **achat** (bouton, sous-amélioration, bâtiment, embauche), chaque **objectif**, **étoile**, **mission** et **palier de recettes**. Plus de clients = plus d'argent = plus d'XP. L'XP n'est jamais de l'argent (D11), ne s'achète pas en Robux, n'est jamais perdue.
2. **Construire puis démolir ne rapporte rien** : l'XP d'un achat n'est donnée **qu'une fois** (règle du « record »), le décor ne paie qu'en **beauté gagnée**, la Fête ×2 ne double pas l'XP.
3. **Niveaux** : un passage de niveau toutes les **2 min au début, 3 à 4 min ensuite, jusqu'à 10 h** ; **1 point de compétence (❄) par niveau**, +1 tous les 10 niveaux, +1 par chapitre de l'histoire.
4. **Grand arbre : 128 compétences** en 8 branches de 16 (7 jouables + **Village** verrouillée pour plus tard), dont **16 « signatures »** qui changent la façon de jouer. Effets petits, **plafonnés par chiffre**, **aucune compétence ne donne d'argent**. Réattribution gratuite : la 1re tout de suite, puis 1 toutes les 20 h réelles (DEC-136). **v2 (DEC-074)** : chaque achat fait apparaître quelque chose dans le monde, un palier ◆ tous les 3 maillons, et la **signature B de chaque branche est un « game changer »** (§2.3 bis).
5. **Simulé (scénario central)** : 1re compétence à **4:10** ; **niveau 6 à 10 min, 13 à 25 min, 24 à 1 h, 60 à 3 h, 168 à 10 h** ; une compétence achetée **toutes les 1,4 min** avant 25 min, puis **toutes les 3,0 à 3,7 min de 25 min à 10 h** (écart entre périodes ≤ 1,26 : **rythme constant**). Arbre complet à **6 h 48** (7 h 29 avec le Village), puis « maîtrise » (récompenses cosmétiques sans fin).
6. **Tous les « ? » des maquettes ont une valeur** (§3) : cadeau du jour sur 7 jours, plafonds des boosts, boutons au sol, sous-améliorations, employés, patience. Tableau unique pour le code au §3.7.

---

## 1. Gagner de l'XP

### 1.1 Principes
- **L'XP mesure le travail du directeur de station**, pas son compte en banque. Elle ne se dépense pas : elle fait monter le **niveau du joueur**, et chaque niveau donne des **points de compétence (❄)** qu'on place dans l'arbre.
- **Jamais de l'argent** : l'XP ne se convertit pas en euros et les euros ne s'achètent pas avec de l'XP (D11). **Jamais en Robux**, ni XP, ni points, ni multiplicateur d'XP (DEC-045, règle anti pay-to-win). Aucun boost ne multiplie l'XP.
- **Jamais perdue** : démolir, réattribuer, perdre une étoile de réputation ne retire pas d'XP ni de niveau.
- **Pas d'XP hors ligne** (gains hors ligne coupés jusqu'à l'alpha, DEC-011 ; ensuite, s'ils reviennent, ils resteront sans XP).
- **Pourquoi « par client » et pas « par euro »** : les euros des skieurs sont multipliés par ≈ 60 en 25 min (étude v4) et par ≈ 450 en 10 h (simulation). Comptée à l'euro, l'XP ferait des niveaux toutes les secondes au bout d'une heure, ou plus aucun au début. Le nombre de clients, lui, monte doucement (1 → 31 → ≈ 200 par minute) : c'est l'image fidèle de « faire de l'argent » qui garde un rythme constant. L'argent compte aussi directement par les **paliers de recettes** (§1.2).
- **Les montants « % » suivent le niveau** : la plupart des sources donnent une part du niveau en cours (ex. une sous-amélioration = 5 % d'un niveau). Ainsi **un niveau demande toujours à peu près le même nombre d'actions**, au niveau 5 comme au niveau 150. Le serveur calcule : `XP = arrondi au-dessus (part × XP du niveau actuel)`, minimum 1.

### 1.2 Sources et montants

| Source | XP | Exemple au niveau 10 (270 XP le niveau) | Exemple au niveau 60 (995 XP) | Règle |
|---|---|---|---|---|
| **Client qui paie, encaissé par un employé** | **1 XP** | 1 | 1 | un client = une XP, quel que soit le montant (D11 : vrai client, vraie dépense) |
| **Client encaissé par le joueur lui-même** (Carré au guichet) | **3 XP** | 3 | 3 | bonus d'action directe ×3 (règle « actif et gestionnaire ») |
| **Palier de recettes** (euros cumulés payés par les skieurs : 100, 200, 500, 1 000, 2 000, 5 000 €… série 1-2-5) | **25 %** | 68 | 249 | « faire de l'argent » : le cumul ne baisse jamais (pas d'abus) |
| Petit plus au sol (décor, vestige) pendant le Réveil | 2 % | 6 | — | une fois par bouton |
| **Pastille de sous-amélioration**, palier « Faire venir du monde » ou « Téléski », qualité d'employé | **5 %** | 14 | 50 | une fois par pastille (record, §1.3) |
| **Nouvel objet** : bâtiment, remontée, piste, section du télésiège, **embauche** | **15 %** | 41 | 150 | record par type, au plus 3 copies d'un même type |
| **Bâtiment qui passe au niveau supérieur** | **30 %** | 81 | 299 | une fois par niveau et par copie (record) |
| Point de beauté gagné dans un lieu (décor en construction libre) | 1 % par point | 3 | 10 | seulement au-dessus du **record** de beauté du lieu ; un lieu plein (100) ne rapporte plus |
| **Objectif du journal** | **20 %** | 54 | 199 | une fois par objectif |
| **Étoile** (réputation, puis Guide des Neiges) | **50 %** | 135 | 498 | une fois par étoile (meilleur palier) |
| **Mission de l'histoire** (D13) | **30 %** | 81 | 299 | une fois par mission |
| **Fin de chapitre** | **50 % + 1 point ❄** | 135 | 498 | une fois par chapitre |

Ce que l'XP **ne** compte **pas** : le cadeau du jour, les boosts, les euros des primes, la réattribution, la maîtrise, le temps passé sans rien faire (seuls les clients servis par les employés continuent de compter, voir §1.3).

Origine de l'XP simulée (scénario central) : **sur 25 min** achats 37 %, clients 19 %, étoiles 13 %, objectifs 13 %, paliers de recettes 9 %, histoire 8 % ; **sur 10 h** clients 41 %, achats 35 %, histoire 11 %, objectifs 8 %, beauté 2 %, étoiles 1 %, paliers de recettes 1 %.

### 1.3 Garde-fous anti-abus
| Risque | Règle (côté serveur) | Vérifié par la simulation |
|---|---|---|
| **Construire puis démolir en boucle** (remboursé 100 %) | **Règle du record** : le serveur garde, par type d'objet, le plus grand nombre de copies jamais posées (plafonné à 3) ; l'XP « nouvel objet » n'est donnée que quand ce record monte. Démolir ne retire rien, reconstruire ne redonne rien. | 100 cycles construire/démolir d'une buvette au niveau 20 : **66 XP une seule fois** |
| Poser beaucoup de copies puis tout revendre | Au plus **3 copies** par type donnent de l'XP de construction. | 10 bancs posés, démolis, reposés : XP pour **3 copies** |
| Sous-améliorations remboursées puis rachetées | Record **par type et par rang de copie** du nombre de pastilles achetées. | 8 pastilles, démolition, 8 rachetées : XP pour **8 pastilles**, pas 16 |
| Décor en masse (bancs à 5 €) | Le décor ne paie qu'en **points de beauté au-dessus du record du lieu** ; la beauté d'un lieu plafonne à 100. | 200 décors dans un lieu à 100 : **0 XP** |
| Fête ×2 (argent doublé) | L'XP des clients ne dépend pas des euros ; les **paliers de recettes** comptent les euros réels (Fête comprise, effet ≤ 1 % de l'XP). | 50 clients avec et sans Fête : **50 XP** dans les deux cas |
| Encaisser dans le vide | Une pression ne donne de l'XP que si **un vrai client** est servi (serveur, anti-répétition 0,25 s, REFONTE §14). | règle |
| Jouer chez un autre joueur | Seuls les clients et achats de **sa propre vallée** comptent (D1). | règle |
| Rester sans rien faire | Les employés continuent d'encaisser : 20 min d'absence à 1 h = **1 048 XP (2,1 niveaux)**, contre **3 158 XP** pour un joueur actif (**× 3**). Roblox déconnecte après 20 min d'inactivité. | simulé |
| Acheter de l'XP | Impossible : aucun produit, aucun multiplicateur d'XP, ni en euros ni en Robux. | règle |

### 1.4 Niveaux et points
- **XP pour passer du niveau n au niveau n + 1** : `R(n) = arrondi à 5 de (36 × n^0,8 + 44)`. Pas de niveau maximum.

| Niveau | 1 | 2 | 3 | 5 | 10 | 20 | 30 | 50 | 75 | 100 | 150 | 200 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| XP du niveau | 80 | 105 | 130 | 175 | 270 | 440 | 590 | 865 | 1 185 | 1 475 | 2 025 | 2 540 |

- **Points de compétence (❄)** : **1 par niveau gagné**, **+1 en plus à chaque niveau multiple de 10** (niveaux 10, 20, 30… : « palier »), **+1 par chapitre de l'histoire terminé** (D13 : 10 chapitres).
- **Affichage (proposition à l'ui-ux)** : un petit badge « Niv. 13 » avec une barre d'XP fine sous les étoiles (haut droite) ; « +14 XP » discret près du badge (regroupé : un seul nombre par seconde) ; passage de niveau : une ligne « Niveau 13 ! +1 ❄ », son neuf `LevelUp` (≤ 1 s), pastille sur l'icône « Ma station ». Aucun texte au centre de l'écran.

---

## 2. Le grand arbre : « Savoir-faire de Steve »

### 2.1 Forme
- **8 branches de 16 compétences = 128** : 7 jouables (112) + **Village** (16, verrouillée).
- Chaque branche = une **chaîne de 14 compétences** (on les prend dans l'ordre, du bas vers le haut du sapin) en 3 étages, plus **2 signatures** accrochées sur le côté :

| Partie | Compétences | Coût | Condition |
|---|---|---|---|
| Étage I (petites, fréquentes) | 1 à 6 | **1 ❄** | branche ouverte |
| **Signature A** | SA | **2 ❄** | compétence 6 de la branche + niveau propre à la branche (**10 à 26**, v2 ; Village 50) |
| Étage II | 7 à 11 | **1 ❄** | niveau ≥ 10 |
| Étage III | 12 à 14 | **1 ❄** | niveau ≥ 30 |
| **Signature B** (sommet, étoile, « game changer ») | SB | **2 ❄** | compétence 14 + niveau propre à la branche (**40 à 70**, v2, toujours un niveau rond : on y gagne 2 ❄ ; Village 130) |

- **Points pour tout l'arbre** : 126 ❄ (7 branches) + 18 ❄ (Village) = **144 ❄**.
- **Ouverture des branches, une à la fois** (on ne montre pas 128 cases à un débutant) :

| Branche (nom court à l'écran) | S'ouvre au niveau | Simulé (central) | Signature A / B au niveau |
|---|---|---|---|
| Accueil et guichet (**Accueil**) | 3 | 4:10 | **10 / 40** (v1 : 15 / 60) |
| Remontées (**Remontées**) | 5 | 8:35 | **14 / 50** (v1 : 20 / 70) |
| Restauration et petits endroits (**Services**) | 7 | 10:35 | **14 / 70** (v1 : 30 / 90) |
| Pistes et neige (**Pistes**) | 10 | 15:00 | **16 / 50** (v1 : 25 / 80) |
| Équipe (**Équipe**) | 13 | 21:50 | **18 / 60** (v1 : 35 / 100) |
| Événements et Fête (**Fêtes**) | 16 | 33:15 | **22 / 60** (v1 : 40 / 110) |
| Réputation et Guide des Neiges (**Réputation**) | 20 | 47:10 | **26 / 70** (v1 : 45 / 120) |
| Village de montagne (**Village**) | quand le village existe (DEC-043) | — | 50 / 130 |

  Vers 10 min, le joueur voit exactement les **3 branches de la maquette** (Accueil, Remontées, Services).
- **Aucune compétence ne débloque un objet à construire** ni ne donne d'argent : elles changent des règles et des chiffres. Le contenu (bâtiments, remontées, métiers) reste débloqué par le jeu (étoiles, objets construits), jamais par l'XP. Ainsi la réattribution ne casse rien.
- **Maîtrise** (quand une branche est complète) : son étoile du sommet devient « Maîtrise » : **1 ❄ = 1 récompense cosmétique** du thème de la branche (couleurs, fanions dorés, enseigne gravée, statue, tenue du personnel…), puis une « étoile de maîtrise » de plus, sans fin. **Aucun effet de simulation.** C'est ce qui garde un achat à faire après des heures.
- **Réattribution : gratuite, la 1re tout de suite, puis 1 toutes les 20 h réelles** (DEC-136 point 3, SEC-06 ; horloge du serveur, `Tree.RespecCooldownSeconds` = 72 000 s ; le temps restant s'affiche sur le bouton) (bouton « Rendre mes ❄ » dans l'écran, une confirmation). Tous les points reviennent ; la maîtrise n'est pas rendue (cosmétique). Les plafonds rendent le changement de compétences « selon la situation » de peu d'intérêt ; la limite de 20 h empêche surtout d'en faire un réglage à la seconde (SEC-06).

### 2.2 Plafonds par chiffre (toutes compétences comprises)
Effets petits et bornés : chaque chiffre a un plafond que l'arbre entier ne dépasse jamais (vérifié dans les tableaux ci-dessous ; à vérifier aussi par un test unitaire).

| Chiffre | Total de l'arbre | Plafond |
|---|---|---|
| Arrivées de skieurs | v2 : +30 % (Accueil 20, Pistes 4, Réputation 6) ; v1 : +26 % | **+30 %** |
| Vitesse d'encaissement des employés (guichet) | v2 : +30 % (Accueil 12, Équipe 18) ; v1 : +34 % | **+35 %** |
| Vitesse des employés de la location et de la buvette (v2 : l'Équipe vaut pour les 3 postes) | +18 % (Équipe) | **+35 %** |
| **Le saisonnier** (v2, chiffre nouveau `CounterHelper`) : un 2e personnage au guichet | 0,30 caissier (ACC-06) | **0,30** |
| Patience au guichet | +35 s (Accueil 25, Équipe 10) | **+40 s** |
| Capacité des remontées (permanente) | v2 : +12 % sur **toutes** les remontées (v1 : +18 % sur le téléski seul) ; + 5 % sur la plus chargée avec la Polyvalence | **+25 %** ; +20 % temporaire (Heure de pointe) |
| **Pannes réparées plus vite** (v2, chiffre nouveau `LiftRepairSpeed`) | −50 % de durée (REM-12) | **−50 %** |
| Patience dans les files des remontées | +30 s | **+40 s** |
| Remise sur les sous-améliorations, par famille (remontées · services · qualités d'employés) | −15 % · −15 % · −11 % | **−15 %** par famille ; embauche −10 % |
| Part des clients : buvette · petits endroits · pack de location | +11 · +7 · +3 points | **+12 points** chacun |
| Prix payés par les clients : buvette · location · petits endroits | +5 % · +2 % · +3 % | **+10 %** chacun |
| Usure de la neige | −30 % | **−30 %** |
| Vitesse de la dameuse | +20 % | **+25 %** |
| Note des pistes (critère « pistes ») | v2 : +5 (v1 : +4) | **+5** |
| Satisfaction générale | +6 (v2 : Réputation 3, Remontées 1, Pistes 1, Équipe 1) | **+6** ; +2 temporaire pendant une Fête |
| Vitesse de montée de la réputation | +20 % | **+20 %** |
| Beauté | +10 % | **+10 %** |
| Durée d'une Fête · durée du boost Vitesse | +60 s · +2 min | **+60 s · +2 min** |
| Stock de boosts · Fêtes gratuites par jour · plafond quotidien de Fête | +2 · +1 · +10 min | **+2 · +1 · +10 min** |
| **Navette de la Fête** (v2, chiffre nouveau `PartyShuttleExtra`) | 4 skieurs (EVE-03) + 4 (EVE-12) + 3 × 2 avant les skis | **+10** skieurs en plus des 4 |
| **Signatures B** (v2, §2.3 bis) : effets bornés **hors plafonds permanents**, comme l'étaient l'Heure de pointe, Encaisser à deux et les Ambassadeurs en v1 | car de Steve 30 skieurs regroupés (0 en moyenne) · levier +20 % 60 s toutes les 5 min · ventes dans les files 12/min · nocturne +20 % d'arrivées la nuit · ambassadeurs +5 % d'arrivées · lanternes +60 s par Fête | chacun à sa borne ; jamais d'argent direct ; la Fête reste ×2 |
| Village : arrivées du village | +24 % | **+25 %** |
| Village (provisoire, DEC-047) : part des boutiques · marche village → pistes · satisfaction · satisfaction pendant une Fête · beauté | +10 points · −10 % · +1 · +2 · +5 % | **+12 points · −15 % · +3 · +2 · +10 %** (alignés sur les chiffres voisins) |

Aucun chiffre « argent gagné », « XP gagnée » ou « multiplicateur de la Fête » n'existe dans l'arbre (la Fête reste ×2, jamais ×3).

### 2.3 Les branches (v2, valeurs retenues après l'atelier, DEC-074)
Format : n° · nom · **effet** (le chiffre pour la Config) · **ce qu'on voit** (l'objet fixe qui apparaît avec la compétence et disparaît si l'on rend ses ❄, D2). ◆ = **palier** (maillons 3, 6, 9, 12 : vue de 2 s sur l'endroit, passable, DEC-074 point 5 ; les petits achats ont un repère qui clignote). ★ = signature (2 ❄). La fiche montre l'avant → après en unités du jeu (ARBRE_ATELIER §2). Les noms v1 sont gardés ; certains changent de place. Les chiffres marqués « (sans effet aujourd'hui) » dans l'atelier doivent être **branchés** par le Lead (§7).

**Accueil et guichet** (icône guichet, s'ouvre au niveau 3 ; lot 1)
| n° | Compétence | Effet | Ce qu'on voit |
|---|---|---|---|
| ACC-01 | Accueil chaleureux | patience au guichet +10 s | un banc et une lanterne allumée dans la file ; Léa salue |
| ACC-02 | Affiches au col | arrivées +2 % | 3 affiches colorées sur la route d'arrivée |
| ACC-03 ◆ | Navette du ski-club | arrivées +6 %, **livrées par groupes** (au moins 3 skieurs, au plus un passage toutes les 2 min) | un minibus dépose un groupe au parking |
| ACC-04 | Monnaie préparée | encaissement du guichet +3 % | la caisse s'ouvre plus vite, les pièces brillent |
| ACC-05 | Thé offert dans la file | patience au guichet +10 s | un thermos fumant au bout de la file |
| ACC-06 ◆ | **Le saisonnier** (DEC-074 point 3) | **+0,30 caissier** au guichet (`CounterHelper`) | un jeune saisonnier encaisse à côté de Léa ; la file fond à vue |
| **ACC-SA ★** | **Car du week-end** (niv. **10**) | un autocar de **10 skieurs toutes les 10 min** de station ouverte (+1 skieur/min en moyenne, par vagues) | l'autocar bleu, toast « Un car arrive ! » |
| ACC-07 | Panneaux sur la route | arrivées +2 % | panneaux bleus le long de la route |
| ACC-08 | Forfaits à la journée | encaissement +3 % | un présentoir de forfaits sur le comptoir |
| ACC-09 ◆ | Office du tourisme | arrivées +4 % (la navette passe plus souvent) | un kiosque en bois avec drapeau au parking |
| ACC-10 | Bornes de forfaits | encaissement +3 % | 2 bornes lumineuses à côté du guichet |
| ACC-11 | Accueil en plusieurs langues | arrivées +2 % | 4 petits drapeaux au-dessus du guichet |
| ACC-12 ◆ | Navette de la gare | arrivées +4 %, par groupes | un 2e véhicule (bus jaune) dessert la station |
| ACC-13 | Deuxième file | encaissement +3 % | une 2e rangée de barrières : la file se coupe en deux |
| ACC-14 | Banc chauffé | patience au guichet +5 s | un banc avec des braises |
| **ACC-SB ★** | **Le car de Steve** (niv. **40**) | game changer, §2.3 bis | le vieux car rouge de Steve et la cloche du guichet |

Totaux : arrivées +20 %, guichet +12 % + le saisonnier, patience +25 s.

**Remontées** (icône perche, niveau 5 ; lot 1). La capacité vaut pour **toutes** les remontées, télésiège compris.
| n° | Compétence | Effet | Ce qu'on voit |
|---|---|---|---|
| REM-01 | Perches bien réglées | capacité +1 % | perches repeintes aux couleurs de la station |
| REM-02 | Musique au départ | patience en file +10 s | un haut-parleur et des notes de musique au-dessus de la file |
| REM-03 ◆ | Pisteur au départ | capacité +3 % | un pisteur aide les skieurs à prendre la perche |
| REM-04 | Graissage régulier | pastilles des remontées −3 % | bidon d'huile, poulies qui brillent, prix barrés sur les plaques |
| REM-05 | Abri de file | patience en file +10 s | un toit en bois au-dessus de la file |
| REM-06 ◆ | Moteurs révisés | capacité +3 % | le moteur sonne plus aigu ; perches plus serrées |
| **REM-SA ★** | **Files partagées** (niv. **14**) | quand une file est 2 fois plus longue que celle d'une autre remontée, les skieurs suivants vont vers la moins chargée | panneau au départ « Télésiège 2 min · Téléski 5 min » |
| REM-07 | Câbles contrôlés | capacité +1 % | un technicien sur un pylône |
| REM-08 | Plans de Steve | pastilles −4 % | les plans de Steve affichés dans la cabane |
| REM-09 ◆ | Commande électronique | capacité +2 % | un écran lumineux dans la cabane du téléski |
| REM-10 | Sièges rembourrés | satisfaction +1 | coussins rouges sur le télésiège |
| REM-11 | Achats en gros | pastilles −4 % | caisses de pièces au pied du pylône |
| REM-12 ◆ | Équipe de maintenance | capacité +2 % et **pannes réparées 2 fois plus vite** (`LiftRepairSpeed` 0,5 ; pannes de DEC-071) | 2 mécaniciens et leur cabane |
| REM-13 | Gare chauffée de Steve | patience en file +10 s | fumée de la cheminée de la gare |
| REM-14 | Pièces d'avance | pastilles −4 % | un râtelier de pièces neuves |
| **REM-SB ★** | **Heure de pointe** (niv. **50**) | game changer, §2.3 bis | levier rouge et gyrophares à chaque gare |

Totaux : capacité +12 % (toutes remontées), patience en file +30 s, remises −15 %, satisfaction +1.

**Restauration et petits endroits** (icône tasse, niveau 7 ; lot 1). Totaux identiques à la v1 ; ordre et objets nouveaux.
| n° | Compétence | Effet | Ce qu'on voit |
|---|---|---|---|
| SER-01 | Chocolat bien chaud | part de la buvette +2 points | de la vapeur au-dessus des tasses |
| SER-02 | Skis bien fartés | prix de la location +2 % | des skis qui brillent sur le râtelier |
| SER-03 ◆ | Terrasse au soleil | part de la buvette +3 points | 2 tables et des parasols ; des skieurs s'assoient, tasse en main |
| SER-04 | Crêpes au sucre | prix de la buvette +2 % | panneau « Crêpes » et crêpière fumante |
| SER-05 | Casiers bien rangés | part des petits endroits +2 points | casiers repeints et numérotés |
| SER-06 ◆ | Photo souvenir | part des petits endroits +3 points | un photographe au point photo, avec un flash |
| **SER-SA ★** | **Plat du jour** (niv. **14**) | part de la buvette +5 points | une ardoise devant la buvette, le plat change à chaque session |
| SER-07 | Fournisseurs de la vallée | pastilles des services −5 % | un petit camion de livraison derrière la buvette |
| SER-08 | Pack casque et bâtons | part du pack de location +3 points | des casques alignés sur une étagère |
| SER-09 ◆ | Vin chaud maison | prix de la buvette +3 % | un chaudron fumant, une guirlande allumée le soir |
| SER-10 | Banc chauffant | part de la buvette +1 point | un banc avec des braises sur la terrasse |
| SER-11 | Remises fournisseurs | pastilles −5 % | un tampon « Remise » sur les factures |
| SER-12 ◆ | Luge du soir | prix des petits endroits +3 % | des lanternes le long de la piste de luge, allumées la nuit |
| SER-13 | Recettes de Steve | part des petits endroits +2 points | le carnet de Steve ouvert sur le comptoir |
| SER-14 | Achats groupés | pastilles −5 % | des palettes de caisses derrière la buvette |
| **SER-SB ★** | **Service en terrasse** (niv. **70**) | game changer, §2.3 bis | un serveur de Steve avec son plateau, sur la terrasse et le long des files |

Totaux : buvette +11 points, petits endroits +7, pack +3, prix +5 % / +2 % / +3 %, remises −15 %.

**Pistes et neige** (icône dameuse, niveau 10 ; lot 1)
| n° | Compétence | Effet | Ce qu'on voit |
|---|---|---|---|
| PIS-01 | Balisage soigné | note des pistes +1 | des jalons orange le long de la piste de Steve |
| PIS-02 | Neige tassée | usure de la neige −5 % | la piste brille un peu plus |
| PIS-03 ◆ | Dameuse rodée | dameuse +10 % | phares et gyrophare sur la dameuse, trace plus nette |
| PIS-04 | Pistes damées | arrivées +2 % | un panneau « Pistes damées ce matin » |
| PIS-05 | Filets et matelas | note des pistes +1 | filets rouges au bord, matelas autour des pylônes |
| PIS-06 ◆ | Canons d'appoint | usure −10 % | 2 canons à neige qui soufflent le matin et la nuit |
| **PIS-SA ★** | **Neige de culture** (niv. **16**) | la neige ne descend jamais sous « Damée » (60) | les canons couvrent toute la piste |
| PIS-07 | Dameuse chauffée | dameuse +5 % | de la fumée à l'échappement de la dameuse |
| PIS-08 | Pistes élargies | note des pistes +1 | les jalons s'écartent, la piste est plus large |
| PIS-09 ◆ | Panorama noté | arrivées +2 % et note des pistes +1 | une table d'orientation au sommet |
| PIS-10 | Neige du matin | usure −5 % | traces fraîches de damage le matin |
| PIS-11 | Dameuse à treuil | dameuse +5 % | un treuil sur la dameuse dans la pente |
| PIS-12 ◆ | Canons sur les crêtes | usure −10 % | des canons sur la crête, panaches visibles de loin |
| PIS-13 | Bosses sculptées | note des pistes +1 | un champ de bosses au bord de la piste |
| PIS-14 | Pisteur-secouriste | satisfaction +1 | un pisteur en rouge patrouille sur la piste |
| **PIS-SB ★** | **Ski de nuit** (niv. **50**) | game changer, §2.3 bis (le repli « +3 % sans cycle jour-nuit » est retiré : le cycle existe) | lampadaires sur toutes les pistes, skieurs à la frontale |

Totaux : note des pistes +5, usure −30 %, dameuse +20 %, arrivées +4 %, satisfaction +1.

**Équipe** (icône deux silhouettes, niveau 13 ; lot 2, juste après le lancement). La vitesse vaut pour les **3 postes** (guichet, location, buvette) ; au guichet, plafond commun avec l'Accueil (35 %).
| n° | Compétence | Effet | Ce qu'on voit |
|---|---|---|---|
| EQU-01 | Tablier neuf | vitesse +1 % | tous les employés en tablier aux couleurs de la station |
| EQU-02 | Formation express | qualités des employés −3 % | un tableau « Formation » dans le chalet |
| EQU-03 ◆ | Pause chocolat | vitesse +4 % | un coin pause derrière le guichet ; les employés reviennent en courant |
| EQU-04 | Badge du personnel | patience à tous les postes +5 s | un badge doré sur chaque employé |
| EQU-05 | Rotation des postes | vitesse +1 % | un planning affiché derrière le comptoir |
| EQU-06 ◆ | Uniformes de Steve | vitesse +3 % et satisfaction +1 | tout le personnel en veste rouge de Steve |
| **EQU-SA ★** | **Encaisser à deux** (niv. **18**) | quand le joueur sert à côté d'un employé, l'employé va +25 % plus vite (hors plafond, pendant le service) | un « check » de la main entre vous deux |
| EQU-07 | Recrutement au village | embauche −10 % | une affiche « On embauche ! » au village |
| EQU-08 | Caisse rapide | vitesse +1 % | un tiroir-caisse neuf qui claque |
| EQU-09 ◆ | Repas du personnel | vitesse +4 % | une table du personnel près du chalet, à midi |
| EQU-10 | Tutorat | qualités −4 % | un ancien montre les gestes à un jeune |
| EQU-11 | Esprit d'équipe | patience à tous les postes +5 s | photo d'équipe accrochée au guichet |
| EQU-12 ◆ | Logement du personnel | vitesse +3 % | un petit chalet du personnel |
| EQU-13 | Maîtres du métier | vitesse +1 % | un médaillon « Maître » sur les plus anciens |
| EQU-14 | Plans de formation | qualités −4 % | un classeur de plans sur le bureau |
| **EQU-SB ★** | **Polyvalence** (niv. **60**) | game changer, §2.3 bis | les employés courent d'un poste à l'autre |

Totaux : vitesse +18 % (3 postes), remises −11 %, embauche −10 %, patience +10 s, satisfaction +1.

**Événements et Fête** (icône fanion, niveau 16 ; lot 2). Chaque compétence ajoute un élément au spectacle de la Fête ; aucune ne change le ×2. **Vitesse (DEC-074 point 6, par défaut, réversible)** : aucun boost Vitesse dans les maillons 1 à 9 ; les 3 maillons à Vitesse (10, 11, 13) donnent **un élément de Fête tant que les skis ne sont pas débloqués** (leur objet s'allume pendant la Fête et la navette de la Fête amène 2 skieurs de plus) ; dès les skis, ils donnent **en plus** leur temps de Vitesse. Rien n'est retiré au passage des skis. Le Carnet des fêtes (EVE-08) offre une **Fête** avant les skis, une Vitesse après.
| n° | Compétence | Effet | Ce qu'on voit |
|---|---|---|---|
| EVE-01 | Fanions de fête | Fête +15 s | des fanions sur le front de neige pendant la Fête |
| EVE-02 | Clochettes | Fête +15 s | des clochettes sonnent au lancement de la Fête |
| EVE-03 ◆ | Annonce au micro | au début de chaque Fête, une navette de 4 skieurs | une voix : « C'est la Fête ! » ; la navette arrive |
| EVE-04 | Lampions | Fête +15 s | des lampions allumés pendant la Fête et la nuit |
| EVE-05 | Musique d'ambiance | satisfaction +2 pendant la Fête | une enceinte et des notes de musique au pied des pistes |
| EVE-06 ◆ | Calendrier des fêtes | réserve de boosts +2 (5 → 7) | un grand calendrier sur le chalet, cases cochées |
| **EVE-SA ★** | **Fête du samedi** (niv. **22**) | +1 Fête offerte par jour réel, plafond quotidien +5 min | une banderole « Fête du samedi » à la 1re connexion du jour |
| EVE-07 | Feux de Bengale | Fête +15 s (4:00 au total) | des feux rouges sur la neige pendant la Fête |
| EVE-08 | Carnet des fêtes | 1 objectif sur 3 offre une Fête (avant les skis) ou une Vitesse (après) | une page de carnet s'affiche à l'objectif |
| EVE-09 ◆ | Moniteurs déguisés | patience au guichet +10 s pendant la Fête (dans le plafond de 40 s) | 2 moniteurs costumés dansent près du guichet |
| EVE-10 | Chaussures légères | avant les skis : navette de la Fête +2 ; après : + Vitesse +30 s | guirlandes sur les bâtiments pendant la Fête ; étincelles sous les pieds pendant la Vitesse |
| EVE-11 | Feu de camp | avant les skis : navette +2 ; après : + Vitesse +60 s | un feu de camp au pied des pistes, la nuit et pendant la Fête |
| EVE-12 ◆ | Retraite aux flambeaux | navette de la Fête +4 (4 → 8) | une descente aux flambeaux à chaque Fête |
| EVE-13 | Bonshommes de neige | avant les skis : navette +2 ; après : + Vitesse +30 s | 3 bonshommes de neige sur le front de neige |
| EVE-14 | Festival d'hiver | chaque nouvelle étoile offre une Fête | une bannière à chaque nouvelle étoile |
| **EVE-SB ★** | **Grande Fête** (niv. **60**) | game changer, §2.3 bis ; plafond quotidien +5 min | feux d'artifice et lanternes dorées |

Totaux : Fête +60 s, Vitesse +2 min (après les skis), réserve +2, plafond quotidien +10 min, navette de la Fête 4 → 14 skieurs au plus.

**Réputation et Guide des Neiges** (icône étoile, niveau 20 ; lot 2)
| n° | Compétence | Effet | Ce qu'on voit |
|---|---|---|---|
| REP-01 | Livre d'or | réputation +4 % plus vite | un pupitre près du guichet ; des skieurs s'arrêtent pour écrire |
| REP-02 | Sourire de Marcel | satisfaction +1 | Marcel salue les skieurs de la main |
| REP-03 ◆ | Bulles claires | les skieurs mécontents montrent leur problème ; le tableau de la station surligne le problème n° 1 (aucun chiffre) | bulles explicites au-dessus des skieurs |
| REP-04 | Toilettes propres | satisfaction +1 | la cabane des toilettes repeinte |
| REP-05 | Avis des habitués | réputation +4 % | un tableau de petits mots au chalet |
| REP-06 ◆ | Plan des pistes | arrivées +2 % | un grand plan illustré au départ des pistes |
| **REP-SA ★** | **Carnet du Guide** (niv. **26**) | 10 min avant la visite du Guide des Neiges, ses 3 critères s'affichent (dépend du Guide, alpha) | le carnet du Guide sur le pupitre |
| REP-07 | Panneau des records | réputation +4 % | un panneau « Skieurs servis aujourd'hui : 1 245 » |
| REP-08 | Photographe | beauté +5 % | un photographe mitraille le front de neige |
| REP-09 ◆ | Accueil des familles | satisfaction +1 | une aire pour les enfants avec un bonhomme de neige géant |
| REP-10 | Réponses aux avis | réputation +4 % | Marcel au téléphone dans le chalet |
| REP-11 | Station photogénique | beauté +5 % | des cadres photo aux points de vue |
| REP-12 ◆ | Label « Station familiale » | arrivées +2 % | un grand panneau du label au parking |
| REP-13 | Vitrine de Steve | réputation +4 % | une vitrine avec les objets de Steve |
| REP-14 | Critiques élogieuses | arrivées +2 % | un article de journal encadré au guichet |
| **REP-SB ★** | **Ambassadeurs** (niv. **70**) | game changer, §2.3 bis | des fans en écharpe aux couleurs de la station |

Totaux : vitesse de réputation +20 %, beauté +10 %, satisfaction +3, arrivées +6 %.

### 2.3 bis Les 7 signatures B : des « game changers » (DEC-074 point 4)
**Règle commune.** La signature B est le **dernier achat** d'une branche (après les 14 maillons), **2 ❄**, et se **débloque en montant de niveau** : chaque branche a son niveau, toujours un **niveau rond** (40, 50, 60, 70), où l'on gagne justement **2 ❄**. Dès l'ouverture de la branche, la fiche du sommet montre le game changer et son niveau (« Au bout de la branche : le car de Steve · niv. 40 ») ; au passage du niveau, si les 14 maillons sont acquis, toast « Game changer disponible ! » ; à l'achat, vue de 2 s sur l'endroit (passable), bannière et son propres à la branche.
Chaque signature B apporte **une nouvelle façon de jouer qu'on voit dans le monde** : soit **un nouveau geste** (sonner la cloche, tirer le levier, ramasser les lanternes), soit **une corvée qui disparaît** (la file ne déborde plus, l'équipe s'organise seule), soit **un chiffre qui devient des skieurs visibles** (nocturnes, ambassadeurs). **Aucune ne donne d'argent directement, aucune n'est vendue, la Fête reste ×2** ; leurs effets sont bornés (§2.2, dernière ligne). Réglages dans `Tree.SignatureRules` (§3.7).

| Branche | Signature B (niveau) | Avant | Après (règle exacte) | Ce qu'on voit | Bornes |
|---|---|---|---|---|---|
| Accueil | **Le car de Steve** (40) | les skieurs arrivent au hasard ; une file trop longue fait partir des clients | **La cloche du guichet** : appuyer (Carré près de la cloche, ou bouton de la fiche du guichet) fait arriver **15 s plus tard** le vieux car de Steve avec **30 skieurs d'un coup** ; recharge **8 min**. Le car **regroupe** les arrivées (les 30 skieurs sont pris sur les arrivées suivantes : aucune en plus en moyenne) : sa force, c'est de **choisir le moment** (au lancement d'une Fête, juste après un coup de levier). En plus, **la file de Steve** : plus personne ne quitte la file du guichet (règle v1 `NeverLeaves`, déjà codée). | le car rouge de Steve se gare, une dizaine de skieurs en descendent (+30 au compteur), la cloche a un anneau de recharge | 30 skieurs / 8 min ; 0 skieur de plus en moyenne |
| Remontées | **Heure de pointe** (50) | la file s'allonge, on attend qu'elle se vide | **Un levier rouge à chaque gare** (et un bouton dans la fiche des remontées) : le tirer lance **60 s d'Heure de pointe** : **toutes les remontées +20 %**, puis **4 min de repos** (le levier remonte lentement). Si une file dépasse **12 skieurs** et que le levier n'est pas tiré dans les **30 s**, **Marcel le tire** (40 s seulement : l'action directe vaut mieux). DEC-074 point 7 : coup de boost de 60 s avec gyrophare. | gyrophares orange sur toutes les gares, musique rapide, perches plus serrées, chrono « 0:47 » ; la file de 12 fond en moins d'une minute (≈ +16 skieurs/min vers 2 h 30) | +20 % (plafond temporaire v1), 60 s sur 5 min |
| Services | **Service en terrasse** (70) | chaque comptoir a sa file ; les files des remontées ne rapportent rien | **Un serveur de Steve** circule entre la terrasse et les files des remontées : la buvette et les petits endroits **servent 2 clients à la fois** (débit des offres ×2), et un skieur qui attend **plus de 20 s** dans une file de remontée **commande au serveur** (même chance qu'à la buvette, prix de la buvette, **une fois par visite**). **Les files rapportent.** | le serveur, plateau à la main, passe le long des files ; tasses fumantes dans la file | 12 ventes/min au plus dans les files ; parts et prix dans leurs plafonds |
| Pistes | **Ski de nuit** (50) | la nuit (5 min sur 20) ressemble au jour | **Chaque nuit devient une nocturne** : les lampadaires s'allument sur toutes les pistes, une musique de nocturne, **+20 % d'arrivées pendant la nuit**. La dameuse peut toujours damer la nuit. Une nuit = un coup de levier d'Heure de pointe (5 min ≥ 60 s + 4 min). | lampadaires, skieurs à la frontale, toast « Nocturne ! » au crépuscule | +20 % la nuit seulement (≈ +5 % en moyenne) |
| Équipe | **Polyvalence** (60) | chaque employé reste à son poste, même sans client | Un employé **sans client depuis 10 s** court aider **le poste le plus chargé** : guichet, location, buvette, **ou l'embarquement de la remontée la plus chargée** (capacité de cette remontée **+5 %** tant qu'il y est, dans le plafond de 25 %). Plus besoin d'équilibrer les renforts poste par poste. | les employés courent d'un poste à l'autre ; un employé en gilet aide à l'embarquement | +5 % sur une remontée ; aucun employé en plus |
| Fêtes | **Grande Fête** (60) | on lance la Fête et on regarde | Chaque Fête s'ouvre par des **feux d'artifice** tirés du sommet, et **4 lanternes dorées** s'allument dans la vallée (à des endroits différents à chaque fois, visibles sur la carte). **Chaque lanterne ramassée prolonge la Fête de 15 s.** La Fête devient une course dans la station. Toujours ×2 ; plafond quotidien de Fête +5 min. | feux d'artifice, lanternes qui brillent, compteur « Lanternes 2/4 » | +60 s par Fête au plus, dans le reste maximal (9 min) et le plafond quotidien (40 min au plus) |
| Réputation | **Ambassadeurs** (70) | la note de la station est un chiffre dans un menu | **La note fait venir des fans** : au-dessus de **88**, chaque point de note amène **+1 % d'arrivées** (au plus **+5 %**, note 93 et plus), sous forme de skieurs en écharpe aux couleurs de la station. À chaque nouvelle étoile, un groupe de fans arrive avec une banderole. Décorer, damer et raccourcir les files rapporte des skieurs qu'on voit (retour des amis, DEC-073 point 7). | fans en écharpe, banderole, compteur près du livre d'or « Ambassadeurs : +3 % » | +5 % d'arrivées au plus |

**Cas limites et anti-frustration** : station fermée → cloche, levier et lanternes inactifs (rien n'est perdu, la recharge attend) ; le car et les lanternes respectent la limite de PNJ (DEC-073 : peu de PNJ, très animés : environ 10 skieurs visibles descendent du car, les autres sont comptés) ; pendant une panne (DEC-071), le levier marche quand même sur les autres remontées ; « Rendre mes ❄ » retire la signature, son objet et ses effets en cours (le car déjà en route arrive quand même). Les recharges ne sont pas sauvegardées (mémoire de session, comme le Coup de feu).

**Critères d'acceptation (signatures B)** :
- [ ] Chaque signature B n'est achetable qu'avec les 14 maillons de sa branche, son niveau (40 / 50 / 70 / 50 / 60 / 60 / 70) et 2 ❄ ; le serveur refuse sinon sans rien changer.
- [ ] Car de Steve : une pression sur la cloche fait arriver 30 skieurs en 15 s ; la cloche refuse pendant 8 min ; sur 30 min avec la cloche utilisée à chaque recharge, le nombre total d'arrivées est le même qu'en ne la touchant pas (à ± 1 car près) ; plus aucun client ne quitte la file du guichet.
- [ ] Heure de pointe : le levier donne +20 % de capacité à toutes les remontées pendant 60 s, puis refuse pendant 240 s ; Marcel le tire (40 s) si une file dépasse 12 depuis 30 s ; jamais deux Heures de pointe en même temps.
- [ ] Service en terrasse : les offres de la buvette et des petits endroits sont servies 2 à la fois ; au plus 12 ventes par minute dans les files ; un même skieur n'achète qu'une fois au serveur par visite.
- [ ] Ski de nuit : pendant la nuit, les arrivées sont ×1,20 ; le jour, aucun changement ; les lampadaires s'allument au crépuscule.
- [ ] Polyvalence : un employé sans client depuis 10 s va au poste le plus chargé ; à l'embarquement d'une remontée, il ajoute +5 % de capacité, total de l'arbre ≤ 25 %.
- [ ] Grande Fête : 4 lanternes par Fête, +15 s chacune, jamais plus de +60 s par Fête ; la Fête reste ×2 ; le reste maximal (9 min) et le plafond quotidien sont respectés.
- [ ] Ambassadeurs : arrivées × (1 + min(5 %, max(0, note − 88) %)) ; note 80 → +0 %, note 91 → +3 %, note 99 → +5 %.
- [ ] Aucune signature ne verse d'euros ni d'XP, ni ne change le ×2 de la Fête (revue QA).

**Précisions pour le code (2026-12-09, après la fusion du lot 1)** :
- **Chance de commander au serveur dans une file** (`SignatureRules.TerraceService.BaseSharePoints`) : **45**, pas 30. La spec dit « même chance qu'à la buvette » : chance = **45 (comptoir 40 + poêle 5) + pastilles Terrasse (ligne `Cafe/Terrace` seule) + arbre `BarShare`, bornée à 100** (au plus 99, comme le test « parts bornées » de `Reequilibrage.spec`). Le 0,30 de la simulation (`queue_wait_share`) est la part des skieurs servis qui attendent plus de 20 s : une hypothèse du modèle, que le serveur **mesure** déjà (attente réelle de chaque skieur). Prendre 30 comme chance compte ce filtre deux fois (3,6 ventes/min au lieu de 11,8 pour 40 skieurs/min avec une buvette pleine). Effet sur la courbe : nul tant que les remontées ne limitent pas, plafond de 12 ventes/min inchangé (sensibilité imprimée par `economy_skilltree_feel_sim.py`).
- **`BarShare` et `RentalPackShare` de l'arbre** : oui, **achat déterministe à l'encaissement** (accumulateur, comme les petits endroits), pas un tirage : chaque client encaissé ajoute `points / 100` à un compteur, une vente quand il atteint 1 (pack : seulement parmi les clients qui louent). C'est exactement la moyenne que comptent les simulations (part × prix par client servi), sans hasard ; × Fête comme les autres dépenses des skieurs.

### 2.3 ter Village (inchangé, provisoire)
**Village de montagne** (sapin enneigé « Bientôt », verrouillé ; **provisoire**, à revoir quand le village sera conçu)
| n° | Compétence | Effet |
|---|---|---|
| VIL-01 | Chambres chez l'habitant | arrivées du village +3 % |
| VIL-02 | Boulangerie | part des boutiques du village +2 points |
| VIL-03 | Sentier éclairé | marche village → pistes −5 % |
| VIL-04 | Gîte de la vallée | arrivées du village +3 % |
| VIL-05 | Marché d'hiver | part des boutiques +2 points |
| VIL-06 | Patinoire en bois | satisfaction au village +1 |
| **VIL-SA ★** | **Petit train de montagne** (niv. 50) | le train arrive toutes les 6 min avec un groupe (vague visible) |
| VIL-07 | Hôtel des cimes | arrivées du village +4 % |
| VIL-08 | Navette village-pistes | marche −5 % |
| VIL-09 | Restaurants du village | part des boutiques +3 points |
| VIL-10 | Fontaine gelée | beauté du village +5 % |
| VIL-11 | Gare restaurée | arrivées du village +4 % |
| VIL-12 | Boutiques de souvenirs | part des boutiques +3 points |
| VIL-13 | Rues illuminées | pendant une Fête, satisfaction au village +2 |
| VIL-14 | Grand hôtel | arrivées du village +5 % |
| **VIL-SB ★** | **Station-village** (niv. 130) | les clients logés au village reviennent le lendemain : arrivées du village +5 % permanents |

Ajouter du contenu plus tard (saisons, chapitres) : une **nouvelle branche de 16** ou **2 compétences par branche** à la fois, avec les mêmes règles (coût 1 ❄, plafonds inchangés ou relevés par décision). Le Village s'ouvre avec les points déjà gagnés (un joueur qui a fini l'arbre a des ❄ en réserve s'il n'a pas tout mis en maîtrise : proposer à l'ui-ux un rappel « Garde des ❄ pour le Village » une fois l'annonce faite).

### 2.4 Cohérence avec l'étude et la maquette
- **Remplace l'étude §4.11** : 24 nœuds payés « aux paliers de skieurs servis » → **128 compétences payées en ❄ gagnés par l'XP** (DEC-045). Les 4 branches de l'étude sont gardées (Remontées, Accueil et guichet, Restauration et petits endroits, Pistes et événements coupée en deux) et leurs effets sont repris dans les étages I et II, avec des valeurs plus petites car plus nombreuses. La règle « réattribution gratuite » (1 toutes les 20 h depuis DEC-136) et « aucun nœud ne donne d'argent » ne change pas.
- **Maquette e** : nœuds de 64 px reliés par des traits, sommet en étoile, fiche à droite (« Navette du ski-club · Accueil · 3 · +3 % de skieurs · 1 ❄ · Accueil 2 acquis »), compteur « ❄ 3 » en haut à droite. Tout cela est gardé.

### 2.5 Afficher 8 branches à la manette PS5 (proposition à l'ui-ux, qui tranche)
- **Rangée de sapins** : l'écran montre **3 sapins entiers** à la fois (comme la maquette) ; celui du milieu est sélectionné (100 %), les voisins à 80 %. **L2 / R2** font glisser la rangée d'un sapin (L1 / R1 restent pour les onglets Arbre · Équipe · Tableau). La croix gauche / droite au bord d'un sapin passe aussi au voisin.
- **En haut, 8 pastilles-icônes** (une par branche) avec « 9/16 » et une pastille rouge s'il y a un achat possible ; la branche affichée est entourée en Lanterne.
- **Dans un sapin** : la chaîne de 14 en zigzag sur 7 rangées, du bas vers le haut ; SA en gros nœud sur le côté à mi-hauteur, SB = l'étoile du sommet. Les étages pas encore ouverts sont repliés en un seul cadenas « Niv. 30 » (moins de cases à lire au début).
- **Triangle = « Prochain achat »** : saute au nœud achetable le moins cher. **R3 = vue d'ensemble** : les 8 sapins en petit avec leur pourcentage.
- Branche fermée : sapin gris + cadenas + « Niv. 13 ». Village : sapin enneigé + « Bientôt ».
- Lecture à 2-3 m : 3 sapins × 16 nœuds = 48 nœuds au plus, 56 px au centre, 44 px sur les côtés (référence 720) ; noms seulement dans la fiche de droite.

---

## 3. Chiffres manquants des maquettes

### 3.1 Cadeau du jour (7 jours, maquette a)
- **Revenu de référence (RR)** : moyenne des euros payés par les skieurs **par minute de station ouverte**, sur les **5 dernières minutes** de la dernière session (hors Fête), gardée dans la sauvegarde (même règle que les trouvailles de Steve, GDD §11.3). Montants arrondis à 0,50 € en dessous.

| Jour | Maquette | Valeur |
|---|---|---|
| 1 | « ? € » | **3 min de RR**, au moins **20 €** (tout 1er jour : 20 €, la cagnotte de Steve) |
| 2 | « ×2 argent · ? min » | **Fête de 3 min** |
| 3 | « ? € » | **5 min de RR**, au moins **30 €** |
| 4 | « Vitesse · ? min » | **Vitesse 5 min** |
| 5 | « Déco offerte » | 1 décoration offerte (liste de 5 décors du calendrier ; remboursée 0 €) |
| 6 | « ? € + ×2 » | **5 min de RR**, au moins **30 €**, **+ Fête de 3 min** |
| 7 | « Grand cadeau » | **décoration rare** (exclusive au calendrier) **+ 10 min de RR**, au moins **60 €** |

- **Rythme** : le cadeau suivant est prêt **20 h** après la dernière récupération (on peut jouer chaque soir à la même heure sans dériver) ; le compte à rebours de la maquette affiche ce délai.
- **Jour manqué : rien n'est perdu, rien ne repart à zéro** : on reprend au jour suivant du cycle. La lanterne compte les **jours récupérés** (« Série : 12 jours »), qui ne baisse jamais. Après le jour 7, un nouveau cycle commence avec 5 nouveaux décors (les décors rares ne se répètent qu'après épuisement de la liste).
- **D11** : argent d'un cycle = **23 min de RR** pour 7 jours. Simulé : **9,9 %** des revenus d'une semaine à 30 min par jour (< 18 %). Exemples de J7 : 60 € au 1er cycle, 3 930 € après 25 min de jeu (RR 393 €/min), 68 640,50 € après 10 h.
- Pas d'XP, pas de « passer un jour », pas d'achat (D11, DEC-009).
- **Remplace la récompense de retour** de DEC-029 point 6 (spécification de l'alpha, B2) : DEC-047. Il n'y a pas de récompense de retour en plus du cadeau du jour.

### 3.2 Boosts (maquette c)
| | Fête de la station (×2 argent) | Vitesse |
|---|---|---|
| Effet | les skieurs dépensent **×2** (forfait, location, buvette, petits endroits) ; jamais ×3 ; rien si la station est fermée ou si personne n'encaisse | l'avatar se déplace **×1,5** (à pied, puis à ski) ; aucun effet d'argent (réponse à la question 3 de REFONTE §13) |
| Durée d'un boost | **3 min** (+60 s au plus par l'arbre) | **5 min** (+2 min au plus par l'arbre) |
| Reprendre un boost actif | prolonge ; **reste au plus 9 min** | prolonge ; **reste au plus 15 min** |
| Plafond par jour réel (jour UTC du serveur, §3.8) | **30 min de Fête active** (+10 min au plus par l'arbre) | aucun |
| Stock « Gratuit ×N » | **5** au plus (+2 par l'arbre) ; stock plein : le boost offert est lancé tout de suite (§3.8) | **5** au plus (+2) ; idem |
| Sources | cadeau J2 et J6, 1re et 3e étoile, 1 objectif du journal sur 3, fin de chapitre, compétences Fêtes | cadeau J4, 2e étoile, fin de chapitre, EVE-08 |

Toujours gratuits ; aucune version Robux (D11 maintenue, DEC-041).

### 3.3 Boutons au sol : ordre et prix
L'ordre et les prix sont ceux de l'étude §4.3 a (43 boutons). **Prix qui manquaient** : fanions **2,00 €** · lanterne **2,00 €** · luge en bois **3,00 €** · transat et parasol **10,00 €** (déduits des totaux de l'étude). Chaque bouton est en fait **une pastille du bâtiment** auquel il appartient (§3.4) : après le carnet de Steve, les mêmes achats se font depuis le panneau de sous-améliorations. Le bouton « Embaucher un caissier » = embauche du poste Guichet (30 €) ; « 2e guichet et 2e caissier » = **Renfort 1** (60 €).

**Deux voies, un bouton visible par voie** (contrat du Lead, `PadSpec.lane`) : la voie **Chantier** (`Work`, 33 boutons dans l'ordre) et la voie **Petit plus** (`Small`, 10 décors et vestiges de 2 à 15 €). Un petit plus n'apparaît qu'après le chantier indiqué (« après »), c'est-à-dire au moment où il devenait visible dans la simulation v4. Rester 0,5 s sur le bouton au-delà de 50 €. Total : **1 101,40 €** (somme des 13 tranches de l'étude).

| Voie | Ordre | Identifiant | Bouton | Prix | Effet (Config) |
|---|---|---|---|---|---|
| Chantier | 1 | `OpenSlope` | Rouvrir la piste de Steve | 71,60 € | Build `Slope` |
| | 2 | `OpenTBar` | Remettre le téléski en route (station ouverte) | 100,00 € | Build `TBar` |
| | 3 | `RentalCabin` | Cabane de location de Steve | 8,00 € | Build `Rental` |
| | 4 | `Welcome1` | Venir 1 : affiche | 3,00 € | Step `WelcomeSign` / `Ads` |
| | 5 | `Welcome2` | Venir 2 : panneau sur la route du col | 4,30 € | Step `WelcomeSign` / `Ads` |
| | 6 | `TBar1` | Téléski 1 : perches rapprochées | 5,00 € | Step `TBar` / `Poles` |
| | 7 | `Welcome3` | Venir 3 : radio locale | 6,00 € | Step `WelcomeSign` / `Ads` |
| | 8 | `TBar2` | Téléski 2 : moteur révisé | 7,20 € | Step `TBar` / `Motor` |
| | 9 | `TBar3` | Téléski 3 : câble neuf | 10,50 € | Step `TBar` / `Cable` |
| | 10 | `Welcome4` | Venir 4 : navette du village | 8,60 € | Step `WelcomeSign` / `Transport` |
| | 11 | `TBar4` | Téléski 4 : perches doubles | 15,20 € | Step `TBar` / `Poles` |
| | 12 | `NewSkis` | Skis neufs (location 3,50 €) | 15,00 € | Step `Rental` / `NewSkis` |
| | 13 | `Welcome5` | Venir 5 : forfait famille | 12,20 € | Step `WelcomeSign` / `Partners` |
| | 14 | `TBar5` | Téléski 5 : poulies graissées | 22,10 € | Step `TBar` / `Motor` |
| | 15 | `HireTickets` | Embaucher Léa, caissière du guichet | 30,00 € | Hire `Tickets` |
| | 16 | `CafeCrepes` | Crêpes à la vieille buvette (buvette restaurée) | 25,00 € | Build `Cafe` |
| | 17 | `Welcome6` | Venir 6 : parking | 17,30 € | Step `WelcomeSign` / `Transport` |
| | 18 | `CafeCounter` | Comptoir de la buvette réparé (chocolat 2 €, poste Buvette) | 35,00 € | Step `Cafe` / `ServiceCounter` |
| | 19 | `CashRegister` | Caisse enregistreuse | 15,00 € | Step `Counter` / `Equipment` |
| | 20 | `Welcome7` | Venir 7 : car des écoles | 24,60 € | Step `WelcomeSign` / `Transport` |
| | 21 | `TBar6` | Téléski 6 : départ automatique | 32,00 € | Step `TBar` / `Motor` |
| | 22 | `TBar7` | Téléski 7 : archets biplaces | 46,50 € | Step `TBar` / `Poles` |
| | 23 | `CafeStove` | Poêle de la buvette (niv. 2) | 45,00 € | LevelUp `Cafe` |
| | 24 | `SecondCounter` | 2e guichet et 2e caissier | 60,00 € | Renfort `Tickets` |
| | 25 | `RentalLevel2` | Agrandir la location (niv. 2) | 55,00 € | LevelUp `Rental` |
| | 26 | `Welcome8` | Venir 8 : site de la station | 34,90 € | Step `WelcomeSign` / `Ads` |
| | 27 | `Garage` | Garage de Steve | 50,00 € | Build `Groomer` |
| | 28 | `Welcome9` | Venir 9 : navette de la gare | 49,60 € | Step `WelcomeSign` / `Transport` |
| | 29 | `PayTerminal` | Terminal de paiement | 45,00 € | Step `Counter` / `Equipment` |
| | 30 | `GroomerRestart` | Dameuse remise en route | 50,00 € | Build `GroomerMachine` |
| | 31 | `TBar8` | Téléski 8 : deuxième voie | 67,40 € | Step `TBar` / `Cable` |
| | 32 | `Welcome10` | Venir 10 : partenariat avec les hôtels | 70,40 € | Step `WelcomeSign` / `Partners` |
| | 33 | `Notebook` | Le carnet de plans de Steve | gratuit | Notebook |
| Petit plus | 1 (après `RentalCabin`) | `DecorFir` | Sapin du pied des pistes | 3,00 € | Decor `FirSmall` |
| | 2 (après `TBar1`) | `DecorBench` | Banc | 5,00 € | Decor `Bench` |
| | 3 (après `Welcome3`) | `DecorBunting` | Fanions de la piste | 2,00 € | Decor `Bunting` |
| | 4 (après `Welcome4`) | `DecorLantern` | Lanterne | 2,00 € | Decor `Lamp` |
| | 5 (après `TBar5`) | `DecorSled` | Luge en bois | 3,00 € | Decor `SledWood` |
| | 6 (après `CashRegister`) | `DecorFlagPole` | Mât et drapeau de Steve | 10,00 € | Decor `FlagPole` |
| | 7 (après `CafeStove`) | `DecorDeckchair` | Transat et parasol | 10,00 € | Decor `Deckchair` |
| | 8 (après `Welcome8`) | `OldSign1` | Vieux panneau de Steve n° 1 | 5,00 € | Decor `OldSignGreen` (vestige) |
| | 9 (après `PayTerminal`) | `StationFacade` | Façade de la gare de Steve | 15,00 € | Decor `OldStation` (vestige) |
| | 10 (après `GroomerRestart`) | `OldSign2` | Vieux panneau n° 2 | 5,00 € | Decor `OldSignBlue` (vestige) |

- **Changement par rapport à l'étude** : la crêpe (5:38) **restaure la buvette** (nouvel objet, XP « nouvel objet ») et le comptoir (6:32) est sa **1re pastille** (XP « pastille ») ; l'étude comptait l'inverse. Simulation de l'arbre avant / après : niveaux, ❄ et arbre complet **identiques** (niveau 6 / 13 / 24 / 60 / 168 ; arbre complet à 6 h 48) ; seuls des écarts de quelques secondes changent (plus long écart entre deux niveaux de 0 à 25 min : 3,3 → 3,2 min).
- **Vérification du modèle à deux voies** (fichier de travail hors dépôt, variante de `flow4.py` qui lit la Config, exécutée localement le 2026-12-07, patience de DEC-046) : Léa à **5:10** (5:09 dans l'étude), carnet à **12:42** (12:41), **9 / 19 / 32 / 67** achats à 1 / 5 / 10 / 25 min (9 / 19 / 33 / 67), plus longue attente sans achat abordable **14 s** (32 s), mêmes recettes à 25 min (4 497,84 €), aucun client parti sans payer. Seul changement d'ordre : sapin avant l'affiche (0:22 / 0:26). Joueur lent : Léa 6:01, carnet 13:56 ; sans cadeau du jour 1 : Léa 6:44, carnet 14:03.
- **Après le carnet** : le Réveil est fini ; un petit plus pas encore acheté (joueur qui a sauté un décor) reste à poser depuis le menu de construction au même prix (proposition au Lead et à l'UI/UX).
- **Genres à créer en B2** (Lead, Art) : `Slope` (piste de Steve au tracé conseillé), `Bunting` (fanions), `GroomerMachine` (la dameuse seule, 50 €, le garage `Groomer` passant à 50 € au lieu de 120 € dameuse comprise : GDD §10 à reprendre). Emplacements `spot` : noms proposés, à fixer avec le Lead dans `Config/ValleyTemplate`.

### 3.4 Sous-améliorations (maquette c)
**Règle commune** : un panneau par bâtiment, 3 ou 4 lignes, des pastilles ●○○ ; chaque pastille a un prix fixe ; la barre « Niveau 2 : x / N » compte les pastilles du niveau ; quand elle est pleine, la ligne dorée « Passer au niveau 2 » apparaît. Prix calculés arrondis à 0,10 €. **Démolir rembourse le prix payé** (pastilles comprises) ; l'XP n'est pas rendue mais ne revient pas non plus (record).

| Bâtiment | Ligne (pastilles) | Prix des pastilles | Effet par pastille |
|---|---|---|---|
| **Téléski de Steve** | Perches (3) | 5,00 · 15,20 · 46,50 € (perches rapprochées, doubles, archets biplaces) | capacité +25 % |
| | Moteur (4) | 7,20 · 22,10 · 32,00 · 97,70 € (moteur révisé, poulies, départ automatique, commande électronique) | capacité +25 % |
| | Câble (2) | 10,50 · 67,40 € (câble neuf, deuxième voie) | capacité +25 % |
| | Gare chauffée (3, ★★) | 40 · 60 · 90 € | patience en file +10 s |
| | **Niveau 2 « Téléski rénové »** (12 / 12) | 150 € | satisfaction +1, nouvelle apparence (pas de capacité en plus) |
| **Panneau d'accueil** (« Faire venir du monde », à l'entrée de la vallée) | Publicité (5) | 3,00 · 4,30 · 6,00 · 34,90 · 109 € | +28 % d'arrivées (les 10 premières pastilles des 3 lignes) puis +15 % (les 5 pastilles après le carnet : 109, 169, 262, 406, 630 €) |
| | Transports (5) | 8,60 · 17,30 · 24,60 · 49,60 · 169 € | idem |
| | Partenariats (5) | 12,20 · 70,40 · 262 · 406 · 630 € | idem |
| **Guichet de Steve** | Équipement (2) | caisse enregistreuse 15 € · terminal de paiement 45 € | encaissement des employés +33 % chacun |
| | Confort de la file (3) | 30 · 60 · 90 € (auvent, chaufferette, bancs) | patience au guichet +10 s |
| **Location** | Skis neufs (1) | 15 € | location 3,00 → 3,50 € |
| | **Niveau 2 « Agrandir la location »** | 55 € | location 4,00 € ; ouvre le poste Location (§3.5) |
| | Guichets et matériel (6, niv. 2) | 60 € × 1,4ⁿ : 60 · 84 · 117,60 · 164,60 · 230,50 · 322,70 € | +0,25 € par location |
| **Buvette de Steve** | Crêpes : **restaure la buvette** (bouton `CafeCrepes`, nouvel objet) · Comptoir (1) | 25 € · 35 € (chocolat 2,00 €) | crêpes : part de la buvette 15 points ; comptoir : part 40 points, chocolat 2 €, ouvre le poste Buvette |
| | **Niveau 2 « Poêle »** (barre 1 / 1 : le comptoir) | 45 € | chocolat 2,50 €, part +5 points (simulation v4) |
| | Service et terrasse (8) | 50 € × 1,4ⁿ : 50 · 70 · 98 · 137,20 · 192,10 · 268,90 · 376,50 · 527,10 € | part de la buvette +4 points |
| **Petits endroits** | Luge des enfants · point photo · casiers · vin chaud | 80 · 60 · 40 · 300 € | 1 € (30 %) · 2 € (20 %) · 0,50 € (50 %) · 4 € (25 %) |
| | Améliorations communes (10) | 70 € × 1,4ⁿ | part +3 points |
| **Télésiège de Steve** | Sections (3) | 200 · 400 · 600 € | +5 skieurs/min |
| | Sièges et vitesse (8, quand les 3 sections sont réparées) | 120 € × 1,3ⁿ : 120 · 156 · 202,80 · 263,60 · 342,70 · 445,60 · 579,20 · 753 € | +2 skieurs/min |

Précisions pour le code (Config `Upgrades`, DEC-047) : les effets d'arrivées, de capacité du téléski et d'encaissement sont **multiplicatifs** (× 1,28, × 1,25, × 4/3 par pastille : 1,5 → 1,9 skieur/min ; 7,5 → 10 clients/min) ; patience, skieurs/min, centimes de location et points de part sont **ajoutés**. Identifiants de lignes : `WelcomeSign` : `Ads`, `Transport`, `Partners` · `TBar` : `Poles`, `Motor`, `Cable`, `HeatedStation` · `Counter` : `Equipment`, `QueueComfort` · `Rental` : `NewSkis`, `Gear` · `Cafe` : `ServiceCounter`, `Terrace` · `SmallSpots` : `Sled`, `Photo`, `Lockers`, `MulledWine`, `Common` · `Chair` : `Sections`, `Seats`. Familles de remise : remontées (`TBar`, `Chair`), services (`Rental`, `Cafe`, `SmallSpots`), aucune (`WelcomeSign`, `Counter`).

La location niv. 3 (grand chalet, planche 31, DEC-036) et les remontées de l'alpha sont **à chiffrer avec la simulation de l'alpha**.

### 3.5 Employés (maquette g)
**Modèle** : le **guichet des forfaits** est le seul passage obligatoire (un encaissement = tout ce que paie le client : forfait, location niv. 1, et la buvette en libre-service comme dans l'étude v4). Les postes **Location** et **Buvette** ajoutent une **offre en plus** (argent payé par les clients, D11) : sans employé, rien n'est perdu ; avec un employé, on gagne plus par client. Le joueur peut aussi tenir chaque poste lui-même (Carré : offre acceptée à 100 % quand c'est lui).

| | Guichet des forfaits | Location | Buvette |
|---|---|---|---|
| Ouverture du poste | dès l'ouverture (bouton au sol « Embaucher un caissier ») | location niv. 2 (« Agrandir la location ») | comptoir de la buvette réparé |
| **Embaucher** | **30 €** | **60 €** | **45 €** |
| Travail de base (1 employé) | 1 client / 8 s (**7,5 /min**) | conseille le **pack casque et bâtons (+2,00 €)** à **6 clients/min** au plus ; **50 %** des skieurs qui louent l'acceptent | propose **crêpe ou gaufre (+1,50 €)** à **6 clients/min** au plus ; **50 %** des clients de la buvette acceptent |
| **Rapidité** (5 pastilles) | **+15 %** de clients/min · **80 · 112 · 157 · 220 · 307 €** | +15 % de clients/min · **90 · 126 · 176 · 247 · 346 €** | +15 % · **70 · 98 · 137 · 192 · 269 €** |
| **Amabilité** (5 pastilles) | **patience au guichet +10 s et note de service +1** · **40 · 60 · 90 · 135 · 203 €** | **+4 points** d'acceptation · **50 · 75 · 113 · 169 · 253 €** | **+4 points** d'acceptation · **40 · 60 · 90 · 135 · 203 €** |
| **Renfort** (3 pastilles) | **+1 employé** au poste (le 1er = « 2e guichet et 2e caissier ») · **60 · 150 · 240 €** | +1 employé · **120 · 240 · 400 €** | +1 employé · **100 · 200 · 350 €** |
| Débit (rappel de l'étude) | 7,5 → 10 (caisse) → 20 (Renfort 1) → 26,7 (terminal) → 30,7 (Rapidité 1) /min | — | — |

- **Niveau affiché** de l'employé (« Léa Niv. 2 ») = 1 + (pastilles achetées ÷ 2, arrondi en dessous) ; maximum Niv. 7.
- **Rentabilité simulée** (poste Location / Buvette) : à 10 min, +5,5 / +3,7 €/min (embauche remboursée en 11 / 12 min) ; à 25 min et après, +12 / +9 €/min (5 min). Milieu de partie : dans la cible (10 à 30 min au plus).
- **Métiers « Bientôt »** (moniteur ★★★, pisteur 2e piste, dameur garage) : mêmes trois qualités, prix et effets **à chiffrer avec l'alpha**.
- Pas de salaire au prototype (étude, question 10). Prénom de la caissière : **Léa** partout (DEC-046).

### 3.6 Patience des clients (REFONTE §6 bis et §13 point 1)
| Moment | Règle | Valeur |
|---|---|---|
| **Avant la 1re embauche** | les clients **attendent sans fin** au guichet, rien n'est perdu ; l'anneau de patience reste plein et la bulle passe en « … » quand le joueur est loin ; au-delà de **12** dans la file, les nouveaux attendent au parking (les arrivées se mettent en pause, aucun client perdu) | patience infinie |
| **Après la 1re embauche** | l'anneau se vide ; à zéro, le client repart **sans payer** avec la bulle « Trop d'attente ! » (problème lisible : il faut Rapidité ou Renfort) | **60 s**, +10 s par Amabilité, +40 s au plus par l'arbre ; infinie avec ACC-SB |
| Offre en plus (Location, Buvette) | le client attend l'offre puis repart skier ; il ne perd jamais son achat de base | 15 s |
| Files des remontées | règle actuelle (GDD : l'attente baisse la satisfaction), inchangée | +40 s au plus par l'arbre |
| Guidage | les empreintes ramènent au guichet quand un client attend depuis plus de **10 s** sans personne pour le servir (étude §4.2) | 10 s |

### 3.7 Tableau unique « valeurs pour le code »
Proposition : un module `Config/EconomyProgression` (nom à choisir par le Lead), valeurs en centimes et en secondes.

| Clé proposée | Valeur |
|---|---|
| `Xp.ClientStaff` · `Xp.ClientManual` | 1 · 3 |
| `Xp.Pct.SmallPad` · `Step` · `Build` · `BuildingLevel` · `BeautyPoint` | 0,02 · 0,05 · 0,15 · 0,30 · 0,01 |
| `Xp.Pct.Objective` · `Star` · `Mission` · `Chapter` · `RevenueMilestone` | 0,20 · 0,50 · 0,30 · 0,50 · 0,25 |
| `Xp.RevenueMilestones` | 100, 200, 500 € × 10ᵏ (centimes : 10 000, 20 000, 50 000…) |
| `Xp.MaxCopiesPerType` | 3 |
| `Level.Required(n)` | arrondi à 5 de 36 × n^0,8 + 44 |
| `Points.PerLevel` · `BonusEvery` · `PerChapter` | 1 · 10 · 1 |
| `Tree.OpenLevel` | 3 |
| `Tree.BranchOpenLevel` | Accueil 3 · Remontées 5 · Services 7 · Pistes 10 · Équipe 13 · Fêtes 16 · Réputation 20 · Village : avec le village |
| `Tree.StageLevel` | I : ouverture · II : 10 · III : 30 |
| `Tree.SignatureLevel` A / B | **v2** : Accueil 10/40 · Remontées 14/50 · Services 14/70 · Pistes 16/50 · Équipe 18/60 · Fêtes 22/60 · Réputation 26/70 · Village 50/130 (v1 : 15/60 · 20/70 · 30/90 · 25/80 · 35/100 · 40/110 · 45/120) |
| `Tree.SignatureRules` (v2, nouveau) | réglages des 7 signatures B, §2.3 bis (car 30 skieurs / 480 s ; levier +20 % 60 s, repos 240 s ; serveur 12 ventes/min ; nocturne +20 % ; polyvalence +5 % ; lanternes 4 × 15 s ; ambassadeurs 1 %/point au-dessus de 88, 5 % au plus) |
| `Tree.Cost` | étages 1 ❄ · signatures 2 ❄ · maîtrise 1 ❄ |
| `Tree.Caps` | tableau §2.2 |
| `Tree.RespecFree` · `Tree.RespecCooldownSeconds` | vrai · 72 000 s (20 h réelles, la 1re gratuite tout de suite ; DEC-136) |
| `Daily.Days` | J1 3 min RR (min 2 000) · J2 Fête 180 s · J3 5 min RR (min 3 000) · J4 Vitesse 300 s · J5 décor · J6 5 min RR (min 3 000) + Fête 180 s · J7 décor rare + 10 min RR (min 6 000) |
| `Daily.FirstEverDay1` · `Daily.CooldownHours` · `Daily.ResetOnMiss` · `Daily.RefWindowSeconds` | 2 000 · 20 · faux · 300 |
| `Boost.Party` | ×2 · 180 s · reste max 540 s · 1 800 s par jour réel · stock 5 |
| `Boost.Speed` | ×1,5 · 300 s · reste max 900 s · pas de plafond quotidien · stock 5 |
| `Pads` | tableau §3.3 (43 boutons, 2 voies) ; **reporté dans la Config le 2026-12-07** |
| `Upgrades` | tableau §3.4 ; **reporté dans la Config le 2026-12-07** |
| `Staff.Ticket` | embauche 3 000 · 4 s par client (15 /min depuis le 2026-12-08, test PS5 ; avant 8 s) · Rapidité +25 % (avant +15 %) (8 000 × 1,4ⁿ) · Amabilité +10 s et +1 (4 000 × 1,5ⁿ) · Renfort 6 000 / 15 000 / 24 000 |
| `Staff.Rental` | embauche 6 000 · 6 /min · pack 200 · 50 % · Rapidité 9 000 × 1,4ⁿ · Amabilité +4 pts (5 000 × 1,5ⁿ) · Renfort 12 000 / 24 000 / 40 000 |
| `Staff.Bar` | embauche 4 500 · 6 /min · offre 150 · 50 % · Rapidité 7 000 × 1,4ⁿ · Amabilité +4 pts (4 000 × 1,5ⁿ) · Renfort 10 000 / 20 000 / 35 000 |
| `Patience` | avant 1re embauche : infinie (file visible 12) · après : 60 s · offre en plus : 15 s · guidage vers le guichet : 10 s |

Les prix d'employés sont arrondis à l'euro ; tous les prix calculés à 0,10 €.

---

### 3.8 Règles laissées à l'économie par DEC-047 (tranchées le 2026-12-07)
| Point | Règle | Pourquoi |
|---|---|---|
| **Jour réel** (plafond quotidien de Fête, Fête du samedi EVE-SA, Grande Fête EVE-SB) | **jour UTC du serveur** : `math.floor(os.time() / 86400)`. Le cadeau du jour n'en dépend pas (20 h après la dernière ouverture, §3.1). | le serveur ne connaît pas le fuseau du joueur ; une seule horloge, impossible à tricher ; le changement de jour tombe à 1 h (hiver) ou 2 h (été) en France, la nuit |
| **Rang d'une copie** (règle du record des pastilles et des niveaux) | position de l'objet parmi les objets **encore posés** de son genre, **triés par identifiant croissant** (1 = le plus ancien ; les identifiants ne décroissent jamais) ; rang > 3 : aucune XP de pastille ni de niveau | aucun champ à sauvegarder ; les records ne baissent jamais, donc aucune XP ne peut être créée ; si l'on démolit la 1re copie, la 2e prend le rang 1 et ne repaie qu'au-delà du record : perte bornée, acceptée |
| **Plafonds du Village** | part des boutiques +12 points · marche −15 % · satisfaction +3 · satisfaction pendant une Fête +2 · beauté +10 % (§2.2) | alignés sur les chiffres voisins ; branche verrouillée tant que le village n'existe pas ; à revoir avec sa conception (aucun effet simulé aujourd'hui) |
| **Boost offert quand le stock est plein** | il n'est **jamais perdu en silence** : il est **activé tout de suite** (prolonge le boost en cours), dans la limite du reste maximal (9 min Fête, 15 min Vitesse) et, pour la Fête, du plafond quotidien (30 min + arbre) ; seule la partie au-delà de ces limites est perdue ; toast « Réserve pleine : Fête lancée ! » | aucune récompense perdue sans le savoir (anti-frustration) ; aucun nouveau champ sauvegardé (`partyEndsAt`, `partyUsedToday` suffisent) ; la Fête reste ×2 et bornée (D11) |

Critères d'acceptation ajoutés :
- [ ] Deux joueurs de fuseaux différents voient le plafond quotidien de Fête repartir à zéro au même instant (minuit UTC, horloge serveur).
- [ ] Deux buvettes : démolir la 1re puis acheter des pastilles sur la 2e ne donne de l'XP qu'au-delà du record du rang 1 ; une 4e buvette ne donne aucune XP de pastille.
- [ ] Stock de Fêtes à 5 / 5 : une étoile gagnée lance une Fête de 3 min tout de suite (ou prolonge celle en cours, reste ≤ 9 min) ; plafond quotidien atteint : rien n'est lancé et le toast le dit.

## 4. Simulation (exécutée localement le 2026-12-07)

**Commande** : `py -I -X utf8 tools/validation/skilltree_xp_sim.py` → sortie terminée par « Résultat : TOUS LES CONTRÔLES PASSENT » (21 contrôles de rythme, 6 anti-abus, 1 cadeau du jour).
**Modèle** : de 0 à 25 min, la courbe v4 de l'étude (skieurs servis minute par minute, 67 achats du parcours conseillé). Après 25 min, **hypothèses** (l'économie de l'alpha n'est pas encore re-simulée) en 3 scénarios :

| Scénario | Skieurs servis/min à 1 h · 3 h · 10 h | Pastilles achetées/min à 1 h · 10 h | Servis à la main | Histoire |
|---|---|---|---|---|
| Prudent | 44 · 68 · 110 | 1,2 · 0,6 | 2 % | non |
| **Central** | **52 · 101 · 208** | **1,7 · 1,2** | **5 %** | **oui** |
| Rapide | 62 · 151 · 394 | 2,1 · 1,9 | 10 % | oui |

**Résultats, scénario central**
| Moment | Niveau | ❄ gagnés | Compétences achetées | € des skieurs (cumul) |
|---|---|---|---|---|
| 10 min | 6 | 5 | 5 | 474 € |
| 25 min | 13 | 14 | 14 | 4 530 € |
| 1 h | 24 | 26 | 26 | 26 668 € |
| 3 h | 60 | 67 | 60 | 219 484 € |
| 10 h | 168 | 188 | 112 (arbre complet à **6 h 48**) + 62 maîtrises | 2 167 235 € |

| Période | Écart moyen entre deux niveaux (max) | Écart moyen entre deux achats dans l'arbre (médian · max) |
|---|---|---|
| 0-25 min | 1,9 min (3,3) | **1,4 min** (1,2 · 3,3) |
| 25 min-1 h | 3,3 min (4,2) | **3,0 min** (3,0 · 4,2) |
| 1 h-3 h | 3,4 min (4,9) | **3,6 min** (3,4 · 8,2) |
| 3 h-6 h | 3,8 min (5,6) | **3,7 min** (3,8 · 8,7) |
| 6 h-10 h | 4,0 min (5,8) | **3,6 min** (3,9 · 5,8) |

- **Rythme constant** : après 25 min, l'écart moyen entre achats va de 3,0 à 3,7 min (rapport 1,26 ; contrôle ≤ 2). Les maxima de 8 à 9 min sont des moments où le joueur garde ses ❄ pour une signature.
- **Repères** : 1er niveau à 1:00 ; arbre ouvert au niveau 3 (4:10, 2 ❄ en attente) ; 3 branches à 10:35 ; 1re signature à 1 h 35 ; dernière à 6 h 48.
- **Autres scénarios** : prudent : niveau 6 / 13 / 22 / 46 / 111 aux mêmes moments, un achat toutes les 3,8 à 6,9 min (max 15 min), 109 compétences sur 112 à 10 h ; rapide : 6 / 13 / 26 / 71 / 224, un achat toutes les 2,4 à 2,8 min, arbre complet à 5 h 13 ; central avec le Village ouvert à 30 min : arbre de 128 complet à 7 h 29.
- **Avec les niveaux de signatures v2** (exécuté le 2026-12-09, mêmes contrôles verts) : arbre complet à **6 h 16** (central) et **4 h 54** (rapide) ; niveaux, ❄ et écarts moyens entre achats inchangés (3 h-6 h : médian 2,9 au lieu de 2,8 min). Les chiffres ci-dessus restent ceux de la v1.
- **Variante longue** (étage III à 2 ❄, signatures à 3 ❄, 161 ❄) : arbre complet à 8 h 19 au lieu de 6 h 48, mais un achat toutes les 4,3 à 5,4 min au lieu de 3,0 à 3,7 (question 3).
- **Limites honnêtes** : ce n'est **pas un miroir du serveur** ; après 25 min les débits sont des hypothèses ; le joueur achète toujours la compétence la moins chère et garde ses points pour une signature ; les effets des compétences sur l'économie ne sont pas rejoués (ils sont petits et plafonnés) ; aucun test en jeu. À refaire avec la simulation de l'alpha.

## 4 bis. Simulation de la v2 (exécutée localement le 2026-12-09)

**Commande** : `py -I -X utf8 tools/validation/economy_skilltree_feel_sim.py` → « Résultat : TOUS LES CONTRÔLES PASSENT » (15 contrôles, **exécuté localement le 2026-12-09 après la fusion de la v2**). Lit en lecture seule l'arbre v1 validé **figé** (`tools/validation/economy_skilltree_v1_reference.luau` : la Config étant passée en v2, la relire comme « validé » comparait la v2 à elle-même et donnait de faux échecs, +18,2 % et +12,4 %) et la Config (arbre v2, plafonds, boosts) ; 3 contrôles vérifient que la Config porte bien l'arbre retenu (lot 1) et la v1 ailleurs ; réutilise `skilltree_xp_sim.py` (niveaux, ❄) et `economy_upgrades_sim.py` (pastilles, recette possible = clients servis × dépense). Les niveaux et le rythme des ❄ ne changent pas (§4) : seuls l'ordre des effets, leur force et les signatures changent. Hypothèses des signatures B : bornes hautes (le joueur sonne, tire le levier et ramasse les lanternes à chaque fois). Fête, boosts, remises, patience et note non comptés, comme les autres simulations.

Gain de recette apporté par l'arbre (scénario central ; « concentré » = on finit sa branche, ce que poussent les paliers) :

| | 25 min | 1 h | 2 h | 3 h | 4 h | 6 h | 8 h et après |
|---|---|---|---|---|---|---|---|
| Aujourd'hui en jeu (concentré) | +1 % | +7 % | +12 % | +10 % | +9 % | +20 % | +21 % |
| Validé DEC-046, v1 (concentré) | +1 % | +7 % | +14 % | +13 % | +30 % | +35 % | +37 % |
| **v2 retenue** (concentré) | +4 % | +10 % | +16 % | +22 % | +25 % | +40 % | +44 % |
| **Lancement : lot 1 v2 + lot 2 tel qu'aujourd'hui** (concentré) | +4 % | +10 % | +16 % | +22 % | +24 % | +35 % | +35 % |

**Accélération de la partie par rapport à l'arbre validé** (pire moment entre 10 min et 10 h) : **v2 +7,0 % (réparti, à 4 h) · +8,3 % (concentré, à 3 h)** ; lancement (lot 1) +6,2 % · +8,3 %. **Dans la force A** (« au plus +9 % », DEC-074 point 1). Les signatures B ajoutent **+5,3 %** en fin de partie (nocturnes et ambassadeurs, quand les arrivées limitent) et ne dépassent pas la pointe de 3 h. Contre le jeu actuel, l'écart est de +19,5 % à 8 h, mais il vient surtout du branchement des chiffres « sans effet » prévu depuis DEC-046 (le lot 1 seul : +14 %).

**Grande Fête** (Fête hors modèle) : avec 2 Fêtes par heure et les 4 lanternes à chaque fois, +60 s de Fête par Fête = **+3,3 %** de recette sur l'heure, toujours dans le plafond quotidien (40 min de Fête au plus). Même ajoutée à la fin de partie, l'accélération reste sous +9 % (5,3 + 3,3).

**Quand arrivent les game changers** (heure d'achat) :
| Façon de dépenser | Accueil | Remontées | Pistes | Services | Équipe | Fêtes | Réputation |
|---|---|---|---|---|---|---|---|
| Concentré, v2 | **1 h 52** | 2 h 25 | 3 h 11 | 3 h 37 | 4 h 15 | 5 h 19 | 6 h 16 |
| Concentré, v1 | 2 h 59 | 3 h 37 | 4 h 15 | 4 h 51 | 5 h 30 | 6 h 11 | 6 h 48 |
| Réparti, v2 | 5 h 19 | 5 h 30 | 5 h 50 | 5 h 37 | 6 h 01 | 6 h 11 | 6 h 16 |

- Une joueuse qui se concentre a son **1er game changer vers 1 h 50** (1 h de moins qu'en v1), puis un nouveau toutes les 35 à 60 min environ.
- **Limite assumée** : une joueuse qui répartit ses ❄ n'a pas de signature B avant **5 h 20**, car la signature B reste l'achat final de la branche (DEC-074 point 4). D'où la fiche « Au bout de la branche : … · niv. 40 » dès l'ouverture, pour donner envie de finir une branche. À regarder en Play.
- **Moments forts** (palier ou signature) avant 3 h : 22 sur 61 achats (concentré, écart médian 7,2 min) ; 21 sur 60 (réparti, 4,0 min). 1er palier à 6 min 15 (Navette du ski-club).
- **Contrôles qui passent** : 112 compétences ; chaque signature B a une règle ; tous les plafonds tenus (3 plafonds nouveaux : saisonnier 0,30, pannes −50 %, navette de la Fête +10) ; aucun chiffre argent, XP ou multiplicateur ; Fête ×2, Coup de feu ≤ Fête ; niveaux ronds des signatures B ; pas de Vitesse avant le maillon 10 des Fêtes ; mêmes nombres de compétences que `skilltree_xp_sim.py` (26 / 60 / 112).
- **Limites** : ce n'est pas un miroir du serveur ; avant 12:41 le modèle ne connaît que les pastilles du carnet ; le car de Steve ne compte rien (il regroupe des arrivées) ; la note réelle des stations n'est pas simulée (ambassadeurs comptés au maximum). **Les 10 premières minutes et le ressenti des signatures se vérifient en Play** (porte G2).

## 4 ter. Garde-fou `earnRate` proportionnel au niveau (2026-12-09)
Le seuil fixe de 700 € par fenêtre de 60 s (`Economy.Guards.EarnedPerMinuteWarnCents`, phase 3 : 12 primes + 55 €/min de clients) se déclenche pour un joueur légitime niveau 100 (718 €). Il doit suivre la station. **Formule pour le Lead** (N = niveau du joueur, en euros par fenêtre de 60 s) : **seuil(N) = max(700 €, 1,25 × [R(N) × A × F × Nu × H + 30 × D(N) × A × F] + 580 €)**, avec R(N) = **60 € × N** (recette par minute de référence : enveloppe haute des scénarios prudent, central et rapide de 1 min à 10 h), D(N) = **15 € + 0,20 € × N** (dépense d'un skieur, pour les 30 skieurs du car de Steve), A = **1,45** (arbre retenu complet : +44,1 %), F = **2** (Fête, ou Coup de feu, jamais ×3), Nu = **1,20** (nocturne), H = **1,20** (Heure de pointe), **580 €** = toutes les primes en argent dans la même minute, **marge 1,25**. Max théorique : 35 706 € au niveau 100, 5 561 € au niveau 10. **Conseil** : n'appliquer chaque facteur que s'il est vrai pour ce joueur à cet instant (A = 1 + gains de son arbre ; F = multiplicateur de dépense en cours ; Nu, H et le car seulement si la signature est acquise) : le seuil reste serré pour une petite station (niveau 100 sans Fête ni signature : 8 080 €, 11 455 € avec l'arbre complet) et ne descend jamais sous 700 €. Hors garde (inchangé) : nuits de l'hôtel et primes du Guide. Commande : `py -I -X utf8 tools/validation/economy_earnrate_guard_check.py` → « TOUS LES CONTRÔLES PASSENT » (6 contrôles, **exécuté localement le 2026-12-09**). Remarque : 718 €/min au niveau 100 est 5 fois sous la courbe de la simulation (≈ 3 700 €/min au niveau 92, central) ; si ce joueur n'a pas eu son niveau par une commande de débogage, la recette réelle de fin de partie est à mesurer en Play.
**Facteur A tel que codé (relecture QA m10, 2026-12-09) : confirmé, rien à changer.** Le serveur prend A = 1 + `TreeMaxGain` (0,45) × part des nœuds jouables acquis (`SkillTreeRules.PlayableShare`), et non « 1 + gains de son arbre ». Deux contrôles ajoutés à `economy_earnrate_guard_check.py` : pour 11 façons de dépenser ses ❄ (réparti, concentré, chaque branche en priorité, et un **adversaire glouton** qui achète toujours le nœud qui rapporte le plus), arbre retenu et lot 1, de 10 min à 10 h, avec 112 nœuds jouables (aujourd'hui) et 128 (village ouvert, aucun nœud VIL acquis), **gain réel / A du serveur ≤ 1,102** (pire cas : concentré, 40 min, 18 nœuds sur 128, gain +17,2 % pour A = 1,063), donc sous la marge de 1,25 avec 15 % de réserve ; bout à bout (central, sans Fête ni signature), le seuil reste au moins **1,86 fois** la recette avec l'arbre. La formule exacte (somme des gains de l'arbre du joueur) n'apporterait rien de plus et coûterait un calcul de recette côté garde. Commande : `py -I -X utf8 tools/validation/economy_earnrate_guard_check.py` → « TOUS LES CONTRÔLES PASSENT » (8 contrôles, **exécuté localement le 2026-12-09**).

## 5. Critères d'acceptation (testables)
- [ ] Servir un client au guichet donne **3 XP** au joueur ; un client servi par un employé donne **1 XP** ; une pression sans client ne donne rien (relevé serveur).
- [ ] Construire, démolir puis reconstruire le même objet 10 fois ne donne l'XP « nouvel objet » **qu'une fois** ; la 4e copie d'un même type ne donne pas d'XP de construction.
- [ ] Poser un décor dans un lieu dont la beauté est à 100 ne donne aucune XP.
- [ ] Pendant une Fête, l'XP par client est la même que sans Fête.
- [ ] Chaque source « % » donne `arrondi au-dessus (part × R(niveau actuel))` XP, minimum 1 (test unitaire avec le tableau §1.2).
- [ ] Le passage du niveau n au niveau n + 1 demande exactement `R(n)` XP ; chaque niveau donne 1 ❄, 2 ❄ aux niveaux multiples de 10 ; chaque fin de chapitre donne 1 ❄.
- [ ] Aucune fonction ne convertit XP ou ❄ en euros ou l'inverse ; aucun produit Robux ne touche XP, ❄ ou niveau (revue de code QA).
- [ ] L'arbre s'ouvre au niveau 3 ; chaque branche s'ouvre à son niveau (§2.1) ; un nœud n'est achetable que si le précédent de la chaîne est acquis, le niveau atteint et les ❄ suffisants ; le serveur refuse sinon sans rien changer.
- [ ] Pour chaque chiffre du §2.2, la somme des effets de toutes les compétences acquises ne dépasse jamais le plafond (test unitaire sur l'arbre complet).
- [ ] « Rendre mes ❄ » rend exactement les ❄ dépensés dans les branches (pas la maîtrise) et retire tous les effets.
- [ ] Après déconnexion : XP, niveau, ❄, compétences, maîtrise, records (copies, pastilles, beauté), jours de cadeau récupérés et stock de boosts sont identiques.
- [ ] Parcours conseillé : 1re compétence achetable **avant 6 min** ; **≥ 10 compétences à 25 min** ; ensuite, en moyenne une compétence achetable au moins toutes les **6 min** (relevé chronométré sur 1 h).
- [ ] Cadeau du jour : jour manqué → on reprend au jour suivant, aucun jour coché n'est perdu ; montants = minutes de RR (arrondis à 0,50 € en dessous) avec les planchers du §3.1 ; prochain cadeau 20 h après la récupération.
- [ ] Fête : ×2 sur les dépenses des skieurs seulement, jamais ×3 ; reste au plus 9 min ; 30 min au plus par jour réel. Vitesse : ×1,5, sans effet d'argent.
- [ ] Avant la 1re embauche, aucun client ne quitte la file du guichet ; après, un client parti au bout de 60 s (+ Amabilité, + arbre) n'a rien payé.

## 6. Questions pour le créateur : tranchées le 2026-12-07 (DEC-046), les trois recommandations sont retenues
1. **Patience au guichet** : je propose que les clients **attendent sans fin tant que tu n'as pas d'employé** (aucune punition au début), puis **60 s** ensuite (ils repartent sans payer si la file déborde, ce qui montre qu'il faut améliorer l'équipe). D'accord ? *Recommandé : oui.*
2. **Quand ouvrir l'arbre** : je propose de l'ouvrir **au niveau 3 (≈ 4 min)**, une branche à la fois, pour qu'une compétence s'achète toutes les 1 à 2 min dès le début ; le carnet de Steve (≈ 12 min 40) garde la construction libre. L'autre choix : tout ouvrir au carnet, avec ≈ 7 ❄ à dépenser d'un coup. *Recommandé : niveau 3.*
3. **Longueur de l'arbre** : 128 compétences, une toutes les **3 à 4 min**, arbre fini vers **7 h** de jeu, puis maîtrise (cosmétique) et nouvelles branches aux saisons. Ou plus long (**8 h 20**), mais une compétence toutes les **4 à 5 min**. *Recommandé : la version rapide (DEC-043 : rapide et constant), et on ajoute des compétences à chaque saison.*

## 7. Ce que ça demande aux autres

### 7.1 v2 (DEC-074), lot 1 au lancement : Accueil, Remontées, Services, Pistes
La Config **n'est pas modifiée** par l'économie : les tests fixent les valeurs v1 (`tests/unit/Refonte.spec.luau` l. 316 totaux du §2.2, l. 406 « ACC_SA au niveau 15 », l. 416 « EQU_SB au niveau 100 », l. 435 `NeverLeaves` sur ACC_SB ; `RefonteB2.spec.luau` l. 209 ; `Village.spec.luau` l. 568) et la v2 demande des chiffres et des règles nouveaux dans `Types/Refonte`. Le Lead change donc, en une fois :
1. **Types/Refonte** : `SkillStat` + `CounterHelper`, `LiftRepairSpeed` (et `PartyShuttleExtra` au lot 2) ; `SkillRule` + `ClubShuttle`, `TrainShuttle`, `EmileBus` ; sens nouveau de `RushHour` (levier) ; portée `"Shuttle"` (arrivées livrées par groupes). ACC_SB doit garder `NeverLeaves` en plus du car (une 2e règle, ou `HasRule(…, "NeverLeaves")` vrai avec `EmileBus`).
2. **Config `Tree`** : les 64 entrées des branches ACC, REM, SER, PIS du §2.3 (effets, ordre, paliers) ; `SignatureLevel` v2 (§3.7, tout le tableau d'un coup) ; `Caps` + `CounterHelper = 0.30`, `LiftRepairSpeed = 0.50` ; table nouvelle `SignatureRules` (§2.3 bis) ; retirer l'effet de repli `Arrivals 0.03 "NoDayCycle"` de PIS_SB.
3. **Brancher les chiffres sans effet du lot 1** : `LiftCapacity` sur **toutes** les remontées (télésiège compris), `LiftPatience`, `BarShare`, `BarPrice`, `RentalPrice`, `RentalPackShare`, `SnowWear`, `SlopeNote`, `Satisfaction`, `CounterHelper` (CrewService), `LiftRepairSpeed` (pannes DEC-071).
4. **Règles** : `WeekendBus` (10 skieurs / 10 min), `ClubShuttle` et `TrainShuttle` (arrivées par groupes), `SharedQueues`, `DishOfTheDay`, `ArtificialSnow` (plancher 60 = `GroomedLabel`), et les 4 signatures B du lot 1 : `EmileBus` (+ `NeverLeaves`), `RushHour` (levier, Marcel), `TerraceService` (offres ×2, ventes dans les files), `NightSkiing` (+20 % la nuit ; ne pas brancher l'ancien `NightArrivalFactor` 0,6 de `EconomyAlpha` sur la refonte, sinon la nocturne change de sens).
5. **Objets visibles** du lot 1 : un emplacement fixe par compétence (affiché si acquise), véhicules (minibus, bus jaune, car bleu, car rouge de Steve), personnages (saisonnier, pisteur, photographe, mécaniciens, serveur), levier et gyrophares, lampadaires de piste.
6. **Tests** à mettre à jour (lignes ci-dessus) + tests nouveaux pour les critères du §2.3 bis ; **en même temps**, l'économie met `SIG_A_LEVEL` / `SIG_B_LEVEL` de `tools/validation/skilltree_xp_sim.py` aux valeurs v2 pour que `economy_progression_check.py` (contrôle « niveaux des signatures ») reste vert. **Fait côté économie le 2026-12-09** : le contrôle est vert dès que la Config porte `SignatureLevel` v2 (vérifié sur une copie).

**UI/UX (lot 1)** : fiche avant → après en unités du jeu (le % en petit), « Prochain palier : encore N achats », bannière « Palier ! » et son par branche, vue de 2 s sur l'endroit aux paliers et signatures (passable, réglable dans Paramètres), repère clignotant pour les petits achats, fiche du sommet « Au bout de la branche : <game changer> · niv. N » dès l'ouverture, toast « Game changer disponible ! » ; éléments de jeu des signatures : anneau de recharge de la cloche, état du levier et chrono de l'Heure de pointe, toast « Nocturne ! » ; 64 textes de compétences.
**Art** (lot 1) : minibus, bus jaune, autocar, car rouge de Steve, kiosque, bornes, ardoise, chaudron, canons à neige, table d'orientation, levier rouge, lampadaires de piste ; le reste réutilise les décors existants.

### 7.2 v1 (DEC-046)
- **Lead Luau** : contrats `src/shared/Types` (XP, niveau, ❄, compétences, records), module de Config des valeurs (§3.7), règle du record côté serveur, test unitaire des plafonds, actions d'entrée L2 / R2 et Triangle dans l'arbre.
- **UI/UX** : badge de niveau et barre d'XP, écran des 8 sapins (§2.5), fiche des compétences, son `LevelUp`.
- **Narration** : noms des compétences de Steve à relire.
- **QA** : critères du §5, test des plafonds, essai manette de la navigation entre 8 branches.
