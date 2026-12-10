# QA : correctifs boutique Robux, coffres du lancement, classements G6 (relecture du 2026-12-10)

Agent : qa-engineer. Branche `prototype-d3` (HEAD `c381b11`). Skills : relecture-code-ia, roblox-security-review,
roblox-data, tycoon-economy-balancing, qa-testing-workflow.
Statut de ce rapport : **relecture de code + simulateurs exécutés localement**. Aucun Play, aucune action dans Studio.
RunAll (147 specs, 1 707 réussis, 0 échec) et le pire cas de sauvegarde (24 092 octets) sont ceux mesurés par le
Studio Director : je les reprends sans les avoir relancés.

## Vérifications réellement faites
- Lecture complète : RobuxShopService, RobuxShopRules, RobuxPasses, Monetization ; diff e13ab28 (OfflineService,
  OfflineRules, BoostService, SnowmobileService, Catalog, LiveChecks, specs modifiées) ; ChestService, ChestOddsRules,
  ChestRules (Odds, Draw, Apply), ChestOpenRules (Batch), DailyGiftService et DailyRules (diff 6708d0a), RegionPolicyService,
  PolicyRules, AlphaGateService, ChestController (6016137) ; LeaderboardService, LeaderboardRules, Config/Leaderboards,
  Deployment, PlayerDataService.GetStoreKind ; SaveV8.spec (pire cas) ; RunAll (`ChestOdds`, `ChestOddsUi`, `Leaderboard`,
  `RobuxShop`, `SaveV8` présents dans EXPECTED_SPECS).
- Aucune assertion affaiblie dans les specs modifiées par e13ab28 (CatalogOrder, CatalogRemap, CollectionNames,
  CollectionV6 : 123 -> 124 places, conforme à DEC-120 ; LiveContracts : attendus explicites, m9 soldé).
- `py -3 -I -X utf8 tools/validation/economy_robux_shop_sim.py` -> « TOUS LES CONTRÔLES PASSENT (28/28) ».
- `py -3 -I -X utf8 tools/validation/economy_daily_gifts_sim.py` -> « 41/41 contrôles OK ».
- `py -3 -I -X utf8 tools/validation/economy_chest_launch_sim.py` -> « TOUS LES CONTRÔLES PASSENT (20/20) ».
- `Config/EconomyRenown.ShopMinutes.Chests` = Pine 0,83 / Alpine 2,5 / Summit 7,4 / Glow 20 = DEC-120.

---

## Lot 1 : correctifs de la boutique Robux (e13ab28)

### Solde du rapport qa-boutique-quetes-horsligne-2026-12-10
| Point | État | Preuve (code lu) |
|---|---|---|
| B1 motoneige Pionnier | **Soldé (données)** | `RobuxShopRules.GrantPack` (RobuxShopRules.luau:522-560) inscrit `SnowmobPioneer` dans `collection.owned` dans le même pas que `MarkBought`, avant `AddReceipt` ; `SnowmobileRules.IsUnlockedFor` le lit par `ItemEquips = SkinSnowmob` ; filet `GiveSled` dans la boucle (RobuxShopService.luau:641-645). Le rendu de l'habillage manque : voir B-2. |
| B2 VIP | **Décidé (DEC-121), pas livré** | belvédère retiré de la fiche (Strings.luau:5161) ; le titre doré n'existe pas : voir B-1. |
| M1 entonnoir | Soldé | `TelemetryService.SetShopGate(isOn)` (RobuxShopService.luau:794). |
| M2 double paiement | Soldé | verrou `packAwaiting` posé sur « acheté » (:571-576), levé au reçu accordé (:473), refus "Busy" aussi tant qu'un reçu est inscrit sans écriture (:535-537) ; `PackReceiptWaitSeconds = 300` >= `PromptTimeoutSeconds = 90`. |
| M3 hors ligne et pass ×2 | Soldé | attente de `RobuxPasses.IsKnown("X2")` 10 s au plus, profil revérifié (OfflineService, `onProfileLoaded`). |
| M4 possession inconnue | Soldé | boucle sans fin, recul 30 s -> 300 s, arrêt si le joueur part ou si SetOwned (RobuxPasses.luau:96-125). |
| M5 budget | Soldé | `ReceiptHistoryMax = 4` ; pire cas mesuré par SaveV8.spec:1122-1154 (4 reçus de 64 caractères + 5 clés `~pk*`). |
| m1 jamais ×4 | Soldé | `BoostService.GetSpendMultiplier` passe `RobuxPasses.Owns(X2)` ; `BoostApplies` faux pour un propriétaire. |
| m6 fête après écriture | Soldé | `queueEvent` puis `flushEvents` après "Granted" (:468-478). |
| m7 MarkDirty du ×2 | Soldé | `BoostCheckpoint` toutes les 30 s et à la fin. |
| m8 GetProductInfoAsync | Soldé (à voir en Play) | :591 ; existence de l'API non vérifiée dans Studio : TC-RS-07. |
| m9 test tautologique | Soldé | LiveContracts.spec : attendus par système. |
| m12 dérogations motoneige | Soldé | `FeatureGate.OverridesAllowed()` partout dans SnowmobileService. |
| m5 coffre de quête perdu | **Pas fait : risque confirmé** | voir m-5 ci-dessous. |

