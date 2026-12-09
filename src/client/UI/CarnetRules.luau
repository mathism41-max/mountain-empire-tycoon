--!strict
-- CarnetRules : règles PURES du HUD « Carnet d'Émile » (lot 1) : barres de réputation et de niveau, place de Paramètres à côté des boutons de Roblox, plaques du haut, colonne de médaillons et leurs états. Propriétaire : ui-ux.
-- Spécification : docs/ui/STYLE_CARNET_EMILE.md §4 et §5 (DEC-076). Aucun service, aucune Instance : testé par
-- tests/unit/Carnet1.spec.luau. Appliqué par UI/RefonteHud (via UI/CarnetKit).
--
-- Repères : pixels de RÉFÉRENCE (écran 1280 × 720 mis à l'échelle par UIScale) comptés depuis le HAUT de l'écran entier
-- (ScreenGui sans marge : ScreenInsets None), sauf `TopbarRect` en pixels réels (GuiService.TopbarInset).
-- - Paramètres : juste après la zone des boutons de Roblox, même taille et même ligne que ces boutons (barre de Roblox
--   présente : PC, mobile) ; sans barre (console, ou barre masquée) : médaillon dans la zone sûre télé, en haut à gauche.
-- - Plaques (argent, réputation, niveau) : centrées, sur la ligne de Paramètres, jamais à gauche de son étiquette.
-- - Colonne gauche : sous la bande du haut, dans la zone sûre ; se resserre sur un écran bas, jamais sous 70 px.
-- - Barres : réputation = progrès vers la prochaine étoile (seuils de Config/Economy.Reputation.Stars, DEC-068) ;
--   toutes les étoiles : barre pleine. Niveau = XP / XP du niveau. Valeur absente ou invalide : barre vide.

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))

local Z = CarnetTheme.Sizes

local REF_W, REF_H = 1280, 720
local MIN_TOP = 4 -- jamais collé au bord haut de l'écran (px de référence)
local SETTINGS_LABEL_W = 130 -- « PARAMÈTRES » en 18 px (CarnetRules.LabelWidth), à l'échelle du médaillon
local COLUMN_BOTTOM_FREE = 120 -- bas gauche libre : ligne du Guide des Neiges, joystick tactile

export type TopbarRect = { x: number, y: number, w: number, h: number } -- GuiService.TopbarInset, pixels réels

export type Box = { x: number, y: number, w: number, h: number }

export type TopRow = {
	mode: "Topbar" | "Safe",
	settings: Box, -- médaillon Paramètres
	settingsLabel: Box,
	money: Box,
	reputation: Box,
	level: Box,
	bandBottom: number, -- bas de la bande du haut (plaques + cartouches + étiquette de Paramètres)
	overflow: boolean, -- vrai si les plaques débordent à droite (écran trop étroit : à voir en Play)
}

export type Progress = { share: number, stars: number, total: number, value: number, nextAt: number? }

export type MedallionState = "Normal" | "Locked" | "Hidden"

local CarnetRules = {}

-- Part du diamètre d'un médaillon recouverte par le haut de son étiquette (planche 101 : l'étiquette chevauche le bas).
CarnetRules.LabelOverlapShare = 0.15

-- Ordre de la colonne gauche (planche 101). "Shop" devient "Gift" tant que la Boutique n'existe pas (§4.2).
CarnetRules.ColumnOrder = table.freeze({ "Shop", "Build", "Map", "Station", "Journal" })

