--!strict
-- GadgetBagRules : règles PURES du sac d'objets à utiliser (DEC-097 points 17, 18 et 20) : nombre de places (4, 5 avec l'objet qui en ajoute une), touche de chaque place (croix de la manette, 1 à 5 au clavier), état d'une place (vide, prête, en main, recharge, bloquée), place proposée pour ranger un objet, mise en page de la barre (référence 1280 × 720). Propriétaire : ui-ux.
-- Spécification : docs/ui/SAC_ET_REVELATION.md §1. Affichage : UI/GadgetBag. Testé par tests/unit/GadgetBag.spec.
-- Générique : aucun objet du catalogue ici (liste v6 encore à l'économie) ; l'appelant fournit nom, icône, rareté, genre.
-- Aucun service, aucune Instance : le serveur décide de tout (contenu du sac, recharge, zones), l'interface affiche.
--
-- Conflit de touches relevé (Config/InputActions, contexte Explore) : la croix seule ouvre déjà Ma station (haut),
-- Paramètres (bas), Quêtes (gauche) et Cadeaux (droite). Mode « Hold » (défaut) : L2 maintenu + croix (et L2 + R2 pour
-- la 5e place), rien ne change pour l'existant. Mode « Direct » : croix seule (à valider par le créateur, qui doit
-- alors déplacer les 4 raccourcis).

local GadgetBagRules = {}

export type Device = "Gamepad" | "KeyboardMouse" | "Touch"
export type Mode = "Hold" | "Direct"
export type Use = "Hold" | "Instant" -- « en main » (1re pression prend, 2e range) ou effet immédiat
export type Direction = "Up" | "Right" | "Down" | "Left" | "Center"
export type SlotState = "Empty" | "Ready" | "InHand" | "Cooldown" | "Blocked"

-- Objet rangé dans une place (fourni par l'appelant : nom déjà en français, icône de UI/Icons ou image).
export type SlotItem = {
	id: string,
	name: string,
	icon: string?,
	image: string?,
	rarity: string?, -- identifiant de Config/Rarities (liseré + losanges)
	use: Use?, -- défaut : Instant
}

-- Vue d'une place : objet (nil = vide), fin de recharge (horloge de l'appelant), raison de blocage (clé de Strings.Bag.Blocked).
export type SlotView = {
	item: SlotItem?,
	cooldownEnds: number?,
	blocked: string?,
}

export type Rect = { x: number, y: number, size: number }
export type Layout = {
	w: number,
	h: number,
	slots: { Rect }, -- position (coin haut gauche) dans le cadre de la barre
	modifier: Rect?, -- glyphe « L2 » (manette, mode Hold)
}

GadgetBagRules.BaseSlots = 4
GadgetBagRules.MaxSlots = 5
GadgetBagRules.GamepadMode = "Hold" :: Mode
GadgetBagRules.ModifierKey = "ButtonL2"
-- Ordre des places = ordre des directions de la croix (haut, droite, bas, gauche, dans le sens des aiguilles), puis R2.
local DIRECTIONS: { Direction } = { "Up", "Right", "Down", "Left", "Center" }
local PAD_KEYS = { "DPadUp", "DPadRight", "DPadDown", "DPadLeft", "ButtonR2" }
local KEYBOARD_KEYS = { "One", "Two", "Three", "Four", "Five" }
-- Tailles (référence 1280 × 720).
GadgetBagRules.Sizes = table.freeze({
	PadCompact = 48,
	PadExpanded = 64,
	Gap = 6,
	Row = 56, -- clavier
	Touch = 60, -- ≥ 44 px réels sur téléphone
	ModifierSize = 30,
	LegendWidth = 210, -- légende de la croix dépliée : glyphe + nom
	LegendLine = 26, -- une ligne par place (texte 20 px)
	LegendPad = 12, -- marge haute + basse de la légende
	LegendGap = 12, -- écart entre la légende et la croix
	LegendRise = 10, -- la légende commence un peu au-dessus de la croix (elle reste au-dessus de l'invite du bas)
})

-- Nombre de places : 4, plus `extra` (objet qui ajoute une place, point 20), jamais plus de 5.
function GadgetBagRules.SlotCount(extra: number?): number
	local add = if typeof(extra) == "number" and extra == extra then math.floor(extra) else 0
	return math.clamp(GadgetBagRules.BaseSlots + add, GadgetBagRules.BaseSlots, GadgetBagRules.MaxSlots)
end

function GadgetBagRules.Direction(slot: number): Direction
	return DIRECTIONS[slot] or "Center"
end

-- Nom d'Enum.KeyCode de la place sur la manette (D-pad ; 5e place : R2). Mode Hold : avec L2 maintenu.
function GadgetBagRules.PadKey(slot: number): string?
	return PAD_KEYS[slot]
end

-- Nom d'Enum.KeyCode de la place au clavier (rangée des chiffres).
function GadgetBagRules.KeyboardKey(slot: number): string?
	return KEYBOARD_KEYS[slot]
end

-- Chiffre affiché au coin de la place (clavier).
function GadgetBagRules.KeyLabel(slot: number): string
	return if slot >= 1 and slot <= GadgetBagRules.MaxSlots then tostring(slot) else ""
end

-- Place d'une touche (nom d'Enum.KeyCode), dans les `count` places ; nil sinon.
function GadgetBagRules.SlotForKey(keyName: string, count: number): number?
	for slot = 1, math.min(count, GadgetBagRules.MaxSlots) do
		if PAD_KEYS[slot] == keyName or KEYBOARD_KEYS[slot] == keyName then
			return slot
		end
	end
	return nil
