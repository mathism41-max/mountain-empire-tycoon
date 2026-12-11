# Carte des 6 heures (brouillon pour la revue avec le créateur)

Date : 2026-12-11. Auteur : game-economy-designer.
Statut : **généré**, simulateurs **exécutés localement**. Rien n'a été vu en jeu.
C'est une proposition : **rien n'est changé dans le jeu** (ni Config, ni code).

La carte suit trois joueurs pendant 6 heures de jeu : le **rapide** (pressé), le **moyen** (central) et le **flâneur**.
Pour chaque moment, elle dit ce que fait le joueur, ce qu'il découvre, ce qu'il gagne, et s'il risque de s'ennuyer.

Elle décrit **le jeu tel qu'il est réglé aujourd'hui** : économie actuelle (la courbe B « argent qui accélère » de DEC-093 est décidée mais **éteinte**, `EconomyRenown.Enabled = false`), prix affichés ×100 (DEC-126), petits décors retirés du début, Fête ×2 de 5 min au cadeau du jour 1, quêtes, soirs et boutique du jour **éteints** (`Config/Features.luau`).

---

## 1. Résumé (une page)

### 1.1 Ce que dit la carte

Minutes passées dans chaque couleur (sortie du script joint, règle de couleur au §2) :

| Profil | 0 à 1 h | 1 h à 3 h | 3 h à 6 h |
|---|---|---|---|
| Rapide | vert 60 | vert 105, jaune 15 | vert 45, jaune 60, orange 15, **rouge 60** |
| Moyen | vert 60 | vert 110, jaune 10 | vert 15, jaune 75, **orange 60, rouge 30** |
| Flâneur | vert 59, jaune 1 | vert 95, jaune 25 | vert 30, jaune 75, orange 15, **rouge 60** |

- **Les 3 premières heures tiennent bien.** Le joueur moyen a du neuf presque à chaque minute pendant 1 heure, puis toutes les 5 à 10 minutes jusqu'à 3 heures.
- **Tout se joue après 3 heures.** Le village est fini (vers 2 h 55 pour le moyen), l'hôtel aussi (vers 2 h 40), l'histoire se termine vers 3 h 55 (estimé). Il ne reste que le grand chalet, un bloc toutes les 32 minutes.
- **L'argent grossit peu.** La recette du moyen passe de 89 000 €/min à 1 h à 435 000 €/min à 6 h : ×4,9 en 5 heures.

### 1.2 Les 5 plus gros trous d'ennui

