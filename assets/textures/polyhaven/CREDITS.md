# Textures Poly Haven : sources et licences

Toutes les textures de ce dossier viennent de [Poly Haven](https://polyhaven.com), sous licence **CC0** (domaine public, aucune attribution exigée ; on la note quand même). Téléchargées le **2026-12-06** par l'API publique (`https://api.polyhaven.com/files/<id>`, sans compte ni clé), en 1K PNG, sommes MD5 contrôlées contre celles de l'API. Aucun fichier n'a été exécuté.

| Id | Nom | Auteur | Publiée le | Taille réelle d'une répétition | URL | Licence | Cartes téléchargées |
|---|---|---|---|---|---|---|---|
| `wood_plank_wall` | Wood Plank Wall | Dimitrios Savva | 2021-12-23 | 1 × 1 m (scan) ; utilisée à 1,553 m (planches de 14 cm) | https://polyhaven.com/a/wood_plank_wall | CC0 | diff, nor_gl, rough |
| `rough_wood` | Rough Wood | Rob Tuytel | 2018-06-29 | 0,5 × 0,5 m | https://polyhaven.com/a/rough_wood | CC0 | diff, nor_gl, rough |
| `rustic_stone_wall_02` | Rustic Stone Wall 02 | Amal Kumar | 2023-07-06 | 1,5 × 1,5 m | https://polyhaven.com/a/rustic_stone_wall_02 | CC0 | diff, nor_gl, rough |
| `blue_metal_plate` | Blue Metal Plate | Rob Tuytel | 2024-09-26 | 2,5 × 2,5 m | https://polyhaven.com/a/blue_metal_plate | CC0 | diff, nor_gl, rough (téléchargées le **2026-12-07**, même méthode, MD5 contrôlées) |

## Fichiers

- `<id>_<carte>_1k.png` : fichiers d'origine, inchangés (certains en 16 bits ou RVBA).
- `<id>_<carte>_1k_met.png` : **copies à envoyer dans Roblox**, produites par `tools/blender/remodel_rental_l1_v2.py` : 8 bits, RVB, sans alpha, 1024 × 1024. Les cartes couleur de `wood_plank_wall` et `rough_wood` sont en plus **teintées** (gain par canal) pour rejoindre la palette de l'Art Bible (#6A4630 et #8A6446). Les normales (convention OpenGL, `nor_gl`) et les rugosités ne sont pas modifiées, seulement converties en 8 bits.
- `blue_metal_plate/*_1k_met.png` : produites par `tools/blender/model_groomer_v1.py`, mêmes règles (8 bits, RVB, 1024 × 1024). La carte couleur est **désaturée** (luminance) puis calée sur le graphite #34373B de la planche 01 : l'acier peint bleu du scan devient un acier peint presque noir, rayures et éclats conservés.

## Utilisation

| Asset | Pièces |
|---|---|
| `MET_Building_Rental_L1_V2` (`assets/models/buildings/rental_l1_v2_FICHE.md`) | WoodDark ← `wood_plank_wall` ; WoodLight et Red (enseigne) ← `rough_wood` ; Stone ← `rustic_stone_wall_02` |
| `MET_Vehicle_Groomer_A` (`assets/models/vehicles/groomer_FICHE.md`) | Iron (châssis, garde-boue, plateau, cadres de chenille, montants, carter et tambour de fraise, crampons) ← `blue_metal_plate` |
