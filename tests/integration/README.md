# Tests d'intégration

Propriétaire : qa-engineer.

## `check_field_ownership.py` : propriété des champs sensibles (constat E2-05)

Vérification statique (aucun Studio requis). Elle échoue si du code dans `src/` **écrit** :
- l'argent (`cents`, `totalEarned`, `totalSpent`, `startingBalanceGranted`, `objectivesCompleted`) hors d'`EconomyService`, `ObjectiveService` et `Types/PlayerData` ;
- la station (`station`, `nextId`, `buildings`, `slopes`, `lifts`, `paid`, `gifted`, `level`) hors de `ConstructionService`, `StationCodec` et `Types/PlayerData` ;
- le profil entier (`.Data = ...`) hors de `PlayerDataService` ;
- (jalon 5) la réputation, les étoiles et les statistiques de visiteurs (`reputation`, `stars`, `skiersWelcomed`, `chocolatesServed`) hors de `VisitorService`, `Types/PlayerData` et `Utilities/VisitorRules` (copie de travail `SimState`, jamais le profil) ;
- (jalon 5) les décorations offertes en attente (`giftsPending`) hors de `ConstructionService` et `Types/PlayerData`.

La liste blanche `station` comprend aussi, depuis le jalon 4, `SlopeService`, `LiftService`, `StationLedger` et `BuildController` (copie locale d'aperçu).

Formes détectées : `x.champ = / += / ..=` (tous les opérateurs Luau), `x["champ"] =`, `rawset(x, "champ", ...)`, `objectivesCompleted[...] =`, `table.insert/remove/clear/move/sort(... buildings|slopes|lifts|objectivesCompleted, ...)`, même sur plusieurs lignes. Les commentaires sont ignorés.

### Lancer (PowerShell ou Git Bash, à la racine du dépôt)
```
py -I tests/integration/check_field_ownership.py
py -I tests/integration/check_field_ownership.py --verbose   # liste aussi chaque écriture autorisée
```
Codes de sortie : `0` conforme, `1` écriture interdite (fichier:ligne affichés), `2` erreur du script. Le script commence par un auto-test (écritures connues à détecter, lectures et commentaires à ignorer) ; s'il échoue, le résultat n'est pas fiable (code 2).

### Modifier la liste blanche
Dictionnaire `ALLOWED`, en tête du script (chemins relatifs à `src/`). `StationService` y est noté en commentaire : décommenter la ligne seulement s'il écrit un jour la station. Tout ajout est une décision de sécurité : le faire valider par le QA ou le Studio Director.

### Limites (connues)
- Une écriture via un alias local au nom neutre (`local t = profile.Data; t.x = ...` est vu, mais `local c = profile.Data.objectivesCompleted; c[id] = ...` ne l'est pas) échappe à la recherche. C'est pourquoi `EconomyRules.CompleteObjective` (qui reçoit la table en paramètre) n'apparaît pas.
- Les champs génériques (`level`, `paid`) peuvent donner un faux positif dans un futur fichier sans rapport (UI) : renommer, ou ajouter le fichier à la liste blanche après revue.
- Ne remplace pas une vue en lecture seule de `GetProfile` (correctif (2) de E2-05, au choix du lead-luau-developer).

## `check_prompt_gate.py` : invites de proximité coupées seulement par PromptGate (relecture S3-27, 2026-12-11)

Vérification statique (aucun Studio requis). Elle échoue si un fichier de `src/` autre que `client/Controllers/PromptGate.luau` écrit `ProximityPromptService.Enabled` (directement ou par un alias local du service). Règle : chaque système appelle `PromptGate.Set(raison, true|false)` ; les invites reviennent quand la dernière raison tombe.

```
py -3 -I tests/integration/check_prompt_gate.py
```
Codes de sortie : `0` conforme, `1` écriture interdite (fichier:ligne), `2` erreur du script (auto-test ou chemin). Preuve rouge/vert du 2026-12-11 : sur l'ancien `ChestArenaController` (avant `091cf27`), le script signale les lignes 302 et 343 ; sur le code actuel, `OK`.

Limite : un alias passé en paramètre ou rangé dans une table (`services.pps.Enabled = ...`) n'est pas vu.
