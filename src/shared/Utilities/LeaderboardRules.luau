--!strict
-- LeaderboardRules : règles PURES des classements mondiaux (lot G6) : valeurs entières bornées, échelle de l'argent, meilleur score, décision d'écriture, tri, lecture d'une page, cache des noms, budget, affichage. Propriétaire : lead-luau-developer.
-- Aucune API Roblox (horloge injectée). Utilisé par Services/LeaderboardService et Controllers/LeaderboardController ;
-- tests : tests/unit/Leaderboard.spec. Contrats : Types/Leaderboard, Config/Leaderboards.
--
-- Échelle des valeurs (FIXÉE à vie : le nom du store ne porte pas de version) :
--   Wealth : EUROS ENTIERS gagnés à vie = floor(centimes / 100) de stats.totalEarned (lu par RenownRules.EarnedCents).
--            Raison : OrderedDataStore ne garde que des entiers, et un nombre Luau n'est exact que jusqu'à 2^53 - 1 ;
--            en euros, la marge est de 100 par rapport aux centimes (plafond actuel Limits.MaxCents = 1e14 centimes
--            = 1e12 €, courbe B 9e15 centimes = 9e13 €, tous deux << 2^53). Pas d'échelle logarithmique : le joueur
--            lit sa vraie somme, et le tri reste exact.
--   Skiers : stats.skiersWelcomed (entier). Level : niveau du joueur (ProgressService.GetLevel).
-- Toute valeur est un entier dans [0, MAX_VALUE] ; NaN, infini, non-nombre -> refusée (aucune écriture).
-- A6 (DEC-148) : semaines du classement de la semaine (WeekIndex, WeekResetsAt, WeeklyValue, WeekStoreName).

local Format = require(script.Parent.Format)

local LeaderboardRules = {}

-- Plus grand entier exact d'un nombre Luau (double) : 2^53 - 1.
LeaderboardRules.MaxValue = 9007199254740991

