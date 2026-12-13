--!strict
-- BuildTrayRules : règles PURES du menu « Construire » encadré (plateau Bâtir · Pistes · Décor, choix de l'emplacement, 3 tracés de piste et mode Modifier, nombre de pressions). Propriétaire : lead-luau-developer.
-- Spécification : docs/design/CONSTRUCTION_ENCADREE.md §4 (flux, pressions), docs/ui/REFONTE_UI.md §9 et §16.3 (B6,
-- partie 4). Aucun service ni Instance : testé par tests/unit/BuildTray.spec ; appliqué par
-- Client/Controllers/GuidedBuildController (affichage INDICATIF : le serveur revalide BuildAtSpot, BuildMove,
-- SlopePlace et BuildPlace).
--
-- Règles d'or (REFONTE_UI §9) : une chose à choisir par écran, 2 écrans au plus, la sélection de départ est toujours
-- le conseillé ; les listes de cartes et d'emplacements BOUCLENT, la liste des 3 tracés ne boucle pas (le conseillé est
-- au milieu : une pression suffit pour voir les deux autres).

local BuildGeometry = require(script.Parent.BuildGeometry)
local Buildings = require(script.Parent.Parent.Config.Buildings)
local Economy = require(script.Parent.Parent.Config.Economy)
local EconomyAlpha = require(script.Parent.Parent.Config.EconomyAlpha)
local EconomyRules = require(script.Parent.EconomyRules)
local SlopeRules = require(script.Parent.SlopeRules)
local SpotRules = require(script.Parent.SpotRules)
local ValleyTemplate = require(script.Parent.Parent.Config.ValleyTemplate)
local World = require(script.Parent.Parent.Config.World)

export type Tab = "Build" | "Slopes" | "Decor"
-- État d'une carte (couleur + pictogramme + mot, REFONTE_UI §9.2).
export type CardState = "Available" | "TooExpensive" | "Built" | "Soon"
-- Ce que fait la Croix sur la carte : écran 2 (emplacement), écran 2 en mode Déplacer, 3 tracés, pose de décor, rien.
export type CardAction = "Spot" | "Move" | "Slope" | "Decor" | "Chair" | "Demolish" | "None"

export type Card = {
	id: string, -- clé stable : genre, "NewSlope" ou "Soon"
	tab: Tab,
	kind: string?, -- BuildingKind (nil : piste neuve)
	family: string?, -- famille d'emplacements (bâtiments)
	state: CardState,
	action: CardAction,
	price: number, -- centimes (0 : gratuit, déplacer, décor offert) ; piste : prix « dès »
	recommended: boolean,
	moveId: number?, -- Construit : objet à déplacer
	freeSpots: number, -- emplacements libres de la famille (bâtiments)
	condition: string?, -- Bientôt : "Stars2" | "Open" | "Alpha" | refus ou besoin du domaine (pistes)
	gift: boolean?, -- décor offert (GiftsPending)
	slopeId: number?, -- Démolir : piste visée (2026-12-08)
	difficulty: string?, -- Démolir : couleur de la piste
}

-- Piste posée du joueur (onglet Pistes, carte « Démolir »).
export type PlacedSlope = { id: number, refund: number, difficulty: string? }

