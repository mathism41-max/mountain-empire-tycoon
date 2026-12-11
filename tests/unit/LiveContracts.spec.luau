--!strict
-- LiveContracts.spec : contrats du lot G1 (DEC-089 à DEC-091, docs/gemini/PLAN_INTEGRATION_V2.md, docs/design/ECONOMIE_BOUTIQUE_V2.md) : drapeaux Config/Features éteints, drapeau effectif (Utilities/LiveChecks : Config provisoire refusée, chances à 10 000, pitié ordonnée, raretés de Config/Rarities, vitrine, album sans argent, quêtes socle, quêtes du jour sans argent), raretés tirées de la Config (7, DEC-091), catalogue des Remotes (débit, R3, validateurs Utilities/LiveRequests), raisons d'argent (Chest, Shop, Quest, Vip, Race), champs v16 (Utilities/LiveSave : aller-retour, assainissement prudent, album des légendes) et migration v15 -> v16 (garde contre la re-migration), 26 événements de quêtes. Propriétaire : lead-luau-developer.
-- Les services (ChestService, ShopService, QuestService, RaceService, LegendService, LeaderboardService) n'existent pas
-- encore (lots G3 à G7) ; PlayEvents (point d'entrée des événements) se vérifie en Play (MET_Debug "PlayEvents").

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Alpha = require(ReplicatedStorage.Shared.Types.Alpha)
local AlphaRequests = require(ReplicatedStorage.Shared.Utilities.AlphaRequests)
local Chest = require(ReplicatedStorage.Shared.Types.Chest)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop)
local EconomyTypes = require(ReplicatedStorage.Shared.Types.Economy)
local Features = require(ReplicatedStorage.Shared.Config.Features)
local LiveChecks = require(ReplicatedStorage.Shared.Utilities.LiveChecks)
local LiveRequests = require(ReplicatedStorage.Shared.Utilities.LiveRequests)
local LiveSave = require(ReplicatedStorage.Shared.Utilities.LiveSave)
local Movement = require(ReplicatedStorage.Shared.Config.Movement)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local Quest = require(ReplicatedStorage.Shared.Types.Quest)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local NAN = 0 / 0
local INF = math.huge
local SYSTEMS = { "Chests", "Shop", "Quests", "Legends", "Races" }
local LIVE_TO_SERVER = { "ChestBuy", "ChestOpenKind", "ShopBuy", "AlbumCollect", "QuestCollect", "RaceCancel" }

local function has(list: { string }, wanted: string): boolean
	for _, value in list do
		if value == wanted then
			return true
		end
	end
	return false
end

local function call(name: string, ...: any): boolean
	local ok, result = pcall(LiveRequests.Validators[name], ...)
	return ok and result == true
end

local function fieldsOf(corrections: { PlayerData.Correction }): { [string]: number }
	local out: { [string]: number } = {}
	for _, correction in corrections do
		out[correction.field] = (out[correction.field] or 0) + 1
	end
	return out
end

-- Copie modifiable (les Config sont gelées).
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

-- Config de la boutique V2 rendue utilisable : non provisoire, catalogue v6 réel (Config/Catalog).
local function validShop(): any
	local c = thaw(EconomyShop)
	c.Provisional = false
	return c
end

