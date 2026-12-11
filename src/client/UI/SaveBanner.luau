--!strict
-- SaveBanner : bandeau discret « Sauvegarde en attente » (relecture QA SAV-02, 2026-12-11) : un onglet de cuir du Carnet (DEC-076) qui sort de la rangée du haut quand la sauvegarde rate 2 fois de suite, puis « Sauvegardé ! » un court instant quand elle est rétablie. Propriétaire : ui-ux.
-- Spécification : docs/ui/SAUVEGARDE_EN_ATTENTE.md. Règles pures : UI/SaveBannerRules (tests/unit/SaveBanner.spec).
-- Source : attribut Player SavePending (Types/ClientContract, posé par PlayerDataService) : true = en attente,
-- false = rétablie, absent = jamais en attente. Affichage seulement : aucune donnée de jeu, aucun envoi.
-- Règles :
-- - Ne bloque jamais le jeu : rien de sélectionnable (aucun focus manette), aucune entrée captée, DisplayOrder 8 :
--   au-dessus du HUD (7), SOUS les fenêtres et menus (12 et plus) et les annonces (9).
-- - Zone sûre : écran Components.scaledScreen (CoreUISafeInsets, UIScale 1280 × 720, réglage Taille d'interface).
-- - Place : dans la rangée du haut, entre Paramètres et l'argent (RefonteHud.TopRowSlot), largeur selon les textes
--   (SaveBannerRules.Sizes : une ligne chacun, plancher 14 px écran) ; trop étroit : titre seul ;
--   encore trop étroit : sous la bande du haut, centré (SaveBannerRules.Place).
-- - Mouvement (skill motion-design, papier et cuir « Premium calme ») : l'onglet glisse de derrière la rangée
--   (0,25 s, Quint Out) et y rentre (0,18 s, Quad In) ; en attente, le carnet se balance doucement (seul élément
--   qui respire) ; « Sauvegardé ! » : coche qui pointe (Back Out, 0,25 s) et petit bruit de page. « Réduire les
--   mouvements » ou Confort : apparition et disparition sans glissement, ni balancement ni pointe.
-- - Caché pendant une cinématique (SaveBanner.SetSuppressed, appelé par UI/Refonte) ; l'état continue d'avancer.
--
-- API :
--   SaveBanner.Init(deps)
--   SaveBanner.SetSuppressed(on)   -- cinématique : bandeau caché, revient après
--   SaveBanner.Preview(pending)    -- essai en Play sans panne (true : en attente ; false : rétablie)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local SaveBannerRules = require(script.Parent:WaitForChild("SaveBannerRules"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local TextCaps = require(script.Parent:WaitForChild("TextCaps"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local S = Strings.SaveBanner
local make = Components.make
local ATTR = ClientContract.PlayerAttributes

local DISPLAY_ORDER = 8 -- au-dessus du HUD (7), sous les annonces (9) et toutes les fenêtres (12 et plus)
local EDGE = 4 -- marge du cadre qui découpe l'onglet (le contour de cuir déborde un peu)
local ENTER = TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local LEAVE = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local POP = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local ROCK = TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
local ROCK_DEGREES = 5

export type Deps = {
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	topRowSlot: (() -> { left: number, right: number, top: number }?)?, -- RefonteHud.TopRowSlot (pixels écran)
	topBandBottom: (() -> number?)?, -- RefonteHud.TopBandBottom (pixels écran)
	topRowObjects: (() -> { GuiObject })?, -- objets dont le déplacement replace le bandeau (Paramètres, argent)
}

local SaveBanner = {}

local player = Players.LocalPlayer
local deps: Deps = {}
local built = false
local screen: { gui: ScreenGui, root: Frame, scale: UIScale, refresh: () -> () }? = nil
local clip: Frame
local tab: Frame
local disc: Frame
local discScale: UIScale
local icon: Frame
local title: TextLabel
local detail: TextLabel

local phase: SaveBannerRules.Phase = "Hidden"
local placement: SaveBannerRules.Placement? = nil
local suppressed = false
local sliding = false -- entrée ou sortie en cours : place() ne touche pas à la position de l'onglet
local token = 0 -- entrée et sortie de l'onglet (une animation périmée ne fait plus rien)
local savedToken = 0 -- minuterie du « Sauvegardé ! » (annulée à chaque changement d'état)
local rockTween: Tween? = nil
local watched: { [Instance]: boolean } = {}

local function call<T>(fn: (() -> T)?): T?
	if fn == nil then
		return nil
	end
	local ok, value = pcall(fn)
	return if ok then value else nil
end

-- Pixels écran (AbsolutePosition) -> référence de la racine (sous l'UIScale).
local function toRef(s: { root: Frame, scale: UIScale }, x: number, y: number): (number, number)
	local scale = math.max(s.scale.Scale, 0.01)
	local origin = s.root.AbsolutePosition
	return (x - origin.X) / scale, (y - origin.Y) / scale
end

local function hiddenY(): number
	local p = placement
	return -((if p then p.h else SaveBannerRules.FullHeight) + EDGE)
end

local function stopRock()
	local tween = rockTween
	rockTween = nil
	if tween then
		tween:Cancel()
	end
	icon.Rotation = 0
end

local function startRock()
	stopRock()
	if Motion.IsCalm() or phase ~= "Pending" or sliding or suppressed then
		return -- pendant un glissement : relancé à la fin de l'entrée
	end
	icon.Rotation = -ROCK_DEGREES
	local tween = TweenService:Create(icon, ROCK, { Rotation = ROCK_DEGREES })
	rockTween = tween
	tween:Play()
end

-- Disposition intérieure selon le mode (complet : titre + détail ; compact : titre seul) et l'état.
local function layoutInside()
	local p = placement
	if p == nil then
		return
	end
	local pad = if p.mode == "Compact" then 5 else 10
	local d = p.h - 2 * pad
	disc.Size = UDim2.fromOffset(d, d)
	disc.Position = UDim2.fromOffset(pad + 2, pad)
	local textX = pad + 2 + d + 10
	local textW = p.w - textX - 10
	local twoLines = p.mode ~= "Compact" and phase == "Pending"
	detail.Visible = twoLines
	if twoLines then
		-- Une ligne chacun (Play du 2026-12-11 : le détail sur 2 lignes était coupé) ; la largeur vient de SaveBannerRules.Sizes.
		title.Position = UDim2.fromOffset(textX, 5)
		title.Size = UDim2.fromOffset(textW, 30)
		detail.Position = UDim2.fromOffset(textX, 36)
		detail.Size = UDim2.fromOffset(textW, p.h - 36 - 8)
	else
		title.Position = UDim2.fromOffset(textX, 3)
		title.Size = UDim2.fromOffset(textW, p.h - 6)
	end
end

-- Place (SaveBannerRules.Place) d'après la rangée du haut ; HUD caché (fenêtre ouverte) : la place mesurée avant reste.
local function place()
	local s = screen
	if s == nil then
		return
	end
	local slotPx = call(deps.topRowSlot)
	local slot: SaveBannerRules.Slot? = nil
	if slotPx ~= nil then
		local left = toRef(s, slotPx.left, 0)
		local right, top = toRef(s, slotPx.right, slotPx.top)
		slot = { left = left, right = right, top = top }
	elseif placement ~= nil and placement.mode ~= "Below" then
		return
	end
	local bandPx = call(deps.topBandBottom)
	local bandBottom: number? = nil
	if typeof(bandPx) == "number" then
		local _, y = toRef(s, 0, bandPx)
		bandBottom = y
	end
	local scale = math.max(s.scale.Scale, 0.01)
	local titleChars = math.max(utf8.len(S.Pending) or #S.Pending, utf8.len(S.Saved) or #S.Saved)
	local sizes = SaveBannerRules.Sizes(scale, titleChars, utf8.len(S.PendingDetail) or #S.PendingDetail)
	local p = SaveBannerRules.Place(slot, bandBottom, s.root.AbsoluteSize.X / scale, sizes)
	placement = p
	clip.Position = UDim2.fromOffset(p.x - EDGE, p.y - EDGE)
	clip.Size = UDim2.fromOffset(p.w + 2 * EDGE, p.h + 2 * EDGE)
	tab.Size = UDim2.fromOffset(p.w, p.h)
	if phase ~= "Hidden" and not sliding then
		tab.Position = UDim2.fromOffset(EDGE, EDGE)
	end
	layoutInside()
end

-- Paramètres et l'argent bougent (barre de Roblox, Taille d'interface, rangée empilée) : le bandeau suit.
local function watchTopRow()
	for _, object in call(deps.topRowObjects) or {} do
		if typeof(object) == "Instance" and object:IsA("GuiObject") and not watched[object] then
			watched[object] = true
			local function moved()
				if phase ~= "Hidden" then
					task.defer(place)
				end
			end
			object:GetPropertyChangedSignal("AbsolutePosition"):Connect(moved)
			object:GetPropertyChangedSignal("AbsoluteSize"):Connect(moved)
			object.Destroying:Connect(function()
				watched[object] = nil
			end)
		end
	end
end

local function setContent()
	if phase == "Saved" then
		title.Text = S.Saved
		title.TextColor3 = K.Gold
		Icons.Set(icon, "Check")
	else
		title.Text = S.Pending
		title.TextColor3 = K.Stitch
		Icons.Set(icon, "Notebook")
	end
	layoutInside()
end

local function refreshEnabled()
	local s = screen
	if s then
		s.gui.Enabled = phase ~= "Hidden" and not suppressed
	end
end

local function enter()
	token += 1
	local mine = token
	watchTopRow()
	clip.Visible = true
	refreshEnabled() -- écran allumé avant la mesure (taille et UIScale à jour)
	place()
	task.defer(place) -- positions absolues du HUD recalculées au rendu suivant
	if Motion.IsCalm() then
		sliding = false
		tab.Position = UDim2.fromOffset(EDGE, EDGE)
		startRock()
		return
	end
	tab.Position = UDim2.fromOffset(EDGE, hiddenY())
	sliding = true
	local tween = TweenService:Create(tab, ENTER, { Position = UDim2.fromOffset(EDGE, EDGE) })
	tween.Completed:Connect(function(state: Enum.PlaybackState)
		if token ~= mine then
			return
		end
		sliding = false
		if state == Enum.PlaybackState.Completed then
			startRock()
		end
	end)
	tween:Play()
end

local function leave()
	token += 1
	local mine = token
	stopRock()
	local function done()
		if token == mine then
			sliding = false
			clip.Visible = false
			refreshEnabled()
		end
	end
	if Motion.IsCalm() or suppressed then
		done()
		return
	end
	sliding = true
	local tween = TweenService:Create(tab, LEAVE, { Position = UDim2.fromOffset(EDGE, hiddenY()) })
	tween.Completed:Connect(done)
	tween:Play()
end

local function setPhase(nextPhase: SaveBannerRules.Phase)
	if nextPhase == phase or not built then
		return
	end
	local before = phase
	phase = nextPhase
	savedToken += 1
	if nextPhase == "Hidden" then
		leave()
		return
	end
	setContent()
	if before == "Hidden" then
		enter()
	elseif nextPhase == "Pending" then
		startRock() -- « Sauvegardé ! » puis de nouveau en attente : l'onglet reste, le texte change
	end
	if nextPhase == "Saved" then
		stopRock()
		local mine = savedToken
		if not Motion.IsCalm() then
			discScale.Scale = 0.75
			TweenService:Create(discScale, POP, { Scale = 1 }):Play()
		end
		Feedback.PlayTone("UiTab", 0.35, 1.05, "Interface")
		task.delay(SaveBannerRules.SavedSeconds, function()
			if savedToken == mine then
				setPhase(SaveBannerRules.AfterSaved(phase))
			end
		end)
	end
end

local function onAttribute()
	if player == nil then
		return
	end
	setPhase(SaveBannerRules.Next(phase, player:GetAttribute(ATTR.SavePending)))
end

local function build(playerGui: Instance)
	local s = Components.scaledScreen(playerGui, "MET_SaveBanner", DISPLAY_ORDER, function(): number
		local pref = deps.getUiScalePreference
		return if pref then pref() else 1
	end, deps.uiScaleChanged)
	screen = s
	clip = make("Frame", {
		Name = "Slot",
		BackgroundTransparency = 1,
		ClipsDescendants = true, -- l'onglet sort de derrière la rangée du haut
		Visible = false,
	}, s.root) :: Frame
	tab = make("Frame", {
		Name = "Tab",
		Position = UDim2.fromOffset(EDGE, -SaveBannerRules.FullHeight),
		Size = UDim2.fromOffset(SaveBannerRules.FullWidth, SaveBannerRules.FullHeight),
	}, clip) :: Frame
	CarnetKit.Leather(tab, 10)
	disc = make("Frame", { Name = "Disc", ZIndex = 2 }, tab) :: Frame
	CarnetKit.Paper(disc, 999, true)
	discScale = make("UIScale", { Scale = 1 }, disc) :: UIScale
	icon = Icons.Make(disc, "Notebook", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.7, 0.7),
		ZIndex = 3,
	})
	title = Components.label(tab, {
		Name = "Title",
		FontFace = F.Hand,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = false, -- une seule ligne : rétrécit plutôt que d'être coupé
		ZIndex = 2,
	}, 22)
	detail = Components.label(tab, {
		Name = "Detail",
		FontFace = F.Body,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextWrapped = false, -- une seule ligne (2 lignes coupées au Play du 2026-12-11)
		Text = S.PendingDetail,
		ZIndex = 2,
	}, 18)
	TextCaps.Follow(s.root, s.scale) -- plafonds de texte qui suivent l'UIScale (piège roblox-ui)
	s.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if phase ~= "Hidden" then
			task.defer(place)
		end
	end)
	built = true
end

function SaveBanner.SetSuppressed(on: boolean)
	suppressed = on == true
	if built and suppressed then
		stopRock()
	end
	refreshEnabled()
	if built and not suppressed and phase ~= "Hidden" then
		task.defer(place)
		if phase == "Pending" then
			startRock()
		end
	end
end

-- Essai en Play (barre de commande) sans panne du DataStore : true = en attente, false = rétablie.
function SaveBanner.Preview(pending: boolean)
	setPhase(SaveBannerRules.Next(phase, pending == true))
end

function SaveBanner.Init(dependencies: Deps)
	deps = dependencies
	if built or not RunService:IsClient() or player == nil then
		return
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	if playerGui:FindFirstChild("MET_SaveBanner") then
		return
	end
	build(playerGui)
	player:GetAttributeChangedSignal(ATTR.SavePending):Connect(onAttribute)
	onAttribute() -- un signal ne rejoue pas l'état : valeur actuelle lue une fois
end

return SaveBanner
