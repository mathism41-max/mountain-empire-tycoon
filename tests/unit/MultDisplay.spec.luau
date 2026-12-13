--!strict
-- MultDisplay.spec : règles d'affichage des achats multiplicatifs (UI/MultDisplayRules, DEC-172 lot 5, point 4 du Studio Director) : Scaled (facteur absent ou abîmé = valeur reçue telle quelle), PercentText (arrondi vers le bas, virgule), KeyForPad (plaque -> clé d'achat de Config/EconomyMult). Propriétaire : lead-luau-developer.
-- Le module est un ModuleScript client (src/client/UI) : lu depuis ServerStorage.ClientUI (test.project.json) ou
-- StarterPlayerScripts.Client.UI. Introuvable = ÉCHEC (jamais ignoré en silence).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Shared = ReplicatedStorage.Shared
local AfterChalet = require(Shared.Config.AfterChalet)
local AfterChaletRules = require(Shared.Utilities.AfterChaletRules)
local EconomyMult = require(Shared.Config.EconomyMult)
local EconomySummit = require(Shared.Config.EconomySummit)
local SummitRules = require(Shared.Utilities.SummitRules)
local TestKit = require(script.Parent.TestKit)
local V1Rules = require(Shared.Utilities.V1Rules)
local VillageLevelRules = require(Shared.Utilities.VillageLevelRules)
local VillageRules = require(Shared.Utilities.VillageRules)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local function uiModule(name: string): any
	local folder = ServerStorage:FindFirstChild("ClientUI")
	if folder == nil then
		local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		folder = if client then client:FindFirstChild("UI") else nil
	end
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		return nil
	end
	return (require :: any)(found)
end

-- Clés de la Config (ouvreurs compris).
local function allKeys(): { string }
	local keys: { string } = {}
	for _, tier in (EconomyMult :: any).Tiers do
		table.insert(keys, tier.Opener)
		for _, key in tier.Keys do
			table.insert(keys, key)
		end
	end
	return keys
end

-- Identifiant de la plaque (site 1) qui vend la clé `key`, nil si la clé n'est pas vendue par une plaque.
local function padFor(key: string): string?
	local prefix, rest = string.match(key, "^(%u+%d?):(.+)$")
	if prefix == "V1" then
		return V1Rules.PadId(rest :: any, 1)
	elseif prefix == "GC" then
		for index, block in EconomySummit.Blocks do
			if block.id == rest then
				return SummitRules.PadId(index, 1)
			end
		end
	elseif prefix == "VIL" then
		local index = 1
		while VillageRules.Plate(index) ~= nil do
			if (VillageRules.Plate(index) :: any).id == rest then
				return VillageRules.PadId(index, 1)
			end
			index += 1
		end
	elseif prefix == "LOT" then
		return VillageRules.LotPadId(tonumber(rest) :: number)
	elseif prefix == "VLV" then
		local index = 1
		while VillageLevelRules.Spec(index) ~= nil do
			if (VillageLevelRules.Spec(index) :: any).id == rest then
				return VillageLevelRules.PadId(index)
			end
			index += 1
		end
	elseif prefix == "AC" then
		local name, piece = string.match(rest :: string, "^(%w+)#(%d+)$")
		local chalet = if name then table.find(AfterChalet.Order, name) else nil
		if chalet and piece then
			return AfterChaletRules.PadId(chalet, tonumber(piece) :: number)
		end
	end
	return nil
end

return function(test: TestKit.TestFn)
	local Rules = uiModule("MultDisplayRules")

	test("module UI/MultDisplayRules présent dans le place de test", function()
		True(Rules ~= nil, "UI/MultDisplayRules introuvable (mapper src/client/UI dans test.project.json)")
	end)
	if Rules == nil then
		return
	end

	test(
		"Scaled : facteur absent, 1 ou abîmé = la valeur reçue telle quelle ; sinon × facteur, entier, borné",
		function()
			for _, value in { 0, 1, 1_234, 99_999_999, -5 } do
				Equal(Rules.Scaled(value, nil), value, `{value} : facteur absent`)
				Equal(Rules.Scaled(value, 1), value, `{value} : facteur 1`)
				Equal(Rules.Scaled(value, 0 / 0), value, `{value} : facteur NaN`)
				Equal(Rules.Scaled(value, "2"), value, `{value} : facteur texte`)
				Equal(Rules.Scaled(value, 0.5), value, `{value} : facteur < 1`)
			end
			Nil(Rules.Scaled(nil, nil), "valeur absente : absente")
			local nan = Rules.Scaled(0 / 0, 2)
			True(nan ~= nan, "valeur NaN rendue telle quelle (comparée par x ~= x)")
			Equal(Rules.Scaled(1_000, 2.5), 2_500)
			Equal(Rules.Scaled(1_001, 1.5), 1_501, "arrondi vers le bas")
			True(Rules.Scaled(1e15, 1e12) <= 2 ^ 53 - 1, "borné à 2^53 - 1")
		end
	)

	test("PercentText : arrondi vers le bas, virgule sous 10 %, entier au-delà, jamais « 0 »", function()
		Equal(Rules.PercentText(0.06221), "6,2")
		Equal(Rules.PercentText(1.0306), "103")
		Equal(Rules.PercentText(0.05), "5")
		Equal(Rules.PercentText(0.1), "10")
		Equal(Rules.PercentText(0.0001), "0,1", "vrai bonus minuscule : jamais « 0 »")
		Equal(Rules.PercentText(0.099999), "9,9")
		for _, bad in { 0, -0.2, 0 / 0, math.huge, "0.1" } :: { any } do
			Equal(Rules.PercentText(bad), "", tostring(bad))
		end
	end)

	test("KeyForPad : chaque plaque qui vend une clé de l'échelle rend cette clé ; autre plaque : nil", function()
		local checked: { [string]: number } = {}
		for _, key in allKeys() do
			local pad = padFor(key)
			if pad ~= nil then
				Equal(Rules.KeyForPad(pad), key, `{pad} -> {key}`)
				local prefix = string.match(key, "^(%u+%d?):") :: string
				checked[prefix] = (checked[prefix] or 0) + 1
			end
		end
		for _, prefix in { "V1", "GC", "VIL", "LOT", "AC" } do
			True((checked[prefix] or 0) > 0, `clés {prefix} vérifiées`)
		end
		for _, other in { "Pad_Unknown", "", "V1_Nope_A", "UP:Rental/Gear#1" } do
			Nil(Rules.KeyForPad(other), other)
		end
		Nil(Rules.KeyForPad(42), "nombre")
		Nil(Rules.KeyForPad(true), "booléen")
		Nil(Rules.KeyForPad(nil), "absent")
	end)
end
