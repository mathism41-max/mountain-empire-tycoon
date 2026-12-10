--!strict
-- WorldLabels : pendant l'arène des coffres (DEC-133), cache les étiquettes du monde dessinées par-dessus tout (BillboardGui et SurfaceGui AlwaysOnTop du Workspace : prix des plaques, bulles des guichets, flèches du guide, médaille de réparation…) puis les rend à la fin. Propriétaire : ui-ux.
-- Pourquoi : Cinematic/Heritage/UiHider (Lead) éteint les écrans de PlayerGui, mais l'arène ne lui passe aucune racine
-- du monde ; les étiquettes AlwaysOnTop restaient donc visibles dans la grotte (constat du Play du 2026-12-10 soir).
-- Règle pure : ChestOpeningRules.HideWorldLabel (tests/unit/QaSoirUi.spec). Appelé par UI/ChestOpening (hideWorld /
-- endScene).
--
-- Règles :
-- - Seulement les étiquettes du Workspace allumées ET AlwaysOnTop, hors du modèle de l'arène (ArenaRootName). Celles de
--   PlayerGui (Adornee dans le monde) sont déjà éteintes par UiHider.
-- - Une étiquette créée pendant la scène est cachée aussi ; une étiquette qu'un module rallume pendant la scène est
--   recoupée (garde sur Enabled, comparée à la valeur : marche en signaux différés).
-- - Fin : seules les étiquettes que NOUS avons éteintes, encore là et encore éteintes, sont rallumées. Limite connue :
--   une étiquette que son module aurait voulu éteindre pendant la scène (sans rien écrire, elle l'était déjà) revient ;
--   les modules qui relisent leur état à chaque tick la recoupent aussitôt.
-- - Coût : un seul parcours du Workspace, sous l'écran noir de l'arène ; une connexion DescendantAdded pendant la scène.
--
-- API : WorldLabels.Hide(): State ; WorldLabels.Restore(state)

local Workspace = game:GetService("Workspace")

local ChestOpeningRules = require(script.Parent:WaitForChild("ChestOpeningRules"))

export type State = {
	active: boolean,
	hidden: { [LayerCollector]: boolean },
	connections: { RBXScriptConnection },
}

local WorldLabels = {}

local function inScene(object: Instance): boolean
	return object:FindFirstAncestor(ChestOpeningRules.ArenaRootName) ~= nil
end

local function consider(state: State, object: Instance)
	if not state.active or state.hidden[object :: any] or not object:IsA("LayerCollector") then
		return
	end
	local isLabel = object:IsA("BillboardGui") or object:IsA("SurfaceGui")
	if not isLabel then
		return
	end
	local gui = object :: LayerCollector
	local ok, alwaysOnTop = pcall(function(): boolean
		return (gui :: any).AlwaysOnTop == true
	end)
	if
		not ChestOpeningRules.HideWorldLabel({
			isLabel = isLabel,
			enabled = gui.Enabled,
			alwaysOnTop = ok and alwaysOnTop,
			inScene = inScene(gui),
		})
	then
		return
	end
	state.hidden[gui] = true
	gui.Enabled = false
	table.insert(
		state.connections,
		gui:GetPropertyChangedSignal("Enabled"):Connect(function()
			if state.active and gui.Enabled then
				gui.Enabled = false -- rallumée par son module pendant la scène : recoupée
			end
		end)
	)
end

function WorldLabels.Hide(): State
	local state: State = { active = true, hidden = {}, connections = {} }
	for _, descendant in Workspace:GetDescendants() do
		if descendant:IsA("LayerCollector") then
			consider(state, descendant)
		end
	end
	table.insert(
		state.connections,
		Workspace.DescendantAdded:Connect(function(descendant: Instance)
			if descendant:IsA("LayerCollector") then
				task.defer(consider, state, descendant) -- après le réglage de ses propriétés par son module
			end
		end)
	)
	return state
end

function WorldLabels.Restore(state: State?)
	if state == nil or not state.active then
		return
	end
	state.active = false
	for _, connection in state.connections do
		connection:Disconnect()
	end
	table.clear(state.connections)
	for gui in state.hidden do
		pcall(function()
			if gui.Parent and not gui.Enabled then
				gui.Enabled = true
			end
		end)
	end
	table.clear(state.hidden)
end

return WorldLabels
