--!strict
-- VillageRequests : schéma des arguments de la Remote client -> serveur du village (VillageMove), validé par Net AVANT le gestionnaire. Propriétaire : lead-luau-developer.
--
-- Nombre EXACT d'arguments, types et bornes (Guard). Le reste (vallée, 1re étape possédée, site différent, quarantaine)
-- est contrôlé par Services/VillageService avec les valeurs du serveur. Les achats passent par PadBuy
-- (« Village_<n>_<A|B> », Utilities/RefonteRequests). Testé par tests/unit/Village.spec.

local EconomyVillage = require(script.Parent.Parent.Config.EconomyVillage)
local Guard = require(script.Parent.Guard)

export type Validator = (...unknown) -> boolean

local VALIDATORS: { [string]: Validator } = {
	-- (building: entier 1..5, rang dans EconomyVillage.TwoSiteBuildings ; site: entier 1..2)
	VillageMove = function(...: unknown): boolean
		if select("#", ...) ~= 2 then
			return false
		end
		local building, site = ...
		return Guard.Integer(building, 1, #EconomyVillage.TwoSiteBuildings) and Guard.Integer(site, 1, 2)
	end,
}

local VillageRequests = {}

VillageRequests.Validators = table.freeze(VALIDATORS)
VillageRequests.Names = table.freeze({ "VillageMove" })

return table.freeze(VillageRequests)
