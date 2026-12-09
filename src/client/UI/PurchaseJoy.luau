--!strict
-- PurchaseJoy : retours « satisfaisants » de chaque achat (DEC-095) : gain « +x €/min » qui vole jusqu'à l'argent, tic qui monte quand on enchaîne, recette précise 2 s, étoiles et grands paliers des lignes sans fin, gros moments en bandeau, jalons d'achats, « Acheter tout » résumé. Propriétaire : ui-ux.
-- Spécification : docs/design/ACHATS_SATISFAISANTS.md §1, §3, §8 (U1 à U9) ; docs/ui/ACHATS_SATISFAISANTS_UI.md.
-- Règles pures : UI/PurchaseJoyRules (testées par tests/unit/PurchaseJoy.spec). Textes : Strings.Joy.
-- Règles :
-- - Affichage seulement : chaque montant vient du serveur (ProgressEvent L2 à L9, §7) ; un événement inconnu ou mal
--   formé est ignoré. Le niveau du moment (1, 2, 3) est celui du serveur (§1), sinon déduit sans jamais grossir.
-- - Niveau 1 (U1, U5) : tic court qui monte d'un demi-ton par achat des 5 dernières secondes (au plus 6), petite
--   vibration, texte « +x €/min » sous l'objet et qui vole jusqu'à la plaque d'argent ; puis la recette précise
--   (4 chiffres, U2) 2 s sous la plaque si le serveur l'envoie (`incomeCentsPerMin`, proposé au Lead).
-- - Niveau 2 (U3, U9, part ouverte) : son « Upgrade », message carnet de la file UI/Notices (famille Succès).
-- - Niveau 3 (U4, U6) : bandeau carnet pleine largeur 3 à 6 s, fanfare courte ; un à la fois, au moins 3 s d'écart,
--   jamais pendant une cinématique ni pendant un déblocage de rareté (UI/RarityReveal).
-- - « Acheter tout » (U8) : un seul retour, au niveau du plus fort, avec le résumé.
-- - Temps de l'interface (os.clock) ; « Réduire les mouvements » : apparition directe, aucun vol.
--
-- API (UI/Refonte) :
--   PurchaseJoy.Init(deps)
--   PurchaseJoy.OnProgress(event): boolean   -- true si l'événement était un retour d'achat (traité ici)

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local PurchaseJoyRules = require(script.Parent:WaitForChild("PurchaseJoyRules"))
local RarityReveal = require(script.Parent:WaitForChild("RarityReveal"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local J = Strings.Joy
local make = Components.make

export type Deps = {
	hud: any?, -- UI/RefonteHud : BalanceGui()
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

type Banner = { title: string, text: string, seconds: number }

local DISPLAY_ORDER = 16 -- au-dessus du HUD, sous les fenêtres modales (18 et plus)
local FLY_SECONDS = 0.7
local INCOME_SECONDS = 2 -- U2 : 4 chiffres pendant 2 s
local BANNER_GAP = 3 -- s entre deux gros moments (L10, rappel côté client)
local BANNER_MIN, BANNER_MAX = 3, 6
local TICK_PULSE = { { motor = "Small", intensity = 0.2, ms = 40 } }
local BIG_PULSES = {
	{ motor = "Large", intensity = 0.45, ms = 80, gapMs = 60 },
	{ motor = "Large", intensity = 0.7, ms = 160 },
}

local player = Players.LocalPlayer

local PurchaseJoy = {}

local deps: Deps = {}
local gui: ScreenGui? = nil
local root: Frame? = nil
local incomeChip: TextLabel? = nil
local incomeToken = 0
local band: Frame? = nil
local bandTitle: TextLabel? = nil
local bandText: TextLabel? = nil
local recentBuys: { number } = {}
local banners: { Banner } = {}
local bannerBusy = false
local lastBanner = -math.huge

-- ===== Construction =====

local function build()
	if gui then
		return
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local screen = Components.scaledScreen(
		playerGui,
		"MET_PurchaseJoy",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	screen.gui.Enabled = true
	gui = screen.gui
	root = screen.root
	-- Recette précise (U2) : petite étiquette de papier sous la plaque d'argent (placée à l'affichage).
	local chip = Components.label(screen.root, {
		Name = "Income",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(260, 30),
		BackgroundTransparency = 0,
		FontFace = F.Numbers,
		TextColor3 = K.ForestInk,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 5,
	}, 20)
	CarnetKit.Cartouche(chip)
	incomeChip = chip
	-- Bandeau des gros moments (U4, U6, U9) : cuir surpiqué, page de papier, titre manuscrit.
	local frame = make("Frame", {
		Name = "MomentBand",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 120),
		Size = UDim2.fromOffset(980, 104),
		Visible = false,
		ZIndex = 6,
	}, screen.root) :: Frame
	CarnetKit.Leather(frame, 10)
	CarnetKit.BrassCorners(frame)
	local page = make("Frame", {
		Name = "Page",
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.new(1, -20, 1, -20),
		ZIndex = 6,
	}, frame) :: Frame
	CarnetKit.Paper(page)
	bandTitle = Components.label(page, {
		Name = "Title",
		Position = UDim2.fromOffset(16, 4),
		Size = UDim2.new(1, -32, 0, 44),
		FontFace = F.Hand,
		TextColor3 = K.GoldInk,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 7,
	}, 34)
	bandText = Components.label(page, {
		Name = "Text",
		Position = UDim2.fromOffset(16, 48),
		Size = UDim2.new(1, -32, 0, 30),
		FontFace = F.Body,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 7,
	}, 24)
	band = frame
end

-- ===== Niveau 1 : tic, gain qui vole, recette précise =====

local function toRoot(screenPoint: Vector2): Vector2?
	local r = root
	if r == nil then
		return nil
	end
	local origin = r.AbsolutePosition
	local uiScale = r:FindFirstChildOfClass("UIScale")
	local factor = if uiScale and uiScale.Scale > 0 then uiScale.Scale else 1
	return (screenPoint - origin) / factor
end

local function plateBottom(): Vector2?
	local plate = Components.call(deps.hud, "BalanceGui")
	if typeof(plate) ~= "Instance" or not plate:IsA("GuiObject") then
		return nil
	end
	local object = plate :: GuiObject
	return toRoot(object.AbsolutePosition + Vector2.new(object.AbsoluteSize.X / 2, object.AbsoluteSize.Y))
end

local function showIncome(cents: number?)
	local chip = incomeChip
	local at = plateBottom()
	if chip == nil or cents == nil or cents <= 0 or at == nil then
		return
	end
	incomeToken += 1
	local token = incomeToken
	chip.Text = Strings.Fill(J.Income, { amount = PurchaseJoyRules.MoneyPrecise(cents) })
	chip.Position = UDim2.fromOffset(at.X, at.Y + 30)
	chip.Visible = true
	if not Components.reducedMotion() then
		local scale = (chip:FindFirstChildOfClass("UIScale") or make("UIScale", { Scale = 1 }, chip)) :: UIScale
		scale.Scale = 1.12
		Components.tween(scale, 0.2, { Scale = 1 })
	end
	task.delay(INCOME_SECONDS, function()
		if incomeToken == token then
			chip.Visible = false
		end
	end)
end

-- Point de départ du texte qui vole : l'objet acheté (projeté), sinon le bas du centre de l'écran.
local function startPoint(position: Vector3?): Vector2
	local camera = Workspace.CurrentCamera
	if position and camera then
		local point, visible = camera:WorldToViewportPoint(position)
		if visible then
			-- Le point de vue compte la barre du haut ; AbsolutePosition, non (skill roblox-ui §1).
			local inset = GuiService:GetGuiInset()
			local local_ = toRoot(Vector2.new(point.X, point.Y) - inset)
			if local_ then
				return local_
			end
		end
	end
	return Vector2.new(640, 520)
end

local function flyGain(text: string, position: Vector3?, income: number?)
	local r = root
	if r == nil or text == "" then
		return
	end
	local from = startPoint(position)
	local target = plateBottom() or Vector2.new(640, 60)
	local label = Components.label(r, {
		Name = "FlyGain",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(from.X, from.Y),
		Size = UDim2.fromOffset(300, 40),
		FontFace = F.Numbers,
		TextColor3 = K.ForestInk,
		TextStrokeColor3 = K.PaperLight,
		TextStrokeTransparency = 0.2,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = text,
		ZIndex = 8,
	}, 28)
	if Components.reducedMotion() then
		task.delay(FLY_SECONDS, function()
			label:Destroy()
			showIncome(income)
		end)
		return
	end
	local info = TweenInfo.new(FLY_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(label, info, { Position = UDim2.fromOffset(target.X, target.Y) }):Play()
	task.delay(FLY_SECONDS, function()
		label:Destroy()
		local plate = Components.call(deps.hud, "BalanceGui")
		if typeof(plate) == "Instance" and plate:IsA("GuiObject") then
			Feedback.Play("HudPop", { gui = plate :: GuiObject })
		end
		showIncome(income)
	end)
end

local function tick()
	local semitones, kept = PurchaseJoyRules.TicStep(recentBuys, os.clock())
	recentBuys = kept
	Feedback.PlayTone("JoyTick", 0.6, PurchaseJoyRules.Pitch(semitones))
	Feedback.PlayPulses(TICK_PULSE, 1)
end

-- ===== Niveau 3 : bandeau =====

local function runBanners()
	if bannerBusy then
		return
	end
	bannerBusy = true
	task.spawn(function()
		while #banners > 0 do
			-- Jamais pendant une cinématique ni pendant un déblocage de rareté ; au moins 3 s d'écart.
			while Feedback.IsSuppressed() or RarityReveal.IsOpen() or os.clock() - lastBanner < BANNER_GAP do
				task.wait(0.25)
			end
			local banner = table.remove(banners, 1) :: Banner
			local frame, title, text = band, bandTitle, bandText
			if frame and title and text then
				title.Text = banner.title
				text.Text = banner.text
				text.Visible = banner.text ~= ""
				frame.Visible = true
				Feedback.PlayTone("JoyFanfare", 0.85, 1)
				Feedback.PlayPulses(BIG_PULSES, 1)
				local scale = (
					frame:FindFirstChildOfClass("UIScale") or make("UIScale", { Scale = 1 }, frame)
				) :: UIScale
				if not Components.reducedMotion() then
					scale.Scale = 0.85
					Components.tween(scale, 0.25, { Scale = 1 })
				end
				task.wait(banner.seconds)
				frame.Visible = false
			end
			lastBanner = os.clock()
		end
		bannerBusy = false
	end)
end

local function bigMoment(title: string, text: string)
	-- Durée selon la longueur (3 à 6 s) : le joueur a le temps de lire à 2-3 m.
	local seconds = math.clamp(2.5 + (utf8.len(title .. text) or 40) / 25, BANNER_MIN, BANNER_MAX)
	table.insert(banners, { title = title, text = text, seconds = seconds })
	runBanners()
end

local function message(title: string, text: string, key: string)
	Feedback.Play("Upgrade")
	Notices.Toast(text, {
		key = key,
		priority = Notices.Priority.Star,
		kind = "Success",
		title = title,
		icon = "Star",
	})
end

-- ===== Événements =====

local function chaletName(index: number?): string
	local list = J.Chalets :: { string }
	return if index and list[index] then list[index] else ""
end

local function endless(event: PurchaseJoyRules.Event, moment: number)
	local line = PurchaseJoyRules.LineName(event.line)
	local level = event.level or 0
	local gainText = PurchaseJoyRules.Gain(event.gain)
	local levels = event.levels or 1
	-- « Acheter tout » (U8) : un seul retour, au niveau du plus fort, avec le résumé.
	local summary = if levels > 1 then PurchaseJoyRules.BuyAll(levels, event.gain, event.stars) else gainText
	if moment >= 3 and event.grand > 0 then
		local decor = PurchaseJoyRules.GrandDecor(event.grand)
		bigMoment(
			Strings.Fill(J.GrandTitle, { line = line, n = event.grand }),
			Strings.Fill(J.GrandText, { decor = decor }) .. (if summary ~= "" then ` · {summary}` else "")
		)
	elseif moment >= 2 then
		local phase = event.starPhase or PurchaseJoyRules.StarPhase(event.line)
		local left = PurchaseJoyRules.NextStarIn(level, phase)
		local nextText = if left <= 1 then J.NextStarOne else Strings.Fill(J.NextStar, { n = left })
		local stars = event.stars or 0
		local head = if levels > 1
			then summary
			else Strings.Fill(J.LineStar, { stars = stars, line = line, gain = gainText })
		message(J.LineStarTitle, `{head}\n{nextText}`, `JoyStar:{event.line or ""}`)
	else
		tick()
	end
	flyGain(summary, event.worldPosition, event.income)
	if event.worldPosition and summary ~= "" then
		Feedback.Play("CoinLandAuto", { worldPosition = event.worldPosition, text = summary })
	end
end

local function bought(event: PurchaseJoyRules.Event, moment: number)
	local gainText = PurchaseJoyRules.Gain(event.gain)
	local shown = if gainText ~= "" then gainText else PurchaseJoyRules.Effect(event.effect, event.effectValue)
	if moment <= 1 then
		tick()
	end
	if shown ~= "" then
		flyGain(shown, event.worldPosition, if gainText ~= "" then event.income else nil)
		if event.worldPosition then
			-- U5 : sous l'objet qui sort de la neige, le gain (ou l'effet dans son unité).
			Feedback.Play("CoinLandAuto", { worldPosition = event.worldPosition, text = shown })
		end
	end
end

function PurchaseJoy.OnProgress(raw: any): boolean
	local event = PurchaseJoyRules.Clean(raw)
	if event == nil then
		return false
	end
	build()
	local moment = PurchaseJoyRules.Moment(event)
	local kind = event.kind
	if kind == "EndlessLevel" then
		endless(event, moment)
	elseif kind == "Bought" then
		bought(event, moment)
	elseif kind == "RenownTier" then
		local mult = event.clientsMult or 1
		local multText = string.gsub(string.format("%.2f", mult), "0+$", "")
		multText = string.gsub(string.gsub(multText, "%.$", ""), "%.", ",")
		bigMoment(
			Strings.Fill(J.RenownTitle, { name = event.name or "" }),
			Strings.Fill(J.RenownText, { mult = multText })
		)
	elseif kind == "ChaletPiece" then
		local name = chaletName(event.chalet)
		if event.opened then
			bigMoment(Strings.Fill(J.ChaletOpened, { chalet = name }), "")
		else
			bigMoment(
				Strings.Fill(J.ChaletPiece, { chalet = name, count = event.count or 0, total = event.total or 0 }),
				""
			)
		end
	elseif kind == "ChaletStyle" then
		bigMoment(J.StyleTitle, Strings.Fill(J.StyleText, { owned = event.owned or 0, total = event.total or 0 }))
	elseif kind == "Exception" then
		bigMoment(Strings.Fill(J.ExceptionTitle, { n = event.n or 0 }), PurchaseJoyRules.Gain(event.gain))
	elseif kind == "EndlessPartOpened" then
		message(
			J.LineStarTitle,
			Strings.Fill(J.PartOpened, { part = event.part or 0, parts = event.parts or 10 }),
			"JoyPart"
		)
	elseif kind == "PurchaseMilestone" then
		local title, text = PurchaseJoyRules.Milestone(event.count, event.chest)
		if moment >= 3 then
			bigMoment(title, text)
		else
			message(title, text, "JoyMilestone")
		end
	end
	return true
end

function PurchaseJoy.Init(dependencies: Deps)
	deps = dependencies
	build()
end

return PurchaseJoy
