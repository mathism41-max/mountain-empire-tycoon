--!strict
-- LegacyTrailFx : skin de la traînée de poudreuse « Héritage de Steve » (DEC-147, fiche HS-2) posé sur un skieur, avec l'échelle d'effets de rareté (DEC-149, style DEC-150, planche trainee-skieur) : un ruban par ski, gerbe recolorée, particules du palier (Utilities/RarityFx) proportionnelles à la vitesse, rideau d'aurore Divin. Côté client. Propriétaire : lead-luau-developer.
--
-- Utilisé par Controllers/SkiFeelController (seul maître de la gerbe et des traces : mêmes skieurs actifs, mêmes
-- règles de vitesse et de sol). Objets LOCAUX, sans réseau.
-- - Rubans : 2 Trail (un par ski, chacun la moitié de Config/SteveLegacy.Trails[r].width), image PowderTrail,
--   allumés seulement quand le skieur glisse au sol au-dessus de la vitesse des traces.
-- - Particules : handle RarityFx (repère derrière les pieds), facteur = vitesse (0 à l'arrêt, ACCENT_BOOST à pleine
--   vitesse), budget MaxAlivePerObject et skieurs les plus proches gérés par RarityFx.
-- - Divin : couleur des rubans qui glisse (≤ Config/RarityFx.UpdateHz), rideau d'aurore vertical (Trail haut) ;
--   « réduire les mouvements » : couleurs figées, rubans et rideau gardés, particules coupées (RarityFx).

local RarityFx = require(script.Parent.RarityFx)
local RarityFxConfig = require(script.Parent.Parent.Config.RarityFx)
local RarityFxRules = require(script.Parent.RarityFxRules)
local SteveLegacy = require(script.Parent.Parent.Config.SteveLegacy)

local LegacyTrailFx = {}

local SKI_OFFSET = 0.4 -- studs : centre de chaque ski depuis l'axe du skieur
local BEHIND = 0.9 -- studs derrière le centre du personnage
local ACCENT_FULL_SPEED = 40 -- studs/s : particules au maximum
local ACCENT_BOOST = 3 -- × taux du palier à pleine vitesse (avant budget de l'objet)
local CURTAIN_LOW, CURTAIN_HIGH = 0.6, 3.4 -- studs au-dessus du sol
local NAME = "MET_LegacyTrail"

export type TrailFx = {
	rarity: string,
	spray: Color3,
	ribbons: { Trail },
	curtain: Trail?,
	parts: { Instance },
	host: RarityFx.Host,
	handle: RarityFx.Handle?,
	divine: boolean,
	colorAt: number,
	on: boolean?,
}

local function attachment(root: BasePart, name: string, position: Vector3, parts: { Instance }): Attachment
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = position
	a.Parent = root
	table.insert(parts, a)
	return a
end

local function ribbon(
	skin: SteveLegacy.TrailSkin,
	a0: Attachment,
	a1: Attachment,
	lifetime: number,
	parts: { Instance }
): Trail
	local trail = Instance.new("Trail")
	trail.Name = NAME
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.FaceCamera = false
	trail.Texture = RarityFxConfig.Textures.PowderTrail
	trail.TextureMode = Enum.TextureMode.Stretch
	trail.TextureLength = 4
	trail.Lifetime = lifetime
	trail.MinLength = 0.2
	trail.LightEmission = skin.lightEmission
	trail.LightInfluence = 1 - skin.lightEmission * 0.5
	trail.Color = RarityFxRules.Sequence(skin.colors)
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, skin.transparency),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.Enabled = false
	trail.Parent = a0.Parent
	table.insert(parts, trail)
	return trail
end

