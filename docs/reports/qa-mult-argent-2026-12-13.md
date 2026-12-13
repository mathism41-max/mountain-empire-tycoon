# QA argent : achats multiplicatifs DEC-172/173, lots 2 et 3 (2026-12-13)

Relecture de sécurité ARGENT (skills `roblox-security-review`, `relecture-code-ia`). Commits relus : d85d0ea3 (MultRules CREW), 3bdda3cf, 8aba1e23, 7e2fea48, 9ba148e0, et le correctif 09a4322f arrivé pendant la relecture (borne 64 seulement quand le drapeau est allumé). Plan : `docs/design/BRANCHEMENT_DEC172.md`.

**Statut de preuve : lecture du code seulement.** Je n'ai lancé ni RunAll ni Play (aucun outil Studio dans cette session) : chaque constat repose sur une ligne de code, pas sur une exécution. BuyAll.spec et MultIncome.spec sont en cours de correction par le Lead : pas relus.

## Bloquants
Aucun pour les lots 2 et 3 tels quels : le drapeau `Features.MultiplicativeBuys` est éteint (`Config/Features.luau:205`). Le constat A1 bloque en revanche l'allumage sur le place publié (lot 6).

## À corriger

**A1. Éteindre le drapeau après l'avoir allumé fait perdre de l'argent aux joueurs (contredit BRANCHEMENT §3, ligne 50 : « retour en arrière sûr »).**
- Cause : `EconomyRules.luau:479` ne relève la borne `MaxPaid` avec `MultPaidCeiling` que si `MultPrices.Enabled()` est vrai.
- Au chargement, `ConstructionService.luau:1362-1370` et `LiftService.luau:775-779` rognent `paid` à cette borne, puis la sauvegarde garde la valeur rognée.
- Scénario : avec le drapeau allumé, un joueur achète `UP:Rental/Gear#1..24` (environ 4e9 au total, contre un ancien plafond de quelques 1e5). On éteint le drapeau, le joueur recharge : `paid` est rogné et l'anomalie « paidClamped » est journalisée. À la démolition, il récupère bien moins que ce qu'il a payé, et c'est définitif.
- Correctif proposé (Lead) : lire `MultPaidCeiling` dans `MaxPaid` sans condition de drapeau. C'est une borne anti-corruption ; le remboursement reste `paid`, donc aucun gain possible.
- Ce correctif change la valeur de `MaxPaid` quand le drapeau est éteint. Ça ne change aucun montant versé tant qu'aucune sauvegarde n'est abîmée, mais c'est à faire valider.

**A2. Au plafond de 1e14 (profil v17), la recette client est refusée en entier, et une anomalie est écrite à chaque seconde.**
- `EconomyRules.luau:72-73` refuse le crédit qui dépasse le plafond ; `ClipsAtCap` ne rogne que « Pack » (`:114-115`).
- `EconomyService.luau:262-266` journalise « balanceCap » puis rend false.
- Le plan lui-même (§0, ligne 19) prévoit que le solde sature environ 10 min après la fin du contenu. Le solde reste alors figé juste sous 1e14 et le journal se remplit.
- À trancher (Lead et économie) : rogner « Customer » au plafond, ou ne journaliser qu'une fois par session.

**A3. Le seuil largeCredit d'un profil v17 ne redescend jamais.**
- `VisitorService.luau:665-669` envoie `reference = nil` quand le facteur vaut 1. Or `EconomyService.luau:192-193` ne met `multReferences` à jour que si la référence n'est pas nil.
- Après la démolition du télésiège (ouvreurs perdus, facteur ramené à 1), le seuil garde l'ancienne valeur, plus haute. La garde devient laxiste, sans effet sur l'argent : elle ne fait que journaliser.
- Correctif : effacer `multReferences[player]` quand `referenceCents == nil` et que le drapeau est allumé.

## Remarques
- **R1. Petit gain unique lors de l'allumage.**
  - `BUILD:MulledWineStand` passe à 19 500 dans l'échelle (`EconomyMult.luau:40`, rang 4), contre 30 000 aujourd'hui (`EconomyProgression.luau:1763`).
  - Un ancien profil peut démolir (remboursé 30 000) puis racheter (19 500) : +10 500, une seule fois. Ce n'est pas une boucle : ensuite `paid` vaut 19 500.
  - Le test « pas de boucle » (`MultPrices.spec.luau:269-280`) ne compare que des prix lus avec le même état du drapeau, ce qui ne prouve rien : il manque le cas « payé avec le drapeau éteint, racheté avec le drapeau allumé ».
