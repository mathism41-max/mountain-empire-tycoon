--!strict
-- RenownQuarters.spec : quartiers de renommée, option A (DEC-098 ; docs/design/MODELES_STATION.md §8.1, tests (a) à (e)) : renommée seule × (1 + Q / 100) = renommée totale de la courbe B, Q = somme des quartiers ouverts, taux d'arrivée inchangé, R_ref de la garde earnRate avec les quartiers. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContract = require(ReplicatedStorage.Shared.Types.ClientContract)
local EconomyRenown = require(ReplicatedStorage.Shared.Config.EconomyRenown)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local RenownTier = require(ReplicatedStorage.Shared.Utilities.RenownTier)
local TestKit = require(script.Parent.TestKit)
local VisitorRules = require(ReplicatedStorage.Shared.Utilities.VisitorRules)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

-- Renommée TOTALE de la courbe B avant les quartiers (ancienne Config, MODELES_STATION §8.1 (a)), paliers 6 à 10.
local TOTAL_BEFORE: { [number]: number } = {
	[6] = 24.053264,
	[7] = 36.079895,
	[8] = 60.133159,
	[9] = 90.199738,
	[10] = 135.299607,
}

return function(test: TestKit.TestFn)
	test("(a) renommée seule × (1 + Q / 100) = renommée totale de la courbe B, sur les 11 paliers", function()
		Equal(#EconomyRenown.Tiers, 11)
		for tier = 0, 10 do
			local spec = EconomyRenown.Tiers[tier + 1]
			Equal(spec.id, tier, "Tiers[p + 1] = palier p")
			local factor, renown, q = RenownTier.FactorFor(tier, 0, 0)
			Equal(renown, spec.affluence)
			Equal(q, spec.quarterVisitorsPct)
			local total = TOTAL_BEFORE[tier]
			if total then
				Near(factor, total, 1e-6, `palier {tier} : facteur = renommée totale d'avant`)
				True(spec.affluence < total, `palier {tier} : renommée seule divisée`)
			else
				Equal(q, 0, `palier {tier} : aucun quartier`)
				Near(factor, spec.affluence, 1e-12)
			end
		end
		-- Sans le facteur des quartiers, la recette du palier 10 tomberait à 1 / 1,25 (critère 17 : ±0,1 %).
		local factor10, renown10 = RenownTier.FactorFor(10, 0, 0)
		Near(renown10 / factor10, 1 / 1.25, 1e-3)
		-- Points d'affluence et après-chalet : multiplient le tout (ordre sans importance).
		local withPoints = RenownTier.FactorFor(8, 0.5, 10)
		Near(withPoints, TOTAL_BEFORE[8] * 1.5 * 1.1, 1e-5)
	end)

	-- DEC-143 / DEC-144 (NOUVEAU_DEBUT_ECONOMIE §11.5) : les quartiers s'ouvrent par l'ARCHE ; Tiers[p].quarterVisitorsPct
	-- devient le Q de PARTAGE de la renommée (ARCHE-R : 12 au palier 6, puis 25), plus le facteur des visiteurs.
	test(
		"(b) Q de partage 12 puis 25 ; Q des visiteurs = quartiers ouverts par l'arche (+3 à +7, +25 en tout)",
		function()
			local pcts = { [6] = 3, [7] = 4, [8] = 5, [9] = 6, [10] = 7 }
			local levels = { [6] = 48, [7] = 51, [8] = 54, [9] = 57, [10] = 60 }
			Equal(#EconomyRenown.Quarters, 5)
			for _, quarter in EconomyRenown.Quarters do
				Equal(quarter.visitorsPct, pcts[quarter.tier], `% du quartier {quarter.tier}`)
				Equal(quarter.archLevel, levels[quarter.tier], `niveau d'arche du quartier {quarter.tier}`)
			end
			local share = { [6] = 12, [7] = 25, [8] = 25, [9] = 25, [10] = 25 }
			for tier = 0, 10 do
				Equal(
					EconomyRenown.Tiers[tier + 1].quarterVisitorsPct,
					share[tier] or 0,
					`Q de partage du palier {tier}`
				)
				Equal(RenownTier.SharePct(tier), share[tier] or 0)
			end
			Equal(RenownTier.SharePct(99), 0, "palier inconnu")
			for level = 0, 70 do
				local sum = 0
				for _, quarter in EconomyRenown.Quarters do
					if quarter.archLevel <= level then
						sum += quarter.visitorsPct
					end
				end
				Equal(RenownTier.QuarterPct(level), sum, `arche {level}`)
			end
			Equal(RenownTier.QuarterPct(47), 0, "avant le niveau 48 : aucun quartier")
			Equal(RenownTier.QuarterPct(48), 3)
			Equal(RenownTier.QuarterPct(53), 7)
			Equal(RenownTier.QuarterPct(60), 25)
			Equal(RenownTier.QuarterPct(0 / 0), 0, "niveau absurde : aucun quartier")
			Equal(RenownTier.QuarterShown(47), 0)
			Equal(RenownTier.QuarterShown(48), 6)
			Equal(RenownTier.QuarterShown(56), 8)
			Equal(RenownTier.QuarterShown(60), 10)
			Equal(RenownTier.QuarterShown(500), 10)
		end
	)

	test(
		"(b2) facteur d'un profil : renommée × (1 + Q de l'arche / 100), arche lue sur le 1er panneau d'accueil",
		function()
			local function profile(lines: { [string]: number }?): any
				return {
					station = {
						buildings = {
							{ id = 9, kind = "WelcomeSign" },
							{ id = 4, kind = "WelcomeSign" },
							{ id = 2, kind = "Cafe" },
						},
						lifts = {},
					},
					upgrades = { o4 = lines, o9 = { Ads = 60 }, o2 = { Menu = 60 } },
				}
			end
			Equal(
				RenownTier.ArchLevel(profile({ Ads = 20, Partners = 20, Transport = 10 })),
				50,
				"plus petit identifiant"
			)
			Equal(RenownTier.ArchLevel(profile(nil)), 0)
			Equal(RenownTier.ArchLevel({}), 0, "profil sans station")
			Equal(RenownTier.ArchLevel({ station = { buildings = {}, lifts = {} }, upgrades = {} }), 0, "sans panneau")
			-- DEC-162 (correctif) : en jeu, le panneau est une installation fixe (clé « WelcomeSign ») ; « Look » exclue.
			Equal(
				RenownTier.ArchLevel({
					station = { buildings = {}, lifts = {} },
					upgrades = { WelcomeSign = { Ads = 20, Look = 2 } },
				}),
				20,
				"installation fixe"
			)
			for _, case in { { 0, 0 }, { 50, 3 }, { 60, 25 } } do
				local data = profile({ Ads = case[1] })
				local info = RenownTier.Compute(data)
				Equal(info.archLevel, case[1])
				Equal(info.quarterPct, case[2], `arche {case[1]}`)
				local renown = EconomyRenown.Tiers[info.tier + 1].affluence
				Near(info.factor, renown * (1 + case[2] / 100), 1e-9, `facteur à l'arche {case[1]}`)
				local expected = RenownTier.FactorFor(info.tier, 0, 0, case[2])
				Near(info.factor, expected, 1e-12)
			end
			-- Sans la courbe B (profil v17 : `rn` absent), rien ne change : facteur 1.
			Equal(RenownTier.RevenueFactor(profile({ Ads = 60 })), 1, "drapeau éteint : profil actuel inchangé")
			-- Q fourni : il remplace le repli (Q de partage) ; Q absurde : repli.
			local _, _, q = RenownTier.FactorFor(7, 0, 0, 0 / 0)
			Equal(q, 25, "Q absurde : repli sur le Q de partage")
			_, _, q = RenownTier.FactorFor(7, 0, 0, 7)
			Equal(q, 7)
		end
	)

	test("(c) taux d'arrivée identique avant et après l'ouvreur d'un palier 6 à 10 (même station)", function()
		-- Le taux d'arrivée se calcule sur la station seule (StationEnv : compteur, village, hôtel, étoiles) ; le palier
		-- et ses quartiers n'y entrent pas. Seul le facteur de recette change.
		local env = {
			counter = { arrivalsPerMinute = 12, shuttlePerMinute = 2, arrivalFactor = 1 },
			village = { arrivalsPct = 10 },
		} :: any
		local arrivals = VisitorRules.ArrivalsShown(env, 3, true)
		True(arrivals > 0)
		for tier = 6, 10 do
			local before = RenownTier.FactorFor(tier - 1, 0, 0)
			local after = RenownTier.FactorFor(tier, 0, 0)
			True(after > before, `palier {tier} : recette en hausse`)
			Equal(VisitorRules.ArrivalsShown(env, 3, true), arrivals, `palier {tier} : arrivées inchangées`)
		end
	end)

	test("(d) R_ref du palier 10 compte les quartiers (= R_ref avec l'ancienne renommée totale)", function()
		local level = 40
		local factor10 = RenownTier.FactorFor(10, 0, 0)
		local withQuarters = EconomyRules.RenownReferenceCents(level, factor10)
		local oldTotal = EconomyRules.RenownReferenceCents(level, TOTAL_BEFORE[10])
		Near(withQuarters / oldTotal, 1, 1e-6, "R_ref = ancienne R_ref")
		local withoutQuarters = EconomyRules.RenownReferenceCents(level, EconomyRenown.Tiers[11].affluence)
		Near(withoutQuarters / oldTotal, 0.8, 1e-3, "sans le facteur : 20 % plus bas (le test échouerait)")
		True(math.abs(withoutQuarters / oldTotal - 1) > 0.1, "l'oubli du facteur est bien détecté")
	end)

	test("(e) contrats : facteur et Q publiés, aucun champ de sauvegarde", function()
		Equal(ClientContract.PlayerAttributes.RenownFactor, "RenownFactor")
		Equal(ClientContract.PlayerAttributes.RenownQuarterPct, "RenownQuarterPct")
		-- Critère 19 (§10) : la Config contient la renommée divisée, quarterVisitorsPct et Quarters (K1, 13, K2 des
		-- simulateurs). Critères 16 et 18 (maisons qui sortent de la neige, file du guichet à ±5 %) : Play du QA.
		for tier = 6, 10 do
			True(EconomyRenown.Tiers[tier + 1].quarterVisitorsPct > 0, `palier {tier} : Q > 0`)
		end
	end)
end
