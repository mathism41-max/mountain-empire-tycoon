# QA : préparation du jalon « coffres, sac, plans d'Émile, quartiers » (Play à 2 joueurs, puis PS5)

QA Engineer, 2026-12-09 · Pour : Studio Director, puis Lead Luau Developer (et ui-ux pour J5) · Branche `prototype-d3`, HEAD `ba11101`. La branche du Lead `b2f7587` (5 commits) n'est pas encore fusionnée.

Procédure : `tests/manual/JALON_COFFRES_PLANS_2_JOUEURS.md`. Elle contient **55 cas nouveaux**, plus les 26 cas de `BOULES_MOTONEIGE_2_JOUEURS.md` à rejouer.

## Résultat en une phrase

**Aucun cas du jalon ne peut être déroulé aujourd'hui**, sauf la sonde de performance des 40 maisons (mode B) et les cas boules et motoneige. Ces derniers seront jouables dès la fusion de la branche du Lead.

Ce qui manque :
- côté serveur : il n'existe ni `ChestService`, ni modèles de station, ni service des quartiers ;
- côté interface : tout est généré (ui-ux), mais rien n'est branché.

## Ce qui a été vérifié (lecture et commandes, aucun Play)

| Vérification | Commande ou lecture | Résultat |
|---|---|---|
| Service des coffres | `grep -rn "ChestOpening.Play\|ChestPicker.SetHandler\|ChestPicker.SetData" src` hors `src/client/UI` | aucun appelant : `ChestService` n'existe pas |
| Contrat d'ouverture multiple | `Utilities/LiveRequests.luau:29-31` | `ChestOpenKind` n'accepte qu'**un** argument (`kind`) ; l'interface envoie `(kind, count)` (`OUVERTURE_COFFRE.md` §12.2) |
| Modèles de station | `grep -rn "ModelAdopt\|DecorSet\|DecorAuto\|StationModels" src` | seulement dans `src/client/UI` (contrat provisoire) ; aucune Config, Remote ni service |
| Menu Construire | `GuidedBuildController.luau:92` | encore « Bâtir · Pistes · Décor » |
| Quartiers | `grep -rni quarter src/server` (HEAD : rien) ; `git grep quarter b2f7587` | facteur (1 + Q / 100) dans `RenownTier` et attribut `RenownQuarterPct` sur la branche du Lead ; **aucun code ne pose les maisons** ni n'émet `QuarterOpened` |
| Courbe B | `Config/EconomyRenown.luau:61` | `Enabled = false` : les paliers 6 à 10, donc les quartiers, n'existent pas en jeu |
| Annonce du diamant | `grep -rn "AnnounceService\." src` ; `grep -rn "Assigned" SerialService` | `AnnounceService` sans appelant ; aucun signal quand le numéro arrive (m3 de la revue v6) |
| Rayon vu par les autres | `grep -rn "RarityBeam.Show" src` | appelé seulement par le client qui ouvre ; aucune Remote serveur → clients |
| Effets du sac | `BagService.luau:167-173` ; `git grep RegisterUse b2f7587` | aucun appel à `RegisterUse` : tout objet « Instant » répond `Unavailable` |
| Commandes `MET_Debug` | liste `COMMANDS.*` de `DebugService` (HEAD et `b2f7587`) | rien pour la collection, les coffres, le sac, les séries, les modèles ni les quartiers |
| Specs inscrites | `tests/unit/RunAll.luau` | `ChestOpening.spec` inscrite ; **`BuildMenu.spec` absente** (HEAD et `b2f7587`) |
| Assets | `import-coffres-2026-12-09.md` (v388), `import-quarter-houses-2026-12-09.md` (v384) | 4 coffres et 20 maisons importés et rangés (`MET_Assets.Chests`, `MET_Assets.Village.Quarters`) |
| Contrôle statique E2-05 | `py -I tests/integration/check_field_ownership.py` | **code 1 à l'arrivée** : 6 écritures signalées, toutes des faux positifs vérifiés (voir « Corrigé par le QA ») ; **code 0** après correction |

---

## Manques bloquants (sans eux, le jalon ne commence pas)

