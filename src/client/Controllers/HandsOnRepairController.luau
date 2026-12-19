--!strict
-- HandsOnRepairController : réparation du téléski de la « nouvelle boucle du début » (Features.HandsOnStart, attribut Player HandsOn ; storyboard validé par le créateur le 18/12, DEC-192) : la clé dorée en main, le geste en 3 appuis « clic, clic, CLAC » en gros plan, puis le recul sur le téléski qui repart. Boucle éteinte : ce contrôleur ne fait rien. Propriétaire : lead-luau-developer.
--
-- - Rien n'est décidé ici. L'intention existante (Remote HeritageBolt, sans argument) part au temps fort du 3e appui ; le
--   serveur vérifie distance, attente et unicité (Services/HeritageCinematic). Accepté = l'attribut HeritageBoltPending
--   tombe. Sans réponse en Config.ReplySeconds : caméra rendue, la bulle revient.
-- - Bulle « Serrer » : l'invite du jeu (UI/Refonte -> UI/WorldPrompt : E, Carré, ou la toucher), par
--   HeritageBoltController.SetTighten. Ni flèche, ni barre, ni autre texte.
-- - 1er appui : la caméra vient en gros plan fixe (gant, clé, boulon rouillé : HandsOn/BoltRig) et le boulon fait son
--   1er quart de tour. Appuis en trop ignorés pendant l'animation (RepairLiftRules.Press). Pas d'échec, pas de rythme.
-- - CLAC accepté : le serveur a échangé le décor abîmé contre le réparé (Services/RepairLiftService) ; la caméra recule
--   (2 s), la poulie tourne, les perches avancent (HandsOn/LiftMotion), les lampes s'allument une à une, puis la caméra
--   revient à sa place, dans le dos du joueur. Le mouvement du téléski continue ensuite, près de la caméra seulement.
-- - Sortie à tout moment : Rond / B, Retour arrière, ou Config.IdleSeconds sans appui. UN seul point de sortie (cleanup)
--   rend caméra, champ, contrôles, personnage, entrées et boulon : mort, réapparition, cinématique, menu, boucle éteinte.
-- - « Cinématiques : désactivées », « Réduire les mouvements », ou caméra tenue par un autre : mêmes 3 appuis, sans
--   caméra ni gant ; le joueur reste libre de ses mouvements. Vibrations : UI/Feedback (réglage du joueur).
-- - La clé en main tant que la réparation attend : posée par l'ouverture du nouveau début (CinematicController.
--   HandsOnKeyLanded, raccord sans éclat) ou à la levée de l'écran d'arrivée ; elle revient après une réapparition.
-- - Essai du studio (MET_Debug « RepairView ») : cadre figé (attribut RepairViewHold) et réglages (RepairTune_<clé>).
--
-- API publique : aucune.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("RepairLift"))
local HandsOnOpening = require(Shared:WaitForChild("Config"):WaitForChild("HandsOnOpening"))
local World = require(Shared:WaitForChild("Config"):WaitForChild("World"))
local BuildGeometry = require(Shared:WaitForChild("Utilities"):WaitForChild("BuildGeometry"))
local HeritageLiftRules = require(Shared:WaitForChild("Utilities"):WaitForChild("HeritageLiftRules"))
local NewStartLayout = require(Shared:WaitForChild("Utilities"):WaitForChild("NewStartLayout"))
local RepairLiftRules = require(Shared:WaitForChild("Utilities"):WaitForChild("RepairLiftRules"))
local StartGoals = require(Shared:WaitForChild("Config"):WaitForChild("StartGoals"))
local StartGoalsRules = require(Shared:WaitForChild("Utilities"):WaitForChild("StartGoalsRules"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local TrackModels = require(Shared:WaitForChild("Utilities"):WaitForChild("TrackModels"))
local Net = require(Shared:WaitForChild("Net"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))
local Settings = require(Shared:WaitForChild("Types"):WaitForChild("Settings"))

local Client = script.Parent.Parent
local Feedback = require(Client:WaitForChild("UI"):WaitForChild("Feedback"))
local Notices = require(Client:WaitForChild("UI"):WaitForChild("Notices"))
local Strings = require(Client:WaitForChild("UI"):WaitForChild("Strings"))
local CarnetTheme = require(Client:WaitForChild("UI"):WaitForChild("CarnetTheme"))
local BoltRig = require(Client:WaitForChild("HandsOn"):WaitForChild("BoltRig"))
local MarcelWrench = require(Client:WaitForChild("HandsOn"):WaitForChild("MarcelWrench"))
local LiftMotion = require(Client:WaitForChild("HandsOn"):WaitForChild("LiftMotion"))
local SceneKit = require(Client:WaitForChild("HandsOn"):WaitForChild("SceneKit"))
local CinematicController = require(script.Parent.CinematicController)
local HandsOnCameraController = require(script.Parent.HandsOnCameraController)
local HeritageBoltController = require(script.Parent.HeritageBoltController)
local SettingsController = require(script.Parent.SettingsController)

local HandsOnRepairController = {}

local player = Players.LocalPlayer

local ATTR_ON = "HandsOn" -- même nom que Services/HandsOnService
local ATTR_PENDING = ClientContract.PlayerAttributes.HeritageBoltPending
local OWNER = "HandsOnRepair" -- propriétaire de la caméra (HandsOnCameraController)
local STEP = "HandsOnRepairScene"
local HOLD_STEP = "HandsOnRepairHold"
local OFFER_ID = "HandsOn:Tighten"
local BOLT_TOP = Vector3.new(0, 4.37, -3.55) -- repli du repère BoltTop des poulies de l'Art
local CLOSE_ANCHOR = Vector3.new(1, 4.35, -3.3) -- bulle à gauche de la clé, le bras vient de la droite
local SPARK_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local KEY_AFTER_ARRIVAL = 0.5 -- s après le lever de l'écran d'arrivée : l'éclat et le son de la clé
local FREE_CHECK = 0.2 -- s entre deux contrôles « joueur toujours libre » pendant le geste
local MODEL_WAIT = 1.5 -- s : attente du décor réparé après l'accord du serveur
local MOTION_STEP = 1 / 30

type Phase = "Close" | "Sent" | "Recoil" | "Return"
type Scene = {
	phase: Phase,
	phaseAt: number,
	startedAt: number,
	kit: CFrame,
	bolt: Vector3,
	rig: BoltRig.Rig?,
	gesture: RepairLiftRules.Gesture,
	click: number, -- appui dont l'animation joue
	clickAt: number, -- son départ
	struck: boolean,
	lastPress: number,
	sentAt: number,
	shakeAt: number,
	camera: boolean, -- vrai : gros plan ; faux : 3 appuis sans caméra
	back: CFrame,
	fov: number,
	from: CFrame, -- départ du retour
	fromFov: number,
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
	freeAt: number,
	task: boolean, -- tâche facultative du boulon (téléski déjà réparé), pas la réparation
}

local scene: Scene? = nil -- geste en cours

-- ===== État lu =====

local function isOn(): boolean
	return player:GetAttribute(ATTR_ON) == true
end

local function isPending(): boolean
	return player:GetAttribute(ATTR_PENDING) == true
end

-- Tâche facultative « resserrer un boulon » (Config/StartGoals) : même geste, sur le téléski déjà réparé.
local function isTask(): boolean
	return isOn() and not isPending() and player:GetAttribute(StartGoalsRules.BoltAttribute) == true
end

local function waiting(current: Scene): boolean
	return if current.task then isTask() else isPending()
end

local function cinematicsOff(): boolean
	return SettingsController.IsLoaded() and SettingsController.Get().cinematics == Settings.Enums.Cinematics.Off
end

local function tune(key: string): number
	return RepairLiftRules.Value(key, player:GetAttribute(RepairLiftRules.TuneAttribute(key)))
end

-- ===== Téléski montré et repère du kit =====

local function decor(name: string): Model?
	local station = HeritageBoltController.GetStation()
	local model = if station then station:FindFirstChild(name) else nil
	return if model and model:IsA("Model") then model else nil
end

-- Téléski réparé : le décor, puis le vrai une fois accordé.
local function repairedLift(): Model?
	local shown = decor(RepairLiftRules.RepairedName)
	if shown then
		return shown
	end
	local lift = HeritageBoltController.GetLiftModel()
	return if lift and lift:GetAttribute(ClientContract.LiftAttributes.HeritageRestored) == true then lift else nil
end

local function pulleyOf(model: Model?): Model?
	local kit = if model then model:FindFirstChild(HeritageLiftRules.KitFolder) else nil
	local pulley = if kit then kit:FindFirstChild(HeritageLiftRules.PulleyName) else nil
	return if pulley and pulley:IsA("Model") then pulley else nil
end

-- Repère du kit (pied de la gare aval, -Z vers l'aval) et poulie montrée. Décor absent : calculé sur la ligne fixe.
local function kitFrame(): (CFrame?, Model?)
	local pulley = pulleyOf(decor(RepairLiftRules.RuinName) or repairedLift())
	if pulley then
		return pulley:GetPivot(), pulley
	end
	local _, origin = HeritageBoltController.GetStation()
	local ground = HeritageBoltController.GetLiftSpot()
	local bottom, top = NewStartLayout.LiftLine()
	if origin == nil or ground == nil or bottom == nil or top == nil then
		return nil, nil
	end
	local s = World.StudsPerMeter
	local from, to = BuildGeometry.ToWorldFlat(origin, bottom * s), BuildGeometry.ToWorldFlat(origin, top * s)
	local up = (to - from) * Vector3.new(1, 0, 1)
	return if up.Magnitude > 0.1 then CFrame.lookAt(ground, ground - up) else nil, nil
end

local function boltTop(kit: CFrame, pulley: Model?): Vector3
	local markers = if pulley then pulley:FindFirstChild("Markers") else nil
	local top = if markers then markers:FindFirstChild("BoltTop") else nil
	return if top and top:IsA("Attachment") then top.WorldPosition else kit * BOLT_TOP
end

local function boltPartsOf(pulley: Model?): { BasePart }
	local list: { BasePart } = {}
	if pulley then
		for _, item in pulley:GetDescendants() do
			if item:IsA("BasePart") and string.find(item.Name, "_Bolt_", 1, true) then
				table.insert(list, item)
			end
		end
	end
	return list
end

-- ===== Sons et vibrations =====

local slots: { [string]: Sound } = {}

-- Son de la Config (emplacement rempli) ; faux : emplacement vide, l'appelant garde le petit son de UI/Feedback.
local function playSlot(name: string): boolean
	local slot = Config.Sounds[name]
	if slot == nil or slot.id == "" then
		return false
	end
	if Feedback.IsSuppressed() then
		return true
	end
	local sound = slots[name]
	if sound == nil then
		local made = Instance.new("Sound")
		made.Name = "MET_Repair" .. name
		made.SoundId = slot.id
		made.Volume = slot.volume
		local group = SoundService:FindFirstChild("MET_Effects")
		if group and group:IsA("SoundGroup") then
			made.SoundGroup = group -- volume « effets » du joueur
		end
		made.Parent = SoundService
		slots[name] = made
		sound = made
	end
	(sound :: Sound):Play()
	return true
end

local function amount(count: number): number
	local level = Feedback.VisualOptions().visualEffects
	return if level == "Off" then 0 elseif level == "Reduced" then math.ceil(count / 2) else count
end

-- Temps fort d'un appui.
local function strike(rig: BoltRig.Rig, click: number)
	if click == 1 then
		if not playSlot("Grincement1") then
			Feedback.PlayTone("Tick", 0.7, 0.85)
		end
		Feedback.PlayPulses({ { motor = "Small", intensity = 0.35, ms = 60 } }, 1)
		BoltRig.Rust(rig, amount(10))
	elseif click == 2 then
		if not playSlot("Grincement2") then
			Feedback.PlayTone("Tick", 0.85, 0.7)
		end
		Feedback.PlayPulses({
			{ motor = "Small", intensity = 0.6, ms = 80 },
			{ motor = "Large", intensity = 0.4, ms = 140 },
		}, 1)
		BoltRig.Rust(rig, amount(18))
	else
		if not playSlot("Clac") then
			Feedback.PlayTone("Upgrade", 0.9, 1)
		end
		Feedback.PlayPulses({ { motor = "Large", intensity = 1, ms = 200 } }, 1)
		BoltRig.Rust(rig, amount(8))
		BoltRig.Sparks(rig, amount(40))
	end
end

-- ===== Mouvement du téléski réparé (poulie, perches) =====

local motion: LiftMotion.Motion? = nil
local travel = 0 -- studs parcourus par le câble : gardé quand le vrai téléski remplace le décor
local spinFrom: number? = nil -- instant du démarrage du moteur ; nil : déjà lancé
local engineOff = false -- réparé, mais le moteur attend le début du recul
local motionWait = 0

local function dropMotion()
	if motion then
		if motion.model.Parent ~= nil then
			LiftMotion.Rest(motion)
		end
		motion = nil
	end
end

local function findMotion()
	local wanted = if isOn()
			and not isPending()
			and not Feedback.VisualOptions().reducedMotion
		then repairedLift()
		else nil
	if motion and (motion.model ~= wanted or motion.model.Parent == nil) then
		dropMotion()
	end
	if wanted and motion == nil then
		motion = LiftMotion.New(wanted)
	end
end

local function stepMotion(dt: number)
	local current = motion
	local camera = Workspace.CurrentCamera
	if current == nil or camera == nil or engineOff then
		return
	end
	local share = 1
	local from = spinFrom
	if from then
		share = RepairLiftRules.SpinUp(os.clock() - from)
		if share >= 1 then
			spinFrom = nil
		end
	end
	travel += Config.LineSpeedStuds * share * math.min(dt, 0.1)
	motionWait += dt
	if motionWait < MOTION_STEP then
		return
	end
	motionWait = 0
	if current.model.Parent ~= nil then
		LiftMotion.Place(current, travel, camera.CFrame.Position)
	end
end

-- Le moteur repart et les lampes s'allument une à une.
local function startEngine(model: Model?)
	engineOff = false
	spinFrom = os.clock()
	findMotion()
	if not playSlot("Moteur") then
		Feedback.PlayTone("StationOpen", 0.8, 0.85)
	end
	Feedback.PlayPulses({
		{ motor = "Large", intensity = 0.45, ms = 90, gapMs = 120 },
		{ motor = "Large", intensity = 0.6, ms = 120 },
	}, 1)
	if model == nil then
		return
	end
	local lampSound = Config.Sounds.Lampes.id ~= ""
	if lampSound then
		task.delay(Config.LampFirstDelay, playSlot, "Lampes")
	end
	task.spawn(HeritageBoltController.PlayRepairLamps, model, RepairLiftRules.LampTimes, lampSound)
end

-- ===== Personnage caché quand il est collé à la caméra =====

local hiddenBefore: { [Instance]: number } = {}

local function setHidden(character: Model, value: number)
	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			local before = hiddenBefore[item]
			if before == nil then
				before = item.LocalTransparencyModifier
				hiddenBefore[item] = before
			end
			item.LocalTransparencyModifier = math.max(value, before)
		end
	end
end

local function showCharacter()
	for item, before in hiddenBefore do
		if item:IsA("BasePart") or item:IsA("Decal") then
			item.LocalTransparencyModifier = before
		end
	end
	table.clear(hiddenBefore)
end

-- ===== La clé en main =====

local handKey: Model? = nil
local keyQueued = false
local waitsForGift = false -- boucle allumée en cours de partie (Studio) : la clé attend que Marcel la donne
local keyShown = false -- déjà montrée une fois : elle revient sans éclat après un geste abandonné

-- Petite gerbe à la main, retirée seule.
local function handSparks(at: Vector3)
	local count = amount(14)
	if count == 0 then
		return
	end
	local hold = SceneKit.Part(
		Workspace.CurrentCamera or Workspace,
		"HandsOnRepairSpark",
		Vector3.one * 0.2,
		Color3.new(1, 1, 1),
		CFrame.new(at)
	)
	hold.Transparency = 1
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = SPARK_TEXTURE
	emitter.Color = ColorSequence.new(Color3.fromHex("FFD27A"), Color3.fromHex("FF8A3C"))
	emitter.LightEmission = 1
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	emitter.Lifetime = NumberRange.new(0.25, 0.55)
	emitter.Speed = NumberRange.new(6, 14)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, -30, 0)
	emitter.Rate = 0
	emitter.Parent = hold
	emitter:Emit(count)
	task.delay(1, function()
		hold:Destroy()
	end)
end

-- La clé dans la main tant que la réparation attend (boucle allumée seulement). Pendant le geste, elle est sur le boulon.
local function refreshHandKey()
	-- Créateur, 18/12 : mains vides jusqu'au don. Pendant l'ouverture, seule la copie de l'avatar reçoit la clé.
	local giving = CinematicController.IsPlaying() or waitsForGift
	local wanted = scene == nil and isOn() and isPending() and not giving
	local current = handKey
	if not wanted then
		if current then
			current:Destroy()
			handKey = nil
		end
		if not isPending() then
			keyShown = false
		end
		return
	end
	if current and current.Parent ~= nil then
		return
	end
	-- Clé déjà donnée par l'ouverture du nouveau début : posée tout de suite, sans éclat ni son.
	local handed = CinematicController.HandsOnKeyLanded() or keyShown
	-- Test Studio du 17/12 : l'éclat et le son partaient sous l'écran d'arrivée. On attend qu'il soit levé.
	if not handed and not CinematicController.IsArrivalDone() then
		if not keyQueued then
			keyQueued = true
			task.spawn(function()
				while not CinematicController.IsArrivalDone() do
					task.wait(0.2)
				end
				task.wait(KEY_AFTER_ARRIVAL)
				keyQueued = false
				refreshHandKey()
			end)
		end
		return
	end
	if keyQueued and not handed then
		return
	end
	local character = player.Character
	local hand = if character then character:FindFirstChild("RightHand") else nil
	if hand == nil or not hand:IsA("BasePart") then
		return
	end
	-- Créateur, Play du 18/12 : une SEULE clé partout (même modèle et même taille que l'ouverture et le gros plan).
	local key = MarcelWrench.New(hand.Parent, HandsOnOpening.KeyScale)
	MarcelWrench.WeldTo(key, hand)
	handKey = key.model
	if not handed then
		handSparks(hand.Position)
		Feedback.PlayTone("Tick", 0.6, 1.4)
	end
	keyShown = true
	print(`[HandsOn] la clé est dans la main du joueur{if handed then " (sans éclat)" else ""}`)
end

-- ===== Cadres =====

local function viewFrom(kit: CFrame, name: "Close" | "Back"): (CFrame, number)
	local eye = kit * Vector3.new(tune(name .. "X"), tune(name .. "Y"), tune(name .. "Z"))
	local look = kit * Vector3.new(tune(name .. "LookX"), tune(name .. "LookY"), tune(name .. "LookZ"))
	return CFrame.lookAt(eye, look), tune(name .. "Fov")
end

local function easeOut(p: number): number
	return 1 - (1 - math.clamp(p, 0, 1)) ^ 3
end

local function easeInOut(p: number): number
	return (1 - math.cos(math.pi * math.clamp(p, 0, 1))) / 2
end

-- ===== Geste =====

local input: SceneKit.Input? = nil
local coolUntil = 0
local offered = false -- bulle proposée (écart OfferStuds / OfferLeaveStuds)

local function log(what: string)
	local since = if scene then os.clock() - scene.startedAt else 0
	print(string.format("[HandsOn] réparation +%.2f s : %s", since, what))
end

-- Seul point de sortie : tout ce que le geste a pris est rendu, dans tous les cas.
local function cleanup(why: string)
	local current = scene
	if current == nil then
		return
	end
	log(`fin ({why})`)
	scene = nil
	coolUntil = os.clock() + Config.CooldownSeconds
	engineOff = false
	pcall(function()
		RunService:UnbindFromRenderStep(STEP)
	end)
	if input then
		input.Enable(false)
	end
	if current.rig then
		pcall(BoltRig.Destroy, current.rig)
		current.rig = nil
	end
	showCharacter()
	if current.camera then
		SceneKit.SetControls(true)
		local camera = Workspace.CurrentCamera
		if camera and HandsOnCameraController.Owns(OWNER) then
			camera.FieldOfView = current.fov
		end
		HandsOnCameraController.Release(OWNER)
	end
	refreshHandKey()
end

local function setPhase(current: Scene, phase: Phase)
	current.phase = phase
	current.phaseAt = os.clock()
end

-- La caméra revient dans le dos du joueur, puis tout est rendu.
local function goBack(current: Scene, why: string)
	local camera = Workspace.CurrentCamera
	if not current.camera or camera == nil then
		cleanup(why)
		return
	end
	log(`{why} : la caméra revient`)
	current.from, current.fromFov = camera.CFrame, camera.FieldOfView
	if current.rig then
		BoltRig.Destroy(current.rig)
		current.rig = nil
	end
	setPhase(current, "Return")
end

local function onPress(current: Scene)
	if current.phase ~= "Close" then
		return
	end
	local now = os.clock()
	-- 1er appui en gros plan : le quart de tour part quand la caméra est presque arrivée.
	local delay = if current.camera and current.click == 0 then Config.CameraInSeconds * 0.8 else 0
	local gesture, click = RepairLiftRules.Press(current.gesture, now, delay)
	if click == nil then
		return
	end
	current.gesture = gesture
	current.click = click
	current.clickAt = now + delay
	current.struck = false
	current.lastPress = now
end

-- Accord du serveur : le décor réparé est là (échangé sous la gerbe d'étincelles) et le coup sec a eu le temps de se voir.
local function accepted(current: Scene): boolean
	if waiting(current) then
		return false
	end
	if current.task then
		return os.clock() - current.shakeAt >= Config.HoldAfterClacSeconds
	end
	engineOff = true
	if os.clock() - current.shakeAt < Config.HoldAfterClacSeconds then
		return false
	end
	return repairedLift() ~= nil or os.clock() - current.sentAt > MODEL_WAIT
end

local function beginRecoil(current: Scene)
	if current.task then
		spinFrom = os.clock() -- la poulie, arrêtée pendant le geste, repart en douceur
		Feedback.PlayTone(if Feedback.ToneReady("HandsRegister") then "HandsRegister" else "Serve", 0.5)
		Notices.Toast(
			Strings.Fill(Strings.BoltTask.Done, { amount = Format.Money(StartGoals.BoltBonusCents) }),
			{ key = "BoltTask", priority = Notices.Priority.Progress, kind = "Money", maxWait = 20 }
		)
		goBack(current, "boulon resserré")
		return
	end
	log("accepté par le serveur : la caméra recule, le téléski repart")
	if current.rig then
		BoltRig.Destroy(current.rig)
		current.rig = nil
	end
	startEngine(repairedLift())
	if current.camera then
		setPhase(current, "Recoil")
	else
		cleanup("réparé, sans caméra")
	end
end

-- Raison d'arrêter net (caméra rendue sans trajet), nil sinon.
local function broken(current: Scene): string?
	if player.Character ~= current.character or current.character.Parent == nil or current.humanoid.Health <= 0 then
		return "personnage parti"
	elseif not isOn() then
		return "boucle éteinte"
	elseif CinematicController.IsPlaying() or Feedback.IsSuppressed() then
		return "cinématique"
	elseif current.camera and not HandsOnCameraController.Owns(OWNER) then
		return "caméra reprise"
	end
	return nil
end

local function stepGesture(current: Scene, now: number)
	local rig = current.rig
	if rig then
		local t = now - current.clickAt
		BoltRig.Update(rig, RepairLiftRules.Pose(current.click, math.max(t, 0)), now)
		if current.click > 0 and not current.struck and t >= RepairLiftRules.StrikeAt(current.click) then
			current.struck = true
			strike(rig, current.click)
			log(`appui {current.click} : {if current.click >= Config.Clicks then "CLAC" else "clic"}`)
			if current.click >= Config.Clicks then
				current.shakeAt, current.sentAt = now, now
				setPhase(current, "Sent")
				Net.FireServer(Network.Names.HeritageBolt) -- le serveur décide
			end
		end
	end
	if current.phase == "Sent" then
		if accepted(current) then
			beginRecoil(current)
		elseif waiting(current) and now - current.sentAt > Config.ReplySeconds then
			goBack(current, "refusé ou sans réponse du serveur")
		end
		return
	end
	if not waiting(current) then
		goBack(current, "déjà réparé")
	elseif now - current.lastPress > Config.IdleSeconds then
		goBack(current, "aucun appui")
	elseif now >= current.freeAt then
		current.freeAt = now + FREE_CHECK
		local flat = (current.root.Position - current.bolt) * Vector3.new(1, 0, 1)
		if not HeritageBoltController.IsFree() then
			goBack(current, "joueur occupé")
		elseif not current.camera and flat.Magnitude > Config.OfferLeaveStuds then
			cleanup("joueur parti")
		end
	end
end

local function stepCamera(current: Scene, now: number)
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local close, closeFov = viewFrom(current.kit, "Close")
	local t = now - current.phaseAt
	local cf, fov
	if current.phase == "Return" then
		local p = easeInOut(t / Config.CameraOutSeconds)
		cf, fov = current.from:Lerp(current.back, p), current.fromFov + (current.fov - current.fromFov) * p
	elseif current.phase == "Recoil" then
		local far, farFov = viewFrom(current.kit, "Back")
		local p = easeInOut(t / Config.RecoilSeconds)
		cf, fov = close:Lerp(far, p), closeFov + (farFov - closeFov) * p
	else
		local p = easeOut((now - current.startedAt) / Config.CameraInSeconds)
		cf, fov = current.back:Lerp(close, p), current.fov + (closeFov - current.fov) * p
		if not Feedback.VisualOptions().reduceShake then
			local yaw, pitch = RepairLiftRules.Shake(now - current.shakeAt, Config.ShakePixels, fov)
			cf *= CFrame.Angles(pitch, yaw, 0)
		end
	end
	camera.CFrame = cf
	camera.FieldOfView = fov
	local gap = (cf.Position - current.root.Position).Magnitude
	setHidden(
		current.character,
		if current.phase == "Close" or current.phase == "Sent" then 1 else RepairLiftRules.Fade(gap)
	)
	if current.phase == "Recoil" and t >= Config.RecoilSeconds then
		goBack(current, "téléski reparti")
	elseif current.phase == "Return" and t >= Config.CameraOutSeconds then
		cleanup("caméra rendue")
	end
end

local function step()
	local current = scene
	if current == nil then
		return
	end
	local ok, err = pcall(function()
		local why = broken(current)
		if why then
			cleanup(why)
			return
		end
		local now = os.clock()
		if current.phase == "Close" or current.phase == "Sent" then
			stepGesture(current, now)
		end
		if scene == current and current.camera then
			stepCamera(current, now)
		end
	end)
	if not ok then
		warn(`[HandsOnRepair] geste interrompu : {err}`)
		cleanup("erreur")
	end
end

local function start()
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local camera = Workspace.CurrentCamera
	local kit, pulley = kitFrame()
	if
		character == nil
		or humanoid == nil
		or root == nil
		or not root:IsA("BasePart")
		or camera == nil
		or kit == nil
	then
		return
	end
	local back, fov = camera.CFrame, camera.FieldOfView
	local still = Feedback.VisualOptions().reducedMotion or cinematicsOff()
	local withCamera = not still and HandsOnCameraController.Take(OWNER)
	local now = os.clock()
	local bolt = boltTop(kit, pulley)
	local made: Scene = {
		phase = "Close",
		phaseAt = now,
		startedAt = now,
		kit = kit,
		bolt = bolt,
		rig = nil,
		gesture = RepairLiftRules.NewGesture(),
		click = 0,
		clickAt = now,
		struck = false,
		lastPress = now,
		sentAt = 0,
		shakeAt = -math.huge,
		camera = withCamera,
		back = back,
		fov = fov,
		from = back,
		fromFov = fov,
		character = character,
		humanoid = humanoid,
		root = root,
		freeAt = now + FREE_CHECK,
		task = isTask(),
	}
	scene = made
	if made.task then
		engineOff = true -- la poulie s'arrête le temps du geste (rendue par cleanup)
	end
	local ok, err = pcall(function()
		local scale = HandsOnOpening.KeyScale * (if withCamera then tune("ToolScale") else 1)
		made.rig = BoltRig.New(kit, bolt, boltPartsOf(pulley), scale, if withCamera then character else nil)
		if withCamera then
			SceneKit.SetControls(false)
		end
		if input then
			input.Enable(true)
		end
		RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 2, step)
	end)
	if not ok then
		warn(`[HandsOnRepair] geste non lancé : {err}`)
		cleanup("erreur")
		return
	end
	refreshHandKey()
	log(if withCamera then "gros plan sur le boulon" else "3 appuis sans caméra")
	onPress(made)
end

-- ===== Bulle « Serrer » =====

local function getOffer(): HeritageBoltController.TightenOffer?
	local current = scene
	if current then
		if current.phase ~= "Close" or current.click >= Config.Clicks then
			return nil
		end
		local anchor = if current.camera then current.kit * CLOSE_ANCHOR else current.bolt + Vector3.new(0, 2, 0)
		return {
			id = OFFER_ID,
			verb = if current.task then Config.TaskVerb else Config.Verb,
			ready = true,
			anchor = anchor,
		}
	end
	if
		not (isPending() or isTask())
		or os.clock() < coolUntil
		or player:GetAttribute(RepairLiftRules.HoldAttribute) ~= nil
	then
		offered = false
		return nil
	end
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local kit, pulley = kitFrame()
	if root == nil or not root:IsA("BasePart") or kit == nil or not HeritageBoltController.IsFree() then
		offered = false
		return nil
	end
	local bolt = boltTop(kit, pulley)
	local flat = (root.Position - bolt) * Vector3.new(1, 0, 1)
	offered = RepairLiftRules.Near(flat.Magnitude, offered)
	if not offered then
		return nil
	end
	return {
		id = OFFER_ID,
		verb = if isTask() then Config.TaskVerb else Config.Verb,
		ready = true,
		anchor = bolt + Vector3.new(0, 1.2, 0),
	}
end

local function activate()
	if scene then
		onPress(scene)
	elseif getOffer() ~= nil then
		start()
	end
end

-- ===== Essai du studio : cadre figé (MET_Debug « RepairView ») =====

local holdRig: BoltRig.Rig? = nil
local holdFov: number? = nil

local function endHold()
	RunService:UnbindFromRenderStep(HOLD_STEP)
	if holdRig then
		BoltRig.Destroy(holdRig)
		holdRig = nil
	end
	showCharacter()
	local camera = Workspace.CurrentCamera
	if camera and holdFov and HandsOnCameraController.Owns(OWNER) then
		camera.FieldOfView = holdFov
	end
	holdFov = nil
	HandsOnCameraController.Release(OWNER)
end

local function stepHold()
	local mode = player:GetAttribute(RepairLiftRules.HoldAttribute)
	local camera = Workspace.CurrentCamera
	local character = player.Character
	local kit, pulley = kitFrame()
	if mode == nil or camera == nil or character == nil or kit == nil or not HandsOnCameraController.Owns(OWNER) then
		endHold()
		return
	end
	local close = mode == "Close"
	local scale = HandsOnOpening.KeyScale * tune("ToolScale")
	if holdRig and (not close or holdRig.scale ~= scale) then
		BoltRig.Destroy(holdRig)
		holdRig = nil
	end
	if close and holdRig == nil then
		holdRig = BoltRig.New(kit, boltTop(kit, pulley), {}, scale, player.Character)
	end
	local cf, fov = viewFrom(kit, if close then "Close" else "Back")
	camera.CFrame = cf
	camera.FieldOfView = fov
	local root = character:FindFirstChild("HumanoidRootPart")
	local gap = if root and root:IsA("BasePart") then (root.Position - cf.Position).Magnitude else 100
	setHidden(character, if close then 1 else RepairLiftRules.Fade(gap))
end

local function onHoldChanged()
	if player:GetAttribute(RepairLiftRules.HoldAttribute) == nil or holdFov ~= nil then
		return -- rendu par stepHold, ou déjà figé (le mode est relu à chaque image)
	end
	cleanup("cadre figé par MET_Debug")
	local camera = Workspace.CurrentCamera
	if camera == nil or not HandsOnCameraController.Take(OWNER) then
		warn("[RepairView] caméra déjà prise (cinématique, menu ou autre vue) : cadre non figé")
		return
	end
	holdFov = camera.FieldOfView
	RunService:BindToRenderStep(HOLD_STEP, Enum.RenderPriority.Camera.Value + 2, stepHold)
end

-- ===== Cycle de vie =====

-- Réparé sans le geste (MET_Debug « RepairLift », réponse tardive du serveur) : le téléski repart, sans caméra.
local function onPendingChanged()
	refreshHandKey()
	if isPending() or not isOn() or scene ~= nil then
		return
	end
	task.spawn(function()
		local deadline = os.clock() + MODEL_WAIT
		local model = decor(RepairLiftRules.RepairedName)
		while model == nil and os.clock() < deadline do
			task.wait(0.1)
			model = decor(RepairLiftRules.RepairedName)
		end
		if model and isOn() and not isPending() and scene == nil then
			startEngine(model)
		end
	end)
end

-- Maillages de la poulie et de la cabane neuves chargés pendant l'attente : l'échange du CLAC ne montre aucun trou.
local preloaded = false
local function preload()
	if preloaded or not isOn() or not isPending() then
		return
	end
	preloaded = true
	local list: { Instance } = {}
	for _, spec in { HeritageLiftRules.Assets.Pulley, HeritageLiftRules.Assets.Cabin } do
		local asset = TrackModels.FindAsset(spec.folder, spec.name)
		if asset then
			table.insert(list, asset)
		end
	end
	pcall(function()
		ContentProvider:PreloadAsync(list)
	end)
end

-- ===== Tâche facultative du boulon : un message, et une étiquette au-dessus du boulon =====

local taskMarker: BillboardGui? = nil
local taskSpot: Attachment? = nil
local taskTold = false

local function refreshTaskMarker()
	local wanted = isTask() and scene == nil and not offered and not CinematicController.IsPlaying()
	local kit, pulley = nil, nil
	if wanted then
		kit, pulley = kitFrame()
	end
	if kit == nil then
		if taskMarker then
			taskMarker:Destroy()
			taskMarker = nil
		end
		if taskSpot then
			taskSpot:Destroy()
			taskSpot = nil
		end
		return
	end
	if not taskTold then
		taskTold = true
		Notices.Toast(Strings.BoltTask.Notice, { key = "BoltTask", priority = Notices.Priority.Progress, maxWait = 60 })
	end
	if taskMarker and taskMarker.Parent ~= nil then
		return
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "MET_BoltTask"
	local spot = taskSpot
	if spot == nil then
		spot = Instance.new("Attachment")
		spot.Name = "MET_BoltTaskSpot"
		spot.Parent = Workspace.Terrain
		taskSpot = spot
	end
	(spot :: Attachment).WorldPosition = boltTop(kit, pulley) + Vector3.new(0, 2.6, 0)
	gui.Adornee = spot
	gui.Size = UDim2.fromOffset(250, 34)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 260
	gui.ResetOnSpawn = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = CarnetTheme.Colors.Paper
	label.TextColor3 = CarnetTheme.Colors.Ink
	label.FontFace = CarnetTheme.Fonts.BodyBold
	label.TextSize = 18
	label.Text = Strings.Fill(Strings.BoltTask.Marker, { amount = Format.Money(StartGoals.BoltBonusCents) })
	label.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = label
	gui.Parent = playerGui
	taskMarker = gui
end

function HandsOnRepairController.Init() end

function HandsOnRepairController.Start()
	input = SceneKit.NewInput("HandsOnRepair", 2900, {
		Tighten = { "ButtonX", "E" },
		Exit = { "ButtonB", "Backspace" },
	}, function(action: string)
		local current = scene
		if current == nil then
			return
		elseif action == "Tighten" then
			onPress(current)
		elseif current.phase == "Close" and current.click < Config.Clicks then
			goBack(current, "sortie demandée")
		end
	end)
	HeritageBoltController.SetTighten({ getOffer = getOffer, activate = activate })
	player:GetAttributeChangedSignal(ATTR_ON):Connect(function()
		waitsForGift = isOn() and CinematicController.IsArrivalDone()
		refreshHandKey()
		task.spawn(preload)
	end)
	player:GetAttributeChangedSignal(ATTR_PENDING):Connect(function()
		onPendingChanged()
		task.spawn(preload)
	end)
	player:GetAttributeChangedSignal(RepairLiftRules.HoldAttribute):Connect(onHoldChanged)
	-- Fin de l'ouverture du nouveau début : la vraie clé remplace celle de la copie dans la même image.
	CinematicController.Ended:Connect(function(info: CinematicController.Info)
		if info.id == "HandsOnOpening" then
			waitsForGift = false
		end
		refreshHandKey()
	end)
	CinematicController.Started:Connect(function()
		refreshHandKey()
	end)
	player.CharacterRemoving:Connect(function()
		cleanup("personnage parti")
	end)
	player.CharacterAdded:Connect(function(character: Model)
		handKey = nil
		character:WaitForChild("RightHand", 10)
		refreshHandKey()
	end)
	RunService.Heartbeat:Connect(stepMotion)
	task.spawn(function()
		while true do
			local ok, err = pcall(findMotion)
			if not ok then
				warn(`[HandsOnRepair] mouvement du téléski : {err}`)
				motion = nil
			end
			task.wait(1)
		end
	end)
	task.spawn(function()
		while true do
			local ok, err = pcall(refreshTaskMarker)
			if not ok then
				warn(`[HandsOnRepair] boulon à resserrer : {err}`)
			end
			task.wait(0.5)
		end
	end)
	task.defer(refreshHandKey)
	task.spawn(preload)
end

return HandsOnRepairController
