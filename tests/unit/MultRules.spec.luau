--!strict
-- MultRules.spec : achats qui multiplient la recette (DEC-172, DEC-173, lot 1 de docs/design/BRANCHEMENT_DEC172.md) : clés d'achat déduites du profil, paliers consécutifs, facteur borné sans NaN, prix et gain affiché ; Config/EconomyMult réelle (DEC-178 : le carnet ouvre le palier 1). Propriétaire : lead-luau-developer.
-- Règles pures seulement : indépendantes de Features.MultiplicativeBuys (les services les appellent drapeau allumé).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local AfterChaletRules = require(Shared.Utilities.AfterChaletRules)
local EconomyMult = require(Shared.Config.EconomyMult)
local MultRules = require(Shared.Utilities.MultRules)
local MultTypes = require(Shared.Types.Mult)
local SummitRules = require(Shared.Utilities.SummitRules)
local TestKit = require(script.Parent.TestKit)
local V1Save = require(Shared.Utilities.V1Save)
local VillageLevelRules = require(Shared.Utilities.VillageLevelRules)
local VillageRules = require(Shared.Utilities.VillageRules)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

type Config = MultTypes.EconomyMultConfig

-- Config de test : 3 paliers ; ouvreurs CARNET, 1re section du télésiège, fondations du grand chalet.
local function config(overrides: { [number]: { [string]: any } }?): Config
	local tiers: { any } = {
		{
			Tier = 1,
			Jump = 2,
			Gain = 0.1,
			RealGain = 0.1,
			Purchases = 3,
			OpenerPrice = 100,
			Prices = { 10, 20, 30 },
			Opener = "CARNET",
			Keys = { "UP:WelcomeSign/Ads#5", "BUILD:PhotoSpot", "CREW:Bar/Speed#2" },
		},
		{
			Tier = 2,
			Jump = 1.5,
			Gain = 0.2,
			RealGain = 0.2,
			Purchases = 2,
			OpenerPrice = 1_000,
			Prices = { 400, 500 },
			Opener = "UP:Chair/Sections#1",
			Keys = { "V1:School1", "VIL:Gate" },
		},
		{
			Tier = 3,
			Jump = 3,
			Gain = 0.5,
			RealGain = 0.5,
			Purchases = 1,
			OpenerPrice = 9_000,
			Prices = { 5_000 },
			Opener = "GC:Found",
			Keys = { "LOT:1" },
		},
	}
	for index, fields in overrides or {} do
		for name, value in fields do
			tiers[index][name] = value
		end
	end
	return {
		Version = 1,
		Base = { Growth = 1, SaturationPurchases = 1 },
		MaxPrice = 1e13,
		Items = { NightAndVipUseBonus = true, IncomePerMinuteExcludesBonus = true },
		Tiers = tiers :: any,
	}
end

-- Profil minimal : télésiège (id 7, 0 section), panneau d'accueil (installation fixe), Léa seule.
local function profile(): any
	return {
		onboarding = { phase = "Wake" },
		station = { buildings = {}, lifts = { { id = 7, kind = "Chair", level = 1 } } },
		upgrades = { WelcomeSign = { Ads = 4 }, o7 = {} },
		crew = { Tickets = { hired = true, paid = 0, traits = {} } },
		v1 = 0,
		gc = 0,
		ac = 0,
		vg = 0,
		vn = 0,
		vl = 0,
	}
end

