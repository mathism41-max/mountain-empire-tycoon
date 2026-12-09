---
name: roblox-luau-standards
description: "Normes de code Luau du projet (Rojo, typage strict, structure services/contrôleurs, nommage, erreurs, tests). À utiliser avant d'écrire ou de relire tout fichier .luau."
---
# Normes Luau — Mountain Empire Tycoon

## Fichiers et Rojo
- Extension `.luau`. `Nom.server.luau` = Script, `Nom.client.luau` = LocalScript, `Nom.luau` = ModuleScript, `init.luau` = module dossier.
- Mapping (voir `default.project.json`) : `src/shared` → `ReplicatedStorage.Shared`, `src/server` → `ServerScriptService.Server`, `src/client` → `StarterPlayer.StarterPlayerScripts.Client`.
- Un seul point d'entrée par côté : `src/server/main.server.luau` et `src/client/main.client.luau` chargent les services/contrôleurs puis appellent `Init()` sur tous, puis `Start()` sur tous.

## En-tête obligatoire
```luau
--!strict
-- NomDuModule : rôle en une phrase. Propriétaire : <agent>.
```

## Structure d'un service serveur
```luau
--!strict
local Players = game:GetService("Players")
local Types = require(game:GetService("ReplicatedStorage").Shared.Types)

local PlotService = {}

function PlotService.Init() end      -- références, pas d'effets de bord réseau
function PlotService.Start() end     -- connexions d'événements, boucles

return PlotService
```
- Pas de framework tiers sans décision enregistrée dans `docs/Decisions.md`.
- Dépendances entre services : `require` explicite, jamais de dépendance circulaire. Si besoin, passer par un événement (BindableEvent / Signal maison).

## Nommage
- Modules et types : `PascalCase`. Fonctions publiques : `PascalCase`. Locales et paramètres : `camelCase`. Constantes : `UPPER_SNAKE_CASE`.
- Les `GetService` en tête de fichier, dans l'ordre alphabétique.

- **Jamais un nom de module ou d'enfant égal à une propriété d'Instance** (`Name`, `Parent`, `Archivable`, `Capabilities`, `Sandboxed`, `ClassName`…) : `Dossier.Capabilities` lit la propriété, pas l'enfant, et `require` échoue (constaté le 2026-12-09 : 33 services hors service). En cas de doute, `Dossier:FindFirstChild("Nom")` ou un nom préfixé (`ItemCapabilities`).

## Typage
- `--!strict` partout. Les types partagés vivent dans `src/shared/Types`. Pas de `any` sans commentaire justificatif.
- Les tables de configuration (`src/shared/Config`) sont typées et gelées avec `table.freeze`.

## Erreurs et robustesse
- `pcall` autour de tout appel réseau Roblox (DataStore, MarketplaceService, HttpService) avec retries bornés.
- Jamais de `wait()` : `task.wait`, `task.spawn`, `task.defer`.
- Nettoyer les connexions (`:Disconnect()`) à la sortie d'un joueur.

## Client / serveur
- Le client n'envoie que des **intentions** (« je veux construire X ici »). Le serveur valide et décide. Voir skill `roblox-security-review`.

## Outils de vérification (quand installés via Rokit)
- `selene src` (lint), `stylua --check src` (format), `luau-analyze` si disponible.
- Un code non exécuté doit être signalé comme « non vérifié en jeu ».
