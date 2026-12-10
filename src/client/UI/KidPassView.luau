--!strict
-- KidPassView : carte du forfait de l'enfant vue de près (« Voir son forfait ») : petite carte de forfait journée tenue de travers par une moufle, prénom, photo stylisée vide, « La station de {joueur} », date du jour ; et l'invite du bas de l'écran quand l'invite flottante ne tient pas. Propriétaire : ui-ux (reprise de la vue minimale du Lead, 2026-12-10).
-- Spécification : docs/ui/FORFAIT_ENFANT.md. Règles pures : UI/KidPassCardRules (tests/unit/KidPassCard.spec).
-- Contrat : Types/KidPass (données, interface attendue), INCHANGÉ. Branché par Controllers/KidPassController (Lead).
--
-- Règles :
-- - Affichage seulement : aucune intention envoyée, aucune donnée de jeu (tout est local, rien n'est sauvegardé).
-- - Charte « Carnet d'Émile » (DEC-076) : carte crème cerclée de laiton, bande orange (veste de l'enfant), encre ;
--   jamais de logo ni de nom de station réelle (DEC-050) : flocon générique, « La station de {DisplayName} ».
-- - Fermeture : Rond (ButtonB), Échap (et le menu de Roblox qui s'ouvre), Retour arrière, Croix sur la carte choisie,
--   2e appui sur Carré / E (KidPassController), toucher ou cliquer la carte ou le voile, ou ViewMaxSeconds (contrôleur).
-- - Manette d'abord : la carte est choisie à l'ouverture (GuiService.SelectedObject, sans contour : seul objet) ; les
--   boutons de la manette vont donc à l'interface, Rond ne fait pas venir la motoneige ; la sélection précédente est
--   rendue à la fermeture. Souris : Modal (curseur libéré). Aide de touche selon UserInputService.PreferredInput.
-- - Mouvement (skill motion-design, matière papier) : entrée 0,3 s (monte de 40 px en se redressant de -12° à -4°,
--   Quint / Back Out, échelle 0,92 -> 1), aide qui suit 0,1 s après ; une seule couche ambiante : la main de l'enfant
--   bouge à peine (±0,8°, Sine). Sortie 0,14 s vers le bas (Quad In). « Réduire les mouvements » : carte posée sans
--   mouvement, voile en fondu ≤ 0,15 s.
-- - Invite du bas (WorldPrompt.IsScreen("KidPass")) : même texte que l'invite flottante (WorldPrompt.Get), toucher =
--   WorldPrompt.Press ; cachée pendant que la carte est ouverte.
-- - Lisible à 2-3 m : dessinée en pixels de référence 1280 × 720 (Components.scaledScreen + Taille de l'interface),
--   textes ≥ 18 px de référence, tailles fixes (pas de TextScaled sous UIScale).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local KidPassTypes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Types"):WaitForChild("KidPass"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local KidPassCardRules = require(script.Parent:WaitForChild("KidPassCardRules"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local WorldPrompt = require(script.Parent:WaitForChild("WorldPrompt"))
local WorldPromptRules = require(script.Parent:WaitForChild("WorldPromptRules"))

local K = CarnetTheme.Colors
local B = CarnetTheme.Board
local F = CarnetTheme.Fonts
local R = KidPassCardRules
local S = Strings.KidPass
local make = Components.make

local OWNER = "KidPass" -- propriétaire de l'invite (UI/WorldPrompt), même nom que KidPassController
local DISPLAY_ORDER = 14
local PROMPT_ORDER = 12
local CARD = Vector2.new(440, 290) -- pixels de référence
local BASE = UDim2.fromScale(0.5, 0.44)
local HINT_GAP = 46 -- px de référence entre le bas de la carte et l'aide
-- Couleurs de l'enfant (fiche du forfait, §3.1-3.2) : pochette orange comme la veste, moufle bleu nuit comme le
-- pantalon. Encre sur l'orange : 5,2:1 (formule WCAG, calculé, non mesuré en jeu).
local ORANGE = Color3.fromHex("F2701D")
local ORANGE_DARK = Color3.fromHex("C9560F")
local MITTEN = Color3.fromHex("22304F")
local MITTEN_LIGHT = Color3.fromHex("3A4E7E")
local PHOTO_SKY = Color3.fromHex("D7E3EC") -- fond de la photo : ciel pâle
local SILHOUETTE = Color3.fromHex("8C9DB0")
local VEIL = Color3.fromHex("1A140E")

local KidPassView = {}

type CardView = {
	gui: ScreenGui,
	veil: TextButton,
	holder: Frame,
	pop: UIScale,
	card: TextButton,
	name: TextLabel,
	station: TextLabel,
	dateCaption: TextLabel,
	date: TextLabel,
	barcode: Frame,
	hint: Frame,
	hintIcon: ImageLabel,
	hintText: TextLabel,
}

type PromptView = {
	gui: ScreenGui,
	button: TextButton,
	pop: UIScale,
	title: TextLabel,
	icon: ImageLabel,
	verb: TextLabel,
}

local player = Players.LocalPlayer
local view: CardView? = nil
local promptView: PromptView? = nil
local isOpen = false
local closeHandler: (() -> ())? = nil
local openToken = 0
local tweens: { Tween } = {}
local inputConnection: RBXScriptConnection? = nil
local previousSelection: GuiObject? = nil
local promptShown = false

-- ===== Outils =====

local function corner(parent: Instance, pixels: number)
	make("UICorner", { CornerRadius = UDim.new(0, pixels) }, parent)
end

local function round(parent: Instance)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, parent)
end

local function text(parent: Instance, props: { [string]: any }): TextLabel
	local label = make("TextLabel", {
		BackgroundTransparency = 1,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextScaled = false,
		Text = "",
	}, parent) :: TextLabel
	for key, value in props do
		(label :: any)[key] = value
	end
	return label
end

local function device(): KidPassCardRules.Device
	local ok, value = pcall(function(): any
		return (UserInputService :: any).PreferredInput
	end)
	if ok and typeof(value) == "EnumItem" then
		return WorldPromptRules.Device(value.Name) :: any
	end
	local last = UserInputService:GetLastInputType()
	if string.find(last.Name, "Gamepad") then
		return "Gamepad"
	elseif last == Enum.UserInputType.Touch then
		return "Touch"
	end
	return "KeyboardMouse"
end

-- Réglage « Taille de l'interface » (UI/SettingsScreen, déjà chargé par MenuController) ; 1 s'il manque.
local function uiPreference(): number
	local ok, value = pcall(function(): any
		local module = script.Parent:FindFirstChild("SettingsScreen")
		if module == nil or not module:IsA("ModuleScript") then
			return 1
		end
		return (require :: any)(module).GetUiScalePreference()
	end)
	return if ok and typeof(value) == "number" and value == value then value else 1
end

local function stopTweens()
	for _, tween in tweens do
		tween:Cancel()
	end
	table.clear(tweens)
end

local function play(
	instance: Instance,
	seconds: number,
	style: Enum.EasingStyle,
	direction: Enum.EasingDirection,
	goal: { [string]: any },
	delay: number?
): Tween
	local tween = TweenService:Create(instance, TweenInfo.new(seconds, style, direction, 0, false, delay or 0), goal)
	table.insert(tweens, tween)
	tween:Play()
	return tween
end

-- ===== Construction de la carte =====

local function buildPhoto(card: Instance)
	-- Photo stylisée VIDE : ciel pâle et silhouette d'enfant au bonnet (aucun visage, aucune vraie photo).
	local photo = make("Frame", {
		Name = "Photo",
		Position = UDim2.fromOffset(20, 74),
		Size = UDim2.fromOffset(100, 124),
		BackgroundColor3 = PHOTO_SKY,
		BorderSizePixel = 0,
	}, card) :: Frame
	corner(photo, 6)
	Components.stroke(photo, K.PaperEdge, 2, "Edge")
	local bust = make("Frame", {
		Name = "Shoulders",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(78, 42),
		BackgroundColor3 = SILHOUETTE,
		BorderSizePixel = 0,
	}, photo) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0.45, 0) }, bust)
	make("Frame", { -- bas plat (pas de découpe : la carte tournée ne découpe pas ses enfants)
		Name = "Flat",
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromScale(1, 0.5),
		BackgroundColor3 = SILHOUETTE,
		BorderSizePixel = 0,
	}, bust)
	local head = make("Frame", {
		Name = "Head",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 36),
		Size = UDim2.fromOffset(42, 42),
		BackgroundColor3 = SILHOUETTE,
		BorderSizePixel = 0,
	}, photo) :: Frame
	round(head)
	local hat = make("Frame", {
		Name = "Hat",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 28),
		Size = UDim2.fromOffset(46, 26),
		BackgroundColor3 = ORANGE,
		BorderSizePixel = 0,
	}, photo) :: Frame
	round(hat)
	make("Frame", {
		Name = "HatBand",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 46),
		Size = UDim2.fromOffset(48, 7),
		BackgroundColor3 = ORANGE_DARK,
		BorderSizePixel = 0,
	}, photo)
	local pompom = make("Frame", {
		Name = "Pompom",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 18),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = K.PaperLight,
		BorderSizePixel = 0,
	}, photo) :: Frame
	round(pompom)
