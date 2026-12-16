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
