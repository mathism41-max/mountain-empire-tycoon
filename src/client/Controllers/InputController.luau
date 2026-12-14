--!strict
-- InputController : crée les contextes, actions et liaisons de l'Input Action System depuis Config/InputActions, et détecte l'appareil du joueur. Propriétaire : lead-luau-developer.
-- Les instances sont créées dans Init (local au client, aucun réseau, aucun yield) pour que les autres
-- contrôleurs puissent appeler GetAction dès leur Start, quel que soit l'ordre alphabétique.
-- Dossier ReplicatedStorage.<FolderName> créé PAR LE CLIENT (non répliqué). Contextes studioOnly ignorés hors Studio.
-- Aucun contrôleur n'utilise UserInputService ni ContextActionService pour LIER une action de jeu (D6).
-- UserInputService n'est lu ici que pour l'APPAREIL préféré (aides du HUD, visée au centre de l'écran) et le
-- nom des touches dans la disposition du joueur (GetStringForKeyCode).
-- Aucun glyphe de flèche (← → ↑ ↓ absents de la police du HUD, vu en jeu) : noms de UI/Strings.KeyNames
-- (docs/ui/HUD.md §3 point 6) ; l'icône de la croix directionnelle vient de GetKeyImage (ligne du guide).
--
-- API :
--   InputController.GetAction(name): InputAction?        -- nil si l'action n'existe pas (ex. Debug hors Studio)
--   InputController.SetContext(name, enabled)
--   InputController.IsContextEnabled(name): boolean   -- (StartKitController : pas d'« Inspecter » sous une autre invite)
--   InputController.GetState(name): any                  -- Bool : boolean ; Direction1D : number ; Direction2D : Vector2
--   InputController.BindUIButton(name, button): boolean  -- bouton tactile du HUD lié à une action (InputBinding.UIButton)
--   InputController.SetRuntimeKeys(name, keyNames)       -- liaisons posées en cours de jeu (vide : retirées)
--   InputController.GetDevice(): Device                  -- "Gamepad" | "KeyboardMouse" | "Touch"
--   InputController.DeviceChanged : Signal<(Device)>
--   InputController.GetLabel(name, device): string       -- touches liées, en texte (aides du HUD)
--   InputController.GetPairLabel(a, b, device): string   -- deux actions sœurs (« Flèches gauche / droite »)
--   InputController.GetKeyImage(name): string?           -- icône du bouton de manette (guide de prise en main)
-- À vérifier en Studio (docs/TechnicalArchitecture.md §7) : liaisons souris (MouseLeftButton, MouseWheel),
-- composition Up/Down pour Direction1D, InputBinding.UIButton, priorité de nos contextes face aux contrôles
-- du personnage.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local InputActions = require(Shared:WaitForChild("Config"):WaitForChild("InputActions"))
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))
local Strings = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Strings"))

export type Device = "Gamepad" | "KeyboardMouse" | "Touch"

local InputController = {}

InputController.DeviceChanged = Signal.new() :: Signal.Signal<Device>

