--!strict
-- HeritageBoltController : réparation JOUÉE du téléski de Steve côté client (U1, DEC-110 technique 1) : grand bouton près de la gare aval, maintien (R2, F, souris, tactile) avec crans, vibration qui monte et caméra qui s'approche, intention HeritageBolt, puis lanternes qui s'allument une à une avant la cinématique « L'héritage ». Propriétaire : lead-luau-developer.
--
-- Règles (Utilities/HeritageBoltRules, tests/unit/HeritageBolt.spec) :
-- - Réparation en attente = attribut Player HeritageBoltPending (posé par le SERVEUR : plaque TBar6 payée, dernier
--   boulon pas serré). Le client ne décide rien : il propose le bouton et envoie l'intention SANS argument.
-- - DEC-145 (nouveau début) : en attente après le café, AVANT que le téléski existe : le bouton est proposé à la gare
--   aval de la ligne FIXE (NewStartLayout.LiftBottomStuds) ; la réparation lance « L'héritage », puis le téléski est
--   accordé. Sans téléski, aucune lanterne à allumer (le moteur toussote seulement).
-- - Proposé seulement au joueur LIBRE (à pied, hors menu, fenêtre, construction, plateau, cinématique, dameuse,
--   motoneige ; même lecture que Controllers/EquipController) : grand bouton à moins de Tuning.ButtonDistance studs de
--   la gare aval du téléski de Steve, repère discret au-dessus d'elle plus loin. Contexte d'entrée « Repair » (Sink,
--   R2 / F) actif SEULEMENT pendant que le grand bouton est à l'écran : R2 ne change pas d'objet (EquipNext).
--   QA M1 (EquipRules.CanSwitch, 16 studs/s) : le grand bouton n'est proposé qu'à l'arrêt ou au pas (même garde que la
--   barre d'objets) ; un skieur qui passe en pleine glisse garde R2 pour la barre, qui lui répond son « non » doux.
-- - Maintien : HeritageBoltRules.Step à chaque image tant que le bouton est là (une seule connexion Heartbeat, coupée
--   dès qu'il disparaît) ; « clac » (son Tick, hauteur qui monte) et petite vibration à chaque cran, vibration continue
--   qui monte (Rumble), coup sec et son d'amélioration à la fin ; lâcher fait redescendre l'anneau.
-- - Caméra : le champ de vision se resserre de Tuning.CameraFovDrop degrés au plus pendant le maintien (« la caméra
--   s'approche du boulon ») ; rien avec « Réduire les mouvements ». Rendu à la valeur d'avant dès que le bouton part.
-- - Après l'envoi : bouton « Serré ! » puis caché ; si le serveur ne répond pas en Tuning.ResendSeconds, il revient.
-- - ProgressEvent « HeritageRepaired » (count) : le moteur toussote (son), puis chaque lanterne du téléski restauré
--   (Station/Lift_<id>/HeritageKit/HeritageLamp_<n>) s'allume à son instant (LampTimes) : lumière LOCALE ajoutée, note
--   de piano qui monte (LampPitch), petite vibration, étincelles (réglage « Effets visuels »). Les lumières locales
--   s'éteignent en douceur une fois la cinématique lancée (ou au plus tard 20 s après).
-- - Sons et vibrations : UI/Feedback (réglages du joueur ; vibration à la manette seulement ; aucun son en cinématique).
--
-- API :
--   HeritageBoltController.IsFree(): boolean   -- joueur libre dehors (aussi pour Controllers/SpotlightController)
--   HeritageBoltController.SetKeyGate(gate) / RepairFromKey()  -- 15/12 : la clé de Steve d'abord, puis réparation
--   HeritageBoltController.GetBoltSpot(): Vector3?  -- 2026-12-10 : pied de la gare aval tant que la réparation attend
--     (nil sinon) ; pour le guidage au sol (UI/PadGuide, par les dépendances de Refonte : `bolt`).
-- - Nouvelle boucle du début (attribut Player HandsOn, 2026-12-18) : ni grand bouton, ni repère, ni maintien. Le geste en
--   3 appuis (Controllers/HandsOnRepairController) s'enregistre ici (SetTighten) et l'invite du jeu le lit par Refonte
--   (GetTightenOffer / ActivateTighten) ; il allume aussi les lampes lui-même (PlayRepairLamps).
-- Studio : MET_Debug « HeritageBolt » / « HeritageBoltReset ».

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local BuildGeometry = require(Utilities:WaitForChild("BuildGeometry"))
local EquipRules = require(Utilities:WaitForChild("EquipRules"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local HeritageBoltRules = require(Utilities:WaitForChild("HeritageBoltRules"))
local HeritageLiftRules = require(Utilities:WaitForChild("HeritageLiftRules"))
local MovementRules = require(Utilities:WaitForChild("MovementRules"))
local NewStartLayout = require(Utilities:WaitForChild("NewStartLayout"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local World = require(Config:WaitForChild("World"))

local UI = script.Parent.Parent:WaitForChild("UI")
local Components = require(UI:WaitForChild("Components"))
local Feedback = require(UI:WaitForChild("Feedback"))
local Refonte = require(UI:WaitForChild("Refonte"))
local RepairButton = require(UI:WaitForChild("RepairButton"))

local BuildController = require(script.Parent:WaitForChild("BuildController"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local GroomerController = require(script.Parent:WaitForChild("GroomerController"))
local GuidedBuildController = require(script.Parent:WaitForChild("GuidedBuildController"))
local InputController = require(script.Parent:WaitForChild("InputController"))
local MenuController = require(script.Parent:WaitForChild("MenuController"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))
local SkiController = require(script.Parent:WaitForChild("SkiController"))

local ATTR = ClientContract.PlayerAttributes
local VATTR = ClientContract.ValleyAttributes
local LATTR = ClientContract.LiftAttributes
local T = HeritageBoltRules.Tuning
local POLL = 0.2
local GLOW_NAME = "MET_BoltGlow"
local GLOW_COLOR = Color3.fromHex("FFB65C") -- lanterne chaude (= TrackModels.HERITAGE_WARM)
local GLOW_MAX_SECONDS = 20
local LAMP_OFF = Color3.fromHex("2B2D30") -- tête d'une lampe pas encore allumée
local SPARK_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"

local player = Players.LocalPlayer

local HeritageBoltController = {}

local hold: HeritageBoltRules.Hold = HeritageBoltRules.NewHold()
local offer: HeritageBoltRules.Offer? = nil
local inputHeld = false
local pointerHeld = false
-- Paramètres > Aides : « appui simple au lieu de maintenir » (réglage `assist.simplePress`, SettingsRules du 2e Lead) :
-- un appui lance la réparation jusqu'au bout, comme un maintien (mêmes crans, vibration et sons).
local simplePress = false
local latched = false
local sentAt: number? = nil
local heartbeat: RBXScriptConnection? = nil
local lastRumble = 0
local fovBase: number? = nil
local fovSet: number? = nil
local lampsRunning = false
local ATTR_HANDS_ON = "HandsOn" -- même nom que Services/HandsOnService

export type TightenOffer = { id: string, verb: string, ready: boolean, anchor: Vector3 }
export type Tighten = { getOffer: () -> TightenOffer?, activate: () -> () }
local tighten: Tighten? = nil -- geste de la nouvelle boucle du début (Controllers/HandsOnRepairController)

local function handsOn(): boolean
	return player:GetAttribute(ATTR_HANDS_ON) == true
end

-- ===== Monde : sa station, le téléski de Steve, sa gare aval =====

local function valleyModel(): Instance?
	local index = player:GetAttribute(ATTR.ValleyIndex)
	if typeof(index) ~= "number" then
		return nil
	end
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	return if container then container:FindFirstChild(World.ValleyPrefix .. index) else nil
end

-- Téléski de Steve : le plus petit LiftId de genre "TBar" de SA station (HeritageLiftRules.HeritageLiftId).
local function heritageLift(): (Model?, CFrame?)
	local valley = valleyModel()
	local station = if valley then valley:FindFirstChild(World.StationName) else nil
	local origin = if valley then valley:GetAttribute(VATTR.OriginCFrame) else nil
	if station == nil or typeof(origin) ~= "CFrame" then
		return nil, nil
	end
	local best: Model? = nil
	local bestId = math.huge
	for _, child in station:GetChildren() do
		if child:IsA("Model") then
			local id = child:GetAttribute(LATTR.LiftId)
			local kind = child:GetAttribute(LATTR.LiftKind)
			if typeof(id) == "number" and (kind == nil or kind == "TBar") and id < bestId then
				best, bestId = child, id
			end
		end
	end
	return best, origin
end

-- Point du plan local posé au sol (rayon vers le bas, repli : hauteur de l'origine).
local function groundOf(origin: CFrame, flatPoint: Vector2): (Vector2?, Vector3?)
	local world = BuildGeometry.ToWorldFlat(origin, flatPoint)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local character = player.Character
	params.FilterDescendantsInstances = if character then { character } else {}
	local hit = Workspace:Raycast(world + Vector3.new(0, 600, 0), Vector3.new(0, -1200, 0), params)
	return flatPoint, if hit then hit.Position else world
end

-- Gare aval (plan local) et sa position monde au sol.
local function bottomOf(model: Model, origin: CFrame): (Vector2?, Vector3?)
	local x, z = model:GetAttribute(LATTR.BottomX), model:GetAttribute(LATTR.BottomZ)
	if typeof(x) ~= "number" or typeof(z) ~= "number" then
		return nil, nil
	end
	return groundOf(origin, Vector2.new(x, z))
end

-- Gare aval où serrer le boulon : DEC-145, nouveau début : ligne FIXE (le téléski n'existe pas encore, comme le
-- contrôle du serveur) ; sinon celle du téléski de Steve.
local function boltBottom(): (Vector2?, Vector3?)
	local fixed = NewStartLayout.LiftBottomStuds(World.StudsPerMeter)
	if fixed then
		local valley = valleyModel()
		local origin = if valley then valley:GetAttribute(VATTR.OriginCFrame) else nil
		if typeof(origin) ~= "CFrame" then
			return nil, nil
		end
		return groundOf(origin, fixed)
	end
	local model, origin = heritageLift()
	if model and origin then
		return bottomOf(model, origin)
	end
	return nil, nil
end

-- ===== Joueur libre (même lecture que Controllers/EquipController) =====

local function readFree(): boolean
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if humanoid == nil then
		return false
	end
	local riding = player:GetAttribute(ATTR.SnowmobileState)
	if typeof(riding) == "string" and riding ~= "" then
		return false
	end
	if MenuController.IsOpen() or Refonte.IsWindowOpen() then
		return false
	end
	return MovementRules.ClientContext({
		alive = humanoid.Health > 0,
		cinematic = CinematicController.IsPlaying(),
		groomer = GroomerController.IsDriving(),
		seated = humanoid.Sit,
		building = BuildController.IsBuilding(),
		tray = GuidedBuildController.IsOpen(),
		paused = BuildController.IsPaused(),
	}) == "OnFoot"
end

-- ===== Caméra =====

local function restoreFov()
	local camera = Workspace.CurrentCamera
	if camera and fovBase and fovSet and math.abs(camera.FieldOfView - fovSet) < 0.05 then
		camera.FieldOfView = fovBase
	end
	fovBase, fovSet = nil, nil
end

local function applyFov(progress: number)
	if Components.reducedMotion() then
		return
	end
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	if fovBase == nil then
		if progress <= 0 then
			return
		end
		fovBase = camera.FieldOfView
	end
	local base = fovBase :: number
	-- Si un autre système a changé le champ de vision entre-temps, on le reprend comme base.
	if fovSet and math.abs(camera.FieldOfView - fovSet) > 0.05 then
		base = camera.FieldOfView
		fovBase = base
	end
	local eased = 1 - (1 - progress) * (1 - progress)
	local value = base - T.CameraFovDrop * eased
	camera.FieldOfView = value
	fovSet = value
	if progress <= 0 then
		restoreFov()
	end
end

-- ===== Maintien =====

local function setInputHeld(on: boolean)
	inputHeld = on
	if on and simplePress then
		latched = true
	end
end

local function resetHold()
	latched = false
	hold = HeritageBoltRules.NewHold()
	RepairButton.SetProgress(0, 0)
	restoreFov()
end

local function finish()
	Feedback.PlayPulses({ { motor = "Large", intensity = 1, ms = 180 } }, 1)
	Feedback.PlayTone("Upgrade", 0.9, 1)
	RepairButton.SetMode("Done")
	sentAt = os.clock()
	Net.FireServer(Network.Names.HeritageBolt)
	task.delay(0.6, function()
		if sentAt ~= nil then
			RepairButton.SetMode("Hidden")
		end
	end)
end

local function onFrame(dt: number)
	if sentAt ~= nil then
		return
	end
	local held = inputHeld or pointerHeld or latched
	local nextHold, crossed = HeritageBoltRules.Step(hold, held, dt)
	hold = nextHold
	RepairButton.SetProgress(hold.progress, hold.notch)
	applyFov(hold.progress)
	if crossed and not hold.done then
		Feedback.PlayTone("Tick", 0.7, HeritageBoltRules.NotchPitch(crossed))
		Feedback.PlayPulses({ { motor = "Small", intensity = 0.5, ms = 45 } }, 1)
		RepairButton.Pop()
	end
	local now = os.clock()
	if held and hold.progress > 0 and now - lastRumble >= T.RumbleEvery then
		lastRumble = now
		Feedback.PlayPulses({
			{
				motor = "Large",
				intensity = HeritageBoltRules.Rumble(hold.progress),
				ms = math.floor(T.RumbleEvery * 1000),
			},
		}, 1)
	end
	if hold.done then
		finish()
	end
end

local function setHeartbeat(on: boolean)
	if on and heartbeat == nil then
		heartbeat = RunService.Heartbeat:Connect(onFrame)
	elseif not on and heartbeat then
		heartbeat:Disconnect()
		heartbeat = nil
	end
end

-- ===== Offre (5 Hz) =====

local function applyOffer(nextOffer: HeritageBoltRules.Offer?, markerAt: Vector3?)
	if nextOffer ~= offer then
		offer = nextOffer
		local button = nextOffer == "Button"
		InputController.SetContext("Repair", button)
		if not button then
			inputHeld = false
			latched = false
			InputController.ResetStates({ "RepairHold" })
		end
		setHeartbeat(button)
		if button then
			RepairButton.SetDevice(InputController.GetDevice())
			RepairButton.SetMode("Button")
		elseif sentAt == nil then
			RepairButton.SetMode("Hidden")
			resetHold()
		end
	end
	RepairButton.SetMarker(if nextOffer == "Marker" then markerAt else nil)
end

-- Dernier pied de gare aval mesuré pendant l'attente de la réparation (GetBoltSpot) ; nil hors attente.
local boltSpot: Vector3? = nil
-- Test du 15/12 (Mathis, « EXACTEMENT ») : tant que la clé de Steve reste à trouver, pas de grand bouton (son rayon de
-- 45 studs passait devant l'invite « Inspecter » de la clé) ; inspecter la clé lance la réparation (RepairFromKey).
-- Renvoie la position de la clé tant qu'elle reste à trouver (ou qu'on l'inspecte), nil sinon.
local keyGate: (() -> Vector3?)? = nil

local function keyWaiting(): Vector3?
	local gate = keyGate
	if gate == nil then
		return nil
	end
	local ok, spot = pcall(gate)
	return if ok and typeof(spot) == "Vector3" then spot else nil
end

local function poll()
	local pending = player:GetAttribute(ATTR.HeritageBoltPending) == true
	if not pending then
		boltSpot = nil
	elseif boltSpot == nil then
		local _, ground = boltBottom()
		boltSpot = ground
	end
	if sentAt ~= nil then
		if not pending then
			sentAt = nil -- le serveur a réparé : plus rien à proposer
			resetHold()
		elseif os.clock() - (sentAt :: number) > T.ResendSeconds then
			sentAt = nil -- intention perdue ou refusée : le bouton revient, anneau vide
			resetHold()
			offer = nil
		else
			applyOffer(nil, nil)
			return
		end
	end
	if not pending then
		applyOffer(nil, nil)
		return
	end
	if handsOn() then
		-- Boucle du début : le geste en 3 appuis remplace le maintien ; seul le pied de la gare sert (pas au sol).
		local _, ground = boltBottom()
		boltSpot = ground or boltSpot
		applyOffer(nil, nil)
		return
	end
	-- Garde de la glisse (QA M1) : pas de grand bouton (donc pas de R2 capté) en pleine descente.
	local free = readFree() and EquipRules.CanSwitch(SkiController.GetMode(), SkiController.GetSpeed())
	local distance: number? = nil
	local markerAt: Vector3? = nil
	if free then
		local valley = valleyModel()
		local origin = if valley then valley:GetAttribute(VATTR.OriginCFrame) else nil
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if typeof(origin) == "CFrame" and root and root:IsA("BasePart") then
			local flatPoint, ground = boltBottom()
			if flatPoint and ground then
				distance = (BuildGeometry.ToLocal(origin, root.Position) - flatPoint).Magnitude
				markerAt = ground
				boltSpot = ground
			end
		end
	end
	local nextOffer = HeritageBoltRules.Offer(pending, free, distance)
	if nextOffer == "Button" and keyWaiting() ~= nil then
		nextOffer = "Marker"
	end
	applyOffer(nextOffer, markerAt)
end

-- ===== Lanternes (après la réparation acceptée) =====

local function lampsOf(model: Model): { Model }
	local kit = model:FindFirstChild(HeritageLiftRules.KitFolder)
	local list: { { index: number, model: Model } } = {}
	if kit then
		local prefix = HeritageLiftRules.LampPrefix
		for _, child in kit:GetChildren() do
			if child:IsA("Model") and string.sub(child.Name, 1, #prefix) == prefix then
				local index = tonumber(string.sub(child.Name, #prefix + 1))
				if index then
					table.insert(list, { index = index, model = child })
				end
			end
		end
	end
	table.sort(list, function(a, b)
		return a.index < b.index
	end)
	local out: { Model } = {}
	for _, entry in list do
		table.insert(out, entry.model)
	end
	return out
end

-- Pièce qui porte la lumière de la lanterne (celle de sa PointLight, sinon la tête Neon, sinon la 1re pièce).
local function lampHead(lamp: Model): BasePart?
	for _, descendant in lamp:GetDescendants() do
		if descendant:IsA("PointLight") and descendant.Parent and descendant.Parent:IsA("BasePart") then
			return descendant.Parent :: BasePart
		end
	end
	for _, descendant in lamp:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.Material == Enum.Material.Neon then
			return descendant
		end
	end
	return lamp:FindFirstChildWhichIsA("BasePart", true)
end

local function lightLamp(lamp: Model, index: number, glows: { PointLight }, silent: boolean?)
	local head = lampHead(lamp)
	if head == nil then
		return
	end
	local glow = Instance.new("PointLight")
	glow.Name = GLOW_NAME
	glow.Color = GLOW_COLOR
	glow.Range = 16
	glow.Brightness = 0
	glow.Shadows = false
	glow.Parent = head
	table.insert(glows, glow)
	TweenService
		:Create(glow, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 2.2 })
		:Play()
	if not silent then
		Feedback.PlayTone("PadAppear", 0.7, HeritageBoltRules.LampPitch(index))
	end
	Feedback.PlayPulses({ { motor = "Small", intensity = 0.35, ms = 40 } }, 1)
	local level = Feedback.VisualOptions().visualEffects
	if level ~= "Off" then
		local attachment = Instance.new("Attachment")
		attachment.Name = GLOW_NAME
		local sparks = Instance.new("ParticleEmitter")
		sparks.Texture = SPARK_TEXTURE
		sparks.Color = ColorSequence.new(GLOW_COLOR)
		sparks.LightEmission = 0.8
		sparks.Rate = 0
		sparks.Lifetime = NumberRange.new(0.4, 0.8)
		sparks.Speed = NumberRange.new(2, 5)
		sparks.SpreadAngle = Vector2.new(180, 180)
		sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
		sparks.Acceleration = Vector3.new(0, -6, 0)
		sparks.Parent = attachment
		attachment.Parent = head
		sparks:Emit(if level == "Reduced" then 6 else 14)
		task.delay(1.2, function()
			attachment:Destroy()
		end)
	end
end

local function fadeGlows(glows: { PointLight })
	for _, glow in glows do
		if glow.Parent then
			local tween = TweenService:Create(
				glow,
				TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Brightness = 0 }
			)
			tween.Completed:Connect(function()
				glow:Destroy()
			end)
			tween:Play()
		end
	end
end

-- Annonce du serveur : moteur qui toussote, puis les lanternes une à une, aux instants de HeritageBoltRules.LampTimes.
local function playLamps(count: number)
	if lampsRunning then
		return
	end
	lampsRunning = true
	Feedback.PlayTone("StationOpen", 0.8, 0.85)
	Feedback.PlayPulses({
		{ motor = "Large", intensity = 0.45, ms = 90, gapMs = 120 },
		{ motor = "Large", intensity = 0.6, ms = 120 },
	}, 1)
	local started = os.clock()
	-- Le modèle restauré arrive par réplication : on l'attend un peu (3 s au plus).
	local lamps: { Model } = {}
	while os.clock() - started < 3 do
		local model = heritageLift()
		if model and model:GetAttribute(LATTR.HeritageRestored) == true then
			lamps = lampsOf(model)
			if #lamps > 0 then
				break
			end
		end
		task.wait(0.1)
	end
	local times = HeritageBoltRules.LampTimes(math.min(count, #lamps))
	local glows: { PointLight } = {}
	for index, at in times do
		local wait = at - (os.clock() - started)
		if wait > 0 then
			task.wait(wait)
		end
		local lamp = lamps[index]
		if lamp and lamp.Parent then
			pcall(lightLamp, lamp, index, glows)
		end
	end
	-- Lumières locales gardées pendant le début de la cinématique, puis éteintes en douceur.
	local deadline = os.clock() + GLOW_MAX_SECONDS
	while os.clock() < deadline and not CinematicController.IsPlaying() do
		task.wait(0.25)
	end
	task.wait(if CinematicController.IsPlaying() then 4 else 0)
	fadeGlows(glows)
	lampsRunning = false
end

-- ===== API =====

-- Joueur libre dehors (à pied, hors menu, fenêtre, construction, plateau, cinématique, dameuse, assis, motoneige) :
-- même lecture que la barre d'objets ; aussi lue par Controllers/SpotlightController.
function HeritageBoltController.IsFree(): boolean
	local ok, value = pcall(readFree)
	return ok and value == true
end

-- Pied de la gare aval du téléski de Steve tant que la réparation attend le dernier boulon (nil sinon).
function HeritageBoltController.GetBoltSpot(): Vector3?
	if player:GetAttribute(ATTR.HeritageBoltPending) ~= true then
		return nil
	end
	-- 15/12 : tant que la clé de Steve attend, le guidage au sol mène à la clé (l'inspecter lance la réparation).
	return keyWaiting() or boltSpot
end

-- Pied de la gare aval du téléski, que la réparation attende ou non (geste de la nouvelle boucle du début).
function HeritageBoltController.GetLiftSpot(): Vector3?
	local ok, _, ground = pcall(boltBottom)
	return if ok then ground else nil
end

-- Station du joueur (dossier) et repère de sa vallée, nil tant qu'elle n'est pas là.
function HeritageBoltController.GetStation(): (Instance?, CFrame?)
	local valley = valleyModel()
	local station = if valley then valley:FindFirstChild(World.StationName) else nil
	local origin = if valley then valley:GetAttribute(VATTR.OriginCFrame) else nil
	return station, if typeof(origin) == "CFrame" then origin else nil
end

-- Vrai téléski de Steve, s'il existe.
function HeritageBoltController.GetLiftModel(): Model?
	local model = heritageLift()
	return model
end

-- Geste de la nouvelle boucle du début : enregistré par Controllers/HandsOnRepairController, lu par UI/Refonte.
function HeritageBoltController.SetTighten(gesture: Tighten?)
	tighten = gesture
end

function HeritageBoltController.GetTightenOffer(): TightenOffer?
	local gesture = tighten
	return if gesture and handsOn() then gesture.getOffer() else nil
end

function HeritageBoltController.ActivateTighten()
	local gesture = tighten
	if gesture and handsOn() then
		gesture.activate()
	end
end

-- Lampes du téléski réparé (décor ou vrai) : éteintes tout de suite chez ce joueur, puis allumées une à une aux instants
-- `times` (s). `silent` : pas de note par lampe (un son de la Config joue à la place).
function HeritageBoltController.PlayRepairLamps(model: Model, timesOf: (count: number) -> { number }, silent: boolean)
	if lampsRunning then
		return
	end
	lampsRunning = true
	local lamps = lampsOf(model)
	local dark: { { part: BasePart, color: Color3 }? } = {}
	for index, lamp in lamps do
		local head = lampHead(lamp)
		if head and head.Material == Enum.Material.Neon then
			dark[index] = { part = head, color = head.Color }
			head.Material = Enum.Material.SmoothPlastic
			head.Color = LAMP_OFF
		end
	end
	local started = os.clock()
	local glows: { PointLight } = {}
	for index, at in timesOf(#lamps) do
		local rest = at - (os.clock() - started)
		if rest > 0 then
			task.wait(rest)
		end
		local lamp = lamps[index]
		local before = dark[index]
		if before and before.part.Parent then
			before.part.Material = Enum.Material.Neon
			before.part.Color = before.color
		end
		if lamp and lamp.Parent then
			pcall(lightLamp, lamp, index, glows, silent)
		end
	end
	lampsRunning = false
	task.delay(GLOW_MAX_SECONDS, fadeGlows, glows)
end

-- Position de la clé de Steve tant qu'elle reste à trouver ou qu'on l'inspecte (Controllers/StartKitController), nil
-- sinon : le grand bouton attend la clé, et le guidage au sol mène à elle.
function HeritageBoltController.SetKeyGate(gate: (() -> Vector3?)?)
	keyGate = gate
end

-- Clé de Steve inspectée pendant que la réparation attend : la réparation part tout de suite (une seule action), même
-- intention que le maintien du grand bouton. Le serveur vérifie l'attente ; sans réponse, le grand bouton revient.
function HeritageBoltController.RepairFromKey()
	if player:GetAttribute(ATTR.HeritageBoltPending) ~= true or sentAt ~= nil then
		return
	end
	Feedback.PlayPulses({ { motor = "Large", intensity = 1, ms = 180 } }, 1)
	Feedback.PlayTone("Upgrade", 0.9, 1)
	sentAt = os.clock()
	Net.FireServer(Network.Names.HeritageBolt)
end

-- ===== Cycle de vie =====

function HeritageBoltController.Init() end

function HeritageBoltController.Start()
	RepairButton.Init({
		getUiScalePreference = MenuController.GetUiScale,
		uiScaleChanged = MenuController.UiScaleChanged,
	})
	RepairButton.HoldChanged:Connect(function(down: boolean)
		pointerHeld = down
		if down and simplePress then
			latched = true
		end
	end)
	-- Lecture défensive : la section `assist` peut manquer (réglages d'avant), faux par défaut.
	local function readAssist(settings: any)
		local assist = if typeof(settings) == "table" then settings.assist else nil
		simplePress = typeof(assist) == "table" and assist.simplePress == true
		RepairButton.SetSimplePress(simplePress)
	end
	readAssist(SettingsController.Get())
	SettingsController.Changed:Connect(readAssist)
	local action = InputController.GetAction("RepairHold")
	if action then
		action.Pressed:Connect(function()
			setInputHeld(true)
		end)
		action.Released:Connect(function()
			setInputHeld(false)
		end)
	else
		warn("[HeritageBolt] Action RepairHold absente (Config/InputActions)")
	end
	InputController.DeviceChanged:Connect(function(device)
		RepairButton.SetDevice(device)
	end)
	local ok, err = pcall(Net.OnClientEvent, Network.Names.ProgressEvent, function(payload: unknown)
		if typeof(payload) ~= "table" or (payload :: any).kind ~= "HeritageRepaired" then
			return
		end
		local count = (payload :: any).count
		sentAt = nil
		resetHold()
		applyOffer(nil, nil)
		local lamps = if typeof(count) == "number" and count == count then count else 0
		if not handsOn() then -- boucle du début : lampes jouées par le geste (PlayRepairLamps)
			task.spawn(playLamps, lamps)
		end
	end)
	if not ok then
		warn(`[HeritageBolt] ProgressEvent non suivi : {err}`)
	end
	task.spawn(function()
		while true do
			local okPoll, errPoll = pcall(poll)
			if not okPoll then
				warn(`[HeritageBolt] {errPoll}`)
			end
			task.wait(POLL)
		end
	end)
end

return HeritageBoltController
