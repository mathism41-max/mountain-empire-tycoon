# Scénario image par image : le moment Fête ×2

Date : 2026-12-18 (nuit) · Statut : **généré**, tranché avec Mathis (§7), puis codé et vu en jeu (Studio) le même soir, éteint (`Features.PartyMoment`) jusqu'à son avis. Pas faits : guirlandes (nouvelle vallée), musique et sons.
Base : DEC-187 point 1 (« la Fête doit se sentir : effets, sons, animations »), DEC-192 point 24 (une piste par moment, jamais un son sans image), DEC-191 (économie gelée).

## 1. Ce qui se passe aujourd'hui (lu dans le code)

| Moment | Ce que le joueur voit | Ce qu'il entend |
|---|---|---|
| Lancement | le message « Fête ! Les skieurs dépensent ×2 », un bord doré sur la plaque d'argent, « Fête ×2 · 4:32 » à côté des €/s | un souffle de la bibliothèque Roblox |
| Pendant 3 ou 5 min | le temps qui descend, c'est tout | rien |
| Fin | le message « Fête terminée » | une note de la bibliothèque Roblox |

**Dans la station, rien ne change** : ni lumière, ni skieurs, ni décor. Pour le joueur, la Fête est un chiffre.
**Défaut trouvé** : le petit « pop » du lancement est demandé sur l'ancien bouton Fête du HUD, caché depuis le 10/12. Il ne peut donc pas se voir (lu dans le code, pas vérifié en jeu).

## 2. L'idée en une phrase

**Toute la station passe en mode fête** : les lumières s'allument en vague, les skieurs sautent de joie, et chaque paiement montre son ×2.

Trois temps : un lancement court et fort, une ambiance légère qui ne gêne pas, une fin qui dit combien la Fête a rapporté.

## 3. Le lancement, image par image (5 s)

Le joueur garde son personnage. La caméra ne bouge pas (recommandé, question 1). 0 s = la Fête est confirmée par le serveur et le menu est fermé.

| Temps | Image | Son (une seule piste de 5 s) | Manette |
|---|---|---|---|
| 0,0 à 0,6 s | La lumière du jeu baisse un peu, comme avant un spectacle. Le bord de la plaque d'argent s'éteint. | un souffle doux qui monte | rien |
| 0,6 à 0,8 s | **Temps d'arrêt** : tout reste sombre. | silence | rien |
| 0,8 s | **Boum** : les lumières autour du joueur s'allument d'un coup, ton chaud. « FÊTE ×2 » arrive en grand au milieu et rebondit une fois. | un gros impact rond, avec de la basse | un coup fort, 0,15 s |
| 0,8 à 2,3 s | **La vague** : les guirlandes s'allument de l'arche jusqu'au téléski, l'une après l'autre. | des pops qui montent, un par groupe de guirlandes visible | petits coups qui suivent la vague |
| 1,2 à 2,5 s | Les skieurs visibles lèvent les bras et sautent, pas tous en même temps. | une petite clameur joyeuse, sans paroles | rien |
| 2,0 à 3,5 s | Deux jets de confettis partent des piliers de l'arche et retombent. | deux « pouf » dans la même piste | rien |
| 2,5 à 3,2 s | « FÊTE ×2 » rétrécit et glisse jusqu'à la plaque d'argent, où il devient le badge « Fête ×2 · 5:00 ». | un petit pop à l'arrivée | un petit coup |
| 3,2 à 5,0 s | La lumière se stabilise. Le bord doré de la plaque reste allumé. | la fin de la piste s'éteint toute seule | rien |

Pourquoi ce rythme : c'est celui des coffres, que Mathis note 10/10 (montée, silence, un seul impact, étincelles).

