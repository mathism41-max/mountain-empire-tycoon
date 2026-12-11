--!strict
-- CommunityRules : règles PURES des notifications Roblox (A1), du cadeau du groupe (A7) et du codage du champ `reach` (DEC-148 point 3) : drapeaux, moments de proposition, heure d'envoi (un par 24 h au plus), valeurs de l'OrderedDataStore des envois prévus, intention CommunityAck. Propriétaire : lead-luau-developer.
-- Aucune API Roblox (horloge injectée). Utilisé par Services/CommunityService, Services/LeaderboardService (codage de
-- `reach`), Types/PlayerData ; tests : tests/unit/Retention.spec. Contrats : Types/Community, Config/Community.
--
-- Valeurs de l'OrderedDataStore des envois prévus (clé `player_<UserId>`, entiers seulement) :
--   > 0 : envoi PRÉVU = dueAt × 1000 + numéro du cadeau (1..999) ; trié par heure d'envoi.
--   < 0 : DERNIER ENVOI fait à -valeur (os.time()), rien de prévu (garde la règle « un par 24 h » d'un départ à l'autre).
--   0 ou absent : rien.

local Community = require(script.Parent.Parent.Types.Community)

type ReachData = Community.ReachData

local CommunityRules = {}

-- Bits de `reach.flags`.
CommunityRules.Flags = table.freeze({
	NotifAsked = 1, -- proposition de notification faite (ou impossible) : jamais reproposée
	GroupInvited = 2, -- invitation au groupe faite : jamais refaite
	GroupGift = 4, -- titre « Habitant de la vallée » donné (une fois, permanent)
})

local MAX_FLAGS = 7
local MAX_TIME = 2 ^ 31 - 1
local MAX_SAFE = 2 ^ 53 - 1
local DAY_SCALE = 1000
local MAX_DAY = 999

