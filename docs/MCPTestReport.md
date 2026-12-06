# Rapport de test du pipeline (banc + Studio MCP) — 2026-12-06

Auteur : Studio Director. Feu vert du propriétaire : « 4. oui » (test du banc dans une place MET_Sandbox, DEC-008).

## 1. Blender → FBX (statut : exécuté localement)
- Script `tools/blender/make_bench.py`, Blender 5.3 en mode headless.
- Sortie réelle : `BENCH_REPORT {"triangles": 360, "materials": ["MET_Wood_Larch", "MET_Metal_Iron"], "dims_m": [1.8, 0.56, 0.84], "dims_studs": [6.43, 2.0, 3.0], "min_z": 0.0, "fbx_bytes": 22972}`.
- Bug trouvé et corrigé pendant le test : les lattes du dossier tournaient autour de l'origine du monde (profondeur 1,11 m, sommets sous le sol). Rotation désormais appliquée à la création.
- Aperçu : `assets/models/test/bench_preview.png`. Fiche d'import : `assets/models/test/bench_FICHE.md`.

## 2. Studio via MCP (statut : exécuté dans Studio)
Place utilisée : la place vierge ouverte dans Studio (« Place1 », jamais enregistrée, uniquement Baseplate + SpawnLocation). Ce n'est pas le vrai projet ; elle doit être enregistrée sous le nom **MET_Sandbox** par le propriétaire (Studio refuse un premier enregistrement sans boîte de dialogue).

| Test | Résultat | Preuve |
|---|---|---|
| Créer le dossier `Workspace.MCP_Test` | OK | retour `Folder=Workspace.MCP_Test` |
| Insérer une Part | OK | `TestPart` créée |
| Modifier la Part (taille, couleur, matériau) | OK | `Size=6.43, 3, 2 Material=Wood` |
| Lire la Part | OK | relue en édition et pendant le jeu |
| Lancer / arrêter un playtest | OK | « Game Started » / « Game Stopped » |
| Lire la console | OK | `MCP_TEST playtest serveur OK, TestPart = 6.43, 3, 2` (script `ServerScriptService.MCP_PlaytestProbe`) |
| Exécuter du Luau côté serveur en jeu | OK | `Server: players=1 part=6.43, 3, 2` |
| Capture d'écran | **Échec partiel** | l'image ne montre que le fond et le gizmo d'axes : la vue 3D ne s'affiche pas (fenêtre Studio probablement réduite ou en arrière-plan). À refaire avec Studio au premier plan |

Avertissement vu dans la console, sans lien avec nos tests : `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` (×3), probablement une ressource de la place par défaut ou d'un plugin.

## 3. Import du banc (statut : en attente du propriétaire, D7)
À faire par le propriétaire avec le 3D Importer, selon la fiche. Ensuite : mesure de la taille dans Studio et comparaison avec 6,43 × 3,00 × 2,00 studs (± 2 %). Résultat à ajouter ici.