end

-- Moufle de l'enfant qui tient la carte (coin bas gauche) : manche orange et paume derrière la carte, pouce devant.
local function buildMitten(holder: Instance)
	local sleeve = make("Frame", {
		Name = "Sleeve",
		Position = UDim2.fromOffset(-34, CARD.Y + 6),
		Size = UDim2.fromOffset(90, 34),
		BackgroundColor3 = ORANGE,
		BorderSizePixel = 0,
		Rotation = 8,
		ZIndex = 1,
	}, holder) :: Frame
	corner(sleeve, 10)
	local palm = make("Frame", {
		Name = "Palm",
		Position = UDim2.fromOffset(-24, CARD.Y - 50),
		Size = UDim2.fromOffset(76, 70),
		BackgroundColor3 = MITTEN,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, holder) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0.42, 0) }, palm)
	local thumb = make("Frame", {
		Name = "Thumb",
		Position = UDim2.fromOffset(12, CARD.Y - 62),
		Size = UDim2.fromOffset(28, 50),
		BackgroundColor3 = MITTEN,
		BorderSizePixel = 0,
		Rotation = -14,
		ZIndex = 3,
	}, holder) :: Frame
	round(thumb)
	Components.stroke(thumb, MITTEN_LIGHT, 2, "Light")
end

