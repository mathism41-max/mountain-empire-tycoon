--!strict
-- ChamoisRules : règles PURES du groupe de chamois (états broute / alerte / fuite / parti, direction de fuite vers l'amont, pose de la crête sur la pente, poses de repli sans animation, instants des sabots, retour). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance ; Vector2, Vector3, CFrame seulement), testé par tests/unit/LivingWorld2.spec.
-- Valeurs : Config/Chamois. Appliqué par Controllers/ChamoisController (client seulement).
--
-- États du groupe (State) :
--   "Graze"   : broute (le guetteur, repère Anim = "Alert", reste en alerte) ;
--   "Alert"   : joueur à moins de AlertStuds : tous lèvent la tête ;
--   "Startle" : « Réduire les mouvements » : alerte tenue StartleSeconds avant de s'effacer (pas de galop) ;
--   "Flee"    : joueur à moins de FleeStuds, ou qui court à moins de AlertStuds : fuite à FleeSpeed ;
--   "Fade"    : « Réduire les mouvements » : effacement en FadeSeconds ;
--   "Gone"    : parti ; retour sur la crête après ReturnDelay s si le joueur est à plus de ReturnClearStuds.

local Chamois = require(script.Parent.Parent.Config.Chamois)
local ValleyTemplate = require(script.Parent.Parent.Config.ValleyTemplate)

export type State = "Graze" | "Alert" | "Startle" | "Flee" | "Fade" | "Gone"

export type Input = {
	distance: number, -- studs : joueur -> chamois le plus proche (ou la crête quand le groupe est parti)
	running: boolean, -- le joueur court (ou glisse vite)
	reduced: boolean, -- « Réduire les mouvements »
	elapsed: number, -- s dans l'état courant
	allOut: boolean, -- fuite : tous les chamois ont disparu (au-delà de VanishStuds)
	returnDelay: number, -- s avant le retour (tiré à la fuite)
}

export type JointPose = { [string]: CFrame }

-- Mesures d'un emplacement de crête (ChamoisController, rayons sur le Terrain). Hauteurs en studs (nil : aucun sol
-- trouvé, terrain pas encore chargé) ; `ends` = bout +X, bout -X (le long de l'arête), bord +Z, bord -Z (en travers).
export type SiteSample = {
	center: number?,
	normalY: number?, -- composante verticale de la normale au centre
	ends: { number? },
	water: boolean, -- un rayon est tombé sur l'eau ou la glace
	blocked: boolean, -- un rayon a d'abord touché une pièce (bâtiment, décor) au lieu du Terrain
	trees: number, -- sapins dont le pied est dans l'emprise (+ ObstacleMarginStuds)
	view: boolean?, -- vue dégagée depuis le front de neige (nil : pas mesurée)
}

-- Raison d'un refus (nil : emplacement valide). "NoGround" : attendre le terrain (streaming), pas un refus définitif.
export type SiteReason = "NoGround" | "Water" | "Steep" | "Uneven" | "Blocked" | "Trees" | "Hidden"

local ChamoisRules = {}

local function finite(value: number?, default: number): number
	if value == nil or value ~= value or math.abs(value) == math.huge then
		return default
	end
	return value
end

-- Le joueur « court » : vitesse à plat au moins RunStuds (course 32 ; marche 20).
function ChamoisRules.IsRunning(speed: number?, config: Chamois.ChamoisConfig?): boolean
	local c = config or Chamois
	return finite(speed, 0) >= c.RunStuds
end

-- Condition de fuite (avant « Réduire les mouvements ») : très près, ou qui court à portée d'alerte.
function ChamoisRules.Scared(distance: number, running: boolean, config: Chamois.ChamoisConfig?): boolean
	local c = config or Chamois
	local d = finite(distance, math.huge)
	return d < c.FleeStuds or (running and d < c.AlertStuds)
end

-- État suivant du groupe.
function ChamoisRules.Next(state: State, input: Input, config: Chamois.ChamoisConfig?): State
	local c = config or Chamois
	local d = finite(input.distance, math.huge)
	local elapsed = finite(input.elapsed, 0)
	if state == "Graze" or state == "Alert" then
		if ChamoisRules.Scared(d, input.running, c) then
			return if input.reduced then "Startle" else "Flee"
		end
		if state == "Graze" then
			return if d < c.AlertStuds then "Alert" else "Graze"
		end
		return if d > c.AlertStuds + c.AlertHysteresisStuds then "Graze" else "Alert"
	elseif state == "Startle" then
		return if elapsed >= c.StartleSeconds then "Fade" else "Startle"
	elseif state == "Fade" then
		return if elapsed >= c.FadeSeconds then "Gone" else "Fade"
	elseif state == "Flee" then
		return if input.allOut or elapsed >= c.MaxFleeSeconds then "Gone" else "Flee"
	elseif state == "Gone" then
		if elapsed >= finite(input.returnDelay, c.ReturnSeconds) and d > c.ReturnClearStuds then
			return "Graze"
		end
		return "Gone"
	end
	return "Graze"
end

-- Délai de retour (s) : ReturnSeconds ± ReturnJitterSeconds, `r` dans [0, 1].
function ChamoisRules.ReturnDelay(r: number, config: Chamois.ChamoisConfig?): number
	local c = config or Chamois
	local u = math.clamp(finite(r, 0.5), 0, 1)
	return c.ReturnSeconds + (2 * u - 1) * c.ReturnJitterSeconds
end

-- Direction de fuite (plan horizontal, unitaire) : loin du joueur, tirée vers l'amont (UphillBias), écartée de
-- `spread` radians. `away` nul (joueur sur le chamois) : l'amont ; les deux nuls : +X.
function ChamoisRules.FleeDirection(
	away: Vector2,
	uphill: Vector2,
	spread: number,
	config: Chamois.ChamoisConfig?
): Vector2
	local c = config or Chamois
	local a = if away.Magnitude > 1e-4 then away.Unit else Vector2.zero
	local u = if uphill.Magnitude > 1e-4 then uphill.Unit else Vector2.zero
	local mixed = a + u * c.UphillBias
	if mixed.Magnitude < 1e-4 then
		mixed = if a.Magnitude > 0 then a elseif u.Magnitude > 0 then u else Vector2.new(1, 0)
	end
	local dir = mixed.Unit
	local s = finite(spread, 0)
	local cs, sn = math.cos(s), math.sin(s)
	dir = Vector2.new(dir.X * cs - dir.Y * sn, dir.X * sn + dir.Y * cs)
	-- Jamais vers le joueur : au moins un peu loin de lui.
	if a.Magnitude > 0 and dir:Dot(a) < 0.3 then
		dir = a
	end
	return dir
end

-- Amont (plan horizontal) d'après la normale du sol : la composante horizontale de la normale pointe vers l'aval.
function ChamoisRules.Uphill(normal: Vector3): Vector2
	local flat = Vector2.new(-normal.X, -normal.Z)
	return if flat.Magnitude > 1e-4 then flat.Unit else Vector2.zero
end

-- Pose de la crête sur la pente : inclinaison suivie (radians, au plus CrestMaxTiltDegrees) et enfoncement (studs) du
-- reste de la pente sur la demi-largeur (borné CrestBaseSinkStuds..CrestMaxSinkStuds).
function ChamoisRules.CrestFit(normal: Vector3, config: Chamois.ChamoisConfig?): (number, number)
	local c = config or Chamois
	local up = if normal.Magnitude > 1e-4 then normal.Unit else Vector3.yAxis
	local slope = math.acos(math.clamp(up.Y, -1, 1))
	local tilt = math.min(slope, math.rad(c.CrestMaxTiltDegrees))
	local rest = slope - tilt
	local sink = math.clamp(
		c.CrestBaseSinkStuds + c.CrestHalfWidthStuds * math.tan(rest),
		c.CrestBaseSinkStuds,
		c.CrestMaxSinkStuds
	)
	return tilt, sink
end

-- Animer (repli par image ou pistes) seulement près de la caméra OU du joueur.
function ChamoisRules.ShouldAnimate(
	cameraDistance: number?,
	playerDistance: number?,
	config: Chamois.ChamoisConfig?
): boolean
	local c = config or Chamois
	return math.min(finite(cameraDistance, math.huge), finite(playerDistance, math.huge)) <= c.AnimateStuds
end

-- Crête posée (hystérésis SpawnStuds / DespawnStuds sur la distance de la caméra).
function ChamoisRules.ShouldBePresent(
	present: boolean,
	cameraDistance: number?,
	config: Chamois.ChamoisConfig?
): boolean
	local c = config or Chamois
	local d = finite(cameraDistance, math.huge)
	return if present then d <= c.DespawnStuds else d <= c.SpawnStuds
end

-- Particules de neige par sabot selon le niveau du monde vivant (SnowLifeRules.Level) : rien hors « Full ».
function ChamoisRules.PuffCount(level: string, config: Chamois.ChamoisConfig?): number
	local c = config or Chamois
	return if level == "Full" then c.PuffFull else 0
end

-- Sabots touchés entre deux instants du bond de repli (secondes depuis le départ de la fuite) : "Hind" au début du
-- cycle, "Front" à FleeHoofFrontAt.
function ChamoisRules.HoofEvents(previous: number, now: number, config: Chamois.ChamoisConfig?): { string }
	local c = config or Chamois
	local cycle = c.Poses.FleeCycle
	local out: { string } = {}
	local a, b = finite(previous, 0), finite(now, 0)
	if b <= a or cycle <= 0 then
		return out
	end
	local firstCycle = math.floor(a / cycle)
	local lastCycle = math.floor(b / cycle)
	for k = firstCycle, math.min(lastCycle, firstCycle + 4) do
		for _, item in { { 0, "Hind" }, { c.Poses.FleeHoofFrontAt, "Front" } } do
			local at = (k + item[1] :: number) * cycle
			if at > a and at <= b then
				table.insert(out, item[2] :: string)
			end
		end
	end
	return out
end

-- Pose de repli (fiche §1.4) d'un mouvement au temps `t` (s) : Transform de chaque Motor6D (noms de la fiche).
-- `kind` : "Graze" | "Alert" | "Flee" ; `phase` (s) décale le cycle d'un chamois à l'autre.
function ChamoisRules.Pose(kind: string, t: number, phase: number, config: Chamois.ChamoisConfig?): JointPose
	local c = config or Chamois
	local p = c.Poses
	local time = finite(t, 0) + finite(phase, 0)
	local rad = math.rad
	if kind == "Graze" then
		local cycle = time % p.GrazeCycle
		local sway = p.GrazeNeckSway * math.sin(2 * math.pi * time / p.GrazeCycle)
		local bite = 0
		for _, at in p.GrazeBites do
			local dt = cycle - at
			if dt >= 0 and dt < 0.3 then
				bite = p.GrazeBite * math.sin(math.pi * dt / 0.3)
			end
		end
		return {
			RootJoint = CFrame.identity,
			NeckJoint = CFrame.Angles(rad(p.GrazeNeck + sway), 0, 0),
			HeadJoint = CFrame.Angles(rad(p.GrazeHead + bite), 0, 0),
			FrontJoint = CFrame.identity,
			HipJoint = CFrame.identity,
			HockJoint = CFrame.identity,
		}
	elseif kind == "Alert" then
		-- Regard : un côté (30°), puis l'autre (16°) sur le cycle.
		local u = (time % p.AlertCycle) / p.AlertCycle
		local yaw = if u < 0.5
			then p.AlertYaw * math.sin(math.pi * u * 2)
			else -0.53 * p.AlertYaw * math.sin(math.pi * (u - 0.5) * 2)
		return {
			RootJoint = CFrame.Angles(rad(p.AlertRoot), 0, 0),
			NeckJoint = CFrame.Angles(rad(p.AlertNeck), rad(yaw * p.AlertYawNeckShare), 0),
			HeadJoint = CFrame.Angles(rad(p.AlertHead), rad(yaw * p.AlertYawHeadShare), 0),
			FrontJoint = CFrame.identity,
			HipJoint = CFrame.identity,
			HockJoint = CFrame.identity,
		}
	end
	-- Fuite : bond (corps qui monte au milieu du cycle), tangage, pattes en opposition.
	local u = (time % p.FleeCycle) / p.FleeCycle
	local w = 2 * math.pi * u
	local hop = p.FleeHop * math.sin(math.pi * u)
	return {
		RootJoint = CFrame.new(0, hop, 0) * CFrame.Angles(rad(p.FleePitch * math.sin(w)), 0, 0),
		NeckJoint = CFrame.Angles(rad(p.FleeNeck), 0, 0),
		HeadJoint = CFrame.Angles(rad(p.FleeHead), 0, 0),
		FrontJoint = CFrame.Angles(rad(p.FleeFront * math.cos(w)), 0, 0),
		HipJoint = CFrame.Angles(rad(-p.FleeHind * math.cos(w)), 0, 0),
		HockJoint = CFrame.Angles(rad(p.FleeHock * math.max(0, math.sin(w))), 0, 0),
	}
end

-- ===== Emplacement de la crête (finitions du 2026-12-11) =====

local function buildingZone(): (Vector2, Vector2)
	for _, zone in ValleyTemplate.Zones do
		if zone.kind == "Building" then
			return zone.min, zone.max
		end
	end
	return Vector2.zero, Vector2.zero
end

-- Point (mètres, repère local de la vallée) du front de neige (zone Building) le plus proche de (x, z).
function ChamoisRules.StationPoint(x: number, z: number): Vector2
	local min, max = buildingZone()
	return Vector2.new(math.clamp(finite(x, 0), min.X, max.X), math.clamp(finite(z, 0), min.Y, max.Y))
end

-- Distance À PLAT (studs) de (x, z) mètres au front de neige (0 dedans).
function ChamoisRules.StationDistanceStuds(x: number, z: number): number
	local p = Vector2.new(finite(x, 0), finite(z, 0))
	return (p - ChamoisRules.StationPoint(p.X, p.Y)).Magnitude * ValleyTemplate.SpotStudsPerMeter
end

-- Point (studs, repère de la crête : X le long de l'arête, Z en travers) dans l'emprise élargie de `margin` ?
function ChamoisRules.InFootprint(lx: number, lz: number, margin: number?, config: Chamois.ChamoisConfig?): boolean
	local c = config or Chamois
	local m = math.max(0, finite(margin, c.ObstacleMarginStuds))
	local x, z = finite(lx, math.huge), finite(lz, math.huge)
	return math.abs(x) <= c.CrestHalfLengthStuds + m and math.abs(z) <= c.CrestHalfWidthStuds + m
end

-- Emplacement mesuré : nil si valide, sinon la raison (ordre : sol, eau, pièce, pente, bosse, sapins, vue).
function ChamoisRules.SiteCheck(sample: SiteSample, config: Chamois.ChamoisConfig?): SiteReason?
	local c = config or Chamois
	local center = sample.center
	if center == nil or center ~= center or #sample.ends < 4 then
		return "NoGround"
	end
	local h: { number } = {}
	for k = 1, 4 do
		local value = sample.ends[k]
		if value == nil or value ~= value or math.abs(value) == math.huge then
			return "NoGround"
		end
		h[k] = value
	end
	if sample.water then
		return "Water"
	end
	if sample.blocked then
		return "Blocked"
	end
	local maxSlope = math.rad(c.CrestMaxSlopeDegrees)
	local normalY = math.clamp(finite(sample.normalY, 0), -1, 1)
	local along = math.atan(math.abs(h[1] - h[2]) / (2 * c.CrestHalfLengthStuds))
	local across = math.atan(math.abs(h[3] - h[4]) / (2 * c.CrestHalfWidthStuds))
	if math.acos(normalY) > maxSlope or along > maxSlope or across > maxSlope then
		return "Steep"
	end
	local bumpAlong = math.abs(center - (h[1] + h[2]) / 2)
	local bumpAcross = math.abs(center - (h[3] + h[4]) / 2)
	if math.max(bumpAlong, bumpAcross) > c.CrestMaxBumpStuds then
		return "Uneven"
	end
	if finite(sample.trees, 0) > 0 then
		return "Trees"
	end
	if sample.view == false then
		return "Hidden"
	end
	return nil
end

-- Coefficient de rapprochement exponentiel (0..1) pour un pas `dt` à la vitesse `rate` (1/s).
function ChamoisRules.Approach(rate: number, dt: number): number
	return 1 - math.exp(-math.max(0, finite(rate, 0)) * math.max(0, finite(dt, 0)))
end

return ChamoisRules
