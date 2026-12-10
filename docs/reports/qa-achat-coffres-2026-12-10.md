# Relecture QA : achat de coffres (ChestBuy, DEC-123) et lot « Lead H » (2026-12-10)

Agent : qa-engineer. Périmètre : commits `b902aab`, `55ed3fc` (Lead) et `9ca9f7d` (ui-ux), fusionnés sur `prototype-d3`
(`b7c5c3d`, `c5ef44c`). Skills : relecture-code-ia, roblox-security-review, roblox-data, tycoon-economy-balancing.

## Verdict
**Prêt à allumer le 26/12 côté serveur, sous réserve des tests en Play ci-dessous.** Aucun bloquant, aucun majeur.
L'argent est sûr : PolicyService avant le prix et le débit, aucun prix venant du client, débit et coffre dans le même
pas sans yield, pas de double achat. Restent 9 mineurs : 3 trous de sécurité qui ne peuvent arriver qu'en théorie,
2 problèmes d'affichage visibles par le joueur, 1 effet de streaming à vérifier, 3 points de documentation.
`Features.Chests` reste `false` : rien n'est allumé par ce lot.

## Vérifications réellement faites
- Lecture complète : `ChestService.luau`, `ChestBuyRules.luau`, `EconomyService.luau`, `VipTitleController.luau` ;
  lecture des passages ChestBuy de `ChestController`, `ChestPicker`, `ChestLaunchRules`, `Strings` ; lecture des diffs de
  `QuestService`, `DailyGiftService`, `SnowmobileService`, `Config/Snowmobile`, `SnowmobileRules`, `RobuxShopRules`,
  `AlphaGateService`, `Types/*`, `TechnicalArchitecture.md`. Lecture de `ChestOpenRules.Batch`, `ChestRules.Apply`,
  `PolicyRules`, `RegionPolicyService.CheckPaidChest`, `Net` (seau de fréquence), `Signal.Fire` (`task.spawn`).
- `py -3 -I tools/validation/economy_chest_launch_sim.py` -> « TOUS LES CONTRÔLES PASSENT (20/20) », dont K1 (prix au
  palier 0 = 500 / 1 500 / 4 500 / 12 000 €) et K2 (`ShopMinutes.Chests` = 0,83 / 2,5 / 7,4 / 20, DEC-120).
- `py -3 -I tools/code/check_top_locals.py` -> ECHEC sur `src/client/UI/BootScreen.luau` (184 > 180), **hors de ce lot** ;
  aucun fichier du lot au-dessus de 180.
- StyLua `--check` : sans conclusion (fichiers en CRLF dans la copie de travail : chaque fichier « diffère »).
- RunAll (149 specs, 1742/0) et les achats en Play (`ChestBuy Pine` -> ok, 500 € ; `RegionRestricted` sans débit) :
  **résultats du Studio Director, pas refaits ici**. Je n'ai lancé ni Studio ni Play.

## Points contrôlés et conformes (preuve : le code cité)
1. **PolicyService avant le prix et le débit** : `ChestService.luau:372-386`. Le profil, le prix et le solde ne sont lus
   que si `CheckPaidChest` répond oui. Réponse inconnue = restreint (`PolicyRules.luau:43-51`, l'achat est refusé si la
   réponse manque). L'ordre des refus est testé (`ChestOpen.spec:239`).
2. **Arguments du client** : un seul argument, le genre, pris dans la liste fermée (`LiveRequests.luau:26-28`,
   revérifié dans `ChestBuyRules.luau:66`). Aucun prix ni nombre ne vient du client. Le prix vient de
   `ChestRules.PriceCents` au palier du profil (Config tant que la courbe B est éteinte ; contrôles K1 et K2 du simulateur).
3. **Débit et coffre en un seul pas** : le tirage se fait sur des copies (`ChestOpenRules.Batch` et `ChestRules.Apply`
   ne font que des `table.clone`). Le débit n'a lieu que si un coffre a été tiré, et le lot n'est rendu que si le débit a
   réussi (`ChestBuyRules.luau:99-107`). L'écriture suit sans yield (`ChestService.luau:425`). `TryDebit` ne s'interrompt
   jamais : `Signal.Fire` passe par `task.spawn`, et `RefreshRenown` est reporté par `task.defer`.
