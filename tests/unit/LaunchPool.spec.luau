--!strict
-- LaunchPool.spec : liste de lancement (DEC-156, puis DEC-161 et l'exception motoneige : 44 objets, braise comprise ; SORTIE_ALLEGEE §1.1) : filtre des objets tirables (Utilities/LaunchPool), objets hors liste gardés (fiche, rang), objets offerts et Limited jamais dans le pool, contrôle de la liste et contrôle « 100 % fini » (LaunchPoolComplete). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Catalog = require(Shared.Config.Catalog)
local EconomyShop = require(Shared.Config.EconomyShop)
local Features = require(Shared.Config.Features)
local LaunchPool = require(Shared.Utilities.LaunchPool)
local LiveChecks = require(Shared.Utilities.LiveChecks)
local Snowmobile = require(Shared.Config.Snowmobile)
local SnowmobileFx = require(Shared.Config.SnowmobileFx)
local SnowmobileRules = require(Shared.Utilities.SnowmobileRules)
local TestKit = require(script.Parent.TestKit)
local WiredCapabilities = require(Shared.Utilities.WiredCapabilities)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local function contains(list: { string }, fragment: string): boolean
	for _, line in list do
		if string.find(line, fragment, 1, true) ~= nil then
			return true
		end
	end
	return false
end

-- Sonde factice : tout est présent, sauf ce que `missing` retire (clé = fait, valeur = identifiant).
local function probe(missing: { [string]: string }?): LaunchPool.Probe
	local m = missing or {}
	return {
		hasModel = function(id: string): boolean
			return m.model ~= id
		end,
		hasFxHost = function(id: string): boolean
			return m.fx ~= id
		end,
		soundId = function(id: string): string?
			return if m.sound == id then "" else "rbxassetid://1"
		end,
		hasAnimation = function(id: string): boolean
			return m.animation ~= id
		end,
		rarityFxHost = function(id: string): boolean
			return m.rarity ~= id
		end,
		capabilityWired = function(id: string): boolean
			return m.capability ~= id
		end,
	}
end

return function(test: TestKit.TestFn)
	test("Config : 44 objets, 7/8/9/9/6/5, drapeau allumé, aucun problème de liste", function()
		Equal((Features :: any).LaunchPool, true, "Features.LaunchPool allumé")
		True(LaunchPool.IsOn(), "IsOn lit le drapeau")
		Equal(#Catalog.LaunchPool, 44, "DEC-161 : 40 objets + 4 habillages de motoneige (exception du créateur)")
		local counts = LaunchPool.Counts(EconomyShop.Items)
		local total = 0
		for rarity, want in { Common = 7, Rare = 8, Epic = 9, Legendary = 9, Mythic = 6, Divine = 5 } do
			Equal(counts[rarity] or 0, want, rarity)
			Equal(EconomyShop.ItemsPerRarity[rarity], want, `ItemsPerRarity.{rarity}`)
			total += want
		end
		Equal(total, 44)
		Nil(counts.Limited, "les Limited ne passent jamais par le pool")
		Equal(#LaunchPool.ListProblems(), 0, table.concat(LaunchPool.ListProblems(), " ; "))
		Equal(#LiveChecks.Catalog(), 0, table.concat(LiveChecks.Catalog(), " ; "))
	end)

	-- DEC-161 (suite) points 1 et 3 ; exception motoneige du créateur (2026-12-11, après DEC-161).
	test(
		"DEC-161 : 6 entrées, lance-boules complet, 4 habillages de motoneige qui débloquent la motoneige",
		function()
			for _, id in
				{
					"ParasolStripe",
					"GadgetCowbell",
					"GadgetSkyLantern",
					"GadgetTorch",
					"GadgetCompass",
					"GadgetAuroraWand",
				}
			do
				True(Catalog.LaunchPoolIds[id] == true, `{id} : entrée DEC-161 dans la liste`)
			end
			for _, id in { "LauncherPine", "LauncherGold", "LauncherEmber", "LauncherAurora" } do
				True(Catalog.LaunchPoolIds[id] == true, `{id} : famille du lance-boules complète`)
			end
			-- Habillages gardés (rareté du Catalog inchangée) ; la braise sort aussi (2026-12-11, recoloration seule).
			local skins = {
				SnowmobFlames = "Epic",
				SnowmobChrome = "Legendary",
				SnowmobEmber = "Mythic",
				SnowmobileAurora = "Divine",
			}
			for id, rarity in skins do
				True(Catalog.LaunchPoolIds[id] == true, `{id} : exception motoneige`)
				Equal((Catalog.ById[id] :: any).rarity, rarity, `{id} : rareté du Catalog`)
				-- COLLECTION_LANCEMENT §10 Q3 : un habillage gagné AVANT le palier 3 débloque la motoneige (jamais inutilisable).
				True(
					SnowmobileRules.IsUnlockedFor(0, { owned = { [id] = true } }),
					`{id} : débloque la motoneige au palier 0`
				)
			end
			True(Catalog.LaunchPoolIds.SnowmobEmber == true, "motoneige de braise : dans la liste de la sortie")
			Nil(SnowmobileFx.Overlays.SnowmobEmber, "braise : aucun habillage 3D (recoloration seule, aucun FBX)")
			True(Snowmobile.Skins.SnowmobEmber ~= nil, "braise : recoloration (Config/Snowmobile.Skins)")
			Equal((Features :: any).Snowmobile, true, "motoneige allumée pour la sortie")
			Equal((Features :: any).StationModels, true, "DEC-161 (suite) point 3 : objets de décor posés")
			-- Familles en une seule rareté (DEC-161 point 6), sauf le lance-boules et la motoneige.
			for _, id in
				{ "RideSledWood", "RideBoardPine", "SkisWoodRare", "TrailFlakesEpic", "AuraFrostEpic", "PalTit" }
			do
				True(not Catalog.LaunchPoolIds[id], `{id} : en mise à jour`)
				True(Catalog.Index[id] ~= nil and Catalog.ById[id] ~= nil, `{id} : rang et fiche gardés`)
			end
			Equal(#EconomyShop.ChestLimitedIds, 0, "DEC-161 point 2 : aucun Limited de coffre à la sortie")
		end
	)

	test("filtre : pool, objet offert, Limited, objet « à venir » (drapeau allumé / éteint)", function()
		local stoat = Catalog.ById.PalStoat
		True(LaunchPool.IsDrawable(stoat), "hermine : dans la liste")
		local ptarmigan = Catalog.ById.PalPtarmigan
		assert(ptarmigan, "lagopède gardé au catalogue")
		True(Catalog.GiftIds.PalPtarmigan == true)
		True(not LaunchPool.IsDrawable(ptarmigan), "lagopède offert : jamais tiré")
		True(not LaunchPool.IsDrawable(ptarmigan, false), "même drapeau éteint")
		True(not LaunchPool.IsDrawable(Catalog.ById.LtdCometIce), "Limited : ligne à part")
		True(not LaunchPool.IsDrawable(nil))
		-- Un objet de coffre hors liste : « à venir » (fiche et rang gardés, possédé gardé).
		local later: any = nil
		for _, entry in EconomyShop.Items do
			if entry.rarity ~= "Limited" and not Catalog.GiftIds[entry.id] and not Catalog.LaunchPoolIds[entry.id] then
				later = entry
				break
			end
		end
		assert(later, "au moins un objet « à venir »")
		True(not LaunchPool.IsDrawable(later), `{later.id} : hors des tirages au lancement`)
		True(LaunchPool.IsDrawable(later, false), `{later.id} : tirable quand la liste est éteinte`)
		True(Catalog.Index[later.id] ~= nil, "rang de sauvegarde gardé")
		True(Catalog.ById[later.id] ~= nil, "fiche gardée")
		-- Drawable garde l'ordre de la Config et rend une liste neuve.
		local drawn = LaunchPool.Drawable(EconomyShop.Items)
		Equal(#drawn, 44)
		True(drawn ~= EconomyShop.Items)
	end)

	test("ListProblems : double, inconnu, Limited, offert", function()
		local problems = LaunchPool.ListProblems({ "PalTit", "PalTit", "Nope", "LtdCometIce", "PalPtarmigan" })
		Equal(#problems, 4, table.concat(problems, " ; "))
		True(contains(problems, "PalTit en double"))
		True(contains(problems, "Nope absent"))
		True(contains(problems, "LtdCometIce est un Limited"))
		True(contains(problems, "PalPtarmigan est offert"))
	end)

	test("LaunchPoolComplete : tout présent -> vide ; chaque manque nommé", function()
		Equal(#LaunchPool.Complete(probe()), 0, "sonde complète : aucun problème")
		Equal(#LiveChecks.LaunchPoolComplete(probe()), 0, "même résultat par LiveChecks")
		-- Défaut : pool + Limited de coffre de la Config (aucun à la sortie, DEC-161) ; liste donnée : contrôlés.
		Equal(
			#LaunchPool.Complete(probe({ model = "LtdBoardStar" })),
			0,
			"sortie : aucun Limited contrôlé par défaut"
		)
		local missingLtd = LaunchPool.Complete(probe({ model = "LtdBoardStar" }), { "LtdBoardStar" })
		Equal(#missingLtd, 1)
		True(contains(missingLtd, "LtdBoardStar : manque modèle"), "Limited contrôlé quand il est nommé (retour)")
		-- Traînée : hôte d'effet, pas de modèle.
		True(contains(LaunchPool.Complete(probe({ fx = "TrailFlakes" })), "TrailFlakes : manque hôte d'effet"))
		Equal(#LaunchPool.Complete(probe({ model = "TrailFlakes" })), 0, "une traînée n'a pas de modèle")
		-- Émote (aucune dans la liste de la sortie) : animation, quand elle est nommée.
		True(
			contains(
				LaunchPool.Complete(probe({ animation = "EmoteSnowAngel" }), { "EmoteSnowAngel" }),
				"manque animation"
			)
		)
		Equal(
			#LaunchPool.Complete(probe({ animation = "EmoteSnowAngel" })),
			0,
			"émote hors de la liste : non contrôlée"
		)
		-- Son, effets de rareté (Commun : aucun), capacité.
		True(contains(LaunchPool.Complete(probe({ sound = "PalStoat" })), "PalStoat : manque son"))
		Equal(#LaunchPool.Complete(probe({ rarity = "PalStoat" })), 0, "Commun : aucun effet de rareté exigé")
		True(
			contains(
				LaunchPool.Complete(probe({ rarity = "LauncherAurora" })),
				"LauncherAurora : manque effets de rareté"
			)
		)
		True(contains(LaunchPool.Complete(probe({ capability = "GadgetTorch" })), "GadgetTorch : manque capacité"))
		-- Habillage de motoneige (exception) : contrôlé comme les autres (modèle = motoneige de base, Play).
		True(contains(LaunchPool.Complete(probe({ model = "SnowmobChrome" })), "SnowmobChrome : manque modèle"))
		-- Braise (2026-12-11) : le critère « capacité » est rempli par le VRAI registre (WiredCapabilities), modèle de
		-- base (recoloration) donné par la sonde comme en Studio (RaritySkins, famille Snowmob).
		local real = probe()
		real.capabilityWired = WiredCapabilities.IsWired
		Equal(#LaunchPool.Complete(real, { "SnowmobEmber" }), 0, "braise : capacité branchée")
		local ember = LaunchPool.Complete(probe({ capability = "SnowmobEmber" }), { "SnowmobEmber" })
		True(contains(ember, "SnowmobEmber : manque capacité"), "le critère « capacité » est bien contrôlé")
		-- Liste donnée : identifiant inconnu.
		True(contains(LaunchPool.Complete(probe(), { "Nope" }), "Nope : inconnu"))
	end)
end
