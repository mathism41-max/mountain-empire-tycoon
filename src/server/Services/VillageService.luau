--!strict
-- VillageService : village de montagne construit plaque par plaque (DEC-043, DEC-048, DEC-060, DEC-062, DEC-063) : ouverture au 1 000e client, plaques (3 achats ouverts, 4 plaques au plus), achat des étapes, déplacement gratuit d'un grand bâtiment, effets sur la station (env.village), décor de la vallée (portails du tunnel, voie, maisons endormies), bâtiments de l'Art ou blocs de secours. Propriétaire : lead-luau-developer.
--
-- Spec : docs/design/VILLAGE.md v1.1 (§2.3, §3, §5, §7, §8). Règles PURES : Utilities/VillageRules (sauvegarde `vg`,
-- plaques visibles, achat, déplacement, effets, maisons, train). Valeurs : Config/EconomyVillage ; positions :
-- Config/ValleyTemplate.Village ; aspect : Config/Village. docs/TechnicalArchitecture.md « Village de montagne, lot 1 ».
--
-- Garanties (skill roblox-security-review) :
-- - SEUL écrivain du champ `vg` (un entier, VILLAGE.md §7). Champ remplacé en un pas synchrone ; MarkDirty après
--   chaque écriture. Lit stats.skiersWelcomed (écrit par VisitorService) sans jamais l'écrire.
-- - Ouverture : AUCUNE Remote. Boucle serveur (1 / s) : stats.skiersWelcomed >= UnlockClients et village fermé ->
--   bit « ouvert » (= intro vue), ProgressEvent VillageOpened, plaques. Le client ne peut ni réclamer ni rejouer.
-- - Achat (PadBuy("Village_<n>_<A|B>") routé par PadService) : profil chargé ("NotLoaded") ; SA vallée occupée
--   ("NotOwner" : un visiteur ou un collaborateur ne peut rien acheter, D8) ; quarantaine ("Maintenance") ;
--   VillageRules.CheckBuy (plaque connue, site 1..2, village ouvert, pas déjà achetée, étape précédente possédée, plaque
--   parmi les plaques visibles, prix de la Config, fonds) ; personnage à PlateReachStuds de la plaque (distance 3D
--   SERVEUR, "TooFar"). « État avant argent » : bit de la plaque (et site B d'une 1re étape) écrit AVANT le débit
--   "Village", défait si le débit échoue. XP une fois (le bit est le record) : "Build" 15 %, "Step" 5 % (décors). Ni
--   démolition ni remboursement. Aucun revenu par seconde (D11) : les effets passent par la simulation des clients.
-- - VillageMove(building, site) : schéma Utilities/VillageRequests ; profil, SA vallée, quarantaine, 1re étape
--   possédée, site différent (VillageRules.CheckMove) ; gratuit ; avatars présents dans l'ancienne et la nouvelle
--   emprise déplacés à la sortie.
-- - Décor fixe de chaque vallée (Valley_<i>/Village, posé au démarrage, jamais sauvegardé) : terrain du tunnel creusé
--   (Terrain:FillBlock Air dans CarveCenter / CarveSize du portail), 2 portails, 2 rails (greybox), 12 maisons
--   endormies ; maisons réveillées = VillageRules.HousesAwake(vg de l'occupant), 0 sans occupant.
-- - Bâtiments, échafaudages et plaques du joueur dans sa Station (Station/Village, Station/Pad_Village_*), vidée par
--   ValleyService à son départ. Modèle de l'Art `MET_Assets.Village.MET_Village_<Nom>` s'il existe, sinon boîtes grises
--   sans collision (attribut VillagePlaceholder). Effet « sortie de neige » joué par les clients (VillageController).
--
-- API publique (serveur) :
--   VillageService.BuyPad(player, padId, skipReach?): (ok, refus?, prix?, xp?)   -- PadService (Remote PadBuy)
--   VillageService.GetEnv(player): VisitorTypes.VillageEnv?                    -- VisitorService (chaque seconde)
--   VillageService.GetState(player): number?                                   -- `vg`
--   VillageService.GetDebugState(player) / OpenForDebug / SetPlatesForDebug / ResetForDebug (Studio, MET_Debug)
--   VillageService.MakePiece / GroundY / SiteFrame(index, site, key) / Eject(index, site)  -- moteur réutilisé par V1Service
-- Lotissements (DEC-068, VILLAGE_V2_ETOILES §3-§4) : 6 lotissements de 6 maisons, champ `vl` (bit n - 1), SEUL écrivain.
--   Une seule plaque ouverte à la fois (« Village_Lot<n> », VillageRules.NextLot) : les 25 plaques du village possédées,
--   puis dans l'ordre. Achat par la MÊME Remote PadBuy (BuyPad), mêmes contrôles que le village (profil, SA vallée,
--   quarantaine, verrou, VillageRules.CheckBuyLot : numéro, possédé, ouvert, fonds ; prix lu dans la Config ; personnage
--   à PlateReachStuds). État avant argent (bit écrit puis défait si le débit échoue). XP "Build" une fois. Effet : clients
--   seulement (VillageRules.Env : arrivalsPct + lotissements). Maisons : modèles d'habitation existants (maison endormie, chalet d'hôtes
--   pour quelques maisons, Config/Village.HouseLot / LotLodges ; boîtes grises si un modèle manque), sorties de la neige l'une après l'autre (écart EconomyVillage.LotHouseStaggerSeconds).
--   ProgressEvent "VillageLot" (count, plate). Attribut Player : VillageLots (`vl`).
-- Verrou (lot 3) : pendant Config/Village.CinematicLockSeconds après l'ouverture ou le 25e achat, achats (PadBuy) et
--   déplacements (VillageMove) du village sont refusés "Busy" (horloge serveur).
-- Niveaux 2 et 3 des commerces (DEC-087, VILLAGE_NIVEAUX, contrat Types/VillageLevels) : champ `vn` (12 bits, schéma
--   v15), SEUL écrivain. Une plaque « Village_N<n> » par commerce construit (VillageLevelRules.Visible), devant sa
--   façade (VillageLevelRules.PadPoint), grise « Clients<N> » avant le N-ième client (boucle 1 / s, aucune Remote).
--   Achat par PadBuy (BuyPad) : mêmes gardes que le village + VillageLevelRules.CheckBuy (ordre, N-ième client, prix
--   de la Config, fonds), distance serveur, état avant argent sur `vn`, XP "BuildingLevel" (niveau fini) ou "Step"
--   (1re étape d'un niveau en 2 étapes), une fois. Effets : VillageLevelRules.ShopOverrides dans VillageRules.Env (part
--   et prix remplacés) ; beauté du village + 5 par plaque et meilleur niveau poussés à BeautyService (paliers).
--   Pièces Station/Village/Level_<id> (kit village, sans collision ni lumière ; module d'étage seulement si le modèle
--   porte le repère Village.LevelStoreyMarker). ProgressEvent "VillageLevel" (plate, count, level). Attribut Player :
--   VillageLevels (`vn`). Studio : SetLevelsForDebug(player, n) ; ResetForDebug remet aussi `vn` à 0.
-- Remote : VillageMove -> ActionResult. ProgressEvent : VillageOpened, VillagePlate (count, plate), PadsChanged.
-- Attribut Player : VillageState (`vg`), VillageLots (`vl`, DEC-068), VillageLevels (`vn`, DEC-087).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local BuildingModels = require(Shared.Utilities.BuildingModels)
local ClientContract = require(Shared.Types.ClientContract)
local EconomyVillage = require(Shared.Config.EconomyVillage)
local Footings = require(Shared.Utilities.Footings)
local LookRules = require(Shared.Utilities.LookRules)
local MultRules = require(Shared.Utilities.MultRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local PadModels = require(Shared.Utilities.PadModels)
local PadRules = require(Shared.Utilities.PadRules)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local Village = require(Shared.Config.Village)
local VillageLevelRules = require(Shared.Utilities.VillageLevelRules)
local VillageMarkers = require(Shared.Utilities.VillageMarkers)
local VillageRequests = require(Shared.Utilities.VillageRequests)
local VillageRules = require(Shared.Utilities.VillageRules)
local VisitorTypes = require(Shared.Types.Visitor)
local World = require(Shared.Config.World)

local BeautyService = require(script.Parent.BeautyService)
local ChestBonusService = require(script.Parent.ChestBonusService)
local ConstructionService = require(script.Parent.ConstructionService)
local EconomyService = require(script.Parent.EconomyService)
local MovementService = require(script.Parent.MovementService)
local PlayEvents = require(script.Parent.PlayEvents)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)
local ValleyService = require(script.Parent.ValleyService)

type ActionResult = ClientContract.ActionResult
type VillageSite = ValleyTemplate.VillageSite

local PATTR = ClientContract.PlayerAttributes
local PADATTR = ClientContract.PadAttributes
local VATTR = ClientContract.VillageAttributes
local S = World.StudsPerMeter
local IS_STUDIO = RunService:IsStudio()
local LAYOUT = ValleyTemplate.Village
local SCULPT = ValleyTemplate.Sculpt
local ROOT_LIFT = 5 -- studs : racine du personnage au-dessus du sol à la sortie
local EJECT_MARGIN = 1 -- studs autour d'une emprise
local LAMP_CLEAR_STUDS = 2 -- studs : rayon dégagé autour d'un lampadaire posé (poteau 2 × 2)

