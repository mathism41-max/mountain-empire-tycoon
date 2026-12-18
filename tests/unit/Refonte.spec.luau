--!strict
-- Refonte.spec : tests des contrats de la refonte des 10 premières minutes (étape B1) : niveau R(n) = 36 × n^0,8 + 44 arrondi à 5, XP des sources « % », points ❄, règle du « record » (anti-abus), paliers de recettes, niveau affiché d'un employé, arbre de 128 compétences (structure, ordre des refus, plafonds par chiffre), schéma des Remotes de la refonte. Propriétaire : lead-luau-developer.
-- Références : docs/design/ARBRE_COMPETENCES_XP.md §1.2, §1.3, §1.4, §2.1, §2.2, §3.5, §5 ; Types/Refonte.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AlphaRequests = require(ReplicatedStorage.Shared.Utilities.AlphaRequests)
local EconomyProgression = require(ReplicatedStorage.Shared.Config.EconomyProgression)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local RefonteRequests = require(ReplicatedStorage.Shared.Utilities.RefonteRequests)
local SkillTreeRules = require(ReplicatedStorage.Shared.Utilities.SkillTreeRules)
local XpRules = require(ReplicatedStorage.Shared.Utilities.XpRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local NAN = 0 / 0
local INF = math.huge

type Case = { n: number, [number]: any }
local function args(...: any): Case
	return table.pack(...) :: any
end

local function call(name: string, case: Case): boolean
	local ok, result = pcall(RefonteRequests.Validators[name], table.unpack(case, 1, case.n))
	return ok and result == true
end

-- Toutes les compétences d'une liste de branches (ou de tout l'arbre).
local function ownAll(branches: { string }?): { [string]: number }
	local owned: { [string]: number } = {}
	for _, node in EconomyProgression.Tree.Nodes do
		if branches == nil or table.find(branches, node.branch) ~= nil then
			owned[node.id] = 1
		end
	end
	return owned
end

local VALID: { [string]: Case } = {
	PadBuy = args("OpenSlope"),
	StepBuy = args(12, "Poles"),
	StepBuyAll = args(12, "Poles"), -- DEC-144 point 4 : même schéma que StepBuy
	StationBuyAll = args(), -- DEC-172 §4 (lot 4) : aucun argument
	PostHire = args("Tickets"),
	PostTrain = args("Bar", "Kindness"),
	CounterServe = args("Rental"),
	SkillUnlock = args("ACC_03"),
	SkillRespec = args(),
	MasteryBuy = args("EVE"),
	BoostActivate = args("Party"),
	DailyGiftOpen = args(),
	SignatureUse = args("Bell"),
}

local INVALID: { [string]: { Case } } = {
	PadBuy = { args(), args(5), args(""), args("1Pad"), args("Pad-1"), args(string.rep("a", 41)), args("Pad", 1) },
	StepBuy = {
		args(12),
		args(0, "Poles"),
		args(1.5, "Poles"),
		args(NAN, "Poles"),
		args(INF, "Poles"),
		args(12, ""),
		args(12, "Poles", 500),
		args("12", "Poles"),
	},
	-- DEC-144 point 4 : jamais de nombre de pastilles, de montant ni de 3e argument.
	StepBuyAll = {
		args(12),
		args(12, "Poles", 100),
		args(12, "Poles", 1_000_000),
		args(0, "Poles"),
		args(NAN, "Poles"),
		args(12, ""),
		args("12", "Poles"),
	},
	-- DEC-172 §4 (lot 4) : « Tout acheter » de la station : jamais d'objet, de ligne, de nombre ni de montant.
	StationBuyAll = { args(nil), args(1), args(200), args(12, "Poles"), args("All") },
	PostHire = { args(), args("Cashier"), args("tickets"), args("Tickets", 1) },
	PostTrain = { args("Bar"), args("Bar", "Charm"), args("Kitchen", "Speed"), args("Bar", "Speed", 3) },
	CounterServe = { args(), args(1), args("Lift"), args("Tickets", true) },
	SkillUnlock = { args(), args(3), args("ACC 03"), args(string.rep("A", 17)), args("ACC_03", 1) },
	SkillRespec = { args(1), args(false) },
	MasteryBuy = { args(), args("XYZ"), args("ACC", 1) },
	BoostActivate = { args(), args("Money"), args("Party", 180), args(2) },
	DailyGiftOpen = { args(1), args("Day7"), args(nil, nil) },
	-- Arbre v2 : un geste seulement, jamais d'instant ni de nombre de skieurs.
	SignatureUse = { args(), args("Bus"), args("bell"), args("Lever", 30), args(1), args("Bell", os.time()) },
}

