--!strict
-- InputController : crée les contextes, actions et liaisons de l'Input Action System depuis Config/InputActions. Propriétaire : lead-luau-developer.
-- Les instances sont créées dans Init (local au client, aucun réseau, aucun yield) pour que les autres
-- contrôleurs puissent appeler GetAction dès leur Start, quel que soit l'ordre alphabétique.
-- Dossier ReplicatedStorage.<FolderName> créé PAR LE CLIENT (non répliqué). Contextes studioOnly ignorés hors Studio.
-- Aucun contrôleur n'utilise UserInputService ni ContextActionService pour le gameplay (D6).
--
-- API :
--   InputController.GetAction(name): InputAction?   -- nil si l'action n'existe pas (ex. Debug hors Studio)
--   InputController.SetContext(name, enabled)
-- À vérifier en Studio (docs/TechnicalArchitecture.md §7) : contextes créés à l'exécution par un LocalScript.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local InputActions =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("InputActions"))

local InputController = {}

local actions: { [string]: InputAction } = {}
local contexts: { [string]: InputContext } = {}

local function buildContext(spec: InputActions.ContextSpec, parent: Instance)
	local context = Instance.new("InputContext")
	context.Name = spec.name
	context.Priority = spec.priority
	context.Sink = spec.sink
	context.Enabled = spec.enabledAtStart
	local created: { [string]: InputAction } = {}
	for _, actionSpec in spec.actions do
		local action = Instance.new("InputAction")
		action.Name = actionSpec.name
		-- `any` : indexation d'une énumération par son nom (valeurs limitées par InputActions.ActionType).
		action.Type = (Enum.InputActionType :: any)[actionSpec.type]
		for index, bindingSpec in actionSpec.bindings do
			local binding = Instance.new("InputBinding")
			binding.Name = `{actionSpec.name}_{index}`
			binding.KeyCode = bindingSpec.keyCode
			binding.Parent = action
		end
		action.Parent = context
		created[actionSpec.name] = action
	end
	context.Parent = parent
	contexts[spec.name] = context
	for name, action in created do
		actions[name] = action
	end
end

function InputController.Init()
	local isStudio = RunService:IsStudio()
	local folder = Instance.new("Folder")
	folder.Name = InputActions.FolderName
	for _, spec in InputActions.Contexts do
		if spec.studioOnly and not isStudio then
			continue
		end
		local ok, err = pcall(buildContext, spec, folder)
		if not ok then
			warn(`[Input] Contexte {spec.name} non créé : {err}`)
		end
	end
	folder.Parent = ReplicatedStorage
end

function InputController.GetAction(name: InputActions.ActionName): InputAction?
	return actions[name]
end

function InputController.SetContext(name: InputActions.ContextName, enabled: boolean)
	local context = contexts[name]
	if context then
		context.Enabled = enabled
	end
end

return InputController
