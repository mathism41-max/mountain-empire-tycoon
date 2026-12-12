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
--   OneCueRules.FloatTop(float, bands, gap): (number, boolean) -- gain flottant sous les bandeaux (3e essai)
--   OneCueRules.UpgradePrompt(phase): boolean                  -- invite « Améliorer » permise (pas au Réveil) ; UI/Refonte
--                                                               passe par UpgradeHintRules.PromptAllowed (même règle, +
--                                                               objet suggéré par le serveur, nouveau début lot 3)
--   OneCueRules.ConfirmKey(keyName): boolean                    -- touche qui valide une carte (Entrée, Croix)
--   OneCueRules.PhoneNotice(kind, tone): boolean                -- message en petite notification (UI/PhoneNotice)
--   OneCueRules.PhoneDuration(text): number                     -- 3 à 4 s selon la longueur
--   OneCueRules.PhoneTop(baseTop, left, right, boxes, gap): number -- haut de la pile, sous ce qui croise sa colonne
--   OneCueRules.PhoneRoom(stackTop, stackBottom, need, gap, left, right, below): boolean -- une notification de plus tient
--                                                               au-dessus de la colonne des boosts (4e essai)

local OneCueRules = {}

-- Répliques de Marcel qui envoient au guichet (Strings.Story.Marcel.Hint) : M5 « Sers tes skieurs », M6 « Vite, au
-- guichet », M7 « Quelqu'un attend au guichet », M8 « Ça fait la queue ! Au comptoir ». M10 (embaucher) n'en est pas.
-- N4 : nouveau début ; N11 (DEC-163) : « Sers-les au comptoir : ils paient 2,5 fois plus ! ».
local COUNTER_LINES = table.freeze({ M5 = true, M6 = true, M7 = true, M8 = true, N4 = true, N11 = true })

export type Blocked = { [string]: boolean }
-- Gain flottant (« +5,00 € », « +1 XP ») en pixels de l'écran des retours : `y` haut du texte, `anchorTop` haut de
-- l'élément d'ancrage, `left` / `right` bords du texte, `rise` montée prévue, `downward` le texte descend déjà.
export type Float = { y: number, anchorTop: number, left: number, right: number, rise: number, downward: boolean }
-- Bandeau du haut visible (planche, prochain achat, objectif) : bords gauche / droit et bas, mêmes pixels.
export type Band = { left: number, right: number, bottom: number }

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

local function finite(value: any): boolean
	return typeof(value) == "number" and value == value and value < math.huge and value > -math.huge
end

-- 3e essai du créateur (2026-12-10, fenêtre 1734 × 507) : « +5,00 € » et « +1 XP » passaient DERRIÈRE le bandeau
-- d'objectif. Même règle que les messages (ClearTop) : un gain dont la colonne croise un bandeau visible part SOUS le
-- plus bas de ces bandeaux (+ écart) et descend, s'il vient d'un élément du haut ou s'il montait dedans. Renvoie le
-- haut du texte et `downward`. Un bandeau qui ne croise pas sa colonne ne change rien.
function OneCueRules.FloatTop(float: Float, bands: { Band }, gap: number): (number, boolean)
	local y, downward = float.y, float.downward == true
	if not finite(y) then
		return 0, downward
	end
	local margin = if finite(gap) then gap else 0
	local lowest: number? = nil
	for _, band in bands do
		if finite(band.bottom) and finite(band.left) and finite(band.right) then
			local crosses = float.right > band.left and float.left < band.right
			if crosses and (lowest == nil or band.bottom > (lowest :: number)) then
				lowest = band.bottom
			end
		end
	end
	if lowest == nil then
		return y, downward
	end
	local floor = (lowest :: number) + margin
	if finite(float.anchorTop) and float.anchorTop < (lowest :: number) then
		return math.max(y, floor), true -- élément du haut (argent, niveau) : sous les bandeaux, et il descend
	end
	local rise = if finite(float.rise) then float.rise else 0
	if not downward and y - rise < floor then
		return math.max(y, floor), true -- il montait dans un bandeau : il descend
	end
	return y, downward
end

