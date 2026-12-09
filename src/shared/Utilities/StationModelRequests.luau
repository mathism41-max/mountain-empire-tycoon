--!strict
-- StationModelRequests : schéma des arguments des Remotes des modèles de station (BuildKind, ModelAdopt, DecorSet, DecorClear, DecorAuto, DecorAutoPreview ; DEC-098). Propriétaire : lead-luau-developer.
-- Module PUR. Catalogue (débits) : Types/Network. Règle R3 : INTENTIONS seulement, nombre EXACT d'arguments, bornes du
-- FORMAT ; Services/StationModelService revérifie tout contre le profil du serveur (modèle débloqué, emplacement du
-- modèle adopté et ouvert, objet possédé et du bon type, prix, solde). Testé : tests/unit/StationModelRequests.spec.

local Guard = require(script.Parent.Guard)
local Limits = require(script.Parent.Parent.Config.Limits)
local StationModels = require(script.Parent.Parent.Types.StationModels)
local StationModelsConfig = require(script.Parent.Parent.Config.StationModels)

export type Validator = (...unknown) -> boolean

local MAX_ID_LENGTH = 32 -- identifiants de modèle et d'emplacement (« Monument_9 », « WholeValley »)

local function count(...: unknown): number
	return select("#", ...)
end

local function isSlotId(value: unknown): boolean
	return Guard.String(value, 1, MAX_ID_LENGTH) and string.match(value :: string, "^[%w_]+$") ~= nil
end

-- Clés de base connues (« FirSmall », « Bench »…) : Types/StationModels.Bases.
local BASE_KEYS: { [string]: boolean } = {}
for _, bases in StationModels.Bases do
	for _, base in bases do
		BASE_KEYS[base.key] = true
	end
end
table.freeze(BASE_KEYS)

local MODEL_IDS: { [string]: boolean } = {}
for _, spec in StationModelsConfig.List do
	MODEL_IDS[spec.id] = true
end
table.freeze(MODEL_IDS)

local BUILD_KINDS: { [string]: boolean } = {}
for kind in StationModels.KindToBuilding do
	BUILD_KINDS[kind] = true
end
-- Mission 2.1 (point 6.8) : le télésiège d'Émile se rouvre dans Bâtir, sur sa ligne fixe EmileChair (LiftService).
BUILD_KINDS.Chair = true
table.freeze(BUILD_KINDS)

local SCOPES: { [string]: boolean } = table.freeze({ Fill = true, Redo = true })

local VALIDATORS: { [string]: Validator } = {
	-- (kind) genre de bâtiment placé par le modèle (Rental, Groomer, PhotoSpot, SkiLockers, MulledWineStand, KidsSledRun),
	-- ou "Chair" (télésiège d'Émile, toujours sur la ligne EmileChair).
	BuildKind = function(...: unknown): boolean
		return count(...) == 1 and Guard.OneOf((...), BUILD_KINDS)
	end,
	-- (id) identifiant d'un des 10 modèles.
	ModelAdopt = function(...: unknown): boolean
		return count(...) == 1 and Guard.OneOf((...), MODEL_IDS)
	end,
	-- (slotId, objectIndex 0..SchemaMaxCatalog) ou (slotId, 0, baseKey).
	DecorSet = function(...: unknown): boolean
		local n = count(...)
		local slotId, objectIndex, baseKey = ...
		if not isSlotId(slotId) or not Guard.Integer(objectIndex, 0, Limits.SchemaMaxCatalog) then
			return false
		end
		if n == 2 then
			return objectIndex ~= 0
		end
		return n == 3 and objectIndex == 0 and Guard.OneOf(baseKey, BASE_KEYS)
	end,
	-- (slotId)
	DecorClear = function(...: unknown): boolean
		return count(...) == 1 and isSlotId((...))
	end,
	-- (scope "Fill" | "Redo")
	DecorAuto = function(...: unknown): boolean
		return count(...) == 1 and Guard.OneOf((...), SCOPES)
	end,
	DecorAutoPreview = function(...: unknown): boolean
		return count(...) == 1 and Guard.OneOf((...), SCOPES)
	end,
}

local StationModelRequests = {}
StationModelRequests.Validators = table.freeze(VALIDATORS)
StationModelRequests.BaseKeys = BASE_KEYS
StationModelRequests.ModelIds = MODEL_IDS

-- Index de la base `baseKey` dans le type `slotType` (1..3), ou nil.
function StationModelRequests.BaseIndex(slotType: string, baseKey: unknown): number?
	local bases = StationModels.Bases[slotType]
	if bases == nil or typeof(baseKey) ~= "string" then
		return nil
	end
	for index, base in bases do
		if base.key == baseKey then
			return index
		end
	end
	return nil
end

return table.freeze(StationModelRequests)
