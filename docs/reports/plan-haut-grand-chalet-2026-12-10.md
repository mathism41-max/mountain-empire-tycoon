# Le haut : plan vu de dessus autour du grand chalet (proposition du 2026-12-10)

Auteur : art-blender-artist, à la demande du Studio Director. Cadre : DEC-128 point 4 (« même type de plan pour le haut, autour de l'emplacement du grand chalet, pour le compléter » ; « utiliser toute la place qu'on a »), DEC-059 et DEC-060 (grand chalet), D9 (site du sommet secret), DEC-100 (parapente « du sommet au village »), DEC-101 (Pass VIP : « belvédère VIP au sommet de la vallée »), DEC-084 (kits), DEC-103 (monde vivant).
**Statut : document seulement (généré, exécuté localement).** Rien n'a changé dans `src/`, dans Studio ni dans le jeu.

Image : `docs/reports/plan-haut-grand-chalet-2026-12-10.png` (3 510 × 1 480 px). Positions et chiffres : `assets/plans/haut_grand_chalet/plan_haut_grand_chalet.json`. Générateur : `tools/blender/plan_haut_grand_chalet.py` (Blender 5.3 en arrière-plan). Il lit la Config en lecture seule (`Summit`, `AfterChalet`, `ValleyTemplate`, réserves d'histoire, décor E7 des 10 plans de station). Le fond de l'image est le **relief proposé** (ombrage, courbes tous les 5 m), calculé par `tools/blender/massif_relief.py`, le miroir Python du relief de la carte.

Note : « chalets 2 et 3 » (Refuge, Lac) sont en bas, dans le village (`Config/AfterChalet`, x = ±125 ; z = −218). En haut, seul leur **poteau du sentier rapide** (−6 ; 506) existe : il est gardé libre.

## 1. Ce que montre le plan
- **En gris, l'existant**, aux positions réelles de la Config :
  - le replat de 168 × 40 m à 97,6 m ;
  - les **deux emplacements** A et B du grand chalet (64 × 48 studs). Ils restent libres tous les deux, puisque le site est choisi à la découverte ;
  - les plaques P1 et P2, la sortie et le parvis de chaque emplacement ;
  - la pierre de Steve, l'arrivée « Y aller », le poteau « Redescendre » et le poteau du sentier rapide ;
  - la rampe du sentier et ses jalons ;
  - le décor du sommet prévu à l'étape E7 des 10 plans de station.
- **En couleur, les ajouts proposés** :
  - **Terrain agrandi** au niveau du replat : deux **ailes** de 14 m (x de ±84 à ±98) et un **balcon** de 8 m devant, côté B. Au pied des nouvelles parois, des **murs de soutènement** en pierre.
  - **6 mazots** (petits chalets d'hôtes en bois sur pieds de pierre), en deux rangées de 3. Ils encadrent la pierre de Steve, entre les emplacements et le centre, et font une petite place du hameau.
  - **Observatoire des étoiles** (coupole), dans l'aile côté B. Il va avec le ciel d'étoiles filantes déjà prévu.
  - **Camp des igloos** : 3 igloos autour d'un brasero, dans l'aile côté A.
  - **Belvédère VIP** sur pilotis, au bord du balcon B, avec une table d'orientation et des longues-vues. C'est le « belvédère VIP au sommet » du Pass VIP (DEC-101).
  - **Aire d'envol du parapente** sur pilotis, au bord côté A (DEC-100).
  - **Station météo** (mât, anémomètre), une idée de l'Art Bible pour habiller le sommet.
  - **Jardin de glace** sur l'emplacement **non choisi** : sculptures de glace et bancs. Sa plaque remplace celles du site abandonné.
  - **Promenade des Crêtes** en dalles de pierre, avec les allées vers les mazots, l'observatoire et les igloos.
  - 15 bornes lumineuses, une barrière en rondins au bord du vide, des braseros, 4 sapins de limite des arbres, des rochers et des fanions.
- **Réservé (rouge et violet)** :
  - les pierres 4, 5 et 6, et l'arrivée « Y aller » ;
  - une **paroi réservée à l'histoire** derrière la pierre de Steve, pour la Grotte de Cristal (chapitres 8 à 10, « site du sommet ») ;
  - le **départ de la luge privée**, reportée après l'alpha (GRAND_CHALET §5.2).

## 2. Chiffres (sortie du script)
| | Aujourd'hui | Proposé |
|---|---|---|
| Surface plate du sommet | 6 720 m² (168 × 40 m) | **8 560 m²** (+27 %) : ailes 2 × 14 × 40 m, balcon B 90 × 8 m |
| Bâtiments | grand chalet (un des 2 emplacements) | + **13** : 6 mazots, observatoire, 3 igloos, belvédère VIP, aire d'envol, station météo ; + jardin de glace sur l'emplacement non choisi |
| Plaques d'achat | 2 par emplacement (P1, P2) | + **4** (2 groupes de mazots, observatoire, camp des igloos) + 1 pour le jardin |
| Allées en dalles | 0 | 922 m² |
| Petits objets | — | 15 bornes, 131 m de barrière, 116 m de murs de pierre |

| Relief (miroir Python) | Valeur |
|---|---|
| Paroi creusée dans les ailes | jusqu'à **38 m**, environ 420 000 m³ |
| Remblai sous le balcon B | jusqu'à 9 m, environ 23 000 m³ |
| Surface de terrain modifiée | 37 600 m² |
| Pistes, remontées, haut du gabarit, rampe et sentier, deux emplacements, pierres 4, 5 et 6 | **inchangés** (écart 0,000 m) |
| Crête commune avec la vallée d'en face | 305 m avant, 305 m après |

Contrôles du script, tous à OK (sortie réelle plus bas) :
- C1 : aucun ajout sur l'existant ;
- C2 : rien sur une allée, la rampe ou le parvis d'un emplacement ;
- C3 : au moins 2 m entre deux bâtiments ;
- C4 : tout sur le replat ; les pilotis sont accrochés au bord et ne dépassent pas de plus de 10 m ;
- C5 : les plaques sont à au moins 63 studs les unes des autres (règle : 45) ;
- C6 : rien sur une zone interdite ;
- C7 (nouveau) : le relief ne change ni les pistes, ni la rampe, ni les emplacements, ni les pierres, ni les crêtes.

Essai de mutation (`MET_MUTATION=1`), avec l'observatoire sur l'emplacement B et une terrasse derrière la pierre :
- C1 et C5 échouent ;
- C7 échoue aussi : la pierre 5 baisse de 23,9 m et la pierre 6 de 47,8 m.

## 3. Pourquoi pas plus grand : la variante écartée
J'ai d'abord dessiné des ailes de 34 m et une terrasse à l'arrière. Le relief calculé l'interdit :
- La pente derrière le replat est la **crête commune avec la vallée d'en face**. Les vallées 4 à 6 sont tournées de 180° et ont le même gabarit, donc chaque ajout est creusé des deux côtés.
- Avec ces ajouts, la crête baisserait de 32 m (305 → 273 m), la pierre 6 de 55 m et la pierre 5 de 3 m. Il faudrait creuser 2,5 millions de m³.
- Avec des ailes de 16 m, la crête entre deux vallées voisines baisse déjà de 2,7 m ; avec 20 m, de 12,8 m. **14 m est la plus grande largeur qui ne touche à rien.**
- Un balcon côté A ferait déborder son remblai sur le bourrelet de la rampe (+4,2 m). Côté A, l'aire d'envol est donc sur pilotis, sans remblai.

Le plan prend donc toute la place libre **sans toucher à la crête, aux pierres ni au sentier**.

## 4. Modèles : réutilisés ou à faire (budgets PS5, Art Bible §23)
| Besoin | Modèle | Triangles (MeshParts) | Statut |
|---|---|---|---|
| Igloos (3) | `MET_Decor_GardenIgloo_A` | 754 (6) chacun | **existe** (exporté) |
| Braseros, bancs, fanions | `MET_KitV_Brasero`, `MET_KitV_Bench_Wood`, `MET_KitV_Garland_8` | 207, 202, 236 | existent |
| Bornes lumineuses (15) | `MET_Decor_BollardLight_A` | 192 (3) | existe |
| Sapins de limite des arbres (4), rochers (5) | `MET_Tree_FirTreeline_A`, `MET_KitForest_Rock_M_*` | 402, ~100 | existent |
| Jardin de glace | `MET_Landmark_SnowSculpture_A` en variante glace (couleur et matière posées dans Studio) + bancs + bornes | 1 840 (4) par sculpture, ~4 500 en tout | existe, variante à régler |
| Belvédère VIP | **assemblé du kit** (`MET_KitV_Deck_8x4`, `Railing_8`, `Post_Timber`) + table d'orientation neuve + 2 longues-vues, exporté en un seul modèle `MET_Summit_BelvedereVIP_A`. Panneau « VIP » vierge (SurfaceGui), sans logo | ≤ 3 000 (≤ 10) | à assembler |
| Mazots (6) | **à faire** : `MET_Summit_Mazot_A` et `_B`, du bois sur 4 pieds de pierre et un toit enneigé, avec une version `_Far`. Un modèle par rangée de 3, puisque la rangée s'achète d'un coup | ≤ 1 500 (≤ 8) par mazot ; rangée ≤ 4 500 (≤ 10) ; `_Far` ≤ 150 | à modéliser |
| Observatoire | **à faire** : `MET_Summit_Observatory_A`, tour de pierre, coupole cuivrée et télescope. La fente de la coupole est une pièce à part, pour l'animer | ≤ 4 500 (≤ 14) | à modéliser |
| Aire d'envol | **à faire** : `MET_Summit_GlideLaunch_A`, rampe de bois sur pilotis et manche à air | ≤ 1 200 (≤ 6) | à modéliser |
| Station météo | **à faire** : `MET_Summit_WeatherStation_A` | ≤ 800 (≤ 5) | à modéliser |
| Barrière (131 m) | **à faire** : `MET_KitV_Fence_Rail_32`, un module de 12,8 m. Il en faut 11, contre 41 modules de 8 studs (7 700 triangles) | ≤ 300 (≤ 3) | à modéliser |
| Murs de pierre (116 m) | `MET_KitStreet_Wall_Stone_32`, le même module que les murets du village agrandi. Il en faut 10 | ≤ 300 | à modéliser (commun au village) |
| Allées | dalles du **terrain** (Slate ou Cobblestone), peintes par l'outil de carte | 0 | Lead |

**Budget (estimation, non mesurée)** :
- Les ajouts font environ 38 000 triangles et environ 260 instances (moins si les mazots sont fusionnés par rangée).
- Le grand chalet a un budget de 30 000 triangles pour l'extérieur. Le sommet complet ferait donc environ 70 000 triangles, plus les intérieurs, qui sont chargés de près.
- Le sommet n'est visible que dans sa propre vallée. Les versions `_Far` et le streaming suffisent. **QA doit mesurer sur PS5** avant l'import.

**Monde vivant** (DEC-103), dans le budget §55.3 :
- fumée sur 2 cheminées de mazots au plus ;
- lueur chaude des igloos et des bornes le soir ;
- coupole qui pivote lentement la nuit et s'ouvre pendant le ciel d'étoiles filantes ;
- manche à air et fanions qui bougent au vent ;
- neige soufflée au bord des parois ;
- vapeur au brasero.

« Réduire les mouvements » coupe la coupole, la manche à air, les fanions et la neige soufflée. Les lumières restent.

## 5. Terrain à remodeler (une seule régénération, avec le bas du village de DEC-128)
1. **Ailes** :
   - le plus simple est d'élargir le replat : `PlateauMin`/`PlateauMax` passe de (±84) à (**±98** ; 498 → 538), dans `ValleyTemplate.Sculpt`, `Summit.Relief`, `BuildMountain` et `massif_relief.py` ;
   - la rampe ne change pas : elle entre toujours par le bord avant, à x = −10 ;
   - ce changement tombe sous `Relief.spec` et `check_relief_sync.py`.
2. **Balcon B** : une forme de plus, au même niveau, avec les mêmes talus (`SummitCut`/`SummitFill`) : x de 8 à 98, z de 490 à 498.
3. **Passage au relief-4** avec le bas du village, puis régénération de la carte (accordée par DEC-128). Ensuite, régénérer la **silhouette lointaine du massif** : les ailes creusent des parois visibles de loin.
4. **Rien d'autre** : pas de terrasse à l'arrière, les crêtes sont gardées.

## 6. Ordre de production proposé
1. Le créateur répond aux questions du §7.
2. **Économie** :
   - prix et effets des mazots (hôtes), de l'observatoire et du camp des igloos ;
   - prix du jardin de glace ;
   - simulation, et bits de sauvegarde (champ `gc` ou nouveau).
3. **Lead** :
   - relief-4 (avec le bas du village) et silhouette ;
   - Config des ajouts du sommet et contrôle des emprises ;
   - accès au belvédère réservé au Pass VIP (U6) ;
   - point d'envol du parapente.
4. **Art**, en même temps que les étapes 2 et 3 :
   - mazots, observatoire, aire d'envol, station météo ;
   - assemblage du belvédère ;
   - `Fence_Rail_32` et `Wall_Stone_32` (communs avec le village) ;
   - variante glace des sculptures ;
   - recalage du décor E7 du sommet dans `station_plans.py`.
5. Import lot par lot, avec le « oui » du créateur pour chaque lot, puis Play et mesure PS5 (QA).
- **Ordre d'apparition conseillé** : tout le haut apparaît **après le chalet achevé** (bloc 10 « Baie et lumières »). Le secret (D9) et la cinématique de découverte, qui revient sur les deux emplacements vides, ne changent donc pas.
  1. promenade, bornes, belvédère et aire d'envol, dès le chalet achevé ;
  2. camp des igloos ;
  3. mazots A, puis mazots B ;
  4. observatoire ;
  5. jardin de glace.

## 7. Questions simples pour le créateur
1. **Agrandir le replat** : on creuse deux ailes de 14 m et un balcon (parois de roche jusqu'à 38 m), dans la même régénération de carte que le bas du village ? Ou bien on garde le replat tel quel ? Dans ce cas, l'observatoire et les igloos ne rentrent plus, il ne reste que les mazots, le belvédère et le jardin. *Mon conseil : agrandir. C'est la plus grande taille qui ne touche ni la crête, ni les pierres, ni le sentier.*
2. **L'emplacement que le joueur n'a pas choisi** : un jardin de glace (sculptures, bancs, une plaque), ou un 2e bâtiment, par exemple des bains du sommet ? *Mon conseil : le jardin de glace. C'est léger sur PS5 et la vue du chalet reste dégagée.*
3. **Les mazots** : des chalets d'hôtes qui rapportent un peu (des hôtes en plus, comme la suite VIP), ou du simple décor ? *Mon conseil : un petit revenu d'hôtes, en 2 achats de 3 mazots. Les montants sont à simuler par l'économie.*

## 8. Points incertains
- **Le relief vient du miroir Python** (`massif_relief.py`), comme pour la silhouette du massif. Son bruit est supposé identique à `math.noise` (hypothèse notée dans le fichier). Le Lead doit confirmer avec `check_relief_footprints.py` après le relief-4.
- **La paroi réservée à la Grotte de Cristal** est une proposition de l'Art : l'histoire dit seulement « site du sommet ». La **narration** doit fixer l'endroit, peut-être hors du replat. La Salle de glace (clé de glace) est déjà prévue loin du sommet.
- **Le décor E7 du sommet** (10 plans de station, entre les emplacements) est gardé tel quel. Le plus proche est son monument, à 5,3 m des mazots : à revoir quand on régénérera les plans.
- **Le parapente** demande 30 studs de vide sous le point d'envol (`GlideMinDrop`). Devant l'aire d'envol, le terrain descend d'environ 37 studs (14,7 m) sur 20 m, mais seulement de 2 studs sous le bout de la rampe : c'est à vérifier en Play.
- **Le Pass VIP** n'existe pas encore (U6). Le belvédère peut s'ouvrir à tous en attendant, si le créateur le veut.
- Les noms (Promenade des Crêtes, Aile des étoiles, Aile du sentier, mazots, Jardin de glace) sont des propositions, à faire relire par la narration.
- Les triangles et les instances sont **estimés, pas mesurés**.

## Sortie réelle (2026-12-10)
```
blender --background --factory-startup --python tools/blender/plan_haut_grand_chalet.py
CONTROLE C1 aucun ajout sur l'existant du sommet (>= 1 m) : OK
CONTROLE C2 aucun bâtiment sur une allée, la rampe ou le parvis d'un emplacement : OK
CONTROLE C3 écart >= 2 m entre bâtiments ajoutés (petit décor : 0,5 m, hors allées) : OK
CONTROLE C4 tout sur le replat actuel ou agrandi (pilotis : accroché au bord, <= 10 m au-delà) : OK
CONTROLE C5 nouvelles plaques à >= 18 m (45 studs) de toute plaque (min 25.3 m = 63 studs) : OK
CONTROLE C6 rien sur une zone interdite (histoire, arrivée, luge réservée, pistes) : OK
CONTROLE C7 relief : pistes, rampe, emplacements, pierres 4 à 6 et crêtes inchangés : OK
RELIEF cut_m3 = 420363.1 ; fill_m3 = 23163.5 ; cut_max = 38.2 ; fill_max = 9.1 ; changed_m2 = 37622.0
RELIEF crest_before = 304.9 ; crest_after = 304.9 ; side_drop = 0.0
VARIANTE ECARTEE cut_m3 = 2499978.1 ; cut_max = 111.4 ; crest 304.6 -> 273.1 ; stone6 = 55.3 ; stone5 = 2.7
IMAGE docs\reports\plan-haut-grand-chalet-2026-12-10.png 3510x1480
FIN plan_haut_grand_chalet  CONTROLES OK

MET_MUTATION=1 (observatoire sur l'emplacement B, terrasse arrière) :
CONTROLE C1 ... : ECHEC - OBS~emplacement Summit_B ; C5 : ECHEC ; C7 : ECHEC - pierre 5 : 23.85 m ; pierre 6 : 47.83 m
```
