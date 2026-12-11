# Carte des 6 heures (version 2 : jeu du lancement, avec la radio, l'affiche et m3)

Date : 2026-12-11. Auteur : game-economy-designer.
Statut : **généré**, simulateurs **exécutés localement**. Rien n'a été vu en jeu.
Version 1 (matin) : brouillon pour la revue avec le créateur. Version 2 (après-midi) : le jeu tel qu'il sortira si `Features.ItemsV7` est allumé en périmètre réduit (potions, aurore, radio, affiche). **Aucune valeur de Config n'est changée par cette version.**

La carte suit trois joueurs pendant 6 heures de jeu : le **rapide** (pressé), le **moyen** (central) et le **flâneur**.
Pour chaque moment, elle dit ce que fait le joueur, ce qu'il découvre, ce qu'il gagne, et s'il risque de s'ennuyer.

**Version 2 : ce qui est compté.** Économie actuelle (courbe B **éteinte**, `EconomyRenown.Enabled = false`), prix ×100 (DEC-126), petits décors retirés du début, et les décisions de la revue du 11/12 :
- École et boutiques niveau 2 au 20 000e client (DEC-136 point 1) ;
- Fête ×2 de 5 min du 1er cadeau lancée **à l'achat du carnet** (`Daily.FirstPartyAtNotebook`), plus pendant l'accueil ;
- soirs allumés (`Features.Evenings`) : +1,78 % de recette en moyenne ;
- quêtes du jour allumées (`Features.Quests`) : ouverture du tableau placée (e), quêtes elles-mêmes **non simulées** (récompenses en coffres, pas d'argent, DEC-090) ;
- **ItemsV7** : radio offerte au palier 2 (télésiège section 3) = +10 % ; affiche à son effet moyen du joueur très actif (+0,35 %, borne haute) ;
- **m3** : radio, affiche et soir aussi sur la nuit d'hôtel et l'hôte VIP (`CustomerSpend.ItemsFactor`, commit 4b96c37).

Le §1 et les essais du §4.4 sont ceux de la **version 1** (gardés pour l'historique). Les tableaux du §3 sont ceux de la **version 2**.

---

## 0. Version 2 en une page

### 0.1 Le joueur rapide finit-il toujours vers 5 h ?

**Oui.** Il finit le chalet et les petites améliorations à **4 h 56** dans le modèle, **≈ 4 h 46** au plus tôt (borne « boule de neige », voir 0.3). Avant : 5 h 12. Écart : 16 à 26 min plus tôt, soit « environ 5 h » comme validé. **Aucune correction proposée.**

Fins du contenu selon le scénario (sortie de `carte_6_heures_2026-12-11.py --comparer`) :

| Profil | Ce qui finit | Avant (v1 + DEC-136) | Fête au carnet + soirs | + radio et affiche, sans m3 | **Lancement (+ m3)** | Haut |
|---|---|---|---|---|---|---|
| Rapide | radio offerte | — | — | 26:01 | **26:01** | 26:03 |
| Rapide | grand chalet complet | 4 h 56 | 4 h 56 | 4 h 42 | **4 h 42** | 4 h 39 |
| Rapide | petites améliorations finies (« tout fini ») | 5 h 12 | 5 h 11 | 4 h 57 | **4 h 56** | 4 h 53 |
| Rapide | Hôtel niv. 2 (attend le 40 000e client) | 5 h 49 | 5 h 50 | 5 h 47 | **5 h 46** | 5 h 46 |
| Moyen | grand chalet complet | 6 h 07 | 6 h 05 | 5 h 47 | **5 h 47** | 5 h 42 |
| Moyen | petites améliorations finies | 6 h 27 | 6 h 25 | 6 h 06 | **6 h 05** | 6 h 01 |
| Flâneur | petites améliorations / chalet | 8 h 13 / 8 h 48 | 8 h 09 / 8 h 44 | 7 h 42 / 8 h 17 | **7 h 41 / 8 h 16** | 7 h 35 / 8 h 09 |
| Moyen | recette à 6 h | 435 k€/min | 441 k€/min | 484 k€/min | **487 k€/min** | 498 k€/min |

« Haut » = lancement + plafond du jour des bonus d'argent des coffres atteint (6 min de recette, BONUS_COFFRES §4 règle 3) + une affiche de plus (3 min), sur la même session : la borne haute réaliste d'un premier jour.

### 0.2 Couleurs de 3 h à 6 h (minutes)

| Profil | Avant | Lancement | Ce qui change |
|---|---|---|---|
| Rapide | vert 45, jaune 75, **rouge 60** | vert 30, jaune 75, **rouge 75** | Tout est fini 16 min plus tôt ; l'Hôtel niv. 2 reste à 5 h 26 et 5 h 46 (seuil de clients). Trou de **29 min sans achat** (4 h 56 → 5 h 26), 20 min avant. |
| Moyen | vert 30, jaune 120, orange 30 | vert 30, jaune 60, **orange 90** | Le contenu se tasse avant 5 h ; écarts de 28 min (4 h 47 → 5 h 16) et 22 min (3 h 53 → 4 h 15). |
| Flâneur | vert 30, jaune 90, orange 15, rouge 45 | vert 45, jaune 45, orange 15, rouge 75 | Écarts de 41, 39 et 35 min entre 3 h 40 et 5 h 43. |

Ces trous existaient déjà (§1.2) ; ItemsV7 les avance de 15 à 30 min sans en créer de nouveaux. Le mot de fin de Steve au chalet complet (`docs/narrative/MOT_DE_FIN_STEVE.md`) tombe maintenant vers **4 h 42** pour le rapide. Le coffre de l'aurore en vente (30 000e client) arrive à **4 h 23** (rapide) et **5 h 29** (moyen), à 2,0 et 2,7 min de recette : c'est un but pour l'heure creuse. Les quêtes du jour, allumées, ne sont pas dans les couleurs (non simulées) : elles donnent un but court dans ces trous.

### 0.3 Ce que vaut chaque effet

| Effet | Modèle | Sur la fin du rapide | Remarque |
|---|---|---|---|
| Fête ×2 au carnet (au lieu de pendant l'accueil) | ×2 pendant 300 s après le carnet | 0 min | Le carnet arrive plus tard (rapide 10:20 → 12:19, moyen 11:01 → 12:38) ; de 10:00 à 12:00, 52 à 54 s par minute sans rien d'achetable (moyen : 2 min jaunes dans la 1re heure). Décision déjà prise (option C) : signalé, pas tranché ici. |
| Soirs | ×1,0178 (15,1 % du temps, 17,8 % de violets) | −1 min | |
| Radio (palier 2, ×1,10) | dès le télésiège section 3 (26 min) | **−14 min** | Le modèle a une recette fixée par l'heure : il sous-estime l'effet. Avec la courbe B (recette pilotée par les achats), la radio raccourcit le contenu de 8,9 % (COFFRES_V7 §20.1) : rapide **≈ 4 h 46**, moyen ≈ 5 h 53. |
| Affiche (+0,35 % en moyenne) | borne haute, joueur très actif | < 1 min | Une 1re session de 6 h voit très rarement une affiche (coffre de Marcel : 1,9 %). |
| m3 (hôtel et VIP) | radio × affiche sur la part hôtel + VIP | **−1 min** | Part hôtel + VIP : 3 à 7 % de la recette (moyen 4,6 % à 4 h, flâneur 7,2 %) ; recette à 6 h +1 % (rapide 821 → 830 k€/min). |

### 0.4 Arbitrages de la version 2 (questions laissées ouvertes)

| Question | Réponse de l'économie | Où c'est écrit |
|---|---|---|
| Les passes Robux ×2 s'appliquent-ils à la nuit d'hôtel et à l'hôte VIP ? | **Oui pour le pass ×2 permanent** (« tes clients paient ×2, pour toujours ») ; **non pour les ×2 temporaires** (Fête, Coup de feu, boost gagné, ×2 du pack) sur ces deux recettes versées en un seul coup. | COFFRES_V7 §22 et §23 |
| La Grande Fête : 2 charges lancées ensemble ou une par une ? | **Une par une** (le code actuel) : 2 charges de Fête dans la réserve ; lancées d'affilée, elles font 6 min. | BONUS_COFFRES §4 règle 5, §11 |
| Le plafond ×2,40 avec les soirées | **Gardé**, et il couvre bien Fête × affiche × soir. | BONUS_COFFRES §11 ; contrôle A4b |
| Éclats de remplacement (chocolat 15, double chocolat 30, vitesse 5) | **Gardés** (même valeur que le bonus, contrôle B6). | BONUS_COFFRES §11 |
| Poids de `SummitNoCoupon` (Fête 34 %, Vitesse 44 %, 40 éclats 22 %) | **Gardés** (argent attendu 1,02 min comme avec le bon, valeur 11,5 % de l'objet, contrôle R5). | BONUS_COFFRES §11 |

---

## 1. Résumé de la version 1 (matin, avant la revue ; gardé pour l'historique)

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

## 3. Les tableaux (version 2, scénario « lancement »)

Sortie de `carte_6_heures_2026-12-11.py --md`, recopiée telle quelle.

[scénario « lancement »]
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
| 8:00 | achète : buvette, caisse, comptoir, skis neufs, poêle ; passe la cinématique, ouvre le cadeau ; 11 clients servis | cadeau du jour 1 : 2 000 €, Fête ×2 de 5 min gardée pour le carnet; buvette de Steve; niveau 5 : branche Remontées; comptoir de la buvette, page « Le flocon » | 8,5 k€/min · 53 k€ gagnés · niv. 5 | **VERT** : du neuf |
| 9:00 | achète : 2e guichet, location niv. 2 ; 11 clients servis | 2e guichet; location niveau 2 | 8,9 k€/min · 65 k€ gagnés · niv. 6 | **VERT** : du neuf |
| 10:00 | achète : garage, Venir 9 ; 11 clients servis | coffre de bienvenue de Marcel (Épique ou mieux), ouvert dans l'arène de glace (e); garage | 9,6 k€/min · 73 k€ gagnés · niv. 6 | **VERT** : du neuf |
| 11:00 | achète : terminal, dameuse ; 14 clients servis | la dameuse de Steve redémarre | 12 k€/min · 83 k€ gagnés · niv. 6 | **VERT** : du neuf |
| 12:00 | achète : Venir 10, carnet | niveau 7 : branche Restauration; carnet de Steve : menu Construire, chapitre 2, télésiège à poser; Fête ×2 de 5 min lancée à l'achat du carnet (cadeau du jour 1); enfant au forfait (1re fois possible dès 10 min, si le joueur est à l'arrêt) (e) | 33 k€/min · 110 k€ gagnés · niv. 8 | **VERT** : du neuf |
| 13:00 | 1 plaque ; 3 apparences ; 1 compétence | télésiège de Steve, section 1; 2e étoile (borne basse du vieux modèle) (e) | 44 k€/min · 147 k€ gagnés · niv. 9 | **VERT** : du neuf |
| 14:00 | 3 plaques ; 5 petites améliorations ; 3 apparences ; 2 compétences | 1er soir orangé : ciel orangé, clients +10 % pendant 3 min (un soir toutes les 20 min) (e); chamois sur la crête (dès que le joueur monte) (e); télésiège de Steve, section 2; petit endroit : casiers à skis; niveau 10 : branche Pistes; serveur de la buvette embauché | 46 k€/min · 192 k€ gagnés · niv. 10 | **VERT** : du neuf |
| 15:00 | 2 plaques ; 6 petites améliorations ; 2 apparences | 1re nuit au plus tard (cycle 15 min de jour, 5 de nuit, horloge du serveur) (e); petit endroit : coin photo; loueur embauché | 52 k€/min · 240 k€ gagnés · niv. 10 | **VERT** : du neuf |
| 16:00 | 1 plaque ; 5 petites améliorations ; 1 apparence ; vise « télésiège de Steve » (dans 9 min) | petit endroit : piste de luge; 3e étoile (e) | 54 k€/min · 293 k€ gagnés · niv. 10 | **VERT** : du neuf |
| 17:00 | 4 petites améliorations ; 1 apparence ; 1 compétence ; vise « télésiège de Steve » (dans 8 min) | — | 33 k€/min · 331 k€ gagnés · niv. 11 | **VERT** : du neuf il y a moins de 1 min |
| 18:00 | 3 petites améliorations ; 1 apparence ; 1 compétence ; vise « télésiège de Steve » (dans 7 min) | — | 35 k€/min · 365 k€ gagnés · niv. 12 | **VERT** : du neuf il y a moins de 2 min |
| 19:00 | 3 petites améliorations ; 1 apparence ; vise « télésiège de Steve » (dans 6 min) | 4e étoile (e) | 37 k€/min · 400 k€ gagnés · niv. 12 | **VERT** : du neuf |
| 20:00 | 3 petites améliorations ; vise « télésiège de Steve » (dans 5 min) | — | 38 k€/min · 438 k€ gagnés · niv. 12 | **VERT** : du neuf il y a moins de 1 min |
| 21:00 | 3 petites améliorations ; 1 apparence ; 1 compétence ; vise « télésiège de Steve » (dans 4 min) | navette « waouh » : 20 clients d'un coup, rafale de caisse, musique (e); niveau 13 : branche Équipe | 39 k€/min · 476 k€ gagnés · niv. 13 | **VERT** : du neuf |
| 22:00 | 3 petites améliorations ; 1 apparence ; vise « télésiège de Steve » (dans 3 min) | — | 38 k€/min · 515 k€ gagnés · niv. 13 | **VERT** : du neuf il y a moins de 2 min |
| 23:00 | 2 petites améliorations ; vise « télésiège de Steve » (dans 2 min) | — | 40 k€/min · 554 k€ gagnés · niv. 13 | **VERT** : du neuf il y a moins de 3 min |
| 24:00 | 2 petites améliorations ; vise « télésiège de Steve » (dans 1 min) | 5e étoile, la dernière (e) | 41 k€/min · 594 k€ gagnés · niv. 13 | **VERT** : du neuf |
| 25:00 | 1 apparence ; 1 compétence | — | 43 k€/min · 636 k€ gagnés · niv. 14 | **VERT** : du neuf il y a moins de 2 min |
| 26:00 | 1 plaque ; 3 petites améliorations ; vise « guichet niveau 2 » (dans 1 min) | tableau des quêtes du jour ouvert (3 quêtes, récompenses en coffres) (e); télésiège de Steve, section 3 : haut de la ligne, sentier du sommet, chapitre 3; palier 2 : la radio de la station est offerte, les clients paient +10 % | 49 k€/min · 684 k€ gagnés · niv. 14 | **VERT** : du neuf |
| 27:00 | 3 petites améliorations | — | 51 k€/min · 733 k€ gagnés · niv. 14 | **VERT** : du neuf il y a moins de 2 min |
| 28:00 | 3 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 11 min) | guichet niveau 2; téléski niveau 2 | 53 k€/min · 785 k€ gagnés · niv. 14 | **VERT** : du neuf |
| 29:00 | 2 petites améliorations ; 1 compétence ; vise « village : porte du village » (dans 10 min) | site secret du sommet découvert : chantier du grand chalet | 55 k€/min · 839 k€ gagnés · niv. 15 | **VERT** : du neuf |
| 30:00 | 2 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 9 min) | — | 57 k€/min · 894 k€ gagnés · niv. 15 | **VERT** : du neuf il y a moins de 1 min |
| 31:00 | 2 petites améliorations ; 1 compétence ; vise « village : porte du village » (dans 8 min) | niveau 16 : branche Fêtes | 59 k€/min · 952 k€ gagnés · niv. 16 | **VERT** : du neuf |
| 32:00 | 2 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 7 min) | 1er million d'euros gagné : petite fête | 61 k€/min · 1,01 M€ gagnés · niv. 16 | **VERT** : du neuf |
| 33:00 | 2 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 6 min) | 1re note du Guide des Neiges, chapitre 4 (e) | 63 k€/min · 1,07 M€ gagnés · niv. 16 | **VERT** : du neuf |
| 34:00 | 2 petites améliorations ; vise « village : porte du village » (dans 5 min) | — | 65 k€/min · 1,14 M€ gagnés · niv. 16 | **VERT** : du neuf il y a moins de 2 min |
| 35:00 | 2 petites améliorations ; 1 apparence ; 1 compétence ; vise « village : porte du village » (dans 4 min) | — | 67 k€/min · 1,20 M€ gagnés · niv. 17 | **VERT** : du neuf il y a moins de 2 min |
| 36:00 | 2 petites améliorations ; 1 apparence ; 1 compétence ; vise « village : porte du village » (dans 3 min) | — | 69 k€/min · 1,27 M€ gagnés · niv. 18 | **VERT** : du neuf il y a moins de 4 min |
| 37:00 | 2 petites améliorations ; vise « village : porte du village » (dans 2 min) | — | 71 k€/min · 1,34 M€ gagnés · niv. 18 | **VERT** : du neuf il y a moins de 4 min |
| 38:00 | 2 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 1 min) | — | 73 k€/min · 1,41 M€ gagnés · niv. 18 | **VERT** : du neuf il y a moins de 6 min |
| 39:00 | 1 achat au village ; 1 petite amélioration ; 1 compétence | village de montagne débloqué (1 000e client) ; coffre en pin en vente | 75 k€/min · 1,49 M€ gagnés · niv. 19 | **VERT** : du neuf |
| 40:00 | 1 achat au village ; 1 petite amélioration ; 1 apparence | village : porte du village | 77 k€/min · 1,56 M€ gagnés · niv. 19 | **VERT** : du neuf |
| 41:00 | 1 achat au village ; 1 petite amélioration ; vise « village : boutique (souvenirs) » (dans 2 min) | village : gare : quai et abri | 79 k€/min · 1,64 M€ gagnés · niv. 19 | **VERT** : du neuf |
| 42:00 | 1 petite amélioration | — | 81 k€/min · 1,72 M€ gagnés · niv. 19 | **VERT** : du neuf il y a moins de 1 min |
| 43:00 | 1 achat au village ; 1 petite amélioration ; 1 apparence ; 2 compétences | niveau 20 : branche Réputation; village : boutique (souvenirs) | 83 k€/min · 1,80 M€ gagnés · niv. 20 | **VERT** : du neuf |
| 44:00 | 1 bloc du grand chalet ; 1 petite amélioration ; vise « village : chalet d'hôtes 1 » (dans 1 min) | grand chalet : fondations en pierre | 85 k€/min · 1,88 M€ gagnés · niv. 20 | **VERT** : du neuf |
| 45:00 | 1 petite amélioration | — | 87 k€/min · 1,97 M€ gagnés · niv. 20 | **VERT** : du neuf il y a moins de 2 min |
| 46:00 | 1 achat au village ; 1 petite amélioration ; 1 apparence ; 1 compétence ; vise « village : café du village » (dans 2 min) | village : chalet d'hôtes 1 | 89 k€/min · 2,06 M€ gagnés · niv. 21 | **VERT** : du neuf |
| 47:00 | 1 petite amélioration ; vise « village : café du village » (dans 1 min) | — | 91 k€/min · 2,15 M€ gagnés · niv. 21 | **VERT** : du neuf il y a moins de 2 min |
| 48:00 | 1 petite amélioration ; 1 compétence | — | 93 k€/min · 2,24 M€ gagnés · niv. 22 | **VERT** : du neuf il y a moins de 3 min |
| 49:00 | 1 achat au village ; 1 petite amélioration ; 1 apparence ; 1 compétence ; vise « village : poste de secours » (dans 2 min) | village : café du village | 95 k€/min · 2,34 M€ gagnés · niv. 23 | **VERT** : du neuf |
| 50:00 | vise « village : poste de secours » (dans 1 min) | — | 97 k€/min · 2,43 M€ gagnés · niv. 23 | **VERT** : du neuf il y a moins de 2 min |
| 51:00 | encaisse, se promène | 2 flocons au Guide des Neiges (e) | 100 k€/min · 2,53 M€ gagnés · niv. 23 | **VERT** : du neuf |
| 52:00 | 1 achat au village ; 1 petite amélioration ; vise « village : fontaine gelée » (dans 2 min) | village : poste de secours | 102 k€/min · 2,63 M€ gagnés · niv. 23 | **VERT** : du neuf |
| 53:00 | 1 apparence ; 1 compétence ; vise « village : fontaine gelée » (dans 1 min) | — | 104 k€/min · 2,73 M€ gagnés · niv. 24 | **VERT** : du neuf il y a moins de 2 min |
| 54:00 | encaisse, se promène | — | 106 k€/min · 2,84 M€ gagnés · niv. 24 | **VERT** : du neuf il y a moins de 3 min |
| 55:00 | 1 achat au village ; 1 petite amélioration | village : fontaine gelée | 108 k€/min · 2,95 M€ gagnés · niv. 24 | **VERT** : du neuf |
| 56:00 | 1 étape de bâtiment ; 1 compétence ; vise « village : patinoire » (dans 5 min) | École : terrain des débutants et tapis | 110 k€/min · 3,05 M€ gagnés · niv. 25 | **VERT** : du neuf |
| 57:00 | 1 petite amélioration ; 1 apparence ; vise « village : patinoire » (dans 4 min) | — | 112 k€/min · 3,17 M€ gagnés · niv. 25 | **VERT** : du neuf il y a moins de 1 min |
| 58:00 | 1 achat au village ; vise « village : patinoire » (dans 3 min) | — | 114 k€/min · 3,28 M€ gagnés · niv. 25 | **VERT** : du neuf il y a moins de 2 min |
| 59:00 | 1 compétence ; vise « village : patinoire » (dans 2 min) | — | 116 k€/min · 3,39 M€ gagnés · niv. 26 | **VERT** : du neuf il y a moins de 3 min |
| **1 h à 3 h, par 5 min** | | | | |
| 1 h 00 – 1 h 05 | 1 plaque ; 1 achat au village ; 1 petite amélioration ; 1 apparence ; 2 compétences ; vise « École : chalet de l'école » (dans 2 min) | village : patinoire : glace et bordures; petit endroit : stand de vin chaud | 127 k€/min · 4,00 M€ gagnés · niv. 28 | **VERT** : du neuf |
| 1 h 05 – 1 h 10 | 1 étape de bâtiment ; 1 achat au village ; 2 petites améliorations ; 1 apparence ; 3 compétences ; vise « grand chalet : plancher et charpente » (dans 1 min) | École : chalet de l'école | 138 k€/min · 4,67 M€ gagnés · niv. 30 | **VERT** : du neuf |
| 1 h 10 – 1 h 15 | 1 bloc du grand chalet ; 2 achats au village ; 3 petites améliorations ; 1 apparence ; 2 compétences ; vise « village : restaurant » (dans 4 min) | grand chalet : plancher et charpente; village : grand sapin illuminé | 149 k€/min · 5,38 M€ gagnés · niv. 32 | **VERT** : du neuf |
| 1 h 15 – 1 h 20 | 1 étape de bâtiment ; 1 achat au village ; 2 petites améliorations ; 1 compétence ; vise « Cabane : plateforme et échelle » (dans 5 min) | village : restaurant : salle et cuisine; École : enseigne, moniteurs, 1er cours; 3 flocons (e) | 159 k€/min · 6,15 M€ gagnés · niv. 34 | **VERT** : du neuf |
| 1 h 20 – 1 h 25 | 1 achat au village ; 4 petites améliorations ; 1 apparence ; 2 compétences | signature de la branche Accueil | 170 k€/min · 6,98 M€ gagnés · niv. 36 | **VERT** : du neuf |
| 1 h 25 – 1 h 30 | 2 étapes de bâtiment ; 1 achat au village ; 5 petites améliorations ; vise « Bar d'altitude : chalet » (dans 4 min) | Cabane : plateforme et échelle; coffre alpin en vente (4 000e client); Bar d'altitude : terrasse et comptoir | 181 k€/min · 7,86 M€ gagnés · niv. 37 | **VERT** : du neuf |
| 1 h 30 – 1 h 35 | 1 étape de bâtiment ; 1 achat au village ; 4 petites améliorations ; 2 compétences | signature de la branche Remontées; Bar d'altitude : chalet, poêle, ouverture; village : auberge : rez et premières chambres | 193 k€/min · 8,79 M€ gagnés · niv. 39 | **VERT** : du neuf |
| 1 h 35 – 1 h 40 | 1 bloc du grand chalet ; 1 achat au village ; 4 petites améliorations ; 2 compétences ; vise « Cabane : cabane » (dans 1 min) | grand chalet : murs du rez-de-chaussée et entrée; signature de la branche Pistes; village : kiosque à musique | 204 k€/min · 9,78 M€ gagnés · niv. 41 | **VERT** : du neuf |
| 1 h 40 – 1 h 45 | 1 étape de bâtiment ; 8 petites améliorations ; 1 compétence ; vise « Hôtel : fondations et rez » (dans 10 min) | Cabane : cabane, toit et lanterne; chapitre 5 (e); signature de la branche Restauration | 215 k€/min · 10,83 M€ gagnés · niv. 43 | **VERT** : du neuf |
| 1 h 45 – 1 h 50 | 1 achat au village ; 5 petites améliorations ; 1 compétence ; vise « Hôtel : fondations et rez » (dans 5 min) | 4 flocons (e) | 226 k€/min · 11,93 M€ gagnés · niv. 45 | **VERT** : du neuf |
| 1 h 50 – 1 h 55 | 1 achat au village ; 4 petites améliorations ; 2 compétences | 1er soir violet : clients +20 %, chance de variantes +75 % (1 soir sur 5,6) (e); signature de la branche Équipe | 237 k€/min · 13,09 M€ gagnés · niv. 47 | **VERT** : du neuf |
| 1 h 55 – 2 h 00 | 1 bloc du grand chalet ; 1 étape de bâtiment ; 1 achat au village ; 3 petites améliorations ; vise « Hôtel : étages et balcons » (dans 5 min) | Hôtel : fondations et rez; grand chalet : terrasse et belvédère | 249 k€/min · 14,30 M€ gagnés · niv. 48 | **VERT** : du neuf |
| 2 h 00 – 2 h 05 | 1 achat au village ; 4 petites améliorations ; 3 compétences | signature de la branche Fêtes; signature de la branche Réputation | 260 k€/min · 15,58 M€ gagnés · niv. 51 | **VERT** : du neuf |
| 2 h 05 – 2 h 10 | 1 étape de bâtiment ; 1 achat au village ; 3 petites améliorations ; 1 compétence ; vise « village : village d'igloos » (dans 3 min) | Hôtel : étages et balcons; village : éclairage de la grand-rue | 272 k€/min · 16,91 M€ gagnés · niv. 52 | **VERT** : du neuf |
| 2 h 10 – 2 h 15 | 1 achat au village ; 4 petites améliorations ; 4 compétences ; vise « Hôtel : toit » (dans 3 min) | village : village d'igloos : 3 igloos | 283 k€/min · 18,29 M€ gagnés · niv. 55 | **VERT** : du neuf |
| 2 h 15 – 2 h 20 | 1 étape de bâtiment ; 1 achat au village ; 4 petites améliorations ; 1 compétence ; vise « grand chalet : étages et balcons » (dans 4 min) | Hôtel : toit, enseigne, 1re nuit; chapitre 6 ; coffre du sommet en vente (e) | 294 k€/min · 19,74 M€ gagnés · niv. 56 | **VERT** : du neuf |
| 2 h 20 – 2 h 25 | 1 bloc du grand chalet ; 7 petites améliorations ; 2 compétences | grand chalet : étages et balcons | 306 k€/min · 21,24 M€ gagnés · niv. 58 | **VERT** : du neuf |
| 2 h 25 – 2 h 30 | 1 achat au village ; 9 petites améliorations ; 4 compétences ; vise « lotissement 1 : 6 maisons sortent de la neige » (dans 4 min) | village : auberge : toit, enseigne et lumières (village complet) | 317 k€/min · 22,79 M€ gagnés · niv. 61 | **VERT** : du neuf |
| 2 h 30 – 2 h 35 | 1 lotissement ; 9 petites améliorations ; 1 compétence ; vise « grand chalet : toit enneigé » (dans 13 min) | chapitre 7 (Lina, la nuit) (e); lotissement 1 : 6 maisons sortent de la neige | 329 k€/min · 24,41 M€ gagnés · niv. 62 | **VERT** : du neuf |
| 2 h 35 – 2 h 40 | 8 petites améliorations ; 2 compétences ; vise « grand chalet : toit enneigé » (dans 8 min) | — | 341 k€/min · 26,09 M€ gagnés · niv. 64 | **VERT** : du neuf il y a moins de 6 min |
| 2 h 40 – 2 h 45 | 7 petites améliorations ; 2 compétences ; vise « grand chalet : toit enneigé » (dans 3 min) | 5 flocons, le maximum (e) | 352 k€/min · 27,82 M€ gagnés · niv. 66 | **JAUNE** : 10 min sans rien de neuf |
| 2 h 45 – 2 h 50 | 1 bloc du grand chalet ; 1 lotissement ; 6 petites améliorations ; 2 compétences ; vise « village : 1er commerce qui monte de niveau (Cafe2) » (dans 12 min) | grand chalet : toit enneigé | 364 k€/min · 29,61 M€ gagnés · niv. 68 | **VERT** : du neuf |
| 2 h 50 – 2 h 55 | 6 petites améliorations ; 3 compétences ; vise « village : 1er commerce qui monte de niveau (Cafe2) » (dans 7 min) | — | 376 k€/min · 31,46 M€ gagnés · niv. 70 | **VERT** : du neuf il y a moins de 7 min |
| 2 h 55 – 3 h 00 | 6 petites améliorations ; 2 compétences ; vise « village : 1er commerce qui monte de niveau (Cafe2) » (dans 2 min) | — | 388 k€/min · 33,37 M€ gagnés · niv. 72 | **JAUNE** : 12 min sans rien de neuf |
| **3 h à 6 h, par 15 min** | | | | |
| 3 h 00 – 3 h 15 | 1 bloc du grand chalet ; 1 achat au village ; 1 lotissement ; 15 petites améliorations ; 5 compétences ; vise « grand chalet : deux cheminées de pierre » (dans 19 min) | village : 1er commerce qui monte de niveau (Cafe2); grand chalet : bain nordique; guichet niveau 3; téléski niveau 3 | 423 k€/min · 39,46 M€ gagnés · niv. 77 | **JAUNE** : 14 min sans rien de neuf |
| 3 h 15 – 3 h 30 | 1 lotissement ; 13 petites améliorations ; 6 compétences ; vise « grand chalet : deux cheminées de pierre » (dans 4 min) | — | 459 k€/min · 46,08 M€ gagnés · niv. 82 | **JAUNE** : 17 min sans rien de neuf |
| 3 h 30 – 3 h 45 | 1 bloc du grand chalet ; 1 étape de bâtiment ; 3 achats au village ; 1 lotissement ; 9 petites améliorations ; 5 compétences ; vise « École niv. 2 : club des moniteurs » (dans 10 min) | fin du chapitre 7 : fin de l'histoire de la V1 (e); grand chalet : deux cheminées de pierre; École niv. 2 : 2e tapis et jardin des neiges | 496 k€/min · 53,24 M€ gagnés · niv. 87 | **JAUNE** : 20 min sans rien de neuf |
| 3 h 45 – 4 h 00 | 1 bloc du grand chalet ; 1 étape de bâtiment ; 9 petites améliorations ; 7 compétences ; vise « grand chalet : grande baie vitrée et lumières » (dans 20 min) | École niv. 2 : club des moniteurs; grand chalet : salon (intérieur du rez) | 532 k€/min · 60,95 M€ gagnés · niv. 93 | **JAUNE** : 14 min sans rien de neuf |
| 4 h 00 – 4 h 15 | 1 lotissement ; 9 petites améliorations ; 5 compétences ; vise « grand chalet : grande baie vitrée et lumières » (dans 5 min) | « game changer » de la branche Accueil | 569 k€/min · 69,20 M€ gagnés · niv. 99 | **JAUNE** : 16 min sans rien de neuf |
| 4 h 15 – 4 h 30 | 1 bloc du grand chalet ; 9 petites améliorations ; 4 compétences ; vise « grand chalet : mezzanine et suite vip (chalet complet) » (dans 13 min) | « game changer » de la branche Remontées; grand chalet : grande baie vitrée et lumières; « game changer » de la branche Pistes; coffre de l'aurore en vente (30 000e client) | 606 k€/min · 78,01 M€ gagnés · niv. 104 | **VERT** : du neuf |
| 4 h 30 – 4 h 45 | 1 bloc du grand chalet ; 8 petites améliorations ; 4 compétences ; vise « guichet niveau 4 » (dans 7 min) | « game changer » de la branche Restauration; « game changer » de la branche Équipe; grand chalet : mezzanine et suite vip (chalet complet) | 642 k€/min · 87,37 M€ gagnés · niv. 109 | **VERT** : du neuf |
| 4 h 45 – 5 h 00 | 6 petites améliorations ; 5 compétences ; vise « Hôtel niv. 2 : aile des suites » (dans 26 min) | « game changer » de la branche Fêtes; guichet niveau 4; « game changer » de la branche Réputation; téléski niveau 4 | 680 k€/min · 97,29 M€ gagnés · niv. 115 | **ROUGE** : du neuf ; 29,3 min sans aucun achat |
| 5 h 00 – 5 h 15 | 6 compétences ; vise « Hôtel niv. 2 : aile des suites » (dans 11 min) | — | 717 k€/min · 107,76 M€ gagnés · niv. 120 | **ROUGE** : 21 min sans rien de neuf ; 0 achats par heure (cible 24) ; 29,3 min sans aucun achat |
| 5 h 15 – 5 h 30 | 1 étape de bâtiment ; 6 compétences ; vise « Hôtel niv. 2 : spa et salon panoramique » (dans 17 min) | Hôtel niv. 2 : aile des suites | 755 k€/min · 118,80 M€ gagnés · niv. 126 | **ROUGE** : 32 min sans rien de neuf ; 4 achats par heure (cible 24) ; 29,3 min sans aucun achat |
| 5 h 30 – 5 h 45 | 6 compétences ; vise « Hôtel niv. 2 : spa et salon panoramique » (dans 2 min) | — | 792 k€/min · 130,40 M€ gagnés · niv. 131 | **ROUGE** : 19 min sans rien de neuf ; 0 achats par heure (cible 24) ; 20,8 min sans aucun achat |
| 5 h 45 – 6 h 00 | 1 étape de bâtiment ; 1 achat au village ; 6 compétences | Hôtel niv. 2 : spa et salon panoramique | 830 k€/min · 142,56 M€ gagnés · niv. 137 | **ROUGE** : 21 min sans rien de neuf ; 8 achats par heure (cible 24) ; 20,8 min sans aucun achat |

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
| 9:00 | achète : buvette, caisse, comptoir, skis neufs, poêle, 2e guichet ; regarde « L'héritage », puis ouvre le cadeau ; 11 clients servis | cadeau du jour 1 : 2 000 €, Fête ×2 de 5 min gardée pour le carnet; buvette de Steve; niveau 5 : branche Remontées; comptoir de la buvette, page « Le flocon »; 2e guichet | 8,4 k€/min · 60 k€ gagnés · niv. 6 | **VERT** : du neuf ; beaucoup de choses à la fois |
| 10:00 | achète : location niv. 2, garage ; 11 clients servis | coffre de bienvenue de Marcel (Épique ou mieux), ouvert dans l'arène de glace (e); location niveau 2; garage | 9,1 k€/min · 69 k€ gagnés · niv. 6 | **VERT** : du neuf |
| 11:00 | achète : Venir 9, terminal ; 13 clients servis | — | 11 k€/min · 78 k€ gagnés · niv. 6 | **VERT** : du neuf il y a moins de 1 min |
| 12:00 | achète : dameuse, Venir 10, carnet | la dameuse de Steve redémarre; enfant au forfait (1re fois possible dès 10 min, si le joueur est à l'arrêt) (e); niveau 7 : branche Restauration; carnet de Steve : menu Construire, chapitre 2, télésiège à poser; Fête ×2 de 5 min lancée à l'achat du carnet (cadeau du jour 1) | 33 k€/min · 100 k€ gagnés · niv. 8 | **VERT** : du neuf |
| 13:00 | 1 plaque ; 3 apparences ; 1 compétence | télésiège de Steve, section 1; 2e étoile (borne basse du vieux modèle) (e) | 44 k€/min · 134 k€ gagnés · niv. 9 | **VERT** : du neuf |
| 14:00 | 2 plaques ; 3 petites améliorations ; 3 apparences ; 2 compétences | 1er soir orangé : ciel orangé, clients +10 % pendant 3 min (un soir toutes les 20 min) (e); chamois sur la crête (dès que le joueur monte) (e); télésiège de Steve, section 2; petit endroit : casiers à skis; niveau 10 : branche Pistes | 46 k€/min · 178 k€ gagnés · niv. 10 | **VERT** : du neuf |
| 15:00 | 3 plaques ; 5 petites améliorations ; 2 apparences ; vise « petit endroit : piste de luge » (dans 1 min) | serveur de la buvette embauché; 1re nuit au plus tard (cycle 15 min de jour, 5 de nuit, horloge du serveur) (e); petit endroit : coin photo; loueur embauché | 52 k€/min · 224 k€ gagnés · niv. 10 | **VERT** : du neuf |
| 16:00 | 7 petites améliorations ; 2 apparences | 3e étoile (e) | 54 k€/min · 276 k€ gagnés · niv. 10 | **VERT** : du neuf |
| 17:00 | 1 plaque ; 4 petites améliorations ; 1 apparence ; 1 compétence ; vise « télésiège de Steve » (dans 8 min) | petit endroit : piste de luge | 33 k€/min · 321 k€ gagnés · niv. 11 | **VERT** : du neuf |
| 18:00 | 3 petites améliorations ; 1 apparence ; 1 compétence ; vise « télésiège de Steve » (dans 7 min) | — | 35 k€/min · 354 k€ gagnés · niv. 12 | **VERT** : du neuf il y a moins de 2 min |
| 19:00 | 3 petites améliorations ; 1 apparence ; vise « télésiège de Steve » (dans 6 min) | 4e étoile (e) | 37 k€/min · 389 k€ gagnés · niv. 12 | **VERT** : du neuf |
| 20:00 | 3 petites améliorations ; vise « télésiège de Steve » (dans 5 min) | — | 38 k€/min · 426 k€ gagnés · niv. 12 | **VERT** : du neuf il y a moins de 1 min |
| 21:00 | 3 petites améliorations ; 1 apparence ; 1 compétence ; vise « télésiège de Steve » (dans 4 min) | navette « waouh » : 20 clients d'un coup, rafale de caisse, musique (e); niveau 13 : branche Équipe | 39 k€/min · 464 k€ gagnés · niv. 13 | **VERT** : du neuf |
| 22:00 | 3 petites améliorations ; vise « télésiège de Steve » (dans 3 min) | — | 38 k€/min · 503 k€ gagnés · niv. 13 | **VERT** : du neuf il y a moins de 1 min |
| 23:00 | 3 petites améliorations ; 1 apparence ; vise « télésiège de Steve » (dans 2 min) | — | 40 k€/min · 542 k€ gagnés · niv. 13 | **VERT** : du neuf il y a moins de 2 min |
| 24:00 | 2 petites améliorations ; vise « télésiège de Steve » (dans 1 min) | 5e étoile, la dernière (e) | 40 k€/min · 582 k€ gagnés · niv. 13 | **VERT** : du neuf |
| 25:00 | 1 apparence | — | 42 k€/min · 623 k€ gagnés · niv. 13 | **VERT** : du neuf il y a moins de 2 min |
| 26:00 | 1 plaque ; 2 petites améliorations ; 1 compétence ; vise « guichet niveau 2 » (dans 2 min) | tableau des quêtes du jour ouvert (3 quêtes, récompenses en coffres) (e); télésiège de Steve, section 3 : haut de la ligne, sentier du sommet, chapitre 3; palier 2 : la radio de la station est offerte, les clients paient +10 % | 47 k€/min · 668 k€ gagnés · niv. 14 | **VERT** : du neuf |
| 27:00 | 3 petites améliorations | — | 49 k€/min · 716 k€ gagnés · niv. 14 | **VERT** : du neuf il y a moins de 2 min |
| 28:00 | 3 petites améliorations ; 1 apparence | guichet niveau 2 | 51 k€/min · 766 k€ gagnés · niv. 14 | **VERT** : du neuf |
| 29:00 | 3 petites améliorations ; vise « village : porte du village » (dans 11 min) | téléski niveau 2 | 52 k€/min · 817 k€ gagnés · niv. 14 | **VERT** : du neuf |
| 30:00 | 2 petites améliorations ; 1 apparence ; 1 compétence ; vise « village : porte du village » (dans 10 min) | — | 54 k€/min · 870 k€ gagnés · niv. 15 | **VERT** : du neuf il y a moins de 2 min |
| 31:00 | 3 petites améliorations ; vise « village : porte du village » (dans 9 min) | — | 55 k€/min · 924 k€ gagnés · niv. 15 | **VERT** : du neuf il y a moins de 3 min |
| 32:00 | 3 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 8 min) | — | 57 k€/min · 980 k€ gagnés · niv. 15 | **VERT** : du neuf il y a moins de 4 min |
| 33:00 | 2 petites améliorations ; 1 compétence ; vise « village : porte du village » (dans 7 min) | niveau 16 : branche Fêtes; 1er million d'euros gagné : petite fête; 1re note du Guide des Neiges, chapitre 4 (e); site secret du sommet découvert : chantier du grand chalet | 58 k€/min · 1,04 M€ gagnés · niv. 16 | **VERT** : du neuf |
| 34:00 | 2 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 6 min) | — | 60 k€/min · 1,10 M€ gagnés · niv. 16 | **VERT** : du neuf il y a moins de 1 min |
| 35:00 | 2 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 5 min) | — | 61 k€/min · 1,16 M€ gagnés · niv. 16 | **VERT** : du neuf il y a moins de 2 min |
| 36:00 | 2 petites améliorations ; 1 compétence ; vise « village : porte du village » (dans 4 min) | — | 63 k€/min · 1,22 M€ gagnés · niv. 17 | **VERT** : du neuf il y a moins de 3 min |
| 37:00 | 1 petite amélioration ; 1 apparence ; vise « village : porte du village » (dans 3 min) | — | 64 k€/min · 1,28 M€ gagnés · niv. 17 | **VERT** : du neuf il y a moins de 4 min |
| 38:00 | 2 petites améliorations ; vise « village : porte du village » (dans 2 min) | — | 66 k€/min · 1,35 M€ gagnés · niv. 17 | **VERT** : du neuf il y a moins de 5 min |
| 39:00 | 2 petites améliorations ; 1 apparence ; 1 compétence ; vise « village : porte du village » (dans 1 min) | — | 67 k€/min · 1,42 M€ gagnés · niv. 18 | **JAUNE** : 6 min sans rien de neuf |
| 40:00 | 1 achat au village ; 1 petite amélioration | village de montagne débloqué (1 000e client) ; coffre en pin en vente | 69 k€/min · 1,48 M€ gagnés · niv. 18 | **JAUNE** : 6 min sans rien de neuf |
| 41:00 | 1 achat au village ; 1 petite amélioration | village : porte du village | 70 k€/min · 1,55 M€ gagnés · niv. 18 | **VERT** : du neuf |
| 42:00 | 1 apparence ; 1 compétence | — | 72 k€/min · 1,62 M€ gagnés · niv. 19 | **VERT** : du neuf il y a moins de 2 min |
| 43:00 | 1 achat au village ; 1 petite amélioration ; vise « village : boutique (souvenirs) » (dans 1 min) | village : gare : quai et abri | 73 k€/min · 1,70 M€ gagnés · niv. 19 | **VERT** : du neuf |
| 44:00 | 1 petite amélioration ; 1 apparence | — | 75 k€/min · 1,77 M€ gagnés · niv. 19 | **VERT** : du neuf il y a moins de 2 min |
| 45:00 | 1 achat au village ; 1 petite amélioration ; vise « village : chalet d'hôtes 1 » (dans 2 min) | village : boutique (souvenirs) | 76 k€/min · 1,85 M€ gagnés · niv. 19 | **VERT** : du neuf |
| 46:00 | 1 petite amélioration ; vise « village : chalet d'hôtes 1 » (dans 1 min) | — | 78 k€/min · 1,92 M€ gagnés · niv. 19 | **VERT** : du neuf il y a moins de 2 min |
| 47:00 | 1 petite amélioration ; 2 compétences | niveau 20 : branche Réputation | 79 k€/min · 2,00 M€ gagnés · niv. 20 | **VERT** : du neuf |
| 48:00 | 1 bloc du grand chalet ; 1 achat au village ; 1 petite amélioration ; 1 apparence ; vise « village : café du village » (dans 2 min) | village : chalet d'hôtes 1; grand chalet : fondations en pierre | 81 k€/min · 2,08 M€ gagnés · niv. 20 | **VERT** : du neuf |
| 49:00 | 1 petite amélioration ; 1 compétence ; vise « village : café du village » (dans 1 min) | — | 82 k€/min · 2,17 M€ gagnés · niv. 21 | **VERT** : du neuf il y a moins de 2 min |
| 50:00 | encaisse, se promène | — | 84 k€/min · 2,25 M€ gagnés · niv. 21 | **VERT** : du neuf il y a moins de 3 min |
| 51:00 | 1 achat au village ; 1 petite amélioration ; 1 apparence ; vise « village : poste de secours » (dans 2 min) | village : café du village; 2 flocons au Guide des Neiges (e) | 85 k€/min · 2,33 M€ gagnés · niv. 21 | **VERT** : du neuf |
| 52:00 | 1 compétence ; vise « village : poste de secours » (dans 1 min) | — | 87 k€/min · 2,42 M€ gagnés · niv. 22 | **VERT** : du neuf il y a moins de 2 min |
| 53:00 | 1 petite amélioration | — | 88 k€/min · 2,51 M€ gagnés · niv. 22 | **VERT** : du neuf il y a moins de 2 min |
| 54:00 | 1 achat au village ; vise « village : fontaine gelée » (dans 3 min) | village : poste de secours | 90 k€/min · 2,60 M€ gagnés · niv. 22 | **VERT** : du neuf |
| 55:00 | vise « village : fontaine gelée » (dans 2 min) | — | 91 k€/min · 2,69 M€ gagnés · niv. 22 | **VERT** : du neuf il y a moins de 2 min |
| 56:00 | 1 petite amélioration ; 1 apparence ; 1 compétence | — | 93 k€/min · 2,78 M€ gagnés · niv. 23 | **VERT** : du neuf il y a moins de 3 min |
| 57:00 | 1 achat au village ; vise « École : terrain des débutants et tapis » (dans 2 min) | village : fontaine gelée | 94 k€/min · 2,87 M€ gagnés · niv. 23 | **VERT** : du neuf |
| 58:00 | 1 compétence | — | 96 k€/min · 2,97 M€ gagnés · niv. 24 | **VERT** : du neuf il y a moins de 1 min |
| 59:00 | 1 étape de bâtiment | École : terrain des débutants et tapis | 97 k€/min · 3,06 M€ gagnés · niv. 24 | **VERT** : du neuf |
| **1 h à 3 h, par 5 min** | | | | |
| 1 h 00 – 1 h 05 | 1 plaque ; 1 achat au village ; 1 petite amélioration ; 1 apparence ; 2 compétences ; vise « village : patinoire » (dans 1 min) | petit endroit : stand de vin chaud | 104 k€/min · 3,57 M€ gagnés · niv. 26 | **VERT** : du neuf |
| 1 h 05 – 1 h 10 | 1 achat au village ; 2 petites améliorations ; 1 apparence ; 1 compétence ; vise « École : chalet de l'école » (dans 2 min) | village : patinoire : glace et bordures | 112 k€/min · 4,11 M€ gagnés · niv. 27 | **VERT** : du neuf |
| 1 h 10 – 1 h 15 | 1 étape de bâtiment ; 1 achat au village ; 2 petites améliorations ; 1 apparence ; 2 compétences ; vise « grand chalet : plancher et charpente » (dans 3 min) | École : chalet de l'école | 119 k€/min · 4,68 M€ gagnés · niv. 29 | **VERT** : du neuf |
| 1 h 15 – 1 h 20 | 1 bloc du grand chalet ; 1 achat au village ; 1 petite amélioration ; 1 apparence ; 2 compétences | grand chalet : plancher et charpente; 3 flocons (e) | 126 k€/min · 5,29 M€ gagnés · niv. 30 | **VERT** : du neuf |
| 1 h 20 – 1 h 25 | 1 achat au village ; 2 petites améliorations ; 2 compétences | village : grand sapin illuminé | 133 k€/min · 5,94 M€ gagnés · niv. 32 | **VERT** : du neuf |
| 1 h 25 – 1 h 30 | 1 étape de bâtiment ; 1 achat au village ; 3 petites améliorations ; 1 apparence ; 1 compétence ; vise « Cabane : plateforme et échelle » (dans 3 min) | village : restaurant : salle et cuisine; École : enseigne, moniteurs, 1er cours | 140 k€/min · 6,62 M€ gagnés · niv. 33 | **VERT** : du neuf |
| 1 h 30 – 1 h 35 | 1 étape de bâtiment ; 1 achat au village ; 4 petites améliorations ; 1 compétence ; vise « Bar d'altitude : terrasse et comptoir » (dans 2 min) | Cabane : plateforme et échelle; coffre alpin en vente (4 000e client); signature de la branche Accueil | 147 k€/min · 7,34 M€ gagnés · niv. 35 | **VERT** : du neuf |
| 1 h 35 – 1 h 40 | 1 étape de bâtiment ; 1 achat au village ; 3 petites améliorations ; 1 compétence ; vise « Bar d'altitude : chalet » (dans 3 min) | Bar d'altitude : terrasse et comptoir | 154 k€/min · 8,09 M€ gagnés · niv. 36 | **VERT** : du neuf |
| 1 h 40 – 1 h 45 | 1 étape de bâtiment ; 1 achat au village ; 4 petites améliorations | Bar d'altitude : chalet, poêle, ouverture; village : auberge : rez et premières chambres | 161 k€/min · 8,88 M€ gagnés · niv. 37 | **VERT** : du neuf |
| 1 h 45 – 1 h 50 | 1 bloc du grand chalet ; 3 petites améliorations ; 2 compétences | signature de la branche Remontées; grand chalet : murs du rez-de-chaussée et entrée; 4 flocons (e) | 168 k€/min · 9,70 M€ gagnés · niv. 39 | **VERT** : du neuf |
| 1 h 50 – 1 h 55 | 1 étape de bâtiment ; 1 achat au village ; 6 petites améliorations ; 1 compétence ; vise « Hôtel : fondations et rez » (dans 15 min) | 1er soir violet : clients +20 %, chance de variantes +75 % (1 soir sur 5,6) (e); village : kiosque à musique; Cabane : cabane, toit et lanterne; chapitre 5 (e); signature de la branche Pistes | 174 k€/min · 10,55 M€ gagnés · niv. 40 | **VERT** : du neuf |
| 1 h 55 – 2 h 00 | 1 achat au village ; 6 petites améliorations ; 1 compétence ; vise « Hôtel : fondations et rez » (dans 10 min) | — | 181 k€/min · 11,44 M€ gagnés · niv. 42 | **VERT** : du neuf il y a moins de 7 min |
| 2 h 00 – 2 h 05 | 1 achat au village ; 3 petites améliorations ; 2 compétences ; vise « Hôtel : fondations et rez » (dans 5 min) | signature de la branche Restauration | 188 k€/min · 12,37 M€ gagnés · niv. 44 | **JAUNE** : 10 min sans rien de neuf |
| 2 h 05 – 2 h 10 | 3 petites améliorations | — | 195 k€/min · 13,32 M€ gagnés · niv. 45 | **VERT** : du neuf il y a moins de 8 min |
| 2 h 10 – 2 h 15 | 1 étape de bâtiment ; 1 achat au village ; 3 petites améliorations ; 2 compétences | Hôtel : fondations et rez; signature de la branche Équipe | 201 k€/min · 14,31 M€ gagnés · niv. 47 | **JAUNE** : 8 min sans rien de neuf |
| 2 h 15 – 2 h 20 | 1 bloc du grand chalet ; 1 achat au village ; 3 petites améliorations ; 1 compétence ; vise « Hôtel : étages et balcons » (dans 3 min) | grand chalet : terrasse et belvédère; signature de la branche Fêtes | 208 k€/min · 15,34 M€ gagnés · niv. 48 | **VERT** : du neuf |
| 2 h 20 – 2 h 25 | 1 étape de bâtiment ; 1 achat au village ; 2 petites améliorations ; 2 compétences ; vise « village : village d'igloos » (dans 7 min) | Hôtel : étages et balcons; village : éclairage de la grand-rue; signature de la branche Réputation | 215 k€/min · 16,40 M€ gagnés · niv. 50 | **VERT** : du neuf |
| 2 h 25 – 2 h 30 | 3 petites améliorations ; 1 compétence ; vise « village : village d'igloos » (dans 2 min) | — | 222 k€/min · 17,49 M€ gagnés · niv. 51 | **VERT** : du neuf il y a moins de 5 min |
| 2 h 30 – 2 h 35 | 1 achat au village ; 3 petites améliorations ; 1 compétence ; vise « Hôtel : toit » (dans 3 min) | village : village d'igloos : 3 igloos | 228 k€/min · 18,61 M€ gagnés · niv. 52 | **VERT** : du neuf |
| 2 h 35 – 2 h 40 | 1 étape de bâtiment ; 1 achat au village ; 3 petites améliorations ; 2 compétences ; vise « grand chalet : étages et balcons » (dans 5 min) | Hôtel : toit, enseigne, 1re nuit; chapitre 6 ; coffre du sommet en vente (e) | 234 k€/min · 19,77 M€ gagnés · niv. 54 | **VERT** : du neuf |
| 2 h 40 – 2 h 45 | 5 petites améliorations ; 1 compétence | 5 flocons, le maximum (e) | 241 k€/min · 20,96 M€ gagnés · niv. 55 | **VERT** : du neuf |
| 2 h 45 – 2 h 50 | 1 bloc du grand chalet ; 1 achat au village ; 7 petites améliorations ; 2 compétences ; vise « lotissement 1 : 6 maisons sortent de la neige » (dans 8 min) | grand chalet : étages et balcons; village : auberge : toit, enseigne et lumières (village complet) | 248 k€/min · 22,18 M€ gagnés · niv. 57 | **VERT** : du neuf |
| 2 h 50 – 2 h 55 | 7 petites améliorations ; 2 compétences ; vise « lotissement 1 : 6 maisons sortent de la neige » (dans 3 min) | chapitre 7 (Lina, la nuit) (e) | 254 k€/min · 23,43 M€ gagnés · niv. 59 | **VERT** : du neuf |
| 2 h 55 – 3 h 00 | 1 lotissement ; 7 petites améliorations ; 2 compétences ; vise « grand chalet : toit enneigé » (dans 16 min) | lotissement 1 : 6 maisons sortent de la neige | 261 k€/min · 24,72 M€ gagnés · niv. 60 | **VERT** : du neuf |
| **3 h à 6 h, par 15 min** | | | | |
| 3 h 00 – 3 h 15 | 1 lotissement ; 17 petites améliorations ; 4 compétences | — | 280 k€/min · 28,78 M€ gagnés · niv. 64 | **JAUNE** : 17 min sans rien de neuf |
| 3 h 15 – 3 h 30 | 1 bloc du grand chalet ; 14 petites améliorations ; 4 compétences ; vise « village : 1er commerce qui monte de niveau (Cafe2) » (dans 7 min) | grand chalet : toit enneigé | 300 k€/min · 33,13 M€ gagnés · niv. 68 | **JAUNE** : 18 min sans rien de neuf |
| 3 h 30 – 3 h 45 | 1 achat au village ; 1 lotissement ; 11 petites améliorations ; 5 compétences | village : 1er commerce qui monte de niveau (Cafe2) | 319 k€/min · 37,76 M€ gagnés · niv. 72 | **ORANGE** : 21 min sans rien de neuf |
| 3 h 45 – 4 h 00 | 1 bloc du grand chalet ; 1 lotissement ; 11 petites améliorations ; 3 compétences ; vise « grand chalet : deux cheminées de pierre » (dans 15 min) | grand chalet : bain nordique; guichet niveau 3; téléski niveau 3; fin du chapitre 7 : fin de l'histoire de la V1 (e) | 338 k€/min · 42,69 M€ gagnés · niv. 75 | **VERT** : du neuf |
| 4 h 00 – 4 h 15 | 9 petites améliorations ; 7 compétences | — | 357 k€/min · 47,90 M€ gagnés · niv. 80 | **ORANGE** : 22 min sans rien de neuf |
| 4 h 15 – 4 h 30 | 1 bloc du grand chalet ; 1 étape de bâtiment ; 3 achats au village ; 1 lotissement ; 7 petites améliorations ; 3 compétences ; vise « grand chalet : salon (intérieur du rez) » (dans 16 min) | grand chalet : deux cheminées de pierre; École niv. 2 : 2e tapis et jardin des neiges | 376 k€/min · 53,39 M€ gagnés · niv. 83 | **ORANGE** : 22 min sans rien de neuf |
| 4 h 30 – 4 h 45 | 6 petites améliorations ; 4 compétences | — | 394 k€/min · 59,17 M€ gagnés · niv. 87 | **JAUNE** : 15 min sans rien de neuf |
| 4 h 45 – 5 h 00 | 1 bloc du grand chalet ; 1 étape de bâtiment ; 1 lotissement ; 7 petites améliorations ; 6 compétences ; vise « grand chalet : grande baie vitrée et lumières » (dans 16 min) | grand chalet : salon (intérieur du rez); École niv. 2 : club des moniteurs | 413 k€/min · 65,22 M€ gagnés · niv. 92 | **JAUNE** : 16 min sans rien de neuf |
| 5 h 00 – 5 h 15 | 7 petites améliorations ; 3 compétences ; vise « grand chalet : grande baie vitrée et lumières » (dans 1 min) | — | 432 k€/min · 71,56 M€ gagnés · niv. 96 | **ORANGE** : 27 min sans rien de neuf |
| 5 h 15 – 5 h 30 | 1 bloc du grand chalet ; 6 petites améliorations ; 2 compétences ; vise « grand chalet : mezzanine et suite vip (chalet complet) » (dans 17 min) | grand chalet : grande baie vitrée et lumières; « game changer » de la branche Accueil; coffre de l'aurore en vente (30 000e client) | 450 k€/min · 78,17 M€ gagnés · niv. 99 | **ORANGE** : 28 min sans rien de neuf |
| 5 h 30 – 5 h 45 | 6 petites améliorations ; 4 compétences ; vise « grand chalet : mezzanine et suite vip (chalet complet) » (dans 2 min) | « game changer » de la branche Remontées; « game changer » de la branche Pistes | 468 k€/min · 85,06 M€ gagnés · niv. 103 | **VERT** : du neuf |
| 5 h 45 – 6 h 00 | 1 bloc du grand chalet ; 6 petites améliorations ; 2 compétences | grand chalet : mezzanine et suite vip (chalet complet); « game changer » de la branche Restauration; guichet niveau 4 | 487 k€/min · 92,22 M€ gagnés · niv. 107 | **ORANGE** : du neuf ; 3,1 min sans aucun achat |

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
| 9:00 | achète : buvette, caisse, comptoir, skis neufs, poêle, 2e guichet ; regarde « L'héritage », puis ouvre le cadeau ; 11 clients servis | cadeau du jour 1 : 2 000 €, Fête ×2 de 5 min gardée pour le carnet; buvette de Steve; niveau 5 : branche Remontées; comptoir de la buvette, page « Le flocon »; 2e guichet | 7,8 k€/min · 61 k€ gagnés · niv. 5 | **VERT** : du neuf ; beaucoup de choses à la fois |
| 10:00 | achète : location niv. 2, garage ; 11 clients servis | coffre de bienvenue de Marcel (Épique ou mieux), ouvert dans l'arène de glace (e); location niveau 2; garage | 9,4 k€/min · 70 k€ gagnés · niv. 6 | **VERT** : du neuf |
| 11:00 | achète : Venir 9, terminal ; 12 clients servis | — | 10 k€/min · 78 k€ gagnés · niv. 6 | **VERT** : du neuf il y a moins de 1 min |
| 12:00 | achète : dameuse, Venir 10, carnet | la dameuse de Steve redémarre; enfant au forfait (1re fois possible dès 10 min, si le joueur est à l'arrêt) (e); niveau 7 : branche Restauration; carnet de Steve : menu Construire, chapitre 2, télésiège à poser; Fête ×2 de 5 min lancée à l'achat du carnet (cadeau du jour 1) | 27 k€/min · 95 k€ gagnés · niv. 8 | **VERT** : du neuf |
| 13:00 | 1 plaque ; 3 apparences | télésiège de Steve, section 1; 2e étoile (borne basse du vieux modèle) (e) | 33 k€/min · 128 k€ gagnés · niv. 8 | **VERT** : du neuf |
| 14:00 | 2 plaques ; 2 petites améliorations ; 4 apparences ; 1 compétence | 1er soir orangé : ciel orangé, clients +10 % pendant 3 min (un soir toutes les 20 min) (e); chamois sur la crête (dès que le joueur monte) (e); télésiège de Steve, section 2; petit endroit : casiers à skis | 44 k€/min · 171 k€ gagnés · niv. 9 | **VERT** : du neuf |
| 15:00 | 2 plaques ; 6 petites améliorations ; 2 apparences ; 2 compétences | 1re nuit au plus tard (cycle 15 min de jour, 5 de nuit, horloge du serveur) (e); niveau 10 : branche Pistes; serveur de la buvette embauché; petit endroit : coin photo | 46 k€/min · 217 k€ gagnés · niv. 10 | **VERT** : du neuf |
| 16:00 | 1 plaque ; 6 petites améliorations ; 2 apparences | loueur embauché; 3e étoile (e) | 52 k€/min · 268 k€ gagnés · niv. 10 | **VERT** : du neuf |
| 17:00 | 1 plaque ; 4 petites améliorations ; 1 apparence ; vise « télésiège de Steve » (dans 8 min) | petit endroit : piste de luge | 27 k€/min · 316 k€ gagnés · niv. 10 | **VERT** : du neuf |
| 18:00 | 3 petites améliorations ; 1 apparence ; 2 compétences ; vise « télésiège de Steve » (dans 8 min) | — | 33 k€/min · 349 k€ gagnés · niv. 12 | **VERT** : du neuf il y a moins de 2 min |
| 19:00 | 4 petites améliorations ; vise « télésiège de Steve » (dans 6 min) | 4e étoile (e) | 35 k€/min · 383 k€ gagnés · niv. 12 | **VERT** : du neuf |
| 20:00 | 3 petites améliorations ; 1 apparence ; vise « télésiège de Steve » (dans 6 min) | — | 37 k€/min · 420 k€ gagnés · niv. 12 | **VERT** : du neuf il y a moins de 1 min |
| 21:00 | 3 petites améliorations ; 1 apparence ; 1 compétence ; vise « télésiège de Steve » (dans 4 min) | navette « waouh » : 20 clients d'un coup, rafale de caisse, musique (e); niveau 13 : branche Équipe | 38 k€/min · 458 k€ gagnés · niv. 13 | **VERT** : du neuf |
| 22:00 | 3 petites améliorations ; vise « télésiège de Steve » (dans 4 min) | — | 39 k€/min · 497 k€ gagnés · niv. 13 | **VERT** : du neuf il y a moins de 1 min |
| 23:00 | 2 petites améliorations ; 1 apparence ; vise « télésiège de Steve » (dans 2 min) | — | 38 k€/min · 536 k€ gagnés · niv. 13 | **VERT** : du neuf il y a moins de 2 min |
| 24:00 | 3 petites améliorations ; vise « télésiège de Steve » (dans 2 min) | 5e étoile, la dernière (e) | 40 k€/min · 576 k€ gagnés · niv. 13 | **VERT** : du neuf |
| 25:00 | 1 apparence | — | 41 k€/min · 616 k€ gagnés · niv. 13 | **VERT** : du neuf il y a moins de 2 min |
| 26:00 | 1 plaque ; 1 petite amélioration ; 1 compétence ; vise « guichet niveau 2 » (dans 2 min) | tableau des quêtes du jour ouvert (3 quêtes, récompenses en coffres) (e); télésiège de Steve, section 3 : haut de la ligne, sentier du sommet, chapitre 3; palier 2 : la radio de la station est offerte, les clients paient +10 % | 46 k€/min · 660 k€ gagnés · niv. 14 | **VERT** : du neuf |
| 27:00 | 3 petites améliorations | — | 48 k€/min · 707 k€ gagnés · niv. 14 | **VERT** : du neuf il y a moins de 2 min |
| 28:00 | 3 petites améliorations ; 1 apparence | guichet niveau 2 | 49 k€/min · 755 k€ gagnés · niv. 14 | **VERT** : du neuf |
| 29:00 | 3 petites améliorations ; vise « village : porte du village » (dans 12 min) | téléski niveau 2 | 50 k€/min · 805 k€ gagnés · niv. 14 | **VERT** : du neuf |
| 30:00 | 3 petites améliorations ; 1 apparence ; 1 compétence ; vise « village : porte du village » (dans 11 min) | — | 51 k€/min · 855 k€ gagnés · niv. 15 | **VERT** : du neuf il y a moins de 2 min |
| 31:00 | 2 petites améliorations ; vise « village : porte du village » (dans 10 min) | — | 52 k€/min · 907 k€ gagnés · niv. 15 | **VERT** : du neuf il y a moins de 3 min |
| 32:00 | 3 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 9 min) | — | 53 k€/min · 960 k€ gagnés · niv. 15 | **VERT** : du neuf il y a moins de 4 min |
| 33:00 | 2 petites améliorations ; vise « village : porte du village » (dans 8 min) | 1re note du Guide des Neiges, chapitre 4 (e); 1er million d'euros gagné : petite fête | 55 k€/min · 1,01 M€ gagnés · niv. 15 | **VERT** : du neuf |
| 34:00 | 3 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 7 min) | — | 56 k€/min · 1,07 M€ gagnés · niv. 15 | **VERT** : du neuf il y a moins de 1 min |
| 35:00 | 2 petites améliorations ; 1 compétence ; vise « village : porte du village » (dans 6 min) | niveau 16 : branche Fêtes | 57 k€/min · 1,13 M€ gagnés · niv. 16 | **VERT** : du neuf |
| 36:00 | 3 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 5 min) | — | 58 k€/min · 1,18 M€ gagnés · niv. 16 | **VERT** : du neuf il y a moins de 1 min |
| 37:00 | 2 petites améliorations ; vise « village : porte du village » (dans 4 min) | — | 59 k€/min · 1,24 M€ gagnés · niv. 16 | **VERT** : du neuf il y a moins de 2 min |
| 38:00 | 2 petites améliorations ; 1 apparence ; 1 compétence ; vise « village : porte du village » (dans 3 min) | — | 60 k€/min · 1,30 M€ gagnés · niv. 17 | **VERT** : du neuf il y a moins de 3 min |
| 39:00 | 2 petites améliorations ; 1 apparence ; vise « village : porte du village » (dans 2 min) | — | 61 k€/min · 1,36 M€ gagnés · niv. 17 | **VERT** : du neuf il y a moins de 4 min |
| 40:00 | 2 petites améliorations ; vise « village : porte du village » (dans 1 min) | — | 62 k€/min · 1,42 M€ gagnés · niv. 17 | **VERT** : du neuf il y a moins de 5 min |
| 41:00 | 1 achat au village ; 2 petites améliorations | village de montagne débloqué (1 000e client) ; coffre en pin en vente | 63 k€/min · 1,49 M€ gagnés · niv. 17 | **VERT** : du neuf |
| 42:00 | 1 achat au village ; 1 petite amélioration ; vise « village : gare » (dans 1 min) | village : porte du village | 64 k€/min · 1,55 M€ gagnés · niv. 17 | **VERT** : du neuf |
| 43:00 | 2 petites améliorations ; 1 apparence ; 1 compétence | — | 65 k€/min · 1,62 M€ gagnés · niv. 18 | **VERT** : du neuf il y a moins de 2 min |
| 44:00 | 1 achat au village ; 1 petite amélioration ; vise « village : boutique (souvenirs) » (dans 2 min) | village : gare : quai et abri | 67 k€/min · 1,68 M€ gagnés · niv. 18 | **VERT** : du neuf |
| 45:00 | 2 petites améliorations | — | 68 k€/min · 1,75 M€ gagnés · niv. 18 | **VERT** : du neuf il y a moins de 2 min |
| 46:00 | 1 plaque ; 1 achat au village ; 1 apparence ; vise « village : chalet d'hôtes 1 » (dans 3 min) | village : boutique (souvenirs); petit endroit : stand de vin chaud | 69 k€/min · 1,82 M€ gagnés · niv. 18 | **VERT** : du neuf |
| 47:00 | 1 petite amélioration ; vise « village : chalet d'hôtes 1 » (dans 2 min) | — | 70 k€/min · 1,89 M€ gagnés · niv. 18 | **VERT** : du neuf il y a moins de 1 min |
| 48:00 | 2 petites améliorations | — | 71 k€/min · 1,96 M€ gagnés · niv. 18 | **VERT** : du neuf il y a moins de 2 min |
| 49:00 | 1 achat au village ; 1 petite amélioration ; 1 apparence ; 1 compétence ; vise « village : café du village » (dans 3 min) | village : chalet d'hôtes 1 | 72 k€/min · 2,03 M€ gagnés · niv. 19 | **VERT** : du neuf |
| 50:00 | 1 petite amélioration ; vise « village : café du village » (dans 2 min) | — | 73 k€/min · 2,10 M€ gagnés · niv. 19 | **VERT** : du neuf il y a moins de 1 min |
| 51:00 | 1 petite amélioration ; vise « village : café du village » (dans 1 min) | site secret du sommet découvert : chantier du grand chalet; 2 flocons au Guide des Neiges (e) | 74 k€/min · 2,17 M€ gagnés · niv. 19 | **VERT** : du neuf |
| 52:00 | 1 petite amélioration | — | 75 k€/min · 2,25 M€ gagnés · niv. 19 | **VERT** : du neuf il y a moins de 2 min |
| 53:00 | 1 achat au village ; 1 apparence ; 2 compétences ; vise « village : poste de secours » (dans 3 min) | niveau 20 : branche Réputation; village : café du village | 76 k€/min · 2,32 M€ gagnés · niv. 20 | **VERT** : du neuf |
| 54:00 | 1 petite amélioration ; vise « village : poste de secours » (dans 2 min) | — | 77 k€/min · 2,40 M€ gagnés · niv. 20 | **VERT** : du neuf il y a moins de 2 min |
| 55:00 | encaisse, se promène | — | 78 k€/min · 2,47 M€ gagnés · niv. 20 | **VERT** : du neuf il y a moins de 3 min |
| 56:00 | 1 achat au village ; vise « village : fontaine gelée » (dans 4 min) | village : poste de secours | 79 k€/min · 2,55 M€ gagnés · niv. 20 | **VERT** : du neuf |
| 57:00 | 1 petite amélioration ; 1 compétence ; vise « village : fontaine gelée » (dans 3 min) | — | 79 k€/min · 2,63 M€ gagnés · niv. 21 | **VERT** : du neuf il y a moins de 1 min |
| 58:00 | 1 apparence ; vise « village : fontaine gelée » (dans 2 min) | — | 80 k€/min · 2,71 M€ gagnés · niv. 21 | **VERT** : du neuf il y a moins de 2 min |
| 59:00 | encaisse, se promène | — | 81 k€/min · 2,79 M€ gagnés · niv. 21 | **VERT** : du neuf il y a moins de 3 min |
| **1 h à 3 h, par 5 min** | | | | |
| 1 h 00 – 1 h 05 | 1 étape de bâtiment ; 1 achat au village ; 2 petites améliorations ; 1 apparence ; 2 compétences ; vise « grand chalet : fondations en pierre » (dans 1 min) | village : fontaine gelée; École : terrain des débutants et tapis | 86 k€/min · 3,21 M€ gagnés · niv. 23 | **VERT** : du neuf |
| 1 h 05 – 1 h 10 | 1 bloc du grand chalet ; 1 achat au village ; 2 petites améliorations ; 1 apparence ; 1 compétence | grand chalet : fondations en pierre | 91 k€/min · 3,65 M€ gagnés · niv. 24 | **VERT** : du neuf |
| 1 h 10 – 1 h 15 | 1 achat au village ; 2 petites améliorations ; 1 compétence ; vise « École : chalet de l'école » (dans 2 min) | village : patinoire : glace et bordures | 95 k€/min · 4,12 M€ gagnés · niv. 25 | **VERT** : du neuf |
| 1 h 15 – 1 h 20 | 1 étape de bâtiment ; 1 achat au village ; 1 petite amélioration ; 1 apparence ; 1 compétence ; vise « village : grand sapin illuminé » (dans 7 min) | École : chalet de l'école; 3 flocons (e) | 100 k€/min · 4,60 M€ gagnés · niv. 26 | **VERT** : du neuf |
| 1 h 20 – 1 h 25 | 1 achat au village ; 2 petites améliorations ; 1 apparence ; 1 compétence ; vise « village : grand sapin illuminé » (dans 2 min) | — | 104 k€/min · 5,11 M€ gagnés · niv. 27 | **VERT** : du neuf il y a moins de 6 min |
| 1 h 25 – 1 h 30 | 1 achat au village ; 2 petites améliorations ; 1 compétence ; vise « village : restaurant » (dans 3 min) | village : grand sapin illuminé | 108 k€/min · 5,64 M€ gagnés · niv. 28 | **VERT** : du neuf |
| 1 h 30 – 1 h 35 | 1 étape de bâtiment ; 1 achat au village ; 2 petites améliorations ; 1 compétence ; vise « grand chalet : plancher et charpente » (dans 6 min) | village : restaurant : salle et cuisine; École : enseigne, moniteurs, 1er cours | 112 k€/min · 6,19 M€ gagnés · niv. 29 | **VERT** : du neuf |
| 1 h 35 – 1 h 40 | 3 petites améliorations ; 1 apparence ; 2 compétences ; vise « grand chalet : plancher et charpente » (dans 1 min) | — | 116 k€/min · 6,77 M€ gagnés · niv. 30 | **VERT** : du neuf il y a moins de 6 min |
| 1 h 40 – 1 h 45 | 1 bloc du grand chalet ; 1 étape de bâtiment ; 1 achat au village ; 3 petites améliorations ; 1 compétence ; vise « Bar d'altitude : terrasse et comptoir » (dans 2 min) | grand chalet : plancher et charpente; Cabane : plateforme et échelle; coffre alpin en vente (4 000e client) | 120 k€/min · 7,36 M€ gagnés · niv. 31 | **VERT** : du neuf |
| 1 h 45 – 1 h 50 | 1 étape de bâtiment ; 1 achat au village ; 3 petites améliorations ; 1 compétence ; vise « Bar d'altitude : chalet » (dans 5 min) | Bar d'altitude : terrasse et comptoir; 4 flocons (e) | 124 k€/min · 7,97 M€ gagnés · niv. 32 | **VERT** : du neuf |
| 1 h 50 – 1 h 55 | 1 étape de bâtiment ; 3 petites améliorations ; 1 compétence ; vise « village : auberge » (dans 1 min) | 1er soir violet : clients +20 %, chance de variantes +75 % (1 soir sur 5,6) (e); Bar d'altitude : chalet, poêle, ouverture | 128 k€/min · 8,60 M€ gagnés · niv. 33 | **VERT** : du neuf |
| 1 h 55 – 2 h 00 | 1 achat au village ; 2 petites améliorations ; vise « village : kiosque à musique » (dans 4 min) | village : auberge : rez et premières chambres | 132 k€/min · 9,26 M€ gagnés · niv. 34 | **VERT** : du neuf |
| 2 h 00 – 2 h 05 | 1 achat au village ; 3 petites améliorations ; 1 compétence | village : kiosque à musique; signature de la branche Accueil | 136 k€/min · 9,93 M€ gagnés · niv. 35 | **VERT** : du neuf |
| 2 h 05 – 2 h 10 | 1 étape de bâtiment ; 4 petites améliorations ; 1 compétence ; vise « grand chalet : murs du rez-de-chaussée et entrée » (dans 8 min) | Cabane : cabane, toit et lanterne; chapitre 5 (e) | 140 k€/min · 10,62 M€ gagnés · niv. 36 | **VERT** : du neuf |
| 2 h 10 – 2 h 15 | 1 achat au village ; 5 petites améliorations ; vise « grand chalet : murs du rez-de-chaussée et entrée » (dans 3 min) | — | 144 k€/min · 11,33 M€ gagnés · niv. 37 | **JAUNE** : 9 min sans rien de neuf |
| 2 h 15 – 2 h 20 | 1 bloc du grand chalet ; 1 achat au village ; 4 petites améliorations ; 1 compétence ; vise « Hôtel : fondations et rez » (dans 11 min) | signature de la branche Remontées; grand chalet : murs du rez-de-chaussée et entrée | 147 k€/min · 12,05 M€ gagnés · niv. 38 | **JAUNE** : 12 min sans rien de neuf |
| 2 h 20 – 2 h 25 | 2 petites améliorations ; 1 compétence ; vise « Hôtel : fondations et rez » (dans 6 min) | — | 151 k€/min · 12,80 M€ gagnés · niv. 39 | **VERT** : du neuf il y a moins de 7 min |
| 2 h 25 – 2 h 30 | 1 achat au village ; 2 petites améliorations ; 1 compétence | signature de la branche Pistes | 155 k€/min · 13,56 M€ gagnés · niv. 40 | **JAUNE** : 12 min sans rien de neuf |
| 2 h 30 – 2 h 35 | 1 étape de bâtiment ; 2 petites améliorations ; 1 compétence ; vise « Hôtel : étages et balcons » (dans 11 min) | Hôtel : fondations et rez | 158 k€/min · 14,35 M€ gagnés · niv. 41 | **VERT** : du neuf |
| 2 h 35 – 2 h 40 | 1 achat au village ; 2 petites améliorations ; vise « Hôtel : étages et balcons » (dans 6 min) | — | 162 k€/min · 15,15 M€ gagnés · niv. 42 | **JAUNE** : 9 min sans rien de neuf |
| 2 h 40 – 2 h 45 | 3 petites améliorations ; 1 compétence ; vise « Hôtel : étages et balcons » (dans 1 min) | signature de la branche Restauration; 5 flocons, le maximum (e) | 165 k€/min · 15,96 M€ gagnés · niv. 43 | **JAUNE** : 12 min sans rien de neuf |
| 2 h 45 – 2 h 50 | 1 étape de bâtiment ; 1 achat au village ; 2 petites améliorations ; 1 compétence ; vise « village : village d'igloos » (dans 6 min) | Hôtel : étages et balcons; village : éclairage de la grand-rue | 169 k€/min · 16,80 M€ gagnés · niv. 44 | **VERT** : du neuf |
| 2 h 50 – 2 h 55 | 2 petites améliorations ; vise « village : village d'igloos » (dans 1 min) | — | 172 k€/min · 17,65 M€ gagnés · niv. 44 | **JAUNE** : 8 min sans rien de neuf |
| 2 h 55 – 3 h 00 | 1 bloc du grand chalet ; 1 achat au village ; 2 petites améliorations ; 1 compétence ; vise « Hôtel : toit » (dans 6 min) | village : village d'igloos : 3 igloos; grand chalet : terrasse et belvédère; signature de la branche Équipe | 176 k€/min · 18,52 M€ gagnés · niv. 46 | **JAUNE** : 10 min sans rien de neuf |
| **3 h à 6 h, par 15 min** | | | | |
| 3 h 00 – 3 h 15 | 1 étape de bâtiment ; 1 achat au village ; 8 petites améliorations ; 1 compétence | Hôtel : toit, enseigne, 1re nuit; chapitre 6 ; coffre du sommet en vente (e) | 186 k€/min · 21,23 M€ gagnés · niv. 48 | **VERT** : du neuf |
| 3 h 15 – 3 h 30 | 1 achat au village ; 1 lotissement ; 15 petites améliorations ; 3 compétences ; vise « grand chalet : étages et balcons » (dans 10 min) | village : auberge : toit, enseigne et lumières (village complet); signature de la branche Fêtes; chapitre 7 (Lina, la nuit) (e); signature de la branche Réputation; lotissement 1 : 6 maisons sortent de la neige | 196 k€/min · 24,09 M€ gagnés · niv. 51 | **VERT** : du neuf |
| 3 h 30 – 3 h 45 | 1 bloc du grand chalet ; 13 petites améliorations ; 2 compétences ; vise « guichet niveau 3 » (dans 38 min) | grand chalet : étages et balcons | 205 k€/min · 27,10 M€ gagnés · niv. 53 | **JAUNE** : 10 min sans rien de neuf |
| 3 h 45 – 4 h 00 | 1 lotissement ; 10 petites améliorations ; 3 compétences ; vise « guichet niveau 3 » (dans 23 min) | — | 215 k€/min · 30,25 M€ gagnés · niv. 56 | **JAUNE** : 20 min sans rien de neuf |
| 4 h 00 – 4 h 15 | 10 petites améliorations ; 2 compétences ; vise « guichet niveau 3 » (dans 8 min) | — | 224 k€/min · 33,54 M€ gagnés · niv. 58 | **ROUGE** : 35 min sans rien de neuf |
| 4 h 15 – 4 h 30 | 1 bloc du grand chalet ; 1 achat au village ; 1 lotissement ; 8 petites améliorations ; 4 compétences ; vise « grand chalet : bain nordique » (dans 39 min) | fin du chapitre 7 : fin de l'histoire de la V1 (e); guichet niveau 3; grand chalet : toit enneigé; téléski niveau 3; village : 1er commerce qui monte de niveau (Cafe2) | 233 k€/min · 36,97 M€ gagnés · niv. 61 | **ROUGE** : 41 min sans rien de neuf |
| 4 h 30 – 4 h 45 | 8 petites améliorations ; 2 compétences ; vise « grand chalet : bain nordique » (dans 24 min) | — | 242 k€/min · 40,53 M€ gagnés · niv. 63 | **JAUNE** : 15 min sans rien de neuf |
| 4 h 45 – 5 h 00 | 1 lotissement ; 7 petites améliorations ; 2 compétences ; vise « grand chalet : bain nordique » (dans 9 min) | — | 251 k€/min · 44,23 M€ gagnés · niv. 65 | **ROUGE** : 30 min sans rien de neuf |
| 5 h 00 – 5 h 15 | 1 bloc du grand chalet ; 7 petites améliorations ; 3 compétences ; vise « École niv. 2 : 2e tapis et jardin des neiges » (dans 29 min) | grand chalet : bain nordique | 260 k€/min · 48,07 M€ gagnés · niv. 68 | **ROUGE** : 39 min sans rien de neuf |
| 5 h 15 – 5 h 30 | 3 achats au village ; 1 lotissement ; 5 petites améliorations ; 4 compétences ; vise « École niv. 2 : 2e tapis et jardin des neiges » (dans 14 min) | — | 268 k€/min · 52,03 M€ gagnés · niv. 71 | **ORANGE** : 21 min sans rien de neuf |
| 5 h 30 – 5 h 45 | 1 étape de bâtiment ; 4 petites améliorations ; 2 compétences ; vise « grand chalet : deux cheminées de pierre » (dans 9 min) | École niv. 2 : 2e tapis et jardin des neiges | 277 k€/min · 56,12 M€ gagnés · niv. 73 | **ROUGE** : 35 min sans rien de neuf |
| 5 h 45 – 6 h 00 | 1 bloc du grand chalet ; 5 petites améliorations ; 2 compétences | grand chalet : deux cheminées de pierre | 285 k€/min · 60,34 M€ gagnés · niv. 75 | **VERT** : du neuf |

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