-- Préfixe des clés : même forme que les clés du profil (`player_<UserId>`) pour que les demandes d'effacement
-- (droit à l'oubli) s'automatisent par un modèle de clé.
LeaderboardRules.KeyPrefix = "player_"

export type Track = {
	value: number?, -- dernière valeur relevée (entier valide), nil : jamais relevée
	written: number?, -- dernière valeur confirmée dans le store (ou meilleure valeur lue pendant l'écriture)
	writtenAt: number, -- horloge (secondes) de la dernière écriture réussie ; -math.huge : jamais
}

export type RawRow = { userId: number, value: number }

export type Row = {
	rank: number,
	userId: number,
	name: string,
	value: number,
	display: string,
}

local function isFinite(x: unknown): boolean
	return typeof(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge
end

-- Entier valide d'un classement : arrondi vers le bas, borné à [0, MaxValue] ; nil si NaN, infini ou pas un nombre.
-- Une valeur négative (profil corrompu) devient 0.
function LeaderboardRules.Sanitize(raw: unknown): number?
	if not isFinite(raw) then
		return nil
	end
	local value = math.floor(raw :: number)
	if value < 0 then
		return 0
	end
	if value > LeaderboardRules.MaxValue then
		return LeaderboardRules.MaxValue
	end
	return value
end

-- Centimes gagnés -> euros entiers du classement Wealth (arrondi vers le bas, borné).
function LeaderboardRules.WealthEuros(cents: unknown): number?
	if not isFinite(cents) then
		return nil
	end
	local c = cents :: number
	if c <= 0 then
		return 0
	end
	return LeaderboardRules.Sanitize(c // 100)
end

-- `a` est strictement meilleur que `b` ? (ascending : plus petit = meilleur, chrono).
function LeaderboardRules.Better(ascending: boolean, a: number, b: number): boolean
	if ascending then
		return a < b
	end
	return a > b
end

-- Transformation d'UpdateAsync : garde le meilleur score. Renvoie la valeur à écrire, ou nil pour NE RIEN écrire
-- (la valeur stockée est déjà meilleure ou égale, ou le candidat est invalide). Pure : ne fait rien d'autre.
-- Une valeur stockée illisible (pas un entier valide) est remplacée par le candidat.
function LeaderboardRules.KeepBest(ascending: boolean, stored: unknown, candidate: unknown): number?
	local value = LeaderboardRules.Sanitize(candidate)
	if value == nil then
		return nil
	end
	local current = if isFinite(stored)
			and math.floor(stored :: number) == stored
			and (stored :: number) >= 0
		then stored :: number
		else nil
	if current ~= nil and not LeaderboardRules.Better(ascending, value, current) then
		return nil
	end
	return value
end

-- Meilleure des deux valeurs (nil ignoré).
function LeaderboardRules.Best(ascending: boolean, a: number?, b: number?): number?
	if a == nil then
		return b
	elseif b == nil then
		return a
	end
	return if LeaderboardRules.Better(ascending, b, a) then b else a
end

function LeaderboardRules.NewTrack(): Track
	return { value = nil, written = nil, writtenAt = -math.huge }
end

-- Écrire maintenant ? Seulement si une valeur a été relevée (non nulle pour un classement décroissant), qu'elle est
-- MEILLEURE que la dernière écrite (une valeur inchangée n'est jamais réécrite), et que l'intervalle est écoulé depuis
-- la dernière écriture réussie (sauf `force` : départ du joueur, fermeture du serveur, commande de test).
function LeaderboardRules.NeedsWrite(
	track: Track,
	ascending: boolean,
	now: number,
	interval: number,
	force: boolean?
): boolean
	local value = track.value
	if value == nil or (not ascending and value <= 0) then
		return false -- rien relevé, ou 0 dans un classement décroissant (jamais dans un top : aucune requête)
	end
	local written = track.written
	if written ~= nil and not LeaderboardRules.Better(ascending, value, written) then
		return false
	end
	if force then
		return true
	end
	return now - track.writtenAt >= interval
end

-- Écriture réussie : retient la meilleure de la valeur envoyée et de celle trouvée dans le store.
function LeaderboardRules.MarkWritten(track: Track, ascending: boolean, sent: number, seen: unknown, now: number)
	local stored = LeaderboardRules.Sanitize(seen)
	track.written = LeaderboardRules.Best(ascending, sent, stored)
	track.writtenAt = now
end

function LeaderboardRules.Key(userId: number): string
	return LeaderboardRules.KeyPrefix .. string.format("%d", userId)
end

-- Clé du store -> UserId (nil si la clé n'a pas la forme `player_<entier positif>`).
function LeaderboardRules.UserIdFromKey(key: unknown): number?
	if typeof(key) ~= "string" or #key > 40 then
		return nil
	end
	local digits = string.match(key, "^player_(%d+)$")
	if digits == nil then
		return nil
	end
	local userId = tonumber(digits)
	if userId == nil or userId <= 0 or userId > LeaderboardRules.MaxValue then
		return nil
	end
	return userId
end

-- Page de GetSortedAsync (`{ { key, value } }`, déjà triée par le store) -> lignes valides, au plus `topSize`.
-- Les entrées illisibles (clé, valeur) et les doublons sont écartés ; l'ordre du store est gardé.
function LeaderboardRules.ParsePage(page: unknown, topSize: number): { RawRow }
	local rows: { RawRow } = {}
	if typeof(page) ~= "table" then
		return rows
	end
	local seen: { [number]: boolean } = {}
	for _, entry in ipairs(page :: { unknown }) do
		if #rows >= topSize then
			break
		end
		if typeof(entry) == "table" then
			local item = entry :: { [string]: unknown }
			local userId = LeaderboardRules.UserIdFromKey(item.key)
			local value = item.value
			if
				userId ~= nil
				and not seen[userId]
				and isFinite(value)
				and math.floor(value :: number) == value
				and (value :: number) >= 0
				and (value :: number) <= LeaderboardRules.MaxValue
			then
				seen[userId] = true
				table.insert(rows, { userId = userId, value = value :: number })
			end
		end
	end
	return rows
end

-- Classement local (joueurs présents) : tri par valeur, puis UserId croissant à égalité (ordre stable), top `topSize`.
function LeaderboardRules.SortTop(values: { [number]: number }, ascending: boolean, topSize: number): { RawRow }
	local rows: { RawRow } = {}
	for userId, value in values do
		local clean = LeaderboardRules.Sanitize(value)
		if clean ~= nil then
			table.insert(rows, { userId = userId, value = clean })
		end
	end
	table.sort(rows, function(a: RawRow, b: RawRow): boolean
		if a.value ~= b.value then
			return LeaderboardRules.Better(ascending, a.value, b.value)
		end
		return a.userId < b.userId
	end)
	while #rows > topSize do
		table.remove(rows)
	end
	return rows
end

-- Budget DataStore : on ne dépense une requête que s'il en reste PLUS que la réserve (les sauvegardes des joueurs
-- passent avant les classements).
function LeaderboardRules.CanSpend(budget: unknown, reserve: number): boolean
	return isFinite(budget) and (budget :: number) > reserve
end

-- Nom du store selon le genre du store joueur (PlayerDataService.GetStoreKind) : "Dev" -> suffixé ; "Production" ->
-- sans suffixe ; "Memory" / "None" -> nil (aucun OrderedDataStore réel).
function LeaderboardRules.StoreName(prefix: string, category: string, kind: string, devSuffix: string): string?
	if kind == "Dev" then
		return prefix .. category .. devSuffix
	elseif kind == "Production" then
		return prefix .. category
	end
	return nil
end

-- ===== Classement de la semaine (A6, DEC-148 point 3) =====
-- Une semaine commence le jour `weekday` (0 = dimanche … 6 = samedi) à `hourUtc` h UTC et dure 7 jours. Le 1er janvier
-- 1970 (os.time() = 0) était un JEUDI (4). Chaque semaine a son propre OrderedDataStore (WeekStoreName) : la remise à
-- zéro est le passage au store suivant, aucun effacement. Score de la semaine = valeur à vie - base relevée au premier
-- relevé de la semaine (Types/Community.ReachData) ; jamais négatif.

local WEEK_SECONDS = 7 * 86400
local EPOCH_WEEKDAY = 4

local function weekOrigin(weekday: number, hourUtc: number): number
	local offsetDays = (math.floor(weekday) - EPOCH_WEEKDAY) % 7
	return offsetDays * 86400 + math.floor(hourUtc) * 3600
end

-- Numéro de la semaine contenant `now` (entier ; même valeur sur tous les serveurs, horloge os.time()).
function LeaderboardRules.WeekIndex(now: number, weekday: number, hourUtc: number): number
	return (math.floor(now) - weekOrigin(weekday, hourUtc)) // WEEK_SECONDS
end

-- os.time() du début de la semaine `index`.
function LeaderboardRules.WeekStartsAt(index: number, weekday: number, hourUtc: number): number
	return math.floor(index) * WEEK_SECONDS + weekOrigin(weekday, hourUtc)
end

-- os.time() de la prochaine remise à zéro après `now` (début de la semaine suivante).
function LeaderboardRules.WeekResetsAt(now: number, weekday: number, hourUtc: number): number
	return LeaderboardRules.WeekStartsAt(LeaderboardRules.WeekIndex(now, weekday, hourUtc) + 1, weekday, hourUtc)
end

-- Score de la semaine : valeur à vie - base, entier >= 0 ; nil si la valeur à vie est illisible. Base illisible : 0.
function LeaderboardRules.WeeklyValue(current: unknown, base: unknown): number?
	local value = LeaderboardRules.Sanitize(current)
	if value == nil then
		return nil
	end
	local floor = LeaderboardRules.Sanitize(base) or 0
	return if value > floor then value - floor else 0
end

-- Nom du store de la semaine (mêmes règles que StoreName : "Dev" suffixé, "Production" sans suffixe, sinon nil).
-- Clés : `player_<UserId>` (droit à l'oubli : effacer cette clé dans chaque store MET_TopWeek_*, liste par préfixe).
function LeaderboardRules.WeekStoreName(
	prefix: string,
	category: string,
	week: number,
	kind: string,
	devSuffix: string
): string?
	return LeaderboardRules.StoreName(prefix, `{category}_{string.format("%d", week)}`, kind, devSuffix)
end

-- Catégories PUBLIÉES (classement mondial) : celles dont `world` est vrai (RaceTime exclue tant que les courses ne
-- sont pas protégées).
function LeaderboardRules.PublicCategories(specs: { any }): { any }
	local list = {}
	for _, spec in specs do
		if spec.world == true then
			table.insert(list, spec)
		end
	end
	return list
end

local function groupThousands(value: number): string
	local digits = string.format("%d", value)
	local formatted = digits:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	if formatted:sub(1, 1) == " " then
		formatted = formatted:sub(2)
	end
	return formatted
end

-- Texte d'une valeur (chiffres seulement ; libellés et unités hors argent : UI/Strings, ui-ux) :
--   Wealth -> argent au format court (Format.MoneyShort) ; autres -> entier groupé (« 12 450 »).
-- DEC-126 : le store garde toujours floor(unités / 100) (échelle fixée à vie) ; l'affichage repasse en unités (× 100)
-- et Format les lit en euros entiers : 12 450 stockés = 1 245 000 unités = « 1,24 M € » (avant DEC-126 : « 12 450 € »).
function LeaderboardRules.Display(category: string, value: number): string
	local clean = LeaderboardRules.Sanitize(value) or 0
	if category == "Wealth" then
		-- Au-delà de 9e13 (courbe B), unités > 2^53 : affichage arrondi vers le bas, sans effet sur le tri.
		return Format.MoneyShort(clean * 100)
	end
	return groupThousands(clean)
end

-- ===== Cache des noms (Players:GetNameFromUserIdAsync, appelé par le service seulement si Lookup le demande) =====

export type NameCache = {
	-- (nom en cache ou nil, faut-il le demander maintenant ?)
	Get: (self: NameCache, userId: number) -> (string?, boolean),
	Put: (self: NameCache, userId: number, name: string) -> (),
	Fail: (self: NameCache, userId: number) -> (),
	Count: (self: NameCache) -> number,
}

type NameEntry = { name: string?, at: number }

-- `ttl` : durée de vie d'un nom (un pseudo peut changer) ; `failTtl` : attente avant de redemander après un échec ;
-- `maxEntries` : au-delà, les entrées les plus anciennes sortent.
function LeaderboardRules.NewNameCache(maxEntries: number, ttl: number, failTtl: number, clock: () -> number): NameCache
	local entries: { [number]: NameEntry } = {}
	local count = 0
	local self = {} :: NameCache

	local function evict()
		while count > maxEntries do
			local oldestId: number? = nil
			local oldestAt = math.huge
			for userId, entry in entries do
				if entry.at < oldestAt then
					oldestAt = entry.at
					oldestId = userId
				end
			end
			if oldestId == nil then
				return
			end
			entries[oldestId] = nil
			count -= 1
		end
	end

	local function store(userId: number, name: string?)
		if entries[userId] == nil then
			count += 1
		end
		entries[userId] = { name = name, at = clock() }
		evict()
	end

	function self.Get(_: NameCache, userId: number): (string?, boolean)
		local entry = entries[userId]
		if entry == nil then
			return nil, true
		end
		local age = clock() - entry.at
		if entry.name == nil then
			return nil, age >= failTtl
		end
		return entry.name, age >= ttl
	end

	function self.Put(_: NameCache, userId: number, name: string)
		store(userId, name)
	end

	function self.Fail(_: NameCache, userId: number)
		local entry = entries[userId]
		if entry ~= nil and entry.name ~= nil then
			-- Garde l'ancien nom ; redemande seulement après failTtl.
			entry.at = clock() - math.max(0, ttl - failTtl)
			return
		end
		store(userId, nil)
	end

	function self.Count(_: NameCache): number
		return count
	end

	return self
end

-- ===== Vérification d'une charge LeaderboardUpdate reçue (client : défense en profondeur) =====

-- Ligne d'affichage à partir d'une entrée reçue ; nil si illisible.
function LeaderboardRules.RowFromEntry(category: string, entry: unknown, position: number): Row?
	if typeof(entry) ~= "table" then
		return nil
	end
	local item = entry :: { [string]: unknown }
	local userId, value, name, rank = item.userId, item.value, item.name, item.rank
	if typeof(userId) ~= "number" or userId ~= userId or userId <= 0 then
		return nil
	end
	local clean = LeaderboardRules.Sanitize(value)
	if clean == nil or clean ~= value then
		return nil
	end
	local text = if typeof(name) == "string" and #name <= 64 then name else ""
	local r = if typeof(rank) == "number" and rank == rank and rank >= 1 then math.floor(rank) else position
	return {
		rank = r,
		userId = userId,
		name = text,
		value = clean,
		display = LeaderboardRules.Display(category, clean),
	}
end

return table.freeze(LeaderboardRules)
