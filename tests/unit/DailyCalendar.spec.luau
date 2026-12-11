--!strict
-- DailyCalendar.spec : DEC-146 (créateur, 2026-12-11 ; docs/design/CALENDRIER_SEMAINES.md v2.0, variante A) : contenu des cadeaux 1 à 14 (Config/EconomyProgression.Daily.FirstWeek, SecondWeek), semaine générée qui boucle (Daily.Days), aucun boost au-delà de ×5, chocolats bornés, versement unique (DailyOpenRules), migration (le joueur garde son numéro de cadeau = streak), présentation d'un cadeau à plusieurs éléments (UI/DailyGiftRules). Propriétaire : lead-luau-developer.
-- DEC-147 (2026-12-11) : attendus basculés sur la v3 (CALENDRIER_SEMAINES v3.0, chien Mythique) ; cosmétiques :
-- tests/unit/SteveLegacy.spec.
-- Écrite le 2026-12-11, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua` et `rojo build`
-- seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Shared = ReplicatedStorage.Shared
local Chest = require(Shared.Types.Chest)
local ChestOpenRules = require(Shared.Utilities.ChestOpenRules)
local CollectionSave = require(Shared.Utilities.CollectionSave)
local DailyOpenRules = require(Shared.Utilities.DailyOpenRules)
local DailyRules = require(Shared.Utilities.DailyRules)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local EconomyRenown = require(Shared.Config.EconomyRenown)
local EconomyShop = require(Shared.Config.EconomyShop)
local PotionRules = require(Shared.Utilities.PotionRules)
local Refonte = require(Shared.Types.Refonte)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local DAILY = EconomyProgression.Daily
local COOLDOWN = DAILY.CooldownSeconds

-- Attendu, cadeau par cadeau (CALENDRIER_SEMAINES v3.0 §1 ; economy_calendar_weeks_sim.variant_v3, DEC-147) :
-- m = minutes de recette, floor = plancher (centimes), party = Fête (s), open = Fête lancée à l'ouverture,
-- chests = coffres gagnés (dans l'ordre), boost = boost gagné, cocoa = chocolats de chance.
type Expected = {
	m: number?,
	floor: number?,
	party: number?,
	open: boolean?,
	chests: string?,
	boost: number?,
	cocoa: number?,
	cos: string?, -- DEC-147 : cosmétiques « Héritage de Steve » (identifiants, piste gratuite)
	items: string?, -- DEC-155 : objets offerts (Catalog.GiftIds)
}
local FOURTEEN: { Expected } = {
	{ party = 300, open = true, items = "PalPtarmigan" }, -- 1 (DEC-156) : lagopède offert ; ni pin ni cagnotte
	{ party = 180 }, -- 2 : coffre de glace Épique+ SEUL (ligne = coffres éteints)
	{ m = 5, floor = 3000 }, -- 3 : clé de glace SEULE (ligne = coffres éteints)
	{ chests = "Pine,Alpine", cocoa = 2, cos = "SteveSkisRare" }, -- 4
	{ chests = "Glow,Pine", cos = "SteveSkisEpic" }, -- 5
	{ m = 5, floor = 3000, chests = "Summit", cocoa = 2, cos = "SteveSkisLegendary" }, -- 6 (changé en v3)
	{ m = 10, floor = 6000, chests = "Glow,Summit", cos = "SteveSkisMythic" }, -- 7
	{ party = 300, open = true, chests = "Pine", cos = "SteveEggCabin" }, -- 8
	{ party = 300, open = true, chests = "Pine,Pine", cocoa = 2, cos = "SteveTrailEpic" }, -- 9
	{ m = 5, floor = 3000, chests = "Glow" }, -- 10
	{ m = 5, floor = 3000, party = 180, chests = "Pine", cos = "SteveTrailLegendary" }, -- 11
	{ m = 10, floor = 6000, chests = "Pine" }, -- 12
	{ m = 10, floor = 6000, party = 180, chests = "Pine", cos = "SteveTrailMythic" }, -- 13
	-- 14 : + clé de glace (IceKeyMilestones) ; chien Mythique (DEC-147), skis et traînée Divins.
	{ m = 15, floor = 9000, chests = "Glow", cos = "SteveDogMythic,SteveSkisDivine,SteveTrailDivine" },
}
local GENERATED: { Expected } = {
	{ party = 300, open = true, chests = "Pine" },
	{ m = 5, floor = 3000, chests = "Glow" },
	{ m = 5, floor = 3000, party = 180, chests = "Pine" },
	{ m = 10, floor = 6000, chests = "Pine" },
	{ m = 10, floor = 6000, party = 180, chests = "Pine" },
	{ boost = 3, chests = "Pine,Pine", cocoa = 2 },
	{ boost = 3, chests = "Glow" },
}

local function joined(list: { string }?): string?
	return if list and #list > 0 then table.concat(list, ",") else nil
end

local function same(spec: Refonte.DailyDaySpec, want: Expected, label: string)
	Equal(spec.moneyMinutes, want.m, `{label} : minutes de recette`)
	Equal(spec.moneyMinCents, want.floor, `{label} : plancher`)
	Equal(spec.partySeconds, want.party, `{label} : Fête`)
	Equal(spec.partyAtOpen == true, want.open == true, `{label} : Fête lancée à l'ouverture`)
	Equal(joined(spec.chests), want.chests, `{label} : coffres`)
	Equal(spec.earnedBoost, want.boost, `{label} : boost gagné`)
	Equal(spec.cocoa, want.cocoa, `{label} : chocolats`)
	Equal(joined(spec.cosmetics), want.cos, `{label} : cosmétiques (DEC-147 ; DEC-148 : tous gratuits)`)
	Equal(joined(spec.items), want.items, `{label} : objets offerts (DEC-155)`)
	Nil(spec.speedSeconds, `{label} : aucune Vitesse invisible`)
	Nil(spec.decor, `{label} : décors du catalogue retirés`)
