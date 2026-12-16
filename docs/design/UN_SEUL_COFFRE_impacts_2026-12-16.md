# « Un seul coffre » (DEC-188) : ce que ça touche ailleurs

Relevé du 16/12, **rien n'est changé**. À traiter au chantier des coffres, après validation des croquis.

## Aujourd'hui
4 genres de coffres (`Types/Chest.ChestKind` : Pine, Alpine, Summit, Glow), plus le coffre de glace (cadeau, clé de glace).
Achetés en **euros du jeu** (pas de Robux pour l'instant), chances, garantie et mise en vente propres à chaque genre.

## Ce qui dépend du genre de coffre
1. **Prix et chances** : `Config/EconomyShop.Chests` (4 coffres : prix, chances par rareté, garanties, mise en vente au N-ième client) ; prix ancrés sur la recette dans `Config/EconomyRenown` (`Chests = { Pine = 0.83, Alpine = 2.5, Summit = 7.4, Glow = 20 }` minutes de recette).
2. **Garantie (pitié)** : 7 compteurs sauvegardés par genre (`chestPity`, champ v16). Un seul coffre : 1 ou 2 compteurs ; il faut une reprise des sauvegardes.
3. **Réserve de coffres gagnés** : `collection.chests` (Pine) et `chestStock` (Alpine, Summit, Glow). À fusionner en une seule réserve, sans perdre les coffres des testeurs (reprise des sauvegardes, avec relecture QA).
4. **Objets secrets** : `EconomyShop.Surprises.SecretOneIn` par genre.
5. **Cadeaux du jour** : `EconomyShop.DailyChests` (Pine, Glow) et `Config/EconomyProgression.Daily` (`chests = { "Pine", "Alpine" }`…). Coffre de bienvenue de Marcel et cadeaux 2 et 3 : coffre de glace Épique+ (`EarlyMoments`, `EconomyShop.FirstGiftIce`, clé de glace au cadeau 14).
6. **Quêtes** : la récompense porte un genre de coffre (`QuestRules`, `Types/Quest` ; 3e quête du jour = coffre plus rare).
7. **Récompenses du Guide et coop** : `Config/EconomyAlpha` (1 coffre par récompense, 1 coffre par jour de coopération).
8. **Expérience prévue** : `Config/Experiments.ChestDailyCap` (plafond d'achat par jour, non branché).
9. **Interface** : `UI/ChestPicker`, `UI/ChestStrips`, `UI/ChestOpening(+Rules)`, `UI/BootScreen`, `UI/LaunchUiDemo`, `UI/V1Ui`, `UI/DailyGiftRules`, `UI/Spotlight` ; scène `ChestArena/ArenaScene`, `Config/CinematicShots`, `Config/ChestArena*`.
10. **Réseau** : Remote `ChestOpenKind(kind)` (`Types/Network`), types publiés `ChestKind` (« ne jamais renommer ») : garder l'identifiant d'un genre (ex. "Pine") comme coffre unique plutôt que d'en créer un nouveau, pour ne rien casser.
11. **Tests** : specs des coffres (ChestRules, ChestOdds, ChestOpen, ChestBuy…) à reprendre.

## Décisions du 16/12 (DEC-188 §6) et ce qu'elles ajoutent
- **Euros du jeu ET Robux** : deux tableaux de chances (gratuit / euros, et Robux meilleur), affichés (règle 8). Produits Robux = `ProcessReceipt`, relecture sécurité (skill roblox-security-review), accord de Mathis pour chaque produit.
- **Prix en euros qui monte** : garder l'ancrage actuel en minutes de recette (`EconomyRenown`), sur un seul coffre.
- **Chances qui montent à chaque palier de la vallée** + annonce « Coffre amélioré ! » : nouveau calcul de chances par palier (simulateur `tools/validation/economy_chest_launch_sim.py` à reprendre), message et petit effet à l'ouverture du palier.
- **Garantie Légendaire après N ouvertures** : déjà prévue par la pitié actuelle (par genre) ; à ramener à un seul compteur.
- **« La montée »** (ex-escalier) : murs de la grotte qui changent de couleur, aucune marche (`ChestArena/ArenaScene`).

## Questions encore ouvertes
- **Argent dans les coffres** (« X minutes de tes €/s ») : proposé le 16/12 mais contraire à la décision de Mathis du 14/12 (« pas d'argent dans les coffres pour le moment ») et à D11. À trancher par Mathis.
- **N de la garantie** et force de la hausse par palier : à chiffrer (game-economy-designer).
