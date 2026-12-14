--!strict
-- V1Service : bâtiments par étapes de la V1 (DEC-060, DEC-066 ; lot V1-2 : école de ski) : plaques par étape au sol (choix du site à la 1re), achat, chantier visible entre deux étapes, modèles de l'Art ou blocs de secours, terrain des débutants et tapis qui porte les avatars, environnement de l'école pour la simulation, prime d'ouverture. Propriétaire : lead-luau-developer.
--
-- Spec : docs/design/CONTENU_V1.md §3 (règles communes), §3.2 (école), §3.9 (sauvegarde) ; DEC-066 point 1 (tapis
-- actif dès l'étape 1). Lot V1-6 (§3.6) : école niv. 2 et hôtel niv. 2 = annexes posées à côté du bâtiment fini
-- (Config/V1Look.annex), plaques sur le site déjà retenu ; mêmes effets (SchoolEnv, HotelEnv) que le lot V1-2 / V1-4. Règles PURES : Utilities/V1Rules ; sauvegarde : Utilities/V1Save (entier `v1`) ; valeurs :
-- Config/EconomyAlpha.V1 ; aspect : Config/V1Look ; positions : Config/ValleyTemplate (Emplacements, SchoolGround).
-- Moteur du village RÉUTILISÉ (VillageService.MakePiece / SiteFrame / GroundY / Eject, VillageMarkers,
-- VillageArtRules.ScaffoldLayout, PadModels.CreatePad, modules d'échafaudage de Config/Village) ; effets client
-- communs (« sortie de neige » : VillageController ; enseigne, lumières, fumée : VillageLifeController) grâce aux
-- attributs VillagePlate / VillageAppear / VillageAppearAt posés sur les étapes (Station/V1/Plate_<id>).
--
-- Garanties (skill roblox-security-review) :
-- - SEUL écrivain du champ `v1` en jeu (PlayerData : migration et assainissement au chargement seulement). Champ
--   remplacé en un pas synchrone ; MarkDirty après chaque écriture. Lit stats.skiersWelcomed, cents, station.lifts.
-- - Achat (PadBuy("V1_<plaque>_<A|B|C>") routé par PadService ; débit de la Remote déjà limité : seau 4 / 2 par s et
--   0,4 s entre deux achats acceptés) : profil chargé ("NotLoaded") ; SA vallée occupée ("NotOwner" : ni visiteur ni
--   collaborateur, D8) ; quarantaine ("Maintenance") ; V1Rules.CheckBuy (identifiant, bâtiment décrit, site, déjà
--   acheté, étape précédente, n-ième client et condition, prix de la Config, fonds) ; personnage à PlateReachStuds
--   de la plaque (distance 3D SERVEUR, "TooFar"). Aucun prix ni position ne vient du client.
-- - « État avant argent » : bit de la plaque (et site d'une 1re étape) écrits AVANT le débit "V1", défaits (sur la
--   valeur COURANTE, seuls ces bits) si le débit échoue. XP "Build" une fois (le bit est le record). Ni démolition ni
--   remboursement. Aucun revenu par seconde (D11) : l'école agit par la simulation des clients (GetSchoolEnv).
-- - Prime « Ouvre ton école de ski » : ObjectiveService.Complete("OpenSkiSchool") à l'achat de la dernière étape (et
--   au chargement si elle manque : crédit refusé une fois) ; une seule fois par sauvegarde (objectivesCompleted) :
--   déplacer, recharger ou racheter ne repaie rien.
-- - Bâtiments, terrains, échafaudages et plaques du joueur dans SA Station (Station/V1, Station/Pad_V1_*), vidée par
--   ValleyService à son départ. Tapis : vitesse posée sur les collisions `Belt_1..3` du modèle de l'Art (le tapis
--   porte les avatars vers le haut) ; sans modèle, bloc gris sans collision.
--
-- API publique (serveur) :
--   V1Service.BuyPad(player, padId, skipReach?): (ok, refus?, prix?, xp?)   -- PadService (Remote PadBuy)
--   V1Service.GetSchoolEnv(player): Types/V1.SchoolEnv?                    -- VisitorService (chaque seconde)
--   V1Service.GetHotelEnv(player): Types/V1.HotelEnv?                      -- VisitorService (+ 4 % d'arrivées)
--   V1Service.GetAltBarEnv(player): Types/V1.AltBarEnv?                    -- VisitorService (achats au sommet du télésiège)
--   V1Service.GetSpawnTreehouse / SetSpawnTreehouse(player, on) / GetSpawnCFrame(player)  -- SummitService (SpawnChoose)
--   V1Service.GetTreehouseFrame(player): CFrame?                           -- pivot de la cabane finie (TreehouseService)
--   V1Service.GetTreehouseInside(player): (CFrame?, Vector3?)              -- lot 11 : boîte InsideZone du chalet
--   V1Service.ChocolateReady(player, today): boolean / ClaimChocolate(player, today): boolean  -- chocolat d'Émile (V1-3 bis)
--   V1Service.GetState(player): number?                                    -- `v1`
--   V1Service.GetDebugState / SetStepsForDebug / ResetForDebug / RebuildForDebug (Studio, MET_Debug)
-- Attribut Player : V1State (`v1`). ProgressEvent : V1Plate { building, step, plate, count }, PadsChanged.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local BuildingModels = require(Shared.Utilities.BuildingModels)
local ClientContract = require(Shared.Types.ClientContract)
local Footings = require(Shared.Utilities.Footings)
local LookRules = require(Shared.Utilities.LookRules)
local MultRules = require(Shared.Utilities.MultRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local NewStart = require(Shared.Config.NewStart)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local PadModels = require(Shared.Utilities.PadModels)
local PadRules = require(Shared.Utilities.PadRules)
local V1 = require(Shared.Types.V1)
local V1Look = require(Shared.Config.V1Look)
local V1Rules = require(Shared.Utilities.V1Rules)
local SnowGuideRules = require(Shared.Utilities.SnowGuideRules)
local V1Save = require(Shared.Utilities.V1Save)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local Village = require(Shared.Config.Village)
local VillageArtRules = require(Shared.Utilities.VillageArtRules)
local VillageMarkers = require(Shared.Utilities.VillageMarkers)
local World = require(Shared.Config.World)

local ChestBonusService = require(script.Parent.ChestBonusService)
local ConstructionService = require(script.Parent.ConstructionService)
local CustomerSpend = require(script.Parent.CustomerSpend)
local EconomyService = require(script.Parent.EconomyService)
local DayCycleService = require(script.Parent.DayCycleService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local PlayEvents = require(script.Parent.PlayEvents)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)
local StationService = require(script.Parent.StationService)
local TelemetryService = require(script.Parent.TelemetryService)
local ValleyService = require(script.Parent.ValleyService)
local VillageService = require(script.Parent.VillageService)

type V1Context = V1.V1Context
type V1PlateId = V1.V1PlateId
type V1VisiblePlate = V1.V1VisiblePlate
type SchoolEnv = V1.SchoolEnv
type HotelEnv = V1.HotelEnv
type AltBarEnv = V1.AltBarEnv
type V1BuildingLook = V1Look.V1BuildingLook

local PATTR = ClientContract.PlayerAttributes
local PADATTR = ClientContract.PadAttributes
local VATTR = ClientContract.VillageAttributes
local S = World.StudsPerMeter
local IS_STUDIO = RunService:IsStudio()
-- Prime d'ouverture (dernière étape) ; versée une seule fois par sauvegarde (ObjectiveService).
local OPEN_OBJECTIVE: { [string]: string } = { School = "OpenSkiSchool", AltBar = "OpenAltBar", Hotel = "OpenHotel" }

-- Aspect réduit pour les règles pures (sites, aperçu) : seuls ces bâtiments ont des plaques.
local LOOK_INFO: { [string]: V1Rules.LookInfo } = {}
for name, look in V1Look.Buildings do
	LOOK_INFO[name] = { sites = #look.sites, previewShare = look.previewShare }
end
-- Lot 11 (nouveau début) : mêmes aspects, sites du chalet dans l'arbre proposés selon Config/NewStart.TreeChalet.
local LOOK_INFO_NEW: { [string]: V1Rules.LookInfo } = table.clone(LOOK_INFO)
LOOK_INFO_NEW.Treehouse = table.clone(LOOK_INFO.Treehouse)
LOOK_INFO_NEW.Treehouse.offered = NewStart.TreeChalet.offered

-- Aspects lus par les règles pures, selon le drapeau du moment (NewStartLayout.IsOn, relu à chaque appel).
local function lookInfo(): { [string]: V1Rules.LookInfo }
	return if NewStartLayout.IsOn() then LOOK_INFO_NEW else LOOK_INFO
end

type Session = {
	index: number,
	folder: Folder, -- Station/V1
	pieces: { [string]: Model }, -- plaque -> Model « Plate_<plaque> »
	grounds: { [string]: Model }, -- bâtiment -> Model « Plate_SchoolGround »
	scaffolds: { [string]: { Model } },
	plates: { [string]: Model }, -- padId -> Station/Pad_<padId>
	visibleKey: string, -- plaques visibles et leur état (resynchronisées seulement s'il change)
	grove: Folder?, -- lot 11 : couronne, chemin et lanternes du chalet dans l'arbre (Station/V1/Grove)
	stashed: { { model: Instance, parent: Instance } }, -- lot 11 : sapins de la carte rangés, rendus ensuite
}

-- Lot 11 : clairière du chalet (définie plus bas, après le repère du bâtiment).
local buildGrove: (Session, number) -> ()

local V1Service = {}

local sessions: { [Player]: Session } = {}
local envCache: { [Player]: { v1: number, env: SchoolEnv?, hotel: HotelEnv?, altBar: AltBarEnv? } } = {}
-- Hôtel (V1-4) : dernier jour de jeu (DayCycleService.Dawn) dont la nuit a été payée, par joueur (mémoire de session).
local lastNightPaid: { [Player]: number } = {}
local payHotelNight: ((Player, number) -> boolean)? = nil

-- ===== Outils =====

local function profileData(player: Player): any
	local profile = PlayerDataService.GetProfile(player)
	return if profile then profile.Data else nil
end

local function fireProgress(player: Player, event: { [string]: any })
	Net.FireClient(Network.Names.ProgressEvent, player, event)
end

local function hasChairlift(data: any): boolean
	local station = data.station
	if typeof(station) ~= "table" or typeof(station.lifts) ~= "table" then
		return false
	end
	for _, lift in station.lifts do
		if typeof(lift) == "table" and lift.kind == "Chair" then
			return true
		end
	end
	return false
end

local function contextOf(data: any): V1Context
	local welcomed = if typeof(data.stats) == "table" then data.stats.skiersWelcomed else 0
	-- Lot V1-G : meilleur niveau du Guide (condition "GuideFlakes3" de l'hôtel), lu dans le profil (GuideService écrit).
	local best = if typeof(data.guide) == "table" then data.guide.best else 0
	return {
		skiersWelcomed = if typeof(welcomed) == "number" then welcomed else 0,
		chairlift = hasChairlift(data),
		cents = if typeof(data.cents) == "number" then data.cents else 0,
		guideBest = if typeof(best) == "number" then best else 0,
	}
end

local function v1Of(data: any): number
	return if typeof(data.v1) == "number" then data.v1 else 0
end

local function lookOf(building: string): V1BuildingLook?
	return V1Look.Buildings[building]
end

-- Emplacement (Config/ValleyTemplate.Emplacements) du site `site` d'un bâtiment. Lot 11 : chalet dans l'arbre déplacé
-- (NewStartLayout.TreeSpot : centre, cran et emprise 47 × 47 du nouveau début), même identifiant sauvegardé.
local function spotOf(building: string, site: number): any
	local look = lookOf(building)
	local id = if look then look.sites[site] or look.sites[1] else nil
	if id and building == "Treehouse" then
		local moved = NewStartLayout.TreeSpot(id)
		if moved then
			return moved
		end
	end
	return if id then ValleyTemplate.Emplacements[id] else nil
end

-- Clé du relevé de sol : distincte quand le chalet est déplacé (le drapeau peut changer en Studio).
local function siteKey(prefix: string, building: string, site: number): string
	local moved = building == "Treehouse" and NewStartLayout.IsOn()
	return `{prefix}#{building}#{site}{if moved then "#NS" else ""}`
end

local function buildingFrame(index: number, building: string, site: number): CFrame?
	local spot = spotOf(building, site)
	return if spot then VillageService.SiteFrame(index, spot, siteKey("V1", building, site)) else nil
end

-- Pièces d'une étape : celles de V1Look, ou (lot 11, drapeau allumé) celles du chalet dans l'arbre de l'exemplaire du
-- site (Config/NewStart.TreeChalet : A ou B, variante claire par défaut).
local function stepPieces(building: string, site: number, step: number): { Village.VillagePiece }?
	local look = lookOf(building)
	local stepLook = if look then look.steps[step] else nil
	if stepLook == nil then
		return nil
	end
	if building == "Treehouse" then
		local tree = NewStartLayout.TreeSite(site)
		local byModel = if tree then V1Look.TreeChaletSteps[tree.model] else nil
		local steps = if byModel then byModel[NewStart.TreeChalet.variant] else nil
		local pieces = if steps then steps[step] else nil
		if pieces then
			return { pieces }
		end
	end
	return stepLook.pieces
end

-- Lot V1-6 : annexe d'un agrandissement (école niv. 2, hôtel niv. 2) : décalage du centre dans le repère du bâtiment de base
-- (studs) selon le site retenu ; nil pour un bâtiment ordinaire.
local function annexOffset(building: string, site: number): Vector3?
	local look = lookOf(building)
	local annex = if look then look.annex else nil
	return if annex then annex.offsets[site] or annex.offsets[1] else nil
end

-- Repère où se posent les pièces d'une étape : celui du bâtiment, ou celui de l'annexe de l'agrandissement.
local function stepFrame(index: number, building: string, site: number): CFrame?
	local frame = buildingFrame(index, building, site)
	local offset = annexOffset(building, site)
	return if frame and offset then frame * CFrame.new(offset) else frame
end

-- Emprise à dégager des avatars (VillageService.Eject) quand une étape se pose : celle de l'annexe ou de l'emplacement.
local function ejectSite(building: string, site: number): any
	local spot = spotOf(building, site)
	local offset = annexOffset(building, site)
	local look = lookOf(building)
	if spot == nil or offset == nil or look == nil or look.annex == nil then
		return spot
	end
	return V1Rules.AnnexSite(spot, offset, look.annex.size, S)
end

local function groundFrame(index: number): CFrame?
	return VillageService.SiteFrame(index, ValleyTemplate.SchoolGround, "V1#SchoolGround")
end

local function plateCFrame(index: number, building: string, site: number): CFrame?
	local spot = spotOf(building, site)
	local origin = ValleyService.GetOriginCFrame(index)
	if spot == nil or origin == nil then
		return nil
	end
	local at = spot.plaque * S
	local y = VillageService.GroundY(index, at, siteKey("V1Pad", building, site))
	if y == nil then
		return nil
	end
	return BuildGeometry.ObjectCFrame(origin, at, spot.rot, y)
end

local function stamp(container: Model, plate: string, building: string, appear: string, appearAt: number)
	container.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	container:SetAttribute(VATTR.Plate, plate)
	container:SetAttribute(VATTR.Building, building)
	container:SetAttribute(VATTR.Appear, appear)
	container:SetAttribute(VATTR.AppearAt, appearAt)
end

-- ===== Lot 11 : clairière du chalet dans l'arbre (Config/NewStart.TreeChalet.grove, drapeau NewStart) =====
-- Sapins de la carte (MET_Map.Forest et dossiers `Trees` des décors de la vallée) à moins de clearRadiusStuds du pivot
-- RANGÉS dans ServerStorage pendant la session (rendus à leur dossier d'origine ensuite : la carte n'est jamais
-- refaite) ; couronne de sapins du kit, chemin de neige tassée depuis StairBottom et 2 lanternes (genre "Lamp" : allumées
-- la nuit par LightingController, au budget de la vallée). Avant le 1er achat : clairière seule autour des sites proposés
-- (plaques dégagées).

local GROVE = NewStart.TreeChalet.grove
local GROVE_STASH = "MET_GroveStash"
local PATH_COLOR = Color3.fromHex("E9EEF4")
local PATH_SEGMENT_STUDS = 6

local function groveStash(): Folder
	local existing = ServerStorage:FindFirstChild(GROVE_STASH)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = GROVE_STASH
	folder.Parent = ServerStorage
	return folder
end

local function restoreGrove(session: Session)
	if session.grove then
		session.grove:Destroy()
		session.grove = nil
	end
	for _, entry in session.stashed do
		if entry.model.Parent ~= nil and entry.parent.Parent ~= nil then
			entry.model.Parent = entry.parent
		end
	end
	table.clear(session.stashed)
end

local function treeContainers(index: number): { Instance }
	local out: { Instance } = {}
	local map = Workspace:FindFirstChild(World.MapName)
	local forest = if map then map:FindFirstChild("Forest") else nil
	if forest then
		table.insert(out, forest)
	end
	local valleys = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	local valley = if valleys then valleys:FindFirstChild(World.ValleyPrefix .. index) else nil
	if valley then
		for _, dressing in valley:GetChildren() do
			local trees = dressing:FindFirstChild("Trees")
			if trees then
				table.insert(out, trees)
			end
		end
	end
	return out
end

-- Range les sapins de la carte proches des centres donnés (monde, distance à plat).
local function clearTrees(session: Session, centers: { Vector3 })
	if #centers == 0 then
		return
	end
	local stash = groveStash()
	local radius = GROVE.clearRadiusStuds
	for _, container in treeContainers(session.index) do
		for _, tree in container:GetChildren() do
			if tree:IsA("Model") then
				local at = tree:GetPivot().Position
				for _, center in centers do
					if Vector2.new(at.X - center.X, at.Z - center.Z).Magnitude <= radius then
						table.insert(session.stashed, { model = tree, parent = container })
						tree.Parent = stash
						break
					end
				end
			end
		end
	end
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { Workspace.Terrain }

local function groundAt(at: Vector3): Vector3?
	local hit = Workspace:Raycast(Vector3.new(at.X, at.Y + 120, at.Z), Vector3.new(0, -240, 0), groundParams)
	return if hit then hit.Position else nil
end

-- Repli d'une lanterne non importée : poteau sombre et lanterne chaude (pivot au sol).
local function greyLantern(name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	do
		local post = Instance.new("Part")
		post.Name = "Post"
		post.Anchored = true
		post.CanTouch = false
		post.Size = Vector3.new(0.6, 8, 0.6)
		post.Color = Color3.fromHex("2A2D33")
		post.Material = Enum.Material.Metal
		post.CFrame = CFrame.new(0, 4, 0)
		post.Parent = model
		local bulb = Instance.new("Part")
		bulb.Name = "Lantern_Light"
		bulb.Anchored = true
		bulb.CanCollide = false
		bulb.CanTouch = false
		bulb.Size = Vector3.new(1, 1.2, 1)
		bulb.Color = Color3.fromHex("FFB65C")
		bulb.Material = Enum.Material.Neon
		bulb.CFrame = CFrame.new(0, 8.4, 0)
		bulb.Parent = model
		model.WorldPivot = CFrame.new()
	end
	return model
end

local function groveLantern(name: string, at: Vector3, parent: Instance)
	local model = BuildingModels.CreateFromAsset(name, { GROVE.lanternAsset }) or greyLantern(name)
	-- Lumière du soir (éteinte ici ; LightingController l'allume la nuit, au budget de la vallée).
	local top: BasePart? = nil
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and (top == nil or part.Position.Y > (top :: BasePart).Position.Y) then
			top = part
		end
	end
	if top and top:FindFirstChildWhichIsA("Light") == nil then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex("FFB65C")
		light.Range = 14
		light.Brightness = 0.8
		light.Shadows = false
		light.Enabled = false
		light.Parent = top
	end
	model:SetAttribute(ClientContract.BuildingAttributes.Kind, "Lamp")
	model:PivotTo(CFrame.new(at))
	model.Parent = parent
end

buildGrove = function(session: Session, site: number)
	restoreGrove(session)
	if NewStartLayout.TreeSite(site) == nil then
		return
	end
	local frame = buildingFrame(session.index, "Treehouse", site)
	if frame == nil then
		return
	end
	clearTrees(session, { frame.Position })
	local folder = Instance.new("Folder")
	folder.Name = "Grove"
	-- Couronne : décalages dans le repère du chalet (façade -Z), orientation variée mais fixe.
	for k, offset in GROVE.ring do
		local asset = GROVE.ringAssets[(k - 1) % #GROVE.ringAssets + 1]
		local model = BuildingModels.CreateFromAsset(`GroveFir_{k}`, { asset })
		local spot = frame:PointToWorldSpace(Vector3.new(offset.X, 0, offset.Y))
		local ground = groundAt(spot)
		if model and ground then
			model:PivotTo(CFrame.new(ground) * CFrame.Angles(0, math.rad((k * 47) % 360), 0))
			model.Parent = folder
		elseif model then
			model:Destroy()
		end
	end
	-- Chemin : du repère StairBottom (étape 1), vers l'avant (-Z du chalet), en tronçons qui suivent le sol.
	local config = V1Rules.Config("Treehouse")
	local first = if config then session.pieces[config.Steps[1].Plate] else nil
	local marker = if first then VillageMarkers.Find(first, "StairBottom") else nil
	local start = if marker then marker.WorldPosition else frame:PointToWorldSpace(Vector3.new(6.1, 0, -13.7))
	local forward = frame.LookVector -- façade : -Z local = LookVector du repère
	forward = Vector3.new(forward.X, 0, forward.Z).Unit
	local count = math.max(1, math.floor(GROVE.pathLengthStuds / PATH_SEGMENT_STUDS + 0.5))
	for k = 0, count - 1 do
		local middle = start + forward * (PATH_SEGMENT_STUDS * (k + 0.5))
		local ground = groundAt(middle)
		if ground then
			local part = Instance.new("Part")
			part.Name = `GrovePath_{k}`
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Material = Enum.Material.Snow
			part.Color = PATH_COLOR
			part.Size = Vector3.new(GROVE.pathWidthStuds, 0.2, PATH_SEGMENT_STUDS + 0.4)
			part.CFrame = CFrame.lookAt(ground + Vector3.new(0, 0.08, 0), ground + Vector3.new(0, 0.08, 0) + forward)
			part.Parent = folder
		end
	end
	-- 2 lanternes : au début (loin de l'escalier) et au milieu du chemin, sur le bord droit.
	local side = forward:Cross(Vector3.yAxis).Unit * (GROVE.pathWidthStuds / 2 + 1.5)
	for k, along in { GROVE.pathLengthStuds, GROVE.pathLengthStuds / 2 } do
		local ground = groundAt(start + forward * along + side)
		if ground then
			groveLantern(`GroveLantern_{k}`, ground, folder)
		end
	end
	folder.Parent = session.folder
	session.grove = folder
end

-- Avant le 1er achat : clairière seule autour des sites proposés (plaques dégagées des sapins de la carte).
local function clearOffered(session: Session)
	restoreGrove(session)
	local offered = NewStartLayout.TreeOffered()
	if offered == nil then
		return
	end
	local centers: { Vector3 } = {}
	for _, site in offered do
		local frame = buildingFrame(session.index, "Treehouse", site)
		if frame then
			table.insert(centers, frame.Position)
		end
	end
	clearTrees(session, centers)
end

-- ===== Étapes, terrain, échafaudages =====

-- Pièces `*Worksite*` de l'étape 1 (échelle du chantier) cachées dès worksiteHiddenFrom.
local function applyWorksite(session: Session, v1: number, building: string)
	local look = lookOf(building)
	local hiddenFrom = if look then look.worksiteHiddenFrom else nil
	local config = V1Rules.Config(building)
	if look == nil or hiddenFrom == nil or config == nil then
		return
	end
	if V1Rules.StepsOwned(v1, building) < hiddenFrom then
		return
	end
	local first = session.pieces[config.Steps[1].Plate]
	if first == nil then
		return
	end
	for _, part in first:GetDescendants() do
		-- « Worksite » : pièces visibles du chantier ; « Crane » : collisions invisibles de la grue de l'hôtel (V1-4).
		if
			part:IsA("BasePart")
			and (string.find(part.Name, "Worksite", 1, true) or string.find(part.Name, "Crane", 1, true))
		then
			part.Transparency = 1
			part.CanCollide = false
			part.CanQuery = false
		end
	end
end

-- Pose une étape possédée ; `appearAt` > 0 : « sortie de neige » jouée par les clients.
local function placeStep(session: Session, v1: number, building: string, step: number, appearAt: number)
	local look = lookOf(building)
	local config = V1Rules.Config(building)
	local stepLook = if look then look.steps[step] else nil
	local stepConfig = if config then config.Steps[step] else nil
	if look == nil or stepLook == nil or stepConfig == nil then
		return
	end
	local plate = stepConfig.Plate
	if session.pieces[plate] then
		return
	end
	local site = V1Rules.SiteOf(v1, building)
	local frame = stepFrame(session.index, building, site)
	local pieces = stepPieces(building, site, step)
	if frame == nil or pieces == nil then
		return
	end
	local container = Instance.new("Model")
	container.Name = `Plate_{plate}`
	local placeholder = false
	for k, piece in pieces do
		local model, grey = VillageService.MakePiece(`Piece{k}`, piece, frame)
		placeholder = placeholder or grey
		model.Parent = container
	end
	container.WorldPivot = frame
	Footings.TryApply(container) -- retour PS5 du 2026-12-08 : école, hôtel, bar, cabane et annexes sur la pente
	stamp(container, plate, building, stepLook.appear, appearAt)
	if placeholder then
		container:SetAttribute(VATTR.Placeholder, true)
	end
	container.Parent = session.folder
	session.pieces[plate] = container
	if building == "Treehouse" and step == 1 then
		local ok, err = pcall(buildGrove, session, site)
		if not ok then
			warn(`[V1] clairière du chalet : {err}`)
		end
	end
end

-- Collisions `Belt_1..3` du tapis : vitesse le long de leur tronçon (Belt_<k-1> -> Belt_<k>), vers le haut.
local function driveBelt(carpet: Instance)
	local colliders = carpet:FindFirstChild("Colliders", true)
	if colliders == nil then
		return
	end
	for k = 1, 3 do
		local part = colliders:FindFirstChild(`Belt_{k}`)
		local from = VillageMarkers.Find(carpet, `Belt_{k - 1}`)
		local to = VillageMarkers.Find(carpet, `Belt_{k}`)
		if part and part:IsA("BasePart") and from and to then
			local delta = to.WorldPosition - from.WorldPosition
			if delta.Magnitude > 0.01 then
				part.AssemblyLinearVelocity = delta.Unit * V1Look.BeltSpeedStuds
			end
		end
	end
end

-- Tapis de l'école (2026-12-10, palier 1 « bois ») : premier modèle importé de V1Rules.LookPaths(carpetLooks,
-- carpetVersion), mêmes boîtes de repli ; aucun modèle importé : `ground.carpet` tel quel (son modèle, sinon ses blocs).
local function carpetPiece(ground: V1Look.V1GroundLook): Village.VillagePiece
	for _, path in V1Rules.LookPaths(ground.carpetLooks, ground.carpetVersion) do
		if BuildingModels.HasAsset(path) then
			return { asset = path, at = ground.carpet.at, yaw = ground.carpet.yaw, boxes = ground.carpet.boxes }
		end
	end
	return ground.carpet
end

-- Terrain fixe d'un bâtiment (école : terrain des débutants + tapis), posé dès ground.fromStep.
local function placeGround(session: Session, v1: number, building: string, appearAt: number)
	local look = lookOf(building)
	local ground = if look then look.ground else nil
	if ground == nil or session.grounds[building] or V1Rules.StepsOwned(v1, building) < ground.fromStep then
		return
	end
	local frame = groundFrame(session.index)
	if frame == nil then
		return
	end
	local container = Instance.new("Model")
	container.Name = `Plate_{V1Look.GroundPlate}`
	local terrain, greyGround = VillageService.MakePiece("Ground", ground.piece, frame)
	terrain.Parent = container
	local markers = VillageMarkers.Read(terrain)
	local carpetAt = frame * (markers.Carpet_1 or ground.carpetFallback)
	local carpet, greyCarpet = VillageService.MakePiece("Carpet", carpetPiece(ground), carpetAt)
	if not greyCarpet then
		for _, sign in ground.carpetSigns or {} do
			BuildingModels.AddSign(carpet, { part = sign.part, text = sign.text, facing = carpetAt.LookVector })
		end
	end
	carpet.Parent = container
	container.WorldPivot = frame
	stamp(container, V1Look.GroundPlate, building, "Rise", appearAt)
	if greyGround or greyCarpet then
		container:SetAttribute(VATTR.Placeholder, true)
	end
	container.Parent = session.folder
	driveBelt(carpet)
	session.grounds[building] = container
end

local function syncScaffolds(session: Session, v1: number, building: string)
	local look = lookOf(building)
	local config = V1Rules.Config(building)
	if look == nil or config == nil then
		return
	end
	local current = session.scaffolds[building]
	local visible = V1Rules.ScaffoldsVisible(v1, building, look.scaffoldUntil)
	if not visible and current then
		for _, model in current do
			model:Destroy()
		end
		session.scaffolds[building] = nil
	elseif visible and current == nil then
		local frame = buildingFrame(session.index, building, V1Rules.SiteOf(v1, building))
		if frame == nil then
			return
		end
		-- Repères `Scaffold_*` / `Pile_*` du modèle de l'étape 1 (modules du grand chalet), sinon scaffoldOffsets.
		local first = look.steps[1].pieces[1]
		local asset = if first then BuildingModels.FindAsset(first.asset) else nil
		local markers = if asset then VillageMarkers.Read(asset) else {}
		local list: { Model } = {}
		for _, entry in
			VillageArtRules.ScaffoldLayout(markers, look.scaffoldOffsets, look.scaffoldPiles, Village.Scaffold.asset)
		do
			local base = if entry.kind == "Pile" then Village.Pile else Village.Scaffold
			local piece: Village.VillagePiece = { asset = entry.asset, at = Vector3.zero, boxes = base.boxes }
			local model = VillageService.MakePiece(`Scaffold_{building}_{entry.name}`, piece, frame * entry.cframe)
			model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
			model.Parent = session.folder
			table.insert(list, model)
		end
		session.scaffolds[building] = list
	end
end

local function clearBuildings(session: Session)
	restoreGrove(session)
	for _, model in session.pieces do
		model:Destroy()
	end
	table.clear(session.pieces)
	for _, model in session.grounds do
		model:Destroy()
	end
	table.clear(session.grounds)
	for _, list in session.scaffolds do
		for _, model in list do
			model:Destroy()
		end
	end
	table.clear(session.scaffolds)
end

-- ===== Plaques (Station/Pad_V1_<…>, lues par le client comme les autres plaques) =====

local function visibleOf(data: any): { V1VisiblePlate }
	-- Test PS5 du 14/12 (option A cachée) : plaques d'un palier fermé ni posées ni vendues (clé de visibilité relue
	-- chaque seconde : un palier qui s'ouvre les fait apparaître).
	return V1Rules.Visible(v1Of(data), contextOf(data), lookInfo(), MultRules.OpenTier(data))
end

local function keyOf(list: { V1VisiblePlate }): string
	local parts: { string } = {}
	for _, entry in list do
		table.insert(parts, `{entry.padId}:{entry.state}`)
	end
	return table.concat(parts, ",")
end

local function syncPlates(player: Player, session: Session, data: any)
	local station = ValleyService.GetStationFolder(session.index)
	local list = visibleOf(data)
	session.visibleKey = keyOf(list)
	local wanted: { [string]: V1VisiblePlate } = {}
	for _, entry in list do
		wanted[entry.padId] = entry
	end
	for padId, model in session.plates do
		if wanted[padId] == nil or model.Parent == nil then
			model:Destroy()
			session.plates[padId] = nil
		end
	end
	if station == nil then
		return
	end
	for padId, entry in wanted do
		local model = session.plates[padId]
		if model == nil then
			local cframe = plateCFrame(session.index, entry.building, entry.site)
			if cframe == nil then
				continue
			end
			local look = lookOf(entry.building)
			model = PadModels.CreatePad("Work", cframe)
			model.Name = `Pad_{padId}`
			model:SetAttribute(PADATTR.PadId, padId)
			model:SetAttribute(PADATTR.OwnerUserId, player.UserId)
			model:SetAttribute(PADATTR.Lane, "Work")
			model:SetAttribute(PADATTR.Price, entry.price)
			model:SetAttribute(PADATTR.HoldSeconds, LookRules.HoldSeconds(entry.price))
			model:SetAttribute(PADATTR.Icon, if look then look.icon else entry.building)
			model:SetAttribute(PADATTR.Size, PadRules.Side.Work)
			model:SetAttribute(VATTR.Plate, entry.plate)
			model.Parent = station
			session.plates[padId] = model
		end
		local placed = model :: Model
		placed:SetAttribute(PADATTR.State, entry.state)
		placed:SetAttribute(PADATTR.Condition, entry.condition)
	end
end

local function clearPlates(session: Session)
	for _, model in session.plates do
		model:Destroy()
	end
	table.clear(session.plates)
	session.visibleKey = ""
end

-- ===== État publié =====

local function publish(player: Player)
	local data = profileData(player)
	if data then
		player:SetAttribute(PATTR.V1State, v1Of(data))
	end
end

-- Prime d'ouverture manquante (crédit refusé lors de l'achat, ex. plafond du solde) : nouvel essai.
local function settleOpenBonus(player: Player, data: any)
	for building, objective in OPEN_OBJECTIVE do
		if V1Rules.IsDone(v1Of(data), building) and not ObjectiveService.IsCompleted(player, objective) then
			local ok, refusal = ObjectiveService.Complete(player, objective)
			if not ok then
				warn(`[V1] {player.UserId} : prime {objective} non versée ({refusal})`)
			end
		end
	end
end

local function rebuild(player: Player)
	local session = sessions[player]
	local data = profileData(player)
	if session == nil or data == nil then
		return
	end
	clearBuildings(session)
	clearPlates(session)
	local v1 = v1Of(data)
	for building in V1Look.Buildings do
		for step = 1, V1Rules.StepsOwned(v1, building) do
			placeStep(session, v1, building, step, 0)
		end
		placeGround(session, v1, building, 0)
		syncScaffolds(session, v1, building)
		applyWorksite(session, v1, building)
	end
	if V1Rules.StepsOwned(v1, "Treehouse") == 0 then
		clearOffered(session)
	end
	syncPlates(player, session, data)
	publish(player)
end

local function setV1(player: Player, data: any, v1: number)
	data.v1 = v1
	PlayerDataService.MarkDirty(player)
	player:SetAttribute(PATTR.V1State, v1)
end

-- ===== Achat =====

-- Visuel d'un achat payé (sous pcall) : avatars hors des emprises, étape (et terrain) posés, échafaudages, échelle,
-- plaques.
local function showPurchase(player: Player, session: Session, data: any, building: string, step: number, site: number)
	local v1 = v1Of(data)
	local now = Workspace:GetServerTimeNow()
	local spot = ejectSite(building, site)
	if spot then
		VillageService.Eject(session.index, spot)
	end
	local look = lookOf(building)
	if look and look.ground and look.ground.fromStep == step then
		VillageService.Eject(session.index, ValleyTemplate.SchoolGround)
		placeGround(session, v1, building, now)
	end
	placeStep(session, v1, building, step, now)
	syncScaffolds(session, v1, building)
	applyWorksite(session, v1, building)
	syncPlates(player, session, data)
end

local function buy(player: Player, padId: string, skipReach: boolean?): (boolean, any, number?, number?)
	local data = profileData(player)
	if data == nil then
		return false, "NotLoaded", nil, nil
	end
	local session = sessions[player]
	if
		session == nil
		or not ValleyService.IsOccupiedBy(player)
		or ValleyService.GetValleyIndex(player) ~= session.index
	then
		return false, "NotOwner", nil, nil
	end
	if ConstructionService.IsInMaintenance(player) then
		return false, "Maintenance", nil, nil
	end
	local before = v1Of(data)
	-- DEC-136 point 2 : bon de −20 % des coffres (ÉTEINT au lancement : prix et solde inchangés).
	local ctx = contextOf(data)
	ctx.cents = ChestBonusService.CouponBalance(player, ctx.cents)
	local ok, refusal, price, plate, site = V1Rules.CheckBuy(before, padId, ctx, lookInfo(), MultRules.OpenTier(data))
	if not ok or price == nil or plate == nil or site == nil then
		return false, refusal, price, nil
	end
	local building = V1Rules.BuildingOf(plate) :: string
	local step = V1Rules.StepOf(plate) :: number
	local cframe = plateCFrame(session.index, building, site)
	if cframe == nil then
		return false, "Invalid", price, nil
	end
	if skipReach ~= true then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local at = cframe.Position + Vector3.new(0, 3, 0)
		if root == nil or not root:IsA("BasePart") or (root.Position - at).Magnitude > V1Look.PlateReachStuds then
			return false, "TooFar", price, nil
		end
	end
	-- État avant argent : plaque (et site de la 1re étape) écrits AVANT le débit, défaits s'il échoue.
	local siteBefore = V1Rules.SiteOf(before, building)
	local marked = before
	if step == 1 then
		marked = V1Rules.WithSite(marked, building, site)
	end
	marked = V1Rules.WithPlate(marked, plate)
	data.v1 = marked
	local paid = ChestBonusService.CouponPrice(player, price)
	if not EconomyService.TryDebit(player, paid, "V1") then
		local current = V1Rules.WithoutPlate(v1Of(data), plate)
		if step == 1 then
			current = V1Rules.WithSite(current, building, siteBefore)
		end
		data.v1 = current
		return false, "Funds", price, nil
	end
	ChestBonusService.UseCoupon(player, price, paid)
	price = paid
	-- Payé : sauvegarde, état publié et XP d'abord ; le visuel ensuite sous pcall ; prime et événements enfin.
	setV1(player, data, data.v1)
	local xp = ProgressService.AwardFixed(player, "Build")
	local shown, err = pcall(showPurchase, player, session, data, building, step, site)
	if not shown then
		warn(`[V1] {player.UserId} : plaque {plate} payée, visuel en erreur : {err}`)
	end
	envCache[player] = nil
	local count = V1Rules.StepsOwned(v1Of(data), building)
	if OPEN_OBJECTIVE[building] and V1Rules.IsDone(v1Of(data), building) then
		settleOpenBonus(player, data)
	end
	fireProgress(player, { kind = "V1Plate", building = building, step = step, plate = plate, count = count })
	PlayEvents.Emit(player, "BigStepBought") -- lot G1 : école, bar d'altitude, cabane, hôtel (QUETES_V2 QH13)
	fireProgress(player, { kind = "PadsChanged" })
	print(`[V1] {player.UserId} : plaque {plate} ({price} c), {building} {count} étape(s), site {site}`)
	return true, nil, price, xp
end

function V1Service.BuyPad(player: Player, padId: string, skipReach: boolean?): (boolean, any, number?, number?)
	if not V1Rules.IsPadId(padId) then
		return false, "Invalid", nil, nil
	end
	return buy(player, padId, skipReach)
end

-- ===== Effets sur la station (VisitorService, chaque seconde) =====

-- Environnements calculés à partir de `v1` (école, hôtel) ; recalculés seulement quand `v1` change. nil sans profil ou
-- en quarantaine de reconstruction (modèles absents).
local function envOf(player: Player): { v1: number, env: SchoolEnv?, hotel: HotelEnv?, altBar: AltBarEnv? }?
	local data = profileData(player)
	if data == nil or ConstructionService.IsInMaintenance(player) then
		return nil
	end
	local v1 = v1Of(data)
	local cached = envCache[player]
	if cached and cached.v1 == v1 then
		return cached
	end
	local entry = {
		v1 = v1,
		env = V1Rules.SchoolEnv(v1),
		hotel = V1Rules.HotelEnv(v1),
		altBar = V1Rules.AltBarEnv(v1),
	}
	envCache[player] = entry
	return entry
end

-- Environnement de l'école (élèves au tapis, cours) ; nil sans école, profil absent ou quarantaine.
function V1Service.GetSchoolEnv(player: Player): SchoolEnv?
	local entry = envOf(player)
	return if entry then entry.env else nil
end

-- Lot V1-4 : hôtel ouvert (arrivées en plus pour la simulation) ; nil sans hôtel fini.
function V1Service.GetHotelEnv(player: Player): HotelEnv?
	local entry = envOf(player)
	return if entry then entry.hotel else nil
end

-- Lot V1-3 : bar d'altitude ouvert (achats au sommet du télésiège dans la simulation) ; nil sans bar.
function V1Service.GetAltBarEnv(player: Player): AltBarEnv?
	local entry = envOf(player)
	return if entry then entry.altBar else nil
end

-- ===== Cabane : point d'apparition (lot V1-3) =====

-- Apparition à la cabane choisie ET cabane finie.
function V1Service.GetSpawnTreehouse(player: Player): boolean
	local data = profileData(player)
	return data ~= nil and V1Rules.SpawnTreehouse(v1Of(data))
end

-- Choix d'apparition (SummitService, Remote SpawnChoose). `on` seulement si la cabane est FINIE (refus "Locked") ; état
-- écrit en un pas synchrone, sauvegarde demandée. Renvoie (ok, refus?).
function V1Service.SetSpawnTreehouse(player: Player, on: boolean): (boolean, string?)
	local data = profileData(player)
	if data == nil then
		return false, "NotLoaded"
	end
	local before = v1Of(data)
	if on and not V1Rules.IsDone(before, "Treehouse") then
		return false, "Locked"
	end
	local after = V1Rules.WithSpawnTreehouse(before, on)
	if after ~= before then
		setV1(player, data, after)
	end
	return true, nil
end

-- Point d'apparition « Cabane » : repère `Spawn` du modèle de l'étape 2 (repli : repère du bâtiment), 3 studs au-dessus
-- de la terrasse. nil si le choix n'est pas posé, la cabane pas finie ou pas encore construite dans la vallée.
function V1Service.GetSpawnCFrame(player: Player): CFrame?
	local session = sessions[player]
	local data = profileData(player)
	local look = lookOf("Treehouse")
	local config = V1Rules.Config("Treehouse")
	if session == nil or data == nil or look == nil or config == nil or not V1Rules.SpawnTreehouse(v1Of(data)) then
		return nil
	end
	local piece = session.pieces[config.Steps[#config.Steps].Plate]
	if piece == nil then
		return nil
	end
	local marker = if look.spawnMarker then VillageMarkers.Find(piece, look.spawnMarker) else nil
	local base = if marker then marker.WorldCFrame else piece:GetPivot() * (look.spawnFallback or CFrame.identity)
	return base + Vector3.new(0, 3, 0)
end

-- ===== Cabane finie : repère et chocolat d'Émile (lot V1-3 bis) =====

-- Pivot (au sol, plateforme à 11 studs au-dessus) de l'étape 2 posée ; nil si la cabane n'est pas finie ou pas encore
-- construite dans la vallée (TreehouseService : « dans la cabane »).
function V1Service.GetTreehouseFrame(player: Player): CFrame?
	local session = sessions[player]
	local data = profileData(player)
	local config = V1Rules.Config("Treehouse")
	if session == nil or data == nil or config == nil or not V1Rules.IsDone(v1Of(data), "Treehouse") then
		return nil
	end
	local piece = session.pieces[config.Steps[#config.Steps].Plate]
	return if piece then piece:GetPivot() else nil
end

-- Lot 11 : zone « dans le chalet » du chalet dans l'arbre fini : repère `InsideZone` (monde) et attribut `InsideSize`
-- du modèle de l'étape 2 ; (nil, nil) drapeau éteint (ancienne cabane) ou repère absent (TreehouseService garde le
-- cylindre).
function V1Service.GetTreehouseInside(player: Player): (CFrame?, Vector3?)
	local session = sessions[player]
	local data = profileData(player)
	local config = V1Rules.Config("Treehouse")
	-- QA 2026-12-11 : drapeau éteint, l'ancienne cabane (qui porte aussi InsideZone / InsideSize) garde le cylindre.
	local on = NewStartLayout.IsOn()
	if not on or session == nil or data == nil or config == nil or not V1Rules.IsDone(v1Of(data), "Treehouse") then
		return nil, nil
	end
	local piece = session.pieces[config.Steps[#config.Steps].Plate]
	local marker = if piece then VillageMarkers.Find(piece, V1Look.Cabin.InsideMarker) else nil
	if piece == nil or marker == nil then
		return nil, nil
	end
	for _, descendant in piece:GetDescendants() do
		local size = V1Rules.InsideBoxSize(on, descendant:GetAttribute(V1Look.Cabin.InsideSizeAttribute))
		if size then
			return marker.WorldCFrame, size
		end
	end
	return nil, nil
end

-- Cabane finie et chocolat du jour UTC `today` pas encore reçu.
function V1Service.ChocolateReady(player: Player, today: number): boolean
	local data = profileData(player)
	return data ~= nil and V1Rules.ChocolateReady(v1Of(data), today)
end

-- Marque le chocolat du jour reçu (jour écrit AVANT que le boost soit donné : « état avant récompense »). Faux si déjà
-- reçu aujourd'hui, cabane pas finie ou profil absent. Le profil est sauvegardé (MarkDirty).
function V1Service.ClaimChocolate(player: Player, today: number): boolean
	local data = profileData(player)
	if data == nil or not V1Rules.ChocolateReady(v1Of(data), today) then
		return false
	end
	local before = v1Of(data)
	local after = V1Rules.WithChocolateDay(before, today)
	if after == before then
		return false
	end
	setV1(player, data, after)
	return true
end

-- Studio (MET_Debug "Chocolate reset") : le chocolat d'aujourd'hui redevient disponible.
function V1Service.ResetChocolateForDebug(player: Player): boolean
	local data = profileData(player)
	if not IS_STUDIO or not PlayerDataService.CanResetProfile() or data == nil then
		return false
	end
	setV1(player, data, V1Rules.WithChocolateDay(v1Of(data), 0))
	return true
end

-- ===== Hôtel : une nuit payée à chaque aube (lot V1-4) =====

-- Nuit payée au joueur pour l'aube `dayIndex` : hôtel fini, station OUVERTE (fermée : 0 €, rien n'est rattrapé), une
-- seule paie par aube. Marquée AVANT le crédit. Renvoie les centimes versés (0 : rien).
local function payNight(player: Player, dayIndex: number): number
	local session = sessions[player]
	local entry = envOf(player)
	local pay = payHotelNight
	local hotel = if entry then entry.hotel else nil
	if session == nil or hotel == nil or pay == nil then
		return 0
	end
	if lastNightPaid[player] == dayIndex or not StationService.IsOpen(player) then
		return 0
	end
	-- Note de l'aube (GuideService : 0 avant la 1re visite -> occupation minimale) ; require à l'appel (aucun cycle).
	local flakes = require(script.Parent.GuideService).GetFlakes(player) or 0
	-- COFFRES_V7 §20.4 (m3) : radio, affiche et soir s'appliquent aussi à la nuit d'hôtel (1 drapeaux éteints).
	-- Lot 2 (DEC-172/173) : × achats multiplicatifs (drapeau éteint : SpendRules.Apply d'avant, inchangé).
	local cents = CustomerSpend.ApplyItems(player, V1Rules.HotelNightCents(hotel, flakes))
	if cents <= 0 then
		return 0
	end
	lastNightPaid[player] = dayIndex
	-- DEC-107 G : recette « Customer:Hotel » annoncée avant le crédit (relecture QA AN-02 ; mesure seulement).
	local paid = TelemetryService.WithCustomerNote(player, { sku = "Customer:Hotel" }, function()
		return pay(player, cents)
	end)
	if not paid then
		warn(`[V1] {player.UserId} : nuit d'hôtel de {cents} c non versée`)
		return 0
	end
	PlayEvents.Emit(player, "HotelNight") -- lot G1 : nuit payée à l'aube (QUETES_V2 QJ26)
	local rooms = 0
	for _, block in hotel.blocks do
		rooms += block.rooms
	end
	fireProgress(player, {
		kind = "HotelNight",
		cents = cents,
		rooms = rooms,
		occupancy = SnowGuideRules.HotelOccupancy(flakes),
		flakes = flakes,
	})
	print(`[V1] {player.UserId} : nuit d'hôtel +{cents} c (aube {dayIndex}, {flakes} flocon(s))`)
	return cents
end

function V1Service.GetState(player: Player): number?
	local data = profileData(player)
	return if data then v1Of(data) else nil
end

-- ===== Cycle de vie des joueurs =====

local function onOccupied(player: Player, index: number)
	local station = ValleyService.GetStationFolder(index)
	if station == nil then
		return
	end
	local old = sessions[player]
	if old then
		clearPlates(old)
		restoreGrove(old)
		old.folder:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = V1Look.FolderName
	folder.Parent = station
	sessions[player] = {
		index = index,
		folder = folder,
		pieces = {},
		grounds = {},
		scaffolds = {},
		plates = {},
		visibleKey = "",
		grove = nil,
		stashed = {},
	}
	rebuild(player)
end

local function onReleased(player: Player)
	local session = sessions[player]
	if session then
		clearPlates(session)
		restoreGrove(session)
		session.folder:Destroy()
	end
	sessions[player] = nil
	envCache[player] = nil
	lastNightPaid[player] = nil
end

-- Plaques grises qui s'ouvrent (n-ième client, télésiège…) ou apparaissent : au plus une fois par seconde, seulement
-- si la liste ou l'état change.
local function pollPlates(player: Player)
	local session = sessions[player]
	local data = profileData(player)
	if session == nil or data == nil then
		return
	end
	if keyOf(visibleOf(data)) ~= session.visibleKey then
		syncPlates(player, session, data)
		fireProgress(player, { kind = "PadsChanged" })
	end
end

-- ===== Studio (MET_Debug) =====

function V1Service.GetDebugState(player: Player): { [string]: any }
	local data = profileData(player)
	local session = sessions[player]
	if data == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local v1 = v1Of(data)
	local ctx = contextOf(data)
	local guide = data.guide
	local flakesNow = if typeof(guide) == "table" and typeof(guide.flakes) == "number" then guide.flakes else 0
	local buildings: { [string]: any } = {}
	for building in V1Look.Buildings do
		buildings[building] = {
			steps = V1Rules.StepsOwned(v1, building),
			site = V1Rules.SiteOf(v1, building),
			condition = V1Rules.Condition(v1, building, ctx),
			scaffolds = if session and session.scaffolds[building] then #session.scaffolds[building] else 0,
		}
	end
	local visible: { string } = {}
	for _, entry in visibleOf(data) do
		table.insert(visible, `{entry.padId} {entry.state} {entry.condition} ({entry.price} c)`)
	end
	return {
		ok = true,
		v1 = v1,
		decoded = V1Save.Decode(v1),
		skiersWelcomed = ctx.skiersWelcomed,
		chairlift = ctx.chairlift,
		buildings = buildings,
		visible = visible,
		school = V1Service.GetSchoolEnv(player),
		hotel = V1Service.GetHotelEnv(player),
		altBar = V1Service.GetAltBarEnv(player),
		spawnTreehouse = V1Service.GetSpawnTreehouse(player),
		hotelNightCents = V1Rules.HotelNightCents(V1Service.GetHotelEnv(player), flakesNow),
		lastNight = lastNightPaid[player],
		openBonus = ObjectiveService.IsCompleted(player, "OpenSkiSchool"),
		openAltBar = ObjectiveService.IsCompleted(player, "OpenAltBar"),
		openHotel = ObjectiveService.IsCompleted(player, "OpenHotel"),
		thirdSlope = ObjectiveService.IsCompleted(player, "ThirdSlope"),
		students = player:GetAttribute(PATTR.SchoolStudents),
		valley = if session then session.index else nil,
		pieces = if session then #session.folder:GetChildren() else 0,
	}
end

-- Pose les `n` premières étapes d'un bâtiment SANS débit, SANS XP et SANS prime (le bit est le record : ces étapes ne
-- paieront jamais d'XP ensuite ; la prime d'ouverture, elle, sera versée au prochain chargement si l'école est finie).
function V1Service.SetStepsForDebug(player: Player, building: string, n: number, site: number?): boolean
	local data = profileData(player)
	local config = V1Rules.Config(building)
	if
		not IS_STUDIO
		or not PlayerDataService.CanResetProfile()
		or data == nil
		or config == nil
		or lookOf(building) == nil
		or typeof(n) ~= "number"
	then
		return false
	end
	local v1 = v1Of(data)
	for _, step in config.Steps do
		v1 = V1Rules.WithoutPlate(v1, step.Plate :: V1PlateId)
	end
	for k = 1, math.clamp(math.floor(n), 0, #config.Steps) do
		v1 = V1Rules.WithPlate(v1, config.Steps[k].Plate :: V1PlateId)
	end
	-- Un agrandissement suit le site de son bâtiment de base : jamais de choix de site ici (lot V1-6).
	if V1Rules.BaseBuilding(building) == nil then
		v1 = V1Rules.WithSite(v1, building, if typeof(site) == "number" then site else 1)
	end
	setV1(player, data, v1)
	envCache[player] = nil
	rebuild(player)
	fireProgress(player, { kind = "PadsChanged" })
	return true
end

-- Studio : déclenche la paie d'une nuit tout de suite (mêmes règles : hôtel fini, station ouverte, une seule paie par
-- `dayIndex` : passer un autre jour pour en payer une 2e). Renvoie les centimes versés.
function V1Service.HotelNightForDebug(player: Player, dayIndex: number?): number
	if not IS_STUDIO or not PlayerDataService.CanResetProfile() or profileData(player) == nil then
		return 0
	end
	return payNight(player, if typeof(dayIndex) == "number" then dayIndex else os.time())
end

-- Remet `v1` à 0 (toutes les plaques V1) ; le reste du profil n'est pas touché (les primes déjà versées le restent).
-- MET_Debug « NewStart » (lot 11) : bâtiments V1 reposés (chalet dans l'arbre déplacé ou non, clairière) après un
-- changement du drapeau. Faux si la session n'existe pas.
function V1Service.RebuildForDebug(player: Player): boolean
	if sessions[player] == nil then
		return false
	end
	rebuild(player)
	return true
end

function V1Service.ResetForDebug(player: Player): boolean
	local data = profileData(player)
	if not IS_STUDIO or not PlayerDataService.CanResetProfile() or data == nil then
		return false
	end
	setV1(player, data, 0)
	envCache[player] = nil
	rebuild(player)
	fireProgress(player, { kind = "PadsChanged" })
	return true
end

-- ===== Init / Start =====

function V1Service.Init()
	payHotelNight = EconomyService.IssueHotelPayer()
end

function V1Service.Start()
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		publish(player)
		local data = profileData(player)
		if data then
			settleOpenBonus(player, data)
		end
		if sessions[player] then
			rebuild(player)
		end
	end)
	ValleyService.ValleyOccupied:Connect(function(player: Player, index: number)
		local ok, err = pcall(onOccupied, player, index)
		if not ok then
			warn(`[V1] {err}`)
		end
	end)
	-- Lot V1-4 : à chaque aube, les clients de l'hôtel règlent leur nuit (au plus une fois par aube et par station).
	DayCycleService.Dawn:Connect(function(dayIndex: number)
		for player in sessions do
			local ok, err = pcall(payNight, player, dayIndex)
			if not ok then
				warn(`[V1] nuit d'hôtel : {err}`)
			end
		end
	end)
	ValleyService.ValleyReleased:Connect(onReleased)
	Players.PlayerRemoving:Connect(onReleased)
	for _, player in Players:GetPlayers() do
		publish(player)
		local index = ValleyService.GetValleyIndex(player)
		if index and ValleyService.IsOccupiedBy(player) and sessions[player] == nil then
			task.spawn(onOccupied, player, index)
		end
	end
	task.spawn(function()
		while true do
			task.wait(V1Look.UnlockPollSeconds)
			for player in sessions do
				local ok, err = pcall(pollPlates, player)
				if not ok then
					warn(`[V1] {err}`)
				end
			end
		end
	end)
end

return V1Service
