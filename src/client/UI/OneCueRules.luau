--!strict
-- OneCueRules : règles PURES « une seule consigne à la fois » du début de partie (2e essai du créateur, 2026-12-10) : bandeau du prochain achat à jour dès l'achat, même consigne que Marcel, réplique de Marcel puis message (jamais ensemble). Propriétaire : ui-ux.
-- Spécification : docs/ui/PRISE_EN_MAIN_ULTRA.md §2.5. Utilisé par UI/PadGuide, UI/Notices et UI/MarcelLine ; testé
-- par tests/unit/OneCue.spec. Aucune Instance, aucun service, horloge injectée.
--
-- API :
--   OneCueRules.VisibleIds(value): { string }                 -- attribut PadsVisible « idChantier,idPetitPlus »
--   OneCueRules.RemovedPads(old, new): { string }             -- plaques sorties de PadsVisible (achetées)
--   OneCueRules.IsBought(bought, id, now, window): boolean    -- plaque achetée il y a moins de `window` s
--   OneCueRules.CounterLine(lineId): boolean                  -- réplique de Marcel qui envoie au comptoir
--   OneCueRules.CounterFirst(topic, waiting, waitedEnough, padReady): boolean -- le guichet est la consigne
--   OneCueRules.FirstPass(blocked, toastShowing): Blocked     -- gardes de la 1re passe de la file (réplique)
--   OneCueRules.SecondPass(blocked, voiceShowing): Blocked    -- gardes de la 2e passe (message)
--   OneCueRules.ClearTop(baseTop, bottoms, gap): number       -- haut du message sous les bandeaux du haut

local OneCueRules = {}

-- Répliques de Marcel qui envoient au guichet (Strings.Story.Marcel.Hint) : M5 « Sers tes skieurs », M6 « Vite, au
-- guichet », M7 « Quelqu'un attend au guichet », M8 « Ça fait la queue ! Au comptoir ». M10 (embaucher) n'en est pas.
local COUNTER_LINES = table.freeze({ M5 = true, M6 = true, M7 = true, M8 = true })

export type Blocked = { [string]: boolean }

function OneCueRules.VisibleIds(value: any): { string }
	local list: { string } = {}
	if typeof(value) ~= "string" then
		return list
	end
	for id in string.gmatch(value, "[^,]+") do
		local trimmed = string.match(id, "^%s*(.-)%s*$") or ""
		if trimmed ~= "" then
			table.insert(list, trimmed)
		end
	end
	return list
end

function OneCueRules.RemovedPads(old: any, new: any): { string }
	local now: { [string]: boolean } = {}
	for _, id in OneCueRules.VisibleIds(new) do
		now[id] = true
	end
	local removed: { string } = {}
	for _, id in OneCueRules.VisibleIds(old) do
		if not now[id] then
			table.insert(removed, id)
		end
	end
	return removed
end

function OneCueRules.IsBought(bought: { [string]: number }, id: string, now: number, window: number): boolean
	local at = bought[id]
	if typeof(at) ~= "number" or typeof(now) ~= "number" then
		return false
	end
	return now - at >= 0 and now - at < window
end

function OneCueRules.CounterLine(lineId: any): boolean
	return typeof(lineId) == "string" and COUNTER_LINES[lineId] == true
end

-- Le guichet devient la consigne (bandeau « Encaisser », empreintes) quand un client y attend sans personne pour le
-- servir ET : Marcel est en train d'y envoyer le joueur (même consigne que lui, même si une plaque est abordable), ou
-- aucune plaque n'est abordable et le client attend depuis assez longtemps (règle d'avant).
function OneCueRules.CounterFirst(topic: string?, waiting: boolean, waitedEnough: boolean, padReady: boolean): boolean
	if not waiting then
		return false
	end
	if topic == "Counter" then
		return true
	end
	return not padReady and waitedEnough
end

-- Deux passes de la file (UI/Notices) : la 1re laisse passer la réplique de Marcel (le message ordinaire attend), la 2e
-- le message s'il n'y a pas de réplique à l'écran. Une réplique attend tant qu'un message ordinaire est à l'écran. Les
-- retours immédiats (réponse à une action du joueur) ne passent pas par ces gardes et ne bloquent rien.
-- 1re passe : `toastShowing` = un message ORDINAIRE est à l'écran (avant la passe).
function OneCueRules.FirstPass(blocked: Blocked?, toastShowing: boolean): Blocked
	local first: Blocked = {}
	for slot, value in blocked or {} do
		first[slot] = value
	end
	first.Toast = true
	if toastShowing then
		first.Voice = true
	end
	return first
end

-- 2e passe (après la 1re) : `voiceShowing` = une réplique est à l'écran.
function OneCueRules.SecondPass(blocked: Blocked?, voiceShowing: boolean): Blocked
	local second: Blocked = {}
	for slot, value in blocked or {} do
		second[slot] = value
	end
	second.Voice = true -- déjà traitée à la 1re passe
	if voiceShowing then
		second.Toast = true
	end
	return second
end

-- Haut du message (pixels de référence) : sa place habituelle, ou sous le plus bas des bandeaux visibles du haut
-- (planche, prochain achat, objectif) plus l'écart. Valeurs non finies ignorées.
function OneCueRules.ClearTop(baseTop: number, bottoms: { number }, gap: number): number
	local top = if typeof(baseTop) == "number" and baseTop == baseTop then baseTop else 0
	local margin = if typeof(gap) == "number" and gap == gap then gap else 0
	for _, bottom in bottoms do
		if typeof(bottom) == "number" and bottom == bottom and bottom < math.huge and bottom > -math.huge then
			top = math.max(top, bottom + margin)
		end
	end
	return top
end

return table.freeze(OneCueRules)
