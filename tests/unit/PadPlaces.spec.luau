--!strict
-- PadPlaces.spec : plaques du Réveil à l'emplacement de l'objet qu'elles achètent (Utilities/PadPlaces) et plaques montrées : la courante + les suivantes, 3 au plus (PadRules.Route / Shown). Décision du créateur après son test PS5 du 2026-12-07. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local Buildings = require(Shared.Config.Buildings)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local Heritage = require(Shared.Config.Heritage)
local HeritageRules = require(Shared.Utilities.HeritageRules)
local LiftRules = require(Shared.Utilities.LiftRules)
local PadPlaces = require(Shared.Utilities.PadPlaces)
local PadRules = require(Shared.Utilities.PadRules)
local Refonte = require(Shared.Types.Refonte)
local SpotRules = require(Shared.Utilities.SpotRules)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local S = World.StudsPerMeter
local PADS = EconomyProgression.Pads
local SEPARATION = 0.4 -- m : écart minimal entre deux dalles montrées ensemble

type PadSpec = Refonte.PadSpec
type PadPlace = PadPlaces.PadPlace

local function onboarding(pads: { [string]: number }): Refonte.OnboardingData
	return { phase = "Awakening", pads = pads, servedByHand = 0 }
end

local function placeOf(spec: PadSpec): PadPlace
	local place = PadPlaces.Place(spec)
	assert(place ~= nil, `place introuvable : {spec.id}`)
	return place
end

local function near(a: Vector2, b: Vector2, label: string)
	-- Vector2 en simple précision : tolérance de 1 mm.
	Near(a.X, b.X, 1e-3, `{label} (x)`)
	Near(a.Y, b.Y, 1e-3, `{label} (z)`)
end

-- Dalle en STUDS (centre, taille, yaw) pour les contrôles d'emprise.
local function plateRect(place: PadPlace): (Vector2, Vector2, number)
	local side = place.half * 2 * S
	return place.at * S, Vector2.new(side, side), BuildGeometry.YawOf(place.rot)
end

local function overlapsRect(place: PadPlace, center: Vector2, size: Vector2, yaw: number): boolean
	local c, s, y = plateRect(place)
	return BuildGeometry.RectsOverlap(c, s, y, center, size, yaw)
end

local function separated(a: PadPlace, b: PadPlace): boolean
	local reach = a.half + b.half + SEPARATION
	return math.abs(a.at.X - b.at.X) >= reach or math.abs(a.at.Y - b.at.Y) >= reach
end

-- Tous les états atteignables du parcours : k premiers chantiers et j premiers petits plus achetés (chaque voie
-- s'achète dans l'ordre ; un petit plus seulement après son `requires`).
local function reachableStates(): { { [string]: number } }
	local work: { PadSpec } = {}
	local small: { PadSpec } = {}
	for _, spec in PADS do
		table.insert(if spec.lane == "Work" then work else small, spec)
	end
	local states: { { [string]: number } } = {}
	for w = 0, #work do
		for s = 0, #small do
			local bought: { [string]: number } = {}
			for index = 1, w do
				bought[work[index].id] = 1
			end
			for index = 1, s do
				bought[small[index].id] = 1
			end
			local valid = true
			for index = 1, s do
				for _, id in small[index].requires or {} do
					if bought[id] == nil then
						valid = false
					end
				end
			end
			if valid then
				table.insert(states, bought)
			end
		end
	end
	return states
end

-- Objets existants (emprises en studs) qu'aucune plaque ne doit toucher, sauf la sienne pour une plaque "On".
type Obstacle = { name: string, center: Vector2, size: Vector2, yaw: number }

