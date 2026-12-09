# Revue argent et sauvegarde : coffres v7 (CatalogRemap, schéma v23 / v24, potions, aurore, radio, pourboire) et soirs (DEC-105)

QA Engineer, 2026-12-09 · Pour : Studio Director · Branche `worktree-agent-a4e6ab29545ed0f08`, commits `6e81e05`, `2202bba`, `af8a7a9`, `ddf8ae1`, `7545755` (base `50a0e5e`) · Skills : `roblox-security-review`, `roblox-data`, `relecture-code-ia`, `qa-testing-workflow`.

## Périmètre et statut des preuves

Lus **en entier** : `Utilities/CatalogRemap`, `Services/TipService`, `Utilities/TipRules`, `Services/CustomerSpend`, `Utilities/SpendRules`, `Services/LuckService`, `Utilities/AuroraRules`, `Utilities/PotionRules`, `Services/ItemsV7Service`, `Services/EveningService`, `Utilities/EveningRules`, `Config/Evenings`, `Controllers/EveningSkyController`, `tests/unit/CatalogRemap.spec`. Lus par le diff avec leur contexte : `Types/PlayerData` (migrations 21 -> 23, 22 -> 24, `migrationsFor`, `MigrateTo`, `reconcile`), `Types/Renown`, `Utilities/CollectionSave` (codage, décodage, `n`, nouveaux champs), `Utilities/ChestRules` (`LuckMultipliers`, `Odds`, `RollVariant`, potions), `Utilities/ChestOpenRules`, `Services/ChestService`, `Services/VisitorService` (`renownRevenue`, garde earnRate), `Utilities/EconomyRules`, `Services/EconomyService` (`IssueTipPayer`), `Services/BagService` / `Utilities/BagRules`, `Services/FeatureGate`, `Services/DebugService`, `Services/PlayerDataService` (transformation d'`UpdateAsync`), `tests/unit/SaveV8.spec`, `Evenings.spec`, `ItemsV7.spec`. Spec : `COFFRES_V7.md` §4, §7, §8, §11.2, §13, §14 ; `SOIREES.md`.

- **Aucun Play, aucune spec exécutée par le QA** (pas de runtime Luau sur la machine). Le Lead l'écrit aussi (`TechnicalArchitecture.md` : « specs non exécutées »). Statut maximal du lot : **généré**.
- Exécuté localement (ports Python des algorithmes, scripts dans le scratchpad de la session, hors dépôt) :
  - boucle `dm` de `CatalogRemap` contre le décodeur de `CollectionSave` (voir CV7-01) ;
  - tirage des soirs (`Hash32`, `Step`) sur 200 000 cycles depuis `SeedCycle`, et fréquence stationnaire exacte (chaîne de Markov) ;
  - recherche de cycles de `require` entre services.
- Exécuté localement : `py -3 -I tools/code/check_top_locals.py` (worktree) -> `OK : 544 module(s), aucun au-dessus de 180` ; `stylua --check` sur les 37 fichiers `.luau` modifiés -> aucune sortie, code 0 ; `py -3 -I tests/integration/check_field_ownership.py --root <worktree>` -> `[E2-05] OK` (ce contrôle ne couvre pas encore les champs de la collection, voir m7).
- Ordre v6 figé : `CatalogRemap.V6_ORDER` comparé à `ORDER` de `Config/Catalog.luau` au commit `50a0e5e` -> **identique** (113 identifiants, même ordre). `CatalogRemap.V6_EQUIP_SLOTS` = `EQUIP_SLOT_LIST` de `Types/Chest` à `50a0e5e` (17 emplacements, même ordre).

## Synthèse

| Gravité | Nombre | Points |
|---|---|---|
| Bloquant | 1 | CV7-01 : la migration perd le **dernier diamant** (et la dernière entrée d'historique) de presque chaque profil |
| Majeur | 2 | CV7-02 : `CatalogRemap.spec` échouera en l'état (lot jamais exécuté) ; CV7-03 : trois effets d'`ItemsV7` incomplets, préalables à l'allumage du drapeau |
| Mineur | 7 | m1 à m7 |

Points demandés **conformes à la lecture** : garde `n > 113`, pas de double conversion, masque du carnaval sans éclats, ordre crédit puis écriture du pourboire, BonusCap en centimes, plafonds du pourboire, bornes [1, 2] des facteurs, refus des potions sans coût, plafond ×2,25, aurore unique avec 20 min de calme, tirage déterministe des soirs, dérogations Studio + `_DEV`, aucune Remote nouvelle. Le lot **ne doit pas partir en production avant CV7-01** : la migration v23 / v24 tourne **quel que soit le drapeau** (`Features.luau` : « le catalogue et la sauvegarde v23 / v24 restent actifs »).

---

## Bloquant

### CV7-01 — La migration supprime le dernier diamant et la dernière entrée d'historique (`relecture-code-ia` §1, sauvegarde)

- **Fichier** : `src/shared/Utilities/CatalogRemap.luau:202` (`dm`) et `:318` (`hi`).
- **Cause** : le codage de `CollectionSave` retire les caractères nuls (« A ») de fin de chaîne (`finish`, `CollectionSave.luau` ~147-157), et son décodeur lit tant qu'il reste un bit (`bitsLeft(r) > 0`, ~514 et ~640 ; au-delà de la fin, il lit 0). `CatalogRemap` n'accepte qu'une entrée **entière** :
  ```lua
  while pos + INDEX_BITS + SERIAL_BITS - 1 <= #dm do      -- l. 202
  while pos + HISTORY_BITS - 1 <= #history do            -- l. 318
  ```
  Une entrée de diamant fait 36 bits (place 12 + numéro 24). Si le numéro est inférieur à 2^18 (262 144), ses derniers caractères sont nuls, donc retirés : la dernière entrée est plus courte que 36 bits et la boucle s'arrête **sans la lire, sans la compter** dans `dropped`. Même chose pour l'historique : la dernière entrée a presque toujours un numéro 0 et `dup`/`secret` à 0.
- **Scénario** : profil v22 de test, `BenchCastIron` possédé en diamant n° 42 (son seul diamant). Chargement par le serveur v24 : `CatalogRemap.Collection` réécrit `dm = ""`. L'objet reste possédé, mais **le diamant et son numéro disparaissent**, sans anomalie. Si le dernier diamant était sur un objet retiré, ses 1 000 éclats (`DiamondOwnedShards`) ne sont pas donnés. La dernière ouverture de coffre disparaît de l'historique. C'est contraire au critère §14 de COFFRES_V7 (« chaque objet gardé conserve … son diamant et son numéro »).
- **Preuve (exécuté localement, port Python de `PackInts` et des deux boucles)** :
  ```
  [(3, 42), (17, 7)]  chars 9  CatalogRemap lit {3: 42}  | décodeur lit {3: 42, 17: 7}
  [(3, 42)]           chars 3  CatalogRemap lit {}       | décodeur lit {3: 42}
  [(3, 4096)]         chars 5  CatalogRemap lit {}       | décodeur lit {3: 4096}
  [(3, 1048576)]      chars 6  CatalogRemap lit {3: 1048576} | décodeur lit {3: 1048576}
  historique 1 entrée : CatalogRemap en lit 0 ; 2 entrées : en lit 1
  ```
- **Correctif proposé** (lead-luau-developer), même règle que le décodeur ; `field` lit déjà 0 au-delà de la fin, et l'entrée nulle de fin déclenche le `break` existant :
  ```lua
  -- CatalogRemap.luau:202
  while pos <= #dm do
  -- CatalogRemap.luau:318
  while pos <= #history do
  ```
  Ajouter à `CatalogRemap.spec` un cas avec **un seul** diamant à petit numéro (n° 1) sur un objet gardé, et une seule entrée d'historique, puis vérifier qu'ils sont relus après `MigrateTo(…, 23)`.
- **Vérification** : `RunAll` en Play dans Studio (`MET_Sandbox`, store `_DEV`). La spec existante doit passer de l'échec (CV7-02) à la réussite.

---

## Majeurs

### CV7-02 — `CatalogRemap.spec` échouera en l'état : le lot n'a jamais tourné (`relecture-code-ia` §3)

- **Fichier** : `tests/unit/CatalogRemap.spec.luau`, test « collection : gardés à leur nouvelle place… » (`Equal(report.shards, expected, …)`).
- **Scénario** : le profil de test place le diamant de `PinFlake` (n° 7) **en dernier** dans `dm`. D'après CV7-01, `CatalogRemap` ne le lit pas. `report.shards` vaut donc `expected - 1 000` et l'assertion échoue. La spec est juste, c'est le code qui est faux. Mais cela prouve que ni `CatalogRemap.spec` ni le reste du lot (`ItemsV7.spec`, `Evenings.spec`, les 10 specs passées en v7, le pire cas de `SaveV8.spec`) n'ont été exécutés.
- **Correctif** : corriger CV7-01, puis lancer `RunAll` dans Studio et joindre la sortie (nombre de specs, 0 échec, lignes `[SaveV8] Pire cas …`). **Ne pas changer la valeur attendue de la spec.**

### CV7-03 — Trois effets d'`ItemsV7` incomplets : ne pas allumer le drapeau avant de les finir

Le drapeau `Features.ItemsV7 = false` les rend latents aujourd'hui.
1. **Thermos sans effet, charge dépensée** : `ItemsV7Service.luau:147-168` dépense la charge de `PotionSpeed`, mais `ItemsV7Service.SpeedBonus` (l. 81-87) n'est lu par aucun module (`grep SpeedBonus` : aucun appelant ; l'en-tête dit « branchement à faire »). Avec le drapeau allumé, un joueur boit un thermos, perd sa charge et n'a aucun gain de vitesse. Correctif : brancher `SpeedBonus` dans le service de mouvement, dans le plafond +50 % de `CapabilityRules`. En attendant, faire refuser `drink` pour `PotionSpeed` (`return false` : la charge reste).
2. **Pourboire non branché** : `TipService.OnVisitorHit` n'a aucun appelant (détection des visiteurs touchés « à faire »). C'est sûr, puisqu'aucun client ne peut le déclencher, mais le critère §14 « Pourboires » est non testable.
3. **Cinématique non exclue** : COFFRES_V7 §8 dit « Jamais pendant une course, **une cinématique** ». `TipService.luau:73` ne teste que `RaceService.IsRacing`. Correctif : ajouter le test de cinématique (même source que les autres services qui coupent les gains pendant une cinématique) avant `TipRules.Check`.

---

## Mineurs

- **m1 — `purpleSeen` recompté à chaque reconnexion** (`EveningService.luau:53`, `83-97`, `180-182`). `counted[player]` est effacé à `PlayerRemoving`. Un joueur qui sort et revient pendant le même soir violet gagne +1 à chaque fois : 10 reconnexions donnent le souvenir d'album « Vu 10 soirs violets » en un seul soir. C'est cosmétique (aucun argent). Correctif : garder `counted` par `UserId` sans l'effacer à la sortie. Le changement de serveur reste possible, mais il coûte un chargement à chaque fois. Sinon, sauvegarder le dernier cycle compté (≈ 12 octets).
- **m2 — Refus affichés comme « Empty »** (`BagService.luau:220`). `CupsFull`, `AtMax`, `Recharging`, `SkyResting` arrivent au client sous la forme « Empty ». COFFRES_V7 §4 demande « Le ciel se repose : encore X min » et la charge gardée. La charge est bien gardée, mais le message est faux. Correctif : permettre au gestionnaire de renvoyer `(false, raison, secondes)`, que BagService transmet (Lead + ui-ux pour le texte).
- **m3 — Radio, affiche et soir absents de deux recettes « Customer »** : `SummitService.luau:798` et le crédit `expected` de `EconomyService.luau:372` (nuit d'hôtel V1) ne passent pas par `renownRevenue`. COFFRES_V7 §7.1 dit « toute recette Customer ». L'écart est faible : à arbitrer par game-economy-designer (appliquer partout, ou corriger le texte de la spec).
- **m4 — Le cadeau du jour compte les facteurs temporaires.** Le revenu de référence de `DailyGiftService` (en-tête, l. 11) est la recette « Customer » réelle. L'affiche et le soir y entrent, alors que COFFRES_V7 §7.2 dit que les primes ne comptent pas les facteurs temporaires. Le même écart existait déjà pour la Fête et les boosts. À arbitrer par game-economy-designer, sans urgence.
- **m5 — Pire cas de `SaveV8.spec` : le sac n'est jamais rempli** (`tests/unit/SaveV8.spec.luau:828`). `table.find(Chest.BagCategories, entry.category)` est appelé sur un **dictionnaire** (`{ Gadget = true, Gear = true, Potion = true }`, `Types/Chest.luau:339`). Le résultat est toujours `nil`, donc le sac reste vide : le « sac de 6 » du critère §14 n'est pas mesuré, et le test passe quand même (test affaibli sans le vouloir). Correctif : `if Chest.BagCategories[entry.category] == true and bagged < CollectionSave.BagSlotsMax then`.
- **m6 — Noms de services qui n'existent pas dans les commentaires** : `ClientContract.luau` (bloc v7 : « Services/PotionService, AuroraService ») et `Config/Features.luau` (bloc ItemsV7 : « AuroraService, PotionService »). Le service réel est `ItemsV7Service`. Correctif : remplacer les noms (§2 de `relecture-code-ia`).
- **m7 — Objet retiré présent dans la liste `o`** : `CatalogRemap` laisse `o` inchangée, comme le demande §11.2. Mais un très vieux profil (d'avant la v6) qui porterait `"PinFlake"` dans `o` le garderait comme objet « hors ordre », sans éclats. Le cas est théorique. À noter seulement si un tel profil `_DEV` existe. Par ailleurs, je dois étendre `tests/integration/check_field_ownership.py` aux nouveaux écrivains de la collection (`potions`, `potionEnds`, `auroraNext`, `tip`, `purpleSeen`). C'est mon fichier, à faire au prochain lot QA.

---

## Contrôles conformes (lecture ; « exécuté localement » quand indiqué)

### 1. `CatalogRemap` et migrations 21 -> 23 / 22 -> 24
- `b`, `st`, `fr` : relus par place v6, réécrits à la place v7 ; étoiles sur 2 bits correctement recomposées. `bg` : 5 places v6 -> 6 places v7, objet retiré vidé et compté. `eq` : remappé **par nom** d'emplacement, emplacements de tenue écartés et comptés. `dk` : objet retiré -> 0, bits bas (épingle, base) gardés ; la lecture au-delà de la fin rend 0, donc aucune perte (contrairement à `dm` / `hi`). Album : bit 8 (= page « Tenues », 9e page) effacé ; achats du jour remis à 0.
- Garde « `n` > 113 jamais reconvertie » : `PlayerData.luau` `toCatalogV7` (n nil ou ≤ 113 seulement) ; `CatalogRemap.Collection` écrit `n = 122`. Un profil v21 écrit au commit `6e81e05` (Config v7, schéma 21, `n` = 122) n'est donc pas reconverti, ni sa collection ni son `dk`.
- Double conversion : la transformation de chargement (`PlayerDataService.luau` ~352) repart à chaque appel de l'enregistrement **stocké** (encore v21). La conversion est pure et travaille sur des copies (`table.clone`, nouvelles tables). Deux appels donnent donc le même résultat, et les éclats ne sont jamais ajoutés deux fois. Après l'écriture, la version 23 / 24 ferme le chemin de migration. `_catalogV7` n'est pas recopié par `reconcile`.
- Objets retirés : coût de l'atelier de la rareté (+ 1 doublon si givré, + 1 000 si diamant), borné à `SchemaMaxShards` (1 000 000 ; pire cas des 22 retirés ≈ 18 000). Masque du carnaval : `removedLimited`, aucun éclat. Table `REMOVED_RARITY` conforme à §1.2.
- **Pire cas `SaveV8` (hypothèse, non mesuré)** : ajouts v7 ≈ `au` 16 + `pc` 16 + `pa` 50 + `tp` 22 + `vp` 10 + sac 6 places ≈ 12 + `eq` 19 emplacements ≈ 4, soit **≈ +130 octets**. Le dernier pire cas cité dans nos rapports est 19 926 octets, ≈ 20 100 avec `g` et `w` (rapports U0A, U0B). Le nouveau pire cas serait donc ≈ 20 250 / 24 576. À confirmer par la ligne `[SaveV8] Pire cas …` de `RunAll`, après m5.

### 2. `TipService`
- Ordre : tout est calculé sur des copies (`TipRules.Check` renvoie de nouvelles tables), puis `payTip` crédite, puis la fenêtre et la session sont écrites **seulement si le crédit réussit** (l. 103-109).
- BonusCap : `StoryRules.BonusCap(EarnedCents(customer), EarnedCents(bonus))` renvoie la **marge restante en centimes**, comparée au montant en centimes (l. 95-102).
- Limites : 1 par visiteur toutes les 300 s, 6 par 60 s (session), 12 par fenêtre de 3 600 s **sauvegardée** (`tp`, décodée bornée 0..255), fenêtre ouverte au 1er pourboire, comme le dit §8. Les refus ne modifient rien.
- Forçage par un client : impossible. Il n'y a ni Remote ni appelant, et `"Tip"` est une raison réservée (`IssueTipPayer`, une seule fois). `EconomyService.Credit` public n'accepte que Customer, Refund et Debug. La raison est comptée en prime (`CountsAsBonus`).

### 3. `CustomerSpend`, `renownRevenue`, garde earnRate
- `PermanentSpendFactor` et `TempSpendFactor` sont bornés à [1, 2], et les entrées non finies sont remplacées par 1 (`EconomyRules`). Le produit appliqué à la recette est borné à ×2 (`SpendRules.Factor`), alors que le maximum réel est 1,10 × 1,20 × 1,20 = 1,584. La garde compte le facteur permanent dans R_ref et le facteur temporaire dans le boost actif (§7.2). Elle est republiée chaque seconde (`publishAttributes`).
- `renownRevenue` : `floor(min(cents × (factor or 1) × spend, Limits.MaxCents))`. Le résultat est un entier sous le plafond du solde, et le cumul en euros reste plafonné à 2^53 - 1 par `credit` (inchangé). Les drapeaux éteints donnent `spend = 1`, et la recette est alors identique à l'ancienne.

### 4. `PotionRules`
- Un refus (`UnknownPotion`, `NoCharge`, `CupsFull`, `AtMax`) renvoie `nil` **avant** la décrémentation. `drink` n'écrit rien dans ce cas, et `BagService` ne pose pas la recharge centrale (`used`) ; seul l'écart de cadence de 0,4 s est posé. Le chocolat a 2 tasses au plus, avec deux minuteurs sauvegardés (`pa`). Le multiplicateur `LuckMultipliers` = min(1 + somme / 100, 2,25) : aurore 100 + 2 tasses 50 + soir violet 75 = 225 %, plafonné à ×2,25. Les secrets ne sont pas touchés. Il n'y a jamais de givré sur une potion.

### 5. `LuckService`, `AuroraRules`, `EveningRules`
- Aurore : un seul `sky` par serveur. `CanStart` refuse pendant l'aurore et pendant 20 min de calme, et le refus ne modifie ni `au` ni `sky`. Luau n'a pas de `yield` entre le contrôle et l'écriture, donc deux joueurs ne peuvent pas lancer une aurore en même temps. La recharge de 4 h est sauvegardée (`au`, horloge absolue). La chance est lue à l'heure du tirage (`ChestService.Open`).
- Soirs (**exécuté localement**, port Python de `Hash32` et `Step`, 200 000 cycles depuis `SeedCycle`) :
  ```
  violets 35629 / 200000 = 1 sur 5.613 | tirages de base 1 sur 6.016
  deux violets de suite: 0 | plus longue série d'orangés: 8 | violets forcés: 9971
  ```
  La chaîne de Markov exacte donne 1 sur 5,60. Ce n'est pas un défaut : SOIREES §3 note déjà « Simulé : 17,8 % des soirs (1 sur 5,6) ». Le calendrier est identique sur tous les serveurs (aucun aléa, horloge du serveur). Le rejeu est borné (`MaxReplayCycles`). `SeedCycle` = 1 496 736 correspond bien au 2026-12-01 à 00:00 UTC.

### 6. `FeatureGate` et MET_Debug
- `Potion` exige `OverridesAllowed()` (Studio et store `_DEV` ou en mémoire) **et** la dérogation `ItemsV7On`. `AuroraReset` et `Evening` exigent `OverridesAllowed()`. `ItemsV7On` et `EveningsOn` passent par `SetOverride`, qui refuse hors de ces conditions. `AnyOverride` revérifie `OverridesAllowed()`. Hors Studio, aucune dérogation n'a d'effet.

### 7. Remotes
- **Aucune Remote nouvelle**. `BagUse` garde son schéma (`IsUseRequest` : une place entière dans 1..6) et ses limites (seau à jetons, `UseGap`, place ≤ `BagSize`, course, motoneige). Seules les catégories utilisables changent (Gadget, Gear, Potion). `ChestState` renvoie maintenant les chances exactes en millionièmes, calculées par le serveur.
- Aucun cycle de `require` entre les nouveaux services (exécuté localement).

## Ce qui reste à vérifier (Studio, par le Studio Director ou le Lead)
1. `RunAll` en Play (`MET_Sandbox`, `_DEV`) après CV7-01 et m5 : 0 échec, et les lignes `[SaveV8] Pire cas …` à joindre.
2. Migration réelle d'un profil `_DEV` v22 avec au moins un diamant : `MET_Debug` avant et après, diamant et numéro conservés, anomalie `catalogV7` journalisée une fois.
3. Avant d'allumer `ItemsV7` : CV7-03, puis les critères §14 en Play à 2 joueurs (2e aurore refusée, charge gardée ; 3e tasse refusée ; pourboires 12 / h après reconnexion).
