# Import — guichet et buvette dans le style de la location — 2026-12-19

Statut : **généré, exporté, FBX relu dans Blender**. Rien n'est envoyé ni importé, rien n'est vérifié en jeu. Accord du créateur à demander sur images avant l'envoi (DEC-025).

## Images
- `docs/reports/guichet-buvette-style-location-2026-12-19.jpg` (location, guichet, buvette)
- `docs/reports/guichet-buvette-avant-apres-2026-12-19.jpg`
- Les mots sur les enseignes sont ajoutés au rendu : les planches des modèles sont vierges (DEC-050).

## Référence de style
`MET_Building_Rental_L1_Look1` (1er choix de `Config/Buildings.Rental.assets`) : blocs lisses sans texture, pignon en façade, toit à 28° enneigé, poteaux et poutre brun sombre `4A3020`, murs `6B4528`, devanture `8A5A34`, encadrements `A27A52`, plateau et enseigne sable `C4A06E`, socle de pierre `8C8C88`, lanterne. Pas de volets sur ce modèle, donc aucun ici.

## Mesures (FBX relus, studs)
| | Guichet actuel | Guichet nouveau | Buvette actuelle | Buvette nouvelle |
|---|---|---|---|---|
| Nom du modèle | `MET_Building_Counter_L1` | même nom | `MET_Place_Buvette_A` | même nom |
| Triangles | 448 | **524** | 2 275 | **1 700** |
| MeshParts | 10 | **11** | 11 | **13** |
| Taille X × Y × Z | 8,50 × 9,25 × 9,40 | **9,78 × 10,34 × 9,40** | 25,39 × 14,63 × 16,79 | **identique** |

## Ce qui ne change pas
- **Guichet** : pivot, plateau (dessus à 2,85, bord arrière à 0,1), 3 collisions, repères `Staff` (Léa), `TicketSlot`, `Calendar`, paroi +X pleine, arrière ouvert, pièce `_Sign_BlockLight` cherchée par le code.
- **Buvette** : pivot, boîte (tenue par `_Anchor`), 12 collisions, repères `Vendor`, `Order_1` à `_4`, `Steam`, `Smoke_1`.

## Ce qui change
- **Guichet** : toit plus large de 1,28 stud (0,64 de chaque côté, en hauteur) et plus haut de 1,09 ; socle plus large de 0,2 de chaque côté ; plateau plus profond de 0,1 côté client (sa collision s'arrête à 1,6). Repères `Sign` (0 ; 7,86 ; −1,55) et `Lamp` (−3,95 ; 5,52 ; −1,9). **Plus de vitre** : `_Pane` n'existe plus, `StampView.HideParts` la cite encore, sans effet attendu.
- **Buvette** : le faîtage passe de côté à face (pignon en façade) ; l'avant-toit ne couvre plus les tabourets. Repères `Sign`, `Lights_1`, `Lights_2`, `Garland` déplacés (aucun usage trouvé dans `src/` pour cette buvette). Les clés `_Primary` (porte) et `_Secondary` (encadrements) deviennent recolorables, comme sur la location.

## Fichiers
- `assets/models/style_location/guichet_location.fbx`, `buvette_location.fbx` (et `_parts.json`)
- `assets/blender/style_location/guichet_buvette_location.blend`
- `tools/blender/model_guichet_buvette_location.py` (modèles, rendus avec `--tiles=<dossier>`), `sheet_guichet_buvette_location.py` (planches)
- `tools/blender/finish_guichet_buvette_location_studio.luau` (généré, jamais exécuté)

## Import, après le « oui »
1. Dans `MET_Assets`, **renommer** les modèles actuels (ex. `MET_Building_Counter_L1_Avant`, `MET_Place_Buvette_A_Avant`) : `FinishImport` ne remplace jamais un modèle du même nom, et cela garde le retour en arrière.
2. Un envoi par FBX, `insert_asset`, puis :
   - `FinishImport { name = "MET_Building_Counter_L1", folder = "Buildings", x = 9.78, y = 10.34, z = 9.4, parts = 11 }`
   - `FinishImport { name = "MET_Place_Buvette_A", folder = "Place", x = 25.39, y = 14.63, z = 16.79, parts = 13 }`
3. Sélectionner les 2 modèles et lancer le script de finition (couleurs, collisions, repères).
4. Play : Léa au comptoir, vue du tampon, calendrier sur la paroi +X, enseigne « Billets », pose de la buvette ; captures en qualité haute et basse.

## Limites
- Vue du tampon simulée dans Blender (œil à 5,2, 24°, champ 56°, 16:9) : plateau et client dégagés, un coin d'encadrement au bord droit. `_Secondary` n'est pas dans `HideParts` : à regarder en Play, surtout en écran large.
- « Buvette » n'est écrit nulle part par le jeu aujourd'hui : l'enseigne restera **vierge** tant que le Lead n'ajoute pas le texte sur `MET_Place_Buvette_A_Sign_BlockSand`.
- Niveaux 2 à 4 du guichet : toujours les pièces simples de `CounterService`, pas dans ce style.
- Texte crème sur planche sable : peu contrasté (déjà le cas de la location).