**Versions courtes**
- **2e Fête de la session et suivantes** : 2 s (l'impact, la vague rapide, le badge). Sinon le joueur se lasse.
- **Fête ajoutée pendant une Fête** : le badge rebondit et le temps monte (« +3:00 »). Rien d'autre.
- **Reconnexion pendant une Fête** : l'ambiance est déjà là, aucun lancement rejoué.

## 4. Pendant la Fête (3 à 5 min)

| Élément | Ce qu'on voit | Limite |
|---|---|---|
| Lumière | guirlandes allumées, ton un peu plus chaud | aucun clignotement |
| Paiements | un petit « ×2 » doré à côté de la somme, avec le bop déjà validé | aucun son de plus |
| Skieurs | de temps en temps, un skieur qui vient de payer saute de joie | 1 sur 5 environ |
| Arche | quelques confettis toutes les 20 s environ | seulement si le joueur est à moins de 60 m |
| Badge | le temps, et « + ce que la Fête a rapporté » qui monte | voir question 3 |
| Musique | rien de nouveau par défaut | voir question 2 |

Le joueur continue à tamponner, acheter et marcher normalement.

## 5. La fin

| Temps | Image | Son |
|---|---|---|
| 10 dernières secondes | le temps passe en rouge (déjà le cas pour les autres bonus) et bat une fois par seconde | un petit pop par battement |
| 0 s | les guirlandes s'éteignent dans l'autre sens, du téléski vers l'arche (1,2 s) | des pops qui descendent |
| 0,5 à 3,5 s | une ligne près de la plaque d'argent : **« La Fête t'a rapporté 12 400 € »** (nombre d'exemple) | une petite caisse douce, la même famille que le paiement |
| ensuite | retour à la lumière normale | rien |

Finir sur une bonne nouvelle est plus agréable que « Fête terminée ». **Cette somme doit être la vraie**, calculée par le serveur : la différence entre ce qui a été gagné et ce qui l'aurait été sans la Fête.

## 6. Règles pour le code, le jour où c'est validé

1. **Rien ne change dans l'argent** : même ×2, mêmes durées (180 s, ou 300 s au 1er cadeau), mêmes limites (DEC-191).
2. **Attendre son tour** : pas de lancement pendant une cinématique, un coffre, l'écran du PC ou un menu. La Fête compte déjà ; l'image attend la fermeture. Au-delà de 20 s d'attente : version de 2 s.
3. **Confort** : « Réduire les flashs » remplace l'impact lumineux par un fondu de 0,6 s ; « Réduire les mouvements » retire le rebond et les sauts de caméra éventuels. Jamais plus de 3 changements de lumière par seconde.
4. **PS5 et téléphone** : 150 particules vivantes au plus, 60 par jet (même budget que les coffres) ; guirlandes en matière lumineuse, 4 vraies lumières au plus ; aucun skieur ajouté.
5. **Chez soi seulement** : les effets restent dans la vallée du joueur qui a lancé la Fête.
6. **Sons** : 3 pistes à créer (lancement 5 s, lancement 2 s, fin 2 s), écoutées sur vidéo avant tout envoi. Elles remplacent les deux sons de bibliothèque.
7. **Décor** : les guirlandes doivent suivre les bâtiments. Comme la vallée va être refaite, commencer par l'arche, la plaque d'argent, les confettis et les skieurs ; la vague complète se pose avec la nouvelle vallée.

**Ordre proposé** : a) la piste de lancement et le titre « FÊTE ×2 », b) les skieurs et les confettis, c) la fin avec la vraie somme, d) la vague complète après la refonte.

**Pour dire « c'est bon »** : un testeur qui n'a rien lu dit tout seul « il y a une fête, je gagne plus » ; aucun ralentissement sur PS5 ; l'argent gagné est identique avant et après le changement.

## Réponses de Mathis (2026-12-18, 19 h 38)

- **Caméra : A.** Elle reste avec le joueur.
- **Musique : B.** Une version plus joyeuse du piano 6 pendant la Fête. Rien n'est créé : à lui faire écouter avant tout envoi.
- **Somme gagnée : A.** Seulement à la fin.

Les questions ci-dessous sont gardées pour mémoire. Statut : décidé, codé, éteint.

## 7. Questions pour Mathis

1. **La caméra.** A : elle reste avec le joueur (**recommandé** : il ne perd pas la main, et la Fête revient souvent). B : la toute première Fête montre la station d'en haut pendant 3 s, les suivantes non.
2. **La musique.** A : pas de nouvelle musique (**recommandé pour commencer**). B : une version plus joyeuse du piano 6 pendant la Fête, à te faire écouter avant.
3. **La somme gagnée.** A : seulement à la fin (**recommandé**, écran plus léger). B : elle monte en direct dans le badge.
