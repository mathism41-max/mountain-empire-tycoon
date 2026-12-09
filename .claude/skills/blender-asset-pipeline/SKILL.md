---
name: blender-asset-pipeline
description: "Pipeline Blender 5.3 → Roblox : échelle, nommage, topologie, UV, matériaux, collisions, export FBX/OBJ et scripts Python headless. À utiliser pour créer, préparer ou exporter tout asset 3D ; pour l'import dans Studio, charger import-blender-roblox."
---
# Pipeline d'assets Blender → Roblox

> **Mise à jour du 2026-12-09** : échelle, façade, collisions et budgets alignés sur l'Art Bible (§21, §23) et sur ce que le dépôt fait réellement ; l'ancienne version disait « 1 unité = 1 stud », « suffixe `_COL` » et « bâtiment ≤ 20 k tris », ce qui n'est plus la pratique. L'import dans Studio (DEC-025, accord du créateur par lot) est décrit dans la skill `import-blender-roblox`.

## Environnement vérifié
- Blender : `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe` (pas dans le PATH).
- Exécution headless vérifiée : `& "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --factory-startup --python tools/blender/<script>.py -- <args>`

## Échelle et unités (Art Bible §21)
- Scène en **mètres**, import « Mètre » dans Roblox : **1 stud = 0,28 m**. Avatar Roblox ≈ 5 studs (≈ 1,40 m) : contrôler chaque planche avec un avatar de 5 studs.
- Origine au sol, au centre de l'emprise ; rotation et échelle appliquées avant export ; rien sous le sol.
- **Façade côté +Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels`.

## Nommage
Modèle `MET_<Catégorie ou Kit>_<Nom>_<Variante>` (ex. `MET_Lift_ChairQuad_A`, `MET_KitStreet_Lamp_Classic`). Pièces : `<Modèle>_<Clé>` avec une clé de la palette (`tools/blender/met_kit.py`, `PALETTE`), **une matière par MeshPart**.
Fichiers : `assets/blender/<catégorie>/<nom>.blend` → export `assets/models/<catégorie>/<nom>.fbx`.

## Collisions
Aucune MeshPart ne collisionne. Les collisions sont des Parts invisibles simples dans un dossier `Colliders`, créées par le script de finition Studio du lot (table `SPECS`) ; repères pour le code dans `Markers`.

## Budgets (Art Bible §23, qui fait foi)
- Bâtiment ≤ 10 000 triangles ; accessoire et décor ≤ 2 000 (viser < 600) ; pylône ≤ 1 500 ; sapin ≤ 1 500 ; module d'horizon ≤ 4 000 ; visiteur ≤ 2 500 et ≤ 9 MeshParts.
- Moins de MeshParts vaut mieux que moins de triangles (bâtiment 12 à 16, accessoire 2 à 5).
- Limite d'import Roblox : 20 000 triangles par MeshPart, 2 048 studs par axe — découper au-delà.
- Textures 1024² max par défaut, PNG, atlas et textures partagées privilégiés.

## UV et matériaux
- Kit : matières Roblox posées dans Studio (pas de texture). Assets héros : SurfaceAppearance en cartes séparées (pipeline §21 de l'Art Bible et skill `adaptations-roblox-realisme`), UV à l'échelle réelle.

## Export
- FBX : Apply Transform, `Selected Objects`, pas de lumière ni caméra ; orientation contrôlée par la relecture (façade, repère asymétrique contre un miroir en X).
- Scripts : un script reproductible par lot dans `tools/blender/` (ex. `model_kit_street.py`), rien à la main.

## Vérification (obligatoire)
1. Le script s'exécute en headless sans erreur (copier la sortie).
2. Relire l'export dans une scène vide et remplir la fiche d'import (`docs/reports/import-<lot>-<date>.md`) : dimensions en studs, triangles, MeshParts, matières, collisions, repères, ligne `FinishImport`.
3. Import dans Roblox Studio : **après le « oui » du créateur pour le lot**, par le Studio Director, selon `import-blender-roblox`. Statut à indiquer : `exporté` / `importé dans Studio` / `vérifié en jeu`.