-- Skin de traînée `rarity` sur la HumanoidRootPart `root` ; `ground` : décalage vertical du sol sous la racine
-- (négatif). nil : rareté sans skin de traînée.
function LegacyTrailFx.Build(root: BasePart, ground: number, rarity: string?, isLocal: boolean): TrailFx?
	local skin = if rarity then SteveLegacy.Trails[rarity] else nil
	if skin == nil then
		return nil
	end
	local parts: { Instance } = {}
	local half = skin.width / 4 -- chaque ruban : la moitié de la largeur totale
	local ribbons: { Trail } = {}
	for _, side in { -1, 1 } do
		local x = side * SKI_OFFSET
		local a0 = attachment(root, `{NAME}_A`, Vector3.new(x - half, ground + 0.12, BEHIND), parts)
		local a1 = attachment(root, `{NAME}_B`, Vector3.new(x + half, ground + 0.12, BEHIND), parts)
		table.insert(ribbons, ribbon(skin, a0, a1, skin.lifetime, parts))
	end
	local divine = rarity == "Divine"
	local curtain: Trail? = nil
	if divine then
		local low = attachment(root, `{NAME}_Low`, Vector3.new(0, ground + CURTAIN_LOW, BEHIND + 0.3), parts)
		local high = attachment(root, `{NAME}_High`, Vector3.new(0, ground + CURTAIN_HIGH, BEHIND + 0.3), parts)
		local c = ribbon(skin, low, high, skin.lifetime * 0.6, parts)
		c.Color = RarityFxRules.Sequence(RarityFxConfig.RibbonColors)
		c.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		})
		c.LightEmission = 1
		curtain = c
	end
	-- Particules du palier : un seul repère, derrière les pieds, un peu au-dessus de la neige.
	local accent = attachment(root, `{NAME}_Fx`, Vector3.new(0, ground + 0.3, BEHIND + 0.2), parts)
	local host: RarityFx.Host = {
		adornee = nil,
		ref = root,
		tips = { accent },
		heels = { accent },
		glowParts = {},
		auroraParts = {},
		beams = {},
		trails = {},
		lightAt = nil,
		priority = isLocal,
		scale = 0,
		owned = {},
	}
	return {
		rarity = rarity :: string,
		spray = skin.spray,
		ribbons = ribbons,
		curtain = curtain,
		parts = parts,
		host = host,
		handle = if skin.accent then RarityFx.Attach(host, rarity) else nil,
		divine = divine,
		colorAt = 0,
		on = nil,
	}
end

-- Pas : rubans allumés si `on` (glisse au sol au-dessus de la vitesse des traces), particules selon la vitesse,
-- couleur Divine qui glisse (sauf « réduire les mouvements » ou effets coupés : RarityFx.Context). Effets coupés :
-- rubans gardés (ce sont les traces du skin), particules coupées par RarityFx.
function LegacyTrailFx.Step(fx: TrailFx, on: boolean, speed: number, now: number)
	local level, reduced = RarityFx.Context()
	local animate = not reduced and level ~= "Off"
	if fx.on ~= on then
		fx.on = on
		for _, trail in fx.ribbons do
			trail.Enabled = on
		end
		if fx.curtain then
			fx.curtain.Enabled = on
		end
	end
	local s = if on and speed == speed then math.clamp(speed / ACCENT_FULL_SPEED, 0, 1) else 0
	fx.host.scale = math.floor(s * ACCENT_BOOST * 10 + 0.5) / 10
	if fx.divine and animate and on and now - fx.colorAt >= 1 / RarityFxConfig.UpdateHz then
		fx.colorAt = now
		local period = (RarityFxConfig.Tiers.Divine.aurora :: RarityFxConfig.AuroraSpec).period
		local body = RarityFxRules.Sequence(RarityFxRules.AuroraKeys(now, 5, period))
		for _, trail in fx.ribbons do
			trail.Color = body
		end
		if fx.curtain then
			fx.curtain.Color =
				RarityFxRules.Sequence(RarityFxRules.AuroraKeys(now, 5, period, RarityFxConfig.RibbonColors))
		end
	end
end

function LegacyTrailFx.Destroy(fx: TrailFx?)
	if fx == nil then
		return
	end
	RarityFx.Detach(fx.handle)
	fx.handle = nil
	for _, instance in fx.parts do
		instance:Destroy()
	end
	table.clear(fx.parts)
end

return table.freeze(LegacyTrailFx)