| # | Où | Ce que vit le joueur (chiffres du simulateur) | Propositions peu coûteuses |
|---|---|---|---|
| 1 | **Moyen, 4 h à 6 h** (orange ou rouge de 4 h 15 à 4 h 30, puis de 4 h 45 à 6 h) | Deux attentes de **29 et 32 min** sans rien de neuf (4 h 00 → 4 h 29 → 5 h 01). Achats par heure : 63 entre 3 h et 4 h, **37** entre 4 h et 5 h, **26** entre 5 h et 6 h. Seulement 2 nouveautés entre 4 h et 5 h. | **A.** Avancer l'École niveau 2 du 30 000e au 20 000e client : elle tombe à **4 h 31 et 4 h 51**, en plein trou (aujourd'hui 5 h 42 et 5 h 58). Coût : 1 valeur de Config. **Mais** le garde-fou contre l'emballement échoue de peu (1,163 pour 1,15) : il faut baisser un peu son effet et resimuler (une demi-journée d'économie, estimé). **B.** Allumer les soirs, déjà codés : un soir de 3 min toutes les 20 min, un soir violet 1 fois sur 5,6. Effet sur l'argent : +1,78 %. Coût : bandeau du HUD, relecture QA, 1 Play (DEC-118 le permet s'il reste du temps). |
| 2 | **Flâneur, 4 h à 6 h** (rouge 4 h à 4 h 30, 5 h à 5 h 30, 5 h 45 à 6 h) | Jusqu'à **46 min** sans rien de neuf (4 h 42 → 5 h 28). Un bloc du grand chalet toutes les 46 min. **Une seule** nouveauté entre 5 h et 6 h. Dernier grand moment : 4 h 40. | **A.** Avancer les 3 boutiques du village niveau 2 du 45 000e au 20 000e client : **5 h 25** au lieu de 9 h 39 (moyen : 4 h 16 au lieu de 7 h 04). Coût : 1 valeur de Config. **Mais** le contrôle d'inflation échoue (pic 1,21 pour 1,18 permis) : même travail que 1.A. **B.** Les soirs (1.B) : c'est le profil qui regarde le plus le ciel. |
| 3 | **Rapide, 5 h à 6 h** (rouge toute l'heure) | **12 achats** dans l'heure, jusqu'à **19,9 min sans aucun achat**. Presque tout est fini : chalet complet vers 4 h 55, petites améliorations à 5 h 12. Il gagne 744 000 €/min et n'a plus que les coffres : un coffre de l'aurore coûte 1,6 min de recette. | **A.** Remettre les coffres à leur prix prévu (voir 4.A) : ils redeviennent un but. **B.** Un mot de fin clair (« tu as tout rebâti, la suite arrive ») avec un but de collection. Coût : textes seulement (narrative, ui-ux). Idée nouvelle : boîte à idées (DEC-131), sauf avis contraire du créateur. |
| 4 | **L'argent n'accélère pas** (les 3 profils, surtout après 2 h) | Moyen : 1 M€ gagné à 34:44, 10 M€ à 1 h 57, **100 M€ pas avant 6 h**. Les coffres sont restés au prix du début : l'aurore, prévu à 20 min de recette, en coûte **3,0** quand il arrive (5 h 28) ; le coffre alpin 1,2 au lieu de 2,5. | **A.** Si la courbe B reste éteinte au lancement : prix des coffres au nombre de minutes prévu, à la recette du moment où ils arrivent : alpin **324 000 €** (150 000 aujourd'hui), sommet **1 570 000 €** (450 000), aurore **8 010 000 €** (1 200 000). Le pin ne bouge pas (50 000 €). Coût : 3 valeurs de Config, simulateur des coffres à rejouer. Va dans le sens de DEC-130 (« prix extrêmes »). **B.** Petite fête à 5, 10, 25 et 50 M€ gagnés : pour le moyen à 1 h 21, 1 h 57, 3 h 11 et **4 h 35**. La fête du 1er million existe déjà. Coût : 4 seuils. Idée nouvelle : boîte à idées. |
| 5 | **Les 11 premières minutes : la faim, puis tout d'un coup** (reste vert, mais c'est le creux de la 1re heure) | Moyen : de 3:00 à 8:00, **247 s sur 300 sans rien d'achetable** (44 à 55 s par minute). Puis **9 achats en une minute** (9:16 → 10:16), avec le cadeau, la Fête, le coffre de Marcel à 10:00 et le carnet à 11:01. | **A.** La grande réparation juste après Léa (« P2 » de `DEROULE_15_MIN_2026-12-10.md`) : « L'héritage » finit vers 6:15 au lieu de 8:50, attente la plus longue 14 s dans le modèle (chiffres de ce document, à rejouer). Accord du créateur obligatoire (DEC-124). **B.** Lancer la Fête ×2 à l'achat du carnet plutôt qu'au cadeau : la fin de l'accueil s'étale de 9:16 à 12:38 au lieu de 9:16 à 11:01 (simulateur officiel, sans Fête pendant l'accueil). Coût : 1 réglage côté Lead (estimé). |

Ce que la carte **ne** montre **pas** comme un trou : la 1re heure (5 min au plus sans nouveauté pour le moyen), ni 1 h à 3 h (jaune 10 à 25 min selon le profil).

---

## 2. Comment lire les tableaux

**Colonnes.**
- *Temps* : minute par minute jusqu'à 1 h, puis par 5 min jusqu'à 3 h, puis par 15 min jusqu'à 6 h. C'est du **temps de jeu**, pas l'heure de la montre.
- *Ce que fait le joueur* : ses achats dans la tranche, et ce qu'il vise ensuite.
- *Nouveauté* : ce qu'il découvre. **(e)** veut dire **estimé** : l'heure ne sort pas d'un simulateur (voir §4).
- *Gain* : recette par minute à la fin de la tranche, total gagné depuis le début, niveau. En euros affichés.
- *Risque d'ennui* : la couleur et sa raison.

**Code couleur.** C'est une règle que j'ai fixée (estimée), la même pour les 3 profils. On garde la pire de trois mesures :

| Mesure | VERT | JAUNE | ORANGE | ROUGE |
|---|---|---|---|---|
| Plus longue durée **sans vraie nouveauté** pendant la tranche. Cible T : 3 min avant 15 min de jeu, 6 min jusqu'à 1 h, 8 min jusqu'à 3 h, 10 min ensuite | jusqu'à T | jusqu'à 2 T | jusqu'à 3 T | au-delà |
| **Achats par heure**, après 3 h seulement. Cible : 24 (12 pour le flâneur) | à la cible | sous la cible | sous la moitié | — |
| Plus longue durée **sans aucun achat** qui touche la tranche, après le carnet | — | — | plus de 3 min (6 pour le flâneur) | plus de 5 min (10 pour le flâneur) |

Avant le carnet, une minute entière sans achat et sans rien d'achetable passe en jaune.

Une « vraie nouveauté » est une chose d'un genre nouveau : un bâtiment, une ligne qui s'ouvre, un chapitre, un coffre mis en vente, une branche de l'arbre, une compétence signature, un bloc du grand chalet. Une petite amélioration de plus, une apparence ou une compétence ordinaire ne comptent pas. Les étapes 2 et 3 d'un bâtiment du village et les lotissements 2 à 6 non plus.

Les cibles viennent de `ARGENT_QUI_ACCELERE.md` §4 (une étape toutes les 6 à 12 min, 24 achats par heure) ; les 3 min du début sont mon choix.

---

## 3. Les tableaux

### Rapide (joueur pressé)

| Temps | Ce que fait le joueur | Nouveauté | Gain (recette · total · niveau) | Risque d'ennui |
|---|---|---|---|---|
| 0:00 | achète : piste, téléski, location, Venir 1, Venir 2 ; 4 clients servis | la piste de Steve se réveille (offerte); le téléski repart (offert), 4 clients arrivent; cabane de location, mission 1.1 et 1re trouvaille de Steve; clé de Steve sur le chemin, 3 secrets à inspecter (e); 1er client encaissé à la main; panneau d'accueil « Venir » 1 | 2,0 k€/min · 3,0 k€ gagnés · niv. 2 | **VERT** : du neuf |
| 1:00 | achète : Venir 3, Léa ; 6 clients servis | Léa embauchée au guichet | 3,6 k€/min · 7,1 k€ gagnés · niv. 2 | **VERT** : du neuf |
| 2:00 | achète : apparence du guichet ; 4 clients servis | 1re amélioration d'apparence (guichet) | 2,6 k€/min · 9,7 k€ gagnés · niv. 2 | **VERT** : du neuf |
| 3:00 | achète : Venir 4, téléski 1, téléski 2, téléski 3 ; 5 clients servis | carte de quête « Réparer le téléski de Steve »; niveau 3 : l'arbre s'ouvre (branche Accueil) | 3,4 k€/min · 13 k€ gagnés · niv. 3 | **VERT** : du neuf |
| 4:00 | achète : Venir 5, téléski 4, téléski 5, Venir 6 ; 6 clients servis | 1re étoile, prime de 4 000 € | 3,9 k€/min · 19 k€ gagnés · niv. 4 | **VERT** : du neuf |
| 5:00 | achète : Venir 7, Venir 8 ; 8 clients servis | — | 5,2 k€/min · 24 k€ gagnés · niv. 4 | **VERT** : du neuf il y a moins de 2 min |
| 6:00 | achète : pylône, câble ; 12 clients servis | grande réparation 1/3 : pylône neuf; grande réparation 2/3 : câble neuf | 7,8 k€/min · 32 k€ gagnés · niv. 4 | **VERT** : du neuf |
| 7:00 | achète : gare ; passe la cinématique, ouvre le cadeau ; 11 clients servis | grande réparation 3/3 : gare, maintien de R2, cinématique « L'héritage » | 7,0 k€/min · 40 k€ gagnés · niv. 4 | **VERT** : du neuf |
| 8:00 | achète : buvette, caisse, comptoir, skis neufs, poêle, 2e guichet ; passe la cinématique, ouvre le cadeau ; 11 clients servis | cadeau du jour 1 : 2 000 € et Fête ×2 de 5 min; buvette de Steve; niveau 5 : branche Remontées; comptoir de la buvette, page « Le flocon »; 2e guichet | 16 k€/min · 60 k€ gagnés · niv. 6 | **VERT** : du neuf ; beaucoup de choses à la fois |
| 9:00 | achète : location niv. 2, garage, Venir 9, terminal ; 12 clients servis | location niveau 2; garage | 20 k€/min · 78 k€ gagnés · niv. 6 | **VERT** : du neuf |
| 10:00 | achète : dameuse, Venir 10, carnet | coffre de bienvenue de Marcel (Épique ou mieux), ouvert dans l'arène de glace (e); la dameuse de Steve redémarre; carnet de Steve : menu Construire, chapitre 2, télésiège à poser | 16 k€/min · 100 k€ gagnés · niv. 8 | **VERT** : du neuf |
| 11:00 | 1 plaque ; 2 apparences ; 1 compétence ; vise « télésiège de Steve » (dans 2 min) | télésiège de Steve, section 1 | 21 k€/min · 118 k€ gagnés · niv. 9 | **VERT** : du neuf |
| 12:00 | 2 apparences ; 2 compétences | enfant au forfait (1re fois possible dès 10 min, si le joueur est à l'arrêt) (e); niveau 10 : branche Pistes; chamois sur la crête (dès que le joueur monte) (e) | 23 k€/min · 140 k€ gagnés · niv. 10 | **VERT** : du neuf |
| 13:00 | 1 plaque ; 1 petite amélioration ; 3 apparences | 2e étoile (borne basse du vieux modèle) (e); télésiège de Steve, section 2 | 25 k€/min · 164 k€ gagnés · niv. 10 | **VERT** : du neuf |
| 14:00 | 2 plaques ; 4 petites améliorations ; 1 apparence | petit endroit : casiers à skis; serveur de la buvette embauché | 27 k€/min · 189 k€ gagnés · niv. 10 | **VERT** : du neuf |
| 15:00 | 1 plaque ; 3 petites améliorations ; 1 apparence ; 1 compétence | 1re nuit au plus tard (cycle 15 min de jour, 5 de nuit, horloge du serveur) (e); petit endroit : coin photo | 33 k€/min · 218 k€ gagnés · niv. 11 | **VERT** : du neuf |
| 16:00 | 1 plaque ; 4 petites améliorations ; 1 apparence ; 1 compétence | loueur embauché; 3e étoile (e) | 34 k€/min · 251 k€ gagnés · niv. 12 | **VERT** : du neuf |
| 17:00 | 1 plaque ; 3 petites améliorations ; 1 apparence ; vise « télésiège de Steve » (dans 6 min) | petit endroit : piste de luge | 36 k€/min · 286 k€ gagnés · niv. 12 | **VERT** : du neuf |
| 18:00 | 4 petites améliorations ; 1 apparence ; vise « télésiège de Steve » (dans 5 min) | — | 37 k€/min · 323 k€ gagnés · niv. 12 | **VERT** : du neuf il y a moins de 1 min |
| 19:00 | 3 petites améliorations ; 1 apparence ; 1 compétence ; vise « télésiège de Steve » (dans 4 min) | niveau 13 : branche Équipe; 4e étoile (e) | 38 k€/min · 360 k€ gagnés · niv. 13 | **VERT** : du neuf |
| 20:00 | 4 petites améliorations ; 1 apparence ; vise « télésiège de Steve » (dans 3 min) | — | 38 k€/min · 398 k€ gagnés · niv. 13 | **VERT** : du neuf il y a moins de 1 min |
| 21:00 | 3 petites améliorations ; vise « télésiège de Steve » (dans 2 min) | navette « waouh » : 20 clients d'un coup, rafale de caisse, musique (e) | 39 k€/min · 437 k€ gagnés · niv. 13 | **VERT** : du neuf |
| 22:00 | 2 petites améliorations ; 1 apparence ; vise « télésiège de Steve » (dans 1 min) | — | 40 k€/min · 476 k€ gagnés · niv. 13 | **VERT** : du neuf il y a moins de 2 min |
| 23:00 | 1 apparence ; 1 compétence | — | 42 k€/min · 517 k€ gagnés · niv. 14 | **VERT** : du neuf il y a moins de 3 min |
| 24:00 | 1 plaque ; 2 petites améliorations ; vise « guichet niveau 2 » (dans 5 min) | télésiège de Steve, section 3 : haut de la ligne, sentier du sommet, chapitre 3; 5e étoile, la dernière (e) | 43 k€/min · 559 k€ gagnés · niv. 14 | **VERT** : du neuf |
| 25:00 | 3 petites améliorations ; vise « guichet niveau 2 » (dans 4 min) | — | 45 k€/min · 603 k€ gagnés · niv. 14 | **VERT** : du neuf il y a moins de 2 min |
| 26:00 | 3 petites améliorations ; vise « guichet niveau 2 » (dans 3 min) | — | 47 k€/min · 649 k€ gagnés · niv. 14 | **VERT** : du neuf il y a moins de 3 min |
| 27:00 | 3 petites améliorations ; 1 apparence ; 1 compétence ; vise « guichet niveau 2 » (dans 2 min) | site secret du sommet découvert : chantier du grand chalet | 49 k€/min · 697 k€ gagnés · niv. 15 | **VERT** : du neuf |
| 28:00 | 2 petites améliorations | — | 50 k€/min · 747 k€ gagnés · niv. 15 | **VERT** : du neuf il y a moins de 1 min |
| 29:00 | 2 petites améliorations ; 1 apparence ; 1 compétence | guichet niveau 2; niveau 16 : branche Fêtes | 52 k€/min · 798 k€ gagnés · niv. 16 | **VERT** : du neuf |
| 30:00 | 2 petites améliorations ; vise « village : porte du village » (dans 7 min) | téléski niveau 2 | 54 k€/min · 851 k€ gagnés · niv. 16 | **VERT** : du neuf |
| 31:00 | 2 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 6 min) | — | 56 k€/min · 906 k€ gagnés · niv. 16 | **VERT** : du neuf il y a moins de 1 min |
| 32:00 | 2 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 5 min) | — | 57 k€/min · 963 k€ gagnés · niv. 16 | **VERT** : du neuf il y a moins de 2 min |
| 33:00 | 2 petites améliorations ; 1 compétence ; vise « village : porte du village » (dans 4 min) | 1re note du Guide des Neiges, chapitre 4 (e); 1er million d'euros gagné : petite fête | 59 k€/min · 1,02 M€ gagnés · niv. 17 | **VERT** : du neuf |
| 34:00 | 2 petites améliorations ; 1 apparence ; 1 compétence ; vise « village : porte du village » (dans 3 min) | — | 61 k€/min · 1,08 M€ gagnés · niv. 18 | **VERT** : du neuf il y a moins de 1 min |
| 35:00 | 2 petites améliorations ; vise « village : porte du village » (dans 2 min) | — | 63 k€/min · 1,14 M€ gagnés · niv. 18 | **VERT** : du neuf il y a moins de 2 min |
| 36:00 | 2 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 1 min) | — | 65 k€/min · 1,21 M€ gagnés · niv. 18 | **VERT** : du neuf il y a moins de 3 min |
| 37:00 | 1 achat au village ; 1 petite amélioration ; 1 apparence ; 1 compétence | village de montagne débloqué (1 000e client) ; coffre en pin en vente | 67 k€/min · 1,27 M€ gagnés · niv. 19 | **VERT** : du neuf |
| 38:00 | 1 achat au village ; 1 petite amélioration ; vise « village : gare » (dans 1 min) | village : porte du village | 68 k€/min · 1,34 M€ gagnés · niv. 19 | **VERT** : du neuf |
| 39:00 | 1 petite amélioration ; 1 apparence | — | 70 k€/min · 1,41 M€ gagnés · niv. 19 | **VERT** : du neuf il y a moins de 2 min |
| 40:00 | 1 achat au village ; 1 petite amélioration ; vise « village : boutique (souvenirs) » (dans 1 min) | village : gare : quai et abri | 72 k€/min · 1,48 M€ gagnés · niv. 19 | **VERT** : du neuf |
| 41:00 | 1 petite amélioration ; 2 compétences | niveau 20 : branche Réputation | 74 k€/min · 1,55 M€ gagnés · niv. 20 | **VERT** : du neuf |
| 42:00 | 1 achat au village ; 1 petite amélioration ; 1 apparence | village : boutique (souvenirs) | 76 k€/min · 1,63 M€ gagnés · niv. 20 | **VERT** : du neuf |
| 43:00 | 1 bloc du grand chalet ; 1 petite amélioration ; vise « village : chalet d'hôtes 1 » (dans 1 min) | grand chalet : fondations en pierre | 77 k€/min · 1,70 M€ gagnés · niv. 20 | **VERT** : du neuf |
| 44:00 | 1 petite amélioration ; 1 apparence ; 1 compétence | — | 79 k€/min · 1,78 M€ gagnés · niv. 21 | **VERT** : du neuf il y a moins de 1 min |
| 45:00 | 1 achat au village ; 1 petite amélioration ; vise « village : café du village » (dans 2 min) | village : chalet d'hôtes 1 | 81 k€/min · 1,86 M€ gagnés · niv. 21 | **VERT** : du neuf |
| 46:00 | 1 petite amélioration ; 1 compétence ; vise « village : café du village » (dans 1 min) | — | 83 k€/min · 1,95 M€ gagnés · niv. 22 | **VERT** : du neuf il y a moins de 2 min |
| 47:00 | 1 petite amélioration ; 1 apparence ; 1 compétence | — | 85 k€/min · 2,03 M€ gagnés · niv. 23 | **VERT** : du neuf il y a moins de 3 min |
| 48:00 | 1 achat au village ; 1 petite amélioration ; vise « village : poste de secours » (dans 2 min) | village : café du village | 87 k€/min · 2,12 M€ gagnés · niv. 23 | **VERT** : du neuf |
| 49:00 | vise « village : poste de secours » (dans 1 min) | — | 89 k€/min · 2,20 M€ gagnés · niv. 23 | **VERT** : du neuf il y a moins de 2 min |
| 50:00 | encaisse, se promène | — | 90 k€/min · 2,29 M€ gagnés · niv. 23 | **VERT** : du neuf il y a moins de 3 min |
| 51:00 | 1 achat au village ; 1 petite amélioration ; 1 apparence ; 1 compétence ; vise « village : fontaine gelée » (dans 3 min) | village : poste de secours; 2 flocons au Guide des Neiges (e) | 92 k€/min · 2,38 M€ gagnés · niv. 24 | **VERT** : du neuf |
| 52:00 | vise « village : fontaine gelée » (dans 2 min) | — | 94 k€/min · 2,48 M€ gagnés · niv. 24 | **VERT** : du neuf il y a moins de 2 min |
| 53:00 | encaisse, se promène | — | 96 k€/min · 2,57 M€ gagnés · niv. 24 | **VERT** : du neuf il y a moins de 2 min |
| 54:00 | 1 achat au village ; 1 petite amélioration ; 1 compétence | village : fontaine gelée | 98 k€/min · 2,67 M€ gagnés · niv. 25 | **VERT** : du neuf |
| 55:00 | 1 étape de bâtiment ; 1 apparence ; vise « village : patinoire » (dans 7 min) | École : terrain des débutants et tapis | 100 k€/min · 2,77 M€ gagnés · niv. 25 | **VERT** : du neuf |
| 56:00 | 1 petite amélioration ; vise « village : patinoire » (dans 6 min) | — | 102 k€/min · 2,87 M€ gagnés · niv. 25 | **VERT** : du neuf il y a moins de 1 min |
| 57:00 | 1 compétence ; vise « village : patinoire » (dans 5 min) | — | 104 k€/min · 2,97 M€ gagnés · niv. 26 | **VERT** : du neuf il y a moins de 2 min |
| 58:00 | 1 achat au village ; 1 compétence ; vise « village : patinoire » (dans 4 min) | — | 105 k€/min · 3,08 M€ gagnés · niv. 27 | **VERT** : du neuf il y a moins de 3 min |
| 59:00 | 1 petite amélioration ; 1 apparence ; vise « village : patinoire » (dans 3 min) | — | 107 k€/min · 3,18 M€ gagnés · niv. 27 | **VERT** : du neuf il y a moins de 4 min |
| **1 h à 3 h, par 5 min** | | | | |
| 1 h 00 – 1 h 05 | 1 achat au village ; 2 petites améliorations ; 1 apparence ; 2 compétences ; vise « École : chalet de l'école » (dans 2 min) | village : patinoire : glace et bordures | 117 k€/min · 3,74 M€ gagnés · niv. 29 | **VERT** : du neuf |
| 1 h 05 – 1 h 10 | 1 étape de bâtiment ; 1 achat au village ; 2 petites améliorations ; 1 apparence ; 2 compétences ; vise « grand chalet : plancher et charpente » (dans 3 min) | École : chalet de l'école | 126 k€/min · 4,35 M€ gagnés · niv. 30 | **VERT** : du neuf |
| 1 h 10 – 1 h 15 | 1 bloc du grand chalet ; 1 achat au village ; 2 petites améliorations ; 1 apparence ; 3 compétences | grand chalet : plancher et charpente | 136 k€/min · 5,01 M€ gagnés · niv. 33 | **VERT** : du neuf |
| 1 h 15 – 1 h 20 | 1 plaque ; 1 achat au village ; 2 petites améliorations | village : grand sapin illuminé; petit endroit : stand de vin chaud; 3 flocons (e) | 146 k€/min · 5,71 M€ gagnés · niv. 34 | **VERT** : du neuf |
| 1 h 20 – 1 h 25 | 2 étapes de bâtiment ; 1 achat au village ; 2 petites améliorations ; 1 apparence ; 2 compétences ; vise « Bar d'altitude : chalet » (dans 5 min) | École : enseigne, moniteurs, 1er cours; signature de la branche Accueil; village : restaurant : salle et cuisine; coffre alpin en vente (4 000e client); Bar d'altitude : terrasse et comptoir | 156 k€/min · 6,47 M€ gagnés · niv. 36 | **VERT** : du neuf |
| 1 h 25 – 1 h 30 | 1 étape de bâtiment ; 1 achat au village ; 5 petites améliorations ; 1 compétence ; vise « Cabane : plateforme et échelle » (dans 6 min) | signature de la branche Remontées; Bar d'altitude : chalet, poêle, ouverture | 165 k€/min · 7,27 M€ gagnés · niv. 38 | **VERT** : du neuf |
| 1 h 30 – 1 h 35 | 1 achat au village ; 5 petites améliorations ; 2 compétences | signature de la branche Pistes | 175 k€/min · 8,12 M€ gagnés · niv. 40 | **VERT** : du neuf |
| 1 h 35 – 1 h 40 | 1 bloc du grand chalet ; 1 étape de bâtiment ; 1 achat au village ; 4 petites améliorations ; 1 compétence ; vise « village : kiosque à musique » (dans 3 min) | Cabane : plateforme et échelle; village : auberge : rez et premières chambres; grand chalet : murs du rez-de-chaussée et entrée | 185 k€/min · 9,02 M€ gagnés · niv. 42 | **VERT** : du neuf |
| 1 h 40 – 1 h 45 | 1 étape de bâtiment ; 1 achat au village ; 6 petites améliorations ; 1 compétence ; vise « Hôtel : fondations et rez » (dans 9 min) | signature de la branche Restauration; village : kiosque à musique; Cabane : cabane, toit et lanterne; chapitre 5 (e) | 195 k€/min · 9,97 M€ gagnés · niv. 43 | **VERT** : du neuf |
| 1 h 45 – 1 h 50 | 1 achat au village ; 4 petites améliorations ; 2 compétences ; vise « Hôtel : fondations et rez » (dans 4 min) | 4 flocons (e); signature de la branche Équipe | 205 k€/min · 10,97 M€ gagnés · niv. 46 | **VERT** : du neuf |
| 1 h 50 – 1 h 55 | 1 étape de bâtiment ; 1 achat au village ; 4 petites améliorations ; 1 compétence ; vise « grand chalet : terrasse et belvédère » (dans 9 min) | Hôtel : fondations et rez | 215 k€/min · 12,03 M€ gagnés · niv. 47 | **VERT** : du neuf |
| 1 h 55 – 2 h 00 | 1 achat au village ; 4 petites améliorations ; 1 compétence ; vise « grand chalet : terrasse et belvédère » (dans 4 min) | signature de la branche Fêtes | 225 k€/min · 13,13 M€ gagnés · niv. 49 | **VERT** : du neuf |
| 2 h 00 – 2 h 05 | 1 bloc du grand chalet ; 4 petites améliorations ; 2 compétences | signature de la branche Réputation; grand chalet : terrasse et belvédère | 236 k€/min · 14,28 M€ gagnés · niv. 51 | **VERT** : du neuf |
| 2 h 05 – 2 h 10 | 1 étape de bâtiment ; 1 achat au village ; 3 petites améliorations ; 2 compétences ; vise « village : éclairage de la grand-rue » (dans 2 min) | Hôtel : étages et balcons | 246 k€/min · 15,48 M€ gagnés · niv. 53 | **VERT** : du neuf |
| 2 h 10 – 2 h 15 | 1 achat au village ; 4 petites améliorations ; 3 compétences ; vise « village : village d'igloos » (dans 3 min) | village : éclairage de la grand-rue | 256 k€/min · 16,74 M€ gagnés · niv. 55 | **VERT** : du neuf |
| 2 h 15 – 2 h 20 | 1 étape de bâtiment ; 1 achat au village ; 4 petites améliorations ; 2 compétences ; vise « grand chalet : étages et balcons » (dans 10 min) | village : village d'igloos : 3 igloos; Hôtel : toit, enseigne, 1re nuit; chapitre 6 ; coffre du sommet en vente (e) | 266 k€/min · 18,04 M€ gagnés · niv. 57 | **VERT** : du neuf |
| 2 h 20 – 2 h 25 | 1 achat au village ; 7 petites améliorations ; 2 compétences ; vise « grand chalet : étages et balcons » (dans 5 min) | — | 277 k€/min · 19,40 M€ gagnés · niv. 59 | **VERT** : du neuf il y a moins de 6 min |
| 2 h 25 – 2 h 30 | 1 bloc du grand chalet ; 6 petites améliorations ; 3 compétences | grand chalet : étages et balcons | 287 k€/min · 20,81 M€ gagnés · niv. 61 | **JAUNE** : 10 min sans rien de neuf |
| 2 h 30 – 2 h 35 | 1 achat au village ; 9 petites améliorations ; 2 compétences ; vise « lotissement 1 : 6 maisons sortent de la neige » (dans 5 min) | village : auberge : toit, enseigne et lumières (village complet); chapitre 7 (Lina, la nuit) (e) | 297 k€/min · 22,27 M€ gagnés · niv. 63 | **VERT** : du neuf |
| 2 h 35 – 2 h 40 | 9 petites améliorations ; 2 compétences | — | 308 k€/min · 23,78 M€ gagnés · niv. 65 | **VERT** : du neuf il y a moins de 6 min |
| 2 h 40 – 2 h 45 | 1 lotissement ; 7 petites améliorations ; 2 compétences ; vise « grand chalet : toit enneigé » (dans 10 min) | lotissement 1 : 6 maisons sortent de la neige; 5 flocons, le maximum (e) | 318 k€/min · 25,35 M€ gagnés · niv. 67 | **VERT** : du neuf |
| 2 h 45 – 2 h 50 | 7 petites améliorations ; 2 compétences ; vise « grand chalet : toit enneigé » (dans 5 min) | — | 329 k€/min · 26,96 M€ gagnés · niv. 69 | **VERT** : du neuf il y a moins de 6 min |
| 2 h 50 – 2 h 55 | 1 lotissement ; 7 petites améliorations ; 2 compétences | — | 339 k€/min · 28,63 M€ gagnés · niv. 70 | **JAUNE** : 12 min sans rien de neuf |
| 2 h 55 – 3 h 00 | 1 bloc du grand chalet ; 6 petites améliorations ; 2 compétences | grand chalet : toit enneigé | 350 k€/min · 30,35 M€ gagnés · niv. 72 | **JAUNE** : 12 min sans rien de neuf |
| **3 h à 6 h, par 15 min** | | | | |
| 3 h 00 – 3 h 15 | 1 achat au village ; 1 lotissement ; 15 petites améliorations ; 5 compétences ; vise « grand chalet : bain nordique » (dans 5 min) | village : 1er commerce qui monte de niveau (Cafe2) | 381 k€/min · 35,84 M€ gagnés · niv. 77 | **JAUNE** : 15 min sans rien de neuf |
| 3 h 15 – 3 h 30 | 1 bloc du grand chalet ; 1 lotissement ; 14 petites améliorations ; 7 compétences ; vise « grand chalet : deux cheminées de pierre » (dans 14 min) | grand chalet : bain nordique; guichet niveau 3; téléski niveau 3 | 413 k€/min · 41,80 M€ gagnés · niv. 83 | **JAUNE** : 20 min sans rien de neuf |
| 3 h 30 – 3 h 45 | 1 bloc du grand chalet ; 12 petites améliorations ; 5 compétences ; vise « grand chalet : salon (intérieur du rez) » (dans 23 min) | fin du chapitre 7 : fin de l'histoire de la V1 (e); grand chalet : deux cheminées de pierre | 446 k€/min · 48,24 M€ gagnés · niv. 88 | **JAUNE** : 12 min sans rien de neuf |
| 3 h 45 – 4 h 00 | 1 lotissement ; 10 petites améliorations ; 7 compétences ; vise « grand chalet : salon (intérieur du rez) » (dans 8 min) | — | 478 k€/min · 55,17 M€ gagnés · niv. 94 | **JAUNE** : 16 min sans rien de neuf |
| 4 h 00 – 4 h 15 | 1 bloc du grand chalet ; 1 lotissement ; 10 petites améliorations ; 4 compétences ; vise « École niv. 2 : 2e tapis et jardin des neiges » (dans 16 min) | grand chalet : salon (intérieur du rez); « game changer » de la branche Accueil | 511 k€/min · 62,59 M€ gagnés · niv. 99 | **ORANGE** : 24 min sans rien de neuf |
| 4 h 15 – 4 h 30 | 7 petites améliorations ; 5 compétences ; vise « École niv. 2 : 2e tapis et jardin des neiges » (dans 1 min) | « game changer » de la branche Remontées; « game changer » de la branche Pistes; coffre de l'aurore en vente (30 000e client); « game changer » de la branche Restauration | 544 k€/min · 70,49 M€ gagnés · niv. 105 | **VERT** : du neuf |
| 4 h 30 – 4 h 45 | 1 bloc du grand chalet ; 2 étapes de bâtiment ; 6 petites améliorations ; 4 compétences ; vise « grand chalet : mezzanine et suite vip (chalet complet) » (dans 12 min) | École niv. 2 : 2e tapis et jardin des neiges; grand chalet : grande baie vitrée et lumières; « game changer » de la branche Équipe; « game changer » de la branche Fêtes; École niv. 2 : club des moniteurs | 577 k€/min · 78,89 M€ gagnés · niv. 110 | **VERT** : du neuf |
| 4 h 45 – 5 h 00 | 1 bloc du grand chalet ; 7 petites améliorations ; 5 compétences ; vise « guichet niveau 4 » (dans 7 min) | « game changer » de la branche Réputation; grand chalet : mezzanine et suite vip (chalet complet) | 610 k€/min · 87,79 M€ gagnés · niv. 116 | **VERT** : du neuf |
| 5 h 00 – 5 h 15 | 6 petites améliorations ; 6 compétences ; vise « Hôtel niv. 2 : aile des suites » (dans 11 min) | guichet niveau 4; téléski niveau 4 | 643 k€/min · 97,19 M€ gagnés · niv. 121 | **ROUGE** : 10 min sans rien de neuf ; 13,2 min sans aucun achat |
| 5 h 15 – 5 h 30 | 1 étape de bâtiment ; 3 achats au village ; 6 compétences ; vise « Hôtel niv. 2 : spa et salon panoramique » (dans 19 min) | Hôtel niv. 2 : aile des suites | 677 k€/min · 107,09 M€ gagnés · niv. 127 | **ROUGE** : 16 min sans rien de neuf ; 16 achats par heure (cible 24) ; 19,9 min sans aucun achat |
| 5 h 30 – 5 h 45 | 6 compétences ; vise « Hôtel niv. 2 : spa et salon panoramique » (dans 4 min) | — | 710 k€/min · 117,49 M€ gagnés · niv. 132 | **ROUGE** : 19 min sans rien de neuf ; 0 achats par heure (cible 24) ; 19,9 min sans aucun achat |
| 5 h 45 – 6 h 00 | 1 étape de bâtiment ; 1 achat au village ; 5 compétences | Hôtel niv. 2 : spa et salon panoramique | 744 k€/min · 128,40 M€ gagnés · niv. 137 | **ROUGE** : 23 min sans rien de neuf ; 8 achats par heure (cible 24) ; 19,9 min sans aucun achat |

