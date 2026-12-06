# Tests unitaires

Propriétaire : lead-luau-developer · Relecteur : qa-engineer

Tests des modules **purs** (aucun service ni Instance Roblox utilisé) :

| Spec | Module testé |
|---|---|
| `Guard.spec.luau` | `src/shared/Utilities/Guard.luau` (entiers, NaN, infini, chaînes) et `Utilities/RateLimiter.luau` (débit de `TutorialAdvance`, horloge injectée) |
| `PlayerData.spec.luau` | `src/shared/Types/PlayerData.luau` v1 (défauts, `Encode`/`Migrate` aller-retour, migrations chaînées factices, assainissement, règle `IsNextTutorialStep`) |
| `StationCodec.spec.luau` | `src/shared/Utilities/StationCodec.luau` (aller-retour au demi-stud, forme codée du §5, entrées invalides écartées, plafonds, `nextId` réparé) |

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
5. Résultat attendu dans la sortie : `[UnitTests] 3 spec(s) : N réussi(s), 0 échoué(s)` (une spec listée dans `EXPECTED_SPECS` de `RunAll` mais absente compte comme un échec). Chaque échec est affiché en orange avec `[UnitTests] ÉCHEC [spec] test : message`.

Variante en synchronisation continue : `rojo serve test.project.json`, connecter le plugin Rojo à une place vide, puis étape 4. Après une modification synchronisée, relancer l'étape 4 (Rojo recrée les ModuleScripts modifiés, le cache de `require` ne gêne pas). Si un module n'est pas recréé, fermer/rouvrir la place.

## Écrire une spec
Fichier `tests/unit/<Nom>.spec.luau` (ModuleScript `<Nom>.spec`) qui renvoie `function(test: TestKit.TestFn)` ; chaque `test(nom, fonction)` est exécuté sous `pcall`. N'y tester que du code pur (pas de DataStore, pas de Players).

## Statut
Specs du premier jalon D3 écrites le 2026-12-06, **jamais exécutées** à ce jour (ni dans Studio, ni hors Studio) ; seule leur syntaxe est contrôlée (`stylua --check`). `EconomyMath.spec` (brouillon phase 1) est rangée dans `archive/phase1-brouillon/tests/unit/`.
Évolution prévue : runner hors Studio (Lune) pour la CI, décision à enregistrer dans `docs/Decisions.md`.
