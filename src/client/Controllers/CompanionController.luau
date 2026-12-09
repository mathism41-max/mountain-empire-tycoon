--!strict
-- CompanionController : le compagnon de chaque joueur le suit à pied (ou en vol), avec ses animations Idle / Walk / Run / Fly, copie locale sur chaque client. Propriétaire : lead-luau-developer.
--
-- Principes (DEC-099 point 2 ; Config/Companions, Utilities/CompanionRules, Services/CompanionService) :
-- - Derrière l'interrupteur Features.Companions (FeatureGate, OFF par défaut) : le serveur ne pose l'attribut Player
--   « Companion » (clé de Config/Companions.Models) que si l'interrupteur est ouvert ; ici on suit l'attribut, rien de plus.
-- - Copie LOCALE du modèle de l'Art (ReplicatedStorage.MET_Assets.<dossier>.<modèle>) par joueur : aucune position
--   répliquée. Pièces ancrées, sans collision ni requête, déplacées par PivotTo ; posées au sol par un rayon (oiseaux
--   en vol : FlyHeight au-dessus). Les os bougent par l'Animator de l'AnimationController du modèle (dossier
--   « Animations » : Idle, Walk, Run, Joy, Fly ; pistes chargées APRÈS la mise dans Workspace, comme WildlifeController).
-- - Allure d'après la vitesse réelle du compagnon (CompanionRules.Gait, hystérésis), fondu GaitFadeSeconds, vitesse de
--   lecture de Walk / Run réglée sur la vitesse (CompanionRules.PlaybackSpeed).
-- - Budget PS5 : animé à moins de AnimateStuds de la caméra, posé mais figé jusqu'à ShowStuds (pistes arrêtées), retiré
--   du monde au-delà. Le compagnon du joueur local est toujours animé.
--
-- API : CompanionController.GetDebug(): { [string]: any }

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local ClientContract = require(Types:WaitForChild("ClientContract"))
local CompanionRules = require(Utilities:WaitForChild("CompanionRules"))
local Companions = require(Config:WaitForChild("Companions"))

type Gait = CompanionRules.Gait

type Entry = {
	player: Player,
	key: string,
	spec: Companions.CompanionModel,
	model: Model,
	animator: Animator?,
	tracks: { [string]: AnimationTrack },
	gait: Gait?,
	playing: AnimationTrack?,
	position: Vector3?,
	facing: CFrame,
	bottom: number, -- hauteur du pivot au-dessus du bas du modèle
	shown: boolean,
	loaded: boolean,
	missingTracks: { string },
}

local PATTR = ClientContract.PlayerAttributes
local FOLDER_NAME = "MET_Companions"
local RAY_HEIGHT = 30
local GAITS: { Gait } = { "Idle", "Walk", "Run", "Fly" }

local CompanionController = {}

local folder: Folder? = nil
local entries: { [Player]: Entry } = {}
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function template(spec: Companions.CompanionModel): Model?
	local root = ReplicatedStorage:FindFirstChild("MET_Assets")
	local family = if root then root:FindFirstChild(spec.folder) else nil
	local asset = if family then family:FindFirstChild(spec.model) else nil
	return if asset and asset:IsA("Model") then asset else nil
end

local function stopAll(entry: Entry)
	for _, track in entry.tracks do
		if track.IsPlaying then
			track:Stop(Companions.GaitFadeSeconds)
		end
	end
	entry.playing = nil
	entry.gait = nil
end

local function destroyEntry(entry: Entry)
	stopAll(entry)
	for _, track in entry.tracks do
		track:Destroy()
	end
	table.clear(entry.tracks)
	entry.model:Destroy()
end

local function newEntry(player: Player, key: string): Entry?
	local spec = Companions.Models[key]
	if spec == nil then
		return nil
	end
	local asset = template(spec)
	if asset == nil then
		warn(`[Companion] Modèle absent : MET_Assets.{spec.folder}.{spec.model}`)
		return nil
	end
	local copy = asset:Clone()
	copy.Name = `Companion_{player.UserId}`
	for _, descendant in copy:GetDescendants() do
		if descendant:IsA("LuaSourceContainer") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
		end
	end
	local pivot = copy:GetPivot()
	local boxCFrame, boxSize = copy:GetBoundingBox()
	local bottom = pivot.Position.Y - (boxCFrame.Position.Y - boxSize.Y / 2)
	local controller = copy:FindFirstChildOfClass("AnimationController")
	local animator = if controller then controller:FindFirstChildOfClass("Animator") else nil
	if controller and animator == nil then
		-- Lot importé sans Animator (fiche import-compagnons) : ajouté sur la copie locale.
		local created = Instance.new("Animator")
		created.Parent = controller
		animator = created
	end
	return {
		player = player,
		key = key,
		spec = spec,
		model = copy,
		animator = animator,
		tracks = {},
		gait = nil,
		playing = nil,
		position = nil,
		facing = CFrame.identity,
		bottom = math.max(0, bottom),
		shown = false,
		loaded = false,
		missingTracks = {},
	}
end

-- Pistes chargées une fois la copie dans Workspace (Animator:LoadAnimation).
local function loadTracks(entry: Entry)
	if entry.loaded then
		return
	end
	entry.loaded = true
	local animator = entry.animator
	local animations = entry.model:FindFirstChild("Animations")
	for _, gait in GAITS do
		local animation = if animations then animations:FindFirstChild(gait) else nil
		if animator and animation and animation:IsA("Animation") then
			local ok, track = pcall(function(): AnimationTrack
				return animator:LoadAnimation(animation)
			end)
			if ok and track then
				track.Looped = true
				track.Priority = if gait == "Idle" then Enum.AnimationPriority.Idle else Enum.AnimationPriority.Movement
				entry.tracks[gait] = track
				continue
			end
		end
		if gait ~= "Fly" or entry.spec.flyer then
			table.insert(entry.missingTracks, gait)
		end
	end
