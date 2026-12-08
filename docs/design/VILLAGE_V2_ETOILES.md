# Village V2 et étoiles 4 et 5 (DEC-068)

Propriétaire : game-economy-designer · Relecteurs : lead-luau-developer (Config, relief, sauvegarde), art-blender-artist (variante de maison), ui-ux (plaques, textes) · Dernière mise à jour : 2026-12-08 · Statut : **v0.1, proposition** à valider par le créateur (2 questions en §6) ; rien n'est codé dans `src/`.
Cadre : D1, D2 (terrain fixe), D4, D11 (l'argent vient des clients ; primes uniques permises), DEC-050 (aucune marque), DEC-060, DEC-063, DEC-064, DEC-065 (budget 24 Ko), DEC-066, DEC-068. Sources lues : VILLAGE.md v1.1, `Config/ValleyTemplate` (bloc village), `Config/Village`, `Config/EconomyVillage`, `check_village_footprints.py`, passation du village.
Simulations (exécutées le 2026-12-08, Python 3 standard) : `py -I -X utf8 tools/validation/economy_stars_sim.py` (**6/6**) et `py -I -X utf8 tools/validation/economy_village_v2_sim.py [-t]` (**23/23** ; `-t` imprime toutes les positions). Le second est la source des coordonnées de ce document.

## 0. En bref
- **Étoiles** : seuils `{50, 65, 80, 88, 95}`. Primes **200 €** (★4) et **400 €** (★5), une fois ; clients **+1 %** (★4) et **+2 %** (★5). Dans le modèle, ★4 arrive vers 20 min et ★5 vers 24 min, et ★5 est **inatteignable sans dameuse**.
- **Village** : même rue, même place, mêmes 25 plaques et mêmes identifiants. Toutes les façades passent à 9 m de l'axe (trottoir de 3 m), alignées, avec 2 ruelles par côté. Au départ, maisons et commerces tiennent à moins de 39 m de la rue (avant : jusqu'à 140 m), hors gare et igloos.
- **Lotissements** : **6**, de **6 maisons** chacun (36 maisons), après le village complet (2 h 56). Prix **8 500 → 34 500 €** (120 500 € au total), un achat toutes les 12 à 32 min, fin à **5 h 08** (central), **3 h 06** (pressé). Effet **+6 % de clients** au total. Le village s'étend alors jusqu'à 131 m de la rue.
- **Sauvegarde** : aucun bit libre dans `vg` (bits 0 à 30) ni dans `v1` (bits 0 à 36, plafond 2^37 − 1). Nouveau champ `vl` (6 bits, **8 octets**) : pire cas 19 934 octets sur 24 576. `vg` ne bouge pas : aucune sauvegarde ne casse.

## 1. Étoiles 4 et 5

### 1.1 Comment monte la réputation (lu dans `VisitorRules`)
À chaque départ de client : `réputation += (satisfaction − réputation) × 0,05`. La réputation tend donc vers la **satisfaction moyenne** des clients ; elle ne peut pas dépasser ce que la station sait leur offrir. Satisfaction d'un client (0 à 100) : 60 de base + piste (0 à 10, longueur de 150 à 400 m) + beauté (0 à 10) + neige (0 à 5) + café servi (+10, ou +15 au niveau 2) + location niv. 2 (+5) + village (+4 au plus) + téléski niv. 3 et 4 (+1 chacun), moins l'attente (−1 par 3 s au-delà de 30 s), −5 sans café, 30 pour un client reparti faute de location.
- **88** : une station soignée (café servi, piste longue, beauté et neige à moitié) suffit.
- **95** : presque tous les clients doivent repartir à ≥ 95 : café niv. 2, location niv. 2, neige damée, beauté ≥ 70, piste ≥ 300 m, file courte. Un seul de ces maillons manquant la bloque. Les seuils sont atteignables : le plafond (100) est dépassé par la somme des bonus (jusqu'à 112 sans l'attente et sans les pastilles).