local function buildView(): CardView?
	if view then
		return view
	end
	if not RunService:IsClient() or player == nil then
		return nil
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return nil
	end
	local old = playerGui:FindFirstChild("MET_KidPassView")
	if old then
		old:Destroy()
	end
	local screen = Components.scaledScreen(playerGui, "MET_KidPassView", DISPLAY_ORDER, uiPreference)
	local root = screen.root

	-- Voile léger (l'enfant reste visible derrière) ; le toucher ferme aussi.
	local veil = make("TextButton", {
		Name = "Veil",
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(3, 3), -- déborde la zone sûre : tout l'écran est voilé
		BackgroundColor3 = VEIL,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, root) :: TextButton

	local holder = make("Frame", {
		Name = "Holder",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = BASE,
		Size = UDim2.fromOffset(CARD.X, CARD.Y),
		BackgroundTransparency = 1,
		Rotation = R.Tilt,
		ZIndex = 2,
	}, root) :: Frame
	local pop = make("UIScale", { Name = "Pop", Scale = 1 }, holder) :: UIScale

	local shadow = make("Frame", {
		Name = "Shadow",
		Position = UDim2.fromOffset(8, 11),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.7,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, holder) :: Frame
	corner(shadow, 16)
	buildMitten(holder)

	-- La carte elle-même : bouton (toucher, clic, Croix une fois choisie) qui ferme.
	local card = make("TextButton", {
		Name = "Card",
		Text = "",
		AutoButtonColor = false,
		Modal = true,
		Selectable = true,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = B.Ticket,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, holder) :: TextButton
	corner(card, 16)
	make("UIGradient", {
		Name = "PaperShade",
		Rotation = 90,
		Color = ColorSequence.new(K.PaperLight, B.Ticket),
	}, card)
	Components.stroke(card, K.Brass, 2, "Edge")
	card:SetAttribute(Components.BlocksPointer, true)
	-- Seul objet de l'écran : pas de contour de sélection (le choix sert à garder la manette dans la carte).
	card.SelectionImageObject = make("Frame", { Name = "NoOutline", BackgroundTransparency = 1 }) :: Frame

	-- Bande orange du haut : flocon générique (aucun logo), « Forfait journée », trou du cordon.
	local band = make("Frame", {
		Name = "Band",
		Size = UDim2.new(1, 0, 0, 58),
		BackgroundColor3 = ORANGE,
		BorderSizePixel = 0,
	}, card) :: Frame
	corner(band, 16)
	make("Frame", {
		Name = "Square", -- bas de la bande à angle droit
		Position = UDim2.new(0, 0, 1, -16),
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundColor3 = ORANGE,
		BorderSizePixel = 0,
	}, band)
	make("Frame", {
		Name = "Seam",
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = ORANGE_DARK,
		BorderSizePixel = 0,
	}, band)
	Icons.Make(band, "Flake", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 18, 0.5, 0),
		Size = UDim2.fromOffset(32, 32),
	})
	text(band, {
		Name = "Title",
		Position = UDim2.fromOffset(60, 0),
		Size = UDim2.new(1, -110, 1, 0),
		FontFace = F.Engraved,
		TextSize = 28,
		Text = S.Title,
	})
	local hole = make("Frame", {
		Name = "Hole",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -28, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = VEIL,
		BorderSizePixel = 0,
	}, band) :: Frame
	round(hole)
	Components.stroke(hole, ORANGE_DARK, 2, "Rim")

	buildPhoto(card)

	-- Colonne de droite : légendes tapées, prénom écrit à la main (c'est lui qui l'a écrit).
	local x, w = 136, CARD.X - 136 - 20
	text(card, {
		Name = "NameCaption",
		Position = UDim2.fromOffset(x, 68),
		Size = UDim2.fromOffset(w, 20),
		FontFace = F.Stamp,
		TextSize = 18,
		TextColor3 = K.InkSoft,
		Text = S.NameLabel,
	})
	local name = text(card, {
		Name = "Name",
		Position = UDim2.fromOffset(x, 86),
		Size = UDim2.fromOffset(w, 48),
		FontFace = F.Hand,
		TextSize = 40,
		AutoLocalize = false,
	})
	text(card, {
		Name = "StationCaption",
		Position = UDim2.fromOffset(x, 136),
		Size = UDim2.fromOffset(w, 20),
		FontFace = F.Stamp,
		TextSize = 18,
		TextColor3 = K.InkSoft,
		Text = S.StationLabel,
	})
	local station = text(card, {
		Name = "Station",
		Position = UDim2.fromOffset(x, 154),
		Size = UDim2.fromOffset(w, 28),
		FontFace = F.BodyBold,
		TextSize = 22,
		AutoLocalize = false, -- contient le nom du joueur
	})
	local dateCaption = text(card, {
		Name = "DateCaption",
		Position = UDim2.fromOffset(x, 186),
		Size = UDim2.fromOffset(w, 20),
		FontFace = F.Stamp,
		TextSize = 18,
		TextColor3 = K.InkSoft,
		Text = S.DateLabel,
	})
	local date = text(card, {
		Name = "Date",
		Position = UDim2.fromOffset(x, 204),
		Size = UDim2.fromOffset(w, 28),
		FontFace = F.Numbers,
		TextSize = 22,
	})

	-- Bas : code-barres décoratif (dessin fixe par prénom) et catégorie « Enfant ».
	local barcode = make("Frame", {
		Name = "Barcode",
		Position = UDim2.fromOffset(56, 246),
		Size = UDim2.fromOffset(214, 28),
		BackgroundTransparency = 1,
	}, card) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, barcode)
	local kind = text(card, {
		Name = "Kind",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -20, 0, 244),
		Size = UDim2.fromOffset(112, 32),
		BackgroundTransparency = 0,
		BackgroundColor3 = ORANGE,
		FontFace = F.BodyBold,
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = S.Kind,
	})
	round(kind)

	-- Aide de fermeture sous la carte (droite : jamais penchée, lisible).
	local hint = make("Frame", {
		Name = "Hint",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = BASE + UDim2.fromOffset(0, CARD.Y / 2 + HINT_GAP),
		Size = UDim2.fromOffset(0, 44),
		AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = 3,
	}, root) :: Frame
	CarnetKit.Leather(hint, 22)
	-- Rangée à part : la surpiqûre (et la future texture) du cuir ne doit pas entrer dans la mise en page.
	local row = make("Frame", {
		Name = "Row",
		Size = UDim2.fromOffset(0, 44),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		ZIndex = 4,
	}, hint) :: Frame
	make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 18) }, row)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	}, row)
	local hintIcon = make("ImageLabel", {
		Name = "Key",
		LayoutOrder = 1,
		Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = K.LeatherDark,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ScaleType = Enum.ScaleType.Fit,
		Visible = false,
		ZIndex = 4,
	}, row) :: ImageLabel
	round(hintIcon)
	local hintText = text(row, {
		Name = "Text",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 44),
		AutomaticSize = Enum.AutomaticSize.X,
		FontFace = F.BodyBold,
		TextSize = 22,
		TextColor3 = K.Stitch,
		TextTruncate = Enum.TextTruncate.None,
		ZIndex = 4,
	})

	local made: CardView = {
		gui = screen.gui,
		veil = veil,
		holder = holder,
		pop = pop,
		card = card,
		name = name,
		station = station,
		dateCaption = dateCaption,
		date = date,
		barcode = barcode,
		hint = hint,
		hintIcon = hintIcon,
		hintText = hintText,
	}
	view = made
	card.Activated:Connect(function()
		KidPassView.Hide()
	end)
	veil.Activated:Connect(function()
		KidPassView.Hide()
	end)
	-- Échap ouvre le menu de Roblox : la carte se ferme avec lui (jamais oubliée derrière le menu).
	GuiService.MenuOpened:Connect(function()
		KidPassView.Hide()
	end)
	return made
