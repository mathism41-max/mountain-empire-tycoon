--!strict
-- Welcome.spec : fin de l'accueil et règles qui en dépendent (ACCUEIL_10_MIN §3.5, §6 ; DEC-110 B, C ; Utilities/WelcomeRules), clients de l'ouverture (VisitorRules.AddOpeningSkiers). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local PadRules = require(Shared.Utilities.PadRules)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local WelcomeRules = require(Shared.Utilities.WelcomeRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Near = TestKit.Equal, TestKit.True, TestKit.Near

local function input(overrides: { [string]: any }): WelcomeRules.OverInput
	local base: { [string]: any } = {
		awakening = true,
		playSeconds = 120,
		heritageSeenAt = nil,
		sessionStartedAt = 1000,
		acked = false,
		now = 1200,
	}
	for key, value in overrides do
		base[key] = value
	end
	return base :: any
end

return function(test: TestKit.TestFn)
	test("Welcome : l'accueil dure jusqu'à la cinématique finie, ou 10:00 de jeu", function()
		True(not WelcomeRules.IsOver(input({})), "début : accueil")
		True(WelcomeRules.IsOver(input({ playSeconds = 600 })), "10:00 de jeu")
		True(not WelcomeRules.IsOver(input({ playSeconds = 599 })))
		True(WelcomeRules.IsOver(input({ awakening = false })), "carnet acheté : accueil fini")
		-- Réparé pendant la session : fini à l'accusé de la cinématique, sinon après le délai de grâce.
		True(not WelcomeRules.IsOver(input({ heritageSeenAt = 1150 })), "cinématique en cours")
		True(WelcomeRules.IsOver(input({ heritageSeenAt = 1150, acked = true })), "accusé reçu")
		True(WelcomeRules.IsOver(input({ heritageSeenAt = 1200 - WelcomeRules.AckGraceSeconds })), "sans accusé")
		True(WelcomeRules.IsOver(input({ heritageSeenAt = 900 })), "vue dans une session précédente")
		True(not WelcomeRules.IsOver(input({ heritageSeenAt = 0 / 0 })), "valeur invalide ignorée")
		True(not WelcomeRules.IsOver(input({ playSeconds = 0 / 0 })))
	end)

	test("Welcome : niveau affiché après 3:30 (DEC-110 C)", function()
		Equal(WelcomeRules.LevelShownSeconds, 300, "DEC-190 : 5 min")
		True(not WelcomeRules.LevelVisible(299, false))
		True(WelcomeRules.LevelVisible(300, false))
		True(not WelcomeRules.LevelVisible(120, true), "DEC-190 : accueil fini ne suffit plus")
		True(not WelcomeRules.LevelVisible(0 / 0, false))
		Equal(ClientContract.PlayerAttributes.LevelVisible, "LevelVisible")
		Equal(ClientContract.PlayerAttributes.WelcomeOver, "WelcomeOver")
	end)

	test(
		"Welcome : une seule apparence pendant l'accueil, celle du guichet, après Léa ; toutes après (QA m5)",
		function()
			-- 2e argument : accueil en cours (Réveil ET pas fini).
			True(not WelcomeRules.LookAllowed("Counter", true, false), "avant Léa : rien")
			True(WelcomeRules.LookAllowed("Counter", true, true))
			True(not WelcomeRules.LookAllowed("TBar", true, true), "les autres attendent la fin de la cinématique")
			True(WelcomeRules.LookAllowed("TBar", false, false), "accueil fini ou Réveil fini : toutes")
			-- Ouverture pendant le Réveil (avant le carnet) : dès Léa, et toutes après la fin de l'accueil.
			True(not WelcomeRules.LookOpen(true, false, false), "accueil en cours, sans Léa : fermé")
			True(WelcomeRules.LookOpen(true, false, true), "Léa : le guichet")
			True(WelcomeRules.LookOpen(true, true, false), "accueil fini : ouvert même sans Léa")
			True(not WelcomeRules.LookOpen(false, true, true), "hors Réveil : règle du carnet (LookRules.IsOpen)")
		end
	)

	test("Welcome : 1er cadeau du jour à la fin de l'accueil ou à la 2e session", function()
		True(not WelcomeRules.FirstGiftAllowed(true, false, 1), "1re session, accueil en cours")
		True(WelcomeRules.FirstGiftAllowed(true, true, 1), "fin de l'accueil")
		True(WelcomeRules.FirstGiftAllowed(true, false, 2), "2e session")
		True(WelcomeRules.FirstGiftAllowed(false, false, 1), "les cadeaux suivants ne dépendent pas de l'accueil")
	end)

	test("Welcome : encaissement à la main toutes les 2,5 s (tolérance réseau 0,2 s)", function()
		Equal(WelcomeRules.HandServeSeconds, 2.5)
		local ok, wait = WelcomeRules.HandServe(nil, 10)
		True(ok)
		Equal(wait, 0)
		ok, wait = WelcomeRules.HandServe(10, 11)
		True(not ok, "trop tôt")
		Near(wait, 1.5, 1e-6)
		ok = WelcomeRules.HandServe(10, 12.35)
		True(ok, "dans la tolérance")
		ok = WelcomeRules.HandServe(10, 12.25)
		True(not ok)
		ok = WelcomeRules.HandServe(0 / 0, 12)
		True(ok, "valeur invalide : pas de blocage")
	end)

	test("Welcome (QA M1) : appui gardé unique, cadence revérifiée, jamais 2 clients par 2,5 s", function()
		local SECONDS, SLACK = WelcomeRules.HandServeSeconds, WelcomeRules.HandServeSlack
		-- Modèle de CounterService.onCounterServe : décision pure, appui gardé servi après `wait` (cadence revérifiée),
		-- créneau retenu par HandServeSlot. File toujours pleine (chaque service trouve un client).
		local function simulate(presses: { number }): { number }
			local served: { number } = {}
			local lastAt: number? = nil
			local heldUntil: number? = nil
			local function serve(at: number)
				lastAt = WelcomeRules.HandServeSlot(lastAt, at)
				table.insert(served, at)
			end
			local function fireHeld(upTo: number)
				local due = heldUntil
				if due ~= nil and due <= upTo then
					heldUntil = nil
					if WelcomeRules.HandServe(lastAt, due) then
						serve(due)
					end
				end
			end
			for _, at in presses do
				fireHeld(at)
				local decision, wait = WelcomeRules.HandServeDecision(lastAt, at, heldUntil ~= nil)
				if decision == "Serve" then
					serve(at)
				elseif decision == "Hold" then
					heldUntil = at + wait
				end
			end
			fireHeld(math.huge)
			return served
		end
		-- Scénario du rapport QA : 0 ; 0,1 (gardé jusqu'à 2,5) ; 2,35 (ignoré : un appui est déjà gardé) ; 2,5.
		local served = simulate({ 0, 0.1, 2.35, 2.5 })
		Equal(served[1], 0)
		Near(served[2], 2.5, 1e-9, "l'appui gardé part à 2,5 s")
		True(#served <= 3, "pas de service supplémentaire à 2,35 s")
		for index = 2, #served do
			True(
				served[index] - served[index - 1] >= SECONDS - SLACK - 1e-9,
				`écart {served[index] - served[index - 1]}`
			)
		end
		Equal((WelcomeRules.HandServeDecision(0, 0.1, true)), "Ignore")
		Equal((WelcomeRules.HandServeDecision(0, 2.35, false)), "Serve", "dans la tolérance")
		local decision, wait = WelcomeRules.HandServeDecision(0, 1, false)
		Equal(decision, "Hold")
		Near(wait, 1.5, 1e-9)
		-- Tolérance non cumulable : un appui à 2,3 s compte pour le créneau de 2,5 s.
		Equal(WelcomeRules.HandServeSlot(0, 2.3), 2.5)
		Equal(WelcomeRules.HandServeSlot(0, 4), 4, "en retard : l'instant de l'appui")
		Equal(WelcomeRules.HandServeSlot(nil, 7), 7)
		Equal(WelcomeRules.HandServeSlot(0 / 0, 7), 7)
		-- Martelages sur 60 s (régulier 4 Hz, irrégulier, macro 2,35 / 0,15) : au plus 1 client par 2,5 s.
		local rng = Random.new(42)
		local patterns: { { number } } = { {}, {}, {} }
		for step = 0, 240 do
			table.insert(patterns[1], step * 0.25)
		end
		local clock = 0
		while clock < 60 do
			table.insert(patterns[2], clock)
			clock += rng:NextNumber(0.05, 0.9)
		end
		clock = 0
		while clock < 60 do
			table.insert(patterns[3], clock)
			table.insert(patterns[3], clock + 2.35)
			clock += 2.5
		end
		table.sort(patterns[3])
		for index, presses in patterns do
			local times = simulate(presses)
			local horizon = presses[#presses]
			for first = 1, #times do
				for last = first + 1, #times do
					-- Entre deux services, au moins (n - 1) créneaux de 2,5 s, moins une seule tolérance.
					local span = times[last] - times[first]
					True(
						span >= (last - first) * SECONDS - SLACK - 1e-9,
						`motif {index} : {last - first + 1} clients en {span} s`
					)
				end
			end
			True(
				#times <= math.floor((horizon + SLACK) / SECONDS) + 2,
				`motif {index} : {#times} clients en {horizon} s`
			)
		end
	end)

	test("Welcome : 4 clients équipés à l'ouverture, hors du motif « 1 sur 2 sans matériel »", function()
		-- ACCUEIL_10_MIN v1.4 (§14) : 4e client à 38 s (valeurs lues aussi par economy_onboarding_sim.py).
		Equal(#WelcomeRules.OpeningSkiers, 4)
		Equal(WelcomeRules.OpeningSkiers[4], 38, "4e client à 38 s")
		True(WelcomeRules.OpeningFresh(100, 130))
		True(not WelcomeRules.OpeningFresh(100, 100 + WelcomeRules.OpeningFreshSeconds + 1), "trop ancien")
		True(not WelcomeRules.OpeningFresh(nil, 100))
		True(not WelcomeRules.OpeningFresh(200, 100), "dans le futur")
		-- QA m2 : achetée avant cette session (retour rapide) : les 3 skieurs ne reviennent pas.
		True(WelcomeRules.OpeningFresh(100, 130, 90), "achetée pendant la session")
		True(WelcomeRules.OpeningFresh(100, 130, 100), "même seconde que le début de session")
		True(not WelcomeRules.OpeningFresh(100, 130, 120), "achetée avant la reconnexion")
		True(not WelcomeRules.OpeningFresh(100, 130, 0 / 0), "début de session illisible : rien")
		local state = { visitors = {}, nextVisitorId = 1, arrivals = 0 } :: any
		local added = VisitorRules.AddOpeningSkiers(state, WelcomeRules.OpeningSkiers)
		Equal(added, 4)
		Equal(#state.visitors, 4)
		Equal(state.arrivals, 0, "motif des arrivées inchangé")
		for index, visitor in state.visitors do
			Equal(visitor.needsRental, false, "équipé")
			Equal(visitor.timer, WelcomeRules.OpeningSkiers[index])
		end
		Equal(VisitorRules.AddOpeningSkiers(state, { 0, 0 / 0, 500 }), 0, "durées invalides refusées")
	end)

	test("Welcome v1.4 : Welcome3 pendant l'accueil envoie 1 client équipé à 8 s, une fois", function()
		local welcome3 = WelcomeRules.PadSkiers.Welcome3
		True(welcome3 ~= nil, "Welcome3 envoie un client")
		Equal(#welcome3, 1)
		Equal(welcome3[1], 8, "8 s de marche jusqu'au guichet")
		True(table.isfrozen(WelcomeRules.PadSkiers) and table.isfrozen(welcome3), "valeurs gelées")
		-- Accueil en cours, pas encore envoyé : le client part.
		Equal(WelcomeRules.PadSkiersFor("Welcome3", true, false), welcome3)
		-- Une seule fois (garde du serveur), rien après l'accueil, rien pour une autre plaque ni une valeur douteuse.
		Equal(WelcomeRules.PadSkiersFor("Welcome3", true, true), nil, "déjà envoyé")
		Equal(WelcomeRules.PadSkiersFor("Welcome3", false, false), nil, "accueil fini")
		Equal(WelcomeRules.PadSkiersFor("Welcome2", true, false), nil, "autre plaque")
		Equal(WelcomeRules.PadSkiersFor(nil, true, false), nil)
		Equal(WelcomeRules.PadSkiersFor(3, true, false), nil)
		-- Pas au rechargement : la plaque achetée est inscrite dans le profil ; un 2e achat (seul déclencheur, après un
		-- achat validé) est refusé « Owned », et le chargement n'appelle pas PadSkiersFor.
		local onboarding = { phase = "Awakening", pads = { Welcome3 = 1000 } } :: any
		local ok, refusal = PadRules.CanBuy("Welcome3", onboarding, 0)
		Equal(ok, false)
		Equal(refusal, "Owned", "Welcome3 déjà achetée : aucun 2e client")
		-- Équipé, hors du motif « 1 sur 2 » : même chemin que l'ouverture.
		local state = { visitors = {}, nextVisitorId = 1, arrivals = 0 } :: any
		Equal(VisitorRules.AddOpeningSkiers(state, welcome3), 1)
		Equal(state.visitors[1].needsRental, false, "équipé")
		Equal(state.visitors[1].timer, 8)
		Equal(state.arrivals, 0, "motif des arrivées inchangé")
	end)

	test("Play du 2026-12-10 : carrousel et boosts à réserve 0 attendent la fin de l'accueil", function()
		Equal(WelcomeRules.CarouselAllowed(nil), false, "accueil en cours (attribut absent)")
		Equal(WelcomeRules.CarouselAllowed(false), false)
		Equal(WelcomeRules.CarouselAllowed("true"), false, "seulement le booléen")
		Equal(WelcomeRules.CarouselAllowed(true), true, "accueil fini")
		Equal(WelcomeRules.ShowBoostTile(false, nil), false, "réserve 0 pendant l'accueil : cachée")
		Equal(WelcomeRules.ShowBoostTile(true, nil), true, "réserve ou effet en cours : montrée")
		Equal(WelcomeRules.ShowBoostTile(false, true), true, "après l'accueil : « quand il revient »")
		Equal(ClientContract.PlayerAttributes.WelcomeOver, "WelcomeOver")
	end)
end
