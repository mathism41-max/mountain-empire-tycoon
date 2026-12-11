# Nouveau début : plan précis (lot 0, DEC-137, DEC-139, DEC-140)

Dernière mise à jour : 2026-12-11 (v1.1 : lot 1, arbitrages du Studio Director après le modèle de l'arche, heures de l'Économie)
Auteur : lead-luau-developer, à la demande du Studio Director. Relecteurs proposés : game-economy-designer (§4, heures), art-blender-artist (§2, emprises), qa-engineer (§3).
Statut : **lot 1 branché derrière `Features.NewStart`, qui reste à `false`** (voir le §11). Drapeau éteint, rien ne change en jeu. Toutes les valeurs ci-dessous sont **provisoires** tant que le créateur n'a pas validé ce plan.

Sources : `docs/design/PLAN_NOUVEAU_DEBUT.html`, `docs/design/CHIFFRAGE_NOUVEAU_DEBUT.md`, `docs/Decisions.md` (DEC-137, DEC-139, DEC-140), `docs/narrative/NOUVEAU_DEBUT_TEXTES.md`, planches `assets/references/canva/224_navette-3-tailles.jpg` et `225_icones-amelioration-pastilles.jpg`, et la Config lue sur `prototype-d3` (commit `ed087c0` et suivants).

