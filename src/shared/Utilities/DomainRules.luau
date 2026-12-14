--!strict
-- DomainRules : règles PURES du domaine agrandi de l'alpha (lot 2 : 2e et 3e piste, télésiège, forfait domaine, attractivité, plafond de visiteurs, lignes de ski). Propriétaire : lead-luau-developer.
-- Spec docs/design/PHASE4_ALPHA_SPEC.md §3 A1 ; valeurs : Config/EconomyAlpha (game-economy-designer) et
-- Config/Limits.Alpha ; interrupteur : Config/Features.AlphaDomain. Aucun service ni Instance ; testé hors Studio
-- (tests/unit/Domain.spec). Le serveur DÉCIDE avec ces règles (SlopeService, LiftService, VisitorService) ; le client
-- (BuildController) les applique pour l'aperçu et les grisés (indicatif).
--
-- Paramètre `alpha` (boolean?) de chaque règle : nil = Config/Features.AlphaDomain ; true / false force le mode (tests).
-- Mode prototype (alpha = false) : 1 piste, 1 téléski, aucun télésiège, forfait Economy.Prices.LiftPass, 40 visiteurs,
-- attractivité 1. Les plafonds de RECONSTRUCTION valent toujours ceux de l'alpha (Rebuild*) : remettre l'interrupteur
-- à false ne détruit ni ne rembourse aucun objet déjà construit.
--
-- Déblocages (spec A1 ; « ouverture du télésiège » lue comme « télésiège construit » : sinon la 3e piste, qui est
-- souvent la seule reliable au télésiège, ne pourrait jamais être tracée) :
--   2e piste  : objectif Welcome100Skiers réussi ;     télésiège : 2 pistes posées ;     3e piste : télésiège posé.
--   Au plus 1 téléski et 1 télésiège (2 remontées), 3 pistes.
-- Liaison : une remontée posée alors qu'AUCUNE autre n'existe doit être reliée à une piste existante (règle du
-- prototype) ; sinon elle peut être posée seule (le télésiège précède souvent sa piste). Une piste doit toujours être
-- reliée à une remontée existante (SlopeRules, inchangé).

local AlphaTypes = require(script.Parent.Parent.Types.Alpha)
local Economy = require(script.Parent.Parent.Config.Economy)
local EconomyAlpha = require(script.Parent.Parent.Config.EconomyAlpha)
local EconomyTypes = require(script.Parent.Parent.Types.Economy)
local Features = require(script.Parent.Parent.Config.Features)
local Limits = require(script.Parent.Parent.Config.Limits)
local MultPrices = require(script.Parent.MultPrices)
local Station = require(script.Parent.Parent.Types.Station)
local StationRules = require(script.Parent.StationRules)

type ActionError = Station.ActionError
type DomainState = AlphaTypes.DomainState
type DomainSlope = AlphaTypes.DomainSlope
type DomainLift = AlphaTypes.DomainLift
type DomainLines = AlphaTypes.DomainLines
type DomainNeed = AlphaTypes.DomainNeed
type ObjectiveSpec = EconomyTypes.ObjectiveSpec

-- Caractéristiques d'un genre de remontée (prix niv. 1 en centimes, longueurs en mètres).
export type LiftSpec = { cost: number, minLength: number, maxLength: number }

local ATTRACT = EconomyAlpha.Attract
local EPSILON = 1e-9

local DomainRules = {}

-- Objectif qui débloque la 2e piste (objectif 10 du prototype, spec A1).
DomainRules.SecondSlopeObjective = "Welcome100Skiers"

local LIFT_SPECS: { [string]: LiftSpec } = table.freeze({
	TBar = table.freeze({
		cost = Economy.Lift.Cost,
		minLength = Economy.Lift.MinLength,
		maxLength = Economy.Lift.MaxLength,
	}),
	Chair = table.freeze({
		cost = EconomyAlpha.Chair.Cost,
		minLength = EconomyAlpha.Chair.MinLength,
		maxLength = EconomyAlpha.Chair.MaxLength,
	}),
})

