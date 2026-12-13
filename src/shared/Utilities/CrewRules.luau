--!strict
-- CrewRules : règles PURES des employés de la refonte (postes Guichet / Location / Buvette, ARBRE §3.5, DEC-047) : ouverture d'un poste, prix d'embauche et de qualité remisés, débit d'un poste, patience au guichet, attribut Crew. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/RefonteB2.spec. Appliqué par CrewService et VisitorService.
-- Pas de salaire au prototype. Configuration injectable ; par défaut Config/EconomyProgression.

local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
local EconomyVillage = require(script.Parent.Parent.Config.EconomyVillage)
local MultPrices = require(script.Parent.MultPrices)
local Refonte = require(script.Parent.Parent.Types.Refonte)
local UpgradeRules = require(script.Parent.UpgradeRules)

type ProgressionConfig = EconomyProgression.ProgressionConfig
type CrewRecord = Refonte.CrewRecord
type CrewData = Refonte.CrewData

-- Ce que le serveur sait des conditions d'ouverture (Staff.<poste>.Unlock).
export type OpenContext = {
	rentalLevel: number, -- niveau de la location la plus haute (0 = aucune)
	barCounter: boolean, -- comptoir de la buvette réparé (pastille « Opens » de la buvette ou café posé)
}

-- Entrées de la patience au guichet (DEC-046 point 2, ARBRE §3.6).
export type PatienceContext = {
	everHired: boolean, -- au moins un poste a été embauché un jour
	neverLeaves: boolean, -- ACC_SB « La file d'Émile » : patience infinie
	kindness: number, -- pastilles Amabilité du guichet
	upgradeSeconds: number, -- pastilles « Confort de la file » (CounterPatience)
	treeSeconds: number, -- arbre, déjà plafonné (SkillTreeRules.CounterPatienceBonus)
	-- Village (DEC-063, VILLAGE.md §5.4) : secondes du poste de secours (env.village.counterPatienceSeconds, 0 ou nil
	-- sans lui), ajoutées sans jamais faire dépasser EconomyVillage.RescuePatienceCap (80 s) à cause du poste.
	villageSeconds: number?,
}

local CrewRules = {}

local DEFAULT = EconomyProgression
local POST_ORDER: { Refonte.StaffPost } = { "Tickets", "Rental", "Bar" }
CrewRules.PostOrder = table.freeze(POST_ORDER)

function CrewRules.IsHired(record: CrewRecord?): boolean
	return record ~= nil and record.hired
end

-- « 1re embauche » faite (un poste, n'importe lequel, embauché) : la patience du guichet devient finie.
function CrewRules.EverHired(crew: CrewData): boolean
	for _, record in crew do
		if record.hired then
			return true
		end
	end
	return false
end

function CrewRules.IsOpen(post: string, context: OpenContext, config: ProgressionConfig?): boolean
	local spec = (config or DEFAULT).Staff[post]
	if spec == nil then
		return false
	end
	local unlock = spec.Unlock
	if unlock == nil then
		return true
	elseif unlock == "RentalLevel2" then
		return context.rentalLevel >= 2
	elseif unlock == "CafeCounter" then
		return context.barCounter
	end
	return false
end

-- Prix d'embauche remisé (HireDiscount de l'arbre, plafonné), arrondi à 0,10 €. nil si poste inconnu.
-- DEC-172 / DEC-173 (lot 3) : Config par défaut, drapeau allumé : prix de l'échelle (« CREW:<poste>/Hire ») s'il existe.
function CrewRules.HirePrice(post: string, totals: { [string]: number }, config: ProgressionConfig?): number?
	local spec = (config or DEFAULT).Staff[post]
	if spec == nil then
		return nil
	end
	local listed = if config == nil then MultPrices.PriceOr(MultPrices.HireKey(post), spec.HireCost) else spec.HireCost
	return UpgradeRules.Discounted(listed, totals.HireDiscount or 0)
end

local function stepsOf(spec: Refonte.StaffPostConfig, trait: string): { number }?
	if trait == "Speed" then
		return spec.SpeedSteps
	elseif trait == "Kindness" then
		return spec.KindnessSteps
	elseif trait == "Extra" then
		return spec.ExtraSteps
	end
	return nil
end

