--!strict
-- LiveChecks : vérification des Config des systèmes de la boutique V2 (coffres, boutique, quêtes, visiteurs légendaires, courses) et drapeau EFFECTIF (drapeau allumé ET Config complète) (lot G1, DEC-089, DEC-090). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance). Chaque fonction renvoie la liste des problèmes (vide = Config utilisable).
-- Un service ne lit JAMAIS Config/Features directement : il appelle LiveChecks.Enabled(système), qui reste faux tant
-- qu'une Config est marquée Provisional ou incohérente (aucun tirage sur une rareté vide, aucune quête impossible).
-- Vérifications de ECONOMIE_BOUTIQUE_V2 §10 : chances = 10 000 par coffre, chaque rareté tirable a au moins un objet,
-- prix entiers, pitié ordonnée, raretés hors vitrine absentes de la vitrine. Testé : tests/unit/LiveContracts.spec.

local AlphaSave = require(script.Parent.AlphaSave)
local Alpha = require(script.Parent.Parent.Types.Alpha)
local Chest = require(script.Parent.Parent.Types.Chest)
local CollectionBases = require(script.Parent.Parent.Config.CollectionBases)
local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)
local Features = require(script.Parent.Parent.Config.Features)
local Legend = require(script.Parent.Parent.Types.Legend)
local Legends = require(script.Parent.Parent.Config.Legends)
local Limits = require(script.Parent.Parent.Config.Limits)
local Quest = require(script.Parent.Parent.Types.Quest)
local Quests = require(script.Parent.Parent.Config.Quests)
local Races = require(script.Parent.Parent.Config.Races)
local Rarities = require(script.Parent.Parent.Config.Rarities)

export type System = "Chests" | "Shop" | "Quests" | "Legends" | "Races" | "Leaderboards"

local MAX_ALBUM_PAGES = 30
local MAX_SLOTS = 8
local QUEST_ID_PATTERN = "^Q[JH]%d%d$"
local LEGEND_ID_PATTERN = "^V%d%d$"
local RACE_ID_MAX = 8

local LiveChecks = {}

local function isInt(value: unknown, min: number, max: number): boolean
	return typeof(value) == "number" and value == value and value == math.floor(value) and value >= min and value <= max
end

local function isMinutes(value: unknown, max: number): boolean
	return typeof(value) == "number" and value == value and value >= 0 and value <= max
end

-- Rang, et où chaque rareté peut se trouver (Config/Rarities : seule source de la liste).
local RANK: { [string]: number } = {}
local SPEC: { [string]: Rarities.RaritySpec } = {}
for index, spec in Rarities.List do
	RANK[spec.id] = index
	SPEC[spec.id] = spec
end

-- Nombre total de règles de pitié (taille du champ v16 `chestPity`), dans l'ordre des genres puis des règles.
function LiveChecks.PityCount(config: any?): number
	local c = config or EconomyShop
	local total = 0
	for _, spec in c.Chests do
		total += #spec.pity
	end
	return total
end