local actions: { [string]: InputAction } = {}
local actionTypes: { [string]: string } = {}
local contexts: { [string]: InputContext } = {}
local states: { [string]: any } = {}
-- Liaisons réellement créées, par action : pour les aides affichées (une liaison refusée n'est pas montrée).
local createdBindings: { [string]: { InputActions.BindingSpec } } = {}
local device: Device = "KeyboardMouse"

-- Noms affichés des boutons de manette (PS5 d'abord, D6) et de quelques touches spéciales.
local GAMEPAD_LABELS: { [string]: string } = {
	ButtonA = "Croix",
	ButtonB = "Rond",
	ButtonX = "Carré",
	ButtonY = "Triangle",
	ButtonL1 = "L1",
	ButtonR1 = "R1",
	ButtonL2 = "L2",
	ButtonR2 = "R2",
	ButtonL3 = "L3",
	ButtonR3 = "R3", -- phase 3 : Customize (nuancier)
	ButtonSelect = "pavé tactile", -- DEC-179 : Carte
	DPadLeft = Strings.KeyNames.DPadLeft,
	DPadRight = Strings.KeyNames.DPadRight,
	DPadUp = Strings.KeyNames.DPadUp,
	DPadDown = Strings.KeyNames.DPadDown,
	Thumbstick1 = "stick gauche",
	Thumbstick2 = "stick droit",
}
local KEY_LABELS: { [string]: string } = {
	MouseLeftButton = "Clic gauche",
	MouseWheel = "Molette",
	Return = "Entrée",
	Delete = "Suppr",
	Backspace = "Retour arrière",
	LeftShift = "Maj", -- DEC-061 : sprint
	Left = Strings.KeyNames.Left,
	Right = Strings.KeyNames.Right,
	Up = Strings.KeyNames.Up,
	Down = Strings.KeyNames.Down,
}
-- Deux touches sœurs affichées en un seul nom (« Flèches gauche / droite » plutôt que deux noms longs).
local PAIR_LABELS: { [string]: string } = {
	["Left|Right"] = Strings.KeyNames.LeftRight,
	["DPadLeft|DPadRight"] = Strings.KeyNames.DPadLeftRight,
}

local function resolveKeyCode(name: string?): Enum.KeyCode?
	if name == nil then
		return nil
	end
	local ok, value = pcall(function(): any
		return (Enum.KeyCode :: any)[name]
	end)
	if ok and typeof(value) == "EnumItem" then
		return value :: Enum.KeyCode
	end
	return nil
end

-- Crée une liaison ; false (et avertissement) si une touche est inconnue ou une propriété refusée.
local function createBinding(action: InputAction, spec: InputActions.BindingSpec, index: number): boolean
	local ok, err = pcall(function()
		local binding = Instance.new("InputBinding")
		binding.Name = `{action.Name}_{index}`
		if spec.key ~= nil then
			local keyCode = resolveKeyCode(spec.key)
			if keyCode == nil then
				error(`touche inconnue {spec.key}`)
			end
			binding.KeyCode = keyCode
		else
			-- Composition (Direction1D : Up/Down ; Direction2D : Up/Down/Left/Right). `any` : propriétés
			-- affectées par nom (liste fermée ci-dessous).
			for _, field in { "up", "down", "left", "right" } do
				local keyName = (spec :: any)[field]
				if keyName ~= nil then
					local keyCode = resolveKeyCode(keyName)
					if keyCode == nil then
						error(`touche inconnue {keyName}`)
					end
					local property = string.upper(string.sub(field, 1, 1)) .. string.sub(field, 2)
					local untyped: any = binding
					untyped[property] = keyCode
				end
			end
		end
		binding.Parent = action
	end)
	if not ok then
		warn(`[Input] Liaison {action.Name} #{index} ({spec.device}) non créée : {err}`)
	end
	return ok
end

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
		local kept: { InputActions.BindingSpec } = {}
		for index, bindingSpec in actionSpec.bindings do
			if createBinding(action, bindingSpec, index) then
				table.insert(kept, bindingSpec)
			end
		end
		createdBindings[actionSpec.name] = kept
		actionTypes[actionSpec.name] = actionSpec.type
		action.Parent = context
		created[actionSpec.name] = action
	end
	context.Parent = parent
	contexts[spec.name] = context
	for name, action in created do
		actions[name] = action
		-- État mis en cache à chaque changement (lecture sans appel moteur à chaque image).
		action.StateChanged:Connect(function(value: any)
			states[name] = value
		end)
	end
end

-- ===== Appareil préféré =====

local function readDevice(): Device
	-- UserInputService.PreferredInput (récent) ; repli : dernier type d'entrée.
	local ok, preferred = pcall(function(): any
		return (UserInputService :: any).PreferredInput
	end)
	if ok and typeof(preferred) == "EnumItem" then
		local name = (preferred :: EnumItem).Name
		if name == "Gamepad" then
			return "Gamepad"
		elseif name == "Touch" then
			return "Touch"
		end
		return "KeyboardMouse"
	end
	local last = UserInputService:GetLastInputType()
	if string.sub(last.Name, 1, 7) == "Gamepad" then
		return "Gamepad"
	elseif last == Enum.UserInputType.Touch then
		return "Touch"
	end
	return "KeyboardMouse"
end

local function refreshDevice()
	local current = readDevice()
	if current ~= device then
		device = current
		InputController.DeviceChanged:Fire(current)
	end
end

-- ===== API =====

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
	device = readDevice()
end

function InputController.Start()
	pcall(function()
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshDevice)
	end)
	UserInputService.LastInputTypeChanged:Connect(refreshDevice)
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

function InputController.IsContextEnabled(name: InputActions.ContextName): boolean
	local context = contexts[name]
	return context ~= nil and context.Enabled == true
end

-- État courant d'une action (valeur neutre si jamais reçue : false, 0 ou Vector2.zero).
function InputController.GetState(name: InputActions.ActionName): any
	local value = states[name]
	if value ~= nil then
		return value
	end
	local kind = actionTypes[name]
	if kind == "Direction2D" then
		return Vector2.zero
	elseif kind == "Direction1D" then
		return 0
	end
	return false
end

-- Oublie l'état mis en cache (à la sortie d'un contexte : une touche relâchée pendant que le contexte était
-- désactivé ne doit pas rester « enfoncée »).
function InputController.ResetStates(names: { InputActions.ActionName })
	for _, name in names do
		states[name] = nil
	end
end

-- Lie un bouton d'interface (tactile) à une action, via InputBinding.UIButton. false si refusé.
function InputController.BindUIButton(name: InputActions.ActionName, button: GuiButton): boolean
	local action = actions[name]
	if action == nil then
		return false
	end
	local ok, err = pcall(function()
		local binding = Instance.new("InputBinding")
		binding.Name = `{name}_UI_{button.Name}`
		(binding :: any).UIButton = button
		binding.Parent = action
	end)
	if not ok then
		warn(`[Input] Bouton tactile {button.Name} non lié à {name} : {err}`)
	end
	return ok