local function obstacles(): { Obstacle }
	local list: { Obstacle } = {}
	for _, spot in ValleyTemplate.EmplacementList do
		table.insert(list, {
			name = spot.id,
			center = Vector2.new(spot.x, spot.z) * S,
			size = spot.size,
			yaw = BuildGeometry.YawOf(spot.rot),
		})
	end
	local spots = ValleyTemplate.Spots
	table.insert(list, {
		name = "CounterDesk",
		center = Vector2.new(spots.Counter.x, spots.Counter.z) * S,
		size = Vector2.new(3, 1) * S,
		yaw = 0,
	})
	table.insert(list, {
		name = "CounterMat",
		center = Vector2.new(spots.CounterMat.x, spots.CounterMat.z) * S,
		size = Vector2.new(1.6, 1.2) * S,
		yaw = 0,
	})
	table.insert(list, {
		name = "WelcomeSign",
		center = Vector2.new(spots.WelcomeSign.x, spots.WelcomeSign.z) * S,
		size = Vector2.new(3, 0.6) * S,
		yaw = 0,
	})
	-- Décors posés par les boutons à leur place (emprise du catalogue).
	for _, spec in PADS do
		local spot = spots[spec.spot]
		local target = spec.target or ""
		local building = Buildings.Specs[EconomyRules.PadKindAlias[target] or target]
		if spec.effect == "Decor" and spot and building then
			table.insert(list, {
				name = spec.spot,
				center = Vector2.new(spot.x, spot.z) * S,
				size = building.footprint,
				yaw = BuildGeometry.YawOf(spot.rot),
			})
		end
	end
	return list
end

