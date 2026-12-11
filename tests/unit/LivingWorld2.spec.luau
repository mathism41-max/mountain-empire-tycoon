--!strict
-- LivingWorld2.spec : monde vivant 2 (2026-12-10, DEC-103) : chamois de la crête (Config/Chamois, Utilities/ChamoisRules) et enfant au forfait (Config/KidPass, Utilities/KidPassRules, Types/KidPass) : états et distances, fuite vers l'amont, pose de la crête, repli sans animation, cadence RARE et exclusions de l'enfant, approche jusqu'à 4 studs, vitesses des clips, contexte d'entrée KidPass, place de la crête hors des pistes et des bâtiments. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chamois = require(ReplicatedStorage.Shared.Config.Chamois)
local ChamoisRules = require(ReplicatedStorage.Shared.Utilities.ChamoisRules)
local CharacterRigs = require(ReplicatedStorage.Shared.Config.CharacterRigs)
local Features = require(ReplicatedStorage.Shared.Config.Features)
local Heritage = require(ReplicatedStorage.Shared.Config.Heritage)
local InputActions = require(ReplicatedStorage.Shared.Config.InputActions)
local KidPass = require(ReplicatedStorage.Shared.Config.KidPass)
local KidPassRules = require(ReplicatedStorage.Shared.Utilities.KidPassRules)
local Summit = require(ReplicatedStorage.Shared.Config.Summit)
local TestKit = require(script.Parent.TestKit)
local ValleyTemplate = require(ReplicatedStorage.Shared.Config.ValleyTemplate)
local Wildlife = require(ReplicatedStorage.Shared.Config.Wildlife)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

-- Crête : 43,41 × 15,36 studs (fiche §2) ; demi-diagonale en mètres (disque prudent).
local CREST_HALF_METERS = (Vector2.new(43.41, 15.36) / ValleyTemplate.SpotStudsPerMeter).Magnitude / 2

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

local function footprintDistance(p: Vector2, x: number, z: number, sizeStuds: Vector2): number
	local half = (sizeStuds / ValleyTemplate.SpotStudsPerMeter).Magnitude / 2
	return (p - Vector2.new(x, z)).Magnitude - half
end

local function input(distance: number, overrides: { [string]: any }?): ChamoisRules.Input
	local base: { [string]: any } = {
		distance = distance,
		running = false,
		reduced = false,
		elapsed = 0,
		allOut = false,
		returnDelay = 60,
	}
	for key, value in overrides or {} do
		base[key] = value
	end
	return base :: any
end

local function ctx(overrides: { [string]: any }?): KidPassRules.Context
	local base: { [string]: any } = {
		enabled = true,
		arrivalDone = true,
		sessionSeconds = 2000,
		now = 5000,
		nextAt = 4000,
		cinematic = false,
		arena = false,
		building = false,
		menu = false,
		riding = false,
		busy = false,
		inOwnValley = true,
		stillSeconds = 10,
		forced = false,
	}
	for key, value in overrides or {} do
		base[key] = value
	end
	return base :: any
end

-- Tangage (degrés, -180..180) d'une rotation autour de X : l'avant (-Z) monte de sin θ.
local function pitchDegrees(cf: CFrame): number
	local look = cf.LookVector
	return math.deg(math.atan2(look.Y, -look.Z))
end