end

local function daily(streak: number, lastAt: number?): Refonte.DailyData
	return {
		nextDay = streak % 7 + 1,
		cycle = streak // 7,
		streak = streak,
		lastAt = lastAt or (NOW - COOLDOWN),
		refCentsPerMin = 0,
		decorsOwed = {},
	}
end

local function uiFolder(): Instance?
	local mapped = ServerStorage:FindFirstChild("ClientUI")
	if mapped then
		return mapped
	end
	local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
	local client = if scripts then scripts:FindFirstChild("Client") else nil
	return if client then client:FindFirstChild("UI") else nil
end

local function clientModule(name: string): any
	local folder = uiFolder()
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		warn(`[DailyCalendar.spec] UI/{name} introuvable : tests d'interface ignorés`)
		return nil
	end
	return (require :: any)(found)
end

type Bench = { daily: Refonte.DailyData, pays: number, paid: number, iceCalls: number }

local function openWith(before: Refonte.DailyData, chestsOn: boolean?): (DailyOpenRules.OpenOutcome, Bench)
	local b: Bench = { daily = before, pays = 0, paid = 0, iceCalls = 0 }
	local outcome = DailyOpenRules.Open({
		before = before,
		now = NOW,
		chestsOn = chestsOn ~= false,
		store = function(d: Refonte.DailyData)
			b.daily = d
		end,
		current = function(): Refonte.DailyData
			return b.daily
		end,
		openIce = function(_floor: string): (boolean, string?)
			b.iceCalls += 1
			return true, nil
		end,
		pay = function(cents: number): boolean
			b.pays += 1
			b.paid += cents
			return true
		end,
		log = function(_message: string) end,
	})
	return outcome, b
end

