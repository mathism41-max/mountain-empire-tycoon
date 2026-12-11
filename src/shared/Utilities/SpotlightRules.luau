--!strict
-- SpotlightRules : le projecteur du nouveau début (DEC-108 ; scénario point-tuto-scenario-2026-12-09 §1) : notions, délais « juste à temps », passage en petite flèche, une seule fois par notion, choix de l'aide à montrer. Pur. Propriétaire : lead-luau-developer.
--
-- Règles du scénario validé (§1) :
-- - Une seule fois par notion : drapeau SAUVEGARDÉ (identifiant « Hint… » de Config/Cinematics.SeenIds, envoyé par la
--   Remote existante CinematicSeen ; aucun effet de jeu). Un joueur qui revient ne revoit jamais une aide vue.
-- - Juste à temps : l'aide n'apparaît que si le joueur ne fait pas le geste seul en `delay` secondes (3 s pour les
--   tout premiers gestes, 8 s ensuite). Le geste fait SEUL compte aussi comme vu (jamais interrompu ensuite).
-- - Jamais bloquant : passable (Rond maintenu, Retour arrière, bouton « Passer ») ; s'efface dès le geste fait ; au bout
--   de ArrowAfter secondes sans geste, il redevient une petite flèche discrète.
-- - Une seule aide à l'écran à la fois (la première éligible dans l'ordre du catalogue).
-- - Deux formes : "World" (bords assombris à 30 %, faisceau doré et anneau sur la cible, bulle au-dessus ; le joueur
--   bouge) et "Ui" (écran grisé à 60 % avec un trou autour du bouton ; seul le trou répond).
--
-- API :
--   SpotlightRules.Notions                                   -- catalogue ordonné (id, form, delay)
--   SpotlightRules.ArrowAfter, SpotlightRules.SkipHoldSeconds
--   SpotlightRules.Spec(id): NotionSpec?
--   SpotlightRules.IsNotion(id): boolean
--   SpotlightRules.New(): State
--   SpotlightRules.Step(state, spec, now, input): (State, Event?)
--   SpotlightRules.Pick(states, eligible): string?          -- aide à montrer (une seule)
--   SpotlightRules.Ending(event): "Finished" | "Skipped" | nil  -- 2e argument de CinematicSeen (mesure)
--   SpotlightRules.Persist(event, shownFor, persistSelf): (boolean, ending?)  -- « déjà vu » à envoyer au serveur ?

