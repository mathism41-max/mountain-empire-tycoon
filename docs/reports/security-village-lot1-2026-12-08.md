# Revue de sécurité et de correction : village de montagne, lot 1 (avant fusion)

- Date : 2026-12-08. Auteur : qa-engineer. Skills : roblox-security-review, qa-testing-workflow.
- Objet : branche `worktree-agent-ab23b188041b8568f`, commits 61cfaa9 et 60a5b3c (31 fichiers, +3 591 / −36), lue dans `.claude/worktrees/agent-ab23b188041b8568f` et par `git diff prototype-d3...worktree-agent-ab23b188041b8568f`.
- Spec : `docs/design/VILLAGE.md` v1.1 (§5.4, §7, §8, §10, §11).
- Statut : **revue de code et contrôles locaux seulement**. Studio non ouvert (test multijoueur du créateur), tests Luau non exécutés (pas de runner hors Studio). Aucun verdict « validé » ci-dessous : « conforme à la lecture » veut dire que rien n'a été trouvé, pas que c'est prouvé.

## Verdict
**Aucun bloquant trouvé.** 2 points à corriger avant fusion (perte d'XP et de réponse après paiement si le visuel lève une erreur ; assainissement plus dur que la spec), 1 point d'affichage à corriger avant de montrer le village au créateur, 10 mineurs. Fusion possible après A1 et A2, puis passage des tests en Studio (section « Non vérifié »).

## Contrôles réellement exécutés
| Contrôle | Commande | Résultat |
|---|---|---|
| Emprises du village | `py -I -X utf8 tools/studio/check_village_footprints.py` (worktree) | `[village] OK : aucun chevauchement, rue et place libres, tout sur les terrasses, miroir de la simulation` (35 emprises, 16 lampadaires) |
| Économie du village | `py -I -X utf8 tools/validation/economy_village_sim.py` (worktree) | `TOUS LES CONTRÔLES PASSENT (28/28)`, dont contrôle 10 (15 479 o, marge 905) et 12 (poste de secours 60→70, 75→80, 90→90, 180→180) |
| Format | `git show HEAD:<f> \| stylua --check --stdin-filepath <f> -` sur les 12 fichiers Luau modifiés principaux | 12 × OK (la copie de travail du worktree est en CRLF, `core.autocrlf=true` : sans effet sur le dépôt) |
| Cycles de `require` | script Python sur `src/server/Services/*.luau` | aucun cycle ; VillageService ← PadService, VisitorService, DebugService ; VillageService → 13 services, aucun ne le requiert en retour |

## À corriger avant fusion

**A1. Après le débit, une erreur du visuel fait perdre l'XP pour toujours et la réponse au client.**
`src/server/Services/VillageService.luau:657-675`. Ordre actuel : débit, `MarkDirty`, attribut, puis `eject`, `placePlate`, `syncScaffolds`, `syncPlates`, `setHouses`, **puis seulement** `AwardFixed` et les `ProgressEvent`. Rien n'est protégé par `pcall`. Si une ligne du visuel lève une erreur (ex. ligne 661 `Village.Plates[spec.id].lamps` si un aspect manque dans `Config/Village` ; clone ou `PivotTo` d'un modèle de l'Art défectueux), alors : argent débité et bit posé et sauvegardé (correct), mais **XP jamais versée** (le bit est le record, elle ne sera plus jamais payée), aucun `VillagePlate`/`PadsChanged`, et `PadService.onPadBuy` s'interrompt avant `ActionResult` (le client attend 2,5 s, puis rien).
Correctif proposé (lead-luau-developer) : juste après le débit réussi, faire `MarkDirty`, attribut, `AwardFixed`, puis le visuel dans un `pcall` (warn en cas d'échec), puis les événements ; le `return true, nil, price, xp` ne dépend plus du visuel. Cas de test : TC-VIL-SEC-07.

**A2. Assainissement : une valeur au-dessus de 2^31 − 1 efface tout le village, contre la spec.**
`src/shared/Utilities/VillageRules.luau:383-386` (et le test qui fige ce comportement : `tests/unit/Village.spec.luau:390`, `2 ^ 31` → 0). VILLAGE.md §7 : « valeur illisible → 0 ; **bits d'index 31 et plus écartés** » et « on ne retire jamais un achat ». Le code traite tout entier > 2^31 − 1 comme illisible : jusqu'à 25 plaques payées (59 450 €) perdues. Probabilité faible (le serveur n'écrit jamais une telle valeur), mais c'est exactement le cas que l'assainissement doit couvrir.
Correctif proposé : entier fini ≥ 0 et < 2^53 → garder `raw % 2^31`, problème `"bits"` ; seuls non-nombre, NaN, négatif, non entier → 0 (`"type"`). Adapter le test (2^31 + n → n, problème « bits »).

## À corriger avant de montrer le village au créateur (lot 2, ui-ux)

**A3. Les plaques du village s'affichent avec leur identifiant brut.** `src/client/UI/Strings.luau:2022-2046` (`Strings.PadName` : aucun cas `Village_<n>_<A|B>`, repli sur l'identifiant → « Village_3_A ») et `src/client/UI/Icons.luau` (pas d'icône `Village` : repli `Star`). `PadGuide` guide aussi ces plaques (`guideAllowed` vrai hors Summit). Pas un problème de sécurité ; à faire avant tout test du créateur au-delà de 1 000 clients.

## Mineurs
| # | Fichier:ligne | Constat | Correctif proposé |
|---|---|---|---|
| M1 | VillageService.luau:652-654 | Retour arrière seulement `if data.vg == marked`. Sûr aujourd'hui (`EconomyService.TryDebit` est synchrone, rien ne peut écrire `vg` entre les deux), mais si un jour il cède la main, une autre écriture empêcherait le retour arrière et la plaque resterait **gratuite**. | Retour arrière par `VillageRules.WithoutPlate` (+ site B remis) sur la valeur courante. |
| M2 | VillageService.luau:696 | `onMove` ne vérifie pas `GetValleyIndex(player) == session.index` comme `buy` (l. 615). Sans effet aujourd'hui (session liée à l'occupation). | Même garde que `buy`. |
| M3 | VillageService.luau:226-229 | Si le rayon de la sortie rate le terrain, `eject` ne déplace personne : un avatar peut rester dans les collisions d'un modèle de l'Art (collisions gardées par `anchorAll`). | Repli : hauteur de la plaque ou de l'Origin + `ROOT_LIFT`. |
| M4 | VillageService.luau:688-723 | `VillageMove` permet au propriétaire de téléporter les visiteurs présents dans les deux emprises, au plus 1 fois / 10 s (débit 1 / 0,1). Gêne possible, sans gain. | Accepté tel quel ; à surveiller en multijoueur. |
| M5 | VillageController.luau:207-219 | Chaque image, pour 6 trains : `TrainCars` / `HasId` / `SiteOf` appellent `VillageRules.Decode`, qui crée une table (≈ 18 tables par image, ≈ 1 000 / s), contre le commentaire « aucune allocation ». Plus 5 à 6 `FindFirstChild`/`GetAttribute` par train et par image. | Mettre en cache `vg`, l'arrêt et le nombre de voitures par vallée, recalculés sur `GetAttributeChangedSignal(VillageState)` ; mettre en cache les modèles de vallée. |
| M6 | VillageService.luau:729-737 | `env.village` recalculé chaque seconde par joueur (nouvelle table `shops`), alors que §8 dit « une fois par achat ou chargement ». Coût faible (effets en cache par `vg`). | Facultatif : cache par (`vg`, totaux de l'arbre). |
| M7 | VillageService.luau:398-408 | Les 16 lampadaires sont posés sans `eject` ; avec le modèle de l'Art (collisions gardées), un avatar peut être pris dans un poteau de 2 × 2. | Éjection sur un rayon de 2 studs autour de chaque lampadaire, ou poteaux sans collision. |
| M8 | EconomyVillage.luau:89 / :124 | Les 10 s du poste de secours existent deux fois (`patienceSeconds = 10` de la plaque 6, lu par le jeu, et `RescuePatienceSeconds = 10`, jamais lu). | Lire l'une depuis l'autre, ou `assert` d'égalité au chargement. |
| M9 | VillageService.luau:746-755 | Changement de vallée avec une ancienne session : les maisons de l'ancienne vallée restent réveillées (`setHouses(old.index, 0)` absent). | Ajouter l'appel. |
| M10 | VillageService.luau:822-864 | Commandes de débogage gardées par `IS_STUDIO` seul (pas `PlayerDataService.CanResetProfile`). Même règle que SummitService ; en Studio le store est toujours `_DEV` (Deployment) et `DebugService` n'existe qu'en Studio (BindableFunction, injoignable par un client). | Conforme ; ajouter `CanResetProfile()` à `ResetForDebug` / `SetPlatesForDebug` par cohérence avec le commentaire de PlayerDataService l. 835. |

## Points demandés : conformes à la lecture (à prouver en Studio)
1. **`PadBuy` → `VillageService.BuyPad`** (PadService.luau:457-486, VillageService.luau:601-684). Profil chargé (`NotLoaded`) ; propriétaire occupant de **sa** vallée, deux fois (PadService l. 462, Village l. 612-618) ; quarantaine (`Maintenance`) ; `CheckBuy` : plaque 1..25, site 1..2, village ouvert, pas possédée, étape précédente, plaque **et site** parmi `Visible(vg)` (un site forgé pour une place fixe ou une étape 2+ est refusé `Locked`) ; prix lu dans la Config ; fonds. Identifiant : `RefonteRequests` (`^%a[%w_]*$`, ≤ 40) puis `ParsePadId` (`^Village_(%d%d?)_([AB])$`, ≤ 16, sans zéro de tête). Distance 3D serveur ≤ 12 studs depuis `HumanoidRootPart` jusqu'à la plaque recalculée par le serveur dans **la vallée de l'acheteur** : un joueur debout devant la plaque « Village_1_A » d'un autre achète pour lui-même et est refusé `TooFar`. `skipReach` n'est passé que par `PadService.BuyForDebug` (Studio). État avant argent : bit (et site B d'une 1re étape) écrit avant `TryDebit`, défait si échec. XP une fois (bit = record). **Concurrence** : aucune instruction ne cède la main entre la lecture de `vg` et l'écriture du bit (rayons et débit synchrones) ; deux requêtes dans la même image sont traitées l'une après l'autre, la seconde reçoit `Owned` (même plaque, ou A puis B d'une 1re étape) ; en plus, débit 4 / 2 par s et 0,4 s entre deux achats réussis (`MIN_BUY_INTERVAL`). Limite connue (commune à toutes les plaques) : la position du personnage vient du client.
2. **`VillageMove`** : catalogue `Network.luau` (ToServer, 1 / 0,1 s), schéma exact `VillageRequests` (2 arguments, entiers 1..5 et 1..2), profil, occupant, quarantaine, 1re étape possédée, site différent ; gratuit (aucun débit, aucune XP) ; avatars des deux emprises déplacés avant `rebuild`. Pas d'entrelacement possible avec un achat (tout est synchrone). Une plaque restée affichée sur l'ancien site après un déplacement est refusée (`Locked`).
3. **Sauvegarde v12** : migration v11 → v12 `vg = 0`, garde contre la re-migration (`vg` présent dans un v11 → `MigrationFailed`), garde `NewerVersion` existante pour les vieux serveurs. Assainissement : non-nombre, NaN, négatif, non entier → 0 ; site B sans 1re étape → A ; plaques sans bit « ouvert » → ouvert ; étape orpheline gardée et notée `villageOrphan` (correction). Écart : A2. Taille au pire cas : test `SaveV8.spec` mis à jour avec `vg = 2 147 483 647` (non exécuté) ; contrôle 10 de la simulation : 15 479 o, marge 905.
4. **`env.village`** : aucun revenu par seconde (D11) : le village multiplie seulement le taux d'arrivée (`VillageArrivalFactor` ≥ 1) et ajoute les commerces au paiement d'un client **encaissé** (`VillageShopSales`, même accumulateur que les petits endroits, genres « Village… » distincts) ; Fête = `spendMultiplier` (`BoostRules.SpendMultiplier`, plafonné à ×2), comme les petits endroits. Arbre : totaux déjà plafonnés (`SkillTreeRules.Totals`, `VillageArrivals` 0,25, `VillageShopShare` 12), part bornée à 100. Poste de secours : `CrewRules.RescueBonus = min(s, max(0, 80 − base))`, rien si la patience est infinie (retour à 0 avant, l. `CounterPatience`), NaN ignoré ; `env.village` est posé **avant** `counterEnv` (VisitorService). Un seul appel de chaque règle (vérifié par grep).
5. **Régressions** : PadService ne fait que router un préfixe `Village_` (aucun bouton de la Config ne porte ce préfixe, vérifié) ; VisitorService : `StepReport` n'est construit que par `NewReport` (qui contient `villageCents`), donc `accumulate` ne tombe pas sur `nil` ; DebugService : 6 commandes, même modèle que Summit (Studio seul, achats réels par `BuyForDebug`, déplacement par la vraie Remote via `Net.DebugDispatch`).
6. **Démarrage serveur** : 6 vallées × (2 `FillBlock` Air de 21 × 23,7 × 20,1 studs, 13 rayons sur le terrain seul, 2 portails, 2 rails, 12 maisons) ; ordre sûr (`ValleyService.Init` avant tout `Start`, rattrapage des joueurs déjà présents à la fin de `Start`). Estimation greybox : ≈ 60 instances par décor de vallée, ≈ 140 pour un village complet du joueur (budget 1 500). Lumières : greybox sans `Light` (néon) ; avec l'Art, à compter (budget 24 / village).

## Non vérifié (Studio requis), cas à exécuter au prochain créneau
Sur le place de test, store `_DEV`, jamais pendant le test du créateur. Gabarit : `qa-testing-workflow`.
| ID | Cas | Attendu |
|---|---|---|
| TC-VIL-SEC-01 | `tests/unit/RunAll` (dont `Village.spec`, 13 tests, et `SaveV8.spec` pire cas) | tout passe ; taille imprimée ≤ 16 384 o |
| TC-VIL-SEC-02 | `PadBuy("Village_1_A")` envoyée deux fois dans la même image (via `Net.DebugDispatch` en boucle) | 1 succès, 1 refus `Owned` ou ignoré ; solde débité une fois |
| TC-VIL-SEC-03 | `PadBuy("Village_2_A")` puis `("Village_2_B")` dans la même image | une seule gare, un seul débit |
| TC-VIL-SEC-04 | Requêtes forgées : plaque non ouverte, étape 2 sans étape 1, `_B` sur une place fixe, trop loin, depuis la vallée d'un autre (2 clients), village fermé, quarantaine | refus sans débit (solde avant = après) |
| TC-VIL-SEC-05 | `VillageMove` : sans 1re étape, même site, 2 requêtes en 10 s, avatar d'un 2e client dans l'emprise | refus / 2e ignorée / avatar sorti, aucun débit |
| TC-VIL-SEC-06 | Profil `_DEV` avec `vg` = 2^31 + 3, `"9999"`, −1, 1,5, orphelin | après A2 : 3 / 0 / 0 / 0 / gardé + `villageOrphan` |
| TC-VIL-SEC-07 | Après A1 : aspect retiré de `Config/Village` pour une plaque, achat | débit + XP + `ActionResult ok`, warn du visuel |
| TC-VIL-SEC-08 | Poste de secours avec 60 / 75 / 90 s et avant la 1re embauche, attribut `PatienceSeconds` | 70 / 80 / 90 / infinie |
| TC-VIL-SEC-09 | Microprofiler : `VillageService.Start` (6 décors), `VisitorService` 1 tic à 6 joueurs, client `Heartbeat` du train | démarrage < 100 ms (cible à confirmer) ; tic ≤ 1 ms (§10) ; train sans pic |
| TC-VIL-SEC-10 | Comptage d'instances `Valley_i/Village` et `Station/Village` (village complet, greybox puis Art) ; lumières | ≤ 1 500 ; ≤ 24 lumières |
| TC-VIL-SEC-11 | Mesure PS5 6 joueurs × 6 villages complets (§10, §11) | 60 i/s sur la place, sinon repli du §10 |

## Propositions de modification (hors de ma zone)
- lead-luau-developer : A1, A2 (code + `Village.spec`), M1 à M3, M5 à M10.
- ui-ux (lot 2) : A3.
- game-economy-designer : rien à changer ; M8 touche une valeur de sa Config (deux sources pour les mêmes 10 s).
