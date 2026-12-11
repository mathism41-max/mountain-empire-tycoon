--!strict
-- DailyGiftUi.spec : aperçu du cadeau du jour côté interface (UI/DailyGiftRules) : tout 1er cadeau = montant de Steve + Fête de 5 min (CALENDRIER_CADEAUX §11.5), ligne « la Fête démarre tout de suite » pour la Fête lancée à l'ouverture (option A, §11.2), jours ordinaires inchangés. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-10, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local EconomyProgression = require(ReplicatedStorage.Shared.Config.EconomyProgression)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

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
		warn(`[DailyGiftUi.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

return function(test: TestKit.TestFn)
	local R = clientModule("DailyGiftRules")
	local Strings = clientModule("Strings")
	local L = clientModule("ChestLaunchRules")
	if R == nil or Strings == nil or L == nil then
		return
	end
	local D = Strings.Refonte.Daily
	local day1 = EconomyProgression.Daily.FirstWeek[1] -- DEC-146 : 1er cadeau = jour 1 de la 1re semaine

	test("Textes présents (Strings.Refonte.Daily)", function()
		for _, key in { "AmountPlus", "PartyFor", "SpeedFor", "PartyNow", "Party", "MoneyPlus", "Money", "Day" } do
			True(typeof(D[key]) == "string" and D[key] ~= "", `Daily.{key}`)
		end
	end)

	test("Tout 1er cadeau : montant de Steve + Fête 5 min (§11.5)", function()
		True(R.FirstEver(day1, 0), "DailyStreak 0 et jour 1")
		local amount = L.Euros(EconomyProgression.Daily.FirstEverDay1Cents)
		local icon, text = R.Content(day1, D, amount)
		Equal(icon, "Party")
		Equal(text, `{amount} + Fête 5 min`)
		True(string.find(text, "€", 1, true) ~= nil, "le montant est écrit")
	end)

	test("Pas le 1er cadeau : Fête seule, aucun argent", function()
		True(not R.FirstEver(day1, 1), "série 1")
		True(not R.FirstEver(day1, 7), "8e cadeau (cycle, jour 1)")
		True(not R.FirstEver(day1, nil), "données pas encore arrivées : jamais « 1er cadeau »")
		True(not R.FirstEver(EconomyProgression.Daily.FirstWeek[2], 0), "jour 2")
		local icon, text = R.Content(day1, D, nil)
		Equal(icon, "Party")
		Equal(text, "Fête · 5 min")
		True(string.find(text, "€", 1, true) == nil)
	end)

	test("Fête lancée à l'ouverture : la ligne du jour le dit", function()
		Equal(day1.partyAtOpen, true, "Config : option A")
		Equal(R.DayLabel(1, day1, D), "Jour 1 · la Fête démarre tout de suite")
		-- Jour 2 : Fête dans la réserve, ligne simple.
		Equal(R.DayLabel(2, EconomyProgression.Daily.FirstWeek[2], D), "Jour 2")
		Equal(R.DayLabel(7, EconomyProgression.Daily.FirstWeek[7], D), D.Big)
	end)

	test("Jours ordinaires inchangés", function()
		local _, text = R.Content({ day = 3, moneyMinutes = 5, moneyMinCents = 3000 }, D, nil)
		Equal(text, "Argent")
		_, text = R.Content({ day = 6, moneyMinutes = 5, partySeconds = 180 }, D, nil)
		Equal(text, "Argent + Fête")
		_, text = R.Content({ day = 4, speedSeconds = 300 }, D, nil)
		Equal(text, "Vitesse · 5 min")
		local icon
		icon, text = R.Content({ day = 7, moneyMinutes = 10, decor = "Rare" }, D, nil)
		Equal(icon, "Gift")
		Equal(text, "Déco rare + Argent")
		-- Montant donné à un jour sans boost (garde) : le montant seul.
		icon, text = R.Content({ day = 1 }, D, "2 000 €")
		Equal(icon, "Coin")
		Equal(text, "2 000 €")
	end)

	-- Relecture QA S3-5 (qa-lots-soir-2026-12-10) : réponse du serveur après DailyRules.BoostReply.
	test("S3-5 : sort de la Fête d'après partyStarted", function()
		Equal(R.PartyOutcome({ party = 1, partyNow = 300, partyStarted = 300, speed = 0 }), "Started")
		Equal(R.PartyOutcome({ party = 1, partyNow = 120, partyStarted = 120, speed = 0 }), "Started", "bornée")
		Equal(R.PartyOutcome({ party = 1, partyStarted = 0, speed = 0 }), "Stored", "rien lancé : réserve")
		Equal(R.PartyOutcome({ party = 0, partyStarted = 0, speed = 0 }), "Lost", "réserve pleine, plafond atteint")
		Equal(R.PartyOutcome({ party = 1, speed = 0 }), "Stored", "jour à Fête dans la réserve")
		Equal(R.PartyOutcome({ party = 0, speed = 1 }), "None")
		-- Ancien serveur (sans partyStarted) : partyNow fait foi.
		Equal(R.PartyOutcome({ party = 1, partyNow = 300, speed = 0 }), "Started")
		Equal(R.PartyOutcome({ party = 1, partyStarted = 0 / 0, speed = 0 }), "Stored", "NaN : rien lancé")
	end)

	test("S3-5 : jamais « Utiliser » de la Fête quand elle tourne déjà", function()
		Equal(R.FocusAfterGift({ party = 1, partyNow = 300, partyStarted = 300, speed = 0 }), "Day")
		Equal(
			R.FocusAfterGift({ party = 1, partyNow = 300, partyStarted = 300, speed = 1 }),
			"Day",
			"même avec Vitesse"
		)
		Equal(R.FocusAfterGift({ party = 1, partyStarted = 0, speed = 0 }), "Party", "rangée : choix immédiat")
		Equal(R.FocusAfterGift({ party = 0, speed = 1 }), "Speed")
		Equal(R.FocusAfterGift({ party = 0, partyStarted = 0, speed = 0 }), "Day", "perdue")
		Equal(R.FocusAfterGift({ party = 0, speed = 0 }), "Day", "argent seul")
	end)

	test("S3-5 : sélection à l'ouverture de la fenêtre", function()
		Equal(R.OpenFocus(true, { Party = 2 }, { Party = 100 }), "Claim")
		Equal(R.OpenFocus(false, { Party = 1, Speed = 1 }, { Party = 0, Speed = 0 }), "Party")
		Equal(R.OpenFocus(false, { Party = 1, Speed = 1 }, { Party = 240, Speed = 0 }), "Speed", "Fête en cours")
		Equal(R.OpenFocus(false, { Party = 1 }, { Party = 240 }), "Day", "seul boost déjà en cours")
		Equal(R.OpenFocus(false, {}, {}), "Day", "réserve vide : jamais un « Utiliser » grisé")
	end)

	-- QA 2, S3-12 (BoostService.Grant) : réserve pleine, boost du cadeau activé tout de suite.
	test("S3-12 : boost activé tout de suite au lieu de rangé", function()
		Equal(R.BoostOutcome({ party = 1, speed = 0, partyActivated = 1 }, "Party"), "Activated")
		Equal(R.BoostOutcome({ party = 1, speed = 0 }, "Party"), "Stored", "sans le champ : réserve")
		Equal(R.BoostOutcome({ party = 1, partyStarted = 0, speed = 0, partyActivated = 1 }, "Party"), "Activated")
		Equal(
			R.BoostOutcome({ party = 1, partyNow = 300, partyStarted = 300, speed = 0, partyActivated = 1 }, "Party"),
			"Started",
			"Fête lancée à l'ouverture : reste « Started »"
		)
		Equal(R.BoostOutcome({ party = 0, partyStarted = 0, speed = 0 }, "Party"), "Lost")
		Equal(R.BoostOutcome({ party = 0, speed = 1, speedActivated = 1 }, "Speed"), "Activated")
		Equal(R.BoostOutcome({ party = 0, speed = 1 }, "Speed"), "Stored")
		Equal(R.BoostOutcome({ party = 0, speed = 0, speedActivated = 1 }, "Speed"), "None", "rien donné")
		Equal(R.BoostOutcome({ party = 0, speed = 1, speedActivated = 0 / 0 }, "Speed"), "Stored", "NaN")
		Equal(R.BoostOutcome({ party = 0, speed = 0 }, "Autre"), "None")
		-- Jamais « Utiliser » d'un boost qui tourne déjà.
		Equal(R.FocusAfterGift({ party = 0, speed = 1, speedActivated = 1 }), "Day")
		Equal(R.FocusAfterGift({ party = 1, speed = 0, partyActivated = 1 }), "Day")
		Equal(R.FocusAfterGift({ party = 1, speed = 1, partyActivated = 1 }), "Speed", "Vitesse rangée")
		Equal(R.FocusAfterGift({ party = 1, speed = 1, speedActivated = 1 }), "Party", "Fête rangée")
		True(typeof(D.Activated.Party) == "string" and string.find(D.Activated.Party, "Boost activé", 1, true) ~= nil)
		True(typeof(D.Activated.Speed) == "string" and string.find(D.Activated.Speed, "Boost activé", 1, true) ~= nil)
	end)

	test("S3-5 : message de la Fête perdue", function()
		True(typeof(D.PartyLost) == "string" and D.PartyLost ~= "", "Daily.PartyLost")
		True(typeof(Strings.Refonte.Hud.BoostOn.Party) == "string", "« Fête ! » (BoostOn.Party)")
	end)
end
