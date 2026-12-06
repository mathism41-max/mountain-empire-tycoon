# Fiche d'import — Dameuse réaliste (`MET_Vehicle_Groomer_A`)

Lot **B** (Art Bible §26 bis, idée 3) · famille `vehicles` · généré le 2026-12-07 par `tools/blender/model_groomer_v1.py` (procédure « Remodélisation réaliste », DEC-034), d'après la planche du créateur `assets/references/objets/01_dameuse.png`. Remplacera le greybox construit en code (`BuildingModels.luau`, `buildGroomer`) **après accord du créateur** ; le greybox reste le repli tant que le modèle n'est pas rangé dans `MET_Assets`.

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas importé dans Studio, pas vérifié en jeu.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/vehicles/groomer.blend` (matériaux de prévisualisation, texture en chemins relatifs) |
| Export | `assets/models/vehicles/groomer.fbx` (284 Ko) — aperçu `groomer_preview.png` — comparatifs `docs/reports/dameuse-test/blender-vs-planche01.png`, `docs/reports/dameuse-test/blender-avant-apres.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/model_groomer_v1.py -- .` |
| Triangles (FBX relu) | **7662** (budget proposé 8000, voir « Budget ») — OK ; greybox : 13 Parts |
| Dimensions (m) | 3,81 × 7,15 × 3,11 (largeur X × longueur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 13,60 × 25,54 × 11,11 |
| **Size attendue dans Studio** (X, Y hauteur, Z longueur) | **13,60 × 11,11 × 25,54 studs** (tolérance ± 2 %) |
| Emprise comparée au greybox | largeur 13,60 / 13,0 studs (+4,6 %), longueur 25,54 / 23,5 (+8,7 %), hauteur 11,11 / 11,6 (−4,2 %) — tolérance demandée ± 10 % |
| Garage (`Config/Buildings`, 20 × 28 studs, dameuse garée en (0 ; 0,6 ; −0,5)) | passage latéral 3,20 studs de chaque côté (greybox : 3,5 ; la lame basse dépasse, chenilles et garde-boue laissent 4,50) ; longueur 25,54 dans 28 (fraise à 0,73 stud du mur du fond) |
| Origine | au sol, au centre de la boîte englobante (X et Y recentrés) ; min Z = -0,000 m |
| Orientation | **avant (lame) côté +Y Blender = −Z Roblox** après `FinishImport` (demi-tour du kit) ; fraise vers +Z Roblox |
| Maillages | 9 objets (un par matière), triangulés, pas d'os, pas d'animation, pas de pièce mobile ; UV **à l'échelle réelle** (projection face par face, 1 répétition = 2,5 m sur `_Iron`) |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | SurfaceAppearance | CanCollide (garée) | Usage |
|---|---|---|---|---|---|---|
| `MET_Vehicle_Groomer_A_Accent` | 700 | Metal | #3A3E44 | non (matière Roblox) | oui, Default | **emplacement 3** (suffixe `_Accent`) : lame (moule concave, ailes, nervures, poutre de poussée, rambarde, flasques) |
| `MET_Vehicle_Groomer_A_GlassDark` | 96 | Glass | #2B3A4F | non (matière Roblox) | oui, Box | pare-brise, vitres latérales et arrière, miroirs |
| `MET_Vehicle_Groomer_A_Iron` | 2276 | Metal | #2A2D33 | oui (`blue_metal_plate`) | oui, Default | châssis, garde-boue et plateau arrière, cadres de chenille, montants de cabine, rampe, carter et tambour de fraise, vérins, barre de phares, rétroviseurs, crampons |
| `MET_Vehicle_Groomer_A_Light` | 288 | Neon | #FFB65C | non (matière Roblox) | non | phares avant, feux de gabarit, 6 phares de travail sur le toit, 2 gyrophares |
| `MET_Vehicle_Groomer_A_Primary` | 960 | SmoothPlastic | #C8282E | non (matière Roblox) | oui, Default | **emplacement 1** (suffixe `_Primary`) : capot avant et panneaux de cabine, paroi arrière, compartiment moteur, moulures, attelage, carter et flasques de la fraise |
| `MET_Vehicle_Groomer_A_Rubber` | 1820 | Rubber | #1C1C1E | non (matière Roblox) | oui, Default | bandes des chenilles, galets et roue tendeuse, peigne de finition, siège, pupitre, accoudoirs, plancher |
| `MET_Vehicle_Groomer_A_Secondary` | 60 | SmoothPlastic | #C8282E | non (matière Roblox) | oui, Box | **emplacement 2** (suffixe `_Secondary`) : toit de cabine et sa visière (se lit depuis la caméra de construction) |
| `MET_Vehicle_Groomer_A_Snow` | 484 | Snow | #F4F7FB | non (matière Roblox) | non | neige tassée (chenilles, plateau, capot, lèvre de lame) |
| `MET_Vehicle_Groomer_A_Steel` | 978 | Metal | #8E959C | non (matière Roblox) | non | acier nu : couteau d'usure de la lame, moyeux, tiges de vérin, couronnes de dents de la fraise, poignées |

## Couleurs personnalisables (contrat avec `BuildingModels.ApplyColors`)

- Les trois zones recolorables sont **trois MeshParts séparées** dont le nom finit par `_Primary`, `_Secondary`, `_Accent` : `CustomizeRules.SlotOfName` les reconnaît sans attribut. Aucune n'a de SurfaceAppearance (une ColorMap masquerait `Color`).
- Couleur d'origine (indice 0) : principal et secondaire rouge #C8282E (comme la planche 01 : carrosserie et toit rouges), accent graphite #3A3E44 (lame acier peint sombre de la planche). `ApplyColors` mémorise ces couleurs au premier passage.
- Le rouge reste la **seule couleur vive** (Art Bible §20) : les flasques orange de la fraise de la planche sont rouges ici ; les gyrophares sont des lumières (#FFB65C, Neon).

## SurfaceAppearance (à poser par le Studio Director après l'envoi des images)

Une seule SurfaceAppearance, enfant de `MET_Vehicle_Groomer_A_Iron`. Images PNG 1024 × 1024, 8 bits RVB sans alpha (copies `_met` des cartes Poly Haven CC0 ; originaux 16 bits à côté). Pas de réglage de tuilage dans Roblox : la répétition est dans les UV du FBX. **Pas de MetalnessMap** : acier **peint** (diélectrique, métal = 0) ; pas de carte d'occlusion (Roblox n'en a pas, rien de cuit dans la couleur).

| MeshPart | ColorMap | NormalMap (OpenGL) | RoughnessMap | MetalnessMap | 1 répétition | Densité |
|---|---|---|---|---|---|---|
| `MET_Vehicle_Groomer_A_Iron` | `assets/textures/polyhaven/blue_metal_plate/blue_metal_plate_diff_1k_met.png` | `assets/textures/polyhaven/blue_metal_plate/blue_metal_plate_nor_gl_1k_met.png` | `assets/textures/polyhaven/blue_metal_plate/blue_metal_plate_rough_1k_met.png` | — (aucune) | 2,50 m = 8,93 studs | 410 px/m |

Carte couleur : scan d'acier peint bleu **désaturé** (luminance) puis calé sur le graphite #34373B de la planche (moyenne d'origine #293E4C, gains R, V, B = [0.884, 0.935, 1.003]) : les rayures et éclats clairs restent, la teinte bleue disparaît. Rugosité : canal unique recopié en gris. Normale : inchangée (convention OpenGL).

Nombre d'images à envoyer : **3**. Réglages : `AlphaMode = Overlay` (défaut), `ColorMap` en sRGB (défaut).

## Collisions

- Dameuse **garée** (sous-Model du garage) : `_Primary`, `_Accent`, `_Iron`, `_Rubber` en **Default** (décomposition convexe : chaque MeshPart regroupe des éléments éloignés) ; `_Secondary` (toit) et `_GlassDark` (vitres) en **Box** : la boîte des vitres ferme le volume de la cabine, un avatar ne peut pas y entrer ni s'y coincer. `_Steel`, `_Light`, `_Snow` : CanCollide = false.
- Dameuse **en route** : `CreateGroomer(true)` coupe déjà CanCollide et CanQuery sur toutes les pièces (rien à faire).
- Tout est posé par `tools/blender/finish_groomer_studio.luau` (généré par le même script).

## Place du conducteur (Attachment `DriverSeat`)

- Assise du siège (centre de la cabine, x = 0) : dessus à z = 1,62 m ; HumanoidRootPart assis ≈ 1,5 stud au-dessus → point **(0,00 ; 1,40 ; 2,04) m** dans le repère Blender recentré.
- Dans Studio (repère du pivot du Model, avant = −Z) : **CFrame.new(0,00, 7,29, -5,02)** studs, orientation identité (regard vers −Z). Greybox actuel : (0 ; 7,5 ; −2,5).
- Garde au toit : tête d'un avatar R15 de 5 studs ≈ 2,66 m pour un dessous de toit à 2,78 m ; largeur intérieure 1,86 m (avatar bras compris ≈ 1,12 m). Vérifié en rendu avec un mannequin R15 schématique (comparatif avant/après), **pas en jeu**.
- L'Attachment ne peut pas venir du FBX : `finish_groomer_studio.luau` la crée sous `_Primary` et place son WorldCFrame.

## Ce que le Lead devra brancher (aucun fichier de `src/` modifié par l'Art)

1. **Rien pour la dameuse en route** : `BuildingModels.CreateGroomer` utilise déjà `MET_Assets.Vehicles.MET_Vehicle_Groomer_A` s'il contient une Attachment `DriverSeat` (`buildFromAsset`, pivot remis à l'origine), et `GroomerService` lit `seat.WorldCFrame`.
2. **Dameuse garée** : `buildGarage` appelle encore `buildGroomer(groomer, CFrame.new(0, 0.6, -0.5), false)` en dur. Remplacer par `local groomer = BuildingModels.CreateGroomer(false)` puis `groomer:PivotTo(CFrame.new(0, 0.6, -0.5))` (même place, collisions gardées).
3. **Recoloration** : rien à changer. `ApplyColors` trouve `_Primary` (1), `_Secondary` (2), `_Accent` (3) par leur nom. Changement visible pour le joueur : l'emplacement 2 colore le **toit** (greybox : toute la cabine crème), l'emplacement 3 la **lame** (inchangé).
4. **Repli `seatCharacter`** sans DriverSeat : `pivot * CFrame.new(0, 7.5, -2.5)` ; avec ce modèle la valeur ci-dessus s'applique (à confirmer en jeu : si l'avatar flotte ou s'enfonce, corriger seulement `SEAT` dans le script de finition, pas le modèle).
5. Option : phares la nuit (SpotLight sur `_Light`) et gyrophares clignotants côté client pendant le passage (le modèle ne contient aucune lumière).
6. `Config/Buildings` (commentaire « dameuse greybox 13 x 24 studs ») : l'emprise du garage reste valable (voir tableau).

## Checklist d'import (Studio Director, DEC-025, dans MET_Sandbox uniquement)

1. Envoyer le `.fbx` (un seul envoi), puis `insert_asset` ; pas de rig, « Fusionner » décoché (une MeshPart par matière).
2. `FinishImport` avec `{ name = "MET_Vehicle_Groomer_A", folder = "Vehicles", x = 13.60, y = 11.11, z = 25.54, parts = 9 }` (créer `MET_Assets.Vehicles` s'il manque). Contrôler `orientation = ok` et que la **lame est côté −Z**.
3. Sélectionner le Model rangé, coller `tools/blender/finish_groomer_studio.luau` (couleurs des 3 zones, collisions, vitres 0,45, DriverSeat).
4. Envoyer les 3 images de `blue_metal_plate` (un envoi par image) et créer la SurfaceAppearance de `_Iron`.
5. Captures `Lighting.LightingStyle = Realistic` en qualité haute **et** basse, à côté du greybox, même angle 3/4 avant ; une capture avec un avatar assis (bouton « Damer » dans MET_Sandbox) pour la garde au toit.
6. Contrôler : chenilles posées au sol (pas de flottement), sens des normales de `_Iron` (rayures en relief éclairées du côté du soleil), couleurs personnalisées sur carrosserie / toit / lame (`PaletteScreen`), passage d'un avatar à côté de la dameuse garée.
7. Ne remplacer le greybox dans le jeu qu'après accord du créateur (le greybox reste le repli du code : rien à supprimer).

## Budget

- Art Bible lot B : dameuse ≤ 3 000 triangles. **Proposé : ≤ 8000** (mesuré : 7662). Raison : c'est l'objet héros vu de près pendant la conduite, et le réalisme de la planche tient au **train roulant** (bandes, crampons, 5 galets, roue tendeuse, barbotin denté) qui représente à lui seul ~2992 triangles. Une version à 3 000 obligerait à des chenilles en boîte pleine sans galets ni crampons visibles (le défaut « trop carré » du greybox).
- Coût en jeu : une dameuse garée par garage (`MaxPerValley`) et une en route pendant un passage (la garée est retirée) ; `RenderFidelity = Automatic` réduit le maillage au loin. 9 MeshParts (Art Bible §23 : un accessoire 2 à 5, un bâtiment 12 à 16).

## Notes

- Référence : planche du créateur `01_dameuse.png` (face, côté, 3/4, détail), image générée, **référence seulement** : rien n'en est copié. La marque « ALPIKA » et le logo montagne de la planche **ne sont pas modélisés** (aucune marque sur le modèle ; un SurfaceGui pourra porter le nom de la station).
- Forme : chenilles larges à crampons transversaux et 5 galets visibles, roue tendeuse avant surélevée, barbotin arrière denté ; cabine avancée à grand pare-brise légèrement incliné vers l'avant, montants noirs, toit à visière avec 6 phares de travail et 2 gyrophares, rétroviseurs sur bras, poignées ; compartiment moteur en coin avec grille latérale et échappement ; plateau arrière à rambarde tubulaire ; lame en U (moule concave, ailes repliées à 28°, couteau d'usure, rambarde) sur bras et vérins ; fraise arrière (attelage, carter en arc, tambour à 5 couronnes de dents, peigne de finition en caoutchouc à 22 dents).
- Proportions : calées sur l'emprise du greybox (13 × 23,5 studs), donc plus compactes qu'une vraie dameuse (≈ 5,5 × 9 m) ; la cabine est dimensionnée pour un avatar Roblox assis (Art Bible §1 : échelle de l'avatar, pas l'échelle humaine).
- La couleur de repli (Color) est ignorée par Roblox quand une SurfaceAppearance avec ColorMap est présente (seulement `_Iron`).

## Import dans MET_Sandbox (Studio Director, 2026-12-07)

Accord du créateur le 2026-12-07 (« Oui pour tout ») : import, budget porté à 8 000 triangles, couleurs carrosserie / toit / lame personnalisables.
- Modèle envoyé : asset **103723839286343** ; `insert_asset` puis `FinishImport` : 9 MeshParts, taille 13,60 × 11,11 × 25,55 (facteur 3,5723, lien de package retiré), rangé à `ReplicatedStorage.MET_Assets.Vehicles.MET_Vehicle_Groomer_A`. Lame (`_Accent`) côté −Z : contrôlé.
- Finition (contenu de `finish_groomer_studio.luau`) exécutée : 9 MeshParts finies, `DriverSeat` à (0 ; 7,29 ; −5,02) dans le repère du pivot.
- Images `blue_metal_plate` (assetType Image) : couleur **139268169430696**, normale **103084138398873**, rugosité **93232989096008** ; SurfaceAppearance posée sur `_Iron`.
- Captures (copie dans `Workspace.MET_TestCompare`, à côté du garage greybox) : `docs/reports/dameuse-test/studio-qualite-haute.jpg`, `studio-profil-qualite-haute.jpg`, `studio-qualite-basse.jpg`, `studio-vue-large-qualite-haute.jpg`. Chenilles posées au sol. La barre noire à gauche des vues larges est la clôture du décor (`Dressing_Abandoned`), pas la dameuse.
- Statut : **importé dans Studio**. Pas encore vérifié en jeu : `BuildingModels.CreateGroomer` (dameuse en route) prend déjà ce modèle ; le garage pose encore le greybox en dur (`buildGarage`, à changer par le Lead), puis test de conduite et de la palette en Play.
- Place sauvegardée (version 105).
