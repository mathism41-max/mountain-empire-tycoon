# Village agrandi : plan vu de dessus (proposition du 2026-12-10)

Auteur : art-blender-artist, à la demande du Studio Director. Cadre : DEC-068 (village regroupé qui grandit), DEC-098 Q1 et Q3 (quartiers en bas de la vallée, terrain remodelé une seule fois, 5 quartiers de 8 maisons aux paliers 6 à 10), PLAN_ULTRA point 6 (plan montré avant tout code, plaques à 45 studs au moins) et « plusieurs hôtels ».
**Statut : document seulement (généré, exécuté localement).** Rien n'a changé dans `src/`, dans Studio ni dans le jeu.

Image : `docs/reports/plan-village-agrandi-2026-12-10.png` (2 360 × 2 068 px). Positions : `assets/plans/village_agrandi/plan_village_agrandi.json`. Générateur : `tools/blender/plan_village_agrandi.py` (Blender 5.3 en arrière-plan). Il lit le village actuel dans la Config, en lecture seule.

## 1. Ce que montre le plan
- **En gris, le village actuel**, aux positions réelles de `ValleyTemplate.Village` : les 13 bâtiments à plaques (sites A et B), les 12 maisons endormies, les 36 maisons des lotissements 1 à 6, les 16 lampadaires, le Refuge et le Lac. **Rien de gris ne bouge**, donc aucune sauvegarde ne change.
- **En couleur, les ajouts proposés** :
  - **Grand-Rue pavée** de la porte jusqu'à la Place Basse, avec des trottoirs en béton et un **passage à niveau** sur la voie ferrée.
  - **Grande Place** : la place ronde devient une place carrée pavée de 90 × 90 studs. La fontaine, le sapin et le kiosque restent.
  - **Allées pavées** :
    - la Rue Haute, en haut du village ;
    - la Promenade des Chalets, qui relie le Refuge, la Grande Place et le Lac ;
    - deux ruelles nord-sud (du Lac, du Refuge) ;
    - la Rue des Terrasses ;
    - l'Allée de la gare et l'Allée de la voie ;
    - les ruelles R1 et R2 des lotissements, qui existent déjà et sont pavées en plus.
  - **32 nouveaux chalets** : lotissements 7 à 10, 8 chalets chacun, sur la Rue Haute et la Rue des Terrasses.
  - **3 hôtels** :
    - H1 « Grand Hôtel », au bout de la Grand-Rue, derrière la Place Basse ;
    - H2 « Hôtel des Cimes » et H3 « Hôtel du Lac », sur la Promenade, face à la montagne.
  - **5 quartiers de renommée**, 8 maisons chacun, numérotées par palier :
    - 6 et 7 sur les terrasses du bord du village (Les Sorbiers, Les Balcons) ;
    - 8, 9 et 10 dans le bas de la vallée, sous la voie (Les Myrtilles, Le Quartier du train, Le Pré de Steve).
  - Des murets de pierre au pied des rangées en pente, et 65 lampadaires.
- Le plan montre aussi la voie ferrée, les deux gares possibles, les tunnels, le front de neige, les pistes et les remontées, et les zones interdites : guichet, file, départs, terrain des débutants, lieux d'histoire et gravures. Une échelle en studs est dessinée.

