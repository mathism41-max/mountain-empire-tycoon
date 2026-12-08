--!strict
-- V1Chest.spec : tests du lot V1-3 bis (DEC-066 point 4, CONTENU_V1 §3.4) : chocolat d'Émile (boost Vitesse x2 de 5 min, une fois par jour UTC, jour écrit dans les bits 21-36 de `v1` sans toucher aux plaques ni aux sites), présence dans la cabane (zone cylindrique), refus de rangement du coffre (cabane finie, décoration, 20 places) et survie du coffre à la sauvegarde (le champ `chalet.stored` n'est gardé que si `chalet.ownedAt` > 0, d'où l'horodatage posé au 1er rangement). Propriétaire : lead-luau-developer.
-- Règles PURES (Utilities/V1Rules, V1Save, Types/PlayerData) : aucun service. Les services (TreehouseService, ConstructionService.DetachDecor /
-- PlaceStoredDecor, BoostService.GrantFree) se vérifient en Play (MET_Debug Chest, ChestStore, ChestRestore, Chocolate).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Buildings = require(Shared.Config.Buildings)
local EconomyAlpha = require(Shared.Config.EconomyAlpha)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local Limits = require(Shared.Config.Limits)
local PlayerData = require(Shared.Types.PlayerData)
local V1Look = require(Shared.Config.V1Look)
local V1Rules = require(Shared.Utilities.V1Rules)
local V1Save = require(Shared.Utilities.V1Save)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local TODAY = V1Rules.UtcDay(NOW)

local function withPlates(v1: number, plates: { string }): number
	for _, plate in plates do
		v1 = V1Rules.WithPlate(v1, plate :: any)
	end
	return v1
end

local CABIN = withPlates(0, { "Treehouse1", "Treehouse2" })
local HALF_CABIN = withPlates(0, { "Treehouse1" })

