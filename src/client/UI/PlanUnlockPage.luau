--!strict
-- PlanUnlockPage : page « Nouveau plan d'Émile » qui glisse à l'écran au déblocage d'un plan (DEC-098), avec un bouton « Voir », puis la réplique de Marcel au prochain moment calme. Propriétaire : ui-ux.
-- Spécification : docs/ui/CONSTRUIRE_MODELES.md §2.6 ; narration : docs/narrative/CARNET_PLANS_EMILE.md §1 et §2.2
-- (glisse en 3 s, non bloquante, son de page, une fois par profil, réplique au prochain moment calme ou abandonnée
-- après 2 min). Règles pures : UI/PlanPageRules (testées par tests/unit/PlanPages.spec).
-- Module d'affichage SEULEMENT, piloté par `Show(planId)` : le Lead l'appelle sur l'événement de progression
-- `{ kind = "ModelUnlocked", id }` ; le « une fois par profil » (champ `mu`) reste au serveur.
--
-- Manette PS5 d'abord : la page ne prend JAMAIS la sélection (GuiService) et ne bloque rien ; « Voir » = la touche
-- qui ouvre déjà « Construire » (action ToggleBuild : Triangle, clavier B), glyphe affiché sur le bouton. Le
-- contrôleur appelle `See()` dans son gestionnaire de ToggleBuild : s'il renvoie un id, il ouvre Modèles sur l'aperçu
-- de ce plan au lieu du menu ordinaire. Souris et tactile : le bouton « Voir » (44 px de haut) fait la même chose
-- (rappel `deps.onSee(planId)`).
-- « Réduire les mouvements » (Roblox) ou Confort du joueur (UI/Motion.IsCalm) : la page apparaît et disparaît sur
-- place (aucune glissade), et reste 3 s.
-- Charte « Carnet d'Émile » (DEC-076) : cuir surpiqué autour, titre manuscrit au fil crème, page du carnet (vignette
-- du plan, 4:3) avec le nom dans la bande du haut et la note d'Émile dans celle du bas (bandes laissées libres par
-- l'Art, fiche import-plans-station §6). Image absente ou en échec : papier + icône de carte (repli).
--
-- API :
--   PlanUnlockPage.Init(deps)            -- deps : input?, getUiScalePreference?, uiScaleChanged?, onSee?
--   PlanUnlockPage.Show(planId)          -- met la page dans la file (ignorée si inconnue ou déjà annoncée)
--   PlanUnlockPage.See(): string?        -- « Voir » à la manette : ferme la page, renvoie l'id (nil si rien)
--   PlanUnlockPage.Current(): string?    -- plan à l'écran
--   PlanUnlockPage.Hide()                -- cinématique qui démarre : la page s'efface et revient ensuite
--   PlanUnlockPage.SetGate(fn?)          -- fn() -> true tant que l'écran est occupé (cinématique, fenêtre, menu)

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local PlanImages = require(script.Parent:WaitForChild("PlanImages"))
local PlanPageRules = require(script.Parent:WaitForChild("PlanPageRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local make = Components.make

-- Pixels de référence 1280 × 720 (UIScale de l'écran, réglage « Taille de l'interface »).
local DISPLAY_ORDER = 9 -- au-dessus du HUD (7) et de la ligne de Marcel (8), sous « Construire » (11) et les fenêtres
local MARGIN_X = 64 -- zone sûre TV (HudLayout.MarginX)
local TOP = 160 -- sous les étoiles et le niveau de la colonne droite (HudLayout.LevelTop + 56 + marge)
local PAGE_W = 416
local PAGE_H = 312 -- 4:3 (PlanPageRules.HeightFor(416))
local HEADER_H = 52
local EDGE = 4 -- cuir autour de la page
local SEE_H = 44 -- cible tactile ≥ 44 px
local SEE_ACTION = "ToggleBuild" -- Triangle / B : la touche qui ouvre déjà « Construire »
local RETRY_SECONDS = 0.5 -- écran occupé : nouvel essai
local GAP_SECONDS = 0.3 -- entre deux pages

export type Deps = {
	input: any?, -- InputController : GetDevice, GetLabel, GetKeyImage, DeviceChanged
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	onSee: ((planId: string) -> ())?, -- souris / tactile : ouvrir Modèles sur l'aperçu de ce plan
}

local player = Players.LocalPlayer

local PlanUnlockPage = {}

local deps: Deps = { onSee = nil }
local screen: Components.ScaledScreen? = nil
local holder: Frame
local title: TextLabel
local seeButton: TextButton
local seeKey: ImageLabel
local seeLetter: TextLabel
local pageImage: ImageLabel
local fallback: Frame
local nameLabel: TextLabel
local noteLabel: TextLabel

local queue: { string } = {}
local done: { [string]: boolean } = {}
local showing: PlanPageRules.PageView? = nil
local token = 0
local gate: (() -> boolean)? = nil
local retryScheduled = false
local anchor = UDim2.new(1, -MARGIN_X, 0, TOP)
local offscreen = UDim2.new(1, PAGE_W + 2 * EDGE + 40, 0, TOP)
local slideTween: Tween? = nil

local pump: () -> ()

local function busy(): boolean
	local current = gate
	if current == nil then
		return false
	end
	local ok, value = pcall(current)
	return ok and value == true
end

local function stopTween()
	local tween = slideTween
	if tween then
		slideTween = nil
		tween:Cancel()
	end
end

-- Glyphe de la touche « Voir » selon l'appareil (manette : icône PS5 / Xbox ; clavier : lettre ; tactile : rien).
local function refreshKey()
	if screen == nil then
		return
	end
	local device = RefonteKit.Device(deps.input)
	local image: string? = nil
	local letter = ""
	if device == "Gamepad" then
		local found = Components.call(deps.input, "GetKeyImage", SEE_ACTION)
		image = if typeof(found) == "string" and found ~= "" then found else nil
	elseif device == "KeyboardMouse" then
		local found = Components.call(deps.input, "GetLabel", SEE_ACTION, device)
		letter = if typeof(found) == "string" then found else ""
	end
	seeKey.Image = image or ""
	seeKey.Visible = image ~= nil
	seeLetter.Text = letter
	seeLetter.Visible = image == nil and letter ~= ""
end

-- Réplique de Marcel (plans 4 à 10) : file « Voice », passe au prochain moment calme, abandonnée après 2 min.
local function sayMarcel(view: PlanPageRules.PageView)
	local line = view.marcel
	if line == nil then
		return
	end
	Notices.Voice(line, {
		key = `PlanUnlock:{view.id}`,
		title = Strings.Messages.Titles.Marcel,
		icon = "Marcel",
		maxWait = PlanPageRules.MarcelMaxWait,
	})
end

local function schedulePump(delay: number)
	if retryScheduled then
		return
	end
	retryScheduled = true
	task.delay(delay, function()
		retryScheduled = false
		pump()
	end)
end

-- Fin de la page : cachée, notée annoncée, réplique de Marcel en file, page suivante après une courte pause.
local function finish(view: PlanPageRules.PageView, withMarcel: boolean)
	stopTween()
	holder.Visible = false
	holder.Position = anchor
	if showing == view then
		showing = nil
	end
	done[view.id] = true
	if withMarcel then
		sayMarcel(view)
	end
	schedulePump(GAP_SECONDS)
end

local function leave(view: PlanPageRules.PageView, mine: number)
	if token ~= mine then
		return
	end
	if Motion.IsCalm() then
		finish(view, true)
		return
	end
	stopTween()
	local tween = TweenService:Create(
		holder,
		TweenInfo.new(PlanPageRules.SlideOut, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Position = offscreen }
	)
	slideTween = tween
	tween.Completed:Connect(function(state: Enum.PlaybackState)
		if state == Enum.PlaybackState.Completed and token == mine then
			finish(view, true)
		end
	end)
	tween:Play()
end

local function display(view: PlanPageRules.PageView)
	showing = view
	token += 1
	local mine = token
	title.Text = view.title
	nameLabel.Text = view.name
	noteLabel.Text = if view.note ~= "" then `« {view.note} »` else ""
	local image = PlanImages.Get(view.id)
	pageImage.Image = image or ""
	pageImage.Visible = image ~= nil
	fallback.Visible = image == nil
	refreshKey()
	local scaled = screen :: Components.ScaledScreen
	scaled.gui.Enabled = true
	holder.Visible = true
	Feedback.PlayTone("UiTab", 0.9, 0.85, "Interface") -- page de carnet qui tourne
	stopTween()
	local calm = Motion.IsCalm()
	if calm then
		holder.Position = anchor
	else
		holder.Position = offscreen
		local tween = TweenService:Create(
			holder,
			TweenInfo.new(PlanPageRules.SlideIn, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{ Position = anchor }
		)
		slideTween = tween
		tween:Play()
	end
	local stay = if calm then PlanPageRules.Hold else PlanPageRules.SlideIn + PlanPageRules.Hold
	task.delay(stay, function()
		leave(view, mine)
	end)
end

pump = function()
	if screen == nil or showing ~= nil or #queue == 0 then
		return
	end
	if busy() then
		schedulePump(RETRY_SECONDS)
		return
	end
	local id = table.remove(queue, 1) :: string
	local view = PlanPageRules.PageView(id, PlanImages.Failed())
	if view == nil then
		pump()
		return
	end
	display(view)
end

-- ===== Construction =====

local function build(playerGui: Instance)
	local created = Components.scaledScreen(
		playerGui,
		"MET_PlanUnlockPage",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	screen = created
	holder = make("Frame", {
		Name = "Page",
		AnchorPoint = Vector2.new(1, 0),
		Position = anchor,
		Size = UDim2.fromOffset(PAGE_W + 2 * EDGE, HEADER_H + PAGE_H + EDGE),
		Visible = false,
		ZIndex = 2,
	}, created.root) :: Frame
	CarnetKit.Leather(holder)
	title = Components.label(holder, {
		Name = "Title",
		Position = UDim2.fromOffset(16, 6),
		Size = UDim2.new(1, -170, 0, HEADER_H - 12),
		FontFace = F.Hand,
		TextColor3 = K.Stitch,
		ZIndex = 3,
	}, 26)
	-- « Voir » : pastille de papier, glyphe de la touche + mot ; cliquable et touchable, jamais sélectionnable.
	seeButton = make("TextButton", {
		Name = "See",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0, HEADER_H / 2),
		Size = UDim2.fromOffset(0, SEE_H),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = K.PaperLight,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Selectable = false,
		Text = "",
		ZIndex = 3,
	}, holder) :: TextButton
	seeButton:SetAttribute(Components.BlocksPointer, true)
	Components.corner(seeButton, 0.3)
	Components.stroke(seeButton, K.LeatherDark, 2, "Edge")
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 14),
	}, seeButton)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, seeButton)
	seeKey = make("ImageLabel", {
		Name = "Key",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(30, 30),
		ScaleType = Enum.ScaleType.Fit,
		LayoutOrder = 1,
		Visible = false,
		ZIndex = 4,
	}, seeButton) :: ImageLabel
	seeLetter = make("TextLabel", {
		Name = "Letter",
		BackgroundColor3 = K.Leather,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(30, 30),
		FontFace = F.BodyBold,
		TextColor3 = K.Stitch,
		TextSize = 20,
		LayoutOrder = 1,
		Visible = false,
		Text = "",
		ZIndex = 4,
	}, seeButton) :: TextLabel
	Components.corner(seeLetter, 0.3)
	make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, seeLetter)
	make("TextLabel", {
		Name = "Text",
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 30),
		FontFace = F.BodyBold,
		TextColor3 = K.Ink,
		TextSize = 22,
		LayoutOrder = 2,
		Text = Strings.Models.See,
		ZIndex = 4,
	}, seeButton)
	seeButton.Activated:Connect(function()
		local id = PlanUnlockPage.See()
		local callback = deps.onSee
		if id and callback then
			callback(id)
		end
	end)

	-- Page du carnet (4:3) : papier, vignette, nom (bande du haut), note d'Émile (bande du bas).
	local paper = make("Frame", {
		Name = "Paper",
		Position = UDim2.fromOffset(EDGE, HEADER_H),
		Size = UDim2.fromOffset(PAGE_W, PAGE_H),
		ClipsDescendants = true,
		ZIndex = 3,
	}, holder) :: Frame
	CarnetKit.Paper(paper)
	pageImage = make("ImageLabel", {
		Name = "Drawing",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ScaleType = Enum.ScaleType.Fit,
		Image = "",
		ZIndex = 4,
	}, paper) :: ImageLabel
	fallback = Icons.Make(paper, "Map", {
		Name = "Fallback",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(96, 96),
		ZIndex = 4,
	})
	fallback.Visible = false
	local top, bottom = PlanPageRules.Bands(PAGE_H)
	nameLabel = Components.label(paper, {
		Name = "PlanName",
		Position = UDim2.fromOffset(18, 4),
		Size = UDim2.new(1, -36, 0, math.floor(top) - 6),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 5,
	}, 30)
	noteLabel = Components.label(paper, {
		Name = "Note",
		Position = UDim2.fromOffset(18, PAGE_H - math.floor(bottom) + 3),
		Size = UDim2.new(1, -36, 0, math.floor(bottom) - 7),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 5,
	}, 20)
	Components.connect(deps.input, "DeviceChanged", refreshKey)
	-- Image en échec pendant que la page est à l'écran : repli tout de suite.
	PlanImages.OnFailed(function()
		local view = showing
		if view and PlanImages.Get(view.id) == nil then
			pageImage.Visible = false
			fallback.Visible = true
		end
	end)
