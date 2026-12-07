# Arbre de compétences, XP du joueur et chiffres des maquettes (DEC-045)

Propriétaire : game-economy-designer · Relecteurs : lead-luau-developer (faisabilité, Config), ui-ux (écran de l'arbre) · Dernière mise à jour : 2026-12-07 (2e passage : DEC-047) · Statut : **validé par le créateur le 2026-12-07 (DEC-046)** ; points laissés à l'économie par DEC-047 tranchés au §3.8. Valeurs reportées dans `src/shared/Config/EconomyProgression.luau` (squelette du Lead confirmé, `Pads` et `Upgrades` remplis) ; aucun code de jeu écrit.
Cadre : D1 à D14, DEC-040 à DEC-045 (`docs/Decisions.md`) ; maquettes validées `docs/ui/REFONTE_UI.md` et `docs/ui/maquettes/` ; étude `docs/design/ETUDE_TYCOONS_ROBLOX.md` (ce document **remplace son §4.11** et son calendrier de 5 jours du §4.10 d).
Simulation : `py -I -X utf8 tools/validation/skilltree_xp_sim.py` (ajouter `-v` pour le détail). **Exécutée localement le 2026-12-07 : « TOUS LES CONTRÔLES PASSENT ».**
Contrôle de la Config : `py -I -X utf8 tools/validation/economy_progression_check.py` (relit le fichier Luau et le compare à la simulation et à la timeline v4). **Exécuté localement le 2026-12-07 : « TOUS LES CONTRÔLES PASSENT (39) ».**

---

## 0. En bref

1. **L'XP vient de la station qui tourne** : chaque **client qui paie** donne de l'XP (1 XP, **3 XP si tu encaisses toi-même**), chaque **achat** (bouton, sous-amélioration, bâtiment, embauche), chaque **objectif**, **étoile**, **mission** et **palier de recettes**. Plus de clients = plus d'argent = plus d'XP. L'XP n'est jamais de l'argent (D11), ne s'achète pas en Robux, n'est jamais perdue.
2. **Construire puis démolir ne rapporte rien** : l'XP d'un achat n'est donnée **qu'une fois** (règle du « record »), le décor ne paie qu'en **beauté gagnée**, la Fête ×2 ne double pas l'XP.
3. **Niveaux** : un passage de niveau toutes les **2 min au début, 3 à 4 min ensuite, jusqu'à 10 h** ; **1 point de compétence (❄) par niveau**, +1 tous les 10 niveaux, +1 par chapitre de l'histoire.
4. **Grand arbre : 128 compétences** en 8 branches de 16 (7 jouables + **Village** verrouillée pour plus tard), dont **16 « signatures »** qui changent la façon de jouer. Effets petits, **plafonnés par chiffre**, **aucune compétence ne donne d'argent**. Réattribution gratuite.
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

## 2. Le grand arbre : « Savoir-faire d'Émile »

### 2.1 Forme
- **8 branches de 16 compétences = 128** : 7 jouables (112) + **Village** (16, verrouillée).
- Chaque branche = une **chaîne de 14 compétences** (on les prend dans l'ordre, du bas vers le haut du sapin) en 3 étages, plus **2 signatures** accrochées sur le côté :

| Partie | Compétences | Coût | Condition |
|---|---|---|---|
| Étage I (petites, fréquentes) | 1 à 6 | **1 ❄** | branche ouverte |
| **Signature A** | SA | **2 ❄** | compétence 6 de la branche + niveau propre à la branche (15 à 50) |
| Étage II | 7 à 11 | **1 ❄** | niveau ≥ 10 |
| Étage III | 12 à 14 | **1 ❄** | niveau ≥ 30 |
| **Signature B** (sommet, étoile) | SB | **2 ❄** | compétence 14 + niveau propre à la branche (60 à 130) |

- **Points pour tout l'arbre** : 126 ❄ (7 branches) + 18 ❄ (Village) = **144 ❄**.
- **Ouverture des branches, une à la fois** (on ne montre pas 128 cases à un débutant) :

| Branche (nom court à l'écran) | S'ouvre au niveau | Simulé (central) | Signature A / B au niveau |
|---|---|---|---|
| Accueil et guichet (**Accueil**) | 3 | 4:10 | 15 / 60 |
| Remontées (**Remontées**) | 5 | 8:35 | 20 / 70 |
| Restauration et petits endroits (**Services**) | 7 | 10:35 | 30 / 90 |
| Pistes et neige (**Pistes**) | 10 | 15:00 | 25 / 80 |
| Équipe (**Équipe**) | 13 | 21:50 | 35 / 100 |
| Événements et Fête (**Fêtes**) | 16 | 33:15 | 40 / 110 |
| Réputation et Guide des Neiges (**Réputation**) | 20 | 47:10 | 45 / 120 |
| Village de montagne (**Village**) | quand le village existe (DEC-043) | — | 50 / 130 |

  Vers 10 min, le joueur voit exactement les **3 branches de la maquette** (Accueil, Remontées, Services).
- **Aucune compétence ne débloque un objet à construire** ni ne donne d'argent : elles changent des règles et des chiffres. Le contenu (bâtiments, remontées, métiers) reste débloqué par le jeu (étoiles, objets construits), jamais par l'XP. Ainsi la réattribution ne casse rien.
- **Maîtrise** (quand une branche est complète) : son étoile du sommet devient « Maîtrise » : **1 ❄ = 1 récompense cosmétique** du thème de la branche (couleurs, fanions dorés, enseigne gravée, statue, tenue du personnel…), puis une « étoile de maîtrise » de plus, sans fin. **Aucun effet de simulation.** C'est ce qui garde un achat à faire après des heures.
- **Réattribution : gratuite et sans limite** (bouton « Rendre mes ❄ » dans l'écran, une confirmation). Tous les points reviennent ; la maîtrise n'est pas rendue (cosmétique). Les plafonds rendent le changement de compétences « selon la situation » sans intérêt.

### 2.2 Plafonds par chiffre (toutes compétences comprises)
Effets petits et bornés : chaque chiffre a un plafond que l'arbre entier ne dépasse jamais (vérifié dans les tableaux ci-dessous ; à vérifier aussi par un test unitaire).

| Chiffre | Total de l'arbre | Plafond |
|---|---|---|
| Arrivées de skieurs | +26 % (Accueil 18, Pistes 4, Réputation 4) | **+30 %** |
| Vitesse d'encaissement des employés (guichet) | +34 % (Accueil 16, Équipe 18) | **+35 %** |
| Patience au guichet | +35 s (Accueil 25, Équipe 10) | **+40 s** |
| Capacité des remontées (permanente) | +18 % | **+25 %** ; +20 % temporaire (Heure de pointe) |
| Patience dans les files des remontées | +30 s | **+40 s** |
| Remise sur les sous-améliorations, par famille (remontées · services · qualités d'employés) | −15 % · −15 % · −11 % | **−15 %** par famille ; embauche −10 % |
| Part des clients : buvette · petits endroits · pack de location | +11 · +7 · +3 points | **+12 points** chacun |
| Prix payés par les clients : buvette · location · petits endroits | +5 % · +2 % · +3 % | **+10 %** chacun |
| Usure de la neige | −30 % | **−30 %** |
| Vitesse de la dameuse | +20 % | **+25 %** |
| Note des pistes (critère « pistes ») | +4 | **+5** |
| Satisfaction générale | +6 (Réputation 4, Remontées 1, Équipe 1) | **+6** ; +2 temporaire pendant une Fête |
| Vitesse de montée de la réputation | +20 % | **+20 %** |
| Beauté | +10 % | **+10 %** |
| Durée d'une Fête · durée du boost Vitesse | +60 s · +2 min | **+60 s · +2 min** |
| Stock de boosts · Fêtes gratuites par jour · plafond quotidien de Fête | +2 · +1 · +10 min | **+2 · +1 · +10 min** |
| Village : arrivées du village | +24 % | **+25 %** |
| Village (provisoire, DEC-047) : part des boutiques · marche village → pistes · satisfaction · satisfaction pendant une Fête · beauté | +10 points · −10 % · +1 · +2 · +5 % | **+12 points · −15 % · +3 · +2 · +10 %** (alignés sur les chiffres voisins) |

Aucun chiffre « argent gagné », « XP gagnée » ou « multiplicateur de la Fête » n'existe dans l'arbre (la Fête reste ×2, jamais ×3).

### 2.3 Les branches
Format : n° · nom · effet. Les signatures (★) sont en gras.

**Accueil et guichet** (icône guichet, s'ouvre au niveau 3)
| n° | Compétence | Effet |
|---|---|---|
| ACC-01 | Bouche-à-oreille | +2 % d'arrivées |
| ACC-02 | Accueil chaleureux | patience au guichet +10 s |
| ACC-03 | Navette du ski-club (fiche de la maquette : « Accueil · 3 », condition « Accueil 2 acquis ») | +3 % d'arrivées · **1 ❄** |
| ACC-04 | Monnaie préparée | encaissement des employés du guichet +4 % |
| ACC-05 | Affiches au col | +2 % d'arrivées |
| ACC-06 | Banc de la file | patience au guichet +5 s |
| **ACC-SA ★** | **Car du week-end** (niv. 15) | toutes les 12 min de station ouverte, un car de 8 skieurs arrive d'un coup (toast « Un car arrive ! ») : des vagues à servir |
| ACC-07 | Forfaits à la journée | encaissement +4 % |
| ACC-08 | Panneaux sur la route | +2 % d'arrivées |
| ACC-09 | Thé offert dans la file | patience +10 s |
| ACC-10 | Office du tourisme | +3 % d'arrivées |
| ACC-11 | Deuxième file | encaissement +4 % |
| ACC-12 | Navette de la gare | +3 % d'arrivées |
| ACC-13 | Accueil en plusieurs langues | +3 % d'arrivées |
| ACC-14 | Bornes de forfaits | encaissement +4 % |
| **ACC-SB ★** | **La file d'Émile** (niv. 60) | un client dans la file du guichet **ne repart plus jamais sans payer** |

**Remontées** (icône perche, niveau 5)
| n° | Compétence | Effet |
|---|---|---|
| REM-01 | Perches bien réglées | capacité +2 % |
| REM-02 | Musique au départ | patience en file +10 s |
| REM-03 | Graissage régulier | sous-améliorations des remontées −3 % |
| REM-04 | Pisteur au départ | capacité +3 % |
| REM-05 | Abri de file | patience en file +10 s |
| REM-06 | Câbles contrôlés | capacité +2 % |
| **REM-SA ★** | **Files partagées** (niv. 20) | quand la file d'une remontée est 2 fois plus longue que celle d'une autre remontée du secteur, les skieurs suivants vont vers la moins chargée (panneau au départ) |
| REM-07 | Moteurs révisés | capacité +3 % |
| REM-08 | Plans d'Émile | sous-améliorations des remontées −4 % |
| REM-09 | Gare chauffée d'Émile | patience en file +10 s |
| REM-10 | Sièges rembourrés | satisfaction +1 |
| REM-11 | Commande électronique | capacité +4 % |
| REM-12 | Achats en gros | sous-améliorations des remontées −4 % |
| REM-13 | Équipe de maintenance | capacité +4 % |
| REM-14 | Pièces d'avance | sous-améliorations des remontées −4 % |
| **REM-SB ★** | **Heure de pointe** (niv. 70) | une remontée dont la file dépasse 12 skieurs accélère de +20 % jusqu'à ce que la file retombe à 4 |

**Restauration et petits endroits** (icône tasse, niveau 7)
| n° | Compétence | Effet |
|---|---|---|
| SER-01 | Chocolat bien chaud | part de la buvette +2 points |
| SER-02 | Skis bien fartés | prix de la location +2 % |
| SER-03 | Casiers bien rangés | part des petits endroits +2 points |
| SER-04 | Crêpes au sucre | prix de la buvette +2 % |
| SER-05 | Terrasse au soleil | part de la buvette +2 points |
| SER-06 | Fournisseurs de la vallée | sous-améliorations buvette, location, petits endroits −5 % |
| **SER-SA ★** | **Plat du jour** (niv. 30) | la buvette affiche un plat qui change à chaque session (soupe, gaufre, vin chaud) : part de la buvette +5 points, ardoise visible devant la buvette |
| SER-07 | Photo souvenir | part des petits endroits +2 points |
| SER-08 | Pack casque et bâtons | part du pack de location +3 points |
| SER-09 | Vin chaud maison | prix de la buvette +3 % |
| SER-10 | Banc chauffant | part de la buvette +2 points |
| SER-11 | Remises fournisseurs | sous-améliorations des services −5 % |
| SER-12 | Luge du soir | part des petits endroits +3 points |
| SER-13 | Recettes d'Émile | prix des petits endroits +3 % |
| SER-14 | Achats groupés | sous-améliorations des services −5 % |
| **SER-SB ★** | **Service en terrasse** (niv. 90) | la buvette et les petits endroits servent 2 clients à la fois (débit des comptoirs ×2, employés compris) |

**Pistes et neige** (icône dameuse, niveau 10)
| n° | Compétence | Effet |
|---|---|---|
| PIS-01 | Balisage soigné | note des pistes +1 |
| PIS-02 | Neige tassée | usure de la neige −5 % |
| PIS-03 | Dameuse rodée | dameuse +5 % de vitesse |
| PIS-04 | Pistes damées | +2 % d'arrivées |
| PIS-05 | Filets et matelas | note des pistes +1 |
| PIS-06 | Neige du matin | usure −5 % |
| **PIS-SA ★** | **Neige de culture** (niv. 25) | la neige d'une piste ne descend jamais sous l'état « Bonne » : l'entretien n'est plus jamais urgent |
| PIS-07 | Dameuse chauffée | dameuse +5 % |
| PIS-08 | Pistes élargies | note des pistes +1 |
| PIS-09 | Canons d'appoint | usure −5 % |
| PIS-10 | Panorama noté | +2 % d'arrivées |
| PIS-11 | Bosses sculptées | note des pistes +1 |
| PIS-12 | Dameuse à treuil | dameuse +10 % |
| PIS-13 | Neige d'altitude | usure −10 % |
| PIS-14 | Canons sur les crêtes | usure −5 % |
| **PIS-SB ★** | **Ski de nuit** (niv. 80) | les pistes restent ouvertes la nuit avec les lampadaires allumés : les arrivées de nuit égalent celles du jour. **Dépend du cycle jour-nuit** (backlog) ; sans lui, effet de repli : +3 % d'arrivées (dans le plafond) |


**Équipe** (icône deux silhouettes, niveau 13)
| n° | Compétence | Effet |
|---|---|---|
| EQU-01 | Tablier neuf | vitesse des employés +2 % |
| EQU-02 | Formation express | qualités des employés −3 % |
| EQU-03 | Pause chocolat | vitesse +3 % |
| EQU-04 | Badge du personnel | patience à tous les postes +5 s |
| EQU-05 | Rotation des postes | vitesse +2 % |
| EQU-06 | Uniformes d'Émile | satisfaction +1 |
| **EQU-SA ★** | **Encaisser à deux** (niv. 35) | quand le joueur sert à côté d'un employé, l'employé va +25 % plus vite (hors plafond, seulement pendant que le joueur sert) |
| EQU-07 | Caisse rapide | vitesse +3 % |
| EQU-08 | Recrutement au village | prix d'embauche −10 % |
| EQU-09 | Tutorat | qualités −4 % |
| EQU-10 | Repas du personnel | vitesse +2 % |
| EQU-11 | Esprit d'équipe | patience à tous les postes +5 s |
| EQU-12 | Logement du personnel | vitesse +3 % |
| EQU-13 | Plans de formation | qualités −4 % |
| EQU-14 | Maîtres du métier | vitesse +3 % |
| **EQU-SB ★** | **Polyvalence** (niv. 100) | un employé sans client depuis 10 s va aider le poste le plus chargé de sa zone |

**Événements et Fête** (icône fanion, niveau 16)
| n° | Compétence | Effet |
|---|---|---|
| EVE-01 | Fanions de fête | Fête +15 s |
| EVE-02 | Chaussures légères | boost Vitesse +30 s |
| EVE-03 | Clochettes | Fête +15 s |
| EVE-04 | Annonce au micro | au début de chaque Fête, une navette de 4 skieurs arrive |
| EVE-05 | Lampions | boost Vitesse +30 s |
| EVE-06 | Musique d'ambiance | pendant une Fête, satisfaction +2 |
| **EVE-SA ★** | **Fête du samedi** (niv. 40) | +1 Fête gratuite par jour réel (à la 1re connexion du jour) ; plafond quotidien de Fête +5 min |
| EVE-07 | Feux de Bengale | Fête +15 s |
| EVE-08 | Carnet des fêtes | un objectif sur trois donne en plus un boost Vitesse |
| EVE-09 | Grand bal | Fête +15 s |
| EVE-10 | Calendrier des fêtes | stock de boosts +2 |
| EVE-11 | Moniteurs déguisés | pendant une Fête, patience au guichet +10 s (temporaire, dans le plafond de 40 s) |
| EVE-12 | Feu de camp | boost Vitesse +60 s |
| EVE-13 | Retraite aux flambeaux | une descente aux flambeaux pendant chaque Fête (spectacle, aucun chiffre) |
| EVE-14 | Festival d'hiver | chaque nouvelle étoile donne une Fête gratuite |
| **EVE-SB ★** | **Grande Fête** (niv. 110) | une fois par jour réel, une Fête devient « Grande Fête » : 6 min, feux d'artifice, toujours ×2 ; plafond quotidien +5 min |

**Réputation et Guide des Neiges** (icône étoile, niveau 20)
| n° | Compétence | Effet |
|---|---|---|
| REP-01 | Livre d'or | réputation +4 % plus vite |
| REP-02 | Sourire de Marcel | satisfaction +1 |
| REP-03 | Bulles claires | les bulles des skieurs montrent le problème principal 2 fois plus souvent (lisibilité, aucun chiffre) |
| REP-04 | Toilettes propres | satisfaction +1 |
| REP-05 | Avis des habitués | réputation +4 % |
| REP-06 | Plan des pistes | satisfaction +1 |
| **REP-SA ★** | **Carnet du Guide** (niv. 45) | 10 min avant chaque passage du Guide des Neiges, ses 3 critères s'affichent (préparer sa station). Dépend du Guide des Neiges (alpha) |
| REP-07 | Panneau des records | réputation +4 % |
| REP-08 | Photographe | +2 % d'arrivées |
| REP-09 | Accueil des familles | satisfaction +1 |
| REP-10 | Réponses aux avis | réputation +4 % |
| REP-11 | Station photogénique | beauté +5 % |
| REP-12 | Label « Station familiale » | +2 % d'arrivées |
| REP-13 | Vitrine d'Émile | beauté +5 % |
| REP-14 | Critiques élogieuses | réputation +4 % |
| **REP-SB ★** | **Ambassadeurs** (niv. 120) | chaque nouvelle étoile amène +10 % d'arrivées pendant 10 min (temporaire, hors plafond permanent) |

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
- **Remplace l'étude §4.11** : 24 nœuds payés « aux paliers de skieurs servis » → **128 compétences payées en ❄ gagnés par l'XP** (DEC-045). Les 4 branches de l'étude sont gardées (Remontées, Accueil et guichet, Restauration et petits endroits, Pistes et événements coupée en deux) et leurs effets sont repris dans les étages I et II, avec des valeurs plus petites car plus nombreuses. La règle « réattribution gratuite » et « aucun nœud ne donne d'argent » ne change pas.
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
- **Revenu de référence (RR)** : moyenne des euros payés par les skieurs **par minute de station ouverte**, sur les **5 dernières minutes** de la dernière session (hors Fête), gardée dans la sauvegarde (même règle que les trouvailles d'Émile, GDD §11.3). Montants arrondis à 0,50 € en dessous.

| Jour | Maquette | Valeur |
|---|---|---|
| 1 | « ? € » | **3 min de RR**, au moins **20 €** (tout 1er jour : 20 €, la cagnotte d'Émile) |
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
L'ordre et les prix sont ceux de l'étude §4.3 a (43 boutons). **Prix qui manquaient** : fanions **2,00 €** · lanterne **2,00 €** · luge en bois **3,00 €** · transat et parasol **10,00 €** (déduits des totaux de l'étude). Chaque bouton est en fait **une pastille du bâtiment** auquel il appartient (§3.4) : après le carnet d'Émile, les mêmes achats se font depuis le panneau de sous-améliorations. Le bouton « Embaucher un caissier » = embauche du poste Guichet (30 €) ; « 2e guichet et 2e caissier » = **Renfort 1** (60 €).

**Deux voies, un bouton visible par voie** (contrat du Lead, `PadSpec.lane`) : la voie **Chantier** (`Work`, 33 boutons dans l'ordre) et la voie **Petit plus** (`Small`, 10 décors et vestiges de 2 à 15 €). Un petit plus n'apparaît qu'après le chantier indiqué (« après »), c'est-à-dire au moment où il devenait visible dans la simulation v4. Rester 0,5 s sur le bouton au-delà de 50 €. Total : **1 101,40 €** (somme des 13 tranches de l'étude).

| Voie | Ordre | Identifiant | Bouton | Prix | Effet (Config) |
|---|---|---|---|---|---|
| Chantier | 1 | `OpenSlope` | Rouvrir la piste d'Émile | 71,60 € | Build `Slope` |
| | 2 | `OpenTBar` | Remettre le téléski en route (station ouverte) | 100,00 € | Build `TBar` |
| | 3 | `RentalCabin` | Cabane de location d'Émile | 8,00 € | Build `Rental` |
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
| | 27 | `Garage` | Garage d'Émile | 50,00 € | Build `Groomer` |
| | 28 | `Welcome9` | Venir 9 : navette de la gare | 49,60 € | Step `WelcomeSign` / `Transport` |
| | 29 | `PayTerminal` | Terminal de paiement | 45,00 € | Step `Counter` / `Equipment` |
| | 30 | `GroomerRestart` | Dameuse remise en route | 50,00 € | Build `GroomerMachine` |
| | 31 | `TBar8` | Téléski 8 : deuxième voie | 67,40 € | Step `TBar` / `Cable` |
| | 32 | `Welcome10` | Venir 10 : partenariat avec les hôtels | 70,40 € | Step `WelcomeSign` / `Partners` |
| | 33 | `Notebook` | Le carnet de plans d'Émile | gratuit | Notebook |
| Petit plus | 1 (après `RentalCabin`) | `DecorFir` | Sapin du pied des pistes | 3,00 € | Decor `FirSmall` |
| | 2 (après `TBar1`) | `DecorBench` | Banc | 5,00 € | Decor `Bench` |
| | 3 (après `Welcome3`) | `DecorBunting` | Fanions de la piste | 2,00 € | Decor `Bunting` |
| | 4 (après `Welcome4`) | `DecorLantern` | Lanterne | 2,00 € | Decor `Lamp` |
| | 5 (après `TBar5`) | `DecorSled` | Luge en bois | 3,00 € | Decor `SledWood` |
| | 6 (après `CashRegister`) | `DecorFlagPole` | Mât et drapeau d'Émile | 10,00 € | Decor `FlagPole` |
| | 7 (après `CafeStove`) | `DecorDeckchair` | Transat et parasol | 10,00 € | Decor `Deckchair` |
| | 8 (après `Welcome8`) | `OldSign1` | Vieux panneau d'Émile n° 1 | 5,00 € | Decor `OldSignGreen` (vestige) |
| | 9 (après `PayTerminal`) | `StationFacade` | Façade de la gare d'Émile | 15,00 € | Decor `OldStation` (vestige) |
| | 10 (après `GroomerRestart`) | `OldSign2` | Vieux panneau n° 2 | 5,00 € | Decor `OldSignBlue` (vestige) |

- **Changement par rapport à l'étude** : la crêpe (5:38) **restaure la buvette** (nouvel objet, XP « nouvel objet ») et le comptoir (6:32) est sa **1re pastille** (XP « pastille ») ; l'étude comptait l'inverse. Simulation de l'arbre avant / après : niveaux, ❄ et arbre complet **identiques** (niveau 6 / 13 / 24 / 60 / 168 ; arbre complet à 6 h 48) ; seuls des écarts de quelques secondes changent (plus long écart entre deux niveaux de 0 à 25 min : 3,3 → 3,2 min).
- **Vérification du modèle à deux voies** (fichier de travail hors dépôt, variante de `flow4.py` qui lit la Config, exécutée localement le 2026-12-07, patience de DEC-046) : Léa à **5:10** (5:09 dans l'étude), carnet à **12:42** (12:41), **9 / 19 / 32 / 67** achats à 1 / 5 / 10 / 25 min (9 / 19 / 33 / 67), plus longue attente sans achat abordable **14 s** (32 s), mêmes recettes à 25 min (4 497,84 €), aucun client parti sans payer. Seul changement d'ordre : sapin avant l'affiche (0:22 / 0:26). Joueur lent : Léa 6:01, carnet 13:56 ; sans cadeau du jour 1 : Léa 6:44, carnet 14:03.
- **Après le carnet** : le Réveil est fini ; un petit plus pas encore acheté (joueur qui a sauté un décor) reste à poser depuis le menu de construction au même prix (proposition au Lead et à l'UI/UX).
- **Genres à créer en B2** (Lead, Art) : `Slope` (piste d'Émile au tracé conseillé), `Bunting` (fanions), `GroomerMachine` (la dameuse seule, 50 €, le garage `Groomer` passant à 50 € au lieu de 120 € dameuse comprise : GDD §10 à reprendre). Emplacements `spot` : noms proposés, à fixer avec le Lead dans `Config/ValleyTemplate`.

### 3.4 Sous-améliorations (maquette c)
**Règle commune** : un panneau par bâtiment, 3 ou 4 lignes, des pastilles ●○○ ; chaque pastille a un prix fixe ; la barre « Niveau 2 : x / N » compte les pastilles du niveau ; quand elle est pleine, la ligne dorée « Passer au niveau 2 » apparaît. Prix calculés arrondis à 0,10 €. **Démolir rembourse le prix payé** (pastilles comprises) ; l'XP n'est pas rendue mais ne revient pas non plus (record).

| Bâtiment | Ligne (pastilles) | Prix des pastilles | Effet par pastille |
|---|---|---|---|
| **Téléski d'Émile** | Perches (3) | 5,00 · 15,20 · 46,50 € (perches rapprochées, doubles, archets biplaces) | capacité +25 % |
| | Moteur (4) | 7,20 · 22,10 · 32,00 · 97,70 € (moteur révisé, poulies, départ automatique, commande électronique) | capacité +25 % |
| | Câble (2) | 10,50 · 67,40 € (câble neuf, deuxième voie) | capacité +25 % |
| | Gare chauffée (3, ★★) | 40 · 60 · 90 € | patience en file +10 s |
| | **Niveau 2 « Téléski rénové »** (12 / 12) | 150 € | satisfaction +1, nouvelle apparence (pas de capacité en plus) |
| **Panneau d'accueil** (« Faire venir du monde », à l'entrée de la vallée) | Publicité (5) | 3,00 · 4,30 · 6,00 · 34,90 · 109 € | +28 % d'arrivées (les 10 premières pastilles des 3 lignes) puis +15 % (les 5 pastilles après le carnet : 109, 169, 262, 406, 630 €) |
| | Transports (5) | 8,60 · 17,30 · 24,60 · 49,60 · 169 € | idem |
| | Partenariats (5) | 12,20 · 70,40 · 262 · 406 · 630 € | idem |
| **Guichet d'Émile** | Équipement (2) | caisse enregistreuse 15 € · terminal de paiement 45 € | encaissement des employés +33 % chacun |
| | Confort de la file (3) | 30 · 60 · 90 € (auvent, chaufferette, bancs) | patience au guichet +10 s |
| **Location** | Skis neufs (1) | 15 € | location 3,00 → 3,50 € |
| | **Niveau 2 « Agrandir la location »** | 55 € | location 4,00 € ; ouvre le poste Location (§3.5) |
| | Guichets et matériel (6, niv. 2) | 60 € × 1,4ⁿ : 60 · 84 · 117,60 · 164,60 · 230,50 · 322,70 € | +0,25 € par location |
| **Buvette d'Émile** | Crêpes : **restaure la buvette** (bouton `CafeCrepes`, nouvel objet) · Comptoir (1) | 25 € · 35 € (chocolat 2,00 €) | crêpes : part de la buvette 15 points ; comptoir : part 40 points, chocolat 2 €, ouvre le poste Buvette |
| | **Niveau 2 « Poêle »** (barre 1 / 1 : le comptoir) | 45 € | chocolat 2,50 €, part +5 points (simulation v4) |
| | Service et terrasse (8) | 50 € × 1,4ⁿ : 50 · 70 · 98 · 137,20 · 192,10 · 268,90 · 376,50 · 527,10 € | part de la buvette +4 points |
| **Petits endroits** | Luge des enfants · point photo · casiers · vin chaud | 80 · 60 · 40 · 300 € | 1 € (30 %) · 2 € (20 %) · 0,50 € (50 %) · 4 € (25 %) |
| | Améliorations communes (10) | 70 € × 1,4ⁿ | part +3 points |
| **Télésiège d'Émile** | Sections (3) | 200 · 400 · 600 € | +5 skieurs/min |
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
| `Tree.SignatureLevel` A / B | Accueil 15/60 · Remontées 20/70 · Pistes 25/80 · Services 30/90 · Équipe 35/100 · Fêtes 40/110 · Réputation 45/120 · Village 50/130 |
| `Tree.Cost` | étages 1 ❄ · signatures 2 ❄ · maîtrise 1 ❄ |
| `Tree.Caps` | tableau §2.2 |
| `Tree.RespecFree` | vrai, sans limite |
| `Daily.Days` | J1 3 min RR (min 2 000) · J2 Fête 180 s · J3 5 min RR (min 3 000) · J4 Vitesse 300 s · J5 décor · J6 5 min RR (min 3 000) + Fête 180 s · J7 décor rare + 10 min RR (min 6 000) |
| `Daily.FirstEverDay1` · `Daily.CooldownHours` · `Daily.ResetOnMiss` · `Daily.RefWindowSeconds` | 2 000 · 20 · faux · 300 |
| `Boost.Party` | ×2 · 180 s · reste max 540 s · 1 800 s par jour réel · stock 5 |
| `Boost.Speed` | ×1,5 · 300 s · reste max 900 s · pas de plafond quotidien · stock 5 |
| `Pads` | tableau §3.3 (43 boutons, 2 voies) ; **reporté dans la Config le 2026-12-07** |
| `Upgrades` | tableau §3.4 ; **reporté dans la Config le 2026-12-07** |
| `Staff.Ticket` | embauche 3 000 · 8 s par client · Rapidité +15 % (8 000 × 1,4ⁿ) · Amabilité +10 s et +1 (4 000 × 1,5ⁿ) · Renfort 6 000 / 15 000 / 24 000 |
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
- **Variante longue** (étage III à 2 ❄, signatures à 3 ❄, 161 ❄) : arbre complet à 8 h 19 au lieu de 6 h 48, mais un achat toutes les 4,3 à 5,4 min au lieu de 3,0 à 3,7 (question 3).
- **Limites honnêtes** : ce n'est **pas un miroir du serveur** ; après 25 min les débits sont des hypothèses ; le joueur achète toujours la compétence la moins chère et garde ses points pour une signature ; les effets des compétences sur l'économie ne sont pas rejoués (ils sont petits et plafonnés) ; aucun test en jeu. À refaire avec la simulation de l'alpha.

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
2. **Quand ouvrir l'arbre** : je propose de l'ouvrir **au niveau 3 (≈ 4 min)**, une branche à la fois, pour qu'une compétence s'achète toutes les 1 à 2 min dès le début ; le carnet d'Émile (≈ 12 min 40) garde la construction libre. L'autre choix : tout ouvrir au carnet, avec ≈ 7 ❄ à dépenser d'un coup. *Recommandé : niveau 3.*
3. **Longueur de l'arbre** : 128 compétences, une toutes les **3 à 4 min**, arbre fini vers **7 h** de jeu, puis maîtrise (cosmétique) et nouvelles branches aux saisons. Ou plus long (**8 h 20**), mais une compétence toutes les **4 à 5 min**. *Recommandé : la version rapide (DEC-043 : rapide et constant), et on ajoute des compétences à chaque saison.*

## 7. Ce que ça demande aux autres
- **Lead Luau** : contrats `src/shared/Types` (XP, niveau, ❄, compétences, records), module de Config des valeurs (§3.7), règle du record côté serveur, test unitaire des plafonds, actions d'entrée L2 / R2 et Triangle dans l'arbre.
- **UI/UX** : badge de niveau et barre d'XP, écran des 8 sapins (§2.5), fiche des compétences, son `LevelUp`.
- **Narration** : noms des compétences d'Émile à relire.
- **QA** : critères du §5, test des plafonds, essai manette de la navigation entre 8 branches.
