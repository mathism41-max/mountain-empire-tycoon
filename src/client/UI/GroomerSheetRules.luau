--!strict
-- GroomerSheetRules : règles PURES de l'interface de la dameuse améliorable (DEC-085) : lignes « avant → après » en unités du jeu du panneau du garage (secondes d'une piste, km/h, temps « Damée » en plus, sortie du garage), aide de la ligne choisie, cadenas « s'ouvre au niveau n », textes de l'écran de conduite (voyant du régulateur, « Piste 2 / 5 », transfert). Propriétaire : ui-ux (relecture lead-luau-developer).
-- Spécification : docs/design/DAMEUSE_AMELIORABLE.md v0.1 §2 et §10 « UI/UX » ; docs/ui/DAMEUSE_UI.md.
-- Aucun service, aucune Instance, aucun réseau : testé par tests/unit/GroomerUi.spec.
-- Les chiffres viennent des règles du Lead (Utilities/GroomerRules.Machine, ExpectedSeconds, DriveSpeed, WearFactor ;
-- Utilities/UpgradeRules.PlayerGate) et de Config/EconomyProgression.Upgrades.Groomer : le panneau ne promet jamais
-- plus que le serveur n'applique (mêmes plafonds). Le serveur décide de tout (achat, porte, vitesse).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GroomerRules = require(Shared:WaitForChild("Utilities"):WaitForChild("GroomerRules"))
local UpgradeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("UpgradeRules"))

local Strings = require(script.Parent:WaitForChild("Strings"))

local G = Strings.Groomer
local S = Strings.Groomer.Sheet

local GroomerSheetRules = {}

GroomerSheetRules.Kind = "Groomer" -- cible des pastilles (UpgradeRules.SharedFixture("Groomer"))

-- Ce que l'appelant lit dans le jeu (attributs du joueur, station) ; tout est facultatif.
export type Context = {
	lines: { [string]: number }?, -- pastilles de la clé "Groomer" (attribut Steps du garage)
	linaChain: boolean?, -- mission de Lina réussie (enchaînement appris sans Confort 2)
	treeSpeed: number?, -- arbre GroomerSpeed (totaux plafonnés)
	treeWear: number?, -- arbre SnowWear (totaux plafonnés)
	slopeLength: number?, -- piste montrée (m) : prochaine sortie, sinon la plus longue
	slopeColor: string?, -- couleur en mots (« bleue »), nil si inconnue
	playerLevel: number?, -- attribut Level du joueur
	key: string?, -- touche de l'accélérateur (« R2 », « Z »), pour l'aide du régulateur
}

export type Row = {
	id: string, -- identifiant de la ligne ("Speed" | "Width" | "Comfort")
	count: number, -- pastilles achetées
	total: number, -- pastilles de la ligne
	gate: number?, -- niveau du joueur requis pour la pastille suivante (nil : pas de porte ou ligne pleine)
	gated: boolean, -- le joueur est sous la porte
	detail: string, -- « Piste bleue : 65 s → 59 s »
	help: string, -- phrase d'aide de la ligne choisie
}

export type Slope = { id: number, length: number, color: string? }

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function num(value: unknown, fallback: number): number
	return if finite(value) then value :: number else fallback
end

-- 6 -> « 6 » ; 7,35 -> « 7,4 » (au dixième par défaut).
function GroomerSheetRules.Number(value: number, decimals: number?): string
	local d = decimals or 1
	local factor = 10 ^ d
	local rounded = math.floor(num(value, 0) * factor + 0.5) / factor
	if rounded == math.floor(rounded) then
		return tostring(math.floor(rounded))
	end
	local text = string.format(`%.{d}f`, rounded)
	text = string.gsub(text, "0+$", "")
	return (string.gsub(text, "%.", ","))
end

local function whole(value: number): string
	return GroomerSheetRules.Number(value, 0)
end

-- Vitesse d'un passage en km/h (arrondie à l'unité), arbre compris, plafonds du serveur.
function GroomerSheetRules.Kmh(machine: GroomerRules.Machine, treeSpeed: number?): string
	return whole(GroomerRules.DriveSpeed(machine, treeSpeed) * 3.6)
end

-- Temps « Damée » en plus, en points de % (0 sans largeur) : même facteur d'usure que le serveur (plancher compris).
function GroomerSheetRules.LastsLonger(machine: GroomerRules.Machine, treeWear: number?): number
	local base = GroomerRules.WearFactor(treeWear, 0)
	local now = GroomerRules.WearFactor(treeWear, machine.wearCut)
	if not (now > 0) then
		return 0
	end
	return math.max(0, math.floor((base / now - 1) * 100 + 0.5))
end

