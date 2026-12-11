--!strict
-- SnowmobileFxRules : règles PURES des habillages et effets de la motoneige (pièces d'habillage posées, effet par habillage, détail selon la distance, débits de particules plafonnés, braises et lave de la braise, réglages de confort, balayage du reflet chromé, repère du klaxon d'appel, hauteur du moteur). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service, aucune Instance : Vector3, CFrame, Color3 seulement). Testé par tests/unit/SnowmobileFx.spec.
-- Valeurs : Config/SnowmobileFx. Appliqué par Services/SnowmobileService (pose) et Controllers/SnowmobileFxController.

local SnowmobileFx = require(script.Parent.Parent.Config.SnowmobileFx)

type Config = SnowmobileFx.SnowmobileFxConfig

export type Detail = "Near" | "Mid" | "Off"
export type FxKind = "Flames" | "Chrome" | "Ember" | "Aurora" | "StarTrail"

-- Réglages du joueur lus par le client (Settings.comfort.visualEffects : 0 complets, 1 réduits, 2 coupés).
export type Comfort = {
	visualEffects: number,
	reduceFlashes: boolean,
	reducedMotion: boolean,
	perf: boolean,
	lowLighting: boolean?, -- éclairage en mode bas (LightingController.GetLevel)
}

-- Ce que le client a le droit d'allumer pour une motoneige, d'après la distance et les réglages.
export type Allowance = {
	particles: number, -- facteur des débits (0 : aucune particule)
	light: boolean, -- PointLight du reflet chromé
	sweep: boolean, -- le reflet balaie la carrosserie (mouvement)
	ribbon: boolean, -- ruban (Trail) derrière la chenille
	glints: boolean, -- étincelles (flash) au passage du reflet et à l'élan
	pulse: boolean, -- le repère du klaxon pulse
}

local SnowmobileFxRules = {}

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- ===== Habillage 3D (serveur) =====

-- Spécification de l'habillage 3D de `skinId` (nil : recoloration seule, Config/Snowmobile.Skins).
function SnowmobileFxRules.OverlayFor(skinId: string?, config: Config?): SnowmobileFx.OverlaySpec?
	local c = config or SnowmobileFx
	return if skinId ~= nil then c.Overlays[skinId] else nil
end

