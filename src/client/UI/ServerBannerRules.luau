--!strict
-- ServerBannerRules : règles PURES des annonces sur le serveur (diamant givré, neige dorée de la boule à neige ; DEC-097 points 14 à 16) : une annonce par minute au plus, une seule en attente (la plus importante), oubliée après 45 s, jamais la sienne. Propriétaire : ui-ux.
-- Spécification : docs/ui/SAC_ET_REVELATION.md §4. Affichage : UI/ServerBanner. Testé par tests/unit/GadgetBag.spec.
-- Horloge : celle de l'appelant (os.clock côté client), en secondes.

local ServerBannerRules = {}

export type Kind = string -- "DiamondFrost" | "GoldenSnow" | "Aurora" | "AuroraAnon" (autres : priorité 0, même règle)

export type Event = {
	kind: Kind,
	playerName: string, -- nom affiché du joueur (DisplayName, déjà filtré par Roblox)
	userId: number?, -- auteur (sa propre annonce n'est pas montrée)
	itemName: string?, -- diamant givré : nom de l'objet
	serial: number?, -- diamant givré : numéro de série
}

export type State = {
	lastShownAt: number, -- -inf au départ
	pending: Event?,
	pendingAt: number,
}

ServerBannerRules.MinGap = 60 -- s entre deux annonces (« pas plus d'une fois par minute »)
ServerBannerRules.MaxWait = 45 -- s : une annonce en attente plus vieille est oubliée
ServerBannerRules.ShowSeconds = 5

-- Aurore boréale (2026-12-11, UI/ConsumablesHud) : elle touche tout le serveur pendant 10 min, elle passe devant.
local PRIORITY: { [string]: number } = { Aurora = 3, AuroraAnon = 3, DiamondFrost = 2, GoldenSnow = 1 }

function ServerBannerRules.Priority(kind: Kind): number
	return PRIORITY[kind] or 0
end

function ServerBannerRules.NewState(): State
	return { lastShownAt = -math.huge, pending = nil, pendingAt = 0 }
end

-- Annonce valide (nom non vide, genre en texte, numéro entier positif s'il est donné).
function ServerBannerRules.Valid(event: any): boolean
	if typeof(event) ~= "table" or typeof(event.kind) ~= "string" or typeof(event.playerName) ~= "string" then
		return false
	end
	if event.playerName == "" or #event.playerName > 40 then
		return false
	end
	if event.itemName ~= nil and (typeof(event.itemName) ~= "string" or #event.itemName > 60) then
		return false
	end
	local serial = event.serial
	if serial ~= nil and (typeof(serial) ~= "number" or serial ~= serial or serial < 1 or serial % 1 ~= 0) then
		return false
	end
	return true
end

-- Nouvelle annonce : "Show" (à montrer maintenant), "Queue" (gardée en attente) ou "Drop" (oubliée). `blocked` : une
-- fenêtre, une cinématique ou une autre annonce est à l'écran (jamais "Show", au mieux "Queue").
-- Met `state` à jour (lastShownAt si "Show", pending si "Queue").
function ServerBannerRules.Offer(
	state: State,
	event: Event,
	now: number,
	localUserId: number?,
	blocked: boolean?
): "Show" | "Queue" | "Drop"
	if not ServerBannerRules.Valid(event) then
		return "Drop"
	end
	if localUserId ~= nil and event.userId == localUserId then
		return "Drop" -- l'auteur a déjà sa révélation ou sa neige
	end
	if state.pending ~= nil and now - state.pendingAt > ServerBannerRules.MaxWait then
		state.pending = nil -- attente trop longue : oubliée
	end
	if blocked ~= true and now - state.lastShownAt >= ServerBannerRules.MinGap and state.pending == nil then
		state.lastShownAt = now
		return "Show"
	end
	local pending = state.pending
	if pending ~= nil and now - state.pendingAt <= ServerBannerRules.MaxWait then
		if ServerBannerRules.Priority(event.kind) <= ServerBannerRules.Priority(pending.kind) then
			return "Drop" -- une seule en attente : la plus importante (à égalité, la première)
		end
	end
	state.pending = event
	state.pendingAt = now
	return "Queue"
end

-- Annonce en attente à montrer maintenant (nil sinon). `blocked` : une fenêtre ou une cinématique est à l'écran.
-- Une annonce trop vieille est oubliée ; une annonce montrée met lastShownAt à jour.
function ServerBannerRules.Due(state: State, now: number, blocked: boolean): Event?
	local pending = state.pending
	if pending == nil then
		return nil
	end
	if now - state.pendingAt > ServerBannerRules.MaxWait then
		state.pending = nil
		return nil
	end
	if blocked or now - state.lastShownAt < ServerBannerRules.MinGap then
		return nil
	end
	state.pending = nil
	state.lastShownAt = now
	return pending
end

-- Texte de l'annonce (`strings` = Strings.Banner) ; nil si le genre est inconnu.
function ServerBannerRules.Text(event: Event, strings: any): string?
	local function fill(template: string): string
		return (
			string.gsub(template, "{(%w+)}", function(key: string): string
				local value = (event :: any)[key]
				if key == "player" then
					value = event.playerName
				elseif key == "item" then
					value = event.itemName
				end
				return if value ~= nil then tostring(value) else ""
			end)
		)
	end
	if event.kind == "DiamondFrost" then
		if event.itemName == nil then
			return fill(strings.DiamondFrostNoItem)
		end
		return fill(if event.serial ~= nil then strings.DiamondFrost else strings.DiamondFrostNoSerial)
	elseif event.kind == "GoldenSnow" then
		return fill(strings.GoldenSnow)
	elseif event.kind == "Aurora" and typeof(strings.Aurora) == "string" then
		return fill(strings.Aurora)
	elseif event.kind == "AuroraAnon" and typeof(strings.AuroraAnon) == "string" then
		return strings.AuroraAnon
	end
	return nil
end

return table.freeze(ServerBannerRules)
