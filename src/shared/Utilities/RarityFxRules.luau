--!strict
-- RarityFxRules : règles PURES de l'échelle d'effets par rareté (DEC-149) : palier d'une rareté, ce qui est allumé selon la distance, le réglage d'effets et « réduire les mouvements », budget de particules par objet, objets les plus proches, couleur de l'aurore et pulsation. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance (Color3 / ColorSequence seulement). Testé par tests/unit/RarityFx.spec. Utilisé par
-- Utilities/RarityFx (effets posés sur les objets), Controllers/LegacyController, CompanionController, SkiFeelController.

local RarityFx = require(script.Parent.Parent.Config.RarityFx)
local Rarities = require(script.Parent.Parent.Config.Rarities)

export type Level = "Full" | "Reduced" | "Off"
export type Context = {
	distance: number, -- studs de la caméra (0 : objet du joueur local)
	level: string, -- réglage d'effets (Controllers/SnowLifeController.GetLevel) : "Full" | "Reduced" | "Off"
	reducedMotion: boolean, -- « réduire les mouvements »
	particleSlot: boolean?, -- false : hors des MaxParticleObjects objets les plus proches (défaut : vrai)
	outlineSlot: boolean?, -- false : hors des MaxHighlights objets les plus proches (défaut : vrai)
}
export type Plan = {
	particles: number, -- facteur des taux de particules (0 : aucune)
	animate: boolean, -- pulsation, teinte qui change, aurore qui défile
	light: boolean, -- PointLight de la lueur
	outline: boolean, -- liseré et voile (Highlight)
	extras: boolean, -- rubans d'aurore et traînée posés et visibles
}

local RarityFxRules = {}

local EMPTY: RarityFx.Tier = table.freeze({ particles = table.freeze({}) :: { RarityFx.Particle } })
local RANK: { [string]: number } = {}
for index, spec in Rarities.List do
	RANK[spec.id] = index
end

-- Rang de la rareté dans Config/Rarities (0 : inconnue).
function RarityFxRules.Rank(rarity: string?): number
	return if rarity then RANK[rarity] or 0 else 0
end

-- Palier d'effets d'une rareté (vide : Commun, Limitée, inconnue ou nil).
function RarityFxRules.Tier(rarity: string?): RarityFx.Tier
	return if rarity then RarityFx.Tiers[rarity] or EMPTY else EMPTY
end

-- Vrai si la rareté a au moins un effet.
function RarityFxRules.HasFx(rarity: string?): boolean
	local tier = RarityFxRules.Tier(rarity)
	return #tier.particles > 0 or tier.pulse ~= nil or tier.trail ~= nil or tier.aurora ~= nil
end

local function finite(x: number): boolean
	return x == x and x > -math.huge and x < math.huge
end

-- Ce qui est allumé pour un objet. Distance invalide = loin (rien).
function RarityFxRules.Plan(ctx: Context, config: RarityFx.RarityFxConfig?): Plan
	local c = config or RarityFx
	local distance = if finite(ctx.distance) and ctx.distance >= 0 then ctx.distance else math.huge
	local off = ctx.level == "Off"
	local inDraw = distance <= c.DrawStuds
	local factor = 0
	if not off and not ctx.reducedMotion and ctx.particleSlot ~= false and distance <= c.ParticleStuds then
		factor = if ctx.level == "Full" then 1 else c.ReducedFactor
	end
	return {
		particles = factor,
		animate = not ctx.reducedMotion and not off and distance <= c.AnimateStuds,
		light = not off and inDraw,
		outline = not off and inDraw and ctx.outlineSlot ~= false,
		extras = not off and inDraw,
	}
end

-- Particules vivantes au plus (régime établi : taux × durée max) pour `anchors` repères de chaque sorte.
function RarityFxRules.Alive(tier: RarityFx.Tier, tips: number, heels: number, factor: number?): number
	local total = 0
	for _, p in tier.particles do
		local count = if p.slot == "Tip" then tips else heels
		total += p.rate * (factor or 1) * p.lifeMax * math.max(0, count)
	end
	return total
end

-- Facteur (0..1) qui ramène l'objet sous MaxAlivePerObject particules vivantes quand ses taux sont multipliés par
-- `factor` (plan × vitesse pour une traînée).
function RarityFxRules.BudgetFactor(
	tier: RarityFx.Tier,
	tips: number,
	heels: number,
	factor: number?,
	config: RarityFx.RarityFxConfig?
): number
	local c = config or RarityFx
	local alive = RarityFxRules.Alive(tier, tips, heels, factor)
	if alive <= c.MaxAlivePerObject then
		return 1
	end
	return c.MaxAlivePerObject / alive
end

