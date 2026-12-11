# Chiffrage du nouveau début (DEC-137)

Dernière mise à jour : 2026-12-11 (v1.0)
Auteur : lead-luau-developer, à la demande du Studio Director. Relecteur proposé : game-economy-designer (heures Économie), qa-engineer (heures QA).
Statut : **document seulement**. Aucun code, aucune Config, rien dans Studio. L'état actuel (§1) est **lu dans le code et la Config** (branche `prototype-d3`, commit `d08cc21`) : il n'a pas été vérifié en jeu.

Sources : `docs/Decisions.md` (DEC-137, DEC-128, DEC-132), `docs/design/PLAN_NOUVEAU_DEBUT.html` (y compris les données de ses deux scripts), `docs/design/DEROULE_15_MIN_2026-12-10.md`, `docs/reports/plan-village-agrandi-2026-12-10.md`, `docs/design/VILLAGE*.md`, `docs/design/CARTE_6_HEURES.md`, et le code cité à chaque ligne.

Deux lots ont été ajoutés à la demande du créateur (relayée par le Studio Director, 11/12, 04:30 et 04:31) : la **cabane dans l'arbre** (lot 11) et la **revue visuelle de toute la zone explorable** (lot 12).

---

## 0. En bref

- **Travail total estimé : environ 500 heures d'agent**. Répartition : Lead 177, Art 121, QA 79, ui-ux 64, Économie 44, Narration 11. Le Lead et l'Art sont les deux goulets.
- **Sortie complète** (tout DEC-137, grand village de 120 maisons compris) :
  - date visée sans imprévu : **samedi 9 janvier 2027** ;
  - **date réaliste à annoncer : samedi 16 janvier 2027**, avec une semaine de marge pour les imports soumis au « oui » du créateur, la régénération de la carte, les fêtes et la limite hebdomadaire.
- **Version « minimum pour un début parfait »** : **lundi 28 décembre 2026**, encore pendant les vacances scolaires. Elle contient le début complet, l'arche, le village à l'étape A, l'interface, le rythme, la cabane et la revue visuelle des zones du début. Le reste du village, le tableau de la station et le menu construction passeraient à la 1re mise à jour. **Attention : cette version contredit DEC-137 point 4** (« grand village présent à la sortie »). Elle demande donc l'accord du créateur.
- **Chemin critique** : plan précis validé → positions (lot 1) → cinématique et nouvel ordre (lot 4) → test PS5 n° 1 → relief-4 et régénération de la carte → grand village (lot 5) → test PS5 n° 2 → menu construction (lot 8) → revue visuelle (lot 12) → version candidate → test PS5 final.
- **Points à trancher avant de coder** : §6. Les plus importants :
  - l'axe se trouve à x = 20 m, pas à x = 0 comme la Grand-Rue ;
  - la ligne du téléski croise la fin de la piste conseillée ;
  - les quartiers dépendent de la courbe B, qui est éteinte ;
  - que veut dire « ×2 » ;
  - une ou deux cabanes à acheter.

---

## 1. État actuel, lu dans le code et la Config

Positions en **mètres du repère local de la vallée** (`Config/ValleyTemplate`, 1 m = 2,5 studs). Regard vers la montagne = +Z ; **+X est à gauche** du joueur qui regarde la montagne. C'est pourquoi le plan HTML dessine l'ancien début avec x inversé.

### 1.1 Où sont les choses aujourd'hui

| Élément | Où (m) | Source | Ce qu'il fait aujourd'hui |
|---|---|---|---|
| Apparition | (8 ; −78) | `ValleyTemplate.Spawn` (DEC-053) | Au 1er lancement, le joueur apparaît à 28 studs (11 m) de la plaque en cours, tourné vers elle (`StartKit.ArrivalSpawnStuds`, `StartKitRules.ArrivalSpawnPoint`). Disque libre de 12 studs (`World.SpawnClearRadius`). |
| Portique « STATION DE STEVE » | (−20 ; −83,6) | `Heritage.Specs.StationSign`, `StartKit.Sign` | Vestige dessiné par le client (`StartKitController`). « Venir 3 » rallume l'enseigne lettre par lettre ; l'escalier enneigé (`StartKit.Steps`) se déneige de « Venir 4 » à « Venir 8 ». Après le Réveil, le portique se retire gratuitement. Ensuite, le panneau d'accueil affiche « Bienvenue dans la station de {nom} ». |
| Plaques « Venir » (10) | toutes sur le panneau d'accueil (−20 ; −90) | `EconomyProgression.Pads` Welcome1 à Welcome10, `spot = "WelcomeSign"` | Chaque plaque achète **une pastille** (effet `Step`) de `Upgrades.WelcomeSign`, qui a **3 lignes de 20** : Ads, Transport, Partners. Dans l'ordre : Ads 1-3, Transport 1, Partners 1, Transport 2-3, Ads 4, Transport 4, Partners 2. Prix à l'écran : 600 / 1 700 / 2 000 / 900 / 1 220 / 1 730 / 2 460 / 2 000 / 4 000 / 7 040 €. Ce sont exactement les 10 niveaux du plan. **Les 60 améliorations de l'arche existent donc déjà** (mêmes clés de sauvegarde). |
| Café | (60 ; −70) | `Heritage.Specs.Buvette` (modèle `Heritage/MET_Heritage_Buvette_Ruin`) | La « vieille buvette d'Émile » **devient le café** (genre `Cafe`) avec la plaque CafeCrepes (2 500 €). C'est la **24e plaque** de la voie Work, vers 9:15. Ensuite viennent CafeCounter (3 500 €) et CafeStove (4 500 €, niveau 2). |
| Buvette (à droite dans le nouveau plan) | — | — | **N'existe pas au début.** Le plus proche : le genre `MulledWineStand` (vin chaud), famille Shop, sur les emplacements Shop_1 à Shop_4. Il n'est proposé qu'après le carnet. |
| Guichet | (20 ; −60) ; tapis (20 ; −56) ; file vers −Z en x = 20 | `ValleyTemplate.Spots.Counter` / `CounterMat`, `CounterService` | Le guichet n'est **pas** un objet de station (aucun identifiant de StationLedger). Léa = plaque HireTickets (3 000 €), **7e plaque, vers 1:57**. Environ 20 décors de l'arbre de compétences (ACC_01 à ACC_14, ACC_SA, ACC_SB…) sont posés autour du guichet, en coordonnées fixes (`Config/SkillVisuals`). |
| Téléski | ligne calculée par `LiftRules.Suggest` dans le couloir « Lift » (x 40 à 100, z ≥ 0) ; gare aval vers (40 ; −1) | `ValleyTemplate.Lines.EmileTBar`, `PadPlaces.TemplateLiftLine` | **« Offert » à 0:09** (OpenTBar, 2e plaque). Les pastilles TBar1 à TBar5 sont mêlées aux « Venir ». La grande réparation TBar7 → TBar8 → TBar6 (3 500 / 5 000 / 7 500 €) déclenche « L'héritage ». **Toute la ligne doit être dans une zone Lift** (`LiftRules.LineInZone`). |
| Piste conseillée | (18 ; 300) → (−40 ; 200) → (−20 ; 100) → **(18 ; 15)** | `ValleyTemplate.GuideSlope` | Plaque OpenSlope « Offert » (1re plaque). |
| Navette / arrêt | aucun arrêt ; entrée des visiteurs (−30 ; −116), sortie (30 ; −116) | `ValleyTemplate.VisitorEntrance/Exit`, allées A1 à A5 | Trois choses différentes :<br>- une seule navette « waouh » (`EarlyMoments.Shuttle`), avec 20 skieurs, au plus tôt à 21 min et après le carnet ;<br>- les navettes de l'arbre (ACC_03 minibus en (−60,5 ; −106,2), ACC_12 bus jaune en (−45,5 ; −103,2)), qui ne passent que si la compétence est achetée. Elles livrent les arrivées « Shuttle » par groupes de 2 au moins, toutes les 120 s au plus (`SignatureRules.Shuttle`) ;<br>- la **gare du village**, qui est un bâtiment à plaque (`Village.Buildings.Station`, (±55 ; −349,8)), avec le petit train (`VillageController`). |
| Location | (−5 ; −45) | emplacement `Rental_A` | 3e plaque (800 €), puis NewSkis et RentalLevel2. |
| Petits décors du début | 10 plaques (sapin, banc, fanions…) | `EconomyProgression.DisabledPads` | **Déjà désactivés** (5e test PS5) : jamais visibles, toujours dans `Pads` (mêmes identifiants). |