-- État de la station vu par le client (attributs répliqués ; indicatif).
export type TrayInput = {
	buildings: { SpotRules.Placed }, -- objets vivants de SA station (avec `spot`)
	phase: string, -- "Awakening" | "FreeBuild"
	stationOpen: boolean,
	stars: number,
	cents: number,
	giftsPending: number,
	slopeRefusal: string?, -- DomainRules.SlopeRefusal (nil : une nouvelle piste est permise)
	slopeNeed: string?, -- condition manquante du domaine (affichage « Bientôt »)
	slopes: { PlacedSlope }?, -- 2026-12-08 : pistes démolissables (cartes « Démolir la piste … »)
	chairAllowed: boolean?, -- 2026-12-08 : DomainRules.LiftRefusal("Chair") == nil -> carte « Télésiège » (onglet Pistes)
	mission: string?, -- genre conseillé par la mission en cours (sinon : l'achat abordable le plus utile)
}

export type Tray = { tabs: { [Tab]: { Card } }, openTab: Tab, openIndex: number }

-- Un tracé proposé (Court, Conseillé, Long).
export type RouteId = "Short" | "Best" | "Long"
export type Route = {
	id: RouteId,
	points: { Vector2 },
	ok: boolean, -- accepté par SlopeRules.Evaluate(final) au solde actuel
	refusal: string?, -- "Funds" (abordable plus tard) ou autre refus
	lengthMeters: number,
	difficulty: string,
	cost: number,
}

local BuildTrayRules = {}

BuildTrayRules.Tabs = table.freeze({ "Build", "Slopes", "Decor" } :: { Tab })
BuildTrayRules.VisibleCards = 4
BuildTrayRules.MaxBends = 5 -- virages au plus en mode Modifier (7 points avec le départ et l'arrivée)
BuildTrayRules.MinBends = 1
BuildTrayRules.MaxPresses = 8 -- n'importe quel objet sur n'importe quel emplacement (CONSTRUCTION_ENCADREE §4.2)

local toStuds = World.MetersToStuds
-- Tracé « Long » : écart latéral des virages essayé du plus grand au plus petit (mètres convertis en studs).
local LONG_BENDS = { toStuds(42), toStuds(32), toStuds(24) }
local CLAMP_TOLERANCE = 0.75 -- studs : en dessous, un virage n'est pas considéré « ramené dans le couloir »
local SMOOTH_PASSES = 4

-- ===== Listes =====

-- Index suivant dans une liste qui BOUCLE (1..count) ; count < 1 -> 1.
function BuildTrayRules.Wrap(index: number, delta: number, count: number): number
	if count < 1 then
		return 1
	end
	return ((index - 1 + delta) % count) + 1
end

-- Index suivant dans une liste qui NE boucle PAS (tracés).
function BuildTrayRules.Clamp(index: number, delta: number, count: number): number
	return math.clamp(index + delta, 1, math.max(1, count))
end

-- Pressions minimales pour aller de `from` à `to` dans une liste qui boucle.
function BuildTrayRules.LoopDistance(from: number, to: number, count: number): number
	if count < 2 then
		return 0
	end
	local forward = (to - from) % count
	return math.min(forward, count - forward)
end

-- Pressions d'un parcours complet « objet sur emplacement » à la manette (CONSTRUCTION_ENCADREE §4.2, critère 3) :
-- Triangle · L1/R1 jusqu'à l'onglet · ←→ jusqu'à la carte · Croix · ←→ jusqu'à l'emplacement · Croix.
-- Le plateau s'ouvre sur la carte n° 1 de l'onglet ouvert (le conseillé), l'écran 2 sur l'emplacement n° 1.
export type PressPlan = {
	openTab: number,
	tab: number,
	card: number,
	cardCount: number,
	spot: number,
	spotCount: number,
}
function BuildTrayRules.Presses(plan: PressPlan): number
	return 1
		+ BuildTrayRules.LoopDistance(plan.openTab, plan.tab, #BuildTrayRules.Tabs)
		+ BuildTrayRules.LoopDistance(1, plan.card, plan.cardCount)
		+ 1
		+ BuildTrayRules.LoopDistance(1, plan.spot, plan.spotCount)
		+ 1
end

-- Pressions pour tracer un tracé proposé : Triangle · (R1 si l'onglet Pistes n'est pas ouvert) · Croix (« Nouvelle
-- piste ») · ←→ (écart au conseillé, liste sans boucle) · Croix.
function BuildTrayRules.SlopePresses(tabOpen: boolean, routeIndex: number, bestIndex: number): number
	return 1 + (if tabOpen then 0 else 1) + 1 + math.abs(routeIndex - bestIndex) + 1
end

-- ===== Cartes =====

local function contextOf(input: TrayInput): SpotRules.BuildContext
	return {
		buildings = input.buildings,
		phase = input.phase,
		stationOpen = input.stationOpen,
		stars = input.stars,
		balance = nil, -- l'état « trop cher » est une carte, pas un refus
	}
end

local function countKind(buildings: { SpotRules.Placed }, kind: string): (number, number?)
	local count, firstId = 0, nil
	for _, placed in buildings do
		if placed.kind == kind then
			count += 1
			if firstId == nil or placed.id < firstId then
				firstId = placed.id
			end
		end
	end
	return count, firstId
end

-- Condition affichée d'un genre verrouillé (Bientôt) : "Stars<n>" (étoiles), "Open" (ouverture de la station).
local function lockCondition(input: TrayInput, kind: string): string?
	local spec = Buildings.Specs[kind]
	if spec == nil then
		return "Alpha"
	end
	if spec.unlockStars ~= nil and input.stars < spec.unlockStars then
		return `Stars{spec.unlockStars}`
	end
	if spec.requiresOpen and not input.stationOpen then
		return "Open"
	end
	return nil
end

-- Genres d'une famille dans l'ordre : Config/Buildings.SpotOrder d'abord, puis l'ordre de la famille.
local function kindsOfFamily(family: string): { string }
	local ordered: { string } = {}
	for _, kind in Buildings.SpotOrder do
		if SpotRules.FamilyOfKind(kind) == family then
			table.insert(ordered, kind)
		end
	end
	local spec = ValleyTemplate.EmplacementFamilies[family]
	if spec then
		for _, kind in spec.accepts do
			if table.find(ordered, kind) == nil then
				table.insert(ordered, kind)
			end
		end
	end
	return ordered
end

-- Ordre du plateau (REFONTE_UI §9.2) : conseillé, disponibles (prix croissant), trop chers (prix croissant),
-- construits, une seule carte « Bientôt ». `soon` : la première candidate gagne.
local RANK: { [CardState]: number } = { Available = 1, TooExpensive = 2, Built = 3, Soon = 4 }

local function order(cards: { Card }, soon: Card?, recommendedId: string?): { Card }
	table.sort(cards, function(a: Card, b: Card): boolean
		if RANK[a.state] ~= RANK[b.state] then
			return RANK[a.state] < RANK[b.state]
		end
		if a.price ~= b.price then
			return a.price < b.price
		end
		return a.id < b.id
	end)
	if recommendedId then
		for index, card in cards do
			if card.id == recommendedId then
				card.recommended = true
				table.remove(cards, index)
				table.insert(cards, 1, card)
				break
			end
		end
	end
	if soon then
		table.insert(cards, soon)
	end
	return cards
end

-- Onglet Bâtir : familles ouvertes (carnet), genres constructibles, construits (déplacer), une carte Bientôt.
function BuildTrayRules.BuildCards(input: TrayInput): { Card }
	local cards: { Card } = {}
	local soon: Card? = nil
	local context = contextOf(input)
	local firstAvailable: string? = nil
	local missionCard: string? = nil
	for _, family in SpotRules.FamilyOrder() do
		local familySpec = ValleyTemplate.EmplacementFamilies[family]
		local free = #SpotRules.FreeSpots(input.buildings, family)
		if SpotRules.IsFamilyOpen(family, input.phase) then
			for _, kind in kindsOfFamily(family) do
				local spec = Buildings.Specs[kind]
				if spec ~= nil and spec.placement == "Spot" then
					local count, firstId = countKind(input.buildings, kind)
					local condition = lockCondition(input, kind)
					if count > 0 and SpotRules.AtCap(input.buildings, kind) then
						-- Plafond atteint : « Construit · Déplacer (gratuit) ».
						table.insert(cards, {
							id = kind,
							tab = "Build",
							kind = kind,
							family = family,
							state = "Built",
							action = "Move",
							price = 0,
							recommended = false,
							moveId = firstId,
							freeSpots = free,
						})
					elseif condition ~= nil then
						if soon == nil then
							soon = {
								id = "Soon",
								tab = "Build",
								kind = kind,
								family = family,
								state = "Soon",
								action = "None",
								price = SpotRules.BuildPrice(kind),
								recommended = false,
								freeSpots = free,
								condition = condition,
							}
						end
					elseif
						not SpotRules.AtCap(input.buildings, kind)
						and #SpotRules.BuildableKinds(context, family) > 0
					then
						local state: CardState = if input.cents >= SpotRules.BuildPrice(kind)
							then "Available"
							else "TooExpensive"
						table.insert(cards, {
							id = kind,
							tab = "Build",
							kind = kind,
							family = family,
							state = state,
							action = "Spot",
							price = SpotRules.BuildPrice(kind),
							recommended = false,
							freeSpots = free,
						})
						if state == "Available" and firstAvailable == nil then
							firstAvailable = kind
						end
						if input.mission == kind then
							missionCard = kind
						end
					end
				end
			end
		elseif soon == nil and familySpec ~= nil and familySpec.stage ~= "AfterAlpha" then
			-- Famille d'un lot à venir : la première annonce le prochain déblocage.
			soon = {
				id = "Soon",
				tab = "Build",
				kind = familySpec.accepts[1],
				family = family,
				state = "Soon",
				action = "None",
				price = 0,
				recommended = false,
				freeSpots = free,
				condition = if familySpec.stage == "Notebook" or familySpec.stage == "Awakening"
					then "Notebook"
					else "Alpha",
			}
		end
	end
	return order(cards, soon, missionCard or firstAvailable)
end

-- Prix « dès » d'une piste : la plus courte permise (Config/Economy.Slope.MinLength).
function BuildTrayRules.SlopeFromPrice(): number
	return EconomyRules.SlopeCost(Economy.Slope.MinLength)
end

-- Onglet Pistes : « Nouvelle piste » (conseillée si permise), sinon une carte Bientôt avec la condition du domaine.
-- (« Retracer » une piste existante : pas encore proposé, B6 partie 4.)
function BuildTrayRules.SlopeCards(input: TrayInput): { Card }
	if input.phase ~= "FreeBuild" then
		return {}
	end
	local cards = BuildTrayRules.SlopeOnlyCards(input)
	-- 2026-12-08 (bug PS5 : le télésiège n'était posable nulle part à la manette) : carte « Télésiège » en tête,
	-- conseillée quand la piste suivante attend le télésiège.
	if input.chairAllowed == true then
		local cost = EconomyAlpha.Chair.Cost
		local affordable = input.cents >= cost
		table.insert(cards, 1, {
			id = "Chair",
			tab = "Slopes",
			kind = "Chair",
			state = if affordable then "Available" else "TooExpensive",
			action = "Chair",
			price = cost,
			recommended = affordable and input.slopeRefusal ~= nil,
			freeSpots = 0,
		})
	end
	-- 2026-12-08 (bug PS5 : démolir une piste à la manette n'était possible que par le mode Décor) : une carte par
	-- piste posée, en fin de liste ; le contrôleur demande une 2e pression avant d'envoyer SlopeRemove.
	for _, slope in input.slopes or {} do
		table.insert(cards, {
			id = `Demolish:{slope.id}`,
			tab = "Slopes",
			kind = nil,
			state = "Available",
			action = "Demolish",
			price = slope.refund,
			recommended = false,
			freeSpots = 0,
			slopeId = slope.id,
			difficulty = slope.difficulty,
		})
	end
	return cards
end

function BuildTrayRules.SlopeOnlyCards(input: TrayInput): { Card }
	local price = BuildTrayRules.SlopeFromPrice()
	if input.slopeRefusal == nil then
		return {
			{
				id = "NewSlope",
				tab = "Slopes",
				kind = nil,
				state = if input.cents >= price then "Available" else "TooExpensive",
				action = "Slope",
				price = price,
				recommended = input.cents >= price,
				freeSpots = 0,
			},
		}
	end
	return {
		{
			id = "Soon",
			tab = "Slopes",
			kind = nil,
			state = "Soon",
			action = "None",
			price = price,
			recommended = false,
			freeSpots = 0,
			condition = input.slopeNeed or input.slopeRefusal,
		},
	}
end

-- Genres de décor du plateau (Config/Buildings.Order puis KitOrder ; placement "Decor").
function BuildTrayRules.DecorKinds(): { string }
	local list: { string } = {}
	for _, source in { Buildings.Order, Buildings.KitOrder } do
		for _, kind in source do
			local spec = Buildings.Specs[kind]
			if spec and spec.placement == "Decor" and table.find(list, kind) == nil then
				table.insert(list, kind)
			end
		end
	end
	return list
end

-- Onglet Décor : conseillé = le premier décor abordable encore jamais posé (sinon le premier abordable) ;
-- décor offert en attente (GiftsPending) : prix 0. Plafond atteint : carte « Construit » sans action.
function BuildTrayRules.DecorCards(input: TrayInput): { Card }
	local cards: { Card } = {}
	local soon: Card? = nil
	local firstNew: string? = nil
	local firstAvailable: string? = nil
	if input.phase ~= "FreeBuild" then
		return cards
	end
	for _, kind in BuildTrayRules.DecorKinds() do
		local spec = Buildings.Specs[kind]
		local count = countKind(input.buildings, kind)
		local condition = lockCondition(input, kind)
		local gift = input.giftsPending > 0 and spec.category == "Decor" -- comme BuildController (isGift)
		local price = if gift then 0 else SpotRules.BuildPrice(kind)
		if condition ~= nil then
			if soon == nil then
				soon = {
					id = "Soon",
					tab = "Decor",
					kind = kind,
					state = "Soon",
					action = "None",
					price = SpotRules.BuildPrice(kind),
					recommended = false,
					freeSpots = 0,
					condition = condition,
				}
			end
		elseif count >= spec.maxCount then
			table.insert(cards, {
				id = kind,
				tab = "Decor",
				kind = kind,
				state = "Built",
				action = "None",
				price = SpotRules.BuildPrice(kind),
				recommended = false,
				freeSpots = 0,
			})
		else
			local state: CardState = if input.cents >= price then "Available" else "TooExpensive"
			table.insert(cards, {
				id = kind,
				tab = "Decor",
				kind = kind,
				state = state,
				action = "Decor",
				price = price,
				recommended = false,
				freeSpots = 0,
				gift = gift,
			})
			if state == "Available" then
				firstAvailable = firstAvailable or kind
				if count == 0 then
					firstNew = firstNew or kind
				end
			end
		end
	end
	return order(cards, soon, firstNew or firstAvailable)
end

-- Plateau complet et onglet d'ouverture (REFONTE_UI §9.2) : l'onglet de la mission, sinon le premier onglet qui a
-- un conseillé (Bâtir, puis Pistes, puis Décor), sinon le dernier vu (`lastTab`), sinon Bâtir. La carte d'ouverture
-- est toujours la n° 1 (le conseillé est en tête).
function BuildTrayRules.Build(input: TrayInput, lastTab: Tab?): Tray
	local tabs: { [Tab]: { Card } } = {
		Build = BuildTrayRules.BuildCards(input),
		Slopes = BuildTrayRules.SlopeCards(input),
		Decor = BuildTrayRules.DecorCards(input),
	}
	local openTab: Tab? = nil
	for _, tab in BuildTrayRules.Tabs do
		local first = tabs[tab][1]
		if first and first.recommended and input.mission ~= nil and first.kind == input.mission then
			openTab = tab
			break
		end
	end
	if openTab == nil then
		for _, tab in BuildTrayRules.Tabs do
			local first = tabs[tab][1]
			if first and first.recommended then
				openTab = tab
				break
			end
		end
	end
	return { tabs = tabs, openTab = openTab or lastTab or "Build", openIndex = 1 }
end

-- Le plateau a-t-il un conseillé (point Lueur de l'onglet) ?
function BuildTrayRules.HasRecommended(cards: { Card }): boolean
	local first = cards[1]
	return first ~= nil and first.recommended
end

-- ===== Tracés de piste (Court · Conseillé · Long) =====

local function evaluate(context: SlopeRules.SlopeContext, id: RouteId, points: { Vector2 }): Route?
	local ok, refusal, metrics, cost = SlopeRules.Evaluate(context, points, true)
	if metrics == nil then
		return nil
	end
	if not ok and refusal ~= "Funds" then
		return nil
	end
	return {
		id = id,
		points = points,
		ok = ok,
		refusal = refusal,
		lengthMeters = metrics.lengthMeters,
		difficulty = metrics.difficulty,
		cost = cost or metrics.cost,
	}
end

local function inside(zones: { BuildGeometry.Zone }, p: Vector2): Vector2
	return BuildGeometry.ClosestPointInZones(zones, p, SlopeRules.AutoMargin) or BuildGeometry.SnapPoint(p)
end

-- Courbe en S entre a et b : `count` virages décalés de ±amplitude, ramenés dans le couloir.
local function bent(
	zones: { BuildGeometry.Zone },
	a: Vector2,
	b: Vector2,
	count: number,
	amplitude: number
): { Vector2 }
	local axis = b - a
	local normal = if axis.Magnitude > 1e-6 then Vector2.new(-axis.Y, axis.X).Unit else Vector2.zero
	local points: { Vector2 } = { a }
	for k = 1, count do
		local side = if k % 2 == 1 then 1 else -1
		table.insert(points, inside(zones, a + axis * (k / (count + 1)) + normal * (amplitude * side)))
	end
	table.insert(points, b)
	return points
end

-- Les 3 tracés proposés entre un départ et une arrivée (CONSTRUCTION_ENCADREE §4.4) : Conseillé = SlopeRules.AutoRoute
-- (le tracé du guide) ; Court = la corde, un seul virage au milieu ; Long = courbe en S plus large (écart essayé du plus
-- grand au plus petit). Un tracé refusé pour une autre raison que les fonds n'est pas proposé. Renvoie (tracés dans
-- l'ordre Court, Conseillé, Long ; index du Conseillé ; refus si aucun tracé).
function BuildTrayRules.Routes(
	context: SlopeRules.SlopeContext,
	start: Vector2,
	finish: Vector2
): ({ Route }, number, string?)
	local best, refusal = SlopeRules.AutoRoute(context, start, finish)
	if best == nil or (refusal ~= nil and refusal ~= "Funds") then
		return {}, 0, refusal or "Invalid"
	end
	local bestRoute = evaluate(context, "Best", best)
	if bestRoute == nil then
		return {}, 0, refusal or "Invalid"
	end
	local a, b = best[1], best[#best]
	local zones = context.zones
	local routes: { Route } = {}
	local short = evaluate(context, "Short", bent(zones, a, b, 1, 0))
	if short and short.lengthMeters < bestRoute.lengthMeters - 0.5 then
		table.insert(routes, short)
	end
	table.insert(routes, bestRoute)
	local bestIndex = #routes
	for _, amplitude in LONG_BENDS do
		local long = evaluate(context, "Long", bent(zones, a, b, 3, amplitude))
		if long and long.lengthMeters > bestRoute.lengthMeters + 0.5 then
			table.insert(routes, long)
			break
		end
	end
	return routes, bestIndex, nil
end

-- Tracé présélectionné (§9.4) : le Conseillé s'il est abordable, sinon le moins cher abordable, sinon le moins cher.
function BuildTrayRules.DefaultRoute(routes: { Route }, bestIndex: number): number
	local best = routes[bestIndex]
	if best and best.ok then
		return bestIndex
	end
	local chosen, cheapest = 0, math.huge
	for index, route in routes do
		if route.ok and route.cost < cheapest then
			chosen, cheapest = index, route.cost
		end
	end
	if chosen > 0 then
		return chosen
	end
	for index, route in routes do
		if route.cost < cheapest then
			chosen, cheapest = index, route.cost
		end
	end
	return math.max(chosen, math.min(1, #routes))
end

-- ===== Mode Modifier (virages) =====

-- Déplace le virage `index` (2..#points-1) de `delta` studs, ramené dans le couloir. Renvoie (points, ramené ?).
function BuildTrayRules.MoveBend(
	zones: { BuildGeometry.Zone },
	points: { Vector2 },
	index: number,
	delta: Vector2
): ({ Vector2 }, boolean)
	if index <= 1 or index >= #points then
		return points, false
	end
	local wanted = points[index] + delta
	local placed = inside(zones, wanted)
	local out = table.clone(points)
	out[index] = BuildGeometry.SnapPoint(placed)
	return out, (placed - wanted).Magnitude > CLAMP_TOLERANCE
end

-- Ajoute un virage au milieu du plus long tronçon (R1). Renvoie (points, index du nouveau virage) ou (points, nil)
-- si le maximum est atteint.
function BuildTrayRules.AddBend(points: { Vector2 }): ({ Vector2 }, number?)
	if #points - 2 >= BuildTrayRules.MaxBends or #points < 2 then
		return points, nil
	end
	local longest, at = -1, 1
	for i = 1, #points - 1 do
		local length = (points[i + 1] - points[i]).Magnitude
		if length > longest then
			longest, at = length, i
		end
	end
	local out = table.clone(points)
	table.insert(out, at + 1, BuildGeometry.SnapPoint((points[at] + points[at + 1]) / 2))
	return out, at + 1
end

-- Retire le virage `index` (L1) ; au moins MinBends virage reste. Renvoie (points, retiré ?).
function BuildTrayRules.RemoveBend(points: { Vector2 }, index: number): ({ Vector2 }, boolean)
	if #points - 2 <= BuildTrayRules.MinBends or index <= 1 or index >= #points then
		return points, false
	end
	local out = table.clone(points)
	table.remove(out, index)
	return out, true
end

-- Pente lissée : un virage plus haut que le précédent ou plus bas que le suivant (tronçon qui remonte) est rapproché du
-- milieu de ses voisins, en quelques passes. Renvoie (points, lissé ?).
function BuildTrayRules.Smooth(points: { Vector2 }, heightAt: (Vector2) -> number?): ({ Vector2 }, boolean)
	local out = table.clone(points)
	local changed = false
	for _ = 1, SMOOTH_PASSES do
		local moved = false
		for i = 2, #out - 1 do
			local before, here, after = heightAt(out[i - 1]), heightAt(out[i]), heightAt(out[i + 1])
			if before and here and after and (here >= before or here <= after) then
				out[i] = BuildGeometry.SnapPoint(out[i]:Lerp((out[i - 1] + out[i + 1]) / 2, 0.5))
				moved = true
			end
		end
		if not moved then
			break
		end
		changed = true
	end
	return out, changed
end

-- Une route éditée, évaluée comme un tracé proposé (nil si refusée pour autre chose que les fonds).
function BuildTrayRules.EvaluateRoute(context: SlopeRules.SlopeContext, points: { Vector2 }): Route?
	return evaluate(context, "Best", points)
end

return table.freeze(BuildTrayRules)
