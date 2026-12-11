--!strict
-- RefonteB2.spec : tests des règles PURES du serveur de la refonte (étape B2) : sous-améliorations (UpgradeRules), employés (CrewRules), boutons au sol (PadRules), boosts gratuits (BoostRules), cadeau du jour (DailyRules), mode guichet de la simulation (VisitorRules), et structure des boutons (`Pads`) et pastilles (`Upgrades`) remplis par l'économie. Propriétaire : lead-luau-developer.
-- Références : docs/design/ARBRE_COMPETENCES_XP.md §3, docs/design/ETUDE_TYCOONS_ROBLOX.md §4.3, DEC-046, DEC-047, DEC-048.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BoostRules = require(Shared.Utilities.BoostRules)
local Buildings = require(Shared.Config.Buildings)
local CrewRules = require(Shared.Utilities.CrewRules)
local DailyRules = require(Shared.Utilities.DailyRules)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local InputActions = require(Shared.Config.InputActions)
local Limits = require(Shared.Config.Limits)
local PadRules = require(Shared.Utilities.PadRules)
local Refonte = require(Shared.Types.Refonte)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local VisitorTypes = require(Shared.Types.Visitor)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local CONFIG = EconomyProgression
-- 2026-12-10 : Config complète, sans les plaques coupées (DisabledPads) : les tests du parcours d'origine la gardent.
local FULL = table.clone(CONFIG) :: any
FULL.DisabledPads = nil

-- Genres de bouton sans modèle ni catalogue au prototype (bouton payé, aucun objet posé : PadService). Toute
-- nouvelle valeur de la Config qui n'est ni ici, ni dans Config/Buildings, ni traitée à part, fait échouer le test.
local NOT_PLACED: { [string]: boolean } = {
	GroomerMachine = true,
	Bunting = true,
	SledWood = true,
	FlagPole = true,
	Deckchair = true,
	OldSignGreen = true,
	OldSignBlue = true,
	OldStation = true,
}
local SPECIAL_TARGETS: { [string]: boolean } = { Slope = true, TBar = true, Cafe = true }
local ALIASES: { [string]: string } = { FirSmall = "Tree" }

local function onboarding(pads: { [string]: number }?, phase: Refonte.Phase?): Refonte.OnboardingData
	return { phase = phase or "Awakening", pads = pads or {}, servedByHand = 0 }
end

local function boosts(): Refonte.BoostData
	return {
		stock = { Party = 1, Speed = 0 },
		partyEndsAt = 0,
		speedEndsAt = 0,
		partyDay = 0,
		partyUsedToday = 0,
		freePartyDay = 0,
	}
end

local function stationEnv(counter: VisitorTypes.CounterEnv?): VisitorTypes.StationEnv
	local env = VisitorRules.EmptyEnv()
	env.open = true
	env.liftLevel = 1
	env.liftLengthMeters = 290
	env.slopeLengthMeters = 315.8
	env.rentalLevel = 1
	env.counter = counter
	return env
end

local function counterEnv(overrides: { [string]: any }?): VisitorTypes.CounterEnv
	local value: { [string]: any } = {
		arrivalsPerMinute = 60,
		staffPerMinute = 0,
		patienceSeconds = 0,
		pauseAt = 12,
		spendMultiplier = 1,
		rentalPrice = 300,
	}
	for key, item in overrides or {} do
		value[key] = item
	end
	return value :: any
end

local function run(state: VisitorTypes.SimState, env: VisitorTypes.StationEnv, steps: number): VisitorTypes.StepReport
	local report = VisitorRules.NewReport()
	for _ = 1, steps do
		VisitorRules.Step(state, env, report)
	end
	return report
end