end

-- Liaisons posées en cours de jeu sur une action (2026-12-13, SpotlightController : touches du bouton présenté) :
-- remplace les liaisons « Run » précédentes de l'action par `keyNames` (noms de Enum.KeyCode ; un nom inconnu est
-- ignoré) ; liste vide = toutes retirées. Les liaisons de Config/InputActions ne sont jamais touchées.
local runtimeBindings: { [string]: { InputBinding } } = {}

function InputController.SetRuntimeKeys(name: InputActions.ActionName, keyNames: { string })
	for _, binding in runtimeBindings[name] or {} do
		binding:Destroy()
	end
	runtimeBindings[name] = nil
	local action = actions[name]
	if action == nil or #keyNames == 0 then
		return
	end
	local created: { InputBinding } = {}
	for index, keyName in keyNames do
		local keyCode = resolveKeyCode(keyName)
		if keyCode ~= nil then
			local binding = Instance.new("InputBinding")
			binding.Name = `{name}_Run_{index}`
			binding.KeyCode = keyCode
			binding.Parent = action
			table.insert(created, binding)
		end
	end
	runtimeBindings[name] = created
end

function InputController.GetDevice(): Device
	return device
end

local function keyLabel(name: string): string
	local special = KEY_LABELS[name]
	if special then
		return special
	end
	local keyCode = resolveKeyCode(name)
	if keyCode then
		local ok, text = pcall(function(): string
			return UserInputService:GetStringForKeyCode(keyCode)
		end)
		if ok and typeof(text) == "string" and text ~= "" then
			return string.upper(text)
		end
	end
	return name
end

-- Icône du premier bouton de manette lié à une action (UserInputService:GetImageForKeyCode : glyphe PS5 ou Xbox
-- selon la manette branchée). nil si aucune liaison manette simple ou si le moteur ne fournit pas d'image.
function InputController.GetKeyImage(name: InputActions.ActionName): string?
	local bindings = createdBindings[name]
	if bindings == nil then
		return nil
	end
	for _, spec in bindings do
		local keyCode = if spec.device == "Gamepad" then resolveKeyCode(spec.key) else nil
		if keyCode then
			local ok, image = pcall(function(): string
				return UserInputService:GetImageForKeyCode(keyCode)
			end)
			if ok and typeof(image) == "string" and image ~= "" then
				return image
			end
			return nil
		end
	end
	return nil
end

-- Touches liées à une action pour un appareil, en texte (« Croix », « Clic gauche / Entrée », « R / F »).
function InputController.GetLabel(name: InputActions.ActionName, forDevice: Device): string
	local bindings = createdBindings[name]
	if bindings == nil then
		return "?"
	end
	local wanted = if forDevice == "Gamepad" then "Gamepad" else "KeyboardMouse"
	local parts: { string } = {}
	for _, spec in bindings do
		if spec.device == wanted then
			local function label(keyName: string): string
				return if wanted == "Gamepad" then GAMEPAD_LABELS[keyName] or keyName else keyLabel(keyName)
			end
			if spec.key then
				table.insert(parts, label(spec.key))
			else
				local composite: { string } = {}
				for _, field in { "up", "left", "down", "right" } do
					local keyName = (spec :: any)[field]
					if keyName then
						table.insert(composite, label(keyName))
					end
				end
				table.insert(parts, table.concat(composite, if #composite == 4 then "" else "/"))
			end
		end
	end
	return if #parts > 0 then table.concat(parts, " / ") else "?"
end

-- Touche simple d'une action pour un appareil, si elle en a exactement une (sinon nil).
local function singleKey(name: InputActions.ActionName, wanted: string): string?
	local found: string? = nil
	for _, spec in createdBindings[name] or {} do
		if spec.device == wanted then
			if found ~= nil or spec.key == nil then
				return nil
			end
			found = spec.key
		end
	end
	return found
end

-- Deux actions sœurs (SelectPrev / SelectNext) : un seul nom si leurs touches forment une paire connue
-- (« Flèches gauche / droite », « Croix dir. gauche / droite »), sinon « A/B ».
function InputController.GetPairLabel(
	first: InputActions.ActionName,
	second: InputActions.ActionName,
	forDevice: Device
): string
	local wanted = if forDevice == "Gamepad" then "Gamepad" else "KeyboardMouse"
	local a, b = singleKey(first, wanted), singleKey(second, wanted)
	local pair = if a and b then PAIR_LABELS[`{a}|{b}`] else nil
	if pair then
		return pair
	end
	return `{InputController.GetLabel(first, forDevice)}/{InputController.GetLabel(second, forDevice)}`
end

return InputController
