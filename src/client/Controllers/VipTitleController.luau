--!strict
-- VipTitleController : titre doré « VIP » au-dessus de la tête de chaque joueur qui possède le pass VIP (DEC-121), dessiné par le client de chaque joueur d'après l'attribut Player RobuxVip écrit par le serveur. Propriétaire : lead-luau-developer.
--
-- Contrat : Types/RobuxShop (« Pass VIP au lancement ») ; relecture QA B-1 (docs/reports/qa-coffres-correctifs-classements-
-- 2026-12-10.md, test TC-RS-08).
-- Règles :
-- - Source unique : l'attribut Player « RobuxVip » (true = pass possédé ; nil ou false = pas de titre), écrit par le
--   SERVEUR seulement (RobuxShopService) et répliqué à tous les clients. Aucune Remote, rien n'est envoyé au serveur :
--   le titre est un affichage local (BillboardGui créé par ce client sous la tête, jamais répliqué).
-- - Suit l'apparition et la réapparition du personnage (CharacterAdded), le changement de l'attribut, l'arrivée et le
--   départ des joueurs ; connexions coupées au départ.
-- - Relecture QA achat de coffres m-G (streaming, test TC-CB-09) : le personnage d'un AUTRE joueur peut sortir de la
--   zone de streaming puis revenir sans CharacterAdded (tête recréée, ou modèle retiré puis remis dans workspace). Le
--   titre est donc aussi recréé quand : la propriété Player.Character change, une « Head » est ajoutée au modèle,
--   le modèle revient dans workspace. Modèle sorti de workspace : reflet arrêté (aucun Tween sur un titre invisible),
--   relancé au retour. Deux connexions par personnage, remplacées à chaque nouveau modèle, coupées au départ.
-- - Texte : UI/Strings.RobuxShop.VipTitle (ui-ux) ; couleur : Config/Monetization.Vip.ChatTagColor (la même que le tag
--   du chat) ; aucune image. Charte or de l'interface : or chaud, contour brun sombre (lisible sur la neige et le ciel).
-- - Léger : un BillboardGui par joueur VIP, visible à MAX_DISTANCE studs au plus, aucune boucle par image. Reflet doré
--   lent (UIGradient, un Tween en boucle par titre) coupé par « réduire les mouvements » (CinematicController
--   .IsReducedMotion, lu à la création du titre) : le titre reste alors fixe.
--
-- - A7 (DEC-148 point 3) : titre « Habitant de la vallée » (UI/Strings.Community.ResidentTitle) pour un joueur
--   membre du groupe Roblox, d'après l'attribut Player ValleyResident écrit par le SERVEUR seulement
--   (CommunityService). Même étiquette, bleu glacier, sans reflet ; le titre VIP passe avant (un seul titre par tête).
--
-- API publique : aucune.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Monetization = require(Shared:WaitForChild("Config"):WaitForChild("Monetization"))

local Strings = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Strings"))

local CinematicController = require(script.Parent:WaitForChild("CinematicController"))

local ATTR = ClientContract.PlayerAttributes.RobuxVip
local RESIDENT_ATTR = ClientContract.PlayerAttributes.ValleyResident
local RESIDENT_COLOR = Color3.fromRGB(214, 236, 250) -- bleu glacier (A7) : distinct de l'or du VIP
local KIND_ATTR = "MET_TitleKind" -- "Vip" | "Resident" : titre à refaire quand il change
local GUI_NAME = "MET_VipTitle"
local MAX_DISTANCE = 90 -- studs : au-delà, le titre disparaît (pas de fouillis au loin)
local STUDS_OFFSET = Vector3.new(0, 2.7, 0) -- au-dessus du nom Roblox
local SIZE = UDim2.fromScale(3.2, 0.9) -- en studs (taille qui suit la distance, comme un objet du monde)
local GOLD = Monetization.Vip.ChatTagColor
local GOLD_LIGHT = GOLD:Lerp(Color3.new(1, 1, 1), 0.55)
local OUTLINE = Color3.fromRGB(58, 36, 14) -- brun sombre de la charte (contour)
local FONT = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local SHINE_SECONDS = 2.4 -- passage du reflet
local SHINE_PAUSE = 5 -- pause entre deux reflets

local VipTitleController = {}

local connections: { [Player]: { RBXScriptConnection } } = {}
-- m-G : connexions du modèle courant (ChildAdded, AncestryChanged), remplacées à chaque nouveau modèle.
local characterConnections: { [Player]: { RBXScriptConnection } } = {}
local watchedCharacter: { [Player]: Model } = {}
local shines: { [Player]: Tween } = {}

local function reducedMotion(): boolean
	local ok, reduced = pcall(CinematicController.IsReducedMotion)
	return ok and reduced == true
end

local function stopShine(player: Player)
	local tween = shines[player]
	if tween then
		tween:Cancel()
		shines[player] = nil
	end
end

local function removeTitle(player: Player)
	stopShine(player)
	local character = player.Character
	local head = if character then character:FindFirstChild("Head") else nil
	local gui = if head then head:FindFirstChild(GUI_NAME) else nil
	if gui then
		gui:Destroy()
	end
end

-- Reflet doré lent (coupé par « réduire les mouvements » : or uni).
local function startShine(player: Player, gradient: UIGradient)
	if shines[player] ~= nil then
		return
	end
	if reducedMotion() then
		gradient.Offset = Vector2.new(1, 0) -- reflet hors du texte : or uni
		return
	end
	gradient.Offset = Vector2.new(-1, 0)
	local info = TweenInfo.new(SHINE_SECONDS, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, SHINE_PAUSE)
	local tween = TweenService:Create(gradient, info, { Offset = Vector2.new(1, 0) })
	shines[player] = tween
	tween:Play()
