--!strict
-- SkiRules : règles PURES des skis du joueur (possession, sol, plafond de vitesse, glisse, mode chaussé / à l'épaule / à pied, schéma de SkisWear, contrôle serveur de la vitesse réelle) (DEC-089 point 3, DEC-090). Propriétaire : lead-luau-developer.
--
-- Module pur (aucun service, aucune Instance lue) : testé par tests/unit/Skis.spec. Valeurs : Config/Movement.Skis
-- (vitesses de ECONOMIE_BOUTIQUE_V2 §8 ; réglages de sensation proposés par le Lead) et Config/Movement.SpeedCheck.
-- - Possession (Owns) : mission Config/Movement.Skis.GrantMission ("Ch02M3") réussie dans le profil (story.done), ou
--   don de debug de la session (Studio). Aucun champ de sauvegarde nouveau (budget DEC-065 : 0 octet).
-- - Sol (Surface) : piste (couleur lue sur le modèle de piste "Slope_<id>"), neige hors piste (matériau Snow ou Glacier, terrain ou
--   Part), ou pas de neige (pavés, bois, intérieurs).
-- - Plafond (MaxSpeed) : verte / bleue 70, rouge / noire 80, hors piste MaxSpeedOffPiste (55), hors neige le plat (36).
-- - Glisse (Step) : le stick oriente la glisse (virage borné, plus lent à grande vitesse) ; pousser = viser la vitesse
--   de la pente (plat 36 -> croisière 55 à la pente des bleues -> maximum à la pente des noires) ; la pente accélère ;
--   stick relâché = chasse-neige doux jusqu'à l'arrêt ; stick tiré à l'opposé = freinage franc. Jamais au-delà du plafond.
-- - Intention (ReadIntent / WriteVector) : stick lu dans Humanoid.MoveDirection, écho de notre propre écriture
--   reconnu (décalage d'angle alterné) : contrôles muets -> intention nulle, jamais de glisse qui s'entretient seule.
-- - Mode (NextMode) : "Skis" sur la neige (après SnowEnterSeconds), "Carry" (skis à l'épaule) en montée raide et lente,
--   "Foot" hors de la neige (après SnowLeaveSeconds), sans skis, hors du contexte « à pied », pendant l'invite du
--   premier chaussage (borné : GiftStep / PlantedStep) ou quand le joueur a choisi les mains libres dans la barre
--   d'objets (`wanted` = false, demande du créateur du 2026-12-09 : le choix du joueur prime sur l'automatique).
--   Les skis à l'épaule et à pied se montrent pareil (skis sur l'épaule) ; seule la vitesse change :
--   "Carry" = marche 20 / course 32 sans le ×2 du début (§8) ; "Foot" = vitesses à pied habituelles, ×2 du début gardé
--   (DEC-090).
-- - Contrôle de vitesse (SpeedVerdict) : déplacement horizontal d'une fenêtre comparé à la plus haute WalkSpeed écrite
--   par le serveur pendant cette fenêtre (× Tolerance + SlackStuds) ; un saut plus grand que TeleportStuds est une
--   téléportation du jeu (pas une faute). Depuis SEC-01 (2026-12-11), MovementService décide avec
--   Utilities/SpeedGuardRules (budget cumulé, montée, réserve, saut non annoncé ramené) ; SpeedVerdict reste le verdict
--   d'UNE fenêtre sans réserve (Skis.spec).

local Movement = require(script.Parent.Parent.Config.Movement)
local Station = require(script.Parent.Parent.Types.Station)

type Difficulty = Station.Difficulty

export type SkiMode = "Foot" | "Skis" | "Carry"

-- Sol sous les pieds. `snow` faux = pas de neige ; `difficulty` = couleur de la piste (nil = hors piste).
export type Surface = { snow: boolean, difficulty: Difficulty? }

-- Ce qu'un rayon vers le bas a touché (lu par le client ou le serveur, passé ici sous forme simple).
export type GroundHit = {
	material: string?, -- nom d'Enum.Material (ex. "Snow"), nil = rien touché
	slopeDifficulty: string?, -- attribut Difficulty du modèle de piste ("Slope_<id>") de la pièce touchée (ruban de piste)
}

-- État de la glisse (client). heading : direction horizontale unitaire (x, z) ; speed : studs/s >= 0.
export type GlideState = { speed: number, headingX: number, headingZ: number }

export type GlideInput = {
	moveX: number, -- stick en coordonnées monde horizontales (amplitude 0..1)
	moveZ: number,
	normal: Vector3?, -- normale du sol (nil = en l'air : pente 0, aucune accélération de pente)
	cap: number, -- plafond du sol (MaxSpeed)
	dt: number,
}

export type ModeInput = {
	owned: boolean,
	onFoot: boolean, -- contexte « à pied » (MovementRules.ClientContext == "OnFoot")
	held: boolean, -- invite du premier chaussage affichée : pas de chaussage automatique
	snowSeconds: number, -- temps continu sur la neige (0 hors neige)
	offSnowSeconds: number, -- temps continu hors neige (0 sur la neige)
	grade: number, -- pente le long du déplacement voulu, ou de la glisse à l'arrêt (> 0 descente, < 0 montée)
	moving: boolean, -- stick au-delà de la zone morte
	speed: number, -- vitesse de glisse actuelle
	wanted: boolean?, -- choix du joueur (barre d'objets, Config/Equipment) : false = mains libres, à pied même sur la
	-- neige ; nil ou true = skis choisis, l'automatique décide (Controllers/EquipController, 2026-12-09)
}

export type Verdict = "Ok" | "Over" | "Jump"

local SKIS = Movement.Skis
local CHECK = Movement.SpeedCheck
local MODES: { [string]: boolean } = table.freeze({ Foot = true, Skis = true, Carry = true })
local SNOW_MATERIALS: { [string]: boolean } = table.freeze({ Snow = true, Glacier = true })
local DIFFICULTIES: { [string]: boolean } = table.freeze({ Green = true, Blue = true, Red = true, Black = true })
local EPSILON = 1e-6

local SkiRules = {}

SkiRules.Modes = MODES
SkiRules.SnowMaterials = SNOW_MATERIALS

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value > -math.huge and value < math.huge
end

-- ===== Possession =====

-- `done` : profile.Data.story.done (mission -> os.time()). `debugGrant` : don de debug de la session (Studio).
function SkiRules.Owns(done: { [string]: number }?, debugGrant: boolean?, mission: string?): boolean
	if debugGrant == true then
		return true
	end
	local id = mission or SKIS.GrantMission
	return done ~= nil and done[id] ~= nil
end

-- ===== Sol et plafond =====

function SkiRules.Surface(hit: GroundHit): Surface
	local difficulty = hit.slopeDifficulty
	if typeof(difficulty) == "string" and DIFFICULTIES[difficulty] then
		return { snow = true, difficulty = difficulty :: Difficulty }
	end
	local material = hit.material
	return { snow = typeof(material) == "string" and SNOW_MATERIALS[material] == true, difficulty = nil }
end

-- Plafond de vitesse sur skis selon le sol (studs/s).
function SkiRules.MaxSpeed(surface: Surface): number
	if not surface.snow then
		return SKIS.FlatSpeed
	end
	local difficulty = surface.difficulty
	if difficulty == "Red" or difficulty == "Black" then
		return SKIS.MaxSpeedSteep
	elseif difficulty == "Green" or difficulty == "Blue" then
		return SKIS.MaxSpeedGentle
	end
	return SKIS.MaxSpeedOffPiste
end

-- Pente (fraction, > 0 = descente) du plan de normale `normal` dans la direction horizontale (dx, dz).
-- Hauteur du plan : dy/dx = -nx/ny, dy/dz = -nz/ny ; la descente dans la direction h vaut (nx·hx + nz·hz) / ny.
function SkiRules.GradeAlong(normal: Vector3?, dx: number, dz: number): number
	if normal == nil or not finite(dx) or not finite(dz) then
		return 0
	end
	local length = math.sqrt(dx * dx + dz * dz)
	if length < EPSILON or normal.Y < 0.05 then
		return 0 -- pas de direction, ou mur presque vertical
	end
	return (normal.X * dx + normal.Z * dz) / (length * normal.Y)
end

-- Vitesse visée en poussant sur une pente `grade` (descente > 0) sous le plafond `cap`, stick d'amplitude `push`.
function SkiRules.TargetSpeed(grade: number, cap: number, push: number): number
	local amount = math.clamp(if finite(push) then push else 0, 0, 1)
	local g = if finite(grade) then grade else 0
	local target: number
	if g <= 0 then
		-- Replat ou montée douce : pas de patineur, de plus en plus lent jusqu'à la montée à l'épaule.
		target = SKIS.FlatSpeed * math.clamp(1 + g / SKIS.CarryGradeOn, 0.3, 1)
	elseif g < SKIS.CruiseGrade then
		target = SKIS.FlatSpeed + (SKIS.CruiseSpeed - SKIS.FlatSpeed) * (g / SKIS.CruiseGrade)
	else
		local t = math.clamp((g - SKIS.CruiseGrade) / (SKIS.SteepGrade - SKIS.CruiseGrade), 0, 1)
		target = SKIS.CruiseSpeed + (math.max(cap, SKIS.CruiseSpeed) - SKIS.CruiseSpeed) * t
	end
	return math.min(target * amount, cap)
end

-- Vitesse de virage (rad/s) : TurnRateSlow à l'arrêt, TurnRateFast au maximum des pistes.
function SkiRules.TurnRate(speed: number): number
	local t = math.clamp(speed / SKIS.MaxSpeedSteep, 0, 1)
	return SKIS.TurnRateSlow + (SKIS.TurnRateFast - SKIS.TurnRateSlow) * t
end

-- Tourne (hx, hz) vers (tx, tz) d'au plus `maxAngle` radians (vecteurs horizontaux unitaires).
local function turnToward(hx: number, hz: number, tx: number, tz: number, maxAngle: number): (number, number)
	local current = math.atan2(hz, hx)
	local wanted = math.atan2(tz, tx)
	local delta = (wanted - current + math.pi) % (2 * math.pi) - math.pi
	local step = math.clamp(delta, -maxAngle, maxAngle)
	local angle = current + step
	return math.cos(angle), math.sin(angle)
end

local function approach(current: number, target: number, rate: number, dt: number): number
	if current < target then
		return math.min(current + rate * dt, target)
	end
	return math.max(current - rate * dt, target)
end

-- Un pas de glisse. Ne renvoie jamais une vitesse négative, NaN ou au-dessus du plafond.
function SkiRules.Step(state: GlideState, input: GlideInput): GlideState
	local dt = if finite(input.dt) then math.clamp(input.dt, 0, 0.25) else 0
	local cap = if finite(input.cap) then math.max(input.cap, 0) else SKIS.FlatSpeed
	local speed = if finite(state.speed) then math.clamp(state.speed, 0, cap) else 0
	local hx, hz = state.headingX, state.headingZ
	local hLength = if finite(hx) and finite(hz) then math.sqrt(hx * hx + hz * hz) else 0
	if hLength < EPSILON then
		hx, hz = 0, -1
	else
		hx, hz = hx / hLength, hz / hLength
	end
	local mx = if finite(input.moveX) then input.moveX else 0
	local mz = if finite(input.moveZ) then input.moveZ else 0
	local push = math.min(math.sqrt(mx * mx + mz * mz), 1)

	if push <= Movement.MoveDeadzone then
		-- Stick relâché : chasse-neige doux, la glisse garde sa direction.
		speed = math.max(speed - SKIS.GlideDecel * dt, 0)
		return { speed = speed, headingX = hx, headingZ = hz }
	end

	local tx, tz = mx / push, mz / push
	local dot = hx * tx + hz * tz
	if dot < SKIS.BrakeDot and speed > SKIS.PivotSpeed then
		-- Stick tiré à l'opposé de la glisse : freinage franc, direction gardée.
		speed = math.max(speed - SKIS.BrakeDecel * dt, 0)
		return { speed = speed, headingX = hx, headingZ = hz }
	end
	if speed <= SKIS.PivotSpeed then
		hx, hz = tx, tz -- presque arrêté : on pivote d'un coup
	else
		hx, hz = turnToward(hx, hz, tx, tz, SkiRules.TurnRate(speed) * dt)
	end

	local grade = SkiRules.GradeAlong(input.normal, hx, hz)
	local target = SkiRules.TargetSpeed(grade, cap, push)
	if speed < target then
		speed = approach(speed, target, SKIS.PushAccel + SKIS.GravityAccel * math.max(grade, 0), dt)
	else
		-- Au-dessus de la vitesse visée : ralentissement naturel, plus fort en montée.
		speed = approach(speed, target, SKIS.Drag + SKIS.GravityAccel * math.max(-grade, 0), dt)
	end
	return { speed = math.clamp(speed, 0, cap), headingX = hx, headingZ = hz }
end

-- Amplitude à passer à Humanoid:Move pour avancer à `speed` quand la WalkSpeed (écrite par le serveur) vaut
-- `walkSpeed` : 0..1 (le serveur plafonne : on ne dépasse jamais sa WalkSpeed).
function SkiRules.MoveScale(speed: number, walkSpeed: number): number
	if not finite(speed) or not finite(walkSpeed) or walkSpeed <= EPSILON or speed <= 0 then
		return 0
	end
	return math.clamp(speed / walkSpeed, 0, 1)
end

-- ===== Pilotage de la vitesse réelle (contrainte de glisse du client) =====
-- Humanoid:Move NORMALISE son vecteur (constaté en Play le 2026-12-09) : l'amplitude ne règle pas la vitesse. Sur
-- skis, le client tient la vitesse HORIZONTALE de son personnage par une LinearVelocity (plan horizontal, force
-- bornée) dont la consigne vient d'ici : jamais au-delà de la WalkSpeed écrite par le serveur.

-- Vitesse horizontale visée (vx, vz) en studs/s : direction de glisse, vitesse bornée à [0, walkSpeed]. NaN -> 0.
function SkiRules.DriveVelocity(speed: number, headingX: number, headingZ: number, walkSpeed: number): (number, number)
	if not finite(speed) or not finite(walkSpeed) or not finite(headingX) or not finite(headingZ) then
		return 0, 0
	end
	local length = math.sqrt(headingX * headingX + headingZ * headingZ)
	local amount = math.clamp(speed, 0, math.max(walkSpeed, 0))
	if length < EPSILON or amount <= 0 then
		return 0, 0
	end
	return headingX / length * amount, headingZ / length * amount
end

-- Force maximale de la contrainte : masse de l'assemblage × DriveAccel (bornée : pas de force infinie contre un mur
-- ou un objet libre). Masse invalide -> 0 (contrainte inerte : le Humanoid se déplace seul, plafond du serveur).
function SkiRules.DriveForce(mass: number): number
	if not finite(mass) or mass <= 0 then
		return 0
	end
	return mass * SKIS.DriveAccel
end

-- Glisse ramenée à la vitesse horizontale réelle (+ DriveSlack) : contre un mur, la consigne ne reste pas à 80 studs/s
-- (pas de poussée continue dans l'obstacle ; la glisse repart de la vitesse réelle). Jamais négative ; mesure invalide
-- -> glisse inchangée.
function SkiRules.Reconcile(speed: number, actualSpeed: number): number
	local current = if finite(speed) then math.max(speed, 0) else 0
	if not finite(actualSpeed) then
		return current
	end
	return math.min(current, math.max(actualSpeed, 0) + SKIS.DriveSlack)
end

-- Diagnostic : la contrainte ne retient pas la glisse (vitesse réelle au-dessus de la consigne de plus de DriveSlack
-- alors que la consigne est nettement sous la WalkSpeed : sinon on ne distingue pas la contrainte du Humanoid).
function SkiRules.DriveLeaks(target: number, actualSpeed: number, walkSpeed: number): boolean
	if not finite(target) or not finite(actualSpeed) or not finite(walkSpeed) then
		return false
	end
	return target < walkSpeed - SKIS.DriveSlack and actualSpeed > target + SKIS.DriveSlack
end

-- ===== Intention du joueur (Humanoid.MoveDirection) =====
-- Le client lit l'intention dans Humanoid.MoveDirection (monde, déjà relatif à la caméra), écrite par les contrôles du
-- personnage (ControlModule du PlayerModule, ou contrôles du moteur quand le place n'a pas de PlayerModule) AVANT la
-- glisse dans l'image. Risque : si les contrôles se taisent, MoveDirection garde NOTRE dernière écriture (la glisse se
-- nourrirait d'elle-même). Parade : chaque écriture est tournée de ±EchoNudge (signe alterné, moyenne nulle,
-- invisible) ; une lecture qui reproduit notre écriture précédente est un ÉCHO ; un écho continu pendant EchoSeconds =
-- contrôles muets -> intention nulle (chasse-neige jusqu'à l'arrêt). Un stick réel ne peut pas reproduire deux
-- écritures de signes opposés de suite.

export type IntentState = {
	writtenX: number, -- dernière écriture de la glisse (Humanoid:Move), 0 si aucune
	writtenZ: number,
	freshX: number, -- dernière intention lue qui n'était pas un écho
	freshZ: number,
	echoSeconds: number, -- durée continue d'écho
	parity: boolean, -- signe du prochain décalage d'angle
}

local ECHO_NUDGE = 0.002 -- rad (0,11°) : décalage alterné de chaque écriture
local ECHO_TOLERANCE = 0.0005 -- sinus de l'écart d'angle sous lequel deux directions sont « la même »
local ECHO_SECONDS = 0.25 -- écho continu au-delà duquel les contrôles sont jugés muets

SkiRules.EchoNudge = ECHO_NUDGE
SkiRules.EchoTolerance = ECHO_TOLERANCE
SkiRules.EchoSeconds = ECHO_SECONDS

function SkiRules.NewIntent(): IntentState
	return { writtenX = 0, writtenZ = 0, freshX = 0, freshZ = 0, echoSeconds = 0, parity = false }
end

-- Même direction horizontale (à ECHO_TOLERANCE près), les deux vecteurs non nuls. Faux pour NaN.
function SkiRules.SameDirection(ax: number, az: number, bx: number, bz: number): boolean
	if not (finite(ax) and finite(az) and finite(bx) and finite(bz)) then
		return false
	end
	local la = math.sqrt(ax * ax + az * az)
	local lb = math.sqrt(bx * bx + bz * bz)
	if la < EPSILON or lb < EPSILON then
		return false
	end
	local dot = (ax * bx + az * bz) / (la * lb)
	local cross = math.abs(ax * bz - az * bx) / (la * lb)
	return dot > 0 and cross <= ECHO_TOLERANCE
end

-- Intention (monde horizontal, amplitude 0..1) depuis Humanoid.MoveDirection (moveX, moveZ) lue avant la glisse.
function SkiRules.ReadIntent(
	state: IntentState,
	moveX: number,
	moveZ: number,
	dt: number
): (number, number, IntentState)
	local mx = if finite(moveX) then moveX else 0
	local mz = if finite(moveZ) then moveZ else 0
	local length = math.sqrt(mx * mx + mz * mz)
	if length > 1 then
		mx, mz = mx / length, mz / length
	end
	local step = if finite(dt) then math.clamp(dt, 0, 0.25) else 0
	local nextState = table.clone(state)
	if SkiRules.SameDirection(mx, mz, state.writtenX, state.writtenZ) then
		nextState.echoSeconds = state.echoSeconds + step
		if nextState.echoSeconds >= ECHO_SECONDS then
			return 0, 0, nextState -- contrôles muets : on relâche
		end
		return state.freshX, state.freshZ, nextState -- écho bref (image sautée) : dernière vraie intention
	end
	nextState.echoSeconds = 0
	nextState.freshX, nextState.freshZ = mx, mz
	return mx, mz, nextState
end

-- Vecteur à passer à Humanoid:Move : direction de glisse tournée de ±EchoNudge (signe alterné), amplitude `scale`.
-- L'écriture est retenue pour reconnaître l'écho à l'image suivante. Sans glisse (scale 0) : vecteur nul.
function SkiRules.WriteVector(
	state: IntentState,
	headingX: number,
	headingZ: number,
	scale: number
): (number, number, IntentState)
	local nextState = table.clone(state)
	local amount = if finite(scale) then math.clamp(scale, 0, 1) else 0
	local length = if finite(headingX) and finite(headingZ)
		then math.sqrt(headingX * headingX + headingZ * headingZ)
		else 0
	if amount <= 0 or length < EPSILON then
		nextState.writtenX, nextState.writtenZ = 0, 0
		return 0, 0, nextState
	end
	local angle = if state.parity then ECHO_NUDGE else -ECHO_NUDGE
	local c, s = math.cos(angle), math.sin(angle)
	local hx, hz = headingX / length, headingZ / length
	local x = (hx * c - hz * s) * amount
	local z = (hx * s + hz * c) * amount
	nextState.writtenX, nextState.writtenZ = x, z
	nextState.parity = not state.parity
	return x, z, nextState
end

-- Plus de glisse (mode quitté) : aucune écriture à reconnaître.
function SkiRules.ClearWritten(state: IntentState): IntentState
	local nextState = table.clone(state)
	nextState.writtenX, nextState.writtenZ, nextState.echoSeconds = 0, 0, 0
	return nextState
end

-- ===== Mode =====

function SkiRules.NextMode(previous: SkiMode, input: ModeInput): SkiMode
	if not input.owned or not input.onFoot or input.held or input.wanted == false then
		return "Foot"
	end
	if input.offSnowSeconds > 0 then
		-- Hors neige : on garde les skis un court instant (bords de piste, petits trous) puis on déchausse.
		if previous ~= "Foot" and input.offSnowSeconds < SKIS.SnowLeaveSeconds then
			return previous
		end
		return "Foot"
	end
	if previous == "Foot" and input.snowSeconds < SKIS.SnowEnterSeconds then
		return "Foot"
	end
	local grade = if finite(input.grade) then input.grade else 0
	if previous == "Carry" then
		-- À l'épaule : on rechausse dès que la montée devient plus douce que CarryGradeOff (hystérésis).
		return if grade < -SKIS.CarryGradeOff then "Carry" else "Skis"
	end
	if input.moving and input.speed <= SKIS.CarryMaxSpeed and grade < -SKIS.CarryGradeOn then
		return "Carry"
	end
	return "Skis"
end

-- ===== Scène du don (chapitre 2) =====
-- Garantie : jamais d'état bloqué. Don reçu -> plantation dès que le joueur est prêt (à pied, sur la neige, hors
-- cinématique) ; si la plantation échoue pendant GiftWearAfterSeconds de temps prêt CUMULÉ -> chaussage direct.
-- Skis plantés -> invite jusqu'à PromptSeconds s ou PromptLeaveMeters m, puis abandon (chaussage automatique) ; un
-- modèle planté disparu ou sans pièce est abandonné aussitôt. Le mode reste « à pied » (held) au plus
-- GiftWearAfterSeconds + PromptSeconds s de temps prêt.

export type GiftState = {
	pending: boolean, -- don reçu, skis pas encore plantés
	pendingSeconds: number, -- depuis la réception du don
	readySeconds: number, -- temps prêt (à pied, neige, hors cinématique) cumulé sans plantation réussie
	waitingSent: boolean, -- GiftWaiting déjà émis (« Tes skis t'attendent… »)
}

export type GiftInput = { onFoot: boolean, onSnow: boolean, cinematic: boolean, dt: number }

-- "Plant" : essayer de planter maintenant ; "Waiting" : don reçu hors de la neige (une fois) ; "WearNow" : la
-- plantation échoue depuis trop longtemps, chausser directement (le don est clos).
export type GiftAction = "None" | "Plant" | "Waiting" | "WearNow"

export type PlantedInput = {
	valid: boolean, -- modèle planté toujours dans le monde, avec une pièce d'ancrage
	ageSeconds: number, -- depuis la plantation
	distance: number, -- studs entre les skis plantés et le joueur
	reach: number, -- studs : portée de l'invite
	leave: number, -- studs : au-delà, les skis disparaissent
	onFoot: boolean,
	cinematic: boolean,
}

export type PlantedVerdict = "Expire" | "Prompt" | "Wait"

function SkiRules.NewGift(pending: boolean): GiftState
	return { pending = pending, pendingSeconds = 0, readySeconds = 0, waitingSent = false }
end

function SkiRules.GiftStep(state: GiftState, input: GiftInput): (GiftAction, GiftState)
	if not state.pending then
		return "None", state
	end
	local dt = if finite(input.dt) then math.clamp(input.dt, 0, 0.25) else 0
	local nextState = table.clone(state)
	nextState.pendingSeconds = state.pendingSeconds + dt
	if input.onFoot and input.onSnow and not input.cinematic then
		if state.readySeconds >= SKIS.GiftWearAfterSeconds then
			return "WearNow", SkiRules.NewGift(false)
		end
		nextState.readySeconds = state.readySeconds + dt
		return "Plant", nextState
	end
	if not state.waitingSent and nextState.pendingSeconds >= SKIS.GiftWaitingSeconds then
		nextState.waitingSent = true
		return "Waiting", nextState
	end
	return "None", nextState
end

function SkiRules.PlantedStep(input: PlantedInput): PlantedVerdict
	if not input.valid or not finite(input.ageSeconds) or input.ageSeconds >= SKIS.PromptSeconds then
		return "Expire"
	end
	if not finite(input.distance) or input.distance >= input.leave then
		return "Expire"
	end
	if input.onFoot and not input.cinematic and input.distance <= input.reach then
		return "Prompt"
	end
	return "Wait"
end

-- Schéma de SkisWear (Net, sous pcall) : exactement une chaîne "Foot" | "Skis" | "Carry".
function SkiRules.IsValidWearRequest(...: unknown): boolean
	if select("#", ...) ~= 1 then
		return false
	end
	local mode = (...)
	return typeof(mode) == "string" and MODES[mode] == true
end

-- Client : faut-il envoyer `desired` maintenant ? (changement ET écart minimal).
function SkiRules.ShouldSend(desired: SkiMode, sent: SkiMode, lastSentAt: number, now: number): boolean
	return desired ~= sent and now - lastSentAt >= SKIS.WearSendInterval
end

-- ===== Contrôle serveur de la vitesse réelle =====

-- `distance` : déplacement horizontal (studs) pendant `seconds` ; `allowedSpeed` : plus haute WalkSpeed écrite par le
-- serveur pendant la fenêtre. "Jump" : téléportation (base remise à zéro) ; "Over" : faute ; "Ok".
function SkiRules.SpeedVerdict(
	distance: number,
	seconds: number,
	allowedSpeed: number,
	config: Movement.SpeedCheckConfig?
): Verdict
	local c = config or CHECK
	if not finite(distance) or not finite(seconds) or seconds <= 0 then
		return "Ok"
	end
	if distance > c.TeleportStuds then
		return "Jump"
	end
	local allowed = (if finite(allowedSpeed) then math.max(allowedSpeed, 0) else 0) * c.Tolerance * seconds
		+ c.SlackStuds
	return if distance > allowed then "Over" else "Ok"
end

return table.freeze(SkiRules)