### Moyen (joueur central)

| Temps | Ce que fait le joueur | Nouveauté | Gain (recette · total · niveau) | Risque d'ennui |
|---|---|---|---|---|
| 0:00 | achète : piste, téléski, location, Venir 1, Venir 2 ; 4 clients servis | la piste de Steve se réveille (offerte); le téléski repart (offert), 4 clients arrivent; clé de Steve sur le chemin, 3 secrets à inspecter (e); cabane de location, mission 1.1 et 1re trouvaille de Steve; 1er client encaissé à la main; panneau d'accueil « Venir » 1 | 2,0 k€/min · 3,5 k€ gagnés · niv. 2 | **VERT** : du neuf |
| 1:00 | achète : Venir 3, Léa ; 5 clients servis | Léa embauchée au guichet | 3,1 k€/min · 7,1 k€ gagnés · niv. 2 | **VERT** : du neuf |
| 2:00 | achète : apparence du guichet ; 5 clients servis | 1re amélioration d'apparence (guichet) | 3,1 k€/min · 9,7 k€ gagnés · niv. 2 | **VERT** : du neuf |
| 3:00 | achète : Venir 4, téléski 1, téléski 2, téléski 3 ; 5 clients servis | carte de quête « Réparer le téléski de Steve »; niveau 3 : l'arbre s'ouvre (branche Accueil) | 3,4 k€/min · 13 k€ gagnés · niv. 3 | **VERT** : du neuf |
| 4:00 | achète : Venir 5, téléski 4, téléski 5, Venir 6 ; 5 clients servis | 1re étoile, prime de 4 000 € | 3,1 k€/min · 19 k€ gagnés · niv. 4 | **VERT** : du neuf |
| 5:00 | achète : Venir 7, Venir 8 ; 8 clients servis | — | 5,2 k€/min · 24 k€ gagnés · niv. 4 | **VERT** : du neuf il y a moins de 2 min |
| 6:00 | achète : pylône, câble ; 11 clients servis | grande réparation 1/3 : pylône neuf; grande réparation 2/3 : câble neuf | 7,3 k€/min · 32 k€ gagnés · niv. 4 | **VERT** : du neuf |
| 7:00 | achète : gare ; regarde « L'héritage », puis ouvre le cadeau ; 11 clients servis | grande réparation 3/3 : gare, maintien de R2, cinématique « L'héritage » | 7,0 k€/min · 40 k€ gagnés · niv. 4 | **VERT** : du neuf |
| 8:00 | regarde « L'héritage », puis ouvre le cadeau ; 12 clients servis | — | 7,8 k€/min · 40 k€ gagnés · niv. 4 | **VERT** : du neuf il y a moins de 1 min |
| 9:00 | achète : buvette, caisse, comptoir, skis neufs, poêle, 2e guichet, location niv. 2 ; regarde « L'héritage », puis ouvre le cadeau ; 11 clients servis | cadeau du jour 1 : 2 000 € et Fête ×2 de 5 min; buvette de Steve; niveau 5 : branche Remontées; comptoir de la buvette, page « Le flocon »; 2e guichet; location niveau 2 | 15 k€/min · 66 k€ gagnés · niv. 6 | **VERT** : du neuf ; beaucoup de choses à la fois |
| 10:00 | achète : garage, Venir 9, terminal, dameuse, Venir 10 ; 12 clients servis | coffre de bienvenue de Marcel (Épique ou mieux), ouvert dans l'arène de glace (e); garage; la dameuse de Steve redémarre | 20 k€/min · 89 k€ gagnés · niv. 6 | **VERT** : du neuf |
| 11:00 | achète : carnet | carnet de Steve : menu Construire, chapitre 2, télésiège à poser | 16 k€/min · 104 k€ gagnés · niv. 8 | **VERT** : du neuf |
| 12:00 | 1 plaque ; 2 apparences ; 1 compétence ; vise « télésiège de Steve » (dans 1 min) | télésiège de Steve, section 1; enfant au forfait (1re fois possible dès 10 min, si le joueur est à l'arrêt) (e) | 21 k€/min · 124 k€ gagnés · niv. 9 | **VERT** : du neuf |
| 13:00 | 2 apparences ; 2 compétences | niveau 10 : branche Pistes; chamois sur la crête (dès que le joueur monte) (e); 2e étoile (borne basse du vieux modèle) (e) | 23 k€/min · 146 k€ gagnés · niv. 10 | **VERT** : du neuf |
| 14:00 | 2 plaques ; 2 petites améliorations ; 2 apparences | télésiège de Steve, section 2; petit endroit : casiers à skis | 25 k€/min · 170 k€ gagnés · niv. 10 | **VERT** : du neuf |
| 15:00 | 2 plaques ; 3 petites améliorations ; 1 apparence | 1re nuit au plus tard (cycle 15 min de jour, 5 de nuit, horloge du serveur) (e); serveur de la buvette embauché; petit endroit : coin photo | 27 k€/min · 197 k€ gagnés · niv. 10 | **VERT** : du neuf |
| 16:00 | 1 plaque ; 4 petites améliorations ; 2 apparences ; 2 compétences ; vise « petit endroit : piste de luge » (dans 2 min) | loueur embauché; 3e étoile (e) | 33 k€/min · 227 k€ gagnés · niv. 12 | **VERT** : du neuf |
| 17:00 | 4 petites améliorations ; 1 apparence | — | 34 k€/min · 261 k€ gagnés · niv. 12 | **VERT** : du neuf il y a moins de 1 min |
| 18:00 | 1 plaque ; 3 petites améliorations ; 1 apparence ; vise « télésiège de Steve » (dans 6 min) | petit endroit : piste de luge | 36 k€/min · 296 k€ gagnés · niv. 12 | **VERT** : du neuf |
| 19:00 | 4 petites améliorations ; vise « télésiège de Steve » (dans 5 min) | 4e étoile (e) | 37 k€/min · 333 k€ gagnés · niv. 12 | **VERT** : du neuf |
| 20:00 | 4 petites améliorations ; 1 apparence ; 1 compétence ; vise « télésiège de Steve » (dans 4 min) | niveau 13 : branche Équipe | 38 k€/min · 371 k€ gagnés · niv. 13 | **VERT** : du neuf |
| 21:00 | 3 petites améliorations ; 1 apparence ; vise « télésiège de Steve » (dans 3 min) | navette « waouh » : 20 clients d'un coup, rafale de caisse, musique (e) | 38 k€/min · 409 k€ gagnés · niv. 13 | **VERT** : du neuf |
| 22:00 | 3 petites améliorations ; 1 apparence ; vise « télésiège de Steve » (dans 2 min) | — | 39 k€/min · 448 k€ gagnés · niv. 13 | **VERT** : du neuf il y a moins de 2 min |
| 23:00 | 1 petite amélioration | — | 40 k€/min · 487 k€ gagnés · niv. 13 | **VERT** : du neuf il y a moins de 3 min |
| 24:00 | 1 plaque ; 1 apparence ; 1 compétence ; vise « guichet niveau 2 » (dans 5 min) | 5e étoile, la dernière (e); télésiège de Steve, section 3 : haut de la ligne, sentier du sommet, chapitre 3 | 42 k€/min · 528 k€ gagnés · niv. 14 | **VERT** : du neuf |
| 25:00 | 3 petites améliorations ; vise « guichet niveau 2 » (dans 4 min) | — | 43 k€/min · 571 k€ gagnés · niv. 14 | **VERT** : du neuf il y a moins de 1 min |
| 26:00 | 3 petites améliorations ; vise « guichet niveau 2 » (dans 3 min) | — | 44 k€/min · 614 k€ gagnés · niv. 14 | **VERT** : du neuf il y a moins de 2 min |
| 27:00 | 3 petites améliorations ; 1 apparence ; vise « guichet niveau 2 » (dans 2 min) | — | 46 k€/min · 659 k€ gagnés · niv. 14 | **VERT** : du neuf il y a moins de 3 min |
| 28:00 | 3 petites améliorations ; 1 compétence | — | 47 k€/min · 706 k€ gagnés · niv. 15 | **VERT** : du neuf il y a moins de 4 min |
| 29:00 | 3 petites améliorations | guichet niveau 2 | 49 k€/min · 754 k€ gagnés · niv. 15 | **VERT** : du neuf |
| 30:00 | 3 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 9 min) | téléski niveau 2 | 50 k€/min · 803 k€ gagnés · niv. 15 | **VERT** : du neuf |
| 31:00 | 3 petites améliorations ; 1 compétence ; vise « village : porte du village » (dans 8 min) | niveau 16 : branche Fêtes | 51 k€/min · 854 k€ gagnés · niv. 16 | **VERT** : du neuf |
| 32:00 | 2 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 7 min) | site secret du sommet découvert : chantier du grand chalet | 53 k€/min · 906 k€ gagnés · niv. 16 | **VERT** : du neuf |
| 33:00 | 1 petite amélioration ; 1 apparence ; vise « village : porte du village » (dans 6 min) | 1re note du Guide des Neiges, chapitre 4 (e) | 54 k€/min · 959 k€ gagnés · niv. 16 | **VERT** : du neuf |
| 34:00 | 2 petites améliorations ; vise « village : porte du village » (dans 5 min) | 1er million d'euros gagné : petite fête | 55 k€/min · 1,01 M€ gagnés · niv. 16 | **VERT** : du neuf |
| 35:00 | 2 petites améliorations ; 1 apparence ; 1 compétence ; vise « village : porte du village » (dans 4 min) | — | 57 k€/min · 1,07 M€ gagnés · niv. 17 | **VERT** : du neuf il y a moins de 1 min |
| 36:00 | 2 petites améliorations ; vise « village : porte du village » (dans 3 min) | — | 58 k€/min · 1,13 M€ gagnés · niv. 17 | **VERT** : du neuf il y a moins de 2 min |
| 37:00 | 1 petite amélioration ; 1 apparence ; 1 compétence ; vise « village : porte du village » (dans 2 min) | — | 60 k€/min · 1,19 M€ gagnés · niv. 18 | **VERT** : du neuf il y a moins de 3 min |
| 38:00 | 1 achat au village ; 2 petites améliorations | village de montagne débloqué (1 000e client) ; coffre en pin en vente | 61 k€/min · 1,25 M€ gagnés · niv. 18 | **VERT** : du neuf |
| 39:00 | 1 achat au village ; 1 petite amélioration ; 1 apparence ; vise « village : gare » (dans 2 min) | village : porte du village | 62 k€/min · 1,31 M€ gagnés · niv. 18 | **VERT** : du neuf |
| 40:00 | 1 petite amélioration ; 1 apparence | — | 64 k€/min · 1,37 M€ gagnés · niv. 18 | **VERT** : du neuf il y a moins de 1 min |
| 41:00 | 1 achat au village ; 1 compétence ; vise « village : boutique (souvenirs) » (dans 2 min) | village : gare : quai et abri | 65 k€/min · 1,44 M€ gagnés · niv. 19 | **VERT** : du neuf |
| 42:00 | 1 petite amélioration ; vise « village : boutique (souvenirs) » (dans 1 min) | — | 66 k€/min · 1,50 M€ gagnés · niv. 19 | **VERT** : du neuf il y a moins de 1 min |
| 43:00 | 1 petite amélioration ; 1 apparence | — | 68 k€/min · 1,57 M€ gagnés · niv. 19 | **VERT** : du neuf il y a moins de 2 min |
| 44:00 | 1 achat au village ; 1 petite amélioration ; vise « village : chalet d'hôtes 1 » (dans 2 min) | village : boutique (souvenirs) | 69 k€/min · 1,64 M€ gagnés · niv. 19 | **VERT** : du neuf |
| 45:00 | 1 petite amélioration ; 2 compétences ; vise « village : chalet d'hôtes 1 » (dans 1 min) | niveau 20 : branche Réputation | 70 k€/min · 1,71 M€ gagnés · niv. 20 | **VERT** : du neuf |
| 46:00 | 1 petite amélioration ; 1 apparence | — | 72 k€/min · 1,78 M€ gagnés · niv. 20 | **VERT** : du neuf il y a moins de 2 min |
| 47:00 | 1 achat au village ; 1 petite amélioration ; 1 compétence | village : chalet d'hôtes 1 | 73 k€/min · 1,85 M€ gagnés · niv. 21 | **VERT** : du neuf |
| 48:00 | 1 bloc du grand chalet ; 1 petite amélioration ; vise « village : café du village » (dans 2 min) | grand chalet : fondations en pierre | 74 k€/min · 1,92 M€ gagnés · niv. 21 | **VERT** : du neuf |
| 49:00 | encaisse, se promène | — | 76 k€/min · 2,00 M€ gagnés · niv. 21 | **VERT** : du neuf il y a moins de 2 min |
| 50:00 | 1 achat au village ; 1 petite amélioration ; 1 apparence ; 1 compétence ; vise « village : poste de secours » (dans 3 min) | village : café du village | 77 k€/min · 2,07 M€ gagnés · niv. 22 | **VERT** : du neuf |
| 51:00 | vise « village : poste de secours » (dans 2 min) | 2 flocons au Guide des Neiges (e) | 78 k€/min · 2,15 M€ gagnés · niv. 22 | **VERT** : du neuf |
| 52:00 | vise « village : poste de secours » (dans 1 min) | — | 79 k€/min · 2,23 M€ gagnés · niv. 22 | **VERT** : du neuf il y a moins de 2 min |
| 53:00 | 1 petite amélioration ; 1 apparence | — | 81 k€/min · 2,31 M€ gagnés · niv. 22 | **VERT** : du neuf il y a moins de 2 min |
| 54:00 | 1 achat au village ; 1 compétence ; vise « village : fontaine gelée » (dans 3 min) | village : poste de secours | 82 k€/min · 2,39 M€ gagnés · niv. 23 | **VERT** : du neuf |
| 55:00 | vise « village : fontaine gelée » (dans 2 min) | — | 83 k€/min · 2,47 M€ gagnés · niv. 23 | **VERT** : du neuf il y a moins de 2 min |
| 56:00 | 1 petite amélioration ; vise « village : fontaine gelée » (dans 1 min) | — | 85 k€/min · 2,56 M€ gagnés · niv. 23 | **VERT** : du neuf il y a moins de 3 min |
| 57:00 | 1 compétence | — | 86 k€/min · 2,64 M€ gagnés · niv. 24 | **VERT** : du neuf il y a moins de 4 min |
| 58:00 | 1 achat au village ; 1 apparence | village : fontaine gelée | 87 k€/min · 2,73 M€ gagnés · niv. 24 | **VERT** : du neuf |
| 59:00 | 1 étape de bâtiment ; 1 petite amélioration ; 1 compétence ; vise « village : patinoire » (dans 7 min) | École : terrain des débutants et tapis | 89 k€/min · 2,82 M€ gagnés · niv. 25 | **VERT** : du neuf |
| **1 h à 3 h, par 5 min** | | | | |
| 1 h 00 – 1 h 05 | 1 achat au village ; 1 petite amélioration ; 1 apparence ; 1 compétence ; vise « village : patinoire » (dans 2 min) | — | 95 k€/min · 3,28 M€ gagnés · niv. 26 | **VERT** : du neuf il y a moins de 6 min |
| 1 h 05 – 1 h 10 | 1 achat au village ; 2 petites améliorations ; 1 apparence ; 1 compétence ; vise « École : chalet de l'école » (dans 2 min) | village : patinoire : glace et bordures | 101 k€/min · 3,77 M€ gagnés · niv. 27 | **VERT** : du neuf |
| 1 h 10 – 1 h 15 | 1 étape de bâtiment ; 1 achat au village ; 2 petites améliorations ; 1 apparence ; 2 compétences ; vise « petit endroit : stand de vin chaud » (dans 5 min) | École : chalet de l'école | 108 k€/min · 4,29 M€ gagnés · niv. 29 | **VERT** : du neuf |
| 1 h 15 – 1 h 20 | 1 plaque ; 1 achat au village ; 1 petite amélioration ; 1 apparence ; 2 compétences | 3 flocons (e); petit endroit : stand de vin chaud | 114 k€/min · 4,85 M€ gagnés · niv. 30 | **VERT** : du neuf |
| 1 h 20 – 1 h 25 | 1 bloc du grand chalet ; 1 achat au village ; 2 petites améliorations ; 2 compétences ; vise « École : enseigne » (dans 3 min) | grand chalet : plancher et charpente; village : grand sapin illuminé | 120 k€/min · 5,43 M€ gagnés · niv. 32 | **VERT** : du neuf |
| 1 h 25 – 1 h 30 | 1 étape de bâtiment ; 1 achat au village ; 2 petites améliorations ; 1 compétence ; vise « Bar d'altitude : terrasse et comptoir » (dans 3 min) | École : enseigne, moniteurs, 1er cours; village : restaurant : salle et cuisine | 127 k€/min · 6,05 M€ gagnés · niv. 34 | **VERT** : du neuf |
| 1 h 30 – 1 h 35 | 1 étape de bâtiment ; 1 achat au village ; 3 petites améliorations ; 1 apparence ; 1 compétence ; vise « Bar d'altitude : chalet » (dans 4 min) | Bar d'altitude : terrasse et comptoir; coffre alpin en vente (4 000e client); signature de la branche Accueil | 133 k€/min · 6,70 M€ gagnés · niv. 35 | **VERT** : du neuf |
| 1 h 35 – 1 h 40 | 1 étape de bâtiment ; 3 petites améliorations ; 1 compétence ; vise « Cabane : plateforme et échelle » (dans 6 min) | Bar d'altitude : chalet, poêle, ouverture | 139 k€/min · 7,38 M€ gagnés · niv. 37 | **VERT** : du neuf |
| 1 h 40 – 1 h 45 | 1 achat au village ; 4 petites améliorations ; 1 compétence ; vise « Cabane : plateforme et échelle » (dans 1 min) | signature de la branche Remontées | 145 k€/min · 8,09 M€ gagnés · niv. 38 | **VERT** : du neuf |
| 1 h 45 – 1 h 50 | 1 étape de bâtiment ; 1 achat au village ; 4 petites améliorations ; 1 compétence | Cabane : plateforme et échelle; 4 flocons (e); village : auberge : rez et premières chambres | 151 k€/min · 8,83 M€ gagnés · niv. 39 | **VERT** : du neuf |
| 1 h 50 – 1 h 55 | 1 bloc du grand chalet ; 1 achat au village ; 3 petites améliorations ; 2 compétences | grand chalet : murs du rez-de-chaussée et entrée; signature de la branche Pistes; village : kiosque à musique | 157 k€/min · 9,60 M€ gagnés · niv. 41 | **VERT** : du neuf |
| 1 h 55 – 2 h 00 | 1 étape de bâtiment ; 6 petites améliorations ; vise « Hôtel : fondations et rez » (dans 10 min) | Cabane : cabane, toit et lanterne; chapitre 5 (e) | 163 k€/min · 10,40 M€ gagnés · niv. 42 | **VERT** : du neuf |
| 2 h 00 – 2 h 05 | 1 achat au village ; 3 petites améliorations ; 2 compétences ; vise « Hôtel : fondations et rez » (dans 5 min) | signature de la branche Restauration | 169 k€/min · 11,23 M€ gagnés · niv. 44 | **VERT** : du neuf |
| 2 h 05 – 2 h 10 | 1 étape de bâtiment ; 1 achat au village ; 3 petites améliorations ; vise « grand chalet : terrasse et belvédère » (dans 12 min) | Hôtel : fondations et rez | 175 k€/min · 12,09 M€ gagnés · niv. 45 | **JAUNE** : 9 min sans rien de neuf |
| 2 h 10 – 2 h 15 | 3 petites améliorations ; 2 compétences ; vise « grand chalet : terrasse et belvédère » (dans 7 min) | signature de la branche Équipe | 181 k€/min · 12,98 M€ gagnés · niv. 47 | **VERT** : du neuf |
| 2 h 15 – 2 h 20 | 1 achat au village ; 3 petites améliorations ; 1 compétence ; vise « grand chalet : terrasse et belvédère » (dans 2 min) | signature de la branche Fêtes | 187 k€/min · 13,90 M€ gagnés · niv. 48 | **VERT** : du neuf |
| 2 h 20 – 2 h 25 | 1 bloc du grand chalet ; 1 étape de bâtiment ; 1 achat au village ; 3 petites améliorations ; 2 compétences ; vise « village : éclairage de la grand-rue » (dans 6 min) | grand chalet : terrasse et belvédère; signature de la branche Réputation; Hôtel : étages et balcons | 193 k€/min · 14,85 M€ gagnés · niv. 50 | **VERT** : du neuf |
| 2 h 25 – 2 h 30 | 3 petites améliorations ; 2 compétences | — | 199 k€/min · 15,83 M€ gagnés · niv. 52 | **VERT** : du neuf il y a moins de 7 min |
| 2 h 30 – 2 h 35 | 1 achat au village ; 3 petites améliorations ; 1 compétence ; vise « village : village d'igloos » (dans 4 min) | village : éclairage de la grand-rue | 205 k€/min · 16,84 M€ gagnés · niv. 53 | **VERT** : du neuf |
| 2 h 35 – 2 h 40 | 1 achat au village ; 2 petites améliorations ; 2 compétences | village : village d'igloos : 3 igloos | 211 k€/min · 17,88 M€ gagnés · niv. 55 | **VERT** : du neuf |
| 2 h 40 – 2 h 45 | 1 étape de bâtiment ; 5 petites améliorations ; 1 compétence ; vise « grand chalet : étages et balcons » (dans 9 min) | Hôtel : toit, enseigne, 1re nuit; chapitre 6 ; coffre du sommet en vente (e); 5 flocons, le maximum (e) | 217 k€/min · 18,95 M€ gagnés · niv. 56 | **VERT** : du neuf |
| 2 h 45 – 2 h 50 | 1 achat au village ; 5 petites améliorations ; 2 compétences ; vise « grand chalet : étages et balcons » (dans 4 min) | — | 223 k€/min · 20,05 M€ gagnés · niv. 58 | **VERT** : du neuf il y a moins de 6 min |
| 2 h 50 – 2 h 55 | 1 bloc du grand chalet ; 1 achat au village ; 5 petites améliorations ; 1 compétence ; vise « lotissement 1 : 6 maisons sortent de la neige » (dans 11 min) | grand chalet : étages et balcons; village : auberge : toit, enseigne et lumières (village complet) | 228 k€/min · 21,18 M€ gagnés · niv. 59 | **JAUNE** : 10 min sans rien de neuf |
| 2 h 55 – 3 h 00 | 8 petites améliorations ; 2 compétences ; vise « lotissement 1 : 6 maisons sortent de la neige » (dans 6 min) | chapitre 7 (Lina, la nuit) (e) | 234 k€/min · 22,34 M€ gagnés · niv. 60 | **VERT** : du neuf |
| **3 h à 6 h, par 15 min** | | | | |
| 3 h 00 – 3 h 15 | 1 lotissement ; 18 petites améliorations ; 4 compétences ; vise « grand chalet : toit enneigé » (dans 11 min) | lotissement 1 : 6 maisons sortent de la neige | 252 k€/min · 25,98 M€ gagnés · niv. 64 | **JAUNE** : 11 min sans rien de neuf |
| 3 h 15 – 3 h 30 | 1 bloc du grand chalet ; 1 lotissement ; 15 petites améliorations ; 4 compétences ; vise « village : 1er commerce qui monte de niveau (Cafe2) » (dans 6 min) | grand chalet : toit enneigé | 269 k€/min · 29,88 M€ gagnés · niv. 68 | **JAUNE** : 20 min sans rien de neuf |
| 3 h 30 – 3 h 45 | 1 achat au village ; 1 lotissement ; 13 petites améliorations ; 5 compétences ; vise « grand chalet : bain nordique » (dans 13 min) | village : 1er commerce qui monte de niveau (Cafe2) | 286 k€/min · 34,04 M€ gagnés · niv. 72 | **VERT** : du neuf |
| 3 h 45 – 4 h 00 | 1 bloc du grand chalet ; 11 petites améliorations ; 4 compétences | fin du chapitre 7 : fin de l'histoire de la V1 (e); grand chalet : bain nordique; guichet niveau 3 | 303 k€/min · 38,45 M€ gagnés · niv. 76 | **JAUNE** : 20 min sans rien de neuf |
| 4 h 00 – 4 h 15 | 1 lotissement ; 10 petites améliorations ; 6 compétences ; vise « grand chalet : deux cheminées de pierre » (dans 14 min) | téléski niveau 3 | 320 k€/min · 43,12 M€ gagnés · niv. 80 | **JAUNE** : 14 min sans rien de neuf |
| 4 h 15 – 4 h 30 | 1 bloc du grand chalet ; 9 petites améliorations ; 4 compétences ; vise « grand chalet : salon (intérieur du rez) » (dans 32 min) | grand chalet : deux cheminées de pierre | 336 k€/min · 48,04 M€ gagnés · niv. 84 | **ORANGE** : 29 min sans rien de neuf |
| 4 h 30 – 4 h 45 | 1 lotissement ; 8 petites améliorations ; 4 compétences ; vise « grand chalet : salon (intérieur du rez) » (dans 17 min) | — | 353 k€/min · 53,21 M€ gagnés · niv. 88 | **JAUNE** : 16 min sans rien de neuf |
| 4 h 45 – 5 h 00 | 7 petites améliorations ; 6 compétences ; vise « grand chalet : salon (intérieur du rez) » (dans 2 min) | — | 370 k€/min · 58,64 M€ gagnés · niv. 93 | **ROUGE** : 31 min sans rien de neuf |
| 5 h 00 – 5 h 15 | 1 bloc du grand chalet ; 1 lotissement ; 7 petites améliorations ; 2 compétences ; vise « grand chalet : grande baie vitrée et lumières » (dans 19 min) | grand chalet : salon (intérieur du rez) | 386 k€/min · 64,30 M€ gagnés · niv. 96 | **ROUGE** : 32 min sans rien de neuf |
| 5 h 15 – 5 h 30 | 6 petites améliorations ; 4 compétences ; vise « grand chalet : grande baie vitrée et lumières » (dans 4 min) | « game changer » de la branche Accueil; coffre de l'aurore en vente (30 000e client); « game changer » de la branche Remontées | 403 k€/min · 70,22 M€ gagnés · niv. 100 | **ORANGE** : 16 min sans rien de neuf ; 3,6 min sans aucun achat |
| 5 h 30 – 5 h 45 | 1 bloc du grand chalet ; 1 étape de bâtiment ; 4 petites améliorations ; 2 compétences ; vise « École niv. 2 : club des moniteurs » (dans 12 min) | grand chalet : grande baie vitrée et lumières; « game changer » de la branche Pistes; École niv. 2 : 2e tapis et jardin des neiges | 419 k€/min · 76,38 M€ gagnés · niv. 103 | **ORANGE** : du neuf ; 3,9 min sans aucun achat |
| 5 h 45 – 6 h 00 | 1 étape de bâtiment ; 4 petites améliorations ; 3 compétences | « game changer » de la branche Restauration; École niv. 2 : club des moniteurs; « game changer » de la branche Équipe | 435 k€/min · 82,79 M€ gagnés · niv. 108 | **ORANGE** : du neuf ; 20 achats par heure (cible 24) ; 3,9 min sans aucun achat |

