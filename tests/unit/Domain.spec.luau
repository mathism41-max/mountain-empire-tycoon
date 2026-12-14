--!strict
-- Domain.spec : tests du domaine agrandi de l'alpha, lot 2 (DomainRules : plafonds, déblocages, lignes, attractivité, forfait, plafond de visiteurs ; LiftRules et SlopeRules avec télésiège ; garde de publication de StationCodec ; ligne du télésiège dans VisitorRules). Propriétaire : lead-luau-developer.
-- Spec docs/design/PHASE4_ALPHA_SPEC.md §3 A1 ; valeurs : Config/EconomyAlpha et Config/Limits.Alpha (les attentes
-- sont écrites à partir de la Config : un recalage des valeurs ne casse pas ces tests). Chaque règle reçoit `alpha`
-- explicite (true / false) : les tests ne dépendent pas de Config/Features.AlphaDomain.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AlphaTypes = require(ReplicatedStorage.Shared.Types.Alpha)
local DomainRules = require(ReplicatedStorage.Shared.Utilities.DomainRules)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local EconomyAlpha = require(ReplicatedStorage.Shared.Config.EconomyAlpha)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local LiftRules = require(ReplicatedStorage.Shared.Utilities.LiftRules)
local MultPrices = require(ReplicatedStorage.Shared.Utilities.MultPrices)
local SlopeRules = require(ReplicatedStorage.Shared.Utilities.SlopeRules)
local StationCodec = require(ReplicatedStorage.Shared.Utilities.StationCodec)
local TestKit = require(script.Parent.TestKit)
local ValleyTemplate = require(ReplicatedStorage.Shared.Config.ValleyTemplate)
local VisitorCodec = require(ReplicatedStorage.Shared.Utilities.VisitorCodec)
local VisitorRules = require(ReplicatedStorage.Shared.Utilities.VisitorRules)
local VisitorTypes = require(ReplicatedStorage.Shared.Types.Visitor)
local World = require(ReplicatedStorage.Shared.Config.World)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

type DomainState = AlphaTypes.DomainState
type DomainSlope = AlphaTypes.DomainSlope
type DomainLift = AlphaTypes.DomainLift
type SimState = VisitorTypes.SimState
type StationEnv = VisitorTypes.StationEnv

local A = EconomyAlpha.Attract
local ST = VisitorTypes.Stages
local S = World.StudsPerMeter
local scaled = ValleyTemplate.Scaled(S)

-- Point (mètres, plan local du gabarit) -> studs.
local function v(x: number, z: number): Vector2
	return Vector2.new(x * S, z * S)
end

local function never(_: string): boolean
	return false
end

local function always(_: string): boolean
	return true
end

-- ===== Domaine de référence (repère local du gabarit, 2 couloirs Lift) =====
-- Téléski (couloir 1, x = 45 m) et télésiège (couloir 2, x = -125 m) ; pistes reliées à 2 m des gares
-- (Economy.Slope.StationReach = 30 m).

local TBAR: DomainLift = { id = 2, kind = "TBar", bottom = v(45, 15), top = v(45, 300), level = 1, lengthMeters = 290 }
local CHAIR: DomainLift =
	{ id = 4, kind = "Chair", bottom = v(-125, 15), top = v(-125, 380), level = 1, lengthMeters = 370 }
local SLOPE_A: DomainSlope =
	{ id = 1, points = { v(43, 300), v(10, 150), v(43, 15) }, lengthMeters = 150, difficulty = "Blue" }
local SLOPE_B: DomainSlope =
	{ id = 3, points = { v(-123, 380), v(-90, 200), v(-123, 15) }, lengthMeters = 150, difficulty = "Red" }
local SLOPE_C: DomainSlope =
	{ id = 5, points = { v(-127, 380), v(-140, 200), v(-127, 15) }, lengthMeters = 120, difficulty = "Blue" }
local SLOPE_LOOSE: DomainSlope = { id = 6, points = { v(0, 200), v(0, 100) }, lengthMeters = 100, difficulty = "Green" }

local function domain(slopes: { DomainSlope }, lifts: { DomainLift }): DomainState
	return { slopes = slopes, lifts = lifts }
end

local function withLength(slope: DomainSlope, lengthMeters: number): DomainSlope
	local copy = table.clone(slope)
	copy.lengthMeters = lengthMeters
	return copy
end

