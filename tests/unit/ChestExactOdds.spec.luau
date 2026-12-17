--!strict
-- ChestExactOdds.spec : vrais chiffres de l'objet EXACT (décision du créateur du 17/12) : ChestRules.ItemOneIn est LA
-- fonction de la fenêtre « ? » (ChestOddsRules.View) et du résultat d'ouverture (ChestOpenRules.Batch, compteur de
-- l'arène) ; le compteur finit sur le même chiffre que la fenêtre « ? », version (givré, diamant givré) comprise.
-- Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local ChestArenaRules = require(ReplicatedStorage.Shared.Utilities.ChestArenaRules)
local ChestOddsRules = require(ReplicatedStorage.Shared.Utilities.ChestOddsRules)
local ChestOpenRules = require(ReplicatedStorage.Shared.Utilities.ChestOpenRules)
local ChestRules = require(ReplicatedStorage.Shared.Utilities.ChestRules)
local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local SEED = 20261217

local function clientModule(name: string): any
	local mapped = ServerStorage:FindFirstChild("ClientUI")
	local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
	local client = if scripts then scripts:FindFirstChild("Client") else nil
	local folder = mapped or (if client then client:FindFirstChild("UI") else nil)
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		error(`UI/{name} introuvable : mapper src/client/UI (ServerStorage.ClientUI) dans test.project.json`, 2)
	end
	return (require :: any)(found)
end

local function input(overrides: { [string]: any }?): ChestOpenRules.BatchInput
	local base: { [string]: any } = {
		kind = "Pine",
		count = 1,
		stock = 10,
		state = { owned = {}, stars = {}, frost = {}, diamonds = {} },
		shards = 0,
		pity = {},
		history = {},
		bag = { "", "", "", "", "" },
		equip = {},
		now = 1_800_000_000,
		globe = false,
	}
	for key, value in overrides or {} do
		base[key] = value
	end
	return base :: any
end

-- Ligne de la fenêtre « ? » pour un objet.
local function viewItem(view: any, id: string): any?
	for _, group in view.rarities do
		for _, item in group.items do
			if item.id == id then
				return item
			end
		end
	end
	return nil
end

