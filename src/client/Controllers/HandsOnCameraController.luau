--!strict
-- HandsOnCameraController : ESSAI de la caméra du coup de tampon (nouvelle boucle du début, lot 2 D ; Features.HandsOnStart éteint par défaut), pour que le créateur compare deux versions en Play. Réglage de SESSION posé par le serveur (MET_Debug « HandsOnCamera » "A" | "C" | "Off", attribut Player HandsOnCamera) ; absent ou "Off" : ce contrôleur ne fait rien. Affichage seulement. Propriétaire : lead-luau-developer.
--
-- - A : vue à la première personne ≈ 1,5 s : la caméra vient aux yeux du joueur, tournée vers les clients ; un forfait
--   (carte claire) et un tampon (bloc de bois) en pièces simples : le tampon descend, remonte, le forfait est tendu.
-- - C : la caméra se rapproche par-dessus l'épaule vers la fenêtre du guichet ≈ 1,3 s, puis revient.
-- - Finition du 17/12 : C est le mode PAR DÉFAUT (attribut absent) dès que la boucle est active ; MET_Debug
--   « HandsOnCamera » garde "A" pour l'essayer et "Off" pour couper.
-- - Déclenché par un paiement de tampon (attributs HandsOnPaidSeq / HandsOnPaidKind du serveur). Rien n'est décidé ici.
-- - Skill motion-design : aller en Cubic Out (0,3 s), retour en Sine InOut (0,35 s), jamais Linear ; la manette n'est
--   jamais bloquée (le personnage reste jouable) ; « Réduire les mouvements » (Feedback.VisualOptions) : aucun
--   mouvement de caméra. Jamais pendant une cinématique, la construction ou une autre caméra scriptée (CameraType
--   différent de Custom au départ) ; si un autre script reprend la caméra pendant le geste, on n'y touche plus.
-- - Versions simples et provisoires : aucun modèle nouveau, aucun son en plus (le son de caisse existe déjà).
--
-- API publique : aucune.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Feedback = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Feedback"))

local HandsOnCameraController = {}

local player = Players.LocalPlayer

