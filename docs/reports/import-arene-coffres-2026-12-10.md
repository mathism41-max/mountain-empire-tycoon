# Import — Arène d'ouverture des coffres « grotte de glace » et 7 coffres de rareté — 2026-12-10

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu. Import seulement après le « oui » du créateur pour ce lot (DEC-025).

Commande : Studio Director, DEC-133 (arène 3D séparée, grotte de glace, socle hexagonal lumineux, objets en cercle sur de petits socles, coffres Commun bois → Divin arc-en-ciel, Limited en obsidienne), avec DEC-129 et DEC-130 (bande qui défile gardée en stock). Ajout validé le 2026-12-10 : mouvements des coffres (JSON + aperçus MP4).

## Fichiers

- Scripts (régénérables, rien à la main) : `tools/blender/model_chest_arena.py` (modèles, planches, fiche, finition) puis `tools/blender/anim_chest_arena.py` (mouvements, aperçus MP4) :
  `blender --background --factory-startup --python tools/blender/model_chest_arena.py -- . [--no-render]`
- Source : `assets/blender/chest_arena/chest_arena.blend`
- Export : `assets/models/chest_arena/arena_cave_a.fbx` (292 Ko) → `MET_ChestArena_Cave_A`
- Export : `assets/models/chest_arena/arena_plinth_a.fbx` (25 Ko) → `MET_ChestArena_Plinth_A`
- Export : `assets/models/chest_arena/chest_kit_a.fbx` (204 Ko) → `MET_ChestArena_ChestKit_A`
- Planche : `assets/models/chest_arena/arena_ice_CameraChest.png`
- Planche : `assets/models/chest_arena/arena_ice_CameraStart.png`
- Planche : `assets/models/chest_arena/arena_ice_CameraZoom.png`
- Planche : `assets/models/chest_arena/arena_obsidian.png`
- Planche : `assets/models/chest_arena/chests_rarity_sheet.png`
- Finition Studio : `tools/blender/finish_arene_coffres_studio.luau` (généré, non exécuté)
- Mouvements : `assets/animations/coffres/<Rareté>.json` (7 fichiers), `index.json`, aperçus `assets/animations/coffres/apercu_<rareté>.mp4`

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Triangles / budget | MeshParts | Size Studio X × Y × Z (studs) | Centre (X ; Z) |
|---|---|---|---|---|---|
| `MET_ChestArena_Cave_A` | grotte de glace (arène) | 6774 / 25000 | 14 | 71,00 × 23,03 × 71,00 | 0,000 ; 0,000 |
| `MET_ChestArena_Plinth_A` | petit socle flottant d'un objet | 134 / 400 | 3 | 2,84 × 1,25 × 2,46 | 0,000 ; 0,000 |
| `MET_ChestArena_ChestKit_A` | kit des 7 coffres de rareté | 4708 / — | 21 | 7,29 × 5,29 × 4,13 | 0,000 ; 0,000 |