-- Coffres : un genre par entrée dans l'ordre ChestKindList, prix entiers > 0, chances entières à 10 000, pitié
-- ordonnée (nth et rareté croissants, rareté tirable dans ce coffre), éclats (atelier > doublon) pour chaque rareté,
-- au moins un objet par rareté tirable, identifiants valides et uniques.
function LiveChecks.Chests(config: any?): { string }
	local c = config or EconomyShop
	local problems: { string } = {}
	if c.Provisional then
		table.insert(problems, "Provisional")
	end
	if #c.Chests ~= #Chest.ChestKindList then
		table.insert(problems, `Chests : {#c.Chests} genres au lieu de {#Chest.ChestKindList}`)
	end
	local drawable: { [string]: boolean } = {}
	for index, spec in c.Chests do
		local label = tostring(spec.kind)
		if spec.kind ~= Chest.ChestKindList[index] then
			table.insert(problems, `Chests[{index}] : genre {label} hors de l'ordre ChestKindList`)
		end
		if not isInt(spec.price, 1, Limits.MaxCents) then
			table.insert(problems, `{label} : prix invalide`)
		end
		if
			not isInt(spec.unlock.skiers, 0, Limits.SchemaMaxQuestCount)
			or typeof(spec.unlock.hotelDone) ~= "boolean"
		then
			table.insert(problems, `{label} : mise en vente invalide`)
		end
		local total = 0
		local here: { [string]: boolean } = {}
		for rarity, odds in spec.odds do
			if
				RANK[rarity] == nil
				or not isInt(odds, 0, Chest.OddsTotal)
				or (odds > 0 and not SPEC[rarity].inChests)
			then
				table.insert(problems, `{label} : chance invalide ({tostring(rarity)})`)
			else
				total += odds
				if odds > 0 then
					drawable[rarity] = true
					here[rarity] = true
				end
			end
		end
		if total ~= Chest.OddsTotal then
			table.insert(problems, `{label} : total {total} au lieu de {Chest.OddsTotal}`)
		end
		if #spec.pity > Chest.MaxPityRulesPerChest then
			table.insert(problems, `{label} : plus de {Chest.MaxPityRulesPerChest} règles de pitié`)
		end
		local lastNth, lastRank = 0, 0
		for _, rule in spec.pity do
			local r = RANK[rule.floor]
			if
				r == nil
				or not here[rule.floor]
				or r <= lastRank
				or not isInt(rule.nth, 2, Limits.SchemaMaxChestPity)
				or rule.nth <= lastNth
			then
				table.insert(problems, `{label} : pitié invalide ou mal ordonnée ({tostring(rule.floor)})`)
			end
			lastNth, lastRank = rule.nth, r or lastRank
		end
	end
	if LiveChecks.PityCount(c) > Limits.SchemaMaxPityRules then
		table.insert(problems, "Pitié : trop de compteurs pour le format")
	end
	local items: { [string]: number } = {}
	local seenIds: { [string]: boolean } = {}
	for _, item in c.Items do
		if
			not AlphaSave.IsCatalogId(item.id)
			or seenIds[item.id]
			or RANK[item.rarity] == nil
			or not Chest.Categories[item.category]
			or typeof(item.base) ~= "string"
		then
			table.insert(problems, `Items : objet invalide ou en double ({tostring(item.id)})`)
		elseif CollectionBases.ById[item.base] ~= nil and not CollectionBases.ById[item.base].available then
			-- DEC-097 point 11 b : objet d'une base RÉSERVÉE (ex. SnowmobileAurora sur PlayerSnowmobile) : hors des
			-- coffres jusqu'à la mise à jour qui apporte la base (un objet tiré doit être utilisable).
			table.insert(problems, `Items : {item.id} repose sur la base réservée {item.base} (hors coffres)`)
		else
			seenIds[item.id] = true
			items[item.rarity] = (items[item.rarity] or 0) + 1
		end
	end
	if #c.Items > Limits.SchemaMaxCosmetics then
		table.insert(problems, `Items : {#c.Items} objets, format limité à {Limits.SchemaMaxCosmetics}`)
	end
	for _, rarity in Alpha.RarityList do
		if drawable[rarity] and (items[rarity] or 0) == 0 then
			table.insert(problems, `Items : aucun objet de rareté tirable {rarity}`)
		end
		local duplicate = c.DuplicateShards[rarity]
		local craft = c.CraftShards[rarity]
		if not SPEC[rarity].inChests then
			continue -- objets d'événements : ni doublon de coffre ni atelier
		elseif not isInt(duplicate, 1, Limits.SchemaMaxShards) or not isInt(craft, 1, Limits.SchemaMaxShards) then
			table.insert(problems, `Éclats.{rarity} : invalides`)
		elseif craft <= duplicate then
			table.insert(problems, `Éclats.{rarity} : l'atelier doit coûter plus qu'un doublon`)
		end
	end
	return problems
end

