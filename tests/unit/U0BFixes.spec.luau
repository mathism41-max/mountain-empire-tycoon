--!strict
-- U0BFixes.spec : lot U0-B (relecture QA du 2026-12-09, docs/reports/qa-correctifs-test-soir-2026-12-08.md). P1 : la nuit de l'histoire suit l'horloge du cycle (décalage admin / DayCycleSkip compris). Propriétaire : lead-luau-developer.
-- Règles PURES : aucun service (StoryService passe os.time() + DayCycleService.GetOffset() à StoryFacts.Of).
-- Écrite le 2026-12-09, NON exécutée à la livraison (aucun runner Luau hors Studio).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local DayCycleRules = require(Shared.Utilities.DayCycleRules)
local PlayerData = require(Shared.Types.PlayerData)
local Story = require(Shared.Config.Story)
local StoryFacts = require(Shared.Utilities.StoryFacts)
local StoryRules = require(Shared.Utilities.StoryRules)
local StoryTypes = require(Shared.Types.Story)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local NOW = 1_800_000_000

-- Premier instant >= `from` dans la phase voulue (pas de 10 s, un cycle au plus).
local function firstIn(phase: string, from: number): number
	local t = from
	while DayCycleRules.State(t).phase ~= phase and t < from + DayCycleRules.CycleSeconds() do
		t += 10
	end
	return t
end

-- Décalage posé par DayCycleService.SkipPhaseForAdmin depuis `offset` (même formule, copiée ici).
local function adminSkip(offset: number, now: number): number
	local config = DayCycleRules.Default
	local state = DayCycleRules.State(now + offset)
	return (offset + math.ceil(state.secondsLeft) + 1) % (config.DaySeconds + config.NightSeconds)
end

local function evalInput(
	facts: StoryTypes.Facts,
	now: number,
	opened: { [string]: StoryTypes.OpenSnapshot }?
): StoryRules.EvalInput
	return {
		story = StoryRules.Empty(),
		objectives = {},
		heritage = {},
		now = now,
		pads = {},
		facts = facts,
		opened = opened or {},
	}
end

return function(test: TestKit.TestFn)
	-- ===== P1 : nuit de l'histoire = nuit du cycle du serveur =====

	test("P1 : StoryFacts.Of lit la nuit sur l'horloge du cycle (cycleNow), Fête sur l'heure réelle", function()
		local data = PlayerData.Default(NOW - 100)
		local day = firstIn("Day", NOW)
		local offset = adminSkip(0, day) -- bouton admin « Nuit » pressé en plein jour
		Equal(DayCycleRules.State(day + offset).phase, "Night", "le décalage admin donne bien la nuit")
		Equal(StoryFacts.Of(data, day).Night, 0, "sans horloge du cycle : heure réelle (jour)")
		Equal(StoryFacts.Of(data, day, day + offset).Night, 1, "nuit forcée : comptée par l'histoire")
		Equal(StoryFacts.Of(data, day, day).Night, 0, "décalage nul : comme avant")
		-- La Fête reste sur l'heure réelle : en cours jusqu'à day + 60, même si l'horloge du cycle est bien plus loin.
		data.boosts.partyEndsAt = day + 60
		Equal(StoryFacts.Of(data, day, day + 10_000).Party, 1, "Fête en cours (heure réelle)")
		Equal(StoryFacts.Of(data, day + 61, day - 10_000).Party, 0, "Fête finie à l'heure réelle")
		-- Retour au jour : seconde pression (nuit -> jour).
		local back = adminSkip(offset, day)
		Equal(DayCycleRules.State(day + back).phase, "Day")
		Equal(StoryFacts.Of(data, day, day + back).Night, 0, "seconde pression : jour pour l'histoire aussi")
	end)

	test("P1 : pour tout décalage, Night = phase du ciel à os.time() + décalage", function()
		local data = PlayerData.Default(NOW - 100)
		local cycle = DayCycleRules.CycleSeconds()
		for offset = 0, cycle, 37 do
			local expected = if DayCycleRules.State(NOW + offset).phase == "Night" then 1 else 0
			Equal(StoryFacts.Of(data, NOW, NOW + offset).Night, expected, `décalage {offset}`)
		end
	end)

	test("P1 : missions de nuit (6.S, 7.1, 7.2, 7.3) remplies pendant une nuit forcée", function()
		local data = PlayerData.Default(NOW - 100)
		data.station.slopes = {
			{ id = 10, width = 1, paid = 0, points = {}, snow = { 100, 100 } },
			{ id = 11, width = 1, paid = 0, points = {}, snow = { 60, 60 } },
		} :: any
		local day = firstIn("Day", NOW)
		data.boosts.partyEndsAt = day + 600
		local offset = adminSkip(0, day)
		local forced = StoryFacts.Of(data, day, day + offset)
		local real = StoryFacts.Of(data, day)
		for _, id in { "Ch06MS", "Ch07M2", "Ch07M3" } do
			True(StoryRules.FactsMet(forced, Story.Missions[id].facts), `{id} : remplie en nuit forcée`)
			Equal(StoryRules.FactsMet(real, Story.Missions[id].facts), false, `{id} : pas de jour (heure réelle)`)
		end
		-- 7.1 : de nuit + attente depuis l'ouverture vue dans la session.
		local wait = Story.Missions.Ch07M1.waitSeconds or 0
		local opened = { Ch07M1 = { at = day - wait, skiers = 0 } }
		True(StoryRules.ConditionsMet(evalInput(forced, day, opened), "Ch07M1"), "7.1 : nuit forcée + attente")
		Equal(StoryRules.ConditionsMet(evalInput(real, day, opened), "Ch07M1"), false, "7.1 : jour réel")
	end)
end