### Flâneur

| Temps | Ce que fait le joueur | Nouveauté | Gain (recette · total · niveau) | Risque d'ennui |
|---|---|---|---|---|
| 0:00 | achète : piste, téléski, location, Venir 1 ; 4 clients servis | la piste de Steve se réveille (offerte); le téléski repart (offert), 4 clients arrivent; clé de Steve sur le chemin, 3 secrets à inspecter (e); 1er client encaissé à la main; cabane de location, mission 1.1 et 1re trouvaille de Steve; panneau d'accueil « Venir » 1 | 2,0 k€/min · 3,5 k€ gagnés · niv. 2 | **VERT** : du neuf |
| 1:00 | achète : Venir 2, Venir 3 ; 4 clients servis | — | 2,3 k€/min · 4,5 k€ gagnés · niv. 2 | **VERT** : du neuf il y a moins de 1 min |
| 2:00 | achète : Léa, Venir 4 ; 5 clients servis | Léa embauchée au guichet | 3,4 k€/min · 8,4 k€ gagnés · niv. 2 | **VERT** : du neuf |
| 3:00 | achète : apparence du guichet, téléski 1, téléski 2, téléski 3 ; 5 clients servis | carte de quête « Réparer le téléski de Steve »; 1re amélioration d'apparence (guichet); niveau 3 : l'arbre s'ouvre (branche Accueil) | 3,1 k€/min · 13 k€ gagnés · niv. 3 | **VERT** : du neuf |
| 4:00 | achète : Venir 5, téléski 4, téléski 5, Venir 6 ; 5 clients servis | 1re étoile, prime de 4 000 € | 3,4 k€/min · 19 k€ gagnés · niv. 4 | **VERT** : du neuf |
| 5:00 | achète : Venir 7, Venir 8 ; 8 clients servis | — | 5,2 k€/min · 24 k€ gagnés · niv. 4 | **VERT** : du neuf il y a moins de 2 min |
| 6:00 | achète : pylône, câble ; 11 clients servis | grande réparation 1/3 : pylône neuf; grande réparation 2/3 : câble neuf | 7,0 k€/min · 32 k€ gagnés · niv. 4 | **VERT** : du neuf |
| 7:00 | 11 clients servis | — | 7,3 k€/min · 32 k€ gagnés · niv. 4 | **JAUNE** : du neuf il y a moins de 1 min ; rien à acheter de toute la minute, il encaisse |
| 8:00 | achète : gare ; regarde « L'héritage », puis ouvre le cadeau ; 12 clients servis | grande réparation 3/3 : gare, maintien de R2, cinématique « L'héritage » | 7,8 k€/min · 40 k€ gagnés · niv. 4 | **VERT** : du neuf |
| 9:00 | achète : buvette, caisse, comptoir, skis neufs, poêle, 2e guichet ; regarde « L'héritage », puis ouvre le cadeau ; 11 clients servis | cadeau du jour 1 : 2 000 € et Fête ×2 de 5 min; buvette de Steve; niveau 5 : branche Remontées; comptoir de la buvette, page « Le flocon »; 2e guichet | 13 k€/min · 65 k€ gagnés · niv. 6 | **VERT** : du neuf ; beaucoup de choses à la fois |
| 10:00 | achète : location niv. 2, garage, Venir 9, terminal, dameuse ; 12 clients servis | coffre de bienvenue de Marcel (Épique ou mieux), ouvert dans l'arène de glace (e); location niveau 2; garage; la dameuse de Steve redémarre | 20 k€/min · 82 k€ gagnés · niv. 6 | **VERT** : du neuf |
| 11:00 | achète : Venir 10, carnet | carnet de Steve : menu Construire, chapitre 2, télésiège à poser | 16 k€/min · 103 k€ gagnés · niv. 8 | **VERT** : du neuf |
| 12:00 | 1 plaque ; 2 apparences ; 1 compétence ; vise « télésiège de Steve » (dans 2 min) | enfant au forfait (1re fois possible dès 10 min, si le joueur est à l'arrêt) (e); télésiège de Steve, section 1 | 21 k€/min · 122 k€ gagnés · niv. 9 | **VERT** : du neuf |
| 13:00 | 2 apparences ; 2 compétences | niveau 10 : branche Pistes; chamois sur la crête (dès que le joueur monte) (e); 2e étoile (borne basse du vieux modèle) (e) | 23 k€/min · 144 k€ gagnés · niv. 10 | **VERT** : du neuf |
| 14:00 | 2 plaques ; 1 petite amélioration ; 2 apparences | télésiège de Steve, section 2; petit endroit : casiers à skis | 25 k€/min · 168 k€ gagnés · niv. 10 | **VERT** : du neuf |
| 15:00 | 1 plaque ; 4 petites améliorations ; 1 apparence | 1re nuit au plus tard (cycle 15 min de jour, 5 de nuit, horloge du serveur) (e); serveur de la buvette embauché | 27 k€/min · 194 k€ gagnés · niv. 10 | **VERT** : du neuf |
| 16:00 | 2 plaques ; 3 petites améliorations ; 1 apparence ; 2 compétences ; vise « petit endroit : piste de luge » (dans 2 min) | petit endroit : coin photo; loueur embauché; 3e étoile (e) | 33 k€/min · 224 k€ gagnés · niv. 12 | **VERT** : du neuf |
| 17:00 | 5 petites améliorations ; 2 apparences | — | 34 k€/min · 257 k€ gagnés · niv. 12 | **VERT** : du neuf il y a moins de 1 min |
| 18:00 | 1 plaque ; 3 petites améliorations ; vise « télésiège de Steve » (dans 6 min) | petit endroit : piste de luge | 36 k€/min · 293 k€ gagnés · niv. 12 | **VERT** : du neuf |
| 19:00 | 3 petites améliorations ; 1 apparence ; vise « télésiège de Steve » (dans 5 min) | 4e étoile (e) | 37 k€/min · 329 k€ gagnés · niv. 12 | **VERT** : du neuf |
| 20:00 | 4 petites améliorations ; 1 apparence ; 1 compétence ; vise « télésiège de Steve » (dans 4 min) | niveau 13 : branche Équipe | 38 k€/min · 367 k€ gagnés · niv. 13 | **VERT** : du neuf |
| 21:00 | 4 petites améliorations ; 1 apparence ; vise « télésiège de Steve » (dans 3 min) | navette « waouh » : 20 clients d'un coup, rafale de caisse, musique (e) | 38 k€/min · 405 k€ gagnés · niv. 13 | **VERT** : du neuf |
| 22:00 | 3 petites améliorations ; vise « télésiège de Steve » (dans 2 min) | — | 39 k€/min · 444 k€ gagnés · niv. 13 | **VERT** : du neuf il y a moins de 2 min |
| 23:00 | 1 petite amélioration ; 1 apparence | — | 40 k€/min · 483 k€ gagnés · niv. 13 | **VERT** : du neuf il y a moins de 3 min |
| 24:00 | 1 plaque ; 1 apparence ; 1 compétence ; vise « guichet niveau 2 » (dans 5 min) | 5e étoile, la dernière (e); télésiège de Steve, section 3 : haut de la ligne, sentier du sommet, chapitre 3 | 41 k€/min · 523 k€ gagnés · niv. 14 | **VERT** : du neuf |
| 25:00 | 3 petites améliorations ; vise « guichet niveau 2 » (dans 4 min) | — | 42 k€/min · 565 k€ gagnés · niv. 14 | **VERT** : du neuf il y a moins de 1 min |
| 26:00 | 3 petites améliorations ; vise « guichet niveau 2 » (dans 3 min) | — | 43 k€/min · 607 k€ gagnés · niv. 14 | **VERT** : du neuf il y a moins de 2 min |
| 27:00 | 3 petites améliorations ; vise « guichet niveau 2 » (dans 2 min) | — | 44 k€/min · 651 k€ gagnés · niv. 14 | **VERT** : du neuf il y a moins de 3 min |
| 28:00 | 2 petites améliorations ; 1 apparence ; vise « guichet niveau 2 » (dans 1 min) | — | 45 k€/min · 696 k€ gagnés · niv. 14 | **VERT** : du neuf il y a moins de 4 min |
| 29:00 | 3 petites améliorations ; 1 compétence | — | 46 k€/min · 742 k€ gagnés · niv. 15 | **VERT** : du neuf il y a moins de 5 min |
| 30:00 | 3 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 10 min) | guichet niveau 2; téléski niveau 2 | 47 k€/min · 788 k€ gagnés · niv. 15 | **VERT** : du neuf |
| 31:00 | 3 petites améliorations ; vise « village : porte du village » (dans 9 min) | — | 48 k€/min · 836 k€ gagnés · niv. 15 | **VERT** : du neuf il y a moins de 1 min |
| 32:00 | 2 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 8 min) | — | 49 k€/min · 885 k€ gagnés · niv. 15 | **VERT** : du neuf il y a moins de 2 min |
| 33:00 | 3 petites améliorations ; 1 compétence ; vise « village : porte du village » (dans 7 min) | 1re note du Guide des Neiges, chapitre 4 (e); niveau 16 : branche Fêtes | 50 k€/min · 935 k€ gagnés · niv. 16 | **VERT** : du neuf |
| 34:00 | 2 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 6 min) | — | 51 k€/min · 985 k€ gagnés · niv. 16 | **VERT** : du neuf il y a moins de 1 min |
| 35:00 | 2 petites améliorations ; vise « village : porte du village » (dans 5 min) | 1er million d'euros gagné : petite fête | 52 k€/min · 1,04 M€ gagnés · niv. 16 | **VERT** : du neuf |
| 36:00 | 3 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 4 min) | — | 53 k€/min · 1,09 M€ gagnés · niv. 16 | **VERT** : du neuf il y a moins de 2 min |
| 37:00 | 2 petites améliorations ; 1 compétence ; vise « village : porte du village » (dans 3 min) | — | 54 k€/min · 1,14 M€ gagnés · niv. 17 | **VERT** : du neuf il y a moins de 3 min |
| 38:00 | 2 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 2 min) | — | 55 k€/min · 1,20 M€ gagnés · niv. 17 | **VERT** : du neuf il y a moins de 4 min |
| 39:00 | 1 achat au village ; 2 petites améliorations | village de montagne débloqué (1 000e client) ; coffre en pin en vente | 56 k€/min · 1,25 M€ gagnés · niv. 17 | **VERT** : du neuf |
| 40:00 | 1 achat au village ; 1 petite amélioration ; 1 apparence ; vise « village : gare » (dans 2 min) | village : porte du village | 57 k€/min · 1,31 M€ gagnés · niv. 17 | **VERT** : du neuf |
| 41:00 | 2 petites améliorations ; 1 apparence ; 1 compétence | — | 58 k€/min · 1,37 M€ gagnés · niv. 18 | **VERT** : du neuf il y a moins de 1 min |
| 42:00 | 1 achat au village ; 1 petite amélioration ; vise « village : boutique (souvenirs) » (dans 3 min) | village : gare : quai et abri | 59 k€/min · 1,43 M€ gagnés · niv. 18 | **VERT** : du neuf |
| 43:00 | 2 petites améliorations ; vise « village : boutique (souvenirs) » (dans 2 min) | — | 60 k€/min · 1,49 M€ gagnés · niv. 18 | **VERT** : du neuf il y a moins de 1 min |
| 44:00 | 1 petite amélioration | — | 61 k€/min · 1,55 M€ gagnés · niv. 18 | **VERT** : du neuf il y a moins de 2 min |
| 45:00 | 1 achat au village ; 1 petite amélioration ; 1 apparence ; vise « village : chalet d'hôtes 1 » (dans 3 min) | village : boutique (souvenirs) | 62 k€/min · 1,61 M€ gagnés · niv. 18 | **VERT** : du neuf |
| 46:00 | 2 petites améliorations ; vise « village : chalet d'hôtes 1 » (dans 2 min) | — | 63 k€/min · 1,67 M€ gagnés · niv. 18 | **VERT** : du neuf il y a moins de 1 min |
| 47:00 | 1 petite amélioration ; 1 compétence ; vise « village : chalet d'hôtes 1 » (dans 1 min) | — | 63 k€/min · 1,73 M€ gagnés · niv. 19 | **VERT** : du neuf il y a moins de 2 min |
| 48:00 | 1 petite amélioration ; 1 apparence | — | 64 k€/min · 1,80 M€ gagnés · niv. 19 | **VERT** : du neuf il y a moins de 3 min |
| 49:00 | 1 achat au village ; 1 petite amélioration ; vise « petit endroit : stand de vin chaud » (dans 1 min) | village : chalet d'hôtes 1; site secret du sommet découvert : chantier du grand chalet | 65 k€/min · 1,86 M€ gagnés · niv. 19 | **VERT** : du neuf |
| 50:00 | 1 petite amélioration | — | 66 k€/min · 1,93 M€ gagnés · niv. 19 | **VERT** : du neuf il y a moins de 2 min |
| 51:00 | 1 plaque ; 2 compétences | petit endroit : stand de vin chaud; niveau 20 : branche Réputation; 2 flocons au Guide des Neiges (e) | 67 k€/min · 1,99 M€ gagnés · niv. 20 | **VERT** : du neuf |
| 52:00 | 1 achat au village ; 1 apparence ; vise « village : poste de secours » (dans 4 min) | village : café du village | 68 k€/min · 2,06 M€ gagnés · niv. 20 | **VERT** : du neuf |
| 53:00 | 1 petite amélioration ; vise « village : poste de secours » (dans 3 min) | — | 69 k€/min · 2,13 M€ gagnés · niv. 20 | **VERT** : du neuf il y a moins de 1 min |
| 54:00 | vise « village : poste de secours » (dans 2 min) | — | 70 k€/min · 2,20 M€ gagnés · niv. 20 | **VERT** : du neuf il y a moins de 2 min |
| 55:00 | 1 compétence | — | 70 k€/min · 2,27 M€ gagnés · niv. 21 | **VERT** : du neuf il y a moins de 3 min |
| 56:00 | 1 achat au village ; 1 petite amélioration ; 1 apparence ; vise « village : fontaine gelée » (dans 4 min) | village : poste de secours | 71 k€/min · 2,34 M€ gagnés · niv. 21 | **VERT** : du neuf |
| 57:00 | vise « village : fontaine gelée » (dans 3 min) | — | 72 k€/min · 2,41 M€ gagnés · niv. 21 | **VERT** : du neuf il y a moins de 1 min |
| 58:00 | 1 compétence ; vise « village : fontaine gelée » (dans 2 min) | — | 73 k€/min · 2,48 M€ gagnés · niv. 22 | **VERT** : du neuf il y a moins de 2 min |
| 59:00 | 1 petite amélioration ; vise « village : fontaine gelée » (dans 1 min) | — | 74 k€/min · 2,56 M€ gagnés · niv. 22 | **VERT** : du neuf il y a moins de 3 min |
| **1 h à 3 h, par 5 min** | | | | |
| 1 h 00 – 1 h 05 | 1 étape de bâtiment ; 1 achat au village ; 2 petites améliorations ; 1 apparence ; 1 compétence ; vise « grand chalet : fondations en pierre » (dans 1 min) | village : fontaine gelée; École : terrain des débutants et tapis | 78 k€/min · 2,94 M€ gagnés · niv. 23 | **VERT** : du neuf |
| 1 h 05 – 1 h 10 | 1 bloc du grand chalet ; 1 achat au village ; 1 petite amélioration ; 1 apparence ; 1 compétence ; vise « village : patinoire » (dans 2 min) | grand chalet : fondations en pierre | 82 k€/min · 3,34 M€ gagnés · niv. 24 | **VERT** : du neuf |
| 1 h 10 – 1 h 15 | 1 achat au village ; 2 petites améliorations ; 1 apparence ; 1 compétence ; vise « École : chalet de l'école » (dans 3 min) | village : patinoire : glace et bordures | 86 k€/min · 3,76 M€ gagnés · niv. 25 | **VERT** : du neuf |
| 1 h 15 – 1 h 20 | 1 étape de bâtiment ; 1 achat au village ; 2 petites améliorations ; 1 compétence ; vise « village : grand sapin illuminé » (dans 10 min) | École : chalet de l'école; 3 flocons (e) | 90 k€/min · 4,20 M€ gagnés · niv. 26 | **VERT** : du neuf |
| 1 h 20 – 1 h 25 | 1 achat au village ; 2 petites améliorations ; 1 apparence ; 1 compétence ; vise « village : grand sapin illuminé » (dans 5 min) | — | 94 k€/min · 4,65 M€ gagnés · niv. 27 | **VERT** : du neuf il y a moins de 6 min |
| 1 h 25 – 1 h 30 | 1 achat au village ; 2 petites améliorations ; 1 apparence ; 1 compétence ; vise « École : enseigne » (dans 6 min) | village : grand sapin illuminé | 97 k€/min · 5,13 M€ gagnés · niv. 28 | **JAUNE** : 10 min sans rien de neuf |
| 1 h 30 – 1 h 35 | 1 petite amélioration ; 1 compétence ; vise « École : enseigne » (dans 1 min) | — | 101 k€/min · 5,63 M€ gagnés · niv. 29 | **VERT** : du neuf il y a moins de 5 min |
| 1 h 35 – 1 h 40 | 1 étape de bâtiment ; 1 achat au village ; 2 petites améliorations ; 2 compétences ; vise « Bar d'altitude : terrasse et comptoir » (dans 3 min) | École : enseigne, moniteurs, 1er cours; village : restaurant : salle et cuisine | 105 k€/min · 6,14 M€ gagnés · niv. 30 | **VERT** : du neuf |
| 1 h 40 – 1 h 45 | 1 bloc du grand chalet ; 1 étape de bâtiment ; 1 achat au village ; 3 petites améliorations ; 1 apparence ; 1 compétence ; vise « Bar d'altitude : chalet » (dans 5 min) | Bar d'altitude : terrasse et comptoir; coffre alpin en vente (4 000e client); grand chalet : plancher et charpente | 108 k€/min · 6,68 M€ gagnés · niv. 31 | **VERT** : du neuf |
| 1 h 45 – 1 h 50 | 3 petites améliorations ; 1 compétence | 4 flocons (e) | 112 k€/min · 7,23 M€ gagnés · niv. 32 | **VERT** : du neuf |
| 1 h 50 – 1 h 55 | 1 étape de bâtiment ; 1 achat au village ; 3 petites améliorations ; 1 compétence ; vise « Cabane : plateforme et échelle » (dans 4 min) | Bar d'altitude : chalet, poêle, ouverture | 115 k€/min · 7,80 M€ gagnés · niv. 33 | **VERT** : du neuf |
| 1 h 55 – 2 h 00 | 1 étape de bâtiment ; 3 petites améliorations ; vise « village : auberge » (dans 1 min) | Cabane : plateforme et échelle | 119 k€/min · 8,38 M€ gagnés · niv. 34 | **JAUNE** : 9 min sans rien de neuf |
| 2 h 00 – 2 h 05 | 1 achat au village ; 3 petites améliorations ; 1 compétence ; vise « village : kiosque à musique » (dans 5 min) | village : auberge : rez et premières chambres; signature de la branche Accueil | 122 k€/min · 8,99 M€ gagnés · niv. 35 | **VERT** : du neuf |
| 2 h 05 – 2 h 10 | 1 achat au village ; 2 petites améliorations ; 1 compétence ; vise « Cabane : cabane » (dans 1 min) | village : kiosque à musique | 126 k€/min · 9,61 M€ gagnés · niv. 36 | **VERT** : du neuf |
| 2 h 10 – 2 h 15 | 1 étape de bâtiment ; 5 petites améliorations ; vise « grand chalet : murs du rez-de-chaussée et entrée » (dans 9 min) | Cabane : cabane, toit et lanterne; chapitre 5 (e) | 129 k€/min · 10,24 M€ gagnés · niv. 37 | **VERT** : du neuf |
| 2 h 15 – 2 h 20 | 1 achat au village ; 3 petites améliorations ; 1 compétence ; vise « grand chalet : murs du rez-de-chaussée et entrée » (dans 4 min) | signature de la branche Remontées | 132 k€/min · 10,89 M€ gagnés · niv. 38 | **VERT** : du neuf |
| 2 h 20 – 2 h 25 | 1 bloc du grand chalet ; 3 petites améliorations ; 1 compétence ; vise « Hôtel : fondations et rez » (dans 5 min) | grand chalet : murs du rez-de-chaussée et entrée | 136 k€/min · 11,56 M€ gagnés · niv. 39 | **JAUNE** : 8 min sans rien de neuf |
| 2 h 25 – 2 h 30 | 1 achat au village ; 2 petites améliorations ; 1 compétence | signature de la branche Pistes | 139 k€/min · 12,25 M€ gagnés · niv. 40 | **VERT** : du neuf |
| 2 h 30 – 2 h 35 | 1 étape de bâtiment ; 2 petites améliorations ; 1 compétence ; vise « Hôtel : étages et balcons » (dans 13 min) | Hôtel : fondations et rez | 142 k€/min · 12,95 M€ gagnés · niv. 41 | **VERT** : du neuf |
| 2 h 35 – 2 h 40 | 1 achat au village ; 3 petites améliorations ; vise « Hôtel : étages et balcons » (dans 8 min) | — | 145 k€/min · 13,67 M€ gagnés · niv. 42 | **JAUNE** : 10 min sans rien de neuf |
| 2 h 40 – 2 h 45 | 2 petites améliorations ; 1 compétence ; vise « Hôtel : étages et balcons » (dans 3 min) | signature de la branche Restauration; 5 flocons, le maximum (e) | 148 k€/min · 14,40 M€ gagnés · niv. 43 | **JAUNE** : 10 min sans rien de neuf |
| 2 h 45 – 2 h 50 | 1 étape de bâtiment ; 1 achat au village ; 2 petites améliorations ; 1 compétence ; vise « village : éclairage de la grand-rue » (dans 6 min) | Hôtel : étages et balcons | 151 k€/min · 15,15 M€ gagnés · niv. 44 | **VERT** : du neuf |
| 2 h 50 – 2 h 55 | 2 petites améliorations | — | 154 k€/min · 15,92 M€ gagnés · niv. 45 | **VERT** : du neuf il y a moins de 7 min |
| 2 h 55 – 3 h 00 | 1 achat au village ; 2 petites améliorations ; 1 compétence ; vise « village : village d'igloos » (dans 6 min) | village : éclairage de la grand-rue; signature de la branche Équipe | 157 k€/min · 16,69 M€ gagnés · niv. 46 | **VERT** : du neuf |
| **3 h à 6 h, par 15 min** | | | | |
| 3 h 00 – 3 h 15 | 1 bloc du grand chalet ; 1 étape de bâtiment ; 1 achat au village ; 8 petites améliorations ; 1 compétence ; vise « village : auberge » (dans 11 min) | village : village d'igloos : 3 igloos; grand chalet : terrasse et belvédère; Hôtel : toit, enseigne, 1re nuit; chapitre 6 ; coffre du sommet en vente (e) | 166 k€/min · 19,12 M€ gagnés · niv. 48 | **VERT** : du neuf |
| 3 h 15 – 3 h 30 | 2 achats au village ; 12 petites améliorations ; 3 compétences ; vise « lotissement 1 : 6 maisons sortent de la neige » (dans 12 min) | signature de la branche Fêtes; chapitre 7 (Lina, la nuit) (e); village : auberge : toit, enseigne et lumières (village complet); signature de la branche Réputation | 175 k€/min · 21,69 M€ gagnés · niv. 51 | **VERT** : du neuf |
| 3 h 30 – 3 h 45 | 1 lotissement ; 13 petites améliorations ; 3 compétences ; vise « grand chalet : étages et balcons » (dans 8 min) | lotissement 1 : 6 maisons sortent de la neige | 184 k€/min · 24,38 M€ gagnés · niv. 54 | **JAUNE** : 15 min sans rien de neuf |
| 3 h 45 – 4 h 00 | 1 bloc du grand chalet ; 12 petites améliorations ; 2 compétences ; vise « village : 1er commerce qui monte de niveau (Cafe2) » (dans 29 min) | grand chalet : étages et balcons | 192 k€/min · 27,20 M€ gagnés · niv. 56 | **JAUNE** : 10 min sans rien de neuf |
| 4 h 00 – 4 h 15 | 1 lotissement ; 10 petites améliorations ; 2 compétences ; vise « village : 1er commerce qui monte de niveau (Cafe2) » (dans 14 min) | — | 201 k€/min · 30,15 M€ gagnés · niv. 58 | **ORANGE** : 22 min sans rien de neuf |
| 4 h 15 – 4 h 30 | 1 achat au village ; 9 petites améliorations ; 4 compétences ; vise « grand chalet : toit enneigé » (dans 10 min) | fin du chapitre 7 : fin de l'histoire de la V1 (e); village : 1er commerce qui monte de niveau (Cafe2) | 209 k€/min · 33,22 M€ gagnés · niv. 61 | **ROUGE** : 32 min sans rien de neuf |
| 4 h 30 – 4 h 45 | 1 bloc du grand chalet ; 1 lotissement ; 8 petites améliorations ; 2 compétences ; vise « grand chalet : bain nordique » (dans 43 min) | grand chalet : toit enneigé; guichet niveau 3; téléski niveau 3 | 217 k€/min · 36,41 M€ gagnés · niv. 63 | **JAUNE** : 12 min sans rien de neuf |
| 4 h 45 – 5 h 00 | 7 petites améliorations ; 3 compétences ; vise « grand chalet : bain nordique » (dans 28 min) | — | 225 k€/min · 39,72 M€ gagnés · niv. 66 | **JAUNE** : 17 min sans rien de neuf |
| 5 h 00 – 5 h 15 | 1 lotissement ; 7 petites améliorations ; 2 compétences ; vise « grand chalet : bain nordique » (dans 13 min) | — | 232 k€/min · 43,14 M€ gagnés · niv. 68 | **ROUGE** : 32 min sans rien de neuf |
| 5 h 15 – 5 h 30 | 1 bloc du grand chalet ; 6 petites améliorations ; 4 compétences | grand chalet : bain nordique | 240 k€/min · 46,69 M€ gagnés · niv. 71 | **ROUGE** : 46 min sans rien de neuf |
| 5 h 30 – 5 h 45 | 1 lotissement ; 6 petites améliorations ; 2 compétences | — | 248 k€/min · 50,34 M€ gagnés · niv. 73 | **JAUNE** : 17 min sans rien de neuf |
| 5 h 45 – 6 h 00 | 6 petites améliorations ; 2 compétences | — | 255 k€/min · 54,11 M€ gagnés · niv. 75 | **ROUGE** : 32 min sans rien de neuf |

