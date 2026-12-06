# Fiche d'import — Location de skis, niveau 1, version 3 (`MET_Building_Rental_L1_V3`)

Famille `buildings` · généré le 2026-12-07 par `tools/blender/remodel_rental_l1_v3.py` (procédure « Remodélisation réaliste », DEC-034) d'après la vignette « NIVEAU 1 (PETITE CABANE) » de la planche 31 (DEC-036). **Ne remplace rien** : `MET_Building_Rental_L1` (v1) reste en jeu jusqu'à l'accord du créateur ; `MET_Building_Rental_L1_V2` devient la base du niveau 2.

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas importé dans Studio, pas vérifié en jeu.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/buildings/rental_l1_v3.blend` (matériaux PBR de prévisualisation, textures en chemins relatifs) |
| Export | `assets/models/buildings/rental_l1_v3.fbx` (181 Ko) — aperçu `rental_l1_v3_preview.png` — comparatifs `docs/reports/location-n1/blender-vs-planche31.png`, `docs/reports/location-n1/blender-avant-apres.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/remodel_rental_l1_v3.py -- .` |
| Triangles (FBX relu) | **3402** (budget bâtiment 10000) — OK ; v1 : 1166 ; v2 (base du niveau 2) : 6166 |
| Dimensions (m) | 4,62 × 3,49 × 4,11 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 16,49 × 12,46 × 14,66 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **16,49 × 14,66 × 12,46 studs** (tolérance ± 2 %) |
| Emprise du jeu (`Config/Buildings.Rental`) | 20 × 14 studs (commune aux niveaux) — tient dans l’emprise |
| Hauteur comparée | v2 (base du niveau 2) : 16,93 studs, soit **16 %** de plus que ce niveau 1 |
| Origine | au sol, au centre de l'emprise (boîte englobante recentrée en X et Y) ; min Z = -0,000 m |
| Orientation | façade (pignon, enseigne, porte, fenêtre) côté **+Y Blender = −Z Roblox** après `FinishImport`, comme v1 et v2 ; vue de face, la porte est à droite |
| Maillages | 14 objets (un par matière), triangulés, pas d'os ; UV **à l'échelle réelle** dans le sens du fil du bois (elles dépassent 0–1) |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox (repli) | Color (repli) | SurfaceAppearance | CanCollide | Usage |
|---|---|---|---|---|---|---|
| `MET_Building_Rental_L1_V3_Accent` | 176 | Wood | #6A4630 | non (matière Roblox) | oui | **emplacement 3** (suffixe `_Accent`) : planches de rive des deux pignons (se lisent de face et depuis la caméra de construction) |
| `MET_Building_Rental_L1_V3_Glass` | 12 | SmoothPlastic | #FFB65C | non (matière Roblox) | non | vitre chaude de la fenêtre (#FFB65C ; Neon la nuit, côté jeu) |
| `MET_Building_Rental_L1_V3_Iron` | 210 | Metal | #2A2D33 | non (matière Roblox) | oui | potence et cage de la lanterne, poignée, pentures, clous de l'enseigne |
| `MET_Building_Rental_L1_V3_Light` | 12 | Neon | #FFB65C | non (matière Roblox) | non | lanterne murale |
| `MET_Building_Rental_L1_V3_PisteBlue` | 96 | SmoothPlastic | #2F6FD6 | non (matière Roblox) | oui | paire de skis bleus (à gauche de la fenêtre) |
| `MET_Building_Rental_L1_V3_PisteRed` | 96 | SmoothPlastic | #D63A3A | non (matière Roblox) | oui | paire de skis rouges (contre le mur de droite) |
| `MET_Building_Rental_L1_V3_Primary` | 108 | Wood | #5A3B26 | non (matière Roblox) | oui | **emplacement 1** (suffixe `_Primary`) : vantail de la porte (planches, traverses, écharpe) |
| `MET_Building_Rental_L1_V3_Red` | 12 | SmoothPlastic | #C8282E | oui (`rough_wood`) — images de WoodLight | oui | enseigne SEULE (planche de bois, DEC-037 ; cible du SurfaceGui « Location ») |
| `MET_Building_Rental_L1_V3_Secondary` | 252 | Wood | #8A6446 | non (matière Roblox) | oui | **emplacement 2** (suffixe `_Secondary`) : dormant et croisillon de la fenêtre, chambranles et appui, chambranle et linteau de porte |
| `MET_Building_Rental_L1_V3_Snow` | 436 | Snow | #F4F7FB | non (matière Roblox) | non | neige des pans (corniche arrondie), faîtière, appui, linteau, congère devant la façade |
| `MET_Building_Rental_L1_V3_SnowShade` | 272 | Snow | #C9D6EA | non (matière Roblox) | non | congères au pied des murs, glaçons |
| `MET_Building_Rental_L1_V3_Stone` | 88 | Cobblestone | #8C8C88 | oui (`rustic_stone_wall_02`) | oui | soubassement discret (18 cm) et pierre de seuil |
| `MET_Building_Rental_L1_V3_WoodDark` | 236 | WoodPlanks | #6B4528 | oui (`wood_plank_wall`) | oui | murs en planches horizontales larges (≈ 21 cm), pignons en planches verticales, voligeage |
| `MET_Building_Rental_L1_V3_WoodLight` | 1396 | Wood | #8A5A34 | oui (`rough_wood`) | oui | poteaux d'angle, sablières, pannes et faîtage apparents, consoles, chevrons, planches d'égout, skis anciens |

## SurfaceAppearance : **aucun nouvel envoi d'image**

Les 9 images sont celles de la v2, déjà sur Roblox (envoi en `assetType "Image"`, voir `rental_l1_v2_FICHE.md`). Seule la répétition change, et elle est portée par les UV du FBX : planches de ≈ 21 cm (11 par répétition de 2,33 m) au lieu de 14 cm sur la v2, plus rustiques comme sur la planche 31. `finish_rental_l1_v3_studio.luau` crée les 4 SurfaceAppearance avec ces IDs.

| MeshPart | ColorMap | NormalMap (OpenGL) | RoughnessMap | 1 répétition | Densité |
|---|---|---|---|---|---|
| `MET_Building_Rental_L1_V3_WoodDark` | 117065670730789 | 112264497717864 | 74853260293236 | 2,330 m = 8,32 studs | 439 px/m |
| `MET_Building_Rental_L1_V3_WoodLight` | 74725062607424 | 137362725913208 | 76947827820908 | 0,500 m = 1,79 studs | 2048 px/m |
| `MET_Building_Rental_L1_V3_Stone` | 130650596302026 | 133584089845373 | 82038028687924 | 1,500 m = 5,36 studs | 683 px/m |
| `MET_Building_Rental_L1_V3_Red` | 74725062607424 | 137362725913208 | 76947827820908 | 0,500 m = 1,79 studs | 2048 px/m |

Pas de MetalnessMap (bois et pierre, métal = 0), pas de carte d'occlusion (rien de cuit dans la couleur). Fichiers : `assets/textures/polyhaven/<id>/<id>_<carte>_1k_met.png` (lus, non réécrits par ce script).

## Couleurs personnalisables (`Config/Customization.Recolorable.Rental = true`)

- Murs, charpente et pierre sont texturés (une ColorMap masque `Color`) : ils ne se recolorent pas. Les 3 emplacements vont donc sur des pièces **sans texture**, en matière Roblox `Wood`, nommées pour `CustomizeRules.SlotOfName` : `_Primary` = porte, `_Secondary` = encadrements, `_Accent` = planches de rive.
- Couleurs d'origine (indice 0), bois naturels : porte #5A3B26, encadrements #8A6446, rives #6A4630. Une porte peinte (rouge, vert sapin, bleu) est un classique des cabanes alpines.
- Greybox actuel : 1 = murs, 2 = porte, 3 = enseigne. Changement pour le joueur : à valider par le créateur (voir rapport).

## Collisions

- Pièces solides (WoodDark, WoodLight, Stone, Red, Primary, Secondary, Accent, Iron, PisteBlue, PisteRed) : **CollisionFidelity = Default** (une MeshPart par matière regroupe des éléments éloignés ; une boîte englobante bloquerait les abords). Décor (Snow, SnowShade, Glass, Light) : CanCollide = false. Posé par `finish_rental_l1_v3_studio.luau`.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings`, pas sur le maillage.

