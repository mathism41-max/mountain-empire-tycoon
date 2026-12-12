--!strict
-- NpcBubbleRules : règle PURE des bulles au-dessus des visiteurs (test PS5 du créateur, 2026-12-12 midi : « trop de choses à l'écran ») : UNE seule bulle à la fois dans toute la station, au moins Gap s sans bulle entre deux, aucune pendant une réplique (bande des sous-titres : Marcel, Steve…) ou un écran grisé (UI/Spotlight). Propriétaire : ui-ux.
-- Branchée par Controllers/VisitorController (Lead Luau) dans sa boucle d'affichage : il passe les visiteurs qui ont une
-- bulle (texte du serveur, VisitorRules.BubbleOf) et montre seulement celle que la règle choisit. Testé par
-- tests/unit/CalmScreen1212.spec. Aucune Instance.
--
-- Règles :
-- - Une bulle dure ShowSeconds, puis Gap s sans aucune bulle avant la suivante (la suivante peut être un autre visiteur).
-- - Choix : le visiteur le plus proche de la caméra dans MaxStuds ; celui qu'on vient de montrer passe après les autres.
-- - Moment pas calme (réplique ou écran grisé) : la bulle à l'écran s'efface tout de suite, rien ne s'ouvre ; la pause
--   de Gap s repart de la fin de la bulle effacée.
-- - Réplique d'un visiteur touché (VisitorReply, réponse à une action du joueur) : prioritaire, montrée même pendant la
--   pause ; elle prend la place unique (jamais deux bulles). Pendant une réplique de Marcel ou un écran grisé : rien.

local NpcBubbleRules = {}

NpcBubbleRules.ShowSeconds = 4 -- durée d'une bulle
NpcBubbleRules.Gap = 8 -- s sans bulle entre deux bulles (demande du créateur : « au moins 8 s »)
NpcBubbleRules.MaxStuds = 160 -- même portée que le BillboardGui des bulles (VisitorController.newBubble)

export type State = {
	holder: number?, -- visiteur dont la bulle est à l'écran
	shownUntil: number,
	nextAt: number, -- pas de nouvelle bulle avant (horloge de l'appelant, os.clock())
	lastId: number?, -- dernier visiteur montré (passe après les autres)
}

export type Candidate = {
	id: number,
	distance: number, -- studs (caméra -> visiteur)
	reply: boolean?, -- réplique d'un visiteur touché (prioritaire)
}

function NpcBubbleRules.NewState(): State
	return { holder = nil, shownUntil = 0, nextAt = 0, lastId = nil }
end

local function finish(state: State, now: number)
	if state.holder ~= nil then
		state.lastId = state.holder
		state.holder = nil
		state.nextAt = now + NpcBubbleRules.Gap
	end
end

-- Visiteur dont la bulle se montre maintenant (nil : aucune). `calm` faux : une réplique ou un écran grisé est à
-- l'écran. Met `state` à jour.
function NpcBubbleRules.Step(state: State, now: number, calm: boolean, candidates: { Candidate }): number?
	if not calm then
		finish(state, now)
		return nil
	end
	local present: { [number]: Candidate } = {}
	local reply: Candidate? = nil
	for _, candidate in candidates do
		present[candidate.id] = candidate
		if candidate.reply == true and (reply == nil or candidate.distance < (reply :: Candidate).distance) then
			reply = candidate
		end
	end
	-- Réplique : prioritaire, prend la place unique.
	if reply ~= nil then
		if state.holder ~= reply.id then
			state.holder = reply.id
			state.shownUntil = now + NpcBubbleRules.ShowSeconds
		end
		return reply.id
	end
	-- Bulle en cours : gardée tant que le visiteur a encore une bulle et que son temps n'est pas fini.
	local holder = state.holder
	if holder ~= nil then
		if present[holder] ~= nil and now < state.shownUntil then
			return holder
		end
		finish(state, now)
		return nil
	end
	if now < state.nextAt then
		return nil
	end
	local best: Candidate? = nil
	local bestScore = math.huge
	for _, candidate in candidates do
		local d = candidate.distance
		if d == d and d <= NpcBubbleRules.MaxStuds then
			local score = if candidate.id == state.lastId then d + 1e6 else d
			if score < bestScore then
				best, bestScore = candidate, score
			end
		end
	end
	if best == nil then
		return nil
	end
	state.holder = best.id
	state.shownUntil = now + NpcBubbleRules.ShowSeconds
	return best.id
end

return NpcBubbleRules
