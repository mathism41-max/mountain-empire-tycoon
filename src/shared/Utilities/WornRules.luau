--!strict
-- WornRules : règle PURE de l'objet porté publié pour un joueur (aura, impact de boule ; coffres v7) : choix de debug en Studio, sinon objet équipé à cette place, POSSÉDÉ, de la bonne place au catalogue et connu du rendu. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance. Testé par tests/unit/WornFx.spec. Utilisé par Services/WornV7Service.

local Catalog = require(script.Parent.Parent.Config.Catalog)

local WornRules = {}

-- `known` : ids dessinables (Config/WornFx.Auras ou Impacts). `debugChoice` (Studio) passe avant l'équipement mais
-- doit lui aussi être connu.
function WornRules.Published(
	equipped: unknown,
	owned: { [string]: boolean }?,
	slot: string,
	known: { [string]: any },
	debugChoice: string?
): string?
	if debugChoice ~= nil and known[debugChoice] ~= nil then
		return debugChoice
	end
	if typeof(equipped) ~= "string" or known[equipped] == nil then
		return nil
	end
	local entry = Catalog.ById[equipped]
	if entry == nil or entry.equip ~= slot then
		return nil
	end
	if owned == nil or owned[equipped] ~= true then
		return nil
	end
	return equipped
end

return table.freeze(WornRules)
