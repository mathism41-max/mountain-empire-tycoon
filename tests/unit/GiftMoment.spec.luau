--!strict
-- GiftMoment.spec : moment du tout 1er cadeau du jour (DEC-155 point 3, DEC-156 point 3 ; Utilities/GiftMomentRules, Config/EarlyMoments.FirstGift) : 1re attente d'argent de 20 s, comptée seulement après le carnet, sans client à encaisser, au moins 60 s après un nouveau menu ; filet ; contenu du 1er cadeau (Daily.FirstWeek[1]) et objets offerts rattrapés (DailyRules.GiftItemsDue). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local DailyRules = require(Shared.Utilities.DailyRules)
local EarlyMoments = require(Shared.Config.EarlyMoments)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local GiftMomentRules = require(Shared.Utilities.GiftMomentRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

type State = GiftMomentRules.State

-- Joue `seconds` pas d'une seconde à partir de `from` ; renvoie l'état et la seconde où le cadeau est devenu prêt.
local function run(
	state: State,
	from: number,
	seconds: number,
	notebook: boolean,
	spentAt: { [number]: boolean }?,
	customerAt: { [number]: boolean }?
): (State, number?)
	local s = state
	local firedAt: number? = nil
	for t = from, from + seconds - 1 do
		local fired: boolean
		s, fired = GiftMomentRules.Step(s, {
			now = t,
			notebookOwned = notebook,
			spent = spentAt ~= nil and spentAt[t] == true,
			customerWaiting = customerAt ~= nil and customerAt[t] == true,
		})
		if fired then
			True(firedAt == nil, "prêt une seule fois")
			firedAt = t
		end
	end
	return s, firedAt
end

return function(test: TestKit.TestFn)
	test("Config : 20 s d'attente, 60 s après un nouveau menu, filet 10 min", function()
		local c = EarlyMoments.FirstGift
		Equal(c.WaitSeconds, 20)
		Equal(c.MenuCalmSeconds, 60)
		Equal(c.FallbackSeconds, 600)
	end)

	test("avant le carnet : rien ne compte, même 5 minutes sans dépense", function()
		local s, fired = run(GiftMomentRules.New(), 0, 300, false)
		Nil(fired, "jamais prêt avant le carnet")
		Equal(s.waited, 0)
		Nil(s.notebookSeenAt)
	end)

	test("après le carnet : 20 s d'attente continue -> prêt ; une dépense ou un client remet à zéro", function()
		-- Carnet acheté à t = 0 (nouveau menu) : le calme de 60 s tient le cadeau jusqu'à t = 60.
		local s = GiftMomentRules.NoteMenu(GiftMomentRules.New(), 0)
		local fired: number?
		s, fired = run(s, 0, 59, true)
		Nil(fired, "moins de 60 s après le menu du carnet")
		True(s.waited >= 20, "l'attente a déjà dépassé 20 s")
		s, fired = run(s, 59, 2, true)
		Equal(fired, 60, "prêt dès que le calme du menu est tenu")
		True(s.ready)
		-- Une fois prêt, plus rien ne change.
		local same, again =
			GiftMomentRules.Step(s, { now = 200, notebookOwned = false, spent = true, customerWaiting = true })
		True(same.ready)
		Equal(again, false)

		-- Dépenses et clients : l'attente est CONTINUE.
		local busy = GiftMomentRules.New()
		local spent: { [number]: boolean } = { [110] = true, [125] = true }
		local customers: { [number]: boolean } = { [140] = true }
		local _, at = run(busy, 100, 100, true, spent, customers)
		-- Dernière remise à zéro à 140 : 20 s d'attente continue atteintes à 160.
		Equal(at, 160, "20 s après le dernier client à encaisser")
	end)

	test("nouveau menu (Collection du coffre de Marcel) : le cadeau attend 60 s de plus", function()
		local s = GiftMomentRules.New()
		local fired: number?
		s, fired = run(s, 0, 15, true)
		Nil(fired)
		s = GiftMomentRules.NoteMenu(s, 15)
		True(not GiftMomentRules.MenuCalm(s, 74))
		True(GiftMomentRules.MenuCalm(s, 75))
		s, fired = run(s, 15, 100, true)
		Equal(fired, 75, "prêt 60 s après le menu (l'attente, elle, a continué)")
	end)

	test("filet : joueur qui dépense sans arrêt -> prêt 10 min après le carnet", function()
		local spent: { [number]: boolean } = {}
		for t = 0, 900 do
			spent[t] = true
		end
		local _, at = run(GiftMomentRules.New(), 0, 900, true, spent)
		Equal(at, 600, "FallbackSeconds après le 1er pas vu avec le carnet")
	end)

	test("entrées invalides : horloge NaN ignorée ; pas long borné à 5 s", function()
		local s, fired = GiftMomentRules.Step(GiftMomentRules.New(), {
			now = 0 / 0,
			notebookOwned = true,
			spent = false,
			customerWaiting = false,
		})
		Equal(fired, false)
		Equal(s.waited, 0)
		local a = GiftMomentRules.Step(
			GiftMomentRules.New(),
			{ now = 0, notebookOwned = true, spent = false, customerWaiting = false }
		)
		local b = GiftMomentRules.Step(a, { now = 1_000, notebookOwned = true, spent = false, customerWaiting = false })
		-- Un serveur bloqué 1 000 s : l'attente ne compte que 5 s (mais le filet, lui, voit le temps passé).
		True(b.ready, "filet atteint (1 000 s après le carnet, aucun menu)")
		Equal(b.waited, 5)
	end)

	test(
		"1er cadeau (Config) : Fête 5 min + lagopède ; ni pin ni cagnotte ; la Fête ne part plus au carnet",
		function()
			local first = EconomyProgression.Daily.FirstWeek[1]
			Equal(first.partySeconds, 300)
			Equal(first.partyAtOpen, true)
			Nil(first.chests, "coffre en pin retiré")
			Equal(#(first.items or {}), 1)
			Equal((first.items or {})[1], "PalPtarmigan")
			Equal(EconomyProgression.Daily.FirstEverDay1Cents, 0)
			Equal(EconomyProgression.Daily.FirstPartyAtNotebook, false)
			Nil(DailyRules.NotebookParty(1), "rien au carnet")
			-- Objets offerts dus (rattrapage au chargement) : seulement une fois le 1er cadeau ouvert.
			Equal(#DailyRules.GiftItemsDue(0), 0)
			Equal(DailyRules.GiftItemsDue(1)[1], "PalPtarmigan")
			Equal(#DailyRules.GiftItemsDue(30), 1, "une seule fois, même après 30 cadeaux")
			Equal(#DailyRules.GiftItemsDue(0 / 0), 0)
		end
	)
end
