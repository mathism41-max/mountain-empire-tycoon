---
name: roblox-data
description: "Sauvegarde Roblox (DataStore, OrderedDataStore, MemoryStore, MessagingService, quotas, BindToClose, session, RTBF) pour Mountain Empire Tycoon. À utiliser pour écrire, corriger ou relire PlayerDataService, un nouveau champ de sauvegarde, un classement, un crédit hors ligne, ou quand des données sont perdues, doublées, non sauvegardées, ralenties (throttle) ou écrites par Studio."
---

> **Adaptations Mountain Empire** (copie de `roblox-data` du dépôt TabooHarmony/roblox-brain, licence MIT, fichier `LICENSE-roblox-brain-MIT.txt` ; lue le 2026-12-09, texte amont daté 2026-12-02). Ce qui change par rapport à l'original, et pourquoi :
> - **Stores du projet** (règle de sécurité « environnement de test séparé ») : le nom du store vient de `Config.Deployment` (fermé par défaut) : Studio et places de test → `MET_PlayerData_DEV`, place publié → `MET_PlayerData`, autre place → aucun store. L'original conseille seulement un suffixe « au moins sous `IsStudio()` » : ici, c'est déjà plus strict, ne pas l'affaiblir.
> - **Données de production** : toute écriture dans `MET_PlayerData`, toute conversion de sauvegarde du place publié et tout `execute_luau` qui touche un DataStore réel demandent **l'accord du créateur** (`.claude/rules/safety-and-permissions.md`, DEC-093 §4).
> - **Clés** : `player_<UserId>` (`KEY_PREFIX` de `PlayerDataService`), déjà conforme au conseil RTBF ci-dessous. Ne jamais passer à des clés hachées ou par nom.
> - **Budget de sauvegarde** : 24 576 octets au pire cas (DEC-065), seuil d'anomalie 32 Ko, mesuré par `SaveV8.spec` / `SaveV9.spec`. Tout nouveau champ passe par ce contrôle.
> - **Argent** : centimes entiers, jamais NaN ni infini, borné par `Limits.MaxCents` (aujourd'hui 1e14 ; la courbe B demande 9e15, juste sous 2^53, à l'étape 2 de DEC-093). Voir la skill `tycoon-economy-balancing`.
> - **Gains hors ligne (§4 ci-dessous)** : règles du projet = DEC-013 (coupés jusqu'à l'alpha), puis DEC-029 / DEC-066 (15 à 25 % du revenu de référence, 2 h au plus, garde-fou `Limits.MaxOfflineRefCents`) et D11. Le principe technique de l'original (calcul dans le même `UpdateAsync` que l'horodatage, horloge serveur) reste valable ; ses chiffres ne s'appliquent pas.
> - **Renvois** : `roblox-cloud` (non importée) → DEC-025 et skill `import-blender-roblox` ; `roblox-studio-mcp` → skills `rbx-*` du serveur MCP Studio (`list_roblox_skills`) ; `roblox-security` → `roblox-security-review` ; `roblox-monetization` (non importée ; ProcessReceipt) → `roblox-security-review` et `tycoon-economy-balancing`.
> - **Non utilisés dans le projet** (pas d'introduction sans décision) : MemoryStore, MessagingService pour l'économie, Open Cloud `memory-store:flush`. MessagingService ne sert qu'à la libération de session (`Utilities/SessionRelease`).
> - Les lignes marquées `temporal` sont des valeurs de la plateforme à fin 2026 : à revérifier dans la documentation Roblox avant de s'en servir pour un choix.
>
> Les règles du projet (`docs/Decisions.md`, `.claude/rules/`) priment sur ce texte en cas de contradiction.

Sources amont : pages Roblox Creator Docs (data stores : error codes and limits, versioning, manager, right to be forgotten ; classes GlobalDataStore, DataModel, Player ; memory stores ; MessagingService ; leaderboards).

# Roblox Data

## Scope

DataStore, OrderedDataStore, MemoryStore and MessagingService work: saves, quotas, leaderboards, cross-server state. Open Cloud access from outside: `roblox-cloud`; Studio MCP access: `roblox-studio-mcp` §2; client trust: `roblox-security`; receipt idempotency: `roblox-monetization`.

## Traps and review checklist (symptom -> cause -> fix)

- **Coins doubled or a grant applied twice** -> `UpdateAsync` reruns the transform whenever another server wrote between its read and write, discarding earlier results. The transform can't yield and must be pure: no granting, remotes or counters outside it. Apply side effects after it returns.
- **Grant reported failed but the player got it anyway** -> a failed write call means no success response reached the server, not that nothing was written (error-codes doc). Before retrying or refunding, read back with `DataStoreGetOptions.UseCache = false`; key the grant by an operation id.
- **Studio playtest changed real player data** -> with "Enable Studio Access to API Services" on, Studio (and Studio MCP `execute_luau`) uses the **live** data stores; docs: enable it only on a separate test game. [MET : le projet va plus loin, store choisi par `Config.Deployment`, `_DEV` en Studio et en test, voir l'encadré.] MemoryStore is the opposite: Studio and production scopes are isolated.
- **Progress lost on shutdown** -> all `BindToClose` callbacks run in parallel and the server waits 30 s total. Save every player concurrently (`task.spawn` each, then wait), not in a serial loop; calls after teardown fail with 401/402.
- **`Request was added to queue` warning, then 301-306 errors** -> over the server or experience budget; each request queue holds 30, then requests drop. Gate bursts on `DataStoreService:GetRequestBudgetForRequestType`. `UpdateAsync` spends one read and one write.
- **`KeyThrottled` on one hot key** -> per-key throughput is 25 MB read / 4 MB write per minute across all servers, each request rounded up to 1 KB. Shard hot shared keys; batch counter increments.
- **Rollback to "10 minutes ago" impossible** -> a version is kept only for the first write per key per UTC hour; later writes that hour overwrite it. Superseded versions expire 30 days after being overwritten. Restore = `ListVersionsAsync` or `GetVersionAtTimeAsync`, then write that value (and its metadata) back as a new version.
- **"Deleted" data still readable** -> `RemoveAsync` writes a tombstone; old versions stay listable until they expire (matters for erasure). A data store marked for deletion keeps serving reads up to 24 h and writes for minutes; it can be restored for 30 days.
- **Write fails on a value that looks fine** -> invalid UTF-8 byte in a string, NaN/inf, an Instance or userdata, or JSON nesting deeper than 400 (`InvalidJson`). Validate before saving; one bad field fails the whole write.
- **Leaderboard missing history, or `MinValue must be an integer`** -> `OrderedDataStore` holds integers only, has no versioning or metadata (every write overwrites); `GetSortedAsync` pages hold 1-100 entries. `BatchGetAsync` works only on ordered stores and omits missing keys.
- **Global ordered board lags or drops writes** -> ordered writes per server default to only 30 + 5/player per minute. Batch increments per player, flush on a timer and on leave/close, keep failed writes for the next flush, cache top pages.
- **MemoryStore item gone or writes failing** -> it isn't durable: max expiry 45 days, and at the memory quota every write that grows usage fails (reads and deletes still work). Keep the source of truth in a DataStore; delete processed items.
- **Cross-server message missed or out of order** -> MessagingService is best effort, unordered, no replay; `PublishAsync` yields only until the backend has it. No ack is an unknown outcome: replay the same request id. Long-lived state goes in MemoryStore or a DataStore.
- **Server misses broadcasts at scale** -> receive caps are game-wide and shared by every topic (§1). Prefer pull from MemoryStore over push fan-out.
- **RTBF request can't be automated** -> deletion templates need the user ID as a static part of the store name, scope or key (`player_{UserId}`; `{UserId}` is case-sensitive). Hashed keys force manual erasure.

## 1. Limits

Per minute unless noted. Read live headroom with `GetRequestBudgetForRequestType` instead of hardcoding. <!-- temporal: 2026-11 -->

| DataStore item | Value |
|---|---|
| Experience budget (all servers + Open Cloud, shared) | read 300 + 40×CCU, write 300 + 20×CCU, list 300 + 2×CCU, remove 300 + 40×CCU; same for ordered |
| Per-server default (`SetRateLimitForRequestType` to change) | read 60 + 40×players, write 60 + 40×players, list 5 + 2×players, remove 60 + 40×players |
| Per-server ordered | read 60 + 40×players, **write and remove 30 + 5×players**, list 5 + 2×players |
| Metadata | key 50, value 250, all pairs 300 chars total |
| Per-key throughput | 25 MB read, 4 MB write, 1 KB minimum per request |
| Storage | 500 MB + 1 MB × lifetime users; compressed latest versions only, so don't pre-compress |
| Studio Run mode | separate static limits, possibly lower; test rate limits in Team Create |

| MemoryStore (game-level, shared by all servers) | Value |
|---|---|
| Request units | 1000 + 120×CCU; `GetRangeAsync`/`ReadAsync` 1 per returned item, `ReadAsync` +1 per 2 s waiting, hash-map `UpdateAsync` ≥2, `ListItemsAsync` partitions + items |
| Memory | 64 KB + 1.2 KB × users; quota drops 8 days after users leave |
| Per partition | throttling from about 30,000 units; one sorted map or queue = one partition; hash-map key about 5,000 write / 15,000 read units (`PartitionRequestsOverLimit`) |
| Item | value 32 KB, key 128 chars, expiry max and default 45 days |

| MessagingService | Value |
|---|---|
| Message / topic | 1 kB / 1-80 chars |
| Received per topic / whole game | 40 + 80×servers / 400 + 200×servers |
| Subscriptions per server / subscribe requests | 20 + 8×players / 240 per minute |

## 2. What changed

| Change | Use now |
|---|---|
| `InvalidJson` on nesting depth > 400 <!-- temporal: 2026-11 --> | flatten recursive trees before saving |
| `Player.User` (`Id`, `DomainType`, `DomainId`) <!-- temporal: 2026-09 --> | standard identity in new code; `Player.User.Id` equals `Player.UserId` (both return the effective ID: global for pre-rollout users, per-experience for post-rollout). Use `User:ToString()`/`fromString()` across domains. Scoped IDs not broadly rolled out yet <!-- temporal: 2026-11 --> |
| `game.ServerRestartScheduled(restartTime, source, attributes)` | earliest restart time: flush saves and stop new rounds before shutdown |
| PlayerList Friends/Global boards (beta) <!-- temporal: 2026-11 --> | read one OrderedDataStore registered in Creator Hub, one per experience; your server writes the scores |
| `Player:GetFriendsWhoPlayedAsync()` <!-- temporal: 2026-11 --> | custom friend boards: fetch only friends who played this experience (user IDs), not the whole friends list, to stay inside DataStore budgets |
| MemoryStore per-partition limits, Open Cloud `memory-store:flush` (`scope=LIVE` or `TEST`, clears every structure in it), Extended Services for paid quota <!-- temporal: 2026-10 --> | shard hot sorted maps and keys; flush only when the game can lose all of it |
| `OnUpdateAsync`, `RemoveVersionAsync` deprecated; scopes legacy | MessagingService; key prefixes (`ListKeysAsync(prefix)`) for new games |

## 3. Value across keys

There is no multi-key transaction. A trade or gift is two writes with a crash window between them: write a transfer record (operation id, both parties, amount, state) before the first write, make each step skip if already applied for that id, and sweep pending records on start-up, or document that a crash loses or duplicates value. Acknowledge (receipt, webhook, client "done") only after the write is durable.

## 4. Claim-once rewards (field case)

[MET : montants et durées fixés par DEC-013, DEC-029, DEC-066 et D11, pas par ce paragraphe.] Offline earnings: compute during load in the same `UpdateAsync` that stamps last-seen, so a fast rejoin can't claim twice; cap the hours, ignore short absences (server hops), pay nothing before the first real save, and derive the rate from durable progress, not the last match. Serial-numbered items: take the serial from `UpdateAsync` on a per-item counter before writing the copy (a failure leaves a gap, never a repeat) and key each grant by an id stored in the save.