- **R2. Courbe B et achats multiplicatifs ensemble : anomalies en boucle.** `VisitorService.luau:667` multiplie R_ref par le facteur des achats ; `RenownRules.RefPlausible` échoue alors à chaque publication (anomalie « refImplausible », `EconomyService.luau:197-202`). Sans effet aujourd'hui : la courbe B est éteinte (`EconomyRenown.luau:66`).
- **R3. Facteur en retard de 5 s au plus.** Une plaque offerte (`EconomyService.luau:510-511`, chemin « Free » sans `markMultDirty`) ou une démolition d'objet offert ne marque pas le cache. La recette suit le bon facteur au bout de `MULT_STALE_SECONDS` = 5 s. Effet négligeable.
- **R4. Code mort.** `CustomerSpend.ItemsFactor` (`:124`) n'est plus appelé et sa signification a changé (facteur des achats inclus). À supprimer, ou à garder en commentant qu'il ne doit pas être passé à `SpendRules.Apply`.
- **R5. Question pour l'économie : la remise de l'arbre s'applique aux prix de l'échelle.** `UpgradeRules.Discounted` est appelé après `PriceOr` (`UpgradeRules.luau:175-179`, et de même dans `CrewRules`), jusqu'à −90 %. Les prix en jeu peuvent donc être plus bas que ceux du simulateur.
- **R6. Taille de sauvegarde non mesurée.** `paid` et `cents` passent à 13 chiffres (budget DEC-065 : 24 576 octets).

## Vérifié sans défaut (lecture du code)

**(a) Drapeau éteint : le code fait les mêmes calculs qu'avant, au centime près.**
- `MultRules.CustomerCredit` (`MultRules.luau:284-293`) : même branche et même ordre d'opérations quand le facteur vaut 1.
- `CustomerSpend.ApplyItems` (`:139-143`) : `ApplyFactor(x, 1)` rend `x`.
- Seuil earnRate (`EconomyRules.luau:718-723`, `:762-763`) : `permanentOf` rend le produit d'avant, et `min(…, MaxSafe)` n'est jamais atteint.
- `largeCredit` (`EconomyService.luau:270-274`) et `UpgradeCost` (`:505`) : inchangés.
- `CheckStep` (`UpgradeRules.luau:171`, `:175`) et `PriceOr` (`MultPrices.luau:44-50`) : inchangés.
- Plafonds `buildCeilings` (prix `samePrice`) : inchangés.

**(b) Drapeau allumé : pas de dérive des montants.**
- Facteur borné à [1, 1e12] (`MultRules.luau:48`, avec `finite`).
- Crédits bornés à `MaxCents` (`:287`, `:300`) ; seuils bornés à 2^53 − 1.
- Le remboursement ne dépasse jamais le payé (`RefundFor` / `ClampPaid`).
- La garde earnRate ne bloque jamais : elle journalise seulement (`EconomyService.luau:154-161`).
- Les 226 prix de l'échelle sont des entiers multiples de 10, entre 13 200 et 1,06e13 (vérifié par un script Python sur `EconomyMult.luau`), donc aucun arrondi au-dessus de la borne.
- La borne de 64 est appliquée (`UpgradeRules.luau:171`).

**(c) Ancien profil chargé avec le drapeau allumé : rien n'est rogné.**
- `MaxPaid` prend le max avec l'ancienne borne (`EconomyRules.luau:479-481`).
- Les clés `UP:`, `LVL:` et `BUILD:` du plafond sont les mêmes que celles des prix débités.
- Les plaques sont rachetées au rang de chaque ligne (`PadService.luau:342`), et l'échelle commence après les rangs des plaques.

**(d) Pas d'API inventée, le serveur décide de tous les prix.**
- Aucune API Roblox inventée ; pas de cycle de `require` (`CustomerSpend` → `EconomyService` → `PlayerDataService`).
- Aucun prix ne vient du client : `BuyStep` ne reçoit que `spec.price` (`PadService.luau:629`) ou nil, et les `CheckBuy` reçoivent `data.cents`, la valeur du serveur.

## Non vérifié
- RunAll et Play n'ont pas été lancés ; aucun test de 20 min sans anomalie (critère du lot 2).
- La saturation à 1e14 n'a pas été mesurée.
- `WithEnabled` est exposé en production : seuls les specs l'appellent (vérifié par grep), donc rien à signaler.
