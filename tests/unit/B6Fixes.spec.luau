--!strict
-- B6Fixes.spec : tests des correctifs B6 du 2026-12-07 : ventes des petits endroits (VisitorRules.SmallSpotSales), ligne commune unique (UpgradeRules.SharedFixture), plafond calculé du prix payé (EconomyRules.PaidCeiling, DEC-054, S6-01/S6-02), retraits au chargement gardés si le crédit est refusé (StationLedger.RefundRemoved, S6-04), chapitre 2 ouvert au carnet (StoryRules.ChapterOf, DEC-053) et répliques de Marcel (MarcelRules). Propriétaire : lead-luau-developer.
-- Références : docs/design/CONSTRUCTION_ENCADREE.md §5.5, docs/reports/security-b6-2026-12-07.md, DEC-053, DEC-054,
-- docs/narrative/CINEMATIQUE_OUVERTURE_V2.md v2.2 §5 et §8.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Buildings = require(ReplicatedStorage.Shared.Config.Buildings)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local EconomyProgression = require(ReplicatedStorage.Shared.Config.EconomyProgression)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local MarcelRules = require(ReplicatedStorage.Shared.Utilities.MarcelRules)
local StationLedger = require(ReplicatedStorage.Shared.Utilities.StationLedger)
local StoryRules = require(ReplicatedStorage.Shared.Utilities.StoryRules)
local TestKit = require(script.Parent.TestKit)
local UpgradeRules = require(ReplicatedStorage.Shared.Utilities.UpgradeRules)
local VisitorRules = require(ReplicatedStorage.Shared.Utilities.VisitorRules)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local SMALL_KINDS = { "PhotoSpot", "SkiLockers", "KidsSledRun", "MulledWineStand" }

-- Environnement minimal : SmallSpotSales ne lit que env.counter (spendMultiplier, smallSpots).
local function smallEnv(spots: { { kind: string, sharePoints: number, priceCents: number } }?, multiplier: number?): any
	return { counter = { spendMultiplier = multiplier or 1, smallSpots = spots } }
end

local function serve(state: any, env: any, report: any, clients: number): number
	local total = 0
	for _ = 1, clients do
		total += VisitorRules.SmallSpotSales(state, env, report)
	end
	return total
end

local function marcelInput(now: number, overrides: { [string]: any }?): MarcelRules.Input
	local input: { [string]: any } = {
		now = now,
		blocked = false,
		awakening = true,
		openingDone = true,
		padsBought = 0,
		affordable = true,
		leaHired = false,
		leaPadVisible = false,
		queue = 0,
		frontWait = 0,
		staffed = false,
	}
	for key, value in overrides or {} do
		input[key] = value
	end
	return input :: any
end

-- Somme des boutons au sol qui ajoutent leur prix au `paid` d'un objet de ce genre (pose, pastille, niveau).
local function padSum(kind: string): number
	local total = 0
	for _, pad in EconomyProgression.Pads do
		local target = pad.target
		local padKind = if target then EconomyRules.PadKindAlias[target] or target else nil
		if padKind == kind and (pad.effect == "Build" or pad.effect == "Step" or pad.effect == "LevelUp") then
			total += pad.price
		end
	end
	return total
end

-- Prix le plus haut d'un bouton au sol qui POSE ce genre (Build / Decor), 0 sinon.
local function padBuild(kind: string): number
	local best = 0
	for _, pad in EconomyProgression.Pads do
		local target = pad.target
		local padKind = if target then EconomyRules.PadKindAlias[target] or target else nil
		if padKind == kind and (pad.effect == "Build" or pad.effect == "Decor") then
			best = math.max(best, pad.price)
		end
	end
	return best
end

-- Somme des pastilles du panneau ouvertes au niveau `level` (minLevel).
local function panelSteps(kind: string, level: number): number
	local total = 0
	local target = (EconomyProgression.Upgrades :: any)[kind]
	if target then
		for _, line in target.lines do
			if (line.minLevel or 1) <= level then
				for _, price in line.steps do
					total += price
				end
			end
		end
	end
	return total
end