-- Taux final d'un émetteur : taux de base × facteur, ramené dans le budget de l'objet ; arrondi au 1/10 pour ne pas
-- réécrire la propriété à chaque pas.
function RarityFxRules.Rate(
	base: number,
	factor: number,
	tier: RarityFx.Tier,
	tips: number,
	heels: number,
	config: RarityFx.RarityFxConfig?
): number
	if not finite(factor) or factor <= 0 or not finite(base) or base <= 0 then
		return 0
	end
	local rate = base * factor * RarityFxRules.BudgetFactor(tier, tips, heels, factor, config)
	return math.floor(rate * 10 + 0.5) / 10
end

-- Liseré et voile du Highlight : (couleur des arêtes, couleur du voile, transparence des arêtes, du voile).
-- `alpha` : pulsation 0..1 ; `hue` : couleur Divine du moment (cycle).
function RarityFxRules.OutlineLook(
	outline: RarityFx.Outline,
	pulse: RarityFx.Pulse?,
	alpha: number,
	hue: Color3?
): (Color3, Color3, number, number)
	local depth = if pulse then pulse.depth else 0
	-- Pulsation : au creux (alpha 0) le liseré s'estompe de `depth`, au sommet il est plein.
	local fade = depth * (1 - math.clamp(alpha, 0, 1))
	local edge = math.clamp(outline.outlineTransparency + fade, 0, 1)
	local fill = if outline.fillTransparency >= 1 then 1 else math.clamp(outline.fillTransparency + fade * 0.5, 0, 1)
	if outline.cycle and hue then
		return hue, hue, edge, fill
	end
	return outline.color, outline.fill, edge, fill
end

-- Objets qui ont droit aux particules : les `max` plus proches à moins de `range` ; `priority[i]` (objet du joueur
-- local) passe en premier. Égalités départagées par l'index (stable).
function RarityFxRules.Ranks(
	distances: { number },
	priority: { [number]: boolean }?,
	max: number?,
	range: number?
): { [number]: boolean }
	local limit = max or RarityFx.MaxParticleObjects
	local reach = range or RarityFx.ParticleStuds
	local candidates: { number } = {}
	for index, distance in distances do
		if finite(distance) and distance >= 0 and distance <= reach then
			table.insert(candidates, index)
		end
	end
	local first = priority or {}
	table.sort(candidates, function(a: number, b: number): boolean
		local pa, pb = first[a] == true, first[b] == true
		if pa ~= pb then
			return pa
		end
		if distances[a] == distances[b] then
			return a < b
		end
		return distances[a] < distances[b]
	end)
	local active: { [number]: boolean } = {}
	for rank, index in candidates do
		if rank > limit then
			break
		end
		active[index] = true
	end
	return active
end

-- Pulsation 0..1 (0 au départ, 1 à mi-période), douce (cosinus).
function RarityFxRules.Pulse(t: number, period: number): number
	if not finite(t) or not finite(period) or period <= 0 then
		return 0.5
	end
	return 0.5 - 0.5 * math.cos(2 * math.pi * (t % period) / period)
end

-- Couleur de l'aurore au temps `t` : parcours cyclique des clés (dernière = première pour boucler sans saut).
function RarityFxRules.AuroraColor(t: number, period: number?, colors: { Color3 }?): Color3
	local keys = colors or RarityFx.AuroraColors
	local n = #keys
	if n == 0 then
		return Color3.new(1, 1, 1)
	elseif n == 1 then
		return keys[1]
	end
	local p = period or (RarityFx.Tiers.Divine.aurora :: RarityFx.AuroraSpec).period
	if not finite(t) or not finite(p) or p <= 0 then
		return keys[1]
	end
	local x = (t % p) / p * (n - 1)
	local i = math.floor(x)
	local f = x - i
	local a = keys[math.clamp(i + 1, 1, n)]
	local b = keys[math.clamp(i + 2, 1, n)]
	return a:Lerp(b, f)
end

-- Suite de couleurs de l'aurore DÉCALÉE de `t` (elle « coule » le long d'un ruban) : `count` points répartis de 0 à 1,
-- chacun pris à AuroraColor(t + position × période).
function RarityFxRules.AuroraKeys(t: number, count: number?, period: number?, colors: { Color3 }?): { Color3 }
	local p = period or (RarityFx.Tiers.Divine.aurora :: RarityFx.AuroraSpec).period
	local n = math.clamp(math.floor(count or 5), 2, 19)
	local out: { Color3 } = {}
	for i = 0, n - 1 do
		table.insert(out, RarityFxRules.AuroraColor(t + (i / (n - 1)) * p, p, colors))
	end
	return out
end

-- ColorSequence régulière à partir d'une liste de couleurs (1 à 20).
function RarityFxRules.Sequence(colors: { Color3 }): ColorSequence
	local n = #colors
	if n == 0 then
		return ColorSequence.new(Color3.new(1, 1, 1))
	elseif n == 1 then
		return ColorSequence.new(colors[1])
	end
	local points: { ColorSequenceKeypoint } = {}
	for i, color in colors do
		table.insert(points, ColorSequenceKeypoint.new((i - 1) / (n - 1), color))
	end
	return ColorSequence.new(points)
end

return table.freeze(RarityFxRules)