end

local function fillBarcode(frame: Frame, seed: string)
	for _, child in frame:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	for index, width in R.Barcode(seed, 40, frame.Size.X.Offset) do
		make("Frame", {
			Name = "Bar",
			LayoutOrder = index * 2,
			Size = UDim2.new(0, width, 1, 0),
			BackgroundColor3 = K.Ink,
			BorderSizePixel = 0,
		}, frame)
		make("Frame", {
			Name = "Gap",
			LayoutOrder = index * 2 + 1,
			Size = UDim2.new(0, width, 1, 0),
			BackgroundTransparency = 1,
		}, frame)
	end
end

local function refreshHint()
	local v = view
	if v == nil then
		return
	end
	local current = device()
	v.hintText.Text = R.CloseHint(current, S.Close :: any)
	local image = if current == "Gamepad" then Components.gamepadImage(Enum.KeyCode.ButtonB) else nil
	v.hintIcon.Image = image or ""
	v.hintIcon.Visible = image ~= nil
end

-- ===== Invite du bas de l'écran (WorldPrompt.IsScreen("KidPass")) =====

local function buildPrompt(): PromptView?
	if promptView then
		return promptView
	end
	if not RunService:IsClient() or player == nil then
		return nil
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return nil
	end
	local old = playerGui:FindFirstChild("MET_KidPassPrompt")
	if old then
		old:Destroy()
	end
	local screen = Components.scaledScreen(playerGui, "MET_KidPassPrompt", PROMPT_ORDER, uiPreference)
	-- Même place que l'invite des vestiges (UI/HeritagePrompt) : bas centre, au-dessus de « Damer la piste ».
	local button = make("TextButton", {
		Name = "KidPassInvite",
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -176),
		Size = UDim2.fromOffset(520, 92),
		BorderSizePixel = 0,
	}, screen.root) :: TextButton
	Components.corner(button, 0.2)
	CarnetKit.DressPanel(button, K.Brass, 3)
	button:SetAttribute(Components.BlocksPointer, true)
	local pop = make("UIScale", { Name = "Pop", Scale = 1 }, button) :: UIScale
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16),
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
	}, button)
	local title = text(button, {
		Name = "Title",
		Size = UDim2.new(1, 0, 0, 34),
		FontFace = F.Hand,
		TextSize = 26,
		AutoLocalize = false, -- prénom de l'enfant
	})
	local icon = make("ImageLabel", {
		Name = "Key",
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.fromOffset(34, 34),
		BackgroundColor3 = K.LeatherDark,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ScaleType = Enum.ScaleType.Fit,
		Visible = false,
	}, button) :: ImageLabel
	round(icon)
	local verb = text(button, {
		Name = "Verb",
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.new(1, 0, 0, 34),
		FontFace = F.BodyBold,
		TextSize = 24,
	})
	button.Activated:Connect(function()
		WorldPrompt.Press(OWNER)
	end)
	local made: PromptView = { gui = screen.gui, button = button, pop = pop, title = title, icon = icon, verb = verb }
	promptView = made
	return made
