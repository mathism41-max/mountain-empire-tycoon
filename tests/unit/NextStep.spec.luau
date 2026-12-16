--!strict
-- NextStep.spec : « Pour aller plus loin » d'un menu bloqué (DEC-181, décision 3 du créateur, 2026-12-15) : UNE étape,
-- choisie par UI/NextStepRules (Rapidité de Léa au guichet, sinon l'ouvreur du palier suivant). Propriétaire : ui-ux
-- (relecture lead-luau-developer). À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().
-- Modules client cherchés dans ServerStorage.ClientUI (test.project.json) puis dans StarterPlayerScripts.Client.UI.

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyMult = require(ReplicatedStorage.Shared.Config.EconomyMult)
local MultPrices = require(ReplicatedStorage.Shared.Utilities.MultPrices)
local TestKit = require(script.Parent.TestKit)
local UpgradeRules = require(ReplicatedStorage.Shared.Utilities.UpgradeRules)

local Equal, True = TestKit.Equal, TestKit.True

local function uiModule(name: string): any
	local folder = ServerStorage:FindFirstChild("ClientUI")
	if folder == nil then
		local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		folder = if client then client:FindFirstChild("UI") else nil
	end
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		warn(`[NextStep.spec] UI/{name} introuvable : tests ignorés`)
		return nil
	end
	return (require :: any)(found)
end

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
	test("palier 3 : plus de prochaine étape imposée (DEC-183 : le grand chalet ne bloque plus)", function()
		local R = rules()
		if R == nil then
			return
		end
		-- Play du 16/12 : plus de bâtiment imposé, mais une étape claire : améliorer le reste (part des achats).
		local step = R.For(ctx({ tier = 3, hasChair = true }))
		True(step ~= nil and step.action == "Share", "palier 3 : « améliore le reste de ta station »")
	end)
	test("dernier palier : rien", function()
		local R = rules()
		if R == nil then
			return
		end
		True(R.For(ctx({ tier = 7, hasChair = true })) == nil, "pas d'étape après le dernier palier")
	end)
	-- Test du 15/12 (Mathis bloqué) : chaque pastille de l'échelle (UP:<objet>/<ligne>#n), au palier où elle se vend, ligne
	-- achetée jusqu'à n - 1 et autres lignes de l'objet À ZÉRO (le pire cas : leurs pastilles moins chères d'un palier
	-- fermé), doit être VISIBLE dans la fiche Améliorer (UI/UpgradeRevealRules), pas « ? ». Sinon : cul-de-sac.
	test("aucun cul-de-sac : chaque pastille de l'échelle est visible au palier où elle se vend", function()
		local Reveal = uiModule("UpgradeRevealRules")
		if Reveal == nil then
			return
		end
		MultPrices.WithEnabled(true, function()
			local checked = 0
			for _, tier in (EconomyMult :: any).Tiers do
				local keys = table.clone(tier.Keys or {})
				if typeof(tier.Opener) == "string" then
					table.insert(keys, tier.Opener)
				end
				for _, key in keys do
					local kind, lineId, n = string.match(key, "^UP:([%w_]+)/([%w_]+)#(%d+)$")
					local spec = if kind then UpgradeRules.Target(kind) else nil
					if spec == nil or lineId == nil or n == nil then
						continue
					end
					local step = tonumber(n) :: number
					local sale = MultPrices.SaleTier(key) :: number
					local counts = { [lineId] = step - 1 }
					local inputs = Reveal.TierInputs(kind, spec.lines, counts, sale)
					local plan = Reveal.Plan(inputs, counts, nil)
					local seen = false
					for _, slot in plan.visible do
						if slot.line == lineId and slot.step == step then
							seen = true
						end
					end
					-- Visible, ou d'autres pastilles VENDABLES devant elle (achetables maintenant : pas un cul-de-sac).
					True(seen or #plan.visible >= Reveal.VisibleCount, `{key} : cachée au palier {sale} (cul-de-sac)`)
					for _, slot in plan.visible do
						local slotKey = MultPrices.StepKey(kind, slot.line, slot.step)
						True(
							MultPrices.Sellable(slotKey, sale),
							`{key} : {slotKey} visible mais pas vendable au palier {sale}`
						)
					end
					checked += 1
				end
			end
			True(checked > 10, `pastilles contrôlées : {checked}`)
		end)
	end)
end
