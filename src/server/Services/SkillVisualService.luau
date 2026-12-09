--!strict
-- SkillVisualService : objets visibles des compétences acquises du lot 1 de l'arbre v2 (DEC-074 « que chaque achat se voie », §7.1 point 5) : un objet par compétence à son emplacement fixe, modèle de l'Art ou forme provisoire couleur bois (DEC-077). Propriétaire : lead-luau-developer.
--
-- Garanties :
-- - Décor SEULEMENT : aucun effet de jeu, aucun argent, aucune Remote. Les effets sont dans VisitorService et
--   SignatureService ; ce service ne fait que montrer ce qui est acquis.
-- - Pose dans Station/Skills de la vallée du joueur (ValleyService.GetStationFolder) ; retiré au départ.
-- - Emplacements et formes : Config/SkillVisuals. Modèle de l'Art « MET_Assets/Skills/<model> » s'il est importé
--   (BuildingModels.CreateFromAsset), sinon Parts provisoires (bois, pierre grise, blanc), sans collision ni requête.
-- - Reconstruit (regroupé par task.defer) sur : compétences changées (ProgressService.SkillsChanged), vallée
--   occupée, remontées ou pistes changées. Lumières : la nuit (lit "Night") et pendant l'Heure de pointe ("Lever").
-- Attributs des Models (ClientContract.SkillObjectAttributes) : SkillId, SkillModel, SkillPlaceholder, SkillLit,
-- SkillAppearAt (lecture seule côté client : repère clignotant, vue de 2 s des paliers, interface de l'ui-ux).
--
-- API publique (serveur) :
--   SkillVisualService.Refresh(player)   -- reconstruit tout de suite (diagnostic, MET_Debug)
--   SkillVisualService.Count(player): number   -- objets posés (diagnostic)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BuildingModels = require(Shared.Utilities.BuildingModels)
local ClientContract = require(Shared.Types.ClientContract)
local SkillVisuals = require(Shared.Config.SkillVisuals)
local World = require(Shared.Config.World)

local DayCycleService = require(script.Parent.DayCycleService)
local LiftService = require(script.Parent.LiftService)
local ProgressService = require(script.Parent.ProgressService)
local SignatureService = require(script.Parent.SignatureService)
local SlopeService = require(script.Parent.SlopeService)
local ValleyService = require(script.Parent.ValleyService)

type Visual = SkillVisuals.Visual
type Piece = { size: Vector3, at: Vector3, tone: string, light: boolean? }

local SATTR = ClientContract.SkillObjectAttributes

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
local LIGHT_WARM = Color3.fromRGB(255, 205, 150)
local LIGHT_BEACON = Color3.fromRGB(255, 160, 70)

local function p(w: number, h: number, d: number, x: number, y: number, z: number, tone: string, light: boolean?): Piece
	return { size = Vector3.new(w, h, d), at = Vector3.new(x, y, z), tone = tone, light = light }
end

-- Formes provisoires (mètres ; `at` = centre de la pièce, pied au sol en y = 0).
local SHAPES: { [string]: { Piece } } = {
	Bench = { p(2, 0.5, 0.6, 0, 0.45, 0, "Wood"), p(2, 0.6, 0.15, 0, 0.9, 0.3, "Dark") },
	Sign = { p(0.2, 2, 0.2, 0, 1, 0, "Dark"), p(1.6, 1, 0.15, 0, 2, 0, "Wood") },
	Vehicle = { p(2.2, 2, 5, 0, 1.2, 0, "Wood"), p(2.2, 0.8, 1.6, 0, 2.6, -1.6, "Dark") },
	Bus = { p(2.6, 3, 8, 0, 1.7, 0, "Wood"), p(2.6, 0.3, 8, 0, 3.35, 0, "Snow") },
	Crate = { p(1, 0.8, 1, 0, 0.4, 0, "Wood") },
	Post = { p(0.3, 1.6, 0.3, 0, 0.8, 0, "Dark"), p(0.5, 0.3, 0.5, 0, 1.75, 0, "Stone", true) },
	Person = { p(0.6, 1.2, 0.4, 0, 0.9, 0, "Dark"), p(0.45, 0.45, 0.45, 0, 1.75, 0, "Stone") },
	Kiosk = { p(3, 2.6, 3, 0, 1.3, 0, "Wood"), p(3.6, 0.4, 3.6, 0, 2.8, 0, "Dark") },
	Shelter = {
		p(0.3, 2.5, 0.3, -1.8, 1.25, 0, "Dark"),
		p(0.3, 2.5, 0.3, 1.8, 1.25, 0, "Dark"),
		p(4, 0.3, 3, 0, 2.6, 0, "Wood"),
	},
	Fence = { p(3, 1, 0.15, 0, 0.5, 0, "Wood") },
	Table = { p(0.2, 0.8, 0.2, 0, 0.4, 0, "Dark"), p(1.4, 0.1, 1.4, 0, 0.85, 0, "Wood") },
	Cannon = { p(0.8, 1, 0.8, 0, 0.5, 0, "Stone"), p(0.6, 0.6, 1.8, 0, 1.3, 0, "Snow") },
	Lamp = { p(0.2, 3.5, 0.2, 0, 1.75, 0, "Dark"), p(0.5, 0.3, 0.5, 0, 3.65, 0, "Stone", true) },
	Lever = { p(0.6, 0.8, 0.6, 0, 0.4, 0, "Stone"), p(0.15, 1, 0.15, 0, 1.3, 0, "Dark") },
	Beacon = { p(0.3, 2, 0.3, 0, 1, 0, "Dark"), p(0.5, 0.4, 0.5, 0, 2.2, 0, "Stone", true) },
	Mound = { p(3, 0.8, 2.5, 0, 0.4, 0, "Snow") },
}

type Built = { folder: Folder, owned: { [string]: boolean }, pending: boolean }

local SkillVisualService = {}

local built: { [Player]: Built } = {}

local function placeholder(shape: string, lit: boolean): Model
	local model = Instance.new("Model")
	local s = World.StudsPerMeter
	for index, piece in SHAPES[shape] or SHAPES.Crate do
		local part = Instance.new("Part")
		part.Name = `Piece{index}`
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Size = piece.size * s
		part.CFrame = CFrame.new(piece.at * s)
		part.Color = TONES[piece.tone] or TONES.Wood
		part.Material = MATERIALS[piece.tone] or Enum.Material.WoodPlanks
		part.Parent = model
		if piece.light and lit then
			local light = Instance.new("PointLight")
			light.Name = "SkillLight"
			light.Brightness = 1.5
			light.Range = 14
			light.Color = if shape == "Beacon" then LIGHT_BEACON else LIGHT_WARM
			light.Enabled = false
			light.Parent = part
		end
	end
	model.WorldPivot = CFrame.new()
	return model
end

-- Points (studs locaux) et cap (radians autour de Y) où poser `visual`.
local function placesOf(player: Player, visual: Visual, budget: { n: number }): { { at: Vector2, yaw: number } }
	local s = World.StudsPerMeter
	local out: { { at: Vector2, yaw: number } } = {}
	if visual.anchor == "Fixed" then
		table.insert(out, { at = Vector2.new(visual.x * s, visual.z * s), yaw = 0 })
	elseif visual.anchor == "LiftBottom" then
		for _, lift in LiftService.Describe(player) or {} do
			local along = lift.top - lift.bottom
			if along.Magnitude > 1e-3 then
				local dir = along.Unit
				local side = Vector2.new(-dir.Y, dir.X)
				local at = lift.bottom + side * (visual.x * s) + dir * (visual.z * s)
				table.insert(out, { at = at, yaw = math.atan2(-dir.X, -dir.Y) })
			end
		end
	elseif visual.anchor == "SlopeLine" then
		local spacing = math.max(10, visual.spacing or 40) * s
		for _, slope in SlopeService.GetValidSlopes(player) do
			local carry = spacing / 2
			for index = 1, #slope.points - 1 do
				local a, b = slope.points[index], slope.points[index + 1]
				local segment = b - a
				local length = segment.Magnitude
				if length > 1e-3 then
					local dir = segment.Unit
					local side = Vector2.new(-dir.Y, dir.X)
					local t = carry
					while t <= length do
						if budget.n <= 0 then
							return out
						end
						budget.n -= 1
						table.insert(out, { at = a + dir * t + side * (visual.x * s), yaw = 0 })
						t += spacing
					end
					carry = t - length
				end
			end
		end
	end
	return out
end

local function isLit(visual: Visual, player: Player, night: boolean): boolean
	if visual.lit == "Night" then
		return night
	elseif visual.lit == "Lever" then
		return SignatureService.IsLeverActive(player)
	end
	return false
end

local function setLit(model: Model, lit: boolean)
	if model:GetAttribute(SATTR.Lit) == lit then
		return
	end
	model:SetAttribute(SATTR.Lit, lit)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Light") then
			descendant.Enabled = lit
		end
	end
end

local function clear(player: Player)
	local entry = built[player]
	built[player] = nil
	if entry and entry.folder.Parent then
		entry.folder:Destroy()
	end
end

local function rebuild(player: Player)
	local index = ValleyService.GetValleyIndex(player)
	local station = if index then ValleyService.GetStationFolder(index) else nil
	local origin = if index then ValleyService.GetOriginCFrame(index) else nil
	if index == nil or station == nil or origin == nil or not ValleyService.IsOccupiedBy(player) then
		clear(player)
		return
	end
	local entry = built[player]
	local previous = if entry then entry.owned else nil
	if entry == nil or entry.folder.Parent ~= station then
		if entry then
			entry.folder:Destroy()
		end
		local folder = Instance.new("Folder")
		folder.Name = SkillVisuals.Folder
		folder.Parent = station
		entry = { folder = folder, owned = {}, pending = false }
		built[player] = entry
	end
	local current = entry :: Built
	current.folder:ClearAllChildren()
	local skills = ProgressService.GetSkills(player)
	local owned: { [string]: boolean } = {}
	local now = Workspace:GetServerTimeNow()
	local night = DayCycleService.IsNight()
	local budget = { n = SkillVisuals.Limits.SlopeLineMax }
	local ids: { string } = {}
	for skillId in SkillVisuals.Visuals do
		if (skills[skillId] or 0) > 0 then
			table.insert(ids, skillId)
		end
	end
	table.sort(ids)
	for _, skillId in ids do
		owned[skillId] = true
		local appearAt = if previous ~= nil and not previous[skillId] then now else 0
		for number, visual in SkillVisuals.Visuals[skillId] do
			for placeIndex, place in placesOf(player, visual, budget) do
				local ground = ValleyService.ToWorld(index, place.at)
				if ground ~= nil then
					local art =
						BuildingModels.CreateFromAsset(visual.model, { `{SkillVisuals.AssetFolder}/{visual.model}` })
					local model = art or placeholder(visual.shape, visual.lit ~= nil)
					model.Name = `{skillId}_{number}_{placeIndex}`
					model:SetAttribute(SATTR.Skill, skillId)
					model:SetAttribute(SATTR.Model, visual.model)
					model:SetAttribute(SATTR.Placeholder, art == nil)
					model:SetAttribute(SATTR.AppearAt, appearAt)
					model:PivotTo(CFrame.new(ground) * origin.Rotation * CFrame.Angles(0, place.yaw, 0))
					model.Parent = current.folder
					setLit(model, isLit(visual, player, night))
				end
			end
		end
	end
	current.owned = owned
end

-- Regroupe les demandes de la même image (achat + changement de remontée, etc.).
local function schedule(player: Player)
	local entry = built[player]
	if entry and entry.pending then
		return
	end
	if entry then
		entry.pending = true
	end
	task.defer(function()
		local current = built[player]
		if current then
			current.pending = false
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
	local entry = built[player]
	if entry == nil then
		return
	end
	for _, model in entry.folder:GetChildren() do
		if model:IsA("Model") then
			local skillId = model:GetAttribute(SATTR.Skill)
			local list = if typeof(skillId) == "string" then SkillVisuals.Visuals[skillId] else nil
			local number = tonumber(string.match(model.Name, "^[%w]+_[%w]+_(%d+)_"))
			local visual = if list and number then list[number] else nil
			if visual and visual.lit then
				setLit(model, isLit(visual, player, night))
			end
		end
	end
end

function SkillVisualService.Refresh(player: Player)
	rebuild(player)
end

function SkillVisualService.Count(player: Player): number
	local entry = built[player]
	return if entry then #entry.folder:GetChildren() else 0
end

function SkillVisualService.Init() end

function SkillVisualService.Start()
	ProgressService.SkillsChanged:Connect(schedule)
	LiftService.LiftsChanged:Connect(schedule)
	SlopeService.SlopesChanged:Connect(schedule)
	ValleyService.ValleyOccupied:Connect(function(player: Player)
		schedule(player)
	end)
	ValleyService.ValleyReleased:Connect(function(player: Player)
		clear(player)
	end)
	Players.PlayerRemoving:Connect(clear)
	DayCycleService.PhaseChanged:Connect(function()
		local night = DayCycleService.IsNight()
		for player in built do
			refreshLights(player, night)
		end
	end)
	-- Gyrophares de l'Heure de pointe : état relu chaque seconde (quelques objets par station).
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
