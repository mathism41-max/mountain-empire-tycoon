--!strict
-- VisitorHitRules : règles PURES d'une boule de neige qui touche un visiteur (coffres v7, COFFRES_V7 §8) : étapes où un visiteur peut être touché, volume du visiteur, entrée d'un segment de trajet dans ce volume, clé du visiteur pour TipService. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance (Vector3 seulement). Testé par tests/unit/VisitorHit.spec. Utilisé par Services/VisitorHitService.
--
-- - Le serveur seul décide : positions recalculées par Utilities/VisitorPlaces (formule de l'affichage), jamais lues
--   du client. Le client ne désigne jamais un visiteur.
-- - Étapes exclues : files des remontées et du guichet (zones sans boules, Config/Snowball.NoSnowTag), montée sur le
--   téléski ou assis sur le télésiège (le corps suit un siège animé côté client).
-- - Volume : cylindre vertical (rayon Radius + marge Slack pour le décalage d'affichage : lissage du client, gigue
--   réseau, écart devant les dameuses), de Foot studs sous le point au sol à Height au-dessus.

local VisitorTypes = require(script.Parent.Parent.Types.Visitor)

local S = VisitorTypes.Stages

local VisitorHitRules = {}

VisitorHitRules.Radius = 1.4 -- studs : demi-largeur d'un figurant
VisitorHitRules.Slack = 1.2 -- studs : marge d'affichage (lissage FOLLOW_RATE, instantané d'une seconde)
VisitorHitRules.Height = 6 -- studs au-dessus du point au sol (casque compris)
VisitorHitRules.Foot = 0.5 -- studs sous le point au sol (skis, neige)
VisitorHitRules.ReplySeconds = 3 -- durée de la bulle de réplique côté client

-- Étapes où un visiteur peut être touché (voir l'en-tête).
VisitorHitRules.HitStages = table.freeze({
	[S.WalkIn] = true,
	[S.RentalQueue] = true,
	[S.Renting] = true,
	[S.Descent] = true,
	[S.CafeQueue] = true,
	[S.Cafe] = true,
	[S.WalkOut] = true,
	[S.LeaveLost] = true,
	[S.Terrace] = true,
	[S.ChairDescent] = true,
} :: { [number]: boolean })

function VisitorHitRules.Eligible(stage: number): boolean
	return VisitorHitRules.HitStages[stage] == true
end

-- Clé d'un visiteur pour TipService (1 pourboire par visiteur toutes les 5 min) : propriétaire et identifiant.
function VisitorHitRules.Key(ownerUserId: number, visitorId: number): string
	return `{math.floor(ownerUserId)}:{math.floor(visitorId)}`
end

-- Fraction 0..1 du segment [from, to] où une boule de rayon `ballRadius` entre dans le cylindre du visiteur posé au
-- point au sol `base` ; nil si elle le manque. Entrée horizontale analytique, puis contrôle de la hauteur à l'entrée et
-- au point le plus proche.
function VisitorHitRules.SegmentHit(from: Vector3, to: Vector3, base: Vector3, ballRadius: number): number?
	local radius = VisitorHitRules.Radius + VisitorHitRules.Slack + math.max(0, ballRadius)
	local dx, dz = to.X - from.X, to.Z - from.Z
	local fx, fz = from.X - base.X, from.Z - base.Z
	local a = dx * dx + dz * dz
	local closest = 0
	if a > 1e-9 then
		closest = math.clamp(-(fx * dx + fz * dz) / a, 0, 1)
	end
	local cx, cz = fx + dx * closest, fz + dz * closest
	local d2 = cx * cx + cz * cz
	if d2 > radius * radius then
		return nil
	end
	-- Entrée dans le cercle : recule depuis le point le plus proche (jamais avant le début du segment).
	local entry = closest
	if a > 1e-9 then
		entry = math.max(0, closest - math.sqrt(radius * radius - d2) / math.sqrt(a))
	end
	local low, high = base.Y - VisitorHitRules.Foot - ballRadius, base.Y + VisitorHitRules.Height + ballRadius
	for _, fraction in { entry, closest } do
		local y = from.Y + (to.Y - from.Y) * fraction
		if y >= low and y <= high then
			return fraction
		end
	end
	-- Traverse le cylindre de haut en bas entre l'entrée et le point le plus proche.
	local yEntry = from.Y + (to.Y - from.Y) * entry
	local yClosest = from.Y + (to.Y - from.Y) * closest
	if (yEntry > high and yClosest < low) or (yEntry < low and yClosest > high) then
		return closest
	end
	return nil
end

return table.freeze(VisitorHitRules)
