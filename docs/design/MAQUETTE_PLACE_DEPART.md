# Maquette grise de la place du départ (17/12) — EMPLACEMENTS VALIDÉS par Mathis, plan FIGÉ

Propriétaire : Studio Director (brouillon issu du fil « plan de la vallée »). Image : `plan-vallee/place-depart-v2.png` (dossier projet).
But : poser dans MET_Sandbox des blocs gris, sans déco, pour se promener à la manette et juger si la place fait vide. Ne rien publier, ne toucher à aucune sauvegarde.

## Repère et échelle
- Repère local de la vallée (comme `ValleyTemplate`) : X en travers, Z vers le haut (les pistes), en **mètres** ; 1 m = 2,5 studs (`World.StudsPerMeter`). Hauteur 0 = front de neige plat.
- Zone Building : x -150 à 150, z -112 à -3. Cran 0 = façade vers -Z ; la porte regarde l'allée la plus proche.
- Sources : `ValleyTemplate.Spots / Emplacements`, `Heritage`. Positions lues dans la config cloud du 15/12 (le PC peut avoir changé : vérifier).

## Blocs existants (taille en mètres L × P)
| Bloc | Centre (x ; z) | Taille |
|---|---|---|
| Spawn (disque) | (8 ; -78) | rayon 12 |
| Guichet | (20 ; -60) | 4 × 2,5 (existant, garder là) |
| Location (Rental_A) | (-5 ; -45) | 12,8 × 10,4 |
| Garage (Groomer_A) | (-40 ; -40) | 9,6 × 12,8 |
| Buvette (Heritage) | (60 ; -70) | 8 × 5,6 |
| Vieille gare | (-158 ; -60) | 9,6 × 14,4 |
| Terrain débutants | rect x -150 à -110, z -86 à -26 | |
| École (School) | (-120 ; -45) dans la maquette (School_A est à (-75 ; -75)) | 19 × 16 |
| Hôtel (Hotel_A) | (-95 ; -100) | 25,6 × 17,6 |
| Boutiques (Shop_*) | (0 ; -8), (-25 ; -45), (25 ; -95), (70 ; -30) | 6,4 × 6,4 chacune |

## Blocs nouveaux (gris)
- **13 petites maisons 7 × 6 m** : (-90,-84) (-75,-84) (-60,-84) (-45,-84) (-60,-98) (-45,-98) (26,-100) (40,-98) (84,-84) (98,-84) (112,-84) (84,-98) (98,-98).
- **Maisons de bord** : (-95,-75) (-75,-70) (-60,-30) (-80,-30) (-60,-15) (-52,-47) (40,-40) (40,-98) (95,-45) (110,-45) (125,-60) (125,-76).
- **Allées 4 m (gris clair, plat)** : E-O z=-61 de x=-110 à 88 ; N-S x=8 de z=-95 à -59 (spawn → allée) ; x=-28 de z=-62 à -24 ; x=62 de z=-62 à -28.
- **Aire de chaussage** (bas de piste) : rect x -30 à 25, z -32 à -18 ; abri (-30 ; -14) 6 × 5 ; panneau de piste (12 ; -14) 6 × 5 ; 3 bancs 5 × 1,2 à (-18 ; -26) (-8 ; -26) (2 ; -26).
- **Coin détente** : bloc 10 × 2 à (73 ; -62) ; brasero (80 ; -55) rayon 1,8.
- **Repères** : lampadaires = poteaux de 4 m, rayon 0,3 m, tous les ~25 m sur les allées (ex. (0,-62) (16,-62) (34,-62) (-60,-62) (80,-62) (-24,-34) (0,-34) (24,-34)). Barrières = fil de 1 m de haut (non nécessaire à la 1re maquette). Lisière de sapins : ignorer.

## Ce qu'on veut juger (en jouant à la manette)
1. Du spawn, voit-on le guichet et un but clair ? 2. Marche du spawn au guichet, à la location, au bas de piste : trop long / trop court ? 3. La place fait-elle vide ? Quels trous (noter l'endroit en x ; z) ?

## Hors périmètre
Pas d'économie, pas de gare déplacée (la gare reste à sa place), pas de relief modifié.

## Décision de Mathis (17/12, après test en Play de la maquette grise)
- Plan de la place du départ **figé** : « c'est pile ce que je voulais ». Rien n'est encore soigné ni codé en vrai.
- À soigner ensuite, zone par zone : allées (faites vite dans la maquette), arbres, petits tas de neige, contours autour des bâtiments ; réutiliser l'existant d'abord, puis quelques modèles 3D ou objets Roblox si besoin.
- Terrains en attente (pas d'hologramme) : parcelle déneigée, piquets, panneau bois « À vendre » avec le prix ; 2-3 choix à la fois, un seul « conseillé » ; ouverts au fil des paliers.
- Rythme : peu de clients au début, Léa bien plus tard que 4 min, arbre de compétences bien plus tard.
- Garder les bonnes idées du début ; le tri « sur le PC / sur place » et les achats à retirer se feront avec Mathis (économie à recaler).
- **Point ouvert** : le bas du village (derrière la gare) n'ira peut-être pas forcément en mise à jour ; à rediscuter plus tard.
- Méthode : Claude propose, Mathis garde ou retire ; palier par palier.