return function(test: TestKit.TestFn)
	-- ===== Positions tirées des objets =====

	test("PadPlaces : chaque bouton a une place, tirée de l'objet qu'il achète", function()
		True(#PADS > 0, "Config remplie")
		local guideEnd = ValleyTemplate.GuideSlope[#ValleyTemplate.GuideSlope]
		local bottom = PadPlaces.TemplateLiftBottom()
		for _, spec in PADS do
			local place = placeOf(spec)
			Equal(place.id, spec.id, "identifiant")
			Near(place.half * 2 * S, PadRules.Side[PadRules.ModelKind(spec)], 1e-6, `côté de {spec.id}`)
			local emplacement = ValleyTemplate.Emplacements[spec.spot]
			local spot = ValleyTemplate.Spots[spec.spot]
			if spec.target == "Slope" then
				Equal(place.mode, "On", spec.id)
				near(place.at, guideEnd, `{spec.id} au pied du tracé conseillé`)
			elseif spec.target == "TBar" and spec.effect == "Build" then
				Equal(place.mode, "On", spec.id)
				near(place.at, bottom, `{spec.id} sur la gare aval conseillée`)
			elseif spec.effect == "Build" and emplacement and spec.target ~= "GroomerMachine" then
				Equal(place.mode, "On", spec.id)
				near(place.at, emplacement.plaque, `{spec.id} sur l'emplacement {spec.spot}`)
			elseif spec.effect == "Decor" and spot then
				Equal(place.mode, "On", spec.id)
				near(place.at, Vector2.new(spot.x, spot.z), `{spec.id} à la place du décor {spec.spot}`)
			else
				Equal(place.mode, "Front", `{spec.id} devant l'objet`)
			end
		end
	end)

	test(
		"PadPlaces : une amélioration est juste devant son bâtiment (hors de son emprise, à moins de 12 m)",
		function()
			-- `rot` : cran de l'emprise ; `facadeRot` : cran de la façade (la gare historique, posée au cran 0, ouvre vers +X).
			local function check(id: string, center: Vector2, size: Vector2, rot: number, facadeRot: number?)
				for _, spec in PADS do
					if spec.id == id then
						local place = placeOf(spec)
						Equal(place.mode, "Front", id)
						local yaw = BuildGeometry.YawOf(rot)
						local distance = BuildGeometry.DistanceToRect(place.at * S, center * S, size, yaw) / S
						True(distance >= place.half, `{id} hors de l'emprise ({distance} m)`)
						True(distance <= 12, `{id} près de l'objet ({distance} m)`)
						-- Du côté de la façade (la façade regarde -Z au cran 0).
						local facade = ValleyTemplate.FacadeOf(facadeRot or rot)
						True((place.at - center):Dot(facade) > 0, `{id} devant la façade`)
					end
				end
			end
			local rental = ValleyTemplate.Emplacements.Rental_A
			check("NewSkis", Vector2.new(rental.x, rental.z), rental.size, rental.rot)
			check("RentalLevel2", Vector2.new(rental.x, rental.z), rental.size, rental.rot)
			local garage = ValleyTemplate.Emplacements.Groomer_A
			check("GroomerRestart", Vector2.new(garage.x, garage.z), garage.size, garage.rot)
			local buvette = Heritage.Specs.Buvette
			for _, id in { "CafeCrepes", "CafeCounter", "CafeStove" } do
				check(id, Vector2.new(buvette.x, buvette.z), buvette.size, 0)
			end
			local counter = ValleyTemplate.Spots.Counter
			for _, id in { "HireTickets", "CashRegister", "SecondCounter", "PayTerminal" } do
				check(id, Vector2.new(counter.x, counter.z), Vector2.new(3, 1) * S, counter.rot)
			end
			local sign = ValleyTemplate.Spots.WelcomeSign
			check("Welcome1", Vector2.new(sign.x, sign.z), Vector2.new(3, 0.6) * S, sign.rot)
			local gare = Heritage.Specs.OldStation
			check("StationFacade", Vector2.new(gare.x, gare.z), gare.size, 0, 18)
			check("Notebook", Vector2.new(gare.x, gare.z), gare.size, 0, 18)
		end
	)

	test("PadPlaces : les plaques du téléski suivent sa gare aval (réelle si posée, conseillée sinon)", function()
		local bottom = PadPlaces.TemplateLiftBottom()
		-- Gare conseillée = celle que pose le bouton OpenTBar (LiftRules.Suggest sur le tracé conseillé).
		local zones: { BuildGeometry.Zone } = {}
		for _, zone in ValleyTemplate.Scaled(S).zones do
			if zone.kind == "Lift" then
				table.insert(zones, { center = zone.center, half = zone.size / 2, yaw = 0 })
			end
		end
		local guide = World.GuideSlope
		local suggested = LiftRules.Suggest({
			zones = zones,
			liftCount = 0,
			slopes = { { points = guide } },
			heightAt = ValleyTemplate.HeightFn(S),
			balance = nil,
			allowSwap = true,
			checkReach = false,
		}, guide[1], guide[#guide])
		True(suggested ~= nil, "téléski conseillé trouvé")
		near(bottom, (suggested :: Vector2) / S, "gare aval conseillée")
		local moved = bottom + Vector2.new(3, 2)
		for _, spec in PADS do
			if spec.target == "TBar" then
				local base = placeOf(spec)
				local shifted = PadPlaces.Place(spec, { liftBottom = moved }) :: PadPlace
				near(shifted.at - base.at, Vector2.new(3, 2), `{spec.id} suit la gare`)
			end
		end
	end)

	test("PadPlaces : aucune plaque dans une pente, sur une allée ni sur un objet existant", function()
		local list = obstacles()
		local slopeZones: { BuildGeometry.Zone } = {}
		local liftZones: { BuildGeometry.Zone } = {}
		for _, zone in ValleyTemplate.Scaled(S).zones do
			local z: BuildGeometry.Zone = { center = zone.center, half = zone.size / 2, yaw = 0 }
			if zone.kind == "Slope" then
				table.insert(slopeZones, z)
			elseif zone.kind == "Lift" then
				table.insert(liftZones, z)
			end
		end
		local guide = World.GuideSlope
		for _, spec in PADS do
			local place = placeOf(spec)
			local center, size, yaw = plateRect(place)
			local samples = BuildGeometry.FootprintSamples(center, size, yaw)
			-- Sol plat sous toute la dalle (relief du gabarit, mètres).
			local h0 = ValleyTemplate.HeightMeters(place.at.X, place.at.Y)
			for _, p in samples do
				local h = ValleyTemplate.HeightMeters(p.X / S, p.Y / S)
				True(math.abs(h - h0) < 0.05, `{spec.id} : sol plat ({h} m / {h0} m)`)
				-- Couloirs de piste et de remontée : seulement le pied plat de la piste et du téléski.
				local inCorridor = BuildGeometry.PointInAnyZone(slopeZones, p)
					or BuildGeometry.PointInAnyZone(liftZones, p)
				if inCorridor then
					True(place.anchor == "Slope" or place.anchor == "TBar", `{spec.id} hors des couloirs`)
					True(ValleyTemplate.FloorMeters(p.Y / S) < 0.01, `{spec.id} au pied plat du couloir`)
				end
				-- Allées des skieurs (6 m de large).
				True(
					SpotRules.AlleyDistance(p) >= ValleyTemplate.AlleyHalfWidth * S,
					`{spec.id} hors des allées ({SpotRules.AlleyDistance(p) / S} m)`
				)
			end
			-- Tracé conseillé (largeur de piste) : seule la plaque de la piste est à son pied.
			if place.anchor ~= "Slope" then
				local clearance = World.SlopeWidth / 2 + place.half * math.sqrt(2) * S
				True(BuildGeometry.DistanceToPolyline(center, guide) > clearance, `{spec.id} hors du tracé conseillé`)
			end
			for _, obstacle in list do
				local own = place.mode == "On" and (obstacle.name == place.anchor or obstacle.name == spec.spot)
				if not own then
					True(
						not overlapsRect(place, obstacle.center, obstacle.size, obstacle.yaw),
						`{spec.id} sur {obstacle.name}`
					)
				end
			end
			for _, id in Heritage.Order do
				local vestige = Heritage.Specs[id]
				True(not HeritageRules.TouchesRect(vestige, center, size, yaw), `{spec.id} sur le vestige {id}`)
			end
			-- Sortie d'un objet qui sort de la neige sous la plaque : hors de l'emprise et de la marge d'avatar.
			local exit = place.exit
			if exit then
				-- Vector2 est en simple précision (≈ 1e-5 m d'erreur à 50 m) : tolérance de 1 mm.
				local away = (exit - place.at).Magnitude
				True(
					place.clear ~= nil and away >= (place.clear :: number) - 1e-3,
					`{spec.id} : sortie à {away} m pour un rayon de {place.clear} m`
				)
				local target = spec.target or ""
				local building = Buildings.Specs[EconomyRules.PadKindAlias[target] or target]
				if building and spec.effect == "Decor" then
					local d = BuildGeometry.DistanceToRect(exit * S, center, building.footprint, yaw)
					True(d >= World.AvatarClearance, `{spec.id} : sortie hors de la marge d'avatar ({d} studs)`)
				end
				local hExit = ValleyTemplate.HeightMeters(exit.X, exit.Y)
				True(math.abs(hExit - h0) < 0.5, `{spec.id} : sortie au même niveau`)
			end
		end
	end)

	-- ===== Plaques montrées =====

	test("PadRules.Route : chantiers dans l'ordre, chaque petit plus juste après son requires", function()
		local route = PadRules.Route()
		Equal(#route, #PADS, "tous les boutons")
		local position: { [string]: number } = {}
		for index, spec in route do
			position[spec.id] = index
		end
		local lastWork, lastSmall = 0, 0
		for _, spec in PADS do
			local at = position[spec.id]
			if spec.lane == "Work" then
				True(at > lastWork, `ordre des chantiers ({spec.id})`)
				lastWork = at
			else
				True(at > lastSmall, `ordre des petits plus ({spec.id})`)
				lastSmall = at
				for _, id in spec.requires or {} do
					True(position[id] < at, `{spec.id} après {id}`)
				end
			end
		end
		Equal(route[1].id, PADS[1].id, "1er bouton du parcours")
	end)

	test("PadRules.Shown : début du Réveil = la plaque courante + les 2 suivantes (aperçus)", function()
		local shown = PadRules.Shown(onboarding({}))
		Equal(#shown, 3, "3 plaques")
		Equal(shown[1].spec.id, "OpenSlope", "courante")
		Equal(shown[1].preview, false, "courante achetable")
		Equal(shown[2].spec.id, "OpenTBar", "1re suivante")
		Equal(shown[3].spec.id, "RentalCabin", "2e suivante")
		True(shown[2].preview and shown[3].preview, "suivantes en aperçu")
		-- ACCUEIL_10_MIN §12 : les petits plus attendent la gare (requires TBar6). Après la location, le sapin n'est
		-- donc pas courant : le chantier courant et les 2 chantiers suivants en aperçu.
		local after = PadRules.Shown(onboarding({ OpenSlope = 1, OpenTBar = 1, RentalCabin = 1 }))
		Equal(#after, 3, "3 plaques")
		Equal(after[1].spec.id, "Welcome1", "chantier courant")
		Equal(after[1].preview, false, "chantier achetable")
		Equal(after[2].spec.id, "Welcome2", "1er aperçu")
		Equal(after[3].spec.id, "Welcome3", "2e aperçu")
		True(after[2].preview and after[3].preview, "aperçus")
		-- Le petit plus courant (requires rempli : gare réparée) garde son panneau normal ; il reste alors 1 aperçu.
		local repaired: { [string]: number } = {}
		for _, spec in PADS do
			if spec.lane == "Work" then
				repaired[spec.id] = 1
			end
			if spec.id == "TBar6" then
				break
			end
		end
		-- Config complète (sans DisabledPads) : le parcours d'origine, petits plus compris.
		local full = table.clone(EconomyProgression) :: any
		full.DisabledPads = nil
		local afterRepair = PadRules.Shown(onboarding(repaired), full)
		Equal(#afterRepair, 3, "3 plaques")
		Equal(afterRepair[1].spec.id, "CafeCrepes", "chantier courant après la gare")
		Equal(afterRepair[2].spec.id, "DecorFir", "petit plus courant")
		Equal(afterRepair[2].preview, false, "petit plus achetable")
		Equal(afterRepair[3].preview, true, "aperçu")
		-- 2026-12-10 (décision du créateur) : Config du jeu, petits plus de décor coupés : après la gare, le chantier
		-- courant et 2 chantiers en aperçu, aucun décor.
		local gameRepair = PadRules.Shown(onboarding(repaired))
		Equal(#gameRepair, 3, "3 plaques")
		Equal(gameRepair[1].spec.id, "CafeCrepes", "chantier courant")
		for _, entry in gameRepair do
			Equal(entry.spec.lane, "Work", `{entry.spec.id} : aucun petit plus de décor`)
		end
		Equal(#PadRules.Shown({ phase = "FreeBuild", pads = {}, servedByHand = 0 }), 0, "rien après le carnet")
	end)

	test("PadRules.Shown : 3 plaques au plus, jamais deux au même point, aperçus jamais achetables", function()
		local states = reachableStates()
		True(#states > 40, `états parcourus : {#states}`)
		local places: { [string]: PadPlace } = {}
		for _, spec in PADS do
			places[spec.id] = placeOf(spec)
		end
		for _, bought in states do
			local data = onboarding(bought)
			local shown = PadRules.Shown(data)
			True(#shown <= PadRules.MaxShown, "3 au plus")
			local seen: { [string]: boolean } = {}
			local currents = 0
			for index, entry in shown do
				local id = entry.spec.id
				True(not seen[id], `{id} en double`)
				seen[id] = true
				True(bought[id] == nil, `{id} déjà acheté`)
				local ok = PadRules.CanBuy(id, data, 0)
				if entry.preview then
					True(not ok, `aperçu {id} achetable`)
				else
					currents += 1
					True(index == currents, "courantes d'abord")
				end
				for other = 1, index - 1 do
					local a, b = places[id], places[shown[other].spec.id]
					True(separated(a, b), `{id} et {shown[other].spec.id} se chevauchent`)
					True((a.at - b.at).Magnitude > 1, `{id} et {shown[other].spec.id} au même point`)
				end
			end
			-- Le chantier courant (s'il en reste) est toujours montré, achetable.
			local visible = PadRules.Visible(data)
			if visible.Work then
				Equal(shown[1].spec.id, (visible.Work :: PadSpec).id, "chantier courant en tête")
				Equal(shown[1].preview, false, "chantier courant achetable")
			end
		end
	end)

	test(
		"PadRules.MarkHiredPads : poste embauché par le menu Équipe = bouton d'embauche fait (bug PS5 2026-12-07)",
		function()
			local hire: PadSpec? = nil
			for _, spec in EconomyProgression.Pads do
				if spec.effect == "Hire" and spec.post ~= nil then
					hire = spec
					break
				end
			end
			assert(hire ~= nil, "au moins un bouton d'embauche")
			local post, id = hire.post :: string, hire.id
			local function hiredOnly(name: string): boolean
				return name == post
			end
			Equal(
				PadRules.MarkHiredPads(onboarding({}), function(_: string): boolean
					return false
				end, 5),
				nil,
				"personne d'embauché : rien ne change"
			)
			local pads = PadRules.MarkHiredPads(onboarding({ OpenSlope = 1 }), hiredOnly, 7)
			True(pads ~= nil, "bouton marqué")
			Equal((pads :: any)[id], 7, "marqué à l'heure donnée")
			Equal((pads :: any).OpenSlope, 1, "les autres boutons sont gardés")
			Equal(PadRules.MarkHiredPads(onboarding({ [id] = 3 }), hiredOnly, 9), nil, "déjà fait : rien ne change")
		end
	)
end
