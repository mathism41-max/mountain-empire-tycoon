--!strict
-- GroomerRules : règles PURES de la conduite de la dameuse (trajet le long de la piste, intention « avancer » à durée limitée, vitesse plafonnée, tronçons damés, sortie du garage, point de descente du joueur). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance ; Vector2 seulement), testé par tests/unit/Groomer.spec.
-- Référence : GDD v1.3 §10.2, critères §10.8 n° 2, 3, 14 et 15. Valeurs : Config/Economy.Groomer, Economy.Snow.
-- Appliqué par GroomerService (serveur, AUTORITÉ) : le client n'envoie que « j'appuie / je lâche l'accélérateur » et
-- un décalage latéral visuel (-1..1). Aucune vitesse, position ni tronçon venant du client n'est lu.
--
-- Déroulé d'un passage (GDD : « 10 s (monter, sortir du garage) + longueur / 6 m/s ») :
--   Boarding : Economy.Groomer.BoardSeconds ; la dameuse sort du garage et rejoint le bas de la piste (automatique,
--              l'accélérateur n'a pas d'effet) ;
--   Driving  : tant que l'intention « avancer » est valide (renouvelée au plus tard toutes les ThrottleHoldSeconds),
--              la dameuse MONTE le long du tracé à Economy.Groomer.SpeedMps, sur rails (sans physique) ; relâcher =
--              arrêt immédiat. La progression d'un pas est bornée par la durée RÉELLE écoulée côté serveur (et par
--              MaxStepSeconds) : spammer l'intention ne fait jamais aller plus vite (critère 15) ;
--   Done     : en haut de la piste, tous les tronçons sont damés ; retour au garage après FinishSeconds.
-- Tronçons : ceux de SnowRules (Economy.Snow.SectionLength, indice 1 = départ de la piste, en HAUT). La dameuse part
-- du BAS : un tronçon passe à Snow.Groomed quand elle l'a entièrement traversé (son bord amont atteint). Quitter à
-- mi-chemin garde les tronçons déjà damés (ils sont écrits au fur et à mesure par SlopeService).
--
-- DEC-085 (docs/design/DAMEUSE_AMELIORABLE.md v0.1 ; §11 choix 1, 2, 3 et 5) : dameuse améliorable.
--   Machine (pastilles de la clé "Groomer" de `upgrades`, Config/EconomyProgression.Upgrades.Groomer) : vitesse de la
--   machine (6 -> 8,4 m/s, plafond MachineSpeedCap), largeur (usure −7,5 % par pastille, plafond MaxWidthCut ; bande
--   de stries), confort (sortie du garage 10 -> 4 s ; régulateur, enchaînement, cabine chauffée, panoramique).
--   Vitesse d'un passage = vitesse machine × (1 + arbre GroomerSpeed plafonné à 0,25), jamais plus de TotalSpeedCap.
--   Usure de la neige = max(WearFloor ; (1 − arbre SnowWear) × (1 − largeur)) (WearFactor).
--   Régulateur (Cruise) : une intention « avancer » tient l'accélérateur jusqu'à une intention « relâcher » (Intent).
--   Enchaînement (Chain) : à la fin d'une piste, la session passe seule à la suivante (NextLeg, NewLeg : transfert de
--   TransferSeconds, chaque piste au plus une fois, seulement celles connues au départ). Appris aussi par Lina
--   (mission LinaMission réussie, spec §8.2 point 5).
--   §8.1 (point 4, « mesurer d'abord ») : LossMeter, mesure en debug de la recette perdue pendant un damage.

local BuildGeometry = require(script.Parent.BuildGeometry)
local Economy = require(script.Parent.Parent.Config.Economy)
local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
local Refonte = require(script.Parent.Parent.Types.Refonte)
local SnowRules = require(script.Parent.SnowRules)
local World = require(script.Parent.Parent.Config.World)

local GROOMER = Economy.Groomer
local SECTION = Economy.Snow.SectionLength
local EPSILON = 1e-9

export type Machine = Refonte.GroomerMachine
export type Phase = "Boarding" | "Driving" | "Done"

-- Trajet de la dameuse : du BAS de la piste (index 1) vers le HAUT, repère local de la vallée.
export type Path = {
	points: { Vector2 },
	heights: { number }, -- hauteur MONDE mesurée par le serveur sous chaque point
	cumulative: { number }, -- distance le long du trajet depuis le bas (m), cumulative[#points] = total
	total: number, -- m (= longueur de la piste mesurée par SlopeRules)
}

-- État d'un passage (serveur). Temps en secondes (horloge serveur, os.clock()).
export type Drive = {
	phase: Phase,
	startedAt: number,
	boardEnd: number,
	progress: number, -- m parcourus depuis le bas (0..total)
	total: number,
	sectionCount: number,
	passed: number, -- tronçons entièrement traversés depuis le bas (0..sectionCount)
	throttleUntil: number, -- l'accélérateur est tenu jusqu'à cet instant (0 = relâché)
	lateral: number, -- -1..1, décalage latéral visuel
	lastStep: number,
	doneAt: number?,
	speedBonus: number?, -- 2026-12-08 : arbre « GroomerSpeed » (0..0,25), +x % de vitesse
	-- DEC-085 : vitesse du passage (m/s, machine × arbre, plafonnée ; absente = ancienne règle) et régulateur.
	speed: number?,
	cruise: boolean?,
	-- 2026-12-09 (mouvement continu) : la direction tient jusqu'à cet instant sans renouvellement (absent = 0).
	lateralUntil: number?,
}

-- 2026-12-09 (mouvement continu) : pose réelle de la dameuse tenue par le SERVEUR (plan local de la vallée) et
-- diagnostics (sauts d'une image mesurés pendant la conduite, pas pendant la sortie du garage).
export type Motion = {
	ready: boolean, -- false avant la 1re pose (la 1re pose est prise telle quelle)
	pos: Vector2, -- studs
	heading: Vector2, -- unitaire : regard de la dameuse
	offset: number, -- studs : décalage latéral par rapport à l'axe de la piste (+ = vers `right` de PathFrame)
	frames: number, -- images mesurées (conduite)
	snaps: number, -- images où la pose a sauté (> SnapLateral studs de côté ou > SnapYaw de rotation)
	lateralJumpMax: number, -- studs : plus grand déplacement de côté en une image (conduite)
	yawRateMax: number, -- degrés/s : plus grande vitesse de rotation (conduite)
}

-- Obstacle pour l'écart des figurants : emprise d'une dameuse dans un plan (studs).
export type Footprint = {
	center: Vector2, -- centre de l'emprise
	forward: Vector2, -- unitaire : avant de la dameuse
	halfWidth: number,
	halfLength: number,
}

local GroomerRules = {}

GroomerRules.ThrottleHoldSeconds = 0.5 -- une intention « avancer » tient l'accélérateur au plus 0,5 s
GroomerRules.ResendSeconds = 0.2 -- le client renvoie l'intention toutes les 0,2 s tant qu'il maintient
GroomerRules.MaxStepSeconds = 0.25 -- un pas serveur n'avance jamais de plus de 0,25 s de conduite (saccade)
GroomerRules.FinishSeconds = 2.5 -- pause en haut de la piste (« Piste damée ! ») avant le retour au garage
GroomerRules.ExitClearance = 6 -- studs devant l'ouverture du garage où le joueur est reposé
GroomerRules.HalfWidth = 6.5 -- demi-largeur de la dameuse greybox (studs, échelle du kit)
GroomerRules.SpeedMps = GROOMER.SpeedMps
GroomerRules.BoardSeconds = GROOMER.BoardSeconds
GroomerRules.SteerHoldSeconds = 0.6 -- 2026-12-09 : une intention de direction tient au plus 0,6 s

-- DEC-085 : plafonds de la spec §6 et constantes de la dameuse améliorable.
GroomerRules.UpgradeKey = "Groomer" -- clé du champ `upgrades` (UpgradeRules.FixtureIds.Groomer)
GroomerRules.MachineSpeedCap = 8.4 -- m/s, vitesse de la machine seule (V3)
GroomerRules.TreeSpeedCap = 0.25 -- bonus de l'arbre GroomerSpeed
GroomerRules.TotalSpeedCap = 10.5 -- m/s, machine × arbre (8,4 × 1,25)
GroomerRules.MaxWidthCut = 0.30 -- usure en moins due à la largeur (L4)
GroomerRules.WearFloor = 0.5 -- facteur d'usure combiné (arbre × largeur) jamais sous la moitié
GroomerRules.MinBoardSeconds = 4 -- sortie du garage (C4)
GroomerRules.BaseBandStuds = 13.6 -- bande de stries sans pastille (largeur de MET_Vehicle_Groomer_A)
GroomerRules.TransferSeconds = 4 -- enchaînement : transfert d'une piste à la suivante (au lieu du garage)
GroomerRules.LinaMission = "Ch07M1" -- mission où Lina apprend l'enchaînement (spec §8.2 b, DEC-085 point 5)
-- Clé de texte PROVISOIRE de la réplique de Lina (texte : narrative-designer ; UI/Strings.Groomer.LinaChain : ui-ux).
GroomerRules.LinaChainTextKey = "Groomer.LinaChain"

local function unitOr(v: Vector2, fallback: Vector2): Vector2
	if v.Magnitude < 1e-6 or v.X ~= v.X or v.Y ~= v.Y then
		return fallback
	end
	return v.Unit
end

-- ===== Intention du client =====

-- Arguments de la Remote GroomerDrive : (throttle: boolean, lateral: nombre fini dans -1..1). Rien d'autre (SEC-04 :
-- nombre EXACT d'arguments, comme SnowmobileRules.IsValidDrive).
function GroomerRules.IsValidDrive(throttle: unknown, lateral: unknown, ...: unknown): boolean
	return select("#", ...) == 0
		and typeof(throttle) == "boolean"
		and typeof(lateral) == "number"
		and lateral == lateral
		and lateral >= -1
		and lateral <= 1
end

-- ===== Damage de nuit (retour PS5 du créateur, 2026-12-08 : « on dame pendant qu'il y a les skieurs, pas RP ») =====
-- Comme dans une vraie station, la dameuse ne sort que la NUIT (phase "Night" de DayCycleRules, 5 min sur 20) ; refus
-- "Daytime" le jour. Pendant le passage, les remontées de la station du joueur cessent d'embarquer
-- (VisitorRules : env.liftsPaused) : la piste se vide derrière les derniers skieurs, aucun nouveau ne monte.

-- La dameuse peut-elle partir dans la phase `phase` du cycle (Types/Alpha.DayPhase) ?
function GroomerRules.CanStartIn(phase: string): boolean
	return phase == "Night"
end

-- ===== Choix de la piste (2026-12-08, mission 7.2 « toutes les pistes damées » ; extrait en U0-B) =====

-- Piste candidate (SlopeService : pistes VALIDES avec neige et modèle). mean = neige moyenne 0..100, length en m.
export type SlopeCandidate = { id: number, mean: number, length: number }

GroomerRules.PickTolerance = 0.01 -- écart de neige moyenne en dessous duquel deux pistes sont à égalité

-- Piste que la prochaine sortie de la dameuse prend : la MOINS damée (neige moyenne la plus basse) ; à égalité
-- (PickTolerance), la plus longue ; à égalité encore, la première de la liste (ordre de la station). nil si vide.
-- Chaque sortie dame donc une piste différente, jusqu'à ce que toutes soient au même niveau.
function GroomerRules.PickSlope(candidates: { SlopeCandidate }): number?
	local bestId: number? = nil
	local bestMean, bestLength = math.huge, 0
	for _, candidate in candidates do
		local mean = if candidate.mean == candidate.mean then candidate.mean else 0
		local length = if candidate.length == candidate.length then candidate.length else 0
		local tied = math.abs(mean - bestMean) <= GroomerRules.PickTolerance
		if bestId == nil or (mean < bestMean and not tied) or (tied and length > bestLength) then
			bestId, bestMean, bestLength = candidate.id, mean, length
		end
	end
	return bestId
end

-- ===== Dameuse améliorable (DEC-085) =====

local function finite(value: unknown, fallback: number): number
	return if typeof(value) == "number" and value == value and math.abs(value) ~= math.huge then value else fallback
end

-- Pastilles achetées d'une ligne (entier 0..#steps ; valeur absente ou invalide : 0).
local function bought(lines: { [string]: number }?, line: Refonte.UpgradeLineSpec): number
	local raw = if lines then lines[line.id] else nil
	return math.clamp(math.floor(finite(raw, 0)), 0, #line.steps)
end

-- Machine du joueur : `lines` = pastilles de la clé "Groomer" (nil = aucune), `linaChain` = mission de Lina réussie
-- (l'enchaînement est appris sans la pastille Confort 2). Lignes reconnues par leur EFFET (GroomerSpeedMps,
-- GroomerWear, GroomerBoardSeconds). Tous les plafonds de la spec §6 sont appliqués ici.
function GroomerRules.Machine(lines: { [string]: number }?, linaChain: boolean?, config: any?): Machine
	local machine: Machine = {
		speedLevel = 0,
		widthLevel = 0,
		comfortLevel = 0,
		speedMps = GROOMER.SpeedMps,
		wearCut = 0,
		bandStuds = GroomerRules.BaseBandStuds,
		boardSeconds = GROOMER.BoardSeconds,
		cruise = false,
		chain = false,
		chainFromLina = false,
		cab = false,
		panorama = false,
	}
	local progression = (config or EconomyProgression) :: any
	local target = progression.Upgrades.Groomer :: Refonte.UpgradeTargetSpec?
	local lineSpecs: { Refonte.UpgradeLineSpec } = if target then target.lines else {}
	for _, line in lineSpecs do
		local n = bought(lines, line)
		if line.effect == "GroomerSpeedMps" then
			machine.speedLevel = n
			local add = 0
			for index = 1, n do
				add += math.max(0, finite(line.perStep[index], 0))
			end
			machine.speedMps = math.clamp(GROOMER.SpeedMps + add, GROOMER.SpeedMps, GroomerRules.MachineSpeedCap)
		elseif line.effect == "GroomerWear" then
			machine.widthLevel = n
			local cut = 0
			for index = 1, n do
				cut += math.max(0, finite(line.perStep[index], 0))
			end
			machine.wearCut = math.clamp(cut, 0, GroomerRules.MaxWidthCut)
			local bands = line.bandStuds
			if n > 0 and bands then
				machine.bandStuds = math.max(GroomerRules.BaseBandStuds, finite(bands[n], GroomerRules.BaseBandStuds))
			end
		elseif line.effect == "GroomerBoardSeconds" then
			machine.comfortLevel = n
			if n > 0 then
				machine.boardSeconds = math.clamp(
					finite(line.perStep[n], GROOMER.BoardSeconds),
					GroomerRules.MinBoardSeconds,
					GROOMER.BoardSeconds
				)
			end
			for index = 1, n do
				local feature = if line.features then line.features[index] else nil
				if feature == "Cruise" then
					machine.cruise = true
				elseif feature == "Chain" then
					machine.chain = true
				elseif feature == "Cab" then
					machine.cab = true
				elseif feature == "Panorama" then
					machine.panorama = true
				end
			end
		end
	end
	if linaChain == true and not machine.chain then
		machine.chain = true
		machine.chainFromLina = true
	end
	return machine
end

-- Lina apprend-elle l'enchaînement (mission réussie, pastille Confort 2 pas encore achetée) ? Spec §8.2 b.
function GroomerRules.LinaTeachesChain(lines: { [string]: number }?, missionDone: boolean): boolean
	return missionDone and not GroomerRules.Machine(lines, false).chain
end

-- Vitesse d'un passage (m/s, serveur seulement) : machine × (1 + arbre plafonné à TreeSpeedCap), jamais plus de
-- TotalSpeedCap. `machine` absente : machine de base (6 m/s).
function GroomerRules.DriveSpeed(machine: Machine?, treeBonus: number?): number
	local base = if machine
		then math.clamp(finite(machine.speedMps, GROOMER.SpeedMps), GROOMER.SpeedMps, GroomerRules.MachineSpeedCap)
		else GROOMER.SpeedMps
	local bonus = math.clamp(finite(treeBonus, 0), 0, GroomerRules.TreeSpeedCap)
	return math.min(GroomerRules.TotalSpeedCap, base * (1 + bonus))
end

-- Facteur d'usure de la neige (spec §2.5) : max(WearFloor ; (1 − arbre SnowWear) × (1 − largeur)), 1 sans effet.
function GroomerRules.WearFactor(treeWear: number?, widthCut: number?): number
	local tree = math.clamp(finite(treeWear, 0), 0, 1)
	local width = math.clamp(finite(widthCut, 0), 0, GroomerRules.MaxWidthCut)
	return math.clamp((1 - tree) * (1 - width), GroomerRules.WearFloor, 1)
end

-- Enchaînement : piste suivante de la session parmi `candidates` (SlopeService.GetGroomCandidates), sans celles déjà
-- prises (`done`) et, si `allowed` est donné, seulement celles connues au départ de la session (une piste tracée
-- pendant la session attend la suivante, spec §7). Même ordre que PickSlope. nil s'il n'en reste aucune.
function GroomerRules.NextLeg(
	candidates: { SlopeCandidate },
	done: { [number]: boolean },
	allowed: { [number]: boolean }?
): number?
	local rest: { SlopeCandidate } = {}
	for _, candidate in candidates do
		if not done[candidate.id] and (allowed == nil or allowed[candidate.id] == true) then
			table.insert(rest, candidate)
		end
	end
	return GroomerRules.PickSlope(rest)
end

-- Pistes encore possibles dans la session (même filtre que NextLeg), pour le compteur « Piste 2 / 5 ».
function GroomerRules.RemainingLegs(
	candidates: { SlopeCandidate },
	done: { [number]: boolean },
	allowed: { [number]: boolean }?
): number
	local count = 0
	for _, candidate in candidates do
		if not done[candidate.id] and (allowed == nil or allowed[candidate.id] == true) then
			count += 1
		end
	end
	return count
end

-- ===== Trajet =====

-- Trajet du bas vers le haut à partir des échantillons de la mesure serveur (SlopeRules : du départ en haut à
-- l'arrivée en bas, hauteurs monde). Distances 3D converties en mètres puis recalées sur `lengthMeters` (même
-- découpage en tronçons que SnowRules). nil si moins de 2 échantillons ou longueur invalide.
function GroomerRules.BuildPath(samples: { Vector2 }, heights: { number }, lengthMeters: number): Path?
	local count = #samples
	if count < 2 or #heights < count or not (lengthMeters > 0) then
		return nil
	end
	local points: { Vector2 } = table.create(count)
	local ys: { number } = table.create(count)
	for index = 1, count do
		points[index] = samples[count - index + 1]
		ys[index] = heights[count - index + 1]
	end
	local raw: { number } = table.create(count, 0)
	for index = 2, count do
		local flat = (points[index] - points[index - 1]).Magnitude
		local rise = ys[index] - ys[index - 1]
		raw[index] = raw[index - 1] + math.sqrt(flat * flat + rise * rise) / World.StudsPerMeter
	end
	local scale = if raw[count] > EPSILON then lengthMeters / raw[count] else 0
	local cumulative: { number } = table.create(count, 0)
	for index = 2, count do
		cumulative[index] = if scale > 0 then raw[index] * scale else lengthMeters * (index - 1) / (count - 1)
	end
	cumulative[count] = lengthMeters
	return { points = points, heights = ys, cumulative = cumulative, total = lengthMeters }
end

-- Position (plan local), hauteur interpolée et direction de montée (unitaire) à `meters` du bas.
function GroomerRules.PoseAt(path: Path, meters: number): (Vector2, number, Vector2)
	local points, cumulative = path.points, path.cumulative
	local s = math.clamp(if meters == meters then meters else 0, 0, path.total)
	local index = 2
	while index < #points and cumulative[index] < s do
		index += 1
	end
	local a, b = points[index - 1], points[index]
	local span = cumulative[index] - cumulative[index - 1]
	local t = if span > EPSILON then math.clamp((s - cumulative[index - 1]) / span, 0, 1) else 0
	local height = path.heights[index - 1] + (path.heights[index] - path.heights[index - 1]) * t
	return a:Lerp(b, t), height, unitOr(b - a, Vector2.new(0, 1))
end

-- ===== Passage =====

function GroomerRules.SectionCount(lengthMeters: number): number
	return SnowRules.SectionCount(lengthMeters)
end

-- Nouveau passage. DEC-085 : `machine` (GroomerRules.Machine, absente = machine de base) donne la vitesse, la sortie
-- du garage et le régulateur ; la vitesse est figée pour tout le passage (un achat compte au passage suivant).
function GroomerRules.NewDrive(lengthMeters: number, now: number, speedBonus: number?, machine: Machine?): Drive
	local bonus = math.clamp(finite(speedBonus, 0), 0, GroomerRules.TreeSpeedCap)
	local board = if machine
		then math.clamp(
			finite(machine.boardSeconds, GROOMER.BoardSeconds),
			GroomerRules.MinBoardSeconds,
			GROOMER.BoardSeconds
		)
		else GROOMER.BoardSeconds
	return {
		speedBonus = bonus,
		speed = GroomerRules.DriveSpeed(machine, bonus),
		cruise = machine ~= nil and machine.cruise == true,
		phase = "Boarding",
		startedAt = now,
		boardEnd = now + board,
		progress = 0,
		total = lengthMeters,
		sectionCount = SnowRules.SectionCount(lengthMeters),
		passed = 0,
		throttleUntil = 0,
		lateral = 0,
		lateralUntil = 0,
		lastStep = now,
		doneAt = nil,
	}
end

-- DEC-085, enchaînement : passage sur la piste suivante de la même session (transfert de TransferSeconds en phase
-- Boarding, sans retour au garage). Même vitesse et même régulateur ; un régulateur ENGAGÉ le reste (une seule
-- pression pour toute la nuit) ; un accélérateur tenu à la main doit être renouvelé (comme avant).
function GroomerRules.NewLeg(previous: Drive, lengthMeters: number, now: number): Drive
	local leg: Drive = {
		speedBonus = previous.speedBonus,
		speed = previous.speed,
		cruise = previous.cruise,
		phase = "Boarding",
		startedAt = now,
		boardEnd = now + GroomerRules.TransferSeconds,
		progress = 0,
		total = lengthMeters,
		sectionCount = SnowRules.SectionCount(lengthMeters),
		passed = 0,
		throttleUntil = if previous.cruise == true and previous.throttleUntil == math.huge then math.huge else 0,
		lateral = 0,
		lateralUntil = 0,
		lastStep = now,
		doneAt = nil,
	}
	return leg
end

-- Intention du client (déjà validée par IsValidDrive) : maintenir (renouvelle l'accélérateur pour
-- ThrottleHoldSeconds) ou relâcher (arrêt immédiat). Ne fait JAMAIS avancer la dameuse : seul Step le fait.
-- DEC-085, régulateur (drive.cruise, contrôlé par le SERVEUR : Confort 1 acheté) : « avancer » tient l'accélérateur
-- jusqu'à une intention « relâcher » (ou la sortie). La vitesse reste celle du serveur : un client muet n'avance pas
-- plus vite, il finit seulement la piste (spec §7).
function GroomerRules.Intent(drive: Drive, now: number, throttle: boolean, lateral: number)
	if drive.cruise == true then
		drive.throttleUntil = if throttle then math.huge else 0
	else
		drive.throttleUntil = if throttle then now + GroomerRules.ThrottleHoldSeconds else 0
	end
	drive.lateral = math.clamp(if lateral == lateral then lateral else 0, -1, 1)
	-- 2026-12-09 : la direction est une intention à durée limitée, comme l'accélérateur (une intention « tout droit »
	-- perdue ne fait pas dériver la dameuse jusqu'au bord).
	drive.lateralUntil = now + GroomerRules.SteerHoldSeconds
end

-- Direction en vigueur à `now` (-1..1) : la dernière intention si elle n'a pas expiré, sinon 0.
function GroomerRules.EffectiveSteer(drive: Drive, now: number): number
	if now < (drive.lateralUntil or 0) then
		return drive.lateral
	end
	return 0
end

-- Régulateur engagé (voyant « Régulateur ») ?
function GroomerRules.IsCruising(drive: Drive): boolean
	return drive.cruise == true and drive.throttleUntil == math.huge
end

-- QA m2 (2026-12-09) : côté client, le régulateur bascule depuis l'état du SERVEUR (attribut GroomerCruise), pas
-- depuis un état local qui a pu diverger (intention « relâcher » rejetée par la limite de débit). Tant que l'état voulu
-- diffère de celui du serveur, l'intention est renvoyée toutes les CruiseResendSeconds.
GroomerRules.CruiseResendSeconds = 0.5

-- Nouvel état voulu après une PRESSION brève. `wanted` : dernier état envoyé ; `serverCruise` : attribut serveur ;
-- `sinceSend` : secondes depuis cet envoi. Une demande encore « en vol » (différente du serveur, envoyée il y a moins
-- de CruiseResendSeconds) sert de base, pour qu'une double pression rapide ne renvoie pas deux fois la même chose.
function GroomerRules.CruiseToggle(wanted: boolean, serverCruise: boolean, sinceSend: number): boolean
	local inFlight = wanted ~= serverCruise and sinceSend == sinceSend and sinceSend < GroomerRules.CruiseResendSeconds
	return not (if inFlight then wanted else serverCruise)
end

-- Renvoyer l'état voulu ? (il diffère de celui du serveur depuis au moins CruiseResendSeconds).
function GroomerRules.CruiseNeedsResend(wanted: boolean, serverCruise: boolean, sinceSend: number): boolean
	return wanted ~= serverCruise and not (sinceSend < GroomerRules.CruiseResendSeconds)
end

-- Tronçons entièrement traversés depuis le bas quand la dameuse est à `progress` m du bas.
function GroomerRules.PassedCount(sectionCount: number, total: number, progress: number): number
	local fromTop = math.max(0, total - progress)
	local ahead = math.clamp(math.ceil(fromTop / SECTION - EPSILON), 0, sectionCount)
	return sectionCount - ahead
end

-- Indices (1 = haut) des tronçons passés de `fromPassed` à `toPassed` tronçons traversés depuis le bas.
function GroomerRules.NewSections(sectionCount: number, fromPassed: number, toPassed: number): { number }
	local list: { number } = {}
	for passed = fromPassed + 1, toPassed do
		table.insert(list, sectionCount - passed + 1)
	end
	return list
end

-- Avance le passage jusqu'à `now` (horloge serveur). Renvoie les indices des tronçons nouvellement damés.
-- Vitesse plafonnée : progression <= SpeedMps x durée pendant laquelle l'accélérateur était tenu, bornée par
-- MaxStepSeconds par pas ; rien pendant Boarding ni après Done.
function GroomerRules.Step(drive: Drive, now: number): { number }
	if drive.phase == "Done" then
		drive.lastStep = now
		return {}
	end
	if drive.phase == "Boarding" then
		if now < drive.boardEnd then
			drive.lastStep = now
			return {}
		end
		drive.phase = "Driving"
		drive.lastStep = drive.boardEnd
	end
	local from = math.max(drive.lastStep, drive.boardEnd)
	local to = math.min(now, drive.throttleUntil)
	local dt = math.clamp(to - from, 0, GroomerRules.MaxStepSeconds)
	drive.lastStep = math.max(drive.lastStep, now)
	if dt > 0 then
		local speed = drive.speed or GroomerRules.DriveSpeed(nil, drive.speedBonus)
		drive.progress = math.min(drive.total, drive.progress + dt * speed)
	end
	local passed = GroomerRules.PassedCount(drive.sectionCount, drive.total, drive.progress)
	local groomed = GroomerRules.NewSections(drive.sectionCount, drive.passed, passed)
	drive.passed = passed
	if drive.progress >= drive.total - EPSILON then
		drive.progress = drive.total
		drive.phase = "Done"
		drive.doneAt = now
	end
	return groomed
end

-- Accélérateur tenu à cet instant ?
function GroomerRules.IsThrottling(drive: Drive, now: number): boolean
	return drive.phase == "Driving" and now < drive.throttleUntil
end

-- Avancement affiché (« Piste damée 45 % ») : 0..1.
function GroomerRules.Progress(drive: Drive): number
	return if drive.total > 0 then math.clamp(drive.progress / drive.total, 0, 1) else 0
end

-- Fin du passage (pause « Piste damée ! » écoulée) ?
function GroomerRules.IsFinished(drive: Drive, now: number): boolean
	return drive.phase == "Done" and now >= (drive.doneAt or now) + GroomerRules.FinishSeconds
end

-- ===== Lissage côté client (2026-12-08 ; U0-B : aussi pour les dameuses des autres joueurs) =====

GroomerRules.SmoothRate = 10 -- 1/s : ~0,1 s de retard visuel de la copie locale
GroomerRules.SmoothSnap = 40 -- studs : au-delà, la copie se recale d'un coup (téléportation, 1re image)

-- Pose suivante de la copie locale : rejoint `target` (pose reçue du serveur) en douceur, indépendamment de la
-- cadence d'images ; recalée d'un coup sans pose précédente, au-delà de SmoothSnap ou si `dt` est absurde.
function GroomerRules.SmoothPose(pose: CFrame?, target: CFrame, dt: number): CFrame
	if pose == nil or dt ~= dt or dt < 0 or (pose.Position - target.Position).Magnitude > GroomerRules.SmoothSnap then
		return target
	end
	return pose:Lerp(target, 1 - math.exp(-GroomerRules.SmoothRate * math.min(dt, 1)))
end

-- Durée d'un passage complet, accélérateur tenu (GDD : 63 s pour 316 m). U0-B (P10) : `speedBonus` = bonus de vitesse
-- de l'arbre (GroomerSpeed), borné comme NewDrive (0..0,25) ; absent : 0. DEC-085 : `machine` (vitesse et sortie du
-- garage améliorées) ; absente : machine de base. Pour l'interface : « Piste d'Émile : 59 s -> 54 s ».
function GroomerRules.ExpectedSeconds(lengthMeters: number, speedBonus: number?, machine: Machine?): number
	local board = if machine
		then math.clamp(
			finite(machine.boardSeconds, GROOMER.BoardSeconds),
			GroomerRules.MinBoardSeconds,
			GROOMER.BoardSeconds
		)
		else GROOMER.BoardSeconds
	return board + lengthMeters / GroomerRules.DriveSpeed(machine, speedBonus)
end

-- ===== §8.1 : recette perdue pendant un damage (mesure en debug, DEC-085 point 4 « mesurer d'abord ») =====
-- Une fois par seconde réelle (VisitorService) : recette de la seconde, clients repartis, remontées arrêtées ou non.
-- Référence = recette moyenne par seconde des LossBaselineSeconds dernières secondes SANS damage. Une fenêtre s'ouvre
-- à la première seconde arrêtée et se ferme LossRecoverySeconds après la dernière (les skieurs restés en file
-- remontent ensuite : leur recette est rattrapée). Perte = référence × durée − recette de la fenêtre (>= 0) ; part
-- d'un cycle = perte / (référence × durée d'un cycle jour + nuit). Affichage MET_Debug seulement, rien n'est décidé.
GroomerRules.LossBaselineSeconds = 120
GroomerRules.LossRecoverySeconds = 60

export type LossRecord = {
	seconds: number, -- durée de la fenêtre (arrêt + rattrapage), s
	pausedSeconds: number, -- secondes avec les remontées arrêtées
	earned: number, -- centimes encaissés pendant la fenêtre
	expected: number, -- centimes attendus sans damage (référence × durée)
	loss: number, -- centimes perdus (>= 0)
	share: number, -- part de la recette d'un cycle (0..1)
	lost: number, -- clients repartis pendant la fenêtre
	baselinePerSecond: number, -- centimes par seconde avant le damage
}

export type LossMeter = {
	ring: { number },
	index: number,
	filled: number,
	active: {
		seconds: number,
		pausedSeconds: number,
		earned: number,
		lost: number,
		quiet: number,
		baseline: number,
	}?,
	last: LossRecord?,
	count: number, -- fenêtres terminées
	totalLoss: number, -- centimes perdus, toutes fenêtres
}

function GroomerRules.NewLossMeter(): LossMeter
	return {
		ring = table.create(GroomerRules.LossBaselineSeconds, 0),
		index = 0,
		filled = 0,
		active = nil,
		last = nil,
		count = 0,
		totalLoss = 0,
	}
end

local function baselineOf(meter: LossMeter): number
	if meter.filled == 0 then
		return 0
	end
	local sum = 0
	for index = 1, meter.filled do
		sum += meter.ring[index]
	end
	return sum / meter.filled
end

-- Une seconde réelle. Renvoie la fenêtre qui vient de se fermer (sinon nil).
function GroomerRules.LossTick(
	meter: LossMeter,
	paused: boolean,
	earned: number,
	lost: number,
	cycleSeconds: number
): LossRecord?
	local cents = math.max(0, finite(earned, 0))
	local gone = math.max(0, finite(lost, 0))
	local active = meter.active
	if paused and active == nil then
		active = { seconds = 0, pausedSeconds = 0, earned = 0, lost = 0, quiet = 0, baseline = baselineOf(meter) }
		meter.active = active
	end
	if active == nil then
		local size = #meter.ring
		meter.index = meter.index % size + 1
		meter.ring[meter.index] = cents
		meter.filled = math.min(size, meter.filled + 1)
		return nil
	end
	active.seconds += 1
	active.earned += cents
	active.lost += gone
	if paused then
		active.pausedSeconds += 1
		active.quiet = 0
		return nil
	end
	active.quiet += 1
	if active.quiet < GroomerRules.LossRecoverySeconds then
		return nil
	end
	local expected = active.baseline * active.seconds
	local loss = math.max(0, expected - active.earned)
	local cycleRevenue = active.baseline * math.max(1, finite(cycleSeconds, 1))
	local record: LossRecord = {
		seconds = active.seconds,
		pausedSeconds = active.pausedSeconds,
		earned = active.earned,
		expected = math.floor(expected + 0.5),
		loss = math.floor(loss + 0.5),
		share = if cycleRevenue > 0 then math.clamp(loss / cycleRevenue, 0, 1) else 0,
		lost = active.lost,
		baselinePerSecond = active.baseline,
	}
	meter.active = nil
	meter.last = record
	meter.count += 1
	meter.totalLoss += record.loss
	return record
end

-- ===== Sortie du garage et descente du joueur =====

-- Direction « avant » (ouverture) d'un objet posé : -Z local du modèle, tournée de son orientation.
function GroomerRules.FrontDirection(turn: number): Vector2
	return BuildGeometry.Rotate(Vector2.new(0, -1), BuildGeometry.YawOf(turn))
end

-- Pose pendant la sortie du garage (t = 0..1 de Boarding) : de la place de parking (`from`, regard `fromDir`) au
-- bas de la piste (`to`, regard vers l'amont `toDir`), mouvement adouci ; le regard suit le trajet puis s'aligne.
function GroomerRules.BoardingPose(
	from: Vector2,
	fromDir: Vector2,
	to: Vector2,
	toDir: Vector2,
	t: number
): (Vector2, Vector2)
	local clamped = math.clamp(if t == t then t else 1, 0, 1)
	local eased = clamped * clamped * (3 - 2 * clamped)
	local travel = unitOr(to - from, toDir)
	local function blend(a: Vector2, b: Vector2, w: number): Vector2
		return unitOr(a:Lerp(b, math.clamp(w, 0, 1)), b)
	end
	local direction = blend(unitOr(fromDir, travel), travel, clamped / 0.15)
	direction = blend(direction, unitOr(toDir, travel), (clamped - 0.7) / 0.3)
	return from:Lerp(to, eased), direction
end

-- Point où le joueur est reposé en quittant la dameuse : ExitClearance studs devant l'ouverture du garage (hors de
-- son emprise). Le serveur le passe ensuite à ConstructionRules.FindSpawnPoint (aucun objet à moins de
-- World.AvatarClearance, terrain présent) : aucun avatar coincé dans le garage (critère 14).
function GroomerRules.ExitPoint(center: Vector2, depth: number, turn: number): Vector2
	return center + GroomerRules.FrontDirection(turn) * (depth / 2 + GroomerRules.ExitClearance)
end

-- Marge latérale (studs) dont la dameuse dispose de chaque côté de l'axe du ruban de `ribbonWidth`.
function GroomerRules.LateralRoom(ribbonWidth: number): number
	local width = if ribbonWidth == ribbonWidth then ribbonWidth else 0
	return math.max(0, width / 2 - GroomerRules.HalfWidth - 1)
end

-- ANCIENNE règle (gardée pour comparaison et tests) : stick -> décalage IMMÉDIAT. C'était la cause des « petites
-- téléportations à gauche et à droite » (2026-12-09) : le décalage sautait de toute la marge en une image.
function GroomerRules.LateralOffset(lateral: number, ribbonWidth: number): number
	return math.clamp(if lateral == lateral then lateral else 0, -1, 1) * GroomerRules.LateralRoom(ribbonWidth)
end

-- ===== Mouvement continu (2026-12-09, test du créateur : « petites téléportations à gauche et à droite » en
-- tournant, « pivote d'un seul coup » dans les virages) =====
-- Causes établies dans le code d'avant : (1) le regard était la direction du SEGMENT courant du tracé (PoseAt), qui
-- change d'un coup à chaque point de contrôle (virage de 30 à 90° en une image), posé tel quel par CFrame.lookAt ;
-- (2) le stick donnait directement le décalage (LateralOffset : stick plein = toute la marge en une image), appliqué
-- perpendiculairement à ce segment : saut de côté au moindre mouvement du stick, et à chaque angle du tracé dès que
-- le décalage n'était pas nul. La copie lissée du client (SmoothPose) ne faisait qu'étaler ces sauts sur ~0,3 s.
-- Désormais (serveur seul juge, aucune position venant du client) :
--   - direction de la piste = corde entre les points à ± TangentWindowMeters (continue le long du tracé) ;
--   - le stick est une VITESSE de décalage proportionnelle à l'avance (SteerRatio : comme un vrai véhicule, rien ne
--     bouge de côté à l'arrêt) ; relâcher garde la trajectoire ; décalage borné à la marge du ruban ;
--   - le regard rejoint la direction visée en douceur (YawResponse) sans jamais dépasser MaxYawRate ;
--   - diagnostics : images mesurées, « recalages » (sauts de plus de SnapLateral studs ou SnapYaw), sauts maximaux.
GroomerRules.TangentWindowMeters = 8
GroomerRules.SteerRatio = 0.45 -- studs de côté par stud parcouru, stick au maximum (≈ 24°)
GroomerRules.SteerDeadzone = 0.15
GroomerRules.RecenterSpeed = 6 -- studs/s : retour dans la marge si elle rétrécit (jamais un saut)
GroomerRules.MaxYawRate = math.rad(60) -- rad/s en conduite
GroomerRules.BoardYawRate = math.rad(90) -- rad/s pendant la sortie du garage et les transferts
GroomerRules.YawResponse = 6 -- 1/s : douceur du regard (retard ~0,17 s)
GroomerRules.SnapLateral = 1 -- studs en une image : compté comme recalage
GroomerRules.SnapYaw = math.rad(10) -- rad en une image : compté comme recalage

local function wrapAngle(angle: number): number
	return (angle + math.pi) % (2 * math.pi) - math.pi
end

local function angleOf(v: Vector2): number
	return math.atan2(v.Y, v.X)
end

-- Stick -> direction (-1..1) : zone morte puis remise à l'échelle ; NaN = 0.
function GroomerRules.SteerInput(lateral: number): number
	local value = math.clamp(if lateral == lateral then lateral else 0, -1, 1)
	local magnitude = math.abs(value)
	if magnitude <= GroomerRules.SteerDeadzone then
		return 0
	end
	return math.sign(value) * (magnitude - GroomerRules.SteerDeadzone) / (1 - GroomerRules.SteerDeadzone)
end

-- Point de l'axe, hauteur et direction CONTINUE de la piste à `meters` du bas.
function GroomerRules.PathFrame(path: Path, meters: number): (Vector2, number, Vector2)
	local s = math.clamp(if meters == meters then meters else 0, 0, path.total)
	local point, height, segment = GroomerRules.PoseAt(path, s)
	local window = GroomerRules.TangentWindowMeters
	local ahead = GroomerRules.PoseAt(path, math.min(path.total, s + window))
	local behind = GroomerRules.PoseAt(path, math.max(0, s - window))
	return point, height, unitOr(ahead - behind, segment)
end

-- Nouveau décalage (studs) après `dt` : vitesse de côté = direction × SteerRatio × avance (studs/s), bornée à la
-- marge `room` ; au-delà de la marge (ruban plus étroit), retour à RecenterSpeed au plus.
function GroomerRules.SteerOffset(offset: number, steer: number, forwardStuds: number, room: number, dt: number): number
	local current = if offset == offset then offset else 0
	if not (dt > 0) then
		return current
	end
	local limit = math.max(0, if room == room then room else 0)
	local forward = math.max(0, if forwardStuds == forwardStuds then forwardStuds else 0)
	local stick = math.clamp(if steer == steer then steer else 0, -1, 1)
	if math.abs(current) > limit then
		local back = GroomerRules.RecenterSpeed * dt
		return math.sign(current) * math.max(limit, math.abs(current) - back)
	end
	return math.clamp(current + stick * GroomerRules.SteerRatio * forward * dt, -limit, limit)
end

-- Pose visée en conduite : (position, hauteur de l'axe, regard visé, nouveau décalage). Le regard suit la piste,
-- incliné par la vitesse de côté (on voit la dameuse braquer quand on tourne).
function GroomerRules.DrivingTarget(
	path: Path,
	meters: number,
	offset: number,
	steer: number,
	forwardStuds: number,
	room: number,
	dt: number
): (Vector2, number, Vector2, number)
	local center, height, tangent = GroomerRules.PathFrame(path, meters)
	local nextOffset = GroomerRules.SteerOffset(offset, steer, forwardStuds, room, dt)
	local right = Vector2.new(-tangent.Y, tangent.X)
	local slip = 0
	if dt > 0 and forwardStuds > 0.5 then
		slip = math.clamp((nextOffset - offset) / dt / forwardStuds, -GroomerRules.SteerRatio, GroomerRules.SteerRatio)
	end
	return center + right * nextOffset, height, unitOr(tangent + right * slip, tangent), nextOffset
end

-- Regard suivant : rejoint `target` en douceur, jamais plus vite que `maxRate` (rad/s, MaxYawRate par défaut).
function GroomerRules.TurnToward(heading: Vector2, target: Vector2, dt: number, maxRate: number?): Vector2
	local from = unitOr(heading, unitOr(target, Vector2.new(0, 1)))
	local goal = unitOr(target, from)
	if not (dt > 0) then
		return from
	end
	local diff = wrapAngle(angleOf(goal) - angleOf(from))
	local step = diff * (1 - math.exp(-GroomerRules.YawResponse * math.min(dt, 1)))
	local limit = (maxRate or GroomerRules.MaxYawRate) * math.min(dt, GroomerRules.MaxStepSeconds)
	step = math.clamp(step, -limit, limit)
	local angle = angleOf(from) + step
	return Vector2.new(math.cos(angle), math.sin(angle))
end

function GroomerRules.NewMotion(): Motion
	return {
		ready = false,
		pos = Vector2.zero,
		heading = Vector2.new(0, 1),
		offset = 0,
		frames = 0,
		snaps = 0,
		lateralJumpMax = 0,
		yawRateMax = 0,
	}
end

-- Avance la pose réelle d'une image : position = `targetPos` (continue par construction), regard tourné vers
-- `targetHeading` à vitesse bornée. `measure` : compter les diagnostics (conduite). 1re image : pose prise telle quelle.
function GroomerRules.StepMotion(
	motion: Motion,
	targetPos: Vector2,
	targetHeading: Vector2,
	dt: number,
	maxRate: number?,
	measure: boolean?
)
	if not motion.ready then
		motion.ready = true
		motion.pos = targetPos
		motion.heading = unitOr(targetHeading, Vector2.new(0, 1))
		return
	end
	local previous = motion.heading
	local heading = GroomerRules.TurnToward(previous, targetHeading, dt, maxRate)
	if measure then
		local delta = targetPos - motion.pos
		local lateral = math.abs(delta:Dot(Vector2.new(-heading.Y, heading.X)))
		local yaw = math.abs(wrapAngle(angleOf(heading) - angleOf(previous)))
		motion.frames += 1
		motion.lateralJumpMax = math.max(motion.lateralJumpMax, lateral)
		if dt > 0 then
			motion.yawRateMax = math.max(motion.yawRateMax, math.deg(yaw) / dt)
		end
		if lateral > GroomerRules.SnapLateral or yaw > GroomerRules.SnapYaw then
			motion.snaps += 1
		end
	end
	motion.pos = targetPos
	motion.heading = heading
end

-- ===== Figurants qui s'écartent devant la dameuse (2026-12-09, « on traverse encore les PNJ ») =====
-- Cause établie : les figurants (VisitorController) sont des Parts LOCALES au client, ancrées et sans collision,
-- posées chaque image sur leur trajet ; la dameuse est un modèle serveur ancré sans collision, déplacé sur rails.
-- Aucune physique ne peut donc les séparer (ni CollisionGroup ni CanCollide n'y changent rien : rien ne simule de
-- contact entre deux objets ancrés). Le client écarte donc les figurants : un figurant dans le couloir de la
-- dameuse (devant elle sur YieldAheadStuds, sur son emprise, derrière sur YieldBehindStuds) est poussé de côté
-- jusqu'à demi-largeur + YieldMargin, progressivement à l'approche (YieldFullStuds avant l'avant : écart complet).
GroomerRules.YieldMargin = 3 -- studs au-delà du flanc
GroomerRules.YieldAheadStuds = 40 -- studs devant l'avant où l'écart commence
GroomerRules.YieldFullStuds = 8 -- studs devant l'avant où l'écart est complet
GroomerRules.YieldBehindStuds = 10 -- studs derrière l'arrière où le figurant reprend sa place

-- Déplacement (même plan que les arguments) à ajouter à `point` pour l'écarter de la dameuse, et côté utilisé (+1 à
-- droite, -1 à gauche, 0 : rien à faire). Côté : `side` s'il est donné (le figurant garde le côté choisi tant qu'il
-- s'écarte : jamais de passage d'un flanc à l'autre à travers la dameuse), sinon celui où se trouve déjà le point
-- (à droite si pile dans l'axe).
function GroomerRules.YieldOffset(point: Vector2, footprint: Footprint, side: number?): (Vector2, number)
	local forward = unitOr(footprint.forward, Vector2.new(0, 1))
	local right = Vector2.new(-forward.Y, forward.X)
	local d = point - footprint.center
	local x, z = d:Dot(right), d:Dot(forward)
	local need = footprint.halfWidth + GroomerRules.YieldMargin
	local chosen: number = if side == 1 then 1 elseif side == -1 then -1 elseif x >= 0 then 1 else -1
	-- Hors du couloir (assez loin d'un flanc ou de l'autre) : rien à faire.
	if x ~= x or z ~= z or math.abs(x) >= need then
		return Vector2.zero, 0
	end
	local front = footprint.halfLength
	local weight: number
	if z > front + GroomerRules.YieldFullStuds then
		weight = 1
			- (z - front - GroomerRules.YieldFullStuds)
				/ (GroomerRules.YieldAheadStuds - GroomerRules.YieldFullStuds)
	elseif z < -front then
		weight = 1 - (-front - z) / GroomerRules.YieldBehindStuds
	else
		weight = 1
	end
	if weight <= 0 then
		return Vector2.zero, 0
	end
	weight = math.clamp(weight, 0, 1)
	weight = weight * weight * (3 - 2 * weight)
	return right * ((chosen * need - x) * weight), chosen
end

-- Le point est-il DANS l'emprise de la dameuse (sans marge) ? Diagnostic « PNJ traversé ».
function GroomerRules.InFootprint(point: Vector2, footprint: Footprint): boolean
	local forward = unitOr(footprint.forward, Vector2.new(0, 1))
	local d = point - footprint.center
	local x = d:Dot(Vector2.new(-forward.Y, forward.X))
	local z = d:Dot(forward)
	return math.abs(x) < footprint.halfWidth and math.abs(z) < footprint.halfLength
end

return table.freeze(GroomerRules)
