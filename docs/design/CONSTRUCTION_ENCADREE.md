# Construction encadrée : des emplacements au choix (DEC-048, tâche B6)

Propriétaire : game-economy-designer · Relecteurs : lead-luau-developer (contrats, gabarit), ui-ux (menu), art-blender-artist (repères au sol) · Dernière mise à jour : 2026-12-07 · Statut : **retenue par le Studio Director (DEC-051, 2026-12-07)** ; points du §8 tranchés (vestige du télésiège à x ≈ −125, une seule ligne par remontée jusqu'à l'alpha, plan K3, pas de café neuf) ; reporté dans le GDD v1.5 ; **grand chalet du sommet avancé avant l'alpha** (DEC-057, spec validée DEC-059, mis à jour le 2026-12-07)
Cadre : DEC-048 (emplacements au choix ; pistes en tracé libre par points de contrôle ; petit décor libre dans une zone ; « tout au maximum simplifié et extrêmement intuitif »), DEC-040 à DEC-047, DEC-049 (carnet de Steve, plan K3), DEC-050 (plaques carrées), D1, D2, D6, D11, DEC-011 (même relief pour les 6 vallées), DEC-018, DEC-020.
Contrôle : `py -I -X utf8 tools/validation/economy_construction_spots_check.py` (**exécuté le 2026-12-07 : 53 contrôles, puis 57 une fois les emplacements lus dans la Config, tous passent**). Aucun prix ne change : `economy_progression_check.py` relancé, **39 puis 44 contrôles, tous passent** (§5.4) ; petits endroits : `economy_small_spots_sim.py`, **6 contrôles** (§5.5).

> **2026-12-09, DEC-098** : remplacée en partie par `MODELES_STATION.md` (v0.1, en conception, à valider par le créateur) : modèles de station au lieu d'un emplacement par bâtiment, décor sur emplacements typés au lieu du décor libre, « changer de modèle » au lieu de « déplacer » et « démolir ». Les emplacements et les contrôles de ce document restent la base des modèles.

## 0. En bref
- Les **bâtiments et les chalets** se construisent sur des **emplacements prédéfinis** : 2 à 4 par famille, le joueur en choisit un. Aucune grille, aucune rotation, aucune position envoyée par le client.
- Les **remontées** suivent des **lignes prédéfinies**. Le téléski et le télésiège de Steve ont une seule ligne (vestiges, réparés sur place). Les remontées neuves de l'après-alpha auront 2 ou 3 lignes chacune.
- Les **pistes** gardent un tracé libre : **3 tracés proposés** (3 pressions), et « Modifier » pour déplacer leurs virages au stick.
- Le **petit décor** se pose librement sur le front de neige, sauf sur les emplacements et les allées des skieurs.
- **Déplacer est gratuit et démolir rembourse** : aucun choix n'est définitif, aucun emplacement ne rapporte plus qu'un autre (le choix est esthétique). Vallée 1 : **432 stations différentes** dès le carnet, **15 552** avec l'alpha. Toutes sont harmonieuses : c'est vérifié par le script pour toutes les combinaisons.

## 1. La règle pour le joueur (5 lignes)
1. **Triangle** ouvre « Construire » : 3 onglets (**Bâtir · Pistes · Décor**), ce qui est conseillé en premier.
2. **Bâtir** : Croix sur un bâtiment, ses 2 à 4 emplacements libres s'allument dans la vallée (1, 2, 3…) ; **croix ← →** pour choisir, **Croix** pour construire.
3. En marchant, une **plaque au sol** marque un emplacement libre : **Carré** dessus, puis **Croix**, et c'est construit.
4. **Pistes** : 3 tracés proposés, Croix pour en tracer un ; **Carré** pour déplacer ses virages au stick.
5. **Décor** : il se pose où tu veux sur la neige du bas, sauf sur les emplacements et les chemins bleus. Rien n'est définitif : déplacer est gratuit, démolir rembourse.

## 2. Moments de déblocage
| Moment (parcours conseillé, étude v4) | Ce qui s'ouvre | Ce que le joueur voit |
|---|---|---|
| 0:00 à 12:41, **Réveil** | **Boutons au sol seulement** (43 plaques, `Config/EconomyProgression.Pads`). Chaque objet acheté se pose à sa **place par défaut** : piste de Steve (tracé conseillé), téléski (ligne de Steve), location sur `Rental_A`, buvette (vestige), garage sur `Groomer_A`, décors aux places `Fir1`… du gabarit. | Plaques d'achat, empreintes de la Lueur. **Aucun menu, aucun contour, aucune plaque d'emplacement** : une seule chose à comprendre à la fois. |
| **12:41, carnet de Steve** (bouton gratuit `Notebook`) | Menu **Construire** (Triangle). **Bâtir** : petits commerces (4 emplacements), piste de luge (2), et « Déplacer » pour la location (3) et le garage (3). **Pistes** : nouvelle piste (selon sa condition actuelle), retracer. **Décor** : le kit, et les petits plus du Réveil pas encore achetés, au même prix (ARBRE §3.3). | Cinématique K3 (DEC-049) : les contours des emplacements se tracent au sol, par familles ; ils restent visibles 60 s. Les **plaques d'emplacement** apparaissent sur les emplacements libres où l'on peut construire. Icône « [Triangle] Construire » avec la pastille « Nouveau ». |
| ≈ 14:01, 14:14, 14:36, 15:54 | Point photo (60 €), casiers à skis (40 €), piste de luge des enfants (80 €), stand de vin chaud (300 €) : **premiers usages du menu**. La 1re mission après le carnet guide le premier (« Installe le point photo »). | La Lueur mène à l'icône Construire, puis le menu s'ouvre sur la carte conseillée. |
| Chapitres 2 et 3 (DEC-049) | Télésiège de Steve : réparé **sur sa ligne** (sections, panneau du vestige). Pas de choix (vestige). | Panneau de sous-améliorations du vestige (Carré devant). |
| Après la réparation du télésiège de Steve (≈ 26 min), **avant l'alpha** (DEC-057, DEC-059) | **Grand chalet du sommet** : le portillon de la gare du haut s'ouvre sur le sentier ; 2 emplacements (`Summit_A`, `Summit_B`), **révélés seulement à la découverte du site secret** (≈ 34 min pour le joueur central). **Aucun prérequis** (ni cabane, ni refuge). Construit en 11 étapes, chacune achetée sur sa propre plaque au chantier (DEC-060). Détail : `GRAND_CHALET.md` v1.1. | Rien ne signale le chalet avant la découverte (D9). À la pierre de Steve : cinématique de 8 s, puis 2 plaques « Fondations · 3 000 € ». |
| Alpha (lots à venir) | École de ski (2 emplacements), hôtel (2), bar d'altitude (3), cabane dans les arbres (3), chacun à **son** déblocage (conditions de la spec alpha, à recaler avec la refonte). | Contours de la famille pendant 3 s, puis toast « Nouveaux emplacements : école de ski ». Une carte « Bientôt » annonce le suivant. |
| Après l'alpha | Refuge de Steve (vestige, chapitre 8 : place fixe) ; village (DEC-043 : même système, gabarit propre ; DEC-057 le développe juste après le grand chalet, sa place par rapport à l'alpha sera fixée avec sa spec) ; remontées neuves (2 ou 3 lignes chacune). Le grand chalet du sommet n'est plus ici : il est avancé (ligne au-dessus). | — |

