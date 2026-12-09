# Dameuse améliorable : vitesse, largeur damée, confort de conduite

Propriétaire : game-economy-designer · Relecteurs : lead-luau-developer (faisabilité, Config, Remotes), ui-ux (panneau du garage, écran de conduite), art-blender-artist (variantes de la dameuse) · Dernière mise à jour : 2026-12-09 · Statut : **v0.2, VALIDÉE (DEC-085) ET CODÉE** par le Lead (`Config/EconomyProgression.Upgrades.Groomer`, `GroomerRules`, `GroomerService`, `UpgradeService` ; statut du code : *généré*, tests Luau et Play non exécutés, voir `docs/TechnicalArchitecture.md` « Dameuse améliorable »). Valeurs de la Config confirmées par le game-economy-designer (contrôle 12). Choix du créateur (DEC-085, §11) : 1, 2, 3 et 5 retenus ; 4 (remontées arrêtées pendant le damage) : mesurer en Play d'abord.

Cadre : `docs/PLAN_ULTRA.md` phase U2 (« Dameuse améliorable (vitesse, largeur damée, confort) », couloir D puis A), D11 (l'argent vient des clients ; aucun multiplicateur vendu), DEC-013 (la dameuse est un bonus, jamais un malus), DEC-043 (rythme rapide et constant), DEC-064 (améliorations rallongées), DEC-074 et DEC-080 (arbre v2 : branche Pistes), DEC-084 (kits d'assets réutilisables), retour PS5 du 2026-12-08 (on dame **la nuit**, remontées arrêtées pendant le passage).
Simulation : `py -I -X utf8 tools/validation/economy_groomer_sim.py` → **« TOUS LES CONTRÔLES PASSENT » (12 contrôles, dont le 12 « Config = proposition »), exécutée localement le 2026-12-09 sur la Config codée.** Chiffres identiques à la v0.1 (mêmes valeurs). Essais de mutation : §12.

---

