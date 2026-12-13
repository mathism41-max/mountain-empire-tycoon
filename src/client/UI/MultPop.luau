--!strict
-- MultPop : étiquette « +x % » qui monte d'une carte quand le joueur achète un bonus qui multiplie la recette (DEC-172, DEC-173, lot 5). Propriétaire : ui-ux.
-- Spécification : docs/ui/HUD.md §14.6. Appelé par UI/UpgradePanel (réponse StepBuy réussie) ; texte Strings.Carnet.Income.
-- Motion design (registre « Playful » des gains, skill motion-design) :
-- - couche principale : l'étiquette de cuir à chiffres dorés (même matière que le badge « ×2 » de UI/IncomeLine) apparaît
--   en « Back Out » (échelle 0,6 -> 1, 0,25 s, dépassement ≈ 10 %) et monte de 18 px (Cubic Out, 0,9 s) ;
-- - sortie : fondu « In Quad » de 0,3 s, lancé à 0,6 s (sortie plus courte que l'entrée) ; détruite à la fin ;
-- - pas de couche ambiante (sobriété, DEC-113) ; le compteur « €/s » du HUD fête déjà la hausse (UI/IncomeLine).
-- - « Réduire les mouvements » (UI/Motion.IsCalm) : ni échelle ni montée : fondu d'entrée 0,15 s, 0,5 s visible, fondu
--   de sortie 0,15 s.
-- Aucun son (le son « Upgrade » de l'achat suffit), aucune boucle par image. Clear() détruit les étiquettes en cours
-- (fermeture de la fenêtre).
--
-- API :
--   MultPop.Play(parent: GuiObject, pct: string, at: UDim2)   -- `pct` = « 6,2 » ; `at` = bas-centre de l'étiquette
--   MultPop.Clear()

local TweenService = game:GetService("TweenService")

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local T = Strings.Carnet.Income

local TEXT = 22
local HEIGHT = 30
local RISE = 18
local MAX_LIVE = 4 -- achats très rapprochés : les plus anciennes partent tout de suite

local MultPop = {}

local live: { TextLabel } = {}

local function forget(chip: TextLabel)
	local index = table.find(live, chip)
	if index then
		table.remove(live, index)
	end
	chip:Destroy()
end

local function tween(
	object: Instance,
	seconds: number,
	goal: { [string]: any },
	style: Enum.EasingStyle,
	direction: Enum.EasingDirection,
	delay: number?
): Tween
	local t = TweenService:Create(object, TweenInfo.new(seconds, style, direction, 0, false, delay or 0), goal)
	t:Play()
	return t
end

function MultPop.Play(parent: GuiObject, pct: string, at: UDim2)
	if typeof(pct) ~= "string" or pct == "" or parent.Parent == nil then
		return
	end
	while #live >= MAX_LIVE do
		forget(live[1])
	end
	local calm = Motion.IsCalm()
	local chip = Components.make("TextLabel", {
		Name = "MultPop",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = at,
		Size = UDim2.fromOffset(0, HEIGHT),
		AutomaticSize = Enum.AutomaticSize.X,
		Rotation = -6,
		BackgroundColor3 = K.Leather,
		BackgroundTransparency = if calm then 1 else 0,
		BorderSizePixel = 0,
		FontFace = CarnetTheme.Fonts.Numbers,
		TextSize = TEXT,
		TextColor3 = K.Gold, -- or sur cuir (4,5:1, gros chiffres)
		TextTransparency = if calm then 1 else 0,
		Text = Strings.Fill(T.MultPop, { pct = pct }),
		ZIndex = 26,
	}, parent) :: TextLabel
	Components.make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, chip)
	Components.corner(chip, 0.3)
	local edge = Components.stroke(chip, K.Brass, 1.5, "Edge")
	edge.Transparency = if calm then 1 else 0
	table.insert(live, chip)
	local last: Tween
	if calm then
		local fadeIn = TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		TweenService:Create(chip, fadeIn, { TextTransparency = 0, BackgroundTransparency = 0 }):Play()
		TweenService:Create(edge, fadeIn, { Transparency = 0 }):Play()
		local hold = 0.65
		tween(
			chip,
			0.15,
			{ TextTransparency = 1, BackgroundTransparency = 1 },
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.In,
			hold
		)
		last = tween(edge, 0.15, { Transparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In, hold)
	else
		local scale = Components.make("UIScale", { Scale = 0.6 }, chip) :: UIScale
		tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		tween(
			chip,
			0.9,
			{ Position = at + UDim2.fromOffset(0, -RISE) },
			Enum.EasingStyle.Cubic,
			Enum.EasingDirection.Out
		)
		tween(
			chip,
			0.3,
			{ TextTransparency = 1, BackgroundTransparency = 1 },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In,
			0.6
		)
		last = tween(edge, 0.3, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.6)
	end
	last.Completed:Once(function()
		if chip.Parent ~= nil then
			forget(chip)
		end
	end)
end

function MultPop.Clear()
	for _, chip in table.clone(live) do
		forget(chip)
	end
	table.clear(live)
end

return MultPop