function DomainRules.Enabled(alpha: boolean?): boolean
	if alpha == nil then
		return Features.AlphaDomain
	end
	return alpha
end

-- ===== Plafonds =====

function DomainRules.MaxSlopes(alpha: boolean?): number
	return if DomainRules.Enabled(alpha) then Limits.Alpha.MaxSlopes else Limits.MaxSlopes
end

function DomainRules.MaxLifts(alpha: boolean?): number
	return if DomainRules.Enabled(alpha) then Limits.Alpha.MaxLifts else Limits.MaxLifts
end

-- Remontées de ce genre au plus (0 pour un genre inconnu, et pour le télésiège hors alpha).
function DomainRules.MaxOfKind(kind: string, alpha: boolean?): number
	local on = DomainRules.Enabled(alpha)
	if kind == "TBar" then
		return if on then Limits.Alpha.MaxTBars else Limits.MaxLifts
	elseif kind == "Chair" then
		return if on then Limits.Alpha.MaxChairlifts else 0
	end
	return 0
end

-- Plafonds de reconstruction (sauvegarde relue) : le plus grand des deux modes, quel que soit l'interrupteur.
DomainRules.RebuildMaxSlopes = math.max(Limits.MaxSlopes, Limits.Alpha.MaxSlopes)
DomainRules.RebuildMaxLifts = math.max(Limits.MaxLifts, Limits.Alpha.MaxLifts)

function DomainRules.RebuildMaxOfKind(kind: string): number
	return math.max(DomainRules.MaxOfKind(kind, false), DomainRules.MaxOfKind(kind, true))
end

-- ===== Remontées =====

-- nil pour un genre inconnu.
function DomainRules.LiftSpec(kind: unknown): LiftSpec?
	return if typeof(kind) == "string" then LIFT_SPECS[kind] else nil
end

-- DEC-178 : prix de POSE d'une remontée de genre `kind` (serveur LiftRules.Evaluate ET affichage client). Drapeau
-- MultiplicativeBuys allumé : prix de l'échelle « LVL:<genre>#1 » (pose du télésiège : achat du palier 1) pour la PREMIÈRE
-- remontée du genre ; `secondary` (il y en a déjà une) : prix d'avant (le bonus « LVL: » ne compte que la première,
-- comme EconomyRules.UpgradeCost). Drapeau éteint : LiftSpec(kind).cost, au centime près. nil : genre inconnu.
function DomainRules.LiftPlaceCost(kind: unknown, secondary: boolean?): number?
	local spec = DomainRules.LiftSpec(kind)
	if spec == nil then
		return nil
	end
	if secondary == true then
		return spec.cost
	end
	return MultPrices.PlaceOr(kind :: string, spec.cost)
end

-- Une remontée du genre `kind` est-elle déjà posée (comptes de CountKinds) ? La suivante n'est alors pas la première.
function DomainRules.HasLiftOfKind(kind: unknown, tbars: number, chairs: number): boolean
	if kind == "Chair" then
		return chairs > 0
	end
	return kind == "TBar" and tbars > 0
end

-- Nombre de téléskis et de télésièges d'une liste de remontées (genre inconnu : ignoré).
function DomainRules.CountKinds(lifts: { any }): (number, number)
	local tbars, chairs = 0, 0
	for _, lift in lifts do
		if lift.kind == "TBar" then
			tbars += 1
		elseif lift.kind == "Chair" then
			chairs += 1
		end
	end
	return tbars, chairs
end

-- Pose d'une remontée de genre `kind` : refus de plafond ou de déblocage (nil = permise), et condition manquante.
-- Ordre : Invalid (genre inconnu), Locked (télésiège hors alpha), Cap (total, puis par genre), Locked (2 pistes).
function DomainRules.LiftRefusal(
	kind: unknown,
	slopeCount: number,
	tbars: number,
	chairs: number,
	alpha: boolean?
): (ActionError?, DomainNeed?)
	if DomainRules.LiftSpec(kind) == nil then
		return "Invalid", nil
	end
	local on = DomainRules.Enabled(alpha)
	if kind == "Chair" and not on then
		return "Locked", "AlphaOff"
	end
	if tbars + chairs >= DomainRules.MaxLifts(alpha) then
		return "Cap", nil
	end
	local count = if kind == "Chair" then chairs else tbars
	if count >= DomainRules.MaxOfKind(kind :: string, alpha) then
		return "Cap", nil
	end
	if kind == "Chair" and slopeCount < 2 then
		return "Locked", "SecondSlope"
	end
	return nil, nil
