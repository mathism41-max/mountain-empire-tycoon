--!strict
-- HeritageLift.spec : téléski de Steve restauré (retour du créateur du 2026-12-09 sur « L'héritage ») : quand il est restauré, lequel, et où se posent sa poulie, sa cabane du levier, ses lanternes, ses perches et ses pylônes (Utilities/HeritageLiftRules) ; mêmes places que le kit de la cinématique (repère CFrame qui regarde l'aval) ; aucun chevauchement entre eux ni avec les plaques du téléski, les emplacements de bâtiments et les vestiges, sur la ligne conseillée du gabarit. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local Heritage = require(Shared.Config.Heritage)
local HeritageCinematic = require(Shared.Config.HeritageCinematic)
local HeritageLiftRules = require(Shared.Utilities.HeritageLiftRules)
local LiftRules = require(Shared.Utilities.LiftRules)
local PadPlaces = require(Shared.Utilities.PadPlaces)
local PadRules = require(Shared.Utilities.PadRules)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local S = World.StudsPerMeter
local LAMPS = HeritageCinematic.Lamps

type Box = HeritageLiftRules.Box

local function near2(a: Vector2, b: Vector2, label: string)
	Near(a.X, b.X, 1e-3, `{label} (x)`)
	Near(a.Y, b.Y, 1e-3, `{label} (z)`)
end

-- Repère du kit de la cinématique (HeritageScene : CFrame.lookAt(gare aval, gare aval - montée)), à plat.
local function kitFoot(bottom: Vector2, top: Vector2): CFrame
	local at = Vector3.new(bottom.X, 0, bottom.Y)
	local up = (top - bottom).Unit
	return CFrame.lookAt(at, at - Vector3.new(up.X, 0, up.Y))
end

local function flat(v: Vector3): Vector2
	return Vector2.new(v.X, v.Z)
end

-- Ligne conseillée du gabarit, en studs (la même que le bouton OpenTBar et que la vallée du créateur).
local function templateLine(): (Vector2, Vector2)
	local bottom, top = PadPlaces.TemplateLiftLine()
	assert(top ~= nil, "gare amont conseillée introuvable")
	return bottom * S, (top :: Vector2) * S
end

local function overlaps(a: Box, b: Box): boolean
	return BuildGeometry.RectsOverlap(a.center, a.size, a.yaw, b.center, b.size, b.yaw)
end

