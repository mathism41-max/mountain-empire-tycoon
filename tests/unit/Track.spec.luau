--!strict
-- Track.spec : tests de la piste (SlopeRules), du téléski (LiftRules), de la liaison (StationRules), de la conversion mètres <-> studs (Config/World), de la validation réseau d'un tracé (Guard.NumberList) et des séquences argent / objet (StationLedger, corrections QA E3-01 et E3-02). Propriétaire : lead-luau-developer.
-- Terrain INJECTÉ : profil en long du gabarit (Config/ValleyTemplate, sans adoucissement des coudes ; hauteur
-- selon z local seulement : plat jusqu'à z = 40 m, puis 16 m à z = 160 m, 52 m à z = 300 m, 68 m à z = 400 m et
-- au-delà). Zones du gabarit : Slope X [-150, 20] x Z [0, 432] m, Lift X [40, 100] x Z [0, 432] m.
-- Phase 3 (§8 nonies) : toute la géométrie est écrite en MÈTRES et convertie en studs par S = World.StudsPerMeter
-- (helpers v, sc, st) ; les pas et marges des règles suivent la même échelle, donc chaque résultat en mètres
-- (longueur, prix, couleur, refus) est le même à toute échelle. Seuls les seuils propres aux studs
-- (SlopeMinSegmentDrop, arrondi au demi-stud) ne suivent pas l'échelle.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildGeometry = require(ReplicatedStorage.Shared.Utilities.BuildGeometry)
local ConstructionRules = require(ReplicatedStorage.Shared.Utilities.ConstructionRules)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local Guard = require(ReplicatedStorage.Shared.Utilities.Guard)
local LiftRules = require(ReplicatedStorage.Shared.Utilities.LiftRules)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local MultPrices = require(ReplicatedStorage.Shared.Utilities.MultPrices)
local SlopeRules = require(ReplicatedStorage.Shared.Utilities.SlopeRules)
local Station = require(ReplicatedStorage.Shared.Types.Station)
local StationCodec = require(ReplicatedStorage.Shared.Utilities.StationCodec)
local StationLedger = require(ReplicatedStorage.Shared.Utilities.StationLedger)
local StationRules = require(ReplicatedStorage.Shared.Utilities.StationRules)
local TestKit = require(script.Parent.TestKit)
local World = require(ReplicatedStorage.Shared.Config.World)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local S = World.StudsPerMeter
-- Point (mètres) -> plan local (studs).
local function v(x: number, z: number): Vector2
	return Vector2.new(x * S, z * S)
