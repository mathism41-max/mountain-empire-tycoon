--!strict
-- CarnetRules : règles PURES du HUD « Carnet d'Émile » (lot 1) : barres de réputation et de niveau, place de Paramètres à côté des boutons de Roblox, plaques du haut, colonne de médaillons et leurs états. Propriétaire : ui-ux.
-- Spécification : docs/ui/STYLE_CARNET_EMILE.md §4 et §5 (DEC-076). Aucun service, aucune Instance : testé par
-- tests/unit/Carnet1.spec.luau. Appliqué par UI/RefonteHud (via UI/CarnetKit).
--
-- Repères : pixels de RÉFÉRENCE (écran 1280 × 720 mis à l'échelle par UIScale) comptés depuis le HAUT de l'écran entier
-- (ScreenGui sans marge : ScreenInsets None), sauf `TopbarRect` en pixels réels (GuiService.TopbarInset).
-- - Paramètres : juste après la zone des boutons de Roblox, même taille et même ligne que ces boutons (barre de Roblox
--   présente : PC, mobile) ; sans barre (console, ou barre masquée) : médaillon dans la zone sûre télé, en haut à gauche.
-- - Plaques (4e essai du créateur, 2026-12-10) : l'argent seul, plus grand, centré sur l'écran ; réputation (au bord) et
--   niveau (à sa gauche, il apparaît plus tard) en haut à droite, dans la zone sûre et la barre de Roblox ; tous sur la
--   ligne de Paramètres, jamais à gauche de son étiquette. Pas la place à droite de l'argent (écran étroit, Taille
--   d'interface 200 %) : réputation et niveau passent sur une 2e rangée, alignés à droite, sous l'argent.
-- - Colonne gauche : sous la bande du haut ET sous la fenêtre du chat de Roblox (barre présente : PC, mobile), dans la
--   zone sûre ; étiquette SOUS le médaillon (jamais de chevauchement, Play du 2026-12-09) ; sur un écran bas, l'écart
--   puis le diamètre se réduisent (64 -> 48 px).
-- - Barres : réputation = progrès vers la prochaine étoile (seuils de Config/Economy.Reputation.Stars, DEC-068) ;
--   toutes les étoiles : barre pleine. Niveau = XP / XP du niveau. Valeur absente ou invalide : barre vide.

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))

local Z = CarnetTheme.Sizes

local REF_W, REF_H = 1280, 720
local MIN_TOP = 4 -- jamais collé au bord haut de l'écran (px de référence)
local SETTINGS_LABEL_W = 130 -- « PARAMÈTRES » en 18 px (CarnetRules.LabelWidth), à l'échelle du médaillon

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
	stacked: boolean, -- vrai si réputation et niveau sont passés sur une 2e rangée (pas la place à droite de l'argent)
}

export type Progress = { share: number, stars: number, total: number, value: number, nextAt: number? }

export type MedallionState = "Normal" | "Locked" | "Hidden"

local CarnetRules = {}