-- Boutique et album : emplacements dans le format, prix entiers des raretés en vitrine, raretés hors vitrine
-- (Config/Rarities.inShop = false : Divine et Limited, DEC-091) jamais en vitrine, rotation définie, pages d'album
-- uniques (<= 30 bits), récompenses sans argent.
function LiveChecks.Shop(config: any?): { string }
	local c = config or EconomyShop
	local s = c.Shop
	local problems: { string } = {}
	if c.Provisional then
		table.insert(problems, "Provisional")
	end
	if not isInt(s.SlotCount, 1, MAX_SLOTS) or #s.Slots ~= s.SlotCount then
		table.insert(problems, "SlotCount hors 1..8 ou différent de #Slots")
	end
	for rarity, price in s.Prices do
		if RANK[rarity] == nil or not isInt(price, 1, Limits.MaxCents) then
			table.insert(problems, `Prices.{tostring(rarity)} invalide`)
		elseif not SPEC[rarity].inShop then
			table.insert(problems, `Prices : {rarity} jamais en vitrine (Config/Rarities)`)
		end
	end
	local offers = 0
	for index, slot in s.Slots do
		if slot.offer then
			offers += 1
		elseif #slot.rarities == 0 then
			table.insert(problems, `Slots[{index}] : aucune rareté`)
		end
		for _, rarity in slot.rarities do
			if s.Prices[rarity] == nil then
				table.insert(problems, `Slots[{index}] : rareté {rarity} sans prix`)
			end
		end
	end
	if offers > 1 then
		table.insert(problems, "Slots : une seule offre du jour")
	end
	if s.Prices[s.OfferRarity] == nil or s.Prices[s.SundayOfferRarity] == nil then
		table.insert(problems, "Offre du jour : rareté sans prix")
	end
	if not isInt(s.OfferDiscountPercent, 0, 90) then
		table.insert(problems, "OfferDiscountPercent hors 0..90")
	end
	if not isInt(s.RotationMaxDays, 1, 366) then
		table.insert(problems, "RotationMaxDays invalide")
	end
	-- DEC-096 : jours de l'offre Mythique (0..6, sans doublon).
	local weekdaySeen: { [number]: boolean } = {}
	for _, weekday in s.MythicOfferWeekdays do
		if not isInt(weekday, 0, 6) or weekdaySeen[weekday] then
			table.insert(problems, "MythicOfferWeekdays : jours 0..6 sans doublon")
		else
			weekdaySeen[weekday] = true
		end
	end
	if not Chest.ChestKinds[s.OpensWith] then
		table.insert(problems, "OpensWith : genre de coffre inconnu")
	end
	if #c.Album > MAX_ALBUM_PAGES then
		table.insert(problems, "Album : plus de 30 pages")
	end
	local seen: { [string]: boolean } = {}
	for index, albumPage in c.Album do
		local key = if albumPage.rarity then `r:{albumPage.rarity}` else `c:{tostring(albumPage.category)}`
		local valid = if albumPage.rarity
			then RANK[albumPage.rarity] ~= nil and albumPage.category == nil
			else Chest.Categories[albumPage.category] == true
		if not valid or seen[key] then
			table.insert(problems, `Album[{index}] : page invalide ou en double`)
		end
		seen[key] = true
		for kind, count in albumPage.chests do
			if not Chest.ChestKinds[kind] or not isInt(count, 1, Limits.SchemaMaxChests) then
				table.insert(problems, `Album[{index}] : coffres invalides`)
			end
		end
		if not isInt(albumPage.shards, 0, Limits.SchemaMaxShards) or typeof(albumPage.frame) ~= "boolean" then
			table.insert(problems, `Album[{index}] : récompense invalide`)
		end
	end
	return problems
end