return function(test: TestKit.TestFn)
	-- ===== Config =====

	test("Config : chocolat de 5 min, Vitesse x2 gratuite, coffre de 20 places, zone de la cabane", function()
		Equal(EconomyAlpha.V1.Treehouse.ChocolateBoostSeconds, 300)
		Equal(EconomyProgression.Boosts.Speed.Multiplier, 2)
		True(EconomyProgression.Boosts.Speed.MaxRemainingSeconds >= 300, "le chocolat tient sous le plafond des boosts")
		Equal(Limits.Alpha.MaxStoredDecor, 20)
		True(Limits.Alpha.MaxStoredDecor <= Limits.SchemaMaxStoredDecor)
		local cabin = V1Look.Cabin
		True(cabin.ChocolateRadiusStuds > 0 and cabin.PollSeconds > 0)
		True(
			cabin.ChocolateMinHeight < cabin.ChocolateMaxHeight,
			"zone de la plateforme (11 studs) et de la cabane (jusqu'à 25)"
		)
		True(cabin.ChocolateMinHeight <= 11 and cabin.ChocolateMaxHeight >= 25)
	end)

	-- ===== Chocolat d'Émile : une fois par jour UTC =====

	test("chocolat : jamais sans la cabane finie, une fois par jour, retour le lendemain", function()
		Equal(V1Rules.ChocolateReady(0, TODAY), false, "pas de cabane")
		Equal(V1Rules.ChocolateReady(HALF_CABIN, TODAY), false, "cabane à moitié")
		True(V1Rules.ChocolateReady(CABIN, TODAY), "cabane finie, jamais reçu (jour 0)")
		local taken = V1Rules.WithChocolateDay(CABIN, TODAY)
		Equal(V1Rules.ChocolateReady(taken, TODAY), false, "déjà reçu aujourd'hui")
		True(V1Rules.ChocolateReady(taken, TODAY + 1), "le lendemain")
		True(V1Rules.ChocolateReady(taken, TODAY - 1), "horloge qui recule : jour différent, rendu une fois")
		Equal(V1Rules.WithChocolateDay(taken, 0), CABIN, "remise à zéro (MET_Debug)")
		Equal(V1Rules.UtcDay(0), 0)
		Equal(V1Rules.UtcDay(86_399), 0)
		Equal(V1Rules.UtcDay(86_400), 1, "minuit UTC")
	end)

	test("v1 : le jour du chocolat n'abîme ni les plaques ni les sites ni l'apparition", function()
		local chosen = V1Rules.WithSpawnTreehouse(CABIN, true)
		local siteB = V1Rules.WithSite(chosen, "School", 2)
		local taken = V1Rules.WithChocolateDay(siteB, TODAY)
		local state = V1Save.Decode(taken)
		Equal(state.chocolateDay, TODAY)
		Equal(state.plates, V1Save.Decode(siteB).plates)
		True(state.schoolSiteB and state.spawnTreehouse)
		Equal(taken - siteB, TODAY * 2 ^ 21, "bits 21 et suivants")
		-- Les autres écritures de `v1` gardent le jour (Decode / Encode complets).
		local later = V1Rules.WithPlate(taken, "School1")
		Equal(V1Save.Decode(later).chocolateDay, TODAY)
		Equal(V1Save.Decode(V1Rules.WithoutPlate(later, "School1")).chocolateDay, TODAY)
		Equal(V1Save.Decode(V1Rules.WithSpawnTreehouse(later, false)).chocolateDay, TODAY)
		Equal(V1Save.Decode(V1Rules.WithSite(later, "AltBar", 3)).chocolateDay, TODAY)
		Equal(V1Rules.SpawnTreehouse(V1Rules.WithSpawnTreehouse(taken, true)), true)
	end)

	test("v1 : jour hors format refusé (valeur inchangée), format à 37 bits", function()
		Equal(V1Save.V1Max, 2 ^ 37 - 1)
		Equal(V1Save.ChocolateDayMax, 65_535)
		Equal(V1Rules.WithChocolateDay(CABIN, -1), CABIN)
		Equal(V1Rules.WithChocolateDay(CABIN, 65_536), CABIN)
		Equal(V1Rules.WithChocolateDay(CABIN, 0.5), CABIN)
		Equal(V1Rules.WithChocolateDay(CABIN, 0 / 0), CABIN)
		Equal(V1Save.Decode(V1Rules.WithChocolateDay(CABIN, 65_535)).chocolateDay, 65_535)
		Equal(V1Save.Decode(V1Save.V1Max).chocolateDay, 65_535)
		-- Un ancien profil (v1 sur 21 bits) se lit tel quel : jour 0.
		Equal(V1Save.Decode(CABIN + 2 ^ 20).chocolateDay, 0)
	end)

	test("v1 : assainissement du jour (conservé), bits au-delà du format écartés", function()
		local taken = V1Rules.WithChocolateDay(CABIN, TODAY)
		local kept, issues = V1Save.Sanitize(taken)
		Equal(kept, taken)
		Equal(#issues, 0, "jour plausible : aucune correction")
		local wide, wideIssues = V1Save.Sanitize(2 ^ 37 + 1)
		Equal(wide, 1, "bits 37 et plus écartés, plaque gardée")
		Equal(wideIssues[1], "bits")
		-- Jour sans la cabane : gardé (le jour ne dépend que de l'horloge), jamais un « achat » retiré.
		local lone, loneIssues = V1Save.Sanitize(TODAY * 2 ^ 21)
		Equal(lone, TODAY * 2 ^ 21)
		Equal(#loneIssues, 0)
		Equal(V1Rules.ChocolateReady(lone, TODAY + 1), false, "sans cabane finie : jamais de chocolat")
	end)

	-- ===== Présence dans la cabane =====

	test("zone de la cabane : cylindre autour du pivot, plateforme comprise, pas au pied des sapins", function()
		local cabin = V1Look.Cabin
		local function inside(x: number, y: number, z: number): boolean
			return V1Rules.InCabinZone(
				Vector3.new(x, y, z),
				cabin.ChocolateRadiusStuds,
				cabin.ChocolateMinHeight,
				cabin.ChocolateMaxHeight
			)
		end
		True(inside(0, 11 + 3, 0), "debout sur la plateforme (11 studs + hanches)")
		True(inside(6, 14, -6), "dans l'angle de la plateforme")
		True(inside(0, 20, 3), "dans la cabane")
		Equal(inside(0, 3, 0), false, "au sol, sous la plateforme")
		Equal(inside(0, 14, 40), false, "loin de la cabane")
		Equal(inside(0, 200, 0), false, "très haut")
		Equal(inside(cabin.ChocolateRadiusStuds + 1, 14, 0), false, "juste hors du rayon")
		Equal(inside(0 / 0, 14, 0), false, "NaN jamais accepté")
	end)

	-- ===== Coffre de rangement =====

	test("coffre : refus dans l'ordre (cabane finie, décoration, 20 places)", function()
		local capacity = Limits.Alpha.MaxStoredDecor
		Nil(V1Rules.StoreRefusal(CABIN, true, 0, capacity))
		Nil(V1Rules.StoreRefusal(CABIN, true, capacity - 1, capacity), "la 20e place")
		Equal(V1Rules.StoreRefusal(CABIN, true, capacity, capacity), "Cap", "la 21e est refusée")
		Equal(V1Rules.StoreRefusal(HALF_CABIN, true, 0, capacity), "Locked", "cabane à moitié")
		Equal(V1Rules.StoreRefusal(0, true, 0, capacity), "Locked")
		Equal(V1Rules.StoreRefusal(CABIN, false, 0, capacity), "Invalid", "pas une décoration")
		Equal(V1Rules.StoreRefusal(0, false, capacity, capacity), "Locked", "la cabane d'abord")
	end)

	test("coffre : seules les décorations du catalogue se rangent (catégorie Decor)", function()
		local decor, other = 0, 0
		for kind, spec in Buildings.Specs do
			if spec.category == "Decor" then
				decor += 1
				Equal(spec.placement, "Decor", `{kind} : décoration posée librement`)
			else
				other += 1
			end
		end
		True(decor >= 1, "le catalogue a des décorations")
		True(other >= 1, "et des bâtiments, services, repères qui restent refusés")
	end)

	-- ===== Sauvegarde =====

	local function profileWith(chalet: any, v1: number): PlayerData.PlayerData
		local data = PlayerData.Default(NOW - 100)
		data.startingBalanceGranted = true
		data.v1 = v1
		data.chalet = chalet
		return data
	end

	local function reload(data: PlayerData.PlayerData): PlayerData.PlayerData
		local encoded = PlayerData.Encode(data)
		local loaded, err = PlayerData.Migrate(PlayerData.DeepCopy(encoded), NOW)
		Nil(err)
		assert(loaded, "profil attendu")
		return loaded
	end

	local STORED = {
		{ kind = "Bench", paid = 1_500, gifted = false, variant = "", colors = { 1, 0, 2 } },
		{ kind = "Bench", paid = 0, gifted = true, variant = "", colors = { 0, 0, 0 } },
	}

	test("sauvegarde : coffre gardé quand la cabane est possédée (ownedAt posé au 1er rangement)", function()
		local data = profileWith(
			{ ownedAt = NOW - 5, paid = 0, spawn = "Base", nextId = 1, items = {}, stored = table.clone(STORED) },
			V1Rules.WithChocolateDay(CABIN, TODAY)
		)
		local loaded = reload(data)
		Equal(#loaded.chalet.stored, 2)
		Equal(loaded.chalet.stored[1].paid, 1_500, "prix payé gardé")
		Equal(loaded.chalet.stored[1].colors[3], 2, "couleurs gardées")
		Equal(loaded.chalet.stored[2].gifted, true, "décoration offerte : toujours remboursée 0 €")
		Equal(loaded.chalet.spawn, "Base", "le coffre ne change pas l'apparition")
		Equal(loaded.v1, data.v1, "jour du chocolat conservé")
		Equal(V1Save.Decode(loaded.v1).chocolateDay, TODAY)
	end)

	test("sauvegarde : sans ownedAt le coffre est écarté au chargement (garde-fou documenté)", function()
		local data = profileWith(
			{ ownedAt = 0, paid = 0, spawn = "Base", nextId = 1, items = {}, stored = table.clone(STORED) },
			CABIN
		)
		Equal(#reload(data).chalet.stored, 0, "TreehouseService pose ownedAt au 1er rangement pour l'éviter")
	end)

	test("sauvegarde : 20 décorations rangées, aller-retour exact", function()
		local stored = {}
		for index = 1, Limits.Alpha.MaxStoredDecor do
			table.insert(
				stored,
				{ kind = "Bench", paid = index * 100, gifted = index % 2 == 0, variant = "", colors = { 0, 1, 2 } }
			)
		end
		local data =
			profileWith({ ownedAt = NOW, paid = 0, spawn = "Base", nextId = 1, items = {}, stored = stored }, CABIN)
		local loaded = reload(data)
		Equal(#loaded.chalet.stored, Limits.Alpha.MaxStoredDecor)
		Equal(loaded.chalet.stored[20].paid, 2_000)
		Equal(loaded.chalet.stored[3].gifted, false)
		Equal(loaded.chalet.stored[4].gifted, true)
	end)

	-- ===== M2 (relecture sécurité V1) : apparence gardée au rangement et à la repose =====

	test("M2 : rangement, la variante de l'objet part dans le coffre et quitte collection.applied", function()
		local applied = {
			{ objectId = 4, variant = "LampLantern" },
			{ objectId = 9, variant = "BenchCarved" },
		}
		local variant, rest = V1Rules.TakeVariant(applied, 9)
		Equal(variant, "BenchCarved")
		Equal(#rest, 1, "l'objet rangé n'a plus d'entrée orpheline")
		Equal(rest[1].objectId, 4)
		Equal(#applied, 2, "liste d'origine intacte (copie)")
		local none, same = V1Rules.TakeVariant(applied, 12)
		Equal(none, "", "objet sans variante : apparence d'origine")
		Equal(#same, 2)
	end)

	test("M2 : repose, la variante possédée revient au NOUVEL identifiant, jamais de gain", function()
		local owned = { BenchCarved = true }
		local applied = { { objectId = 4, variant = "LampLantern" } }
		local given = V1Rules.GiveVariant(applied, 31, "BenchCarved", owned, Limits.SchemaMaxApplied)
		Equal(#given, 2)
		Equal(given[2].objectId, 31)
		Equal(given[2].variant, "BenchCarved")
		Equal(#applied, 1, "liste d'origine intacte (copie)")
		Equal(#V1Rules.GiveVariant(applied, 31, "", owned, 60), 1, "variante vide : rien")
		Equal(#V1Rules.GiveVariant(applied, 31, "Forged", owned, 60), 1, "variante non possédée : rien")
		Equal(#V1Rules.GiveVariant(applied, 4, "BenchCarved", owned, 60), 1, "objet déjà habillé : rien")
		Equal(#V1Rules.GiveVariant(applied, 31, "BenchCarved", owned, 1), 1, "plafond atteint : rien")
	end)

	test("M2 : aller-retour complet coffre -> sauvegarde -> repose (couleurs de palette et variante)", function()
		-- Rangement : l'objet #9 peint (Paint 9 3 0 8) et habillé de BenchCarved.
		local variant, rest = V1Rules.TakeVariant({ { objectId = 9, variant = "BenchCarved" } }, 9)
		local data = profileWith({
			ownedAt = NOW,
			paid = 0,
			spawn = "Base",
			nextId = 1,
			items = {},
			stored = { { kind = "Bench", paid = 1_500, gifted = false, variant = variant, colors = { 3, 0, 8 } } },
		}, CABIN)
		data.collection = { owned = { BenchCarved = true }, applied = rest, chests = 0, shards = 0, coopDay = 0 }
		local loaded = reload(data)
		local entry = loaded.chalet.stored[1]
		assert(entry, "entrée du coffre attendue")
		Equal(entry.variant, "BenchCarved", "variante gardée dans le coffre après sauvegarde")
		Equal(table.concat(entry.colors, ","), "3,0,8", "couleurs de palette gardées après sauvegarde")
		Equal(#loaded.collection.applied, 0)
		-- Repose sous le nouvel identifiant #31 (ConstructionService.PlaceStoredDecor recopie `colors`).
		local after = V1Rules.GiveVariant(loaded.collection.applied, 31, entry.variant, loaded.collection.owned, 60)
		Equal(#after, 1)
		Equal(after[1].objectId, 31)
		Equal(after[1].variant, "BenchCarved")
	end)
end
