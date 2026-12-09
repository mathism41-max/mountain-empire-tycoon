# Revue de sécurité et de sauvegarde : schéma v19/v20, ouverture des coffres, rayon, dérogations Studio

QA Engineer, 2026-12-09 · Pour : Studio Director · Branche `worktree-agent-a4b4c33edc7ff7145` (commits `a90dfa6`, `39cde91`, `31ab8d5`, `1cc9e1a`, `f1799c9`, doc `577ee8e`, au-dessus de `9a03e20`) · Skills : `roblox-security-review`, `roblox-data`, `relecture-code-ia`, `qa-testing-workflow`.

## Périmètre et statut des preuves

Lus **en entier** : `Services/ChestService`, `Utilities/ChestOpenRules`, `Services/FeatureGate`, `Services/CollectionDebug`, `Controllers/ChestController`, `Services/GadgetEffectService`, `tests/unit/SaveV19.spec`, `tests/unit/ChestOpen.spec`. Lus par le diff, avec le contexte utile : `Types/PlayerData` (versions, `migrationsFor`, `RunMigrations`, `MigrateTo`), `Types/Renown`, `Utilities/RenownRules` (`MaxCentsFor`, `Decode`, `Restore`), `Utilities/CollectionSave` (historique, `n`, plafonds), `Utilities/AlphaSave`, `Services/SerialService`, `Services/BagService`, `Utilities/BagRules`, `Utilities/CapabilityRules`, `Types/Network`, `Utilities/LiveRequests`, `Services/AlphaGateService`, `Services/DebugService`, `Types/Chest`, `Utilities/ChestRules` (`Draw`, `Apply`, `Odds`), `Net` (puits des Remotes `ToClient`), `Guard`, `PlayerDataService` (`CanResetProfile`, chargement), `Settings`, et les 20 specs modifiées.

- **Aucun Play, aucune spec exécutée par le QA** (pas de runtime Luau sur la machine ; les commits disent eux-mêmes « RunAll à lancer dans Studio »). Statut maximal du lot : **généré**.
- Exécuté localement : `py -3 -I tests/integration/check_field_ownership.py --root <worktree>` → avant correctif : `ECHEC : 1 ecriture` (`ChestService.luau:184 collection.stars`, faux positif) ; après correctif du script : `auto-test : 24 ecritures detectees, 14 non-ecritures ignorees` … `exit=0`. Même résultat sur `prototype-d3`.
- Exécuté localement : `py -3 -I tools/code/check_top_locals.py` (worktree) → `OK : 478 module(s), aucun au-dessus de 180`.

## Synthèse

| Gravité | Nombre | Points |
|---|---|---|
| Bloquant | 0 | Aucun chemin client vers le tirage, l'argent, l'XP ou la réputation ; aucune Remote sans débit ni schéma ; aucune vente en Robux. |
| Majeur | 2 | CH-1 `ChestRig` non borné au store de test ; M3 (rapport précédent) toujours ouvert alors que le premier écrivain de la collection existe |
| Mineur | 11 | m1 à m11 |

Le lot est **conforme sur les 5 points demandés**, sous réserve de l'exécution de `RunAll` (dont le pire cas de `SaveV8.spec`) et des 2 majeurs, qui sont **latents** : `Features.Chests` est éteint, et la dérogation n'existe qu'en Studio sur un store de test.

---

## 1. Sauvegarde v19 : **conforme (lecture), non exécutée**