### 1.2 Le village en jeu aujourd'hui

**Le grand village de 120 maisons n'existe pas en jeu.** Il n'existe que sur le plan validé (DEC-128) : `docs/reports/plan-village-agrandi-2026-12-10.{md,png}`, positions dans `assets/plans/village_agrandi/plan_village_agrandi.json`, générateur `tools/blender/plan_village_agrandi.py`.

Ce qui est dans la Config et le code (`ValleyTemplate.Village`, `VillageService`, `EconomyVillage`) :
- **48 maisons** :
  - 12 maisons endormies, décor fixe « jamais achetées » ;
  - 6 lotissements de 6 maisons (Lot1 à Lot6, ruelles R1 à z = −172,6 et R2 à z = −282), achetés par plaque.
- **18 entrées de bâtiments à plaques** : porte (Gate, (0 ; −130)), gare (2 sites), 3 boutiques, café du village, secours, fontaine, sapin, kiosque, restaurant, patinoire, 3 chalets (Lodge), auberge, igloo, et « Lights ».
- **Le village s'ouvre au 1 000e client** (`EconomyVillage.UnlockClients`). Au plus 4 plaques visibles, 3 offres ouvertes. **Il est limité à 25 plaques**, parce que l'état tient dans 25 bits de `vg`.
- **Rues** :
  - la **Grand-Rue** (x = 0, 12 m de large, de z = −125 à −375), en neige, **non pavée** (le relief-4 n'est pas fait, `BuildMountain` ne peint que neige et roche) ;
  - la **place ronde** (centre (0 ; −218), rayon 18 m) ;
  - les **ruelles R1 et R2** des lotissements.

  Aucune des rues nouvelles du plan n'existe : Rue Haute, Promenade des Chalets, ruelles du Lac et du Refuge, Rue des Terrasses, allées de la gare, de la voie, des Myrtilles, du train et du Pré, Place Basse.
- **Lampadaires** : **16**, en quinconce le long de la Grand-Rue tous les 12,5 m (`Village.Lamps`). Ils sont achetés en une fois par la plaque « Lights » en (0 ; −145). Le plan en ajoute 65.
- **Quartiers de renommée (5 × 8 maisons, paliers 6 à 10)** :
  - les modèles sont **exportés mais pas importés** (`docs/reports/import-quarter-houses-2026-12-09.md`) ;
  - `QuarterService` existe, mais il est **éteint** : il dépend de la courbe B (`EconomyRenown.Enabled = false`).
- **Lotissements 7 à 10, hôtels H1 à H3, murets, passage à niveau, Place Basse** : rien dans le code. Les murets et le passage à niveau sont à modéliser. Les hôtels réutiliseront `MET_Hotel_1/2/3`.
- Docs du village : `docs/design/VILLAGE.md`, `VILLAGE_V2_ETOILES.md`, `VILLAGE_NIVEAUX.md`, `VILLAGE_EMBELLIR.md`, `BEAUTE_QUI_RAPPORTE.md`, `MODELES_STATION.md` §9 bis, `docs/reports/point-passation-village-v1-2026-12-08.md`, les fiches `docs/reports/import-village-*.md`, et le plan agrandi.

### 1.3 Ce que font aujourd'hui les systèmes du début

| Système | Aujourd'hui | Fichiers |
|---|---|---|
| Plaques | Une plaque « chantier » visible à la fois. **Chaque pastille d'amélioration est une plaque au sol** : 33 plaques Work (Build, Step, LevelUp, Hire, Renfort, Notebook). Le carnet finit le Réveil vers 13:20. | `PadService` (864 lignes), `Utilities/PadRules`, `PadPlaces`, `UI/PadGuide` |
| Fiche d'amélioration | Elle existe déjà : `UI/UpgradePanel` (lignes de pastilles, « Passer au niveau n »). Elle s'ouvre avec l'invite « Améliorer » devant un bâtiment, et le projecteur la montre une fois pour le guichet. | `UpgradeService`, `UI/UpgradePanel`, `UI/StepBar` |
| Cinématique « L'héritage » | Elle se lance **après la grande réparation du téléski** (TBar6, vers 7:54 à 8:50) : maintien R2 de 3 s, lanternes, puis 44 s en 6 plans fixes, cadrés sur le téléski actuel. Le « déjà vu » est sauvegardé avant l'ordre. | `Services/HeritageCinematic`, `Config/HeritageCinematic` (740 lignes), `client/Cinematic/Heritage*`, `HeritageLiftRules.RepairPad = "TBar6"` |
| Tuto (cartes) | Lu comme le **carrousel d'accueil** de 4 cartes, d'environ 20 s, montré une fois après la cinématique (vers 9:15). Il est passable et revoyable. Les notions arrivent aussi par le projecteur (`SpotlightController`). À confirmer : le créateur ne parlait peut-être pas de la carte de la vallée (`UI/MapBook`), voir §6. | `UI/Onboarding`, `SpotlightController` |
| Pas au sol | La Lueur (empreintes bleues, chevron, flèche au bord de l'écran) mène :<br>- à la plaque abordable ;<br>- sinon au guichet, si un client attend depuis 10 s ;<br>- sinon à la prochaine plaque, en empreintes pâles.<br>Les traces de pas « monde vivant » (`FootprintController`) sont un autre système, seulement décoratif. | `UI/PadGuide` (1 473 lignes) |
| Léa | 7e plaque, 3 000 €, **vers 1:57** (DEC-124 : « Léa plus tôt »). | `EconomyProgression.Pads` HireTickets |
| ×2 | Deux ×2 différents :<br>- la **marche ×2 (L1)**, coupée à chaque connexion et annoncée par la carte 4 du carrousel ;<br>- la **Fête ×2 du 1er cadeau**, lancée à l'achat du carnet vers 13:20 (option C, commit `fa77128`). | `MovementService`, `DailyGiftService.OnNotebookBought` |
| Panneau du haut de piste | Le panneau de difficulté et sa bâche (`StartKit.Tarp`), avec un coup d'œil de la caméra à l'achat d'OpenSlope. Le portique de départ des pistes est déjà retiré (DEC-132). | `StartKitController`, `Config/StartKit` |
| Dameuse | Effets réalistes (neige, phares, son, Lina au volant). **Aucune bulle.** | `GroomerFxController` |
| Sons et vibration | Plusieurs sons courts d'achat et d'encaissement (`UI/FeedbackSounds`). La vibration est utilisée par quelques contrôleurs (ski, équipement, réparation). | `UI/Feedback`, `UI/PurchaseJoy` (« +x €/min » qui vole jusqu'à l'argent) |
| Tableau de la station | Il n'existe pas à l'arche. On a « Ma station » (onglets Arbre · Équipe · Station), `StationBoardView` et `StationPanel`. | `UI/StationMenu`, `UI/StationBoardView`, `UI/StationPanel` |
| Menu construction | Plateau Bâtir · Pistes · Décor. Emplacements avec l'objet conseillé en premier. « Décorer pour moi » existe, sous le drapeau StationModels éteint. **Pas d'aimant, pas de packs.** | `GuidedBuildController` (1 877 lignes), `UI/BuildTray`, `UI/SpotPads`, `UI/BuildMenuRules` |
| Interface | Colonne d'icônes toujours entière. Journal des quêtes (`StoryJournal`, `DailyQuestsBook`) et fiche d'amélioration séparés. Répliques de Marcel en carte (`MarcelLine`) et sous-titres (`SubtitleBar`). Compteur de skieurs en bas à gauche. | `UI/RefonteHud` (2 132 lignes), `UI/Notices` |

### 1.4 Cabane dans l'arbre (lot 11)

- Ce n'est **pas** `TreehouseService` qui pose la cabane : c'est **`V1Service`**, bâtiment par étapes (`Config/V1Look.Buildings.Treehouse`, `EconomyAlpha.V1.Treehouse`). Il y a 2 étapes : Treehouse1 (2 000 €) puis Treehouse2 (3 000 €). Condition : l'école est ouverte. Le site est choisi à la 1re plaque.
- `TreehouseService` ne gère que les avantages de la cabane finie :
  - le coffre de rangement des décors ;
  - le chocolat d'Émile, un ×2 de vitesse de 5 min, une fois par jour, si le joueur est à moins de 12 studs du pivot et entre 8 et 34 studs de haut.
- Modèles actuels : `Treehouse/MET_Treehouse_1` (sapins porteurs, plancher à 11 studs, échelle de corde en TrussPart) et `MET_Treehouse_2` (cabane, toit, lanterne, repère d'apparition). Emprise 24 × 46 × 24 studs.
- Sites (`ValleyTemplate.Emplacements`, famille « Altitude », une seule cabane par station) :
  - **Treehouse_A (−182 ; 90)** et **Treehouse_B (−182 ; 150)** : ils sont au-delà de la crête gauche (`Sculpt.CrestLeftInner = −165`), donc de 17 m dans le talus de la crête ;
  - **Treehouse_C (150 ; 120)** : il est au-delà de `CrestRightInnerSlope = 120`, donc de 30 m dans le talus.

  **C'est la cause probable du bug « enfoncé dans la roche »** (lu dans le code, pas vérifié en jeu).

---

## 2. Les lots, dans l'ordre

**Unité** : heures d'agent, c'est-à-dire le temps de session d'un agent sur Opus en effort haut, vérifications comprises (stylua, rojo build, specs, simulateurs). **C'est une estimation, pas une mesure.** Elle est calibrée sur les lots des 10 et 11/12 : un lot Lead moyen (un système, une spec, ses vérifications) prend 3 à 5 h. Le Play du Studio Director n'est pas compté ici (environ 30 min par lot, voir §3).

### Tableau récapitulatif

| Lot | Contenu | Lead | ui-ux | Art | Éco | QA | Narr. | Total |
|---|---|---|---|---|---|---|---|---|
| 0 | Préparation : plan précis, simulation du nouvel ordre, contrats | 4 | 3 | 6 | 6 | 1 | 3 | 23 |
| 1 | Axe droit, nouvelles positions, navette toutes les 45 s | 14 | 1 | 6 | 1 | 4 | — | 26 |
| 2 | Arche : une plaque skieurs, 10 niveaux, 60 améliorations, apparences | 8 | 3 | 14 | 2 | 4 | — | 31 |
| 3 | Plaque = poser l'objet, flèche verte + contour, effets « +N » | 12 | 7 | 1 | 3 | 5 | — | 28 |
| 4 | Café en 2-3 min, cinématique avant 3 min, buvette, tuto et pas au sol | 14 | 3 | 5 | 5 | 5 | 4 | 36 |
| 5 | Grand village par étapes A à E, scène de 2 s, hologramme, relief-4 | 40 | 4 | 30 | 10 | 12 | 1 | 97 |
| 6 | Le village rapporte argent et beauté | 5 | 2 | 0 | 5 | 3 | — | 15 |
| 7 | Tableau de la station (à l'arche) | 7 | 9 | 1 | 2 | 4 | 1 | 24 |
| 8 | Menu construction : places conseillées, aimant, packs | 20 | 8 | 12 | 4 | 6 | — | 50 |
| 9 | Interface : Quêtes + Améliorations, boutons un par un, dialogues, pastille, compteur | 3 | 16 | 1 | 0 | 3 | — | 23 |
| 10 | Rythme : Léa, ×2, navette, dring, vibration, dameuse, panneau, PNJ | 9 | 4 | 5 | 3 | 4 | 2 | 27 |
| 11 | Cabane dans l'arbre (nouveau modèle, 2 clairières) | 9 | 1 | 16 | 1 | 4 | — | 31 |
| 12 | Revue visuelle de toute la zone explorable | 20 | 0 | 22 | 0 | 14 | — | 56 |
| 13 | Intégration, profils existants, version candidate | 12 | 3 | 2 | 2 | 10 | — | 29 |
| | **Total** | **177** | **64** | **121** | **44** | **79** | **11** | **≈ 496** |

Narration = narrative-designer : répliques de Marcel, scénario de la cinématique, bulles, noms. La demande ne listait pas cet agent, mais son travail est nécessaire (documents seulement).

### Lot 0 — Préparation (avant tout code)

**À faire**
- **Art** :
  - plan précis vu de dessus, avec les emprises réelles des modèles, sur le modèle de `plan_village_agrandi.py`. Il doit montrer l'arche, l'abri de la navette, la place (sapin et feu), le café, la buvette, le guichet, la gare du téléski et sa ligne ;
  - planche des 10 apparences de l'arche.
- **Lead** :
  - contrats dans `src/shared/Types` : état de l'arche, morceau de village, entrée du tableau, pack ;
  - tableau des nouvelles positions et des contrôles d'emprise ;
  - liste des positions fixes à déplacer.
- **Économie** :
  - simulation du nouvel ordre : café en 2-3 min, téléski fermé avant la cinématique, Léa à 10-12 min, carnet et ×2 à 12-15 min. Outils : `economy_onboarding_sim.py`, `economy_player_profiles_sim.py`, carte des 6 heures ;
  - calage des étapes A à E du village sur la carte des 6 heures ;
  - ouverture du tableau de la station.
- **Narration** : scénario du nouveau début (Marcel remet le téléski en marche, ordre des répliques M1 à M10).
- **ui-ux** : maquettes de la flèche verte et de la petite fiche, et du panneau Quêtes + Améliorations.

**Dépendances** : réponses aux questions du §6, points 1 à 5.

**Risques** : sans plan précis, le lot 1 risque des chevauchements, comme ceux des tests PS5 2 et 3.

### Lot 1 — Axe droit et nouvelles positions

**À faire**
- **Positions cibles**, d'après les données du plan, x remis dans le sens de la Config :

  | Élément | Position (m) |
  |---|---|
  | Axe | x = 20 |
  | Arrêt de la navette | z = −118, 40 m de large |
  | Apparition | (20 ; −98), face à +Z |
  | Arche | (20 ; −82) |
  | Plaque skieurs | (8,5 ; −79) |
  | Place | cercle de 16 m centré en (20 ; −60) |
  | Sapin | sur l'axe |
  | Feu | (14 ; −66) |
  | Café | (47 ; −60), à gauche |
  | Buvette | (−7 ; −60), à droite |
  | Guichet | (20 ; −38) |
  | Gare aval du téléski | (20 ; −16) |

- **Config à reprendre** :
  - `ValleyTemplate` : Spawn, Spots (Counter, CounterMat, WelcomeSign devient l'arche, nouvelles places Cafe et Buvette, place et feu), VisitorEntrance/Exit (vers l'arrêt), allées A1 à A5 redessinées ;
  - `Heritage.Specs.Buvette` : de (60 ; −70) à (47 ; −60), soit 16 m ;
  - `StartKit` : clé, secrets, oiseau ;
  - `SkillVisuals` : environ 20 décors ACC autour du guichet, à déplacer de 22 m.
- **Téléski** : ligne fixe dans la Config, à la place de `LiftRules.Suggest`. Il faut aussi élargir la zone « Lift » jusqu'à la gare aval sur l'axe.
- **Navette** : affichage seulement. Un véhicule arrive toutes les 45 s à l'arrêt et y dépose les arrivées accumulées : le débit de clients ne change pas, l'accumulateur existe déjà. Le véhicule grandit aux niveaux 4 et 9 de l'arche. On réutilise ClubShuttle, puis TrainShuttle et le car rouge.
- **Contrôles** : `economy_construction_spots_check.py`, `check_village_footprints.py`, `Spots.spec`, `Heritage.spec`, `SkillVisuals.spec`, `StartKit.spec`.
- **Relief** : le front de neige est plat (profil 0 de z −120 à 40, bande plate du village jusqu'à −122,6). **Aucune régénération n'est nécessaire pour l'axe.** Changer la zone Lift modifie pourtant le bloc RELIEF, qui est recopié dans `BuildMountain` :
  - **à vérifier sur le terrain réel**, par un relevé de hauteur dans l'écart entre les couloirs (x 20 à 40) ;
  - **à intégrer au relief-4** du lot 5.
- **Art** : abri de l'arrêt de navette, place (sapin et feu, du kit existant), vérification des emprises.

**Fichiers** : `Config/ValleyTemplate`, `Heritage`, `StartKit`, `SkillVisuals`, `EarlyMoments`, `Utilities/PadPlaces`, `LiftRules`, `Services/CounterService`, `VisitorService`, `client/VisitorController`, `tools/studio/BuildMountain.luau` (bloc RELIEF).

**Dépendances** : lot 0, puis question §6.1 et §6.2.

**Risques**
- **La ligne du téléski croise la fin de la piste conseillée.** Celle-ci arrive en (18 ; 15) avec 16 m de ruban, et la ligne passe vers x 22 à 29 entre z 0 et 40. Il faudra décaler la fin de piste ou biaiser la ligne.
- Les anciens profils gardent leur téléski posé aux anciennes coordonnées (voir lot 13).

### Lot 2 — L'arche, une seule plaque skieurs

**À faire**
- Le genre `WelcomeSign` devient l'arche, posée à sa nouvelle place. Welcome1 est la seule plaque au sol. Welcome2 à Welcome10 restent dans `Pads` (mêmes identifiants, mêmes prix, mêmes gains) mais ne sont plus des plaques : ce sont les 9 prochaines pastilles proposées par la fiche (lot 3).
- La fiche de l'arche = `UpgradePanel` sur les 3 lignes de 20 (60 améliorations), **déjà en Config**.
- Les apparences sont un état client, calculé à partir des pastilles achetées, comme l'enseigne et l'escalier du kit du début aujourd'hui. **Aucune nouvelle clé de sauvegarde.**
- **Art** :
  - l'arche abîmée ;
  - les 10 états : bâche retirée, affiche, lanternes et haut-parleur, panneau « Forfait famille », guirlandes, enseigne lumineuse, drapeaux ;
  - la base est `Landmarks/MET_Landmark_WelcomeArch_A` (existe : 31 × 6 studs, 22 de haut) ;
  - les véhicules des niveaux 4, 7 et 9 existent déjà.

**Fichiers** : `Config/EconomyProgression` (plaques), `PadRules`, `UpgradeService`, nouveau `client/Controllers/ArchController`, `UI/UpgradePanel`, `UI/Strings`.

**Dépendances** : lots 0 et 1. L'import des modèles demande le « oui » du créateur.

**Risques** : l'argent ne doit pas bouger. C'est un système sensible, donc **relu par un 2e agent** (DEC-071 point 5).

### Lot 3 — Plaque = poser l'objet, puis flèche verte et contour

**À faire**
- Il ne reste au sol que les plaques qui **posent** un objet ou embauchent : Build, Hire, Notebook, plus le niveau 1 de l'arche. Les plaques Step et LevelUp deviennent des **suggestions**. Une flèche verte pulse au-dessus de l'objet, avec un contour lumineux (Highlight, coupé en « réduire les mouvements »). Elle ouvre la petite fiche sur la pastille conseillée.
- L'achat passe par le chemin serveur existant de `UpgradeService`. Il n'y a **aucune nouvelle Remote**, si le contrôle de portée et d'ordre y est déjà.
- La Lueur (`PadGuide`) mène à l'objet, plus à une plaque.
- Effets « +N skieurs/min » et « +N beauté », et « +1 » qui saute sur le compteur : extension de `PurchaseJoy`.

**Fichiers** : `PadService`, `PadRules`, `UpgradeService`, `UI/PadGuide`, `UI/PurchaseJoy`, `UI/UpgradePanel`, `SpotlightController`, `NextActionService`.

**Dépendances** : lot 2, plus la maquette ui-ux.

**Risques**
- Le rythme change : la marche vers les plaques disparaît. L'Économie doit refaire la simulation.
- Chemin d'argent : 2e relecture.

### Lot 4 — Café en 2-3 min, cinématique avant 3 min, buvette

**À faire**
- **Nouvel ordre de la voie Work**, avec les mêmes identifiants : piste offerte, arche (Welcome1), café (CafeCrepes) vers 2:00, encaissement au guichet, puis **cinématique avant 3:00**.
- La cinématique **n'est plus liée à TBar6** : un nouveau déclencheur est à choisir avec l'Économie, par exemple le café réparé ou un nombre de clients. C'est elle qui **ouvre le téléski** : OpenTBar est accordé par la cinématique. TBar7, TBar8 et TBar6 deviennent des pastilles de la fiche du téléski.
- **Recadrer les 6 plans** de `Config/HeritageCinematic` sur la nouvelle gare aval, et mettre la scène à jour : Marcel remet le téléski en marche.
- Le carrousel et la Lueur reprennent juste après la cinématique. Les pas ne mènent qu'à ce qui fait avancer.
- Fin de l'accueil (`WelcomeService`) et moments (`EarlyMoments`) : nouvelles conditions.
- **Buvette** : une plaque, à droite. Les skieurs qui redescendent s'y arrêtent (étape du chemin des visiteurs). Proposition : réutiliser `MulledWineStand`, à confirmer par l'Économie.
- **Art** : la buvette, simple, avec les pièces existantes. Le café garde ses modèles (ruine, puis café niveaux 1 et 2).

**Fichiers** : `Config/EconomyProgression`, `HeritageCinematic`, `Services/HeritageCinematic`, `HeritageLiftRules`, `WelcomeService`, `EarlyMomentService`, `PadService`, `VisitorService`, `client/Cinematic/HeritageScene`, `UI/Onboarding`, `UI/Strings`.

**Dépendances** : lots 1 et 3, plus la simulation du lot 0.

**Risques**
- **Avant 3 min, le joueur a environ 2 500 € et le téléski est fermé.** Les skieurs paient au guichet, mais on ne sait pas encore ce qu'ils font sans remontée. À simuler, et à voir en Play.
- La cinématique recadrée est à revoir en Play : le créateur a refusé la v1 pour ses coupes.

### Lot 5 — Le village qui pousse (étapes A à E)

**À faire**
- **Config du grand village** :
  - rues, allées, places, 65 lampadaires, murets ;
  - lotissements 7 à 10 (32 chalets) ;
  - 3 hôtels à 3 niveaux (DEC-128) ;
  - 6 maisons « endormies » qui deviennent achetables. Les 6 du haut sont réveillées au départ.

  On reprend `plan_village_agrandi.json`, et on étend `check_village_footprints.py`.
- **Relief-4**, en une seule régénération :
  - bas de la vallée (300 × 82 m, à −22 m) ;
  - plates-formes des rangées en pente ;
  - matériaux pavés, dalles et béton ;
  - zone Lift du lot 1 ;
  - les 2 clairières de la cabane (lot 11).

  Fichiers : bloc RELIEF de `ValleyTemplate` et `BuildMountain`, puis `check_relief_sync.py`.
- **Arche → morceaux** : chaque pastille de l'arche fait sortir un morceau fixe du plan (étape A : niveaux 1 à 10, …, étape E : niveaux 46 à 60). L'état se déduit des pastilles déjà sauvegardées.
- **Sauvegarde** : nouvelles plaques au-delà des 25 bits de `vg`, 4 bits de plus dans `vl`, niveaux des 3 hôtels. Cela veut dire **schéma versionné et migration**, contrôle du budget de 24 576 octets (`SaveV*.spec`).
- **Scène de 2 s** : la caméra montre le morceau qui sort de la neige, avec poudreuse, son et vibration. En « réduire les mouvements » : pas de caméra, juste un fondu. L'effet « sortie de neige » de `VillageController` existe déjà.
- **Hologramme bleu léger** pour le prochain morceau seulement.
- **Quartiers 6 à 10** : ils sont liés aux paliers de renommée, donc à la courbe B, qui est éteinte (§6.7).
- **Performance** :
  - environ 240 000 triangles pour un plafond de 210 000 (DEC-070), donc versions `_Far` au-delà de 250 studs et rangées de 4 maisons fusionnées ;
  - environ 860 MeshParts de plus pour une limite de 2 000 instances par station.
- **Art** :
  - muret de 32 studs, passage à niveau ;
  - habillage des 3 hôtels ;
  - couleurs des chalets ;
  - rangées fusionnées ;
  - décor de la Place Basse ;
  - régénération des 10 plans de station (`station_plans.py`) ;
  - imports lot par lot.

**Fichiers** : `Config/ValleyTemplate`, `Village`, `EconomyVillage`, `Services/VillageService` (1 670 lignes), `QuarterService`, `PlayerDataService` et la migration, `client/VillageController`, `tools/studio/BuildMountain.luau`, `check_village_footprints.py`, `tests/unit/Village*.spec`, `SaveV*.spec`.

**Dépendances** : lots 2 et 6, plus le prix des lotissements et des hôtels (Économie). **La régénération de la carte se fait dans Studio** : elle est accordée par DEC-128 pour le village. Il faut confirmer qu'elle couvre aussi les clairières et la zone Lift (§6.10).

**Risques**
- C'est le plus gros lot.
- Sauvegarde et argent : 2e relecture obligatoire.
- Mesure PS5 avant l'import (QA).
- Le relief naturel sous z = −422 n'a pas été vérifié (point du plan agrandi).
- La régénération touche les 6 vallées.

### Lot 6 — Le village rapporte argent et beauté

**À faire**
- Valeur de chaque morceau et de chaque bâtiment : recette (`env.village`) et beauté (`BeautyService`).
- « +N beauté » à l'achat (lot 3).
- Simulation : `economy_village_v2_sim.py`, `economy_upgrades_sim.py`.

**Dépendances** : lot 5.

**Risques** : la boucle de l'argent. Aucune boucle vendre/racheter ne doit être rentable.

### Lot 7 — Tableau de la station (à l'arche)

**À faire**
- Le serveur dresse la liste des bâtiments débloqués par plaques et de leurs pastilles abordables. On réutilise `UpgradeService` : **aucun nouvel achat**.
- Règle d'ouverture : une fois, quand au moins 3 améliorations sont possibles sur des bâtiments à plus de 40 m. Un drapeau « déjà vu » est sauvegardé. Marcel le présente en une phrase.
- Vue : réutiliser `StationBoardView` et `UpgradePanel`.

**Dépendances** : lots 2 et 3, plus le calage à 30-45 min (Économie).

**Risques** : faible, la vue existe déjà en partie.

### Lot 8 — Menu construction : places conseillées, aimant, packs

**À faire**
- **Places conseillées** : une place marquée et un bouton « Poser ici ». Le classement « conseillé d'abord » existe déjà dans `BuildMenuRules` et `SpotPads`.
- **Aimant fort** : l'objet colle aux allées et se tourne face au chemin des skieurs. Bouton maintenu pour le décoller. Crans de 45°.
- **Packs** : 5 packs en 2 ou 3 styles. Exemples : feu de camp, terrasse du café, jardin d'hiver, allée illuminée, arrêt décoré.
  - Ils se posent en un seul geste, avec une validation serveur sur toute l'emprise du pack.
  - Ils sont débloqués par l'arche, puis achetés avec l'argent du jeu.
  - Déplacer et annuler sont gratuits.
  - Ils se posent autour de la station et dans les « coins libres » du village (zones à dessiner dans la Config).
  - Nouvelle clé de sauvegarde.
- **Art** : assemblage des packs à partir des kits existants (bancs, bûches, tables, lanternes, sapins, bonhomme de neige, lampadaires, guirlande), avec quelques pièces nouvelles au plus.

**Fichiers** : `GuidedBuildController`, `BuildController`, `ConstructionService`, `UI/BuildTray`, `UI/SpotPads`, `UI/BuildMenuRules`, nouvelle `Config/Packs`, `Types`.

**Dépendances** : lot 5 (coins libres du village), plus les prix des packs (Économie).

**Risques**
- Sécurité de la pose groupée : emprise, portée, rythme d'envoi. Pas de doublon gratuit par déplacer et annuler.
- Argent et sauvegarde : 2e relecture.

### Lot 9 — Interface

**À faire**
- Fusion **Quêtes + Améliorations** en un seul panneau, avec le journal, les quêtes du jour et la liste des améliorations conseillées.
- **Boutons du HUD qui apparaissent un par un**, quand ils servent.
- **Dialogues en bas qui défilent seuls** (`SubtitleBar`, `MarcelLine`).
- **Pastille** 1 à 9, puis « 9+ ».
- **Compteur de visiteurs plus gros**.

**Fichiers** : `UI/RefonteHud`, `UI/StoryJournal`, `UI/DailyQuestsBook`, `UI/UpgradePanel`, `UI/SubtitleBar`, `UI/MarcelLine`, `UI/Notices`, `UI/Strings` (propriétaire ui-ux). Côté Lead : les attributs de déblocage des boutons.

**Dépendances** : lot 3.

**Risques** : collisions avec les fenêtres existantes (Ma station, carnet). Il faut une capture Play à chaque écran.

### Lot 10 — Rythme

**À faire**
- **Léa à 10-12 min** : sa place dans l'ordre des plaques (lot 4), puis simulation.
- **×2 vers 12-15 min** : si c'est la Fête ×2 du carnet, elle est déjà codée, il suffit que le carnet tombe dans cette fenêtre. Sinon, la carte de la marche ×2 (§6.3).
- **Navette toutes les 45 s** : voir lot 1.
- **Un seul son « dring »** de caisse, tiré de la bibliothèque sous licence de Roblox (skill `roblox-audio`).
- **Encaissement animé et vibration** (manette PS5, réglage respecté).
- **Bulles drôles de la dameuse** : client seulement, textes de la Narration.
- **Panneau du haut de piste retiré** : bâche et coup d'œil coupés par un drapeau, rien de supprimé.
- **PNJ plus riches avec le temps** : variété des figurants selon le niveau de la station (DEC-117), avec les modèles P9 existants.

**Fichiers** : `UI/FeedbackSounds`, `UI/Feedback`, `CounterService`, `GroomerFxController`, `StartKitController`, `Config/StartKit`, `VisitorController`, `Config/Characters`.

**Dépendances** : lot 4.

**Risques** : faibles. Le son est à écouter en Play.

### Lot 11 — Cabane dans l'arbre (demande du créateur, 11/12, 04:30)

**À faire**
- **Art** :
  - nouveau modèle : un arbre entier, un escalier en spirale autour du tronc, un chalet en haut ;
  - 2 étapes, pour garder les 2 plaques et leurs prix ;
  - version `_Far` ;
  - collisions simples pour les marches : une rampe invisible si les marches dépassent la hauteur que l'avatar R15 monte seul ;
  - décor de la clairière : couronne de sapins, rochers, sol.
- **Lead** :
  - **2 nouveaux sites**, Treehouse_D (coin de forêt retravaillé) et Treehouse_E (de l'autre côté de la vallée), sur du terrain plat mesuré. Les clairières sont modelées dans le relief-4 (lot 5), avec le sol peint ;
  - chemin d'accès à pied (sentier au sol) ;
  - collisions et sortie des avatars ;
  - nouveaux seuils du chocolat (`V1Look.Cabin` : hauteur du chalet) ;
  - repère d'apparition ;
  - les profils qui ont déjà une cabane sur A, B ou C sont reposés sur le site le plus proche.
- **L'ancien modèle et les sites A, B, C sont désactivés, pas supprimés** : les identifiants de site sont sauvegardés.

**Fichiers** : `Config/ValleyTemplate` (Emplacements), `V1Look`, `Services/V1Service`, `TreehouseService`, `BuildMountain` (clairières), `tests/unit/Spots.spec`, `V1*.spec`.

**Dépendances** : la régénération du relief-4 (lot 5). Sans elle, il faut choisir des sites sur du terrain déjà plat, au bord de la forêt.

**Risques**
- La caméra dans l'escalier en spirale : test PS5.
- Si les deux cabanes s'achètent, il faut des prix de l'Économie et un bit de sauvegarde de plus (§6.5).

| Agent | Heures |
|---|---|
| Art | 16 (modèle 10, clairières 4, import et fiche 2) |
| Lead | 9 |
| QA | 4 (montée de l'escalier sur PS5, collisions, chocolat) |
| Économie | 1 (ou 3 si la 2e cabane s'achète) |
| ui-ux | 1 |

### Lot 12 — Revue visuelle de toute la zone explorable (demande du créateur, 11/12, 04:31)

**Méthode**
1. **Grille** : cases de 150 studs. Une vallée fait environ 1 000 × 2 700 studs, du bas du village au replat du grand chalet : environ **126 cases par vallée**.
   - Les cases **atteignables à pied** passent d'abord. On les calcule par relevé de hauteur : pente du sol en dessous d'un seuil et liaison avec l'apparition.
   - La vallée 1 est revue en entier.
   - Les vallées 2 à 6 partagent le gabarit (DEC-011). On n'y revoit que ce qui diffère : hauteur du replat, vallées 4 à 6 tournées de 180°, crêtes entre vallées, portails du tunnel, bords de la carte.
   - Soit environ **290 cases**.
2. **Analyse automatique d'abord**, par un script Studio en mode Edit **en lecture seule** :
   - objets enfoncés : base du modèle sous le terrain de plus de 1 stud ;
   - objets flottants : écart de plus de 1 stud sous la base ;
   - trous : relevé de hauteur qui rate le terrain dans les limites ;
   - cases vides : aucun objet ni décor ;
   - limites de la carte visibles : bord à moins de N studs d'un point atteignable.

   Sortie : un fichier de défauts par case.
3. **Captures** : pour chaque case, la caméra à hauteur d'avatar dans 4 directions, plus une vue haute sur les cases signalées. Soit environ **1 500 images**.
   - Elles sont enregistrées sur disque par un petit outil Python de capture d'écran, synchronisé avec le script qui déplace la caméra. Les images ne passent pas une à une dans le contexte d'un agent, pour le coût.
   - Elles sont regroupées en planches de 4 vues par case.
4. **Liste des défauts par zone** (QA) : objets enfoncés ou flottants, trous, zones vides, textures étirées, limites visibles.
5. **Un petit coin soigné par zone**, environ 25 par vallée, posés **une fois dans le gabarit commun** : banc, panneau, cairn (le modèle existe), lanterne, petit décor de forêt. Posés par la Config (à la manière de `SkillVisuals`), pas à la main dans le place.

| Agent | Heures | Détail |
|---|---|---|
| Lead | 20 | grille et analyse 8, captures et planches 6, Config des coins et corrections de positions 6 |
| Art | 22 | 25 coins à partir des kits 12, corrections de modèles et de textures 10 |
| QA | 14 | tri par zone 10, 2e passage avant la version candidate 4 |

**Dépendances** : **après le nouveau début et le relief-4**, puisque le début et le village changent la carte. Un 2e passage automatique (3 h) se fait avant la version candidate.

**Accord nécessaire** : déplacer la caméra par un script dans le place ouvert compte comme une exécution de Luau dans Studio par MCP. Le créateur doit le permettre (`.claude/rules/safety-and-permissions.md`). L'analyse ne modifie rien.

**Risques** : un défaut de relief peut demander une 2e régénération. On l'évite en corrigeant par décor ou par une position quand c'est possible.

### Lot 13 — Intégration et version candidate

**À faire**
- **Profils existants** : téléski et café posés aux anciennes coordonnées, plaques Welcome déjà achetées, cabane sur un site désactivé. Il faut une migration (vérifiée par spec) ou une remise à zéro des profils de test (§6.8).
- Relecture complète par le QA : sauvegarde, argent, Remotes, performance PS5 à 6 joueurs, 2 joueurs dans la même vallée.
- Mise à jour de `docs/TechnicalArchitecture.md`.
- Correctifs.

---

## 3. Calendrier

### Hypothèses

- Au plus **4 agents en parallèle**, plus l'Art permanent (DEC-071, DEC-088).
- Le Lead peut avoir **2 instances** sur des systèmes séparés, sans fichier commun (règle « un propriétaire par fichier »). Cela fait environ 14 h de Lead par jour.
- L'Art fait environ 10 h par jour.
- **1 Play par lot**, par le Studio Director (environ 30 min, captures). **Un test PS5 du créateur à chaque jalon.**
- Les imports de modèles attendent le « oui » du créateur pour chaque lot (DEC-025).
- **La limite hebdomadaire** (remise à zéro le vendredi à 2 h) est le premier risque : si elle est atteinte, on perd 1 à 2 jours par semaine (marge prévue dans la date réaliste).

### Sortie complète

| Jours | Lead A | Lead B | 3e et 4e agents | Art (permanent) | Fin de période |
|---|---|---|---|---|---|
| ven 11/12 – sam 12/12 | Lot 0 : contrats, positions | — | Éco (simulation), Narration (scénario), ui-ux (maquettes) | plan précis, planche de l'arche | **Validation du plan précis par le créateur** (§6) |
| dim 13/12 – lun 14/12 | Lot 1 (axe, positions, téléski, navette) | Lot 3 (plaque = objet, flèche) | ui-ux (flèche, fiche), QA | arche : modèle abîmé + 10 états | Play lots 1 et 3 |
| mar 15/12 – mer 16/12 | Lot 4 (café, cinématique, buvette) | Lot 2 (arche) | Narration, Éco (simulation), QA (2e relecture argent) | import de l'arche (« oui »), buvette, abri | Play lots 2 et 4 |
| jeu 17/12 | Intégration du début | Lot 10, 1re moitié (dring, vibration, panneau, Léa) | QA (début complet), ui-ux | conception du relief-4 et des clairières (avec le Lead) | Play des 15 premières minutes |
| **ven 18/12** | — | — | — | — | **Jalon 1 : test PS5 n° 1 du créateur (le nouveau début)** |
| ven 18/12 – sam 19/12 | Relief-4 (bloc RELIEF, BuildMountain, synchro) | Lot 5 : arche → morceaux, scène, hologramme | Éco (prix des lotissements, hôtels, village), QA | murets, passage à niveau, modèle de la cabane | **Régénération de la carte dans Studio (sam 19/12)** |
| dim 20/12 – mer 23/12 | Lot 5 : Config du grand village, lots 7 à 10, hôtels, sauvegarde | Lots 6 et 7 (argent et beauté, tableau), puis lot 11 (cabane) | ui-ux (tableau), QA (sauvegarde, 2e relecture), Éco | hôtels, chalets, rangées, imports (« oui ») | Play village et cabane |
| **jeu 24/12** | Correctifs | — | QA : mesure PS5 du village (triangles, instances) | — | **Jalon 2 : test PS5 n° 2 (24/12 ou 26/12, selon le créateur)** |
| sam 26/12 – mer 30/12 | Lot 8 (menu construction, packs) | Lot 10, 2e moitié (PNJ, dameuse) et lot 9 côté Lead | ui-ux (lot 9 interface), Éco (packs), QA | packs (2-3 styles), bulles, PNJ | Play lots 8, 9, 10 |
| **jeu 31/12** | — | — | — | — | **Jalon 3 : test PS5 n° 3 (première heure complète)** |
| ven 1/1 – mar 5/1 | Lot 12 : script, analyse, captures | Corrections de positions | QA (liste des défauts par zone) | coins soignés, corrections | 2e passage automatique |
| mer 6/1 – ven 8/1 | Lot 13 : profils, correctifs | Correctifs | QA (version candidate complète) | dernières corrections | **Jalon 4 : test PS5 final (ven 8/1)** |
| **sam 9/1** | | | | | **Sortie visée (sans imprévu)** |
| sam 9/1 – ven 15/1 | marge : fêtes, limite hebdomadaire, imports, 2e régénération éventuelle | | | | **Sortie réaliste : samedi 16 janvier 2027** |

### Version « minimum pour un début parfait »

**Contenu**
- lots 0 à 4 (le début complet, l'arche et ses 60 améliorations) ;
- lot 10 (rythme) ;
- lot 9 (interface) ;
- **étape A seulement** du village, sans relief-4 : Grand-Rue jusqu'à la Grande Place, Rue Haute, lampadaires du haut, 6 maisons réveillées, posés sur le village actuel ;
- lot 6 pour l'étape A ;
- lot 11 avec des sites pris sur du terrain déjà plat (sans clairière modelée) ;
- lot 12 limité aux zones atteignables du début et du village ;
- lot 13.

**Passent à la 1re mise à jour**
- étapes B à E ;
- lotissements 7 à 10 ;
- 3 hôtels ;
- quartiers ;
- relief-4 ;
- clairières modelées de la cabane ;
- tableau de la station (il ne s'ouvre que vers 30-45 min) ;
- menu construction (places conseillées, aimant, packs) ;
- PNJ plus riches.

**Calendrier** : début jouable le 17/12, jalon 1 le 18/12, étape A et interface du 19 au 22/12, revue visuelle des zones du début les 22 et 23/12, version candidate du 24 au 26/12 avec un test PS5 le 26/12.

**Sortie minimum : lundi 28 décembre 2026.**

**Demande l'accord du créateur** : DEC-137 point 4 veut le grand village à la sortie.

### Chemin critique (version complète)

1. Plan précis validé (§6 points 1 et 2).
2. Lot 1 (positions, ligne du téléski).
3. Lot 4 (nouvel ordre, cinématique recadrée).
4. Jalon 1.
5. **Relief-4 et régénération de la carte** : manuelle, dans Studio, 6 vallées.
6. Lot 5 (sauvegarde, morceaux, mesure PS5).
7. Jalon 2.
8. Lot 8 (les packs ont besoin des coins libres du village).
9. Lot 12 (après la dernière modification de carte).
10. Version candidate et jalon 4.

En parallèle, hors chemin critique mais en tension : **l'Art** (arche avant le 16/12, modèles du village avant le 22/12) et **les « oui » d'import** du créateur pendant les fêtes.

---

## 4. Ce qu'on réutilise

| Existant | Pour quoi |
|---|---|
| `Upgrades.WelcomeSign` (3 lignes de 20, prix et effets) et Welcome1 à Welcome10 | les 60 améliorations et les 10 niveaux de l'arche, **sans toucher à l'économie ni à la sauvegarde** |
| `Landmarks/MET_Landmark_WelcomeArch_A` | base de l'arche magnifique |
| `UI/UpgradePanel`, `UI/StepBar`, `UpgradeService` | petite fiche ouverte par la flèche, fiche de l'arche, tableau de la station |
| `UI/PurchaseJoy` (« +x €/min » qui vole) | effets « +N skieurs/min », « +N beauté », « +1 » |
| `UI/PadGuide` (la Lueur), `SpotlightController` | pas au sol vers ce qui fait avancer, flèche et projecteur |
| Cinématique « L'héritage » (6 plans, musique, poses de Marcel, « déjà vu ») | même cinématique, recadrée et avancée |
| Café (ruine, puis café niveaux 1 et 2), location, guichet niveau 1, gares du téléski (apparence 1) | mêmes objets, à leurs nouvelles places |
| Véhicules ClubShuttle, TrainShuttle, car rouge, autocar bleu ; accumulateur des arrivées « Shuttle » | navette toutes les 45 s qui grandit avec l'arche |
| `VillageService`, effet « sortie de neige » de `VillageController`, plan et JSON du village agrandi, maisons de quartier exportées, hôtel de la station (3 niveaux) | croissance du village, scène de 2 s, lotissements 7 à 10, 3 hôtels |
| `BeautyService`, « beauté qui rapporte » | le village rapporte de la beauté ; récompense du bon placement |
| `StationBoardView`, `StationMenu` | tableau de la station |
| `BuildMenuRules` (emplacement conseillé), `SpotPads`, `GuidedBuildController`, kits de décor | places conseillées, packs |
| `DailyGiftService` (Fête ×2 au carnet, option C) | le ×2 de 12-15 min, si c'est bien lui |
| `Config/Features`, `DisabledPads`, `FeatureGate` | tout ce qui se désactive (§5) |
| Modèle `cairn`, kits forêt et village | coins soignés de la revue visuelle |

## 5. Ce qui se désactive sans être supprimé

Règle de DEC-137 point 9 : on désactive et on garde. Chaque ligne se rallume par la Config.

| Élément | Comment on le coupe | Ce qui reste |
|---|---|---|
| Plaques Welcome2 à Welcome10 **au sol** | elles ne sont plus des plaques (lot 2) | mêmes identifiants, prix et gains, achetés par la fiche |
| Panneau d'accueil (−20 ; −90), modèle `welcome_sign_look1`, texte « Bienvenue dans la station de {nom} » | place remplacée par l'arche ; panneau caché | modèle, texte, code de `CounterService` |
| Portique « STATION DE STEVE », enseigne lettre par lettre, escalier enneigé (`StartKit.Sign`, `Steps`) | drapeau (les apparences passent à l'arche) | modèles, `StartKitRules`, specs |
| Plaques TBar1 à TBar8 au sol, lien « grande réparation → cinématique » (`HeritageLiftRules.RepairPad`) | pastilles proposées par la fiche ; nouveau déclencheur | identifiants, prix, maintien R2 réutilisable |
| OpenTBar « Offert » à 0:09 | téléski ouvert par la cinématique | identifiant (sauvegardé) |
| Apparition (8 ; −78), apparition d'arrivée près de la plaque, places PadWork / PadSmall | nouvelles valeurs, anciennes gardées dans un tableau « anciennes places » pour les specs et outils | — |
| Allées A1 à A5, entrée et sortie des visiteurs | nouvelles allées | anciennes valeurs commentées |
| Panneau du haut de piste (bâche, coup d'œil caméra) | drapeau | modèles, minutage, spec |
| 10 petits décors du début | **déjà coupés** (`DisabledPads`) | inchangé |
| Plaque « Lights » (16 lampadaires) et porte du village (Gate, à 48 m de l'arche) | à trancher (§6.6) : redondantes avec l'arche | modèles et plaques |
| Cabane : modèles `MET_Treehouse_1/2`, sites Treehouse_A, B, C | drapeau dans `V1Look` ; sites marqués désactivés | identifiants de site (sauvegardés), modèles |
| Carrousel à 9:15 | déplacé après la cinématique | même module |
| Ancien ordre de la voie Work | nouvel ordre | `economy_onboarding_sim.py` garde l'ancien cas pour comparer |

## 6. Points à trancher (avant le lot 0 ou pendant)

Contradictions et écarts repérés en lisant. Rien n'a été corrigé.

1. **Axe à x = 20 m, pas à x = 0.** Le plan HTML place le nouvel axe sur l'ancien guichet (x = 20), alors que la Grand-Rue est à x = 0. L'arrêt de navette, large de 40 m (x de 0 à 40), fait le lien.
   - *Conseil : garder x = 20.* Le guichet, la file et les décors ACC ne bougent qu'en z. À x = 0, le téléski tomberait dans la zone des pistes.
   - À montrer sur le plan précis.
2. **Ligne du téléski** :
   - la gare aval sur l'axe (20 ; −16) est hors de la zone Lift : il faut élargir la zone, donc toucher le bloc RELIEF ;
   - la ligne croise la fin de la piste conseillée (18 ; 15).
   - *Conseil : ligne en biais vers le couloir actuel, et fin de piste décalée d'environ 10 m vers −X.*
3. **« ×2 vers 12-15 min »** : est-ce la Fête ×2 du carnet (déjà codée) ou la marche ×2 (L1) ? *Lecture retenue : la Fête ×2.*
4. **« Tuto carte »** : lu comme le carrousel de cartes d'accueil. Si c'était la carte de la vallée (`MapBook`), il faut 2 h de plus pour ui-ux.
5. **Cabane** : « on en pose deux ». Faut-il **deux cabanes à acheter** (une 2e plaque, prix de l'Économie, un bit de sauvegarde) ou **une cabane avec deux emplacements au choix** ? *Conseil : 2 emplacements au choix au lancement, la 2e cabane à la 1re mise à jour.*
6. **Porte du village (Gate) et plaque « Lights »** : l'arche fait pousser les lampadaires, et la porte du village est à 48 m de l'arche. Les garder ? *Conseil : désactiver la plaque Lights (les lampadaires passent à l'arche) et garder la porte comme entrée du village.*
7. **Quartiers 6 à 10** : ils dépendent des paliers de renommée, donc de la **courbe B, éteinte** (la question 1 de la carte des 6 heures est encore sans réponse). Il faut soit allumer la courbe B, soit les ouvrir autrement (par exemple aux niveaux 46 à 60 de l'arche ou au nombre de clients). La décision revient à l'Économie avec le créateur.
8. **Profils existants**, dont ceux des tests PS5 du créateur : migration (environ 6 h, comptées au lot 13) ou remise à zéro ? Toute écriture dans le store de production demande son accord.
9. **Version minimum** : elle contredit DEC-137 point 4 (grand village à la sortie). Elle n'est possible qu'avec son accord.
10. **Régénération de la carte** : DEC-128 l'accorde pour le village. Il faut confirmer qu'elle couvre aussi la zone Lift du téléski et les clairières de la cabane, pour faire **une seule** régénération.
11. **Pavés** : DEC-128 point 1 dit « Grand-Rue et places pavées dès le début, sans plaque ». DEC-137 (étape A) fait pousser la Grande Place pavée avec l'arche. DEC-137 est plus récent, mais c'est à confirmer.
12. **Revue visuelle** : autoriser le script en mode Edit qui déplace la caméra dans le place ouvert (lot 12).
13. Déjà notés dans DEC-137, à trancher plus tard : la location de skis (proposée à gauche du guichet), le sapin au milieu de l'axe, la dameuse.

Pour mémoire, deux décisions plus anciennes sont remplacées par DEC-137, qui est plus récent : le téléski « Offert » à 0:09 (DEC-108, DEC-110) et Léa vers 2 min (DEC-124).
