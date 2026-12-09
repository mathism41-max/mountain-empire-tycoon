--!strict
-- CollectionV6.spec : catalogue v6 de la collection (DEC-097 points 20 à 26 ; ECONOMIE_BOUTIQUE_V2 §17) : 106 objets de coffre (30/24/18/16/12/6), 4 Limited, 3 objets secrets, 11 catégories, album à 17 pages, emplacements (annexe A), capacités (palier = rang, exceptions du point 15, échelle de la glisse), ordre figé de la sauvegarde ; profils de lancer génériques. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AlphaSave = require(ReplicatedStorage.Shared.Utilities.AlphaSave)
local ItemCapabilities = require(ReplicatedStorage.Shared.Config.ItemCapabilities)
local Catalog = require(ReplicatedStorage.Shared.Config.Catalog)
local Chest = require(ReplicatedStorage.Shared.Types.Chest)
local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local LiveChecks = require(ReplicatedStorage.Shared.Utilities.LiveChecks)
local LiveSave = require(ReplicatedStorage.Shared.Utilities.LiveSave)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)
local Snowball = require(ReplicatedStorage.Shared.Config.Snowball)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local RANK: { [string]: number } = {}
for index, spec in Rarities.List do
	RANK[spec.id] = index
end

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

local function find(id: string): any
	for _, entry in EconomyShop.Items do
		if entry.id == id then
			return entry
		end
	end
	return nil
end