**Ce qui reste à place fixe (une seule place, jamais déplaçable)** : le guichet et son 2e comptoir, le panneau d'accueil (entrée de la vallée), la buvette de Steve (vestige réparé sur place), le téléski de Steve (ligne posée par le bouton `OpenTBar`), le télésiège de Steve, la gare historique, le refuge de Steve. Deux raisons : l'histoire (on répare les vestiges là où Steve les a laissés) et le guidage (le guichet, cœur des 12 premières minutes, est toujours au même endroit). C'est cohérent avec la cinématique du carnet (« aucun emplacement du télésiège de Steve », DEC-049). Je recommande aussi de **ne pas proposer de « café neuf »** à la place de la buvette (question 4 de `CINEMATIQUE_OUVERTURE_V2.md` §7) : le prochain restaurant est le bar d'altitude, qui a 3 emplacements.

## 3. Vallée 1 : emplacements, allées et schéma
Repère local du gabarit (`Config/ValleyTemplate`) : **X en travers, Z vers le haut de la vallée**, positions en **mètres** (comme `ValleyTemplate.Spots`), studs = mètres × 2,5 (`World.StudsPerMeter`). Tailles des emplacements en **studs** (comme les emprises de `Config/Buildings`). Orientation en cran de 15° (comme `rot`) : seuls **0, 6, 12, 18** sont utilisés (façade vers −Z, −X, +Z, +X ; convention de `Heritage.ClosedSign` : −90° = façade vers +X ; à vérifier par le Lead sur un modèle). Front de neige (zone Building) : x de −150 à 150 m, z de −112 à −3 m.

### 3.1 Objets fixes, réserves et allées (contraintes de dessin)
Un emplacement ne touche jamais :
| Réserve | Rectangle (x min ; z min) → (x max ; z max), m |
|---|---|
| Guichet (2 comptoirs + tapis) | (12 ; −62) → (28 ; −54) |
| File du guichet (12 visibles) | (16 ; −78) → (24 ; −62) |
| Panneau d'accueil | (−25 ; −93) → (−15 ; −87) |
| Vieille buvette + terrasse | (53 ; −78) → (67 ; −64) |
| Spawn (disque de 8 m) | (−8 ; −108) → (8 ; −92) |
| Clôture de Steve (vestige dégageable : on la garde) | (−67 ; −21,5) → (−53 ; −18,5) |
| Pied des pistes (arrivées, file du téléski) | (0 ; −18) → (60 ; −3) |
| Gare aval du télésiège (couloir gauche, recommandé §3.4) | (−135 ; −15) → (−115 ; −3) |
| Vestiges hors zone (gare historique, panneau « Station fermée », vieux télésiège : x = 112 dans la Config actuelle, **x ≈ −125 décidé par DEC-051**, à reporter par le Lead ; 3 vieux panneaux) | positions de `Config/Heritage` |
| Décors posés par les boutons (`Fir1`, `Bench1`, `Lantern1`, `Bunting1`, `Sled1`, `FlagPole1`, `Deckchair1`) | 1,5 m autour de leur place |

**Allées des skieurs** (6 m de large, ni emplacement ni décor : le flux des skieurs reste lisible) :
| Allée | Du point → au point (m) |
|---|---|
| A1 entrée → file du guichet | (−30 ; −112) → (20 ; −78) |
| A2 guichet → téléski (contourne le comptoir par la droite) | (30 ; −58) → (42 ; −3) |
| A3 arrivée des pistes → buvette | (18 ; −3) → (55 ; −64) |
| A4 buvette → sortie | (60 ; −78) → (30 ; −112) |
| A5 pied des pistes → télésiège | (0 ; −12) → (−125 ; −12) |

### 3.2 Familles
| Famille | Ce qui y va (genres à créer en gras) | Plafond | Emplacements | Déblocage | Taille max (studs) |
|---|---|---|---|---|---|
| Location | `Rental`, niveaux 1 à 3 (niv. 3 = grand chalet, DEC-036) | 1 | 3 | Réveil (A), carnet (déplacer) | 32 × 26 |
| Garage de la dameuse | `Groomer` (+ `GroomerMachine` dedans) | 1 | 3 | Réveil (A), carnet (déplacer) | 24 × 32 |
| Petit commerce | **`PhotoSpot`** point photo, **`SkiLockers`** casiers à skis, **`MulledWineStand`** stand de vin chaud | 3 | 4 | carnet | 16 × 16 |
| Piste de luge des enfants | **`KidsSledRun`** (avec sa butte de neige) | 1 | 2 | carnet | 20 × 60 |
| École de ski | **`SkiSchool`** (+ jardin des neiges) | 1 | 2 | alpha | 48 × 40 |
| Hôtel | **`Hotel`** | 1 | 2 | alpha | 64 × 44 |
| Bar d'altitude | **`AltitudeBar`** | 1 | 3 | alpha (provisoire) | 32 × 24 |
| Cabane dans les arbres (D9) | **`Treehouse`** | 1 | 3 | alpha (provisoire) | 24 × 24 |
| Grand chalet du sommet (D9) | **`SummitChalet`** | 1 | 2 | avant l'alpha, après le télésiège de Steve (DEC-057, DEC-059 ; secret) | 64 × 48 |

Règle de nombre : **2 à 4 emplacements, et toujours au moins (plafond + 1)**. Le dernier objet d'une famille garde donc 2 choix, et une famille n'est jamais « pleine » au point de bloquer. La taille max couvre **tous les niveaux** de l'objet : une amélioration ne déborde jamais.

### 3.3 Liste des emplacements (identifiants stables)
| Emplacement | Famille | x ; z (m) | x ; z (studs) | Cran | Façade vers | Taille max (studs) | Taille (m) | Remarque |
|---|---|---|---|---|---|---|---|---|
| `Rental_A` | Location | −5 ; −45 | −12,5 ; −112,5 | 0 | −Z (bas) | 32 × 26 | 12,8 × 10,4 | place du bouton `RentalCabin` (Réveil) |
| `Rental_B` | Location | −30 ; −68 | −75 ; −170 | 18 | +X (la place) | 32 × 26 | 12,8 × 10,4 | côté entrée |
| `Rental_C` | Location | 90 ; −50 | 225 ; −125 | 6 | −X (la place) | 32 × 26 | 12,8 × 10,4 | côté téléski |
| `Groomer_A` | Garage | −40 ; −40 | −100 ; −100 | 12 | +Z (pistes) | 24 × 32 | 9,6 × 12,8 | place du bouton `Garage` ; **porte vers les pistes : cran 12 au lieu de 0** |
| `Groomer_B` | Garage | −85 ; −30 | −212,5 ; −75 | 12 | +Z (pistes) | 24 × 32 | 9,6 × 12,8 | près de la clôture de Steve |
| `Groomer_C` | Garage | 125 ; −30 | 312,5 ; −75 | 12 | +Z (pistes) | 24 × 32 | 9,6 × 12,8 | côté droit |
| `Shop_1` | Petit commerce | 0 ; −25 | 0 ; −62,5 | 0 | −Z (la place) | 16 × 16 | 6,4 × 6,4 | au bas des pistes |
| `Shop_2` | Petit commerce | 72 ; −30 | 180 ; −75 | 6 | −X (la place) | 16 × 16 | 6,4 × 6,4 | derrière la buvette |
| `Shop_3` | Petit commerce | 25 ; −95 | 62,5 ; −237,5 | 12 | +Z (la place) | 16 × 16 | 6,4 × 6,4 | près de l'entrée |
| `Shop_4` | Petit commerce | −25 ; −45 | −62,5 ; −112,5 | 18 | +X (la place) | 16 × 16 | 6,4 × 6,4 | à côté de `Rental_A` |
| `Sled_A` | Luge des enfants | −105 ; −50 | −262,5 ; −125 | 0 | −Z (bas de la piste de luge) | 20 × 60 | 8,0 × 24,0 | plaine de gauche |
| `Sled_B` | Luge des enfants | 140 ; −60 | 350 ; −150 | 0 | −Z | 20 × 60 | 8,0 × 24,0 | plaine de droite |
| `School_A` | École de ski | −75 ; −75 | −187,5 ; −187,5 | 18 | +X (la place) | 48 × 40 | 19,2 × 16,0 | alpha |
| `School_B` | École de ski | 100 ; −85 | 250 ; −212,5 | 6 | −X (la place) | 48 × 40 | 19,2 × 16,0 | alpha |
| `Hotel_A` | Hôtel | −100 ; −100 | −250 ; −250 | 0 | −Z (la route) | 64 × 44 | 25,6 × 17,6 | alpha, près de la gare historique |
| `Hotel_B` | Hôtel | 125 ; −98 | 312,5 ; −245 | 0 | −Z (la route) | 64 × 44 | 25,6 × 17,6 | alpha |
| `AltBar_A` | Bar d'altitude | −164 ; 345 | −410 ; 862,5 | 18 | +X (pistes) | 32 × 24 | 12,8 × 9,6 | alpha, **terrasse à modeler**, à 40-70 m de la gare amont du télésiège |
| `AltBar_B` | Bar d'altitude | −164 ; 310 | −410 ; 775 | 18 | +X (pistes) | 32 × 24 | 12,8 × 9,6 | idem |
| `AltBar_C` | Bar d'altitude | −164 ; 275 | −410 ; 687,5 | 18 | +X (pistes) | 32 × 24 | 12,8 × 9,6 | idem |
| `Treehouse_A` | Cabane dans les arbres | −182 ; 90 | −455 ; 225 | 18 | +X (vallée) | 24 × 24 | 9,6 × 9,6 | alpha, crête gauche, dans la forêt, **terrasse** |
| `Treehouse_B` | Cabane dans les arbres | −182 ; 150 | −455 ; 375 | 18 | +X (vallée) | 24 × 24 | 9,6 × 9,6 | idem |
| `Treehouse_C` | Cabane dans les arbres | 150 ; 120 | 375 ; 300 | 6 | −X (vallée) | 24 × 24 | 9,6 × 9,6 | crête droite, **terrasse** |
| `Summit_A` | Grand chalet | −60 ; 520 | −150 ; 1 300 | 0 | −Z (toute la vallée) | 64 × 48 | 25,6 × 19,2 | avant l'alpha (DEC-057), **hors gabarit** (au-dessus du mur du cirque), secret |
| `Summit_B` | Grand chalet | 60 ; 520 | 150 ; 1 300 | 0 | −Z | 64 × 48 | 25,6 × 19,2 | idem |

