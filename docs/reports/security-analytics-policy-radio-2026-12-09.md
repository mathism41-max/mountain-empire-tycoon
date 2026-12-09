# Revue Remote, sauvegarde et argent : analytics (DEC-107 G), PolicyService (E), radio et ordre figé (C), correctifs QA des coffres v7

QA Engineer, 2026-12-09. Branche relue : `worktree-agent-aaed11f1b95a77d5a`, commits `51865b4` (G), `0072521` (E) et `a266955` (C), plus les 7 correctifs QA venus de `worktree-agent-acecc81174ed46eb3` (`de8199b`, `7b70f37`, `812bb36`, `61d9700`, `38a41d3`, `b53c468`, `de3e100c`).

## Statut des preuves

- **Statut du lot : « généré ».** Rien n'a été lancé dans Studio : ni `RunAll`, ni Play, ni serveur publié. Aucun événement n'a été vu dans le tableau de bord Analytics de Roblox.
- **Exécuté localement** :
  - port Python de `PackInts` et des boucles corrigées de `CatalogRemap` (CV7-01) ;
  - `py -3 -I tests/integration/check_field_ownership.py` : « OK », code 0 ;
  - `py -3 -I tools/code/check_top_locals.py` : « OK : 559 module(s) » ;
  - `stylua --check` sur les 10 fichiers principaux du lot : code 0.
- Le reste est une **lecture du code**, avec le fichier et la ligne de chaque point.

## Synthèse

| Gravité | Nombre | Points |
|---|---|---|
| Bloquant | 0 | — |
| Majeur | 4 | AN-01 : `Beauty.spec` échouera (`ShopFunnel` absente de la liste fermée). AN-02 : la nuit d'hôtel manque dans les sources d'argent. AN-03 : un seul client peut vider le budget d'envoi du serveur par `ShopFunnel`. AN-04 : solde de fin à 0 et « Tier 0 » dans le dernier envoi d'argent de chaque joueur. |
| Mineur | 8 | m1 à m8 ci-dessous |

**Conforme à la lecture** :
- `ShopFunnel` : nombre exact d'arguments, liste fermée, débit limité, aucun effet de jeu.
- `CinematicSeen` : validation stricte du 2e argument.
- Drapeau `af` : recopié par `PadService`, sans changer de version de sauvegarde, et un serveur plus ancien ne casse rien.
- Ordre figé à 123 places : un serveur à 122 places refuse le profil, la conversion v6 vers v7 écrit `n` = 123, et l'identifiant fait 15 caractères.
- Radio : donnée une seule fois, au palier 2, sans double don.
- PolicyService : restreint par défaut, seul `false` ouvre l'achat, dérogation limitée à Studio, coffres gagnés jamais bloqués.
- Aucune donnée personnelle envoyée, rien envoyé depuis Studio ni depuis une place non listée, pas de fuite mémoire par joueur.
- Les 7 correctifs QA, dont **CV7-01 : vérifié par le port Python**.

---

## Majeurs

### AN-01 — `Beauty.spec` échouera : la nouvelle Remote `ShopFunnel` n'est pas dans la liste fermée (`relecture-code-ia` §3)

- **Fichier** : `tests/unit/Beauty.spec.luau:488-603`, test « critère 15 : beauté et neige n'ont aucun point d'entrée client ».
- **Scénario** : le test parcourt `Network.Remotes` et exige que chaque Remote client vers serveur figure dans `expected`. `ShopFunnel` (`Types/Network.luau:756`) n'y est pas, donc l'assertion « Remote client -> serveur inattendue : ShopFunnel » échoue et `RunAll` sera rouge. C'est la même situation que CV7-02 : le lot n'a pas été exécuté.
- **Correctif proposé** (lead-luau-developer), à ajouter dans `expected`, après `ChairRide` :
  ```lua
  -- DEC-107 G : entonnoir de la boutique Robux ("Open" | "View", produit de la liste fermée) ; mesure seulement,
  -- aucun effet de jeu (Utilities/FunnelRules.ValidShopIntent, Analytics.spec).
  ShopFunnel = true,
  ```
- **Vérification** : `RunAll` en Play dans `MET_Sandbox` (store `_DEV`) avec 0 échec. Joindre la sortie.

### AN-02 — La nuit d'hôtel n'apparaît dans aucune source d'argent

