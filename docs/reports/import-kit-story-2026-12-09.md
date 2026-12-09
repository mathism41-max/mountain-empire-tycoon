# Import — Objets de l'histoire (lot J) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : agent Art permanent (DEC-088), lot J de `docs/reports/art-inventaire-planches-2026-12-09.md` (U4, histoire plus présente).

Planches suivies (`assets/references/objets/`) : **85** (enveloppe, lettre, journal en cuir, carte, photo, lanterne en laiton), **84** (vieille cabine n° 1 des années 1960), **52** (poulie tordue, moteur rouillé ; le siège cassé existe : `MET_Lift_ChairSeat_A`, lot P7), **86** (Lueur bleue au sommet : support + image du halo). Les noms et logos des planches (« ALPIKA », plaque « Télésiège Émile ») ne sont pas repris (DEC-050).

Échelle : la cabine, la poulie, le moteur et la balise sont à l'échelle de l'avatar ; les petits objets de la planche 85 sont à **≈ 2 fois** leur taille réelle (objets à ramasser, lisibles près d'un avatar de 5 studs) ; la lanterne est à taille de main (1,45 stud de haut avec l'anse). `Model:ScaleTo()` suffit pour un gros plan.

Images dessinées par le script (numpy, aucune ressource extérieure, aucun texte lisible) : `assets/textures/story/MET_Story_Letter.png` (lettre manuscrite (écriture illisible, paraphe)), `assets/textures/story/MET_Story_Map.png` (carte ancienne : vallée, rivière, chemin pointillé, montagnes hachurées, flocon bleu), `assets/textures/story/MET_Story_Photo.png` (photo sépia : deux hommes devant les montagnes (sans visage détaillé)), `assets/textures/fx/MET_FX_GlowHalo.png` (halo de la Lueur, 256 × 256 transparent). **À envoyer** une fois chacune (type Image) ; les pièces `_LetterPaper`, `_MapPaper`, `_PhotoPrint` ont des **UV dédiées** (image entière sur la feuille) : poser l'ID en `SurfaceAppearance.ColorMap` (ou `MeshPart.TextureID`).

## Fichiers

- Script : `tools/blender/model_kit_story.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_kit_story.py -- . [--no-render]`
- Source : `assets/blender/kit_story/kit_story.blend`
- Export : `assets/models/kit_story/envelope.fbx` (28 Ko) → `MET_Story_Envelope`
- Export : `assets/models/kit_story/letter.fbx` (23 Ko) → `MET_Story_Letter`
- Export : `assets/models/kit_story/journal.fbx` (37 Ko) → `MET_Story_Journal`
- Export : `assets/models/kit_story/map.fbx` (27 Ko) → `MET_Story_Map`
- Export : `assets/models/kit_story/photo.fbx` (23 Ko) → `MET_Story_Photo`
- Export : `assets/models/kit_story/lanternbrass.fbx` (61 Ko) → `MET_Story_LanternBrass`
- Export : `assets/models/kit_story/oldcabin_1.fbx` (95 Ko) → `MET_Story_OldCabin_1`
- Export : `assets/models/kit_story/pulley_bent.fbx` (47 Ko) → `MET_Story_Pulley_Bent`
- Export : `assets/models/kit_story/motor_rusty.fbx` (82 Ko) → `MET_Story_Motor_Rusty`
- Export : `assets/models/kit_story/glowbeacon.fbx` (50 Ko) → `MET_Story_GlowBeacon`
- Image de contrôle : `assets/models/kit_story/kit_story_sheet.png`
- Image de contrôle : `assets/models/kit_story/kit_story_objets.png`
- Image de contrôle : `assets/models/kit_story/kit_story_vs_planches.png`
- Finition Studio : `tools/blender/finish_kit_story_studio.luau` (généré, non exécuté)

## `MET_Story_Envelope`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **204** (budget 400) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **1,50 × 0,13 × 1,00 studs** (0,42 × 0,04 × 0,28 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Story_Envelope_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Story_Envelope_PaperOld` | 76 | SmoothPlastic | #E3D3B0 | — |
| `MET_Story_Envelope_Wax` | 120 | SmoothPlastic | #9E1E22 | — |

