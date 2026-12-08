--!strict
-- Story.spec : tests de l'histoire côté serveur (Config/Story, Utilities/StoryRules) : états des missions du chapitre 1, repli de la 1.3 à 5 minutes, accusé forgé ou prématuré, rattrapage silencieux, trouvailles d'Émile (anti-malchance, plafonds des 25 premières minutes et D11), sauvegarde et attributs. Propriétaire : lead-luau-developer.
-- Références : GDD v1.4 §11.3 à §11.6, DEC-031, DEC-032, docs/narrative/CHAPITRE_01_HERITAGE.md §3, §5.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local HeritageTypes = require(ReplicatedStorage.Shared.Types.Heritage)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local Story = require(ReplicatedStorage.Shared.Config.Story)
local StoryRules = require(ReplicatedStorage.Shared.Utilities.StoryRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local FINDS = Economy.StoryFinds
local CLEARED = HeritageTypes.CLEARED

local function input(
	objectives: { [string]: number }?,
	heritage: HeritageTypes.SavedStates?,
	done: { [string]: number }?
): StoryRules.EvalInput
	local story = StoryRules.Empty()
	for id, at in done or {} do
		story.done[id] = at
	end
	return { story = story, objectives = objectives or {}, heritage = heritage or {}, now = NOW }
end

local M1_OBJECTIVES = { TraceSlope = NOW - 900, OpenStation = NOW - 800, BuildRental = NOW - 700 }

local function findInput(overrides: { [string]: any }): StoryRules.FindInput
	local base: { [string]: any } = {
		roll = 0,
		pity = 0,
		revenueCents = 1_000,
		openSeconds = 3_600,
		customerEarned = 1_000_000,
		bonusEarned = 0,
	}
	for key, value in overrides do
		base[key] = value
	end
	return base :: any
end

return function(test: TestKit.TestFn)
	-- ===== Configuration =====

	test("Config : valeurs du GDD v1.4 §11 (trouvailles, repli de la Lueur)", function()
		Equal(FINDS.Chance, 0.5)
		Equal(FINDS.PityAfterMisses, 1)
		Equal(FINDS.RevenueMinutes, 2)
		Equal(FINDS.RevenueWindowSeconds, 300)
		Equal(FINDS.RoundCents, 50)
		Equal(FINDS.MinCents, 100)
		Equal(FINDS.EarlyOpenSeconds, 1_500, "25 minutes de station ouverte")
		Equal(FINDS.EarlyCapCents, 500, "5 €")
		Equal(FINDS.MaxBonusShare, 0.35, "D11")
		Equal(Economy.Story.Ch1GlowFallbackSeconds, 300)
		Equal(Story.CurrentChapter, 7, "chapitres 2 à 7 branchés (StoryChapters.spec)")
		Equal(#Story.Chapters, Story.CurrentChapter)
		Equal(#Story.Order, 33, "4 missions du chapitre 1 + 29 des chapitres 2 à 7")
		Equal(Story.Missions.Ch01MS.secret, true)
		Equal(StoryRules.SouvenirId(1), "PassNo1")
		Nil(StoryRules.SouvenirId(#Story.Souvenirs + 1))
		-- "StoryFind" : compté comme gagné (garde par minute) et comme prime (D11), jamais créditable de l'extérieur.
		True(EconomyRules.CountsAsEarned("StoryFind"))
		True(EconomyRules.CountsAsBonus("StoryFind"))
		True(EconomyRules.CountsAsBonus("Objective"))
		Equal(EconomyRules.CountsAsBonus("Customer"), false)
		Equal(EconomyRules.IsPublicCreditReason("StoryFind"), false)
	end)

	-- ===== Missions =====

	test("états : 1.1 ouverte au départ ; 1.2 et 1.S après 1.1 ; 1.3 après 1.2", function()
		local start = StoryRules.States(input())
		Equal(start.Ch01M1, "Open")
		Equal(start.Ch01M2, "Locked")
		Equal(start.Ch01M3, "Locked")
		Equal(start.Ch01MS, "Locked", "secrète : verrouillée avant 1.1")
		local afterM1 = StoryRules.States(input(nil, nil, { Ch01M1 = NOW }))
		Equal(afterM1.Ch01M1, "Done")
		Equal(afterM1.Ch01M2, "Open")
		Equal(afterM1.Ch01MS, "Open")
		Equal(afterM1.Ch01M3, "Locked")
		local afterM2 = StoryRules.States(input(nil, nil, { Ch01M1 = NOW, Ch01M2 = NOW }))
		Equal(afterM2.Ch01M3, "Open")
	end)

	test("réussites : 1.1 sur ses 3 objectifs, 1.2 sur les siens, 1.S sur les 3 vieux panneaux dégagés", function()
		Nil(StoryRules.NextCompletion(input({ TraceSlope = NOW, OpenStation = NOW })), "2 objectifs sur 3")
		Equal(StoryRules.NextCompletion(input(M1_OBJECTIVES)), "Ch01M1")
		local signs = { OldSignGreen = CLEARED, OldSignBlue = CLEARED, OldSignRed = CLEARED }
		Nil(StoryRules.NextCompletion(input(nil, signs)), "1.S verrouillée avant 1.1 : rien")
		Equal(StoryRules.NextCompletion(input(nil, signs, { Ch01M1 = NOW })), "Ch01MS")
		Nil(
			StoryRules.NextCompletion(input(nil, { OldSignGreen = CLEARED, OldSignBlue = CLEARED }, { Ch01M1 = NOW })),
			"2 panneaux sur 3"
		)
		local m2 = { BuildCafe = NOW, Star1 = NOW, UpgradeLift = NOW }
		Equal(StoryRules.NextCompletion(input(m2, nil, { Ch01M1 = NOW })), "Ch01M2")
		Equal(StoryRules.ConditionsMet(input(), "Ch01M3"), false, "1.3 : seulement par l'accusé")
	end)

	test("repli de la 1.3 (E3) : 300 s après Star1 sans UpgradeLift, 1.1 réussie", function()
		local done = { Ch01M1 = NOW - 1_000 }
		Equal(StoryRules.MissionState(input({ Star1 = NOW - 299 }, nil, done), "Ch01M3"), "Locked", "299 s")
		Equal(StoryRules.MissionState(input({ Star1 = NOW - 300 }, nil, done), "Ch01M3"), "Open", "300 s")
		Equal(
			StoryRules.MissionState(input({ Star1 = NOW - 900, UpgradeLift = NOW - 10 }, nil, done), "Ch01M3"),
			"Locked",
			"téléski amélioré : la 1.3 attend la 1.2"
		)
		Equal(StoryRules.MissionState(input({ Star1 = NOW - 900 }), "Ch01M3"), "Locked", "1.1 pas encore réussie")
	end)

	test("accusé « FirstGlow » : forgé ou en avance = sans effet ; 1.3 ouverte = réussie", function()
		Nil(StoryRules.AckTarget(input(), "FirstGlow"), "1.3 verrouillée")
		Nil(StoryRules.AckTarget(input(nil, nil, { Ch01M1 = NOW }), "FirstGlow"), "après 1.1 seulement")
		local open = input(nil, nil, { Ch01M1 = NOW, Ch01M2 = NOW })
		Equal(StoryRules.AckTarget(open, "FirstGlow"), "Ch01M3")
		Nil(StoryRules.AckTarget(open, "Arrival"), "autre cinématique")
		Nil(StoryRules.AckTarget(open, 42))
		Nil(StoryRules.AckTarget(open, nil))
		Nil(
			StoryRules.AckTarget(input(nil, nil, { Ch01M1 = NOW, Ch01M2 = NOW, Ch01M3 = NOW }), "FirstGlow"),
			"déjà réussie"
		)
		Equal(StoryRules.AckTarget(input({ Star1 = NOW - 400 }, nil, { Ch01M1 = NOW }), "FirstGlow"), "Ch01M3", "repli")
	end)

	test("rattrapage au chargement (DEC-030) : missions remplies cochées en silence, aucune trouvaille", function()
		local all = {
			TraceSlope = NOW,
			OpenStation = NOW,
			BuildRental = NOW,
			BuildCafe = NOW,
			Star1 = NOW,
			UpgradeLift = NOW,
		}
		local signs = { OldSignGreen = CLEARED, OldSignBlue = CLEARED, OldSignRed = CLEARED }
		local state = input(all, signs)
		local caught = StoryRules.CatchUp(state)
		Equal(table.concat(caught, ","), "Ch01M1,Ch01M2,Ch01MS")
		Nil(state.story.done.Ch01M3, "la Lueur attend l'accusé")
		Nil(next(state.story.finds), "aucune trouvaille")
		Equal(state.story.pity, 0)
		Equal(#StoryRules.CatchUp(state), 0, "idempotent")
	end)

	-- ===== Trouvailles =====

	test("revenu récent et plafond D11 (arithmétique entière)", function()
		Equal(StoryRules.RecentRevenue(3_000, 300), 1_200, "2 minutes de la moyenne")
		Equal(StoryRules.RecentRevenue(3_000, 0), 0, "fenêtre vide (reconnexion)")
		Equal(StoryRules.RecentRevenue(-5, 300), 0)
		Equal(StoryRules.BonusCap(0, 0), 0)
		Equal(StoryRules.BonusCap(6_500, 0), 3_500)
		Equal(StoryRules.BonusCap(6_500, 3_500), 0, "déjà à 35 %")
		local random = Random.new(11)
		for _ = 1, 500 do
			local customer = random:NextInteger(0, 5_000_000)
			local bonus = random:NextInteger(0, 3_000_000)
			local cap = StoryRules.BonusCap(customer, bonus)
			True(cap >= 0)
			if cap > 0 then
				True(10_000 * (bonus + cap) <= 3_500 * (customer + bonus + cap), "jamais au-dessus de 35 %")
				True(10_000 * (bonus + cap + 1) > 3_500 * (customer + bonus + cap + 1), "plus grand montant")
			end
		end
	end)

	test("tirage : sans argent (roll), anti-malchance, arrondi, plafonds early / share, souvenir sous 1 €", function()
		local miss = StoryRules.DrawFind(findInput({ roll = 0.7 }))
		Equal(miss.money, false)
		Equal(miss.pityAfter, 1)
		Equal(miss.capped, "roll")
		local pity = StoryRules.DrawFind(findInput({ roll = 0.99, pity = 1, revenueCents = 1_234 }))
		Equal(pity.money, true, "après une mission sans argent : argent")
		Equal(pity.cents, 1_200, "arrondi à 0,50 € en dessous")
		Equal(pity.pityAfter, 0)
		local early = StoryRules.DrawFind(findInput({ openSeconds = 1_499, revenueCents = 2_000 }))
		Equal(early.cents, 500, "5 € avant 25 minutes")
		Equal(early.capped, "early")
		Equal(StoryRules.DrawFind(findInput({ openSeconds = 1_500, revenueCents = 2_000 })).cents, 2_000)
		local share = StoryRules.DrawFind(findInput({ customerEarned = 1_000, bonusEarned = 500 }))
		Equal(share.money, false, "plafond D11 sous 1 € : souvenir")
		Equal(share.capped, "share")
		Equal(share.pityAfter, 1)
		local small = StoryRules.DrawFind(findInput({ revenueCents = 80 }))
		Equal(small.money, false)
		Equal(small.capped, "min")
		local pityCapped = StoryRules.DrawFind(findInput({ roll = 0.9, pity = Limits.SchemaMaxPity }))
		Equal(pityCapped.money, true)
		local overflow = StoryRules.DrawFind(findInput({ roll = 0.9, pity = 0, revenueCents = 0 }))
		True(overflow.pityAfter <= Limits.SchemaMaxPity)
	end)

	test(
		"1 000 missions (graine fixe) : jamais 2 sans argent de suite hors plafonds, 60-73 % d'argent, ≤ 35 %",
		function()
			local random = Random.new(2026)
			local pity = 0
			local customer, bonus = 0, 0
			local openSeconds = 0
			local moneyCount, draws = 0, 0
			local previousRollMiss = false
			for _ = 1, 1_000 do
				-- Entre deux missions : 4 à 12 minutes de station ouverte, 5 à 15 € par minute de clients.
				local minutes = random:NextInteger(4, 12)
				local perMinute = random:NextInteger(500, 1_500)
				openSeconds += minutes * 60
				customer += minutes * perMinute
				local draw = StoryRules.DrawFind({
					roll = random:NextNumber(),
					pity = pity,
					revenueCents = perMinute * 2,
					openSeconds = openSeconds,
					customerEarned = customer,
					bonusEarned = bonus,
				})
				draws += 1
				if draw.money then
					moneyCount += 1
					bonus += draw.cents
					True(draw.cents % FINDS.RoundCents == 0, "arrondi à 0,50 €")
					True(draw.cents >= FINDS.MinCents)
					if openSeconds < FINDS.EarlyOpenSeconds then
						True(draw.cents <= FINDS.EarlyCapCents, "≤ 5 € avant 25 minutes")
					end
					previousRollMiss = false
				else
					if draw.capped == "roll" then
						True(not previousRollMiss, "deux missions de suite sans argent par le tirage")
						previousRollMiss = true
					else
						previousRollMiss = false
					end
				end
				pity = draw.pityAfter
				True(10_000 * bonus <= 3_500 * (customer + bonus), "part des primes ≤ 35 %")
			end
			local share = moneyCount / draws
			True(share >= 0.60 and share <= 0.73, `part de trouvailles d'argent {share}`)
		end
	)

	test("début de partie : station ouverte moins de 25 minutes -> au plus 5 € par trouvaille", function()
		local random = Random.new(7)
		for _ = 1, 200 do
			local draw = StoryRules.DrawFind({
				roll = random:NextNumber(),
				pity = random:NextInteger(0, 2),
				revenueCents = random:NextInteger(0, 20_000),
				openSeconds = random:NextInteger(0, FINDS.EarlyOpenSeconds - 1),
				customerEarned = 500_000,
				bonusEarned = 0,
			})
			True(draw.cents <= FINDS.EarlyCapCents)
		end
	end)

	-- ===== Sauvegarde et attributs =====

	test(
		"assainissement : trouvaille sans mission réussie écartée, bornes, missions inconnues conservées",
		function()
			local data, invalid = StoryRules.Sanitize({
				d = { Ch01M1 = NOW - 10, Ch09M1 = NOW - 5, ["bad key"] = 1, Ch01M2 = "x" },
				f = { Ch01M1 = { 450, 0, NOW - 10 }, Ch01M2 = { 100, 0, NOW }, Ch09M1 = { 0, 2, NOW - 5 } },
				p = 99,
				n = 3,
			})
			Equal(data.done.Ch01M1, NOW - 10)
			Equal(data.done.Ch09M1, NOW - 5, "chapitre inconnu conservé")
			Nil(data.done.Ch01M2)
			Equal(data.finds.Ch01M1.cents, 450)
			Nil(data.finds.Ch01M2, "mission non réussie : trouvaille écartée")
			Equal(data.finds.Ch09M1.souvenir, 2)
			Equal(data.pity, Limits.SchemaMaxPity, "borné")
			Equal(data.souvenirs, 3)
			Equal(invalid, 4)
			Equal(select(2, StoryRules.Sanitize("bad")), 1)
			local again = StoryRules.Sanitize(StoryRules.Encode(data))
			Equal(again.done.Ch01M1, NOW - 10)
			Equal(again.finds.Ch01M1.cents, 450)
			Equal(again.pity, data.pity)
		end
	)

	test("attributs : missions (ordre de la Config, lecture méfiante) et trouvailles", function()
		local text = StoryRules.MissionsAttribute({ Ch01M1 = "Done", Ch01M2 = "Open", Ch01MS = "Open" })
		Equal(string.sub(text, 1, 49), "Ch01M1=Done,Ch01M2=Open,Ch01M3=Locked,Ch01MS=Open")
		True(#text < 1_024, "lu par ParseMissionsAttribute (1 024 caractères au plus)")
		local parsed = StoryRules.ParseMissionsAttribute(text)
		Equal(parsed.Ch01M2, "Open")
		Equal(StoryRules.ParseMissionsAttribute("Ch01M1=Won,Zz=Open").Ch01M1, "Locked")
		Equal(StoryRules.ParseMissionsAttribute(nil).Ch01M3, "Locked")
		local story = StoryRules.Empty()
		story.done.Ch01M1 = NOW
		story.done.Ch01MS = NOW
		story.finds.Ch01M1 = { cents = 450, souvenir = 0, at = NOW }
		story.finds.Ch01MS = { cents = 0, souvenir = 1, at = NOW }
		Equal(StoryRules.FindsAttribute(story), "Ch01M1=m450,Ch01MS=s1")
	end)
end
