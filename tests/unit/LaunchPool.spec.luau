--!strict
-- LaunchPool.spec : liste de lancement (DEC-156 ; COLLECTION_LANCEMENT §9) : filtre des objets tirables (Utilities/LaunchPool), objets hors liste gardés (fiche, rang), objets offerts et Limited jamais dans le pool, contrôle de la liste et contrôle « 100 % fini » (LaunchPoolComplete). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Catalog = require(Shared.Config.Catalog)
local EconomyShop = require(Shared.Config.EconomyShop)
local Features = require(Shared.Config.Features)
local LaunchPool = require(Shared.Utilities.LaunchPool)
local LiveChecks = require(Shared.Utilities.LiveChecks)
local TestKit = require(script.Parent.TestKit)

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
	test("Config : 65 objets, 11/11/13/12/9/9, drapeau allumé, aucun problème de liste", function()
		Equal((Features :: any).LaunchPool, true, "Features.LaunchPool allumé")
		True(LaunchPool.IsOn(), "IsOn lit le drapeau")
		Equal(#Catalog.LaunchPool, 65)
		local counts = LaunchPool.Counts(EconomyShop.Items)
		local total = 0
		for rarity, want in { Common = 11, Rare = 11, Epic = 13, Legendary = 12, Mythic = 9, Divine = 9 } do
			Equal(counts[rarity] or 0, want, rarity)
			total += want
		end
		Equal(total, 65)
		Nil(counts.Limited, "les Limited ne passent jamais par le pool")
		Equal(#LaunchPool.ListProblems(), 0, table.concat(LaunchPool.ListProblems(), " ; "))
		Equal(#LiveChecks.Catalog(), 0, table.concat(LiveChecks.Catalog(), " ; "))
	end)

	test("filtre : pool, objet offert, Limited, objet « à venir » (drapeau allumé / éteint)", function()
		local tit = Catalog.ById.PalTit
		True(LaunchPool.IsDrawable(tit), "mésange : dans la liste")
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
		Equal(#drawn, 65)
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
		-- Défaut : pool + 3 Limited de coffre.
		local missingLtd = LaunchPool.Complete(probe({ model = "LtdBoardShootingStar" }))
		Equal(#missingLtd, 1)
		True(contains(missingLtd, "LtdBoardShootingStar : manque modèle"), "Limited de coffre contrôlés")
		-- Traînée : hôte d'effet, pas de modèle.
		True(contains(LaunchPool.Complete(probe({ fx = "TrailFlakesEpic" })), "TrailFlakesEpic : manque hôte d'effet"))
		Equal(#LaunchPool.Complete(probe({ model = "TrailFlakesEpic" })), 0, "une traînée n'a pas de modèle")
		-- Émote : animation.
		True(contains(LaunchPool.Complete(probe({ animation = "EmoteSnowAngel" })), "manque animation"))
		-- Son, effets de rareté (Commun : aucun), capacité.
		True(contains(LaunchPool.Complete(probe({ sound = "PalTit" })), "PalTit : manque son"))
		Equal(#LaunchPool.Complete(probe({ rarity = "PalTit" })), 0, "Commun : aucun effet de rareté exigé")
		True(contains(LaunchPool.Complete(probe({ rarity = "BoardDiv" })), "BoardDiv : manque effets de rareté"))
		True(contains(LaunchPool.Complete(probe({ capability = "RideSledGold" })), "RideSledGold : manque capacité"))
		-- Liste donnée : identifiant inconnu.
		True(contains(LaunchPool.Complete(probe(), { "Nope" }), "Nope : inconnu"))
	end)
end
