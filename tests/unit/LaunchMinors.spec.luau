--!strict
-- LaunchMinors.spec : mineurs de l'audit QA « prêt au lancement » du 2026-12-10 (docs/reports/qa-pret-lancement-2026-12-10.md) : m5 commandes admin Party et Mission limitées à Studio et aux places de test (Utilities/AdminRules). Propriétaire : lead-luau-developer.
-- m6 (ShopFunnel) est dans Analytics.spec. Les services (AdminService, TelemetryService, Net) se vérifient en Play.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AdminRules = require(ReplicatedStorage.Shared.Utilities.AdminRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

return function(test: TestKit.TestFn)
	test("m5 : schéma de AdminCommand (un argument, commande connue)", function()
		for _, command in { "Speed", "Night", "Party", "Mission" } do
			True(AdminRules.IsValidCommand(command), command)
		end
		Equal(AdminRules.IsValidCommand("Money"), false, "commande inconnue")
		Equal(AdminRules.IsValidCommand(), false, "aucun argument")
		Equal(AdminRules.IsValidCommand("Speed", "x"), false, "argument en trop")
		Equal(AdminRules.IsValidCommand(1), false, "pas une chaîne")
		Equal(AdminRules.IsValidCommand(nil), false, "nil")
	end)

	test("m5 : Party et Mission refusées sur la production et sans store ; Speed et Night partout", function()
		for _, kind in { "Dev", "Memory" } do
			True(AdminRules.Allowed("Party", kind), `Party, {kind}`)
			True(AdminRules.Allowed("Mission", kind), `Mission, {kind}`)
			True(AdminRules.TestCommandsAllowed(kind), kind)
		end
		Equal(AdminRules.Allowed("Party", nil), false, "store nil")
		True(AdminRules.Allowed("Night", nil), "Night, store nil")
		for _, kind in { "Production", "None", "", 3 } :: { any } do
			Equal(AdminRules.Allowed("Party", kind), false, `Party, {tostring(kind)}`)
			Equal(AdminRules.Allowed("Mission", kind), false, `Mission, {tostring(kind)}`)
			True(AdminRules.Allowed("Speed", kind), `Speed, {tostring(kind)}`)
			True(AdminRules.Allowed("Night", kind), `Night, {tostring(kind)}`)
			Equal(AdminRules.TestCommandsAllowed(kind), false, tostring(kind))
		end
		Equal(AdminRules.Allowed("Money", "Dev"), false, "commande inconnue")
		True(AdminRules.IsTestOnly("Party"))
		Equal(AdminRules.IsTestOnly("Speed"), false)
	end)
end
