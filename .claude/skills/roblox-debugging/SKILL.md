---
name: roblox-debugging
description: "Débogage et tests Roblox (bug seulement en ligne, journaux, Developer Console, MicroProfiler, différences Studio / serveur réel, tests unitaires, tests qui mentent) pour Mountain Empire Tycoon. À utiliser pour trouver la cause d'un bug, prouver qu'un correctif marche, écrire ou relire un .spec, ou quand un test passe à tort ou échoue au hasard."
---

> **Adaptations Mountain Empire** (copie de `roblox-debugging` du dépôt TabooHarmony/roblox-brain, licence MIT, fichier `LICENSE-roblox-brain-MIT.txt` ; lue le 2026-12-09, texte amont daté 2026-11-29). Ce qui change par rapport à l'original, et pourquoi :
> - **Harnais de tests du projet** : specs `tests/unit/*.spec.luau`, lancés dans Studio en Play par `require(game.ServerStorage.UnitTests.RunAll)()` (projet `test.project.json`). Jest Roblox, TestEZ, Lune et lest ne sont **pas** utilisés : ne pas les introduire sans décision du Lead. Les règles « pas de test affaibli, pas de retry qui cache un test instable, échouer si rien n'a tourné » restent valables et rejoignent la skill `relecture-code-ia`.
> - **Statuts de preuve** (`.claude/rules/honesty-and-verification.md`) : `généré` / `exécuté localement` / `importé dans Studio` / `vérifié en jeu`, avec la preuve (commande et sortie, log Studio). Un Play Studio propre ne prouve rien pour un bug vu seulement sur PS5 ou en ligne (§1).
> - **Données** : les tests tournent sur `MET_PlayerData_DEV` (place de test MET_Sandbox). Jamais de débogage qui écrit dans le place publié ou dans `MET_PlayerData` sans l'accord du créateur. Outils de débogage du jeu : `MET_Debug` et les écritures gardées par `PlayerDataService.CanResetProfile()`.
> - **Serveur réel / Error Report / API Error Reporting** : lecture seulement ; l'API Error Reporting demande une clé Open Cloud : **aucune clé dans un fichier ni dans un log** ; à demander au créateur, qui la garde dans son gestionnaire.
> - **Débogueur, réseau, appareils, profilage par agent** : skills du serveur MCP Studio `rbx-debug`, `rbx-network-simulator`, `rbx-device-simulator-lua`, `rbx-perf-profiling`, `rbx-unit-test` (à charger par `get_roblox_skill`).
> - **Renvois** : `roblox-performance` → `roblox-performance-review` ; `roblox-networking` → `multiplayer-architecture` ; `roblox-studio-mcp` → skills `rbx-*` ; `roblox-publish-checklist` (non importée) ; `roblox-tooling` (importée).
>
> Les règles du projet (`docs/Decisions.md`, `docs/QA_PLAN.md`, `.claude/rules/`) priment sur ce texte en cas de contradiction.

Sources amont : Roblox Creator Docs (testing modes, developer console, network simulator, MicroProfiler, error report, error reporting API, data stores, memory stores, teleport, file-based workflows, TestService, StudioTestService, ScriptContext, LogService, Logger, Luau execution), README de jest-roblox, jest-lua, TestEZ, Lune.

# Roblox Debugging and Testing

## Scope

Bug hunts and test work: errors, wrong behavior, "works in Studio, broken live", flaky or lying tests, CI test runs. The Studio MCP playtest loop, console reads, captures and `subagent` unit_test mode: `roblox-studio-mcp`. Frame time and memory: `roblox-performance`. "Is the fix live?": `roblox-publish-checklist`. CI wiring and runner exit codes: `roblox-tooling` §4.

"Field-observed" = seen in the owner's projects.

## Traps and review checklist (symptom -> cause -> fix)