local function finite(value: any): boolean
	return typeof(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function num(value: any): number
	return if finite(value) then value else 0
end

-- Facteur d'échelle du HUD : même formule que Components.scaledScreen (zone sous la barre de Roblox), réglage
-- « Taille de l'interface » compris (0,5 à 2), borné à [0,4 ; 3].
function CarnetRules.Scale(width: number, height: number, topInset: number, preference: number?): number
	local w, h = num(width), num(height) - num(topInset)
	if w <= 0 or h <= 0 then
		return 1
	end
	local factor = if finite(preference) then math.clamp(preference :: number, 0.5, 2) else 1
	return math.clamp(math.min(w / REF_W, h / REF_H) * factor, 0.4, 3)
end

-- Barre de réputation : part du chemin entre l'étoile acquise et la suivante. `stars` (attribut Stars) ne redescend
-- jamais, la réputation si : sous le seuil de l'étoile acquise, la barre est vide (jamais négative).
function CarnetRules.Reputation(reputation: any, stars: any, thresholds: { number }): Progress
	local total = #thresholds
	local count = math.clamp(math.floor(num(stars)), 0, total)
	local value = math.clamp(num(reputation), 0, 100)
	local shown = math.floor(value + 0.5)
	if total == 0 or count >= total then
		return { share = if total == 0 then 0 else 1, stars = count, total = total, value = shown, nextAt = nil }
	end
	local previous = if count > 0 then thresholds[count] else 0
	local nextAt = thresholds[count + 1]
	local span = nextAt - previous
	local share = if span > 0 then math.clamp((value - previous) / span, 0, 1) else 0
	return { share = share, stars = count, total = total, value = shown, nextAt = nextAt }
end

-- Barre de niveau : XP du niveau / XP nécessaire. `needed` absent ou nul : barre vide, pas de texte d'XP.
function CarnetRules.Level(xp: any, needed: any): (number, boolean)
	local have, need = math.max(0, num(xp)), num(needed)
	if need <= 0 then
		return 0, false
	end
	return math.clamp(have / need, 0, 1), true
end

-- Ligne du haut : Paramètres puis les trois plaques. `topbar` : GuiService.TopbarInset (nil ou hauteur < 24 px :
-- pas de barre de Roblox, ex. console). `width`, `height` : taille réelle de l'écran ; `scale` : CarnetRules.Scale.
function CarnetRules.TopRow(width: number, height: number, scale: number, topbar: TopbarRect?): TopRow
	local s = if finite(scale) and scale > 0 then scale else 1
	local refW = math.max(num(width) / s, REF_W * 0.5)
	local hasBar = topbar ~= nil and num(topbar.h) >= 24 and num(topbar.w) > 0
	local settings: Box
	local maxRight = refW - Z.SafeX
	local mode: "Topbar" | "Safe" = "Safe"
	if hasBar then
		local bar = topbar :: TopbarRect
		mode = "Topbar"
		local sizeReal = math.min(Z.RobloxButton, num(bar.h) - 4)
		settings = {
			x = (num(bar.x) + Z.RobloxGap) / s,
			y = (num(bar.y) + (num(bar.h) - sizeReal) / 2) / s,
			w = sizeReal / s,
			h = sizeReal / s,
		}
		maxRight = math.min(maxRight, (num(bar.x) + num(bar.w)) / s)
	else
		settings = { x = Z.SafeX, y = Z.SafeY, w = Z.Medallion, h = Z.Medallion }
	end
	-- Étiquette à l'échelle du médaillon (CarnetKit.SizeMedallion), centrée dessous, jamais hors de l'écran à gauche.
	local k = settings.w / Z.Medallion
	local labelW = SETTINGS_LABEL_W * k
	local settingsLabel = {
		x = math.max(MIN_TOP, settings.x + settings.w / 2 - labelW / 2),
		y = settings.y + settings.h - settings.h * CarnetRules.LabelOverlapShare,
		w = labelW,
		h = Z.MedallionLabelHeight * k,
	}
	-- Plaques : centrées sur l'écran, alignées sur le milieu du médaillon (jamais au-dessus de MIN_TOP).
	local total = Z.MoneyWidth + Z.ReputationWidth + Z.LevelWidth + 2 * Z.PlateGap
	local minX = math.max(settings.x + settings.w, settingsLabel.x + settingsLabel.w) + 16
	local x0 = math.max(refW / 2 - total / 2, minX)
	local top = math.max(MIN_TOP, settings.y + (settings.h - Z.PlateHeight) / 2)
	local money = { x = x0, y = top, w = Z.MoneyWidth, h = Z.PlateHeight }
	local reputation = { x = money.x + money.w + Z.PlateGap, y = top, w = Z.ReputationWidth, h = Z.PlateHeight }
	local level = { x = reputation.x + reputation.w + Z.PlateGap, y = top, w = Z.LevelWidth, h = Z.PlateHeight }
	local plateBottom = top + Z.PlateHeight + Z.TabHeight - Z.TabOverlap
	return {
		mode = mode,
		settings = settings,
		settingsLabel = settingsLabel,
		money = money,
		reputation = reputation,
		level = level,
		bandBottom = math.max(plateBottom, settingsLabel.y + settingsLabel.h),
		overflow = level.x + level.w > maxRight,
	}
end

-- Clé de la 1re case de la colonne : la Boutique si elle existe, sinon le cadeau du jour (même place, §4.2).
function CarnetRules.ColumnKeys(hasShop: boolean): { string }
	local keys = table.clone(CarnetRules.ColumnOrder) :: { string }
	if not hasShop then
		keys[1] = "Gift"
	end
	return keys
end

-- État d'un médaillon : sans action branchée, il n'existe pas (caché, la colonne se resserre) ; « Construire » est
-- verrouillé (cadenas + raison à la pression) tant que le carnet d'Émile n'est pas reçu (phase "FreeBuild").
function CarnetRules.MedallionState(key: string, hasHandler: boolean, phase: string?): MedallionState
	if not hasHandler then
		return "Hidden"
	end
	if key == "Build" and phase ~= "FreeBuild" then
		return "Locked"
	end
	return "Normal"
end

-- Haut de chaque médaillon visible (clés dans l'ordre), sous `bandBottom`, pour une hauteur de référence `refHeight`.
-- Le pas se resserre (84 -> 70 px) si la colonne ne tient pas au-dessus du bas gauche réservé.
function CarnetRules.Column(keys: { string }, bandBottom: number, refHeight: number): { [string]: number }
	local tops: { [string]: number } = {}
	local count = #keys
	if count == 0 then
		return tops
	end
	local first = num(bandBottom) + Z.BandGap + 8
	local limit = math.max(num(refHeight), REF_H * 0.5) - Z.SafeY - COLUMN_BOTTOM_FREE
	local fit = math.floor((limit - first) / count)
	local step = math.clamp(fit, Z.ColumnStepMin, Z.ColumnStep)
	for index, key in keys do
		tops[key] = first + (index - 1) * step
	end
	return tops
end

-- Centre horizontal de la colonne : l'étiquette la plus large tient dans la zone sûre.
function CarnetRules.ColumnCenterX(): number
	return Z.SafeX + Z.MedallionLabelWidth / 2
end

-- Largeur d'une étiquette de médaillon (Kalam Bold 18 px, capitales : ~11 px par lettre + 10 px de chaque côté),
-- bornée à [64 ; MedallionLabelWidth]. Le texte se réduit (TextScaled) s'il ne tient pas.
function CarnetRules.LabelWidth(text: string): number
	local letters = utf8.len(text) or #text
	return math.clamp(letters * 11 + 20, 64, Z.MedallionLabelWidth)
end

-- Cartouche des skieurs : clé de texte au singulier (0 ou 1) ou au pluriel.
function CarnetRules.SkiersKey(count: number): "SkiersOne" | "SkiersMany"
	return if num(count) <= 1 then "SkiersOne" else "SkiersMany"
end

return table.freeze(CarnetRules)
