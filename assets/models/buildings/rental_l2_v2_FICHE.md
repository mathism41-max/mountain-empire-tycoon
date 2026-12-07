# Fiche d'import — Location de skis, niveau 2 (`MET_Building_Rental_L2_V2`)

Famille `buildings` · généré le 2026-12-07 par `tools/blender/remodel_rental_l2.py` (procédure « Remodélisation réaliste », DEC-034) d'après la vignette « NIVEAU 2 (CHALET MOYEN) » de la planche 31 (DEC-036), sur la base de la v2 (`MET_Building_Rental_L1_V2`, planche 09). **Ne remplace rien** : `MET_Building_Rental_L2` (kit, déjà importé, ID 79679771754229) reste en place ; d'où le suffixe `_V2` ; la v2 d'origine reste intacte.

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas importé dans Studio, pas vérifié en jeu.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/buildings/rental_l2_v2.blend` (matériaux PBR de prévisualisation, textures en chemins relatifs) |
| Export | `assets/models/buildings/rental_l2_v2.fbx` (336 Ko) — aperçu `rental_l2_v2_preview.png` — comparatifs `docs/reports/location-n2/blender-vs-planche31.png`, `docs/reports/location-n2/blender-niveaux-1-2.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/remodel_rental_l2.py -- .` |
| Triangles (FBX relu) | **7692** (budget bâtiment 10000) — OK ; niveau 1 V3 : 3402 ; v2 d'origine : 6166 |
| Dimensions (m) | 5,51 × 3,89 × 4,99 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 19,68 × 13,90 × 17,82 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **19,68 × 17,82 × 13,90 studs** (tolérance ± 2 %) |
| Emprise du jeu (`Config/Buildings.Rental`) | 20 × 14 studs (commune aux niveaux) — tient dans l’emprise ; v2 d'origine : 19,79 × 13,82 |
| Hauteur comparée | niveau 1 V3 : 14,66 studs, soit **+22 %** pour ce niveau 2 (Art Bible §22 : 15 à 25 %) ; v2 d'origine : 16,93 studs |
| Origine | au sol, au centre de l'emprise (boîte englobante recentrée en X et Y) ; min Z = -0,000 m |
| Orientation | façade (pignon, enseigne, porte) côté **+Y Blender = −Z Roblox** après `FinishImport`, comme v1, v2 et V3 ; vue de face, le guichet est sur le mur de gauche |
| Maillages | 16 objets (un par matière), triangulés, pas d'os ; UV **à l'échelle réelle** dans le sens du fil du bois (elles dépassent 0–1) |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox (repli) | Color (repli) | SurfaceAppearance | CanCollide | Usage |
|---|---|---|---|---|---|---|
| `MET_Building_Rental_L2_V2_Accent` | 176 | Wood | #6A4630 | non (matière Roblox) | oui | **emplacement 3** (suffixe `_Accent`) : planches de rive des deux pignons |
| `MET_Building_Rental_L2_V2_Fir` | 320 | Grass | #1F3B2D | non (matière Roblox) | non | 4 couronnes de sapin |
| `MET_Building_Rental_L2_V2_Glass` | 96 | SmoothPlastic | #FFB65C | non (matière Roblox) | non | vitres chaudes (#FFB65C), lanterne, plafonnier du guichet (Neon la nuit, côté jeu) |
| `MET_Building_Rental_L2_V2_Iron` | 434 | Metal | #2A2D33 | non (matière Roblox) | oui | gouttières, descentes et colliers, lanterne, poignée, clous des enseignes, attache des skis croisés |
| `MET_Building_Rental_L2_V2_PisteBlack` | 228 | SmoothPlastic | #1A1A1A | non (matière Roblox) | oui | skis noirs, chaussures sur les étagères du guichet, deux ardoises |
| `MET_Building_Rental_L2_V2_PisteBlue` | 204 | SmoothPlastic | #2F6FD6 | non (matière Roblox) | oui | skis bleus (râteliers, guichet) |
| `MET_Building_Rental_L2_V2_PisteRed` | 408 | SmoothPlastic | #D63A3A | non (matière Roblox) | oui | skis rouges (râteliers, guichet), nœuds des couronnes |
| `MET_Building_Rental_L2_V2_Primary` | 118 | Wood | #5A3B26 | non (matière Roblox) | oui | **emplacement 1** (suffixe `_Primary`) : vantail de la porte (montants, traverses, panneaux, petits bois) |
| `MET_Building_Rental_L2_V2_Red` | 12 | Wood | #8A6446 | oui (`rough_wood`) — images de WoodLight | oui | enseigne principale SEULE (planche de bois sur le pignon, DEC-037 ; cible du SurfaceGui « Location ») |
| `MET_Building_Rental_L2_V2_Secondary` | 916 | Wood | #8A6446 | non (matière Roblox) | oui | **emplacement 2** (suffixe `_Secondary`) : dormants, petits bois, chambranles et appuis des 5 fenêtres, chambranle de porte, chambranle du guichet |
| `MET_Building_Rental_L2_V2_SignSide` | 12 | Wood | #8A6446 | oui (`rough_wood`) — images de WoodLight | oui | seconde enseigne SEULE (planche de bois au-dessus du guichet ; second SurfaceGui « Location » possible) |
| `MET_Building_Rental_L2_V2_Snow` | 1096 | Snow | #F4F7FB | non (matière Roblox) | non | neige des pans (corniche arrondie), faîtière, rebords de la ceinture, appuis, linteaux, enseigne, cheminée, plaques au sol |
| `MET_Building_Rental_L2_V2_SnowShade` | 292 | Snow | #C9D6EA | non (matière Roblox) | non | congères au pied des murs, glaçons sous les gouttières |
| `MET_Building_Rental_L2_V2_Stone` | 396 | Cobblestone | #8C8C88 | oui (`rustic_stone_wall_02`) | oui | rez-de-chaussée entier en pierre (murs de 30 cm), marche, cheminée |
| `MET_Building_Rental_L2_V2_WoodDark` | 576 | WoodPlanks | #6B4528 | oui (`wood_plank_wall`) | oui | murets de l'étage en planches horizontales (≈ 14 cm, comme la v2), pignons en planches verticales, voligeage, habillage sous le comptoir, intérieur du guichet, plaques du guichet |
| `MET_Building_Rental_L2_V2_WoodLight` | 2408 | Wood | #8A5A34 | oui (`rough_wood`) | oui | ceinture sur la pierre, sablières, faîtage et pannes, chevrons, consoles, linteaux, comptoir et étagères, râteliers, skis anciens croisés, cadres des ardoises |

## SurfaceAppearance : **aucun nouvel envoi d'image**

Les 9 images sont celles de la v2, déjà sur Roblox (envoi en `assetType "Image"`, voir `rental_l1_v2_FICHE.md`), avec la même répétition que la v2 (planches de 14 cm). `finish_rental_l2_v2_studio.luau` crée les 5 SurfaceAppearance.

| MeshPart | ColorMap | NormalMap (OpenGL) | RoughnessMap | 1 répétition | Densité |
|---|---|---|---|---|---|
| `MET_Building_Rental_L2_V2_WoodDark` | 117065670730789 | 112264497717864 | 74853260293236 | 1,553 m = 5,55 studs | 659 px/m |
| `MET_Building_Rental_L2_V2_WoodLight` | 74725062607424 | 137362725913208 | 76947827820908 | 0,500 m = 1,79 studs | 2048 px/m |
| `MET_Building_Rental_L2_V2_Stone` | 130650596302026 | 133584089845373 | 82038028687924 | 1,500 m = 5,36 studs | 683 px/m |
| `MET_Building_Rental_L2_V2_Red` | 74725062607424 | 137362725913208 | 76947827820908 | 0,500 m = 1,79 studs | 2048 px/m |
| `MET_Building_Rental_L2_V2_SignSide` | 74725062607424 | 137362725913208 | 76947827820908 | 0,500 m = 1,79 studs | 2048 px/m |

Pas de MetalnessMap (bois et pierre, métal = 0), pas de carte d'occlusion (rien de cuit dans la couleur). Fichiers : `assets/textures/polyhaven/<id>/<id>_<carte>_1k_met.png` (lus, non réécrits par ce script).

## Couleurs personnalisables (`Config/Customization.Recolorable.Rental = true`)

- Même principe que le niveau 1 V3 (à confirmer par le créateur) : murs, charpente et pierre sont texturés et ne se recolorent pas ; les 3 emplacements vont sur des pièces **sans texture**, en matière Roblox `Wood` : `_Primary` = porte, `_Secondary` = encadrements (fenêtres, porte, guichet), `_Accent` = planches de rive.
- Couleurs d'origine (indice 0) : porte #5A3B26, encadrements #8A6446, rives #6A4630.

## Collisions

- Pièces solides (WoodDark, WoodLight, Stone, Red, SignSide, Primary, Secondary, Accent, Iron, skis) : **CollisionFidelity = Default**. Décor (Snow, SnowShade, Glass, Fir) : CanCollide = false. Posé par `finish_rental_l2_v2_studio.luau`.
- Le guichet est une niche de 55 cm (pas d'intérieur praticable) ; le jeu teste les chevauchements sur l'emprise de `Config/Buildings`.

## Checklist d'import (Studio Director, DEC-025, dans MET_Sandbox uniquement)

1. Envoyer le `.fbx` (un seul envoi), `insert_asset`, « Fusionner » décoché.
2. `FinishImport` avec `{ name = "MET_Building_Rental_L2_V2", folder = "Buildings", x = 19.68, y = 17.82, z = 13.90, parts = 16 }`.
3. Sélectionner le Model rangé, coller `tools/blender/finish_rental_l2_v2_studio.luau` (zones recolorables, enseignes, collisions, 5 SurfaceAppearance).
4. Captures `Lighting.LightingStyle = Realistic`, qualité haute **et** basse, à côté du niveau 1 V3 et de la v2, même angle 3/4 avant côté guichet, avec un avatar.
5. Contrôler : pierre continue d'un bloc à l'autre, planches verticales au pignon, enseigne principale (face Front de `_Red`) et seconde enseigne (`_SignSide`, face à confirmer, Left attendue) prêtes pour le SurfaceGui « Location », porte à 7 studs, comptoir à hauteur d'avatar, recoloration des 3 zones (`PaletteScreen`).
6. Ne brancher ce modèle sur le niveau 2 du jeu qu'après accord du créateur ; garder `MET_Building_Rental_L2` (kit) et la v2.

## Notes

- Référence : planche du créateur `assets/references/objets/31_location-3-niveaux.jpg`, vignette du niveau 2 (image générée, **référence seulement** : rien n'en est copié). Enseignes : planches de bois nues ; « ALPIKA LOCATION » de la planche n'est **pas** reproduit (DEC-036 : « Location », jamais de marque), le texte est posé par le jeu (SurfaceGui).
- Repris de la v2 : corps 4,30 × 2,95 m, débords, pignon en façade, charpente à pannes et consoles, cheminée en pierre, textures et densité des planches, profil des skis. Retiré : fanions (absents de la planche 31), vitrines et porte vitrée double. Ajouté d'après la planche 31 : rez-de-chaussée en pierre, ceinture en bois enneigée, guichet ouvert avec comptoir, seconde enseigne, skis croisés et deux fenêtres chaudes au pignon, couronnes, gouttières et descentes, deux râteliers à tréteaux, ardoises.
- Toit à 30° (33° sur la v2, pente de la planche 31) sur des murets d'étage plus hauts, pour loger les fenêtres de pignon et dégager la seconde enseigne sous l'égout ; profondeur du corps portée à 3,10 m (2,95 sur la v2) en réduisant les débords, pour allonger le mur du guichet comme sur la planche, dans la même emprise.

## Repères (mètres, repère Blender ; studs = m / 0,28)

- `porte` : porte à petits carreaux, centre x = -0.20 m (à droite du centre vue de face), seuil z = 0.12 m, 0.90 × 1.96 m (≈ 7.0 studs)
- `enseigne` : MeshPart `MET_Building_Rental_L2_V2_Red` seule : planche 1.80 × 0.34 m sur le pignon, face avant (+Y Blender = façade −Z Roblox) à z = 2.52–2.86 m ; cible du SurfaceGui « Location » (texte non modélisé)
- `enseigne_2` : MeshPart `MET_Building_Rental_L2_V2_SignSide` seule : planche 1,48 × 0,30 m sur le muret +X Blender (= face Left du modèle dans Roblox après le demi-tour de FinishImport, à vérifier à l'import), z = 2,52–2,82 m, au-dessus du guichet ; second SurfaceGui « Location » possible
- `guichet` : mur +X Blender, ouverture y = -0.58 à 1.00 m, comptoir à z = 1.02 m (≈ 3.6 studs), haut 2.05 m
- `toit` : deux pans de 30°, faîtage selon la profondeur (pignon en façade), débords : égouts 0.34 m, pignon avant 0.50 m, arrière 0.22 m

## Import dans MET_Sandbox (Studio Director, 2026-12-07)

Accord du créateur le 2026-12-07 (« Oui la 1 on garde la texture ») : import, zones recolorables comme la V3 (porte, encadrements, rives), pierre `rustic_stone_wall_02` gardée.
- Modèle envoyé : asset **94459844121951** ; `FinishImport` : 16 MeshParts, taille 19,68 × 17,82 × 13,90 (facteur 3,5702, lien de package retiré), rangé à `ReplicatedStorage.MET_Assets.Buildings.MET_Building_Rental_L2_V2`.
- Finition (contenu de `finish_rental_l2_v2_studio.luau`) : 16 MeshParts, 5 SurfaceAppearance (images de la v2, aucun nouvel envoi).
- Faces des enseignes mesurées : les pièces sont tournées d'un demi-tour par rapport au Model. `_SignSide` (côté guichet, +X du Model) : face **Left**, comme prévu. `_Red` (façade, −Z du Model) : face **Back**, pas Front (même chose pour `_Red` de la V3).
- Copie dans `Workspace.MET_TestCompare` à (−1312 ; −1690). Captures : `docs/reports/location-n2/studio-qualite-haute.jpg`, `studio-qualite-basse.jpg`.
- Statut : **importé dans Studio**, pas encore branché dans le jeu (Lead). Place sauvegardée.
