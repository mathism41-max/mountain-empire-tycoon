--!strict
-- CinematicLoading.spec : chargement des cinématiques (Utilities/CinematicLoading, 2026-12-08) : points de streaming le long de la trajectoire et échéancier, « monde prêt » des paliers, rattrapage de l'ouverture du village. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CinematicLoading = require(ReplicatedStorage.Shared.Utilities.CinematicLoading)
local CinematicRules = require(ReplicatedStorage.Shared.Utilities.CinematicRules)
local CinematicShots = require(ReplicatedStorage.Shared.Config.CinematicShots)
local Cinematics = require(ReplicatedStorage.Shared.Config.Cinematics)
local ShotRules = require(ReplicatedStorage.Shared.Utilities.ShotRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local OPTIONS: CinematicLoading.Options = {
	step = 1,
	lookDistance = 400,
	minSpacing = 160,
	refresh = 6,
	maxPoints = 48,
}

-- Vol en ligne droite le long de +X à 100 studs/s, regard vers +Z.
local function straight(t: number): (Vector3, Vector3)
	return Vector3.new(100 * t, 50, 0), Vector3.zAxis
end

local function ready(): CinematicLoading.WorldState
	return { loaded = true, hasValley = true, occupiedByMe = true, hasRoot = true, hasStation = true }
end

return function(test: TestKit.TestFn)
	test("Plan : position et point devant la caméra, triés, espacés", function()
		local plan = CinematicLoading.Plan(10, straight, OPTIONS)
		True(#plan > 0, "au moins un point")
		Equal(plan[1].at, 0)
		Equal(plan[1].point, Vector3.new(0, 50, 0), "1er point : la caméra au départ")
		Equal(plan[2].point, Vector3.new(0, 50, 400), "2e : 400 studs devant, sur l'axe du regard")
		for index = 2, #plan do
			True(plan[index].at >= plan[index - 1].at, "instants croissants")
		end
		-- 100 studs/s, espacement 160 : un échantillon sur deux est sauté (pas d'autre demande récente à < 160).
		for i = 1, #plan do
			for j = i + 1, #plan do
				local a, b = plan[i], plan[j]
				if b.at - a.at < OPTIONS.refresh then
					True((a.point - b.point).Magnitude >= OPTIONS.minSpacing, `points {i} et {j} espacés`)
				end
			end
		end
	end)

	test("Plan : caméra immobile redemandée après Refresh s", function()
		local still = function(_t: number): (Vector3, Vector3)
			return Vector3.new(10, 20, 30), Vector3.xAxis
		end
		local plan = CinematicLoading.Plan(13, still, OPTIONS)
		-- t = 0, 6, 12 : 2 points chacun (position, point devant).
		Equal(#plan, 6)
		Equal(plan[3].at, 6)
		Equal(plan[5].at, 12)
	end)

	test("Plan : plafond, regard nul et valeurs non finies", function()
		local capped = table.clone(OPTIONS)
		capped.maxPoints = 3
		Equal(#CinematicLoading.Plan(60, straight, capped), 3)
		local noLook = CinematicLoading.Plan(0, function(_t: number): (Vector3, Vector3)
			return Vector3.one, Vector3.zero
		end, OPTIONS)
		Equal(#noLook, 1, "sans regard : la position seule")
		local nan = CinematicLoading.Plan(2, function(_t: number): (Vector3, Vector3)
			return Vector3.new(0 / 0, 0, 0), Vector3.zAxis
		end, OPTIONS)
		Equal(#nan, 0, "points non finis ignorés")
		Equal(#CinematicLoading.Plan(0 / 0, straight, OPTIONS), 0)
	end)

	test("Due : points demandés Lead s avant le passage, une seule fois", function()
		local plan = CinematicLoading.Plan(10, straight, OPTIONS)
		local cursor, due = CinematicLoading.Due(plan, 1, 0, 3)
		True(#due > 0, "départ : premiers points")
		for index = 1, cursor - 1 do
			True(plan[index].at <= 3, "rien au-delà de t + Lead")
		end
		local cursor2, again = CinematicLoading.Due(plan, cursor, 0, 3)
		Equal(cursor2, cursor, "curseur inchangé")
		Equal(#again, 0, "pas de double demande")
		local cursor3, all = CinematicLoading.Due(plan, cursor2, 100, 3)
		Equal(cursor3, #plan + 1, "fin : tout demandé")
		True(#all > 0)
	end)

	test("Ouverture (21 s) : demandes bornées par la Config", function()
		local sequence = CinematicShots.Sequences.Opening
		True(sequence ~= nil, "séquence Opening")
		local cfg = Cinematics.StreamPath
		True(cfg.Lead > 0 and cfg.MaxInFlight >= 1 and cfg.Step > 0, "réglages valides")
		local plan = CinematicLoading.Plan(sequence.duration, straight, {
			step = cfg.Step,
			lookDistance = cfg.LookDistance,
			minSpacing = cfg.MinSpacing,
			refresh = cfg.Refresh,
			maxPoints = cfg.MaxPoints,
		})
		True(#plan <= cfg.MaxPoints, `au plus {cfg.MaxPoints} demandes ({#plan})`)
		-- Le dernier échantillon couvre la fin de la séquence.
		True(plan[#plan].at >= sequence.duration - cfg.Step, "trajectoire couverte jusqu'à la fin")
		True(typeof(ShotRules.Sample) == "function")
	end)

	test("WorldReady : chaque condition est requise", function()
		True(CinematicLoading.WorldReady(ready()))
		for _, key in { "loaded", "hasValley", "occupiedByMe", "hasRoot", "hasStation" } do
			local state = ready() :: any
			state[key] = false
			Equal(CinematicLoading.WorldReady(state), false, `{key} manquant`)
		end
	end)

	test("Rattrapage de l'ouverture du village", function()
		Equal(CinematicShots.Sequences.VillageOpen.seenId, "VillageOpen")
		Equal(CinematicShots.Sequences.VillageOpenShort.seenId, "VillageOpen")
		True(CinematicRules.IsSeenId("VillageOpen"), "accusé accepté par le serveur")
		local none = CinematicRules.DecodeSeen("Arrival")
		True(CinematicLoading.NeedsCatchUp(true, none, "VillageOpen"), "ouvert, jamais vue : rattrapage")
		Equal(CinematicLoading.NeedsCatchUp(false, none, "VillageOpen"), false, "fermé : rien")
		local seen = CinematicRules.DecodeSeen("Arrival,VillageOpen")
		Equal(CinematicLoading.NeedsCatchUp(true, seen, "VillageOpen"), false, "déjà vue : rien")
	end)

	test("Prune : points dépassés retirés, ordre gardé (2026-12-09)", function()
		local queue: { CinematicLoading.Entry } = {
			{ at = 1, point = Vector3.new(1, 0, 0) },
			{ at = 2, point = Vector3.new(2, 0, 0) },
			{ at = 4, point = Vector3.new(4, 0, 0) },
			{ at = 6, point = Vector3.new(6, 0, 0) },
		}
		local kept, dropped = CinematicLoading.Prune(queue, 3, 0.5)
		Equal(dropped, 2, "at 1 et 2 dépassés de plus de 0,5 s")
		Equal(#kept, 2)
		Equal(kept[1].at, 4, "ordre gardé")
		Equal(kept[2].at, 6)
		local same, none = CinematicLoading.Prune(queue, 2.4, 0.5)
		Equal(none, 1, "at 2 encore dans la marge à t = 2,4")
		Equal(#same, 3)
		local empty, zero = CinematicLoading.Prune({}, 10, 0.5)
		Equal(#empty, 0)
		Equal(zero, 0)
	end)

	test("Summary : ligne de bilan lisible", function()
		local stats = CinematicLoading.NewStats()
		Equal(stats.requested, 0)
		stats.requested, stats.onTime, stats.late, stats.dropped, stats.maxWait = 10, 7, 2, 1, 1.234
		local line = CinematicLoading.Summary("Opening", stats)
		True(string.find(line, "[StreamKeeper] Opening", 1, true) ~= nil, line)
		True(string.find(line, "10 demandes, 7 à temps, 2 en retard", 1, true) ~= nil, line)
		True(string.find(line, "1.23 s", 1, true) ~= nil, line)
		stats.maxWait = 0 / 0
		True(string.find(CinematicLoading.Summary("X", stats), "-1.00 s", 1, true) ~= nil, "NaN affiché -1")
	end)
end
