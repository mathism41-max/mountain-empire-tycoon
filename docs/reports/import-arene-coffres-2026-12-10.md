# Import — Arène d'ouverture des coffres « grotte de glace » et 7 coffres de rareté — 2026-12-10

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu. Import seulement après le « oui » du créateur pour ce lot (DEC-025).

Commande : Studio Director, DEC-133 (arène 3D séparée, grotte de glace, socle hexagonal lumineux, objets en cercle sur de petits socles, coffres Commun bois → Divin arc-en-ciel, Limited en obsidienne), avec DEC-129 et DEC-130 (bande qui défile gardée en stock). Ajout validé le 2026-12-10 : mouvements des coffres (JSON + aperçus MP4).

**V2 (2026-12-10, soir)** : refaite d'après les 11 designs du créateur (`assets/references/coffres-arene-2026-12-10/`, 01 à 11) : plus de détails sur les coffres et les arènes, **coffre Épique violet** (#9650C8, Config/Rarities). Planches **avant (V1) | après (V2) | design** : `compare_arena_ice.png` (design 02), `compare_arena_obsidian.png` (design 01), `compare_chests.png` (design 04, en bas). Mêmes caméras qu'en V1. Les JSON de mouvements n'ont pas changé (charnière au même axe) ; seuls les aperçus MP4 sont refaits.

## Fichiers

- Scripts (régénérables, rien à la main) : `tools/blender/model_chest_arena.py` (modèles, planches, fiche, finition) puis `tools/blender/anim_chest_arena.py` (mouvements, aperçus MP4) :
  `blender --background --factory-startup --python tools/blender/model_chest_arena.py -- . [--no-render]`
- Source : `assets/blender/chest_arena/chest_arena.blend`
- Export : `assets/models/chest_arena/arena_cave_a.fbx` (413 Ko) → `MET_ChestArena_Cave_A`
- Export : `assets/models/chest_arena/arena_plinth_a.fbx` (27 Ko) → `MET_ChestArena_Plinth_A`
- Export : `assets/models/chest_arena/chest_kit_a.fbx` (219 Ko) → `MET_ChestArena_ChestKit_A`
- Planche : `assets/models/chest_arena/arena_ice_CameraChest.png`
- Planche : `assets/models/chest_arena/arena_ice_CameraStart.png`
- Planche : `assets/models/chest_arena/arena_ice_CameraZoom.png`
- Planche : `assets/models/chest_arena/arena_obsidian.png`
- Planche : `assets/models/chest_arena/chests_closeup_sheet.png`
- Planche : `assets/models/chest_arena/chests_rarity_sheet.png`
- Planche : `assets/models/chest_arena/compare_arena_ice.png`
- Planche : `assets/models/chest_arena/compare_arena_obsidian.png`
- Planche : `assets/models/chest_arena/compare_chests.png`
- Finition Studio : `tools/blender/finish_arene_coffres_studio.luau` (généré, non exécuté)
- Mouvements : `assets/animations/coffres/<Rareté>.json` (7 fichiers), `index.json`, aperçus `assets/animations/coffres/apercu_<rareté>.mp4`

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Triangles / budget | MeshParts | Size Studio X × Y × Z (studs) | Centre (X ; Z) |
|---|---|---|---|---|---|
| `MET_ChestArena_Cave_A` | grotte de glace (arène) | 9091 / 20000 | 20 | 71,00 × 23,03 × 71,00 | 0,000 ; 0,000 |
| `MET_ChestArena_Plinth_A` | socle de pierre d'un objet (posé au sol) | 224 / 400 | 3 | 3,00 × 1,90 × 2,60 | 0,000 ; 0,000 |
| `MET_ChestArena_ChestKit_A` | kit des 7 coffres de rareté | 4161 / — | 28 | 7,29 × 5,42 × 4,13 | 0,000 ; 0,000 |

