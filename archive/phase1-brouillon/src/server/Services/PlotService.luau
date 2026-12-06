--!strict
-- PlotService : 6 parcelles générées dans Workspace, attribution/libération, apparition, blocs provisoires des éléments hérités. Propriétaire : lead-luau-developer.
--
-- Spec : docs/design/PHASE1_SPEC.md §1. Aucun modèle 3D final : chaque élément est une Part provisoire
-- "MET_Element_<id>" colorée selon son niveau, avec un ProximityPrompt "PurchasePrompt".
-- Les achats ne sont PAS décidés ici : PlotService émet ElementPromptTriggered et EconomyService valide.
--
-- API publique :
--   PlotService.ElementPromptTriggered : Signal<(Player, number plotIndex, string elementId)>
--   PlotService.GetPlotIndex(player): number?
--   PlotService.GetOwner(plotIndex): Player?
--   PlotService.IsNearElement(player, plotIndex, elementId): boolean
--   PlotService.SetElementLevel(player, elementId, level)   -- met à jour l'aspect et l'invite

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Economy = require(Shared.Config.Economy)
local EconomyMath = require(Shared.Utilities.EconomyMath)
local Format = require(Shared.Utilities.Format)
local Signal = require(Shared.Utilities.Signal)

local PlayerDataService = require(script.Parent.PlayerDataService)

type PlotState = ClientContract.PlotState

type Plot = {
	index: number,
	model: Model,
	origin: CFrame,
	spawnCFrame: CFrame,
	elements: { [string]: BasePart },
	prompts: { [string]: ProximityPrompt },
	signLabel: TextLabel,
	owner: Player?,
	state: PlotState,
}

-- Disposition provisoire d'un élément, relative au centre de la parcelle (entrée côté -Z).
type ElementLayout = { offset: Vector3, size: Vector3 }

