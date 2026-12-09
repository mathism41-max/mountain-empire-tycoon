--!strict
-- AfterChaletRequests : schéma des arguments de la Remote client -> serveur des chalets 2 et 3 (ChaletStyle), validé par Net AVANT le gestionnaire. Propriétaire : lead-luau-developer.
--
-- Nombre EXACT d'arguments, types et bornes (Guard). Le reste (vallée, profil, chalet assez construit, style possédé,
-- prix, fonds) est contrôlé par Services/AfterChaletService avec les valeurs du serveur (Utilities/AfterChaletRules).
-- Les morceaux s'achètent par PadBuy("Refuge_<n>" | "Lake_<n>") : aucune Remote en plus. Testé par
-- tests/unit/AfterChalet.spec.
--   ChaletStyle(chalet: "Refuge" | "Lake", side: "Ext" | "Int", style: entier 1..3)

local Guard = require(script.Parent.Guard)

export type Validator = (...unknown) -> boolean

local CHALETS: { [string]: boolean } = table.freeze({ Refuge = true, Lake = true })
local SIDES: { [string]: boolean } = table.freeze({ Ext = true, Int = true })

local VALIDATORS: { [string]: Validator } = {
	ChaletStyle = function(...: unknown): boolean
		if select("#", ...) ~= 3 then
			return false
		end
		local chalet, side, style = ...
		return Guard.OneOf(chalet, CHALETS) and Guard.OneOf(side, SIDES) and Guard.Integer(style, 1, 3)
	end,
}

local AfterChaletRequests = {}

AfterChaletRequests.Validators = table.freeze(VALIDATORS)
AfterChaletRequests.Names = table.freeze({ "ChaletStyle" })
AfterChaletRequests.Chalets = CHALETS
AfterChaletRequests.Sides = SIDES

return table.freeze(AfterChaletRequests)
