# Fiche : 10 plans de station et 10 vignettes « plan d'Émile » (DEC-098), 2026-12-09

Propriétaire : art-blender-artist. Références : `docs/design/MODELES_STATION.md` (§8 ligne Art, annexes A et B, §9 bis) et `docs/narrative/CARNET_PLANS_EMILE.md` (noms, §2.2 et §4).
Statut : **généré et exécuté localement**. Rien n'est importé dans Studio, et rien n'est vérifié en jeu.

## 1. Ce qui est livré

| Livrable | Fichiers | À importer ? |
|---|---|---|
| Données des 10 plans (source) | `assets/plans/station_models/plan_XX_<Id>.json` | Non : le Lead les reprend dans `Config/StationModels` |
| Même contenu en table Luau | `assets/plans/station_models/plan_XX_<Id>.luau` (203 lignes chacun) | Non : à requérir ou à coller par le Lead |
| Lieux d'histoire et bas de la vallée | `assets/plans/station_models/story_reserves.json` | Non |
| Planches vues de dessus | `assets/plans/station_models/planches/MET_Plan_XX_<Id>_planche.png` (1928 × 1475) | **Non** : document de travail |
| Vignettes du menu Modèles | `assets/textures/ui/plans/MET_PlanEmile_XX_<Id>.png` (512 × 384, 10 images) | **Oui : 10 images** |
| Générateur | `tools/blender/station_plans.py` (Python 3, sans Blender) | — |
| Contrôle | `tools/blender/check_station_plans.py` (Python 3, sans Blender) | — |
| Rendu des planches et des vignettes | `tools/blender/render_station_plans.py` (Blender 5.3 en arrière-plan) | — |

Commandes :

```
py -3 -I -X utf8 tools/blender/station_plans.py
py -3 -I -X utf8 tools/blender/check_station_plans.py [-v]
blender --background --factory-startup --python tools/blender/render_station_plans.py -- [planches] [vignettes]
```

## 2. Format proposé au Lead (Config/StationModels)

Un fichier par plan. Unités : **mètres du repère de la vallée**, comme `ValleyTemplate` (2,5 studs par mètre). Crans 0, 6, 12 et 18 = façade vers −Z, −X, +Z et +X.

- **En-tête** :
  - `id`, `order`, `name` (noms retenus : plan 1 « Autour du guichet », plan 3 « Côté vieille gare ») et `style` ;
  - `buildings` : famille → emplacement de `ValleyTemplate`, repris tels quels du contrôle de l'économie ;
  - `villageSites` (A ou B pour Gare, Patinoire, Restaurant, Auberge, Igloos) et `slopes` (C, K ou L).
- **`quarters`** : 5 quartiers (paliers 6 à 10).
  - Chaque quartier a un `name`, une disposition `layout` (`row`, `rowz` ou `cluster`) et 8 maisons.
  - Une maison = `{ id, x, z, cran, variante }`. La variante `Q<palier>_A` ou `Q<palier>_B` désigne les modèles du point 4, à venir.
  - Le JSON ajoute les ruelles (`lanes`).
