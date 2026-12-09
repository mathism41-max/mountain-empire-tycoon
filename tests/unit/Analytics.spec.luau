--!strict
-- Analytics.spec : DEC-107 G (entonnoir d'arrivée une fois par joueur et dans l'ordre, départs précoces, recettes par type de bâtiment, budget d'envoi, intentions de la boutique), DEC-107 E (PolicyService prudent) et DEC-107 C (radio sortie des coffres, donnée au palier) : règles pures. Propriétaire : lead-luau-developer.
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Analytics = require(ReplicatedStorage.Shared.Config.Analytics)
local AnalyticsRules = require(ReplicatedStorage.Shared.Utilities.AnalyticsRules)
local Catalog = require(ReplicatedStorage.Shared.Config.Catalog)
local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop)
local FunnelRules = require(ReplicatedStorage.Shared.Utilities.FunnelRules)
local LiveChecks = require(ReplicatedStorage.Shared.Utilities.LiveChecks)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local PolicyRules = require(ReplicatedStorage.Shared.Utilities.PolicyRules)
local RefonteSave = require(ReplicatedStorage.Shared.Utilities.RefonteSave)
local SpendRules = require(ReplicatedStorage.Shared.Utilities.SpendRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local STEPS = FunnelRules.Steps

local function fresh()
	return FunnelRules.Start(FunnelRules.New(), true)
end

-- Envoie tout ce qui est prêt (comme TelemetryService.flushFunnel avec un budget illimité) ; renvoie les étapes.
local function flush(state: FunnelRules.FunnelState): (FunnelRules.FunnelState, { number })
	local sent: { number } = {}
	for _, step in FunnelRules.Pending(state) do
		state = FunnelRules.MarkSent(state, step)
		table.insert(sent, step)
	end
	return state, sent
end

return function(test: TestKit.TestFn)
	-- ===== Entonnoir d'arrivée =====

	test("entonnoir : 6 étapes dans l'ordre du DEC-107 G, drapeau dans le format de la sauvegarde", function()
		Equal(#Analytics.OnboardingSteps, 6)
		Equal(FunnelRules.StepCount, 6)
		Equal(STEPS.Arrival, 1)
		Equal(STEPS.FirstLift, 6)
		Equal(FunnelRules.MaxEncoded, RefonteSave.Schema.MaxFunnel, "même borne que RefonteSave")
		Equal(Analytics.ArrivalCinematicId, "Arrival")
	end)

	test("entonnoir : codage / décodage aller-retour ; valeur invalide = pas encore évalué", function()
		local state = fresh()
		state = FunnelRules.AddPurchase(state)
		state = FunnelRules.AddPurchase(state)
		state = (FunnelRules.Achieve(state, STEPS.FirstLift))
		state = flush(state)
		local back = FunnelRules.Decode(FunnelRules.Encode(state))
		Equal(back.sent, state.sent)
		Equal(back.purchases, 2)
		Equal(back.started, true)
		Equal(back.legacy, false)
		for step = 1, 6 do
			Equal(back.achieved[step], state.achieved[step], `étape {step}`)
		end
		True(FunnelRules.Encode(state) <= FunnelRules.MaxEncoded)
		for _, bad in { -1, 0.5, 0 / 0, math.huge, "12", 2 ^ 14 } :: { any } do
			Equal(FunnelRules.Decode(bad).started, false, `{tostring(bad)} : vierge`)
		end
	end)

	test("entonnoir : profil neuf = étape 1 envoyée ; profil ancien = jamais suivi, rien envoyé", function()
		True(FunnelRules.IsFreshProfile({ arrivalSeen = false, padsBought = 0, awakening = true }))
		Equal(FunnelRules.IsFreshProfile({ arrivalSeen = true, padsBought = 0, awakening = true }), false)
		Equal(FunnelRules.IsFreshProfile({ arrivalSeen = false, padsBought = 1, awakening = true }), false)
		Equal(FunnelRules.IsFreshProfile({ arrivalSeen = false, padsBought = 0, awakening = false }), false)
		local _, sent = flush(fresh())
		Equal(#sent, 1)
		Equal(sent[1], STEPS.Arrival)
		local old = FunnelRules.Start(FunnelRules.New(), false)
		Equal(old.legacy, true)
		Equal(#FunnelRules.Pending(old), 0, "ancien : rien à envoyer")
		local after = FunnelRules.AddPurchase(old)
		Equal(after, old, "ancien : un achat ne change rien")
		local again = FunnelRules.Start(old, true)
		Equal(again, old, "déjà évalué : Start ne change rien")
	end)

	test("entonnoir : une étape n'est envoyée qu'une fois, et jamais avant la précédente", function()
		local state = flush(fresh())
		-- 1re remontée AVANT Léa : gardée, pas envoyée (Roblox compterait les étapes sautées comme faites).
		state = (FunnelRules.Achieve(state, STEPS.FirstLift))
		local sent
		state, sent = flush(state)
		Equal(table.concat(sent, ","), "2", "agir implique la cinématique ; la remontée attend les achats et Léa")
		for _ = 1, 5 do
			state = FunnelRules.AddPurchase(state)
		end
		state, sent = flush(state)
		Equal(table.concat(sent, ","), "3,4", "1er et 5e achat ; la remontée attend toujours Léa")
		local fresh2
		state, fresh2 = FunnelRules.Achieve(state, STEPS.LeaHired)
		True(fresh2)
		state, sent = flush(state)
		Equal(table.concat(sent, ","), "5,6", "Léa puis la remontée gardée")
		local _, again = FunnelRules.Achieve(state, STEPS.LeaHired)
		Equal(again, false, "déjà atteinte")
		Equal(FunnelRules.IsActive(state), false, "tout est envoyé")
		local _, nothing = flush(state)
		Equal(#nothing, 0)
	end)

	test("entonnoir : 1er achat au 1er débit, 5e au 5e ; agir implique la fin de la cinématique", function()
		local state = flush(fresh())
		state = FunnelRules.AddPurchase(state)
		True(state.achieved[STEPS.FirstPurchase])
		True(state.achieved[STEPS.Cinematic], "accusé perdu : la cinématique est forcément finie")
		Equal(state.achieved[STEPS.FifthPurchase], false)
		for _ = 1, 3 do
			state = FunnelRules.AddPurchase(state)
		end
		Equal(state.achieved[STEPS.FifthPurchase], false, "4 achats")
		state = FunnelRules.AddPurchase(state)
		True(state.achieved[STEPS.FifthPurchase], "5e achat")
		Equal(FunnelRules.AddPurchase(state).purchases, 5, "compteur borné")
	end)

	test("cinématique : façon de finir (Finished, Skipped, Off), 3 événements distincts", function()
		Equal(FunnelRules.Ending("Finished"), "Finished")
		Equal(FunnelRules.Ending("Skipped"), "Skipped")
		Equal(FunnelRules.Ending("Off"), "Off")
		Nil(FunnelRules.Ending("Passée"))
		Nil(FunnelRules.Ending(nil))
		Nil(FunnelRules.Ending(1))
		local names = Analytics.CinematicEvents
		True(names.Finished ~= names.Skipped and names.Skipped ~= names.Off and names.Off ~= names.Finished)
	end)

	test("départs : 0 à 60 s, puis 61 à 180 s, rien au-delà", function()
		Equal(FunnelRules.DepartureEvent(0), Analytics.Departure.EarlyEvent)
		Equal(FunnelRules.DepartureEvent(60), Analytics.Departure.EarlyEvent)
		Equal(FunnelRules.DepartureEvent(60.9), Analytics.Departure.EarlyEvent, "secondes entières")
		Equal(FunnelRules.DepartureEvent(61), Analytics.Departure.LateEvent)
		Equal(FunnelRules.DepartureEvent(180), Analytics.Departure.LateEvent)
		Nil(FunnelRules.DepartureEvent(181))
		Nil(FunnelRules.DepartureEvent(-1))
		Nil(FunnelRules.DepartureEvent(0 / 0))
	end)

	test("drapeau sauvegardé : clé `af` écrite seulement si posée, relue et bornée", function()
		local fields = RefonteSave.Defaults()
		local plain = RefonteSave.Encode(fields)
		Nil(plain.onboarding.af, "profil sans drapeau : clé absente")
		local decoded = RefonteSave.Decode(plain)
		Nil(decoded.onboarding.funnel)
		local sentState = flush(fresh())
		local value = FunnelRules.Encode(sentState)
		fields.onboarding.funnel = value
		local encoded = RefonteSave.Encode(fields)
		Equal(encoded.onboarding.af, value)
		local back = RefonteSave.Decode(encoded)
		Equal(back.onboarding.funnel, value)
		encoded.onboarding.af = 2 ^ 20
		local clamped, fixes = RefonteSave.Decode(encoded)
		Equal(clamped.onboarding.funnel, RefonteSave.Schema.MaxFunnel)
		True(#fixes >= 1, "correction comptée")
	end)

	-- ===== Boutique Robux =====

	test("boutique : intentions « Open » et « View, produit » seulement, nombre exact d'arguments", function()
		True(FunnelRules.ValidShopIntent("Open"))
		True(FunnelRules.ValidShopIntent("View", "PackPioneer"))
		Equal(FunnelRules.ValidShopIntent("Open", "Vip"), false)
		Equal(FunnelRules.ValidShopIntent("View"), false)
		Equal(FunnelRules.ValidShopIntent("View", "Inconnu"), false)
		Equal(FunnelRules.ValidShopIntent("View", "Vip", 1), false)
		Equal(FunnelRules.ValidShopIntent("Buy", "Vip"), false, "achat jamais par cette Remote")
		Equal(FunnelRules.ValidShopIntent(), false)
		Equal(#Analytics.ShopSteps, 4)
		local remote = Network.Remotes.ShopFunnel
		Equal(remote.direction, "ToServer")
		True(remote.rateLimit ~= nil, "seau obligatoire")
	end)

	-- ===== Argent =====

	test("recettes : parts par type de bâtiment, somme EXACTE du montant crédité", function()
		local report = {
			earned = 1000,
			cocoaCents = 200,
			smallCents = 100,
			villageCents = 0,
			lessonCents = 50,
			barCents = 0,
			packCents = 150,
			queueSaleCents = 40, -- déjà dans cocoaCents
		}
		local parts = AnalyticsRules.ReportParts(report)
		Equal(parts["Customer:Tickets"], 500, "reste = guichet")
		Equal(parts["Customer:Cafe"], 200)
		local split = AnalyticsRules.Split(parts, 2333) -- courbe B, facteurs de dépense
		local sum = 0
		for _, value in split do
			sum += value
			True(value > 0 and value % 1 == 0, "entier > 0")
		end
		Equal(sum, 2333, "somme exacte")
		Nil(split["Customer:Village"], "part nulle absente")
		local zero = AnalyticsRules.Split(AnalyticsRules.ReportParts({ earned = 0 }), 7)
		Equal(zero["Customer:Tickets"], 7, "sans détail : guichet")
		Equal(next(AnalyticsRules.Split(parts, 0)), nil)
		Equal(next(AnalyticsRules.Split(parts, 0 / 0)), nil)
	end)

	test("argent : raisons classées (Customer à part, Debug jamais), dépenses = achats", function()
		local flow, kind, sku = AnalyticsRules.Classify("Starting", 500)
		Equal(flow, "Source")
		Equal(kind, "Onboarding")
		Equal(sku, "Starting")
		Equal((AnalyticsRules.Classify("DailyGift", 1)), "Source")
		Equal(select(2, AnalyticsRules.Classify("Offline", 1)), "TimedReward")
		Nil((AnalyticsRules.Classify("Customer", 10)), "Customer : par type de bâtiment")
		Nil((AnalyticsRules.Classify("Debug", 10)))
		Nil((AnalyticsRules.Classify("Debug", -10)))
		flow, kind, sku = AnalyticsRules.Classify("Pad", -300)
		Equal(flow, "Sink")
		Equal(kind, "Shop")
		Equal(sku, "Pad")
		Nil((AnalyticsRules.Classify("Pad", 0)))
		Equal(AnalyticsRules.Euros(12345), 123.45)
	end)

	test("argent : au plus N événements par minute, le reste regroupé en « Other »", function()
		local totals: { [string]: number } = {}
		for index = 1, 15 do
			AnalyticsRules.Add(totals, AnalyticsRules.Key("Source", "Gameplay", `Sku{index}`), index * 100)
		end
		AnalyticsRules.Add(totals, AnalyticsRules.Key("Sink", "Shop", "Pad"), 50)
		AnalyticsRules.Add(totals, AnalyticsRules.Key("Sink", "Shop", "Pad"), 0 / 0)
		Equal(totals["Sink|Shop|Pad"], 50, "montant invalide ignoré")
		local entries = AnalyticsRules.Collapse(totals, 10)
		True(#entries <= 10, `{#entries} événements`)
		local total, expected = 0, 50
		for index = 1, 15 do
			expected += index * 100
		end
		for _, entry in entries do
			total += entry.cents
		end
		Equal(total, expected, "rien n'est perdu au regroupement")
		Equal(entries[1].sku, "Sku15", "le plus gros d'abord")
		Equal(#AnalyticsRules.Collapse({ ["Source|Gameplay|A"] = 1 }, 10), 1)
	end)

	test("budget : l'argent laisse toujours une réserve aux entonnoirs ; recharge par minute", function()
		local players = 2
		local capacity = AnalyticsRules.Capacity(players)
		Equal(capacity, Analytics.Budget.BaseShare + 2 * Analytics.Budget.PerPlayer)
		local bucket = AnalyticsRules.NewBucket(0, players)
		local economy = 0
		while AnalyticsRules.Take(bucket, 0, players, "Economy") do
			economy += 1
		end
		True(economy < capacity, "l'argent s'arrête avant la fin du seau")
		True(AnalyticsRules.Take(bucket, 0, players, "Funnel"), "un entonnoir passe encore")
		local funnel = 1
		while AnalyticsRules.Take(bucket, 0, players, "Funnel") do
			funnel += 1
		end
		Equal(economy + funnel, capacity, "seau entier consommé")
		Equal(AnalyticsRules.Take(bucket, 0, players, "Funnel"), false, "vide")
		True(AnalyticsRules.Take(bucket, 60, players, "Economy"), "rechargé après une minute")
	end)

	-- ===== PolicyService (DEC-107 E) =====

	test("PolicyService : échec, réponse vide ou champ absent = restreint ; seul false ouvre", function()
		local known, restricted = PolicyRules.FromCall(false, "HTTP 500")
		Equal(known, false)
		Equal(restricted, true)
		Equal(select(2, PolicyRules.FromCall(true, nil)), true)
		Equal(select(2, PolicyRules.FromCall(true, {})), true)
		Equal(select(2, PolicyRules.FromCall(true, { ArePaidRandomItemsRestricted = "false" })), true)
		Equal(select(2, PolicyRules.FromCall(true, { ArePaidRandomItemsRestricted = true })), true)
		known, restricted = PolicyRules.FromCall(true, { ArePaidRandomItemsRestricted = false })
		Equal(known, true)
		Equal(restricted, false)
		local state = PolicyRules.NewState()
		True(PolicyRules.IsRestricted(state), "réponse pas encore arrivée : restreint")
		True(PolicyRules.IsRestricted(nil))
		Equal(PolicyRules.PaidChestRefusal(state), "RegionRestricted")
		state.known, state.restricted = true, false
		Equal(PolicyRules.IsRestricted(state), false)
		Nil(PolicyRules.PaidChestRefusal(state))
		state.override = true
		True(PolicyRules.IsRestricted(state), "dérogation Studio : joueur restreint simulé")
		state.override = nil
		Equal(PolicyRules.IsRestricted(state), false)
	end)

	-- ===== Radio (DEC-107 C) =====

	test(
		"radio : hors des coffres, récompense de progression au rang 69 ; un Épique provisoire la remplace",
		function()
			local radio = EconomyShop.Radio.ItemId
			for _, entry in EconomyShop.Items do
				True(entry.id ~= radio, "radio jamais tirée en coffre")
			end
			True(Catalog.RewardIds[radio] == true)
			True(Catalog.ById[radio] ~= nil, "possession, pose et capacité gardées")
			Equal(Catalog.Index[radio], 69, "rang d'origine : un joueur qui la possède la garde")
			local placeholder = Catalog.ById.EpicPlaceholdV7
			assert(placeholder, "objet provisoire présent")
			Equal(placeholder.rarity, "Epic")
			Equal(Catalog.Index.EpicPlaceholdV7, #Catalog.Order, "rang neuf, à la fin")
			local epics = 0
			for _, entry in EconomyShop.Items do
				if entry.rarity == "Epic" then
					epics += 1
				end
			end
			Equal(epics, EconomyShop.ItemsPerRarity.Epic, "toujours 25 Épiques tirables")
			Equal(#LiveChecks.Catalog(), 0, table.concat(LiveChecks.Catalog(), " ; "))
		end
	)

	test("radio : due au palier GrantTier si pas encore possédée ; garde ses +10 %", function()
		local tier = EconomyShop.Radio.GrantTier
		Equal(tier, 2, "palier provisoire (à confirmer par l'économie)")
		Equal(SpendRules.RadioDue(false, tier - 1), false)
		True(SpendRules.RadioDue(false, tier))
		True(SpendRules.RadioDue(false, 10))
		Equal(SpendRules.RadioDue(true, 10), false, "déjà possédée : rien")
		Equal(SpendRules.RadioDue(false, 0 / 0), false)
		Equal(SpendRules.RadioDue(false, "2"), false)
		Equal(SpendRules.Permanent(true), 1.1)
	end)
end