-- Pastilles achetées d'une ligne, bornées.
local function countOf(lines: { [string]: number }?, line: any): number
	local raw = if lines then lines[line.id] else nil
	return math.clamp(math.floor(num(raw, 0)), 0, #line.steps)
end

local function withOne(lines: { [string]: number }?, id: string, count: number): { [string]: number }
	local copy: { [string]: number } = {}
	for key, value in lines or {} do
		copy[key] = value
	end
	copy[id] = count + 1
	return copy
end

-- Lignes de la dameuse dans l'ordre de la Config (vide si la Config n'a pas de cible "Groomer").
function GroomerSheetRules.Lines(config: any?): { any }
	local target = UpgradeRules.Target(GroomerSheetRules.Kind, config)
	return if target then target.lines else {}
end

-- Vue d'une ligne (nil : ligne inconnue de la Config).
function GroomerSheetRules.Row(lineId: string, context: Context, config: any?): Row?
	local target = UpgradeRules.Target(GroomerSheetRules.Kind, config)
	local line = if target then UpgradeRules.Line(target, lineId) else nil
	if line == nil then
		return nil
	end
	local lines = context.lines
	local count = countOf(lines, line)
	local total = #line.steps
	local full = count >= total
	local before = GroomerRules.Machine(lines, context.linaChain, config)
	local after = if full
		then before
		else GroomerRules.Machine(withOne(lines, line.id, count), context.linaChain, config)
	local gate = UpgradeRules.PlayerGate(line, count)
	local gated = gate ~= nil and num(context.playerLevel, 0) < gate
	local detail, help = "", ""
	if line.effect == "GroomerSpeedMps" then
		local length = num(context.slopeLength, 0)
		local kmhBefore = GroomerSheetRules.Kmh(before, context.treeSpeed)
		local kmhAfter = GroomerSheetRules.Kmh(after, context.treeSpeed)
		if length > 0 then
			local values = {
				color = context.slopeColor or "",
				before = whole(GroomerRules.ExpectedSeconds(length, context.treeSpeed, before)),
				after = whole(GroomerRules.ExpectedSeconds(length, context.treeSpeed, after)),
			}
			local template = if context.slopeColor
				then (if full then S.SpeedSlopeMax else S.SpeedSlope)
				else (if full then S.SpeedAnyMax else S.SpeedAny)
			detail = Strings.Fill(template, values)
		else
			detail = Strings.Fill(if full then S.SpeedKmhMax else S.SpeedKmh, { before = kmhBefore, after = kmhAfter })
		end
		help = if full
			then S.HelpMax
			else Strings.Fill(
				S.HelpSpeed,
				{ part = S.Parts.Speed[count + 1] or "", before = kmhBefore, after = kmhAfter }
			)
	elseif line.effect == "GroomerWear" then
		local longer = GroomerSheetRules.LastsLonger(before, context.treeWear)
		local longerAfter = GroomerSheetRules.LastsLonger(after, context.treeWear)
		detail = if full
			then Strings.Fill(S.WidthMax, { before = longer })
			elseif longer <= 0 then Strings.Fill(S.WidthFirst, { after = longerAfter })
			else Strings.Fill(S.Width, { before = longer, after = longerAfter })
		help = if full then S.HelpMax else Strings.Fill(S.HelpWidth, { part = S.Parts.Width[count + 1] or "" })
	elseif line.effect == "GroomerBoardSeconds" then
		local feature = if line.features and not full then line.features[count + 1] else nil
		local learned = feature == "Chain" and before.chainFromLina
		local values = {
			feature = if feature then (S.Features :: any)[feature] or feature else "",
			before = whole(before.boardSeconds),
			after = whole(after.boardSeconds),
		}
		detail = if full
			then Strings.Fill(S.ComfortMax, values)
			elseif learned then Strings.Fill(S.ComfortLearned, values)
			else Strings.Fill(S.Comfort, values)
		if full then
			help = S.HelpMax
		elseif learned then
			help = S.HelpChainLearned
		elseif feature == "Cruise" then
			help = Strings.Fill(S.HelpCruise, { key = context.key or S.ThrottleWord })
		else
			help = (S.Help :: any)[feature or ""] or ""
		end
	else
		return nil
	end
	if gated then
		local gateText = Strings.Fill(S.Gate, { level = gate :: number, now = math.floor(num(context.playerLevel, 0)) })
		help = if help ~= "" then `{gateText} {help}` else gateText
	end
	return { id = line.id, count = count, total = total, gate = gate, gated = gated, detail = detail, help = help }
end

-- Texte court du bouton verrouillé par la porte (« 🔒 Niv. 16 »).
function GroomerSheetRules.GateButton(gate: number): string
	return Strings.Fill(S.GateShort, { level = gate })
end

-- Refus « Locked » d'une pastille de la dameuse : « S'ouvre au niveau 16 (tu es niveau 12). »
function GroomerSheetRules.GateRefusal(gate: number?, playerLevel: number?): string?
	if gate == nil then
		return nil
	end
	return Strings.Fill(S.Gate, { level = gate, now = math.floor(num(playerLevel, 0)) })
end

-- Piste montrée dans l'avant → après : celle de la prochaine sortie (`nextId`), sinon la plus longue.
function GroomerSheetRules.PickSlope(slopes: { Slope }, nextId: number?): Slope?
	local best: Slope? = nil
	for _, slope in slopes do
		if finite(slope.length) and slope.length > 0 then
			if nextId ~= nil and slope.id == nextId then
				return slope
			end
			if best == nil or slope.length > (best :: Slope).length then
				best = slope
			end
		end
	end
	return best
