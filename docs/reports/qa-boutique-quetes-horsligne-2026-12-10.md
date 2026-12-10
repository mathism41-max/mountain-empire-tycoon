# QA : relecture boutique Robux, quêtes, hors ligne 8 h, motoneige (lots fusionnés le 2026-12-10)

Agent : qa-engineer. Branche `prototype-d3`, HEAD `e8cb64a`. Skills : roblox-security-review, relecture-code-ia, qa-testing-workflow.
Statut de ce rapport : **relecture de code + simulateur exécuté localement**. Aucun Play, aucune action dans Studio.
Les specs (144, 1 658 réussis, 0 échec, Studio Director, 10/12) sont prises comme acquises ; elles testent surtout les règles pures.

## Vérifications réellement faites
- Lecture complète : RobuxShopService, RobuxPasses, RobuxShopRules, Monetization, RobuxShopController, QuestService, QuestRules,
  OfflineService, OfflineRules, AdminRules/AdminService ; diffs des commits f0e1af1, 8fb624a, 5d8273d, 1601fe5, 71354ab
  (EconomyService, CustomerSpend, BoostService, DailyGiftService, PlayEvents, PadService, UpgradeService, ProgressService,
  LiveSave, ChestService.GrantEarned) ; SnowmobileService (Board, StartRide, Remotes) ; PlayerDataService (SaveAsync,
  file de sauvegarde, GetProfile pendant le départ, verrou de session) ; PlayerData.reconcile de `processedPurchases`.