---

## 4. Hypothèses et limites

### 4.1 Ce qui vient du simulateur

Tout ce qui n'a pas de « (e) » : les achats et leurs heures, la recette, le total gagné, les niveaux, les compétences.

| Partie | Simulateur officiel (`tools/validation/`) |
|---|---|
| De 0 au carnet de Steve | `economy_onboarding_sim.py`, avec ses propres options : petits décors coupés, Fête ×2 de 300 s au cadeau, vitesses de 3, 4 ou 6 s par plaque |
| Petites améliorations, école, bar, cabane, hôtel | `economy_v1_content_sim.py` (qui rejoue `economy_upgrades_sim.py`) |
| Grand chalet | `economy_grand_chalet_sim.py` (part de 30 % des recettes, 25 % pour le flâneur) |
| Village, niveaux des commerces, apparences | `economy_village_sim.py`, `economy_village_levels_sim.py`, `economy_visual_tiers_sim.py` |
| Niveaux, arbre de compétences | `skilltree_xp_sim.py` |
| Lotissements | même règle que `economy_village_v2_sim.py`, prix lus dans `Config/EconomyVillage.luau` |

Les trois profils sont les scénarios « rapide », « central » et « prudent » de ces simulateurs.

### 4.2 Ce qui est estimé

- **La règle de couleur** et la force donnée à chaque nouveauté (§2). Une autre règle donnerait d'autres couleurs ; les durées sans nouveauté, elles, ne changent pas.
- **Le raccord.** Les simulateurs longs supposent le carnet à 12:41. L'accueil d'aujourd'hui le donne à 10:20 (rapide), 11:01 (moyen) et 11:09 (flâneur). J'ai avancé tout le reste de 141, 100 et 92 s.
- **Les heures marquées (e)** : elles sont lues dans la Config ou dans un document, pas simulées.
  - Coffre de Marcel à 10:00 et navette à 21:00 : `Config/EarlyMoments.luau`.
  - Enfant au forfait : jamais avant 10 min, puis au plus toutes les 10 à 15 min (`Config/KidPass.luau`). Placé à 12:30, puis toutes les 12 min 30.
  - Étoiles 2 à 5 : vieux modèle du prototype (`economy_stars_sim.py`), une borne basse.
  - Guide des Neiges : hypothèse écrite de `economy_v1_content_sim.py` (1re note à 33:30).
  - Chapitres 5 à 7 : le chapitre 7 est placé 15 min après l'hôtel et sa fin 75 min après. C'est mon estimation ; les missions sont surtout des attentes de 60 à 180 s (`STORY_CH2_7_INTEGRATION.md`).
  - Chamois, première nuit, mission 1.3.