### Politique DEC-121 `DuplicatePackReceipt = "Compensate"` : conforme
- 2e reçu (PurchaseId différent, pack déjà acheté) : `PackCents(base, false)` = max(500 €, 20 min de base) versé par le
  payeur réservé "Pack", reçu inscrit, anomalie "packDuplicate", événement envoyé après l'écriture. Pas de motoneige, ni
  thermos, ni ×2 en plus. Payeur refusé -> "CompensateFailed", rien d'écrit, Roblox renverra le reçu. Testé
  (RobuxShop.spec:683-725, y compris renvoi du même PurchaseId = pas de 2e crédit).
- Pas de faille d'argent : la compensation exige un vrai reçu Roblox (Robux payés) ; `RobuxReceipt` de MET_Debug est
  fermé hors Studio + store de test (`studioOnly`). Le crédit "Pack" ne compte ni comme recette ni comme prime
  (`EconomyRules.CountsAsEarned`) : il ne gonfle ni le classement Wealth, ni la garde earnRate, ni le plafond des primes.

### Verrou `PackReceiptWaitSeconds` : correct, une limite connue
Le verrou est en mémoire du serveur. Un joueur qui change de serveur dans les 300 s peut racheter le pack : son 2e reçu
est alors compensé (DEC-121). Cas rare, prévu par la décision, pas un défaut.

### Budget de sauvegarde : 24 092 / 24 576 octets (marge 484) : **acceptable pour le lancement**
- Le pire cas est un plafond de FORMAT, pas un profil réel : 124 objets à 3 étoiles et givrés, 64 diamants au numéro
  maximal, solde à 16 chiffres, cumuls à 2^53, quêtes, courses, modèles (271 rangs) au maximum, plus 132 places de
  collection encore vides comptées d'avance (`catalogSlack`), plus 4 reçus de 64 caractères.
- DEC-065 est une marge maison : le seuil d'anomalie reste à 32 Ko (`Limits.MaxEncodedBytes`) et la limite Roblox est de
  4 Mo par clé. Aucun risque de perte de sauvegarde à 24 Ko.
- Condition : **plus aucun champ ne rentre**. Le prochain lot qui ajoute un champ (cadeau de glace dû : voir M-1,
  belvédère, véhicules, « Plus de place ») doit être mesuré par SaveV8.spec et, s'il dépasse, déclencher la décision
  prévue par DEC-065 (compactage, ou nouveau budget décidé par le Studio Director). Le test échoue déjà si on dépasse :
  c'est la bonne garde.

### Constats du lot 1