end

-- Liste de `count` vues (les places manquantes sont vides ; au-delà de count : ignorées).
function GadgetBagRules.Normalize(slots: { SlotView }?, count: number): { SlotView }
	local out: { SlotView } = {}
	for slot = 1, count do
		local view = if slots then slots[slot] else nil
		if typeof(view) == "table" then
			local item = view.item
			local valid = typeof(item) == "table" and typeof(item.id) == "string" and typeof(item.name) == "string"
			out[slot] = {
				item = if valid then item else nil,
				cooldownEnds = if typeof(view.cooldownEnds) == "number" then view.cooldownEnds else nil,
				blocked = if typeof(view.blocked) == "string" then view.blocked else nil,
			}
		else
			out[slot] = {}
		end
	end
	return out
end

-- État d'une place à l'instant `now` (même horloge que cooldownEnds). `inHand` : cette place est tenue en main.
function GadgetBagRules.State(view: SlotView, now: number, inHand: boolean?): SlotState
	if view.item == nil then
		return "Empty"
	elseif view.blocked ~= nil then
		return "Blocked"
	elseif view.cooldownEnds ~= nil and now < view.cooldownEnds then
		return "Cooldown"
	elseif inHand == true then
		return "InHand"
	end
	return "Ready"
end

-- Secondes de recharge restantes, arrondies au-dessus (0 si prête).
function GadgetBagRules.CooldownLeft(view: SlotView, now: number): number
	local ends = view.cooldownEnds
	if ends == nil or now >= ends then
		return 0
	end
	return math.ceil(ends - now)
end

-- Part de la recharge restante (1 = vient de commencer, 0 = prête) pour une durée totale `total`.
function GadgetBagRules.CooldownShare(view: SlotView, now: number, total: number): number
	local ends = view.cooldownEnds
	if ends == nil or total <= 0 or now >= ends then
		return 0
	end
	return math.clamp((ends - now) / total, 0, 1)
end

