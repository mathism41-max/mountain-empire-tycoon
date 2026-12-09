# Import — Souvenir de Steve : sa clé au ruban rouge — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Studio Director (DEC-110, précision du créateur : **un seul** souvenir, la clé au ruban rouge) ; `docs/reports/point-techniques-debut-2026-12-09.md` §1. Vieille clé à molette en laiton usé, ruban rouge noué au manche (le rouge de l'écharpe de Steve). Revue 3 fois : cinématique plan 3 (Steve jeune serre le boulon), réparation jouée (§2 : l'icône du bouton et le dernier boulon), cinématique plan 6 (les mains du joueur).
Posée sur une caisse existante (`MET_Prop_Crate_A`) devant le moteur du téléski : pas de nouvelle caisse.

## Fichiers

- Script : `tools/blender/model_debut_kit.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_debut_kit.py -- . [--no-render]`
- Source : `assets/blender/kit_debut/souvenir.blend`
- Export : `assets/models/kit_debut/steve_key.fbx` (35 Ko) → `MET_Story_SteveKey`
- Image de contrôle : `assets/models/kit_debut/debut_souvenir_sheet.png`
- Finition Studio : `tools/blender/finish_debut_souvenir_studio.luau` (généré, non exécuté)

## `MET_Story_SteveKey`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **480** (budget 550) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **3,47 × 0,25 × 0,98 studs** (0,97 × 0,07 × 0,27 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Story_SteveKey_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Story_SteveKey_Brass` | 264 | Metal | #B8924A | — |
| `MET_Story_SteveKey_Fabric` | 208 | Fabric | #C8282E | — |

Pièces nommées pour le code :
- Pièces : `_Brass` (laiton : Metal #B8924A, posé par la finition, table EXTRA) et `_Fabric` (ruban, rouge #C8282E de l'écharpe de Steve).
- Repères : `Grip` (milieu du manche, regard = vers la tête : la main ou la caméra s'y accroche), `Jaw` (entre les mâchoires : contact avec le boulon de la réparation jouée), `Shine` (reflet doré toutes les 3 s : ParticleEmitter ou Sparkles posé par le code).
- Pivot = centre de la clé, posée à plat (sur `MET_Prop_Crate_A` devant le moteur du téléski). Aucune collision : l'invite « Inspecter » vient du code.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (-0,40 ; 0,06 ; 0,00) | LookVector (1 ; 0 ; 0) |
| `Jaw` | (0,95 ; 0,07 ; 0,00) | LookVector (1 ; 0 ; 0) |
| `Shine` | (0,55 ; 0,16 ; -0,10) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Story`) :
   - `FinishImport { name = "MET_Story_SteveKey", folder = "Story", x = 3.47, y = 0.25, z = 0.98, parts = 3 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_debut_souvenir_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Brass`, `Canvas`, `Plumage`, `CutWood` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; captures Studio (qualités haute et basse) à faire à l'import.
- Vis moletée et rainures simplifiées (lisibilité de loin) ; reflet doré = effet du code (repère `Shine`).