end

local function syncPrompt()
	local spec = WorldPrompt.Get(OWNER)
	local want = spec ~= nil and WorldPrompt.IsScreen(OWNER) and not isOpen
	if not want or spec == nil then
		promptShown = false
		if promptView then
			promptView.gui.Enabled = false
		end
		return
	end
	local p = buildPrompt()
	if p == nil then
		return
	end
	p.title.Text = spec.title or ""
	local current = device()
	local image = if current == "Gamepad" then Components.gamepadImage(spec.padKey or Enum.KeyCode.ButtonX) else nil
	p.icon.Image = image or ""
	p.icon.Visible = image ~= nil
	if current == "KeyboardMouse" and not spec.noKey then
		p.verb.Text = Strings.Fill(S.PromptKey, { key = spec.letter or "E", verb = spec.verb })
	else
		p.verb.Text = spec.verb
	end
	p.verb.Position = UDim2.fromOffset(if image then 44 else 0, 40)
	p.verb.Size = UDim2.new(1, if image then -44 else 0, 0, 34)
	if not promptShown then
		promptShown = true
		p.gui.Enabled = true
		if not Components.reducedMotion() then
			p.pop.Scale = 0.9
			TweenService:Create(p.pop, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Scale = 1,
			}):Play()
		end
	end
