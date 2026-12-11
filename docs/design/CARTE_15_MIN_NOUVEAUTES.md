# Carte des nouveautés des 15 premières minutes (2026-12-11)

Studio Director, à la demande du créateur. **Rien n'est appliqué** : cette carte attend son accord.

- **Source** : `docs/design/DEROULE_15_MIN_2026-12-10.md` (temps estimés par le modèle, code du 10/12).
- **Décisions du jour prises en compte** : DEC-153 à DEC-155. Le coffre Légendaire de Marcel arrive vers 10 min. Le cadeau ×2 avec le lagopède s'ouvre à la première attente d'argent de plus de 20 s. La boutique vient après le cadeau, et les boutons apparaissent au fur et à mesure.
- **Ce qu'on compte comme nouveauté** : un système, un menu, un bouton, un personnage ou un objet que le joueur découvre pour la première fois. Un achat d'un type déjà connu ne compte pas.
- **Les temps ne sont pas mesurés en jeu**. Il faudra les vérifier au prochain Play et au test PS5 du 18/12.

## Carte actuelle (avec les décisions du jour)

| Moment | Nouveautés | Nb | Charge |
|---|---|---|---|
| 0:00 → 1:00 | Marcel ; plaque et projecteur ; la piste se réveille ; le téléski repart ; clé de Steve et 3 secrets ; 1er client et « Encaisser » ; la location sort de la neige ; mission 1.1 et trouvaille | 8 | **Trop chargé** |
| 1:00 → 2:00 | Panneau d'accueil (plaques « Venir ») ; plaque « Embaucher Léa » ; arrivée de Léa | 3 | Chargé |
| 2:00 → 3:00 | « Améliorer » le guichet | 1 | Normal |
| 3:00 → 4:00 | Carte de quête ; affichage du niveau | 2 | Normal |
| 4:00 → 5:00 | Plaques du téléski ; 1re étoile et prime | 1-2 | Normal |
| 5:00 → 6:12 | Seulement des plaques déjà connues | 0 | Calme |
| 6:12 → 7:58 | Grande réparation : pylône, câble, gare | 1 | Normal |
| 7:58 → 9:15 | « Maintiens pour réparer » (R2) ; cinématique « L'héritage » (44 s) ; carrousel de 4 cartes | 3 (+4 cartes) | **Trop chargé** |
| 9:15 → 10:00 | Patience des clients (60 s) ; buvette et 6 achats à la suite ; secret du comptoir ; plaques d'après la réparation | 4 | **Trop chargé** |
| 10:00 → 11:13 | **Coffre Légendaire de Marcel** (arène, révélation) ; bouton Collection ; 10 petits décors à la suite | 3 | **Trop chargé** |
| 11:13 → 13:10 | Location niv. 2, garage, terminal, dameuse | 2 | Normal |
| 13:20 | Carnet de Steve ; « Choisis ton plan » ; menu **Construire** ; plaques d'apparence | 3-4 | Chargé |
| ~13:30 | **Cadeau ×2 + lagopède** (1re attente de 20 s, devant le télésiège) ; bouton Boutique | 3 | **Trop chargé** (collé au carnet) |
| 13:45 → 15:00 | Épargne pour le télésiège | 0 | Calme |

**Les 4 endroits où ça s'empile** : la 1re minute, la fin de la réparation (cinématique, carrousel, buvette, patience, coffre de Marcel), le coffre de Marcel au milieu des 10 décors, et le carnet suivi aussitôt du cadeau.

## Comment espacer, sans ralentir l'argent

Règle générale proposée : une **file des nouveautés**.
- Au plus **une nouveauté toutes les 60 s environ**.
- Après un **grand moment** (cinématique, coffre, carnet), **60 à 90 s de calme** : la station tourne et le joueur encaisse.
- **Aucun menu nouveau** pendant qu'un autre est ouvert ou vient d'apparaître : il attend son tour.
- Les **achats déjà connus** ne passent pas par la file : l'argent et le rythme d'action ne changent pas.

Changements proposés, un par point chaud :
1. **1re minute** : la clé de Steve et les 3 secrets passent après 3:00. Ils restent sur le chemin, mais ne sont signalés qu'une fois la quête affichée. Il reste : piste, téléski, 1er client, location.
2. **Carrousel de 4 cartes** : supprimé, comme le prévoyait déjà DEC-108. Chaque conseil s'affiche une seule fois, au moment où il sert : « L1 : vitesse ×2 » s'affiche la 1re fois que le joueur doit aller loin.
3. **Patience des clients** : démarre vers 11:30 au lieu de 9:15. On évite ainsi la pression juste après la cinématique, et le temps calme de 9:15 à 9:50 n'a que la buvette.
4. **Coffre de Marcel** : il arrive après la rafale de la buvette, vers 10:30, et la file des décors **s'arrête 60 s** autour de la révélation. Le bouton Collection s'allume quand le coffre se ferme.
5. **Carnet puis cadeau** : la règle « 1re attente de 20 s » est complétée par « pas moins de 60 s après un nouveau menu ». Le cadeau tombe alors vers 14:15, pendant l'épargne pour le télésiège. Le bouton Boutique apparaît à la fermeture du cadeau, avec une seule lueur et sans fenêtre qui s'ouvre.

Résultat attendu : les 4 points chauds deviennent « Normal ». L'argent gagné à 15 min ne change pas, car aucun prix ni revenu ne bouge. À vérifier par la simulation des 15 min et en Play.

## Propriétaires si le créateur valide
- **ui-ux** : la file des nouveautés, les conseils au bon moment, l'ordre d'apparition des boutons (`docs/ui/`, `src/client/UI/`).
- **Lead** : le report de la patience et des secrets, le moment du coffre de Marcel, la condition du cadeau (`EarlyMoments`, contrôleurs).
- **Économie** : vérifier que l'argent à 15 min est inchangé (simulateur des 15 min).