return function(test: TestKit.TestFn)
	-- ===== Drapeaux et Config =====

	test("drapeaux Chamois et KidPass présents (monde vivant 2, approuvé par le créateur)", function()
		Equal(typeof(Features.Chamois), "boolean")
		Equal(typeof(Features.KidPass), "boolean")
		Equal(Features.Chamois, true, "Chamois allumé (Play à faire)")
		Equal(Features.KidPass, true, "KidPass allumé (Play à faire)")
	end)

	test("chamois : distances et vitesses de la consigne (35, 18, 120 studs ; 17,9 studs/s ; retour ~60 s)", function()
		Equal(Chamois.AlertStuds, 35)
		Equal(Chamois.FleeStuds, 18)
		Equal(Chamois.VanishStuds, 120)
		Near(Chamois.FleeSpeed, 17.9, 1e-6)
		Near(Chamois.FleeClipSpeed, 17.9, 1e-6, "fiche : Flee à vitesse 1")
		Equal(Chamois.ReturnSeconds, 60)
		Equal(Chamois.HerdSize, 4)
		True(Chamois.RunStuds > 20 and Chamois.RunStuds < 32, "entre la marche (20) et la course (32)")
		for name, id in Chamois.Clips :: { [string]: number } do
			True(id >= 0 and id % 1 == 0, `clip {name}`)
		end
	end)

	-- ===== États du groupe =====

	test("chamois : broute -> alerte (< 35) -> fuite (< 18, ou course à portée d'alerte)", function()
		Equal(ChamoisRules.Next("Graze", input(50)), "Graze")
		Equal(ChamoisRules.Next("Graze", input(34)), "Alert")
		Equal(ChamoisRules.Next("Graze", input(17)), "Flee")
		Equal(ChamoisRules.Next("Graze", input(30, { running = true })), "Flee", "le joueur court")
		Equal(ChamoisRules.Next("Graze", input(40, { running = true })), "Graze", "course trop loin")
		Equal(ChamoisRules.Next("Alert", input(17.9)), "Flee")
		Equal(ChamoisRules.Next("Alert", input(38)), "Alert", "hystérésis")
		Equal(ChamoisRules.Next("Alert", input(41)), "Graze")
		Equal(ChamoisRules.Next("Graze", input(0 / 0)), "Graze", "NaN : loin")
	end)

	test("chamois : « Réduire les mouvements » : alerte 1 s, effacement 0,6 s, aucun galop", function()
		Equal(ChamoisRules.Next("Alert", input(10, { reduced = true })), "Startle")
		Equal(ChamoisRules.Next("Startle", input(10, { reduced = true, elapsed = 0.5 })), "Startle")
		Equal(ChamoisRules.Next("Startle", input(10, { reduced = true, elapsed = 1 })), "Fade")
		Equal(ChamoisRules.Next("Fade", input(10, { reduced = true, elapsed = 0.3 })), "Fade")
		Equal(ChamoisRules.Next("Fade", input(10, { reduced = true, elapsed = 0.6 })), "Gone")
	end)

	test("chamois : fuite finie (tous disparus ou délai), retour ~60 s plus tard si le joueur est loin", function()
		Equal(ChamoisRules.Next("Flee", input(10, { elapsed = 3 })), "Flee")
		Equal(ChamoisRules.Next("Flee", input(10, { elapsed = 3, allOut = true })), "Gone")
		Equal(ChamoisRules.Next("Flee", input(10, { elapsed = Chamois.MaxFleeSeconds })), "Gone")
		Equal(ChamoisRules.Next("Gone", input(200, { elapsed = 30 })), "Gone", "trop tôt")
		Equal(ChamoisRules.Next("Gone", input(200, { elapsed = 61 })), "Graze")
		Equal(ChamoisRules.Next("Gone", input(30, { elapsed = 61 })), "Gone", "joueur sur la crête : pas de retour")
		for _, r in { 0, 0.5, 1, 0 / 0 } do
			local delay = ChamoisRules.ReturnDelay(r)
			True(delay >= 50 and delay <= 70, `retour {delay} s`)
		end
		True(ChamoisRules.IsRunning(32) and not ChamoisRules.IsRunning(20), "course / marche")
		Equal(ChamoisRules.IsRunning(0 / 0), false)
	end)

	test("chamois : fuite loin du joueur, tirée vers l'amont, jamais vers lui", function()
		local away = Vector2.new(1, 0)
		local uphill = Vector2.new(0, 1)
		local dir = ChamoisRules.FleeDirection(away, uphill, 0)
		Near(dir.Magnitude, 1, 1e-6)
		True(dir.X > 0 and dir.Y > 0, "loin et vers l'amont")
		local against = ChamoisRules.FleeDirection(away, Vector2.new(-1, 0), 0)
		True(against:Dot(away) >= 0.3 - 1e-6, "amont du côté du joueur : reste loin de lui")
		local spread = ChamoisRules.FleeDirection(away, Vector2.zero, math.rad(90))
		True(spread:Dot(away) >= 0.3 - 1e-6, "écart trop grand : ramené loin du joueur")
		Near(ChamoisRules.FleeDirection(Vector2.zero, Vector2.zero, 0).Magnitude, 1, 1e-6, "cas nul")
		local up = ChamoisRules.Uphill(Vector3.new(0.5, 0.8, 0).Unit)
		True(up.X < -0.99, "la normale penche vers l'aval (+X) : amont vers -X")
		Equal(ChamoisRules.Uphill(Vector3.yAxis), Vector2.zero, "à plat : pas d'amont")
	end)

	test("chamois : crête posée sur la pente (inclinaison bornée, enfoncement borné)", function()
		local tilt, sink = ChamoisRules.CrestFit(Vector3.yAxis)
		Near(tilt, 0, 1e-6)
		Near(sink, Chamois.CrestBaseSinkStuds, 1e-6)
		local steep = Vector3.new(math.sin(math.rad(30)), math.cos(math.rad(30)), 0)
		local tilt2, sink2 = ChamoisRules.CrestFit(steep)
		Near(math.deg(tilt2), Chamois.CrestMaxTiltDegrees, 1e-4)
		True(sink2 > Chamois.CrestBaseSinkStuds and sink2 <= Chamois.CrestMaxSinkStuds, `enfoncement {sink2}`)
		local gentle = Vector3.new(math.sin(math.rad(8)), math.cos(math.rad(8)), 0)
		local tilt3, sink3 = ChamoisRules.CrestFit(gentle)
		Near(math.deg(tilt3), 8, 1e-4, "pente douce suivie entièrement")
		Near(sink3, Chamois.CrestBaseSinkStuds, 1e-6)
	end)

	test("chamois : repli sans animation (fiche §1.4) : broute, alerte, bond de fuite", function()
		local graze = ChamoisRules.Pose("Graze", 3, 0) -- hors des coups de dents (0,5 ; 1,2 ; 1,9 s)
		Near(pitchDegrees(graze.HeadJoint), Chamois.Poses.GrazeHead, 0.01, "tête")
		True(
			math.abs(pitchDegrees(graze.NeckJoint) - Chamois.Poses.GrazeNeck) <= Chamois.Poses.GrazeNeckSway + 1e-3,
			"cou"
		)
		local bite = ChamoisRules.Pose("Graze", 0.65, 0)
		True(pitchDegrees(bite.HeadJoint) < Chamois.Poses.GrazeHead - 1, "coup de dents : la tête descend")
		local alert = ChamoisRules.Pose("Alert", 0, 0)
		Near(pitchDegrees(alert.NeckJoint), Chamois.Poses.AlertNeck, 0.01)
		Near(pitchDegrees(alert.RootJoint), Chamois.Poses.AlertRoot, 0.01)
		local mid = ChamoisRules.Pose("Flee", Chamois.Poses.FleeCycle / 2, 0)
		Near(mid.RootJoint.Position.Y, Chamois.Poses.FleeHop, 1e-4, "haut du bond")
		local start = ChamoisRules.Pose("Flee", 0, 0)
		Near(start.RootJoint.Position.Y, 0, 1e-6, "au sol au début du cycle")
		for _, name in { "RootJoint", "NeckJoint", "HeadJoint", "FrontJoint", "HipJoint", "HockJoint" } do
			True(graze[name] ~= nil and alert[name] ~= nil and mid[name] ~= nil, `articulation {name}`)
		end
	end)

	test("chamois : sabots du bond (arrière au début, avant à 46 %), aucun en double", function()
		local events = ChamoisRules.HoofEvents(0, Chamois.Poses.FleeCycle)
		Equal(#events, 2)
		Equal(events[1], "Front")
		Equal(events[2], "Hind")
		Equal(#ChamoisRules.HoofEvents(0.1, 0.2), 0)
		Equal(#ChamoisRules.HoofEvents(0.5, 0.4), 0, "temps qui recule")
		Equal(#ChamoisRules.HoofEvents(0 / 0, 1), 2, "NaN : depuis 0")
		True(#ChamoisRules.HoofEvents(0, 1000) <= 10, "grand saut de temps : borné")
	end)

	test("chamois : coût (animé à 120 studs, posé à 420, poudre seulement en Full)", function()
		True(ChamoisRules.ShouldAnimate(500, 100))
		True(ChamoisRules.ShouldAnimate(100, nil))
		Equal(ChamoisRules.ShouldAnimate(130, 130), false)
		True(ChamoisRules.ShouldBePresent(false, 400))
		Equal(ChamoisRules.ShouldBePresent(false, 450), false)
		True(ChamoisRules.ShouldBePresent(true, 450), "hystérésis")
		Equal(ChamoisRules.ShouldBePresent(true, 500), false)
		Equal(ChamoisRules.PuffCount("Full"), Chamois.PuffFull)
		Equal(ChamoisRules.PuffCount("Reduced"), 0, "qualité basse")
		Equal(ChamoisRules.PuffCount("Off"), 0)
		Near(ChamoisRules.Approach(9, 0), 0, 1e-9)
		True(ChamoisRules.Approach(9, 1) > 0.99)
	end)

	test(
		"crête : CHAQUE candidat sur un flanc, hors des pistes, remontées, emplacements, vestiges, village, sommet, Spawn",
		function()
			local c = Wildlife.ClearanceMeters
			local ids: { [string]: boolean } = {}
			for _, crest in Chamois.Crests do
				local tag = crest.id
				True(ids[tag] == nil, `identifiant unique {tag}`)
				ids[tag] = true
				local p = Vector2.new(crest.x, crest.z)
				True(math.abs(p.X) + CREST_HALF_METERS <= ValleyTemplate.BoundsMax.X, `{tag} : dans la largeur`)
				local zones = ValleyTemplate.ProtectedDistanceMeters(p.X, p.Y)
				True(zones - CREST_HALF_METERS >= c.Zones, `{tag} : zones protégées {zones} m`)
				for _, place in ValleyTemplate.EmplacementList do
					local d = footprintDistance(p, place.x, place.z, place.size) - CREST_HALF_METERS
					True(d >= c.Spots, `{tag} : emplacement {place.id} {math.floor(d)} m`)
				end
				for _, id in Heritage.Order do
					local h = (Heritage.Specs :: any)[id]
					local size = h.size / ValleyTemplate.SpotStudsPerMeter / 2
					local d = if size.Y > 4 * size.X
						then rectDistance(p, Vector2.new(h.x, h.z) - size, Vector2.new(h.x, h.z) + size)
						else footprintDistance(p, h.x, h.z, h.size)
					True(d - CREST_HALF_METERS >= c.Spots, `{tag} : vestige {id} {math.floor(d)} m`)
				end
				local village = ValleyTemplate.Village
				True(
					rectDistance(p, village.AreaMin, village.AreaMax) >= c.Village + CREST_HALF_METERS,
					`{tag} : village`
				)
				True(
					rectDistance(p, Summit.Relief.PlateauMin, Summit.Relief.PlateauMax) >= c.Summit + CREST_HALF_METERS,
					`{tag} : replat du sommet`
				)
				local trail = Summit.Trail
				for index = 1, #trail - 1 do
					True(
						segmentDistance(p, trail[index], trail[index + 1]) >= c.Summit + CREST_HALF_METERS,
						`{tag} : sentier`
					)
				end
				for _, point in { ValleyTemplate.Spawn, ValleyTemplate.VisitorEntrance, ValleyTemplate.VisitorExit } do
					True((p - point).Magnitude >= c.Spawn, `{tag} : Spawn et entrées`)
				end
				for _, alley in ValleyTemplate.Alleys do
					True(
						segmentDistance(p, alley.a, alley.b) >= c.Zones + CREST_HALF_METERS,
						`{tag} : allée {alley.id}`
					)
				end
				for _, spot in Wildlife.Spots do
					local d = (p - Vector2.new(spot.x, spot.z)).Magnitude
					True(d >= c.Animals + CREST_HALF_METERS, `{tag} : animal {spot.id} {math.floor(d)} m`)
				end
				-- Vue depuis la station : 60 à 150 studs (à plat) du front de neige.
				local station = ChamoisRules.StationDistanceStuds(p.X, p.Y)
				True(
					station >= Chamois.StationMinStuds and station <= Chamois.StationMaxStuds,
					`{tag} : {math.floor(station)} studs du front de neige`
				)
			end
		end
	)

	test("crête : au moins un candidat assez plat sur le relief du gabarit (bruit compris)", function()
		local s = ValleyTemplate.SpotStudsPerMeter
		local height = ValleyTemplate.HeightFn(s)
		local passed = 0
		local notes: { string } = {}
		for _, crest in Chamois.Crests do
			local yaw = math.rad(crest.rot * 15)
			local along = Vector2.new(math.cos(yaw), -math.sin(yaw)) -- axe X de la crête (RightVector)
			local across = Vector2.new(math.sin(yaw), math.cos(yaw)) -- axe Z de la crête
			local center = Vector2.new(crest.x * s, crest.z * s)
			local function at(p: Vector2): number?
				return height(p)
			end
			local hx = ((at(center + Vector2.new(1, 0)) or 0) - (at(center - Vector2.new(1, 0)) or 0)) / 2
			local hz = ((at(center + Vector2.new(0, 1)) or 0) - (at(center - Vector2.new(0, 1)) or 0)) / 2
			local normal = Vector3.new(-hx, 1, -hz).Unit
			local reason = ChamoisRules.SiteCheck({
				center = at(center),
				normalY = normal.Y,
				ends = {
					at(center + along * Chamois.CrestHalfLengthStuds),
					at(center - along * Chamois.CrestHalfLengthStuds),
					at(center + across * Chamois.CrestHalfWidthStuds),
					at(center - across * Chamois.CrestHalfWidthStuds),
				},
				water = false,
				blocked = false,
				trees = 0,
				view = true,
			})
			table.insert(notes, `{crest.id}:{reason or "ok"}({math.floor(math.deg(math.acos(normal.Y)))}°)`)
			if reason == nil then
				passed += 1
			end
		end
		print(`[LivingWorld2] crêtes sur le relief du gabarit : {table.concat(notes, " ")}`)
		True(passed >= 1, `aucun candidat assez plat : {table.concat(notes, " ")}`)
	end)

	test("crête : contrôle d'un emplacement (sol, eau, pièce, pente, bosse, sapins, vue)", function()
		local flat = {
			center = 100,
			normalY = 1,
			ends = { 100, 100, 100, 100 } :: { number? },
			water = false,
			blocked = false,
			trees = 0,
			view = true,
		}
		-- `{ center = nil }` est une table vide en Luau : NIL marque un champ à retirer.
		local NIL = newproxy(false)
		local function with(overrides: { [string]: any }): ChamoisRules.SiteSample
			local copy = table.clone(flat) :: any
			for key, value in overrides do
				copy[key] = if value == NIL then nil else value
			end
			return copy
		end
		Equal(ChamoisRules.SiteCheck(flat), nil, "plat, libre, visible")
		Equal(ChamoisRules.SiteCheck(with({ view = NIL })), nil, "vue non mesurée : pas un refus")
		Equal(ChamoisRules.SiteCheck(with({ center = NIL })), "NoGround", "terrain pas chargé : attendre")
		Equal(ChamoisRules.SiteCheck(with({ center = 0 / 0 })), "NoGround")
		Equal(ChamoisRules.SiteCheck(with({ ends = { 100, 100, nil, 100 } })), "NoGround")
		Equal(ChamoisRules.SiteCheck(with({ ends = { 100, 100 } })), "NoGround", "mesures incomplètes")
		Equal(ChamoisRules.SiteCheck(with({ water = true })), "Water")
		Equal(ChamoisRules.SiteCheck(with({ blocked = true })), "Blocked")
		local maxSlope = math.rad(Chamois.CrestMaxSlopeDegrees)
		Equal(ChamoisRules.SiteCheck(with({ normalY = math.cos(maxSlope + 0.05) })), "Steep", "normale trop penchée")
		Equal(ChamoisRules.SiteCheck(with({ normalY = math.cos(maxSlope - 0.05) })), nil, "juste sous la limite")
		-- En travers : bords à ±7,7 studs ; 20 studs d'écart = 52° : trop raide.
		Equal(ChamoisRules.SiteCheck(with({ ends = { 100, 100, 110, 90 } })), "Steep")
		-- En long : 43,4 studs ; 30 studs d'écart = 35° : trop raide.
		Equal(ChamoisRules.SiteCheck(with({ ends = { 115, 85, 100, 100 } })), "Steep")
		-- Creux sous le centre (bouts à +5) : bosse > CrestMaxBumpStuds.
		Equal(ChamoisRules.SiteCheck(with({ ends = { 105, 105, 100, 100 } })), "Uneven")
		Equal(ChamoisRules.SiteCheck(with({ trees = 1 })), "Trees")
		Equal(ChamoisRules.SiteCheck(with({ view = false })), "Hidden")
		-- Ordre : eau avant pente, pente avant sapins.
		Equal(ChamoisRules.SiteCheck(with({ water = true, trees = 3, view = false })), "Water")
		Equal(ChamoisRules.SiteCheck(with({ ends = { 100, 100, 110, 90 }, trees = 2 })), "Steep")
		-- Limite de pente cohérente avec la pose : 12° suivis + enfoncement au plus CrestMaxSinkStuds.
		local reach = Chamois.CrestMaxTiltDegrees
			+ math.deg(
				math.atan((Chamois.CrestMaxSinkStuds - Chamois.CrestBaseSinkStuds) / Chamois.CrestHalfWidthStuds)
			)
		True(Chamois.CrestMaxSlopeDegrees <= reach + 1e-6, `pente max {Chamois.CrestMaxSlopeDegrees}° <= {reach}°`)
	end)

	test("crête : emprise, front de neige le plus proche, distance à plat", function()
		True(ChamoisRules.InFootprint(0, 0, 0))
		True(ChamoisRules.InFootprint(Chamois.CrestHalfLengthStuds, Chamois.CrestHalfWidthStuds, 0), "bord compris")
		Equal(ChamoisRules.InFootprint(Chamois.CrestHalfLengthStuds + 1, 0, 0), false)
		True(ChamoisRules.InFootprint(Chamois.CrestHalfLengthStuds + 1, 0), "marge par défaut (ObstacleMarginStuds)")
		Equal(ChamoisRules.InFootprint(0, Chamois.CrestHalfWidthStuds + Chamois.ObstacleMarginStuds + 0.1), false)
		Equal(ChamoisRules.InFootprint(0 / 0, 0), false, "NaN : dehors")
		local s = ValleyTemplate.SpotStudsPerMeter
		Near(ChamoisRules.StationDistanceStuds(0, -50), 0, 1e-9, "dans le front de neige")
		Near(ChamoisRules.StationDistanceStuds(0, 37), 40 * s, 1e-6, "40 m au-dessus du bord (z = -3)")
		Near(ChamoisRules.StationDistanceStuds(180, -50), 30 * s, 1e-6, "30 m à droite (x = 150)")
		local p = ChamoisRules.StationPoint(128, 55)
		Near(p.X, 128, 1e-9)
		Near(p.Y, -3, 1e-9)
	end)

	-- ===== Enfant au forfait =====

	test("enfant : RARE : 1re fois entre 10 et 15 min, puis au plus une fois toutes les 10 à 15 min", function()
		for _, r in { 0, 0.3, 1, 0 / 0 } do
			local first = KidPassRules.FirstAt(100, r)
			True(first >= 100 + 600 and first <= 100 + 900, `1re apparition {first}`)
			local nextAt = KidPassRules.NextAt(1000, r)
			True(nextAt >= 1600 and nextAt <= 1900, `suivante {nextAt}`)
		end
		-- Une heure de session, tirages au plus tôt : 5 apparitions au plus, aucune avant 10 min.
		local t = KidPassRules.FirstAt(0, 0)
		local count = 0
		while t < 3600 do
			True(t >= 600, "jamais dans les 10 premières minutes")
			count += 1
			t = KidPassRules.NextAt(t, 0)
		end
		True(count <= 5, `{count} apparitions en une heure`)
		True(KidPass.FirstMinSeconds >= 600)
	end)

	test(
		"enfant : jamais pendant une cinématique, l'arène, la construction, un menu, une remontée, une aide",
		function()
			Equal(KidPassRules.BlockReason(ctx()), nil, "tout est réuni")
			Equal(KidPassRules.BlockReason(ctx({ enabled = false })), "Disabled")
			Equal(KidPassRules.BlockReason(ctx({ cinematic = true })), "Cinematic")
			Equal(KidPassRules.BlockReason(ctx({ arena = true })), "Arena")
			Equal(KidPassRules.BlockReason(ctx({ building = true })), "Building")
			Equal(KidPassRules.BlockReason(ctx({ menu = true })), "Menu")
			Equal(KidPassRules.BlockReason(ctx({ riding = true })), "Riding")
			Equal(KidPassRules.BlockReason(ctx({ busy = true })), "Busy")
			Equal(KidPassRules.BlockReason(ctx({ arrivalDone = false })), "Arrival")
			Equal(KidPassRules.BlockReason(ctx({ inOwnValley = false })), "Valley")
			Equal(KidPassRules.BlockReason(ctx({ sessionSeconds = 599 })), "TooEarly")
			Equal(KidPassRules.BlockReason(ctx({ nextAt = 6000 })), "Cadence")
			Equal(KidPassRules.BlockReason(ctx({ stillSeconds = 1 })), "Moving")
			Equal(KidPassRules.BlockReason(ctx({ sessionSeconds = 0 / 0 })), "TooEarly", "NaN")
		end
	)

	test(
		"enfant : « Spawn » de Studio ignore la cadence, pas les exclusions ; une scène s'arrête sur exclusion",
		function()
			Equal(
				KidPassRules.BlockReason(
					ctx({ forced = true, sessionSeconds = 0, nextAt = math.huge, stillSeconds = 0 })
				),
				nil
			)
			Equal(
				KidPassRules.BlockReason(
					ctx({ forced = true, sessionSeconds = 0, nextAt = math.huge, cinematic = true })
				),
				"Cinematic"
			)
			Equal(KidPassRules.AbortReason(ctx()), nil)
			Equal(KidPassRules.AbortReason(ctx({ menu = true })), "Menu")
			Equal(KidPassRules.AbortReason(ctx({ sessionSeconds = 0, stillSeconds = 0 })), nil, "scène en cours")
		end
	)

	test("enfant : approche jusqu'à 4 studs exactement, jamais plus près", function()
		local kid = Vector2.new(0, 0)
		local target = Vector2.new(30, 0)
		local step = KidPassRules.Step(kid, target, KidPass.RunSpeed, 1)
		Near(step.position.X, KidPass.RunSpeed, 1e-6)
		Equal(step.arrived, false)
		local last = KidPassRules.Step(Vector2.new(25, 0), target, KidPass.RunSpeed, 1)
		Near((target - last.position).Magnitude, KidPass.StopStuds, 1e-6)
		Equal(last.arrived, true)
		local close = KidPassRules.Step(Vector2.new(28, 0), target, KidPass.RunSpeed, 1)
		Near(close.position.X, 28, 1e-6, "déjà à moins de 4 studs : ne bouge pas")
		Equal(close.arrived, true)
		local nan = KidPassRules.Step(kid, target, 0 / 0, 1)
		Near(nan.position.X, 0, 1e-6)
	end)

	test("enfant : vitesses (RunEager ~1 pour 3,7 studs/s ; repli Run ralenti), forfait à l'échelle 0,75", function()
		Near(KidPass.RunSpeed, 3.7, 1e-6)
		Near(KidPass.RigScale, 0.75, 1e-6)
		Near(CharacterRigs.Named.Child.scale or 1, KidPass.RigScale, 1e-6, "gabarit Child réutilisé")
		Near(KidPassRules.ClipSpeed(3.7, KidPass.RunEagerClipSpeed, KidPass.LegScale), 0.997, 0.01)
		local run = KidPassRules.ClipSpeed(3.7, CharacterRigs.RunClipSpeed, KidPass.LegScale)
		True(run > 0.5 and run < 0.7, `Run ralenti {run}`)
		Equal(KidPassRules.ClipSpeed(3.7, 0, 1), 1, "clip sans vitesse")
		local offset = CFrame.new(0, -0.02, 0) * CFrame.Angles(math.pi, 0, 0)
		local scaled = KidPassRules.ScaledOffset(offset, 0.75)
		Near(scaled.Position.Y, -0.015, 1e-9)
		True(scaled.UpVector:FuzzyEq(offset.UpVector, 1e-6), "rotation gardée")
	end)

	test("enfant : apparition au bord du regard, à 24-30 studs ; prénom et date bornés ; vallée", function()
		local p = KidPassRules.SpawnPoint(Vector2.zero, Vector2.new(0, -1), 40, 26)
		Near(p.Magnitude, 26, 1e-4) -- Vector2 en simple précision
		local angle = math.deg(math.acos(p.Unit:Dot(Vector2.new(0, -1))))
		Near(angle, 40, 1e-4)
		for try = 1, 4 do
			local a = KidPassRules.SpawnAngle(try, 0.5)
			True(math.abs(a) >= KidPass.SpawnMinAngle and math.abs(a) <= KidPass.SpawnMaxAngle)
			Equal(a > 0, try % 2 == 1, "côtés alternés")
		end
		Equal(KidPassRules.PickName({ "A", "B" }, 0), "A")
		Equal(KidPassRules.PickName({ "A", "B" }, 1), "B")
		Equal(KidPassRules.PickName({}, 0.5), "?")
		local data = KidPassRules.PassData("", "Mathilde", { day = 40, month = 0, year = 2026 })
		Equal(data.kidName, "?")
		Equal(data.day, 31)
		Equal(data.month, 1)
		Equal(data.ownerName, "Mathilde")
		local min, max = ValleyTemplate.BoundsMin, ValleyTemplate.BoundsMax
		True(KidPassRules.InValley(Vector2.new(0, 0), min, max, ValleyTemplate.Village.AreaMin.Y))
		True(KidPassRules.InValley(Vector2.new(0, -300), min, max, ValleyTemplate.Village.AreaMin.Y), "village")
		Equal(KidPassRules.InValley(Vector2.new(260, 0), min, max, ValleyTemplate.Village.AreaMin.Y), false)
		Equal(KidPassRules.InValley(Vector2.new(0 / 0, 0), min, max, ValleyTemplate.Village.AreaMin.Y), false)
	end)

	test("enfant : contexte KidPass (Carré / E, Sink, au-dessus d'Interact, inactif au départ)", function()
		local contexts: { [string]: InputActions.ContextSpec } = {}
		for _, context in InputActions.Contexts do
			contexts[context.name] = context
		end
		local kid, heritage, inspect, interact =
			contexts.KidPass, contexts.Heritage, contexts.Inspect, contexts.Interact
		assert(kid and heritage and inspect and interact, "contextes")
		Equal(kid.enabledAtStart, false)
		Equal(kid.sink, true)
		-- Play du 2026-12-10 : un contexte Interact allumé sans invite visible prenait Carré / E (1 600 > 1 520).
		True(kid.priority > interact.priority, "au-dessus d'Interact")
		True(kid.priority > heritage.priority and kid.priority > inspect.priority, "au-dessus de Heritage et Inspect")
		local keys: { [string]: boolean } = {}
		for _, action in kid.actions do
			Equal(action.name, "KidPassInspect")
			for _, binding in action.bindings do
				keys[`{binding.device}:{binding.key}`] = true
			end
		end
		True(keys["Gamepad:ButtonX"] and keys["KeyboardMouse:E"], "Carré / E")
		for _, context in InputActions.Contexts do
			if context.name ~= "KidPass" then
				True(context.priority ~= kid.priority, `priorité unique ({context.name})`)
			end
		end
	end)

	-- ===== Correctifs du Play du 2026-12-10 (enfant au forfait) =====

	test("enfant : invite retenue seulement par une invite VISIBLE (Interact, vestige, Inspecter, skis)", function()
		local none = { interact = false, heritage = false, inspect = false, ski = false }
		Equal(KidPassRules.PromptBlocker(none), nil, "aucune invite à l'écran : celle de l'enfant")
		Equal(
			KidPassRules.PromptBlocker({ interact = true, heritage = false, inspect = false, ski = false }),
			"Interact"
		)
		Equal(
			KidPassRules.PromptBlocker({ interact = false, heritage = true, inspect = false, ski = false }),
			"Heritage"
		)
		Equal(
			KidPassRules.PromptBlocker({ interact = false, heritage = false, inspect = true, ski = false }),
			"Inspect"
		)
		Equal(KidPassRules.PromptBlocker({ interact = false, heritage = false, inspect = false, ski = true }), "Ski")
		Equal(KidPassRules.PromptBlocker({ interact = true, heritage = true, inspect = true, ski = true }), "Interact")
	end)

	test("enfant : repli de ShowPass : bras levé au-dessus de l'horizontale, vers l'avant et l'extérieur", function()
		local down = Vector3.new(0, -1, 0)
		local s0, e0 = KidPassRules.ArmTransforms(0)
		True(s0:FuzzyEq(CFrame.identity, 1e-6) and e0:FuzzyEq(CFrame.identity, 1e-6), "repos : identité")
		local shoulder, elbow = KidPassRules.ArmTransforms(1)
		local upper = shoulder:VectorToWorldSpace(down)
		local fore = (shoulder * elbow):VectorToWorldSpace(down)
		True(upper.Y > 0, `bras au-dessus de l'horizontale ({upper.Y})`)
		True(upper.Z < -0.8, "bras vers l'avant (-Z)")
		True(fore.Y > 0.5, `avant-bras levé : main à hauteur de tête ({fore.Y})`)
		True(fore.Z < 0, "avant-bras vers l'avant")
		True(fore.X > 0, "main écartée vers l'extérieur (+X) : le visage reste visible")
		local half = KidPassRules.ArmTransforms(0.5):VectorToWorldSpace(down)
		True(half.Y < upper.Y, "mélange progressif")
		local sNan = KidPassRules.ArmTransforms(0 / 0)
		True(sNan:FuzzyEq(CFrame.identity, 1e-6), "NaN : repos")
		True(KidPass.FallbackShoulder >= 90, "épaule au moins à l'horizontale")
	end)

	test("enfant : forfait tenu face à la caméra (face imprimable vers elle, texte droit, devant la main)", function()
		local hand = Vector3.new(10, 3, 5)
		local viewer = Vector3.new(10, 9, 20) -- caméra derrière le joueur, plus haute
		local direction = KidPassRules.ViewerDirection(hand, viewer)
		Near(direction.Magnitude, 1, 1e-4)
		local tilt = math.deg(math.asin(direction.Y))
		True(tilt > 0 and tilt <= KidPass.PassMaxTilt + 1e-3, `inclinaison bornée ({tilt})`)
		True(direction.Z > 0.7, "vers la caméra")
		-- Face imprimable -Z (fiche) ou +Z (finition « Back ») : les deux finissent tournées vers la caméra.
		for _, normal in { Vector3.new(0, 0, -1), Vector3.new(0, 0, 1), Vector3.new(1, 0, 0) } do
			local center = Vector3.new(0, 0.32, 0)
			local pivot = KidPassRules.HeldPivot(hand, viewer, normal, Vector3.yAxis, center)
			local worldNormal = pivot:VectorToWorldSpace(normal)
			True(worldNormal:Dot(direction) > 0.999, `normale {normal} vers la caméra`)
			local worldUp = pivot:VectorToWorldSpace(Vector3.yAxis)
			True(worldUp.Y > 0.8, "texte droit (haut de la carte vers le haut)")
			Near(worldUp:Dot(worldNormal), 0, 1e-4, "haut perpendiculaire à la face")
			local cardCenter = pivot:PointToWorldSpace(center)
			local expected = hand + direction * KidPass.PassForward + Vector3.yAxis * KidPass.PassLift
			Near((cardCenter - expected).Magnitude, 0, 1e-3, "centre de la carte devant la main")
		end
		-- Caméra juste au-dessus : direction à plat de repli, jamais NaN.
		local straight = KidPassRules.ViewerDirection(hand, hand + Vector3.new(0, 5, 0))
		True(straight == straight and math.abs(straight.Magnitude - 1) < 1e-4, "repli sans NaN")
		local degenerate = KidPassRules.ViewerRotation(Vector3.yAxis, Vector3.yAxis, Vector3.new(0, 0, 1))
		True(degenerate:VectorToWorldSpace(Vector3.yAxis):Dot(Vector3.new(0, 0, 1)) > 0.999, "haut parallèle : repli")
		True(KidPass.PassScale >= 1, "forfait à la taille de la fiche (0,75 illisible à 6 studs)")
		Equal(KidPass.PassFaceViewer, true)
	end)

	test("enfant : commande Spawn gardée après un échec (NoSpot), abandonnée après ForcedSeconds", function()
		Equal(KidPassRules.KeepForced(nil, 10, "NoSpot"), false, "pas de demande")
		Equal(KidPassRules.KeepForced(100, 101, nil), false, "réussie : terminée")
		Equal(KidPassRules.KeepForced(100, 101, "NoSpot"), true, "NoSpot : on réessaie (Play : demande perdue)")
		Equal(KidPassRules.KeepForced(100, 100 + KidPass.ForcedSeconds - 0.5, "Valley"), true)
		Equal(KidPassRules.KeepForced(100, 100 + KidPass.ForcedSeconds, "NoSpot"), false, "délai écoulé")
		Equal(KidPassRules.KeepForced(100, 0 / 0, "NoSpot"), false, "NaN : abandon")
	end)

	test(
		"enfant : forfait à l'échelle du GABARIT (ScaleTo absolu ; Play : carte 0,27 × 0,18 au lieu de 0,98 × 0,64)",
		function()
			-- Gabarit importé : FinishImport l'a porté à 1 / 0,28 ; la carte y mesure 0,98 × 0,64 (fiche §3.2).
			local imported = 1 / 0.28
			local cardAtScaleOne = Vector2.new(0.98, 0.64) * 0.28 -- taille d'origine (échelle 1) : 0,2744 × 0,1792
			local scale = KidPassRules.PassScaleFor(imported, KidPass.PassScale)
			local card = cardAtScaleOne * scale
			Near(card.X, 0.98 * KidPass.PassScale, 1e-3, "largeur de la carte")
			Near(card.Y, 0.64 * KidPass.PassScale, 1e-3, "hauteur de la carte")
			True(card.X > 0.9, `jamais le badge de 0,27 stud du Play ({card.X})`)
			Near(KidPassRules.PassScaleFor(1, 0.75), 0.75, 1e-9, "gabarit non mis à l'échelle : facteur seul")
			Near(KidPassRules.PassScaleFor(0 / 0, 1), 1, 1e-9, "échelle illisible : 1")
			Near(KidPassRules.PassScaleFor(-2, 0), 1, 1e-9, "valeurs négatives ou nulles : 1")
			Near(KidPassRules.PassScaleFor(imported, 0 / 0), imported, 1e-9, "facteur NaN : échelle du gabarit")
		end
	)

	test(
		"enfant : pose « Montre » du repli écrite en entier (bras levé, buste qui respire, jambes au repos)",
		function()
			local run = CFrame.Angles(math.rad(-35), math.rad(10), 0) -- pose de course figée à l'arrêt
			local shoulderT, elbowT = KidPassRules.ArmTransforms(1)
			True(KidPassRules.ShowPose(run, "Shoulder", 0, 0):FuzzyEq(run, 1e-6), "début : pose de course")
			True(KidPassRules.ShowPose(run, "Shoulder", 1, 0):FuzzyEq(shoulderT, 1e-6), "fin : épaule levée")
			True(KidPassRules.ShowPose(run, "Elbow", 1, 0):FuzzyEq(elbowT, 1e-6), "fin : coude plié")
			True(KidPassRules.ShowPose(run, "Other", 1, 0):FuzzyEq(CFrame.identity, 1e-6), "fin : jambes au repos")
			local breath = math.rad(1.5)
			True(KidPassRules.ShowPose(run, "Waist", 1, breath):FuzzyEq(CFrame.Angles(breath, 0, 0), 1e-6), "buste")
			-- Le bras monte vraiment : angle entre le bras (vers le bas au repos) et le buste, mesuré comme le Dump.
			local down = Vector3.new(0, -1, 0)
			local function armAngle(blend: number): number
				local arm = KidPassRules.ShowPose(CFrame.identity, "Shoulder", blend, 0):VectorToWorldSpace(down)
				return math.deg(math.acos(math.clamp(arm:Dot(down), -1, 1)))
			end
			Near(armAngle(0), 0, 1e-3, "repos")
			True(armAngle(1) >= 90, `levé au-dessus de l'horizontale ({armAngle(1)}°)`)
			True(armAngle(0.5) > 0 and armAngle(0.5) < armAngle(1), "mélange progressif")
			local nan = KidPassRules.ShowPose(run, "Shoulder", 0 / 0, 0)
			True(nan:FuzzyEq(run, 1e-6), "NaN : pose de départ")
			Equal(KidPassRules.Breath(1.3, true), 0, "Réduire les mouvements : aucun souffle")
			True(math.abs(KidPassRules.Breath(1.3, false)) <= math.rad(KidPass.BreathDegrees) + 1e-9, "souffle borné")
			Equal(KidPassRules.Breath(0 / 0, false), 0, "NaN : 0")
			True(KidPass.FallbackPoseRate > 0 and KidPass.DiagAfterSeconds > 0, "Config")
			True(KidPass.Look.mittens ~= KidPass.Look.jacket, "moufles distinctes de la veste")
		end
	)

	test("enfant : messages [KidPass] d'apparition (échec annoncé une fois par raison, reprise)", function()
		Equal(KidPassRules.SpawnLog(nil, nil), nil, "réussite sans échec : rien")
		Equal(KidPassRules.SpawnLog(nil, "NoSpot"), "Fail")
		Equal(KidPassRules.SpawnLog("NoSpot", "NoSpot"), nil, "même raison : pas de répétition")
		Equal(KidPassRules.SpawnLog("NoSpot", "NoTemplate"), "Fail", "nouvelle raison")
		Equal(KidPassRules.SpawnLog("NoSpot", nil), "Resume")
	end)

	-- ===== Finitions du 2026-12-11 =====

	test("enfant : tenue de ski (casque bleu, masque relevé, tour de cou), désactivable par Look.skiGear", function()
		local look = KidPass.Look
		Equal(look.skiGear, true, "tenue allumée")
		local head = Vector3.new(0.9, 0.9, 0.9) -- tête du gabarit Child (ordre de grandeur)
		local torso = Vector3.new(1.5, 1.2, 0.75)
		local parts = KidPassRules.GearParts(head, torso, look)
		local byName: { [string]: KidPassRules.GearPart } = {}
		for _, part in parts do
			byName[part.name] = part
			True(part.size.X > 0 and part.size.Y > 0 and part.size.Z > 0, `{part.name} : taille`)
			True(part.size.Magnitude < 3 * head.Magnitude, `{part.name} : à l'échelle de la tête`)
		end
		local helmet, frame, lens, strap, collar =
			byName.Helmet, byName.GoggleFrame, byName.GoggleLens, byName.GoggleStrap, byName.Collar
		assert(helmet and frame and lens and strap and collar, "cinq pièces")
		Equal(#parts, 5)
		Equal(helmet.color, look.helmet, "casque bleu")
		Equal(lens.color, look.goggleLens)
		Equal(collar.color, look.collar)
		Equal(helmet.attach, "Head")
		Equal(collar.attach, "UpperTorso")
		-- Casque : plus large que la tête, centré au-dessus du milieu ; bord AVANT au-dessus du milieu du visage.
		True(helmet.size.X > head.X and helmet.size.Z > head.Z, "coque autour de la tête")
		local c, half = helmet.offset.Position, helmet.size / 2
		local dz = (-head.Z / 2 - c.Z) / half.Z
		local frontLow = c.Y - half.Y * math.sqrt(math.max(0, 1 - dz * dz))
		True(frontLow > 0, `bord avant du casque au-dessus du milieu du visage ({frontLow})`)
		-- Masque : devant le front (au-dessus du milieu de la tête), devant la coque, tourné vers l'avant et le haut.
		local f = frame.offset
		True(f.Position.Y > 0.25 * head.Y, "masque relevé sur le casque, pas sur les yeux")
		True(f.Position.Z < -head.Z / 2, "masque devant le visage")
		local facing = f:VectorToWorldSpace(Vector3.new(0, 0, -1))
		True(facing.Z < -0.8 and facing.Y > 0.2, "verre tourné vers l'avant, un peu vers le haut")
		True(lens.offset.Position.Z < f.Position.Z, "verre devant la monture")
		True(lens.reflectance > 0, "verre miroir")
		-- Tour de cou : sur le haut du buste, axe vertical (Cylinder : axe X de la Part).
		True(collar.offset.Position.Y >= torso.Y / 2, "sur le haut du buste")
		True(collar.offset:VectorToWorldSpace(Vector3.xAxis).Y > 0.99, "axe vertical")
		Equal(collar.shape, "Cylinder")
		-- Désactivable, et rien sans tailles valides.
		local off = table.clone(look) :: any
		off.skiGear = false
		Equal(#KidPassRules.GearParts(head, torso, off), 0, "Look.skiGear = false : tenue d'avant")
		Equal(#KidPassRules.GearParts(nil, torso, look), 0, "pas de tête")
		Equal(#KidPassRules.GearParts(Vector3.new(0 / 0, 1, 1), torso, look), 0, "NaN")
		-- À l'échelle : tête deux fois plus grande, pièces deux fois plus grandes.
		local big = KidPassRules.GearParts(head * 2, torso * 2, look)
		Near(big[1].size.X, parts[1].size.X * 2, 1e-9, "échelle")
	end)

	test("enfant : Rond / Retour arrière ferment la vue (contexte KidPassView, Sink, éteint au départ)", function()
		local contexts: { [string]: InputActions.ContextSpec } = {}
		for _, context in InputActions.Contexts do
			contexts[context.name] = context
		end
		local view, kid, bag = contexts.KidPassView, contexts.KidPass, contexts.Bag
		assert(view and kid and bag, "contextes")
		Equal(view.enabledAtStart, false, "allumé seulement vue ouverte")
		Equal(view.sink, true, "Rond ne fait pas venir la motoneige")
		True(view.priority > kid.priority, "au-dessus de KidPass")
		True(view.priority < bag.priority, "sous le sac")
		local keys: { [string]: string } = {}
		for _, action in view.actions do
			for _, binding in action.bindings do
				keys[`{binding.device}:{binding.key}`] = action.name
			end
		end
		Equal(keys["Gamepad:ButtonB"], "KidPassClose", "Rond")
		Equal(keys["Gamepad:ButtonA"], "KidPassClose", "Croix (et pas de saut carte ouverte)")
		Equal(keys["KeyboardMouse:Backspace"], "KidPassClose", "Retour arrière")
		Equal(keys["KeyboardMouse:Escape"], nil, "Échap est réservé par Roblox")
		for _, context in InputActions.Contexts do
			if context.name ~= "KidPassView" then
				True(context.priority ~= view.priority, `priorité unique ({context.name})`)
			end
		end
		-- Rond n'est pas pris pendant l'invite : le contexte KidPass ne lie pas ButtonB.
		for _, action in kid.actions do
			for _, binding in action.bindings do
				True(binding.key ~= "ButtonB", "KidPass ne prend pas Rond")
			end
		end
	end)
end
