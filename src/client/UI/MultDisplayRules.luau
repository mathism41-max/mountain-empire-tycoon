--!strict
-- MultDisplayRules : règles PURES de l'affichage des achats qui multiplient la recette (DEC-172, DEC-173 variante D(a), lot 5 de docs/design/BRANCHEMENT_DEC172.md) : € par seconde affichés (× MultFactor), « +X €/s · +x % » d'une carte d'amélioration ou d'une plaque, clé d'achat d'une plaque. Propriétaire : ui-ux.
-- Spécification : docs/ui/HUD.md §14.6. Appliqué par UI/IncomeLine, UI/RefonteView (Income), UI/GainFx, UI/UpgradePanel,
-- UI/PadGuide. Aucune Instance : lit seulement la Config partagée (Utilities/MultRules, Utilities/MultPrices).
--
-- Affichage SEULEMENT : le serveur fixe les prix et la recette ; rien n'est envoyé.
-- - Drapeau Features.MultiplicativeBuys éteint : le serveur ne pose ni MultTier ni MultFactor. Scaled rend alors la
--   valeur reçue TELLE QUELLE (même objet : nil reste nil) et Active est faux : rien ne change à l'écran.
-- - € par seconde affichés = IncomePerMinute ÷ 60 × MultFactor (ClientContract : IncomePerMinute est AVANT le facteur).
-- - Ligne d'une carte ou d'une plaque (après le carnet seulement, phase « FreeBuild ») : gain = € par seconde affichés ×
--   m (part ajoutée de la clé, Gain ou Jump − 1 pour un ouvreur ; MultRules.Gain, arrondi vers le bas) et « +x % » (m,
--   arrondi vers le bas : 1 décimale sous 10 %, entier au-delà ; jamais « 0 » pour un vrai bonus).
-- - Clé montrée seulement si son bonus compte VRAIMENT à l'achat : palier déjà ouvert (palier de la clé <= MultTier), ou
--   ouvreur du palier suivant. Un achat d'un palier encore fermé ne montre rien de neuf (MultRules : il ne compte pas).
--
-- API :
--   MultDisplayRules.Factor(raw): number                       -- facteur valide (>= 1, borné), 1 sinon
--   MultDisplayRules.Scaled(incomePerMinute, factor): any       -- valeur × facteur (entier) ; facteur 1 : valeur inchangée
--   MultDisplayRules.Active(enabled, phase, tier): boolean      -- drapeau allumé, carnet reçu, MultTier publié
--   MultDisplayRules.Eligible(key, tier, config?): Slot?        -- place de la clé si son bonus compte à l'achat
--   MultDisplayRules.PercentText(bonus): string                 -- 0,0622 -> « 6,2 » ; 1,0306 -> « 103 » ; "" si rien
--   MultDisplayRules.Line(incomePerMinute, key, tier, config?): (string, string) -- (« +32 €/s », « 32 €/s ») ; DEC-191 : plus de %
--   MultDisplayRules.KeyForPad(padId): string?                 -- clé d'achat (Types/Mult) d'une plaque, nil sinon
--   MultDisplayRules.StepKey(kind, line, n): string            -- clé « UP:<genre>/<ligne>#<n> »

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Utilities = Shared:WaitForChild("Utilities")
local AfterChalet = require(Config:WaitForChild("AfterChalet"))
local EconomySummit = require(Config:WaitForChild("EconomySummit"))
local AfterChaletRules = require(Utilities:WaitForChild("AfterChaletRules"))
local Format = require(Utilities:WaitForChild("Format"))
local MultPrices = require(Utilities:WaitForChild("MultPrices"))
local MultRules = require(Utilities:WaitForChild("MultRules"))
local SummitRules = require(Utilities:WaitForChild("SummitRules"))
local V1Rules = require(Utilities:WaitForChild("V1Rules"))
local VillageLevelRules = require(Utilities:WaitForChild("VillageLevelRules"))
local VillageRules = require(Utilities:WaitForChild("VillageRules"))
local MultTypes = require(Shared:WaitForChild("Types"):WaitForChild("Mult"))

local IncomeLineRules = require(script.Parent:WaitForChild("IncomeLineRules"))
local Strings = require(script.Parent:WaitForChild("Strings"))

type MultSlot = MultTypes.MultSlot
type EconomyMultConfig = MultTypes.EconomyMultConfig

local T = Strings.Carnet.Income

local MultDisplayRules = {}

local MAX_SAFE = 2 ^ 53 - 1

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value > -math.huge and value < math.huge
end

function MultDisplayRules.Factor(raw: any): number
	if not finite(raw) or raw <= 1 then
		return 1
	end
	return math.min(raw, MultRules.MaxFactor)
end