-- Quêtes : identifiants uniques au format, événements et conditions connus, exactement un objectif (4 paliers ou
-- dynamique), au moins 2 quêtes « socle » tirables au palier P1 par cadence et par difficulté, récompenses par
-- cadence et difficulté (Config/EconomyShop.Quests), aucune quête du jour payée en argent (DEC-090).
function LiveChecks.Quests(config: any?, economy: any?): { string }
	local q = config or Quests
	local e = economy or EconomyShop
	local problems: { string } = {}
	if q.Provisional or e.Provisional then
		table.insert(problems, "Provisional")
	end
	local seen: { [string]: boolean } = {}
	local base: { [string]: number } = {}
	for _, def in q.Catalog do
		local label = tostring(def.id)
		if typeof(def.id) ~= "string" or string.match(def.id, QUEST_ID_PATTERN) == nil or seen[def.id] then
			table.insert(problems, `Catalog : identifiant invalide ou en double {label}`)
		end
		seen[def.id] = true
		if not Quest.Cadences[def.cadence] or not Quest.Difficulties[def.difficulty] then
			table.insert(problems, `{label} : cadence ou difficulté inconnue`)
		end
		if not Quest.Events[def.event] or not Quest.Requirements[def.requires] then
			table.insert(problems, `{label} : événement ou condition inconnus`)
		end
		local hasTargets = typeof(def.targets) == "table"
		local hasDynamic = def.dynamicMinutes ~= nil
		if hasTargets == hasDynamic then
			table.insert(problems, `{label} : il faut des paliers OU un objectif dynamique`)
		end
		local p1 = 0
		if hasTargets then
			if #def.targets ~= Quest.TierCount then
				table.insert(problems, `{label} : {Quest.TierCount} paliers attendus`)
			end
			for _, target in def.targets do
				if not isInt(target, 0, Limits.SchemaMaxQuestCount) then
					table.insert(problems, `{label} : objectif invalide`)
				end
			end
			p1 = def.targets[1] or 0
		elseif not isInt(def.dynamicMinutes, 1, 24 * 60) then
			table.insert(problems, `{label} : minutes dynamiques invalides`)
		else
			p1 = 1
		end
		if def.requires == "Base" and p1 > 0 and not Quest.Unsourced[def.event] then
			local key = `{def.cadence}/{def.difficulty}`
			base[key] = (base[key] or 0) + 1
		end
	end
	for cadence in Quest.Cadences do
		for _, difficulty in Quest.DifficultyList do
			if (base[`{cadence}/{difficulty}`] or 0) < 2 then
				table.insert(problems, `{cadence}/{difficulty} : moins de 2 quêtes socle au palier P1`)
			end
			local rewards = e.Quests.Rewards[cadence]
			local reward = rewards and rewards[difficulty]
			if
				reward == nil
				or not isMinutes(reward.refMinutes, 10)
				or not isMinutes(reward.xpShare, 1)
				or not isInt(reward.shards, 0, Limits.SchemaMaxShards)
				or (reward.chest ~= nil and not Chest.ChestKinds[reward.chest])
			then
				table.insert(problems, `{cadence}/{difficulty} : récompense invalide`)
			elseif cadence == "Daily" and reward.refMinutes ~= 0 then
				table.insert(problems, `{cadence}/{difficulty} : quête du jour sans argent (DEC-090)`)
			end
		end
	end
	local tiers = q.TierSkiers
	if #tiers ~= Quest.TierCount - 1 then
		table.insert(problems, `TierSkiers : {Quest.TierCount - 1} seuils attendus`)
	end
	for index = 2, #tiers do
		if tiers[index - 1] >= tiers[index] then
			table.insert(problems, "TierSkiers : seuils croissants attendus")
		end
	end
	if not isInt(q.WeekAnchorDay, 0, 6) then
		table.insert(problems, "WeekAnchorDay hors 0..6")
	end
	if
		not isInt(e.Quests.RefFloorCents, 1, Limits.MaxCents)
		or not isInt(e.Quests.RefCapPerLevelCents, e.Quests.RefFloorCents, Limits.MaxCents)
		or not isInt(e.Quests.RoundDownCents, 1, Limits.MaxCents)
	then
		table.insert(problems, "Revenu de référence : bornes invalides")
	end
	return problems
end

