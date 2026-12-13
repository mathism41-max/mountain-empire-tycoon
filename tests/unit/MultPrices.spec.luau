--!strict
-- MultPrices.spec : lot 3 de DEC-172 / DEC-173 (prix) : chaque clé de Config/EconomyMult est lue par la bonne règle de prix (pastille, niveau, poste, petit endroit, plaques V1, grand chalet, village, lotissement, après-chalet) drapeau allumé ; éteint, prix d'avant ; remboursement jamais au-dessus du payé, pas de boucle démolir-racheter rentable, 65e pastille refusée. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local AfterChalet = require(Shared.Config.AfterChalet)
local AfterChaletRules = require(Shared.Utilities.AfterChaletRules)
local Buildings = require(Shared.Config.Buildings)
local CrewRules = require(Shared.Utilities.CrewRules)
local EconomyMult = require(Shared.Config.EconomyMult)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local EconomySummit = require(Shared.Config.EconomySummit)
local EconomyVillage = require(Shared.Config.EconomyVillage)
local LookRules = require(Shared.Utilities.LookRules)
local MultPrices = require(Shared.Utilities.MultPrices)
local MultRules = require(Shared.Utilities.MultRules)
local RefonteSave = require(Shared.Utilities.RefonteSave)
local SpotRules = require(Shared.Utilities.SpotRules)
local SummitRules = require(Shared.Utilities.SummitRules)
local TestKit = require(script.Parent.TestKit)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)
local V1Rules = require(Shared.Utilities.V1Rules)
local VillageRules = require(Shared.Utilities.VillageRules)

local Equal, True = TestKit.Equal, TestKit.True

local HIGH = 1e6 -- niveau, étoiles, niveau du joueur : toutes les portes ouvertes

-- Toutes les clés de la Config (ouvreurs compris), dans l'ordre.
local function allKeys(): { string }
	local keys: { string } = {}
	for _, tier in (EconomyMult :: any).Tiers do
		table.insert(keys, tier.Opener)
		for _, key in tier.Keys do
			table.insert(keys, key)
		end
	end
	return keys
end

local function stepPrice(kind: string, line: string, n: number): (number?, string?)
	local target = UpgradeRules.Target(kind)
	if target == nil then
		return nil, "genre"
	end
	local ok, refusal, price = UpgradeRules.CheckStep({
		kind = kind,
		line = line,
		current = n - 1,
		level = HIGH,
		stars = HIGH,
		discount = 0,
		playerLevel = HIGH,
	})
	return if ok then price else nil, refusal
end

local function counterLevelPrice(kind: string, n: number): number?
	local target = UpgradeRules.Target(kind)
	for _, spec in if target then target.levels else {} do
		if spec.level == n + 1 then
			return UpgradeRules.FixtureLevelPrice(kind, spec, n)
		end
	end
	return nil
end

local function blockIndex(id: string): number?
	for index, block in EconomySummit.Blocks do
		if block.id == id then
			return index
		end
	end
	return nil
end

local function plateSpec(id: string): any
	for _, spec in EconomyVillage.Plates do
		if spec.id == id then
			return spec
		end
	end
	return nil
end