| Contrôle | Verdict | Preuve |
|---|---|---|
| Chaîne 17 → 19 | Conforme | `PlayerData.luau` `migrationsFor` : cible 19 → `list[17] = migrateV17ToV19` (version seule). Test `SaveV19.spec:107-131` (objets, diamants et numéros gardés, `dropped = 0`, aucune correction, argent inchangé). |
| Chaîne 17 → 19 → 20 | Conforme | Cible 20 → `list[17] = migrateV17ToV19`, `list[19] = migrateToCurveB(…, 20)`. La copie `rn.b` garde la version 19. Test `:139-155` (restauration → v19, argent d'origine). |
| Chaîne 18 → 20 | Conforme | `list[18] = migrateV18ToV20` (version seule, `rn` gardé, aucune 2e conversion). Test `:157-166` (solde v18 identique, `rn.b.version = 17`). |
| Chaîne 19 → 20 | Conforme | `migrateToCurveB` refuse un enregistrement qui porte déjà `rn` (`error` → `MigrationFailed`). Test `:167-172`. La préservation de la collection en 19 → 20 n'est vérifiée que par le chemin 17 → 19 → 20 (voir m9). |
| `RunMigrations` | Conforme | Une étape doit avancer (`> fromVersion`) sans dépasser la cible, version entière (`PlayerData.luau` `RunMigrations`). Test `:259-279`. |
| Refus `NewerVersion` | Conforme | `version > targetVersion` → `NewerVersion` ; profil de la courbe B (18, 20) lu par une cible sans courbe B → `NewerVersion` (`MigrateTo`, garde `Renown.IsCurveB`). `PlayerDataService` : `data == nil` → `return nil` dans l'`UpdateAsync` (aucune écriture), puis Kick. Un serveur d'avant la branche (code `9a03e20`, cible 17) refuse 19 et 20 par `version > targetVersion`. Tests `:83-105`. |
| Refus quand `n` dépasse l'ordre | Conforme | `CollectionSave.IsNewerOrder(migrated.collection)` après les migrations, avant `reconcile` → `NewerVersion`. `n` absent, négatif, NaN ou non numérique → ignoré (profils d'avant v19). Test `:175-194`. Limite : `n` protège les **ajouts** à l'ordre, pas un **réordonnancement** (M3). |
| Aucune perte d'un profil v18 réel | Conforme, avec une réserve | Cible 20 : v18 → v20 sans toucher à `rn` ni à l'argent. Cible 19 (aujourd'hui) : un v18 est **refusé** (Kick, aucune écriture), pas perdu. Réserve : tout profil v18 du store `_DEV` (bascule testée en Studio) ne pourra plus se charger tant que `EconomyRenown.Enabled` reste faux. C'est voulu (`PlayerData.luau` en-tête), mais à savoir avant un Play. |
| Toutes les comparaisons de version | Conforme | `grep` des comparaisons de `schemaVersion` dans `src/` : toutes passent par `Renown.IsCurveB` (`reconcile`, `Default`, `MigrateTo`, `MaxCentsFor`, `Restore`, `RenownDryRun`). Plus aucun `>= 18` qui traiterait 19 comme la courbe B. |
| Plafonds à l'écriture (m7) | Conforme, comptage non branché | `CollectionSave.Encode` : hors ordre ≤ 16, diamants ≤ 40, historique ≤ 20, étoiles 0..3, numéro ≤ 2^24 − 1, `at` sur 32 bits. `LiveChecks.Catalog` : objets éligibles au diamant ≤ `SchemaMaxDiamonds`. `EncodeDropped` n'a **aucun appelant** dans `src/` (m3). |
| Pire cas < 24 576 octets | **Non mesuré** | `SaveV8.spec:853-866` remplit l'historique au maximum (20 × 74 bits, numéro maximal) et garde les assertions du budget v18/v20 (`:1089-1099`), mais **rien n'a été exécuté**. Estimation QA : `,"hi":"…"` = 247 caractères, soit 255 octets, et `,"n":256` = 8 octets. Sur la dernière estimation v18 de `TechnicalArchitecture.md` (≈ 22 100, places 114 à 256 comprises), on arrive à environ **22 370 octets** ; avec le `g` des missions (U0B-05, hors `SaveV8`) à environ **22 540 octets**, soit une marge d'environ 2 000 octets. **Hypothèse** à confirmer par `RunAll`. |

## 2. `ChestService` : **conforme, avec CH-1**

| Contrôle | Verdict | Preuve |
|---|---|---|
| Tirage décidé par le serveur | Conforme | Le client n'envoie que `(kind, count)` (`ChestController.luau:170-176`). `Random.new()` du serveur (`ChestService.luau:62`). Pitié, `owned`, éclats, sac et historique sont lus dans le profil (`:152-174`). Chances = `ChestRules.Odds`, la même table que l'affichage. |
| Pas de yield entre lecture et écriture | Conforme | `Open` lit le profil (`:148-155`), `ChestOpenRules.Batch` est pur et sans yield (copies : `ChestRules.Apply` clone `owned/stars/frost/diamonds`, `PushHistory` et `autoBag` clonent, `nextPity` clone), puis tout est écrit d'un coup (`:180-191`) avant le premier envoi réseau (`:196`). Une erreur pendant `Batch` laisse le profil intact. `SerialService.Assigned` → `onAssigned` (`:307-318`) remplace l'historique par une copie, sans yield : pas de perte d'écriture croisée. Ni doublon d'objet, ni doublon de coffre. |
| Réserve des coffres | Conforme | `count = min(clamp(floor(count), 1, 10), stock)` (`ChestOpenRules.luau:194-195`). Réserve écrite = `stock − opened` (`ChestService.luau:180`). Réserve vide → rien n'est écrit. |
| Plafond des éclats | Conforme, avec m6 | `Apply` refuse si `shards + gain > 1 000 000` → le lot s'arrête **avant** ce coffre, qui reste en réserve (`ChestOpenRules.luau:206-209`). Premier coffre refusé : `"Cap"`, rien n'est écrit (`ChestService.luau:175-178`). Test `ChestOpen.spec:93-103`. |
| Limite de débit | Conforme | `ChestOpenKind` : seau de 2 jetons, 0,5 par seconde (`Types/Network.luau:701-706`), appliqué par `Net` avant le schéma et le handler. |
| `count` 1..10 et type de `kind` | Conforme | `LiveRequests.Validators.ChestOpenKind` : 1 argument (genre) ou 2 (genre, `Guard.Integer(1, 10)` : NaN, ±inf, 1,5, 0, 11, chaîne et booléen refusés) ; `Guard.OneOf(kind, Chest.ChestKinds)` (table ou nil refusés). 3 arguments refusés. Test `ChestOpen.spec:193-202`. |
| Jamais vendus en Robux | Conforme | `grep -rni "robux|productId|gamepass|PromptPurchase|MarketplaceService|ProcessReceipt" src` : aucun code. `ChestService` ne requiert aucun service d'argent (D11). `ChestBuy` (euros du jeu) reste refusé par `AlphaGateService` (absent de `WIRED_ELSEWHERE`). |
| `ChestRig` réservé à Studio | Conforme pour Studio, **non conforme à DEC-097 point 30** | `SetRig` refuse hors Studio (`:288-294`) et `Open` ignore `rig` hors Studio (`:173`). Mais aucun contrôle du store de test : voir **CH-1**. |

## 3. Remotes `RarityBeam` et `ChestResult` : **conformes**

- Les deux sont `ToClient` (`Types/Network.luau`, entrées `ChestResult`, `ChestState`, `RarityBeam`). Un `FireServer` d'un client tombe dans le puits de `Net` (rejet compté `"direction"`, aucun handler).
- Seul émetteur : `ChestService`, **après** l'écriture d'un lot réel. `ChestResult` part au seul joueur qui ouvre (`:196`). `RarityBeam` part aux **autres** joueurs pour un Légendaire ou mieux (`:131-135`), ou à **tous** pour un diamant givré (`:123-129`). Le contenu vient du serveur : `UserId`, rareté du catalogue, délai, position de la vallée.
- Cadence bornée par la réserve du joueur et par le débit de `ChestOpenKind` : au plus un rayon toutes les 2 s par joueur. Le client revérifie les types et borne le délai à 0..10 s (`ChestController.luau:146-168`).
- Un client ne peut donc pas faire envoyer un rayon ou un résultat aux autres sans ouvrir de vrais coffres.

## 4. `FeatureGate` et dérogations Studio : **conformes**

- `OverridesAllowed()` = `RunService:IsStudio()` **et** `PlayerDataService.CanResetProfile()`, qui revérifie Studio et exige un store en mémoire ou suffixé `_DEV` (`FeatureGate.luau:49-51`, `PlayerDataService.luau:864-874`).
- `IsOn` revérifie `OverridesAllowed()` à **chaque** appel, pas seulement à la pose (`:58-66`). Hors Studio, le résultat est exactement le drapeau de la Config.
- Dérogations par joueur, en mémoire, jamais sauvegardées, effacées au départ (`:78-85`). Aucune Remote.
- La seule entrée est `MET_Debug`, une `BindableFunction` créée seulement en Studio (`DebugService.Init`), et un client ne peut pas l'appeler.
- `SerialService.Start` et `BagService.Start` se branchent en Studio même drapeau éteint, mais chaque action revérifie `enabled(player)` (`SerialService.Request`, `BagService` handlers). Sur le place publié ouvert dans Studio (store de production), aucune dérogation n'est possible.

## 5. Tests affaiblis, valeurs en dur : **aucun test affaibli**

- Les 14 specs qui passent de 17 à 19 suivent le changement de version décidé (DEC-097 point 29). Aucune assertion n'est retirée (`git diff 9a03e20..HEAD -- tests/unit`, lignes `-` : seulement des valeurs de version ; `SaveV8.spec` ajoute l'historique au pire cas et vise la version 20). Le changement de `CapabilityRules.spec` (vitesse infinie → `"Flag"`) est celui demandé par le QA (ancien m8). `Settings.spec` est durci (format 2 relu, section `chests` obligatoire).
- `ChestOpen.spec` et `SaveV19.spec` sont inscrits dans `EXPECTED_SPECS` (`RunAll.luau`).
- Valeurs en dur : voir m4, m5 et m7.