-- Écart entre le bas d'un médaillon et le haut de son étiquette, en part du diamètre (la pastille de touche, en bas à
-- droite, dépasse de 6 % : l'étiquette reste dessous).
CarnetRules.LabelGapShare = Z.MedallionLabelGap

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
		-- Même taille que les boutons de Roblox, centré dans la barre, jamais à moins de 4 px réels du haut.
		local sizeReal = math.max(16, math.min(Z.RobloxButton, num(bar.h) - 8))
		settings = {
			x = (num(bar.x) + Z.RobloxGap) / s,
			y = math.max(num(bar.y) + 4, num(bar.y) + (num(bar.h) - sizeReal) / 2) / s,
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
		y = settings.y + settings.h * (1 + CarnetRules.LabelGapShare),
		w = labelW,
		h = Z.MedallionLabelHeight * k,
	}
	-- Argent : centré sur l'écran, milieu aligné sur le médaillon de Paramètres (jamais au-dessus de MIN_TOP).
	local minX = math.max(settings.x + settings.w, settingsLabel.x + settingsLabel.w) + 16
	local tab = Z.TabHeight - Z.TabOverlap
	-- Créateur (2026-12-12) : plus de cartouche sous l'argent ; la ligne des gains par seconde (DEC-162, DEC-163,
	-- UI/IncomeLine) est posée juste sous la plaque.
	local income = Z.IncomeGap + Z.IncomeHeight
	local moneyTop = math.max(MIN_TOP, settings.y + (settings.h - Z.MoneyHeight) / 2)
	local money = {
		x = math.max(refW / 2 - Z.MoneyWidth / 2, minX),
		y = moneyTop,
		w = Z.MoneyWidth,
		h = Z.MoneyHeight,
	}
	-- Réputation au bord droit, niveau à sa gauche : même ligne si la place est libre à droite de l'argent.
	local rightW = Z.LevelWidth + Z.PlateGap + Z.ReputationWidth
	local right = math.min(maxRight, refW - Z.SafeX)
	local x0 = right - rightW
	local top = math.max(MIN_TOP, settings.y + (settings.h - Z.PlateHeight) / 2)
	local stacked = x0 < money.x + money.w + Z.PlateGap
	if stacked then
		-- 2e rangée sous l'argent (et la ligne des gains, DEC-162), alignée sur le bord droit de la zone sûre.
		right = refW - Z.SafeX
		x0 = math.max(right - rightW, minX)
		top = moneyTop + Z.MoneyHeight + income + Z.BandGap
	end
	local level = { x = x0, y = top, w = Z.LevelWidth, h = Z.PlateHeight }
	local reputation = { x = x0 + Z.LevelWidth + Z.PlateGap, y = top, w = Z.ReputationWidth, h = Z.PlateHeight }
	-- La ligne des gains, centrée sous l'argent, ne compte pas pour la colonne gauche (elle est au centre, la colonne au
	-- bord gauche) : `bandBottom` garde le bas des plaques ; UI/RefonteHud pose la planche du Réveil sous la ligne mesurée.
	local bottom = math.max(moneyTop + Z.MoneyHeight, top + Z.PlateHeight + tab)
	return {
		mode = mode,
		settings = settings,
		settingsLabel = settingsLabel,
		money = money,
		reputation = reputation,
		level = level,
		bandBottom = math.max(bottom, settingsLabel.y + settingsLabel.h),
		overflow = money.x + money.w > maxRight or reputation.x + reputation.w > refW - Z.SafeX + 1e-6,
		stacked = stacked,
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
-- DEC-156 point 5 : `giftsOpened` = attribut DailyStreak ; le médaillon "Gift" (Boutique) reste caché tant que le tout
-- 1er cadeau n'est pas ouvert (0) ; absent (nil, profil pas encore publié) : comportement d'avant (montré).
-- Nouveau début (point 5 du 2026-12-11, UI/HudRevealRules) : `revealed` faux = pas encore apparu (caché) ; nil ou vrai :
-- règles d'avant.
-- Test PS5 du créateur (2026-12-12 : cadeau ouvert tout seul, fenêtre fermée, plus aucun moyen de la rouvrir) :
-- `giftReady` vrai (le serveur dit le cadeau prêt, attribut DailyReadyAt passé) montre la Boutique même avant le 1er
-- cadeau ouvert : son médaillon rouvre la fenêtre « Cadeau du jour ».
function CarnetRules.MedallionState(
	key: string,
	hasHandler: boolean,
	phase: string?,
	giftsOpened: number?,
	revealed: boolean?,
	giftReady: boolean?
): MedallionState
	if not hasHandler or revealed == false then
		return "Hidden"
	end
	if key == "Gift" and giftsOpened ~= nil and giftsOpened < 1 and giftReady ~= true then
		return "Hidden"
	end
	if key == "Build" and phase ~= "FreeBuild" then
		return "Locked"
	end
	return "Normal"
end

-- Haut de la colonne (pixels de référence) : sous la bande du haut et, s'il est donné, sous le bas de la fenêtre du chat
-- de Roblox (`chatBottomReal`, pixels réels depuis le haut de l'écran ; ignoré sans barre de Roblox : console).
function CarnetRules.ColumnTop(row: TopRow, scale: number, chatBottomReal: number?): number
	local s = if finite(scale) and scale > 0 then scale else 1
	local top = row.bandBottom + Z.BandGap + 8
	if row.mode == "Topbar" and finite(chatBottomReal) and (chatBottomReal :: number) > 0 then
		top = math.max(top, (chatBottomReal :: number) / s + Z.ChatGap)
	end
	return top
end

-- Hauteur d'une case de la colonne (médaillon + écart + étiquette) pour un diamètre `d`.
function CarnetRules.SlotHeight(d: number): number
	return d + math.ceil(d * CarnetRules.LabelGapShare) + Z.MedallionLabelHeight
end

export type ColumnLayout = { tops: { [string]: number }, diameter: number, overflow: boolean }

-- Colonne de médaillons visibles (clés dans l'ordre) à partir de `top`, pour une hauteur de référence `refHeight`.
-- Trop haute : l'écart se réduit (10 -> 4), puis le diamètre (72 -> 48) ; si elle ne tient toujours pas : overflow.
function CarnetRules.Column(keys: { string }, top: number, refHeight: number): ColumnLayout
	local tops: { [string]: number } = {}
	local count = #keys
	local d = Z.ColumnMedallion
	if count == 0 then
		return { tops = tops, diameter = d, overflow = false }
	end
	local first = num(top)
	local avail = math.max(num(refHeight), REF_H * 0.5) - Z.SafeY - Z.ColumnBottomFree - first
	local gaps = math.max(count - 1, 1)
	local spacing = Z.ColumnSpacing
	if count * CarnetRules.SlotHeight(d) + (count - 1) * spacing > avail then
		spacing = math.max(Z.ColumnSpacingMin, math.floor((avail - count * CarnetRules.SlotHeight(d)) / gaps))
	end
	while d > Z.MedallionMin and count * CarnetRules.SlotHeight(d) + (count - 1) * spacing > avail do
		d -= 2
	end
	local step = CarnetRules.SlotHeight(d) + spacing
	for index, key in keys do
		tops[key] = first + (index - 1) * step
	end
	local bottom = first + count * CarnetRules.SlotHeight(d) + (count - 1) * spacing
	return { tops = tops, diameter = d, overflow = bottom > first + avail }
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

-- Nombre de skieurs (Ma station, onglet Station, depuis le 2026-12-12) : clé de texte au singulier (0 ou 1) ou au pluriel.
function CarnetRules.SkiersKey(count: number): "SkiersOne" | "SkiersMany"
	return if num(count) <= 1 then "SkiersOne" else "SkiersMany"
end

-- Carte d'un jour du cadeau (UI/DailyGift, lot 3) : jour du jour = contour or foncé épais et carte soulevée (si prêt) ;
-- jour pris = papier ombré + coche (la coche et le mot portent l'état, jamais la couleur seule) ; jour 7 = bord de
-- laiton ; sinon bord de cuir. Encre du titre : or d'encre pour le jour 7, encre sinon.
export type DayCard = { edge: Color3, thickness: number, face: Color3, scale: number, titleInk: Color3 }

function CarnetRules.DayCard(taken: boolean, current: boolean, ready: boolean, big: boolean): DayCard
	local K = CarnetTheme.Colors
	local edge = if current then K.GoldDeep elseif big then K.Brass else K.Leather
	return {
		edge = edge,
		thickness = if current then 4 else 2,
		face = if taken then K.PaperShade elseif big then K.PaperLight else K.Paper,
		scale = if current and ready then 1.08 else 1,
		titleInk = if big then K.GoldInk else K.Ink,
	}
end

-- ===== Migration « Nuit de chalet » -> carnet (CarnetKit.DressLive, STYLE_CARNET_EMILE §7.1 n° 9 et 10) =====

-- Luminance relative (formule WCAG).
function CarnetRules.Luminance(color: Color3): number
	local function channel(c: number): number
		return if c <= 0.04045 then c / 12.92 else ((c + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * channel(color.R) + 0.7152 * channel(color.G) + 0.0722 * channel(color.B)
end

-- Fond sombre (cuir, encres) : le texte posé dessus prend l'encre claire du même rôle.
function CarnetRules.IsDark(color: Color3): boolean
	return CarnetRules.Luminance(color) < 0.18
end

export type InkRole = "Ink" | "InkSoft" | "GoldInk" | "ForestInk" | "RedInk" | "BlueInk" | "LockedInk"

-- Rôle d'une couleur de texte de l'ancienne charte (UI/Theme.Colors passée en `night`), nil si ce n'en est pas une.
function CarnetRules.TextRole(color: Color3, night: { [string]: Color3 }): InkRole?
	if color == night.Snow or color == night.NightDeep or color == night.Night then
		return "Ink"
	elseif color == night.Frost then
		return "InkSoft"
	elseif color == night.Lantern or color == night.Gold then
		return "GoldInk"
	elseif color == night.Pine or color == night.Money then -- Money : argent gagné (2026-12-09)
		return "ForestInk"
	elseif color == night.SignalText or color == night.SignalStroke or color == night.SignRed then
		return "RedInk"
	elseif color == night.Glacier or color == night.Glow then
		return "BlueInk"
	elseif color == night.Locked then
		return "LockedInk"
	end
	return nil
end

-- Encre d'un rôle selon le fond réel : foncée sur le papier, claire sur le cuir ou une encre foncée.
function CarnetRules.InkFor(role: InkRole, background: Color3?): Color3
	local dark = background ~= nil and CarnetRules.IsDark(background)
	local table_ = if dark then CarnetTheme.LightInks else CarnetTheme.Colors
	return (table_ :: any)[role]
end

-- Fond de l'ancienne charte -> fond du carnet (nil : pas une couleur de fond de l'ancienne charte).
function CarnetRules.Background(color: Color3, night: { [string]: Color3 }): Color3?
	local K = CarnetTheme.Colors
	if color == night.Night then
		return K.Paper
	elseif color == night.NightDeep then
		return K.PaperLight
	elseif color == night.Wood or color == night.SignRed then
		return K.Leather
	elseif color == night.WoodLight then
		return K.LeatherLight
	elseif color == night.Lantern or color == night.Gold or color == night.Glow then
		return K.Brass
	elseif color == night.Pine or color == night.Money then
		return K.LevelFillLight
	elseif color == night.Locked then
		return K.PaperShade
	elseif color == night.Glacier then
		return K.BlueInk
	elseif color == night.Snow or color == night.Frost then
		return K.PaperLight
	end
	return nil
end

return table.freeze(CarnetRules)
