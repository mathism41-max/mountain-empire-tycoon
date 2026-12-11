--!strict
-- ArchRules : règles PURES de l'arche à niveaux du nouveau début (lot 2, DEC-137 point 4, DEC-139, plan précis §5.1) : lecture des pastilles, couches visibles, niveau affiché, attribut MET_Layers, plaques au sol ou suggestions (« Hint »), collision du panneau « Forfait famille ». Propriétaire : lead-luau-developer.
--
-- Aucune Instance, aucun service : testé par tests/unit/NewStart.spec. Utilisé par Services/CounterService (collision du
-- panneau, suggestion publiée), Services/PadService (plaques Hint) et Controllers/ArchController (affichage).
-- Règle absolue : AUCUNE nouvelle sauvegarde. L'état de l'arche se déduit des pastilles de Upgrades.WelcomeSign (clé
-- sauvegardée « WelcomeSign », lignes Ads / Transport / Partners), publiées par l'attribut Steps du modèle
-- (« Ads=3,Partners=1,Transport=2 », UpgradeRules.StepsAttribute).

local NewStart = require(script.Parent.Parent.Config.NewStart)
local NewStartTypes = require(script.Parent.Parent.Types.NewStart)

type ArchLayer = NewStartTypes.ArchLayer
type ArchLookSpec = NewStartTypes.ArchLookSpec
type ArchLookStep = NewStartTypes.ArchLookStep

export type Lines = { [string]: number }

local ArchRules = {}

local SPEC: ArchLookSpec = NewStart.Arch
local MAX_LEVEL = 10
local MAX_LINE_STEPS = 60 -- 3 lignes de 20 (garde-fou de lecture)

-- Pastilles par ligne d'après l'attribut Steps (« Ads=3,Partners=1 ») ; texte illisible ou trop long : {}. Chaque
-- valeur est un entier borné à 0..20 (une valeur du serveur, mais lue côté client : méfiance).
function ArchRules.ParseSteps(value: unknown): Lines
	local out: Lines = {}
	if typeof(value) ~= "string" or #value > 200 then
		return out
	end
	for name, count in string.gmatch(value, "([%a]+)=(%d+)") do
		local n = tonumber(count)
		if n then
			out[name] = math.clamp(math.floor(n), 0, 20)
		end
	end
	return out
end

-- Pastilles achetées sur les 3 lignes (0..60).
function ArchRules.TotalSteps(lines: Lines): number
	local total = 0
	for _, count in lines do
		total += count
	end
	return math.clamp(total, 0, MAX_LINE_STEPS)
end

-- Niveau affiché = min(10, pastilles achetées) (plan précis §5.1).
function ArchRules.VisibleLevel(lines: Lines): number
	return math.min(MAX_LEVEL, ArchRules.TotalSteps(lines))
end

-- Un niveau est « atteint » si sa ligne a au moins `step` pastilles (robuste si la fiche fait acheter les lignes dans
-- un autre ordre que les plaques).
function ArchRules.LevelReached(level: ArchLookStep, lines: Lines): boolean
	return (lines[level.line] or 0) >= level.step
end

-- Couches visibles : la base (Case9) + celles des niveaux atteints.
function ArchRules.Layers(lines: Lines, spec: ArchLookSpec?): { [ArchLayer]: boolean }
	local s = spec or SPEC
	local out: { [ArchLayer]: boolean } = {}
	for _, layer in s.base do
		out[layer] = true
	end
	for _, level in s.levels do
		if ArchRules.LevelReached(level, lines) then
			for _, layer in level.adds do
				out[layer] = true
			end
		end
	end
	return out
end

-- Le panneau « Forfait famille » est-il montré ? (sa collision `Opt_FamilySign` n'est solide qu'à cette condition :
-- serveur, Services/CounterService).
function ArchRules.FamilySignShown(lines: Lines, spec: ArchLookSpec?): boolean
	return ArchRules.Layers(lines, spec).FamilySign == true
end

-- Mouvement d'une couche (le premier niveau qui l'ajoute) ; "None" si inconnue.
function ArchRules.MotionOf(layer: ArchLayer, spec: ArchLookSpec?): NewStartTypes.ArchMotion
	for _, level in (spec or SPEC).levels do
		if table.find(level.adds, layer) then
			return level.motion
		end
	end
	return "None"
end

-- Somme des lumières prévues (contrôle du budget, maxLights).
function ArchRules.PlannedLights(spec: ArchLookSpec?): number
	local total = 0
	for _, level in (spec or SPEC).levels do
		total += level.lights
	end
	return total
end

-- Niveau d'une plaque de l'arche ("Welcome3" -> 3), nil sinon.
function ArchRules.LevelOfPad(padId: unknown, spec: ArchLookSpec?): number?
	if typeof(padId) ~= "string" then
		return nil
	end
	for _, level in (spec or SPEC).levels do
		if level.pad == padId then
			return level.level
		end
	end
	return nil
end

