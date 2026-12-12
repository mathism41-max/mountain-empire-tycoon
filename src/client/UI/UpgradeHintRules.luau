--!strict
-- UpgradeHintRules : règles PURES du nouveau début, lot 3 côté interface (DEC-137, DEC-141 point 4, planche 225) : lecture méfiante de la suggestion du serveur (attributs Hint* d'un modèle), état de la flèche verte, texte de la pastille (« 9+ » au plus), ligne conseillée de la fiche, invite « Améliorer » pendant le Réveil, regard des étincelles d'une plaque achetée (planche 229). Propriétaire : ui-ux.
-- Spécification : docs/ui/NOUVEAU_DEBUT_FLECHE.md. Contrats : Types/NewStart (UpgradeHint, UpgradeHintState,
-- NotificationBadge, BadgeMax). Aucune Instance, aucun service : testable seul.
--
-- API :
--   UpgradeHintRules.Read(get): Hint?                        -- attributs HintPad/HintLine/HintStep/HintCents/HintState
--   UpgradeHintRules.BadgeText(count): string                -- "" (cachée), "1".."9", "9+"
--   UpgradeHintRules.Badge(count): NotificationBadge         -- { count, text } du contrat
--   UpgradeHintRules.ArrowState(hint, affordable, awakening): UpgradeHintState?
--   UpgradeHintRules.PromptAllowed(phase, hinted): boolean   -- invite « Améliorer » (Réveil : seulement l'objet suggéré)
--   UpgradeHintRules.YieldToBuy(padDistance, upgradeDistance, radius): boolean -- l'achat passe d'abord (PS5 2026-12-11)
--   UpgradeHintRules.LineIndex(lineIds, hintLine): number?   -- rang de la ligne conseillée dans la fiche
--   UpgradeHintRules.ArrowLook(state, calm): ArrowLook       -- couleurs et mouvement de la flèche
--   UpgradeHintRules.BurstLook(calm): BurstLook               -- étincelles d'une plaque achetée

local UpgradeHintRules = {}

export type HintState = "Normal" | "Pulse" | "Grey"

-- Suggestion lue sur un modèle (Types/NewStart.UpgradeHint, partie répliquée).
export type Hint = { pad: string, line: string, step: number, cents: number, state: HintState }

export type Badge = { count: number, text: string }

-- Regard de la flèche : `green` (sinon gris), `pulse` (échelle qui respire), `outline` (contour Highlight de l'objet),
-- `outlineBreathes` (le contour respire ; sinon fixe), `halo` (rond lumineux derrière la flèche).
export type ArrowLook = { green: boolean, pulse: boolean, outline: boolean, outlineBreathes: boolean, halo: boolean }

-- Étincelles d'une plaque achetée (planche 229, case 3) : `sparks` (particules émises une fois), `shards` (morceaux de
-- planche qui s'écartent), `ring` (anneau vert qui s'agrandit), `fadeSeconds` (la plaque disparaît), `flashSeconds`.
export type BurstLook = { sparks: number, shards: boolean, ring: boolean, fadeSeconds: number, flashSeconds: number }

local STATES: { [string]: boolean } = { Normal = true, Pulse = true, Grey = true }
local BADGE_MAX = 9 -- Types/NewStart.BadgeMax (DEC-137 point 7)
local PAD_PATTERN = "^[%w_]+$"
local MAX_ID = 40

local function finite(value: any): boolean
	return typeof(value) == "number" and value == value and value < math.huge and value > -math.huge
end

local function shortId(value: any): boolean
	return typeof(value) == "string" and #value > 0 and #value <= MAX_ID and string.match(value, PAD_PATTERN) ~= nil
end

-- `get(name)` : lecture d'un attribut du modèle (Instance:GetAttribute). Toute valeur illisible : nil (pas de flèche
-- plutôt qu'une flèche fausse).
function UpgradeHintRules.Read(get: (name: string) -> any): Hint?
	local pad, line, step, cents, state =
		get("HintPad"), get("HintLine"), get("HintStep"), get("HintCents"), get("HintState")
	if not shortId(pad) or not shortId(line) then
		return nil
	end
	if not finite(step) or step < 1 or not finite(cents) or cents < 0 then
		return nil
	end
	if typeof(state) ~= "string" or not STATES[state] then
		return nil
	end
	return {
		pad = pad :: string,
		line = line :: string,
		step = math.floor(step :: number),
		cents = cents :: number,
		state = state :: HintState,
	}
end

function UpgradeHintRules.BadgeText(count: any): string
	if not finite(count) or count < 1 then
		return ""
	end
	local whole = math.floor(count :: number)
	if whole > BADGE_MAX then
		return `{BADGE_MAX}+`
	end
	return tostring(whole)
end

function UpgradeHintRules.Badge(count: any): Badge
	local whole = if finite(count) and count > 0 then math.floor(count :: number) else 0
	return { count = whole, text = UpgradeHintRules.BadgeText(whole) }
end

-- État de la flèche d'un objet : la suggestion du serveur décide si elle existe ; sinon, pendant le Réveil, aucune
-- flèche (une seule consigne à la fois) ; après, une flèche verte fixe si au moins une pastille est payable. Pas de
-- flèche grise sans suggestion (trop de flèches dans la vallée, DEC-141 point 2).
function UpgradeHintRules.ArrowState(hint: Hint?, affordable: any, awakening: boolean): HintState?
	if hint then
		return hint.state
	end
	if awakening then
		return nil
	end
	if finite(affordable) and affordable >= 1 then
		return "Normal"
	end
	return nil
end

-- 3e essai du créateur (2026-12-10) : pas d'invite « Améliorer » pendant le Réveil (UI/OneCueRules.UpgradePrompt),
-- SAUF sur l'objet que le serveur suggère (l'arche de Welcome2 à Welcome10 : la consigne n'est plus une plaque au sol).
function UpgradeHintRules.PromptAllowed(phase: any, hinted: boolean): boolean
	return phase ~= "Awakening" or hinted == true
end

-- Test PS5 des 2 joueurs (2026-12-11) : un cadre « Améliorer » (invite, flèche verte) et un cadre « Acheter » (plaque)
-- à l'écran en même temps, trop de texte. Une seule invite : une plaque à acheter (ouverte, pas encore achetée) à au plus
-- `radius` studs du joueur ET au moins aussi proche que l'objet à améliorer passe d'abord ; l'invite « Améliorer » et
-- la flèche verte de cet objet se taisent. `padDistance` nil : aucune plaque. Distances à plat, en studs (Lead Luau,
-- À RELIRE par ui-ux ; valeur : Config/GuideUi.BuyFirstStuds).
function UpgradeHintRules.YieldToBuy(padDistance: number?, upgradeDistance: number, radius: number): boolean
	if padDistance == nil or not finite(padDistance) or padDistance < 0 then
		return false
	end
	if padDistance > radius then
		return false
	end
	return not finite(upgradeDistance) or padDistance <= upgradeDistance
end

function UpgradeHintRules.LineIndex(lineIds: { string }, hintLine: any): number?
	if typeof(hintLine) ~= "string" then
		return nil
	end
	for index, id in lineIds do
		if id == hintLine then
			return index
		end
	end
	return nil
end

-- « Réduire les mouvements » (réglage de Roblox ou Confort) : rien ne respire ni ne bouge, l'information reste (vert,
-- contour fixe, halo fixe pour la flèche conseillée). Grise : jamais de contour (Types/NewStart.UpgradeHintState).
function UpgradeHintRules.ArrowLook(state: HintState, calm: boolean): ArrowLook
	if state == "Grey" then
		return { green = false, pulse = false, outline = false, outlineBreathes = false, halo = false }
	end
	if state == "Pulse" then
		return { green = true, pulse = not calm, outline = true, outlineBreathes = not calm, halo = true }
	end
	return { green = true, pulse = false, outline = false, outlineBreathes = false, halo = false }
end

-- Planche 229, case 3 : la plaque éclate en étincelles vertes et dorées et en morceaux de planche. Calme : un simple
-- éclat vert qui s'éteint (≤ 0,15 s), aucune particule ni morceau qui vole.
function UpgradeHintRules.BurstLook(calm: boolean): BurstLook
	if calm then
		return { sparks = 0, shards = false, ring = false, fadeSeconds = 0.15, flashSeconds = 0.15 }
	end
	return { sparks = 36, shards = true, ring = true, fadeSeconds = 0.35, flashSeconds = 0.45 }
end

return table.freeze(UpgradeHintRules)