return function(test: TestKit.TestFn)
	-- ===== Sous-améliorations =====

	test("UpgradeRules : installations fixes, clés, prix remisés arrondis à 0,10 €", function()
		Equal(UpgradeRules.FixtureIds.WelcomeSign, Limits.MaxId)
		Equal(UpgradeRules.FixtureIds.Counter, Limits.MaxId - 1)
		Equal(UpgradeRules.FixtureKind(Limits.MaxId - 1), "Counter")
		Nil(UpgradeRules.FixtureKind(12))
		Equal(UpgradeRules.KeyFor(12), "o12")
		Equal(UpgradeRules.KeyFor(Limits.MaxId), "WelcomeSign")
		Equal(UpgradeRules.Discounted(1520, 0), 1520)
		Equal(UpgradeRules.Discounted(1520, 0.15), 1290, "1 292 -> 1 290")
		Equal(UpgradeRules.Discounted(10, 0.9), 10, "minimum 0,10 €")
		Equal(UpgradeRules.Discounted(0, 0.1), 0)
		Equal(UpgradeRules.Discount("Lifts", { LiftUpgradeDiscount = 5 }), 0.9, "remise bornée")
		Equal(UpgradeRules.Discount("None", { LiftUpgradeDiscount = 0.1 }), 0)
	end)

	test("UpgradeRules.CheckStep : ligne inconnue, ligne pleine, niveau et étoiles requis, prix", function()
		local function check(kind: string, line: string, current: number, level: number, stars: number)
			return UpgradeRules.CheckStep({
				kind = kind,
				line = line,
				current = current,
				level = level,
				stars = stars,
				discount = 0,
			})
		end
		local ok, err, price, nextSteps = check("TBar", "Poles", 0, 1, 0)
		True(ok)
		Equal(price, 500)
		Equal(nextSteps, 1)
		Equal(select(2, check("TBar", "Nope", 0, 1, 0)), "Invalid")
		Equal(select(2, check("Nothing", "Poles", 0, 1, 0)), "Invalid")
		Equal(select(2, check("TBar", "Cable", 14, 1, 0)), "Cap", "DEC-064 : câble 14 pastilles")
		Equal(select(2, check("TBar", "HeatedStation", 0, 1, 1)), "Locked", "Gare chauffée : 2 étoiles")
		Equal(select(2, check("Rental", "Gear", 0, 1, 5)), "Locked", "matériel : location niv. 2")
		True((check("Rental", "Gear", 0, 2, 0)), "location niv. 2 : ouvert")
		Nil(err)
	end)

	test("UpgradeRules : effets multiplicatifs (arrivées, capacité, guichet) et additifs, barre de niveau", function()
		local sign = UpgradeRules.Target("WelcomeSign") :: Refonte.UpgradeTargetSpec
		local totals = UpgradeRules.ObjectTotals(sign, { Ads = 2, Transport = 1 })
		-- ACCUEIL_10_MIN §13 : début des lignes Ads 0,45 et Transport 0,1062 (Config) ; effets multipliés.
		local ads = UpgradeRules.Line(sign, "Ads") :: Refonte.UpgradeLineSpec
		local transport = UpgradeRules.Line(sign, "Transport") :: Refonte.UpgradeLineSpec
		Near(ads.perStep[1], 0.45, 1e-12)
		Near(ads.perStep[2], 0.45, 1e-12)
		Near(transport.perStep[1], 0.1062, 1e-12)
		Near(totals.Arrivals, 1.45 * 1.45 * 1.1062, 1e-9, "3 pastilles : 1,45² × 1,1062")
		local tbar = UpgradeRules.Target("TBar") :: Refonte.UpgradeTargetSpec
		local lift = UpgradeRules.ObjectTotals(tbar, { Poles = 1, HeatedStation = 2 })
		Near(lift.LiftCapacity, 1.25, 1e-9)
		Equal(lift.LiftPatience, 20, "additif")
		local motor = UpgradeRules.Line(tbar, "Motor") :: Refonte.UpgradeLineSpec
		Equal(UpgradeRules.LevelSteps(tbar, { Poles = 3, Motor = 99 }), 3 + #motor.steps, "plafonné par ligne")
		local spec, full = UpgradeRules.NextLevel(tbar, { Poles = 3, Motor = 4, Cable = 2, HeatedStation = 3 }, 1)
		True(spec ~= nil and full, "12 pastilles : niveau 2 possible")
		local kinds: { [string]: string } = { o3 = "TBar", o4 = "TBar", WelcomeSign = "WelcomeSign" }
		local station = UpgradeRules.Totals(
			{ o3 = { Poles = 1 }, o4 = { Poles = 1 }, o9 = { Poles = 3 } },
			function(key)
				return kinds[key]
			end
		)
		Near(station.LiftCapacity, 1.25 * 1.25, 1e-9, "objet disparu (o9) ignoré")
		Equal(UpgradeRules.Effect({}, "Arrivals"), 1)
		Equal(UpgradeRules.Effect({}, "RentalPrice"), 0)
		Equal(UpgradeRules.StepsAttribute({ Poles = 2, Motor = 1, Cable = 0 }), "Motor=1,Poles=2")
		Equal(UpgradeRules.StepsAttribute(nil), "")
	end)

	test(
		"UpgradeRules : débits (1,5 arrivée/min de base, téléski 60 / intervalle × pastilles × arbre)",
		function()
			Equal(UpgradeRules.BaseArrivalsPerMinute(), 1.5)
			Near(UpgradeRules.ArrivalsPerMinute(1.28, 0.1, 1), 1.5 * 1.28 * 1.1, 1e-9)
			Equal(UpgradeRules.ArrivalsPerMinute(2, 0, 0), 0, "attractivité nulle")
			Near(UpgradeRules.LiftPerMinute(9, 1.25, 0), 60 / 9 * 1.25, 1e-9)
			Equal(UpgradeRules.LiftPerMinute(0, 1, 0), 0)
		end
	)

	-- ===== Employés =====

	test("CrewRules : ouverture des postes, prix remisés, qualités, débit, attribut", function()
		True(CrewRules.IsOpen("Tickets", { rentalLevel = 0, barCounter = false }))
		True(not CrewRules.IsOpen("Rental", { rentalLevel = 1, barCounter = true }))
		True(CrewRules.IsOpen("Rental", { rentalLevel = 2, barCounter = false }))
		True(CrewRules.IsOpen("Bar", { rentalLevel = 0, barCounter = true }))
		True(not CrewRules.IsOpen("Nope", { rentalLevel = 9, barCounter = true }))
		Equal(CrewRules.HirePrice("Tickets", {}), 3000)
		Equal(CrewRules.HirePrice("Tickets", { HireDiscount = 0.1 }), 2700)
		Nil(CrewRules.HirePrice("Nope", {}))
		local lea: Refonte.CrewRecord = { hired = true, paid = 3000, traits = { Speed = 0, Kindness = 0, Extra = 0 } }
		local ok, _, price, nextSteps = CrewRules.CheckTrain("Tickets", "Extra", lea, {})
		True(ok)
		Equal(price, 6000, "Renfort 1 = « 2e guichet et 2e caissier »")
		Equal(nextSteps, 1)
		Equal(select(2, CrewRules.CheckTrain("Tickets", "Speed", nil, {})), "Locked")
		Equal(select(2, CrewRules.CheckTrain("Tickets", "Fly", lea, {})), "Invalid")
		local full: Refonte.CrewRecord = { hired = true, paid = 0, traits = { Speed = 11, Kindness = 0, Extra = 3 } }
		Equal(select(2, CrewRules.CheckTrain("Tickets", "Speed", full, {})), "Cap", "DEC-064 : Rapidité 11")
		Equal(CrewRules.StaffCount(nil), 0)
		Equal(CrewRules.StaffCount(full), 4)
		Near(CrewRules.PostRate("Tickets", lea, 1, 0), 15, 1e-9, "Léa : 1 client / 4 s (2026-12-08)")
		Near(CrewRules.PostRate("Tickets", lea, 4 / 3, 0), 20, 1e-9, "caisse enregistreuse : 20 / min")
		Equal(CrewRules.PostRate("Tickets", nil, 2, 0), 0)
		Equal(CrewRules.Attribute({ Tickets = lea }), "Tickets=1:0:0:0")
	end)

	test(
		"CrewRules.CounterPatience : infinie avant la 1re embauche, puis 60 s + Amabilité + pastilles + arbre",
		function()
			local base = { everHired = false, neverLeaves = false, kindness = 3, upgradeSeconds = 10, treeSeconds = 5 }
			Equal(CrewRules.CounterPatience(base), 0, "infinie (DEC-046)")
			base.everHired = true
			Equal(CrewRules.CounterPatience(base), 60 + 30 + 10 + 5)
			base.kindness = 7
			Equal(CrewRules.CounterPatience(base), 60 + 50 + 10 + 10 + 5, "DEC-064 : +5 s à partir de la 6e")
			base.neverLeaves = true
			Equal(CrewRules.CounterPatience(base), 0, "ACC_SB")
			True(CrewRules.EverHired({ Tickets = { hired = true, paid = 0, traits = {} } }))
			True(not CrewRules.EverHired({}))
		end
	)

	-- ===== Boutons au sol =====

	test("PadRules : deux plaques visibles, conditions, refus, fin du Réveil", function()
		local fresh = onboarding()
		True(PadRules.IsActive(fresh))
		Equal(PadRules.EffectivePhase(fresh), "Awakening")
		local visible = PadRules.Visible(fresh, FULL)
		Equal((visible.Work :: Refonte.PadSpec).id, "OpenSlope")
		Equal((visible.Small :: Refonte.PadSpec).id, "DecorFir")
		Equal(PadRules.VisibleAttribute(visible), "OpenSlope,DecorFir")
		Equal(
			PadRules.Condition(visible.Small :: Refonte.PadSpec, fresh, 0),
			"Requires",
			"sapin après la gare (TBar6, ACCUEIL_10_MIN §12)"
		)
		Equal(select(2, PadRules.CanBuy("DecorFir", fresh, 0, FULL)), "Locked")
		Equal(select(2, PadRules.CanBuy("OpenTBar", fresh, 0)), "Locked", "pas le 1er de sa voie")
		Equal(select(2, PadRules.CanBuy("Nope", fresh, 0)), "Invalid")
		True((PadRules.CanBuy("OpenSlope", fresh, 0)))
		local later = onboarding({ OpenSlope = 1, OpenTBar = 2, RentalCabin = 3 })
		Equal(select(2, PadRules.CanBuy("OpenSlope", later, 0)), "Owned")
		-- ACCUEIL_10_MIN §12 : les petits plus attendent la fin de la grande réparation (requires TBar6), plus la location.
		Equal(
			select(2, PadRules.CanBuy("DecorFir", later, 0, FULL)),
			"Locked",
			"sapin encore fermé après la location"
		)
		local repaired = onboarding({ OpenSlope = 1, OpenTBar = 2, RentalCabin = 3, TBar6 = 4 })
		True((PadRules.CanBuy("DecorFir", repaired, 0, FULL)), "sapin ouvert après la gare (TBar6)")
		-- 2026-12-10 (décision du créateur) : avec la Config du jeu, les petits plus de décor sont coupés.
		Equal(select(2, PadRules.CanBuy("DecorFir", repaired, 0)), "Locked", "sapin coupé (DisabledPads)")
		Equal(PadRules.VisibleAttribute(PadRules.Visible(repaired)), "Welcome1,", "aucun petit plus visible")
		Equal(PadRules.BoughtCount(later), 3)
		local done = onboarding({}, "FreeBuild")
		Equal(select(2, PadRules.CanBuy("OpenSlope", done, 0)), "Phase")
		Equal(PadRules.VisibleAttribute(PadRules.Visible(done)), ",")
		-- Config sans bouton : aucun joueur bloqué (phase effective FreeBuild).
		local empty = table.clone(CONFIG) :: any
		empty.Pads = {}
		Equal(PadRules.EffectivePhase(fresh, empty), "FreeBuild")
	end)

	test("PadRules : le parcours conseillé achète les 43 boutons dans l'ordre de la Config", function()
		local state = onboarding()
		local bought = 0
		for _ = 1, 200 do
			local visible = PadRules.Visible(state, FULL)
			local pick: Refonte.PadSpec? = nil
			for _, lane in { "Small", "Work" } do
				local spec: Refonte.PadSpec? = (visible :: any)[lane]
				if spec and PadRules.Condition(spec, state, 5) == "" then
					pick = spec
					break
				end
			end
			if pick == nil then
				break
			end
			True((PadRules.CanBuy(pick.id, state, 5, FULL)), pick.id)
			local pads = table.clone(state.pads)
			pads[pick.id] = bought
			state = onboarding(pads)
			bought += 1
		end
		Equal(bought, #CONFIG.Pads, "tous les boutons achetables")
	end)

	test(
		"PadRules : Config du jeu (2026-12-10) : petits plus de décor coupés, chantiers et carnet toujours atteints",
		function()
			local disabled = CONFIG.DisabledPads or {}
			local off = 0
			for _, spec in CONFIG.Pads do
				if disabled[spec.id] then
					off += 1
					Equal(spec.lane, "Small", `{spec.id} : seule la voie Small est coupée`)
				end
			end
			Equal(off, 10, "les 10 petits plus")
			local state = onboarding()
			local bought = 0
			for _ = 1, 200 do
				local visible = PadRules.Visible(state)
				Nil(visible.Small, "aucun petit plus visible")
				for _, shown in PadRules.Shown(state) do
					True(not disabled[shown.spec.id], `{shown.spec.id} montré alors qu'il est coupé`)
				end
				local pick: Refonte.PadSpec? = visible.Work
				if pick == nil or PadRules.Condition(pick, state, 5) ~= "" then
					break
				end
				True((PadRules.CanBuy(pick.id, state, 5)), pick.id)
				local pads = table.clone(state.pads)
				pads[pick.id] = bought
				state = onboarding(pads)
				bought += 1
			end
			Equal(bought, #CONFIG.Pads - off, "tous les chantiers achetables")
			-- QA S1 (2026-12-10) : planche « x / 33 » : total et compte sans les plaques coupées.
			Equal(PadRules.Total(), 33, "33 boutons du Réveil")
			Equal(PadRules.Total(FULL), #CONFIG.Pads, "Config complète : tous les boutons")
			Equal(PadRules.BoughtCount(state), 33, "tous les chantiers comptés")
			local withOld = table.clone(state.pads)
			withOld.DecorBench = 1 -- profil ancien : petit plus acheté avant la coupure
			Equal(PadRules.BoughtCount(onboarding(withOld)), 33, "une plaque coupée n'est pas comptée")
			True(state.pads.Notebook ~= nil, "le carnet (fin du Réveil) est atteint")
			True(state.pads.TBar6 ~= nil, "la grande réparation (gare, TBar6) est atteinte")
		end
	)

	-- ===== Structure des valeurs de l'économie (Pads, Upgrades) =====

	test("Config.Pads : 43 boutons, identifiants uniques, voies, prix, maintien, cibles connues", function()
		Equal(#CONFIG.Pads, 43)
		local seen: { [string]: boolean } = {}
		local works, smalls = 0, 0
		for _, spec in CONFIG.Pads do
			True(not seen[spec.id], `double : {spec.id}`)
			seen[spec.id] = true
			True(string.match(spec.id, "^%a[%w_]*$") ~= nil and #spec.id <= 24, `identifiant {spec.id}`)
			if spec.lane == "Work" then
				works += 1
			else
				Equal(spec.lane, "Small", spec.id)
				smalls += 1
			end
			True(
				spec.price == math.floor(spec.price)
					and (
						spec.price > 0
						or spec.effect == "Notebook"
						-- ACCUEIL_10_MIN §12 : piste et téléski de l'accueil « Offert » (EconomyRules.IsValidPrice)
						or spec.id == "OpenSlope"
						or spec.id == "OpenTBar"
					),
				`prix {spec.id}`
			)
			Equal(spec.holdSeconds, if spec.price > 5000 then 0.5 else 0, `maintien {spec.id}`)
			for _, required in spec.requires or {} do
				True(seen[required] or PadRules.Spec(required) ~= nil, `requires inconnu : {required}`)
			end
			if spec.effect == "Build" or spec.effect == "Decor" then
				local target = spec.target or ""
				local kind = ALIASES[target] or target
				True(
					SPECIAL_TARGETS[target] or Buildings.Specs[kind] ~= nil or NOT_PLACED[target],
					`cible sans pose : {spec.id} -> {target}`
				)
				local placed = Buildings.Specs[kind] ~= nil and not SPECIAL_TARGETS[target]
				-- B6 : un bâtiment « Spot » vise un EMPLACEMENT (Rental_A, Groomer_A) ; un décor, sa place fixe.
				local onSpot = placed and Buildings.Specs[kind].placement == "Spot"
				local exists = if onSpot
					then ValleyTemplate.Emplacements[spec.spot] ~= nil
					else ValleyTemplate.Spots[spec.spot] ~= nil
				True(not placed or exists, `emplacement absent : {spec.spot}`)
			end
		end
		Equal(works, 33)
		Equal(smalls, 10)
		Equal(CONFIG.Pads[33].effect, "Notebook", "le carnet ferme la voie des chantiers")
	end)

	test("Config.Pads : chaque pastille, niveau, embauche et renfort a le prix de son objet", function()
		local used: { [string]: number } = {}
		for _, spec in CONFIG.Pads do
			if spec.effect == "Step" then
				local target = UpgradeRules.Target(spec.target or "")
				assert(target, `cible de pastille inconnue : {spec.id}`)
				local line = UpgradeRules.Line(target, spec.line or "")
				assert(line, `ligne inconnue : {spec.id}`)
				local key = `{spec.target}/{spec.line}`
				used[key] = (used[key] or 0) + 1
				Equal(spec.price, line.steps[used[key]], `prix de {spec.id}`)
			elseif spec.effect == "LevelUp" then
				local target = UpgradeRules.Target(spec.target or "") :: Refonte.UpgradeTargetSpec
				Equal(spec.price, target.levels[1].price, `niveau de {spec.id}`)
			elseif spec.effect == "Hire" then
				Equal(spec.price, CONFIG.Staff[spec.post :: string].HireCost, spec.id)
			elseif spec.effect == "Renfort" then
				Equal(spec.price, CONFIG.Staff[spec.post :: string].ExtraSteps[1], spec.id)
			end
		end
	end)

	test("Config.Upgrades : lignes valides (prix entiers > 0, effets de même longueur, identifiants)", function()
		for kind, target in CONFIG.Upgrades do
			Equal(target.kind, kind)
			local ids: { [string]: boolean } = {}
			for _, line in target.lines do
				True(
					not ids[line.id] and string.match(line.id, "^%a[%w_]*$") ~= nil and #line.id <= 16,
					`{kind}.{line.id}`
				)
				ids[line.id] = true
				Equal(#line.perStep, #line.steps, `{kind}.{line.id} perStep`)
				for _, price in line.steps do
					True(price > 0 and price == math.floor(price), `{kind}.{line.id} prix`)
				end
			end
			for _, level in target.levels do
				True(level.price > 0 and level.stepsRequired >= 0, `{kind} niveau {level.level}`)
			end
		end
	end)

	-- ===== Boosts =====

	test("BoostRules : activation, prolongation plafonnée, plafond quotidien, stock borné, ×2 au plus", function()
		local data = boosts()
		local ok, _, out, endsAt = BoostRules.Activate(data, "Party", NOW, {})
		True(ok)
		Equal(endsAt, NOW + 180)
		local active = out :: Refonte.BoostData
		Equal(active.stock.Party, 0)
		Equal(data.stock.Party, 1, "état d'entrée intact")
		Equal(BoostRules.SpendMultiplier(active, NOW + 10), 2)
		Equal(BoostRules.SpendMultiplier(active, NOW + 181), 1)
		Equal(select(2, BoostRules.Activate(active, "Party", NOW, {})), "NoStock")
		Equal(select(2, BoostRules.Activate(data, "Jump", NOW, {})), "Invalid")
		-- Prolonger : 3 Fêtes d'affilée = 540 s (MaxRemaining), la 4e est refusée.
		local many = boosts()
		many.stock.Party = 4
		for index = 1, 3 do
			local accepted, _, nextData = BoostRules.Activate(many, "Party", NOW, {})
			True(accepted, `Fête {index}`)
			many = nextData :: Refonte.BoostData
		end
		Equal(select(2, BoostRules.Activate(many, "Party", NOW, {})), "Cap")
		-- Plafond quotidien (1 800 s).
		local capped = boosts()
		capped.partyDay = BoostRules.Day(NOW)
		capped.partyUsedToday = 1700
		Equal(select(2, BoostRules.Activate(capped, "Party", NOW, {})), "Cap")
		Equal(BoostRules.PartyLeftToday(capped, NOW, {}), 100)
		local granted, added = BoostRules.Grant(boosts(), "Speed", 9, {})
		Equal(added, 5)
		Equal(granted.stock.Speed, 5)
		Equal(BoostRules.StockAttribute(granted.stock), "Party=1,Speed=5")
	end)

	-- ===== Cadeau du jour =====

	test(
		"DailyRules : prêt 20 h après, 0 € le tout 1er jour (DEC-156), montant plancher et arrondi, cycle de 7 jours",
		function()
			local daily: Refonte.DailyData =
				{ nextDay = 1, cycle = 0, streak = 0, lastAt = 0, refCentsPerMin = 0, decorsOwed = {} }
			Equal(DailyRules.ReadyAt(daily), 0)
			local ok, _, out, gift = DailyRules.Open(daily, NOW)
			True(ok)
			Equal((gift :: Refonte.DailyGiftResult).cents, 0, "DEC-156 point 3 : plus de cagnotte au 1er jour")
			local next1 = out :: Refonte.DailyData
			Equal(next1.nextDay, 2)
			Equal(DailyRules.ReadyAt(next1), NOW + 20 * 3600)
			Equal(select(2, DailyRules.Open(next1, NOW + 3600)), "NotReady")
			-- Jour 3 : 5 min de revenu de référence (777 c/min -> 3 885), arrondi à 0,50 € en dessous.
			local day3 = CONFIG.Daily.FirstWeek[3] -- DEC-146 : 3e cadeau (5 min, plancher 30 €)
			Equal(DailyRules.MoneyFor(day3, 777, false), 3850)
			Equal(DailyRules.MoneyFor(day3, 10, false), 3000, "plancher")
			Equal(DailyRules.MoneyFor(CONFIG.Daily.FirstWeek[2], 999, false), 0, "jour sans argent")
			local last: Refonte.DailyData =
				{ nextDay = 7, cycle = 0, streak = 6, lastAt = NOW, refCentsPerMin = 0, decorsOwed = {} }
			local _, _, wrapped, gift7 = DailyRules.Open(last, NOW + 30 * 3600)
			Equal((wrapped :: Refonte.DailyData).nextDay, 1)
			Equal((wrapped :: Refonte.DailyData).cycle, 1)
			Equal((wrapped :: Refonte.DailyData).streak, 7)
			-- DEC-146 (variante A) : le 7e cadeau = 10 min + aurore + sommet ; le décor Rare est retiré.
			Nil((gift7 :: Refonte.DailyGiftResult).decor)
			Equal(table.concat((gift7 :: Refonte.DailyGiftResult).chests or {}, ","), "Glow,Summit")
			Nil(DailyRules.RefFromWindow(500, 30), "fenêtre trop courte")
			Equal(DailyRules.RefFromWindow(1500, 300), 300)
		end
	)

	test(
		"DailyRules.ShouldAutoOpen : une fois, après la cinématique et après le 1er achat, jamais pendant un effet",
		function()
			local function input(overrides: { [string]: any }?): DailyRules.AutoOpenInput
				local value: { [string]: any } = {
					shown = false,
					loaded = true,
					ready = true,
					arrivalDone = true,
					playing = false,
					busy = false,
					awakening = true,
					padsBought = 1,
					sinceLastPurchase = 10,
				}
				for key, item in overrides or {} do
					value[key] = item
				end
				if value.sinceLastPurchase == false then
					value.sinceLastPurchase = nil -- false : aucun achat pendant la session
				end
				return value :: any
			end
			True(DailyRules.ShouldAutoOpen(input()), "1er achat fait, effet terminé")
			True(
				not DailyRules.ShouldAutoOpen(input({ padsBought = 0, sinceLastPurchase = false })),
				"avant le 1er achat"
			)
			True(not DailyRules.ShouldAutoOpen(input({ arrivalDone = false })), "cinématique d'arrivée pas finie")
			True(not DailyRules.ShouldAutoOpen(input({ playing = true })), "cinématique en cours")
			True(not DailyRules.ShouldAutoOpen(input({ sinceLastPurchase = 1 })), "effet d'achat en cours")
			True(not DailyRules.ShouldAutoOpen(input({ busy = true })), "fenêtre ou menu ouvert")
			True(not DailyRules.ShouldAutoOpen(input({ shown = true })), "une seule fois par session")
			True(not DailyRules.ShouldAutoOpen(input({ ready = false })), "cadeau pas prêt")
			True(not DailyRules.ShouldAutoOpen(input({ loaded = false })), "profil pas chargé")
			-- Retour d'un joueur (boutons déjà achetés, ou construction libre) : dès la fin de la cinématique.
			True(DailyRules.ShouldAutoOpen(input({ padsBought = 3, sinceLastPurchase = false })), "retour")
			True(
				DailyRules.ShouldAutoOpen(input({ awakening = false, padsBought = 0, sinceLastPurchase = false })),
				"hors Réveil"
			)
			Equal(DailyRules.AutoOpenSettleSeconds, 4)
		end
	)

	test(
		"DailyRules.GiftsUntilBoost : prochain cadeau qui donne la Fête ou la Vitesse (au numéro du cadeau)",
		function()
			-- DEC-147 (v3) : 1re semaine : Fête aux cadeaux 1 et 2 (coffres éteints) ; le 6e n'en a plus (coffre du sommet
			-- + 2 chocolats) ; 2e semaine : 8, 9, 11, 13 ; plus de Vitesse.
			local offset, day = DailyRules.GiftsUntilBoost(0, "Party")
			Equal(offset, 0, "1er cadeau : Fête de 5 min")
			Equal(day, 1)
			offset, day = DailyRules.GiftsUntilBoost(1, "Party")
			Equal(offset, 0, "2e cadeau (coffres éteints : Fête de la réserve)")
			Equal(day, 2)
			offset, day = DailyRules.GiftsUntilBoost(2, "Party")
			Equal(offset, 5, "cadeaux 3 à 7 sans Fête, puis le 8e (jour 1 de la 2e semaine)")
			Equal(day, 1)
			offset, day = DailyRules.GiftsUntilBoost(6, "Party")
			Equal(offset, 1, "7e sans Fête, 8e (jour 1 de la 2e semaine) avec")
			Equal(day, 1)
			offset, day = DailyRules.GiftsUntilBoost(20, "Party")
			Equal(offset, 1, "semaine générée : jour 7 (boost ×3) puis jour 1 (Fête)")
			Equal(day, 1)
			Nil((DailyRules.GiftsUntilBoost(0, "Speed")), "DEC-146 : plus aucune Vitesse au calendrier")
			offset, day = DailyRules.GiftsUntilBoost(0 / 0, "Party")
			Equal(offset, 0, "série illisible : lue comme le 1er cadeau")
			Equal(day, 1)
			local none = table.clone(CONFIG) :: any
			none.Daily = { Days = { { day = 1, moneyMinutes = 1 } } }
			Nil((DailyRules.GiftsUntilBoost(1, "Party", none)))
		end
	)

	test("PadRules (réarmement) : sortir de la zone et relâcher la touche entre deux achats", function()
		local arming = PadRules.NewArming()
		True(not arming.walk, "apparu sur un bouton : il faut d'abord en sortir")
		True(arming.key)
		PadRules.UpdateArming(arming, true, false)
		True(not arming.walk, "toujours sur la plaque")
		PadRules.UpdateArming(arming, false, false)
		True(arming.walk, "sorti de la zone")
		-- Achat en marchant ; le bouton suivant apparaît au MÊME endroit : rien ne se réarme sans sortir.
		PadRules.Disarm(arming)
		True(not arming.walk and not arming.key)
		for _ = 1, 50 do
			PadRules.UpdateArming(arming, true, true)
		end
		True(not arming.walk, "nouveau bouton sous les pieds : pas d'achat en chaîne")
		True(not arming.key, "touche gardée enfoncée : pas d'achat répété")
		PadRules.UpdateArming(arming, true, false)
		True(arming.key, "touche relâchée")
		True(not arming.walk, "relâcher la touche ne réarme pas la marche")
		PadRules.UpdateArming(arming, false, true)
		True(arming.walk, "une sortie d'un passage suffit")
	end)

	-- ===== Mode guichet de la simulation =====

	test("VisitorRules (guichet) : file au comptoir, arrivées en pause à 12 avant la 1re embauche", function()
		local state = VisitorRules.NewState(50, 0)
		local env = stationEnv(counterEnv())
		run(state, env, 120)
		Equal(#state.ticketQueue, 12, "file pleine")
		True(VisitorRules.ArrivalsPaused(state, env))
		local front = state.ticketQueue[1]
		local expected = VisitorRules.TicketPrice(env, front.needsRental)
		local report = VisitorRules.NewReport()
		Equal(VisitorRules.ServeTicket(state, env, report), expected, "le client paie le prix du serveur")
		Equal(#state.ticketQueue, 11)
		Equal(report.passes, 1)
		Equal(report.staffCents, 0, "encaissé à la main : rien pour les employés (pas de « Coin »)")
		Nil(VisitorRules.ServeTicket(state, stationEnv(nil), VisitorRules.NewReport()), "sans guichet : rien")
	end)

	test(
		"VisitorRules (guichet) : patience finie -> départ sans payer ; employés -> encaissement ; Fête ×2",
		function()
			local state = VisitorRules.NewState(50, 0)
			local leaving = run(state, stationEnv(counterEnv({ patienceSeconds = 20, pauseAt = nil })), 180)
			True(leaving.counterLeft > 0, "des clients repartent (Trop d'attente !)")
			Equal(leaving.earned, 0, "personne n'encaisse : 0 €")
			Equal(leaving.staffCents, 0)
			local staffed = VisitorRules.NewState(50, 0)
			local served = run(staffed, stationEnv(counterEnv({ staffPerMinute = 30, arrivalsPerMinute = 6 })), 300)
			True(served.servedStaff > 0 and served.earned > 0, "Léa encaisse")
			True(
				served.staffCents > 0 and served.staffCents <= served.earned,
				"argent des employés compris dans earned"
			)
			local env = stationEnv(counterEnv({ spendMultiplier = 2 }))
			Equal(VisitorRules.TicketPrice(env, false), 2 * VisitorRules.TicketPrice(stationEnv(counterEnv()), false))
		end
	)

	-- ===== Branchement de l'interface (Config/InputActions) =====

	test(
		"InputActions : Interact (Carré / E) prioritaire sur Heritage et Explore, ToggleRewards (croix droite / R)",
		function()
			local specs: { [string]: InputActions.ContextSpec } = {}
			local owner: { [string]: InputActions.ContextSpec } = {}
			for _, spec in InputActions.Contexts do
				specs[spec.name] = spec
				for _, action in spec.actions do
					owner[action.name] = spec
				end
			end
			local interact, heritage, explore, build = specs.Interact, specs.Heritage, specs.Explore, specs.Build
			assert(interact and heritage and explore and build, "contextes Interact, Heritage, Explore, Build")
			True(interact.sink and not interact.enabledAtStart and not interact.studioOnly)
			True(interact.priority > heritage.priority and interact.priority > explore.priority, "au-dessus du vestige")
			True(interact.priority < build.priority, "la construction garde Carré (démolir) et E (pivoter)")
			local function keys(name: string): { [string]: boolean }
				local result: { [string]: boolean } = {}
				local spec = owner[name]
				if spec == nil then
					return result
				end
				for _, action in spec.actions do
					if action.name == name then
						for _, binding in action.bindings do
							result[`{binding.device}:{binding.key}`] = true
						end
					end
				end
				return result
			end
			local press, rewards = keys("Interact"), keys("ToggleRewards")
			True(press["Gamepad:ButtonX"] and press["KeyboardMouse:E"], "Carré / E")
			True(rewards["Gamepad:DPadRight"] and rewards["KeyboardMouse:R"], "croix droite / R")
			Equal(owner.ToggleRewards and owner.ToggleRewards.name, "Explore")
			-- Mêmes touches que HeritageAction : le Sink d'Interact les retient pendant une invite de la refonte.
			local heritageKeys = keys("HeritageAction")
			for id in press do
				True(heritageKeys[id], `{id} aussi lié au vestige`)
			end
			-- Croix droite / R : libres en exploration, gardés en construction par un contexte prioritaire avec Sink.
			True(build.sink and build.priority > explore.priority)
		end
	)
end
