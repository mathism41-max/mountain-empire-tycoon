--!strict
-- StepBar : rangée de pastilles d'une ligne d'amélioration ou d'une qualité d'employé, lisible de 1 à 30 pastilles (et au-delà, jusqu'à 64). Propriétaire : ui-ux.
-- Spécification : docs/ui/REFONTE_UI.md §8.1 (DEC-064, REEQUILIBRAGE_AMELIORATIONS annexe A).
-- - Jusqu'à 10 pastilles : ronds de 16 à 18 px (pleins Or ; vides = fond nuit + contour Givre), sans compteur.
-- - Au-delà : barre SEGMENTÉE (un segment par pastille, groupes de 5 séparés par un écart plus large) + compteur
--   « 12 / 20 » en gros texte (TextLabel fourni par l'appelant). Plein = Or opaque, vide = Givre très transparent :
--   l'écart de luminosité suffit sans la couleur (daltonisme), et le compteur donne le chiffre exact.
-- Tailles en pixels de RÉFÉRENCE (écran 1280 × 720) : l'UIScale du ScreenGui (Components.scaledScreen) agrandit tout.
-- Aucune animation : rien à couper pour « Réduire les mouvements ». Affichage seul, aucune décision.
-- - Palette (2026-12-09) : "Night" (défaut, fenêtres encore en « Nuit de chalet ») ou "Carnet" (DEC-076, carrousel
--   de prise en main) : pleins Or foncé, vides papier ombré cerclés de cuir. Mêmes formes, même écart de luminosité.

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors
local K = CarnetTheme.Colors
local make = Components.make

local StepBar = {}

StepBar.PipMax = 10 -- au-delà : barre segmentée + compteur
StepBar.Limit = 64 -- borne du schéma de sauvegarde (pastilles par ligne)

local PIP_GAP = 6
local PIP_MAX_SIZE = 18
local SEG_GAP = 2
local GROUP = 5
local GROUP_GAP = 3 -- écart ajouté entre deux groupes de 5
local EMPTY_SEG_TRANSPARENCY = 0.72

export type Slot = { x: number, width: number }

export type Palette = "Night" | "Carnet"

export type CellStyle = { color: Color3, transparency: number, stroke: Color3, strokeOn: boolean }

export type Bar = {
	frame: Frame,
	counter: TextLabel?,
	width: number,
	height: number,
	cells: { Frame },
	strokes: { UIStroke },
	palette: Palette,
}

-- Fonction pure (testable hors Studio) : couleur, transparence et contour d'une pastille (`pips` : ronds, sinon segment).
function StepBar.CellStyle(filled: boolean, pips: boolean, palette: Palette?): CellStyle
	local carnet = palette == "Carnet"
	local full = if carnet then K.GoldDeep else C.Gold
	local empty = if carnet then (if pips then K.PaperShade else K.Leather) else (if pips then C.NightDeep else C.Frost)
	return {
		color = if filled then full else empty,
		transparency = if filled then 0 elseif pips then (if carnet then 0 else 0.2) else EMPTY_SEG_TRANSPARENCY,
		stroke = if carnet then K.Leather else C.Frost,
		-- Contour seulement sur les ronds vides (un contour de 2 px écraserait un segment de 6 px).
		strokeOn = pips and not filled,
	}
end

-- Couleur du compteur « 12 / 20 » : vert quand la ligne est pleine, or sinon (encres sur le papier en Carnet).
function StepBar.CounterColor(full: boolean, palette: Palette?): Color3
	if palette == "Carnet" then
		return if full then K.ForestInk else K.GoldInk
	end
	return if full then C.Pine else C.Gold
end

-- Fonction pure (testable hors Studio) : position et largeur de chaque pastille dans une barre de `width` pixels.
-- Ronds (total <= PipMax) : diamètre commun, alignés à gauche. Segments : largeur répartie, groupes de 5 espacés.
function StepBar.Layout(total: number, width: number, height: number): ({ Slot }, boolean)
	local slots: { Slot } = {}
	local n = if total == total then math.clamp(math.floor(total), 0, StepBar.Limit) else 0
	if n == 0 or not (width > 0) then
		return slots, n <= StepBar.PipMax
	end
	if n <= StepBar.PipMax then
		local size = math.min(PIP_MAX_SIZE, height, math.floor((width - (n - 1) * PIP_GAP) / n))
		size = math.max(4, size)
		for index = 1, n do
			table.insert(slots, { x = (index - 1) * (size + PIP_GAP), width = size })
		end
		return slots, true
	end
	local groups = math.floor((n - 1) / GROUP)
	local free = width - (n - 1) * SEG_GAP - groups * GROUP_GAP
	local each = math.max(2, free / n)
	local x = 0
	for index = 1, n do
		local left = math.floor(x + 0.5)
		local right = math.floor(x + each + 0.5)
		table.insert(slots, { x = left, width = math.max(2, right - left) })
		x += each + SEG_GAP
		if index % GROUP == 0 then
			x += GROUP_GAP
		end
	end
	return slots, false
end

-- Texte du compteur (« 12 / 20 ») ; "" pour une ligne courte (les ronds suffisent).
function StepBar.CounterText(count: number, total: number): string
	if total <= StepBar.PipMax then
		return ""
	end
	return Strings.Fill(Strings.Refonte.Upgrades.StepCount, { count = count, total = total })
end

-- `props` : Name, Position (UDim2), width / height (pixels de référence), ZIndex, palette (défaut "Night") ;
-- `counter` : compteur optionnel.
function StepBar.new(
	parent: Instance,
	props: {
		name: string,
		position: UDim2,
		width: number,
		height: number,
		zIndex: number,
		palette: Palette?,
	},
	counter: TextLabel?
): Bar
	local frame = make("Frame", {
		Name = props.name,
		Position = props.position,
		Size = UDim2.fromOffset(props.width, props.height),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = props.zIndex,
	}, parent) :: Frame
	return {
		frame = frame,
		counter = counter,
		width = props.width,
		height = props.height,
		cells = {},
		strokes = {},
		palette = props.palette or "Night",
	}
end

local function cell(bar: Bar, index: number): (Frame, UIStroke)
	local existing = bar.cells[index]
	if existing then
		return existing, bar.strokes[index]
	end
	local frame = make("Frame", {
		Name = `Step{index}`,
		BorderSizePixel = 0,
		ZIndex = bar.frame.ZIndex,
	}, bar.frame) :: Frame
	make("UICorner", { Name = "Corner", CornerRadius = UDim.new(0.25, 0) }, frame)
	local stroke = Components.stroke(frame, C.Frost, 2, "Empty")
	bar.cells[index] = frame
	bar.strokes[index] = stroke
	return frame, stroke
end

-- Affiche `count` pastilles achetées sur `total`.
function StepBar.Set(bar: Bar, count: number, total: number)
	local t = if total == total then math.clamp(math.floor(total), 0, StepBar.Limit) else 0
	local c = if count == count then math.clamp(math.floor(count), 0, t) else 0
	local slots, pips = StepBar.Layout(t, bar.width, bar.height)
	for index, slot in slots do
		local frame, stroke = cell(bar, index)
		local filled = index <= c
		frame.Visible = true
		local size = if pips then slot.width else bar.height
		frame.Position = UDim2.fromOffset(slot.x, math.floor((bar.height - size) / 2))
		frame.Size = UDim2.fromOffset(slot.width, size)
		local corner = frame:FindFirstChild("Corner") :: UICorner?
		if corner then
			corner.CornerRadius = UDim.new(if pips then 0.5 else 0.25, 0)
		end
		local style = StepBar.CellStyle(filled, pips, bar.palette)
		frame.BackgroundColor3 = style.color
		frame.BackgroundTransparency = style.transparency
		stroke.Color = style.stroke
		stroke.Enabled = style.strokeOn
	end
	for index = #slots + 1, #bar.cells do
		bar.cells[index].Visible = false
	end
	local counter = bar.counter
	if counter then
		counter.Text = StepBar.CounterText(c, t)
		counter.Visible = counter.Text ~= ""
		counter.TextColor3 = StepBar.CounterColor(c >= t, bar.palette)
	end
end

return StepBar
