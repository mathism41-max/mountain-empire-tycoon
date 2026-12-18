# Étude : et si Marcel était le grand-père ?

Date : 2026-12-18 · Statut : **généré**, document seulement. **Confirmé par Mathis le 18/12 (DEC-193)**, textes du jeu pas encore changés. Idée de Mathis : « Marcel, ça soit lui notre grand-père, non ? Et on oublie Steve. C'est plus simple et plus compréhensible pour le joueur. »

## 1. Le problème

L'ouverture dit « La station de Marcel… autrefois pleine de vie ». Ensuite, la clé, le carnet, l'arbre et les missions parlent de la station de Steve, le grand-père. Le joueur rencontre deux vieux messieurs pour une seule station, et n'en voit qu'un.

## 2. Avis : oui, c'est mieux

- Un seul nom à retenir, et c'est celui du personnage que le joueur voit.
- « À toi de la faire revivre » devient plus fort : c'est ton grand-père qui te le dit.
- Le grand secret tient toujours. Aujourd'hui, Marcel allume la Lueur bleue depuis trente ans parce qu'il l'a promis à Steve. Demain, ton grand-père l'allume depuis trente ans **pour toi**.

## 3. Ce que ça casse dans l'histoire

| Aujourd'hui | Avec Marcel grand-père | À faire |
|---|---|---|
| Steve a fermé la station, on ne le voit jamais au présent | Marcel l'a fermée et il est sur le banc | Trouver pourquoi il ne raconte pas tout de suite : « Un jour, tu sauras pourquoi » |
| Marcel a **promis à Steve** de garder le secret | Il ne peut pas se le promettre à lui-même | Il se tait pour protéger la grotte (chapitres 8 et 9) |
| Lettre, journal et enveloppes laissés par un absent | Marcel est là, il pourrait parler | Piste : il les a cachés lui-même, comme un jeu de piste pour son petit-enfant |
| L'inspecteur, Lina et Victor parlent de Steve au passé | Marcel est vivant | Réécrire leurs phrases ; l'ami de Steve devient celui de Marcel |
| Les empreintes géantes sont les raquettes de Steve | Celles de Marcel | Il dit « je n'ai jamais vu que des traces » : la phrase devient drôle après coup |
| Les skis de Steve, offerts par Marcel | Marcel offre ses propres skis | Simple |

## 4. Où le jeu parle de Steve (comptage automatique du code, textes du jeu et noms internes mélangés)

| Zone | Textes contenant « Steve » |
|---|---|
| Textes du jeu (`Strings.luau`, français et anglais) | 184 |
| Objets « héritage de Steve » (`SteveLegacy.luau`) | 41 |
| Plaques et progression (`EconomyProgression.luau`) | 11 |
| Ancienne cinématique (`HeritageScene.luau`) | 10 |
| Plans de station (10 fichiers) | 10 |
| Autres fichiers (compagnons, cadeaux, boutique, kit de départ…) | 39 |
| **Total** | **295** |

- « Grand-père » ou « grandfather » : 12 textes, dans `Strings.luau`.
- Documents qui citent Steve : environ 90, dont la bible narrative et les chapitres 1 à 7.
- À vérifier à part : le personnage 3D de Steve, les images et les objets où son nom serait dessiné. Ce comptage ne les voit pas.
- À ne pas renommer : les identifiants internes et les clés de sauvegarde, comme lors du passage d'Émile à Steve (DEC-112).

**Un remplacement automatique ne marche pas.** « Marcel : Une photo de Steve » deviendrait « Marcel : Une photo de Marcel ». Chaque phrase où Marcel parle de Steve doit être réécrite.

## 5. Ordre proposé, seulement après son oui

1. **Le début** (ouverture, réparation, clé, carnet, arbre) : c'est ce que voit un nouveau joueur.
2. **La bible narrative et les chapitres** : réécrire les secrets des chapitres 8 et 9.
3. **Les missions et les objets**, avec la refonte de la vallée, pour ne relire les textes qu'une fois.

Entre 1 et 3, des textes plus loin dans le jeu parleraient encore de Steve : ne pas publier cet entre-deux, ou faire 1 et 3 ensemble.
