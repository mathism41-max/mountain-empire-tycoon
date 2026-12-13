--!strict
-- SnowmobileRules : règles PURES de la motoneige du joueur (intention du client, bonus de glisse en mode libre et égalité en course, conduite pas à pas : vitesse, pente, Grimpe, virage, bords et obstacles ; déblocage ; zone de conduite). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance ; Vector2 seulement), testé par tests/unit/Snowmobile.spec.
-- Valeurs : Config/Snowmobile. Contrats : Types/Ride. Appliqué par Services/SnowmobileService (serveur, AUTORITÉ).
--
-- Comme la dameuse (GroomerRules) : le client n'envoie que des INTENTIONS (gâchette -1..1, direction -1..1). Une
-- intention ne tient que IntentHoldSeconds (un client muet s'arrête seul) ; un pas ne simule jamais plus de
-- MaxStepSeconds (une saccade du serveur ne fait pas « sauter » la motoneige) ; la vitesse ne dépasse jamais
-- HardMaxSpeed : un pas avance d'au plus HardMaxSpeed × MaxStepSeconds studs. Aucune position ni vitesse du client.
--
-- Repère : plan local de la vallée en studs, `heading` unitaire ; « à droite » de (x, z) = (-z, x) (même sens que la
-- caméra de Roblox : regard -Z, droite +X). Hauteurs : n'importe quel repère vertical, du moment qu'il est le même.

local CapabilityRules = require(script.Parent.CapabilityRules)
local Catalog = require(script.Parent.Parent.Config.Catalog)
local Ride = require(script.Parent.Parent.Types.Ride)
local Snowmobile = require(script.Parent.Parent.Config.Snowmobile)

type RideStats = Ride.RideStats
type RideEffect = Ride.RideEffect
type AbilitySpec = Ride.AbilitySpec
type AbilityState = Ride.AbilityState
type Config = Snowmobile.SnowmobileConfig

-- État de conduite tenu par le serveur seulement.
export type Drive = {
	pos: Vector2, -- studs, plan local
	heading: Vector2, -- unitaire
	speed: number, -- studs/s, négatif en marche arrière
	throttle: number, -- dernière intention (-1..1)
	steer: number,
	intentAt: number, -- horloge serveur de la dernière intention
	-- Diagnostics (MET_Debug)
	traveled: number, -- studs parcourus
	edgeStops: number, -- arrêts au bord de la zone de conduite ou du terrain
	obstacleStops: number, -- arrêts devant un obstacle
	climbStops: number, -- arrêts devant une pente trop raide
	maxStep: number, -- plus grand déplacement en un pas (studs)
	-- Élan (capacité "Dash", 2026-12-11) : vitesse max relevée de `boostPct` jusqu'à `boostUntil` (horloge serveur),
	-- et `kick` studs/s ajoutés au pas suivant (en avant seulement).
	boostUntil: number,
	boostPct: number,
	kick: number,
}

-- Monde vu par un pas, fourni par le service (rayons sur le terrain, obstacles, zone de conduite).
export type Env = {
	heightAt: (p: Vector2) -> number?, -- hauteur du sol, nil hors terrain
	inArea: (p: Vector2) -> boolean, -- zone de conduite
	isBlocked: ((from: Vector2, to: Vector2) -> boolean)?, -- obstacle entre deux positions
}

-- Résultat d'un pas : "Edge" (bord, terrain absent), "Obstacle", "Climb" (pente trop raide) ou nil.
export type StepStop = "Edge" | "Obstacle" | "Climb"

local SnowmobileRules = {}

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function unitOr(v: Vector2, fallback: Vector2): Vector2
	if v.X ~= v.X or v.Y ~= v.Y or v.Magnitude < 1e-6 then
		return fallback
	end
	return v.Unit
end

-- ===== Intention du client =====

-- Arguments de la Remote SnowmobileDrive : (throttle, steer), deux nombres finis dans -1..1. Rien d'autre.
function SnowmobileRules.IsValidDrive(throttle: unknown, steer: unknown, ...: unknown): boolean
	return select("#", ...) == 0
		and finite(throttle)
		and finite(steer)
		and (throttle :: number) >= -1
		and (throttle :: number) <= 1
		and (steer :: number) >= -1
		and (steer :: number) <= 1
end

-- Remote SnowmobileAbility : aucun argument (le serveur lit l'habillage de la balade).
function SnowmobileRules.IsValidAbility(...: unknown): boolean
	return select("#", ...) == 0
end

-- Argument de la Remote SnowmobileBoard : (driverUserId), entier positif (UserId du conducteur visé).
function SnowmobileRules.IsValidBoard(driverUserId: unknown, ...: unknown): boolean
	return select("#", ...) == 0
		and finite(driverUserId)
		and (driverUserId :: number) >= 1
		and (driverUserId :: number) < 2 ^ 53
		and math.floor(driverUserId :: number) == driverUserId
end

function SnowmobileRules.Intent(drive: Drive, now: number, throttle: number, steer: number)
	drive.throttle = math.clamp(throttle, -1, 1)
	drive.steer = math.clamp(steer, -1, 1)
	drive.intentAt = now
end

-- Intention en vigueur : (gâchette, direction), (0, 0) si la dernière a plus de IntentHoldSeconds.
function SnowmobileRules.ActiveInput(drive: Drive, now: number, config: Config?): (number, number)
	local c = config or Snowmobile
	if now - drive.intentAt > c.IntentHoldSeconds then
		return 0, 0
	end
	return drive.throttle, drive.steer
end

-- ===== Glisse : données d'un objet, voie B =====

-- Données de glisse d'un objet (forme de Types/Ride.RideStats) relues prudemment : bonus fini borné à
-- [0, MaxSpeedBonus], capacités connues seulement (les autres sont ignorées). nil si la forme est fausse.
function SnowmobileRules.SanitizeStats(value: unknown, config: Config?): RideStats?
	local c = config or Snowmobile
	if typeof(value) ~= "table" then
		return nil
	end
	local raw = value :: any
	if not finite(raw.speedBonus) or typeof(raw.abilities) ~= "table" then
		return nil
	end
	local abilities: { string } = {}
	local seen: { [string]: boolean } = {}
	for index, ability in raw.abilities do
		if typeof(index) ~= "number" or index > 16 then
			return nil
		end
		if typeof(ability) == "string" and Ride.Abilities[ability] and not seen[ability] then
			seen[ability] = true
			table.insert(abilities, ability)
		end
	end
	return { speedBonus = math.clamp(raw.speedBonus, 0, c.MaxSpeedBonus), abilities = abilities }
end

-- Effet réel (voie B, DEC-097 point 14) : en course, égalité (vitesse de base, aucune capacité) ; en mode libre, bonus
-- et capacités de l'objet équipé. Sans objet : vitesse de base, aucune capacité.
function SnowmobileRules.Effective(stats: RideStats?, racing: boolean, config: Config?): RideEffect
	local c = config or Snowmobile
	if racing or stats == nil then
		return { speedMultiplier = 1, passenger = false, climb = false }
	end
	local clean = SnowmobileRules.SanitizeStats(stats, c)
	if clean == nil then
		return { speedMultiplier = 1, passenger = false, climb = false }
	end
	local has: { [string]: boolean } = {}
	for _, ability in clean.abilities do
		has[ability] = true
	end
	return {
		speedMultiplier = 1 + clean.speedBonus,
		passenger = has.Passenger == true,
		climb = has.Climb == true,
	}
end

-- Vitesse maximale en avant (studs/s) pour cet effet, jamais au-delà de HardMaxSpeed.
function SnowmobileRules.MaxSpeed(effect: RideEffect, config: Config?): number
	local c = config or Snowmobile
	local multiplier = math.clamp(effect.speedMultiplier, 1, 1 + c.MaxSpeedBonus)
	return math.min(c.BaseSpeed * multiplier, c.HardMaxSpeed)
end

-- Pente montante maximale (dénivelé / distance). DEC-174 : ClimbGrade pour TOUTES les motoneiges ; la capacité
-- « Climb » (effect.climb) reste lue dans les données, sans effet.
function SnowmobileRules.ClimbLimit(_effect: RideEffect, config: Config?): number
	local c = config or Snowmobile
	return c.ClimbGrade
end

-- ===== Déblocage =====

-- Le joueur POSSÈDE-t-il un objet de motoneige (Unlock.ItemIds, ou objet du catalogue équipé à un emplacement de
-- Unlock.ItemEquips) ? `collection` : profil.collection (owned = { [id] = true }) ; toute autre forme : non.
function SnowmobileRules.OwnsSnowmobileItem(collection: unknown, config: Config?): boolean
	local c = config or Snowmobile
	if typeof(collection) ~= "table" then
		return false
	end
	local owned = (collection :: any).owned
	if typeof(owned) ~= "table" then
		return false
	end
	for _, id in c.Unlock.ItemIds do
		if owned[id] == true then
			return true
		end
	end
	for id, value in owned do
		if value == true and typeof(id) == "string" then
			local entry = Catalog.ById[id]
			local equip = if entry then entry.equip else nil
			if equip ~= nil and table.find(c.Unlock.ItemEquips, equip) ~= nil then
				return true
			end
		end
	end
	return false
end

-- ===== Habillage (relecture QA B-2) =====

SnowmobileRules.SkinSlot = "SkinSnowmob"
SnowmobileRules.SkinRide = "SnowmobileAurora" -- objet de glisse qui a aussi son apparence de motoneige
SnowmobileRules.PioneerItem = "SnowmobPioneer" -- motoneige du pack (Config/Monetization.Pack.SledItemId)

local function ownedEquip(collection: unknown, slot: string): string?
	if typeof(collection) ~= "table" then
		return nil
	end
	local equip, owned = (collection :: any).equip, (collection :: any).owned
	if typeof(equip) ~= "table" or typeof(owned) ~= "table" then
		return nil
	end
	local id = equip[slot]
	if typeof(id) ~= "string" or owned[id] ~= true then
		return nil
	end
	return id
end

-- Choix de l'écran des habillages (collection.snowSkin, Utilities/SnowmobileSkinRules) : "Origin" (modèle d'origine),
-- identifiant peint POSSÉDÉ (gardé), ou "" / absent / non possédé (nil : choix automatique ci-dessous).
local function chosenSkin(collection: unknown, c: Config): (boolean, string?)
	if typeof(collection) ~= "table" then
		return false, nil
	end
	local choice, owned = (collection :: any).snowSkin, (collection :: any).owned
	if choice == c.OriginSkin then
		return true, nil
	end
	if
		typeof(choice) == "string"
		and c.Skins[choice] ~= nil
		and Catalog.ById[choice] ~= nil
		and typeof(owned) == "table"
		and owned[choice] == true
	then
		return true, choice
	end
	return false, nil
end

-- Apparence de la motoneige du joueur (identifiant de Config/Snowmobile.Skins, nil = modèle d'origine), lue dans le
-- profil par le SERVEUR au départ de la balade. Ordre :
--   0. (2026-12-11) choix de l'écran des habillages (collection.snowSkin) : "Origin" = modèle d'origine, ou un
--      habillage peint POSSÉDÉ ; "" (le plus rare, automatique) ou choix plus possédé : règles 1 à 4 ;
--   1. habillage ÉQUIPÉ et possédé à l'emplacement "SkinSnowmob" (choix explicite du joueur) ;
--   2. motoneige de l'aurore ÉQUIPÉE et possédée comme objet de glisse ("Ride") ;
--   3. motoneige « Pionnier » POSSÉDÉE (pack, DEC-120 : l'acheteur la voit tout de suite, sans rien équiper).
-- Un identifiant sans peinture dans la Config, non possédé ou d'un autre emplacement est ignoré.
function SnowmobileRules.SkinOf(collection: unknown, config: Config?): string?
	local c = config or Snowmobile
	local decided, chosen = chosenSkin(collection, c)
	if decided then
		return chosen
	end
	local equipped = ownedEquip(collection, SnowmobileRules.SkinSlot)
	if equipped ~= nil and c.Skins[equipped] ~= nil then
		local entry = Catalog.ById[equipped]
		if entry ~= nil and entry.equip == SnowmobileRules.SkinSlot then
			return equipped
		end
	end
	local ride = ownedEquip(collection, "Ride")
	if ride == SnowmobileRules.SkinRide and c.Skins[ride] ~= nil then
		return ride
	end
	local owned = if typeof(collection) == "table" then (collection :: any).owned else nil
	local pioneer = SnowmobileRules.PioneerItem
	if typeof(owned) == "table" and owned[pioneer] == true and c.Skins[pioneer] ~= nil then
		return pioneer
	end
	-- 4. (2026-12-11) choix automatique (rien de choisi à l'écran des habillages) : habillage POSSÉDÉ le plus rare
	--    (OwnedSkinOrder), pour que l'objet gagné au coffre se voie tout de suite. Toujours relu dans le profil, jamais fourni par le client.
	if typeof(owned) == "table" then
		for _, id in c.OwnedSkinOrder do
			if owned[id] == true and c.Skins[id] ~= nil and Catalog.ById[id] ~= nil then
				return id
			end
		end
	end
	return nil
end

-- Données de glisse de la motoneige (QA M3) : objet ÉQUIPÉ à la place "Ride" (CapabilityRules.RideStatsOf) ; sinon,
-- place "Ride" vide et motoneige de l'aurore POSSÉDÉE (2026-12-11, aucun écran d'équipement) : ses données (+25 %,
-- Passager, Grimpe). Toujours bornées par SanitizeStats ; nil = vitesse de base, aucune capacité.
function SnowmobileRules.RideStatsFor(collection: unknown, config: Config?): RideStats?
	if typeof(collection) ~= "table" then
		return nil
	end
	local raw = collection :: any
	local equipped = CapabilityRules.RideStatsOf(raw)
	if equipped ~= nil then
		return SnowmobileRules.SanitizeStats(equipped, config)
	end
	local owned, equip = raw.owned, raw.equip
	local rideSlot = if typeof(equip) == "table" then equip.Ride else nil
	if typeof(owned) == "table" and owned[SnowmobileRules.SkinRide] == true and (rideSlot == nil or rideSlot == "") then
		local id = SnowmobileRules.SkinRide
		return SnowmobileRules.SanitizeStats(
			CapabilityRules.RideStatsOf({ owned = { [id] = true }, equip = { Ride = id } }),
			config
		)
	end
	return nil
end

-- ===== Capacités actives des habillages (2026-12-11) =====

local function finiteOr(value: unknown, fallback: number): number
	return if finite(value) then value :: number else fallback
end

-- Capacité active de l'habillage `skinId` (Config/Catalog : objet de l'emplacement "SkinSnowmob" dont la capacité est
-- dans Types/Ride.ActiveAbilities), valeurs du catalogue bornées par Config/Snowmobile.Ability ; nil sinon (aurore,
-- « Pionnier », habillage inconnu : aucune capacité à déclencher).
function SnowmobileRules.AbilityOf(skinId: string?, config: Config?): AbilitySpec?
	local c = config or Snowmobile
	local entry = if skinId ~= nil then Catalog.ById[skinId] else nil
	local capability = if entry ~= nil then entry.capability else nil
	if entry == nil or capability == nil or entry.equip ~= SnowmobileRules.SkinSlot then
		return nil
	end
	local kind = capability.kind
	if not Ride.ActiveAbilities[kind] then
		return nil
	end
	local a = c.Ability
	local duration = math.clamp(finiteOr(capability.duration, 1), 0.5, a.MaxSeconds)
	local boost = if kind == "Dash" then math.clamp(finiteOr(capability.speedPct, 0), 0, a.DashMaxPct) / 100 else 0
	local fallback = if kind == "MountainCall" then a.CallCooldownSeconds else a.MinCooldownSeconds
	local cooldown = math.max(finiteOr(capability.cooldown, fallback), a.MinCooldownSeconds, duration)
	return {
		kind = kind :: Ride.ActiveAbility,
		itemId = skinId :: string,
		boost = boost,
		duration = duration,
		cooldown = cooldown,
	}
end

function SnowmobileRules.NewAbilityState(): AbilityState
	return { readyAt = -math.huge, activeUntil = -math.huge, uses = 0 }
end

-- Déclenche la capacité (horloge du SERVEUR) : (true) ou (false, refus, secondes à attendre si "Cooldown").
-- Refus : "Locked" (aucune capacité), "Race" (course : égalité, voie B), "Cooldown".
function SnowmobileRules.UseAbility(
	state: AbilityState,
	spec: AbilitySpec?,
	now: number,
	racing: boolean
): (boolean, string?, number?)
	if spec == nil then
		return false, "Locked", nil
	end
	if racing then
		return false, "Race", nil
	end
	if now ~= now then
		return false, "Locked", nil
	end
	if now < state.readyAt then
		return false, "Cooldown", math.max(1, math.ceil(state.readyAt - now))
	end
	state.activeUntil = now + spec.duration
	state.readyAt = now + spec.cooldown
	state.uses += 1
	return true, nil, nil
end

-- Élan (Dash) : relève la vitesse max de `spec.boost` jusqu'à now + duration et pousse vers l'avant au pas suivant.
function SnowmobileRules.StartBoost(drive: Drive, spec: AbilitySpec, now: number, config: Config?)
	local c = config or Snowmobile
	drive.boostPct = math.clamp(spec.boost, 0, c.Ability.DashMaxPct / 100)
	drive.boostUntil = now + spec.duration
	drive.kick = c.Ability.DashKick
end

-- Facteur de vitesse max de l'élan à `now` : 1 + boostPct, qui retombe à 1 sur les DashFadeSeconds de la fin.
function SnowmobileRules.BoostFactor(drive: Drive, now: number, config: Config?): number
	local c = config or Snowmobile
	if now ~= now or now >= drive.boostUntil or drive.boostPct <= 0 then
		return 1
	end
	local fade = c.Ability.DashFadeSeconds
	local remaining = drive.boostUntil - now
	local k = if fade <= 0 or remaining >= fade then 1 else remaining / fade
	return 1 + drive.boostPct * k
end

-- Peinture d'une pièce du modèle pour cet habillage : nom de la MeshPart `<Modèle>_<Suffixe>` -> PartPaint, ou nil
-- (pièce gardée telle quelle). `modelName` : Config/Snowmobile.ModelName.
function SnowmobileRules.PaintFor(skinId: string?, partName: string, config: Config?): Snowmobile.PartPaint?
	local c = config or Snowmobile
	if skinId == nil then
		return nil
	end
	local skin = c.Skins[skinId]
	if skin == nil then
		return nil
	end
	local prefix = c.ModelName .. "_"
	if string.sub(partName, 1, #prefix) ~= prefix then
		return nil
	end
	return skin[string.sub(partName, #prefix + 1)]
end

-- Motoneige disponible (règle du 2026-12-10, Config/Snowmobile.Unlock) : palier de renommée >= Unlock.Tier (palier
-- déduit des ouvreurs par le serveur, RenownTier.TierOf), OU objet de motoneige possédé (pack « Pionnier »,
-- habillages, motoneige de l'aurore). Palier invalide (nil, NaN, infini) : seule la possession compte.
function SnowmobileRules.IsUnlockedFor(tier: unknown, collection: unknown, config: Config?): boolean
	local c = config or Snowmobile
	if finite(tier) and (tier :: number) >= c.Unlock.Tier then
		return true
	end
	return SnowmobileRules.OwnsSnowmobileItem(collection, c)
end

-- ===== Zone de conduite =====

-- Point local (studs) dans la zone de conduite (union de rectangles en mètres) ?
function SnowmobileRules.InArea(p: Vector2, studsPerMeter: number, config: Config?): boolean
	local c = config or Snowmobile
	if p.X ~= p.X or p.Y ~= p.Y or studsPerMeter <= 0 then
		return false
	end
	local m = p / studsPerMeter
	for _, rect in c.Areas do
		if m.X >= rect.min.X and m.X <= rect.max.X and m.Y >= rect.min.Y and m.Y <= rect.max.Y then
			return true
		end
	end
	return false
end

-- Point d'apparition : SummonAhead studs devant le joueur (regard à plat, local), jamais ailleurs.
function SnowmobileRules.SummonPoint(rootLocal: Vector2, lookLocal: Vector2, config: Config?): (Vector2, Vector2)
	local c = config or Snowmobile
	local heading = unitOr(lookLocal, Vector2.new(0, -1))
	return rootLocal + heading * c.SummonAhead, heading
end

-- ===== Conduite =====

function SnowmobileRules.NewDrive(pos: Vector2, heading: Vector2, now: number): Drive
	return {
		pos = pos,
		heading = unitOr(heading, Vector2.new(0, -1)),
		speed = 0,
		throttle = 0,
		steer = 0,
		intentAt = now - math.huge,
		traveled = 0,
		edgeStops = 0,
		obstacleStops = 0,
		climbStops = 0,
		maxStep = 0,
		boostUntil = -math.huge,
		boostPct = 0,
		kick = 0,
	}
end

-- Tourne `heading` de `angle` radians vers la droite (angle négatif : vers la gauche).
function SnowmobileRules.TurnRight(heading: Vector2, angle: number): Vector2
	local c, s = math.cos(angle), math.sin(angle)
	return unitOr(Vector2.new(heading.X * c - heading.Y * s, heading.Y * c + heading.X * s), heading)
end

-- Pente (dénivelé / distance à plat) dans la direction `dir` depuis `pos`, mesurée sur ProbeStuds ; 0 si le terrain
-- manque d'un côté.
function SnowmobileRules.Grade(heightAt: (Vector2) -> number?, pos: Vector2, dir: Vector2, config: Config?): number
	local c = config or Snowmobile
	local here = heightAt(pos)
	local ahead = heightAt(pos + dir * c.ProbeStuds)
	if here == nil or ahead == nil or here ~= here or ahead ~= ahead then
		return 0
	end
	return (ahead - here) / c.ProbeStuds
end

-- Avance la conduite de `dt` secondes (borné à MaxStepSeconds) sur l'horloge SERVEUR. Renvoie le motif d'arrêt de ce
-- pas, nil s'il a roulé librement (ou s'il était à l'arrêt).
function SnowmobileRules.Step(
	drive: Drive,
	now: number,
	dt: number,
	effect: RideEffect,
	env: Env,
	config: Config?
): StepStop?
	local c = config or Snowmobile
	if dt ~= dt or dt <= 0 then
		return nil
	end
	dt = math.min(dt, c.MaxStepSeconds)
	local throttle, steer = SnowmobileRules.ActiveInput(drive, now, c)
	-- Élan : vitesse max relevée (jamais au-delà de HardMaxSpeed : le pas reste borné, aucune téléportation).
	local maxForward =
		math.min(SnowmobileRules.MaxSpeed(effect, c) * SnowmobileRules.BoostFactor(drive, now, c), c.HardMaxSpeed)
	local v = drive.speed
	if v ~= v then
		v = 0
	end
	local kick = drive.kick
	drive.kick = 0
	if kick > 0 and v >= 0 then
		v += kick -- poussée vers l'avant (bornée ci-dessous à maxForward)
	end
	local before = v
	-- Gâchettes : avant (accélère, ou freine en marche arrière), arrière (freine, puis recule), aucune (ralentit).
	if throttle > 0 then
		v = if v < 0 then math.min(0, v + c.Brake * dt) else v + c.Accel * throttle * dt
	elseif throttle < 0 then
		v = if v > 0 then math.max(0, v + c.Brake * throttle * dt) else v + c.Accel * 0.5 * throttle * dt
	elseif v > 0 then
		v = math.max(0, v - c.Coast * dt)
	elseif v < 0 then
		v = math.min(0, v + c.Coast * dt)
	end
	-- Pente : seulement en roulant ou gâchette tenue (à l'arrêt sans gâchette, la motoneige reste garée).
	local grade = SnowmobileRules.Grade(env.heightAt, drive.pos, drive.heading, c)
	if throttle ~= 0 or math.abs(v) > 0.5 then
		local sine = grade / math.sqrt(1 + grade * grade)
		v -= c.Gravity * sine * dt
	end
	-- DEC-174 (arcade) : en montée, la vitesse de pointe baisse avec la pente. Au-dessus de cette pointe, la vitesse ne
	-- fait que baisser (pente, plus le ralentissement sans gâchette) jusqu'à elle : en douceur, jamais d'un coup.
	if grade > 0 and v > 0 then
		local uphillMax = maxForward * (1 - c.UphillSpeedLoss * grade / math.sqrt(1 + grade * grade))
		if v > uphillMax then
			v = math.max(uphillMax, math.min(v, before) - c.Coast * dt)
		end
	end
	v = math.clamp(v, -c.ReverseSpeed, maxForward)
	-- Grimpe : en avant dans une montée plus raide que la limite, ou en arrière dans une descente aussi raide : arrêt.
	local limit = SnowmobileRules.ClimbLimit(effect, c)
	if (v > 0 and grade > limit) or (v < 0 and -grade > limit) then
		drive.climbStops += 1
		drive.speed = 0
		return "Climb"
	end
	-- Virage : proportionnel à la vitesse jusqu'à TurnFullSpeed (inversé en marche arrière, comme un vrai véhicule).
	local turn = math.clamp(math.abs(v) / c.TurnFullSpeed, 0, 1) * (if v < 0 then -1 else 1)
	if steer ~= 0 and turn ~= 0 then
		drive.heading = SnowmobileRules.TurnRight(drive.heading, math.rad(c.TurnRateDegrees) * steer * turn * dt)
	end
	local delta = drive.heading * v * dt
	local distance = delta.Magnitude
	if distance < 1e-6 then
		drive.speed = v
		return nil
	end
	local nextPos = drive.pos + delta
	if not env.inArea(nextPos) or env.heightAt(nextPos) == nil then
		drive.speed = 0
		drive.edgeStops += 1
		return "Edge"
	end
	-- QA m5 : un long pas (serveur ralenti) dépasse la mesure de pente (ProbeStuds) : on compare aussi le départ et
	-- l'arrivée, et une marche trop raide au-delà de la mesure arrête la motoneige ("Climb").
	if distance > c.ProbeStuds then
		local here, there = env.heightAt(drive.pos), env.heightAt(nextPos)
		if here ~= nil and there ~= nil and (there - here) / distance > limit then
			drive.speed = 0
			drive.climbStops += 1
			return "Climb"
		end
	end
	local blocked = env.isBlocked
	if blocked and blocked(drive.pos, nextPos) then
		drive.speed = 0
		drive.obstacleStops += 1
		return "Obstacle"
	end
	drive.pos = nextPos
	drive.speed = v
	drive.traveled += distance
	drive.maxStep = math.max(drive.maxStep, distance)
	return nil
end

-- QA M5 : les pieds du personnage (`rootY` - `hipOffset`) sont-ils assez près du sol `groundY` (au plus SummonMaxDrop
-- studs au-dessus ou au-dessous) pour prendre la motoneige ou monter derrière, sans téléportation verticale ?
function SnowmobileRules.DropOk(rootY: number, hipOffset: number, groundY: number, config: Config?): boolean
	local c = config or Snowmobile
	local gap = rootY - hipOffset - groundY
	return gap == gap and math.abs(gap) <= c.SummonMaxDrop
end

-- Plus grand déplacement possible en un pas (studs) : garde-fou « aucune téléportation » (tests, diagnostics).
function SnowmobileRules.MaxStepStuds(config: Config?): number
	local c = config or Snowmobile
	return c.HardMaxSpeed * c.MaxStepSeconds
end

-- ===== Guidage (tests du 12/12 : motoneige gagnée au coffre « jamais reçue », « on ne sait pas la sortir ») =====

-- Réplique de Marcel « ta motoneige t'attend, Rond pour la sortir » (Controllers/SnowmobileController) : à dire
-- maintenant ? `before` : SnowmobileReady relevé une fois la session posée (nil : 1er relevé) ; `now` : valeur
-- actuelle ; `seen` : guide « GuideSnowmobile » déjà vu (Utilities/GuideSeenRules) ; `ridden` : balade déjà faite.
-- Débloquée PENDANT la session (coffre, palier 3) : toujours dite. Déjà prête au 1er relevé : dite si jamais vue.
function SnowmobileRules.ReadyLineDue(before: boolean?, now: boolean, seen: boolean, ridden: boolean): boolean
	if not now or ridden then
		return false
	end
	if before == false then
		return true
	end
	return before == nil and not seen
end

-- Arrêt forcé publié au conducteur (attribut Player SnowmobileBlocked) : valeur après un pas de conduite.
-- `stop` : résultat de Step ; `speed` : vitesse après le pas ; `current` : valeur publiée. Un arrêt la pose ; elle
-- n'est effacée ("") que quand la motoneige roule de nouveau (plus de ReleaseSpeed studs/s), pour ne pas clignoter.
SnowmobileRules.BlockedReleaseSpeed = 1
function SnowmobileRules.BlockedAfterStep(stop: StepStop?, speed: number, current: string): string
	if stop ~= nil then
		return stop
	end
	if speed == speed and math.abs(speed) > SnowmobileRules.BlockedReleaseSpeed then
		return ""
	end
	return current
end

return table.freeze(SnowmobileRules)
