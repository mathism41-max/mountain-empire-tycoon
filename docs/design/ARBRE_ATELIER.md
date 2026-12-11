# Atelier « arbre de compétences » : que chaque achat se voie

Propriétaire : game-economy-designer · Dernière mise à jour : 2026-12-09 (2e passage) · Statut : **atelier tenu le 2026-12-08 (DEC-074)** ; décisions et valeurs retenues au **§6**, reportées dans `ARBRE_COMPETENCES_XP.md` v2. Les §1 à §5 restent le support de l'atelier (proposition d'origine). La Config n'est pas encore changée (travail du Lead, §6.4).
Cadre : D11 (aucun argent direct, aucun multiplicateur vendu), DEC-045 à DEC-047 (arbre validé), **DEC-071 point 2** (la forme reste, les effets changent, atelier avec le créateur), `docs/PLAN_ULTRA.md` §0 point 2 et phase U2.
Sources relues : `docs/design/ARBRE_COMPETENCES_XP.md`, la vraie Config `src/shared/Config/EconomyProgression.luau` (128 compétences, identiques au document), et les services qui lisent l'arbre (`VisitorService`, `CrewService`, `BoostService`, `UpgradeService`, `GroomerService`, `VillageService`).

**Déroulé proposé (20 min)** : 3 min sur le diagnostic (§1) et les principes (§2) ; 12 min sur les branches (§3, environ 1 min 30 chacune : on lit la colonne « Ce qu'on voit », on choisit les variantes) ; 5 min sur les questions (§5). Le §4 (chiffres et heures) sert de réponse si tu demandes « ça casse l'économie ? » ou « combien de temps ? ».

Légende : ◆ = **palier** (un achat sur trois, plus fort) · ★ = **signature** (2 ❄) · « sans effet » = le chiffre existe dans la Config mais **aucun service du jeu ne le lit** aujourd'hui.

---

## 1. Diagnostic : pourquoi on ne sent rien

1. **Trop petit** : un achat donne +2 à +4 % sur un chiffre (arrivées, capacité, encaissement). Au même moment, une pastille « Publicité » à 3 € donne **+28 %**. L'arbre complet (6 h 48 de jeu) ne fait que **+21 % de recette en jeu** (+37 % sur le papier), soit environ **0,2 % par compétence**.
2. **Invisible** : rien ne change dans le monde. L'achat joue un son sur la case ; la fiche dit « +2 % d'arrivées », sans avant → après ni unité que l'on peut observer.
3. **Souvent sans effet visible** : les clients servis sont le plus petit de trois débits (arrivées, remontées, guichet). « +2 % d'arrivées » ne change rien quand le téléski est déjà plein.
4. **48 compétences sur 112 ne font rien en jeu** (Réputation 14/16, Pistes 10/16, Services 9/16, Remontées 6/16, Fêtes 5/16, Équipe 3/16, Accueil 1/16) : leur chiffre n'est lu par aucun service. **13 signatures sur 14 n'ont pas leur règle codée** : seule « La file de Steve » fonctionne. En plus, « vitesse des employés » (Équipe) n'accélère que le guichet.
5. **Trop tard et toujours pareil** : 1re signature à **33 min** si on se concentre sur une branche, **1 h 35** si on répartit ses ❄ ; 14 maillons de même taille, sans aucun moment fort entre deux.

Chiffres réels (Config du 2026-12-08, simulation du §4) :

| Branche | Effet typique d'un achat aujourd'hui | Total de la branche | Sans effet en jeu |
|---|---|---|---|
| Accueil | +2 ou +3 % d'arrivées, +4 % d'encaissement, +5 ou +10 s de patience | arrivées +18 %, guichet +16 %, patience +25 s | le Car du week-end |
| Remontées | +2 à +4 % de capacité (**téléski seulement**), −3 à −4 % sur les pastilles | capacité +18 %, remises −15 % | patience en file, sièges rembourrés, les 2 signatures |
| Services | +2 points de part, +2 ou +3 % de prix | buvette +11 points, petits endroits +7 | toute la buvette, la location, les 2 signatures |
| Pistes | note +1, usure −5 %, dameuse +5 % | dameuse +20 %, arrivées +4 % | note, usure de la neige, Neige de culture, Ski de nuit (sauf le repli +3 %) |
| Équipe | vitesse +2 ou +3 % (guichet seulement) | guichet +18 % | uniformes, les 2 signatures |
| Fêtes | Fête +15 s, Vitesse +30 s | Fête +60 s, Vitesse +2 min | navette de la Fête, musique, carnet, flambeaux, festival ; les 2 signatures n'ont que leur plafond de Fête |
| Réputation | réputation +4 %, satisfaction +1 | — | tout sauf 2 × « +2 % d'arrivées » |

---

## 2. Principes proposés (les mêmes pour toutes les branches)

1. **Chaque achat se voit dans le monde, à l'endroit concerné** : un objet apparaît (banc, ardoise, canon à neige), une lumière s'allume (lanterne, guirlande), un personnage arrive (saisonnier, pisteur, photographe), un véhicule passe (navette, car), une animation va plus vite (Léa, perches). Ces objets sont des **décors fixes** prévus sur la carte (D2) : ils apparaissent avec la compétence et disparaissent si on rend ses ❄.
2. **Avant → après en unités du jeu, en gros** ; le pourcentage reste en petit à côté :
   « Guichet : 20 → 24,5 clients/min » · « Navette : 3 skieurs toutes les 7 min » · « Sur 100 clients, 45 → 47 prennent un chocolat » · « Patience dans la file : 60 → 70 s » · « Note de la station : 76 → 77 (★ à 80) ».
3. **Rythme : 2 petits pas, puis 1 palier ◆** (maillons 3, 6, 9 et 12), signature A juste après le 2e palier, signature B au sommet. On n'achète **jamais plus de 2 compétences ordinaires de suite** sans un moment fort. Un palier vaut environ **3 petits pas** et apporte un **changement net** (nouveau personnage, nouveau véhicule, nouvelle règle), avec une bannière « Palier ! », un son propre à la branche et une vue de 2 s sur l'endroit (passable).
4. **Viser ce qui se voit** : les files (guichet, remontées), les employés, et les arrivées qui viennent **par groupes visibles** (navette, car) au lieu d'un pourcentage dilué.
5. **Signatures plus tôt** : signature A aux niveaux **10 à 26** (aujourd'hui 15 à 45), signature B aux niveaux **40 à 75** (aujourd'hui 60 à 120).
6. **La fiche donne envie** : « Prochain palier : encore 2 achats », et un aperçu de ce qu'on va voir.
7. **Ce qui ne change pas** : 8 branches de 16, 1 ❄ par compétence et 2 ❄ par signature, plafond par chiffre, réattribution gratuite (la 1re tout de suite, puis 1 toutes les 20 h réelles, DEC-136), rien ne débloque un bâtiment. **Aucune compétence ne donne d'argent directement**, aucun multiplicateur n'est vendu (D11), **la Fête reste ×2, jamais ×3**, l'XP ne s'achète pas.

Exemple de fiche (à l'ui-ux de la dessiner) :

```
Navette du ski-club                    ◆ Palier 1 · Accueil
Tu verras : un minibus qui dépose des skieurs au parking.
Arrivées    7,0 → 7,4 skieurs/min      (+6 %)
Navette     3 skieurs toutes les 7 min
1 ❄                                     [ Acheter ]
```

---

## 3. Les 7 branches jouables, compétence par compétence

Les chiffres sont ceux de la **variante A « même puissance »** (§4). « Avant → après » donne un exemple au moment où l'achat arrive en général. Les noms existants sont gardés autant que possible : certains changent seulement de place dans la branche.

### 3.1 Accueil et guichet (s'ouvre au niveau 3, vers 4 min)

| n° | Aujourd'hui | Proposé | Ce qu'on voit | Avant → après |
|---|---|---|---|---|
| 1 | Bouche-à-oreille : arrivées +2 % | **Accueil chaleureux** | un banc et une lanterne allumée dans la file ; Léa salue | patience au guichet 60 → 70 s |
| 2 | Accueil chaleureux : patience +10 s | **Affiches au col** | 3 affiches colorées sur la route d'arrivée | arrivées +2 % (≈ 1 skieur de plus toutes les 7 min au début) |
| 3 ◆ | Navette du ski-club : arrivées +3 % | **Navette du ski-club** | un minibus dépose un groupe au parking (au moins 3 skieurs, au plus un passage toutes les 2 min) | arrivées +6 % : « Navette : 3 skieurs toutes les 7 min » |
| 4 | Monnaie préparée : encaissement +4 % | **Monnaie préparée** | la caisse s'ouvre plus vite, les pièces brillent | guichet +3 % : 20 → 20,6 clients/min |
| 5 | Affiches au col : arrivées +2 % | **Thé offert dans la file** | un thermos fumant au bout de la file | patience 70 → 80 s |
| 6 ◆ | Banc de la file : patience +5 s | **Le saisonnier** | un 2e personnage, jeune saisonnier, encaisse à côté de Léa | +30 % d'un caissier : guichet 15 → 19,5 clients/min, la file fond à vue |
| SA ★ | Car du week-end (niv. 15, **sans effet**) | **Car du week-end** (niv. **10**) | un autocar arrive toutes les 10 min, 10 skieurs descendent ensemble, toast « Un car arrive ! » | +1 skieur/min en moyenne, par vagues |
| 7 | Forfaits à la journée : +4 % | **Panneaux sur la route** | panneaux bleus le long de la route | arrivées +2 %, la navette porte 1 skieur de plus |
| 8 | Panneaux sur la route : +2 % | **Forfaits à la journée** | un présentoir de forfaits sur le comptoir | guichet +3 % |
| 9 ◆ | Thé offert : patience +10 s | **Office du tourisme** | un kiosque en bois avec drapeau au parking ; la navette passe plus souvent | arrivées +4 % |
| 10 | Office du tourisme : +3 % | **Bornes de forfaits** | 2 bornes lumineuses à côté du guichet | guichet +3 % |
| 11 | Deuxième file : +4 % | **Accueil en plusieurs langues** | 4 petits drapeaux au-dessus du guichet | arrivées +2 % |
| 12 ◆ | Navette de la gare : +3 % | **Navette de la gare** | un 2e véhicule (bus jaune) dessert la station | arrivées +4 % |
| 13 | Plusieurs langues : +3 % | **Deuxième file** | une 2e rangée de barrières : la file se coupe en deux | guichet +3 % |
| 14 | Bornes de forfaits : +4 % | **Banc chauffé** | un banc avec des braises | patience 80 → 85 s |
| SB ★ | La file de Steve (niv. 60) | **La file de Steve** (niv. **40**) | le portrait de Steve au-dessus du guichet ; plus aucun « ! » rouge dans la file | plus personne ne quitte la file |

Totaux : arrivées +20 % (aujourd'hui +18 %), guichet +12 % + le saisonnier (aujourd'hui +16 %), patience +25 s (inchangé).
**Variantes du palier 6 (choix du créateur)** : (a) **le saisonnier** à 30 % d'un caissier (recommandé, on voit un personnage) ; (b) une **2e fenêtre** au guichet : +10 % d'encaissement, sans personnage ; (c) **« Coup de main »** : quand tu encaisses toi-même, Léa va 50 % plus vite pendant 10 s.

### 3.2 Remontées (niveau 5, vers 9 min)

| n° | Aujourd'hui | Proposé | Ce qu'on voit | Avant → après |
|---|---|---|---|---|
| 1 | Perches bien réglées : capacité +2 % | **Perches bien réglées** | perches repeintes aux couleurs de la station | capacité +1 % |
| 2 | Musique au départ : patience +10 s (**sans effet**) | **Musique au départ** | un haut-parleur et des notes de musique au-dessus de la file | patience en file +10 s |
| 3 ◆ | Graissage : pastilles −3 % | **Pisteur au départ** | un pisteur aide les skieurs à prendre la perche | capacité +3 % : remontées 40 → 41,2 skieurs/min |
| 4 | Pisteur au départ : +3 % | **Graissage régulier** | bidon d'huile, poulies qui brillent ; prix barrés sur les plaques des remontées | pastilles des remontées −3 % (62 → 60 €) |
| 5 | Abri de file : patience +10 s (**sans effet**) | **Abri de file** | un toit en bois au-dessus de la file | patience en file +10 s |
| 6 ◆ | Câbles contrôlés : +2 % | **Moteurs révisés** | le moteur fume moins et sonne plus aigu ; perches visiblement plus serrées | capacité +3 % |
| SA ★ | Files partagées (niv. 20, **sans effet**) | **Files partagées** (niv. **14**) | panneau au départ « Télésiège 2 min · Téléski 5 min » ; les skieurs vont vers la file la plus courte | files équilibrées |
| 7 | Moteurs révisés : +3 % | **Câbles contrôlés** | un technicien sur un pylône | capacité +1 % |
| 8 | Plans de Steve : −4 % | **Plans de Steve** | les plans de Steve affichés dans la cabane | pastilles −4 % |
| 9 ◆ | Gare chauffée : patience +10 s (**sans effet**) | **Commande électronique** | la cabane du téléski a un écran lumineux | capacité +2 % |
| 10 | Sièges rembourrés : satisfaction +1 (**sans effet**) | **Sièges rembourrés** | coussins rouges sur le télésiège | note de la station +1 |
| 11 | Commande électronique : +4 % | **Achats en gros** | caisses de pièces au pied du pylône | pastilles −4 % |
| 12 ◆ | Achats en gros : −4 % | **Équipe de maintenance** | 2 mécaniciens et leur cabane | capacité +2 % et **pannes (DEC-071) réparées 2 fois plus vite** |
| 13 | Équipe de maintenance : +4 % | **Gare chauffée de Steve** | fumée de la cheminée de la gare | patience en file +10 s |
| 14 | Pièces d'avance : −4 % | **Pièces d'avance** | un râtelier de pièces neuves | pastilles −4 % |
| SB ★ | Heure de pointe (niv. 70, **sans effet**) | **Heure de pointe** (niv. **50**) | gyrophare orange et musique rapide quand la file dépasse 12 | +25 % de vitesse pendant 60 s, puis 4 min de repos |

Totaux : capacité **+12 % sur toutes les remontées, télésiège compris** (aujourd'hui +18 % sur le téléski seul, ce qui est peu visible une fois le télésiège construit), patience en file +30 s, remises −15 %, note +1.
**Variantes** : l'Heure de pointe en (a) **impulsion de 60 s** (recommandé, l'effet se voit et reste borné) ou (b) **+20 % permanent tant que la file est longue** (version actuelle : à elle seule, +5 points de recette quand les remontées bloquent).

### 3.3 Restauration et petits endroits (niveau 7, vers 11 min)

| n° | Aujourd'hui | Proposé | Ce qu'on voit | Avant → après |
|---|---|---|---|---|
| 1 | Chocolat bien chaud : buvette +2 points (**sans effet**) | **Chocolat bien chaud** | de la vapeur au-dessus des tasses du comptoir | sur 100 clients, 45 → 47 prennent un chocolat |
| 2 | Skis bien fartés : location +2 % (**sans effet**) | **Skis bien fartés** | des skis qui brillent sur le râtelier de la location | location 4,00 → 4,08 € |
| 3 ◆ | Casiers bien rangés : +2 points | **Terrasse au soleil** | 2 tables et des parasols ; des skieurs s'assoient, tasse en main | 47 → 50 sur 100 |
| 4 | Crêpes au sucre : buvette +2 % (**sans effet**) | **Crêpes au sucre** | panneau « Crêpes » et crêpière fumante | prix de la buvette +2 % |
| 5 | Terrasse au soleil : +2 points (**sans effet**) | **Casiers bien rangés** | casiers repeints et numérotés | petits endroits : +2 clients sur 100 |
| 6 ◆ | Fournisseurs : −5 % | **Photo souvenir** | un photographe au point photo, avec un flash | petits endroits : +3 clients sur 100 |
| SA ★ | Plat du jour (niv. 30, **sans effet**) | **Plat du jour** (niv. **14**) | une ardoise devant la buvette, le plat change à chaque session | buvette : +5 clients sur 100 |
| 7 | Photo souvenir : +2 points | **Fournisseurs de la vallée** | un petit camion de livraison garé derrière la buvette | pastilles des services −5 % |
| 8 | Pack casque et bâtons : +3 points (**sans effet**) | **Pack casque et bâtons** | des casques alignés sur une étagère | pack de location +3 sur 100 |
| 9 ◆ | Vin chaud maison : +3 % (**sans effet**) | **Vin chaud maison** | un chaudron fumant et une guirlande qui s'allume le soir | prix de la buvette +3 % |
| 10 | Banc chauffant : +2 points (**sans effet**) | **Banc chauffant** | un banc avec des braises sur la terrasse | buvette +1 sur 100 |
| 11 | Remises fournisseurs : −5 % | **Remises fournisseurs** | un tampon « Remise » sur les factures du comptoir | pastilles −5 % |
| 12 ◆ | Luge du soir : +3 points | **Luge du soir** | des lanternes le long de la piste de luge, allumées la nuit | prix des petits endroits +3 % |
| 13 | Recettes de Steve : prix +3 % | **Recettes de Steve** | le carnet de Steve ouvert sur le comptoir | petits endroits +2 sur 100 |
| 14 | Achats groupés : −5 % | **Achats groupés** | des palettes de caisses derrière la buvette | pastilles −5 % |
| SB ★ | Service en terrasse (niv. 90, **sans effet**) | **Service en terrasse** (niv. **75**) | un serveur circule entre les tables | buvette et petits endroits servent 2 clients à la fois |

Totaux : **inchangés** (buvette +11 points, petits endroits +7, prix +5 % / +2 % / +3 %, pack +3, remises −15 %). Seuls l'ordre et ce qu'on voit changent.
**Variante** : Service en terrasse au niveau 75 (recommandé) ou 60. Au niveau 60, la simulation montre +12 % de recette vers 3 h par rapport à aujourd'hui, au-dessus de la limite de 10 %.

### 3.4 Pistes et neige (niveau 10, vers 15 min)

| n° | Aujourd'hui | Proposé | Ce qu'on voit | Avant → après |
|---|---|---|---|---|
| 1 | Balisage soigné : note +1 (**sans effet**) | **Balisage soigné** | des jalons orange le long de la piste de Steve | note des pistes +1 |
| 2 | Neige tassée : usure −5 % (**sans effet**) | **Neige tassée** | la piste brille un peu plus | reste « damée » 640 → 674 passages |
| 3 ◆ | Dameuse rodée : +5 % | **Dameuse rodée** | phares et gyrophare sur la dameuse, trace plus nette | dameuse +10 % : 6,0 → 6,6 m/s |
| 4 | Pistes damées : arrivées +2 % | **Pistes damées** | un panneau « Pistes damées ce matin » | arrivées +2 % |
| 5 | Filets et matelas : note +1 (**sans effet**) | **Filets et matelas** | filets rouges au bord, matelas autour des pylônes | note des pistes +1 |
| 6 ◆ | Neige du matin : −5 % (**sans effet**) | **Canons d'appoint** | 2 canons à neige qui soufflent le matin et la nuit | usure −10 % |
| SA ★ | Neige de culture (niv. 25, **sans effet**) | **Neige de culture** (niv. **16**) | les canons couvrent toute la piste | la neige ne descend jamais sous « Bonne » |
| 7 | Dameuse chauffée : +5 % | **Dameuse chauffée** | de la fumée sort de l'échappement de la dameuse | dameuse +5 % |
| 8 | Pistes élargies : note +1 (**sans effet**) | **Pistes élargies** | les jalons s'écartent, la piste est plus large | note des pistes +1 |
| 9 ◆ | Canons d'appoint : −5 % (**sans effet**) | **Panorama noté** | une table d'orientation au sommet | arrivées +2 % et note +1 |
| 10 | Panorama noté : +2 % | **Neige du matin** | traces fraîches de damage le matin | usure −5 % |
| 11 | Bosses sculptées : note +1 (**sans effet**) | **Dameuse à treuil** | un treuil sur la dameuse dans la pente | dameuse +5 % |
| 12 ◆ | Dameuse à treuil : +10 % | **Canons sur les crêtes** | des canons sur la crête, panaches visibles de loin | usure −10 % |
| 13 | Neige d'altitude : −10 % (**sans effet**) | **Bosses sculptées** | un champ de bosses sur le bord de la piste | note des pistes +1 |
| 14 | Canons sur les crêtes : −5 % (**sans effet**) | **Pisteur-secouriste** | un pisteur en rouge patrouille sur la piste | note de la station +1 |
| SB ★ | Ski de nuit (niv. 80, repli +3 %) | **Ski de nuit** (niv. **50**) | lampadaires allumés sur la piste la nuit, skieurs de nuit | la nuit, autant d'arrivées que le jour (le jour/nuit existe maintenant) |

Totaux : note des pistes +5 (aujourd'hui +4, plafond 5), usure −30 %, dameuse +20 %, arrivées +4 % (inchangés), note de la station +1 (prise à la Réputation).
**À chiffrer avec le Lead** : ce que vaut la nuit aujourd'hui (moins d'arrivées ?) pour régler le Ski de nuit complet.

### 3.5 Équipe (niveau 13, vers 22 min)

| n° | Aujourd'hui | Proposé | Ce qu'on voit | Avant → après |
|---|---|---|---|---|
| 1 | Tablier neuf : vitesse +2 % | **Tablier neuf** | tous les employés en tablier aux couleurs de la station | vitesse +1 % (les 3 postes) |
| 2 | Formation express : qualités −3 % | **Formation express** | un tableau « Formation » dans le chalet | pastilles des employés −3 % |
| 3 ◆ | Pause chocolat : +3 % | **Pause chocolat** | un coin pause avec thermos derrière le guichet ; les employés reviennent en courant | vitesse +4 % : Léa 20 → 20,8 clients/min |
| 4 | Badge : patience +5 s | **Badge du personnel** | un badge doré sur chaque employé | patience à tous les postes +5 s |
| 5 | Rotation des postes : +2 % | **Rotation des postes** | un planning affiché derrière le comptoir | vitesse +1 % |
| 6 ◆ | Uniformes de Steve : satisfaction +1 (**sans effet**) | **Uniformes de Steve** | tout le personnel en veste rouge de Steve | vitesse +3 % et note de la station +1 |
| SA ★ | Encaisser à deux (niv. 35, **sans effet**) | **Encaisser à deux** (niv. **18**) | quand tu sers à côté d'un employé, vous faites un « check » de la main | l'employé va 25 % plus vite tant que tu sers |
| 7 | Caisse rapide : +3 % | **Recrutement au village** | une affiche « On embauche ! » au village | embauche −10 % |
| 8 | Recrutement : embauche −10 % | **Caisse rapide** | un tiroir-caisse neuf qui claque | vitesse +1 % |
| 9 ◆ | Tutorat : −4 % | **Repas du personnel** | une table du personnel près du chalet, à midi | vitesse +4 % |
| 10 | Repas du personnel : +2 % | **Tutorat** | un ancien montre les gestes à un jeune | pastilles des employés −4 % |
| 11 | Esprit d'équipe : patience +5 s | **Esprit d'équipe** | photo d'équipe accrochée au guichet | patience à tous les postes +5 s |
| 12 ◆ | Logement du personnel : +3 % | **Logement du personnel** | un petit chalet du personnel apparaît | vitesse +3 % |
| 13 | Plans de formation : −4 % | **Maîtres du métier** | un médaillon « Maître » sur les plus anciens | vitesse +1 % |
| 14 | Maîtres du métier : +3 % | **Plans de formation** | un classeur de plans sur le bureau | pastilles des employés −4 % |
| SB ★ | Polyvalence (niv. 100, **sans effet**) | **Polyvalence** (niv. **60**) | un employé sans client depuis 10 s court aider le poste le plus chargé | les files des postes s'équilibrent |

Totaux : vitesse +18 % **sur les 3 postes** (guichet, location, buvette ; aujourd'hui sur le guichet seulement), plafond commun du guichet avec l'Accueil inchangé (35 %) ; remises −11 %, embauche −10 %, patience +10 s, note +1.

### 3.6 Événements et Fête (niveau 16, vers 33 min)

Idée de la branche : **chaque compétence ajoute un élément au spectacle de la Fête**. Une Fête de fin de branche n'a plus rien à voir avec la première. Aucune ne change le ×2.

| n° | Aujourd'hui | Proposé | Ce qu'on voit | Avant → après |
|---|---|---|---|---|
| 1 | Fanions de fête : Fête +15 s | **Fanions de fête** | des fanions sur le front de neige pendant la Fête | Fête 3:00 → 3:15 |
| 2 | Chaussures légères : Vitesse +30 s | **Clochettes** | des clochettes sonnent au lancement de la Fête | Fête +15 s |
| 3 ◆ | Clochettes : Fête +15 s | **Annonce au micro** | une voix au haut-parleur : « C'est la Fête ! » ; une navette arrive | +4 skieurs au début de chaque Fête |
| 4 | Annonce au micro (**sans effet**) | **Lampions** | des lampions allumés pendant la Fête et la nuit | Fête +15 s |
| 5 | Lampions : Vitesse +30 s | **Musique d'ambiance** | une enceinte et des notes de musique au pied des pistes | note de la station +2 pendant la Fête |
| 6 ◆ | Musique (**sans effet**) | **Calendrier des fêtes** | un grand calendrier sur le chalet, cases cochées | réserve de boosts 5 → 7 |
| SA ★ | Fête du samedi (niv. 40, à moitié codée) | **Fête du samedi** (niv. **22**) | une banderole « Fête du samedi » à la 1re connexion du jour | +1 Fête offerte par jour, plafond quotidien +5 min |
| 7 | Feux de Bengale : Fête +15 s | **Feux de Bengale** | des feux rouges sur la neige pendant la Fête | Fête +15 s (4:00 au total) |
| 8 | Carnet des fêtes (**sans effet**) | **Carnet des fêtes** | une page de carnet s'affiche à l'objectif | 1 objectif sur 3 offre un boost (voir question 6) |
| 9 ◆ | Grand bal : Fête +15 s | **Moniteurs déguisés** | 2 moniteurs costumés (renne, bonhomme de neige) dansent près du guichet | pendant la Fête, patience au guichet +10 s |
| 10 | Calendrier : réserve +2 | **Chaussures légères** | des étincelles sous les pieds de l'avatar pendant le boost | Vitesse +30 s |
| 11 | Moniteurs déguisés (patience) | **Feu de camp** | un feu de camp au pied des pistes, la nuit et pendant la Fête | Vitesse +60 s |
| 12 ◆ | Feu de camp : Vitesse +60 s | **Retraite aux flambeaux** | une descente aux flambeaux à chaque Fête | la navette de la Fête passe de 4 à 8 skieurs |
| 13 | Retraite aux flambeaux (**sans effet**) | **Bonshommes de neige** | 3 bonshommes de neige apparaissent sur le front de neige | Vitesse +30 s |
| 14 | Festival d'hiver (**sans effet**) | **Festival d'hiver** | une bannière à chaque nouvelle étoile | chaque nouvelle étoile offre une Fête |
| SB ★ | Grande Fête (niv. 110, à moitié codée) | **Grande Fête** (niv. **60**) | feux d'artifice ; la Fête dure 6 min | une fois par jour, toujours ×2 ; plafond +5 min |

Totaux : Fête +60 s, Vitesse +2 min, réserve +2, plafond quotidien +10 min (inchangés) ; navette de la Fête 4 → 8 skieurs.

### 3.7 Réputation et Guide des Neiges (niveau 20, vers 47 min)

| n° | Aujourd'hui | Proposé | Ce qu'on voit | Avant → après |
|---|---|---|---|---|
| 1 | Livre d'or : réputation +4 % (**sans effet**) | **Livre d'or** | un pupitre près du guichet ; des skieurs s'arrêtent pour écrire | la note monte 4 % plus vite |
| 2 | Sourire de Marcel : +1 (**sans effet**) | **Sourire de Marcel** | Marcel salue les skieurs de la main | note de la station 76 → 77 |
| 3 ◆ | Bulles claires (**sans effet**) | **Bulles claires** | les skieurs mécontents montrent une bulle avec leur problème ; le tableau de la station surligne le problème n° 1 | on sait quoi corriger |
| 4 | Toilettes propres : +1 (**sans effet**) | **Toilettes propres** | la cabane des toilettes repeinte | note +1 |
| 5 | Avis des habitués : +4 % (**sans effet**) | **Avis des habitués** | un tableau de petits mots au chalet | la note monte 4 % plus vite |
| 6 ◆ | Plan des pistes : +1 (**sans effet**) | **Plan des pistes** | un grand plan illustré au départ des pistes | arrivées +2 % |
| SA ★ | Carnet du Guide (niv. 45, **sans effet**) | **Carnet du Guide** (niv. **26**) | 10 min avant la visite du Guide des Neiges, ses 3 critères s'affichent | tu peux préparer ta station |
| 7 | Panneau des records : +4 % (**sans effet**) | **Panneau des records** | un panneau « Skieurs servis aujourd'hui : 1 245 » | la note monte 4 % plus vite |
| 8 | Photographe : arrivées +2 % | **Photographe** | un photographe mitraille le front de neige | beauté +5 % |
| 9 ◆ | Accueil des familles : +1 (**sans effet**) | **Accueil des familles** | une aire pour les enfants avec un bonhomme de neige géant | note +1 |
| 10 | Réponses aux avis : +4 % (**sans effet**) | **Réponses aux avis** | Marcel au téléphone dans le chalet | la note monte 4 % plus vite |
| 11 | Station photogénique : beauté +5 % (**sans effet**) | **Station photogénique** | des cadres photo de la station aux points de vue | beauté +5 % |
| 12 ◆ | Label « Station familiale » : +2 % | **Label « Station familiale »** | un grand panneau du label au parking | arrivées +2 % |
| 13 | Vitrine de Steve : beauté +5 % (**sans effet**) | **Vitrine de Steve** | une vitrine avec les objets de Steve | la note monte 4 % plus vite |
| 14 | Critiques élogieuses : +4 % (**sans effet**) | **Critiques élogieuses** | un article de journal encadré au guichet | arrivées +2 % |
| SB ★ | Ambassadeurs (niv. 120, **sans effet**) | **Ambassadeurs** (niv. **70**) | à chaque nouvelle étoile, une vague de skieurs « fans » avec écharpes | +10 % d'arrivées pendant 10 min |

Totaux : vitesse de réputation +20 %, beauté +10 % (inchangés), note de la station +3 (aujourd'hui +4 : 1 point passe aux Pistes), arrivées +6 % (aujourd'hui +4 %). Plafond total des arrivées (+30 %) inchangé.

---

## 4. Effet sur la courbe et travail demandé

### 4.1 Simulation (exécutée localement le 2026-12-09)

Méthode : script provisoire `arbre_atelier_sim.py` (dans le dossier de travail de l'agent ; à verser dans `tools/validation/` sous le nom `economy_skilltree_feel_sim.py` après l'atelier). Il **lit la vraie Config** de l'arbre et réutilise `skilltree_xp_sim.py` (niveaux et ❄) et `economy_upgrades_sim.py` (pastilles achetées, « recette possible » = clients servis × dépense). Scénario central, deux façons de dépenser ses ❄ : **réparti** (règle actuelle des simulations) et **concentré** (on finit sa branche, ce que les paliers encouragent). Contrôle : le script retrouve les mêmes nombres de compétences que `skilltree_xp_sim.py` (26 à 1 h, 60 à 3 h, 112 à 10 h). Fête, boosts, remises, patience et note ne sont pas comptés (comme dans les autres simulations).

Gain de recette apporté par l'arbre (recette avec l'arbre ÷ sans l'arbre) :

| | 15 min | 25 min | 1 h | 2 h | 3 h | 4 h | 6 h et après |
|---|---|---|---|---|---|---|---|
| Aujourd'hui, **en jeu** (concentré) | +2 % | +1 % | +7 % | +12 % | +10 % | +9 % | +20 à +21 % |
| Aujourd'hui, **sur le papier** (concentré) | +2 % | +1 % | +7 % | +14 % | +13 % | +30 % | +35 à +37 % |
| **Proposé A** (concentré) | +4 % | +4 % | +10 % | +16 % | +23 % | +24 % | +39 à +40 % |
| Proposé B, paliers ×1,5 (concentré) | +6 % | +5 % | +13 % | +22 % | +30 % | +31 % | +48 % |

**Accélération par rapport à aujourd'hui** (pire moment entre 10 min et 10 h) :

| Variante | contre l'arbre sur le papier | contre le jeu actuel |
|---|---|---|
| **A « même puissance »** (recommandée) | **+7 % (réparti) · +9 % (concentré)** | +16 % |
| B « paliers ×1,5 » | +12 % · +15 % | +23 % |
| C « petits pas sans chiffre, tout dans les paliers » | +7 % · +9 % | +16 % |

Lecture :
- **La variante A respecte la limite d'environ 10 %** par rapport à l'arbre validé. Le pic (+9 %) arrive **vers 3 h**, quand le Service en terrasse arrive plus tôt (niveau 75 au lieu de 90). Au niveau 60, le pic monterait à **+12 %**.
- Contre le **jeu actuel**, l'écart est de **+16 %**, mais il ne vient presque pas de la refonte : **brancher les 48 compétences qui ne font rien aujourd'hui, avec les valeurs actuelles, coûte déjà +16 %** (21 % → 37 %). Ce rattrapage était prévu depuis DEC-046.
- La variante B dépasse la limite (+15 %). Pour la prendre, il faudrait retirer autant de force aux pastilles (question 1).
- **Signatures** : une joueuse concentrée obtient la 1re à **15 min** (aujourd'hui 33 min). Une joueuse qui répartit l'obtient toujours vers 1 h 35, car il faut d'abord 6 maillons de la même branche (question 4).
- **Moments forts** (palier ou signature) : 22 avant 3 h sur 61 achats ; écart médian **7 min** (concentré) ou **4 min** (réparti). 1er palier à **6 min 15** (Navette du ski-club), 2e à 10 min 35 (concentré).
- Limite du modèle : avant 12 min 41, le modèle ne connaît que les pastilles du carnet, donc les chiffres de 10 et 15 min sont des ordres de grandeur. **Les 10 premières minutes devront être revues en Play** (porte G2).

### 4.2 Travail demandé (estimation en heures d'agent, variante A)

| Qui | Tâche | Heures |
|---|---|---|
| Lead | Config : 112 effets, niveaux des signatures, nouveaux chiffres (saisonnier, capacité sur toutes les remontées, vitesse sur les 3 postes, navette par groupes) ; tests des plafonds | 4 |
| Lead | **Brancher les chiffres sans effet** : parts et prix de la buvette et de la location, patience en file, usure de la neige, note des pistes, satisfaction, vitesse de réputation, beauté, Fêtes offertes. À noter : la ligne de pastilles « patience en file » du téléski n'est lue par aucun service non plus | 7 |
| Lead | **Règles des 13 signatures non codées** et des 5 règles de la branche Fêtes (car, files partagées, heure de pointe, plat du jour, terrasse, neige de culture, ski de nuit, encaisser à deux, polyvalence, Fête du samedi, Grande Fête, carnet du Guide, ambassadeurs…) | 20 |
| Lead | **Objets visibles** : emplacements fixes par compétence (affichés si la compétence est acquise), véhicules (navette, car, bus), personnages (saisonnier, pisteur, photographe, moniteurs, serveur ; après les avatars de U4) | 10 |
| ui-ux | Fiche avant → après (valeurs actuelles en unités du jeu), « Prochain palier : encore N achats », bannière de palier, son par branche, vue de 2 s sur l'endroit (passable, réglable dans Paramètres), 112 textes | 14 |
| Art | Nouveaux objets (minibus, autocar, bus jaune, kiosque, ardoise, chaudron, bornes, canons à neige, table d'orientation…) ; le reste réutilise les décors existants (lanternes, fanions, bancs, bonshommes de neige) | 10 à 12 |
| Économie | Valeurs finales après l'atelier, script versé dans `tools/validation/`, mise à jour de `ARBRE_COMPETENCES_XP.md` | 4 |
| **Total** | | **≈ 70 h** (le plan U2 prévoyait 34 h pour toute la phase) |

**Proposition pour tenir le calendrier** : un **lot 1 au lancement** avec les 4 branches qu'on voit dans la 1re heure (Accueil, Remontées, Services, Pistes) : environ **35 h**. Le **lot 2** (Équipe, Fêtes, Réputation) suivrait après le lancement ou en U4. En attendant, ces 3 branches gardent leurs effets actuels et la nouvelle fiche avant → après.

---

## 5. Questions pour l'atelier (avec ma recommandation)

| # | Question | Ma recommandation |
|---|---|---|
| 1 | **Quelle force pour l'arbre ?** A « même puissance » (+9 % au plus), B « paliers ×1,5 » (+15 %), ou B en retirant autant de force aux pastilles pour garder la courbe ? | **A**, car ce qui manque aujourd'hui, c'est surtout de voir l'effet. On reteste sur PS5 ; si l'effet ne se sent toujours pas, on passe à B compensé. |
| 2 | **Les petits pas** : un petit chiffre plus un objet visible (A), ou l'objet seul, tout le chiffre allant au palier suivant (C, même courbe) ? | **A** : chaque achat montre un avant → après, même petit. C rend les paliers plus forts, mais les petits pas peuvent sembler vides. |
| 3 | **Palier 6 de l'Accueil** : le saisonnier (a), une 2e fenêtre (b) ou « Coup de main » (c) ? | **(a) le saisonnier** : un personnage qui arrive, c'est ce qu'on remarque le plus. |
| 4 | **Signature A** : après 6 maillons de la branche (aujourd'hui) ou après 3 (1er palier) ? | **Garder 6**, avec les niveaux abaissés (10 à 26) et la fiche « Prochain palier » qui pousse à se concentrer. Passer à 3 donnerait 7 signatures dès la 1re heure, ce qui ferait trop de nouvelles règles d'un coup. |
| 5 | **Vue sur l'endroit après l'achat** : à chaque achat, aux paliers et signatures seulement, ou jamais ? | **Paliers et signatures seulement** (2 s, passable, désactivable). Pour les petits pas, l'objet apparaît avec un repère qui clignote, sans couper le jeu. |
| 6 | **Boosts Vitesse dans la branche Fêtes** : la vitesse ×2 est libre tant que les skis ne sont pas débloqués (DEC-071 point 3), donc « Vitesse +30 s » ne sert à rien avant. On garde ? | Le tableau §3.6 retire déjà la Vitesse des 6 premiers maillons (Chaussures légères passe en n° 10). Pour les n° 10, 11 et 13 : on garde **si les skis arrivent avant le niveau 16 environ** (≈ 33 min), sinon on les remplace par des éléments de Fête. Tant que les skis ne sont pas acquis, le Carnet des fêtes offre une **Fête** au lieu d'une Vitesse. |
| 7 | **Heure de pointe** : impulsion de 60 s (a) ou +20 % permanent quand la file est longue (b) ? | **(a)** : on voit le gyrophare s'allumer, et l'effet reste borné. |
| 8 | **Ordre de travail** : tout l'arbre au lancement, ou lot 1 (Accueil, Remontées, Services, Pistes) au lancement puis le lot 2 ? Et la branche **Village**, verrouillée alors que le village existe : on l'ouvre maintenant ? | **Lot 1 au lancement** (≈ 35 h). **Village plus tard**, revu avec le village V2 et le même principe (objets visibles au village). |

Après l'atelier : je fixe les valeurs choisies, je verse la simulation dans `tools/validation/`, je mets à jour `ARBRE_COMPETENCES_XP.md`, et le Studio Director note la décision (nouvelle DEC qui remplace les tableaux du §2.3 validés en DEC-046).

---

## 6. Décisions de l'atelier (DEC-074, 2026-12-08) et suite donnée (2026-12-09)

### 6.1 Ce que le créateur a choisi et ce que l'économie en a fait
| # | Choix du créateur | Suite donnée (`ARBRE_COMPETENCES_XP.md` v2) |
|---|---|---|
| 1 | Force **A** (même puissance, visible ; au plus +9 % de vitesse de partie) | Valeurs du §3 gardées ; simulation : **+8,3 %** au pire (§6.3). Retest sur PS5 ; si l'effet ne se sent pas, on passera à B compensé. |
| 2 | Petits achats **A** : un petit chiffre + un objet qui apparaît | Les 112 compétences ont un chiffre et un objet fixe (§2.3 v2). |
| 3 | Palier 6 de l'Accueil : **le saisonnier** | ACC-06 : +0,30 caissier (chiffre nouveau `CounterHelper`, plafond 0,30). |
| 4 | Signature A après 6 achats (niveaux abaissés) ; **signature B = vrai « game changer », débloqué en montant de niveau** | Signatures A aux niveaux 10 à 26. **Les 7 signatures B sont réécrites** (§6.2) ; leurs niveaux sont des niveaux ronds (40 à 70) où l'on gagne justement les 2 ❄ de la signature. |
| 5 | Caméra aux paliers et signatures (2 s, passable) ; repère clignotant pour les petits achats | Repris tel quel (travail ui-ux). |
| 6 | Vitesse remplacée par des éléments de Fête tant que les skis ne sont pas débloqués (par défaut, réversible) | Aucune Vitesse dans les maillons 1 à 9 des Fêtes ; les maillons 10, 11, 13 allument leur objet pendant la Fête et ajoutent 2 skieurs à la navette de la Fête avant les skis, puis donnent **en plus** leur Vitesse (rien n'est retiré) ; le Carnet des fêtes offre une Fête avant les skis. |
| 7 | Heure de pointe : **coup de boost de 60 s** avec gyrophare | Devient la signature B des Remontées : un **levier** à tirer soi-même (60 s, +20 % sur toutes les remontées, 4 min de repos) ; Marcel le tire (40 s) si la file dépasse 12 depuis 30 s. +20 % et non +25 % : c'est le plafond temporaire validé (§2.2). |
| 8 | Lot 1 au lancement (Accueil, Remontées, Services, Pistes), puis les 3 autres ; Village plus tard | Le travail du Lead et de l'ui-ux ci-dessous porte sur le lot 1 ; le lot 2 garde ses effets actuels jusqu'à sa livraison (simulé : +8,3 % au pire, §6.3). |

### 6.2 Les 7 signatures B « game changer » (à montrer au créateur)
Chacune change la façon de jouer et se voit dans le monde. Aucune ne donne d'argent, aucune n'est vendue, la Fête reste ×2, les plafonds sont tenus.

| Branche | Game changer (niveau) | Ce qui change pour toi | Ce que tu vois |
|---|---|---|---|
| Accueil | **Le car de Steve** (40) | Tu fais venir **30 skieurs d'un coup** en sonnant la cloche du guichet, quand tu veux (toutes les 8 min) : pile au début d'une Fête, ou juste après un coup de levier. Et plus personne ne quitte la file du guichet. | le vieux car rouge de Steve qui se gare, les skieurs qui en descendent |
| Remontées | **Heure de pointe** (50) | Tu tires un **levier rouge** : toutes les remontées vont **+20 % plus vite pendant 60 s**, la file fond. Si tu es loin, Marcel le tire pour toi (moins longtemps). | gyrophares orange, musique rapide, chrono |
| Services | **Service en terrasse** (70) | **Les files rapportent** : un serveur vend des chocolats aux skieurs qui attendent aux remontées, et les comptoirs servent 2 clients à la fois. | le serveur et son plateau le long des files |
| Pistes | **Ski de nuit** (50) | **Chaque nuit devient une nocturne** : pistes éclairées et **+20 % de skieurs la nuit**. Une nuit, c'est juste le temps d'un coup de levier. | lampadaires allumés, skieurs à la frontale |
| Équipe | **Polyvalence** (60) | **L'équipe s'organise seule** : un employé sans client court aider le poste le plus chargé, même l'embarquement d'une remontée (+5 %). | les employés qui courent d'un poste à l'autre |
| Fêtes | **Grande Fête** (60) | **La Fête devient une course** : feux d'artifice, puis 4 lanternes dorées à ramasser dans la vallée, chacune prolonge la Fête de 15 s. | feux d'artifice, lanternes qui brillent |
| Réputation | **Ambassadeurs** (70) | **Ta note fait venir des fans** : au-dessus de 88, chaque point de note = +1 % de skieurs (jusqu'à +5 %). Décorer et damer rapporte des skieurs qu'on voit. | fans en écharpe, banderole à chaque étoile |

Elles se combinent : sonner le car au début d'une Fête, tirer le levier quand il arrive, profiter d'une nocturne. C'est le passage de « je regarde ma station » à « je mène ma station ».

### 6.3 Effet sur la courbe (simulation exécutée localement le 2026-12-09)
`py -I -X utf8 tools/validation/economy_skilltree_feel_sim.py` → **« TOUS LES CONTRÔLES PASSENT »** (12 contrôles ; détail : `ARBRE_COMPETENCES_XP.md` §4 bis).
- Accélération de la partie par rapport à l'arbre validé : **+7,0 % (réparti) · +8,3 % (concentré)** au pire, vers 3 à 4 h ; atelier A d'origine : +7,0 % · +9,3 %. Les nouvelles signatures B ne relèvent pas la pointe ; elles ajoutent +5,3 % en fin de partie (nocturnes, ambassadeurs) et la Grande Fête au plus +3,3 % sur l'heure (dans le plafond quotidien de Fête).
- Au lancement (lot 1 v2, lot 2 tel qu'aujourd'hui) : +6,2 % · +8,3 %.
- 1er game changer à **1 h 52** pour une joueuse qui finit sa branche (v1 : 2 h 59) ; **5 h 19** si elle répartit ses ❄ (limite de « l'achat final de la branche », à regarder en Play).

### 6.4 Travail demandé (lot 1 seulement)
- **Lead** : Types (chiffres `CounterHelper`, `LiftRepairSpeed` ; règles `ClubShuttle`, `TrainShuttle`, `EmileBus`, `RushHour` au levier) ; Config des branches ACC, REM, SER, PIS, `SignatureLevel` v2, plafonds nouveaux, `SignatureRules` ; branchement des chiffres sans effet du lot 1 ; règles des signatures A et B du lot 1 ; objets fixes par compétence ; tests à mettre à jour (liste précise : `ARBRE_COMPETENCES_XP.md` §7.1).
- **ui-ux** : fiche avant → après, « Prochain palier », bannière et son de palier, vue de 2 s, repère clignotant, fiche « Au bout de la branche », cloche, levier et chrono, toast « Nocturne ! », 64 textes.
- **Économie** (en même temps que le Lead) : niveaux v2 dans `skilltree_xp_sim.py` pour garder `economy_progression_check.py` vert ; relancer `economy_skilltree_feel_sim.py`.
