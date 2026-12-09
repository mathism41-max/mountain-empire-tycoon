--!strict
-- SpawnCameraController : à l'apparition, sort la caméra d'un mur (écran noir au démarrage, Play du 2026-12-09) en la replaçant derrière l'avatar dans une direction dégagée ; affichage seulement. Propriétaire : lead-luau-developer.
--
-- Pourquoi côté client aussi : la caméra Custom prend son angle quand le personnage apparaît, souvent AVANT que le
-- serveur le pose sur son point d'apparition (ValleyService.placeCharacter, différé). Le regard choisi par le serveur
-- (SpawnView) ne suffit donc pas toujours : pendant WATCH_SECONDS après l'apparition, toutes les CHECK_SECONDS, si la
-- caméra est dans une pièce qui collisionne ou si une telle pièce la sépare de la tête (les Colliders transparents de
-- la cabane ne font pas réagir le Poppercam), elle est replacée derrière l'avatar selon le premier regard dégagé
-- (SpawnView.Choose, même test que le serveur). Seulement en caméra Custom suivant l'avatar (jamais pendant une
-- cinématique ni en construction). N'envoie rien au serveur. Attribut LOCAL du joueur « SpawnCameraFixes » (nombre de
-- corrections, lisible dans l'Explorer du client en Play) et une ligne « [Spawn] » dans la sortie.
--
-- PlaceBehind (2026-12-09, arrivée sans caméra volante : CinematicController) : juste avant le fondu d'ouverture, pose
-- la caméra de jeu derrière l'avatar, dans le sens de son regard s'il est dégagé, sinon selon le premier regard dégagé
-- (même test). Caméra Custom seulement ; renvoie false si rien n'a été posé.
--
-- API (client) :
--   SpawnCameraController.PlaceBehind(): boolean

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SpawnView = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("SpawnView"))

local SpawnCameraController = {}

local WATCH_SECONDS = 4
local CHECK_SECONDS = 0.1
local BIND_NAME = "MET_SpawnCamera"
local FIX_ATTRIBUTE = "SpawnCameraFixes"

local player = Players.LocalPlayer
local fixes = 0
local watchCount = 0 -- nom de liaison unique par apparition

local function paramsFor(character: Model): (RaycastParams, OverlapParams)
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { character }
	rayParams.RespectCanCollide = true
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { character }
	overlap.RespectCanCollide = true
	return rayParams, overlap
end

local function blocked(head: Vector3, camera: Vector3, rayParams: RaycastParams, overlap: OverlapParams): BasePart?
	local hit = Workspace:Raycast(head, camera - head, rayParams)
	if hit and hit.Instance:IsA("BasePart") then
		return hit.Instance
	end
	local parts = Workspace:GetPartBoundsInRadius(camera, 0.5, overlap)
	return parts[1]
end

local function watch(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 5)
	local humanoid = character:WaitForChild("Humanoid", 5)
	if root == nil or not root:IsA("BasePart") or humanoid == nil or not humanoid:IsA("Humanoid") then
		return
	end
	local rootPart = root :: BasePart
	local rayParams, overlap = paramsFor(character)
	local stopAt = os.clock() + WATCH_SECONDS
	local nextCheck = 0
	watchCount += 1
	local bind = `{BIND_NAME}_{watchCount}`
	RunService:BindToRenderStep(bind, Enum.RenderPriority.Camera.Value + 1, function()
		local now = os.clock()
		if now >= stopAt or character.Parent == nil then
			RunService:UnbindFromRenderStep(bind)
			return
		end
		if now < nextCheck then
			return
		end
		nextCheck = now + CHECK_SECONDS
		local camera = Workspace.CurrentCamera
		if camera == nil or camera.CameraType ~= Enum.CameraType.Custom or camera.CameraSubject ~= humanoid then
			return
		end
		local head = rootPart.Position + Vector3.new(0, SpawnView.HeadUp, 0)
		local culprit = blocked(head, camera.CFrame.Position, rayParams, overlap)
		if culprit == nil then
			return
		end
		local look = SpawnView.Choose(rootPart.Position, rootPart.CFrame.LookVector, function(h: Vector3, c: Vector3)
			return blocked(h, c, rayParams, overlap) == nil
		end)
		if look == nil then
			return
		end
		local _, point = SpawnView.CameraPoint(rootPart.Position, look)
		camera.CFrame = CFrame.lookAt(point, head)
		fixes += 1
		player:SetAttribute(FIX_ATTRIBUTE, fixes)
		print(`[Spawn] Caméra sortie de {culprit:GetFullName()} : replacée derrière l'avatar`)
	end)
end

function SpawnCameraController.PlaceBehind(): boolean
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local camera = Workspace.CurrentCamera
	if character == nil or root == nil or not root:IsA("BasePart") or humanoid == nil or camera == nil then
		return false
	end
	if camera.CameraType ~= Enum.CameraType.Custom then
		return false
	end
	local rootPart = root :: BasePart
	local rayParams, overlap = paramsFor(character)
	local look = SpawnView.Choose(rootPart.Position, rootPart.CFrame.LookVector, function(h: Vector3, c: Vector3)
		return blocked(h, c, rayParams, overlap) == nil
	end) or SpawnView.FlatLook(rootPart.CFrame.LookVector)
	local head, point = SpawnView.CameraPoint(rootPart.Position, look)
	camera.CFrame = CFrame.lookAt(point, head)
	return true
end

function SpawnCameraController.Init() end

function SpawnCameraController.Start()
	player.CharacterAdded:Connect(function(character: Model)
		task.spawn(watch, character)
	end)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end

return SpawnCameraController
