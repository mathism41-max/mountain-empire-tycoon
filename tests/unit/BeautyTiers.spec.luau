--!strict
-- BeautyTiers.spec : beauté qui rapporte (DEC-087, docs/design/BEAUTE_QUI_RAPPORTE.md §2 et §5) : Config (4 paliers, points, versions), palier d'un lieu (BeautyRules.TierOf / PlaceTiers / PlaceVersions), achats « en plus » des clients encaissés (VisitorRules.BeautyExtras : pied des pistes, location, buvette, village), Fête × 2, fenêtre de recette (€/min). Le service (BeautyService : attributs, bannière) se vérifie en Play. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BeautyRules = require(Shared.Utilities.BeautyRules)
local Economy = require(Shared.Config.Economy)
local TestKit = require(script.Parent.TestKit)
local VisitorRules = require(Shared.Utilities.VisitorRules)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local RENTAL_PRICE = 1_500
local SHOPS = {
	{ kind = "VillageShop1", sharePoints = 25, priceCents = 200 },
	{ kind = "VillageShop2", sharePoints = 20, priceCents = 250 },
	{ kind = "VillageCafe", sharePoints = 25, priceCents = 200 },
	{ kind = "VillageResto", sharePoints = 20, priceCents = 450 },
}

-- Environnement minimal de BeautyExtras : paliers, guichet (Fête, petits endroits, location), buvette, village.
local function env(tiers: { [string]: number }?, options: { [string]: any }?): any
	local o = options or {}
	return {
		beautyTiers = tiers,
		counter = {
			spendMultiplier = o.multiplier or 1,
			smallSpots = o.spots,
			rentalPrice = RENTAL_PRICE,
		},
		rentalLevel = if o.noRental then 0 else 1,
		cafeLevel = if o.noCafe then 0 else 1,
		village = if o.shops then { shops = o.shops } else nil,
	}
end

-- `clients` clients encaissés ; `equipped(k)` : le client k est déjà équipé (ne loue pas).
local function serve(e: any, clients: number, equipped: ((number) -> boolean)?): (number, any, any)
	local state = VisitorRules.NewState(50, 0)
	local report = VisitorRules.NewReport()
	local total = 0
	for k = 1, clients do
		local needsRental = if equipped then not equipped(k) else true
		total += VisitorRules.BeautyExtras(state, e, report, needsRental)
	end
	return total, report, state
end

