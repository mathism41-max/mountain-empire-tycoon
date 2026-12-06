# Revue de sécurité — Jalon 3 (vallée greybox, construction de base)

Auteur : qa-engineer · Date : 2026-12-06 · Branche `prototype-d3`, commit `2d6c511`.
Méthode : relecture statique avec la checklist `roblox-security-review`, recoupée avec les faits vérifiés en jeu par le Studio Director (82/82 tests unitaires ; refus `Locked`, `Overlap`, `OutOfZone`, `Invalid` pour une rotation hors 0..23, `Cap` ; démolition remboursée à 100 % ; reconstruire le café ne repaie pas la prime ; après relance, bâtiments reconstruits et solde identique ; ouverture forcée non sauvegardée). Références : GDD §3, §5, §8 (critères 7, 10, 13, 16) ; TechnicalArchitecture §4, ConstructionService (l. 55) et §8 ter ; `docs/reports/security-jalon2.md`.

**Statut des constats : relecture du code. Le QA n'a rien exécuté dans Studio.** La seule vérification exécutée est la recherche statique de E2-05 (voir plus bas, sortie citée). Les constats « latents » ne sont pas exploitables aujourd'hui : ils le deviennent dès qu'un service écoute `EconomyService.BalanceChanged`.

## Périmètre relu
`src/shared/Types/Network.luau`, `src/shared/Net.luau`, `Utilities/RateLimiter.luau`, `Utilities/Guard.luau`, `Utilities/ConstructionRules.luau`, `Utilities/BuildGeometry.luau`, `Utilities/BuildingModels.luau` (physique), `Utilities/StationCodec.luau`, `Utilities/StationRules.luau`, `Utilities/EconomyRules.luau`, `Config/Buildings.luau`, `Config/Limits.luau`, `Config/World.luau`, `Config/Economy.luau` (contrôles de chargement), `Types/Station.luau`, `Types/PlayerData.luau` (E2-02, E2-03), `Types/ClientContract.luau` (`ActionResult`), services `ConstructionService`, `StationService`, `ValleyService`, `EconomyService`, `ObjectiveService`, `PlayerDataService` (`MarkDirty`, `GetProfile`), `DebugService` (garde Studio) ; client `BuildController` (délai d'attente seulement) ; `tools/studio/BuildGreybox.luau` (disposition des vallées et des zones) ; specs `Economy.spec`, `PlayerData.spec`.

## Synthèse
| Gravité | Nombre | Constats |
|---|---|---|
| Critique | 0 | — |
| Haute | 0 | — |
| Moyenne | 1 | E3-01 (démolition : remboursement crédité avant le retrait, double remboursement possible par réentrance, même défaut que E2-01) |
| Basse | 5 | E3-02 à E3-06 |
| Remarques | 5 | sans gravité |

Aucun chemin trouvé par lequel un **client** fixe un prix, se fait rembourser plus que payé, démolit deux fois le même objet, construit hors de sa zone ou dans la vallée d'un autre, ou touche deux fois une prime. Les deux Remotes ne transportent que des intentions, validées deux fois (Net + `ConstructionRules.IsValidIntent`), et chaque décision est prise dans un pas synchrone.

## Points demandés : verdict

| Point | Verdict (code) | Où |
|---|---|---|
| Contournement du prix | **Conforme** : le prix vient de `Config/Buildings` (lui-même tiré de `Config/Economy`) ; aucun montant n'est lu du client ; `paid = spec.cost` | `ConstructionService.luau:149, 169, 179` |
| Remboursement > payé | **Conforme** pour un objet posé en jeu (`paid * 100 / 100`). Deux réserves hors client : pourcentage non vérifié dans la Config (E3-05), `paid` d'une sauvegarde borné seulement par `MaxCents` (E3-04) | `ConstructionRules.luau:150-153` |
| Démolition d'un objet offert | **Conforme** (0 %, aucun crédit si remboursement nul). Non testable en jeu : aucun objet offert n'est créé au jalon 3 (`gifted = false`) | `ConstructionRules.luau:151`, `ConstructionService.luau:180, 225` |
| Double démolition | **Conforme en séquence** : la seconde demande ne trouve plus l'identifiant (`Invalid`). **Fragile par réentrance** (E3-01) | `ConstructionService.luau:214-222, 225-228` |
| Hors zone | **Conforme** : centre et 4 coins dans une zone `Building` (`CheckPlacement`), puis terrain sous centre et coins (`hasGround`), sur la position arrondie au demi-stud (celle qui est sauvegardée et revalidée au chargement) | `ConstructionService.luau:151-165`, `ConstructionRules.luau:136` |
| Vallée d'un autre joueur | **Conforme** : zones de SA vallée seulement (zone déclarée pour une autre vallée ignorée), vallée occupée par le joueur et reconstruite (`ownValley`) ; `Remove` ne cherche que dans SA station. Disposition greybox : origines à 400 studs d'écart, zone `Building` de ±150 studs en X, donc 100 studs au moins entre les zones de deux vallées voisines (une emprise doit rester entièrement dans sa zone) | `ValleyService.luau:109-113`, `ConstructionService.luau:120-127, 211-219`, `BuildGreybox.luau:22, 59-66` |
| NaN, infini, valeurs énormes | **Conforme** : `Guard.OneOf` (genre), `NumberInRange` (x, z finis dans ±4096), `Integer` (rot 0..23, id 1..2^31-1) dans Net, puis `IsValidIntent` dans `Place` (défense en profondeur, appelée aussi par `MET_Debug`) ; `nextId > MaxId` → `Cap` | `ConstructionService.luau:146, 166, 208, 311-320`, `Guard.luau` |
| Spam | **Conforme** : seau de 5 appels, rechargé de 2 par seconde, par joueur et par Remote, consommé avant la validation ; seaux vidés au départ (clés faibles en plus) ; sauvegarde regroupée (au plus une écriture par joueur toutes les 10 s) ; client : attente de 3 s si aucune réponse | `Network.luau:50, 57`, `Net.luau:85-96, 141-145`, `PlayerDataService.luau:608-621`, `BuildController.luau:84` |
| Objectif payé deux fois | **Conforme** (E2-01 corrigé) : `BuildRental` / `BuildCafe` à la pose, et à la reconstruction seulement si non réussi | `ConstructionService.luau:193-195, 295-300`, `EconomyRules.luau:108-124` |
| Sauvegarde / modèles | **Conforme dans le cas normal** : solde, enregistrement et `nextId` modifiés dans le même pas synchrone ; modèles reconstruits depuis la sauvegarde ; codage identique (demi-stud). Réserves : E3-01 (mauvais enregistrement retiré sous réentrance), E3-03 (revalidation destructive) | `ConstructionService.luau:169-191, 257-303`, `StationCodec.luau` |
| Fuite d'instances | **Aucune trouvée** : modèle détruit à la démolition ; dossier `Station` vidé au départ ; état `built` oublié au départ et à la libération ; connexions de personnage déconnectées ; Parts ancrées (pas de propriété réseau client) | `ConstructionService.luau:229-233, 348-359`, `ValleyService.luau:277-291`, `BuildingModels.luau:42` |

## Vérification des corrections du jalon 2

| Constat | Verdict | Preuve |
|---|---|---|
| E2-01 (prime avant marquage) | **Clos** : marquage, puis paiement, puis démarquage si refus | `EconomyRules.luau:108-124` ; test `Economy.spec.luau:294-317` (réentrance → `AlreadyCompleted`), 82/82 en jeu (Studio Director) |
| E2-02 (v2 réétiqueté v1) | **Clos, avec un écart accepté**. Le QA proposait de refuser aussi `euros` non numérique ; le développeur refuse seulement `euros` absent ou la présence d'un champ v2 (`cents`, `objectivesCompleted`, `startingBalanceGranted`), et laisse migrer un `euros` corrompu (assaini à 0, correction journalisée). **Écart sans risque pratique** : un vrai v2 contient toujours `cents` et `startingBalanceGranted` (`PlayerData.Default`, `reconcile`), donc il est refusé quoi qu'il arrive ; seul un enregistrement de forme v1 passe | `PlayerData.luau:180-199` ; test `PlayerData.spec.luau:386-406` |
| E2-03 (drapeau absent ou corrompu) | **Clos** : repli `true` et correction journalisée même si le champ est absent ; seule la migration v1 pose `false` | `PlayerData.luau:249-264, 393-402` ; test `PlayerData.spec.luau:408` |
| E2-04 (`Starting`/`Objective` publics) | **Clos** : `Credit` public limité à `Customer`, `Refund`, `Debug` ; payeur d'objectif remis une seule fois (assert) | `EconomyService.luau:150-172`, `EconomyRules.luau:70-74` ; test `Economy.spec.luau:332`. Reste : `Refund` est public sans garde « une seule fois » ; sa sûreté dépend de l'appelant (E3-01, E3-04) |
| E2-05 (vérification statique) | **Ouvert** (aucun test dans `tests/integration/`), **mais vérifié à la main pour ce jalon** | Commande ci-dessous : 0 écriture d'argent hors propriétaires |

Vérification E2-05 exécutée par le QA (Git Bash, racine du dépôt) :
```
grep -rn -E '\.cents\s*[-+]?=[^=]|startingBalanceGranted\s*=[^=]|totalEarned\s*[-+]?=[^=]|totalSpent\s*[-+]?=[^=]|objectivesCompleted\[[^]]*\]\s*=[^=]' src \
  | grep -v -E 'EconomyService.luau|ObjectiveService.luau|Types/PlayerData.luau'
→ (aucune sortie)
grep -rn -E 'station\.(buildings|nextId)\s*[-+]?=[^=]|table\.(insert|remove)\(\s*(station\.)?buildings' src
→ ConstructionService.luau:182, 183, 228, 278 ; StationCodec.luau:142, 191 (seuls propriétaires attendus)
```

---

## Constats

### E3-01
`[GRAVITÉ: moyenne (latente : aucun écouteur de BalanceChanged aujourd'hui)] src/server/Services/ConstructionService.luau:223-233 (avec EconomyService.luau:95-98 et Signal.luau, Fire = task.spawn) — la démolition crédite le remboursement AVANT de retirer l'objet : double remboursement par réentrance, et retrait du mauvais enregistrement`

- **Problème.** `Remove` trouve la position (l. 214-219), appelle `EconomyService.Credit(player, refund, "Refund")` (l. 225), puis seulement ensuite `table.remove(buildings, position)` (l. 228). `Credit` émet `BalanceChanged`, dont chaque écouteur s'exécute **immédiatement** par `task.spawn`, jusqu'à son premier yield, avant le retour dans `Remove`. Pendant ce temps, l'objet est toujours dans la station. C'est exactement le motif de E2-01, reproduit ici ; TechnicalArchitecture l. 55 le décrit même comme voulu (« remboursement **crédité d'abord** »).
- **Scénario 1 (argent créé).** Un futur écouteur de `BalanceChanged` (HUD serveur, VisitorService, évaluateur d'objectifs, outil d'analyse) déclenche par un chemin quelconque une démolition du même objet (ex. « démolir automatiquement une décoration invalide », ou une file d'intentions traitée dans l'écouteur). Le second `Remove(id)` trouve encore l'objet : 100 € de café remboursés deux fois.
- **Scénario 2 (sauvegarde incohérente).** L'écouteur démolit un **autre** objet placé avant celui-ci dans la liste : la liste se décale, puis `table.remove(buildings, position)` retire le mauvais enregistrement, alors que le modèle détruit (l. 229-233) est celui de l'objet demandé. Résultat : un objet payé disparaît de la sauvegarde sans remboursement, et un modèle orphelin reste visible jusqu'au départ.
- **Correctif proposé** (lead-luau-developer). Appliquer la règle d'E2-01 : retirer d'abord, rembourser ensuite, réinsérer si le crédit est refusé.
  ```luau
  local record = table.remove(buildings, position) :: BuildingRecord
  local refund = ConstructionRules.RefundFor(record)
  if refund > 0 and not EconomyService.Credit(player, refund, "Refund") then
      table.insert(buildings, position, record) -- aucun yield entre retrait et réinsertion
      return false, "Cap", nil, record
  end
  -- puis destruction du modèle, MarkDirty, BuildingsChanged
  ```
  Mettre à jour TechnicalArchitecture l. 55 (« retrait d'abord, remboursement ensuite ») et écrire en §3 la règle générale proposée au jalon 2 : « tout état qui empêche un second paiement est posé **avant** le crédit ». Test à ajouter (doublure ou intégration Studio) : un écouteur de `BalanceChanged` qui rappelle `Remove(id)` reçoit `Invalid` et le solde n'augmente qu'une fois.

### E3-02
`[GRAVITÉ: basse (latente)] src/server/Services/ConstructionService.luau:154-183 — la pose débite AVANT d'enregistrer l'objet : un appel réentrant contourne plafond et chevauchement`

- **Problème.** Les contrôles `Cap` et `Overlap` portent sur `station.buildings` (l. 154-159), puis `TryDebit` émet `BalanceChanged` (l. 169), puis l'objet est ajouté (l. 183). Un écouteur qui rappelle `Place` pendant le débit voit une liste sans le premier objet.
- **Scénario.** Deux cafés posés au même endroit (plafond 1 dépassé, chevauchement), chacun payé. Pas d'argent créé, mais une sauvegarde hors règles ; au chargement suivant, `Revalidate` retire le second et le rembourse (l. 265-289), donc l'effet est corrigé à la relance.
- **Correctif proposé** (lead-luau-developer). Même ordre que E3-01 : construire l'enregistrement, l'insérer et incrémenter `nextId`, puis `TryDebit` ; si le débit échoue, retirer l'enregistrement et rendre `nextId`. Ou, plus simple, une garde par joueur `busy[player]` posée en entrée de `Place`/`Remove` et levée en sortie (aucun yield entre les deux), qui refuse tout appel réentrant.

### E3-03
`[GRAVITÉ: basse (intégrité des données, erreur de carte)] src/server/Services/ConstructionService.luau:257-292 ; src/server/Services/ValleyService.luau:155-157 — la revalidation au chargement démolit et sauvegarde sans garde-fou`

- **Problème.** Au chargement, tout objet jugé hors zone, en chevauchement ou sans terrain est retiré, remboursé et écrit sur disque 10 s plus tard (`MarkDirty`). `readValley` accepte une vallée dès qu'elle a **une** zone `Building`, quelle que soit sa taille ou sa position.
- **Scénario.** Une mise à jour de la place déplace, rétrécit ou supprime par erreur une Part de zone (ou son attribut `ZoneKind`), ou décale une `Origin`. Chaque joueur qui se connecte voit toute sa station démolie : la valeur est conservée (remboursement), mais la disposition est perdue définitivement. Une erreur de terrain sous l'emprise (`hasGround`) a le même effet. Seule une restauration par l'historique des versions du DataStore permet de revenir en arrière.
- **Correctif proposé** (lead-luau-developer). Garde-fou de quarantaine : si la revalidation retirerait plus d'une part donnée de la station (ex. > 25 % des objets, ou n'importe quel objet de `kind` `Service`), ne rien rembourser ni écrire. Garder les enregistrements tels quels, ne pas créer leurs modèles, journaliser une anomalie `rebuildQuarantine` et refuser `Place`/`Remove` pour ce joueur pendant la session. Ajouter aussi à `readValley` une vérification minimale de la zone `Building` (taille attendue, centre dans le gabarit de la vallée). Cas manuel à ajouter : déplacer la zone dans une copie de la place de test, se connecter avec un profil `_DEV` qui a des bâtiments, vérifier que rien n'est écrit.

### E3-04
`[GRAVITÉ: basse (aucun vecteur client)] src/shared/Utilities/StationCodec.luau:53-55, 69 ; src/shared/Utilities/ConstructionRules.luau:150-153 — paid relu sur disque n'est borné que par MaxCents : remboursement arbitraire depuis une sauvegarde corrompue`

- **Problème.** `isPaid` accepte tout entier de 0 à 1e14. `RefundFor` rembourse ce montant sans le comparer au catalogue.
- **Scénario.** Un enregistrement édité à la main ou corrompu (`paid = 10 000 000` pour un banc) : une démolition verse 100 000 €. Seule trace : l'anomalie `largeCredit`, qui ne bloque pas. Même famille que E2-02 et E2-03 (D11 : pas d'argent qui ne vient pas des clients).
- **Correctif proposé** (lead-luau-developer, plafond à valider par game-economy-designer). À la reconstruction, borner `paid` au maximum légitime du genre et du niveau (prix de base + améliorations de la Config), avec une correction journalisée (`sanitized`). Dans `RefundFor`, rembourser `min(paid, maxPayable(kind, level))`. Test : un enregistrement `paid` énorme → borné, une correction.

### E3-05
`[GRAVITÉ: basse (erreur de configuration)] src/shared/Config/Economy.luau:302-303, 322-331 — DemolishRefundPercent et GiftedRefundPercent ne sont pas vérifiés au chargement`

- **Problème.** Les contrôles de chargement vérifient les primes et le solde de départ, pas les pourcentages de remboursement.
- **Scénario.** Une faute de frappe (`DemolishRefundPercent = 110`, ou `GiftedRefundPercent = 100`) transforme chaque cycle poser/démolir en source d'argent infinie, limitée seulement par le débit de la Remote (environ 2 cycles par seconde).
- **Correctif proposé** (lead-luau-developer). Ajouter : `assert(Economy.DemolishRefundPercent >= 0 and Economy.DemolishRefundPercent <= 100)`, de même pour `GiftedRefundPercent`, et `GiftedRefundPercent <= DemolishRefundPercent`. Test unitaire de la Config.

### E3-06
`[GRAVITÉ: basse (écart avec le GDD)] docs/GDD.md:43 ; src/server/Services/ConstructionService.luau:131-197 — la distance entre le joueur et l'objet n'est pas vérifiée`

- **Problème.** Le GDD §5 dit : « le serveur valide tout (zone, chevauchement, fonds, **distance**) ». `Place` et `Remove` ne regardent pas où se trouve le personnage.
- **Impact.** Aucun pour la sécurité : la construction reste confinée à la vallée du joueur, avec la caméra de construction vue de dessus. C'est un écart entre la spec et le code, à trancher.
- **Correctif proposé.** Décision du Studio Director avec game-economy-designer : soit retirer « distance » du GDD (la vue de dessus rend ce contrôle inutile), soit ajouter un contrôle serveur (personnage présent dans la vallée, ou à moins de N studs).

### Remarques (sans gravité)
- **Rejets Net sans réponse.** Un appel refusé pour débit ou arguments invalides ne reçoit pas d'`ActionResult` (`Net.luau:85-96`). Le client se débloque au bout de 3 s (`BuildController.luau:84`) : acceptable, à documenter dans le contrat (§4).
- **`totalSpent` gonflé par les cycles poser/démolir** (`EconomyService.luau:191-193` ; `Refund` ne le décrémente pas et ne compte pas en gains). Aucune condition d'objectif ne l'utilise aujourd'hui (`Economy.luau:238-297`). À garder en tête si une statistique ou un classement « dépensé » apparaît.
- **Ouverture forcée et primes en Studio.** Avec `ForceOpen`, poser le café paie `BuildCafe` et l'objet reste sauvegardé dans `MET_PlayerData_DEV`, puis il est reconstruit station fermée (`Revalidate` ne revérifie pas le déblocage, c'est voulu). Sans effet en ligne : `SetForceOpen` est refusé hors Studio (`StationService.luau:186-190`). J1-03 (Team Test) est toujours ouvert.
- **Bâtiment posé sur un personnage.** Les Parts sont ancrées et `CanCollide`. Un objet posé sur un visiteur de la vallée le déplace ou le coince. Pas de vecteur de triche, mais un geste de nuisance possible une fois que les visites entre joueurs arriveront (D8) : prévoir un refus si un personnage est sous l'emprise.
- **Performance (pour la revue perf).** 40 lampadaires par vallée, chacun avec une `PointLight`, soit jusqu'à 240 lumières dynamiques sur 6 vallées (`BuildingModels.luau:235`). À mesurer sur mobile avant de confirmer le plafond de 40.

## Actions proposées (par ordre)
1. E3-01 et E3-02 (lead-luau-developer) : retirer/enregistrer avant le mouvement d'argent (ou garde `busy` par joueur), avec un test de réentrance. **À faire avant le premier écouteur de `BalanceChanged`** (VisitorService ou HUD serveur).
2. E3-05 (lead-luau-developer) : assertions sur les pourcentages de remboursement (5 minutes, aucun risque).
3. E3-04 (lead-luau-developer + game-economy-designer pour le plafond) : borne de `paid` à la reconstruction.
4. E3-03 (lead-luau-developer) : quarantaine de la revalidation et contrôle minimal des zones.
5. E3-06 (Studio Director + game-economy-designer) : trancher « distance » dans le GDD.
6. E2-05 (Studio Director → QA) : accord pour transformer les deux recherches ci-dessus en vérification automatique dans `tests/integration/`.
7. Propriétaire, cas à exécuter dans Studio (store `_DEV`) quand E3-01 sera corrigé : démolir deux fois de suite le même objet très vite (manette, carré maintenu) → un seul remboursement ; `MET_Debug` `Remove` d'un identifiant d'un autre joueur (2 joueurs en local) → `Invalid`, aucun crédit.
