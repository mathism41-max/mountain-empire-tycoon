# Coffre unique (DEC-188) : vidéo de référence et proposition chiffrée

16/12, **proposition, rien n'est codé**. À valider par Mathis, une question à la fois.

## 1. Vidéo de référence revue
Source : `assets/references/coffre-video-2026-12-11/reference.mp4` (18 s, dont ~13 s de jeu filmé sur un écran ;
seule vidéo d'ouverture trouvée dans le projet, plus 11 images `assets/references/coffres-arene-2026-12-10/`).

Déroulé observé :
1. **Coupure au noir avec un trait rouge** et un titre (~1 s) : on quitte le jeu, on entre « ailleurs ».
2. **Coffre seul au centre d'une arène sombre**, sur un socle hexagonal éclairé par en dessous, des braises qui volent,
   un anneau de lampes autour. Le coffre **monte et grossit** (~1,5 s).
3. **Flash blanc plein écran** à l'ouverture (~0,3 s).
4. **Tous les objets possibles apparaissent autour, chacun sur son socle**, avec sa couleur de rareté : le joueur voit
   ce qu'il aurait pu gagner (~3 s). La lumière du sol passe par plusieurs couleurs.
5. **Les objets s'éteignent un à un**, il n'en reste qu'un : la caméra plonge dessus (~1,5 s).
6. **Changement d'ambiance** : la lumière orange devient bleue (couleur de la rareté gagnée), une bulle de lumière
   éclate autour de l'objet, puis **fiche au pied du socle** : rareté, nom, chance, boutons (~3 s).

Ce qui marche et qu'on garde :
- **Un seul objet en 3D, gros, au centre** à la fin ; l'écran parle de lui seul.
- **La couleur de toute la scène change selon la rareté** (pas juste un badge) : c'est notre « montée ».
- **Montrer les objets possibles avant le tirage** : on sait ce qu'on a raté, on a envie de relancer.
- **Lumière par en dessous + noir autour** : lisible, et peu coûteux sur mobile.
- Rythme : chaque phase dure 1 à 3 s, rien ne traîne.

Ce qu'on ne prend pas :
- La bulle de lumière qui grossit (proche de nos anciennes lueurs jugées laides).
- La fiche avec beaucoup de petit texte : chez nous, nom + rareté + « 1 sur X » qui monte, en gros.
- Aucun élément copié (règle : aucun contenu d'un autre jeu) ; on reprend des idées de mise en scène seulement.

## 1 bis. Les 5 vidéos envoyées le 16/12 (6e annoncée)
Rangées dans `assets/references/coffres-videos-2026-12-16/` (v1 à v5, 18 à 46 s chacune). Idées de mise en scène
seulement, rien à copier.

| Vidéo | Ce qu'on y voit | Ce qu'on garde |
|---|---|---|
| v1 « Eclipse » (œuf) | Barre de tirage normale, puis **coupure : le ciel du jeu change** (lune rouge qui monte), tout devient rouge, arène qui sort du sol, l'œuf se fissure, nom + « 1 sur 1 000 000 » | Le **monde change de couleur** avant le gros tirage ; on reste dans le jeu, puis on bascule |
| v2 « Horloge » (cartes) | Défilement de cartes avec **les chances affichées en haut** ; puis horloge géante, aiguilles qui tournent, **mot qui s'écrit lettre par lettre**, explosion de rayons, personnage, fiche | Chances visibles pendant le tirage (règle Roblox) ; **suspense par un objet qui tourne et ralentit** |
| v3 « Œufs » (salle sombre) | Un seul œuf au centre, **la lumière change à chaque palier** : bleu Rare, violet Épique, or Légendaire, puis la salle sombre **devient une église lumineuse** pour la plus haute rareté, nom en grand | **Exactement notre « montée »** : même scène, couleurs par paliers ; changement de décor seulement au sommet |
| v4 « Porte » | Course, on choisit une porte, **compteur « 1 sur N » qui grimpe** (1, 3, 6, 13, 36, 53) avec un cercle magique qui s'agrandit, puis objet + fiche | **Le compteur qui grimpe et change de couleur** ; le choix d'une porte (notre Divin) |
| v5 « Arbre » (secret) | Silhouette noire qui grandit avec « 1 sur 1,5 M… 950 M », puis **fausse erreur « ne répond pas »**, écran noir, monde en glitch, « SECRET 1 sur 50 milliards » | **Le faux bug** (chez nous : coffres gratuits seulement) ; la silhouette noire avant de révéler l'objet |

Ce qui revient dans toutes : **une seule couleur domine l'écran à chaque palier**, **le chiffre de chance est
énorme et lisible**, **l'objet final est seul, en 3D, nom en très gros**, et les tirages courts restent courts.
Ce qu'on évite : écrans trop chargés de texte (v2), lumière blanche qui sature tout (v3 fin).

## 2. Proposition chiffrée (avis du studio)
Raretés : Commun, Rare, Épique, Légendaire, Mythique, Divin (Limited : à part, inchangé).

**Chances, coffre gratuit ou en euros**, du palier 0 au palier 10 (11 paliers), qui montent un peu à chaque palier :

| Rareté | Palier 0 | Palier 5 | Palier 10 | Par palier |
|---|---|---|---|---|
| Commun | 70 % | 57,5 % | 45 % | −2,5 pts |
| Rare | 20 % | 24 % | 28 % | +0,8 pt |
| Épique | 7 % | 11,5 % | 16 % | +0,9 pt |
| Légendaire | 2,4 % | 5 % | 7,5 % | +0,5 pt |
| Mythique | 0,5 % | 1,6 % | 2,8 % | +0,23 pt |
| Divin | 0,1 % | 0,4 % | 0,7 % | +0,06 pt |

**Coffre Robux** : mêmes chances que le palier, mais **Légendaire, Mythique et Divin ×2** (le Commun baisse
d'autant). Exemple palier 0 : Légendaire 4,8 %, Mythique 1 %, Divin 0,2 %, Commun 67 %. Une seule règle, facile à
afficher.

**Prix en euros** : **2 minutes de recette** du palier où est le joueur (même principe qu'aujourd'hui, ancré sur
`EconomyRenown`). Il monte donc avec la partie, sans jamais devenir hors de portée.

**Prix Robux** (produit à créer avec l'accord de Mathis) : 49 R$ l'unité. Lot à discuter plus tard.

**Garantie** : **un seul compteur**, Légendaire garanti au **30e** coffre sans Légendaire (gratuit, euros et Robux
comptent tous). Au palier 0, environ la moitié des joueurs l'atteignent avant d'en tirer un par chance.

## 3. Questions à trancher avec Mathis (une à la fois)
1. Vidéos : y en a-t-il d'autres que celle du 11/12 ?
2. Les chances ci-dessus : d'accord ?
3. L'écart Robux (×2 sur Légendaire et plus) : d'accord ?
4. Prix : 2 min de recette et 49 R$ ?
5. Garantie au 30e : d'accord ?

Après accord : vérification au simulateur (`tools/validation/economy_chest_launch_sim.py` à reprendre), puis code.

## 4. Comparaison avec d'autres jeux Roblox (recherche du 16/12, chiffres de guides et wikis, pas officiels)
| Jeu | Chance « Légendaire » ou équivalent | Plus haut | Garantie |
|---|---|---|---|
| Adopt Me (œuf normal) | 3 % (1,5 % œuf fissuré ou royal) | — | Royal : Uncommon minimum |
| Bee Swarm (gelée royale) | ~3 % | Mythique 1 sur 25 000 | aucune |
| Pet Simulator 99 (œuf Robux) | Huge 0,7 à 1,25 % | Titanic 0,05 % | aucune |
| Anime Defenders (invocations) | Mythique ~0,25 % | Secret | Légendaire au 50e, Mythique au 400e |
| **Nous (palier 0)** | **2,4 %** | **Divin 0,1 %** | **Légendaire au 30e** |

Verdict : **dans la norme**, plutôt généreux par la garantie. Ces jeux font ouvrir des centaines d'œufs (ouverture
automatique, par 3), d'où leurs raretés extrêmes ; chez nous on ouvre bien moins de coffres, donc il ne faut pas
descendre plus bas. Proposition gardée telle quelle.
Sources : allthings.how (Adopt Me), bee-swarm-simulator.fandom.com (Royal Jelly), twinfinite / sportskeeda (PS99),
gamezebo (Anime Defenders pity).

## 5. Décisions du 16/12 après-midi (Mathis)
- Chances par palier **validées** telles quelles (§2), garantie Légendaire au **30e**.
- Prix en euros **provisoire ~1 min 30 de recette**, dans un réglage facile à retoucher ; réglage final et contenu
  (plus de 40 objets) à la refonte de la vallée.

## 6. Coffre en Robux : règles et classification (recherche du 16/12)
- **Roblox** : tout objet au hasard payé en Robux, **ou avec une monnaie achetable en Robux**, est un « paid random
  item » ; les **boosts de chance** vendus en Robux aussi. Obligations : chances affichées, blocage par
  `PolicyService` (`ArePaidRandomItemsRestricted`, ex. moins de 18 ans au Brésil), déclaration au questionnaire de
  maturité (non exigée si PolicyService bloque bien). Le code bloque déjà l'achat en € des joueurs concernés.
- **PEGI (juin 2026)** : les jeux avec objets au hasard payants sont classés **16 minimum**. PEGI classe les jeux
  soumis (Roblox lui-même), pas chaque expérience Roblox ; mais c'est le signal du marché européen pour un public
  10-16 ans.
- **Contradiction** : DEC-097 point 14 (« les coffres ne sont jamais vendus en Robux », repris dans DEC-101) contre
  DEC-188 §6 (coffre Robux accepté en principe). À trancher par Mathis.
- **Alternatives sans hasard payant** : objets choisis vendus en Robux (vitrine : on sait ce qu'on achète),
  passes et confort (déjà prévus, DEC-101), coffres seulement gagnés ou achetés en euros du jeu.
- **Avis du studio** : pas de coffre en Robux (on reste sur DEC-097) ; vitrine Robux d'objets connus à la place.
Sources : create.roblox.com/docs/production/monetization/paid-random-items ;
create.roblox.com/docs/production/promotion/content-maturity ; osborneclarke.com (PEGI loot boxes 16+) ;
videogameschronicle.com (PEGI 16, juin 2026).
