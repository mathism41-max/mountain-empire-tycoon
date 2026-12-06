# Fiche d'import — Banc de test (MET_Bench_Test)

Statut : **généré** et **exécuté localement** (Blender 5.3 headless, 2026-12-06). Pas encore importé dans Studio.

| Élément | Valeur |
|---|---|
| Source | `assets/blender/test/bench.blend` (script : `tools/blender/make_bench.py`) |
| Export | `assets/models/test/bench.fbx` (23 Ko) — aperçu : `bench_preview.png` |
| Triangles | 360 (budget < 2 000) |
| Matériaux | `MET_Wood_Larch` (bois de mélèze), `MET_Metal_Iron` (fer sombre) |
| Dimensions | 1,80 × 0,56 × 0,84 m (longueur × profondeur × hauteur) |
| En studs (1 stud ≈ 0,28 m) | ≈ 6,43 × 2,00 × 3,00 studs |
| Hauteur d'assise | 0,45 m ≈ 1,6 stud |
| Origine | au sol, au centre du banc (aucun sommet sous z = 0) |
| Maillage | un seul objet, UV en projection cubique, pas d'animation, pas d'os |

## Import (toi, avec le 3D Importer — décision D7)
1. Dans la place **MET_Sandbox** (jamais le vrai projet) : onglet Accueil → Importer 3D → choisir `assets/models/test/bench.fbx`.
2. Dans les réglages d'import, mettre l'unité de fichier sur **Mètres** (Scale Unit / File Dimensions), garder « Anchored ».
3. Importer, puis me dire « importé » : je mesure la taille dans Studio et je compare à ce tableau (tolérance ± 2 %).

Attendu dans Studio : Size ≈ 6,43 × 3,00 × 2,00 studs (Roblox : X, Y hauteur, Z).
