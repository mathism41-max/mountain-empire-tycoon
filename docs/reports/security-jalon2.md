# Revue de sécurité — Jalon 2 (socle économique D11)

Auteur : qa-engineer · Date : 2026-12-06 · Branche `prototype-d3`, commit `9e50be2` (code de `cead355`).
Méthode : relecture statique avec la checklist `roblox-security-review`, recoupée avec le playtest du Studio Director (`docs/reports/point-jalon2-2026-12-06.md`). Références : DEC-012 (D11), DEC-013, DEC-014 ; GDD §5, §6, §8 (critères 6, 7, 11, 12, 16) ; TechnicalArchitecture §3 à §5 et §8 bis.

**Statut des constats : relecture du code. Le QA n'a rien exécuté** : aucun runtime Luau n'est installé hors Studio (`command -v lune luau luau-analyze` : rien ; `%LOCALAPPDATA%\RobloxTools\bin` ne contient que rojo, selene, stylua). Les seuls comportements prouvés sont ceux du playtest cité (54/54 tests unitaires, prime unique, refus `Unknown`, débit trop grand refusé, persistance de 695,00 € sans second versement des 180 €). Le reste se vérifie avec `tests/manual/JALON2_TESTS.md`.

## Périmètre relu
`src/shared/Config/Economy.luau`, `Config/Limits.luau`, `Types/Economy.luau`, `Types/PlayerData.luau`, `Types/Network.luau`, `Types/ClientContract.luau`, `Utilities/EconomyRules.luau`, `Utilities/StationCodec.luau`, `Utilities/Signal.luau`, `Utilities/Lifecycle.luau`, `src/shared/Net.luau`, `src/server/Services/EconomyService.luau`, `ObjectiveService.luau`, `PlayerDataService.luau`, `DebugService.luau`, `src/client/Controllers/DebugController.luau`, `tests/unit/Economy.spec.luau`, `PlayerData.spec.luau`.