4. **Pas de double achat** : le gestionnaire est synchrone, donc deux événements ne s'entrelacent pas. S'y ajoutent
   1 s minimum entre deux achats (`ChestService.luau:755-762`, refus `Busy`) et le seau de fréquence (2, puis 1 toutes
   les 2 s). Côté client, une seule intention à la fois (`ChestController.luau:244-248`, `ChestPicker.luau:379`).
5. **Remboursement** : il passe par un payeur réservé, `IssuePurchaseRefundPayer("Chest")`, donné une seule fois
   (`assert`). Il retire aussi le montant de `totalSpent`. Le crédit `Refund` ne peut pas être refusé au plafond : le
   débit vient de faire baisser le solde.
6. **ChestState.prices / restricted** : calculés par le serveur, pour les genres en vente seulement
   (`ChestService.luau:188-219`). Ils servent uniquement à l'affichage ; le serveur revérifie tout à l'achat.
7. **m-1** : l'écrêtage ne s'applique qu'à la raison `"Pack"` (`EconomyRules.ClipsAtCap`). Cette raison n'est
   atteignable que par `IssuePackPayer`, donné une seule fois (`assert`) et appelé une seule fois dans tout `src/`
   (`RobuxShopService.luau:785`). `Credit` public la refuse (`PUBLIC_CREDIT_REASONS` = Customer, Refund, Debug).
   `Pack` ne compte ni dans les gains (`totalEarned`), ni dans les primes, ni dans la garde `earnRate`. **Aucune autre
   source d'argent ne passe par ce chemin.** Avec un profil courbe B, toutes les raisons étaient déjà écrêtées (MA1) :
   comportement inchangé.
8. **m-5** : pas de duplication. À la main, la réserve est vérifiée **avant** la prime (`QuestService`, `grant`) :
   refus `Full`, rien n'est versé, la quête est démarquée. En automatique, le coffre n'est pas donné, les éclats si.
   Une 2e tentative sans coffre est prévue si `GrantEarned` répond `Full`. Côté serveur, rien n'est perdu sans
   trace : journal, compteur `ChestLost`, `Notice.chestsLost`. Mais le client ne montre rien (voir m-B).
9. **m-2** : `AddReceipt` n'évince plus un reçu en attente d'écriture, et l'identifiant en cours reste protégé
   (`RobuxShopRules.luau:95-115`, `ProcessReceipt:170-176`).
10. **m-6** : `clipShards` est réservé à `OpenIce`. Les éclats en trop sont perdus et journalisés. Le filet de
    `DailyGiftService` (si `Cap` revenait, le cadeau est donné sans le coffre) n'est plus atteignable, mais il est sûr.
11. **m-7** : dans le chemin `LimitedOwned`, l'objet secret est bien possédé (`ChestRules.luau:474-479`).
12. **m-8** : `ChestOddsRequest` avec les coffres éteints répond `ActionResult` `Unavailable`, sans lire le profil
    (`ChestService.luau:785-788`).
13. **Titre VIP** : client seulement, aucune Remote. Il lit l'attribut `RobuxVip`, écrit par le serveur
    (`RobuxShopService.luau:261`). Un client qui modifie son attribut en local ne change que son propre écran. Aucun
    avantage de jeu. Connexions coupées au départ du joueur.
14. **Habillages de motoneige** : recoloration côté serveur des pièces existantes. Les noms de pièces correspondent à
    l'import (`import-vehicles-station-2026-12-09.md:32-38`). `SkinOf` exige que l'objet soit possédé. Les capacités sont
    visuelles. Aucune connexion ni instance créée en plus (`SurfaceAppearance` est détruite sur le clone). Avoir le pack
    débloque la motoneige plus tôt : c'est décidé par DEC-120, ce n'est pas un défaut.

## Bloquants
Aucun.

## Majeurs
Aucun.

## Mineurs
**m-A. Requête rejetée par le seau sans réponse : « Pas de réponse du serveur » pendant 10 s.**
`Types/Network.luau:739` (seau 2, puis 0,5/s) contre `ChestService.luau:96` (1 s entre achats). Quand `Net` rejette une
requête, il ne répond pas au client. Scénario : un joueur achète des coffres pin en série, un toutes les 1,1 s environ
(scène rapide). Au 4e achat, le seau est vide : la requête est jetée sans réponse et le bouton reste « Achat en cours… »
jusqu'à `ChestLaunchRules.PendingTimeout` (10 s, `ChestLaunchRules.luau:39`). Rien n'est débité, mais le message est
faux. Correctif proposé (Lead) : porter `MIN_BUY_GAP_SECONDS` à 2 s, au rythme du seau, pour que `Busy` réponde avant
que le seau rejette ; ou bien seau `capacity = 3, refillPerSecond = 1`.

