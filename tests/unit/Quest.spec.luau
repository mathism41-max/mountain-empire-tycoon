--!strict
-- Quest.spec : quêtes du jour et de la semaine (lot G5, DEC-089, DEC-090, DEC-118) : jour et lundi UTC, tirage (une quête par difficulté, systèmes absents jamais tirés, QJ06 écartée), remise à zéro et récupération automatique, horloge qui recule ou dans le futur (QA G1 m2), reconnexion qui garde la progression, objectif 0 et drapeau illisible (QA G1 M3), prime rognée par le plafond des primes (QA G1 M2), achat remboursé (QA G1 M1), double récupération, repli sans coffres. Propriétaire : lead-luau-developer.
-- Règles PURES seulement (Utilities/QuestRules, LiveSave, XpRules, LiveChecks) : le service (Services/QuestService) se
-- vérifie en Play avec MET_Debug « QuestsOn », « QuestEvent », « QuestsRewind » (store de test).

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop)
local Features = require(ReplicatedStorage.Shared.Config.Features)
local LiveChecks = require(ReplicatedStorage.Shared.Utilities.LiveChecks)
local LiveSave = require(ReplicatedStorage.Shared.Utilities.LiveSave)
local Quest = require(ReplicatedStorage.Shared.Types.Quest)
local QuestRules = require(ReplicatedStorage.Shared.Utilities.QuestRules)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local StoryRules = require(ReplicatedStorage.Shared.Utilities.StoryRules)
local TestKit = require(script.Parent.TestKit)
local XpRules = require(ReplicatedStorage.Shared.Utilities.XpRules)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local DAY = 86_400
-- Jour 20 304 : un lundi ((20 304 - 4) est un multiple de 7 ; 1970-01-05 = jour 4 = lundi).
local MONDAY_DAY = 4 + 7 * 2_900
local MONDAY = MONDAY_DAY * DAY
local NOON = MONDAY + 12 * 3_600

local function zero(): number
	return 0
end

local function last(): number
	return 0.999
end

-- État de station où tout est possible (aucun système absent pour autant : Breakdowns / Races / Legends restent faux).
local function fullContext(tier: number?): QuestRules.QuestContext
	return {
		tier = tier or 1,
		refCentsPerMin = 6_000,
		partyStock = 5,
		slopes = 3,
		garage = true,
		cafe = true,
		rental = true,
		padsLeft = 10,
		upgradesLeft = 20,
		treehouse = true,
		groomerStepLeft = true,
		groomWidth = true,
		school = true,
		hotel = true,
		villageShop = true,
		villagePadsLeft = 10,
		summitBlocksLeft = 5,
		bigStepsLeft = 20,
		guide = true,
	}
end

-- Station du tout début : rien que le socle (ni garage, ni café, ni location).
local function bareContext(): QuestRules.QuestContext
	local ctx = fullContext(1)
	ctx.partyStock = 0
	ctx.slopes = 1
	ctx.garage = false
	ctx.cafe = false
	ctx.rental = false
	ctx.padsLeft = 0
	ctx.upgradesLeft = 0
	ctx.treehouse = false
	ctx.groomerStepLeft = false
	ctx.groomWidth = false
	ctx.school = false
	ctx.hotel = false
	ctx.villageShop = false
	ctx.villagePadsLeft = 0
	ctx.summitBlocksLeft = 0
	ctx.bigStepsLeft = 0
	ctx.guide = false
	return ctx
end

local function quest(id: string, target: number, progress: number, collected: boolean?): Quest.ActiveQuest
	return { id = id, target = target, progress = progress, collected = collected == true }
end

local function data(
	day: number,
	week: number,
	daily: { Quest.ActiveQuest },
	weekly: { Quest.ActiveQuest }
): Quest.QuestData
	return { day = day, week = week, daily = daily, weekly = weekly, flags = 0 }
end