- `py -3 -I -X utf8 tools/validation/economy_robux_shop_sim.py` -> « TOUS LES CONTRÔLES PASSENT (28/28) » (sans `-X utf8`,
  le script plante sur `≈` en console cp1252 : à signaler à l'économie).

## Ce qui tient (vérifié dans le code)
- ProcessReceipt : défini une fois ; reçu inscrit dans le même pas synchrone que l'attribution ; Granted seulement après
  écriture confirmée ; profil absent / en départ (`GetProfile` nil si `removing`) -> NotProcessedYet ; reçu doublé -> Granted
  sans 2e crédit ; écriture ratée -> reçu « pending » re-sauvé au renvoi ; serveur perdu -> rien persisté, ré-attribué une fois.
  La file de sauvegarde (`saveSession`) regroupe bien une écriture demandée pendant une autre.
- Clés `~pk*` : jamais un PurchaseId (`IsValidPurchaseId`), jamais évincées ; `reconcile` recopie toute clé texte à valeur
  entière (PlayerData.luau:1242-1250) : compatible avec les anciens serveurs.
- RobuxShopBuy : un seul argument validé (`OfferSet`), débit inexistant (intention seulement), limite 3 / 0,5 s, aucune valeur
  du client. Passes : UserOwnsGamePassAsync sous pcall, PromptGamePassPurchaseFinished serveur, possession jamais perdue en session.
- Pas de ×4 dans le cas nominal : versement du pack bloqué tant que la possession du pass ×2 est inconnue ; pass ×2 acheté
  pendant le ×2 du pack -> conversion au prorata ; groupe des temporaires = max, borné à ×5 ; passes bornés à 2,20.
- Quêtes : marquage avant versement, double récupération refusée, état neuf écrit avant la récupération automatique,
  horloge qui recule d'1 jour sans remise à zéro, quêtes du jour à 0 minute d'argent (forcé dans `RewardFor`), prime de la
  semaine rognée par BonusCap, client n'envoie que l'indice 1..6.
- Hors ligne : `away` consommé avant le crédit, même instantané ; horloge serveur ; « Future », « TooShort », « Teleport »,
  « Awakening » (rien avant le carnet : FromTier = 1 = ouvreur CARNET) ; 8 h au plus ; verrou de session = pas de cumul multi-serveurs.
- Motoneige : Board revérifie tout après IsFriendsWith (session, place, corps, distance, hauteur) ; schémas Drive/Board/Seat stricts.
- AdminRules : Party/Mission refusées si store ≠ Dev/Memory, contrôlé côté serveur après l'UserId.

## Constats

### BLOQUANTS (avant d'allumer RobuxShop)
**B1 — La motoneige « Pionnier » du pack n'est jamais donnée** (§2 code à moitié écrit). `RobuxShopService.luau:318-331`
(grantPack) n'ajoute aucun objet à `collection.owned` ; `:252` ne pose qu'un attribut `PioneerSled`. Le déblocage lit
seulement `collection.owned` (`SnowmobileService.luau:161-170`, `Config/Snowmobile.luau:92-93` : seul `SnowmobileAurora`) et
aucun objet « Pionnier » n'existe au catalogue (grep). Panne : un acheteur au palier 1-2 paie, voit « Ta motoneige Pionnier est
arrivée ! » (Strings) et reçoit « Locked » à SnowmobileStart. Contraire à DEC-120 (version Divine, conduisible tout de suite).
Correctif : créer l'objet du catalogue (rareté Divine, `equip = "SkinSnowmob"`) et l'inscrire dans `collection.owned` DANS
grantPack (synchrone, même instantané que le reçu) ; à défaut, `unlocked()` lit aussi `RobuxShopRules.ReadPack(...).boughtAt > 0`.
Test : spec « reçu du pack -> IsUnlockedFor vrai au palier 1 » + Play.

**B2 — Pass VIP : 1 avantage livré sur 3 annoncés** (§2). `Strings.luau:5088` vend « Titre doré au-dessus de toi », « Tag doré
dans le chat », « Belvédère VIP au sommet » ; seul le tag de chat existe (`RobuxShopController.luau:157-177`) ; aucun code ne lit
`RobuxVip` pour un titre, TechnicalArchitecture.md:1368 dit « Belvédère VIP : pas encore ». Panne : achat d'un avantage
inexistant (confiance, règles de la plateforme). Correctif : livrer titre + belvédère, ou retirer les lignes de la fiche (décision
créateur, DEC-101).

### MAJEURS
**M1 — Entonnoir de la boutique mort à l'allumage.** `TelemetryService.SetShopGate` (TelemetryService.luau:499) n'est appelé
nulle part : hors Studio, les intentions ShopFunnel du client sont ignorées (m6), donc `ShopPurchaseStarted` tombe en
`outOfVisit` et aucune étape n'est comptée. Correctif : dans `RobuxShopService.Start`, `TelemetryService.SetShopGate(isOn)`.

**M2 — Double paiement possible du pack.** `closePrompt` libère le joueur dès `PromptProductPurchaseFinished(purchased=true)`
(`RobuxShopService.luau:491-499, 695-703`) alors que ProcessReceipt peut arriver après : pendant cet écart, `CanBuyPack`
répond encore « Offered » et un 2e achat est possible ; son reçu est refusé « Owned » -> NotProcessedYet pour toujours
(`RobuxShopRules.luau:157-158, 259-261`) : Robux pris, rien donné, reçu rejoué à chaque session. Correctif : pour le pack,
garder le verrou après `purchased=true` jusqu'au traitement du reçu (ou 120 s) ; décider (économie + créateur) du sort d'un
reçu « Owned » ; vérifier dans la doc Roblox ce que devient un achat jamais accordé (remboursement ou non).

**M3 — Hors ligne : plafond du pass ×2 jamais appliqué.** `OfflineService.luau:99` calcule `CreditCapFor(data,
CustomerSpend.Permanent(player))` au `ProfileLoaded`, alors que la possession des passes est demandée de façon asynchrone dans
le même événement (`RobuxShopService.luau:716-724`, `RobuxPasses.luau:94`). Au règlement, `Owns("X2")` est toujours faux :
plafond ×1 alors que la référence contient la recette ×2. Le simulateur (X2) suppose « le hors ligne double avec le pass ».
Correctif : attendre `RobuxPasses.IsKnown("X2")` (délai borné, profil revérifié) avant `settle`, ou régler un complément
quand la possession arrive.

**M4 — Possession de pass inconnue = pass perdu pour la session.** `RobuxPasses.luau:95-112` : après 10 échecs (5 min),
l'état reste inconnu sans nouvel essai. Effets : pas de ×2 pour un acheteur, prime du pack jamais versée (attend `IsKnown`).
Correctif : nouvel essai périodique (ex. 120 s) tant que l'état est inconnu ; journal d'anomalie.

**M5 — Budget de sauvegarde DEC-065 non mesuré avec la boutique.** `ReceiptHistoryMax = 32` (Monetization.luau:97) + 5 clés
`~pk*` ≈ 1,5-1,7 Ko au pire cas (PurchaseId ≈ 32-36 caractères, à mesurer) ; dernier pire cas cité 23 547 + 144 = 23 691
octets (Limits.luau:142) ; le pire cas de SaveV8 met `processedPurchases = {}` (SaveV8.spec:185). Avec un seul produit acheté
une fois, le cas réel est ≈ 150 octets. Correctif : `ReceiptHistoryMax` à 4, et pire cas avec reçus + `~pk*` dans SaveV8/V21.

### MINEURS
- m1 — ×4 possible si la conversion échoue : `RobuxShopService.luau:347-352` remet le ×2 du pack si le crédit est refusé
  (profil sans courbe B au plafond) ; ×2 du pack et pass ×2 se cumulent alors. Défense : `BoostService.GetSpendMultiplier`
  ignore le ×2 du pack si `RobuxPasses.Owns(player,"X2")`.
- m2 — Référence hors ligne gonflée par affiche × soir (≤ ×1,44) : `OfflineService.luau:143-147` ne divise que par
  `GetSpendMultiplier`, pas par `CustomerSpend.Temporary` (le cadeau du jour le fait depuis m4). Borné par le plafond du palier.
- m3 — Profil sans courbe B : 8 h sans plafond de crédit (`OfflineRules.luau:148-153`). Confirmer qu'aucun profil de
  production n'est encore en courbe A.
- m4 — Quêtes du jour, coffres éteints : le repli donne une Fête ×2 (`EconomyShop.luau:362-367`) = argent indirect ;
  conforme à DEC-090 ? Décision économie (FallbackProvisional bloque l'allumage d'ici là).
- m5 — Coffre de quête perdu sans message si la réserve est à 99 (`ChestService.luau:236-241`, `QuestService.luau:253-259`).
- m6 — `PackCelebration` envoyé avant la confirmation d'écriture (`RobuxShopService.luau:304`) : si le serveur tombe, la fête
  a eu lieu et le pack revient plus tard. Acceptable, à documenter.
- m7 — `boostLeft` du ×2 du pack écrit chaque seconde sans MarkDirty (`:564-567`) : après un plantage, jusqu'à 120 s rendues.
- m8 — `MarketplaceService:GetProductInfo` (`:510`) : vérifier s'il faut passer à `GetProductInfoAsync` (best practices MCP).
- m9 — Test devenu tautologique : `LiveContracts.spec` (71354ab) vérifie `Enabled(system,true) == (#problems == 0)`, soit la
  définition d'Enabled. Remplacer par l'attendu explicite par système (Chests sans problème, Quests « Provisional » coffres
  éteints, Races provisoire).
- m10 — Texte du pass ×2 « Ton argent gagné compte double » : seuls la recette des clients et les montants en minutes doublent.
- m11 — Simulateur : plante en console cp1252 sans `-X utf8`.
- m12 — Motoneige : dérogation MET_Debug contrôle seulement `IsStudio` (pas le store) ; sans effet d'argent, mais aligner sur
  `FeatureGate.OverridesAllowed()`.

### Tests trop faibles ou absents
RobuxShop.spec teste `ProcessReceipt` avec une attribution simulée : rien ne passe par grantPack -> deliver -> crédit "Pack".
Aucun test : motoneige du pack (B1), VIP (B2), SetShopGate (M1), re-achat pendant l'écart prompt/reçu (M2), plafond hors
ligne des passes (M3), échec répété de possession (M4), pire cas de sauvegarde avec reçus (M5), conversion refusée (m1).

## Avant d'allumer
**RobuxShop** : B1, B2, M1, M2, M3, M4, M5 corrigés et testés ; identifiants créés (accord du créateur) et `Provisional = false` ;
ItemsV7 allumé (sinon thermos donnés mais inutilisables) ; Snowmobile allumé (le pack la contient, DEC-118) ; tests manuels ci-dessous.
**Quests** : `Features.Chests` allumé avec EconomyShop non provisoire, ou repli validé par l'économie (m4) ; m5 tranché ; Play.
**Snowmobile** : B1 (déblocage par le pack) ; Play à 2 joueurs (Board) ; valeurs de conduite marquées provisoires réglées sur PS5.

## Tests manuels en Play (MET_PlayerData_DEV, MET_Debug)
- TC-RS-01 Reçu doublé : `RobuxShopOn(true)`, profil au-delà du carnet, `RobuxReceipt("T1")` deux fois. Attendu : 1er Saved,
  2e Duplicate ; solde crédité une fois ; `RobuxShop()` -> 1 reçu.
- TC-RS-02 Achat avant carnet : profil au Réveil, `RobuxReceipt("T2")`. Attendu : PackDeferred, pas d'argent ; prime au carnet.
- TC-RS-03 Pass ×2 pendant le ×2 du pack : `RobuxReceipt("T3")`, attendre 60 s, `RobuxPass("X2")`. Attendu : X2Converted au
  prorata, `PackX2Active` faux, `spendMultiplier` = autres temporaires seulement.
- TC-RS-04 Motoneige du pack (B1) : profil palier 1, `RobuxReceipt("T4")`, SnowmobileStart. Attendu : la motoneige sort.
- TC-RS-05 Fenêtre 24 h : `RobuxPackReset`, carnet, `RobuxShop()` -> Offered + PackEndsAt = offre + 86 400.
- TC-RS-06 Départ pendant l'écriture : `RobuxReceipt("T5")` puis quitter aussitôt ; revenir, `RobuxReceipt("T5")`. Attendu : Duplicate.
- TC-Q-01 `QuestsOn`, `QuestEvent` jusqu'à finir une quête, envoyer QuestCollect deux fois. Attendu : 2e « Owned ».
- TC-Q-02 `QuestsRewind 1` avec une quête finie non récupérée. Attendu : Notice QuestsCollected, nouveau tirage, 0 € pour le jour.
- TC-Q-03 `QuestsRewind 7` avec une hebdomadaire finie. Attendu : prime ≤ BonusCap, versée une fois.
- TC-OFF-01 `OfflineSimulate` 9 h au palier 1, puis palier ≥ 7. Attendu : 2 h comptées au palier 1 ; ≤ 8 h ; crédit ≤ plafond.
- TC-OFF-02 Profil au Réveil : `OfflineSimulate 3600`. Attendu : « Awakening », 0 centime.
- TC-ADM-01 Sur place de test (store _DEV) : Party/Mission acceptées ; place de production : refusées (log `[Admin] ... refusée`).
