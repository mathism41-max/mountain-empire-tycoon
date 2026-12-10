--!strict
-- ChestLaunchUi.spec : coffres du lancement côté interface (DEC-123, relecture QA du 2026-12-10) : UI/ChestLaunchRules (prix « 12 345 € », état du bouton d'achat : prêt, solde insuffisant avec le manque exact, en cours, restreint ; texte des refus du serveur ; coffre de glace du cadeau du jour) et UI/ChestOddsRules (QA m-4 : pourcentage de l'objet secret ; QA m-8 : délai d'attente et repli sur les chances par rareté de la Config), textes Strings (achat, délai, titre VIP). Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-10, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local NBSP = "\u{00A0}"
local NNBSP = "\u{202F}"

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
		warn(
			`[ChestLaunchUi.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`
		)
		return nil
	end
	return (require :: any)(found)
end

local function euros(text: string): string
	return text .. NBSP .. "€"
end

return function(test: TestKit.TestFn)
	test("prix : groupes U+202F, espace insécable avant €, euros entiers (DEC-126 : 1 unité = 1 €)", function()
		local L = clientModule("ChestLaunchRules")
		if L == nil then
			return
		end
		Equal(L.Euros(1_234_500), euros(`1{NNBSP}234{NNBSP}500`), "« 1 234 500 € »")
		Equal(L.Euros(12_345), euros(`12{NNBSP}345`), "« 12 345 € »")
		Equal(L.Euros(1_234_505), euros(`1{NNBSP}234{NNBSP}505`), "jamais de centimes")
		Equal(L.Euros(40), euros("40"))
		Equal(L.Euros(100), euros("100"))
		Equal(L.Euros(999), euros("999"))
		Equal(L.Euros(1_000), euros(`1{NNBSP}000`))
		Equal(L.Euros(123_456_789_012), euros(`123{NNBSP}456{NNBSP}789{NNBSP}012`), "grand montant, aucun arrondi")
		Equal(L.Euros(0), euros("0"))
		Equal(L.Euros(-500), euros("0"), "négatif")
		Equal(L.Euros(0 / 0), euros("0"), "NaN")
		Equal(L.Euros("12"), euros("0"), "pas un nombre")
		Equal(L.Euros(150_099.9), euros(`150{NNBSP}099`), "unité entière, jamais arrondi vers le haut")
	end)

	test("prix lu du serveur : entier ≥ 1, sinon pas en vente", function()
		local L = clientModule("ChestLaunchRules")
		if L == nil then
			return
		end
		Nil(L.Price(nil))
		Nil(L.Price(0))
		Nil(L.Price(-100))
		Nil(L.Price(0 / 0))
		Nil(L.Price(math.huge))
		Nil(L.Price(2 ^ 53 + 2))
		Nil(L.Price("1500"))
		Equal(L.Price(150_000), 150_000)
		Equal(L.Price(150_000.7), 150_000)
	end)

	test("manque exact : centimes compris, jamais moins que la vérité", function()
		local L = clientModule("ChestLaunchRules")
		if L == nil then
			return
		end
		Equal(L.Missing(150_000, 120_000), 30_000)
		Equal(L.Missing(150_000, 149_960), 40)
		Equal(L.Missing(150_000, 150_000), 0)
		Equal(L.Missing(150_000, 999_999), 0)
		Equal(L.Missing(150_000, nil), 150_000, "solde inconnu : tout manque (le serveur décide)")
		Equal(L.Missing(150_000, -50), 150_000)
		Equal(L.Missing(nil, 0), 0, "prix inconnu : pas d'achat, pas de manque")
		Equal(L.Missing(150_000, 120_000.9), 30_000, "solde fractionnaire arrondi vers le bas")
	end)

	test("état du bouton d'achat : caché, restreint, en cours, solde insuffisant, prêt", function()
		local L = clientModule("ChestLaunchRules")
		local Strings = clientModule("Strings")
		if L == nil or Strings == nil then
			return
		end
		local B = Strings.Chest.Buy
		local restricted = Strings.Odds.Restricted
		local hidden = L.View({ price = nil, balance = 1e9 }, B, restricted)
		Equal(hidden.state, "Hidden")
		Equal(hidden.enabled, false)
		local region = L.View({ price = 150_000, balance = 1e9, restricted = true, pending = true }, B, restricted)
		Equal(region.state, "Restricted", "la région passe avant tout")
		Equal(region.text, restricted, "message bienveillant déjà écrit")
		Equal(region.enabled, false)
		local pending = L.View({ price = 150_000, balance = 1e9, pending = true }, B, restricted)
		Equal(pending.state, "Pending")
		Equal(pending.text, B.Pending)
		Equal(pending.enabled, false)
		local funds = L.View({ price = 150_000, balance = 120_000 }, B, restricted)
		Equal(funds.state, "Funds")
		Equal(funds.enabled, false, "grisé")
		Equal(funds.text, `Acheter · {euros(`150{NNBSP}000`)}`, "le prix reste écrit sur le bouton")
		Equal(funds.note, `Il te manque {euros(`30{NNBSP}000`)}`)
		local cents = L.View({ price = 150_000, balance = 149_960 }, B, restricted)
		Equal(cents.note, `Il te manque {euros("40")}`, "manque exact")
		local ready = L.View({ price = 150_000, balance = 150_000 }, B, restricted)
		Equal(ready.state, "Ready")
		Equal(ready.enabled, true)
		Nil(ready.note)
		Equal(ready.price, 150_000)
	end)

	test("refus du serveur : région, manque exact, raisons connues, repli", function()
		local L = clientModule("ChestLaunchRules")
		local Strings = clientModule("Strings")
		if L == nil or Strings == nil then
			return
		end
		local B = Strings.Chest.Buy
		local restricted = Strings.Odds.Restricted
		local called: string? = nil
		local function fallback(code: string?): string
			called = code
			return "repli"
		end
		Equal(L.RefusalText("RegionRestricted", B, restricted, 150_000, 0, fallback), restricted)
		Equal(L.RefusalText("Funds", B, restricted, 150_000, 100_000, fallback), `Il te manque {euros(`50{NNBSP}000`)}`)
		Equal(L.RefusalText("Funds", B, restricted, nil, 100_000, fallback), B.Errors.Funds, "prix inconnu")
		Equal(
			L.RefusalText("Funds", B, restricted, 150_000, 200_000, fallback),
			B.Errors.Funds,
			"solde changé entre-temps"
		)
		Equal(L.RefusalText("Locked", B, restricted, 150_000, 0, fallback), B.Errors.Locked)
		Equal(L.RefusalText("Cap", B, restricted, 150_000, 0, fallback), B.Errors.Cap)
		Nil(called, "raisons connues : pas de repli")
		Equal(L.RefusalText("Rate", B, restricted, 150_000, 0, fallback), "repli")
		Equal(called, "Rate")
		Equal(L.RefusalText(nil, B, restricted, 150_000, 0, fallback), B.Errors.Unavailable, "sans code")
	end)

	test("cadeau du jour : coffre de glace annoncé par DailyIce", function()
		local L = clientModule("ChestLaunchRules")
		local Strings = clientModule("Strings")
		if L == nil or Strings == nil then
			return
		end
		local D = Strings.Refonte.Daily
		local epic = L.IceGift("IceEpic", false, D)
		True(epic ~= nil)
		Equal(epic.kind, "IceEpic")
		Equal(epic.label, "Coffre de glace")
		Equal(epic.alone, false)
		local key = L.IceGift("IceKey", true, D)
		Equal(key.kind, "IceKey")
		Equal(key.label, "Clé de glace")
		Nil(L.IceGift("", false, D), "aucun coffre de glace")
		Nil(L.IceGift(nil, false, D), "attribut absent (coffres éteints)")
		Nil(L.IceGift("Glow", false, D), "valeur inconnue")
		Equal(L.GiftText("Argent + Vitesse", epic), "Argent + Vitesse + Coffre de glace", "1er cadeau : en plus")
		Equal(L.GiftText("Argent", key), "Clé de glace", "2e cadeau : la clé seule")
		Equal(L.GiftText("Argent", nil), "Argent")
		Equal(L.GiftText("", epic), "Coffre de glace")
		-- « alone » vient de DailyRules.IceGift (même règle que le serveur) : depuis le 2026-12-10 soir (CALENDRIER_CADEAUX
		-- §11), 1er cadeau sans glace, 2e (Épique+) et 3e (clé) seuls, 14e en plus.
		local DailyRules = require(ReplicatedStorage.Shared.Utilities.DailyRules) :: any
		local floor1 = DailyRules.IceGift(0)
		local floor2, alone2 = DailyRules.IceGift(1)
		local floor3, alone3 = DailyRules.IceGift(2)
		Equal(floor1, nil)
		Equal(floor2, "Epic")
		Equal(alone2, true)
		Equal(floor3, "Legendary")
		Equal(alone3, true)
	end)

	test("scène d'ouverture : titre du coffre de glace d'après son plancher", function()
		local L = clientModule("ChestLaunchRules")
		local Strings = clientModule("Strings")
		if L == nil or Strings == nil then
			return
		end
		local I = Strings.Chest.Ice
		Equal(L.IceTitle("Epic", I), "Coffre de glace · Épique ou mieux")
		Equal(L.IceTitle("Legendary", I), "Clé de glace · Légendaire ou mieux")
		Equal(L.IceTitle("Divine", I), I.Other, "plancher inconnu : titre générique")
		Nil(L.IceTitle(nil, I), "coffre ordinaire")
		Nil(L.IceTitle("", I))
	end)

	test("QA m-4 : l'objet secret affiche aussi un pourcentage", function()
		local R = clientModule("ChestOddsRules")
		local Strings = clientModule("Strings")
		if R == nil or Strings == nil then
			return
		end
		Equal(R.OneInPct(13_000), "0,0076923" .. NBSP .. "%", "exemple du QA")
		Equal(R.OneInPct(50), "2" .. NBSP .. "%")
		Equal(R.OneInPct(0), "0" .. NBSP .. "%")
		Equal(R.OneInPct(0 / 0), "0" .. NBSP .. "%")
		Equal(R.OneInPct(13_000, true), "0.0076923%", "anglais")
		local line = Strings.Fill(Strings.Chest.SecretOdds, { n = R.Group(13_000), pct = R.OneInPct(13_000) })
		Equal(line, `En plus de l'objet : objet secret, 1 sur 13{NNBSP}000, soit 0,0076923{NBSP}%`)
		Nil(string.find(line, "{", 1, true), "aucun champ oublié")
	end)

	test("QA m-8 : délai d'attente et repli sur les chances par rareté de la Config", function()
		local R = clientModule("ChestOddsRules")
		local Strings = clientModule("Strings")
		if R == nil or Strings == nil then
			return
		end
		Equal(R.LoadTimeout, 5)
		local view = R.FromConfig(
			"Alpine",
			{ Common = 5500, Rare = 3000, Epic = 1100, Legendary = 330, Mythic = 60, Divine = 10 }
		)
		True(view ~= nil)
		Equal(view.kind, "Alpine")
		Equal(#view.rarities, 6)
		Equal(view.rarities[1].rarity, "Common", "ordre de Config/Rarities")
		Near(view.rarities[1].pct, 55, 1e-9)
		Near(view.rarities[6].pct, 0.1, 1e-9)
		Equal(#view.rarities[1].items, 0, "aucune liste d'objets : chances par rareté seulement")
		Nil(view.pity, "pas de garantie sur le repli (chances de base)")
		Equal(view.restricted, false)
		local rows = R.Rows(view, Strings.Odds, Strings.Rarity, function(id: string): string
			return id
		end)
		Equal(#rows, 6, "une ligne par rareté")
		for _, row in rows do
			Equal(row.kind, "Group")
			Nil(row.detail)
		end
		Equal(R.BuyArea(view, false), "None", "jamais d'achat sur le repli")
		Nil(R.FromConfig("Alpine", nil))
		Nil(R.FromConfig("Alpine", {}), "aucune chance : rien à montrer")
		Nil(R.FromConfig("Alpine", { Common = 0 / 0 }))
		-- Chaque coffre de la Config : total 100 % (aucune rareté oubliée par le repli).
		local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop) :: any
		for _, spec in EconomyShop.Chests do
			local fallback = R.FromConfig(spec.kind, spec.odds)
			True(fallback ~= nil, `repli de {spec.kind}`)
			local total = 0
			for _, rarity in fallback.rarities do
				total += rarity.pct
			end
			Near(total, 100, 1e-6, `total du repli de {spec.kind}`)
		end
	end)

	test("délais bornés", function()
		local L = clientModule("ChestLaunchRules")
		if L == nil then
			return
		end
		True(L.PendingTimeout >= 5 and L.PendingTimeout <= 30, "achat en cours : ni trop court ni bloqué")
	end)

	test("textes : achat neutre, délai FR/EN, titre VIP, cadeau de glace", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		local B = Strings.Chest.Buy
		True(string.find(B.Label, "{price}", 1, true) ~= nil, "le prix est dans le bouton")
		True(string.find(B.Missing, "{amount}", 1, true) ~= nil)
		local function neutral(node: any, path: string)
			if typeof(node) == "string" then
				Nil(string.find(node, "!", 1, true), `{path} : aucun point d'exclamation sur l'achat`)
				Nil(string.find(string.lower(node), "plus que", 1, true), `{path} : aucun « plus que »`)
			elseif typeof(node) == "table" then
				for key, value in node do
					neutral(value, `{path}.{key}`)
				end
			end
		end
		neutral(B, "Chest.Buy")
		neutral(Strings.Chest.Ice, "Chest.Ice")
		Equal(Strings.Odds.Timeout, "Chances indisponibles pour le moment.")
		True(typeof(Strings.Odds.TimeoutFallback) == "string")
		True(typeof(Strings.Odds.English.Timeout) == "string")
		True(typeof(Strings.Odds.English.TimeoutFallback) == "string")
		Equal(Strings.RobuxShop.VipTitle, "VIP")
		Equal(Strings.RobuxShop.English.VipTitle, "VIP")
		local D = Strings.Refonte.Daily
		Equal(D.IceChest, "Coffre de glace")
		Equal(D.IceKey, "Clé de glace")
		Equal(D.IceDetails, "Détails", "un MOT, pas un (i)")
		for _, device in { "Gamepad", "KeyboardMouse", "Touch" } do
			True(string.find(Strings.Chest.PickerHint[device], "acheter", 1, true) ~= nil, `aide du menu ({device})`)
		end
	end)
end
