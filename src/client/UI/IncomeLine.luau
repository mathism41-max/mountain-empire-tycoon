--!strict
-- IncomeLine : gains par minute en grand sous l'argent (« +12 €/min », vert), avec un petit effet satisfaisant quand ils montent (DEC-162, test PS5 des cousins, 2026-12-12). Propriétaire : ui-ux.
-- Spécification : docs/ui/HUD.md §14. Règles pures : UI/IncomeLineRules (testées par IncomeLine.spec).
-- Règles :
-- - Affichage seulement : lit l'attribut serveur IncomePerMinute (ClientContract.PlayerAttributes ; même valeur que la
--   ligne « revenu X €/min » du journal MET_Debug). Aucun calcul côté client, rien n'est envoyé au serveur.
-- - Toujours là, comme l'argent (pas dans UI/HudRevealRules) : « 0 €/min » au tout début, le compteur part de zéro au
--   premier client qui paie.
-- - Posée sous le cartouche des skieurs de la plaque d'argent (enfant de la plaque : elle la suit partout) ; UI/RefonteHud
--   la compte dans le bas de la bande du haut (planche du Réveil, cartes, notifications dessous) et UI/CarnetRules.TopRow
--   passe la 2e rangée (réputation, niveau) dessous quand l'écran est étroit.
-- - Hausse fêtée (IncomeLineRules.Step) : le chiffre défile (UI/Motion.CountUp), petit rebond (UIScale du papier, pas du
--   cadre : le bas de la bande ne bouge pas), « +Y €/min » qui monte et s'efface à droite, éclat vert derrière, teinte
--   verte qui s'éteint. Baisse ou petite hausse : mise à jour discrète, sans effet.
-- - « Réduire les mouvements » (réglage de Roblox) ou Confort du joueur (UI/Motion.IsCalm) : ni défilement, ni rebond,
--   ni texte qui flotte, ni éclat : valeur directe et fondu de la teinte verte seulement.
-- - Aucun son (accord du créateur nécessaire pour un son nouveau ; le revenu automatique est muet, UI/Feedback), aucune
--   vibration (l'effet peut revenir toutes les 2,5 s).
-- - Pas de boucle par image : signal de l'attribut + tweens (le défilement de Motion.CountUp dure < 1 s).
--
-- API :
--   IncomeLine.Mount(plate: GuiObject)   -- pose la ligne sous `plate` (cadre de la plaque d'argent) et la branche
--   IncomeLine.Gui(): GuiObject?          -- cadre fixe de la ligne (taille stable, pour les calculs de chevauchement)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ClientContract =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Types"):WaitForChild("ClientContract"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local IncomeLineRules = require(script.Parent:WaitForChild("IncomeLineRules"))
local Motion = require(script.Parent:WaitForChild("Motion"))

local K = CarnetTheme.Colors
local Z = CarnetTheme.Sizes
local ATTR = ClientContract.PlayerAttributes
local make = Components.make

local WIDTH = 280 -- entre la plaque (320) et le cartouche des skieurs (236) ; « +999 K €/min » tient en 30
local FLOAT_TEXT = 24
local GAIN_TINT = Color3.fromHex("DCEFC6") -- papier teinté de vert (retour à K.Paper en fondu)
local GAIN_INK = K.LevelFill -- vert plus vif pendant la hausse (gros texte : 3,9:1 sur le papier), retour à ForestInk

local player = Players.LocalPlayer

local IncomeLine = {}

local holder: Frame? = nil
local face: Frame? = nil
local value: TextLabel? = nil
local pop: UIScale? = nil
local glow: Frame? = nil
local floating: TextLabel? = nil
local connection: RBXScriptConnection? = nil
local state: IncomeLineRules.State = IncomeLineRules.New()
local active: { Tween } = {}

local function play(
	object: Instance,
	seconds: number,
	goal: { [string]: any },
	style: Enum.EasingStyle?,
	delay: number?
): Tween
	local tween = TweenService:Create(
		object,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay or 0),
		goal
	)
	table.insert(active, tween)
	tween.Completed:Once(function()
		local index = table.find(active, tween)
		if index then
			table.remove(active, index)
		end
	end)
	tween:Play()
	return tween
end

-- Arrête l'effet en cours (une nouvelle hausse repart d'un état propre, jamais deux rebonds empilés).
local function stopEffects()
	for _, tween in table.clone(active) do
		tween:Cancel()
	end
	table.clear(active)
	if floating then
		floating:Destroy()
		floating = nil
	end
	if pop then
		pop.Scale = 1
	end
	if glow then
		glow.BackgroundTransparency = 1
	end
end

-- Mise à jour discrète : si le chiffre défile encore vers le haut, il continue vers la nouvelle valeur ; sinon valeur
-- directe (Motion.CountUp de durée 0 annule un défilement en cours).
local function showQuiet(to: number)
	local label = value
	if label == nil then
		return
	end
	local current = Motion.CountShown(label)
	if current ~= nil and to > current then
		Motion.CountUp(label, current, to, { format = IncomeLineRules.Text })
	else
		Motion.CountUp(label, to, to, { format = IncomeLineRules.Text, duration = 0 })
	end
end

