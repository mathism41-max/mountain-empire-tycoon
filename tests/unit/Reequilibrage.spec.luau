--!strict
-- Reequilibrage.spec : rééquilibrage des améliorations (DEC-064, docs/design/REEQUILIBRAGE_AMELIORATIONS.md v0.1, annexe A) : la Config relit l'annexe (pastilles par ligne, prix exacts, croissants, plancher de 130 € des nouvelles, pastilles d'avant inchangées), employés (Rapidité 11, Amabilité 12 avec une valeur par pastille, niveau affiché 14), téléski niv. 3 et 4 (prix, barre, satisfaction), bornes de la sauvegarde (aucune migration), compteur de pastilles de l'interface. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CrewRules = require(Shared.Utilities.CrewRules)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local Format = require(Shared.Utilities.Format)
local Limits = require(Shared.Config.Limits)
local MultPrices = require(Shared.Utilities.MultPrices)
local Refonte = require(Shared.Types.Refonte)
local RefonteSave = require(Shared.Utilities.RefonteSave)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local XpRules = require(Shared.Utilities.XpRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

-- Plancher des nouvelles pastilles (règle 1 : au-dessus de tout achat fait avant 25 min, 117,60 €).
local FLOOR_NEW = 13_000

-- Annexe A, prix en centimes : lignes complètes ; `before` = nombre de pastilles d'avant DEC-064 (début inchangé).
type Annex = {
	kind: string,
	line: string,
	before: number,
	prices: { number },
	oldEffect: { number },
	newEffect: number,
	largerOk: boolean?,
}

local ANNEX: { Annex } = {
	{
		kind = "WelcomeSign",
		line = "Ads",
		before = 5,
		prices = {
			600,
			1700, -- ACCUEIL_10_MIN v1.4 (§14) : 12 € -> 17 € (paie le 4e client de l'ouverture)
			2000,
			2000,
			10900,
			14720,
			19870,
			26820,
			36210,
			48880,
			65990,
			89090,
			120270,
			162360,
			219190,
			295910,
			399480,
			539300,
			728060,
			982880,
		},
		oldEffect = { 0.45, 0.45, 0.45, 0.2592, 0.15 },
		newEffect = 0.015,
	},
	{
		kind = "WelcomeSign",
		line = "Transport",
		before = 5,
		prices = {
			900,
			1730,
			2460,
			4000,
			16900,
			22310,
			29450,
			38870,
			51310,
			67730,
			89400,
			118010,
			155770,
			205620,
			271420,
			358270,
			472920,
			624250,
			824010,
			1087690,
		},
		oldEffect = { 0.1062, 0.2592, 0.2592, 0.2592, 0.15 },
		newEffect = 0.015,
	},
	{
		kind = "WelcomeSign",
		line = "Partners",
		before = 5,
		prices = {
			1220,
			7040,
			26200,
			40600,
			63000,
			75600,
			90720,
			108860,
			130630,
			156760,
			188110,
			225730,
			270880,
			325060,
			390070,
			468080,
			561700,
			674040,
			808850,
			970620,
		},
		oldEffect = { 0.1062, 0.2592, 0.15, 0.15, 0.15 },
		newEffect = 0.015,
	},
	{
		kind = "TBar",
		line = "Poles",
		before = 3,
		prices = {
			500,
			1520,
			3500,
			13000,
			20150,
			31230,
			48410,
			75040,
			116310,
			180280,
			279430,
			433120,
			671340,
			1040580,
			1612900,
		},
		oldEffect = { 0.25, 0.25, 0.25 },
		newEffect = 0.025,
	},
	{
		kind = "TBar",
		line = "Motor",
		before = 4,
		prices = {
			700,
			2210,
			7500,
			9770,
			14170,
			20550,
			29800,
			43210,
			62650,
			90840,
			131720,
			190990,
			276940,
			401560,
			582260,
			844280,
		},
		oldEffect = { 0.25, 0.25, 0.25, 0.25 },
		newEffect = 0.025,
	},
	{
		kind = "TBar",
		line = "Cable",
		before = 2,
		prices = {
			1000,
			5000,
			13000,
			19500,
			29250,
			43880,
			65820,
			98730,
			148100,
			222150,
			333220,
			499830,
			749740,
			1124610,
		},
		oldEffect = { 0.25, 0.25 },
		newEffect = 0.025,
	},
	{
		kind = "TBar",
		line = "HeatedStation",
		before = 3,
		prices = { 4000, 6000, 9000, 14400, 23040, 36860, 58980, 94370 },
		oldEffect = { 10, 10, 10 },
		newEffect = 5,
	},
	{
		kind = "Chair",
		line = "Seats",
		before = 8,
		prices = {
			12000,
			15600,
			20280,
			26360,
			34270,
			44560,
			57920,
			75300,
			84710,
			95300,
			107210,
			120610,
			135690,
			152650,
			171730,
			193200,
			217350,
			244520,
			275080,
			309460,
			348140,
			391660,
			440620,
			495700,
			557660,
			627370,
			705790,
			794010,
			893260,
			1004920,
		},
		oldEffect = { 2, 2, 2, 2, 2, 2, 2, 2 },
		newEffect = 4,
		-- Annexe A : +4 skieurs/min par siège (effet absolu, plus grand que +2 ; prix × 1,125 depuis 847,10 €).
		largerOk = true,
	},
	{
		kind = "Counter",
		line = "QueueComfort",
		before = 3,
		prices = { 3000, 6000, 9000, 14400, 23040, 36860, 58980, 94370, 150990, 241580, 386530, 618450 },
		oldEffect = { 10, 10, 10 },
		newEffect = 5,
	},
	{
		kind = "Rental",
		line = "Gear",
		before = 6,
		prices = {
			6000,
			8400,
			11760,
			16460,
			23050,
			32270,
			38720,
			46460,
			55750,
			66900,
			80280,
			96340,
			115610,
			138730,
			166480,
			199780,
			239740,
			287690,
			345230,
			414280,
			497140,
			596570,
			715880,
			859060,
		},
		oldEffect = { 25, 25, 25, 25, 25, 25 },
		newEffect = 20,
	},
	{
		kind = "Cafe",
		line = "Terrace",
		before = 8,
		prices = {
			5000,
			7000,
			9800,
			13720,
			19210,
			26890,
			37650,
			52710,
			68520,
			89080,
			115800,
			150540,
			195700,
			254410,
			330730,
			429950,
			558940,
			726620,
		},
		oldEffect = { 4, 4, 4, 4, 4, 4, 4, 4 },
		newEffect = 1,
	},
	{
		kind = "SmallSpots",
		line = "Common",
		before = 10,
		prices = {
			7000,
			9800,
			13720,
			19210,
			26890,
			37650,
			52710,
			73790,
			103310,
			144630,
			188020,
			244430,
			317760,
			413090,
			537020,
			698130,
		},
		oldEffect = { 3, 3, 3, 3, 3, 3, 3, 3, 3, 3 },
		newEffect = 1,
	},
}

-- Lignes inchangées (annexe A, dernière ligne) : prix complets.
local UNCHANGED: { { kind: string, line: string, prices: { number } } } = {
	{ kind = "Counter", line = "Equipment", prices = { 1500, 4500 } },
	{ kind = "Rental", line = "NewSkis", prices = { 1500 } },
	{ kind = "Cafe", line = "ServiceCounter", prices = { 3500 } },
	{ kind = "Chair", line = "Sections", prices = { 20000, 40000, 60000 } },
}

-- Employés (annexe A) : prix complets ; `before` = 5 pour Rapidité et Amabilité.
local STAFF: { [string]: { Speed: { number }, Kindness: { number }, Extra: { number } } } = {
	Tickets = {
		Speed = { 8000, 11200, 15700, 22000, 30700, 47580, 73750, 114310, 177180, 274630, 425680 },
		Kindness = { 4000, 6000, 9000, 13500, 20300, 31460, 48760, 75580, 117150, 181580, 281450, 436250 },
		Extra = { 6000, 15000, 24000 },
	},
	Rental = {
		Speed = { 9000, 12600, 17600, 24700, 34600, 53630, 83130, 128850, 199720, 309570, 479830 },
		Kindness = { 5000, 7500, 11300, 16900, 25300, 39220, 60790, 94220, 146040, 226360, 350860, 543830 },
		Extra = { 12000, 24000, 40000 },
	},
	Bar = {
		Speed = { 7000, 9800, 13700, 19200, 26900, 41700, 64640, 100190, 155290, 240700, 373080 },
		Kindness = { 4000, 6000, 9000, 13500, 20300, 31460, 48760, 75580, 117150, 181580, 281450, 436250 },
		Extra = { 10000, 20000, 35000 },
	},
}

local function lineOf(kind: string, id: string): Refonte.UpgradeLineSpec
	local target = UpgradeRules.Target(kind)
	assert(target ~= nil, `genre absent : {kind}`)
	local line = UpgradeRules.Line(target, id)
	assert(line ~= nil, `ligne absente : {kind}.{id}`)
	return line
end

local function sum(list: { number }, count: number): number
	local total = 0
	for index = 1, count do
		total += list[index]
	end
	return total
end

return function(test: TestKit.TestFn)
	test("annexe A : nombre de pastilles et prix exacts de chaque ligne allongée", function()
		for _, row in ANNEX do
			local line = lineOf(row.kind, row.line)
			Equal(#line.steps, #row.prices, `{row.kind}.{row.line} : pastilles`)
			Equal(#line.perStep, #line.steps, `{row.kind}.{row.line} : un effet par pastille`)
			for index, price in row.prices do
				Equal(line.steps[index], price, `{row.kind}.{row.line} pastille {index}`)
			end
		end
		for _, row in UNCHANGED do
			local line = lineOf(row.kind, row.line)
			Equal(#line.steps, #row.prices, `{row.kind}.{row.line} : inchangée`)
			for index, price in row.prices do
				Equal(line.steps[index], price, `{row.kind}.{row.line} pastille {index}`)
			end
		end
	end)

	test(
		"annexe A : prix entiers multiples de 0,10 €, strictement croissants ; nouvelles pastilles >= 130 €",
		function()
			for _, row in ANNEX do
				local line = lineOf(row.kind, row.line)
				for index, price in line.steps do
					True(price > 0 and price % 10 == 0, `{row.kind}.{row.line} {index} : centimes multiples de 10`)
					if index > 1 then
						-- Exception écrite de l'économiste (ACCUEIL_10_MIN §12) : Ads 3 = Ads 4 (20 €), SEULEMENT ces deux-là.
						if row.kind == "WelcomeSign" and row.line == "Ads" and index == 4 then
							Equal(price, line.steps[3], "WelcomeSign.Ads 4 = Ads 3 (exception de l'accueil)")
						else
							True(price > line.steps[index - 1], `{row.kind}.{row.line} {index} : croissant`)
						end
					end
					if index > row.before then
						True(price >= FLOOR_NEW, `{row.kind}.{row.line} {index} : plancher 130 €`)
					end
				end
			end
		end
	)

	test("rien ne change avant 25 min : pastilles d'avant (prix ET effet), boutons du Réveil", function()
		for _, row in ANNEX do
			local line = lineOf(row.kind, row.line)
			for index = 1, row.before do
				Near(line.perStep[index], row.oldEffect[index], 1e-12, `{row.kind}.{row.line} {index} : effet d'avant`)
			end
			for index = row.before + 1, #line.steps do
				Near(line.perStep[index], row.newEffect, 1e-12, `{row.kind}.{row.line} {index} : effet plus petit`)
				if not row.largerOk then
					True(line.perStep[index] < row.oldEffect[1], `{row.kind}.{row.line} {index} : plus petit qu'avant`)
				end
			end
		end
		-- Chaque bouton « Step » achète une pastille d'avant DEC-064 (prix identique).
		local taken: { [string]: number } = {}
		for _, pad in EconomyProgression.Pads do
			if pad.effect == "Step" then
				local key = `{pad.target}/{pad.line}`
				taken[key] = (taken[key] or 0) + 1
				local line = lineOf(pad.target :: string, pad.line :: string)
				Equal(line.steps[taken[key]], pad.price, `{pad.id} : prix du bouton = pastille`)
				for _, row in ANNEX do
					if row.kind == pad.target and row.line == pad.line then
						True(taken[key] <= row.before, `{pad.id} : pastille d'avant DEC-064`)
					end
				end
			end
		end
	end)

	test("téléski : niveaux 2, 3 et 4 (12, 30, 45 pastilles ; 150, 3 000, 15 000 €), pas de niveau 5", function()
		local tbar = UpgradeRules.Target("TBar") :: Refonte.UpgradeTargetSpec
		Equal(#tbar.levels, 3)
		local expected = { { 2, 15000, 12 }, { 3, 300000, 30 }, { 4, 1500000, 45 } }
		for index, row in expected do
			local spec = tbar.levels[index]
			Equal(spec.level, row[1])
			Equal(spec.price, row[2], `niveau {row[1]} : prix`)
			Equal(spec.stepsRequired, row[3], `niveau {row[1]} : barre`)
			Equal(spec.effect, "Satisfaction+1", `niveau {row[1]} : effet`)
		end
		Equal(Limits.MaxLevel, 4)
		True(Limits.MaxLevel <= Limits.SchemaMaxLevel, "niveau de jeu <= borne du format (8)")
		True(
			UpgradeRules.LevelSteps(tbar, { Poles = 99, Motor = 99, Cable = 99, HeatedStation = 99 }) >= 45,
			"barre 45"
		)
		-- Prix serveur (EconomyRules.UpgradeCost) : niv. 2 au catalogue Economy, niv. 3 et 4 au panneau, rien au-delà.
		Equal(EconomyRules.UpgradeCost("TBar", 2), 300000, "niv. 2 -> 3 : 3 000 €")
		Equal(EconomyRules.UpgradeCost("TBar", 3), 1500000, "niv. 3 -> 4 : 15 000 €")
		Nil(EconomyRules.UpgradeCost("TBar", 4), "niv. 5 : n'existe pas")
		Nil(EconomyRules.UpgradeCost("Rental", 2), "location : niv. 2 au plus")
		Nil(EconomyRules.UpgradeCost("Cafe", 2), "buvette : niv. 2 au plus")
		-- Barre du niveau 3 (cumulée) : 29 pastilles -> pas encore ; 30 -> oui ; niveau 4 : plus de niveau suivant.
		local spec, full = UpgradeRules.NextLevel(tbar, { Poles = 15, Motor = 14 }, 2)
		Equal(spec and spec.level, 3)
		True(not full, "29 pastilles : barre du niveau 3 pas pleine")
		local _, full30 = UpgradeRules.NextLevel(tbar, { Poles = 15, Motor = 15 }, 2)
		True(full30, "30 pastilles : niveau 3 possible")
		local after4 = UpgradeRules.NextLevel(tbar, { Poles = 15 }, 4)
		Nil(after4, "aucun niveau après 4")
		-- Satisfaction : +1 par niveau du panneau ; le service ne compte qu'à partir du niv. 3 (règle d'avant au niv. 2).
		Equal(UpgradeRules.LevelBonus(tbar, 4, "Satisfaction"), 3, "niv. 2, 3, 4")
		Equal(UpgradeRules.LevelBonus(tbar, 4, "Satisfaction", 3), 2, "niv. 3 et 4")
		Equal(UpgradeRules.LevelBonus(tbar, 3, "Satisfaction", 3), 1)
		Equal(UpgradeRules.LevelBonus(tbar, 2, "Satisfaction", 3), 0)
		Equal(UpgradeRules.LevelBonus(tbar, 0 / 0, "Satisfaction"), 0, "NaN")
		Equal(UpgradeRules.LevelBonus(tbar, 4, "BarShare"), 0, "clé absente")
		local env = VisitorRules.EmptyEnv()
		Equal(VisitorRules.LiftLevelSatisfaction(env), 0, "sans niveau 3 : rien")
		env.liftSatisfaction = 2
		Equal(VisitorRules.LiftLevelSatisfaction(env), 2)
		env.liftSatisfaction = 0 / 0
		Equal(VisitorRules.LiftLevelSatisfaction(env), 0, "NaN ignoré")
	end)

	test("employés : Rapidité 11, Amabilité 12, Renfort 3 ; prix de l'annexe ; Amabilité par pastille", function()
		for post, expected in STAFF do
			local spec = EconomyProgression.Staff[post]
			assert(spec ~= nil, post)
			local traitLists: { [string]: { number } } =
				{ Speed = spec.SpeedSteps, Kindness = spec.KindnessSteps, Extra = spec.ExtraSteps }
			for trait, list in traitLists do
				local want = (expected :: any)[trait] :: { number }
				Equal(#list, #want, `{post}.{trait} : pastilles`)
				True(#list <= RefonteSave.Schema.MaxTraitSteps, `{post}.{trait} <= 16 (schéma)`)
				for index, price in want do
					Equal(list[index], price, `{post}.{trait} {index}`)
					if index > 5 and trait ~= "Extra" then
						True(price >= FLOOR_NEW, `{post}.{trait} {index} : plancher 130 €`)
					end
				end
			end
		end
		local tickets = EconomyProgression.Staff.Tickets
		local patience = tickets.KindnessPatiencePerStep :: { number }
		Equal(#patience, #tickets.KindnessSteps, "une patience par pastille")
		Equal(sum(patience, 5), 50, "5 premières : +10 s chacune (inchangées)")
		Equal(sum(patience, 12), 85, "12 pastilles : +85 s")
		for _, post in { "Rental", "Bar" } do
			local spec = EconomyProgression.Staff[post]
			local accept = spec.KindnessAcceptPerStep :: { number }
			Equal(#accept, #spec.KindnessSteps, `{post} : une acceptation par pastille`)
			Near(sum(accept, 5), 0.20, 1e-9, `{post} : 5 premières +0,04`)
			True((spec.OfferAcceptance or 0) + sum(accept, #accept) <= 0.91 + 1e-9, `{post} : acceptation <= 91 %`)
		end
		-- Patience au guichet (CrewRules) : +10 s par pastille jusqu'à 5, +5 s ensuite, bornée à la liste.
		local function counter(kindness: number): number
			return CrewRules.CounterPatience({
				everHired = true,
				neverLeaves = false,
				kindness = kindness,
				upgradeSeconds = 0,
				treeSeconds = 0,
			})
		end
		local base = EconomyProgression.Patience.AfterHireSeconds
		Equal(counter(5), base + 50)
		Equal(counter(6), base + 55, "Amabilité 6 = +5 s (pas +10)")
		Equal(counter(12), base + 85)
		Equal(counter(99), base + 85, "au-delà de la liste : rien de plus")
		Equal(CrewRules.KindnessSum(nil, 4), 0)
		Equal(CrewRules.KindnessSum({ 10, 5 }, -3), 0)
		Equal(CrewRules.KindnessSum({ 10, 5 }, 0 / 0), 0)
		-- Niveau affiché : 1 + pastilles ÷ 2, au plus 14.
		Equal(EconomyProgression.StaffLevelMax, 14)
		Equal(XpRules.StaffLevel({ Speed = 11, Kindness = 12, Extra = 3 }), 14, "« Léa Niv. 14 »")
		-- Prix serveur : la 12e Amabilité de la Buvette, puis « au maximum ».
		local rose: Refonte.CrewRecord = { hired = true, paid = 0, traits = { Speed = 0, Kindness = 11, Extra = 0 } }
		local ok, _, price = CrewRules.CheckTrain("Bar", "Kindness", rose, {})
		True(ok)
		Equal(price, 436250)
		rose.traits.Kindness = 12
		Equal(select(2, CrewRules.CheckTrain("Bar", "Kindness", rose, {})), "Cap")
	end)

	test("parts bornées avec l'arbre complet : buvette <= 99, petit endroit <= 98", function()
		local caps = EconomyProgression.Tree.Caps
		local terrace = lineOf("Cafe", "Terrace")
		local cafe = UpgradeRules.Target("Cafe") :: Refonte.UpgradeTargetSpec
		local stove = tonumber(string.match(cafe.levels[1].effect, "BarShare%+(%d+)")) or 0
		local counterLine = lineOf("Cafe", "ServiceCounter")
		local bar = counterLine.perStep[1] + stove + sum(terrace.perStep, #terrace.perStep) + caps.BarShare
		Equal(bar, 99, "buvette : 40 + 5 + 42 + 12")
		local common = lineOf("SmallSpots", "Common")
		local best = 0
		for _, spot in EconomyProgression.SmallSpots do
			best = math.max(best, spot.SharePoints)
		end
		local small = best + sum(common.perStep, #common.perStep) + caps.SmallShare
		Equal(small, 98, "casiers : 50 + 36 + 12")
		True(small <= EconomyProgression.SmallSpotShareMax)
	end)

	test("sauvegarde : aucune migration ; profils d'avant et d'après relus tels quels, bornes du schéma", function()
		-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
		MultPrices.WithEnabled(false, function()
			local schema = RefonteSave.Schema
			for kind, target in EconomyProgression.Upgrades do
				True(#target.lines + 1 <= schema.MaxLinesPerObject, `{kind} : lignes + « Look » <= 16`)
				for _, line in target.lines do
					True(#line.steps <= schema.MaxStepsPerLine, `{kind}.{line.id} <= 64 pastilles`)
				end
			end
			-- Profil _DEV d'avant DEC-064 (lignes pleines à l'ancienne longueur) puis profil au maximum d'après.
			local function record(full: boolean): { [string]: any }
				local fields = RefonteSave.Defaults()
				local objectIds: { [string]: number } = { TBar = 11, Chair = 12, Rental = 13, Cafe = 14 }
				local upgrades: Refonte.UpgradeData = { o11 = { Look = 2 } }
				for _, row in ANNEX do
					local key = if UpgradeRules.FixtureIds[row.kind] then row.kind else `o{objectIds[row.kind]}`
					local lines = upgrades[key] or {}
					lines[row.line] = if full then #row.prices else row.before
					upgrades[key] = lines
				end
				fields.upgrades = upgrades
				fields.crew = {
					Tickets = {
						hired = true,
						paid = 123_450,
						traits = { Speed = if full then 11 else 5, Kindness = if full then 12 else 5, Extra = 3 },
					},
				}
				return RefonteSave.Encode(fields) :: any
			end
			for _, full in { false, true } do
				local encoded = record(full)
				local decoded, fixes = RefonteSave.Decode(encoded)
				Equal(
					#fixes,
					0,
					if full then "profil au maximum : aucune correction" else "profil d'avant : aucune correction"
				)
				local again = RefonteSave.Encode(decoded) :: any
				for key, lines in encoded.upgrades do
					for line, count in lines do
						Equal(again.upgrades[key][line], count, `{key}.{line} relu à l'identique`)
					end
				end
				Equal(decoded.crew.Tickets.traits.Kindness, if full then 12 else 5)
			end
			-- Une pastille d'avant reste valide : CheckStep propose la suivante, au prix de l'annexe.
			local ok, _, price, nextSteps = UpgradeRules.CheckStep({
				kind = "WelcomeSign",
				line = "Ads",
				current = 5,
				level = 1,
				stars = 0,
				discount = 0,
			})
			True(ok)
			Equal(price, 14720, "6e publicité : 147,20 €")
			Equal(nextSteps, 6)
		end)
	end)

	test("interface : pastilles jusqu'à 10, compteur « 12 / 20 » au-delà (Format.Steps)", function()
		Equal(Format.Steps(3, 5), "●●●○○")
		Equal(Format.Steps(0, 3), "○○○")
		Equal(Format.Steps(10, 10), "●●●●●●●●●●")
		Equal(Format.Steps(12, 20), "○ 12 / 20")
		Equal(Format.Steps(30, 30), "● 30 / 30", "ligne pleine")
		Equal(Format.Steps(99, 12), "● 12 / 12", "borné")
		Equal(Format.Steps(-2, 11), "○ 0 / 11")
		Equal(Format.Steps(0 / 0, 0 / 0), "")
		True(#Format.Steps(30, 30) < 16, "court : tient dans 120 px")
	end)
end
