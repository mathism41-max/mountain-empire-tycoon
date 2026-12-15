--!strict
-- VillageLevelRules : règles PURES des niveaux 2 et 3 des commerces du village (DEC-087) : sauvegarde `vn`, niveau d'un commerce, plaques visibles (une par commerce, grise avant le N-ième client), achat, parts et prix qui remplacent ceux du niveau d'avant (1re étape d'un niveau en 2 étapes : moitié du gain), beauté du village, assainissement. Propriétaire : lead-luau-developer.
--
-- Spec : docs/design/VILLAGE_NIVEAUX.md (§1, §2, §4, §6) ; valeurs : Config/EconomyVillage.Levels ; contrat :
-- Types/VillageLevels. Aucun service ni Instance : testé par tests/unit/VillageLevels.spec. Appliqué par VillageService.
--
-- Sauvegarde `vn` (schéma v15, un entier 0..4095) : bit n − 1 = plaque de niveau n de Config/EconomyVillage.Levels.
-- Assainissement (Sanitize) : illisible (non-nombre, NaN, négatif, non entier, >= 2^53) -> 0 ("type") ; bits au-delà
-- de la Config écartés ("bits") ; une plaque sans son prérequis (commerce pas construit, niveau ou étape d'avant
-- manquant) est GARDÉE et signalée ("orphan") : on ne retire jamais un achat, jamais de remboursement.
--
-- Prérequis d'une plaque : 1re étape d'un niveau 2 -> le commerce est construit (toutes les étapes de son bâtiment dans
-- `vg`) ; 1re étape d'un niveau 3 -> toutes les étapes du niveau 2 du même commerce ; étape 2 -> l'étape 1 du même
-- niveau. Ouverte quand stats.skiersWelcomed >= unlockClients (et le prérequis). Une plaque à la fois par commerce.

local EconomyVillage = require(script.Parent.Parent.Config.EconomyVillage)
local MultPrices = require(script.Parent.MultPrices)
local ValleyTemplate = require(script.Parent.Parent.Config.ValleyTemplate)
local Village = require(script.Parent.Parent.Config.Village)
local VillageLevelsTypes = require(script.Parent.Parent.Types.VillageLevels)
local VillageRules = require(script.Parent.VillageRules)

type LevelSpec = EconomyVillage.VillageLevelSpec
export type LevelPlate = VillageLevelsTypes.LevelPlate
export type SanitizeIssue = "type" | "bits" | "orphan"
export type ShopEffect = VillageRules.ShopEffect

local LEVELS = EconomyVillage.Levels
local COUNT = #LEVELS
local VN_LIMIT = 2 ^ COUNT
local PAD_PREFIX = "Village_N"

local VillageLevelRules = {}

VillageLevelRules.Count = COUNT
VillageLevelRules.VnMax = VN_LIMIT - 1
VillageLevelRules.PadPrefix = PAD_PREFIX

-- Commerces qui ont des niveaux, dans l'ordre de leur 1re plaque (ordre d'affichage des plaques).
local BUILDINGS: { string } = {}
local INDEX_OF: { [string]: number } = {}
local OF_BUILDING: { [string]: { number } } = {}
for index, spec in LEVELS do
	INDEX_OF[spec.id] = index
	local list = OF_BUILDING[spec.building]
	if list == nil then
		list = {}
		OF_BUILDING[spec.building] = list
		table.insert(BUILDINGS, spec.building)
	end
	table.insert(list, index)
end
VillageLevelRules.Buildings = table.freeze(BUILDINGS)

local function isInteger(value: unknown, min: number, max: number): boolean
	return typeof(value) == "number" and value == value and value == math.floor(value) and value >= min and value <= max
end

local function bit(index: number): number
	return 2 ^ (index - 1)
end