- **Bug only on live servers, never in Studio** -> a Studio playtest runs server and client on one machine: no real round trip, no live server load, no replication queued behind many players, no real phone. A clean Studio run proves nothing about a live-only bug, so don't start by reproducing it in Studio. Get evidence from a live server and client first: timestamps on the real path, the live Developer Console, the server MicroProfiler (§1). Simulate only afterwards, to test a fix.
- **Network Simulator didn't reproduce it** -> it adds only latency, jitter and packet loss to Studio playtest connections. Not server CPU load, player count or phone speed. Zero it for a baseline (`roblox-studio-mcp` §3).
- **A Studio test changed real player data** -> with **Enable Studio Access to API Services** on, Studio reads and writes the live game's DataStores, and places in one game share them. Test in a separate game under the same group. Studio DataStore calls also get separate, possibly lower, static limits: test throttling in Team Create.
- **MemoryStore bug won't reproduce in Studio, or Studio hits quota** -> Studio memory stores are isolated from production (`TEST` scope). Quotas that scale with players are tiny with one tester, and Studio adds latency and errors from access checks. Debug the live store with the Developer Console.
- **Teleport or server-type logic differs in Studio** -> tests support only `TeleportAsync`. In Test, `JobId` and `PrivateServerId` are always empty; in Team Test every server is private; VIP teleports and `GetPlayerPlaceInstanceAsync` fail.
- **Paused the playtest, scripts kept running** -> Pause stops physics, animations, `PreAnimation`, `PreSimulation`, `PostSimulation` and `Stepped` only. Scripts, `Heartbeat`, `PreRender` and `RenderStepped` keep running. Freeze code with a breakpoint.
- **Only on mobile** -> the Device Simulator emulates screen, DPI and touch, not a phone's CPU or memory. Profile a real phone: set MicroProfiler to **On** in its Settings, then open the shown IP:port from a browser on the same network.
- **Live Developer Console shows no server log** -> the Server view needs edit permission (owner or group editors). Its command bar runs with normal script security, not Studio command bar rights.
- **Custom error logger misses errors** -> `ScriptContext.Error` fires only for unhandled errors (not inside `pcall`) and never for `Script timeout` watchdog kills. Engine messages such as asset load failures didn't reach a custom logger (field-observed): read each client's F9 log too.
- **Error Report lacks a new error** -> it tracks a capped number of unique messages (Limits); group or ignore noise with rules (Error Reporting API).
- **Intermittent, can't reproduce** -> ship targeted logs (summary lines, stable prefix) and wait for the next report; don't guess a fix.
- **Tests pass, game broken** -> handler-only tests skip the client sender. A nil index early in a client action stopped every hit reaching the server while server tests passed (field-observed). Run one action of each kind through the real client and read the client error log.
- **Breaks on the 2nd or 3rd use, tests green** -> tests start fresh. Fire each tool 5+ times, including after reload, stow and draw, and swap. Start timer tests on a cooldown's last frame, and log every server rejection with its reason (field-observed).
- **Flaky test** -> hidden time, randomness or order: inject `now` and a seeded `Random`, sort dictionary keys before weighted picks, and wait on a condition with a deadline, not a fixed sleep. Never hide flakes behind an unconditional retry.
- **`TestService` throws** -> its APIs work only in a Studio playtest (Test, Test Here, Run) or on a Team Test server. Edit mode, the command bar while editing, and live servers throw. Guard: `if not TestService.Enabled then return end`.
- **CI green, nothing tested** -> a filter typo makes `RunTestsAsync` return `Enum.TestRunStatus.NoTests`. Pass only on `Status == Enum.TestRunStatus.Pass` with `Total > 0`.

## Limits

| Item | Value <!-- temporal: 2026-11 --> |
|---|---|
| Server MicroProfiler (live, Developer Console, edit permission) | max 60 frames, max 4 s delay |
| Mobile MicroProfiler web UI | last 30 frames; `<ip:port>/90` for more |
| Error Report tracking | 500 unique errors + 500 warnings, top 100 new errors per version, reset every 6 h |
| Error Reporting API | 60 requests/min per key; `universe.analytics:read` (`:write` for rules) |
| `LogService:GetLogHistoryAsync` | Team Test only, last 512 messages, yields and can error |
| Server & Clients, `StudioTestService` (plugin-only) | up to 8 clients; one multiplayer test per Studio |
| `TestService` test timeout | 30 s default (0-86400, 0 = none) |

## 1. Live-only bugs (the order that works)

1. **Instrument the real path.** Log `workspace:GetServerTimeNow()` at client fire, server receive, server apply, and client display, plus `game.JobId` and the player. Compare the gaps with the ping on the Developer Console's shortcut bar. A gap near ping is the round trip: fix with client-side feedback or prediction (`roblox-networking`). A gap well over ping is the server: look at its frame time.
2. **Profile a busy live server.** Desktop client in a game you can edit: Ctrl+F9 -> **MicroProfiler** -> **Server**, then **Begin server recording** during the repro. Script Profiler (Server) and Memory tabs sit beside it (`roblox-performance`).
3. **Read the Error Report** filtered by version and platform.
4. **Only then** reproduce the suspected condition in Studio (Network Simulator, several clients, a long session) to test a fix, and confirm the fix live.

Logs: label code for the MicroProfiler with `debug.profilebegin`/`debug.profileend`. Never drive game logic from log events (the docs call them unreliable and possibly truncated).

## 2. Where to look

