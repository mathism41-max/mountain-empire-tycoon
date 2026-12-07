--!strict
-- MarcelLine : ligne du bas de l'écran « Marcel : … » (répliques M1 à M10 pendant les boutons du Réveil) tant que Marcel n'existe pas dans le monde (pas de bulle au-dessus de lui ni de caméra tournée vers lui). Propriétaire : lead-luau-developer (main sur src/client/UI ; relecture ui-ux).
-- Spécification : docs/narrative/CINEMATIQUE_OUVERTURE_V2.md v2.2 §5 et §8 (E3, DEC-053). Choix de la réplique :
-- Utilities/MarcelRules (pur) ; branchement : UI/Refonte (boucle à 5 Hz). Une ligne, 3 s, non bloquante, jamais
-- sélectionnable ; textes : Strings.Story.Marcel.Hint (sans nom de touche).
-- Retour PS5 du créateur (2026-12-07, relu par ui-ux) : la ligne collait à l'invite « [Carré] Acheter » (16 px) et,
-- longue, pouvait toucher le panneau des skieurs en taille d'interface Télévision. Elle est remontée (24 px au-dessus
-- de l'invite de 68 px) et bornée à LINE_MAX_W px de référence : au-delà, elle passe sur 2 lignes (vers le haut).

local Players = game:GetService("Players")

local Components = require(script.Parent:WaitForChild("Components"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors

local SHOW_SECONDS = 3
local DISPLAY_ORDER = 8 -- au-dessus du HUD de la refonte (7), sous le menu Construire (11)
-- Bas de la ligne : marge 36 + invite 68 + écart 24 (UI/RefonteHud, Utilities/HudLayout), pixels de référence 720.
local LINE_BOTTOM = 36 + 68 + 24
-- Largeur maximale : le panneau des skieurs (64 + 170 px à gauche) reste libre jusqu'à la taille Télévision (×1,2).
local LINE_MAX_W = 560

export type Deps = { getUiScalePreference: (() -> number)?, uiScaleChanged: any? }

local player = Players.LocalPlayer

local MarcelLine = {}

local screen: Components.ScaledScreen? = nil
local label: TextLabel? = nil
local token = 0

-- Texte d'une réplique (« {player} » = nom affiché du joueur), nil si inconnue.
function MarcelLine.Text(id: string): string?
	local lines = Strings.Story.Marcel.Hint :: { [string]: string }
	local text = lines[id]
	if text == nil then
		return nil
	end
	return Strings.Fill(Strings.Story.Marcel.Prefix, { line = Strings.StoryText(text, player.DisplayName) })
end

function MarcelLine.Show(id: string)
	local current = label
	local text = MarcelLine.Text(id)
	if current == nil or text == nil then
		return
	end
	token += 1
	local mine = token
	current.Text = text
	current.Visible = true
	current.TextTransparency = 1
	current.BackgroundTransparency = 1
	Components.tween(current, 0.25, { TextTransparency = 0, BackgroundTransparency = 0.25 })
	task.delay(SHOW_SECONDS, function()
		if mine == token and label then
			local tween = Components.tween(label, 0.3, { TextTransparency = 1, BackgroundTransparency = 1 })
			task.delay(if tween then 0.3 else 0, function()
				if mine == token and label then
					label.Visible = false
				end
			end)
		end
	end)
end

function MarcelLine.Hide()
	token += 1
	if label then
		label.Visible = false
	end
end

function MarcelLine.Init(deps: Deps)
	if screen then
		return
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local created = Components.scaledScreen(
		playerGui,
		"MET_MarcelLine",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	created.gui.Enabled = true -- l'écran reste allumé ; seule la ligne apparaît et disparaît
	screen = created
	local line = Components.make("TextLabel", {
		Name = "Line",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -LINE_BOTTOM),
		Size = UDim2.fromOffset(0, 44),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 1,
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Snow,
		TextScaled = false,
		TextSize = 26,
		TextWrapped = true,
		Text = "",
		Visible = false,
	}, created.root) :: TextLabel
	Components.corner(line, 0.3)
	Components.make("UIPadding", {
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16),
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
	}, line)
	Components.make("UISizeConstraint", { MaxSize = Vector2.new(LINE_MAX_W, math.huge) }, line)
	label = line
end

return MarcelLine