## Synthèse
| Gravité | Nombre | Constats |
|---|---|---|
| Critique | 0 | — |
| Haute | 0 | — |
| Moyenne | 1 | E2-01 (prime versée avant que l'objectif soit marqué : double paiement possible par réentrance) |
| Basse | 4 | E2-02 à E2-05 |
| Remarques | 4 | sans gravité |

Aucun chemin ne permet à un **client** de créer, débiter ou réclamer de l'argent : le catalogue ne contient qu'`ActionResult` (ToClient), le serveur ne lit jamais l'attribut `Cents`, et `MET_Debug` n'existe qu'en Studio. Les constats portent sur la robustesse côté serveur. Ils comptent d'autant plus que les jalons suivants vont brancher de nouveaux appelants (construction, visiteurs) sur `Credit` et `Complete`.
J1-04 (tutoriel décidé par le client) est **clos** : `TutorialAdvance` est supprimée (`Types/Network.luau:30-44`, catalogue réduit à `ActionResult`).

## Points demandés : verdict

| Point | Verdict (code) | Où | Preuve en jeu |
|---|---|---|---|
| Seule porte d'entrée de l'argent | **Conforme par convention, non imposé** (E2-05) | Recherche des écritures de `.cents`, `totalEarned`, `totalSpent`, `startingBalanceGranted`, `objectivesCompleted[...] =` dans `src/` : seules `EconomyService.luau:134, 136, 159, 161, 183, 185` et `ObjectiveService.luau:66` (plus les défauts et la migration de `PlayerData.luau`). Aucune lecture serveur de l'attribut `Cents` pour décider. | Remotes côté client : `ActionResult` seule (playtest) |
| Raison `Debug` refusée hors Studio | **Conforme** (deux barrières) | `EconomyService.luau:115-118` et `150-153` (`IS_STUDIO` lu une fois, l. 46) ; `DebugService.luau:232-234` ne crée pas `MET_Debug` hors Studio ; BindableFunction dans `ServerScriptService`, non répliqué. Branche de refus **impossible à tester** : en Studio, `IsStudio()` est vrai ; en ligne, aucun appelant n'existe. Team Test : J1-03 toujours ouvert. | Non prouvé en ligne (TC-J2-11) |
| Prime unique et atomique | **Conforme dans le cas normal, fragile par réentrance** (E2-01) | Vérification, crédit et ajout dans le même pas synchrone (`ObjectiveService.luau:58-68`) ; prime et drapeau partent dans le même instantané. Mais crédit **avant** le marquage. | Second `CompleteObjective` refusé `AlreadyCompleted` (playtest) |
| Plafond `MaxCents` | **Conforme** | `EconomyRules.luau:25-31` (montant ≤ 1e14), `:40` (solde final ≤ 1e14, refus sans modification) ; anomalie `balanceCap` (`EconomyService.luau:122-124`) ; prime refusée → objectif non marqué (`ObjectiveService.luau:63-65`). Tous les calculs restent < 2^53 (entiers exacts). | Test unitaire « plafond MaxCents refusé » ; en jeu : TC-J2-05 |
| Centimes entiers | **Conforme** | `IsValidAmount` : nombre, non NaN, > 0, ≤ MaxCents, entier (`EconomyRules.luau:25-31`) ; Config vérifiée au chargement (`Economy.luau:318-331`) ; chargement : bornage et arrondi (`PlayerData.luau:210-228`, `366`). | Tests unitaires ; en jeu : TC-J2-04 |
| Migration v1 → v2 | **Conforme pour un vrai v1**, destructrice pour un enregistrement mal étiqueté (E2-02) | `PlayerData.luau:180-199`. | Profil de test migré, 180 € versés une fois (playtest) |
| Solde de départ une seule fois | **Conforme**, sauf drapeau absent ou corrompu (E2-03) et appel direct à `Credit(..., "Starting")` (E2-04) | Drapeau posé avant le crédit, annulé si refus (`EconomyService.luau:181-188`). Après un plantage avant la 1re sauvegarde, le disque contient `cents` d'avant **et** `startingBalanceGranted = false` : le nouveau versement est cohérent, sans doublon. | Relance : pas de second versement (playtest) |
| Concurrence sauvegarde / crédit | **Conforme** | Instantané synchrone avant `UpdateAsync` (`PlayerDataService.luau:467`). Toute mutation pendant l'écriture est rattrapée (`MarkDirty` → `saveRequested`, l. 518-547). Crédit refusé dès le départ du joueur ou la perte du verrou (`GetProfile` renvoie nil, l. 600-606). Perte possible après un plantage : au plus ~10 s de mouvements, prime et objectif **ensemble** (cohérent). | Non prouvé : TC-J2-06, TC-J2-07 |

---

## Constats

### E2-01
`[GRAVITÉ: moyenne (latente : aucun écouteur aujourd'hui)] src/server/Services/ObjectiveService.luau:63-66 (avec src/shared/Utilities/Signal.luau, Fire = task.spawn) — la prime est versée avant que l'objectif soit marqué réussi : un écouteur synchrone peut la faire payer deux fois`

- **Problème.** `Complete` appelle `EconomyService.Credit` (l. 63), puis seulement ensuite `completed[objective.id] = os.time()` (l. 66). `Credit` émet `BalanceChanged` (`EconomyService.luau:92`). `Signal.Fire` lance chaque écouteur par `task.spawn`, qui l'exécute **immédiatement**, jusqu'à son premier yield, avant de revenir dans `Complete`. Pendant ce temps, l'objectif n'est pas encore dans l'ensemble.
- **Scénario.** Au jalon suivant, un évaluateur d'objectifs écoute `BalanceChanged` (ou un signal émis à l'intérieur du crédit) et appelle `Complete` pour tout objectif dont la condition est remplie. Il rappelle `Complete(player, "BuildCafe")` pendant le premier versement : `CanCompleteObjective` accepte, la prime de 30 € est versée **deux fois**. Le test unitaire « prime versée une seule fois » ne le voit pas, car il teste `EconomyRules` sans signal.
- **Correctif proposé** (lead-luau-developer). Même principe que le solde de départ (`EconomyService.luau:183-186`) : marquer d'abord, créditer ensuite, annuler si le crédit échoue :
  ```luau
  completed[objective.id] = os.time()
  if not EconomyService.Credit(player, objective.reward, "Objective") then
      completed[objective.id] = nil
      return false, "PaymentFailed"
  end
  ```
  Test à ajouter (unitaire avec doublures, ou intégration Studio) : un écouteur de `BalanceChanged` qui rappelle `Complete` avec le même identifiant doit recevoir `AlreadyCompleted`, et le solde ne doit augmenter qu'une fois. Règle à écrire dans TechnicalArchitecture §3 : « tout état qui empêche un second paiement est posé **avant** le crédit ».

