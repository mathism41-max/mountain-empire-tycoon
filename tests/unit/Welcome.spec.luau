--!strict
-- Welcome.spec : fin de l'accueil et règles qui en dépendent (ACCUEIL_10_MIN §3.5, §6 ; DEC-110 B, C ; Utilities/WelcomeRules), clients de l'ouverture (VisitorRules.AddOpeningSkiers). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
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
		Equal(WelcomeRules.LevelShownSeconds, 210)
		True(not WelcomeRules.LevelVisible(209, false))
		True(WelcomeRules.LevelVisible(210, false))
		True(WelcomeRules.LevelVisible(0, true), "accueil fini : toujours")
		True(not WelcomeRules.LevelVisible(0 / 0, false))
		Equal(ClientContract.PlayerAttributes.LevelVisible, "LevelVisible")
		Equal(ClientContract.PlayerAttributes.WelcomeOver, "WelcomeOver")
	end)

	test("Welcome : une seule apparence pendant le Réveil, celle du guichet, après Léa", function()
		True(not WelcomeRules.LookAllowed("Counter", true, false), "avant Léa : rien")
		True(WelcomeRules.LookAllowed("Counter", true, true))
		True(not WelcomeRules.LookAllowed("TBar", true, true), "les autres attendent")
		True(WelcomeRules.LookAllowed("TBar", false, false), "après le Réveil : toutes")
	end)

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

	test("Welcome : 3 clients équipés à l'ouverture, hors du motif « 1 sur 2 sans matériel »", function()
		Equal(#WelcomeRules.OpeningSkiers, 3)
		True(WelcomeRules.OpeningFresh(100, 130))
		True(not WelcomeRules.OpeningFresh(100, 100 + WelcomeRules.OpeningFreshSeconds + 1), "trop ancien")
		True(not WelcomeRules.OpeningFresh(nil, 100))
		True(not WelcomeRules.OpeningFresh(200, 100), "dans le futur")
		local state = { visitors = {}, nextVisitorId = 1, arrivals = 0 } :: any
		local added = VisitorRules.AddOpeningSkiers(state, WelcomeRules.OpeningSkiers)
		Equal(added, 3)
		Equal(#state.visitors, 3)
		Equal(state.arrivals, 0, "motif des arrivées inchangé")
		for index, visitor in state.visitors do
			Equal(visitor.needsRental, false, "équipé")
			Equal(visitor.timer, WelcomeRules.OpeningSkiers[index])
		end
		Equal(VisitorRules.AddOpeningSkiers(state, { 0, 0 / 0, 500 }), 0, "durées invalides refusées")
	end)
end
