--!strict
-- HudRevealRules : interface qui apparaît bouton par bouton au nouveau début (DEC-137 point 7, DEC-158 « boutons révélés au fil du besoin », point 5 du 2026-12-11) : au début, seulement l'argent (et Paramètres, toujours) ; chaque bouton apparaît, avec son animation, au moment où il devient utile. Pur. Propriétaire : lead-luau-developer (main sur src/client/UI pour ce chantier, accord du Studio Director ; relecture ui-ux).
-- Spécification : docs/ui/NOUVEAU_DEBUT_INTERFACE.md §5 ; tests : tests/unit/NewStartUi.spec.
--
-- Clés gérées (les autres, dont Paramètres et l'argent, sont toujours là) :
--   "Journal" (Quêtes), "Map" (Carte), "Station" (Améliorations / Ma station), "Build" (Construire), "Reputation"
--   (plaque de réputation en haut à droite). Le niveau a déjà sa règle (attribut LevelVisible), la Boutique aussi
--   (DEC-156 point 5 : après le 1er cadeau, CarnetRules.MedallionState).
--
-- Règles :
-- - Drapeau du nouveau début éteint : tout est là, comme avant (aucun changement).
-- - Décision prise UNE fois, DecideSeconds après le chargement du profil (DataState = "Loaded" ; les attributs posés
--   juste après, comme WelcomeOver, ont le temps d'arriver) : un joueur qui REVIENT
--   (accueil déjà fini : WelcomeOver, « L'héritage » déjà vue, ou carnet reçu) voit toute son interface tout de suite,
--   sans animation, Construire compris (verrouillé avant le carnet, comme avant). Avant cette décision, les boutons
--   gérés restent cachés (pas de clignotement « tout puis rien » au chargement).
-- - Joueur qui DÉCOUVRE (nouveau départ) : argent et Paramètres seulement ; puis, à la fin de l'accueil (« L'héritage »
--   vue ou WelcomeOver pendant la session, téléski ouvert) : Quêtes, Carte, Améliorations, chacun à son tour dans la
--   file unique des nouveautés (Controllers/NoveltyQueue : une nouveauté par minute, calme de 60 s après la
--   cinématique) ; la réputation apparaît avec la Carte ; Construire apparaît au carnet (phase FreeBuild), jamais
--   verrouillé avant.
-- - DEC-164 (Léa vers 6 min, 2026-12-12, ui-ux) : avec input.leaGate (posé par UI/Refonte au nouveau début),
--   Améliorations n'est PAS voulu à la fin de l'accueil mais à l'embauche de Léa (input.leaHired), où UI/Refonte le
--   montre tout de suite avec son guide (UI/LeaUpgradeRules) : un seul écran grisé sur ce bouton, celui qui le relie à
--   Léa. Repli : voulu StationFallbackSeconds après la fin de l'accueil si Léa n'est toujours pas embauchée (il passe
--   alors par la file, comme avant). Sans leaGate : ordre d'avant (Quêtes, Carte, Améliorations).
-- - Un bouton voulu mais pas encore montré (la file attend) apparaît quand même, AVEC son animation (rebond, son), après
--   ForceSeconds de file LIBRE (QA 2026-12-12, I-1) : le temps de la réparation, de la cinématique et des calmes
--   (input.held) ne compte pas ; le délai part donc de la fin du calme qui suit « L'héritage », pas de l'écriture de
--   « Heritage ». Plafond absolu : CeilingSeconds après le moment où il est voulu, quoi qu'il arrive (file bloquée,
--   calmes à la suite) : rien ne reste caché indéfiniment.
-- - Toujours un par un (Play du 2026-12-11 : les 3 boutons apparus d'un coup après une période sans entrée) : un bouton
--   montré par le délai de secours attend au moins ForceSpacingSeconds après l'apparition précédente (NextForced) ; le
--   joueur absent compte comme « file retenue » (input.held, posé par UI/Refonte).
--
-- API :
--   HudRevealRules.New(): State
--   HudRevealRules.Update(state, input): { string }   -- clés devenues voulues à ce passage (dans l'ordre de la file)
--   HudRevealRules.Visible(state, key): boolean        -- le bouton est-il affiché ?
--   HudRevealRules.Pending(state): { string }          -- voulues, pas encore montrées (ordre de la file)
--   HudRevealRules.MarkShown(state, key, now?)         -- la file a donné son tour (animation jouée)
--   HudRevealRules.Overdue(state, now): { string }     -- délai de secours expiré : à montrer (avec l'animation)
--   HudRevealRules.NextForced(state, now): string?     -- le 1er en retard, s'il est temps (un par un)
--   HudRevealRules.StationWanted(input, welcomeAt): boolean  -- DEC-164 : Améliorations voulu (Léa ou repli)

export type Input = {
	now: number,
	newStart: boolean, -- Utilities/NewStartLayout.IsOn()
	loaded: boolean, -- attribut DataState = "Loaded"
	phase: string?, -- attribut Phase ("Awakening" | "FreeBuild")
	welcomeOver: boolean, -- attribut WelcomeOver
	heritageSeen: boolean, -- « Heritage » dans l'attribut CinematicsSeen
	held: boolean?, -- file des nouveautés retenue (réparation, cinématique, calme) : le délai de secours ne court pas
	leaGate: boolean?, -- DEC-164 : Améliorations attend l'embauche de Léa (ou le repli StationFallbackSeconds)
	leaHired: boolean?, -- Léa embauchée (attribut Crew, « Tickets=1… »)
}

export type State = {
	decided: boolean,
	loadedAt: number?, -- 1er passage avec le profil chargé
	newStart: boolean,
	returning: boolean,
	wantedAt: { [string]: number },
	freeFor: { [string]: number }, -- secondes de file libre depuis que le bouton est voulu
	lastNow: number?,
	order: { string },
	shown: { [string]: boolean },
	lastShownAt: number?, -- dernière apparition animée (MarkShown avec `now`)
	welcomeAt: number?, -- 1er passage où l'accueil est fini (repli de leaGate)
}

local HudRevealRules = {}

HudRevealRules.Keys = table.freeze({ "Journal", "Map", "Station", "Build", "Reputation" })
-- Ordre d'apparition après l'accueil (DEC-158 : « vers 3:00 la 1re quête », puis la carte, puis les améliorations).
HudRevealRules.AfterWelcome = table.freeze({ "Journal", "Map", "Station" })
-- Montrée en même temps qu'une autre (pas de tour à elle dans la file).
HudRevealRules.Companions = table.freeze({ Map = "Reputation" } :: { [string]: string })
HudRevealRules.ForceSeconds = 180 -- de file libre : au-delà, montré sans attendre son tour (joueur absent, file pleine)
HudRevealRules.CeilingSeconds = 420 -- plafond absolu depuis le moment où il est voulu (44 s + 60 s + 180 s + marge)
HudRevealRules.DecideSeconds = 1.5 -- attente après le chargement avant de décider « revient » ou « découvre »
-- Écart minimal entre deux apparitions quand le délai de secours décide (le temps de lire la présentation du bouton).
HudRevealRules.ForceSpacingSeconds = 25
-- DEC-164 : avec leaGate, Améliorations est voulu à l'embauche de Léa, au plus tard ce temps après la fin de l'accueil
-- (accueil vers 1:21, Léa vers 5:55 et 13:09 pour un joueur qui ne sert jamais au guichet : repli vers 9:20).
HudRevealRules.StationFallbackSeconds = 480

local MANAGED: { [string]: boolean } = {}
for _, key in HudRevealRules.Keys do
	MANAGED[key] = true
end

function HudRevealRules.New(): State
	return {
		decided = false,
		loadedAt = nil,
		newStart = false,
		returning = false,
		wantedAt = {},
		freeFor = {},
		lastNow = nil,
		order = {},
		shown = {},
		lastShownAt = nil,
		welcomeAt = nil,
	}
end

local function startOver(input: Input): boolean
	return input.welcomeOver or input.heritageSeen or input.phase == "FreeBuild"
end

local function want(state: State, key: string, now: number, out: { string })
	if state.wantedAt[key] ~= nil or state.shown[key] then
		return
	end
	state.wantedAt[key] = now
	state.freeFor[key] = 0
	table.insert(state.order, key)
	table.insert(out, key)
end

function HudRevealRules.Update(state: State, input: Input): { string }
	local out: { string } = {}
	-- Drapeau basculé en cours de Play (Studio : MET_Debug « NewStart ») : nouvelle décision.
	if state.decided and input.newStart ~= state.newStart then
		state.decided, state.returning, state.loadedAt = false, false, nil
		table.clear(state.wantedAt)
		table.clear(state.freeFor)
		state.lastNow = nil
		state.lastShownAt = nil
		state.welcomeAt = nil
		table.clear(state.order)
		table.clear(state.shown)
	end
	if not state.decided then
		if not input.newStart then
			state.decided, state.newStart, state.returning = true, false, true
		elseif input.loaded then
			local loadedAt = state.loadedAt or input.now
			state.loadedAt = loadedAt
			if input.now - loadedAt >= HudRevealRules.DecideSeconds then
				state.decided, state.newStart = true, true
				state.returning = startOver(input)
			end
		end
		if state.decided and state.returning then
			for _, key in HudRevealRules.Keys do
				state.shown[key] = true
			end
		end
		return out
	end
	if state.returning then
		return out
	end
	-- Délai de secours : seul le temps où la file est libre compte (I-1).
	local elapsed = math.max(0, input.now - (state.lastNow or input.now))
	state.lastNow = input.now
	if not input.held then
		for key, free in state.freeFor do
			if not state.shown[key] then
				state.freeFor[key] = free + elapsed
			end
		end
	end
	if startOver(input) then
		local welcomeAt = state.welcomeAt or input.now
		state.welcomeAt = welcomeAt
		for _, key in HudRevealRules.AfterWelcome do
			if key ~= "Station" or HudRevealRules.StationWanted(input, welcomeAt) then
				want(state, key, input.now, out)
			end
		end
	end
	if input.phase == "FreeBuild" then
		want(state, "Build", input.now, out)
	end
	return out
end

-- DEC-164 : Améliorations voulu maintenant ? Sans leaGate : oui (fin de l'accueil). Avec : à l'embauche de Léa, ou
-- StationFallbackSeconds après la fin de l'accueil (`welcomeAt`).
function HudRevealRules.StationWanted(input: Input, welcomeAt: number): boolean
	if input.leaGate ~= true then
		return true
	end
	return input.leaHired == true or input.now - welcomeAt >= HudRevealRules.StationFallbackSeconds
end

function HudRevealRules.Visible(state: State, key: string): boolean
	if not MANAGED[key] then
		return true
	end
	if not state.decided then
		return false
	end
	return state.shown[key] == true
end

function HudRevealRules.Pending(state: State): { string }
	local list: { string } = {}
	for _, key in state.order do
		if not state.shown[key] then
			table.insert(list, key)
		end
	end
	return list
end

function HudRevealRules.MarkShown(state: State, key: string, now: number?)
	state.shown[key] = true
	if now ~= nil and now == now then
		state.lastShownAt = now
	end
	local companion = HudRevealRules.Companions[key]
	if companion then
		state.shown[companion] = true
	end
end

function HudRevealRules.Overdue(state: State, now: number): { string }
	local list: { string } = {}
	for _, key in state.order do
		local at = state.wantedAt[key]
		if not state.shown[key] and at ~= nil then
			if
				(state.freeFor[key] or 0) >= HudRevealRules.ForceSeconds
				or now - at >= HudRevealRules.CeilingSeconds
			then
				table.insert(list, key)
			end
		end
	end
	return list
end

-- Bouton à montrer maintenant par le délai de secours : le 1er en retard (ordre de la file), seulement si la dernière
-- apparition date d'au moins ForceSpacingSeconds (sinon nil : il attend, un par un).
function HudRevealRules.NextForced(state: State, now: number): string?
	local last = state.lastShownAt
	if last ~= nil and now - last < HudRevealRules.ForceSpacingSeconds then
		return nil
	end
	return HudRevealRules.Overdue(state, now)[1]
end

return HudRevealRules
