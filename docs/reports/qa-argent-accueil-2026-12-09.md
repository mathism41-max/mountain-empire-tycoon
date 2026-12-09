# QA : relecture argent de l'accueil (commits 9731d2f et 1380010)

Date : 2026-12-09 (fini le 2026-12-10). Relecteur : qa-engineer (2e agent, système sensible : argent).
Skills : relecture-code-ia, roblox-security-review, tycoon-economy-balancing.
Spec : `docs/design/ACCUEIL_10_MIN.md` §3, §11, §12 ; décisions DEC-108, DEC-110.

**Statut de la relecture : exécuté localement** (lecture du code, simulateurs, StyLua, Rojo). Rien n'a été lancé dans Studio : les specs Luau et le comportement en jeu restent au statut **généré**.

## 1. Verdict

**Aucun défaut bloquant ni majeur dans les deux commits.** J'ai trouvé 6 défauts mineurs et 2 observations hors périmètre.

Vérifié dans le code :
- Le prix vient toujours de la Config serveur (`spec.price`). Le client n'envoie que `padId` (`RefonteRequests.PadBuy` : 1 argument).
- Le prix 0 n'est accepté que par la pose d'une plaque.
- Ce qui a été payé 0 est remboursé 0.
- Aucun moyen trouvé de gagner de l'argent.

## 2. Contrôles réalisés

| Exploit cherché | Résultat | Où |
|---|---|---|
| Client qui envoie un prix | Impossible. Le Remote `PadBuy` ne prend qu'un identifiant. Le prix est `spec.price` (Config/EconomyProgression.Pads), relu par le serveur. | PadService.luau:476-505, RefonteRequests.luau:78 |
| Prix 0 pour autre chose qu'OpenSlope / OpenTBar | `TryPay` n'est appelé que dans les 3 chemins de plaque (`padPrice ~= nil` / `fromPad`). Les autres services (UpgradeService.BuyStep, CrewService, HeritageService → `PlaceHeritage` en `IsValidAmount`) refusent 0 par `TryDebit`, donc une plaque à 0 y échoue sans rien donner. Seuls OpenSlope, OpenTBar et Notebook valent 0 (Config, vérifié par `economy_progression_check` et Economy.spec). | EconomyService.luau:448-455, ConstructionService.luau:599, UpgradeService.luau:254 |
| Démolir puis reposer pour gagner de l'argent | Non. `paid = 0`, donc `RefundFor(...) = 0`, et `RemoveThenRefund` ne crédite rien si le remboursement vaut 0. Au chargement, `ClampPaid` ne fait que baisser (`ClampToBound` borne à [0, MaxPaid]), donc 0 reste 0. Démolir est refusé pendant le Réveil (« Phase »). Après le carnet, reposer coûte le prix catalogue. Les primes BuildSlope, OpenStation et BuildRental ne se paient qu'une fois. | EconomyRules.luau:432-454, StationLedger.luau:49-65, SlopeService.luau:447, LiftService.luau:463 |
| Remboursement d'un objet payé 0 | 0 €, plus les pastilles réellement payées ensuite (`AddPaidThenPay`, règle DEC-055 d'avant). Aucun gain. | UpgradeService.luau:269 |
| Double pose | Non. La plaque est inscrite dans `onboarding.pads` avant l'effet (rien n'attend entre `CanBuy` et l'inscription). Un 2e achat donne « Owned ». S'y ajoute la garde de 0,4 s. Une fois en FreeBuild, `CanBuy` répond « Phase ». | PadService.luau:604-616 |
| Prix 0 accepté pour une raison non prévue | `TryPay(0)` exige un profil chargé, une raison connue et autre que « Debug ». Un prix négatif, NaN ou décimal passe par `TryDebit` et `IsValidPrice`, qui le refusent. Les plafonds de remboursement gardent le prix catalogue de la pose : `max(Lift.Cost, 0)` (test B6Fixes). Voir m1 pour le durcissement. | EconomyRules.luau:42-48 |
| Contournement par un ancien profil | Aucun gain d'argent. `startingBalanceGranted` n'est versé qu'une fois. `paid` d'avant (71,60 € / 100 €) reste sous les plafonds historiques (`RefundCeilings.Slope` 80 €, `Lift` 250 €), donc il est remboursé tel quel. Voir m5 pour les sauvegardes de test. | EconomyService.luau:556-566, Config/Economy.luau:645-647 |
| `look()` avec `v3` | Sans risque. Un `v3` donné à une cible hors de `LOOK_V3_EXCEPTIONS` fait échouer l'assert au chargement (v3 ≠ v2 × 10). Le guichet vaut 1 000 puis 25 000 centimes. `LookService.Buy` relit l'offre du serveur (`shownFor`). Le guichet n'est proposé pendant le Réveil qu'après l'embauche de Léa (commit 4c2b343). L'exception est validée par DEC-110 (ACCUEIL v1.1 §3.4). | EconomyProgression.luau:330-342 et ~1807, LookService.luau:156-185 |