- **Coût des propositions** (« une demi-journée », « 1 Play ») : estimé.

### 4.3 Ce que la carte ne sait pas

- **Elle suppose un joueur qui achète dès qu'il peut**, dans l'ordre le moins cher. Un vrai joueur hésite, se perd, oublie une plaque. Le créateur ne savait pas où aller au test PS5 du 10/12 : la carte ne le voit pas.
- **Le flâneur ne flâne pas vraiment.** Seuls ses gestes sont plus lents et sa recette plus basse. Ses promenades, ses descentes à ski et ses lectures ne sont pas simulées. Ses « rouges » sont peut-être moins durs en vrai, s'il aime se promener.
- **6 heures d'un seul trait.** Un vrai joueur revient plusieurs jours : il reçoit un cadeau par jour (jour 2 : Fête de 3 min et coffre en pin). La carte ne compte que le cadeau du jour 1.
- **Le temps passé à ouvrir des coffres** dans l'arène n'est pas compté. C'est pourtant ce que fera un joueur qui a trop d'argent.
- **Monde vivant** (traces de pas, neige des sapins, fumée, 10 animations de PNJ) : présent dès l'arrivée, compté une seule fois. Il donne de la vie, pas de but.
- **La 1re heure est peut-être trop verte** : la règle compte chaque étoile et chaque branche de l'arbre comme une nouveauté.
- Je n'ai trouvé **aucun compte rendu écrit des tests PS5 du 10/12** dans `docs/reports/`. J'ai utilisé les retours repris dans `DEROULE_15_MIN_2026-12-10.md`.