-- Suffixe d'une pièce d'habillage (`<modèle>_<Suffixe>`), nil si le nom ne suit pas la règle.
function SnowmobileFxRules.SuffixOf(modelName: string, partName: string): string?
	local prefix = modelName .. "_"
	if string.sub(partName, 1, #prefix) ~= prefix or #partName == #prefix then
		return nil
	end
	return string.sub(partName, #prefix + 1)
end

-- La pièce `partName` de l'habillage `modelName` est-elle posée (pas la boîte de calage `_Anchor`) ?
function SnowmobileFxRules.KeepPart(modelName: string, partName: string, config: Config?): boolean
	local c = config or SnowmobileFx
	local suffix = SnowmobileFxRules.SuffixOf(modelName, partName)
	return suffix == nil or table.find(c.OverlayDrop, suffix) == nil
end

-- Peinture d'une pièce d'habillage (nil : couleur de l'asset gardée).
function SnowmobileFxRules.OverlayPaint(spec: SnowmobileFx.OverlaySpec, partName: string): SnowmobileFx.Paint?
	local suffix = SnowmobileFxRules.SuffixOf(spec.model, partName)
	return if suffix ~= nil then spec.paint[suffix] else nil
end

-- Pose d'une pièce d'habillage : même place relative au pivot de l'habillage que celle voulue au pivot du véhicule
-- (« même pivot », fiches lotM2 / lotM4).
function SnowmobileFxRules.OverlayCFrame(vehiclePivot: CFrame, overlayPivot: CFrame, partCFrame: CFrame): CFrame
	return vehiclePivot * overlayPivot:ToObjectSpace(partCFrame)
end

-- ===== Effets (client) =====

function SnowmobileFxRules.FxOf(skinId: unknown, config: Config?): FxKind?
	local c = config or SnowmobileFx
	if typeof(skinId) ~= "string" then
		return nil
	end
	local kind = c.SkinFx[skinId]
	if kind == "Flames" or kind == "Chrome" or kind == "Ember" or kind == "Aurora" or kind == "StarTrail" then
		return kind
	end
	return nil
end

function SnowmobileFxRules.Detail(distance: number, config: Config?): Detail
	local c = config or SnowmobileFx
	if not finite(distance) or distance > c.MidStuds then
		return "Off"
	end
	return if distance <= c.NearStuds then "Near" else "Mid"
end

-- Ce qui est permis pour ce niveau de détail et ces réglages.
function SnowmobileFxRules.Allow(detail: Detail, comfort: Comfort, config: Config?): Allowance
	local c = config or SnowmobileFx
	local near = detail == "Near"
	local factor = 1
	if comfort.visualEffects >= 2 or comfort.reducedMotion then
		factor = 0 -- effets coupés ; « Réduire les mouvements » : rien qui vole (comme WornFxController)
	elseif comfort.visualEffects == 1 then
		factor = c.ReducedFactor
	end
	if comfort.perf then
		factor *= c.PerfFactor
	end
	return {
		particles = if near then factor else 0,
		light = near and not comfort.perf and comfort.lowLighting ~= true and comfort.visualEffects < 2,
		sweep = near and not comfort.reducedMotion and comfort.visualEffects < 2,
		ribbon = detail ~= "Off" and not comfort.reducedMotion and comfort.visualEffects < 2,
		glints = near and factor > 0 and not comfort.reduceFlashes,
		pulse = not comfort.reducedMotion and not comfort.reduceFlashes,
	}
end

-- Débit plafonné : débit × durée de vie maximale <= MaxAlivePerEmitter (particules vivantes par émetteur).
function SnowmobileFxRules.CapRate(rate: number, lifetimeMax: number, config: Config?): number
	local c = config or SnowmobileFx
	if not finite(rate) or rate <= 0 then
		return 0
	end
	local life = if finite(lifetimeMax) and lifetimeMax > 0 then lifetimeMax else 1
	return math.min(rate, c.MaxAlivePerEmitter / life)
end

-- Échappement des flammes : débit selon la vitesse (0..1), l'élan et le facteur permis.
function SnowmobileFxRules.FlameRate(speedRatio: number, dashing: boolean, factor: number, config: Config?): number
	local c = config or SnowmobileFx
	local f = c.Flames
	local ratio = if finite(speedRatio) then math.clamp(speedRatio, 0, 1) else 0
	local rate = (f.rateIdle + (f.rateFull - f.rateIdle) * ratio) * (if dashing then f.dashFactor else 1)
	return SnowmobileFxRules.CapRate(rate * math.max(factor, 0), f.lifetime.Max, c)
end

-- Braise : braises du capot selon la vitesse (0..1), l'élan et le facteur permis (aussi à l'arrêt, moteur en marche).
function SnowmobileFxRules.EmberHoodRate(speedRatio: number, dashing: boolean, factor: number, config: Config?): number
	local c = config or SnowmobileFx
	local e = c.Ember
	local ratio = if finite(speedRatio) then math.clamp(speedRatio, 0, 1) else 0
	local rate = (e.hoodRateIdle + (e.hoodRateFull - e.hoodRateIdle) * ratio) * (if dashing then e.dashFactor else 1)
	return SnowmobileFxRules.CapRate(rate * math.max(factor, 0), e.hoodLifetime.Max, c)
end

-- Braise : braises au-dessus de la lave, rien sous minSpeed, puis proportionnelles à la vitesse (élan : plus fortes).
function SnowmobileFxRules.EmberTrailRate(
	speed: number,
	maxSpeed: number,
	dashing: boolean,
	factor: number,
	config: Config?
): number
	local c = config or SnowmobileFx
	local e = c.Ember
	if not finite(speed) or not finite(maxSpeed) or maxSpeed <= 0 or math.abs(speed) < e.minSpeed then
		return 0
	end
	local ratio = math.clamp(math.abs(speed) / maxSpeed, 0, 1)
	local rate = e.trailRateFull * ratio * (if dashing then e.dashFactor else 1)
	return SnowmobileFxRules.CapRate(rate * math.max(factor, 0), e.trailLifetime.Max, c)
end

-- Braise : la lave est-elle posée sur la neige (ruban permis et assez de vitesse) et combien de secondes reste-t-elle ?
-- (false, 0) : ruban coupé (« Réduire les mouvements », effets coupés, hors de portée) ou motoneige trop lente.
function SnowmobileFxRules.Lava(allow: Allowance, speed: number, comfort: Comfort, config: Config?): (boolean, number)
	local c = config or SnowmobileFx
	local e = c.Ember
	if not allow.ribbon or not finite(speed) or math.abs(speed) < e.minSpeed then
		return false, 0
	end
	local short = comfort.visualEffects == 1 or comfort.perf
	return true, if short then e.lavaShortSeconds else e.lavaSeconds
end

-- Braise : lueur orange sur la neige à `t` secondes (0 si la lumière n'est pas permise). Vacille doucement (+-12 %)
-- sauf « Réduire les mouvements » ou « Réduire les flashs » (allow.pulse faux : lueur fixe) ; plus forte à l'élan,
-- sauf « Réduire les flashs ».
function SnowmobileFxRules.EmberGlow(
	t: number,
	dashing: boolean,
	allow: Allowance,
	comfort: Comfort,
	config: Config?
): number
	local c = config or SnowmobileFx
	if not allow.light then
		return 0
	end
	local base = c.Ember.glowBrightness
	local flicker = if allow.pulse and finite(t)
		then 1 + 0.08 * math.sin(t * 7.3) + 0.04 * math.sin(t * 17.9 + 1.3)
		else 1
	local boost = if dashing and not comfort.reduceFlashes then 1.5 else 1
	return base * flicker * boost
end

-- Élan : nombre de particules émises d'un coup par émetteur (flammes : étincelles ; braise : braises). Seulement en
-- détail Near ; facteur des réglages ; moitié avec « Réduire les flashs » ; 0 si les effets sont coupés.
function SnowmobileFxRules.DashBurst(fx: FxKind?, detail: Detail, allow: Allowance, config: Config?): number
	local c = config or SnowmobileFx
	if detail ~= "Near" or (fx ~= "Flames" and fx ~= "Ember") then
		return 0
	end
	local base = if fx == "Ember" then c.Ember.dashBurst else c.Flames.dashBurst
	local count = math.floor(base * math.max(allow.particles, 0) + 0.5)
	if not allow.glints then
		count = math.floor(count / 2)
	end
	return count
end

-- Traînée d'étoiles : rien sous minSpeed, puis proportionnelle à la vitesse.
function SnowmobileFxRules.StarRate(
	spec: SnowmobileFx.TrailSpec,
	speed: number,
	maxSpeed: number,
	factor: number,
	config: Config?
): number
	if not finite(speed) or not finite(maxSpeed) or maxSpeed <= 0 or math.abs(speed) < spec.minSpeed then
		return 0
	end
	local ratio = math.clamp(math.abs(speed) / maxSpeed, 0, 1)
	return SnowmobileFxRules.CapRate(spec.rateFull * ratio * math.max(factor, 0), spec.lifetime.Max, config)
end

-- Reflet chromé à `t` secondes : (actif, position 0..1 de l'avant vers l'arrière, intensité 0..1 en cloche).
function SnowmobileFxRules.Sweep(t: number, config: Config?): (boolean, number, number)
	local c = config or SnowmobileFx
	local s = c.Chrome
	if not finite(t) then
		return false, 0, 0
	end
	local phase = t % s.everySeconds
	if phase >= s.sweepSeconds then
		return false, 0, 0
	end
	local x = phase / s.sweepSeconds
	return true, x, math.sin(math.pi * x)
end

-- Repère du klaxon d'appel affiché ? (heure du serveur, fin publiée par le serveur)
function SnowmobileFxRules.CallShown(serverNow: number, untilTime: unknown): boolean
	return finite(serverNow) and finite(untilTime) and serverNow < (untilTime :: number)
end

-- Échelle du repère qui pulse (1 sans pulsation).
function SnowmobileFxRules.CallScale(t: number, pulse: boolean, config: Config?): number
	local c = config or SnowmobileFx
	if not pulse or not finite(t) then
		return 1
	end
	return 1 + 0.12 * math.sin(2 * math.pi * t / c.Call.pulseSeconds)
end

-- Hauteur du moteur : du ralenti à plein régime selon la vitesse (0..1).
function SnowmobileFxRules.EnginePitch(speedRatio: number, config: Config?): number
	local c = config or SnowmobileFx
	local ratio = if finite(speedRatio) then math.clamp(math.abs(speedRatio), 0, 1) else 0
	return c.EnginePitchIdle + (c.EnginePitchFull - c.EnginePitchIdle) * ratio
end

-- Indices des `max` motoneiges les plus proches (distances finies seulement), dans l'ordre des distances.
function SnowmobileFxRules.Nearest(distances: { number }, max: number): { number }
	local order: { number } = {}
	for index, d in distances do
		if finite(d) then
			table.insert(order, index)
		end
	end
	table.sort(order, function(a: number, b: number): boolean
		return distances[a] < distances[b]
	end)
	while #order > math.max(max, 0) do
		table.remove(order)
	end
	return order
end

return table.freeze(SnowmobileFxRules)
