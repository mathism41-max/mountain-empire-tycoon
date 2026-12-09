--!strict
-- ChairLine : la ligne UNIQUE du télésiège d'Émile (Config/ValleyTemplate.Lines.EmileChair) pour la mission 2.1 (DEC-098, point 6.8) : gares en studs, test « posé sur la ligne », grandeur ChairBuilt et migration des anciens télésièges posés ailleurs. Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance). Testé par tests/unit/ChairLine.spec.
--
-- Règle (CHAPITRE_02 §9, v1.3) : le télésiège ne se pose que sur la ligne EmileChair, en un seul exemplaire ; la même
-- dans les 10 plans (une remontée ne bouge jamais avec le modèle). Un profil qui avait posé un télésiège ailleurs (pose
-- libre d'avant B6, MET_Debug) le retrouve sur EmileChair avec son niveau, son prix payé, ses couleurs et ses sections
-- (même identifiant, donc mêmes pastilles `upgrades`).
--
-- API :
--   ChairLine.Bottom(): Vector2 / ChairLine.Top(): Vector2     -- gares, STUDS du repère local
--   ChairLine.IsOnLine(bottom, top): boolean                   -- à ChairLine.ToleranceStuds près
--   ChairLine.Built(lifts): number                             -- 1 si un télésiège est sur la ligne, sinon 0
--   ChairLine.MigrateRaw(encodedLifts): ({ any }, boolean)     -- migration v19 -> v21 / v20 -> v22 (forme sauvegardée)

local ValleyTemplate = require(script.Parent.Parent.Config.ValleyTemplate)
local World = require(script.Parent.Parent.Config.World)

local CHAIR_KIND = "Chair"
local LINE = ValleyTemplate.Lines.EmileChair
assert(LINE and LINE.bottom and LINE.top, "[ChairLine] ValleyTemplate.Lines.EmileChair sans gares")

local BOTTOM: Vector2 = (LINE.bottom :: Vector2) * World.StudsPerMeter
local TOP: Vector2 = (LINE.top :: Vector2) * World.StudsPerMeter

-- Forme sauvegardée d'une remontée (Utilities/StationCodec) : { id, kind, bx2, bz2, tx2, tz2, level, paid, c1?, c2?, c3? },
-- coordonnées en DEMI-studs entiers.
local RAW_ID, RAW_KIND, RAW_BX, RAW_BZ, RAW_TX, RAW_TZ = 1, 2, 3, 4, 5, 6

local ChairLine = {}

ChairLine.Kind = CHAIR_KIND
ChairLine.ToleranceStuds = 1 -- gares arrondies au demi-stud par la sauvegarde

function ChairLine.Bottom(): Vector2
	return BOTTOM
end

function ChairLine.Top(): Vector2
	return TOP
end

function ChairLine.IsOnLine(bottom: Vector2, top: Vector2): boolean
	local tolerance = ChairLine.ToleranceStuds
	return (bottom - BOTTOM).Magnitude <= tolerance and (top - TOP).Magnitude <= tolerance
end

-- Grandeur ChairBuilt (Types/Story) : un télésiège posé sur la ligne EmileChair (0 ou 1).
function ChairLine.Built(lifts: { any }): number
	for _, lift in lifts do
		if lift.kind == CHAIR_KIND and typeof(lift.bottom) == "Vector2" and typeof(lift.top) == "Vector2" then
			if ChairLine.IsOnLine(lift.bottom, lift.top) then
				return 1
			end
		end
	end
	return 0
end

local function isNumber(value: unknown): boolean
	return typeof(value) == "number" and value == value
end

-- Migration de la forme SAUVEGARDÉE (liste `l` de la station codée) : le télésiège au plus petit identifiant est
-- remis sur la ligne EmileChair (gares seulement ; niveau, prix payé, couleurs, identifiant gardés) et placé avant les
-- autres télésièges de la liste, pour que la reconstruction (plafond Limits.Alpha.MaxChairlifts = 1, dans l'ordre de la
-- liste) GARDE celui-là ; un télésiège en trop reste où il est et la reconstruction le retire en le remboursant (chemin
-- existant de LiftService, raison "Cap"). Rien d'autre ne bouge. Idempotente. Entrée mal formée : laissée telle quelle.
-- Renvoie une NOUVELLE liste (l'entrée n'est jamais modifiée) et vrai si quelque chose a changé.
function ChairLine.MigrateRaw(encodedLifts: unknown): ({ any }, boolean)
	if typeof(encodedLifts) ~= "table" then
		return {}, false
	end
	local source = encodedLifts :: { any }
	local bestPosition: number? = nil
	for position, entry in source do
		if
			typeof(entry) == "table"
			and entry[RAW_KIND] == CHAIR_KIND
			and isNumber(entry[RAW_ID])
			and (bestPosition == nil or entry[RAW_ID] < source[bestPosition :: number][RAW_ID])
		then
			bestPosition = position
		end
	end
	local out = table.clone(source)
	if bestPosition == nil then
		return out, false
	end
	local chair = table.clone(source[bestPosition])
	local bx2, bz2 = math.round(BOTTOM.X * 2), math.round(BOTTOM.Y * 2)
	local tx2, tz2 = math.round(TOP.X * 2), math.round(TOP.Y * 2)
	local moved = chair[RAW_BX] ~= bx2 or chair[RAW_BZ] ~= bz2 or chair[RAW_TX] ~= tx2 or chair[RAW_TZ] ~= tz2
	chair[RAW_BX], chair[RAW_BZ], chair[RAW_TX], chair[RAW_TZ] = bx2, bz2, tx2, tz2
	-- Premier télésiège de la liste : celui-là.
	local firstChair: number? = nil
	for position, entry in source do
		if typeof(entry) == "table" and entry[RAW_KIND] == CHAIR_KIND then
			firstChair = position
			break
		end
	end
	local reordered = firstChair ~= bestPosition
	if reordered then
		table.remove(out, bestPosition)
		table.insert(out, firstChair :: number, chair)
	else
		out[bestPosition] = chair
	end
	return out, moved or reordered
end

return table.freeze(ChairLine)
