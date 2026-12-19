--!strict
-- HandsOnCameraController : caméra du geste « servir » (nouvelle boucle du début ; Features.HandsOnStart éteint par défaut) et PROPRIÉTAIRE UNIQUE de la caméra pour les contrôleurs de la boucle. Affichage seulement. Propriétaire : lead-luau-developer.
--
-- - PAR DÉFAUT, le tampon se regarde depuis le comptoir (décision du créateur du 17/12, « en vue première personne »,
--   d'après sa vidéo de référence) : vue FIXE calculée d'après le COMPTOIR (Utilities/HandsOnCameraRules.View), pas
--   d'après le personnage, qui est caché pour le joueur pendant la vue. Pas de main à l'écran : ce sont les objets
--   du comptoir qui bougent (Controllers/HandsOnGestureController). La vue ne part qu'une fois le joueur EN PLACE
--   (jamais pendant son déplacement), vecteur « haut » toujours vertical ; entrée et sortie par un fondu au noir
--   très court, caméra posée d'un coup (aucun trajet à travers la cabane), retour à la caméra d'avant. La remise des skis reste en vue normale, caméra libre.
-- - Un lot de tampons (18/12 : 1 appui = 1 forfait, Services/HandsOnService) se joue dans UNE seule vue : ouverte au 1er
--   coup, elle reste posée jusqu'au dernier (attributs HandsOnLotStep / HandsOnLotLeft), sans jamais bloquer ni retarder
--   un appui : le clic part au serveur tout de suite, la frappe s'ajoute au plan (HandsOnCameraRules.Hit). Lot fini
--   autrement (abandonné, Léa) : le serveur remet HandsOnLotLeft à 0, la vue se ferme. Joueur qui s'éloigne du plateau
--   en plein lot : la vue est rendue tout de suite.
-- - UN SEUL point de sortie (endView) rend tout : type et sujet de la caméra, champ, personnage visible. Il est
--   appelé à la fin, et tout de suite si : joueur mort ou sans personnage, boucle éteinte, caméra reprise par un
--   autre, écran du PC ou menu qui s'ouvre (dans la même image), délai de sécurité (Config StampView.MaxSeconds).
-- - UN SEUL propriétaire de caméra à la fois : Take(nom) passe la caméra en Scriptable seulement si elle est libre
--   (HandsOnCameraRules.CanTake) ; Release(nom) la rend seulement si l'appelant la tient encore et qu'aucune
--   cinématique ne l'a reprise. Controllers/HandsOnPcController passe par là : la vue du tampon et l'écran du PC ne
--   peuvent plus écrire la caméra en même temps, ni rendre une caméra qu'un autre tient.
-- - Le guichet est une cabane (vitre teintée, montant au milieu) : l'œil est dedans, à l'aplomb du joueur, et la
--   vitre et les montants sont cachés pour lui le temps de la vue (Config StampView.HideParts), rendus par endView.
-- - Réglage à l'œil par le studio : MET_Debug « HandsOnView » fige la vue (attribut HandsOnViewHold) et remplace
--   chaque réglage de la Config (attributs HandsOnTune_<réglage>, HandsOnCameraRules.Value).
-- - Essais seulement, éteints par défaut (MET_Debug « HandsOnCamera », attribut Player HandsOnCamera) : "Fov"
--   (caméra libre, champ resserré un instant), "Off" (rien), et les anciens plans "Plongee", "C", "A".
-- - « Réduire les mouvements » : aucune vue, aucun mouvement de caméra. La manette n'est jamais bloquée.
--
-- API publique :
--   HandsOnCameraController.Take(owner: string): boolean
--   HandsOnCameraController.Release(owner: string)
--   HandsOnCameraController.Owns(owner: string): boolean
--   HandsOnCameraController.SetSettle(at: number)      -- le joueur sera en place à cette heure (os.clock)
--   HandsOnCameraController.StampPlan(seq: number): (HandsOnCameraRules.Plan, number)  -- plan du lot après le coup
--     n° seq, et rang (dans plan.hits) de la 1re frappe que CE coup ajoute. Le 1er appel pour un numéro lance (ou
--     prolonge) la vue ; les suivants rendent la même chose (scène, sons, billets s'y calent)
--   HandsOnCameraController.CanWait(): boolean         -- la vue peut se poser maintenant au comptoir vide
--   HandsOnCameraController.Wait()                     -- comptoir vide : la vue se pose et attend un client ; Rond (ou
--     Retour arrière) et l'éloignement la rendent ; le 1er coup de tampon prend sa suite, puis sortie automatique
--   HandsOnCameraController.IsWaiting(): boolean ; StopWaiting()
--   HandsOnCameraController.CurrentPlan(): HandsOnCameraRules.Plan?  -- plan du lot en cours, tel qu'il est maintenant

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local HandsOnCameraRules = require(
	game:GetService("ReplicatedStorage")
		:WaitForChild("Shared")
		:WaitForChild("Utilities")
		:WaitForChild("HandsOnCameraRules")
)
local HandsOnStart = require(
	game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("HandsOnStart")
)
local HandsOnTrack = require(
	game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("HandsOnTrack")
)
local Feedback = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Feedback"))
local SceneKit = require(script.Parent.Parent:WaitForChild("HandsOn"):WaitForChild("SceneKit"))

local HandsOnCameraController = {}

local player = Players.LocalPlayer

-- Mêmes noms que Services/HandsOnService.
local ATTR_MODE = "HandsOnCamera"
local ATTR_HOLD = "HandsOnViewHold" -- essai MET_Debug « HandsOnView » : la vue du tampon reste figée
local ATTR_PAID_SEQ = "HandsOnPaidSeq"
local ATTR_PAID_KIND = "HandsOnPaidKind"
local ATTR_LOT_STEP = "HandsOnLotStep" -- rang du dernier coup dans son lot
local ATTR_LOT_LEFT = "HandsOnLotLeft" -- coups qui restent dans le lot (0 : aucun lot en cours)
local HIDE_TAG = "HandsOnViewHide" -- pièces du guichet à cacher pour le joueur pendant la vue (posé par le serveur)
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
-- Effet par défaut : champ resserré de FOV_PUNCH degrés, vite, puis rendu.
local FOV_PUNCH = 9
local PUNCH_IN = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PUNCH_OUT = TweenInfo.new(0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local OWNER = "Stamp" -- nom de ce contrôleur comme propriétaire de la caméra
local VIEW_STEP = "HandsOnStampView"
local RESCUE_WATCH = 8 -- s après une réapparition : surveillance du filet de sécurité
local RELEASE_WATCH = 120 -- s : surveillance au plus d'une caméra lâchée pendant qu'une cinématique s'annonce
local FADE_OUT = 0.12 -- s : le noir se lève
local LOT_END_GRACE = 0.1 -- s : « plus aucun coup » arrive juste avant le coup qui finit le lot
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
	tweenCamera(camera, IN, CFrame.lookAt(target + toCamera * distance, target, Vector3.yAxis))
	task.wait(HOLD_C)
	narrow:Destroy()
	TweenService:Create(camera, OUT, { FieldOfView = fov }):Play()
	return true
end

local function playShoulder(camera: Camera, root: BasePart, look: Vector3)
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

-- ===== Un seul propriétaire de caméra =====

local owner: string? = nil

function HandsOnCameraController.Owns(name: string): boolean
	return owner == name
end

local endView: () -> () -- défini plus bas (vue du tampon)

local function sceneBusy(): boolean
	return Feedback.IsSuppressed() or Feedback.IsSceneMode() -- une cinématique tient (ou va tenir) la caméra
end

-- Dernier rendu de caméra demandé (diagnostic du filet de sécurité : dit pourquoi elle n'a pas été rendue).
local lastRelease = "aucun"
local lastReleaseAt = 0

function HandsOnCameraController.Take(name: string): boolean
	if owner == OWNER and name ~= OWNER then
		endView() -- un autre (l'écran du PC) veut la caméra : la vue du tampon rend tout, tout de suite
	end
	local camera = Workspace.CurrentCamera
	local custom = camera ~= nil and camera.CameraType == Enum.CameraType.Custom
	if camera == nil or not HandsOnCameraRules.CanTake(owner, custom, sceneBusy()) then
		return false
	end
	owner = name
	camera.CameraType = Enum.CameraType.Scriptable
	return true
end

function HandsOnCameraController.Release(name: string)
	local camera = Workspace.CurrentCamera
	local scriptable = camera ~= nil and camera.CameraType == Enum.CameraType.Scriptable
	local busy = sceneBusy()
	local let, restore = HandsOnCameraRules.CanRelease(owner, name, scriptable, busy)
	lastRelease =
		`{name} : tenue par {owner or "personne"}, scriptée {scriptable}, cinématique {busy}, rendue {restore}`
	lastReleaseAt = os.clock()
	if not let then
		return
	end
	owner = nil
	if restore and camera then
		camera.CameraType = Enum.CameraType.Custom
	elseif scriptable then
		-- Lâchée encore scriptée parce qu'une cinématique s'annonce : si elle ne démarre finalement pas (ou une fois
		-- finie sans l'avoir rendue), la caméra revient au joueur. Jamais de caméra figée sans propriétaire.
		task.spawn(function()
			local deadline = os.clock() + RELEASE_WATCH
			while sceneBusy() and os.clock() < deadline do
				task.wait(0.1)
			end
			local now = Workspace.CurrentCamera
			if now and owner == nil and not sceneBusy() and now.CameraType == Enum.CameraType.Scriptable then
				now.CameraType = Enum.CameraType.Custom
			end
		end)
	end
end

-- ===== Essai "Fov" : le champ se resserre un instant, la caméra reste au joueur =====

local punchFov: number? = nil -- champ d'origine pendant l'effet (nil : aucun effet en cours)
local punchTween: Tween? = nil
local punchToken = 0

-- SEUL point de sortie de l'effet : arrête le mouvement et remet le champ d'origine. Sans effet si rien n'est en cours.
local function endPunch()
	punchToken += 1
	local tween = punchTween
	punchTween = nil
	if tween then
		tween:Cancel()
		tween:Destroy()
	end
	local fov = punchFov
	punchFov = nil
	local camera = Workspace.CurrentCamera
	if fov and camera then
		camera.FieldOfView = fov
	end
end

local function punch()
	local camera = Workspace.CurrentCamera
	endPunch() -- un geste qui en suit un autre repart du champ d'origine
	if camera == nil or owner ~= nil or camera.CameraType ~= Enum.CameraType.Custom then
		return
	end
	if Feedback.VisualOptions().reducedMotion or Feedback.IsSuppressed() or Feedback.IsSceneMode() then
		return
	end
	local fov = camera.FieldOfView
	punchFov = fov
	local token = punchToken
	task.spawn(function()
		for _, stage in { { info = PUNCH_IN, fov = fov - FOV_PUNCH }, { info = PUNCH_OUT, fov = fov } } do
			local tween = TweenService:Create(camera, stage.info, { FieldOfView = stage.fov })
			punchTween = tween
			tween:Play()
			tween.Completed:Wait()
			-- Arrêté entre-temps (endPunch), ou caméra prise par un autre : on sort.
			if punchToken ~= token then
				return
			end
			if owner ~= nil or camera.CameraType ~= Enum.CameraType.Custom then
				break
			end
		end
		if punchToken == token then
			endPunch()
		end
	end)
end

-- ===== Par défaut : vue fixe du comptoir pendant le tampon =====

-- Fondu au noir de l'entrée et de la sortie (0 = noir, 1 = rien).
local fadeFrame: Frame? = nil
local fadeTween: Tween? = nil
local function fadeTo(transparency: number, seconds: number)
	local frame = fadeFrame
	if frame == nil or frame.Parent == nil then
		if transparency >= 1 then
			return -- rien à lever
		end
		local gui = Instance.new("ScreenGui")
		gui.Name = "HandsOnViewFade"
		gui.IgnoreGuiInset = true
		gui.ResetOnSpawn = false
		gui.DisplayOrder = -1 -- sous l'interface : seul le monde passe au noir
		local made = Instance.new("Frame")
		made.Size = UDim2.fromScale(1, 1)
		made.BackgroundColor3 = Color3.new(0, 0, 0)
		made.BorderSizePixel = 0
		made.BackgroundTransparency = 1
		made.Active = false
		made.Parent = gui
		gui.Parent = player:WaitForChild("PlayerGui")
		frame = made
		fadeFrame = made
	end
	if fadeTween then
		fadeTween:Cancel()
	end
	local tween = TweenService:Create(
		frame :: Frame,
		TweenInfo.new(math.max(seconds, 0.03), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
		{ BackgroundTransparency = transparency }
	)
	fadeTween = tween
	tween:Play()
end

type View = {
	back: CFrame,
	fov: number,
	subject: Instance?,
	character: Model,
	tweens: { Tween },
	hidden: { BasePart }, -- pièces du guichet cachées pour le joueur pendant la vue
}
local view: View? = nil
local viewToken = 0
local baseFov: number? = nil -- champ de la caméra du joueur, lu avant la 1re vue
local settleAt = 0
local planSeq = -1
local plan: HandsOnCameraRules.Plan? = nil -- plan du lot en cours (scène, sons)
local planFirst = 1 -- 1re frappe ajoutée par le dernier coup
local viewPlan: HandsOnCameraRules.Plan? = nil -- plan suivi par la vue (nil : aucune vue, ni posée ni à venir)

-- SEUL point de sortie de la vue : arrête tout et rend la caméra et le personnage tels qu'ils étaient. Sans effet si
-- aucune vue n'est en cours.
local waitInput: SceneKit.Input? = nil -- Rond / Retour arrière, seulement pendant l'attente au comptoir vide

endView = function()
	viewToken += 1
	if waitInput then
		waitInput.Enable(false)
	end
	local current = view
	view = nil
	viewPlan = nil
	if current == nil then
		return
	end
	pcall(function()
		RunService:UnbindFromRenderStep(VIEW_STEP)
	end)
	for _, tween in current.tweens do
		tween:Cancel()
		tween:Destroy()
	end
	-- Chaque rendu est protégé : une erreur sur l'un (personnage détruit pendant une mort…) n'empêche JAMAIS de
	-- rendre la caméra, dernière ligne.
	local ok, err = pcall(function()
		fadeTo(1, FADE_OUT) -- le noir ne reste jamais
		local camera = Workspace.CurrentCamera
		if camera and owner == OWNER then
			-- La caméra du joueur repart de là où elle était (même direction, même zoom), sans trajet.
			camera.CFrame = current.back
			camera.FieldOfView = current.fov
			if current.subject and current.subject.Parent ~= nil and camera.CameraSubject ~= current.subject then
				camera.CameraSubject = current.subject
			end
		end
		for _, item in current.hidden do
			if item.Parent ~= nil then
				item.LocalTransparencyModifier = 0
			end
		end
		if current.character.Parent ~= nil then
			setCharacterHidden(current.character, false)
		end
	end)
	if not ok then
		warn(`[HandsOnCamera] rendu de la vue incomplet : {err}`)
	end
	HandsOnCameraController.Release(OWNER)
	-- La vue est finie : si la caméra est encore scriptée alors que personne ne la tient (ni nous, ni le PC, ni une
	-- cinématique), elle revient au joueur tout de suite, sans attendre le filet de sécurité.
	local after = Workspace.CurrentCamera
	if after and owner == nil and after.CameraType == Enum.CameraType.Scriptable and not sceneBusy() then
		after.CameraType = Enum.CameraType.Custom
	end
end

-- Un menu du jeu (Paramètres…) ou le menu Roblox est ouvert : jamais de vue derrière. MenuController est chargé à
-- la demande (jamais au chargement de ce module : aucune boucle de dépendances).
local menuModule: any = nil
local function menuOpen(): boolean
	if GuiService.MenuIsOpen then
		return true
	end
	if menuModule == nil then
		local found = script.Parent:FindFirstChild("MenuController")
		local ok, loaded = pcall(function()
			return if found and found:IsA("ModuleScript") then (require :: any)(found) else false
		end)
		menuModule = if ok then loaded else false
	end
	local menu = menuModule
	if typeof(menu) == "table" and typeof(menu.IsOpen) == "function" then
		local ok, open = pcall(menu.IsOpen)
		return ok and open == true
	end
	return false
end

local function aliveCharacter(): Model?
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	return if character and humanoid and humanoid.Health > 0 then character else nil
end

local function tune(key: string): number
	return HandsOnCameraRules.Value(key, player:GetAttribute(HandsOnCameraRules.TuneAttribute(key)))
end

-- Place de la vue, d'après l'ancre du plateau posée par le serveur (jamais d'après le personnage). nil : comptoir
-- inconnu. Rend aussi le champ.
local function viewFrame(): (CFrame?, number)
	local tray = ownTagged(TRAY_TAG)
	if tray == nil then
		return nil, 70
	end
	local ground = tray:GetAttribute("GroundY")
	local groundY = if typeof(ground) == "number" then ground else tray.Position.Y - 2.85
	local eye, target = HandsOnCameraRules.View(tray.Position, tray.CFrame.LookVector, groundY, {
		EyeHeightStuds = tune("EyeHeightStuds"),
		BackStuds = tune("BackStuds"),
		SideStuds = tune("SideStuds"),
		PitchDegrees = tune("PitchDegrees"),
	})
	if eye == nil or target == nil then
		return nil, 70
	end
	return CFrame.lookAt(eye, target, Vector3.yAxis), tune("Fov")
end

-- Le guichet est une cabane : sa vitre teintée, son montant du milieu et ses traverses barrent le regard. Ces pièces
-- (Config StampView.HideParts) sont cachées POUR CE JOUEUR le temps de la vue ;
-- endView les rend.
local function hideBooth(): { BasePart }
	local hidden: { BasePart } = {}
	local tray = ownTagged(TRAY_TAG)
	if tray == nil then
		return hidden
	end
	-- Pièces marquées par le serveur (Services/HandsOnService, d'après Config StampView.HideParts) ; seulement celles
	-- de SON guichet (autour de son ancre).
	local radius = HandsOnStart.StampView.HideRadiusStuds
	for _, item in CollectionService:GetTagged(HIDE_TAG) do
		if item:IsA("BasePart") and (item.Position - tray.Position).Magnitude <= radius then
			item.LocalTransparencyModifier = 1
			table.insert(hidden, item)
		end
	end
	return hidden
end

local function flatToTray(character: Model): number?
	local tray = ownTagged(TRAY_TAG)
	local root = character:FindFirstChild("HumanoidRootPart")
	if tray == nil or root == nil or not root:IsA("BasePart") then
		return nil
	end
	return ((root.Position - tray.Position) * Vector3.new(1, 0, 1)).Magnitude
end

local function waitUntil(at: number, token: number): boolean
	while os.clock() < at do
		task.wait()
		if viewToken ~= token then
			return false
		end
	end
	return viewToken == token
end

local function runView(current: HandsOnCameraRules.Plan)
	endView()
	endPunch()
	viewPlan = current
	local token = viewToken
	if not waitUntil(current.viewAt, token) then
		return
	end
	-- Entrée : fondu au noir très court, la caméra est POSÉE d'un coup (aucun trajet à travers la cabane), le noir
	-- se lève. Même chose à la sortie.
	local settings = HandsOnStart.StampView
	fadeTo(0, settings.InSeconds / 2)
	if not waitUntil(current.viewAt + settings.InSeconds / 2, token) then
		fadeTo(1, FADE_OUT)
		return
	end
	local camera = Workspace.CurrentCamera
	local character = aliveCharacter()
	local frame, wideFov = viewFrame()
	local ready = camera ~= nil
		and character ~= nil
		and frame ~= nil
		and player:GetAttribute("HandsOn") == true
		and not menuOpen()
	if not ready or camera == nil or character == nil or frame == nil then
		viewPlan = nil
		fadeTo(1, FADE_OUT)
		return
	end
	local back, fov, subject = camera.CFrame, camera.FieldOfView, camera.CameraSubject
	baseFov = baseFov or fov
	if not HandsOnCameraController.Take(OWNER) then
		viewPlan = nil
		fadeTo(1, FADE_OUT)
		return -- caméra tenue par un autre : la scène se joue en vue normale
	end
	local started: View =
		{ back = back, fov = fov, subject = subject, character = character, tweens = {}, hidden = hideBooth() }
	view = started
	camera.CFrame = frame
	camera.FieldOfView = wideFov
	setCharacterHidden(character, true)
	RunService:BindToRenderStep(VIEW_STEP, Enum.RenderPriority.Camera.Value + 1, function()
		if view ~= started then
			return
		end
		local alive = aliveCharacter() == character
		-- Reprise par un autre, cinématique qui démarre, menu qui s'ouvre : on rend tout dans la même image.
		local ours = owner == OWNER
			and camera.CameraType == Enum.CameraType.Scriptable
			and not sceneBusy()
			and not menuOpen()
		local live = viewPlan or current -- les coups suivants du lot le prolongent
		if
			not ours
			or HandsOnCameraRules.ShouldEnd(os.clock(), live, alive, player:GetAttribute("HandsOn"))
			or HandsOnCameraRules.LeftCounter(live, flatToTray(character))
		then
			endView()
			return
		end
		camera.CFrame = frame -- vue fixe : rien d'autre ne la déplace
		setCharacterHidden(character, true) -- le joueur ne voit pas son personnage (les autres, si)
	end)
	fadeTo(1, settings.InSeconds / 2)
	-- L'heure de sortie recule à chaque coup du lot : relue à chaque image.
	while viewToken == token and viewPlan ~= nil and os.clock() < (viewPlan :: HandsOnCameraRules.Plan).backAt do
		task.wait()
	end
	if viewToken ~= token then
		return
	end
	fadeTo(0, settings.OutSeconds / 2)
	if waitUntil(os.clock() + settings.OutSeconds / 2, token) then
		endView() -- repose la caméra du joueur là où elle était, et lève le noir
	end
end

-- Essai (MET_Debug « HandsOnView ») : la vue du tampon FIGÉE tant que l'attribut HandsOnViewHold est vrai, recalculée
-- à chaque image d'après les réglages d'essai : le studio règle le cadre à l'œil. Mêmes garde-fous et même point de
-- sortie que la vraie vue (mort, boucle éteinte, caméra reprise).
local function holdView()
	endView()
	endPunch()
	local camera = Workspace.CurrentCamera
	local character = aliveCharacter()
	local frame = viewFrame()
	if camera == nil or character == nil or frame == nil or player:GetAttribute("HandsOn") ~= true then
		return
	end
	local back, fov, subject = camera.CFrame, camera.FieldOfView, camera.CameraSubject
	baseFov = baseFov or fov
	if not HandsOnCameraController.Take(OWNER) then
		return
	end
	local started: View =
		{ back = back, fov = fov, subject = subject, character = character, tweens = {}, hidden = hideBooth() }
	view = started
	RunService:BindToRenderStep(VIEW_STEP, Enum.RenderPriority.Camera.Value + 1, function()
		if view ~= started then
			return
		end
		local held = player:GetAttribute(ATTR_HOLD) == true and player:GetAttribute("HandsOn") == true
		local ours = owner == OWNER and camera.CameraType == Enum.CameraType.Scriptable and not sceneBusy()
		local now, wide = viewFrame()
		if not held or not ours or now == nil or aliveCharacter() ~= character then
			endView()
			return
		end
		camera.CFrame = now
		camera.FieldOfView = wide
		setCharacterHidden(character, true)
	end)
end

function HandsOnCameraController.SetSettle(at: number)
	settleAt = at
end

local function count(name: string): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" and value == value then math.max(math.floor(value), 0) else 0
end

-- Le plan en cours devient `made` ; la vue, si elle suit ce lot, le suit aussi.
local function setPlan(made: HandsOnCameraRules.Plan)
	plan = made
	if viewPlan ~= nil then
		viewPlan = made
		if waitInput then
			waitInput.Enable(false) -- un client est là : la vue suit le lot et sort seule
		end
	end
end

function HandsOnCameraController.CurrentPlan(): HandsOnCameraRules.Plan?
	return plan
end

function HandsOnCameraController.StampPlan(seq: number): (HandsOnCameraRules.Plan, number)
	local known = plan
	if known and planSeq == seq then
		return known, planFirst
	end
	local now = os.clock()
	local step, left = math.max(count(ATTR_LOT_STEP), 1), count(ATTR_LOT_LEFT)
	planSeq = seq
	if known and known.open and now < known.backAt and step > #known.hits then
		-- Coup suivant du même lot (plusieurs si deux appuis arrivent dans la même image) : même vue, même scène.
		planFirst = #known.hits + 1
		local more = HandsOnCameraRules.Hit(known, now, step - #known.hits, left)
		setPlan(more)
		return more, planFirst
	end
	planFirst = 1
	-- 1er coup d'un lot. Deux appuis dans la même image : le 2e est ajouté aussitôt.
	local function first(settle: number, wantsView: boolean, placed: boolean?): HandsOnCameraRules.Plan
		local made = HandsOnCameraRules.Plan(now, settle, wantsView, left, placed)
		return if step > 1 then HandsOnCameraRules.Hit(made, now, step - 1, left) else made
	end
	local camera = Workspace.CurrentCamera
	local custom = camera ~= nil and camera.CameraType == Enum.CameraType.Custom
	local free =
		HandsOnCameraRules.CanTake(if owner == OWNER then nil else owner, custom or owner == OWNER, sceneBusy())
	if player:GetAttribute(ATTR_HOLD) == true and view ~= nil then
		-- Vue figée par le studio : la scène se joue dedans, la caméra ne bouge pas.
		local held = first(now, false)
		plan = held
		return held, planFirst
	end
	-- Un lot en suit un autre avant que la vue soit rendue : elle reste posée.
	local following = viewPlan
	if view ~= nil and following ~= nil and now < following.backAt then
		local placed = first(now, true, true)
		setPlan(placed)
		return placed, planFirst
	end
	local wanted = HandsOnCameraRules.Mode(player:GetAttribute(ATTR_MODE)) == "View"
		and not Feedback.VisualOptions().reducedMotion
		and free
		and ownTagged(TRAY_TAG) ~= nil
		and aliveCharacter() ~= nil
	local made = first(settleAt, wanted)
	plan = made
	if wanted then
		task.spawn(runView, made)
	end
	return made, planFirst
end

-- ===== Comptoir vide : attendre un client dans la vue (créateur, 2026-12-19) =====

function HandsOnCameraController.IsWaiting(): boolean
	return HandsOnCameraRules.IsWaiting(viewPlan)
end

function HandsOnCameraController.CanWait(): boolean
	local camera = Workspace.CurrentCamera
	return viewPlan == nil
		and view == nil
		and HandsOnCameraRules.Mode(player:GetAttribute(ATTR_MODE)) == "View"
		and not Feedback.VisualOptions().reducedMotion
		and camera ~= nil
		and HandsOnCameraRules.CanTake(owner, camera.CameraType == Enum.CameraType.Custom, sceneBusy())
		and ownTagged(TRAY_TAG) ~= nil
		and aliveCharacter() ~= nil
end

function HandsOnCameraController.StopWaiting()
	local current = viewPlan
	if current == nil or not HandsOnCameraRules.IsWaiting(current) then
		return
	end
	if waitInput then
		waitInput.Enable(false)
	end
	if view == nil then
		endView() -- pas encore posée
		fadeTo(1, FADE_OUT)
		return
	end
	local closed = table.clone(current)
	closed.open = false
	closed.backAt = os.clock() -- runView le relit à chaque image : fondu de sortie habituel
	viewPlan = closed
end

function HandsOnCameraController.Wait()
	if not HandsOnCameraController.CanWait() then
		return
	end
	if waitInput == nil then
		waitInput = SceneKit.NewInput("HandsOnWait", 2900, { Exit = { "ButtonB", "Backspace" } }, function()
			HandsOnCameraController.StopWaiting()
		end)
	end
	local made = HandsOnCameraRules.WaitPlan(os.clock(), settleAt)
	task.spawn(runView, made) -- runView commence par endView, qui coupe la touche : allumée après
	if waitInput and viewPlan == made then
		waitInput.Enable(true)
	end
end

-- Le serveur dit « plus aucun coup dans ce lot ». Si c'est le dernier coup du joueur, son paiement arrive au même
-- instant et a déjà fermé le plan ; sinon (lot abandonné, Léa a fini) : la scène et la vue se ferment ici.
local function onLotLeft()
	if count(ATTR_LOT_LEFT) > 0 then
		return
	end
	task.delay(LOT_END_GRACE, function()
		local current = plan
		if current and current.open and count(ATTR_LOT_LEFT) == 0 then
			setPlan(HandsOnCameraRules.Close(current, os.clock()))
		end
	end)
end

-- ===== Modes d'essai (MET_Debug) : eux prennent la caméra =====

local function play(mode: string)
	local camera = Workspace.CurrentCamera
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local look = standPoint()
	if camera == nil or character == nil or root == nil or not root:IsA("BasePart") or look == nil then
		return
	end
	if Feedback.VisualOptions().reducedMotion then
		return
	end
	endPunch()
	local back = camera.CFrame
	local fov = camera.FieldOfView
	if not HandsOnCameraController.Take(OWNER) then
		return
	end
	playing = true
	local ok, err = pcall(function()
		if mode == "A" then
			playFirstPerson(camera, character, root, look)
		elseif mode == "Plongee" then
			playTray(camera, character)
		else
			playShoulder(camera, root, look)
		end
		-- Retour, seulement si la caméra est toujours la nôtre.
		if HandsOnCameraController.Owns(OWNER) and camera.CameraType == Enum.CameraType.Scriptable then
			tweenCamera(camera, OUT, back)
		end
	end)
	-- Point de sortie unique des modes d'essai : rien ne reste caché, champ et type de caméra rendus.
	setCharacterHidden(character, false)
	for _, child in camera:GetChildren() do
		if child:IsA("BasePart") and string.sub(child.Name, 1, 7) == "HandsOn" then
			child:Destroy() -- geste interrompu : aucune pièce ne reste devant la caméra
		end
	end
	if HandsOnCameraController.Owns(OWNER) then
		camera.FieldOfView = fov
	end
	HandsOnCameraController.Release(OWNER)
	playing = false
	if not ok then
		warn(`[HandsOnCamera] {err}`)
	end
end

local function onPaid()
	local seq = player:GetAttribute(ATTR_PAID_SEQ)
	if typeof(seq) ~= "number" then
		lastSeq = 0
		planSeq, plan = -1, nil -- la session repart : ses numéros aussi
		return
	end
	local fresh = seq > lastSeq
	lastSeq = seq
	local kind = player:GetAttribute(ATTR_PAID_KIND)
	if not fresh or playing or (kind ~= "Stamp" and kind ~= "Give") then
		return -- Léa qui encaisse seule : rien
	end
	local mode = HandsOnCameraRules.Mode(player:GetAttribute(ATTR_MODE))
	if mode == "View" then
		if kind == "Stamp" then
			HandsOnCameraController.StampPlan(seq) -- sans effet si un autre contrôleur l'a déjà demandé
		end
	elseif mode == "Free" then
		punch()
	elseif mode ~= "Off" and kind == "Stamp" then
		task.spawn(play, mode)
	end
end

-- ===== Planque du PC : vue 1re personne dans la pièce (storyboard du 17/12) =====
-- Dans la pièce (boîte RoomAnchor, tag HandsOnRoom, posée par le serveur), le zoom de la caméra du joueur est bloqué à
-- Config PcRoom.FirstPersonZoom (min = max : 1re personne). Tout est rendu (bornes d'avant, caméra repoussée au zoom
-- d'avant) à la sortie de la pièce, à la mort, à la réapparition et quand la boucle s'éteint. Pendant que l'écran du
-- PC (ou une cinématique) tient la caméra : bornes rendues SANS pousser la caméra ; la vue reprend à la fermeture
-- (HandsOnTrack.RoomMode). Rien d'autre n'est touché (CameraMode, souris). Entrée et sortie : voile noir bref (roomDip).
local ROOM_TAG = "HandsOnRoom"
local ROOM_STEP = 0.15 -- s : pas de la surveillance
local ROOM_MARGIN = 0.6 -- studs : déjà dans la pièce, on n'en sort qu'un peu au-delà de ses murs (pas de clignotement)
local roomSaved: { min: number, max: number, zoom: number }? = nil
local ROOM_DIP = 0.3 -- transparence du voile au plus sombre (0 = noir)
local ROOM_DIP_SECONDS = 0.125 -- s : descente, puis autant pour remonter (0,25 s en tout)
local roomDipToken = 0

-- Passage en 1re personne (entrée et sortie de la planque) : voile noir bref, 1 -> 0,3 -> 1, sur le même cadre que
-- la vue du tampon. Jamais pendant une vue du tampon (elle tient son propre fondu).
local function roomDip()
	if view ~= nil then
		return
	end
	roomDipToken += 1
	local token = roomDipToken
	fadeTo(ROOM_DIP, ROOM_DIP_SECONDS)
	task.delay(ROOM_DIP_SECONDS, function()
		if roomDipToken == token and view == nil then
			fadeTo(1, ROOM_DIP_SECONDS)
		end
	end)
end

local function applyRoom(mode: HandsOnTrack.RoomMode)
	local saved = roomSaved
	if mode == "First" then
		if saved == nil then
			roomDip()
			local camera = Workspace.CurrentCamera
			local zoom = if camera then (camera.CFrame.Position - camera.Focus.Position).Magnitude else nil
			roomSaved = {
				min = player.CameraMinZoomDistance,
				max = player.CameraMaxZoomDistance,
				zoom = HandsOnTrack.ZoomBack(zoom),
			}
		end
		local zoom = HandsOnStart.PcRoom.FirstPersonZoom
		if player.CameraMinZoomDistance ~= zoom then
			player.CameraMinZoomDistance = zoom
		end
		if player.CameraMaxZoomDistance ~= zoom then
			player.CameraMaxZoomDistance = zoom
		end
	elseif mode == "Soft" then
		if saved then
			if player.CameraMaxZoomDistance ~= saved.max then
				player.CameraMaxZoomDistance = saved.max
			end
			if player.CameraMinZoomDistance ~= saved.min then
				player.CameraMinZoomDistance = saved.min
			end
		end
	elseif saved then
		roomSaved = nil
		roomDip()
		-- Bornes d'avant ; le minimum passe un instant au zoom d'avant l'entrée : la caméra sort de la tête.
		local push = math.clamp(saved.zoom, saved.min, saved.max)
		player.CameraMaxZoomDistance = saved.max
		player.CameraMinZoomDistance = push
		task.delay(0.2, function()
			if roomSaved == nil and player.CameraMinZoomDistance == push then
				player.CameraMinZoomDistance = saved.min
			end
		end)
	end
end

local function roomStep()
	local character = aliveCharacter()
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local room = ownTagged(ROOM_TAG)
	local inside = false
	if room and root and root:IsA("BasePart") then
		inside = HandsOnTrack.InRoom(room.CFrame, room.Size, root.Position, if roomSaved ~= nil then ROOM_MARGIN else 0)
	end
	local camera = Workspace.CurrentCamera
	local held = owner ~= nil or sceneBusy() or (camera ~= nil and camera.CameraType ~= Enum.CameraType.Custom)
	applyRoom(HandsOnTrack.RoomMode(player:GetAttribute("HandsOn") == true, character ~= nil, inside, held))
end

function HandsOnCameraController.Init() end

function HandsOnCameraController.Start()
	player:GetAttributeChangedSignal(ATTR_PAID_SEQ):Connect(onPaid)
	player:GetAttributeChangedSignal(ATTR_LOT_LEFT):Connect(onLotLeft)
	-- Rien ne reste coincé : mort, personnage retiré ou nouveau personnage, boucle éteinte ; à n'importe quelle
	-- phase (endView arrête aussi la tâche d'une vue pas encore posée : fondu d'entrée).
	local function reset()
		endView()
		endPunch()
		applyRoom("Normal") -- planque du PC : bornes du zoom rendues
		fadeTo(1, FADE_OUT)
		if owner == OWNER then
			owner = nil -- vue finie mais caméra encore à notre nom (ne devrait pas arriver)
		end
		-- Une vue vient de finir (moins de 3 s) et la caméra est encore scriptée sans propriétaire ni cinématique :
		-- rendue tout de suite, au personnage en place.
		local camera = Workspace.CurrentCamera
		local recent = os.clock() - lastReleaseAt < 3
		if camera and recent and owner == nil and not sceneBusy() then
			if camera.CameraType == Enum.CameraType.Scriptable then
				camera.CameraType = Enum.CameraType.Custom
			end
			local character = player.Character
			local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
			if humanoid and camera.CameraSubject ~= humanoid then
				camera.CameraSubject = humanoid
			end
		end
	end
	-- Filet de sécurité, indépendant de la vue : quelques secondes après chaque réapparition sous la boucle, une
	-- caméra restée scriptée, immobile, sans propriétaire ni cinématique est rendue au NOUVEAU personnage.
	local rescueToken = 0
	local function rescue(character: Model)
		rescueToken += 1
		local token = rescueToken
		task.spawn(function()
			local stillSince = os.clock()
			local last: CFrame? = nil
			local deadline = os.clock() + RESCUE_WATCH
			while os.clock() < deadline and rescueToken == token and player.Character == character do
				local camera = Workspace.CurrentCamera
				if camera and player:GetAttribute("HandsOn") == true then
					if last == nil or camera.CFrame ~= last then
						last, stillSince = camera.CFrame, os.clock()
					end
					local scriptable = camera.CameraType == Enum.CameraType.Scriptable
					if HandsOnCameraRules.Rescue(scriptable, owner, sceneBusy(), os.clock() - stillSince) then
						warn(
							"[HandsOnCamera] caméra restée scriptée après la réapparition : rendue au joueur"
								.. string.format(
									" (dernier rendu demandé il y a %.1f s : %s)",
									os.clock() - lastReleaseAt,
									lastRelease
								)
						)
						camera.CameraType = Enum.CameraType.Custom
						local humanoid = character:FindFirstChildOfClass("Humanoid")
						if humanoid then
							camera.CameraSubject = humanoid
						end
						if baseFov then
							camera.FieldOfView = baseFov
						end
						fadeTo(1, FADE_OUT)
						return
					end
				end
				task.wait(0.2)
			end
		end)
	end
	local diedConnection: RBXScriptConnection? = nil
	local function watch(character: Model)
		if diedConnection then
			diedConnection:Disconnect()
			diedConnection = nil
		end
		task.spawn(function()
			local humanoid = character:WaitForChild("Humanoid", 10)
			if humanoid and humanoid:IsA("Humanoid") and player.Character == character then
				diedConnection = humanoid.Died:Connect(reset)
				if humanoid.Health <= 0 then
					reset()
				end
			end
		end)
	end
	player:GetAttributeChangedSignal(ATTR_HOLD):Connect(function()
		if player:GetAttribute(ATTR_HOLD) == true then
			holdView()
		end -- éteint : la boucle de la vue figée rend tout elle-même
	end)
	player.CharacterAdded:Connect(function(character: Model)
		reset()
		watch(character)
		rescue(character)
	end)
	player.CharacterRemoving:Connect(reset)
	if player.Character then
		watch(player.Character)
	end
	player:GetAttributeChangedSignal("HandsOn"):Connect(function()
		if player:GetAttribute("HandsOn") ~= true then
			reset()
		end
	end)
	-- Planque du PC : surveillance de la pièce (sans effet tant que la boucle est éteinte et rien n'est à rendre).
	task.spawn(function()
		while true do
			task.wait(ROOM_STEP)
			if player:GetAttribute("HandsOn") == true or roomSaved ~= nil then
				local ok, err = pcall(roomStep)
				if not ok then
					warn(`[HandsOnCamera] planque : {err}`)
					pcall(applyRoom, "Normal")
				end
			end
		end
	end)
end

return HandsOnCameraController
