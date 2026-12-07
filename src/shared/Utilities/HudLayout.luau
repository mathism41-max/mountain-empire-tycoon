--!strict
-- HudLayout : règles PURES de mise en page du HUD de la refonte (référence 1280 × 720) : marges uniques de la zone sûre TV, colonne droite (étoiles, niveau, boosts), largeur de la planche « Réveil de la station ». Propriétaire : lead-luau-developer.
-- Source : docs/ui/RELECTURE_REFONTE_2026-12-07.md §2 (constats 1, 2, 3, 7) et REFONTE_UI.md §3 : 64 px à gauche et à
-- droite, 36 px en haut et en bas, sur TOUS les appareils ; colonne droite unique de 190 px alignée sur le bord droit
-- des étoiles ; planche = min(600, largeur utile − 2 × (64 + 190 + 16)), plancher 480 (titre 180, barre 120).
-- Testé par tests/unit/PadP5.spec ; appliqué par UI/RefonteHud.

local HudLayout = {}

HudLayout.MarginX = 64
HudLayout.MarginY = 36
HudLayout.RightColumn = 190 -- largeur des étoiles et du niveau
HudLayout.ColumnGap = 16 -- écart minimal planche / colonnes
HudLayout.RowHeight = 56 -- étoiles et niveau
HudLayout.RowGap = 8
HudLayout.Tile = 72
HudLayout.BoostTop = 220
HudLayout.BoostStep = 132 -- tuile 72 + 4 + étiquette 26 + 30
HudLayout.BoostLabelWidth = 120
HudLayout.BoostLabelHeight = 26
HudLayout.BoardMax = 600
HudLayout.BoardMin = 480

export type Board = {
	width: number,
	title: number, -- largeur du titre
	bar: number, -- largeur de la barre
	count: number, -- largeur du compteur « 9 / 43 »
	trackX: number,
	countX: number,
	goalX: number, -- carnet d'Émile (40 px)
}

-- Haut de la ligne du niveau (sous les étoiles).
function HudLayout.LevelTop(): number
	return HudLayout.MarginY + HudLayout.RowHeight + HudLayout.RowGap
end

-- Haut de la tuile du boost n° index (1, 2).
function HudLayout.BoostY(index: number): number
	return HudLayout.BoostTop + (index - 1) * HudLayout.BoostStep
end

-- Planche « Réveil de la station » pour une largeur utile (pixels de référence = largeur écran / UIScale).
function HudLayout.Board(usableWidth: number): Board
	local free = if usableWidth == usableWidth
		then usableWidth - 2 * (HudLayout.MarginX + HudLayout.RightColumn + HudLayout.ColumnGap)
		else HudLayout.BoardMax
	local width = math.clamp(math.floor(free), HudLayout.BoardMin, HudLayout.BoardMax)
	local k = (HudLayout.BoardMax - width) / (HudLayout.BoardMax - HudLayout.BoardMin)
	local title = math.floor(220 - 40 * k + 0.5)
	local bar = math.floor(170 - 50 * k + 0.5)
	local count = width - 130 - title - bar -- 12 + 36 + 6 (lanterne) + 10 + 8 + 6 + 40 + 12 = 130
	local trackX = 54 + title + 10
	local countX = trackX + bar + 8
	return {
		width = width,
		title = title,
		bar = bar,
		count = count,
		trackX = trackX,
		countX = countX,
		goalX = countX + count + 6,
	}
end

return table.freeze(HudLayout)
