--!strict
-- RiseRules : « sortie de neige » d'un objet acheté (idée du créateur, 2026-12-18) : il jaillit, dépasse un peu le sol, retombe et rebondit une fois, calé sur le son « bâtiment » (choc à 0 s, second pop à 0,1 s). Fonctions pures. Propriétaire : lead-luau-developer.
--
-- API :
--   RiseRules.Offset(elapsed, height) -> number   -- décalage vertical (studs) ; 0 = à sa place
--   RiseRules.Seconds                             -- durée totale (s)
--   RiseRules.LandAt                              -- première retombée au sol (s) : 2e souffle de neige
--   RiseRules.SnowCounts(length, reduced) -> (mottes, poudreuse)  -- particules pour un côté du bâtiment

local RiseRules = {}

local UP = 0.18 -- s : enfoui -> point le plus haut
local LAND = 0.34 -- s : première retombée
local SECONDS = 0.5 -- s : fin du petit rebond
local HOP_RATIO = 0.06 -- dépassement, part de la hauteur
local HOP_MIN = 0.3 -- studs
local HOP_MAX = 0.9 -- studs : le dessous du bâtiment reste caché
local SECOND_HOP = 0.3 -- part du premier dépassement

RiseRules.Seconds = SECONDS
RiseRules.LandAt = LAND

function RiseRules.Offset(elapsed: number, height: number): number
	if elapsed >= SECONDS or height <= 0 then
		return 0
	end
	local hop = math.clamp(height * HOP_RATIO, HOP_MIN, HOP_MAX)
	if elapsed < UP then
		local left = 1 - math.max(elapsed, 0) / UP
		return hop - (height + hop) * left * left -- ralentit en haut
	elseif elapsed < LAND then
		local fall = (elapsed - UP) / (LAND - UP)
		return hop * (1 - fall * fall)
	end
	local x = (elapsed - LAND) / (SECONDS - LAND)
	return hop * SECOND_HOP * 4 * x * (1 - x)
end

-- Neige projetée le long d'un côté de `length` studs : bornée, trois fois moins en effets réduits.
function RiseRules.SnowCounts(length: number, reduced: boolean): (number, number)
	local side = math.clamp(length, 4, 40)
	local factor = if reduced then 1 / 3 else 1
	return math.ceil(side * 1.6 * factor), math.ceil(side * 1.1 * factor)
end

return table.freeze(RiseRules)
