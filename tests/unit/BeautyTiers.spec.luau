--!strict
-- BeautyTiers.spec : beauté qui rapporte (DEC-087, docs/design/BEAUTE_QUI_RAPPORTE.md §2 et §5) : Config (4 paliers, points, versions), palier d'un lieu (BeautyRules.TierOf / PlaceTiers / PlaceVersions), achats « en plus » des clients encaissés (VisitorRules.BeautyExtras : pied des pistes, location, buvette, village), Fête × 2, fenêtre de recette (€/min). Relecture QA et v0.2 : borne du village dans la station (M3), bâtiments attitrés (M5), bannière jamais au chargement (M1, TierSettled / TierGains), palier ouvert par une plaque d'apparence (M4, LookOpens), €/min sur la durée couverte (m3). Le service (BeautyService : attributs, bannière) se vérifie en Play. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BeautyRules = require(Shared.Utilities.BeautyRules)
local Economy = require(Shared.Config.Economy)
local LookRules = require(Shared.Utilities.LookRules)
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

	test(
		"fenêtre de recette : 5 seaux de 60 s, moyenne sur la durée couverte (QA m3), seaux anciens oubliés",
		function()
			local window = BeautyRules.NewEarnWindow(5, 60)
			for second = 0, 299 do
				BeautyRules.EarnAdd(window, { Cafe = 10 }, second)
			end
			Near(BeautyRules.EarnPerMinute(window, "Cafe", 299), 600, 3, "10 c/s = 6,00 €/min")
			Equal(BeautyRules.EarnPerMinute(window, "Base", 299), 0)
			Equal(BeautyRules.EarnPerMinute(window, "Cafe", 420), 300, "1 200 c gardés sur les 4 minutes couvertes")
			Equal(BeautyRules.EarnPerMinute(window, "Cafe", 2_000), 0, "tout est sorti de la fenêtre")
			True(BeautyRules.EarnPerMinute(window, "Nope", 2_000) == 0)
		end
	)

	test("QA m3 : pas de sous-estimation en régime ni de montée lente après la connexion", function()
		-- Régime : 10 c/s depuis longtemps ; seau en cours à moitié : l'ancien calcul (÷ 5 min) donnait ~540.
		local steady = BeautyRules.NewEarnWindow(5, 60)
		for second = 0, 1_229 do
			BeautyRules.EarnAdd(steady, { Base = 10 }, second)
		end
		Near(BeautyRules.EarnPerMinute(steady, "Base", 1_229.5), 600, 3, "seau en cours à moitié : 6,00 €/min")
		-- Connexion à t = 1 000 : 60 s de recette suffisent pour afficher le vrai rythme (l'ancien calcul : 1,20 €/min).
		local fresh = BeautyRules.NewEarnWindow(5, 60)
		for second = 1_000, 1_059 do
			BeautyRules.EarnAdd(fresh, { Cafe = 10 }, second)
		end
		Near(BeautyRules.EarnPerMinute(fresh, "Cafe", 1_059.5), 600, 3, "après 1 minute : 6,00 €/min")
		-- 1re vente isolée : au moins un seau au dénominateur (jamais « 150 €/min »).
		local first = BeautyRules.NewEarnWindow(5, 60)
		BeautyRules.EarnAdd(first, { Village = 250 }, 5_000)
		Equal(BeautyRules.EarnPerMinute(first, "Village", 5_001), 250)
		Equal(first.since.Village, 5_000)
	end)

	-- ===== Relecture QA et BEAUTE v0.2 (docs/reports/qa-beaute-village-2026-12-09.md) =====

	test("v0.2 Config : borne du village 25, bâtiments attitrés = cibles d'apparence existantes", function()
		local beauty = Economy.Beauty
		Equal(beauty.VillageStationCap, 25)
		Equal(beauty.TierBuildings.Counter, "Rental")
		Equal(beauty.TierBuildings.TBar, "Base")
		Equal(beauty.TierBuildings.Chair, "Base")
		Equal(beauty.TierBuildings.Cafe, "Cafe")
		for target, place in beauty.TierBuildings do
			True(LookRules.Target(target) ~= nil, `{target} : cible d'apparence de la Config`)
			True(table.find(beauty.Places, place) ~= nil, `{target} : lieu {place}`)
		end
	end)

	test("v0.2 M3 : 3 lieux à 20 + village 85 -> station 45 ; village garde 85 pour ses paliers", function()
		local result: any = { places = { Base = 20, Rental = 20, Cafe = 20 }, station = 20, assigned = {} }
		local with = BeautyRules.WithVillage(result, 85)
		Equal(with.station, 45, "20 + min(85, 25)")
		Equal(with.village, 85)
		Equal(BeautyRules.PlaceTiers(with, {}, 2).Village.tier, 3, "village 85 + commerce niveau 2 : Superbe")
		local high: any = { places = { Base = 90, Rental = 90, Cafe = 90 }, station = 90, assigned = {} }
		Equal(BeautyRules.WithVillage(high, 25).station, 100, "plafond 100")
		Equal(BeautyRules.WithVillage(result, 10).station, 30, "sous la borne : tout compte")
	end)

	test("v0.2 M5 : le guichet donne sa version à la location où qu'elle soit, jamais au pied des pistes", function()
		local counter = Vector2.new(0, 0)
		local anchors: { BeautyRules.PlaceAnchor } = {
			{ place = "Base", position = Vector2.new(10, 0) }, -- tout près du guichet
			{ place = "Rental", position = Vector2.new(250, 0) }, -- Rental_C : bien au-delà de 30 m
		}
		local looks: { BeautyRules.LookInput } = {
			{ key = "Counter", position = counter, points = 4, version = 2, building = true, target = "Counter" },
		}
		local versions = BeautyRules.PlaceVersions(looks, anchors)
		Equal(versions.Rental, 2, "guichet attitré à la location")
		Nil(versions.Base, "jamais au pied des pistes, même plus proche")
		local result: any = { places = { Base = 80, Rental = 75, Cafe = 0 }, station = 52, assigned = {} }
		local tiers = BeautyRules.PlaceTiers(result, versions, 0)
		Equal(tiers.Rental.tier, 3, "location à 75 + guichet v2 : Superbe")
		Equal(tiers.Base.tier, 2, "pied des pistes sans bâtiment amélioré : Charmant")
		Equal(tiers.Base.needVersion, 2)
		-- Sans location : le guichet ne compte pour personne.
		Nil(BeautyRules.PlaceOfLook(looks[1], { anchors[1] }), "lieu attitré absent : aucun")
		-- Objet non attitré (point photo) : règle des 30 m (lieu le plus proche).
		local photo: BeautyRules.LookInput = {
			key = "o9",
			position = Vector2.new(12, 0),
			points = 4,
			version = 3,
			building = true,
			target = "PhotoSpot",
		}
		Equal(BeautyRules.PlaceOfLook(photo, anchors), "Base")
		local far: BeautyRules.LookInput = {
			key = "o9",
			position = Vector2.new(600, 0),
			points = 4,
			version = 3,
			building = true,
			target = "PhotoSpot",
		}
		Nil(BeautyRules.PlaceOfLook(far, anchors), "hors de portée")
		-- Téléski attitré au pied des pistes, même posé près de la buvette.
		local tbar: BeautyRules.LookInput =
			{ key = "o3", position = Vector2.new(251, 0), points = 4, version = 3, building = true, target = "TBar" }
		Equal(BeautyRules.PlaceOfLook(tbar, anchors), "Base")
	end)

	test(
		"v0.2 M5 : LookRules.BeautyItems porte la cible des bâtiments (guichet, téléski), pas des genres",
		function()
			local objects: { LookRules.LookObject } = {
				{ id = 5, kind = "TBar", x = 0, z = 0, turn = 0 },
				{ id = 6, kind = "Bench", x = 10, z = 0, turn = 0 },
			}
			local upgrades: { [string]: { [string]: number } } =
				{ o5 = { Look = 1 }, Bench = { Look = 2 }, Counter = { Look = 2 } }
			local byKey: { [string]: LookRules.BeautyItem } = {}
			for _, item in LookRules.BeautyItems(upgrades, objects) do
				byKey[item.key] = item
			end
			Equal(byKey.o5.target, "TBar")
			Equal(byKey.o5.version, 2)
			Nil(byKey.Bench.target, "genre de décor : pas un bâtiment")
			Equal(byKey.Bench.building, false)
			Equal(byKey.Counter.target, "Counter")
			Equal(byKey.Counter.version, 3)
			-- Copie hypothétique (M4) : le profil n'est pas modifié.
			local copy = LookRules.WithVersion(upgrades, "o5", 3)
			Equal(copy.o5.Look, 2)
			Equal(upgrades.o5.Look, 1, "profil intact")
			Equal(LookRules.WithVersion(upgrades, "o7", 2).o7.Look, 1, "clé neuve")
		end
	)

	test(
		"QA M1 : aucune bannière au chargement, quel que soit l'ordre (village puis remontées), ensuite oui",
		function()
			local function tiersOf(cafe: number, village: number?): { [string]: BeautyRules.PlaceTier }
				local base: any = { places = { Base = 0, Rental = 0, Cafe = cafe }, station = 0, assigned = {} }
				return BeautyRules.PlaceTiers(BeautyRules.WithVillage(base, village), {}, 1)
			end
			local function settledWith(villageKnown: boolean, pending: number, maintenance: boolean?, elapsed: number?)
				return BeautyRules.TierSettled({
					villageKnown = villageKnown,
					liftsPending = pending,
					maintenance = maintenance == true,
					elapsed = elapsed or 1,
				})
			end
			-- Séquence de BeautyService : 1er calcul (village inconnu, 0) puis SetVillageBeauty(25).
			local settled = false
			local first = tiersOf(0, nil)
			Equal(#BeautyRules.TierGains(nil, first, settled), 0, "1er calcul : rien")
			settled = settled or settledWith(false, 0)
			True(not settled, "village pas encore reçu : base pas posée")
			local second = tiersOf(0, 25)
			Equal(second.Village.tier, 1, "le palier du village « monte » au chargement")
			Equal(#BeautyRules.TierGains(first, second, settled), 0, "aucune bannière : chargement")
			settled = settled or settledWith(true, 0)
			True(settled, "village reçu, remontées mesurées : base posée")
			-- En jeu : une décoration fait passer la buvette à Coquet -> bannière.
			local third = tiersOf(25, 25)
			local gains = BeautyRules.TierGains(second, third, settled)
			Equal(#gains, 1)
			Equal(gains[1].place, "Cafe")
			Equal(gains[1].tier, 1)
			Equal(#BeautyRules.TierGains(third, second, settled), 0, "jamais à la perte d'un palier")
			-- Remontées pas encore mesurées, quarantaine : base pas posée ; délai de grâce : posée.
			True(not settledWith(true, 1), "remontée pas mesurée")
			True(not settledWith(true, 0, true), "quarantaine")
			True(settledWith(false, 2, true, BeautyRules.TierSettleSeconds), "délai de grâce écoulé")
			True(settledWith(true, 0, false, 0 / 0), "NaN : traité comme 0 s (base posée par l'état)")
			True(not settledWith(false, 0, false, 0 / 0), "NaN : jamais posée par le délai")
		end
	)

	test("QA M4 : palier ouvert par une plaque d'apparence, ou « Look seulement »", function()
		local anchors: { BeautyRules.PlaceAnchor } = {
			{ place = "Cafe", position = Vector2.new(0, 0) },
			{ place = "Base", position = Vector2.new(300, 0) },
		}
		-- Buvette à 100 (lampe, banc, grand sapin + 3 familles) sans version 2 : Charmant, il manque la v2.
		local full: { BeautyRules.DecorInput } = {
			{ kind = "Lamp", x = 5, z = 0 },
			{ kind = "Bench", x = 6, z = 0 },
			{ kind = "FirLarge", x = 7, z = 0 },
		}
		local cafeV2: BeautyRules.LookInput =
			{ key = "o1", position = Vector2.new(0, 0), points = 4, version = 2, building = true, target = "Cafe" }
		local place, tier = BeautyRules.LookOpens({
			decorations = full,
			anchors = anchors,
			before = {},
			after = { cafeV2 },
			home = "Cafe",
		})
		Equal(place, "Cafe")
		Equal(tier, 3, "buvette v2 -> Superbe")
		-- Déjà à 100 avec la v2 : la v2 d'un genre de décor n'ouvre rien -> « Look seulement ».
		local bench: BeautyRules.LookInput =
			{ key = "Bench", position = Vector2.new(6, 0), points = 4, version = 2, building = false }
		local onlyPlace, onlyTier = BeautyRules.LookOpens({
			decorations = full,
			anchors = anchors,
			before = { cafeV2 },
			after = { cafeV2, bench },
			home = "Cafe",
		})
		Equal(onlyPlace, "Cafe")
		Equal(onlyTier, 0)
		-- Points qui franchissent un seuil : banc + petit sapin = 33 + 16 = 49 (Coquet) ; +4 -> 53 (Charmant).
		local small: { BeautyRules.DecorInput } =
			{ { kind = "Bench", x = 6, z = 0 }, { kind = "FirSmall", x = 7, z = 0 } }
		local p, t = BeautyRules.LookOpens({ decorations = small, anchors = anchors, before = {}, after = { bench } })
		Equal(p, "Cafe", "sans lieu d'objet : le lieu qui gagne")
		Equal(t, 2)
		-- Lieu de l'objet sans gain mais gain ailleurs : le lieu qui gagne est donné.
		local p2, t2 = BeautyRules.LookOpens({
			decorations = small,
			anchors = anchors,
			before = {},
			after = { bench },
			home = "Base",
		})
		Equal(p2, "Cafe")
		Equal(t2, 2)
		-- Hors des lieux : (nil, 0).
		local p3, t3 = BeautyRules.LookOpens({ decorations = {}, anchors = {}, before = {}, after = { bench } })
		Nil(p3)
		Equal(t3, 0)
	end)
end