-- Plaque de l'arche montrée comme suggestion (« Hint ») et non au sol, nouveau début allumé : Welcome2 à Welcome10.
-- `on` : Utilities/NewStartLayout.IsOn() (passé par l'appelant : module pur).
function ArchRules.IsHintPad(padId: unknown, on: boolean): boolean
	if not on or ArchRules.LevelOfPad(padId) == nil then
		return false
	end
	return table.find(NewStart.ArchGroundPads, padId :: string) == nil
end

-- Plaques Hint de l'arche NOUVELLEMENT inscrites (dans `after`, absentes de `before`), triées ; vide drapeau éteint.
-- Utilisé par Services/PadService.syncDonePads : une pastille achetée par la fiche (Welcome3) envoie ses clients comme
-- la plaque l'aurait fait (QA 2026-12-11 : l'appel était dans syncHiredPads, qui n'inscrit que des plaques Hire).
function ArchRules.NewHintPads(before: { [string]: any }, after: { [string]: any }, on: boolean): { string }
	local out: { string } = {}
	if not on then
		return out
	end
	for id in after do
		if before[id] == nil and ArchRules.IsHintPad(id, true) then
			table.insert(out, id)
		end
	end
	table.sort(out)
	return out
end

-- Attribut MET_Layers de l'Art (« 0:Case9;1:PillarLanterns;3:Speaker,PotFirs;… ») -> couche -> niveau. Lecture
-- méfiante (texte borné, niveaux 0..10) ; sert à vérifier que le modèle importé et la Config disent la même chose.
function ArchRules.ParseLayersAttribute(value: unknown): { [string]: number }
	local out: { [string]: number } = {}
	if typeof(value) ~= "string" or #value > 1000 then
		return out
	end
	for entry in string.gmatch(value, "[^;]+") do
		local level, names = string.match(entry, "^%s*(%d+)%s*:(.+)$")
		local n = if level then tonumber(level) else nil
		if n and names and n >= 0 and n <= MAX_LEVEL then
			for name in string.gmatch(names, "[%a%d_]+") do
				out[name] = n
			end
		end
	end
	return out
end

-- Couches dont la Config et l'attribut MET_Layers ne disent pas le même niveau (vide = d'accord). NightGlow n'a pas
-- de pièce mais il est listé par l'Art ; Case9 est la base (niveau 0).
function ArchRules.LayerMismatches(parsed: { [string]: number }, spec: ArchLookSpec?): { string }
	local s = spec or SPEC
	local expected: { [string]: number } = {}
	for _, layer in s.base do
		expected[layer] = 0
	end
	for _, level in s.levels do
		for _, layer in level.adds do
			expected[layer] = level.level
		end
	end
	local out: { string } = {}
	for layer, level in expected do
		if parsed[layer] ~= level then
			table.insert(out, layer)
		end
	end
	for layer in parsed do
		if expected[layer] == nil then
			table.insert(out, layer)
		end
	end
	table.sort(out)
	return out
end

-- Pièce de l'Art d'une couche : nom de MeshPart de la forme « <prefix><Couche>_<Clé> ». Vrai si `partName` en fait
-- partie (la base Case9 = toutes les pièces sans couche : non traitée ici).
function ArchRules.PartLayer(partName: string, prefix: string, layers: { string }): string?
	if string.sub(partName, 1, #prefix) ~= prefix then
		return nil
	end
	local rest = string.sub(partName, #prefix + 1)
	for _, layer in layers do
		if string.sub(rest, 1, #layer + 1) == layer .. "_" then
			return layer
		end
	end
	return nil
end

-- Toutes les couches de la Config (base comprise), dans l'ordre des niveaux.
function ArchRules.AllLayers(spec: ArchLookSpec?): { string }
	local s = spec or SPEC
	local out: { string } = {}
	for _, layer in s.base do
		table.insert(out, layer)
	end
	for _, level in s.levels do
		for _, layer in level.adds do
			if not table.find(out, layer) then
				table.insert(out, layer)
			end
		end
	end
	return out
end

-- État complet (contrat Types/NewStart.ArchState) ; `shuttle` : taille de la navette d'après le niveau affiché.
function ArchRules.State(lines: Lines): NewStartTypes.ArchState
	local level = ArchRules.VisibleLevel(lines)
	local shuttle: NewStartTypes.ShuttleSize = "Minibus"
	for _, step in NewStart.Shuttle.steps do
		if level >= step.fromLevel then
			shuttle = step.size
		end
	end
	local nextPad: string? = nil
	for _, step in SPEC.levels do
		if not ArchRules.LevelReached(step, lines) then
			nextPad = step.pad
			break
		end
	end
	return {
		visibleLevel = level,
		layers = ArchRules.Layers(lines),
		shuttle = shuttle,
		totalSteps = ArchRules.TotalSteps(lines),
		nextPad = nextPad,
	}
end

-- Suggestion de l'arche (lot 2 ; contrat UpgradeHint, état seulement) : la plaque courante de la voie Work est une
-- plaque Hint de l'arche -> "Pulse" si le joueur peut la payer, "Grey" sinon ; nil sinon.
function ArchRules.HintState(price: number, cents: number): NewStartTypes.UpgradeHintState
	return if cents >= price then "Pulse" else "Grey"
end

return table.freeze(ArchRules)
