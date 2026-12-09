# Revue de sécurité : collection v6 (catalogue, tirage, sauvegarde compacte, numéros de série, voie B, sac, annonces)

QA Engineer, 2026-12-09 · Pour : Studio Director · Branche `prototype-d3` (HEAD `13a3611`, collection v6 = commits `25fb7af` à `4813285`, fusion `b27ada2`) · Skills : `roblox-security-review`, `roblox-data`, `relecture-code-ia`, `qa-testing-workflow`.

## Périmètre et statut des preuves

Fichiers lus **en entier** : `Services/BagService`, `Services/AnnounceService`, `Services/SerialService`, `Services/RaceService`, `Utilities/BagRules`, `Utilities/SerialRules`, `Utilities/CollectionSave`, `Utilities/ChestRules`, `Utilities/CapabilityRules`, `Config/Capabilities`, `Controllers/BagController`, `Net`. Lus en partie : `Types/Network` (3 Remotes v6), `Types/Chest` (annonce, tirage, capacités), `Utilities/AlphaSave` (diff v6), `PlayerDataService` (diff v6, `SessionId`, `UpdateAsync`), `Types/PlayerData` (versions, `MigrateTo`), `Config/Catalog` (en-tête, ordre), `Config/EconomyShop` (coffres, surprises), `Config/InputActions` (contextes à HEAD), `SnowballService` (`SetEquipped`, `SetRaceRunning`, `publishState`), specs `BagRules`, `SerialRules`, `CollectionSave`, `ChestDraw`, `CapabilityRules`, `CollectionV6` (ordre figé), `RunAll`.

- **Aucun Play, aucun test exécuté par le QA.** Aucune trace d'exécution des specs v6 dans les messages de commit ni dans `docs/reports/`. Statut maximal du lot : **généré**.
- Pas de runtime Luau sur la machine (`command -v luau luau-analyze lune` : rien). Les constats viennent de la lecture et de `grep` ; les scénarios sont des **hypothèses** à rejouer.
- `Config/Capabilities` (nom d'une propriété d'Instance) : connu, en cours de correction par le Lead, non repris ici.

## Synthèse

| Gravité | Nombre | Points |
|---|---|---|
| Critique | 0 | Aucun chemin vers l'argent, l'XP ou la réputation. Aucune Remote sans débit ni schéma. Aucune chance décidée par le client. |
| Majeur | 3 | M1 retour vers un serveur d'avant la v6 : perte définitive ; M2 ajout futur à l'ordre figé : même perte, même après le schéma v19 ; M3 ordre figé protégé par 4 repères seulement |
| Mineur | 9 | m1 à m9 |

Les trois majeurs sont **latents** : aucun service n'écrit encore `owned`, `stars`, `frost` ou `diamonds` (`grep -rn "\.owned\[" src/server` : lectures seulement), `Features.Chests` et `Features.Bag` sont éteints, aucune place de production n'existe. Ce sont des **conditions d'allumage** : à fermer avant le premier écrivain de la collection, y compris une commande `MET_Debug` qui donnerait des objets.

## Points demandés : ce qui est conforme

**Remotes `BagUse` et `BagAssign` : conformes.**
- `Net` applique le débit (seau par joueur) puis le schéma sous `pcall`, avant tout handler (`Net.luau:85-96`, `:173-183`). Débits : `BagUse` 4 puis 2/s, `BagAssign` 3 puis 1/s (`Types/Network.luau:828-847`).
- Schémas exacts (`BagRules.luau:24-49`) : nombre d'arguments exact (`select("#")`), place entière finie 1..5 (NaN, ±inf, 1,5, 0, 6, chaîne, table : refusés), identifiant `^%a[%w_]*$` de 16 caractères au plus ou `""` (refuse `__index`, chaînes longues, tables).
- Contrôles serveur : drapeau, profil chargé, place ≤ taille du sac (5e place : `SlotLocked` sans sac de guide), objet **possédé** (`collection.owned`), catégorie `Gadget`, pas en course, cadence 0,4 s (`BagRules.luau:59-125`). Le rangement travaille sur une copie puis l'assigne, sans yield entre lecture et écriture (`BagService.luau:123-139`).
- Aucun service d'économie, d'XP ni de réputation requis (`BagService.luau:26-38`).

