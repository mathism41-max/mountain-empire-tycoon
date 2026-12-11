--!strict
-- LaunchShopUi.spec : écrans du lancement (DEC-118) : UI/RobuxShopRules (offres masquées, possédées, en cours, fin du pack, mise en avant, compte à rebours honnête, prix lus), UI/DailyQuestsRules (assainissement, états, mise en avant, compte, remise à zéro, réclamations nouvelles), UI/PackCelebrationRules (mode calme, pluie, confettis déterministes, touches) et les textes Strings.RobuxShop / PackCelebration / DailyQuests / Quests. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-10, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)() (après l'ajout de
-- "LaunchShopUi.spec" à EXPECTED_SPECS par le Lead).

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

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
		warn(`[LaunchShopUi.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

local function length(text: string): number
	return utf8.len(text) or #text
end

local function words(text: string): number
	local count = 0
	for _ in string.gmatch(text, "%S+") do
		count += 1
	end
	return count
end

local NOW = 1_800_000_000

return function(test: TestKit.TestFn)
	test("boutique : états d'une offre (masquée, possédée, en cours, fin passée)", function()
		local R = clientModule("RobuxShopRules")
		if R == nil then
			return
		end
		Equal(R.State({ id = "Vip", owned = false, available = true }, NOW, nil), "Available")
		Equal(R.State({ id = "Vip", owned = false, available = false }, NOW, nil), "Hidden", "éteinte = masquée")
		Equal(R.State({ id = "Vip", owned = true, available = false }, NOW, nil), "Owned", "possédée même éteinte")
		Equal(R.State({ id = "X2", owned = false, available = true }, NOW, "X2"), "Pending")
		Equal(R.State({ id = "X2", owned = false, available = true }, NOW, "Vip"), "Available", "autre achat")
		Equal(R.State({ id = "Pack", owned = false, available = true, endsAt = NOW }, NOW, nil), "Hidden", "fin")
		Equal(R.State({ id = "Pack", owned = true, available = true, endsAt = NOW - 1 }, NOW, nil), "Hidden")
		Equal(R.State({ id = "Pack", owned = true, available = false, endsAt = NOW + 60 }, NOW, nil), "Owned")
		Equal(R.State({ id = "Chest", owned = false, available = true }, NOW, nil), "Hidden", "jamais de coffre")
		Equal(R.State("Pack", NOW, nil), "Hidden")
		Equal(R.State({ id = "Vip", available = 1 }, NOW, nil), "Hidden", "available doit être vrai")
	end)

	test("boutique : mise en page (ordre, doublons, mise en avant, choix manette)", function()
		local R = clientModule("RobuxShopRules")
		if R == nil then
			return
		end
		local model = {
			offers = {
				{ id = "X2", owned = false, available = true, priceRobux = 1200 },
				{ id = "Vip", owned = true, available = true },
				{ id = "Pack", owned = false, available = true, priceRobux = 99, endsAt = NOW + 3600 },
				{ id = "Pack", owned = true, available = true },
				"déchet",
			},
		}
		local layout = R.Layout(model, NOW, nil)
		Equal(layout.focal and layout.focal.id, "Pack", "le pack achetable est mis en avant")
		Equal(#layout.others, 2)
		Equal(layout.others[1].id, "Vip", "ordre Pack, Vip, X2")
		Equal(layout.others[2].id, "X2")
		Equal(layout.focal and layout.focal.price, 99)
		Equal(R.FirstChoice(layout), "Pack")
		True(R.NeedsTicker(layout), "minuteur pour le pack")
		-- Pack expiré : le X2 achetable passe devant le VIP possédé.
		local later = R.Layout(model, NOW + 3600, nil)
		Equal(later.focal and later.focal.id, "X2")
		Equal(#later.others, 1)
		True(not R.NeedsTicker(later), "plus de minuteur")
		-- Tout possédé : la 1re visible, rien à choisir.
		local owned = R.Layout({ offers = { { id = "Vip", owned = true }, { id = "X2", owned = true } } }, NOW, nil)
		Equal(owned.focal and owned.focal.id, "Vip")
		Nil(R.FirstChoice(owned), "rien à acheter : la vue choisit Fermer")
		-- Rien : vide.
		local empty = R.Layout({ offers = {} }, NOW, nil)
		Nil(empty.focal)
		Equal(#empty.others, 0)
		Nil(R.Layout(nil, NOW, nil).focal, "modèle absent")
		-- Clé de mise en page : change avec l'état et le prix, pas avec le temps.
		local a = R.LayoutKey(R.Layout(model, NOW, nil))
		Equal(R.LayoutKey(R.Layout(model, NOW + 5, nil)), a, "le temps ne reconstruit pas")
		True(R.LayoutKey(R.Layout(model, NOW, "Pack")) ~= a, "achat en cours")
	end)

	test("boutique : compte à rebours honnête et prix lus", function()
		local R = clientModule("RobuxShopRules")
		if R == nil then
			return
		end
		Equal(R.Countdown(NOW + 23 * 3600 + 41 * 60 + 8, NOW), "23:41:08")
		Equal(R.Countdown(NOW + 59, NOW), "00:00:59")
		Nil(R.Countdown(NOW, NOW), "fini : rien")
		Nil(R.Countdown(nil, NOW))
		Nil(R.Countdown(0 / 0, NOW), "NaN")
		Equal(R.Countdown(NOW + 168 * 3600, NOW), "168:00:00", "DEC-135 : 7 jours affichés tels quels")
		Equal(R.Countdown(NOW + 10 ^ 9, NOW), "999:59:59", "borné")
		Equal(R.Countdown(NOW + 30.9, NOW + 0.5), "00:00:30", "arrondi vers le bas : jamais plus que le vrai temps")
		Equal(R.Price(99), 99)
		Equal(R.Price(99.7), 99)
		Nil(R.Price(0), "prix pas lu")
		Nil(R.Price(-5))
		Nil(R.Price("99"))
		Nil(R.Price(math.huge))
		Equal(R.Group(1200), "1\u{202F}200")
		Equal(R.Group(99), "99")
		Equal(R.Group(1000000), "1\u{202F}000\u{202F}000")
	end)

	test("boutique : possession nouvelle et aides de touches", function()
		local R = clientModule("RobuxShopRules")
		if R == nil then
			return
		end
		local before = R.OwnedSet(R.Layout({ offers = { { id = "Vip", available = true } } }, NOW, nil))
		local after = R.Layout({ offers = { { id = "Vip", owned = true } } }, NOW, nil)
		True(R.JustOwned(before, after, "Vip"), "VIP vient d'être acheté")
		True(not R.JustOwned(R.OwnedSet(after), after, "Vip"), "déjà possédé : pas de 2e fanfare")
		local hintWords = { Buy = "Acheter", Choose = "Choisir", Close = "Fermer", Click = "clic" }
		local hints = R.Hints(true, true, hintWords)
		Equal(#hints, 3)
		Equal(hints[#hints].pads[1], "ButtonB", "Rond ferme toujours")
		Equal(hints[#hints].keys[1], "Backspace", "Échap est réservé par Roblox")
		Equal(#R.Hints(false, false, hintWords), 1, "rien à acheter : seulement Fermer")
	end)

	test("quêtes du jour : assainissement, états et compte", function()
		local R = clientModule("DailyQuestsRules")
		if R == nil then
			return
		end
		local list = R.Sanitize({
			{ id = "a", titleKey = "QJ01", progress = 40, goal = 150, done = false, claimed = false },
			{ id = "b", titleKey = "QJ02", progress = 31, goal = 30, done = true, claimed = false, rewardText = "" },
			{ id = "c", titleKey = "QJ05", progress = 1, goal = 1, done = true, claimed = true },
			{ id = "a", titleKey = "QJ07", progress = 0, goal = 1 }, -- doublon
			{ id = 4, titleKey = "QJ07" },
			{ id = "d", titleKey = "QJ10", progress = -3, goal = 0 / 0 },
		})
		Equal(#list, 4)
		Equal(list[1].id, "a", "ordre reçu gardé")
		Equal(R.State(list[1]), "Progress")
		Equal(R.State(list[2]), "Ready")
		Equal(R.State(list[3]), "Claimed")
		Nil(list[2].rewardText, "récompense vide ignorée")
		Equal(list[4].progress, 0, "négatif -> 0")
		Equal(list[4].goal, 1, "objectif invalide -> 1")
		local count, goal = R.Count(list[2])
		Equal(count, 30, "jamais plus que l'objectif")
		Equal(goal, 30)
		-- Compte plein sans « done » du serveur : pas de « Réclamer » (le serveur décide).
		local full = R.Sanitize({ { id = "x", titleKey = "QJ01", progress = 200, goal = 150, done = false } })[1]
		Equal(R.State(full), "Progress")
		Equal(R.Share(full), 1)
		Equal(#R.Sanitize(nil), 0)
		local many = {}
		for index = 1, 10 do
			table.insert(many, { id = `q{index}`, titleKey = "QJ01", progress = 0, goal = 5 })
		end
		Equal(#R.Sanitize(many), R.MaxShown, "au plus MaxShown lignes")
	end)

	test("quêtes du jour : mise en avant, choix manette, réclamations nouvelles", function()
		local R = clientModule("DailyQuestsRules")
		if R == nil then
			return
		end
		local list = R.Sanitize({
			{ id = "a", titleKey = "QJ01", progress = 40, goal = 150 },
			{ id = "b", titleKey = "QJ10", progress = 45, goal = 50 },
			{ id = "c", titleKey = "QJ02", progress = 30, goal = 30, done = true },
		})
		Equal(R.Focus(list, nil), "c", "la quête à réclamer passe devant")
		Equal(R.Focus(list, "a"), "a", "la ligne choisie")
		Equal(R.Focus(list, "inconnue"), "c")
		Equal(R.FirstChoice(list), "c")
		Equal(R.ReadyCount(list), 1)
		local noReady = R.Sanitize({
			{ id = "a", titleKey = "QJ01", progress = 40, goal = 150 },
			{ id = "b", titleKey = "QJ10", progress = 45, goal = 50 },
		})
		Equal(R.Focus(noReady, nil), "b", "la plus avancée")
		Equal(R.FirstChoice(noReady), "a", "manette : la 1re ligne")
		Nil(R.Focus({}, nil))
		True(not R.AllClaimed({}), "vide n'est pas « tout fait »")
		local before = R.ClaimedSet(list)
		local after = R.Sanitize({
			{ id = "a", titleKey = "QJ01", progress = 40, goal = 150 },
			{ id = "b", titleKey = "QJ10", progress = 45, goal = 50 },
			{ id = "c", titleKey = "QJ02", progress = 30, goal = 30, done = true, claimed = true },
		})
		local newly = R.NewlyClaimed(before, after)
		Equal(#newly, 1)
		Equal(newly[1], "c")
		Equal(#R.NewlyClaimed(R.ClaimedSet(after), after), 0, "une seule fois")
		Equal(#R.NewlyClaimed({}, after), 0, "à l'ouverture : aucun tampon rejoué")
	end)

	test("quêtes du jour : remise à zéro, montants, aides", function()
		local R = clientModule("DailyQuestsRules")
		local Strings = clientModule("Strings")
		if R == nil or Strings == nil then
			return
		end
		Equal(R.Remaining(NOW + 100, NOW), 100)
		Equal(R.Remaining(NOW - 5, NOW), 0)
		Equal(R.Remaining(nil, NOW), 0)
		local h, m = R.Split(5 * 3600 + 12 * 60)
		Equal(h, 5)
		Equal(m, 12)
		h, m = R.Split(30)
		Equal(h, 0)
		Equal(m, 1, "minute arrondie au-dessus")
		Equal(Strings.QuestReset(5, 12), "Nouvelles quêtes dans 5 h 12 min")
		Equal(Strings.QuestReset(2, 0), "Nouvelles quêtes dans 2 h")
		Equal(Strings.QuestReset(0, 7), "Nouvelles quêtes dans 7 min")
		True(R.IsMoney("QJ20"))
		True(not R.IsMoney("QJ01"))
		Equal(R.Group(1500), "1\u{202F}500")
		Equal(Strings.QuestTitle("QJ01", "150"), "Accueille 150 skieurs")
		Equal(Strings.QuestTitle("ZZ99", "1"), "ZZ99", "clé inconnue visible, sans erreur")
		local hints = R.Hints(true, true, Strings.DailyQuests.Hints)
		Equal(hints[1].pads[1], "ButtonL1", "Histoire en 1er quand l'onglet existe")
		Equal(hints[#hints].pads[1], "ButtonB")
		Equal(#R.Hints(false, false, Strings.DailyQuests.Hints), 2, "choisir + fermer")
	end)

	test("célébration du pack : mode calme, pluie, confettis, touches", function()
		local R = clientModule("PackCelebrationRules")
		if R == nil then
			return
		end
		local calm = R.Plan(true)
		Equal(calm.confetti, 0, "Réduire les mouvements : aucun confetti")
		Equal(calm.coins, 0, "aucune pluie")
		True(not calm.rise and not calm.trail)
		local full = R.Plan(false)
		True(full.confetti <= 48 and full.coins <= 16, "budget PS5 et téléphone")
		True(full.autoClose > 0 and full.autoClose <= 15, "jamais bloquant")
		Equal(R.CoinDelay(1, 16), 0)
		True(math.abs(R.CoinDelay(16, 16) - R.RainSeconds) < 1e-9, "dernière pièce à RainSeconds")
		for index = 2, 16 do
			True(R.CoinDelay(index, 16) >= R.CoinDelay(index - 1, 16), "départs croissants")
		end
		Nil(R.CoinPitch(2), "un son sur deux")
		True((R.CoinPitch(15) :: number) <= 1.5)
		local a = R.Confetti(48, 7)
		local b = R.Confetti(48, 7)
		Equal(#a, 48)
		Equal(#R.Confetti(500), 48, "borné à 48")
		Equal(a[10].x, b[10].x, "déterministe")
		for _, piece in a do
			True(piece.x >= 0 and piece.x <= 1 and piece.color >= 1 and piece.color <= R.PaletteSize)
			local _, y = R.PieceAt(piece, R.ConfettiSeconds)
			True(y > 1.05, "tout est sorti de l'écran à la fin")
		end
		True(R.IsSkipKey("ButtonA") and R.IsSkipKey("ButtonB") and R.IsSkipKey("Backspace"))
		True(not R.IsSkipKey("Escape"), "Échap reste à Roblox")
		True(not R.IsSkipKey("W"))
	end)

	test("textes du lancement : courts, une ligne, aucun motif trompeur", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		local S = Strings.RobuxShop
		for _, id in { "Pack", "Vip", "X2" } do
			local offer = S.Offers[id]
			True(typeof(offer.Name) == "string" and length(offer.Name) <= 20, `{id} : nom court`)
			for _, line in offer.Lines do
				True(words(line) <= 7 and length(line) <= 36, `{id} : « {line} » tient sur une ligne`)
			end
			True(S.English.Offers[id] ~= nil, `{id} : anglais`)
		end
		Equal(#S.Offers.Pack.Lines, 5, "contenu du pack listé (DEC-107)")
		True(string.find(S.Timer, "{time}", 1, true) ~= nil)
		for _, text in { S.Timer, S.Once, S.Forever, Strings.PackCelebration.Title, Strings.PackCelebration.Line } do
			local lower = string.lower(text)
			for _, banned in { "dernière chance", "vite", "rate", "regrett", "seulement aujourd" } do
				True(string.find(lower, banned, 1, true) == nil, `« {text} » : pas de pression (« {banned} »)`)
			end
		end
		for index = 1, 27 do
			local key = string.format("QJ%02d", index)
			local text = Strings.Quests[key]
			True(typeof(text) == "string" and length(text) <= 40, `Quests.{key} présent et court`)
			True(typeof(Strings.Quests.English[key]) == "string", `Quests.English.{key}`)
		end
		local D = Strings.DailyQuests
		True(D.English ~= nil and D.English.Claim ~= nil)
		True(Strings.PackCelebration.English ~= nil)
	end)
end
