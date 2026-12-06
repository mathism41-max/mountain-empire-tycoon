--!strict
-- InputActions : définition déclarative des contextes, actions et liaisons de l'Input Action System (D6). Propriétaire : lead-luau-developer.
-- Lu par Client/Controllers/InputController, qui crée les instances au démarrage. docs/TechnicalArchitecture.md §7.
-- Jalons 1-2 : seul le contexte Debug (Studio seulement) est déclaré (F7 : afficher solde et objectif répliqués). Explore et Build (tableau du §7) seront
-- ajoutés avec la construction ; les touches restent provisoires jusqu'à la skill d'interface (phase 2).

export type ContextName = "Debug"
export type ActionName = "DebugShowEconomy"
-- Noms des valeurs de Enum.InputActionType.
export type ActionType = "Bool" | "Direction1D" | "Direction2D" | "Direction3D" | "ViewportPosition"

-- Une liaison. Manette et tactile (UIButton fourni par l'interface) arriveront avec les contextes de jeu.
export type BindingSpec = {
	keyCode: Enum.KeyCode,
}

export type ActionSpec = {
	name: ActionName,
	type: ActionType,
	bindings: { BindingSpec },
}

export type ContextSpec = {
	name: ContextName,
	priority: number, -- plus grand = prioritaire
	sink: boolean, -- bloque les entrées liées pour les contextes de priorité inférieure
	enabledAtStart: boolean,
	studioOnly: boolean, -- jamais créé hors Studio
	actions: { ActionSpec },
}

export type InputActionsConfig = {
	FolderName: string, -- dossier local au client sous ReplicatedStorage
	Contexts: { ContextSpec },
}

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, item in value :: any do
			deepFreeze(item)
		end
		table.freeze(value :: any)
	end
	return value
end

local InputActions: InputActionsConfig = deepFreeze({
	FolderName = "Inputs",
	Contexts = {
		{
			name = "Debug",
			priority = 3000,
			sink = false,
			enabledAtStart = true,
			studioOnly = true,
			actions = {
				{
					name = "DebugShowEconomy",
					type = "Bool",
					bindings = { { keyCode = Enum.KeyCode.F7 } },
				},
			},
		},
	},
} :: InputActionsConfig)

return InputActions
