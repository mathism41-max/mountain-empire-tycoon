--!strict
-- Wildlife.spec : animaux sauvages animés du décor (chamois, bouquetin, renard, marmotte, oiseaux, chouette ; Config/Wildlife, Utilities/WildlifeRules, Controllers/WildlifeController). Propriétaire : lead-luau-developer.
-- Règles pures (réveil et sommeil à hystérésis, présence, gestes au hasard injecté, délais, enfoncement, chouette de
-- nuit, « Réduire les mouvements ») et placement : chaque emplacement reste hors des zones protégées (pistes, files,
-- remontées), des emplacements de construction, des vestiges d'Émile, du village, du sommet, du Spawn et des entrées.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Features = require(ReplicatedStorage.Shared.Config.Features)
local Heritage = require(ReplicatedStorage.Shared.Config.Heritage)
local Summit = require(ReplicatedStorage.Shared.Config.Summit)
local TestKit = require(script.Parent.TestKit)
local ValleyTemplate = require(ReplicatedStorage.Shared.Config.ValleyTemplate)
local Wildlife = require(ReplicatedStorage.Shared.Config.Wildlife)
local WildlifeRules = require(ReplicatedStorage.Shared.Utilities.WildlifeRules)
local World = require(ReplicatedStorage.Shared.Config.World)

local Equal, Near, Nil, True = TestKit.Equal, TestKit.Near, TestKit.Nil, TestKit.True

-- Distance d'un point à un rectangle aligné (mètres ; 0 dedans).
local function rectDistance(p: Vector2, min: Vector2, max: Vector2): number
	local dx = math.max(min.X - p.X, 0, p.X - max.X)
	local dz = math.max(min.Y - p.Y, 0, p.Y - max.Y)
	return math.sqrt(dx * dx + dz * dz)
end

local function segmentDistance(p: Vector2, a: Vector2, b: Vector2): number
	local ab = b - a
	local length2 = ab:Dot(ab)
	local t = if length2 > 0 then math.clamp((p - a):Dot(ab) / length2, 0, 1) else 0
	return (p - (a + ab * t)).Magnitude
end

-- Distance au bord d'une emprise (taille en STUDS, centre en mètres), prudente : disque de la demi-diagonale.
local function footprintDistance(p: Vector2, x: number, z: number, sizeStuds: Vector2): number
	local half = (sizeStuds / ValleyTemplate.SpotStudsPerMeter).Magnitude / 2
	return (p - Vector2.new(x, z)).Magnitude - half
end

local function spotPoint(spot: Wildlife.AnimalSpot): Vector2
	return Vector2.new(spot.x, spot.z)
end

