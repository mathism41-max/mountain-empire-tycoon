# Fiche d'import — Garage de la dameuse, version 3 (réaliste) (`MET_Building_GroomerGarage_A`)

Lot **V1** · famille `buildings` · généré le 2026-12-07 par `tools/blender/build_assets.py` (groomer_garage).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/buildings/groomer_garage.blend` |
| Export | `assets/models/buildings/groomer_garage.fbx` (133 Ko) — aperçu `groomer_garage_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . groomer_garage` |
| Triangles (FBX relu) | **2836** (budget 6000) — OK |
| Dimensions (m) | 5,60 × 7,84 × 5,60 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 20,00 × 28,00 × 20,00 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **20,00 × 20,00 × 28,00 studs** (tolérance ± 2 %) |
| Emprise du jeu (`Config/Buildings`) | 20 × 28 studs — tient dans l’emprise |
| Origine | au sol, au centre de l'emprise ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 16 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Building_GroomerGarage_A_Concrete` | 56 | Concrete | #9A9A96 | oui | socles de pylones et de gares |
| `MET_Building_GroomerGarage_A_Glass` | 36 | SmoothPlastic | #FFB65C | non | fenetres eclairees (Neon la nuit) |
| `MET_Building_GroomerGarage_A_Iron` | 512 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Building_GroomerGarage_A_Light` | 24 | Neon | #FFB65C | non | ampoules, bandeaux lumineux |
| `MET_Building_GroomerGarage_A_Orange` | 36 | SmoothPlastic | #E8772E | oui | filets a neige, carotte |
| `MET_Building_GroomerGarage_A_Red` | 216 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |
| `MET_Building_GroomerGarage_A_Roof` | 88 | Slate | #3B3F46 | oui | rives et sous-faces de toit |
| `MET_Building_GroomerGarage_A_Rubber` | 128 | Rubber | #1C1C1E | oui | pneus, galets de poulie |
| `MET_Building_GroomerGarage_A_Sign_WoodLight` | 44 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |
| `MET_Building_GroomerGarage_A_Snow` | 244 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Building_GroomerGarage_A_SnowShade` | 192 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Building_GroomerGarage_A_Stone` | 168 | Cobblestone | #8C8C88 | oui | soubassements, cheminees |
| `MET_Building_GroomerGarage_A_Timber` | 596 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Building_GroomerGarage_A_White` | 68 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |
| `MET_Building_GroomerGarage_A_WoodDark` | 20 | WoodPlanks | #6B4528 | oui | bardage de chalet |
| `MET_Building_GroomerGarage_A_WoodLight` | 408 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus (envoi Open Cloud depuis Studio, un seul envoi par objet, aucune clé dans les fichiers).
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Contrôle : comparer la Size du Model au tableau (± 2 %), puis captures en qualité haute et basse (éclairage Realistic).

## Notes

- Référence : planche 65 (garage d'Émile en 3 paliers). Écart assumé : la planche ferme les côtés ; ici ils restent **ouverts** comme le demande le code (`BuildingModels`, aucun avatar coincé) ; à rouvrir si le Lead et le Studio Director l'acceptent.
- Garage de la dameuse (`Config/Buildings.Groomer`, emprise 20 × 28 studs) : hangar **ouvert devant (−Z) et sur les deux côtés**, seulement 4 poteaux d'angle (aucun poteau intermédiaire : le passage de 3,2 studs de chaque côté de la dameuse reste libre). Mur du fond plein.
- **La dameuse n'est pas dans ce modèle** : le code la pose dans le garage (`BuildingModels.Create`, sous-Model « Groomer » en `GARAGE_PARK` = (0 ; 0,6 ; −0,5) Roblox). Dalle de 0,6 stud = hauteur de `GARAGE_PARK`. Dégagements mesurés avec `MET_Vehicle_Groomer_A` (13,60 × 11,11 × 25,54) : voir `tools/blender/check_v1.py` (aucun sommet du garage dans la boîte de la dameuse garée, au-dessus de la dalle).
- Dessous du toit à 13,2 studs au droit des poteaux, 12,9 au bord du débord, entraits à 12,5, linteau à 12,35 : au-dessus de la cabine (11,71).
- **Aucun texte en géométrie** : panneau vierge `<Nom>_Sign_WoodLight` sur le pignon avant, face vers −Z (le mot « Garage » ou le nom de la dameuse viennent d'un SurfaceGui).
- Pas de pièce recolorable (`_Primary`…) : la personnalisation du genre `Groomer` (Config/Customization) agit sur la dameuse ; le bandeau rouge du garage reste rouge (pièce `_Red`). À demander à l'Art si le Lead veut des emplacements sur le garage.
- Collision : dalle (`_Concrete`), mur et pignons (`_WoodDark`, `_Stone`), poteaux et poutres (`_Timber`), bandeau (`_Red`) solides ; neige, lanternes, vitres traversables. Proposition `solidParts = { "Concrete", "WoodDark", "Stone", "Timber" }`.
- **Version 3** (nom attendu par `BuildingModels` : `MET_Assets.Buildings.MET_Building_GroomerGarage_A` ; référence des paliers : planches 64 et 65) : piliers de pierre massifs en façade, cheminée de pierre, fenêtre chaude dans le pignon, soubassement de pierre au fond, charpente apparente sur le pignon (jambes en A, entrait, poinçon), abouts de chevrons et stalactites sous les débords, deux fenêtres chaudes à meneau, trois entraits, jambes de force sur la façade et les côtés, deux lanternes ouvragées, atelier complet (coffre à outils rouge, étagères métalliques à 3 tablettes, panneau à outils, pelles à neige, deux pneus, jerricans), congères, arêtes biseautées.
- **Prêt pour les textures PBR** (Art Bible §21, sans nouvel envoi) : UV de `_WoodDark` à l'échelle de `wood_plank_wall` (1 image = 1,553 m, planches horizontales) et de `_Stone` à l'échelle de `rustic_stone_wall_02` (1,50 m). Finition facultative : `tools/blender/finish_garage_v3_studio.luau` (SurfaceAppearance avec les images déjà envoyées pour la location). Sans finition : matières Roblox WoodPlanks et Cobblestone, comme les petits endroits P8.

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `Recentrage (studs, repère Blender)` : x -0.00 ; y -0.00 (boîte englobante centrée sur le pivot)
- `Sign (Roblox, studs)` : panneau `MET_Building_GroomerGarage_A_Sign_WoodLight`, centre (+0,00 ; +15,20 ; -13,68), 5,2 × 1,3 studs, face vers −Z
- `GaragePark (Roblox, studs)` : dameuse garée : (0 ; 0,6 ; −0,5), comme `GARAGE_PARK` (inchangé)
