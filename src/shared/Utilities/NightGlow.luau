--!strict
-- NightGlow : registre des vitres et ampoules pilotées par l'éclairage de nuit (état logique x heure -> aspect Off / Day / Night), utilisé par Controllers/LightingController ; testable avec de vraies Parts. Propriétaire : lead-luau-developer.
-- DEC-082 (fenêtres et lanternes ambre la nuit). Tests : tests/unit/DayLighting.spec (« aucune vitre allumée la nuit »).
--
-- Correctif du Play du 2026-12-09 : le registre était une table à clés FAIBLES. Sous Roblox, une Instance gardée
-- seulement comme clé faible peut en être retirée par le ramasse-miettes (l'objet Lua qui la représente est libéré
-- même si l'Instance existe toujours) : les vitres enregistrées de jour disparaissaient du registre et n'étaient
-- jamais repeintes la nuit (0 vitre en Neon). Le registre garde donc des références FORTES.
--
-- Revue QA du 2026-12-09 (M1, docs/reports/perf-eclairage-arbre-lot2-2026-12-09.md) : une pièce qui sort du streaming
-- est reparentée à nil, PAS détruite, et la même Instance revient. Une pièce hors du monde (`alive` faux) n'est donc
-- plus retirée : son entrée passe « en sommeil » (aspect d'origine remis une fois, plus aucune peinture) et se réveille
-- à son retour avec son état logique (maison endormie comprise) et son aspect d'origine intacts. L'entrée n'est retirée
-- que sur `Destroying` (connexion posée à l'inscription) ou par Forget. Une vitre peinte en néon ne peut donc jamais
-- être reprise comme aspect « éteint » (l'aspect d'origine est celui du PREMIER appel, et la pièce repart éteinte).
--
-- API :
--   NightGlow.new(): Registry
--   NightGlow.Set(registry, part, on, spec, seed, lit): GlowState  -- enregistre / met à jour, peint tout de suite
--   NightGlow.Step(registry, litOf, alive?): number                  -- repeint ce qui change ; renvoie le nombre
--                                                                     (hors du monde : en sommeil, aspect d'origine)
--   NightGlow.Forget(registry, part)                                 -- retire l'entrée (aspect d'origine remis)
--   NightGlow.Has(registry, part): boolean
--   NightGlow.IsAsleep(registry, part): boolean                      -- entrée en sommeil (pièce hors du monde)
--   NightGlow.Counts(registry): { total, night, on, asleep: number }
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
	asleep: boolean, -- M1 : pièce hors du monde (streaming) : plus aucune peinture jusqu'à son retour
	destroying: RBXScriptConnection?, -- retrait de l'entrée à la destruction de la pièce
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

function NightGlow.Forget(registry: Registry, part: BasePart)
	local entry = registry.entries[part]
	if entry == nil then
		return
	end
	registry.entries[part] = nil
	local connection = entry.destroying
	entry.destroying = nil
	if connection then
		connection:Disconnect()
	end
	pcall(paint, part, entry, "Off") -- pièce détruite : sans effet ; sinon elle repart avec son aspect d'origine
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
			asleep = false,
			destroying = nil,
		}
		registry.entries[part] = created
		entry = created
		-- M1 : seule la destruction retire l'entrée (un aller-retour de streaming la garde, en sommeil).
		local ok, connection = pcall(function(): RBXScriptConnection
			return part.Destroying:Connect(function()
				if registry.entries[part] == created then
					NightGlow.Forget(registry, part)
				end
			end)
		end)
		created.destroying = if ok then connection else nil
	end
	local e = entry :: Entry
	e.asleep = false -- Step la rendormira si la pièce est encore hors du monde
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
			-- M1 : hors du monde (streaming) : en sommeil, aspect d'origine remis une seule fois, entrée GARDÉE.
			if not entry.asleep then
				entry.asleep = true
				pcall(paint, part, entry, "Off")
				entry.shown = nil -- repeinte à son retour
			end
		else
			entry.asleep = false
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

function NightGlow.IsAsleep(registry: Registry, part: BasePart): boolean
	local entry = registry.entries[part]
	return entry ~= nil and entry.asleep
end

function NightGlow.Counts(registry: Registry): { total: number, night: number, on: number, asleep: number }
	local total, night, on, asleep = 0, 0, 0, 0
	for _, entry in registry.entries do
		total += 1
		if entry.asleep then
			asleep += 1
		end
		if entry.on then
			on += 1
		end
		if entry.shown == "Night" then
			night += 1
		end
	end
	return { total = total, night = night, on = on, asleep = asleep }
end

function NightGlow.IsStrong(registry: Registry): boolean
	local meta = getmetatable(registry.entries :: any)
	return meta == nil or (typeof(meta) == "table" and (meta :: any).__mode == nil)
end

return table.freeze(NightGlow)
