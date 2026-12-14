--!strict
-- V1BarCabin.spec : tests du lot V1-3 (DEC-066, CONTENU_V1 §3.3, §3.4, §3.9) : bar d'altitude en 2 étapes (1 200 / 1 800 €, 4 000e client et télésiège posé, prime « Ouvre le bar d'altitude » 1 400 € une seule fois), achats du bar à l'arrivée en haut du télésiège (25 % des skieurs, 4,50 € × Fête, jamais sans bar), cabane dans les arbres en 2 étapes (2 000 / 3 000 €, école ouverte, plaque grise dès l'école commencée, aucune prime), 3 sites chacun (bits 16-17 et 18-19) et apparition à la cabane (bit 20, refusée tant que la cabane n'est pas finie). Propriétaire : lead-luau-developer.
-- Règles PURES (Utilities/V1Rules, VisitorRules) : aucun service. Le service (Services/V1Service : plaques, chantier, repère
-- `Spawn`) et SummitService (Remote SpawnChoose) se vérifient en Play (MET_Debug V1, V1Steps AltBar/Treehouse, V1Buy,
-- SpawnChoose Chalet).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomyAlpha = require(Shared.Config.EconomyAlpha)
local EconomyConfig = require(Shared.Config.Economy)
local MultPrices = require(Shared.Utilities.MultPrices)
local V1Look = require(Shared.Config.V1Look)
local V1Rules = require(Shared.Utilities.V1Rules)
local V1Save = require(Shared.Utilities.V1Save)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local VisitorTypes = require(Shared.Types.Visitor)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local LOOKS = {
	AltBar = { sites = 3, previewShare = 0.5 },
	Treehouse = { sites = 3, previewShare = 0 },
}
local RICH = 1_000_000_000

local function ctx(skiers: number, chairlift: boolean, cents: number?): any
	return { skiersWelcomed = skiers, chairlift = chairlift, cents = cents or RICH }
end

local function withPlates(v1: number, plates: { string }): number
	for _, plate in plates do
		v1 = V1Rules.WithPlate(v1, plate :: any)
	end
	return v1
end

local SCHOOL = { "School1", "School2", "School3" }
local BAR = { "AltBar1", "AltBar2" }
local CABIN = { "Treehouse1", "Treehouse2" }

local function barEnv(bar: any, multiplier: number?): VisitorTypes.StationEnv
	local env = VisitorRules.EmptyEnv()
	env.open = true
	env.liftLevel = 0
	env.rentalLevel = 1
	env.counter = {
		arrivalsPerMinute = 60,
		staffPerMinute = 60,
		patienceSeconds = 0,
		spendMultiplier = multiplier or 1,
		rentalPrice = 300,
	} :: any
	env.chair = { lengthMeters = 200, slopeLengthMeters = 300, snow = env.snow }
	env.altBar = bar
	return env
end

local BAR_ENV = { chairShare = 0.25, priceCents = 450 }

return function(test: TestKit.TestFn)
	-- ===== Config =====

	test(
		"Config : bar 1 200 / 1 800 € (4 000 clients, télésiège), cabane 2 000 / 3 000 € (école ouverte), 3 sites chacun",
		function()
			local bar = EconomyAlpha.V1.AltBar
			Equal(#bar.Steps, 2)
			Equal(bar.Steps[1].Price, 120_000)
			Equal(bar.Steps[2].Price, 180_000)
			Equal(bar.UnlockSkiers, 4_000)
			Equal(bar.Needs, "Chairlift")
			Equal(bar.OpenBonusCents, 140_000)
			Equal(bar.PriceCents, 450)
			Equal(bar.ChairSkierShare, 0.25)
			local cabin = EconomyAlpha.V1.Treehouse
			Equal(#cabin.Steps, 2)
			Equal(cabin.Steps[1].Price, 200_000)
			Equal(cabin.Steps[2].Price, 300_000)
			Equal(cabin.Needs, "SchoolOpen")
			Equal(cabin.OpenBonusCents, 0, "aucune prime : la cabane serait moins chère qu'affiché")
			Equal(#V1Look.Buildings.AltBar.steps, 2)
			Equal(#V1Look.Buildings.AltBar.sites, 3)
			Equal(#V1Look.Buildings.Treehouse.steps, 2)
			Equal(#V1Look.Buildings.Treehouse.sites, 3)
			Equal(V1Look.Buildings.AltBar.scaffoldUntil, 1, "tas du chantier retirés à l'étape 2")
			Equal(V1Look.Buildings.Treehouse.worksiteHiddenFrom, 2, "chantier de la cabane caché à l'étape 2")
			local spots = ValleyTemplate.Emplacements :: any
			for _, id in { "AltBar_A", "AltBar_B", "AltBar_C", "Treehouse_A", "Treehouse_B", "Treehouse_C" } do
				True(spots[id] ~= nil, `emplacement {id}`)
			end
			for k, id in { "AltBar_A", "AltBar_B", "AltBar_C" } do
				Equal(V1Look.Buildings.AltBar.sites[k], id)
			end
			for k, id in { "Treehouse_A", "Treehouse_B", "Treehouse_C" } do
				Equal(V1Look.Buildings.Treehouse.sites[k], id)
			end
		end
	)

	-- ===== Sites (bits) =====

	test("V1Rules : sites du bar (bits 16-17) et de la cabane (bits 18-19) ; les deux sont indépendants", function()
		local one = V1Rules.WithPlate(0, "AltBar1")
		local barC = V1Rules.WithSite(one, "AltBar", 3)
		Equal(barC - one, 2 * 2 ^ 16, "site C = 2 dans les bits 16-17")
		Equal(V1Rules.SiteOf(barC, "AltBar"), 3)
		Equal(V1Rules.SiteOf(barC, "Treehouse"), 1)
		local cabinB = V1Rules.WithSite(V1Rules.WithPlate(0, "Treehouse1"), "Treehouse", 2)
		Equal(cabinB - V1Rules.WithPlate(0, "Treehouse1"), 2 ^ 18, "site B = 1 dans les bits 18-19")
		Equal(V1Rules.SiteOf(cabinB, "Treehouse"), 2)
		Equal(V1Rules.WithSite(one, "AltBar", 4), one, "site hors format : inchangé")
		Equal(V1Save.Decode(barC).barSite, 2)
		Equal(V1Rules.WithoutPlate(barC, "AltBar1"), 2 * 2 ^ 16, "retour arrière : seul le bit de la plaque")
	end)

	-- ===== Plaques visibles et achat : bar =====

	test(
		"V1Rules.Visible : bar grise dès 2 000 clients avec télésiège, ouverte à 4 000, 3 sites puis le site retenu",
		function()
			-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
			MultPrices.WithEnabled(false, function()
				Equal(
					#V1Rules.Visible(0, ctx(5_000, false), LOOKS),
					0,
					"sans télésiège : rien (bâtiment encore lointain)"
				)
				Equal(#V1Rules.Visible(0, ctx(1_999, true), LOOKS), 0, "avant la moitié du déblocage")
				local grey = V1Rules.Visible(0, ctx(2_000, true), LOOKS)
				Equal(#grey, 3, "une plaque par site")
				Equal(grey[1].state, "Locked")
				Equal(grey[1].condition, "Clients4000")
				Equal(grey[1].padId, "V1_AltBar1_A")
				Equal(grey[3].padId, "V1_AltBar1_C")
				local open = V1Rules.Visible(0, ctx(4_000, true), LOOKS)
				Equal(open[1].state, "Open")
				Equal(open[1].price, 120_000)
				local v1 = V1Rules.WithSite(V1Rules.WithPlate(0, "AltBar1"), "AltBar", 3)
				local next2 = V1Rules.Visible(v1, ctx(4_000, true), LOOKS)
				Equal(#next2, 1)
				Equal(next2[1].padId, "V1_AltBar2_C")
				Equal(next2[1].price, 180_000)
				Equal(#V1Rules.Visible(withPlates(0, BAR), ctx(4_000, true), LOOKS), 0, "bar ouvert : plus de plaque")
			end)
		end
	)

	test(
		"V1Rules.CheckBuy : bar refusé sans télésiège ou avant 4 000 clients, achat au prix de la Config",
		function()
			-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
			MultPrices.WithEnabled(false, function()
				local function refusal(v1: number, padId: any, c: any): string?
					local _, why = V1Rules.CheckBuy(v1, padId, c, LOOKS)
					return why
				end
				Equal(refusal(0, "V1_AltBar1_D", ctx(4_000, true)), "Invalid")
				Equal(refusal(0, "V1_AltBar1_A", ctx(4_000, false)), "Locked", "télésiège absent")
				Equal(refusal(0, "V1_AltBar1_A", ctx(3_999, true)), "Locked", "clients insuffisants")
				Equal(refusal(0, "V1_AltBar2_A", ctx(4_000, true)), "Locked", "étape précédente manquante")
				Equal(refusal(0, "V1_AltBar1_B", ctx(4_000, true, 119_999)), "Funds")
				local v1 = V1Rules.WithSite(V1Rules.WithPlate(0, "AltBar1"), "AltBar", 2)
				Equal(refusal(v1, "V1_AltBar2_A", ctx(4_000, true)), "Invalid", "autre site que celui du départ")
				Equal(refusal(v1, "V1_AltBar1_B", ctx(4_000, true)), "Owned")
				local ok, why, price, plate, site =
					V1Rules.CheckBuy(v1, "V1_AltBar2_B", ctx(4_000, true, 180_000), LOOKS)
				True(ok)
				Nil(why)
				Equal(price, 180_000)
				Equal(plate, "AltBar2")
				Equal(site, 2)
			end)
		end
	)

	-- ===== Plaques visibles et achat : cabane =====

	test(
		"V1Rules : cabane grise « NeedsSchoolOpen » dès l'école commencée, ouverte une fois l'école finie",
		function()
			-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
			MultPrices.WithEnabled(false, function()
				Equal(#V1Rules.Visible(0, ctx(10_000, false), LOOKS), 0, "école pas commencée : rien")
				local started = V1Rules.Visible(V1Rules.WithPlate(0, "School1"), ctx(10_000, false), LOOKS)
				Equal(#started, 3)
				Equal(started[1].state, "Locked")
				Equal(started[1].condition, "NeedsSchoolOpen", "« Ouvre ton école de ski »")
				Equal(started[1].padId, "V1_Treehouse1_A")
				Equal(started[3].padId, "V1_Treehouse1_C")
				local school = withPlates(0, SCHOOL)
				local open = V1Rules.Visible(school, ctx(10_000, false), LOOKS)
				Equal(open[1].state, "Open")
				Equal(open[1].price, 200_000)
				local function refusal(v1: number, padId: any, c: any): string?
					local _, why = V1Rules.CheckBuy(v1, padId, c, LOOKS)
					return why
				end
				Equal(
					refusal(V1Rules.WithPlate(0, "School1"), "V1_Treehouse1_A", ctx(10_000, false)),
					"Locked",
					"requête forgée"
				)
				Equal(refusal(school, "V1_Treehouse1_A", ctx(0, false, 199_999)), "Funds")
				Equal(
					refusal(school, "V1_Treehouse1_C", ctx(0, false, 200_000)),
					nil,
					"aucun nombre de clients demandé"
				)
				local cabin = V1Rules.WithSite(withPlates(school, { "Treehouse1" }), "Treehouse", 3)
				local next2 = V1Rules.Visible(cabin, ctx(10_000, false), LOOKS)
				Equal(#next2, 1)
				Equal(next2[1].padId, "V1_Treehouse2_C")
				Equal(next2[1].price, 300_000)
			end)
		end
	)

	-- ===== Effets : bar =====

	test("V1Rules.AltBarEnv : rien avant l'étape 2, ensuite 25 % à 4,50 €", function()
		Nil(V1Rules.AltBarEnv(0))
		Nil(V1Rules.AltBarEnv(V1Rules.WithPlate(0, "AltBar1")), "terrasse seule : aucun achat")
		local env = V1Rules.AltBarEnv(withPlates(0, BAR)) :: any
		True(env ~= nil)
		Equal(env.chairShare, 0.25)
		Equal(env.priceCents, 450)
	end)

	test(
		"VisitorRules.AltBarSale : exactement 25 achats sur 100 skieurs, 4,50 € (9,00 € en Fête), rien sans bar",
		function()
			local state = VisitorRules.NewState(50, 0)
			local report = VisitorRules.NewReport()
			local env = barEnv(BAR_ENV)
			local total = 0
			for _ = 1, 100 do
				total += VisitorRules.AltBarSale(state, env, report)
			end
			Equal(report.barSales, 25)
			Equal(report.barCents, 25 * 450)
			Equal(total, 25 * 450)
			local feteState = VisitorRules.NewState(50, 0)
			local fete = VisitorRules.NewReport()
			local feteTotal = 0
			for _ = 1, 100 do
				feteTotal += VisitorRules.AltBarSale(feteState, barEnv(BAR_ENV, 2), fete)
			end
			Equal(fete.barSales, 25)
			Equal(feteTotal, 25 * 900, "Fête ×2")
			local none = VisitorRules.NewReport()
			for _ = 1, 100 do
				Equal(VisitorRules.AltBarSale(state, barEnv(nil), none), 0)
			end
			Equal(none.barSales, 0, "avant l'étape 2 : aucun achat")
			Equal(VisitorRules.AltBarSale(state, barEnv({ chairShare = 0 / 0, priceCents = 450 }), none), 0)
			Equal(none.barSales, 0)
		end
	)

	test(
		"VisitorRules.Step : seuls les skieurs du télésiège passent au bar (recette comprise dans earned)",
		function()
			local function run(bar: any): VisitorTypes.StepReport
				local state = VisitorRules.NewState(50, 0)
				local report = VisitorRules.NewReport()
				local env = barEnv(bar)
				for _ = 1, 900 do
					VisitorRules.Step(state, env, report)
				end
				return report
			end
			local with = run(BAR_ENV)
			local without = run(nil)
			Equal(without.barSales, 0)
			Equal(without.barCents, 0)
			True(
				with.chairDescents == 0 or with.barSales > 0,
				"des achats dès que des skieurs montent au télésiège"
			)
			Equal(with.barCents, with.barSales * 450)
			True(with.barCents <= with.earned, "compris dans earned")
			True(with.barSales <= with.chairDescents + 20, "jamais plus d'achats que de skieurs montés")
		end
	)

	-- ===== Cabane : apparition =====

	test("V1Rules : apparition à la cabane (bit 20) seulement une fois la cabane finie", function()
		local half = V1Rules.WithPlate(withPlates(0, SCHOOL), "Treehouse1")
		Equal(V1Rules.WithSpawnTreehouse(half, true), half, "cabane pas finie : refusé, valeur inchangée")
		Equal(V1Rules.SpawnTreehouse(half), false)
		local done = withPlates(0, CABIN)
		local chosen = V1Rules.WithSpawnTreehouse(done, true)
		Equal(chosen - done, 2 ^ 20, "bit 20")
		True(V1Rules.SpawnTreehouse(chosen))
		True(V1Save.Decode(chosen).spawnTreehouse)
		Equal(V1Rules.WithSpawnTreehouse(chosen, true), chosen, "idempotent")
		Equal(V1Rules.WithSpawnTreehouse(chosen, false), done, "retour au front de neige")
		Equal(V1Rules.SpawnTreehouse(V1Rules.WithoutPlate(chosen, "Treehouse2")), false, "jamais sans la cabane finie")
		local _, issues = V1Save.Sanitize(2 ^ 20)
		True(table.find(issues :: { any }, "spawn") ~= nil, "bit 20 sans cabane : assaini au chargement")
	end)

	-- ===== Primes et anciens chemins =====

	test(
		"Objectifs : prime unique du bar (1 400 €), aucune prime de cabane, anciens objectifs non branchés",
		function()
			local byId: { [string]: any } = {}
			for _, objective in EconomyConfig.Objectives do
				byId[objective.id] = objective
			end
			Equal(byId.OpenAltBar.reward, 140_000)
			Equal(byId.OpenAltBar.condition, "AltBarOpen")
			Nil(byId.OpenAltBar.threshold)
			Nil(byId.BuildAltitudeBar, "ancien objectif de l'alpha (200 €) non branché")
			Nil(byId.BuyTreehouse, "la cabane n'a pas de prime (D9)")
			Nil(byId.OpenTreehouse)
		end
	)
end
