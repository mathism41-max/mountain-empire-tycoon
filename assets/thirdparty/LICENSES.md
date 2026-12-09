# Ressources tierces téléchargées (DEC-083, DEC-085)

Téléchargées le **2026-12-09** par `tools/blender/fetch_thirdparty_cc0.py` (lancé avec `py -I`, hors des dossiers téléchargés), seulement depuis les sites officiels, sans compte, sans paiement, sans clé. Aucun script contenu dans les archives n'a été exécuté. Journal brut (octets, empreintes, auteurs) : `fetch_log.json`.

Les fichiers bruts (≈ 66 Mo au total) **ne sont pas versionnés** (`.gitignore`) : seuls ce fichier, `fetch_log.json`, les `polyhaven_info.json` et les `License.txt` de Kenney le sont. Le script les retélécharge à l'identique (empreintes MD5 Poly Haven contrôlées, SHA-256 des zips Kenney notées). Les conversions utilisées par le jeu sont versionnées ailleurs (`assets/textures/…`, `assets/models/kit_village_props/`).

| Fichier / dossier | Source | URL | Taille réelle téléchargée | Auteur(s) | Licence (preuve) | Date | Utilisé dans |
|---|---|---|---|---|---|---|---|
| `polyhaven/white_stucco_02/` (diff, nor_gl, rough, PNG 1k) | Poly Haven (API publique) | https://polyhaven.com/a/white_stucco_02 | 13 171 142 o | Dimitrios Savva | CC0 (polyhaven.com/license ; `polyhaven_info.json`) | 2026-12-09 | `assets/textures/polyhaven/white_stucco_02/*_met.png` |
| `polyhaven/dark_planks/` (diff, nor_gl, rough, PNG 1k) | Poly Haven | https://polyhaven.com/a/dark_planks | 4 632 643 o | Rob Tuytel | CC0 | 2026-12-09 | `assets/textures/polyhaven/dark_planks/*_met.png` |
| `polyhaven/wine_barrel_01/` (glTF 1k + diff/arm/nor_gl JPG) | Poly Haven | https://polyhaven.com/a/wine_barrel_01 | 924 683 o | James Ray Cock | CC0 | 2026-12-09 | `MET_Prop_Barrel_A`, `MET_Prop_CrateStack_A`, atlas |
| `polyhaven/wooden_crate_01/` | Poly Haven | https://polyhaven.com/a/wooden_crate_01 | 2 277 087 o | James Ray Cock | CC0 | 2026-12-09 | `MET_Prop_Crate_A`, `MET_Prop_CrateStack_A`, atlas |
| `polyhaven/wooden_crate_02/` | Poly Haven | https://polyhaven.com/a/wooden_crate_02 | 2 236 220 o | James Ray Cock, Jurita Burger | CC0 | 2026-12-09 | `MET_Prop_Crate_B`, `MET_Prop_CrateStack_A`, atlas (monogramme effacé) |
| `polyhaven/wooden_bucket_01/` | Poly Haven | https://polyhaven.com/a/wooden_bucket_01 | 2 331 642 o | James Ray Cock | CC0 | 2026-12-09 | `MET_Prop_Bucket_A`, `MET_Prop_CrateStack_A`, atlas |
| `polyhaven/CheeseBox_01/` | Poly Haven | https://polyhaven.com/a/CheeseBox_01 | 493 852 o | Gabriel Radić | CC0 | 2026-12-09 | `MET_Prop_CheeseBoxes_A`, atlas (tampons et nom effacés) |
| `kenney/holiday-kit/kenney_holiday-kit.zip` (+ `extracted/`, 10,6 Mo) | Kenney (lien officiel « Continue without donating ») | https://kenney.nl/assets/holiday-kit | 4 482 244 o (SHA-256 `fde4d514…dd769`) | Kenney | CC0 (`extracted/License.txt`, « Holiday Kit (2.0) ») | 2026-12-09 | `MET_Prop_Sled_A` (forme de `sled.glb`, recolorée) |
| `kenney/furniture-kit/kenney_furniture-kit.zip` (+ `extracted/`, 17,7 Mo) | Kenney (même lien officiel) | https://kenney.nl/assets/furniture-kit | 5 130 729 o (SHA-256 `e67652d0…6b0`) | Kenney | CC0 (`extracted/License.txt`, « Furniture Kit (2.0) ») | 2026-12-09 | rien pour l'instant (réservé au futur kit d'intérieurs) |

## Non téléchargé

| Pack | Raison |
|---|---|
| Quaternius « Medieval Village MegaKit » (https://quaternius.com) | Le bouton de téléchargement du site officiel ouvre la fenêtre d'achat itch.io (« prix libre », choix gratuit ou payant) : c'est un parcours de paiement sur un autre site, la consigne demande de s'arrêter. Charrette et bûches ont été modélisées à la place. À faire par le créateur s'il le souhaite (choisir 0 € sur itch.io), puis relancer l'adaptation. |