### Blocage d'une nouvelle partie (10 €, primes 5 € / 40 €)

Je n'ai trouvé aucun blocage. Déroulé avec la Config actuelle :

| Étape | Solde |
|---|---|
| Départ | 10 € |
| OpenSlope (0 €) + prime | 15 € |
| OpenTBar (0 €) + prime OpenStation, station ouverte d'elle-même (StationRules.NaturalOpen) | 25 € |
| RentalCabin (8 €) + prime BuildRental 5 € | 22 € |

Ce qui empêche un vrai blocage :
- La plaque suivante coûte au plus 6 € (Welcome1).
- Les revenus continuent tant que les clients arrivent. Jusqu'à la fin de l'accueil, leur patience est infinie et les arrivées s'arrêtent à 12 (4c2b343).
- Le joueur peut dépenser plus tôt par le panneau d'amélioration, par exemple Ads 1 à 6 € ; cela ralentit sans bloquer. Les 3 skieurs équipés de l'ouverture paient 15 € sans location.

Le seul « temps mort » vient du joueur qui n'encaisse pas au guichet avant Léa : il est prévu par la conception (385 s sans rien d'abordable avant 10:00 dans la simulation, §7.2).

### Simulateurs (`py -3 -I -X utf8 tools/validation/<nom>.py`, HEAD 79d8ac8)

| Script | Résultat |
|---|---|
| economy_progression_check | 49/49 OK |
| economy_onboarding_sim | 20/20 OK |
| economy_upgrades_sim | 25/25 OK |
| economy_daily_gifts_sim | 24/24 OK |
| economy_visual_tiers_sim | OK |
| economy_beauty_sim | OK |
| economy_construction_spots_check | 58/58 OK |
| economy_player_profiles_sim | **1 échec sur 35** : « L'hésitant (enfant) : 94 s mortes au lieu de 60 au plus ». **Préexistant** : même échec à 9731d2f~1, 9731d2f et 1380010 (vérifié dans un worktree temporaire, supprimé ensuite). |
| economy_curve_b_sim (K1, EconomyRenown) | Échec **préexistant**, même résultat aux 3 commits |
| economy_sim (« ElementOrder introuvable ») | Échec **préexistant**, même résultat aux 3 commits |

Sans `-X utf8`, les scripts plantent sur la console Windows (cp1252) dès qu'un symbole s'affiche (❄, ≈, ≤).

Autres vérifications :
- `stylua --check` sur les 8 fichiers relus : OK.
- `rojo build test.project.json` : OK.

### Tests recalés (9 specs) : aucun n'a été affaibli

