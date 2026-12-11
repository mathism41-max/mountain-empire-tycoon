--!strict
-- FloodGuard : compteur PUR des rejets de Remotes par joueur sur une fenêtre fixe (SEC-03, audit anti-triche du 2026-12-11) : dit quand un joueur dépasse le seuil. Propriétaire : lead-luau-developer.
--
-- Utilisé par Net (rejets "rate", "invalid", "direction" ; jamais "error", qui est une faute du serveur). Le seuil et la
-- fenêtre viennent de Config/Limits (FloodRejectThreshold, FloodWindowSeconds). Aucune Instance ni service : clé
-- quelconque (Net passe le Player), horloge injectable pour les tests (tests/unit/AntiCheat.spec).
--
-- Règle : la fenêtre d'un joueur commence à son premier rejet et dure `windowSeconds` ; le rejet qui porte le compte
-- AU-DELÀ de `threshold` (threshold + 1) renvoie true, UNE seule fois par fenêtre (l'appelant expulse). La fenêtre
-- suivante repart de zéro.

export type FloodGuard = {
	-- Note un rejet de `key` à l'instant `now` (secondes) ; true seulement au rejet qui dépasse le seuil.
	Note: (self: FloodGuard, key: any, now: number) -> boolean,
	-- Rejets comptés dans la fenêtre en cours (0 si aucune ou expirée à `now`).
	Count: (self: FloodGuard, key: any, now: number) -> number,
	-- Oublie un joueur (PlayerRemoving).
	Clear: (self: FloodGuard, key: any) -> (),
	-- Nombre de clés suivies (diagnostic, tests).
	Size: (self: FloodGuard) -> number,
}

type Window = { startedAt: number, count: number, tripped: boolean }

local FloodGuard = {}

function FloodGuard.new(threshold: number, windowSeconds: number): FloodGuard
	assert(threshold >= 1 and threshold == threshold and threshold < math.huge, "FloodGuard : seuil invalide")
	assert(windowSeconds > 0 and windowSeconds == windowSeconds, "FloodGuard : fenêtre invalide")
	-- `any` : clé opaque (Player dans Net, nombre ou table dans les tests).
	local windows: { [any]: Window } = {}

	local self = {} :: FloodGuard

	function self.Note(_: FloodGuard, key: any, now: number): boolean
		local window = windows[key]
		if window == nil or now - window.startedAt >= windowSeconds or now < window.startedAt then
			window = { startedAt = now, count = 0, tripped = false }
			windows[key] = window
		end
		window.count += 1
		if window.count > threshold and not window.tripped then
			window.tripped = true
			return true
		end
		return false
	end

	function self.Count(_: FloodGuard, key: any, now: number): number
		local window = windows[key]
		if window == nil or now - window.startedAt >= windowSeconds or now < window.startedAt then
			return 0
		end
		return window.count
	end

	function self.Clear(_: FloodGuard, key: any)
		windows[key] = nil
	end

	function self.Size(_: FloodGuard): number
		local count = 0
		for _ in windows do
			count += 1
		end
		return count
	end

	return self
end

-- Bilan agrégé des rejets de Net (m7 du 2026-12-10, SEC-03) : `fresh` = nouveaux rejets par clé "<remote>:<raison>".
-- Renvoie les morceaux « clé nombre » à afficher : TOUTES les clés ":error" (erreurs de handler, jamais masquées par une
-- inondation), puis les `maxOthers` autres clés les plus fréquentes. Tri : nombre décroissant, puis clé.
export type SummaryEntry = { key: string, delta: number }

local function byDelta(a: SummaryEntry, b: SummaryEntry): boolean
	return a.delta > b.delta or (a.delta == b.delta and a.key < b.key)
end

function FloodGuard.SummaryParts(fresh: { SummaryEntry }, maxOthers: number): { string }
	local errors: { SummaryEntry } = {}
	local others: { SummaryEntry } = {}
	for _, entry in fresh do
		if string.sub(entry.key, -6) == ":error" then
			table.insert(errors, entry)
		else
			table.insert(others, entry)
		end
	end
	table.sort(errors, byDelta)
	table.sort(others, byDelta)
	local parts: { string } = {}
	for _, entry in errors do
		table.insert(parts, `{entry.key} {entry.delta}`)
	end
	for index = 1, math.min(#others, math.max(0, maxOthers)) do
		table.insert(parts, `{others[index].key} {others[index].delta}`)
	end
	return parts
end

return table.freeze(FloodGuard)