- **Fichiers** :
  - `src/server/Services/EconomyService.luau:368-373` : `IssueHotelPayer` crédite avec la raison `"Customer"` ;
  - `src/shared/Utilities/AnalyticsRules.luau:224-226` : `Classify` ignore toute raison `"Customer"` ;
  - `src/server/Services/V1Service.luau:745` : `payNight` n'appelle pas `TelemetryService`.
- **Scénario** : un joueur qui a ouvert son hôtel est payé à chaque aube, avec un crédit `"Customer"` de plusieurs milliers d'euros. Rien n'est cumulé, puisque seuls VisitorService (simulation et encaissement à la main) et SummitService (VIP) appellent `CustomerIncome*`. La somme des sources est donc inférieure au montant réellement crédité, à chaque nuit et pour chaque joueur qui a un hôtel. Le tableau « recettes par type de bâtiment » n'a pas de ligne Hôtel (DEC-107 G).
- **Correctif proposé** : une seule source de vérité, le montant **réellement crédité** de `BalanceChanged`. Ce correctif règle aussi m1.
  1. L'appelant annonce la répartition **avant** le crédit : `TelemetryService.NoteCustomerParts(player, parts)` ou `NoteCustomerSku(player, sku)`.
  2. `onBalanceChanged` traite `reason == "Customer"` : il lit la note en attente (ou `"Customer:Other"` s'il n'y en a pas), applique `AnalyticsRules.Split(parts, delta)` au `delta` réel (après l'écrêtage), puis efface la note.
  3. Ajouter `"Customer:Hotel"` à `IncomeSku` et une note dans `V1Service.payNight`.
- **Vérification** : un test pur (Split appliqué au delta), puis en Studio, `Analytics(joueur)` après une aube avec l'hôtel ouvert. La somme des `pendingEconomy` `Source|Gameplay|Customer:*` doit être égale à la hausse de `stats.customerEarned`.

### AN-03 — Un seul client peut vider le budget d'envoi du serveur par `ShopFunnel`

- **Fichiers** :
  - `src/shared/Types/Network.luau:759` : `capacity = 6, refillPerSecond = 1` ;
  - `src/server/Services/TelemetryService.luau:339-365` : une nouvelle visite à chaque `"Open"` espacé de plus de 2 s, et jusqu'à 8 `"View"` envoyés par visite ;
  - `src/server/Services/TelemetryService.luau:322-327` : priorité `"Funnel"`, qui peut prendre **tous** les jetons.
- **Scénario** : un client modifié alterne `"Open"` toutes les 2 s et des `"View"` de produits différents. Il fait ainsi environ 60 envois par minute, alors que le serveur se donne 20 + 20 × joueurs par minute (40 avec 1 joueur, 120 avec 5). Résultats :
  - les **départs** (`LeftUnder60s`, `Left61To180s`) et la **façon de finir la cinématique** des autres joueurs sont refusés par le budget, et **jamais retentés** (`TelemetryService.luau:244`, `:416`) : la mesure de DEC-107 K (« au-delà de 40 % de passages, on raccourcit ») est faussée ;
  - les étapes de l'entonnoir d'arrivée et l'argent sont retardés ;
  - le tableau « RobuxShop » se remplit de fausses visites.

  Aucun effet de jeu, ce qui explique le classement en majeur et non en bloquant.
- **Correctif proposé** :
  - Lead : un quota par joueur pour la boutique, par exemple au plus 1 nouvelle visite toutes les 30 s et 12 envois de boutique par minute et par joueur, avec le reste compté dans `counters.shopQuota`.
  - Lead : une priorité `"Shop"` à part, qui ne descend pas sous un plancher (comme `EconomyReserve`). Les départs et l'entonnoir d'arrivée gardent ainsi toujours des jetons.
  - Baisser `ShopFunnel.rateLimit` à `capacity = 3, refillPerSecond = 0.2`.
- **Vérification** : un test pur (un joueur qui spamme n'empêche pas l'envoi d'un départ d'un autre joueur), puis en Studio, `AnalyticsShop("Open")` en boucle et lecture des compteurs de `Analytics()`.

### AN-04 — Dernier envoi d'argent de chaque joueur : solde de fin à 0 et « Tier 0 »

- **Fichier** : `src/server/Services/TelemetryService.luau:291-294`, appelé depuis `onPlayerRemoving` (`:410`).
- **Cause** : `PlayerDataService` (démarré avant TelemetryService, ordre alphabétique de `Lifecycle.Run`) met `state.removing = true` dès `PlayerRemoving` (`PlayerDataService.luau:760`). Ensuite, `GetProfile` renvoie `nil`, donc `EconomyService.GetBalance(player) or 0` vaut 0 et `TierOf` n'est pas lu (`Tier 0`).
- **Scénario** : chaque joueur qui part envoie sa dernière minute d'argent avec `endingBalance = 0` et `CustomField01 = "Tier 0"`. Les moyennes de solde et la répartition par palier du tableau Économie sont tirées vers 0, à chaque départ.
- **Correctif proposé** : garder dans la `Session` `lastBalance` (mis à jour par `onBalanceChanged(newCents)`) et `lastTier` (lu à chaque envoi pendant que le profil existe). Au départ, utiliser ces valeurs si `GetProfile` renvoie `nil`.
- **Vérification** : en Studio, gagner de l'argent puis quitter dans la minute. La dernière ligne `Economy` du journal (`Analytics()`, lue depuis un 2e client ou avant l'arrêt) doit porter le vrai solde.