- Les 4 tests « retirés » (Look, Economy, Movement, B6Fixes) ont seulement été renommés : même test, nouveau titre et nouvelles valeurs.
- Chaque valeur attendue modifiée correspond à ACCUEIL §3.2 à §3.4 ou §12, ou à DEC-110 A (Vitesse du jour 1).
- B6Fixes est plus strict qu'avant : `>= 30 590` devient `Equal(21 930)`, ce que j'ai recalculé à la main (500 + 700 + 1 000 + 1 520 + 2 210 + 3 500 + 5 000 + 7 500).
- Economy.spec ajoute deux gardes :
  - seules OpenSlope et OpenTBar valent 0 ;
  - test de `IsValidPrice`, `RefundFor(…, 0)` = 0 et `RemoveThenRefund` sans crédit.
- Reequilibrage n'autorise qu'une exception (Ads 3 = Ads 4), comme le prévoit §3.2.
- Track et Mountain : le solde passe à la constante 18 000. Ces tests portent sur la géométrie. Les tests « Funds » y gardent leurs soldes explicites (1 000 / 9 999) : ils ne sont pas affaiblis.
- Les 9 specs sont dans RunAll.

**Non exécutés dans Studio.**

## 3. Défauts

### Bloquant : aucun. Majeur : aucun.

### m1 — mineur (§4) : rien n'empêche à l'exécution une plaque gratuite par erreur de Config
- **Où** : EconomyRules.luau:42, ConstructionService.luau:621 et :766, Slope/LiftService. Aucun assert sur `Pads[*].price` dans Config/EconomyProgression.luau.
- **Scénario** : une faute de frappe met `price = 0` sur Garage. La plaque pose alors le garage gratuitement, sans débit et sans gain d'argent (remboursement 0). Seuls `economy_progression_check.py` et Economy.spec l'attrapent, et seulement s'ils sont lancés.
- **Correctif proposé** :
  - economiste et Lead : dans le bloc d'asserts de EconomyProgression, ajouter `assert(pad.price > 0 or FREE_PADS[pad.id], ...)` avec `FREE_PADS = { OpenSlope = true, OpenTBar = true, Notebook = true }` ;
  - Lead : dans `EconomyService.TryPay`, n'accepter 0 que pour `reason == "Pad"` au lieu de toute raison connue.

### m2 — mineur (§6) : le panneau dit « Gratuit » et l'aperçu « 0 € », au lieu de « Offert »
- **Où** :
  - PadGuide.luau:511 et RefonteHud.luau:1500 (`S.Prompt.Free` = « Gratuit ») ;
  - PadService.luau:203 → `PadModels.PriceText(0)` = « 0 € » sur l'aperçu d'OpenTBar au départ.
- **Spec** : ACCUEIL §3.5 point 1 veut le panneau « Offert » (le cadeau de Steve) ; DEC-110 dit « plaques 1 et 2 Offert ».
- **Correctif** :
  - ui-ux : clé `Strings.Refonte.Prompt.Offered = "Offert"`, utilisée quand le prix vaut 0 ;
  - Lead : `PadModels.PriceText(0)` renvoie « Offert ».

### m3 — mineur (§3) : `TryPay` n'a aucun test
- **Où** : `TryPay` et les 3 chemins de pose à 0 € ne sont vérifiés que par des fonctions pures (`IsValidPrice`, `RefundFor`).
- **Correctif** : la procédure Play du §4 tient lieu de test. Tant qu'elle n'a pas été jouée, le statut reste « généré ».

### m4 — mineur (§3) : l'invariant « anti-blocage » a perdu son remplaçant chiffré
- **Où** : Economy.spec, test « départ = 10 € ». L'ancien `StartingBalance = piste + téléski` est retiré. Le nouveau test vérifie la gratuité des 2 plaques, mais pas que le départ paie la 1re plaque payante.
- **Correctif (Lead, tests/unit)** : ajouter `True(Economy.StartingBalance >= prix de la 1re plaque Work payante)`, soit 1 000 ≥ 800 (RentalCabin).