return function(test: TestKit.TestFn)
	test("temps : minuit UTC et lundi 00:00 UTC (repris de Gemini, ancre Config/Quests.WeekAnchorDay)", function()
		Equal(QuestRules.DayOf(MONDAY - 1), MONDAY_DAY - 1, "dimanche 23:59:59")
		Equal(QuestRules.DayOf(MONDAY), MONDAY_DAY, "lundi 00:00:00")
		local week = QuestRules.WeekOf(MONDAY_DAY)
		Equal(QuestRules.WeekOf(MONDAY_DAY - 1), week - 1, "dimanche : semaine d'avant")
		Equal(QuestRules.WeekOf(MONDAY_DAY + 6), week, "dimanche suivant : même semaine")
		Equal(QuestRules.WeekOf(MONDAY_DAY + 7), week + 1, "lundi suivant : nouvelle semaine")
		Equal(QuestRules.NextDayAt(NOON), MONDAY + DAY)
		Equal(QuestRules.NextWeekAt(NOON), MONDAY + 7 * DAY)
		Equal(QuestRules.NextWeekAt(MONDAY - 1), MONDAY, "dimanche soir : remise à zéro lundi 00:00")
	end)

	test("tirage : une quête par difficulté, pas deux fois le même événement, objectif fixé au tirage", function()
		local daily = QuestRules.Draw("Daily", fullContext(1), zero)
		Equal(#daily, 3)
		Equal(daily[1].id, "QJ01", "Facile : 1re du catalogue")
		Equal(daily[1].target, 150, "objectif P1")
		Equal(daily[2].id, "QJ10", "Moyenne : SkierWelcomed déjà pris, liste stricte")
		Equal(daily[3].id, "QJ20", "Difficile : QJ19 écartée (même événement que QJ01)")
		Equal(daily[3].target, 180_000, "30 min × 60 €/min, arrondi à 10 €")
		local events: { [string]: boolean } = {}
		for _, q in daily do
			local def = QuestRules.Def(q.id)
			True(def ~= nil and not events[def.event], `{q.id} : événement unique`)
			if def then
				events[def.event] = true
			end
			Equal(q.progress, 0)
			Equal(q.collected, false)
		end
		local weekly = QuestRules.Draw("Weekly", fullContext(2), last)
		Equal(#weekly, 3)
		for index, q in weekly do
			local def = QuestRules.Def(q.id)
			True(def ~= nil and def.cadence == "Weekly", q.id)
			Equal(if def then def.difficulty else nil, Quest.DifficultyList[index])
		end
	end)

	test("tirage : jamais un système éteint ou absent au lancement, QJ06 écartée (M1), conditions lues", function()
		local banned: { [string]: boolean } =
			{ QJ06 = true, QJ17 = true, QJ18 = true, QJ25 = true, QH10 = true, QH15 = true }
		for tier = 1, Quest.TierCount do
			for step = 0, 49 do
				local r = step / 50
				for _, cadence in { "Daily", "Weekly" } do
					for _, q in
						QuestRules.Draw(cadence :: Quest.QuestCadence, fullContext(tier), function()
							return r
						end)
					do
						True(not banned[q.id], `{q.id} tirée au palier {tier}`)
						True(q.target >= 1, `{q.id} : objectif >= 1`)
					end
				end
			end
		end
		local hotel = QuestRules.Def("QJ26")
		True(hotel ~= nil)
		if hotel then
			local ctx = fullContext(3)
			True(QuestRules.Eligible(hotel, 40, ctx), "hôtel fini : QJ26 possible")
			ctx.hotel = false
			Equal(QuestRules.Eligible(hotel, 40, ctx), false, "sans hôtel : jamais")
			Equal(QuestRules.TargetFor(hotel, 1, 6_000), 0, "QJ26 pas tirée au palier P1")
		end
		-- Station du début : seulement des quêtes possibles (ni dameuse sans garage, ni chocolat sans café).
		for step = 0, 49 do
			local r = step / 50
			for _, q in
				QuestRules.Draw("Daily", bareContext(), function()
					return r
				end)
			do
				local def = QuestRules.Def(q.id)
				True(def ~= nil and def.requires == "Base", `{q.id} : socle`)
				True(
					def ~= nil and def.event ~= "GroomPassDone" and def.event ~= "ChocolateServed",
					`{q.id} : possible`
				)
			end
		end
		Equal(#QuestRules.Draw("Daily", bareContext(), zero), 3, "le socle suffit à 3 quêtes")
	end)

	test(
		"Config : quêtes allumées (coffres allumés, Config complète) ; repli encore provisoire ; QJ06 justifiée",
		function()
			-- 2026-12-11 : allumées par le créateur (revue de la carte des 6 heures, « OUI quêtes du jour au lancement »).
			Equal(Features.Quests, true, "drapeau allumé")
			Equal(Features.Chests, true, "récompenses par les coffres (pas le repli)")
			Equal(LiveChecks.Enabled("Quests"), true, table.concat(LiveChecks.Problems("Quests"), " ; "))
			Equal(#LiveChecks.Quests(nil, nil, true), 0, "coffres allumés : aucun problème")
			-- Coffres éteints : le repli (boost) reste provisoire, seul problème attendu.
			for _, problem in LiveChecks.Quests(nil, nil, false) do
				Equal(problem, "Provisional", `problème inattendu : {problem}`)
			end
			True(typeof(Quests.Disabled.QJ06) == "string" and Quests.Disabled.QJ06 ~= "", "QJ06 : raison")
			Equal(EconomyShop.Quests.FallbackProvisional, true, "repli : à valider par l'économie")
		end
	)

	test(
		"récompense : XP toujours, objet si coffres allumés, boost de repli sinon, jamais d'argent le jour",
		function()
			for _, cadence in { "Daily", "Weekly" } :: { Quest.QuestCadence } do
				for _, difficulty in Quest.DifficultyList do
					local spec = EconomyShop.Quests.Rewards[cadence][difficulty]
					local on = QuestRules.RewardFor(cadence, difficulty, true)
					local off = QuestRules.RewardFor(cadence, difficulty, false)
					Equal(on.xpShare, spec.xpShare)
					Equal(off.xpShare, spec.xpShare, "XP gardée sans coffres")
					Equal(on.shards, spec.shards)
					Equal(on.chest, spec.chest)
					Nil(on.boost)
					Equal(off.shards, 0)
					Nil(off.chest)
					local fallback = EconomyShop.Quests.ChestFallback[cadence][difficulty]
					Equal(off.boost, fallback.boost, `{cadence}/{difficulty} : repli`)
					Equal(off.boostCount, fallback.count)
					if cadence == "Daily" then
						Equal(on.refMinutes, 0, "DEC-090")
						Equal(off.refMinutes, 0, "DEC-090")
					end
				end
			end
		end
	)

	test(
		"QA G1 M2 : la prime de quête passe par le plafond des primes (BonusCap), comme les autres payeurs",
		function()
			local customer = 100_000 -- 1 000 € encaissés auprès des clients
			local cap = math.floor(StoryRules.BonusCap(customer, 0) / 1_000) * 1_000
			local cents, capped = QuestRules.QuestCents(5, 6_000, customer, 0)
			Equal(cents, 30_000, "5 min × 60 €/min")
			Equal(capped, false)
			True(cents <= cap)
			local nearCap = StoryRules.BonusCap(customer, 0) - 5_000
			local clipped, wasCapped = QuestRules.QuestCents(5, 6_000, customer, nearCap)
			Equal(wasCapped, true, "rognée")
			Equal(clipped, math.floor(StoryRules.BonusCap(customer, nearCap) / 1_000) * 1_000)
			True(clipped < 30_000)
			local none, full = QuestRules.QuestCents(5, 6_000, customer, StoryRules.BonusCap(customer, 0))
			Equal(none, 0, "plafond atteint : aucun argent")
			Equal(full, true)
			Equal((QuestRules.QuestCents(0, 6_000, customer, 0)), 0, "quête du jour : rien")
			Equal(QuestRules.RefCents(1_000_000, 2), 12_000, "revenu de référence borné à 60 € × niveau")
			Equal(QuestRules.RefCents(0, 5), 2_000, "plancher 20 €/min")
		end
	)

	test(
		"remise à zéro : réclamation AUTOMATIQUE des quêtes finies non récupérées, puis nouveau tirage",
		function()
			local week = QuestRules.WeekOf(MONDAY_DAY)
			local before = data(MONDAY_DAY, week, {
				quest("QJ01", 150, 150, false), -- finie, oubliée : versée
				quest("QJ10", 50, 20, false), -- pas finie : rien
				quest("QJ20", 180_000, 180_000, true), -- déjà récupérée : rien
			}, { quest("QH01", 1_800, 1_800, false) })
			-- Même jour : rien ne bouge.
			local same, samePayouts, d0, w0 = QuestRules.Advance(before, NOON, fullContext(1), zero)
			Equal(#samePayouts, 0)
			Equal(d0, false)
			Equal(w0, false)
			Equal(same.daily[1].progress, 150)
			-- Lendemain (mardi) : la quête du jour finie est versée, la semaine continue.
			local tuesday, payouts, newDay, newWeek = QuestRules.Advance(before, NOON + DAY, fullContext(1), zero)
			Equal(newDay, true)
			Equal(newWeek, false)
			Equal(#payouts, 1)
			Equal(payouts[1].quest.id, "QJ01")
			Equal(payouts[1].cadence, "Daily")
			Equal(payouts[1].difficulty, "Easy")
			Equal(payouts[1].slot, 1)
			Equal(tuesday.day, MONDAY_DAY + 1)
			Equal(#tuesday.daily, 3, "nouveau tirage")
			Equal(tuesday.daily[1].progress, 0)
			Equal(tuesday.weekly[1].progress, 1_800, "semaine gardée")
			Equal(before.daily[1].collected, false, "l'état d'origine n'est jamais modifié")
			-- Lundi suivant : la quête de la semaine finie est versée aussi.
			local nextMonday, weekPayouts, _, weekly =
				QuestRules.Advance(before, MONDAY + 7 * DAY + 60, fullContext(1), zero)
			Equal(weekly, true)
			local ids: { [string]: boolean } = {}
			for _, payout in weekPayouts do
				ids[payout.quest.id] = true
			end
			True(ids.QJ01 and ids.QH01, "jour et semaine versés")
			Equal(#weekPayouts, 2)
			Equal(nextMonday.week, week + 1)
			-- Une quête versée ne peut plus l'être : le nouvel état ne la contient plus.
			local again = select(2, QuestRules.Advance(nextMonday, MONDAY + 7 * DAY + 120, fullContext(1), zero))
			Equal(#again, 0, "pas de second versement")
		end
	)

	test(
		"QA G1 m2 : horloge qui recule -> aucune remise à zéro ; jour enregistré loin dans le futur -> nouveau tirage",
		function()
			local week = QuestRules.WeekOf(MONDAY_DAY)
			local saved = data(MONDAY_DAY, week, { quest("QJ01", 150, 40, false) }, {})
			local _, _, back = QuestRules.Advance(saved, NOON - DAY, fullContext(1), zero)
			Equal(back, false, "horloge d'un serveur en retard d'un jour : rien")
			local future = data(MONDAY_DAY + 30, week + 4, { quest("QJ01", 150, 150, false) }, {})
			local fixed, payouts, newDay, newWeek = QuestRules.Advance(future, NOON, fullContext(1), zero)
			Equal(newDay, true, "jour + 30 : périmé")
			Equal(newWeek, true)
			Equal(fixed.day, MONDAY_DAY)
			Equal(#payouts, 1, "la quête finie n'est pas perdue")
		end
	)

	test(
		"reconnexion : la progression sauvegardée (LiveSave, JSON) est gardée le même jour, sans nouveau tirage",
		function()
			local week = QuestRules.WeekOf(MONDAY_DAY)
			local fields = LiveSave.Defaults()
			fields.quests = data(MONDAY_DAY, week, {
				quest("QJ01", 150, 87, false),
				quest("QJ10", 50, 50, true),
			}, { quest("QH08", 600_000, 123_450, false) })
			local raw = HttpService:JSONDecode(HttpService:JSONEncode(LiveSave.Encode(fields)))
			local back, fixes = LiveSave.Decode(raw)
			Equal(#fixes, 0)
			local clean, cleanFixes = QuestRules.Sanitize(back.quests)
			Equal(cleanFixes, 0)
			local after, payouts, newDay, newWeek = QuestRules.Advance(clean, NOON + 3_600, fullContext(1), zero)
			Equal(newDay, false)
			Equal(newWeek, false)
			Equal(#payouts, 0)
			Equal(after.daily[1].progress, 87)
			Equal(after.daily[2].collected, true)
			Equal(after.weekly[1].progress, 123_450)
			local advanced = QuestRules.Progress(after, "SkierWelcomed", 13)
			True(advanced ~= nil)
			Equal(if advanced then advanced.daily[1].progress else nil, 100, "la progression continue")
		end
	)

	test(
		"QA G1 M3 : objectif 0, identifiant inconnu, mauvaise cadence, drapeau illisible -> jamais finie sans rien faire",
		function()
			local decoded = LiveSave.Decode({
				quests = {
					d = MONDAY_DAY,
					w = 1,
					f = 0,
					j = { { "QJ01", 0, 0, 0 }, { "QJ02", 30, 30, 7 }, { "QJ03", 10, 2, 0 } },
					h = { { "QH01", 0, 0, 0 } },
				},
			})
			Equal(#decoded.quests.daily, 2, "objectif 0 écarté au décodage")
			Equal(decoded.quests.daily[1].id, "QJ02")
			Equal(decoded.quests.daily[1].collected, true, "drapeau 7 : déjà récupérée")
			Equal(#decoded.quests.weekly, 0)
			local clean, fixes = QuestRules.Sanitize({
				day = MONDAY_DAY,
				week = 1,
				flags = 0,
				daily = {
					{ id = "QJ99", target = 5, progress = 5, collected = false }, -- inconnue
					{ id = "QH01", target = 5, progress = 5, collected = false }, -- semaine dans la liste du jour
					{ id = "QJ01", target = 0, progress = 0, collected = false }, -- objectif 0
					{ id = "QJ02", target = 10, progress = 99, collected = false }, -- bornée
				},
				weekly = {},
			})
			Equal(fixes, 3)
			Equal(#clean.daily, 1)
			Equal(clean.daily[1].progress, 10)
			local ok, refusal = QuestRules.Collect(data(MONDAY_DAY, 1, { quest("QJ01", 0, 0, false) }, {}), 1)
			Equal(ok, false)
			Equal(refusal, "NotReady", "objectif 0 : jamais récupérable")
		end
	)

	test("récupération : marquée avant versement, double récupération refusée, indices et refus", function()
		local state = data(MONDAY_DAY, 1, { quest("QJ01", 150, 150, false), quest("QJ10", 50, 3, false) }, {
			quest("QH01", 1_800, 1_800, false),
		})
		local ok, refusal, marked, q, def = QuestRules.Collect(state, 1)
		Equal(ok, true)
		Nil(refusal)
		Equal(if q then q.id else nil, "QJ01")
		Equal(if def then def.cadence else nil, "Daily")
		True(marked ~= nil and marked.daily[1].collected, "marquée")
		Equal(state.daily[1].collected, false, "copie : l'état d'origine n'a pas bougé")
		if marked then
			Equal(select(2, QuestRules.Collect(marked, 1)), "Owned", "double récupération refusée (Gemini)")
			local undone = QuestRules.Unmark(marked, 1)
			Equal(undone.daily[1].collected, false, "crédit refusé : récupérable de nouveau")
		end
		Equal(select(2, QuestRules.Collect(state, 2)), "NotReady")
		Equal(select(2, QuestRules.Collect(state, 3)), "Invalid", "indice vide")
		Equal(select(2, QuestRules.Collect(state, 7)), "Invalid")
		Equal(select(2, QuestRules.Collect(state, 0.5)), "Invalid")
		local okWeek, _, _, _, weekDef = QuestRules.Collect(state, 4)
		Equal(okWeek, true)
		Equal(if weekDef then weekDef.cadence else nil, "Weekly")
	end)

	test(
		"progression : seul l'événement de la quête, bornée, jamais après récupération, quêtes finies signalées",
		function()
			local state = data(MONDAY_DAY, 1, {
				quest("QJ01", 150, 140, false),
				quest("QJ02", 30, 0, false),
				quest("QJ19", 1_000, 1_000, true),
			}, { quest("QH01", 1_800, 10, false) })
			local out, finished = QuestRules.Progress(state, "SkierWelcomed", 25)
			True(out ~= nil)
			if out then
				Equal(out.daily[1].progress, 150, "bornée à l'objectif")
				Equal(out.daily[2].progress, 0, "autre événement")
				Equal(out.daily[3].progress, 1_000, "récupérée : inchangée")
				Equal(out.weekly[1].progress, 35, "la semaine avance aussi")
			end
			Equal(#finished, 1)
			Equal(finished[1], 1)
			Equal((QuestRules.Progress(state, "RaceFinished", 1)), nil, "rien à faire avancer")
			Equal((QuestRules.Progress(state, "SkierWelcomed", 0)), nil, "montant 0 ignoré")
			Equal((QuestRules.Progress(state, "SkierWelcomed", 0 / 0)), nil, "NaN ignoré")
		end
	)

	test(
		"QA G1 M1 : un achat remboursé ne compte pas (règle du record), un achat jamais remboursé compte",
		function()
			local records = XpRules.NewRecords()
			local key = XpRules.StepKey("Cafe", 1, "Speed")
			local fresh = 0
			-- 1. Achat d'une pastille sur la buvette : record 0 -> 1, l'achat compte.
			local before = fresh
			fresh += XpRules.RecordSteps(records, key, 1)
			True(QuestRules.CountsPurchase(true, before, fresh), "1er achat : compte")
			-- 2. Démolition remboursée à 100 % puis reconstruction : la pastille est rachetée, le record ne bouge pas.
			before = fresh
			fresh += XpRules.RecordSteps(records, key, 1)
			Equal(QuestRules.CountsPurchase(true, before, fresh), false, "racheté après démolition : ne compte pas")
			-- 3. Pastille suivante, jamais achetée : compte.
			before = fresh
			fresh += XpRules.RecordSteps(records, key, 2)
			True(QuestRules.CountsPurchase(true, before, fresh), "nouvelle pastille : compte")
			-- 4. Installation fixe (jamais remboursée) : compte toujours.
			True(QuestRules.CountsPurchase(false, fresh, fresh), "non remboursable : compte")
		end
	)

	test("QA achat m-B : coffres de quête non reçus (réserve pleine) relayés à l'interface", function()
		-- Récupération à la main refusée "Full" : genre du coffre de la quête, rien donné.
		local full =
			QuestRules.ChestsRefusedFrom({ action = "QuestCollect", ok = false, error = "Full", quest = "QH01" })
		True(full ~= nil)
		local f = full :: Quest.ChestsRefused
		Equal(f.reason, "Full")
		Equal(f.quest, "QH01")
		Equal(f.chest, EconomyShop.Quests.Rewards.Weekly.Easy.chest, "coffre de la quête QH01 (semaine, Facile)")
		Equal(f.count, 1)
		-- Quête inconnue : refus relayé quand même, sans genre.
		local unknown = QuestRules.ChestsRefusedFrom({ action = "QuestCollect", ok = false, error = "Full" })
		Equal((unknown :: Quest.ChestsRefused).reason, "Full")
		Nil((unknown :: Quest.ChestsRefused).chest)
		-- Récupération automatique : coffres perdus.
		local lost =
			QuestRules.ChestsRefusedFrom({ kind = "QuestsCollected", count = 3, cents = 0, chests = 1, chestsLost = 2 })
		Equal((lost :: Quest.ChestsRefused).reason, "Lost")
		Equal((lost :: Quest.ChestsRefused).count, 2)
		-- Rien à dire : autres refus, succès, notice sans perte, charges illisibles.
		Nil(QuestRules.ChestsRefusedFrom({ action = "QuestCollect", ok = false, error = "Cap", quest = "QH01" }))
		Nil(QuestRules.ChestsRefusedFrom({ action = "QuestCollect", ok = true, quest = "QH01" }))
		Nil(QuestRules.ChestsRefusedFrom({ action = "ChestBuy", ok = false, error = "Full" }))
		Nil(QuestRules.ChestsRefusedFrom({ kind = "QuestsCollected", count = 1, chests = 1 }))
		Nil(QuestRules.ChestsRefusedFrom({ kind = "QuestsCollected", chestsLost = 0 / 0 }))
		Nil(QuestRules.ChestsRefusedFrom({ kind = "QuestsCollected", chestsLost = math.huge }))
		Nil(QuestRules.ChestsRefusedFrom("Full"))
		Nil(QuestRules.ChestsRefusedFrom(nil))
	end)

	test(
		"attribut Quests : id:objectif:progression:récupérée, grands nombres sans notation exponentielle",
		function()
			local state = data(
				MONDAY_DAY,
				1,
				{ quest("QJ01", 150, 12, false) },
				{ quest("QH11", 9_999_999_999, 1, true) }
			)
			local text = QuestRules.Attribute(state)
			Equal(text, "QJ01:150:12:0,QH11:9999999999:1:1")
			local parsed = QuestRules.ParseAttribute(text)
			Equal(#parsed, 2)
			Equal(parsed[2].target, 9_999_999_999)
			Equal(parsed[2].collected, true)
			Equal(#QuestRules.ParseAttribute("QJ01:1:1:x,bad"), 0, "entrées illisibles ignorées")
			Equal(QuestRules.IsOpen(1, 99_999), false, "chapitre 1 pas fini : fermé")
			Equal(QuestRules.IsOpen(2, Quests.OpenAfterSeconds - 1), false)
			Equal(QuestRules.IsOpen(2, Quests.OpenAfterSeconds), true)
		end
	)
end