Livrés avec ce document :
- **Contrats** : `src/shared/Types/NewStart.luau` (types seuls, rien ne les lit) et le drapeau `Config/Features.NewStart = false` (rien ne le lit non plus).
- **Contrôle** : `tools/studio/check_new_start_plan.py` (lecture seule ; il recopie les positions du §2 et vérifie le §3).
- **Spec** : `tests/unit/NewStart.spec.luau` (drapeau éteint, listes du contrat, identifiants de l'arche dans la Config).

---

## 1. Décisions ouvertes : options retenues (toutes **provisoires**)

Les 13 points du §6 du chiffrage. J'ai pris l'option conseillée ; quand le chiffrage n'en donnait pas, j'ai pris la plus prudente.

| # | Point | Option retenue (provisoire) |
|---|---|---|
| 1 | Axe à x = 20 ou x = 0 | **x = 20 m.** Le guichet, sa file et les décors de l'accueil ne bougent qu'en z. |
| 2 | Ligne du téléski | **Ligne en biais** de (20 ; −16) à (44 ; 300). **Fin de piste conseillée** déplacée de (18 ; 15) à (4 ; 8). Zone Lift élargie (§3.4). |
| 3 | « ×2 vers 12-15 min » | **La Fête ×2 du carnet** (déjà codée). |
| 4 | « Tuto carte » | **Le carrousel des cartes d'accueil**, montré juste après la cinématique. |
| 5 | Cabane | **Une seule cabane, avec 2 emplacements au choix** au lancement. La 2e cabane viendra à la 1re mise à jour. |
| 6 | Porte du village et plaque « Lights » | **On garde la porte.** La plaque « Lights » est **désactivée** (les lampadaires passent à l'arche, lot 5). |
| 7 | Quartiers 6 à 10 (courbe B éteinte) | Hypothèse de travail : on les ouvre par **les niveaux 31 à 60 de l'arche** (étapes D et E), sans courbe B. **À trancher par l'Économie avec le créateur.** |
| 8 | Profils existants | **Migration** (lot 13, spec de migration), sans remise à zéro. Écrire dans le store de production reste soumis à l'accord du créateur. |
| 9 | Version minimum (28/12) | **Non** : on garde la version complète, comme le demande DEC-137 point 4. |
| 10 | Régénération de la carte | **Une seule** (relief-4, lot 5), pour le village et les clairières. **La zone Lift n'en demande aucune** : c'est prouvé au §3.6. |
| 11 | Pavés | On suit **DEC-137**, la décision la plus récente : la Grande Place pavée pousse avec l'arche (étape A). |
| 12 | Script de revue visuelle | Prévu au lot 12, en lecture seule. **L'accord du créateur reste nécessaire** au moment du lot. |
| 13 | Location, sapin, dameuse | Location **collée à gauche du guichet** (nouvel emplacement `Rental_N`). **Sapin au milieu** de la place. **Dameuse hors du début.** |

Décisions arrivées pendant le lot et appliquées ici :
- **DEC-139** : l'arche est belle dès le départ (case 9 de la planche 214). Ses 10 niveaux l'amènent à la case 10 (§5).
- **DEC-140** : aucune fermeture de zone. Ce plan ne prévoit aucune limite de carte.
- **Planche 224** : la navette existe en 3 tailles, qui grandissent avec l'arche (§5.2).
- **Planche 225** : flèche normale, flèche qui pulse, flèche grise ; pastilles 1, 5 et 9+ ; effets « +N skieurs/min » et « +N beauté » (§6).

---

## 2. Positions exactes

Repère : **mètres du repère local de la vallée** (`Config/ValleyTemplate`), avec **1 m = 2,5 studs**. +Z va vers la montagne, et **+X est à gauche** du joueur qui regarde la montagne.

Depuis le lot 1, ces positions sont dans `src/shared/Config/NewStart.luau` (`Layout`, type `NewStartLayout`). `tools/studio/check_new_start_plan.py` les **lit** dans cette Config. Seules les réserves au sol des bâtiments (colonne « Taille (m) ») restent écrites dans le script.

Les deux tailles sont indiquées de deux façons :
- **Taille (m)** : emprise réservée au sol (x × z), en mètres ;
- **Taille du modèle (studs)** : taille du modèle (L le long de la façade × P), avec son cran.

### 2.1 L'axe et ses éléments

| Élément | Position (m) | Position (studs) | Taille (m) | Taille du modèle (studs) et cran | Remarque |
|---|---|---|---|---|---|
| **Axe** | x = 20 | x = 50 | — | — | Dans le prolongement du guichet actuel. La Grand-Rue reste à x = 0. |
| **Arrêt de la navette** (quai) | (20 ; −117) | (50 ; −292,5) | 40 × 6 (x de 0 à 40, z de −120 à −114) | — | Décor client, hors de la zone Building, sur sol plat (−0,03 à 0 m). La porte du village est à 8,4 m. |
| Descente des arrivants (entrée des visiteurs) | (24 ; −114) | (60 ; −285) | — | — | Remplace `VisitorEntrance` (−30 ; −116). |
| Montée des partants (sortie des visiteurs) | (16 ; −114) | (40 ; −285) | — | — | Remplace `VisitorExit` (30 ; −116). |
| **Apparition** (1er lancement) | (20 ; −98), regard vers +Z | (50 ; −245) | disque libre de 4,8 m | — | À 16 m de l'arche. On voit le sapin et la montagne à travers l'arche. |
| **Plaque OpenSlope** (« Offert ») | (20 ; −93) | (50 ; −232,5) | 3,2 × 3,2 | 8 × 8 | À 5 m de l'apparition. Elle disparaît à 0:08. |
| **Arche** | centre (20 ; −82), cran 0 | (50 ; −205) | **réserve de 23 × 3** (x de 8,5 à 31,5) | 57,5 × 7,5 | **Studio Director, 2026-12-11** (modèle `MET_Landmark_WelcomeArch_B`, 22,6 × 2,2 m au sol) : réserve élargie de 17 à 23 m ; on garde les **murets et les jambes de force** de la planche 228. **Piliers** en (12,5 ; −82) et (27,5 ; −82). **Passage libre de 13 m** : 2 voies de 5 m (entrée en x = 23,5, sortie en x = 16,5). |
| **Plaque skieurs** (Welcome1) | **(7,5 ; −79)** | (18,75 ; −197,5) | 3,2 × 3,2 | 8 × 8 | Studio Director, 2026-12-11 : **1 m vers −X**. Au pied du côté −X de l'arche (à droite du joueur). **Elle touche encore la réserve de 23 m** : voir le §3.2. |
| **Place** | cercle centré en (20 ; −60), rayon 16 | (50 ; −150), rayon 40 | — | — | Sol de place. Les allées la traversent. |
| **Grand sapin** | (20 ; −60) | (50 ; −150) | rayon 2,5 | — | Sur l'axe. Les skieurs le contournent. |
| **Feu et 2 bancs** | (13 ; −63) | (32,5 ; −157,5) | rayon 3 | — | Déplacé de 1 m par rapport au plan HTML (14 ; −66), pour laisser passer la voie de sortie (§3.2). À 2,1 m du sapin. |
| **Café** (ancienne buvette d'Émile) | (47 ; −60), **cran 6** (façade vers la place) | (117,5 ; −150) | réserve de 11 × 9 | 24 × 16 | **À gauche (+X).** Vestige `Heritage.Specs.Buvette` déplacé de (60 ; −70), cran 0, soit 16 m plus loin. |
| **Buvette** | (−7 ; −60), **cran 18** (façade vers la place) | (−17,5 ; −150) | réserve de 9 × 7 | 16 × 16 (genre `MulledWineStand` proposé) | **À droite (−X).** Une simple plaque, après le téléski. |
| **Guichet** | (20 ; −38), cran 0 | (50 ; −95) | 12 × 5 | ≈ 30 × 12,5 | Remplace `Spots.Counter` (20 ; −60). |
| Tapis de service | (20 ; −34) | (50 ; −85) | 3,2 × 3,2 | — | Remplace `Spots.CounterMat` (20 ; −56). |
| File du guichet | de (20 ; −41) à (20 ; −55) | de (50 ; −102,5) à (50 ; −137,5) | — | — | 12 places au plus (`QueueVisibleMax`). Elle s'arrête au sapin. L'écart entre les places est **à vérifier en Play**. |
| **Location** (`Rental_N`, nouvel emplacement) | (36 ; −36), cran 0 | (90 ; −90) | 12,8 × 10,4 | 32 × 26 | À gauche du guichet, à 3,6 m (point 13). |
| **Gare aval du téléski** | (20 ; −16) | (50 ; −40) | 8 × 6 | — | Sur l'axe. À 15 m derrière le guichet. |
| **Gare amont** | (44 ; 300) | (110 ; 750) | — | — | Dans le couloir Lift actuel. |
| **Piste conseillée** | (18 ; 300) → (−40 ; 200) → (−20 ; 100) → **(4 ; 8)** | (45 ; 750) → (−100 ; 500) → (−50 ; 250) → **(10 ; 20)** | ruban de 16 m | — | Seule la fin bouge : de (18 ; 15) à (4 ; 8). |

### 2.2 Allées des skieurs (nouvelles, provisoires)

La demi-largeur est de 3 m. Elle passe à **2,5 m sous l'arche et autour du sapin**.

| Allée | Tracé (m) | Rôle |
|---|---|---|
| N1 | (24 ; −114) → (23,5 ; −88) → (23,5 ; −76) → (27 ; −62) → (21,5 ; −46) | De la navette, sous l'arche (voie d'entrée), autour du sapin côté café, jusqu'à la file |
| N2 | (20 ; −32) → (20 ; −19,5) | Du guichet à la gare aval |
| N3 | (4 ; 8) → (8 ; −10) → (8 ; −44) → (−2 ; −57) | De l'arrivée des pistes, en longeant le guichet côté −X, jusqu'à la buvette |
| N4 | (−2 ; −64) → (16,5 ; −76) → (16,5 ; −88) → (16 ; −114) | De la buvette, sous l'arche (voie de sortie), jusqu'à la navette |

### 2.3 Le tour du joueur (sens unique, environ 20 s)

Le tour passe par 5 points :

**plaque skieurs → café → tapis du guichet → gare aval → buvette → plaque skieurs**

| Trajet | Distance |
|---|---|
| Plaque skieurs → café | 41 m |
| Café → tapis du guichet | 36 m |
| Tapis du guichet → gare aval | 15 m |
| Gare aval → buvette | 46 m |
| Buvette → plaque skieurs | 21 m |
| **Total** | **≈ 159 m, soit 20 s à 8 m/s** |

L'objectif était d'environ 20 s.

---

## 3. Vérifications (exécutées)

Commande : `py -I -X utf8 tools/studio/check_new_start_plan.py`. Le script lit maintenant `Config/NewStart`.
- **v1.0 (17 m d'arche, plaque en 8,5)** : « TOUT TIENT » (code 0).
- **v1.1 (2026-12-11, arche de 23 m, plaque en 7,5)** : **1 échec**, celui de la plaque et de l'arche (§3.2). Tout le reste tient.

Le script lit :
- `Config/ValleyTemplate` : zones, emplacements, porte, allées ;
- `Config/Heritage` ;
- `Config/SkillVisuals` (ancrages fixes seulement) ;
- le miroir du relief `tools/blender/massif_relief.py` (relief-3).

### 3.1 Zones

- **Tout ce qui est posé est dans la zone Building** (x de −150 à 150, z de −112 à −3).
- **Exception : le quai de la navette** (z de −120 à −114). C'est un décor client, comme le petit train du village. Le relief y est plat : hauteur de −0,03 à 0 m (tolérance 0,1 m).

### 3.2 Chevauchements

- Les éléments du début sont à **1 m au moins** les uns des autres. Deux paires sont permises : le guichet avec son tapis, et les 2 côtés de l'arche. L'arche est contrôlée en 2 blocs de 5 × 3 m (pilier, muret et sabot de chaque côté du passage de 13 m).
- **Échec v1.1 : plaque skieurs et côté −X de l'arche.** La réserve couvre x de 8,5 à 13,5 et z de −83,5 à −80,5. La plaque en (7,5 ; −79) couvre x de 5,9 à 9,1 et z de −80,6 à −77,4. Elles se touchent (0,6 m en x, 0,1 m en z) : il manque 1 m de marge. Trois positions passent le contrôle (essayées, puis la Config est revenue à (7,5 ; −79)) :
  - **(5,9 ; −79)**, soit 1,6 m de plus vers −X ;
  - **(7,5 ; −77,9)**, soit 1,1 m vers la place ;
  - **(7,5 ; −77,5)**.
  À trancher par le Studio Director. Aucune ne touche une allée ni le feu.
- Les emplacements gardés du front de neige sont à **2 m au moins**.
- Les vestiges gardés sont à **2 m au moins**. La porte du village est à **8,4 m** du quai.
- **Les allées ne touchent aucune emprise.** Les seules exceptions sont leurs bouts voulus : quai, gare, buvette, et la plaque OpenSlope, retirée à 0:08.
- Le feu a dû passer de (14 ; −66) à (13 ; −63) : la voie de sortie passait à 2,2 m de lui.

### 3.3 Apparition

Aucune emprise dans le disque libre de 4,8 m (`World.SpawnClearRadius`, 12 studs).

### 3.4 Téléski

**La ligne actuelle ne tient pas** : 34 échantillons sur 41 sont hors des zones Lift d'aujourd'hui. Il faut donc changer les zones, de **deux façons** (type `ZonePatch`) :
1. **Élargir** la zone Lift (40 ; 0)-(100 ; 432) jusqu'à **x = 20** ;
2. **Ajouter** une zone Lift (14 ; −20)-(26 ; 0) pour la gare aval sur l'axe.

Avec ces zones, tous les échantillons tiennent (pas de 8 m, comme `LiftRules.LineInZone`).

| Contrôle | Résultat | Seuil |
|---|---|---|
| Longueur 3D | 321,1 m | entre 150 et 350 m |
| Dénivelé | 51,5 m | au moins 4 m |
| Liaison : départ de piste → gare amont | 26,0 m | 30 m au plus |
| Liaison : arrivée de piste → gare aval | 28,8 m | 30 m au plus |
| Écart axe à axe, piste et ligne | 17,8 m | — |
| **Écart bord à bord**, ruban de 16 m et ligne de 3 m | **8,3 m** | 2 m au moins |

Où passe la ligne :

| z (m) | x de la ligne (m) |
|---|---|
| 0 | 21,2 |
| 15 | 22,4 |
| 40 | 24,3 |
| 130 | 31,1 |
| 247 | 40,0 (entrée dans l'ancien couloir) |

Pour mémoire, **la fin de piste actuelle (18 ; 15) croise la ligne** : écart bord à bord de −5,2 m. Sa liaison serait de 31,1 m, donc refusée. C'est la raison du déplacement de la fin de piste.

### 3.5 Piste conseillée

- Tous ses échantillons sont dans la zone Slope.
- Elle est descendante : hauteurs 51,5 → 26,3 → 8,0 → 0,0 m.
- Longueur : **317,3 m**, pour un intervalle permis de 150 à 400 m.

### 3.6 Relief

On a comparé les hauteurs avec les zones actuelles et avec les zones proposées : relief naturel et relief modelé, vallées 1 et 6, grille de 4 m sur toute la vallée, soit **42 622 points**.

**Écart maximal : 0,0 m.** La bande x 20 à 40 est déjà protégée dans le bloc RELIEF (`reliefProtectedDistance`, « bande entre le couloir de piste et celui de remontée »), et la nouvelle zone du pied est dans la marge de la zone Building.

Conséquences :
- **aucune régénération de la carte** n'est nécessaire pour le téléski ;
- au lot 1, il reste à recopier les zones dans `BuildMountain`, puis à lancer `check_relief_sync.py` et `check_relief_footprints.py`.

### 3.7 Ce que le script ne vérifie pas

À contrôler en Play au lot 1 :
- le terrain réel de la carte (seulement son miroir Python) ;
- les emprises réelles des futurs modèles : arche de la case 9, abri, buvette ;
- l'écart entre les places de la file ;
- la vue depuis l'apparition.

---

## 4. Ordre des plaques des 3 premières minutes, avec heures prévues

Ordre fixé par le Studio Director : **OpenSlope, plaque skieurs de l'arche (Welcome1), réparation du café, guichet, cinématique, puis téléski** (`NewStart.StepOrder`).

**Comment les heures ont été calculées.** J'ai repris `tools/validation/economy_onboarding_sim.py` (modèle et constantes de l'Économie, Config actuelle) dans un script temporaire, non versionné, avec 2 changements :
- les arrivées commencent à **Welcome1** (la navette), et non plus à OpenTBar ;
- les 4 skieurs de l'ouverture (6, 14, 22 et 38 s de marche) arrivent eux aussi à Welcome1.

Le reste est le modèle de l'Économie : 4 s par plaque, 3 s de marche vers le guichet, 1 client toutes les 2,5 s à la main, départ à 10 €. La marche réelle de l'axe n'est pas modélisée : **les heures sont à ±15 s**. **L'Économie doit refaire cette simulation dans son outil** (lot 0, Économie).

| # | Étape (`NewStartStepId`) | Plaque | Prix affiché | Heure prévue | Fenêtre acceptée | Ce qui se passe |
|---|---|---|---|---|---|---|
| 0 | `Arrive` | — | — | **0:00** | — | Apparition face à l'arche, déjà belle (DEC-139). Marcel dit N1. |
| 1 | `OpenSlope` | OpenSlope | **Offert** (prime « Trace ta piste » +500 €) | **0:07** | 0:03 – 0:15 | La piste s'ouvre. Le coup d'œil sur la bâche est coupé (§7). |
| 2 | `Welcome1` | Welcome1 (Ads 1) | 600 € | **0:13** | 0:08 – 0:25 | La 1re navette (minibus) dépose les 4 premiers skieurs. « +N skieurs/min » s'affiche. Les lanternes de l'arche s'allument (niveau 1). |
| — | *(encaissements)* | — | — | 0:21, 0:29, 0:37, 0:53 | — | **Voir l'encadré ci-dessous.** Le café coûte 2 500 € et le joueur n'a que 900 € : la Lueur mène donc d'abord au guichet (règle actuelle de `PadGuide` : un client attend). |
| 3 | `CafeRepair` | CafeCrepes | 2 500 € (prime « Café » : voir l'Économie) | **0:57** | 0:45 – 2:00 | Le café est réparé. La Lueur mène ensuite au guichet. |
| 4 | `Counter` | aucune | — | **1:07** | au plus tard 40 s après le café | 1er client encaissé après le café (le skieur envoyé par le café, 20 s de marche). Marcel dit N4, puis N5. |
| 5 | `Cinematic` | aucune | — | **départ 1:21, fin 2:08** | départ au plus tard à 2:10, fin avant 3:00 | Maintien R2 de 3 s, puis « L'héritage » (44 s), recadrée sur la gare aval (20 ; −16). Marcel remet le téléski en marche. |
| 6 | `LiftOpen` | OpenTBar (**accordé**) | 0 (prime « Ouvre ta station » +1 000 €) | **2:08** | avant 3:00 | Le téléski tourne et les skieurs qui attendaient montent. Marcel dit N6. Le carrousel des cartes suit. |

> **Encadré : l'ordre café, puis guichet.** Avec les prix d'aujourd'hui, le joueur ne peut pas payer le café avant d'avoir encaissé les 4 premiers skieurs : 1 000 € au départ + 500 € (piste) − 600 € (arche) = 900 €, pour un café à 2 500 €.
>
> L'ordre des **plaques** est respecté. Mais le joueur passe une première fois au guichet entre 0:21 et 0:53, avant de revenir au café, ce qui fait un aller-retour d'environ 30 m.
>
> Je ne change pas l'économie : c'est l'Économie qui tranche, avec 3 options :
> - (a) garder l'ordre tel quel ;
> - (b) offrir le café, ou le passer sous 900 € ;
> - (c) donner 2 600 € de départ.
>
> **Provisoire : option (a)**, sans aucun changement d'argent.

**Heures retenues (Économie, `NOUVEAU_DEBUT_ECONOMIE.md` §2, 2026-12-11)** : les heures du tableau ci-dessus sont celles de la simulation de l'Économie (`economy_onboarding_sim.py`, section 5). Valeurs `plannedSeconds` (analytics seulement, jamais une condition de jeu) : **OpenSlope 7, Welcome1 13, CafeRepair 57, Counter 67, Cinematic 81, LiftOpen 128**. Les heures v1.0 du Lead (0:08, 0:12, 0:56, 1:33, 1:35, 2:22) sont remplacées.

**Déclencheur de la cinématique** (type `CinematicTrigger`, valeurs de `Config/EconomyNewStart.Cinematic`, branché au lot 1 derrière le drapeau : `Services/NewStartService`) :
- la réparation du café envoie un skieur équipé (`PadSkiers.CafeCrepes = {20}`) ;
- la cinématique part au **2e client encaissé après CafeCrepes** (`ServedAfter = 2`) ;
- au plus tard **40 s** après la réparation du café ;
- dans tous les cas, au plus tard à **2:10** de session.

Le 4e skieur de l'ouverture marche 36 s au lieu de 38 s.

Pour les anciens profils, `HeritageLiftRules.RepairPad = "TBar6"` ne change pas.

**Juste après 3:00** (pour information, hors du contrat des 3 minutes) :
- vers 2:30, **location** (RentalCabin, 800 €, `Rental_N`) ;
- ensuite, flèche verte de l'arche : **Welcome2** (1 700 €), **Welcome3** (2 000 €) ;
- la **buvette** (plaque) ;
- **Léa** vers 10 à 12 minutes ;
- le **carnet et la Fête ×2** vers 12 à 15 minutes.

Ces moments sont à placer dans la simulation de l'Économie.

À signaler à l'Économie :
- la prime du café (+4 000 €) et l'attente de la cinématique font **monter l'argent jusqu'à environ 6 500 € à 2:22**. Le joueur achète alors 3 ou 4 choses d'un coup. C'est peut-être voulu (une salve après la cinématique), mais c'est à vérifier avec le contrôle « l'argent ne s'entasse pas » ;
- les skieurs sans skis qui arrivent avant la location (≈ 1:40 – 2:30) repartiraient. **Proposition : les traiter comme « équipés »** jusqu'à la location, comme ceux de l'ouverture.

---

## 5. L'arche (DEC-139) et la navette (planche 224)

### 5.1 Niveaux de l'arche (type `ArchLookStep`)

L'arche est **belle dès le départ**, comme la case 9 de la planche 214 : charpente en bois, toit, piliers en pierre, enseigne sculptée, lanternes éteintes. Les 10 niveaux l'amènent à la **case 10** : lumières, guirlandes, sapins décorés, ambiance de nuit.

Prix et gains : **ceux des plaques « Venir » d'aujourd'hui, sans changement.**

Règles d'affichage (client, aucune nouvelle sauvegarde) :
- une couche est visible si sa ligne a au moins le nombre de pastilles demandé ;
- le niveau affiché est min(10, nombre de pastilles achetées) ;
- les pastilles 11 à 60 font pousser le village (lot 5), pas l'arche.

| Niv. | Plaque (ligne et pastille) | Prix | Ce qui s'ajoute (provisoire) | Mouvement (« réduire les mouvements » : fixe) | Lumières |
|---|---|---|---|---|---|
| 0 | — | — | Arche de la case 9 (`Case9`), lanternes éteintes, minibus | — | 0 |
| 1 | Welcome1 (Ads 1) | 600 € | Lanternes des 2 piliers allumées | Flamme douce | 2 |
| 2 | Welcome2 (Ads 2) | 1 700 € | Grande affiche de la station, sous l'enseigne | — | 0 |
| 3 | Welcome3 (Ads 3) | 2 000 € | Haut-parleur (radio douce) et 2 petits sapins en pot | — | 0 |
| 4 | Welcome4 (Transport 1) | 900 € | **La navette devient un car** | — | 0 |
| 5 | Welcome5 (Partners 1) | 1 220 € | Panneau « Forfait famille », sans texte modélisé | — | 0 |
| 6 | Welcome6 (Transport 2) | 1 730 € | Guirlandes lumineuses sur la charpente | Scintillement | 2 |
| 7 | Welcome7 (Transport 3) | 2 460 € | Abri de l'arrêt décoré : banc, lanterne | — | 1 |
| 8 | Welcome8 (Ads 4) | 2 000 € | Enseigne sculptée éclairée par en dessous | — | 1 |
| 9 | Welcome9 (Transport 4) | 4 000 € | **La navette devient le petit train à crémaillère**, et les sapins en pot sont décorés (boules, lumières) | Scintillement | 1 |
| 10 | Welcome10 (Partners 2) | 7 040 € | Drapeaux des partenaires et **ambiance de nuit de la case 10** (halo chaud, neige qui scintille) | Drapeaux qui ondulent | 1 |

- **Budget de lumières** : 8 au plus (`maxLights`). Le total prévu est de 8.
- **Ce qui disparaît du plan HTML** : le niveau 1 « arche redressée, bâche retirée » (DEC-139 : il n'y a plus d'arche abîmée), et le niveau 7 « car des écoles » (la planche 224 n'a que 3 tailles de navette).
- Les cases 1 à 8 de la planche 214 restent une **réserve d'idées** pour les petits ajouts.

### 5.2 Navette (type `ShuttleStep`, planche 224)

Livrée crème et rouge, sans texte ni marque.

| Taille | À partir du niveau | Remarque |
|---|---|---|
| `Minibus` | 0 | Modèle `ClubShuttle` existant, à repeindre dans la livrée 224, ou nouveau modèle |
| `Coach` | 4 | Car |
| `RackTrain` | 9 | Petit train à crémaillère sur un **bout de voie** au quai (décor client, x de −10 à 60, z = −118 ; modèle `MET_Place_RackTrack_7`). **La voie n'est visible qu'à partir du niveau 9** de l'arche (Studio Director, 2026-12-11 : les bus ne roulent pas sur les rails ; `Shuttle.trackFromLevel = 9`). |

- La navette passe **toutes les 45 s**. C'est de l'affichage seulement : l'accumulateur des arrivées ne change pas.
- Au plus `seats` skieurs visibles descendent à chaque passage. Le surplus arrive à pied.

---

## 6. « Plaque = poser, puis flèche », et effets « +N » (planche 225)

**Plaques au sol** (`PadPresentation = "Ground"`) :
- seulement celles qui posent un objet ou embauchent : Build, Hire, Notebook, plus **Welcome1** ;
- les pastilles (Step, LevelUp, Renfort) deviennent des **suggestions** (`"Hint"`) ;
- **mêmes identifiants, mêmes prix, même chemin serveur** (`UpgradeService`).

**Flèche** (`UpgradeHintState`) :
- `Normal` : une amélioration est abordable ;
- `Pulse` : c'est l'amélioration **conseillée**. Il n'y en a qu'une à la fois, avec un contour lumineux. En « réduire les mouvements », la flèche ne pulse pas et le contour reste fixe ;
- `Grey` : l'amélioration est trop chère.

Le serveur calcule la suggestion et la publie dans les attributs du modèle : `HintPad`, `HintLine`, `HintStep`, `HintCents`, `HintState`.

**Pastille** (`NotificationBadge`) : 0 = cachée ; de 1 à 9, le chiffre ; au-delà, « 9+ » (`BadgeMax = 9`).

**Effets** (`GainEffect`) :
- **« +N skieurs/min »** (icône skieur) et **« +N beauté »** (icône étincelle), dans le style carnet de la planche ;
- **« +1 »**, qui saute sur le compteur de visiteurs.

Le montant est calculé par le **serveur**, comme la différence entre avant et après l'achat. Il est envoyé avec l'événement de progression existant : **aucune nouvelle Remote**. Au plus 3 effets à la fois ; au-delà, ils fusionnent.

---

## 7. Ce qu'on désactive sans le supprimer

Rien n'est retiré du code ni de la Config (DEC-137 point 9). Tout se coupe par **`Config/Features.NewStart`**, plus une Config **`Config/NewStart`** à créer au lot 1. Tant que le drapeau est éteint, tout reste comme aujourd'hui.

| Élément actuel | Où | Comment on le coupe (lot) | Drapeau ou Config |
|---|---|---|---|
| Portique « STATION DE STEVE », enseigne lettre par lettre, escalier enneigé | `Heritage.Specs.StationSign` (−20 ; −83,6), `StartKit.Sign`, `StartKit.Steps` | Ni posé ni animé (lot 2) | `Features.NewStart` + `NewStart.Layout.disabledHeritage = { "StationSign" }`. `StartKitController` ne lit plus `Sign` ni `Steps`. |
| **Panneau des « Venir »** (panneau d'accueil, modèle `welcome_sign_look1`, texte « Bienvenue dans la station de {nom} ») | `Spots.WelcomeSign` (−20 ; −90), `CounterService` | Caché : l'arche le remplace (lot 2) | `Features.NewStart`. `Spots.WelcomeSign` est gardé pour les specs et outils, et le texte `StartKit.WelcomeText` aussi. |
| Plaques Welcome2 à Welcome10 **au sol** | `EconomyProgression.Pads` | Elles deviennent des pastilles de la fiche (lot 2) | `NewStart.PadPresentation` (`"Hint"`). **Pas `DisabledPads`**, qui les rendrait impossibles à acheter. |
| **Vieille buvette** à (60 ; −70) | `Heritage.Specs.Buvette` | Déplacée en (47 ; −60), cran 6, puis réparée en café comme aujourd'hui (lot 1) | Surcharge de position dans `NewStart.Layout.cafe`. Même modèle, même identifiant de vestige. |
| Plaque OpenTBar « Offert » à 0:09 | `Pads` | Accordée à la fin de la cinématique (lot 4) | `NewStart` : étape `LiftOpen` de type `Grant`. Même identifiant sauvegardé. |
| Plaques TBar1 à TBar8 au sol, lien « grande réparation → cinématique » | `Pads`, `HeritageLiftRules.RepairPad = "TBar6"` | Pastilles de la fiche du téléski ; nouveau déclencheur (lot 4) | `NewStart.PadPresentation` + `CinematicTrigger`. `RepairPad` reste pour les anciens profils. |
| Bâche et coup d'œil du panneau du haut de piste | `StartKit.Tarp`, `GlanceDistance`… | Ni bâche ni caméra (lot 10) | `Features.NewStart` (DEC-137 point 8). Le panneau de difficulté reste. |
| Apparition (8 ; −78), apparition près de la plaque | `ValleyTemplate.Spawn`, `StartKit.ArrivalSpawnStuds` | Nouvelle apparition (20 ; −98) (lot 1) | `NewStart.Layout.spawn`. Les anciennes valeurs restent (specs, outils). |
| Entrée et sortie des visiteurs, allées A1 à A5 | `ValleyTemplate.VisitorEntrance/Exit`, `Alleys` | Nouvelles allées N1 à N4 (lot 1) | `NewStart.Layout.shuttleStop`, `NewStart.Layout.alleys`. |
| Téléski conseillé calculé | `LiftRules.Suggest`, `Lines.EmileTBar` | Ligne fixe (lot 1) | `NewStart.Layout.liftLine` + `zonePatches` (bloc RELIEF, sans effet sur les hauteurs). |
| Fin de la piste conseillée (18 ; 15) | `ValleyTemplate.GuideSlope` | (4 ; 8) (lot 1) | `NewStart.Layout.guideSlope`. |
| Emplacement **Rental_A** (−5 ; −45) | `Emplacements` | Fermé à la pose : il gêne l'allée N3, et la location passe à `Rental_N` (lot 1) | `NewStart.Layout.disabledSpots`. Les locations déjà posées sont **migrées** vers `Rental_N` (lot 13, point 8). |
| Emplacement **Shop_3** (25 ; −95) | `Emplacements` | Fermé : il est sur l'axe, l'apparition et l'allée N1 (lot 1) | `NewStart.Layout.disabledSpots`. Il reste Shop_1, Shop_2 et Shop_4, ce qui fait 3 emplacements pour un plafond de 3. |
| Plaque « Lights » du village (16 lampadaires) | `Village.Buildings.Lights`, `EconomyVillage` | Coupée : les lampadaires passent à l'arche (lot 5, point 6) | `Features.NewStart` + liste de coupure du village (lot 5) |
| Ancienne buvette du plan : décors SER (restauration) | `SkillVisuals` (12 décors autour de (60 ; −70)) | Suivent le café (décalage d'environ (−13 ; +10) et rotation) (lot 1) | Table de positions du nouveau début dans `SkillVisuals` (lot 1) |
| Décors ACC de l'accueil | `SkillVisuals` (11 décors fixes dans la place, voir §8) | Déplacés autour du nouveau guichet (lot 1) | Même table |
| Cabane : modèles `MET_Treehouse_1/2`, sites Treehouse_A, B et C | `V1Look`, `Emplacements` | Coupés au lot 11 | Drapeau dans `V1Look`, sites marqués désactivés |
| 10 petits décors du début | `EconomyProgression.DisabledPads` | **Déjà coupés** | Inchangé |
| Carrousel des cartes à 9:15 | `UI/Onboarding` | Déplacé juste après la cinématique (lot 4) | `Features.NewStart` |

---

## 8. Ce que le lot 1 devra déplacer (sortie du script)

### 8.1 Décors fixes de l'arbre (ACC), dans la nouvelle place

**11 décors fixes sur 38** sont dans la nouvelle place, sur l'allée N1 ou N4, ou contre le sapin ou le feu.

| Décor | Position (m) |
|---|---|
| ACC01 : banc et lanterne | (17,2 ; −68,5) et (17,4 ; −71,2) |
| ACC04 : caisse de pièces | (23,8 ; −58) |
| ACC05 : thermos de thé | (17,4 ; −66) |
| ACC06 : saisonnier | (21,3 ; −59,05) |
| ACC08 : présentoir des forfaits | (16,2 ; −58) |
| ACC10 : bornes des forfaits | (13,5 ; −60,5) |
| ACC11 : drapeaux des langues | (24,5 ; −61,2) |
| ACC13 : 2e file | (22,3 ; −70) |
| ACC14 : banc chauffé | (17,2 ; −74) |
| ACCSB : cloche du guichet | (17,3 ; −63,5) |

Proposition : on les **décale de +22 m en z**, avec le guichet. Le lot 1 refait ensuite le contrôle.

### 8.2 Autres décors à déplacer

- **Restauration (SER)** : 12 décors autour de l'ancienne buvette. Ils suivent le café.
- **Location** : SER02 et SER08 sont près de Rental_A. Ils suivent `Rental_N`.
- **Gare aval (REM\*)** : ces décors sont ancrés au téléski (`LiftBottom`). Ils suivent la nouvelle gare d'eux-mêmes, mais **leur place est à revoir en Play** : 5 d'entre eux seraient sur l'allée N3 si la gare était en (20 ; −16).

### 8.3 Config qui bouge, en plus de `ValleyTemplate`

| Fichier | Ce qui change |
|---|---|
| `Heritage` | Café |
| `StartKit` | Clé, secrets, oiseau |
| `HeritageCinematic` | 6 plans recadrés sur (20 ; −16) |
| Ancres de la Narration | `Arch`, `Square`, `Counter`, `Bench`, `Kit`, `Lever`, `Window` (`NOUVEAU_DEBUT_TEXTES.md` §6) |
| `EarlyMoments` | Navette |

---

## 9. Écarts à signaler (rien n'a été corrigé hors de mon périmètre)

1. **Narration** (`docs/narrative/NOUVEAU_DEBUT_TEXTES.md`) :
   - N1 (« l'arche se redresse ») et N2 (« la vieille arche est debout ») parlent d'une arche abîmée. **Cela contredit DEC-139.** À réécrire par le narrative-designer ;
   - N1 suppose aussi que la 1re plaque est celle de l'arche, alors que l'ordre retenu commence par OpenSlope, à 5 m de l'apparition. N1 peut rester générique (« la plaque, juste devant toi ») ;
   - la Narration écrit « café vers 2:00 ». La simulation donne **0:56**, avec les prix actuels (§4).
2. **Chiffrage** (`CHIFFRAGE_NOUVEAU_DEBUT.md`) :
   - le lot 2 parle encore de « l'arche abîmée » et des « 10 états : bâche retirée… ». Cela est remplacé par DEC-139 et le §5 ci-dessus ;
   - la plaque skieurs passe de (8,5 ; −79) à **(7,5 ; −79)** (Studio Director, 2026-12-11), et touche encore l'arche (§3.2) ;
   - l'arche passe de 16 à **23 m** de réserve (murets et jambes de force de la planche 228), pour 13 m de passage libre.
3. **Plan HTML** : le feu (14 ; −66) est déplacé en (13 ; −63) (§3.2), et l'arrêt de navette (z = −118, 7 m) passe à z = −117, 6 m de profondeur. Le quai reste ainsi dans la bande plate (le bord de la vallée est à z = −120).

---

## 11. État du lot 1 (2026-12-11)

Tout est derrière `Features.NewStart = false`. Pour tester en Studio : `MET_Debug` « NewStart true true » (session seulement, store `_DEV`).

Branché, drapeau allumé :
- **positions** de `Config/NewStart` (lues par `Utilities/NewStartLayout`) : apparition, guichet et tapis, arche à la place du panneau, café (la vieille buvette déplacée), entrée et sortie des visiteurs au quai, allées, kit du début ;
- **zones Lift** ajoutées en mémoire, **ligne fixe** du téléski et **fin de la piste conseillée** en (4 ; 8). Les anciens profils gardent les anciennes valeurs ;
- **décors de l'arbre** qui suivent le guichet et le café ;
- **navette** affichée toutes les 45 s (`Controllers/ShuttleStopController`), avec des véhicules existants en attendant ceux de l'Art. Minibus, car au niveau 4, train au niveau 9, et voie au niveau 9 ;
- **économie** (`Config/EconomyNewStart`) : skieurs de l'ouverture lancés par Welcome1 (6, 14, 22 et 36 s), client du café (20 s), skieurs équipés avant la location, cinématique au 2e client après le café.

Pas encore branché :
- le prix de la buvette, la prime du café et l'objectif `HireFirst` (questions ouvertes) ;
- OpenTBar accordé par la fin de la cinématique et l'ordre des plaques (lot 4) ;
- la location `Rental_N` (lot 4) ;
- l'arche à niveaux (lot 2) ;
- la migration des anciens profils (lot 13).

## 10. Suite

- **Économie** :
  - refaire la simulation du §4 dans `economy_onboarding_sim.py` (arrivées à Welcome1, déclencheur de la cinématique, encadré café et guichet, salve d'environ 6 500 € à 2:22, skieurs équipés avant la location) ;
  - caler les étapes A à E sur la carte des 6 heures.
- **Art** :
  - emprises réelles de l'arche de la case 9 (passage libre de 13 m au moins) ;
  - quai et bout de voie de la navette ;
  - 3 tailles de navette (planche 224) ;
  - buvette ;
  - plan vu de dessus d'après le §2.
- **Narration** : N1 et N2 (DEC-139).
- **ui-ux** : flèche, pastilles et effets d'après la planche 225, sur les types du §6.
- **Lead, lot 1** :
  - `Config/NewStart` (valeurs du §2) ;
  - zones (bloc RELIEF et `BuildMountain`) ;
  - décors ACC et SER ;
  - le script de contrôle devient lecteur de la Config.
