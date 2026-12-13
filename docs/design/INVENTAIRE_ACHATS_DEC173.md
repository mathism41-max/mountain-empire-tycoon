# Inventaire des achats d'après le carnet et courbe de la base du jeu (DEC-172, DEC-173)

Date : 2026-12-13. Auteur : lead-luau-developer. Pour : game-economy-designer (attribution de chaque achat simulé de `Config/EconomyMult` à un objet réel).
Statut : **modèle exécuté localement** (`py -3 -I -X utf8 tools/code/base_curve_dec173.py [-v] [--dump]`, lecture seule de la Config). **Rien n'a été vu en jeu** : aucun Play, aucune valeur de Config changée.

## En bref

1. **La base du jeu monte de x37, pas de x12**, du carnet à « tout acheté » (544 €/s → 20,1 k €/s dans le modèle, `SpendFactor` 2 compris, arbre de compétences non compté : jusqu'à x1,35 de plus).
2. **Elle ne plafonne pas à 80 skieurs.** Au-delà du plafond simulé, les clients « agrégés » paient comme les autres (`VisitorRules`, mode guichet). Le « plateau » de 6 k €/s vu au test des amis vers 1 h est un point de passage : le modèle donne 5,0 k €/s à 1 h dans le jeu actuel, ce qui confirme le calage.
3. Dans l'ordre jouable (le moins cher d'abord, prix actuels), la base vaut **x1,36 après 85 achats**, **x10 après 219**, **x12 après 250**, et **x37 après 435**. La moitié de la croissance (en log) arrive après 177 achats, 90 % après 380.
4. **Seuls 187 achats sur 437 bougent la base.** Les 250 autres ne changent rien à la recette : capacité du téléski, sièges du télésiège, guichet (confort, niveaux), terrasse, dameuse, employés Location et Buvette, grand chalet (sauf la suite), après-chalet. Ils sont idéaux pour le bonus multiplicatif : leur gain réel est exactement `Gain`.
5. **Conséquence pour `EconomyMult`** : l'hypothèse `Base = { Growth = 12, SaturationPurchases = 85 }` est fausse en forme et en taille. Il faut caler le bonus **objet par objet** : `Gain_i = max(0, (1 + RealGain) / g_i − 1)`, avec g_i dans les tableaux ci-dessous. Même ainsi, 10 objets dépassent seuls le gain visé (x2 à x3 en tout, surtout la 3e section du télésiège, à x1,77).
6. **Portes non monétaires** : en 1 h 25, un joueur accueille au plus environ 10 à 17 k clients. Il ne peut donc atteindre ni les niveaux 2 et 3 des commerces du village (15 k à 65 k clients), ni l'école niv. 2 (20 k), ni l'hôtel niv. 2 (40 k), soit 16 objets. L'hôtel (6 000 clients et 3 flocons) n'arrive au mieux que vers 1 h 10.
7. **Les 7 ouvreurs proposés** : 1re section du télésiège, 3e section du télésiège, fondations du grand chalet, porte du village, toit du grand chalet, salon du grand chalet, suite du grand chalet (§7).

## 1. Modèle (ce n'est pas un miroir du serveur)

Régime établi, débits par minute, écrit d'après le code lu le 2026-12-13 : `VisitorService.counterEnv` et `computeEnv`, `VisitorRules` (`TicketPrice`, `AutoPaid`, `arrive`), `UpgradeRules`, `CrewRules.PostRate`, `DomainRules`, `VillageRules.Env` et les `V1Rules`.