Les emplacements du front de neige sont **définitifs pour le prototype** (contrôlés). Ceux d'altitude et du sommet sont **provisoires** : ils dépendent de la ligne du télésiège (§3.4) et des terrasses à modeler (D2 : terrain fixe fait main ; bloc RELIEF de `ValleyTemplate`, recopié dans `BuildMountain`). Chaque emplacement porte aussi deux points que le Lead fixera avec la géométrie : la **plaque** (au milieu du bord côté façade, sur l'allée) et la **sortie** (3 m devant la façade, où un avatar présent est déplacé, §5.2).

### 3.4 Remontées : lignes prédéfinies
| Ligne | Gare aval (m) | Gare amont (m) | Statut |
|---|---|---|---|
| `EmileTBar` | ≈ (45 ; 12) | ≈ (45 ; 300) | Fixe. C'est le téléski conseillé (`LiftRules.Suggest` sur le tracé conseillé), posé par le bouton `OpenTBar` ; valeurs exactes calculées par le code. |
| `EmileChair` | **(−125 ; 10) recommandé** | **(−125 ; 330) recommandé** | Fixe, vestige réparé (chapitres 2 et 3, DEC-049). Longueur ≈ 325 m (150 à 400 m). À valider par `LiftRules`. |
| Remontées neuves (après l'alpha) | 2 ou 3 lignes chacune dans les couloirs de remontée | — | Définies avec leur contenu ; même menu que les bâtiments (choisir une ligne surlignée). |

**Tranché par DEC-051 : vestige déplacé à x ≈ −125** (report dans `Config/Heritage` par le Lead). Analyse d'origine : le vestige du vieux télésiège est à **x = 112** (`Config/Heritage.OldChairlift`, bord droit, hors couloir). Le 2e couloir de remontée du gabarit est **à gauche** (x de −150 à −100, `ValleyTemplate.Zones`), et le GDD §11.4 E5 dit « télésiège de l'alpha, 2e couloir ». À x = 112, aucune 3e piste ne peut partir de la gare amont : le couloir des pistes (x ≤ 20) est à plus de 90 m, et la liaison est de 30 m au plus. Ma recommandation : **déplacer le vestige dans le couloir gauche (x ≈ −125)**. Ce couloir est déjà plat, dans la zone des pistes et loin du téléski. Le plan 3 de l'ouverture (panneau « Station fermée », puis câble du télésiège, puis buvette) passe alors sous le câble dans le bon ordre, de gauche à droite. Décision : Studio Director, avec la narration et l'Art (**prise : DEC-051**).

### 3.5 Schémas vus de dessus
**Vue d'ensemble de la vallée 1** (le massif en haut ; non à l'échelle ; `,` couloir des pistes, `:` 2e couloir (télésiège), `|` couloir du téléski, `T` gares du télésiège recommandé, `t` gares du téléski, `x` vestige actuel du vieux télésiège, `1`→`4` tracé conseillé de la piste de Steve) :
```
  x = -200          -150       -100                20  40          100  120            200
 z~520  ######### [Summit_A] ################ [Summit_B] ##############   sommet (avant l'alpha, DEC-057 ; secret)
 z 440  ################## mur du cirque ######################################
 z 345   [AltBar_A]   |T:::|,,,,,,,,,,,,,,,,,,,|   |||||||||
 z 310   [AltBar_B]   |::::|,,,,,,,,,,,,,,,,,,1|   |t||||||||   (gare amont du téléski ~ z 300)
 z 275   [AltBar_C]   |::::|,,,,,,,,,,,,,,,,,,,|   |||||||||
 z 200                |::::|,,,,,,,,2,,,,,,,,,,|   |||||||||    x
 z 150 [Treehouse_B]  |::::|,,,,,,,,,,,,,,,,,,,|   |||||||||    x    [Treehouse_C] (z 120)
 z 100                |::::|,,,,,,,,,,,3,,,,,,,|   |||||||||    x
 z  90 [Treehouse_A]  |::::|,,,,,,,,,,,,,,,,,,,|   |||||||||
 z  10                |T:::|,,,,,,,,,,,,,,,,,,4|   |t||||||||
 z -3   +------------------------------------------------------------------+
        |              FRONT DE NEIGE : détail ci-dessous                   |
 z-112  +------------------------------------------------------------------+
                         entrée (-30)  |  sortie (30)  des visiteurs
```

