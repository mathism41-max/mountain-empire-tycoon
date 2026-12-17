--!strict
-- MultPrices : interrupteur et table des prix des achats multiplicatifs (DEC-172, DEC-173 D(a)), lus par les règles de prix partagées (serveur ET affichage client). Propriétaire : lead-luau-developer.
--
-- - Ne requiert QUE des Config (Features, EconomyMult) : n'importe quelle règle de prix (UpgradeRules, CrewRules,
--   EconomyRules, SpotRules, V1Rules, SummitRules, VillageRules, AfterChaletRules) peut le requérir sans cycle.
-- - Enabled() = Features.MultiplicativeBuys (ÉTEINT : PriceOr rend toujours le prix d'avant, au centime près).
-- - PriceOr(clé, prix d'avant) : prix de Config/EconomyMult si le drapeau est allumé ET la clé y figure (ouvreur ou
--   achat), sinon le prix d'avant. Les clés suivent Types/Mult (StepKey, LevelKey...). Le client ne fixe jamais un prix :
--   le serveur relit ce module à chaque achat.
-- - Sellable(clé, palier ouvert) : test PS5 du 14/12, option A cachée (clé d'un palier fermé ni vendue ni affichée) ;
--   SaleTier, TierFromAttribute (client). Une seule règle : les règles de prix et les services la lisent toutes ici.
-- - PlaceOr(genre, prix d'avant) : prix de pose (« BUILD:<genre> » ou « LVL:<genre>#1 », DEC-178), mêmes règles.
-- - WithEnabled(on, corps) : TESTS seulement. Corps SYNCHRONE (aucun yield : rien d'autre ne tourne pendant le corps),
--   valeur rendue même si le corps échoue (l'erreur est relancée).

local EconomyMult = require(script.Parent.Parent.Config.EconomyMult)
local Features = require(script.Parent.Parent.Config.Features)
local Limits = require(script.Parent.Parent.Config.Limits)

local MultPrices = {}

-- Audit du 17/12 (point B) : plafond de la référence hors ligne (centimes / min) de l'économie multiplicative, à UN
-- seul endroit : le calcul (OfflineService) ET la relecture de la sauvegarde (AlphaSave) lisent la même valeur. Avant,
-- la relecture gardait l'ancien plafond (15 000 €/min) et rabotait la référence à chaque reconnexion.
-- Garde-fou (DEC-183) : 8 h d'absence ne dépassent jamais Limits.MaxCents.
local OFFLINE_REF_CAP = math.floor(Limits.MaxCents / (8 * 60))

function MultPrices.OfflineRefCap(): number
	return OFFLINE_REF_CAP
end

local PRICES: { [string]: number } = {}
-- Test PS5 du 14/12 (option A cachée, créateur) : palier qu'il faut avoir OUVERT pour acheter la clé. Ouvreur du palier p :
-- p - 1 ; achat du palier p : p. Clé hors échelle : absente (jamais verrouillée par cette règle).
local SALE_TIER: { [string]: number } = {}
for _, tier in (EconomyMult :: any).Tiers do
	if typeof(tier.Opener) == "string" then
		PRICES[tier.Opener] = tier.OpenerPrice
		SALE_TIER[tier.Opener] = tier.Tier - 1
	end
	for index, key in tier.Keys or {} do
		PRICES[key] = tier.Prices[index]
		SALE_TIER[key] = tier.Tier
	end
end
-- DEC-183 : étages du grand chalet (achats à part, vendus à partir de SaleTier).
for _, floor in (EconomyMult :: any).Chalet or {} do
	PRICES[floor.Key] = floor.Price
	SALE_TIER[floor.Key] = floor.SaleTier
end
table.freeze(PRICES)
table.freeze(SALE_TIER)

local override: boolean? = nil

-- DEC-183 (2026-12-15, Mathis) : « prix du niveau actuel ». Un achat laissé derrière (ou un objet hors échelle : 2e guichet,
-- apparences, bâtiments à clients) ne coûte jamais moins que le PLANCHER du joueur = prix de l'échelle à son rang actuel
-- (MultRules.FloorCents, attribut joueur MultFloor posé par EconomyService, lu par le serveur ET le client : même prix
-- affiché et débité). Le plancher est lié au FIL d'exécution (coroutine) qui calcule le prix : PlayerDataService.GetProfile
-- le pose pour le joueur lu (serveur) ; le client pose un plancher par défaut (un seul joueur). Aucun plancher : prix d'avant.
-- Un prix 0 (cadeau) reste 0. Les remboursements se calculent SANS plancher (Unfloored).
local floors: { [thread]: number | false } = setmetatable({} :: any, { __mode = "k" })
local defaultFloor: number? = nil

local function validFloor(value: unknown): number?
	if typeof(value) == "number" and value == value and value > 0 and value < math.huge then
		return math.floor(value)
	end
	return nil
end

-- Serveur : plancher du joueur dont le profil vient d'être lu, pour le fil courant (nil : aucun plancher).
function MultPrices.BindFloor(cents: unknown)
	floors[coroutine.running()] = validFloor(cents) or false
end

-- Client : plancher du joueur local (attribut MultFloor), utilisé quand le fil n'en a pas.
function MultPrices.SetDefaultFloor(cents: unknown)
	defaultFloor = validFloor(cents)
end

function MultPrices.CurrentFloor(): number?
	local bound = floors[coroutine.running()]
	if bound == false then
		return nil
	end
	return bound or defaultFloor
end

-- Prix relevé au plancher (drapeau allumé, prix > 0) ; sinon `price` tel quel.
function MultPrices.Floored(price: number): number
	if not MultPrices.Enabled() or typeof(price) ~= "number" or price ~= price or price <= 0 then
		return price
	end
	local floor = MultPrices.CurrentFloor()
	return if floor ~= nil and floor > price then floor else price
end

-- Corps SANS plancher (remboursements, prix de reconstruction) ; synchrone ou non, le plancher du fil est rendu après.
function MultPrices.Unfloored<T>(body: () -> T): T
	local co = coroutine.running()
	local previous = floors[co]
	floors[co] = false
	local ok, result = pcall(body)
	floors[co] = previous
	if not ok then
		error(result, 0)
	end
	return result
end

function MultPrices.Enabled(): boolean
	if override ~= nil then
		return override
	end
	return Features.MultiplicativeBuys == true
end

-- Prix de la Config pour cette clé, quel que soit le drapeau ; nil : clé hors échelle.
function MultPrices.Lookup(key: string): number?
	return PRICES[key]
end

-- Test PS5 du 14/12 (option A cachée) : palier à ouvrir pour vendre `key` (ouvreur du palier p : p - 1 ; achat : p) ; nil
-- hors échelle.
function MultPrices.SaleTier(key: string): number?
	return SALE_TIER[key]
end

-- Test PS5 du 14/12 (option A cachée, créateur) : une clé de l'échelle dont le palier n'est pas ouvert n'est NI vendue NI
-- affichée. `openTier` = palier ouvert du joueur (serveur : MultRules.OpenTier(profil) ; client : TierFromAttribute de
-- l'attribut MultTier). Vrai : drapeau éteint, `openTier` nil (appelant d'avant), clé hors échelle, ou palier atteint.
function MultPrices.Sellable(key: string, openTier: number?): boolean
	if openTier == nil or not MultPrices.Enabled() then
		return true
	end
	local need = SALE_TIER[key]
	return need == nil or (openTier == openTier and openTier >= need)
end

-- Affichage d'une ligne de pastilles (test PS5 du 14/12) : dernière pastille montrée = plus grand n <= `total` tel que les
-- pastilles `current` + 1 .. n de la ligne soient toutes vendables au palier `openTier` (au moins `current`). `openTier`
-- nil ou drapeau éteint : `total` (rien ne change).
function MultPrices.SellableSteps(kind: string, line: string, current: number, total: number, openTier: number?): number
	if openTier == nil or not MultPrices.Enabled() then
		return total
	end
	local last = math.max(0, math.floor(current))
	while last < total and MultPrices.Sellable(MultPrices.StepKey(kind, line, last + 1), openTier) do
		last += 1
	end
	return last
end

-- Client : palier ouvert lu dans l'attribut MultTier (EconomyService). nil drapeau éteint (aucun filtre) ; attribut absent
-- ou abîmé : 0 (fermé par défaut : seules les clés du palier 0, c'est-à-dire le carnet, restent visibles).
function MultPrices.TierFromAttribute(value: unknown): number?
	if not MultPrices.Enabled() then
		return nil
	end
	if typeof(value) ~= "number" or value ~= value or value < 0 or value == math.huge then
		return 0
	end
	return math.floor(value)
end

-- Client : palier ouvert du joueur (attribut « MultTier » = ClientContract.PlayerAttributes.MultTier, contrôlé par
-- MultTierLock.spec), pour les listes de plaques et de pastilles. nil drapeau éteint.
MultPrices.TierAttribute = "MultTier"

function MultPrices.ClientOpenTier(player: Player): number?
	return MultPrices.TierFromAttribute(player:GetAttribute(MultPrices.TierAttribute))
end

-- Prix à débiter : celui de l'échelle (drapeau allumé, clé connue) ou `current` (le prix d'avant, inchangé).
function MultPrices.PriceOr(key: string, current: number): number
	if not MultPrices.Enabled() then
		return current
	end
	local price = PRICES[key]
	return MultPrices.Floored(if price ~= nil then price else current)
end

-- DEC-178 : prix de POSE d'un objet de genre `kind` (`current` = prix d'avant) : clé « BUILD:<genre> » (bâtiments) ou
-- « LVL:<genre>#1 » (remontées : une remontée posée a level = 1, MultRules lit `level >= 1` ; pose du télésiège).
-- Drapeau éteint ou aucune clé : `current`. L'appelant passe le prix d'avant pour un objet qui n'est pas le premier
-- de son genre (le bonus « LVL: » ne compte que le premier, lot 5 point 1).
function MultPrices.PlaceOr(kind: string, current: number): number
	if not MultPrices.Enabled() then
		return current
	end
	local price = PRICES[`BUILD:{kind}`] or PRICES[`LVL:{kind}#1`]
	return MultPrices.Floored(if price ~= nil then price else current)
end

-- Clés (Types/Mult). n = rang de l'achat (la n-ième pastille, le niveau n, la n-ième qualité).
function MultPrices.StepKey(kind: string, line: string, n: number): string
	return `UP:{kind}/{line}#{n}`
end

function MultPrices.LevelKey(kind: string, level: number): string
	return `LVL:{kind}#{level}`
end

function MultPrices.HireKey(post: string): string
	return `CREW:{post}/Hire`
end

function MultPrices.TraitKey(post: string, trait: string, n: number): string
	return `CREW:{post}/{trait}#{n}`
end

function MultPrices.BuildKey(kind: string): string
	return `BUILD:{kind}`
end

-- TESTS : exécute `body` avec le drapeau forcé à `on`, puis rend la valeur d'avant (même si `body` échoue).
function MultPrices.WithEnabled(on: boolean, body: () -> ())
	local before = override
	override = on
	local ok, err = pcall(body)
	override = before
	if not ok then
		error(err, 0)
	end
end

return table.freeze(MultPrices)
