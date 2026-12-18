# Import — Clé de serrage de Marcel — 2026-12-18

Statut : **importé dans Studio, vérifié en jeu** (Play du 2026-12-18 : main de Marcel, main du joueur, boulon).

Commande du créateur (2026-12-18) : « une clé faite pour serrer un boulon », « modélise-la un petit peu mieux pour qu'elle soit plus belle ». Marcel la donne au joueur pour resserrer le boulon rouillé du téléski ; elle remplace la clé dorée de porte dans cette scène. Vue en main, en cinématique et en très gros plan.
Clé mixte : mâchoire ouverte en U inclinée de 15° (+X), anneau à trou hexagonal (−X), poignée de cuir, rivet de laiton. Aucun texte ni marque. `MET_Story_SteveKey` n'est pas modifiée.

## Fichiers

- Script : `tools/blender/model_debut_kit.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_debut_kit.py -- . [--no-render]`
- Source : `assets/blender/kit_debut/cle_marcel.blend`
- Export : `assets/models/kit_debut/marcel_wrench.fbx` (54 Ko) → `MET_Story_MarcelWrench`
- Image de contrôle : `assets/models/kit_debut/marcel_wrench_preview.png`
- Finition Studio : `tools/blender/finish_debut_cle_marcel_studio.luau` (généré, non exécuté)

## `MET_Story_MarcelWrench`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **894** (budget 900) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **2,40 × 0,28 × 0,89 studs** (0,67 × 0,08 × 0,25 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Story_MarcelWrench_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Story_MarcelWrench_Brass` | 54 | Metal | #B8924A | — |
| `MET_Story_MarcelWrench_LeatherTan` | 308 | Leather | #7A4A2A | — |
| `MET_Story_MarcelWrench_SteelWarm` | 524 | Metal | #D0CBC0 | — |

Pièces nommées pour le code :
- Commande exacte de ce lot : `blender --background --factory-startup --python tools/blender/model_debut_kit.py -- . cle_marcel`.
- Positions exactes (studs, repère du pivot) : `Grip` (-0.11 ; 0.125 ; 0), `Jaw` (0.768 ; 0.125 ; 0), `Ring` (-0.87 ; 0.125 ; 0) ; le tableau ci-dessous arrondit.
- Pièces : `_SteelWarm` (acier clair chaud), `_LeatherTan` (cuir fauve, 4 tours), `_Brass` (rivet), `_Anchor` (boîte d'import invisible).
- `Grip` : milieu de la poignée de cuir, regard vers la mâchoire (+X).
- `Jaw` : axe du boulon, au centre de l'ouverture ; regard = sortie de l'ouverture, incliné de 15° (LookVector exact (0,966 ; 0 ; −0,259)). Le boulon tourne autour de l'axe **Y** de ce repère. Ouverture 0,42 stud : une tête hexagonale de 0,42 stud entre plats (0,485 entre pointes) y entre entièrement.
- `Ring` : centre de l'anneau, trou hexagonal de 0,34 stud entre plats.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (-0,11 ; 0,12 ; 0,00) | LookVector (1 ; 0 ; 0) |
| `Jaw` | (0,77 ; 0,12 ; 0,00) | LookVector (1 ; 0 ; -0) |
| `Ring` | (-0,87 ; 0,12 ; 0,00) | LookVector (-1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Story`) :
   - `FinishImport { name = "MET_Story_MarcelWrench", folder = "Story", x = 2.4, y = 0.28, z = 0.89, parts = 4 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_debut_cle_marcel_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Brass`, `Canvas`, `Plumage`, `CutWood`, `SteelWarm`, `LeatherTan` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; aucune capture Studio. L'image de contrôle est un rendu Blender : l'acier `Metal` de Roblox peut paraître plus sombre ou plus grenu, à juger dans Studio en qualité haute et basse.
- Pas de texture : usure du cuir et de l'acier non peinte (couleurs unies, matières Roblox).
- Le rivet n'est que sur le dessus (+Y Roblox) ; tenir la clé dessus vers la caméra.
- Modèle petit et plat : FinishImport met à l'échelle sur la hauteur ; contrôler que X mesure bien 2,40 après import.

## Résultat de l'import (2026-12-18, après le « oui » du créateur)

- Un seul envoi, Asset ID **76024682515995** (modération : approuvé). Place MET_Sandbox enregistré, version 819 ; rien n'est publié.
- `FinishImport` : 2,40 × 0,28 × 0,89 studs, 4 MeshParts, sans écart ; `MET_ImportStaging` vide. Finition : matières, repères, aucune collision.
- Taille en jeu : × 1,15 (`src/client/HandsOn/MarcelWrench.luau`, `ASSET_SCALE`) ; forme chargée d'avance pour être visible dès la première fois.
- Pas fait : captures comparées en qualité haute et basse.
