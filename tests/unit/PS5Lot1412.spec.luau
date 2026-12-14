--!strict
-- PS5Lot1412.spec : lot du test PS5 du 14/12 (créateur) : référence « €/s affichés sans la Fête » (EconomyRules.IncomePerSecondRef, IncomeRefStep), trouvaille de Steve à 30 s de ces €/s au moins (StoryRules.DisplayedFloor, DrawFind), Fête offerte par une mission à Fête (StoryRules.PartyGrantDue : plus de blocage), clés « BUILD: » et « LVL:<genre>#1 » du catalogue Bâtir. Propriétaire : lead-luau-developer.
-- Écrite le 2026-12-14, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : RunAll dans Studio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Economy = require(Shared.Config.Economy)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local Limits = require(Shared.Config.Limits)
local MultPrices = require(Shared.Utilities.MultPrices)
local Story = require(Shared.Config.Story)
local StoryRules = require(Shared.Utilities.StoryRules)
local StoryTypes = require(Shared.Types.Story)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

-- Missions qui demandent une Fête (fait « Party ») dans la Config.
local function partyMissions(): { string }
	local out: { string } = {}
	for _, id in Story.Order do
		for _, condition in Story.Missions[id].facts or {} do
			if condition.fact == "Party" then
				table.insert(out, id)
			end
		end
	end
	return out
end

local function openOnly(id: string): { [string]: StoryTypes.MissionState }
	local states: { [string]: StoryTypes.MissionState } = {}
	for _, other in Story.Order do
		states[other] = if other == id then "Open" else "Locked"
	end
	return states
end

