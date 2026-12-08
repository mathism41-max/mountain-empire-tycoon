--!strict
-- StepBar : rangée de pastilles d'une ligne d'amélioration ou d'une qualité d'employé, lisible de 1 à 30 pastilles (et au-delà, jusqu'à 64). Propriétaire : ui-ux.
-- Spécification : docs/ui/REFONTE_UI.md §8.1 (DEC-064, REEQUILIBRAGE_AMELIORATIONS annexe A).
-- - Jusqu'à 10 pastilles : ronds de 16 à 18 px (pleins Or ; vides = fond nuit + contour Givre), sans compteur.
-- - Au-delà : barre SEGMENTÉE (un segment par pastille, groupes de 5 séparés par un écart plus large) + compteur
--   « 12 / 20 » en gros texte (TextLabel fourni par l'appelant). Plein = Or opaque, vide = Givre très transparent :
--   l'écart de luminosité suffit sans la couleur (daltonisme), et le compteur donne le chiffre exact.
-- Tailles en pixels de RÉFÉRENCE (écran 1280 × 720) : l'UIScale du ScreenGui (Components.scaledScreen) agrandit tout.
-- Aucune animation : rien à couper pour « Réduire les mouvements ». Affichage seul, aucune décision.

local Components = require(script.Parent:WaitForChild("Components"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors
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

export type Bar = {
	frame: Frame,
	counter: TextLabel?,
	width: number,
	height: number,
	cells: { Frame },
	strokes: { UIStroke },
}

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

-- `props` : Name, Position (UDim2), width / height (pixels de référence), ZIndex ; `counter` : compteur optionnel.
function StepBar.new(
	parent: Instance,
	props: { name: string, position: UDim2, width: number, height: number, zIndex: number },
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
		frame.BackgroundColor3 = if filled then C.Gold elseif pips then C.NightDeep else C.Frost
		frame.BackgroundTransparency = if filled then 0 elseif pips then 0.2 else EMPTY_SEG_TRANSPARENCY
		-- Contour seulement sur les ronds vides (un contour de 2 px écraserait un segment de 6 px).
		stroke.Enabled = pips and not filled
	end
	for index = #slots + 1, #bar.cells do
		bar.cells[index].Visible = false
	end
	local counter = bar.counter
	if counter then
		counter.Text = StepBar.CounterText(c, t)
		counter.Visible = counter.Text ~= ""
		counter.TextColor3 = if c >= t then C.Pine else C.Gold
	end
end

return StepBar