local function hasBit(mask: number, index: number): boolean
	return (mask // bit(index)) % 2 == 1
end

local function valueOf(vn: unknown): number
	return if isInteger(vn, 0, VN_LIMIT - 1) then vn :: number else 0
end

-- ===== Codage de `vn` =====

function VillageLevelRules.Spec(index: unknown): LevelSpec?
	return if isInteger(index, 1, COUNT) then LEVELS[index :: number] else nil
end

function VillageLevelRules.IndexOf(id: string): number?
	return INDEX_OF[id]
end

-- Plaques de niveau d'un commerce, dans l'ordre (vide s'il n'a pas de niveaux).
function VillageLevelRules.OfBuilding(building: string): { number }
	return OF_BUILDING[building] or {}
end

function VillageLevelRules.Has(vn: number, index: number): boolean
	return isInteger(index, 1, COUNT) and hasBit(valueOf(vn), index)
end

function VillageLevelRules.With(vn: number, index: number): number
	local value = valueOf(vn)
	if isInteger(index, 1, COUNT) and not hasBit(value, index) then
		value += bit(index)
	end
	return value
end

function VillageLevelRules.Without(vn: number, index: number): number
	local value = valueOf(vn)
	if isInteger(index, 1, COUNT) and hasBit(value, index) then
		value -= bit(index)
	end
	return value
end

function VillageLevelRules.Owned(vn: number): number
	local value, count = valueOf(vn), 0
	for index = 1, COUNT do
		if hasBit(value, index) then
			count += 1
		end
	end
	return count
end

-- ===== Niveau d'un commerce =====

-- Commerce construit : toutes les étapes de son bâtiment possédées dans `vg` (niveau 1 fini).
function VillageLevelRules.Built(vg: number, building: string): boolean
	local steps = #VillageRules.StepsOf(building)
	return steps > 0 and VillageRules.StepsOwned(vg, building) >= steps
end

-- Toutes les étapes d'un niveau (2 ou 3) d'un commerce possédées.
function VillageLevelRules.LevelDone(vn: number, building: string, levelNumber: number): boolean
	local any = false
	for _, index in VillageLevelRules.OfBuilding(building) do
		local spec = LEVELS[index]
		if spec.level == levelNumber then
			any = true
			if not VillageLevelRules.Has(vn, index) then
				return false
			end
		end
	end
	return any
end

-- Niveau atteint (Types/VillageLevels.ShopLevel) : 0 pas construit, 1 construit, 2 ou 3 niveau acheté et fini.
function VillageLevelRules.LevelOf(vg: number, vn: number, building: string): number
	if not VillageLevelRules.Built(vg, building) then
		return 0
	end
	local reached = 1
	for levelNumber = 2, 3 do
		if VillageLevelRules.LevelDone(vn, building, levelNumber) then
			reached = levelNumber
		else
			break
		end
	end
	return reached
end

-- Meilleur niveau parmi les commerces (« version » du lieu Village pour les paliers de beauté, BEAUTE §2.1).
function VillageLevelRules.MaxLevel(vg: number, vn: number): number
	local best = 0
	for _, building in BUILDINGS do
		best = math.max(best, VillageLevelRules.LevelOf(vg, vn, building))
	end
	return best
end

-- Prérequis d'une plaque (sans la condition de clients) : voir l'en-tête.
function VillageLevelRules.PrerequisiteMet(vg: number, vn: number, index: number): boolean
	local spec = VillageLevelRules.Spec(index)
	if spec == nil then
		return false
	end
	if spec.step > 1 then
		local previous = LEVELS[index - 1]
		return previous ~= nil
			and previous.building == spec.building
			and previous.level == spec.level
			and VillageLevelRules.Has(vn, index - 1)
	end
	if spec.level <= 2 then
		return VillageLevelRules.Built(vg, spec.building)
	end
	return VillageLevelRules.Built(vg, spec.building) and VillageLevelRules.LevelDone(vn, spec.building, spec.level - 1)
end

-- Condition affichée sur la plaque : "" (ouverte), "Clients<N>" (N-ième client pas atteint), "Needs" (prérequis).
function VillageLevelRules.Condition(vg: number, vn: number, index: number, welcomed: number): string
	local spec = VillageLevelRules.Spec(index)
	if spec == nil or not VillageLevelRules.PrerequisiteMet(vg, vn, index) then
		return "Needs"
	end
	local count = if typeof(welcomed) == "number" and welcomed == welcomed then welcomed else 0
	if count < spec.unlockClients then
		return `Clients{spec.unlockClients}`
	end
	return ""
end

-- Relecture QA m4 : `vn` SANS les plaques orphelines (prérequis manquant : sauvegarde corrompue), pour les EFFETS
-- seulement (beauté, part × prix) ; le champ sauvegardé n'est jamais modifié (Sanitize garde les orphelins). Point fixe :
-- une plaque dont le prérequis n'est qu'une plaque orpheline est écartée aussi.
function VillageLevelRules.Effective(vg: number, vn: number): number
	local value = valueOf(vn)
	local changed = true
	while changed do
		changed = false
		for index = 1, COUNT do
			if hasBit(value, index) and not VillageLevelRules.PrerequisiteMet(vg, value, index) then
				value -= bit(index)
				changed = true
			end
		end
	end
	return value
end

-- Prochaine plaque d'un commerce (la 1re non possédée), nil s'il a tout.
function VillageLevelRules.NextOf(vn: number, building: string): number?
	for _, index in VillageLevelRules.OfBuilding(building) do
		if not VillageLevelRules.Has(vn, index) then
			return index
		end
	end
	return nil
end

-- ===== Plaques =====

function VillageLevelRules.PadId(index: number): string
	return `{PAD_PREFIX}{index}`
end

function VillageLevelRules.IsPadId(id: unknown): boolean
	return typeof(id) == "string" and string.sub(id, 1, #PAD_PREFIX) == PAD_PREFIX
end

-- Index d'un identifiant « Village_N<n> » (n = 1..Count, sans zéro de tête) ; nil sinon.
function VillageLevelRules.ParsePadId(id: unknown): number?
	if typeof(id) ~= "string" or #id > 16 then
		return nil
	end
	local digits = string.match(id, "^Village_N([1-9]%d?)$")
	local index = if digits then tonumber(digits) else nil
	if index == nil or not isInteger(index, 1, COUNT) then
		return nil
	end
	return index
end

-- Plaques visibles : pour chaque commerce, la prochaine plaque dont le prérequis est rempli (grise « Clients<N> »
-- tant que le N-ième client n'est pas accueilli). Au plus une par commerce, ordre de VillageLevelRules.Buildings.
function VillageLevelRules.Visible(vg: number, vn: number, welcomed: number): { LevelPlate }
	local list: { LevelPlate } = {}
	for _, building in BUILDINGS do
		local index = VillageLevelRules.NextOf(vn, building)
		if index and VillageLevelRules.PrerequisiteMet(vg, vn, index) then
			local spec = LEVELS[index]
			local condition = VillageLevelRules.Condition(vg, vn, index, welcomed)
			local state: "Open" | "Locked" = if condition == "" then "Open" else "Locked"
			table.insert(list, {
				index = index,
				id = spec.id,
				building = building,
				padId = VillageLevelRules.PadId(index),
				price = MultPrices.Floored(spec.price), -- DEC-183 : verrou par clients, prix sur la courbe
				state = state,
				condition = condition,
			})
		end
	end
	return list
end

-- Clé de l'ensemble visible (« padId:état » triés dans l'ordre) : le service ne repose les plaques que si elle change.
function VillageLevelRules.VisibleKey(list: { LevelPlate }): string
	local parts: { string } = {}
	for _, entry in list do
		table.insert(parts, `{entry.padId}:{entry.state}`)
	end
	return table.concat(parts, ",")
end

-- Achat d'une plaque de niveau. Refus dans l'ordre : "Invalid" (index), "Owned", "Locked" (prérequis, ou plaque qui
-- n'est pas la prochaine du commerce, ou N-ième client pas atteint), "Funds". Renvoie (ok, refus, prix).
function VillageLevelRules.CheckBuy(
	vg: number,
	vn: number,
	index: unknown,
	welcomed: unknown,
	cents: unknown
): (boolean, string?, number?)
	local spec = VillageLevelRules.Spec(index)
	if spec == nil or not isInteger(vn, 0, VN_LIMIT - 1) then
		return false, "Invalid", nil
	end
	local i = index :: number
	local price = MultPrices.Floored(spec.price) -- DEC-183 : prix du niveau actuel
	if VillageLevelRules.Has(vn, i) then
		return false, "Owned", price
	end
	if VillageLevelRules.NextOf(vn, spec.building) ~= i then
		return false, "Locked", price
	end
	local count = if typeof(welcomed) == "number" then welcomed :: number else 0
	if VillageLevelRules.Condition(vg, vn, i, count) ~= "" then
		return false, "Locked", price
	end
	if typeof(cents) ~= "number" or cents ~= cents or cents < price then
		return false, "Funds", price
	end
	return true, nil, price
end

-- ===== Effets =====

-- Part et prix en vigueur d'un commerce (nil : aucun niveau possédé, ceux du village restent). La dernière plaque
-- possédée de l'ordre du commerce compte ; une 1re étape d'un niveau en 2 étapes (sans l'étape 2) donne la MOITIÉ du
-- gain de dépense par client entre le niveau d'avant et ce niveau : prix du niveau, part = dépense ÷ prix (fraction).
-- `base` : part et prix du niveau d'avant le 1er niveau acheté (commerce du village), pour une 1re étape d'un niveau 2.
function VillageLevelRules.ShopOf(vn: number, building: string, base: ShopEffect?): ShopEffect?
	local last: number? = nil
	for _, index in VillageLevelRules.OfBuilding(building) do
		if VillageLevelRules.Has(vn, index) then
			last = index
		end
	end
	if last == nil then
		return nil
	end
	local spec = LEVELS[last]
	local kind = EconomyVillage.ShopKindPrefix .. building
	if spec.step == spec.steps then
		return { kind = kind, sharePoints = spec.shop.sharePoints, priceCents = spec.shop.priceCents }
	end
	-- Niveau d'avant : la dernière plaque possédée d'un niveau inférieur, sinon le commerce du village (`base`).
	local previousValue: number? = nil
	for _, index in VillageLevelRules.OfBuilding(building) do
		local other = LEVELS[index]
		if other.level < spec.level and VillageLevelRules.Has(vn, index) and other.step == other.steps then
			previousValue = other.shop.sharePoints * other.shop.priceCents / 100
		end
	end
	if previousValue == nil then
		previousValue = if base then base.sharePoints * base.priceCents / 100 else 0
	end
	local target = spec.shop.sharePoints * spec.shop.priceCents / 100
	local spend = (previousValue :: number) + (target - (previousValue :: number)) / 2
	return {
		kind = kind,
		sharePoints = math.clamp(spend / spec.shop.priceCents * 100, 0, EconomyVillage.ShopShareMax),
		priceCents = spec.shop.priceCents,
	}
end

-- Remplacements des commerces (genre « Village<bâtiment> » -> part et prix) pour VillageRules.Env : seulement les
-- commerces CONSTRUITS qui ont au moins un niveau. `effects` : VillageRules.Effects(vg) (parts et prix du village).
-- QA m4 : plaques orphelines ignorées (VillageLevelRules.Effective).
function VillageLevelRules.ShopOverrides(vg: number, vn: number): { [string]: ShopEffect }
	local out: { [string]: ShopEffect } = {}
	local value = VillageLevelRules.Effective(vg, vn)
	if value == 0 then
		return out
	end
	local bases: { [string]: ShopEffect } = {}
	for _, shop in VillageRules.Effects(vg).shops do
		bases[shop.kind] = shop
	end
	for _, building in BUILDINGS do
		local kind = EconomyVillage.ShopKindPrefix .. building
		if bases[kind] ~= nil and VillageLevelRules.Built(vg, building) then
			local shop = VillageLevelRules.ShopOf(value, building, bases[kind])
			if shop then
				out[kind] = shop
			end
		end
	end
	return out
end

-- Beauté du lieu Village apportée par les plaques de niveau possédées (+5 chacune, BEAUTE §2.3). QA m4 : avec `vg`, les
-- plaques orphelines ne comptent pas (VillageLevelRules.Effective) ; sans `vg`, toutes les plaques du masque.
function VillageLevelRules.BeautyPoints(vn: number, vg: number?): number
	local value = if vg ~= nil then VillageLevelRules.Effective(vg, vn) else valueOf(vn)
	local total = 0
	for index, spec in LEVELS do
		if hasBit(value, index) then
			total += spec.beauty
		end
	end
	return total
end

-- BEAUTE v0.2 §3 (conseil du village) : beauté encore à gagner par les plaques de niveau NON achetées (0 : toutes).
function VillageLevelRules.BeautyLeft(vn: number): number
	local value, left = valueOf(vn), 0
	for index, spec in LEVELS do
		if not hasBit(value, index) then
			left += spec.beauty
		end
	end
	return left
end

-- XP d'une plaque (ARBRE §1.2, VILLAGE_NIVEAUX §1 règle 5) : "BuildingLevel" quand la plaque finit un niveau (une fois
-- par niveau), "Step" pour la 1re étape d'un niveau en 2 étapes.
function VillageLevelRules.XpSource(index: number): string
	local spec = VillageLevelRules.Spec(index)
	return if spec and spec.step < spec.steps then "Step" else "BuildingLevel"
end

-- ===== Position de la plaque =====

-- Centre de la plaque de niveau d'un commerce (mètres, repère de la vallée) : devant la façade de l'emplacement `site`
-- (1 ou 2), à Village.LevelPadGapStuds de l'emprise, décalé de Village.LevelPadNudge[bâtiment]. nil : inconnu.
function VillageLevelRules.PadPoint(building: string, site: number?): Vector2?
	local spec = ValleyTemplate.Village.Buildings[building]
	local spot = if spec then spec.sites[site or 1] or spec.sites[1] else nil
	if spot == nil then
		return nil
	end
	local perMeter = ValleyTemplate.SpotStudsPerMeter
	local facade = ValleyTemplate.FacadeOf(spot.rot)
	local ahead = spot.size.Y / 2 / perMeter + (Village.LevelPadGapStuds + spot.plateSide / 2) / perMeter
	local center = Vector2.new(spot.x, spot.z) + facade * ahead
	return center + (Village.LevelPadNudge[building] or Vector2.zero)
end

-- ===== Assainissement au chargement =====

-- (vn assaini, problèmes). `raw` nil (profil sans le champ) : 0 sans problème. Voir l'en-tête.
function VillageLevelRules.Sanitize(raw: unknown, vg: number): (number, { SanitizeIssue })
	local issues: { SanitizeIssue } = {}
	if raw == nil then
		return 0, issues
	end
	if not isInteger(raw, 0, 2 ^ 53 - 1) then
		table.insert(issues, "type")
		return 0, issues
	end
	local value = raw :: number
	if value >= VN_LIMIT then
		value = value % VN_LIMIT
		table.insert(issues, "bits")
	end
	for index = 1, COUNT do
		if hasBit(value, index) and not VillageLevelRules.PrerequisiteMet(vg, value, index) then
			table.insert(issues, "orphan")
			break
		end
	end
	return value, issues
end

return table.freeze(VillageLevelRules)