-- Visiteurs légendaires : au plus 15 (bits de l'album), identifiants uniques au format, raretés, demandes et arrivées
-- connues, quantités et mécanique fixées, prime et coffre par rareté (Config/EconomyShop.Vip).
function LiveChecks.Legends(config: any?, economy: any?): { string }
	local l = config or Legends
	local e = economy or EconomyShop
	local problems: { string } = {}
	if l.Provisional or e.Provisional then
		table.insert(problems, "Provisional")
	end
	if #l.List > Legend.MaxLegends then
		table.insert(problems, "List : plus de 15 visiteurs (bits de l'album)")
	end
	if
		not isInt(l.VisitSeconds, 1, 3_600)
		or not isInt(l.IntervalSeconds, 1, 86_400)
		or not isInt(l.IntervalJitterSeconds, 0, l.IntervalSeconds - 1)
		or not isInt(l.MinSkiers, 0, Limits.SchemaMaxQuestCount)
	then
		table.insert(problems, "VisitSeconds / IntervalSeconds / MinSkiers : invalides")
	end
	local seen: { [string]: boolean } = {}
	for _, spec in l.List do
		local label = tostring(spec.id)
		if typeof(spec.id) ~= "string" or string.match(spec.id, LEGEND_ID_PATTERN) == nil or seen[spec.id] then
			table.insert(problems, `List : identifiant invalide ou en double {label}`)
		end
		seen[spec.id] = true
		if not Legend.Rarities[spec.rarity] or not Legend.Asks[spec.ask] or not Legend.Arrivals[spec.arrival] then
			table.insert(problems, `{label} : rareté, demande ou arrivée inconnue`)
		end
		if not isInt(spec.askCount, 1, Limits.SchemaMaxQuestCount) then
			table.insert(problems, `{label} : quantité de la demande à fixer`)
		end
	end
	for _, rarity in Legend.RarityList do
		local reward = e.Vip.Rewards[rarity]
		if reward == nil or not isMinutes(reward.refMinutes, 10) or not Chest.ChestKinds[reward.chest] then
			table.insert(problems, `Vip.{rarity} : récompense invalide`)
		end
	end
	if not isInt(e.Vip.SpendAsCustomers, 1, 100) then
		table.insert(problems, "Vip.SpendAsCustomers invalide")
	end
	return problems
end

-- Courses : au moins une piste, identifiants courts uniques, temps de médaille décroissants au-dessus du minimum,
-- primes (EconomyShop.Races) et facteurs décroissants, pas maximal mesuré.
function LiveChecks.Races(config: any?, economy: any?): { string }
	local r = config or Races
	local e = economy or EconomyShop
	local problems: { string } = {}
	if r.Provisional or e.Provisional then
		table.insert(problems, "Provisional")
	end
	if not isInt(r.MaxSessionSeconds, 1, 3_600) then
		table.insert(problems, "MaxSessionSeconds invalide")
	end
	if typeof(r.MaxStepStuds) ~= "number" or not (r.MaxStepStuds > 0) then
		table.insert(problems, "MaxStepStuds : à mesurer")
	end
	if #r.Tracks == 0 or #r.Tracks > Limits.SchemaMaxRaceTracks then
		table.insert(problems, "Tracks : 1 à 8 pistes attendues")
	end
	local seen: { [string]: boolean } = {}
	for _, track in r.Tracks do
		local label = tostring(track.id)
		if
			typeof(track.id) ~= "string"
			or #track.id == 0
			or #track.id > RACE_ID_MAX
			or string.match(track.id, "^%a[%w_]*$") == nil
			or seen[track.id]
		then
			table.insert(problems, `Tracks : identifiant invalide ou en double {label}`)
		end
		seen[track.id] = true
		local medals = track.medalMs
		if
			#medals ~= 3
			or not isInt(medals[3], 1, Limits.SchemaMaxRaceMs)
			or not (medals[1] > medals[2] and medals[2] > medals[3])
			or not isInt(track.minMs, 1, medals[3])
		then
			table.insert(problems, `{label} : temps de médaille ou minimum invalides`)
		end
	end
	local minutes, factors = e.Races.MedalMinutes, e.Races.MedalFactors
	if #minutes ~= 3 or #factors ~= 3 or not Chest.ChestKinds[e.Races.GoldChest] then
		table.insert(problems, "EconomyShop.Races : 3 primes, 3 facteurs et un coffre attendus")
	else
		for index = 1, 3 do
			if not isMinutes(minutes[index], 10) or not (factors[index] >= 1) then
				table.insert(problems, "EconomyShop.Races : prime ou facteur invalide")
			end
		end
		if not (factors[1] > factors[2] and factors[2] > factors[3]) then
			table.insert(problems, "EconomyShop.Races : facteurs bronze > argent > or attendus")
		end
	end
	return problems
end

-- Problèmes de la Config d'un système (vide = utilisable). Classements : réglages techniques, toujours utilisables.
function LiveChecks.Problems(system: System): { string }
	if system == "Chests" then
		return LiveChecks.Chests()
	elseif system == "Shop" then
		local problems = LiveChecks.Shop()
		-- La vitrine et l'album lisent le catalogue des coffres.
		for _, problem in LiveChecks.Chests() do
			table.insert(problems, `Chests : {problem}`)
		end
		return problems
	elseif system == "Quests" then
		return LiveChecks.Quests()
	elseif system == "Legends" then
		return LiveChecks.Legends()
	elseif system == "Races" then
		return LiveChecks.Races()
	end
	return {}
end

-- Drapeau EFFECTIF : allumé dans Config/Features (ou `flag` injecté par un test) ET Config sans problème.
function LiveChecks.Enabled(system: System, flag: boolean?): boolean
	local on = if flag ~= nil then flag else (Features :: any)[system] == true
	return on and #LiveChecks.Problems(system) == 0
end

return table.freeze(LiveChecks)
