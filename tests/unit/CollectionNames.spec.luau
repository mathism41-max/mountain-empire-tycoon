--!strict
-- CollectionNames.spec : noms affichés de la collection v6 (Strings.Collection.Items, Strings.ItemName) contre l'ordre figé de Config/Catalog (106 objets de coffre + 4 Limited + 3 secrets) ; pages d'album Title et Trinket ; DEC-097 points 25 et 26. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Catalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Catalog"))

local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local function clientModule(name: string): any
	local mapped = ServerStorage:FindFirstChild("ClientUI")
	local folder: Instance? = mapped
	if folder == nil then
		local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		folder = if client then client:FindFirstChild("UI") else nil
	end
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		warn(
			`[CollectionNames.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`
		)
		return nil
	end
	return (require :: any)(found)
end

return function(test: TestKit.TestFn)
	test("chaque objet du catalogue v7 a un nom affiché (40 caractères au plus), aucun nom en trop", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		local items = Strings.Collection.Items
		local known: { [string]: boolean } = {}
		for _, id in Catalog.Order do
			known[id] = true
			local name = items[id]
			True(typeof(name) == "string" and name ~= "" and name ~= id, `{id} nommé`)
			if typeof(name) == "string" then
				True((utf8.len(name) :: number) <= 40, `{id} : 40 caractères au plus`)
			end
		end
		for id in items do
			True(known[id] == true, `{id} : nom sans objet dans Config/Catalog`)
		end
		Equal(#Catalog.Order, 124, "catalogue v7 (COFFRES_V7 §1) : 123 objets + motoneige « Pionnier » (DEC-120)")
	end)

	test("noms changés aux points 25 et 26, pages Titres et Petits plaisirs", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		Equal(Strings.ItemName("CrownRockCrystal"), "Couronne des cimes")
		Equal(Strings.ItemName("PalStoat"), "Hermine")
		Equal(Strings.ItemName("PalAuroraSpirit"), "Esprit de l'aurore")
		Equal(Strings.Collection.IceHall, "Salle de glace")
		Equal(Strings.ItemName("Inconnu"), "Inconnu", "repli : l'identifiant")
		Equal(Strings.AlbumPageName("c:Title"), "Titres")
		Equal(Strings.AlbumPageName("c:Trinket"), "Petits plaisirs")
	end)
end
