--!strict
-- HandsOnRepairController : plan rapproché de la réparation du téléski (« nouvelle boucle du début », Features.HandsOnStart éteint par défaut ; demande du créateur du 17/12 : « pas juste une interaction, un petit plan joli sur le joueur qui serre le boulon »). Version soignée avec les moyens existants, provisoire. Propriétaire : lead-luau-developer.
--
-- - Rien n'est décidé ici. Le serveur (Services/HeritageCinematic) a déjà réparé et sauvegardé quand il annonce
--   « HeritageRepaired » (ProgressEvent existant) ; boucle à la main allumée (attribut Player HandsOn), il ne lance pas
--   « L'héritage » : ce plan d'environ 4 s la remplace à ce moment-là. Boucle éteinte : ce contrôleur ne fait rien.
-- - Le plan (skill motion-design) : la caméra vient de trois quarts devant le personnage (Cubic Out, 0,4 s) puis
--   s'approche lentement (Sine InOut) ; le personnage joue l'animation existante « Player_TightenBolt » (4 s,
--   Config/HeritageCinematic.Animations), une clé plate en pièces simples dans la main droite ; trois « clac »
--   (+1,0 s, +1,8 s, +2,6 s : son qui monte, petite vibration, quelques étincelles), puis le dernier tour (+3,3 s :
--   gerbe d'étincelles, son d'amélioration, vibration forte) ; puis la caméra cadre le téléski (Cubic Out, 0,5 s) et
--   les lanternes, retenues jusque-là (HeritageBoltController.SetLampsGate / ReleaseLamps), s'allument une à une
--   (3 s) ; retour de la caméra (Sine InOut, 0,35 s) vers +6,8 s.
-- - PASSABLE d'un appui (Croix, Carré, Rond, E, Entrée, Retour arrière). La manette n'est coupée que pendant le plan.
-- - « Cinématiques : désactivées » ou « Réduire les mouvements » : aucun mouvement de caméra, effet immédiat (le son,
--   la vibration et une gerbe d'étincelles seulement). Jamais pendant une autre caméra scriptée.
-- - Journal : « [HandsOn] réparation +t s : … » à chaque temps fort (captures du studio).
-- - La clé en main dès le départ (décision du créateur : elle saute dans la main à la fin de la cinématique
--   d'ouverture ; version simple) : tant que la réparation attend (attribut Player HeritageBoltPending), la clé en
--   pièces simples est dans la main droite, avec un petit éclat et un son à l'apparition. Elle revient après une
--   réapparition du personnage ; le plan de la réparation prend la sienne.
-- - Ouverture du nouveau début « Marcel sur son banc » (2026-12-17, client/Cinematic/HandsOnOpeningScene) : si la clé
--   y a sauté dans la main de la copie de l'avatar (CinematicController.HandsOnKeyLanded), la vraie clé est posée dès la
--   fin de la cinématique (signal Ended), au même endroit de la main, sans attendre l'arrivée ni rejouer l'éclat et le
--   son (déjà joués par la scène) : raccord sans saut. Passée avant le saut : comportement habituel.
--
-- API publique : aucune.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HandsOnOpening = require(Shared:WaitForChild("Config"):WaitForChild("HandsOnOpening"))
local HeritageConfig = require(Shared:WaitForChild("Config"):WaitForChild("HeritageCinematic"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))
local Settings = require(Shared:WaitForChild("Types"):WaitForChild("Settings"))

local Client = script.Parent.Parent
local Feedback = require(Client:WaitForChild("UI"):WaitForChild("Feedback"))
local GoldenKey = require(Client:WaitForChild("HandsOn"):WaitForChild("GoldenKey"))
local SceneKit = require(Client:WaitForChild("HandsOn"):WaitForChild("SceneKit"))
local CinematicController = require(script.Parent.CinematicController)
local HeritageBoltController = require(script.Parent.HeritageBoltController)
local SettingsController = require(script.Parent.SettingsController)

local HandsOnRepairController = {}

local player = Players.LocalPlayer

local ATTR_ON = "HandsOn" -- même nom que Services/HandsOnService
local SPARK_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local CAM_IN = TweenInfo.new(0.4, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
local CAM_PUSH = TweenInfo.new(2.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local CAM_OUT = TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local CLACKS = { 1.0, 1.8, 2.6 } -- s depuis le début
local LAST_TURN = 3.3
local CAM_LIFT = TweenInfo.new(0.5, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
local LIFT_HOLD = 3 -- s sur le téléski : les lanternes s'allument une à une
local KEY_AFTER_ARRIVAL = 0.5 -- s après le lever de l'écran d'arrivée : l'éclat et le son de la clé

local ATTR_PENDING = "HeritageBoltPending" -- Types/ClientContract.PlayerAttributes.HeritageBoltPending

local playing = false
local handKey: Model? = nil
local keyQueued = false
local skip = false
local input: SceneKit.Input? = nil

local function reduced(): boolean
	return Feedback.VisualOptions().reducedMotion
end

local function cinematicsOff(): boolean
	return SettingsController.IsLoaded() and SettingsController.Get().cinematics == Settings.Enums.Cinematics.Off
end

-- Étincelles à la main (ou au point donné) : une petite gerbe, retirée seule.
local function sparks(at: Vector3, count: number)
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

local function hold(untilAt: number)
	while not skip and os.clock() < untilAt do
		task.wait()
	end
end

-- Clé plate en pièces simples, soudée à la main droite ; rend le modèle (à détruire) et le point de la mâchoire.
local function wrench(hand: BasePart): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = "HandsOnWrench"
	local steel = Color3.fromHex("AEB4BA")
	local grip = hand.CFrame * CFrame.new(0, -0.3, -0.9) * CFrame.Angles(math.rad(90), 0, 0)
	local handle = SceneKit.Part(model, "Handle", Vector3.new(0.22, 1.9, 0.12), steel, grip)
	local head = SceneKit.Part(model, "Head", Vector3.new(0.55, 0.45, 0.14), steel, grip * CFrame.new(0, 1.1, 0))
	for _, piece in { handle, head } do
		piece.Anchored = false
		piece.Massless = true
		piece.Material = Enum.Material.Metal
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hand
		weld.Part1 = piece
		weld.Parent = piece
	end
	model.Parent = hand.Parent
	return model, head
end

-- La clé dans la main tant que la réparation attend (boucle allumée seulement).
local function refreshHandKey()
	local wanted = not playing and player:GetAttribute(ATTR_ON) == true and player:GetAttribute(ATTR_PENDING) == true
	local current = handKey
	if not wanted then
		if current then
			current:Destroy()
			handKey = nil
		end
		return
	end
	if current and current.Parent ~= nil then
		return
	end
	-- Clé déjà donnée par l'ouverture du nouveau début : posée tout de suite, sans éclat ni son.
	local handed = CinematicController.HandsOnKeyLanded()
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
	if handed then
		-- Raccord exact avec l'ouverture : la même clé dorée (HandsOn/GoldenKey), à la même prise.
		local key = GoldenKey.New(hand.Parent, HandsOnOpening.KeyScale)
		GoldenKey.WeldTo(key, hand)
		handKey = key.model
	else
		handKey = (wrench(hand))
	end
	if not handed then
		sparks(hand.Position, 14)
		Feedback.PlayTone("Tick", 0.6, 1.4)
	end
	print(`[HandsOn] la clé est dans la main du joueur{if handed then " (raccord de l'ouverture)" else ""}`)
end

local function play()
	if handKey then
		handKey:Destroy()
		handKey = nil
	end
	local camera = Workspace.CurrentCamera
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if camera == nil or character == nil or root == nil or not root:IsA("BasePart") or humanoid == nil then
		task.delay(0.1, HeritageBoltController.ReleaseLamps)
		return
	end
	local startedAt = os.clock()
	local function mark(what: string)
		print(string.format("[HandsOn] réparation +%.1f s : %s", os.clock() - startedAt, what))
	end
	local handPart = character:FindFirstChild("RightHand")
	local hand: BasePart = if handPart and handPart:IsA("BasePart") then handPart else root
	local still = reduced() or cinematicsOff() or camera.CameraType ~= Enum.CameraType.Custom
	if still then
		-- Effet immédiat, sans caméra : le son, la vibration, une gerbe.
		mark("effet immédiat (cinématiques désactivées, mouvements réduits ou caméra déjà prise)")
		Feedback.PlayTone("Upgrade", 0.9, 1)
		Feedback.PlayPulses({ { motor = "Large", intensity = 1, ms = 180 } }, 1)
		sparks(hand.Position, 24)
		task.delay(0.1, HeritageBoltController.ReleaseLamps) -- après l'annonce reçue par HeritageBoltController
		return
	end
	playing = true
	skip = false
	local back = camera.CFrame
	camera.CameraType = Enum.CameraType.Scriptable
	SceneKit.SetControls(false)
	if input then
		input.Enable(true)
	end
	local tool: Model? = nil
	local track: AnimationTrack? = nil
	local push: Tween? = nil
	local ok, err = pcall(function()
		-- Le geste existant (4 s), sur le personnage du joueur ; sans lui, le plan reste (clé, étincelles, sons).
		local animator = humanoid:FindFirstChildOfClass("Animator")
		local clip = HeritageConfig.Animations.Player_TightenBolt
		if animator and clip and clip.id ~= "" then
			local animation = Instance.new("Animation")
			animation.AnimationId = clip.id
			local loaded, result = pcall(function()
				return animator:LoadAnimation(animation)
			end)
			if loaded and result then
				track = result
				result.Priority = Enum.AnimationPriority.Action
				result.Looped = false
				result:Play(0.15)
			else
				warn(`[HandsOnRepair] animation de serrage non chargée : {result}`)
			end
		end
		local made, jaw = wrench(hand)
		tool = made
		-- Trois quarts devant, à hauteur de poitrine, puis une lente approche.
		local focus = root.Position + Vector3.new(0, 0.6, 0)
		local from = (root.CFrame * CFrame.new(2.6, 1.3, -5)).Position
		local near = (root.CFrame * CFrame.new(1.7, 1.0, -3.5)).Position
		mark("début, la caméra vient devant le personnage (clé en main)")
		SceneKit.TweenCamera(CAM_IN, CFrame.lookAt(from, focus))
		if camera.CameraType == Enum.CameraType.Scriptable then
			local glide = TweenService:Create(camera, CAM_PUSH, { CFrame = CFrame.lookAt(near, focus) })
			push = glide
			glide:Play()
		end
		for index, at in CLACKS do
			hold(startedAt + at)
			if skip then
				break
			end
			mark(`clac {index} (étincelles)`)
			Feedback.PlayTone("Tick", 0.8, 1 + index * 0.12)
			Feedback.PlayPulses({ { motor = "Small", intensity = 0.6, ms = 60 } }, 1)
			sparks(jaw.Position, 8)
		end
		hold(startedAt + LAST_TURN)
		mark(if skip then "passée d'un appui" else "dernier tour : gerbe d'étincelles, téléski réparé")
		Feedback.PlayTone("Upgrade", 0.9, 1)
		Feedback.PlayPulses({ { motor = "Large", intensity = 1, ms = 180 } }, 1)
		sparks(jaw.Position, 36)
		-- Le téléski : la caméra le cadre (du côté du joueur, en hauteur) et les lanternes s'allument une à une.
		-- Constat en jeu du 17/12 : la caméra restait sur le visage. Le plan large ne dépend plus du pied du téléski
		-- (inconnu : visé devant le personnage, tourné vers le boulon) ni du mode de la caméra (repris ici : le plan est
		-- à nous tant que `playing`). La caméra recule derrière le joueur, en hauteur : lui de dos, le téléski devant.
		local spot = HeritageBoltController.GetLiftSpot()
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		local ahead = if look.Magnitude > 0.1 then look.Unit else Vector3.zAxis
		local aim = (spot or (root.Position + ahead * 8)) + Vector3.new(0, 8, 0)
		local away = (root.Position - aim) * Vector3.new(1, 0, 1)
		local dir = if away.Magnitude > 4 then away.Unit else -ahead
		local eye = root.Position + dir * 24 + Vector3.new(0, 11, 0)
		mark(
			`dernier tour, cible de la caméra : {aim} vue depuis {eye} (pied du téléski : {spot or "inconnu"} ; caméra`
				.. ` {camera.CameraType.Name} ; passée : {skip})`
		)
		if not skip then
			if push then
				push:Cancel()
			end
			camera.CameraType = Enum.CameraType.Scriptable
			mark("la caméra cadre le téléski, les lanternes s'allument")
			SceneKit.TweenCamera(CAM_LIFT, CFrame.lookAt(eye, aim))
			mark(`caméra arrivée : {camera.CFrame.Position} (attendu {eye})`)
		end
		HeritageBoltController.ReleaseLamps()
		hold(os.clock() + LIFT_HOLD)
		mark(if skip then "fin (passée d'un appui)" else "fin, la caméra revient")
	end)
	HeritageBoltController.ReleaseLamps() -- sans effet si elles sont déjà parties
	if push then
		push:Cancel()
		push:Destroy()
	end
	if track then
		track:Stop(0.2)
	end
	if tool then
		tool:Destroy()
	end
	if camera.CameraType == Enum.CameraType.Scriptable then
		SceneKit.TweenCamera(CAM_OUT, back)
		camera.CameraType = Enum.CameraType.Custom
	end
	if input then
		input.Enable(false)
	end
	SceneKit.SetControls(true)
	playing = false
	if not ok then
		warn(`[HandsOnRepair] plan de la réparation en erreur : {err}`)
	end
end

function HandsOnRepairController.Init() end

function HandsOnRepairController.Start()
	input = SceneKit.NewInput("HandsOnRepair", 2900, {
		Skip = { "ButtonA", "ButtonX", "ButtonB", "E", "Return", "Backspace" },
	}, function()
		if playing then
			skip = true
		end
	end)
	local ok, err = pcall(Net.OnClientEvent, Network.Names.ProgressEvent, function(payload: unknown)
		if typeof(payload) ~= "table" or (payload :: any).kind ~= "HeritageRepaired" then
			return
		end
		if player:GetAttribute(ATTR_ON) ~= true or playing then
			return
		end
		task.spawn(play)
	end)
	if not ok then
		warn(`[HandsOnRepair] ProgressEvent non suivi : {err}`)
	end
	HeritageBoltController.SetLampsGate(function(): boolean
		return player:GetAttribute(ATTR_ON) == true
	end)
	player:GetAttributeChangedSignal(ATTR_ON):Connect(refreshHandKey)
	player:GetAttributeChangedSignal(ATTR_PENDING):Connect(refreshHandKey)
	-- Fin de l'ouverture du nouveau début : la vraie clé remplace celle de la copie dans la même image.
	CinematicController.Ended:Connect(function(info: CinematicController.Info)
		if info.id == "HandsOnOpening" then
			refreshHandKey()
		end
	end)
	player.CharacterAdded:Connect(function(character: Model)
		handKey = nil
		character:WaitForChild("RightHand", 10)
		refreshHandKey()
	end)
	task.defer(refreshHandKey)
end

return HandsOnRepairController