## Checklist d'import (Studio Director, DEC-025, dans MET_Sandbox uniquement)

1. Envoyer le `.fbx` (un seul envoi), `insert_asset`, « Fusionner » décoché.
2. `FinishImport` avec `{ name = "MET_Building_Rental_L1_V3", folder = "Buildings", x = 16.49, y = 14.66, z = 12.46, parts = 14 }`.
3. Sélectionner le Model rangé, coller `tools/blender/finish_rental_l1_v3_studio.luau` (zones recolorables, collisions, 4 SurfaceAppearance).
4. Captures `Lighting.LightingStyle = Realistic`, qualité haute **et** basse, à côté de la v1 et de la v2, même angle 3/4 avant, avec un avatar.
5. Contrôler : planches horizontales larges et continues d'un mur à l'autre, pignon en planches **verticales**, enseigne (face Front de `_Red` côté façade) prête pour le SurfaceGui « Location », porte à 7 studs, recoloration des 3 zones (`PaletteScreen`).
6. Ne remplacer la v1 dans le jeu qu'après accord du créateur ; garder la v1.

## Notes

- Référence : planche du créateur `assets/references/objets/31_location-3-niveaux.jpg`, vignette du niveau 1 (image générée, **référence seulement** : rien n'en est copié). Enseigne : planche de bois nue ; le texte « Location » (jamais « SKI RENTAL », jamais de marque, DEC-036) est posé par le jeu (SurfaceGui).
- Forme : cabane trapue à pignon en façade, soubassement de pierre discret (18 cm), poteaux d'angle, murs en planches horizontales larges, sablières saillantes, pignons en planches verticales, toit à deux pans de 35° à chevrons apparents, faîtage et deux pannes qui traversent le pignon avec consoles et jambe de force, neige épaisse en corniche avec faîtière et glaçons, fenêtre à 4 carreaux éclairée, porte en planches à traverses et écharpe, lanterne à potence, trois paires de skis (bleus, anciens en bois, rouges) posées contre les murs, pierre de seuil.
- Proportions : la planche montre une cabane plus grande que l'avatar ne le justifie ; elle est réduite pour laisser la **montée de niveau se lire** (niveau 2 plus haut et plus large) tout en gardant porte de 7 studs et emprise 20 × 14.

## Repères (mètres, repère Blender ; studs = m / 0,28)

- `porte` : porte en planches, centre x = -0.62 m (à droite vue de face), seuil z = 0.18 m, 0.88 × 1.96 m (≈ 7.0 studs)
- `enseigne` : MeshPart `MET_Building_Rental_L1_V3_Red` seule : planche 1.20 × 0.34 m sur le pignon, face avant (+Y Blender = façade −Z Roblox) à z = 2.58–2.92 m ; cible du SurfaceGui « Location » (texte non modélisé)
- `toit` : deux pans de 35°, faîtage selon la profondeur (pignon en façade), débords : égouts 0.38 m, pignon avant 0.55 m, arrière 0.30 m

## Import dans MET_Sandbox (Studio Director, 2026-12-07)

Accord du créateur le 2026-12-07 (« Je valide oui ») : import, et zones recolorables porte (1), encadrements (2), planches de rive (3) au lieu de murs, porte, enseigne.
- Modèle envoyé : asset **82781857640983** ; `FinishImport` : 14 MeshParts, taille 16,48 × 14,66 × 12,46 (facteur 3,571, lien de package retiré), rangé à `ReplicatedStorage.MET_Assets.Buildings.MET_Building_Rental_L1_V3`.
- Finition (contenu de `finish_rental_l1_v3_studio.luau`) : 14 MeshParts, 4 SurfaceAppearance avec les images de la v2 (aucun nouvel envoi).
- Copie dans `Workspace.MET_TestCompare` à x −1276 (v1 à −1250, v2 à −1224). Captures : `docs/reports/location-n1/studio-qualite-haute.jpg`, `studio-qualite-basse.jpg`, `studio-trois-versions-qualite-haute.jpg`. Pas d'avatar sur les captures (mode Édition).
- Statut : **importé dans Studio**. Pas encore vérifié en jeu : le niveau 1 de la location pointe encore vers la v1 (à faire par le Lead, avec le SurfaceGui « Location » et la nouvelle correspondance des zones recolorables).
- Place sauvegardée (version 107).
