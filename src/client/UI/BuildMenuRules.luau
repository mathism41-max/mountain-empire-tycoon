--!strict
-- BuildMenuRules : règles PURES du menu « Construire » à 3 onglets Bâtir · Décor · Modèles (DEC-098, docs/design/MODELES_STATION.md §3 à §5 et §8) : cartes « plan d'Émile », fiche d'un plan, ordre des objets d'un emplacement (le plus rare d'abord, la base à la fin avec son prix), emplacement conseillé, « Décorer pour moi », refus, ligne d'ouverture d'un quartier (§9 bis). Propriétaire : ui-ux.
-- Spécification : docs/ui/CONSTRUIRE_MODELES.md. Testé par tests/unit/BuildMenu.spec.
-- Aucun service ni Instance. CONTRAT PROVISOIRE (§6 de la spec) : les données viennent du serveur et de
-- `Config/StationModels`, que le Lead écrit (StationModelSpec, DecorSlotType, BuildKind, ModelAdopt, DecorSet,
-- DecorClear, DecorAuto). Ces règles ne décident de rien : le serveur revalide tout ; l'affichage est indicatif.
--
-- API :
--   BuildMenuRules.Tabs(dots?): { TabView }                    -- Bâtir · Décor · Modèles (l'onglet Pistes disparaît)
--   BuildMenuRules.TabIndex(tab): number / BuildMenuRules.TabList
--   BuildMenuRules.ModelCards(models, state): { Card }         -- cartes « plan d'Émile » (vues de UI/BuildTray)
--   BuildMenuRules.FirstModel(models, state): number           -- carte choisie à l'ouverture de l'onglet
--   BuildMenuRules.ModelSheet(model, state, now): (string, { string })
--   BuildMenuRules.AdoptRefusal(model, state, now): string?    -- "Locked" | "Current" | "Cooldown" | refus du serveur
--   BuildMenuRules.SortObjects(objects, style?): { DecorObject } -- rareté, étoiles, style, collection ; bases à la fin
--   BuildMenuRules.ObjectRows(slot, objects, cents, style?): { ObjectRow } -- lignes du choix d'objet
--   BuildMenuRules.ObjectCards(rows, preferIndex?): ({ Card }, selected) / ObjectSheet(row): (title, lines)
--   BuildMenuRules.SlotOrder(slots): { number }                -- importance, puis vide d'abord (← → du Décor)
--   BuildMenuRules.SuggestedSlot(slots): number?               -- emplacement conseillé (le plus important encore vide)
--   BuildMenuRules.DecorSlotCards(slots): ({ Card }, order, selected) -- plateau de l'onglet Décor
--   BuildMenuRules.BestSlotFor(slots, slotType): number?       -- « Poser » depuis la carte de révélation
--   BuildMenuRules.Hints(screen, ctx?): { Hint }               -- aides de touches (actions du contexte Tray)
--   BuildMenuRules.AutoLabel(preview): string                  -- « Décorer pour moi · 46 € »
--   BuildMenuRules.AutoResult(result): string                  -- « 23 objets posés » (+ « 12 restent vides »)
--   BuildMenuRules.RefusalText(code): string
--   BuildMenuRules.QuarterPct(tier): number?                   -- % du quartier lu dans Config/EconomyRenown.Quarters
--   BuildMenuRules.QuarterLine(tier, pct?): string?           -- « Les Balcons s'éveillent : +4 % de visiteurs ! »
--   BuildMenuRules.QuarterSheet(tier): string?                -- « Quartier : Les Balcons (+4 % de visiteurs) »
--   BuildMenuRules.PlanName(id): string / PlanNote(id): string  -- Strings.Models.Plan (narration, CARNET_PLANS_EMILE)
--   BuildMenuRules.TypeIcon(slotType): string / TypeName(slotType): string
--   BuildMenuRules.RarityOrder / BuildMenuRules.Presses         -- ordre des raretés ; objectifs de pressions (§8)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyRenown = require(Shared:WaitForChild("Config"):WaitForChild("EconomyRenown"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))

local RarityRevealRules = require(script.Parent:WaitForChild("RarityRevealRules"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local M = Strings.BuildMenu
local Plans = Strings.Models

export type Tab = "Build" | "Decor" | "Models"
export type TabView = { label: string, icon: string, dot: boolean }

-- Un modèle de station (lecture de `Config/StationModels`, contrat provisoire du Lead).
export type ModelInfo = {
	id: string, -- "Heritage", "BuvetteStreet"… (MODELES_STATION §2.1)
	order: number, -- 1 à 10 (n° du plan d'Émile)
	style: string?, -- "Wood" | "Frost" | "Light" | "Heritage" (« Décorer pour moi »)
	condition: string?, -- clé de déblocage (Strings.BuildMenu.Unlock) : "Notebook" | "Clients1000" | "Tier3"…
}

-- État des modèles du joueur (attributs ou instantané du serveur, contrat provisoire).
export type ModelsState = {
	current: string, -- modèle adopté
	unlocked: { [string]: boolean },
	seen: { [string]: boolean }?, -- plans déjà annoncés (champ `mu`) : sinon « Nouveau »
	cooldownEnds: number?, -- horloge du serveur (Workspace:GetServerTimeNow) : 1 changement / 20 s
	blocked: string?, -- refus en cours connu du client : "Grooming" | "Race" | "Maintenance" | "Collaborator"
}

-- Carte du plateau (mêmes champs que UI/BuildTray.CardView, plus le n° de plan).
export type Card = {
	icon: string,
	name: string,
	price: string,
	state: "Available" | "TooExpensive" | "Built" | "Soon",
	sub: string?,
	recommended: boolean,
	isNew: boolean,
	plan: number?, -- n° du plan d'Émile (carte au style du carnet)
	planId: string?, -- id du plan : vignette de la page (UI/PlanImages, UI/PlanPageRules.Images), repli si absente
	rarity: string?,
}

-- Un objet que le joueur peut poser sur un emplacement de ce type (contrat provisoire).
export type DecorObject = {
	index: number, -- rang dans la collection (0 = base sans coffre, DecorSet(slotId, index))
	name: string,
	rarity: string?, -- nil : base sans coffre
	stars: number?, -- étoiles de doublon
	style: string?,
	icon: string?,
	base: boolean?, -- base sans coffre (achetée au prix du décor, ou gratuite si en réserve)
	priceCents: number?, -- base : prix d'aujourd'hui (× palier) ; nil : gratuit
	reserve: number?, -- base : exemplaires déjà en réserve (gratuits)
	placedAt: string?, -- emplacement où l'objet est déjà posé (il y sera déplacé)
	baseKey: string?, -- base : clé de Strings.BuildMenu.Bases (nom affiché)
}

-- Un emplacement de décor du modèle (contrat provisoire, StationModelSpec.decorSlots).
export type DecorSlot = {
	id: string,
	type: string, -- DecorSlotType (MODELES_STATION annexe A)
	importance: number, -- plus grand = plus visible
	place: string?, -- lieu (Strings.BuildMenu.Places) : "Counter" | "Buvette" | "Village"…
	filled: DecorObject?, -- objet posé
	pinned: boolean?, -- choisi à la main (« Décorer pour moi » n'y touche pas)
}

export type ObjectRow = {
	object: DecorObject,
	title: string,
	detail: string, -- rareté en mot + losanges, ou « Base · 4,00 € » / « Base · en réserve »
	state: "Current" | "Available" | "TooExpensive",
	note: string?, -- « Posé ici », « Posé ailleurs : il sera déplacé »
}

export type AutoPreview = { cost: number, slots: number, empty: number? } -- coût en centimes, emplacements remplis
export type AutoResult = { placed: number, empty: number? }

local BuildMenuRules = {}

-- ===== Onglets =====

local TABS: { Tab } = { "Build", "Decor", "Models" }
local TAB_ICONS: { [Tab]: string } = { Build = "Rental", Decor = "FirSmall", Models = "Map" }

function BuildMenuRules.Tabs(dots: { [string]: boolean }?): { TabView }
	local list: { TabView } = {}
	for _, tab in TABS do
		table.insert(list, {
			label = (M.Tabs :: any)[tab],
			icon = TAB_ICONS[tab],
			dot = dots ~= nil and dots[tab] == true,
		})
	end
	return list
end

function BuildMenuRules.TabIndex(tab: string): number
	return table.find(TABS, tab :: Tab) or 1
end

BuildMenuRules.TabList = table.freeze(table.clone(TABS))

-- ===== Modèles (« plans d'Émile ») =====

local function sortedModels(models: { ModelInfo }): { ModelInfo }
	local list = table.clone(models)
	table.sort(list, function(a: ModelInfo, b: ModelInfo): boolean
		return a.order < b.order
	end)
	return list
end

-- Nom et note d'Émile d'un plan (clés de la narration `Models.Plan.<Id>.Name` / `.Note`) ; l'id si inconnu.
function BuildMenuRules.PlanName(id: string): string
	local plan = (Plans.Plan :: any)[id]
	return if typeof(plan) == "table" and typeof(plan.Name) == "string" then plan.Name else id
end

function BuildMenuRules.PlanNote(id: string): string
	local plan = (Plans.Plan :: any)[id]
	return if typeof(plan) == "table" and typeof(plan.Note) == "string" then plan.Note else ""
end

local function modelName(model: ModelInfo): string
	return BuildMenuRules.PlanName(model.id)
end

local function conditionText(model: ModelInfo): string
	local key = model.condition
	local text = if key then (M.Unlock :: any)[key] else nil
	return if typeof(text) == "string" then text else M.UnlockLater
end

function BuildMenuRules.ModelCards(models: { ModelInfo }, state: ModelsState): { Card }
	local cards: { Card } = {}
	local seenMap = state.seen
	for _, model in sortedModels(models) do
		local unlocked = state.unlocked[model.id] == true
		local current = state.current == model.id
		local seen = seenMap == nil or seenMap[model.id] == true
		table.insert(cards, {
			icon = if unlocked then "Map" else "Lock",
			name = modelName(model),
			price = if current then M.CurrentPlan elseif unlocked then M.Free else Plans.Locked.Later,
			state = if current then "Built" elseif unlocked then "Available" else "Soon",
			sub = if unlocked then nil else conditionText(model),
			recommended = false,
			isNew = unlocked and not current and not seen,
			plan = model.order,
			planId = model.id,
		})
	end
	return cards
end

-- Carte choisie à l'ouverture de l'onglet : un plan nouveau d'abord (il vient d'être annoncé), sinon le plan actuel.
function BuildMenuRules.FirstModel(models: { ModelInfo }, state: ModelsState): number
	local list = sortedModels(models)
	local seenMap = state.seen
	if seenMap ~= nil then
		for index, model in list do
			if state.unlocked[model.id] == true and state.current ~= model.id and seenMap[model.id] ~= true then
				return index
			end
		end
	end
	for index, model in list do
		if model.id == state.current then
			return index
		end
	end
	return 1
end

local COOLDOWN_SECONDS = 20 -- MODELES_STATION §4.3 (1 changement toutes les 20 s au plus)

function BuildMenuRules.AdoptRefusal(model: ModelInfo?, state: ModelsState, now: number): string?
	if model == nil then
		return "Locked"
	elseif state.unlocked[model.id] ~= true then
		return "Locked"
	elseif state.current == model.id then
		return "Current"
	elseif state.blocked ~= nil then
		return state.blocked
	end
	local ends = state.cooldownEnds
	if typeof(ends) == "number" and ends == ends and now < ends then
		return "Cooldown"
	end
	return nil
end

-- Titre et lignes de la fiche d'un plan (à droite du plateau).
function BuildMenuRules.ModelSheet(model: ModelInfo?, state: ModelsState, now: number): (string, { string })
	if model == nil then
		return "", {}
	end
	local note = BuildMenuRules.PlanNote(model.id)
	local title = Strings.Fill(M.PlanTitle, { n = model.order, name = modelName(model) })
	local lines: { string } = {}
	if note ~= "" then
		table.insert(lines, `« {note} »`) -- la note d'Émile au crayon, sur la page
	end
	local refusal = BuildMenuRules.AdoptRefusal(model, state, now)
	if refusal == "Locked" then
		table.insert(lines, Strings.Fill(M.LockedLine, { condition = conditionText(model) }))
	elseif refusal == "Current" then
		table.insert(lines, M.CurrentLine)
	elseif refusal == "Cooldown" then
		local left = math.max(1, math.ceil((state.cooldownEnds :: number) - now))
		table.insert(lines, Strings.Fill(M.CooldownLine, { seconds = left }))
	elseif refusal ~= nil then
		table.insert(lines, BuildMenuRules.RefusalText(refusal))
	else
		table.insert(lines, M.AdoptLine)
	end
	return title, lines
end

-- ===== Objets d'un emplacement =====

-- Ordre de « Décorer pour moi » et de la liste (MODELES_STATION §5.1 point 2) : Limited entre Mythique et Légendaire.
local RARITY_ORDER: { string } = { "Divine", "Mythic", "Limited", "Legendary", "Epic", "Rare", "Common" }
BuildMenuRules.RarityOrder = table.freeze(table.clone(RARITY_ORDER))

local function rarityRank(rarity: string?): number
	if rarity == nil then
		return 0
	end
	local position = table.find(RARITY_ORDER, rarity)
	return if position then #RARITY_ORDER - position + 1 else 0
end

-- Rareté décroissante, puis étoiles, puis le style du modèle, puis l'ordre de la collection ; les bases sans coffre à
-- la fin (la moins chère d'abord). Toujours le même ordre pour le même inventaire.
function BuildMenuRules.SortObjects(objects: { DecorObject }, style: string?): { DecorObject }
	local list = table.clone(objects)
	table.sort(list, function(a: DecorObject, b: DecorObject): boolean
		local baseA, baseB = a.base == true, b.base == true
		if baseA ~= baseB then
			return baseB
		end
		if baseA then
			local pa, pb = a.priceCents or 0, b.priceCents or 0
			if pa ~= pb then
				return pa < pb
			end
			return a.index < b.index
		end
		local ra, rb = rarityRank(a.rarity), rarityRank(b.rarity)
		if ra ~= rb then
			return ra > rb
		end
		local sa, sb = a.stars or 0, b.stars or 0
		if sa ~= sb then
			return sa > sb
		end
		local styleA = style ~= nil and a.style == style
		local styleB = style ~= nil and b.style == style
		if styleA ~= styleB then
			return styleA
		end
		return a.index < b.index
	end)
	return list
end

local function pips(rarity: string): string
	return RarityRevealRules.Pips(rarity) -- mêmes losanges que la révélation et les coffres
end

function BuildMenuRules.ObjectRows(
	slot: DecorSlot,
	objects: { DecorObject },
	cents: number,
	style: string?
): { ObjectRow }
	local rows: { ObjectRow } = {}
	local current = slot.filled
	for _, object in BuildMenuRules.SortObjects(objects, style) do
		local isCurrent = current ~= nil
			and current.index == object.index
			and (current.base == true) == (object.base == true)
			and (object.base ~= true or current.baseKey == object.baseKey)
		local detail: string
		local affordable = true
		if object.base == true then
			local reserve = object.reserve or 0
			local price = object.priceCents or 0
			if reserve > 0 or price <= 0 then
				detail = M.BaseFree
			else
				detail = Strings.Fill(M.BasePrice, { price = Format.Money(price) })
				affordable = cents >= price
			end
		else
			local names = Strings.Rarity.Names :: any
			local rarity = object.rarity or "Common"
			local word = names[rarity] or rarity
			local stars = object.stars or 0
			detail = if stars > 0
				then `{word} {pips(rarity)} · {string.rep("★", math.min(stars, 3))}`
				else `{word} {pips(rarity)}`
		end
		local note: string? = nil
		if isCurrent then
			note = M.PlacedHere
		elseif object.placedAt ~= nil and object.placedAt ~= slot.id then
			note = M.PlacedElsewhere
		end
		table.insert(rows, {
			object = object,
			title = object.name,
			detail = detail,
			state = if isCurrent then "Current" elseif affordable then "Available" else "TooExpensive",
			note = note,
		})
	end
	return rows
end

-- ===== Emplacements =====

-- Ordre de parcours (croix ← →) : importance décroissante ; à importance égale, les vides d'abord, puis l'id.
function BuildMenuRules.SlotOrder(slots: { DecorSlot }): { number }
	local order: { number } = {}
	for index = 1, #slots do
		order[index] = index
	end
	table.sort(order, function(a: number, b: number): boolean
		local sa, sb = slots[a], slots[b]
		if sa.importance ~= sb.importance then
			return sa.importance > sb.importance
		end
		local emptyA, emptyB = sa.filled == nil, sb.filled == nil
		if emptyA ~= emptyB then
			return emptyA
		end
		return sa.id < sb.id
	end)
	return order
end

-- Emplacement conseillé : le plus important encore vide (sinon le plus important). Index dans `slots`.
function BuildMenuRules.SuggestedSlot(slots: { DecorSlot }): number?
	local order = BuildMenuRules.SlotOrder(slots)
	for _, index in order do
		if slots[index].filled == nil then
			return index
		end
	end
	return order[1]
end

local function placeText(slot: DecorSlot): string
	local typeName = BuildMenuRules.TypeName(slot.type)
	local place = if slot.place then (M.Places :: any)[slot.place] else nil
	return if typeof(place) == "string" then Strings.Fill(M.SlotAt, { type = typeName, place = place }) else typeName
end

-- Cartes du plateau de l'onglet Décor, dans l'ordre de SlotOrder : une carte par emplacement (type, lieu, objet posé
-- ou « Vide »). Retourne aussi `order` (carte -> index dans `slots`) et la carte conseillée (présélectionnée).
function BuildMenuRules.DecorSlotCards(slots: { DecorSlot }): ({ Card }, { number }, number)
	local order = BuildMenuRules.SlotOrder(slots)
	local suggested = BuildMenuRules.SuggestedSlot(slots)
	local cards: { Card } = {}
	local selected = 1
	for position, index in order do
		local slot = slots[index]
		local filled = slot.filled
		if index == suggested then
			selected = position
		end
		table.insert(cards, {
			icon = if filled and filled.icon then filled.icon else BuildMenuRules.TypeIcon(slot.type),
			name = placeText(slot),
			price = if filled then filled.name else M.SlotEmpty,
			state = if filled then "Built" else "Available",
			sub = if slot.pinned == true then M.SlotPinned else nil,
			recommended = index == suggested and filled == nil,
			isNew = false,
			rarity = if filled then filled.rarity else nil,
		})
	end
	return cards, order, selected
end

-- Meilleur emplacement d'un type pour un objet de coffre (carte de révélation, « Poser ») : le plus important encore
-- vide ; sinon le plus important qui porte une base sans coffre et n'est pas épinglé (le nouvel objet la remplace) ;
-- sinon le plus important du type. nil : le modèle n'a aucun emplacement de ce type.
function BuildMenuRules.BestSlotFor(slots: { DecorSlot }, slotType: string): number?
	local order = BuildMenuRules.SlotOrder(slots)
	local onBase: number? = nil
	local first: number? = nil
	for _, index in order do
		local slot = slots[index]
		if slot.type == slotType then
			local filled = slot.filled
			if filled == nil then
				return index
			end
			first = first or index
			if onBase == nil and filled.base == true and slot.pinned ~= true then
				onBase = index
			end
		end
	end
	return onBase or first
end

function BuildMenuRules.TypeIcon(slotType: string): string
	local icon = (M.TypeIcons :: any)[slotType]
	return if typeof(icon) == "string" then icon else "Star"
end

function BuildMenuRules.TypeName(slotType: string): string
	local name = (M.Types :: any)[slotType]
	return if typeof(name) == "string" then name else slotType
end

-- ===== « Décorer pour moi » =====

function BuildMenuRules.AutoLabel(preview: AutoPreview?): string
	if preview == nil or preview.slots <= 0 then
		return M.AutoNothing
	end
	if preview.cost <= 0 then
		return Strings.Fill(M.AutoFree, { n = preview.slots })
	end
	return Strings.Fill(M.AutoCost, { price = Format.Money(preview.cost) })
end

function BuildMenuRules.AutoResult(result: AutoResult): string
	local placed = math.max(0, math.floor(result.placed))
	local text = if placed == 1 then M.AutoPlacedOne else Strings.Fill(M.AutoPlaced, { n = placed })
	local empty = result.empty or 0
	if empty > 0 then
		text ..= " · " .. (if empty == 1 then M.AutoEmptyOne else Strings.Fill(M.AutoEmpty, { n = empty }))
	end
	return text
end

-- Carte de confirmation de « Décorer pour moi » (UI/DecorAutoCard). `stage` : "Confirm" (1re carte : Croix décore,
-- Triangle « Tout refaire », Rond annule) ou "Redo" (2e carte, retire aussi les épingles : Croix confirme).
export type AutoButton = { action: "TrayConfirm" | "TrayBack" | "TrayClose", text: string, primary: boolean }
export type AutoCardView = { title: string, cost: string, lines: { string }, buttons: { AutoButton } }

function BuildMenuRules.AutoCardView(preview: AutoPreview?, stage: "Confirm" | "Redo"): AutoCardView
	local hasWork = preview ~= nil and preview.slots > 0
	if stage == "Redo" then
		return {
			title = M.AutoRedo,
			cost = BuildMenuRules.AutoLabel(preview),
			lines = { M.AutoRedoConfirm },
			buttons = {
				{ action = "TrayConfirm", text = M.AutoRedoYes, primary = true },
				{ action = "TrayBack", text = M.Cancel, primary = false },
			},
		}
	end
	local lines = { M.AutoLines.Keep, M.AutoLines.Best }
	local empty = if preview then preview.empty or 0 else 0
	if empty > 0 then
		table.insert(lines, if empty == 1 then M.AutoEmptyOne else Strings.Fill(M.AutoEmpty, { n = empty }))
	end
	local buttons: { AutoButton } = {}
	if hasWork then
		table.insert(buttons, { action = "TrayConfirm", text = M.AutoConfirm, primary = true })
	end
	table.insert(buttons, { action = "TrayClose", text = M.AutoRedo, primary = false })
	table.insert(buttons, { action = "TrayBack", text = M.Cancel, primary = false })
	return { title = M.AutoTitle, cost = BuildMenuRules.AutoLabel(preview), lines = lines, buttons = buttons }
end

-- ===== Refus et quartiers =====

function BuildMenuRules.RefusalText(code: string?): string
	local text = if code then (M.Refusals :: any)[code] else nil
	return if typeof(text) == "string" then text else M.Refusals.Other
end

-- Quartiers de renommée (MODELES_STATION §9 bis ; noms et annonces : CARNET_PLANS_EMILE §3.2 et §3.3, clés
-- `Quarter.<n>.Name` / `.Opened`). Le % vient de Config/EconomyRenown.Quarters (régénéré par l'économie) ; celui de
-- l'événement du serveur ne sert que si la Config n'a pas ce palier. Aucun nombre écrit dans les textes.
function BuildMenuRules.QuarterPct(tier: any): number?
	if typeof(tier) ~= "number" then
		return nil
	end
	for _, quarter in (EconomyRenown :: any).Quarters or {} do
		if quarter.tier == math.floor(tier) and typeof(quarter.visitorsPct) == "number" then
			return quarter.visitorsPct
		end
	end
	return nil
end

local function quarterTexts(tier: any, pct: any): ({ Name: string, Opened: string }?, string?)
	if typeof(tier) ~= "number" then
		return nil, nil
	end
	local texts = (Strings.Quarter :: any)[math.floor(tier)]
	if typeof(texts) ~= "table" then
		return nil, nil
	end
	local value = BuildMenuRules.QuarterPct(tier)
	if value == nil and typeof(pct) == "number" then
		value = pct
	end
	if value == nil or value ~= value or value <= 0 then
		return nil, nil
	end
	local shown = if value == math.floor(value)
		then tostring(value)
		else (string.gsub(string.format("%.1f", value), "%.", ","))
	return texts, shown
end

function BuildMenuRules.QuarterLine(tier: any, pct: any?): string?
	local texts, shown = quarterTexts(tier, pct)
	if texts == nil or shown == nil then
		return nil
	end
	return Strings.Fill(texts.Opened, { pct = shown })
end

function BuildMenuRules.QuarterSheet(tier: any): string?
	local texts, shown = quarterTexts(tier, nil)
	if texts == nil or shown == nil then
		return nil
	end
	return Strings.Fill(M.QuarterSheet, { name = texts.Name, pct = shown })
end

-- ===== Objets en cartes (2e écran du Décor) =====

-- Cartes du choix d'objet (même plateau que les onglets, sans onglets) : la rareté en mot (et en couleur sur la
-- carte), les losanges en 2e ligne ; la base : son prix ou « Gratuit ». Carte de départ : la 1re (la plus rare), sauf
-- si `preferIndex` (objet révélé, « Poser ») est dans la liste.
function BuildMenuRules.ObjectCards(rows: { ObjectRow }, preferIndex: number?): ({ Card }, number)
	local cards: { Card } = {}
	local selected = 1
	local names = Strings.Rarity.Names :: any
	for position, row in rows do
		local object = row.object
		local isBase = object.base == true
		if preferIndex ~= nil and not isBase and object.index == preferIndex then
			selected = position
		end
		local price: string
		if row.state == "Current" then
			price = M.PlacedHere
		elseif isBase then
			local reserve = object.reserve or 0
			local cost = object.priceCents or 0
			price = if reserve > 0 or cost <= 0 then M.Free else Format.Money(cost)
		else
			local rarity = object.rarity or "Common"
			price = names[rarity] or rarity
		end
		table.insert(cards, {
			icon = object.icon or "Star",
			name = row.title,
			price = price,
			state = if row.state == "Current"
				then "Built"
				elseif row.state == "TooExpensive" then "TooExpensive"
				else "Available",
			sub = if isBase then M.BaseWord else pips(object.rarity or "Common"),
			recommended = false,
			isNew = false,
			rarity = if isBase then nil else object.rarity or "Common",
		})
	end
	return cards, selected
end

-- Fiche courte d'un objet (à droite du plateau) : nom, rareté ou prix, note « Posé ailleurs ».
function BuildMenuRules.ObjectSheet(row: ObjectRow?): (string, { string })
	if row == nil then
		return "", { M.PickerEmpty }
	end
	local lines = { row.detail }
	if row.note then
		table.insert(lines, row.note)
	end
	return row.title, lines
end

-- ===== Aides de touches (actions du contexte d'entrée Tray, src/shared/Config/InputActions.luau) =====

export type Hint = { action: string?, text: string, pair: string? }
export type Screen = "Build" | "Decor" | "Picker" | "Models" | "Preview" | "Auto"

-- `ctx.filled` : l'emplacement porte un objet (Carré retire) ; `ctx.adoptable` : le plan choisi peut être adopté.
function BuildMenuRules.Hints(screen: Screen, ctx: { filled: boolean?, adoptable: boolean? }?): { Hint }
	local context = ctx or {}
	local B = Strings.Refonte.Build
	if screen == "Build" then
		return {
			{ action = "TrayConfirm", text = M.BuildHere },
			{ action = "TrayModify", text = M.Auto },
			{ action = "TrayBack", text = B.Close },
		}
	elseif screen == "Decor" then
		return {
			{ action = "TrayPrev", pair = "TrayNext", text = M.Choose },
			{ action = "TrayConfirm", text = M.PlaceObject },
			{ action = "TrayModify", text = M.Auto },
		}
	elseif screen == "Picker" then
		local list: { Hint } = {
			{ action = "TrayConfirm", text = M.PlaceObject },
			{ action = "TrayBack", text = B.Back },
		}
		if context.filled == true then
			table.insert(list, 2, { action = "TrayModify", text = M.Remove })
		end
		return list
	elseif screen == "Models" then
		local list: { Hint } = { { action = "TrayBack", text = B.Close } }
		if context.adoptable == true then
			table.insert(list, 1, { action = "TrayConfirm", text = M.Preview })
		end
		return list
	elseif screen == "Preview" then
		return {
			{ action = "TrayConfirm", text = M.Adopt },
			{ action = "TrayBack", text = B.Back },
		}
	end
	return {
		{ action = "TrayConfirm", text = M.AutoConfirm },
		{ action = "TrayClose", text = M.AutoRedo },
		{ action = "TrayBack", text = M.Cancel },
	}
end

-- Objectifs de pressions à la manette (MODELES_STATION §8 et §10 point 13), comptés DEPUIS LE JEU, ouverture du menu
-- comprise (Triangle). Le menu rouvre sur le dernier onglet ; les onglets bouclent (L1 depuis Bâtir = Modèles).
-- Détail et pire cas : docs/ui/CONSTRUIRE_MODELES.md §3. Vérifiés par tests/unit/BuildMenu.spec.
BuildMenuRules.Presses = table.freeze({
	Build = 2, -- Triangle (carte conseillée choisie) -> Croix (construit à la place du modèle, caméra 1 s)
	PlaceObject = 3, -- Triangle (Décor, emplacement conseillé) -> Croix (objets, le plus rare choisi) -> Croix (poser)
	DecorateForMe = 3, -- Triangle -> Carré (depuis n'importe quel onglet, coût affiché) -> Croix (confirmer)
	-- Triangle -> L1 (Modèles) -> au plus 2 sauts (← → : 1 carte ; L2 / R2 : 4 cartes, à ajouter au contexte Tray)
	-- -> Croix (aperçu) -> Croix (adopter). Plan nouveau présélectionné : 4.
	ChangeModel = 6,
})

BuildMenuRules.PageJump = 4 -- L2 / R2 : saut de 4 cartes (une fenêtre du plateau)

-- Nombre minimal de pressions de navigation pour aller de la carte `from` à la carte `to` sur une liste de `count`
-- cartes qui BOUCLE, avec des pas de 1 (croix ← →) et de `page` (L2 / R2). Recherche en largeur (count ≤ 64).
function BuildMenuRules.NavPresses(from: number, to: number, count: number, page: number?): number
	if count <= 1 or from == to then
		return 0
	end
	local jump = page or BuildMenuRules.PageJump
	local seen: { [number]: number } = { [from] = 0 }
	local queue = { from }
	local head = 1
	while head <= #queue do
		local at = queue[head]
		head += 1
		for _, step in { 1, -1, jump, -jump } do
			local nextAt = ((at - 1 + step) % count) + 1
			if seen[nextAt] == nil then
				seen[nextAt] = seen[at] + 1
				if nextAt == to then
					return seen[nextAt]
				end
				table.insert(queue, nextAt)
			end
		end
	end
	return 0
end

BuildMenuRules.CooldownSeconds = COOLDOWN_SECONDS

return table.freeze(BuildMenuRules)
