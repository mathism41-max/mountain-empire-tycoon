--!strict
-- SnowmobileSkins.spec : écran des habillages de la motoneige (2026-12-11 ; Utilities/SnowmobileSkinRules, Config/Snowmobile.SkinCards, Remote SnowmobileSkinEquip, sous-clé `ms` de Utilities/CollectionSave, SnowmobileRules.SkinOf). Propriétaire : lead-luau-developer.
-- Règle d'équipement (possession, nil = automatique, identifiant inconnu), schéma et fréquence de la Remote, choix
-- appliqué au prochain départ, attributs publiés et état des cartes, sauvegarde compacte. Le pire cas de taille est
-- mesuré par SaveV8.spec (sous-clé `ms` comprise). Règles PURES : SnowmobileService, l'écran (UI/SnowmobileUi) et la
-- vraie Remote se vérifient en Play (MET_Debug SnowmobileEquip). Écrite le 2026-12-11, NON exécutée à la livraison.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Catalog = require(Shared.Config.Catalog)
local ClientContract = require(Shared.Types.ClientContract)
local CollectionSave = require(Shared.Utilities.CollectionSave)
local InputActions = require(Shared.Config.InputActions)
local Network = require(Shared.Types.Network)
local RateLimiter = require(Shared.Utilities.RateLimiter)
local Snowmobile = require(Shared.Config.Snowmobile)
local SnowmobileRules = require(Shared.Utilities.SnowmobileRules)
local SnowmobileSkinRules = require(Shared.Utilities.SnowmobileSkinRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local ORIGIN = Snowmobile.OriginSkin

local function owning(set: { [string]: boolean }, choice: string?, equip: { [string]: string }?): { [string]: any }
	return { owned = set, equip = equip or {}, snowSkin = choice or "" }
end

return function(test: TestKit.TestFn)
	test("liste fermée : Origine en tête, puis des habillages peints, au catalogue, identifiants courts", function()
		Equal(Snowmobile.SkinCards[1], ORIGIN)
		Nil(Snowmobile.Skins[ORIGIN], "l'origine n'a pas de peinture")
		Nil(Catalog.ById[ORIGIN], "l'origine n'est pas un objet du catalogue")
		local seen: { [string]: boolean } = {}
		for index, id in Snowmobile.SkinCards do
			Nil(seen[id], `{id} en double`)
			seen[id] = true
			True(#id <= SnowmobileSkinRules.MaxIdLength, `{id} : identifiant court`)
			if index > 1 then
				True(Snowmobile.Skins[id] ~= nil and Catalog.ById[id] ~= nil, `{id} : peinture et fiche`)
			end
		end
		-- Chaque habillage peint a sa carte (sinon il ne pourrait jamais être choisi).
		for id in Snowmobile.Skins do
			True(seen[id] == true, `{id} : carte de l'écran des habillages`)
		end
		True(table.isfrozen(Snowmobile.SkinCards))
	end)

	test("Remote SnowmobileSkinEquip : schéma = nil ou identifiant de la liste fermée, rien d'autre", function()
		True(SnowmobileSkinRules.IsValidRequest(), "aucun argument : automatique")
		True(SnowmobileSkinRules.IsValidRequest(nil), "nil : automatique")
		for _, id in Snowmobile.SkinCards do
			True(SnowmobileSkinRules.IsValidRequest(id), id)
		end
		Equal(SnowmobileSkinRules.IsValidRequest("SnowmobInconnu"), false, "identifiant inconnu")
		Equal(SnowmobileSkinRules.IsValidRequest("SkisGoldLeaf"), false, "objet du catalogue hors de la liste")
		Equal(SnowmobileSkinRules.IsValidRequest(""), false, "chaîne vide (l'automatique s'écrit nil)")
		Equal(SnowmobileSkinRules.IsValidRequest(string.rep("S", 200)), false, "chaîne trop longue")
		Equal(SnowmobileSkinRules.IsValidRequest(3), false, "nombre")
		Equal(SnowmobileSkinRules.IsValidRequest({ "SnowmobFlames" }), false, "table")
		Equal(SnowmobileSkinRules.IsValidRequest(true), false, "booléen")
		Equal(SnowmobileSkinRules.IsValidRequest("SnowmobFlames", "SnowmobChrome"), false, "argument en trop")
		Equal(SnowmobileSkinRules.IsValidRequest(nil, nil), false, "argument nil en trop")
		local spec = (Network.Remotes :: any).SnowmobileSkinEquip
		assert(spec, "SnowmobileSkinEquip au catalogue des Remotes")
		Equal(spec.kind, "RemoteEvent")
		Equal(spec.direction, "ToServer")
		Equal(Network.Names.SnowmobileSkinEquip, "SnowmobileSkinEquip")
	end)

	test("fréquence : seau du catalogue bas (3 en rafale, puis 1 toutes les 2 s), un spammeur est coupé", function()
		local limit = (Network.Remotes :: any).SnowmobileSkinEquip.rateLimit
		assert(limit, "limite de débit déclarée")
		True(limit.capacity <= 3, "rafale courte")
		True(limit.refillPerSecond <= 0.5, "au plus 1 choix toutes les 2 s ensuite")
		local clock = 0
		local limiter = RateLimiter.new(limit.capacity, limit.refillPerSecond, function()
			return clock
		end)
		local owner = {} :: any
		local accepted = 0
		for _ = 1, 20 do -- 20 envois dans la même seconde
			if limiter:Consume(owner, "SnowmobileSkinEquip") then
				accepted += 1
			end
		end
		Equal(accepted, limit.capacity, "rafale : seulement la capacité du seau")
		clock = 1 / limit.refillPerSecond
		True(limiter:Consume(owner, "SnowmobileSkinEquip"), "un jeton revient après 1 / recharge s")
		Equal(limiter:Consume(owner, "SnowmobileSkinEquip"), false, "pas deux")
	end)

	test("règle d'équipement : nil = automatique, origine toujours, possédé, non possédé, inconnu", function()
		local none = owning({})
		local value, refusal = SnowmobileSkinRules.Check(none, nil)
		Equal(value, SnowmobileSkinRules.Auto, "nil : automatique, toujours permis")
		Nil(refusal)
		value, refusal = SnowmobileSkinRules.Check(none, ORIGIN)
		Equal(value, ORIGIN, "origine : toujours possédée")
		Nil(refusal)
		value, refusal = SnowmobileSkinRules.Check(owning({ SnowmobFlames = true }), "SnowmobFlames")
		Equal(value, "SnowmobFlames", "flammes possédées")
		Nil(refusal)
		value, refusal = SnowmobileSkinRules.Check(owning({ SnowmobFlames = true }), "SnowmobChrome")
		Nil(value, "chromée non possédée")
		Equal(refusal, "Locked")
		value, refusal = SnowmobileSkinRules.Check(owning({ SkisGoldLeaf = true }), "SkisGoldLeaf")
		Nil(value, "objet possédé hors de la liste fermée")
		Equal(refusal, "Invalid")
		value, refusal = SnowmobileSkinRules.Check(none, 42)
		Nil(value)
		Equal(refusal, "Invalid", "mauvais type")
		value, refusal = SnowmobileSkinRules.Check("x", "SnowmobChrome")
		Nil(value)
		Equal(refusal, "Locked", "profil illisible : rien n'est possédé")
		value, refusal = SnowmobileSkinRules.Check({ owned = "x" }, "SnowmobChrome")
		Nil(value)
		Equal(refusal, "Locked", "possession illisible")
		-- La possession vient du PROFIL : une valeur `snowSkin` envoyée ailleurs ne la remplace pas.
		True(SnowmobileSkinRules.Owns(none, ORIGIN))
		Equal(SnowmobileSkinRules.Owns(owning({}, "SnowmobChrome"), "SnowmobChrome"), false)
	end)

	test("prochain départ : le choix prime ; origine, choisi possédé, automatique, choix plus possédé", function()
		local both = { SnowmobChrome = true, SnowmobileAurora = true }
		Equal(SnowmobileRules.SkinOf(owning(both, "")), "SnowmobileAurora", "automatique : le plus rare")
		Nil(SnowmobileRules.SkinOf(owning(both, ORIGIN)), "origine choisie : modèle d'origine malgré les habillages")
		Equal(SnowmobileSkinRules.ActiveOf(owning(both, ORIGIN)), ORIGIN)
		Equal(SnowmobileRules.SkinOf(owning(both, "SnowmobChrome")), "SnowmobChrome", "choix du joueur respecté")
		Equal(
			SnowmobileRules.SkinOf(owning(both, "SnowmobEmber")),
			"SnowmobileAurora",
			"choix non possédé : ignoré, automatique"
		)
		Equal(SnowmobileSkinRules.ChoiceOf(owning(both, "SnowmobEmber")), "", "choix relu : automatique")
		Equal(SnowmobileRules.SkinOf(owning(both, 12 :: any)), "SnowmobileAurora", "choix illisible : automatique")
		Equal(
			SnowmobileRules.SkinOf(owning({ SnowmobPioneer = true, SnowmobFlames = true }, "SnowmobFlames")),
			"SnowmobFlames",
			"le choix passe devant le Pionnier"
		)
		Equal(
			SnowmobileRules.SkinOf(
				owning(
					{ SnowmobFlames = true, SnowmobChrome = true },
					"SnowmobFlames",
					{ SkinSnowmob = "SnowmobChrome" }
				)
			),
			"SnowmobFlames",
			"le choix de l'écran passe devant l'emplacement SkinSnowmob"
		)
		Equal(
			SnowmobileRules.SkinOf(owning({ SnowmobileAurora = true }, "SnowmobileAurora")),
			"SnowmobileAurora",
			"aurore choisie comme habillage"
		)
		-- Sans le champ (profil d'avant l'écran) : comportement d'avant, inchangé.
		Equal(SnowmobileRules.SkinOf({ owned = both, equip = {} }), "SnowmobileAurora")
		-- Capacité : celle de l'habillage choisi (flammes : élan), aucune pour l'origine.
		Nil(SnowmobileRules.AbilityOf(SnowmobileRules.SkinOf(owning(both, ORIGIN))))
	end)

	test("attributs publiés et cartes : choix, en place, possédés ; grisé et cadenas sinon", function()
		local data = owning({ SnowmobFlames = true, SnowmobChrome = true }, "SnowmobFlames")
		local choice, active, owned = SnowmobileSkinRules.Publish(data)
		Equal(choice, "SnowmobFlames")
		Equal(active, "SnowmobFlames")
		Equal(owned, `{ORIGIN},SnowmobFlames,SnowmobChrome`, "ordre des cartes, origine en tête")
		local view = SnowmobileSkinRules.Parse(choice, active, owned)
		Equal(SnowmobileSkinRules.CardState(view, "SnowmobFlames"), "Active", "repère sur l'habillage actif")
		Equal(SnowmobileSkinRules.CardState(view, "SnowmobChrome"), "Owned", "bouton Équiper")
		Equal(SnowmobileSkinRules.CardState(view, ORIGIN), "Owned", "origine toujours équipable")
		Equal(SnowmobileSkinRules.CardState(view, "SnowmobEmber"), "Locked", "non possédé : grisé, cadenas")
		Equal(SnowmobileSkinRules.IsAuto(view), false)
		-- Automatique : la carte du plus rare porte le repère.
		local autoChoice, autoActive, autoOwned = SnowmobileSkinRules.Publish(owning({ SnowmobChrome = true }))
		Equal(autoChoice, "")
		local autoView = SnowmobileSkinRules.Parse(autoChoice, autoActive, autoOwned)
		True(SnowmobileSkinRules.IsAuto(autoView))
		Equal(SnowmobileSkinRules.CardState(autoView, "SnowmobChrome"), "Active")
		-- Rien de possédé : l'origine est en place.
		local _, noneActive, noneOwned = SnowmobileSkinRules.Publish(owning({}))
		Equal(noneActive, ORIGIN)
		Equal(noneOwned, ORIGIN)
		-- Attributs abîmés : valeurs inconnues ignorées, origine toujours possédée.
		local broken = SnowmobileSkinRules.Parse(5, "Nope", "SnowmobFlames,,Nope,SnowmobChrome")
		Equal(broken.choice, "")
		Equal(broken.active, ORIGIN)
		True(broken.owned[ORIGIN] and broken.owned.SnowmobFlames and broken.owned.SnowmobChrome)
		Nil(broken.owned.Nope)
		local stray = SnowmobileSkinRules.Parse("SnowmobEmber", "SnowmobEmber", ORIGIN)
		Equal(stray.choice, "", "choix non possédé : ignoré à l'affichage")
		Equal(stray.active, ORIGIN)
	end)

	test(
		"sauvegarde ms : absente si automatique, 0 = origine, place de l'ordre figé sinon ; relue prudemment",
		function()
			local chrome = Catalog.Index.SnowmobChrome
			assert(chrome, "chromée dans l'ordre figé")
			Nil(CollectionSave.Encode(owning({ SnowmobChrome = true }, "")).ms, "automatique : rien sur le disque")
			Nil(CollectionSave.Encode({ owned = {} }).ms, "profil d'avant l'écran : rien")
			Equal(CollectionSave.Encode(owning({}, ORIGIN)).ms, 0, "origine")
			Equal(CollectionSave.Encode(owning({ SnowmobChrome = true }, "SnowmobChrome")).ms, chrome)
			Nil(CollectionSave.Encode(owning({}, "SkisGoldLeaf")).ms, "hors de la liste : rien")
			local function decode(ms: unknown, owned: { [string]: boolean }): (string, number)
				local tally = { count = 0 }
				local fields = CollectionSave.DecodeExtras({ ms = ms }, owned, tally)
				return fields.snowSkin, tally.count
			end
			local skin, fixes = decode(nil, {})
			Equal(skin, "", "absent : automatique")
			Equal(fixes, 0)
			skin, fixes = decode(0, {})
			Equal(skin, ORIGIN)
			Equal(fixes, 0)
			skin, fixes = decode(chrome, { SnowmobChrome = true })
			Equal(skin, "SnowmobChrome")
			Equal(fixes, 0)
			skin, fixes = decode(chrome, {})
			Equal(skin, "", "plus possédé : écarté et compté")
			Equal(fixes, 1)
			local other = Catalog.Order[1]
			True(Snowmobile.Skins[other] == nil, "1re place : pas un habillage")
			local bads: { any } = { Catalog.Index[other], 1.5, -1, 0 / 0, "SnowmobChrome", {}, 4096 }
			for _, bad in bads do
				skin, fixes = decode(bad, { [other] = true, SnowmobChrome = true })
				Equal(skin, "", `valeur {tostring(bad)} : automatique`)
				Equal(fixes, 1, `valeur {tostring(bad)} : comptée`)
			end
		end
	)

	test("entrée et contrat client : croix haut / L pendant la balade, attributs Player", function()
		local found: any = nil
		for _, context in InputActions.Contexts do
			for _, action in context.actions do
				if action.name == "SnowmobileSkins" then
					Equal(context.name, "Snowmobile", "pendant la balade seulement")
					found = action
				end
			end
		end
		assert(found, "action SnowmobileSkins")
		local keys: { [string]: boolean } = {}
		for _, binding in found.bindings do
			keys[`{binding.device}:{binding.key}`] = true
		end
		True(keys["Gamepad:DPadUp"] and keys["KeyboardMouse:L"], "croix haut / L")
		for _, name in { "SnowmobileSkinChoice", "SnowmobileSkinActive", "SnowmobileSkinsOwned" } do
			Equal((ClientContract.PlayerAttributes :: any)[name], name)
		end
	end)
end
