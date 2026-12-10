--!strict
-- AnalyticsRules : budget d'envoi vers AnalyticsService (seau à jetons, priorité aux entonnoirs, plancher de la boutique), quota de boutique par joueur, recettes « Customer » réparties par type de bâtiment, regroupement des événements d'argent par minute ; calcul PUR. Propriétaire : lead-luau-developer.
-- DEC-107 G. Valeurs : Config/Analytics. Testé : tests/unit/Analytics.spec.
--
-- Budget : Roblox accepte 120 + 20 × CCU requêtes par minute. Le serveur se donne BaseShare + PerPlayer × joueurs
-- présents (prudent : on ne sait pas combien de serveurs partagent la base de 120). L'argent ne prend jamais les
-- EconomyReserve derniers pour cent du seau, la boutique (intentions du client) jamais les ShopReserve derniers pour
-- cent : un entonnoir ou un départ passe toujours avant (relecture QA AN-03). Quota de boutique PAR JOUEUR : ShopAllow.
--
-- Recettes « Customer » (DEC-107 G, « recettes par type de bâtiment ») : l'appelant ANNONCE la répartition avant le
-- crédit (CustomerNote : parts d'un StepReport, ou un SKU), puis TelemetryService découpe le montant RÉELLEMENT
-- crédité, lu dans EconomyService.BalanceChanged (après la courbe B, les facteurs de dépense ET l'écrêtage au plafond ;
-- relecture QA AN-02 et m1) : CustomerShares. La part de chaque lieu est proportionnelle à sa recette brute dans le
-- rapport, en centimes entiers, et la somme des parts vaut exactement le montant crédité (plus forts restes). Le
-- guichet (forfaits et locations) reçoit le reste du rapport. Crédit sans annonce : « Customer:Other ».

local Analytics = require(script.Parent.Parent.Config.Analytics)
local MoneyDisplay = require(script.Parent.Parent.Config.MoneyDisplay)

export type Bucket = { tokens: number, at: number }
export type Priority = "Funnel" | "Economy" | "Shop"

-- SKU des recettes « Customer » (au plus 100 SKU par expérience : liste fermée).
export type IncomeSku =
	"Customer:Tickets"
	| "Customer:Cafe"
	| "Customer:SmallSpots"
	| "Customer:Village"
	| "Customer:SkiSchool"
	| "Customer:SummitBar"
	| "Customer:RentalPacks"
	| "Customer:ServedByHand"
	| "Customer:SummitVip"
	| "Customer:Hotel"
	| "Customer:Other"

-- Annonce d'un crédit « Customer » : parts brutes d'un StepReport (ReportParts) OU un SKU unique.
export type CustomerNote = { parts: { [string]: number }?, sku: IncomeSku? }

-- Quota de boutique d'un joueur (état modifié EN PLACE par ShopAllow).
export type ShopQuota = { windowAt: number, used: number, lastOpenAt: number? }

-- Clé d'un cumul d'argent : "<Source|Sink>|<type de transaction>|<SKU>".
export type EntryKey = string
export type Entry = { key: EntryKey, flow: "Source" | "Sink", transaction: string, sku: string, cents: number }

local AnalyticsRules = {}

-- ===== Budget =====

function AnalyticsRules.Capacity(players: number): number
	local n = if typeof(players) == "number" and players == players and players > 0 then math.floor(players) else 0
	return Analytics.Budget.BaseShare + Analytics.Budget.PerPlayer * n
end

function AnalyticsRules.NewBucket(now: number, players: number): Bucket
	return { tokens = AnalyticsRules.Capacity(players), at = now }
end

-- Prend `cost` jetons si possible (seau modifié EN PLACE : état du serveur). Recharge : Capacity par 60 s.
function AnalyticsRules.Take(bucket: Bucket, now: number, players: number, priority: Priority, cost: number?): boolean
	local capacity = AnalyticsRules.Capacity(players)
	local elapsed = math.max(0, now - bucket.at)
	bucket.tokens = math.min(capacity, bucket.tokens + elapsed * capacity / 60)
	bucket.at = now
	local need = cost or 1
	local floor = if priority == "Economy"
		then capacity * Analytics.Budget.EconomyReserve
		elseif priority == "Shop" then capacity * Analytics.Budget.ShopReserve
		else 0
	if bucket.tokens - need < floor then
		return false
	end
	bucket.tokens -= need
	return true
end

-- ===== Recettes « Customer » par type de bâtiment =====

local function cents(value: unknown): number
	return if typeof(value) == "number"
			and value == value
			and value > 0
			and value < math.huge
		then math.floor(value)
		else 0
end

-- Parts brutes d'un StepReport (centimes). Les ventes dans la file (queueSaleCents) sont déjà dans cocoaCents.
function AnalyticsRules.ReportParts(report: { [string]: any }): { [string]: number }
	local parts: { [string]: number } = {
		["Customer:Cafe"] = cents(report.cocoaCents),
		["Customer:SmallSpots"] = cents(report.smallCents),
		["Customer:Village"] = cents(report.villageCents),
		["Customer:SkiSchool"] = cents(report.lessonCents),
		["Customer:SummitBar"] = cents(report.barCents),
		["Customer:RentalPacks"] = cents(report.packCents),
	}
	local known = 0
	for _, value in parts do
		known += value
	end
	parts["Customer:Tickets"] = math.max(0, cents(report.earned) - known)
	return parts
end

-- Répartit `credited` centimes selon les parts brutes (entiers, somme exacte ; plus forts restes, puis ordre des clés).
-- Parts toutes nulles : tout au guichet.
function AnalyticsRules.Split(parts: { [string]: number }, credited: number): { [string]: number }
	local total = 0
	local keys: { string } = {}
	for key, value in parts do
		if value > 0 then
			total += value
			table.insert(keys, key)
		end
	end
	local amount = cents(credited)
	local out: { [string]: number } = {}
	if amount == 0 then
		return out
	end
	if total == 0 then
		out["Customer:Tickets"] = amount
		return out
	end
	table.sort(keys)
	local given = 0
	local rests: { { key: string, rest: number } } = {}
	for _, key in keys do
		local exact = amount * parts[key] / total
		local whole = math.floor(exact)
		out[key] = whole
		given += whole
		table.insert(rests, { key = key, rest = exact - whole })
	end
	table.sort(rests, function(a, b)
		if a.rest ~= b.rest then
			return a.rest > b.rest
		end
		return a.key < b.key
	end)
	local left = amount - given
	local index = 1
	while left > 0 and #rests > 0 do
		local key = rests[index].key
		out[key] += 1
		left -= 1
		index = index % #rests + 1
	end
	for key, value in out do
		if value == 0 then
			out[key] = nil
		end
	end
	return out
end

local INCOME_SKUS: { [string]: boolean } = table.freeze({
	["Customer:Tickets"] = true,
	["Customer:Cafe"] = true,
	["Customer:SmallSpots"] = true,
	["Customer:Village"] = true,
	["Customer:SkiSchool"] = true,
	["Customer:SummitBar"] = true,
	["Customer:RentalPacks"] = true,
	["Customer:ServedByHand"] = true,
	["Customer:SummitVip"] = true,
	["Customer:Hotel"] = true,
	["Customer:Other"] = true,
})
AnalyticsRules.IncomeSkus = INCOME_SKUS

-- Parts du montant `credited` RÉELLEMENT crédité (BalanceChanged, écrêtage compris) selon l'annonce de l'appelant.
-- Somme exacte (centimes entiers). Sans annonce, ou annonce invalide : tout dans « Customer:Other ».
function AnalyticsRules.CustomerShares(note: CustomerNote?, credited: number): { [string]: number }
	local amount = cents(credited)
	if amount == 0 then
		return {}
	end
	if note ~= nil and typeof(note.parts) == "table" then
		return AnalyticsRules.Split(note.parts :: { [string]: number }, amount)
	end
	local sku = if note ~= nil then note.sku else nil
	if typeof(sku) == "string" and INCOME_SKUS[sku] == true then
		return { [sku] = amount }
	end
	return { ["Customer:Other"] = amount }
end

-- ===== Quota de boutique par joueur (relecture QA AN-03) =====

-- m6 (audit QA du 2026-12-10) : une intention ShopFunnel du client est-elle acceptée ? `gateOpen` : réponse de la porte
-- branchée par la boutique Robux (TelemetryService.SetShopGate) ; nil = aucune porte (boutique non branchée). Sans
-- porte : Studio seulement (MET_Debug AnalyticsShop ; Studio n'envoie rien à Roblox). Porte fermée : refusée.
function AnalyticsRules.ShopIntentOpen(gateOpen: boolean?, isStudio: boolean): boolean
	if gateOpen == nil then
		return isStudio == true
	end
	return gateOpen == true
end

function AnalyticsRules.NewShopQuota(now: number): ShopQuota
	return { windowAt = now, used = 0, lastOpenAt = nil }
end

-- Un envoi de boutique déclaré par le client est-il permis ? `opening` : nouvelle visite. Au plus une nouvelle visite
-- toutes les ShopQuota.NewVisitSeconds s, au plus ShopQuota.EventsPerMinute envois par minute (fenêtre fixe). Prend
-- la place si permis.
function AnalyticsRules.ShopAllow(quota: ShopQuota, now: number, opening: boolean): boolean
	if typeof(now) ~= "number" or now ~= now then
		return false
	end
	if now - quota.windowAt >= 60 or now < quota.windowAt then
		quota.windowAt = now
		quota.used = 0
	end
	local lastOpen = quota.lastOpenAt
	if opening and lastOpen ~= nil and now >= lastOpen and now - lastOpen < Analytics.ShopQuota.NewVisitSeconds then
		return false
	end
	if quota.used >= Analytics.ShopQuota.EventsPerMinute then
		return false
	end
	quota.used += 1
	if opening then
		quota.lastOpenAt = now
	end
	return true
end

-- ===== Cumuls par minute =====

function AnalyticsRules.Key(flow: "Source" | "Sink", transaction: string, sku: string): EntryKey
	return `{flow}|{transaction}|{sku}`
end

-- Ajoute `amount` centimes au cumul `key` (table du joueur modifiée EN PLACE ; montants invalides ignorés).
function AnalyticsRules.Add(totals: { [EntryKey]: number }, key: EntryKey, amount: number)
	local value = cents(amount)
	if value > 0 then
		totals[key] = (totals[key] or 0) + value
	end
end

-- Cumuls -> au plus `max` événements : les plus gros d'abord ; le reste de chaque flux est regroupé dans
-- "<flux>|Gameplay|Other". Pur (les cumuls d'entrée ne sont pas modifiés).
function AnalyticsRules.Collapse(totals: { [EntryKey]: number }, max: number): { Entry }
	local entries: { Entry } = {}
	for key, value in totals do
		local flow, transaction, sku = string.match(key, "^(%a+)|([^|]+)|(.+)$")
		if (flow == "Source" or flow == "Sink") and transaction and sku and value > 0 then
			table.insert(entries, {
				key = key,
				flow = flow :: any,
				transaction = transaction :: string,
				sku = sku :: string,
				cents = value,
			})
		end
	end
	table.sort(entries, function(a, b)
		if a.cents ~= b.cents then
			return a.cents > b.cents
		end
		return a.key < b.key
	end)
	local limit = math.max(2, math.floor(max))
	if #entries <= limit then
		return entries
	end
	local kept: { Entry } = {}
	local other: { [string]: number } = {}
	for index, entry in entries do
		if index <= limit - 2 then
			table.insert(kept, entry)
		else
			other[entry.flow] = (other[entry.flow] or 0) + entry.cents
		end
	end
	for _, flow in { "Source", "Sink" } do
		local value = other[flow]
		if value and value > 0 then
			table.insert(kept, {
				key = AnalyticsRules.Key(flow :: any, "Gameplay", "Other"),
				flow = flow :: any,
				transaction = "Gameplay",
				sku = "Other",
				cents = value,
			})
		end
	end
	return kept
end

-- Raison d'un mouvement d'argent (Types/Economy.MoneyReason, hors "Customer" et "Debug") -> (flux, type de
-- transaction Roblox, SKU). nil : non suivi.
local SOURCE_TYPES: { [string]: string } = table.freeze({
	Starting = "Onboarding",
	Objective = "Gameplay",
	StoryFind = "Gameplay",
	Refund = "Gameplay",
	DailyGift = "TimedReward",
	Offline = "TimedReward",
	Guide = "Gameplay",
	Quest = "Gameplay",
	Vip = "Gameplay",
	Race = "Gameplay",
	Tip = "Gameplay",
	Pack = "IAP", -- boutique Robux : prime du pack « Pionnier » (achat avec de l'argent réel)
})

function AnalyticsRules.Classify(reason: string, delta: number): (("Source" | "Sink")?, string?, string?)
	if reason == "Customer" or reason == "Debug" or typeof(delta) ~= "number" or delta ~= delta or delta == 0 then
		return nil, nil, nil
	end
	if delta > 0 then
		local transaction = SOURCE_TYPES[reason]
		if transaction == nil then
			return nil, nil, nil
		end
		return "Source", transaction, reason
	end
	-- Toute dépense en € est un achat dans le jeu (bâtiment, bouton, pastille, embauche, coffre, boutique…).
	return "Sink", "Shop", reason
end

-- Montant en euros AFFICHÉS pour AnalyticsService (DEC-126 : unités stockées / Config/MoneyDisplay.UnitsPerEuro, donc
-- euros entiers aujourd'hui ; avant DEC-126 : unités / 100, 2 décimales). Les événements d'après portent le marqueur
-- AnalyticsRules.MoneyUnit (CustomField02 des événements d'argent) : un tableau de bord sépare l'avant et l'après.
function AnalyticsRules.Euros(value: number): number
	return math.floor(cents(value)) / MoneyDisplay.UnitsPerEuro
end

-- Marqueur d'unité des événements d'argent (« euro-v2 » depuis DEC-126 ; absent sur les événements d'avant).
AnalyticsRules.MoneyUnit = MoneyDisplay.AnalyticsUnit

return table.freeze(AnalyticsRules)
