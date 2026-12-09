--!strict
-- MenuRules : règles PURES des menus v2 (DEC-113, docs/ui/MENUS_V2.md §4-5) : glyphe du bouton Fermer selon l'entrée, onglet voisin en boucle (onglets cachés sautés), voyants des barres, son de survol, largeur des onglets, aides de touches par écran, mission mise en avant du carnet, texte riche des étapes. Propriétaire : ui-ux.
-- Aucune Instance, aucun service : lisible par les tests (tests/unit/MenusV2.spec.luau).

local MenuRules = {}

export type Device = "Gamepad" | "KeyboardMouse" | "Touch"
export type CloseGlyph = "PadB" | "Backspace" | "Cross"

-- Une aide de touche : boutons de manette (noms d'Enum.KeyCode), touches du clavier (« Left », « Right »,
-- « Backspace », ou un mot comme « clic » / « molette »), texte. Une entrée sans touche pour l'appareil n'est pas montrée.
export type Hint = { pads: { string }, keys: { string }, text: string }

-- Survol à la souris (MENUS_V2 §5.5) : l'objet grandit de 4 % en 0,08 s (aucun déplacement : les écrans replacent
-- leurs objets eux-mêmes), retour en 0,1 s ; pression 0,06 s à 97 %.
MenuRules.HoverIn = 0.08
MenuRules.HoverOut = 0.1
MenuRules.HoverScale = 1.04
MenuRules.PressTime = 0.06
MenuRules.PressScale = 0.97
-- Son de survol : le « tic » UiMove existant, plus doux (0,6 × son volume habituel), au plus une fois toutes les 80 ms.
MenuRules.HoverSoundGap = 0.08
MenuRules.HoverVolume = 0.6

-- Onglets de Ma station dans l'ordre (L1 / R1 en boucle ; Chalet, Village, Styles cachés tant qu'ils sont fermés).
MenuRules.StationTabs = table.freeze({ "Board", "Guide", "Tree", "Crew", "Summit", "Village", "Styles" })
-- Onglets du carnet des quêtes.
MenuRules.JournalTabs = table.freeze({ "Story", "Souvenirs", "Letter" })

-- Glyphe du bouton Fermer (MENUS_V2 §5.4) : Rond à la manette, Retour arrière au clavier (Échap est réservé par
-- Roblox), croix dessinée seule au toucher. Appareil inconnu : clavier.
function MenuRules.CloseGlyph(device: string?): CloseGlyph
	if device == "Gamepad" then
		return "PadB"
	elseif device == "Touch" then
		return "Cross"
	end
	return "Backspace"
end

-- Onglet voisin visible dans la direction (+1 : R1, -1 : L1), en boucle ; `shown(index)` dit si un onglet est
-- affiché. Aucun autre onglet visible : l'onglet courant.
function MenuRules.Neighbour(count: number, current: number, direction: number, shown: (number) -> boolean): number
	if count <= 0 then
		return current
	end
	local step = if direction < 0 then -1 else 1
	local index = current
	for _ = 1, count do
		index = ((index - 1 + step) % count) + 1
		if shown(index) then
			return index
		end
	end
	return current
end

-- Nombre de voyants allumés sur `count` pour une valeur 0..max (arrondi ; une valeur positive allume au moins 1).
function MenuRules.Segments(value: any, max: number, count: number): number
	if typeof(value) ~= "number" or value ~= value or max <= 0 or count <= 0 then
		return 0
	end
	local share = math.clamp(value / max, 0, 1)
	local lit = math.floor(share * count + 0.5)
	if value > 0 and lit == 0 then
		lit = 1
	end
	return lit
end

-- Rôle des voyants d'une ligne : « Weak » (critère le plus faible : rouge + mot « à améliorer »), « Focus » (lieu mis en
-- avant : or + repère ▶), « Top » (palier maximal : or), sinon « Normal » (vert).
function MenuRules.SegmentRole(weak: boolean, focus: boolean, top: boolean): string
	if weak then
		return "Weak"
	elseif focus then
		return "Focus"
	elseif top then
		return "Top"
	end
	return "Normal"
end

-- Son de survol permis ? (au plus un toutes les HoverSoundGap secondes ; jamais sur un élément désactivé).
function MenuRules.HoverSoundAllowed(last: number?, now: number, disabled: boolean?): boolean
	if disabled then
		return false
	end
	return last == nil or now - last >= MenuRules.HoverSoundGap
end

-- Largeurs des onglets en flèche (pixels de référence) : selon la longueur du texte, réduites ensemble si la place
-- manque, jamais sous `minW`. `gap` : écart entre deux onglets.
function MenuRules.TabWidths(labels: { string }, available: number, gap: number, minW: number, maxW: number): { number }
	local widths: { number } = {}
	local total = 0
	for index, label in labels do
		local length = utf8.len(label) or #label
		local width = math.clamp(length * 12 + 40, minW, maxW)
		widths[index] = width
		total += width
	end
	local room = available - gap * math.max(0, #labels - 1)
	if total > room and total > 0 then
		local factor = room / total
		for index, width in widths do
			widths[index] = math.max(minW, math.floor(width * factor))
		end
	end
	return widths
end

-- Aides de touches de Ma station selon l'onglet (manette d'abord ; clavier : clic + Retour arrière). `groomReady` :
-- « Damer la piste » est choisi (onglet Station).
function MenuRules.StationHints(tab: string, groomReady: boolean, words: { [string]: string }): { Hint }
	local hints: { Hint } = {
		{ pads = { "ButtonL1", "ButtonR1" }, keys = { words.Click }, text = words.Tabs },
	}
	if tab == "Board" then
		if groomReady then
			table.insert(hints, { pads = { "ButtonA" }, keys = {}, text = words.Groom })
		end
	else
		table.insert(hints, { pads = { "ButtonA" }, keys = {}, text = words.Choose })
	end
	if tab == "Tree" then
		table.insert(hints, { pads = { "ButtonL2", "ButtonR2" }, keys = {}, text = words.Trees })
		table.insert(hints, { pads = { "ButtonY" }, keys = {}, text = words.NextBuy })
	end
	table.insert(hints, { pads = { "ButtonB" }, keys = { "Backspace" }, text = words.Close })
	return hints