-- Ce que fait une pression sur la place : "Use" (l'intention part), sinon le motif du refus (rien ne part).
function GadgetBagRules.Press(view: SlotView, now: number): "Use" | "Empty" | "Cooldown" | "Blocked"
	local state = GadgetBagRules.State(view, now, false)
	if state == "Ready" then
		return "Use"
	end
	return state :: any
end

-- Première place vide (nil si le sac est plein).
function GadgetBagRules.FirstFree(slots: { SlotView }, count: number): number?
	for slot = 1, count do
		local view = slots[slot]
		if view == nil or view.item == nil then
			return slot
		end
	end
	return nil
end

-- Place déjà occupée par cet objet (nil sinon).
function GadgetBagRules.SlotOf(slots: { SlotView }, count: number, itemId: string): number?
	for slot = 1, count do
		local view = slots[slot]
		if view and view.item and view.item.id == itemId then
			return slot
		end
	end
	return nil
end

-- Place choisie d'office dans la fenêtre « Ranger dans le sac » : place de l'objet s'il y est déjà, sinon la 1re
-- place vide, sinon la 1re place.
function GadgetBagRules.PickStart(slots: { SlotView }, count: number, itemId: string?): number
	if itemId then
		local current = GadgetBagRules.SlotOf(slots, count, itemId)
		if current then
			return current
		end
	end
	return GadgetBagRules.FirstFree(slots, count) or 1
end

-- La barre se montre-t-elle ? Sac allumé, rien qui la cache, et au moins un objet (ou L2 maintenu : places vides).
function GadgetBagRules.Visible(
	enabled: boolean,
	hidden: boolean,
	slots: { SlotView },
	count: number,
	held: boolean
): boolean
	if not enabled or hidden then
		return false
	end
	if held then
		return true
	end
	for slot = 1, count do
		local view = slots[slot]
		if view and view.item ~= nil then
			return true
		end
	end
	return false
end

-- Position d'une case de la croix (colonne, ligne 0..2) pour une direction.
local CROSS: { [Direction]: Vector2 } = {
	Up = Vector2.new(1, 0),
	Right = Vector2.new(2, 1),
	Down = Vector2.new(1, 2),
	Left = Vector2.new(0, 1),
	Center = Vector2.new(1, 1),
}

-- Mise en page de la barre (référence 1280 × 720), cadre accroché en bas à droite par l'interface.
-- Manette : croix (comme la croix de la manette), 5e place au centre, glyphe L2 en haut à gauche (mode Hold) ;
-- dépliée (L2 maintenu) : places agrandies et légende à gauche (glyphe de la direction + nom, une ligne par place).
-- Clavier : rangée de `count` places (nom de la place survolée au-dessus). Tactile : rangée au-dessus du saut.
function GadgetBagRules.Layout(device: Device, count: number, expanded: boolean, mode: Mode?): Layout
	local sizes = GadgetBagRules.Sizes
	local n = math.clamp(count, GadgetBagRules.BaseSlots, GadgetBagRules.MaxSlots)
	local gap = sizes.Gap
	local slots: { Rect } = {}
	if device == "Gamepad" then
		local size = if expanded then sizes.PadExpanded else sizes.PadCompact
		local cell = size + gap
		for slot = 1, n do
			local at = CROSS[DIRECTIONS[slot]]
			slots[slot] = { x = at.X * cell, y = at.Y * cell, size = size }
		end
		local w = 3 * size + 2 * gap
		local modifier: Rect? = nil
		if (mode or GadgetBagRules.GamepadMode) == "Hold" then
			modifier = { x = 0, y = 0, size = sizes.ModifierSize }
		end
		return { w = w, h = w, slots = slots, modifier = modifier }
	end
	local size = if device == "Touch" then sizes.Touch else sizes.Row
	for slot = 1, n do
		slots[slot] = { x = (slot - 1) * (size + gap), y = 0, size = size }
	end
	return { w = n * size + (n - 1) * gap, h = size, slots = slots, modifier = nil }
end

-- Légende de la croix dépliée (manette) : largeur et hauteur (référence), à gauche de la croix.
function GadgetBagRules.LegendSize(count: number): Vector2
	local n = math.clamp(count, GadgetBagRules.BaseSlots, GadgetBagRules.MaxSlots)
	return Vector2.new(
		GadgetBagRules.Sizes.LegendWidth,
		n * GadgetBagRules.Sizes.LegendLine + GadgetBagRules.Sizes.LegendPad
	)
end

export type Box = { x: number, y: number, w: number, h: number }

-- Rectangles à l'écran (référence `refW` × `refH`, barre accrochée en bas à droite dans la zone sûre `marginX`,
-- `marginY`) : la barre et, manette dépliée, la légende (à gauche de la croix, alignée sur son haut moins LegendRise).
-- Hors tactile (le tactile se place au-dessus du bouton de saut, mesuré en jeu). Sert aux tests de chevauchement.
function GadgetBagRules.ScreenBoxes(
	device: Device,
	count: number,
	expanded: boolean,
	refW: number,
	refH: number,
	marginX: number,
	marginY: number
): (Box, Box?)
	local plan = GadgetBagRules.Layout(device, count, expanded)
	local barBox: Box = { x = refW - marginX - plan.w, y = refH - marginY - plan.h, w = plan.w, h = plan.h }
	if device ~= "Gamepad" or not expanded then
		return barBox, nil
	end
	local size = GadgetBagRules.LegendSize(count)
	local sizes = GadgetBagRules.Sizes
	local legendBox: Box = {
		x = barBox.x - sizes.LegendGap - size.X,
		y = barBox.y - sizes.LegendRise,
		w = size.X,
		h = size.Y,
	}
	return barBox, legendBox
end

-- Deux rectangles se touchent-ils (bords exclus) ?
function GadgetBagRules.Overlaps(a: Box, b: Box): boolean
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

-- Plus grande hauteur possible de la barre (référence), pour vérifier qu'elle tient sous la colonne des boosts.
function GadgetBagRules.MaxHeight(): number
	local tallest = 0
	for _, device: Device in { "Gamepad", "KeyboardMouse", "Touch" } :: { Device } do
		for _, expanded in { false, true } do
			local layout = GadgetBagRules.Layout(device, GadgetBagRules.MaxSlots, expanded)
			tallest = math.max(tallest, layout.h)
		end
	end
	return tallest
end

return table.freeze(GadgetBagRules)
