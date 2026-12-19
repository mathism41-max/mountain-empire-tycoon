--!strict
-- ObjectivesBook.spec : menu Objectifs en chapitres et chiffres de Ma station (maquettes validées par le créateur le
-- 2026-12-17) : Config contrôlée (objectifs connus, sans doublon, 3 à 5 par chapitre, repères sauvegardables), un seul
-- chapitre à la fois, lignes faites / en cours / « ? », objectif en attente jamais « en cours », réclamation (chapitre en
-- cours seulement, fini, une seule fois), repère jamais compté comme objectif, attribut ChaptersClaimed lu avec
-- méfiance, argent en minutes de recette en direct rogné par le plafond des primes, « Y aller » après 1 min, chiffres
-- de Ma station un par un, drapeau allumé (parties neuves). Propriétaire : lead-luau-developer.
-- Règles PURES seulement : le service (Services/ObjectivesBookService, ObjectiveService.ClaimChapter) se vérifie en
-- Play avec MET_Debug « ObjectivesBook true ».

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomyRules = require(Shared.Utilities.EconomyRules)
local Features = require(Shared.Config.Features)
local ObjectivesBook = require(Shared.Config.ObjectivesBook)
local ObjectivesBookRules = require(Shared.Utilities.ObjectivesBookRules)
local StartGoalsRules = require(Shared.Utilities.StartGoalsRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000

-- Ensemble des objectifs réussis contenant tout le chapitre `index`.
local function withChapter(completed: { [string]: number }, index: number): { [string]: number }
	local spec = ObjectivesBookRules.Chapter(index)
	assert(spec, "chapitre absent")
	for _, id in spec.objectives do
		completed[id] = NOW
	end
	return completed
end

return function(test: TestKit.TestFn)
	test("Config : allumée (parties neuves, FeatureGate), provisoire, sans erreur", function()
		Equal(Features.ObjectivesBook, true, "allumée le 2026-12-19")
		Equal(ObjectivesBook.Provisional, true, "valeurs à valider")
		local errors = ObjectivesBookRules.Check()
		Equal(#errors, 0, table.concat(errors, " ; "))
		Equal(
			table.concat(ObjectivesBook.Chapters[1].objectives, ","),
			table.concat(StartGoalsRules.Ids, ","),
			"chapitre 1 : les 3 objectifs jusqu'à Léa"
		)
		True(ObjectivesBookRules.Count() <= ObjectivesBookRules.MaxChapters)
	end)

	test("un seul chapitre à la fois : le premier non réclamé", function()
		local completed: { [string]: number } = {}
		Equal(ObjectivesBookRules.Current(completed), 1)
		withChapter(completed, 1)
		Equal(ObjectivesBookRules.Current(completed), 1, "fini mais pas réclamé : on reste au 1")
		completed[ObjectivesBookRules.MarkerId(1)] = NOW
		Equal(ObjectivesBookRules.Current(completed), 2)
		for index = 1, ObjectivesBookRules.Count() do
			completed[ObjectivesBookRules.MarkerId(index)] = NOW
		end
		Nil(ObjectivesBookRules.Current(completed), "tous réclamés")
		Equal(ObjectivesBookRules.Current(nil), 1)
	end)

	test("lignes : faites, UNE en cours, les autres « ? » ; objectif en attente jamais en cours", function()
		local lines = ObjectivesBookRules.Lines(1, {})
		Equal(#lines, 3)
		Equal(lines[1].state, "Now")
		Equal(lines[2].state, "Hidden")
		Equal(lines[3].state, "Hidden")
		lines = ObjectivesBookRules.Lines(1, { LoopCarry4 = NOW })
		Equal(lines[1].state, "Done")
		Equal(lines[2].state, "Now")
		Equal(lines[3].state, "Hidden")
		-- Ordre libre : un objectif plus loin réussi reste « fait ».
		lines = ObjectivesBookRules.Lines(1, { LoopLea = NOW })
		Equal(lines[1].state, "Now")
		Equal(lines[3].state, "Done")
		-- Chapitre 2 : UpgradeLift en attente d'un palier (ObjectiveGate) ne devient jamais « en cours ».
		local spec = ObjectivesBookRules.Chapter(2)
		assert(spec)
		local done: { [string]: number } = {}
		for _, id in spec.objectives do
			if id ~= "UpgradeLift" then
				done[id] = NOW
			end
		end
		lines = ObjectivesBookRules.Lines(2, done, { UpgradeLift = true })
		for _, line in lines do
			if line.id == "UpgradeLift" then
				Equal(line.state, "Hidden")
			end
		end
		Equal(#ObjectivesBookRules.Lines(99, {}), 0, "chapitre inconnu : aucune ligne")
	end)

	test("réclamation : chapitre en cours, fini, une seule fois ; numéros hors format refusés", function()
		local completed: { [string]: number } = {}
		Equal(select(2, ObjectivesBookRules.CanClaim(completed, 1)), "NotFinished")
		withChapter(completed, 2)
		Equal(select(2, ObjectivesBookRules.CanClaim(completed, 2)), "NotCurrent", "pas avant le chapitre 1")
		withChapter(completed, 1)
		Equal(ObjectivesBookRules.CanClaim(completed, 1), true)
		completed[ObjectivesBookRules.MarkerId(1)] = NOW
		Equal(select(2, ObjectivesBookRules.CanClaim(completed, 1)), "AlreadyClaimed")
		Equal(ObjectivesBookRules.CanClaim(completed, 2), true, "le 2 devient le chapitre en cours")
		for _, bad in { 0, -1, 1.5, 0 / 0, math.huge, 99, "1", nil :: any } do
			Equal(select(2, ObjectivesBookRules.CanClaim(completed, bad)), "Unknown", `numéro {tostring(bad)}`)
		end
	end)

	test("repère de réclamation : jamais compté comme objectif", function()
		local completed = withChapter({}, 1)
		local before = EconomyRules.CompletedCount(completed)
		local list = EconomyRules.CompletedList(completed)
		completed[ObjectivesBookRules.MarkerId(1)] = NOW
		Equal(EconomyRules.CompletedCount(completed), before)
		Equal(EconomyRules.CompletedList(completed), list)
		Nil(EconomyRules.GetObjective(ObjectivesBookRules.MarkerId(1)))
	end)

	test("attribut ChaptersClaimed : « 1,2 », lecture méfiante", function()
		local completed: { [string]: number } = {}
		Equal(ObjectivesBookRules.ClaimedAttribute(completed), "")
		completed[ObjectivesBookRules.MarkerId(2)] = NOW
		completed[ObjectivesBookRules.MarkerId(1)] = NOW
		Equal(ObjectivesBookRules.ClaimedAttribute(completed), "1,2")
		local parsed = ObjectivesBookRules.ParseClaimed("1,2")
		True(parsed[1] and parsed[2])
		Equal(ObjectivesBookRules.CurrentFromClaimed(parsed), 3)
		local junk = ObjectivesBookRules.ParseClaimed("0,99,abc,1.5,-3")
		Nil(next(junk), "aucun numéro valide")
		Nil(next(ObjectivesBookRules.ParseClaimed(nil)))
		Nil(next(ObjectivesBookRules.ParseClaimed(string.rep("1,", 100))), "texte trop long ignoré")
	end)

	test("argent : minutes de recette en direct, arrondi à 10 €, plafond des primes, jamais négatif", function()
		Equal(ObjectivesBookRules.LiveIncome(nil, 2), nil)
		Equal(ObjectivesBookRules.LiveIncome(0 / 0, 2), nil)
		Equal(ObjectivesBookRules.LiveIncome(-5, 2), nil)
		Equal(ObjectivesBookRules.LiveIncome(1_000, 3), 3_000)
		Equal(ObjectivesBookRules.LiveIncome(1_000, 0.5), 1_000, "facteur < 1 ignoré")
		Equal(ObjectivesBookRules.LiveIncome(1_000, 0 / 0), 1_000)
		-- Recette énorme, primes déjà au plafond : rien (le chapitre se réclame quand même pour le coffre).
		local capped = ObjectivesBookRules.ChapterCents(1, 600_000, nil, 0, 0)
		Equal(capped, 0, "aucune recette des clients : plafond à 0")
		-- Minutes du chapitre × 6 000 c/min, sous le plafond (beaucoup de recette des clients).
		local cents, wasCapped = ObjectivesBookRules.ChapterCents(1, 6_000, nil, 100_000_000, 0)
		Equal(cents, ObjectivesBook.Chapters[1].rewardMinutes * 6_000)
		Equal(wasCapped, false)
		-- Repli : la référence sauvegardée du hors ligne si la recette en direct est inconnue (ChestRules.PriceIncome).
		Equal(
			(ObjectivesBookRules.ChapterCents(1, nil, 6_000, 100_000_000, 0)),
			ObjectivesBook.Chapters[1].rewardMinutes * 6_000
		)
		Equal((ObjectivesBookRules.ChapterCents(1, nil, nil, 100_000_000, 0)), 0, "aucune recette connue")
		Equal((ObjectivesBookRules.ChapterCents(42, 6_000, nil, 100_000_000, 0)), 0, "chapitre inconnu")
		Equal(ObjectivesBookRules.DailyMinutes("Easy"), ObjectivesBook.DailyRewardMinutes.Easy)
		Equal(ObjectivesBookRules.DailyMinutes("Hard"), ObjectivesBook.DailyRewardMinutes.Hard)
		Equal(ObjectivesBookRules.DailyMinutes("Nope"), 0)
	end)

	test("« Y aller » après 1 min sans progrès ; Ma station révèle un chiffre à la fois", function()
		local after = ObjectivesBook.NudgeAfterSeconds
		Equal(ObjectivesBookRules.NudgeVisible(NOW, NOW), false)
		Equal(ObjectivesBookRules.NudgeVisible(NOW + after - 1, NOW), false)
		Equal(ObjectivesBookRules.NudgeVisible(NOW + after, NOW), true)
		Equal(ObjectivesBookRules.NudgeVisible(nil :: any, NOW), false)
		local s0 = ObjectivesBookRules.StatsShown(0)
		True(s0.income and not s0.perMinute and not s0.total, "au début : €/s seulement")
		local s1 = ObjectivesBookRules.StatsShown(ObjectivesBook.PerMinuteAfterSkiers)
		True(s1.perMinute and not s1.total, "puis skieurs/min")
		local s2 = ObjectivesBookRules.StatsShown(ObjectivesBook.TotalAfterSkiers)
		True(s2.perMinute and s2.total, "puis le total")
		local bad = ObjectivesBookRules.StatsShown(0 / 0)
		True(not bad.perMinute and not bad.total)
	end)
end