-- Prix qu'une vraie règle du jeu demande pour la clé `key` (nil : clé non reliée ; message pour l'échec).
local function rulePrice(key: string): (number?, string)
	local prefix, rest = string.match(key, "^(%u+%d?):(.+)$")
	if prefix == "UP" then
		local kind, line, n = string.match(rest :: string, "^(%w+)/(%w+)#(%d+)$")
		if kind == nil or line == nil or n == nil then
			return nil, "forme UP"
		end
		if line == UpgradeRules.LevelLine then
			return counterLevelPrice(kind, tonumber(n) :: number), "niveau d'installation"
		end
		local price, refusal = stepPrice(kind, line, tonumber(n) :: number)
		return price, `pastille ({refusal})`
	elseif prefix == "LVL" then
		local kind, n = string.match(rest :: string, "^(%w+)#(%d+)$")
		return EconomyRules.UpgradeCost(kind, (tonumber(n) :: number) - 1), "niveau d'objet"
	elseif prefix == "CREW" then
		local post, what = string.match(rest :: string, "^(%w+)/(%w+)")
		if what == "Hire" then
			return CrewRules.HirePrice(post :: string, {}), "embauche"
		end
		local trait, n = string.match(rest :: string, "^%w+/(%w+)#(%d+)$")
		local record = { hired = true, paid = 0, traits = { [trait :: string] = (tonumber(n) :: number) - 1 } }
		local ok, refusal, price = CrewRules.CheckTrain(post :: string, trait :: string, record :: any, {})
		return if ok then price else nil, `qualité ({refusal})`
	elseif prefix == "BUILD" then
		return if Buildings.Specs[rest :: string] then SpotRules.BuildPrice(rest :: string) else nil, "construction"
	elseif prefix == "V1" then
		return V1Rules.PlatePrice(rest :: string), "plaque V1"
	elseif prefix == "GC" then
		local index = blockIndex(rest :: string)
		return if index then SummitRules.BlockPrice(index) else nil, "bloc du grand chalet"
	elseif prefix == "VIL" then
		local spec = plateSpec(rest :: string)
		return if spec then VillageRules.PlatePrice(spec) else nil, "plaque du village"
	elseif prefix == "LOT" then
		return VillageRules.LotPrice(tonumber(rest)), "lotissement"
	elseif prefix == "AC" then
		local chalet, n = string.match(rest :: string, "^(%a+)#(%d+)$")
		local index = table.find(AfterChalet.Order, chalet)
		return if index then AfterChaletRules.Price(index, tonumber(n) :: number) else nil, "après-chalet"
	end
	return nil, `préfixe sans règle de prix : {prefix}`
end

-- Genres d'objets dont le prix payé (`paid`) est remboursé à la démolition.
local PAID_KINDS = { "Rental", "Cafe", "TBar", "Chair", "PhotoSpot", "SkiLockers", "KidsSledRun", "MulledWineStand" }