| # | Manque | Où | Ce qu'il faut (proposition) | Cas bloqués |
|---|---|---|---|---|
| **B1** | Branche du Lead non fusionnée : correctifs boules et motoneige M1 à M5, m9, place passager, quartiers dans `RenownTier`, `ItemCapabilities`, `CatalogOrder.spec`, commandes `SnowballsOn`, `RaceSim`, `SnowmobileSeat`… | `b2f7587` → `prototype-d3` | fusion, puis `RunAll` dans Studio | section F, TC-COF-10, TC-SAC-04 et 05, TC-PLAN-03, TC-QUA-01 |
| **B2** | Schéma **v19** et garde sur la longueur de l'ordre figé (DEC-097 point 29 ; M1 et M2 de la revue v6) : à faire **avant** tout écrivain de la collection, y compris `MET_Debug` | `Types/PlayerData`, `Utilities/AlphaSave`, `CollectionSave` | v19 au-dessus de 17 **et** de 18 ; chaînes de migration 17 → 19 et 18 → 19 ; `n = #Catalog.Order` sauvegardé, chargement refusé si `n` est plus grand ; tests (a) à (c) de la revue v6 | toutes les sections A à D et G |
| **B3** | `ChestService` absent : stock, tirage serveur, écriture, numéro de série, renvoi des résultats | `src/server/Services/ChestService.luau` (nouveau) ; branchement client | handler `ChestOpenKind` : `Random` du serveur ; stock décompté **avant** `ChestRules.Apply`, sans yield ; `context.globe` et `secretsOwned` lus dans le profil ; `SerialService.Request` pour chaque diamant ; Remote **`ChestResult`** (serveur → client) qui appelle `ChestOpening.Play({ kind, results, pityCounters })` ; `ChestPicker.SetData` / `SetHandler` / `ChestHistory.SetData` à chaque changement | sections A et B, TC-SAC-03, TC-SAV-02, section H |
| **B4** | Contrat d'ouverture multiple : `ChestOpenKind(kind)` ne prend pas `count` | `LiveRequests.luau:29-31`, `Types/Network` (description), `Types/Chest` | `ChestOpenKind(kind, count)`, `count` entier de 1 à 10, borné par le stock du serveur. **Décision à noter** (Lead) : `count` > stock → refus `NoStock`, ou ouverture de ce qui reste (TC-COF-11 vérifie le choix retenu) | TC-COF-03, 08, 11, TC-PERF-02 |
| **B5** | Le diamant n'est vu par personne d'autre : pas de signal quand le numéro arrive, pas d'appel à l'annonce, pas de Remote de rayon | `SerialService` (ligne de l'écriture du numéro), `AnnounceService`, `Types/Network` | `SerialService.Assigned : Signal<(Player, itemId, serial)>` → `AnnounceService` (une annonce par objet, même à la session suivante, point 29) ; Remote **`RarityBeam`** (serveur → clients) : joueurs proches selon la portée de `OUVERTURE_COFFRE.md` §6, sans l'auteur ; diamant : tous les clients, auteur compris | TC-COF-05, 06, TC-SER-02, 03 |
| **B6** | Modèles de station : rien côté serveur | `Types` (`StationModelSpec`, `DecorSlotType`), `Config/StationModels` (depuis `assets/plans/station_models/*.luau`), `ConstructionService`, `PlayerData` (`md`, `mu`, `dk` et migration §7), `GuidedBuildController` (3 onglets) | contrat de `CONSTRUIRE_MODELES.md` §6 remplacé par les types du Lead ; Remotes `BuildKind`, `ModelAdopt`, `DecorSet`, `DecorClear`, `DecorAuto`, `DecorAutoPreview` ; branchements du §7 | section D, TC-QUA-05, TC-SAV-01, TC-PERF-03 |
| **B7** | Quartiers : rien ne pose les 8 maisons, aucun événement `QuarterOpened`, pas de bascule proche / lointaine. Les paliers 6 à 10 exigent `EconomyRenown.Enabled = true` | nouveau service (ou `ProgressService`), `Types/Refonte.ProgressEvent` | sortie des 8 maisons à l'achat de l'ouvreur (3 s) ; quartiers déjà debout au chargement ; `ProgressEvent { kind = "QuarterOpened", tier }` ; versions `_Far` au-delà d'environ 60 m. **Décision du Studio Director** : allumer la courbe B sur la place de test (profils `_DEV` seulement ; DEC-093 point 4 pour le publié), ou prévoir une dérogation Studio | section E, TC-PERF-01 (mode A) |
| **B8** | Aucune commande `MET_Debug` pour la collection : un diamant (1 sur 1 000 dès Légendaire) ou un doublon précis ne se teste pas en Play | `DebugService` | `Collection`, `GiveChests`, `GiveItem`, `Shards`, `ChestPity`, **`ChestRig`** (impose le prochain tirage, une fois, Studio et `_DEV` seulement, refusé sinon), `ChestOpen` (VRAIE Remote). Signatures : tableau des commandes de la procédure. **À faire après B2** (ce sont des écrivains de la collection) | sections A, B, C, G et H |
| **B9** | Pas de dérogation Studio pour `Features.Chests` et `Features.Bag` | `DebugService`, `BagService`, `ChestService`, `SerialService` | `ChestsOn` et `BagOn`, sur le modèle de `SnowballsOn` (branche du Lead). Sinon : drapeaux mis à `true` en local, jamais committés (préparation, point 7) | sections A à C, H |
| **B10** | Le compteur de série ne peut être ni lu ni coupé dans un test | `SerialService`, `DebugService` | `Serials [objet]` en lecture (`n`, réservations, diamants en attente, dernier essai et erreur) ; `SerialsOffline on/off` (le service renvoie 0 comme sur une erreur `UpdateAsync`, sans toucher au DataStore) | section H, TC-COF-05, TC-DUP-03 |

## Manques majeurs (le cas se joue en partie, ou plus difficilement)

| # | Manque | Où | Proposition | Cas |
|---|---|---|---|---|
| **J1** | Champ `chestHistory` (20 entrées, circulaire) et envoi à `ChestHistory.SetData` | `PlayerData` v19, `ChestService` | contrat de `OUVERTURE_COFFRE.md` §12.9, recopié dans `Types/Chest` ; migration vers une liste vide | TC-COF-09 |
| **J2** | Réglage `chests.fastOpen` absent : la ligne reste cachée | `Utilities/SettingsRules`, `SettingsService` | booléen, `false` par défaut ; `ChestOpening.SetPreferences` au chargement et à chaque changement | TC-COF-12 |
| **J3** | Actions `TrayPagePrev` / `TrayPageNext` (L2 / R2, sauts de 4 cartes) absentes du contexte `Tray` | `Config/InputActions` | objectif de 6 pressions au plus pour changer de plan (`CONSTRUIRE_MODELES.md` §3) ; sans elles, le pire cas est de 9 | TC-PLAN-01 (comptage des pressions) |
| **J4** | `BuildMenu.spec` n'est pas dans `RunAll` (`ChestOpening.spec` y est) | `tests/unit/RunAll.luau` | ajouter à `EXPECTED_SPECS` (`CONSTRUIRE_MODELES.md` §7.8) | section 0 |
| **J5** | Pas de point d'entrée vers « Mes coffres », pas d'écran Collection : le rangement dans le sac ne passe que par la carte de révélation, et l'historique s'ouvre seulement depuis « Mes coffres » | ui-ux et Lead | dire comment s'ouvre `ChestPicker.Open()` (touche, bouton du carnet ou du HUD). La Collection reste hors jalon, sauf décision contraire | TC-COF-01, TC-SAC-03 |
| **J6** | Pas de moyen rapide de vérifier `NewerVersion` sans deux versions du code | `DebugService` | `SchemaProbe <version>` : lit l'enregistrement `_DEV` brut, applique `PlayerData.MigrateTo(raw, now, version)`, n'écrit rien. La procédure complète à deux versions reste la preuve finale | TC-SAV-03 |
| **J7** | Pas de recharge centrale pour les objets « Instant » (m2 de la revue v6) | `BagService` | `capability.cooldown` vérifié par le service avant le handler. **À faire avant le premier `RegisterUse`** | TC-SAC-06 |
| **J8** | Aucun effet « Instant » branché ; le Thermos et la Pelle n'ont pas de capacité, donc `Unavailable` pour toujours, même avec un handler | `BagService.luau:167-173`, services d'objets | handler d'effet simple (son, vapeur, mur décoratif) pour les objets sans capacité, ou ces 2 objets retirés du sac. **Décision de design** (Studio Director) : un objet sans capacité garde-t-il un effet visuel ? | TC-SAC-01 (effet) |
| **J9** | Objet tenu désynchronisé quand on range un autre objet à sa place (m1 de la revue v6) : rien ne montre que c'est corrigé | `BagService.Refresh` | garder `heldItem[player]` ; si `bag[slot]` change, ranger l'objet tenu | TC-SAC-04 |

## Manques mineurs

| # | Manque | Proposition | Cas |
|---|---|---|---|
| **N1** | Modifications non committées dans l'arbre de travail : `AdminService` / `AdminController` (commande « Mission »), `StoryService.CompleteOpenForAdmin`, `InputActions` (`AdminMission` sur L1 et la touche 4) | les committer ou les écarter avant de tester, sinon le Play ne correspond à aucun commit. Vérifier aussi que L1 du menu admin ne gêne pas L1 / R1 du plateau (contexte Admin actif seulement menu ouvert) | préparation, point 1 |
| **N2** | La ligne « s'éveillent » n'est envoyée qu'au propriétaire ; rien n'est prévu pour les autres joueurs | question à ui-ux : annonce sur le serveur ou non (TC-QUA-02 attend « non » par défaut) | TC-QUA-02 |
| **N3** | Zones sans boules : les étiquettes sont posées par le code sur `b2f7587` (comptoir, files, intérieur du chalet, Léa). Émile et Marcel ne sont étiquetés nulle part | `NoSnowZone.MarkStoryCharacter` sur chaque personnage de l'histoire | TC-SNB-15 |
| **N4** | Compteur de série : un avertissement toutes les 60 s par joueur, pas d'attente croissante, file non arrêtée à la fermeture (m4, m5 de la revue v6) | un avertissement par clé et par serveur ; attente croissante ; arrêt dans `BindToClose` | TC-SER-01 |
| **N5** | Pas de relance immédiate des numéros en attente | `SerialRetry [cible]` (sinon attendre 60 s) | TC-SER-02 |
| **N6** | Le contrôle E2-05 ne couvre pas les champs de la collection (`owned`, `stars`, `frost`, `diamonds`, `bag`, `equip`, `chestPity`, `chestStock`, `chestHistory`) ni du décor (`md`, `dk`) | à ajouter par le QA **après B2, B3 et B6**, avec la liste des seuls écrivains (`ChestService`, `BagService`, `SerialService`, `ConstructionService`, `PlayerData`, `AlphaSave`, `CollectionSave`) | section 0 |

## Corrigé par le QA (dans sa zone)

- `tests/integration/check_field_ownership.py` : 4 fichiers ajoutés à la liste blanche, après lecture de chaque ligne signalée.
  - `client/UI/UpgradePanel.luau:277` : liste locale `slopes` de la fiche de la dameuse ; faux positif.
  - `server/Services/SkillVisualService.luau:266`, `:274` : listes locales `lifts` / `slopes` ; faux positifs.
  - `shared/Utilities/RenownRules.luau:331`, `:333`, `:339` : `Restore` est pur et écrit dans `table.clone(encoded)`. Seul appelant : `MET_Debug "RenownDryRun"`, en lecture seule. Ajouté aux listes « argent » et « station ».
  - Sortie après correction : `[E2-05] OK : aucune ecriture d'argent, de station, de visiteurs, de cadeaux ou de profil hors des fichiers autorises`, code 0.
- `tests/integration/quarter_houses_probe.luau` (nouveau) : sonde provisoire qui pose les 40 maisons **proches** du plan 1, pendant un Play seulement, et se retire en la relançant. Elle permet TC-PERF-01 (mode B) avant B7. **Non exécutée** (statut : généré).

## Ordre conseillé pour le Lead

1. Fusionner B1, puis lancer `RunAll` dans Studio : la section F devient jouable tout de suite.
2. B2 (v19), **avant** tout écrivain de la collection.
3. B9, puis B8 et B10 (commandes de test), en même temps que B3 et B4 (`ChestService` et son contrat) : sections A, B, C et H.
4. B5 (annonce et rayon) : TC-COF-05, cœur du jalon à 2 joueurs.
5. B6 (modèles), puis B7 (quartiers, avec la décision sur la courbe B) : sections D et E.
6. J1 à J9 au fil des lots.
7. Relecture sécurité du QA de `ChestService` et des Remotes de décor (argent : « Décorer pour moi » débite ; sauvegarde : v19, `dk`), **avant** d'allumer les drapeaux (DEC-071 point 5).

## Ce qui n'a pas pu être vérifié

- Tout ce qui demande Studio :
  - aucun Play, aucun `RunAll` exécuté par le QA ;
  - la sonde des quartiers n'a pas été lancée ;
  - le contenu réel de `MET_Assets` est repris des fiches d'import, pas relu dans le place.
- Le comportement de `UpdateAsync` sous coupure réelle : `SerialsOffline` simulera l'échec, pas une vraie panne de DataStore.
- Les budgets PS5 : Studio sur PC ne les prouve pas. Le chiffre final est celui du test du créateur.