### 4.4 Les essais « et si » (contenu plus tôt)

Faits en mémoire, sans toucher à la Config (`--et-si` du script joint). Les contrôles officiels sont rejoués après chaque essai.

| Essai | Moyen | Rapide | Flâneur | Contrôles officiels |
|---|---|---|---|---|
| Aujourd'hui | École niv. 2 à 5 h 42 et 5 h 58 ; 1re boutique niv. 2 à 7 h 04 | 4 h 33 et 4 h 45 ; 5 h 30 | 7 h 31 et 7 h 54 ; 9 h 39 | 24/24 et tous |
| École niv. 2 au 25 000e client | 5 h 07 et 5 h 26 | 4 h 09 et 4 h 22 | 6 h 39 et 7 h 04 | **22/24** : emballement 1,156 pour 1,15 |
| École niv. 2 au 20 000e client | 4 h 31 et 4 h 51 | 3 h 42 et 3 h 58 | 5 h 46 et 6 h 13 | **22/24** : 1,163 pour 1,15 |
| + Hôtel niv. 2 au 30 000e client | hôtel 5 h 58 et 6 h 34 | 4 h 45 et 5 h 12 | 7 h 54 et 8 h 44 | **22/24** : 1,187 ; petites améliorations finies 12 min plus tard |
| 3 boutiques niv. 2 au 20 000e client | 4 h 16 | 3 h 30 | 5 h 25 | **1 échec** : pic 1,21 (1,15 sans) |