**`ServerAnnounce` : conforme.** Remote `ToClient` ; un envoi du client tombe dans le puits du serveur, compté (`Net.luau:127-136`). Un `FireAllClients` par appel accepté, une annonce par minute et par serveur, les suivantes oubliées (`AnnounceService.luau:35-56`, `BagRules.luau:167-175`). Le contenu vient du serveur : `DisplayName`, `UserId`, identifiant du catalogue vérifié, numéro. Aucun texte libre. Le client revérifie les types (`BagController.luau:98-114`). Aucun appelant à ce jour (`grep -rn "AnnounceService" src`). Voir m3.

**Compteur de série : conforme sur l'essentiel.**
- `UpdateAsync` sous `pcall`, transformation pure, rappelable plusieurs fois (`SerialService.luau:72-79`).
- Jamais remis à zéro : un enregistrement illisible annule l'écriture (`SerialRules.luau:39-66`). `n` ne décroît jamais.
- Jamais en double : la réservation par `UserId` rend le même numéro à un joueur qui redemande (`:75-79`). L'oubli des réservations au-delà de 2 000 peut sauter un numéro, jamais en créer deux.
- DataStore indisponible : le diamant reste « n° en attente » (0), jamais retiré. Nouvel essai toutes les 60 s et au chargement suivant (`SerialService.luau:80-87`, `:204-211`).
- Écriture limitée à la même session (`SessionId`) et au diamant encore en attente (`:143-152`). Store suffixé `_DEV` selon `GetStoreKind` ; en mémoire en Studio sans API.
- Quotas : `SerialMax` = 2^24 − 1 par objet ; attente de budget `UpdateAsync` limitée à 10 s. Restent m4, m5 et m6.

**`CollectionSave` : décodage défensif conforme.** Caractère hors alphabet : champ écarté et compté. Aucune boucle sans fin : chaque tour consomme des bits. Plafonds de 256 objets possédés, 16 hors ordre et 40 diamants. Étoile, givré, diamant, sac ou équipement d'un objet non possédé : écarté. Doublon dans le sac : écarté. Équipement dans le mauvais emplacement : écarté (`CollectionSave.luau:295-450`). La migration de l'ancienne liste `o` vers les bits est correcte et testée (`CollectionSave.spec` « migration »). **Le retour en arrière n'est pas protégé** : M1 et M2.

**Tirage : conforme.** Module pur. Le hasard vient d'un `Random` passé par l'appelant (`ChestRules.luau:3-4`). La pitié est lue dans le profil (`context.pity`) ; le client n'a aucune Remote vers le tirage (`ChestService` n'existe pas). La table affichée est celle du tirage (`Odds` → `Draw`, `:102-149`, `:207-263`). Le coffre de glace ne touche pas à la pitié (`:255`). Chances conformes à DEC-097 point 21 (givré 1/50, diamant 1/1 000 dès Légendaire, Config `EconomyShop.luau:173-179`). **Contrôle à exiger de `ChestService`** : `Random` du serveur, intention = genre et nombre seulement, débit ou retrait du stock avant `Apply`, `context.globe` et `secretsOwned` lus dans le profil.

**`CapabilityRules` : conforme dans la règle, non branché.** Aucun module d'économie, d'XP ni de réputation requis. Le test « PREUVE » (`CapabilityRules.spec.luau:107-168`) ferme les champs, les genres et l'API. Plafond glisse : `math.min(total, 50)`, et 0 en course (`CapabilityRules.luau:59-69`). Plafond à pied : 50 %, le ×2 du début ne se cumule pas (`:74-85`). Une capacité exige un objet possédé et équipé, et aucune ne joue en course (`:95-116`). **Mais** `GuardStep`, `RideBonusPct` et `WalkMultiplier` n'ont **aucun appelant** (`grep -rn "GuardStep\|RideBonusPct\|WalkMultiplier" src`) : la garde de vitesse n'est qu'une règle. Voir m8.

