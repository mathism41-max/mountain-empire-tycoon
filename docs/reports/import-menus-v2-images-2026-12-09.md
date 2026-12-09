# Import — Images de matière des menus v2 (DEC-113, `docs/ui/MENUS_V2.md` §5.1) — 2026-12-09

Statut : **généré, exécuté localement** (PNG écrits, planches de contrôle relues). **Rien n'est envoyé ni importé dans Studio**, rien n'est vérifié en jeu.

Commande : Studio Director, 2026-12-09. DEC-113 : **bois (B)** pour Ma station, Construire, Paramètres ; **carnet de Steve (A)** pour Quêtes, Carte, Cadeaux. Maquettes de référence : `docs/ui/maquettes/menus-v2/B-station.png`, `A-quetes.png`.

## Fichiers

- Script (régénérable, rien à la main) : `tools/blender/render_menus_v2_images.py` — `py -3 -I -X utf8 tools/blender/render_menus_v2_images.py .` (Python + numpy, ni Blender ni PIL ; PNG écrits avec zlib). Tout est dessiné par le script (champs de distance, bruits) : **aucune image externe, aucune texture tierce, aucun texte, aucune marque**. Couleurs = jetons de `src/client/UI/CarnetTheme.luau` (Paper, Leather, Stitch, Brass, Plank, PlankGap, Frame, Enamel, Screw, Selection…).
- Images : `assets/ui/menus-v2/` (10 PNG RGBA, fond transparent).
- Découpes et marges (lisibles par le code) : `assets/ui/menus-v2/menus_v2_images.json`.
- Planches de contrôle : `assets/ui/menus-v2/_planche_menus_v2.png` (maquettes B et A **recomposées avec ces images**, 9-slice et Tile appliqués comme dans Roblox) et `_planche_atlas_menus_v2.png` (les 2 atlas sur damier, découpes encadrées).

## Les 10 images à envoyer (total : **10**)

Mémoire de texture : **≈ 2 Mo** par atlas 1024 × 512, **1 Mo** par image 512 × 512. Menu bois (B) : planches + cadre + atlas bois + atlas papier ≈ **6 Mo** ; carnet (A) : couverture + 2 pages + atlas papier + petites tuiles ≈ **5 Mo** (budget §5.1 : ≈ 6 Mo).

