# Grand chalet du sommet — fiche commune du lot GC1 (blocs 1 à 3, échafaudage, tas)

Généré le 2026-12-07 par `tools/blender/model_summit_chalet.py` (Blender 5.3 headless). Spec : `docs/design/GRAND_CHALET.md` v1.0 (§1.1, §1.3, §6). Références : planches 74 (version finale), 75 (6 étapes), 76 (intérieur), 55 (mobilier). Aucun texte ni aucune marque dans les modèles (le nom des planches n'apparaît nulle part).

Statut : **généré, exporté, FBX relus dans Blender**. **Rien n'est importé dans Studio.**

## Fichiers

- Source unique : `assets/blender/buildings/summit_chalet.blend` (une collection par modèle ; `Poses_temporaires` : copies placées des échafaudages et des tas ; `Plan_Blocs_04_a_11` : volumes des blocs à venir et repères ; `Reference_Lea_5_6_studs` : Léa pour l'échelle). Les matériaux du `.blend` portent les textures PBR ; les FBX gardent les matériaux simples du kit (le 3D Importer ne garde pas les couleurs).
- Planche de contrôle : `assets/models/buildings/summit_chalet_sheet.png` (ligne 1 : états 1, 2, 3, même angle ; ligne 2 : 3/4 avec Léa (5,6 studs) au pied des marches, intérieur du hall avec l'escalier, volumes des blocs 4 à 11 en filaire (bleu : gros œuvre, orange : aménagements, rouge : repères)).
- Finition Studio : `tools/blender/finish_summit_chalet_studio.luau` ; palette : `tools/blender/apply_palette_studio.luau` (régénéré : clé `Anchor`, blocs du chalet dans `NO_COLLIDE`).

## Bilan mesuré (FBX relus)

| Modèle | Triangles / budget | MeshParts / plafond | Géométrie visible (studs, X × Z × Y Blender) | Contrôles |
|---|---|---|---|---|
| `MET_SummitChalet_01_Foundation` | 2468 / 2500 | 4 / 8 | 47,00 × 36,70 × 6,50 | OK |
| `MET_SummitChalet_02_Frame` | 4328 / 4500 | 4 / 14 | 47,23 × 36,80 × 39,54 | OK |
| `MET_SummitChalet_03_Ground` | 4449 / 5500 | 11 / 16 | 44,90 × 34,91 × 19,14 | OK |
| `MET_SummitChalet_Scaffold_A` | 480 / 500 | 3 / 3 | 8,00 × 3,64 × 20,00 | OK |
| `MET_SummitChalet_Piles_A` | 336 / 400 | 2 / 2 | 8,59 × 6,85 × 2,42 | OK |
| `MET_SummitChalet_Piles_B` | 384 / 400 | 2 / 2 | 7,83 × 6,00 × 2,77 | OK |

Blocs 1 à 3 : **11245 triangles** sur les 30 000 de l'extérieur (§6.2). Temporaires : 4 échafaudages + 2 tas = 2640 triangles (plafond 2 800).

## Repère commun et import

- Origine de tous les blocs : centre de l'emprise 64 × 48, au sol de la plateforme ; façade vers **−Z Roblox** (+Y Blender). Le code pose tous les blocs au même CFrame.
- Le 3D Importer et `FinishImport` posent le pivot au centre de la boîte englobante : chaque bloc porte donc un repère `<Bloc>_Anchor` (2 micro-tétraèdres de 0,08 stud aux coins (−32 ; 0 ; 24) et (32 ; 48 ; −24) en Roblox) qui donne à **tous les blocs la même boîte, 64 × 48 × 48 studs**. `FinishImport` avec `x = 64, y = 48, z = 48` donne alors le même pivot (l'origine) et la même échelle à chaque bloc, sans calcul de décalage.
- Le repère est rendu invisible (Transparency 1, sans ombre ni collision) par `finish_summit_chalet_studio.luau`. Sans la finition, il reste deux points de 2 cm, invisibles en pratique.

## Textures (SurfaceAppearance, aucun nouvel envoi)

| Pièce | Images (Poly Haven CC0, copies `_met`) | 1 image = | IDs Roblox (couleur / normale / rugosité) |
|---|---|---|---|
| `_WoodDark` | `assets/textures/polyhaven/wood_plank_wall/wood_plank_wall_*_1k_met.png` | 2,33 m = 8,32 studs | 117065670730789 / 112264497717864 / 74853260293236 |
| `_WoodLight` | `assets/textures/polyhaven/rough_wood/rough_wood_*_1k_met.png` | 1,00 m = 3,57 studs | 74725062607424 / 137362725913208 / 76947827820908 |
| `_Stone` | `assets/textures/polyhaven/rustic_stone_wall_02/rustic_stone_wall_02_*_1k_met.png` | 1,50 m = 5,36 studs | 130650596302026 / 133584089845373 / 82038028687924 |

- UV à l'échelle réelle, **dans le sens du fil** : pour chaque face, l'axe du fil est celui de la pièce (poutre, chevron, madrier, planche) projeté sur la face ; les planches de `wood_plank_wall` suivent U (madriers horizontaux, lames du plancher selon X), le fil de `rough_wood` suit V (poteaux, poutres, chevrons, cadres). La pierre est en projection boîte (1,5 m). Les UV sont en coordonnées du chalet : la pierre et les madriers se raccordent d'un bloc à l'autre sans couture.
- Le reste garde une matière Roblox (palette §20) : béton de la dalle, neige, fer, vitres, sapins, écorce.

## Choix faits (à relire par le Studio Director)

- **Niveaux** : soubassement de pierre 0 → 9 (dalle intérieure à 1,5 ; perron et 2 marches) ; plancher du 1er niveau de bois à 10 (solives apparentes depuis le hall) ; murs en madriers 10 → 20 ; ceinture 20 → 21 ; étage 21 → 29. Nef centrale de 26 de large (pignon en façade, toit à 32°, faîtage des chevrons à 43) entre deux ailes de 9 plus basses (toits à 32°, faîtage selon la profondeur) : c'est la silhouette de la planche 74 (grand pignon central à baie, toits des ailes en contrebas, deux cheminées).
- **Visite dès le bloc 3** : on entre par la porte du porche (vantaux ouverts à plat contre le mur intérieur, passage de 5 studs), on traverse le hall du soubassement (hauteur libre 7,5) et un escalier droit de 17 marches monte au 1er niveau de bois, la future pièce du salon (bloc 9, double hauteur 10 → 31). La trémie est prévue dans le plancher du bloc 2 ; un garde-corps la borde au bloc 3. Intérieur nu : planchers, une lanterne pendue dans le hall.
- **Fenêtres** : cadres et petits bois des fenêtres cintrées du soubassement au bloc 2 (sans vitre : chantier), vitres chaudes au bloc 3 (« le chalet s'allume »). Les vitres n'ont **qu'une face, tournée vers l'extérieur** : chaudes (#FFB65C) vues du dehors, transparentes vues du dedans (on voit la montagne). Les petits bois empêchent de passer.
- **Grande baie** : au bloc 3, le bas de la baie (entre les montants ±3 et ±9 posés au bloc 2) est déjà vitré au-dessus du toit du porche (allège en madriers, vitrage 15,7 → 20) ; le bloc 10 vitrera l'étage et le pignon (21 → 42), sans rien remplacer. Jusque-là, le pignon reste une charpente ouverte, comme sur la planche 75.
- **Collisions** : Parts simples (voir chaque fiche) plutôt que la décomposition convexe des maillages, qui risque de boucher la porte ou de rendre l'escalier inégal. La rampe de l'escalier suit le nez des marches (pente 25,9°).
- **Tas** : la spec nomme un seul modèle `Piles_A` pour deux tas de 8 × 6 × 3 ; livrés en **deux** modèles, `MET_SummitChalet_Piles_A` (pierres de taille sur palettes) et `MET_SummitChalet_Piles_B` (rondins), 2 MeshParts chacun.

## Contrôles réellement faits dans Blender

- Passage d'un avatar (rayons horizontaux de 0,2 à 5,4 studs de haut, à ±1 à 1,6 stud de l'axe) : dehors → marches → porte → hall → bas de l'escalier → montée → plancher du 1er niveau : **42 rayons, 0 obstacle(s)**.
- Faces : chaque îlot fermé a un volume signé positif (voir chaque fiche).
- Relecture des FBX : triangles et dimensions identiques à la source, rien sous le sol, boîte de 64 × 48 × 48 studs pour les 3 blocs.
- **Non vérifié** : import dans Studio, rendu en qualité haute et basse, collisions et marche réelle dans Roblox, performance.

## Plan d'ensemble des blocs 4 à 11 (pour que tout s'emboîte sans reprise)

Repère Roblox du chalet, studs (x ; y ; z), façade vers −Z. Volumes posés en filaire dans la collection `Plan_Blocs_04_a_11` du `.blend` et sur la planche.

| Bloc | Volume réservé | Appuis déjà posés |
|---|---|---|
| 4 Terrasse et belvédère | deux ailes de terrasse x de ±8,5 à ±30, z de −24 à −10, platelage à y = 1,5 (niveau du perron) ; belvédère à gauche, x de −30 à −22, z de −24 à −18 | perron et marches (bloc 1) au centre : la bande x de −8,5 à 8,5 devant les marches reste libre (plaques P1 et P2) |
| 5 Étages et balcons | murs de l'étage 21 → 29 entre les poteaux du bloc 2 ; murs de combles de la nef 30 → 33 ; balcons de façade des ailes à y = 10 et 21 (saillie 3) ; balcons latéraux à l'avant des côtés (z de −8,8 à −2,6) | poteaux, ceinture, sablières (bloc 2) |
| 6 Toit enneigé | nef : pans de x = ±14,6 (égout ≈ 33) au faîtage ≈ 44,6, débords z de −13,6 à 23,6 ; ailes : x de ±13 à ±23,8, faîtage ≈ 34,6 à x = ±17,7, z de −11,8 à 21,8 | pannes et chevrons (bloc 2) |
| 7 Bain nordique | x de 17 à 29, z de −22,5 à −12,5, sur la terrasse de droite | — |
| 8 Cheminées | 5 × 5 en (±18,5 ; z = 9), de y ≈ 31 à **48** (haut maximal de la spec) | chevrons des ailes interrompus autour des souches (bloc 2) |
| 9 Salon | x de −20 à 20, z de −8 à 18, y de 10 à 31 ; cheminées adossées aux murs latéraux (z de 6,5 à 11,5) | plancher, poteaux du salon en (±13 ; z = 5), murs latéraux pleins au droit des foyers (bloc 3) |
| 10 Baie et lumières | x de −9 à 9, sur la façade z = −10, y de 21 à 42 (étage et pignon) | montants ±3 et ±9 jusqu'aux arbalétriers, entrait de pignon (bloc 2) ; bas de baie vitré (bloc 3) |
| 11 Mezzanine et suite | x de −20 à 20, z de 4 à 18, plancher à y = 21 | ceinture et poteaux (bloc 2) |

Repères nommés prévus (Attachments posés plus tard par la finition des blocs concernés ; aucun ne tombe dans les blocs 1 à 3) :

- `Smoke_1` : (-18,50 ; 48,00 ; 9,00)
- `Smoke_2` : (18,50 ; 48,00 ; 9,00)
- `Steam` : (23,00 ; 5,00 ; -17,50)
- `Hearth` : (-19,00 ; 11,00 ; 9,00)

Points proposés au Lead (à confirmer avec la géométrie du terrain) :
- Plaques 8 × 8 : **P1** centrée en (−4 ; 0 ; −20), **P2** en (4 ; 0 ; −20), devant les marches, jamais couvertes par la terrasse ni par un échafaudage.
- Point d'apparition « Sommet » : (0 ; 0 ; −22), face au porche ; « Intérieur » éventuel : (0 ; 10 ; 0) sur le plancher du 1er niveau.

