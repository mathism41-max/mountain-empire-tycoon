# Architecture technique

Propriétaire : lead-luau-developer · Dernière mise à jour : 2026-12-06 · Statut : **squelette initial, à remplir**

## Chaîne d'outils
Roblox Studio + Rojo 7.7.1 (via Rokit) + Git + Claude Code. Code en Luau `--!strict`. Voir `default.project.json`.

## Arborescence Rojo
| Dossier | Instance Roblox |
|---|---|
| src/shared | ReplicatedStorage.Shared |
| src/server | ServerScriptService.Server |
| src/client | StarterPlayer.StarterPlayerScripts.Client |

## Services serveur prévus (non implémentés)
| Service | Propriétaire |
|---|---|
| PlayerDataService | lead-luau-developer |
| PlotService | lead-luau-developer |
| EconomyService | lead-luau-developer |
| BuildService | lead-luau-developer |
| ProgressionService | lead-luau-developer |
| LiftService | lead-luau-developer |
| ResortService | lead-luau-developer |
| WeatherService | lead-luau-developer |
| VisitorService | simulation-engineer |
| EmployeeService | simulation-engineer |
| MultiplayerService | multiplayer-engineer |

## Cycle de vie
Bootstrap unique par côté : `Init()` de tous les modules puis `Start()` de tous.

## Contrats d'interface
Écrits dans `src/shared/Types` avant toute implémentation dépendante.

## Budgets de performance
Proposés par le performance-engineer (voir skill `roblox-performance-review`), à confirmer par mesures.

## Décisions en attente
Framework éventuel, runner de tests (TestEZ / Jest-Lua / Lune), modèle de serveur pour les visites.
