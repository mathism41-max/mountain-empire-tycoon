# Fiche d'import — Portail de tunnel de la voie ferrée du village (`MET_Village_TunnelPortal_A`)

Statut : **généré + exporté + FBX relu dans Blender** (2026-12-07). **Pas importé dans Studio.** Pas vérifié en jeu.
Commande : `docs/design/VILLAGE.md` §2.2 (voie ferrée à z = −358 m, −22 m, portails à x = ±185 m) et §9 (ligne `MET_Village_TrackTunnel`).

| Élément | Valeur |
|---|---|
| Source | `assets/blender/village/tunnel_portal.blend` (régénérable, rien à la main) |
| Export | `assets/models/village/tunnel_portal.fbx` (71 Ko), mesures `tunnel_portal_parts.json` |
| Aperçus | `tunnel_portal_preview.png` (3/4 face), `tunnel_portal_front.png` (face) : talus factice, personnage de 5 studs (rouge), gabarit du train 12 × 16 studs (bleu) ; rendu seulement, rien de cela n'est dans le FBX |
| Reproduire | `blender --background --factory-startup --python tools/blender/model_tunnel_portal.py -- .` (`--no-render` pour sauter les aperçus) |
| Triangles (FBX relu) | **1 128** (budget 1 200 : 2 portails + voie + murets = 3 000, VILLAGE.md §9) |
| Size dans Studio (X × Y × Z) | **66,98 × 30,95 × 48,20 studs** (26,8 × 12,4 × 19,3 m à 0,4 m/stud de la carte) |
| Ouverture | 18 studs de large × 22 studs sous la clé (piédroits 13 + arc plein cintre de rayon 9) ; gabarit 12 × 16 du train : 3 studs de jeu de chaque côté, 3,4 au-dessus aux épaules |
| Tunnel visible | revêtement de 19 studs derrière la façade (pierre puis ardoise sombre), fond noir mat à 23–24,1 studs, sol de ballast |
| Un seul modèle pour les 2 portails | le code le tourne (voir Placement) |

## MeshParts (une par matière, palette `met_kit.PALETTE`, posée par ApplyPalette / FinishImport)

| MeshPart | Triangles | Rôle |
|---|---|---|
| `_Stone` | 260 | façade, pilastres, murs en aile, piles d'about, revêtement de l'entrée — **SurfaceAppearance** `rustic_stone_wall_02` (Poly Haven CC0, images déjà envoyées, 1 image = 1,5 m, UV boîte à l'échelle réelle) |
| `_Concrete` | 376 | pierre de taille claire : 13 voussoirs dont la clé, chaînes d'angle, soubassement, corniche, couvertines |
| `_Snow` | 180 | neige sur la couvertine, la corniche, les murs en aile et les piles |
| `_SnowShade` | 88 | congères au pied de la façade, 6 glaçons sous la corniche |
| `_Roof` | 116 | revêtement du fond du tunnel (ardoise sombre : l'intérieur s'assombrit) |
| `_Iron` / `_Light` | 64 / 20 | lanterne en fer forgé sur le pilier gauche, ampoule chaude #FFB65C (Neon) |
| `_Rubber` | 12 | fond du tunnel, noir mat #1C1C1E |
| `_Rock` | 12 | sol de ballast dans le tunnel |

Aucune nouvelle couleur ni nouvelle texture : rien à ajouter à ApplyPalette, aucun nouvel envoi d'image.

## Repère, pivot et placement

- Pivot (après `FinishImport`, centre de l'emprise au sol) = **milieu du bas de l'ouverture, dans le plan avant de la façade, au niveau du rail**. L'emprise est symétrique exprès (Z de −24,1 à +24,1) pour que ce pivot tombe juste.
- **LookVector du Model = côté village** (façade vers −Z local, comme les bâtiments, cran 0) ; le tunnel s'enfonce vers +Z local ; les murs en aile s'ouvrent vers −Z.
- Portail Est (x = +185 m, repère de la vallée) : pivot à (+185 ; −22 ; −358) m, soit (462,5 ; −55 ; −895) studs + origine de la vallée, LookVector **−X** (cran 6). Portail Ouest (x = −185 m) : (−462,5 ; −55 ; −895), LookVector **+X** (cran 18). Le rail passe sur l'axe X = 0 local du portail.
- Placement par le Lead avec le village (ne pas poser dans les vallées à l'import).

## Finition dans Studio : `tools/blender/finish_tunnel_portal_studio.luau` (généré, non exécuté)

Après `FinishImport { name = "MET_Village_TunnelPortal_A", folder = "Village", x = 66.98, y = 30.95, z = 48.2, parts = 9 }` :
1. aucune MeshPart ne collisionne (une collision maillée de l'arc boucherait l'ouverture) ;
2. SurfaceAppearance pierre sur `_Stone` ;
3. dossier `Colliders` : 11 Parts invisibles (2 piliers, linteau, 2 murs et voûte du tunnel, fond, 2 murs en aile inclinés comme leur dessus, 2 piles d'about) ;
4. attributs **`CarveCenter` = (0 ; 11,85 ; 14,05)** et **`CarveSize` = (21 ; 23,7 ; 20,1)** studs, repère du pivot : volume de terrain à vider (`Terrain:FillBlock(pivot * CFrame.new(CarveCenter), CarveSize, Air)`) avant de poser le portail, sinon la neige du relief remplit le tunnel.

## Checklist d'import (Studio Director, DEC-025)

1. Open Cloud `POST /assets/v1/assets` (un seul envoi, type Model, `tunnel_portal.fbx`), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessus : contrôle de taille ± 2 % (66,98 × 30,95 × 48,20), rangement `ReplicatedStorage.MET_Assets.Village.MET_Village_TunnelPortal_A`.
3. Sélectionner le Model, coller `finish_tunnel_portal_studio.luau` ; sortie attendue : `1 SurfaceAppearance, 11 Parts de collision`.
4. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, arc en haut (pas retourné), glaçons sous la corniche ; capture qualité haute et basse, éclairage Realistic.

## Limites et points pour le Lead (relief)

- **Relief-2 : entre deux vallées voisines (1-2, 2-3, 4-5, 5-6), il ne reste presque plus de crête au droit des portails.** Les bouts arrondis des deux tranchées (`RailCut`, pente 1) se rejoignent : à 10–20 m derrière le portail, le terrain n'est qu'à 2 à 6 m au-dessus du rail (mesuré avec `massif_relief.py` : 2,0 / 6,2 / 2,3 m à x = 195 / 200 / 205 m, contre 26–27 m avant modelage). Le portail (12,4 m de haut, tunnel de 9,6 m) se retrouverait à l'air libre, voûte visible par-derrière. À prévoir dans relief-3 : **arrêter la tranchée au plan de la façade** (pas de bout arrondi au-delà de x = ±185 m) et garder derrière la façade un terrain ≥ 13 m au-dessus du rail sur ≥ 10 m de profondeur.
- **Parvis** : les murs en aile retiennent les talus ; devant la façade, sol plat au niveau du rail entre leurs faces intérieures (demi-largeur 8,4 m contre la façade, 11,9 m à 8,8 m devant). Avec relief-2 (fond plat de 4 m de demi-largeur puis talus à 45°), les ailes sont en partie enterrées : acceptable, mais un parvis plat est plus crédible.
- **Train** : il doit disparaître (ou être masqué) quand son avant passe le fond noir (24 studs derrière la façade), sinon il ressort du terrain derrière le portail.
- Couleurs plates hors `_Stone` (pierre de taille = matière Concrete de Roblox) ; occlusion ambiante non cuite. Non vérifié en qualité basse dans Studio.