return function(test: TestKit.TestFn)
	test("« 1 sur N » de l'objet = inverse exact de sa chance dans la fenêtre « ? » (chaque coffre)", function()
		for _, kind in ChestOddsRules.ViewKinds do
			local view, exact = ChestOddsRules.View({ kind = kind, pity = {}, owned = {}, restricted = false })
			True(view ~= nil and exact ~= nil, `{kind} : fenêtre construite`)
			if view == nil or exact == nil then
				continue
			end
			for _, group in view.rarities do
				for _, item in group.items do
					local num = exact.items[item.id]
					local expected = math.max(1, math.floor(exact.denominator / num + 0.5))
					Equal(item.oneIn, expected, `{kind} {item.id} : 1 sur N = dénominateur / numérateur`)
				end
			end
		end
	end)

	test(
		"versions : givré = objet / ((1 - diamant) × givré) ; diamant dès Légendaire seulement ; rien pour une potion",
		function()
			local odds = ChestRules.Odds("Pine", { pity = {}, globe = false, secretsOwned = {} }) :: any
			local f = odds.frostPpm / 1_000_000
			local d = odds.diamondPpm / 1_000_000
			for _, line in odds.rarities do
				local pool = ChestRules.PoolFor(odds, line.rarity) :: { string }
				local p = line.weight / odds.total / #pool
				local diamondOk = ChestRules.Rank(line.rarity) >= odds.diamondMinRank
				for _, id in pool do
					local potion = ChestRules.IsPotion(id)
					local frost = ChestRules.ItemOneIn(odds, line.rarity, "Frost", id)
					local diamond = ChestRules.ItemOneIn(odds, line.rarity, "DiamondFrost", id)
					if potion then
						Nil(frost, `{id} : potion, jamais givrée`)
						Nil(diamond, `{id} : potion, jamais en diamant`)
					else
						local dd = if diamondOk then d else 0
						Equal(frost, math.floor(1 / (p * (1 - dd) * f) + 0.5), `{id} : givré`)
						if diamondOk then
							Equal(diamond, math.floor(1 / (p * d) + 0.5), `{id} : diamant givré`)
						else
							Nil(diamond, `{id} : diamant impossible sous {EconomyShop.Surprises.DiamondMinRarity}`)
						end
					end
				end
			end
		end
	)

	test(
		"ouverture : le résultat porte le même chiffre que la fenêtre « ? » (normal, givré, diamant, garantie, glace)",
		function()
			local cases: { { name: string, input: { [string]: any }, view: { [string]: any } } } = {
				{ name = "normal", input = {}, view = { kind = "Pine" } },
				{ name = "givré", input = { rig = "Frost" }, view = { kind = "Pine" } },
				{
					name = "diamant (glace)",
					input = { kind = "Glow", rig = "DiamondFrost", iceFloor = "Legendary" },
					view = { kind = "IceKey" },
				},
				{
					name = "givré (glace Épique+)",
					input = { kind = "Glow", rig = "Frost", iceFloor = "Epic" },
					view = { kind = "IceEpic" },
				},
			}
			-- Garantie due au prochain coffre : compteurs de pitié au seuil (nth - 1).
			local spec = ChestRules.Spec("Pine")
			if spec ~= nil and #spec.pity > 0 then
				local start = ChestRules.PityRange("Pine")
				local pity: { number } = {}
				for index, rule in spec.pity do
					pity[start + index - 1] = rule.nth - 1
				end
				table.insert(
					cases,
					{ name = "garantie due", input = { pity = pity }, view = { kind = "Pine", pity = pity } }
				)
			end
			for _, case in cases do
				local batch = ChestOpenRules.Batch(input(case.input), Random.new(SEED))
				Equal(batch.opened, 1, `{case.name} : un coffre ouvert`)
				local result = batch.results[1]
				if result == nil then
					continue
				end
				local rig = case.input.rig
				if rig ~= nil then
					Equal(result.variant, rig, `{case.name} : version forcée tirée`)
				end
				local viewInput: { [string]: any } = { pity = {}, owned = {}, restricted = false }
				for key, value in case.view do
					viewInput[key] = value
				end
				local view = ChestOddsRules.View(viewInput :: any)
				local row = if view then viewItem(view, result.id) else nil
				True(row ~= nil, `{case.name} : {result.id} présent dans la fenêtre « ? »`)
				if row == nil then
					continue
				end
				local expected = if result.variant == "Frost"
					then row.frostOneIn
					elseif result.variant == "DiamondFrost" then row.diamondOneIn
					else row.oneIn
				Equal(result.oneIn, expected, `{case.name} ({result.variant}) : résultat = fenêtre « ? »`)
				True(
					result.oneInBy ~= nil and result.oneInBy[result.rarity] == row.oneIn,
					`{case.name} : palier de sa rareté = « ? »`
				)
			end
		end
	)

	test("compteur de l'arène : finit sur le chiffre du serveur, palier de la version, jamais en baisse", function()
		local ChestOpeningRules = clientModule("ChestOpeningRules")
		for _, rig in { "Frost", "DiamondFrost" } do
			local batch =
				ChestOpenRules.Batch(input({ kind = "Glow", rig = rig, iceFloor = "Legendary" }), Random.new(SEED))
			local result = batch.results[1]
			True(result ~= nil and result.variant == rig, `{rig} : version forcée tirée`)
			if result == nil or result.variant ~= rig then
				continue
			end
			local card = table.clone(result) :: any
			card.name = result.id
			local request = ChestOpeningRules.ArenaRequest(card, "Glow", "Legendary")
			True(request ~= nil, `{rig} : demande d'arène`)
			if request == nil then
				continue
			end
			Equal(request.variant, rig, `{rig} : version transmise`)
			local tl = ChestArenaRules.Timeline(result.rarity)
			local values = ChestArenaRules.CounterValues(tl, request :: any)
			Equal(values.final, result.oneIn, `{rig} : compteur final = chiffre du serveur`)
			Equal(
				values.base,
				(result.oneInBy :: { [string]: number })[result.rarity],
				`{rig} : palier d'avant = objet toutes versions`
			)
			Equal(values.variant, rig, `{rig} : palier de la version`)
			local final = ChestArenaRules.CounterAt(tl, tl.revealAt, values)
			Equal(final.value, result.oneIn, `{rig} : affiché à la révélation`)
			local label = ChestArenaRules.CounterLabel(final)
			True(
				string.find(label, ChestArenaRules.FormatOneIn(result.oneIn :: number), 1, true) ~= nil,
				`{rig} : « {label} »`
			)
			local previous = 0
			local from = if tl.sequence == "C" and tl.mode == "Full" then tl.riseEnd else tl.openAt
			for k = 0, 40 do
				local t = from + (tl.revealAt - from) * k / 40
				local state = ChestArenaRules.CounterAt(tl, t, values)
				True(state.value >= previous - 1e-6, `{rig} : grimpe jusqu'à la révélation`)
				previous = state.value
			end
		end
		-- Garantie due (plancher Épique) : les raretés sous le plancher manquent dans la table du serveur ; le compteur ne
		-- reprend JAMAIS les chances affichées du coffre (défaut de la relecture QA du 17/12) : seulement 1 ou un chiffre servi.
		local served = { Epic = 13, Legendary = 52, Mythic = 400, Divine = 2000, Limited = 1_000_000 }
		local pityTl = ChestArenaRules.Timeline("Epic")
		local pityValues = ChestArenaRules.CounterValues(
			pityTl,
			{ winner = { rarity = "Epic" }, kind = "Pine", oneIn = 13, oneInBy = served } :: any
		)
		local allowed: { [number]: boolean } = { [1] = true }
		for _, v in served do
			allowed[v] = true
		end
		for index, v in pityValues.paliers do
			True(allowed[v] == true, `garantie due : palier {index} = {v}, chiffre servi ou 1`)
		end
		Equal(pityValues.final, 13, "garantie due : fin sur le chiffre servi")
		-- Sans version : rien ne change (base = final, aucun palier de plus).
		local plain = ChestArenaRules.CounterValues(
			ChestArenaRules.Timeline("Epic"),
			{ winner = { rarity = "Epic" }, kind = "Pine", oneIn = 4321 } :: any
		)
		Equal(plain.final, 4321)
		Equal(plain.base, 4321)
		Nil(plain.variant)
	end)
end