**Total des 3 FBX : 13476 triangles.** Scène vue : arène + 10 socles (même MeshId) + 1 coffre (≤ 2500) = **13831 triangles au plus, hors objets tirés** (budget proposé pour toute l'arène : 20000 ; il reste ~6169 triangles pour les 10 objets).

Repère : studs, repère du pivot de chaque modèle après `FinishImport` (au sol, au centre, **face avant vers −Z** : la caméra de l'arène est côté −Z et regarde vers +Z). Dans les planches Blender, la caméra regarde vers −Y : +X apparaît à gauche de l'image, comme dans Studio vu depuis −Z.

## `MET_ChestArena_Cave_A` — grotte de glace

Grotte fermée (coque 71 × 23 studs, sol utile de 60 studs), **sol à Y = 0**, caméra fixe face au socle. V2 (designs 01 à 03) : **socle à 3 gradins de glace claire bordés de filets d'or**, dalle translucide sur la lueur de rareté, incrustations « trait - losange - trait », **escalier de 3 marches** à chevrons d'or, cadre d'or hexagonal au sol ; **cercle de runes** (4 cercles, 128 runes inventées, pièces plates) ; cercle de **10 socles de pierre gravée posés au sol à 10 studs** (dessus à 1.9, l'objet flotte 0.55 stud au-dessus) ; **cadre hexagonal d'or à runes** derrière le coffre (arêtes et pointes lumineuses, anneau de rareté) ; 3 arches de blocs de glace ; stalactites, grappes de cristaux (dont 2 au premier plan) ; 4 grappes lumineuses (sources des contre-jours) ; 16 éclats flottants en 2 pièces ; congères ; **fissures** plates (givre blanc en glace, **veines violettes lumineuses** en obsidienne) ; 4 **rayons de lumière** tombant du plafond derrière le coffre.

| MeshPart (FBX) | Triangles | Look glace | Look obsidienne (Limited) | Nom après finition et rôle |
|---|---|---|---|---|
| `MET_ChestArena_Cave_A_Anchor` | 8 | invisible | invisible | repère d'emprise (2 micro-tétraèdres), Transparency 1 |
| `MET_ChestArena_Cave_A_Crystals_CrystalGlow` | 394 | Neon #7FE9FF | Neon #A46BFF | `Crystals` : 4 grappes de cristaux lumineux (sources des lumières `CrystalLight_*`) |
| `MET_ChestArena_Cave_A_Drift_Snow` | 220 | Snow #EAF2FB | Slate #2E2838 | `Drift` : congères au pied des parois |
| `MET_ChestArena_Cave_A_Filet_Filet` | 416 | Foil #E8B84A, refl. 0,10 | Neon #9B5CFF | `Filet` : filets d'or des gradins, cadre hexagonal au sol, chevrons de l'escalier (violet lumineux en obsidienne) |
| `MET_ChestArena_Cave_A_FloatA_ClearIce` | 80 | Glass #CFF1FF, transp. 0,30 | Glass #3B2A5E, transp. 0,25 | `FloatA` : 8 éclats flottants (montent et descendent, phase 0) |
| `MET_ChestArena_Cave_A_FloatB_ClearIce` | 80 | Glass #CFF1FF, transp. 0,30 | Glass #3B2A5E, transp. 0,25 | `FloatB` : 8 éclats flottants (phase opposée) |
| `MET_ChestArena_Cave_A_Floor_FloorIce` | 1104 | Ice #A9D2EE, refl. 0,05 | Glass #0E0C13, refl. 0,25 | `Floor` : sol de glace |
| `MET_ChestArena_Cave_A_Frame_DeepIce` | 1402 | Ice #6FB2E0 | Glass #241B36, refl. 0,20 | `Frame` : arches de blocs de glace, pieds de cristaux, 12 barres de glace autour du cercle |
| `MET_ChestArena_Cave_A_HaloRunes_Rune` | 158 | Neon #8FE8FF | Neon #B07CFF | `HaloRunes` : 30 runes plates sur le cadre (tournent avec le cadre) |
| `MET_ChestArena_Cave_A_Halo_Gold` | 64 | Foil #E8B84A, refl. 0,10 | Foil #C9A04A, refl. 0,10 | `HaloGold` (cadre d'or), `HaloGoldGlow` (arêtes et 6 pointes lumineuses), `HaloRarity` (anneau, **couleur de rareté**) : cadre hexagonal derrière le coffre, tourne autour de `HaloCenter` |
| `MET_ChestArena_Cave_A_Halo_GoldGlow` | 192 | Neon #FFD36A | Neon #B07CFF | `HaloGold` (cadre d'or), `HaloGoldGlow` (arêtes et 6 pointes lumineuses), `HaloRarity` (anneau, **couleur de rareté**) : cadre hexagonal derrière le coffre, tourne autour de `HaloCenter` |
| `MET_ChestArena_Cave_A_Halo_Rarity` | 288 | Neon #7FE6FF | Neon #9B5CFF | `HaloGold` (cadre d'or), `HaloGoldGlow` (arêtes et 6 pointes lumineuses), `HaloRarity` (anneau, **couleur de rareté**) : cadre hexagonal derrière le coffre, tourne autour de `HaloCenter` |
| `MET_ChestArena_Cave_A_PedGlow_Rarity` | 212 | Neon #7FE6FF | Neon #9B5CFF | `PedGlow` : plaque sous la dalle, incrustations « trait - losange - trait » du 2e gradin (**couleur de rareté**) |
| `MET_ChestArena_Cave_A_Pedestal_DaisIce` | 96 | Glacier #8CC4E8 | Glass #17131F, refl. 0,25 | `PedestalDaisIce` / `PedestalPedIce` : 3 gradins de glace claire, escalier avant, dalle translucide |
| `MET_ChestArena_Cave_A_Pedestal_PedIce` | 20 | Glass #D6F4FF, transp. 0,35 | Glass #2A1E46, transp. 0,30 | `PedestalDaisIce` / `PedestalPedIce` : 3 gradins de glace claire, escalier avant, dalle translucide |
| `MET_ChestArena_Cave_A_Runes_Rune` | 1218 | Neon #8FE8FF | Neon #B07CFF | `Runes` : cercle de runes au sol, 4 cercles, 128 runes, graduations (pièces **plates**, 2 triangles par trait) |
| `MET_ChestArena_Cave_A_Shafts_Shaft` | 8 | Neon #FFF1C9, transp. 0,86 | Neon #B48CFF, transp. 0,86 | `Shafts` : 4 rayons de lumière plats derrière le coffre (Neon transparence 0,86, face à la caméra) |
| `MET_ChestArena_Cave_A_Shell_CaveIce` | 840 | Glacier #7BB1DA | Glass #1A1622, refl. 0,10 | `Shell` : coque de la grotte (normales vers l'intérieur : invisible de l'extérieur) |
| `MET_ChestArena_Cave_A_Spikes_ClearIce` | 1853 | Glass #CFF1FF, transp. 0,30 | Glass #3B2A5E, transp. 0,25 | `Spikes` : stalactites, cristaux des parois, glaçons des arches (translucides) |
| `MET_ChestArena_Cave_A_Veins_Vein` | 438 | Glass #E6F7FF, transp. 0,60 | Neon #9B5CFF | `Veins` : fissures plates du sol, des parois et des arches (givre blanc en glace, veines violettes en obsidienne) |

**Variante Limited** : mêmes MeshParts ; la finition pose sur chaque pièce `MET_Obsidian_Color`, `MET_Obsidian_Material`, `MET_Obsidian_Transparency`, `MET_Obsidian_Reflectance`, et crée une copie `MET_ChestArena_Cave_A_Obsidian` (attribut `Look` = `Obsidian`) dans le même dossier (`MAKE_OBSIDIAN_COPY`). Le code peut aussi basculer une seule arène avec ces attributs. Les pièces Neon `Rarity` portent `MET_RarityColor = true` : couleur posée par le code.

Repères (Attachments sous la Part invisible `Markers`, repère du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation | Usage |
|---|---|---|---|
| `ChestSpot` | (0,00 ; 1,70 ; 0,00) | LookVector (0,00 ; 0,00 ; -1,00) | dessus du socle : y poser le pivot du coffre (face avant vers la caméra) |
| `PedestalLight` | (0,00 ; 1,00 ; 0,00) | — | PointLight de rareté sous le coffre (sans ombre : traverse le socle) |
| `BurstOrigin` | (0,00 ; 4,70 ; 0,00) | LookVector (0,00 ; 1,00 ; 0,00) | départ de l'explosion de rayons (LookVector vers le haut) |
| `RingCenter` | (0,00 ; 0,00 ; 0,00) | — | centre du cercle des socles, au niveau du bas des socles |
| `Slot_01` | (0,00 ; 0,00 ; -10,00) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 01 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `Slot_02` | (-5,88 ; 0,00 ; -8,09) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 02 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `Slot_03` | (-9,51 ; 0,00 ; -3,09) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 03 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `Slot_04` | (-9,51 ; 0,00 ; 3,09) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 04 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `Slot_05` | (-5,88 ; 0,00 ; 8,09) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 05 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `Slot_06` | (-0,00 ; 0,00 ; 10,00) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 06 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `Slot_07` | (5,88 ; 0,00 ; 8,09) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 07 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `Slot_08` | (9,51 ; 0,00 ; 3,09) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 08 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `Slot_09` | (9,51 ; 0,00 ; -3,09) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 09 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `Slot_10` | (5,88 ; 0,00 ; -8,09) | LookVector (0,00 ; 0,00 ; -1,00) | petit socle n° 10 (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant) |
| `WinSlot` | (0,00 ; 0,00 ; -10,00) | LookVector (0,00 ; 0,00 ; -1,00) | = `Slot_01` : place devant la caméra où la roue s'arrête sur l'objet gagné |
| `HaloCenter` | (0,00 ; 9,90 ; 15,00) | LookVector (0,00 ; 0,00 ; -1,00) | centre du halo (LookVector vers la caméra) : axe de sa rotation lente |
| `HaloLight` | (0,00 ; 9,90 ; 13,50) | — | PointLight de rareté devant le halo |
| `Sparkle_Halo` | (0,00 ; 9,90 ; 15,00) | LookVector (0,00 ; 0,00 ; -1,00) | étincelles dorées autour du cadre (ParticleEmitter) |
| `CrystalLight_1` | (-13,95 ; 5,50 ; 12,09) | — | PointLight d'ambiance au-dessus d'une grappe de cristaux lumineux |
| `Sound_Crystal_1` | (-15,00 ; 2,00 ; 13,00) | — | tintement cristallin discret (son ponctuel) au pied d'une grappe lumineuse |
| `CrystalLight_2` | (13,95 ; 5,50 ; 12,09) | — | PointLight d'ambiance au-dessus d'une grappe de cristaux lumineux |
| `Sound_Crystal_2` | (15,00 ; 2,00 ; 13,00) | — | tintement cristallin discret (son ponctuel) au pied d'une grappe lumineuse |
| `CrystalLight_3` | (-18,60 ; 5,50 ; -3,72) | — | PointLight d'ambiance au-dessus d'une grappe de cristaux lumineux |
| `Sound_Crystal_3` | (-20,00 ; 2,00 ; -4,00) | — | tintement cristallin discret (son ponctuel) au pied d'une grappe lumineuse |
| `CrystalLight_4` | (18,60 ; 5,50 ; -3,72) | — | PointLight d'ambiance au-dessus d'une grappe de cristaux lumineux |
| `Sound_Crystal_4` | (20,00 ; 2,00 ; -4,00) | — | tintement cristallin discret (son ponctuel) au pied d'une grappe lumineuse |
| `ShaftTop` | (0,00 ; 19,50 ; 3,80) | LookVector (0,00 ; -1,00 ; 0,00) | haut des rayons de lumière (le code peut les faire respirer : transparence 0,8 ↔ 0,92) |
| `KeyLight` | (0,00 ; 17,00 ; -14,00) | LookVector (0,00 ; -0,69 ; 0,72) | SpotLight principale (LookVector vers le coffre) |
| `RimLight_L` | (-12,00 ; 12,00 ; 12,00) | LookVector (0,64 ; -0,44 ; -0,64) | contre-jour côté −X (SpotLight, LookVector vers le coffre) |
| `RimLight_R` | (12,00 ; 12,00 ; 12,00) | LookVector (-0,64 ; -0,44 ; -0,64) | contre-jour côté +X (SpotLight, LookVector vers le coffre) |
| `FillLight` | (0,00 ; 6,00 ; -17,00) | — | débouchage doux, devant, en hauteur (V2 : reculé pour ne pas brûler le socle de devant) |
| `CameraStart` | (0,00 ; 11,50 ; -22,50) | LookVector (0,00 ; -0,33 ; 0,94) | caméra fixe d'ouverture (LookVector = visée) |
| `CameraZoom` | (0,00 ; 5,60 ; -16,80) | LookVector (0,00 ; -0,38 ; 0,92) | caméra rapprochée sur l'objet gagné (`WinSlot`) |
| `CameraChest` | (0,00 ; 7,00 ; -11,00) | LookVector (0,00 ; -0,27 ; 0,96) | caméra rapprochée sur le coffre (ouverture) |
| `DustEmitter_1` | (0,00 ; 14,00 ; 4,00) | — | poussière de givre (haut, au-dessus du socle) |
| `DustEmitter_2` | (0,00 ; 9,00 ; -6,00) | — | poussière de givre (devant) |
| `Snow_1` | (-8,00 ; 18,00 ; 6,00) | LookVector (0,00 ; -1,00 ; 0,00) | flocons qui tombent du plafond (ParticleEmitter, LookVector vers le bas) |
| `Snow_2` | (8,00 ; 18,00 ; 6,00) | LookVector (0,00 ; -1,00 ; 0,00) | flocons (idem) |
| `Snow_3` | (0,00 ; 17,00 ; -4,00) | LookVector (0,00 ; -1,00 ; 0,00) | flocons (idem, devant) |
| `Mist_1` | (-12,00 ; 0,30 ; 4,00) | — | brume rase au sol (ParticleEmitter lent) |
| `Mist_2` | (12,00 ; 0,30 ; 4,00) | — | brume rase (idem) |
| `Mist_3` | (0,00 ; 0,30 ; 14,00) | — | brume rase (idem, fond) |
| `Sound_Ambience` | (0,00 ; 6,00 ; 0,00) | — | son d'ambiance de la grotte (souffle grave, en boucle) |
| `Sound_Drip_1` | (-9,00 ; 15,00 ; 9,00) | — | gouttes d'eau ponctuelles |
| `Sound_Drip_2` | (10,00 ; 15,50 ; 5,00) | — | gouttes d'eau ponctuelles |
| `Sound_Wind` | (0,00 ; 8,00 ; 26,00) | — | vent lointain au fond de la grotte |

Attributs de `Markers` : `RingRadius` = 10, `SlotCount` = 10, `PlinthHeight` = 1.9, `CameraStartFov` = 50, `CameraZoomFov` = 34, `CameraChestFov` = 45 (FieldOfView vertical de Roblox).
Rayon proposé du cercle : **10 studs pour 8 à 12 socles** (à 12 : 5,2 studs d'un centre à l'autre, socles de 2,8 studs) ; au-delà de 11 studs, le socle de devant sort du cadre de `CameraStart`. Les repères `Slot_*` donnent la disposition par défaut à 10 ; pour N socles : `RingCenter * CFrame.Angles(0, θ, 0) * CFrame.new(0, 0, -10)`, θ = 2π·i/N, i = 0 devant la caméra.

Collisions : dossier `Colliders`, 3 Parts invisibles (`Floor`, `Pedestal`, `Stairs`) au cas où un avatar serait montré ; aucune MeshPart ne collisionne.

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
- Monde vivant (DEC-103), proposé pour le Lead : `ParticleEmitter` de givre aux repères `DustEmitter_*` (image `MET_FX_FrostSparkle.png` déjà envoyée, Rate 4, Lifetime 4 à 6 s, Speed 0,3, #DDF4FF / obsidienne #C9B5FF) ; flocons lents aux repères `Snow_*` (Rate 3) ; brume rase aux repères `Mist_*` (Rate 1, Lifetime 8 s, transparence 0,85) ; étincelles dorées `Sparkle_Halo` ; `FloatA` / `FloatB` montent et descendent de 0,4 stud en 3,2 s (Sine, phases opposées) ; le cadre (`HaloGold`, `HaloGoldGlow`, `HaloRarity`, `HaloRunes`) fait un tour en 20 s autour de `HaloCenter` (accélère pendant la roue) ; `Runes` et `PedGlow` pulsent doucement ; `Shafts` respirent (transparence 0,8 ↔ 0,92, 4 s). Sons proposés (repères `Sound_*`, aucun son fourni ici) : ambiance grave en boucle, gouttes, vent lointain, tintements des cristaux. **Option « réduire les mouvements »** : éclats, cadre et rayons immobiles, poussière et flocons coupés, la caméra coupe au lieu de zoomer.

## `MET_ChestArena_Plinth_A` — socle d'un objet (design 02)

224 triangles, 3 MeshParts, 3,00 × 1,90 × 2,60 studs. V2 : **posé au sol**, pierre grise hexagonale (pied, fût à 6 losanges gravés, chapiteau), **liseré de rareté** entre fût et chapiteau et plaque de rareté vue à travers la dalle de glace (`Glow`, `MET_RarityColor` : le code recolore chaque clone). **Un seul modèle cloné N fois** (même MeshId). Repères `ItemSpot` (**l'objet flotte 0.55 stud au-dessus de la dalle**, LookVector vers −Z : pivot de l'objet) et `GlowCenter`. Même look glace / obsidienne que l'arène (attributs `MET_Obsidian_*`).

| MeshPart | Triangles | Nom après finition |
|---|---|---|
| `MET_ChestArena_Plinth_A_Body_PedStone` | 164 | `Body` : socle de pierre (pied, fût à losanges gravés, chapiteau) |
| `MET_ChestArena_Plinth_A_Glow_Rarity` | 40 | `Glow` : liseré entre fût et chapiteau + plaque vue à travers la dalle (**couleur de rareté**) |
| `MET_ChestArena_Plinth_A_Top_PedIce` | 20 | `Top` : dalle de glace translucide |

## `MET_ChestArena_ChestKit_A` — gabarit commun et 7 coffres de rareté

**Même gabarit pour les 7** (designs 04 à 11 : même silhouette, mêmes pieds, mêmes ferrures) : caisse 4,4 × 3,0 studs, **voûte haute et creuse** (l'intérieur se voit à l'ouverture), 3,9 studs de haut fermé, 4 à 5,4 avec les ornements. **7 pièces partagées** : `Body`, `Lid`, `Trim` (bandes, cornières, pieds, plaques d'angle, serrure, charnières, poignées en anneau, rivets), `LidTrim` (2 sangles rivetées, cerclages des bouts, bord, moraillon en écusson), `Glow` (lit + trou de serrure, éteints au repos), `Seam` (**liseré de rareté** entre caisse et couvercle, allumé même fermé comme sur les designs), `Stud` (4 clous de gemme des plaques d'angle). Ornements partagés entre paliers : `Engrave` (montagnes et sapins gravés, **pièce plate**), `HaspGem` (gemme du moraillon, Commun et Rare), `Gem` + `GemSet` (gemme avant et sa monture, Épique et plus), `Scroll` (volutes plates, Légendaire et Divin). Le FBX contient toutes les pièces superposées ; la finition construit `MET_Assets.ChestArena.Chests.<Rareté>` en **clonant** les pièces utiles (mêmes MeshId) et en posant matière et couleur par rareté. Crescendo : **matière** (bois → fer → marbre violet et glace → or → pierre de lave (`CrackedLava`) → nacre et or blanc → obsidienne étoilée), **silhouette** (voûte nue → rivets et bande → couronne de cristaux et glaçons → couronne à 5 flèches → cornes et flammes → ailes et étoile → éclats), **lumière** (liseré seul → gemmes → fissures de lave → aura arc-en-ciel → liserés irisés).

| Coffre | Triangles / 2 500 | MeshParts | Size Studio X × Y × Z | Pièces en plus du gabarit | Corps ; ferrures ; ornements |
|---|---|---|---|---|---|
| **Commun** (`Common`) | 1636 | 9 | 4,76 × 4,00 × 3,45 | `Engrave`, `HaspGem` | Wood #8A5A34 ; Metal #3A3D44 ; Engrave Wood #5A3A20, HaspGem Neon #3CCB6A (+ SurfaceAppearance `rough_wood` déjà envoyée) |
| **Rare** (`Rare`) | 1806 | 11 | 4,76 × 4,00 × 3,45 | `Engrave`, `HaspGem`, `RareBase`, `RareLid` | Metal #5E646D ; Metal #2E3238 ; Engrave Metal #A3ACB8, HaspGem Neon #4AA8FF, RareBase Metal #2E3238, RareLid Metal #2E3238 |
| **Épique** (`Epic`) | 2109 | 12 | 5,04 × 5,03 × 3,50 | `Engrave`, `Gem`, `GemSet`, `EpicBase`, `EpicLid` | Marble #6A44C0, refl. 0,10 ; Ice #CDEEFF ; Engrave Ice #E6F6FF, Gem Neon #B36BFF, GemSet Ice #CDEEFF, EpicBase Glass #9EE3FF, transp. 0,10, refl. 0,20, EpicLid Glass #9EE3FF, transp. 0,10, refl. 0,20 |
| **Légendaire** (`Legendary`) | 1842 | 12 | 4,76 × 4,92 × 3,42 | `Engrave`, `Gem`, `GemSet`, `Scroll`, `LegLid` | Metal #D4A238 ; Metal #A8761E ; Engrave Foil #F2C14E, Gem Neon #FFB020, GemSet Foil #F2C14E, Scroll Foil #F2C14E, LegLid Foil #F2C14E |
| **Mythique** (`Mythic`) | 2270 | 13 | 6,05 × 5,28 × 3,42 | `Gem`, `GemSet`, `MythBase`, `MythVein`, `MythLid`, `MythLidVein` | CrackedLava #8A2418 ; Metal #3A3533 ; Gem Neon #FF2D2D, GemSet Metal #3A3533, MythBase Metal #D9A441, MythVein Neon #FF6A1A, MythLid Neon #FF5A2A, MythLidVein Neon #FF6A1A |
| **Divin** (`Divine`) | 2332 | 14 | 7,29 × 5,42 × 3,42 | `Engrave`, `Gem`, `GemSet`, `Scroll`, `DivBase`, `DivLid`, `DivLidAura` | SmoothPlastic #F5F1E8, refl. 0,15 ; Metal #EFD488 ; Engrave Foil #EFD488, Gem Neon #CDB8EE, GemSet Foil #F6DE95, Scroll Foil #EFD488, DivBase Foil #F6DE95, DivLid Foil #F7E7B4, DivLidAura Neon #F0C85A |
| **Limited** (`Limited`) | 2188 | 13 | 5,50 × 5,17 × 4,08 | `Engrave`, `Gem`, `GemSet`, `LimBase`, `LimLid`, `LimIris` | Glass #15121E, refl. 0,30 ; Metal #1B1A20 ; Engrave SmoothPlastic #B4C3F0, Gem Neon #0F6B6B, GemSet Foil #D9A93A, LimBase Glass #1C1726, refl. 0,35, LimLid Glass #1C1726, refl. 0,35, LimIris Neon #4B2A7A |

| MeshPart du kit (FBX) | Triangles | Raretés |
|---|---|---|
| `MET_ChestArena_ChestKit_A_Anchor` | 8 | repère d'emprise, jamais cloné |
| `MET_ChestArena_ChestKit_A_Body_WoodLight` | 204 | les 7 |
| `MET_ChestArena_ChestKit_A_DivBase_Gold` | 120 | Divine |
| `MET_ChestArena_ChestKit_A_DivLidAura_Aurora` | 264 | Divine |
| `MET_ChestArena_ChestKit_A_DivLid_Gold` | 188 | Divine |
| `MET_ChestArena_ChestKit_A_Engrave_Iron` | 90 | Common, Rare, Epic, Legendary, Divine, Limited |
| `MET_ChestArena_ChestKit_A_EpicBase_Crystal` | 211 | Epic |
| `MET_ChestArena_ChestKit_A_EpicLid_Crystal` | 198 | Epic |
| `MET_ChestArena_ChestKit_A_GemSet_Gold` | 64 | Epic, Legendary, Mythic, Divine, Limited |
| `MET_ChestArena_ChestKit_A_Gem_Gem` | 12 | Epic, Legendary, Mythic, Divine, Limited |
| `MET_ChestArena_ChestKit_A_Glow_Light` | 44 | les 7 |
| `MET_ChestArena_ChestKit_A_HaspGem_Gem` | 12 | Common, Rare |
| `MET_ChestArena_ChestKit_A_LegLid_Gold` | 82 | Legendary |
| `MET_ChestArena_ChestKit_A_LidTrim_Iron` | 348 | les 7 |
| `MET_ChestArena_ChestKit_A_Lid_WoodLight` | 152 | les 7 |
| `MET_ChestArena_ChestKit_A_LimBase_Obsidian` | 278 | Limited |
| `MET_ChestArena_ChestKit_A_LimIris_Iris` | 120 | Limited |
| `MET_ChestArena_ChestKit_A_LimLid_Obsidian` | 90 | Limited |
| `MET_ChestArena_ChestKit_A_MythBase_Gold` | 204 | Mythic |
| `MET_ChestArena_ChestKit_A_MythLidVein_Ember` | 128 | Mythic |
| `MET_ChestArena_ChestKit_A_MythLid_Ember` | 240 | Mythic |
| `MET_ChestArena_ChestKit_A_MythVein_Ember` | 88 | Mythic |
| `MET_ChestArena_ChestKit_A_RareBase_Iron` | 60 | Rare |
| `MET_ChestArena_ChestKit_A_RareLid_Iron` | 110 | Rare |
| `MET_ChestArena_ChestKit_A_Scroll_Gold` | 60 | Legendary, Divine |
| `MET_ChestArena_ChestKit_A_Seam_Light` | 48 | les 7 |
| `MET_ChestArena_ChestKit_A_Stud_Gem` | 32 | les 7 |
| `MET_ChestArena_ChestKit_A_Trim_Iron` | 706 | les 7 |

### Contrat pour le code (même contrat que `ChestOpening`, OUVERTURE_COFFRE §12)

- Rangement : `ReplicatedStorage.MET_Assets.ChestArena.Chests.<Common|Rare|Epic|Legendary|Mythic|Divine|Limited>` ; attributs `ChestRarity`, `RarityColor` (hex), `MET_AssetName` = `MET_ChestArena_Chest_<Rareté>`, `LidOpenDeg` (105), `ArenaLook` (`Ice`, ou `Obsidian` pour Limited).
- `PrimaryPart` = `Base` (caisse) ; pivot au sol, au centre, face avant (serrure) vers −Z.
- `Hinge` : Attachment sous `Base`, sur l'axe des charnières (arrière, haut de la caisse) ; `CFrame.Angles(angle, 0, 0)` avec angle **positif** = ouverture.
- `Lid` : Model (`LidShell`, `LidTrim`, `HaspGem` et ornements du couvercle), `PrimaryPart` = `LidShell`, pivot **sur la charnière**.
- `Seam` (V2) : Neon couleur de la rareté, **allumé même fermé** (designs du créateur), `MET_RarityColor` = true. Si le Lead veut garder la surprise, il le met à #16171D jusqu'à `LightOn`.
- `Glow` : Neon éteint #16171D au repos (lit intérieur et trou de serrure) ; PointLight `LidLight` (Brightness 0 ; valeur d'ouverture dans `MET_OpenBrightness` : 1 en Commun → 4 en Divin et Limited, Range 8 → 16). La couleur n'apparaît **qu'une fois le couvercle ouvert** (Art Bible §47.1 ; événement `LightOn` des mouvements).
- Teinte animée (attribut `MET_ColorCycle`) : Divin `DivLidAura`, `Gem` et `Seam` = `Rainbow` (7 clés de l'arc-en-ciel doré, Art Bible §47.2, 4 s par tour) ; Limited `LimIris`, `Gem` et `Seam` = `Chameleon` (violet #4B2A7A, sarcelle #0F6B6B, vert #1F6B3A, cuivre #7A4A22, 6 à 12 s). Un seul script client pour toutes.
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
   - `FinishImport { name = "MET_ChestArena_Cave_A", folder = "ChestArena", x = 71, y = 23.03, z = 71, parts = 20 }`
   - `FinishImport { name = "MET_ChestArena_Plinth_A", folder = "ChestArena", x = 3, y = 1.9, z = 2.6, parts = 3 }`
   - `FinishImport { name = "MET_ChestArena_ChestKit_A", folder = "ChestArena", x = 7.29, y = 5.42, z = 4.13, parts = 28 }`
4. Sélectionner les 3 Models, coller `tools/blender/finish_arene_coffres_studio.luau` ; sortie attendue : `[MET] MET_ChestArena_Cave_A : 20 MeshParts, 46 repères, 10 lumières, 3 Parts de collision, look Ice ; copie MET_ChestArena_Cave_A_Obsidian (look Obsidian)`, une ligne pour le socle, une ligne pour le kit (7 coffres construits), puis `3 modèle(s) finis`.
5. Clés hors palette (`CaveIce`, `FloorIce`, `DeepIce`, `ClearIce`, `PedStone`, `PedIce`, `Rarity`, `CrystalGlow`, `Gem`, `Crystal`, `Gold`, `Ember`, `Aurora`, `Obsidian`, `Iris`, `DaisIce`, `Filet`, `Rune`, `Vein`, `Shaft`, `GoldGlow`) : ApplyPalette peut afficher « clé inconnue », sans conséquence (la finition pose matières et couleurs).
6. Contrôle sur une copie posée hors carte (supprimée après) : grotte vue de `CameraStart` (FOV 50), un coffre de chaque rareté sur `ChestSpot`, couvercle à 105° autour de `Hinge` (vers l'arrière) ; captures en qualité **haute et basse**, éclairage Realistic, glace et obsidienne : `docs/reports/import-arene-coffres-studio-<date>.jpg`.

## Limites

- Rien n'est importé ni vu dans Studio : rendu des matières `Glacier`, `Ice`, `Glass` translucides et de l'obsidienne en qualité basse, sens d'ouverture et lumières à confirmer au premier essai (point 6).
- Les planches sont des rendus Blender (Eevee) avec des lumières **équivalentes** aux propositions, pas des captures Roblox ; les objets sur les petits socles sont des octaèdres factices.
- Coque à facettes (40 × 11), arches en blocs de glace à facettes (pas de sculpture) ; aucune texture (matières Roblox seulement), sauf le bois du coffre Commun. Les détails peints des designs (gravures, runes, fissures, marbrures) sont des **pièces plates** (2 triangles par trait) ou des matières Roblox (`Marble` de l'Épique, `CrackedLava` du Mythique, **à vérifier en Studio** : si `CrackedLava` est refusée sur une MeshPart, la finition retombe sur SmoothPlastic). Le ciel étoilé du Limited et les diamants sertis ne sont pas reproduits (il faudrait une texture : proposition pour un lot suivant).
- Pièces plates (`Runes`, `HaloRunes`, `Veins`, `Shafts`, `Engrave`, `MythVein`, `MythLidVein`, `Scroll`) : **une seule face**, visible du côté de la caméra ou de l'extérieur du coffre ; invisibles de dos (normal).
- Épique : violet (#6A44C0 marbre, liseré #9650C8) d'après la demande du créateur (V2) ; le texte de DEC-133 (« bleu brillant ») est donc dépassé.
- Les designs montrent 9 socles visibles (le 10e est caché derrière le socle central) : les 10 repères `Slot_*` sont gardés ; `Slot_06` (derrière) peut rester vide.
- Art Bible §47.2 dit que Limited « ne sort jamais d'un coffre » ; DEC-133 prévoit un « coffre Limited » : le modèle existe, son usage reste à décider (Design).
- Aucun son fourni (seulement des repères `Sound_*`) ; les mouvements sont des données que le Lead rejoue (rien n'est lu par le jeu aujourd'hui).

## Résultat de l'import (Studio Director, 2026-12-10 soir, accord du créateur : « Parfait » sur la V2 + accord permanent d'import)

Statut : **importé dans Studio** (MET_Sandbox, version du place 507), vu en Play dans l'arène (essais Legendary et Limited).

| Modèle | Asset ID | Modération | Taille après FinishImport | MeshParts |
|---|---|---|---|---|
| `MET_ChestArena_Cave_A` | 83056948138422 | Approved | 71,00 × 23,03 × 71,00 | 20 / 20 |
| `MET_ChestArena_Plinth_A` | 89993742154615 | Approved | 3,00 × 1,90 × 2,60 | 3 / 3 |
| `MET_ChestArena_ChestKit_A` | 82634290033390 | Approved | 7,29 × 5,42 × 4,13 | 28 / 28 |

- Dossier créé : `ReplicatedStorage.MET_Assets.ChestArena` ; contenu : les 3 modèles, `MET_ChestArena_Cave_A_Obsidian`, `Chests` (7 raretés).
- Finition : `[MET] MET_ChestArena_Cave_A : 20 MeshParts, 46 repères, 10 lumières, 3 Parts de collision, look Ice ; copie MET_ChestArena_Cave_A_Obsidian` ; socle 3 MeshParts, 2 repères ; kit : Common 9, Rare 11, Epic 12, Legendary 12, Mythic 13, Divine 14, Limited 13 MeshParts.
- **Défaut corrigé dans la finition** : `setArenaLook` relisait la clé dans le nom de la pièce APRÈS le renommage (Shell, Floor…) : arène restée en Plastic gris #A3A2A5. Correctif : clé lue dans l'attribut `MET_Key` (finish_arene_coffres_studio.luau et son générateur model_chest_arena.py) ; looks reposés en Studio (glace : Shell Glacier #7BB1DA ; obsidienne : Shell Glass #1A1622).
- Captures Play : `import-arene-coffres-studio-legendaire-2026-12-10.jpg`, `import-arene-coffres-studio-limited-2026-12-10.jpg`.
- Constats pour le Lead : l'essai Limited annonce « look Obsidian » mais montre l'arène de glace (arène réutilisée, look non rebasculé) ; le HUD reste visible pendant la scène (branchement ui-ux pas fait).