end

-- Une remontée posée alors qu'aucune autre n'existe doit être reliée à une piste existante (prototype).
function DomainRules.LiftNeedsLink(otherLifts: number): boolean
	return otherLifts <= 0
end

-- ===== Pistes =====

-- Pose d'une piste : refus de plafond ou de déblocage (nil = permise), et condition manquante. `objectiveDone` :
-- objectif réussi ? (serveur : ObjectiveService.IsCompleted ; client : attribut ObjectivesDone).
function DomainRules.SlopeRefusal(
	slopeCount: number,
	chairs: number,
	objectiveDone: (string) -> boolean,
	alpha: boolean?
): (ActionError?, DomainNeed?)
	if slopeCount >= DomainRules.MaxSlopes(alpha) then
		return "Cap", nil
	end
	if not DomainRules.Enabled(alpha) or slopeCount == 0 then
		return nil, nil
	end
	if slopeCount == 1 and not objectiveDone(DomainRules.SecondSlopeObjective) then
		return "Locked", "Welcome100Skiers"
	end
	if slopeCount >= 2 and chairs < 1 then
		return "Locked", "Chairlift"
	end
	return nil, nil
end

-- ===== Lignes, attractivité, forfait =====

local function linked(slope: DomainSlope, lift: DomainLift): boolean
	return StationRules.IsLinked(slope.points, lift)
end

-- Pistes reliées à au moins une remontée (ordre de la liste). Seules elles comptent pour l'attractivité.
function DomainRules.CountedSlopes(domain: DomainState): { DomainSlope }
	local list: { DomainSlope } = {}
	for _, slope in domain.slopes do
		for _, lift in domain.lifts do
			if linked(slope, lift) then
				table.insert(list, slope)
				break
			end
		end
	end
	return list
end

-- Remontées en service : reliées à au moins une piste (forfait domaine).
function DomainRules.OperatingLifts(domain: DomainState): number
	local count = 0
	for _, lift in domain.lifts do
		for _, slope in domain.slopes do
			if linked(slope, lift) then
				count += 1
				break
			end
		end
	end
	return count
end

-- Lignes de ski. Téléski : celui de niveau le plus haut (puis le premier), et sa plus longue piste reliée.
-- Télésiège : le premier, et sa plus longue piste reliée AUTRE que celle du téléski (sinon la même : les deux
-- lignes partagent la piste). Égalité de longueur : la première de la liste. Sans piste reliée : pas de ligne.
function DomainRules.Lines(domain: DomainState): DomainLines
	local tbar: DomainLift? = nil
	local chair: DomainLift? = nil
	for _, lift in domain.lifts do
		if lift.kind == "TBar" then
			if tbar == nil or lift.level > tbar.level then
				tbar = lift
			end
		elseif lift.kind == "Chair" and chair == nil then
			chair = lift
		end
	end
	local function longest(lift: DomainLift, avoid: DomainSlope?): DomainSlope?
		local best: DomainSlope? = nil
		for _, slope in domain.slopes do
			if slope ~= avoid and linked(slope, lift) and (best == nil or slope.lengthMeters > best.lengthMeters) then
				best = slope
			end
		end
		return best
	end
	local lines: DomainLines = {}
	local tbarSlope = if tbar then longest(tbar) else nil
	if tbar and tbarSlope then
		lines.tbar = { lift = tbar, slope = tbarSlope }
	end
	if chair then
		local chairSlope = longest(chair, tbarSlope)
		if chairSlope == nil and tbarSlope ~= nil and linked(tbarSlope, chair) then
			chairSlope = tbarSlope
		end
		if chairSlope then
			lines.chair = { lift = chair, slope = chairSlope }
		end
	end
	return lines
end

