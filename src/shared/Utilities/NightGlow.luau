--!strict
-- NightGlow : registre des vitres et ampoules pilotées par l'éclairage de nuit (état logique x heure -> aspect Off / Day / Night), utilisé par Controllers/LightingController ; testable avec de vraies Parts. Propriétaire : lead-luau-developer.
-- DEC-082 (fenêtres et lanternes ambre la nuit). Tests : tests/unit/DayLighting.spec (« aucune vitre allumée la nuit »).
--
-- Correctif du Play du 2026-12-09 : le registre était une table à clés FAIBLES. Sous Roblox, une Instance gardée
-- seulement comme clé faible peut en être retirée par le ramasse-miettes (l'objet Lua qui la représente est libéré
-- même si l'Instance existe toujours) : les vitres enregistrées de jour disparaissaient du registre et n'étaient
-- jamais repeintes la nuit (0 vitre en Neon). Le registre garde donc des références FORTES ; les pièces sorties du
-- monde sont retirées par Step (fonction `alive`).
--
-- API :
--   NightGlow.new(): Registry
--   NightGlow.Set(registry, part, on, spec, seed, lit): GlowState  -- enregistre / met à jour, peint tout de suite
--   NightGlow.Step(registry, litOf, alive?): number                  -- repeint ce qui change ; renvoie le nombre
--   NightGlow.Has(registry, part): boolean
--   NightGlow.Counts(registry): { total: number, night: number, on: number }
--   NightGlow.IsStrong(registry): boolean                            -- vrai : aucune clé faible (garde-fou testé)

local DayLightingRules = require(script.Parent.DayLightingRules)

type GlowState = DayLightingRules.GlowState

-- Aspect d'une vitre ou d'une ampoule. L'aspect « éteint » (offColor, offMaterial) est celui du PREMIER appel pour
-- cette pièce (l'original) ; les appels suivants ne changent que l'état et la lueur.
export type Spec = {
	onColor: Color3, -- lueur la nuit
	onMaterial: Enum.Material?, -- défaut Neon
	offColor: Color3, -- aspect éteint
	offMaterial: Enum.Material,
	dayMix: number, -- le jour, allumée : offColor -> onColor à cette part, en offMaterial
}

export type Entry = {
	on: boolean,
	onColor: Color3,
	onMaterial: Enum.Material,
	offColor: Color3,
	offMaterial: Enum.Material,
	dayMix: number,
	seed: number,
	shown: GlowState?,
}

export type Registry = { entries: { [BasePart]: Entry } }

local NightGlow = {}

function NightGlow.new(): Registry
	return { entries = {} } -- références fortes (voir l'en-tête)
end

local function paint(part: BasePart, entry: Entry, state: GlowState)
	entry.shown = state
	if state == "Night" then
		part.Color = entry.onColor
		part.Material = entry.onMaterial
	elseif state == "Day" then
		part.Color = entry.offColor:Lerp(entry.onColor, math.clamp(entry.dayMix, 0, 1))
		part.Material = entry.offMaterial
	else
		part.Color = entry.offColor
		part.Material = entry.offMaterial
	end
end

function NightGlow.Set(
	registry: Registry,
	part: BasePart,
	on: boolean,
	spec: Spec,
	seed: number,
	lit: boolean
): GlowState
	local entry = registry.entries[part]
	if entry == nil then
		local created: Entry = {
			on = on,
			onColor = spec.onColor,
			onMaterial = spec.onMaterial or Enum.Material.Neon,
			offColor = spec.offColor,
			offMaterial = spec.offMaterial,
			dayMix = spec.dayMix,
			seed = seed,
			shown = nil,
		}
		registry.entries[part] = created
		entry = created
	end
	local e = entry :: Entry
	e.on = on
	e.onColor = spec.onColor
	if spec.onMaterial then
		e.onMaterial = spec.onMaterial
	end
	e.dayMix = spec.dayMix
	local state = DayLightingRules.GlowState(on, lit)
	paint(part, e, state) -- changement logique (achat, réveil) : tout de suite
	return state
end

function NightGlow.Step(registry: Registry, litOf: (seed: number) -> boolean, alive: ((BasePart) -> boolean)?): number
	local changed = 0
	for part, entry in registry.entries do
		if alive and not alive(part) then
			registry.entries[part] = nil
		else
			local state = DayLightingRules.GlowState(entry.on, litOf(entry.seed))
			if state ~= entry.shown then
				paint(part, entry, state)
				changed += 1
			end
		end
	end
	return changed
end

function NightGlow.Has(registry: Registry, part: BasePart): boolean
	return registry.entries[part] ~= nil
end

function NightGlow.Counts(registry: Registry): { total: number, night: number, on: number }
	local total, night, on = 0, 0, 0
	for _, entry in registry.entries do
		total += 1
		if entry.on then
			on += 1
		end
		if entry.shown == "Night" then
			night += 1
		end
	end
	return { total = total, night = night, on = on }
end

function NightGlow.IsStrong(registry: Registry): boolean
	local meta = getmetatable(registry.entries :: any)
	return meta == nil or (typeof(meta) == "table" and (meta :: any).__mode == nil)
end

return table.freeze(NightGlow)