local function isInteger(value: unknown): boolean
	return typeof(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and value == math.floor(value :: number)
end

local function isFinite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- ===== Drapeaux =====

function CommunityRules.Has(flags: number, bit: number): boolean
	return isInteger(flags) and bit32.band(flags, bit) ~= 0
end

function CommunityRules.With(flags: number, bit: number): number
	local current = if isInteger(flags) then math.clamp(flags, 0, MAX_FLAGS) else 0
	return bit32.bor(current, bit)
end

-- ===== Champ `reach` (sauvegarde) =====

function CommunityRules.Defaults(): ReachData
	return { flags = 0, notifSent = 0, week = 0, weekEuros = 0, weekSkiers = 0 }
end

-- Forme disque : nil si tout est à la valeur par défaut (aucun octet pour un profil qui n'a rien) ; sinon les seules
-- clés non nulles (f, s, w, e, k).
function CommunityRules.Encode(reach: ReachData?): { [string]: number }?
	if reach == nil then
		return nil
	end
	local out: { [string]: number } = {}
	local any = false
	local function put(key: string, value: number)
		if isInteger(value) and value ~= 0 then
			out[key] = value
			any = true
		end
	end
	put("f", reach.flags)
	put("s", reach.notifSent)
	put("w", reach.week)
	put("e", reach.weekEuros)
	put("k", reach.weekSkiers)
	return if any then out else nil
end

-- Forme disque -> mémoire. Absent : défauts sans correction. Valeur illisible ou hors bornes : remplacée par 0 (comptée).
function CommunityRules.Decode(raw: unknown): (ReachData, number)
	local reach = CommunityRules.Defaults()
	if raw == nil then
		return reach, 0
	end
	if typeof(raw) ~= "table" then
		return reach, 1
	end
	local source = raw :: { [string]: unknown }
	local fixes = 0
	local function read(key: string, high: number): number
		local value = source[key]
		if value == nil then
			return 0
		end
		if not isInteger(value) or (value :: number) < 0 or (value :: number) > high then
			fixes += 1
			return 0
		end
		return value :: number
	end
	reach.flags = read("f", MAX_FLAGS)
	reach.notifSent = read("s", MAX_TIME)
	reach.week = read("w", MAX_TIME)
	reach.weekEuros = read("e", MAX_SAFE)
	reach.weekSkiers = read("k", MAX_SAFE)
	return reach, fixes
end

-- ===== Intention CommunityAck (nombre EXACT d'arguments : 1, de la liste fermée) =====

function CommunityRules.ValidAck(...: unknown): boolean
	if select("#", ...) ~= 1 then
		return false
	end
	local kind = ...
	return typeof(kind) == "string" and Community.AckKinds[kind] == true
end

-- ===== A1 : proposition de notification =====

export type NotifDueInput = {
	on: boolean, -- Features.Notifications (ou dérogation de test)
	ready: boolean, -- texte de notification renseigné (Config/Community.Notifications.MessageId) ou test
	flags: number,
	giftsOpened: number?, -- cadeaux du jour ouverts (attribut DailyStreak) ; nil : inconnu
}

-- Proposer « Me prévenir quand mon cadeau est prêt » ? Seulement APRÈS le 1er cadeau ouvert (jamais au début),
-- une seule fois par profil.
function CommunityRules.NotifPromptDue(input: NotifDueInput): boolean
	if not input.on or not input.ready or CommunityRules.Has(input.flags, CommunityRules.Flags.NotifAsked) then
		return false
	end
	local opened = input.giftsOpened
	return opened ~= nil and isFinite(opened) and opened >= 1
end

-- Heure d'envoi prévue au départ : quand le cadeau est prêt, jamais moins de MinAway après le départ, jamais moins de
-- MinGap après le dernier envoi connu. `readyAt` <= 0 ou inconnu : cadeau déjà prêt (départ + MinAway).
function CommunityRules.DueAt(
	readyAt: number?,
	leftAt: number,
	lastSent: number?,
	minAway: number,
	minGap: number
): number
	local due = math.floor(leftAt + minAway)
	if readyAt ~= nil and isFinite(readyAt) and readyAt > due then
		due = math.floor(readyAt)
	end
	if lastSent ~= nil and isFinite(lastSent) and lastSent > 0 and lastSent + minGap > due then
		due = math.floor(lastSent + minGap)
	end
	return due
end

-- Valeur codée d'un envoi prévu (numéro du cadeau borné à 1..999).
function CommunityRules.EncodeDue(dueAt: number, day: number): number
	local d = if isFinite(day) then math.clamp(math.floor(day), 1, MAX_DAY) else 1
	return math.floor(dueAt) * DAY_SCALE + d
end

-- Valeur lue -> (heure d'envoi, numéro du cadeau) ; nil si ce n'est pas un envoi prévu.
function CommunityRules.DecodeDue(value: unknown): (number?, number?)
	if not isInteger(value) or (value :: number) <= 0 then
		return nil, nil
	end
	local v = value :: number
	local day = v % DAY_SCALE
	if day < 1 then
		return nil, nil
	end
	return (v - day) // DAY_SCALE, day
end

-- Plus grande valeur d'un envoi dû à `now` (borne haute de GetSortedAsync).
function CommunityRules.QueryMax(now: number): number
	return math.floor(now) * DAY_SCALE + MAX_DAY
end

-- Transformation d'UpdateAsync au DÉPART : nouvel envoi prévu. Un dernier envoi trouvé dans le store (valeur < 0)
-- repousse l'heure à au moins `minGap` après lui (la règle « un par 24 h » tient même si le profil l'ignore).
function CommunityRules.ScheduleValue(current: unknown, dueAt: number, day: number, minGap: number): number
	local due = dueAt
	if isInteger(current) and (current :: number) < 0 then
		local sentAt = -(current :: number)
		if sentAt + minGap > due then
			due = sentAt + minGap
		end
	end
	return CommunityRules.EncodeDue(due, day)
end

-- Transformation d'UpdateAsync à l'ARRIVÉE : le joueur est revenu, l'envoi prévu est annulé (valeur 0). Renvoie
-- (valeur à écrire ou nil pour ne rien écrire, heure du dernier envoi trouvée ou nil).
function CommunityRules.CancelValue(current: unknown): (number?, number?)
	if not isInteger(current) then
		return nil, nil
	end
	local v = current :: number
	if v > 0 then
		return 0, nil
	elseif v < 0 then
		return nil, -v
	end
	return nil, nil
end

-- Transformation d'UpdateAsync qui RÉSERVE un envoi : seul le serveur qui voit encore la valeur lue prend l'envoi
-- (valeur -now : « envoyé à now ») ; nil sinon (un autre serveur l'a pris, ou le joueur est revenu).
function CommunityRules.ClaimValue(current: unknown, expected: number, now: number): number?
	if current ~= expected then
		return nil
	end
	return -math.floor(now)
end

-- Envoyer cet envoi réservé ? Dû (dueAt <= now) et pas trop en retard.
function CommunityRules.Sendable(dueAt: number, now: number, maxLate: number): boolean
	return dueAt <= now and now - dueAt <= maxLate
end

-- ===== A7 : groupe Roblox =====

export type GroupDueInput = {
	on: boolean, -- Features.GroupGift (ou dérogation de test)
	groupId: number, -- 0 : aucun groupe
	flags: number,
	playSeconds: number?, -- temps de jeu cumulé (PlayerDataService.GetPlayTime)
	member: boolean?, -- appartenance connue (nil : pas encore vérifiée)
	afterSeconds: number,
}

-- Inviter (une seule fois) ? Groupe renseigné, ni invité ni titre déjà donné, pas déjà membre (appartenance VÉRIFIÉE
-- fausse), assez joué.
function CommunityRules.GroupInviteDue(input: GroupDueInput): boolean
	if not input.on or not isInteger(input.groupId) or input.groupId <= 0 then
		return false
	end
	local F = CommunityRules.Flags
	if CommunityRules.Has(input.flags, F.GroupInvited) or CommunityRules.Has(input.flags, F.GroupGift) then
		return false
	end
	if input.member ~= false then
		return false
	end
	local played = input.playSeconds
	return played ~= nil and isFinite(played) and played >= input.afterSeconds
end

-- Liste de GroupService:GetGroupsAsync -> le groupe y est ? (entrées illisibles ignorées)
function CommunityRules.InGroupList(groups: unknown, groupId: number): boolean
	if typeof(groups) ~= "table" or not isInteger(groupId) or groupId <= 0 then
		return false
	end
	for _, entry in ipairs(groups :: { unknown }) do
		if typeof(entry) == "table" and (entry :: { [string]: unknown }).Id == groupId then
			return true
		end
	end
	return false
end

return table.freeze(CommunityRules)