**`RaceService` : conforme.** `BeginRun` refuse quand `Features.Races` est éteint ; il est idempotent. `EndRun` est appelé au départ du joueur. Aucun cycle de `require` (`SnowballService` et `SnowmobileService` ne requièrent ni `RaceService` ni `BagService`).

**Tests : non affaiblis à la lecture.** `CollectionV5.spec` est remplacé par `CollectionV6.spec`. `LiveContracts.spec` est devenu plus strict (« seul problème restant : Provisional »). Les 5 nouvelles specs sont inscrites dans `RunAll` (`tests/unit/RunAll.luau:18-34`, `:76`). **Exécution non prouvée.**

---

## Constats majeurs

### M1 — Retour vers un serveur d'avant la v6 : perte silencieuse et définitive de la collection
- **Fichiers** :
  - `Utilities/AlphaSave.luau:532` : `o = compact.o`, qui ne contient plus que les identifiants **hors** de l'ordre figé (`CollectionSave.luau:207-212`) ;
  - `Types/PlayerData.luau:41-42` : version du schéma **inchangée** (17, ou 18 avec la courbe B) ;
  - ancien décodeur (`git show 25fb7af~1:src/shared/Utilities/AlphaSave.luau`, `decodeCollection`) : il ne lit que `o` ;
  - `CollectionSave.luau:24-26` : l'en-tête le reconnaît.
- **Scénario** :
  1. Un joueur a 20 objets, 2 diamants numérotés et un sac rempli, enregistrés par un serveur v6 (bits `b`, `dm`, `bg`).
  2. Après une publication, d'anciens serveurs tournent encore (Roblox les garde jusqu'à leur fermeture), ou la version précédente est republiée pour revenir en arrière. Le joueur rejoint un ami sur un serveur d'avant la v6.
  3. Ce serveur lit `o` = [] et ignore `b`, `st`, `fr`, `dm`, `bg`, `eq`. Comme la version du schéma est la même, il n'y a ni refus `NewerVersion` ni anomalie.
  4. À la sauvegarde suivante, il réécrit la collection sans ces champs. Objets, étoiles, givrés, diamants et numéros de série sont perdus. Le compteur garde la réservation, mais le joueur n'a plus le diamant.
- **Correctif proposé (Lead, schéma v19 déjà prévu)** :
  - passer le schéma en **v19 avant le premier écrivain** de `owned`, `stars`, `frost`, `diamonds`, `bag` ou `equip`, y compris un `MET_Debug` ;
  - v19 doit dépasser **les deux** versions courantes (17 sans la courbe B, 18 avec), et la chaîne de migration doit couvrir 17 → 19 et 18 → 19 ;
  - tests : (a) un profil v19 lu par le code v18 (`PlayerData.MigrateTo(raw, now, 18)`) donne `NewerVersion`, sans écriture ; (b) un profil v18 avec `o` complet donne v19 en bits, sans perte ; (c) idem depuis v17.

