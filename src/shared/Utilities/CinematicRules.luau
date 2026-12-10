--!strict
-- CinematicRules : outil de caméra PUR des cinématiques (choix du plan selon le réglage, version courte, résolution des points, courbe, adoucissement, mouvements réduits, indicateur « déjà vu »). Propriétaire : lead-luau-developer.
--
-- Module PUR (aucun service, aucune Instance) : le contrôleur client (CinematicController) lui donne un Context (repère de
-- la vallée, personnage, centre de la station, sommet, fonction de hauteur du sol) et lit des images (Frame) dans le temps.
-- Testé par tests/unit/Cinematic.spec. Plans et constantes : Config/Cinematics. docs/TechnicalArchitecture.md §8 decies.
--
-- Courbe (mouvements normaux) : Hermite cubique à tangentes « Catmull-Rom en temps » : la vitesse est continue d'une clé
-- à l'autre même si les durées diffèrent ; tangente nulle à la première et à la dernière clé (départ et arrivée en
-- douceur) et sur une clé `stop`. Le champ de vision suit une courbe adoucie (smoothstep) entre deux clés.
-- Mouvements réduits (Roblox « réduire les mouvements » ou confort « réduire les secousses » du joueur) : chaque tronçon
-- est une ligne droite adoucie (sinus entrée-sortie, arrêt sur chaque clé), champ de vision fixe ; un tronçon dont la
-- vitesse ou la rotation de POINTE dépasserait ReducedMaxSpeed / ReducedMaxTurn devient un « cut » : fondu au noir sur
-- place, saut à la clé suivante pendant le noir, fondu retour, puis plan fixe.
-- Hauteur : chaque clé est ramenée entre MinClearance et MaxAboveGround au-dessus du sol (contrainte de rendu, Config) ;
-- entre les clés, le contrôleur applique ClampHeight à chaque image avec le sol réel.
--
-- API :
--   CinematicRules.Choose(kind, firstTime, setting): (planId?, short)   -- setting = Settings.Enums.Cinematics ;
--     planId peut désigner une séquence v2 de Config/CinematicShots (« Opening », « OpeningShort », « Notebook »,
--     « NotebookShort »)
--   CinematicRules.ChooseArrival(firstTime, setting, openingEnabled): (planId?, short)  -- arrivée au chargement :
--     nil au premier lancement si l'ouverture est retirée (Config/Cinematics.OpeningEnabled, 2026-12-10)
--   CinematicRules.IsReduced(robloxReducedMotion, settings?): boolean
--   CinematicRules.Variant(plan, short): { VariantKey }                 -- clés gardées et leur durée effective
--   CinematicRules.Duration(plan, short): number
--   CinematicRules.Resolve(point, ctx): Vector3                         -- point monde
--   CinematicRules.Build(plan, short, ctx, reduced): Timeline
--   CinematicRules.Sample(timeline, t): Frame                           -- t en secondes, borné à [0, duration]
--   CinematicRules.ClampHeight(position, groundY?): Vector3
--   CinematicRules.Ease(u) / CinematicRules.Smooth(u)                   -- sinus entrée-sortie / smoothstep, [0,1]
--   CinematicRules.StationCenter(points): Vector2?                      -- moyenne des positions locales (studs)
--   CinematicRules.IsSeenId(id): boolean ; EncodeSeen(set): string ; DecodeSeen(text): { [string]: true }
--   CinematicRules.ValidSeenArgs(id, ending?): boolean                 -- Remote CinematicSeen (nombre exact)
--   CinematicRules.ValidReplayArgs(...): boolean                        -- Remote HintsReplay (aucun argument)
--   CinematicRules.IsServerSeenId(id): boolean                          -- écrit par le serveur seulement (QA M2)
--   CinematicRules.RoomFor(set, id, max): string?                       -- entrée à libérer pour un id serveur (QA m4)
--   CinematicRules.Forget(set, ids): number                             -- oublie `ids` (valeur Forgotten = -1, QA m8)
--   CinematicRules.IsSeenValue(value): boolean                          -- SEULE lecture de « vu » : horodatage >= 0

