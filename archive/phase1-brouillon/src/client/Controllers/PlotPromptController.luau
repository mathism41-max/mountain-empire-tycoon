--!strict
-- PlotPromptController : n'active localement que les invites d'achat de la parcelle du joueur local, et seulement si un niveau reste à acheter. Propriétaire : lead-luau-developer.
-- Confort d'affichage uniquement : le serveur (EconomyService) revalide propriétaire, distance et fonds à chaque déclenchement.
-- Compatible avec le streaming : les invites qui arrivent ou repartent sont suivies via DescendantAdded/Removing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ClientContract =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Types"):WaitForChild("ClientContract"))

local PLOTS_WAIT_TIMEOUT = 30

local PlotPromptController = {}

local localPlayer = Players.LocalPlayer
local promptConnections: { [ProximityPrompt]: RBXScriptConnection } = {}

local function isPurchasePrompt(instance: Instance): boolean
	return instance:IsA("ProximityPrompt") and instance.Name == ClientContract.PurchasePromptName
end

-- Parcelle (Model MET_Plot_<i>) contenant une invite : invite -> Part de l'élément -> Model.
local function plotOf(prompt: ProximityPrompt): Instance?
	local part = prompt.Parent
	return if part then part.Parent else nil
end

local function refresh(prompt: ProximityPrompt)
	local plot = plotOf(prompt)
	local ownerId = if plot then plot:GetAttribute(ClientContract.PlotAttributes.OwnerUserId) else nil
	local purchasable = prompt:GetAttribute(ClientContract.ElementAttributes.Purchasable) == true
	prompt.Enabled = purchasable and ownerId == localPlayer.UserId
end

local function track(prompt: ProximityPrompt)
	if promptConnections[prompt] then
		return
	end
	refresh(prompt)
	promptConnections[prompt] = prompt
		:GetAttributeChangedSignal(ClientContract.ElementAttributes.Purchasable)
		:Connect(function()
			refresh(prompt)
		end)
end

local function untrack(prompt: ProximityPrompt)
	local connection = promptConnections[prompt]
	if connection then
		connection:Disconnect()
		promptConnections[prompt] = nil
	end
end

local function refreshPlot(plot: Instance)
	for _, descendant in plot:GetDescendants() do
		if isPurchasePrompt(descendant) then
			refresh(descendant :: ProximityPrompt)
		end
	end
end

local function watchPlot(plot: Instance)
	plot:GetAttributeChangedSignal(ClientContract.PlotAttributes.OwnerUserId):Connect(function()
		refreshPlot(plot)
	end)
end

function PlotPromptController.Start()
	local folder = Workspace:WaitForChild(ClientContract.PlotsFolderName, PLOTS_WAIT_TIMEOUT)
	if folder == nil then
		warn("[PlotPromptController] Dossier des parcelles introuvable")
		return
	end
	for _, plot in folder:GetChildren() do
		watchPlot(plot)
	end
	folder.ChildAdded:Connect(watchPlot)
	for _, descendant in folder:GetDescendants() do
		if isPurchasePrompt(descendant) then
			track(descendant :: ProximityPrompt)
		end
	end
	folder.DescendantAdded:Connect(function(descendant)
		if isPurchasePrompt(descendant) then
			track(descendant :: ProximityPrompt)
		end
	end)
	folder.DescendantRemoving:Connect(function(descendant)
		if isPurchasePrompt(descendant) then
			untrack(descendant :: ProximityPrompt)
		end
	end)
end

return PlotPromptController