return function(test: TestKit.TestFn)
	-- ===== Niveaux et XP (ARBRE §1.4, §1.2) =====

	test("R(n) = arrondi à 5 de 36 × n^0,8 + 44 : tableau du §1.4", function()
		local expected = {
			[1] = 80,
			[2] = 105,
			[3] = 130,
			[5] = 175,
			[10] = 270,
			[20] = 440,
			[30] = 590,
			[50] = 865,
			[60] = 995,
			[75] = 1185,
			[100] = 1475,
			[150] = 2025,
			[200] = 2540,
		}
		for level, xp in expected do
			Equal(XpRules.LevelRequired(level), xp, `R({level})`)
		end
		for level = 1, 500 do
			local value = XpRules.LevelRequired(level)
			True(value % 5 == 0 and value >= 80, `R({level}) multiple de 5`)
			True(level == 1 or value >= XpRules.LevelRequired(level - 1), "R croissant")
		end
	end)

	test("sources « % » : arrondi au-dessus de part × R(niveau), minimum 1 (tableau du §1.2)", function()
		local pct = EconomyProgression.Xp.Pct
		-- Niveau 10 (270 XP) et niveau 60 (995 XP).
		local cases: { { source: string, at10: number, at60: number } } = {
			{ source = "RevenueMilestone", at10 = 68, at60 = 249 },
			{ source = "Step", at10 = 14, at60 = 50 },
			{ source = "Build", at10 = 41, at60 = 150 },
			{ source = "BuildingLevel", at10 = 81, at60 = 299 },
			{ source = "BeautyPoint", at10 = 3, at60 = 10 },
			{ source = "Objective", at10 = 54, at60 = 199 },
			{ source = "Star", at10 = 135, at60 = 498 },
			{ source = "Mission", at10 = 81, at60 = 299 },
			{ source = "Chapter", at10 = 135, at60 = 498 },
		}
		for _, case in cases do
			local source = case.source
			Equal(XpRules.PercentXp(pct[source], 10), case.at10, `{source} au niveau 10`)
			Equal(XpRules.PercentXp(pct[source], 60), case.at60, `{source} au niveau 60`)
			Equal(XpRules.SourceXp(source :: any, 60), case.at60, `SourceXp {source}`)
		end
		Equal(XpRules.PercentXp(pct.SmallPad, 10), 6, "petit plus au niveau 10")
		Equal(XpRules.PercentXp(0.0001, 1), 1, "minimum 1")
		Equal(XpRules.PercentXp(0, 10), 0, "part nulle : rien")
		Equal(XpRules.PercentXp(NAN, 10), 0, "part NaN : rien")
		-- Clients : montants fixes, indépendants du niveau ET des euros (la Fête ×2 ne double pas l'XP).
		Equal(XpRules.SourceXp("ClientStaff", 1), 1)
		Equal(XpRules.SourceXp("ClientManual", 1), 3)
		Equal(XpRules.SourceXp("ClientManual", 150), 3)
	end)

	test("points ❄ : 1 par niveau, 2 aux niveaux multiples de 10 ; repères de la simulation", function()
		Equal(XpRules.PointsForLevel(1), 0)
		Equal(XpRules.PointsForLevel(2), 1)
		Equal(XpRules.PointsForLevel(9), 1)
		Equal(XpRules.PointsForLevel(10), 2)
		Equal(XpRules.PointsForLevel(20), 2)
		Equal(XpRules.PointsForLevel(21), 1)
		Equal(XpRules.PointsEarned(1), 0)
		Equal(XpRules.PointsEarned(3), 2, "arbre ouvert au niveau 3 : 2 ❄ en attente")
		Equal(XpRules.PointsEarned(6), 5, "10 min : niveau 6, 5 ❄")
		Equal(XpRules.PointsEarned(13) + 1, 14, "25 min : niveau 13 + chapitre 1 = 14 ❄")
		Equal(XpRules.PointsEarned(24) + 1, 26, "1 h : niveau 24 + chapitre 1 = 26 ❄")
		local sum = 0
		for level = 2, 168 do
			sum += XpRules.PointsForLevel(level)
		end
		Equal(XpRules.PointsEarned(168), sum, "PointsEarned = somme des PointsForLevel")
	end)

	test("AddXp : passages de niveau exacts, plusieurs niveaux d'un coup, entrées absurdes ignorées", function()
		local gain = XpRules.AddXp(1, 0, 0, 79)
		Equal(gain.level, 1)
		Equal(gain.xp, 79)
		gain = XpRules.AddXp(gain.level, gain.xp, gain.xpTotal, 1)
		Equal(gain.level, 2, "R(1) = 80 XP exactement")
		Equal(gain.xp, 0)
		Equal(gain.pointsGained, 1)
		-- Du niveau 9 au niveau 11 en un seul gain : 1 + 2 (niveau 10) = 3 ❄.
		local nine = XpRules.LevelRequired(9) + XpRules.LevelRequired(10) + 7
		gain = XpRules.AddXp(9, 0, 1000, nine)
		Equal(gain.level, 11)
		Equal(gain.xp, 7)
		Equal(gain.levelsGained, 2)
		Equal(gain.pointsGained, 3)
		Equal(gain.xpTotal, 1000 + nine)
		for _, bad in { -5, 0, 1.5, NAN } do
			local same = XpRules.AddXp(4, 10, 300, bad)
			Equal(same.level, 4, `gain {bad} ignoré`)
			Equal(same.xp, 10)
			Equal(same.xpTotal, 300)
		end
		-- Garde technique : un gain énorme ne boucle pas sans fin.
		local huge = XpRules.AddXp(1, 0, 0, 1e12)
		True(huge.levelsGained <= 1000, "au plus 1 000 niveaux par gain")
	end)

	-- ===== Règle du record (ARBRE §1.3, critères §5) =====

	test("record : construire puis démolir 100 fois ne donne l'XP « nouvel objet » qu'une fois", function()
		local records = XpRules.NewRecords()
		local paid = 0
		for _ = 1, 100 do
			paid += XpRules.RecordCopies(records, "Cafe", 1) -- pose : 1 buvette
			paid += XpRules.RecordCopies(records, "Cafe", 0) -- démolition : 0
		end
		Equal(paid, 1)
		Equal(XpRules.PercentXp(EconomyProgression.Xp.Pct.Build, 20) * paid, 66, "niveau 20 : 66 XP une seule fois")
	end)

	test("record : au plus 3 copies d'un même genre donnent l'XP de construction", function()
		local records = XpRules.NewRecords()
		local copies = 0
		for _ = 1, 2 do
			for count = 1, 10 do
				copies += XpRules.RecordCopies(records, "Bench", count)
			end
			copies += XpRules.RecordCopies(records, "Bench", 0)
		end
		Equal(copies, 3, "10 bancs posés, démolis, reposés : 3 copies")
		Equal(XpRules.RecordCopies(records, "Tree", NAN), 0, "compte NaN : rien")
		Equal(XpRules.RecordCopies(records, "Tree", -4), 0, "compte négatif : rien")
	end)

	test("record : pastilles remboursées puis rachetées ne paient qu'une fois ; rang > 3 sans XP", function()
		local records = XpRules.NewRecords()
		local key = XpRules.StepKey("Chair", 1, "Seats")
		Equal(key, "Chair#1/Seats")
		local steps = XpRules.RecordSteps(records, key, 8)
		steps += XpRules.RecordSteps(records, key, 0)
		steps += XpRules.RecordSteps(records, key, 8)
		Equal(steps, 8, "8 pastilles, démolition, 8 rachetées : 8")
		Equal(XpRules.RecordSteps(records, key, 9), 1, "une 9e pastille paie")
		Nil(XpRules.StepKey("Rental", 4, "Desks"), "4e copie : aucune clé")
		Nil(XpRules.StepKey("Rental", 1.5, "Desks"))
		Equal(XpRules.RecordSteps(records, nil, 6), 0)
		Equal(XpRules.StepKey("Crew", 1, "Tickets"), "Crew#1/Tickets")
	end)

	test("record : niveaux de bâtiment, beauté plafonnée à 100, décor dans un lieu plein = 0", function()
		local records = XpRules.NewRecords()
		Equal(XpRules.RecordLevel(records, "Rental", 1, 1), 0, "niveau 1 : rien")
		Equal(XpRules.RecordLevel(records, "Rental", 1, 2), 1)
		Equal(XpRules.RecordLevel(records, "Rental", 1, 2), 0, "reconstruit puis reniveau 2 : rien")
		Equal(XpRules.RecordLevel(records, "Rental", 4, 3), 0, "4e copie : rien")
		Equal(XpRules.RecordBeauty(records, "Cafe", 40), 40)
		Equal(XpRules.RecordBeauty(records, "Cafe", 30), 0, "beauté qui baisse : rien")
		Equal(XpRules.RecordBeauty(records, "Cafe", 100), 60)
		local extra = 0
		for _ = 1, 200 do
			extra += XpRules.RecordBeauty(records, "Cafe", 130)
		end
		Equal(extra, 0, "200 décors dans un lieu à 100 : 0 point")
	end)

	test("paliers de recettes : série 1-2-5 en centimes, chaque palier une seule fois", function()
		local expected = { 10000, 20000, 50000, 100000, 200000, 500000, 1000000, 2000000 }
		for rank, cents in expected do
			Equal(XpRules.RevenueMilestoneCents(rank), cents, `palier {rank}`)
		end
		local records = XpRules.NewRecords()
		Equal(XpRules.RecordRevenue(records, 9999), 0, "99,99 € : aucun palier")
		Equal(XpRules.RecordRevenue(records, 10000), 1, "100 €")
		Equal(XpRules.RecordRevenue(records, 60000), 2, "600 € : 200 € et 500 €")
		Equal(XpRules.RecordRevenue(records, 60000), 0, "même cumul : rien")
		Equal(records.revenue, 3)
		Equal(XpRules.RecordRevenue(records, NAN), 0)
		Equal(XpRules.RecordRevenue(records, 1e30), 60, "au plus 60 paliers par appel")
	end)

	test("employés : niveau affiché = 1 + pastilles ÷ 2, au plus 7 (ARBRE §3.5)", function()
		Equal(XpRules.StaffLevel({}), 1)
		Equal(XpRules.StaffLevel({ Speed = 1 }), 1)
		Equal(XpRules.StaffLevel({ Speed = 1, Kindness = 1 }), 2, "« Léa Niv. 2 »")
		Equal(XpRules.StaffLevel({ Speed = 5, Kindness = 5, Extra = 3 }), 7, "pastilles d'avant DEC-064 : Niv. 7")
		Equal(
			XpRules.StaffLevel({ Speed = 11, Kindness = 12, Extra = 3 }),
			14,
			"DEC-064 : toutes les pastilles, Niv. 14"
		)
		Equal(XpRules.StaffLevel({ Speed = 50 }), 14, "plafond")
		Equal(XpRules.StaffLevel({ Speed = NAN, Extra = -3 }), 1, "valeurs corrompues ignorées")
	end)

	-- ===== Arbre (ARBRE §2) =====

	test("arbre : 8 branches de 16 (14 en chaîne + 2 signatures), 128 compétences, 144 ❄", function()
		local tree = EconomyProgression.Tree
		Equal(#tree.Nodes, 128)
		local perBranch: { [string]: { chain: number, sa: number, sb: number } } = {}
		local total, withoutVillage = 0, 0
		for _, node in tree.Nodes do
			local counts = perBranch[node.branch] or { chain = 0, sa = 0, sb = 0 }
			perBranch[node.branch] = counts
			if node.stage == "SA" then
				counts.sa += 1
			elseif node.stage == "SB" then
				counts.sb += 1
			else
				counts.chain += 1
				local expectedStage = if node.index <= 6 then "I" elseif node.index <= 11 then "II" else "III"
				Equal(node.stage, expectedStage, node.id)
				Equal(node.id, string.format("%s_%02d", node.branch, node.index))
			end
			local cost = SkillTreeRules.Cost(node)
			total += cost
			if node.branch ~= "VIL" then
				withoutVillage += cost
			end
		end
		local branches = 0
		for branch, counts in perBranch do
			branches += 1
			Equal(counts.chain, 14, `{branch} chaîne`)
			Equal(counts.sa, 1, `{branch} SA`)
			Equal(counts.sb, 1, `{branch} SB`)
		end
		Equal(branches, 8)
		Equal(total, 144, "144 ❄ pour tout l'arbre")
		Equal(withoutVillage, 126, "126 ❄ pour les 7 branches jouables")
	end)

	test("plafonds : la somme de TOUTES les compétences ne dépasse jamais le plafond de chaque chiffre", function()
		local caps = EconomyProgression.Tree.Caps
		-- Arbre v2, lot 1 (DEC-074) : Accueil, Remontées, Services, Pistes en v2 ; Équipe, Fêtes, Réputation, Village
		-- encore en v1. TRANSITOIRE : satisfaction brute 7 (Pistes +1 nouveau, Réputation v1 +4) ; Totals la ramène au
		-- plafond de 6 ; le lot 2 (Réputation +3) rend la somme brute égale au plafond (§2.2).
		for _, dayCycle in { false, true } do
			local raw = SkillTreeRules.RawTotals(ownAll(), dayCycle)
			for stat, value in raw do
				local cap = caps[stat]
				True(cap ~= nil, `{stat} sans plafond`)
				if stat == "Satisfaction" then
					Near(value, 7, 1e-9, "satisfaction brute transitoire (lot 1)")
				else
					True(value <= (cap :: number) + 1e-9, `{stat} : {value} > plafond {cap}`)
				end
			end
		end
		Near(SkillTreeRules.Totals(ownAll(), false).Satisfaction, 6, 1e-9, "satisfaction ramenée au plafond")
		-- Totaux du tableau §2.2 v2 (le repli « +3 % sans cycle jour-nuit » de PIS_SB est retiré : même total).
		local raw = SkillTreeRules.RawTotals(ownAll(), false)
		local expected: { [string]: number } = {
			Arrivals = 0.28, -- Accueil 20 + Pistes 4 + Réputation v1 4 (lot 2 : Réputation 6 -> 30 %)
			StaffSpeed = 0.30, -- Accueil 12 + Équipe 18
			CounterPatience = 35,
			CounterHelper = 0.30, -- ACC_06, le saisonnier
			LiftCapacity = 0.12, -- toutes les remontées
			LiftRepairSpeed = 0.50, -- REM_12 (pannes : autre lot)
			LiftPatience = 30,
			LiftUpgradeDiscount = 0.15,
			ServiceUpgradeDiscount = 0.15,
			StaffUpgradeDiscount = 0.11,
			HireDiscount = 0.10,
			BarShare = 11,
			SmallShare = 7,
			RentalPackShare = 3,
			BarPrice = 0.05,
			RentalPrice = 0.02,
			SmallPrice = 0.03,
			SnowWear = 0.30,
			GroomerSpeed = 0.20,
			SlopeNote = 5,
			Satisfaction = 7, -- transitoire (voir plus haut)
			PartySatisfaction = 2,
			ReputationSpeed = 0.20,
			Beauty = 0.10,
			PartyDuration = 60,
			SpeedDuration = 120,
			BoostStock = 2,
			FreePartiesPerDay = 1,
			PartyDailyCap = 600,
			VillageArrivals = 0.24,
		}
		for stat, value in expected do
			Near(raw[stat] or 0, value, 1e-9, stat)
		end
		Near(SkillTreeRules.RawTotals(ownAll(), true).Arrivals, 0.28, 1e-9, "avec ou sans cycle : même total (v2)")
		-- EVE_11 pendant une Fête : 35 + 10 = 45 s ramené au plafond de 40 s.
		local totals = SkillTreeRules.Totals(ownAll(), false)
		Equal(SkillTreeRules.CounterPatienceBonus(totals, false), 35)
		Equal(SkillTreeRules.CounterPatienceBonus(totals, true), 40, "Fête : dans le plafond de 40 s")
	end)

	test("aucune compétence ne touche l'argent, l'XP ou le multiplicateur de la Fête", function()
		for stat in EconomyProgression.Tree.Caps do
			for _, word in { "Money", "Cents", "Income", "Xp", "Multiplier", "Credit", "Points" } do
				True(string.find(stat, word, 1, true) == nil, `chiffre interdit dans l'arbre : {stat}`)
			end
		end
		for _, node in EconomyProgression.Tree.Nodes do
			for _, effect in node.effects do
				True(EconomyProgression.Tree.Caps[effect.stat] ~= nil, `{node.id} : {effect.stat}`)
			end
		end
	end)

	test("Totals : chaque chiffre est ramené à son plafond ; un chiffre sans plafond vaut 0", function()
		local base = EconomyProgression
		local fake: any = table.clone(base)
		local tree = table.clone(base.Tree) :: any
		tree.Caps = { Arrivals = 0.05 }
		tree.Nodes = base.Tree.Nodes
		fake.Tree = tree
		local totals = SkillTreeRules.Totals(ownAll({ "ACC" }), false, fake)
		Near(totals.Arrivals, 0.05, 1e-9, "plafond appliqué")
		Equal(totals.CounterPatience, 0, "sans plafond déclaré : aucun effet")
	end)

	test(
		"achat d'une compétence : ordre des refus Unknown, Owned, TreeClosed, BranchClosed, Previous, Level, Points",
		function()
			local function ctx(level: number, points: number, owned: { [string]: number }?, phase: string?): any
				return { level = level, points = points, owned = owned or {}, phase = phase or "FreeBuild" }
			end
			local function refusal(id: string, context: any): string?
				local ok, why = SkillTreeRules.CanUnlock(id, context)
				if ok then
					return nil
				end
				return why
			end
			Equal(refusal("NOPE_01", ctx(50, 10)), "Unknown")
			Equal(refusal("ACC_01", ctx(50, 10, { ACC_01 = 1 })), "Owned")
			Equal(refusal("ACC_01", ctx(2, 10)), "TreeClosed", "niveau 2 : arbre fermé")
			Equal(refusal("ACC_01", ctx(50, 10, nil, "Awakening")), nil, "DEC-046 : arbre ouvert pendant le Réveil")
			Equal(refusal("REM_01", ctx(4, 10)), "BranchClosed", "Remontées au niveau 5")
			Equal(refusal("VIL_01", ctx(200, 10)), "BranchClosed", "Village : pas encore de village")
			Equal(refusal("ACC_02", ctx(3, 10)), "Previous", "chaîne dans l'ordre")
			Equal(refusal("ACC_SA", ctx(50, 10, { ACC_01 = 1 })), "Previous", "SA après le maillon 6")
			local six = { ACC_01 = 1, ACC_02 = 1, ACC_03 = 1, ACC_04 = 1, ACC_05 = 1, ACC_06 = 1 }
			Equal(refusal("ACC_07", ctx(9, 10, six)), "Level", "étage II au niveau 10")
			Equal(refusal("ACC_SA", ctx(9, 10, six)), "Level", "v2 : signature A d'Accueil au niveau 10")
			Equal(refusal("ACC_SA", ctx(10, 1, six)), "Points", "signature : 2 ❄")
			Equal(refusal("ACC_SA", ctx(10, 2, six)), nil)
			Equal(refusal("ACC_01", ctx(3, 0)), "Points")
			Equal(refusal("ACC_01", ctx(3, 1)), nil, "1re compétence au niveau 3")
			Equal(refusal("REP_07", ctx(20, 5, ownAll({ "REP" }))), "Owned")
			local repSix = { REP_01 = 1, REP_02 = 1, REP_03 = 1, REP_04 = 1, REP_05 = 1, REP_06 = 1 }
			Equal(refusal("REP_07", ctx(19, 5, repSix)), "BranchClosed", "Réputation : niveau 20")
			Equal(refusal("REP_07", ctx(20, 5, repSix)), nil, "étage II d'une branche ouverte au niveau 20")
			Equal(SkillTreeRules.MinLevel(SkillTreeRules.GetNode("REP_12") :: any), 30)
			Equal(
				SkillTreeRules.MinLevel(SkillTreeRules.GetNode("EQU_SB") :: any),
				60,
				"v2 : signature B d'Équipe au niveau 60"
			)
			Equal(SkillTreeRules.Previous(SkillTreeRules.GetNode("PIS_SB") :: any), "PIS_14")
			Nil(SkillTreeRules.Previous(SkillTreeRules.GetNode("PIS_01") :: any))
			Nil(SkillTreeRules.GetNode(5 :: any), "identifiant non textuel")
		end
	)

	test("❄ disponibles, réattribution (maîtrise non rendue), branche complète", function()
		local owned = { ACC_01 = 1, ACC_02 = 1, ACC_03 = 1 }
		Equal(SkillTreeRules.AvailablePoints(13, 1, owned, {}), 13 + 1 - 3)
		local full = ownAll({ "ACC" })
		Equal(SkillTreeRules.PointsSpent(full), 18, "une branche : 14 + 2 + 2")
		True(SkillTreeRules.IsBranchComplete("ACC", full))
		True(not SkillTreeRules.IsBranchComplete("REM", full))
		local mastery = { ACC = 4 }
		Equal(SkillTreeRules.AvailablePoints(40, 0, full, mastery), XpRules.PointsEarned(40) - 18 - 4)
		Equal(SkillTreeRules.RespecRefund(full), 18, "réattribution : les ❄ des branches, pas la maîtrise")
		Equal(SkillTreeRules.PointsSpent({ GONE_01 = 1 }), 0, "compétence retirée de la Config : coût 0")
		Equal(SkillTreeRules.MasterySpent({ ACC = NAN, REM = -2 }), 0, "maîtrise corrompue ignorée")
		True(SkillTreeRules.HasRule(full, "NeverLeaves"), "ACC_SB : file d'Émile")
		True(not SkillTreeRules.HasRule(owned, "NeverLeaves"))
	end)

	-- ===== Remotes de la refonte =====

	test(
		"catalogue : chaque intention de la refonte est déclarée ToServer avec un débit, ProgressEvent ToClient",
		function()
			Equal(
				#RefonteRequests.Names,
				13,
				"10 intentions + SignatureUse (arbre v2) + StepBuyAll (DEC-144) + StationBuyAll (DEC-172 §4)"
			)
			for _, name in RefonteRequests.Names do
				local spec = Network.Remotes[name]
				assert(spec, `{name} absente du catalogue`)
				Equal(spec.kind, "RemoteEvent", name)
				Equal(spec.direction, "ToServer", name)
				local rate = spec.rateLimit
				assert(rate, `{name} sans débit`)
				-- CounterServe (DEC-192) : 1 appui = 1 forfait, une file de 6 tamponnée à toute vitesse doit passer.
				local refillMax = if name == "CounterServe" then 8 else 4
				True(
					rate.capacity >= 1 and rate.capacity <= 6 and rate.refillPerSecond <= refillMax,
					`{name} : débit borné`
				)
				Equal((Network.Names :: any)[name], name)
				Equal(AlphaRequests.IsForbiddenName(name), false, `{name} : nom interdit (R3)`)
				True(not AlphaRequests.IsAlphaRemote(name), `{name} déjà prise par l'alpha`)
			end
			Equal(Network.Remotes.ProgressEvent.direction, "ToClient")
			Nil(Network.Remotes.ProgressEvent.rateLimit)
			-- Encaissement : 1 appui = 1 forfait (DEC-192) : une file de 6 d'un coup, puis 8 par seconde.
			Equal((Network.Remotes.CounterServe.rateLimit :: any).refillPerSecond, 8)
			Equal((Network.Remotes.CounterServe.rateLimit :: any).capacity, 6)
		end
	)

	test("schéma des arguments : exemples valides acceptés, invalides refusés sans erreur", function()
		for _, name in RefonteRequests.Names do
			local case = VALID[name]
			assert(case, `exemple valide manquant : {name}`)
			True(call(name, case), `{name} devrait accepter son exemple valide`)
		end
		for name, cases in INVALID do
			True(RefonteRequests.IsRefonteRemote(name), `{name} inconnue`)
			for index, case in cases do
				Equal(call(name, case), false, `{name} : exemple invalide n° {index} accepté`)
				local ok = pcall(RefonteRequests.Validators[name], table.unpack(case, 1, case.n))
				True(ok, `{name} : le validateur lève une erreur (n° {index})`)
			end
		end
	end)

	-- ===== Config (squelette, valeurs de l'étude) =====

	test("Config : gelée, Fête ×2 seulement, cadeau du jour sur 7 jours, boosts plafonnés", function()
		True(table.isfrozen(EconomyProgression), "gelée")
		True(table.isfrozen(EconomyProgression.Tree.Nodes[1].effects), "gelée en profondeur")
		local ok = pcall(function()
			(EconomyProgression :: any).Xp.ClientManual = 100
		end)
		True(not ok, "écriture refusée")
		Equal(EconomyProgression.Boosts.Party.Multiplier, 2)
		Equal(EconomyProgression.Boosts.Party.MaxRemainingSeconds, 540)
		Equal(EconomyProgression.Boosts.Party.DailyCapSeconds, 1800)
		Equal(EconomyProgression.Boosts.Speed.MaxRemainingSeconds, 900)
		Nil(EconomyProgression.Boosts.Speed.DailyCapSeconds, "Vitesse : pas de plafond quotidien")
		Equal(#EconomyProgression.Daily.Days, 7)
		Equal(EconomyProgression.Daily.CooldownSeconds, 72000)
		Equal(EconomyProgression.Daily.ResetOnMiss, false)
		Equal(EconomyProgression.Patience.AfterHireSeconds, 60)
		Equal(EconomyProgression.Tree.OpenLevel, 3)
		Equal(EconomyProgression.Xp.MaxCopiesPerType, 3)
		Equal(EconomyProgression.Staff.Tickets.HireCost, 3000, "Léa : 30 €")
		Nil(EconomyProgression.Xp.Pct.ClientStaff, "les clients ne sont pas une source « % »")
	end)
end
