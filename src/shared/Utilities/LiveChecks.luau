--!strict
-- LiveChecks : vérification des Config des systèmes de la boutique V2 (coffres, boutique, quêtes, visiteurs légendaires, courses) et drapeau EFFECTIF (drapeau allumé ET Config complète) (lot G1, DEC-089, DEC-090). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance). Chaque fonction renvoie la liste des problèmes (vide = Config utilisable).
-- Un service ne lit JAMAIS Config/Features directement : il appelle LiveChecks.Enabled(système), qui reste faux tant
-- qu'une Config est marquée Provisional ou incohérente (aucun tirage sur une rareté vide, aucune quête impossible).
-- Vérifications de ECONOMIE_BOUTIQUE_V2 §10 : chances = 10 000 par coffre, chaque rareté tirable a au moins un objet,
-- prix entiers, pitié ordonnée, raretés hors vitrine absentes de la vitrine. Testé : tests/unit/LiveContracts.spec.

local AlphaSave = require(script.Parent.AlphaSave)
local Alpha = require(script.Parent.Parent.Types.Alpha)
local ItemCapabilities = require(script.Parent.Parent.Config.ItemCapabilities)
local Catalog = require(script.Parent.Parent.Config.Catalog)
local Chest = require(script.Parent.Parent.Types.Chest)
local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)
local Features = require(script.Parent.Parent.Config.Features)
local LaunchPool = require(script.Parent.LaunchPool)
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