### 1.2 Heure d'atteinte (modèle `economy_phase3_sim`, seuils remplacés ; `economy_stars_sim.py`)
| Joueur | ★1 | ★2 | ★3 | **★4 (88)** | **★5 (95)** | Réputation à 60 min |
|---|---|---|---|---|---|---|
| Conseillé (dameuse, décor) | 9 min 50 | 13 min 38 | 16 min 56 | **19 min 43** | **24 min 21** | 97,8 |
| Sans dameuse | 9 min 50 | 13 min 38 | 16 min 56 | 20 min 38 | **jamais** | 94,5 |
| Sans décor | 10 min 16 | 13 min 48 | 18 min 57 | 23 min 07 | **jamais** | 93,1 |
| Ni dameuse ni décor | 10 min 16 | 13 min 48 | 19 min 22 | 29 min 57 | **jamais** | 89,4 |

Les heures de ★1 à ★3 sont **identiques** à celles d'avant (contrôle 3). **Limite honnête** : ce modèle date du prototype (3 lieux, pas d'école, d'hôtel ni de village, petites files) ; il donne une **borne basse**. Dans le jeu complet, les files plus longues retardent ★5 ; à mesurer au prochain Play (§5, contrôle E4).

### 1.3 Primes et bonus (valeurs à écrire)
| Étoile | Seuil | Prime (D11, une fois, objectif `Star4` / `Star5`) | Clients | Autres |
|---|---|---|---|---|
| ★4 | 88 | **200 €** (20 000 centimes) | **+1 %** | 1 décoration au choix (`GiftsPerStar` = 1), XP comme une étoile |
| ★5 | 95 | **400 €** (40 000 centimes) | **+2 %** (+3 % avec ★4) | idem |
- Justification : une prime d'étoile vaut environ 1 min de recettes à l'heure où elle tombe (200 € = 0,55 min à 20 min ; 400 € = 1,0 min à 25 min), dans le rapport des primes ★1 à ★3 (40, 60, 80 € à 0,35 min). Aucun revenu par seconde ; un bonus de clients passe par le guichet comme tous les autres (D11, DEC-042). Aucun effet en Robux.
- Bonus de clients = facteur de taux d'arrivée `1 + pct/100` appliqué avec ceux du village et de l'hôtel (`VisitorRules`, même garde-fou : jamais < 1). Il se lit dans `data.stars` (déjà sauvegardé) : 0 octet.
- `Star4` et `Star5` s'ajoutent **à la fin** de la liste `Objectives` (`condition = "Reputation"`, `threshold = 88` / `95`) : l'ordre est libre, l'objectif affiché reste le premier non réussi.

## 2. Tracé du village regroupé

