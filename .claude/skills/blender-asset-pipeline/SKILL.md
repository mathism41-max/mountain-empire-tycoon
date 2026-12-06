---
name: blender-asset-pipeline
description: "Pipeline Blender 5.3 → Roblox : échelle, nommage, topologie, UV, matériaux, collisions, export FBX/OBJ et scripts Python headless. À utiliser pour créer, préparer ou exporter tout asset 3D."
---
# Pipeline d'assets Blender → Roblox

## Environnement vérifié
- Blender : `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe` (pas dans le PATH).
- Exécution headless vérifiée : `& "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --factory-startup --python tools/blender/<script>.py -- <args>`

## Échelle et unités
- Roblox : 1 stud ≈ 0,28 m. Dans Blender : Unit Scale 1, 1 unité = 1 stud. Personnage Roblox ≈ 5 studs.
- Porte : 7 studs de haut ; étage : 12 studs ; siège de télésiège : 2 studs de large par place.
- Origine au centre bas de l'objet, rotation et échelle appliquées (Ctrl+A) avant export.

## Nommage
`MET_<Catégorie>_<Nom>_<Variante>` (ex. `MET_Lift_ChairQuad_A`). Collisions : suffixe `_COL`. Matériaux : `M_<Nom>`.
Fichiers : `assets/blender/<catégorie>/<nom>.blend` → export `assets/models/<catégorie>/<nom>.fbx`.

## Budgets
- Petit accessoire ≤ 2 k tris ; bâtiment ≤ 20 k tris ; remontée complète ≤ 30 k tris. LOD via `RenderFidelity` côté Roblox.
- Limite d'import Roblox : 20 000 triangles par MeshPart — découper au-delà.
- Textures 1024² max par défaut, PNG, atlas privilégiés.

## UV et matériaux
- UV dépliés sans chevauchement pour les textures uniques ; matériaux PBR (ColorMap, NormalMap, RoughnessMap, MetalnessMap) compatibles SurfaceAppearance.

## Export
- FBX : Apply Transform, Forward -Z, Up Y, `Selected Objects`, pas de lumière ni caméra.
- Script de base : `tools/blender/export_fbx.py` (à créer lors de la première mission asset).

## Vérification (obligatoire)
1. Le script s'exécute en headless sans erreur (copier la sortie).
2. Remplir la fiche asset (`assets/models/<catégorie>/<nom>.md`) : dimensions en studs, triangles, matériaux, collisions.
3. Import dans Roblox Studio : **action manuelle du propriétaire** (ou Open Cloud si configuré). Statut à indiquer : `exporté` / `importé` / `vérifié en jeu`.