-- 3e essai du créateur (2026-12-10) : juste après « Relancer le téléski », l'invite du bas disait « E Améliorer »
-- alors que la consigne était la cabane. Pendant l'accueil (phase « Awakening », le Réveil), la consigne est toujours
-- une plaque au sol : aucune invite « Améliorer » (Carré / E reste aux plaques, au guichet, aux emplacements).
function OneCueRules.UpgradePrompt(phase: any): boolean
	return phase ~= "Awakening"
end

-- Touches qui valident une carte à un seul bouton (carte « Bon retour ! » hors ligne, UI/OfflineCard) : Entrée, Entrée
-- du pavé numérique, Croix (ButtonA). Nom de Enum.KeyCode.
local CONFIRM_KEYS = table.freeze({ Return = true, KeypadEnter = true, ButtonA = true })

function OneCueRules.ConfirmKey(keyName: any): boolean
	return typeof(keyName) == "string" and CONFIRM_KEYS[keyName] == true
end

-- Petites notifications (demande du créateur du 2026-12-10, UI/PhoneNotice) : les messages d'information non bloquants
-- (familles Info, Money, Progress, Success : cadence, groupes, paliers, niveaux, boosts, constructions…) arrivent en
-- petit en haut à droite. Restent dans la grande carte : refus (Error ou ton « error » : le joueur doit lire pourquoi),
-- objectifs (Objective : c'est la consigne) et histoire (Story : trouvailles, chapitres). Marcel n'est pas un message.
local PHONE_KINDS = table.freeze({ Info = true, Money = true, Progress = true, Success = true })

function OneCueRules.PhoneNotice(kind: any, tone: any): boolean
	if tone == "error" then
		return false
	end
	return typeof(kind) == "string" and PHONE_KINDS[kind] == true
end

-- Durée d'une notification : 3 s, + 1 s par 40 caractères, 4 s au plus.
function OneCueRules.PhoneDuration(text: any): number
	local length = if typeof(text) == "string" then (utf8.len(text) or #text) else 0
	return math.clamp(3 + length / 40, 3, 4)
end

-- Haut de la pile (pixels de référence) : `baseTop`, ou sous le plus bas des éléments du haut dont la largeur croise
-- la colonne [left, right] (plaques, planche, objectif, prochain achat), plus l'écart.
function OneCueRules.PhoneTop(baseTop: number, left: number, right: number, boxes: { Band }, gap: number): number
	local bottoms: { number } = {}
	for _, box in boxes do
		if finite(box.left) and finite(box.right) and right > box.left and left < box.right then
			table.insert(bottoms, box.bottom)
		end
	end
	return OneCueRules.ClearTop(baseTop, bottoms, gap)
end

-- Élément sous la pile (boost, étiquette) : bords gauche / droit et haut, mêmes pixels que la pile.
export type Below = { left: number, right: number, top: number }

-- 4e essai du créateur (2026-12-10) : réputation et niveau passent en haut à droite, la pile descend sous eux et se
-- rapproche de la colonne des boosts. Vrai si une notification de hauteur `need` tient entre le bas de la pile
-- (`stackBottom`) et le haut du premier élément `below` qui croise la colonne [left, right] et commence sous le haut de
-- la pile (`stackTop`) ; une pile qui touche déjà cet élément : faux.
-- Aucun élément dessous : vrai. Valeurs illisibles : vrai (jamais bloquer une information pour une mesure ratée).
function OneCueRules.PhoneRoom(
	stackTop: number,
	stackBottom: number,
	need: number,
	gap: number,
	left: number,
	right: number,
	below: { Below }
): boolean
	if
		not (
			finite(stackTop)
			and finite(stackBottom)
			and finite(need)
			and finite(gap)
			and finite(left)
			and finite(right)
		)
	then
		return true
	end
	local limit = math.huge
	for _, box in below do
		if
			finite(box.left)
			and finite(box.right)
			and finite(box.top)
			and right > box.left
			and left < box.right
			and box.top >= stackTop - 1e-6
		then
			limit = math.min(limit, box.top)
		end
	end
	return stackBottom + gap + need <= limit + 1e-6
end

return table.freeze(OneCueRules)
