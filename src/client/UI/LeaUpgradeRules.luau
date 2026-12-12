--!strict
-- LeaUpgradeRules : DEC-164 (2026-12-12, demande du créateur « lorsqu'on la débloque [Léa], il faut nous montrer le menu Amélioration ») : juste après l'embauche de Léa, le bouton Améliorations apparaît tout de suite (s'il n'est pas déjà là) puis son guide (écran grisé, « Léa tient le guichet. Améliore ta station ici ! ») ; l'appui ouvre Ma station sur l'onglet Équipe (Léa et ses qualités). Pur. Propriétaire : ui-ux.
-- Spécification : docs/ui/NOUVEAU_DEBUT_INTERFACE.md §5 bis ; tests : tests/unit/LeaUpgrade.spec.
--
-- Règles :
-- - Seulement au nouveau début (drapeau allumé) et seulement pour une embauche VUE pendant la session : la 1re valeur
--   lue une fois l'interface décidée (`ready`, UI/HudRevealRules : DecideSeconds après le chargement, les attributs
--   ont eu le temps d'arriver) sert de base. Léa déjà embauchée à ce moment (joueur qui revient) : rien, jamais.
-- - Embauche vue : « Armed » (une fois) : UI/Refonte prépare le texte relié à Léa (si le guide n'est pas déjà vu).
-- - Puis, dès que rien n'occupe l'écran (`busy` : cinématique, autre écran grisé du projecteur, déblocage ou coffre à
--   l'écran, fenêtre ouverte) : « Show » (une fois) : le bouton apparaît tout de suite, AVANT la file des nouveautés,
--   avec son animation, et son guide est demandé (Controllers/SpotlightController, notion HintTileStation : délai,
--   tour de la file, « déjà vu » sauvegardé, une seule fois par profil). On attend la fin, sans limite : une
--   cinématique, un guide ou une fenêtre finissent toujours (et le repli de HudRevealRules montre le bouton de toute
--   façon).
-- - Embauche faite DEPUIS une fenêtre (onglet Équipe de Ma station, fenêtre ouverte au moment de l'embauche) : le
--   joueur connaît déjà le menu : « RevealOnly » (le bouton apparaît s'il est caché, sans guide ni onglet imposé).
-- - Ouverture : le 1er appui sur le bouton (ou sa touche) dans OpenWindowSeconds après « Show » ouvre Ma station sur
--   l'onglet Équipe (TakeOpenTab, une fois) ; UI/Refonte garde avant lui l'Arbre si la 1re compétence est à prendre.
--
-- API :
--   LeaUpgradeRules.New(): State
--   LeaUpgradeRules.Step(state, input): Event?            -- "Armed" | "Show" | "RevealOnly" | nil
--   LeaUpgradeRules.TakeOpenTab(state, now): string?      -- "Crew" une fois, dans la fenêtre d'ouverture
--   LeaUpgradeRules.IsArmed(state): boolean               -- embauche vue, texte relié à Léa voulu

export type Phase = "Watching" | "Due" | "Done"
export type Event = "Armed" | "Show" | "RevealOnly"
export type State = {
	phase: Phase,
	baseline: boolean?, -- Léa embauchée à la 1re lecture (nil : pas encore lue)
	fromWindow: boolean, -- fenêtre ouverte au moment de l'embauche
	guided: boolean, -- « Show » rendu (guide demandé)
	shownAt: number?,
	opened: boolean, -- onglet Équipe déjà rendu une fois
}
export type Input = {
	now: number,
	ready: boolean, -- interface décidée (UI/HudRevealRules : state.decided)
	newStart: boolean, -- Utilities/NewStartLayout.IsOn()
	leaHired: boolean, -- attribut Crew, poste Tickets embauché
	busy: boolean, -- cinématique, autre écran grisé, déblocage, fenêtre ouverte
	windowOpen: boolean, -- une fenêtre est ouverte (embauche depuis l'onglet Équipe)
}

local LeaUpgradeRules = {}

LeaUpgradeRules.OpenWindowSeconds = 90 -- s après « Show » : délai du guide (3 s), file, 20 s à l'écran, marge
LeaUpgradeRules.OpenTab = "Crew" -- onglet de Ma station ouvert par le guide (MenuRules.StationTabs)

function LeaUpgradeRules.New(): State
	return {
		phase = "Watching",
		baseline = nil,
		fromWindow = false,
		guided = false,
		shownAt = nil,
		opened = false,
	}
end

function LeaUpgradeRules.Step(state: State, input: Input): Event?
	if state.phase == "Done" or not input.ready then
		return nil
	end
	if state.phase == "Watching" then
		if state.baseline == nil then
			state.baseline = input.leaHired
			if input.leaHired then
				state.phase = "Done" -- déjà embauchée au chargement : jamais
			end
			return nil
		end
		if not input.newStart or not input.leaHired then
			return nil
		end
		state.phase = "Due"
		state.fromWindow = input.windowOpen
		return "Armed"
	end
	-- Due : on attend que l'écran soit libre.
	if input.busy then
		return nil
	end
	state.phase = "Done"
	if state.fromWindow then
		return "RevealOnly"
	end
	state.guided = true
	state.shownAt = input.now
	return "Show"
end

function LeaUpgradeRules.IsArmed(state: State): boolean
	return state.phase ~= "Watching" and not state.fromWindow and state.baseline == false
end

function LeaUpgradeRules.TakeOpenTab(state: State, now: number): string?
	local at = state.shownAt
	if not state.guided or state.opened or at == nil then
		return nil
	end
	if now - at > LeaUpgradeRules.OpenWindowSeconds then
		return nil
	end
	state.opened = true
	return LeaUpgradeRules.OpenTab
end

return table.freeze(LeaUpgradeRules)
