--!strict
-- SkillVisuals.spec : objets visibles de l'arbre v2, lot 1 (Config/SkillVisuals, Utilities/SkillVisualRules) : table des 14 modèles de l'arbre, tailles connues, orientation (avant vers l'allée, la piste ou la station), emprises hors des plaques, gares, files, allées, emplacements et pistes du gabarit, trajet d'arrivée des véhicules. Propriétaire : lead-luau-developer.
-- Contrôle calculé sur le gabarit (ValleyTemplate) : téléski conseillé (LiftRules.Suggest, comme le bouton OpenTBar),
-- télésiège d'Émile (Lines.EmileChair), tracé conseillé (GuideSlope) ; tailles des fiches de l'Art (Config.AssetSizes).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local Buildings = require(Shared.Config.Buildings)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local Heritage = require(Shared.Config.Heritage)
local LiftRules = require(Shared.Utilities.LiftRules)
local PadPlaces = require(Shared.Utilities.PadPlaces)
local SkillVisualRules = require(Shared.Utilities.SkillVisualRules)
local SkillVisuals = require(Shared.Config.SkillVisuals)
local V1Look = require(Shared.Config.V1Look)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local S = World.StudsPerMeter
local QUEUE_SPACING = 2.4 / S -- m entre deux skieurs d'une file (Controllers/VisitorController)
local TICKET_QUEUE_SHOWN = 15 -- skieurs montrés au plus dans la file du guichet

type Visual = SkillVisuals.Visual
type Rect = { name: string, center: Vector2, size: Vector2, yaw: number } -- mètres

local function rect(name: string, center: Vector2, size: Vector2, yaw: number): Rect
	return { name = name, center = center, size = size, yaw = yaw }
end

-- Rectangle d'un segment a -> b (largeur `width`).
local function band(name: string, a: Vector2, b: Vector2, width: number): Rect
	local d = b - a
	return rect(name, (a + b) / 2, Vector2.new(width, d.Magnitude), SkillVisualRules.YawToward(d))
end

local function overlaps(a: Rect, b: Rect): boolean
	return BuildGeometry.RectsOverlap(a.center, a.size, a.yaw, b.center, b.size, b.yaw)
end

-- Écart entre deux angles ramené dans [-pi, pi] : pi et -pi sont le même cap (Play du 2026-12-09, ACC_03).
local function angleGap(a: number, b: number): number
	local d = (a - b) % (2 * math.pi)
	return if d > math.pi then d - 2 * math.pi else d
end

-- Annexes des agrandissements V1-6 (V1Look : école niv. 2, hôtel niv. 2) sur chaque site, en mètres : décalage dans le
-- repère du bâtiment de base (studs), même cran.
local function annexRects(): { Rect }
	local list: { Rect } = {}
	for name, building in V1Look.Buildings do
		local annex = building.annex
		if annex then
			for index, siteId in building.sites do
				local spot = ValleyTemplate.Emplacements[siteId]
				local offset = annex.offsets[index]
				if spot and offset then
					local yaw = BuildGeometry.YawOf(spot.rot)
					local center = Vector2.new(spot.x, spot.z)
						+ BuildGeometry.Rotate(Vector2.new(offset.X, offset.Z) / S, yaw)
					table.insert(list, rect(`Annex:{name}:{index}`, center, annex.size / S, yaw))
				end
			end
		end
	end
	return list
end

-- Téléski conseillé du gabarit (mètres), comme le bouton OpenTBar (PadService) et PadPlaces.TemplateLiftBottom.
local function templateTBar(): (Vector2, Vector2)
	local zones: { BuildGeometry.Zone } = {}
	for _, zone in ValleyTemplate.Scaled(S).zones do
		if zone.kind == "Lift" then
			table.insert(zones, { center = zone.center, half = zone.size / 2, yaw = 0 })
		end
	end
	local guide = World.GuideSlope
	local bottom, top = LiftRules.Suggest({
		zones = zones,
		liftCount = 0,
		slopes = { { points = guide } },
		heightAt = ValleyTemplate.HeightFn(S),
		balance = nil,
		allowSwap = true,
		checkReach = false,
	}, guide[1], guide[#guide])
	assert(bottom and top, "téléski conseillé introuvable")
	return bottom / S, top / S
end

local function context(): SkillVisualRules.Context
	local bottom, top = templateTBar()
	local chair = ValleyTemplate.Lines.EmileChair
	return {
		lifts = {
			{ bottom = bottom, top = top, kind = "TBar" },
			{ bottom = chair.bottom :: Vector2, top = chair.top :: Vector2, kind = "Chair" },
		},
		slopes = { { points = ValleyTemplate.GuideSlope } },
		guide = ValleyTemplate.GuideSlope,
	}
end

-- Obstacles (mètres) qu'aucun objet ne doit toucher (sauf son `onto`).
local function obstacles(ctx: SkillVisualRules.Context): { Rect }
	local list: { Rect } = {}
	for _, spot in ValleyTemplate.EmplacementList do
		table.insert(list, rect(spot.id, Vector2.new(spot.x, spot.z), spot.size / S, BuildGeometry.YawOf(spot.rot)))
	end
	-- 2026-12-09 : annexes de l'école et de l'hôtel niv. 2 (le kiosque ACC_09 était dans celle de Hotel_A).
	for _, annex in annexRects() do
		table.insert(list, annex)
	end
	local school = ValleyTemplate.SchoolGround
	table.insert(list, rect("SchoolGround", Vector2.new(school.x, school.z), Vector2.new(40, 60), 0))
	local spots = ValleyTemplate.Spots
	-- Cabane du guichet (≈ 5,4 × 5,8 m autour du comptoir) et tapis de service.
	table.insert(list, rect("Counter", Vector2.new(spots.Counter.x, spots.Counter.z + 0.8), Vector2.new(5.4, 5.8), 0))
	table.insert(
		list,
		rect("CounterMat", Vector2.new(spots.CounterMat.x, spots.CounterMat.z), Vector2.new(1.6, 1.2), 0)
	)
	table.insert(
		list,
		rect("WelcomeSign", Vector2.new(spots.WelcomeSign.x, spots.WelcomeSign.z), Vector2.new(4, 1.2), 0)
	)
	-- File du guichet (Controllers/VisitorController.ticketQueueSpot), 1 m de large de chaque côté.
	local queueFront = Vector2.new(spots.Counter.x, spots.Counter.z - 2)
	local queueEnd = queueFront - Vector2.new(0, TICKET_QUEUE_SHOWN * QUEUE_SPACING)
	table.insert(list, band("TicketQueue", queueFront, queueEnd, 2))
	-- Décors des boutons (emprise du catalogue).
	for _, spec in EconomyProgression.Pads do
		local spot = spots[spec.spot]
		local target = spec.target or ""
		local building = Buildings.Specs[EconomyRules.PadKindAlias[target] or target]
		if spec.effect == "Decor" and spot and building then
			table.insert(
				list,
				rect(spec.spot, Vector2.new(spot.x, spot.z), building.footprint / S, BuildGeometry.YawOf(spot.rot))
			)
		end
		-- Plaques (toutes, même celles d'un objet acheté : l'objet visible ne doit pas les cacher).
		local place = PadPlaces.Place(spec)
		if place then
			local side = place.half * 2
			table.insert(list, rect(`Pad:{spec.id}`, place.at, Vector2.new(side, side), BuildGeometry.YawOf(place.rot)))
		end
	end
	-- Allées (spec §3.1).
	for _, alley in ValleyTemplate.Alleys do
		table.insert(list, band(alley.id, alley.a, alley.b, ValleyTemplate.AlleyHalfWidth * 2))
	end
	-- Héritage d'Émile (tailles en studs), dont la vieille buvette (= le café, file devant sa façade).
	for _, id in Heritage.Order do
		local spec = Heritage.Specs[id]
		table.insert(list, rect(id, Vector2.new(spec.x, spec.z), spec.size / S, math.rad(spec.rotDeg)))
	end
	local buvette = Heritage.Specs.Buvette
	local cafeFront = Vector2.new(buvette.x, buvette.z - buvette.size.Y / S / 2)
	table.insert(list, band("CafeQueue", cafeFront, cafeFront - Vector2.new(0, 7), 2))
	local rental = ValleyTemplate.Emplacements.Rental_A
	local rentalFront = Vector2.new(rental.x, rental.z - rental.size.Y / S / 2)
	table.insert(list, band("RentalQueue", rentalFront, rentalFront - Vector2.new(0, 7.8), 2))
	-- Spawn (dégagement World.SpawnClearRadius, studs).
	local clear = World.SpawnClearRadius / S
	table.insert(list, rect("Spawn", ValleyTemplate.Spawn, Vector2.new(clear, clear) * 2, 0))
	-- Gares du bas (socle) et files des remontées.
	for _, lift in ctx.lifts do
		local dir = (lift.top - lift.bottom).Unit
		local base = (if lift.kind == "Chair" then 16 else 12) / S
		local yaw = SkillVisualRules.YawToward(dir)
		table.insert(list, rect(`LiftBase:{lift.kind}`, lift.bottom, Vector2.new(base, base), yaw))
		local first = if lift.kind == "Chair" then 6 / S else 4 / S
		local width = if lift.kind == "Chair" then 2.6 else 1.4
		table.insert(
			list,
			band(`LiftQueue:{lift.kind}`, lift.bottom - dir * first, lift.bottom - dir * (first + 10), width)
		)
	end
	-- Piste (le tracé conseillé, à la plus grande largeur : verte).
	local guide = ValleyTemplate.GuideSlope
	local width = World.SlopeWidths.Green / S
	for index = 1, #guide - 1 do
		table.insert(list, band(`Slope{index}`, guide[index], guide[index + 1], width))
	end
	return list
end

type Placed = { id: string, visual: Visual, rect: Rect, place: SkillVisualRules.Place }

local function placeAll(ctx: SkillVisualRules.Context): { Placed }
	local out: { Placed } = {}
	local budget = { n = SkillVisuals.Limits.SlopeLineMax }
	for skillId, list in SkillVisuals.Visuals do
		for number, visual in list do
			local size = SkillVisualRules.Footprint(visual)
			for index, place in SkillVisualRules.Places(visual, ctx, budget) do
				local key = SkillVisualRules.Key(skillId, number, index)
				table.insert(
					out,
					{ id = key, visual = visual, rect = rect(key, place.at, size, place.yaw), place = place }
				)
			end
		end
	end
	return out
end

local function heading(place: SkillVisualRules.Place): Vector2
	return BuildGeometry.Rotate(Vector2.new(0, -1), place.yaw)
end

-- Table demandée par le Studio Director le 2026-12-09 (aucun renommage des modèles de l'Art).
local EXPECTED_TREE = {
	MET_Skill_ACCSB_CarRougeEmile = "MET_Tree_EmileBus",
	MET_Skill_ACCSA_AutocarBleu = "MET_Tree_Coach",
	MET_Skill_ACC12_BusJauneGare = "MET_Tree_ShuttleBus",
	MET_Skill_ACC03_MinibusClub = "MET_Tree_Minibus",
	MET_Skill_REMSB_LevierRouge = "MET_Tree_RushLever",
	MET_Skill_REMSB_Gyrophare = "MET_Tree_Beacon",
	MET_Skill_PISSB_LampadairePiste = "MET_Tree_PisteLamp",
	MET_Skill_ACCSB_ClocheGuichet = "MET_Tree_CounterBell",
	MET_Skill_ACC09_KiosqueTourisme = "MET_Tree_TouristKiosk",
	MET_Skill_ACC10_BornesForfaits = "MET_Tree_TicketKiosks",
	MET_Skill_SERSA_ArdoisePlat = "MET_Tree_DishBoard",
	MET_Skill_SER09_ChaudronVinChaud = "MET_Tree_MulledCauldron",
	MET_Skill_PISSA_CanonCulture = "MET_Tree_SnowCannon",
	MET_Skill_PIS09_TableOrientation = "MET_Tree_ViewTable",
}

-- Lot 2 (docs/reports/import-arbre-lot2-2026-12-09.md, table « Emplacements -> modèles ») : 27 objets + le plateau
-- du serveur (`attach` de SER_SB) = 28 modèles.
local EXPECTED_LOT2 = {
	MET_Skill_ACC04_CaissePieces = "MET_Tree_CashRegister",
	MET_Skill_ACC05_ThermosThe = "MET_Tree_TeaThermos",
	MET_Skill_ACC08_PresentoirForfaits = "MET_Tree_PassDisplay",
	MET_Skill_REM01_PerchesRepeintes = "MET_Tree_PaintedPoles",
	MET_Skill_REM02_HautParleur = "MET_Tree_Loudspeaker",
	MET_Skill_REM04_BidonHuile = "MET_Tree_OilDrum",
	MET_Skill_REM05_AbriFile = "MET_Tree_QueueShelter",
	MET_Skill_REM06_MoteurRevise = "MET_Tree_LiftMotor",
	MET_Skill_REM07_TechnicienPylone = "MET_Tree_ServicePlatform",
	MET_Skill_REM08_PlansEmile = "MET_Tree_EmilePlans",
	MET_Skill_REM09_EcranCommande = "MET_Tree_ControlDesk",
	MET_Skill_REM10_CoussinsRouges = "MET_Tree_RedCushions",
	MET_Skill_REM11_CaissesPieces = "MET_Tree_PartsCrates",
	MET_Skill_REM13_ChemineeGare = "MET_Tree_StoveChimney",
	MET_Skill_SER01_VapeurTasses = "MET_Tree_CocoaTable",
	MET_Skill_SER04_Crepiere = "MET_Tree_CrepeStand",
	MET_Skill_SER05_CasiersRanges = "MET_Tree_Lockers",
	MET_Skill_SER06_Photographe = "MET_Tree_PhotoTripod",
	MET_Skill_SER07_CamionLivraison = "MET_Tree_DeliveryTruck",
	MET_Skill_SER08_EtagereCasques = "MET_Tree_HelmetShelf",
	MET_Skill_SER11_TamponRemise = "MET_Tree_StampDesk",
	MET_Skill_SER13_CarnetEmile = "MET_Tree_EmileNotebook",
	MET_Skill_PIS02_NeigeTassee = "MET_Tree_PackedSnow",
	MET_Skill_PIS07_EchappementDameuse = "MET_Tree_EngineHeater",
	MET_Skill_PIS10_TracesMatin = "MET_Tree_GroomTracks",
	MET_Skill_PIS11_TreuilDameuse = "MET_Tree_GroomerWinch",
	MET_Skill_PIS13_ChampBosses = "MET_Tree_Moguls",
}

-- Repères Door_1 des véhicules (studs, fiche import-arbre-lot1 : côté +X du modèle, tourné vers +X).
local DOORS: { [string]: Vector2 } = {
	ClubShuttle = Vector2.new(5.1, -2.4), -- MET_Tree_Minibus
	WeekendBus = Vector2.new(5.9, -17.95), -- MET_Tree_Coach
	TrainShuttle = Vector2.new(5.8, -14.55), -- MET_Tree_ShuttleBus
	EmileBus = Vector2.new(5.5, -6.3), -- MET_Tree_EmileBus
}

return function(test: TestKit.TestFn)
	test("objets visibles : les 14 modèles de l'arbre branchés par la table explicite, sans renommage", function()
		local found = 0
		for _, list in SkillVisuals.Visuals do
			for _, visual in list do
				local expected = (EXPECTED_TREE :: any)[visual.model]
				if expected then
					Equal(visual.asset, `Tree/{expected}`, visual.model)
					found += 1
				end
				True(string.match(visual.model, "^MET_Skill_[%w_]+$") ~= nil, `nom stable {visual.model}`)
			end
		end
		True(found >= 14, `14 modèles au moins (trouvés : {found})`)
		for model, name in EXPECTED_TREE do
			Equal(SkillVisuals.TreeAssets[model], `Tree/{name}`, model)
		end
	end)

	test("objets visibles, lot 2 : 28 modèles branchés, personnel joué par les figurants P9 à pied", function()
		local byModel: { [string]: Visual } = {}
		for _, list in SkillVisuals.Visuals do
			for _, visual in list do
				byModel[visual.model] = visual
			end
		end
		local count = 0
		for model, name in EXPECTED_LOT2 do
			local visual = byModel[model]
			assert(visual, model)
			Equal(visual.asset, `Tree/{name}`, model)
			Equal(SkillVisuals.TreeAssets[model], `Tree/{name}`, model)
			True(SkillVisuals.AssetSizes[`Tree/{name}`] ~= nil, `taille de {name}`)
			count += 1
		end
		Equal(count, 27)
		-- Les 4 personnages proposés : saisonnier et serveur (touriste), technicien (expert sur Stand), photographe
		-- (touriste sur Stand) ; tous à pied (`look`).
		local saison = byModel.MET_Skill_ACC06_Saisonnier
		Equal(saison.asset, "Characters/MET_NPC_Tourist_A")
		True(saison.look ~= nil and saison.look.coat ~= nil, "saisonnier recoloré")
		Equal(saison.onto, "Counter")
		local waiter = byModel.MET_Skill_SERSB_ServeurPlateau
		Equal(waiter.asset, "Characters/MET_NPC_Tourist_A")
		local tray = waiter.attach
		assert(tray, "plateau du serveur")
		Equal(tray.asset, "Tree/MET_Tree_WaiterTray", "28e modèle")
		Near(tray.at.Y, 3.3, 1e-9, "plateau à 3,3 studs du sol")
		Near(tray.at.Z, -0.9, 1e-9, "0,9 stud devant le pivot")
		True(waiter.look ~= nil)
		local tech = byModel.MET_Skill_REM07_TechnicienPylone
		local techFigure = tech.attach
		assert(techFigure, "technicien")
		True(tech.look ~= nil, "technicien à pied")
		Equal(techFigure.asset, "Characters/MET_NPC_Expert_A")
		Equal(techFigure.marker, "Stand")
		local photo = byModel.MET_Skill_SER06_Photographe
		local photoFigure = photo.attach
		assert(photoFigure, "photographe")
		True(photo.look ~= nil, "photographe à pied")
		Equal(photoFigure.asset, "Characters/MET_NPC_Tourist_A")
		Equal(photoFigure.marker, "Stand")
		Equal(photo.motion, "Flash")
		-- Mouvements du lot 2 sur les bons objets ; effets au sol alignés sur le relief, le long de la piste seulement.
		Equal(byModel.MET_Skill_ACC04_CaissePieces.motion, "Drawer")
		Equal(byModel.MET_Skill_REM06_MoteurRevise.motion, "Wheel")
		Equal(byModel.MET_Skill_SER11_TamponRemise.motion, "Stamp")
		Equal(byModel.MET_Skill_PIS11_TreuilDameuse.motion, "Drum")
		for _, model in { "MET_Skill_PIS02_NeigeTassee", "MET_Skill_PIS10_TracesMatin", "MET_Skill_PIS13_ChampBosses" } do
			Equal(byModel[model].ground, true, model)
			Equal(byModel[model].anchor, "SlopeAt", model)
			Equal(byModel[model].rot, 0, `{model} : avant = aval`)
		end
		-- Les tailles des modèles soudés sont connues (emprises) ; toute pièce animée a son groupe.
		for _, visual in byModel do
			local attach = visual.attach
			if attach then
				True(SkillVisuals.AssetSizes[attach.asset] ~= nil, `{visual.model} : taille de {attach.asset}`)
				True(visual.asset ~= nil, `{visual.model} : un modèle soudé demande un modèle principal`)
			end
		end
		Equal(SkillVisualRules.GroupOf("MET_Tree_CashRegister_Drawer_WoodLight"), "Drawer")
		Equal(SkillVisualRules.GroupOf("MET_Tree_LiftMotor_Wheel_Iron"), "Wheel")
		Equal(SkillVisualRules.GroupOf("MET_Tree_StampDesk_Stamp_Iron"), "Stamp")
		Nil(SkillVisualRules.GroupOf("MET_Tree_StampDesk_Paper"), "« _StampDesk_ » n'est pas le tampon")
		Equal(SkillVisualRules.GroupOf("MET_Tree_GroomerWinch_Drum_Steel"), "Drum")
		Equal(SkillVisualRules.GroupOf("MET_Tree_PhotoTripod_Flash_Light"), "Flash")
		True(SkillVisualRules.IsGlowPart("MET_Tree_QueueShelter_Light"), "lanterne de l'abri")
		True(SkillVisualRules.IsGlowPart("MET_Tree_DeliveryTruck_Light"), "phares du camion")
	end)

	test("SkillVisualRules, lot 2 : repères d'effets, rythmes bornés, emprise avec le modèle soudé", function()
		Equal(SkillVisualRules.EffectOf("Smoke_1"), "Smoke")
		Equal(SkillVisualRules.EffectOf("Steam_3"), "Steam")
		Equal(SkillVisualRules.EffectOf("Shine_1"), "Shine")
		Equal(SkillVisualRules.EffectOf("Notes"), "Notes")
		for _, name in { "Coins_1", "Stand", "Grip", "Sound_1", "Smoke", "Fire_1", "Lights_FL", "Door_1" } do
			Nil(SkillVisualRules.EffectOf(name), name)
		end
		local d, lift = SkillVisualRules.DrawerStuds, SkillVisualRules.StampLiftStuds
		Near(d, 0.9, 1e-9)
		local flashes = 0
		for step = 0, 400 do
			local t = step * 0.05
			local drawer = SkillVisualRules.DrawerIn(t, 1.3)
			True(drawer >= 0 and drawer <= d + 1e-9, `tiroir borné à {t}`)
			local up = SkillVisualRules.StampUp(t, 0.7)
			True(up >= 0 and up <= lift + 1e-9, `tampon borné à {t}`)
			if SkillVisualRules.FlashOn(t, 0) then
				flashes += 1
			end
		end
		-- 0,12 s toutes les 9 s, échantillonné toutes les 0,05 s sur 20 s : 3 éclairs de 3 images au plus.
		True(flashes >= 3 and flashes <= 12, `flash bref et rare ({flashes} images sur 20 s)`)
		Equal(SkillVisualRules.DrawerIn(0 / 0, 0), 0, "NaN : ouvert, comme dessiné")
		Equal(SkillVisualRules.StampUp(math.huge, 0), 0)
		True(not SkillVisualRules.FlashOn(0 / 0, 0))
		-- Ressort plus vite qu'il ne rentre (« la caisse s'ouvre plus vite »).
		Near(SkillVisualRules.DrawerIn(1, 0), d, 1e-9, "fermé")
		Near(SkillVisualRules.DrawerIn(2.2, 0), 0, 1e-9, "rouvert en 0,15 s")
		-- Emprise : le photographe derrière l'appareil (Stand à 1,7 stud) et le plateau devant le serveur comptent.
		local photo = SkillVisuals.Visuals.SER_06[1]
		local foot = SkillVisualRules.Footprint(photo)
		Near(foot.X, 3.03 / S, 1e-6, "largeur du figurant")
		Near(foot.Y, 2 * (1.7 + 1) / S, 1e-6, "profondeur : figurant derrière l'appareil")
		local waiter = SkillVisualRules.Footprint(SkillVisuals.Visuals.SER_SB[1])
		Near(waiter.Y, 2 * (0.9 + 0.8) / S, 1e-6, "plateau devant le serveur")
	end)

	test(
		"objets visibles : chaque modèle posé a sa taille (fiche de l'Art), chaque forme provisoire existe",
		function()
			for skillId, list in SkillVisuals.Visuals do
				for _, visual in list do
					True(SkillVisuals.Shapes[visual.shape] ~= nil, `{skillId} : forme {visual.shape}`)
					if visual.asset then
						True(SkillVisuals.AssetSizes[visual.asset] ~= nil, `{skillId} : taille de {visual.asset}`)
						True(string.match(visual.asset, "^%w+/MET_[%w_]+$") ~= nil, `{skillId} : chemin {visual.asset}`)
					end
					if visual.motion == "Vehicle" then
						True(visual.vehicle ~= nil, `{skillId} : véhicule du groupe`)
					end
				end
			end
		end
	)

	test("objets visibles : aucune lumière ajoutée (Neon seulement, relecture QA M2)", function()
		-- Le module de pose ne crée plus de PointLight : la Config n'a plus de champ de portée de lumière.
		for _, list in SkillVisuals.Visuals do
			for _, visual in list do
				Nil((visual :: any).range, "pas de portée de lumière")
			end
		end
		for _, pieces in SkillVisuals.Shapes do
			for _, piece in pieces do
				True(piece.glow == nil or piece.glow == true)
			end
		end
	end)

	test(
		"objets visibles : emprises hors des plaques, gares, files, allées, emplacements, pistes et du Spawn",
		function()
			local ctx = context()
			local list = obstacles(ctx)
			local placed = placeAll(ctx)
			True(#placed >= 80, `objets posés : {#placed}`)
			for _, item in placed do
				for _, obstacle in list do
					local allowed = item.visual.onto ~= nil
						and string.sub(obstacle.name, 1, #(item.visual.onto :: string)) == item.visual.onto
					-- Gyrophare du levier : sur le TOIT de la gare (seuls les autres objets comptent).
					if not allowed and item.visual.anchor ~= "LiftRoof" then
						True(
							not overlaps(item.rect, obstacle),
							`{item.id} ({item.visual.model}) touche {obstacle.name}`
						)
					end
				end
			end
			for i = 1, #placed do
				for j = i + 1, #placed do
					True(not overlaps(placed[i].rect, placed[j].rect), `{placed[i].id} touche {placed[j].id}`)
				end
			end
		end
	)

	test(
		"objets visibles : orientation (véhicules vers la station, objets de piste vers l'aval, potences vers la file)",
		function()
			local ctx = context()
			for _, item in placeAll(ctx) do
				local visual = item.visual
				local facing = heading(item.place)
				if visual.motion == "Vehicle" then
					Near(facing.Y, 1, 1e-3, `{item.id} : avant vers +Z (la station)`)
					True(
						SkillVisualRules.ParkingPath(item.place.at, item.place.yaw) ~= nil,
						`{item.id} : trajet d'arrivée`
					)
				elseif visual.anchor == "SlopeAt" or visual.anchor == "SlopeLine" then
					-- Les objets de bord de piste regardent la piste. Direction de la descente à leur place : cap de base
					-- (sans le cran), donc juste aussi pour les lampadaires des autres tronçons.
					if visual.rot == 6 or visual.rot == 18 then
						local dir =
							BuildGeometry.Rotate(Vector2.new(0, -1), item.place.yaw - BuildGeometry.YawOf(visual.rot))
						local side = Vector2.new(-dir.Y, dir.X)
						local towardSlope = if visual.x > 0 then -side else side
						True(facing:Dot(towardSlope) > 0.9, `{item.id} : regarde la piste`)
					end
				end
			end
			-- Cloche : potence au bord de la file du guichet, tournée vers elle (+X).
			local bell = SkillVisuals.Visuals.ACC_SB[2]
			Equal(bell.model, "MET_Skill_ACCSB_ClocheGuichet")
			local place = SkillVisualRules.Places(bell, ctx, { n = 0 })[1]
			True(heading(place).X > 0.99, "cloche tournée vers la file")
			Near(place.at.X, ValleyTemplate.Spots.Counter.x - 2.7, 0.5, "cloche au bord de la file")
		end
	)

	test("objets visibles : les véhicules n'empruntent que la voie libre (aucun obstacle sur le trajet)", function()
		local ctx = context()
		local list = obstacles(ctx)
		-- Toutes les combinaisons de sites et de niveaux : les emplacements A ET B, et les annexes de l'école et de
		-- l'hôtel niv. 2 sur CHAQUE site (même emprise aux deux étapes) sont dans la liste en même temps.
		local annexes = 0
		for _, obstacle in list do
			if string.sub(obstacle.name, 1, 6) == "Annex:" then
				annexes += 1
			end
		end
		Equal(annexes, 4, "annexes école et hôtel, sites A et B")
		for skillId, items in SkillVisuals.Visuals do
			for _, visual in items do
				if visual.motion == "Vehicle" then
					local place = SkillVisualRules.Places(visual, ctx, { n = 0 })[1]
					local path = SkillVisualRules.ParkingPath(place.at, place.yaw)
					assert(path, skillId)
					local size = SkillVisualRules.Footprint(visual)
					local step = 2
					local distance = 0
					while distance <= path.length do
						local pose = SkillVisualRules.ParkingPose(path, distance)
						local body = rect(skillId, pose.at, size, pose.yaw)
						for _, obstacle in list do
							-- La voie passe sous l'entrée des visiteurs (allée A1) : les emplacements, l'école, l'héritage
							-- et TOUTES les annexes niv. 2 bloquent (2026-12-09 : le départ Parking.StartX est après
							-- l'annexe de l'école sur School_B, exclusion retirée).
							local name = obstacle.name
							local annex = string.sub(name, 1, 6) == "Annex:"
							if ValleyTemplate.Emplacements[name] or Heritage.Specs[name] or annex then
								True(not overlaps(body, obstacle), `{skillId} à {distance} m touche {obstacle.name}`)
							end
						end
						distance += step
					end
					local last = SkillVisualRules.ParkingPose(path, path.length)
					Near((last.at - place.at).Magnitude, 0, 1e-3, `{skillId} : finit à sa place`)
					-- Angles comparés modulo 2 pi (YawToward(0, 1) peut valoir -pi, la place +pi : même cap).
					Near(angleGap(last.yaw, place.yaw), 0, 1e-3, `{skillId} : finit dans l'axe`)
				end
			end
		end
	end)

	test(
		"objets visibles : skieurs des véhicules, 2 studs de côté puis vers l'avant, jamais dans le voisin",
		function()
			local ctx = context()
			local parking = SkillVisuals.Parking
			Equal(parking.SkierStepStuds, 2)
			Equal(parking.DoorClearStuds, 4)
			local placed = placeAll(ctx)
			local list = obstacles(ctx)
			local width = (2 * 1.6 + 2) / S -- figurants décalés de ±1,6 stud le long du flanc, 1 stud de chaque côté
			local checked = 0
			for _, items in SkillVisuals.Visuals do
				for _, visual in items do
					local vehicle = visual.vehicle
					if visual.motion == "Vehicle" and vehicle then
						local doorAt = DOORS[vehicle]
						assert(doorAt, `Door_1 de {vehicle}`)
						local place = SkillVisualRules.Places(visual, ctx, { n = 0 })[1]
						local door = place.at + BuildGeometry.Rotate(doorAt / S, place.yaw)
						local out = BuildGeometry.Rotate(Vector2.new(1, 0), place.yaw)
						local forward = BuildGeometry.Rotate(Vector2.new(0, -1), place.yaw)
						True(out.X < -0.99, `{vehicle} : porte côté -X (vers le voisin)`)
						True(forward.Y > 0.99, `{vehicle} : avant vers la station`)
						-- Pas de côté (+ un demi-figurant), puis marche le long du flanc vers l'avant (+ espace libre).
						local stepped = door + out * (parking.SkierStepStuds / S)
						local corridors = {
							band(`{vehicle}:Step`, door, door + out * ((parking.SkierStepStuds + 1.5) / S), width),
							band(
								`{vehicle}:Walk`,
								stepped,
								stepped + forward * ((parking.SkierWalkStuds + parking.DoorClearStuds) / S),
								width
							),
						}
						for _, corridor in corridors do
							for _, item in placed do
								if item.visual ~= visual then
									True(not overlaps(corridor, item.rect), `{corridor.name} : touche {item.id}`)
								end
							end
							for _, obstacle in list do
								if
									ValleyTemplate.Emplacements[obstacle.name]
									or string.sub(obstacle.name, 1, 6) == "Annex:"
								then
									True(not overlaps(corridor, obstacle), `{corridor.name} : touche {obstacle.name}`)
								end
							end
						end
						checked += 1
					end
				end
			end
			Equal(checked, 4, "minibus, car du week-end, bus jaune, car d'Émile")
		end
	)

	test("SkillVisualRules : le long d'un tracé, lampadaires bornés, clés stables", function()
		local points = { Vector2.new(0, 100), Vector2.new(0, 0) }
		local at, dir = SkillVisualRules.AlongPolyline(points, 30)
		assert(at and dir)
		Near(at.Y, 70, 1e-6)
		Near(dir.Y, -1, 1e-6)
		local above = SkillVisualRules.AlongPolyline(points, -10)
		assert(above)
		Near(above.Y, 110, 1e-6, "au-dessus du départ")
		local past = SkillVisualRules.AlongPolyline(points, 500)
		assert(past)
		Near(past.Y, 0, 1e-6, "borné au bout")
		Nil((SkillVisualRules.AlongPolyline({ Vector2.zero }, 5)), "tracé vide")
		Nil((SkillVisualRules.AlongPolyline(points, 0 / 0)), "NaN refusé")
		local lamp = SkillVisuals.Visuals.PIS_SB[1]
		local ctx = { lifts = {}, slopes = { { points = points }, { points = points } }, guide = points }
		local budget = { n = 3 }
		Equal(#SkillVisualRules.Places(lamp, ctx, budget), 3, "au plus le budget")
		Equal(budget.n, 0)
		local many = SkillVisualRules.Places(lamp, ctx, { n = 99 })
		Equal(#many, 6, "100 m : 20, 60 ; ... 3 par piste à 40 m dont le 1er à 20 m")
		Equal(SkillVisualRules.Key("ACC_01", 2, 1), "ACC_01_2_1")
		local a = SkillVisualRules.PlaceSignature({ at = Vector2.new(1, 2), yaw = 0.5, y = 0 })
		Equal(a, SkillVisualRules.PlaceSignature({ at = Vector2.new(1, 2), yaw = 0.5, y = 0 }))
		True(a ~= SkillVisualRules.PlaceSignature({ at = Vector2.new(1, 2.5), yaw = 0.5, y = 0 }))
	end)

	test("SkillVisualRules : arrivée des véhicules (départ en voie, virage, garé à l'heure)", function()
		local parking = SkillVisuals.Parking
		local slot = Vector2.new(-40, -104)
		local yaw = SkillVisualRules.YawToward(Vector2.new(0, 1))
		local path = SkillVisualRules.ParkingPath(slot, yaw)
		assert(path)
		local start = SkillVisualRules.ParkingPose(path, 0)
		Near(start.at.X, parking.StartX, 1e-6)
		Near(start.at.Y, parking.LaneZ, 1e-6)
		Near(BuildGeometry.Rotate(Vector2.new(0, -1), start.yaw).X, 1, 1e-6, "part vers +X")
		Nil(SkillVisualRules.ParkingPath(slot, 0), "place tournée vers -Z refusée")
		Nil(SkillVisualRules.ParkingPath(Vector2.new(parking.StartX - 5, -104), yaw), "place derrière le départ")
		local seconds = SkillVisualRules.ParkingSeconds(path)
		Near(SkillVisualRules.ParkingProgress(path, 1000, 1000, 5) :: number, path.length, 1e-6, "garé à l'heure")
		Near(SkillVisualRules.ParkingProgress(path, 1000, 1000 - seconds, 5) :: number, 0, 1e-6, "au départ")
		Nil(SkillVisualRules.ParkingProgress(path, 1000, 1010, 5), "arrivée passée")
		Nil(SkillVisualRules.ParkingProgress(path, 0 / 0, 1000, 5), "NaN")
	end)
end
