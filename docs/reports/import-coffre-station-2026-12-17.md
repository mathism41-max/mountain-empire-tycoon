# Import — Coffre de la station (un seul coffre pour toutes les raretés) — 2026-12-17

Statut : **généré, exporté, FBX relu** (exécuté localement, Blender 5.3 headless). **Rien n'est envoyé sur Roblox ni importé dans Studio**, pas vérifié en jeu. Import seulement après le « oui » de Mathis pour ce lot (DEC-025).

Demande : Mathis, 17/12 (le coffre actuel de l'arène, planches vertes plates, « pas très beau »). Modèle fait de zéro (aucun maillage repris), aucun texte, logo ni marque (DEC-050) ; l'emblème du couvercle est une montagne à deux pics inventée pour le jeu.

## Fichiers

- Script : `tools/blender/model_chest_station.py` (régénérable) : `blender --background --factory-startup --python tools/blender/model_chest_station.py -- . [--no-render]`
- Source : `assets/blender/rarity_chests/chest_station_a.blend`
- Export : `assets/models/rarity_chests/chest_station_a.fbx` (110 Ko) → `MET_ChestStation_A`
- Mesures : `assets/models/rarity_chests/chest_station_a_parts.json`, `assets/models/rarity_chests/chest_station_lid_sweep.json`
- Finition Studio : `tools/blender/finish_chest_station_studio.luau` (généré, non exécuté)
- Capture : `docs/reports/coffres-2026-12-16/coffre3d-face.jpg`
- Capture : `docs/reports/coffres-2026-12-16/coffre3d-ouvert.jpg`
- Capture : `docs/reports/coffres-2026-12-16/coffre3d-avant-apres.jpg`

## Mesures (FBX relu dans une scène vide)

| Mesure | Valeur | Coffre Commun actuel |
|---|---|---|
| Triangles | **2982** (budget 3000) | 1 474 |
| MeshParts | 7 | 7 |
| Size Studio X × Y × Z | **4,89 × 4,00 × 3,51 studs** (1,37 × 1,12 × 0,98 m) | 4,95 × 4,00 × 3,58 |
| Sous le sol | non | non |
| Textures | aucune nouvelle image : `rough_wood` (Poly Haven CC0) déjà envoyée, posée sur WoodLight | idem |

| MeshPart (FBX) | Triangles | Matière Roblox | Couleur | Nom après finition |
|---|---|---|---|---|
| `MET_ChestStation_A_Base_Timber` | 264 | Wood | #4A3020 | `BaseTimber` |
| `MET_ChestStation_A_Base_WoodLight` | 764 | Wood + SurfaceAppearance `rough_wood` | #8A5A34 | `Base` (PrimaryPart, Attachment `Hinge`) |
| `MET_ChestStation_A_Glow_Light` | 60 | Neon | #16171D au repos | `Glow` (+ PointLight `LidLight`) |
| `MET_ChestStation_A_Hinge_Iron` | 848 | Metal | #2A2D33 | `HingeIron` |
| `MET_ChestStation_A_Lid_Brass` | 84 | Metal | #B08840 | `Lid.LidBrass` |
| `MET_ChestStation_A_Lid_Iron` | 654 | Metal | #2A2D33 | `Lid.LidIron` |
| `MET_ChestStation_A_Lid_WoodLight` | 308 | Wood + SurfaceAppearance `rough_wood` | #8A5A34 | `Lid.LidWoodLight` (PrimaryPart du couvercle) |

Description : caisse de **4 rangées de planches biseautées** (épaisseurs légèrement inégales), **socle** et **bandeau haut** en bois sombre (`Timber`), **fer forgé** sombre (`Iron`) : cornières pleine hauteur rivetées, sabots d'angle du socle (socle à gradin), 2 montants à pointe dans le prolongement des cerclages, gâche de serrure, poignées latérales à anneau, 2 charnières. **Couvercle bombé** de 7 planches, joues de bois, 2 cerclages et 2 bordures rivetés, cornières avant et arrière, **écusson de serrure** pendant (part avec le couvercle) à entrée de clé et bouton de **laiton patiné** (`Brass`), **médaillon à la montagne** (disque de fer, deux pics de laiton) sur l'avant du couvercle. Bois `WoodLight` : `rough_wood` teinté chaud (`SurfaceAppearance.Color` = #E8A86A). Pas de vert, pas de couleur de rareté : la rareté passe par la lueur (`Glow`, couleur posée par le code) et l'arène.

## Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs)

| Repère | Position (x ; y ; z) | Coffre Commun actuel |
|---|---|---|
| `LidHinge` | (-0,01 ; 2,35 ; 1,66) | (-0,01 ; 2,37 ; 1,69) |
| `GlowCenter` | (-0,01 ; 2,06 ; 0,04) | (-0,01 ; 2,08 ; 0,03) |
| `BeamOrigin` | (-0,01 ; 2,63 ; 0,04) LookVector (0 ; 1 ; 0) | (-0,01 ; 2,65 ; 0,03) |

LidLight : `MET_OpenBrightness` = 1.0, Range = 8 (valeurs du Commun actuel). Collisions : dossier `Colliders`, 1 Part invisible `Body` (socle, caisse et couvercle fermé).

## Contrôle de l'ouverture (fait dans Blender)

Couvercle tourné autour de la charnière aux angles 2,5, 5,0, 15,0, 30,0, 45,0, 60,0, 75,0, 90,0, 105,0, 115,5° (105° × 1,0999 de l'`OutBack`) et testé contre toutes les pièces fixes (arbres BVH) ; contacts admis à moins de 0,45 stud de l'axe (nœuds de charnière). Résultat : **0 contact hors de l'axe**, point le plus bas du couvercle grand ouvert z = 2,07 stud, recul maximal y = -4,01 stud (Commun actuel : 2,14 et -4,04).

## Contrat pour le code (Lead Luau)

- Mêmes noms que `MET_ChestRarity_Common_A` : `Base` (PrimaryPart), `Hinge`, `Lid` (Model), `Glow` + `LidLight` (`MET_OpenBrightness`), `Markers` (`LidHinge`, `GlowCenter`, `BeamOrigin`), `Colliders.Body` ; attributs `ChestRarity` = "Common", `LidOpenDeg` = 105, `MET_AssetName` = "MET_ChestStation_A", `MET_FacadeFix` (posé par `FinishImport`). `MET_Key` sur chaque pièce : `WoodLight`, `Timber`, `Iron`, `Brass`, `Light`. Nouvelle clé `Brass` (#B08840, Metal) : absente de la copie Studio d'ApplyPalette (avertissement « clé inconnue » sans conséquence), couleur et matière posées par la finition (table `EXTRA`).
- Rangé à `ReplicatedStorage.MET_Assets.RarityChests.Common` : l'arène l'utilise tel quel pour le Commun. **Pour toutes les raretés** (demande de Mathis), il faut un petit changement de code (Lead) : `ArenaScene.chestTemplate` prend ce coffre quelle que soit la rareté (ou les 6 autres peaux sont retirées). Aucune autre modification attendue.
- `Config.ChestArena.SkinOverrides` : aucune des clés de ce coffre n'y figure (WoodGreen ne sert plus).

## Checklist d'import (Studio Director, DEC-025, après le « oui » de Mathis)

1. Place de test **MET_Sandbox**. Open Cloud `POST /assets/v1/assets` : **1 envoi** (type Model), `insert_asset` dans `Workspace.MET_ImportStaging`. Aucune image nouvelle.
2. `FinishImport { name = "MET_ChestStation_A", folder = "RarityChests", x = 4.89, y = 4, z = 3.51, parts = 7 }`
3. Retour arrière : renommer l'ancien `MET_Assets.RarityChests.Common` en `Common_Old` (ne pas le supprimer).
4. Sélectionner `MET_Assets.RarityChests.MET_ChestStation_A`, coller `tools/blender/finish_chest_station_studio.luau` ; sortie attendue : `[MET] MET_ChestStation_A -> Common : 7 MeshParts, 2 SurfaceAppearance, couvercle 2 pièce(s), 1 Part(s) de collision, 3 repères`.
5. Contrôle dans l'arène (coffre Commun) : façade (serrure) vers la caméra, le couvercle bascule vers l'arrière, rien ne traverse, la fente prend la couleur ; avertissement `[ChestArena] ... échelle` absent.
6. Captures en qualité **haute et basse**, éclairage Realistic, à côté de l'ancien ; `docs/reports/import-coffre-station-studio-2026-12-17.jpg`.

## Limites

- Captures = rendus Blender (EEVEE) : le bois `rough_wood` et le fer `Metal` de Roblox rendront différemment, surtout en qualité basse et sous la lumière bleue de l'arène. À juger dans Studio.
- **Teinte du bois** : la finition pose `SurfaceAppearance.Color` (teinte de la ColorMap) dans un `pcall`. Si Studio la refuse (avertissement dans la sortie), le bois reste en `rough_wood` brut, plus pâle et gris que sur les captures : mettre `USE_WOOD_TEXTURE = false` dans le script (bois brun uni, matière Wood) ou demander une ColorMap teintée (1 nouvelle image à envoyer, accord de Mathis).
- L'entrée de clé est du fer sombre posé sur le laiton (pas un vrai trou) : une seule matière par pièce.
- Le bois sombre (`Timber`) n'a pas de texture : matière Wood procédurale de Roblox.
- Rien n'est importé : orientation, ouverture et taille restent à confirmer dans Studio.

## Résultat de l'import (17/12, Studio Director, après le « oui » de Mathis)

Statut : **importé dans Studio**, vu dans l'arène en Play (place MET_Sandbox, version 723).
- Envoi Open Cloud : 1 Model, Asset ID **81104572131354**, modération Approved.
- FinishImport : facteur 3,5745, taille 4,89 × 4,00 × 3,52 studs (attendu 4,89 × 4,00 × 3,51), 7 MeshParts.
- Ancien coffre gardé : `MET_Assets.RarityChests.Common_Old` (retour arrière).
- Finition : `[MET] MET_ChestStation_A -> Common : 7 MeshParts, 2 SurfaceAppearance, couvercle 3 pièce(s), 3 repères`. Teinte `SurfaceAppearance.Color` acceptée (aucun avertissement).
- Play : le coffre « Pine » utilise la peau Common, donc ce coffre sert à toutes les raretés sans changement de code. Façade (serrure, médaillon) face à la caméra, aucun avertissement d'échelle. Capture : `docs/reports/import-coffre-station-studio-2026-12-17.jpg`.
- Pas encore fait : captures en qualité basse ; contrôle image par image du couvercle qui s'ouvre.