**Total des 3 FBX : 11616 triangles.** Scène vue : arène + 10 socles (même MeshId) + 1 coffre (≤ 2000) = **10114 triangles au plus, hors objets tirés** (budget proposé pour toute l'arène : 25000 ; il reste ~14886 triangles pour les 10 objets).

Repère : studs, repère du pivot de chaque modèle après `FinishImport` (au sol, au centre, **face avant vers −Z** : la caméra de l'arène est côté −Z et regarde vers +Z). Dans les planches Blender, la caméra regarde vers −Y : +X apparaît à gauche de l'image, comme dans Studio vu depuis −Z.

## `MET_ChestArena_Cave_A` — grotte de glace

Grotte fermée (coque 71 × 23 studs, sol utile de 60 studs), **sol à Y = 0**, caméra fixe face au socle. Socle hexagonal à 3 gradins (pierre bleu nuit, dalle de glace translucide, lueur de rareté dessous et aux arêtes), cercle de **10 petits socles flottants à 10 studs** du centre (bas à 1.4 stud, dessus à 2.65), anneau lumineux au sol sous le cercle, **halo hexagonal** derrière le coffre, 3 arches de glace à facettes, stalactites et grappes de cristaux translucides, 4 grappes de cristaux lumineux (sources motivées des contre-jours), 16 éclats flottants en 2 pièces animables, congères.

| MeshPart (FBX) | Triangles | Look glace | Look obsidienne (Limited) | Nom après finition et rôle |
|---|---|---|---|---|
| `MET_ChestArena_Cave_A_Anchor` | 8 | invisible | invisible | repère d'emprise (2 micro-tétraèdres), Transparency 1 |
| `MET_ChestArena_Cave_A_Crystals_CrystalGlow` | 394 | Neon #7FE9FF | Neon #A46BFF | `Crystals` : 4 grappes de cristaux lumineux (sources des lumières `CrystalLight_*`) |
| `MET_ChestArena_Cave_A_Drift_Snow` | 220 | Snow #EAF2FB | Slate #2E2838 | `Drift` : congères au pied des parois |
| `MET_ChestArena_Cave_A_FloatA_ClearIce` | 80 | Glass #CFF1FF, transp. 0,30 | Glass #3B2A5E, transp. 0,25 | `FloatA` : 8 éclats flottants (montent et descendent, phase 0) |
| `MET_ChestArena_Cave_A_FloatB_ClearIce` | 80 | Glass #CFF1FF, transp. 0,30 | Glass #3B2A5E, transp. 0,25 | `FloatB` : 8 éclats flottants (phase opposée) |
| `MET_ChestArena_Cave_A_Floor_FloorIce` | 1104 | Ice #A9D2EE, refl. 0,05 | Glass #0E0C13, refl. 0,25 | `Floor` : sol de glace |
| `MET_ChestArena_Cave_A_Frame_DeepIce` | 1443 | Ice #6FB2E0 | Glass #241B36, refl. 0,20 | `Frame` : arches, pieds de cristaux, incrustations du sol (glace profonde) |
| `MET_ChestArena_Cave_A_Halo_Rarity` | 408 | Neon #7FE6FF | Neon #9B5CFF | `Halo` : hexagone, cercle et 6 pointes derrière le coffre (**couleur de rareté**, tourne autour de `HaloCenter`) |
| `MET_ChestArena_Cave_A_Orbit_Rarity` | 128 | Neon #7FE6FF | Neon #9B5CFF | `Orbit` : anneau lumineux au sol sous le cercle des socles (**couleur de rareté**) |
| `MET_ChestArena_Cave_A_PedGlow_Rarity` | 364 | Neon #7FE6FF | Neon #9B5CFF | `PedGlow` : plaque sous la glace, filets des gradins, arêtes et runes (**couleur de rareté**) |
| `MET_ChestArena_Cave_A_Pedestal_PedIce` | 20 | Glass #D6F4FF, transp. 0,35 | Glass #2A1E46, transp. 0,30 | `Pedestal<Clé>` : socle hexagonal (pierre, dalle de glace translucide) |
| `MET_ChestArena_Cave_A_Pedestal_PedStone` | 84 | Slate #2C3A55 | Basalt #110F15 | `Pedestal<Clé>` : socle hexagonal (pierre, dalle de glace translucide) |
| `MET_ChestArena_Cave_A_Shell_CaveIce` | 840 | Glacier #7BB1DA | Glass #1A1622, refl. 0,10 | `Shell` : coque de la grotte (normales vers l'intérieur : invisible de l'extérieur) |
| `MET_ChestArena_Cave_A_Spikes_ClearIce` | 1601 | Glass #CFF1FF, transp. 0,30 | Glass #3B2A5E, transp. 0,25 | `Spikes` : stalactites, cristaux des parois, glaçons des arches (translucides) |

**Variante Limited** : mêmes MeshParts ; la finition pose sur chaque pièce `MET_Obsidian_Color`, `MET_Obsidian_Material`, `MET_Obsidian_Transparency`, `MET_Obsidian_Reflectance`, et crée une copie `MET_ChestArena_Cave_A_Obsidian` (attribut `Look` = `Obsidian`) dans le même dossier (`MAKE_OBSIDIAN_COPY`). Le code peut aussi basculer une seule arène avec ces attributs. Les pièces Neon `Rarity` portent `MET_RarityColor = true` : couleur posée par le code.

Repères (Attachments sous la Part invisible `Markers`, repère du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation | Usage |
|---|---|---|---|
| `ChestSpot` | (0,00 ; 1,70 ; 0,00) | LookVector (0,00 ; 0,00 ; -1,00) | dessus du socle : y poser le pivot du coffre (face avant vers la caméra) |
| `PedestalLight` | (0,00 ; 1,00 ; 0,00) | — | PointLight de rareté sous le coffre (sans ombre : traverse le socle) |
| `BurstOrigin` | (0,00 ; 4,70 ; 0,00) | LookVector (0,00 ; 1,00 ; 0,00) | départ de l'explosion de rayons (LookVector vers le haut) |
| `RingCenter` | (0,00 ; 1,40 ; 0,00) | — | centre du cercle des socles, au niveau du bas des socles |
| `Slot_01` | (0,00 ; 1,40 ; -10,00) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 01 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `Slot_02` | (-5,88 ; 1,40 ; -8,09) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 02 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `Slot_03` | (-9,51 ; 1,40 ; -3,09) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 03 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `Slot_04` | (-9,51 ; 1,40 ; 3,09) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 04 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `Slot_05` | (-5,88 ; 1,40 ; 8,09) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 05 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `Slot_06` | (-0,00 ; 1,40 ; 10,00) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 06 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `Slot_07` | (5,88 ; 1,40 ; 8,09) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 07 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `Slot_08` | (9,51 ; 1,40 ; 3,09) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 08 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `Slot_09` | (9,51 ; 1,40 ; -3,09) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 09 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `Slot_10` | (5,88 ; 1,40 ; -8,09) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 10 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `WinSlot` | (0,00 ; 1,40 ; -10,00) | LookVector (0,00 ; 0,00 ; -1,00) | = `Slot_01` : place devant la caméra où la roue s'arrête sur l'objet gagné |
| `HaloCenter` | (0,00 ; 10,50 ; 15,00) | LookVector (0,00 ; 0,00 ; -1,00) | centre du halo (LookVector vers la caméra) : axe de sa rotation lente |
| `HaloLight` | (0,00 ; 10,50 ; 13,50) | — | PointLight de rareté devant le halo |
| `CrystalLight_1` | (-13,95 ; 5,50 ; 12,09) | — | PointLight d'ambiance au-dessus d'une grappe de cristaux lumineux |
| `CrystalLight_2` | (13,95 ; 5,50 ; 12,09) | — | PointLight d'ambiance au-dessus d'une grappe de cristaux lumineux |
| `CrystalLight_3` | (-18,60 ; 5,50 ; -3,72) | — | PointLight d'ambiance au-dessus d'une grappe de cristaux lumineux |
| `CrystalLight_4` | (18,60 ; 5,50 ; -3,72) | — | PointLight d'ambiance au-dessus d'une grappe de cristaux lumineux |
| `KeyLight` | (0,00 ; 17,00 ; -14,00) | LookVector (0,00 ; -0,69 ; 0,72) | SpotLight principale (LookVector vers le coffre) |
| `RimLight_L` | (-12,00 ; 12,00 ; 12,00) | LookVector (0,64 ; -0,44 ; -0,64) | contre-jour côté −X (SpotLight, LookVector vers le coffre) |
| `RimLight_R` | (12,00 ; 12,00 ; 12,00) | LookVector (-0,64 ; -0,44 ; -0,64) | contre-jour côté +X (SpotLight, LookVector vers le coffre) |
| `FillLight` | (0,00 ; 2,50 ; -12,00) | — | débouchage doux, devant, bas |
| `CameraStart` | (0,00 ; 11,50 ; -22,50) | LookVector (0,00 ; -0,33 ; 0,94) | caméra fixe d'ouverture (LookVector = visée) |
| `CameraZoom` | (0,00 ; 5,40 ; -15,20) | LookVector (0,00 ; -0,32 ; 0,95) | caméra rapprochée sur l'objet gagné (`WinSlot`) |
| `CameraChest` | (0,00 ; 7,00 ; -11,00) | LookVector (0,00 ; -0,27 ; 0,96) | caméra rapprochée sur le coffre (ouverture) |
| `DustEmitter_1` | (0,00 ; 14,00 ; 4,00) | — | poussière de givre (haut, au-dessus du socle) |
| `DustEmitter_2` | (0,00 ; 9,00 ; -6,00) | — | poussière de givre (devant) |

Attributs de `Markers` : `RingRadius` = 10, `SlotCount` = 10, `PlinthHeight` = 1.25, `CameraStartFov` = 50, `CameraZoomFov` = 40, `CameraChestFov` = 45 (FieldOfView vertical de Roblox).
Rayon proposé du cercle : **10 studs pour 8 à 12 socles** (à 12 : 5,2 studs d'un centre à l'autre, socles de 2,8 studs) ; au-delà de 11 studs, le socle de devant sort du cadre de `CameraStart`. Les repères `Slot_*` donnent la disposition par défaut à 10 ; pour N socles : `RingCenter * CFrame.Angles(0, θ, 0) * CFrame.new(0, 0, -10)`, θ = 2π·i/N, i = 0 devant la caméra.

Collisions : dossier `Colliders`, 2 Parts invisibles (`Floor`, `Pedestal`) au cas où un avatar serait montré ; aucune MeshPart ne collisionne.

### Lumières proposées (créées par la finition sous les repères, `CREATE_LIGHTS = true`)

| Repère | Classe | Couleur glace | Couleur obsidienne | Brightness | Range | Angle | Ombres |
|---|---|---|---|---|---|---|---|
| `KeyLight` | SpotLight | #E4F6FF | #F1E6FF | 3,0 | 40 | 55 | oui |
| `RimLight_L` | SpotLight | #6FD3FF | #9B5CFF | 4,0 | 34 | 45 | non |
| `RimLight_R` | SpotLight | #9FE8FF | #2BD9C6 | 4,0 | 34 | 45 | non |
| `HaloLight` | PointLight | **rareté** | **rareté** | 3,0 | 24 | — | non |
| `PedestalLight` | PointLight | **rareté** | **rareté** | 2,0 | 14 | — | non |
| `FillLight` | PointLight | #BFE4FF | #6A4C9C | 0,8 | 28 | — | non |
| `CrystalLight_1` | PointLight | #7FE9FF | #A46BFF | 1,2 | 16 | — | non |
| `CrystalLight_2` | PointLight | #7FE9FF | #A46BFF | 1,2 | 16 | — | non |
| `CrystalLight_3` | PointLight | #7FE9FF | #2BD9C6 | 1,2 | 16 | — | non |
| `CrystalLight_4` | PointLight | #7FE9FF | #2BD9C6 | 1,2 | 16 | — | non |

- Chaque lumière porte `MET_IceColor`, `MET_ObsidianColor`, `MET_RarityColor` (true = couleur posée par le code). 10 lumières, **une seule avec ombres** (KeyLight). En qualité basse (mobile), le Lead peut couper `CrystalLight_*` et `FillLight` : les cristaux Neon restent lumineux.
- Ambiance proposée pendant la scène (posée par le code, rétablie à la sortie) : `Lighting.Ambient` #1E2A3A (obsidienne #1C1426), `Bloom` Intensity 0,6, Size 24, Threshold 1,6 (fait briller les Neon), `ColorCorrection` Saturation 0,1, Contrast 0,08. La grotte est fermée : le soleil n'y entre pas (Future). **À vérifier en Studio** : coque `Glacier`, pièces `Glass` translucides et obsidienne `Glass` en qualité basse.
- Placement : loin de la carte (ex. Y = −500 ou X = 20 000), arène ancrée ; avec StreamingEnabled, la cloner côté client ou `RequestStreamAroundAsync` avant la transition.
- Monde vivant (DEC-103), proposé pour le Lead : `ParticleEmitter` de givre aux repères `DustEmitter_*` (image `MET_FX_FrostSparkle.png` déjà envoyée, Rate 4, Lifetime 4 à 6 s, Speed 0,3, #DDF4FF / obsidienne #C9B5FF) ; `FloatA` / `FloatB` montent et descendent de 0,4 stud en 3,2 s (Sine, phases opposées) ; `Halo` fait un tour en 20 s autour de `HaloCenter` (accélère pendant la roue) ; `Orbit` et `PedGlow` pulsent doucement. **Option « réduire les mouvements »** : éclats et halo immobiles, poussière coupée, la caméra coupe au lieu de zoomer.

## `MET_ChestArena_Plinth_A` — petit socle flottant d'un objet

134 triangles, 3 MeshParts, 2,84 × 1,25 × 2,46 studs. Hexagone de pierre, dalle de glace translucide, lueur de rareté dessous (`Glow`, `MET_RarityColor`), pointe de glace dessous (il flotte). **Un seul modèle cloné N fois** par le code (même MeshId). Repères `ItemSpot` (dessus, LookVector vers −Z : pivot de l'objet) et `GlowCenter`. Même look glace / obsidienne que l'arène (attributs `MET_Obsidian_*`).

| MeshPart | Triangles | Nom après finition |
|---|---|---|
| `MET_ChestArena_Plinth_A_Body_PedStone` | 20 | `Body` : corps du socle (pierre) |
| `MET_ChestArena_Plinth_A_Glow_Rarity` | 84 | `Glow` : plaque sous la glace et filet (**couleur de rareté**) |
| `MET_ChestArena_Plinth_A_Top_PedIce` | 30 | `Top` : dalle de glace et pointe dessous |

## `MET_ChestArena_ChestKit_A` — gabarit commun et 7 coffres de rareté

**Même gabarit pour les 7** (caisse 4,4 × 3,0 studs, couvercle en voûte, 3,4 studs de haut fermé, 4 à 5 avec les ornements) : 5 pièces partagées (`Body`, `Lid`, `Trim`, `LidTrim`, `Glow`) + les ornements du palier (gemmes `Gem` partagées d'Épique à Limited). Le FBX contient toutes les pièces superposées ; la finition construit `MET_Assets.ChestArena.Chests.<Rareté>` en **clonant** les pièces utiles (mêmes MeshId) et en posant matière et couleur par rareté. Crescendo à trois indices : **matière** (bois → fer riveté → laque bleue et cristaux → or → laque rouge et braise → nacre et or blanc → obsidienne), **silhouette** (voûte nue → poignées → cimier de cristaux → couronne → cornes et flammes → ailes, étoile et halo → éclats) et **lumière** (aucune → gemmes Neon → veines → aura arc-en-ciel → liseré irisé).

| Coffre | Triangles / 2 000 | MeshParts | Size Studio X × Y × Z | Pièces en plus du gabarit | Corps ; ferrures ; ornements |
|---|---|---|---|---|---|
| **Commun** (`Common`) | 1052 | 5 | 4,56 × 3,61 × 3,41 | — | Wood #8A5A34 ; Metal #2A2D33 (+ SurfaceAppearance `rough_wood` déjà envoyée) |
| **Rare** (`Rare`) | 1618 | 7 | 4,75 × 3,66 × 3,41 | `RareBase`, `RareLid` | Metal #6B7179 ; Metal #2A2D33 ; RareBase Metal #3A3E45, RareLid Metal #3A3E45 |
| **Épique** (`Epic`) | 1266 | 7 | 4,78 × 4,60 × 3,41 | `Gem`, `EpicLid` | SmoothPlastic #1E55D6, refl. 0,20 ; Metal #D5DBE3 ; Gem Neon #46B4FF, EpicLid Glass #9EE3FF, transp. 0,10, refl. 0,20 |
| **Légendaire** (`Legendary`) | 1858 | 8 | 4,73 × 4,59 × 3,41 | `Gem`, `LegBase`, `LegLid` | Metal #C9952C ; Metal #7A541A ; Gem Neon #FFF1C2, LegBase Foil #F2C14E, LegLid Foil #F2C14E |
| **Mythique** (`Mythic`) | 1880 | 9 | 5,58 × 4,73 × 3,41 | `Gem`, `MythBase`, `MythVein`, `MythLid` | SmoothPlastic #7A1020, refl. 0,10 ; Metal #2B1B14 ; Gem Neon #FF2D2D, MythBase Metal #B8862B, MythVein Neon #FF3A22, MythLid Neon #FF5A2A |
| **Divin** (`Divine`) | 1972 | 9 | 7,29 × 5,29 × 3,41 | `Gem`, `DivBase`, `DivLid`, `DivLidAura` | SmoothPlastic #F5F1E8, refl. 0,10 ; Metal #EFD488 ; Gem Neon #CDB8EE, DivBase Foil #F6DE95, DivLid Foil #F7E7B4, DivLidAura Neon #F0C85A |
| **Limited** (`Limited`) | 1606 | 9 | 5,50 × 4,84 × 4,08 | `Gem`, `LimBase`, `LimLid`, `LimIris` | Glass #131118, refl. 0,30 ; Metal #1B1A20 ; Gem Neon #0F6B6B, LimBase Glass #1C1726, refl. 0,35, LimLid Glass #1C1726, refl. 0,35, LimIris Neon #4B2A7A |

| MeshPart du kit (FBX) | Triangles | Raretés |
|---|---|---|
| `MET_ChestArena_ChestKit_A_Anchor` | 8 | repère d'emprise, jamais cloné |
| `MET_ChestArena_ChestKit_A_Body_WoodLight` | 204 | les 7 |
| `MET_ChestArena_ChestKit_A_DivBase_Gold` | 408 | Divine |
| `MET_ChestArena_ChestKit_A_DivLidAura_Aurora` | 264 | Divine |
| `MET_ChestArena_ChestKit_A_DivLid_Gold` | 188 | Divine |
| `MET_ChestArena_ChestKit_A_EpicLid_Crystal` | 154 | Epic |
| `MET_ChestArena_ChestKit_A_Gem_Gem` | 60 | Epic, Legendary, Mythic, Divine, Limited |
| `MET_ChestArena_ChestKit_A_Glow_Light` | 60 | les 7 |
| `MET_ChestArena_ChestKit_A_LegBase_Gold` | 640 | Legendary |
| `MET_ChestArena_ChestKit_A_LegLid_Gold` | 106 | Legendary |
| `MET_ChestArena_ChestKit_A_LidTrim_Iron` | 180 | les 7 |
| `MET_ChestArena_ChestKit_A_Lid_WoodLight` | 192 | les 7 |
| `MET_ChestArena_ChestKit_A_LimBase_Obsidian` | 320 | Limited |
| `MET_ChestArena_ChestKit_A_LimIris_Iris` | 84 | Limited |
| `MET_ChestArena_ChestKit_A_LimLid_Obsidian` | 90 | Limited |
| `MET_ChestArena_ChestKit_A_MythBase_Gold` | 324 | Mythic |
| `MET_ChestArena_ChestKit_A_MythLid_Ember` | 180 | Mythic |
| `MET_ChestArena_ChestKit_A_MythVein_Ember` | 264 | Mythic |
| `MET_ChestArena_ChestKit_A_RareBase_Iron` | 408 | Rare |
| `MET_ChestArena_ChestKit_A_RareLid_Iron` | 158 | Rare |
| `MET_ChestArena_ChestKit_A_Trim_Iron` | 416 | les 7 |

### Contrat pour le code (même contrat que `ChestOpening`, OUVERTURE_COFFRE §12)

- Rangement : `ReplicatedStorage.MET_Assets.ChestArena.Chests.<Common|Rare|Epic|Legendary|Mythic|Divine|Limited>` ; attributs `ChestRarity`, `RarityColor` (hex), `MET_AssetName` = `MET_ChestArena_Chest_<Rareté>`, `LidOpenDeg` (105), `ArenaLook` (`Ice`, ou `Obsidian` pour Limited).
- `PrimaryPart` = `Base` (caisse) ; pivot au sol, au centre, face avant (serrure) vers −Z.
- `Hinge` : Attachment sous `Base`, sur l'axe des charnières (arrière, haut de la caisse) ; `CFrame.Angles(angle, 0, 0)` avec angle **positif** = ouverture.
- `Lid` : Model (`LidShell`, `LidTrim` et ornements du couvercle), `PrimaryPart` = `LidShell`, pivot **sur la charnière**.
- `Glow` : Neon éteint #16171D au repos (lit et fente lumineuse) ; PointLight `LidLight` (Brightness 0 ; valeur d'ouverture dans `MET_OpenBrightness` : 1 en Commun → 4 en Divin et Limited, Range 8 → 16). La couleur n'apparaît **qu'une fois le couvercle ouvert** (Art Bible §47.1 ; événement `LightOn` des mouvements).
- Teinte animée (attribut `MET_ColorCycle`) : Divin `DivLidAura` et `Gem` = `Rainbow` (7 clés de l'arc-en-ciel doré, Art Bible §47.2, 4 s par tour) ; Limited `LimIris` et `Gem` = `Chameleon` (violet #4B2A7A, sarcelle #0F6B6B, vert #1F6B3A, cuivre #7A4A22, 6 à 12 s). Un seul script client pour toutes.
- `Markers` : `LidHinge`, `GlowCenter`, `BeamOrigin`, `Burst` ; `Colliders` : 1 Part `Body`.

## Mouvements des coffres (JSON rejoué par le code)

Choix : **pas de squelette, pas de Motor6D, pas d'add-on RBXMonkey** : un coffre n'a que deux corps rigides (caisse, couvercle sur sa charnière). Des CFrame rejouées par le code (TweenService ou Heartbeat) suffisent, ne demandent **aucun envoi d'animation** (ni OAuth ni Open Cloud) et gardent les MeshParts ancrées (aucune physique, aucune soudure). Les aperçus MP4 rejouent exactement les échantillons des JSON (même fonction).

Trois clips par rareté, **plus intenses et plus longs avec la rareté** (DEC-133 point 5) :

- `land` (une fois) : chute sur le socle, impact (`Impact`), rebond, petit roulis ; le couvercle saute.
- `idle` (**boucle** tant que le joueur n'a pas cliqué) : respiration, puis salve de secousses (5 battements en Commun → 17 en Divin et Limited), le couvercle claque.
- `open` (une fois) : tension (secousses qui s'accélèrent, `Rattle`), petit tassement, **le couvercle s'ouvre d'un coup** (`LidBurst`), dépasse puis rebondit sur 105°, la caisse saute et retombe (`Land`) ; `LightOn` = la lueur prend la couleur ; `Done` = la roue peut commencer.

| Rareté | Intensité | `land` (s) | `idle` boucle (s) | `open` (s) | `LidBurst` / `LightOn` (s) | Aperçu |
|---|---|---|---|---|---|---|
| Commun | 0,45 | 0,94 | 1,40 | 1,05 | 0,32 / 0,36 | `assets/animations/coffres/apercu_common.mp4` |
| Rare | 0,60 | 0,94 | 1,48 | 1,21 | 0,48 / 0,52 | `assets/animations/coffres/apercu_rare.mp4` |
| Épique | 0,75 | 0,94 | 1,56 | 1,37 | 0,64 / 0,68 | `assets/animations/coffres/apercu_epic.mp4` |
| Légendaire | 0,90 | 0,94 | 1,64 | 1,53 | 0,80 / 0,84 | `assets/animations/coffres/apercu_legendary.mp4` |
| Mythique | 1,05 | 0,94 | 1,72 | 1,69 | 0,96 / 1,00 | `assets/animations/coffres/apercu_mythic.mp4` |
| Divin | 1,20 | 0,94 | 1,80 | 1,85 | 1,12 / 1,16 | `assets/animations/coffres/apercu_divine.mp4` |
| Limited | 1,20 | 0,94 | 1,80 | 1,85 | 1,12 / 1,16 | `assets/animations/coffres/apercu_limited.mp4` |

Format de `assets/animations/coffres/<Rareté>.json` :

- `fps` = 30, `lidOpenDeg` = 105, `units` (rappel), `clips.land|idle|open` : `loop`, `duration` (s), `channels` (clés par canal : `t`, `v`, `style`, `dir` = `Enum.EasingStyle` / `Enum.EasingDirection` du segment qui **arrive** sur la clé), `events` (`t`, `name`), `samples` (une ligne par image : `t, px, py, pz, rx, ry, rz, lid`), `sampleColumns`.
- Canaux : `px, py, pz` = décalage de la caisse en studs dans le repère du pivot du coffre (Y vers le haut) ; `rx, ry, rz` = degrés ; `lid` = degrés autour de `Hinge` (0 fermé, 105 ouvert). Canal absent = 0.
- Le plus simple et le plus sûr : **interpoler les `samples`** (30 Hz, linéaire entre deux lignes). Les clés servent si le Lead préfère TweenService.

Lecture (esquisse pour le Lead, à adapter) :

```lua
-- rest = chest:GetPivot() au repos ; hingeLocal = rest:ToObjectSpace(chest.Base.Hinge.WorldCFrame), lu au repos
local function pose(chest: Model, rest: CFrame, hingeLocal: CFrame, s: { number })
	local body = rest * CFrame.new(s[2], s[3], s[4]) * CFrame.Angles(math.rad(s[5]), math.rad(s[6]), math.rad(s[7]))
	chest:PivotTo(body) -- le Lid suit (descendant)
	(chest:FindFirstChild("Lid") :: Model):PivotTo(body * hingeLocal * CFrame.Angles(math.rad(s[8]), 0, 0))
end
```

« Réduire les mouvements » : jouer `land` et `open` sans secousses (garder `py` et `lid`, `rx`, `ry`, `rz` à 0) et remplacer `idle` par la respiration seule (`py`).

## Checklist d'import (Studio Director, DEC-025, après le « oui » du créateur)

1. Créer `ReplicatedStorage.MET_Assets.ChestArena` s'il n'existe pas (FinishImport ne crée pas le dossier).
2. Open Cloud `POST /assets/v1/assets` : **un seul envoi par FBX** (type Model, **3 envois**), puis `insert_asset` dans `Workspace.MET_ImportStaging`. Aucune image nouvelle (SurfaceAppearance du coffre Commun = IDs déjà envoyés). Les JSON et MP4 ne s'envoient pas (données pour le code, aperçus).
3. `FinishImport` (contrôle ± 2 %) :
   - `FinishImport { name = "MET_ChestArena_Cave_A", folder = "ChestArena", x = 71, y = 23.03, z = 71, parts = 14 }`
   - `FinishImport { name = "MET_ChestArena_Plinth_A", folder = "ChestArena", x = 2.84, y = 1.25, z = 2.46, parts = 3 }`
   - `FinishImport { name = "MET_ChestArena_ChestKit_A", folder = "ChestArena", x = 7.29, y = 5.29, z = 4.13, parts = 21 }`
4. Sélectionner les 3 Models, coller `tools/blender/finish_arene_coffres_studio.luau` ; sortie attendue : `[MET] MET_ChestArena_Cave_A : 14 MeshParts, 30 repères, 10 lumières, 2 Parts de collision, look Ice ; copie MET_ChestArena_Cave_A_Obsidian (look Obsidian)`, une ligne pour le socle, une ligne pour le kit (7 coffres construits), puis `3 modèle(s) finis`.
5. Clés hors palette (`CaveIce`, `FloorIce`, `DeepIce`, `ClearIce`, `PedStone`, `PedIce`, `Rarity`, `CrystalGlow`, `Gem`, `Crystal`, `Gold`, `Ember`, `Aurora`, `Obsidian`, `Iris`) : ApplyPalette peut afficher « clé inconnue », sans conséquence (la finition pose matières et couleurs).
6. Contrôle sur une copie posée hors carte (supprimée après) : grotte vue de `CameraStart` (FOV 50), un coffre de chaque rareté sur `ChestSpot`, couvercle à 105° autour de `Hinge` (vers l'arrière) ; captures en qualité **haute et basse**, éclairage Realistic, glace et obsidienne : `docs/reports/import-arene-coffres-studio-<date>.jpg`.

## Limites

- Rien n'est importé ni vu dans Studio : rendu des matières `Glacier`, `Ice`, `Glass` translucides et de l'obsidienne en qualité basse, sens d'ouverture et lumières à confirmer au premier essai (point 6).
- Les planches sont des rendus Blender (Eevee) avec des lumières **équivalentes** aux propositions, pas des captures Roblox ; les objets sur les petits socles sont des octaèdres factices.
- Coque à facettes (40 × 11), arches en blocs de glace à facettes (pas de sculpture) ; aucune texture (matières Roblox seulement), sauf le bois du coffre Commun.
- **Écart à signaler** : DEC-133 décrit le coffre Épique « bleu brillant » (fait ainsi) alors que la couleur de la rareté Épique est violette (`Config/Rarities`, #9650C8) : lueur, halo et socle prennent le violet, le coffre reste bleu. À trancher par le créateur si besoin.
- Art Bible §47.2 dit que Limited « ne sort jamais d'un coffre » ; DEC-133 prévoit un « coffre Limited » : le modèle existe, son usage reste à décider (Design).
- Aucun son ; les mouvements sont des données que le Lead rejoue (rien n'est lu par le jeu aujourd'hui).
