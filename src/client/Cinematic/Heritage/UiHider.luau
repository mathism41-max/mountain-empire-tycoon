--!strict
-- UiHider : pendant « L'héritage d'Émile », masque toute l'interface (nos ScreenGui, étiquettes du monde dans la vallée, interface de Roblox) et met les messages en file ; seule l'indication « passer » reste, et s'efface après 3 s sans action. Tout est rendu à l'état d'avant (risque 5). Propriétaire : lead-luau-developer.
--
-- - ScreenGui / BillboardGui / SurfaceGui de PlayerGui (sauf ceux de la cinématique, liste `keep`) : ceux qui étaient
--   allumés sont éteints et notés ; un écran ajouté pendant la cinématique est éteint aussi. À la fin, seuls les écrans
--   que NOUS avons éteints et qui le sont encore sont rallumés.
-- - Étiquettes du monde (prix des plaques, bulles) : BillboardGui et SurfaceGui sous la vallée du joueur, idem.
-- - Interface de Roblox : StarterGui:GetCoreGuiEnabled pour chaque type (pcall), puis SetCoreGuiEnabled(All, false)
--   (pcall) ; rétablie type par type à la fin.
-- - Messages du jeu (UI/Notices) : une garde sur les 3 emplacements (carte, message, réplique) tant que la cinématique
--   joue ; le message ordinaire déjà à l'écran repart en file avec son temps restant (Notices.Hold) ; Poke à la fin.
-- - Indication « passer » (UI/CinematicOverlay, écran MET_CinematicV2 : SkipHint, SkipButton) : opacité réglée ici
--   (HeritageCinematicRules.HintAlpha). Proposition à l'ui-ux : une fonction CinematicOverlay.SetSkipHintAlpha.
-- - Invite flottante (UI/WorldPrompt, proposition ui-ux de la relecture QA 2) : WorldPrompt.SetSuppressed(true) au début,
--   (false) à la fin : aucune invite proposée pendant la cinématique (sous pcall : jamais bloquant).
--
-- - Appels imbriqués (2026-12-11, arène des coffres : ChestArenaController ET UI/ChestOpening masquent tous deux) :
--   l'interface de Roblox, la garde des messages et l'invite flottante sont prises au PREMIER Begin et rendues au
--   DERNIER End (compteur `depth`), quel que soit l'ordre des fins. Les écrans restent par état : chacun rallume ceux
--   qu'il a lui-même éteints.
--
-- API : UiHider.Begin(keep, worldRoot?): State ; UiHider.SetHintAlpha(alpha) ; UiHider.End(state) ;
--       UiHider.Depth(): number (masquages en cours)

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local Notices = require(script.Parent.Parent.Parent:WaitForChild("UI"):WaitForChild("Notices"))
local WorldPrompt = require(script.Parent.Parent.Parent:WaitForChild("UI"):WaitForChild("WorldPrompt"))

export type State = {
	guis: { [Instance]: boolean },
	core: { [Enum.CoreGuiType]: boolean },
	connections: { RBXScriptConnection },
	keep: { [string]: boolean },
	active: boolean,
}

local UiHider = {}

local OVERLAY_NAME = "MET_CinematicV2"
local gateActive = false
local gatesAdded = false
local depth = 0 -- masquages en cours (Begin sans End)
local savedCore: { [Enum.CoreGuiType]: boolean } = {} -- interface de Roblox d'avant le premier Begin

local function addGates()
	if gatesAdded then
		return
	end
	gatesAdded = true
	for _, slot in { "Card", "Toast", "Voice" } :: { Notices.Slot } do
		Notices.AddGate(slot, function(): boolean
			return gateActive
		end)
	end
end

local function hide(state: State, gui: Instance)
	if not state.active or not gui:IsA("LayerCollector") or state.keep[gui.Name] then
		return
	end
	if gui.Enabled then
		gui.Enabled = false
		state.guis[gui] = true
	end
end

function UiHider.Begin(keep: { string }, worldRoot: Instance?): State
	local state: State = { guis = {}, core = {}, connections = {}, keep = {}, active = true }
	depth += 1
	local first = depth == 1
	pcall(WorldPrompt.SetSuppressed, true)
	for _, name in keep do
		state.keep[name] = true
	end
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui then
		for _, child in playerGui:GetChildren() do
			hide(state, child)
		end
		table.insert(
			state.connections,
			playerGui.ChildAdded:Connect(function(child: Instance)
				task.defer(hide, state, child) -- après l'initialisation de l'écran par son module
			end)
		)
	end
	if worldRoot then
		for _, descendant in worldRoot:GetDescendants() do
			hide(state, descendant)
		end
		table.insert(
			state.connections,
			worldRoot.DescendantAdded:Connect(function(descendant: Instance)
				hide(state, descendant)
			end)
		)
	end
	if first then
		table.clear(savedCore)
		for _, coreType in Enum.CoreGuiType:GetEnumItems() do
			if coreType ~= Enum.CoreGuiType.All then
				local ok, enabled = pcall(function(): boolean
					return StarterGui:GetCoreGuiEnabled(coreType)
				end)
				if ok then
					savedCore[coreType] = enabled
				end
			end
		end
	end
	state.core = table.clone(savedCore)
	local okCore, errCore = pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
	end)
	if not okCore then
		warn(`[Heritage] interface Roblox non masquée : {errCore}`)
	end
	addGates()
	gateActive = true
	for _, slot in { "Card", "Toast", "Voice" } :: { Notices.Slot } do
		pcall(Notices.Hold, slot)
	end
	return state
end

-- Opacité de l'indication « passer » (texte, fond de cuir, liseré, bouton tactile).
local baseBackground: { [Instance]: number } = {}

function UiHider.SetHintAlpha(alpha: number)
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local overlay = if playerGui then playerGui:FindFirstChild(OVERLAY_NAME) else nil
	if overlay == nil then
		return
	end
	local transparency = 1 - math.clamp(alpha, 0, 1)
	for _, name in { "SkipHint", "SkipButton" } do
		local item = overlay:FindFirstChild(name)
		if item and item:IsA("GuiObject") then
			if baseBackground[item] == nil then
				baseBackground[item] = item.BackgroundTransparency
			end
			local base = baseBackground[item]
			item.BackgroundTransparency = base + (1 - base) * transparency
			if item:IsA("TextLabel") or item:IsA("TextButton") then
				(item :: any).TextTransparency = transparency
			end
			local stroke = item:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Transparency = transparency
			end
			if item:IsA("GuiButton") then
				item.Active = alpha > 0.05
			end
		end
	end
end

function UiHider.End(state: State)
	if not state.active then
		return
	end
	state.active = false
	depth = math.max(0, depth - 1)
	local last = depth == 0
	if last then
		pcall(WorldPrompt.SetSuppressed, false)
	end
	UiHider.SetHintAlpha(1)
	for _, connection in state.connections do
		connection:Disconnect()
	end
	table.clear(state.connections)
	for gui in state.guis do
		pcall(function()
			if gui.Parent and (gui :: any).Enabled == false then
				(gui :: any).Enabled = true
			end
		end)
	end
	table.clear(state.guis)
	if not last then
		return -- un autre masquage est encore en cours : Roblox, messages et invite restent coupés
	end
	for coreType, enabled in savedCore do
		pcall(function()
			StarterGui:SetCoreGuiEnabled(coreType, enabled)
		end)
	end
	table.clear(savedCore)
	gateActive = false
	pcall(Notices.Poke)
end

function UiHider.Depth(): number
	return depth
end

return UiHider