end

local function play(entry: Entry, gait: Gait, speed: number)
	-- Piste manquante : Fly -> Run -> Walk ; Run -> Walk ; Idle seul.
	local track = entry.tracks[gait]
	if track == nil and gait ~= "Idle" then
		track = (if gait == "Fly" then entry.tracks.Run else nil) or entry.tracks.Walk
	end
	if track ~= entry.playing then
		if entry.playing then
			entry.playing:Stop(Companions.GaitFadeSeconds)
		end
		if track then
			track:Play(Companions.GaitFadeSeconds)
		end
		entry.playing = track
	end
	entry.gait = gait
	if track then
		track:AdjustSpeed(CompanionRules.PlaybackSpeed(gait, speed, entry.spec))
	end
end

local function setShown(entry: Entry, shown: boolean)
	if entry.shown == shown then
		return
	end
	entry.shown = shown
	entry.model.Parent = if shown then folder else nil
	if shown then
		loadTracks(entry)
	else
		stopAll(entry)
		entry.position = nil
	end
end

local function groundY(point: Vector3, owner: Model?): number?
	rayParams.FilterDescendantsInstances = if owner and folder then { owner, folder :: Folder } else {}
	local hit = Workspace:Raycast(point + Vector3.new(0, RAY_HEIGHT, 0), Vector3.new(0, -2 * RAY_HEIGHT, 0), rayParams)
	return if hit then hit.Position.Y else nil
end

local function refresh(player: Player)
	local value = player:GetAttribute(PATTR.Companion)
	local key = if typeof(value) == "string" and Companions.Models[value] ~= nil then value else nil
	local entry = entries[player]
	if entry and entry.key == key then
		return
	end
	if entry then
		destroyEntry(entry)
		entries[player] = nil
	end
	if key then
		local created = newEntry(player, key)
		if created then
			entries[player] = created
		end
	end
end

local function stepEntry(entry: Entry, dt: number, cameraPosition: Vector3?, isLocal: boolean)
	local character = entry.player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		setShown(entry, false)
		return
	end
	local ownerCFrame = root.CFrame
	local distance = if cameraPosition then (ownerCFrame.Position - cameraPosition).Magnitude else 0
	local detail = if isLocal then "Animate" else CompanionRules.Detail(distance)
	if detail == "Hidden" then
		setShown(entry, false)
		return
	end
	setShown(entry, true)
	local target = CompanionRules.FollowPoint(ownerCFrame, 1)
	local floor = groundY(target, character)
	local previous = entry.position
	local flatTarget = Vector3.new(target.X, floor or (ownerCFrame.Position.Y - 3), target.Z)
	local position = if previous then CompanionRules.Step(previous, flatTarget, dt) else flatTarget
	local moved = if previous then Vector3.new(position.X - previous.X, 0, position.Z - previous.Z) else Vector3.zero
	local speed = if dt > 0 then moved.Magnitude / dt else 0
	if moved.Magnitude > 0.01 then
		entry.facing = CFrame.lookAt(Vector3.zero, moved)
	elseif speed < Companions.WalkFrom then
		-- À l'arrêt : regarde dans le sens du joueur.
		local look = ownerCFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 1e-3 then
			entry.facing = entry.facing:Lerp(CFrame.lookAt(Vector3.zero, flat), math.min(1, dt * 4))
		end
	end
	local gait = CompanionRules.Gait(speed, entry.spec.flyer, entry.gait)
	local lift = if gait == "Fly" then Companions.FlyHeight else 0
	entry.position = position
	entry.model:PivotTo(CFrame.new(position + Vector3.new(0, entry.bottom + lift, 0)) * entry.facing)
	if detail == "Animate" then
		play(entry, gait, speed)
	elseif entry.playing then
		stopAll(entry)
	end
end

function CompanionController.GetDebug(): { [string]: any }
	local list = {}
	for player, entry in entries do
		table.insert(list, {
			player = player.Name,
			key = entry.key,
			shown = entry.shown,
			gait = entry.gait,
			tracks = (function()
				local names = {}
				for name in entry.tracks do
					table.insert(names, name)
				end
				table.sort(names)
				return table.concat(names, ",")
			end)(),
			missing = table.concat(entry.missingTracks, ","),
		})
	end
	return { companions = list }
end

function CompanionController.Start()
	local container = Instance.new("Folder")
	container.Name = FOLDER_NAME
	container.Parent = Workspace
	folder = container
	local function watch(player: Player)
		player:GetAttributeChangedSignal(PATTR.Companion):Connect(function()
			refresh(player)
		end)
		refresh(player)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		local entry = entries[player]
		if entry then
			destroyEntry(entry)
			entries[player] = nil
		end
	end)
	local localPlayer = Players.LocalPlayer
	RunService.Heartbeat:Connect(function(dt: number)
		if next(entries) == nil then
			return
		end
		local camera = Workspace.CurrentCamera
		local cameraPosition = if camera then camera.CFrame.Position else nil
		for player, entry in entries do
			local ok, err = pcall(stepEntry, entry, dt, cameraPosition, player == localPlayer)
			if not ok then
				warn(`[Companion] Suivi : {err}`)
			end
		end
	end)
end

return CompanionController