local Cinematics = require(script.Parent.Parent.Config.Cinematics)
local FunnelRules = require(script.Parent.FunnelRules)
local Heritage = require(script.Parent.Parent.Config.Heritage)
local Settings = require(script.Parent.Parent.Types.Settings)

type Plan = Cinematics.Plan
type Point = Cinematics.Point
type Key = Cinematics.Key

-- Données du monde fournies par le contrôleur (ou par un test).
export type Context = {
	studsPerMeter: number,
	origin: CFrame, -- repère local de la vallée du joueur (Origin)
	character: CFrame?, -- HumanoidRootPart ; nil = characterFallback
	characterFallback: CFrame, -- Spawn de la vallée (regard vers le haut du versant)
	stationCenter: Vector2?, -- centre de la station, repère local en STUDS ; nil = stationFallback
	stationFallback: Vector2, -- centre de la zone Building, repère local en studs
	massif: Vector3?, -- sommet du massif (monde) ; nil = Cinematics.MassifFallbackLocal
	groundAt: (x: number, z: number) -> number?, -- Y monde du sol sous (x, z) monde ; nil = inconnu
}

export type VariantKey = { key: Key, duration: number }

export type TimelineKey = {
	time: number, -- secondes depuis le début
	position: Vector3,
	look: Vector3,
	fov: number,
	velocity: Vector3, -- tangente de la caméra (studs/s), mouvements normaux
	lookVelocity: Vector3,
	cut: boolean, -- mouvements réduits : le tronçon qui MÈNE à cette clé est un fondu au noir
}

export type Timeline = {
	id: string,
	seenId: string?,
	short: boolean,
	reduced: boolean,
	duration: number,
	keys: { TimelineKey },
}

export type Frame = {
	position: Vector3,
	look: Vector3,
	fov: number,
	fade: number, -- 0 = image visible, 1 = noir complet
}

local ENUM = Settings.Enums.Cinematics
-- Pointe de vitesse d'une interpolation sinus entrée-sortie = moyenne x pi / 2.
local PEAK_FACTOR = math.pi / 2
local SEEN_ID_MAX_LENGTH = 32

local CinematicRules = {}

function CinematicRules.Ease(u: number): number
	u = math.clamp(u, 0, 1)
	return (1 - math.cos(math.pi * u)) / 2
end

