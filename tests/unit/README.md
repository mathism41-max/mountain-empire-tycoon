# Tests unitaires

Propriétaire : lead-luau-developer · Relecteur : qa-engineer

Tests des modules **purs** (aucun service ni Instance Roblox utilisé) :

| Spec | Module testé |
|---|---|
| `EconomyMath.spec.luau` | `src/shared/Utilities/EconomyMath.luau` (revenu/min, versement avec report, hors ligne, temps estimé, évaluation d'achat, parcours glouton de `docs/ECONOMY_DESIGN.md` §4) et `Utilities/Format.luau` |
| `PlayerData.spec.luau` | `src/shared/Types/PlayerData.luau` (valeurs par défaut, migration, assainissement, copie profonde) |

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
5. Résultat attendu dans la sortie : `[UnitTests] 2 spec(s) : N réussi(s), 0 échoué(s)`. Chaque échec est affiché en orange avec `[UnitTests] ÉCHEC [spec] test : message`.

Variante en synchronisation continue : `rojo serve test.project.json`, connecter le plugin Rojo à une place vide, puis étape 4. Après une modification synchronisée, relancer l'étape 4 (Rojo recrée les ModuleScripts modifiés, le cache de `require` ne gêne pas). Si un module n'est pas recréé, fermer/rouvrir la place.

## Écrire une spec
Fichier `tests/unit/<Nom>.spec.luau` (ModuleScript `<Nom>.spec`) qui renvoie `function(test: TestKit.TestFn)` ; chaque `test(nom, fonction)` est exécuté sous `pcall`. N'y tester que du code pur (pas de DataStore, pas de Players).

## Statut
Écrits le 2026-12-06, **jamais exécutés** à ce jour (ni dans Studio, ni hors Studio). Les valeurs attendues du parcours glouton (2 936 s, attente max 720 s) ont été recoupées avec `tools/validation/economy_sim.py` et un miroir JavaScript des formules, pas avec le code Luau lui-même.
Évolution prévue : runner hors Studio (Lune) pour la CI, décision à enregistrer dans `docs/Decisions.md`.