return function(test: TestKit.TestFn)
	test("DEC-147 Config : cadeaux 1 à 14 = tableau v3 (CALENDRIER_SEMAINES v3.0 §1, chien Mythique)", function()
		Equal(#DAILY.FirstWeek, 7, "1re semaine : 7 cadeaux")
		Equal(#DAILY.SecondWeek, 7, "2e semaine : 7 cadeaux")
		Equal(#DAILY.Days, 7, "semaine générée : 7 cadeaux")
		for n = 1, 14 do
			local spec = DailyRules.SpecFor(n)
			Equal(spec.day, (n - 1) % 7 + 1, `cadeau {n} : jour de sa semaine`)
			same(spec, FOURTEEN[n], `cadeau {n}`)
		end
		for index, want in GENERATED do
			same(DAILY.Days[index], want, `semaine générée, jour {index}`)
		end
		Equal(DAILY.FirstEverDay1Cents, 0, "DEC-156 : cagnotte de Steve retirée du tout 1er cadeau")
		-- Cadeaux 2 et 3 : le coffre de glace SEUL ; 14 : la clé EN PLUS (inchangés par DEC-146).
		local floor2, alone2 = DailyRules.IceGift(1)
		Equal(floor2, "Epic")
		True(alone2, "2e : seul")
		local floor3, alone3 = DailyRules.IceGift(2)
		Equal(floor3, "Legendary")
		True(alone3, "3e : seul")
		local floor14, alone14 = DailyRules.IceGift(13)
		Equal(floor14, "Legendary", "14e : clé de glace")
		Equal(alone14, false, "14e : en plus du cadeau")
	end)

	test(
		"DEC-146 Open : contenu réel des cadeaux 1 à 14 (argent, coffres, chocolats ; glace aux 2e, 3e, 14e)",
		function()
			for n = 1, 14 do
				local out, b = openWith(daily(n - 1, if n == 1 then 0 else nil))
				True(out.ok, `cadeau {n} ouvert`)
				local gift = out.gift :: Refonte.DailyGiftResult
				local want = FOURTEEN[n]
				Equal(gift.giftNumber, n, `cadeau {n} : numéro`)
				Equal(b.daily.streak, n, `cadeau {n} : série`)
				if n == 2 or n == 3 then
					-- Coffres allumés : le coffre de glace seul (ni argent, ni Fête, ni coffre gagné, ni chocolat).
					True(gift.ice ~= nil, `cadeau {n} : coffre de glace`)
					Equal(gift.cents, 0)
					Equal(gift.party, 0)
					Nil(gift.chests, `cadeau {n} : seul`)
					Nil(gift.cocoa)
					Nil(gift.earnedBoost)
				else
					local cents = if n == 1 then DAILY.FirstEverDay1Cents else (want.floor or 0)
					Equal(gift.cents, cents, `cadeau {n} : argent (revenu de référence 0 -> plancher)`)
					Equal(b.paid, cents, `cadeau {n} : versé`)
					Equal(joined(gift.chests), want.chests, `cadeau {n} : coffres à ranger`)
					Equal(gift.cocoa, want.cocoa, `cadeau {n} : chocolats`)
					Equal(gift.party, if want.party then 1 else 0, `cadeau {n} : Fête`)
					Equal(gift.ice, if n == 14 then "Legendary" else nil, `cadeau {n} : clé de glace au 14e seulement`)
				end
				-- DEC-147 : cosmétiques donnés dans l'état du cadeau (profil sans héritage : tous neufs).
				Equal(joined(gift.cosmetics), want.cos, `cadeau {n} : cosmétiques donnés`)
			end
		end
	)

	test("DEC-146 semaine générée : 15 = jour 1, 21 = jour 7, puis elle boucle à l'identique", function()
		for n = 15, 15 + 7 * 30 do
			local days, index, week = DailyRules.WeekOf(n)
			Equal(week, 3, `cadeau {n} : semaine générée`)
			Equal(index, (n - 15) % 7 + 1, `cadeau {n} : jour`)
			True(rawequal(days, DAILY.Days), `cadeau {n} : Daily.Days`)
			True(rawequal(DailyRules.SpecFor(n), DailyRules.SpecFor(n + 7)), `cadeau {n} = cadeau {n + 7}`)
		end
		local _, index7, week1 = DailyRules.WeekOf(7)
		Equal(week1, 1)
		Equal(index7, 7)
		local _, index8, week2 = DailyRules.WeekOf(8)
		Equal(week2, 2)
		Equal(index8, 1)
		-- Le jour publié (nextDay = série % 7 + 1) suit toujours le contenu.
		for streak = 0, 60 do
			local _, index = DailyRules.WeekOf(DailyRules.GiftNumber(streak))
			Equal(index, daily(streak).nextDay, `série {streak} : jour du ticket = jour du contenu`)
		end
		-- Boost ×3 de la semaine générée (v3 : jours 6 et 7) : 20e et 21e cadeaux, 27e et 28e…
		local out = openWith(daily(19))
		Equal((out.gift :: Refonte.DailyGiftResult).earnedBoost, 3, "20e : boost ×3")
		Equal((out.gift :: Refonte.DailyGiftResult).earnedBoostSeconds, 15 * 60, "15 min (Config des boosts gagnés)")
		Equal((out.gift :: Refonte.DailyGiftResult).cocoa, 2)
		local again = openWith(daily(19 + 7 * 12))
		Equal((again.gift :: Refonte.DailyGiftResult).earnedBoost, 3, "104e : la boucle redonne le boost")
		Nil((again.gift :: Refonte.DailyGiftResult).cosmetics, "semaine générée : aucun cosmétique")
	end)

	test("DEC-146 : aucun boost au-delà de ×5 ; boosts de la Config seulement ; chocolats bornés", function()
		local max = EconomyRenown.Boosts.MaxMultiplier
		Equal(max, 5)
		local known: { [number]: number } = {}
		for _, earned in EconomyRenown.Boosts.Earned do
			known[earned.multiplier] = earned.seconds
		end
		for n = 1, 14 + 7 do
			local spec = DailyRules.SpecFor(n)
			local multiplier, seconds = DailyRules.EarnedBoostOf(spec)
			if spec.earnedBoost ~= nil then
				True(spec.earnedBoost <= max, `cadeau {n} : ×{spec.earnedBoost} <= ×{max}`)
				Equal(seconds, known[spec.earnedBoost], `cadeau {n} : durée de la Config`)
				True((seconds or 0) <= EconomyRenown.Boosts.DailyCapSeconds, `cadeau {n} : sous le plafond du jour`)
			else
				Nil(multiplier, `cadeau {n} : aucun boost gagné`)
			end
			True((spec.cocoa or 0) <= EconomyShop.Surprises.CocoaMaxCups, `cadeau {n} : au plus CocoaMaxCups`)
			True(
				(spec.partySeconds or 0) <= EconomyProgression.Boosts.Party.MaxRemainingSeconds,
				`cadeau {n} : Fête <= 9 min`
			)
		end
		-- Une ligne forgée au-delà de ×5, ou hors de la liste, n'est jamais donnée.
		Nil((DailyRules.EarnedBoostOf({ day = 1, earnedBoost = 6 })), "×6 refusé")
		Nil((DailyRules.EarnedBoostOf({ day = 1, earnedBoost = 50 })), "×50 refusé")
		Nil((DailyRules.EarnedBoostOf({ day = 1, earnedBoost = 2 })), "×2 hors de la liste des boosts gagnés")
		Nil((DailyRules.EarnedBoostOf({ day = 1, earnedBoost = 0 / 0 })), "NaN refusé")
		local m3, s3 = DailyRules.EarnedBoostOf({ day = 1, earnedBoost = 3 })
		Equal(m3, 3)
		Equal(s3, 15 * 60)
		Equal(DailyRules.CocoaOf({ day = 1, cocoa = 9 }), EconomyShop.Surprises.CocoaMaxCups, "chocolats bornés")
		Nil(DailyRules.CocoaOf({ day = 1, cocoa = 0 }))
		Nil(DailyRules.CocoaOf({ day = 1, cocoa = -2 }))
		-- Coffres : genres gagnables seulement (jamais un coffre de glace par cette voie).
		Equal(
			joined(DailyRules.ChestsOf({ day = 1, chests = { "Pine", "IceKey", "Nope", "Glow" } })),
			"Pine,Glow",
			"genres inconnus et coffres de glace ignorés"
		)
		local groups = DailyRules.ChestGroups({ "Pine", "Glow", "Pine" })
		Equal(#groups, 2)
		Equal(groups[1].kind, "Pine")
		Equal(groups[1].count, 2, "une remise par genre")
		Equal(groups[2].kind, "Glow")
	end)

	test("DEC-146 versement unique : état écrit avant tout, aucun cadeau redonné après une reconnexion", function()
		-- 7e cadeau (argent + aurore + sommet).
		local before = daily(6)
		local first, b = openWith(before)
		True(first.ok)
		Equal(b.pays, 1, "argent versé une fois")
		Equal(b.daily.streak, 7)
		-- Même demande aussitôt (double clic, 2e serveur qui relit l'état écrit) : pas prêt, rien de plus.
		local twice, b2 = openWith(b.daily)
		Equal(twice.ok, false)
		Equal(twice.error, "NotReady")
		Equal(b2.pays, 0, "aucun 2e versement")
		Nil(twice.gift, "aucun coffre, boost ni chocolat à redonner")
		-- Reconnexion 20 h plus tard : le cadeau SUIVANT (8e), jamais le 7e.
		local later = table.clone(b.daily)
		later.lastAt = NOW - COOLDOWN
		local nextOut = openWith(later)
		Equal((nextOut.gift :: Refonte.DailyGiftResult).giftNumber, 8)
		Equal(joined((nextOut.gift :: Refonte.DailyGiftResult).chests), "Pine")
		-- Réponse : seulement ce qui a vraiment été rangé (réserve pleine, profil sans courbe B, sac plein).
		local gift = first.gift :: Refonte.DailyGiftResult
		local reply = DailyRules.ExtrasReply(gift, { "Glow" }, 0, 0)
		Equal(joined(reply.chests), "Glow", "un seul coffre rangé : la réponse le dit")
		Nil(reply.cocoa)
		local boostGift = openWith(daily(20)).gift :: Refonte.DailyGiftResult
		local missed = DailyRules.ExtrasReply(boostGift, { "Glow" }, 0, 0)
		Nil(missed.earnedBoost, "boost non rangé : pas annoncé comme reçu")
		Equal(missed.earnedBoostMissed, 3, "… mais dit au client")
		local given = DailyRules.ExtrasReply(boostGift, { "Glow" }, 1, 0)
		Equal(given.earnedBoost, 3)
		Nil(given.earnedBoostMissed)
		Equal(DailyRules.ExtrasReply(openWith(daily(3)).gift :: any, {}, 0, 5).cocoa, 2, "jamais plus que le cadeau")
		-- Coffres éteints pour le joueur : aucun coffre annoncé ni rangé.
		local off = openWith(daily(4), false)
		Nil((off.gift :: Refonte.DailyGiftResult).chests, "coffres éteints : aucun coffre")
	end)

	test("DEC-146 migration : le joueur garde son numéro de cadeau ; jour et cycle déduits de la série", function()
		-- Profil d'avant DEC-146, cohérent (jour = série % 7 + 1) : rien n'est réécrit.
		local old: Refonte.DailyData =
			{ nextDay = 4, cycle = 0, streak = 3, lastAt = NOW - COOLDOWN, refCentsPerMin = 0, decorsOwed = {} }
		local same0, changed0 = DailyRules.Migrate(old)
		Equal(changed0, false)
		True(rawequal(same0, old), "état rendu tel quel")
		local out4 = openWith(old)
		Equal((out4.gift :: Refonte.DailyGiftResult).giftNumber, 4, "4e cadeau, comme avant la mise à jour")
		Equal(joined((out4.gift :: Refonte.DailyGiftResult).chests), "Pine,Alpine")
		-- Jour désaccordé (MET_Debug d'avant, ancien serveur) : recalé sur la série, la série ne bouge pas.
		local odd: Refonte.DailyData =
			{ nextDay = 2, cycle = 0, streak = 10, lastAt = NOW - COOLDOWN, refCentsPerMin = 0, decorsOwed = { "x" } }
		local fixed, changed = DailyRules.Migrate(odd)
		True(changed)
		Equal(fixed.streak, 10, "numéro du cadeau gardé")
		Equal(fixed.nextDay, 4)
		Equal(fixed.cycle, 1)
		Equal(fixed.lastAt, odd.lastAt, "heure du cadeau gardée")
		Equal(fixed.decorsOwed[1], "x")
		True(not rawequal(fixed.decorsOwed, odd.decorsOwed), "copie")
		Equal(odd.nextDay, 2, "entrée intacte")
		-- Le contenu ne dépend jamais du jour sauvegardé : même série, même cadeau (11e).
		local fromOdd = openWith(odd)
		local fromFixed = openWith(fixed)
		Equal((fromOdd.gift :: Refonte.DailyGiftResult).giftNumber, 11)
		Equal((fromFixed.gift :: Refonte.DailyGiftResult).giftNumber, 11)
		Equal(joined((fromOdd.gift :: Refonte.DailyGiftResult).chests), "Pine", "11e (v3) : coffre en pin")
		-- DEC-147 : le 11e donne la traînée Légendaire, que l'état ait été recalé (cosmétiques 1 à 10 rattrapés) ou non.
		Equal(joined((fromOdd.gift :: Refonte.DailyGiftResult).cosmetics), "SteveTrailLegendary")
		Equal(joined((fromFixed.gift :: Refonte.DailyGiftResult).cosmetics), "SteveTrailLegendary")
		-- Joueur loin dans le calendrier (série 40) : 41e cadeau = jour 6 de la semaine générée. Jour et cycle déjà
		-- justes ; DEC-147 : la migration lui donne les 11 cosmétiques gratuits des cadeaux 4 à 14 (rattrapage).
		local far = daily(40)
		Equal(DailyRules.SpecFor(DailyRules.GiftNumber(far.streak)).day, 6)
		local farMigrated, farChanged = DailyRules.Migrate(far)
		True(farChanged, "série 40 sans héritage : rattrapage")
		local farCount = 0
		for _ in (farMigrated.legacy :: Refonte.LegacyData).owned do
			farCount += 1
		end
		Equal(farCount, 11, "11 cosmétiques rattrapés")
		Equal(select(2, DailyRules.Migrate(farMigrated)), false, "rattrapage fait une seule fois")
		-- Après l'ouverture, jour et cycle suivent la série.
		local _, b = openWith(daily(6))
		Equal(b.daily.nextDay, 1, "après le 7e : jour 1 de la 2e semaine")
		Equal(b.daily.cycle, 1)
		-- MET_Debug DailySet : « jour » place la série sur ce jour de sa semaine.
		local set = DailyOpenRules.DebugState(daily(9), nil, 6, nil, NOW, COOLDOWN, 7) :: Refonte.DailyData
		Equal(set.streak, 12, "série 9 (semaine 2) -> jour 6 = série 12")
		Equal(set.nextDay, 6)
		-- Fête du carnet : lue sur le 1er cadeau (1re semaine) quand l'interrupteur est allumé ; DEC-156 point 3 l'a
		-- éteint dans la Config (le 1er cadeau arrive après le carnet, au moment du besoin) : rien au carnet.
		Equal(DailyRules.NotebookParty(1), nil)
		local on = table.clone(EconomyProgression) :: any
		on.Daily = table.clone(EconomyProgression.Daily)
		on.Daily.FirstPartyAtNotebook = true
		Equal(DailyRules.NotebookParty(1, on), 300)
	end)

	test("DEC-146 interface : cadeau à plusieurs éléments (texte complet, pastilles, « Reçu »)", function()
		local R = clientModule("DailyGiftRules")
		local Strings = clientModule("Strings")
		if R == nil or Strings == nil then
			return
		end
		local D = Strings.Refonte.Daily
		local names = Strings.Chest.Kinds
		for _, key in { "Many", "EarnedBoost", "Cocoa", "CocoaMany", "Nothing", "Received", "EarnedBoostMissed" } do
			True(typeof(D[key]) == "string" and D[key] ~= "", `Daily.{key}`)
		end
		-- 9e cadeau (v3) : Fête 5 min + 2 pins + 2 chocolats (cosmétique non montré sans les noms de rareté).
		local icon, text, items = R.Describe(DailyRules.SpecFor(9), D, nil, names, true, nil)
		Equal(icon, "Party")
		Equal(text, `Fête · 5 min + 2 × {names.Pine} + 2 chocolats de chance`)
		Equal(#items, 2)
		Equal(items[1].count, 2)
		-- Coffres éteints : les coffres ne sont pas annoncés.
		local _, offText = R.Describe(DailyRules.SpecFor(9), D, nil, names, false, nil)
		Equal(offText, "Fête · 5 min + 2 chocolats de chance")
		-- Semaine générée, jour 7 : boost ×3 15 min (en tête) + aurore.
		local spec7 = DAILY.Days[7]
		local _, seconds = DailyRules.EarnedBoostOf(spec7)
		local icon7, text7 = R.Describe(spec7, D, nil, names, true, seconds)
		Equal(icon7, "Star")
		Equal(text7, `Boost ×3 · 15 min + {names.Glow}`)
		-- Montant écrit devant la Fête (format gardé ; DEC-156 : plus de coffre en pin au 1er cadeau).
		local _, firstText = R.Describe(DAILY.FirstWeek[1], D, "20 €", names, true, nil)
		Equal(firstText, `20 € + Fête 5 min`)
		-- 7e : argent + 2 coffres différents.
		local _, text7a, items7a = R.Describe(DAILY.FirstWeek[7], D, nil, names, true, nil)
		Equal(text7a, `Argent + {names.Glow} + {names.Summit}`)
		Equal(#items7a, 2)
		-- Rien du tout (coffres éteints, jour sans rien d'autre) : dit honnêtement.
		local _, none = R.Describe(DAILY.FirstWeek[5], D, nil, names, false, nil)
		Equal(none, D.Nothing)
		-- Après « Récupérer » : ce qui a vraiment été rangé.
		Equal(
			R.ReceivedText({ chests = { "Pine", "Pine" }, cocoa = 2 }, D, names),
			`Reçu : 2 × {names.Pine} + 2 chocolats de chance`
		)
		Nil(R.ReceivedText({ cents = 500 }, D, names), "rien en plus : pas de message")
		Equal(R.MissedBoostText({ earnedBoostMissed = 3 }, D), "Le boost ×3 n'a pas pu être rangé dans ta réserve.")
		Nil(R.MissedBoostText({}, D))
	end)

	-- Play du 2026-12-11 (profil d'essai n° 6) : DailySet(0, nil, 0) puis DailySet(3, nil, 0) ; « 0 centimes » aux
	-- cadeaux 1 et 4, et le DataStore montrait chestStock 1=1, 2=0, 3=0. Ce test rejoue ce que fait le serveur.
	test("Play 2026-12-11 : où vont les coffres et les chocolats des cadeaux 1 et 4 ; argent du 1er cadeau", function()
		-- Ce que les cadeaux 1 et 4 donnent (DailyOpenRules, comme DailyGiftService).
		local out1 = openWith(daily(0)) -- comme DailySet(0, nil, 0) : lastAt = maintenant - 20 h
		local out4 = openWith(daily(3))
		local gift1 = out1.gift :: Refonte.DailyGiftResult
		local gift4 = out4.gift :: Refonte.DailyGiftResult
		Nil(gift1.chests, "DEC-156 : 1er cadeau sans coffre en pin")
		Equal(joined(gift1.items), "PalPtarmigan", "DEC-156 : lagopède offert")
		Equal(joined(gift4.chests), "Pine,Alpine")
		Equal(gift4.cocoa, 2)
		-- Rangement, même suite d'appels que ChestService.GrantEarned (StockOf, CanStore, WithStock) : le pin va dans
		-- collection.chests (sauvegarde `c`), PAS dans chestStock ; chestStock[1] = Alpine (Chest.StockKinds).
		Equal(Chest.StockKinds[1], "Alpine", "chestStock : 1 = alpin")
		Equal(Chest.StockKinds[2], "Summit", "2 = sommet")
		Equal(Chest.StockKinds[3], "Glow", "3 = aurore")
		local pine, stock = 0, { 0, 0, 0 }
		for _, gift in { gift1, gift4 } do
			for _, group in DailyRules.ChestGroups(gift.chests) do
				local current = ChestOpenRules.StockOf(pine, stock, group.kind)
				True(ChestOpenRules.CanStore(current, group.count), `{group.kind} : place dans la réserve`)
				pine, stock = ChestOpenRules.WithStock(pine, stock, group.kind, current + group.count)
			end
		end
		Equal(pine, 1, "1 coffre en pin (4e cadeau) : collection.chests (`c`)")
		Equal(stock[1], 1, "1 coffre alpin : chestStock[1]")
		Equal(stock[2], 0)
		Equal(stock[3], 0)
		Equal(ChestOpenRules.StockOf(pine, stock, "Pine"), 1)
		Equal(ChestOpenRules.StockOf(pine, stock, "Alpine"), 1)
		-- Chocolats : charges de collection.potions, sauvegardées dans `pc` de la collection (rang de PotionLuckCocoa).
		local index = table.find(CollectionSave.PotionIds, PotionRules.CocoaId)
		True(index ~= nil, "PotionLuckCocoa a un rang dans `pc`")
		local encoded = CollectionSave.Encode({ owned = {}, potions = { [PotionRules.CocoaId] = gift4.cocoa } })
		Equal((encoded.pc :: any)[index :: number], 2, "2 charges de chocolat dans `pc`")
		-- Argent : DailySet(0, nil, 0) pose lastAt = maintenant - 20 h, donc ce n'est PAS le « tout 1er cadeau » (il
		-- faut lastAt = 0 : DailySet(0, nil, -1)) ; le 4e cadeau n'a pas d'argent (variante A). Normal dans les deux cas.
		Equal(gift1.cents, 0, "DailySet(0, nil, 0) : pas les 20 € de Steve")
		local debugFirst = DailyOpenRules.DebugState(daily(5), 0, nil, 0, NOW, COOLDOWN, 7) :: Refonte.DailyData
		Equal((openWith(debugFirst).gift :: Refonte.DailyGiftResult).cents, 0, "prêtDans 0 : lastAt > 0")
		local trueFirst = DailyOpenRules.DebugState(daily(5), 0, nil, -1, NOW, COOLDOWN, 7) :: Refonte.DailyData
		Equal(trueFirst.lastAt, 0)
		Equal(
			(openWith(trueFirst).gift :: Refonte.DailyGiftResult).cents,
			DAILY.FirstEverDay1Cents,
			"prêtDans -1 : tout 1er cadeau (cagnotte = Config, 0 depuis DEC-156)"
		)
		Equal(gift4.cents, 0, "4e cadeau : aucun argent (pin + alpin + 2 chocolats)")
		-- Résumé du journal (print du service) : ce qui a vraiment été donné.
		local reply4 = DailyRules.ExtrasReply(gift4, { "Pine", "Alpine" }, 0, 2)
		Equal(
			DailyRules.Summary(reply4),
			"cadeau n° 4 (jour 4) : argent 0 c ; coffres Pine ×1, Alpine ×1 ; chocolats 2 ; héritage SteveSkisRare"
		)
		local refused = DailyRules.ExtrasReply(openWith(daily(20)).gift :: any, {}, 0, 0)
		Equal(
			DailyRules.Summary(refused),
			"cadeau n° 21 (jour 7) : argent 0 c ; aucun coffre ; boost ×3 NON rangé",
			"rien de rangé : le journal le dit"
		)
		-- Coffres éteints : plus de chemin muet (note « ChestsOff » pour le journal du service).
		local off = openWith(daily(3), false)
		True(table.find(off.notes, "ChestsOff") ~= nil, "coffres éteints : noté")
		Nil((off.gift :: Refonte.DailyGiftResult).chests)
		Equal(#out4.notes, 0, "coffres allumés : aucune note")
	end)
end