type Session = {
	index: number,
	folder: Folder, -- Station/Village : bâtiments et échafaudages du joueur
	pieces: { [number]: Model }, -- index de plaque -> Model « Plate_<id> »
	scaffolds: { [string]: { Model } },
	plates: { [string]: Model }, -- Station/Pad_Village_<n>_<A|B> et Pad_Village_Lot<n>
	lots: { [number]: { Model } }, -- DEC-068 : n -> maisons du lotissement posées dans Station/Village
	levels: { [number]: Model }, -- DEC-087 : n -> pièces de la plaque de niveau n (Station/Village/Level_<id>)
	levelKey: string, -- DEC-087 : clé des plaques de niveau visibles (VillageLevelRules.VisibleKey), boucle 1 / s
}

type Decor = {
	folder: Folder, -- Valley_<i>/Village : décor fixe de la vallée
	houses: { Model },
	awake: number,
}

local VillageService = {}

local sessions: { [Player]: Session } = {}
-- Lot 3 : os.clock() de fin du verrou des cinématiques du village (ouverture, 25e achat) ; achats et déplacements
-- refusés "Busy" jusque-là (comme le grand chalet ; le serveur ne sait pas si la cinématique a été passée).
local lockedUntil: { [Player]: number } = {}
local decors: { [number]: Decor } = {}
local groundCache: { [number]: { [string]: number } } = {} -- vallée -> clé de place -> hauteur MONDE du sol
type EnvCache = {
	vg: number,
	vl: number,
	vn: number,
	arrivals: number?,
	share: number?,
	env: VisitorTypes.VillageEnv,
}
local envCache: { [Player]: EnvCache } = {}

-- ===== Outils =====

local function profileData(player: Player): any
	local profile = PlayerDataService.GetProfile(player)
	return if profile then profile.Data else nil
end

local function sendResult(player: Player, result: ActionResult)
	Net.FireClient(Network.Names.ActionResult, player, result)
end

local function fireProgress(player: Player, event: { [string]: any })
	Net.FireClient(Network.Names.ProgressEvent, player, event)
end

local function anchorAll(root: Instance)
	if root:IsA("BasePart") then
		root.Anchored = true
		root.CanTouch = false
	end
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanTouch = false
		end
	end
end

-- Pièce grise sans collision (bloc de secours).
local function greyPart(name: string, entry: Village.VillageBox, cframe: CFrame, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = entry.size
	part.CFrame = cframe * CFrame.new(entry.center)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Color = entry.color or Village.PlaceholderColor
	part.Material = if entry.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Parent = parent
	return part
end

-- Pièce de l'Art (`piece.asset`) posée par son pivot sur `frame` × décalage de la pièce, sinon ses boîtes grises.
-- Renvoie le Model (non rangé) et vrai si c'est un bloc de secours.
local function makePiece(name: string, piece: Village.VillagePiece, frame: CFrame): (Model, boolean)
	local at = frame * CFrame.new(piece.at) * CFrame.Angles(0, math.rad(piece.yaw or 0), 0)
	local asset = BuildingModels.FindAsset(piece.asset)
	local model = Instance.new("Model")
	model.Name = name
	if asset then
		local copy = asset:Clone()
		anchorAll(copy)
		copy.Parent = model
		if copy:IsA("Model") then
			copy:PivotTo(at)
		elseif copy:IsA("BasePart") then
			copy.CFrame = at * CFrame.new(0, copy.Size.Y / 2, 0)
		end
		model.WorldPivot = at
		return model, false
	end
	for k, entry in piece.boxes do
		greyPart(`Box{k}`, entry, at, model)
	end
	model.WorldPivot = at
	model:SetAttribute(VATTR.Placeholder, true)
	return model, true
end

-- Hauteur MONDE du sol au point local `p` (studs) de la vallée `index` (rayon sur le terrain, mis en cache par vallée).
local function groundY(index: number, p: Vector2, key: string): number?
	local cache = groundCache[index]
	if cache == nil then
		cache = {}
		groundCache[index] = cache
	end
	local cached = cache[key]
	if cached then
		return cached
	end
	local hit = ValleyService.ToWorld(index, p)
	local origin = ValleyService.GetOriginCFrame(index)
	if hit == nil and origin == nil then
		return nil
	end
	local y = if hit then hit.Y else (origin :: CFrame).Y
	cache[key] = y
	return y
end

-- Repère d'un emplacement (centre de l'emprise, au sol, façade vers -Z local tournée de son cran).
local function siteFrame(index: number, site: VillageSite, key: string): CFrame?
	local origin = ValleyService.GetOriginCFrame(index)
	local at = Vector2.new(site.x * S, site.z * S)
	local y = groundY(index, at, key)
	if origin == nil or y == nil then
		return nil
	end
	return BuildGeometry.ObjectCFrame(origin, at, site.rot, y)
end

local function buildingSite(building: string, site: number): VillageSite?
	local spec = LAYOUT.Buildings[building]
	return if spec then spec.sites[site] or spec.sites[1] else nil
end

local function buildingFrame(index: number, building: string, site: number): CFrame?
	local spot = buildingSite(building, site)
	return if spot then siteFrame(index, spot, `{building}#{site}`) else nil
end

