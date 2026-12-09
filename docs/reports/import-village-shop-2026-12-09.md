# Import — Maison-boutique du village et ses 3 vitrines (`MET_Village_Shop`, `MET_Village_ShopVitrine_*`) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Shop`, maison-boutique, vitrine, auvent, 3 variantes de vitrine, 24 × 20 studs, 4 000 triangles, 3 exemplaires) ; plaques 3 (souvenirs), 10 (sport) et 18 (fromages et douceurs). Inspiration : planches 46 et 77 ; aucun texte, aucune marque.

**Variantes : faites, et peu coûteuses** — la maison est un seul modèle commun aux 3 boutiques, et chaque vitrine est un petit modèle à part posé au même CFrame (auvent de couleur, contenu de la vitrine, objet devant la porte). Les 3 boutiques partagent donc le maillage de la maison (mémoire) ; une boutique = maison + 1 vitrine.

## Fichiers

- Script : `tools/blender/model_village_shop.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_shop.py -- . [--no-render]`
- Source : `assets/blender/village/shop.blend`
- Export : `assets/models/village/shop.fbx` (125 Ko) → `MET_Village_Shop`
- Export : `assets/models/village/shop_vitrine_souvenirs.fbx` (89 Ko) → `MET_Village_ShopVitrine_Souvenirs`
- Export : `assets/models/village/shop_vitrine_ski.fbx` (73 Ko) → `MET_Village_ShopVitrine_Ski`
- Export : `assets/models/village/shop_vitrine_cheese.fbx` (87 Ko) → `MET_Village_ShopVitrine_Cheese`
- Image de contrôle : `assets/models/village/shop_sheet.png`
- Finition Studio : `tools/blender/finish_village_shop_studio.luau` (généré, non exécuté)

## `MET_Village_Shop`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1934** (budget 2300) |
| MeshParts | 21 |
| Size dans Studio (X × Y × Z) | **24,00 × 23,00 × 20,00 studs** (6,72 × 6,44 × 5,60 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Shop_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Shop_Concrete` | 68 | Concrete | #9A9A96 | — |
| `MET_Village_Shop_Glass` | 48 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Shop_Iron` | 138 | Metal | #2A2D33 | — |
| `MET_Village_Shop_Light` | 12 | Neon | #FFB65C | — |
| `MET_Village_Shop_RoofGarland_Light` | 288 | Neon | #FFB65C | — |
| `MET_Village_Shop_Roof_Concrete` | 92 | Concrete | #9A9A96 | — |
| `MET_Village_Shop_Roof_Glass` | 12 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Shop_Roof_Roof` | 88 | Slate | #3B3F46 | — |
| `MET_Village_Shop_Roof_Snow` | 172 | Snow | #F4F7FB | — |
| `MET_Village_Shop_Roof_SnowShade` | 144 | Snow | #C9D6EA | — |
| `MET_Village_Shop_Roof_Stone` | 12 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Shop_Roof_Timber` | 60 | Wood | #4A3020 | — |
| `MET_Village_Shop_Roof_WoodDark` | 8 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Shop_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Village_Shop_Snow` | 112 | Snow | #F4F7FB | — |
| `MET_Village_Shop_SnowShade` | 160 | Snow | #C9D6EA | — |
| `MET_Village_Shop_Stone` | 60 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Shop_Timber` | 228 | Wood | #4A3020 | — |
| `MET_Village_Shop_WoodDark` | 84 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Shop_WoodLight` | 96 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- `MET_Village_Shop_Sign_WoodLight` : panneau vierge (9 × 1,5 studs) sous l'égout du pignon, face vers −Z : enseigne « Boutique » et pictogramme (souvenirs, skis, fromage) en SurfaceGui `Face = Front`.
- `MET_Village_Shop_RoofGarland_Light` : 18 ampoules sous les rives du pignon (le code l'allume à l'achat ; pas de PointLight dessus ; le nom contient toujours `Garland`).
- **Toit = groupe `Roof`** (DEC-087, niveaux du village) : pans, neige, pignon, rives, glaçons, fenêtre du pignon, cheminée et guirlande (`RoofGarland`) ont « Roof » dans leur nom ; le code les cache quand il pose le module d'étage `MET_KitV_Storey_W20` sur le repère `StoreyBase` (haut des murs, 11 studs, milieu du corps 19 × 15 ; pivot du module 2 studs plus bas, `Village.LevelStoreyDrop`). Rien d'autre ne contient « Roof ».
- `_Glass` : fond de vitrine et vitres chaudes #FFB65C ; `Lights_2` (dans la vitrine) pour une PointLight douce, `Lights_1` pour la lanterne de la porte.
- `Door` : point au sol devant la porte, tourné vers la rue (PNJ qui entrent et sortent).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_2` | (-2,70 ; 4,50 ; -5,60) | — |
| `Door` | (5,00 ; 0,00 ; -8,50) | LookVector (0 ; 0 ; -1) |
| `Sign` | (-0,50 ; 9,55 ; -6,76) | LookVector (0 ; 0 ; -1) |
| `StoreyBase` | (0,00 ; 11,00 ; 1,00) | LookVector (0 ; 0 ; -1) |
| `Smoke_1` | (-5,00 ; 21,40 ; 4,50) | — |
| `Lights_1` | (7,55 ; 5,60 ; -7,55) | — |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body, Step) ; aucune MeshPart ne collisionne.