return function(test: TestKit.TestFn)
	test("catalogue v6 : 30/24/18/16/12/6 objets de coffre et 4 Limited, chacun dans une seule rareté", function()
		local want = { Common = 30, Rare = 24, Epic = 18, Legendary = 16, Mythic = 12, Divine = 6, Limited = 4 }
		local counts: { [string]: number } = {}
		local seen: { [string]: boolean } = {}
		for _, entry in EconomyShop.Items do
			Nil(seen[entry.id], `{entry.id} une seule fois`)
			seen[entry.id] = true
			counts[entry.rarity] = (counts[entry.rarity] or 0) + 1
		end
		for rarity, count in want do
			Equal(counts[rarity] or 0, count, rarity)
			Equal(EconomyShop.ItemsPerRarity[rarity], count, `ItemsPerRarity.{rarity}`)
		end
		Equal(#EconomyShop.Items, 110, "106 objets de coffre + 4 Limited")
		Equal(#Catalog.Secrets, 3, "3 objets secrets")
		for _, entry in Catalog.Secrets do
			Nil(seen[entry.id], `{entry.id} : secret hors des objets de coffre`)
		end
	end)

	test(
		"catalogue v6 : noms des points 25 et 26 (Hermine, Couronne des cimes) ; lagopède moucheté retiré",
		function()
			True(find("PalStoat") ~= nil, "Hermine (PalStoat)")
			Nil(find("PalPtarmiganGry"), "lagopède moucheté retiré (point 26)")
			Nil(Catalog.Index.PalPtarmiganGry, "jamais dans l'ordre figé")
			True(find("CrownRockCrystal") ~= nil, "Couronne des cimes (identifiant inchangé)")
			True(find("PalAuroraSpirit") ~= nil, "esprit de l'aurore (loup)")
			True(
				Catalog.SecretIds.SecretIceKey and Catalog.SecretIds.SecretLantern and Catalog.SecretIds.SecretSnowGlobe
			)
		end
	)

	test("11 catégories, nombres par catégorie du §17.2", function()
		Equal(#Chest.CategoryList, 11)
		local want = {
			Companion = 9,
			Ride = 8,
			Gadget = 13,
			Monument = 9,
			Decor = 16,
			Facade = 4,
			Outfit = 18,
			Effect = 8,
			Emote = 9,
			Title = 4,
			Trinket = 8,
		}
		local counts: { [string]: number } = {}
		for _, entry in EconomyShop.Items do
			if entry.rarity ~= "Limited" then
				counts[entry.category] = (counts[entry.category] or 0) + 1
			end
		end
		for category, count in want do
			True(Chest.Categories[category] == true, category)
			Equal(counts[category] or 0, count, `catégorie {category}`)
		end
		Nil(Chest.Categories.Sign, "« Enseignes » n'est plus une catégorie (façades)")
		Nil(Chest.Categories.Skis, "« Skis » n'est plus une catégorie")
	end)

	test("album : 17 pages ; les bits 0 à 10 et 12 inchangés ; la Config suit l'ordre figé", function()
		Equal(Shop.AlbumPageCount, 17)
		local kept = {
			"r:Common",
			"r:Rare",
			"r:Epic",
			"r:Legendary",
			"r:Mythic",
			"r:Divine",
			"c:Decor",
			"c:Facade",
			"c:Outfit",
			"c:Ride",
			"c:Effect",
		}
		for index, key in kept do
			Equal(Shop.AlbumOrder[index], key, `page {index} (bit {index - 1})`)
		end
		Equal(Shop.AlbumOrder[13], "c:Gadget", "Objets à utiliser : bit 12 inchangé")
		Equal(#EconomyShop.Album, Shop.AlbumPageCount)
		for index, albumPage in EconomyShop.Album do
			Equal(Shop.AlbumPageKey(albumPage), Shop.AlbumOrder[index], `Config/EconomyShop.Album[{index}]`)
			Nil((albumPage :: any).cents, "aucun argent dans l'album")
		end
		for index, category in Chest.CategoryList do
			Equal(Shop.AlbumOrder[6 + index], `c:{category}`, "pages de catégorie dans l'ordre de CategoryList")
		end
		True(LiveSave.AlbumBitsMax >= 2 ^ 17 - 1, "format : 30 pages au plus")
	end)

	test("emplacements (annexe A) : décor, façade et monument sur un type admis à leur rareté", function()
		for _, entry in EconomyShop.Items do
			if Chest.PlacedCategories[entry.category] then
				local ranks = Chest.SlotRanks[entry.slot :: string]
				assert(ranks, `{entry.id} : type {tostring(entry.slot)}`)
				local rank = RANK[entry.rarity]
				True(rank >= ranks[1] and rank <= ranks[2], `{entry.id} : {entry.slot} admis en {entry.rarity}`)
			else
				Nil(entry.slot, `{entry.id} : aucun emplacement`)
			end
			if entry.category == "Monument" then
				True(RANK[entry.rarity] >= RANK.Legendary, `{entry.id} : monument Légendaire ou mieux`)
			end
		end
		for _, id in { "Bench", "Lamp", "Flag", "Arch" } do
			Equal(Chest.SlotRanks[id][2], 1, `{id} : Commun seulement (mobilier de rue)`)
		end
	end)

	test("capacités (point 20) : palier = rang d'Épique à Divine ; Commun et Rare sans, sauf point 15", function()
		local tier0: { [string]: boolean } = {}
		for _, entry in EconomyShop.Items do
			local rank = RANK[entry.rarity]
			local capability = entry.capability
			if entry.rarity == "Limited" then
				assert(capability, `{entry.id} : Limited avec capacité`)
				True(capability.tier >= 2, `{entry.id} : niveau Légendaire au moins`)
			elseif rank >= RANK.Epic then
				assert(capability, `{entry.id} : capacité obligatoire`)
				Equal(capability.tier, rank - 2, `{entry.id} : palier`)
			elseif capability ~= nil then
				Equal(capability.tier, 0, `{entry.id} : exception du point 15 au palier 0`)
				tier0[entry.id] = true
			end
			if capability then
				True(Chest.Capabilities[capability.kind] == true, `{entry.id} : genre {capability.kind}`)
			end
		end
		local exceptions = { "PalPtarmigan", "PalStoat", "PalMarmot", "PalMarmotBeanie", "RideSledWood", "RideSledRed" }
		local count = 0
		for _ in tier0 do
			count += 1
		end
		Equal(count, #exceptions, "exactement les exceptions du point 15")
		for _, id in exceptions do
			True(tier0[id] == true, id)
		end
		for _, entry in Catalog.Secrets do
			assert(entry.capability, entry.id)
			True(entry.capability.tier >= 2, `{entry.id} : secret au niveau Divine au moins`)
		end
	end)

	test(
		"échelle de la glisse (point 15) : +5/+10/+15/+20/+25 %, Passager et Grimpe, sous le plafond de +50 %",
		function()
			local want = { Rare = 5, Epic = 10, Legendary = 15, Mythic = 20, Divine = 25 }
			for _, entry in EconomyShop.Items do
				if entry.category == "Ride" then
					local capability = entry.capability
					assert(capability, entry.id)
					Equal(capability.kind, "RideSpeed", entry.id)
					Equal(capability.speedPct, want[entry.rarity], `{entry.id} : vitesse hors course`)
					Equal(ItemCapabilities.RideSpeedPct[entry.rarity], want[entry.rarity], "Config/ItemCapabilities")
				end
			end
			local sled = find("RideDogSled")
			Equal(sled.capability.perks[1], "Passenger")
			local snowmobile = find("SnowmobileAurora")
			Equal(table.concat(snowmobile.capability.perks, ","), "Passenger,Climb")
			Equal(ItemCapabilities.RideCapPct, 50, "plafond hors course §17.8")
		end
	)

	test("objets à utiliser : un usage chacun (Instant ou En main), les 5 lance-boules en main", function()
		local gadgets = 0
		for _, entry in EconomyShop.Items do
			if entry.category == "Gadget" then
				if entry.rarity ~= "Limited" then
					gadgets += 1
				end
				True(Chest.UseKinds[entry.use :: string] == true, `{entry.id} : usage`)
				Nil(entry.equip, `{entry.id} : pas d'équipement`)
				if string.sub(entry.id, 1, 8) == "Launcher" then
					Equal(entry.use, "Hold", `{entry.id} : en main`)
				end
			else
				Nil(entry.use, `{entry.id} : pas d'usage`)
			end
		end
		Equal(gadgets, 13, "13 objets à utiliser (point 17)")
	end)

	test("ordre figé : complet, unique, identifiants courts, dans le format (256 places)", function()
		True(#Catalog.Order <= Limits.SchemaMaxCatalog, "256 places au plus")
		Equal(Limits.SchemaMaxCatalog, 256)
		local seen: { [string]: boolean } = {}
		for position, id in Catalog.Order do
			True(AlphaSave.IsCatalogId(id), `{id} : identifiant de 16 caractères au plus`)
			Nil(seen[id], `{id} une seule fois`)
			seen[id] = true
			Equal(Catalog.Index[id], position)
		end
		for _, entry in EconomyShop.Items do
			True(seen[entry.id] == true, `{entry.id} dans l'ordre figé`)
		end
		for _, entry in Catalog.Secrets do
			True(seen[entry.id] == true, `{entry.id} dans l'ordre figé`)
		end
		-- Places gelées (sauvegarde) : quelques repères qui ne doivent JAMAIS bouger.
		Equal(Catalog.Order[1], "PalPtarmigan")
		Equal(Catalog.Order[2], "PalStoat")
		Equal(Catalog.Order[106], "LauncherAurora")
		Equal(Catalog.Order[113], "SecretIceKey")
	end)

	test("LiveChecks.Catalog : la Config réelle passe ; chaque règle refuse une fiche fautive", function()
		Equal(#LiveChecks.Catalog(), 0, table.concat(LiveChecks.Catalog(), " ; "))
		local function broken(mutate: (any) -> ()): { string }
			local c = thaw(EconomyShop)
			mutate(c)
			return LiveChecks.Catalog(c)
		end
		local function at(c: any, id: string): any
			for _, entry in c.Items do
				if entry.id == id then
					return entry
				end
			end
			error(id)
		end
		True(
			has(
				broken(function(c)
					at(c, "HatFur").capability = nil
				end),
				"capacité obligatoire"
			),
			"Épique sans capacité"
		)
		True(
			has(
				broken(function(c)
					at(c, "BeaniePompom").capability = { kind = "ClearView", tier = 0 }
				end),
				"exceptions du point 15"
			),
			"Rare avec capacité hors exceptions"
		)
		True(
			has(
				broken(function(c)
					at(c, "PalFoxGold").capability.tier = 3
				end),
				"palier"
			),
			"palier faux"
		)
		True(
			has(
				broken(function(c)
					at(c, "SkisGoldLeaf").capability.speedPct = 30
				end),
				"échelle"
			),
			"vitesse de glisse hors échelle"
		)
		True(
			has(
				broken(function(c)
					at(c, "BenchCastIron").rarity = "Rare"
				end),
				"interdit"
			),
			"banc en Rare (mobilier de rue Commun seulement)"
		)
		True(
			has(
				broken(function(c)
					at(c, "StatueChamois").slot = "Fir"
				end),
				"Monument"
			),
			"monument hors emplacement Monument"
		)
		True(
			has(
				broken(function(c)
					at(c, "PalAuroraSpirit").capability.cooldown = 10
				end),
				"recharge"
			),
			"téléportation sans recharge"
		)
		True(
			has(
				broken(function(c)
					table.insert(
						c.Items,
						{ id = "NotInOrder", rarity = "Common", category = "Trinket", equip = "Badge" }
					)
				end),
				"ordre figé"
			),
			"objet absent de l'ordre figé (et 31 Communs)"
		)
		True(
			has(
				broken(function(c)
					at(c, "GadgetThermos").use = nil
				end),
				"usage"
			),
			"objet à utiliser sans usage"
		)
	end)

	test("profils de lancer génériques : main, lanceur, rafale ; aucun objet du catalogue ni rareté", function()
		local count = 0
		for id, spec in Snowball.Gadgets do
			count += 1
			True(AlphaSave.IsCatalogId(id), `identifiant court : {id}`)
			Nil((spec :: any).rarity, `{id} : un profil n'a pas de rareté (l'objet du catalogue la porte)`)
		end
		Equal(count, 3)
		Equal(Snowball.Gadgets[Snowball.HandGadget].balls, 1)
		Equal(Snowball.Gadgets.Launcher.balls, 1)
		Equal(Snowball.Gadgets.LauncherBurst.balls, 3)
	end)
end
