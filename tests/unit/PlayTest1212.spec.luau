--!strict
-- PlayTest1212.spec : correctifs du test PS5 du créateur (2026-12-12, midi) : files du téléski et du guichet hors de la cabane de Léa, skis qui ne se chevauchent plus (Utilities/VisitorPlaces.Shown), point photo d'un ancien profil sorti de Shop_3 (Utilities/SpotRules : Reconcile, CheckBuild, CheckMove, PlanSpot), 1er cadeau jamais « prêt » tant que le serveur le retient (Utilities/GiftMomentRules.HeldReadyAt) et médaillon Boutique pour le rouvrir (UI/CarnetRules.MedallionState), « La plaque, juste devant toi ! » seulement avec une plaque visible tout près (Utilities/MarcelRules.PadNearby). Propriétaire : lead-luau-developer.
-- Écrite le 2026-12-12, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterRigs = require(Shared.Config.CharacterRigs)
local EarlyMoments = require(Shared.Config.EarlyMoments)
local GiftMomentRules = require(Shared.Utilities.GiftMomentRules)
local MarcelRules = require(Shared.Utilities.MarcelRules)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local SpotRules = require(Shared.Utilities.SpotRules)
local Station = require(Shared.Types.Station)
local StationModels = require(Shared.Config.StationModels)
local StationModelsTypes = require(Shared.Types.StationModels)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local VisitorPlaces = require(Shared.Utilities.VisitorPlaces)
local VisitorTypes = require(Shared.Types.Visitor)
local World = require(Shared.Config.World)

local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

type BuildingRecord = Station.BuildingRecord

local S = World.StudsPerMeter
local STAGES = VisitorTypes.Stages

