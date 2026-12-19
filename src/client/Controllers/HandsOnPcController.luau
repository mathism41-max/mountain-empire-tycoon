--!strict
-- HandsOnPcController : écran de l'ordinateur (PC) de la « nouvelle boucle du début », lot 3 (Features.HandsOnStart éteint par défaut) : la Carte de la vallée vue de dessus, la pose de la piste verte en deux appuis, puis la mini-cinématique de l'ouverture. Version simple et provisoire. Propriétaire : lead-luau-developer.
--
-- - Rien n'est décidé ici. Le serveur (Services/HandsOnService) dit si le PC est allumé (attribut HandsOnPc), ce qu'il
--   vend (HandsOnPcOffer), à quel prix (HandsOnPcPrice), si le joueur peut payer (HandsOnPcAfford), et compte les
--   achats réussis (HandsOnBuySeq). « Valider » renvoie l'intention CounterServe déjà existante, sans aucune donnée :
--   le serveur relit la place du joueur (au PC), le prix et le solde, et n'achète jamais deux fois.
-- - UN seul écran, dessiné par UI/CartoonPc (style cartoon validé le 19/12, DEC-197) : la VRAIE station vue d'en haut
--   dans un cadre de bois. Une seule chose est sélectionnable : ce qui se vend, avec son prix. Un appui la choisit (la
--   petite fiche apparaît), un appui valide (étapes MapSketchRules.Steps). Pas assez d'argent : prix grisé, l'appui
--   est refusé (son), aucun message. Plus rien à vendre : « Bientôt ».
-- - Manette d'abord, comme les menus du jeu (Config/InputActions) : la piste est sélectionnée à l'ouverture ; Croix
--   choisit puis valide (Carré aussi : c'est le bouton « agir » qui vient d'ouvrir l'écran) ; Rond revient puis sort.
--   Clavier : E ou Entrée ; X ou Retour arrière. Souris et tactile : les boutons. Contexte d'entrées à part.
-- - Caméra (skill motion-design) : approche de l'écran en Cubic Out (0,45 s), retour en Sine InOut (0,3 s).
--   Mini-cinématique d'environ 4 s après l'achat, PASSABLE d'un appui : vue sur le bas de la piste, les sapins tombent
--   (dès +0,3 s), des ciseaux coupent un ruban (+1,6 s), les premiers skieurs descendent (+2,2 s à +3,7 s), puis retour
--   à l'écran. Une ligne de journal « [HandsOn] cinématique +t s : … » par temps fort (captures du studio). Tout est en pièces simples
--   provisoires créées ici puis retirées : aucun modèle sauvegardé n'est touché (la vraie piste est posée par le
--   serveur). « Cinématiques : désactivées » ou « Réduire les mouvements » : aucun mouvement de caméra, effet
--   immédiat (son d'achat, écran mis à jour).
-- - Lot 5, les prix du début : après la verte A, la Carte propose UN achat à la fois (HandsOnPcOffer, dans l'ordre
--   du serveur). Une piste (vertes B et C) se choisit sur son tracé, comme la A, avec la même mini-cinématique. Les
--   achats de la Location (porter 4 paires, skis neufs, 2e râtelier) : toucher « Location » ouvre une petite fiche
--   (UNE phrase, un prix, « Acheter ») ; à l'achat, la caméra descend 1 s sur le bâtiment, avec le son.
--   UN seul achat « Conseillé » (HandsOnAdvised) : celui de la Carte, sinon celui de l'Équipe. Prix grisé sans
--   argent, aucune barre « il te manque ». Tracés non encore proposés : cachés (révélation progressive).
-- - Le « bzzt » de l'allumage : son provisoire (celui d'une plaque qui devient abordable), joué quand le PC s'allume.
--
-- API publique :
--   HandsOnPcController.IsOpen(): boolean
--   HandsOnPcController.Open()      -- appelé par HandsOnController.Activate (invite « Ouvrir » devant le PC)

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local ClientContract = require(Types:WaitForChild("ClientContract"))
local Utilities = Shared:WaitForChild("Utilities")
local Format = require(Utilities:WaitForChild("Format"))
local HandsOnCameraRules = require(Utilities:WaitForChild("HandsOnCameraRules"))
local HandsOnRules = require(Utilities:WaitForChild("HandsOnRules"))
local HandsOnStart = require(Config:WaitForChild("HandsOnStart"))
local InputActions = require(Config:WaitForChild("InputActions"))
local MapSketchRules = require(Utilities:WaitForChild("MapSketchRules"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Settings = require(Types:WaitForChild("Settings"))
local Signal = require(Utilities:WaitForChild("Signal"))

local Client = script.Parent.Parent
local BuyJoy = require(Client:WaitForChild("HandsOn"):WaitForChild("BuyJoy"))
local CartoonKit = require(Client:WaitForChild("UI"):WaitForChild("CartoonKit"))
local CartoonPc = require(Client:WaitForChild("UI"):WaitForChild("CartoonPc"))
local R15Rig = require(Client:WaitForChild("Characters"):WaitForChild("R15Rig"))
local Feedback = require(Client:WaitForChild("UI"):WaitForChild("Feedback"))
local HandsOnShapes = require(Shared:WaitForChild("Utilities"):WaitForChild("HandsOnShapes"))
local SettingsController = require(script.Parent.SettingsController)
local HandsOnCameraController = require(script.Parent.HandsOnCameraController)

local HandsOnPcController = {}

HandsOnPcController.OpenChanged = Signal.new() -- (ouvert : boolean) : le HUD se cache pendant l'écran (UI/Refonte)

local player = Players.LocalPlayer

-- Mêmes noms que Services/HandsOnService.
local ATTR_ON = "HandsOn"
local ATTR_PC = "HandsOnPc"
local ATTR_OFFER = "HandsOnPcOffer"
local ATTR_PRICE = "HandsOnPcPrice"
local ATTR_AFFORD = "HandsOnPcAfford"
local ATTR_BUY_SEQ = "HandsOnBuySeq"
local ATTR_BUY_ITEM = "HandsOnBuyItem"
local ATTR_BOUGHT = "HandsOnBought"
local ATTR_ADVISED = "HandsOnAdvised"
local SLOPES = table.freeze({ "GreenSlope", "GreenB", "GreenC" })
-- Choix de forme de la 1re piste (interrupteur de session MET_Debug « HandsOnShapes », éteint par défaut).
local ATTR_SHAPES = "HandsOnShapes" -- boolean : étape « Forme » proposée
local ATTR_SHAPE_PICK = "HandsOnShapePick" -- string : forme retenue par le serveur pour la pose à venir
local ATTR_SHAPE = "HandsOnShape" -- string : forme de la piste posée
local SHAPE_WAIT = 1 -- s : attente de la réponse du serveur à la forme, avant l'appui d'achat
local PC_TAG = "HandsOnPc"
local FOLDER_NAME = "MET_HandsOn"

-- Textes provisoires (8 mots au plus à l'écran, tous comptés).
local TEXT = table.freeze({
	Slope = "Piste verte",
	Confirm = "Poser",
	Soon = "Bientôt",
	Gift = "Cadeau de Marcel", -- prix 0 : la 1re piste est offerte
	TabMap = "Carte",
	TabTeam = "Équipe",
	New = "Nouveau !",
	Hire = "Embaucher",
	HireHint = "Léa tamponne à ta place",
	Train = "Améliorer",
	TrainHint = "Forfait plus cher : +10\u{00A0}€",
	Buy = "Acheter",
	Top = "Au maximum",
	Unlocked = "Léa veut travailler ici !",
	Served = "clients servis", -- « 12 / 20 clients servis »
	ServeFirst = "Sers 20 clients",
	ShapeOther = "Autre forme",
})

-- La phrase de chaque achat de la Carte (UNE phrase, provisoire).
local HINTS: { [string]: string } = table.freeze({
	GreenSlope = "Ta toute première piste",
	GreenB = "Chaque client paie plus",
	GreenC = "Chaque client paie plus",
	Carry4 = "Porte 4 paires de skis",
	NewSkis = "Location plus chère",
	Rack2 = "Un râtelier plus près",
})

-- Le nom de chaque achat, dans sa fiche (provisoire).
local TITLES: { [string]: string } = table.freeze({
	Carry4 = "Bras costauds",
	NewSkis = "Skis neufs",
	Rack2 = "2e râtelier",
})

-- Icône de chaque achat dans la fiche (badges du début, UI/Icons). PROVISOIRE : Carry4, NewSkis et Rack2 prennent un
-- badge déjà en ligne ; leurs trois dessins (assets/ui/icons/debut-pc) attendent l'accord du créateur pour l'envoi.
local OFFER_ICONS: { [string]: string } = table.freeze({
	GreenSlope = "Slope",
	GreenB = "Slope",
	GreenC = "Slope",
	Carry4 = "SkiRack",
	NewSkis = "SkiRack",
	Rack2 = "Rental",
})

-- Phrases d'humeur de Léa (une à la fois, tirée à l'ouverture et à chaque achat). Provisoires.
local MOODS_WAITING = table.freeze({
	"J'ai déjà mon stylo.",
	"Je tamponne très droit, promis.",
	"Mon record : zéro forfait à l'envers.",
})
local MOODS_HIRED = table.freeze({
	"3e café. Les flocons me parlent.",
	"J'ai tamponné ma main. Deux fois.",
	"Un client m'a dit merci. Suspect.",
	"Je rêve en forfaits journée.",
	"Le tampon et moi, c'est du sérieux.",
})
local ATTR_LEA = "HandsOnLea"
local ATTR_LEA_LEVEL = "HandsOnLeaLevel"
local ATTR_LEA_PRICE = "HandsOnLeaPrice"
local ATTR_LEA_AFFORD = "HandsOnLeaAfford"
local ATTR_LEA_SEQ = "HandsOnLeaSeq"
local ATTR_TEAM_SEQ = "HandsOnTeamSeq"
local ATTR_SERVED = "HandsOnServed" -- number : clients servis en entier (0..20), pour « n / 20 »
local ATTR_CENTS = ClientContract.PlayerAttributes.Cents
local COUNTER_TAG = "HandsOnCounter"
local RACK_TAG = "HandsOnRack"
local STAND_TAG = "HandsOnStand"
local LEA_POST = "Tickets" -- même poste et même trait que Config/HandsOnStart (le serveur revérifie tout)
local LEA_TRAIT = "Speed"
local LEA_LEVELS = 5

local CAM_IN = TweenInfo.new(0.45, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
local CAM_OUT = TweenInfo.new(0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local CAM_SCENE = TweenInfo.new(0.6, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
local ZOOM_HOLD = 1 -- s
-- Fête d'un achat (HandsOn/BuyJoy), éteinte par défaut : glissé d'1 s, puis le bâtiment rebondit avec le son.
local CAM_JOY = TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
local ATTR_JOY = "HandsOnBuyJoy" -- essai du studio : attribut posé à la main chez le joueur
local PRESS_GAP = 0.25 -- s : un appui ne compte qu'une fois (bouton + touche liés au même geste)
local BUY_WAIT = 2.5 -- s : sans réponse du serveur, l'écran se débloque
local CONTEXT_NAME = "HandsOnPc"
local CONTEXT_PRIORITY = 2900

local open = false
local screen: CartoonPc.Handle? = nil
local step: MapSketchRules.Step = "Choose"
local pick: HandsOnShapes.Id = HandsOnShapes.Default -- étape « Forme » : forme montrée en jaune
local busy = false -- achat envoyé, réponse attendue
local scene = false -- mini-cinématique en cours
local skip = false
local lastPressAt = 0
local CAMERA_OWNER = "Pc"
local cameraTaken = false
local cameraBack: CFrame? = nil
local screenView: CFrame? = nil -- la station vue d'en haut
local deskView: CFrame? = nil -- face à l'écran du PC (aller et retour)
local screenFov: number? = nil -- champ du joueur avant l'ouverture du PC (rendu à la fermeture)
local controls: any = nil -- ControlModule du PlayerModule de Roblox (module du moteur sans type exporté)
local context: InputContext? = nil
local contextTried = false
local lastSeq = 0
local lastLit: boolean? = nil
local tab: "Map" | "Team" = "Map"
local teamSeen = false -- l'onglet Équipe a été ouvert dans cette session (pastille « Nouveau ! »)
local lastTeamSeq = 0
local moodText = ""
local zooming = false -- zoom d'achat sur la Carte en cours (1 s) : les appuis attendent

local function attr(name: string): any
	return player:GetAttribute(name)
end

local function reduced(): boolean
	return Feedback.VisualOptions().reducedMotion
end

local function cinematicsOff(): boolean
	return SettingsController.IsLoaded() and SettingsController.Get().cinematics == Settings.Enums.Cinematics.Off
end

local function ownFolder(): Instance?
	local root = Workspace:FindFirstChild(FOLDER_NAME)
	return if root then root:FindFirstChild(tostring(player.UserId)) else nil
end

local function pcAnchor(): BasePart?
	for _, instance in CollectionService:GetTagged(PC_TAG) do
		local owner = instance.Parent
		if instance:IsA("BasePart") and owner and owner.Name == tostring(player.UserId) then
			return instance
		end
	end
	return nil
end

-- ===== Contrôles du personnage (coupés pendant l'écran) =====

local function getControls(): any
	if controls ~= nil then
		return controls
	end
	local ok, result = pcall(function()
		local scripts = player:FindFirstChild("PlayerScripts")
		local module = if scripts then scripts:FindFirstChild("PlayerModule") else nil
		if module and module:IsA("ModuleScript") then
			local api = (require :: any)(module)
			if typeof(api) == "table" and typeof(api.GetControls) == "function" then
				return api:GetControls()
			end
		end
		return nil
	end)
	controls = if ok then result else nil
	return controls
end

local function setControls(on: boolean)
	local module = getControls()
	if module then
		pcall(function()
			if on then
				module:Enable()
			else
				module:Disable()
			end
		end)
	end
end

-- ===== Caméra =====

local function tweenCamera(info: TweenInfo, goal: CFrame)
	local camera = Workspace.CurrentCamera
	-- Seulement si la caméra est la nôtre (un seul propriétaire à la fois : Controllers/HandsOnCameraController).
	if
		camera == nil
		or camera.CameraType ~= Enum.CameraType.Scriptable
		or not HandsOnCameraController.Owns(CAMERA_OWNER)
	then
		return
	end
	local tween = TweenService:Create(camera, info, { CFrame = goal })
	tween:Play()
	tween.Completed:Wait()
	tween:Destroy()
end

local HIDE_STEP = "HandsOnPcHideCharacter"
local hiddenCharacter: Model? = nil -- personnage caché pour le joueur pendant la vue de l'écran
-- Valeur d'avant pour chaque pièce cachée : rendue telle quelle (dans la planque, la caméra du jeu cache déjà le
-- personnage en 1re personne et ne le recacherait pas si on le remettait à 0).
local hiddenBefore: { [Instance]: number } = {}

local function setLocalHidden(character: Model, hidden: boolean)
	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			if hidden then
				if hiddenBefore[item] == nil then
					hiddenBefore[item] = item.LocalTransparencyModifier
				end
				if item.LocalTransparencyModifier ~= 1 then
					item.LocalTransparencyModifier = 1
				end
			else
				item.LocalTransparencyModifier = hiddenBefore[item] or 0
			end
		end
	end
	if not hidden then
		table.clear(hiddenBefore)
	end
end

-- Le PC, le guichet, le râtelier et les deux bouts de la piste (nil : pas encore posés).
local function worldOf(): CartoonPc.World?
	local folder = ownFolder()
	local a = if folder then folder:GetAttribute("SlopeA") else nil
	local b = if folder then folder:GetAttribute("SlopeB") else nil
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then
		return nil
	end
	local function at(tag: string): Vector3?
		for _, instance in CollectionService:GetTagged(tag) do
			if instance:IsA("BasePart") and instance:IsDescendantOf(folder :: Instance) then
				return instance.Position
			end
		end
		return nil
	end
	return { a = a, b = b, counter = at(COUNTER_TAG), rack = at(RACK_TAG), pc = at(PC_TAG) }
end

-- La caméra s'approche de l'écran du PC, puis passe à la station vue d'en haut (`above`). Vrai si elle est à nous.
-- « Réduire les mouvements » : passage direct, sans approche.
local function takeCamera(above: CFrame, aboveFov: number): boolean
	local camera = Workspace.CurrentCamera
	local anchor = pcAnchor()
	if camera == nil or anchor == nil then
		return false
	end
	local back = camera.CFrame
	if not HandsOnCameraController.Take(CAMERA_OWNER) then
		return false -- caméra tenue par un autre (cinématique, geste d'essai) : l'écran ne s'ouvre pas
	end
	cameraBack = back
	cameraTaken = true
	-- Devant l'écran, du côté de la porte de la planque (l'ancre regarde la porte). Storyboard du 17/12 : un peu en
	-- recul, champ plus serré, la planque se voit autour de l'écran (Config PcView ; MET_Debug « HandsOnView »).
	local function tune(key: string): number
		return HandsOnCameraRules.Value(key, player:GetAttribute(HandsOnCameraRules.TuneAttribute(key)))
	end
	local view = CFrame.lookAt(
		(anchor.CFrame * CFrame.new(0, tune("PcUpStuds"), -tune("PcBackStuds"))).Position,
		anchor.Position
	)
	deskView = view
	screenView = above
	screenFov = screenFov or camera.FieldOfView
	-- Le joueur se tient entre la caméra et l'écran : son personnage est caché pour LUI seul tant que la caméra est à
	-- nous (rendu par giveCamera ; les autres joueurs le voient toujours).
	local character = player.Character
	if character then
		hiddenCharacter = character
		pcall(function()
			RunService:BindToRenderStep(HIDE_STEP, Enum.RenderPriority.Camera.Value + 2, function()
				if hiddenCharacter == character then
					setLocalHidden(character, true)
				end
			end)
		end)
	end
	if not reduced() then
		local closer = TweenService:Create(camera, CAM_IN, { FieldOfView = tune("PcFov") })
		closer:Play()
		tweenCamera(CAM_IN, view)
		closer:Cancel()
	end
	if not cameraTaken then
		return false -- fermé pendant l'approche
	end
	camera.CFrame, camera.FieldOfView = above, aboveFov
	return true
end

local function giveCamera()
	local camera = Workspace.CurrentCamera
	if not cameraTaken then
		return
	end
	cameraTaken = false
	local hidden = hiddenCharacter
	hiddenCharacter = nil
	pcall(function()
		RunService:UnbindFromRenderStep(HIDE_STEP)
	end)
	if hidden and hidden.Parent ~= nil then
		setLocalHidden(hidden, false)
	else
		table.clear(hiddenBefore)
	end
	local fov = screenFov
	screenFov = nil
	local desk = deskView
	if camera and desk and not reduced() and HandsOnCameraController.Owns(CAMERA_OWNER) then
		camera.CFrame = desk -- on ressort de l'écran, jamais un vol depuis le ciel
	end
	if camera and fov and HandsOnCameraController.Owns(CAMERA_OWNER) then
		TweenService:Create(camera, CAM_OUT, { FieldOfView = fov }):Play() -- le champ du joueur revient
	end
	if camera and cameraBack then
		tweenCamera(if reduced() then TweenInfo.new(0) else CAM_OUT, cameraBack) -- sans effet si la caméra n'est plus la nôtre
	end
	if camera and fov and HandsOnCameraController.Owns(CAMERA_OWNER) then
		camera.FieldOfView = fov
	end
	HandsOnCameraController.Release(CAMERA_OWNER) -- rend la caméra (Custom) seulement si nous la tenons encore
	cameraBack = nil
	screenView = nil
	deskView = nil
end

-- ===== Écran =====

local function label(parent: Instance, name: string, text: string, font: Font, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Text = text
	l.FontFace = font
	l.TextColor3 = color
	l.TextScaled = true
	l.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 18
	limit.MaxTextSize = 48
	limit.Parent = l
	return l
end

local function pickMood()
	local list = if attr(ATTR_LEA) == "Hired" then MOODS_HIRED else MOODS_WAITING
	local pick = list[math.random(1, #list)]
	if pick == moodText and #list > 1 then
		pick = list[(table.find(list, pick) :: number) % #list + 1]
	end
	moodText = pick
end

-- La fiche de Léa. UN seul bouton : l'embauche, puis le niveau suivant de son seul trait. Visible dès le début
-- (décision du créateur du 17/12) : « n / 20 clients servis » et bouton grisé tant qu'elle n'est pas achetable
-- (HandsOnRules.LeaCard ; le serveur seul décide de l'embauche).
local function leaState(): CartoonPc.Lea
	local lea = attr(ATTR_LEA)
	local hired = lea == "Hired"
	local price, level = attr(ATTR_LEA_PRICE), attr(ATTR_LEA_LEVEL)
	local selling = typeof(price) == "number"
	local card = HandsOnRules.LeaCard(attr(ATTR_SERVED), lea, selling)
	local locked = card.button == "Locked"
	return {
		hired = hired,
		locked = locked,
		selling = selling,
		afford = selling and attr(ATTR_LEA_AFFORD) == true,
		level = if hired and typeof(level) == "number" then level else 0,
		levels = LEA_LEVELS,
		count = if card.counter then `{card.served} / {card.goal} {TEXT.Served}` else nil,
		mood = moodText,
		-- Grisée : son prix se voit déjà (celui de la Config, affichage seulement).
		price = if selling
			then Format.MoneyExact(price)
			elseif locked then Format.MoneyExact(HandsOnStart.LeaHireCents)
			else "",
		button = if locked then TEXT.Hire elseif not selling then TEXT.Top elseif hired then TEXT.Train else TEXT.Hire,
		hint = if locked
			then TEXT.ServeFirst
			elseif not selling then ""
			elseif hired then TEXT.TrainHint
			else TEXT.HireHint,
	}
end

-- Ce que l'écran doit montrer, lu sur les attributs du serveur.
local function stateNow(): CartoonPc.State
	local offer, price = attr(ATTR_OFFER), attr(ATTR_PRICE)
	local selling = typeof(offer) == "string"
	local building = selling and HandsOnRules.ShopKind(offer) == "Building"
	local confirming = selling and step ~= "Choose"
	local shaping = confirming and step == "Shape" and offer == "GreenSlope"
	local bought: { [string]: boolean } = {}
	local list = attr(ATTR_BOUGHT)
	for _, id in string.split(if typeof(list) == "string" then list else "", ",") do
		bought[id] = true
	end
	local owned = {}
	for _, id in SLOPES do
		if if id == "GreenSlope" then offer ~= "GreenSlope" else bought[id] then
			table.insert(owned, id)
		end
	end
	local lea = attr(ATTR_LEA)
	local cents = attr(ATTR_CENTS)
	return {
		tab = tab,
		money = Format.Money(if typeof(cents) == "number" then cents else 0),
		offer = if selling then offer else nil,
		building = building,
		price = if typeof(price) ~= "number" then "" elseif price <= 0 then TEXT.Gift else Format.MoneyExact(price),
		afford = attr(ATTR_AFFORD) == true,
		advised = attr(ATTR_ADVISED) == "Map",
		confirming = confirming,
		title = if selling then TITLES[offer] or TEXT.Slope else "",
		hint = if selling then HINTS[offer] else nil,
		icon = if selling then OFFER_ICONS[offer] else nil,
		button = if building then TEXT.Buy else TEXT.Confirm,
		shape = if shaping then TEXT.ShapeOther else nil,
		owned = owned,
		soft = if offer == "GreenSlope" then shaping and pick == "Soft" else attr(ATTR_SHAPE) == "Soft",
		soon = if selling then nil else TEXT.Soon,
		badge = if lea == "Ready" and not teamSeen then TEXT.New else nil,
		teamOn = lea == "Ready" or lea == "Hired",
		lea = leaState(),
	}
end

local function refresh()
	local view = screen
	if view == nil or zooming or not cameraTaken then
		return
	end
	view.gui.Enabled = not scene
	view.Refresh(stateNow())
	if not scene then
		local wanted = view.Focus()
		if GuiService.SelectedObject ~= wanted then
			GuiService.SelectedObject = wanted
		end
	end
end

-- ===== Fermeture =====

local function setContext(on: boolean)
	local input = context
	if input and input.Enabled ~= on then
		input.Enabled = on
	end
end

local function close()
	if not open then
		return
	end
	open = false
	busy = false
	zooming = false
	skip = true -- une mini-cinématique en cours s'arrête là
	step = "Choose"
	setContext(false)
	local view = screen
	screen = nil
	if view then
		view.Destroy()
	end
	if GuiService.SelectedObject ~= nil then
		GuiService.SelectedObject = nil
	end
	Feedback.Play("UiBack")
	giveCamera()
	setControls(true)
	HandsOnPcController.OpenChanged:Fire(false)
end

-- ===== Mini-cinématique de l'ouverture de la piste (pièces simples provisoires) =====

local function hold(seconds: number)
	local untilAt = os.clock() + seconds
	while not skip and os.clock() < untilAt do
		task.wait()
	end
end

-- Sons du PC et de la piste (choisis par le créateur le 17/12) : demandés dès l'allumage de la boucle, pour être
-- chargés au premier usage ; pas chargés (modération) : les anciens sons restent.
local function warmSounds()
	if player:GetAttribute(ATTR_ON) == true then
		for _, key in { "HandsPcOn", "HandsMapPick", "Purchase", "HandsKaching", "HandsTreeFall", "HandsRibbonCut" } do
			Feedback.ToneReady(key, if key == "HandsMapPick" then "Interface" else "Effects")
		end
	end
end

local function prop(parent: Instance, name: string, size: Vector3, color: Color3, cframe: CFrame): Part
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
	p.Parent = parent
	return p
end

-- Forêt du décor (Models « Tree_<genre> » posés par la carte) ; nil si elle n'est pas là.
local function forestFolder(): Instance?
	local map = Workspace:FindFirstChild("MET_Map")
	return if map then map:FindFirstChild("Forest") else nil
end

-- Les sapins de la forêt les plus proches de `near`, de genres différents (au plus `count`). Lecture seule : ils
-- servent de modèles à des copies locales, le décor n'est pas touché.
local function nearFirs(near: Vector3, count: number): { Model }
	local forest = forestFolder()
	local found: { { model: Model, far: number } } = {}
	if forest then
		for _, child in forest:GetChildren() do
			if child:IsA("Model") and string.sub(child.Name, 1, 5) == "Tree_" then
				table.insert(found, { model = child, far = (child:GetPivot().Position - near).Magnitude })
			end
		end
	end
	table.sort(found, function(a, b): boolean
		return a.far < b.far
	end)
	local out: { Model } = {}
	local kinds: { [string]: boolean } = {}
	for _, item in found do
		if not kinds[item.model.Name] then
			kinds[item.model.Name] = true
			table.insert(out, item.model)
			if #out >= count then
				break
			end
		end
	end
	return out
end

-- Un sapin de la mini-cinématique, pied en `base`, haut de `height` studs : copie locale d'un vrai sapin du jeu
-- (ancrée, sans collision, sans étiquette), sinon un petit sapin simple.
local function sceneFir(stage: Instance, template: Model?, base: Vector3, height: number): Model
	if template then
		local ok, copy = pcall(function(): Instance
			return template:Clone()
		end)
		if ok and copy and copy:IsA("Model") then
			local model = copy :: Model
			local parts = 0
			for _, item in model:GetDescendants() do
				if item:IsA("BasePart") then
					parts += 1
					item.Anchored = true
					item.CanCollide = false
					item.CanQuery = false
					item.CanTouch = false
				elseif item:IsA("LuaSourceContainer") then
					item:Destroy()
				end
				for _, tag in item:GetTags() do
					item:RemoveTag(tag)
				end
			end
			for _, tag in model:GetTags() do
				model:RemoveTag(tag)
			end
			local _, size = model:GetBoundingBox()
			if parts > 0 and size.Y > 1 then
				pcall(function()
					model:ScaleTo(model:GetScale() * height / size.Y)
				end)
				local box, scaled = model:GetBoundingBox()
				local foot = box.Position - Vector3.new(0, scaled.Y / 2, 0)
				model:PivotTo(model:GetPivot() + (base - foot))
				model.Name = "Tree"
				model.Parent = stage
				return model
			end
			model:Destroy()
		end
	end
	local tree = Instance.new("Model")
	tree.Name = "Tree"
	local trunk =
		prop(tree, "Trunk", Vector3.new(0.8, 4, 0.8), Color3.fromHex("5A3D25"), CFrame.new(base + Vector3.new(0, 2, 0)))
	prop(tree, "Low", Vector3.new(3.6, 3.6, 3.6), Color3.fromHex("2E5E3A"), CFrame.new(base + Vector3.new(0, 5, 0)))
	prop(tree, "High", Vector3.new(2.4, 3, 2.4), Color3.fromHex("376E45"), CFrame.new(base + Vector3.new(0, 8, 0)))
	tree.PrimaryPart = trunk
	tree.Parent = stage
	return tree
end

local function playScene()
	local camera = Workspace.CurrentCamera
	local folder = ownFolder()
	-- Les deux bouts de la piste achetée : ceux de la verte A, ou ceux que le serveur pose pour les vertes B et C.
	local other = folder ~= nil and typeof(folder:GetAttribute("SceneTop")) == "Vector3"
	local top = if folder then folder:GetAttribute(if other then "SceneTop" else "SlopeA") else nil
	local bottom = if folder then folder:GetAttribute(if other then "SceneBottom" else "SlopeB") else nil
	if camera == nil or typeof(top) ~= "Vector3" or typeof(bottom) ~= "Vector3" then
		return
	end
	local flat = Vector3.new(top.X - bottom.X, 0, top.Z - bottom.Z)
	if flat.Magnitude < 1 or camera.CameraType ~= Enum.CameraType.Scriptable then
		return
	end
	local up = flat.Unit -- vers le haut de la piste
	local side = up:Cross(Vector3.yAxis)
	local stage = Instance.new("Folder")
	stage.Name = "HandsOnPcScene"
	stage.Parent = camera -- local à ce joueur, retiré à la fin quoi qu'il arrive
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	-- Le sol, pas la cime des sapins : la forêt du décor est ignorée par le rayon (caméra et objets posés au sol).
	local ignored: { Instance } = { stage, player.Character :: Instance }
	local forest = forestFolder()
	if forest then
		table.insert(ignored, forest)
	end
	params.FilterDescendantsInstances = ignored
	local function ground(at: Vector3): Vector3
		local hit = Workspace:Raycast(at + Vector3.new(0, 150, 0), Vector3.new(0, -400, 0), params)
		return if hit then hit.Position else at
	end
	local startedAt = os.clock()
	-- Journal des temps forts (captures du studio) : temps écoulé depuis le début de la cinématique.
	local function mark(what: string)
		print(string.format("[HandsOn] cinématique +%.1f s : %s", os.clock() - startedAt, what))
	end
	local ok, err = pcall(function()
		-- Tout se joue dans les 40 premiers studs de la piste, face à la caméra : le ruban au premier plan, les
		-- sapins derrière lui, les skieurs qui arrivent jusqu'au ruban.
		-- Plan large et haut (constat du 17/12 : le plan de la verte C était bouché au premier plan).
		local eye = ground(bottom - up * 28) + Vector3.new(0, 15, 0)
		local target = ground(bottom + up * 18) + Vector3.new(0, 4, 0)
		local ribbonAt = ground(bottom + up * 3) + Vector3.new(0, 4, 0)
		local across = CFrame.lookAt(ribbonAt, ribbonAt + up)
		local red = Color3.fromHex("C8372D")
		local left = prop(stage, "RibbonL", Vector3.new(11, 1.6, 0.2), red, across * CFrame.new(-5.5, 0, 0))
		local right = prop(stage, "RibbonR", Vector3.new(11, 1.6, 0.2), red, across * CFrame.new(5.5, 0, 0))
		-- Ciseaux : deux grandes lames ouvertes au-dessus du ruban (côté caméra), qui descendent puis se ferment.
		local steel = Color3.fromHex("C9CED3")
		local function blade(angle: number, height: number): CFrame
			return across * CFrame.new(0, height, 0.4) * CFrame.Angles(0, 0, math.rad(angle))
		end
		local bladeA = prop(stage, "BladeA", Vector3.new(0.7, 7, 0.15), steel, blade(32, 5))
		local bladeB = prop(stage, "BladeB", Vector3.new(0.7, 7, 0.15), steel, blade(-32, 5))
		mark("début, la caméra part vers le bas de la piste (ruban en place)")
		if other then
			-- Vertes B et C (constat du 17/12 : en venant du PC, la caméra traversait les sapins de la scène) : coupe
			-- franche derrière le point de vue, du côté opposé aux sapins, puis courte avancée. Rien ne croise l'objectif.
			camera.CFrame = CFrame.lookAt(ground(bottom - up * 42) + Vector3.new(0, 19, 0), target)
		end
		tweenCamera(CAM_SCENE, CFrame.lookAt(eye, target))

		-- Les sapins tombent : chute qui accélère (Quad In), un par un, vers les bords. De VRAIS sapins du jeu (copies
		-- locales, réduites, des sapins de la forêt les plus proches) ; aucun chargé : petits sapins simples. Tous au
		-- bord de la piste, au-delà du ruban : rien ne passe devant l'objectif.
		if Feedback.ToneReady("HandsTreeFall") then
			Feedback.PlayTone("HandsTreeFall")
		end
		local fall = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local firs = nearFirs(bottom, 3)
		mark(`sapins de la scène : {#firs} modèle(s) de la forêt (0 = petits sapins simples)`)
		for i = 1, 6 do
			local way = if i % 2 == 0 then 1 else -1
			local base = ground(bottom + up * (12 + i * 5) + side * way * (8 + i * 1.2))
			local tree = sceneFir(stage, firs[(i - 1) % math.max(#firs, 1) + 1], base, 15 + (i % 3) * 3)
			task.delay((i - 1) * 0.1, function()
				if tree.Parent == nil then
					return
				end
				-- Bascule autour du pied, vers le bord de la piste.
				local pivot = CFrame.new(base)
				local value = Instance.new("NumberValue")
				local start = tree:GetPivot()
				value.Changed:Connect(function(angle)
					if tree.Parent then
						tree:PivotTo(pivot * CFrame.fromAxisAngle(up, way * angle) * pivot:Inverse() * start)
					end
				end)
				local tween = TweenService:Create(value, fall, { Value = math.rad(88) })
				tween:Play()
				tween.Completed:Wait()
				value:Destroy()
				for _, piece in tree:GetDescendants() do
					if piece:IsA("BasePart") then
						TweenService:Create(piece, TweenInfo.new(0.3), { Transparency = 1 }):Play()
					end
				end
			end)
		end
		mark("les sapins tombent (jusqu'à +1,6 s)")
		hold(1.6 - (os.clock() - startedAt))

		-- Les ciseaux descendent sur le ruban et le coupent.
		mark("les ciseaux descendent sur le ruban")
		local lower = TweenInfo.new(0.22, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
		TweenService:Create(bladeA, lower, { CFrame = blade(32, 1.5) }):Play()
		TweenService:Create(bladeB, lower, { CFrame = blade(-32, 1.5) }):Play()
		hold(0.26)
		local snip = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(bladeA, snip, { CFrame = blade(5, 1.5) }):Play()
		TweenService:Create(bladeB, snip, { CFrame = blade(-5, 1.5) }):Play()
		if Feedback.ToneReady("HandsRibbonCut") then
			Feedback.PlayTone("HandsRibbonCut")
		end
		hold(0.14)
		mark("le ruban est coupé")
		Feedback.Play("StationOpen")
		local drop = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(left, drop, {
			CFrame = across * CFrame.new(-10, -3, 0) * CFrame.Angles(0, 0, math.rad(70)),
			Transparency = 1,
		}):Play()
		TweenService:Create(right, drop, {
			CFrame = across * CFrame.new(10, -3, 0) * CFrame.Angles(0, 0, math.rad(-70)),
			Transparency = 1,
		}):Play()
		TweenService:Create(bladeA, drop, { CFrame = blade(5, 6), Transparency = 1 }):Play()
		TweenService:Create(bladeB, drop, { CFrame = blade(-5, 6), Transparency = 1 }):Play()
		hold(2.2 - (os.clock() - startedAt))

		-- Les premiers skieurs descendent, en décalé, jusqu'à l'endroit du ruban : de vrais personnages R15 des
		-- visiteurs, skis aux pieds (règle du créateur) ; silhouette simple seulement si aucun gabarit n'est prêt.
		mark("les 3 skieurs descendent (jusqu'à +3,7 s)")
		local glide = TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		local colors = { "D9483B", "2F6FB5", "E8B840" }
		local rigCount = if R15Rig.Ready() then R15Rig.Count() else 0
		-- Storyboard du 17/12 : le 1er skieur est le dernier client servi, posé par le serveur au même endroit et au même
		-- moment (attribut SceneSkier du dossier) : le 1er skieur d'ici n'est alors pas montré (aucun double).
		local served = other and folder ~= nil and folder:GetAttribute("SceneSkier") == true
		if served then
			mark("1er skieur : le dernier client servi (posé par le serveur)")
		end
		for i, hex in colors do
			if i == 1 and served then
				continue
			end
			local fromGround = ground(bottom + up * (38 + i * 4) + side * (i - 2) * 3)
			local toGround = ground(bottom + up * (9 - i * 2) + side * (i - 2) * 5)
			local rig = if rigCount > 0 then R15Rig.New((i * 3 - 1) % rigCount + 1) else nil
			if rig then
				local r15 = rig
				R15Rig.Place(r15, CFrame.lookAt(toGround, toGround - up), true)
				local goalRoot = r15.root.CFrame
				R15Rig.Place(r15, CFrame.lookAt(fromGround, toGround), true)
				r15.holder.Parent = stage
				R15Rig.Play(r15, "Ski", 1)
				task.delay((i - 1) * 0.15, function()
					if r15.holder.Parent then
						TweenService:Create(r15.root, glide, { CFrame = goalRoot }):Play()
					end
				end)
				continue
			end
			local lift = Vector3.new(0, 3, 0)
			local from = fromGround + lift
			local to = toGround + lift
			local skier = prop(stage, "Skier", Vector3.new(2.4, 5, 1.6), Color3.fromHex(hex), CFrame.lookAt(from, to))
			local head = prop(
				skier,
				"Head",
				Vector3.new(1.8, 1.8, 1.8),
				Color3.fromHex("F2D3B1"),
				skier.CFrame * CFrame.new(0, 3.3, 0)
			)
			head.Shape = Enum.PartType.Ball
			local goal = CFrame.lookAt(to, to - up)
			task.delay((i - 1) * 0.15, function()
				if skier.Parent then
					TweenService:Create(skier, glide, { CFrame = goal }):Play()
					TweenService:Create(head, glide, { CFrame = goal * CFrame.new(0, 3.3, 0) }):Play()
				end
			end)
		end
		hold(3.9 - (os.clock() - startedAt))
		mark(if skip then "passée d'un appui" else "fin, retour à l'écran du PC")
	end)
	stage:Destroy()
	if not ok then
		warn(`[HandsOnPc] mini-cinématique en erreur : {err}`)
	end
	-- Retour à l'écran du PC.
	if screenView and camera.CameraType == Enum.CameraType.Scriptable then
		tweenCamera(if skip then CAM_OUT else CAM_SCENE, screenView)
	end
end

local function joyOn(): boolean
	return HandsOnStart.BuyJoy or player:GetAttribute(ATTR_JOY) == true
end

-- Repères des râteliers de ce joueur.
local function rackAnchors(): { BasePart }
	local list: { BasePart } = {}
	local folder = ownFolder()
	for _, instance in CollectionService:GetTagged(RACK_TAG) do
		if folder and instance:IsA("BasePart") and instance:IsDescendantOf(folder) then
			table.insert(list, instance)
		end
	end
	return list
end

-- Achat de la Location réussi : la caméra descend 1 s sur le râtelier, puis remonte. Les appuis attendent (zooming).
-- « Réduire les mouvements » : rien de tout cela. `sound` : joué ici au moment du rebond (fête allumée), une fois.
local function playZoom(view: CartoonPc.Handle, sound: (() -> ())?)
	local above, world = screenView, worldOf()
	local spot = if world then world.rack else nil
	if above == nil or spot == nil then
		if sound then
			sound()
		end
		return
	end
	view.ShowLabels(false)
	if sound then
		local racks = BuyJoy.Racks(rackAnchors())
		local newest = racks[#racks]
		tweenCamera(CAM_JOY, if newest then BuyJoy.Eye(above, newest) else CartoonPc.Near(above, spot))
		sound()
		if screen == view and newest then
			BuyJoy.Play({ newest })
		end
	else
		tweenCamera(CAM_SCENE, CartoonPc.Near(above, spot))
	end
	if screen == view then
		task.wait(ZOOM_HOLD)
	end
	if screen == view then
		tweenCamera(CAM_SCENE, above)
		view.ShowLabels(true)
	end
end

-- Son d'un achat du PC : « ka-ching » pour les gros (à partir du prix de Léa, HandsOnRules.Kaching), sinon le son
-- d'achat habituel. Un seul son par achat ; ka-ching pas encore chargé (modération) : le son habituel.
local function buySound(price: unknown): string
	return if HandsOnRules.Kaching(price) and Feedback.ToneReady("HandsKaching") then "HandsKaching" else "Purchase"
end

local pendingTeamPrice: number? = nil -- prix affiché au moment de l'appui sur le bouton de Léa

-- Achat réussi (compteur du serveur) : son, vibration, puis ce qui le montre : la mini-cinématique pour une piste,
-- le zoom de la Carte pour un achat de la Location (si les mouvements sont permis).
local function onBought()
	local seq = attr(ATTR_BUY_SEQ)
	if typeof(seq) ~= "number" then
		lastSeq = 0
		return
	end
	local fresh = seq > lastSeq
	lastSeq = seq
	if not fresh then
		return
	end
	busy = false
	step = "Choose"
	local tone = buySound(HandsOnRules.ShopPrice(attr(ATTR_BUY_ITEM)))
	local function sound()
		Feedback.Play("Purchase", { sound = tone })
	end
	local view = screen
	local building = HandsOnRules.ShopKind(attr(ATTR_BUY_ITEM)) == "Building"
	local zoom = building and open and view ~= nil and cameraTaken and not zooming and not reduced()
	local joy = zoom and joyOn()
	if not joy then
		sound()
	end
	if building then
		if zoom and view then
			zooming = true
			task.spawn(function()
				playZoom(view, if joy then sound else nil)
				zooming = false
				refresh()
			end)
		else
			refresh()
		end
		return
	end
	if HandsOnStart.SlopeScene and open and cameraTaken and not scene and not reduced() and not cinematicsOff() then
		scene = true
		skip = false
		refresh()
		task.spawn(function()
			playScene()
			scene = false
			skip = false
			if open then
				refresh()
			else
				giveCamera()
			end
		end)
	else
		refresh()
	end
end

-- ===== Appuis =====

local function pressed(): boolean
	local now = os.clock()
	if now - lastPressAt < PRESS_GAP then
		return false
	end
	lastPressAt = now
	return true
end

-- Change d'onglet (L1 / R1, Q, ou un appui sur l'onglet).
local function setTab(wanted: ("Map" | "Team")?)
	if not open or scene or busy or zooming then
		return
	end
	local after: "Map" | "Team" = wanted or (if tab == "Map" then "Team" else "Map")
	if after == tab then
		return
	end
	tab = after
	step = "Choose"
	if tab == "Team" then
		teamSeen = true
		pickMood()
	end
	Feedback.Play("UiConfirm")
	refresh()
end

-- Le seul bouton de la carte de Léa : l'intention part au serveur (poste et trait seulement, aucun prix), qui décide.
local function teamAct()
	local price = attr(ATTR_LEA_PRICE)
	if typeof(price) ~= "number" then
		if attr(ATTR_LEA) == "Locked" then
			Feedback.Play("Refuse") -- pas encore achetable : bouton grisé
		end
		return
	end
	if attr(ATTR_LEA_AFFORD) ~= true then
		Feedback.Play("Refuse") -- prix grisé : refus, sans message
		return
	end
	busy = true
	pendingTeamPrice = price
	local seqBefore = lastTeamSeq
	if attr(ATTR_LEA) == "Hired" then
		Net.FireServer(Network.Names.PostTrain, LEA_POST, LEA_TRAIT)
	else
		Net.FireServer(Network.Names.PostHire, LEA_POST)
	end
	task.delay(BUY_WAIT, function()
		if busy and lastTeamSeq == seqBefore then
			busy = false
			if open then
				Feedback.Play("Refuse")
				refresh()
			end
		end
	end)
end

-- Choisir puis valider (Croix, Carré, E, Entrée, ou les boutons).
local function act(target: string?)
	if not open or not pressed() then
		return
	end
	if scene then
		skip = true -- mini-cinématique : un appui la passe
		return
	end
	if busy or zooming then
		return
	end
	if tab == "Team" then
		teamAct()
		return
	end
	if typeof(attr(ATTR_OFFER)) ~= "string" then
		-- Plus rien à vendre sur la Carte : l'appui mène à l'Équipe si elle existe, sinon il sort.
		local lea = attr(ATTR_LEA)
		if lea == "Ready" or lea == "Hired" then
			setTab("Team")
		else
			close()
		end
		return
	end
	if target == "Slope" and step ~= "Choose" then
		return
	end
	-- Étape « Forme » : le bouton « Autre forme » (ou L1 / R1 / Q) passe d'une forme à l'autre, sans rien envoyer.
	if target == "Shape" then
		if step == "Shape" then
			pick = HandsOnShapes.Other(pick)
			Feedback.Play("UiConfirm", { sound = "HandsMapPick" })
			refresh()
		end
		return
	end
	if attr(ATTR_AFFORD) ~= true then
		Feedback.Play("Refuse") -- prix grisé : refus, sans message
		return
	end
	local withShape = attr(ATTR_SHAPES) == true and attr(ATTR_OFFER) == "GreenSlope"
	local after = MapSketchRules.NextStep(step, withShape)
	if after ~= nil then
		step = after
		if after == "Shape" then
			pick = HandsOnShapes.Default -- toujours le tracé actuel d'abord
		end
		Feedback.Play("UiConfirm", { sound = "HandsMapPick" })
		refresh()
		return
	end
	-- Dernière étape : l'intention part au serveur (aucune donnée), qui décide.
	busy = true
	local seqBefore = lastSeq
	if step == "Shape" then
		-- La forme d'abord (un identifiant de la liste fermée, rien d'autre) ; l'appui d'achat part quand le serveur
		-- l'a retenue. Sans réponse : rien n'est acheté, l'écran se débloque (BUY_WAIT).
		local wanted = pick
		Net.FireServer(Network.Names.HandsOnShape, wanted)
		task.spawn(function()
			local deadline = os.clock() + SHAPE_WAIT
			while attr(ATTR_SHAPE_PICK) ~= wanted and os.clock() < deadline do
				task.wait(0.05)
			end
			if busy and lastSeq == seqBefore and attr(ATTR_SHAPE_PICK) == wanted then
				Net.FireServer(Network.Names.CounterServe, "Tickets")
			end
		end)
	else
		Net.FireServer(Network.Names.CounterServe, "Tickets")
	end
	task.delay(BUY_WAIT, function()
		if busy and lastSeq == seqBefore then
			busy = false
			if open then
				Feedback.Play("Refuse")
				refresh()
			end
		end
	end)
end

-- Rond, X ou Retour arrière : une étape en arrière, puis la sortie.
local function back()
	if not open or not pressed() then
		return
	end
	if scene then
		skip = true
		return
	end
	if busy or zooming then
		return
	end
	if step ~= "Choose" then
		step = "Choose"
		Feedback.Play("UiBack")
		refresh()
		return
	end
	close()
end

local BINDINGS: { [string]: { string } } = {
	-- Comme les menus du jeu (Config/InputActions : Croix / Entrée valident, Rond / X / Retour arrière reviennent) ;
	-- Carré et E en plus : c'est le bouton « agir » du monde, celui qui vient d'ouvrir l'écran.
	Act = { "ButtonA", "ButtonX", "E", "Return" },
	Back = { "ButtonB", "X", "Backspace" },
	Tab = { "ButtonL1", "ButtonR1", "Q" },
}

local function buildContext()
	if contextTried then
		return
	end
	contextTried = true
	local ok, err = pcall(function()
		local made = Instance.new("InputContext")
		made.Name = CONTEXT_NAME
		made.Priority = CONTEXT_PRIORITY
		made.Sink = true
		made.Enabled = false
		for name, keys in BINDINGS do
			local action = Instance.new("InputAction")
			action.Name = `HandsOnPc{name}`
			action.Type = Enum.InputActionType.Bool
			for index, keyName in keys do
				local binding = Instance.new("InputBinding")
				binding.Name = `{name}_{index}`
				binding.KeyCode = (Enum.KeyCode :: any)[keyName] -- `any` : énumération indexée par son nom
				binding.Parent = action
			end
			action.Parent = made
			action.Pressed:Connect(function()
				if name == "Act" then
					act(nil)
				elseif name == "Tab" then
					if step == "Shape" and tab == "Map" then
						act("Shape")
					elseif pressed() then
						setTab(nil)
					end
				else
					back()
				end
			end)
		end
		made.Parent = ReplicatedStorage:FindFirstChild(InputActions.FolderName) or script
		context = made
	end)
	if not ok then
		warn(`[HandsOnPc] contexte d'entrées non créé : {err} (boutons à l'écran seulement)`)
	end
end

-- ===== API =====

function HandsOnPcController.IsOpen(): boolean
	return open
end

function HandsOnPcController.Open()
	if open or attr(ATTR_ON) ~= true or attr(ATTR_PC) ~= true then
		return
	end
	local world = worldOf()
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if world == nil or playerGui == nil then
		return
	end
	local above, aboveFov = CartoonPc.View(world.a, world.b)
	local view = CartoonPc.Open(playerGui, world, above, {
		offer = function()
			act("Slope")
		end,
		buy = function()
			act(nil)
		end,
		shape = function()
			act("Shape")
		end,
		map = function()
			if pressed() then
				setTab("Map")
			end
		end,
		team = function()
			if pressed() then
				setTab("Team")
			end
		end,
		teamAct = function()
			act(nil)
		end,
		leave = function()
			if pressed() and not scene and not busy and not zooming then
				close()
			end
		end,
	})
	open = true
	screen = view
	step = "Choose"
	busy = false
	-- Toujours la Carte d'abord (test Studio du 17/12 : ouvert sur l'Équipe, « Nouveau ! » n'était jamais vu).
	tab = "Map"
	pickMood()
	lastPressAt = os.clock() -- l'appui qui ouvre ne choisit pas
	view.gui.Enabled = false
	setControls(false)
	buildContext()
	setContext(true)
	Feedback.Play("UiConfirm")
	HandsOnPcController.OpenChanged:Fire(true)
	task.spawn(function()
		local taken = takeCamera(above, aboveFov)
		if screen ~= view then
			return
		elseif taken then
			refresh()
		else
			close() -- pas de caméra : pas de station à montrer
		end
	end)
end

-- ===== Léa =====

-- Achat d'équipe réussi (HandsOnTeamSeq) : son, nouvelle phrase ; à l'embauche, la caméra va voir Léa à son guichet
-- (« chaque achat au PC se voit en ville »), puis revient à l'écran. Passable ; pas de mouvement si réduit.
local function onTeam()
	local seq = attr(ATTR_TEAM_SEQ)
	if typeof(seq) ~= "number" then
		lastTeamSeq = 0
		return
	end
	local fresh = seq > lastTeamSeq
	lastTeamSeq = seq
	if not fresh then
		return
	end
	busy = false
	local hiredNow = attr(ATTR_LEA) == "Hired" and attr(ATTR_LEA_LEVEL) == 0
	Feedback.Play("Purchase", { sound = buySound(if hiredNow then HandsOnStart.LeaHireCents else pendingTeamPrice) })
	pendingTeamPrice = nil
	pickMood()
	local counter, stand = CollectionService:GetTagged(COUNTER_TAG)[1], CollectionService:GetTagged(STAND_TAG)[1]
	local view = screenView
	if
		hiredNow
		and open
		and cameraTaken
		and view
		and not scene
		and not reduced()
		and not cinematicsOff()
		and counter
		and stand
		and counter:IsA("BasePart")
		and stand:IsA("BasePart")
	then
		scene = true
		skip = false
		refresh()
		task.spawn(function()
			-- Du côté des clients, face à la fenêtre du guichet.
			local away = (stand.Position - counter.Position) * Vector3.new(1, 0, 1)
			local dir = if away.Magnitude > 0.1 then away.Unit else Vector3.zAxis
			local from = stand.Position + dir * 5 + Vector3.new(0, 2.5, 0)
			print("[HandsOn] embauche : la caméra va voir Léa au guichet")
			tweenCamera(CAM_SCENE, CFrame.lookAt(from, (counter.Position + stand.Position) / 2))
			-- Pas de 2e son : le « ka-ching » de l'achat suffit (Play du studio du 17/12 : 3 sons à la suite).
			local untilAt = os.clock() + 1.6
			while not skip and os.clock() < untilAt do
				task.wait()
			end
			tweenCamera(CAM_OUT, view)
			scene = false
			skip = false
			if open then
				refresh()
			else
				giveCamera()
			end
		end)
		return
	end
	refresh()
end

-- « Léa veut travailler ici ! » : une ligne, une fois (HandsOnLeaSeq), en haut de l'écran ; fondu seulement.
local lastLeaSeq = 0
local function onUnlocked()
	local seq = attr(ATTR_LEA_SEQ)
	if typeof(seq) ~= "number" then
		lastLeaSeq = 0
		return
	end
	local fresh = seq > lastLeaSeq
	lastLeaSeq = seq
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if not fresh or playerGui == nil or open then
		return -- écran du PC ouvert : la pastille « Nouveau ! » de son onglet suffit
	end
	print("[HandsOn] Léa débloquée : annonce à l'écran")
	Feedback.Play("PadReady")
	local gui = Instance.new("ScreenGui")
	gui.Name = "HandsOnLeaUnlocked"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.DisplayOrder = 55
	local line = label(gui, "Line", TEXT.Unlocked, CartoonKit.Title, CartoonKit.Ink)
	line.AnchorPoint = Vector2.new(0.5, 0)
	line.Position = UDim2.fromScale(0.5, 0.16)
	line.Size = UDim2.fromScale(0.5, 0.09)
	line.BackgroundColor3 = CartoonKit.Paper
	line.BackgroundTransparency = 1
	line.TextTransparency = 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.3, 0)
	corner.Parent = line
	gui.Parent = playerGui
	local fadeIn = TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	local fadeOut = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(line, fadeIn, { TextTransparency = 0, BackgroundTransparency = 0.05 }):Play()
	task.delay(4, function()
		local out = TweenService:Create(line, fadeOut, { TextTransparency = 1, BackgroundTransparency = 1 })
		out:Play()
		out.Completed:Wait()
		gui:Destroy()
	end)
end

function HandsOnPcController.Init() end

function HandsOnPcController.Start()
	player:GetAttributeChangedSignal(ATTR_BUY_SEQ):Connect(onBought)
	player:GetAttributeChangedSignal(ATTR_TEAM_SEQ):Connect(onTeam)
	player:GetAttributeChangedSignal(ATTR_LEA_SEQ):Connect(onUnlocked)
	for _, name in
		{
			ATTR_OFFER,
			ATTR_PRICE,
			ATTR_AFFORD,
			ATTR_LEA,
			ATTR_SERVED,
			ATTR_LEA_LEVEL,
			ATTR_LEA_PRICE,
			ATTR_LEA_AFFORD,
			ATTR_BOUGHT,
			ATTR_ADVISED,
			ATTR_SHAPES,
			ATTR_SHAPE,
			ATTR_CENTS,
		}
	do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	player:GetAttributeChangedSignal(ATTR_PC):Connect(function()
		local lit = attr(ATTR_PC) == true
		if lit and lastLit == false then
			Feedback.Play("PadReady", { sound = "HandsPcOn" }) -- allumage (ancien ding en repli)
		end
		lastLit = if attr(ATTR_PC) == nil then nil else lit
		if not lit then
			close()
		end
	end)
	-- Boucle éteinte ou personnage réapparu : l'écran se ferme, la caméra et les contrôles sont rendus.
	player:GetAttributeChangedSignal(ATTR_ON):Connect(warmSounds)
	warmSounds()
	player:GetAttributeChangedSignal(ATTR_ON):Connect(function()
		if attr(ATTR_ON) ~= true then
			close()
		end
	end)
	player.CharacterAdded:Connect(close)
end

return HandsOnPcController
