--!strict
-- CollectionV6.spec : catalogue de la collection, passé en v7 le 2026-12-09 (DEC-100, COFFRES_V7 §1.3 et §11 ; DEC-097 points 20 à 26) : 115 objets de coffre (28/18/25/21/15/8), 4 Limited, 3 objets secrets, 18 catégories, album à 24 pages, impacts sans capacité, potions au palier 0, emplacements (annexe A), capacités (palier = rang, exceptions du point 15, échelle de la glisse), ordre figé de la sauvegarde ; profils de lancer génériques. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AlphaSave = require(ReplicatedStorage.Shared.Utilities.AlphaSave)
local ItemCapabilities = require(ReplicatedStorage.Shared.Config.ItemCapabilities)
local Catalog = require(ReplicatedStorage.Shared.Config.Catalog)
local Chest = require(ReplicatedStorage.Shared.Types.Chest)
local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local LaunchPool = require(ReplicatedStorage.Shared.Utilities.LaunchPool)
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
	-- DEC-161 (+ exception motoneige) : la liste de lancement (43 objets tirables : 7/8/9/9/5/5) filtre le catalogue v7
	-- + 25 ajouts ; les objets hors liste gardent leur fiche. 7 Limited au catalogue (4 d'événement + 3 de coffre).
	test("liste de lancement : 7/8/9/9/5/5 tirables, 7 Limited, chaque objet une seule fois", function()
		local want = { Common = 7, Rare = 8, Epic = 9, Legendary = 9, Mythic = 5, Divine = 5 }
		local seen: { [string]: boolean } = {}
		local limited = 0
		for _, entry in EconomyShop.Items do
			Nil(seen[entry.id], `{entry.id} une seule fois`)
			seen[entry.id] = true
			if entry.rarity == "Limited" then
				limited += 1
			end
		end
		local counts = LaunchPool.Counts(EconomyShop.Items)
		for rarity, count in want do
			Equal(counts[rarity] or 0, count, rarity)
			Equal(EconomyShop.ItemsPerRarity[rarity], count, `ItemsPerRarity.{rarity}`)
		end
		Equal(limited, 7, "7 Limited au catalogue")
		Equal(EconomyShop.ItemsPerRarity.Limited, 7)
		Equal(#Catalog.LaunchPool, 43, "43 objets dans la liste (DEC-161 : 40 + 3 habillages de motoneige)")
		Equal(#EconomyShop.Items, 147, "119 du catalogue v7 + 25 ajouts du lancement + 3 Limited de coffre")
		Equal(#Catalog.Secrets, 3, "3 objets secrets")
		for _, entry in Catalog.Secrets do
			Nil(seen[entry.id], `{entry.id} : secret hors des objets de coffre`)
		end
	end)

	test(
		"catalogue v7 : Hermine gardée ; lagopède moucheté, tenues, pin's et masque du carnaval retirés (DEC-100)",
		function()
			True(find("PalStoat") ~= nil, "Hermine (PalStoat)")
			Nil(find("PalPtarmiganGry"), "lagopède moucheté retiré (point 26)")
			Nil(Catalog.Index.PalPtarmiganGry, "jamais dans l'ordre figé")
			Nil(find("CrownRockCrystal"), "Couronne des cimes retirée avec les tenues (v7)")
			Nil(find("PinFlake"), "pin's retirés (v7)")
			Nil(find("LtdCarnivalMask"), "masque du carnaval retiré, remplacé par le cadre éclipse")
			True(find("LtdFrameEclipse") ~= nil, "cadre éclipse (Limited du carnaval)")
			True(find("PalAuroraSpirit") ~= nil, "esprit de l'aurore (loup)")
			True(
				Catalog.SecretIds.SecretIceKey and Catalog.SecretIds.SecretLantern and Catalog.SecretIds.SecretSnowGlobe
			)
		end
	)

	-- DEC-156 (2026-12-11) : + 25 objets du lancement (fiches gardées même hors liste) : Companion +1 (mésange), Emote +2,
	-- Decor +2 (fort, cible), Ride +11 (luges, skis en bois, planches), RideSkin +1 (motoneige de braise), Effect +4
	-- (traînées), Aura +4 (auras de givre).
	test("18 catégories, nombres par catégorie (COFFRES_V7 §1.3 + DEC-156)", function()
		Equal(#Chest.CategoryList, 18)
		local want = {
			Companion = 10,
			Ride = 20,
			Gadget = 14,
			Monument = 9,
			Decor = 19,
			Facade = 4,
			Impact = 4,
			Effect = 12,
			Emote = 11,
			Title = 4,
			Trinket = 4,
			Skin = 6,
			Aura = 9,
			Frame = 2,
			RideSkin = 4,
			Potion = 3,
			Gear = 4,
			Equipment = 1,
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
		Nil(Chest.Categories.Outfit, "« Tenues » retirées (v7)")
	end)

	test(
		"album : 24 pages ; bit 8 « Impacts » (remis à 0 par la migration v23) ; la Config suit l'ordre figé",
		function()
			Equal(Shop.AlbumPageCount, 24)
			local kept = {
				"r:Common",
				"r:Rare",
				"r:Epic",
				"r:Legendary",
				"r:Mythic",
				"r:Divine",
				"c:Decor",
				"c:Facade",
				"c:Impact",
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
			True(LiveSave.AlbumBitsMax >= 2 ^ 24 - 1, "format : 30 pages au plus")
		end
	)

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

	test(
		"capacités (point 20) : palier = rang d'Épique à Divine ; Commun et Rare sans, sauf point 15 et potions ; impacts sans",
		function()
			local tier0: { [string]: boolean } = {}
			for _, entry in EconomyShop.Items do
				local rank = RANK[entry.rarity]
				local capability = entry.capability
				if Chest.NoCapabilityCategories[entry.category] then
					Nil(capability, `{entry.id} : impact sans capacité`)
				elseif entry.rarity == "Limited" then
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
			local exceptions = {
				"PalPtarmigan",
				"PalStoat",
				"PalMarmot",
				"PalMarmotBeanie",
				"RideSledWood",
				"RideSledRed",
				"PotionLuckCocoa",
				"PotionSpeed",
				-- DEC-156 : mésange (suit le joueur) et skis en bois Rare (+5 %, comme les luges Rare).
				"PalTit",
				"SkisWoodRare",
			}
			local count = 0
			for _ in tier0 do
				count += 1
			end
			Equal(count, #exceptions, "exactement les exceptions du point 15, les 2 potions et les 2 de DEC-156")
			for _, id in exceptions do
				True(tier0[id] == true, id)
			end
			for _, entry in Catalog.Secrets do
				assert(entry.capability, entry.id)
				True(entry.capability.tier >= 2, `{entry.id} : secret au niveau Divine au moins`)
			end
		end
	)

	test(
		"échelle de la glisse (point 15) : +5/+10/+15/+20/+25 %, Passager et Grimpe, sous le plafond de +50 %",
		function()
			local want = { Rare = 5, Epic = 10, Legendary = 15, Mythic = 20, Divine = 25 }
			for _, entry in EconomyShop.Items do
				-- DEC-156 : la planche étoile filante (Limited) vole (Glide), hors de l'échelle de vitesse.
				if entry.category == "Ride" and entry.rarity ~= "Limited" then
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

	test(
		"objets du sac (Gadget, Gear, Potion) : un usage chacun, les lance-boules en main, potions consommables",
		function()
			local gadgets = 0
			for _, entry in EconomyShop.Items do
				if Chest.BagCategories[entry.category] then
					if entry.category == "Gadget" and entry.rarity ~= "Limited" then
						gadgets += 1
					end
					True(Chest.UseKinds[entry.use :: string] == true, `{entry.id} : usage`)
					Equal(entry.use == "Consumable", entry.category == "Potion", `{entry.id} : Consumable = potion`)
					Nil(entry.equip, `{entry.id} : pas d'équipement`)
					if string.sub(entry.id, 1, 8) == "Launcher" then
						Equal(entry.use, "Hold", `{entry.id} : en main`)
					end
				else
					Nil(entry.use, `{entry.id} : pas d'usage`)
				end
			end
			Equal(gadgets, 14, "14 objets à utiliser (v7)")
		end
	)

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
		-- Places gelées (sauvegarde v23) : repères qui ne bougent plus (ordre refait UNE fois en v7, Utilities/CatalogRemap).
		Equal(Catalog.Order[1], "PalPtarmigan")
		Equal(Catalog.Order[2], "PalStoat")
		Equal(Catalog.Order[112], "LauncherAurora")
		Equal(Catalog.Order[122], "SecretIceKey")
		-- DEC-107 C : la radio sort des coffres (récompense de progression, rang 69 gardé), son remplaçant provisoire
		-- prend un rang NEUF à la fin.
		Equal(Catalog.Order[69], "RadioVintage")
		Equal(Catalog.Order[123], "SpyglassBrass")
		-- DEC-120 : motoneige « Pionnier » (exclusive au pack Robux), rang neuf 124 à la fin.
		Equal(Catalog.Order[124], "SnowmobPioneer")
		-- DEC-156 : 25 objets du lancement (125 à 149) puis les 3 Limited de coffre (150 à 152), à la fin.
		Equal(Catalog.Order[125], "PalTit")
		Equal(Catalog.Order[150], "LtdCometIce")
		Equal(Catalog.Order[152], "LtdSkyStars")
		Equal(#Catalog.Order, 152)
		for _, entry in Catalog.Exclusives do
			True(seen[entry.id] == true, `{entry.id} dans l'ordre figé`)
		end
		for _, entry in Catalog.Rewards do
			True(seen[entry.id] == true, `{entry.id} dans l'ordre figé`)
		end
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
					at(c, "AuraFlurry").capability = nil
				end),
				"capacité obligatoire"
			),
			"Épique sans capacité"
		)
		True(
			has(
				broken(function(c)
					at(c, "TrailFlakes").capability = { kind = "ClearView", tier = 0 }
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
			"objet absent de l'ordre figé (et 29 Communs)"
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

	test(
		"v7 : impact avec capacité, capacité d'argent hors radio / affiche et potion Épique au palier 0 refusés",
		function()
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
						at(c, "ImpactPof").capability = { kind = "ClearView", tier = 0 }
					end),
					"impact"
				),
				"impact avec capacité"
			)
			True(
				has(
					broken(function(c)
						at(c, "AuraFlurry").capability = { kind = "ClientSpend", tier = 1, effectPct = 10 }
					end),
					"argent"
				),
				"capacité d'argent sur une aura"
			)
			True(
				has(
					broken(function(c)
						at(c, "PosterAdvert").capability.tier = 0
					end),
					"palier"
				),
				"affiche (Épique) au palier 0"
			)
		end
	)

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