### 2.1 Repère et règles (mètres du repère de la vallée, comme `ValleyTemplate`)
| Élément | Valeur |
|---|---|
| Grand-Rue | axe x = 0, largeur 12 m (x de −6 à 6), de la porte (z = −125) au parvis de la gare (z = −345). Inchangée ; pente 12,8 % sur les deux rampes |
| Place ronde | centre (0 ; −218), rayon 18 m, sur la terrasse plate (z de −236 à −200, −10 m). Inchangée : fontaine (0 ; −218), sapin (−12 ; −206), kiosque (12 ; −230) |
| Trottoir | 3 m entre le bord de la rue et la façade : **façade à |x| = 9 m**. Lampadaires à 6,8 m : libres |
| Pas entre maisons alignées | **2,4 m** (maison de 9,6 m : pas de 12 m) ; au moins **2,0 m** entre deux bâtiments quelconques |
| Ruelles | 4 m de large, perpendiculaires à la rue, **R1 : z = −172,6** (nord, près de la place) et **R2 : z = −282,0** (sud), de chaque côté ; elles portent les lotissements |
| Terrasses | une plate-forme par rangée, à la hauteur du sol au centre ; muret de pierre (kit de l'Art) pour le dénivelé le long de Z, **3,0 m au plus** par emprise (maximum du tracé : 2,81 m, auberge). Les ruelles et la place ne penchent pas dans le sens de la largeur (relief fonction de z seulement) |
| Zone | tout reste sur les terrasses modelées d'aujourd'hui (|x| ≤ 150) : **aucun changement de relief, aucune régénération de la carte** |
Disposition : rue de la porte à la gare ; **commerces autour de la place** (café, boutiques 2 et 3 au nord ; patinoire sur les deux flancs ; restaurant au sud) ; **grands bâtiments au bout de la rue** (auberge près de la gare, gare, village d'igloos au bout de la ruelle sud) ; maisons alignées entre les deux.

### 2.2 Nouvelle position de chaque plaque (x ; z en m, cran). Plaque = pied de façade
Même identifiant, mêmes sites A/B (un seul est construit). `exit` (sortie des avatars, 3 m devant la façade) se recalcule avec `villageSite`.

| Bâtiment (plaques) | Site | Position (x ; z), cran | Plaque (x ; z) | Avant |
|---|---|---|---|---|
| Porte (`Gate`) | — | (0 ; −130), 0 | (0 ; −130) | idem |
| Éclairage (`StreetLights`) | — | (0 ; −145), 0 | (0 ; −145) | idem |
| Boutique 1 (`Shop1`) | — | (−13,0 ; −179,4), 18 | (−10,6 ; −179,4) | (−20 ; −150) |
| Boutique 3 (`Shop3`) | — | (−13,0 ; −191,4), 18 | (−10,6 ; −191,4) | (−20 ; −175) |
| Boutique 2 (`Shop2`) | — | (13,0 ; −193,0), 6 | (10,6 ; −193,0) | (20 ; −150) |
| Café (`Cafe`) | — | (13,4 ; −180,2), 6 | (10,6 ; −180,2) | (20 ; −180) |
| Patinoire (`Rink1`, `Rink2`) | A / B | (−29,1 ; −218), 18 / (29,1 ; −218), 6 | (−21,1 ; −218) / (21,1 ; −218) | (∓95 ; −215) |
| Fontaine / Sapin / Kiosque | — | inchangés | — | idem |
| Restaurant (`Resto1`, `Resto2`) | A / B | (−15,4 ; −248), 18 / (15,4 ; −248), 6 | (−10,6 ; −248) / (10,6 ; −248) | (∓42 ; −215 / −210) |
| Chalet d'hôtes 1 (`Lodge1`) | — | (−13,8 ; −275,2), 18 | (−10,6 ; −275,2) | (−22 ; −262) |
| Chalet d'hôtes 3 (`Lodge3`) | — | (−13,8 ; −288,8), 18 | (−10,6 ; −288,8) | (−22 ; −290) |
| Chalet d'hôtes 2 (`Lodge2`) | — | (13,8 ; −288,8), 6 | (10,6 ; −288,8) | (22 ; −262) |
| Poste de secours (`Rescue`) | — | (13,0 ; −275,2), 6 | (10,6 ; −275,2) | (22 ; −290) |
| Auberge (`Inn1..3`) | A / B | (−17,0 ; −319,2), 18 / (17,0 ; −319,2), 6 | (−10,6 ; −319,2) / (10,6 ; −319,2) | (∓70 ; −285 / −280) |
| Igloos (`Igloo1`, `Igloo2`) | A / B | (−112 ; −282), 18 / (112 ; −282), 6 | (−105,6 ; −282) / (105,6 ; −282) | (∓140 ; −255) |
| Gare (`Station1..3`) | A / B | inchangée : (∓55 ; −349,8), 12 | (∓55 ; −345,8) | idem |

**12 maisons endormies** (ordre = ordre de `ValleyTemplate.Village.Houses`, donc réveil 1 par 2 plaques ; la n° 6 reste la maison de Mamie Jo, la plus proche de la place à l'est ; toutes 24 × 24 studs, façade vers la rue) :
n° 1 (−13,8 ; −141,8) · n° 2 (13,8 ; −141,8) · n° 3 (−13,8 ; −153,8) · n° 4 (13,8 ; −153,8) · n° 5 (−13,8 ; −263,2) · **n° 6 (13,8 ; −263,2)** · n° 7 (−13,8 ; −300,8) · n° 8 (13,8 ; −300,8) · n° 9 (−75,6 ; −349,8) · n° 10 (75,6 ; −349,8) · n° 11 (−13,8 ; −165,8) · n° 12 (13,8 ; −165,8). Crans : 18 à l'ouest (x < 0), 6 à l'est. Les n° 9 et 10 flanquent la gare (3 m du quai, voie à 3,4 m).

Le chemin des voyageurs (z = −342, |x| ≤ 55), la voie (z = −358) et le quai de la gare ne changent pas : ils sont libres (contrôles L6, L7).

Fine placement : si le Lead doit décaler un bâtiment (modèle de l'Art plus grand que sa taille nominale), il garde la **règle** (façade à |x| = 9 m, pas de 2,4 m, ruelles de 4 m, 1 m de marge autour de la place) et relance les contrôles du §5 ; les valeurs ci-dessus sont celles que le script a vérifiées.

## 3. Lotissements (village qui grandit)

### 3.1 Principe
6 lotissements achetables, **une plaque chacune** (`Lot1` à `Lot6`), posée sur la ruelle à l'entrée du lotissement. Chaque lotissement = **6 maisons** (3 de chaque côté de la ruelle, façades face à face), pas de **18 m** (jardin de 8,4 m), variante allégée de la maison `MET_Village_HouseLot` (même silhouette que `HouseSleeping`, ≤ 800 triangles, 2 toits). Elles sortent de la neige l'une après l'autre (0,35 s d'écart), fenêtres chaudes ensuite ; pas de fumée ni de lumière en plus (budgets de VILLAGE.md §10 intacts). **Place fixe** : pas de choix A/B (une plaque, un lieu). Aucun remboursement, aucun déplacement (comme le village).

| N° | Id | Nom (commun, DEC-050) | Côté / ruelle | Maisons (x des centres, ± selon le côté) | Plaque (x ; z) |
|---|---|---|---|---|---|
| 1 | `Lot1` | Les Mélèzes | ouest, R1 | 32, 50, 68 | (−24 ; −172,6) |
| 2 | `Lot2` | Les Chamois | est, R1 | 32, 50, 68 | (24 ; −172,6) |
| 3 | `Lot3` | Les Gentianes | ouest, R2 | 32, 50, 68 | (−24 ; −282) |
| 4 | `Lot4` | Le Torrent | est, R2 | 32, 50, 68 | (24 ; −282) |
| 5 | `Lot5` | Le Plateau | ouest, R1 | 90, 108, 126 | (−82 ; −172,6) |
| 6 | `Lot6` | La Combe | est, R1 | 90, 108, 126 | (82 ; −172,6) |
- Rangée nord de la ruelle : z = R + 6,8, cran 0 ; rangée sud : z = R − 6,8, cran 12 (R1 : −165,8 et −179,4 ; R2 : −275,2 et −288,8). Maison n° k d'un lotissement : k = 1 à 3 rangée nord (x croissant en valeur absolue), k = 4 à 6 rangée sud. Identifiants d'emprise `V_Lot<n>_<k>`.
- Le village couvre alors de x = −131 à 131 et de z = −128 à −355, soit toute sa zone modelée à 19 m près. Le bord extérieur (|x| de 150 à 190) demanderait de modeler le relief (régénération de la carte, accord du créateur) : **hors de cette spec**.

### 3.2 Déblocage, prix, rythme (central 30 % des recettes comme le village ; `economy_village_v2_sim.py`)
- **Déblocage** : la plaque `Lot1` s'ouvre quand les **25 plaques** du village sont achetées ; `Lot n+1` quand `Lot n` est acheté. Une plaque ouverte à la fois (le suivant n'est pas annoncé avant), donc rien ne ralentit le village (2 h 56 inchangé).
- **Prix** : part de 30 % des recettes pendant l'écart visé, arrondie à 500 € (même règle que le village).

| Lot | Prix | Clients | Écart visé | Heure d'achat (central, 30 %) |
|---|---|---|---|---|
| 1 | 8 500 € | +0,5 % | 12 min | 3 h 08 |
| 2 | 12 000 € | +0,5 % | 16 min | 3 h 24 |
| 3 | 16 500 € | +1,0 % | 20 min | 3 h 44 |
| 4 | 21 500 € | +1,0 % | 24 min | 4 h 08 |
| 5 | 27 500 € | +1,5 % | 28 min | 4 h 36 |
| 6 | 34 500 € | +1,5 % | 32 min | 5 h 08 |
| Total | **120 500 €** (19,8 % des recettes cumulées jusqu'à 5 h 08) | **+6 %** | | pressé (100 %) : fin à 3 h 06 |
- **Effet** : clients seulement (facteur de taux d'arrivée, comme la gare ou l'auberge). **Pas de beauté** : la beauté du village s'ajoute à celle de la station, déjà plafonnée à 100 quand le joueur la soigne, donc invisible. Pas de commerce, pas de satisfaction, pas de patience.
- **Rentabilité** : volontairement faible (200 à 700 min de rentabilité) : ce sont des achats de fin de partie, comme la fontaine ou le sapin. Rythme : après 2 h 56, un achat de lotissement toutes les 12 à 32 min en plus de l'arbre, des pastilles et du grand chalet (jusqu'à 6 h 08).
- **XP** : chaque lotissement compte comme une plaque « Build » (15 % du niveau en cours).
- **Effet visible à l'achat (≤ 10 s)** : les 6 maisons sortent de la neige, lampadaires de la ruelle allumés, deux clients sortent d'une maison (voyageurs existants, aucun PNJ en plus).
- **Anti pay-to-win** : aucun effet en Robux. D1 : jouable seul.

### 3.3 Budget de triangles
Village complet actuel 118 800 + 36 × 800 = **147 600**, plafond proposé **150 000** (VILLAGE.md §10 : 120 000). À mesurer par le QA sur PS5 ; repli : lotissements 5 et 6 coupés au-delà de 350 studs (aucune maison de lotissement mise à jour hors caméra).

## 4. Sauvegarde et migration
- **`vg` : inchangé** (25 plaques bits 0 à 24, sites B bits 25 à 29, intro bit 30 ; le bit 31 est le seul libre et `bit32` s'arrête là). **`v1` : plein** (bits 0 à 20 plaques et choix, 21 à 36 jour du chocolat, plafond 2^37 − 1).
- **Nouveau champ `vl`** : entier, bit n − 1 = lotissement n (bits 0 à 5, valeur ≤ 63). Schéma +1 (`v14`) : `vl = 0` par migration, aucun gain rétroactif, garde contre la re-migration (comme v11 → v12 → v13). Assainissement : valeur illisible → 0 ; bits ≥ 6 écartés ; un lotissement sans le précédent est **gardé** (on ne retire jamais un achat) et signalé (`lotOrphan`). Un lotissement sans village complet est gardé de la même façon.
- **Taille** : `,"vl":63` = **8 octets**. Pire cas 19 926 (DEC-065, `SaveV8.spec`) + 8 = **19 934 octets** sur 24 576, marge 4 642 (contrôle S2). Le Lead refait la mesure avec les champs de la V1 (école, hôtel, hors ligne) avant de coder.
- **Réseau** : achat par la Remote existante `PadBuy` (plaques `Pad_Village_Lot<n>`, même routage que les plaques du village) ; aucune Remote neuve. Contrôles serveur du village repris : profil chargé, sa vallée, 25 plaques, lotissement précédent possédé, personnage à 12 studs, prix lu dans la Config, état avant argent, refus en quarantaine.
- **Les positions** ne sont pas sauvegardées (Config) : aucune sauvegarde ne dépend d'elles. Les plaques gardent leurs identifiants (`Pad_Village_<n>_<A|B>`).

## 5. Contrôles que le Lead doit faire passer
**Étoiles**
- E1. `Reputation.Stars = { 50, 65, 80, 88, 95 }` : la config se charge (assertions de `Economy.luau`), `StarsFor` rend 4 et 5, jamais de recul, 0 octet de plus (`SchemaMaxStars` = 8, `SchemaMaxGifts` = 32).
- E2. `Star4`, `Star5` : primes 20 000 et 40 000 centimes, une seule fois (E2-01 d'`ObjectiveService`), après `Star3` dans l'ordre libre ; commentaire « 0..3 » de `ClientContract` à corriger.
- E3. Facteur d'arrivée : 1,00 (≤ ★3), 1,01 (★4), 1,03 (★5), testé en pur dans `VisitorRules`.
- E4. Mesure en Play (`MET_Debug`) : heure réelle de ★4 et ★5 pour un joueur conseillé, à reporter ici (le modèle donne 19 min 43 et 24 min 21).
- E5. Relancer `economy_stars_sim.py` (6/6) et `economy_village_v2_sim.py` après tout changement de valeur.

**Village et lotissements**
- V1. Recopier §2.2 et §3.1 dans `ValleyTemplate.Village` (`villageSite(...)`, 12 maisons, lots) puis `py -I -X utf8 tools/studio/check_village_footprints.py` : contrôles 1 à 11 verts. Le contrôle 6 (miroir de la simulation) et le contrôle 11 (annexes de l'école et de l'hôtel, ≥ 2 m de toute emprise du village) sont à relancer : **non exécutés sur ce tracé**. Je mets à jour `FOOTPRINTS` / `HOUSES` d'`economy_village_sim.py` dans le même pas que le Lead pour que le contrôle 6 repasse.
- V2. Étendre ce script aux lotissements (emprises `V_Lot<n>_<k>`, ruelles de 4 m libres, rue et place libres, tout dans |x| ≤ 150) ; les contrôles L1 à L12 de `economy_village_v2_sim.py` sont la référence.
- V3. `Strings.Village.Order` : l'ordre des 25 plaques ne change pas ; ajouter `Lot1..Lot6` après, sans toucher au contrôle 7.
- V4. Plaques : jamais plus de 4 plaques visibles (une plaque de lotissement à la fois, après les 25).
- V5. `EconomyVillage.Lots` (6 entrées : id, prix en centimes, `arrivalsPct`), centimes entiers croissants, multiples de 50 €.
- V6. Migration `vl` : aller-retour exact 0..63, sauvegarde existante inchangée, re-migration refusée, pire cas < 24 576 (`SaveV8.spec`).
- V7. Terrasses : plate-forme et muret sous chaque rangée (`Footings` en cours), dénivelé ≤ 3,0 m par emprise ; aucun avatar coincé, aucun bâtiment en l'air.
- V8. Budget : QA mesure triangles et mémoire PS5 (≤ 150 000).

## 6. Points à trancher par le créateur
1. **Étoiles 4 et 5 : trop tôt ?** Dans le modèle, ★4 tombe vers 20 min et ★5 vers 24 min, avant l'ouverture du village (40 min) : c'est bien un jalon de la 1re session, mais plus tard dans le jeu complet. ★5 exige la dameuse, un café niveau 2 et une belle station. Je garde 88 et 95 (ta décision) ; si le Play réel montre ★5 avant 25 min, je propose de passer à 92 et 98.
2. **Lotissements : achat de fin de partie, sans retour d'argent ?** 120 500 € pour +6 % de clients (rentabilité de 9 à 12 h) : le but est de voir le village grandir et d'occuper les 3 h 08 à 5 h 08. Dans le pire cas (effets de ce document ajoutés à la courbe), le grand chalet finit à **4 h 55 au lieu de 5 h 01** : le garde-fou existant (« ≥ 5 h ») serait franchi de 5 min. Je propose de ramener ce garde-fou à 4 h 30 ; dans la courbe (hypothèse principale), le chalet reste à 5 h 57 à 6 h 08.

## 7. Hors périmètre
Bord extérieur de la zone (|x| de 150 à 190, relief à modeler), choix de plusieurs styles de lotissement, habitants animés, lotissements payants en Robux (jamais), 2e vallée, nouveaux PNJ.
