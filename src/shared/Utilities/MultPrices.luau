--!strict
-- MultPrices : interrupteur et table des prix des achats multiplicatifs (DEC-172, DEC-173 D(a)), lus par les règles de prix partagées (serveur ET affichage client). Propriétaire : lead-luau-developer.
--
-- - Ne requiert QUE des Config (Features, EconomyMult) : n'importe quelle règle de prix (UpgradeRules, CrewRules,
--   EconomyRules, SpotRules, V1Rules, SummitRules, VillageRules, AfterChaletRules) peut le requérir sans cycle.
-- - Enabled() = Features.MultiplicativeBuys (ÉTEINT : PriceOr rend toujours le prix d'avant, au centime près).
-- - PriceOr(clé, prix d'avant) : prix de Config/EconomyMult si le drapeau est allumé ET la clé y figure (ouvreur ou
--   achat), sinon le prix d'avant. Les clés suivent Types/Mult (StepKey, LevelKey...). Le client ne fixe jamais un prix :
--   le serveur relit ce module à chaque achat.
-- - PlaceOr(genre, prix d'avant) : prix de pose (« BUILD:<genre> » ou « LVL:<genre>#1 », DEC-178), mêmes règles.
-- - WithEnabled(on, corps) : TESTS seulement. Corps SYNCHRONE (aucun yield : rien d'autre ne tourne pendant le corps),
--   valeur rendue même si le corps échoue (l'erreur est relancée).

local EconomyMult = require(script.Parent.Parent.Config.EconomyMult)
local Features = require(script.Parent.Parent.Config.Features)

local MultPrices = {}

local PRICES: { [string]: number } = {}
for _, tier in (EconomyMult :: any).Tiers do
	if typeof(tier.Opener) == "string" then
		PRICES[tier.Opener] = tier.OpenerPrice
	end
	for index, key in tier.Keys or {} do
		PRICES[key] = tier.Prices[index]
	end
end
table.freeze(PRICES)

local override: boolean? = nil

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

-- Prix à débiter : celui de l'échelle (drapeau allumé, clé connue) ou `current` (le prix d'avant, inchangé).
function MultPrices.PriceOr(key: string, current: number): number
	if not MultPrices.Enabled() then
		return current
	end
	local price = PRICES[key]
	return if price ~= nil then price else current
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
	return if price ~= nil then price else current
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
