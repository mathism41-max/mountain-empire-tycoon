--!strict
-- SkillVisualService : objets visibles des compétences acquises du lot 1 de l'arbre v2 (DEC-074 « que chaque achat se voie », §7.1 point 5) : modèle de l'Art ou décor réutilisé à sa place, forme provisoire couleur bois sinon (DEC-077). Propriétaire : lead-luau-developer.
--
-- Garanties :
-- - Décor SEULEMENT : aucun effet de jeu, aucun argent, aucune Remote. Les effets sont dans VisitorService et
--   SignatureService ; ce service ne fait que montrer ce qui est acquis.
-- - Pose dans Station/Skills de la vallée du joueur (ValleyService.GetStationFolder) ; retiré au départ.
-- - Emplacements, orientations, modèles : Config/SkillVisuals ; places calculées par Utilities/SkillVisualRules (mêmes
--   règles que tests/unit/SkillVisuals.spec). Modèle « MET_Assets/<asset> » s'il est importé
--   (BuildingModels.CreateFromAsset), sinon Parts provisoires sans collision ni requête.
-- - Lot 2 (docs/reports/import-arbre-lot2-2026-12-09.md) : personnel joué par les figurants P9 (`look` : à pied, skis
--   et bâtons retirés, abaissé de SoleHeight, recoloré), 2e modèle soudé (`attach` : figurant sur le repère Stand,
--   plateau du serveur), effets au sol alignés sur la normale du relief (`ground`). Seulement avec le modèle de l'Art.
-- - Relecture QA M2 : AUCUNE lumière ajoutée, et toute Light d'un modèle réutilisé est RETIRÉE (Neon seulement) : le
--   quota partagé de 24 PointLight par vallée (village) n'est pas entamé. L'allumage (Neon / matière éteinte) est
--   fait par le client (Controllers/SkillVisualController) d'après l'attribut SkillLit, posé ici au changement.
-- - Relecture QA M3 : reconstruction PARTIELLE (seuls les objets ajoutés, retirés ou dont la place a changé sont
--   recréés ; clé SkillVisualRules.Key, signature PlaceSignature), au plus 1 fois par seconde et par joueur
--   (Limits.RebuildSeconds ; demandes groupées). Déclencheurs : compétences changées (ProgressService.SkillsChanged),
--   vallée occupée, remontées ou pistes changées.
-- - Mouvements : côté client seulement (PivotTo local, aucun coût serveur). Le serveur ne pose que des attributs
--   (ClientContract.SkillObjectAttributes) : SkillMotion, SkillVehicle, SkillSlot, SkillYaw ; SkillArriveAt (véhicule :
--   groupe arrivé, VisitorService.GroupArrived ; car d'Émile : BellArrivesAt du joueur) ; SkillPulseAt (cloche sonnée).
--   Tag CollectionService Config/SkillVisuals.Tag sur chaque objet.
--
-- API publique (serveur) :
--   SkillVisualService.Refresh(player)   -- reconstruit tout de suite (diagnostic, MET_Debug)
--   SkillVisualService.Count(player): number   -- objets posés (diagnostic)
--   SkillVisualService.GetDebug(player): { [string]: any }?   -- MET_Debug "SkillVisuals" : objets, trous, reconstructions

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BuildingModels = require(Shared.Utilities.BuildingModels)
local ClientContract = require(Shared.Types.ClientContract)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local SkillVisualRules = require(Shared.Utilities.SkillVisualRules)
local SkillVisuals = require(Shared.Config.SkillVisuals)
local World = require(Shared.Config.World)
local R15Rules = require(Shared.Utilities.R15Rules)

local CharacterRigService = require(script.Parent.CharacterRigService)
local DayCycleService = require(script.Parent.DayCycleService)
local LiftService = require(script.Parent.LiftService)
local ProgressService = require(script.Parent.ProgressService)
local SignatureService = require(script.Parent.SignatureService)
local SlopeService = require(script.Parent.SlopeService)
local ValleyService = require(script.Parent.ValleyService)
local VisitorService = require(script.Parent.VisitorService)

type Visual = SkillVisuals.Visual
type Place = SkillVisualRules.Place

local SATTR = ClientContract.SkillObjectAttributes
local PATTR = ClientContract.PlayerAttributes
local S = World.StudsPerMeter
local VEHICLE_REST_SECONDS = 20 -- s : un véhicule garé ne repart pas avant (skieurs qui descendent)

-- Teintes provisoires (DEC-077 : bois, pierre, neige ; aucune couleur vive).
local TONES: { [string]: Color3 } = table.freeze({
	Wood = Color3.fromRGB(150, 111, 72),
	Dark = Color3.fromRGB(98, 70, 46),
	Stone = Color3.fromRGB(140, 140, 135),
	Snow = Color3.fromRGB(235, 238, 240),
})
local MATERIALS: { [string]: Enum.Material } = table.freeze({
	Wood = Enum.Material.WoodPlanks,
	Dark = Enum.Material.Wood,
	Stone = Enum.Material.Slate,
	Snow = Enum.Material.Snow,
})
local GLOW_COLOR = Color3.fromRGB(255, 182, 92)
local POLE_COLOR = Color3.fromRGB(74, 48, 32)

type Entry = {
	model: Model,
	skillId: string,
	visual: Visual,
	signature: string,
	place: Place,
	path: SkillVisualRules.ParkingPath?,
	rig: boolean, -- DEC-115 : personnage R15 posé (refait quand son gabarit devient prêt)
}

type Built = {
	folder: Folder,
	entries: { [string]: Entry },
	owned: { [string]: boolean }?, -- nil avant la 1re pose (rien n'« apparaît » au chargement)
	scheduled: boolean,
	lastAt: number, -- os.clock() de la dernière reconstruction
	rebuilds: number,
	created: number,
	removed: number,
}

local SkillVisualService = {}

local built: { [Player]: Built } = {}
local bellConnections: { [Player]: { RBXScriptConnection } } = {}

-- ===== Modèles =====

local function placeholder(shape: string): Model
	local model = Instance.new("Model")
	for index, piece in SkillVisuals.Shapes[shape] or SkillVisuals.Shapes.Crate do
		local part = Instance.new("Part")
		part.Name = if piece.glow then "Glow" else `Piece{index}`
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Size = piece.size * S
		part.CFrame = CFrame.new(piece.at * S)
		part.Color = if piece.glow then GLOW_COLOR else TONES[piece.tone] or TONES.Wood
		part.Material = MATERIALS[piece.tone] or Enum.Material.WoodPlanks
		part.Parent = model
	end
	model.WorldPivot = CFrame.new()
	return model
end

-- Relecture QA M2 : ni PointLight ni SpotLight sur les objets de l'arbre ; repères et collisions invisibles.
local function sanitize(model: Model)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Light") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.CanTouch = false
			if descendant.Name == "Markers" then
				descendant.CanCollide = false
				descendant.CanQuery = false
				descendant.Transparency = 1
			end
		end
	end
end

-- Lot 2 : figurant P9 À PIED (fiche import-arbre-lot2, « PNJ proposés ») : skis et bâtons retirés, abaissé de son
-- attribut SoleHeight (studs, borné 0..1), veste (Jacket) et couvre-chef (Helmet ou Beanie) recolorés si `look` le dit.
-- `figure` : copie du modèle P9 (pivot au sol entre les pieds, PrimaryPart = Jacket : GetPivot / PivotTo seulement).
local function walkFigure(figure: Instance, look: SkillVisuals.Look)
	if not figure:IsA("Model") then
		return
	end
	for _, descendant in figure:GetDescendants() do
		if descendant:IsA("BasePart") and (descendant.Name == "Skis" or descendant.Name == "Poles") then
			descendant:Destroy()
		end
	end
	local sole = figure:GetAttribute("SoleHeight")
	if typeof(sole) == "number" and sole == sole and sole > 0 then
		figure:PivotTo(figure:GetPivot() * CFrame.new(0, -math.clamp(sole, 0, 1), 0))
	end
	local jacket = figure:FindFirstChild("Jacket", true)
	if look.coat and jacket and jacket:IsA("BasePart") then
		jacket.Color = look.coat
	end
	local hat = figure:FindFirstChild("Helmet", true) or figure:FindFirstChild("Beanie", true)
	if look.hat and hat and hat:IsA("BasePart") then
		hat.Color = look.hat
	end
end

local function isFigurePath(path: string): boolean
	return string.sub(path, 1, 11) == "Characters/"
end

-- Règle du créateur (DEC-115, rappelée le 2026-12-10) : figurant P9 -> vrai personnage Roblox R15 nommé
-- (SkillVisuals.FigureRigs) dès que son gabarit est prêt ; nil : figurant P9 gardé (repli).
local function rigFor(path: string?): string?
	local key = if path then SkillVisuals.FigureRigs[path] else nil
	return if key and CharacterRigService.HasNamed(key) then key else nil
end

-- Vrai si ce visuel montre (ou montrerait) un personnage R15 : reconstruit quand un gabarit devient prêt.
local function wantsRig(visual: Visual): boolean
	return rigFor(visual.asset) ~= nil or (visual.attach ~= nil and rigFor(visual.attach.asset) ~= nil)
end

-- Remplace la copie P9 `inner` par le personnage R15 `key`, posé au même pivot (sol entre les pieds) : à pied si
-- `look` est donné (veste de look.coat), sinon sur ses skis. Clip Idle joué par les clients (NpcRigController).
local function swapFigure(inner: Instance, key: string, look: SkillVisuals.Look?): boolean
	if not inner:IsA("Model") or inner.Parent == nil then
		return false
	end
	local figure = CharacterRigService.NewFigure(key, {
		paint = R15Rules.NamedLook(key, if look then look.coat else nil),
		onSkis = look == nil,
		clip = "Idle",
	})
	if figure == nil then
		return false
	end
	figure:PivotTo(inner:GetPivot())
	figure.Parent = inner.Parent
	inner:Destroy()
	return true
end

-- Repère `name` (Attachment sous la Part `Markers`) d'un modèle posé à l'origine : CFrame dans le repère du modèle,
-- réduite à sa position et à son cap horizontal (l'axe vertical du repère n'est jamais supposé).
local function markerFrame(model: Model, name: string): CFrame?
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Attachment") and descendant.Name == name then
			local parent = descendant.Parent
			if parent and parent.Name == "Markers" then
				local frame = descendant.WorldCFrame
				local flat = Vector3.new(frame.LookVector.X, 0, frame.LookVector.Z)
				if flat.Magnitude < 1e-3 then
					return CFrame.new(frame.Position)
				end
				return CFrame.lookAt(frame.Position, frame.Position + flat.Unit)
			end
		end
	end
	return nil
end

-- Lot 2 : 2e modèle soudé (`attach`), sur le repère du modèle de l'Art s'il existe, sinon en `attach.at` (studs).
-- Absent du jeu : rien. Le modèle principal est encore à l'origine (WorldPivot = CFrame.new()).
local function addAttach(model: Model, visual: Visual)
	local attach = visual.attach
	if attach == nil then
		return
	end
	local extra = BuildingModels.CreateFromAsset("Attach", { attach.asset })
	if extra == nil then
		return
	end
	local look = visual.look
	local inner = extra:FindFirstChild("Asset")
	local rigKey = rigFor(attach.asset)
	if inner and rigKey and swapFigure(inner, rigKey, look) then
		-- DEC-115 : personnage R15 à la place du figurant P9.
	elseif look and isFigurePath(attach.asset) and inner then
		walkFigure(inner, look)
	end
	local at = if attach.marker then markerFrame(model, attach.marker) else nil
	extra:PivotTo(at or CFrame.new(attach.at))
	extra.Parent = model
end

-- Lot 2 : effet au sol (`ground`) aligné sur la normale du relief au centre (avant gardé dans le plan de la pente),
-- remonté de 0,05 stud (fiche PackedSnow) ; sans relief touché : pose à plat d'avant.
local GROUND_LIFT = 0.05
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include

local function onRelief(flat: CFrame): CFrame
	groundParams.FilterDescendantsInstances = { Workspace.Terrain }
	local hit = Workspace:Raycast(flat.Position + Vector3.new(0, 20, 0), Vector3.new(0, -60, 0), groundParams)
	if hit == nil or hit.Normal.Y < 0.5 then
		return flat
	end
	local up = hit.Normal
	local forward = flat.LookVector - up * flat.LookVector:Dot(up)
	if forward.Magnitude < 1e-3 then
		return flat
	end
	forward = forward.Unit
	local right = forward:Cross(up)
	return CFrame.fromMatrix(hit.Position + up * GROUND_LIFT, right, up, -forward)
end

-- Poteau de bois sous l'objet (gyrophare de la dameuse) : de y = -pole à 0 dans le repère du modèle.
local function addPole(model: Model, pole: number)
	local part = Instance.new("Part")
	part.Name = "Pole"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Size = Vector3.new(0.5, pole, 0.5)
	part.CFrame = CFrame.new(0, -pole / 2, 0)
	part.Color = POLE_COLOR
	part.Material = Enum.Material.Wood
	part.Parent = model
end

local function isLit(visual: Visual, player: Player, night: boolean): boolean
	if visual.lit == "Night" then
		return night
	elseif visual.lit == "Lever" then
		return SignatureService.IsLeverActive(player)
	end
	return false
end

local function setLit(entry: Entry, lit: boolean)
	if entry.visual.lit ~= nil and entry.model:GetAttribute(SATTR.Lit) ~= lit then
		entry.model:SetAttribute(SATTR.Lit, lit)
	end
end

-- ===== Places =====

local function contextOf(player: Player): SkillVisualRules.Context
	local lifts: { SkillVisualRules.LiftInfo } = {}
	for _, lift in LiftService.Describe(player) or {} do
		table.insert(lifts, { bottom = lift.bottom / S, top = lift.top / S, kind = lift.kind })
	end
	local slopes: { SkillVisualRules.SlopeInfo } = {}
	for _, slope in SlopeService.GetValidSlopes(player) do
		local points: { Vector2 } = {}
		for _, point in slope.points do
			table.insert(points, point / S)
		end
		table.insert(slopes, { points = points })
	end
	return { lifts = lifts, slopes = slopes, guide = NewStartLayout.GuideSlope() } -- nouveau début : fin en (4 ; 8)
end

type Wanted = { skillId: string, visual: Visual, place: Place, signature: string }

local function wanted(player: Player): ({ [string]: Wanted }, { [string]: boolean })
	local skills = ProgressService.GetSkills(player)
	local ids: { string } = {}
	for skillId in SkillVisuals.Visuals do
		if (skills[skillId] or 0) > 0 then
			table.insert(ids, skillId)
		end
	end
	table.sort(ids) -- ordre stable : le budget des lampadaires tombe toujours sur les mêmes
	local context = contextOf(player)
	local budget = { n = SkillVisuals.Limits.SlopeLineMax }
	local out: { [string]: Wanted } = {}
	local owned: { [string]: boolean } = {}
	for _, skillId in ids do
		owned[skillId] = true
		for number, visual in SkillVisuals.Visuals[skillId] do
			for placeIndex, place in SkillVisualRules.Places(visual, context, budget) do
				out[SkillVisualRules.Key(skillId, number, placeIndex)] = {
					skillId = skillId,
					visual = visual,
					place = place,
					signature = SkillVisualRules.PlaceSignature(place),
				}
			end
		end
	end
	return out, owned
end

local function create(
	key: string,
	want: Wanted,
	index: number,
	origin: CFrame,
	appearAt: number,
	player: Player,
	night: boolean
): Entry?
	local ground = ValleyService.ToWorld(index, want.place.at * S)
	if ground == nil then
		return nil
	end
	local visual = want.visual
	local asset = visual.asset
	-- 2026-12-10 : modèles préférés d'abord (`prefer`, palier 1 « bois »), puis `asset` ; aucun importé : forme provisoire.
	local paths: { string } = table.clone(visual.prefer or {})
	if asset then
		table.insert(paths, asset)
	end
	local art = if #paths > 0 then BuildingModels.CreateFromAsset(key, paths) else nil
	local model = art or placeholder(visual.shape)
	model.Name = key
	if art then
		-- Lot 2 : personnel joué par un figurant P9 (à pied, recoloré) ; 2e modèle soudé (figurant sur Stand, plateau).
		local look = visual.look
		local inner = art:FindFirstChild("Asset")
		local rigKey = rigFor(asset)
		if inner and rigKey and swapFigure(inner, rigKey, look) then
			-- DEC-115 : personnage R15 à la place du figurant P9.
		elseif look and asset and isFigurePath(asset) and inner then
			walkFigure(inner, look)
		end
		addAttach(art, visual)
	end
	sanitize(model)
	local pole = visual.pole
	if pole and pole > 0 then
		addPole(model, pole)
	end
	model:SetAttribute(SATTR.Skill, want.skillId)
	model:SetAttribute(SATTR.Model, visual.model)
	model:SetAttribute(SATTR.Placeholder, art == nil)
	model:SetAttribute(SATTR.AppearAt, appearAt)
	local path: SkillVisualRules.ParkingPath? = nil
	if visual.motion then
		model:SetAttribute(SATTR.Motion, visual.motion)
	end
	if visual.motion == "Vehicle" and visual.vehicle then
		model:SetAttribute(SATTR.Vehicle, visual.vehicle)
		model:SetAttribute(SATTR.Slot, Vector3.new(want.place.at.X, 0, want.place.at.Y))
		model:SetAttribute(SATTR.Yaw, want.place.yaw)
		model:SetAttribute(SATTR.ArriveAt, 0)
		path = SkillVisualRules.ParkingPath(want.place.at, want.place.yaw)
	elseif visual.motion == "Bell" then
		model:SetAttribute(SATTR.PulseAt, 0)
	end
	local pose = CFrame.new(ground + Vector3.new(0, want.place.y, 0))
		* origin.Rotation
		* CFrame.Angles(0, want.place.yaw, 0)
	model:PivotTo(if visual.ground and art then onRelief(pose) else pose)
	model:AddTag(SkillVisuals.Tag)
	local entry: Entry = {
		model = model,
		skillId = want.skillId,
		visual = visual,
		signature = want.signature,
		place = want.place,
		path = path,
		rig = wantsRig(visual),
	}
	setLit(entry, isLit(visual, player, night))
	return entry
end

local function clear(player: Player)
	local entry = built[player]
	built[player] = nil
	if entry and entry.folder.Parent then
		entry.folder:Destroy()
	end
end

-- Reconstruction PARTIELLE (relecture QA M3).
local function rebuild(player: Player)
	local index = ValleyService.GetValleyIndex(player)
	local station = if index then ValleyService.GetStationFolder(index) else nil
	local origin = if index then ValleyService.GetOriginCFrame(index) else nil
	if index == nil or station == nil or origin == nil or not ValleyService.IsOccupiedBy(player) then
		clear(player)
		return
	end
	local current = built[player]
	if current == nil or current.folder.Parent ~= station then
		if current then
			current.folder:Destroy()
		end
		local folder = Instance.new("Folder")
		folder.Name = SkillVisuals.Folder
		folder.Parent = station
		current = {
			folder = folder,
			entries = {},
			owned = nil,
			scheduled = false,
			lastAt = 0,
			rebuilds = 0,
			created = 0,
			removed = 0,
		}
		built[player] = current
	end
	local state = current :: Built
	state.lastAt = os.clock()
	state.rebuilds += 1
	local wants, owned = wanted(player)
	-- Retirés ou déplacés.
	for key, entry in state.entries do
		local want = wants[key]
		if
			want == nil
			or want.signature ~= entry.signature
			or entry.model.Parent ~= state.folder
			or entry.rig ~= wantsRig(want.visual)
		then
			entry.model:Destroy()
			state.entries[key] = nil
			state.removed += 1
		end
	end
	-- Ajoutés (ou déplacés).
	local previous = state.owned
	local now = Workspace:GetServerTimeNow()
	local night = DayCycleService.IsNight()
	for key, want in wants do
		if state.entries[key] == nil then
			local fresh = previous ~= nil and not previous[want.skillId]
			local entry = create(key, want, index, origin, if fresh then now else 0, player, night)
			if entry then
				entry.model.Parent = state.folder
				state.entries[key] = entry
				state.created += 1
			end
		end
	end
	state.owned = owned
end

-- Demandes groupées, au plus une reconstruction par Limits.RebuildSeconds (relecture QA M3).
local function schedule(player: Player)
	local state = built[player]
	if state and state.scheduled then
		return
	end
	if state then
		state.scheduled = true
	end
	local wait = if state then math.max(0, SkillVisuals.Limits.RebuildSeconds - (os.clock() - state.lastAt)) else 0
	task.delay(wait, function()
		local current = built[player]
		if current then
			current.scheduled = false
		end
		if player.Parent ~= nil then
			local ok, err = pcall(rebuild, player)
			if not ok then
				warn(`[SkillVisual] {err}`)
			end
		end
	end)
end

local function refreshLights(player: Player, night: boolean)
	local state = built[player]
	if state == nil then
		return
	end
	for _, entry in state.entries do
		if entry.visual.lit then
			setLit(entry, isLit(entry.visual, player, night))
		end
	end
end

-- ===== Véhicules et cloche (attributs seulement ; le mouvement est côté client) =====

local function dispatch(player: Player, vehicle: string, arriveAt: number?)
	local state = built[player]
	if state == nil then
		return
	end
	local now = Workspace:GetServerTimeNow()
	for _, entry in state.entries do
		local path = entry.path
		if path and entry.visual.vehicle == vehicle then
			local current = entry.model:GetAttribute(SATTR.ArriveAt)
			local busy = typeof(current) == "number" and now < current + VEHICLE_REST_SECONDS
			if not busy then
				local soonest = now + SkillVisualRules.ParkingSeconds(path)
				entry.model:SetAttribute(SATTR.ArriveAt, math.max(soonest, arriveAt or 0))
			end
		end
	end
end

local function pulseBell(player: Player)
	local state = built[player]
	if state == nil then
		return
	end
	local now = Workspace:GetServerTimeNow()
	for _, entry in state.entries do
		if entry.visual.motion == "Bell" then
			entry.model:SetAttribute(SATTR.PulseAt, now)
		end
	end
end

local function watchBell(player: Player)
	if bellConnections[player] then
		return
	end
	bellConnections[player] = {
		player:GetAttributeChangedSignal(PATTR.BellArrivesAt):Connect(function()
			local value = player:GetAttribute(PATTR.BellArrivesAt)
			if typeof(value) == "number" and value > Workspace:GetServerTimeNow() then
				pulseBell(player)
				dispatch(player, "EmileBus", value)
			end
		end),
	}
end

local function unwatch(player: Player)
	for _, connection in bellConnections[player] or {} do
		connection:Disconnect()
	end
	bellConnections[player] = nil
end

-- ===== API =====

function SkillVisualService.Refresh(player: Player)
	rebuild(player)
end

function SkillVisualService.Count(player: Player): number
	local state = built[player]
	local n = 0
	if state then
		for _ in state.entries do
			n += 1
		end
	end
	return n
end

function SkillVisualService.GetDebug(player: Player): { [string]: any }?
	local state = built[player]
	if state == nil then
		return nil
	end
	local placeholders: { string } = {}
	local models = 0
	local vehicles: { [string]: number } = {}
	for key, entry in state.entries do
		models += 1
		if entry.model:GetAttribute(SATTR.Placeholder) == true then
			table.insert(placeholders, `{key} ({entry.visual.model})`)
		end
		if entry.visual.vehicle then
			local at = entry.model:GetAttribute(SATTR.ArriveAt)
			vehicles[key] = if typeof(at) == "number" then at else 0
		end
	end
	table.sort(placeholders)
	local lights = 0
	for _, descendant in state.folder:GetDescendants() do
		if descendant:IsA("Light") then
			lights += 1
		end
	end
	return {
		objects = models,
		placeholders = placeholders,
		vehicles = vehicles,
		lights = lights, -- doit rester 0 (relecture QA M2)
		rebuilds = state.rebuilds,
		created = state.created,
		removed = state.removed,
	}
end

function SkillVisualService.Init() end

function SkillVisualService.Start()
	ProgressService.SkillsChanged:Connect(schedule)
	LiftService.LiftsChanged:Connect(schedule)
	SlopeService.SlopesChanged:Connect(schedule)
	ValleyService.ValleyOccupied:Connect(function(player: Player)
		watchBell(player)
		schedule(player)
	end)
	ValleyService.ValleyReleased:Connect(function(player: Player)
		clear(player)
	end)
	VisitorService.GroupArrived:Connect(function(player: Player, vehicle: string)
		-- Le car d'Émile suit la cloche (BellArrivesAt) : déjà parti quand le groupe arrive.
		if vehicle ~= "EmileBus" then
			dispatch(player, vehicle, nil)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		unwatch(player)
		clear(player)
	end)
	-- DEC-115 : gabarit nommé prêt (pisteur, personnel) -> figurants P9 remplacés par les personnages R15.
	CharacterRigService.NamedReady:Connect(function(key: string)
		for _, rigKey in SkillVisuals.FigureRigs do
			if rigKey == key then
				for player in built do
					schedule(player)
				end
				return
			end
		end
	end)
	DayCycleService.PhaseChanged:Connect(function()
		local night = DayCycleService.IsNight()
		for player in built do
			refreshLights(player, night)
		end
	end)
	-- Gyrophares de l'Heure de pointe : état relu chaque seconde (attribut posé seulement au changement).
	task.spawn(function()
		while true do
			task.wait(1)
			local night = DayCycleService.IsNight()
			for player in built do
				local ok, err = pcall(refreshLights, player, night)
				if not ok then
					warn(`[SkillVisual] {err}`)
				end
			end
		end
	end)
end

return SkillVisualService