end

local function makeTitle(player: Player, head: BasePart, kind: string)
	local gui = Instance.new("BillboardGui")
	gui.Name = GUI_NAME
	gui:SetAttribute(KIND_ATTR, kind)
	gui.Adornee = head
	gui.Size = SIZE
	gui.StudsOffset = STUDS_OFFSET
	gui.MaxDistance = MAX_DISTANCE
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.Active = false

	local label = Instance.new("TextLabel")
	label.Name = "Title"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = FONT
	label.Text = if kind == "Vip" then Strings.RobuxShop.VipTitle else Strings.Community.ResidentTitle
	label.TextColor3 = if kind == "Vip" then Color3.new(1, 1, 1) else RESIDENT_COLOR -- VIP : teinte du dégradé doré
	label.TextScaled = true
	label.Parent = gui

	local stroke = Instance.new("UIStroke")
	stroke.Color = OUTLINE
	stroke.Thickness = 2
	stroke.Transparency = 0.1
	stroke.Parent = label

	if kind ~= "Vip" then
		gui.Parent = head
		stopShine(player)
		return
	end

	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 20
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, GOLD),
		ColorSequenceKeypoint.new(0.45, GOLD),
		ColorSequenceKeypoint.new(0.5, GOLD_LIGHT),
		ColorSequenceKeypoint.new(0.55, GOLD),
		ColorSequenceKeypoint.new(1, GOLD),
	})
	gradient.Offset = Vector2.new(-1, 0)
	gradient.Parent = label

	gui.Parent = head

	stopShine(player)
	startShine(player, gradient)
end

local function refresh(player: Player)
	if player.Parent ~= Players then
		return
	end
	local kind = if player:GetAttribute(ATTR) == true
		then "Vip"
		elseif player:GetAttribute(RESIDENT_ATTR) == true then "Resident"
		else nil
	local character = player.Character
	local head = if character then character:FindFirstChild("Head") else nil
	if kind == nil or head == nil or not head:IsA("BasePart") then
		removeTitle(player)
		return
	end
	local existing = head:FindFirstChild(GUI_NAME)
	if existing ~= nil and existing:GetAttribute(KIND_ATTR) ~= kind then
		removeTitle(player)
		existing = nil
	end
	if existing == nil then
		makeTitle(player, head, kind)
		return
	end
	-- m-G : titre déjà là (modèle revenu dans workspace) : reflet relancé s'il avait été arrêté.
	local label = existing:FindFirstChild("Title")
	local gradient = if label then label:FindFirstChildOfClass("UIGradient") else nil
	if gradient ~= nil and character ~= nil and character:IsDescendantOf(workspace) then
		startShine(player, gradient)
	end
end

local function dropCharacterConnections(player: Player)
	local list = characterConnections[player]
	characterConnections[player] = nil
	watchedCharacter[player] = nil
	if list then
		for _, connection in list do
			connection:Disconnect()
		end
	end
end

-- m-G : suit le modèle courant pour le streaming (tête recréée, modèle retiré puis remis dans workspace).
local function followCharacter(player: Player, character: Model?)
	if character ~= nil and watchedCharacter[player] == character then
		return
	end
	dropCharacterConnections(player)
	if character == nil then
		return
	end
	watchedCharacter[player] = character
	characterConnections[player] = {
		character.ChildAdded:Connect(function(child: Instance)
			if child.Name == "Head" and player.Character == character then
				task.defer(refresh, player)
			end
		end),
		character.AncestryChanged:Connect(function()
			if player.Character ~= character then
				return
			end
			if character:IsDescendantOf(workspace) then
				task.defer(refresh, player)
			else
				stopShine(player)
			end
		end),
	}
end

local function onCharacter(player: Player, character: Model)
	stopShine(player)
	followCharacter(player, character)
	-- La tête peut arriver un peu après le modèle (streaming, R15) : attente bornée, sans bloquer les autres joueurs.
	task.spawn(function()
		local head = character:WaitForChild("Head", 10)
		if head ~= nil and player.Character == character then
			refresh(player)
		end
	end)
end

local function watch(player: Player)
	if connections[player] ~= nil then
		return
	end
	connections[player] = {
		player:GetAttributeChangedSignal(ATTR):Connect(function()
			refresh(player)
		end),
		player:GetAttributeChangedSignal(RESIDENT_ATTR):Connect(function()
			refresh(player)
		end),
		player.CharacterAdded:Connect(function(character: Model)
			onCharacter(player, character)
		end),
		-- m-G : Player.Character remplacé sans CharacterAdded (streaming d'un autre joueur).
		player:GetPropertyChangedSignal("Character"):Connect(function()
			local character = player.Character
			if character == nil then
				dropCharacterConnections(player)
				stopShine(player)
			elseif watchedCharacter[player] ~= character then
				onCharacter(player, character)
			end
		end),
	}
	if player.Character then
		onCharacter(player, player.Character)
	end
end

local function unwatch(player: Player)
	stopShine(player)
	dropCharacterConnections(player)
	local list = connections[player]
	connections[player] = nil
	if list then
		for _, connection in list do
			connection:Disconnect()
		end
	end
end

function VipTitleController.Init() end

function VipTitleController.Start()
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(unwatch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return VipTitleController