return function(test: TestKit.TestFn)
	test("Config : paliers 25 / 50 / 75 / 100, +1 +1 +2 +2 (plafond 6), versions 0 / 0 / 2 / 3, 4 lieux", function()
		local beauty = Economy.Beauty
		Equal(table.concat(beauty.Tiers, ","), "25,50,75,100")
		Equal(table.concat(beauty.TierPoints, ","), "1,1,2,2")
		Equal(table.concat(beauty.TierVersion, ","), "0,0,2,3")
		Equal(beauty.TierCap, 6)
		Equal(table.concat(beauty.TierPlaces, ","), "Base,Rental,Cafe,Village")
		Equal(BeautyRules.TierPointsOf(0), 0)
		Equal(BeautyRules.TierPointsOf(1), 1)
		Equal(BeautyRules.TierPointsOf(2), 2)
		Equal(BeautyRules.TierPointsOf(3), 4)
		Equal(BeautyRules.TierPointsOf(4), 6)
		Equal(BeautyRules.NextTierAt(0), 25)
		Equal(BeautyRules.NextTierAt(4), 0)
	end)

	test("palier : seuils dans l'ordre, Superbe exige la version 2, Carte postale la version 3", function()
		local function tierOf(beauty: number, version: number?): string
			local tier, need = BeautyRules.TierOf(beauty, version)
			return `{tier}/{need}`
		end
		Equal(tierOf(0), "0/0")
		Equal(tierOf(24.9), "0/0")
		Equal(tierOf(25), "1/0", "Coquet")
		Equal(tierOf(50), "2/0", "Charmant")
		Equal(tierOf(82, 1), "2/2", "beauté de Superbe sans la version 2 : Charmant, il manque la v2")
		Equal(tierOf(82, 2), "3/0", "Superbe")
		Equal(tierOf(100, 2), "3/3", "Carte postale : il manque la v3")
		Equal(tierOf(100, 3), "4/0", "Carte postale")
		Equal(tierOf(0 / 0), "0/0", "NaN : aucun palier")
	end)

	test("lieux : versions des bâtiments (objets rattachés), village = niveau du meilleur commerce", function()
		local anchors: { BeautyRules.PlaceAnchor } = {
			{ place = "Cafe", position = Vector2.new(0, 0) },
			{ place = "Rental", position = Vector2.new(200, 0) },
		}
		local looks: { BeautyRules.LookInput } = {
			{ key = "Cafe", position = Vector2.new(5, 0), points = 5, version = 3, building = true },
			{ key = "Bench", position = Vector2.new(4, 0), points = 2, version = 3, building = false },
			{ key = "Rental", position = Vector2.new(205, 0), points = 3, version = 2, building = true },
			{ key = "Far", position = Vector2.new(900, 0), points = 3, version = 3, building = true },
		}
		local versions = BeautyRules.PlaceVersions(looks, anchors)
		Equal(versions.Cafe, 3)
		Equal(versions.Rental, 2)
		Nil(versions.Base, "ni bâtiment ni lieu")
		local result: any =
			{ places = { Base = 30, Rental = 80, Cafe = 100 }, station = 70, assigned = {}, village = 80 }
		local tiers = BeautyRules.PlaceTiers(result, versions, 1)
		Equal(tiers.Base.tier, 1)
		Equal(tiers.Rental.tier, 3)
		Equal(tiers.Cafe.tier, 4)
		Equal(tiers.Cafe.points, 6)
		Equal(tiers.Village.tier, 2, "village construit sans niveau 2 : Charmant")
		Equal(tiers.Village.needVersion, 2)
		Equal(BeautyRules.PlaceTiers(result, versions, 2).Village.tier, 3, "un commerce au niveau 2 : Superbe")
		local points = BeautyRules.TierPointsEnv(tiers)
		Equal(points.Base, 1)
		Equal(points.Rental, 4)
		Equal(points.Cafe, 6)
		Equal(points.Village, 2)
	end)

	test("buvette : 4 chocolats en plus sur 100 clients à Superbe, 1 à Coquet, 0 sans buvette ni palier", function()
		local price = VisitorRules.CafePrice(1)
		local total, report = serve(env({ Cafe = 4 }), 100)
		Equal(report.cocoas, 4)
		Equal(total, 4 * price)
		Equal(report.beautySales.Cafe, 4)
		Equal(report.beautyCents.Cafe, 4 * price)
		Equal((serve(env({ Cafe = 1 }), 100)), price)
		Equal((serve(env({ Cafe = 4 }, { noCafe = true }), 100)), 0)
		Equal((serve(env(nil), 100)), 0, "sans paliers : rien")
	end)

	test("pied des pistes : luge à 30 % + Charmant (2) = 32 achats sur 100, part bornée à 100", function()
		local spots = { { kind = "KidsSledRun", sharePoints = 30, priceCents = 300 } }
		local e = env({ Base = 2 }, { spots = spots })
		local state = VisitorRules.NewState(50, 0)
		local report = VisitorRules.NewReport()
		local total = 0
		for _ = 1, 100 do
			total += VisitorRules.SmallSpotSales(state, e, report)
			total += VisitorRules.BeautyExtras(state, e, report, true)
		end
		Equal(report.smallSales.KidsSledRun, 32)
		Equal(report.beautySales.Base, 2)
		Equal(total, 32 * 300)
		-- Part de 99 % + 6 : bornée à 100 -> 1 achat en plus sur 100 seulement.
		local capped = env({ Base = 6 }, { spots = { { kind = "PhotoSpot", sharePoints = 99, priceCents = 100 } } })
		local _, cappedReport = serve(capped, 100)
		Equal(cappedReport.beautySales.Base, 1)
	end)

	test(
		"location : Carte postale (6), 100 clients dont 50 équipés -> 3 skis de test au prix de la location",
		function()
			local total, report = serve(env({ Rental = 6 }), 100, function(k: number): boolean
				return k % 2 == 0
			end)
			Equal(report.beautySales.Rental, 3)
			Equal(total, 3 * RENTAL_PRICE)
			Equal((serve(env({ Rental = 6 }), 100)), 0, "tous louent déjà : aucun ski de test")
			Equal((serve(env({ Rental = 6 }, { noRental = true }), 100, function()
				return true
			end)), 0, "sans location")
		end
	)

	test("village : Superbe (4), 4 commerces -> 4 achats en plus, un par commerce à tour de rôle", function()
		local _, report = serve(env({ Village = 4 }, { shops = SHOPS }), 100)
		Equal(report.beautySales.Village, 4)
		for _, shop in SHOPS do
			Equal(report.villageSales[shop.kind], 1, shop.kind)
		end
		Equal(report.beautyCents.Village, 200 + 250 + 200 + 450)
		Equal(report.villageCents, 200 + 250 + 200 + 450)
		Equal((serve(env({ Village = 4 }), 100)), 0, "sans commerce : rien")
	end)

	test("Fête : ventes × 2 (jamais × 3) ; déterministe : ⌊N × points / 100⌋", function()
		local price = VisitorRules.CafePrice(1)
		local party = serve(env({ Cafe = 4 }, { multiplier = 2 }), 100)
		Equal(party, 4 * price * 2)
		local _, report = serve(env({ Cafe = 6, Base = 0 }), 1_000)
		Equal(report.cocoas, 60)
	end)

	test("fenêtre de recette : 5 seaux de 60 s, moyenne par minute, seaux anciens oubliés", function()
		local window = BeautyRules.NewEarnWindow(5, 60)
		for second = 0, 299 do
			BeautyRules.EarnAdd(window, { Cafe = 10 }, second)
		end
		Equal(BeautyRules.EarnPerMinute(window, "Cafe", 299), 600, "10 c/s = 6,00 €/min")
		Equal(BeautyRules.EarnPerMinute(window, "Base", 299), 0)
		Near(BeautyRules.EarnPerMinute(window, "Cafe", 420), 240, 1, "2 minutes encore dans la fenêtre")
		Equal(BeautyRules.EarnPerMinute(window, "Cafe", 2_000), 0, "tout est sorti de la fenêtre")
		True(BeautyRules.EarnPerMinute(window, "Nope", 2_000) == 0)
	end)
end