**Front de neige** (sortie du script de dessin ; 1 caractère = 4 m en x et 6 m en z ; minuscules = taille max de l'emplacement, majuscules = identifiant : `RA` = `Rental_A`, `GB` = `Groomer_B`, `S1` = `Shop_1`, `LA` = `Sled_A`, `EA` = `School_A`, `HA` = `Hotel_A` ; `C` guichet, `q` file, `B` buvette, `W` panneau d'accueil, `@` Spawn, `^` pied des pistes et gare aval du télésiège, `~` clôture de Steve, `.` allées) :
```
z=-3   +---------------------------------------------------------------------------+
       |    ^^^^^                            ^^^^^^^^^^^^^^^^                      |
       |    ^^^^^............................^^^^^^^^^^^^^^^^                      |
       |                      ~~~                                                  |
       |               gg                   S1      ....                    gg     |
       |               GB                            ..       S2           GCg     |
       |               gg         ggg                 ..                    gg     |
       |          ll              GAg ss   rrr       ....                          |
       |          LA                  S4   RAr       .  ..         RC          lll |
       |          ll                            CCCCC.   ..        rr          lll |
       |          ll                            CCCCC.    ..                   LBl |
       |                 eeee        RB          qqq       BBB                 lll |
       |                 eeee        rr          qqq       BBB                 lll |
       |                 EAee                    qqq       BBB      eeeee          |
       |                 eeee                  ...        ..        eEBee          |
       |                               WWW   ...         ..         eeeee hhhhhh   |
       |         hhhhhhh                  .@@@@@  S3s  ...                hHBhhh   |
       |         hhHAhhh                ...@@@@@      ..                  hhhhhh   |
       |         hhhhhhh              ...  @@@@@     ..                            |
       |                              .              .                             |
z=-112 +---------------------------------------------------------------------------+
       x=-150                           x=0                             x=150
```
(Dessiné depuis les valeurs du script ; la clôture `~` est ajoutée à la main, car elle est plus fine qu'une case. La table §3.3 et le script font foi.)

### 3.6 Trois configurations d'exemple (toutes contrôlées)
| Configuration | Location | Garage | Petits commerces (photo / casiers / vin chaud) | Luge | Alpha (école / hôtel / cabane) | L'idée |
|---|---|---|---|---|---|---|
| **« Le village serré »** | `Rental_A` | `Groomer_A` | `Shop_3` / `Shop_1` / `Shop_4` | `Sled_A` | `School_A` / `Hotel_A` / `Treehouse_A` | Location et commerces à 50 m au plus du guichet, garage à 63 m. |
| **« La rue de la buvette »** | `Rental_C` | `Groomer_C` | `Shop_2` / `Shop_1` / `Shop_3` | `Sled_B` | `School_B` / `Hotel_B` / `Treehouse_C` | La station s'étire vers le téléski, côté droit. |
| **« Côté gare de Steve »** | `Rental_B` | `Groomer_B` | `Shop_4` / `Shop_3` / `Shop_1` | `Sled_A` | `School_A` / `Hotel_A` / `Treehouse_B` | Le côté patrimoine : l'hôtel près de la gare historique. |

**Pourquoi c'est toujours harmonieux** (vérifié par le script pour **toutes** les combinaisons, pas seulement ces trois) :
- deux emplacements ne se touchent jamais (au moins 4,2 m entre deux bords) ;
- chaque façade regarde la place du guichet, la route ou les pistes ;
- les allées restent libres ;
- tout le front de neige est à 130 m au plus du guichet ;
- 79 % du front de neige reste décorable ;
- chaque emplacement de la location garde au moins **2 134 m²** décorables qui comptent pour sa beauté (lieu le plus proche à moins de 30 m, GDD §10.3).

Configurations comptées : 3 (location) × 3 (garage) × 24 (3 commerces sur 4 emplacements) × 2 (luge) = **432** dès le carnet ; × 2 × 2 × 3 × 3 = **15 552** avec l'alpha.

### 3.7 Vallées 2 à 6, puis le village
- **Gabarit commun** : les 6 vallées ont le même relief (DEC-011) et sont posées côte à côte avec la même orientation (pavage en X de 400 m). Les emplacements sont donc définis **une seule fois**, dans le repère local de `Config/ValleyTemplate`, et valent tels quels pour les 6 vallées, avec les mêmes identifiants. La variété vient des choix : sur un serveur de 6 joueurs, chaque vallée a sa propre configuration (D1 : chacun voit chez son voisin une autre station, sans que rien ne l'exige).
- **Si un jour une vallée reçoit un relief propre**, elle garde les **mêmes familles et les mêmes identifiants** (`Rental_A`… : les sauvegardes restent valables). Seules les positions changent, et le script de contrôle est relancé pour cette vallée.
- **Village (DEC-043)** : même système (familles, 2 à 4 emplacements, allées, décor libre hors emplacements), avec son propre gabarit de 400 × 250 m. À spécifier avec la conception du village.

## 4. Flux à la manette (PS5 d'abord)
### 4.1 Le menu : 3 onglets, 2 écrans au plus
- **Écran 1, le plateau** (bas de l'écran, la vallée reste visible) : onglets **L1 / R1** Bâtir · Pistes · Décor ; cartes **croix ← →** (4 visibles au plus, la liste boucle) ; **Croix** = prendre ; **Rond** ou Triangle = fermer. Il s'ouvre **sur l'onglet et la carte conseillés** (la mission en cours, sinon l'achat abordable le plus utile). Ce qui n'est pas encore débloqué tient en **une seule carte « Bientôt »** (prochain déblocage et sa condition), pas une rangée de cadenas. Un objet déjà construit (plafond atteint) a une carte « Construit · Déplacer (gratuit) ».
- **Écran 2, choisir la place** : la caméra monte en vue plongeante (la caméra de construction actuelle, 55°) et cadre les emplacements **libres** de la famille. Ils s'allument (contour de la Lueur) et sont **numérotés 1, 2, 3… par distance au guichet**. Le **n° 1 est présélectionné**, avec l'objet fantôme dedans et ses effets en pictogrammes (« + skieurs », « +12 Beauté (Location) »). **Croix ← →** = emplacement suivant (la caméra glisse, la liste boucle), **Croix** = construire, **Rond** = retour au plateau.
- **Pas d'écran 3**, pas de confirmation : rien n'est définitif (déplacer gratuit, démolir remboursé), donc Croix construit tout de suite.
- **Plus court que le menu jugé « trop chargé »** par le créateur (tycoon de parc testé le 2026-12-07, principes seulement) : 3 onglets au lieu d'une dizaine de catégories, 4 cartes visibles, ni grille, ni rotation, ni outils à choisir. Améliorer, couleurs et démolir se font **sur l'objet**, dans le monde (§4.6).

### 4.2 Nombre de pressions
| Action | Pressions | Détail |
|---|---|---|
| Construire l'objet conseillé sur l'emplacement conseillé | **3** | Triangle · Croix (carte) · Croix (construire) |
| N'importe quel objet sur n'importe quel emplacement libre | **8 au plus** | Triangle · L1/R1 ×1 (3 onglets qui bouclent) · ←→ ×2 au plus · Croix · ←→ ×2 au plus (4 emplacements qui bouclent) · Croix |
| Depuis le monde, sur une **plaque d'emplacement** | **2** (3 avec un autre objet) | Carré (fenêtre « Construire ici » : seulement les objets de cette famille, le conseillé en premier) · Croix |
| Déplacer un bâtiment | **4 à 6** | Triangle · ←→ jusqu'à la carte « Déplacer » · Croix · ←→ · Croix. L'emplacement actuel est marqué « Ici », non sélectionnable. |
| Tracer une piste proposée | **3** (4 si l'onglet n'est pas déjà Pistes) | Triangle · Croix (« Nouvelle piste ») · Croix (le tracé conseillé est présélectionné) |
| Modifier un virage puis tracer | **≈ 7** | … · Carré (Modifier) · ←→ (virage) · stick · Croix |
| Poser un décor | **4**, puis **1** par décor | Triangle · L1 (Décor) · Croix (carte) · Croix (poser, on reste en pose) |

### 4.3 Plaques d'emplacement (le pont avec les 12 premières minutes)
Pendant le Réveil, le joueur a appris qu'une plaque au sol, c'est un achat. Après le carnet, **les emplacements libres ont la même plaque** (§6.1). Il marche dessus et appuie sur Carré : c'est le même geste. La plaque ne s'affiche que si un objet de sa famille peut y être construit maintenant : famille débloquée et plafond pas atteint. Par exemple, une fois les 3 commerces construits, le 4e emplacement n'a plus de plaque, et les emplacements libres de la location non plus (la location se déplace par le menu). Au carnet, il y a **6 plaques** (4 commerces, 2 luges). États : ceux des plaques d'achat (verrouillé, trop cher avec l'anneau qui se remplit d'or, disponible en vert). La plaque s'enfonce dans la neige quand on construit.

### 4.4 Pistes : tracé libre par points de contrôle, en quelques appuis
- **Nouvelle piste** : le **départ est calé d'office sur la gare amont** de la remontée conseillée (L1 / R1 pour changer de remontée quand il y en a deux), **l'arrivée sur la gare aval**. Le jeu propose **3 tracés** en rubans fantômes, calculés par la règle pure partagée (`SlopeRules.AutoRoute`, variantes) : **Court**, **Conseillé**, **Long**. Chacun affiche sa vraie couleur (pente moyenne), sa longueur et son prix. Pas de promesse de couleur : sur ce relief (pente moyenne ≈ 17 %), une rouge est impossible, une verte demande un long détour.
- **Modifier** (Carré) : le ruban montre ses **virages numérotés** (1 à 3 au départ, 5 au plus : 7 points avec le départ et l'arrivée, sous `Economy.Slope.MaxPoints` = 10). **←→** = choisir un virage, **stick gauche** = le déplacer (aimanté au couloir, la piste se redessine en direct avec sa couleur, sa longueur et son prix), **R1** = ajouter un virage au milieu du plus long tronçon, **L1** = retirer le virage choisi, **Croix** = tracer, **Rond** = revenir aux 3 propositions.
- **Jamais d'impasse** : un virage hors du couloir est ramené dedans, un tronçon qui remonte est lissé (comportement actuel du mode simple), avec une ligne d'explication (« Virage ramené dans le couloir »). Piste trop chère : on affiche la plus longue piste abordable et on rappelle que démolir rembourse (GDD §5).
- **Retracer** : carte « Piste 1 · bleue · Retracer ». Le tracé actuel apparaît en plus des 3 propositions, avec le prix en différence (« +3,20 € », « −5,00 € ») : c'est démolir + tracer en une fois.

### 4.5 Petit décor libre
- Zone : le front de neige **hors des emplacements (libres ou pris, + 1 m) et des allées**. Pendant la pose, la zone permise est surlignée en bleu pâle, les allées en pointillés.
- Le décor suit le réticule (devant l'avatar, caméra normale), **pas de 1 m**, **L1 / R1 = 45°** (plus de rotation fine ni continue). **Croix** = poser, **on reste en pose** pour enchaîner ; **←→** = décor suivant sans revenir au plateau ; **Rond** = plateau. Refus : fantôme rouge + une ligne (« Sur une allée », « Sur un emplacement »).
- Carte conseillée : la famille de beauté qui manque au lieu le plus proche (végétation, mobilier, éclairage, GDD §10.3).

### 4.6 Sur l'objet, dans le monde (hors du menu)
- **Améliorer** et **Couleurs** (gratuit) : Carré devant le bâtiment, panneau de sous-améliorations (REFONTE_UI §8) ; « Couleurs » y devient une ligne.
- **Démolir** : Carré maintenu 1 s sur l'objet (GDD §7), confirmation par le remboursement affiché ; l'emplacement redevient libre.

### 4.7 Clavier-souris et tactile (D6)
Clavier : B ouvre, clic sur une carte, clic sur un contour ou son numéro, clic = construire, Échap = retour ; E sur une plaque. Tactile : bouton marteau, appui sur une carte, appui sur un contour, gros bouton « Construire » ; bouton contextuel « Construire ici » sur une plaque. Mêmes règles, mêmes écrans.

### 4.8 Anti-frustration
- Aucun mauvais choix : les emplacements d'une famille sont équivalents en argent (§5.4), déplacer est gratuit, démolir rembourse 100 % du prix payé (E4-03).
- Jamais bloqué : chaque famille a au moins (plafond + 1) emplacements ; aucun décor ne peut occuper un emplacement ; un avatar sur l'emplacement est déplacé, jamais une cause de refus (§5.2).
- Jamais perdu : le menu s'ouvre sur le conseillé ; la Lueur reste disponible pour les missions ; une seule ligne de texte.

## 5. Contrats, validation serveur, migration, économie
### 5.1 Contrats (à écrire par le Lead, `src/shared/Types` d'abord)
- **Config/ValleyTemplate** : `Emplacements : { [id]: EmplacementSpec }` avec `EmplacementSpec = { id, family, x, z (m), rot (cran 0/6/12/18), size: Vector2 (studs), plaque: Vector2 (m), exit: Vector2 (m) }` ; `EmplacementFamilies : { [family]: { accepts: { BuildingKind } } }` ; `Alleys : { { a: Vector2, b: Vector2 } }` et `AlleyHalfWidth = 3` (m) ; `Lines` (`EmileTBar` = conseillé calculé, `EmileChair` = gares). `Spots` garde les places fixes (guichet, plaques du Réveil, décors du Réveil) ; `RentalCabin` et `Garage` sont remplacés par `Rental_A` et `Groomer_A` (cran 12).
- **Config/Buildings** : champ `placement : "Spot" | "Decor" | "Fixed"` ; genres neufs `PhotoSpot`, `SkiLockers`, `MulledWineStand`, `KidsSledRun` (petits commerces et luge), puis ceux de l'alpha.
- **Types/Station.BuildingRecord** : `spot: string?` (schéma +1). Pour un genre `Spot`, **l'emplacement fait foi** : `x`, `z`, `rot` sont recalculés depuis le gabarit à chaque chargement (le gabarit peut être retouché sans migration) ; `fineRot` est ignoré.
- **Remotes** (le client n'envoie plus ni position, ni rotation, ni prix pour un bâtiment) :
  - `BuildAtSpot(kind: string, spotId: string)` : débit proposé 3 / s ;
  - `BuildMove(id: number, spotId: string)` : débit proposé 2 / s ;
  - `BuildPlace(kind, x, z, rot)` : **réservé aux décors** (`placement = "Decor"`), `rot` multiple de 3 (45°) ;
  - `SlopePlace(points)` inchangée (les 3 propositions sont calculées côté client par la règle pure partagée, le serveur revalide tout) ;
  - `LiftPlace` libre : retirée du client (MET_Debug seulement) ; les lignes sont posées par les services (bouton, vestige).
- **Nouveaux refus** (`ActionResult.error`) : `SpotInvalid` (emplacement inconnu ou d'une autre famille), `SpotTaken`. Réutilisés : `Phase`, `Locked`, `Cap`, `Funds`, `Maintenance`.
- **PadService** : `spot = "RentalCabin"` devient `Rental_A`, `spot = "Garage"` devient `Groomer_A` (`Config/EconomyProgression.Pads`, noms seulement). Les plaques d'emplacement réutilisent `PadRules` (mêmes états).
- **Petits endroits** : les lignes `Opens` de `Upgrades.SmallSpots` (luge, photo, casiers, vin chaud) deviennent la **construction** des 4 genres, aux mêmes prix et avec les mêmes effets (source unique `EconomyProgression.SmallSpots`, lignes `Opens` neutralisées puis retirées : §5.5). La ligne `Common` reste une ligne de sous-améliorations, une seule pour la station, disponible dès qu'un petit endroit existe.

### 5.2 Validation serveur (dans un pas synchrone, comme aujourd'hui)
`BuildAtSpot(kind, spotId)` :
1. Types (Guard) : `kind` dans la liste fermée des genres, `spotId` chaîne de 16 caractères au plus, de forme `Famille_X`.
2. Profil chargé, pas de quarantaine (`Maintenance`), vallée occupée par le joueur.
3. Phase `FreeBuild` (après le carnet), sinon `Phase`.
4. `placement == "Spot"`, emplacement connu et dont la famille accepte `kind`, sinon `SpotInvalid`.
5. Déblocage (`requiresOpen`, `unlockStars`, conditions de l'histoire), sinon `Locked` ; plafond, sinon `Cap`.
6. Emplacement libre (aucun objet vivant avec ce `spot`), sinon `SpotTaken`.
7. `StationLedger.InsertThenPay` : objet inscrit (`spot`, `x`, `z`, `rot` **tirés du gabarit**) **avant** le débit, retiré si le débit échoue (E3-02 inchangé).
8. Avatars dans l'emprise : déplacés au point `exit` de l'emplacement, vérifié à la conception, avec une bouffée de neige. **Plus de refus `OnAvatar`** : un autre joueur ne peut pas bloquer un emplacement en restant dessus (D1).
9. Modèle, `MarkDirty`, `BuildingsChanged` (beauté recalculée).

**Contrôles qui disparaissent pour les bâtiments** (garantis une fois pour toutes par les tests du gabarit, §7 critère 14) : zone, chevauchement, sol sous l'emprise (`TooSteep`), Spawn, portée depuis le personnage (`TooFar`), rotation fine. La validation est plus courte, et une triche de position devient impossible : la requête ne contient plus de position.

`BuildMove(id, spotId)` : mêmes étapes 1 à 4 et 6 (le bâtiment est à ce joueur, de genre `Spot`, la cible est d'une famille qui l'accepte et différente de l'emplacement actuel). Mise à jour de `spot`, `x`, `z`, `rot` **sans aucun mouvement d'argent** (niveau, `paid`, `gifted`, couleurs gardés), avatars déplacés, modèle reconstruit, `BuildingsChanged`. Attente de 1 s par objet entre deux déplacements (en plus du débit réseau).

### 5.3 Sauvegarde et migration (schéma +1, au chargement, avant la reconstruction)
1. **Bâtiments de genre `Spot` sans `spot`**, par `id` croissant : rattachés à l'**emplacement libre compatible le plus proche** de leur ancien (x, z) ; `x`, `z`, `rot` réécrits depuis le gabarit ; niveau, prix payé, `gifted` et couleurs gardés ; `fineRot` retiré.
2. **Café** : toujours la buvette de Steve (place fixe). Si le vestige était encore en ruine alors qu'un café était posé ailleurs (ancienne pose libre), le café passe à la place de la buvette et le vestige est marqué réparé (`HeritageService`).
3. **Aucun emplacement libre** (impossible par construction : au moins plafond + 1 emplacements) : l'objet est retiré et son prix payé remboursé (0 € s'il était offert, cadeau rendu), anomalie `spotMigrationRefund`, message au joueur.
4. **Décors** : gardés à leur place, sauf s'ils sont sur un emplacement ou une allée. Dans ce cas, ils sont remboursés de leur prix payé (un décor offert rend son cadeau, `giftsPending` + 1 ; un repère offert garde son droit de pose), avec l'anomalie `decorMigrationRefund` et le message « Steve a rangé 3 décorations (remboursées) ».
5. **Pistes et remontées : inchangées**. Un téléski posé librement avant la refonte reste où il est jusqu'à sa démolition : le déplacer de force pourrait délier la piste et fermer la station. Une fois démoli, il ne se repose que sur une ligne.
6. **Emplacement inconnu au chargement** (identifiant retiré du gabarit) : même règle que le point 1.
7. **Idempotente** : recharger deux fois ne change plus rien. Aujourd'hui, seuls les profils de test `_DEV` sont concernés (aucune sauvegarde publique).

### 5.4 Économie : rien ne change
| Point | Valeur | Justification |
|---|---|---|
| Prix des constructions | **inchangés** : location 8 € (bouton) puis niveaux, garage 50 €, dameuse 50 €, point photo 60 €, casiers 40 €, luge 80 €, vin chaud 300 € ; alpha : prix de sa spec | Aucune raison chiffrée d'y toucher : les emplacements ne changent ni les flux ni les recettes. |
| Prix d'un emplacement | **0 €**, pas de supplément | Un supplément ferait d'un emplacement un « meilleur » choix ou une punition. |
| Déplacer | **0 €**, aucune XP | Pas d'argent créé ni perdu ; l'XP de construction suit la règle du record (déplacer ne recrée rien). |
| Effet de l'emplacement | **aucun sur l'argent** | Les temps de marche des visiteurs sont fixes (`VisitorRules`) et les débits sont des taux : aucun emplacement ne domine (skill d'équilibrage, « stratégies dominantes »). Seule la beauté dépend des décors autour, et chaque emplacement de la location garde au moins 2 134 m² décorables pour elle (contrôle 8). |
| XP des 4 petits endroits | **inchangée** | `skilltree_xp_sim.py` (parcours v4) les compte déjà comme « nouvel objet » (`build` à 14:01, 14:14, 14:36, 15:54). |
| Temps du menu | ≈ 4 à 5 s par construction (3 pressions + caméra) | L'étude compte 4 s par achat. Après le carnet, les achats attendent l'argent (épargne) : la timeline ne bouge pas. |

**Simulations exécutées le 2026-12-07** :
- `py -I -X utf8 tools/validation/economy_progression_check.py` : « TOUS LES CONTRÔLES PASSENT (39) », inchangé, aucun prix modifié.
- `py -I -X utf8 tools/validation/economy_construction_spots_check.py` : « TOUS LES CONTRÔLES PASSENT (53) ». Plus petit écart entre deux emplacements : 4,2 m (`School_B` / `Hotel_B`). Surface décorable : 25 931 m² sur 32 700 m² (79 %). Beauté de la location : 2 411 / 2 425 / 2 134 m² (A / B / C). 432 configurations dès le carnet, 15 552 avec l'alpha.
- **Après le report dans la Config (2026-12-07, demande du Lead)** : le script lit maintenant `ValleyTemplate.Emplacements`, `EmplacementFamilies`, `Alleys`, `Lines.EmileChair`, les vestiges de `Heritage` (vieux télésiège à x = −125) et les boutons « Build » de `EconomyProgression.Pads` (avec `PadService.SPOT_ALIAS`) : **57 contrôles, tous passent**. Surface décorable 25 959 m² (emprises des vestiges lues dans la Config au lieu des rectangles recopiés).

### 5.5 Petits endroits : construction, effets en jeu, remboursement (2026-12-07)
Constat du Lead après B6 : les 4 genres se construisent, mais (1) les lignes `Opens` de `Upgrades.SmallSpots` les vendaient aussi en pastilles (double achat possible dès qu'un objet serait relié à cette cible), (2) ils n'avaient pas de plafond de remboursement, (3) ils ne rapportaient rien (`VisitorRules` ne les connaît pas).

**Source unique : `Config/EconomyProgression.SmallSpots`** (valeurs de l'étude §4.4, **inchangées**) :

| Genre | Famille | Prix | Part de base | Recette par achat | € par client encaissé | Rentable en (24 / 31 clients/min) |
|---|---|---|---|---|---|---|
| `KidsSledRun` luge des enfants | Sled | 80 € | 30 % | 1,00 € | 0,300 € | 11,1 / 8,6 min |
| `PhotoSpot` point photo | Shop | 60 € | 20 % | 2,00 € | 0,400 € | 6,2 / 4,8 min |
| `SkiLockers` casiers à skis | Shop | 40 € | 50 % | 0,50 € | 0,250 € | 6,7 / 5,2 min |
| `MulledWineStand` vin chaud | Shop | 300 € | 25 % | 4,00 € | 1,000 € | 12,5 / 9,7 min |

`SmallSpotShareMax = 100` (part maximale atteignable : 50 + 30 + 12 = 92 points pour les casiers). `Economy.RefundCeilings` : `PhotoSpot` 6 000, `SkiLockers` 4 000, `KidsSledRun` 8 000, `MulledWineStand` 30 000 centimes (et `Chair` 120 000, signalé manquant dans `EconomyRules`).

**Règles :**
1. **Construction** : prix = `SmallSpots[kind].Cost`, un seul niveau, 1 par vallée. Démolir rembourse le prix payé (100 %, borné par le plafond). Les pastilles `Common` ne font **pas** partie du prix payé de l'objet : jamais remboursées.
2. **Anciennes lignes `Opens`** (`Sled`, `Photo`, `Lockers`, `MulledWine`) : **neutralisées** (`minLevel = 99`, refus `Locked`), gardées seulement comme miroir de prix tant que `Config/Buildings` les lit ; ensuite **retirées**. Il ne reste que la ligne `Common`.
3. **Ligne `Common`** (70 € × 1,4ⁿ, 10 pastilles, +3 points à **chaque** petit endroit construit) : **une seule progression pour la station**, achetable depuis le panneau de n'importe quel petit endroit dès qu'il en existe un. Elle ne doit pas être comptée par objet : sinon 4 petits endroits donneraient 4 × l'effet.
4. **Effet en jeu, au guichet** : à chaque client **encaissé** (par le joueur ou un employé, client simulé ou agrégé), chaque petit endroit construit ajoute `part / 100` à un accumulateur propre à son genre ; dès que l'accumulateur atteint 1, le client achète (accumulateur − 1). Aucun hasard : exactement ⌊N × part⌋ achats sur N clients.
   - part = min(`SmallSpotShareMax`, `SharePoints` + effet `SmallShare` des pastilles `Common` + arbre `SmallShare`, plafond 12) ;
   - recette = arrondi(`PriceCents` × (1 + arbre `SmallPrice`, plafond 0,10) × multiplicateur de la Fête), ajoutée au paiement du client (même crédit « Customer », même XP par client : aucune XP en plus).
5. **Visible dans le monde** (anti-pattern « visible seulement dans un menu ») : chaque vente est comptée par genre dans le rapport du pas ; le service affiche « +2,00 € » au-dessus du petit endroit et, si un figurant est visible, il fait un détour par le petit endroit (cosmétique, côté client).
6. **Rien d'autre** : aucun effet sur la satisfaction, la réputation ni la beauté (catégorie Service). Un genre présent 2 fois (profil corrompu) ne compte qu'une fois. Station fermée : aucun encaissement, donc aucune vente.

**Code proposé au Lead** (`Utilities/VisitorRules`, appelé dans `serveFront` après `TicketPrice` ; `env.counter.smallSpots` calculé par `VisitorService` à partir des bâtiments vivants, de `UpgradeService.GetTotals` et de `ProgressService.GetTreeTotals`) :
```lua
-- B6 (CONSTRUCTION_ENCADREE §5.5) : achats aux petits endroits d'un client encaissé (simulé ou agrégé).
-- env.counter.smallSpots = { { kind = "PhotoSpot", sharePoints = 23, priceCents = 200 }, ... } (part déjà plafonnée).
function VisitorRules.SmallSpotSales(state: SimState, env: StationEnv, report: StepReport): number
	local counter = env.counter
	local spots = if counter then counter.smallSpots else nil
	if counter == nil or spots == nil then
		return 0
	end
	local total = 0
	for _, spot in spots do
		local credit = (state.smallCredit[spot.kind] or 0) + math.clamp(spot.sharePoints, 0, 100) / 100
		if credit >= 1 - EPSILON then
			credit -= 1
			local cents = math.floor(spot.priceCents * counter.spendMultiplier + 0.5)
			total += cents
			report.smallSales[spot.kind] = (report.smallSales[spot.kind] or 0) + 1
		end
		state.smallCredit[spot.kind] = credit
	end
	return total
end
-- dans serveFront : local paid = VisitorRules.TicketPrice(env, visitor.needsRental) + VisitorRules.SmallSpotSales(state, env, report)
-- VisitorService, par genre construit (un seul par genre) :
--   sharePoints = math.min(P.SmallSpotShareMax, spec.SharePoints + UpgradeRules.Effect(upgrades, "SmallShare") + tree.SmallShare)
--   priceCents = math.floor(spec.PriceCents * (1 + tree.SmallPrice) + 0.5)
```
Types à ajouter par le Lead : `CounterEnv.smallSpots`, `SimState.smallCredit`, `StepReport.smallSales` (`Types/Visitor`).

**Simulation** : `py -3 -I -X utf8 tools/validation/economy_small_spots_sim.py` (**exécutée le 2026-12-07 : 6 contrôles, tous passent**). Avant (code B6) : 0 €, jamais rentables. Après : rentables en 6 à 13 min à 24 clients/min (cible milieu de partie 10-30 min) ; aucun genre dominant dans la famille Shop ; les 4 petits endroits pèsent +1,95 € par client (20 % du paiement) sans pastille, +5,61 € au maximum. Observation : les pastilles `Common` 7 à 10 dépassent 60 min de rentabilité au débit de 25 min (valeurs de l'étude, à revoir avec la simulation de l'alpha).

**Critères d'acceptation (testables)** :
1. `EconomyRules.UpgradeCost` / `UpgradeRules.CheckStep` refusent toute pastille `Opens` de `SmallSpots` (`Locked`), et après leur retrait `Config/Buildings` lit `SmallSpots[kind].Cost` (même prix : 60, 40, 80, 300 €).
2. `EconomyRules.MaxPaid("PhotoSpot", 1)` = 6 000 (idem 4 000, 8 000, 30 000) ; démolir rembourse le prix payé.
3. Avec un point photo construit et 100 clients encaissés à part 20 : exactement 20 ventes et 40,00 € de plus (test Luau de `SmallSpotSales`) ; part 20 puis 23 au 51e client : 21 ventes.
4. Pendant la Fête, une vente rapporte le double ; station sans petit endroit : paiement inchangé (tests existants de `TicketPrice` inchangés).
5. Acheter les 10 pastilles `Common` depuis 2 petits endroits différents ne dépasse jamais 30 points ajoutés (une seule progression).
6. En Play : construire le point photo, encaisser au guichet : « +2,00 € » apparaît au-dessus du point photo environ 1 client sur 5.

## 6. Besoins Art et UI
### 6.1 Art (art-blender-artist)
1. **Plaque d'emplacement** : variante de la plaque carrée de DEC-050 (Art Bible §29), en **8 × 8 studs**, bois cerclé de fer, même anneau d'état et même lanterne. Au lieu de l'icône de l'objet, un **plan de Steve** : une feuille bleu-gris clouée sur un petit pupitre, avec le pictogramme de la famille dessiné au crayon. Elle se pose au milieu du bord côté façade, sur l'allée ; même animation d'enfoncement que les plaques d'achat. Lueur verte pour « disponible » (charte), jamais la couleur seule.
2. **Pas de piquets ni de marquage permanent** des emplacements dans la vallée, pour éviter le fouillis. Le contour lumineux est un effet du jeu, pas un modèle (§6.2).
3. **Modèles qui tiennent dans la taille max** de leur famille, **tous niveaux compris** (§3.2), pivot au centre, façade vers −Z (comme aujourd'hui) : point photo, casiers à skis, stand de vin chaud (16 × 16 studs au plus) ; piste de luge des enfants avec sa butte (20 × 60) ; location niv. 3, le grand chalet (32 × 26) ; puis école (48 × 40), hôtel (64 × 44), bar d'altitude (32 × 24), cabane (24 × 24), grand chalet (64 × 48).
4. **Garage** : ouverture du hangar côté façade, qui regarde maintenant les pistes (cran 12) ; à vérifier sur le modèle.
5. **Terrasses d'altitude et des chalets** (alpha) : murets de pierre du kit, et aplanissement du terrain par le Lead (bloc RELIEF, `BuildMountain`, `check_relief_sync.py`).
6. **Harmonie** : chaque famille dans le même style (Art Bible), pour que les 15 552 combinaisons restent belles.

### 6.2 UI (ui-ux ; met à jour REFONTE_UI §9 et §16)
1. Plateau à 3 onglets (Bâtir · Pistes · Décor), cartes de 150 × 150, 4 visibles, listes qui bouclent ; carte « Conseillé » en premier ; carte unique « Bientôt » ; carte « Construit · Déplacer (gratuit) ».
2. Écran 2 : contours de la Lueur (#6FD0FF, 0,4 m) à la taille max, **grand numéro** au centre (affiché à l'écran, taille fixe), objet fantôme, pictogrammes d'effet, prix, une ligne d'aide ; « Ici » sur l'emplacement actuel pendant un déplacement.
3. Fenêtre « Construire ici » (plaque) : 1 à 3 cartes au plus.
4. Pistes : 3 rubans étiquetés (couleur, longueur, prix) ; mode Modifier (virages numérotés, aides L1 / R1 / stick).
5. Décor : zone permise surlignée, allées en pointillés, refus en une ligne.
6. Textes (`Strings`, 30 caractères au plus) : « Construire ici », « Nouveaux emplacements débloqués ! », « Déplacer (gratuit) », « Ici », « Sur une allée », « Sur un emplacement », « Virage ramené dans le couloir », « Steve a rangé N décorations (remboursées) ».
7. **Cinématique du carnet (K3)** (**retenu par DEC-051**) : les exemples du plan (restaurant d'altitude, 2e remontée, magasin) ne sont **pas achetables à 12:41**. Je propose de montrer les 3 groupes disponibles : petits commerces (4 emplacements), luge (2), location (3). À transmettre à la narration (Studio Director).

## 7. Critères d'acceptation (testables)
1. Pendant le Réveil, il n'y a ni menu Construire, ni contour, ni plaque d'emplacement. La location et le garage achetés par bouton sont posés exactement sur `Rental_A` et `Groomer_A` (position à 0,1 stud près, cran 0 et 12).
2. Après le carnet, Triangle ouvre le plateau sur l'onglet et la carte conseillés ; il y a exactement 3 onglets et 4 cartes visibles au plus ; ce qui est verrouillé tient en une seule carte « Bientôt ».
3. Construire le point photo sur l'emplacement conseillé prend **3 pressions** (Triangle, Croix, Croix). Tout objet sur tout emplacement libre prend **8 pressions au plus** et **2 écrans au plus**.
4. L'écran 2 n'allume que les emplacements **libres** de la famille, numérotés de 1 à n par distance au guichet, le n° 1 présélectionné ; ←→ boucle.
5. Une plaque n'apparaît que sur un emplacement libre où un objet de la famille peut être construit maintenant. Carré puis Croix construit l'objet conseillé (2 pressions).
6. Une requête `BuildAtSpot` forgée (emplacement inconnu, d'une autre famille, déjà pris, avant le carnet, genre de décor) est refusée (`SpotInvalid`, `SpotTaken`, `Phase`) **sans débit**. Aucune requête de bâtiment ne contient de position, de rotation ni de prix.
7. Un bâtiment construit a la position et l'orientation de son emplacement (0,1 stud près) ; le débit est exactement le prix de la Config.
8. Déplacer : **0,00 €** débité ; niveau, prix payé et couleurs gardés ; l'ancien emplacement redevient libre ; refus `SpotTaken` si la cible est prise.
9. Un avatar (le joueur ou un autre) debout sur l'emplacement au moment de construire ou de déplacer se retrouve au point de sortie, jamais coincé, jamais sous le terrain (test QA DEC-020).
10. Décor : refusé sur un emplacement (libre ou pris) et sur une allée, accepté ailleurs sur le front de neige ; L1 / R1 tourne de 45° ; Croix enchaîne les poses sans revenir au plateau.
11. Pistes : les 3 tracés proposés sont tous acceptés par le serveur et affichent leur couleur, leur longueur et leur prix ; en tracer un prend 3 pressions depuis le monde ; déplacer un virage puis tracer prend 7 pressions au plus ; un virage hors du couloir est ramené dedans, jamais refusé sans solution.
12. Migration : un profil `_DEV` avec une location posée librement se recharge avec la location sur l'emplacement compatible le plus proche, au même niveau et au même prix payé. Un décor sur un emplacement ou une allée est remboursé de son prix payé (offert : cadeau rendu). Pistes et remontées sont inchangées. Recharger une 2e fois ne change plus rien.
13. Décaler un emplacement de 1 m dans la Config : au rechargement, le bâtiment suit, sans migration ni anomalie.
14. `py -I -X utf8 tools/validation/economy_construction_spots_check.py` passe sur la Config réelle (une fois les emplacements reportés). Des tests unitaires Luau (Lead) reprennent ces contrôles, et vérifient en plus que le sol sous chaque emplacement est plat (écart ≤ `World.MaxFootingDrop`) et que `EmileChair` est acceptée par `LiftRules`.
15. Test des proches (porte G2), à la manette PS5 : sans aide, un nouveau joueur construit son premier petit commerce dans les 60 s qui suivent le carnet.

## 8. Points à risque et questions
1. **Ligne du télésiège** (§3.4) **— tranché, DEC-051 (x ≈ −125)** : le vestige à x = 112 contredit le 2e couloir à gauche et empêche une 3e piste. Recommandé : déplacer le vestige à x ≈ −125. Décision : Studio Director, avec la narration (plan 3 de l'ouverture) et l'Art.
2. **Remontées sans vrai choix à court terme** **— tranché, DEC-051 (une ligne chacune jusqu'à l'alpha)** : le téléski et le télésiège sont des lignes de Steve (fixes). DEC-048 est respecté (pas de placement libre, lignes prédéfinies), mais le premier choix de ligne n'arrivera qu'avec une remontée neuve, après l'alpha. À confirmer auprès du créateur.
3. **Cinématique du carnet** **— tranché, DEC-051 (petits commerces, luge, location ; pas de café neuf)** : changer les exemples de K3 (§6.2 point 7) ; question 4 de la cinématique (« café neuf ») : je recommande non.
4. **Terrasses d'altitude et des chalets** : il faut changer le relief (bloc RELIEF recopié dans `BuildMountain`, terrain à régénérer). C'est permis par D2, mais c'est un vrai chantier du Lead, pour l'alpha. Le sommet est hors du gabarit actuel et **passe avant l'alpha** (DEC-057, DEC-059) : son replat et son sentier sont à modeler en premier, avant les modèles du chalet (`GRAND_CHALET.md` §2.4).
5. **Réécriture du `BuildController`** (2 586 lignes) : risque de régression. Je recommande un contrôleur neuf pour les emplacements, en gardant le tracé de piste (`AutoRoute`) et la pose de décor.
6. **Tailles des modèles** : la location niv. 3 et l'hôtel doivent tenir dans leur emplacement. Sinon, agrandir l'emplacement et relancer le script (le plus petit écart actuel est de 4,2 m).
7. **Documents à aligner** : GDD §5, §7 et §10.4 (**fait : GDD v1.5, 2026-12-07**) (rotation fine et `BuildPlace` pour les bâtiments, désormais remplacés), REFONTE_UI §9 et §16 (ui-ux), `Config/EconomyProgression.Pads` (noms d'emplacements) et `Upgrades.SmallSpots` (Lead).