-- Facteur 1 (drapeau éteint, attribut absent ou abîmé) : la valeur reçue est rendue telle quelle, au centime près.
function MultDisplayRules.Scaled(incomePerMinute: any, factor: any): any
	local f = MultDisplayRules.Factor(factor)
	if f == 1 or not finite(incomePerMinute) or incomePerMinute <= 0 then
		return incomePerMinute
	end
	return math.floor(math.min(incomePerMinute * f, MAX_SAFE))
end

function MultDisplayRules.Active(enabled: boolean, phase: any, tier: any): boolean
	return enabled == true and phase == "FreeBuild" and finite(tier) and tier >= 0
end

function MultDisplayRules.Eligible(key: any, tier: any, config: EconomyMultConfig?): MultSlot?
	if typeof(key) ~= "string" or not finite(tier) then
		return nil
	end
	local slot = MultRules.Slot(key, config)
	if slot == nil or not finite(slot.bonus) or slot.bonus <= 0 then
		return nil
	end
	if slot.tier <= tier or (slot.index == 0 and slot.tier == math.floor(tier) + 1) then
		return slot
	end
	return nil
end

local function digits(whole: number, tenth: number): string
	return if tenth == 0 then string.format("%d", whole) else string.format("%d,%d", whole, tenth)
end

function MultDisplayRules.PercentText(bonus: any): string
	if not finite(bonus) or bonus <= 0 then
		return ""
	end
	local pct = bonus * 100
	if pct >= 10 then
		return string.format("%d", math.floor(math.min(pct, 1e12) + 1e-9))
	end
	local tenths = math.max(1, math.floor(pct * 10 + 1e-9)) -- arrondi vers le bas, jamais « 0 » pour un vrai bonus
	return digits(tenths // 10, tenths % 10)
end

local function unitsPerEuro(): number
	return if typeof(Format.UnitsPerEuro) == "number" and Format.UnitsPerEuro > 0 then Format.UnitsPerEuro else 1
end

-- `incomePerMinute` : valeur DÉJÀ multipliée (Scaled). "" : clé absente, palier fermé ou bonus nul.
function MultDisplayRules.Line(incomePerMinute: any, key: any, tier: any, config: EconomyMultConfig?): (string, string)
	local slot = MultDisplayRules.Eligible(key, tier, config)
	if slot == nil then
		return "", ""
	end
	local pct = MultDisplayRules.PercentText(slot.bonus)
	if pct == "" then
		return "", ""
	end
	local perSecond = IncomeLineRules.Clean(incomePerMinute) / 60
	local gain = MultRules.Gain(perSecond, key :: string, config)
	if gain <= 0 then
		return Strings.Fill(T.MultPct, { pct = pct }), pct .. " %"
	end
	local amount = IncomeLineRules.RateAmount(gain / unitsPerEuro())
	-- DEC-191 : « +X €/s » seulement (2e valeur : texte de l'étiquette qui monte à l'achat, UI/MultPop).
	return Strings.Fill(T.MultLine, { amount = amount, pct = pct }), amount .. "/s"
end

function MultDisplayRules.StepKey(kind: string, line: string, n: number): string
	return MultPrices.StepKey(kind, line, n)
end

-- Plaques reconnues : V1 (« V1:<plaque> »), grand chalet (« GC:<bloc> »), après-chalet (« AC:<chalet>#<n> »), village
-- (« VIL:<plaque> »), lotissements (« LOT:<n> »), niveaux des commerces (« VLV:<niveau> »). Toute autre plaque : nil
-- (son panneau reste comme avant).
function MultDisplayRules.KeyForPad(padId: any): string?
	if typeof(padId) ~= "string" then
		return nil
	end
	local plate = V1Rules.ParsePadId(padId)
	if plate then
		return `V1:{plate}`
	end
	local blockIndex = SummitRules.ParsePadId(padId)
	if blockIndex then
		local block = EconomySummit.Blocks[blockIndex]
		return if block then `GC:{block.id}` else nil
	end
	local lot = VillageRules.ParseLotPadId(padId)
	if lot then
		return `LOT:{lot}`
	end
	local levelIndex = VillageLevelRules.ParsePadId(padId)
	if levelIndex then
		local spec: any = VillageLevelRules.Spec(levelIndex)
		return if spec and typeof(spec.id) == "string" then `VLV:{spec.id}` else nil
	end
	local villageIndex = VillageRules.ParsePadId(padId)
	if villageIndex then
		local spec: any = VillageRules.Plate(villageIndex)
		return if spec and typeof(spec.id) == "string" then `VIL:{spec.id}` else nil
	end
	local chalet, piece = AfterChaletRules.ParsePadId(padId)
	if chalet and piece then
		local name = AfterChalet.Order[chalet]
		return if name then `AC:{name}#{piece}` else nil
	end
	return nil
end

return table.freeze(MultDisplayRules)
