--!strict
-- SerialRules.spec : compteur global des numéros de série des diamants givrés (Utilities/SerialRules, utilisé par Services/SerialService) : numéros croissants et uniques, réservation idempotente (reconnexion), compteur illisible jamais remis à zéro, taille bornée, diamants en attente. Propriétaire : lead-luau-developer.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SerialRules = require(ReplicatedStorage.Shared.Utilities.SerialRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

-- UpdateAsync simulé : la transformation peut tourner plusieurs fois (conflit) ; nil = aucune écriture.
local function update(store: { [string]: any }, key: string, userId: number, replays: number?): number
	local serial = 0
	local total = replays or 1
	for attempt = 1, total do
		local record, claimed = SerialRules.Claim(store[key], userId)
		serial = claimed
		if record ~= nil and attempt == total then
			-- Aller-retour JSON : forme réellement stockée.
			store[key] = HttpService:JSONDecode(HttpService:JSONEncode(record))
		end
	end
	return serial
end

return function(test: TestKit.TestFn)
	test("numéros 1, 2, 3… uniques par objet, compteurs indépendants", function()
		local store = {}
		local key = SerialRules.Key("SkisGoldLeaf")
		local seen: { [number]: boolean } = {}
		for userId = 1, 300 do
			local serial = update(store, key, 1_000 + userId)
			Equal(serial, userId, "numéro suivant")
			Nil(seen[serial], "jamais en double")
			seen[serial] = true
		end
		Equal(update(store, SerialRules.Key("PalFoxGold"), 1_001), 1, "autre objet : son propre compteur")
	end)

	test("idempotent : le même joueur redemande (reconnexion) -> même numéro, aucune écriture", function()
		local store = {}
		local key = SerialRules.Key("LauncherAurora")
		Equal(update(store, key, 42), 1)
		Equal(update(store, key, 7), 2)
		local before = HttpService:JSONEncode(store[key])
		local record, serial = SerialRules.Claim(store[key], 42)
		Nil(record, "aucune écriture")
		Equal(serial, 1, "même numéro")
		Equal(HttpService:JSONEncode(store[key]), before)
		Equal(update(store, key, 99, 3), 3, "transformation rejouée : un seul numéro")
		Equal(update(store, key, 100), 4)
	end)

	test("compteur illisible : jamais remis à zéro, aucune écriture (diamant gardé en attente)", function()
		for _, raw in { "abc", { n = -1 }, { n = 0 / 0 }, { n = 2.5 }, { n = 3, c = { ["5"] = 9 }, q = { "5" } } } do
			local record, serial = SerialRules.Claim(raw, 5)
			Nil(record)
			Equal(serial, 0)
		end
		local record, serial = SerialRules.Claim({ n = SerialRules.SerialMax, c = {}, q = {} }, 5)
		Nil(record, "compteur épuisé")
		Equal(serial, 0)
		local fresh, first = SerialRules.Claim(nil, 5)
		assert(fresh)
		Equal(first, 1, "clé absente : compteur neuf")
	end)

	test("réservations bornées à MaxClaims : au pire un numéro sauté, jamais un doublon", function()
		local record: any = nil
		local serials: { [number]: boolean } = {}
		for userId = 1, SerialRules.MaxClaims + 10 do
			local nextRecord, serial = SerialRules.Claim(record, userId)
			assert(nextRecord)
			record = nextRecord
			serials[serial] = true
		end
		Equal(#record.q, SerialRules.MaxClaims)
		Nil(record.c["1"], "la plus ancienne réservation est oubliée")
		local again, serial = SerialRules.Claim(record, 1)
		True(again ~= nil, "joueur oublié : nouveau numéro")
		Nil(serials[serial], "nouveau numéro jamais déjà donné")
		local bytes = #HttpService:JSONEncode(record)
		True(bytes < 64_000, `clé pleine : {bytes} octets`)
	end)

	test("diamants en attente : numéro 0, ordre alphabétique", function()
		local pending = SerialRules.Pending({ SkisGoldLeaf = 0, PalFoxGold = 12, LampCrown = 0 })
		Equal(table.concat(pending, ","), "LampCrown,SkisGoldLeaf")
	end)
end