end

-- ===== Ouverture et fermeture =====

local function onInput(input: InputObject, processed: boolean)
	if isOpen and R.IsBack(input.KeyCode.Name, processed) then
		KidPassView.Hide()
	end
end

local function close()
	if not isOpen then
		return
	end
	isOpen = false
	openToken += 1
	local token = openToken
	local v = view
	if inputConnection then
		inputConnection:Disconnect()
		inputConnection = nil
	end
	if v then
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(v.gui) then
			local back = previousSelection
			GuiService.SelectedObject = if back and back.Parent and back.Visible then back else nil
		end
		previousSelection = nil
		stopTweens()
		if Components.reducedMotion() then
			v.gui.Enabled = false
		else
			play(v.holder, R.ExitSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In, {
				Position = BASE + UDim2.fromOffset(0, R.Drop),
			})
			play(v.pop, R.ExitSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Scale = 0.95 })
			play(v.veil, R.ExitSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { BackgroundTransparency = 1 })
			v.hint.Visible = false
			task.delay(R.ExitSeconds, function()
				if token == openToken and not isOpen then
					stopTweens()
					v.gui.Enabled = false
				end
			end)
		end
	end
	pcall(Feedback.Play, "UiClose")
	local handler = closeHandler
	closeHandler = nil
	if handler then
		task.spawn(handler)
	end
	syncPrompt()
end

