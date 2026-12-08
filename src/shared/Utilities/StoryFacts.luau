--!strict
-- StoryFacts : grandeurs de jeu lues dans le PROFIL du joueur pour les conditions des chapitres 2 à 7 (télésiège d'Émile, Guide, sommet, cabane, hôtel, décors, pistes, nuit, Fête, skieurs, neige, garage). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance) : le serveur (StoryService) l'appelle à chaque évaluation ; testé par
-- tests/unit/StoryChapters.spec. Rien ne vient du client. Liste et sens des grandeurs : Types/Story (FactId).

local Shared = script.Parent.Parent
local DayCycleRules = require(script.Parent.DayCycleRules)
local Economy = require(Shared.Config.Economy)
local EconomySummit = require(Shared.Config.EconomySummit)
local PlayerData = require(Shared.Types.PlayerData)
local SnowRules = require(script.Parent.SnowRules)
local StoryTypes = require(Shared.Types.Story)
local SummitRules = require(script.Parent.SummitRules)
local UpgradeRules = require(script.Parent.UpgradeRules)
local V1Rules = require(script.Parent.V1Rules)
local V1Save = require(script.Parent.V1Save)

type Facts = StoryTypes.Facts

local BENCH = "Bench"
local LIGHTING = "Lighting"
local GARAGE_PAD = "Garage"

local StoryFacts = {}

local function flag(value: boolean): number
	return if value then 1 else 0
end

local function count(value: unknown): number
	return if typeof(value) == "number"
			and value == value
			and value >= 0
			and value < math.huge
		then math.floor(value)
		else 0
end

-- Sections réparées du télésiège d'Émile : ligne EconomySummit.GateLine du premier télésiège (plus petit identifiant,
-- comme UpgradeService.FirstOfKind et le portillon du sommet).
local function chairSections(data: PlayerData.PlayerData): number
	local best: number? = nil
	for _, list in { data.station.buildings, data.station.lifts } :: { { any } } do
		for _, object in list do
			if object.kind == EconomySummit.GateLiftKind and (best == nil or object.id < best) then
				best = object.id
			end
		end
	end
	if best == nil then
		return 0
	end
	local lines = data.upgrades[UpgradeRules.KeyFor(best)]
	return if lines then count(lines[EconomySummit.GateLine]) else 0
end

-- Toutes les grandeurs, à l'instant `now` (os.time() du serveur). `cycleNow` : horloge du CYCLE jour / nuit du
-- serveur (os.time() + DayCycleService.GetOffset() : la même que le ciel, la dameuse et le HUD) ; absent : `now`.
-- U0-B (P1, QA 2026-12-09) : Night suivait os.time() seul, donc une nuit forcée (bouton admin « Nuit », MET_Debug
-- DayCycleSkip) ne comptait pas pour l'histoire. Seul Night lit `cycleNow` ; Party et CabinToday restent sur l'heure
-- réelle `now` (fin de Fête et jour UTC sont sauvegardés en os.time()).
function StoryFacts.Of(data: PlayerData.PlayerData, now: number, cycleNow: number?): Facts
	local benches, lights = 0, 0
	for _, building in data.station.buildings do
		if building.kind == BENCH then
			benches += 1
		end
		if Economy.Beauty.Families[building.kind] == LIGHTING then
			lights += 1
		end
	end
	local slopes = data.station.slopes
	local minSnow, maxSnow = math.huge, 0
	for _, slope in slopes do
		local mean = if slope.snow then SnowRules.Mean(slope.snow) else 0
		minSnow = math.min(minSnow, mean)
		maxSnow = math.max(maxSnow, mean)
	end
	if #slopes == 0 then
		minSnow = 0
	end
	local v1 = data.v1
	return {
		ChairSections = chairSections(data),
		GuideBest = count(data.guide.best),
		SummitFound = flag(SummitRules.IsDiscovered(data.gc)),
		Treehouse = flag(V1Rules.IsDone(v1, "Treehouse")),
		Hotel = flag(V1Rules.IsDone(v1, "Hotel")),
		CabinToday = flag(V1Rules.IsDone(v1, "Treehouse") and V1Save.Decode(v1).chocolateDay == V1Rules.UtcDay(now)),
		Benches = benches,
		Lights = lights,
		Slopes = #slopes,
		Night = flag(DayCycleRules.State(cycleNow or now).phase == "Night"),
		Party = flag(count(data.boosts.partyEndsAt) > now),
		Skiers = count(data.stats.skiersWelcomed),
		MinSnow = math.floor(minSnow),
		MaxSnow = math.floor(maxSnow),
		Garage = flag(data.onboarding.pads[GARAGE_PAD] ~= nil),
	}
end

-- Texte compact pour MET_Debug (« ChairSections=2,GuideBest=1,… » dans l'ordre de Types/Story.FactIds).
function StoryFacts.Text(facts: Facts): string
	local parts: { string } = {}
	for _, id in StoryTypes.FactIds do
		table.insert(parts, `{id}={facts[id] or 0}`)
	end
	return table.concat(parts, ",")
end

return table.freeze(StoryFacts)
