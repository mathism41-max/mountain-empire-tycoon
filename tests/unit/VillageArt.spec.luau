--!strict
-- VillageArt.spec : repères de l'Art du village (2026-12-08) : horloge et cloche de la gare, nuit, échafaudages et tas sur les repères Scaffold_* / Pile_*, patineurs, effet récent (Utilities/VillageArtRules), lecture des repères (Utilities/VillageMarkers), disposition des igloos et réglages (Config/Village). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Village = require(ReplicatedStorage.Shared.Config.Village)
local VillageArtRules = require(ReplicatedStorage.Shared.Utilities.VillageArtRules)
local VillageMarkers = require(ReplicatedStorage.Shared.Utilities.VillageMarkers)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local TAU = 2 * math.pi
local A = "Buildings/MET_SummitChalet_Piles_A"
local B = "Buildings/MET_SummitChalet_Piles_B"
local SCAFFOLD = "Buildings/MET_SummitChalet_Scaffold_A"

return function(test: TestKit.TestFn)
	test("Horloge : angles et rotation depuis la pose de l'Art (12 h 15)", function()
		local hour, minute = VillageArtRules.ClockAngles(0)
		Near(hour, 0, 1e-9)
		Near(minute, 0, 1e-9)
		hour, minute = VillageArtRules.ClockAngles(15.5)
		Near(hour, 3.5 / 12 * TAU, 1e-9, "15 h 30 : petite aiguille")
		Near(minute, math.pi, 1e-9, "15 h 30 : grande aiguille en bas")
		hour, minute = VillageArtRules.HandTurn(12.25, 12.25)
		Near(hour, 0, 1e-9, "pose de l'Art : aucune rotation")
		Near(minute, 0, 1e-9)
		hour, minute = VillageArtRules.HandTurn(13.25, 12.25)
		Near(hour, TAU / 12, 1e-9, "1 h plus tard : 30°")
		Near(minute, 0, 1e-9, "grande aiguille revenue")
		hour = VillageArtRules.ClockAngles(0 / 0)
		Near(hour, 0, 1e-9, "heure illisible : midi")
	end)

	test("Cloche : multiple de BellEveryHours franchi, minuit compris", function()
		True(VillageArtRules.ShouldChime(2.9, 3.1, 3))
		Equal(VillageArtRules.ShouldChime(3.1, 3.3, 3), false)
		True(VillageArtRules.ShouldChime(23.9, 0.1, 3), "minuit")
		Equal(VillageArtRules.ShouldChime(nil, 3, 3), false, "première lecture")
		Equal(VillageArtRules.ShouldChime(1, 20, 3), false, "saut de 19 h : silence")
		Equal(VillageArtRules.ShouldChime(5, 5, 3), false, "heure figée")
	end)

	test("Nuit : phase du cycle, sinon l'heure", function()
		True(VillageArtRules.IsNight("Night", 12))
		Equal(VillageArtRules.IsNight("Day", 2), false)
		True(VillageArtRules.IsNight(nil, 22))
		True(VillageArtRules.IsNight(nil, 6))
		Equal(VillageArtRules.IsNight(nil, 12), false)
	end)

	test("Échafaudages : repères Scaffold_* / Pile_* (auberge, restaurant), sinon Config", function()
		local inn = {
			Scaffold_2 = CFrame.new(8, 0, 14.12),
			Scaffold_1 = CFrame.new(-8, 0, 14.12),
			Scaffold_3 = CFrame.new(-24.12, 0, 5),
			Scaffold_4 = CFrame.new(24.12, 0, 5),
			Pile_1 = CFrame.new(-17.5, 0, -14.5),
			Pile_2 = CFrame.new(17.5, 0, -14.5),
			Sign = CFrame.new(0, 10, -20),
		}
		local layout = VillageArtRules.ScaffoldLayout(inn, { Vector3.new(1, 0, 0) }, { A, B }, SCAFFOLD)
		Equal(#layout, 6, "4 échafaudages + 2 tas, repères seulement")
		Equal(layout[1].name, "Scaffold_1", "triés par numéro")
		Equal(layout[1].asset, SCAFFOLD)
		Equal(layout[1].cframe.Position, Vector3.new(-8, 0, 14.12))
		Equal(layout[5].kind, "Pile")
		Equal(layout[5].asset, A, "tas 1 : pierres")
		Equal(layout[6].asset, B, "tas 2 : rondins")
		local resto = VillageArtRules.ScaffoldLayout(
			{ Pile_1 = CFrame.new(9, 0, -9.5) },
			{ Vector3.zero },
			{ B },
			SCAFFOLD
		)
		Equal(#resto, 1, "restaurant : un tas, aucun échafaudage")
		Equal(resto[1].asset, B)
		local fallback = VillageArtRules.ScaffoldLayout({}, Village.Scaffolds.Station, { A, B }, SCAFFOLD)
		Equal(#fallback, #Village.Scaffolds.Station, "sans repère : positions de Config")
		Equal(fallback[1].kind, "Scaffold")
		local cycled = VillageArtRules.ScaffoldLayout({ Pile_3 = CFrame.new() }, {}, { A, B }, SCAFFOLD)
		Equal(cycled[1].asset, A, "tas 3 avec 2 modèles : en alternance")
	end)

	test("Échafaudages : pose côté jeu (modèles présents ou repli)", function()
		for building, offsets in Village.Scaffolds do
			local layout = VillageMarkers.ScaffoldLayout(building)
			True(#layout > 0, `{building} : au moins un élément`)
			if #layout == #offsets and layout[1].name == "Scaffold_1" and layout[1].kind == "Scaffold" then
				Equal(layout[1].asset, Village.Scaffold.asset)
			end
		end
		Equal(#VillageMarkers.ScaffoldLayout("Gate"), 0, "bâtiment d'une étape : rien")
		Equal(Village.Scaffold.asset, SCAFFOLD)
		Equal(Village.ScaffoldPiles.Inn[1], A)
		Equal(Village.ScaffoldPiles.Resto[1], B)
	end)

	test("Repères : lecture dans le repère du pivot", function()
		local model = Instance.new("Model")
		local anchor = Instance.new("Part")
		anchor.Name = "Anchor"
		anchor.CFrame = CFrame.new(100, 5, 50) * CFrame.Angles(0, math.rad(90), 0)
		anchor.Parent = model
		model.PrimaryPart = anchor
		local host = Instance.new("Part")
		host.Name = "Markers"
		host.CFrame = anchor.CFrame
		host.Parent = model
		local mark = Instance.new("Attachment")
		mark.Name = "ClockAxis"
		mark.CFrame = CFrame.new(0, 18.35, -12.2)
		mark.Parent = host
		local read = VillageMarkers.Read(model)
		True(read.ClockAxis ~= nil, "repère lu")
		Near((read.ClockAxis.Position - Vector3.new(0, 18.35, -12.2)).Magnitude, 0, 1e-4, "relatif au pivot")
		Equal(VillageMarkers.Find(model, "ClockAxis"), mark)
		Equal(VillageMarkers.Find(model, "Bell"), nil)
		model:Destroy()
	end)

	test("Patineurs : cercle autour du centre, sens du repère", function()
		local center = Vector3.new(10, 0.25, 0)
		local start = CFrame.lookAt(Vector3.new(0, 0.25, 8), Vector3.new(1, 0.25, 8))
		local orbit = VillageArtRules.Orbit(center, start)
		Near(orbit.radius, math.sqrt(164), 1e-6)
		local pose0 = VillageArtRules.OrbitPose(orbit, 9, 0)
		Near((pose0.Position - start.Position).Magnitude, 0, 1e-4, "départ sur le repère")
		True(pose0.LookVector:Dot(start.LookVector) > 0.5, "glisse dans le sens du repère")
		local later = VillageArtRules.OrbitPose(orbit, 9, 3)
		Near((Vector3.new(later.Position.X, 0.25, later.Position.Z) - center).Magnitude, orbit.radius, 1e-4)
		True((later.Position - start.Position):Dot(start.LookVector) > 0, "avance vers l'avant")
		-- Sens inverse.
		local back = VillageArtRules.Orbit(center, CFrame.lookAt(start.Position, start.Position - Vector3.xAxis))
		Equal(back.direction, -orbit.direction)
	end)

	test("Effet récent, igloos de l'Art, réglages", function()
		True(VillageArtRules.IsFresh(100, 101, 2.5))
		Equal(VillageArtRules.IsFresh(100, 110, 2.5), false)
		Equal(VillageArtRules.IsFresh(0, 1, 2.5), false, "reconstruction")
		Equal(VillageArtRules.IsFresh("x", 1, 2.5), false)
		local igloos = Village.Plates.Igloo1.pieces
		Equal(#igloos, 3)
		Equal(igloos[1].at, Vector3.new(-15, 0, 8))
		Equal(igloos[1].yaw, -28)
		Equal(igloos[3].yaw, 28)
		local bar = Village.Plates.Igloo2.pieces
		Equal(bar[1].asset, "Village/MET_Village_IceBar")
		Equal(bar[1].at, Vector3.new(0, 0, -7))
		Equal(bar[2].at, Vector3.new(-17, 0, -10))
		local d = Village.Details
		True(d.TickSeconds > 0 and d.CutStuds > 0 and d.MaxSkaters <= 6, "réglages valides")
		True(d.MusicRollOff <= 150, "musique : portée ≤ 150 studs (§10)")
		True(d.BellEveryHours > 0 and d.ClockStart >= 0 and d.ClockStart < 24)
	end)
end
