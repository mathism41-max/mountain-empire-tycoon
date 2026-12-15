--!strict
-- OfflineMult.spec : DEC-185 (liste de nuit du 2026-12-15, Mathis) : hors ligne de l'économie multiplicative : 10 % des
-- €/s, 2 h puis +30 min par palier dès le palier 4, 4 h au plus, taux plein (pas d'heures de nuit), aucun bonus par poste.
-- Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local OfflineRules = require(ReplicatedStorage.Shared.Utilities.OfflineRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

return function(test: TestKit.TestFn)
	test("DEC-185 : absence comptée 2 h, puis +30 min par palier dès le 4, 4 h au plus", function()
		Equal(OfflineRules.MultMaxSeconds(0), 7200, "avant le carnet")
		Equal(OfflineRules.MultMaxSeconds(1), 7200, "palier 1")
		Equal(OfflineRules.MultMaxSeconds(3), 7200, "palier 3")
		Equal(OfflineRules.MultMaxSeconds(4), 9000, "palier 4")
		Equal(OfflineRules.MultMaxSeconds(7), 14400, "palier 7")
		Equal(OfflineRules.MultMaxSeconds(99), 14400, "jamais plus de 4 h")
		Equal(OfflineRules.MultMaxSeconds(0 / 0), 7200, "NaN : 2 h")
	end)

	test("DEC-185 : 10 % fixe, quel que soit le nombre de postes, taux plein sur 4 h", function()
		local cfg = OfflineRules.MultConfig()
		Equal(OfflineRules.RatePct(0, cfg), 10, "aucun poste")
		Equal(OfflineRules.RatePct(6, cfg), 10, "6 postes : toujours 10 %")
		-- 1 000 centimes / min de référence, 4 h : 10 % x 240 min x 1 000 = 24 000 (aucune réduction de nuit).
		Equal(OfflineRules.NightPayout(1000, 10, 4 * 3600, nil, cfg), 24000, "4 h au taux plein")
		local away = { departedAt = 1000, teleport = false, wasOpen = true, roles = 3, refCents = 1000 }
		local result = OfflineRules.Settle(away :: any, 1000 + 3 * 3600, 7200, cfg, nil, nil, true)
		Equal(result.seconds, 7200, "3 h d'absence, 2 h comptées")
		Equal(result.cents, 12000, "10 % x 120 min x 1 000")
		True(result.ratePct == 10, "taux affiché 10 %")
	end)
end
