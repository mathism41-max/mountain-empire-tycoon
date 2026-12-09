--!strict
-- NextActionRules : « une amélioration à faire » de la carte « Bon retour » (DEC-111 point 18 corrigé) : choix de la prochaine action conseillée parmi les candidates (réparation, plaque, embauche, pastille, mission), seuil d'absence, codage de l'attribut répliqué. Pur. Propriétaire : lead-luau-developer.
--
-- Règle (le joueur sait tout de suite quoi faire en revenant, sans pas au sol ni guidage) :
-- 1. une réparation en attente (dernier boulon du téléski de Steve) passe avant tout ;
-- 2. sinon une action ABORDABLE avec l'argent en poche (gains de l'absence compris) : plaque, puis embauche, puis
--    pastille d'amélioration ; à genre égal, la moins chère ;
-- 3. sinon la même chose pas encore abordable (de quoi épargner), même ordre ;
-- 4. sinon la mission de l'histoire ouverte ; sinon rien (la carte ne montre pas la ligne).
-- Montrée seulement à un joueur qui REVIENT après au moins MinAbsenceSeconds (un saut de serveur n'est pas un retour).
--
-- API :
--   NextActionRules.MinAbsenceSeconds
--   NextActionRules.Pick(candidates, cents): Candidate?
--   NextActionRules.IsReturn(absenceSeconds): boolean
--   NextActionRules.Encode(candidate): string ; Decode(text): Candidate?
--   NextActionRules.IsValid(candidate): boolean

export type Kind = "Repair" | "Pad" | "Hire" | "Step" | "Mission"
-- `id` : plaque (identifiant de Config/EconomyProgression.Pads), poste (Tickets | Rental | Bar), pastille
-- (« <genre de l'objet>.<ligne> », ex. « TBar.Motor »), mission (identifiant de Config/Story) ; "" pour Repair.
-- `cost` : centimes (0 pour Repair et Mission).
export type Candidate = { kind: Kind, id: string, cost: number }

local NextActionRules = {}

NextActionRules.MinAbsenceSeconds = 300 -- 5 min : en deçà, ce n'est pas un retour (changement de serveur, plantage)
NextActionRules.MaxIdLength = 48

local RANK: { [string]: number } = { Pad = 1, Hire = 2, Step = 3 }
local KINDS: { [string]: boolean } = { Repair = true, Pad = true, Hire = true, Step = true, Mission = true }
local MAX_COST = 1e15

local function finiteCost(cost: unknown): boolean
	return typeof(cost) == "number" and cost == cost and cost >= 0 and cost <= MAX_COST and cost == math.floor(cost)
end

function NextActionRules.IsValid(candidate: unknown): boolean
	if typeof(candidate) ~= "table" then
		return false
	end
	local c = candidate :: any
	if typeof(c.kind) ~= "string" or not KINDS[c.kind] or typeof(c.id) ~= "string" or not finiteCost(c.cost) then
		return false
	end
	if #c.id > NextActionRules.MaxIdLength then
		return false
	end
	if c.kind == "Repair" then
		return c.id == ""
	end
	return string.match(c.id, "^[%w_][%w_%.]*$") ~= nil
end

local function better(a: Candidate, b: Candidate?): boolean
	if b == nil then
		return true
	end
	local ra, rb = RANK[a.kind] or 9, RANK[b.kind] or 9
	if ra ~= rb then
		return ra < rb
	end
	if a.cost ~= b.cost then
		return a.cost < b.cost
	end
	return a.id < b.id -- ordre stable
end

function NextActionRules.Pick(candidates: { Candidate }, cents: number): Candidate?
	local money = if typeof(cents) == "number" and cents == cents then math.max(0, cents) else 0
	local affordable: Candidate? = nil
	local saving: Candidate? = nil
	local mission: Candidate? = nil
	for _, candidate in candidates do
		if not NextActionRules.IsValid(candidate) then
			continue
		end
		if candidate.kind == "Repair" then
			return candidate
		elseif candidate.kind == "Mission" then
			if mission == nil or candidate.id < mission.id then
				mission = candidate
			end
		elseif candidate.cost <= money then
			if better(candidate, affordable) then
				affordable = candidate
			end
		elseif better(candidate, saving) then
			saving = candidate
		end
	end
	return affordable or saving or mission
end

function NextActionRules.IsReturn(absenceSeconds: number?): boolean
	return typeof(absenceSeconds) == "number"
		and absenceSeconds == absenceSeconds
		and absenceSeconds >= NextActionRules.MinAbsenceSeconds
end

function NextActionRules.Encode(candidate: Candidate): string
	return `{candidate.kind}|{candidate.id}|{math.floor(candidate.cost)}`
end

-- Lecture défensive de l'attribut (client) : nil si absent ou mal formé.
function NextActionRules.Decode(text: unknown): Candidate?
	if typeof(text) ~= "string" or #text > 96 then
		return nil
	end
	local kind, id, cost = string.match(text, "^(%a+)|([^|]*)|(%d+)$")
	if kind == nil or id == nil or cost == nil then
		return nil
	end
	local candidate = { kind = kind :: Kind, id = id, cost = tonumber(cost) or -1 }
	return if NextActionRules.IsValid(candidate) then candidate else nil
end

return table.freeze(NextActionRules)
