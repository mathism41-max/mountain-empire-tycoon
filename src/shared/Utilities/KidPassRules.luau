--!strict
-- KidPassRules : règles PURES de l'enfant au forfait (cadence rare, conditions d'exclusion, point d'apparition, approche jusqu'à 4 studs, vitesses des clips, forfait dans la main et tenu face à la caméra, bras du repli, invite seule à l'écran, commande Spawn, données de la vue, tenue de ski en Parts). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance ; Vector2, Vector3, CFrame, Enum), testé par tests/unit/LivingWorld2.spec.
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

-- Pièce de la tenue de ski (finitions du 2026-12-11) : Part soudée (Weld, C0 = offset) à la pièce `attach` du rig.
-- `shape` : "Ellipsoid" (Part + SpecialMesh Sphere, ajusté à Size), "Block", "Cylinder" (axe X de la Part).
export type GearPart = {
	name: string,
	attach: "Head" | "UpperTorso",
	shape: "Ellipsoid" | "Block" | "Cylinder",
	size: Vector3,
	offset: CFrame,
	color: Color3,
	material: Enum.Material,
	reflectance: number,
}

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

-- ===== Correctifs du Play du 2026-12-10 =====

-- Ce que le contrôleur lit pour décider si SON invite peut être montrée (une seule invite à l'écran).
export type PromptOthers = {
	interact: boolean, -- UI/WorldPrompt montre l'invite d'Interact (plaque, guichet…)
	heritage: boolean, -- UI/WorldPrompt montre l'invite d'un vestige
	inspect: boolean, -- invite « Inspecter » de StartKitController (sa propre bulle)
	ski: boolean, -- invite des skis plantés (SkiController, sa propre bulle)
}

-- Invite VISIBLE qui empêche celle de l'enfant ; nil : son invite peut être montrée. Un contexte d'entrée allumé sans
-- invite à l'écran ne bloque plus (cause du Play : contexte Interact allumé, aucune invite, rien sur Carré / E).
function KidPassRules.PromptBlocker(others: PromptOthers): string?
	if others.interact then
		return "Interact"
	elseif others.heritage then
		return "Heritage"
	elseif others.inspect then
		return "Inspect"
	elseif others.ski then
		return "Ski"
	end
	return nil
end

-- Repli de ShowPass (sans animation publiée) : Transform de l'épaule et du coude droits pour un mélange `blend` (0..1).
-- Roulis autour de Z d'abord (> 0 : le bras s'écarte vers l'extérieur, +X), puis tangage autour de X (> 0 : il monte
-- vers l'avant, -Z).
function KidPassRules.ArmTransforms(blend: number, config: KidPass.KidPassConfig?): (CFrame, CFrame)
	local c = config or KidPass
	local b = math.clamp(finite(blend, 0), 0, 1)
	local shoulder = CFrame.Angles(math.rad(c.FallbackShoulder * b), 0, 0)
		* CFrame.Angles(0, 0, math.rad(c.FallbackRoll * b))
	local elbow = CFrame.Angles(math.rad(c.FallbackElbow * b), 0, 0)
	return shoulder, elbow
end

-- ===== 2e passe du Play du 2026-12-10 =====

-- Échelle à donner au forfait copié : celle du GABARIT (FinishImport l'a porté à ~1 / 0,28 par Model:ScaleTo) × `factor`.
-- Model:ScaleTo est ABSOLU (par rapport à la taille d'origine) : ScaleTo(1) ramenait la carte à 0,27 × 0,18 stud.
function KidPassRules.PassScaleFor(templateScale: number, factor: number): number
	local base = finite(templateScale, 1)
	if base <= 0 then
		base = 1
	end
	local f = finite(factor, 1)
	if f <= 0 then
		f = 1
	end
	return base * f
end

export type PoseRole = "Shoulder" | "Elbow" | "Waist" | "Other"

-- Pose « Montre » du repli (sans ShowPass) pour une articulation : de `from` (pose de course figée à l'arrêt) vers la
-- cible (bras levé, buste qui respire de `breath` radians, le reste au repos), mélange `blend` (0..1, adouci).
function KidPassRules.ShowPose(
	from: CFrame,
	role: PoseRole,
	blend: number,
	breath: number,
	config: KidPass.KidPassConfig?
): CFrame
	local b = math.clamp(finite(blend, 0), 0, 1)
	local eased = b * b * (3 - 2 * b)
	local target = CFrame.identity
	if role == "Shoulder" or role == "Elbow" then
		local shoulder, elbow = KidPassRules.ArmTransforms(1, config)
		target = if role == "Shoulder" then shoulder else elbow
	elseif role == "Waist" then
		target = CFrame.Angles(finite(breath, 0), 0, 0)
	end
	if eased >= 1 then
		return target
	end
	return from:Lerp(target, eased)
end

-- Respiration du buste (radians) `t` secondes après le début de « Montre » ; 0 avec « Réduire les mouvements ».
function KidPassRules.Breath(t: number, reduced: boolean, config: KidPass.KidPassConfig?): number
	local c = config or KidPass
	if reduced then
		return 0
	end
	return math.rad(c.BreathDegrees) * math.sin(finite(t, 0) * c.BreathHz * 2 * math.pi)
end

-- Direction de la carte vers la caméra : à plat, puis relevée (ou baissée) d'au plus PassMaxTilt degrés.
function KidPassRules.ViewerDirection(from: Vector3, viewer: Vector3, config: KidPass.KidPassConfig?): Vector3
	local c = config or KidPass
	local offset = viewer - from
	local flat = Vector3.new(offset.X, 0, offset.Z)
	if flat.Magnitude < 1e-3 or flat.Magnitude ~= flat.Magnitude then
		return Vector3.new(0, 0, -1)
	end
	local maxTilt = math.rad(math.max(0, c.PassMaxTilt))
	local tilt = math.clamp(math.atan2(offset.Y, flat.Magnitude), -maxTilt, maxTilt)
	local unit = flat.Unit
	return (unit * math.cos(tilt) + Vector3.yAxis * math.sin(tilt)).Unit
end

-- Rotation qui tourne la normale `normalLocal` (face imprimable, repère du pivot du forfait) vers `direction`, et son
-- haut `upLocal` vers le haut du monde (carte droite, lisible).
function KidPassRules.ViewerRotation(normalLocal: Vector3, upLocal: Vector3, direction: Vector3): CFrame
	local n = if normalLocal.Magnitude > 1e-4 then normalLocal.Unit else Vector3.new(0, 0, -1)
	local u = upLocal - n * upLocal:Dot(n)
	if u.Magnitude < 1e-4 then
		u = if math.abs(n.Y) < 0.9 then Vector3.yAxis - n * n.Y else Vector3.zAxis - n * n.Z
	end
	u = u.Unit
	local nw = if direction.Magnitude > 1e-4 then direction.Unit else Vector3.new(0, 0, -1)
	local uw = Vector3.yAxis - nw * nw.Y
	if uw.Magnitude < 1e-4 then
		uw = Vector3.zAxis
	end
	uw = uw.Unit
	local localBasis = CFrame.fromMatrix(Vector3.zero, u:Cross(n), u, n)
	local worldBasis = CFrame.fromMatrix(Vector3.zero, uw:Cross(nw), uw, nw)
	return worldBasis * localBasis:Inverse()
end

-- Pivot du forfait tenu face à la caméra : le centre de la carte (`centerLocal`, repère du pivot) à PassForward studs
-- devant la main vers la caméra et PassLift au-dessus ; face imprimable vers la caméra.
function KidPassRules.HeldPivot(
	hand: Vector3,
	viewer: Vector3,
	normalLocal: Vector3,
	upLocal: Vector3,
	centerLocal: Vector3,
	config: KidPass.KidPassConfig?
): CFrame
	local c = config or KidPass
	local direction = KidPassRules.ViewerDirection(hand, viewer, c)
	local rotation = KidPassRules.ViewerRotation(normalLocal, upLocal, direction)
	local center = hand + direction * c.PassForward + Vector3.yAxis * c.PassLift
	return CFrame.new(center - rotation:VectorToWorldSpace(centerLocal)) * rotation
end

-- Commande Studio « Spawn » : la demande reste active (un essai par seconde) tant que l'apparition échoue et que
-- ForcedSeconds ne sont pas écoulées. Avant le Play du 2026-12-10, un seul NoSpot l'annulait.
function KidPassRules.KeepForced(since: number?, now: number, reason: string?, config: KidPass.KidPassConfig?): boolean
	local c = config or KidPass
	if since == nil or reason == nil then
		return false
	end
	return finite(now, math.huge) - since < c.ForcedSeconds
end

-- Message de diagnostic d'une apparition : « Fail » (nouvelle raison d'échec), « Resume » (apparition réussie après
-- un échec), nil (rien de neuf : pas de message répété).
function KidPassRules.SpawnLog(previous: string?, reason: string?): ("Fail" | "Resume")?
	if reason ~= nil then
		return if reason ~= previous then "Fail" else nil
	end
	return if previous ~= nil then "Resume" else nil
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

-- ===== Tenue de ski (finitions du 2026-12-11) =====

-- Casque léger, masque relevé et tour de cou, à l'échelle de la tête `head` et du buste `torso` (tailles des pièces du
-- rig, studs). Repère de la tête : -Z = visage, +Y = haut. Vide si `look.skiGear` est faux ou si une taille manque.
-- Le casque couvre le haut et l'arrière du crâne ; son bord avant reste AU-DESSUS du milieu du visage (yeux libres) ;
-- le masque est posé sur le front du casque (pas sur les yeux) : l'enfant reste souriant et lisible.
function KidPassRules.GearParts(head: Vector3?, torso: Vector3?, look: KidPass.KidLook?): { GearPart }
	local l = look or KidPass.Look
	local out: { GearPart } = {}
	if not l.skiGear or head == nil or torso == nil then
		return out
	end
	local w, h, d = head.X, head.Y, head.Z
	if not (w > 0 and h > 0 and d > 0 and w == w and h == h and d == d) then
		return out
	end
	local shellCenter = Vector3.new(0, h * 0.26, d * 0.03)
	local shellSize = Vector3.new(w * 1.14, h * 0.78, d * 1.16)
	table.insert(out, {
		name = "Helmet",
		attach = "Head",
		shape = "Ellipsoid",
		size = shellSize,
		offset = CFrame.new(shellCenter),
		color = l.helmet,
		material = Enum.Material.SmoothPlastic,
		reflectance = 0.06,
	})
	-- Bandeau du masque : disque aplati un peu plus large que la coque (seul son bord dépasse).
	local strapY = h * 0.4
	table.insert(out, {
		name = "GoggleStrap",
		attach = "Head",
		shape = "Ellipsoid",
		size = Vector3.new(shellSize.X * 1.03, h * 0.1, shellSize.Z * 1.03),
		offset = CFrame.new(0, strapY, shellCenter.Z),
		color = l.goggleFrame,
		material = Enum.Material.Fabric,
		reflectance = 0,
	})
	-- Avant de la coque à la hauteur du bandeau (ellipse) : la monture s'y appuie, penchée vers le haut de 25°.
	local ry = (strapY - shellCenter.Y) / (shellSize.Y / 2)
	local front = shellCenter.Z - (shellSize.Z / 2) * math.sqrt(math.max(0, 1 - ry * ry))
	local frameDepth = d * 0.12
	local frame = CFrame.new(0, strapY, front - frameDepth * 0.4) * CFrame.Angles(math.rad(25), 0, 0)
	table.insert(out, {
		name = "GoggleFrame",
		attach = "Head",
		shape = "Block",
		size = Vector3.new(w * 0.82, h * 0.2, frameDepth),
		offset = frame,
		color = l.goggleFrame,
		material = Enum.Material.SmoothPlastic,
		reflectance = 0,
	})
	table.insert(out, {
		name = "GoggleLens",
		attach = "Head",
		shape = "Block",
		size = Vector3.new(w * 0.72, h * 0.15, d * 0.04),
		offset = frame * CFrame.new(0, 0, -frameDepth / 2 - d * 0.015),
		color = l.goggleLens,
		material = Enum.Material.SmoothPlastic,
		reflectance = 0.35,
	})
	-- Tour de cou : cylindre vertical (axe X de la Part tourné vers le haut) sur le haut du buste.
	local collarDiameter = math.min(w * 0.8, math.max(torso.Z, 0.1) * 1.05)
	table.insert(out, {
		name = "Collar",
		attach = "UpperTorso",
		shape = "Cylinder",
		size = Vector3.new(h * 0.24, collarDiameter, collarDiameter),
		offset = CFrame.new(0, torso.Y / 2 + h * 0.04, 0) * CFrame.Angles(0, 0, math.rad(90)),
		color = l.collar,
		material = Enum.Material.Fabric,
		reflectance = 0,
	})
	return out
end

return KidPassRules