function CinematicRules.Smooth(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Plan à jouer pour un genre de cinématique. Réglage inconnu = « complètes » (le réglage est validé par SettingsRules).
function CinematicRules.Choose(kind: Cinematics.Kind, firstTime: boolean, setting: number): (string?, boolean)
	if setting == ENUM.Off then
		return nil, false
	end
	local short = setting == ENUM.Short
	if kind == "Arrival" then
		-- Premier lancement : ouverture v2 de 21 s ; réglage « courtes » : sa version de 10 s (2026-12-07). Retours :
		-- ArrivalReturn (ArrivalFirst reste en Config).
		if not firstTime then
			return "ArrivalReturn", short
		end
		return if short then "OpeningShort" else "Opening", short
	end
	if kind == "Notebook" then
		return if short then "NotebookShort" else "Notebook", short
	end
	-- Paliers du grand chalet et du village (8 s ; « courtes » : 4 s).
	if kind == "SummitDiscovery" or kind == "SummitComplete" or kind == "VillageOpen" or kind == "VillageComplete" then
		return if short then `{kind}Short` else kind, short
	end
	return nil, false
end

-- Arrivée au chargement (CinematicController.playArrival). Comme Choose("Arrival", …), mais l'ouverture du premier
-- lancement n'est jouée que si `openingEnabled` (Config/Cinematics.OpeningEnabled ; décision du créateur du
-- 2026-12-10 : retirée, false). Sinon (nil, short) : même chemin que le réglage « désactivées » (fondu depuis le noir sur
-- l'avatar, accusé « déjà vu » Arrival avec la fin "Off"). Retours : inchangés (ArrivalReturn ou nil si désactivées).
function CinematicRules.ChooseArrival(firstTime: boolean, setting: number, openingEnabled: boolean): (string?, boolean)
	local planId, short = CinematicRules.Choose("Arrival", firstTime, setting)
	if firstTime and openingEnabled ~= true then
		return nil, short
	end
	return planId, short
end

-- Mouvements réduits : réglage d'accessibilité de Roblox, ou « réduire les secousses » du joueur (écran Paramètres).
function CinematicRules.IsReduced(robloxReducedMotion: boolean, settings: Settings.Settings?): boolean
	if robloxReducedMotion then
		return true
	end
	return settings ~= nil and settings.comfort.reduceShake == true
end

-- Clés de la version demandée et leur durée effective (la première clé gardée commence à 0).
function CinematicRules.Variant(plan: Plan, short: boolean): { VariantKey }
	local out: { VariantKey } = {}
	for _, key in plan.keys do
		local duration: number? = if short then key.shortDuration else key.duration
		if duration ~= nil then
			table.insert(out, { key = key, duration = if #out == 0 then 0 else math.max(duration, 0) })
		end
	end
	return out
end

function CinematicRules.Duration(plan: Plan, short: boolean): number
	local total = 0
	for _, entry in CinematicRules.Variant(plan, short) do
		total += entry.duration
	end
	return total
end

local function groundY(ctx: Context, position: Vector3): number
	local y = ctx.groundAt(position.X, position.Z)
	return if typeof(y) == "number" and y == y then y else ctx.origin.Y
end

local function localFlat(ctx: Context, lx: number, lz: number): Vector3
	return (ctx.origin * CFrame.new(lx, 0, lz)).Position
end

local function onGround(ctx: Context, flat: Vector3, above: number): Vector3
	return Vector3.new(flat.X, groundY(ctx, flat) + above, flat.Z)
end

-- Direction à plat d'un repère (repli : regard vers +Z local de la vallée).
local function flatForward(ctx: Context, cframe: CFrame): Vector3
	local look = cframe.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 then
		local up = ctx.origin:VectorToWorldSpace(Vector3.zAxis)
		flat = Vector3.new(up.X, 0, up.Z)
	end
	return if flat.Magnitude < 1e-3 then -Vector3.zAxis else flat.Unit
end

function CinematicRules.Resolve(point: Point, ctx: Context): Vector3
	local s = ctx.studsPerMeter
	if point.anchor == "Valley" then
		return onGround(ctx, localFlat(ctx, point.x * s, point.z * s), point.above)
	elseif point.anchor == "Vestiges" then
		local center = Heritage.ViewCenter
		return onGround(ctx, localFlat(ctx, (center.X + point.x) * s, (center.Y + point.z) * s), point.above)
	elseif point.anchor == "Station" then
		local center = ctx.stationCenter or ctx.stationFallback
		return onGround(ctx, localFlat(ctx, center.X + point.x * s, center.Y + point.z * s), point.above)
	elseif point.anchor == "Character" then
		local cframe = ctx.character or ctx.characterFallback
		local forward = flatForward(ctx, cframe)
		local right = forward:Cross(Vector3.yAxis)
		return cframe.Position + right * point.x - forward * point.z + Vector3.yAxis * point.above
	end
	local base = ctx.massif or (ctx.origin * CFrame.new(Cinematics.MassifFallbackLocal)).Position
	return base + Vector3.new(point.x, point.above, point.z)
end

-- Garde la caméra entre MinClearance et MaxAboveGround au-dessus du sol (sol inconnu : inchangée).
function CinematicRules.ClampHeight(position: Vector3, ground: number?): Vector3
	if ground == nil or ground ~= ground then
		return position
	end
	local y = math.clamp(position.Y, ground + Cinematics.MinClearance, ground + Cinematics.MaxAboveGround)
	return Vector3.new(position.X, y, position.Z)
end

local function direction(from: Vector3, to: Vector3): Vector3?
	local delta = to - from
	return if delta.Magnitude > 1e-6 then delta.Unit else nil
end

-- Angle (degrés) entre les regards de deux clés.
local function turnDegrees(a: TimelineKey, b: TimelineKey): number
	local da, db = direction(a.position, a.look), direction(b.position, b.look)
	if da == nil or db == nil then
		return 0
	end
	return math.deg(math.acos(math.clamp(da:Dot(db), -1, 1)))
end

function CinematicRules.Build(plan: Plan, short: boolean, ctx: Context, reduced: boolean): Timeline
	local keys: { TimelineKey } = {}
	local stops: { boolean } = {}
	local time = 0
	for _, entry in CinematicRules.Variant(plan, short) do
		time += entry.duration
		local position = CinematicRules.Resolve(entry.key.camera, ctx)
		position = CinematicRules.ClampHeight(position, groundY(ctx, position))
		table.insert(keys, {
			time = time,
			position = position,
			look = CinematicRules.Resolve(entry.key.look, ctx),
			fov = entry.key.fov or Cinematics.DefaultFov,
			velocity = Vector3.zero,
			lookVelocity = Vector3.zero,
			cut = false,
		})
		table.insert(stops, entry.key.stop == true)
	end
	local count = #keys
	if reduced then
		local fov = if count > 0 then keys[1].fov else Cinematics.DefaultFov
		for index, key in keys do
			key.fov = fov
			if index > 1 then
				local previous = keys[index - 1]
				local dt = math.max(key.time - previous.time, 1e-3)
				local peakSpeed = (key.position - previous.position).Magnitude / dt * PEAK_FACTOR
				local peakTurn = turnDegrees(previous, key) / dt * PEAK_FACTOR
				key.cut = peakSpeed > Cinematics.ReducedMaxSpeed or peakTurn > Cinematics.ReducedMaxTurn
			end
		end
	else
		for index = 2, count - 1 do
			if not stops[index] then
				local before, after = keys[index - 1], keys[index + 1]
				local span = math.max(after.time - before.time, 1e-3)
				keys[index].velocity = (after.position - before.position) / span
				keys[index].lookVelocity = (after.look - before.look) / span
			end
		end
	end
	return {
		id = plan.id,
		seenId = plan.seenId,
		short = short,
		reduced = reduced,
		duration = time,
		keys = keys,
	}
end

local function hermite(p0: Vector3, m0: Vector3, p1: Vector3, m1: Vector3, dt: number, u: number): Vector3
	local u2, u3 = u * u, u * u * u
	local h00 = 2 * u3 - 3 * u2 + 1
	local h10 = u3 - 2 * u2 + u
	local h01 = -2 * u3 + 3 * u2
	local h11 = u3 - u2
	return p0 * h00 + m0 * (h10 * dt) + p1 * h01 + m1 * (h11 * dt)
end

-- Mouvements réduits : le REGARD tourne à vitesse angulaire proportionnelle à l'adoucissement (rotation de pointe =
-- angle / durée x pi / 2, exactement ce que Build compare à ReducedMaxTurn) ; repli : interpolation des cibles.
local function turnLook(a: TimelineKey, b: TimelineKey, position: Vector3, e: number): Vector3
	local da, db = direction(a.position, a.look), direction(b.position, b.look)
	local fallback = a.look:Lerp(b.look, e)
	if da == nil or db == nil then
		return fallback
	end
	local cross = da:Cross(db)
	local angle = math.acos(math.clamp(da:Dot(db), -1, 1))
	if angle < 1e-6 then
		return position + da * 100
	end
	-- Demi-tour exact : axe vertical (la caméra tourne à l'horizontale).
	local axis = if cross.Magnitude > 1e-6 then cross.Unit else Vector3.yAxis
	local rotated = CFrame.fromAxisAngle(axis, angle * e):VectorToWorldSpace(da)
	return position + rotated * 100
end

function CinematicRules.Sample(timeline: Timeline, t: number): Frame
	local keys = timeline.keys
	local fadeIn = if Cinematics.FadeIn > 0 then 1 - math.clamp(t / Cinematics.FadeIn, 0, 1) else 0
	if #keys == 0 then
		return { position = Vector3.zero, look = -Vector3.zAxis, fov = Cinematics.DefaultFov, fade = 1 }
	end
	t = math.clamp(t, 0, timeline.duration)
	if #keys == 1 then
		local only = keys[1]
		return { position = only.position, look = only.look, fov = only.fov, fade = fadeIn }
	end
	local index = 1
	while index < #keys - 1 and t > keys[index + 1].time do
		index += 1
	end
	local a, b = keys[index], keys[index + 1]
	local dt = math.max(b.time - a.time, 1e-3)
	local elapsed = math.clamp(t - a.time, 0, dt)
	local u = elapsed / dt
	if timeline.reduced then
		if b.cut then
			local half = math.min(Cinematics.CutFade / 2, dt / 2)
			if elapsed < half then
				return { position = a.position, look = a.look, fov = a.fov, fade = math.max(fadeIn, elapsed / half) }
			end
			local back = math.max(0, 1 - (elapsed - half) / half)
			return { position = b.position, look = b.look, fov = b.fov, fade = math.max(fadeIn, back) }
		end
		local e = CinematicRules.Ease(u)
		local position = a.position:Lerp(b.position, e)
		return {
			position = position,
			look = turnLook(a, b, position, e),
			fov = a.fov,
			fade = fadeIn,
		}
	end
	return {
		position = hermite(a.position, a.velocity, b.position, b.velocity, dt, u),
		look = hermite(a.look, a.lookVelocity, b.look, b.lookVelocity, dt, u),
		fov = a.fov + (b.fov - a.fov) * CinematicRules.Smooth(u),
		fade = fadeIn,
	}
end

-- Centre d'une station : moyenne des positions locales (studs) de ses objets ; nil si aucun.
function CinematicRules.StationCenter(points: { Vector2 }): Vector2?
	if #points == 0 then
		return nil
	end
	local sum = Vector2.zero
	for _, point in points do
		sum += point
	end
	return sum / #points
end

-- ===== Indicateur « déjà vu » (profil : cinematicsSeen ; attribut Player CinematicsSeen) =====

-- Identifiant accepté par le serveur : déclaré dans Config/Cinematics.SeenIds (au format d'identifiant).
function CinematicRules.IsSeenId(id: unknown): boolean
	if typeof(id) ~= "string" or #id < 1 or #id > SEEN_ID_MAX_LENGTH or string.match(id, "^%a[%w_]*$") == nil then
		return false
	end
	return table.find(Cinematics.SeenIds, id) ~= nil
end

-- Arguments de la Remote CinematicSeen (validation Net, sous pcall) : identifiant déclaré, puis AU PLUS un 2e argument
-- (DEC-107 G / K) : façon de finir "Finished" | "Skipped" | "Off" (FunnelRules.Ending). Un `nil` explicite en 2e
-- position est refusé. Relecture QA m7 : règle sortie de CinematicService pour être testée (Analytics.spec).
function CinematicRules.ValidSeenArgs(id: unknown, ...: unknown): boolean
	local extra = select("#", ...)
	if extra > 1 then
		return false
	end
	if extra == 1 and FunnelRules.Ending((...)) == nil then
		return false
	end
	return CinematicRules.IsSeenId(id)
end

-- QA M2 : identifiant que seul le serveur écrit (Config/Cinematics.ServerSeenIds), jamais l'accusé d'un client.
function CinematicRules.IsServerSeenId(id: unknown): boolean
	return typeof(id) == "string" and table.find(Cinematics.ServerSeenIds, id) ~= nil
end

-- QA m4 : l'ensemble est plein (`max` entrées) et le serveur doit écrire `id` (ServerSeenIds) : entrée à retirer pour
-- lui faire de la place, nil s'il y a déjà la place (ou s'il est déjà là). Ordre : d'abord un identifiant retiré de la
-- Config (inconnu, sans effet), sinon une aide du projecteur (« Hint… », elle se remontre au pire une fois), sinon
-- n'importe quel identifiant client ; jamais un identifiant serveur. Choix stable (ordre alphabétique).
function CinematicRules.RoomFor(set: { [string]: any }, id: string, max: number): string?
	if set[id] ~= nil then
		return nil
	end
	local count = 0
	local unknown, hint, other = nil :: string?, nil :: string?, nil :: string?
	for key in set do
		count += 1
		if not CinematicRules.IsServerSeenId(key) then
			if table.find(Cinematics.SeenIds, key) == nil then
				if unknown == nil or key < unknown then
					unknown = key
				end
			elseif string.sub(key, 1, 4) == "Hint" then
				if hint == nil or key < hint then
					hint = key
				end
			elseif other == nil or key < other then
				other = key
			end
		end
	end
	if count < max then
		return nil
	end
	return unknown or hint or other
end

-- Arguments de la Remote HintsReplay (DEC-108, « Revoir les aides ») : AUCUN (un `nil` explicite est refusé aussi).
function CinematicRules.ValidReplayArgs(...: unknown): boolean
	return select("#", ...) == 0
end

-- « Revoir les aides » : oublie dans `set` (modifié sur place) les seuls identifiants de `ids` ; rend le nombre oublié.
-- QA m8 : l'entrée n'est pas retirée mais passée à Forgotten (-1, « oubliée, déjà mesurée ») : plus publiée au client
-- (EncodeSeen, IsSeenValue), et la mesure « une fois par joueur » (TelemetryService.HintEnded) ne la recompte pas, même
-- après une reconnexion. Aucune place nouvelle prise dans l'ensemble.
function CinematicRules.Forget(set: { [string]: any }, ids: { string }): number
	local removed = 0
	for _, id in ids do
		if CinematicRules.IsSeenValue(set[id]) then
			set[id] = CinematicRules.Forgotten
			removed += 1
		end
	end
	return removed
end

-- Revalidation QA 365a787 : l'oubli valait 0, mais 0 veut déjà dire « vu avant le suivi » (migration v4 -> v5 :
-- Arrival = 0) ; ces profils auraient revu l'arrivée longue. L'oubli vaut donc -1 (PlayerData.sanitizeSeen l'accepte).
CinematicRules.Forgotten = -1

-- Valeur d'une entrée qui compte comme « vu » : horodatage >= 0 (0 = vu avant le suivi ; Forgotten = oublié par
-- « Revoir les aides » ; nil = jamais vu). À utiliser PARTOUT où « vu » est lu côté serveur (profil).
function CinematicRules.IsSeenValue(value: unknown): boolean
	return typeof(value) == "number" and (value :: number) >= 0
end

-- Attribut : identifiants triés, séparés par des virgules ("" si aucun).
function CinematicRules.EncodeSeen(set: { [string]: any }): string
	local ids: { string } = {}
	for id, value in set do
		if typeof(id) == "string" and CinematicRules.IsSeenValue(value) then -- aide oubliée (Forget) : pas publiée
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return table.concat(ids, ",")
end

function CinematicRules.DecodeSeen(text: unknown): { [string]: true }
	local set: { [string]: true } = {}
	if typeof(text) ~= "string" then
		return set
	end
	for id in string.gmatch(text, "[^,]+") do
		if #id <= SEEN_ID_MAX_LENGTH and string.match(id, "^%a[%w_]*$") then
			set[id] = true
		end
	end
	return set
end

return table.freeze(CinematicRules)
