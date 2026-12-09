# Import — Boosts en jeu (planche 141) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Planche 141 « Boosts en jeu » : deux petits objets gagnés en jeu, posables ou affichés en aperçu (ViewportFrame).
Corrections imposées : billets **verts en euro sans aucun motif réel** (style de l'icône `MET_Icon_Banknote` du projet) ; aucun logo ni nom (le titre « ALPIKA » de la planche n'est pas le nom du jeu, DEC-050) ; le médaillon « x2 », le halo et les étincelles sont de l'interface et des effets du jeu (repère `Glint`).

## Fichiers

- Script : `tools/blender/model_boosts.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_boosts.py -- . [--no-render]`
- Source : `assets/blender/boosts/boosts.blend`
- Export : `assets/models/boosts/hourglass.fbx` (63 Ko) → `MET_Boost_Hourglass`
- Export : `assets/models/boosts/cash_stack.fbx` (32 Ko) → `MET_Boost_CashStack`
- Image de contrôle : `assets/models/boosts/boosts_sheet.png`
- Finition Studio : `tools/blender/finish_boosts_studio.luau` (généré, non exécuté)

## `MET_Boost_Hourglass`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1288** (budget 1500) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **1,84 × 2,65 × 1,84 studs** (0,52 × 0,74 × 0,52 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Boost_Hourglass_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Boost_Hourglass_Glass` | 288 | SmoothPlastic | #FFB65C | — |
| `MET_Boost_Hourglass_Gold` | 608 | Metal | #E2B03C | — |
| `MET_Boost_Hourglass_GoldLight` | 144 | Neon | #FFD27A | — |
| `MET_Boost_Hourglass_Sand_GoldLight` | 240 | Neon | #FFD27A | — |

Pièces nommées pour le code :
- Sablier d'or : 2 plateaux tournés à filets lumineux, 3 colonnes à bagues, ampoule de verre (`Glass`, transparence 0,6), **sable lumineux** (`GoldLight`, Neon) : tas du bas, reste du haut, filet. Groupe `Sand` : le code peut retourner le sablier (rotation de 180° autour de l'axe X de `SandPivot`) au début du boost.
- Repère `Glint` : halo et étincelles d'or (ParticleEmitter du jeu, comme la planche) ; le médaillon « x2 » est de l'interface (BillboardGui), pas un maillage. Aucune collision (objet ramassé ou aperçu).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Glint` | (0,00 ; 1,31 ; 0,00) | — |
| `SandPivot` | (0,00 ; 1,31 ; 0,00) | LookVector (1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Boost_CashStack`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **224** (budget 400) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **2,30 × 0,42 × 1,13 studs** (0,64 × 0,12 × 0,32 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Boost_CashStack_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Boost_CashStack_BillFace` | 12 | SmoothPlastic | #FFFFFF | — |
| `MET_Boost_CashStack_Kraft` | 48 | Fabric | #B58B5A | — |
| `MET_Boost_CashStack_PaperGreen` | 156 | SmoothPlastic | #4F8A52 | — |

Pièces nommées pour le code :
- Liasse de 14 billets **verts en euro, inventés** (style de l'icône `MET_Icon_Banknote` : cadre clair, ovale crème à la montagne, pastilles, signe € dessiné) : **aucun motif réel** (ni dollar, ni portrait, ni sceau, ni numéro, ni texte). Tranches légèrement décalées (`PaperGreen`), billet du dessus `BillFace` (ColorMap = `MET_Boost_Banknote.png`, UV dédiées), bande de **papier kraft** (`Kraft`).
- Repère `Glint` : halo vert et étincelles (effet du jeu) ; médaillon « x2 » en interface. Aucune collision.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Glint` | (0,00 ; 0,69 ; 0,00) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |
|---|---|---|---|---|
| `MET_Boost_Hourglass` | Sablier doré : boost ×2 vitesse | 1,84 × 2,65 × 1,84 | 1288 / 1500 | 5 |
| `MET_Boost_CashStack` | Liasse de billets verts : boost ×2 argent | 2,30 × 0,42 × 1,13 | 224 / 400 | 4 |

## Image

| Image | Usage |
|---|---|
| `assets/textures/boosts/MET_Boost_Banknote.png` | dessus du billet (512 × 256) : `ColorMap` de `MET_Boost_CashStack_BillFace` |

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Boosts`) :
   - `FinishImport { name = "MET_Boost_Hourglass", folder = "Boosts", x = 1.84, y = 2.65, z = 1.84, parts = 5 }`
   - `FinishImport { name = "MET_Boost_CashStack", folder = "Boosts", x = 2.3, y = 0.42, z = 1.13, parts = 4 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_boosts_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `PlaidRed`, `PlaidGreen`, `FurHat`, `LeatherDark`, `Brass`, `Gold`, `GoldLight`, `PaperGreen`, `BillFace`, `Kraft` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- 1 image à envoyer (`MET_Boost_Banknote.png`, type Image), puis ColorMap de `MET_Boost_CashStack_BillFace` (SurfaceAppearance) : la finition générée ne connaît pas encore l'ID.
- Transparence du verre (0,6) posée par la finition ; Neon `GoldLight` à vérifier en qualité basse (reste lisible sans le flou lumineux).

## Résultat de l'import (Studio Director, 2026-12-09, « oui » du créateur à 11:27 UTC)

Statut : **importé dans Studio** (MET_Sandbox, v370). Envois : `MET_Boost_Hourglass` 82189438590555, `MET_Boost_CashStack` 123274429834485, image `MET_Boost_Banknote` 88373105594571 (tous « Approved »). `FinishImport` : tailles exactes (1,84 × 2,65 × 1,84 et 2,30 × 0,42 × 1,13), 5 et 4 MeshParts. Nouveau dossier `ReplicatedStorage.MET_Assets.Boosts`. Finition : `[MET] MET_Boost_Hourglass : … 2 repères` ; `[MET] MET_Boost_CashStack : … 1 repères` ; `ColorMap` du billet posée sur `MET_Boost_CashStack_BillFace`. Capture : `docs/reports/import-boosts-studio-2026-12-09.jpg`.