### E2-02
`[GRAVITÉ: basse] src/shared/Types/PlayerData.luau:133-138, 180-199 (avec reconcile l. 366-372, 382) — un enregistrement v2 étiqueté schemaVersion = 1 est « re-migré » : solde remis à 0 sans journal, objectifs effacés, solde de départ reversé`

- **Problème.** `migrateV1ToV2` ne vérifie pas qu'il lit vraiment un v1. Si `euros` est absent, `cents` devient `nil`. L'assainissement le remplace par 0 **sans correction journalisée**, car un champ absent n'est pas compté (l. 224). `objectivesCompleted` est remplacé par `{}` et `startingBalanceGranted` par `false`. Le résultat est réécrit dès le chargement (`PlayerDataService.luau:320-323`).
- **Scénario.** Restauration manuelle maladroite, ou procédure de test qui remet `schemaVersion = 1` (c'était le cas de l'extrait B, mode `restoreVersion`, de `JALON1_TESTS.md` avant cette révision, désormais corrigé). Le joueur perd son solde, puis il reçoit à nouveau 180 € et peut toucher à nouveau toutes les primes (420 €). Pas de vecteur client : il faut écrire dans le store.
- **Correctif proposé** (lead-luau-developer). Dans `migrateV1ToV2`, faire échouer la migration (`error(...)`, transformé en `MigrationFailed` par `RunMigrations` l. 283-285 → Kick, aucune écriture) si `typeof(d.euros) ~= "number"` ou si `d.cents ~= nil` ou `d.objectivesCompleted ~= nil`. Test : `Migrate` d'un enregistrement v2 réétiqueté 1 → `MigrationFailed`.

### E2-03
`[GRAVITÉ: basse] src/shared/Types/PlayerData.luau:230-238, 367-372 ; src/server/Services/EconomyService.luau:181-188 — startingBalanceGranted absent ou corrompu dans un profil déjà v2 → 180 € reversés`

- **Problème.** Le repli de `startingBalanceGranted` est `false` pour **tous** les profils, pas seulement pour ceux qui sortent de la migration v1. Si un profil v2 a ce champ absent, EconomyService reverse 180 € sans aucune trace. S'il contient une valeur invalide (ex. `"oui"`), les 180 € sont aussi reversés, avec seulement une anomalie `sanitized`.
- **Scénario.** Corruption partielle ou édition manuelle d'un enregistrement : chaque correction de ce genre offre 180 €. C'est faible au prototype, mais ça reste une source d'argent qui ne vient pas des clients (D11).
- **Correctif proposé** (lead-luau-developer). Dans `reconcile`, prendre comme repli `true` quand la version lue est déjà ≥ 2 : seule `migrateV1ToV2` pose explicitement `false`. Compter aussi un champ **absent** comme correction pour ce booléen. Tests : v2 sans le champ → `true` + 1 correction ; v1 migré → `false`, 0 correction.

### E2-04
`[GRAVITÉ: basse (défense en profondeur)] src/server/Services/EconomyService.luau:110-114 ; src/shared/Types/Economy.luau:58-59 — Credit accepte "Starting" et "Objective" de n'importe quel appelant serveur`