Pièces nommées pour le code :
- Enveloppe vue de dos (rabats croisés), cachet de cire rouge à empreinte de montagne (sans lettre). Texte « Pour la station — É. » : SurfaceGui facultative (ui-ux), jamais modélisé.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seal` | (0,00 ; 0,12 ; 0,10) | LookVector (0 ; 1 ; 0) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Story_Letter`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **35** (budget 200) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **1,30 × 0,08 × 1,75 studs** (0,36 × 0,02 × 0,49 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Story_Letter_Anchor` | 11 | SmoothPlastic | #F4F7FB | — |
| `MET_Story_Letter_LetterPaper` | 12 | SmoothPlastic | #E8DCC0 | — |
| `MET_Story_Letter_PaperOld` | 12 | SmoothPlastic | #E3D3B0 | — |

Pièces nommées pour le code :
- Lettre pliée en trois (3 plis légers), recto = image `MET_Story_Letter.png` (écriture illisible), verso jauni. Le texte de la lettre reste dans l'interface (ui-ux).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Text` | (0,00 ; 0,05 ; 0,00) | LookVector (0 ; 1 ; 0) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Story_Journal`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **288** (budget 700) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **1,59 × 0,50 × 2,27 studs** (0,45 × 0,14 × 0,64 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Story_Journal_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Story_Journal_Brass` | 28 | Metal | #B08D57 | — |
| `MET_Story_Journal_FabricCream` | 12 | Fabric | #EDE3CF | — |
| `MET_Story_Journal_LeatherTan` | 180 | Leather | #7A4A2A | — |
| `MET_Story_Journal_PaperOld` | 60 | SmoothPlastic | #E3D3B0 | — |

Pièces nommées pour le code :
- Journal de cuir fauve fermé : dos arrondi, coins de laiton, sangle à boucle, feuillets qui dépassent, signet de tissu crème.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Cover` | (0,00 ; 0,50 ; 0,00) | LookVector (0 ; 1 ; 0) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Story_Map`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **115** (budget 300) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **2,39 × 0,08 × 1,96 studs** (0,67 × 0,02 × 0,55 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Story_Map_Anchor` | 11 | SmoothPlastic | #F4F7FB | — |
| `MET_Story_Map_MapPaper` | 52 | SmoothPlastic | #E0CFA6 | — |
| `MET_Story_Map_PaperOld` | 52 | SmoothPlastic | #E3D3B0 | — |

Pièces nommées pour le code :
- Carte d'Émile, bords déchirés, légèrement relevée sur les côtés ; image `MET_Story_Map.png` (sans texte) : vallée, rivière, chemin pointillé qui monte, montagnes hachurées, **flocon à six branches à l'encre bleue** près du bord (repère `Snowflake`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Snowflake` | (0,65 ; 0,06 ; -0,67) | LookVector (0 ; 1 ; 0) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Story_Photo`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **24** (budget 100) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **1,50 × 0,10 × 1,05 studs** (0,42 × 0,03 × 0,29 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Story_Photo_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Story_Photo_PaperOld` | 8 | SmoothPlastic | #E3D3B0 | — |
| `MET_Story_Photo_PhotoPrint` | 8 | SmoothPlastic | #D9CCB0 | — |

Pièces nommées pour le code :
- Photo ancienne à bord blanc, un coin corné ; image `MET_Story_Photo.png` (sépia, deux silhouettes devant les montagnes, visages non détaillés).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Story_LanternBrass`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1120** (budget 1200) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **0,72 × 1,47 × 0,72 studs** (0,20 × 0,41 × 0,20 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Story_LanternBrass_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Story_LanternBrass_Brass` | 904 | Metal | #B08D57 | — |
| `MET_Story_LanternBrass_Flame_Light` | 48 | Neon | #FFB65C | — |
| `MET_Story_LanternBrass_LampGlass` | 160 | Glass | #F6E7C2 | — |

Pièces nommées pour le code :
- Lanterne-tempête de laiton (planche 85) : réservoir, verre bombé (`LampGlass`, transparence 0,45), 4 gardes, tubes latéraux, chapeau à évents, anse. Flamme = groupe `Flame` (Neon) ; PointLight chaude au repère `Light` posée par le code, `Handle` pour la tenir.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Light` | (0,00 ; 0,50 ; 0,00) | — |
| `Handle` | (0,00 ; 1,45 ; 0,00) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Story_OldCabin_1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2432** (budget 6000) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **8,63 × 13,55 × 10,96 studs** (2,42 × 3,79 × 3,07 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Story_OldCabin_1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Story_OldCabin_1_Cream` | 840 | SmoothPlastic | #E6DCC3 | — |
| `MET_Story_OldCabin_1_Glass_GlassDark` | 480 | Glass | #2B3A4F | — |
| `MET_Story_OldCabin_1_Iron` | 168 | Metal | #2A2D33 | — |
| `MET_Story_OldCabin_1_PaintGreen` | 236 | SmoothPlastic | #3C6B4E | — |
| `MET_Story_OldCabin_1_Steel` | 628 | Metal | #8E959C | — |
| `MET_Story_OldCabin_1_Timber` | 24 | Wood | #4A3020 | — |
| `MET_Story_OldCabin_1_WoodLight` | 48 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Cabine de téléphérique 4 à 6 places : bas vert sapin bombé (`PaintGreen`), haut crème à montants, 18 fenêtres dont 4 d'angle (groupe `Glass`, `GlassDark` transparence 0,4 : **cacher le groupe pour l'état « vestiges »**), toit crème bombé, liserés d'acier, porte sur le côté +X (−Z Roblox = avant), chiffre « 1 » crème en relief (avant et côtés), 2 banquettes de bois.
- Suspente : berceau sur le toit, bras en A, chariot à 2 galets ; le câble porteur n'est pas modélisé : repère `TrackCable` (dessous des galets, regard = sens du câble, axe Z Roblox) et `HaulCable` (pince du câble tracteur). Repères `Door` (sol devant la porte), `Seat_L`, `Seat_R`.
- Collisions : plancher et toit seulement (la cabine n'est pas un lieu où l'on marche librement).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `TrackCable` | (0,00 ; 12,45 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `HaulCable` | (0,00 ; 12,10 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Door` | (4,80 ; 0,55 ; 0,00) | LookVector (1 ; 0 ; 0) |
| `Seat_L` | (-3,40 ; 1,95 ; 0,00) | — |
| `Seat_R` | (3,40 ; 1,95 ; 0,00) | — |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.

## `MET_Story_Pulley_Bent`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **730** (budget 1400) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **4,90 × 4,86 × 2,57 studs** (1,37 × 1,36 × 0,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Story_Pulley_Bent_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Story_Pulley_Bent_Iron` | 52 | Metal | #2A2D33 | — |
| `MET_Story_Pulley_Bent_Rust` | 630 | CorrodedMetal | #8B4A2B | — |
| `MET_Story_Pulley_Bent_Snow` | 40 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Grande poulie du vieux télésiège (planche 52) : jante à gorge rouillée, tordue sur un quart, morceau manquant, rayon plié, rayon cassé (le bout est tombé dans la neige), moyeu et axe ; à moitié prise dans une congère.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Fix` | (0,00 ; 2,30 ; 0,40) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_Story_Motor_Rusty`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1712** (budget 2600) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **5,41 × 2,25 × 3,80 studs** (1,51 × 0,63 × 1,06 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Story_Motor_Rusty_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Story_Motor_Rusty_Iron` | 640 | Metal | #2A2D33 | — |
| `MET_Story_Motor_Rusty_Rust` | 968 | CorrodedMetal | #8B4A2B | — |
| `MET_Story_Motor_Rusty_Snow` | 40 | Snow | #F4F7FB | — |
| `MET_Story_Motor_Rusty_SnowShade` | 20 | Snow | #C9D6EA | — |
| `MET_Story_Motor_Rusty_Steel` | 36 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Moteur d'origine de la gare (planche 52, « avant réparation ») : carcasse rouillée à ailettes, boîte à bornes, pattes, réducteur à 4 roues dentées, pris dans la neige. Le moteur révisé existe (`MET_Tree_LiftMotor`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Fix` | (0,00 ; 1,20 ; 1,00) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_Story_GlowBeacon`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **555** (budget 1500) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **4,18 × 6,38 × 3,80 studs** (1,17 × 1,79 × 1,06 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Story_GlowBeacon_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Story_GlowBeacon_Brass` | 48 | Metal | #B08D57 | — |
| `MET_Story_GlowBeacon_Iron` | 208 | Metal | #2A2D33 | — |
| `MET_Story_GlowBeacon_Lens_Glow` | 44 | Neon | #6FD0FF | — |
| `MET_Story_GlowBeacon_Snow` | 132 | Snow | #F4F7FB | — |
| `MET_Story_GlowBeacon_Stone` | 115 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- Support de la Lueur (planche 86, vue de loin : lumière seule) : cairn de pierres, mât de fer haubané, lanterne de signal à lentille (`Lens`, clé `Glow` Neon #6FD0FF), chapeau enneigé.
- Effet : BillboardGui au repère `Halo` avec l'image `assets/textures/fx/MET_FX_GlowHalo.png` (256 × 256, transparente : cœur blanc, 4 rayons, halo et anneau bleus) + PointLight bleue au repère `Light` ; pulsation lente (≤ 1 par seconde, NARRATIVE_BIBLE §10 sécurité photosensible), effet **local** par joueur. Avant le chapitre 8 : aucun objet bleu lumineux visible de près (CHAPITRES_02_07 §5) : le support reste au sommet, hors d'atteinte, ou la lentille passe en `GlassDark` par le code.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Light` | (0,00 ; 5,55 ; 0,00) | — |
| `Halo` | (0,00 ; 5,55 ; 0,00) | — |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |
|---|---|---|---|---|---|
| `MET_Story_Envelope` | enveloppe à cachet de cire (planche 85 ; trouvailles d'Émile) | 1,50 × 0,13 × 1,00 | 204 / 400 | 3 | `assets/models/kit_story/envelope.fbx` |
| `MET_Story_Letter` | lettre manuscrite pliée (planche 85 ; lettre d'Émile) | 1,30 × 0,08 × 1,75 | 35 / 200 | 3 | `assets/models/kit_story/letter.fbx` |
| `MET_Story_Journal` | journal en cuir à sangle (planche 85) | 1,59 × 0,50 × 2,27 | 288 / 700 | 5 | `assets/models/kit_story/journal.fbx` |
| `MET_Story_Map` | carte ancienne déchirée (planche 85 ; morceaux de carte) | 2,39 × 0,08 × 1,96 | 115 / 300 | 3 | `assets/models/kit_story/map.fbx` |
| `MET_Story_Photo` | photo ancienne (planche 85) | 1,50 × 0,10 × 1,05 | 24 / 100 | 3 | `assets/models/kit_story/photo.fbx` |
| `MET_Story_LanternBrass` | lanterne-tempête en laiton (planche 85 ; lanterne de Marcel) | 0,72 × 1,47 × 0,72 | 1120 / 1200 | 4 | `assets/models/kit_story/lanternbrass.fbx` |
| `MET_Story_OldCabin_1` | vieille cabine n° 1 des années 1960 (planche 84 ; prologue, vestiges) | 8,63 × 13,55 × 10,96 | 2432 / 6000 | 8 | `assets/models/kit_story/oldcabin_1.fbx` |
| `MET_Story_Pulley_Bent` | grande poulie tordue du vieux télésiège (planche 52) | 4,90 × 4,86 × 2,57 | 730 / 1400 | 4 | `assets/models/kit_story/pulley_bent.fbx` |
| `MET_Story_Motor_Rusty` | moteur rouillé d'origine de la gare (planche 52) | 5,41 × 2,25 × 3,80 | 1712 / 2600 | 6 | `assets/models/kit_story/motor_rusty.fbx` |
| `MET_Story_GlowBeacon` | support de la Lueur au sommet (planche 86) + image du halo | 4,18 × 6,38 × 3,80 | 555 / 1500 | 6 | `assets/models/kit_story/glowbeacon.fbx` |

**10 objets** : 7215 triangles en tout, de 24 à 2432 par objet.

## Où les poser

- **Trouvailles d'Émile** (CHAPITRE_01 §4.4) : `Envelope` posée à l'endroit du texte de lieu (quai de la gare, derrière le guichet…) ; ouverture = interface (ui-ux).
- **Lettre d'Émile** (prologue, bannière) : `Letter` ; **morceaux de carte** : `Map` (une seule carte ; un morceau = même modèle réduit ou recadré par l'interface).
- **Marcel** : `LanternBrass` en main (repère `Handle`) dans les scènes du soir ; **journal** et **photo** : objets du musée et des fins de chapitre (souvenirs).
- **Prologue** : `OldCabin_1` glisse le long du câble (repère `TrackCable`) jusqu'à la gare historique ; **vestiges** : même cabine, groupe `Glass` caché, posée à l'arrivée.
- **Vieux télésiège** (chapitres 2 et 3) : `Pulley_Bent` et `Motor_Rusty` aux emplacements des morceaux à réparer, à côté de `MET_Lift_ChairSeat_A` ; une fois réparés : `MET_Tree_LiftMotor`.
- **Lueur** : `GlowBeacon` au sommet du massif (`MET_Map.Massif.Summit`) ; halo et lumière par le code.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Story`) :
   - `FinishImport { name = "MET_Story_Envelope", folder = "Story", x = 1.5, y = 0.13, z = 1, parts = 3 }`
   - `FinishImport { name = "MET_Story_Letter", folder = "Story", x = 1.3, y = 0.08, z = 1.75, parts = 3 }`
   - `FinishImport { name = "MET_Story_Journal", folder = "Story", x = 1.59, y = 0.5, z = 2.27, parts = 5 }`
   - `FinishImport { name = "MET_Story_Map", folder = "Story", x = 2.39, y = 0.08, z = 1.96, parts = 3 }`
   - `FinishImport { name = "MET_Story_Photo", folder = "Story", x = 1.5, y = 0.1, z = 1.05, parts = 3 }`
   - `FinishImport { name = "MET_Story_LanternBrass", folder = "Story", x = 0.72, y = 1.47, z = 0.72, parts = 4 }`
   - `FinishImport { name = "MET_Story_OldCabin_1", folder = "Story", x = 8.63, y = 13.55, z = 10.96, parts = 8 }`
   - `FinishImport { name = "MET_Story_Pulley_Bent", folder = "Story", x = 4.9, y = 4.86, z = 2.57, parts = 4 }`
   - `FinishImport { name = "MET_Story_Motor_Rusty", folder = "Story", x = 5.41, y = 2.25, z = 3.8, parts = 6 }`
   - `FinishImport { name = "MET_Story_GlowBeacon", folder = "Story", x = 4.18, y = 6.38, z = 3.8, parts = 6 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_kit_story_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `PaperOld`, `Wax`, `LetterPaper`, `MapPaper`, `PhotoPrint`, `LeatherTan`, `Brass`, `LampGlass`, `PaintGreen` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- 4 images à envoyer (lettre, carte, photo, halo) : sans image, les feuilles gardent leur couleur de papier.
- Photo : silhouettes simples en sépia (aucun visage détaillé, l'homme au chapeau a le visage dans l'ombre comme sur la planche) ; un vrai portrait d'Émile demanderait une image faite à la main par le créateur ou un artiste.
- Cabine : rivets, rouille et salissures de la planche non modélisés (couleurs unies) ; câble non modélisé (repères).
- Lueur : effet (BillboardGui, PointLight, pulsation) à coder par le Lead ; l'objet n'est qu'un support.
- Ressources gratuites (DEC-083) : aucune ressource déjà téléchargée ne suit ces planches ; Poly Haven propose des lanternes CC0, mais pas la lanterne-tempête de la planche : tout est modélisé.
