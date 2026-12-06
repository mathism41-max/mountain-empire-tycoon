# Rapport de test du pipeline (banc + Studio MCP) — 2026-12-06

Auteur : Studio Director. Feu vert du propriétaire : « 4. oui » (test du banc dans une place MET_Sandbox, DEC-008).

## 1. Blender → FBX (statut : exécuté localement)
- Script `tools/blender/make_bench.py`, Blender 5.3 en mode headless.
- Sortie réelle : `BENCH_REPORT {"triangles": 360, "materials": ["MET_Wood_Larch", "MET_Metal_Iron"], "dims_m": [1.8, 0.56, 0.84], "dims_studs": [6.43, 2.0, 3.0], "min_z": 0.0, "fbx_bytes": 22972}`.
- Bug trouvé et corrigé pendant le test : les lattes du dossier tournaient autour de l'origine du monde (profondeur 1,11 m, sommets sous le sol). Rotation désormais appliquée à la création.
- Aperçu : `assets/models/test/bench_preview.png`. Fiche d'import : `assets/models/test/bench_FICHE.md`.

## 2. Studio via MCP (statut : exécuté dans Studio)
Place utilisée : place vierge (Baseplate + SpawnLocation), enregistrée ensuite par le propriétaire sous `MET_Sandbox.rbxl` (fichier local, non publié ; confirmé par l'outil MCP : `file: MET_Sandbox.rbxl`, `persistedToCloud: false`). Ce n'est pas le vrai projet.

| Test | Résultat | Preuve |
|---|---|---|
| Créer le dossier `Workspace.MCP_Test` | OK | retour `Folder=Workspace.MCP_Test` |
| Insérer une Part | OK | `TestPart` créée |
| Modifier la Part (taille, couleur, matériau) | OK | `Size=6.43, 3, 2 Material=Wood` |
| Lire la Part | OK | relue en édition et pendant le jeu |
| Lancer / arrêter un playtest | OK | « Game Started » / « Game Stopped » |
| Lire la console | OK | `MCP_TEST playtest serveur OK, TestPart = 6.43, 3, 2` (script `ServerScriptService.MCP_PlaytestProbe`) |
| Exécuter du Luau côté serveur en jeu | OK | `Server: players=1 part=6.43, 3, 2` |
| Capture d'écran | OK au 2e essai | 1er essai : image vide (Studio en arrière-plan). Avec Studio au premier plan : `docs/reports/mcp-bench-import-2026-12-06.jpg` |

Avertissement vu dans la console, sans lien avec nos tests : `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` (×3), probablement une ressource de la place par défaut ou d'un plugin.

## 3. Import du banc (statut : importé dans Studio)
Import fait par le propriétaire avec le 3D Importer (D7), unité « Compteur » (= Mètre, traduction de Studio).

| Mesure | Attendu (fiche) | Mesuré dans Studio | Écart |
|---|---|---|---|
| Taille X (longueur) | 6,43 studs | 6,429 | < 0,1 % |
| Taille Y (hauteur) | 3,00 studs | 3,000 | 0 % |
| Taille Z (profondeur) | 2,00 studs | 1,998 | 0,1 % |
| Objets | 1 maillage | 1 MeshPart `Workspace.bench.MET_Bench_Test` | OK |

**Verdict : dimensions conformes (tolérance ± 2 %). Le pipeline Blender → FBX → 3D Importer garde l'échelle quand on exporte en mètres et qu'on importe en « Compteur ».**

Problèmes trouvés (à corriger dans la méthode, pas bloquants pour le test) :
1. **Matériaux perdus** : le MeshPart arrive en Plastic gris, sans texture. Les couleurs Principled de Blender ne passent pas. Correction proposée : exporter un objet par matière (bois, métal) pour appliquer les matériaux Roblox (Wood, Metal ou MaterialVariant), ou cuire une texture de couleur. À intégrer dans la skill `blender-asset-pipeline`.
2. **Non ancré** : `Anchored=false` après import ; le banc tomberait en jeu. Cocher « Anchored » à l'import ou l'ancrer après.
3. Le banc a été posé sur le SpawnLocation, à la même place que `MCP_Test.TestPart` (bloc bois visible sur la capture). Sans conséquence dans la sandbox.

Aucune modification de la place n'a été enregistrée par moi après l'import.