- **Problème.** La règle « une seule fois » est garantie par les appelants (`onProfileLoaded`, `ObjectiveService.Complete`), pas par `Credit`. Un futur service qui appelle `Credit(player, x, "Starting")` ou `Credit(player, x, "Objective")` contournerait le drapeau et l'ensemble des objectifs, et ses gains compteraient dans `totalEarned`.
- **Correctif proposé** (lead-luau-developer). Refuser `"Starting"` dans `Credit` public et le verser par une fonction locale. Pour `"Objective"`, n'accepter qu'un appel venu d'ObjectiveService : soit une fonction `CreditObjective` qui n'est exportée qu'à lui, soit une vérification statique (voir E2-05). Ajouter un test : `Credit(..., "Starting")` renvoie `false`.

### E2-05
`[GRAVITÉ: basse] src/server/Services/PlayerDataService.luau:600-606 — « seule porte d'entrée » et propriété des champs : convention non imposée`

- **Problème.** `GetProfile` renvoie la table vivante `profile.Data` à tout module serveur. Rien n'empêche techniquement un futur service d'écrire `profile.Data.cents += …` sans passer par `EconomyService` : pas de plafond, pas d'anomalie, pas d'attribut, pas de `MarkDirty`. Aujourd'hui, la recherche montre que seul EconomyService écrit ces champs (voir le tableau).
- **Correctif proposé.** (1) Le QA propose d'ajouter à la revue de chaque jalon une vérification statique, à automatiser plus tard dans `tests/integration/` (QA) ou dans un script de CI. Elle échoue si l'expression régulière `\.cents\s*[-+]?=|startingBalanceGranted\s*=|totalEarned\s*[-+]?=|totalSpent\s*[-+]?=|objectivesCompleted\[[^]]*\]\s*=` trouve une correspondance hors de `EconomyService.luau`, `ObjectiveService.luau` et `Types/PlayerData.luau`. (2) Plus tard, au choix du lead-luau-developer : `GetProfile` pourrait renvoyer une vue en lecture seule aux services non propriétaires.

### Remarques (sans gravité)
- **Solde visible par tous** : l'attribut `Cents` est posé sur l'objet `Player`, donc répliqué à tous les clients (`ClientContract.luau:11`, c'est voulu). Pas d'effet sur l'intégrité. À garder en tête si un jour un montant ne doit pas être public.
- **Anomalies non bloquantes** : `largeCredit` et `earnRate` journalisent seulement, ce qui convient au prototype. Quand `Customer` arrivera (VisitorService), le montant devra être **calculé** par le serveur à partir de la Config, jamais reçu d'une Remote. Toute nouvelle Remote ToServer passe par la checklist.
- **Team Test (J1-03, toujours ouvert)** : si `IsStudio()` était vrai sur un serveur Team Test, la raison `Debug` et `MET_Debug` y seraient actifs. Pas de vecteur client (BindableFunction serveur), mais il faut vérifier `IsStudio()` avant tout Team Test et ne jamais faire de Team Test sur la place de production.
- **Store `_DEV` partagé** : Studio et la place de test listée dans `TestPlaceIds` écrivent dans `MET_PlayerData_DEV`. L'argent de debug crédité en Studio se retrouve donc sur le serveur de test en ligne. C'est acceptable (données de test), à condition qu'une place de production ne soit **jamais** ajoutée à `TestPlaceIds`.

## Actions proposées (par ordre)
1. E2-01 (lead-luau-developer) : marquer avant de créditer, avec un test de réentrance. **À faire avant de brancher la première condition d'objectif.**
2. E2-02 et E2-03 (lead-luau-developer) : garde de migration, repli du drapeau, et leurs tests unitaires.
3. E2-04 (lead-luau-developer) : restreindre `Starting` et `Objective`.
4. E2-05 (Studio Director → QA) : accord pour une vérification statique dans `tests/integration/`.
5. Propriétaire : exécuter `tests/manual/JALON2_TESTS.md` (Studio, store `_DEV`), puis les cas en ligne quand le PlaceId de test sera dans `TestPlaceIds`.
