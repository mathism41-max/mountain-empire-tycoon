--!strict
-- NextAction.spec : « une amélioration à faire » de la carte « Bon retour » (DEC-111 point 18 corrigé ; Utilities/NextActionRules) : priorités (réparation, abordable, à épargner, mission), départage, seuil d'absence, codage défensif de l'attribut. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local NextActionRules = require(Shared.Utilities.NextActionRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

type Candidate = NextActionRules.Candidate

local function c(kind: string, id: string, cost: number): Candidate
	return { kind = kind :: any, id = id, cost = cost }
end

return function(test: TestKit.TestFn)
	test("NextAction : la réparation en attente passe avant tout", function()
		local pick =
			NextActionRules.Pick({ c("Pad", "Welcome1", 0), c("Repair", "", 0), c("Hire", "Tickets", 100) }, 1e6)
		assert(pick, "choix")
		Equal(pick.kind, "Repair")
	end)

	test("NextAction : abordable d'abord (plaque > embauche > pastille), la moins chère à genre égal", function()
		local list = {
			c("Step", "TBar.Motor", 500),
			c("Hire", "Tickets", 4000),
			c("Pad", "OpenTBar", 3000),
			c("Pad", "RentalCabin", 2000),
		}
		local pick = NextActionRules.Pick(list, 5000)
		assert(pick, "choix")
		Equal(pick.id, "RentalCabin", "plaque abordable la moins chère")
		pick = NextActionRules.Pick({ c("Step", "TBar.Motor", 500), c("Hire", "Tickets", 4000) }, 5000)
		assert(pick, "choix")
		Equal(pick.kind, "Hire", "embauche avant pastille")
		pick = NextActionRules.Pick({ c("Step", "TBar.Motor", 500), c("Step", "Cafe.Terrace", 400) }, 5000)
		assert(pick, "choix")
		Equal(pick.id, "Cafe.Terrace")
	end)

	test("NextAction : rien d'abordable -> de quoi épargner (même ordre), puis la mission", function()
		local pick = NextActionRules.Pick({ c("Hire", "Tickets", 9000), c("Pad", "OpenTBar", 8000) }, 100)
		assert(pick, "choix")
		Equal(pick.id, "OpenTBar", "plaque à épargner")
		local pad = NextActionRules.Pick({ c("Mission", "Ch01M2", 0), c("Step", "TBar.Motor", 99999) }, 0)
		assert(pad, "choix")
		Equal(pad.kind, "Step", "une action à épargner passe avant la mission")
		local mission = NextActionRules.Pick({ c("Mission", "Ch02M1", 0), c("Mission", "Ch01M3", 0) }, 0)
		assert(mission, "choix")
		Equal(mission.id, "Ch01M3", "la plus ancienne mission ouverte")
		Nil(NextActionRules.Pick({}, 1000), "rien à conseiller")
	end)

	test("NextAction : un prix ou un argent invalides ne font rien choisir d'absurde", function()
		local pick = NextActionRules.Pick({ c("Pad", "Bad id!", 10), c("Pad", "Ok", -5), c("Pad", "Nan", 0 / 0) }, 1e6)
		Nil(pick, "candidates invalides ignorées")
		local zero = NextActionRules.Pick({ c("Pad", "Welcome1", 0) }, 0 / 0)
		assert(zero, "plaque offerte toujours abordable")
		Equal(zero.id, "Welcome1")
	end)

	test("NextAction : seuil d'absence (5 min) ; un saut de serveur n'est pas un retour", function()
		Equal(NextActionRules.MinAbsenceSeconds, 300)
		True(NextActionRules.IsReturn(300))
		True(not NextActionRules.IsReturn(299))
		True(not NextActionRules.IsReturn(0 / 0))
		True(not NextActionRules.IsReturn(nil))
	end)

	test("NextAction : attribut « genre|identifiant|prix » relu de façon défensive", function()
		Equal(ClientContract.PlayerAttributes.NextAction, "NextAction")
		local text = NextActionRules.Encode(c("Step", "TBar.Motor", 1250))
		Equal(text, "Step|TBar.Motor|1250")
		local back = NextActionRules.Decode(text)
		assert(back, "relu")
		Equal(back.kind, "Step")
		Equal(back.id, "TBar.Motor")
		Equal(back.cost, 1250)
		local repair = NextActionRules.Decode(NextActionRules.Encode(c("Repair", "", 0)))
		assert(repair, "réparation relue")
		Equal(repair.kind, "Repair")
		Nil(NextActionRules.Decode("Buy|x|1"), "genre inconnu")
		Nil(NextActionRules.Decode("Pad|x|-1"), "prix négatif")
		Nil(NextActionRules.Decode("Pad|a|b|1"), "séparateur en trop")
		Nil(NextActionRules.Decode("Repair|x|0"), "réparation sans identifiant")
		Nil(NextActionRules.Decode(42))
		Nil(NextActionRules.Decode(string.rep("a", 200)))
	end)
end