**B-1 (bloquant avant d'allumer RobuxShop) : titre doré du pass VIP absent.** §2 code à moitié écrit.
`Strings.luau:5161` vend « Titre doré au-dessus de toi » ; le contrat est écrit (`Types/RobuxShop.luau:26-31` : le
client de chaque joueur dessine le titre au-dessus des joueurs dont `RobuxVip == true`) mais aucun code client ne le
fait : `grep RobuxVip src/client` ne trouve que le tag de chat (`RobuxShopController.luau:157-177`), aucun BillboardGui.
Panne : un joueur paie le pass et reçoit un avantage sur deux. Correctif : titre doré dans RobuxShopController (ou un
module ui-ux) d'après le contrat, couleur `Monetization.Vip.ChatTagColor`, sur `CharacterAdded` et
`GetAttributeChangedSignal("RobuxVip")`, respect de « Réduire les mouvements » ; à défaut, retirer la ligne de la fiche
(décision créateur, DEC-121 la promet). Test : TC-RS-08.

**B-2 (bloquant avant d'allumer RobuxShop) : la motoneige Pionnier « rouge et bois » ressemble à la motoneige normale.**
`Strings.luau:5153` vend « Motoneige Pionnier, rouge et bois » ; `Catalog.luau:317` dit « Rendu de l'habillage : à faire
(Lead + Art) » et aucun code client ne lit `SkinSnowmob` (grep). Panne : l'acheteur conduit la motoneige standard. Le
déblocage (DEC-120 « conduisible tout de suite ») marche, l'apparence vendue non. Correctif : habillage rendu (Lead + Art)
avant l'allumage, ou fiche réécrite sans promesse d'apparence (décision créateur). Test : TC-RS-04.

**m-1 (mineur) : 2e reçu impossible à accorder pour un profil sans courbe B au plafond du solde.**
`RobuxShopRules.luau:529-532` : payeur refusé -> "CompensateFailed" ; `EconomyService.luau:222-228` : un profil sans `rn`
refuse un crédit qui dépasse `MaxCents` (la courbe B écrête, elle). Panne : reçu jamais accordé, renvoyé à chaque session.
Correctif : confirmer qu'aucun profil de production n'est en courbe A (déjà demandé, m3 du rapport précédent) ; sinon,
accorder le reçu avec l'argent écrêté et une anomalie.

**m-2 (mineur) : l'historique de 4 reçus peut évincer un reçu pas encore écrit.** `RobuxShopRules.luau:95-109` :
`AddReceipt` ne protège que le reçu qu'on inscrit, pas ceux de `pending`. Il faudrait 5 reçus en vol (sauvegardes en
échec) pour un produit qu'on n'achète qu'une fois : quasi impossible. Si cela arrivait, le reçu évincé serait compensé
une 2e fois. Correctif simple : ne jamais évincer une clé présente dans `ctx.pending`.

**m-3 (mineur, futur album) : objet payant dans la collection.** `SnowmobPioneer` est au rang 124 de l'ordre figé. Le
futur compteur de l'album (« X / N ») doit exclure `Catalog.ExclusiveIds`, sinon un joueur sans Robux ne peut jamais
compléter la collection. Rien à faire au lancement (pas de compteur aujourd'hui, grep).

**Verdict lot 1 : pas prêt à allumer.** Le code d'argent et de reçus est solide (B1, M1 à M5 soldés). Restent B-1 et
B-2 (contenu vendu non livré), puis les préalables connus : identifiants créés (accord du créateur), `Provisional =
false`, `Features.Snowmobile` et ItemsV7 allumés, tests manuels ci-dessous.

---

## Lot 2 : coffres du lancement côté serveur (6708d0a, 6016137)

### Ce qui tient (vérifié dans le code)
- **ChestOddsRequest** : une seule chaîne de la liste fermée (`ChestOddsRules.ValidRequest`, arité 1), seau 4 / 1 par s
  (Types/Network), lecture seule, ignorée si les coffres sont éteints. Le client n'envoie aucun nombre.
- **Somme exacte de 100** : calcul en entiers sur `N × Σw × ppcm(tailles des pools)` ; la somme des numérateurs vaut le
  dénominateur par construction ((N−m)·w·ppcm + m·w·ppcm), refus si le dénominateur dépasse 2^53. `total` = 100 exact.
  La table affichée est celle du tirage (`ChestRules.Odds` partagé par View et Draw) : pitié due, Limited restants,
  secrets.
- **Arrondi** : k + 4 décimales (k = position du 1er chiffre non nul, 0 au-dessus de 1 %), jamais 0 % pour une chance
  positive, drapeau `rounded` -> mention obligatoire. Conforme à RELECTURE_COFFRES_LANCEMENT §1 point 1.
- **Pitié, chocolat, doublons** : pitié en chiffres (`opens`, `threshold`, `pctNext`) ; chocolat sans effet sur les objets
  (Draw ne l'utilise que pour les variantes) et expliqué en chiffres ; doublon = ligne gardée + éclats ; Limited possédé
  = ligne retirée et chances recalculées.
- **PolicyService** : appel serveur sous pcall, inconnu ou en échec = restreint (`PolicyRules.IsRestricted`), `ChestBuy`
  toujours fermé par AlphaGateService avec `CheckPaidChest` en premier ; coffres gagnés (OpenIce, ChestOpenKind,
  GrantEarned) jamais bloqués. Aucune donnée personnelle gardée.
- **Garde-fou Limited** : un Limited déjà possédé donne 1 000 éclats, aucun exemplaire ni numéro, anomalie journalisée.
  Liste `ChestLimitedIds` vide au lancement : aucun hasard consommé en plus.
- **Cadeaux de glace** : 1er cadeau `IceEpic` (Épique ou mieux, garde son argent), 2e `IceKey` seul, 14e clé en plus
  (`IceKeyMilestones = {14}`), ouverts tout de suite par `ChestService.OpenIce`, sans pitié ni secret. Le numéro vient de
  `daily.streak`, compteur à vie qui ne baisse jamais (DailyRules.luau:3, :75). **Aucun doublon possible si le joueur se
  déconnecte au milieu** : `store(out)` (streak + 1) et l'écriture de la collection dans `OpenIce` se font dans le même
  pas, sans aucun yield entre les deux (Batch est pur, `commit` écrit avant d'envoyer quoi que ce soit) : une sauvegarde
  contient les deux ou aucun. Refus d'OpenIce -> état du cadeau rétabli.
- **Prix courbe B** : `ChestRules.PriceCents` = `RenownRules.ShopPriceCents(ShopMinutes × début du palier)`, minutes =
  DEC-120 ; simulateur des coffres 20/20.

### Interprétation « la vitrine ShopBuy n'est pas bloquée par région » : d'accord, sous conditions
La règle Roblox vise les objets **aléatoires** payants. Un objet de la vitrine est connu avant l'achat : ce n'est pas un
objet aléatoire, même payé en € du jeu (eux-mêmes achetables avec des Robux via le pack). Valable seulement si, quand
ShopBuy sera branché :
1. l'achat en vitrine ne tire **aucune variante** (givré, diamant, numéro) : sinon l'issue redevient aléatoire ;
2. aucun « renouvellement » payant de la vitrine (tirage payé de ce qui est proposé) ;
3. la vitrine reste tirée dans `PolicyRules.EuroShopPool` (aucun objet de chance vendu contre des €).
À vérifier par le QA au branchement de ShopBuy (aujourd'hui encore fermé par AlphaGateService).

### Constats du lot 2

**M-1 (majeur, décision) : les coffres de glace des cadeaux 1 et 2 sont perdus pour toujours si les coffres sont éteints
au lancement.** `Features.luau:98` : `Chests = false`. `DailyGiftService.luau:130` ne donne le coffre de glace que si
`ChestService.IsOn(player)` ; sinon le cadeau du cycle est donné et `streak` avance : les numéros 1 et 2 ne reviennent
jamais. Or DEC-118 range les coffres dans « juste après (A) », alors que DEC-119 « dépend des coffres au lancement ».
Panne : tous les joueurs du 26/12 ouvrent leurs cadeaux 1 et 2 sans le coffre « vraiment exceptionnel » promis, et ne le
reçoivent jamais ensuite. Correctif (décision du créateur avant le gel) : (a) allumer `Chests` au lancement (ouverture
des coffres gagnés seulement, ChestBuy fermé), ou (b) noter un « coffre de glace dû » dans la sauvegarde et le donner à
l'allumage (petit champ, à mesurer : marge de 484 octets). Test : TC-CH-01.

**m-4 (mineur, avant de brancher ChestBuy) : la ligne des objets secrets n'a pas de pourcentage.**
`Strings.luau:4513` « En plus de l'objet : objet secret, 1 sur {n} » (`ChestPicker.luau:152-155`). La règle Roblox
demande chaque issue avec son pourcentage. Réponse du QA à CHANCES_PAR_OBJET §6.4 : garder la ligne « En plus » hors des
100 % (c'est un ajout, pas une issue à la place de l'objet) **et** ajouter le pourcentage (« 1 sur 13 000 :
0,0076923 % »). Sans conséquence pour des coffres gagnés ; obligatoire avant la vente de coffres en €.

**m-5 (mineur, confirmé) : coffre de quête perdu sans message si la réserve est pleine.** `ChestService.luau:387-395`
borne la réserve à `Limits.SchemaMaxChests = 99` (le surplus est jeté) ; `QuestService.luau:255-256` note alors
`granted.chest = nil`, la quête est déjà marquée récupérée. Scénario : joueur qui garde 99 coffres pin sans les ouvrir,
récupère une quête à coffre pin : rien ne s'ajoute, aucun message. Risque faible (il faut 99 coffres non ouverts d'un même
genre) mais réel avec les quêtes du jour au lancement. Correctif : récupération à la main -> refus "Full" (la quête reste
récupérable, message « Ouvre tes coffres ») ; récupération automatique -> convertir le coffre en éclats (valeur à fixer
par l'économie) et le dire dans la Notice.

**m-6 (mineur) : cadeau du jour bloqué si les éclats sont au plafond un jour de coffre de glace.**
`DailyGiftService.luau:132-141` : `OpenIce` -> "Cap" (éclats à 1 000 000) -> tout le cadeau est refusé et reste « prêt »
tant que les éclats ne baissent pas. Quasi impossible au 1er et 2e cadeau, possible en théorie au 14e. Correctif : sur
"Cap", donner le cadeau du cycle sans le coffre de glace et journaliser.

**m-7 (mineur) : garde-fou Limited + objet secret tiré au même coup.** `ChestRules.luau:465-478` : le chemin d'anomalie
rend la collection inchangée, sans le secret ; `ChestOpenRules.luau:246-248, 266, 280-289` met quand même le secret dans
le résultat, le sac et l'historique. Panne : secret affiché et rangé dans le sac mais pas possédé. Seulement dans le cas
« qui ne doit pas arriver » (Limited déjà possédé), et aucun Limited n'est tirable au lancement. Correctif : dans le chemin
d'anomalie, ajouter `owned[draw.secret] = true` comme le chemin normal.

**m-8 (mineur, UX) : ChestOddsRequest sans réponse quand les coffres sont éteints** (`ChestService.luau:580-583`) : la
fenêtre « Détails » attendrait indéfiniment si elle s'ouvrait. Inaccessible tant que le menu des coffres est caché ;
garder en tête pour l'ui-ux (délai d'attente côté client).

**Info : PolicyService sans réponse après 3 essais = restreint pour la session** (`RegionPolicyService.luau:58-84`),
sans nouvel essai. Prudent et voulu (DEC-107 E) ; il ne bloquera que l'achat de coffres en €, pas encore branché.

**Verdict lot 2 : prêt à allumer côté serveur pour des coffres GAGNÉS**, une fois M-1 tranché (c'est lui qui décide si
les coffres s'allument au lancement) et les tests manuels faits. **Pas prêt pour ChestBuy** (non branché ; m-4 et
`CheckPaidChest` à garder au branchement).

---

## Lot 3 : classements G6 (4d18052, fusion Lead D)

### Ce qui tient (vérifié dans le code)
- **Stores** : `MET_Top_<catégorie>` suivi du genre du store joueur (`PlayerDataService.GetStoreKind`) : Studio et places de
  test -> suffixe `_DEV` ; production seulement pour une place de `ProductionPlaceIds` (vide) ; Studio sans API -> mémoire ;
  données désactivées -> aucun store. Jamais de store de production depuis Studio (Deployment : Studio = toujours `_DEV`).
- **Clés** : `player_<UserId>` (même forme que le profil, effacement automatisable) ; relecture par motif strict, doublons
  et valeurs illisibles écartés.
- **Valeurs** : lues dans le profil par le serveur seulement (totalEarned en euros entiers, skiersWelcomed, niveau) ;
  entiers bornés à [0, 2^53 − 1] ; aucune Remote client -> serveur ; RaceTime jamais publié.
- **UpdateAsync** avec transformation pure qui garde le meilleur score (nil = aucune écriture) ; une valeur n'est réécrite
  que si elle est meilleure.
- **Quotas** : 6 joueurs × 3 catégories = 18 écritures triées par 180 s (6/min pour 60 permises) ; lecture 3 GetSortedAsync
  par 300 s ; budget vérifié avant chaque appel avec une réserve de 10 GetAsync pour les sauvegardes ; un seul fil
  d'écriture ; BindToClose borné à 15 s. 1 écriture par clé toutes les 180 s : loin de la limite par clé.
- **Noms** : `Player.Name` ou `GetNameFromUserIdAsync` sous pcall, cache, 30 appels au plus par lecture ; rien de saisi
  par un joueur n'est affiché.
- **MET_Debug** : `LeaderboardsOn/Write/Read` fermés hors Studio + store de test (`debugAllowed`).
- Drapeau : `LiveChecks.Enabled("Leaderboards")`, éteint.

### Constats du lot 3
Aucun bloquant, aucun majeur.

**m-9 (mineur, décision créateur) : le pass ×2 fait monter au classement Wealth.** Wealth = `totalEarned`, qui compte la
recette des clients doublée par le pass ×2 (DEC-107 D). Le pack ne compte pas (raison "Pack" hors gains). Un classement
public où un achat Robux double la progression peut être perçu comme « payer pour être premier ». À trancher : garder,
ou classer Wealth sur la recette hors pass (demande un cumul séparé, donc un champ de sauvegarde).

**m-10 (mineur, documentation) : droit à l'oubli.** Les stores `MET_Top_*` (et `_DEV`) doivent être ajoutés à la
procédure d'effacement d'un joueur (clé `player_<UserId>` dans chaque store), à côté de `MET_PlayerData` et `MET_Serials`.

**Verdict lot 3 : prêt à allumer** après les tests manuels TC-LB-01 à 04 (quotas et store `_DEV` à voir dans un vrai
serveur de test) et la réponse à m-9.

---

## Tests manuels en Play (je ne les ai pas exécutés ; MET_Sandbox, store MET_PlayerData_DEV, MET_Debug)
Reprendre aussi TC-RS-01 à 06, TC-Q-01 à 03, TC-OFF-01/02 du rapport qa-boutique-quetes-horsligne-2026-12-10.
- **TC-RS-04 bis Motoneige du pack** : `RobuxShopOn(true)`, profil palier 1 après le carnet, `RobuxReceipt("T4")`.
  Attendu : `RobuxShop().sled = true`. Le déblocage se voit seulement avec `Features.Snowmobile = true` dans une copie de
  test, SANS la dérogation `SnowmobileOn` (elle ignore aussi le déblocage, donc ne prouve rien ici) : `SnowmobileReady`
  passe à true sans relancer, `SnowmobileStart` fait sortir la motoneige ; apparence rouge et bois (échouera tant que B-2
  n'est pas fait). Quitter, revenir : toujours possédée.
- **TC-RS-07 Prix** : produit et passes de test créés ; `RobuxShop().prices` non nuls après 30 s. Attendu : aucune
  anomalie "price" (confirme `GetProductInfoAsync`).
- **TC-RS-08 Titre VIP** : 2 joueurs (Clients et serveur), `RobuxPass("Vip", joueur1)`. Attendu : titre doré au-dessus de
  joueur1 vu par joueur2, après réapparition aussi ; tag « VIP » dans le chat (échouera tant que B-1 n'est pas fait).
- **TC-RS-09 2e reçu (DEC-121)** : `RobuxReceipt("A")` puis `RobuxReceipt("B")`. Attendu : B -> Granted/Saved, solde +
  max(500 €, 20 min de base), événement `PackDuplicateCredited`, anomalie "packDuplicate" ; `RobuxReceipt("B")` encore ->
  Duplicate, aucun crédit.
- **TC-RS-10 Verrou** : avec un vrai produit de test, acheter le pack, et cliquer de nouveau sur l'offre dès la fermeture
  de la fenêtre Roblox. Attendu : refus "Busy" ou "Owned", jamais une 2e fenêtre.
- **TC-CH-01 Cadeau 1 (M-1)** : `ChestsOn`, profil neuf, ouvrir le 1er cadeau. Attendu : coffre de glace Épique ou mieux
  ouvert, `DailyStreak = 1`. Puis `ChestsOn(false)` sur un autre profil neuf, ouvrir le 1er cadeau, rallumer les coffres :
  constater qu'aucun coffre de glace n'arrive (comportement actuel, à comparer à la décision M-1).
- **TC-CH-02 Coupure au milieu** : 2e cadeau, quitter le jeu immédiatement après le clic. Revenir. Attendu : soit le
  cadeau 2 est encore prêt et rien n'a été ajouté, soit l'objet est possédé et `DailyStreak = 2` ; jamais les deux.
- **TC-CH-03 Chances par objet** : ouvrir « Détails » pour Pine, Alpine, Summit, Glow, IceEpic, IceKey. Attendu : somme
  affichée 100 % ou mention d'arrondi ; aucune ligne à 0 % ; pitié en chiffres ; boire une tasse de chocolat : chances des
  objets inchangées, bloc chocolat affiché ; posséder un objet (`GiveItem`) : « déjà possédé -> N éclats ».
- **TC-CH-04 Débit** : cliquer « Détails » 10 fois en 1 s. Attendu : au plus 4 réponses puis 1 par seconde, aucune erreur.
- **TC-CH-05 Pays restreint** : `PolicyRestrict(true)` (et Test > Player Emulator sur un pays restreint). Attendu :
  `restricted = true` dans la vue, ChestBuy -> "RegionRestricted", ouverture des coffres gagnés et cadeau de glace OK.
- **TC-CH-06 Réserve pleine (m-5)** : `GiveChests("Pine", 99)`, finir une quête à coffre pin, la récupérer. Attendu
  actuel : coffre perdu sans message (défaut confirmé).
- **TC-LB-01 Store** : `LeaderboardsOn`, `Leaderboards()`. Attendu : `storeKind = Dev`, stores `MET_Top_Wealth_DEV`,
  `MET_Top_Skiers_DEV`, `MET_Top_Level_DEV`.
- **TC-LB-02 Meilleur score** : `LeaderboardsWrite`, `LeaderboardsRead` ; puis `ResetProfile`, `LeaderboardsWrite`.
  Attendu : valeurs écrites, puis `unchanged` qui augmente, le top garde l'ancienne valeur.
- **TC-LB-03 Départ et fermeture** : 2 joueurs, l'un part, puis arrêter le serveur. Attendu : écriture de départ
  (`departedPending` revient à 0), BindToClose < 15 s, sauvegardes des joueurs OK.
- **TC-LB-04 Sans API** : Studio sans accès aux API. Attendu : « Classements en mémoire », portée Server, aucune erreur.

## Ce qui n'a pas pu être vérifié
Studio, Play, serveur publié, PS5 : rien n'a été exécuté. Existence de `GetProductInfoAsync` et budgets réels de
l'OrderedDataStore : à voir en Play (TC-RS-07, TC-LB-02/03). Les chiffres de RunAll et du budget sont ceux du Studio
Director.
