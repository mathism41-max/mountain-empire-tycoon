# Tests unitaires

Propriétaire : lead-luau-developer · Relecteur : qa-engineer

Tests des modules **purs** (aucun service ni Instance Roblox utilisé) :

| Spec | Module testé |
|---|---|
| `BuildGeometry.spec.luau` | `src/shared/Utilities/BuildGeometry.luau` (jalon 3 : crans de rotation de 15°, sens de rotation identique à `CFrame.Angles`, point dans une zone orientée, zone tirée d'une Part, emprise dans les zones, chevauchement 2D par axes séparateurs, repère local de la vallée, arrondi au demi-stud ; jalon 5 : contrôle minimal des zones E3-03 c `ZoneProblem`) |
| `Collision.spec.luau` | Critère 19c (risques QA R1 à R3) : `BuildGeometry.DistanceToRect` / `HeightRange`, `ConstructionRules` (refus `SpawnArea` et sa limite de 12 studs, ordre des refus, revalidation qui garde un bâtiment sur le Spawn, `FindSpawnPoint` avec et sans terrain ; refus `OnAvatar`, marge de 3 studs, visée de départ `AimStartDistance` à tout cran ; `MeasureFooting` à plat, en dévers, décoration au point le plus bas, coin sans terrain, `TooSteep` et son ordre), `LiftRules.StationSamples` |
| `Construction.spec.luau` | `Utilities/ConstructionRules.luau` (ordre des refus Invalid, Locked, Cap, OutOfZone, Overlap, TooFar, Funds ; remboursement 100 % / 0 si offert ; revalidation au chargement ; jalon 4 : distance au personnage E3-06, quarantaine du chargement E3-03), `Config/Buildings.luau` (prix = Config/Economy, objectifs), codage d'un bâtiment posé (`StationCodec`), `Utilities/StationRules.luau` (station ouverte) |
| `Economy.spec.luau` | `src/shared/Config/Economy.luau` (gelée, prix en centimes entiers > 0, valeurs du GDD §6, solde de départ = piste max + téléski, 10 primes = 420 €, D11 / DEC-013), `Utilities/EconomyRules.luau` (montant valide, débit refusé si insuffisant, jamais de solde négatif, plafond, objectif payé une seule fois, ordre libre, objectif affiché ; QA E2-01 : objectif marqué avant le crédit, réentrance, démarquage si le crédit échoue ; E2-04 : raisons de crédit réservées ; jalon 4 : E3-05 `ConfigChecks.RefundPercents`, prix de piste, E3-04 `MaxPaid`/`ClampPaid`/`RefundFor` borné ; règle E4-03 : `RefundCeilings` figés, `ConfigChecks.RefundCeilings`, `RefundBound`/`ClampToBound` après une baisse de prix ; E5-02 `ConfigChecks.SnapshotSize`) et `Utilities/Format.luau` (`Format.Money`) |
| `Guard.spec.luau` | `src/shared/Utilities/Guard.luau` (entiers, NaN, infini, chaînes) et `Utilities/RateLimiter.luau` (seau 2 / 1 par s, horloge injectée) |
| `PlayerData.spec.luau` | `src/shared/Types/PlayerData.luau` v3 (jalon 5 : migration v2 -> v3 réputation / étoiles / cadeaux, v3 réétiqueté v2 refusé, bornes ; défauts, migration v1 -> v2 dont le profil de test du jalon 1, `Encode`/`Migrate` aller-retour, migrations chaînées factices, assainissement du solde et des objectifs réussis ; QA E2-02 : v2 réétiqueté v1 refusé ; E2-03 : `startingBalanceGranted` absent ou corrompu = déjà versé) |
| `Track.spec.luau` | Jalon 4, hauteur greybox injectée : `Config/World` (conversion), `Utilities/SlopeRules` (couleur, lecture du tableau plat, piste de référence 7 160 centimes, ordre des refus, terrain manquant, aperçu, aller-retour du codec), `Utilities/LiftRules` (téléski de référence, 6 pylônes, gares permutées, ordre des refus), `StationRules.LinkGaps`, `Guard.NumberList`, `Utilities/StationLedger` (E3-02 : inscription avant débit et réentrance ; E3-01 : retrait avant crédit et réinsertion), distance à une polyligne ; jalon 5 : E4-01 / E4-02 (`StationRules.NaturalOpen` : barrière de reconstruction, quarantaine), refus `TooLong` à plat sans aucun rayon, `StationLedger.UpgradeThenPay`, `EconomyRules.UpgradeCost` |
| `Visitor.spec.luau` | Jalon 5 : `Utilities/VisitorRules` (arrivées, motif sans matériel, durées, satisfaction, réputation, étoiles, objectifs de visiteurs, D11 station fermée, chronologie du premier forfait / location / chocolat / départ, 600 pas = chiffres de la procédure §8 quinquies, plafond de 40, déterminisme, sélection des figurants) et `Utilities/VisitorCodec` (aller-retour, charges invalides) |
| `Settings.spec.luau` | Phase 2 (écran Paramètres) : `Utilities/SettingsRules` (défauts sûrs, validation stricte : champ inconnu, champ manquant, types, bornes, énumérations, intensité 25/50/75/100 ; copie neuve ; `Merge` d'un patch partiel ; codage compact 37 entiers < 300 octets, contrôle croisé `HttpService:JSONEncode` ; `Decode` tolérant ; attribut `Settings` ; préréglages §2) et `Types/PlayerData` v4 (profil neuf, migration v3 -> v4, chaîne v1 -> v4, aller-retour, réglages corrompus sur disque) |
| `Heritage.spec.luau` | Vestiges d'Émile (GDD v1.4 §11.1, DEC-030, DEC-031) : `Config/Heritage` (catalogue, prix de la buvette = `Config/Economy.Heritage`, positions : aucun vestige sur le tracé conseillé, les zones de piste et de remontée, le Spawn ni l'entrée / sortie des visiteurs ; vestiges non dégageables hors de toutes les zones), `Utilities/HeritageRules` (dégager : état, chapitre, portée ; réparer ; pose qui dégage à la même pression ; garde-fou bloquant ; migration et revalidation au chargement ; assainissement, attribut ; requêtes forgées), `Utilities/HeritageModels` (pièces sans collision, rideau et panneau à l'ouverture) |
| `SaveV7.spec.luau` | Schéma v7 de `Types/PlayerData` : profil neuf, migration v6 -> v7 (vestige recouvert dégagé sans argent, aucune trouvaille ni prime rétroactive, compteurs à 0), chaîne v1 -> v7, aller-retour, décodage défensif |
| `Story.spec.luau` | Histoire du chapitre 1 (GDD v1.4 §11.3 à §11.6) : `Config/Story`, `Utilities/StoryRules` (états des missions, réussites, repli de la 1.3 à 300 s, accusé « FirstGlow » forgé ou prématuré sans effet, rattrapage silencieux, revenu récent, plafond D11 en entiers, tirage : anti-malchance, arrondi 0,50 €, plafond 5 € avant 25 min, souvenir sous 1 € ; 1 000 missions à graine fixe : 60-73 % d'argent, jamais deux sans argent de suite hors plafonds, part des primes ≤ 35 % ; assainissement ; attributs) |
| `StationCodec.spec.luau` | `src/shared/Utilities/StationCodec.luau` format v2 (aller-retour au demi-stud, niveau / prix payé / offerte, entrées invalides écartées, plafonds, `nextId` réparé) |

`TestKit.luau` fournit les assertions (`Equal`, `Near`, `True`, `Nil`) ; `RunAll.luau` exécute toutes les specs du dossier.

## Exécution dans Roblox Studio (aucun runner hors Studio n'est installé)

Les tests ne sont **pas** dans `default.project.json` (ils ne doivent pas partir dans le jeu). Ils ont leur propre projet `test.project.json` (racine du dépôt) : `src/shared` → `ReplicatedStorage.Shared`, `tests/unit` → `ServerStorage.UnitTests`.

1. Construire une place de test (PowerShell, à la racine du dépôt) :
   ```powershell
   rojo build test.project.json -o $env:TEMP\met-unittests.rbxl
   ```
2. Ouvrir `%TEMP%\met-unittests.rbxl` dans Roblox Studio (place locale, jamais publiée).
3. Affichage → **Sortie** (Output) et Affichage → **Barre de commande** (Command Bar).
4. Coller dans la barre de commande puis Entrée :
   ```lua
   require(game.ServerStorage.UnitTests.RunAll)()
   ```
5. Résultat attendu dans la sortie : `[UnitTests] 8 spec(s) : N réussi(s), 0 échoué(s)` (une spec listée dans `EXPECTED_SPECS` de `RunAll` mais absente compte comme un échec). Chaque échec est affiché en orange avec `[UnitTests] ÉCHEC [spec] test : message`.

Variante en synchronisation continue : `rojo serve test.project.json`, connecter le plugin Rojo à une place vide, puis étape 4. Après une modification synchronisée, relancer l'étape 4 (Rojo recrée les ModuleScripts modifiés, le cache de `require` ne gêne pas). Si un module n'est pas recréé, fermer/rouvrir la place.

## Écrire une spec
Fichier `tests/unit/<Nom>.spec.luau` (ModuleScript `<Nom>.spec`) qui renvoie `function(test: TestKit.TestFn)` ; chaque `test(nom, fonction)` est exécuté sous `pcall`. N'y tester que du code pur (pas de DataStore, pas de Players).

## Statut
Jalon 1 : 30/30 exécutés dans Studio (commit `c9d0185`). Jalon 2 : 54/54 exécutés dans Studio (commit `9e50be2`). Jalon 3 (`BuildGeometry.spec`, `Construction.spec`, tests QA E2-01 à E2-04 ajoutés à `Economy.spec` et `PlayerData.spec`) : écrits le 2026-12-06, **non exécutés** à la livraison ; seule leur syntaxe est contrôlée (`stylua --check`, `rojo build test.project.json`). Jalon 3 : exécutés dans Studio (82/82, commit `12a18e6`). Jalon 4 (`Track.spec`, tests E3 dans `Construction.spec` et `Economy.spec`) : écrits le 2026-12-06, exécutés dans Studio (106/106, commit `d491caa`). Jalon 5 (`Visitor.spec`, tests v3 de `PlayerData.spec`, tests E4 / amélioration de `Track.spec`, E3-03 c de `BuildGeometry.spec`) : écrits le 2026-12-06, **non exécutés** à la livraison (chiffres attendus de `Visitor.spec` calculés par un miroir Python de l'algorithme, hors dépôt). Phase 2, réglages (`Settings.spec`, versions v4 de `PlayerData.spec`) : écrits le 2026-12-06, **non exécutés** à la livraison (`stylua --check`, `rojo build test.project.json` seulement). Vestiges et histoire (`Heritage.spec`, `SaveV7.spec`, `Story.spec`, schéma v7 dans `PlayerData.spec`, `SaveV6.spec`, `Settings.spec`, ancre « Vestiges » dans `Cinematic.spec`) : écrits le 2026-12-06, **non exécutés** à la livraison (`stylua --check`, `rojo build test.project.json` seulement). `EconomyMath.spec` (brouillon phase 1) est rangée dans `archive/phase1-brouillon/tests/unit/`.
Évolution prévue : runner hors Studio (Lune) pour la CI, décision à enregistrer dans `docs/Decisions.md`.
