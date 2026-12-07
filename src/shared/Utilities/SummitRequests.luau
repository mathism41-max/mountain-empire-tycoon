--!strict
-- SummitRequests : schéma des arguments des Remotes client -> serveur du grand chalet (SummitBuy, SummitTravel, SummitMove, SummitParty), validé par Net AVANT le gestionnaire. Propriétaire : lead-luau-developer.
--
-- Nombre EXACT d'arguments, types et bornes (Guard). Le reste (site découvert, vallée, prérequis, plaque visible,
-- portée, prix, délai) est contrôlé par Services/SummitService avec les valeurs du serveur. Testé par
-- tests/unit/Summit.spec.

local EconomySummit = require(script.Parent.Parent.Config.EconomySummit)
local Guard = require(script.Parent.Guard)
local Summit = require(script.Parent.Parent.Config.Summit)

export type Validator = (...unknown) -> boolean

local DIRECTIONS: { [string]: boolean } = table.freeze({ Up = true, Down = true })

local function count(...: unknown): number
	return select("#", ...)
end

local function isSite(value: unknown): boolean
	return Guard.Integer(value, 1, #Summit.Sites)
end

local VALIDATORS: { [string]: Validator } = {
	SummitBuy = function(...: unknown): boolean
		if count(...) ~= 2 then
			return false
		end
		local block, site = ...
		return Guard.Integer(block, 1, #EconomySummit.Blocks) and isSite(site)
	end,
	SummitTravel = function(...: unknown): boolean
		return count(...) == 1 and Guard.OneOf((...), DIRECTIONS)
	end,
	SummitMove = function(...: unknown): boolean
		return count(...) == 1 and isSite((...))
	end,
	SummitParty = function(...: unknown): boolean
		return count(...) == 0
	end,
}

local SummitRequests = {}

SummitRequests.Validators = table.freeze(VALIDATORS)
SummitRequests.Names = table.freeze({ "SummitBuy", "SummitTravel", "SummitMove", "SummitParty" })
SummitRequests.Directions = DIRECTIONS

return table.freeze(SummitRequests)