### 4.4 Les essais « et si » (contenu plus tôt) — version 1

Depuis DEC-136, l'École et les boutiques niveau 2 sont au 20 000e client dans la Config : la ligne « Aujourd'hui » ci-dessous est celle du matin. `--et-si` rejoue ces essais sans aucun effet du lancement (recette du modèle seule).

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

### 4.5 Version 2 : ce qui est ajouté au modèle, et ses limites

- Les effets du lancement multiplient **en mémoire** les courbes de recette des simulateurs officiels (`U.income`, `GC.income_per_minute`, `VS.income`, `VT.income_per_minute`) ; aucun simulateur ni aucune Config n'est modifié. Les seuils de clients (village, coffres, École et Hôtel niv. 2) ne bougent pas : radio, affiche et soir ne changent que la dépense.
- Radio : date du télésiège section 3 dans le simulateur long (= `EconomyRenown.Tiers[3].opener`, lu dans la Config), 2 à 3 passes jusqu'à ce que la date ne bouge plus.
- Soir : moyenne sur le cycle (fenêtre 16 h 45 → 19 h 30 lue dans `Config/Evenings` et `EconomyAlpha.DayCycle`, part de violets du tirage d'`economy_evenings_sim.py`). Il ne tombe jamais à l'aube : il ne touche pas la nuit d'hôtel.
- Hôtel : nuits de `economy_v1_content_sim.v1_state` (occupation 0,85) ; hôte VIP : 1 min de recette toutes les 40 min (`EconomySummit.Vip`) dès le chalet complet.
- Le modèle a une recette fixée par l'heure : un ×1,10 y avance les achats d'environ 5 %. La courbe B (recette qui suit les achats) donne 8,9 % (COFFRES_V7 §20.1) : c'est la borne « boule de neige » du §0.3.
- **Non simulés** : les quêtes du jour (le tableau est placé à 26 min, (e)), les bonus des coffres gagnés autrement que dans le scénario « haut », le pass ×2 et le pack Pionnier (`economy_robux_shop_sim.py` les traite).
- Le coffre de l'aurore est maintenant repéré par son seuil de clients lu dans `Config/EconomyShop` (la v1 le cherchait parmi les seuils des plaques ; il avait disparu de la carte après DEC-136).

## 5. Questions pour la revue (version 1)

Réponses de la revue du 11/12 (voir l'en-tête) : soirs oui, quêtes du jour oui, Fête ×2 au carnet oui, École et boutiques niveau 2 au 20 000e client (DEC-136) ; rapide fini vers 5 h accepté. Question 1 (courbe B avant le 26/12) : pas de réponse écrite dans `Decisions.md`.

1. **La courbe B avant le 26/12 ?** Elle est décidée (DEC-093) mais éteinte. Sans elle, l'argent fait ×4,9 entre 1 h et 6 h. On l'allume avant la sortie, ou on sort avec l'économie actuelle et on règle les prix des coffres (proposition 4.A) ?
2. **Que veut-on entre 4 h et 6 h ?** Avancer l'École niveau 2 et les boutiques niveau 2 (une demi-journée de réglage), allumer les soirs, les deux, ou laisser ainsi pour le lancement ?
3. **Le joueur rapide a tout fini vers 5 h.** Est-ce acceptable pour le 26/12 ? Si oui, que lui dit-on à ce moment-là ?
4. **Le début.** La grande réparation juste après Léa, et la Fête ×2 lancée au carnet : oui ou non ? (Questions déjà posées dans `DEROULE_15_MIN_2026-12-10.md`, encore ouvertes.)
5. **Les quêtes du jour** sont prévues au lancement (DEC-118) mais éteintes aujourd'hui : elles donneraient un but court pendant les trous. Sont-elles toujours dans le plan du 26/12 ?

---

## 6. Preuves

### Version 2 (2026-12-11 après-midi, branche `prototype-d3`, après la fusion bc9e0b8)

| Commande (depuis la racine) | Sortie réelle |
|---|---|
| `py -3 -I -X utf8 docs/design/sources/carte_6_heures_2026-12-11.py --comparer` | tableau du §0.1 ; ex. rapide, lancement : « radio 26:01 ; chalet complet 4 h 42 ; pastilles finies 4 h 56 ; « tout fini » (chalet + pastilles) 4 h 56 ; École niv. 2 finie 3 h 54 ; Hôtel niv. 2 fini 5 h 46 » ; avant : « chalet complet 4 h 56 ; pastilles finies 5 h 12 » ; part hôtel + VIP du moyen « 0.0% / 4.6% / 3.4% » |
| `… carte_6_heures_2026-12-11.py` (scénario « lancement ») | Rapide : « minutes par couleur sur 6 h : VERT 200 ; JAUNE 85 ; ORANGE 0 ; ROUGE 75 » ; « trous (orange ou rouge) : 4 h 45 → 6 h 00 (75 min, ROUGE) ». Moyen : « VERT 198 ; JAUNE 72 ; ORANGE 90 ; ROUGE 0 » ; « recette : 1 h 97 k€/min ; 3 h 261 k€/min ; 6 h 487 k€/min ». Coffre de l'aurore : rapide « en vente à 4 h 23 = 2,0 min de recette », moyen « 5 h 29 = 2,7 min » |
| `… --md` | les 3 tableaux du §3, recopiés tels quels |
| `… --avant` | identique à la version 1 avec la Config du jour, sauf le coffre de l'aurore de nouveau repéré (1 nouveauté de plus entre 4 h et 5 h pour le rapide, entre 5 h et 6 h pour le moyen) |
| `… --et-si` | « contrôles economy_v1_content_sim : Résultat : TOUS LES CONTRÔLES PASSENT (25/25) » sur la ligne « aujourd'hui » |
| `py -3 -I -X utf8 tools/validation/economy_chest_bonus_sim.py` | « OK A4b […] Fête × affiche × soir violet ×2.88 -> ×2.40 » ; « TOUS LES CONTRÔLES PASSENT (27/27) » |
| `… economy_curve_b_sim.py` | **avant** : « ÉCHEC K1. Config/EconomyRenown.luau = ce simulateur […] (DIFFÉRENT : relancer avec --write) » (calage de la courbe B non refait après DEC-136) ; `--write` puis sans option : « TOUS LES CONTRÔLES PASSENT ». Courbe B éteinte : aucun effet en jeu |
| Les 41 simulateurs `tools/validation/economy*.py` | tous verts, sauf les 3 échecs déjà là en version 1 : `economy_player_profiles_sim.py` 34/35 (« L'hésitant (enfant) […] : 75 s »), `economy_shop_v2_sim.py` 56/57 (« ÉCHEC K1 […] (5 écart(s)) »), `economy_sim.py` (« ElementOrder introuvable dans Economy.luau ») |

### Version 1 (matin)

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