return function(test: TestKit.TestFn)
	test("drapeau éteint : chaque clé garde le prix d'avant (règles de prix au centime près)", function()
		Equal(MultPrices.Enabled(), false, "drapeau")
		for _, key in allKeys() do
			Equal(MultPrices.PriceOr(key, 1_234), 1_234, key)
			local price, what = rulePrice(key)
			True(price ~= nil, `{key} : {what}`)
			local kind, line, n = string.match(key, "^UP:(%w+)/(%w+)#(%d+)$")
			local target = if kind then UpgradeRules.Target(kind) else nil
			local spec = if target and line then UpgradeRules.Line(target, line) else nil
			if spec then
				Equal(price, UpgradeRules.Discounted(spec.steps[tonumber(n) :: number], 0), `{key} : prix de la fiche`)
			end
		end
		Equal(
			EconomyRules.UpgradeCost("TBar", 1),
			EconomyRules.FullPrice("TBar", 2) - EconomyRules.FullPrice("TBar", 1)
		)
		for _, kind in Buildings.SpotOrder do
			Equal(SpotRules.BuildPrice(kind), Buildings.Specs[kind].cost, kind)
		end
		for index, block in EconomySummit.Blocks do
			Equal(SummitRules.BlockPrice(index), block.price, block.id)
		end
		for _, spec in EconomyVillage.Plates do
			Equal(VillageRules.PlatePrice(spec), spec.price, spec.id)
		end
	end)

	test("drapeau allumé : chaque clé de la Config est demandée à son prix par la règle du jeu", function()
		MultPrices.WithEnabled(true, function()
			local count = 0
			for _, key in allKeys() do
				local price, what = rulePrice(key)
				Equal(price, MultPrices.Lookup(key), `{key} : {what}`)
				count += 1
			end
			Equal(count, 219 + 7, "219 achats et 7 ouvreurs")
		end)
	end)

	test("drapeau allumé : objets hors échelle (pastilles sans clé, styles) gardent leur prix", function()
		MultPrices.WithEnabled(true, function()
			local price = stepPrice("WelcomeSign", "Ads", 1)
			local target = UpgradeRules.Target("WelcomeSign") :: any
			local ads = UpgradeRules.Line(target, "Ads") :: any
			Equal(price, UpgradeRules.Discounted(ads.steps[1], 0), "Ads#1 (Réveil)")
			Equal(MultPrices.PriceOr("LOOK:Cafe#2", 77), 77, "apparence")
			Equal(MultPrices.PriceOr("CARNET", 0), 0, "carnet")
		end)
	end)

	test(
		"drapeau allumé : 65e pastille refusée (la sauvegarde garde 64) ; la 64e passe ; éteint : comme avant",
		function()
			Equal(UpgradeRules.MaxStepsPerLine, RefonteSave.Schema.MaxStepsPerLine, "même borne que la sauvegarde")
			local steps = table.create(70, 10)
			local config: any = {
				Upgrades = { Test = { family = "Services", levels = {}, lines = { { id = "Long", steps = steps } } } },
			}
			local function check(current: number): (boolean, string?)
				local ok, refusal = UpgradeRules.CheckStep({
					kind = "Test",
					line = "Long",
					current = current,
					level = 1,
					stars = 0,
					discount = 0,
					playerLevel = 1,
				}, config)
				return ok, refusal
			end
			MultPrices.WithEnabled(false, function()
				True((check(64)), "éteint : 65e pastille acceptée, comme avant le lot 3")
			end)
			MultPrices.WithEnabled(true, function()
				True((check(63)), "64e pastille")
				local ok, refusal = check(64)
				True(not ok and refusal == "Cap", "65e pastille : Cap")
				ok, refusal = check(1_000)
				True(not ok and refusal == "Cap", "au-delà : Cap")
			end)
		end
	)

	test("remboursement : jamais au-dessus du payé (drapeau éteint ou allumé, payé abîmé)", function()
		for _, on in { false, true } do
			MultPrices.WithEnabled(on, function()
				for _, kind in PAID_KINDS do
					for _, level in { 1, 2, 4 } do
						for _, paid in { 0, 1, 999, 1e6, 4.2e9, 1e13, 2 ^ 53 } do
							local refund = EconomyRules.RefundFor(kind, level, paid, false)
							True(refund >= 0 and refund <= paid, `{kind} niv. {level} payé {paid} : {refund}`)
							Equal(EconomyRules.RefundFor(kind, level, paid, true), 0, "objet offert")
						end
						Equal(EconomyRules.RefundFor(kind, level, 0 / 0, false), 0, "payé NaN")
						Equal(EconomyRules.RefundFor(kind, level, -5, false), 0, "payé négatif")
					end
				end
			end)
		end
	end)

	test(
		"drapeau allumé : un objet acheté aux prix de l'échelle est remboursé en entier (plafond relevé)",
		function()
			MultPrices.WithEnabled(true, function()
				for _, kind in PAID_KINDS do
					local raised = 0
					for _, key in allKeys() do
						local k = string.match(key, "^UP:(%w+)/")
							or string.match(key, "^LVL:(%w+)#")
							or string.match(key, "^BUILD:(%w+)$")
						if k == kind then
							local before: number? = nil
							MultPrices.WithEnabled(false, function()
								before = rulePrice(key)
							end)
							raised += math.max(0, (MultPrices.Lookup(key) :: number) - (before :: number))
						end
					end
					local top = 99 -- borné au plus haut niveau défini (toutes les lignes comprises)
					local ceilingBefore = EconomyRules.PaidCeiling(kind, top) :: number
					local maxPaid = EconomyRules.MaxPaid(kind, top) :: number
					True(maxPaid >= ceilingBefore + raised * (1 - 1e-12), `{kind} : plafond relevé de {raised}`)
					local paid = ceilingBefore + raised
					Equal(
						EconomyRules.RefundFor(kind, top, paid, false),
						math.floor(paid),
						`{kind} : remboursé en entier`
					)
				end
			end)
		end
	)

	-- QA A1 (2026-12-13) : allumer, éteindre puis rallumer le drapeau ne rogne aucun prix payé au chargement
	-- (EconomyRules.ClampPaid, appliqué par ConstructionService et LiftService) et ne baisse aucun remboursement.
	test("A1 : drapeau allumé -> éteint -> rallumé : aucun prix payé rogné, aucune perte", function()
		for _, kind in PAID_KINDS do
			for _, level in { 1, 2, 3, 4 } do
				-- Payé le plus haut possible aux prix de l'échelle (drapeau allumé) : tout acheté à ce niveau.
				local paid: number = 0
				MultPrices.WithEnabled(true, function()
					paid = EconomyRules.MultPaidCeiling(kind, level) :: number
				end)
				True(paid > 0, `{kind} niv. {level} : plafond de l'échelle`)
				for step, on in { true, false, true } do
					MultPrices.WithEnabled(on, function()
						local fixed, corrected = EconomyRules.ClampPaid(kind, level, paid)
						Equal(corrected, false, `{kind} niv. {level}, étape {step} : rien de rogné`)
						Equal(fixed, paid, `{kind} niv. {level}, étape {step} : payé gardé`)
						Equal(EconomyRules.RefundFor(kind, level, fixed, false), paid, "remboursé en entier")
					end)
				end
				-- Toujours une borne : au-delà du plafond, la sauvegarde abîmée est rognée, drapeau éteint ou allumé.
				for _, on in { false, true } do
					MultPrices.WithEnabled(on, function()
						local bound = EconomyRules.MaxPaid(kind, level) :: number
						local fixed, corrected = EconomyRules.ClampPaid(kind, level, bound + 1)
						True(corrected and fixed == bound, `{kind} niv. {level} : payé abîmé rogné`)
					end)
				end
			end
		end
	end)

	-- QA R1 (2026-12-13) : un objet payé aux prix d'AVANT (drapeau éteint), démoli puis racheté une fois le drapeau
	-- allumé, ne rapporte rien (stand de vin chaud : 30 000 payés, 19 500 à l'échelle) ; le remboursement reste <= payé.
	-- Rachat calculé par les VRAIES règles d'achat (SpotRules.BuildPrice, UpgradeCost, CheckStep), pas par la borne.
	test("R1 : payé drapeau éteint, démoli et racheté drapeau allumé : aucun gain, remboursé <= payé", function()
		Equal(LookRules.Line, "Look", "ligne d'apparence lue par EconomyRules.MultReplacementCents")
		local kinds = table.clone(PAID_KINDS)
		for _, kind in Buildings.SpotOrder do
			if table.find(kinds, kind) == nil then
				table.insert(kinds, kind)
			end
		end
		-- Pose : prix de l'emplacement (SpotRules, petits endroits de l'échelle), sinon prix catalogue (aucune clé BUILD:).
		local function buildPrice(kind: string): number
			return if table.find(Buildings.SpotOrder, kind) ~= nil
				then SpotRules.BuildPrice(kind)
				else EconomyRules.FullPrice(kind, 1) :: number
		end
		local function lookPrice(kind: string): number
			for _, look in EconomyProgression.Looks.Targets do
				if look.scope == "Object" and table.find(look.kinds or {}, kind) ~= nil then
					return look.steps[1]
				end
			end
			return 0
		end
		-- (prix payé d'un objet tout acheté au niveau `level`, pastilles par ligne) aux prix du moment, remise `d`.
		local function purchase(kind: string, level: number, d: number): (number, { [string]: number })
			local total = buildPrice(kind)
			for reached = 2, level do
				total += EconomyRules.UpgradeCost(kind, reached - 1) or 0
			end
			local lines: { [string]: number } = {}
			local target = UpgradeRules.ObjectStepRefusal(kind) == nil and UpgradeRules.Target(kind) or nil
			if target then
				for _, line in target.lines do
					local current = 0
					while true do
						local ok, _, price, nextSteps = UpgradeRules.CheckStep({
							kind = kind,
							line = line.id,
							current = current,
							level = HIGH,
							stars = HIGH,
							discount = d,
							playerLevel = HIGH,
						})
						if not ok or price == nil or nextSteps == nil then
							break
						end
						total += price
						current = nextSteps
					end
					lines[line.id] = current
				end
			end
			local look = lookPrice(kind)
			if look > 0 then
				lines[LookRules.Line] = 1
				total += look
			end
			return total, lines
		end
		local checked = 0
		for _, kind in kinds do
			for _, level in { 1, 2 } do
				for _, d in { 0, 0.3 } do
					local paidBefore: number, lines: { [string]: number } = 0, {}
					MultPrices.WithEnabled(false, function()
						paidBefore, lines = purchase(kind, level, d)
					end)
					MultPrices.WithEnabled(false, function()
						-- Drapeau éteint : le serveur ne passe aucun prix de reconstruction (UpgradeService.ReplacementCents).
						Equal(
							EconomyRules.RefundFor(kind, level, paidBefore, false, nil),
							EconomyRules.ClampPaid(kind, level, paidBefore),
							`{kind} : éteint, comme avant`
						)
					end)
					MultPrices.WithEnabled(true, function()
						local rebuy = purchase(kind, level, d)
						local replacement = EconomyRules.MultReplacementCents(kind, level, lines, function(): number
							return d
						end) :: number
						Equal(replacement, rebuy, `{kind} niv. {level} remise {d} : reconstruction = rachat réel`)
						local refund = EconomyRules.RefundFor(kind, level, paidBefore, false, replacement)
						True(refund <= paidBefore, `{kind} : remboursé {refund} <= payé {paidBefore}`)
						True(refund - rebuy <= 0, `{kind} niv. {level} : démolir + racheter ne rapporte rien`)
						checked += 1
					end)
				end
			end
		end
		True(checked >= 4 * #kinds, "tous les genres vérifiés")
		-- Le cas de la relecture : 30 000 payés, 19 500 à l'échelle -> remboursé 19 500, gain 0 (+10 500 avant).
		local paidWine: number = 0
		MultPrices.WithEnabled(false, function()
			paidWine = SpotRules.BuildPrice("MulledWineStand")
		end)
		MultPrices.WithEnabled(true, function()
			local now = SpotRules.BuildPrice("MulledWineStand")
			True(now < paidWine, "l'échelle est moins chère que l'ancien prix (cas R1)")
			local cap = EconomyRules.MultReplacementCents("MulledWineStand", 1, {}, function(): number
				return 0
			end)
			Equal(
				EconomyRules.RefundFor("MulledWineStand", 1, paidWine, false, cap),
				now,
				"remboursé au prix de rachat"
			)
			-- Objet payé à l'échelle : remboursé en entier (le prix de reconstruction n'est jamais sous le payé).
			Equal(EconomyRules.RefundFor("MulledWineStand", 1, now, false, cap), now, "payé à l'échelle : en entier")
		end)
	end)

	-- Lot 5, point 1 (Studio Director, 2026-12-13) : le bonus « UP: » / « LVL: » ne compte que le PREMIER objet du genre
	-- (MultRules) ; un 2e téléski paie donc le prix d'avant, jamais le prix de l'échelle sans bonus.
	test("point 1 : 2e objet du genre : prix d'avant (pastilles, niveaux, reconstruction)", function()
		local data = {
			station = {
				buildings = { { id = 4, kind = "Rental" } },
				lifts = { { id = 9, kind = "TBar" }, { id = 3, kind = "TBar" } },
			},
		}
		True(MultRules.IsFirstOfKind(data, "TBar", 3), "plus petit identifiant : premier")
		True(not MultRules.IsFirstOfKind(data, "TBar", 9), "2e téléski")
		True(MultRules.IsFirstOfKind(data, "Rental", 4))
		True(not MultRules.IsFirstOfKind(data, "Rental", 99), "objet absent")
		True(not MultRules.IsFirstOfKind(nil, "TBar", 3), "profil absent")
		True(MultRules.HasOtherOfKind(data, "TBar", 3))
		True(not MultRules.HasOtherOfKind(data, "Rental", 4), "seule location")
		local checked = 0
		for _, key in allKeys() do
			local kind, line, n = string.match(key, "^UP:(%w+)/(%w+)#(%d+)$")
			local target = if kind then UpgradeRules.Target(kind) else nil
			if kind and line and n and target and UpgradeRules.FixtureIds[kind] == nil then
				local function price(on: boolean, secondary: boolean?): number?
					local out: number? = nil
					MultPrices.WithEnabled(on, function()
						local _, _, p = UpgradeRules.CheckStep({
							kind = kind :: string,
							line = line :: string,
							current = (tonumber(n) :: number) - 1,
							level = HIGH,
							stars = HIGH,
							discount = 0,
							playerLevel = HIGH,
							secondary = secondary,
						})
						out = p
					end)
					return out
				end
				Equal(price(true, nil), MultPrices.Lookup(key), `{key} : premier objet, prix de l'échelle`)
				Equal(price(true, true), price(false, nil), `{key} : 2e objet, prix d'avant`)
				Equal(price(false, true), price(false, nil), `{key} : drapeau éteint, inchangé`)
				checked += 1
			end
		end
		True(checked > 0, "clés de pastilles d'objets vérifiées")
		MultPrices.WithEnabled(true, function()
			local ladder = EconomyRules.UpgradeCost("TBar", 1)
			Equal(ladder, MultPrices.Lookup("LVL:TBar#2"), "1er téléski : niveau 2 au prix de l'échelle")
			local before: number? = nil
			MultPrices.WithEnabled(false, function()
				before = EconomyRules.UpgradeCost("TBar", 1)
			end)
			Equal(EconomyRules.UpgradeCost("TBar", 1, true), before, "2e téléski : niveau 2 au prix d'avant")
			-- Reconstruction quand il reste un autre téléski : prix d'avant, comme le rachat.
			local lines = { Poles = 2 }
			local zero = function(): number
				return 0
			end
			local asSecond = EconomyRules.MultReplacementCents("TBar", 2, lines, zero, true) :: number
			local rebuy = (EconomyRules.FullPrice("TBar", 1) :: number) + (before :: number)
			local target = UpgradeRules.Target("TBar") :: any
			for _, line in target.lines do
				if line.id == "Poles" then
					rebuy += UpgradeRules.Discounted(line.steps[1], 0) + UpgradeRules.Discounted(line.steps[2], 0)
				end
			end
			Equal(asSecond, rebuy, "reconstruction d'un 2e téléski = rachat au prix d'avant")
		end)
	end)

	test("pas de boucle démolir puis racheter rentable (petits endroits de l'échelle)", function()
		for _, on in { false, true } do
			MultPrices.WithEnabled(on, function()
				for _, kind in Buildings.SpotOrder do
					local price = SpotRules.BuildPrice(kind)
					local refund = EconomyRules.RefundFor(kind, 1, price, false)
					True(refund <= price, `{kind} : remboursé {refund} <= payé {price}`)
					-- Racheter coûte le même prix : un tour démolir + racheter ne rapporte jamais d'argent.
					True(refund - SpotRules.BuildPrice(kind) <= 0, `{kind} : tour non rentable`)
				end
			end)
		end
		-- Payé à l'échelle puis drapeau éteint (retour en arrière) : remboursé au plus le payé.
		local price: number = 0
		MultPrices.WithEnabled(true, function()
			price = SpotRules.BuildPrice("MulledWineStand")
		end)
		True(EconomyRules.RefundFor("MulledWineStand", 1, price, false) <= price, "drapeau éteint après coup")
	end)
end