- **`slots`** : 180 emplacements par plan, une ligne chacun : `{ id, type, x, z, cran, étape, importance, porteur, lieu }`.
  - Une guirlande a en plus ses deux bouts `a` et `b`, en mètres.
  - `type` reprend les types de l'annexe A : Fir, BigFir, Bench, Lamp, PathLight, Garland, Deckchair, Parasol, Snowman, Igloo, Flag, Arch, SmallDecor, Monument.
  - `étape` va de E0 à E8 (§3.2).
  - `importance` va de 1 à 180, du plus proche d'un lieu clé au plus loin : guichet, pied des pistes, buvette, location, village, place.
  - `porteur` vaut l'id d'un bâtiment (l'emplacement suit ce bâtiment), `plan`, ou `reveil` pour les 7 places fixes du Réveil.
  - `lieu` est le lieu de beauté à moins de 30 m (Base, Rental, Cafe, Village), sinon vide.
  - Le JSON garde aussi `kit` (Porte, Terrasse, Allée, Bosquet, Place, Lieu …) et `reveil` (nom de la place fixe).
- **Emplacement vide** : le brief demande un petit tas de neige tassée, sans piquet. C'est le code du Lead qui le pose. Le modèle du tas reste à faire (voir §6).

Proposition : garder le JSON comme source dans `assets/` et générer le module Luau dans `src/shared/Config/StationModels/` au moment de l'intégration. Le Lead peut aussi requérir directement les `.luau` (leur syntaxe a été vérifiée par StyLua).

## 3. Contrôle (sortie réelle du 2026-12-09)

`check_station_plans.py` refait tous les contrôles indépendamment du générateur. Il lit en **lecture seule** la Config, au moyen des lecteurs existants :
- `economy_construction_spots_check.py` : emplacements, réserves, vestiges, allées, zones de pistes et de remontées ;
- `check_village_footprints.py` : village, sites A/B, maisons, lotissements, lampadaires, rue, place, chalets 2 et 3, annexes V1 ;
- `economy_station_models_check.py` : types, nombres par étape, 10 modèles, lieux de beauté. Aucun nombre n'est recopié.

```
Plans lus : 10 dans assets\plans\station_models
   1 Heritage       180 emplacements, 40 maisons de quartier
   ...
  10 WholeValley    180 emplacements, 40 maisons de quartier
 [INFO] Empreintes du chapitre 2 (ligne) entre de 4.0 m dans la zone « couloir de piste ou de remontée 1 » (x -150..20, z 0..432)
 [INFO] Empreintes du chapitre 2 (ligne) entre de 4.0 m dans la zone « couloir de piste ou de remontée 3 » (x -150..-100, z 0..432)
 [INFO] Empreintes du chapitre 2 (arrêt net, neige lisse) entre de 6.0 m dans ... zone 1 / zone 3
Résultat : TOUS LES CONTRÔLES PASSENT (112)
```

Les contrôles faits pour chaque plan :

| Code | Ce qui est vérifié |
|---|---|
| P1 | Nombres par étape et par type = §3.2, avec les écarts du modèle. Le noyau du Réveil est aux places fixes. Les totaux et les monuments sont les mêmes à chaque étape dans les 10 plans (T3). |
| P2 | Identifiants, crans, importance de 1 à N, porteurs. |
| P3 | Aires permises. |
| P4 | Pas de contact entre emplacements (au moins 0,5 m). |
| P5 | Pas d'emplacement sur un bâtiment et son parvis de porte (4 × 4 m), une maison, un lotissement ou sa ruelle, un quartier, un chalet, la glace du lac, une plaque, la rue, la place, un lampadaire, la voie ferrée, une allée, une réserve ou un vestige. L'arche enjambe l'allée A2 : seuls ses piliers sont contrôlés. |
| P6 | Les lieux d'histoire restent vides. |
| P7 | Guirlandes : portée de 8 m au plus, bouts accrochés. |
| P8 | Quartiers : 5 × 8 maisons. |
| P9 | Lieux de beauté : 5 types garantis à 30 m. |
| P10 | Part des emplacements rattachés à un bâtiment : 74 à 79 % selon le plan (cible du document : environ 60 %). |

**Tests négatifs** : 9 défauts injectés dans le plan 1, **9 détectés**. Le script est dans le bloc-notes de session et n'est pas versionné. Les 9 défauts :
- un sapin sur les empreintes (P6) ;
- un banc sur la pierre 1 (P6) ;
- un bonhomme dans le vieux garage (P6) ;
- un lampadaire dans la location (P5) ;
- deux bancs qui se touchent (P4) ;
- une borne sur la Grand-Rue (P5) ;
- une maison de quartier sur la gare historique (P6) ;
- une guirlande de 12 m (P7) ;
- un emplacement en moins (P1).

## 4. Lieux d'histoire (vides dans les 10 plans) : positions à confirmer

| Lieu | Position (m) | Source |
|---|---|---|
| Empreintes du chapitre 2 | Ligne de (−170 ; 150) à (−150 ; 230), 4 m de part et d'autre, plus un disque de 6 m à l'arrêt net | Narration |
| Pierre 1 (lisière, entre les cabanes A et B) | (−178 ; 120), rayon 4 m | **Proposée par l'Art** |
| Pierre 2 (gare aval du télésiège d'Émile) | (−143 ; −6) | **Proposée** |
| Pierre 3 (bord du replat du bar d'altitude, entre AltBar_A et AltBar_B) | (−160 ; 327) | **Proposée** |
| Pierre 4 (pierre d'Émile, replat du sommet) | (0 ; 505) | **Proposée** |
| Pierre 5 (crête, hors gabarit) | (15 ; 575) | **Proposée** |
| Pierre 6 (rocher fendu) | (−40 ; 650), rayon 6 m | **Proposée** |
| Vieux garage des dameuses (forêt au bord du 2e couloir) | Rectangle x −187..−173, z 39..51, marge 3 m | **Proposé** |
| Gravures de la lanterne | Disque de 30 m autour de la gare historique (−158 ; −60) | Déduit : 60 studs + 6 m |

- **Attention, empreintes** : la ligne finit sur le bord x = −150 des zones de piste et de remontée de la Config. Les plans n'y mettent rien. Le tracé réel des pistes C, K et L et des remontées (Lead) doit rester à 4 m au moins de la ligne et à 6 m de l'arrêt net, sinon il faut décaler les empreintes vers x ≤ −160.

## 5. Quartiers de renommée et bas de la vallée

- **Noms** : paliers 6 à 10 = Les Sorbiers, Les Balcons, Les Myrtilles, Le Quartier du train, Le Pré d'Émile.
- **Paliers 6 et 7** : sur les bords du village. Deux terrasses sont possibles :
  - z ≈ −253, x ±100, entre le lac ou le refuge et les lotissements ;
  - z ≈ −318, x ±96, au-dessus de la gare.
- **Paliers 8 à 10** : dans le **bas de la vallée, sous la voie ferrée**, centres (−100 ; −393), (0 ; −393) et (100 ; −393). La disposition change d'un plan à l'autre (`row`, `rowz`, `cluster`).
- **Terrain à modeler (Lead, accord Q1 du créateur)** : rectangle x −150..150, z −422..−366, proposé plat à −22 (`story_reserves.json`, `bottom_sculpt`). La hauteur est à caler sur `VillageProfile`. Rien n'est posé dans Studio par l'Art.

## 6. Vignettes « plan d'Émile » (point 2)

- **Style** : pages du carnet (DEC-076, planche 101). Crayon et encre brun foncé #3B2416 sur papier crème, cordon rouge, marge, pli central sur la double page 10.
- **Dessins** : ceux du §2.2. La page 9 est noircie au crayon, avec les fenêtres et les lampadaires en blanc et aucune lumière sur la montagne. La page 6 n'a aucun sommet. Les plans 1 à 3 sont dessinés d'après leur note.
- **Aucun texte dans l'image** : la note d'Émile, « Plus tard » et le nom viennent de `Strings` (FR et EN).
- **Bandes laissées libres** : 60 px en haut pour « Plus tard », 72 px en bas pour la note. Elles sont contrôlées à chaque rendu : `bande_haut_min` et `bande_bas_min` sont toutes deux au moins à 0,62, sans aucun trait (sortie : 10 × OK).
- **Carte verrouillée** : la pâleur est appliquée par l'UI, par exemple `ImageTransparency` ou `ImageColor3`. Il n'y a pas d'image séparée.
- **Import** :
  - 10 images, avec Studio > Asset Manager > Bulk Import, ou en Open Cloud par le Studio Director ;
  - noter les ids dans la Config (Lead) ou dans `Strings`/UI (UI/UX) ;
  - type Decal/Image ;
  - poids de 145 à 290 Ko chacune.

## 7. Limites

- Les plans ne contiennent que des **positions**. Le rendu des emplacements dans le jeu (tas de neige, aperçu) est à coder par le Lead.
- Le **modèle du tas de neige vide** est livré avec le point 3 : `MET_Decor_SlotPile_A`, 88 triangles (fiche `import-station-bases-2026-12-09.md`).
- **Décor en montagne** : le placement est volontairement sobre (E3 et E5 autour du bar d'altitude, des cabanes et des bords des pistes du haut). Les zones de piste de la Config couvrent x −150..20 et −150..−100 sur toute la hauteur. Les plans ne mettent donc rien entre les pistes.
- **Planches** : document de travail, 1,1 Mo chacune. Le texte est petit à pleine échelle (lisible en zoomant).

## Résultat de l'envoi des vignettes (2026-12-09, 14:21 UTC, Studio Director, accord du créateur)

Les 10 images ont été envoyées en type Image. Elles sont toutes **Approved** et ne sont posées nulle part dans le place (l'UI les lira).

| Vignette | Asset ID |
|---|---|
| `MET_PlanEmile_01_Heritage` | rbxassetid://110388060470753 |
| `MET_PlanEmile_02_BuvetteStreet` | rbxassetid://83524231284747 |
| `MET_PlanEmile_03_OldStation` | rbxassetid://108038941651736 |
| `MET_PlanEmile_04_TwoBanks` | rbxassetid://92260255529041 |
| `MET_PlanEmile_05_FirHamlets` | rbxassetid://135351972979948 |
| `MET_PlanEmile_06_Perched` | rbxassetid://133400371961410 |
| `MET_PlanEmile_07_GrandRue` | rbxassetid://101266219897619 |
| `MET_PlanEmile_08_VillageSquare` | rbxassetid://101082483554152 |
| `MET_PlanEmile_09_Lights` | rbxassetid://114714304705357 |
| `MET_PlanEmile_10_WholeValley` | rbxassetid://122309147023082 |
