--!strict
-- BuildRequests : validateurs PURS des Remotes de construction par menu (BuildPlace, BuildRemove, BuildUpgrade, BuildPaint, SlopePlace, SlopeRemove, LiftRemove), nombre EXACT d'arguments compris. Propriétaire : lead-luau-developer.
--
-- SEC-04 (audit anti-triche du 2026-12-11) : chaque validateur refuse tout argument en trop (`select("#", ...)`, comme
-- AlphaRequests et LiftPlace) ; un argument facultatif (fineRot de BuildPlace) peut manquer, jamais être suivi d'un
-- autre. Types et bornes inchangés (déplacés tels quels depuis ConstructionService et SlopeService). Testé par
-- tests/unit/AntiCheat.spec. Branchés par Net.OnServerEvent dans les services.

local Economy = require(script.Parent.Parent.Config.Economy)
local Limits = require(script.Parent.Parent.Config.Limits)
local Station = require(script.Parent.Parent.Types.Station)
local CustomizeRules = require(script.Parent.CustomizeRules)
local Guard = require(script.Parent.Guard)

local BuildRequests = {}

-- BuildPlace(kind, x, z, rot, fineRot?) : fineRot absent (ancien client) ou entier 0..FineRotationMax ; rien au-delà.
function BuildRequests.BuildPlace(
	kind: unknown,
	x: unknown,
	z: unknown,
	rot: unknown,
	fineRot: unknown,
	...: unknown
): boolean
	return select("#", ...) == 0
		and Guard.OneOf(kind, Station.BuildingKinds)
		and Guard.NumberInRange(x, -Limits.CoordinateLimit, Limits.CoordinateLimit)
		and Guard.NumberInRange(z, -Limits.CoordinateLimit, Limits.CoordinateLimit)
		and Guard.Integer(rot, 0, Limits.RotationSteps - 1)
		and CustomizeRules.IsFineRot(fineRot)
end

-- (id) seul : BuildRemove, BuildUpgrade, SlopeRemove, LiftRemove.
function BuildRequests.Id(id: unknown, ...: unknown): boolean
	return select("#", ...) == 0 and Guard.Integer(id, 1, Limits.MaxId)
end

-- BuildPaint(id, c1, c2, c3) : indices hors palette rejetés ici, sans réponse (tranche B, critère 15).
function BuildRequests.BuildPaint(id: unknown, c1: unknown, c2: unknown, c3: unknown, ...: unknown): boolean
	return select("#", ...) == 0 and Guard.Integer(id, 1, Limits.MaxId) and CustomizeRules.IsValidColors(c1, c2, c3)
end

-- SlopePlace(points) : liste plate x1, z1, x2, z2… (nombre pair, MinPoints..MaxPoints points, coordonnées bornées).
function BuildRequests.SlopePlace(points: unknown, ...: unknown): boolean
	return select("#", ...) == 0
		and Guard.NumberList(points, Economy.Slope.MinPoints * 2, Economy.Slope.MaxPoints * 2, Limits.CoordinateLimit)
		and #(points :: { number }) % 2 == 0
end

return table.freeze(BuildRequests)