- Arrivées A = 1,5 × produit des pastilles Arrivals × attractivité × (1 + % du village) × hôtel. La moyenne jour/nuit vaut 0,9.
- Guichet C = 15 × (Léa + renforts) × Equipment × niveaux 3 et 4 × (1 + 0,25 × Rapidité).
- Clients servis S = min(A, C).
- Ticket T = forfait (500, ou 800 avec 2 remontées en service) + ½ × location (400 + skis neufs + Gear).
- Recette client par minute = 0,4·T·A (part automatique, payée à l'arrivée) + S·(0,6·T + petits endroits + commerces du village + cours de l'école) + café (12 clients/min au plus) + bar d'altitude. Le tout est multiplié par `SpendFactor` (2) et par l'hôte VIP. On y ajoute les nuits d'hôtel par 20 min, qui ne passent pas par `SpendFactor`.

**Hypothèses écrites avant l'exécution (à vérifier en Play) :**
- attractivité de 1,06 au carnet ;
- 2e piste (+0,36) et 3e piste (+0,21) tracées juste après le télésiège ;
- flocons du Guide et étoiles non comptés dans les achats.

**Recoupements :**
- 544 €/s au carnet, contre 480 €/s pris par l'économie ;
- 5,0 k €/s à 1 h dans le jeu actuel, contre environ 6 k €/s mesurés au test des amis (l'arbre et la Fête ne sont pas comptés).

**Mise à jour du 13/12 (après le lot 0 bis)** : `revenue()` parcourt désormais `owned` trié (avant, les plaques de commerce d'un même bâtiment s'écrasaient selon l'ordre du set). Résultat : « tout acheté » donne x37,4 au lieu de x37,0 ; le reste de la courbe ne bouge pas à la précision des tableaux.

**Limites :**
- les ordres d'achat sont des stratégies simulées, pas le comportement d'un joueur réel ;
- les apparences sont toutes supposées branchées.

## 2. Courbe de la base, du carnet à « tout acheté »

Ordre jouable = le moins cher d'abord parmi les achats ouverts (conditions de la Config : 3 sections avant les sièges, petit endroit avant la ligne commune, barres de niveau, 1 000 clients pour le village, 3 offres du village à la fois, lotissements après le village, grand chalet après le télésiège, après-chalet après la suite), aux **prix actuels** et au temps du jeu actuel.

| Achats après le carnet | Heure (jeu actuel) | Base (x carnet) | €/s de base |
|---|---|---|---|
| 21 | 0:01 | x1,04 | 566 |
| 45 | 0:05 | x1,16 | 631 |
| **85** (hypothèse de l'économie : x12) | 0:16 | **x1,36** | 740 |
| 120 | 0:29 | x1,64 | 892 |
| 150 | 0:43 | x2,35 | 1,28 k |
| 200 | 1:01 | x9,17 | 4,99 k |
| **219** (nombre d'achats de D(a)) | 1:06 | **x10,2** | 5,56 k |
| 250 | 1:16 | x12,0 | 6,53 k |
| 300 | 1:39 | x15,7 | 8,54 k |
| 350 | 2:12 | x20,9 | 11,4 k |
| 400 | 3:11 | x28,0 | 15,2 k |
| **435 (tout)** | 7:51 | **x37,0** | 20,1 k |

L'ordre « meilleur rendement d'abord » (borne haute de vitesse) donne x5,3 après 85 achats, x8,3 après 219, puis le même x37. La moitié de la croissance (en log) arrive après 111 achats au lieu de 177. **Le point sensible n'est donc pas un nombre d'achats, c'est le choix des objets** : la base ne bouge que par les 187 objets « porteurs » (§5). L'arbre de compétences (XP, pas de l'argent) ajoute au plus : arrivées x1,30, part du village x1,25, prix des petits endroits, de la location et de la buvette +10 %.

**Ce qui pèse le plus (gain marginal dans l'ordre jouable)** : 3e section du télésiège x1,77 (forfait 500 → 800 et attractivité +0,5), 2e piste x1,22, stand de vin chaud x1,15, 5e pastille des lignes d'accueil x1,12 à x1,145 (+15 %), 3e piste x1,11, hôtel niv. 2 x1,07, hôtel x1,06. Les familles : accueil x3,49 (50 achats), village x1,54, achats V1 x1,24, Gear x1,19, ligne commune des petits endroits x1,16, petits endroits x1,27, pistes x1,35.

**Calage proposé (à décider par l'économie)** : pour chaque objet réel attribué à un palier de gain visé `RealGain`, `Gain_i = max(0, (1 + RealGain) / g_i − 1)` ; un palier n'a donc plus un seul `Gain`. Les objets à g_i > 1 + RealGain (10 objets) dépassent la cible, d'un facteur x2,15 en tout si RealGain = 0,10, x3,05 si 0,06. Deux solutions : en faire des ouvreurs dont le `Jump` est réduit d'autant (la 3e section, §7), ou les placer là où un saut est voulu. Les 2 pistes sont des constructions libres, non éligibles, mais elles montent la base : à compter à l'heure où l'histoire les fait tracer.

## 3. Constats du code qui changent le calage (lus, non vus en jeu)

| Constat | Où | Effet sur le calage |
|---|---|---|
| Au-delà de 80 simulés, les clients agrégés paient forfait et location, petits endroits et commerces | `VisitorRules` (mode guichet, `arrive`) | Le plafond de 80 ne borne pas la recette ; seul le guichet (C = 441/min au maximum) pourrait le faire, et il reste au-dessus des arrivées (199/min au maximum) |
| `LiftRate` (sections et sièges du télésiège) n'est lu par aucun service | `VisitorService` | 30 sièges sans effet ; les sections n'agissent que par l'ouverture du télésiège à la 3e |
| Embauche, Rapidité, Amabilité et Renfort des postes Location et Buvette : aucun effet sur la recette (`OfferPrice` n'est lu que par le pack de l'arbre) | `VisitorService.counterEnv`, `CrewService` | 79 achats d'équipe sans effet (ceux du guichet aussi, tant que C > A) |
| Terrasse de la buvette (`BarShare`) : lue seulement avec la règle d'arbre `TerraceService` | `VisitorService.treeEnv` | 18 achats sans effet sans cette signature |
| Capacité du téléski, gare chauffée, niveaux du téléski : satisfaction et file seulement | `UpgradeRules.LiftPerMinute` | 48 achats sans effet sur l'argent |
| Grand chalet : réapparition, longue-vue, Fête (réputation) ; seule la suite paie (hôte VIP : 1 min de recette / 40 min, x1,025) | `EconomySummit` | 10 blocs sur 11 sans effet |
| Après-chalet : aucun effet de recette (couche `EconomyRenown` éteinte), prix **provisoires** | `AfterChaletService` | 21 achats sans effet |

## 4. Lignes ouvertes après le carnet (`MaxStepsPerLine` = 64)

Aucune ligne n'est « sans fin » : la plus longue en compte 30 (sièges). Le palier 4 (100 achats) devra donc puiser dans beaucoup de lignes.

| Ligne (clé `UP:` ou `CREW:`) | Pastilles après le carnet / total | Condition |
|---|---|---|
| WelcomeSign/Ads, Transport, Partners | 16/20, 16/20, 18/20 | — |
| TBar/Poles, Motor, Cable, HeatedStation | 12/15, 13/16, 12/14, 8/8 | gare chauffée : 2 étoiles |
| Counter/QueueComfort ; Counter/Level (niv. 2 à 4) | 12/12 ; 3 | barre de 3, 7 et 11 pastilles |
| Rental/Gear | 24/24 | location niv. 2 (Réveil) |
| Cafe/Terrace | 18/18 | — |
| SmallSpots/Common | 16/16 | un petit endroit construit |
| Chair/Sections ; Chair/Seats | 3/3 ; 30/30 | sièges après la 3e section |
| Groomer/Speed, Width, Comfort | 3, 4, 4 | niveau du joueur 8 à 70 |
| TBar niveaux 2 à 4 (`LVL:TBar#n`) | 3 | barre de 12, 30 et 45 pastilles |
| Staff Tickets : Speed, Kindness, Extra | 11/11, 12/12, 2/3 | — |
| Staff Rental et Bar : Hire, Speed, Kindness, Extra | 1, 11, 12, 3 chacun | — |

Soit 25 lignes de pastilles, 260 pastilles en tout. `UpgradeRules.BuyAllMax` = 100 par ligne et par pression ne gêne pas.

## 5. Inventaire (prix actuels en euros entiers, g = gain de base marginal dans l'ordre jouable)

Éligible au bonus : **oui** pour tout achat unique déduit du profil (aucun champ de plus) ; **non** pour les constructions libres (pistes, décor : répétables, boucle démolir puis reconstruire) ; **à trancher** pour les apparences (seulement si le modèle de la version est branché) et les styles de l'après-chalet (cosmétiques).

### 5.1 Lignes de pastilles

| Clé | Achats | Prix (1er → dernier) | Effet par pastille | g (produit) | Éligible |
|---|---|---|---|---|---|
| UP:WelcomeSign/Ads#5..20 | 16 | 10,9 k → 983 k | arrivées +15 % (n° 5) puis +1,5 % | x1,38 | oui |
| UP:WelcomeSign/Transport#5..20 | 16 | 16,9 k → 1,09 M | +15 % puis +1,5 % | x1,39 | oui |
| UP:WelcomeSign/Partners#3..20 | 18 | 26,2 k → 971 k | +15 % (n° 3 à 5) puis +1,5 % | x1,82 | oui |
| UP:TBar/Poles#4..15, Motor#4..16, Cable#3..14 | 37 | 9,8 k → 1,61 M | capacité +2,5 % | x1 | oui |
| UP:TBar/HeatedStation#1..8 | 8 | 4 k → 94 k | patience +10 puis +5 s | x1 | oui |
| LVL:TBar#2..4 | 3 | 15 k, 300 k, 1,5 M | satisfaction +1 | x1 | oui |
| UP:Counter/QueueComfort#1..12 | 12 | 3 k → 618 k | patience au guichet | x1 | oui |
| UP:Counter/Level#1..3 (niv. 2 à 4) | 3 | 15 k, 300 k, 1,5 M | patience +5 s, vitesse +5 % | x1 | oui |
| UP:Rental/Gear#1..24 | 24 | 6 k → 859 k | location +25 puis +20 € | x1,19 | oui |
| UP:Cafe/Terrace#1..18 | 18 | 5 k → 727 k | part de la buvette (arbre seulement) | x1 | oui |
| UP:SmallSpots/Common#1..16 | 16 | 7 k → 698 k | part des petits endroits +3 puis +1 | x1,16 | oui |
| UP:Chair/Sections#1..3 | 3 | 20 k, 40 k, 60 k | ouvre le télésiège à la 3e | x1,77 (la 3e) | oui |
| UP:Chair/Seats#1..30 | 30 | 12 k → 1 M | aucun (LiftRate non lu) | x1 | oui |
| UP:Groomer/Speed, Width, Comfort | 11 | 6 k → 150 k | dameuse (neige, confort) | x1 | oui |
| CREW:Tickets/Speed#1..11, Kindness#1..12, Extra#2..3 | 25 | 4 k → 436 k | guichet (inutile tant que C > A) | x1 | oui |
| CREW:Rental/Hire, Speed, Kindness, Extra | 27 | 5 k → 544 k | aucun | x1 | oui |
| CREW:Bar/Hire, Speed, Kindness, Extra | 27 | 4 k → 436 k | aucun | x1 | oui |

### 5.2 Objets uniques

| Clé | Prix | Effet | g | Condition | Éligible |
|---|---|---|---|---|---|
| BUILD:SkiLockers, PhotoSpot, KidsSledRun, MulledWineStand | 4 k, 6 k, 8 k, 30 k | petit endroit (50 % × 50 €, 20 % × 200, 30 % × 100, 25 % × 400) | x1,027 ; 1,042 ; 1,032 ; **1,150** | — | oui (un par genre ; démolir le retire) |
| 2e et 3e piste (construction) | ~8 k | attractivité +0,36, +0,21 | **x1,22**, x1,11 | télésiège | **non** |
| V1:School1, School2, School3 | 150 k, 250 k, 350 k | élèves 8 / 14 / 18 par min, cours 650 € | x1, x1, x1,045 | 1 500 clients | oui |
| V1:AltBar1, AltBar2 | 120 k, 180 k | ventes au sommet | x1, x1,008 | 4 000 clients, télésiège | oui |
| V1:Treehouse1, Treehouse2 | 200 k, 300 k | aucun (D9) | x1 | école ouverte | oui |
| V1:Hotel1, Hotel2, Hotel3 | 350 k, 500 k, 700 k | nuits 24 × 0,85 × 13 500 / aube, arrivées +4 % | x1, x1, x1,056 | 6 000 clients **et 3 flocons** | oui |
| V1:SchoolL2_1, SchoolL2_2 | 1 M, 1,4 M | élèves 19 / 20, cours 900 / 1 250 € | x1,012, x1,018 | **20 000 clients**, hôtel | oui |
| V1:HotelL2_1, HotelL2_2 | 2,4 M, 3,2 M | +20 suites à 54 000 €, arrivées +3 % | x1, x1,074 | **40 000 clients** | oui |
| VIL: 25 plaques (Gate 15 k … Inn3 525 k) | 15 k → 525 k (5,95 M en tout) | 17 plaques porteuses (arrivées ou commerces, g 1,015 à 1,044) ; 8 sans effet sur l'argent (Rescue, Fountain, XmasTree, Bandstand, Resto2, Rink2, StreetLights, Igloo2) | x1,54 (max x1,045 : Station1) | 1 000 clients, 3 offres à la fois, dans l'ordre | oui |
| VLV: 12 niveaux de commerces | 100 k → 600 k (4,6 M) | part × prix remplacés | x1,21 | **15 000 à 65 000 clients** | oui |
| LOT:1..6 | 850 k → 3,45 M (12,1 M) | arrivées +0,5 à +1,5 % | x1,04 | village complet, dans l'ordre | oui |
| GC:Found, Frame, Ground, Terrace, Floors, Roof, Spa, Chimneys, Lounge, Glass | 300 k → 3,8 M | réapparition, longue-vue, Fête | x1 | télésiège réparé, chaîne des blocs | oui |
| GC:Suite | 4,2 M | hôte VIP | x1,025 | salon et baie vitrée | oui |
| AC:Refuge#1..7 ; AC:Lake#1..6 | 5 M → 10 M ; 15 M → 22 M | aucun | x1 | suite du chalet, puis Refuge complet | oui (prix provisoires) |
| Styles AC (extérieur et intérieur 2 et 3 par chalet, comptés dans les 21 achats d'après-chalet) | 9 M → 35 M | aucun | x1 | chalet construit | à trancher (pas de clé `Types/Mult` aujourd'hui) |
| Apparences (24 cibles × versions 2 et 3) | 1 k → 150 k | beauté (+3,8 % en tout) | x1,038 en tout | modèle importé et branché | à trancher (pas de clé `Types/Mult` aujourd'hui) |

Total : 437 achats (455 M aux prix actuels, dont 337 M d'après-chalet).

## 6. Portes non monétaires et contenu fini à 1 h 25

| Porte | Objets | Atteignable en 1 h 25 ? |
|---|---|---|
| 1 000 / 1 500 / 4 000 / 6 000 clients | village, école, bar d'altitude, hôtel | oui, si les lignes d'accueil sont achetées tôt (arrivées 100 à 200 par min) |
| 3 flocons du Guide (1re visite à 18 min, puis toutes les 25 ± 5 min, +1 flocon par visite au plus) | hôtel | au mieux vers 1 h 10 : risqué comme ouvreur |
| 15 000 à 65 000 clients | 12 niveaux du village, école niv. 2, hôtel niv. 2 | **non** (environ 10 à 17 k clients en 1 h 25) : à garder pour la renaissance, ou portes à recaler (Config économie) |
| Niveau du joueur 8 à 70 | 11 pastilles de la dameuse | inconnu (XP par achat) : à mesurer |

## 7. Les 7 ouvreurs proposés (objets réels)

| Palier | Moment D(a) | Prix D(a) | Ouvreur proposé (clé) | Base de l'objet | Pourquoi |
|---|---|---|---|---|---|
| 1 | carnet (7:50) | 43,2 k | `UP:Chair/Sections#1`, 1re section du télésiège | x1 | 1er geste du chapitre 2 (« télésiège à poser »). Le carnet est gratuit et ne pose rien ; `CARNET` reste possible (saut gratuit), mais avance alors le palier 1 de 90 s |
| 2 | 16:09 | 665 k | `UP:Chair/Sections#3`, télésiège réparé | **x1,77** | Chapitre 3, ouvreur du palier 2 de la courbe B. **La base porte déjà le saut** : `Jump` du palier 2 ≈ 1 (1,48 / 1,77 < 1). L'assertion `Jump > 1` de la Config est à adapter |
| 3 | 25:18 | 9,69 M | `GC:Found`, fondations du grand chalet | x1 | Découvert au sommet juste après le télésiège ; sans porte de clients |
| 4 | 39:32 | 421 M | `VIL:Gate`, porte du village | x1,018 | 1 000e client, moment marquant ; repli : `V1:School1` (1 500 clients) |
| 5 | 1:04 | 239 Md | `GC:Roof`, toit enneigé | x1 | Ouvreur du palier 5 de la courbe B ; chaîne du chalet respectée (Frame, Ground, Terrace, Floors avant) |
| 6 | ~1:11 | 1,27 Bn | `GC:Lounge`, salon (Fête) | x1 | Repli sûr. `V1:Hotel3` (hôtel ouvert) seulement si 6 000 clients et 3 flocons sont tenus |
| 7 | 1:19 | 6,73 Bn | `GC:Suite`, chalet complet | x1,025 | Fin du chalet ; ouvre l'après-chalet : les 7 morceaux du Refuge pour les 10 achats du palier 7 |

Les 4 objets de chalet utilisés comme ouvreurs laissent 7 blocs comme achats : Frame, Ground, Terrace et Floors aux paliers 3 et 4, Spa et Chimneys au palier 5, Glass au palier 6.

## 8. Contrat pour le générateur (lot 1 livré : `Types/Mult`, `Utilities/MultRules`)

Chaque palier de `Config/EconomyMult` reçoit deux champs (forme dans `src/shared/Types/Mult.luau`) :
- `Opener` : la clé de l'ouvreur ;
- `Keys` : les clés des achats, alignées sur `Prices`.

Clés reconnues :
- `CARNET` ;
- `UP:<Genre>/<Ligne>#<n>` ;
- `LVL:<Genre>#<n>` ;
- `CREW:<Poste>/Hire` et `CREW:<Poste>/<Qualité>#<n>` ;
- `BUILD:<Genre>` ;
- `V1:<Plaque>`, `GC:<Bloc>`, `AC:<Refuge|Lake>#<n>` ;
- `VIL:<Plaque>`, `VLV:<Niveau>`, `LOT:<n>`.

Une clé inconnue n'est jamais possédée. Sans `Opener` (Config d'aujourd'hui), le palier reste fermé : facteur 1 pour tout profil. Si le calage objet par objet (§2) est retenu, il faudra aussi un `Gains` par palier (un `Gain` par clé). C'est un champ à ajouter au contrat **avant** le lot 2 : à demander au Lead.