## 0. En bref
1. **3 axes, 11 pastilles** sur le panneau du garage (comme les lignes du téléski) : **Vitesse** (3 niveaux), **Largeur damée** (4), **Confort de conduite** (4). Payées en euros du jeu, jamais en Robux. Aucune nouvelle monnaie.
2. **Vitesse** : 6,0 → 6,8 → 7,6 → 8,4 m/s. La piste de référence (316 m) passe de **65 s à 50 s** (44 s avec l'arbre). Chaque niveau : +10 % au moins et 4 s de moins par piste.
3. **Largeur damée** : la bande de stries passe de 13,6 à **25 studs** ; la neige damée s'use **jusqu'à 30 % moins vite** (« les skieurs s'étalent sur toute la largeur damée »). À 1 h de jeu, une piste reste « Damée » **26 min au lieu de 18** : elle tient d'une nuit à l'autre. (Sens de la largeur : validé, DEC-085 choix 1.)
4. **Confort** : **régulateur** (plus besoin de tenir R2), **enchaînement des pistes** (une seule pression pour toutes les pistes de la nuit), cabine chauffée avec radio, cabine panoramique. Sortie du garage 10 → 4 s. (Régulateur et enchaînement : validés, DEC-085 choix 2 ; Lina apprend l'enchaînement à la fin de la mission 7.1 : choix 5.)
5. **Ni inutile ni dominant (simulé)** : prix de **60 € à 1 500 €** (0,15 à 0,6 min de recette quand la pastille s'ouvre), une pastille de dameuse achetée toutes les 7 à 36 min de 18 min à 3 h 37 (joueur central) ; la vitesse se rembourse en **28 à 52 min** (argent des remontées qui tournent plus longtemps) ; la largeur coûte le même prix par point de satisfaction que le téléski niv. 3-4 ; aucune pastille ne rapporte plus qu'une pastille de Publicité tardive ; le rythme général des achats ne ralentit pas.
6. **À signaler** (non corrigé par moi) : damer arrête toutes les remontées ; avec 5 pistes, c'est jusqu'à **28 % de la recette** d'un cycle si les skieurs en file sont perdus (borne haute, à mesurer en Play, §8.1). Et la mission 7.2 avec les 5 pistes de U3 n'est possible sans arbre (Neige de culture) que si la dameuse est améliorée (§8.2).

---

## 1. Ce qui existait avant DEC-085 (relevé du code, 2026-12-09, avant la fusion du Lead)

| Élément | Valeur | Où |
|---|---|---|
| Vitesse | 6 m/s, sur rails, accélérateur tenu (intention renouvelée toutes les 0,2 s, tenue 0,5 s) | `Config/Economy.Groomer.SpeedMps`, `Utilities/GroomerRules` |
| Sortie du garage / pause de fin | 10 s / 2,5 s | `Economy.Groomer.BoardSeconds`, `GroomerRules.FinishSeconds` |
| Coût par passage | 0 € | `Economy.Groomer.PassCost` |
| Quand | **la nuit seulement** (5 min sur 20) ; un passage commencé se termine | `GroomerRules.CanStartIn`, `EconomyAlpha.DayCycle` |
| Quelle piste | la moins damée, puis la plus longue ; une sortie = une piste entière | `GroomerRules.PickSlope` |
| Pendant le passage | **aucune remontée du joueur n'embarque** (la file attend) | `VisitorRules` (`env.liftsPaused`) |
| Neige | tronçons de 20 m, chaque descente use chaque tronçon de 1/16 ; « Damée » ≥ 60 | `Economy.Snow` |
| Effet | terme Neige 0 à +5 de satisfaction ; critère Pistes du Guide (12 points) ; missions 7.2 (« toutes les pistes ≥ 60, de nuit ») et 7.MA | `SnowRules`, `SnowGuideRules`, `Config/Story` |
| Arbre (Pistes) | dameuse +10 / +5 / +5 % (plafond 25 %), usure −30 %, Neige de culture (plancher 60, niv. 16), Ski de nuit (+20 % d'arrivées la nuit) | `Config/EconomyProgression` (PIS) |
| Modèle | `MET_Vehicle_Groomer_A` (réaliste dès le départ, 13,6 × 25,5 studs) ; objets de l'arbre : treuil, chauffe-moteur, gyrophare, traces | `assets/models/vehicles/`, `assets/models/tree/` |

**Ce qui coince pour le joueur** (simulé, §5) : il tient R2 **188 s par nuit** avec 3 pistes et appuie 3 fois ; avec les 5 pistes prévues en U3, une nuit ne suffit plus (340 s en cabine pour 300 s de nuit sans amélioration) ; les « dameuse +5 % » de l'arbre ne se sentent pas (retour du 2026-12-08).

---

## 2. Spécification

**Piliers** : Construction et gestion (améliorer un équipement, gérer la neige et les nuits) ; Activités directes (conduire).
**Objectif joueur** : damer toutes ses pistes chaque nuit, plus vite et plus confortablement, et garder des pistes « Damées » plus longtemps.
**Déblocage** : le panneau d'améliorations du garage (Carré devant le garage, comme les autres bâtiments) dès le carnet de Steve (12:41) ; chaque pastille s'ouvre à un **niveau du joueur** (porte), puis s'achète en euros du jeu (portes par niveau du joueur : validées, DEC-085 choix 3 ; codé : `playerLevels`, refus `"Locked"` ; garage construit exigé) (sans porte, tout serait acheté avant 30 min : retour du créateur « on finit vite les améliorations »).

### 2.1 Vitesse (3 niveaux)

| Niveau | Porte (central) | Prix | Vitesse | Piste de 316 m (sans / avec l'arbre +20 %) | Ce que le joueur ressent et voit |
|---|---|---|---|---|---|
| V0 | — | — | 6,0 m/s | 65,2 s / 56,4 s | (aujourd'hui) |
| V1 | niv. 16 (33 min) | **100 €** | 6,8 m/s | 59,0 s / 51,2 s | chenilles à **crampons d'acier**, moteur plus aigu ; la piste défile nettement plus vite |
| V2 | niv. 30 (1 h 18) | **300 €** | 7,6 m/s | 54,1 s / 47,1 s | **fraise haute vitesse** : gerbe de neige plus haute derrière la dameuse |
| V3 | niv. 55 (2 h 41) | **700 €** | 8,4 m/s | 50,1 s / 43,8 s | **moteur V8**, double échappement chromé, grondement plus grave |

Durées : sortie du garage + longueur ÷ vitesse + 2,5 s de fin, accélérateur tenu. Tout au maximum (V3, confort 4, arbre +20 %) : **37,8 s** (10,1 m/s ≈ 36 km/h). Plafond : 8,4 m/s pour la machine, **10,5 m/s** avec l'arbre (plafond 25 %).

### 2.2 Largeur damée (4 niveaux)

| Niveau | Porte (central) | Prix | Bande de stries | Usure de la neige | Reste « Damée » après un damage (1 h, 3 pistes) | Neige moyenne / terme Neige moyen |
|---|---|---|---|---|---|---|
| L0 | — | — | 13,6 studs (la dameuse) | × 1,00 | 18,3 min | 78,1 / 3,91 |
| L1 | niv. 14 (26 min) | **60 €** | 16 studs : **lame élargie** | × 0,925 | 19,8 min | 79,8 / 3,99 |
| L2 | niv. 27 (1 h 07) | **200 €** | 19 studs : **fraise à ailes repliables** | × 0,85 | 21,5 min | 81,4 / 4,08 |
| L3 | niv. 45 (2 h 09) | **450 €** | 22 studs : ailes dépliées, **peigne de finition** large | × 0,775 | 23,6 min | 83,1 / 4,18 |
| L4 | niv. 70 (3 h 37) | **900 €** | 25 studs : **lame 12 voies**, finisseur à rouleau | × 0,70 | **26,2 min** | 84,7 / 4,31 |

**Ce que le joueur ressent** : derrière la dameuse, la bande de velours fraîchement damée s'élargit (visible sur le ruban et depuis le télésiège) ; dès L2, sa piste damée la nuit est **encore « Damée » à la nuit suivante** (cycle de 20 min) au trafic d'1 h : le panneau de la station reste au vert. Plafond : la largeur seule retire au plus 30 % d'usure ; **avec l'arbre, l'usure ne descend jamais sous la moitié** (plancher 0,5).

### 2.3 Pourquoi la largeur agit sur l'usure (validé, DEC-085 choix 1)
Aujourd'hui, un passage dame **toute** la piste, quelle que soit sa largeur (32 à 48 studs). Donner à la largeur son sens « réel » (une lame étroite oblige à faire plusieurs passages côte à côte) **ralentirait** le jeu d'aujourd'hui et ajouterait des allers-retours (corvée, contraire à DEC-043). Je propose donc : **la largeur damée décide de la tenue de la neige** (les skieurs se répartissent sur une surface damée plus large, la neige se creuse moins vite). C'est simple à coder (un facteur de plus dans l'usure, déjà multipliée par l'arbre), visible (bande de stries, minutes « Damée »), et ne pénalise personne.
*Autre choix possible* : passages côte à côte sur les pistes larges de U3 (DEC-076), une lame plus large en supprimant. Plus réaliste, mais plus long à chaque nuit et plus coûteux à coder ; à reconsidérer avec la spec des pistes U3.

### 2.4 Confort de conduite (4 niveaux)

| Niveau | Porte (central) | Prix | Sortie du garage | Fonction | Par nuit, 3 pistes (1 h) | Ce que le joueur ressent et voit |
|---|---|---|---|---|---|---|
| C0 | — | — | 10 s | — | 3 appuis, **R2 tenu 188 s**, 195 s en cabine | (aujourd'hui) |
| C1 | niv. 8 (12:45) | **60 €** | 8 s | **Régulateur** : une pression sur R2 lance la dameuse, elle avance seule ; R2 ou Rond l'arrêtent (DEC-085) | 3 appuis, R2 tenu 0 s | la main se repose ; voyant vert « Régulateur » dans l'écran de conduite |
| C2 | niv. 18 (39 min) | **250 €** | 6 s | **Enchaînement** : à la fin d'une piste, la dameuse passe seule à la suivante (fondu de 4 s), jusqu'à la dernière piste à damer (DEC-085 ; aussi appris par Lina à la fin de la 7.1, §8.2) | **1 appui**, 174 s en cabine | « Piste 2 / 3 » ; une seule pause « Pistes damées ! » à la fin |
| C3 | niv. 32 (1 h 25) | **600 €** | 5 s | **Cabine chauffée et radio** : la musique du jeu passe en « radio de cabine », vibration adoucie | 173 s | buée sur les vitres puis vitres claires, voyant de chauffage, poste de radio dans la cabine |
| C4 | niv. 65 (3 h 18) | **1 500 €** | 4 s | **Cabine panoramique** : choix de la caméra (cabine, arrière, vue haute) | 172 s | toit vitré, barre de phares LED blancs ; c'est aussi le **palier visuel** de la dameuse |

Le confort se paie surtout en **temps et en gestes** (aucun argent en plus) : C3 et C4 sont des achats de plaisir, au même titre que les paliers visuels (DEC-056).

### 2.5 Règles pour le code (le Lead décide de la forme)
- **Vitesse** (serveur seulement) : `vitesse = (Groomer.SpeedMps + somme des pastilles Vitesse) × (1 + min(arbre GroomerSpeed, 0,25))`. `GroomerRules.Step`, `NewDrive` et `ExpectedSeconds` prennent la vitesse machine en plus du bonus de l'arbre ; le client n'envoie toujours aucune vitesse.
- **Largeur** : `facteur d'usure = max(0,5 ; (1 − arbre SnowWear) × (1 − somme des pastilles Largeur))`, à la place du facteur actuel `env.snowWearFactor` (tout le reste de l'usure inchangé, plancher de la Neige de culture inchangé). La bande de stries (visuel client) suit `Width.band`.
- **Sortie du garage** : `BoardSeconds` = valeur du dernier niveau de Confort acheté (10, 8, 6, 5, 4).
- **Régulateur (C1)** : le serveur considère l'accélérateur tenu jusqu'à une intention « relâcher » ou Rond, **seulement si C1 est acheté** (contrôle serveur) ; le débit des intentions reste limité ; un client muet ne fait pas avancer plus vite (la vitesse reste celle du serveur). Le joueur peut toujours conduire à la main (R2 maintenu).
- **Enchaînement (C2)** : une session commencée **la nuit** continue après la fin de la nuit tant qu'il reste une piste valide non damée **dans cette session** (chaque piste au plus une fois par session) ; ordre = `PickSlope` ; entre deux pistes, fondu de 4 s (`TRANSFER`) sans retour au garage ; pause de fin (2,5 s) une seule fois, à la fin. Rond quitte à tout moment (tronçons déjà damés gardés). Les remontées restent arrêtées pendant toute la session (règle actuelle).
- **Achat** : `Config/EconomyProgression.Upgrades.Groomer` = 3 lignes `Speed`, `Width`, `Comfort` (prix et effets du §2.1 à §2.4), champ nouveau de porte par pastille (niveau du joueur), `countsForLevel = false`, aucun niveau de bâtiment. Sauvegarde : un compteur par ligne, comme les autres (3 petits entiers).
- **Vente / démolition du garage** (tranché par le Lead, v0.2) : les pastilles sont **attachées au joueur** (installation fixe, clé `"Groomer"` du champ `upgrades`) : la démolition du garage ne les retire pas et **ne les rembourse pas** (c'est sa machine, DEC-048). Sans risque économique : rien à revendre, donc aucune boucle achat / revente.
- **Code (v0.2)** : `GroomerBoardSeconds` est une valeur **absolue** (dernière pastille achetée, `UpgradeRules.Absolute`) ; vitesse et sortie figées au départ de la session (un achat compte à la session suivante, §7) ; aucune XP (`xp = false`).

---

## 3. États et transitions (conduite)
À pied → (pression « Damer », nuit) → **Sortie du garage** (BoardSeconds) → **Montée** (R2 tenu, ou régulateur actif) ⇄ **Arrêt** (R2 relâché ou régulateur coupé) → **Fin de piste** → avec Enchaînement et une piste restante : **Transfert** (4 s) → Montée … → **Pistes damées !** (2,5 s) → retour devant le garage. Rond, à tout moment : retour devant le garage, tronçons damés gardés. Inchangé : démolition du garage, piste retracée, mort ou départ du joueur terminent la session (règles actuelles).

## 4. Interactions avec les autres systèmes
- **Arbre, branche Pistes** : les deux s'additionnent sans se marcher dessus (vitesse multipliée ; usure multipliée avec plancher 0,5). Les objets de l'arbre restent sur la dameuse (gyrophare PIS-03, fumée PIS-07, treuil PIS-11) : les variantes de l'Art doivent les accueillir.
- **Pannes (U4, DEC-071 point 4)** : la panne « dameuse » divise la vitesse par 2 jusqu'à la réparation ; les améliorations ne protègent pas des pannes et ne sont pas perdues.
- **Missions 7.2 et 7.MA** : plus faciles, jamais exigées (§8.2).
- **Guide des Neiges** (critère Pistes, 12 points) : la largeur aide un peu (neige moyenne +6,6 points à 1 h tout au max).
- **Ski de nuit (PIS-SB)** : la nuit amène +20 % de clients pendant que les remontées sont arrêtées par le damage : la vitesse et l'enchaînement en valent un peu plus.
- **Actif et gestionnaire** : un dameur employé (alpha, `EconomyAlpha.Staff.SnowGroomer`) n'existe pas en V1. S'il arrive, il conduit la même machine améliorée, avec un damage moins bon (`GroomQuality` 0,7 à 0,9) : l'action directe garde son avantage.
- **D11 / Robux** : aucune pastille ne donne d'argent, de multiplicateur ni d'XP ; aucune n'est vendue en Robux. Les couleurs de la dameuse restent dans la personnalisation existante.

## 5. Rentabilité, rythme et poids (sortie de la simulation, central, pistes U3)

Hypothèses (modèle, pas un miroir du serveur) : skieurs servis et recette = courbes de `economy_upgrades_sim` ; 2 descentes par skieur réparties sur les pistes ; le joueur dame toutes les nuits tout ce qu'il peut commencer ; **part de la recette perdue pendant que les remontées sont arrêtées : 50 %** (bornes 0 et 100 %) ; valeur d'un point de terme Neige : 0,4 % de la recette (phase 3 mesurée : 0,24 % ; borne haute 1 %). Pistes : lancement 316, 280 et 350 m (ouvertes à 0, 18 et 30 min) ; U3 : + rouge 450 m (1 h 30) et noire 520 m (3 h), longueurs **provisoires** en attendant la spec des pistes U3.

| Pastille | Achat (central) | Prix | Min de recette | Gain | Retour |
|---|---|---|---|---|---|
| C1 Régulateur | 18:03 | 60 € | 0,18 | cabine −2 s/nuit, R2 tenu 0 s | (confort) |
| L1 | 26:47 | 60 € | 0,14 | Neige +0,08 | coût/point : voir ci-dessous |
| V1 | 33:21 | 100 € | 0,20 | cabine −17 s/nuit | **28 min** |
| C2 Enchaînement | 52:37 | 250 € | 0,33 | cabine −15 s/nuit, 1 appui | 52 min |
| L2 | 1 h 07 | 200 € | 0,21 | Neige +0,09 | — |
| V2 | 1 h 18 | 300 € | 0,27 | cabine −13 s/nuit | **49 min** |
| C3 Cabine chauffée | 1 h 46 | 600 € | 0,41 | sortie −1 s | (confort) |
| L3 | 2 h 09 | 450 € | 0,26 | Neige +0,10 | — |
| V3 | 2 h 42 | 700 € | 0,33 | cabine −15 s/nuit | **52 min** |
| C4 Cabine panoramique | 3 h 18 | 1 500 € | 0,59 | sortie −1 s | (confort, palier visuel) |
| L4 | 3 h 37 | 900 € | 0,33 | Neige +0,11 | — |

- **Vitesse** : remboursée en 28 à 52 min (cible ≤ 60 min) ; même si toute la file était perdue, aucune pastille ne se rembourse en moins de 14 min (pas une machine à sous).
- **Largeur** : 1,7 à 2,9 minutes de recette par point de satisfaction moyen, contre 1,0 à 3,3 pour le téléski niv. 3 et 4 (+1 satisfaction chacun) : **même prix que le reste du jeu**. En argent pur, elle rapporte peu (le terme Neige pèse au plus 5 points) : c'est une amélioration de tenue et de note, d'où ses petits prix.
- **Poids** : chaque pastille rapporte au plus **+0,70 %** de recette (une pastille de Publicité tardive : +1,5 %) ; les 11 ensemble, à 3 h : +5,1 % (central), +10,3 % (bornes hautes), uniquement en **réduisant le coût du damage** (même au maximum, damer arrête encore les remontées 221 s par nuit).
- **Rythme (DEC-043)** : avec les 11 pastilles, écart médian entre deux achats 1,12 → 1,08 min, écart le plus long 3,45 → 3,35 min (25 min à 6 h) ; les autres familles finissent 1 min plus tard (6 h 17 → 6 h 18). Prudent et rapide : mêmes premiers achats, dernière pastille à 5 h 25 et 2 h 55.

## 6. Plafonds
Vitesse machine ≤ 8,4 m/s, avec l'arbre ≤ 10,5 m/s ; largeur ≤ −30 % d'usure, facteur combiné ≥ 0,5 ; sortie du garage ≥ 4 s ; un passage par piste et par session ; damage toujours **la nuit** (l'enchaînement ne permet pas de commencer de jour) ; coût par passage 0 €.

## 7. Cas limites
- Piste démolie ou retracée pendant un enchaînement : la session passe à la piste suivante (ou se termine s'il n'y en a plus) ; rien n'est perdu.
- Nouvelle piste tracée pendant la session : prise en compte seulement à la session suivante.
- Déconnexion pendant un enchaînement : comme aujourd'hui, la dameuse rentre, les tronçons damés restent.
- Régulateur actif et joueur inactif (manette posée) : la dameuse finit la piste en cours puis s'arrête (avec C2, finit la session) ; l'anti-AFK de Roblox reste la règle.
- Achat d'une pastille pendant la conduite : effet au prochain passage (pas de saut de vitesse en pleine montée).
- Une seule dameuse par vallée (inchangé) ; personne d'autre ne conduit la dameuse du joueur (D1, D8 plus tard).

## 8. À signaler au Studio Director (non corrigé par moi)

### 8.1 Le damage coûte cher en clients
Depuis le 2026-12-08, aucune remontée n'embarque pendant un passage. Sans amélioration, à 3 h avec 5 pistes : **340 s de remontées arrêtées par cycle de 20 min**. Si les skieurs en file sont perdus (file pleine, `MaxSimulated`), c'est jusqu'à **28 % de la recette du cycle** ; s'ils attendent puis montent, presque rien. Un joueur qui calcule pourrait ne plus damer, ce qui contredirait DEC-013 (« bonus, jamais malus »). **Proposition** : mesurer en Play (QA : recette d'un cycle avec et sans damage, 3 pistes, 1 h) ; si la perte dépasse 5 %, arrêter seulement la remontée qui dessert la piste damée, ou laisser la file attendre sans malus d'attente.
**v0.2** : DEC-085 choix 4 = **mesurer d'abord**. Le Lead a codé la mesure seulement (`GroomerRules.LossMeter`, tenue par `VisitorService` : référence = recette moyenne des 120 s sans damage, fenêtre fermée 60 s après la reprise ; journal `[Groomer] Mesure §8.1`, MET_Debug `Groomer` et `Visitors`). Rien n'est changé dans le jeu tant que la mesure n'est pas faite en Play (QA) ; seuil de décision proposé : 5 % de la recette d'un cycle.

### 8.2 Mission 7.2 avec les 5 pistes de U3
Règle actuelle : « de nuit, toutes les pistes ≥ 60 ». Avec 3 pistes, elle reste toujours possible sans amélioration ni arbre (simulé de 1 h à 8 h). Avec 5 pistes à fort trafic et **sans** la Neige de culture (PIS-SA), une piste damée la veille est déjà sous 60 quand la dernière est finie : la 7.2 ne devient possible qu'avec V3 + enchaînement. Les améliorations ne doivent pas être obligatoires. **Proposition** (pour la spec des pistes U3) : (a) règle de la 7.2 « toutes les pistes damées pendant une même session commencée de nuit » ; et (b) dans la mission 7.1, **Lina apprend l'enchaînement au joueur** (C2 offert s'il ne l'a pas : « Marmotte et moi, on enchaîne les pistes sans rentrer au garage »). *(v0.1 : à valider ; texte : narrative-designer)*
**v0.2** : DEC-085 choix 5 = (b) retenu ; (a) non retenu (règle de la 7.2 inchangée). Codé : à la réussite de `Ch07M1`, la **fonction** Enchaînement est apprise (sans la pastille C2 : la sortie du garage reste celle du confort acheté) ; ProgressEvent `GroomerLesson`, texte définitif à écrire (narrative-designer, clé provisoire `Groomer.LinaChain`). Conséquence économique : pour un joueur qui a fini la 7.1, la pastille C2 ne vaut plus que −2 s de sortie (8 → 6 s) et l'accès à C3 et C4 ; à 250 € (0,33 min de recette), elle reste un petit achat de passage, sans regret : aucun changement de prix.

### 8.3 Plus tard dans la partie
Après la Neige de culture (≈ 2 h à 3 h, arbre réparti), la neige ne descend plus sous 60 : la largeur ne joue plus que sur 60 → 100 (terme Neige 3 → 5). C'est voulu (le plancher est la récompense de l'arbre) et chiffré dans les prix.

## 9. Critères d'acceptation (testables)
- [ ] Sans aucune pastille, rien ne change : piste de 316 m damée en 63 s ± 3 s (fin non comptée), sortie 10 s, usure 1/16 par descente, coût par passage 0 € (tests `Groomer.spec`, `Snow.spec` existants).
- [ ] Avec V1, V2, V3 : vitesse serveur 6,8 / 7,6 / 8,4 m/s (± 0,05), mesurée par MET_Debug « Groomer » ; avec l'arbre à +20 % : 8,16 / 9,12 / 10,08 m/s ; jamais plus de 10,5 m/s, même avec une requête forgée ou un spam d'intentions.
- [ ] Avec L1 à L4 : une descente use chaque tronçon de 1/16 × 0,925 / 0,85 / 0,775 / 0,70 (× arbre), jamais moins de 1/16 × 0,5 ; le plancher 60 de la Neige de culture est inchangé.
- [ ] La bande de stries derrière la dameuse mesure 16 / 19 / 22 / 25 studs selon la largeur achetée (vérifié en Play, capture).
- [ ] C1 : une pression sur R2 suffit, la dameuse avance seule à la vitesse serveur ; R2 ou Rond l'arrêtent ; sans C1, relâcher R2 arrête la dameuse (comportement actuel).
- [ ] C2 : une pression de nuit dame toutes les pistes valides une fois chacune, dans l'ordre de `PickSlope`, avec un fondu de 4 s entre deux pistes et une seule pause « Pistes damées ! » ; Rond arrête et garde les tronçons damés ; impossible de lancer une session de jour.
- [ ] Sortie du garage : 8 / 6 / 5 / 4 s selon le confort acheté.
- [ ] Chaque pastille ne s'achète qu'au niveau du joueur indiqué et au prix exact (§2.1 à §2.4) ; le serveur refuse sinon sans rien changer ; les pastilles sont relues identiques après reconnexion.
- [ ] Aucune pastille ne crédite d'argent ni ne change un prix, une dépense ou l'XP (revue de code QA) ; aucune n'est liée à un produit Robux.
- [x] Simulation : `py -I -X utf8 tools/validation/economy_groomer_sim.py` → « TOUS LES CONTRÔLES PASSENT », et contrôle 12 « Config = proposition » vert une fois la Config branchée (**exécuté localement le 2026-12-09**, 12/12, Config codée par le Lead).
- [ ] Après la mission 7.1 réussie, sans la pastille C2 : l'enchaînement fonctionne ; la sortie du garage reste celle du confort acheté (10 / 8 s).
- [ ] Démolir puis reconstruire le garage : les pastilles restent, aucun euro n'est rendu.

## 10. Ce que ça demande aux autres

**Lead Luau (couloir A)**
1. `Types/Refonte` : effets `GroomerSpeedMps`, `GroomerWear`, `GroomerBoardSeconds`, `GroomerFeature` (ou équivalent) ; champ de porte « niveau du joueur » par pastille.
2. `Config/EconomyProgression.Upgrades.Groomer` (3 lignes, valeurs du §2) : je peux écrire les valeurs moi-même dès que les types existent.
3. `GroomerRules` / `GroomerService` : vitesse machine × arbre ; `BoardSeconds` du confort ; régulateur (intention tenue côté serveur si C1) ; enchaînement (session de plusieurs pistes, transfert de 4 s, une seule fin) ; `ExpectedSeconds` à jour.
4. `VisitorService` : facteur d'usure combiné avec le plancher 0,5.
5. Tests : `Groomer.spec` (vitesse, plafond, régulateur, enchaînement, refus de jour), `Snow.spec` (usure combinée), achat et porte des pastilles.
6. Relire le §8.1 (perte pendant l'arrêt des remontées) et proposer la mesure.

**UI/UX (couloir B)** : lignes « Vitesse », « Largeur damée », « Confort » dans le panneau du garage, avec **avant → après en unités du jeu** (« Piste de Steve : 59 s → 54 s », « Reste Damée : 20 → 22 min », « Plus besoin de tenir R2 ») ; voyant du régulateur et compteur « Piste 2 / 5 » dans l'écran de conduite ; choix de caméra (C4) à la manette ; textes dans `Strings`.

**Art (couloir C)** : variantes de `MET_Vehicle_Groomer_A` en **pièces ajoutées** sur la dameuse existante (kit DEC-084, aucun nouveau véhicule, réaliste dès le départ, rouge #C8282E seule couleur vive) :
- Vitesse : `MET_GroomerKit_TrackCleats` (crampons d'acier sur les chenilles), `MET_GroomerKit_TillerFast` (dents de fraise et gerbe), `MET_GroomerKit_V8Exhaust` (double échappement chromé, compatible avec la fumée PIS-07).
- Largeur : `MET_GroomerKit_BladeWide` (lame élargie), `MET_GroomerKit_TillerWings` (ailes repliées et dépliées : 2 positions), `MET_GroomerKit_FinisherWide` (peigne et rouleau finisseur) ; texture de stries `groom_tracks` réutilisée en 4 largeurs (16, 19, 22, 25 studs).
- Confort : `MET_GroomerKit_CabHeated` (radio, voyant, vitres chauffantes), `MET_GroomerKit_CabPanorama` (toit vitré, barre de LED blancs).
Budget : ≤ 1 500 triangles par pièce, dameuse complète ≤ 12 000 (budget proposé 8 000 pour la base, en attente d'accord du créateur) ; pièces compatibles avec le treuil (PIS-11), le chauffe-moteur (PIS-07) et le gyrophare (PIS-03) déjà livrés.

**QA** : critères du §9, mesure du §8.1 en Play, essai manette du régulateur et de l'enchaînement.
**Narrative** (si §8.2 b validé) : réplique de Lina dans la 7.1.

## 11. Questions pour Mathis (réponses : DEC-085, 2026-12-09)
**Réponses** : 1 oui, 2 oui, 3 oui, 5 oui ; 4 : mesurer en Play d'abord (mesure codée, décision après le Play). Questions d'origine, pour mémoire :

1. **Largeur** : d'accord pour qu'une lame plus large fasse **tenir la neige plus longtemps** (bande de stries plus large, piste « Damée » plus longtemps), plutôt que des passages côte à côte ? *Recommandé : oui.*
2. **Régulateur et enchaînement** : d'accord pour ces deux façons de conduire nouvelles (plus besoin de tenir R2 ; une pression pour toutes les pistes de la nuit) ? Tu peux toujours conduire à la main. *Recommandé : oui.*
3. **Portes par niveau** : les pastilles de la dameuse s'ouvrent au fil des niveaux (de 12 min à 3 h 40), pour qu'il y ait toujours une amélioration de dameuse à venir. *Recommandé : oui.*
4. **Remontées arrêtées pendant le damage** (§8.1) : on mesure en Play ; si ça coûte trop, on n'arrête que la remontée de la piste damée. *Recommandé : mesurer d'abord.*
5. **Lina et la mission 7.2** (§8.2) : Lina t'apprend l'enchaînement si tu ne l'as pas. *Recommandé : oui.*

## 12. Simulation
Commande : `py -I -X utf8 tools/validation/economy_groomer_sim.py` (déterministe, environ 6 s). Lecture seule : Config (`Economy`, `EconomyAlpha`, `EconomyProgression`), `GroomerRules.FinishSeconds` ; réutilise `skilltree_xp_sim`, `economy_upgrades_sim`, `economy_skilltree_feel_sim`.
Contrôles : 1 base = Config ; 2 plafonds ; 3 chaque pastille se sent ; 4 jamais bloquant ; 5 utile ; 6 vitesse remboursée en ≤ 60 min ; 7 largeur au prix du marché ; 8 jamais dominant ; 9 rythme DEC-043 ; 10 prix abordables ; 11 D11 ; 12 Config = proposition (v0.2 : **toutes** les valeurs de `Upgrades.Groomer`, lues par le lecteur de Config commun `economy_progression_check.load_config` : prix, portes `playerLevels`, effet et montant par pastille, `bandStuds`, `features`, famille `None`, `xp = false`, `countsForLevel = false`, aucun niveau ; en v0.1 il ne comparait que les prix).
Essais de mutation (2026-12-09) : vitesse à 10 € → échecs 8 et 10 ; vitesse à 1 000 / 3 000 / 9 000 € → échecs 6 et 10 ; largeur −20 % par niveau → échecs 2, 3 et 7 ; confort sans gain de sortie → échec 3. Contrôle 12 (v0.2, sur une copie en mémoire de la Config) : porte Vitesse 16 → 15, usure L3 0,075 → 0,08, bande L4 25 → 24, sortie C1 8 → 7 s, prix C4 1 500 → 1 400 €, `xp = true` : chacun détecté et nommé.
Catalogue commun : `economy_upgrades_sim.catalog_before` **ignore** `Upgrades.Groomer` (catalogue « avant dameuse », lu par 8 simulations) ; les 11 pastilles y sont ajoutées par `economy_groomer_sim.groomer_lines` avec leurs heures d'ouverture (portes de niveau du joueur, que `economy_upgrades_sim` ne connaît pas). `economy_progression_check` compte 8 genres (`Groomer`, famille `None`).

## Journal
| Version | Date | Changement |
|---|---|---|
| 0.1 | 2026-12-09 | Première proposition (Plan Ultra U2) : 3 axes, 11 pastilles, simulation `economy_groomer_sim.py` (11 contrôles verts), points 8.1 et 8.2 signalés. |
| 0.2 | 2026-12-09 | **Validée (DEC-085, choix 1, 2, 3, 5 ; 4 = mesurer d'abord) et codée** par le Lead. Valeurs de `Config/EconomyProgression.Upgrades.Groomer` confirmées identiques à la spec (contrôle 12 renforcé : toutes les valeurs, plus seulement les prix) ; mention « à confirmer » retirée de la Config. Aucune valeur changée : simulation avant / après identique (12/12). Ajouts : vente du garage (pastilles attachées au joueur, jamais remboursées), Lina et l'enchaînement (choix 5 b, règle 7.2 inchangée), mesure §8.1 codée, 2 critères d'acceptation. Outils : `economy_upgrades_sim.catalog_before` ignore `Groomer` (8 simulations plantaient : KeyError) ; `economy_progression_check` : 8 genres, `Groomer` en famille `None` (2 échecs corrigés). |