end

-- ===== API =====

function PlanUnlockPage.Show(planId: string)
	if PlanPageRules.PageView(planId) == nil then
		return
	end
	local current = showing
	if PlanPageRules.Enqueue(queue, planId, if current then current.id else nil, done) then
		pump()
	end
end

-- « Voir » (Triangle / B dans le gestionnaire de ToggleBuild, ou le bouton) : la page se ferme tout de suite, la
-- réplique de Marcel attend le prochain moment calme (le menu ouvert la retient). nil si aucune page à l'écran.
function PlanUnlockPage.See(): string?
	local view = showing
	if view == nil then
		return nil
	end
	token += 1
	finish(view, true)
	return view.id
end

function PlanUnlockPage.Current(): string?
	local view = showing
	return if view then view.id else nil
end

-- Cinématique qui démarre : la page s'efface sans réplique et reprend en tête de file au prochain moment calme.
function PlanUnlockPage.Hide()
	local view = showing
	if view == nil then
		return
	end
	token += 1
	stopTween()
	holder.Visible = false
	holder.Position = anchor
	showing = nil
	table.insert(queue, 1, view.id)
	schedulePump(RETRY_SECONDS)
end

function PlanUnlockPage.SetGate(fn: (() -> boolean)?)
	gate = fn
end

function PlanUnlockPage.Init(dependencies: Deps)
	if screen then
		return
	end
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui)
	pump()
end

return PlanUnlockPage
