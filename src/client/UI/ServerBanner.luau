--!strict
-- ServerBanner : annonce courte sur le serveur (diamant givré, neige dorée de la boule à neige ; DEC-097 points 14 à 16) : ruban de cuir à liseré doré sous la bande du haut, 5 s, une annonce par minute au plus, jamais devant une fenêtre ni une cinématique. Propriétaire : ui-ux.
-- Spécification : docs/ui/SAC_ET_REVELATION.md §4. Règles pures : UI/ServerBannerRules (tests/unit/GadgetBag.spec).
-- ÉTEINT tant que le serveur n'envoie rien : seul ServerBanner.Show(event) affiche (appelé par le Lead à la réception de
-- la Remote d'annonce). Affichage seulement : aucune donnée de jeu, aucun envoi.
-- - Sous la bande du haut ET sous la planche du Réveil ou le prochain achat (deps.topBandBottom = RefonteHud.TopBandBottom) :
--   ne cache ni l'argent, ni la réputation, ni le niveau, ni l'objectif.
-- - Une à la fois, une par minute (la plus importante attend, 45 s au plus), jamais celle du joueur lui-même.
-- - « Réduire les mouvements » : fondu seul (pas de glissement). Nom du joueur : AutoLocalize coupé (jamais traduit).
--
-- API :
--   ServerBanner.Init(deps)
--   ServerBanner.Show(event)   -- ServerBannerRules.Event : { kind, playerName, userId?, itemName?, serial? }

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local ServerBannerRules = require(script.Parent:WaitForChild("ServerBannerRules"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local make = Components.make

local DISPLAY_ORDER = 9 -- au-dessus du HUD et du sac, sous les fenêtres
local WIDTH, HEIGHT = 620, 56 -- référence 1280 × 720 (2 lignes de 20 px au plus)
local GAP = 10 -- sous la bande du haut
local CHECK = 1 -- s : relecture de l'annonce en attente

export type Deps = {
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	isBusy: (() -> boolean)?, -- fenêtre, cinématique, déblocage : attendre
	topBandBottom: (() -> number?)?, -- bas de la bande du haut (pixels écran, AbsolutePosition)
}

local ServerBanner = {}

local player = Players.LocalPlayer
local deps: Deps = {}
local built = false
local screen: { gui: ScreenGui, root: Frame, scale: UIScale }? = nil
local ribbon: Frame
local label: TextLabel
local state = ServerBannerRules.NewState()
local showing = false
local token = 0

local function busy(): boolean
	local check = deps.isBusy
	if check == nil then
		return false
	end
	local ok, value = pcall(check)
	return ok and value == true
end

local function build(playerGui: Instance)
	local s = Components.scaledScreen(playerGui, "MET_ServerBanner", DISPLAY_ORDER, function(): number
		local pref = deps.getUiScalePreference
		return if pref then pref() else 1
	end, deps.uiScaleChanged)
	screen = s
	ribbon = make("Frame", {
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 120),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		Visible = false,
	}, s.root) :: Frame
	CarnetKit.Leather(ribbon, 10, true)
	Components.stroke(ribbon, K.Gold, 2, "Gold")
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 18),
		PaddingRight = UDim.new(0, 18),
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
	}, ribbon)
	label = Components.label(ribbon, {
		Name = "Text",
		Size = UDim2.fromScale(1, 1),
		FontFace = F.Hand,
		TextColor3 = K.Gold,
		TextXAlignment = Enum.TextXAlignment.Center,
		AutoLocalize = false, -- contient le nom d'un joueur
		ZIndex = 2,
	}, 22)
	s.gui.Enabled = true
	built = true
end

-- Haut du ruban (référence) : sous la bande du haut et sous la planche du Réveil, sinon 120.
local function topY(): number
	local s = screen
	local get = deps.topBandBottom
	if s == nil or get == nil then
		return 120
	end
	local ok, bottom = pcall(get)
	if not ok or typeof(bottom) ~= "number" then
		return 120
	end
	local scale = math.max(s.scale.Scale, 0.01)
	return (bottom - s.root.AbsolutePosition.Y) / scale + GAP
end

local function display(event: ServerBannerRules.Event)
	local text = ServerBannerRules.Text(event, Strings.Banner)
	if text == nil or not built then
		return
	end
	token += 1
	local mine = token
	showing = true
	label.Text = text
	local y = topY()
	ribbon.Visible = true
	ribbon.BackgroundTransparency = 0
	label.TextTransparency = 0
	if Components.reducedMotion() then
		ribbon.Position = UDim2.new(0.5, 0, 0, y)
	else
		ribbon.Position = UDim2.new(0.5, 0, 0, y - 16)
		TweenService:Create(ribbon, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0.5, 0, 0, y),
		}):Play()
	end
	if not Feedback.IsSceneMode() then -- ouverture d'un coffre : rien par-dessus ses sons (2026-12-18)
		Feedback.PlayTone("BannerChime", 0.6, 1, "Interface")
	end
	task.delay(ServerBannerRules.ShowSeconds, function()
		if token ~= mine then
			return
		end
		local fade = TweenInfo.new(0.4)
		TweenService:Create(label, fade, { TextTransparency = 1 }):Play()
		TweenService:Create(ribbon, fade, { BackgroundTransparency = 1 }):Play()
		task.delay(0.45, function()
			if token == mine then
				ribbon.Visible = false
				showing = false
			end
		end)
	end)
end

-- Nouvelle annonce reçue du serveur (Remote d'annonce, branchée par le Lead).
function ServerBanner.Show(event: ServerBannerRules.Event)
	if not built then
		return
	end
	local localId = if player then player.UserId else nil
	-- Fenêtre, cinématique ou annonce déjà à l'écran : elle attend son tour (ou est oubliée, ServerBannerRules).
	if ServerBannerRules.Offer(state, event, os.clock(), localId, busy() or showing) == "Show" then
		display(event)
	end
end

function ServerBanner.Init(dependencies: Deps)
	deps = dependencies
	if built or not RunService:IsClient() or player == nil then
		return
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	if playerGui:FindFirstChild("MET_ServerBanner") then
		return
	end
	build(playerGui)
	task.spawn(function()
		while true do
			task.wait(CHECK)
			if state.pending ~= nil and not showing then
				local event = ServerBannerRules.Due(state, os.clock(), busy())
				if event then
					display(event)
				end
			end
		end
	end)
end

return ServerBanner