-- Mêmes noms que Services/HandsOnService.
local ATTR_MODE = "HandsOnCamera"
local ATTR_PAID_SEQ = "HandsOnPaidSeq"
local ATTR_PAID_KIND = "HandsOnPaidKind"
local STAND_TAG = "HandsOnStand"
local TRAY_TAG = "HandsOnTray" -- plateau du comptoir (LookVector = de l'employé vers le client)
local COUNTER_TAG = "HandsOnCounter" -- attribut LineOrigin : centre du comptoir

local IN = TweenInfo.new(0.3, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
local OUT = TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local HOLD_C = 0.8 -- s : plan serré sur le plateau (on voit le tampon frapper, puis la trace d'encre)
-- Plan serré (refait après le Play du studio du 17/12 : la caméra entrait dans la tête). En PLONGÉE au-dessus du
-- plateau, décalée sur le côté (vers le milieu du comptoir), le forfait au centre. Champ resserré pour que le forfait
-- (0,9 stud) tienne plus d'un quart de la largeur : à 2,6 studs et 40° de champ, l'écran 16/9 montre 3,4 studs.
local TRAY_DISTANCE = 2.6 -- studs, de la caméra au forfait
local TRAY_MIN_DISTANCE = 1.2
local TRAY_PITCH = math.rad(55) -- plongée
local TRAY_BACK_SHARE = 0.25 -- part du recul prise vers le joueur (le reste sur le côté) : on voit ses mains entrer
local TRAY_FOV = 40
local PASS_RIGHT = 0.5 -- le forfait est posé à droite du milieu du plateau (Controllers/HandsOnGestureController)
local EYE_HEIGHT = 1.6 -- studs au-dessus de la racine du personnage

local playing = false
local lastSeq = 0

-- Point regardé : milieu du 1er rang des clients de CE joueur (pièce d'ancrage posée par le serveur).
local function standPoint(): Vector3?
	for _, instance in CollectionService:GetTagged(STAND_TAG) do
		local owner = instance.Parent
		if instance:IsA("BasePart") and owner and owner.Name == tostring(player.UserId) then
			return instance.Position
		end
	end
	return nil
end

local function tweenCamera(camera: Camera, info: TweenInfo, goal: CFrame)
	local tween = TweenService:Create(camera, info, { CFrame = goal })
	tween:Play()
	tween.Completed:Wait()
	tween:Destroy()
end

local function prop(name: string, size: Vector3, color: Color3, cframe: CFrame): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.Color = color
	p.CFrame = cframe
	p.Parent = Workspace.CurrentCamera
	return p
end

local function setCharacterHidden(character: Model, hidden: boolean)
	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			item.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

-- A : aux yeux du joueur ; le tampon descend sur le forfait, remonte, le forfait est tendu au client.
local function playFirstPerson(camera: Camera, character: Model, root: BasePart, look: Vector3)
	local eye = root.Position + Vector3.new(0, EYE_HEIGHT, 0)
	local view = CFrame.lookAt(eye, Vector3.new(look.X, eye.Y - 0.6, look.Z))
	tweenCamera(camera, IN, view)
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		return
	end
	setCharacterHidden(character, true)
	local cardAt = view * CFrame.new(0, -0.75, -1.7) * CFrame.Angles(math.rad(-20), 0, 0)
	local card = prop("HandsOnPass", Vector3.new(0.9, 0.04, 0.6), Color3.fromHex("FFF8E7"), cardAt)
	local stamp =
		prop("HandsOnStamp", Vector3.new(0.28, 0.45, 0.28), Color3.fromHex("7A5433"), cardAt * CFrame.new(0.15, 0.7, 0))
	local mark =
		prop("HandsOnMark", Vector3.new(0.24, 0.045, 0.24), Color3.fromHex("C8372D"), cardAt * CFrame.new(0.15, 0, 0))
	mark.Transparency = 1
	-- Anticipation courte, frappe qui accélère, puis le tampon remonte et laisse sa marque.
	local down = TweenService:Create(
		stamp,
		TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.1),
		{ CFrame = cardAt * CFrame.new(0.15, 0.24, 0) }
	)
	down:Play()
	down.Completed:Wait()
	mark.Transparency = 0
	local up = TweenService:Create(
		stamp,
		TweenInfo.new(0.2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
		{ CFrame = cardAt * CFrame.new(0.5, 0.8, 0.2), Transparency = 1 }
	)
	up:Play()
	task.wait(0.25)
	-- Le forfait est tendu vers le client (la marque le suit).
	local give = TweenInfo.new(0.35, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
	local away = cardAt * CFrame.new(0, 0.35, -1.3)
	TweenService:Create(card, give, { CFrame = away, Transparency = 1 }):Play()
	TweenService:Create(mark, give, { CFrame = away * CFrame.new(0.15, 0, 0), Transparency = 1 }):Play()
	task.wait(0.4)
	card:Destroy()
	stamp:Destroy()
	mark:Destroy()
	setCharacterHidden(character, false)
end

-- C : par-dessus l'épaule, vers la fenêtre du guichet, un court arrêt.
local function ownTagged(tag: string): BasePart?
	for _, instance in CollectionService:GetTagged(tag) do
		local owner = instance.Parent
		if instance:IsA("BasePart") and owner and owner.Name == tostring(player.UserId) then
			return instance
		end
	end
	return nil
end

-- Tête, visage, cheveux et accessoires du joueur : invisibles pour LUI seul pendant le plan serré (ils ne peuvent
-- pas couper le cadre). Les mains et les bras restent visibles.
local function setHeadHidden(character: Model, hidden: boolean)
	local value = if hidden then 1 else 0
	for _, child in character:GetChildren() do
		if child:IsA("Accessory") or child.Name == "Head" then
			for _, item in child:GetDescendants() do
				if item:IsA("BasePart") or item:IsA("Decal") then
					item.LocalTransparencyModifier = value
				end
			end
			if child:IsA("BasePart") then
				child.LocalTransparencyModifier = value
			end
		end
	end
end

-- Plan serré sur le plateau du comptoir, en plongée : vrai si le plateau est connu.
local function playTray(camera: Camera, character: Model): boolean
	local tray, counter = ownTagged(TRAY_TAG), ownTagged(COUNTER_TAG)
	if tray == nil then
		return false
	end
	local forward = tray.CFrame.LookVector * Vector3.new(1, 0, 1)
	if forward.Magnitude < 1e-3 then
		return false
	end
	forward = forward.Unit
	local right = forward:Cross(Vector3.yAxis)
	-- Vers le milieu du comptoir (le joueur tamponne près d'un bout).
	local side = -right
	local origin = if counter then counter:GetAttribute("LineOrigin") else nil
	if typeof(origin) == "Vector3" then
		local toCenter = (origin - tray.Position):Dot(right)
		side = if toCenter >= 0 then right else -right
	end
	local pass = tray.Position + right * PASS_RIGHT
	local target = pass + Vector3.new(0, 0.15, 0)
	local flat = (side * (1 - TRAY_BACK_SHARE) - forward * TRAY_BACK_SHARE).Unit
	local toCamera = flat * math.cos(TRAY_PITCH) + Vector3.yAxis * math.sin(TRAY_PITCH)
	-- La caméra n'est dans aucune pièce : rayon du forfait vers elle ; un obstacle (auvent, enseigne) la rapproche.
	local distance = TRAY_DISTANCE
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, camera }
	local hit = Workspace:Raycast(target, toCamera * (TRAY_DISTANCE + 0.5), params)
	if hit then
		distance = math.max(hit.Distance - 0.5, TRAY_MIN_DISTANCE)
	end
	setHeadHidden(character, true)
	local fov = camera.FieldOfView
	local narrow = TweenService:Create(camera, IN, { FieldOfView = TRAY_FOV })
	narrow:Play()
	tweenCamera(camera, IN, CFrame.lookAt(target + toCamera * distance, target, forward))
	task.wait(HOLD_C)
	narrow:Destroy()
	TweenService:Create(camera, OUT, { FieldOfView = fov }):Play()
	return true
end

local function playShoulder(camera: Camera, character: Model, root: BasePart, look: Vector3)
	if playTray(camera, character) then
		return
	end
	local flat = Vector3.new(look.X - root.Position.X, 0, look.Z - root.Position.Z)
	if flat.Magnitude < 0.5 then
		return
	end
	local forward = flat.Unit
	local right = forward:Cross(Vector3.yAxis)
	local from = root.Position - forward * 3.2 + right * 1.7 + Vector3.new(0, 2.3, 0)
	tweenCamera(camera, IN, CFrame.lookAt(from, look + Vector3.new(0, 1.5, 0)))
	task.wait(HOLD_C)
end

local function play(mode: string)
	local camera = Workspace.CurrentCamera
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local look = standPoint()
	if camera == nil or character == nil or root == nil or not root:IsA("BasePart") or look == nil then
		return
	end
	if camera.CameraType ~= Enum.CameraType.Custom or Feedback.VisualOptions().reducedMotion then
		return
	end
	playing = true
	local back = camera.CFrame
	local fov = camera.FieldOfView
	camera.CameraType = Enum.CameraType.Scriptable
	local ok, err = pcall(function()
		if mode == "A" then
			playFirstPerson(camera, character, root, look)
		else
			playShoulder(camera, character, root, look)
		end
		-- Retour, seulement si personne d'autre n'a repris la caméra entre-temps.
		if camera.CameraType == Enum.CameraType.Scriptable then
			tweenCamera(camera, OUT, back)
		end
	end)
	setCharacterHidden(character, false) -- remet aussi la tête et les accessoires du plan serré
	camera.FieldOfView = fov
	for _, child in camera:GetChildren() do
		if child:IsA("BasePart") and string.sub(child.Name, 1, 7) == "HandsOn" then
			child:Destroy() -- geste interrompu : aucune pièce ne reste devant la caméra
		end
	end
	if camera.CameraType == Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Custom
	end
	playing = false
	if not ok then
		warn(`[HandsOnCamera] {err}`)
	end
end

local function onPaid()
	local seq = player:GetAttribute(ATTR_PAID_SEQ)
	if typeof(seq) ~= "number" then
		lastSeq = 0
		return
	end
	local fresh = seq > lastSeq
	lastSeq = seq
	local mode = player:GetAttribute(ATTR_MODE)
	if mode ~= "A" and mode ~= "Off" then
		mode = "C" -- par défaut
	end
	if not fresh or playing or mode == "Off" then
		return
	end
	if player:GetAttribute(ATTR_PAID_KIND) ~= "Stamp" then
		return
	end
	task.spawn(play, mode)
end

function HandsOnCameraController.Init() end

function HandsOnCameraController.Start()
	player:GetAttributeChangedSignal(ATTR_PAID_SEQ):Connect(onPaid)
end

return HandsOnCameraController