**m-B. Refus `QuestCollect` « Full » et `chestsLost` jamais montrés au joueur.**
`QuestController.luau:202-206` relaie `Collected`, mais aucun module de l'interface n'écoute ce signal (grep sur `src/`).
`QuestController.luau:214-221` laisse tomber `chestsLost`. `Strings` n'a pas de texte « Ouvre tes coffres », alors que les
commentaires de `QuestService` et `Types/Quest` le promettent. Scénario : réserve de pins à 99, le joueur récupère une
quête à coffre : rien ne se passe à l'écran. Pas d'effet aujourd'hui (`Features.Quests = false`), mais c'est à faire
avant d'allumer les quêtes. Correctif proposé : ui-ux (texte et affichage du refus `Full` et du nombre perdu) et Lead
(relayer `chestsLost` dans `AutoCollected`).

**m-C. Débit qui lève une erreur après avoir débité : argent perdu sans coffre.** `ChestBuyRules.luau:103-106` :
`pcall(debit)` répond `Funds` même si l'erreur arrive **après** `data.cents = newBalance` (dans `publish` :
`SetAttribute`, `MarkDirty`). Le lot est abandonné et rien n'est remboursé. En théorie seulement, car ces appels ne lèvent
pas d'erreur aujourd'hui. Correctif proposé (Lead) : dans `ChestService.Buy`, relire `data.cents` avant et après. Si le
solde a baissé mais que `Purchase` a refusé, rembourser par `refundPayer` et journaliser.

**m-D. Écriture qui échoue en cours de route : objet donné et prix remboursé.** `ChestService.luau:425-433` : `write`
affecte les champs un par un. Une erreur au milieu laisse `owned` écrit, puis rembourse le prix. En théorie seulement
(affectations simples). Correctif proposé : préparer toutes les nouvelles tables avant le débit (c'est déjà le cas), puis
garder dans le `pcall` seulement ce qui peut échouer ; ou ne rembourser que si `collection.owned` n'a pas encore été
remplacé.

**m-E. Éclats au plafond : l'achat filtre les doublons.** `ChestBuyRules.luau:100-102` avec
`ChestRules.luau:466-469` : un joueur à `SchemaMaxShards` (1 000 000) voit refusés, sans débit, tous les tirages qui
donnent un doublon (refus `Cap`), sans que la pitié avance. Il ne paie donc que les objets neufs, ce qui fausse les
chances affichées. C'est presque inatteignable (200 000 doublons communs), et le même effet existait déjà pour les coffres
gagnés. Correctif proposé (game-economy-designer puis Lead) : pour l'achat, `clipShards = true` (comme le coffre de glace),
ou refuser l'achat d'emblée quand les éclats sont au plafond (`Check`), avant tout tirage.

**m-F. `ActionResult.cost` recalculé après l'achat.** `ChestService.luau:773` relit `PriceFor` au lieu du prix
réellement débité. Aujourd'hui c'est le même pas et le même palier, donc la même valeur. Correctif : faire renvoyer
`price` par `Buy` (ou le garder dans le lot) et l'afficher tel quel.

**m-G. Titre VIP perdu après le streaming d'un personnage (à vérifier en Play).** `VipTitleController.luau:153-162` :
le titre est créé sous `Head` à `CharacterAdded` ou quand l'attribut change. Si le personnage d'un autre joueur sort de la
zone de streaming puis y revient, il se peut que la tête soit une nouvelle instance, sans titre, et sans
`CharacterAdded` pour le recréer. Test TC-CB-09. Correctif si confirmé : écouter `character.ChildAdded` (nom `Head`).

**m-H. Procédure d'effacement (RTBF) incomplète** (`TechnicalArchitecture.md:1443-1449`) :
1. Il manque une étape 0 : vérifier que le joueur n'est connecté à aucun serveur, ou attendre l'expiration du verrou.
   Sinon, l'autosauvegarde d'un serveur vivant réécrit `player_<UserId>` après le `RemoveAsync`.
2. `MET_Serials` : préciser comment trouver les clés (`ListKeysAsync("serial_")`) et la forme de l'entrée (`c` et `q`
   indexés par `tostring(UserId)`, `SerialRules.luau:75`).
