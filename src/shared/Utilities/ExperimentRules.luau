--!strict
-- ExperimentRules : règle PURE de lecture d'une clé de test A/B (A8, DEC-148) : la valeur de ConfigService n'est acceptée que si elle a le bon type et tient dans les bornes de Config/Experiments ; sinon la valeur de repli. Propriétaire : lead-luau-developer.
-- Aucune API Roblox. Utilisé par Services/ExperimentService ; tests : tests/unit/Retention.spec.

local Experiments = require(script.Parent.Parent.Config.Experiments)

local ExperimentRules = {}

-- (valeur retenue, vrai si elle vient de la Config distante). `raw` : valeur lue (ConfigSnapshot:GetValue, nil si absente).
function ExperimentRules.Pick(spec: Experiments.ExperimentSpec, raw: unknown, fallback: any): (any, boolean)
	if spec.kind == "boolean" then
		if typeof(raw) == "boolean" then
			return raw, true
		end
		return fallback, false
	end
	if typeof(raw) ~= "number" or raw ~= raw or raw == math.huge or raw == -math.huge then
		return fallback, false
	end
	local value = raw :: number
	if spec.integer then
		value = math.floor(value)
	end
	if (spec.min ~= nil and value < spec.min) or (spec.max ~= nil and value > spec.max) then
		return fallback, false
	end
	return value, true
end

-- Texte court de la valeur pour l'analyse (champ personnalisé) : « true », « 5 ».
function ExperimentRules.Label(value: any): string
	if typeof(value) == "number" then
		return string.format("%g", value)
	end
	return tostring(value)
end

return table.freeze(ExperimentRules)
