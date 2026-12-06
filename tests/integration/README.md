# Tests d'intégration

Propriétaire : qa-engineer.

## `check_field_ownership.py` : propriété des champs sensibles (constat E2-05)

Vérification statique (aucun Studio requis). Elle échoue si du code dans `src/` **écrit** :
- l'argent (`cents`, `totalEarned`, `totalSpent`, `startingBalanceGranted`, `objectivesCompleted`) hors d'`EconomyService`, `ObjectiveService` et `Types/PlayerData` ;
- la station (`station`, `nextId`, `buildings`, `slopes`, `lifts`, `paid`, `gifted`, `level`) hors de `ConstructionService`, `StationCodec` et `Types/PlayerData` ;
- le profil entier (`.Data = ...`) hors de `PlayerDataService`.

Formes détectées : `x.champ = / += / ..=` (tous les opérateurs Luau), `x["champ"] =`, `rawset(x, "champ", ...)`, `objectivesCompleted[...] =`, `table.insert/remove/clear/move/sort(... buildings|slopes|lifts|objectivesCompleted, ...)`, même sur plusieurs lignes. Les commentaires sont ignorés.

### Lancer (PowerShell ou Git Bash, à la racine du dépôt)
```
py -I tests/integration/check_field_ownership.py
py -I tests/integration/check_field_ownership.py --verbose   # liste aussi chaque écriture autorisée
```
Codes de sortie : `0` conforme, `1` écriture interdite (fichier:ligne affichés), `2` erreur du script. Le script commence par un auto-test (écritures connues à détecter, lectures et commentaires à ignorer) ; s'il échoue, le résultat n'est pas fiable (code 2).

### Modifier la liste blanche
Dictionnaire `ALLOWED`, en tête du script (chemins relatifs à `src/`). Les futurs `StationService`, `SlopeService`, `LiftService` y sont déjà notés en commentaire : décommenter la ligne quand le service écrit réellement la station. Tout ajout est une décision de sécurité : le faire valider par le QA ou le Studio Director.

### Limites (connues)
- Une écriture via un alias local au nom neutre (`local t = profile.Data; t.x = ...` est vu, mais `local c = profile.Data.objectivesCompleted; c[id] = ...` ne l'est pas) échappe à la recherche. C'est pourquoi `EconomyRules.CompleteObjective` (qui reçoit la table en paramètre) n'apparaît pas.
- Les champs génériques (`level`, `paid`) peuvent donner un faux positif dans un futur fichier sans rapport (UI) : renommer, ou ajouter le fichier à la liste blanche après revue.
- Ne remplace pas une vue en lecture seule de `GetProfile` (correctif (2) de E2-05, au choix du lead-luau-developer).
