--!strict
-- CollectionV5.spec : contrats de la liste v5 des objets de collection (DEC-097 points 10 et 11 ; ECONOMIE_BOUTIQUE_V2 §16.6) : catégories Ride (« Glisse », ex-Skis) et Gadget (« Objets à utiliser »), album à 13 pages avec les bits des 12 premières INCHANGÉS, bases gratuites (données), base réservée PlayerSnowmobile refusée des coffres, lanceurs de Config/Snowball alignés sur la liste. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AlphaSave = require(ReplicatedStorage.Shared.Utilities.AlphaSave)
local Chest = require(ReplicatedStorage.Shared.Types.Chest)
local CollectionBases = require(ReplicatedStorage.Shared.Config.CollectionBases)
local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop)
local LiveChecks = require(ReplicatedStorage.Shared.Utilities.LiveChecks)
local LiveSave = require(ReplicatedStorage.Shared.Utilities.LiveSave)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)
local Snowball = require(ReplicatedStorage.Shared.Config.Snowball)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

-- Ordre des 12 pages du lot G1 (DEC-089), tel qu'il était sauvegardé avant la liste v5 : la position est le bit.
-- Seule la 10e change de NOM (« Skis » -> « Glisse ») : même position, donc même bit.
local G1_PAGES = {
	"r:Common",
	"r:Rare",
	"r:Epic",
	"r:Legendary",
	"r:Mythic",
	"r:Divine",
	"c:Decor",
	"c:Facade",
	"c:Outfit",
	"c:Skis",
	"c:Effect",
	"c:Sign",
}

