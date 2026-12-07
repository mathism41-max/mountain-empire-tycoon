--!strict
-- Groomer.spec : tests de la dameuse (garage : prix, déblocage à 2 étoiles, 1 par vallée, remboursement ; conduite : durée d'un passage, accélérateur à durée limitée, vitesse plafonnée, tronçons damés gardés à mi-chemin, refus hors piste ; sortie du joueur hors du garage ; modèles greybox). Propriétaire : lead-luau-developer.
-- Critères GDD v1.3 §10.8 : n° 2 (garage 120 €, 2 étoiles, 1 par vallée, remboursé 120 €), 3 (passage de 316 m en
-- 63 s ± 3, accélérateur maintenu), 14 (aucun avatar coincé : point de sortie hors de l'emprise, ouverture dégagée,
-- dameuse en route sans collision), 15 (spam de l'intention sans gain de vitesse, tronçon hors piste refusé,
-- intention mal formée refusée). Règles pures (GroomerRules, SnowRules, ConstructionRules) et modèles greybox
-- (BuildingModels, Instances non parentées). Le serveur (GroomerService) est vérifié en jeu (MET_Debug "Groomer").

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildGeometry = require(ReplicatedStorage.Shared.Utilities.BuildGeometry)
local BuildingModels = require(ReplicatedStorage.Shared.Utilities.BuildingModels)
local Buildings = require(ReplicatedStorage.Shared.Config.Buildings)
local ConstructionRules = require(ReplicatedStorage.Shared.Utilities.ConstructionRules)
local CustomizeRules = require(ReplicatedStorage.Shared.Utilities.CustomizeRules)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local GroomerRules = require(ReplicatedStorage.Shared.Utilities.GroomerRules)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local SnowRules = require(ReplicatedStorage.Shared.Utilities.SnowRules)
local Station = require(ReplicatedStorage.Shared.Types.Station)
local TestKit = require(script.Parent.TestKit)
local World = require(ReplicatedStorage.Shared.Config.World)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local SLOPE_METERS = 315.8 -- piste de référence (§8 quater, ≈ 316 m)
local FRAME = 1 / 60
local ZONE: BuildGeometry.Zone = { center = Vector2.new(0, -60), half = Vector2.new(150, 52), yaw = 0 }

local function context(overrides: { [string]: any }?): ConstructionRules.PlacementContext
	local ctx: { [string]: any } = { zones = { ZONE }, buildings = {}, stationOpen = true, balance = 18_000 }
	if overrides then
		for key, value in overrides do
			ctx[key] = value
		end
	end
	return ctx :: any
end

-- Passage simulé à 60 images/s : le client renvoie « avancer » toutes les ResendSeconds tant que `holding(t)` est
-- vrai (t = secondes depuis la pression « Damer »). `untilTime` : arrêt de la simulation. Renvoie le passage, les
-- tronçons damés dans l'ordre et la neige (piste neuve à 0) après application de chaque tronçon.
local function simulate(
	lengthMeters: number,
	holding: (number) -> boolean,
	untilTime: number,
	frame: number?
): (GroomerRules.Drive, { number }, { number })
	local dt = frame or FRAME
	local drive = GroomerRules.NewDrive(lengthMeters, 0)
	local snow = SnowRules.Fresh(lengthMeters)
	local order: { number } = {}
	local nextIntent = 0
	local wasHolding = false
	local t = 0
	while t < untilTime and not GroomerRules.IsFinished(drive, t) do
		local hold = holding(t)
		if hold and t >= nextIntent then
			GroomerRules.Intent(drive, t, true, 0)
			nextIntent = t + GroomerRules.ResendSeconds
		elseif not hold and wasHolding then
			GroomerRules.Intent(drive, t, false, 0)
		end
		wasHolding = hold
		for _, index in GroomerRules.Step(drive, t) do
			True(SnowRules.Groom(snow, index), `tronçon {index} dans la piste`)
			table.insert(order, index)
		end
		t += dt
	end
	return drive, order, snow
end

local function always(_: number): boolean
	return true
end

return function(test: TestKit.TestFn)
	-- ===== Critère 2 : garage =====

	test(
		"critère 2 : garage 120 €, débloqué à 2 étoiles, 1 par vallée, catégorie Service, genre sauvegardé",
		function()
			Equal(Economy.Groomer.Cost, 12_000)
			Equal(Economy.Groomer.UnlockStars, 2)
			Equal(Economy.Groomer.MaxPerValley, 1)
			Equal(Economy.Groomer.PassCost, 0, "aucun coût par passage")
			local spec = Buildings.Specs.Groomer
			assert(spec, "fiche Groomer")
			Equal(spec.cost, Economy.Groomer.Cost)
			Equal(spec.unlockStars, 2)
			Equal(spec.maxCount, 1)
			Equal(spec.category, "Service")
			True(spec.requiresOpen)
			True(Station.BuildingKinds.Groomer, "genre connu de la sauvegarde")
			True(table.find(Buildings.ServiceOrder, "Groomer") ~= nil)
			Nil(
				table.find(Buildings.Order, "Groomer"),
				"catalogue du HUD actuel inchangé (catalogue défilant : ui-ux)"
			)
		end
	)

	test("critère 2 : refus Locked sous 2 étoiles, accepté à 2 et 3 étoiles, prix 120 €", function()
		for _, stars in { 0, 1 } do
			local ok, refusal = ConstructionRules.CheckPlacement(context({ stars = stars }), "Groomer", 0, -60, 0)
			Equal(ok, false, `{stars} étoile(s)`)
			Equal(refusal, "Locked", `{stars} étoile(s)`)
			True(ConstructionRules.IsStarLocked("Groomer", stars))
		end
		local okNil, refusalNil = ConstructionRules.CheckPlacement(context(), "Groomer", 0, -60, 0)
		Equal(okNil, false, "étoiles inconnues = 0")
		Equal(refusalNil, "Locked")
		for _, stars in { 2, 3 } do
			local ok, refusal, price =
				ConstructionRules.CheckPlacement(context({ stars = stars }), "Groomer", 0, -60, 0)
			True(ok, `{stars} étoiles : {tostring(refusal)}`)
			Equal(price, 12_000)
		end
		local okClosed, refusalClosed =
			ConstructionRules.CheckPlacement(context({ stars = 3, stationOpen = false }), "Groomer", 0, -60, 0)
		Equal(okClosed, false)
		Equal(refusalClosed, "Locked", "station fermée")
		local okFunds, refusalFunds =
			ConstructionRules.CheckPlacement(context({ stars = 2, balance = 11_999 }), "Groomer", 0, -60, 0)
		Equal(okFunds, false)
		Equal(refusalFunds, "Funds")
		-- Les autres genres ne dépendent pas des étoiles.
		True((ConstructionRules.CheckPlacement(context({ stars = 0 }), "Rental", 0, -60, 0)))
	end)

	test("critère 2 : un seul garage par vallée (Cap), démoli = 120 € remboursés", function()
		local garage = { id = 1, kind = "Groomer", x = -100, z = -60, rot = 0 }
		True(ConstructionRules.AtCap({ garage }, "Groomer"))
		local ok, refusal =
			ConstructionRules.CheckPlacement(context({ stars = 3, buildings = { garage } }), "Groomer", 60, -60, 0)
		Equal(ok, false)
		Equal(refusal, "Cap")
		Equal(EconomyRules.RefundFor("Groomer", 1, 12_000, false), 12_000)
		Equal(ConstructionRules.RefundFor({ kind = "Groomer", level = 1, paid = 12_000, gifted = false }), 12_000)
		Nil(EconomyRules.UpgradeCost("Groomer", 1), "pas d'amélioration")
	end)

	-- ===== Critère 3 : durée d'un passage =====

	test("critère 3 : passage de 316 m, accélérateur maintenu -> piste damée en 63 s ± 3", function()
		Near(GroomerRules.ExpectedSeconds(SLOPE_METERS), 10 + SLOPE_METERS / 6, 1e-9)
		local drive, order, snow = simulate(SLOPE_METERS, always, 120)
		local doneAt = drive.doneAt
		assert(doneAt, "piste entièrement damée")
		local seconds = doneAt - drive.startedAt
		True(seconds >= 60 and seconds <= 66, `durée {seconds} s`)
		Near(seconds, GroomerRules.ExpectedSeconds(SLOPE_METERS), 0.1, "10 s + longueur / 6 m/s")
		Equal(drive.phase, "Done")
		Equal(#order, 16, "16 tronçons, chacun une seule fois")
		for position, index in order do
			Equal(index, 17 - position, "du bas (16) vers le haut (1)")
		end
		for index, value in snow do
			Equal(value, Economy.Snow.Groomed, `tronçon {index} damé`)
		end
		Equal(SnowRules.StateOf(SnowRules.Mean(snow)), "Groomed")
	end)

	test("critère 3 : rien ne bouge pendant la sortie du garage (10 s), même accélérateur tenu", function()
		local drive = GroomerRules.NewDrive(SLOPE_METERS, 0)
		local t = 0
		while t < Economy.Groomer.BoardSeconds - 0.05 do
			GroomerRules.Intent(drive, t, true, 0)
			Equal(#GroomerRules.Step(drive, t), 0)
			t += FRAME
		end
		Equal(drive.phase, "Boarding")
		Equal(drive.progress, 0)
		True(not GroomerRules.IsThrottling(drive, t), "accélérateur sans effet pendant Boarding")
	end)

	test("critère 3 : pistes de 150 et 400 m -> 10 s + L / 6 (± 0,1 s), serveur à 10 images/s", function()
		for _, length in { 150, 400 } do
			local drive = simulate(length, always, 200, 0.1)
			local doneAt = drive.doneAt
			assert(doneAt, `piste de {length} m damée`)
			Near(doneAt, GroomerRules.ExpectedSeconds(length), 0.15, `{length} m`)
		end
	end)

	test("fin du passage : pause FinishSeconds en haut puis IsFinished", function()
		local drive = simulate(150, always, 200)
		local doneAt = drive.doneAt
		assert(doneAt, "piste damée")
		True(not GroomerRules.IsFinished(drive, doneAt + GroomerRules.FinishSeconds - 0.01))
		True(GroomerRules.IsFinished(drive, doneAt + GroomerRules.FinishSeconds))
		Equal(GroomerRules.Progress(drive), 1)
	end)

	-- ===== Accélérateur, sortie à mi-chemin =====

	test("relâcher l'accélérateur arrête la dameuse ; client muet : arrêt après 0,5 s", function()
		-- Relâché explicitement à t = 30 s (20 s de conduite).
		local released = simulate(SLOPE_METERS, function(t: number): boolean
			return t < 30
		end, 50)
		True(released.progress <= 20 * 6 + 0.2 and released.progress >= 20 * 6 - 0.2, `{released.progress} m`)
		Equal(released.phase, "Driving")
		-- Client muet (déconnexion réseau) : la dernière intention tient au plus ThrottleHoldSeconds.
		local drive = GroomerRules.NewDrive(SLOPE_METERS, 0)
		GroomerRules.Intent(drive, 10, true, 0)
		local t = 10
		while t < 20 do
			GroomerRules.Step(drive, t)
			t += FRAME
		end
		True(drive.progress <= GroomerRules.ThrottleHoldSeconds * 6 + 1e-6, `{drive.progress} m`)
		True(drive.progress >= GroomerRules.ThrottleHoldSeconds * 6 - 0.15)
	end)

	test("sortie à mi-chemin : les tronçons damés restent damés, les autres inchangés", function()
		local drive, order, snow = simulate(SLOPE_METERS, function(t: number): boolean
			return t < 10 + 27 -- 27 s de conduite ≈ 162 m
		end, 60)
		True(drive.phase ~= "Done")
		local passed = GroomerRules.PassedCount(16, SLOPE_METERS, drive.progress)
		Equal(drive.passed, passed)
		Equal(#order, passed)
		True(passed >= 7 and passed <= 8, `{passed} tronçons`)
		for index = 1, 16 do
			local expected = if index > 16 - passed then Economy.Snow.Groomed else Economy.Snow.Start
			Equal(snow[index], expected, `tronçon {index}`)
		end
	end)

	test(
		"tronçon damé seulement une fois entièrement traversé (dernier tronçon partiel de 15,8 m en bas)",
		function()
			Equal(GroomerRules.SectionCount(SLOPE_METERS), 16)
			Equal(GroomerRules.PassedCount(16, SLOPE_METERS, 0), 0)
			Equal(GroomerRules.PassedCount(16, SLOPE_METERS, 15.7), 0)
			Equal(GroomerRules.PassedCount(16, SLOPE_METERS, 15.8), 1)
			Equal(GroomerRules.PassedCount(16, SLOPE_METERS, 35.8), 2)
			Equal(GroomerRules.PassedCount(16, SLOPE_METERS, SLOPE_METERS), 16)
			local list = GroomerRules.NewSections(16, 0, 3)
			Equal(#list, 3)
			Equal(list[1], 16)
			Equal(list[3], 14)
			Equal(#GroomerRules.NewSections(16, 5, 5), 0)
		end
	)

	-- ===== Critère 15 : triche et intentions mal formées =====

	test("critère 15 : spammer l'intention ne dépasse jamais 6 m/s", function()
		local drive = GroomerRules.NewDrive(SLOPE_METERS, 0)
		local boardEnd = drive.boardEnd
		local t = boardEnd
		while t < boardEnd + 10 do
			for _ = 1, 50 do
				GroomerRules.Intent(drive, t, true, 1)
			end
			GroomerRules.Step(drive, t)
			t += FRAME
		end
		True(drive.progress <= 10 * Economy.Groomer.SpeedMps + 1e-6, `{drive.progress} m en 10 s`)
		-- Saut d'horloge (image très longue) : au plus MaxStepSeconds de conduite par pas.
		local before = drive.progress
		GroomerRules.Intent(drive, t, true, 0)
		GroomerRules.Step(drive, t + 100)
		True(drive.progress - before <= GroomerRules.MaxStepSeconds * Economy.Groomer.SpeedMps + 1e-6)
		-- Une intention « d'avance » (dans le futur) ne tient que 0,5 s après sa réception.
		True(drive.throttleUntil <= t + GroomerRules.ThrottleHoldSeconds + 1e-9)
	end)

	test("critère 15 : tronçon hors piste refusé, neige inchangée", function()
		local snow = SnowRules.Fresh(SLOPE_METERS)
		for _, bad in { 0, 17, -1, 1.5, 0 / 0, math.huge, "3", nil :: any, true } do
			Equal(SnowRules.Groom(snow, bad), false, `indice {tostring(bad)}`)
		end
		for index = 1, 16 do
			Equal(snow[index], Economy.Snow.Start)
		end
		True(SnowRules.Groom(snow, 16))
		Equal(snow[16], Economy.Snow.Groomed)
	end)

	test("critère 15 : intention GroomerDrive mal formée refusée (validateur de la Remote)", function()
		True(GroomerRules.IsValidDrive(true, 0))
		True(GroomerRules.IsValidDrive(false, -1))
		True(GroomerRules.IsValidDrive(true, 1))
		for index, args in
			{
				{ "true", 0 },
				{ 1, 0 },
				{ true, 1.01 },
				{ true, -2 },
				{ true, 0 / 0 },
				{ true, math.huge },
				{ true, "0" },
				{ nil, 0 },
			} :: { { any } }
		do
			Equal(GroomerRules.IsValidDrive(args[1], args[2]), false, `cas {index}`)
		end
		True(not GroomerRules.IsValidDrive(true, nil), "latéral absent")
	end)

	test("critère 15 : Remotes de la dameuse et des couleurs, ToServer, débit limité", function()
		local expected: { [string]: number } = { GroomerStart = 2, GroomerDrive = 12, GroomerExit = 2, BuildPaint = 6 }
		for name, capacity in expected do
			local remote = Network.Remotes[name]
			assert(remote, `Remote {name}`)
			Equal(remote.direction, "ToServer", name)
			Equal(remote.kind, "RemoteEvent", name)
			local limit = remote.rateLimit
			assert(limit, `{name} : débit limité`)
			True(limit.capacity <= capacity, name)
		end
		-- Le client renvoie l'intention toutes les 0,2 s (5/s) : sous le débit soutenu de GroomerDrive.
		local drive = Network.Remotes.GroomerDrive.rateLimit
		assert(drive, "débit GroomerDrive")
		True(1 / GroomerRules.ResendSeconds < drive.refillPerSecond)
		True(
			GroomerRules.ResendSeconds < GroomerRules.ThrottleHoldSeconds,
			"accélérateur continu si le client maintient"
		)
	end)

	-- ===== Critère 14 : aucun avatar coincé =====

	test("critère 14 : point de sortie devant l'ouverture, hors de l'emprise, à toute orientation", function()
		local spec = Buildings.Specs.Groomer
		local center = Vector2.new(12, -60)
		for rot = 0, 23 do
			for _, fine in { 0, 7, 14 } do
				local turn = CustomizeRules.Turn(rot, fine)
				local exitPoint = GroomerRules.ExitPoint(center, spec.footprint.Y, turn)
				local distance =
					BuildGeometry.DistanceToRect(exitPoint, center, spec.footprint, BuildGeometry.YawOf(turn))
				True(distance >= World.AvatarClearance + 1, `cran {rot} + {fine}° : {distance} studs`)
				-- Devant (côté ouverture) et non sur un côté.
				local front = GroomerRules.FrontDirection(turn)
				Near((exitPoint - center):Dot(front), spec.footprint.Y / 2 + GroomerRules.ExitClearance, 1e-3) -- Vector2 en flottants 32 bits
			end
		end
		-- FindSpawnPoint (serveur) garde ce point s'il est libre.
		local garage = { id = 1, kind = "Groomer", x = center.X, z = center.Y, rot = 5, fineRot = 3 }
		local exitPoint = GroomerRules.ExitPoint(center, spec.footprint.Y, CustomizeRules.TurnOf(garage))
		local free = ConstructionRules.FindSpawnPoint(exitPoint, { garage })
		assert(free, "point libre")
		True((free - exitPoint).Magnitude < 1e-3, "point de sortie déjà libre")
	end)

	test("critère 14 : dameuse en route sans collision ni rayon, siège conducteur présent", function()
		local model = BuildingModels.CreateGroomer(true)
		local seat = model:FindFirstChild("DriverSeat", true)
		True(seat ~= nil and seat:IsA("Attachment"), "Attachment DriverSeat")
		local parts = 0
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") then
				parts += 1
				Equal(descendant.CanCollide, false, descendant.Name)
				Equal(descendant.CanQuery, false, descendant.Name)
				True(descendant.Anchored, descendant.Name)
			end
		end
		True(parts > 0)
		True(BuildingModels.ApplyColors(model, { 3, 4, 5 }) >= 3, "pièces recolorables (3 emplacements)")
		model:Destroy()
	end)

	test(
		"critère 14 : garage ouvert à l'avant, dans son emprise, dameuse garée à l'intérieur sans dépasser",
		function()
			local spec = Buildings.Specs.Groomer
			local model = BuildingModels.Create("Groomer")
			assert(model, "modèle du garage")
			local w, d = spec.footprint.X, spec.footprint.Y
			local parked = model:FindFirstChild("Groomer")
			True(parked ~= nil, "dameuse garée")
			local frontEdge = -d / 2
			for _, descendant in model:GetDescendants() do
				if descendant:IsA("BasePart") then
					local p, size = descendant.Position, descendant.Size
					-- Dans l'emprise (le toit déborde de 1 stud).
					True(math.abs(p.X) + size.X / 2 <= w / 2 + 1 + 1e-3, `{descendant.Name} en X`)
					True(math.abs(p.Z) + size.Z / 2 <= d / 2 + 1 + 1e-3, `{descendant.Name} en Z`)
					local bottom, top = p.Y - size.Y / 2, p.Y + size.Y / 2
					local blocksAvatar = descendant.CanCollide and top > 1 and bottom < 6
					if parked and descendant:IsDescendantOf(parked) then
						-- Dameuse garée (2026-12-07, modèle réaliste de 25,55 studs : la lame arrive à ~0,7 stud du bord
						-- avant). Le hangar n'a ni mur latéral ni mur avant (mur du fond et 4 piliers d'angle) : un véhicule
						-- garé n'enferme jamais l'avatar ; on vérifie seulement qu'il ne dépasse pas le bord avant ni ne
						-- traverse le mur du fond.
						if blocksAvatar then
							True(p.Z - size.Z / 2 >= frontEdge - 1e-3, `{descendant.Name} dépasse le bord avant`)
							True(p.Z + size.Z / 2 <= d / 2 - 1 + 1e-3, `{descendant.Name} traverse le mur du fond`)
						end
					else
						-- Ouverture : aucune pièce solide du GARAGE à hauteur d'avatar dans la bande avant, hors des piliers.
						local inFrontBand = p.Z - size.Z / 2 < frontEdge + 2
						local inPillarColumn = math.abs(p.X) - size.X / 2 >= w / 2 - 1.2 - 1e-3
						if blocksAvatar and inFrontBand then
							True(inPillarColumn, `{descendant.Name} obstrue l'ouverture`)
						end
					end
				end
			end
			True(BuildingModels.ApplyColors(model, { 1, 2, 3 }) >= 3, "garage recolorable")
			model:Destroy()
		end
	)
end