end

-- Mission de Lina réussie (enchaînement appris) dans la table de StoryRules.ParseMissionsAttribute.
function GroomerSheetRules.LinaChainDone(missions: { [string]: string }?): boolean
	return missions ~= nil and missions[GroomerRules.LinaMission] == "Done"
end

-- ===== Jour et nuit devant le garage (QA m1, 2026-12-09) =====

-- Attente selon l'état du cycle (DayCycleRules.State : phase, secondsLeft) : (minutes avant la nuit, minutes avant le
-- jour), au moins 1. Le jour : (n, nil) ; la nuit (GroomerRules.CanStartIn) : (nil, n) ; état INCONNU (cycle non
-- publié, valeur invalide) : (nil, nil), traité comme le jour sans attente (le serveur décide de tout).
function GroomerSheetRules.CycleWait(state: any?): (number?, number?)
	if typeof(state) ~= "table" or typeof(state.phase) ~= "string" or not finite(state.secondsLeft) then
		return nil, nil
	end
	local minutes = math.max(1, math.ceil(state.secondsLeft / 60))
	if GroomerRules.CanStartIn(state.phase) then
		return nil, minutes
	end
	return minutes, nil
end

-- Le panneau « Améliorer » du garage est proposé sauf la nuit CONNUE (`dayIn` : minutes avant le jour, nil sinon).
function GroomerSheetRules.GarageOffered(dayIn: number?): boolean
	return dayIn == nil
end

-- Ligne grisée au-dessus de « Damer la piste », la nuit : « Améliorer la dameuse : de jour (dans 4 min) » ; nil le
-- jour ou si le cycle est inconnu (le panneau du garage est alors proposé normalement).
function GroomerSheetRules.NightUpgradeLine(dayIn: number?): string?
	if not finite(dayIn) then
		return nil
	end
	return Strings.Fill(G.UpgradeAtDay, { minutes = math.max(1, math.ceil(dayIn :: number)) })
end

-- ===== Écran de conduite (UI/GroomerScreen) =====

-- Titre : « Piste 2 / 5 · bleue » pendant un enchaînement, sinon « Dameuse · piste bleue » (ou « Dameuse »).
function GroomerSheetRules.DriveTitle(leg: number, legs: number, colorWord: string?): string
	if legs > 1 and leg >= 1 then
		local values = { leg = math.min(leg, legs), legs = legs, color = colorWord or "" }
		return Strings.Fill(if colorWord then G.LegTitle else G.Leg, values)
	end
	return if colorWord then Strings.Fill(G.TitleSlope, { color = colorWord }) else G.Title
end

-- Ligne d'état sous la barre d'avancement. `key` : touche de l'accélérateur (« R2 »), ou le mot du bouton tactile.
function GroomerSheetRules.DriveStatus(status: any, key: string?): string
	local state = if typeof(status) == "table" then status.state else nil
	if state == "Boarding" then
		return if num(status.leg, 0) > 1 then G.Transfer else G.Boarding
	elseif state == "Done" then
		return if num(status.legs, 0) > 1 then G.ArrivedChain else G.Arrived
	elseif state ~= "Driving" then
		return ""
	end
	local label = key or S.ThrottleWord
	if status.cruise == true then
		return Strings.Fill(G.CruiseRunning, { key = label })
	elseif status.throttle == true then
		return ""
	elseif status.cruiseReady == true then
		return Strings.Fill(G.CruiseIdle, { key = label })
	end
	return G.Idle
end

-- Voyant du régulateur : nil sans régulateur ; sinon (texte, engagé). Jamais la couleur seule : ● / ○ et le mot.
function GroomerSheetRules.CruiseLamp(status: any): (string?, boolean)
	if typeof(status) ~= "table" or status.cruiseReady ~= true then
		return nil, false
	end
	local on = status.cruise == true
	return if on then G.CruiseOn else G.CruiseOff, on
end

-- Aide de l'accélérateur (manette, clavier) : avec le régulateur, une pression ou maintenir.
function GroomerSheetRules.ThrottleHint(cruiseReady: boolean): string
	return if cruiseReady then G.ThrottleCruise else G.Throttle
end

-- Aide de la sortie : pendant un enchaînement, les pistes déjà damées sont gardées.
function GroomerSheetRules.ExitHint(legs: number): string
	return if legs > 1 then G.ExitChain else G.Exit
end

-- Bouton tactile de l'accélérateur : « Avancer » (maintenir), « Régulateur » (une touche), « Arrêter » (engagé).
function GroomerSheetRules.TouchThrottleText(cruiseReady: boolean, cruise: boolean): string
	if not cruiseReady then
		return G.TouchThrottle
	end
	return if cruise then G.TouchStop else G.TouchCruise
end

return table.freeze(GroomerSheetRules)
