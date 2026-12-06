# Point — Jalon 1 (sauvegarde + une action réseau), 2026-12-06

Statut : **vérifié en jeu dans Studio** (MET_Sandbox.rbxl, local), sauf la persistance réelle.

## Ce qui a été fait
- Code (Lead Luau) : PlayerDataService v1 (schéma versionné, migrations, verrou de session, `MarkDirty`), StationCodec, Remote `TutorialAdvance` validée de bout en bout, InputController (contexte Debug), outil de playtest `MET_Debug` (Studio seulement). Brouillon de phase 1 mis de côté dans `archive/phase1-brouillon/` (rien supprimé). Commit d1c6a03 (les `git mv` sont aussi dans 785102d).
- Synchronisation vers Studio : sans Rojo connecté, par un manifeste JSON servi sur 127.0.0.1 et lu par `execute_luau` (25 scripts, même arborescence que `default.project.json` + `test.project.json`).

## Vérifications réelles
| Vérification | Résultat |
|---|---|
| `rojo build`, `stylua --check` (agent) | OK |
| Tests unitaires dans Studio | `[UnitTests] 3 spec(s) : 27 réussi(s), 0 échoué(s)` |
| Démarrage serveur / client | `[Server] 2/2 module(s)`, `[Client] 2/2 module(s)` ; `ReplicatedStorage.Inputs` créé (Input Action System) |
| Chargement du profil | `dataState = Loaded`, `tutorialStep = 0` |
| `TutorialAdvance` valide ×2 | 0 → 1 → 2, attribut `TutorialStep` à jour |
| Rafale (3e appel immédiat) | rejet `rate`, étape inchangée |
| Client : `FireServer(99)` puis `FireServer("abc")` | 2 rejets `invalid`, étape inchangée |
| Client : `FireServer(4)` (bonne étape) | accepté, `TutorialStep = 4` |
| `Save` | OK, mais store **en mémoire** : `MET_PlayerData_DEV (mémoire)` |

## Limites
- **Persistance non prouvée** : Studio refuse les DataStores sur une place non publiée (« You must publish this place to the web to access DataStore »). Il faut une place de test **publiée en privé** avec « Enable Studio Access to API Services ». Publication = accord du propriétaire.
- Verrou entre serveurs : non testable en Studio (JobId vide).
- Types `--!strict` non analysés (pas de luau-analyze, Selene cassé).
- Petit défaut de journal : le premier `ActionResult` affiche `TutorialStep = 2` au lieu de 1 (lecture de l'attribut avant réplication). Sans effet sur les données.
- F7 non testé au clavier (l'outil `MET_Debug` a suffi).

## Persistance réelle (13 h 55, place de test publiée en privé, PlaceId de test 128183074660709)
- Place publiée par le propriétaire (contient MCP_Test et le banc : c'est bien la sandbox, pas le vrai jeu), accès API activé.
- Partie 1 : `Store = MET_PlayerData_DEV` (vrai DataStore, plus « mémoire ») ; profil neuf `tutorialStep = 0` ; deux `TutorialAdvance` acceptés (0 → 1 → 2) ; `Save` OK.
- Arrêt du playtest, puis nouvelle partie : profil relu `tutorialStep = 2`, aucune anomalie. **Persistance vérifiée en jeu.**
- Version testée : code du commit d1c6a03 (avant les corrections QA de 8cfb3f2). Les corrections seront retestées après synchronisation par Rojo (le transfert par HTTP local est refusé par la liste blanche HTTP de l'assistant sur la place publiée).
- Reste : verrou entre deux serveurs et cas en ligne de `tests/manual/JALON1_TESTS.md`.

## Retest après corrections QA (14 h 00, code 8cfb3f2 synchronisé par Rojo)
- Tests unitaires : `[UnitTests] 3 spec(s) : 30 réussi(s), 0 échoué(s)` (3 tests J1-01 ajoutés).
- Profil relu depuis le DataStore : `tutorialStep = 2` (persistance conservée après mise à jour du code), puis `TutorialAdvance` 2 → 3 accepté, `Save` OK.
- J1-05 : 50 appels client sur `ActionResult` → `ActionResult:direction = 50`, **un seul** message `[Net] Premier rejet direction`.
- Anomalies : aucune.
- **Jalon 1 terminé** sauf les cas en ligne (verrou entre deux serveurs, BindToClose) de `tests/manual/JALON1_TESTS.md`, qui demandent d'ajouter le PlaceId de test à `Config/Deployment` et un serveur en ligne.