return function(test: TestKit.TestFn)
	-- ===== Drapeau et Config =====

	test("drapeau Wildlife allumé (DEC-099, après le Play du 2026-12-09)", function()
		Equal(Features.Wildlife, true, "Features.Wildlife")
	end)

	test("hystérésis : réveil plus près que le sommeil, apparition plus près que le retrait", function()
		True(Wildlife.WakeStuds < Wildlife.SleepStuds, "Wake < Sleep")
		True(Wildlife.SleepStuds < Wildlife.SpawnStuds, "Sleep < Spawn")
		True(Wildlife.SpawnStuds < Wildlife.DespawnStuds, "Spawn < Despawn")
		Equal(Wildlife.WakeStuds, 80, "animations seulement à moins de 80 studs (consigne)")
		Equal(Wildlife.GestureMinSeconds, 6, "geste au plus tôt après 6 s")
		Equal(Wildlife.GestureMaxSeconds, 15, "geste au plus tard après 15 s")
	end)

	test("les 6 genres d'animaux ont un modèle, des gestes et un rayon ; aucun chien de traîneau", function()
		local kinds = 0
		for kind, spec in Wildlife.Animals do
			kinds += 1
			True(string.sub(spec.model, 1, 11) == "MET_Animal_", `{kind} : modèle MET_Animal_*`)
			True(string.find(spec.model, "SledDog", 1, true) == nil, `{kind} : pas un chien de traîneau`)
			True(#spec.gestures >= 1, `{kind} : au moins un geste`)
			True(spec.radius > 0, `{kind} : rayon positif`)
			for _, gesture in spec.gestures do
				True(gesture ~= Wildlife.IdleName, `{kind} : Idle n'est pas un geste`)
			end
		end
		Equal(kinds, 6, "6 genres")
		Equal(Wildlife.Animals.Owl.nightOnly, true, "la chouette ne sort que la nuit")
		Equal(Wildlife.Animals.Fox.nightOnly, false, "le renard est là de jour")
	end)

	-- ===== Présence et réveil =====

	test("présence : hystérésis SpawnStuds / DespawnStuds sur la distance de la caméra", function()
		Equal(WildlifeRules.ShouldBePresent(false, Wildlife.SpawnStuds), true, "posé à SpawnStuds")
		Equal(WildlifeRules.ShouldBePresent(false, Wildlife.SpawnStuds + 1), false, "pas posé au-delà")
		Equal(WildlifeRules.ShouldBePresent(true, Wildlife.SpawnStuds + 1), true, "gardé entre les deux seuils")
		Equal(WildlifeRules.ShouldBePresent(true, Wildlife.DespawnStuds + 1), false, "retiré au-delà de Despawn")
		Equal(WildlifeRules.ShouldBePresent(false, nil), false, "sans caméra : rien")
		Equal(WildlifeRules.ShouldBePresent(true, 0 / 0), false, "NaN : retiré")
	end)

	test("réveil : caméra OU personnage à moins de 80 studs ; sommeil au-delà de 90 (les deux)", function()
		Equal(WildlifeRules.ShouldBeAwake(false, 79, nil), true, "caméra proche")
		Equal(WildlifeRules.ShouldBeAwake(false, 200, 60), true, "personnage proche, caméra loin")
		Equal(WildlifeRules.ShouldBeAwake(false, 85, 85), false, "entre les seuils, endormi : reste endormi")
		Equal(WildlifeRules.ShouldBeAwake(true, 85, 85), true, "entre les seuils, éveillé : reste éveillé")
		Equal(WildlifeRules.ShouldBeAwake(true, 95, 120), false, "au-delà de Sleep : dort")
		Equal(WildlifeRules.ShouldBeAwake(true, nil, nil), false, "personne : dort")
		Equal(WildlifeRules.NearestDistance(nil, 0 / 0), math.huge, "absents ignorés")
		Equal(WildlifeRules.NearestDistance(30, 12), 12, "le plus proche des deux")
	end)

	test("mode : absent, endormi, Idle seul (Réduire les mouvements) ou vivant", function()
		Equal(WildlifeRules.ModeOf(false, true, false), "Absent")
		Equal(WildlifeRules.ModeOf(true, false, false), "Asleep", "loin : aucune piste (aucun coût)")
		Equal(WildlifeRules.ModeOf(true, false, true), "Asleep")
		Equal(WildlifeRules.ModeOf(true, true, true), "Idle", "mouvements réduits : Idle seulement, aucun geste")
		Equal(WildlifeRules.ModeOf(true, true, false), "Lively")
	end)

	test("chouette visible la nuit seulement ; les autres de jour comme de nuit", function()
		Equal(WildlifeRules.IsVisible(Wildlife.Animals.Owl, "Night"), true)
		Equal(WildlifeRules.IsVisible(Wildlife.Animals.Owl, "Day"), false)
		Equal(WildlifeRules.IsVisible(Wildlife.Animals.Owl, nil), false, "cycle inconnu : jour")
		Equal(WildlifeRules.IsVisible(Wildlife.Animals.Fox, "Day"), true)
		Equal(WildlifeRules.IsVisible(Wildlife.Animals.Chamois, "Night"), true)
	end)

	-- ===== Gestes =====

	test("délai entre deux gestes : 6 à 15 s, hasard borné", function()
		Near(WildlifeRules.GestureDelay(0), 6, 1e-9)
		Near(WildlifeRules.GestureDelay(1), 15, 1e-9)
		Near(WildlifeRules.GestureDelay(0.5), 10.5, 1e-9)
		Near(WildlifeRules.GestureDelay(-3), 6, 1e-9, "borné en bas")
		Near(WildlifeRules.GestureDelay(7), 15, 1e-9, "borné en haut")
		Near(WildlifeRules.GestureDelay(0 / 0), 6, 1e-9, "NaN : minimum")
	end)

	test("geste suivant : jamais deux fois de suite le même, index borné", function()
		local list = { "Look", "Ears" }
		Equal(WildlifeRules.PickGesture(list, 0, "Look"), "Ears")
		Equal(WildlifeRules.PickGesture(list, 0.99, "Look"), "Ears")
		Equal(WildlifeRules.PickGesture(list, 0, "Ears"), "Look")
		Equal(WildlifeRules.PickGesture(list, 0, nil), "Look")
		Equal(WildlifeRules.PickGesture(list, 1, nil), "Ears", "roll = 1 : dernier, pas au-delà")
		Equal(WildlifeRules.PickGesture({ "Tail" }, 0.5, "Tail"), "Tail", "un seul geste : répété")
		Nil(WildlifeRules.PickGesture({}, 0.5, nil), "aucun geste")
		for step = 0, 20 do
			local roll = step / 20
			local pick = WildlifeRules.PickGesture({ "Look", "Ears", "Tail" }, roll, "Ears")
			True(pick == "Look" or pick == "Tail", `roll {roll} : jamais le précédent`)
		end
	end)

	test("gestes disponibles : ceux de la Config présents dans le modèle, dans l'ordre de la Config", function()
		local list = WildlifeRules.AvailableGestures({ "Look", "Ears", "Tail" }, { Tail = true, Look = true })
		Equal(#list, 2)
		Equal(list[1], "Look")
		Equal(list[2], "Tail")
		Equal(#WildlifeRules.AvailableGestures({ "Look" }, {}), 0, "animation absente : ignorée")
	end)

	-- ===== Pose =====

	test("enfoncement : base à plat, plus sur une pente, borné", function()
		Near(WildlifeRules.SinkFor(Vector3.yAxis, 2.5), Wildlife.BaseSinkStuds, 1e-9, "à plat")
		Near(WildlifeRules.SinkFor(nil, 2.5), Wildlife.BaseSinkStuds, 1e-9, "sans normale")
		Near(WildlifeRules.SinkFor(Vector3.new(0, -1, 0), 2.5), Wildlife.BaseSinkStuds, 1e-9, "normale absurde")
		local slope = Vector3.new(math.sin(math.rad(20)), math.cos(math.rad(20)), 0)
		Near(
			WildlifeRules.SinkFor(slope, 1),
			Wildlife.BaseSinkStuds + math.tan(math.rad(20)),
			1e-6,
			"20° : base + rayon × tan"
		)
		local steep = Vector3.new(math.sin(math.rad(70)), math.cos(math.rad(70)), 0)
		Near(WildlifeRules.SinkFor(steep, 3), Wildlife.MaxSinkStuds, 1e-9, "borné à MaxSinkStuds")
	end)

	test("position locale en studs (repère de la vallée)", function()
		local spot = Wildlife.Spots[1]
		local p = WildlifeRules.SpotLocal(spot, World.StudsPerMeter)
		Near(p.X, spot.x * World.StudsPerMeter, 1e-9)
		Near(p.Y, spot.z * World.StudsPerMeter, 1e-9)
	end)

	-- ===== Placement (ne gêne jamais la station) =====

	test("emplacements : identifiants uniques, genre connu, cran 0..23, chaque genre au moins une fois", function()
		local seen: { [string]: boolean } = {}
		local kinds: { [string]: boolean } = {}
		for _, spot in Wildlife.Spots do
			True(not seen[spot.id], `{spot.id} unique`)
			seen[spot.id] = true
			True(Wildlife.Animals[spot.kind] ~= nil, `{spot.id} : genre connu`)
			kinds[spot.kind] = true
			True(spot.rot >= 0 and spot.rot <= 23 and spot.rot == math.floor(spot.rot), `{spot.id} : cran entier`)
			True(math.abs(spot.x) <= ValleyTemplate.BoundsMax.X, `{spot.id} : dans la largeur de SA vallée`)
		end
		for kind in Wildlife.Animals do
			True(kinds[kind] == true, `{kind} placé au moins une fois`)
		end
	end)

	test("hors des pistes, files et remontées (zones protégées + marge)", function()
		for _, spot in Wildlife.Spots do
			local d = ValleyTemplate.ProtectedDistanceMeters(spot.x, spot.z)
			True(
				d >= Wildlife.ClearanceMeters.Zones,
				`{spot.id} : {d} m des zones (>= {Wildlife.ClearanceMeters.Zones})`
			)
		end
	end)

	test(
		"loin des emplacements de construction et des vestiges d'Émile (futurs modèles de station, DEC-098)",
		function()
			local need = Wildlife.ClearanceMeters.Spots
			for _, spot in Wildlife.Spots do
				local p = spotPoint(spot)
				for _, place in ValleyTemplate.EmplacementList do
					local d = footprintDistance(p, place.x, place.z, place.size)
					True(d >= need, `{spot.id} / {place.id} : {math.floor(d)} m`)
				end
				for _, id in Heritage.Order do
					local h = (Heritage.Specs :: any)[id]
					local size = h.size / ValleyTemplate.SpotStudsPerMeter / 2
					-- Vestige allongé (ligne du vieux télésiège) : rectangle exact ; les autres : disque prudent.
					local d = if size.Y > 4 * size.X
						then rectDistance(p, Vector2.new(h.x, h.z) - size, Vector2.new(h.x, h.z) + size)
						else footprintDistance(p, h.x, h.z, h.size)
					True(d >= need, `{spot.id} / vestige {id} : {math.floor(d)} m`)
				end
			end
		end
	)

	test("hors du village, du sommet (replat, sentier), loin du Spawn et des entrées ; animaux espacés", function()
		local c = Wildlife.ClearanceMeters
		local village = ValleyTemplate.Village
		local plateau = Summit.Relief.PlateauMin
		local plateauMax = Summit.Relief.PlateauMax
		for _, spot in Wildlife.Spots do
			local p = spotPoint(spot)
			True(rectDistance(p, village.AreaMin, village.AreaMax) >= c.Village, `{spot.id} : hors du village`)
			True(rectDistance(p, plateau, plateauMax) >= c.Summit, `{spot.id} : loin du replat`)
			local trail = Summit.Trail
			for index = 1, #trail - 1 do
				True(segmentDistance(p, trail[index], trail[index + 1]) >= c.Summit, `{spot.id} : loin du sentier`)
			end
			for _, point in { ValleyTemplate.Spawn, ValleyTemplate.VisitorEntrance, ValleyTemplate.VisitorExit } do
				True((p - point).Magnitude >= c.Spawn, `{spot.id} : loin du Spawn et des entrées`)
			end
			for _, other in Wildlife.Spots do
				if other ~= spot then
					True((p - spotPoint(other)).Magnitude >= c.Animals, `{spot.id} / {other.id} espacés`)
				end
			end
		end
	end)
end