-- Pastille suivante d'une qualité : (accepté, refus, prix remisé, pastilles après l'achat).
-- Refus : "Invalid" (poste ou qualité inconnus), "Locked" (poste non embauché), "Cap" (qualité pleine).
function CrewRules.CheckTrain(
	post: string,
	trait: string,
	record: CrewRecord?,
	totals: { [string]: number },
	config: ProgressionConfig?
): (boolean, string?, number?, number?)
	local spec = (config or DEFAULT).Staff[post]
	local steps = if spec then stepsOf(spec, trait) else nil
	if spec == nil or steps == nil then
		return false, "Invalid", nil, nil
	end
	if record == nil or not record.hired then
		return false, "Locked", nil, nil
	end
	local current = math.max(0, math.floor(record.traits[trait] or 0))
	if current >= #steps then
		return false, "Cap", nil, nil
	end
	-- DEC-172 / DEC-173 (lot 3) : prix de l'échelle (« CREW:<poste>/<qualité>#<n> ») drapeau allumé, Config par défaut.
	local listed = steps[current + 1]
	if config == nil then
		listed = MultPrices.PriceOr(MultPrices.TraitKey(post, trait, current + 1), listed)
	end
	return true, nil, UpgradeRules.Discounted(listed, totals.StaffUpgradeDiscount or 0), current + 1
end

-- Employés au poste : 1 + Renfort si embauché, 0 sinon.
function CrewRules.StaffCount(record: CrewRecord?): number
	if record == nil or not record.hired then
		return 0
	end
	return 1 + math.max(0, math.floor(record.traits.Extra or 0))
end

-- Clients/min encaissés au poste : base × employés × équipement (produit des pastilles CounterSpeed) ×
-- (1 + Rapidité × SpeedPerStep) × (1 + arbre StaffSpeed). 0 si personne.
-- Arbre v2 (ACC_06, « le saisonnier ») : `helper` = part d'un caissier EN PLUS (arbre CounterHelper, déjà plafonné à
-- 0,30), seulement quand le poste est tenu (il encaisse à côté de Léa) ; borné ici à [0 ; 0,30].
function CrewRules.PostRate(
	post: string,
	record: CrewRecord?,
	equipment: number,
	treeSpeed: number,
	config: ProgressionConfig?,
	helper: number?
): number
	local spec = (config or DEFAULT).Staff[post]
	local count = CrewRules.StaffCount(record)
	if spec == nil or count <= 0 or record == nil then
		return 0
	end
	local speed = math.max(0, math.floor(record.traits.Speed or 0))
	local extra = if helper ~= nil and helper == helper then math.clamp(helper, 0, 0.30) else 0
	return spec.BaseRatePerMinute
		* (count + extra)
		* math.max(0, equipment)
		* (1 + speed * spec.SpeedPerStep)
		* (1 + math.max(0, treeSpeed))
end

-- Poste de secours (VILLAGE.md §5.4, DEC-063) : secondes ajoutées à une patience `base` (sans le poste) :
-- min(seconds, max(0, cap − base)) ; rien si la patience est infinie (base <= 0). Ne retire jamais rien.
function CrewRules.RescueBonus(base: number, seconds: number?, cap: number?): number
	local s = seconds or 0
	if base <= 0 or s ~= s or s <= 0 then
		return 0
	end
	return math.min(s, math.max(0, (cap or EconomyVillage.RescuePatienceCap) - base))
end

-- DEC-064 : effet cumulé des `count` premières pastilles d'Amabilité (une valeur par pastille, Config
-- KindnessPatiencePerStep / KindnessAcceptPerStep) ; liste absente : 0. `count` borné à 0..#perStep.
function CrewRules.KindnessSum(perStep: { number }?, count: number): number
	if perStep == nil or count ~= count then
		return 0
	end
	local total = 0
	for index = 1, math.clamp(math.floor(count), 0, #perStep) do
		total += perStep[index]
	end
	return total
end

-- Patience au guichet (s) ; 0 = infinie (avant la 1re embauche, ou ACC_SB). Le poste de secours du village s'ajoute
-- après toutes les autres sources (RescueBonus).
function CrewRules.CounterPatience(context: PatienceContext, config: ProgressionConfig?): number
	local c = config or DEFAULT
	if not context.everHired or context.neverLeaves then
		return 0
	end
	local base = c.Patience.AfterHireSeconds
		+ CrewRules.KindnessSum(c.Staff.Tickets.KindnessPatiencePerStep, math.max(0, context.kindness))
		+ math.max(0, context.upgradeSeconds)
		+ math.max(0, context.treeSeconds)
	return base + CrewRules.RescueBonus(base, context.villageSeconds)
end

-- Attribut Crew : « Poste=embauché(0|1):Speed:Kindness:Extra », postes dans l'ordre Tickets, Rental, Bar.
function CrewRules.Attribute(crew: CrewData): string
	local parts: { string } = {}
	for _, post in POST_ORDER do
		local record = crew[post]
		if record then
			local t = record.traits
			table.insert(
				parts,
				`{post}={if record.hired then 1 else 0}:{t.Speed or 0}:{t.Kindness or 0}:{t.Extra or 0}`
			)
		end
	end
	return table.concat(parts, ",")
end

return table.freeze(CrewRules)