local function animateIn(v: CardView)
	stopTweens()
	local token = openToken
	local hintBase = BASE + UDim2.fromOffset(0, CARD.Y / 2 + HINT_GAP)
	v.hint.Visible = true
	if Components.reducedMotion() then
		-- Carte posée sans mouvement, voile en fondu court.
		v.holder.Position = BASE
		v.holder.Rotation = R.Tilt
		v.pop.Scale = 1
		v.hint.Position = hintBase
		v.veil.BackgroundTransparency = 1
		play(v.veil, R.FadeSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
			BackgroundTransparency = R.VeilTransparency,
		})
		return
	end
	v.holder.Position = BASE + UDim2.fromOffset(0, R.Rise)
	v.holder.Rotation = R.TiltFrom
	v.pop.Scale = R.ScaleFrom
	v.hint.Position = hintBase + UDim2.fromOffset(0, 12)
	v.veil.BackgroundTransparency = 1
	-- Couche principale : la carte monte et se redresse (papier : léger dépassement en rotation et en échelle).
	play(v.holder, R.EnterSeconds, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, { Position = BASE })
	play(v.holder, R.EnterSeconds + 0.04, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Rotation = R.Tilt })
	play(v.pop, R.EnterSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 1 })
	play(v.veil, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { BackgroundTransparency = R.VeilTransparency })
	-- Couche secondaire : l'aide suit, un peu après.
	play(v.hint, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, { Position = hintBase }, 0.1)
	-- Couche ambiante (une seule) : la main de l'enfant n'est pas tout à fait immobile.
	task.delay(R.EnterSeconds + 0.06, function()
		if token ~= openToken or not isOpen then
			return
		end
		local sway = TweenService:Create(
			v.holder,
			TweenInfo.new(R.SwaySeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Rotation = R.Tilt + R.SwayDegrees }
		)
		table.insert(tweens, sway)
		sway:Play()
	end)
end

-- ===== API (contrat Types/KidPass, inchangé) =====

function KidPassView.CardTexts(data: KidPassTypes.PassData): KidPassTypes.CardTexts
	return { title = S.Title, sub = R.KidName(data.kidName, S.KidNoName) }
end

function KidPassView.PromptVerb(): string
	return S.Verb
end

function KidPassView.Show(data: KidPassTypes.PassData, onClose: () -> ())
	local v = buildView()
	if v == nil then
		task.spawn(onClose)
		return
	end
	if isOpen then
		-- Déjà ouverte (ne devrait pas arriver) : l'ancien rappel est honoré une fois, puis la carte est remplie à neuf.
		local previous = closeHandler
		if previous then
			task.spawn(previous)
		end
	end
	closeHandler = onClose
	local kidName = R.KidName(data.kidName, S.KidNoName)
	v.name.Text = kidName
	v.station.Text = R.StationText(data.ownerName, S.Station, S.StationNoName)
	local dateText = R.DateText(data.day, data.month, data.year, S.Months, S.First)
	v.date.Text = dateText
	v.date.Visible = dateText ~= ""
	v.dateCaption.Visible = dateText ~= ""
	fillBarcode(v.barcode, `{kidName}{dateText}`)
	refreshHint()
	local wasOpen = isOpen
	isOpen = true
	openToken += 1
	v.gui.Enabled = true
	if inputConnection == nil then
		inputConnection = UserInputService.InputBegan:Connect(onInput)
	end
	if not wasOpen then
		previousSelection = GuiService.SelectedObject
		pcall(Feedback.Play, "UiOpen")
	end
	if device() == "Gamepad" then
		GuiService.SelectedObject = v.card
	end
	animateIn(v)
	syncPrompt()
end

function KidPassView.Hide()
	close()
end

function KidPassView.IsOpen(): boolean
	return isOpen
end

-- Invite du bas : relue quand l'invite change de place ou de propriétaire, et quand l'appareil change.
if RunService:IsClient() then
	WorldPrompt.Changed:Connect(syncPrompt)
	pcall(function()
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
			refreshHint()
			syncPrompt() -- redessine la touche sur place (pas de nouvelle apparition)
			local v = view
			if isOpen and v and device() == "Gamepad" and GuiService.SelectedObject == nil then
				GuiService.SelectedObject = v.card -- manette branchée carte ouverte : elle reste dans la carte
			end
		end)
	end)
end

return KidPassView