Conclusion : avancer du contenu déjà fait est la piste la moins chère pour combler 4 h à 6 h, mais **aucun essai ne passe tel quel**. Il faut baisser un peu l'effet de ces étapes sur la recette, puis resimuler.

---

## 5. Questions pour la revue

1. **La courbe B avant le 26/12 ?** Elle est décidée (DEC-093) mais éteinte. Sans elle, l'argent fait ×4,9 entre 1 h et 6 h. On l'allume avant la sortie, ou on sort avec l'économie actuelle et on règle les prix des coffres (proposition 4.A) ?
2. **Que veut-on entre 4 h et 6 h ?** Avancer l'École niveau 2 et les boutiques niveau 2 (une demi-journée de réglage), allumer les soirs, les deux, ou laisser ainsi pour le lancement ?
3. **Le joueur rapide a tout fini vers 5 h.** Est-ce acceptable pour le 26/12 ? Si oui, que lui dit-on à ce moment-là ?
4. **Le début.** La grande réparation juste après Léa, et la Fête ×2 lancée au carnet : oui ou non ? (Questions déjà posées dans `DEROULE_15_MIN_2026-12-10.md`, encore ouvertes.)
5. **Les quêtes du jour** sont prévues au lancement (DEC-118) mais éteintes aujourd'hui : elles donneraient un but court pendant les trous. Sont-elles toujours dans le plan du 26/12 ?

---

## 6. Preuves

Exécuté le 2026-12-11, branche `prototype-d3`. Les 41 simulateurs ont tourné au commit `d3d9aa9` ; le script joint au commit `82c30ff` (entre les deux, aucun fichier `Config/Economy*` ni `tools/validation/` n'a changé).

| Commande (depuis la racine) | Sortie réelle |
|---|---|
| `py -3 -I -X utf8 docs/design/sources/carte_6_heures_2026-12-11.py` | Moyen : « carnet 11:01 ; décalage du simulateur long -100 s ; pastilles toutes achetées à 6 h 27 » ; « minutes par couleur sur 6 h : VERT 185 ; JAUNE 85 ; ORANGE 60 ; ROUGE 30 » ; « trous (orange ou rouge) : 4 h 15 → 4 h 30 (15 min, ORANGE) ; 4 h 45 → 6 h 00 (75 min, ROUGE) » ; « gagné en tout : 1 M€ 34:44 ; 5 M€ 1 h 21 ; 10 M€ 1 h 57 ; 25 M€ 3 h 11 ; 50 M€ 4 h 35 ; 100 M€ pas avant 6 h » ; « recette : 1 h 89 k€/min ; 3 h 234 k€/min ; 6 h 435 k€/min (× 4,9 entre 1 h et 6 h) » |
| même commande | Rapide : « trous (orange ou rouge) : 4 h 00 → 4 h 15 (15 min, ORANGE) ; 5 h 00 → 6 h 00 (60 min, ROUGE) ». Flâneur : « trous (orange ou rouge) : 4 h 00 → 4 h 30 (30 min, ROUGE) ; 5 h 00 → 5 h 30 (30 min, ROUGE) ; 5 h 45 → 6 h 00 (15 min, ROUGE) » ; « plus longs écarts entre deux nouveautés : 46 min (4 h 42 → 5 h 28) » |
| même commande | Coffres (moyen) : « aurore 1,20 M€ : en vente à 5 h 28 = 3,0 min de recette » ; « au nombre de minutes prévu […] : pin 0,83 min × 61 k€/min = 50 k€ ; alpin 2,5 min × 130 k€/min = 324 k€ ; sommet 7,4 min × 212 k€/min = 1,57 M€ ; aurore 20 min × 401 k€/min = 8,01 M€ » |
| même commande | Accueil (moyen) : « 370 s sans rien d'achetable avant le carnet ; par minute : 1:00 28 s, 2:00 29 s, 3:00 44 s, 4:00 44 s, 5:00 52 s, 6:00 52 s, 7:00 55 s, 9:00 16 s, 10:00 41 s » ; « minute la plus chargée 9:16 → 10:16 : 9 achats » |
| `… carte_6_heures_2026-12-11.py --md` | les 3 tableaux du §3, recopiés tels quels |
| `… carte_6_heures_2026-12-11.py --et-si` | le tableau du §4.4 |
| `py -3 -I -X utf8 tools/validation/economy_onboarding_sim.py` | « Résultat : TOUS LES CONTRÔLES PASSENT (28) » |
| `… economy_v1_content_sim.py` | « Rythme APRÈS : 316 achats de 25 min à 6 h 29 (améliorations finies) ; plus long écart sans aucun achat 3.9 min » ; « TOUS LES CONTRÔLES PASSENT (24/24) » |
| `… economy_grand_chalet_sim.py` | « [central, part 30 %] site découvert 34:00 ; 1er bloc 49:58 ; chalet complet 6 h 08 ; écart entre blocs moyen 32 min (min 30, max 33) » ; « [prudent, part 25 %] … écart entre blocs moyen 46 min (min 38, max 52) » ; 25/25 |
| `… economy_village_sim.py`, `economy_upgrades_sim.py`, `economy_evenings_sim.py`, `economy_chest_launch_sim.py`, `economy_daily_gifts_sim.py` | 28/28 ; 25/25 ; 11/11 (« S4. soirs : effet moyen <= +2,5 % de recette […] (+1.78%, …) ») ; 20/20 (« Courbe B : EconomyRenown.Enabled = false ; prix réellement en vigueur aujourd'hui : euros du palier 0 ») ; « 51/51 contrôles OK » |
| `… economy_accel_sim.py` | « TOUS LES CONTRÔLES PASSENT ». Repères en anciens euros (×100 à l'écran) : « 1 M€ gagné : ACTUELLE 6 h 40 ; B 1 h 22 », « 1 Md€ gagné : ACTUELLE — ; B 5 h 49 » |

**Contrôles en échec, déjà là avant ce travail** (je n'ai rien corrigé) :
- `economy_player_profiles_sim.py` : 34/35 (« L'hésitant (enfant) : au plus 60 s mortes sur 30 min » : 75 s).
- `economy_shop_v2_sim.py` : 56/57, « ÉCHEC K1 » : `Config/EconomyShop.luau` n'a plus les valeurs simulées (5 écarts).
- `economy_sim.py` : s'arrête (« ElementOrder introuvable dans Economy.luau »). Vieux simulateur du prototype.
- `docs/design/sources/deroule_15min_variantes_2026-12-10.py` ne tourne plus : le simulateur officiel de l'accueil a changé depuis. Les chiffres « P2 » du trou 5 sont donc à rejouer.