-- Bonus de longueur d'une piste : +LengthPer50m par tranche ENTIÈRE de 50 m au-delà de LengthFreeMeters, au plus
-- LengthMaxPerSlope (spec A1 : correction du déséquilibre « piste courte »).
function DomainRules.LengthBonus(lengthMeters: number): number
	if lengthMeters ~= lengthMeters then
		return 0
	end
	local over = lengthMeters - ATTRACT.LengthFreeMeters
	if over <= 0 then
		return 0
	end
	return math.min(ATTRACT.LengthMaxPerSlope, math.floor(over / 50 + EPSILON) * ATTRACT.LengthPer50m)
end

local function distinctColors(slopes: { DomainSlope }): number
	local seen: { [string]: boolean } = {}
	local count = 0
	for _, slope in slopes do
		if not seen[slope.difficulty] then
			seen[slope.difficulty] = true
			count += 1
		end
	end
	return count
end

-- Télésiège en service (relié à au moins une piste).
function DomainRules.ChairOpen(domain: DomainState): boolean
	for _, lift in domain.lifts do
		if lift.kind == "Chair" then
			for _, slope in domain.slopes do
				if linked(slope, lift) then
					return true
				end
			end
		end
	end
	return false
end

-- Multiplicateur d'arrivées du domaine (multiplie 2 + 0,04 x réputation), arrondi au dix-millième :
-- 1 + 2e piste (autre couleur parmi les pistes comptées : +0,30 ; toutes de même couleur : +0,10) + 3e piste (+0,15)
-- + télésiège en service (+0,50) + bonus de longueur de chaque piste comptée. Hors alpha : 1.
function DomainRules.Attractiveness(domain: DomainState, alpha: boolean?): number
	if not DomainRules.Enabled(alpha) then
		return 1
	end
	local counted = DomainRules.CountedSlopes(domain)
	local value = 1
	if #counted >= 2 then
		value += if distinctColors(counted) >= 2 then ATTRACT.SecondSlopeOtherColor else ATTRACT.SecondSlopeSameColor
	end
	if #counted >= 3 then
		value += ATTRACT.ThirdSlope
	end
	if DomainRules.ChairOpen(domain) then
		value += ATTRACT.Chairlift
	end
	for _, slope in counted do
		value += DomainRules.LengthBonus(slope.lengthMeters)
	end
	return math.round(value * 10_000) / 10_000
end

-- Forfait domaine (centimes) selon les remontées en service. Hors alpha : Economy.Prices.LiftPass.
function DomainRules.PassPrice(operatingLifts: number, alpha: boolean?): number
	if not DomainRules.Enabled(alpha) then
		return Economy.Prices.LiftPass
	end
	return if operatingLifts >= 2 then EconomyAlpha.LiftPass.TwoLifts else EconomyAlpha.LiftPass.OneLift
end

-- Plafond de visiteurs simulés par vallée.
function DomainRules.MaxSimulated(alpha: boolean?): number
	return if DomainRules.Enabled(alpha) then EconomyAlpha.Visitors.MaxSimulated else Economy.Visitors.MaxSimulated
end

-- ===== Objectifs (accroche des objectifs 11 et 13 de la spec ; aucun n'est configuré au lot 2) =====

-- Conditions évaluées ici (VisitorService, chaque seconde) ; false pour toute autre condition.
local OBJECTIVE_CONDITIONS: { [string]: boolean } =
	table.freeze({ SlopeCount = true, SlopeColors = true, ChairOpen = true })
DomainRules.ObjectiveConditions = OBJECTIVE_CONDITIONS

function DomainRules.ObjectiveMet(spec: ObjectiveSpec, domain: DomainState): boolean
	local threshold = spec.threshold or 0
	if spec.condition == "SlopeCount" then
		return #DomainRules.CountedSlopes(domain) >= threshold
	elseif spec.condition == "SlopeColors" then
		return distinctColors(DomainRules.CountedSlopes(domain)) >= threshold
	elseif spec.condition == "ChairOpen" then
		return DomainRules.ChairOpen(domain)
	end
	return false
end

return table.freeze(DomainRules)