### M2 — Ajout futur à l'ordre figé : même perte, même après le schéma v19
- **Fichiers** : `CollectionSave.luau:285-292` (`countTail` : bits au-delà de l'ordre comptés puis **jetés**), `:300-310` (possédés), `:371-377` (diamant à une place inconnue), `:396-404` (sac), `:411-421` (équipement). `Config/Catalog.luau:9-11` : « ajouter À LA FIN seulement », sans changement de schéma.
- **Scénario** :
  1. La version de Noël ajoute 2 Limited aux places 114 et 115, sans changer de schéma (c'est ce que dit la règle du catalogue).
  2. Un joueur obtient la Limited 114, puis tombe sur un serveur de la version précédente (113 places).
  3. Ce serveur lit le bit 114, le compte (`sanitized`) et le jette. À la sauvegarde, la Limited disparaît. Un objet d'événement ne se regagne pas.
- **Correctif proposé (Lead), au choix** :
  - **(a) recommandé** : sauvegarder `n = #Catalog.Order` dans la collection. Au chargement, si `n > #Catalog.Order`, refuser comme `NewerVersion` (Kick, aucune écriture) ;
  - (b) conserver telles quelles les queues inconnues (bits au-delà de l'ordre dans `b`, `st` et `fr`, entrées `dm` à des places inconnues) et les réécrire au codage, comme `StationCodec` garde les genres inconnus ;
  - (c) ou décider que tout ajout à l'ordre change le schéma, et le faire vérifier par un test qui lie `#Catalog.Order` à la version.
  - Test : un profil avec des bits au-delà de l'ordre n'est jamais réécrit avec moins de bits.

### M3 — L'ordre figé n'est protégé que par 4 repères : un réordonnancement passe tous les tests
- **Fichier** : `tests/unit/CollectionV6.spec.luau:258-262` : seuls `Order[1]`, `[2]`, `[106]` et `[113]` sont fixés. Les autres contrôles (complet, unique, `Index` cohérent, `LiveChecks.Catalog`) restent vrais après un échange de deux lignes.
- **Scénario** : en rangeant le catalogue (par rareté, par ordre alphabétique) ou en insérant un objet au milieu, un agent échange les places 40 et 41. Tous les tests passent. Au chargement suivant, chaque profil sauvegardé voit ses bits pointer vers d'autres objets : possessions, étoiles, givrés, diamants **et numéros de série** passent à un autre objet. Aucune anomalie n'est comptée, car toutes les places restent valides. La corruption est silencieuse et ne se répare pas.
- **Correctif proposé (Lead)** : un test « instantané » de l'ordre entier. Soit la liste littérale des 113 identifiants dans la spec, soit une empreinte de `table.concat(Catalog.Order, ",")` comparée à une constante. Le test doit seulement permettre d'**ajouter** : les N premières places doivent rester égales à l'instantané.

---

## Constats mineurs

| # | Fichier:ligne | Problème et scénario | Correctif proposé |
|---|---|---|---|
| m1 | `BagService.luau:102-121`, `:135-137` | **Objet tenu désynchronisé après un rangement.** `Refresh` ne range l'objet tenu que si sa place devient vide. Scénario : le joueur tient la place 1 (lanceur rafale), puis range un lanceur simple ou un autre objet dans la place 1. Le serveur garde le lanceur rafale équipé (`SnowballService.SetEquipped` n'est pas rappelé), alors que le sac montre l'autre objet en main. Sans gain : l'objet est possédé. | Garder `heldItem[player]` ; dans `Refresh`, si `bag[slot] ~= heldItem`, appeler `setHeld(player, 0, nil)` (ou rééquiper). Cas à ajouter à `BagRules.spec` ou à une procédure de Play. |
| m2 | `BagService.luau:167-179`, `BagRules.luau:20` | **Aucune recharge centrale pour les objets « Instant ».** Seule la cadence de 0,4 s est vérifiée. Chaque futur handler (`Teleport`, `SpireTeleport`, `GatherTeleport`, `HandFirework`, `Balloon`…) devra appliquer lui-même `capability.cooldown`. Un oubli donnerait par exemple une téléportation toutes les 0,4 s. | `BagService` vérifie `capability.cooldown` par joueur et par objet (horloge du serveur, table de session) **avant** d'appeler le handler. Test de la règle pure. |
| m3 | `ChestRules.luau:290-292`, `SerialService.luau:150-151`, `BagRules.luau:171` | **L'annonce d'un diamant ne peut jamais partir dans le flux prévu.** `Apply` inscrit le diamant à 0, le numéro arrive plus tard (`SerialService`, asynchrone), et `CanAnnounce` refuse un numéro 0. Aucun signal ne prévient quand le numéro arrive. DEC-097 point 28.4 attend un rayon visible par tout le serveur et un numéro gravé. | `SerialService.Assigned : Signal<(Player, itemId, serial)>`, émis ligne 151 (même session). `ChestService` ou `AnnounceService` s'y abonne. À trancher (Studio Director, ui-ux) : pas d'annonce si le numéro n'arrive qu'à une session suivante. |
| m4 | `SerialRules.luau:58-59`, `SerialService.luau:84-86`, `:204-211` ; `SerialRules.luau:20` | **Un compteur illisible bloque l'objet pour toujours**, et chaque joueur concerné relance un `UpdateAsync` toutes les 60 s, avec un `warn` à chaque fois. Il n'y a ni outil de diagnostic ni procédure de réparation. Le commentaire « ≈ 40 Ko par clé » est faux : 66 à 70 Ko pour 2 000 réservations (`py -3 -I` : JSON mesuré 66 022 à 70 026 octets). Sans risque face à la limite de 4 Mo. | `warn` une fois par clé et par serveur ; attente croissante entre les essais ; `MET_Debug "Serials"` en lecture seule (`n`, réservations, diamants en attente) ; procédure de réparation écrite (DEV seulement). Corriger le commentaire. |
| m5 | `SerialService.luau:64-71`, `:204-211` | **Budget `UpdateAsync` partagé avec les sauvegardes** (`PlayerDataService.luau:206`). Après 10 s d'attente, l'appel part même si le budget est encore à 0. Rien n'arrête les demandes à la fermeture : pendant `BindToClose`, des demandes de numéro peuvent concurrencer les dernières sauvegardes. | Si le budget est encore à 0 après l'attente, renvoyer 0 (nouvel essai plus tard). Arrêter la file à la fermeture (`game:BindToClose` ou drapeau de `PlayerDataService`). |
| m6 | `SerialRules.luau:40-41` | **Une clé absente vaut un compteur neuf.** Si une clé de `MET_Serials` est supprimée (opération manuelle, demande d'effacement traitée en supprimant la clé, changement de nom du store), la numérotation reprend à 1 : les numéros en double sont déjà dans les collections. La clé contient aussi des `UserId` (donnée personnelle) : une demande d'effacement Roblox doit retirer l'identifiant de `c` et `q`, **jamais supprimer la clé**. | Écrire la règle d'exploitation dans `docs/TechnicalArchitecture.md` (Lead) : ne jamais supprimer une clé `serial_*` ; procédure d'effacement d'un `UserId`. Option : garder `n` dans une 2e clé et prendre le maximum des deux. |
| m7 | `CollectionSave.luau:207-212`, `:215-222` / `:325-331`, `:376` | **Codage et décodage n'ont pas les mêmes plafonds.** `Encode` écrit tous les identifiants hors ordre et tous les diamants ; `Decode` en garde 16 et 40, et le surplus est perdu sans bruit. Aujourd'hui, 34 objets peuvent devenir diamant (16 Légendaires, 12 Mythiques, 6 Divins ≤ 40), et aucun écrivain hors ordre n'existe. Un ajout de Légendaires ferait dépasser 40. | `LiveChecks` : nombre d'objets de rang ≥ `DiamondMinRarity` ≤ `SchemaMaxDiamonds`. `Encode` applique les mêmes plafonds que `Decode` et compte une anomalie. |
| m8 | `CapabilityRules.luau:134` ; aucun appelant | **La garde de vitesse ignore une vitesse infinie** (`measured == math.huge` donne « Ok » sans pas suspect). Une téléportation mesurée sur un `dt` presque nul passerait donc. Surtout, la garde n'est branchée nulle part : aucun service ne mesure la vitesse, et aucun bonus n'est appliqué. Aujourd'hui sans effet, puisqu'aucune capacité ne joue. | Mesure infinie ou au-dessus d'un maximum absolu : « Flag » direct. NaN : ignorée. L'appelant mesure sur un `dt` minimal. **Condition d'allumage** des capacités de vitesse : garde branchée dans le service de déplacement, et test Play d'un `WalkSpeed` modifié côté client. |
| m9 | `RaceService.luau:47`, `SnowballService.luau:338-340` | **Un seul coureur bloque les boules de tout le serveur.** C'est voulu par l'en-tête, mais un joueur qui relance des courses sans arrêt prive les 5 autres de boules. Le compteur reste fragile (ancien m3 de `security-snowball-snowmobile`), même si `EndRun` au départ couvre le cas courant. | Question de design au Studio Director : bloquer seulement les coureurs, plus une zone autour de la piste ? Sinon, un ensemble par identifiant de course. |

---

## Correctifs de l'interface (commit `d27101e`) : points de `security-snowball-snowmobile-2026-12-09.md`

| Point | Verdict | Preuve et reste à faire |
|---|---|---|
| **M4** zones sans boules | **Partiel** | Partie ui-ux faite : `Notices.StoryShowing` (`Notices.luau:334-349`, fonction ligne 337 : réplique de personnage « Voice », message de la famille « Story ») est relu à 5 Hz par `Refonte.syncDialogueBusy` (`Refonte.luau:365-376`, appelé ligne 1136) et envoie `SetBusy("Dialogue", …)`. `MarcelLine` passe bien par l'emplacement « Voice » (`MarcelLine.luau:67`). **Partie Lead absente** : `grep -rn "NoSnowTag\|StoryCharacterTag\|MET_NoSnowball\|MET_StoryCharacter" src`, hors Config, service et types : **aucun résultat**. Les volumes (intérieurs, comptoirs, files) et les personnages d'Émile, Marcel et Léa ne sont toujours pas étiquetés. TC-SNB-11 reste à rejouer. |
| **m6** une touche, deux actions | **Corrigé, avec une réserve** | Invite distincte « Monter derrière <nom> » (`SnowmobileUi.luau:202-209`), visible seulement si `boardTarget > 0` et l'interface n'est pas cachée (`SnowmobileUiRules.luau:40-43`). Réserve : quand l'invite est cachée (HUD masqué, menu ouvert), la touche fait quand même monter derrière l'ami (`SnowmobileController.luau:319-325`, inchangé). Lead : dans `RequestSummon`, ne monter derrière l'ami que si l'invite est affichée. |
| **m10** `ReducedMotionEnabled` sans `pcall` | **Corrigé** | `GadgetBag.luau:1050-1052` : sous `pcall`. L'existence de la propriété reste à vérifier dans Studio (lecture de la sortie au démarrage). |
| **m11** L2 / R2 en motoneige | **Corrigé dans le code, test absent** | `SetModifierHeld` refuse quand le sac est caché (`GadgetBag.luau:682`). `isHidden` tient compte de la balade (`Refonte.luau:1032`). `UseSlot` revérifie à chaque appui (`GadgetBag.luau:707`). Côté Lead, contextes à HEAD : `Snowmobile` priorité 2 200 avec Sink, au-dessus de `Bag` (1 700) et de `BagHold` (1 100) : L2 et R2 vont à la motoneige. **Il manque le test de conflit demandé** : `BagRules.spec` « touches » (`:119-148`) ne compare pas les priorités `Snowmobile` et `Bag`. Lead : ajouter `True(contexts.Snowmobile.priority > contexts.Bag.priority and contexts.Snowmobile.sink)`. Play manette en balade à faire. |

---

## À exiger avant d'allumer `Features.Chests` et `Features.Bag`
1. M1 (schéma v19) et M2 (garde sur la longueur de l'ordre), avec leurs tests.
2. M3 (instantané de l'ordre figé).
3. m2 (recharge centrale des objets « Instant ») avant le premier handler branché ; m8 avant toute capacité de vitesse.
4. `RunAll` exécuté dans Studio, avec sa sortie jointe au rapport du Lead : `BagRules`, `SerialRules`, `CollectionSave`, `ChestDraw`, `CapabilityRules`, `CollectionV6`, `SaveV8`.
5. Play à 2 joueurs sur `MET_Sandbox` (`_DEV`) : sac (rangement, échange, 5e place, en course), `MET_Serials_DEV` coupé (diamant en attente puis numéro au retour), annonce reçue une seule fois par les deux clients.

## Ce qui n'a pas pu être vérifié
- Tout ce qui demande Studio : exécution des specs, Play, comportement réel de `UpdateAsync` en cas de concurrence entre serveurs, limites de débit par clé (non vérifiées dans la documentation Roblox par le QA), existence de `GuiService.ReducedMotionEnabled`.
- `ChestService` n'existe pas : le flux complet coffre → diamant → numéro → annonce n'est pas testable.
- Le scénario « ancien serveur encore en ligne » (M1, M2) se rejoue seulement avec deux versions publiées sur une place de test. En local, on peut le simuler avec `PlayerData.MigrateTo` vers une version visée, après le passage en v19.