3. Ajouter une ligne : les événements `AnalyticsService` (TelemetryService) sont gérés par Roblox, rien à effacer de notre
   côté. Je n'ai trouvé aucun `UserId` d'un autre joueur dans `Types/PlayerData`.
Les classements utilisent bien `player_<UserId>` (`LeaderboardRules.KeyPrefix`) ; la catégorie `RaceTime` (`world =
false`) n'a pas de store. Correctif : Lead (documentation).

**m-I. Commentaires périmés.** `ChestService.luau:169` (« Lu par le futur gestionnaire de ChestBuy ») ; le message de
`b902aab` cite `PickerState.shop` et `GetShop`, remplacés dans `55ed3fc` par `prices`, `restricted` et `GetPrices` (la
documentation est à jour). Correctif : Lead, au prochain passage.

## Tests en Play à faire (MET_Sandbox, `MET_PlayerData_DEV`, MET_Debug ; non exécutés par moi)
- **TC-CB-01 Achat par l'écran** : `ChestsOn`, au moins 500 €, menu des coffres, « Acheter · 500 € » sur le pin.
  Attendu : solde −500 €, scène d'ouverture, objet dans l'historique, menu fermé **après** le début de la scène (vérifier
  que `ChestPicker.Close()` ne coupe pas la scène). Journal `[Chest] <id> achète un coffre Pine`.
- **TC-CB-02 Solde insuffisant** : solde 400 €. Attendu : « Il te manque 100 € », bouton grisé ; `ChestBuy Pine` en
  MET_Debug -> `Funds`, solde inchangé.
- **TC-CB-03 Pays restreint** (= TC-CH-05) : `PolicyRestrict(true)`. Attendu : aucun bouton d'achat, `ChestBuy` ->
  `RegionRestricted`, `RegionPolicy().stats.refusals` +1, solde inchangé ; les coffres gagnés s'ouvrent.
- **TC-CB-04 Mise en vente** : profil neuf, genre dont `ChestUnlock` n'est pas atteint. Attendu : pas de prix dans
  `ChestState.prices`, `ChestBuy` -> `Locked`.
- **TC-CB-05 Achats en série (m-A)** : acheter 6 pins le plus vite possible (ouverture rapide activée). Attendu idéal :
  `Busy` ou succès à chaque clic, jamais « Pas de réponse du serveur ». Résultat actuel probable : 4e ou 5e clic sans
  réponse pendant 10 s. Compter les débits (`Chests().spent`) = nombre de coffres reçus.
- **TC-CB-06 Double clic** : double clic et Croix maintenue sur « Acheter ». Attendu : un seul débit, un seul objet.
- **TC-CB-07 Coupure** : acheter puis quitter tout de suite ; revenir. Attendu : soit solde débité **et** objet possédé,
  soit ni l'un ni l'autre.
- **TC-CB-08 Pitié** : `ChestPity` juste avant la garantie, acheter un coffre. Attendu : garantie jouée, compteur remis à
  zéro, comme pour un coffre gagné.
- **TC-CB-09 Titre VIP et streaming (m-G)** : 2 joueurs, `RobuxPass("Vip", joueur1)`. Joueur 2 s'éloigne au-delà du rayon
  de streaming puis revient. Attendu : le titre est toujours là, et après réapparition aussi (= TC-RS-08).
- **TC-CB-10 Habillages** : avec `Features.Snowmobile` vrai dans une copie de test, équiper `SnowmobFlames`, puis
  `SnowmobChrome`, puis rien avec `SnowmobPioneer` possédé. Attendu : couleurs vues par les 2 joueurs, attribut `Skin`,
  vitesse identique (log `[Snowmobile] ... vitesse max`) ; validation des couleurs par l'Art.
- **TC-CB-11 Réserve pleine (m-5)** (= TC-CH-06) : `GiveChests("Pine", 99)`, quête à coffre pin récupérée à la main.
  Attendu serveur : refus `Full`, argent non versé, quête de nouveau récupérable. Attendu à l'écran : message (échouera
  tant que m-B n'est pas fait).
- Reprendre aussi TC-CH-01 à 04 (DEC-123 exige TC-CH-01 à 06 avant l'allumage).

## Ce qui n'a pas pu être vérifié
Studio, Play, plusieurs clients, PS5, serveur publié : rien n'a été exécuté par moi. Le comportement réel de
`PolicyService` hors Studio, le streaming des personnages (m-G) et le rendu des habillages restent à voir en Play.
