# Import — Hôtel niv. 2, annexe (`MET_Hotel_Annex_1`, `_2`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/CONTENU_V1.md` §3.6 (hôtel niv. 2 : « Aile des suites », puis « Spa et salon panoramique ») et `src/shared/Config/V1Look.luau`, bloc `HOTEL_L2` (lot V1-6) : **annexe** à 6 studs de l'hôtel fini, centre à +62 studs (`Hotel_A`, à droite) ou −62 studs (`Hotel_B`, à gauche), emprise **48 × 36 studs** (19,2 × 14,4 m), façade vers −Z, **symétrique** (le même modèle sert des deux côtés). Noms attendus par le code : `Hotel/MET_Hotel_Annex_1` et `_2`. Même style que `MET_Hotel_1..3` (rez de pierre, étages de madriers, piliers de pierre, balcons à balustres découpés, jardinières de sapin, toit enneigé). Aucun texte, aucune marque.

Les deux étapes partagent la boîte `_Anchor` (48 × 42 × 36 studs) : même `FinishImport`, **même pivot** (centre de l'emprise, au sol) ; elles s'empilent sans rien remplacer (la verrière se pose devant l'aile, dans la bande avant laissée libre). Planche `hotel_l2_sheet.png` : étape 1 seule, étape 2 seule, étapes empilées (même angle), vue de la caméra de construction (55°), arrière ; silhouette rouge = avatar de 5 studs. Le vitrage de la verrière y est rendu à 55 % d'opacité (comme la transparence 0,45 de la finition). Planche `hotel_l2_context.png` : l'annexe à côté de l'hôtel fini (`Hotel_A` : FBX de `MET_Hotel_1..3` posés à −62 studs, grue cachée).

## Fichiers

- Script : `tools/blender/model_v1_hotel_l2.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_v1_hotel_l2.py -- . [--no-render]`
- Source : `assets/blender/v1/hotel_l2.blend`
- Export : `assets/models/v1/hotel_l2_1.fbx` (236 Ko) → `MET_Hotel_Annex_1`
- Export : `assets/models/v1/hotel_l2_2.fbx` (152 Ko) → `MET_Hotel_Annex_2`
- Image de contrôle : `assets/models/v1/hotel_l2_sheet.png`
- Image de contrôle : `assets/models/v1/hotel_l2_context.png`
- Finition Studio : `tools/blender/finish_v1_hotel_l2_studio.luau` (généré, non exécuté)

## `MET_Hotel_Annex_1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **8312** (budget 9000) |
| MeshParts | 14 |
| Size dans Studio (X × Y × Z) | **48,00 × 42,00 × 36,00 studs** (13,44 × 11,76 × 10,08 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Hotel_Annex_1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Hotel_Annex_1_Concrete` | 424 | Concrete | #9A9A96 | — |
| `MET_Hotel_Annex_1_Downlights_Light` | 320 | Neon | #FFB65C | — |
| `MET_Hotel_Annex_1_Fir` | 440 | Grass | #1F3B2D | — |
| `MET_Hotel_Annex_1_Glass` | 516 | SmoothPlastic | #FFB65C | — |
| `MET_Hotel_Annex_1_Iron` | 276 | Metal | #2A2D33 | — |
| `MET_Hotel_Annex_1_Light` | 24 | Neon | #FFB65C | — |
| `MET_Hotel_Annex_1_Roof` | 176 | Slate | #3B3F46 | — |
| `MET_Hotel_Annex_1_Snow` | 1340 | Snow | #F4F7FB | — |
| `MET_Hotel_Annex_1_SnowShade` | 380 | Snow | #C9D6EA | — |
| `MET_Hotel_Annex_1_Stone` | 240 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Hotel_Annex_1_Timber` | 684 | Wood | #4A3020 | — |
| `MET_Hotel_Annex_1_WoodDark` | 724 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Hotel_Annex_1_WoodLight` | 2760 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- **Aile des suites** 40 × 22 studs (16 × 8,8 m) au fond de l'emprise : socle de béton, **rez de pierre** (texture `rustic_stone_wall_02`) haut de 11,6 studs avec porte double de 7,6 studs sous linteau, 4 fenêtres en façade, fenêtres à volets ouverts sur les côtés et l'arrière ; **piliers de pierre** de 3,6 studs aux 4 angles jusqu'à la sablière, chapeautés (comme l'hôtel).
- **Deux étages de madriers** (texture `wood_plank_wall`, 12,6 à 31,8 studs), bandeau entre étages ; 5 porte-fenêtres par étage sur des **balcons** à balustres découpés (x de −16,6 à 16,6 ; consoles obliques au 2e seulement : la verrière de l'étape 2 passe sous le 1er), **jardinières de sapin**, petites lumières sous les balcons `MET_Hotel_Annex_1_Downlights_Light` (`Lights_5`).
- **Toit à 32°** à faîtage parallèle à la façade (débord 1,4 stud), neige épaisse, glaçons, rives et abouts de pannes sur les pignons latéraux (fenêtre des combles) ; **pignon central** vers l'avant (14 studs, rappel du pignon de l'hôtel) ; 2 cheminées de pierre (`Smoke_1`, `Smoke_2`).
- Lanternes de la porte `Lights_1`, `Lights_2` (elles éclairent l'intérieur de la verrière à l'étape 2) ; `Lights_3`, `Lights_4` derrière les porte-fenêtres ; `Door`, `Guest_1`. Toutes les vitres sont **éteintes** par défaut (attribut `GlowColor`, comme l'hôtel) : le code les allume le soir.
- Façade symétrique : le même modèle sert à droite (`Hotel_A`, +62 studs) et à gauche (`Hotel_B`, −62 studs) de l'hôtel.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_1` | (-3,90 ; 5,55 ; -7,25) | — |
| `Lights_2` | (3,90 ; 5,55 ; -7,25) | — |
| `Lights_3` | (0,00 ; 16,60 ; -4,20) | — |
| `Lights_4` | (0,00 ; 26,40 ; -4,20) | — |
| `Lights_5` | (0,00 ; 21,20 ; -7,80) | — |
| `Smoke_1` | (-11,00 ; 39,64 ; 10,30) | — |
| `Smoke_2` | (11,00 ; 39,64 ; 10,30) | — |
| `Door` | (0,00 ; 0,00 ; -9,20) | LookVector (0 ; 0 ; -1) |
| `Guest_1` | (-2,00 ; 0,00 ; -9,40) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 7 Parts invisibles (Balcony1, Balcony2, Body, Socle, Step, Roof, FrontGable) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 1.

## `MET_Hotel_Annex_2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **3500** (budget 4500) |
| MeshParts | 15 |
| Size dans Studio (X × Y × Z) | **48,00 × 42,00 × 36,00 studs** (13,44 × 11,76 × 10,08 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Hotel_Annex_2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Hotel_Annex_2_Concrete` | 92 | Concrete | #9A9A96 | — |
| `MET_Hotel_Annex_2_FabricCream` | 352 | Fabric | #EDE3CF | — |
| `MET_Hotel_Annex_2_Fir` | 168 | Grass | #1F3B2D | — |
| `MET_Hotel_Annex_2_GlassDark` | 312 | Glass | #2B3A4F | — |
| `MET_Hotel_Annex_2_Iron` | 472 | Metal | #2A2D33 | — |
| `MET_Hotel_Annex_2_Light` | 96 | Neon | #FFB65C | — |
| `MET_Hotel_Annex_2_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Hotel_Annex_2_Snow` | 416 | Snow | #F4F7FB | — |
| `MET_Hotel_Annex_2_SnowShade` | 152 | Snow | #C9D6EA | — |
| `MET_Hotel_Annex_2_Stone` | 96 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Hotel_Annex_2_Timber` | 528 | Wood | #4A3020 | — |
| `MET_Hotel_Annex_2_Water` | 116 | Glass | #3E8DAE | — |
| `MET_Hotel_Annex_2_WoodDark` | 280 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Hotel_Annex_2_WoodLight` | 368 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- **Verrière du spa et salon panoramique** adossée au rez de l'aile, devant elle (côté −Z, comme la boîte de repli) : 25,2 × 8,8 studs, muret de pierre chapeauté de béton, poteaux de bois en travées de 2,8 studs, porte vitrée double au milieu (marche de béton), **toit de verre en appentis** (de 11 à 9,2 studs) sur chevrons, solin et gouttière de fer, neige en pied de pente, glaçons. Le 1er balcon de l'aile (sans consoles obliques) passe au-dessus.
- Vitrage `MET_Hotel_Annex_2_GlassDark` (#2B3A4F) : le script de finition pose **Transparency = 0,45** (table `transp`) : l'intérieur chaud se voit de jour comme de nuit, par la façade et par le toit (caméra de construction à 55°). Ces vitres ne sont PAS des vitres « éteintes » (`sleepGlass` faux).
- **Intérieur** : plancher de bois clair, **bassin chaud** (margelle de pierre, eau `Water` #3E8DAE, nouvelle clé), 4 transats crème (`Seat_1..4`), 4 sapins en pot, 3 lampes suspendues chaudes (`Lights_1..3`) ; les lanternes de la porte de l'aile (étape 1) éclairent aussi le fond.
- **Enseigne vierge** `MET_Hotel_Annex_2_Sign_WoodLight` (6 × 1,3 studs, face vers −Z) sur la traverse haute, bandeau chaud dessous (`Lights_4`) : repère `Sign`, SurfaceGui « Spa » posé par le jeu.
- **2 bains nordiques** en bois de part et d'autre (devant les piliers de l'aile, symétriques) : bac cerclé de fer, eau chaude, rebord, marche, poêle à bois et tuyau ; repères `Smoke_1`, `Smoke_2` (fumée du poêle), `Steam_1`, `Steam_2` (vapeur au-dessus de l'eau, pour le code s'il le veut), `Bather_1`, `Bather_2` (baigneurs) ; `Door` devant la porte de la verrière.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (0,00 ; 10,30 ; -14,91) | LookVector (0 ; 0 ; -1) |
| `Lights_1` | (-5,00 ; 6,60 ; -10,10) | — |
| `Lights_2` | (0,00 ; 6,60 ; -10,10) | — |
| `Lights_3` | (5,00 ; 6,60 ; -10,10) | — |
| `Lights_4` | (0,00 ; 8,60 ; -14,80) | — |
| `Seat_1` | (-10,80 ; 2,40 ; -10,90) | LookVector (0 ; 0 ; -1) |
| `Seat_2` | (-8,60 ; 2,40 ; -10,90) | LookVector (0 ; 0 ; -1) |
| `Seat_3` | (8,60 ; 2,40 ; -10,90) | LookVector (0 ; 0 ; -1) |
| `Seat_4` | (10,80 ; 2,40 ; -10,90) | LookVector (0 ; 0 ; -1) |
| `Smoke_1` | (-19,60 ; 7,10 ; -8,25) | — |
| `Steam_1` | (-19,40 ; 4,00 ; -11,00) | — |
| `Bather_1` | (-19,40 ; 2,00 ; -11,60) | LookVector (0 ; 0 ; -1) |
| `Smoke_2` | (19,60 ; 7,10 ; -8,25) | — |
| `Steam_2` | (19,40 ; 4,00 ; -11,00) | — |
| `Bather_2` | (19,40 ; 2,00 ; -11,60) | LookVector (0 ; 0 ; -1) |
| `Door` | (0,00 ; 0,00 ; -17,20) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 10 Parts invisibles (Deck_1, Tub_1, Stove_1, Deck_2, Tub_2, Stove_2, Veranda, GlassRoof, Step, Sign) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 2.

## Écarts avec les boîtes de repli (`V1Look.HOTEL_L2`)

- Aile : 40 × 22 studs + piliers (boîte 44 × 32) au fond de l'emprise (z Roblox de −6,2 à 15,8 : la boîte allait de −16 à 16), hauteur au faîtage ≈ 40 studs (boîte plate à 32,7) : le toit à deux pans est plus haut que la boîte.
- Verrière : 25,2 × 8,8 studs, de z Roblox −15 à −6,2 (boîte 30 × 8 × 8 de −24 à −16, qui **sortait de l'emprise** de 6 studs) : tout tient dans les 48 × 36, ce qui garde l'emprise d'éjection (`V1Rules.AnnexSite`) et les fondations automatiques justes. Les bains nordiques occupent les coins avant (x = ±19,4).

## Emplacement

- `Hotel_A` (+62) : l'annexe va de x = 38 à 86 studs dans le repère de l'hôtel ; la terrasse de `MET_Hotel_3` s'arrête à 31,6 : 6,4 studs libres. `Hotel_B` (−62) : symétrique (l'hôtel n'a rien à gauche au-delà de 22,8).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Hotel`) :
   - `FinishImport { name = "MET_Hotel_Annex_1", folder = "Hotel", x = 48, y = 42, z = 36, parts = 14 }`
   - `FinishImport { name = "MET_Hotel_Annex_2", folder = "Hotel", x = 48, y = 42, z = 36, parts = 15 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_v1_hotel_l2_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` (textures PBR déjà envoyées) ; occlusion ambiante non cuite.
- Nouvelle clé `Water` (#3E8DAE, Glass) : absente de la copie Studio d'ApplyPalette, posée par le script de finition (table `EXTRA`).
- Transparence du vitrage (0,45) : à juger dans Studio en qualité basse (tri des surfaces transparentes) ; si elle gêne, mettre `transp = {}` pour `MET_Hotel_Annex_2` dans le script de finition (vitrage sombre opaque).
- Pas d'intérieur visitable : la verrière est pleine pour les collisions (Part `Veranda`) ; l'aile ne se visite pas (vitres éteintes le jour, allumées le soir par le code).