end

-- Aides du carnet des quêtes : onglets (L1 / R1, flèches), défiler (croix haut / bas, molette), fermer ; « Y aller »
-- (Carré) et « Revoir la prise en main » (Triangle) seulement quand le bouton est affiché.
function MenuRules.JournalHints(hasGoto: boolean, hasReplay: boolean, words: { [string]: string }): { Hint }
	local hints: { Hint } = {
		{ pads = { "ButtonL1", "ButtonR1" }, keys = { "Left", "Right" }, text = words.Tabs },
		{ pads = { "DPadUp", "DPadDown" }, keys = { words.Wheel }, text = words.Scroll },
	}
	if hasGoto then
		table.insert(hints, { pads = { "ButtonX" }, keys = {}, text = words.Goto })
	end
	if hasReplay then
		table.insert(hints, { pads = { "ButtonY" }, keys = {}, text = words.Replay })
	end
	table.insert(hints, { pads = { "ButtonB" }, keys = { "Backspace" }, text = words.Close })
	return hints
end

-- Aides du Cadeau du jour (carnet A) : Croix valide le bouton choisi (Récupérer ou Utiliser) ; Rond ferme (« Plus
-- tard » quand le cadeau attend, sinon « Fermer »). `words` : Choose, Later, Close.
function MenuRules.GiftHints(ready: boolean, words: { [string]: string }): { Hint }
	return {
		{ pads = { "ButtonA" }, keys = {}, text = words.Choose },
		{ pads = { "ButtonB" }, keys = { "Backspace" }, text = if ready then words.Later else words.Close },
	}
end

-- Aides de la Carte (carnet A) : Croix pose le repère de la ligne choisie (ou le retire), haut / bas parcourt la liste,
-- Rond ferme. `words` : Goto, Scroll, Close.
function MenuRules.MapHints(words: { [string]: string }): { Hint }
	return {
		{ pads = { "ButtonA" }, keys = {}, text = words.Goto },
		{ pads = { "DPadUp", "DPadDown" }, keys = { words.Wheel }, text = words.Scroll },
		{ pads = { "ButtonB" }, keys = { "Backspace" }, text = words.Close },
	}
end

-- Touches d'une aide pour l'appareil (manette : boutons ; clavier : touches ; tactile : aucune).
function MenuRules.HintKeys(hint: Hint, device: string?): { string }
	if device == "Gamepad" then
		return hint.pads
	elseif device == "Touch" then
		return {}
	end
	return hint.keys
end

-- Mission mise en avant sur la page de gauche du carnet : la 1re mission principale ouverte du chapitre `chapter`
-- (ordre de Config/Story), sinon la 1re mission ouverte de ce chapitre, sinon nil. `isMain(spec)` : ni secrète ni
-- secondaire.
function MenuRules.FeaturedMission(
	order: { string },
	states: { [string]: string },
	specs: { [string]: any },
	chapter: number,
	isMain: (any) -> boolean
): string?
	local fallback: string? = nil
	for _, id in order do
		local spec = specs[id]
		if spec and spec.chapter == chapter and states[id] == "Open" then
			if isMain(spec) then
				return id
			end
			fallback = fallback or id
		end
	end
	return fallback
end

-- Échappe un texte pour RichText (& < > " ').
function MenuRules.Escape(text: string): string
	local result = string.gsub(text, "[&<>\"']", {
		["&"] = "&amp;",
		["<"] = "&lt;",
		[">"] = "&gt;",
		['"'] = "&quot;",
		["'"] = "&apos;",
	})
	return result
end

-- Texte riche d'une étape (carnet) : faite = barrée + « (fait) » ; en cours = en gras + « — en cours » à l'or d'encre ;
-- à faire = texte seul. Jamais la couleur seule : le mot accompagne toujours l'état.
function MenuRules.StepMarkup(
	label: string,
	state: string,
	doneWord: string,
	currentWord: string,
	goldHex: string
): string
	local safe = MenuRules.Escape(label)
	if state == "Done" then
		return `<s>{safe}</s>  ({MenuRules.Escape(doneWord)})`
	elseif state == "Current" then
		return `<b>{safe}</b>  <font color="#{goldHex}">— {MenuRules.Escape(currentWord)}</font>`
	end
	return safe
end

-- « Attrait ×1,15 » (virgule française, 2 décimales).
function MenuRules.Multiplier(value: any): string
	local number = if typeof(value) == "number" and value == value then value else 1
	local text = string.gsub(string.format("%.2f", number), "%.", ",")
	return text
end

return table.freeze(MenuRules)
