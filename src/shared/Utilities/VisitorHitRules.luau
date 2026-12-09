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
-- point au sol `base` ; nil si elle le manque. Calcul analytique en deux temps :
-- 1. horizontal : intervalle [entry, exit] du segment dans le cercle (droite entière coupée par le cercle, puis bornée à
--    [0, 1]) ; segment vertical (ou presque) : tout le segment si son pied est dans le cercle ;
-- 2. vertical : intervalle où la hauteur y(t) est entre `low` et `high`, croisé avec [entry, exit].
-- Touché à la première fraction commune. Corrige (QA 2026-12-09, groupe J2) l'ancien contrôle « hauteur à l'entrée et au
-- point le plus proche », qui laissait une boule tombant à pic TRAVERSER le visiteur.
function VisitorHitRules.SegmentHit(from: Vector3, to: Vector3, base: Vector3, ballRadius: number): number?
	local radius = VisitorHitRules.Radius + VisitorHitRules.Slack + math.max(0, ballRadius)
	local dx, dz = to.X - from.X, to.Z - from.Z
	local fx, fz = from.X - base.X, from.Z - base.Z
	local a = dx * dx + dz * dz
	local entry, exit = 0, 1
	if a > 1e-9 then
		-- Point de la droite le plus proche du centre (non borné), demi-corde dans le cercle.
		local t0 = -(fx * dx + fz * dz) / a
		local cx, cz = fx + dx * t0, fz + dz * t0
		local d2 = cx * cx + cz * cz
		if d2 > radius * radius then
			return nil
		end
		local half = math.sqrt(radius * radius - d2) / math.sqrt(a)
		entry, exit = math.max(0, t0 - half), math.min(1, t0 + half)
		if entry > exit then
			return nil -- le cercle est avant le début ou après la fin du segment
		end
	elseif fx * fx + fz * fz > radius * radius then
		return nil -- segment vertical à côté du visiteur
	end
	local low, high = base.Y - VisitorHitRules.Foot - ballRadius, base.Y + VisitorHitRules.Height + ballRadius
	local dy = to.Y - from.Y
	if math.abs(dy) < 1e-9 then
		if from.Y >= low and from.Y <= high then
			return entry
		end
		return nil
	end
	local t1, t2 = (low - from.Y) / dy, (high - from.Y) / dy
	local first = math.max(entry, math.min(t1, t2))
	local last = math.min(exit, math.max(t1, t2))
	if first <= last then
		return first
	end
	return nil
end

return table.freeze(VisitorHitRules)