## `MET_Village_ShopVitrine_Souvenirs`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1247** (budget 1700) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **24,00 × 23,00 × 20,00 studs** (6,72 × 6,44 × 5,60 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_ShopVitrine_Souvenirs_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_ShopVitrine_Souvenirs_Fabric` | 96 | Fabric | #C8282E | — |
| `MET_Village_ShopVitrine_Souvenirs_FabricCream` | 156 | Fabric | #EDE3CF | — |
| `MET_Village_ShopVitrine_Souvenirs_GlassDark` | 80 | Glass | #2B3A4F | — |
| `MET_Village_ShopVitrine_Souvenirs_Iron` | 117 | Metal | #2A2D33 | — |
| `MET_Village_ShopVitrine_Souvenirs_Leather` | 80 | Leather | #3B2A20 | — |
| `MET_Village_ShopVitrine_Souvenirs_PaintFir` | 60 | Wood | #3C6B4E | — |
| `MET_Village_ShopVitrine_Souvenirs_PisteBlue` | 36 | SmoothPlastic | #2F6FD6 | — |
| `MET_Village_ShopVitrine_Souvenirs_Red` | 116 | SmoothPlastic | #C8282E | — |
| `MET_Village_ShopVitrine_Souvenirs_Snow` | 70 | Snow | #F4F7FB | — |
| `MET_Village_ShopVitrine_Souvenirs_White` | 256 | SmoothPlastic | #F2F2EE | — |
| `MET_Village_ShopVitrine_Souvenirs_WoodLight` | 172 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Auvent rouge (`_Fabric`) à rayures crème, souvenirs en vitrine, présentoir de cartes et banc devant.

Collisions : dossier `Colliders`, 2 Parts invisibles (Bench, CardStand) ; aucune MeshPart ne collisionne.

## `MET_Village_ShopVitrine_Ski`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **888** (budget 1700) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **24,00 × 23,00 × 20,00 studs** (6,72 × 6,44 × 5,60 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_ShopVitrine_Ski_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_ShopVitrine_Ski_FabricBlue` | 96 | Fabric | #2F6FD6 | — |
| `MET_Village_ShopVitrine_Ski_FabricCream` | 96 | Fabric | #EDE3CF | — |
| `MET_Village_ShopVitrine_Ski_Iron` | 140 | Metal | #2A2D33 | — |
| `MET_Village_ShopVitrine_Ski_PisteBlue` | 60 | SmoothPlastic | #2F6FD6 | — |
| `MET_Village_ShopVitrine_Ski_PisteGreen` | 60 | SmoothPlastic | #2FA84F | — |
| `MET_Village_ShopVitrine_Ski_Red` | 68 | SmoothPlastic | #C8282E | — |
| `MET_Village_ShopVitrine_Ski_Rubber` | 132 | Rubber | #1C1C1E | — |
| `MET_Village_ShopVitrine_Ski_Snow` | 56 | Snow | #F4F7FB | — |
| `MET_Village_ShopVitrine_Ski_White` | 100 | SmoothPlastic | #F2F2EE | — |
| `MET_Village_ShopVitrine_Ski_WoodLight` | 72 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Auvent bleu (`_FabricBlue`) à rayures crème, skis et casques en vitrine, râtelier garni devant.

