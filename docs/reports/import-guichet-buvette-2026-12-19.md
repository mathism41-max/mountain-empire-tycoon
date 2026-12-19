# Import — guichet et buvette dans le style de la location, version 2 texturée — 2026-12-19

Statut : **importé dans Studio (MET_Sandbox), vu en jeu**. Accord du créateur le 19/12 à 13 h 46. Rien n'est publié.

## Images
- **Version 2** : `docs/reports/guichet-buvette-texture-v2-2026-12-19.jpg` (ancien modèle, version 1, version 2, gros plans des comptoirs)
- Version 1 (aplats, jugée trop plate par le créateur) : `guichet-buvette-style-location-2026-12-19.jpg`, `guichet-buvette-avant-apres-2026-12-19.jpg`. Ses modèles : commit `bfe50ea7`, mêmes chemins.
- Les mots sur les enseignes sont ajoutés au rendu : les planches des modèles sont vierges (DEC-050).

## Forme et matière
Forme de la location (`MET_Building_Rental_L1_Look1`) : pignon en façade, toit à 28° enneigé, poteaux sombres, encadrements clairs, socle de pierre, lanterne. Matière : **3 textures déjà envoyées** (celles de l'ancienne buvette, Poly Haven CC0), **aucune nouvelle image**. Teinte par `SurfaceAppearance.Color` (déjà acceptée dans Studio pour le coffre de la station).

| Fin du nom de pièce | Image | Teinte | Usage |
|---|---|---|---|
| `_BlockDark`, `_WoodDark` | `wood_plank_wall` (2,33 m) | aucune | rondins modelés (1 rondin = 1 planche de l'image), voliges |
| `_BlockTimber`, `_Timber` | `rough_wood` (1,3 m) | `8E7C72` | poteaux, poutres, rives, pieds, porte |
| `_WoodLight` | `rough_wood` (1,3 m) | aucune | comptoirs, encadrements, étagères, tabourets, tonneaux |
| `_Sign_BlockLight`, `_Sign_WoodLight` | `rough_wood` (1,3 m) | `A68C78` | planche d'enseigne sombre : texte crème lisible |
| `_Stone` | `rustic_stone_wall_02` (1,2 m) | aucune | socle de moellons |

## Mesures (FBX relus, studs)
| | Guichet actuel | Version 1 | **Version 2** | Buvette actuelle | Version 1 | **Version 2** |
|---|---|---|---|---|---|---|
| Triangles | 448 | 524 | **1 855** (budget 2 000) | 2 275 | 1 700 | **5 447** (budget 5 500) |
| MeshParts | 10 | 11 | **9** | 11 | 13 | **12** |
| Taille X × Y × Z | 8,50 × 9,25 × 9,40 | 9,78 × 10,34 × 9,40 | **9,78 × 10,34 × 9,40** | 25,39 × 14,63 × 16,79 | identique | **identique** |

Noms inchangés : `MET_Building_Counter_L1`, `MET_Place_Buvette_A`.

## Ce qui ne change pas
- **Guichet** : pivot, plateau (dessus à 2,85, bord arrière à 0,1), 3 collisions, repères `Staff` (Léa), `TicketSlot`, `Calendar`, paroi +X pleine, arrière ouvert, pièce `_Sign_BlockLight` cherchée par le code.
- **Buvette** : pivot, boîte (tenue par `_Anchor`), 12 collisions, repères `Vendor`, `Order_1` à `_4`, `Steam`, `Smoke_1`.

## Ce qui change
- **Guichet** : toit plus large de 1,28 stud (0,64 de chaque côté, en hauteur) et plus haut de 1,09 ; socle plus large de 0,2 de chaque côté ; plateau plus profond de 0,1 côté client (sa collision s'arrête à 1,6). Repères `Sign` (0 ; 7,86 ; −1,55) et `Lamp` (−3,95 ; 5,51 ; −2,02). **Plus de vitre** : `_Pane` n'existe plus, `StampView.HideParts` la cite encore, sans effet attendu.
- **Buvette** : le faîtage passe de côté à face (pignon en façade) ; l'avant-toit ne couvre plus les tabourets. Repères `Sign`, `Lights_1`, `Lights_2`, `Garland` déplacés (aucun usage trouvé dans `src/` pour cette buvette). Aucune pièce recolorable : une pièce texturée garde son image.

## Fichiers
- `assets/models/style_location/guichet_location.fbx`, `buvette_location.fbx` (et `_parts.json`)
- `assets/blender/style_location/guichet_buvette_location.blend`
- `tools/blender/model_guichet_buvette_location.py` (modèles, rendus avec `--tiles=<dossier> --v1=<dossier des FBX de la version 1>`), `sheet_guichet_buvette_location.py` (planches)
- `tools/blender/finish_guichet_buvette_location_studio.luau` (généré, jamais exécuté)

## Import, après le « oui »
1. Dans `MET_Assets`, **renommer** les modèles actuels (ex. `MET_Building_Counter_L1_Avant`, `MET_Place_Buvette_A_Avant`) : `FinishImport` ne remplace jamais un modèle du même nom, et cela garde le retour en arrière.
2. Un envoi par FBX, `insert_asset`, puis :
   - `FinishImport { name = "MET_Building_Counter_L1", folder = "Buildings", x = 9.78, y = 10.34, z = 9.4, parts = 9 }`
   - `FinishImport { name = "MET_Place_Buvette_A", folder = "Place", x = 25.39, y = 14.63, z = 16.79, parts = 12 }`
3. Sélectionner les 2 modèles et lancer le script de finition (textures et teintes, collisions, repères).
4. Play : Léa au comptoir, vue du tampon, calendrier sur la paroi +X, enseigne « Billets », pose de la buvette ; captures en qualité haute et basse.

## Limites
- Rendus Blender seulement : la teinte et le relief sont à juger dans Studio, en qualité haute et basse (en basse, Roblox peut simplifier les cartes de normales ; les rondins restent car ils sont modelés).
- Vue du tampon simulée dans Blender (œil à 5,2, 24°, champ 56°, 16:9) : plateau et client dégagés, un coin d'encadrement au bord droit. `_WoodLight` (plateau, encadrements), `_Stone` et `_Iron` ne sont pas dans `HideParts` : à regarder en Play, surtout en écran large.
- « Buvette » n'est écrit nulle part par le jeu : l'enseigne restera **vierge** tant que le Lead n'ajoute pas le texte sur `MET_Place_Buvette_A_Sign_WoodLight`.
- Niveaux 2 à 4 du guichet : toujours les pièces simples de `CounterService`, pas dans ce style.
- La neige n'a pas de texture (blanc lisse, bords arrondis). Anses des tasses carrées.
- Art Bible §32.1 et DEC-077 demandent un palier 1 sans veinage : la version 2 s'en écarte sur demande du créateur, décision à noter par le Studio Director.
- **La location** (non touchée) est elle-même en aplats : à côté de ces deux modèles, elle paraîtra plus plate. Pour la mettre au même niveau : même script (rondins, 3 textures, moellons, neige arrondie, lanterne à barreaux), un nouvel envoi du modèle. Ses pièces `_Primary` / `_Secondary` devraient rester unies pour garder le choix des couleurs.

## Résultat de l'import (19/12)
| Modèle | Asset ID | Modération | Taille mesurée | MeshParts | Textures |
|---|---|---|---|---|---|
| `MET_Building_Counter_L1` | 110909722712123 | Approved | 9,78 × 10,34 × 9,40 | 9 / 9 | 5 pièces |
| `MET_Place_Buvette_A` | 100341043296982 | Approved | 25,39 × 14,63 × 16,79 | 12 / 12 | 5 pièces |

- Anciens modèles rangés dans `ServerStorage.MET_ModelesAvant` (retour en arrière : les remettre dans `MET_Assets.Buildings` et `MET_Assets.Place`).
- Essai en Play (2 784 tests réussis, `HandsOnProof` réussi) : façades du bon côté, enseignes « Billets » et « Buvette » lisibles, Léa visible, vue du tampon dégagée
  (un montant clair de l'encadrement entre à droite de l'image). Image : `docs/reports/guichet-buvette-en-jeu-2026-12-19.jpg`.
- « Buvette » est écrit par `ConstructionService` (`SPOT_BOARDS`).
- Pas contrôlé : qualité graphique basse, nuit, téléphone et PS5.