---

## Défauts

### Majeurs

**CH-1 — `ChestRig` n'exige pas un store de test : diamant forcé possible sur un profil de production** (§4 relecture, règle DEC-097 point 30)
- **Fichiers** : `src/server/Services/ChestService.luau:288-294` (`SetRig` : `if not IS_STUDIO`), `:173` (`rig = if IS_STUDIO then rig else nil`), `:332-333` (la Remote consomme `rigs[player]`) ; `CollectionDebug.luau:197-211`.
- **Scénario** (après l'allumage de `Features.Chests`) : le créateur ouvre le place **publié** dans Studio avec l'accès aux API, donc `MET_PlayerData` de production. Il lance `ChestRig DiamondFrost`, puis ouvre un coffre. `enabled()` est vrai par la Config, et le tirage est refait jusqu'à un diamant. Le résultat est écrit dans un profil de production, et un **vrai numéro** est réservé dans `MET_Serials` de production. Les numéros de série perdent leur équité (« n° 1 » obtenu par une commande), et c'est irréversible (m6 du rapport précédent : on ne supprime jamais une clé `serial_*`).
- **Correctif proposé (Lead)** : `SetRig` → `if not FeatureGate.OverridesAllowed() then return false end` ; `:173` → `rig = if FeatureGate.OverridesAllowed() then rig else nil`. Même règle que `GiveChests`, `GiveItem`, `Shards` et `ChestPity`.
- **Test** : procédure en Studio sur un store autre que `_DEV` (ou `CanResetProfile` simulé faux) : `ChestRig DiamondFrost` → `ok = false`.

**M3 (rapport `security-collection-v6-2026-12-09.md`) — toujours ouvert**
- `tests/unit/CollectionV6.spec.luau:258-262` ne fixe toujours que 4 places de l'ordre figé (aucun commit de la branche ne touche ce fichier). `n` (M2) ne détecte pas un **échange** de deux places. Or `ChestService` est maintenant le premier écrivain de `owned`, `stars`, `frost` et `diamonds` : un réordonnancement ferait passer les objets et les numéros de série d'un objet à un autre, sans aucune anomalie.
- **Condition d'allumage** de `Features.Chests` : test « instantané » de l'ordre entier (liste ou empreinte, ajout seulement en fin).

### Mineurs

| # | Fichier:ligne | Problème et scénario | Correctif proposé |
|---|---|---|---|
| m1 | `ChestOpenRules.luau:69`, `:151-156` | **`ChestRig` peut figer le serveur de Studio.** Jusqu'à 200 000 tirages **par coffre**, 10 coffres par lot, le tout dans le même pas. Pour un diamant dans un coffre en pin (Légendaire rare), on compte de l'ordre de 10^5 tirages par coffre, donc environ 10^6 par lot : risque de dépasser le délai du script. L'erreur arrive avant l'écriture (aucune corruption), mais la commande échoue. | Forcer d'abord la rareté (tirage dans le groupe ≥ `DiamondMinRarity`) puis la variante, ou limiter le forçage au 1er coffre du lot. |
| m2 | `ChestService.luau:177` | **Réserve vide renvoyée comme `"Invalid"`**, alors que `Types/Chest` documente `"NoStock"`. Le client ne peut pas dire « plus de coffres de ce genre ». | `if batch.stopped == "Empty" then "NoStock"`. |
| m3 | `CollectionSave.luau:323` | **`EncodeDropped` n'a aucun appelant** dans `src/`. Le surplus écarté au codage (m7 de la revue précédente : « surplus compté ») n'est compté nulle part en jeu. | L'appeler dans `PlayerData.Encode` (ou `PlayerDataService`) et l'ajouter à l'anomalie `stationDropped`, ou à une nouvelle anomalie `collectionDropped`. |
| m4 | `ChestService.luau:58` | **Délai du rayon en dur (2,5 s)**, alors que la spec (`OUVERTURE_COFFRE.md` §12.4) dit `ChestOpeningRules.WorldPlan(rareté).total`. Un Divin a une scène plus longue : le rayon des autres apparaît avant la fin de la scène. | Durée par rareté dans `Config` (partagée avec `ChestOpeningRules`), ou passer la rareté au client et calculer le délai chez lui. |
| m5 | `ChestController.luau:40`, `:174` ; `LiveRequests.luau:18` ; `CollectionDebug.luau:225` | **Doublons** : `CHEST_KINDS` recopié côté client (au lieu de `Chest.ChestKinds`) ; le nombre 10 écrit 4 fois (au lieu de `ChestOpenRules.MaxBatch`). Un 5e genre ou un lot de 20 casserait en silence. | Requérir `Types/Chest` et `ChestOpenRules.MaxBatch`, ou ajouter un test qui lie `LiveRequests` à `MaxBatch`. |
| m6 | `ChestOpenRules.luau:206-209` | **Au plafond des éclats, les doublons deviennent des relances gratuites.** Un tirage refusé ne consomme ni le coffre ni la pitié, et le joueur relance jusqu'à obtenir un objet **neuf**. Aujourd'hui, c'est théorique (1 000 000 d'éclats). | Décision de design (game-economy-designer) : au plafond, éclats écrêtés (perdus) plutôt que refus, ou ouverture refusée dès `shards > plafond − gain maximal`. |
| m7 | `CollectionSave.luau:79` | **Genre du coffre sur 2 bits** : 4 genres exactement (`Pine`, `Alpine`, `Summit`, `Glow`). Un 5e genre (coffre de Noël, de glace) serait écrit modulo 4, ou écarté sans bruit. | Test : `#Chest.ChestKindList <= 2 ^ HISTORY_KIND_BITS` (`SaveV19.spec`), ou 3 bits tout de suite. |
| m8 | `ChestService.luau:195` | **Lot arrêté par le plafond non signalé** : `OpenPayload` ne porte pas `stopped`. Le joueur demande 10 coffres, en reçoit 4, et rien ne dit pourquoi. | Ajouter `stopped` à `OpenPayload` (ui-ux : message « Tes éclats sont au maximum »). |
| m9 | `SaveV19.spec:91-92`, `:219-226` | **Trous de test** : (a) 19 → 20 ne vérifie que la réussite, pas la collection ; (b) l'aller-retour de l'historique ne vérifie ni `serial` ni `secret` (tous à 0 et à faux) ; (c) aucun test du chemin serveur `ChestService.Open` (réserve décomptée et écrite, refus `"Cap"` sans écriture). | Ajouter les assertions (a) et (b). Pour (c), suivre la procédure TC-CHEST-01 ci-dessous. |
| m10 | `PlayerData.luau:253`, `:1326` ; `FeatureGate.luau:8-9` | **Code annoncé mais absent** : la commande `MET_Debug « SchemaProbe »` n'existe pas (`grep -rn SchemaProbe src` : commentaires seulement). La dérogation `"Renown"` n'a **aucun lecteur** (`grep FeatureGate.IsOn src` : `Chests` et `Bag` seulement), donc `RenownOn` ne fait rien. | Retirer les mentions, ou écrire `SchemaProbe` (lecture seule) et brancher le lecteur de `Renown` au lot B7. |
| m11 | `RenownRules.luau:337` | **Restauration d'un v20 issu d'un v18 → profil v17.** `out.schemaVersion = backup.version` (17), et un v17 n'est **pas** refusé par un serveur d'avant la v19 : la protection M1 tombe pour ce profil restauré. Procédure manuelle et rare. | Après la restauration, version = `max(backup.version, 19)` (19 = économie d'avant la courbe B, collection protégée). Test dans `SaveV19.spec`. |

---

## Procédures à faire exécuter (Studio, place `MET_Sandbox`, store `_DEV`)

- **TC-CHEST-01** : `RunAll` ; joindre la sortie (`ChestOpen`, `SaveV19`, `SaveV8` avec les lignes `[SaveV8] Pire cas v18 …` imprimées, à comparer aux 24 576 octets).
- **TC-CHEST-02** : `ChestsOn` ; `GiveChests Glow 3` ; `ChestOpen Glow 10` → `opened = 3` ; `Collection` → réserve `Glow = 0`, historique `+3` ; un 2e `ChestOpen Glow` → refus. Puis `Shards 1000000` ; `GiveChests Pine 5` ; ouvrir jusqu'à un doublon → `"Cap"`, réserve inchangée.
- **TC-CHEST-03** (2 joueurs) : `ChestRig DiamondFrost` ; `ChestOpen Glow 1` → rayon chez les deux clients, annonce « n° X » une fois. Puis `SerialsOffline true` → diamant « n° en attente » ; `SerialsOffline false` ; `SerialRetry` → numéro, puis annonce.
- **TC-CHEST-04** : depuis la barre de commande **client**, `FireServer` de `ChestOpenKind` avec `("Pine", 11)`, `("Pine", 0/0)`, `({}, 1)`, et 20 envois rapides → aucun effet, rejets `invalid` et `rate` comptés (`Net.GetRejections`). `FireServer` sur `RarityBeam` et `ChestResult` → rejet `direction`, rien chez l'autre client.
- **TC-CHEST-05** (CH-1, après correctif) : sur un store qui n'est pas `_DEV`, `ChestRig DiamondFrost` → `ok = false`.

## Ce qui n'a pas pu être vérifié

- Tout ce qui demande Studio : specs, Play, taille réelle du pire cas, ordre d'arrivée de `ChestResult` puis `ChestState` chez le client, rendu des rayons, effets de `GadgetEffectService`.
- Valeur de `RunService:IsStudio()` sur un serveur de Team Test (non vérifiée dans la doc par le QA). `CanResetProfile` exige de toute façon un store `_DEV` ou en mémoire.
- Le scénario « ancien serveur encore en ligne » ne se rejoue qu'avec deux versions publiées sur une place de test. En local, il est seulement simulé par `MigrateTo(…, 17 | 18)` (tests écrits, non exécutés).
