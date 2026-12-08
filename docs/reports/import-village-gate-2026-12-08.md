# Import — Porte du village (`MET_Village_Gate`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Gate`, arche en bois et pierre sur la rue, lanternes, 32 × 8 × 14 studs, 2 000 triangles ; élargie à 36 studs à la demande du Studio Director pour dégager toute la rue) et §3.1 plaque 1 (« Porte du village », 150 €). Position `V_Gate` (0 ; −130 m), cran 0.

Contenu : deux piles de pierre (`rustic_stone_wall_02`, comme le portail de tunnel) sur socle, chaînes d'angle et chapiteaux en pierre de taille, poteaux et jambes de force en bois sombre, poutre maîtresse et sous-poutre à ressauts, toit à deux pans enneigé (glaçons sur les deux faces), panneau vierge suspendu à des chaînes, deux lanternes de fer forgé, deux petits sapins en bac côté gare, hors de la rue, congères.

## Fichiers

- Script : `tools/blender/model_village_gate.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_gate.py -- . [--no-render]`
- Source : `assets/blender/village/gate.blend`
- Export : `assets/models/village/gate.fbx` (104 Ko) → `MET_Village_Gate`
- Image de contrôle : `assets/models/village/gate_sheet.png`
- Finition Studio : `tools/blender/finish_village_gate_studio.luau` (généré, non exécuté)

## `MET_Village_Gate`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2044** (budget 2050) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **36,04 × 13,88 × 7,67 studs** (10,09 × 3,89 × 2,15 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Gate_Concrete` | 416 | Concrete | #9A9A96 | — |
| `MET_Village_Gate_Fir` | 108 | Grass | #1F3B2D | — |
| `MET_Village_Gate_Iron` | 204 | Metal | #2A2D33 | — |
| `MET_Village_Gate_Light` | 24 | Neon | #FFB65C | — |
| `MET_Village_Gate_Roof` | 88 | Slate | #3B3F46 | — |
| `MET_Village_Gate_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Village_Gate_Snow` | 332 | Snow | #F4F7FB | — |
| `MET_Village_Gate_SnowShade` | 320 | Snow | #C9D6EA | — |
| `MET_Village_Gate_Stone` | 24 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Gate_Timber` | 304 | Wood | #4A3020 | — |
| `MET_Village_Gate_WoodDark` | 88 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Gate_WoodLight` | 92 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- `MET_Village_Gate_Sign_WoodLight` : panneau vierge suspendu (9 × 1,6 studs), face vers −Z (vers la gare) ; SurfaceGui `Face = Front`. Dégagement sous le panneau : 6,9 studs.
- `_Light` : ampoules des 2 lanternes (Neon #FFB65C) ; PointLight sur `Lights_1` et `Lights_2`.
- Passage libre entre les piles : **30,00 studs** (rue de 30) ; hauteur libre sous les lanternes 6,00 studs, sous la clé de l'arc 9,00 studs.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (0,00 ; 7,85 ; -0,15) | LookVector (0 ; 0 ; -1) |
| `Lights_1` | (-11,60 ; 6,55 ; 0,00) | — |
| `Lights_2` | (11,60 ; 6,55 ; 0,00) | — |

Collisions : dossier `Colliders`, 4 Parts invisibles (PierL, PierR, PlanterL, PlanterR) ; aucune MeshPart ne collisionne.

## Placement

- Pivot = centre de l'emprise au sol, sur l'axe de la Grand-Rue ; la rue passe sous l'arche selon l'axe Z du modèle ; façade (panneau) vers −Z (cran 0 : vers la gare, que voient les clients qui montent).
- Largeur portée à 36 studs (commande : 32) sur décision du Studio Director : les socles des piles s'arrêtent au bord de la rue de 30 studs, qui passe entièrement libre sous l'arche ; les bacs à sapin sont hors de la rue. Emprise réelle 36 × 8 studs (14,4 × 3,2 m à 0,4 m/stud) : à reprendre dans le contrôle des emprises (`V_Gate`).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_Gate", folder = "Village", x = 36.04, y = 13.88, z = 7.67, parts = 12 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_gate_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.
- Le dessous du toit est fermé par le pignon plein (comme le kit) : pas de chevrons visibles depuis la rue.
