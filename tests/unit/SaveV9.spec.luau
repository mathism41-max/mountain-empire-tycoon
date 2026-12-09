--!strict
-- SaveV9.spec : tests du schéma de sauvegarde v9 (refonte B2) : profil neuf (Réveil), migration v8 -> v9 des profils _DEV (construction par emplacements, Léa déjà embauchée, aucune XP rétroactive), garde contre la re-migration, aller-retour des 6 champs de la refonte, assainissement prudent. Propriétaire : lead-luau-developer.
-- Références : DEC-047, Utilities/RefonteSave, Types/PlayerData, docs/TechnicalArchitecture.md §8 novodecies.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local RefonteSave = require(ReplicatedStorage.Shared.Utilities.RefonteSave)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000

-- Un v9 encodé, réétiqueté v8 et privé de ses champs v9 : forme d'un vrai profil v8.
local function v8Record(): { [string]: any }
	local record = PlayerData.Encode(PlayerData.Default(NOW - 100)) :: any
	record.schemaVersion = 8
	for _, field in RefonteSave.V9Fields do
		record[field] = nil
	end
	record.gc = nil -- champ v11 (grand chalet)
	record.vg = nil -- champ v12 (village)
	record.v1 = nil -- champ v13 (V1)
	record.vl = nil -- champ v14 (lotissements)
	record.vn = nil -- champ v15 (niveaux des commerces du village)
	record.chestPity, record.chestStock, record.shop, record.quests, record.races, record.legends =
		nil, nil, nil, nil, nil, nil -- champs v16 (lot G1, DEC-089)
	record.ac = nil -- champ v17 (chalets 2 et 3, DEC-092)
	return record
end

return function(test: TestKit.TestFn)
	test("schéma v9 : version 9, profil neuf au Réveil, niveau 1, personne d'embauché, cadeau prêt", function()
		Equal(PlayerData.CURRENT_SCHEMA_VERSION, 17)
		local data = PlayerData.Default(NOW)
		Equal(data.onboarding.phase, "Awakening")
		Equal(data.onboarding.servedByHand, 0)
		Equal(next(data.crew), nil, "aucun employé")
		Equal(data.progress.level, 1)
		Equal(data.progress.xp, 0)
		Equal(data.daily.lastAt, 0, "cadeau du jour 1 prêt")
		Equal(data.daily.nextDay, 1)
	end)

	test("migration v8 -> v9 : construction par emplacements, Léa embauchée, aucune XP rétroactive", function()
		local data, err, _, _, migratedFrom = PlayerData.Migrate(v8Record(), NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(migratedFrom, 8)
		Equal(data.schemaVersion, 17)
		Equal(data.onboarding.phase, "FreeBuild")
		local lea = data.crew.Tickets
		assert(lea, "Léa attendue")
		True(lea.hired, "Léa embauchée")
		Equal(lea.paid, 0, "embauche offerte, rien à rembourser")
		Equal(data.progress.level, 1)
		Equal(data.progress.xpTotal, 0, "aucune XP rétroactive")
		Equal(next(data.progress.records.copies), nil, "records alignés au chargement par le serveur")
	end)

	test("garde contre la re-migration : un v9 réétiqueté v8 est REFUSÉ", function()
		for _, field in RefonteSave.V9Fields do
			local record = v8Record()
			record[field] = {}
			local data, err = PlayerData.Migrate(record, NOW)
			Nil(data, `aucun profil (champ {field})`)
			Equal(err, "MigrationFailed", `champ v9 {field} dans un v8`)
		end
	end)

	test("aller-retour v9 : les 6 champs de la refonte identiques après reconnexion", function()
		local original = PlayerData.Default(NOW - 100)
		original.onboarding =
			{ phase = "Awakening", pads = { OpenSlope = NOW - 50, Welcome1 = NOW - 40 }, servedByHand = 7 }
		original.crew = { Tickets = { hired = true, paid = 3000, traits = { Speed = 2, Kindness = 1, Extra = 1 } } }
		original.upgrades = { o3 = { Poles = 2, Motor = 1 }, WelcomeSign = { Ads = 3 } }
		original.progress = {
			level = 7,
			xp = 12,
			xpTotal = 900,
			pointsBonus = 1,
			skills = { ACC_01 = 1, ACC_02 = 1 },
			mastery = {},
			records = {
				copies = { TBar = 1, Rental = 1 },
				steps = { ["TBar#1/Poles"] = 2 },
				levels = {},
				beauty = { Base = 30 },
				revenue = 2,
			},
		}
		original.boosts = {
			stock = { Party = 2, Speed = 1 },
			partyEndsAt = NOW + 60,
			speedEndsAt = 0,
			partyDay = 20833,
			partyUsedToday = 180,
			freePartyDay = 0,
		}
		original.daily =
			{ nextDay = 3, cycle = 1, streak = 9, lastAt = NOW - 3600, refCentsPerMin = 450, decorsOwed = {} }
		local encoded = PlayerData.Encode(original)
		local data, err, _, corrections, migratedFrom = PlayerData.Migrate(PlayerData.DeepCopy(encoded), NOW)
		Nil(err)
		assert(data, "profil attendu")
		Nil(migratedFrom, "aucune migration pour un profil à jour")
		Equal(#corrections, 0, "aucune correction")
		Equal(data.onboarding.pads.Welcome1, NOW - 40)
		Equal(data.onboarding.servedByHand, 7)
		Equal(data.crew.Tickets.traits.Speed, 2)
		Equal(data.upgrades.o3.Poles, 2)
		Equal(data.upgrades.WelcomeSign.Ads, 3)
		Equal(data.progress.level, 7)
		Equal(data.progress.skills.ACC_02, 1)
		Equal(data.progress.records.steps["TBar#1/Poles"], 2)
		Equal(data.progress.records.revenue, 2)
		Equal(data.boosts.stock.Party, 2)
		Equal(data.boosts.partyUsedToday, 180)
		Equal(data.daily.streak, 9)
		Equal(data.daily.refCentsPerMin, 450)
	end)

	test("assainissement : valeurs absurdes bornées ou écartées (jamais de gain)", function()
		local record = PlayerData.Encode(PlayerData.Default(NOW)) :: any
		record.onboarding = "cassé"
		record.progress = { lv = -4, xp = 0 / 0, xt = "x", pb = 1e12, sk = { "ACC_01", 42, "pas un id !" } }
		record.boosts = { st = { Party = -3, Speed = 1e9 } }
		local data, err = PlayerData.Migrate(record, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(data.onboarding.phase, "Awakening", "onboarding illisible -> défaut")
		True(data.progress.level >= 1, "niveau >= 1")
		Equal(data.progress.xp, data.progress.xp, "XP non NaN")
		True((data.boosts.stock.Party or 0) >= 0, "stock jamais négatif")
		True((data.boosts.stock.Speed or 0) < 1e9, "stock borné")
		Nil(data.progress.skills["pas un id !"], "identifiant invalide écarté")
	end)
end