return function(test: TestKit.TestFn)
	-- ===== Drapeaux =====

	test(
		"drapeaux du lot G1 éteints ; drapeau effectif faux tant qu'une Config est provisoire ou incomplète",
		function()
			-- 2026-12-10 : coffres allumés pour la soirée de test du créateur (DEC-123 avancé) : seuls les autres restent éteints.
			Equal(Features.Chests, true, "Features.Chests (allumé le 2026-12-10)")
			Equal(LiveChecks.Enabled("Chests"), true, "Chests allumé (Config complète)")
			-- 2026-12-11 : quêtes du jour allumées (créateur, revue de la carte des 6 heures) : Config complète, coffres allumés.
			Equal(Features.Quests, true, "Features.Quests (allumé le 2026-12-11)")
			Equal(LiveChecks.Enabled("Quests"), true, "Quests allumé (Config complète)")
			for _, system in { "Shop", "Legends", "Leaderboards", "Races" } do
				Equal((Features :: any)[system], false, `Features.{system}`)
			end
			-- 2026-12-10 : EconomyShop.Provisional = false (prix définitifs des coffres, DEC-118/119). Un système n'est plus
			-- forcément provisoire : le drapeau effectif suit exactement la liste des problèmes ; les courses restent provisoires.
			for _, system in SYSTEMS do
				if system ~= "Chests" and system ~= "Quests" then
					Equal(LiveChecks.Enabled(system :: any), false, `{system} éteint`)
				end
			end
			-- Relecture QA m9 (2026-12-10) : attendu EXPLICITE par système (avant : `Enabled(s, true) == (#problems == 0)`,
			-- la définition même d'Enabled, donc toujours vrai).
			-- Coffres : prix définitifs (DEC-118/119), aucun problème : allumables tels quels.
			Equal(#LiveChecks.Problems("Chests"), 0, table.concat(LiveChecks.Problems("Chests"), " ; "))
			Equal(LiveChecks.Enabled("Chests", true), true, "Chests : allumable (Config complète)")
			-- Quêtes : coffres éteints -> repli (Fête) encore provisoire (EconomyShop.Quests.FallbackProvisional) : bloqué.
			-- 2026-12-10 : coffres allumés -> le repli provisoire (Fête) ne compte plus pour les quêtes.
			True(
				not has(LiveChecks.Problems("Quests"), "Provisional"),
				"Quests : coffres allumés, plus de repli provisoire"
			)
			-- Coffres allumés : le repli ne compte plus ; ni Quests.Provisional ni EconomyShop.Provisional.
			True(not has(LiveChecks.Quests(nil, nil, true), "Provisional"), "Quests avec coffres : plus provisoire")
			-- Courses : Config/Races.Provisional = true : bloqué.
			True(has(LiveChecks.Problems("Races"), "Provisional"), "Races : Provisional signalé")
			Equal(LiveChecks.Enabled("Races", true), false, "Races : pas allumable (provisoire)")
			-- Vitrine et légendes : Config non provisoires (EconomyShop, Legends).
			True(not has(LiveChecks.Problems("Shop"), "Provisional"), "Shop : plus provisoire")
			True(not has(LiveChecks.Problems("Legends"), "Provisional"), "Legends : plus provisoire")
			True(not has(LiveChecks.Problems("Chests"), "Provisional"), "Chests : prix définitifs, plus provisoire")
			Equal(LiveChecks.Enabled("Leaderboards"), false, "classements éteints")
			Equal(LiveChecks.Enabled("Leaderboards", true), true, "classements : réglages techniques seulement")
		end
	)

	-- ===== Raretés (DEC-091) =====

	test(
		"raretés : 7 entrées de Config/Rarities, dérivées dans Types/Alpha ; Limited hors coffres et hors vitrine",
		function()
			Equal(#Rarities.List, 7)
			Equal(#Alpha.RarityList, #Rarities.List)
			for index, spec in Rarities.List do
				Equal(Alpha.RarityList[index], spec.id, "même ordre de rang")
				True(Alpha.Rarities[spec.id] == true, spec.id)
				True(typeof(spec.color) == "Color3" and spec.name ~= "", `{spec.id} : couleur et nom`)
			end
			local last = Rarities.List[#Rarities.List]
			Equal(last.id, "Limited")
			Equal(last.inChests, false)
			Equal(last.inShop, false)
			Nil(Alpha.Rarities.Basic, "Basique fusionnée dans Commun")
			Nil(Alpha.Rarities.Celestial, "Céleste remplacée par Divine")
			Equal(Chest.ChestKindList[4], "Glow", "coffre de l'aurore")
		end
	)

	-- ===== Coffres =====

	test(
		"coffres : 4 genres, chances entières à 10 000, pitié ordonnée ; catalogue v6 complet (seul Provisional reste)",
		function()
			Equal(#EconomyShop.Chests, #Chest.ChestKindList)
			for index, spec in EconomyShop.Chests do
				Equal(spec.kind, Chest.ChestKindList[index], "ordre des genres")
				local total = 0
				for _, odds in spec.odds do
					total += odds
				end
				Equal(total, Chest.OddsTotal, `chances de {spec.kind}`)
			end
			Equal(LiveChecks.PityCount(), 7, "7 compteurs de pitié (§2.4)")
			for _, problem in LiveChecks.Chests() do
				Equal(problem, "Provisional", "seul problème restant")
			end
			Equal(#LiveChecks.Chests(validShop()), 0, "catalogue fourni : aucun problème")
		end
	)

	test(
		"coffres : Config incohérente refusée (total, rareté vide, pitié, éclats, rareté inconnue ou hors coffre)",
		function()
			local badTotal = validShop()
			badTotal.Chests[1].odds.Common -= 1
			True(#LiveChecks.Chests(badTotal) > 0, "total 9 999")
			local empty = validShop()
			local kept = {}
			for _, entry in empty.Items do
				if entry.rarity ~= "Epic" then
					table.insert(kept, entry)
				end
			end
			empty.Items = kept -- plus d'objet Épique
			True(#LiveChecks.Chests(empty) > 0, "Épique tirable sans objet")
			local order = validShop()
			order.Chests[2].pity = { { floor = "Legendary", nth = 10 }, { floor = "Epic", nth = 40 } }
			True(#LiveChecks.Chests(order) > 0, "pitié mal ordonnée")
			local shards = validShop()
			shards.CraftShards.Common = 5
			True(#LiveChecks.Chests(shards) > 0, "atelier pas plus cher qu'un doublon")
			local unknown = validShop()
			unknown.Chests[1].odds.Golden = 0
			True(#LiveChecks.Chests(unknown) > 0, "rareté inconnue")
			local limited = validShop()
			limited.Chests[1].odds.Common -= 1
			limited.Chests[1].odds.Limited = 1
			True(#LiveChecks.Chests(limited) > 0, "Limited ne sort jamais d'un coffre")
		end
	)

	test("boutique et album : vitrine sans Divine ni Limited, album sans argent, pages uniques", function()
		Equal(#LiveChecks.Shop(validShop()), 0)
		for _, albumPage in EconomyShop.Album do
			Nil((albumPage :: any).cents, "aucun argent dans l'album")
		end
		local divine = validShop()
		divine.Shop.Prices.Divine = 1
		True(#LiveChecks.Shop(divine) > 0, "Divine jamais en vitrine")
		local twice = validShop()
		table.insert(twice.Album, twice.Album[1])
		True(#LiveChecks.Shop(twice) > 0, "page en double")
	end)

	-- ===== Quêtes =====

	test("quêtes : 26 événements, 42 quêtes à 4 paliers, quêtes du jour sans argent (DEC-090)", function()
		Equal(#Quest.EventList, 26)
		Equal(#Quests.Catalog, 42)
		Equal(#Quests.TierSkiers, Quest.TierCount - 1)
		local daily, weekly = 0, 0
		for _, def in Quests.Catalog do
			True(Quest.Events[def.event] == true, `{def.id} : événement connu`)
			if def.cadence == "Daily" then
				daily += 1
			else
				weekly += 1
			end
		end
		Equal(daily, 27)
		Equal(weekly, 15)
		for _, problem in LiveChecks.Quests() do
			Equal(problem, "Provisional", `problème inattendu : {problem}`)
		end
		for _, reward in EconomyShop.Quests.Rewards.Daily do
			Equal(reward.refMinutes, 0, "quête du jour : aucun argent")
		end
		local paid = thaw(EconomyShop)
		paid.Provisional = false
		paid.Quests.Rewards.Daily.Easy.refMinutes = 1
		True(has(LiveChecks.Quests(nil, paid), "Daily/Easy : quête du jour sans argent (DEC-090)"))
		for event in Quest.Unsourced do
			True(Quest.Events[event] == true, `{event} : événement connu (source dans un lot suivant)`)
		end
	end)

	test("quêtes v2 (ECONOMIE_BOUTIQUE_V2 §4.3) : QH06 / QH12 avec 3 Fêtes en stock, QH02 en Difficile", function()
		True(Quest.Requirements.PartyStock3 == true, "condition PartyStock3 déclarée")
		local byId: { [string]: any } = {}
		for _, def in Quests.Catalog do
			byId[def.id] = def
		end
		Equal(byId.QH06.requires, "PartyStock3")
		Equal(byId.QH12.requires, "PartyStock3")
		Equal(byId.QH02.difficulty, "Hard")
		Equal(byId.QH02.requires, "Base")
		local targets = byId.QH02.targets
		Equal(targets[1], 1_200)
		Equal(targets[2], 1_400)
		Equal(targets[3], 2_450)
		Equal(targets[4], 3_850)
		-- Quêtes socle de la semaine au palier P1 (contrôle D3) : 2 par difficulté.
		local base: { [string]: number } = {}
		for _, def in Quests.Catalog do
			local p1 = if def.targets then def.targets[1] else (def.dynamicMinutes or 0)
			if def.cadence == "Weekly" and def.requires == "Base" and p1 > 0 then
				base[def.difficulty] = (base[def.difficulty] or 0) + 1
			end
		end
		Equal(base.Easy, 2)
		Equal(base.Medium, 2)
		Equal(base.Hard, 2)
	end)

	test("visiteurs et skis : primes par rareté, vitesse ×2 à pied gardée (DEC-090)", function()
		for _, problem in LiveChecks.Legends() do
			Equal(problem, "Provisional", `problème inattendu : {problem}`)
		end
		Equal(Movement.Skis.KeepEarlySpeedOnFoot, true)
		True(Movement.Skis.MaxSpeedSteep >= Movement.Skis.CruiseSpeed)
	end)

	-- ===== Remotes =====

	test("Remotes G1 : intentions débitées, noms R3, validateurs exacts ; 2 Remotes serveur -> client", function()
		for _, name in LIVE_TO_SERVER do
			local spec = Network.Remotes[name :: any]
			assert(spec, `Remote {name} au catalogue`)
			Equal(spec.direction, "ToServer")
			True(spec.rateLimit ~= nil, `{name} : débit`)
			Equal((Network.Names :: any)[name], name)
			Equal(AlphaRequests.IsForbiddenName(name), false, `{name} : nom R3`)
			True(LiveRequests.IsLiveRemote(name), `{name} : validateur`)
		end
		Equal(#LiveRequests.Names, #LIVE_TO_SERVER)
		for _, name in { "ShopShowcase", "LeaderboardUpdate" } do
			local spec = Network.Remotes[name :: any]
			assert(spec, `Remote {name} au catalogue`)
			Equal(spec.direction, "ToClient")
			Nil(spec.rateLimit)
		end
	end)

	test("Remotes G1 : arguments valides acceptés ; types, NaN, infini, bornes, nombre refusés", function()
		for _, kind in Chest.ChestKindList do
			True(call("ChestBuy", kind), `ChestBuy {kind}`)
			True(call("ChestOpenKind", kind), `ChestOpenKind {kind}`)
		end
		True(call("ShopBuy", 1))
		True(call("ShopBuy", 8))
		True(call("AlbumCollect", 30))
		True(call("QuestCollect", 6))
		True(call("RaceCancel"))
		for _, name in { "ChestBuy", "ChestOpenKind" } do
			for _, bad in { "Golden", "pine", "Aurora", 1, NAN, INF, true } do
				Equal(call(name, bad), false, `{name} {tostring(bad)}`)
			end
			Equal(call(name, "Pine", 50_000), false, `{name} : aucun prix du client`)
			Equal(call(name), false)
		end
		for _, name in { "ShopBuy", "AlbumCollect", "QuestCollect" } do
			for _, bad in { 0, -1, 1.5, NAN, INF, "1", "Rarete:Rare" } do
				Equal(call(name, bad), false, `{name} {tostring(bad)}`)
			end
			Equal(call(name, 1, 1), false, `{name} : un seul argument`)
			Equal(call(name), false, `{name} : argument absent`)
		end
		Equal(call("ShopBuy", 9), false)
		Equal(call("AlbumCollect", 31), false)
		Equal(call("QuestCollect", 7), false)
		Equal(call("RaceCancel", 1), false, "aucun temps du client")
		Equal(call("RaceCancel", nil), false, "nil explicite compté")
	end)

	-- ===== Argent =====

	test(
		"raisons d'argent G1 : Chest et Shop débits ; Quest, Vip, Race primes réservées ; pas de raison Album",
		function()
			for _, reason in { "Chest", "Shop" } do
				True(EconomyTypes.DebitReasons[reason] == true, `débit {reason}`)
			end
			for _, reason in { "Quest", "Vip", "Race" } do
				True(EconomyTypes.CreditReasons[reason] == true, `crédit {reason}`)
				True(EconomyRules.CountsAsBonus(reason :: any), `{reason} : prime`)
				True(EconomyRules.CountsAsEarned(reason :: any), `{reason} : gagné`)
				Equal(EconomyRules.IsPublicCreditReason(reason), false, `{reason} : payeur réservé`)
			end
			Nil(EconomyTypes.CreditReasons.Album, "l'album ne verse jamais d'argent")
			Equal(EconomyRules.CountsAsBonus("Customer"), false)
			Equal(EconomyRules.CountsAsEarned("Refund"), false, "remboursement technique : ni recette ni prime")
		end
	)

	-- ===== Sauvegarde v16 =====

	test("LiveSave : défauts, aller-retour JSON sans correction, HasAnyField", function()
		local defaults = LiveSave.Defaults()
		Equal(#defaults.chestPity, LiveChecks.PityCount())
		Equal(#defaults.chestStock, #Chest.StockKinds)
		local fields = LiveSave.Defaults()
		fields.chestPity[1] = 7
		fields.chestStock[3] = 2
		fields.shop = { day = 20_833, bought = 5, album = 2 ^ 29 }
		fields.quests = {
			day = 20_833,
			week = 2_976,
			flags = 3,
			daily = { { id = "QJ01", target = 250, progress = 40, collected = false } },
			weekly = { { id = "QH11", target = 1_234_500, progress = 1_234_500, collected = true } },
		}
		fields.races = { tracks = { Bosses = { bestMs = 61_250, medal = 2 } }, finished = 12 }
		fields.legends = LiveSave.WithLegend(LiveSave.WithLegend(0, 1, false), 15, true)
		local raw = HttpService:JSONDecode(HttpService:JSONEncode(LiveSave.Encode(fields)))
		local back, fixes = LiveSave.Decode(raw)
		Equal(#fixes, 0, "aucune correction")
		Equal(back.chestPity[1], 7)
		Equal(back.chestStock[3], 2)
		Equal(back.shop.album, 2 ^ 29)
		Equal(back.quests.daily[1].progress, 40)
		Equal(back.quests.weekly[1].collected, true)
		Equal(back.races.tracks.Bosses.bestMs, 61_250)
		True(LiveSave.LegendMet(back.legends, 1) and not LiveSave.LegendSatisfied(back.legends, 1), "V01 venu")
		True(LiveSave.LegendMet(back.legends, 15) and LiveSave.LegendSatisfied(back.legends, 15), "V15 exaucé")
		local _, absentFixes = LiveSave.Decode({})
		Equal(#absentFixes, 0, "champs absents : défauts sans correction")
		Equal(LiveSave.HasAnyField({}), false)
		for _, field in LiveSave.V16Fields do
			Equal(LiveSave.HasAnyField({ [field] = 0 }), true, field)
		end
	end)

	test("LiveSave : assainissement prudent (jamais de gain)", function()
		local fields, fixes = LiveSave.Decode({
			chestPity = { 5, -3, NAN, 10 ^ 9, 1, 2, 3, 4, 5 },
			chestStock = { 1, 500, -2, 9 },
			shop = { 1.5, 999, -1, 4 },
			quests = {
				d = INF,
				w = "x",
				f = 2 ^ 20,
				j = {
					{ "QJ01", 100, 500, 0 }, -- progression > objectif : bornée
					{ "QH01", 1, 0, 0 }, -- hebdomadaire dans la liste quotidienne : écartée
					{ "QJ01", 1, 0, 0 }, -- doublon : écarté
					{ "QJ02", 10, 2, 7 }, -- drapeau invalide : considérée récupérée (QA G1 M3)
					{ "QJ03", 10, 2, 0 },
					{ "QJ04", 10, 2, 0 }, -- 4e quotidienne : écartée
				},
				h = "x",
			},
			races = { t = { ["bad id"] = { 1, 1 }, Ok = { -5, 9 } }, n = -1 },
			legends = 2 ^ 15, -- V01 exaucé sans être venu
		})
		local fixed: { [string]: boolean } = {}
		for _, fix in fixes do
			fixed[fix.field] = true
		end
		for _, field in LiveSave.V16Fields do
			True(fixed[field] == true, `correction {field}`)
		end
		Equal(#fields.chestPity, LiveChecks.PityCount())
		Equal(fields.chestPity[2], 0)
		Equal(fields.chestPity[4], 1_000, "pitié bornée au format")
		Equal(#fields.chestStock, #Chest.StockKinds)
		Equal(fields.chestStock[2], 99, "stock borné au format")
		Equal(fields.chestStock[3], 0)
		Equal(fields.shop.bought, LiveSave.ShopBitsMax)
		Equal(fields.shop.album, 0)
		Equal(#fields.quests.daily, 3)
		Equal(fields.quests.daily[1].progress, 100, "progression bornée à l'objectif")
		Equal(fields.quests.daily[2].collected, true, "drapeau illisible : déjà récupérée (M3)")
		Equal(#fields.quests.weekly, 0)
		Equal(fields.races.tracks.Ok.bestMs, 0)
		Equal(fields.races.tracks.Ok.medal, 3)
		Nil(fields.races.tracks["bad id"])
		Equal(fields.races.finished, 0)
		True(LiveSave.LegendMet(fields.legends, 1), "« venu » ajouté")
		True(LiveSave.LegendSatisfied(fields.legends, 1), "tampon gardé")
	end)

	test("schéma v16 : migration v15 -> v17 (défauts, aucune correction), garde contre la re-migration", function()
		Equal(PlayerData.CURRENT_SCHEMA_VERSION, 23)
		local original = PlayerData.Default(NOW - 100)
		original.startingBalanceGranted = true
		local record = HttpService:JSONDecode(HttpService:JSONEncode(PlayerData.Encode(original))) :: any
		for _, field in LiveSave.V16Fields do
			True(record[field] ~= nil, `champ {field} écrit`)
		end
		local current, currentErr, _, currentCorrections = PlayerData.Migrate(PlayerData.DeepCopy(record), NOW)
		Nil(currentErr)
		assert(current, "profil attendu")
		Equal(current.schemaVersion, 23)
		local currentFixed = fieldsOf(currentCorrections)
		for _, field in LiveSave.V16Fields do
			Nil(currentFixed[field], `aucune correction {field}`)
		end
		local v15 = PlayerData.DeepCopy(record)
		v15.schemaVersion = 15
		for _, field in LiveSave.V16Fields do
			v15[field] = nil
		end
		v15.ac = nil -- champ v17 (chalets 2 et 3, DEC-092)
		local migrated, err, _, corrections, migratedFrom = PlayerData.Migrate(v15, NOW)
		Nil(err)
		assert(migrated, "profil attendu")
		Equal(migrated.schemaVersion, 23)
		Equal(migratedFrom, 15)
		Equal(migrated.legends, 0)
		Equal(#migrated.quests.daily, 0)
		Equal(migrated.shop.album, 0)
		Equal(#migrated.chestStock, #Chest.StockKinds)
		local fixed = fieldsOf(corrections)
		for _, field in LiveSave.V16Fields do
			Nil(fixed[field], `champ {field} ajouté : pas une correction`)
		end
		for _, field in LiveSave.V16Fields do
			local relabeled = PlayerData.DeepCopy(record)
			relabeled.schemaVersion = 15
			for _, other in LiveSave.V16Fields do
				if other ~= field then
					relabeled[other] = nil
				end
			end
			relabeled.ac = nil -- champ v17 (chalets 2 et 3, DEC-092)
			local data, relabelErr = PlayerData.Migrate(relabeled, NOW)
			Nil(data, `v16 réétiqueté v15 (champ {field}) : refusé`)
			Equal(relabelErr, "MigrationFailed")
		end
	end)
end