---

## Mineurs

- **m1 — Écrêtage au plafond (courbe B).** `VisitorService.luau:800`, `:1209` et `SummitService.luau:802` donnent le montant **demandé**, alors que `credit` peut l'écrêter (`EconomyService.luau:205-214`, `Credit` renvoie `true` avec `credited < cents`). Un joueur au plafond `MaxCents` déclare des recettes qu'il ne touche pas. Le correctif d'AN-02 règle ce point.
- **m2 — Façon de finir la cinématique perdue si le budget refuse** (`TelemetryService.luau:240-247`). L'étape 2 est stockée, mais l'événement n'est pas retenté. Correctif : le garder dans la session et le retenter à `flushFunnel`, comme l'entonnoir.
- **m3 — Préalable avant de brancher la vitrine (`ShopBuy`) et l'atelier (`ShardCraft`).** Aujourd'hui, les deux sont refusés par `AlphaGateService`, et aucun générateur de vitrine n'existe. Mais `PotionLuckCocoa` (Commun, catégorie Potion, `Catalog.luau:120`) serait tiré dans les emplacements Communs, car rien ne l'exclut dans `Config/EconomyShop.Shop`. COFFRES_V7 §5 et §20.3 l'interdisent : les € s'achètent en Robux, donc ce serait une chance payante. Correctif : une liste `ExcludedItems` dans `EconomyShop.Shop` et dans l'atelier, avec un contrôle `LiveChecks`.
- **m4 — `CheckPaidChest` n'est garanti que par un commentaire.** Le seul appel est dans `AlphaGateService.luau:87-92`. Le futur `ChestService` (achat en €) doit l'appeler avant le débit (en-tête de `RegionPolicyService`). Proposition QA : un contrôle statique dans `tests/integration/` (mon périmètre, au prochain lot), qui échoue si un gestionnaire de `Names.ChestBuy` ne contient pas `CheckPaidChest`.
- **m5 — `EpicPlaceholdV7` affiché tel quel.** Il n'a aucun nom dans `Strings`, et `BagController.itemName` (`:51-58`) renvoie l'identifiant. COFFRES_V7 §20.2 prévoit `SpyglassBrass` **au même rang 123**. Le renommage est sûr tant qu'aucun profil réel ne l'a, ce qui suppose les drapeaux `Chests` et `ItemsV7` éteints. À faire **avant** d'allumer `Features.Chests`.
- **m6 — Commentaires restés à 122 places** : `CatalogRemap.luau:2` (« vers l'ordre v7 (122 places) ») et `Types/PlayerData.luau:67` et `:71` (« 113 -> 122 places », « `n` = 122 »). Le code utilise bien `#Catalog.Order`.
- **m7 — Règle de `CinematicSeen` sans test.** `validateSeen` est locale à `CinematicService.luau:60-69`, donc aucun spec ne prouve le refus de `("Arrival", "Passée")`, de `("Arrival", nil)` ou d'un 3e argument. Correctif : déplacer la règle dans un module pur, par exemple `CinematicRules.ValidSeenArgs`, et ajouter des cas à `Analytics.spec`.
- **m8 — `RegionPolicyService.luau:85` écrit l'UserId dans la sortie**, alors que l'en-tête (l. 14) dit « ni journalisée ». L'UserId n'est pas une donnée personnelle sensible, mais il faut corriger le texte ou retirer l'UserId du `warn`.

---

## Contrôles conformes (lecture, sauf mention « exécuté localement »)

### 1. Remote `ShopFunnel`
- `FunnelRules.ValidShopIntent` (`:229-239`) :
  - `"Open"` n'est accepté qu'avec 1 argument exactement ;
  - `"View"` n'est accepté qu'avec 2 arguments exactement, le 2e étant une chaîne de `PRODUCT_SET` (liste fermée `Analytics.ShopProducts`, 8 produits) ;
  - tout autre appel est refusé, `"Buy"` compris.
- Validation sous `pcall` et débit limité par `Net.OnServerEvent` (`Net.luau:168-194`). Le gestionnaire ne touche que la session de mesure. Il n'écrit ni le profil, ni l'argent, ni la possession. L'identifiant de visite est tiré par le serveur (`GenerateGUID`).
- Aucun client n'envoie encore `ShopFunnel`, et `ShopPurchaseStarted` / `ShopPurchaseCredited` n'ont pas d'appelant (la boutique Robux arrive plus tard).

### 2. `CinematicSeen` avec un 2e argument facultatif
- `validateSeen` refuse plus d'un argument en plus, et tout 2e argument qui n'est pas `"Finished"`, `"Skipped"` ou `"Off"`, `nil` explicite compris.
- L'identifiant passe toujours par `CinematicRules.IsSeenId`. La façon de finir sert seulement à la mesure : `Ending()` est revalidée avant `CinematicEnded`.
- Les 4 envois du client portent une chaîne valide.

### 3. Drapeau `af`
- **Recopie dans `PadService.setOnboarding`** : `funnel = current.funnel` (`PadService.luau:136`). TelemetryService écrit **en place** dans `data.onboarding` (`store`). Dans un achat de bouton, le débit déclenche `BalanceChanged`, qui modifie le tableau `marked`. `data.onboarding == marked` reste donc vrai, et la restauration recopie le drapeau à jour. Aucune autre écriture de `data.onboarding` n'existe, à part les défauts.
- **`ResetAlphaForDebug`** ne touche pas `onboarding` : le drapeau est gardé. `ResetRefonteForDebug` (dans le même `ResetProfile`) remet `onboarding` aux défauts, donc `funnel = nil`. Au Play suivant, le profil est réévalué comme neuf, puisque les cinématiques sont aussi remises à zéro, et l'entonnoir rejoue en Studio (journal seulement). C'est le comportement voulu, et c'est réservé à Studio avec un store `_DEV` ou en mémoire.
- **Sans changement de version** : `decodeOnboarding` lit `r.af` (`nil` reste absent, une valeur hors bornes est bornée et comptée). `Encode` n'écrit la clé que si elle vaut plus de 0. Analytics.spec vérifie que `FunnelRules.MaxEncoded` est égal à `RefonteSave.Schema.MaxFunnel` (2^14 − 1).
- **Serveur plus ancien** : son `decodeOnboarding` ne lit que `ph`, `pads` et `sh`, et ignore les clés inconnues. Il ne compte pas d'anomalie et ne refuse pas le profil. Il perd le drapeau à sa sauvegarde. Au retour sur un serveur récent, le profil est réévalué comme « ancien » et rien n'est renvoyé. La seule exception est un joueur parti pendant la cinématique sans rien acheter : il renverrait l'étape 1 une 2e fois, ce que Roblox dédoublonne par joueur. Le cas est documenté dans `Types/Refonte.luau`.
- **Pire cas de taille (hypothèse, non mesurée)** :
  - `,"af":16383` ajoute 11 octets ;
  - 123 places au lieu de 122 n'ajoutent aucun caractère (`b` 21, `st` 41, `fr` 21, `n` 3 chiffres) ;
  - l'estimation passe donc d'environ 20 250 à environ 20 260 octets, pour un budget de 24 576 (DEC-065).

  `SaveV8.spec` inclut `funnel = 2^14 − 1` et le sac réellement rempli (m5). La ligne `[SaveV8] Pire cas …` de `RunAll` reste à joindre.

### 4. Ordre figé à 123 places
- **Serveur à 122 places** (commit `5f5984f`, même schéma v23 / v24) : `PlayerData.MigrateTo` appelle `CollectionSave.IsNewerOrder` **après** les migrations (`PlayerData.luau:1542`). Sur un profil v24 avec `n` = 123, aucune migration ne tourne, `123 > 122` donne `NewerVersion` et rien n'est écrit. La branche principale (schéma 17 / 18) refuse déjà par la version.
- **Conversion v6 vers v7** : la garde « `n` > 113 » évite une double conversion. `CatalogRemap` crée des tableaux de `#Catalog.Order` (123) places et écrit `out.n = #Catalog.Order` (`:389`). Aucune place v6 n'est envoyée sur 123.
- **`EpicPlaceholdV7`** : 15 caractères, au plus 16 (`Limits.CatalogIdMaxLength`, contrôle `AlphaSave.IsCatalogId`). `SchemaMaxCatalog` vaut 256. Il y a toujours 25 Épiques tirables, d'après Analytics.spec.
- Les tests passent de 122 à 123 places (`CatalogOrder`, `CatalogRemap`, `CollectionV6`). Ce changement vient de DEC-107 C, ce n'est pas un test affaibli.

### 5. Don de la radio
- `grantRadioIfDue` (`ItemsV7Service.luau:106-126`) :
  - ne fait rien si `owned.RadioVintage == true` : une radio déjà possédée est gardée (même bit, rang 69) et il n'y a pas de double don à la reconnexion ;
  - sinon, donne la radio si `RenownTier.TierOf ≥ GrantTier` (2, confirmé par COFFRES_V7 §20, identique à `RADIO_TIER = 2` du simulateur `economy_robux_shop_sim.py`) ;
  - écrit sur une copie, puis `MarkDirty`.
- La radio est vérifiée toutes les `REFRESH_SECONDS`. Aucune course avec `ChestService.Open`, qui écrit `owned` en un pas, sans attente (`ChestService.luau:185-199`).
- La radio n'est plus dans `Catalog.Items`, ni donc dans les coffres, la vitrine ou l'atelier. Elle reste dans `ById` (pose, capacité).
- **Dépendance** : le don et l'effet +10 % n'existent que si `ItemsV7` est allumé. Les deux sont cohérents, puisque `CustomerSpend.OwnsRadio` est lui aussi soumis au drapeau.

### 6. PolicyService
- `PolicyRules.FromCall` rend l'achat possible **seulement** si la réponse est une table avec `ArePaidRandomItemsRestricted == false`, de type booléen. Échec, `nil`, `{}`, `"false"` ou `true` : le joueur est restreint. L'état de départ est restreint jusqu'à la réponse (`NewState`). Après 3 échecs (0, 5 et 20 s), le joueur reste restreint pour la session.
- La dérogation `SetOverride` exige `FeatureGate.OverridesAllowed()`, c'est-à-dire Studio **et** `CanResetProfile()` (store `_DEV` ou en mémoire). Elle n'est jamais sauvegardée.
- **Coffres gagnés** : `ChestOpenKind` passe par `ChestService.Open`, qui n'appelle pas `RegionPolicyService`. Ils ne sont jamais bloqués.
- **Chemins d'achat en € qui donnent de l'aléatoire ou de la chance** :

| Chemin | Aléatoire ou chance ? | Passe par `CheckPaidChest` ? |
|---|---|---|
| `ChestBuy` (coffre en €) | oui | **oui** (`AlphaGateService.luau:87`) ; la Remote reste refusée à tous tant que le service n'est pas branché |
| `ShopBuy` (vitrine) | objet choisi, donc pas aléatoire ; mais le chocolat de chance (Commun) pourrait y être tiré (m3) | **non** ; refusée à tous aujourd'hui |
| `ShardCraft` (atelier, éclats) | pas d'€ ; risque si le chocolat y entre (m3) | **non** ; refusée à tous aujourd'hui |
| Potion de chance, aurore | obtenues seulement par coffre, quête ou cadeau | sans objet (aucune vente en €) |
| Produits Robux (pack, ×2, VIP) | aucune chance (règle du 18:24 UTC) | sans objet ; pas encore codés |
| `AlbumCollect` (coffres de page) | coffre gagné, mais une page peut se compléter avec des achats de vitrine en € | non ; zone grise à suivre (pas un défaut) |

### 7. TelemetryService
- **Données personnelles** : seuls l'objet `Player`, exigé par l'API, des noms fixes, des SKU de listes fermées, des montants et des paliers sont envoyés. L'UserId reste dans le journal en mémoire, lisible seulement par `MET_Debug` (Studio uniquement).
- **Places** : `liveSending` répond « non » en Studio (`SendInStudio = false`). Hors Studio, il ne répond « oui » que pour un store `Production` ou `Dev`, c'est-à-dire une place de `Deployment.ProductionPlaceIds` ou `TestPlaceIds`. Une autre place n'a pas de store, donc rien n'est envoyé.
- **Débit** : le seau du serveur prévoit 20 + 20 × joueurs par minute, sous la limite Roblox de 120 + 20 × CCU. L'argent est limité à 10 envois par joueur et par minute, et garde 30 % de réserve. Voir AN-03 pour un client abusif.
- **Somme des sources** : `AnalyticsRules.Split` donne des entiers dont la somme est exacte (plus forts restes), mais appliquée au montant demandé. Voir AN-02 et m1.
- **Mémoire** : `sessions[player]` est effacé à `PlayerRemoving`. Les appels qui arrivent après le départ s'arrêtent sur `session == nil`, sans recréer de session. `viewed` et `pending` sont bornés par les 8 produits, et le journal par 200 lignes. Dans `RegionPolicyService`, `states[player]` est effacé à la sortie, et la boucle d'essais s'arrête dès que l'état change. Dans `BagService`, `pendingRefusal` est vidé à chaque usage.

### 8. Les 7 correctifs QA
| Correctif | Constat |
|---|---|
| **CV7-01** (`de8199b`) | `while pos <= #dm` et `while pos <= #history`, avec arrêt sur l'entrée nulle, comme le décodeur de `CollectionSave`. **Exécuté localement** (port Python de `PackInts` et des boucles) : `[(3,42)] -> {3:42}` ; `[(3,1)] -> {3:1}` ; `[(3,4096)] -> {3:4096}` ; 2 diamants relus ; historique de 1, 2 et 3 entrées relu en entier (`True`). Test « un seul diamant, une seule entrée » ajouté à `CatalogRemap.spec`. |
| CV7-03 (`7b70f37`) | Pas de pourboire pendant une cinématique : `SnowballService.IsInCinematic`, un état déclaré par le client qui peut seulement restreindre. Le thermos est branché (`MovementService.SetSpeedBonusSource`) et le pourboire passe par `VisitorHitService`. |
| m1 (`812bb36`) | `counted` est indexé par UserId et n'est plus vidé à la sortie. La table grandit d'un nombre par joueur passé sur le serveur, ce qui est négligeable. |
| m2 (`61d9700`) | `NoteRefusal` transmet la vraie raison et l'attente. `pendingRefusal` est vidé avant et après chaque appel. Une raison inconnue donne « Empty ». |
| m5 (`38a41d3`) | `Chest.BagCategories[entry.category] == true` : le sac de 6 est vraiment rempli dans le pire cas. |
| m6 (`b53c468`) | Les noms `PotionService` et `AuroraService` ont disparu de `src/` (`grep` vide). |
| m7 (`de3e100c`) | Un objet retiré présent dans `o` est converti en éclats une seule fois (même s'il est aussi possédé par son bit), puis retiré de `o`. Un Limited ne donne pas d'éclats. Test ajouté. |

---

## Ce qui reste à vérifier (Studio, par le Studio Director ou le Lead)
1. Corriger AN-01, puis lancer `RunAll` en Play (`MET_Sandbox`, `_DEV`) : 0 échec, et joindre les lignes `[SaveV8] Pire cas …`. Ce sont aussi CV7-02 et TC-CHEST-01, toujours ouverts.
2. Corriger AN-02 et AN-04 avant la bêta du 12/12, sinon les tableaux Économie seront faux dès le premier jour.
3. Sur la place de test publiée, avec un vrai serveur : un profil neuf qui joue 4 minutes. Vérifier les 6 étapes dans l'entonnoir d'arrivée du tableau de bord, avec un délai de quelques heures, et un départ « Left61To180s ». Une session Studio ne prouve rien ici, puisque rien n'est envoyé depuis Studio.
4. PolicyService : `PolicyRestrict(true)` puis `ChestBuy` donne « RegionRestricted ». `Policy()` sur la place publiée affiche `known = true`.
5. Radio : avec `ItemsV7On`, faire passer un profil `_DEV` neuf au palier 2. Vérifier `RadioGiftAt`, une seule ligne `[ItemsV7] … reçoit la radio`, et rien de plus après une reconnexion.