- **Team Test**: Output **Sources** shows collaborators' client output (not the server's). `LogService:GetLogHistoryAsync(player.User)` reads a collaborator's history; `User.fromId(0)` reads the server's.
- **Structured logs** <!-- temporal: 2026-11 -->: `LogService:GetLogger("Combat")`, nested with `:GetLogger("Damage")`. Messages take `{key}` placeholders plus a context table, and a logger's `MessageOut` fires on every ancestor. Hold a reference to each logger: one with no references is reclaimed and errors when called.
- **Debugger from an agent**: the Studio MCP `rbx-debug` skill (`ScriptDebuggerService`; `OnStopped` must be set on each play DataModel). Latency: `rbx-network-simulator`. Devices: `rbx-device-simulator-lua`. Profiling: `rbx-perf-profiling`.
- **Code coverage** <!-- temporal: 2026-11 -->: `ScriptContext:EnableCoverage(root)` then `GetCoverageStats()`. Needs `PluginOrOpenCloud` (plugin, MCP or Luau Execution), not game scripts.

## 3. Tests: what's current (checked 2026-11-29)

| Tool | Status | Runs where |
|---|---|---|
| `TestService` | built into the engine | Studio playtest or Team Test server only |
| Jest Roblox (`Roblox/jest-roblox`, Wally `roblox/jest` 3.21.0) | Roblox's maintained Jest 27 port | inside Roblox only: Studio or Open Cloud Luau Execution; not Lune |
| `jsdotlua/jest-lua` | last release 3.10.0 (2024-12) | migrate to `roblox/jest` |
| TestEZ | archived 2024-03 (v0.4.2) | keep only where a project already uses it |
| Lune 0.11.1 (2026-10) | standalone Luau runtime | pure modules only, no engine; quirks in `roblox-tooling` §5 |
| Studio MCP `rbx-unit-test` | uses Jest or TestEZ if present, else its own harness | server DataModel during Play; no client-only APIs |

- **Jest Roblox**: require every global from `JestGlobals` (`describe`, `it` and `expect` aren't implicit). Matchers are dot calls: `expect(x).toBe(y)`. The entry point is `Jest.runCLI(root, options, { projects }):awaitStatus()`. The roblox-cli runner in its docs is Roblox-internal.
- **`TestService`**: `test:Check` records and continues, `test:Require` stops the test. Tables compare deeply, NaN never equals, Instances compare by identity. `NamePattern` is a plain substring, and only one run can go at a time. Checks made after a test ends are ignored, so a check in a thread that outlives its test doesn't count. A timed-out test leaves its spawned threads running.
- **Luau Execution in CI**: physics doesn't run and place scripts don't start, so your script must require what it tests. DataModel changes aren't kept, but DataStore calls hit real data: use a test game. Whether `TestService.Enabled` is true in a task isn't documented, so check it at runtime. Return counts and gate on them (`roblox-tooling` §4).

## 4. Méthode : cause racine, puis preuve (ajout du 2026-12-10, accord du créateur)

Idées reprises et adaptées de `systematic-debugging` et `verification-before-completion` du plugin Superpowers (obra/superpowers v7.0.2, licence MIT, fichier `LICENSE-superpowers-MIT.txt`). Le plugin lui-même n'est pas installé (décision du créateur : on s'en sert seulement si on en a réellement besoin).

**Pas de correctif avant la cause.** Un correctif sur le symptôme compte comme un échec. Quatre étapes, dans l'ordre :
1. **Enquête** : lire le message d'erreur en entier (ligne, pile) ; reproduire à coup sûr (Play, profil `ResetProfile`, étapes notées) ; regarder ce qui a changé récemment (`git log`, synchro Rojo : comparer `utf8.len(Source)` à la taille sur disque) ; dans un système à plusieurs pièces (serveur → Remote → client → interface), journaliser à chaque frontière pour voir où la donnée se perd.
2. **Comparaison** : trouver un cas qui marche dans le projet (un autre service, une autre plaque) et lister les différences, même petites.
3. **Hypothèse** : une seule à la fois, écrite (« X est la cause parce que Y »), testée par le plus petit changement possible. Si elle tombe, nouvelle hypothèse, sans empiler les correctifs.
4. **Correctif** : d'abord un test qui échoue (spec dans `tests/unit/`), puis un seul correctif, puis RunAll. **Après 3 correctifs ratés, s'arrêter** : le problème vient de l'architecture, le signaler au Studio Director au lieu d'en tenter un 4e.

**Preuve avant « c'est fini ».** Aucun « corrigé », « ça marche » ou « tests verts » sans avoir lancé la vérification dans ce tour et lu sa sortie (statuts de `.claude/rules/honesty-and-verification.md`). Pour un test de non-régression, le cycle complet : test → vert ; annuler le correctif → le test doit **échouer** ; remettre le correctif → vert. Un test qui reste vert sans le correctif ne prouve rien. Le rapport d'un agent n'est pas une preuve : relire le diff ou relancer la vérification.