local PLOT_COUNT = 6 -- H1 : 6 parcelles, 6 joueurs max (Max Players à régler à 6 dans les paramètres du jeu)
local PLOT_SIZE = 200 -- studs (carré)
local PLOT_SPACING = 220 -- distance entre centres (20 studs d'allée)
local PLOT_COLUMNS = 3
local GROUND_THICKNESS = 4
local SPAWN_OFFSET = Vector3.new(0, 4, -72)
local PROMPT_DISTANCE = 14
local PROMPT_HOLD_SECONDS = 0.4 -- empêche le double déclenchement involontaire
local NEAR_TOLERANCE = 10 -- marge (studs) de la vérification serveur de distance

local ELEMENT_LAYOUT: { [string]: ElementLayout } = {
	ticketBooth = { offset = Vector3.new(0, 0, -55), size = Vector3.new(12, 10, 8) },
	snackBar = { offset = Vector3.new(-45, 0, -5), size = Vector3.new(16, 11, 12) },
	rentalShop = { offset = Vector3.new(45, 0, -5), size = Vector3.new(16, 10, 14) },
	surfaceLift = { offset = Vector3.new(0, 0, 55), size = Vector3.new(8, 26, 8) },
	parkingLot = { offset = Vector3.new(-55, 0, -70), size = Vector3.new(36, 1, 24) },
	entranceSign = { offset = Vector3.new(30, 0, -92), size = Vector3.new(14, 7, 1) },
}

-- Couleurs provisoires par niveau : 0 abandonné, 1 remis en état, 2 rénové.
local LEVEL_COLORS = {
	[0] = Color3.fromRGB(96, 86, 78),
	[1] = Color3.fromRGB(176, 134, 88),
	[2] = Color3.fromRGB(196, 72, 58),
}
local LEVEL_MATERIALS = {
	[0] = Enum.Material.Slate,
	[1] = Enum.Material.WoodPlanks,
	[2] = Enum.Material.SmoothPlastic,
}
local LEVEL_ACTIONS = {
	[1] = "Remettre en état",
	[2] = "Rénover",
}

local PlotService = {}

PlotService.ElementPromptTriggered = Signal.new() :: Signal.Signal<Player, number, string>

local plots: { Plot } = {}
local plotByPlayer: { [Player]: Plot } = {}
local connectionsByPlayer: { [Player]: { RBXScriptConnection } } = {}

local function setPlotState(plot: Plot, state: PlotState)
	plot.state = state
	plot.model:SetAttribute(ClientContract.PlotAttributes.State, state)
end

-- Applique l'aspect et le texte d'invite d'un élément pour un niveau donné.
local function applyElementLevel(plot: Plot, elementId: string, level: number)
	local part = plot.elements[elementId]
	local prompt = plot.prompts[elementId]
	local element = Economy.Elements[elementId]
	if part == nil or prompt == nil or element == nil then
		return
	end
	local maxLevel = EconomyMath.MaxLevel(Economy, elementId)
	local clamped = math.clamp(level, 0, maxLevel)
	-- Le panneau (un seul niveau) passe directement à l'aspect « rénové ».
	local visual = if maxLevel == 1 and clamped == 1 then 2 else clamped
	part.Color = LEVEL_COLORS[visual] or LEVEL_COLORS[0]
	part.Material = LEVEL_MATERIALS[visual] or LEVEL_MATERIALS[0]
	part:SetAttribute(ClientContract.ElementAttributes.Level, clamped)

	local cost = EconomyMath.NextLevelCost(Economy, elementId, clamped)
	part:SetAttribute(ClientContract.ElementAttributes.NextCost, cost or -1)
	prompt:SetAttribute(ClientContract.ElementAttributes.Purchasable, cost ~= nil)
	prompt.ObjectText = element.DisplayName
	-- Enabled n'est jamais modifié par le serveur : le client (PlotPromptController) l'ajuste localement selon
	-- Purchasable et le propriétaire. Le serveur revalide de toute façon chaque déclenchement.
	if cost then
		local action = if maxLevel == 1 then LEVEL_ACTIONS[1] else LEVEL_ACTIONS[clamped + 1] or LEVEL_ACTIONS[1]
		prompt.ActionText = `{action} — {Format.Euros(cost)}`
	else
		prompt.ActionText = "Niveau maximal"
	end

	if elementId == "entranceSign" then
		local ownerName = plot.model:GetAttribute(ClientContract.PlotAttributes.OwnerName)
		plot.signLabel.Text = if clamped >= 1
				and typeof(ownerName) == "string"
				and ownerName ~= ""
			then ownerName
			else "· · ·"
	end
end

local function resetPlot(plot: Plot)
	plot.owner = nil
	plot.model:SetAttribute(ClientContract.PlotAttributes.OwnerUserId, 0)
	plot.model:SetAttribute(ClientContract.PlotAttributes.OwnerName, "")
	for _, elementId in Economy.ElementOrder do
		applyElementLevel(plot, elementId, 0)
	end
	setPlotState(plot, "Free")
end

local function createPart(name: string, size: Vector3, cframe: CFrame, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function buildPlot(index: number, folder: Folder): Plot
	local column = (index - 1) % PLOT_COLUMNS
	local row = (index - 1) // PLOT_COLUMNS
	local origin = CFrame.new((column - (PLOT_COLUMNS - 1) / 2) * PLOT_SPACING, 0, row * PLOT_SPACING)

	local model = Instance.new("Model")
	model.Name = `{ClientContract.PlotNamePrefix}{index}`
	model:SetAttribute(ClientContract.PlotAttributes.PlotIndex, index)

	local ground = createPart(
		"Ground",
		Vector3.new(PLOT_SIZE, GROUND_THICKNESS, PLOT_SIZE),
		origin * CFrame.new(0, -GROUND_THICKNESS / 2, 0),
		model
	)
	ground.Material = Enum.Material.Snow
	ground.Color = Color3.fromRGB(236, 241, 246)
	model.PrimaryPart = ground

	local elements: { [string]: BasePart } = {}
	local prompts: { [string]: ProximityPrompt } = {}
	for _, elementId in Economy.ElementOrder do
		local layout = ELEMENT_LAYOUT[elementId] or { offset = Vector3.zero, size = Vector3.new(8, 8, 8) }
		local part = createPart(
			`{ClientContract.ElementNamePrefix}{elementId}`,
			layout.size,
			origin * CFrame.new(layout.offset + Vector3.new(0, layout.size.Y / 2, 0)),
			model
		)
		part:SetAttribute(ClientContract.ElementAttributes.ElementId, elementId)
		part:SetAttribute(ClientContract.ElementAttributes.MaxLevel, EconomyMath.MaxLevel(Economy, elementId))

		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = ClientContract.PurchasePromptName
		prompt.MaxActivationDistance = PROMPT_DISTANCE
		prompt.HoldDuration = PROMPT_HOLD_SECONDS
		prompt.RequiresLineOfSight = false
		prompt.Parent = part
		prompt.Triggered:Connect(function(player: Player)
			PlotService.ElementPromptTriggered:Fire(player, index, elementId)
		end)

		elements[elementId] = part
		prompts[elementId] = prompt
	end

	-- Texte du panneau d'entrée (affiche le nom du propriétaire une fois réparé).
	local signGui = Instance.new("SurfaceGui")
	signGui.Name = "SignText"
	signGui.Face = Enum.NormalId.Front
	signGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	signGui.PixelsPerStud = 40
	local signLabel = Instance.new("TextLabel")
	signLabel.Size = UDim2.fromScale(1, 1)
	signLabel.BackgroundTransparency = 1
	signLabel.TextScaled = true
	signLabel.Font = Enum.Font.GothamBold
	signLabel.TextColor3 = Color3.fromRGB(250, 246, 238)
	signLabel.Text = "· · ·"
	signLabel.Parent = signGui
	signGui.Parent = elements.entranceSign

	model.Parent = folder

	local plot: Plot = {
		index = index,
		model = model,
		origin = origin,
		spawnCFrame = origin * CFrame.new(SPAWN_OFFSET) * CFrame.Angles(0, math.pi, 0), -- regard vers +Z
		elements = elements,
		prompts = prompts,
		signLabel = signLabel,
		owner = nil,
		state = "Free",
	}
	resetPlot(plot)
	return plot
end

local function teleportToPlot(player: Player, character: Model)
	local plot = plotByPlayer[player]
	if plot == nil then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if root and plotByPlayer[player] == plot then
		-- Face à l'intérieur de la parcelle (+Z), devant le guichet.
		character:PivotTo(plot.spawnCFrame)
	end
end

local function onCharacterAdded(player: Player, character: Model)
	task.spawn(teleportToPlot, player, character)
	local humanoid = character:WaitForChild("Humanoid", 5) :: Humanoid?
	if humanoid then
		humanoid.Died:Once(function()
			task.delay(Players.RespawnTime, function()
				if plotByPlayer[player] and player.Parent == Players and player.Character == character then
					player:LoadCharacter()
				end
			end)
		end)
	end
end

local function assignPlot(player: Player): Plot?
	local existing = plotByPlayer[player]
	if existing then
		return existing
	end
	if player.Parent ~= Players then
		return nil
	end
	local free: Plot? = nil
	for _, plot in plots do
		if plot.state == "Free" then
			free = plot
			break
		end
	end
	if free == nil then
		player:Kick("Ce serveur est complet. Rejoins un autre serveur.")
		return nil
	end
	free.owner = player
	free.model:SetAttribute(ClientContract.PlotAttributes.OwnerUserId, player.UserId)
	free.model:SetAttribute(ClientContract.PlotAttributes.OwnerName, player.DisplayName)
	setPlotState(free, "Reserved")
	plotByPlayer[player] = free
	player:SetAttribute(ClientContract.PlayerAttributes.PlotIndex, free.index)

	connectionsByPlayer[player] = {
		player.CharacterAdded:Connect(function(character)
			onCharacterAdded(player, character)
		end),
	}
	return free
end

local function onPlayerAdded(player: Player)
	assignPlot(player)
end

-- Données chargées : reconstruire la station selon l'état sauvegardé, puis faire apparaître le joueur.
local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	-- L'ordre PlayerAdded / ProfileLoaded n'est pas garanti (chargement sans yield en mode mémoire) :
	-- l'attribution est faite ici si elle n'a pas encore eu lieu.
	local plot = assignPlot(player)
	if plot == nil then
		return
	end
	local levels = profile.Data.stations.heritage.elements
	for _, elementId in Economy.ElementOrder do
		applyElementLevel(plot, elementId, levels[elementId] or 0)
	end
	setPlotState(plot, "Occupied")
	player:LoadCharacter()
end

local function onPlayerRemoving(player: Player)
	local connections = connectionsByPlayer[player]
	if connections then
		for _, connection in connections do
			connection:Disconnect()
		end
		connectionsByPlayer[player] = nil
	end
	local plot = plotByPlayer[player]
	plotByPlayer[player] = nil
	if plot then
		-- La sauvegarde (PlayerDataService) utilise les données, pas la parcelle : nettoyage immédiat.
		resetPlot(plot)
	end
end

-- ===== API publique =====

function PlotService.GetPlotIndex(player: Player): number?
	local plot = plotByPlayer[player]
	return if plot then plot.index else nil
end

function PlotService.GetOwner(plotIndex: number): Player?
	local plot = plots[plotIndex]
	return if plot then plot.owner else nil
end

-- Vérification serveur de distance (le client peut déclencher un prompt sans être à portée).
function PlotService.IsNearElement(player: Player, plotIndex: number, elementId: string): boolean
	local plot = plots[plotIndex]
	local part = if plot then plot.elements[elementId] else nil
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if part == nil or root == nil then
		return false
	end
	-- Distance au point le plus proche de la boîte de la Part (les grandes Parts restent atteignables).
	local localPos = part.CFrame:PointToObjectSpace(root.Position)
	local half = part.Size / 2
	local clamped = Vector3.new(
		math.clamp(localPos.X, -half.X, half.X),
		math.clamp(localPos.Y, -half.Y, half.Y),
		math.clamp(localPos.Z, -half.Z, half.Z)
	)
	return (localPos - clamped).Magnitude <= PROMPT_DISTANCE + NEAR_TOLERANCE
end

-- Met à jour l'aspect d'un élément de la parcelle du joueur (appelé par EconomyService après un achat).
function PlotService.SetElementLevel(player: Player, elementId: string, level: number)
	local plot = plotByPlayer[player]
	if plot then
		applyElementLevel(plot, elementId, level)
	end
end

-- ===== Cycle de vie =====

function PlotService.Init()
	-- Apparition contrôlée par le serveur : après chargement des données, puis à chaque mort.
	Players.CharacterAutoLoads = false

	local existing = Workspace:FindFirstChild(ClientContract.PlotsFolderName)
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = ClientContract.PlotsFolderName
	-- Socle neutre sous les allées (0,5 stud sous les parcelles) : une chute entre deux parcelles n'est pas mortelle.
	local rows = math.ceil(PLOT_COUNT / PLOT_COLUMNS)
	local base = createPart(
		"Base",
		Vector3.new(PLOT_COLUMNS * PLOT_SPACING + 40, GROUND_THICKNESS, rows * PLOT_SPACING + 40),
		CFrame.new(0, -0.5 - GROUND_THICKNESS / 2, (rows - 1) * PLOT_SPACING / 2),
		folder
	)
	base.Material = Enum.Material.Snow
	base.Color = Color3.fromRGB(222, 230, 238)
	for index = 1, PLOT_COUNT do
		plots[index] = buildPlot(index, folder)
	end
	folder.Parent = Workspace
end

function PlotService.Start()
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
		-- Profil déjà chargé avant ce Start (rare : ordre des threads Start) : reconstruire maintenant.
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
	end
end

return PlotService
