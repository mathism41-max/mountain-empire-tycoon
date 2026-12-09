--!strict
-- SaveV19.spec : schéma v19 (DEC-097 point 29 ; relecture QA security-collection-v6 M1, M2, m7) : versions par paires (19 sans la courbe B, 20 avec), refus d'un profil v19 / v20 par un serveur plus ancien (NewerVersion), migrations 17 -> 19, 18 -> 20 et 19 -> 20 sans perte, garde sur la longueur `n` de l'ordre figé, historique des coffres (20 entrées), plafonds du codage égaux à ceux du décodage. Propriétaire : lead-luau-developer.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Config.Catalog)
local Chest = require(ReplicatedStorage.Shared.Types.Chest)
local CollectionSave = require(ReplicatedStorage.Shared.Utilities.CollectionSave)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local Renown = require(ReplicatedStorage.Shared.Types.Renown)
local RenownRules = require(ReplicatedStorage.Shared.Utilities.RenownRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000

-- Profil courant avec une collection v6 remplie (objets, étoile, givré, diamant numéroté, sac, historique), codé et
-- passé par JSON (forme réellement écrite dans le DataStore).
local function fullCollectionRecord(): { [string]: any }
	local data = PlayerData.Default(NOW - 100)
	data.startingBalanceGranted = true
	data.cents = 123_456
	local collection = data.collection
	local first, second = Catalog.Order[1], Catalog.Order[2]
	collection.owned[first] = true
	collection.owned[second] = true
	collection.stars[first] = 2
	collection.frost[second] = true
	local legendary: string? = nil
	for _, id in Catalog.Order do
		local entry = Catalog.ById[id]
		if entry.rarity == "Legendary" then
			legendary = id
			break
		end
	end
	assert(legendary, "un Légendaire dans l'ordre figé")
	collection.owned[legendary] = true
	collection.diamonds[legendary] = 42
	collection.history = CollectionSave.PushHistory(collection.history, {
		at = NOW - 50,
		kind = "Summit",
		item = legendary,
		variant = "DiamondFrost",
		serial = 42,
		duplicate = false,
		secret = false,
	})
	return HttpService:JSONDecode(HttpService:JSONEncode(PlayerData.Encode(data))) :: any
end

local function ownedCount(set: { [string]: boolean }): number
	local n = 0
	for _ in set do
		n += 1
	end
	return n
end

return function(test: TestKit.TestFn)
	test("versions par paires : 19 sans la courbe B, 20 avec ; constantes et cibles", function()
		Equal(PlayerData.COLLECTION_SCHEMA_VERSION, 19)
		Equal(PlayerData.CURVE_B_SCHEMA_VERSION, 20)
		Equal(PlayerData.LEGACY_SCHEMA_VERSION, 17)
		Equal(
			PlayerData.CURRENT_SCHEMA_VERSION,
			if RenownRules.Enabled then 24 else 23,
			"version courante selon la bascule de la courbe B"
		)
		True(Renown.IsCurveB(18) and Renown.IsCurveB(20), "18 et 20 portent la courbe B")
		True(not Renown.IsCurveB(17) and not Renown.IsCurveB(19), "17 et 19 n'ont pas la courbe B")
		Equal(RenownRules.MaxCentsFor(19), RenownRules.LegacyMaxCents)
		Equal(RenownRules.MaxCentsFor(20), RenownRules.MaxCentsFor(18))
		local fresh = PlayerData.Default(NOW)
		Equal(fresh.schemaVersion, PlayerData.CURRENT_SCHEMA_VERSION)
		local encoded = PlayerData.Encode(fresh) :: any
		Equal(encoded.collection.n, #Catalog.Order, "longueur de l'ordre figé écrite (M2)")
		Equal(encoded.collection.hi, "", "historique vide : chaîne vide")
	end)

	test("M1 (a) : un serveur d'avant la v19 (cible 17 ou 18) refuse un profil v19 ou v20 : NewerVersion", function()
		local record19 = fullCollectionRecord()
		record19.schemaVersion = 19
		for _, older in { 17, 18 } do
			local data, err = PlayerData.MigrateTo(PlayerData.DeepCopy(record19), NOW, older)
			Nil(data, `cible {older} : aucun profil`)
			Equal(err, "NewerVersion", `v19 lu par un serveur v{older}`)
		end
		local v20 = PlayerData.MigrateTo(PlayerData.DeepCopy(record19), NOW, 20)
		assert(v20, "v19 -> v20 attendu")
		-- QA security-chests-v19 m9 (a) : 19 -> 20 garde toute la collection (objets, étoiles, givrés, diamants, historique).
		local before19 = PlayerData.MigrateTo(PlayerData.DeepCopy(record19), NOW, 19)
		assert(before19, "v19 relu")
		Equal(ownedCount(v20.collection.owned), ownedCount(before19.collection.owned), "objets gardés en 19 -> 20")
		for id in before19.collection.owned do
			True(v20.collection.owned[id], `{id} gardé en 19 -> 20`)
			Equal(v20.collection.stars[id], before19.collection.stars[id], `{id} : étoiles`)
			Equal(v20.collection.frost[id], before19.collection.frost[id], `{id} : givré`)
			Equal(v20.collection.diamonds[id], before19.collection.diamonds[id], `{id} : diamant et numéro`)
		end
		Equal(#v20.collection.history, #before19.collection.history, "historique gardé en 19 -> 20")
		local record20 = HttpService:JSONDecode(HttpService:JSONEncode(PlayerData.Encode(v20))) :: any
		Equal(record20.schemaVersion, 20)
		for _, older in { 17, 18, 19 } do
			local data, err = PlayerData.MigrateTo(PlayerData.DeepCopy(record20), NOW, older)
			Nil(data)
			Equal(err, "NewerVersion", `v20 lu par une cible v{older}`)
		end
		-- Un profil v18 (courbe B d'avant la v19) n'est jamais lu par une cible sans courbe B.
		local v18 = PlayerData.MigrateTo(nil, NOW, 18)
		assert(v18, "profil v18 neuf")
		local _, err18 = PlayerData.MigrateTo(PlayerData.Encode(v18), NOW, 19)
		Equal(err18, "NewerVersion", "v18 lu en v19")
	end)

	test("M1 (b, c) : v17 et v18 avec une collection complète passent en v19 / v20 sans perte", function()
		local record = fullCollectionRecord()
		local expected = PlayerData.Migrate(PlayerData.DeepCopy(record), NOW)
		assert(expected, "profil courant relu")
		-- (c) v17 : même collection (bits v6) ; l'ancienne liste `o` d'un profil v8 est aussi relue (CollectionSave.spec).
		local v17 = PlayerData.DeepCopy(record)
		v17.schemaVersion = 17
		v17.collection.n = nil
		v17.collection.hi = nil
		local migrated, err, dropped, corrections, from = PlayerData.MigrateTo(v17, NOW, 19)
		Nil(err)
		assert(migrated, "v17 -> v19")
		Equal(from, 17)
		Equal(dropped, 0)
		Equal(#corrections, 0, "aucune correction")
		Equal(migrated.schemaVersion, 19)
		Equal(ownedCount(migrated.collection.owned), ownedCount(expected.collection.owned), "objets gardés")
		for id in expected.collection.owned do
			True(migrated.collection.owned[id], `{id} gardé`)
		end
		for id, serial in expected.collection.diamonds do
			Equal(migrated.collection.diamonds[id], serial, `diamant {id} et son numéro gardés`)
		end
		Equal(#migrated.collection.history, 0, "historique absent : liste vide")
		Equal(migrated.cents, 123_456, "argent inchangé (aucune conversion sans la courbe B)")
		-- Idempotence : un v19 réétiqueté v17 garde tout (pas de remise à zéro).
		local relabeled = PlayerData.DeepCopy(record)
		relabeled.schemaVersion = 17
		local again, againErr = PlayerData.MigrateTo(relabeled, NOW, 19)
		Nil(againErr)
		assert(again)
		Equal(#again.collection.history, 1, "historique gardé")
		-- v17 -> v20 : 17 -> 19 -> 20, argent converti une fois, copie avec la version d'avant (19).
		local curveB, curveErr = PlayerData.MigrateTo(PlayerData.DeepCopy(v17), NOW, 20)
		Nil(curveErr)
		assert(curveB, "v17 -> v20")
		Equal(curveB.schemaVersion, 20)
		local rn = curveB.rn
		assert(rn and rn.backup, "copie rn.b")
		Equal(rn.backup.version, 19, "restauration vers v19")
		Equal(rn.backup.cents, 123_456)
		for id in expected.collection.owned do
			True(curveB.collection.owned[id], `{id} gardé en v20`)
		end
		-- Restauration v20 -> v19 : argent d'origine, relisible par le jeu courant sans courbe B.
		local restored = RenownRules.Restore(PlayerData.Encode(curveB) :: any)
		assert(restored, "restauration")
		Equal(restored.schemaVersion, 19)
		Equal(restored.cents, 123_456)
		-- (b) v18 (courbe B d'avant la v19) -> v20 : rien n'est reconverti.
		local v18 = PlayerData.MigrateTo(PlayerData.DeepCopy(v17), NOW, 18)
		assert(v18, "v17 -> v18")
		local v18Record = PlayerData.Encode(v18) :: any
		local v20, v20Err, _, _, v20From = PlayerData.MigrateTo(PlayerData.DeepCopy(v18Record), NOW + 60, 20)
		Nil(v20Err)
		assert(v20, "v18 -> v20")
		Equal(v20From, 18)
		Equal(v20.cents, v18.cents, "solde v18 gardé (jamais converti deux fois)")
		assert(v20.rn and v20.rn.backup)
		Equal(v20.rn.backup.version, 17, "copie d'origine gardée")
		-- QA m11 : restaurer ce v20 (issu d'un v18) donne un v19 (collection protégée), jamais un v17.
		local restoredFrom18 = RenownRules.Restore(PlayerData.Encode(v20) :: any)
		assert(restoredFrom18, "restauration du v20 issu d'un v18")
		Equal(restoredFrom18.schemaVersion, 19, "version de la paire sans courbe B")
		-- Un v19 réétiqueté qui porte déjà `rn` : 19 -> 20 refusé (jamais × F deux fois).
		local bad = PlayerData.DeepCopy(v18Record)
		bad.schemaVersion = 19
		local none, badErr = PlayerData.MigrateTo(bad, NOW, 20)
		Nil(none)
		Equal(badErr, "MigrationFailed")
	end)

	test("M2 : ordre figé plus long que celui du serveur -> NewerVersion ; égal ou absent -> lu", function()
		local record = fullCollectionRecord()
		Equal(record.collection.n, #Catalog.Order)
		local longer = PlayerData.DeepCopy(record)
		longer.collection.n = #Catalog.Order + 2
		local data, err = PlayerData.Migrate(longer, NOW)
		Nil(data, "aucun profil : la collection ne serait jamais réécrite avec moins de places")
		Equal(err, "NewerVersion")
		True(CollectionSave.IsNewerOrder(longer.collection))
		True(not CollectionSave.IsNewerOrder(record.collection))
		True(CollectionSave.IsNewerOrder(record.collection, #Catalog.Order - 1), "serveur plus ancien simulé")
		local absent = PlayerData.DeepCopy(record)
		absent.collection.n = nil
		local ok, okErr = PlayerData.Migrate(absent, NOW)
		Nil(okErr)
		True(ok ~= nil, "n absent (profil d'avant la v19) : lu")
		local garbage = PlayerData.DeepCopy(record)
		garbage.collection.n = "x"
		Nil(select(2, PlayerData.Migrate(garbage, NOW)), "n illisible : ignoré")
	end)

	test("historique des coffres : 20 entrées au plus, aller-retour exact, entrées invalides écartées", function()
		local list: { CollectionSave.HistoryEntry } = {}
		for index = 1, CollectionSave.HistoryMax + 5 do
			list = CollectionSave.PushHistory(list, {
				at = NOW + index,
				kind = if index % 2 == 0 then "Pine" else "Glow",
				item = Catalog.Order[(index % #Catalog.Order) + 1],
				variant = if index % 7 == 0 then "DiamondFrost" elseif index % 3 == 0 then "Frost" else "Normal",
				serial = if index % 7 == 0 then index * 1_001 else 0, -- QA m9 (b) : numéros et secrets relus
				duplicate = index % 4 == 0,
				secret = index % 5 == 0,
			})
		end
		Equal(#list, CollectionSave.HistoryMax, "la plus ancienne sort")
		Equal(list[1].at, NOW + 6, "les 5 plus anciennes sont sorties")
		local data = PlayerData.Default(NOW)
		data.collection.history = list
		local encoded = PlayerData.Encode(data)
		local reread, err, _, corrections = PlayerData.Migrate(PlayerData.DeepCopy(encoded), NOW)
		Nil(err)
		assert(reread)
		Equal(#corrections, 0)
		Equal(#reread.collection.history, CollectionSave.HistoryMax)
		for index, entry in list do
			local back = reread.collection.history[index]
			Equal(back.at, entry.at)
			Equal(back.kind, entry.kind)
			Equal(back.item, entry.item)
			Equal(back.variant, entry.variant)
			Equal(back.duplicate, entry.duplicate)
			Equal(back.serial, entry.serial, `entrée {index} : numéro de série`)
			Equal(back.secret, entry.secret, `entrée {index} : objet secret`)
		end
		True(#Chest.ChestKindList <= 2 ^ CollectionSave.Limits.HistoryKindBits, "QA m7 : genres codables")
		-- Décodage défensif : chaîne hors alphabet -> rien, compté.
		local tally = { count = 0 }
		Equal(#CollectionSave.DecodeHistory("!!", tally), 0)
		Equal(tally.count, 1)
		-- Taille au plein : 20 × 74 bits.
		local hi = (encoded :: any).collection.hi
		True(#hi <= math.ceil(CollectionSave.HistoryMax * CollectionSave.Limits.HistoryBits / 6), `{#hi} caractères`)
	end)

	test("m7 : le codage applique les plafonds du décodage (hors ordre, diamants), surplus compté", function()
		local collection: { [string]: any } = { owned = {}, diamonds = {} }
		for index = 1, Limits.SchemaMaxCollectionOverflow + 3 do
			collection.owned[`Zz{index}`] = true
		end
		local count = 0
		for _, id in Catalog.Order do
			if count >= Limits.SchemaMaxDiamonds + 2 then
				break
			end
			collection.owned[id] = true
			collection.diamonds[id] = 7
			count += 1
		end
		Equal(CollectionSave.EncodeDropped(collection), 3 + math.max(0, count - Limits.SchemaMaxDiamonds))
		local compact = CollectionSave.Encode(collection)
		Equal(#compact.o, Limits.SchemaMaxCollectionOverflow, "liste hors ordre bornée")
		True(
			#compact.dm <= math.ceil(Limits.SchemaMaxDiamonds * CollectionSave.Limits.DiamondChars),
			"diamants bornés"
		)
	end)

	test("RunMigrations : une étape peut sauter une version, jamais reculer ni dépasser la cible", function()
		local jump = {
			[1] = function(d: { [string]: any }): { [string]: any }
				local out = table.clone(d)
				out.schemaVersion = 3
				return out
			end,
		}
		local ok = PlayerData.RunMigrations({ schemaVersion = 1 }, jump, 3)
		assert(ok, "1 -> 3 accepté")
		Equal(ok.schemaVersion, 3)
		local _, past = PlayerData.RunMigrations({ schemaVersion = 1 }, jump, 2)
		Equal(past, "MigrationFailed", "au-delà de la cible : refusé")
		local back = {
			[1] = function(d: { [string]: any }): { [string]: any }
				return d
			end,
		}
		local _, stuck = PlayerData.RunMigrations({ schemaVersion = 1 }, back, 2)
		Equal(stuck, "MigrationFailed", "version inchangée : refusé")
	end)
end