local function celebrate(change: IncomeLineRules.Change)
	local label, paper, scale, halo, frame = value, face, pop, glow, holder
	if label == nil or paper == nil or scale == nil or halo == nil or frame == nil then
		return
	end
	stopEffects()
	local look = IncomeLineRules.Look(Motion.IsCalm())
	-- Chiffre : défile depuis la valeur DÉJÀ affichée (jamais de saut) ; calme : valeur directe (Motion le gère aussi).
	local from = Motion.CountShown(label) or change.from
	Motion.CountUp(label, from, change.to, {
		format = IncomeLineRules.Text,
		duration = if look.count then nil else 0,
	})
	-- Teinte verte qui s'éteint (seul retour en mode calme).
	label.TextColor3 = GAIN_INK
	paper.BackgroundColor3 = GAIN_TINT
	play(label, look.tintSeconds, { TextColor3 = K.ForestInk }, Enum.EasingStyle.Sine)
	play(paper, look.tintSeconds, { BackgroundColor3 = K.Paper }, Enum.EasingStyle.Sine)
	-- Rebond : monte vite (0,1 s), redescend en « Back » (registre Playful de motion-design, gains).
	if look.bounce > 1 and look.bounceSeconds > 0 then
		local up = look.bounceSeconds * 0.35
		-- Enchaîné à la fin de la montée (deux tweens du même Scale lancés ensemble : le 2e annulerait le 1er).
		play(scale, up, { Scale = look.bounce }, Enum.EasingStyle.Quad).Completed:Once(
			function(status: Enum.PlaybackState)
				if status == Enum.PlaybackState.Completed then
					play(scale, look.bounceSeconds - up, { Scale = 1 }, Enum.EasingStyle.Back)
				end
			end
		)
	end
	-- Éclat vert : pastille derrière le papier qui s'élargit et s'efface.
	if look.glow and look.glowSeconds > 0 then
		halo.Size = UDim2.new(1, 8, 1, 8)
		halo.BackgroundTransparency = 0.45
		play(halo, look.glowSeconds, { Size = UDim2.new(1, 30, 1, 22), BackgroundTransparency = 1 })
	end
	-- « +Y €/min » à droite de la ligne : monte de quelques pixels et s'efface (lisible sur la neige : petit papier).
	local text = IncomeLineRules.GainText(change.gain)
	if look.float and look.floatSeconds > 0 and text ~= "" then
		local chip = make("TextLabel", {
			Name = "Gain",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(1, 10, 0.5, 0),
			Size = UDim2.fromOffset(0, 28),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = K.Paper,
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
			FontFace = CarnetTheme.Fonts.Numbers,
			TextSize = FLOAT_TEXT,
			TextColor3 = K.ForestInk,
			Text = text,
			ZIndex = 5,
		}, frame) :: TextLabel
		make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, chip)
		Components.corner(chip, 0.3)
		local edge = Components.stroke(chip, K.Leather, 1.5, "Edge")
		floating = chip
		play(chip, look.floatSeconds, { Position = UDim2.new(1, 10, 0.5, -look.floatRise) }, Enum.EasingStyle.Cubic)
		local fadeDelay = look.floatSeconds * 0.45
		local fade = look.floatSeconds - fadeDelay
		play(chip, fade, { TextTransparency = 1, BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, fadeDelay)
		local last = play(edge, fade, { Transparency = 1 }, Enum.EasingStyle.Quad, fadeDelay)
		last.Completed:Once(function()
			if floating == chip then
				floating = nil
			end
			chip:Destroy()
		end)
	end
end

local function refresh()
	if value == nil then
		return
	end
	local raw = player:GetAttribute(ATTR.IncomePerMinute)
	if typeof(raw) ~= "number" and state.shown == nil then
		return -- serveur pas encore branché : « 0 €/min » reste écrit, la 1re vraie valeur ne sera pas fêtée
	end
	local nextState, change = IncomeLineRules.Step(state, raw, os.clock())
	state = nextState
	if change.kind == "Rise" then
		local ok, err = pcall(celebrate, change)
		if not ok then
			warn(`[IncomeLine] effet : {err}`)
			showQuiet(change.to)
		end
	elseif change.kind == "First" then
		Motion.CountUp(value :: TextLabel, change.to, change.to, { format = IncomeLineRules.Text, duration = 0 })
	elseif change.kind == "Quiet" then
		showQuiet(change.to)
	end
end

function IncomeLine.Mount(plate: GuiObject)
	if connection then
		connection:Disconnect()
		connection = nil
	end
	stopEffects()
	if holder then
		holder:Destroy()
	end
	state = IncomeLineRules.New()
	-- Cadre FIXE (aucune échelle dessus) : sa taille ne bouge jamais pendant le rebond.
	local frame = make("Frame", {
		Name = "Income",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, Z.IncomeGap),
		Size = UDim2.fromOffset(WIDTH, Z.IncomeHeight),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, plate) :: Frame
	frame:SetAttribute(Components.BlocksPointer, true)
	local halo = make("Frame", {
		Name = "Glow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 8, 1, 8),
		BackgroundColor3 = K.LevelFillLight,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, frame) :: Frame
	Components.corner(halo, 0.5)
	local paper = make("Frame", {
		Name = "Face",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
	}, frame) :: Frame
	CarnetKit.DressPanel(paper, K.Leather, 2)
	Components.corner(paper, 0.5)
	local scale = make("UIScale", { Name = "IncomePop", Scale = 1 }, paper) :: UIScale
	local label = make("TextLabel", {
		Name = "Value",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -28, 1, -4),
		BackgroundTransparency = 1,
		FontFace = CarnetTheme.Fonts.Numbers,
		TextColor3 = K.ForestInk,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextWrapped = false,
		Text = IncomeLineRules.Text(0),
		ZIndex = 3,
	}, paper) :: TextLabel
	CarnetKit.FillText(label, Z.IncomeText, WIDTH - 28, 14)
	holder, face, value, pop, glow = frame, paper, label, scale, halo
	connection = player:GetAttributeChangedSignal(ATTR.IncomePerMinute):Connect(refresh)
	refresh() -- valeur initiale (un signal ne rejoue pas l'état) : « 0 €/min » si l'attribut n'est pas encore posé
end

function IncomeLine.Gui(): GuiObject?
	return holder
end

return IncomeLine