return function(test: TestKit.TestFn)
	test("IncomePerSecondRef : IncomePerMinute / 60 × MultFactor / part de la Fête, bornée", function()
		Equal(EconomyRules.IncomePerSecondRef(240_000, 3, 1), 12_000, "4 000 /s de base × 3")
		Equal(EconomyRules.IncomePerSecondRef(240_000, 3, 2), 6_000, "Fête ×2 retirée")
		Equal(EconomyRules.IncomePerSecondRef(0 / 0, 3, 1), 0, "NaN : 0")
		Equal(EconomyRules.IncomePerSecondRef(-5, 3, 1), 0, "négatif : 0")
		Equal(EconomyRules.IncomePerSecondRef(nil, 3, 1), 0, "absent : 0")
		Equal(EconomyRules.IncomePerSecondRef(6_000, 0 / 0, 0 / 0), 100, "facteur et part invalides : 1")
		Equal(EconomyRules.IncomePerSecondRef(1e300, 1e300, 1), Limits.MaxCents, "plafond A2")
	end)

	test("IncomeRefStep : sous Fête et 60 s après, jamais au-dessus de la valeur sans Fête", function()
		local value, state = EconomyRules.IncomeRefStep(EconomyRules.NewIncomeRef(), 60_000, 1, 1, 100)
		Equal(value, 1_000, "hors Fête : relevé direct")
		-- La Fête démarre : la fenêtre de 60 s mêle avant / pendant ; jamais sous la dernière valeur propre.
		value, state = EconomyRules.IncomeRefStep(state, 90_000, 1, 2, 101)
		Equal(value, 1_000, "début de Fête : max(propre 1 000, 1 500 / 2)")
		value, state = EconomyRules.IncomeRefStep(state, 120_000, 1, 2, 150)
		Equal(value, 1_000, "pleine Fête : 2 000 / 2")
		-- Fin de la Fête : la fenêtre la garde 60 s, la part reste retirée.
		value, state = EconomyRules.IncomeRefStep(state, 120_000, 1, 1, 170)
		Equal(value, 1_000, "20 s après la Fête : encore divisée")
		value, state = EconomyRules.IncomeRefStep(state, 66_000, 1, 1, 211)
		Equal(value, 1_100, "fenêtre propre : relevé direct")
		Equal(state.clean, 1_100)
		-- Achat d'un multiplicateur : la référence monte avec MultFactor.
		value = EconomyRules.IncomeRefStep(state, 66_000, 2, 1, 212)
		Equal(value, 2_200)
	end)

	test(
		"Trouvaille de Steve : 30 s des €/s affichés au moins, l'ancien montant en plancher, plafond D11 gardé",
		function()
			Equal(Economy.StoryFinds.DisplayedIncomeSeconds, 30)
			Equal(StoryRules.DisplayedFloor(500, 4_000), 120_000, "test PS5 : 4 k €/s -> 120 000 au lieu de 500")
			Equal(StoryRules.DisplayedFloor(500, nil), 500, "économie multiplicative éteinte : inchangé")
			Equal(StoryRules.DisplayedFloor(500, 0 / 0), 500)
			Equal(StoryRules.DisplayedFloor(900_000, 4_000), 900_000, "ancien montant plus haut : gardé")
			local base = {
				roll = 0,
				pity = 0,
				revenueCents = 10_000_000,
				openSeconds = 100, -- 25 premières minutes : ancien plafond de 500
				customerEarned = 1e12,
				bonusEarned = 0,
			}
			local old = StoryRules.DrawFind(base)
			Equal(old.cents, Economy.StoryFinds.EarlyCapCents, "sans référence : comportement d'avant")
			Equal(old.capped, "early")
			local withRef = table.clone(base) :: any
			withRef.incomePerSecond = 4_000
			local draw = StoryRules.DrawFind(withRef)
			True(draw.money)
			Equal(draw.cents, 120_000)
			Nil(draw.capped)
			withRef.customerEarned = 100_000 -- plafond D11 : 35 % des primes au plus
			local capped = StoryRules.DrawFind(withRef)
			Equal(capped.capped, "share")
			True(capped.cents <= StoryRules.BonusCap(100_000, 0))
		end
	)

	test(
		"Mission à Fête : une Fête offerte si le joueur n'en a aucune, une seule par mission, reconnexion comprise",
		function()
			local ids = partyMissions()
			True(table.find(ids, "Ch07M3") ~= nil, "« De nuit, lance une Fête » demande une Fête")
			for _, id in ids do
				local story = StoryRules.Empty()
				local states = openOnly(id)
				Equal(StoryRules.PartyGrantDue(story, states, false), id, `{id} : Fête due sans Fête`)
				Nil(StoryRules.PartyGrantDue(story, states, true), `{id} : déjà une Fête, rien`)
				StoryRules.MarkPartyGiven(story, id, 1_000)
				Nil(StoryRules.PartyGrantDue(story, states, false), `{id} : une seule par mission`)
				-- Reconnexion : le don est sauvegardé et relu.
				local reloaded = StoryRules.Sanitize(StoryRules.Encode(story))
				Nil(StoryRules.PartyGrantDue(reloaded, states, false), `{id} : pas de 2e Fête après reconnexion`)
				-- Plus de blocage : jusqu'au don, la mission ouverte sans Fête en demande toujours une.
				local fresh = StoryRules.Sanitize(StoryRules.Encode(StoryRules.Empty()))
				Equal(StoryRules.PartyGrantDue(fresh, states, false), id, `{id} : reconnexion avant le don -> due`)
			end
			local story = StoryRules.Empty()
			Nil(StoryRules.PartyGrantDue(story, openOnly("Ch01M1"), false), "mission sans Fête : rien")
			-- Mission réussie : l'entrée n'est plus écrite.
			StoryRules.MarkPartyGiven(story, "Ch07M3", 1_000)
			story.done.Ch07M3 = 2_000
			Nil(StoryRules.Encode(story).pa, "mission réussie : champ retiré du disque")
			local _, invalid = StoryRules.Sanitize({ d = {}, f = {}, p = 0, n = 0, pa = { Ch01M1 = 5 } })
			Equal(invalid, 1, "Fête notée sur une mission sans Fête : écartée")
		end
	)

	test("Catalogue Bâtir : bâtiment et 1re remontée d'un palier fermé ni vendus ni montrés", function()
		MultPrices.WithEnabled(true, function()
			for _, key in { "BUILD:KidsSledRun", "BUILD:SkiLockers", "LVL:Chair#1" } do
				local need = MultPrices.SaleTier(key)
				True(need ~= nil, `{key} dans l'échelle`)
				if need ~= nil then
					True(MultPrices.Sellable(key, need), `{key} : palier {need} ouvert`)
					if need >= 1 then
						True(not MultPrices.Sellable(key, need - 1), `{key} : caché au palier {need - 1}`)
					end
				end
			end
			True(MultPrices.Sellable("BUILD:Cafe", 0), "bâtiment hors échelle : jamais caché")
		end)
	end)
end
