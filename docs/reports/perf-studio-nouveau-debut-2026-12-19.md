# Perfs dans Studio, nouveau début et village complet (19/12/2026, nuit)

Statut : **exécuté localement** dans Studio (place MET_Sandbox). Ce n'est pas une mesure PS5 ni téléphone.

## Conditions
- Code : commit `19060c75`, nouveau début allumé, profil d'essai neuf (`_DEV`, trial 191). Pause de Léa, scénarios de coffres et Fête éteints.
- Play simple : serveur et joueur dans le même Studio, donc la mémoire compte Studio entier.
- Fenêtre de Studio en arrière-plan : images bridées vers 24 par seconde. **Le temps d'image n'est pas exploitable.**

## Résultats

| | Arrivée | Boucle chargée (6 clients, 3 pistes, Léa) | Village complet, vue de la place | Village complet, vue d'ensemble |
|---|---|---|---|---|
| Image moy. / p95 / pire (ms, bridée) | 43,8 / 42,5 / 506 | 42,6 / 43,5 / 47,6 | 43,1 / 45,2 / 50,7 | 43,7 / 44,5 / 46,5 |
| Heartbeat (ms) | 0,59 | 0,83 | 0,97 | 0,96 |
| Carte graphique, ce PC (ms) | 1,8 | 1,5 | 1,4 | 2,1 |
| Appels de dessin scène / ombres | 266 / 531 | 514 / 584 | 489 / 600 | 1 053 / 830 |
| Triangles scène / ombres | 232 k / 243 k | 389 k / 288 k | 373 k / 290 k | 955 k / 411 k |
| Pièces / en mouvement | 13 276 / 67 | 14 211 / 104 | 16 212 / 86 | 16 214 / 84 |
| InstanceCount | 98 206 | 100 603 | 103 925 | 103 928 |
| Workspace du joueur (descendants) | 9 659 | 11 962 | 15 230 | non relevé |
| Mémoire totale (Mo) | 3 962 | 4 061 | 4 096 | non relevée |

- Objets de la station côté serveur (vallée 1) : **984** pendant la boucle ; **4 101** avec le village complet, dont 3 117 pour le village. Budget : 2 000.
- MicroProfiler, boucle chargée, par image : Heartbeat ≈ 3,7 ms, scripts principaux ≈ 2 ms, tri des objets visibles ≈ 4 à 8 ms, simulation ≈ 1,9 ms. Durées emboîtées et en partie parallèles : ne pas les additionner.

## Ce que ça dit
1. Le nouveau début tient dans le budget d'objets (984 sur 2 000).
2. Le village complet est à deux fois le budget (4 101). Le 17/12, la fin de partie de l'ancien début était à 4 690. À traiter avec la refonte de la vallée.
3. Un seul gros à-coup (506 ms), juste après l'arrivée, vu une fois. Cause non cherchée.
4. Pièces en mouvement : 84 à 104 (skieurs compris), contre 544 le 17/12 dans une autre scène : comparaison indicative seulement.

## Reste à mesurer
Temps d'image réel sur PS5 et téléphone, ou Studio au premier plan.