local function thaw(value: any): any
	if typeof(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in value do
		copy[key] = thaw(inner)
	end
	return copy
end

local function has(list: { string }, fragment: string): boolean
	for _, value in list do
		if string.find(value, fragment, 1, true) ~= nil then
			return true
		end
	end
	return false
end

return function(test: TestKit.TestFn)
	test(
		"catégories v5 : Ride remplace Skis, Gadget ajoutée à la fin, ordre des pages de catégorie gardé",
		function()
			local expected = { "Decor", "Facade", "Outfit", "Ride", "Effect", "Sign", "Gadget" }
			Equal(#Chest.CategoryList, #expected)
			for index, category in expected do
				Equal(Chest.CategoryList[index], category, `catégorie {index}`)
				True(Chest.Categories[category] == true, category)
			end
			Nil(Chest.Categories.Skis, "« Skis » n'est plus une catégorie (nom jamais sauvegardé)")
		end
	)

	test("album : 13 pages, les bits des 12 premières inchangés (seul le nom de la 10e change)", function()
		Equal(Shop.AlbumPageCount, 13)
		Equal(#Shop.AlbumOrder, 13)
		for index, oldKey in G1_PAGES do
			local key = Shop.AlbumOrder[index]
			if oldKey == "c:Skis" then
				Equal(index, 10, "page « Skis » à la 10e place")
				Equal(key, "c:Ride", "même bit (9), nouveau nom")
			else
				Equal(key, oldKey, `page {index} (bit {index - 1}) inchangée`)
			end
		end
		Equal(Shop.AlbumOrder[13], "c:Gadget", "nouvelle page à la fin (bit 12)")
		-- La Config suit l'ordre figé, page par page (12 pages tant que l'économie n'a pas ajouté la 13e).
		True(#EconomyShop.Album >= 12 and #EconomyShop.Album <= Shop.AlbumPageCount, "12 ou 13 pages")
		for index, albumPage in EconomyShop.Album do
			Equal(Shop.AlbumPageKey(albumPage), Shop.AlbumOrder[index], `Config/EconomyShop.Album[{index}]`)
		end
		-- Chaque page de catégorie de l'ordre figé est une catégorie connue.
		for _, key in Shop.AlbumOrder do
			local category = string.match(key, "^c:(.+)$")
			if category then
				True(Chest.Categories[category] == true, `catégorie de page {key}`)
			end
		end
	end)

	test(
		"album : le champ shop.album garde 13 bits (et plus) sans correction ; anciens bits relus à l'identique",
		function()
			local all13 = 2 ^ 13 - 1
			True(LiveSave.AlbumBitsMax >= all13, "format : 30 pages au plus")
			local defaults = LiveSave.Defaults()
			defaults.shop = { day = 20_000, bought = 0, album = all13 }
			local decoded, fixes = LiveSave.Decode(LiveSave.Encode(defaults) :: any)
			Equal(#fixes, 0)
			Equal(decoded.shop.album, all13)
			-- Un profil qui a récupéré la page « Skis » (bit 9) la voit récupérée comme page « Glisse ».
			local skisCollected = bit32.lshift(1, 9)
			defaults.shop = { day = 20_000, bought = 0, album = skisCollected }
			local reread = LiveSave.Decode(LiveSave.Encode(defaults) :: any)
			Equal(reread.shop.album, skisCollected)
			Equal(Shop.AlbumOrder[9 + 1], "c:Ride")
		end
	)

	test("bases gratuites v5 : données des 6 bases, PlayerSnowmobile réservée", function()
		local sculpture = CollectionBases.ById.SnowSculpture
		assert(sculpture, "SnowSculpture")
		Equal(sculpture.kind, "Decor")
		Equal(sculpture.family, "Landmark")
		Equal(sculpture.footprint, Vector2.new(14, 14), "emprise du grand sapin")
		True(sculpture.available)
		local igloo = CollectionBases.ById.Igloo
		assert(igloo, "Igloo")
		Equal(igloo.kind, "Decor")
		Equal(igloo.footprint, Vector2.new(10, 10))
		for _, id in { "Snowball", "HandBell" } do
			local entry = CollectionBases.ById[id]
			assert(entry, id)
			Equal(entry.kind, "Action", id)
			True(entry.available, id)
		end
		for _, id in { "SkiSpray", "JumpLand" } do
			local entry = CollectionBases.ById[id]
			assert(entry, id)
			Equal(entry.kind, "Effect", id)
			True(entry.available, id)
		end
		local snowmobile = CollectionBases.ById.PlayerSnowmobile
		assert(snowmobile, "PlayerSnowmobile réservé")
		Equal(snowmobile.kind, "Vehicle")
		Equal(snowmobile.available, false, "réservé jusqu'à la mise à jour de la motoneige")
		for _, entry in CollectionBases.List do
			True(AlphaSave.IsCatalogId(entry.id), `identifiant valide : {entry.id}`)
		end
		Equal(#CollectionBases.List, 7)
	end)

	test("Divine au lancement : la Motoneige de l'aurore (base réservée) est refusée des coffres", function()
		local c = thaw(EconomyShop)
		c.Provisional = false
		c.Items = {}
		for _, spec in Rarities.List do
			table.insert(c.Items, { id = `Item_{spec.id}`, rarity = spec.id, category = "Decor", base = "Bench" })
		end
		table.insert(c.Items, { id = "LauncherGold", rarity = "Legendary", category = "Gadget", base = "Snowball" })
		table.insert(c.Items, { id = "SkisGoldLeaf", rarity = "Legendary", category = "Ride", base = "PlayerSkis" })
		Equal(#LiveChecks.Chests(c), 0, "catégories Gadget et Ride acceptées")
		table.insert(
			c.Items,
			{ id = "SnowmobileAurora", rarity = "Divine", category = "Ride", base = "PlayerSnowmobile" }
		)
		True(has(LiveChecks.Chests(c), "base réservée PlayerSnowmobile"), "motoneige refusée tant que réservée")
		local skis = thaw(c)
		skis.Items[#skis.Items] = { id = "SkisOld", rarity = "Divine", category = "Skis", base = "PlayerSkis" }
		True(has(LiveChecks.Chests(skis), "objet invalide"), "ancienne catégorie Skis refusée")
	end)

	test(
		"lanceurs de Config/Snowball = objets à utiliser de la liste v5 (un par rareté, d'Épique à Limited)",
		function()
			local expected = {
				LauncherPine = "Epic",
				LauncherGold = "Legendary",
				LauncherEmber = "Mythic",
				LauncherAurora = "Divine",
				LtdNoelLauncher = "Limited",
			}
			local count = 0
			for id, spec in Snowball.Gadgets do
				count += 1
				if id == Snowball.HandGadget then
					Equal(id, "Snowball")
					Nil(spec.rarity, "la boule à la main est gratuite")
				else
					Equal(spec.rarity, expected[id], id)
					True(AlphaSave.IsCatalogId(id), `identifiant du catalogue : {id}`)
				end
			end
			Equal(count, 6)
			True(CollectionBases.ById[Snowball.HandGadget] ~= nil, "la boule à la main est une base gratuite")
		end
	)
end
