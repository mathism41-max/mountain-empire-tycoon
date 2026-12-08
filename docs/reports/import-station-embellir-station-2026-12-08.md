# Import — Embellir de la station : guichet d'Émile et buvette niv. 2 (`MET_Building_Counter_Trim`, `MET_Building_Cafe_L2_Trim`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Demande du Studio Director (2026-12-08, photos du test PS5 du créateur) : habiller deux bâtiments **de la station** jugés « cubiques », avec la méthode des Trim du village (`docs/design/VILLAGE_EMBELLIR.md` §5, DEC-070) : modèles **additifs**, même pivot, 3 MeshParts visibles (`_WoodLight`, `_Snow`, `_Garland_Light`) + `_Anchor`, lumières Neon #FFB65C sans PointLight, aucun texte.

Modèles trouvés : **guichet d'Émile** = greybox du serveur (`src/server/Services/CounterService.luau`, `levelPieces`, niveaux 2 à 4 de DEC-068 ; le kit `MET_Building_TicketBooth_A` n'est pas importé) ; **buvette niv. 2** de la photo = `MET_Building_Cafe_L2` (`Config/Buildings` Cafe `lookAssets[3]`, emprise 24 × 16 : lucarne-pignon, terrasse, guirlande).

Budgets proposés (hors spec §5, à valider par le Studio Director) : **guichet 800**, **buvette 900** triangles.

Planches : `counter_trim_sheet.png` = niv. 2 **avant** / niv. 2 **après** / niv. 4 après (même angle) ; `cafe_l2_trim_sheet.png` = **avant** / **après** / 3/4 côté. Rendus Blender, pas des captures Studio.

## Fichiers

- Script : `tools/blender/model_embellir_station.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_embellir_station.py -- . [--no-render]`
- Source : `assets/blender/buildings/embellir_station.blend`
- Export : `assets/models/buildings/counter_trim.fbx` (44 Ko) → `MET_Building_Counter_Trim`
- Export : `assets/models/buildings/cafe_l2_trim.fbx` (48 Ko) → `MET_Building_Cafe_L2_Trim`
- Image de contrôle : `assets/models/buildings/counter_trim_sheet.png`
- Image de contrôle : `assets/models/buildings/cafe_l2_trim_sheet.png`
- Finition Studio : `tools/blender/finish_station_embellir_station_studio.luau` (généré, non exécuté)

## `MET_Building_Counter_Trim`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **780** (budget 800) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **13,00 × 9,00 × 14,00 studs** (3,64 × 2,52 × 3,92 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Building_Counter_Trim_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Building_Counter_Trim_Garland_Light` | 80 | Neon | #FFB65C | — |
| `MET_Building_Counter_Trim_Snow` | 128 | Snow | #F4F7FB | — |
| `MET_Building_Counter_Trim_WoodLight` | 564 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Pose : **pas de modèle de l'Art sous ce Trim** : il habille le greybox des niveaux 2 à 4 de `CounterService` (mêmes murs, même toit aux trois niveaux). Pivot = point `ground` du spot `Counter` (pied du bureau), **axes du monde** comme les pièces du greybox (aucune rotation), file côté −Z. Boîte `_Anchor` symétrique 13 × 9 × 14 : le pivot posé par `FinishImport` (centre en X/Z, bas en Y) tombe sur l'origine.
- `MET_Building_Counter_Trim_Garland_Light` : 10 ampoules sous les rampants avant, une pièce Neon #FFB65C, aucune PointLight.
- Contenu : pignons fermés en bardage à couvre-joints (le greybox est ouvert sous le toit), planches de rive sur les 4 rampants, lambrequin et épis de faîtage, poteaux d'angle et aisseliers de l'ouverture, faux jours à volets fermés et jardinières sur les 2 côtés, glaçons, congères. Rien devant l'ouverture (file, auvent et lampes des niveaux 3-4 dégagés).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `TrimOf` = "Counter".

## `MET_Building_Cafe_L2_Trim`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **878** (budget 900) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **24,27 × 17,06 × 15,94 studs** (6,80 × 4,78 × 4,46 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Building_Cafe_L2_Trim_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Building_Cafe_L2_Trim_Garland_Light` | 80 | Neon | #FFB65C | — |
| `MET_Building_Cafe_L2_Trim_Snow` | 188 | Snow | #F4F7FB | — |
| `MET_Building_Cafe_L2_Trim_WoodLight` | 602 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Pose : même pivot que `MET_Building_Cafe_L2` (buvette version 3) : boîte `_Anchor` = boîte englobante mesurée du FBX `cafe_l2.fbx` (X et profondeur), donc même centre ; le Trim reste dedans. Ne va PAS sur `MET_Building_Cafe_L1` (version 2, autre forme).
- `MET_Building_Cafe_L2_Trim_Garland_Light` : 8 ampoules de la lucarne + 2 lanternes de terrasse, une pièce Neon #FFB65C, aucune PointLight.
- Contenu : petits-bois des 2 baies (4 × 2 carreaux), linteaux enneigés, 4 jardinières (2 sur consoles), rives découpées des rampants avant, lucarne habillée (poinçon, écharpes, lambrequin, guirlande, épi), 8 abouts de chevrons, glaçons, 2 lanternes sur poteaux, chapeau de cheminée, congères.

Collisions : dossier `Colliders`, 2 Parts invisibles (LanternPostL, LanternPostR) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `TrimOf` = "MET_Building_Cafe_L2".

## Pose par le code (pour le Lead)

- **Guichet** : dans `CounterService.makeModel`, quand `level >= 2` (après `addLevelPieces`), cloner `MET_Building_Counter_Trim` et `PivotTo(CFrame.new(ground))` (pas de rotation : le greybox ignore `spot.rot`). Le Trim tient sur les 3 niveaux (mêmes murs et même toit) ; rien ne touche l'auvent, l'enseigne, les lampes ni la vitre des niveaux 3-4, ni Léa, ni le panneau « NIV. n » (9,75 studs au-dessus du bureau). Quand le kit `TicketBooth` sera importé à la place du greybox, ce Trim ne servira plus.
- La photo du créateur intitulée « guichet niv. 2 » montre des murs blancs, un auvent rouge et un soubassement : c'est l'aspect des niveaux 3-4 du greybox (le niv. 2 est une cabane de bois sans auvent). Le Trim couvre les trois.
- **Buvette** : poser le Trim au **même CFrame** que `MET_Building_Cafe_L2` quand la version 3 est affichée (`lookAssets[3]`) ; pas sur la version 2 (`Cafe_L1`). La boîte `_Anchor` reprend la boîte mesurée du FBX de la buvette (`CAFE_L2_BOX` dans la sortie du script) : si `FinishImport` a posé le pivot de `Cafe_L2` au centre de sa boîte, les deux pivots coïncident. À vérifier au premier essai dans MET_Sandbox (écart attendu < 0,05 stud).
- Ouverture : la spec Embellir ne couvre que le village ; pour ces deux bâtiments, l'achat (plaque, prix, champ de sauvegarde) est à décider par le Game & Economy Designer.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Buildings`) :
   - `FinishImport { name = "MET_Building_Counter_Trim", folder = "Buildings", x = 13, y = 9, z = 14, parts = 4 }`
   - `FinishImport { name = "MET_Building_Cafe_L2_Trim", folder = "Buildings", x = 24.27, y = 17.06, z = 15.94, parts = 4 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_station_embellir_station_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Le guichet reste un greybox de Parts : le Trim l'habille mais ne remplace pas un vrai modèle.
- Bois clair texturé (`rough_wood`, déjà envoyé) ; neige et lumières en couleurs plates.