-- ===== Contextes de pose (relief réel du gabarit, zones mises à l'échelle) =====

local function zonesOf(kind: string): { any }
	local list = {}
	for _, zone in scaled.zones do
		if zone.kind == kind then
			table.insert(list, { center = zone.center, half = zone.size / 2, yaw = 0 })
		end
	end
	return list
end

local function liftContext(overrides: { [string]: any }?): LiftRules.LiftContext
	local ctx: { [string]: any } = {
		zones = zonesOf("Lift"),
		liftCount = 0,
		slopes = {},
		heightAt = ValleyTemplate.HeightFn(S),
		balance = nil,
		allowSwap = true,
		checkReach = false,
	}
	if overrides then
		for key, value in overrides do
			ctx[key] = value
		end
	end
	return ctx :: any
end

local function slopeContext(overrides: { [string]: any }?): SlopeRules.SlopeContext
	local ctx: { [string]: any } = {
		zones = zonesOf("Slope"),
		slopeCount = 0,
		lifts = {},
		heightAt = ValleyTemplate.HeightFn(S),
		balance = nil,
		checkReach = false,
	}
	if overrides then
		for key, value in overrides do
			ctx[key] = value
		end
	end
	return ctx :: any
end

-- ===== Simulation =====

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

local function chairEnv(snow: { number }?): VisitorTypes.ChairEnv
	return { lengthMeters = 370, slopeLengthMeters = 330, snow = snow or {} }
end

local function visitor(id: number, stage: number, timer: number, lapsLeft: number?): VisitorTypes.VisitorRecord
	local value: { [string]: any } = {
		id = id,
		stage = stage,
		timer = timer,
		duration = timer,
		needsRental = false,
		lapsLeft = lapsLeft or 1,
		wait = 0,
		satExtra = 0,
		noCafe = false,
	}
	return value :: any
end

local function run(state: SimState, stationEnv: StationEnv, steps: number): VisitorTypes.StepReport
	local report = VisitorRules.NewReport()
	for _ = 1, steps do
		VisitorRules.Step(state, stationEnv, report)
	end
	return report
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
	-- ===== Plafonds et déblocages =====

	test("plafonds : alpha 3 pistes / 2 remontées (1 téléski + 1 télésiège), prototype inchangé", function()
		Equal(DomainRules.MaxSlopes(true), Limits.Alpha.MaxSlopes)
		Equal(DomainRules.MaxSlopes(true), 3)
		Equal(DomainRules.MaxLifts(true), 2)
		Equal(DomainRules.MaxOfKind("TBar", true), 1)
		Equal(DomainRules.MaxOfKind("Chair", true), 1)
		Equal(DomainRules.MaxSlopes(false), Limits.MaxSlopes)
		Equal(DomainRules.MaxLifts(false), Limits.MaxLifts)
		Equal(DomainRules.MaxOfKind("Chair", false), 0, "pas de télésiège hors alpha")
		Equal(DomainRules.MaxOfKind("Gondola", true), 0)
		-- Reconstruction : toujours le plus grand des deux modes (interrupteur remis à false : rien n'est détruit).
		Equal(DomainRules.RebuildMaxSlopes, math.max(Limits.MaxSlopes, 3))
		Equal(DomainRules.RebuildMaxLifts, math.max(Limits.MaxLifts, 2))
		Equal(DomainRules.RebuildMaxOfKind("Chair"), 1)
	end)

	test("remontée : ordre des refus Invalid, Locked (AlphaOff), Cap (total, genre), Locked (SecondSlope)", function()
		local function refusal(kind: unknown, slopes: number, tbars: number, chairs: number, alpha: boolean)
			local err, need = DomainRules.LiftRefusal(kind, slopes, tbars, chairs, alpha)
			return `{err}/{need}`
		end
		Equal(refusal("Gondola", 3, 0, 0, true), "Invalid/nil")
		Equal(refusal(5, 3, 0, 0, true), "Invalid/nil")
		Equal(refusal("Chair", 3, 1, 0, false), "Locked/AlphaOff")
		Equal(refusal("Chair", 1, 1, 0, true), "Locked/SecondSlope", "1 piste : télésiège verrouillé")
		Equal(refusal("Chair", 2, 1, 0, true), "nil/nil", "2 pistes : télésiège permis")
		Equal(refusal("Chair", 0, 0, 0, true), "Locked/SecondSlope")
		Equal(refusal("Chair", 3, 1, 1, true), "Cap/nil", "plafond total avant le déblocage")
		Equal(refusal("Chair", 1, 0, 1, true), "Cap/nil", "1 télésiège au plus")
		Equal(refusal("TBar", 0, 0, 0, true), "nil/nil")
		Equal(refusal("TBar", 2, 1, 0, true), "Cap/nil", "1 téléski au plus")
		Equal(refusal("TBar", 2, 0, 1, true), "nil/nil", "téléski après le télésiège")
		Equal(refusal("TBar", 1, 1, 0, false), if Limits.MaxLifts <= 1 then "Cap/nil" else "nil/nil")
	end)

	test("piste : ordre des refus Cap, Locked (Welcome100Skiers), Locked (Chairlift)", function()
		local function refusal(slopes: number, chairs: number, done: (string) -> boolean, alpha: boolean)
			local err, need = DomainRules.SlopeRefusal(slopes, chairs, done, alpha)
			return `{err}/{need}`
		end
		Equal(DomainRules.SecondSlopeObjective, "Welcome100Skiers")
		Equal(refusal(0, 0, never, true), "nil/nil", "1re piste libre")
		Equal(refusal(1, 0, never, true), "Locked/Welcome100Skiers")
		Equal(refusal(1, 0, always, true), "nil/nil")
		Equal(refusal(2, 0, always, true), "Locked/Chairlift", "3e piste : télésiège construit")
		Equal(refusal(2, 1, always, true), "nil/nil")
		Equal(refusal(3, 1, always, true), "Cap/nil")
		Equal(refusal(0, 0, never, false), "nil/nil")
		Equal(refusal(1, 0, always, false), if Limits.MaxSlopes <= 1 then "Cap/nil" else "nil/nil")
	end)

	test("remontée : liaison exigée seulement pour la 1re ; caractéristiques par genre ; comptage", function()
		True(DomainRules.LiftNeedsLink(0))
		Equal(DomainRules.LiftNeedsLink(1), false, "le télésiège peut précéder sa piste")
		local chair = DomainRules.LiftSpec("Chair")
		assert(chair, "spec du télésiège")
		Equal(chair.cost, EconomyAlpha.Chair.Cost)
		Equal(chair.cost, 120_000)
		Equal(chair.minLength, EconomyAlpha.Chair.MinLength)
		Equal(chair.maxLength, EconomyAlpha.Chair.MaxLength)
		local tbar = DomainRules.LiftSpec("TBar")
		assert(tbar, "spec du téléski")
		Equal(tbar.cost, Economy.Lift.Cost)
		Equal(tbar.maxLength, Economy.Lift.MaxLength)
		Nil(DomainRules.LiftSpec("Gondola"))
		Nil(DomainRules.LiftSpec(nil))
		local tbars, chairs = DomainRules.CountKinds({ TBAR, CHAIR, { kind = "Gondola" } })
		Equal(tbars, 1)
		Equal(chairs, 1)
	end)

	-- ===== Lignes, attractivité, forfait =====

	test(
		"lignes : téléski et télésiège sur deux pistes distinctes ; piste partagée ; sans piste reliée",
		function()
			local lines = DomainRules.Lines(domain({ SLOPE_A, SLOPE_B }, { TBAR, CHAIR }))
			assert(lines.tbar and lines.chair, "deux lignes")
			Equal(lines.tbar.slope.id, SLOPE_A.id)
			Equal(lines.chair.slope.id, SLOPE_B.id)
			-- Plus longue piste reliée au télésiège.
			local longer = DomainRules.Lines(domain({ SLOPE_C, SLOPE_B, SLOPE_A }, { CHAIR, TBAR }))
			assert(longer.chair, "ligne du télésiège")
			Equal(longer.chair.slope.id, SLOPE_B.id)
			-- Télésiège sur les gares du téléski, une seule piste : les deux lignes la partagent.
			local twin: DomainLift = table.clone(CHAIR)
			twin.bottom, twin.top = TBAR.bottom, TBAR.top
			local shared = DomainRules.Lines(domain({ SLOPE_A }, { TBAR, twin }))
			assert(shared.tbar and shared.chair, "piste partagée")
			Equal(shared.chair.slope, shared.tbar.slope)
			-- Télésiège sans piste reliée : pas de ligne, pas en service.
			local alone = DomainRules.Lines(domain({ SLOPE_A }, { TBAR, CHAIR }))
			Nil(alone.chair)
			Equal(DomainRules.ChairOpen(domain({ SLOPE_A }, { TBAR, CHAIR })), false)
			Equal(DomainRules.OperatingLifts(domain({ SLOPE_A }, { TBAR, CHAIR })), 1)
			Equal(DomainRules.OperatingLifts(domain({ SLOPE_A, SLOPE_B }, { TBAR, CHAIR })), 2)
			-- Téléski de niveau le plus haut.
			local upgraded: DomainLift = table.clone(TBAR)
			upgraded.id, upgraded.level = 9, 2
			local best = DomainRules.Lines(domain({ SLOPE_A }, { TBAR, upgraded }))
			assert(best.tbar, "ligne du téléski")
			Equal(best.tbar.lift.id, 9)
		end
	)

	test(
		"attractivité : bonus de longueur (+0,03 par tranche entière de 50 m au-delà de 150 m, au plus +0,15)",
		function()
			Equal(DomainRules.LengthBonus(150), 0)
			Equal(DomainRules.LengthBonus(199.9), 0)
			Near(DomainRules.LengthBonus(200), A.LengthPer50m, 1e-9)
			Near(DomainRules.LengthBonus(300), 3 * A.LengthPer50m, 1e-9)
			Near(DomainRules.LengthBonus(5000), A.LengthMaxPerSlope, 1e-9)
			Equal(DomainRules.LengthBonus(0 / 0), 0, "NaN")
			Equal(A.LengthPer50m, 0.03)
			Equal(A.LengthMaxPerSlope, 0.15)
		end
	)

	test("attractivité : 2e piste (+0,30 autre couleur / +0,10), 3e (+0,15), télésiège (+0,50)", function()
		Equal(A.SecondSlopeOtherColor, 0.30)
		Equal(A.SecondSlopeSameColor, 0.10)
		Equal(A.ThirdSlope, 0.15)
		Equal(A.Chairlift, 0.50)
		-- Pistes de 150 m et moins : aucun bonus de longueur.
		Equal(DomainRules.Attractiveness(domain({ SLOPE_A }, { TBAR }), true), 1)
		Near(DomainRules.Attractiveness(domain({ SLOPE_A, SLOPE_B }, { TBAR, CHAIR }), true), 1.80, 1e-9)
		Near(DomainRules.Attractiveness(domain({ SLOPE_A, SLOPE_C }, { TBAR, CHAIR }), true), 1.60, 1e-9)
		Near(DomainRules.Attractiveness(domain({ SLOPE_A, SLOPE_B, SLOPE_C }, { TBAR, CHAIR }), true), 1.95, 1e-9)
		-- Une piste non reliée ne compte pas ; un télésiège sans piste reliée non plus.
		Equal(DomainRules.Attractiveness(domain({ SLOPE_A, SLOPE_LOOSE }, { TBAR }), true), 1)
		Equal(DomainRules.Attractiveness(domain({ SLOPE_A }, { TBAR, CHAIR }), true), 1)
		-- Longueur : 290 m -> +0,06 ; 380 m -> +0,12.
		local long = domain({ withLength(SLOPE_A, 290), withLength(SLOPE_B, 380) }, { TBAR, CHAIR })
		Near(DomainRules.Attractiveness(long, true), 1.80 + 0.06 + 0.12, 1e-9)
		-- Hors alpha : 1, quel que soit le domaine.
		Equal(DomainRules.Attractiveness(long, false), 1)
	end)

	test("forfait domaine 5 € / 8 € et plafond de visiteurs 80 (alpha) ; prototype inchangé", function()
		Equal(DomainRules.PassPrice(1, true), EconomyAlpha.LiftPass.OneLift)
		Equal(DomainRules.PassPrice(0, true), EconomyAlpha.LiftPass.OneLift)
		Equal(DomainRules.PassPrice(2, true), EconomyAlpha.LiftPass.TwoLifts)
		Equal(EconomyAlpha.LiftPass.TwoLifts, 800)
		Equal(DomainRules.PassPrice(2, false), Economy.Prices.LiftPass)
		Equal(DomainRules.MaxSimulated(true), EconomyAlpha.Visitors.MaxSimulated)
		Equal(DomainRules.MaxSimulated(true), 80)
		Equal(DomainRules.MaxSimulated(false), Economy.Visitors.MaxSimulated)
	end)

	test("objectifs (accroche 11 à 13) : SlopeCount, SlopeColors, ChairOpen ; autre condition fausse", function()
		local full = domain({ SLOPE_A, SLOPE_B, SLOPE_LOOSE }, { TBAR, CHAIR })
		local function spec(condition: string, threshold: number?): any
			return { id = "Test", text = "", reward = 0, condition = condition, threshold = threshold }
		end
		True(DomainRules.ObjectiveMet(spec("SlopeCount", 2), full))
		Equal(DomainRules.ObjectiveMet(spec("SlopeCount", 3), full), false, "piste non reliée non comptée")
		True(DomainRules.ObjectiveMet(spec("SlopeColors", 2), full))
		Equal(DomainRules.ObjectiveMet(spec("SlopeColors", 3), full), false)
		True(DomainRules.ObjectiveMet(spec("ChairOpen"), full))
		Equal(DomainRules.ObjectiveMet(spec("ChairOpen"), domain({ SLOPE_A }, { TBAR, CHAIR })), false)
		Equal(DomainRules.ObjectiveMet(spec("Skiers", 0), full), false)
		True(DomainRules.ObjectiveConditions.ChairOpen)
		Nil(DomainRules.ObjectiveConditions.Skiers)
	end)

	-- ===== Pose (LiftRules, SlopeRules) =====

	test(
		"télésiège : 2e couloir, 150 à 400 m, 1 200 € ; le même tracé est trop long pour un téléski",
		function()
			-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
			MultPrices.WithEnabled(false, function()
				local bottom, top = v(-125, 15), v(-125, 380)
				local ok, refusal, metrics, cost =
					LiftRules.Evaluate(liftContext({ kind = "Chair", liftCount = 1, maxLifts = 2 }), bottom, top, true)
				True(ok, `refus : {refusal}`)
				local m = metrics :: LiftRules.LiftMetrics
				Equal(m.kind, "Chair")
				True(
					m.lengthMeters > Economy.Lift.MaxLength and m.lengthMeters <= EconomyAlpha.Chair.MaxLength,
					"longueur"
				)
				Equal(cost, EconomyAlpha.Chair.Cost)
				local _, tbarRefusal = LiftRules.Evaluate(liftContext({ maxLifts = 2 }), bottom, top, true)
				Equal(tbarRefusal, "TooLong")
				local _, shortRefusal =
					LiftRules.Evaluate(liftContext({ kind = "Chair" }), v(-125, 15), v(-125, 130), true)
				Equal(shortRefusal, "TooShort")
				local _, unknown = LiftRules.Evaluate(liftContext({ kind = "Gondola" }), bottom, top, true)
				Equal(unknown, "Invalid")
			end)
		end
	)

	test("télésiège : refus de déblocage et plafond (pose seulement), séparation de 8 m (Overlap)", function()
		local bottom, top = v(-125, 15), v(-125, 380)
		local _, locked =
			LiftRules.Evaluate(liftContext({ kind = "Chair", unlockRefusal = "Locked" }), bottom, top, true)
		Equal(locked, "Locked")
		local previewOk =
			LiftRules.Evaluate(liftContext({ kind = "Chair", unlockRefusal = "Locked" }), bottom, top, false)
		True(previewOk, "aperçu : pas de refus de déblocage")
		local _, cap =
			LiftRules.Evaluate(liftContext({ kind = "Chair", liftCount = 2, maxLifts = 2 }), bottom, top, true)
		Equal(cap, "Cap")
		-- Séparation : une autre remontée à 5 m -> Overlap (aperçu compris) ; à 20 m -> acceptée.
		local near = { { bottom = v(-120, 15), top = v(-120, 380) } }
		local _, overlap = LiftRules.Evaluate(liftContext({ kind = "Chair", others = near }), bottom, top, false)
		Equal(overlap, "Overlap")
		local far = { { bottom = v(-145, 15), top = v(-145, 380) } }
		local farOk, farRefusal = LiftRules.Evaluate(liftContext({ kind = "Chair", others = far }), bottom, top, true)
		True(farOk, `refus : {farRefusal}`)
		Equal(LiftRules.MinSeparation, World.MetersToStuds(8))
		Near(LiftRules.SegmentDistance(v(0, 0), v(0, 10), v(3, 0), v(3, 10)), 3 * S, 1e-6)
		Equal(LiftRules.SegmentDistance(v(0, 0), v(10, 10), v(0, 10), v(10, 0)), 0, "segments croisés")
		True(LiftRules.TooClose(v(0, 0), v(0, 10), { { bottom = v(5, 0), top = v(5, 10) } }))
		Equal(LiftRules.TooClose(v(0, 0), v(0, 10), nil), false)
	end)

	test("piste : refus de déblocage (Locked) avant le plafond ; plafond alpha passé en contexte", function()
		local guide = World.GuideSlope
		local _, locked = SlopeRules.Evaluate(slopeContext({ slopeCount = 1, unlockRefusal = "Locked" }), guide, true)
		Equal(locked, "Locked")
		local okAlpha, refusalAlpha = SlopeRules.Evaluate(slopeContext({ slopeCount = 1, maxSlopes = 3 }), guide, true)
		True(okAlpha, `refus : {refusalAlpha}`)
		local _, cap = SlopeRules.Evaluate(slopeContext({ slopeCount = 3, maxSlopes = 3 }), guide, true)
		Equal(cap, "Cap")
		if Limits.MaxSlopes <= 1 then
			local _, prototype = SlopeRules.Evaluate(slopeContext({ slopeCount = 1 }), guide, true)
			Equal(prototype, "Cap", "sans maxSlopes : plafond du prototype")
		end
	end)

	test(
		"prix : télésiège 1 200 €, borne de remboursement = prix + ses pastilles (DEC-054, plafond calculé)",
		function()
			Equal(EconomyRules.FullPrice("Chair", 1), EconomyAlpha.Chair.Cost)
			local computed = EconomyRules.PaidCeiling("Chair", 1) :: number
			True(computed >= EconomyAlpha.Chair.Cost, "plafond calculé >= prix de pose")
			Equal(
				EconomyRules.MaxPaid("Chair", 1),
				math.max(
					(Economy.RefundCeilings :: any).Chair or 0,
					EconomyAlpha.Chair.Cost,
					computed,
					EconomyRules.MultPaidCeiling("Chair", 1) or 0 -- QA A1 (DEC-172) : toujours compté
				)
			)
		end
	)

	-- ===== Garde de publication (StationCodec) =====

	test(
		"sauvegarde : entrées de genre inconnu gardées telles quelles, identifiants réservés, réécrites",
		function()
			local hotel = { 6, "Hotel", 20, 40, 0, 1, 90_000, 0, 0, 0, 0, 0 }
			local gondola = { 7, "Gondola", 10, -220, 5, 20, 1, 250_000, 3 }
			local raw = {
				n = 3,
				b = { { 1, "Rental", 0, 0, 0, 1, 4_500, 0 }, hotel },
				s = {},
				l = { { 2, "Chair", -250, 30, -250, 760, 1, 120_000 }, gondola },
			}
			local decoded, dropped = StationCodec.Decode(raw)
			Equal(dropped, 0)
			Equal(#decoded.buildings, 1)
			Equal(#decoded.lifts, 1)
			Equal(decoded.lifts[1].kind, "Chair", "télésiège connu")
			local foreign = decoded.foreign
			assert(foreign, "entrées étrangères gardées")
			Equal(#foreign.buildings, 1)
			Equal(#foreign.lifts, 1)
			Equal(decoded.nextId, 8, "identifiants étrangers réservés")
			local encoded, encodeDropped = StationCodec.Encode(decoded)
			Equal(encodeDropped, 0)
			Equal(#encoded.b, 2)
			Equal(#encoded.l, 2)
			local outHotel, outGondola = encoded.b[2] :: { any }, encoded.l[2] :: { any }
			Equal(#outHotel, #hotel)
			Equal(#outGondola, #gondola)
			for index, value in hotel do
				Equal(outHotel[index], value, `hôtel [{index}]`)
			end
			for index, value in gondola do
				Equal(outGondola[index], value, `télécabine [{index}]`)
			end
			local again, againDropped = StationCodec.Decode(encoded)
			Equal(againDropped, 0)
			assert(again.foreign, "toujours gardées")
			Equal(#again.foreign.lifts, 1)
			-- Station sans entrée étrangère : champ absent.
			Nil(StationCodec.Decode({ n = 1, b = {}, s = {}, l = {} }).foreign)
		end
	)

	test("sauvegarde : entrée étrangère mal formée écartée, plafonds du format respectés", function()
		local function droppedOf(entry: { any }): number
			local _, dropped = StationCodec.Decode({ n = 1, b = { entry }, s = {}, l = {} })
			return dropped
		end
		Equal(droppedOf({ 8, "Spa", 0, 0, 0, 1, 100, 0 }), 0, "bien formée")
		Equal(droppedOf({ 8, "Hôtel !", 0, 0, 0, 1, 100, 0 }), 1, "nom de genre invalide")
		Equal(droppedOf({ 8, "Spa", 0.5, 0, 0, 1, 100, 0 }), 1, "élément non entier")
		Equal(droppedOf({ 8, "Spa", 0, 0, 0, 1, 100 }), 1, "trop court")
		Equal(droppedOf({ 8, string.rep("S", 25), 0, 0, 0, 1, 100, 0 }), 1, "genre trop long")
		Equal(droppedOf({ 8, "Spa", 0, 0, 0, 1, Limits.MaxCents + 1, 0 }), 1, "hors bornes")
		local _, duplicate = StationCodec.Decode({
			n = 1,
			b = { { 1, "Rental", 0, 0, 0, 1, 4_500, 0 }, { 1, "Spa", 0, 0, 0, 1, 100, 0 } },
			s = {},
			l = {},
		})
		Equal(duplicate, 1, "identifiant déjà pris")
		local lifts = {}
		for id = 1, Limits.SchemaMaxLifts + 1 do
			table.insert(lifts, { id, "Gondola", 0, 0, 2, 2, 1, 0 })
		end
		local capped, cappedDropped = StationCodec.Decode({ n = 1, b = {}, s = {}, l = lifts })
		Equal(cappedDropped, 1, "SchemaMaxLifts")
		assert(capped.foreign, "gardées")
		Equal(#capped.foreign.lifts, Limits.SchemaMaxLifts)
	end)

	-- ===== Simulation : télésiège, attractivité, forfait, plafond =====

	test("simulation : plafond de visiteurs (40 prototype, env.maxSimulated en alpha)", function()
		local state = VisitorRules.NewState(0, 0)
		state.arrivalAcc = 200
		run(state, env(), 1)
		Equal(#state.visitors, Economy.Visitors.MaxSimulated)
		local alpha = VisitorRules.NewState(0, 0)
		alpha.arrivalAcc = 200
		run(alpha, env({ maxSimulated = DomainRules.MaxSimulated(true) }), 1)
		Equal(#alpha.visitors, EconomyAlpha.Visitors.MaxSimulated)
	end)

	test("simulation : l'attractivité multiplie les arrivées ; 0 = aucune arrivée", function()
		local perMinute = VisitorRules.ArrivalsPerMinute(0)
		local base = run(VisitorRules.NewState(0, 0), env(), 60)
		local boosted = run(VisitorRules.NewState(0, 0), env({ attract = 1.8 }), 60)
		True(math.abs(base.arrivals - perMinute) <= 1, `arrivées {base.arrivals}`)
		True(math.abs(boosted.arrivals - perMinute * 1.8) <= 1, `arrivées x1,8 : {boosted.arrivals}`)
		Equal(run(VisitorRules.NewState(0, 0), env({ attract = 0 }), 60).arrivals, 0)
	end)

	test("simulation : forfait domaine encaissé (env.passPrice), prix du prototype sans lui", function()
		for _, case in
			{ { price = 800, expected = 800 }, { price = nil :: number?, expected = Economy.Prices.LiftPass } }
		do
			local state = VisitorRules.NewState(0, 0)
			local walker = visitor(1, ST.WalkIn, 1)
			table.insert(state.visitors, walker)
			local report = run(state, env({ attract = 0, passPrice = case.price }), 1)
			Equal(report.passes, 1)
			Equal(report.earned, case.expected)
		end
	end)

	test("simulation : télésiège, Capacity skieurs par siège toutes les IntervalSeconds s", function()
		local capacity, interval = EconomyAlpha.Chair.Capacity, EconomyAlpha.Chair.IntervalSeconds
		Equal(capacity, 4)
		local state = VisitorRules.NewState(0, 0)
		for id = 1, 10 do
			local queued = visitor(id, ST.ChairQueue, 0)
			table.insert(state.visitors, queued)
			table.insert(state.chairQueue, queued)
		end
		local stationEnv = env({ attract = 0, chair = chairEnv() })
		run(state, stationEnv, 1)
		Equal(countStage(state, ST.Chair), capacity, "1er siège")
		Equal(#state.chairQueue, 10 - capacity)
		run(state, stationEnv, interval - 1)
		Equal(countStage(state, ST.Chair), capacity, "pas de siège avant l'intervalle")
		run(state, stationEnv, 1)
		Equal(countStage(state, ST.Chair), 2 * capacity, "2e siège")
		Equal(VisitorRules.ChairRideSeconds(370), math.ceil(370 / EconomyAlpha.Chair.SpeedMps))
	end)

	test("simulation : choix de ligne (attente la plus courte, égalité au télésiège)", function()
		local state = VisitorRules.NewState(0, 0)
		local both = env({ chair = chairEnv() })
		Equal(VisitorRules.ChooseLine(state, both), "Chair", "égalité")
		for id = 1, 4 do
			table.insert(state.chairQueue, visitor(id, ST.ChairQueue, 0))
		end
		Equal(VisitorRules.ChairWait(state), EconomyAlpha.Chair.IntervalSeconds)
		Equal(VisitorRules.ChooseLine(state, both), "TBar")
		Equal(VisitorRules.ChooseLine(state, env({ liftLevel = 0, chair = chairEnv() })), "Chair")
		Equal(VisitorRules.ChooseLine(state, env()), "TBar")
		Nil(VisitorRules.ChooseLine(state, env({ liftLevel = 0 })))
		True(VisitorRules.CanRun(env({ liftLevel = 0, chair = chairEnv() })), "télésiège seul")
	end)

	test("simulation : la descente du télésiège use SA piste et compte dans chairDescents", function()
		local state = VisitorRules.NewState(0, 0)
		local skier = visitor(1, ST.ChairDescent, 1, 1)
		table.insert(state.visitors, skier)
		local chairSnow, tbarSnow = { 100, 100 }, { 100, 100 }
		local report = run(state, env({ attract = 0, snow = tbarSnow, chair = chairEnv(chairSnow) }), 1)
		Equal(report.descents, 1)
		Equal(report.chairDescents, 1)
		True(chairSnow[1] < 100, "piste du télésiège usée")
		Equal(tbarSnow[1], 100, "piste du téléski intacte")
		Equal(skier.runs, 1)
		Equal(skier.skiedMeters, 330)
		Equal(VisitorRules.SkiedLength(skier, env({ chair = chairEnv() })), 330)
		Equal(VisitorRules.SkiedLength(skier, env()), 300, "prototype : piste du téléski")
	end)

	test("simulation : télésiège retiré -> ses skieurs passent au téléski (file, montée, descente)", function()
		local state = VisitorRules.NewState(0, 0)
		local queued = visitor(1, ST.ChairQueue, 0, 2)
		local riding = visitor(2, ST.Chair, 30, 2)
		local skiing = visitor(3, ST.ChairDescent, 30, 2)
		for _, item in { queued, riding, skiing } do
			table.insert(state.visitors, item)
		end
		table.insert(state.chairQueue, queued)
		run(state, env({ attract = 0 }), 1)
		Equal(#state.chairQueue, 0)
		True(queued.stage == ST.LiftQueue or queued.stage == ST.Lift, `file : étape {queued.stage}`)
		True(riding.stage == ST.LiftQueue or riding.stage == ST.Lift, `montée : étape {riding.stage}`)
		Equal(skiing.stage, ST.Descent, "descente gardée sur la piste du téléski")
		Equal(#state.visitors, 3, "personne ne repart")
	end)

	test("instantané : étapes du télésiège (12 à 14) codées et relues", function()
		Equal(ST.ChairQueue, 12)
		Equal(ST.ChairDescent, 14)
		local snapshot: VisitorTypes.Snapshot = {
			valley = 1,
			open = true,
			timeScale = 1,
			tick = 1,
			passes = 0,
			rentals = 0,
			cocoas = 0,
			cocoaPrice = 0,
			visitors = {
				{ id = 1, stage = ST.ChairQueue, progress = 0, duration = 0, needsRental = false, bubble = 0 },
				{ id = 2, stage = ST.ChairDescent, progress = 10, duration = 60, needsRental = false, bubble = 0 },
			},
		} :: any
		local decoded = VisitorCodec.Decode(VisitorCodec.Encode(snapshot))
		assert(decoded, "décodable")
		Equal(#decoded.visitors, 2)
		Equal(decoded.visitors[2].stage, ST.ChairDescent)
	end)
end