Collisions : dossier `Colliders`, 1 Parts invisibles (SkiRack) ; aucune MeshPart ne collisionne.

## `MET_Village_ShopVitrine_Cheese`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1620** (budget 1700) |
| MeshParts | 10 |
| Size dans Studio (X × Y × Z) | **24,00 × 23,00 × 20,00 studs** (6,72 × 6,44 × 5,60 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_ShopVitrine_Cheese_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_ShopVitrine_Cheese_Cream` | 792 | SmoothPlastic | #E6DCC3 | — |
| `MET_Village_ShopVitrine_Cheese_FabricCream` | 264 | Fabric | #EDE3CF | — |
| `MET_Village_ShopVitrine_Cheese_FabricGreen` | 96 | Fabric | #2FA84F | — |
| `MET_Village_ShopVitrine_Cheese_Iron` | 48 | Metal | #2A2D33 | — |
| `MET_Village_ShopVitrine_Cheese_Leather` | 80 | Leather | #3B2A20 | — |
| `MET_Village_ShopVitrine_Cheese_Red` | 168 | SmoothPlastic | #C8282E | — |
| `MET_Village_ShopVitrine_Cheese_Snow` | 56 | Snow | #F4F7FB | — |
| `MET_Village_ShopVitrine_Cheese_Timber` | 48 | Wood | #4A3020 | — |
| `MET_Village_ShopVitrine_Cheese_WoodLight` | 60 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Auvent vert (`_FabricGreen`) à rayures crème, meules, bocaux et saucissons en vitrine, étal de marché devant.

Collisions : dossier `Colliders`, 1 Parts invisibles (Stall) ; aucune MeshPart ne collisionne.

## Pose par le code

- Les 4 modèles ont la **même boîte 24 × 23 × 20 studs** (repère `_Anchor` aux coins (−12 ; 0 ; 10) et (12 ; 23 ; −10)) et donc le **même pivot** après `FinishImport` : poser `MET_Village_Shop` et la vitrine voulue au même CFrame.
- Plaque 3 → `ShopVitrine_Souvenirs` ; plaque 10 → `ShopVitrine_Ski` ; plaque 18 → `ShopVitrine_Cheese`.
- Effet d'achat (≤ 10 s) : la maison sort de la neige, puis la vitrine apparaît, la guirlande `Garland` et `Lights_1`/`Lights_2` s'allument, l'enseigne `Sign` reçoit son texte.
- Façade vers −Z ; `V_Shop_1` et `V_Shop_3` (cran 18) regardent +X, `V_Shop_2` (cran 6) regarde −X : la vitrine fait face à la Grand-Rue.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_Shop", folder = "Village", x = 24, y = 23, z = 20, parts = 21 }`
   - `FinishImport { name = "MET_Village_ShopVitrine_Souvenirs", folder = "Village", x = 24, y = 23, z = 20, parts = 12 }`
   - `FinishImport { name = "MET_Village_ShopVitrine_Ski", folder = "Village", x = 24, y = 23, z = 20, parts = 11 }`
   - `FinishImport { name = "MET_Village_ShopVitrine_Cheese", folder = "Village", x = 24, y = 23, z = 20, parts = 10 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_shop_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.
- Vitrine ouverte (pas de vitre transparente devant les objets) : le fond lumineux suffit à lire « vitrine éclairée » et évite une pièce transparente.
- Pas d'intérieur : la porte est fermée (les PNJ « entrent » en disparaissant au repère `Door`).