return function(test: TestKit.TestFn)
	-- ===== Petits endroits (CONSTRUCTION_ENCADREE §5.5) =====

	test("petits endroits : 100 clients à 20 % -> 20 achats, 40,00 € au point photo (déterministe)", function()
		local state = VisitorRules.NewState(50, 0)
		local report = VisitorRules.NewReport()
		local env = smallEnv({ { kind = "PhotoSpot", sharePoints = 20, priceCents = 200 } })
		local cents = serve(state, env, report, 100)
		Equal(report.smallSales.PhotoSpot, 20)
		Equal(cents, 4_000)
		Equal(report.smallCents, 4_000)
	end)

	test("petits endroits : part changée en cours de route, l'accumulateur continue", function()
		local state = VisitorRules.NewState(50, 0)
		local report = VisitorRules.NewReport()
		serve(state, smallEnv({ { kind = "PhotoSpot", sharePoints = 20, priceCents = 200 } }), report, 50)
		Equal(report.smallSales.PhotoSpot, 10)
		-- 51e client à 23 % : 0 + 0,23 < 1 -> pas d'achat ; il faut 5 clients de plus (5 x 0,23 = 1,15).
		serve(state, smallEnv({ { kind = "PhotoSpot", sharePoints = 23, priceCents = 200 } }), report, 1)
		Equal(report.smallSales.PhotoSpot, 10)
		serve(state, smallEnv({ { kind = "PhotoSpot", sharePoints = 23, priceCents = 200 } }), report, 4)
		Equal(report.smallSales.PhotoSpot, 11)
	end)

	test("petits endroits : Fête x2, doublon compté une fois, aucun endroit -> rien", function()
		local state = VisitorRules.NewState(50, 0)
		local report = VisitorRules.NewReport()
		local party = smallEnv({ { kind = "SkiLockers", sharePoints = 50, priceCents = 50 } }, 2)
		Equal(serve(state, party, report, 2), 100, "1 achat à 0,50 € x 2")
		Equal(VisitorRules.SmallSaleCents(party, "SkiLockers"), 100)
		Equal(VisitorRules.SmallSaleCents(party, "PhotoSpot"), 0, "non construit")
		local twice = VisitorRules.NewState(50, 0)
		local twiceReport = VisitorRules.NewReport()
		local duplicated = smallEnv({
			{ kind = "PhotoSpot", sharePoints = 100, priceCents = 200 },
			{ kind = "PhotoSpot", sharePoints = 100, priceCents = 200 },
		})
		Equal(serve(twice, duplicated, twiceReport, 1), 200, "un seul achat par client et par genre")
		local none = VisitorRules.NewState(50, 0)
		local noneReport = VisitorRules.NewReport()
		Equal(serve(none, smallEnv(nil), noneReport, 10), 0)
		Equal(serve(none, smallEnv({}), noneReport, 10), 0)
		Nil(next(noneReport.smallSales), "aucune vente")
		Equal(noneReport.smallCents, 0)
	end)

	test("petits endroits : prix de construction = fiche EconomyProgression.SmallSpots (source unique)", function()
		for _, kind in SMALL_KINDS do
			local spot = (EconomyProgression.SmallSpots :: any)[kind]
			True(spot ~= nil, `{kind} : fiche`)
			Equal(Buildings.Specs[kind].cost, spot.Cost, `{kind} : prix`)
		end
	end)

	test("ligne commune : une seule installation fixe pour toute la station (jamais dans `paid`)", function()
		for _, kind in SMALL_KINDS do
			Equal(UpgradeRules.SharedFixture(kind), "SmallSpots", kind)
		end
		Nil(UpgradeRules.SharedFixture("Rental"))
		Nil(UpgradeRules.SharedFixture("TBar"))
		True(not UpgradeRules.SmallSpotsOpen({}), "aucun petit endroit")
		True(not UpgradeRules.SmallSpotsOpen({ "Rental", "Cafe" }))
		True(UpgradeRules.SmallSpotsOpen({ "Rental", "SkiLockers" }))
		local ids = UpgradeRules.FixtureIds
		Equal(ids.SmallSpots, Limits.MaxId - 2)
		True(ids.SmallSpots ~= ids.Counter and ids.SmallSpots ~= ids.WelcomeSign, "identifiants réservés distincts")
		-- Les 4 anciennes lignes « Opens » sont retirées : seule la ligne commune reste.
		local lines = (EconomyProgression.Upgrades :: any).SmallSpots.lines
		for _, line in lines do
			True(line.effect ~= "Opens", `ligne {line.id} : pas d'ancienne ligne Opens`)
		end
	end)

	-- ===== S6-01 / S6-02 / DEC-054 : plafond calculé du prix payé =====

	test("S6-01 : téléski, tous les boutons achetés (30 590 c) : aucun bornage pour un joueur sain", function()
		True(padSum("TBar") >= 30_590, `boutons du téléski : {padSum("TBar")}`)
		True((EconomyRules.PaidCeiling("TBar", 1) :: number) >= padSum("TBar"), "pose + pastilles >= boutons")
		local paid = padSum("TBar")
		local fixed, corrected = EconomyRules.ClampPaid("TBar", 1, paid)
		True(not corrected, "pas d'anomalie paidClamped")
		Equal(fixed, paid)
		Equal(EconomyRules.RefundFor("TBar", 1, paid, false), paid, "remboursé 100 %")
	end)

	test("DEC-054 : chaque achat compté une fois (le bouton remplace le prix catalogue), par niveau", function()
		local tbarOpen = 0
		for _, pad in EconomyProgression.Pads do
			if pad.id == "OpenTBar" then
				tbarOpen = pad.price
			end
		end
		local tbar1 = math.max(Economy.Lift.Cost, tbarOpen) + panelSteps("TBar", 1)
		Equal(EconomyRules.PaidCeiling("TBar", 1), tbar1, "téléski niv. 1 : pose + lignes")
		local tbarLevel2 = (EconomyProgression.Upgrades :: any).TBar.levels[1].price
		Equal(
			EconomyRules.PaidCeiling("TBar", 2),
			tbar1 + math.max(Economy.Lift.Level2Cost, tbarLevel2),
			"téléski niv. 2 : + prix du niveau (le plus haut des deux chemins)"
		)
		local rental1 = math.max(Economy.Rental.Cost, padBuild("Rental")) + panelSteps("Rental", 1)
		Equal(EconomyRules.PaidCeiling("Rental", 1), rental1, "location niv. 1 : Gear (minLevel 2) exclue")
		local rentalLevel2 = (EconomyProgression.Upgrades :: any).Rental.levels[1].price
		Equal(
			EconomyRules.PaidCeiling("Rental", 2),
			math.max(Economy.Rental.Cost, padBuild("Rental"))
				+ math.max(Economy.Rental.Level2Cost, rentalLevel2)
				+ panelSteps("Rental", 2),
			"location niv. 2"
		)
		-- Banc : bouton « Decor » à 5 € = le prix du banc, pas 5 € de plus (Economy.spec E3-04).
		Equal(EconomyRules.PaidCeiling("Bench", 1), math.max(Economy.Decor.Bench, padBuild("Bench")))
		Equal(EconomyRules.RefundFor("Bench", 1, 10_000_000, false), Economy.Decor.Bench)
		Equal(EconomyRules.PaidCeiling("TBar", 99), EconomyRules.PaidCeiling("TBar", 2), "au-delà : dernier niveau")
		Equal(EconomyRules.PaidCeiling("TBar"), EconomyRules.PaidCeiling("TBar", 2), "sans niveau : le plus haut")
	end)

	test("S6-01 : location, tous les boutons (pose + pastilles) : aucun bornage", function()
		local paid = padSum("Rental")
		True(paid > 0)
		local _, corrected = EconomyRules.ClampPaid("Rental", 2, paid)
		True(not corrected, `location : {paid} c`)
		True((EconomyRules.MaxPaid("Rental", 1) :: number) >= Economy.RefundCeilings.Rental, "plancher E4-03 gardé")
	end)

	test("S6-01 : une sauvegarde corrompue reste bornée", function()
		local bound = EconomyRules.MaxPaid("TBar", 1) :: number
		local fixed, corrected = EconomyRules.ClampPaid("TBar", 1, bound + 1)
		True(corrected)
		Equal(fixed, bound)
		Nil(EconomyRules.PaidCeiling("Hotel"), "genre inconnu")
		Nil(EconomyRules.PaidCeiling(nil))
	end)

	test("S6-02 : plafonds des petits endroits et du télésiège branchés", function()
		local ceilings = Economy.RefundCeilings :: any
		for _, kind in SMALL_KINDS do
			local cost = (EconomyProgression.SmallSpots :: any)[kind].Cost
			Equal(EconomyRules.PaidCeiling(kind), cost, `{kind} : un niveau, aucun bouton ni pastille propre`)
			Equal(EconomyRules.MaxPaid(kind, 1), math.max(ceilings[kind] or 0, cost), kind)
			True(ceilings[kind] ~= nil, `{kind} : plafond historique`)
		end
		True(ceilings.Chair ~= nil, "télésiège : plafond historique")
		True((EconomyRules.MaxPaid("Chair", 1) :: number) >= ceilings.Chair)
	end)

	-- ===== S6-04 : retrait au chargement, objet gardé si le crédit est refusé =====

	test("S6-04 : RefundRemoved remet dans la liste les objets dont le remboursement est refusé", function()
		local a, b, c = { id = 1 }, { id = 2 }, { id = 3 }
		local list = { a }
		local credited: { number } = {}
		local keptBack = StationLedger.RefundRemoved(list, { b, c }, function(record): boolean
			if record.id == 3 then
				return false
			end
			table.insert(credited, record.id)
			return true
		end)
		Equal(#keptBack, 1)
		Equal(keptBack[1], c)
		Equal(#list, 2)
		True(table.find(list, c) ~= nil, "objet refusé gardé")
		Nil(table.find(list, b), "objet remboursé retiré")
		Equal(#credited, 1)
		local again = StationLedger.RefundRemoved(list, { c }, function(_record): boolean
			return false
		end)
		Equal(#again, 1)
		Equal(#list, 2, "jamais deux fois dans la liste")
	end)

	-- ===== DEC-053 : chapitre 2 ouvert à la fin du carnet =====

	test("DEC-053 : chapitre en cours = 1, puis 2 dès le bouton du carnet", function()
		Equal(StoryRules.ChapterOf(nil), 1)
		Equal(StoryRules.ChapterOf({}), 1)
		Equal(StoryRules.ChapterOf({ OpenTBar = 100 }), 1)
		Equal(StoryRules.ChapterOf({ Notebook = 200 }), 2)
	end)

	-- ===== Répliques de Marcel (CINEMATIQUE_OUVERTURE_V2 §5) =====

	test("Marcel : M1 puis indices M2, M3, M4 toutes les 20 s, silence jusqu'au prochain achat", function()
		local memory = MarcelRules.NewMemory(0, 0)
		Equal(MarcelRules.Next(marcelInput(0), memory), "M1")
		Nil(MarcelRules.Next(marcelInput(5), memory), "moins de 20 s")
		Equal(MarcelRules.Next(marcelInput(21), memory), "M2")
		Equal(MarcelRules.Next(marcelInput(41), memory), "M3")
		Equal(MarcelRules.Next(marcelInput(61), memory), "M4")
		Nil(MarcelRules.Next(marcelInput(81), memory), "on ne harcèle pas")
		Nil(MarcelRules.Next(marcelInput(90, { padsBought = 1 }), memory), "achat : 10 s de calme")
		Equal(MarcelRules.Next(marcelInput(101, { padsBought = 1 }), memory), "M2", "rotation reprise")
	end)

	test("Marcel : rien d'abordable -> M5 une fois par achat", function()
		local memory = MarcelRules.NewMemory(0, 0)
		MarcelRules.Next(marcelInput(0), memory)
		Equal(MarcelRules.Next(marcelInput(25, { affordable = false }), memory), "M5")
		Nil(MarcelRules.Next(marcelInput(50, { affordable = false }), memory))
		Nil(MarcelRules.Next(marcelInput(55, { affordable = false, padsBought = 1 }), memory))
		Equal(MarcelRules.Next(marcelInput(70, { affordable = false, padsBought = 1 }), memory), "M5")
	end)

	test("Marcel : guichet prioritaire (M6 une fois, M8 file de 3, M7 attente) tant que Léa n'est pas là", function()
		local memory = MarcelRules.NewMemory(0, 0)
		MarcelRules.Next(marcelInput(0), memory)
		Equal(MarcelRules.Next(marcelInput(20, { queue = 1 }), memory), "M6")
		Equal(MarcelRules.Next(marcelInput(40, { queue = 3 }), memory), "M8")
		Equal(MarcelRules.Next(marcelInput(60, { queue = 1, frontWait = 11 }), memory), "M7")
		Equal(MarcelRules.Next(marcelInput(80, { queue = 1, frontWait = 5 }), memory), "M2", "attente courte")
		Equal(MarcelRules.Next(marcelInput(100, { leaPadVisible = true }), memory), "M10")
		Equal(MarcelRules.Next(marcelInput(120, { leaPadVisible = true }), memory), "M3", "M10 une seule fois")
		local hired = MarcelRules.NewMemory(0, 0)
		MarcelRules.Next(marcelInput(0), hired)
		local line = MarcelRules.Next(marcelInput(20, { queue = 5, frontWait = 30, leaHired = true }), hired)
		Equal(line, "M2", "Léa embauchée : le guichet se tait")
	end)

	test("Marcel : jamais bloqué, avant l'ouverture ou après le Réveil ; le blocage ne consomme rien", function()
		local memory = MarcelRules.NewMemory(0, 0)
		Nil(MarcelRules.Next(marcelInput(0, { openingDone = false }), memory))
		Nil(MarcelRules.Next(marcelInput(1, { blocked = true }), memory))
		Nil(MarcelRules.Next(marcelInput(2, { awakening = false }), memory))
		Equal(MarcelRules.Next(marcelInput(3), memory), "M1", "dite dès que possible")
	end)
end
