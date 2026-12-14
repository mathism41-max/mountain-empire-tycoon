--!strict
-- BuildTray.spec : tests du menu « Construire » encadré (B6, partie 4) : listes qui bouclent, nombre de pressions (3 pour le conseillé, 8 au plus pour un bâtiment depuis l'onglet Bâtir, 3 ou 4 pour une piste), cartes du plateau (ordre, une seule « Bientôt », construits à déplacer), 3 tracés Court / Conseillé / Long et mode Modifier. Propriétaire : lead-luau-developer.
-- Références : docs/design/CONSTRUCTION_ENCADREE.md §4.2 et §7 (critères 2, 3, 4, 11) ; docs/ui/REFONTE_UI.md §9.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildTrayRules = require(ReplicatedStorage.Shared.Utilities.BuildTrayRules)
local Buildings = require(ReplicatedStorage.Shared.Config.Buildings)
local MultPrices = require(ReplicatedStorage.Shared.Utilities.MultPrices)
local SlopeRules = require(ReplicatedStorage.Shared.Utilities.SlopeRules)
local SpotRules = require(ReplicatedStorage.Shared.Utilities.SpotRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

type Placed = SpotRules.Placed

-- Station juste après le carnet d'Émile : location sur Rental_A, garage sur Groomer_A.
local function carnetStation(): { Placed }
	return {
		{ id = 1, kind = "Rental", x = -12.5, z = -112.5, rot = 0, spot = "Rental_A" },
		{ id = 2, kind = "Groomer", x = -100, z = -100, rot = 12, spot = "Groomer_A" },
	}
end

local function input(cents: number, buildings: { Placed }?): BuildTrayRules.TrayInput
	return {
		buildings = buildings or carnetStation(),
		phase = "FreeBuild",
		stationOpen = true,
		stars = 1,
		cents = cents,
		giftsPending = 0,
		slopeRefusal = nil,
		slopeNeed = nil,
		mission = nil,
	}
end

local function indexOfTab(tab: string): number
	return table.find(BuildTrayRules.Tabs, tab :: any) or 0
end

-- Plan incliné synthétique : hauteur = 0,2 × z (le haut de la piste a le plus grand z), couloir de 300 × 1 200 studs.
local PLANE_ZONE = { center = Vector2.new(0, 500), half = Vector2.new(150, 600), yaw = 0 }
local function planeContext(balance: number?): SlopeRules.SlopeContext
	return {
		zones = { PLANE_ZONE },
		slopeCount = 0,
		lifts = {},
		heightAt = function(p: Vector2): number?
			return p.Y * 0.2
		end,
		balance = balance,
		checkReach = false,
	}
end

return function(test: TestKit.TestFn)
	test("listes : boucle (cartes, emplacements), sans boucle (tracés), distance minimale", function()
		Equal(BuildTrayRules.Wrap(4, 1, 4), 1)
		Equal(BuildTrayRules.Wrap(1, -1, 4), 4)
		Equal(BuildTrayRules.Wrap(2, 1, 0), 1, "liste vide")
		Equal(BuildTrayRules.Clamp(3, 1, 3), 3)
		Equal(BuildTrayRules.Clamp(1, -1, 3), 1)
		Equal(BuildTrayRules.LoopDistance(1, 4, 4), 1, "en arrière")
		Equal(BuildTrayRules.LoopDistance(1, 3, 4), 2)
		Equal(BuildTrayRules.LoopDistance(1, 1, 1), 0)
		Equal(BuildTrayRules.LoopDistance(3, 1, 3), 1, "onglets : Décor -> Bâtir en une pression")
	end)

	test("critère 3 : le conseillé sur l'emplacement conseillé = 3 pressions (Triangle, Croix, Croix)", function()
		-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
		MultPrices.WithEnabled(false, function()
			local tray = BuildTrayRules.Build(input(10_000), nil)
			Equal(tray.openTab, "Build")
			Equal(tray.openIndex, 1)
			local first = tray.tabs.Build[1]
			True(first.recommended, "carte conseillée en tête")
			Equal(first.kind, "PhotoSpot", "1re mission du carnet : le point photo")
			local open = indexOfTab(tray.openTab)
			local spots = SpotRules.FreeSpots(carnetStation(), first.family :: string)
			Equal(
				BuildTrayRules.Presses({
					openTab = open,
					tab = open,
					card = 1,
					cardCount = #tray.tabs.Build,
					spot = 1,
					spotCount = #spots,
				}),
				3
			)
		end)
	end)

	test(
		"critère 3 : tout bâtiment sur tout emplacement libre, depuis l'onglet Bâtir = 8 pressions au plus",
		function()
			local tray = BuildTrayRules.Build(input(100_000), nil)
			Equal(tray.openTab, "Build")
			local cards = tray.tabs.Build
			local open = indexOfTab("Build")
			local worst = 0
			for cardIndex, card in cards do
				if card.action == "Spot" or card.action == "Move" then
					local spots = SpotRules.FreeSpots(carnetStation(), card.family :: string)
					True(#spots >= 1, `{card.id} : au moins un emplacement libre`)
					for spotIndex = 1, #spots do
						local presses = BuildTrayRules.Presses({
							openTab = open,
							tab = open,
							card = cardIndex,
							cardCount = #cards,
							spot = spotIndex,
							spotCount = #spots,
						})
						worst = math.max(worst, presses)
					end
				end
			end
			True(worst <= BuildTrayRules.MaxPresses, `pire cas {worst} <= {BuildTrayRules.MaxPresses}`)
		end
	)

	test(
		"critère 2 : ordre des cartes (conseillé, disponibles, trop chers, construits, une seule Bientôt)",
		function()
			-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
			MultPrices.WithEnabled(false, function()
				local cards = BuildTrayRules.BuildCards(input(5_000)) -- 50 € : casiers (40 €) seulement
				local rank: { [string]: number } = { Available = 1, TooExpensive = 2, Built = 3, Soon = 4 }
				local soonCount = 0
				for index, card in cards do
					if card.state == "Soon" then
						soonCount += 1
						Equal(index, #cards, "Bientôt en dernier")
					end
					if index > 2 then
						True(rank[cards[index - 1].state] <= rank[card.state], `ordre en {index}`)
					end
				end
				Equal(soonCount, 1, "une seule carte Bientôt")
				Equal(cards[1].kind, "SkiLockers", "le seul abordable est conseillé")
				True(cards[1].recommended)
				local built = 0
				for _, card in cards do
					if card.state == "Built" then
						built += 1
						Equal(card.action, "Move")
						Equal(card.price, 0, "déplacer est gratuit")
						True(card.moveId ~= nil, "objet à déplacer")
					end
				end
				Equal(built, 2, "location et garage : Construit · Déplacer")
				-- Sans argent : aucun conseillé, les commerces sont « trop chers ».
				local poor = BuildTrayRules.BuildCards(input(0))
				True(not poor[1].recommended)
				Equal(poor[1].state, "TooExpensive")
			end)
		end
	)

	test("plateau : rien pendant le Réveil ; mission en cours = carte conseillée", function()
		local awakening = input(100_000)
		awakening.phase = "Awakening"
		local tray = BuildTrayRules.Build(awakening, nil)
		for _, card in tray.tabs.Build do
			Equal(card.state, "Soon", "Réveil : aucune carte constructible")
		end
		Equal(#tray.tabs.Slopes, 0)
		Equal(#tray.tabs.Decor, 0)
		local withMission = input(100_000)
		withMission.mission = "MulledWineStand"
		local cards = BuildTrayRules.BuildCards(withMission)
		Equal(cards[1].kind, "MulledWineStand")
		True(cards[1].recommended)
	end)

	test("pistes : 3 pressions onglet ouvert, 4 sinon ; Bientôt si le domaine refuse", function()
		Equal(BuildTrayRules.SlopePresses(true, 2, 2), 3)
		Equal(BuildTrayRules.SlopePresses(false, 2, 2), 4)
		Equal(BuildTrayRules.SlopePresses(true, 1, 2), 4, "un autre tracé : une pression de plus")
		local cards = BuildTrayRules.SlopeCards(input(100_000))
		Equal(#cards, 1)
		Equal(cards[1].id, "NewSlope")
		True(cards[1].recommended)
		local capped = input(100_000)
		capped.slopeRefusal = "Locked"
		capped.slopeNeed = "Welcome100Skiers"
		local soon = BuildTrayRules.SlopeCards(capped)
		Equal(soon[1].state, "Soon")
		Equal(soon[1].condition, "Welcome100Skiers")
		-- 2026-12-08 : télésiège permis -> carte « Télésiège » en tête, conseillée si la 3e piste l'attend.
		capped.slopeNeed = "Chairlift"
		capped.chairAllowed = true
		capped.cents = 200_000 -- le télésiège coûte 1 200 €
		local withChair = BuildTrayRules.SlopeCards(capped)
		Equal(#withChair, 2)
		Equal(withChair[1].id, "Chair")
		Equal(withChair[1].action, "Chair")
		True(withChair[1].recommended)
		Equal(withChair[2].state, "Soon")
		-- 2026-12-08 : une carte « Démolir » par piste posée, en fin de liste.
		capped.slopes = { { id = 7, refund = 1234, difficulty = "Red" } }
		local withDemolish = BuildTrayRules.SlopeCards(capped)
		Equal(#withDemolish, 3)
		Equal(withDemolish[3].action, "Demolish")
		Equal(withDemolish[3].slopeId, 7)
		Equal(withDemolish[3].price, 1234)
	end)

	test("décor : conseillé = premier abordable jamais posé ; offert = 0 € ; poser = 4 pressions", function()
		local cards = BuildTrayRules.DecorCards(input(100_000))
		True(#cards > 0)
		True(cards[1].recommended)
		Equal(cards[1].action, "Decor")
		for _, card in cards do
			if card.kind then
				local spec = Buildings.Specs[card.kind]
				True(spec ~= nil and spec.placement == "Decor", `{card.kind} est un décor`)
			end
		end
		local gifted = input(0)
		gifted.giftsPending = 1
		local free = BuildTrayRules.DecorCards(gifted)
		Equal(free[1].price, 0)
		Equal(free[1].state, "Available")
		-- Triangle · L1 (Bâtir -> Décor, la liste boucle) · Croix (carte) · Croix (poser).
		Equal(1 + BuildTrayRules.LoopDistance(indexOfTab("Build"), indexOfTab("Decor"), 3) + 1 + 1, 4)
	end)

	test("critère 11 : 3 tracés Court < Conseillé < Long, tous acceptés, le Conseillé au milieu", function()
		local routes, bestIndex, refusal =
			BuildTrayRules.Routes(planeContext(1_000_000), Vector2.new(0, 900), Vector2.new(0, 100))
		Equal(refusal, nil)
		Equal(#routes, 3)
		Equal(bestIndex, 2)
		Equal(routes[1].id, "Short")
		Equal(routes[2].id, "Best")
		Equal(routes[3].id, "Long")
		True(routes[1].lengthMeters < routes[2].lengthMeters, "Court plus court")
		True(routes[2].lengthMeters < routes[3].lengthMeters, "Long plus long")
		for _, route in routes do
			True(route.ok, `{route.id} accepté`)
			local ok = SlopeRules.Evaluate(planeContext(1_000_000), route.points, true)
			True(ok, `{route.id} revalidé comme le serveur`)
			True(route.cost > 0)
		end
		Equal(BuildTrayRules.DefaultRoute(routes, bestIndex), 2)
	end)

	test("trop cher : présélection du moins cher abordable, sinon du moins cher", function()
		local routes, bestIndex =
			BuildTrayRules.Routes(planeContext(1_000_000), Vector2.new(0, 900), Vector2.new(0, 100))
		local shortCost = routes[1].cost
		local tight, tightBest =
			BuildTrayRules.Routes(planeContext(shortCost), Vector2.new(0, 900), Vector2.new(0, 100))
		Equal(#tight, 3, "tracés trop chers montrés quand même")
		Equal(BuildTrayRules.DefaultRoute(tight, tightBest), 1, "seul le Court est abordable")
		local broke, brokeBest = BuildTrayRules.Routes(planeContext(0), Vector2.new(0, 900), Vector2.new(0, 100))
		Equal(broke[brokeBest].refusal, "Funds")
		Equal(BuildTrayRules.DefaultRoute(broke, brokeBest), 1, "aucun abordable : le moins cher")
		Equal(bestIndex, 2)
	end)

	test(
		"mode Modifier : ajouter (5 virages au plus), retirer (1 au moins), déplacer ramené dans le couloir",
		function()
			local points = { Vector2.new(0, 900), Vector2.new(0, 500), Vector2.new(0, 100) }
			local added, at = BuildTrayRules.AddBend(points)
			Equal(#added, 4)
			True(at == 2 or at == 3, "au milieu du plus long tronçon")
			local full = points
			for _ = 1, 10 do
				full = (BuildTrayRules.AddBend(full))
			end
			Equal(#full - 2, BuildTrayRules.MaxBends)
			local _, refused = BuildTrayRules.AddBend(full)
			Equal(refused, nil, "maximum atteint")
			local same, removed = BuildTrayRules.RemoveBend(points, 2)
			Equal(removed, false, "un virage au moins")
			Equal(#same, 3)
			local fewer, ok = BuildTrayRules.RemoveBend(added, 2)
			True(ok)
			Equal(#fewer, 3)
			local moved, clamped = BuildTrayRules.MoveBend({ PLANE_ZONE }, points, 2, Vector2.new(20, 0))
			Equal(clamped, false)
			Equal(moved[2], Vector2.new(20, 500))
			local outside, clampedOut = BuildTrayRules.MoveBend({ PLANE_ZONE }, points, 2, Vector2.new(400, 0))
			True(clampedOut, "virage ramené dans le couloir")
			True(outside[2].X <= 150, "dans le couloir")
			local unchanged = BuildTrayRules.MoveBend({ PLANE_ZONE }, points, 1, Vector2.new(20, 0))
			Equal(unchanged[1], points[1], "le départ ne bouge pas")
		end
	)

	test("pente lissée : un virage qui remonte est rapproché de ses voisins", function()
		local heightAt = function(p: Vector2): number?
			return p.Y * 0.2
		end
		local points = { Vector2.new(0, 900), Vector2.new(0, 950), Vector2.new(0, 100) }
		local smoothed, changed = BuildTrayRules.Smooth(points, heightAt)
		True(changed)
		local h1, h2, h3 =
			heightAt(smoothed[1]) :: number, heightAt(smoothed[2]) :: number, heightAt(smoothed[3]) :: number
		True(h1 > h2 and h2 > h3, "chaque tronçon descend")
		local _, untouched =
			BuildTrayRules.Smooth({ Vector2.new(0, 900), Vector2.new(0, 500), Vector2.new(0, 100) }, heightAt)
		Equal(untouched, false)
	end)
end