return function(test: TestKit.TestFn)
	test("HeritageLift : restauré après la réparation jouée (TBar6 + boulon)", function()
		local seen = { [HeritageCinematic.SeenId] = 1 }
		True(not HeritageLiftRules.IsRestored(nil, nil), "profil vide")
		True(not HeritageLiftRules.IsRestored({}, {}), "rien de fait")
		True(not HeritageLiftRules.IsRestored({ Onboarding = 1 }, { TBar7 = 1, TBar8 = 1 }), "réparation pas finie")
		-- U1 (DEC-110 technique 1) : la plaque seule met la réparation EN ATTENTE ; « Heritage » seul (accusé forgé) ne
		-- restaure rien.
		True(not HeritageLiftRules.IsRestored(nil, { TBar6 = 1 }), "plaque 3/3 payée, boulon pas serré")
		True(not HeritageLiftRules.IsRestored(seen, nil), "« Heritage » vu sans la plaque")
		True(HeritageLiftRules.IsRestored(seen, { TBar6 = 1 }), "plaque payée et boulon serré")
		True(HeritageLiftRules.RepairPending(nil, { TBar6 = 1 }), "en attente du boulon")
		True(HeritageLiftRules.RepairPending({ Onboarding = 1 }, { TBar6 = 1, TBar7 = 1 }), "en attente (autres vues)")
		True(not HeritageLiftRules.RepairPending(seen, { TBar6 = 1 }), "déjà serré")
		True(not HeritageLiftRules.RepairPending(nil, { TBar7 = 1, TBar8 = 1 }), "plaque 3/3 pas payée")
		True(not HeritageLiftRules.RepairPending(nil, nil), "profil vide")
		Equal(HeritageLiftRules.RepairPad, "TBar6")
		Equal(HeritageLiftRules.PreparePad, "TBar8")
		local found = false
		for _, spec in EconomyProgression.Pads do
			if spec.id == HeritageLiftRules.RepairPad then
				found = true
				Equal(spec.target, "TBar", "la plaque de la réparation vise le téléski")
				Equal(spec.spot, "EmileTBar", "sur la ligne de Steve")
			end
		end
		True(found, "plaque TBar6 dans la Config")
	end)

	test("HeritageLift : le téléski de Steve est le premier téléski (plus petit identifiant)", function()
		Nil(HeritageLiftRules.HeritageLiftId({}))
		Nil(HeritageLiftRules.HeritageLiftId({ { id = 3, kind = "Chair" } }), "télésiège seul")
		Equal(
			HeritageLiftRules.HeritageLiftId({
				{ id = 9, kind = "TBar" },
				{ id = 2, kind = "Chair" },
				{ id = 4, kind = "TBar" },
			}),
			4
		)
	end)

	test("HeritageLift : repère du kit = celui de la cinématique (cabane, lanternes)", function()
		for _, line in
			{
				{ Vector2.new(105, 37.5), Vector2.new(105, 700) },
				{ Vector2.new(0, 0), Vector2.new(300, 400) },
				{ Vector2.new(-50, 20), Vector2.new(-120, 500) },
			}
		do
			local bottom, top = line[1], line[2]
			local frame = HeritageLiftRules.FrameOf(bottom, top)
			local foot = kitFoot(bottom, top)
			near2(frame.right, flat(foot.RightVector), "right = RightVector du kit")
			near2(frame.up, flat(-foot.LookVector), "up = vers l'amont")
			near2(BuildGeometry.Rotate(Vector2.new(1, 0), frame.yaw), frame.right, "yaw : axe X")
			near2(BuildGeometry.Rotate(Vector2.new(0, 1), frame.yaw), frame.up, "yaw : axe Z")
			local cabin = HeritageLiftRules.CabinOffset
			near2(
				HeritageLiftRules.CabinPlace(frame),
				flat((foot * CFrame.new(cabin.X, 0, cabin.Y)).Position),
				"cabane : même place que la cinématique"
			)
			local places = HeritageLiftRules.LampPlaces(frame)
			Equal(#places, LAMPS.count, "ligne longue : toutes les lanternes")
			for index, at in places do
				local expected = foot * CFrame.new(LAMPS.side, 0, LAMPS.first + (index - 1) * LAMPS.step)
				near2(at, flat(expected.Position), `lanterne {index} : place du plan 5`)
				Near(BuildGeometry.DistanceToSegment(at, bottom, top), math.abs(LAMPS.side), 1e-3, "côté de la ligne")
				if index > 1 then
					Near((at - places[index - 1]).Magnitude, LAMPS.step, 1e-3, "écart des lanternes")
				end
			end
		end
	end)

	test("HeritageLift : ligne courte, lanternes jamais au-delà de la gare amont", function()
		local frame = HeritageLiftRules.FrameOf(Vector2.new(0, 0), Vector2.new(0, 40))
		local places = HeritageLiftRules.LampPlaces(frame)
		True(#places < LAMPS.count, "moins de lanternes")
		for _, at in places do
			True(at.Y <= 40 - HeritageLiftRules.LampEndMargin + 1e-6, "avant la gare amont")
		end
		Equal(#HeritageLiftRules.LampPlaces(HeritageLiftRules.FrameOf(Vector2.zero, Vector2.new(0, 10))), 0)
	end)

	test("HeritageLift : perches après la poulie, pylône de l'Art réduit sur les brins", function()
		local list = HeritageLiftRules.HangerDistances(200, 24)
		Equal(list[1], HeritageLiftRules.HangerFrom, "1re perche après la poulie")
		for index = 2, #list do
			Near(list[index] - list[index - 1], 24, 1e-9, "écart des perches")
		end
		True(list[#list] < 200 - 8, "pas de perche dans la gare amont")
		True(HeritageLiftRules.HangerFrom > HeritageLiftRules.PulleySize.Y / 2, "aucune perche dans la poulie")
		Equal(#HeritageLiftRules.HangerDistances(200, 0), 0)
		-- MET_Lift_Pylon_A importé : 11,79 × 21,73 × 3,21 studs (fiche lift_pylon_FICHE.md).
		local scale, cable = HeritageLiftRules.PylonScale(Vector3.new(11.79, 21.73, 3.21))
		Near(11.79 / 2 * HeritageLiftRules.PylonStrandRatio * scale, HeritageLiftRules.CableHalfGap, 1e-3, "brins")
		True(cable > 14 and cable < 19, `câble à hauteur de téléski (5,6 à 7,6 m) : {cable}`)
		local s0, c0 = HeritageLiftRules.PylonScale(Vector3.new(0, 0, 0))
		Equal(s0, 1)
		Equal(c0, HeritageLiftRules.PylonFallbackCable)
		-- Perches à gauche, lanternes et cabane à droite, hors des brins.
		Equal(HeritageLiftRules.PercheSide, -1)
		True(LAMPS.side > 0, "lanternes à droite")
		True(
			LAMPS.side - HeritageLiftRules.LampSize.X / 2 > HeritageLiftRules.CableHalfGap + 1,
			"lanterne à plus d'un stud du brin droit"
		)
	end)

	test("HeritageLift : ligne du gabarit, aucun chevauchement (décor, plaques, bâtiments, vestiges)", function()
		local bottom, top = templateLine()
		local frame = HeritageLiftRules.FrameOf(bottom, top)
		local lengthMeters = World.StudsToMeters(frame.length)
		local pylons = LiftRules.PylonPositions(bottom, top, lengthMeters)
		True(#pylons >= 1, "au moins un pylône")
		local boxes = HeritageLiftRules.Boxes(frame, pylons)
		Equal(#boxes, 2 + LAMPS.count + #pylons, "poulie, cabane, lanternes, pylônes")
		for i = 1, #boxes do
			for j = i + 1, #boxes do
				True(not overlaps(boxes[i], boxes[j]), `{boxes[i].name} / {boxes[j].name}`)
			end
		end
		-- Plaques du téléski (Réveil, devant la gare aval) et cases d'apparence.
		local plates: { Box } = {}
		for _, spec in EconomyProgression.Pads do
			local place = PadPlaces.Place(spec)
			if place and place.anchor == "TBar" and place.mode == "Front" then
				local side = place.half * 2 * S
				table.insert(plates, {
					name = `plaque {spec.id}`,
					center = place.at * S,
					size = Vector2.new(side, side),
					yaw = BuildGeometry.YawOf(place.rot),
				})
			end
		end
		for slot = 0, 3 do
			local place = PadPlaces.FrontOf("TBar", slot, PadRules.Side.Work / 2 / S)
			if place then
				local side = place.half * 2 * S
				table.insert(plates, {
					name = `case {slot}`,
					center = place.at * S,
					size = Vector2.new(side, side),
					yaw = BuildGeometry.YawOf(place.rot),
				})
			end
		end
		True(#plates > 0, "plaques du téléski trouvées")
		for _, box in boxes do
			for _, plate in plates do
				True(not overlaps(box, plate), `{box.name} / {plate.name}`)
			end
			for _, emplacement in ValleyTemplate.EmplacementList do
				True(
					not BuildGeometry.RectsOverlap(
						box.center,
						box.size,
						box.yaw,
						Vector2.new(emplacement.x, emplacement.z) * S,
						emplacement.size,
						BuildGeometry.YawOf(emplacement.rot)
					),
					`{box.name} / emplacement {emplacement.id}`
				)
			end
			for _, id in Heritage.Order do
				local spec = Heritage.Specs[id]
				True(
					not BuildGeometry.RectsOverlap(
						box.center,
						box.size,
						box.yaw,
						Vector2.new(spec.x, spec.z) * S,
						spec.size,
						math.rad(spec.rotDeg)
					),
					`{box.name} / vestige {id}`
				)
			end
		end
	end)
end