return function(test: TestKit.TestFn)
	test(
		"Config réelle (DEC-178) : le carnet ouvre le palier 1, pose et 1re section en sont des achats, sections 2 et 3 ouvrent les paliers 2 et 3",
		function()
			-- MultRules est pur : il lit la Config quel que soit le drapeau (l'interrupteur est testé par MultIncome.spec).
			local cfg = (EconomyMult :: any) :: Config
			local tier1 = cfg.Tiers[1]
			Equal(tier1.Opener, "CARNET", "ouvreur du palier 1")
			Equal(tier1.OpenerPrice, 0, "carnet gratuit (D9 adapté)")
			local gains = tier1.Gains :: any
			local pose = table.find(tier1.Keys :: { string }, "LVL:Chair#1")
			local section = table.find(tier1.Keys :: { string }, "UP:Chair/Sections#1")
			True(
				pose ~= nil and section ~= nil and pose < section,
				"pose du télésiège puis 1re section, au palier 1"
			)
			-- Profil : un télésiège posé (niveau 1, aucune section).
			local data = profile()
			Equal(MultRules.TierOf(data), 0, "Réveil : palier 0")
			Equal(MultRules.Factor(data), 1, "Réveil : palier fermé, la pose du télésiège ne compte pas")
			data.onboarding.phase = "FreeBuild"
			Equal(MultRules.TierOf(data), 1, "carnet seul : palier 1")
			local poseGain = 1 + gains["LVL:Chair#1"] :: number
			Near(MultRules.Factor(data), tier1.Jump * poseGain, 1e-9, "saut du palier 1 et pose du télésiège")
			data.upgrades.o7.Sections = 1
			Equal(MultRules.TierOf(data), 1, "1re section : achat du palier 1, pas un ouvreur")
			local sectionGain = 1 + gains["UP:Chair/Sections#1"] :: number
			local opened = tier1.Jump * poseGain * sectionGain
			Near(MultRules.Factor(data), opened, 1e-9, "gain de la 1re section")
			data.upgrades.o7.Sections = 2
			Equal(MultRules.TierOf(data), 2, "2e section : palier 2")
			Near(MultRules.Factor(data), opened * cfg.Tiers[2].Jump, 1e-9, "saut du palier 2")
			data.upgrades.o7.Sections = 3
			Equal(MultRules.TierOf(data), 3, "3e section : palier 3")
			local three = opened * cfg.Tiers[2].Jump * cfg.Tiers[3].Jump
			Near(MultRules.Factor(data), three, 1e-9, "trois sauts")
			data.upgrades.WelcomeSign.Ads = 5
			local ads = gains["UP:WelcomeSign/Ads#5"] :: number
			Near(MultRules.Factor(data), three * (1 + ads), 1e-9, "gain propre de la clé")
			-- Prix : carnet 0 (gratuit), pose et 1re section à leur rang du palier 1, sections 2 et 3 au prix d'ouvreur.
			Equal(MultRules.PriceFor("CARNET"), 0, "carnet : ouvreur gratuit")
			Equal(MultRules.PriceFor("LVL:Chair#1"), tier1.Prices[pose :: number], "pose du télésiège : son rang")
			Equal(MultRules.PriceFor("UP:Chair/Sections#1"), tier1.Prices[section :: number], "1re section : son rang")
			Equal(MultRules.PriceFor("UP:Chair/Sections#2"), cfg.Tiers[2].OpenerPrice, "2e section : ouvreur")
			Equal(MultRules.PriceFor("UP:Chair/Sections#3"), cfg.Tiers[3].OpenerPrice, "3e section : ouvreur")
		end
	)

	test("Config réelle : chaque clé a un préfixe connu, un gain >= 0, et n'apparaît qu'une fois", function()
		local cfg = (EconomyMult :: any) :: Config
		local prefixes = { UP = true, LVL = true, CREW = true, BUILD = true, V1 = true, GC = true, AC = true }
		prefixes.VIL, prefixes.VLV, prefixes.LOT = true, true, true
		local seen: { [string]: boolean } = {}
		for _, tier in cfg.Tiers do
			local keys = tier.Keys or {}
			Equal(#keys, #tier.Prices, `clés alignées sur les prix, palier {tier.Tier}`)
			for _, key in { tier.Opener :: string, table.unpack(keys) } do
				-- DEC-178 : « CARNET » (ouvreur gratuit du palier 1) est la seule clé sans préfixe.
				local prefix = string.match(key, "^(%u+%d?):")
				True(key == "CARNET" or (prefix ~= nil and prefixes[prefix :: string] == true), `préfixe de {key}`)
				True(not seen[key], `clé unique : {key}`)
				seen[key] = true
			end
			for _, key in keys do
				local value = (tier.Gains or {})[key]
				True(value ~= nil and value == value and value >= 0, `gain de {key}`)
			end
		end
	end)

	test("Config réelle : prix entiers, croissants par palier, <= MaxPrice <= 2,5e13, ouvreurs croissants", function()
		local cfg = (EconomyMult :: any) :: Config
		True(cfg.MaxPrice <= 25_000_000_000_000, "MaxPrice")
		local previousOpener = 0
		for index, tier in cfg.Tiers do
			Equal(tier.Tier, index, "paliers consécutifs")
			Equal(#tier.Prices, tier.Purchases, `nombre de prix, palier {index}`)
			if tier.Opener then -- DEC-183 : paliers 4 à 7 ouverts par la part d'achats (pas d'ouvreur, OpenerPrice 0)
				True(tier.OpenerPrice >= previousOpener, `ouvreur croissant, palier {index}`)
				previousOpener = tier.OpenerPrice
			else
				True(typeof(tier.OpenShare) == "number" and tier.OpenShare > 0, `part d'ouverture, palier {index}`)
			end
			local last = 0
			for _, price in tier.Prices do
				True(price == math.floor(price) and price >= last and price <= cfg.MaxPrice, `prix, palier {index}`)
				last = price
			end
		end
	end)

	test("profil vide : palier 0, facteur 1 ; le carnet ouvre le palier 1 (Jump)", function()
		local cfg = config()
		local data = profile()
		Equal(MultRules.TierOf(data, cfg), 0)
		Equal(MultRules.Factor(data, cfg), 1)
		data.onboarding.phase = "FreeBuild"
		Equal(MultRules.TierOf(data, cfg), 1)
		Near(MultRules.Factor(data, cfg), 2, 1e-9)
	end)

	test("un achat multiplie par 1 + Gain ; le retirer (démolition) l'annule", function()
		local cfg = config()
		local data = profile()
		data.onboarding.phase = "FreeBuild"
		data.upgrades.WelcomeSign.Ads = 5
		Near(MultRules.Factor(data, cfg), 2 * 1.1, 1e-9, "Ads 5")
		table.insert(data.station.buildings, { id = 9, kind = "PhotoSpot", level = 1 })
		Near(MultRules.Factor(data, cfg), 2 * 1.1 * 1.1, 1e-9, "coin photo")
		table.remove(data.station.buildings, 1)
		Near(MultRules.Factor(data, cfg), 2 * 1.1, 1e-9, "coin photo démoli")
		data.upgrades.WelcomeSign.Ads = 4
		Near(MultRules.Factor(data, cfg), 2, 1e-9, "pastille retirée")
		Equal(MultRules.Compute(data, cfg).owned, 0)
	end)

	test("paliers consécutifs ; un achat d'un palier fermé ne compte pas", function()
		local cfg = config()
		local data = profile()
		data.onboarding.phase = "FreeBuild"
		data.gc = SummitRules.WithBlock(0, 1) -- fondations, sans le télésiège
		data.vl = VillageRules.WithLot(0, 1)
		Equal(MultRules.TierOf(data, cfg), 1, "palier 3 sans le palier 2")
		Near(MultRules.Factor(data, cfg), 2, 1e-9, "lotissement du palier 3 non compté")
		data.upgrades.o7.Sections = 1
		Equal(MultRules.TierOf(data, cfg), 3)
		Near(MultRules.Factor(data, cfg), 2 * 1.5 * 3 * 1.5, 1e-9, "trois paliers et le lotissement")
	end)

	test("clés reconnues : UP (fixe et premier objet), LVL, CREW, BUILD, V1, GC, AC, VIL, VLV, LOT", function()
		local data = profile()
		True(MultRules.OwnsKey(data, "UP:WelcomeSign/Ads#4"), "installation fixe")
		True(not MultRules.OwnsKey(data, "UP:WelcomeSign/Ads#5"), "pastille suivante")
		table.insert(data.station.lifts, { id = 3, kind = "Chair", level = 2 })
		data.upgrades.o3 = { Sections = 2 }
		data.upgrades.o7.Sections = 3
		True(MultRules.OwnsKey(data, "UP:Chair/Sections#2"), "premier objet = plus petit identifiant (3)")
		True(not MultRules.OwnsKey(data, "UP:Chair/Sections#3"), "pas l'objet 7")
		True(MultRules.OwnsKey(data, "LVL:Chair#2") and not MultRules.OwnsKey(data, "LVL:Chair#3"), "niveau")
		True(MultRules.OwnsKey(data, "CREW:Tickets/Hire") and not MultRules.OwnsKey(data, "CREW:Bar/Hire"), "embauche")
		data.crew.Bar = { hired = true, paid = 0, traits = { Speed = 2 } }
		True(
			MultRules.OwnsKey(data, "CREW:Bar/Speed#2") and not MultRules.OwnsKey(data, "CREW:Bar/Speed#3"),
			"qualité"
		)
		True(not MultRules.OwnsKey(data, "BUILD:PhotoSpot"), "bâtiment absent")
		data.v1 = V1Save.WithPlate(0, "School1")
		True(MultRules.OwnsKey(data, "V1:School1") and not MultRules.OwnsKey(data, "V1:School2"), "V1")
		data.gc = SummitRules.WithBlock(0, 1)
		True(MultRules.OwnsKey(data, "GC:Found") and not MultRules.OwnsKey(data, "GC:Frame"), "grand chalet")
		data.ac = AfterChaletRules.WithPiece(0, 1, 2)
		True(MultRules.OwnsKey(data, "AC:Refuge#2") and not MultRules.OwnsKey(data, "AC:Refuge#1"), "après-chalet")
		True(not MultRules.OwnsKey(data, "AC:Lake#2") and not MultRules.OwnsKey(data, "AC:Refuge#99"), "autre chalet")
		local gate = VillageRules.IndexOf("Gate")
		data.vg = VillageRules.WithPlate(0, gate :: number)
		True(MultRules.OwnsKey(data, "VIL:Gate") and not MultRules.OwnsKey(data, "VIL:Shop1"), "village")
		local cafe = VillageLevelRules.IndexOf("CafeL2")
		data.vn = VillageLevelRules.With(0, cafe :: number)
		True(MultRules.OwnsKey(data, "VLV:CafeL2") and not MultRules.OwnsKey(data, "VLV:Shop1L2"), "niveau du village")
		data.vl = VillageRules.WithLot(0, 2)
		True(MultRules.OwnsKey(data, "LOT:2") and not MultRules.OwnsKey(data, "LOT:1"), "lotissement")
		data.onboarding.phase = "FreeBuild"
		True(MultRules.OwnsKey(data, "CARNET"), "carnet")
		for _, bad in { "", "LOOK:Cafe#2", "UP:Chair/Sections", "up:Chair/Sections#1", "CARNET2", "X:Y" } do
			True(not MultRules.OwnsKey(data, bad), `clé inconnue : {bad}`)
		end
	end)

	test("entrées abîmées : facteur 1, jamais d'erreur", function()
		local cfg = config()
		Equal(MultRules.Factor(nil, cfg), 1, "profil absent")
		local broken: { any } = { 5, "x", {}, { onboarding = "FreeBuild", upgrades = 3, station = false } }
		for _, data in broken do
			Equal(MultRules.Factor(data, cfg), 1)
		end
		local data = profile()
		data.onboarding.phase = "FreeBuild"
		data.upgrades.WelcomeSign.Ads = 0 / 0
		data.v1, data.gc, data.ac, data.vg, data.vn, data.vl = 0 / 0, math.huge, -1, "x", {}, 2 ^ 60
		data.crew = { Bar = { hired = true, traits = { Speed = 0 / 0 } } }
		Near(MultRules.Factor(data, cfg), 2, 1e-9)
	end)

	test("facteur borné à [1, 1e12] ; Jump ou Gain invalides ignorés", function()
		local data = profile()
		data.onboarding.phase = "FreeBuild"
		data.upgrades.WelcomeSign.Ads = 5
		Equal(MultRules.Factor(data, config({ [1] = { Jump = 1e300, Gain = 1e300 } })), MultRules.MaxFactor)
		Near(MultRules.Factor(data, config({ [1] = { Jump = 0 / 0, Gain = -0.5 } })), 1, 1e-9, "NaN et négatif")
		Near(
			MultRules.Factor(data, config({ [1] = { Jump = 0.5, Gain = math.huge } })),
			1,
			1e-9,
			"Jump < 1, Gain infini"
		)
	end)

	test("Gains par clé (lot 0 bis) : gain propre, repli sur Gain, valeur invalide ignorée", function()
		local data = profile()
		data.onboarding.phase = "FreeBuild"
		data.upgrades.WelcomeSign.Ads = 5
		local gains: { [string]: number } = { ["UP:WelcomeSign/Ads#5"] = 0.5 }
		local cfg = config({ [1] = { Gains = gains } })
		Near(MultRules.Factor(data, cfg), 2 * 1.5, 1e-9, "gain propre")
		local slot = MultRules.Slot("UP:WelcomeSign/Ads#5", cfg)
		True(slot ~= nil and slot.bonus == 0.5 and slot.multiplier == 1.5, "slot : bonus exact")
		Equal(MultRules.Gain(1_000, "UP:WelcomeSign/Ads#5", cfg), 500, "gain affiché")
		table.insert(data.station.buildings, { id = 9, kind = "PhotoSpot", level = 1 })
		Near(MultRules.Factor(data, cfg), 2 * 1.5 * 1.1, 1e-9, "clé absente de Gains : Gain du palier")
		for _, bad in { 0 / 0, -0.5, math.huge } do
			local broken = config({ [1] = { Gains = { ["UP:WelcomeSign/Ads#5"] = bad } } })
			Near(MultRules.Factor(data, broken), 2 * 1.1, 1e-9, `gain invalide {bad}`)
		end
	end)

	test("PriceFor et Slot : ouvreur, achat, clé inconnue", function()
		local cfg = config()
		Equal(MultRules.PriceFor("CARNET", cfg), 100, "ouvreur")
		Equal(MultRules.PriceFor("VIL:Gate", cfg), 500, "achat")
		Equal(MultRules.PriceFor("VIL:Shop1", cfg), nil, "inconnue")
		local slot = MultRules.Slot("UP:Chair/Sections#1", cfg)
		True(slot ~= nil and slot.tier == 2 and slot.index == 0 and slot.multiplier == 1.5, "slot ouvreur")
		local buy = MultRules.Slot("CREW:Bar/Speed#2", cfg)
		True(buy ~= nil and buy.tier == 1 and buy.index == 3 and math.abs(buy.multiplier - 1.1) < 1e-12, "slot achat")
		Equal(MultRules.PriceFor("LOT:1", config({ [3] = { Prices = { -5 } } })), nil, "prix négatif refusé")
	end)

	test("Gain : € par seconde ajoutés, arrondi vers le bas, 0 si invalide", function()
		local cfg = config()
		Equal(MultRules.Gain(1_000, "VIL:Gate", cfg), 200, "+20 %")
		Equal(MultRules.Gain(999, "LOT:1", cfg), 499, "arrondi bas")
		Equal(MultRules.Gain(1_000, "CARNET", cfg), 1_000, "ouvreur : Jump − 1")
		for _, revenue in { 0, -5, 0 / 0, math.huge } do
			Equal(MultRules.Gain(revenue, "VIL:Gate", cfg), 0, `recette {revenue}`)
		end
		Equal(MultRules.Gain(1_000, "VIL:Inconnue", cfg), 0, "clé inconnue")
		True(MultRules.Gain(1e15, "CARNET", config({ [1] = { Jump = 1e9 } })) <= 1e14, "borné à MaxCents")
	end)
end
