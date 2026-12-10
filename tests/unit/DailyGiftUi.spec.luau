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
	local day1 = EconomyProgression.Daily.Days[1]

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
		True(not R.FirstEver(EconomyProgression.Daily.Days[2], 0), "jour 2")
		local icon, text = R.Content(day1, D, nil)
		Equal(icon, "Party")
		Equal(text, "Fête · 5 min")
		True(string.find(text, "€", 1, true) == nil)
	end)

	test("Fête lancée à l'ouverture : la ligne du jour le dit", function()
		Equal(day1.partyAtOpen, true, "Config : option A")
		Equal(R.DayLabel(1, day1, D), "Jour 1 · la Fête démarre tout de suite")
		-- Jour 2 : Fête dans la réserve, ligne simple.
		Equal(R.DayLabel(2, EconomyProgression.Daily.Days[2], D), "Jour 2")
		Equal(R.DayLabel(7, EconomyProgression.Daily.Days[7], D), D.Big)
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
end
