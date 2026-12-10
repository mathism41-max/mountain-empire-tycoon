--!strict
-- CounterFacingController : quand le joueur monte sur le tapis de service de son guichet (Spots.CounterMat), son personnage et la caméra se tournent doucement vers le comptoir et la file des clients ; la main est rendue dès qu'il bouge ou tourne la caméra. Affichage seulement. Propriétaire : lead-luau-developer.
--
-- Play du Studio Director (2026-12-10) : sur le tapis, le personnage et la caméra tournaient le dos au comptoir et aux
-- clients servis. Règles pures : Utilities/CounterFacingRules (tests : tests/unit/U0Guichet.spec).
-- Règles :
-- - Lecture du tapis 5 fois par seconde (UI/RefonteView.Counters : comptoirs DU joueur, tapis MatX / MatZ), comme
--   l'invite « Encaisser » (UI/CounterPrompt). Rien n'est envoyé au serveur ; l'encaissement reste CounterServe.
-- - À l'ENTRÉE sur le tapis seulement (une fois par passage) : rotation douce (≈ 0,45 s) du personnage (cap de la
--   racine, position inchangée) et de la caméra (autour du point suivi, hauteur et distance gardées) vers le comptoir.
-- - Main rendue tout de suite : le joueur bouge (Humanoid.MoveDirection), tourne la caméra (stick, souris), quitte le
--   tapis, s'assoit, ou une cinématique / le mode construction commence. Ensuite rien n'est plus forcé tant qu'il reste
--   sur le tapis (il peut regarder où il veut).
-- - Cible : repère « TicketSlot » du guichet de l'Art (Attachment sous la Part « Markers » de MET_Building_Counter_L1,
--   où les clients paient) s'il existe et n'est pas sous les pieds, sinon le pivot du modèle (remis par le serveur à
--   la hauteur du bureau ; PrimaryPart nil sur le modèle de l'Art : jamais lu).
-- - Caméra Custom qui suit l'avatar seulement ; « réduire les mouvements » : orientation posée d'un coup (pas de
--   balayage de caméra).
--
-- API publique : aucune.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CounterFacingRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("CounterFacingRules"))

local RefonteView = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("RefonteView"))

local BuildController = require(script.Parent:WaitForChild("BuildController"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))

local CounterFacingController = {}

local TICK = 0.2
local BIND_NAME = "MET_CounterFacing"

local player = Players.LocalPlayer
local onMat = false
local turning = false
local bodyDone = false
local cameraDone = false
local targetYaw = 0
local lastCameraYaw: number? = nil

local function reducedMotion(): boolean
	local ok, reduced = pcall(CinematicController.IsReducedMotion)
	return ok and reduced == true
end

local function blocked(): boolean
	local okCine, playing = pcall(CinematicController.IsPlaying)
	local okBuild, building = pcall(BuildController.IsBuilding)
	return (okCine and playing == true) or (okBuild and building == true)
end

local function parts(): (BasePart?, Humanoid?)
	local character = player.Character
	if character == nil then
		return nil, nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if root == nil or not root:IsA("BasePart") or humanoid == nil then
		return nil, nil
	end
	return root, humanoid
end

local function stopTurning()
	if turning then
		turning = false
		lastCameraYaw = nil
		RunService:UnbindFromRenderStep(BIND_NAME)
	end
end

-- Une image : personnage puis caméra, chacun d'un pas vers le cap visé.
local function step(dt: number)
	local root, humanoid = parts()
	if root == nil or humanoid == nil or not onMat or blocked() then
		stopTurning()
		return
	end
	if humanoid.MoveDirection.Magnitude > CounterFacingRules.MOVE_THRESHOLD or humanoid.Sit then
		stopTurning() -- le joueur bouge : main rendue
		return
	end
	local reduced = reducedMotion()
	if not bodyDone then
		local current = CounterFacingRules.Yaw(root.CFrame.LookVector)
		if current == nil then
			bodyDone = true
		else
			local yaw, done = CounterFacingRules.Step(current, targetYaw, dt, reduced)
			root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
			bodyDone = done
		end
	end
	local camera = Workspace.CurrentCamera
	if
		not cameraDone
		and camera ~= nil
		and camera.CameraType == Enum.CameraType.Custom
		and camera.CameraSubject == humanoid
	then
		local current = CounterFacingRules.Yaw(camera.CFrame.LookVector)
		local expected = lastCameraYaw
		if current == nil or (expected ~= nil and CounterFacingRules.TookOver(expected, current)) then
			cameraDone = true -- le joueur a tourné la caméra : on la lui laisse
		else
			local yaw, done = CounterFacingRules.Step(current, targetYaw, dt, reduced)
			local pivot = camera.Focus.Position
			local turn = CFrame.new(pivot)
				* CFrame.Angles(0, CounterFacingRules.Wrap(yaw - current), 0)
				* CFrame.new(-pivot)
			camera.CFrame = turn * camera.CFrame
			lastCameraYaw = yaw
			cameraDone = done
		end
	else
		cameraDone = true
	end
	if bodyDone and cameraDone then
		stopTurning()
	end
end

-- Point visé sur le guichet : repère TicketSlot de l'Art, sinon le pivot du modèle (RefonteView : GetPivot).
local function aimOf(model: Instance, pivot: Vector3, mat: Vector3): Vector3
	for _, item in model:GetDescendants() do
		if item:IsA("Attachment") and item.Name == "TicketSlot" then
			local host = item.Parent
			if host and host.Name == "Markers" then
				local point = item.WorldPosition
				local toSlot = Vector3.new(point.X - mat.X, 0, point.Z - mat.Z)
				local toPivot = Vector3.new(pivot.X - mat.X, 0, pivot.Z - mat.Z)
				-- Repère sous les pieds, ou d'un autre côté que le bureau : le pivot reste la cible.
				if toSlot.Magnitude >= 1 and (toPivot.Magnitude < 1e-3 or toSlot.Unit:Dot(toPivot.Unit) > 0.5) then
					return point
				end
				break
			end
		end
	end
	return pivot
end

local function startTurning(yaw: number)
	stopTurning()
	targetYaw = yaw
	bodyDone = false
	cameraDone = false
	lastCameraYaw = nil
	turning = true
	-- Après la caméra du jeu (PlayerModule) : notre pas s'applique à la caméra de cette image.
	RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Camera.Value + 2, step)
end

local function tick()
	local root = parts()
	if root == nil then
		onMat = false
		stopTurning()
		return
	end
	local position = root.Position
	local found: { mat: Vector3, counter: Vector3, model: Instance }? = nil
	for _, counter in RefonteView.Counters() do
		local mat = counter.mat
		if mat and CounterFacingRules.OnMat(position, mat, onMat) then
			found = { mat = mat, counter = counter.position, model = counter.model }
			break
		end
	end
	local wasOnMat = onMat
	onMat = found ~= nil
	if not onMat then
		stopTurning()
		return
	end
	if not wasOnMat and found and not blocked() then
		local yaw = CounterFacingRules.TargetYaw(found.mat, aimOf(found.model, found.counter, found.mat))
		if yaw then
			startTurning(yaw)
		end
	end
end

function CounterFacingController.Init() end

function CounterFacingController.Start()
	task.spawn(function()
		while true do
			task.wait(TICK)
			local ok, err = pcall(tick)
			if not ok then
				warn(`[CounterFacing] {err}`)
			end
		end
	end)
	player.CharacterAdded:Connect(function()
		onMat = false
		stopTurning()
	end)
end

return CounterFacingController