local function clientModule(name: string): any
	-- ServerStorage.ClientUI (test.project.json), sinon StarterPlayerScripts.Client.UI (place servi par default.project.json).
	local folder = ServerStorage:FindFirstChild("ClientUI")
	if folder == nil then
		local scripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		folder = if client then client:FindFirstChild("UI") else nil
	end
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		warn(`[PlayTest1212.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

-- Drapeau du nouveau début forcé pendant `body`, puis TOUJOURS rendu (même en cas d'échec).
local function with(on: boolean?, body: () -> ())
	local previous = NewStartLayout.GetTestOverride()
	NewStartLayout.SetTestOverride(on)
	local ok, err = pcall(body)
	NewStartLayout.SetTestOverride(previous)
	if not ok then
		error(err, 0)
	end
end

-- Lieux du nouveau début (téléski accordé sur sa ligne, comme VisitorPlaces.Read sans téléski posé).
local function newStartPlaces(): VisitorPlaces.Places
	local line = NewStartLayout.Layout().liftLine
	local places = VisitorPlaces.Empty()
	places.liftBottom, places.liftTop = line.bottom * S, line.top * S
	places.liftAway = (line.bottom - line.top).Unit
	return places
end

-- Distance (studs) au segment guichet -> tapis de service.
local function counterDistance(p: Vector2): number
	local spots = NewStartLayout.Spots()
	local a = Vector2.new(spots.Counter.x, spots.Counter.z) * S
	local b = Vector2.new(spots.CounterMat.x, spots.CounterMat.z) * S
	local ab = b - a
	local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
	return (p - (a + ab * t)).Magnitude
end

local function record(id: number, kind: string, spotId: string): BuildingRecord
	local spot = SpotRules.GetSpot(spotId) :: any
	local center = SpotRules.Center(spot)
	return {
		id = id,
		kind = kind :: any,
		x = center.X,
		z = center.Y,
		rot = spot.rot,
		level = 1,
		paid = 0,
		gifted = false,
		colors = { 0, 0, 0 },
		fineRot = 0,
		spot = spotId,
	}
end

-- Bâtiment SANS emplacement (ancienne pose libre) au point (x, z) en mètres.
local function loose(id: number, kind: string, x: number, z: number): BuildingRecord
	return {
		id = id,
		kind = kind :: any,
		x = x * S,
		z = z * S,
		rot = 0,
		level = 1,
		paid = 0,
		gifted = false,
		colors = { 0, 0, 0 },
		fineRot = 0,
		spot = nil,
	}
end

local function marcelInput(now: number, overrides: { [string]: any }?): MarcelRules.Input
	local input: { [string]: any } = {
		now = now,
		blocked = false,
		awakening = true,
		openingDone = true,
		padsBought = 0,
		affordable = false,
		leaHired = false,
		leaPadVisible = false,
		queue = 0,
		frontWait = 0,
		staffed = false,
		newStart = true,
		padsVisible = {},
		welcomeOver = false,
	}
	for key, value in overrides or {} do
		input[key] = value
	end
	return input :: any
end

return function(test: TestKit.TestFn)
	-- ===== 1. Files du téléski et du guichet =====

	test("Files : la file du téléski s'arrête avant le guichet de Léa, skis sans chevauchement", function()
		with(true, function()
			local places = newStartPlaces()
			local shown = VisitorPlaces.LiftQueueShown(places)
			True(shown >= 4, `au moins 4 skieurs montrés ({shown})`)
			True(shown <= VisitorPlaces.LiftQueueShownMax, "plafond de la file montrée")
			local ski = CharacterRigs.SkiSize.Z
			for rank = 0, shown - 1 do
				local at = VisitorPlaces.LocalPosition(places, STAGES.LiftQueue, rank, 0, 1)
				True(counterDistance(at) >= VisitorPlaces.QueueClearStuds, `rang {rank} hors du guichet et du tapis`)
				True(VisitorPlaces.Shown(places, STAGES.LiftQueue, rank), `rang {rank} montré`)
				if rank >= 2 then
					local before = VisitorPlaces.LocalPosition(places, STAGES.LiftQueue, rank - 2, 0, 1)
					True((at - before).Magnitude >= ski, `rang {rank} : skis de la même colonne séparés`)
				end
			end
			-- Au-delà : comptés par le serveur, pas dessinés (VisitorController filtre l'instantané).
			Equal(VisitorPlaces.Shown(places, STAGES.LiftQueue, shown), false, "1er rang caché")
			Equal(VisitorPlaces.Shown(places, STAGES.LiftQueue, 200), false, "bout d'une longue file caché")
			Equal(VisitorPlaces.Shown(places, STAGES.Descent, 200), true, "les autres étapes ne sont jamais cachées")
			-- Cause du défaut : pas de 2,4 studs < skis de 5,2 studs, et la file sans fin atteignait la cabane.
			True(2.4 < ski, "l'ancien pas faisait chevaucher les skis")
			local old = places.liftBottom :: Vector2 + places.liftAway * (4 + 24 * 2.4)
			True(counterDistance(old) < VisitorPlaces.QueueClearStuds, "rang 24 d'avant : dans le guichet")
		end)
	end)

	test("Files : la tête de la file du guichet attend devant la cabane, 6 clients montrés au plus", function()
		with(true, function()
			local places = newStartPlaces()
			local counter = NewStartLayout.Spots().Counter
			local head = VisitorPlaces.LocalPosition(places, STAGES.TicketQueue, 0, 0, 1)
			Near(head.X, counter.x * S, 1e-3, "dans l'axe du comptoir")
			-- Emprise de la cabane : jusqu'à 2,1 m devant le centre du comptoir (SkillVisuals.spec), auvent 1,9 m.
			True(head.Y <= (counter.z - 2.1) * S - 1, "côté client, hors de la cabane")
			local last = VisitorPlaces.TicketQueueShownMax - 1
			True(VisitorPlaces.Shown(places, STAGES.TicketQueue, last), "6e client montré")
			Equal(VisitorPlaces.Shown(places, STAGES.TicketQueue, last + 1), false, "7e client caché")
			local second = VisitorPlaces.LocalPosition(places, STAGES.TicketQueue, 1, 0, 1)
			True((head - second).Magnitude >= 2.8, "espacement de la file à pied")
		end)
	end)

	-- ===== 3. Point photo d'un ancien profil sur Shop_3 =====

	test("Point photo : Shop_3 (fermé) rattaché au Shop ouvert le plus proche, jamais Shop_N ; idempotent", function()
		with(true, function()
			local spawn = NewStartLayout.Spawn() * S
			local shop3 = SpotRules.GetSpot("Shop_3") :: any
			True(SpotRules.InSpot(shop3, spawn, 6 * S), "cause : Shop_3 à moins de 6 m de l'apparition")
			local photo = record(1, "PhotoSpot", "Shop_3")
			local lockers = record(2, "SkiLockers", "Shop_1")
			local buildings = { photo, lockers }
			local result = SpotRules.Reconcile(buildings)
			Equal(#result.refunds, 0, "rien de remboursé")
			Equal(#buildings, 2, "rien de retiré")
			True(photo.spot ~= "Shop_3", "sorti de Shop_3")
			True(photo.spot ~= "Shop_N", "jamais sur la place réservée à la buvette")
			Equal(lockers.spot, "Shop_1", "les autres ne bougent pas")
			local moved = SpotRules.GetSpot(photo.spot) :: any
			Equal(SpotRules.InSpot(moved, spawn, 6 * S), false, "à plus de 6 m de l'apparition")
			local entrance = NewStartLayout.VisitorEntrance() * S
			Equal(SpotRules.InSpot(moved, entrance, 6 * S), false, "à plus de 6 m de l'entrée des visiteurs")
			Equal(#SpotRules.Reconcile(buildings).changes, 0, "2e passage : plus rien ne change")
		end)
	end)

	test("Point photo : aucun Shop ouvert libre -> il reste où il est, jamais remboursé", function()
		with(true, function()
			local buildings = {
				record(1, "SkiLockers", "Shop_1"),
				record(2, "MulledWineStand", "Shop_2"),
				record(3, "SkiLockers", "Shop_4"),
				record(4, "PhotoSpot", "Shop_3"),
			}
			local result = SpotRules.Reconcile(buildings)
			Equal(#result.refunds, 0, "rien de remboursé")
			Equal(buildings[4].spot, "Shop_3", "gardé faute de place")
		end)
		-- Drapeau éteint : Shop_3 reste un emplacement normal.
		with(false, function()
			local photo = record(1, "PhotoSpot", "Shop_3")
			local result = SpotRules.Reconcile({ photo })
			Equal(photo.spot, "Shop_3", "ancien début inchangé")
			Equal(#result.changes, 0)
		end)
	end)

	test(
		"Point photo : plus aucune pose ni déplacement sur un emplacement fermé ; plans des modèles remplacés",
		function()
			with(true, function()
				local context = {
					buildings = {},
					phase = "FreeBuild",
					stationOpen = true,
					stars = 99,
					balance = 1_000_000_000,
				} :: any
				local ok, why = SpotRules.CheckBuild(context, "PhotoSpot", "Shop_3")
				Equal(ok, false)
				Equal(why, "SpotInvalid", "pose sur Shop_3 refusée")
				context.buildings = { record(7, "PhotoSpot", "Shop_1") }
				local moved, moveWhy = SpotRules.CheckMove(context, 7, "Shop_3")
				Equal(moved, false)
				Equal(moveWhy, "SpotInvalid", "déplacement vers Shop_3 refusé")
				-- Plan 1 « Héritage » (photo sur Shop_3, location sur Rental_A) : emplacements ouverts à la place.
				local plan = { Photo = "Shop_3", Lockers = "Shop_1", Wine = "Shop_4", Rental = "Rental_A" }
				Equal(SpotRules.PlanSpot(plan, "Photo", "PhotoSpot"), "Shop_2", "le seul Shop ouvert libre du plan")
				Equal(SpotRules.PlanSpot(plan, "Lockers", "SkiLockers"), "Shop_1", "emplacement ouvert gardé")
				local rental = SpotRules.PlanSpot(plan, "Rental", "Rental") :: string
				Equal(NewStartLayout.IsSpotDisabled(rental), false, `location sur un emplacement ouvert ({rental})`)
				Nil(SpotRules.PlanSpot(plan, "School", "SkiSchool"), "famille absente du plan")
			end)
			with(false, function()
				local plan = { Photo = "Shop_3" }
				Equal(SpotRules.PlanSpot(plan, "Photo", "PhotoSpot"), "Shop_3", "ancien début inchangé")
			end)
		end
	)

	test("Emplacements Shop ouverts : tous à plus de 6 m de l'apparition et de l'entrée des visiteurs", function()
		with(true, function()
			local spawn = NewStartLayout.Spawn() * S
			local entrance = NewStartLayout.VisitorEntrance() * S
			for _, spot in SpotRules.SpotsOfFamily("Shop") do
				if not NewStartLayout.IsSpotDisabled(spot.id) then
					Equal(SpotRules.InSpot(spot, spawn, 6 * S), false, `{spot.id} loin de l'apparition`)
					Equal(SpotRules.InSpot(spot, entrance, 6 * S), false, `{spot.id} loin de l'entrée`)
				end
			end
			True(ValleyTemplate.Emplacements.Shop_3 ~= nil, "Shop_3 gardé dans le gabarit (identifiants sauvegardés)")
		end)
	end)

	-- Relecture QA du 2026-12-12 (défaut 1) : le bâtiment SANS emplacement passe avant celui qui est déjà logé sur un
	-- emplacement fermé ; avant, le point photo de Shop_3 (id 1) prenait Shop_4, la dernière place libre, et les casiers
	-- sans emplacement (id 2) étaient remboursés.
	test("Rattachement : un bâtiment sans emplacement passe avant celui d'un emplacement fermé", function()
		with(true, function()
			local photo = record(1, "PhotoSpot", "Shop_3")
			local lockers = loose(2, "SkiLockers", 10, -40)
			local buildings = {
				photo,
				lockers,
				record(3, "SkiLockers", "Shop_1"),
				record(4, "PhotoSpot", "Shop_2"),
			}
			local result = SpotRules.Reconcile(buildings)
			Equal(#result.refunds, 0, "rien de remboursé")
			Equal(#buildings, 4, "rien de retiré")
			Equal(lockers.spot, "Shop_4", "le bâtiment sans emplacement prend la dernière place ouverte")
			Equal(photo.spot, "Shop_3", "le point photo reste sur l'emplacement fermé, faute de place")
			Equal(#SpotRules.Reconcile(buildings).changes, 0, "2e passage : plus rien ne change")
		end)
	end)

	test("Rattachement : la buvette posée sur Shop_3 va sur Shop_N, sa place réservée", function()
		with(true, function()
			local wine = record(1, "MulledWineStand", "Shop_3")
			local buildings = { wine, record(2, "SkiLockers", "Shop_1") }
			local result = SpotRules.Reconcile(buildings)
			Equal(#result.refunds, 0, "rien de remboursé")
			Equal(wine.spot, "Shop_N", "buvette sur la place de la buvette")
			local shopN = SpotRules.GetSpot("Shop_N") :: any
			local center = SpotRules.Center(shopN)
			Equal(wine.x, center.X, "x de Shop_N")
			Equal(wine.z, center.Y, "z de Shop_N")
			Equal(wine.rot, shopN.rot, "cran de Shop_N")
			Equal(#SpotRules.Reconcile(buildings).changes, 0, "2e passage : plus rien ne change")
			-- Buvette sans emplacement : Shop_N aussi, même avec un Shop ouvert libre.
			local loneWine = loose(5, "MulledWineStand", 72, -30) -- sur Shop_2 (libre)
			SpotRules.Reconcile({ loneWine })
			Equal(loneWine.spot, "Shop_N", "la buvette préfère sa place réservée")
		end)
	end)

	test(
		"Rattachement : location sur Rental_A (fermé) -> Rental ouvert ; repli sur Rental_A faute de place",
		function()
			with(true, function()
				local rental = record(1, "Rental", "Rental_A")
				local buildings = { rental }
				local result = SpotRules.Reconcile(buildings)
				Equal(#result.refunds, 0, "rien de remboursé")
				True(rental.spot ~= "Rental_A", `sortie de Rental_A ({rental.spot})`)
				Equal(NewStartLayout.IsSpotDisabled(rental.spot :: string), false, "emplacement ouvert")
				Equal(#SpotRules.Reconcile(buildings).changes, 0, "2e passage : plus rien ne change")
				-- Défaut 2 : tous les Rental ouverts pris, une location sans emplacement va sur Rental_A au lieu d'être
				-- remboursée.
				local full = {
					record(1, "Rental", "Rental_B"),
					record(2, "Rental", "Rental_C"),
					record(3, "Rental", "Rental_N"),
				}
				local extra = loose(4, "Rental", 0, -40)
				table.insert(full, extra)
				local again = SpotRules.Reconcile(full)
				Equal(#again.refunds, 0, "rien de remboursé")
				Equal(extra.spot, "Rental_A", "repli sur l'emplacement fermé libre")
				Equal(#SpotRules.Reconcile(full).changes, 0, "2e passage : plus rien ne change")
			end)
		end
	)

	test("Rattachement : repli sur Shop_3 puis Shop_N, remboursé seulement sans aucune place ; idempotent", function()
		with(true, function()
			local buildings = {
				record(1, "SkiLockers", "Shop_1"),
				record(2, "PhotoSpot", "Shop_2"),
				record(3, "SkiLockers", "Shop_4"),
				loose(4, "PhotoSpot", 25, -90), -- près de Shop_3
				loose(5, "SkiLockers", 25, -90),
				loose(6, "PhotoSpot", 25, -90),
			}
			local result = SpotRules.Reconcile(buildings)
			Equal(buildings[4].spot, "Shop_3", "1er repli : emplacement fermé libre")
			Equal(buildings[5].spot, "Shop_N", "2e repli : emplacement réservé libre")
			Equal(#result.refunds, 1, "un seul remboursé : plus aucune place")
			Equal(result.refunds[1].id, 6, "le dernier par identifiant")
			Equal(#buildings, 5, "retiré de la liste")
			Equal(#SpotRules.Reconcile(buildings).changes, 0, "2e passage : plus rien ne change")
		end)
		-- Drapeau éteint : ni emplacement fermé ni réservé, remboursé comme avant.
		with(false, function()
			local buildings = {
				record(1, "SkiLockers", "Shop_1"),
				record(2, "PhotoSpot", "Shop_2"),
				record(3, "SkiLockers", "Shop_3"),
				record(4, "PhotoSpot", "Shop_4"),
				loose(5, "PhotoSpot", 25, -90),
			}
			local result = SpotRules.Reconcile(buildings)
			Equal(#result.refunds, 1, "ancien début : remboursé faute de place")
			Equal(#SpotRules.Reconcile(buildings).changes, 0, "2e passage : plus rien ne change")
		end)
	end)

	test("Plans des 10 modèles : chaque emplacement ouvert pour son genre, cibles distinctes", function()
		with(true, function()
			local kindOfSlot: { [string]: string } = {}
			for kind, slot in StationModelsTypes.KindToBuilding do
				kindOfSlot[slot] = kind
			end
			Equal(#StationModels.List, 10, "10 plans")
			for _, spec in StationModels.List do
				local targets: { [string]: string } = {}
				for slot in spec.buildings do
					local kind = kindOfSlot[slot]
					local spotId = SpotRules.PlanSpot(spec.buildings :: any, slot, kind)
					if spotId == nil then
						True(false, `{spec.id}/{slot} : aucun emplacement`)
						continue
					end
					True(SpotRules.GetSpot(spotId) ~= nil, `{spec.id}/{slot} : {spotId} existe`)
					Equal(NewStartLayout.IsSpotDisabled(spotId), false, `{spec.id}/{slot} : {spotId} ouvert`)
					if kind ~= nil then
						Equal(
							SpotRules.IsOffFor(spotId, kind),
							false,
							`{spec.id}/{slot} : {spotId} en service pour {kind}`
						)
					end
					Nil(targets[spotId], `{spec.id} : {spotId} visé par {slot} et {targets[spotId]}`)
					targets[spotId] = slot
				end
			end
		end)
	end)

	test("Shop_N : pose et déplacement refusés pour tout autre genre que la buvette", function()
		with(true, function()
			local context = {
				buildings = {},
				phase = "FreeBuild",
				stationOpen = true,
				stars = 99,
				balance = 1_000_000_000,
			} :: any
			for _, kind in { "PhotoSpot", "SkiLockers" } do
				local ok, why = SpotRules.CheckBuild(context, kind, "Shop_N")
				Equal(ok, false, `{kind} sur Shop_N`)
				Equal(why, "SpotInvalid", `{kind} sur Shop_N : SpotInvalid`)
			end
			local wineOk = SpotRules.CheckBuild(context, "MulledWineStand", "Shop_N")
			Equal(wineOk, true, "la buvette se pose sur Shop_N")
			context.buildings = { record(7, "PhotoSpot", "Shop_1"), record(8, "MulledWineStand", "Shop_2") }
			local moved, moveWhy = SpotRules.CheckMove(context, 7, "Shop_N")
			Equal(moved, false)
			Equal(moveWhy, "SpotInvalid", "point photo vers Shop_N refusé")
			Equal((SpotRules.CheckMove(context, 8, "Shop_N")), true, "buvette vers Shop_N acceptée")
		end)
		with(false, function()
			Equal(SpotRules.IsOffFor("Shop_3", "PhotoSpot"), false, "drapeau éteint : rien n'est hors service")
		end)
	end)

	test("Cadeau : DailyHeld publié dans le contrat client", function()
		local ClientContract = require(Shared.Types.ClientContract)
		Equal(ClientContract.PlayerAttributes.DailyHeld, "DailyHeld")
	end)

	-- ===== 4. Cadeau du jour =====

	test("Cadeau : retenu par le serveur, l'heure publiée ne passe jamais", function()
		local fallback = EarlyMoments.FirstGift.FallbackSeconds
		local now = 1_000_000
		Equal(GiftMomentRules.HeldReadyAt(nil, now), now + math.max(fallback, 120), "rien de publié : publiée")
		Equal(GiftMomentRules.HeldReadyAt(now - 5, now), now + math.max(fallback, 120), "heure passée : repoussée")
		True(GiftMomentRules.HeldReadyAt(now + 30, now) ~= nil, "moins de 60 s : repoussée")
		Nil(GiftMomentRules.HeldReadyAt(now + 300, now), "loin dans le futur : rien à republier")
		Nil(GiftMomentRules.HeldReadyAt(now + 300, 0 / 0), "horloge invalide : rien")
		-- Sur 2 h simulées seconde par seconde, le client ne voit jamais une heure passée.
		local published: number? = nil
		for t = now, now + 7200 do
			local refreshed = GiftMomentRules.HeldReadyAt(published, t)
			if refreshed ~= nil then
				published = refreshed
			end
			True((published :: number) - t >= GiftMomentRules.HeldMarginSeconds, `t = {t - now} s : jamais prêt`)
		end
	end)

	test("Cadeau : médaillon Boutique montré dès que le 1er cadeau est prêt (fenêtre refermée)", function()
		local CarnetRules = clientModule("CarnetRules")
		if CarnetRules == nil then
			return
		end
		Equal(CarnetRules.MedallionState("Gift", true, "Awakening", 0, nil, false), "Hidden", "pas prêt : caché")
		Equal(CarnetRules.MedallionState("Gift", true, "Awakening", 0, nil, nil), "Hidden", "comme avant")
		Equal(CarnetRules.MedallionState("Gift", true, "Awakening", 0, nil, true), "Normal", "prêt : montré")
		Equal(CarnetRules.MedallionState("Gift", true, "Awakening", 1, nil, false), "Normal", "déjà ouvert : montré")
		Equal(CarnetRules.MedallionState("Gift", false, "Awakening", 0, nil, true), "Hidden", "sans action : caché")
	end)

	-- ===== 6. Marcel « La plaque, juste devant toi ! » =====

	test("Marcel : N9 seulement avec une plaque visible, ouverte et payable à quelques mètres", function()
		local at = Vector3.new(0, 5, 0)
		local near = { position = Vector3.new(10, 0, 10), open = true, price = 500, visible = true }
		True(MarcelRules.PadNearby(at, { near }, 500), "à 5,7 m, payable")
		local far = { position = Vector3.new(100, 0, 0), open = true, price = 500, visible = true }
		Equal(MarcelRules.PadNearby(at, { far }, 500), false, "à 40 m : non")
		local hidden = { position = Vector3.new(2, 0, 0), open = true, price = 0, visible = false }
		Equal(MarcelRules.PadNearby(at, { hidden }, 500), false, "plaque invisible sous les pieds : non")
		Equal(MarcelRules.PadNearby(at, { near }, 499), false, "trop chère : non")
		Equal(MarcelRules.PadNearby(nil, { near }, 500), false, "sans personnage : non")
		-- Plaque payable ailleurs seulement : N10 (« suis les empreintes »), jamais N9.
		local memory = MarcelRules.NewMemory(0, 0)
		MarcelRules.Next(marcelInput(0), memory) -- N1
		Equal(MarcelRules.Next(marcelInput(21, { affordable = true, padNearby = false }), memory), "N10")
		local other = MarcelRules.NewMemory(0, 0)
		MarcelRules.Next(marcelInput(0), other) -- N1
		Equal(MarcelRules.Next(marcelInput(21, { affordable = true, padNearby = true }), other), "N9")
	end)
end