-- Personnages (tous les joueurs) dans l'emprise d'un emplacement : déplacés à sa sortie, regard vers l'extérieur.
local function eject(index: number, site: VillageSite)
	local origin = ValleyService.GetOriginCFrame(index)
	if origin == nil then
		return
	end
	local center = Vector2.new(site.x * S, site.z * S)
	local w, d = site.size.X, site.size.Y
	local alongZ = site.rot % 12 == 6 -- crans 6 et 18 : largeur le long de Z
	local halfX = (if alongZ then d else w) / 2 + EJECT_MARGIN
	local halfZ = (if alongZ then w else d) / 2 + EJECT_MARGIN
	local exitLocal = site.exit * S
	local target = ValleyService.ToWorld(index, exitLocal)
	if target == nil then
		-- M3 (revue QA) : rayon manqué, sortie gardée à la hauteur de la plaque (ou de l'Origin) : jamais coincé.
		local flat = origin:PointToWorldSpace(Vector3.new(exitLocal.X, 0, exitLocal.Y))
		local plate = ValleyService.ToWorld(index, site.plaque * S)
		target = Vector3.new(flat.X, if plate then plate.Y else origin.Y, flat.Z)
	end
	local hit = target :: Vector3
	local facade = ValleyTemplate.FacadeOf(site.rot)
	local away = origin:VectorToWorldSpace(Vector3.new(facade.X, 0, facade.Y))
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if character and root and root:IsA("BasePart") then
			local p = BuildGeometry.ToLocal(origin, root.Position) - center
			if math.abs(p.X) <= halfX and math.abs(p.Y) <= halfZ then
				local to = hit + Vector3.new(0, ROOT_LIFT, 0)
				character:PivotTo(CFrame.lookAt(to, to + away))
				MovementService.NoteTeleport(other) -- SEC-01 : déplacement du serveur annoncé au contrôle de vitesse (sinon : saut non annoncé, retour forcé).
			end
		end
	end
end

-- M7 (revue QA) : personnages à moins de LAMP_CLEAR_STUDS (à plat) d'un lampadaire posé : poussés vers la rue.
local function ejectFromLamps(index: number)
	local origin = ValleyService.GetOriginCFrame(index)
	if origin == nil then
		return
	end
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if character and root and root:IsA("BasePart") then
			local p = BuildGeometry.ToLocal(origin, root.Position)
			for _, lamp in LAYOUT.Lamps do
				local at = lamp * S
				if (p - at).Magnitude <= LAMP_CLEAR_STUDS + EJECT_MARGIN then
					local toward = Vector2.new(if at.X < 0 then 1 else -1, 0) -- vers l'axe de la Grand-Rue
					local out = at + toward * (LAMP_CLEAR_STUDS + 3)
					local hit = ValleyService.ToWorld(index, out)
					local flat = origin:PointToWorldSpace(Vector3.new(out.X, 0, out.Y))
					local to =
						Vector3.new(flat.X, (if hit then hit.Y else root.Position.Y - ROOT_LIFT) + ROOT_LIFT, flat.Z)
					character:PivotTo(CFrame.new(to) * root.CFrame.Rotation)
					MovementService.NoteTeleport(other) -- SEC-01 : déplacement du serveur annoncé au contrôle de vitesse (sinon : saut non annoncé, retour forcé).
					break
				end
			end
		end
	end
end

-- ===== Décor fixe de la vallée (portails, voie, maisons endormies) =====

local function setHouseAwake(model: Model, awake: boolean)
	if model:GetAttribute(VATTR.Awake) == awake then
		return
	end
	model:SetAttribute(VATTR.Awake, awake)
	local windows = model:FindFirstChild("Windows", true)
	if windows and windows:IsA("BasePart") and model:GetAttribute(VATTR.Placeholder) == true then
		windows.Color = if awake
			then Village.HouseWindowsAwakeColor
			else Village.HouseWindows.color or Village.PlaceholderColor
		windows.Material = if awake then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Light") then
			descendant.Enabled = awake
		end
	end
end

local function setHouses(index: number, count: number)
	local decor = decors[index]
	if decor == nil then
		return
	end
	decor.awake = count
	decor.folder:SetAttribute(VATTR.HousesAwake, count)
	for k, model in decor.houses do
		setHouseAwake(model, k <= count)
	end
end

local function buildDecor(index: number)
	local station = ValleyService.GetStationFolder(index)
	local origin = ValleyService.GetOriginCFrame(index)
	local valleyModel = if station then station.Parent else nil
	if origin == nil or valleyModel == nil then
		return
	end
	local old = valleyModel:FindFirstChild(Village.FolderName)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = Village.FolderName
	local decor: Decor = { folder = folder, houses = {}, awake = 0 }
	-- Hauteur du rail : rayon au milieu de la tranchée (fond plat), repli sur la forme du relief.
	local railZ = SCULPT.RailFrom.Y * S
	local railHit = ValleyService.ToWorld(index, Vector2.new(0, railZ))
	local railY = if railHit then origin:PointToObjectSpace(railHit).Y else SCULPT.RailHeight * S
	folder:SetAttribute(VATTR.RailLocalY, railY)
	-- Portails : terrain creusé d'abord (sinon la neige du relief remplit le tunnel), puis pose (Art ou boîtes grises).
	local portalAsset = BuildingModels.FindAsset(Village.PortalAsset)
	local carveCenter = Village.PortalCarveCenter
	local carveSize = Village.PortalCarveSize
	if portalAsset then
		local c, s = portalAsset:GetAttribute("CarveCenter"), portalAsset:GetAttribute("CarveSize")
		carveCenter = if typeof(c) == "Vector3" then c else carveCenter
		carveSize = if typeof(s) == "Vector3" then s else carveSize
	end
	for k, xMeters in LAYOUT.PortalX do
		local x = xMeters * S
		local pos = Vector3.new(x, railY, railZ)
		local toVillage = Vector3.new(if x > 0 then -1 else 1, 0, 0)
		local frame = origin * CFrame.lookAt(pos, pos + toVillage)
		local ok, err = pcall(function()
			Workspace.Terrain:FillBlock(frame * CFrame.new(carveCenter), carveSize, Enum.Material.Air)
		end)
		if not ok then
			warn(`[Village] Tunnel non creusé (vallée {index}) : {err}`)
		end
		local portal: Model
		if portalAsset then
			portal = Instance.new("Model")
			local copy = portalAsset:Clone()
			anchorAll(copy)
			copy.Parent = portal
			if copy:IsA("Model") then
				copy:PivotTo(frame)
			end
			portal.WorldPivot = frame
		else
			portal = Instance.new("Model")
			for b, entry in Village.PortalGreybox do
				greyPart(`Box{b}`, entry, frame, portal)
			end
			portal.WorldPivot = frame
			portal:SetAttribute(VATTR.Placeholder, true)
		end
		portal.Name = `Portal_{k}`
		portal.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		portal.Parent = folder
	end
	-- Voie (2 rails gris, décor) d'un plan de façade à l'autre.
	local length = (SCULPT.RailTo.X - SCULPT.RailFrom.X) * S
	local midX = (SCULPT.RailTo.X + SCULPT.RailFrom.X) / 2 * S
	local track = Instance.new("Model")
	track.Name = "Track"
	for side = -1, 1, 2 do
		local rail = Instance.new("Part")
		rail.Name = if side < 0 then "RailL" else "RailR"
		rail.Size = Vector3.new(length, Village.RailSize.Y, Village.RailSize.X)
		rail.CFrame = origin * CFrame.new(midX, railY + Village.RailSize.Y / 2, railZ + side * Village.RailGauge / 2)
		rail.Anchored = true
		rail.CanCollide = false
		rail.CanQuery = false
		rail.CanTouch = false
		rail.Color = Color3.fromRGB(70, 65, 60)
		rail.Material = Enum.Material.Metal
		rail.Parent = track
	end
	track:SetAttribute(VATTR.Placeholder, true)
	track.Parent = folder
	-- Maisons endormies (volets clos ; réveillées une par tranche de 2 plaques de l'occupant).
	local housesFolder = Instance.new("Folder")
	housesFolder.Name = "Houses"
	housesFolder.Parent = folder
	for k, site in LAYOUT.Houses do
		local frame = siteFrame(index, site, `House#{k}`)
		if frame then
			local model, placeholder = makePiece(`House_{k}`, Village.House, frame)
			if placeholder then
				greyPart("Windows", Village.HouseWindows, frame, model)
			end
			Footings.TryApply(model) -- retour PS5 du 2026-12-08 : maison sur la pente = colonnes de pierre sous le bas
			model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
			model:SetAttribute(VATTR.Awake, false)
			model.Parent = housesFolder
			decor.houses[k] = model
		end
	end
	folder.Parent = valleyModel
	decors[index] = decor
end

-- ===== Bâtiments du joueur =====

-- Pose les pièces d'une plaque possédée ; `appearAt` > 0 : effet d'apparition joué par les clients.
local function placePlate(session: Session, vg: number, plateIndex: number, appearAt: number)
	local spec = VillageRules.Plate(plateIndex)
	if spec == nil or session.pieces[plateIndex] then
		return
	end
	local lookSpec = Village.Plates[spec.id]
	if lookSpec == nil then
		warn(`[Village] Aspect absent de Config/Village pour {spec.id}`)
		return
	end
	local container = Instance.new("Model")
	container.Name = `Plate_{spec.id}`
	local placeholder = false
	if lookSpec.lamps then
		local origin = ValleyService.GetOriginCFrame(session.index)
		for k, lamp in LAYOUT.Lamps do
			local at = lamp * S
			local y = groundY(session.index, at, `Lamp#{k}`)
			if origin and y then
				for _, piece in lookSpec.pieces do
					local model, grey = makePiece(`Lamp{k}`, piece, BuildGeometry.ObjectCFrame(origin, at, 0, y))
					placeholder = placeholder or grey
					model.Parent = container
				end
			end
		end
		if origin then
			container.WorldPivot = origin
		end
	else
		local site = VillageRules.SiteOf(vg, spec.building)
		local frame = buildingFrame(session.index, spec.building, site)
		if frame == nil then
			container:Destroy()
			return
		end
		for k, piece in lookSpec.pieces do
			local model, grey = makePiece(`Piece{k}`, piece, frame)
			-- Patinoire (2026-12-08) : la collision `Colliders/Ice` de l'Art glisse (matière Ice, frottement faible).
			local ice = model:FindFirstChild("Colliders", true)
			local iceBox = if ice then ice:FindFirstChild("Ice") else nil
			if iceBox and iceBox:IsA("BasePart") then
				iceBox.Material = Enum.Material.Ice
			end
			-- Pièce sans greybox (vitrine d'une boutique) : son absence ne fait pas de l'étape un greybox.
			placeholder = placeholder or (grey and #piece.boxes > 0)
			model.Parent = container
		end
		container.WorldPivot = frame
		Footings.TryApply(container) -- retour PS5 du 2026-12-08 : bâtiments du village sur la pente
	end
	container.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	container:SetAttribute(VATTR.Plate, spec.id)
	container:SetAttribute(VATTR.Building, spec.building)
	container:SetAttribute(VATTR.Appear, lookSpec.appear)
	container:SetAttribute(VATTR.AppearAt, appearAt)
	if placeholder then
		container:SetAttribute(VATTR.Placeholder, true)
	end
	container.Parent = session.folder
	session.pieces[plateIndex] = container
end

local function syncScaffolds(session: Session, vg: number)
	for building in Village.Scaffolds do
		local current = session.scaffolds[building]
		local visible = VillageRules.ScaffoldsVisible(vg, building)
		if not visible and current then
			for _, model in current do
				model:Destroy()
			end
			session.scaffolds[building] = nil
		elseif visible and current == nil then
			local frame = buildingFrame(session.index, building, VillageRules.SiteOf(vg, building))
			if frame then
				-- 2026-12-08 : repères Scaffold_* / Pile_* de la 1re étape (modules du grand chalet), sinon `offsets`.
				local list: { Model } = {}
				for _, entry in VillageMarkers.ScaffoldLayout(building) do
					local base = if entry.kind == "Pile" then Village.Pile else Village.Scaffold
					local piece: Village.VillagePiece = { asset = entry.asset, at = Vector3.zero, boxes = base.boxes }
					local model = makePiece(`Scaffold_{building}_{entry.name}`, piece, frame * entry.cframe)
					model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
					model.Parent = session.folder
					table.insert(list, model)
				end
				session.scaffolds[building] = list
			end
		end
	end
end

local function clearBuildings(session: Session)
	for _, model in session.pieces do
		model:Destroy()
	end
	table.clear(session.pieces)
	for _, list in session.scaffolds do
		for _, model in list do
			model:Destroy()
		end
	end
	table.clear(session.scaffolds)
	for _, models in session.lots do
		for _, model in models do
			model:Destroy()
		end
	end
	table.clear(session.lots)
	for _, model in session.levels do
		model:Destroy()
	end
	table.clear(session.levels)
end

-- ===== Niveaux 2 et 3 des commerces (DEC-087) =====

-- Retire lumières, collisions et contacts d'une pièce de niveau (néon seulement : quotas de lumières inchangés ;
-- aucune pièce ne bloque un avatar ni la plaque).
local function quietLevelPiece(root: Instance)
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("Light") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		end
	end
end

-- Module d'étage (Config/Village.Levels[id].storey) : posé SEULEMENT si le modèle de la 1re étape du bâtiment porte le
-- repère Village.LevelStoreyMarker ; le toit d'origine (pièces dont le nom contient LevelRoofPattern) est caché.
local function placeStorey(session: Session, building: string, storey: Village.VillagePiece, container: Model): boolean
	local first = VillageRules.StepsOf(building)[1]
	local base = if first then session.pieces[first] else nil
	local marker = if base then VillageMarkers.Find(base, Village.LevelStoreyMarker) else nil
	if base == nil or marker == nil then
		return false
	end
	local frame = marker.WorldCFrame * CFrame.new(0, -Village.LevelStoreyDrop, 0)
	local model = makePiece("Storey", { asset = storey.asset, at = Vector3.zero, boxes = storey.boxes }, frame)
	quietLevelPiece(model)
	model.Parent = container
	for _, descendant in base:GetDescendants() do
		if descendant:IsA("BasePart") and string.find(descendant.Name, Village.LevelRoofPattern, 1, true) then
			descendant.Transparency = 1
			descendant.CanCollide = false
		end
	end
	-- Ré-import Art du 2026-12-09 : la cheminée du rez est cachée avec le toit ; le repère de fumée du rez (lu par
	-- VillageLifeController sur le modèle du bâtiment) est déplacé sur le repère du même nom du module d'étage (sinon la
	-- fumée sortirait du toit du module). Repère absent d'un côté : rien ne bouge.
	for _, name in Village.LevelSmokeMarkers do
		local own = VillageMarkers.Find(base, name)
		local moved = VillageMarkers.Find(model, name)
		if own and moved then
			own.WorldCFrame = moved.WorldCFrame
		end
	end
	return true
end

-- Pose les pièces d'une plaque de niveau possédée sur son commerce (repère du bâtiment, site courant). `appearAt` > 0 :
-- effet d'apparition joué par les clients (VillageController : enfant de Station/Village avec VillageAppearAt).
local function placeLevel(session: Session, vg: number, index: number, appearAt: number)
	local spec = VillageLevelRules.Spec(index)
	if spec == nil or session.levels[index] then
		return
	end
	local lookSpec = Village.Levels[spec.id]
	if lookSpec == nil then
		warn(`[Village] Aspect absent de Config/Village.Levels pour {spec.id}`)
		return
	end
	local frame = buildingFrame(session.index, spec.building, VillageRules.SiteOf(vg, spec.building))
	if frame == nil then
		return
	end
	local container = Instance.new("Model")
	container.Name = `Level_{spec.id}`
	local placeholder = false
	for k, piece in lookSpec.pieces do
		local model, grey = makePiece(`Piece{k}`, piece, frame)
		quietLevelPiece(model)
		placeholder = placeholder or grey
		model.Parent = container
	end
	if lookSpec.storey then
		placeStorey(session, spec.building, lookSpec.storey, container)
	end
	container.WorldPivot = frame
	container.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	container:SetAttribute(VATTR.Level, spec.id)
	container:SetAttribute(VATTR.Building, spec.building)
	container:SetAttribute(VATTR.Appear, lookSpec.appear)
	container:SetAttribute(VATTR.AppearAt, appearAt)
	if placeholder then
		container:SetAttribute(VATTR.Placeholder, true)
	end
	container.Parent = session.folder
	session.levels[index] = container
end

-- Plaques de niveau possédées dont le commerce est construit (le niveau suit le bâtiment déplacé : repère courant).
local function placeLevels(session: Session, vg: number, vn: number)
	for index = 1, VillageLevelRules.Count do
		local spec = VillageLevelRules.Spec(index)
		if spec and VillageLevelRules.Has(vn, index) and VillageLevelRules.Built(vg, spec.building) then
			placeLevel(session, vg, index, 0)
		end
	end
end

-- ===== Lotissements (DEC-068) =====

-- Pose les maisons du lotissement `n` (6, façades face à face de part et d'autre de sa ruelle). `staggered` : à l'achat,
-- une maison toutes les LotHouseStaggerSeconds, chacune avec sa « sortie de neige » (VillageAppear/AppearAt, effet joué
-- par les clients) ; sinon (chargement, reconstruction) tout de suite, sans effet. Les attributs VillagePlate / Building
-- ne sont PAS posés : les effets vivants du village (enseignes, fumée) ne s'appliquent pas aux maisons de lotissement.
local function placeLot(session: Session, n: number, staggered: boolean)
	local lotSpec = LAYOUT.Lots[n]
	if lotSpec == nil or session.lots[n] ~= nil then
		return
	end
	local models: { Model } = {}
	session.lots[n] = models
	for k, site in lotSpec.houses do
		local function spawnHouse()
			if session.lots[n] ~= models then
				return -- reconstruction ou départ du joueur entre-temps
			end
			local frame = siteFrame(session.index, site, `Lot{n}#{k}`)
			if frame == nil then
				return
			end
			-- Maison endormie de l'Art, ou chalet d'hôtes pour quelques maisons (Config/Village.LotLodges) : lotissements variés.
			local lodges = Village.LotLodges[lotSpec.id]
			local piece = if lodges and table.find(lodges, k) then Village.LodgeLot else Village.HouseLot
			local model, placeholder = makePiece(`Lot{n}_House_{k}`, piece, frame)
			if placeholder then
				greyPart("Windows", Village.HouseWindows, frame, model)
			end
			Footings.TryApply(model) -- terrasse : colonnes de pierre sous le bas (comme les maisons endormies)
			model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
			model:SetAttribute(VATTR.Building, "LotHouse")
			model:SetAttribute(VATTR.Appear, "Rise")
			model:SetAttribute(VATTR.AppearAt, if staggered then Workspace:GetServerTimeNow() else 0)
			model.Parent = session.folder
			table.insert(models, model)
		end
		if staggered and k > 1 then
			task.delay((k - 1) * EconomyVillage.LotHouseStaggerSeconds, function()
				local ok, err = pcall(spawnHouse)
				if not ok then
					warn(`[Village] Lotissement {n}, maison {k} : {err}`)
				end
			end)
		else
			spawnHouse()
		end
	end
end

-- ===== Plaques (Station/Pad_Village_<n>_<A|B>, lues par le client comme les autres plaques) =====

local function plateCFrame(index: number, building: string, site: number): CFrame?
	local spot = buildingSite(building, site)
	local origin = ValleyService.GetOriginCFrame(index)
	if spot == nil or origin == nil then
		return nil
	end
	local at = spot.plaque * S
	local y = groundY(index, at, `Pad#{building}#{site}`)
	if y == nil then
		return nil
	end
	return BuildGeometry.ObjectCFrame(origin, at, spot.rot, y)
end

-- Repère de la plaque d'un lotissement (sur sa ruelle, au sol ; cran 0).
local function lotPlateCFrame(index: number, n: number): CFrame?
	local lotSpec = LAYOUT.Lots[n]
	local origin = ValleyService.GetOriginCFrame(index)
	if lotSpec == nil or origin == nil then
		return nil
	end
	local at = lotSpec.plaque * S
	local y = groundY(index, at, `Pad#Lot{n}`)
	if y == nil then
		return nil
	end
	return BuildGeometry.ObjectCFrame(origin, at, 0, y)
end

-- DEC-087 : repère de la plaque de niveau d'un commerce (devant sa façade, VillageLevelRules.PadPoint ; cran du site).
local function levelPadCFrame(index: number, building: string, site: number): CFrame?
	local spot = buildingSite(building, site)
	local point = VillageLevelRules.PadPoint(building, site)
	local origin = ValleyService.GetOriginCFrame(index)
	if spot == nil or point == nil or origin == nil then
		return nil
	end
	local at = point * S
	local y = groundY(index, at, `PadLevel#{building}#{site}`)
	if y == nil then
		return nil
	end
	return BuildGeometry.ObjectCFrame(origin, at, spot.rot, y)
end

-- DEC-087 : plaques de niveau visibles (une par commerce construit, grise avant le N-ième client).
local function visibleLevels(data: any, vg: number): { VillageLevelRules.LevelPlate }
	if data == nil then
		return {}
	end
	local welcomed = if typeof(data.stats) == "table" then data.stats.skiersWelcomed else 0
	return VillageLevelRules.Visible(vg, data.vn or 0, if typeof(welcomed) == "number" then welcomed else 0)
end

local function syncPlates(player: Player, session: Session, vg: number)
	local station = ValleyService.GetStationFolder(session.index)
	local wanted: { [string]: VillageRules.Plate } = {}
	local data = profileData(player)
	-- Test PS5 du 14/12 (option A cachée) : plaques d'un palier fermé ni posées ni vendues.
	local openTier = if data then MultRules.OpenTier(data) else nil
	for _, entry in VillageRules.Visible(vg, openTier) do
		wanted[entry.padId] = entry
	end
	-- DEC-068 : plaque du lotissement ouvert (une seule, après les 25 plaques du village).
	local nextLot = if data then VillageRules.NextLot(vg, data.vl, openTier) else nil
	local lotPadId = if nextLot then VillageRules.LotPadId(nextLot) else nil
	-- DEC-087 : plaques de niveau (état et condition mis à jour sur place quand le N-ième client arrive).
	local levels: { [string]: VillageLevelRules.LevelPlate } = {}
	local levelList = visibleLevels(data, vg)
	for _, entry in levelList do
		levels[entry.padId] = entry
	end
	session.levelKey = VillageLevelRules.VisibleKey(levelList)
	for padId, model in session.plates do
		if (wanted[padId] == nil and padId ~= lotPadId and levels[padId] == nil) or model.Parent == nil then
			model:Destroy()
			session.plates[padId] = nil
		end
	end
	if station == nil then
		return
	end
	for padId, entry in wanted do
		if session.plates[padId] == nil then
			local cframe = plateCFrame(session.index, entry.spec.building, entry.site)
			local spot = buildingSite(entry.spec.building, entry.site)
			if cframe and spot then
				local kind: PadRules.PadModelKind = if spot.plateSide <= PadRules.Side.Small then "Small" else "Work"
				local model = PadModels.CreatePad(kind, cframe)
				model.Name = `Pad_{padId}`
				model:SetAttribute(PADATTR.PadId, padId)
				model:SetAttribute(PADATTR.OwnerUserId, player.UserId)
				model:SetAttribute(PADATTR.Lane, kind)
				-- DEC-172 / DEC-173 (lot 3) : prix d'achat (échelle drapeau allumé, Config sinon).
				local price = VillageRules.PlatePrice(entry.spec)
				model:SetAttribute(PADATTR.Price, price)
				model:SetAttribute(PADATTR.HoldSeconds, LookRules.HoldSeconds(price))
				model:SetAttribute(PADATTR.Icon, "Village")
				model:SetAttribute(PADATTR.State, "Open")
				model:SetAttribute(PADATTR.Condition, "")
				model:SetAttribute(PADATTR.Size, PadRules.Side[kind])
				model:SetAttribute(VATTR.Plate, entry.spec.id)
				model.Parent = station
				session.plates[padId] = model
			end
		end
	end
	if nextLot and lotPadId and station and session.plates[lotPadId] == nil then
		local lotSpec = VillageRules.Lot(nextLot)
		local cframe = lotPlateCFrame(session.index, nextLot)
		if lotSpec and cframe then
			local model = PadModels.CreatePad("Work", cframe)
			model.Name = `Pad_{lotPadId}`
			model:SetAttribute(PADATTR.PadId, lotPadId)
			model:SetAttribute(PADATTR.OwnerUserId, player.UserId)
			model:SetAttribute(PADATTR.Lane, "Work")
			local price = VillageRules.LotPrice(nextLot) or lotSpec.price -- DEC-172 / DEC-173 (lot 3)
			model:SetAttribute(PADATTR.Price, price)
			model:SetAttribute(PADATTR.HoldSeconds, LookRules.HoldSeconds(price))
			model:SetAttribute(PADATTR.Icon, "Village")
			model:SetAttribute(PADATTR.State, "Open")
			model:SetAttribute(PADATTR.Condition, "")
			model:SetAttribute(PADATTR.Size, PadRules.Side.Work)
			model:SetAttribute(VATTR.Plate, lotSpec.id)
			model.Parent = station
			session.plates[lotPadId] = model
		end
	end
	for padId, entry in levels do
		local model = session.plates[padId]
		if model == nil and station then
			local cframe = levelPadCFrame(session.index, entry.building, VillageRules.SiteOf(vg, entry.building))
			if cframe then
				local pad = PadModels.CreatePad("Work", cframe)
				pad.Name = `Pad_{padId}`
				pad:SetAttribute(PADATTR.PadId, padId)
				pad:SetAttribute(PADATTR.OwnerUserId, player.UserId)
				pad:SetAttribute(PADATTR.Lane, "Work")
				pad:SetAttribute(PADATTR.Price, entry.price)
				pad:SetAttribute(PADATTR.HoldSeconds, LookRules.HoldSeconds(entry.price))
				pad:SetAttribute(PADATTR.Icon, "Village")
				pad:SetAttribute(PADATTR.Size, PadRules.Side.Work)
				pad:SetAttribute(VATTR.Level, entry.id)
				pad.Parent = station
				session.plates[padId] = pad
				model = pad
			end
		end
		if model then
			if model:GetAttribute(PADATTR.State) ~= entry.state then
				model:SetAttribute(PADATTR.State, entry.state)
			end
			if model:GetAttribute(PADATTR.Condition) ~= entry.condition then
				model:SetAttribute(PADATTR.Condition, entry.condition)
			end
			-- DEC-183 : prix du niveau actuel (plancher) suivi quand le joueur avance.
			if model:GetAttribute(PADATTR.Price) ~= entry.price then
				model:SetAttribute(PADATTR.Price, entry.price)
			end
		end
	end
end

local function clearPlates(session: Session)
	for _, model in session.plates do
		model:Destroy()
	end
	table.clear(session.plates)
end

-- ===== État publié =====

-- Beauté du village (§5.3) poussée vers BeautyService (recalcul seulement si elle change).
-- DEC-087 : + 5 par plaque de niveau possédée, et niveau du meilleur commerce (paliers Superbe / Carte postale).
-- QA m4 : une plaque de niveau orpheline (sauvegarde corrompue) ne compte pas. BEAUTE v0.2 §3 : beauté encore à gagner
-- par les plaques du village et par les niveaux (attributs BeautyVillagePlatesLeft / BeautyVillageLevelsLeft, conseil).
local function pushBeauty(player: Player, vg: number)
	local data = profileData(player)
	local vn = if data and typeof(data.vn) == "number" then data.vn else 0
	local platesLeft, levelsLeft = VillageRules.BeautyLeft(vg), VillageLevelRules.BeautyLeft(vn)
	if player:GetAttribute(PATTR.BeautyVillagePlatesLeft) ~= platesLeft then
		player:SetAttribute(PATTR.BeautyVillagePlatesLeft, platesLeft)
	end
	if player:GetAttribute(PATTR.BeautyVillageLevelsLeft) ~= levelsLeft then
		player:SetAttribute(PATTR.BeautyVillageLevelsLeft, levelsLeft)
	end
	local points = VillageRules.Effects(vg).beauty + VillageLevelRules.BeautyPoints(vn, vg)
	local ok, err = pcall(BeautyService.SetVillageBeauty, player, points, VillageLevelRules.MaxLevel(vg, vn))
	if not ok then
		warn(`[Village] Beauté du village non transmise : {err}`)
	end
end

local function publish(player: Player)
	local data = profileData(player)
	if data then
		player:SetAttribute(PATTR.VillageState, data.vg)
		player:SetAttribute(PATTR.VillageLots, data.vl)
		player:SetAttribute(PATTR.VillageLevels, data.vn) -- DEC-087
		pushBeauty(player, data.vg)
	end
end

-- Reconstruit le village du joueur à partir de `vg` (occupation, déplacement, remise à zéro Studio).
local function rebuild(player: Player)
	local session = sessions[player]
	local data = profileData(player)
	if session == nil or data == nil then
		return
	end
	clearBuildings(session)
	clearPlates(session)
	local vg = data.vg
	for index = 1, VillageRules.PlateCount do
		if VillageRules.Has(vg, index) then
			placePlate(session, vg, index, 0)
		end
	end
	-- DEC-068 : lotissements possédés (positions lues dans le gabarit : toujours à la place de la version courante).
	for n = 1, VillageRules.LotCount do
		if VillageRules.HasLot(data.vl, n) then
			placeLot(session, n, false)
		end
	end
	placeLevels(session, vg, data.vn or 0) -- DEC-087 : après les bâtiments (repère d'étage lu sur la 1re étape)
	syncScaffolds(session, vg)
	syncPlates(player, session, vg)
	setHouses(session.index, VillageRules.HousesAwake(vg))
	publish(player)
end

local function setVg(player: Player, data: any, vg: number)
	data.vg = vg
	PlayerDataService.MarkDirty(player)
	player:SetAttribute(PATTR.VillageState, vg)
	pushBeauty(player, vg)
end

-- ===== Ouverture au 1 000e client (aucune Remote) =====

local function isLocked(player: Player): boolean
	local untilAt = lockedUntil[player]
	return untilAt ~= nil and os.clock() < untilAt
end

local function open(player: Player, data: any)
	lockedUntil[player] = os.clock() + Village.CinematicLockSeconds
	setVg(player, data, VillageRules.WithOpen(data.vg))
	local session = sessions[player]
	if session then
		syncPlates(player, session, data.vg)
	end
	fireProgress(player, { kind = "VillageOpened" })
	fireProgress(player, { kind = "PadsChanged" })
	print(`[Village] {player.UserId} : village ouvert ({data.stats.skiersWelcomed} clients accueillis)`)
end

local function checkUnlock(player: Player)
	local data = profileData(player)
	if data == nil or VillageRules.IsOpen(data.vg) then
		return
	end
	local welcomed = data.stats.skiersWelcomed
	if typeof(welcomed) == "number" and welcomed >= EconomyVillage.UnlockClients then
		open(player, data)
	end
end

-- ===== Achat =====

-- Visuel d'un achat payé : personnages hors de l'emprise (ou des lampadaires), étape posée (effet joué par les
-- clients), échafaudages, plaques, maisons. Appelé sous pcall par `buy`.
local function showPurchase(player: Player, session: Session, vg: number, plateIndex: number, site: number)
	local spec = VillageRules.Plate(plateIndex) :: EconomyVillage.VillagePlateSpec
	local lookSpec = Village.Plates[spec.id]
	if lookSpec and lookSpec.lamps then
		ejectFromLamps(session.index)
	else
		local spot = buildingSite(spec.building, site)
		if spot then
			eject(session.index, spot)
		end
	end
	placePlate(session, vg, plateIndex, Workspace:GetServerTimeNow())
	syncScaffolds(session, vg)
	syncPlates(player, session, vg)
	setHouses(session.index, VillageRules.HousesAwake(vg))
end

local function buy(
	player: Player,
	plateArg: unknown,
	siteArg: unknown,
	skipReach: boolean?
): (boolean, any, number?, number?)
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
	if isLocked(player) then
		return false, "Busy", nil, nil
	end
	-- DEC-136 point 2 : bon de −20 % des coffres (ÉTEINT au lancement : prix et solde inchangés).
	local ok, refusal, price, site = VillageRules.CheckBuy(
		data.vg,
		plateArg,
		siteArg,
		ChestBonusService.CouponBalance(player, data.cents),
		MultRules.OpenTier(data) -- test PS5 du 14/12 : palier fermé refusé "Locked"
	)
	if not ok or price == nil or site == nil then
		return false, refusal, price, nil
	end
	local plateIndex = plateArg :: number
	local spec = VillageRules.Plate(plateIndex) :: EconomyVillage.VillagePlateSpec
	local cframe = plateCFrame(session.index, spec.building, site)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if cframe == nil then
		return false, "Invalid", price, nil
	end
	if skipReach ~= true then
		local plate = cframe.Position + Vector3.new(0, 3, 0)
		if
			root == nil
			or not root:IsA("BasePart")
			or (root.Position - plate).Magnitude > EconomyVillage.PlateReachStuds
		then
			return false, "TooFar", price, nil
		end
	end
	-- État avant argent : plaque (et site d'une 1re étape à 2 emplacements) écrits AVANT le débit, défaits s'il échoue.
	local twoSites = spec.step == 1 and VillageRules.TwoSiteRank(spec.building) ~= nil
	local siteBefore = VillageRules.SiteOf(data.vg, spec.building)
	local marked = data.vg
	if twoSites then
		marked = VillageRules.WithSite(marked, spec.building, site)
	end
	marked = VillageRules.WithPlate(marked, plateIndex)
	data.vg = marked
	local paid = ChestBonusService.CouponPrice(player, price)
	if not EconomyService.TryDebit(player, paid, "Village") then
		-- M1 (revue QA) : retour arrière sur la valeur COURANTE, seuls les bits posés ici sont défaits (jamais une
		-- plaque gratuite, même si une autre écriture avait eu lieu entre-temps).
		local current = VillageRules.WithoutPlate(data.vg, plateIndex)
		if twoSites then
			current = VillageRules.WithSite(current, spec.building, siteBefore)
		end
		data.vg = current
		return false, "Funds", price, nil
	end
	ChestBonusService.UseCoupon(player, price, paid)
	price = paid
	-- A1 (revue QA) : payé -> sauvegarde, état publié et XP d'abord ; le visuel ensuite sous pcall (une erreur du
	-- visuel ne coûte ni l'XP ni la réponse au client) ; les événements enfin.
	PlayerDataService.MarkDirty(player)
	player:SetAttribute(PATTR.VillageState, data.vg)
	local xp = ProgressService.AwardFixed(player, spec.xp)
	pushBeauty(player, data.vg)
	local owned = data.vg
	local shown, err = pcall(showPurchase, player, session, owned, plateIndex, site)
	if not shown then
		warn(`[Village] {player.UserId} : plaque {spec.id} payée, visuel en erreur : {err}`)
	end
	local count = VillageRules.Count(owned)
	if count >= VillageRules.PlateCount then
		-- 25e achat (quel qu'il soit) : cinématique « Le village renaît » côté client.
		lockedUntil[player] = os.clock() + Village.CinematicLockSeconds
	end
	fireProgress(player, { kind = "VillagePlate", count = count, plate = spec.id })
	-- Lot G1 : plaque du village et étape d'un grand bâtiment (QUETES_V2 QJ22, QH13).
	PlayEvents.Emit(player, "VillagePadBought")
	PlayEvents.Emit(player, "BigStepBought")
	fireProgress(player, { kind = "PadsChanged" })
	print(
		`[Village] {player.UserId} : plaque {plateIndex} {spec.id} ({price} c), {count} / {VillageRules.PlateCount}, site {site}`
	)
	return true, nil, price, xp
end

-- Achat d'un lotissement (DEC-068) : mêmes gardes que `buy`, état avant argent sur `vl`.
local function buyLot(player: Player, n: number, skipReach: boolean?): (boolean, any, number?, number?)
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
	if isLocked(player) then
		return false, "Busy", nil, nil
	end
	local ok, refusal, price = VillageRules.CheckBuyLot(data.vg, data.vl, n, data.cents, MultRules.OpenTier(data))
	if not ok or price == nil then
		return false, refusal, price, nil
	end
	local lotSpec = VillageRules.Lot(n) :: EconomyVillage.VillageLotSpec
	local cframe = lotPlateCFrame(session.index, n)
	if cframe == nil then
		return false, "Invalid", price, nil
	end
	if skipReach ~= true then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local plate = cframe.Position + Vector3.new(0, 3, 0)
		if
			root == nil
			or not root:IsA("BasePart")
			or (root.Position - plate).Magnitude > EconomyVillage.PlateReachStuds
		then
			return false, "TooFar", price, nil
		end
	end
	-- État avant argent : bit du lotissement écrit AVANT le débit, défait (lui seul) si le débit échoue.
	data.vl = VillageRules.WithLot(data.vl, n)
	if not EconomyService.TryDebit(player, price, "Village") then
		data.vl = VillageRules.WithoutLot(data.vl, n)
		return false, "Funds", price, nil
	end
	-- Payé -> sauvegarde, état publié et XP d'abord ; le visuel ensuite sous pcall ; les événements enfin.
	PlayerDataService.MarkDirty(player)
	player:SetAttribute(PATTR.VillageLots, data.vl)
	local xp = ProgressService.AwardFixed(player, "Build")
	local shown, err = pcall(function()
		for _, house in LAYOUT.Lots[n].houses do
			eject(session.index, house) -- personnages dans une emprise : déplacés à sa sortie (jamais coincés)
		end
		placeLot(session, n, true)
		syncPlates(player, session, data.vg)
	end)
	if not shown then
		warn(`[Village] {player.UserId} : lotissement {lotSpec.id} payé, visuel en erreur : {err}`)
	end
	local count = VillageRules.LotsOwned(data.vl)
	fireProgress(player, { kind = "VillageLot", count = count, plate = lotSpec.id })
	PlayEvents.Emit(player, "VillagePadBought") -- lot G1 : lotissement = plaque du village (QUETES_V2 QJ22)
	fireProgress(player, { kind = "PadsChanged" })
	print(`[Village] {player.UserId} : lotissement {lotSpec.id} ({price} c), {count} / {VillageRules.LotCount}`)
	return true, nil, price, xp
end

-- Achat d'une plaque de niveau (DEC-087, VILLAGE_NIVEAUX §1, §4) : mêmes gardes que `buy`, VillageLevelRules.CheckBuy
-- (index, pas déjà possédée, prochaine plaque du commerce, commerce construit, niveau ou étape d'avant possédés,
-- N-ième client atteint, fonds ; prix lu dans la Config), personnage à PlateReachStuds de la plaque. État avant argent
-- sur `vn` (bit écrit puis défait, lui seul, si le débit échoue). XP une fois (le bit est le record) : "BuildingLevel"
-- quand la plaque finit un niveau, "Step" pour la 1re étape d'un niveau en 2 étapes.
local function buyLevel(player: Player, index: number, skipReach: boolean?): (boolean, any, number?, number?)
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
	if isLocked(player) then
		return false, "Busy", nil, nil
	end
	local vn = if typeof(data.vn) == "number" then data.vn else 0
	-- DEC-136 point 2 : bon de −20 % des coffres (ÉTEINT au lancement : prix et solde inchangés).
	local ok, refusal, price = VillageLevelRules.CheckBuy(
		data.vg,
		vn,
		index,
		data.stats.skiersWelcomed,
		ChestBonusService.CouponBalance(player, data.cents)
	)
	if not ok or price == nil then
		return false, refusal, price, nil
	end
	local spec = VillageLevelRules.Spec(index) :: EconomyVillage.VillageLevelSpec
	local cframe = levelPadCFrame(session.index, spec.building, VillageRules.SiteOf(data.vg, spec.building))
	if cframe == nil then
		return false, "Invalid", price, nil
	end
	if skipReach ~= true then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local plate = cframe.Position + Vector3.new(0, 3, 0)
		if
			root == nil
			or not root:IsA("BasePart")
			or (root.Position - plate).Magnitude > EconomyVillage.PlateReachStuds
		then
			return false, "TooFar", price, nil
		end
	end
	-- État avant argent : bit de la plaque écrit AVANT le débit, défait (lui seul, sur la valeur COURANTE) s'il échoue.
	data.vn = VillageLevelRules.With(vn, index)
	local paid = ChestBonusService.CouponPrice(player, price)
	if not EconomyService.TryDebit(player, paid, "Village") then
		data.vn = VillageLevelRules.Without(data.vn, index)
		return false, "Funds", price, nil
	end
	ChestBonusService.UseCoupon(player, price, paid)
	price = paid
	-- Payé -> sauvegarde, état publié, XP et beauté d'abord ; le visuel ensuite sous pcall ; les événements enfin.
	PlayerDataService.MarkDirty(player)
	player:SetAttribute(PATTR.VillageLevels, data.vn)
	envCache[player] = nil
	local xp = ProgressService.AwardFixed(player, VillageLevelRules.XpSource(index) :: any)
	pushBeauty(player, data.vg)
	local shown, err = pcall(function()
		local spot = buildingSite(spec.building, VillageRules.SiteOf(data.vg, spec.building))
		if spot then
			eject(session.index, spot)
		end
		placeLevel(session, data.vg, index, Workspace:GetServerTimeNow())
		syncPlates(player, session, data.vg)
	end)
	if not shown then
		warn(`[Village] {player.UserId} : niveau {spec.id} payé, visuel en erreur : {err}`)
	end
	local count = VillageLevelRules.Owned(data.vn)
	local level = VillageLevelRules.LevelOf(data.vg, data.vn, spec.building)
	fireProgress(player, {
		kind = "VillageLevel",
		plate = spec.id,
		count = count,
		level = if spec.step == spec.steps then level else nil,
	})
	fireProgress(player, { kind = "PadsChanged" })
	print(`[Village] {player.UserId} : niveau {spec.id} ({price} c), {count} / {VillageLevelRules.Count}`)
	-- Lot G1 : plaque de niveau d'un commerce du village (QUETES_V2 QJ22, QH13).
	PlayEvents.Emit(player, "VillagePadBought")
	PlayEvents.Emit(player, "BigStepBought")
	return true, nil, price, xp
end

-- DEC-087 : plaques de niveau visibles changées (N-ième client atteint) : plaques reposées, PadsChanged. 1 / s.
local function checkLevels(player: Player)
	local session = sessions[player]
	local data = profileData(player)
	if session == nil or data == nil then
		return
	end
	local key = VillageLevelRules.VisibleKey(visibleLevels(data, data.vg))
	if key ~= session.levelKey then
		syncPlates(player, session, data.vg)
		fireProgress(player, { kind = "PadsChanged" })
	end
end

function VillageService.BuyPad(player: Player, padId: string, skipReach: boolean?): (boolean, any, number?, number?)
	local levelIndex = VillageLevelRules.ParsePadId(padId)
	if levelIndex ~= nil then
		return buyLevel(player, levelIndex, skipReach)
	end
	local lot = VillageRules.ParseLotPadId(padId)
	if lot ~= nil then
		return buyLot(player, lot, skipReach)
	end
	local plateIndex, site = VillageRules.ParsePadId(padId)
	if plateIndex == nil or site == nil then
		return false, "Invalid", nil, nil
	end
	return buy(player, plateIndex, site, skipReach)
end

-- ===== Déplacement gratuit d'un grand bâtiment (VillageMove) =====

local function onMove(player: Player, buildingArg: unknown, siteArg: unknown)
	local data = profileData(player)
	local session = sessions[player]
	local site = siteArg :: number
	local rank = buildingArg :: number
	local result: ActionResult = { action = "VillageMove", ok = false, site = site, building = rank }
	if data == nil then
		result.error = "NotLoaded"
	elseif
		session == nil
		or not ValleyService.IsOccupiedBy(player)
		or ValleyService.GetValleyIndex(player) ~= session.index
	then
		result.error = "NotOwner"
	elseif ConstructionService.IsInMaintenance(player) then
		result.error = "Maintenance"
	elseif isLocked(player) then
		result.error = "Busy"
	else
		local ok, refusal = VillageRules.CheckMove(data.vg, rank, site)
		local building = VillageRules.TwoSiteBuilding(rank)
		if not ok or building == nil then
			result.error = refusal :: any
		else
			local from = buildingSite(building, VillageRules.SiteOf(data.vg, building))
			local to = buildingSite(building, site)
			setVg(player, data, VillageRules.WithSite(data.vg, building, site))
			-- Avatars présents dans l'ancienne ou la nouvelle emprise : déplacés à la sortie (jamais coincés).
			if from then
				eject(session.index, from)
			end
			if to then
				eject(session.index, to)
			end
			rebuild(player)
			fireProgress(player, { kind = "PadsChanged" })
			result.ok = true
			print(`[Village] {player.UserId} déplace {building} vers le site {site}`)
		end
	end
	sendResult(player, result)
end

-- ===== Effets sur la station (VisitorService, chaque seconde) =====

-- Environnement du village (VillageRules.Env : % d'arrivées × arbre, commerces + arbre, poste de secours) ; nil si le
-- profil n'est pas chargé ou si le village n'a encore aucune plaque.
-- M6 (revue QA) : recalculé seulement quand `vg` ou les totaux de l'arbre changent (achat, chargement, compétence) ;
-- sinon la même table (lecture seule pour VisitorService).
function VillageService.GetEnv(player: Player): VisitorTypes.VillageEnv?
	local data = profileData(player)
	if data == nil or VillageRules.Count(data.vg) == 0 then
		envCache[player] = nil
		return nil
	end
	local tree = ProgressService.GetTreeTotals(player)
	local arrivals, share = tree.VillageArrivals, tree.VillageShopShare
	local vn = if typeof(data.vn) == "number" then data.vn else 0
	local cached = envCache[player]
	if
		cached
		and cached.vg == data.vg
		and cached.vl == data.vl
		and cached.vn == vn
		and cached.arrivals == arrivals
		and cached.share == share
	then
		return cached.env
	end
	-- DEC-087 : part et prix des niveaux 2 et 3 (remplacent ceux du village, avant la part de l'arbre).
	local overrides = VillageLevelRules.ShopOverrides(data.vg, vn)
	local env = VillageRules.Env(data.vg, arrivals, share, data.vl, overrides) :: any
	envCache[player] = { vg = data.vg, vl = data.vl, vn = vn, arrivals = arrivals, share = share, env = env }
	return env
end

function VillageService.GetState(player: Player): number?
	local data = profileData(player)
	return if data then data.vg else nil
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
		old.folder:Destroy()
		setHouses(old.index, 0) -- M9 (revue QA) : l'ancienne vallée se rendort
	end
	local folder = Instance.new("Folder")
	folder.Name = Village.FolderName
	folder.Parent = station
	sessions[player] = {
		index = index,
		folder = folder,
		pieces = {},
		scaffolds = {},
		plates = {},
		lots = {},
		levels = {},
		levelKey = "",
	}
	rebuild(player)
	checkUnlock(player)
end

local function onReleased(player: Player)
	local session = sessions[player]
	if session then
		clearPlates(session)
		session.folder:Destroy()
		setHouses(session.index, 0)
	end
	sessions[player] = nil
	envCache[player] = nil
	lockedUntil[player] = nil
end

-- ===== Studio (MET_Debug) =====

-- DEC-087 : niveau de chaque commerce (« Cafe=2 ») et plaques de niveau visibles.
local function levelsDebug(data: any): string
	local parts: { string } = {}
	for _, building in VillageLevelRules.Buildings do
		table.insert(parts, `{building}={VillageLevelRules.LevelOf(data.vg, data.vn or 0, building)}`)
	end
	return table.concat(parts, ", ")
end

local function levelPadsDebug(data: any): { string }
	local list: { string } = {}
	for _, entry in visibleLevels(data, data.vg) do
		table.insert(list, `{entry.padId} {entry.id} ({entry.price} c) {entry.state} {entry.condition}`)
	end
	return list
end

function VillageService.GetDebugState(player: Player): { [string]: any }
	local data = profileData(player)
	local session = sessions[player]
	if data == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local vg = data.vg
	local owned: { string } = {}
	for index = 1, VillageRules.PlateCount do
		if VillageRules.Has(vg, index) then
			table.insert(owned, (VillageRules.Plate(index) :: any).id)
		end
	end
	local visible: { string } = {}
	for _, entry in VillageRules.Visible(vg) do
		table.insert(visible, `{entry.padId} {entry.spec.id} ({entry.spec.price} c)`)
	end
	local sites: { string } = {}
	for _, building in EconomyVillage.TwoSiteBuildings do
		table.insert(sites, `{building}={if VillageRules.SiteOf(vg, building) == 2 then "B" else "A"}`)
	end
	local env = VillageService.GetEnv(player)
	local effects = VillageRules.Effects(vg)
	local shops: { string } = {}
	for _, shop in if env then env.shops else {} do
		table.insert(shops, `{shop.kind} {shop.sharePoints} % x {shop.priceCents} c`)
	end
	return {
		ok = true,
		vg = vg,
		open = VillageRules.IsOpen(vg),
		skiersWelcomed = data.stats.skiersWelcomed,
		unlockAt = EconomyVillage.UnlockClients,
		count = VillageRules.Count(vg),
		plates = owned,
		visible = visible,
		sites = table.concat(sites, ", "),
		housesAwake = VillageRules.HousesAwake(vg),
		vl = data.vl, -- DEC-068 : lotissements possédés (bit n - 1)
		vn = data.vn, -- DEC-087 : plaques de niveau possédées (bit n - 1)
		levels = levelsDebug(data),
		levelPads = levelPadsDebug(data),
		lotsOwned = VillageRules.LotsOwned(data.vl),
		nextLot = VillageRules.NextLot(vg, data.vl), -- le lotissement ouvert à l'achat (nil : village incomplet ou 6 / 6)
		lotArrivalsPct = VillageRules.LotArrivalsPct(data.vl),
		beauty = effects.beauty, -- ajoutée à la beauté de la station (BeautyRules.WithVillage)
		satisfaction = effects.satisfaction, -- ajoutée à la satisfaction des clients (VisitorRules)
		arrivalsPct = if env then env.arrivalsPct else 0,
		shops = shops,
		counterPatienceSeconds = if env then env.counterPatienceSeconds else 0,
		valley = if session then session.index else nil,
		pieces = if session then #session.folder:GetChildren() else 0,
	}
end

-- Village ouvert tout de suite, sans les 1 000 clients (Studio).
function VillageService.OpenForDebug(player: Player): boolean
	local data = profileData(player)
	if not IS_STUDIO or not PlayerDataService.CanResetProfile() or data == nil or VillageRules.IsOpen(data.vg) then
		return false
	end
	open(player, data)
	return true
end

-- Pose les `n` premières plaques (ordre de la Config) SANS débit et SANS XP (le bit est le record : ces plaques ne
-- paieront jamais d'XP ensuite), grands bâtiments sur le site `site` (1 par défaut). Village ouvert.
function VillageService.SetPlatesForDebug(player: Player, n: number, site: number?): boolean
	local data = profileData(player)
	if not IS_STUDIO or not PlayerDataService.CanResetProfile() or data == nil or typeof(n) ~= "number" then
		return false
	end
	local vg = VillageRules.WithOpen(0)
	for index = 1, math.clamp(math.floor(n), 0, VillageRules.PlateCount) do
		vg = VillageRules.WithPlate(vg, index)
	end
	for _, building in EconomyVillage.TwoSiteBuildings do
		if VillageRules.StepsOwned(vg, building) > 0 then
			vg = VillageRules.WithSite(vg, building, if site == 2 then 2 else 1)
		end
	end
	setVg(player, data, vg)
	rebuild(player)
	fireProgress(player, { kind = "PadsChanged" })
	return true
end

-- DEC-068 : pose les `n` premiers lotissements SANS débit NI XP, village complet (25 plaques, sites A) posé d'abord s'il
-- ne l'est pas. n = 0 : retire les lotissements. Même garde que SetPlatesForDebug (Studio ET profil de test).
function VillageService.SetLotsForDebug(player: Player, n: number): boolean
	local data = profileData(player)
	if not IS_STUDIO or not PlayerDataService.CanResetProfile() or data == nil or typeof(n) ~= "number" then
		return false
	end
	local count = math.clamp(math.floor(n), 0, VillageRules.LotCount)
	if count > 0 and not VillageRules.VillageComplete(data.vg) then
		local vg = VillageRules.WithOpen(0)
		for index = 1, VillageRules.PlateCount do
			vg = VillageRules.WithPlate(vg, index)
		end
		setVg(player, data, vg)
	end
	local vl = 0
	for lot = 1, count do
		vl = VillageRules.WithLot(vl, lot)
	end
	data.vl = vl
	PlayerDataService.MarkDirty(player)
	rebuild(player)
	fireProgress(player, { kind = "PadsChanged" })
	return true
end

-- DEC-087 : pose les `n` premières plaques de niveau (ordre de la Config) SANS débit NI XP (le bit est le record),
-- village complet (25 plaques, sites A) posé d'abord s'il ne l'est pas ; n = 0 retire les niveaux. La règle d'ordre
-- (niveau d'avant fini) est respectée par construction (ordre de la Config). Même garde que SetPlatesForDebug.
function VillageService.SetLevelsForDebug(player: Player, n: number): boolean
	local data = profileData(player)
	if not IS_STUDIO or not PlayerDataService.CanResetProfile() or data == nil or typeof(n) ~= "number" then
		return false
	end
	if not VillageRules.VillageComplete(data.vg) then
		local vg = VillageRules.WithOpen(0)
		for index = 1, VillageRules.PlateCount do
			vg = VillageRules.WithPlate(vg, index)
		end
		setVg(player, data, vg)
	end
	local vn = 0
	for index = 1, math.clamp(math.floor(n), 0, VillageLevelRules.Count) do
		vn = VillageLevelRules.With(vn, index)
	end
	data.vn = vn
	PlayerDataService.MarkDirty(player)
	player:SetAttribute(PATTR.VillageLevels, vn)
	envCache[player] = nil
	pushBeauty(player, data.vg)
	rebuild(player)
	fireProgress(player, { kind = "PadsChanged" })
	return true
end

-- Remet à zéro le village SEUL (vg = 0) ; le profil n'est pas touché. Le village se rouvre à la seconde suivante si
-- le joueur a déjà 1 000 clients.
-- M10 (revue QA) : comme les autres écritures de débogage du village, permis seulement si
-- PlayerDataService.CanResetProfile() (Studio ET store de test ou en mémoire).
function VillageService.ResetForDebug(player: Player): boolean
	local data = profileData(player)
	if not IS_STUDIO or not PlayerDataService.CanResetProfile() or data == nil then
		return false
	end
	data.vl = 0 -- DEC-068 : lotissements remis à zéro avec le village
	data.vn = 0 -- DEC-087 : niveaux des commerces aussi
	setVg(player, data, 0)
	player:SetAttribute(PATTR.VillageLevels, 0)
	rebuild(player)
	fireProgress(player, { kind = "PadsChanged" })
	return true
end

-- ===== Moteur de plaques par étapes, réutilisé par V1Service (lot V1-2, DEC-066) =====
-- Mêmes fonctions que pour le village, SANS changement de comportement : pièce de l'Art ou boîtes grises, hauteur du
-- sol (cache par vallée et par clé : V1Service préfixe ses clés « V1# »), repère d'un emplacement, sortie des avatars.
-- `site` : toute table { x, z, rot, size, plaque, exit } (Config/ValleyTemplate.Emplacements, SchoolGround).

VillageService.MakePiece = makePiece
VillageService.GroundY = groundY

function VillageService.SiteFrame(index: number, site: any, key: string): CFrame?
	return siteFrame(index, site :: VillageSite, key)
end

function VillageService.Eject(index: number, site: any)
	eject(index, site :: VillageSite)
end

-- ===== Init / Start =====

function VillageService.Init() end

function VillageService.Start()
	Net.OnServerEvent(Network.Names.VillageMove, VillageRequests.Validators.VillageMove, onMove)
	-- Décor fixe des 6 vallées (portails, voie, maisons endormies), avant tout joueur.
	if ValleyService.GetMapError() == nil then
		for index = 1, World.ValleyCount do
			local ok, err = pcall(buildDecor, index)
			if not ok then
				warn(`[Village] Décor de la vallée {index} non posé : {err}`)
			end
		end
	end
	-- Test PS5 du 14/12 (option A cachée) : un palier qui s'ouvre montre les plaques de ses clés.
	EconomyService.MultTierChanged:Connect(function(player: Player)
		local session = sessions[player]
		local data = profileData(player)
		if session and data then
			syncPlates(player, session, data.vg)
		end
	end)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		publish(player)
		-- Vallée occupée avant le chargement du profil : bâtiments et plaques posés maintenant.
		if sessions[player] then
			rebuild(player)
		end
	end)
	ValleyService.ValleyOccupied:Connect(function(player: Player, index: number)
		local ok, err = pcall(onOccupied, player, index)
		if not ok then
			warn(`[Village] {err}`)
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
	-- Ouverture : contrôle au plus une fois par seconde (aucune boucle par image).
	task.spawn(function()
		while true do
			task.wait(EconomyVillage.UnlockPollSeconds)
			for player in sessions do
				local ok, err = pcall(checkUnlock, player)
				if not ok then
					warn(`[Village] {err}`)
				end
				local levelsOk, levelsErr = pcall(checkLevels, player) -- DEC-087 : N-ième client des niveaux
				if not levelsOk then
					warn(`[Village] {levelsErr}`)
				end
			end
		end
	end)
end

return VillageService