### m5 — mineur : sauvegardes de test v4 (`_DEV`)
- **Constat** :
  - Un ancien profil qui n'avait pas acheté OpenSlope garde ses 180 € et reçoit les 2 plaques gratuitement (+171,60 € par rapport à un nouveau joueur).
  - Un profil qui avait acheté TBar6 avant TBar7 et TBar8 (ancien ordre) voit le téléski compté réparé avant le pylône et le câble (HeritageLiftRules.luau:90).
- **Gravité** : aucun gain exploitable, le jeu n'est pas lancé.
- **Correctif** : faire `MET_Debug ResetProfile` sur les sauvegardes de test avant le prochain test PS5. Aucune migration n'est nécessaire.

### m6 — mineur (§6, commentaires) : commentaires qui citent encore « 180 € »
- **Où** : DebugService.luau:14 (« 180,00 € ») et :240 (« ResetProfile → profil NEUF (180 € versés… ») ne correspondent plus à la Config.
- **Correctif (Lead)** : écrire « 10 € (Economy.StartingBalance) ».

### Observations hors périmètre (non introduites par ces commits)
- **O1 (risque de blocage, non reproduit)** : si la piste offerte disparaît pendant le Réveil (retrait au chargement `rebuildRemoved` après un changement du gabarit), OpenSlope reste « Owned ». OpenTBar répond alors « NoSlope » (PadService.luau:490) et la construction par menu est refusée (« Phase »). Le joueur est coincé. C'était déjà le cas avec l'ancien prix. **Proposition (Lead)** : au chargement, désinscrire OpenSlope / OpenTBar si l'objet manque.
- **O2** : l'échec de `economy_player_profiles_sim` (profil hésitant, 94 s) est à arbitrer par l'économiste.

## 4. Procédure Play courte (nouvelle partie, MET_Sandbox, store `_DEV`)

Préparation :
1. Ouvrir MET_Sandbox et synchroniser avec Rojo.
2. Lancer Play.
3. Dans la barre de commande (Server), exécuter `local D = game:GetService("ServerScriptService").MET_Debug`, puis `D:Invoke("ResetProfile")`.
4. Rejoindre ou recharger.

| ID | Étapes | Attendu |
|---|---|---|
| TC-ACC-01 | `D:Invoke("Cents")` juste après le chargement | 1 000 (10,00 €) |
| TC-ACC-02 | Marcher sur la 1re plaque (piste) et appuyer | Piste posée. Solde 10 € + prime OpenStation/BuildSlope éventuelle. Aucun débit « Pad » dans la sortie. `ActionResult` donne `cost = 0`. La plaque affiche « Offert » (m2 : « Gratuit » aujourd'hui). |
| TC-ACC-03 | Plaque 2 (téléski) | Téléski posé, station ouverte, 3 skieurs équipés en route. Aucun débit. |
| TC-ACC-04 | Réappuyer tout de suite sur l'emplacement de la plaque 1 ou 2 | Rien ne se pose une 2e fois (plaque absente, ou refus « Owned »). |
| TC-ACC-05 | `D:Invoke("SlopeRemove")` puis `D:Invoke("Cents")` | Remboursement 0 et solde inchangé. Recharger le profil (`D:Invoke("ResetProfile")`) avant la suite. |
| TC-ACC-06 | Refaire 02 et 03, puis `D:Invoke("LiftRemove")` | Remboursement 0 et solde inchangé. Puis `ResetProfile`. |
| TC-ACC-07 | Nouvelle partie : plaques 1, 2, puis Location (8 €) | Solde ≥ 6 € après la prime BuildRental (5 €). La plaque Welcome1 (6 €) est abordable, ou le devient après 1 client encaissé. |
| TC-ACC-08 | Encaisser au guichet jusqu'à Léa (30 €), puis regarder la plaque d'apparence du guichet | Elle apparaît seulement après Léa, au prix de 10 €. Après achat, la version 3 est proposée plus tard à 250 €. |
| TC-ACC-09 | `D:Invoke("Anomalies")` et `D:Invoke("Rejections")` à la fin | Aucune anomalie `paidClamped`, `largeCredit` ni `reservedReason`. |
| TC-ACC-10 | Specs : `require(game.ServerStorage.UnitTests.RunAll)()` (projet de test) | Economy, Look, Movement, RefonteB2, PadPlaces, Reequilibrage, Track, Mountain et B6Fixes au vert. Coller la sortie dans ce rapport. |

Preuve attendue pour chaque cas : la ligne de la sortie Studio. Statut actuel de chaque cas : **Non exécuté**.

## 5. Non vérifié
- Aucun Play, aucune spec Luau exécutée.
- Pas de test sur PS5 ni en ligne.
- Affichage « Offert » non vu à l'écran.

## 6. Revalidation du 2026-12-10 (correctifs e3cb393 du 2e Lead)

Statut : **généré** (relecture du diff et des appels ; aucun test lancé, aucun Play). Revalidation faite par l'agent QA de la relecture qa-accueil.

| Défaut | Verdict | Preuve |
|---|---|---|
| m1 plaque gratuite par erreur | **Fermé** | `FreePads = { OpenSlope, OpenTBar, Notebook }` et un assert au chargement de `EconomyProgression` : prix entier > 0, ou 0 seulement si FreePads. `EconomyRules.PayDecision` : 0 accepté **uniquement** avec la raison `"Pad"` ; NaN, négatif ou décimal refusés. Les 4 appels de `TryPay` (`ConstructionService.luau:471` et `:720`, `LiftService.luau:393`, `SlopeService.luau:385`) passent tous `"Pad"` et seulement quand `fromPad` ou `padPrice` est donné : aucune pose gratuite n'est cassée. Test `PayDecision` ajouté dans Economy.spec. |
| m2 « Offert » | Fermé | `PadModels.PriceText(0)` renvoie « Offert » (miroir de `Strings.Refonte.Prompt.Offered`). |
| m3 test de TryPay | Fermé en partie | La règle pure est testée ; `TryPay` lui-même n'est vérifiable qu'en Play (TC-ACC-02/03). |
| m4 anti-blocage | Fermé | Test `StartingBalance >= 1re plaque Work payante`. |
| m6 commentaires 180 € | Fermé | DebugService indique « 10,00 € » et `Economy.StartingBalance`. |
| O1 blocage NoSlope | Fermé | `PadRules.LostGifts` + `dropLostGifts` dans `publish` : pendant le Réveil seulement, jamais pendant un achat (`buying[player]`, effet sous `pcall`, drapeau retiré au départ). Une plaque à 0 € reprise ne donne pas d'XP fixe (la voie Work n'appelle que `ProgressService.Refresh`, objectifs payés une fois) : pas de boucle de gain. |
| **ResetProfile en production** | **Impossible** | Trois verrous : (1) DebugService n'existe pas hors Studio ; (2) `COMMANDS.ResetProfile` exige `IsStudio()` et `CanResetProfile()` (`DebugService.luau:1552`) ; (3) `PlayerDataService.ResetAllForDebug` revérifie `CanResetProfile()` : `IsStudio()`, données actives, store en mémoire ou nom terminé par `_DEV`. En Studio, `Init` choisit toujours `MET_PlayerData_DEV`, jamais `MET_PlayerData`. Limite connue : Studio, avec l'accès aux API activé, écrit le store `_DEV` du jeu publié, qui reste le store de test. |

Remarque : `ResetAllForDebug` vide le profil sur place, mais l'état **en mémoire** des services (WelcomeService `over`, CounterService `lastServeAt`, HeritageCinematic) n'est pas remis à zéro. Il faut relancer Play après `ResetProfile`, comme le dit le commentaire du Lead (étape 4 de la procédure : « Rejoindre ou recharger »).

Reste à faire par l'humain : TC-ACC-01 à 10 en Play, et `RunAll` (Economy, PadP5).
