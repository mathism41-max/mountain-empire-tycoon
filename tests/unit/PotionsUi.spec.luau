--!strict
-- PotionsUi.spec : règles pures des écrans des objets à lancer (ui-ux, 2026-12-11 ; DEC-136 point 2) : proposition
-- après un coffre, onglets de la Boutique, place des minuteurs, états des lignes, durées, annonce de l'aurore
-- (UI/PotionsRules), 12 textes de refus FR et EN (UI/Strings.Potions, Strings.PotionRefusal), bandeau du serveur
-- (UI/ServerBannerRules, genres Aurora et AuroraAnon). Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-11, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ConsumableViewRules = require(Shared.Utilities.ConsumableViewRules)
local EconomyShop = require(Shared.Config.EconomyShop)
local ItemCapabilities = require(Shared.Config.ItemCapabilities)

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
		warn(`[PotionsUi.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

local WAIT = { Hours = "{h} h {m}", HoursOnly = "{h} h", Minutes = "{m} min", Seconds = "{s} s" }
local NOW = 1_000_000

-- Vue réelle (ConsumableViewRules.Build) : charges « chocolat|thermos|affiche », aurore possédée ou offerte.
local function viewOf(charges: string, extra: { [string]: any }?): any
	local snap: any = {
		potionCharges = charges,
		cocoaEnds = "0|0",
		speedEnds = 0,
		posterEnds = 0,
		auroraNext = 0,
		auroraOwned = false,
		auroraGift = false,
		radioOwned = false,
		radioGiftAt = 0,
		spendFactor = 1,
		skyUntil = 0,
		skyCalmUntil = 0,
		skyOwner = "",
	}
	for key, value in extra or {} do
		snap[key] = value
	end
	return ConsumableViewRules.Build(snap, NOW)
end

return function(test: TestKit.TestFn)
	local R = clientModule("PotionsRules")
	local Strings = clientModule("Strings")
	local Banner = clientModule("ServerBannerRules")
	if R == nil or Strings == nil or Banner == nil then
		return
	end
	local Bonuses = EconomyShop.ChestBonus.Bonuses

	test("proposition : bonus et objets à lancer, ordre figé, sans doublon", function()
		local list = R.Candidates({
			{ bonus = "Cocoa2", give = "Cocoa2" },
			{ bonus = "Aurora", give = "Aurora" },
			{ bonus = "Party", give = "Party" }, -- boost : pas une potion
			{ bonus = "Poster", give = "Shards40", reason = "Full" }, -- remplacé par des éclats
		}, {
			{ id = "PotionSpeed", duplicate = false },
			{ id = "PotionLuckCocoa", duplicate = true }, -- doublon de potion : une charge de plus, proposée
			{ id = "SkisAuroraPaint" },
		}, Bonuses)
		Equal(table.concat(list, ","), "PotionLuckCocoa,PotionSpeed,SkyAurora")
	end)

	test("proposition : aurore en doublon (éclats) jamais proposée ; entrées illisibles ignorées", function()
		Equal(#R.Candidates(nil, { { id = "SkyAurora", duplicate = true } }, Bonuses), 0)
		Equal(#R.Candidates("x", 42, Bonuses), 0)
		Equal(#R.Candidates({ { give = "Inconnu" }, 3, { give = 5 } }, { { id = 7 }, "y" }, Bonuses), 0)
		Equal(table.concat(R.Candidates(nil, { { id = "SkyAurora" } }, nil), ","), "SkyAurora")
	end)

	test("proposition : seulement ce qu'on peut lancer maintenant (vue réelle)", function()
		-- 1 chocolat, 0 thermos, 1 affiche ; 2 tasses déjà en cours : le chocolat est gardé sans question.
		local cupsFull = viewOf("1|0|1", { cocoaEnds = `{NOW + 300}|{NOW + 500}` })
		local offers = R.Offers({ "PotionLuckCocoa", "PotionSpeed", "PosterAdvert" }, function(id: string): boolean
			local ok = ConsumableViewRules.Check(cupsFull, id)
			return ok
		end)
		Equal(table.concat(offers, ","), "PosterAdvert")
		-- Une erreur dans le contrôle ne casse rien : l'objet n'est pas proposé.
		Equal(#R.Offers({ "PotionSpeed" }, function(): boolean
			error("boom")
		end), 0)
		-- ItemsV7 éteint (charges absentes) : rien.
		local off = ConsumableViewRules.Build({} :: any, NOW)
		Equal(#R.Offers({ "PotionLuckCocoa", "SkyAurora" }, function(id: string): boolean
			local ok = ConsumableViewRules.Check(off, id)
			return ok
		end), 0)
	end)

	-- Relecture QA ItemsV7 (2026-12-11, S2) : la proposition s'ouvre dans la même image que la fin de la révélation ;
	-- une Croix tapée pour passer l'ouverture ne doit rien lancer.
	test("proposition : « lancer » armé après un délai (Croix de l'ouverture ignorée)", function()
		local arm = R.OfferArmSeconds
		True(typeof(arm) == "number" and arm >= 0.4 and arm <= 1, `délai raisonnable ({arm} s)`)
		Equal(R.OfferArmed(100, 100), false, "même image que l'ouverture")
		Equal(R.OfferArmed(100, 100 + 0.05), false, "Croix tapée 50 ms après")
		Equal(R.OfferArmed(100, 100 + arm - 0.01), false, "juste avant le délai")
		Equal(R.OfferArmed(100, 100 + arm), true, "au délai")
		Equal(R.OfferArmed(100, 105), true, "bien après")
		Equal(R.OfferArmed(-math.huge, 100), true, "jamais ouverte : sans effet (bouton caché)")
		Equal(R.OfferArmed(0 / 0, 100), false, "horloge illisible : rien")
		Equal(R.OfferArmed(nil, 100), false)
		Equal(R.OfferArmed(100, nil), false)
		Equal(R.OfferArmed(100, 100.2, 0.1), true, "délai donné")
	end)

	test("onglets de la Boutique : suivant / précédent parmi ceux qui existent, en boucle", function()
		local order = { "Daily", "Chests", "Potions" }
		local all = function(): boolean
			return true
		end
		local noChests = function(tab: string): boolean
			return tab ~= "Chests"
		end
		Equal(R.NextTab(order, "Daily", 1, all), "Chests")
		Equal(R.NextTab(order, "Daily", -1, all), "Potions")
		Equal(R.NextTab(order, "Potions", 1, all), "Daily")
		Equal(R.NextTab(order, "Daily", 1, noChests), "Potions")
		Equal(R.NextTab(order, "Potions", -1, noChests), "Daily")
		Nil(
			R.NextTab(order, "Daily", 1, function(tab: string): boolean
				return tab == "Daily"
			end),
			"un seul onglet : aucun glyphe, rien à changer"
		)
		Nil(R.NextTab(order, "Inconnu", 1, all))
	end)

	test("minuteurs : sous les plaques, sous le bandeau des soirs s'il est plus bas, cachés sans plaques", function()
		Nil(R.TimerSlot(nil, 300, 8), "HUD caché")
		local plain = R.TimerSlot({ right = 1200, bottom = 100 }, nil, 8)
		Equal(plain.right, 1200)
		Equal(plain.top, 108)
		local evening = R.TimerSlot({ right = 1200, bottom = 100 }, 190, 8)
		Equal(evening.top, 198, "sous le bandeau des soirs")
		local above = R.TimerSlot({ right = 1200, bottom = 100 }, 60, 8)
		Equal(above.top, 108, "un bandeau plus haut ne remonte pas la rangée")
		Equal(R.TimerSlot({ right = 1, bottom = 100 }, 0 / 0, 8).top, 108, "NaN ignoré")
	end)

	test("minuteurs : tasses, thermos, affiche puis l'aurore du serveur ; rien éteint", function()
		local v = viewOf("0|0|0", {
			cocoaEnds = `{NOW + 120}|{NOW + 480}`,
			speedEnds = NOW + 900,
			posterEnds = NOW - 5, -- fini
			skyUntil = NOW + 400,
			skyCalmUntil = NOW + 1600,
			skyOwner = "Lea",
		})
		local chips = R.Chips(v, NOW)
		local keys = {}
		for _, chip in chips do
			table.insert(keys, chip.key)
		end
		Equal(table.concat(keys, ","), "PotionLuckCocoa:1,PotionLuckCocoa:2,PotionSpeed:0,Aurora")
		True(chips[4].shared, "aurore : effet du serveur")
		Equal(R.Share(chips[1], NOW), 120 / (EconomyShop.Surprises.CocoaMinutes * 60))
		Equal(R.Share(chips[4], NOW), 0, "aurore sans jauge")
		Equal(#R.Chips(ConsumableViewRules.Build({} :: any, NOW), NOW), 0)
		Equal(#R.Chips(nil, NOW), 0)
	end)

	test("durées : horloge et attentes longues", function()
		Equal(R.Clock(0), "0:00")
		Equal(R.Clock(9.2), "0:10")
		Equal(R.Clock(605), "10:05")
		Equal(R.Clock(3723), "1:02:03")
		Equal(R.Clock(-5), "0:00")
		Equal(R.Wait(45, WAIT), "45 s")
		Equal(R.Wait(61, WAIT), "2 min")
		Equal(R.Wait(3600, WAIT), "1 h")
		Equal(R.Wait(3 * 3600 + 11 * 60 + 30, WAIT), "3 h 12")
		Equal(R.Wait(3 * 3600 + 5 * 60, WAIT), "3 h 05")
	end)

	test("lignes : potion prête, en cours, aucune, aurore offerte, en recharge, ciel calme, ciel actif", function()
		local v = viewOf("2|0|1", { cocoaEnds = `{NOW + 300}|0`, posterEnds = NOW + 1800 })
		local cocoa = R.PotionRow(v.potions[1], NOW, v.cocoaCups)
		Equal(cocoa.kind, "Active")
		Equal(cocoa.cups, 1)
		True(cocoa.canUse, "une 2e tasse est possible")
		Equal(R.PotionRow(v.potions[2], NOW, v.cocoaCups).kind, "None")
		local poster = R.PotionRow(v.potions[3], NOW, v.cocoaCups)
		Equal(poster.kind, "Active")
		Equal(poster.refusal, "AtMax", "affiche déjà à 30 min")
		local ready = R.PotionRow(viewOf("1|0|0").potions[1], NOW, 0)
		Equal(ready.kind, "Ready")

		Equal(R.AuroraRow(viewOf("0|0|0").aurora, NOW).kind, "None")
		Equal(R.AuroraRow(viewOf("0|0|0", { auroraGift = true }).aurora, NOW).kind, "Gift")
		local recharge = R.AuroraRow(viewOf("0|0|0", { auroraOwned = true, auroraNext = NOW + 7200 }).aurora, NOW)
		Equal(recharge.kind, "Recharging")
		Equal(recharge.seconds, 7200)
		local calm = R.AuroraRow(viewOf("0|0|0", { auroraOwned = true, skyCalmUntil = NOW + 600 }).aurora, NOW)
		Equal(calm.kind, "Resting")
		local sky = R.AuroraRow(viewOf("0|0|0", { skyUntil = NOW + 300, skyCalmUntil = NOW + 1500 }).aurora, NOW)
		Equal(sky.kind, "Sky")
		Equal(sky.seconds, 300)
	end)

	test("aurore : nouvelle aurore seulement, et qui l'a lancée", function()
		True(R.AuroraStarted(0, NOW + 600, NOW), "début")
		True(not R.AuroraStarted(NOW + 600, NOW + 600, NOW), "même aurore (arrivée sur le serveur)")
		True(not R.AuroraStarted(NOW + 500, NOW + 600, NOW), "une aurore brillait déjà")
		True(not R.AuroraStarted(NOW + 600, 0, NOW), "fin")
		True(R.AuroraStarted(NOW - 100, NOW + 600, NOW), "nouvelle après une ancienne finie")
		Equal(R.AuroraAuthor("Lea", { "Max", "max_42" }, false), "Other")
		Equal(R.AuroraAuthor("Max", { "Max", "max_42" }, false), "Self")
		Equal(R.AuroraAuthor("Lea", { "Max" }, true), "Self")
		Equal(R.AuroraAuthor("?", { "Max" }, false), "Anon")
		Equal(R.AuroraAuthor(nil, { "Max" }, false), "Anon")
	end)

	test("bandeau du serveur : aurore avec et sans nom, plus importante qu'un diamant", function()
		local text = Banner.Text({ kind = "Aurora", playerName = "Lea" }, Strings.Banner)
		True(text ~= nil and string.find(text, "Lea", 1, true) ~= nil, "nom du joueur")
		True(Banner.Text({ kind = "AuroraAnon", playerName = "—" }, Strings.Banner) ~= nil, "sans nom")
		True(Banner.Priority("Aurora") > Banner.Priority("DiamondFrost"))
		local state = Banner.NewState()
		Equal(Banner.Offer(state, { kind = "Aurora", playerName = "Lea" }, 0, 1, false), "Show")
	end)

	test("refus : les 12 codes ont un texte FR et EN, code inconnu = « Action impossible »", function()
		Equal(#R.RefusalCodes, 12)
		for _, code in R.RefusalCodes do
			for _, english in { false, true } do
				local text = Strings.PotionRefusal(code, "3 h 12", english)
				True(typeof(text) == "string" and #text > 3, `{code} ({if english then "EN" else "FR"})`)
				True(string.find(text, "{", 1, true) == nil, `{code} : aucun gabarit restant`)
			end
		end
		Equal(R.RefusalKey("UnknownPotion"), "Invalid")
		Equal(R.RefusalKey(nil), "Invalid")
		Equal(R.RefusalKey("CupsFull"), "CupsFull")
		True(string.find(Strings.PotionRefusal("Recharging", "3 h 12"), "3 h 12", 1, true) ~= nil, "attente écrite")
		local noTime = Strings.PotionRefusal("Recharging", nil)
		True(string.find(noTime, "{", 1, true) == nil and string.find(noTime, "()", 1, true) == nil, "sans attente")
		Equal(Strings.PotionRefusal("Inconnu" :: any, nil), Strings.Potions.Refusals.Invalid)
	end)

	test("textes : effets et messages remplis depuis la Config, FR et EN", function()
		for _, id in R.Order do
			local values = R.EffectValues(id, ItemCapabilities.Potions, EconomyShop.Surprises)
			for _, P in { Strings.Potions, Strings.Potions.English } do
				for _, group in { P.Effects, P.Done } do
					local text = Strings.Fill(group[id], values)
					True(string.find(text, "{", 1, true) == nil, `{id} : aucun gabarit restant ({text})`)
				end
				True(typeof(P.Names[id]) == "string" and typeof(P.Verbs[id]) == "string", `{id} : nom et verbe`)
			end
		end
		local cocoa = Strings.Fill(
			Strings.Potions.Effects.PotionLuckCocoa,
			R.EffectValues("PotionLuckCocoa", ItemCapabilities.Potions, EconomyShop.Surprises)
		)
		True(string.find(cocoa, tostring(EconomyShop.Surprises.CocoaPct), 1, true) ~= nil, "chocolat : % de la Config")
		Equal(Strings.Refonte.Daily.Tabs.Potions, "Potions")
	end)
end