export type Form = "World" | "Ui"
export type NotionSpec = {
	id: string, -- identifiant « déjà vu » (Config/Cinematics.SeenIds)
	form: Form,
	delay: number, -- secondes d'attente du geste avant de montrer l'aide
}
export type Phase = "Idle" | "Waiting" | "Shown" | "Arrow" | "Done"
export type State = { phase: Phase, since: number }
-- Entrées d'une notion à l'instant `now` : `eligible` (la cible existe et le joueur peut agir), `done` (geste fait),
-- `skip` (le joueur passe l'aide montrée).
export type Input = { eligible: boolean, done: boolean, skip: boolean }
-- Événements : Shown (l'aide apparaît), Arrow (petite flèche), Hidden (cible partie, aide rangée sans être vue),
-- Succeeded (geste fait pendant l'aide), SelfDone (geste fait seul, aide jamais montrée), Skipped (passée).
export type Event = "Shown" | "Arrow" | "Hidden" | "Succeeded" | "SelfDone" | "Skipped"

local SpotlightRules = {}

SpotlightRules.ArrowAfter = 10 -- s d'aide montrée sans geste : petite flèche discrète
SpotlightRules.SkipHoldSeconds = 0.6 -- s : maintenir Rond pour passer (manette)
SpotlightRules.FirstDelay = 3 -- s : tout premiers gestes
SpotlightRules.LaterDelay = 8 -- s : gestes suivants
-- Bug du créateur (2026-12-11, joueur de retour) : une aide MONTRÉE puis rangée sans geste (fenêtre ouverte par-dessus,
-- menu ouvert par un raccourci, cadeau du jour après la carte « Pendant ton absence ») n'était jamais marquée vue : elle
-- revenait à chaque session. Rangée après au moins SeenAfter s à l'écran, elle compte comme vue (Persist) ; en dessous,
-- c'est un clignotement (cible invisible un instant) et l'aide peut revenir.
SpotlightRules.SeenAfter = 1 -- s

local FIRST = SpotlightRules.FirstDelay
local LATER = SpotlightRules.LaterDelay

-- Ordre = priorité (une seule aide à la fois). Monde : plaque, guichet, embauche. Interface (branchées par les écrans
-- de l'ui-ux : SpotlightController.Request) : Améliorer, 1re compétence, capacité.
SpotlightRules.Notions = table.freeze({
	table.freeze({ id = "HintPad", form = "World", delay = FIRST }) :: NotionSpec, -- « Marche sur la plaque »
	table.freeze({ id = "HintServe", form = "World", delay = FIRST }) :: NotionSpec, -- « Encaisse les clients »
	table.freeze({ id = "HintHire", form = "World", delay = FIRST }) :: NotionSpec, -- « Embauche Léa »
	table.freeze({ id = "HintUpgrade", form = "Ui", delay = FIRST }) :: NotionSpec, -- « Plus beau = plus de clients »
	-- 1re compétence en DEUX temps (demande ui-ux) : d'abord l'icône « Ma station » du HUD (8 s), puis, menu ouvert, la
	-- 1re compétence de l'arbre (3 s : le joueur vient de suivre l'aide). Un clic sur l'icône ne marque que le 1er temps.
	table.freeze({ id = "HintSkillOpen", form = "Ui", delay = LATER }) :: NotionSpec, -- icône « Ma station »
	table.freeze({ id = "HintSkill", form = "Ui", delay = FIRST }) :: NotionSpec, -- 1re compétence de l'arbre
	table.freeze({ id = "HintCapacity", form = "Ui", delay = LATER }) :: NotionSpec, -- « + capacité » (file pleine)
})

local BY_ID: { [string]: NotionSpec } = {}
for _, spec in SpotlightRules.Notions do
	BY_ID[spec.id] = spec
end

function SpotlightRules.Spec(id: string): NotionSpec?
	return BY_ID[id]
end

function SpotlightRules.IsNotion(id: unknown): boolean
	return typeof(id) == "string" and BY_ID[id] ~= nil
end

function SpotlightRules.New(): State
	return { phase = "Idle", since = 0 }
end

local function at(phase: Phase, now: number): State
	return { phase = phase, since = now }
end

-- Une notion à l'instant `now`. L'état rendu est NEUF quand il change (sinon le même).
function SpotlightRules.Step(state: State, spec: NotionSpec, now: number, input: Input): (State, Event?)
	local phase = state.phase
	if phase == "Done" then
		return state, nil
	end
	local showing = phase == "Shown" or phase == "Arrow"
	if input.done then
		return at("Done", now), if showing then "Succeeded" else "SelfDone"
	end
	if showing and input.skip then
		return at("Done", now), "Skipped"
	end
	if not input.eligible then
		if phase == "Idle" then
			return state, nil
		end
		return at("Idle", now), if showing then "Hidden" else nil
	end
	if phase == "Idle" then
		return at("Waiting", now), nil
	elseif phase == "Waiting" then
		if now - state.since >= spec.delay then
			return at("Shown", now), "Shown"
		end
	elseif phase == "Shown" then
		if now - state.since >= SpotlightRules.ArrowAfter then
			return at("Arrow", now), "Arrow"
		end
	end
	return state, nil
end

-- Aide à montrer : celle déjà montrée (Shown ou Arrow) en priorité (pas de saut d'une aide à l'autre), sinon la
-- première du catalogue qui attend depuis assez longtemps. `eligible[id]` : notion éligible maintenant.
function SpotlightRules.Pick(states: { [string]: State }, eligible: { [string]: boolean }): string?
	for _, spec in SpotlightRules.Notions do
		local state = states[spec.id]
		if state and (state.phase == "Shown" or state.phase == "Arrow") and eligible[spec.id] then
			return spec.id
		end
	end
	return nil
end

-- Façon de finir envoyée avec le « déjà vu » (mesure : affichée, réussie, passée ; scénario §4).
function SpotlightRules.Ending(event: Event?): ("Finished" | "Skipped")?
	if event == "Succeeded" or event == "SelfDone" then
		return "Finished"
	elseif event == "Skipped" then
		return "Skipped"
	end
	return nil
end

-- « Déjà vu » à envoyer au serveur (Remote CinematicSeen) après l'événement `event`, et la façon de finir (mesure).
-- `shownFor` : secondes passées à l'écran (Shown puis Arrow) avant l'événement ; `persistSelf` : le geste fait SEUL ne
-- se relit pas dans l'état répliqué (notions d'interface, guichet), il faut donc l'envoyer.
-- - Succeeded, Skipped : toujours (une aide réussie ou passée ne revient jamais).
-- - SelfDone : seulement si `persistSelf` (sinon le geste se relit à chaque session).
-- - Hidden : si l'aide est restée au moins SeenAfter s à l'écran ; sans façon de finir (la mesure HintFinished /
--   HintSkipped ne compte que les aides réussies ou passées).
function SpotlightRules.Persist(
	event: Event?,
	shownFor: number,
	persistSelf: boolean
): (boolean, ("Finished" | "Skipped")?)
	if event == "Succeeded" or event == "Skipped" then
		return true, SpotlightRules.Ending(event)
	elseif event == "SelfDone" then
		return persistSelf, SpotlightRules.Ending(event)
	elseif event == "Hidden" then
		local seen = typeof(shownFor) == "number" and shownFor == shownFor and shownFor >= SpotlightRules.SeenAfter
		return seen, nil
	end
	return false, nil
end

-- Une seule aide à la fois : une notion n'a le droit d'avancer vers « Shown » que si aucune autre n'est à l'écran.
function SpotlightRules.Blocks(states: { [string]: State }, id: string): boolean
	for otherId, state in states do
		if otherId ~= id and (state.phase == "Shown" or state.phase == "Arrow") then
			return true
		end
	end
	return false
end

return table.freeze(SpotlightRules)
