--!strict
-- NextStep.spec : « Pour aller plus loin » d'un menu bloqué (DEC-181, décision 3 du créateur, 2026-12-15) : UNE étape,
-- choisie par UI/NextStepRules (Rapidité de Léa au guichet, sinon l'ouvreur du palier suivant). Propriétaire : ui-ux
-- (relecture lead-luau-developer). À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().
-- Modules client cherchés dans ServerStorage.ClientUI (test.project.json) puis dans StarterPlayerScripts.Client.UI.

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local function rules(): any
	local folder = ServerStorage:FindFirstChild("ClientUI")
	if folder == nil then
		local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		folder = if client then client:FindFirstChild("UI") else nil
	end
	local found = if folder then folder:FindFirstChild("NextStepRules") else nil
	if found == nil or not found:IsA("ModuleScript") then
		warn("[NextStep.spec] UI/NextStepRules introuvable : tests ignorés")
		return nil
	end
	return (require :: any)(found)
end

local function ctx(over: { [string]: any }): any
	local base: { [string]: any } = {
		tier = 1,
		kind = "TBar",
		hasChair = false,
		leaHired = true,
		leaSpeed = 0,
		sellable = function(_key: string): boolean
			return false
		end,
	}
	for key, value in over do
		base[key] = value
	end
	return base
end

return function(test: TestKit.TestFn)
	test("palier 0 ou éteint : rien", function()
		local R = rules()
		if R == nil then
			return
		end
		Equal(R.For(ctx({ tier = 0 })), nil)
		local off = ctx({})
		off.tier = nil
		Equal(R.For(off), nil)
	end)
	test("guichet : la Rapidité de Léa suivante si elle se vend", function()
		local R = rules()
		if R == nil then
			return
		end
		local asked = ""
		local step = R.For(ctx({
			kind = "Counter",
			leaSpeed = 2,
			sellable = function(key: string): boolean
				asked = key
				return true
			end,
		}))
		Equal(asked, "CREW:Tickets/Speed#3")
		Equal(step.action, "Crew")
	end)
	test("palier 1 sans télésiège : ouvrir la construction", function()
		local R = rules()
		if R == nil then
			return
		end
		local step = R.For(ctx({}))
		Equal(step.action, "Build")
		-- Léa pas embauchée : le guichet suit la même règle que les autres.
		Equal(R.For(ctx({ kind = "Counter", leaHired = false })).action, "Build")
	end)
	test("palier 1 avec télésiège : section 2 ; palier 2 : section 3", function()
		local R = rules()
		if R == nil then
			return
		end
		local step = R.For(ctx({ hasChair = true }))
		Equal(step.action, "Chair")
		Equal(step.n, 2)
		Equal(R.For(ctx({ tier = 2, hasChair = true })).n, 3)
	end)
	test("palier 3 : rez-de-chaussée du grand chalet", function()
		local R = rules()
		if R == nil then
			return
		end
		local step = R.For(ctx({ tier = 3, hasChair = true }))
		Equal(step.action, "Pad")
		Equal(step.block, "Ground")
	end)
	test("dernier palier : rien", function()
		local R = rules()
		if R == nil then
			return
		end
		True(R.For(ctx({ tier = 7, hasChair = true })) == nil, "pas d'étape après le dernier palier")
	end)
end