-- Nombre positif ou nul fini (champ numérique d'une capacité).
local function isAmount(value: unknown, max: number): boolean
	return value == nil or (typeof(value) == "number" and value == value and value >= 0 and value <= max)
end

local RIDE_RANK_MIN = 2 -- la glisse commence en Rare (luge)
local DIVINE_RANK = 6
local EPIC_RANK = 3
local LIMITED_TIER_MIN = 2 -- Limited et objets secrets : au niveau Légendaire au moins
local MAX_CAPABILITY_AMOUNT = 86_400
local TELEPORT_KINDS: { [string]: boolean } =
	table.freeze({ Teleport = true, SpireTeleport = true, GatherTeleport = true, SpawnPoint = true })
local TELEPORT_COOLDOWN_MIN = 120 -- §17.4 : recharge >= 2 min pour les déplacements

-- Une fiche du catalogue (objet de coffre, Limited ou secret) : problèmes ajoutés à `problems`.
local function checkItem(entry: any, secret: boolean, problems: { string })
	local label = tostring(entry.id)
	local rank = RANK[entry.rarity]
	if rank == nil or not Chest.Categories[entry.category] then
		table.insert(problems, `{label} : rareté ou catégorie inconnue`)
		return
	end
	-- Emplacement : obligatoire et du bon type pour les objets posés, absent sinon (MODELES_STATION annexe A).
	local placedItem = Chest.PlacedCategories[entry.category] == true
	if placedItem then
		local ranks = Chest.SlotRanks[entry.slot]
		if ranks == nil then
			table.insert(problems, `{label} : type d'emplacement inconnu ({tostring(entry.slot)})`)
		elseif rank < ranks[1] or rank > ranks[2] then
			table.insert(problems, `{label} : emplacement {entry.slot} interdit à la rareté {entry.rarity}`)
		end
		if entry.category == "Monument" and entry.slot ~= "Monument" then
			table.insert(problems, `{label} : un monument se pose sur un emplacement Monument`)
		end
	elseif entry.slot ~= nil then
		table.insert(problems, `{label} : emplacement sur un objet non posé`)
	end
	-- Objet du sac (v7 : Gadget, Gear, Potion) / objet porté. Une potion est toujours « Consumable », et seule une potion.
	if Chest.BagCategories[entry.category] then
		if not Chest.UseKinds[entry.use] or entry.equip ~= nil then
			table.insert(problems, `{label} : objet du sac sans usage (Instant, Hold ou Consumable)`)
		elseif (entry.use == "Consumable") ~= (entry.category == "Potion") then
			table.insert(problems, `{label} : « Consumable » réservé aux potions`)
		end
	elseif placedItem then
		if entry.use ~= nil or entry.equip ~= nil then
			table.insert(problems, `{label} : objet posé avec usage ou équipement`)
		end
	elseif entry.use ~= nil or not Chest.EquipFamilies[entry.equip] then
		table.insert(problems, `{label} : équipement inconnu ({tostring(entry.equip)})`)
	end
	-- Capacité (DEC-097 point 20) : palier = rang - 2 d'Épique à Divine ; Limited et secrets >= 2 ; Commun et Rare :
	-- aucune, sauf les exceptions du point 15 au palier 0.
	local capability = entry.capability
	local inChests = SPEC[entry.rarity].inChests and not secret
	-- v7 : impacts « purement visuels » (créateur, 16:35 UTC) : jamais de capacité, à toute rareté.
	if Chest.NoCapabilityCategories[entry.category] then
		if capability ~= nil then
			table.insert(problems, `{label} : un impact n'a pas de capacité (visuel seulement)`)
		end
		return
	end
	if capability == nil then
		if rank >= EPIC_RANK or not inChests then
			table.insert(problems, `{label} : capacité obligatoire (point 20)`)
		end
		return
	end
	if not Chest.Capabilities[capability.kind] or not isInt(capability.tier, 0, 4) then
		table.insert(problems, `{label} : capacité inconnue ou palier invalide`)
		return
	end
	if not inChests then
		if capability.tier < LIMITED_TIER_MIN then
			table.insert(problems, `{label} : palier {capability.tier} sous Légendaire (Limited ou secret)`)
		end
	elseif rank >= EPIC_RANK then
		if capability.tier ~= rank - 2 then
			table.insert(problems, `{label} : palier {capability.tier} au lieu de {rank - 2} (point 20)`)
		end
	elseif
		capability.tier ~= 0
		or not (
			Chest.Tier0Kinds[capability.kind]
			or (entry.category == "Potion" and Chest.PotionTier0Kinds[capability.kind])
		)
	then
		table.insert(problems, `{label} : Commun ou Rare avec capacité hors des exceptions du point 15 et des potions`)
	end
	-- DEC-101 : les capacités d'argent (radio, affiche) ne sont que celles de la liste fermée Chest.MoneyKinds.
	if Chest.MoneyKinds[capability.kind] and entry.id ~= "RadioVintage" and entry.id ~= "PosterAdvert" then
		table.insert(problems, `{label} : capacité d'argent réservée à la radio et à l'affiche (DEC-101)`)
	end
	for _, field in { "speedPct", "effectPct", "range", "cooldown", "duration", "count" } do
		if not isAmount(capability[field], MAX_CAPABILITY_AMOUNT) then
			table.insert(problems, `{label} : capacité, {field} invalide`)
		end
	end
	if capability.perks ~= nil then
		if typeof(capability.perks) ~= "table" or entry.category ~= "Ride" then
			table.insert(problems, `{label} : perks réservés à la glisse`)
		end
	end
	-- Glisse : l'échelle validée exacte (point 15), sans dépasser le plafond hors course.
	if capability.kind == "RideSpeed" then
		local want = ItemCapabilities.RideSpeedPct[entry.rarity]
		if entry.category ~= "Ride" or rank < RIDE_RANK_MIN or rank > DIVINE_RANK or capability.speedPct ~= want then
			table.insert(problems, `{label} : vitesse de glisse hors de l'échelle du point 15`)
		end
	elseif capability.speedPct ~= nil and capability.speedPct > ItemCapabilities.RideCapPct then
		table.insert(problems, `{label} : bonus de vitesse au-dessus du plafond`)
	end
	if TELEPORT_KINDS[capability.kind] and (capability.cooldown or 0) < TELEPORT_COOLDOWN_MIN then
		table.insert(problems, `{label} : déplacement sans recharge de 2 min au moins`)
	end
end

-- Catalogue v6 (Config/Catalog, ECONOMIE_BOUTIQUE_V2 §17) : identifiants valides et uniques, nombres par rareté de
-- ItemsPerRarity, emplacements, équipements, usages et capacités (point 20), 3 objets secrets hors des raretés tirées,
-- ordre figé de la sauvegarde complet, sans doublon, dans le format (Limits.SchemaMaxCatalog).
function LiveChecks.Catalog(config: any?, catalog: any?): { string }
	local c = config or EconomyShop
	local k = catalog or Catalog
	local problems: { string } = {}
	local seenIds: { [string]: boolean } = {}
	local counts: { [string]: number } = {}
	-- `reward` (DEC-107 C) : récompense de progression (Catalog.Rewards), contrôlée comme un objet de coffre de sa rareté
	-- mais jamais comptée dans ItemsPerRarity (elle n'est pas tirable) et jamais présente dans Items.
	local function visit(entry: any, secret: boolean, reward: boolean?)
		if not AlphaSave.IsCatalogId(entry.id) or seenIds[entry.id] then
			table.insert(problems, `Items : objet invalide ou en double ({tostring(entry.id)})`)
			return
		end
		seenIds[entry.id] = true
		if k.Index[entry.id] == nil then
			table.insert(problems, `{entry.id} : absent de l'ordre figé (Config/Catalog.Order)`)
		end
		-- DEC-156 : objets TIRABLES comptés (liste de lancement, sans les offerts) ; Limited : tous ceux du catalogue.
		if
			not secret
			and not reward
			and RANK[entry.rarity] ~= nil
			and (entry.rarity == "Limited" or LaunchPool.IsDrawable(entry, k.LaunchPoolFlag))
		then
			counts[entry.rarity] = (counts[entry.rarity] or 0) + 1
		end
		checkItem(entry, secret, problems)
	end
	for _, entry in c.Items do
		visit(entry, false)
	end
	for _, entry in k.Secrets do
		visit(entry, true)
	end
	for _, entry in k.Rewards or {} do
		visit(entry, false, true)
	end
	-- DEC-120 : objets exclusifs de la boutique Robux (Catalog.Exclusives), contrôlés comme une récompense : fiche de
	-- leur rareté, jamais comptés dans ItemsPerRarity, jamais dans Items (ni coffre ni vitrine).
	for _, entry in k.Exclusives or {} do
		visit(entry, false, true)
	end
	local exclusiveIds = k.ExclusiveIds or {}
	for _, entry in c.Items do
		if exclusiveIds[entry.id] then
			table.insert(problems, `{entry.id} : objet exclusif présent dans les coffres ou la vitrine (Items)`)
		end
	end
	if #k.Secrets ~= 3 then
		table.insert(problems, `Secrets : {#k.Secrets} objets au lieu de 3 (§17.9)`)
	end
	-- DEC-156 : la liste de lancement ne nomme que des objets de coffre connus, uniques, ni Limited ni offerts.
	if k.LaunchPool ~= nil then
		for _, problem in LaunchPool.ListProblems(k.LaunchPool, c.Items) do
			table.insert(problems, problem)
		end
	end
	for _, rarity in Alpha.RarityList do
		local want = c.ItemsPerRarity[rarity] or 0
		if (counts[rarity] or 0) ~= want then
			table.insert(problems, `Items : {counts[rarity] or 0} objets {rarity} au lieu de {want} (ItemsPerRarity)`)
		end
	end
	local orderSeen: { [string]: boolean } = {}
	for position, id in k.Order do
		if not AlphaSave.IsCatalogId(id) or orderSeen[id] or k.Index[id] ~= position then
			table.insert(problems, `Order : identifiant invalide ou en double ({tostring(id)})`)
		end
		orderSeen[id] = true
	end
	if #k.Order > Limits.SchemaMaxCatalog then
		table.insert(problems, `Order : {#k.Order} places, format limité à {Limits.SchemaMaxCatalog}`)
	end
	-- Relecture QA m7 : chaque objet qui peut devenir diamant givré doit tenir dans le format (SchemaMaxDiamonds).
	local diamondRank = RANK[c.Surprises and c.Surprises.DiamondMinRarity or ""]
	if diamondRank ~= nil then
		local eligible = 0
		for _, entry in c.Items do
			-- Un Limited n'a jamais de variante (ChestRules.Draw) : pas de diamant possible.
			if (RANK[entry.rarity] or 0) >= diamondRank and entry.rarity ~= "Limited" then
				eligible += 1
			end
		end
		if eligible > Limits.SchemaMaxDiamonds then
			table.insert(
				problems,
				`Diamants : {eligible} objets peuvent devenir diamant, format limité à {Limits.SchemaMaxDiamonds}`
			)
		end
	end
	return problems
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
	-- DEC-156 : une rareté tirable doit avoir au moins un objet DANS la liste de lancement (Utilities/LaunchPool).
	local items: { [string]: number } = LaunchPool.Counts(c.Items)
	for _, problem in LiveChecks.Catalog(c) do
		table.insert(problems, problem)
	end
	-- Surprises (§17.6, §17.7) : « 1 sur N » entiers, étoiles sur 2 bits (sauvegarde), coffre de glace Légendaire ou mieux.
	local surprises = c.Surprises
	if
		surprises == nil
		or not isInt(surprises.FrostOneIn, 2, 1_000_000)
		or not isInt(surprises.FrostGlobeOneIn, 2, surprises.FrostOneIn)
		or not isInt(surprises.DiamondOneIn, 2, 1_000_000)
		or RANK[surprises.DiamondMinRarity] == nil
		or not isInt(surprises.DiamondOwnedShards, 1, Limits.SchemaMaxShards)
		or not isInt(surprises.StarMax, 1, 3)
		-- v7 (COFFRES_V7 §4, §5.1) : aurore, chocolat, plafond des variantes, charges des potions.
		or not isInt(surprises.AuroraMinutes, 1, 60)
		or not isInt(surprises.AuroraRechargeMinutes, 1, 10_080)
		or not isInt(surprises.AuroraServerCalmMinutes, 0, 1_440)
		or typeof(surprises.AuroraFrostMult) ~= "number"
		or surprises.AuroraFrostMult < 1
		or typeof(surprises.AuroraDiamondMult) ~= "number"
		or surprises.AuroraDiamondMult < 1
		or typeof(surprises.GlobeFrostMult) ~= "number"
		or surprises.GlobeFrostMult < 1
		or not isInt(surprises.CocoaPct, 0, 100)
		or not isInt(surprises.CocoaMinutes, 1, 60)
		or not isInt(surprises.CocoaMaxCups, 1, 4)
		or typeof(surprises.VariantLuckCap) ~= "number"
		or surprises.VariantLuckCap < 1
		or surprises.VariantLuckCap > 3
		or not isInt(surprises.PotionStackMax, 1, 15)
	then
		table.insert(problems, "Surprises : valeurs invalides (givré, diamant, étoiles)")
	else
		for _, kind in Chest.ChestKindList do
			if not isInt(surprises.SecretOneIn[kind], 2, 10_000_000) then
				table.insert(problems, `Surprises.SecretOneIn.{kind} invalide`)
			end
		end
	end
	local iceTotal = 0
	for rarity, odds in c.IceChestOdds or {} do
		local r = RANK[rarity]
		if r == nil or r < RANK.Legendary or not SPEC[rarity].inChests or not isInt(odds, 0, Chest.OddsTotal) then
			table.insert(problems, `IceChestOdds : {tostring(rarity)} invalide (Légendaire ou mieux)`)
		else
			iceTotal += odds
		end
	end
	if iceTotal <= 0 then
		table.insert(problems, "IceChestOdds : vide")
	end
	-- DEC-119 : coffre de glace « Épique ou mieux » du 2e cadeau (2026-12-10 soir) (plancher Épique, mêmes règles que IceChestOdds).
	local iceEpicTotal = 0
	for rarity, odds in c.IceChestEpicOdds or {} do
		local r = RANK[rarity]
		if r == nil or r < RANK.Epic or not SPEC[rarity].inChests or not isInt(odds, 0, Chest.OddsTotal) then
			table.insert(problems, `IceChestEpicOdds : {tostring(rarity)} invalide (Épique ou mieux)`)
		else
			iceEpicTotal += odds
		end
	end
	if iceEpicTotal <= 0 then
		table.insert(problems, "IceChestEpicOdds : vide")
	end
	-- DEC-119 / DEC-120 : planchers des coffres de glace des cadeaux (1er : Épique, 2e : Légendaire) et clés en plus.
	-- Table à trous depuis le 2026-12-10 soir ({ [2] = "Epic", [3] = "Legendary" }) : plus grand index lu par pairs,
	-- jamais `#` (bord indéfini quand l'index 1 est vide).
	local firstIce = c.FirstGiftIce or {}
	local lastIce = 0
	for index, floor in firstIce do
		if floor ~= "Epic" and floor ~= "Legendary" then
			table.insert(problems, `FirstGiftIce[{index}] : plancher {tostring(floor)} invalide (Epic ou Legendary)`)
		end
		if not isInt(index, 1, 100) then
			table.insert(problems, `FirstGiftIce : index {tostring(index)} invalide (numéro de cadeau 1 à 100)`)
		else
			lastIce = math.max(lastIce, index :: number)
		end
	end
	for _, milestone in c.IceKeyMilestones or {} do
		if not isInt(milestone, lastIce + 1, 100_000) then
			table.insert(problems, `IceKeyMilestones : {tostring(milestone)} invalide (après FirstGiftIce)`)
		end
	end
	-- DEC-106 : Limited de coffre (1 sur N par objet ; N > nombre de Limited, sinon les raretés n'ont plus de place).
	local limitedIds = c.ChestLimitedIds or {}
	for _, kind in Chest.ChestKindList do
		local oneIn = (c.ChestLimitedOneIn or {})[kind]
		if not isInt(oneIn, 1_000, 10_000_000) or oneIn <= #limitedIds then
			table.insert(problems, `ChestLimitedOneIn.{kind} invalide`)
		end
	end
	local seenLimited: { [string]: boolean } = {}
	for _, id in limitedIds do
		local entry = Catalog.ById[id]
		if entry == nil or entry.rarity ~= "Limited" or seenLimited[id] then
			table.insert(problems, `ChestLimitedIds : {tostring(id)} invalide (Limited du catalogue, une fois)`)
		end
		seenLimited[id] = true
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
	-- v7 (COFFRES_V7 §6) : chaque emplacement porte au moins une rareté ; une offre porte UNE rareté, au plus une offre
	-- par rareté.
	local offerRarities: { [string]: boolean } = {}
	for index, slot in s.Slots do
		if #slot.rarities == 0 then
			table.insert(problems, `Slots[{index}] : aucune rareté`)
		elseif slot.offer then
			local rarity = slot.rarities[1]
			if #slot.rarities ~= 1 or offerRarities[rarity] then
				table.insert(problems, `Slots[{index}] : une offre porte une seule rareté, une offre par rareté`)
			end
			offerRarities[rarity] = true
		end
		for _, rarity in slot.rarities do
			if s.Prices[rarity] == nil then
				table.insert(problems, `Slots[{index}] : rareté {rarity} sans prix`)
			end
		end
	end
	if not isInt(s.OfferDiscountPercent, 0, 90) then
		table.insert(problems, "OfferDiscountPercent hors 0..90")
	end
	if not isInt(s.RotationMaxDays, 1, 366) then
		table.insert(problems, "RotationMaxDays invalide")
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
-- Lot G5 : `chestsOn` (défaut Config/Features.Chests) : coffres allumés -> les récompenses de EconomyShop (éclats,
-- coffres) sont versées, il faut donc EconomyShop non provisoire ; coffres éteints -> repli ChestFallback (boost), qui
-- doit être valide et non provisoire (FallbackProvisional). QA G1 m7 : une quête « Base » dont l'événement n'a pas de
-- source est signalée. Quêtes écartées (Config/Quests.Disabled) : identifiant connu, raison non vide.
function LiveChecks.Quests(config: any?, economy: any?, chestsOn: boolean?): { string }
	local q = config or Quests
	local e = economy or EconomyShop
	local chests = if chestsOn ~= nil then chestsOn else Features.Chests == true
	local problems: { string } = {}
	local fallbackProvisional = typeof(e.Quests) == "table" and e.Quests.FallbackProvisional ~= false
	if q.Provisional or (chests and e.Provisional) or (not chests and fallbackProvisional) then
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
		if def.requires == "Base" and Quest.Unsourced[def.event] then
			table.insert(problems, `{label} : quête socle sur un événement sans source`)
		end
		local disabled = typeof(q.Disabled) == "table" and q.Disabled[def.id] ~= nil
		if def.requires == "Base" and p1 > 0 and not Quest.Unsourced[def.event] and not disabled then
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
			local fallbacks = if typeof(e.Quests.ChestFallback) == "table" then e.Quests.ChestFallback[cadence] else nil
			local fallback = if typeof(fallbacks) == "table" then fallbacks[difficulty] else nil
			if
				not chests
				and (
					typeof(fallback) ~= "table"
					or (fallback.boost ~= "Party" and fallback.boost ~= "Speed")
					or not isInt(fallback.count, 1, 5)
				)
			then
				table.insert(problems, `{cadence}/{difficulty} : repli sans coffres invalide`)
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
	for id, reason in (if typeof(q.Disabled) == "table" then q.Disabled else {}) :: { [any]: any } do
		if not seen[id] or typeof(reason) ~= "string" or reason == "" then
			table.insert(problems, `Disabled : {tostring(id)} inconnue ou sans raison`)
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

-- DEC-152 / DEC-156 (COLLECTION_LANCEMENT §9 point 4) : contrôle « 100 % fini » de chaque objet du pool et de chaque
-- Limited de coffre, d'après les faits fournis par `probe` (Utilities/LaunchPool.Probe). Un objet incomplet fait
-- échouer CE contrôle (liste non vide), jamais le jeu : il n'entre pas dans LiveChecks.Enabled.
function LiveChecks.LaunchPoolComplete(probe: LaunchPool.Probe, ids: { string }?): { string }
	return LaunchPool.Complete(probe, ids)
end

return table.freeze(LiveChecks)
