--!strict
-- ChestBonus.spec : DEC-136 point 2 (docs/design/BONUS_COFFRES.md §7, critères 1 à 12) : 1 objet + 1 bonus par coffre ; tables de la Config = simulateur ; liste affichée = tirage ; replis en éclats ; plafond d'argent du jour ; bon de −20 % éteint ; sauvegarde `cb` ; Remote ConsumableUse. Propriétaire : lead-luau-developer.
-- Références : Config/EconomyShop.ChestBonus, Utilities/ChestBonusRules, Utilities/CollectionSave (`cb`),
-- Utilities/PotionRules.ValidUse, Services/ChestBonusService. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local ChestBonus = require(ReplicatedStorage.Shared.Types.ChestBonus)
local ChestBonusRules = require(ReplicatedStorage.Shared.Utilities.ChestBonusRules)
local CollectionSave = require(ReplicatedStorage.Shared.Utilities.CollectionSave)
local EconomyProgression = require(ReplicatedStorage.Shared.Config.EconomyProgression)
local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop)
local ItemCapabilities = require(ReplicatedStorage.Shared.Config.ItemCapabilities)
local PotionRules = require(ReplicatedStorage.Shared.Utilities.PotionRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil, Near = TestKit.Equal, TestKit.True, TestKit.Nil, TestKit.Near

local NOW = 1_800_000_000
local CB = EconomyShop.ChestBonus
local VIEW_KINDS = { "Pine", "Alpine", "Summit", "Glow", "IceEpic", "IceKey" }

-- Contexte d'un joueur « tout est possible » (réserve vide, aucune charge, ItemsV7 allumé, rien de prêt).
local function context(overrides: { [string]: any }?): ChestBonus.BonusContext
	local potionRoom: { [string]: number } = {}
	for _, id in CollectionSave.PotionIds do
		potionRoom[id] = EconomyShop.Surprises.PotionStackMax
	end
	local ctx: ChestBonus.BonusContext = {
		now = NOW,
		state = ChestBonusRules.NewState(),
		couponEnabled = CB.CouponEnabled,
		itemsOn = true,
		auroraOwnedReady = false,
		boostRoom = { Party = 5, Speed = 5 },
		potionRoom = potionRoom,
	}
	for key, value in overrides or {} do
		(ctx :: any)[key] = value
	end
	return ctx
end

-- Config avec le bon allumé (copie : la Config réelle reste gelée et éteinte).
local function couponOn(): typeof(CB)
	local copy = table.clone(CB)
	copy.CouponEnabled = true
	return copy
end

-- Module client UI/Strings (même recherche que Respec.spec).
local function clientStrings(): any
	local found = ServerStorage:FindFirstChild("ClientStrings")
	if found == nil then
		local mapped = ServerStorage:FindFirstChild("ClientUI")
		found = if mapped then mapped:FindFirstChild("Strings") else nil
	end
	if found == nil then
		local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		local ui = if client then client:FindFirstChild("UI") else nil
		found = if ui then ui:FindFirstChild("Strings") else nil
	end
	if found == nil or not found:IsA("ModuleScript") then
		warn("[ChestBonus.spec] UI/Strings introuvable : tests des textes ignorés")
		return nil
	end
	return (require :: any)(found)
end

local function moneyOf(key: string): number
	local spec = ChestBonusRules.Spec(key)
	return if spec then spec.moneyTenths else 0
end

return function(test: TestKit.TestFn)
	test("Config : cohérente (tables à 1 000, replis en éclats, ×2 au plus, Fête × affiche <= ×2,40)", function()
		local problems = ChestBonusRules.Check(
			nil,
			EconomyProgression.Boosts.Party.Multiplier,
			ItemCapabilities.Potions.AffluencePct
		)
		Equal(#problems, 0, table.concat(problems, " ; "))
		Equal(CB.MaxMultiplier, 2, "pas de ×3 au lancement (DEC-136 question a)")
		True(EconomyProgression.Boosts.Party.Multiplier <= 2, "Fête ×2 au plus")
		Near(EconomyProgression.Boosts.Party.Multiplier * (1 + ItemCapabilities.Potions.AffluencePct / 100), 2.4, 1e-9)
		-- Contrôle négatif : une Fête ×3 serait refusée.
		True(#ChestBonusRules.Check(nil, 3, 20) > 0, "×3 refusé")
	end)

	test("Config = simulateur (BONUS_COFFRES §3) : tables, argent, plafond, replis", function()
		local function same(tableKey: string, expected: { { any } })
			local lines = CB.Tables[tableKey]
			Equal(#lines, #expected, `{tableKey} : nombre de lignes`)
			for index, pair in expected do
				Equal(lines[index].bonus, pair[1], `{tableKey} ligne {index}`)
				Equal(lines[index].weight, pair[2], `{tableKey} poids {index}`)
			end
		end
		same("Pine", { { "Speed", 700 }, { "Shards5", 200 }, { "Cocoa", 100 } })
		same("Alpine", { { "Cocoa", 350 }, { "Speed", 300 }, { "Shards10", 250 }, { "Party", 100 } })
		same("Summit", { { "Party", 300 }, { "Coupon", 250 }, { "Speed", 250 }, { "Shards40", 200 } })
		same("SummitNoCoupon", { { "Party", 340 }, { "Speed", 440 }, { "Shards40", 220 } })
		same("Glow", { { "Aurora", 300 }, { "Cocoa2", 300 }, { "Shards120", 250 }, { "Party", 150 } })
		same("IceKey", { { "Poster", 400 }, { "BigParty", 350 }, { "Shards250", 250 } })
		Equal(CB.DailyMoneyTenths, 60, "6 min par jour")
		Equal(moneyOf("Party"), 30)
		Equal(moneyOf("BigParty"), 60)
		Equal(moneyOf("Poster"), 30)
		Equal(moneyOf("Coupon"), 5)
		for _, key in { "Party", "BigParty", "Poster", "Coupon" } do
			Equal((ChestBonusRules.Spec(key) :: any).fallback, "Shards40", `{key} -> 40 éclats`)
		end
		Equal((ChestBonusRules.Spec("Aurora") :: any).fallback, "Shards60", "aurore prête -> 60 éclats")
		Equal((ChestBonusRules.Spec("BigParty") :: any).amount, 2, "Grande Fête = 2 charges de Fête")
		True(2 * EconomyProgression.Boosts.Party.DurationSeconds <= EconomyProgression.Boosts.Party.MaxRemainingSeconds)
	end)

	test("Bon éteint au lancement (DEC-136 question c) : le Sommet tire la table SummitNoCoupon", function()
		Equal(CB.CouponEnabled, false)
		local key, lines = ChestBonusRules.TableFor("Summit")
		Equal(key, "SummitNoCoupon")
		assert(lines, "table")
		for _, entry in lines do
			True(entry.bonus ~= "Coupon", "aucun bon dans la table du lancement")
		end
		Equal((ChestBonusRules.TableFor("Summit", couponOn())), "Summit", "bon allumé : table du document")
		-- Le bon éteint ne change ni le prix ni le solde.
		Equal(ChestBonusRules.CouponActive({ day = 0, moneyTenths = 0, couponLeft = 1_800, aurora = 0 }), false)
	end)

	test("Tables par genre (coffre de glace Épique+ = table de l'aurore, clé = sa table)", function()
		Equal((ChestBonusRules.TableFor("Pine")), "Pine")
		Equal((ChestBonusRules.TableFor("Alpine")), "Alpine")
		Equal((ChestBonusRules.TableFor("Glow")), "Glow")
		Equal((ChestBonusRules.TableFor("IceEpic")), "Glow")
		Equal((ChestBonusRules.TableFor("IceKey")), "IceKey")
		Nil((ChestBonusRules.TableFor("Nope")))
	end)

	test("Critère 1 et 11 : un bonus à chaque coffre, jamais « rien », jamais d'argent versé", function()
		local rng = Random.new(1)
		for _, viewKind in VIEW_KINDS do
			for _ = 1, 200 do
				local result = ChestBonusRules.Draw(viewKind, context(), rng)
				assert(result, `bonus attendu ({viewKind})`)
				local spec = ChestBonusRules.Spec(result.give)
				assert(spec, `bonus connu ({result.give})`)
				True(table.find({ "Boost", "Potion", "Aurora", "Coupon", "Shards" }, spec.effect) ~= nil)
			end
		end
	end)

	test("Critère 2 : 100 000 tirages par table, fréquences à 0,5 point des chances affichées", function()
		for _, viewKind in VIEW_KINDS do
			local rng = Random.new(20261211)
			local _, lines = ChestBonusRules.TableFor(viewKind)
			assert(lines, viewKind)
			local hits: { [string]: number } = {}
			local n = 100_000
			for _ = 1, n do
				local picked = ChestBonusRules.Pick(lines, rng:NextInteger(1, ChestBonusRules.TotalWeight)) :: string
				hits[picked] = (hits[picked] or 0) + 1
			end
			local view = ChestBonusRules.View(viewKind, context()) :: ChestBonus.BonusView
			local total = 0
			for _, line in view.lines do
				total += line.pct
				Near(100 * (hits[line.bonus] or 0) / n, line.pct, 0.5, `{viewKind} {line.bonus}`)
			end
			Near(total, 100, 1e-9, `{viewKind} : total 100 %`)
		end
	end)

	test("Afficher = tirer : la ligne tirée est résolue comme la liste affichée (états variés)", function()
		local rng = Random.new(7)
		local states = {
			context(),
			context({ state = { day = ChestBonusRules.Day(NOW), moneyTenths = 60, couponLeft = 0, aurora = 0 } }),
			context({ state = { day = ChestBonusRules.Day(NOW), moneyTenths = 0, couponLeft = 0, aurora = 1 } }),
			context({ boostRoom = { Party = 1, Speed = 0 } }),
			context({ itemsOn = false }),
		}
		for _, ctx in states do
			for _, viewKind in VIEW_KINDS do
				local view = ChestBonusRules.View(viewKind, ctx) :: ChestBonus.BonusView
				local shown: { [string]: string } = {}
				for _, line in view.lines do
					shown[line.bonus] = line.give
				end
				for _ = 1, 50 do
					local result = ChestBonusRules.Draw(viewKind, ctx, rng) :: ChestBonus.BonusResult
					Equal(result.give, shown[result.bonus], `{viewKind} {result.bonus}`)
				end
			end
		end
	end)

	test("Critère 5 : plafond du jour atteint -> la ligne d'argent devient 40 éclats AVANT l'ouverture", function()
		local full =
			context({ state = { day = ChestBonusRules.Day(NOW), moneyTenths = 60, couponLeft = 0, aurora = 0 } })
		local view = ChestBonusRules.View("IceKey", full) :: ChestBonus.BonusView
		Equal(view.moneyLeftTenths, 0)
		for _, line in view.lines do
			if line.bonus == "Poster" or line.bonus == "BigParty" then
				Equal(line.give, "Shards40", line.bonus)
				Equal(line.reason, "DailyCap")
			else
				Nil(line.reason, line.bonus)
			end
		end
		-- Un jour plus tard : compteur remis à zéro.
		local nextDay = table.clone(full)
		nextDay.now = NOW + 86_400
		Equal(ChestBonusRules.Resolve("BigParty", nextDay), "BigParty")
		-- 4 min déjà données : une Fête (3 min) dépasserait 6 min -> éclats.
		local four =
			context({ state = { day = ChestBonusRules.Day(NOW), moneyTenths = 40, couponLeft = 0, aurora = 0 } })
		local give, reason = ChestBonusRules.Resolve("Party", four)
		Equal(give, "Shards40")
		Equal(reason, "DailyCap")
	end)

	test("Critère 7 : 20 clés de glace d'affilée, jamais plus de 6 min d'argent dans la journée", function()
		for seed = 1, 20 do
			local rng = Random.new(seed)
			local ctx = context()
			local money = 0
			for _ = 1, 20 do
				local result = ChestBonusRules.Draw("IceKey", ctx, rng) :: ChestBonus.BonusResult
				money += moneyOf(result.give)
				ctx = ChestBonusRules.Advance(ctx, result)
			end
			True(money <= CB.DailyMoneyTenths, `graine {seed} : {money} dixièmes`)
			Equal(ctx.state.moneyTenths, money, "compteur sauvegardé = argent donné")
		end
	end)

	test(
		"Critère 6 et règle 4 : aurore déjà prête, réserve pleine, potion au plafond, ItemsV7 éteint",
		function()
			local ready = context({ state = { day = 0, moneyTenths = 0, couponLeft = 0, aurora = 1 } })
			local give, reason = ChestBonusRules.Resolve("Aurora", ready)
			Equal(give, "Shards60")
			Equal(reason, "Ready")
			give, reason = ChestBonusRules.Resolve("Aurora", context({ auroraOwnedReady = true }))
			Equal(give, "Shards60", "aurore du catalogue prête")
			Equal(reason, "Ready")
			give, reason = ChestBonusRules.Resolve("BigParty", context({ boostRoom = { Party = 1, Speed = 5 } }))
			Equal(give, "Shards40", "Grande Fête : 2 places")
			Equal(reason, "Full")
			Equal((ChestBonusRules.Resolve("Party", context({ boostRoom = { Party = 1, Speed = 5 } }))), "Party")
			give, reason = ChestBonusRules.Resolve("Speed", context({ boostRoom = { Party = 5, Speed = 0 } }))
			Equal(give, "Shards5")
			Equal(reason, "Full")
			local room = context().potionRoom
			room.PotionLuckCocoa = 1
			give, reason = ChestBonusRules.Resolve("Cocoa2", context({ potionRoom = room }))
			Equal(give, "Shards30")
			Equal(reason, "Full")
			for key, expected in { Cocoa = "Shards15", Cocoa2 = "Shards30", Poster = "Shards40", Aurora = "Shards60" } do
				give, reason = ChestBonusRules.Resolve(key, context({ itemsOn = false }))
				Equal(give, expected, `{key} : ItemsV7 éteint`)
				Equal(reason, "Off")
			end
			-- Aurore donnée : la 2e du même lot devient des éclats.
			local ctx = ChestBonusRules.Advance(context(), { bonus = "Aurora", give = "Aurora" })
			Equal(ctx.state.aurora, 1)
			Equal((ChestBonusRules.Resolve("Aurora", ctx)), "Shards60")
		end
	)

	test(
		"Critère 9 : bon (allumé dans une copie) : −20 % arrondi en faveur du joueur, un seul, 30 min de jeu",
		function()
			local on = couponOn()
			Equal(ChestBonusRules.DiscountedPrice(1_000, on), 800)
			Equal(ChestBonusRules.DiscountedPrice(999, on), 799, "799,2 -> 799 (en faveur du joueur)")
			Equal(ChestBonusRules.DiscountedPrice(1, on), 0)
			-- Solde équivalent : tout prix dont la remise tient dans le solde passe le contrôle « Funds ».
			for _, cents in { 0, 1, 799, 800, 12_345 } do
				local balance = ChestBonusRules.CouponBalance(cents, on)
				True(ChestBonusRules.DiscountedPrice(balance, on) <= cents + 1, `solde {cents}`)
				True(ChestBonusRules.DiscountedPrice(balance + 2, on) > cents, `pas plus large ({cents})`)
			end
			local ctx = context({ couponEnabled = true })
			Equal((ChestBonusRules.Resolve("Coupon", ctx, on)), "Coupon")
			ctx = ChestBonusRules.Advance(ctx, { bonus = "Coupon", give = "Coupon" }, on)
			Equal(ctx.state.couponLeft, on.CouponPlaySeconds)
			True(ChestBonusRules.CouponActive(ctx.state, on))
			local give, reason = ChestBonusRules.Resolve("Coupon", ctx, on)
			Equal(give, "Shards40", "un 2e bon pendant un bon actif")
			Equal(reason, "Active")
			local worn = ChestBonusRules.TickCoupon(ctx.state, on.CouponPlaySeconds)
			Equal(worn.couponLeft, 0, "expiré après 30 min de jeu")
			Equal(ctx.state.couponLeft, on.CouponPlaySeconds, "copie : l'état d'entrée ne change pas")
			-- Bon éteint par la Config : ligne remplacée (« Off »).
			give, reason = ChestBonusRules.Resolve("Coupon", context())
			Equal(give, "Shards40")
			Equal(reason, "Off")
		end
	)

	test(
		"Sauvegarde `cb` : relue à l'identique, absente aux défauts, valeurs invalides bornées et comptées",
		function()
			local collection: { [string]: any } = { owned = {} }
			local encoded = CollectionSave.Encode(collection)
			Nil(encoded.cb, "défauts : rien d'écrit")
			collection.chestBonus = { day = 20_833, moneyTenths = 60, couponLeft = 1_800, aurora = 1 }
			encoded = CollectionSave.Encode(collection)
			local tally = { count = 0 }
			local fields = CollectionSave.DecodeExtras(encoded, {}, tally)
			Equal(fields.chestBonus.day, 20_833)
			Equal(fields.chestBonus.moneyTenths, 60)
			Equal(fields.chestBonus.couponLeft, 1_800)
			Equal(fields.chestBonus.aurora, 1)
			local bad = { cb = { -1, 0 / 0, 10 ^ 9, 7 } }
			local badTally = { count = 0 }
			local decoded = CollectionSave.DecodeExtras(bad, {}, badTally)
			True(badTally.count >= 3, "valeurs invalides comptées")
			Equal(decoded.chestBonus.aurora, 1, "aurore bornée à 1")
			Equal(decoded.chestBonus.couponLeft, CollectionSave.Limits.BonusCouponMax)
			local absent = CollectionSave.DecodeExtras({}, {}, { count = 0 })
			Equal(absent.chestBonus.moneyTenths, 0, "profil d'avant : défauts")
			local sane = ChestBonusRules.Sanitize({ day = "x", moneyTenths = -3, aurora = 2 })
			Equal(sane.day, 0)
			Equal(sane.moneyTenths, 0)
			Equal(sane.aurora, 0)
		end
	)

	test("Critère 4 : chaque bonus a un texte chiffré (FR et EN), la liste montre le remplacement", function()
		local Strings = clientStrings()
		if Strings == nil then
			return
		end
		for key in CB.Bonuses do
			for _, english in { false, true } do
				local label = Strings.ChestBonusLabel(key, english)
				True(label ~= key and string.match(label, "%d") ~= nil, `{key} ({english}) : {label}`)
			end
		end
		True(string.find(Strings.ChestBonusLabel("Party"), "3 min", 1, true) ~= nil, "Fête : 3 min")
		True(string.find(Strings.ChestBonusLabel("BigParty"), "6 min", 1, true) ~= nil, "Grande Fête : 6 min")
		True(string.find(Strings.ChestBonusLabel("Coupon"), `{CB.CouponPct} %`, 1, true) ~= nil, "bon : 20 %")
		Equal(Strings.ChestBonusLabel("Shards250"), "250 éclats")
		local full =
			context({ state = { day = ChestBonusRules.Day(NOW), moneyTenths = 60, couponLeft = 0, aurora = 0 } })
		local lines = Strings.ChestBonusLines(ChestBonusRules.View("IceKey", full))
		Equal(#lines, 4, "titre + 3 lignes")
		True(string.find(lines[2], "40 éclats", 1, true) ~= nil, lines[2])
		True(string.find(lines[2], "40 %", 1, true) ~= nil, lines[2])
		True(string.find(lines[2], "plafond du jour", 1, true) ~= nil, lines[2])
		local reveal = Strings.ChestBonusReveal({ bonus = "Party", give = "Party" })
		Equal(reveal, "Bonus : " .. Strings.ChestBonusLabel("Party"))
	end)

	test("Remote ConsumableUse : schéma fermé (1 argument de la liste)", function()
		True(PotionRules.ValidUse("PotionLuckCocoa"))
		True(PotionRules.ValidUse("PosterAdvert"))
		True(PotionRules.ValidUse("PotionSpeed"))
		True(PotionRules.ValidUse("SkyAurora"))
		Equal(PotionRules.ValidUse(), false)
		Equal(PotionRules.ValidUse("PotionLuckCocoa", 1), false)
		Equal(PotionRules.ValidUse("RadioVintage"), false)
		Equal(PotionRules.ValidUse(1), false)
		Equal(PotionRules.ValidUse(nil), false)
	end)

	test(
		"QA-B1 : contexte pris AVANT l'objet ; l'objet ne change pas le bonus affiché (charges jusqu'au format)",
		function()
			local max = EconomyShop.Surprises.PotionStackMax
			local formatMax = CollectionSave.Limits.PotionChargesMax
			True(max < formatMax, "PotionStackMax sous la borne du format")
			-- 8 chocolats sur 10 : la liste affiche « 2 chocolats » ; l'objet tiré est un chocolat (9/10).
			local room = table.clone(context().potionRoom)
			room.PotionLuckCocoa = max - 8
			local before = context({ potionRoom = room })
			Equal(ChestBonusRules.Resolve("Cocoa2", before), "Cocoa2", "affiché avant l'ouverture")
			local drawn: ChestBonus.BonusResult = { bonus = "Cocoa2", give = "Cocoa2" }
			Equal(
				ChestBonusRules.FitPotion(drawn, 9, formatMax),
				drawn,
				"donné tel quel : 9 + 2 = 11 <= borne du format"
			)
			-- Lot extrême : 14 charges après les objets du lot -> repli en éclats (raison Full), jamais une charge perdue.
			local over = ChestBonusRules.FitPotion(drawn, formatMax - 1, formatMax)
			Equal(over.give, "Shards30")
			Equal(over.reason, "Full")
			Equal(over.bonus, "Cocoa2")
			Equal(drawn.give, "Cocoa2", "entrée jamais modifiée")
			-- Hors potion : inchangé.
			local party: ChestBonus.BonusResult = { bonus = "Party", give = "Party" }
			Equal(ChestBonusRules.FitPotion(party, 99, formatMax), party)
			-- Aurore : contexte d'avant l'objet (aurore du catalogue pas encore possédée) -> aurore offerte donnée.
			Equal(ChestBonusRules.Resolve("Aurora", context({ auroraOwnedReady = false })), "Aurora")
		end
	)
end
