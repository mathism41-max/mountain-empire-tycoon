# Import — Fontaine gelée du village (`MET_Village_Fountain`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Fountain`, fontaine gelée, 16 × 16 studs, 2 500 triangles) et §3.1 plaque 7 (« L'eau gèle en stalactites, la place prend vie »). Position `V_Fountain` (0 ; −218), cran 0.

Contenu : bassin octogonal de pierre sur marche, margelle de pierre de taille enneigée, eau gelée, fût central à quatre goulots de fer, vasque intermédiaire et vasque haute en pierre de taille, pomme de pin, stalactites et coulées de glace (groupe `Frozen`), quatre bornes-lanternes aux angles, neige au pied.

## Fichiers

- Script : `tools/blender/model_village_fountain.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_fountain.py -- . [--no-render]`
- Source : `assets/blender/village/fountain.blend`
- Export : `assets/models/village/fountain.fbx` (96 Ko) → `MET_Village_Fountain`
- Image de contrôle : `assets/models/village/fountain_sheet.png`
- Finition Studio : `tools/blender/finish_village_fountain_studio.luau` (généré, non exécuté)

## `MET_Village_Fountain`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1906** (budget 2500) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **16,00 × 10,00 × 16,00 studs** (4,48 × 2,80 × 4,48 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Fountain_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Fountain_Concrete` | 322 | Concrete | #9A9A96 | — |
| `MET_Village_Fountain_Frozen_Ice` | 464 | Ice | #B4D7EC | — |
| `MET_Village_Fountain_Ice` | 72 | Ice | #B4D7EC | — |
| `MET_Village_Fountain_Iron` | 440 | Metal | #2A2D33 | — |
| `MET_Village_Fountain_Light` | 48 | Neon | #FFB65C | — |
| `MET_Village_Fountain_Snow` | 388 | Snow | #F4F7FB | — |
| `MET_Village_Fountain_SnowShade` | 80 | Snow | #C9D6EA | — |
| `MET_Village_Fountain_Stone` | 84 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- `MET_Village_Fountain_Frozen_Ice` : stalactites, coulées figées des quatre goulots, monticules et glaçons de la margelle (une pièce). **Effet d'achat** « l'eau gèle en stalactites » : faire passer cette pièce de Transparency 1 à 0 (fondu 0,6 s), ou de `Size` × 0,2 à × 1 depuis le haut ; la glace des vasques et du bassin (`MET_Village_Fountain_Ice`) reste visible.
- Clé `Ice` (#B4D7EC, matière Ice) posée par le script de finition (table EXTRA).
- `Lights_1` à `Lights_4` : bornes-lanternes aux angles ; `Top` : sommet (étincelle, flocons) ; `Steam` : sur la vasque (brume froide facultative).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_1` | (6,29 ; 3,05 ; -6,29) | — |
| `Lights_2` | (-6,29 ; 3,05 ; -6,29) | — |
| `Lights_3` | (-6,29 ; 3,05 ; 6,29) | — |
| `Lights_4` | (6,29 ; 3,05 ; 6,29) | — |
| `Top` | (0,00 ; 9,60 ; 0,00) | — |
| `Steam` | (0,00 ; 6,10 ; 0,00) | — |

Collisions : dossier `Colliders`, 8 Parts invisibles (Lamp_1, Lamp_2, Lamp_3, Lamp_4, BasinA, BasinB, BasinC, Column) ; aucune MeshPart ne collisionne.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_Fountain", folder = "Village", x = 16, y = 10, z = 16, parts = 9 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_fountain_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Glace en matière Roblox Ice (couleur plate, reflets du moteur) ; à vérifier en qualité basse, où la glace peut paraître mate : si c'est le cas, passer `Ice` en Glass avec Transparency 0,2 dans le script de finition.