## 2. Chiffres (sortie du script)
| | Aujourd'hui | En plus | À la fin |
|---|---|---|---|
| Maisons | 48 (12 endormies + 36 de lotissement) | 32 chalets + 40 de quartiers = **72** | **120** |
| Hôtels dans le village | 0 (l'hôtel de la station est au front de neige) | **3** | 3 |
| Lampadaires du village | 16 | 65 | 81 |
| Plaques d'achat | 25 + 6 lotissements | **7** (4 lotissements, 3 hôtels) | 38 |

| Surface | m² de carte | studs² |
|---|---|---|
| Grand-Rue pavée | 2 520 | 15 750 |
| Places (Grande Place + Place Basse) | 2 208 | 13 800 |
| Allées pavées (nouvelles + R1 et R2) | 10 030 | 62 685 |
| Terrain à remodeler (bas de la vallée) | 24 600 (300 × 82 m) | 153 750 |

Unités : 1 m de carte = 2,5 studs, comme dans `ValleyTemplate`. Ce n'est pas l'échelle des modèles Blender (1 stud = 0,28 m).
Emplacements de décor : les quelque 180 emplacements de DEC-098 restent. Ils seront replacés le long des nouvelles rues quand on régénérera les 10 plans de station.

Contrôles du script, tous à OK (sortie réelle plus bas) :
- C1 : aucun ajout sur le village actuel ;
- C2 : aucun bâtiment sur une rue, une place, une allée ou la voie ;
- C3 : au moins 2 m entre deux bâtiments ;
- C4 : tout est dans les terrasses ou dans le bas de la vallée ;
- C5 : chaque nouvelle plaque est à au moins 50 studs de toute autre plaque (règle : 45) ;
- C6 : rien sur une zone interdite.

Essai de mutation : l'hôtel H3 décalé sur la patinoire B fait bien échouer C1.

## 3. Modèles : réutilisés ou à faire (budgets PS5, Art Bible §23)
| Besoin | Modèle | Triangles | Statut |
|---|---|---|---|
| Maisons des 5 quartiers | `MET_Village_Quarter6..10_A/B` + versions `_Far` | 536 à 680 (lointaine : 60 à 84) | **existent** (exportés, pas importés) |
| 32 chalets des lotissements 7 à 10 | mêmes maisons de quartier, avec d'autres couleurs de volets (couleurs bois du palier 1, DEC-077) | 632 | **réutilisés**, aucun nouveau maillage |
| 3 hôtels | `MET_Hotel_1/2/3`, l'hôtel de la station en 3 niveaux, 64 × 44 studs. Chaque hôtel a ses couleurs et un habillage du kit village : balcons, auvent, enseigne vierge en SurfaceGui | 4 332 / 4 812 / 5 934, + habillage ≤ 1 500 | **existent**, l'habillage est à assembler |
| Lampadaires | `MET_Village_StreetLamp` | 176 | existe |
| Pavés, béton, trottoirs | **matériaux du terrain** (pavés pour la Grand-Rue et les places, dalles pour les allées, béton pour les trottoirs), peints par l'outil de carte | 0 | à faire par le Lead |
| Murets (environ 630 m) | **à faire** : `MET_KitStreet_Wall_Stone_32`, un module long. Avec le module de 8 studs existant, il en faudrait 198 (34 000 triangles) | ≤ 300 | à modéliser |
| Passage à niveau | **à faire** : `MET_KitStreet_LevelCrossing`, avec barrières et croix vierges | ≤ 800 | à modéliser |
| Décor de la Place Basse | horloge assemblée avec `MET_KitTown_Belfry` et `Clock_Face`, ou le sapin du village | 1 150 à 2 466 | existe |

**Budget (estimation, non mesurée)** :
- Le village complet passe d'environ 180 000 triangles (avec les quartiers, MODELES_STATION) à environ 240 000 sans version lointaine. Le plafond est de 210 000 (DEC-070).
- Pour rester sous le plafond, les maisons à plus de 250 studs de la caméra prennent leur version `_Far`, qui existe déjà.
- **Point à surveiller : les instances.** Une maison de quartier a 12 MeshParts, donc les 72 maisons en font environ 860. La limite est de 2 000 instances par station.
- Je propose de fusionner chaque rangée de 4 maisons en un seul modèle d'environ 12 MeshParts : la rangée sort de la neige d'un coup.
- QA doit mesurer tout cela sur PS5 avant l'import.
- Monde vivant (DEC-103), dans les budgets du §10 de VILLAGE.md : fumée sur quelques cheminées, fenêtres chaudes le soir, pas dans la neige au bord des pavés. Les lampadaires n'ont pas de PointLight (lanternes Neon), et tout est coupé par « réduire les mouvements ».

## 4. Ce qu'il faut remodeler dans le terrain (une seule régénération, accord du créateur)
1. **Bas de la vallée** : x de −150 à 150, z de −366 à −448 (mètres de carte), aplani à −22 m comme la voie. Un talus fait le raccord avec la forêt. La voie, les tunnels et les gares ne bougent pas.
   - **Écart** : la proposition précédente (`story_reserves.json`) s'arrêtait à z = −422. J'ajoute 26 m pour le Grand Hôtel et le Pré de Steve.
   - Le relief naturel sous −422 n'a pas été vérifié (le bord de la carte est vers −520) : **le Lead doit le vérifier**.
2. **Peinture des matériaux** : pavés, dalles et béton sur les rues, les places et les allées, dans le bloc RELIEF de `ValleyTemplate` et de `BuildMountain`, en passant au relief-4.
3. **Plates-formes des rangées en pente** : Rue Haute, Rue des Terrasses, quartiers 6 et 7, avec une marche de 3 m au plus et des murets.
4. **Les bords |x| de 150 à 190 ne sont pas touchés** : ils restent en forêt. DEC-098 Q1 permettait d'y construire, mais ce plan n'en a pas besoin.

## 5. Ordre de production proposé
1. Le créateur valide le plan (questions du §6).
2. **Économie** : prix et effet des lotissements 7 à 10 et des 3 hôtels, puis simulation (`economy_village_v2_sim`, courbe B). Il faut aussi 4 bits de plus dans `vl`.
3. **Lead** :
   - Config du village : rues, lots 7 à 10, hôtels ;
   - relief-4 ;
   - `check_village_footprints` étendu ;
   - régénération de la carte, après l'accord du créateur.
4. **Art**, en même temps que les étapes 2 et 3 :
   - murets et passage à niveau ;
   - habillage des 3 hôtels ;
   - couleurs des chalets ;
   - régénération des 10 plans de station (`station_plans.py`) sur ce tracé.
5. Import lot par lot, avec le « oui » du créateur pour chaque lot, puis Play et mesure PS5 (QA).
- Ordre d'apparition conseillé dans le jeu :
  1. pavés et Grande Place, tout de suite visibles ;
  2. Rue Haute, à l'entrée du village ;
  3. hôtels H2 et H3 ;
  4. Rue des Terrasses ;
  5. bas de la vallée : Place Basse, Grand Hôtel, quartiers 8 à 10.

## 6. Questions simples pour le créateur
1. **Les pavés** : on pave la Grand-Rue et la Grande Place dès le début, pour que le village soit tout de suite plus beau, ou bien c'est une plaque « Paver la rue » à acheter, pour le plaisir de voir les pavés apparaître ? *Mon conseil : dès le début. Les allées se pavent avec leur lotissement.*
2. **Les 3 hôtels** : chacun s'achète et monte en 3 niveaux comme l'hôtel de la station, ou ce sont de simples bâtiments de décor ? *Mon conseil : 3 niveaux.*
3. **Les bords de la vallée** : on les laisse en forêt, ou on y ajoutera encore des maisons plus tard ? *Mon conseil : la forêt. Il y a moins de terrain à modifier et la vallée garde son cadre.*

## 7. Points incertains
- Les 10 plans de station (`src/shared/Config/StationModelPlans`, générés par `station_plans.py`) placent les quartiers 6 et 7 à (±100 ; −253) ou à (±96 ; −318), et les quartiers 8 à 10 sur les trois places du bas (x = −100, 0 et 100, z = −393), sans hôtel. Ici, les quartiers 6 et 7 sont à (±107 ; −253), le centre du bas reçoit la Place Basse et le Grand Hôtel, et le quartier 10 descend à (0 ; −432).
- Les nouvelles rues passent sur des emplacements de décor de ces plans. Il faudra donc régénérer les plans, puis faire changer la Config par le Lead.
- La Promenade des Chalets passe à 0,8 m de la patinoire (site A ou B) : c'est serré, à revoir avec la taille réelle du modèle.
- Les noms (Rue Haute, Promenade des Chalets, Place Basse, Grand Hôtel, Hôtel des Cimes, Hôtel du Lac) sont des propositions, à faire relire par la narration.
- Les triangles et les instances sont estimés, pas mesurés.

## Sortie réelle (2026-12-10)
```
blender --background --factory-startup --python tools/blender/plan_village_agrandi.py
CONTROLE C1 aucun ajout sur le village actuel (>= 1 m) : OK
CONTROLE C2 aucun bâtiment sur une rue, une place, une allée ou la voie : OK
CONTROLE C3 écart >= 2 m entre bâtiments ajoutés : OK
CONTROLE C4 tout dans les terrasses actuelles ou le bas de la vallée : OK
CONTROLE C5 nouvelles plaques à >= 18 m (45 studs) de toute plaque (min 20.0 m = 50 studs) : OK
CONTROLE C6 rien sur une zone interdite ni sous un lampadaire : OK
IMAGE docs\reports\plan-village-agrandi-2026-12-10.png 2360x2068
FIN plan_village_agrandi CONTROLES OK
```