| # | Image | Taille | Pose dans Roblox | SliceCenter (Rect px) | Usage |
|---|---|---|---|---|---|
| 1 | `MET_UI_Carnet_Cover.png` | 512 × 512 | `ScaleType.Slice` | 64, 64, 448, 448 | A : couverture de cuir (bord usé, sillon de couture continu à 22 px du bord) |
| 2 | `MET_UI_Carnet_PageLeft.png` | 512 × 512 | `Slice` | 32, 32, 480, 480 | A : page de gauche, pliure (ombre de reliure) à droite dans la bande de 32 px |
| 3 | `MET_UI_Carnet_PageRight.png` | 512 × 512 | `Slice` | 32, 32, 480, 480 | A : page de droite, pliure à gauche |
| 4 | `MET_UI_Carnet_Lines.png` | 256 × 48 | `ScaleType.Tile`, `TileSize` 256 × 48 | — | A : une ligne bleue (#9DB4C8) par 48 px, par-dessus les pages |
| 5 | `MET_UI_Carnet_Margin.png` | 16 × 64 | `Tile`, `TileSize` 16 × 64 | — | A : double marge rouge (bande verticale de 16 px de large) |
| 6 | `MET_UI_Carnet_Stitch.png` | 32 × 12 | `Tile`, `TileSize` 32 × 12 | — | A : point de couture crème (#EBD7A8) ; 4 bandes posées dans le sillon du cuir ; bandes verticales = ImageLabel tourné de 90° (objet feuille) |
| 7 | `MET_UI_Wood_Planks.png` | 512 × 512 | `Tile`, `TileSize` 512 × 512 (ou 256 × 256 pour des planches plus fines) | — | B : 4 planches horizontales de 128 px, joints, aboutements cloués, nœuds ; **raccord parfait** dans les deux sens |
| 8 | `MET_UI_Wood_Frame.png` | 512 × 512 | `Slice`, **centre transparent** (par-dessus les planches) | 64, 64, 448, 448 | B : cadre de 40 px, coupes d'onglet, 4 vis, ombre portée vers l'intérieur |
| 9 | `MET_UI_Paper_Atlas.png` | 1024 × 512 | atlas : `ImageRectOffset` / `ImageRectSize` | voir tableau | A **et** B : papiers, rubans, punaise, trombone, tampon, traits au crayon, petits dessins, sélection, laiton |
| 10 | `MET_UI_Wood_Atlas.png` | 1024 × 512 | atlas | voir tableau | B : plaque émaillée, flèche, ardoise, étiquette, bouton de laiton, voyants, vis |

Teintes : les images « blanches » se teintent par `ImageColor3` (multiplication) : traits au crayon, tampon, rail de barre, hachures, onglet intercalaire, voyant allumé, flèche de direction. Les autres gardent `ImageColor3` blanc.

### Atlas papier `MET_UI_Paper_Atlas.png` (1024 × 512, 25 découpes)

Offset et taille = `ImageRectOffset`, `ImageRectSize` (px). SliceCenter **relatif à la découpe**.

| Découpe | Offset | Taille | SliceCenter | Usage |
|---|---|---|---|---|
| Note | 0, 0 | 256 × 256 | 24, 22, 232, 232 | pense-bête (`ImageColor3` #FFE9A8), fiche bristol (blanc), feuille de la Lettre |
| Ticket | 260, 0 | 256 × 128 | 24, 36, 232, 104 | forfait, ticket scotché (prix, points ❄) : bandeau or en haut, perforations à gauche |
| PencilCircle | 520, 0 | 256 × 128 | — | cercle au crayon autour d'un chiffre (teinte : rouge #A3322A, or d'encre, vert) |
| Tab | 780, 0 | 192 × 96 | 28, 30, 164, 80 | onglet intercalaire ; 3 teintes par `ImageColor3` (blanc = actif) |
| Selection | 780, 100 | 128 × 128 | 32, 32, 96, 96 | image de sélection manette et survol : contour d'encre 4 px + halo or #FFD27A (§5.3) |
| PencilCheck | 916, 100 | 96 × 96 | — | coche (étape faite), vert ForestInk #2F6B2A |
| Stamp | 260, 132 | 256 × 96 | 24, 24, 232, 72 | cadre de tampon (EN COURS, RÉUSSIE, NOUVEAU, REÇU) ; `ImageColor3` = encre ; texte Special Elite par-dessus |
| DrawFlake | 520, 132 | 128 × 128 | — | flocon (remplace ❄) |
| BrassCorner | 916, 200 | 96 × 96 | — | coin de laiton du carnet (haut-gauche ; `Rotation` 90 / 180 / 270 pour les autres) |
| DrawEnvelope | 260, 232 | 128 × 128 | — | enveloppe de Steve (cachet de cire) |
| DrawLock | 652, 232 | 128 × 128 | — | cadenas (remplace 🔒) |
| DrawStarFull | 784, 232 | 128 × 128 | — | étoile pleine (★) |
| DrawStarEmpty | 0, 260 | 128 × 128 | — | étoile vide (☆) |
| DrawParcel | 392, 264 | 128 × 128 | — | colis (remplace 🎁) |
| Paperclip | 948, 300 | 48 × 128 | — | trombone (fiche bristol) |
| PencilArrow | 132, 364 | 192 × 64 | — | flèche au crayon (« ← en cours » : `Rotation` 180) |
| TapeA | 524, 364 | 160 × 64 | — | ruban adhésif, forme 1 (translucide), posé en biais |
| PencilRail | 688, 364 | 256 × 32 | 16, 10, 240, 22 | barre au crayon : rail (teinte encre) |
| TapeB | 328, 396 | 128 × 56 | — | ruban adhésif, forme 2 |
| Pin | 460, 396 | 48 × 48 | — | punaise rouge (A et B) |
| PencilUnderline | 688, 400 | 256 × 32 | — | souligné au crayon |
| PencilWave | 0, 432 | 256 × 32 | — | vague au crayon |
| PencilBox | 260, 432 | 64 × 64 | — | case à cocher |
| BrassArrow | 512, 432 | 48 × 48 | — | petite flèche de laiton de la sélection (à gauche de l'élément choisi) |
| Hatch | 564, 432 | 32 × 32 | — | hachures de la barre (motif raccordable) — voir limite « Tile + atlas » |

### Atlas bois `MET_UI_Wood_Atlas.png` (1024 × 512, 8 découpes)

| Découpe | Offset | Taille | SliceCenter | Usage |
|---|---|---|---|---|
| Slate | 0, 0 | 512 × 256 | 40, 40, 472, 212 | ardoise « Bulletin du jour » (cadre de chêne, craie estompée) ; texte craie par-dessus |
| Enamel | 516, 0 | 256 × 256 | 44, 44, 212, 208 | plaque émaillée vissée (note de la station, bouton Fermer) ; éclats seulement dans les coins |
| LampOn | 780, 0 | 32 × 48 | — | voyant allumé (blanc) : `ImageColor3` vert / rouge / or |
| LampOff | 816, 0 | 32 × 48 | — | voyant éteint |
| Screw | 852, 0 | 32 × 32 | — | vis seule |
| ArrowSign | 0, 260 | 256 × 96 | 52, 32, 196, 64 | onglet en flèche de direction : `ImageColor3` blanc = actif (émail crème), #8A5A3A = inactif (bois) ; pointe et encoche dans les bords fixes |
| LuggageTag | 260, 260 | 256 × 96 | 64, 24, 232, 68 | étiquette de bagage kraft à œillet (« 3 remontées en service ») |
| BrassButton | 520, 260 | 256 × 96 | 32, 28, 224, 64 | bouton de laiton (« Damer la piste », « Y aller », « Débloquer ») |

## Checklist d'import (Studio Director, après le « oui » du créateur pour ce lot)

1. Open Cloud `POST /assets/v1/assets`, `assetType "Image"` (pas « Decal »), **un envoi par PNG** (10 envois), puis noter les 10 `rbxassetid` ici et dans `menus_v2_images.json` (ou une table du module UI).
2. Les planches `_planche_*.png` et `menus_v2_images.json` ne s'envoient pas.
3. Contrôle dans Studio (MET_Sandbox, un ScreenGui de test, supprimé après) : couverture et cadre en `Slice` à 1680 × 900 ; planches en `Tile` ; un objet d'atlas en `Slice` avec `ImageRectOffset` / `ImageRectSize` (contrôler que `SliceCenter` est bien relatif à la découpe) ; captures en qualité haute et basse.
4. Remettre les IDs à l'ui-ux (`src/client/UI/`, brique `CarnetBook` et vues bois) : tant qu'ils ne sont pas posés, les matières provisoires (dégradés) restent.

## Limites

- **Rien n'est envoyé ni vérifié dans Studio** ; la netteté à 2-3 m sur télé reste à voir.
- **Tile + atlas** : je ne suis pas sûr que `ScaleType.Tile` respecte `ImageRectOffset` / `ImageRectSize`. Si non, les hachures (`Hatch`) doivent devenir une image séparée de 32 × 32 (le script peut l'écrire seule) ou être remplacées par un remplissage uni. Les tuiles du carnet (lignes, marge, couture) et les planches sont déjà des images séparées pour cette raison.
- **9-slice** : les bords étirés étirent aussi leur grain (couverture et cadre surtout sur de grandes fenêtres). Le grain des bords a été gardé doux, et la couture est une tuile séparée pour que ses points ne s'allongent pas. Utiliser `SliceScale` (0,55 à 0,8) pour garder des bords fins à 1080p.
- Les traits au crayon et les petits dessins sont « propres » (léger tremblé) : pas de vrai crayon scanné.
- **Croquis de la vallée** (Carte, 1024 × 768) : **pas fait**. MENUS_V2 §6 étape 2 le lie à l'accord du créateur sur les numéros ; il demande aussi une vue de dessus de la vallée (à produire depuis Studio ou les plans de `assets/plans/`). À commander séparément.
- Pas d'atlas pour l'image de sélection du HUD ni pour les glyphes de manette (fournis par Roblox).
