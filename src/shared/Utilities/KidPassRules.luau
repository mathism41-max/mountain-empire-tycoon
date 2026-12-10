--!strict
-- KidPassRules : règles PURES de l'enfant au forfait (cadence rare, conditions d'exclusion, point d'apparition, approche jusqu'à 4 studs, vitesses des clips, forfait dans la main, données de la vue). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance ; Vector2, CFrame), testé par tests/unit/LivingWorld2.spec.
-- Valeurs : Config/KidPass. Appliqué par Controllers/KidPassController (client seulement). Contrat : Types/KidPass.

local KidPass = require(script.Parent.Parent.Config.KidPass)
local KidPassTypes = require(script.Parent.Parent.Types.KidPass)

-- Ce que le contrôleur lit à chaque essai (tout à faux / 0 par défaut : rien ne bloque).
export type Context = {
	enabled: boolean, -- Config/Features.KidPass
	arrivalDone: boolean, -- arrivée (cinématique d'accueil) terminée
	sessionSeconds: number, -- s depuis la fin de l'arrivée
	now: number,
	nextAt: number, -- os.clock() de la prochaine apparition permise
	cinematic: boolean,
	arena: boolean,
	building: boolean, -- mode construction ou plateau « Construire »
	menu: boolean, -- menu ou fenêtre de l'interface ouverts
	riding: boolean, -- télésiège, dameuse, motoneige
	busy: boolean, -- inspection, aide du projecteur, réparation jouée
	inOwnValley: boolean,
	stillSeconds: number, -- s depuis que le joueur est (presque) à l'arrêt
	forced: boolean?, -- commande Studio « Spawn » : cadence, 10 minutes et arrêt ignorés (jamais les exclusions)
}

export type Approach = { position: Vector2, arrived: boolean }

local KidPassRules = {}

local function finite(value: number?, default: number): number
	if value == nil or value ~= value or math.abs(value) == math.huge then
		return default
	end
	return value
end

-- Première apparition permise : au plus tôt FirstMinSeconds après le début de la session, puis un intervalle tiré
-- dans [IntervalMin, IntervalMax] (`r` dans [0, 1]).
function KidPassRules.FirstAt(start: number, r: number, config: KidPass.KidPassConfig?): number
	local c = config or KidPass
	local u = math.clamp(finite(r, 0.5), 0, 1)
	local interval = c.IntervalMinSeconds + u * (c.IntervalMaxSeconds - c.IntervalMinSeconds)
	return start + math.max(c.FirstMinSeconds, interval)
end

-- Apparition suivante : au moins IntervalMinSeconds après la précédente (`from` = son début).
function KidPassRules.NextAt(from: number, r: number, config: KidPass.KidPassConfig?): number
	local c = config or KidPass
	local u = math.clamp(finite(r, 0.5), 0, 1)
	return from + c.IntervalMinSeconds + u * (c.IntervalMaxSeconds - c.IntervalMinSeconds)
end

-- Raison qui INTERDIT une scène en cours (elle s'arrête aussitôt) ; nil : elle peut continuer.
function KidPassRules.AbortReason(ctx: Context): string?
	if not ctx.enabled then
		return "Disabled"
	elseif ctx.cinematic then
		return "Cinematic"
	elseif ctx.arena then
		return "Arena"
	elseif ctx.building then
		return "Building"
	elseif ctx.menu then
		return "Menu"
	elseif ctx.riding then
		return "Riding"
	elseif ctx.busy then
		return "Busy"
	end
	return nil
end

-- Raison qui empêche l'enfant d'APPARAÎTRE maintenant ; nil : il peut apparaître.
function KidPassRules.BlockReason(ctx: Context, config: KidPass.KidPassConfig?): string?
	local c = config or KidPass
	local abort = KidPassRules.AbortReason(ctx)
	if abort then
		return abort
	elseif not ctx.arrivalDone then
		return "Arrival"
	elseif not ctx.inOwnValley then
		return "Valley"
	end
	if not ctx.forced then
		if finite(ctx.sessionSeconds, 0) < c.FirstMinSeconds then
			return "TooEarly"
		elseif finite(ctx.now, 0) < finite(ctx.nextAt, math.huge) then
			return "Cadence"
		elseif finite(ctx.stillSeconds, 0) < c.StillSeconds then
			return "Moving"
		end
	end
	return nil
end

-- Le joueur est-il dans SA vallée ? `localMeters` : position dans le repère local de la vallée (mètres) ; le village
-- (en contrebas du gabarit) compte. Bornes : celles de Config/ValleyTemplate (BoundsMin, BoundsMax, Village).
function KidPassRules.InValley(
	localMeters: Vector2,
	boundsMin: Vector2,
	boundsMax: Vector2,
	villageMinZ: number
): boolean
	local x, z = localMeters.X, localMeters.Y
	if x ~= x or z ~= z then
		return false
	end
	return x >= boundsMin.X and x <= boundsMax.X and z >= math.min(boundsMin.Y, villageMinZ) and z <= boundsMax.Y
end

-- Point d'apparition (plan horizontal) : à `distance` du joueur, à `angleDeg` du regard (signe = côté).
function KidPassRules.SpawnPoint(player: Vector2, look: Vector2, angleDeg: number, distance: number): Vector2
	local dir = if look.Magnitude > 1e-4 then look.Unit else Vector2.new(0, -1)
	local a = math.rad(finite(angleDeg, 0))
	local cs, sn = math.cos(a), math.sin(a)
	local turned = Vector2.new(dir.X * cs - dir.Y * sn, dir.X * sn + dir.Y * cs)
	return player + turned * finite(distance, 0)
end

-- Angle d'essai n° `try` (1..SpawnTries) : alterne les côtés, du bord de l'écran vers l'intérieur.
function KidPassRules.SpawnAngle(try: number, r: number, config: KidPass.KidPassConfig?): number
	local c = config or KidPass
	local u = math.clamp(finite(r, 0.5), 0, 1)
	local magnitude = c.SpawnMinAngle + u * (c.SpawnMaxAngle - c.SpawnMinAngle)
	return if try % 2 == 0 then -magnitude else magnitude
end

-- Pas d'approche : avance de speed × dt vers `target`, s'arrête à StopStuds (jamais plus près, jamais au-delà).
function KidPassRules.Step(
	kid: Vector2,
	target: Vector2,
	speed: number,
	dt: number,
	config: KidPass.KidPassConfig?
): Approach
	local c = config or KidPass
	local offset = target - kid
	local distance = offset.Magnitude
	if distance <= c.StopStuds then
		return { position = kid, arrived = true }
	end
	local move = math.max(0, finite(speed, 0)) * math.max(0, finite(dt, 0))
	local room = distance - c.StopStuds
	if move >= room then
		return { position = kid + offset.Unit * room, arrived = true }
	end
	return { position = kid + offset.Unit * move, arrived = false }
end

-- Vitesse de lecture d'un clip de course pour avancer à `groundSpeed` studs/s : clip qui avance `clipSpeed` studs/s à
-- vitesse 1 sur un rig à l'échelle 1, jambes réduites de `legScale`. Bornée 0,2..3.
function KidPassRules.ClipSpeed(groundSpeed: number, clipSpeed: number, legScale: number): number
	local stride = finite(clipSpeed, 0) * finite(legScale, 1)
	if stride <= 0 then
		return 1
	end
	return math.clamp(finite(groundSpeed, 0) / stride, 0.2, 3)
end

-- Forfait dans la main de l'enfant réduit : position de HandOffset × échelle, rotation gardée (fiche §3.2).
function KidPassRules.ScaledOffset(offset: CFrame, scale: number): CFrame
	local s = finite(scale, 1)
	return CFrame.new(offset.Position * s) * offset.Rotation
end

-- Prénom tiré au hasard (`r` dans [0, 1[).
function KidPassRules.PickName(names: { string }, r: number): string
	if #names == 0 then
		return "?"
	end
	local index = math.clamp(math.floor(math.clamp(finite(r, 0), 0, 0.999999) * #names) + 1, 1, #names)
	return names[index]
end

-- Données de la vue (contrat Types/KidPass) ; date bornée, nom vide remplacé.
function KidPassRules.PassData(
	kidName: string,
	ownerName: string,
	date: { day: number, month: number, year: number }
): KidPassTypes.PassData
	return {
		kidName = if kidName ~= "" then kidName else "?",
		ownerName = ownerName,
		day = math.clamp(math.floor(finite(date.day, 1)), 1, 31),
		month = math.clamp(math.floor(finite(date.month, 1)), 1, 12),
		year = math.floor(finite(date.year, 2026)),
	}
end

return KidPassRules