end
-- Tableau plat (mètres) -> tableau plat (studs).
local function sc(list: { number }): { number }
	local out = table.create(#list)
	for index, value in list do
		out[index] = value * S
	end
	return out
end
-- Distance (mètres) -> studs.
local function st(meters: number): number
	return meters * S
end

local SLOPE_ZONE: BuildGeometry.Zone = { center = v(-65, 216), half = v(85, 216), yaw = 0 }
local LIFT_ZONE: BuildGeometry.Zone = { center = v(70, 216), half = v(30, 216), yaw = 0 }
local PROFILE = { { st(40), 0 }, { st(160), st(16) }, { st(300), st(52) }, { st(400), st(68) } }

local function greyboxHeight(p: Vector2): number?
	local z = p.Y
	if z <= PROFILE[1][1] then
		return PROFILE[1][2]
	end
	for index = 2, #PROFILE do
		local z0, h0 = PROFILE[index - 1][1], PROFILE[index - 1][2]
		local z1, h1 = PROFILE[index][1], PROFILE[index][2]
		if z <= z1 then
			return h0 + (h1 - h0) * (z - z0) / (z1 - z0)
		end
	end
	return PROFILE[#PROFILE][2]
end

-- Piste de référence de la procédure MET_Debug (TechnicalArchitecture §8 quater) et téléski relié.
local SLOPE_FLAT = sc({ 18, 300, -40, 200, -20, 100, 18, 15 })
local LIFT_BOTTOM, LIFT_TOP = v(45, 15), v(45, 300)
-- Solde explicite des contextes de pose (180 €, l'ancien départ) : depuis ACCUEIL_10_MIN §12, le départ est de 10 €
-- et la piste et le téléski de l'accueil sont offerts (plaques OpenSlope / OpenTBar) ; ces tests vérifient la pose
-- libre, qui doit rester possible avec un solde courant.
local BALANCE = 18_000

local SPAWN = v(0, -100)

local function slopeContext(overrides: { [string]: any }?): SlopeRules.SlopeContext
	local ctx: { [string]: any } = {
		zones = { SLOPE_ZONE },
		slopeCount = 0,
		lifts = {},
		heightAt = greyboxHeight,
		balance = BALANCE, -- solde de pose libre (180 €) : le départ de 10 € passe par les plaques offertes
		checkReach = true,
		reachFrom = SPAWN,
	}
	if overrides then
		for key, value in overrides do
			ctx[key] = value
		end
	end
	return ctx :: any
end

local function liftContext(overrides: { [string]: any }?): LiftRules.LiftContext
	local ctx: { [string]: any } = {
		zones = { LIFT_ZONE },
		liftCount = 0,
		slopes = {},
		heightAt = greyboxHeight,
		balance = BALANCE, -- solde de pose libre (180 €) : le départ de 10 € passe par les plaques offertes
		allowSwap = true,
		checkReach = true,
		reachFrom = SPAWN,
	}
	if overrides then
		for key, value in overrides do
			ctx[key] = value
		end
	end
	return ctx :: any
end

local function points(flat: { number }): { Vector2 }
	local list: { Vector2 } = {}
	for index = 1, #flat, 2 do
		table.insert(list, Vector2.new(flat[index], flat[index + 1]))
	end
	return list
end

local function refusalOfFlat(ctx: SlopeRules.SlopeContext, flat: { number }): string?
	local _, refusal = SlopeRules.Check(ctx, flat)
	return refusal
end

return function(test: TestKit.TestFn)
	-- ===== Échelle =====

	test("conversion mètres <-> studs (Config/World)", function()
		Equal(World.MetersToStuds(150), 150 * World.StudsPerMeter)
		Near(World.StudsToMeters(World.MetersToStuds(237)), 237, 1e-9)
		Equal(StationRules.ReachStuds, World.MetersToStuds(Economy.Slope.StationReach))
		True(Limits.MaxBuildReach > 0)
	end)

	-- ===== Piste =====

	test("piste : couleur selon la pente moyenne (verte < 15 %, bleue, rouge, noire > 40 %)", function()
		Equal(SlopeRules.DifficultyOf(0.10), "Green")
		Equal(SlopeRules.DifficultyOf(0.15), "Blue")
		Equal(SlopeRules.DifficultyOf(0.249), "Blue")
		Equal(SlopeRules.DifficultyOf(0.25), "Red")
		Equal(SlopeRules.DifficultyOf(0.40), "Black")
	end)

	test(
		"piste : décodage du tableau plat (parité, 3 à 10 points, NaN, bornes, points confondus, demi-stud)",
		function()
			local parsed = SlopeRules.ParsePoints({ 18.2, 300, -40, 200.3, -20, 100 })
			True(parsed ~= nil)
			local list = parsed :: { Vector2 }
			Equal(#list, 3)
			Equal(list[1].X, 18, "18,2 -> 18 (demi-stud)")
			Equal(list[2].Y, 200.5, "200,3 -> 200,5")
			Nil(SlopeRules.ParsePoints({ 0, 300, 0, 200 }), "2 points")
			Nil(SlopeRules.ParsePoints({ 0, 300, 0, 200, 0 }), "impair")
			local eleven = {}
			for index = 0, 10 do
				table.insert(eleven, 0)
				table.insert(eleven, 400 - index * 30)
			end
			Nil(SlopeRules.ParsePoints(eleven), "11 points")
			Nil(SlopeRules.ParsePoints({ 0, 300, 0 / 0, 200, 0, 100 }), "NaN")
			Nil(SlopeRules.ParsePoints({ 0, 300, math.huge, 200, 0, 100 }), "infini")
			Nil(SlopeRules.ParsePoints({ 0, 300, Limits.CoordinateLimit + 1, 200, 0, 100 }), "hors bornes")
			Nil(SlopeRules.ParsePoints({ 0, 300, 0, 299, 0, 100 }), "points confondus (< TrackMinSegment)")
			Nil(SlopeRules.ParsePoints({ 0, "300", 0, 200, 0, 100 }), "chaîne")
			Nil(SlopeRules.ParsePoints("0,300"), "pas une table")
		end
	)

	test("piste de référence : acceptée, ~315,8 m, bleue, 71,60 € (40 € + 0,10 €/m arrondi)", function()
		local ok, refusal, metrics, cost = SlopeRules.Check(slopeContext(), SLOPE_FLAT)
		True(ok, `refus : {refusal}`)
		local m = metrics :: SlopeRules.SlopeMetrics
		True(m.lengthMeters > 300 and m.lengthMeters < 330, `longueur {m.lengthMeters}`)
		Near(m.dropMeters, 52, 1e-4, "dénivelé")
		Equal(m.difficulty, "Blue")
		True(m.descending)
		Equal(cost, EconomyRules.SlopeCost(m.lengthMeters))
		Equal(cost, Economy.Slope.BaseCost + Economy.Slope.CostPerMeter * math.ceil(m.lengthMeters - 1e-6))
		Equal(cost, 7_160, "315,78 m -> 316 m -> 71,60 € (calcul Python de contrôle)")
		Equal(#m.points, 4)
		Equal(m.samples[1], m.points[1], "échantillons : premier point")
		Equal(m.samples[#m.samples], m.points[4], "échantillons : dernier point")
		True(#m.samples > 30, "échantillonné tous les ~8 studs")
	end)

	test("piste : ordre des refus Cap, OutOfZone, NotDownhill, TooShort / TooLong, NotLinked, TooFar, Funds", function()
		local function refusalOf(ctx: SlopeRules.SlopeContext, flat: { number }): string?
			local _, refusal = SlopeRules.Check(ctx, flat)
			return refusal
		end
		Equal(refusalOf(slopeContext({ slopeCount = 1 }), SLOPE_FLAT), "Cap", "une seule piste")
		Equal(
			refusalOf(slopeContext(), sc({ 18, 300, 70, 200, -20, 100 })),
			"OutOfZone",
			"point dans le couloir du téléski"
		)
		Equal(refusalOf(slopeContext(), sc({ 18, 300, -40, 200, -20, 250 })), "NotDownhill", "tronçon qui remonte")
		Equal(refusalOf(slopeContext(), sc({ 0, 35, 0, 20, 0, 5 })), "NotDownhill", "sur le plat")
		Equal(refusalOf(slopeContext(), sc({ 0, 200, 0, 150, 0, 100 })), "TooShort", "~100 m")
		Equal(refusalOf(slopeContext(), sc({ 0, 430, 0, 215, 0, 5 })), "TooLong", "~430 m")
		local farLift = { bottom = v(95, 15), top = v(95, 300) }
		Equal(refusalOf(slopeContext({ lifts = { farLift } }), SLOPE_FLAT), "NotLinked", "téléski à 77 m")
		local nearLift = { bottom = LIFT_BOTTOM, top = LIFT_TOP }
		Nil(refusalOf(slopeContext({ lifts = { nearLift } }), SLOPE_FLAT), "téléski relié (27 m)")
		Equal(refusalOf(slopeContext({ reachFrom = v(0, 2000) }), SLOPE_FLAT), "TooFar")
		local noCharacter = slopeContext() :: any
		noCharacter.reachFrom = nil
		Equal(refusalOf(noCharacter, SLOPE_FLAT), "TooFar", "pas de personnage")
		Nil(refusalOf(slopeContext({ checkReach = false, reachFrom = v(0, 2000) }), SLOPE_FLAT))
		Equal(refusalOf(slopeContext({ balance = 1_000 }), SLOPE_FLAT), "Funds")
		Equal(refusalOf(slopeContext({ balance = 0, reachFrom = v(0, 2000) }), SLOPE_FLAT), "TooFar")
		Equal(refusalOf(slopeContext(), { 0, 300 }), "Invalid")
	end)

	test(
		"piste : terrain manquant -> OutOfZone (le tracé reste dans le couloir : quarantaine possible, E3-03)",
		function()
			local holed = slopeContext({
				heightAt = function(p: Vector2): number?
					return if p.Y > st(250) then nil else greyboxHeight(p)
				end,
			})
			local ok, refusal, metrics = SlopeRules.Check(holed, SLOPE_FLAT)
			Equal(ok, false)
			Equal(refusal, "OutOfZone")
			Nil(metrics)
			True(
				SlopeRules.InZone({ SLOPE_ZONE }, points(SLOPE_FLAT)),
				"dans le couloir : erreur de carte, pas du joueur"
			)
		end
	)

	test("piste : aperçu en cours de tracé (final = false) : 2 points, ni TooShort ni NotLinked ni Funds", function()
		local draft = { v(18, 300), v(-40, 200) }
		local ok, refusal = SlopeRules.Evaluate(
			slopeContext({
				balance = 0,
				reachFrom = v(0, 150),
				lifts = { { bottom = v(95, 15), top = v(95, 300) } },
			}),
			draft,
			false
		)
		True(ok, `refus : {refusal}`)
		local _, final = SlopeRules.Evaluate(slopeContext(), draft, true)
		Equal(final, "Invalid", "2 points ne suffisent pas pour valider")
	end)

	test("piste : codage aller-retour (points au demi-stud, largeur, prix payé)", function()
		local parsed = SlopeRules.ParsePoints(SLOPE_FLAT) :: { Vector2 }
		local slope: Station.SlopeRecord = { id = 3, width = World.SlopeWidth, paid = 7_160, points = parsed }
		local encoded = StationCodec.Encode({ nextId = 4, buildings = {}, slopes = { slope }, lifts = {} })
		local decoded, dropped = StationCodec.Decode(encoded)
		Equal(dropped, 0)
		local back = decoded.slopes[1]
		Equal(back.width, World.SlopeWidth)
		Equal(back.paid, 7_160)
		Equal(#back.points, 4)
		Equal(back.points[2], v(-40, 200))
	end)

	-- ===== Téléski =====

	test("téléski de référence : accepté, ~290 m, 6 pylônes, 100 €", function()
		local ok, refusal, metrics, cost = LiftRules.Evaluate(liftContext(), LIFT_BOTTOM, LIFT_TOP, true)
		True(ok, `refus : {refusal}`)
		local m = metrics :: LiftRules.LiftMetrics
		Near(m.lengthMeters, math.sqrt(285 ^ 2 + 52 ^ 2), 1e-3)
		Near(m.riseMeters, 52, 1e-4)
		Equal(#m.pylons, 6, "tous les ~40 m")
		Equal(m.swapped, false)
		Equal(cost, Economy.Lift.Cost)
		local okCheck = LiftRules.Check(liftContext(), st(45), st(15), st(45), st(300))
		True(okCheck, "Check (nombres) = Evaluate")
	end)

	test("téléski : gares inversées remises dans l'ordre à la pose, refusées au chargement", function()
		local ok, _, metrics = LiftRules.Evaluate(liftContext(), LIFT_TOP, LIFT_BOTTOM, true)
		True(ok)
		local m = metrics :: LiftRules.LiftMetrics
		True(m.swapped)
		Equal(m.bottom, LIFT_BOTTOM)
		Equal(m.top, LIFT_TOP)
		local _, refusal = LiftRules.Evaluate(liftContext({ allowSwap = false }), LIFT_TOP, LIFT_BOTTOM, true)
		Equal(refusal, "NotDownhill")
	end)

	test(
		"téléski : ordre des refus Invalid, Cap, OutOfZone, NotDownhill, TooShort / TooLong, NotLinked, TooFar, Funds",
		function()
			local function refusalOf(ctx: LiftRules.LiftContext, a: Vector2, b: Vector2): string?
				local _, refusal = LiftRules.Evaluate(ctx, a, b, true)
				return refusal
			end
			Equal(refusalOf(liftContext(), LIFT_BOTTOM, LIFT_BOTTOM + Vector2.new(0, 2)), "Invalid", "gares confondues")
			Equal(refusalOf(liftContext({ liftCount = 1 }), LIFT_BOTTOM, LIFT_TOP), "Cap")
			Equal(refusalOf(liftContext(), v(10, 15), v(10, 300)), "OutOfZone", "couloir de piste")
			Equal(refusalOf(liftContext(), v(45, 5), v(45, 35)), "NotDownhill", "sur le plat")
			Equal(refusalOf(liftContext(), v(45, 100), v(45, 200)), "TooShort")
			Equal(refusalOf(liftContext(), v(45, 5), v(45, 430)), "TooLong")
			local slope = { points = points(SLOPE_FLAT) }
			Nil(refusalOf(liftContext({ slopes = { slope } }), LIFT_BOTTOM, LIFT_TOP), "relié à la piste")
			Equal(refusalOf(liftContext({ slopes = { slope } }), v(95, 15), v(95, 300)), "NotLinked")
			Equal(refusalOf(liftContext({ reachFrom = v(0, 2000) }), LIFT_BOTTOM, LIFT_TOP), "TooFar")
			Equal(refusalOf(liftContext({ balance = 9_999 }), LIFT_BOTTOM, LIFT_TOP), "Funds")
			local _, invalid = LiftRules.Check(liftContext(), st(45), 0 / 0, st(45), st(300))
			Equal(invalid, "Invalid", "NaN")
		end
	)

	test("liaison : écarts départ <-> gare amont et arrivée <-> gare aval (30 m)", function()
		local startGap, endGap = StationRules.LinkGaps(points(SLOPE_FLAT), { bottom = LIFT_BOTTOM, top = LIFT_TOP })
		Near(startGap, st(27), 1e-4)
		Near(endGap, st(27), 1e-4)
		True(StationRules.IsLinked(points(SLOPE_FLAT), { bottom = LIFT_BOTTOM, top = LIFT_TOP }))
		Equal(
			StationRules.IsLinked(points(SLOPE_FLAT), { bottom = LIFT_TOP, top = LIFT_BOTTOM }),
			false,
			"gares inversées"
		)
		local station: Station.StationData = {
			nextId = 3,
			buildings = {},
			slopes = { { id = 1, width = 16, paid = 7_000, points = points(SLOPE_FLAT) } },
			lifts = { { id = 2, kind = "TBar", bottom = LIFT_BOTTOM, top = LIFT_TOP, level = 1, paid = 10_000 } },
		}
		True(StationRules.IsOpen(station), "station ouverte")
	end)

	-- ===== Réseau =====

	test("Guard.NumberList : tableau plat SlopePlace (taille, trous, clés chaîne, NaN)", function()
		local min, max, limit = Economy.Slope.MinPoints * 2, Economy.Slope.MaxPoints * 2, Limits.CoordinateLimit
		True(Guard.NumberList(SLOPE_FLAT, min, max, limit))
		Equal(Guard.NumberList({ 1, 2, 3, 4 }, min, max, limit), false, "trop court")
		local long = {}
		for index = 1, max + 2 do
			long[index] = index
		end
		Equal(Guard.NumberList(long, min, max, limit), false, "trop long")
		Equal(Guard.NumberList({ 1, 2, 3, 4, 5, 0 / 0 }, min, max, limit), false, "NaN")
		Equal(Guard.NumberList({ 1, 2, 3, 4, 5, limit + 1 }, min, max, limit), false, "hors bornes")
		local holed: { [number]: number } = { [1] = 1, [2] = 2, [3] = 3, [4] = 4, [5] = 5, [7] = 7 }
		Equal(Guard.NumberList(holed, min, max, limit), false, "trou")
		local keyed: { [any]: any } = { 1, 2, 3, 4, 5, 6, x = 1 }
		Equal(Guard.NumberList(keyed, min, max, limit), false, "clé chaîne")
		Equal(Guard.NumberList("1,2,3", min, max, limit), false)
	end)

	-- ===== Argent et objets : ordre des opérations (E3-01, E3-02) =====

	test(
		"E3-02 : pose enregistrée AVANT le débit ; un appel réentrant pendant le débit voit l'objet (plafond)",
		function()
			local station = { nextId = 5 }
			local list: { { id: number } } = {}
			local nestedOk: boolean? = nil
			local sawRecordDuringPay = false
			local ok, record = StationLedger.InsertThenPay(station, list, function(id: number)
				return { id = id }
			end, function(): boolean
				sawRecordDuringPay = #list == 1 and list[1].id == 5
				-- Écouteur réentrant : « une seule piste » -> refusé car l'objet est déjà enregistré.
				nestedOk = #list < Limits.MaxSlopes
				return true
			end)
			True(ok)
			Equal((record :: { id: number }).id, 5)
			True(sawRecordDuringPay, "objet visible pendant le débit")
			Equal(nestedOk, false, "appel imbriqué : plafond atteint")
			Equal(station.nextId, 6)
			-- Réentrance réelle : une seconde pose pendant le débit reçoit un autre identifiant, jamais le même.
			local nestedRecord: { id: number }? = nil
			StationLedger.InsertThenPay(station, list, function(id: number)
				return { id = id }
			end, function(): boolean
				local _, inner = StationLedger.InsertThenPay(station, list, function(id: number)
					return { id = id }
				end, function(): boolean
					return true
				end)
				nestedRecord = inner
				return true
			end)
			Equal((nestedRecord :: { id: number }).id, 7)
			Equal(#list, 3)
			Equal(station.nextId, 8)
		end
	)

	test("E3-02 : débit refusé -> objet retiré, identifiant rendu ; identifiants épuisés -> Cap", function()
		local station = { nextId = 9 }
		local list: { { id: number } } = { { id = 1 } }
		local ok, record, refusal = StationLedger.InsertThenPay(station, list, function(id: number)
			return { id = id }
		end, function(): boolean
			return false
		end)
		Equal(ok, false)
		Nil(record)
		Equal(refusal, "Funds")
		Equal(#list, 1)
		Equal(station.nextId, 9, "identifiant rendu")
		local full = { nextId = Limits.MaxId + 1 }
		local okFull, _, refusalFull = StationLedger.InsertThenPay(full, list, function(id: number)
			return { id = id }
		end, function(): boolean
			return true
		end)
		Equal(okFull, false)
		Equal(refusalFull, "Cap")
	end)

	test("E3-01 : démolition RETIRÉE avant le crédit ; un rappel réentrant ne rembourse pas deux fois", function()
		local a, b, c = { id = 1 }, { id = 2 }, { id = 3 }
		local list = { a, b, c }
		local credited = 0
		local nestedOk: boolean? = nil
		local nestedRefusal: string? = nil
		local ok = StationLedger.RemoveThenRefund(list, b, 10_000, function(amount: number): boolean
			credited += amount
			-- Écouteur réentrant de BalanceChanged qui redemande la démolition du même objet.
			nestedOk, nestedRefusal = StationLedger.RemoveThenRefund(list, b, 10_000, function(again: number): boolean
				credited += again
				return true
			end)
			return true
		end)
		True(ok)
		Equal(credited, 10_000, "un seul remboursement")
		Equal(nestedOk, false)
		Equal(nestedRefusal, "Invalid")
		Equal(#list, 2)
		Equal(list[1], a)
		Equal(list[2], c)
	end)

	test("E3-01 : crédit refusé -> objet remis à sa place ; remboursement nul -> aucun crédit", function()
		local a, b, c = { id = 1 }, { id = 2 }, { id = 3 }
		local list = { a, b, c }
		local ok, refusal = StationLedger.RemoveThenRefund(list, b, 500, function(): boolean
			return false
		end)
		Equal(ok, false)
		Equal(refusal, "Cap")
		Equal(list[2], b, "remis à la même position")
		Equal(#list, 3)
		local calls = 0
		True(StationLedger.RemoveThenRefund(list, c, 0, function(): boolean
			calls += 1
			return true
		end))
		Equal(calls, 0, "objet offert : aucun crédit")
		local _, missing = StationLedger.RemoveThenRefund(list, { id = 9 }, 100, function(): boolean
			return true
		end)
		Equal(missing, "Invalid")
	end)

	-- ===== Revue QA jalon 4 (docs/reports/security-jalon4.md), corrigée au jalon 5 =====

	test("E4-01 : ouverture naturelle fermée tant que pistes ET téléskis ne sont pas reconstruits", function()
		local station: Station.StationData = {
			nextId = 3,
			buildings = {},
			slopes = { { id = 1, width = 16, paid = 7_000, points = points(SLOPE_FLAT) } },
			lifts = { { id = 2, kind = "TBar", bottom = LIFT_BOTTOM, top = LIFT_TOP, level = 1, paid = 10_000 } },
		}
		True(StationRules.IsOpen(station), "station brute reliée")
		Equal(StationRules.NaturalOpen(station, {}), false, "aucune reconstruction terminée")
		Equal(StationRules.NaturalOpen(station, { Slope = { [1] = true } }), false, "téléskis pas encore publiés")
		Equal(StationRules.NaturalOpen(station, { Lift = { [2] = true } }), false, "pistes pas encore publiées")
		True(StationRules.NaturalOpen(station, { Slope = { [1] = true }, Lift = { [2] = true } }), "barrière levée")
	end)

	test("E4-02 : un objet en quarantaine (non publié comme valide) ne compte pas pour l'ouverture", function()
		local station: Station.StationData = {
			nextId = 3,
			buildings = {},
			slopes = { { id = 1, width = 16, paid = 7_000, points = points(SLOPE_FLAT) } },
			lifts = { { id = 2, kind = "TBar", bottom = LIFT_BOTTOM, top = LIFT_TOP, level = 1, paid = 10_000 } },
		}
		Equal(StationRules.NaturalOpen(station, { Slope = {}, Lift = { [2] = true } }), false, "piste en quarantaine")
		Equal(
			StationRules.NaturalOpen(station, { Slope = { [1] = true }, Lift = {} }),
			false,
			"téléski en quarantaine"
		)
		Equal(
			StationRules.NaturalOpen(station, { Slope = { [9] = true }, Lift = { [2] = true } }),
			false,
			"identifiant valide d'un autre objet"
		)
	end)

	test("remarque QA jalon 4 : tracé trop long À PLAT refusé TooLong avant tout échantillonnage", function()
		local rays = 0
		local counting = slopeContext({
			heightAt = function(p: Vector2): number?
				rays += 1
				return greyboxHeight(p)
			end,
		})
		local zigzag = { -4000, 4000, 4000, 3000, -4000, 2000, 4000, 1000 }
		local ok, refusal, metrics = SlopeRules.Check(counting, zigzag)
		Equal(ok, false)
		Equal(refusal, "TooLong")
		Nil(metrics, "aucune mesure")
		Equal(rays, 0, "aucun rayon (hauteur) demandé")
		Near(
			SlopeRules.FlatLengthMeters(points(SLOPE_FLAT)),
			310.69,
			0.01,
			"longueur à plat de la piste de référence"
		)
		Equal(refusalOfFlat(counting, sc({ 0, 430, 0, 215, 0, 5 })), "TooLong", "~425 m à plat")
		True(rays == 0, "toujours aucun rayon")
	end)

	test("amélioration : niveau et prix payé posés AVANT le débit, rétablis s'il est refusé", function()
		local record = { level = 1, paid = 4_500 }
		local seenDuringPay: { level: number, paid: number }? = nil
		local ok, refusal = StationLedger.UpgradeThenPay(record, 12_000, function(): boolean
			seenDuringPay = { level = record.level, paid = record.paid }
			return true
		end)
		True(ok)
		Nil(refusal)
		Equal(record.level, 2)
		Equal(record.paid, 16_500, "prix payé cumulé")
		assert(seenDuringPay, "paiement appelé")
		Equal(seenDuringPay.level, 2, "un rappel réentrant voit déjà le niveau 2")
		Equal(seenDuringPay.paid, 16_500)
		-- DEC-054 : la borne du niveau 2 couvre aussi les pastilles achetables à ce niveau (ligne Gear) ; elle ne descend
		-- jamais sous le plafond historique (16 500) ni sous le prix payé de cet enchaînement.
		local rentalBound = EconomyRules.MaxPaid("Rental", 2) :: number
		-- QA A1 (2026-12-13) : MaxPaid lit aussi le plafond des prix de l'échelle (DEC-172), drapeau allumé ou éteint.
		Equal(
			rentalBound,
			math.max(
				Economy.RefundCeilings.Rental,
				EconomyRules.PaidCeiling("Rental", 2) :: number,
				EconomyRules.MultPaidCeiling("Rental", 2) or 0
			)
		)
		True(rentalBound >= record.paid, "borne de remboursement du niveau 2 >= prix payé")
		local refused = { level = 1, paid = 10_000 }
		local okRefused, refusalRefused = StationLedger.UpgradeThenPay(refused, 15_000, function(): boolean
			return false
		end)
		Equal(okRefused, false)
		Equal(refusalRefused, "Funds")
		Equal(refused.level, 1, "niveau rétabli")
		Equal(refused.paid, 10_000, "prix payé rétabli")
	end)

	test("amélioration : prix du niveau 2 (Config) ; décoration, piste et niveau maximal -> nil", function()
		-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
		MultPrices.WithEnabled(false, function()
			Equal(EconomyRules.UpgradeCost("Rental", 1), Economy.Rental.Level2Cost)
			Equal(EconomyRules.UpgradeCost("Cafe", 1), Economy.Cafe.Level2Cost)
			Equal(EconomyRules.UpgradeCost("TBar", 1), Economy.Lift.Level2Cost)
			Nil(EconomyRules.UpgradeCost("Rental", 2), "location : aucun niveau 3 dans la Config")
			Nil(EconomyRules.UpgradeCost("Bench", 1), "décoration")
			Nil(EconomyRules.UpgradeCost("Slope", 1), "piste")
			Nil(EconomyRules.UpgradeCost("Rental", 0))
			Nil(EconomyRules.UpgradeCost("Rental", 1.5))
			Nil(EconomyRules.UpgradeCost("Inconnu", 1))
			True(
				(EconomyRules.MaxPaid("TBar", 2) :: number) >= Economy.Lift.Cost + Economy.Lift.Level2Cost,
				"borne du téléski niv. 2 >= prix complet (DEC-054 : pastilles en plus)"
			)
		end)
	end)

	test("portée E3-06 sur une ligne : distance au point le plus proche du tracé", function()
		local path = points(SLOPE_FLAT)
		Near(BuildGeometry.DistanceToPolyline(v(18, 0), path), st(15), 1e-4)
		True(ConstructionRules.WithinReach(SPAWN, path), "depuis le Spawn, le bas de la piste est à ~116 m")
		Equal(ConstructionRules.WithinReach(v(0, 2000), path), false)
	end)

	-- ===== Guide de prise en main : tracé automatique et téléski conseillé (§8 sexies) =====
	-- Valeurs vérifiées par un miroir Python de AutoRoute / Suggest sur ce même relief à l'échelle 1 (1 000 tirages
	-- au hasard : tracé trouvé par la chaîne de replis du client et téléski conseillé trouvé à chaque fois) ; à
	-- toute autre échelle, la géométrie et les marges sont homothétiques (seul l'arrondi au demi-stud diffère).

	local function autoContext(overrides: { [string]: any }?): SlopeRules.SlopeContext
		local ctx: { [string]: any } = { liftZones = { LIFT_ZONE } }
		if overrides then
			for key, value in overrides do
				ctx[key] = value
			end
		end
		return slopeContext(ctx)
	end

	local function allInSlopeZone(list: { Vector2 }): boolean
		return BuildGeometry.AllInZones({ SLOPE_ZONE }, BuildGeometry.SamplePath(list, World.TrackSampleStep))
	end

	test(
		"tracé automatique : extrémités du tracé de référence -> 3 points intermédiaires, accepté, non corrigé",
		function()
			local route, refusal, corrected = SlopeRules.AutoRoute(autoContext(), v(18, 300), v(18, 15))
			Nil(refusal)
			True(route ~= nil, "tracé trouvé")
			local list = route :: { Vector2 }
			Equal(#list, 5, "départ + 3 points + arrivée")
			Equal(list[1], v(18, 300))
			Equal(list[#list], v(18, 15))
			Equal(corrected, false)
			local ok = SlopeRules.Evaluate(autoContext(), list, true)
			True(ok, "Evaluate(final) accepte le tracé calculé")
			True(allInSlopeZone(list), "dans le couloir")
		end
	)

	test("tracé automatique : trop court -> arrivée prolongée vers le bas (>= 150 m), corrigé", function()
		local route, refusal, corrected = SlopeRules.AutoRoute(autoContext(), v(0, 300), v(0, 250))
		Nil(refusal)
		local list = route :: { Vector2 }
		True(corrected, "corrigé")
		local metrics = SlopeRules.Measure(list, greyboxHeight) :: SlopeRules.SlopeMetrics
		True(metrics.lengthMeters >= Economy.Slope.MinLength, "longueur >= MinLength")
		True(metrics.descending, "chaque tronçon descend")
	end)

	test(
		"tracé automatique : départ hors du couloir ramené ; départ et arrivée inversés remis dans le bon sens",
		function()
			local route, refusal, corrected = SlopeRules.AutoRoute(autoContext(), v(60, 300), v(-20, 40))
			Nil(refusal)
			True(corrected)
			True(allInSlopeZone(route :: { Vector2 }), "dans le couloir")
			local reversed, reversedRefusal = SlopeRules.AutoRoute(autoContext(), v(18, 15), v(18, 300))
			Nil(reversedRefusal)
			local list = reversed :: { Vector2 }
			True(
				(greyboxHeight(list[1]) :: number) > (greyboxHeight(list[#list]) :: number),
				"départ plus haut que l'arrivée"
			)
		end
	)

	test(
		"tracé automatique : piste gardée à portée du couloir de remontée puis téléski conseillé trouvé",
		function()
			local route, refusal = SlopeRules.AutoRoute(autoContext(), v(-60, 200), v(-60, 60))
			Nil(refusal)
			local list = route :: { Vector2 }
			True(list[1].X >= st(14) and list[#list].X >= st(14), "extrémités ramenées vers le couloir de remontée")
			local bottom, top = LiftRules.Suggest(liftContext({ slopes = { { points = list } } }), list[1], list[#list])
			True(bottom ~= nil and top ~= nil, "téléski conseillé trouvé")
		end
	)

	test(
		"tracé automatique : plat -> remonté et accepté ; point unique -> aucun tracé ; fonds -> tracé + Funds",
		function()
			local flat, flatRefusal = SlopeRules.AutoRoute(autoContext(), v(-100, 10), v(0, 20))
			Nil(flatRefusal, "départ et arrivée sur le plat : le tracé remonte le versant")
			local flatList = flat :: { Vector2 }
			True(
				(greyboxHeight(flatList[1]) :: number) > (greyboxHeight(flatList[#flatList]) :: number),
				"haut en premier"
			)
			local route, refusal = SlopeRules.AutoRoute(autoContext(), v(-100, 10), v(-100, 10))
			Nil(route)
			Equal(refusal, "Invalid")
			local poor, poorRefusal = SlopeRules.AutoRoute(autoContext({ balance = 5_000 }), v(18, 300), v(18, 15))
			True(poor ~= nil, "tracé géométrique rendu")
			Equal(poorRefusal, "Funds")
		end
	)

	test("tracé automatique avec un téléski existant : extrémités ramenées à portée des gares", function()
		local lift = { bottom = LIFT_BOTTOM, top = LIFT_TOP }
		local route, refusal, corrected =
			SlopeRules.AutoRoute(autoContext({ lifts = { lift } }), v(-100, 350), v(-100, 60))
		Nil(refusal)
		True(corrected)
		True(StationRules.IsLinked(route :: { Vector2 }, lift), "relié au téléski")
	end)

	test(
		"téléski conseillé : gares près de l'arrivée et du départ de la piste de référence, acceptées",
		function()
			local slope = points(SLOPE_FLAT)
			local ctx = liftContext({ slopes = { { points = slope } }, balance = nil, checkReach = false })
			local bottom, top = LiftRules.Suggest(ctx, slope[1], slope[#slope])
			True(bottom ~= nil and top ~= nil, "conseil trouvé")
			local b, t = bottom :: Vector2, top :: Vector2
			True(BuildGeometry.PointInZone(LIFT_ZONE, b) and BuildGeometry.PointInZone(LIFT_ZONE, t), "dans le couloir")
			local startGap, endGap = StationRules.LinkGaps(slope, { bottom = b, top = t })
			True(startGap <= StationRules.ReachStuds and endGap <= StationRules.ReachStuds, "reliées (<= 30 m)")
			local ok = LiftRules.Evaluate(liftContext({ slopes = { { points = slope } } }), b, t, true)
			True(ok, "Evaluate(final) accepte le téléski conseillé (fonds et portée compris)")
			local far = points(sc({ -100, 300, -100, 200, -100, 15 }))
			local none = LiftRules.Suggest(liftContext({ slopes = { { points = far } } }), far[1], far[#far])
			Nil(none, "piste trop loin du couloir de remontée : aucun conseil")
		end
	)
end
