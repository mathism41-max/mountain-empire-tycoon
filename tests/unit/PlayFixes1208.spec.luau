--!strict
-- PlayFixes1208.spec : correctifs du test PS5 du créateur du 2026-12-08 : boutons du Réveil déjà obtenus par le panneau (« Navette de la gare » refusée « Au maximum pour aujourd'hui », PadRules.Rank / MarkDonePads), damage de nuit (GroomerRules.CanStartIn), remontées à l'arrêt pendant le damage (VisitorRules, env.liftsPaused), usure lente de la neige. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local DayCycleRules = require(Shared.Utilities.DayCycleRules)
local Economy = require(Shared.Config.Economy)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local GroomerRules = require(Shared.Utilities.GroomerRules)
local PadRules = require(Shared.Utilities.PadRules)
local Refonte = require(Shared.Types.Refonte)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local VisitorTypes = require(Shared.Types.Visitor)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

type PadSpec = Refonte.PadSpec
type StationEnv = VisitorTypes.StationEnv
type SimState = VisitorTypes.SimState

local ST = VisitorTypes.Stages

local function spec(id: string): PadSpec
	local found = PadRules.Spec(id)
	assert(found ~= nil, `bouton absent de la Config : {id}`)
	return found
end

local function onboarding(pads: { [string]: number }): Refonte.OnboardingData
	return { phase = "Awakening", pads = pads, servedByHand = 0 }
end

-- Tous les boutons de la Config situés AVANT `id` (les deux voies), achetés à l'instant 1.
local function boughtBefore(id: string): { [string]: number }
	local pads: { [string]: number } = {}
	for _, item in EconomyProgression.Pads do
		if item.id == id then
			break
		end
		pads[item.id] = 1
	end
	return pads
end

local function env(overrides: { [string]: any }?): StationEnv
	local value: { [string]: any } = {
		open = true,
		liftLevel = 1,
		liftLengthMeters = 290,
		slopeLengthMeters = 300,
		rentalLevel = 0,
		cafeLevel = 0,
		stationBeauty = 0,
		cafeBeauty = 0,
		snow = {},
	}
	if overrides then
		for key, item in overrides do
			value[key] = item
		end
	end
	return value :: any
end

local function visitor(id: number, stage: number, timer: number): VisitorTypes.VisitorRecord
	local value: { [string]: any } = {
		id = id,
		stage = stage,
		timer = timer,
		duration = timer,
		needsRental = false,
		lapsLeft = 1,
		wait = 0,
		satExtra = 0,
		noCafe = false,
	}
	return value :: any
end

local function queueOf(count: number): SimState
	local state = VisitorRules.NewState(0, 0)
	for id = 1, count do
		local item = visitor(id, ST.LiftQueue, 0)
		table.insert(state.visitors, item)
		table.insert(state.liftQueue, item)
	end
	return state
end

local function countStage(state: SimState, stage: number): number
	local count = 0
	for _, item in state.visitors do
		if item.stage == stage then
			count += 1
		end
	end
	return count
end

return function(test: TestKit.TestFn)
	-- ===== Bug « Navette de la gare » =====

	test("PadRules.Rank : chaque bouton Step est une pastille PRÉCISE de sa ligne (Transport : 1 à 4)", function()
		Equal(PadRules.Rank(spec("Welcome4")), 1)
		Equal(PadRules.Rank(spec("Welcome6")), 2)
		Equal(PadRules.Rank(spec("Welcome7")), 3)
		Equal(PadRules.Rank(spec("Welcome9")), 4, "Navette de la gare = 4e pastille de Transport")
		Equal(PadRules.Rank(spec("TBar3")), 1, "Cable 1")
		Equal(PadRules.Rank(spec("TBar8")), 2, "Cable 2")
		Equal(PadRules.Rank(spec("RentalLevel2")), 1, "LevelUp")
		Nil(PadRules.Rank(spec("OpenSlope")), "Build : pas de rang")
		Nil(PadRules.Rank(spec("Notebook")))
	end)

	test("Config : le rang d'un bouton Step existe sur sa ligne et son prix est celui de cette pastille", function()
		for _, item in EconomyProgression.Pads do
			if item.effect == "Step" then
				local rank = PadRules.Rank(item) :: number
				local target = UpgradeRules.Target(item.target or "")
				assert(target ~= nil, `{item.id} : cible {item.target}`)
				local line = UpgradeRules.Line(target, item.line or "")
				assert(line ~= nil, `{item.id} : ligne {item.line}`)
				True(rank <= #line.steps, `{item.id} : rang {rank} <= {#line.steps} pastilles`)
				Equal(item.price, line.steps[rank], `{item.id} : prix de la pastille {rank}`)
			end
		end
	end)

	test("MarkDonePads : ligne Transport remplie par le panneau -> « Navette de la gare » faite, gratuite", function()
		local data = onboarding(boughtBefore("Welcome9"))
		local welcome9 = spec("Welcome9")
		-- Avant : la ligne est pleine (5/5 achetées au panneau), le bouton est le chantier courant.
		Equal(PadRules.Visible(data).Work, welcome9, "Navette de la gare visible")
		local function transportAt(steps: number): (PadSpec) -> number?
			return function(item: PadSpec): number?
				if item.effect == "Step" and item.target == "WelcomeSign" and item.line == "Transport" then
					return steps
				end
				return 0
			end
		end
		Nil(PadRules.MarkDonePads(data, transportAt(3), 9), "3 pastilles : la 4e reste à acheter au bouton")
		local pads = PadRules.MarkDonePads(data, transportAt(5), 9)
		True(pads ~= nil, "ligne pleine : bouton marqué")
		Equal((pads :: any).Welcome9, 9, "marqué à l'heure donnée")
		Equal((pads :: any).Welcome4, 1, "les boutons déjà achetés gardent leur date")
		local after = onboarding(pads :: any)
		local ok, refusal = PadRules.CanBuy("Welcome9", after, 3)
		Equal(ok, false)
		Equal(refusal, "Owned", "plus jamais « Cap » : « Déjà fait ! »")
		True(PadRules.Visible(after).Work ~= welcome9, "la voie des chantiers avance")
		-- 4 pastilles (une achetée au panneau en avance) : la navette est aussi faite (pas de pastille 5 à prix réduit).
		True(PadRules.MarkDonePads(data, transportAt(4), 9) ~= nil, "4/4 : faite")
	end)

	test(
		"MarkDonePads : objet absent (nil) ou rien d'avance -> rien ne change ; boutons déjà faits ignorés",
		function()
			local data = onboarding(boughtBefore("Welcome9"))
			Nil(PadRules.MarkDonePads(data, function(_: PadSpec): number?
				return nil
			end, 5))
			Nil(PadRules.MarkDonePads(onboarding({}), function(_: PadSpec): number?
				return 0
			end, 5))
			-- Renfort déjà acheté au menu Équipe (Extra 1) : bouton « 2e guichet » fait.
			local renfort = spec("SecondCounter")
			local pads = PadRules.MarkDonePads(onboarding({}), function(item: PadSpec): number?
				return if item.id == renfort.id then 1 else 0
			end, 4)
			Equal((pads :: any)[renfort.id], 4)
			-- Bâtiment déjà au niveau 2 (LevelUp) : « Agrandir la location » fait.
			local level = PadRules.MarkDonePads(onboarding({}), function(item: PadSpec): number?
				return if item.id == "RentalLevel2" then 1 else 0
			end, 6)
			Equal((level :: any).RentalLevel2, 6)
		end
	)

	-- ===== Damage de nuit, remontées à l'arrêt =====

	test("GroomerRules.CanStartIn : la dameuse ne sort que la nuit", function()
		True(GroomerRules.CanStartIn("Night"))
		Equal(GroomerRules.CanStartIn("Day"), false)
		Equal(GroomerRules.CanStartIn(""), false)
		local cycle = DayCycleRules.CycleSeconds()
		Equal(GroomerRules.CanStartIn(DayCycleRules.State(10).phase), false, "début du jour")
		True(GroomerRules.CanStartIn(DayCycleRules.State(cycle - 10).phase), "fin de la nuit")
	end)

	test("VisitorRules : dameuse en route -> aucune remontée n'embarque ; reprise ensuite", function()
		local state = queueOf(5)
		VisitorRules.Step(state, env({ liftsPaused = true, attract = 0 }), VisitorRules.NewReport())
		for _ = 1, 30 do
			VisitorRules.Step(state, env({ liftsPaused = true, attract = 0 }), VisitorRules.NewReport())
		end
		Equal(countStage(state, ST.Lift), 0, "personne sur le téléski pendant le damage")
		Equal(#state.liftQueue, 5, "la file attend")
		for _ = 1, 30 do
			VisitorRules.Step(state, env({ attract = 0 }), VisitorRules.NewReport())
		end
		True(countStage(state, ST.Lift) > 0, "le téléski repart après le passage")
		-- Télésiège : même arrêt.
		local chairState = VisitorRules.NewState(0, 0)
		for id = 1, 4 do
			local item = visitor(id, ST.ChairQueue, 0)
			table.insert(chairState.visitors, item)
			table.insert(chairState.chairQueue, item)
		end
		local chair: VisitorTypes.ChairEnv = { lengthMeters = 370, slopeLengthMeters = 330, snow = {} }
		for _ = 1, 20 do
			VisitorRules.Step(
				chairState,
				env({ liftsPaused = true, attract = 0, chair = chair }),
				VisitorRules.NewReport()
			)
		end
		Equal(countStage(chairState, ST.Chair), 0, "personne sur le télésiège pendant le damage")
	end)

	test("Neige : usure 1/16 par descente ; 200 descentes = -12,5", function()
		Equal(Economy.Snow.WearPerDescent, 0.0625)
		Equal(100 - 200 * Economy.Snow.WearPerDescent, 87.5)
	end)
end
