--!strict
-- CounterService : guichet d'Émile (comptoir, tapis de service, panneau d'accueil) dans la vallée du joueur, attributs du comptoir et encaissement À LA MAIN (Remote CounterServe) (refonte B2, DEC-042, DEC-046). Propriétaire : lead-luau-developer.
--
-- Garanties (docs/TechnicalArchitecture.md §8 novodecies ; skill roblox-security-review) :
-- - Le guichet et le panneau d'accueil sont des INSTALLATIONS FIXES (Config/ValleyTemplate.Spots), pas des objets de
--   station : greybox serveur (repli, en attendant les modèles de l'Art), identifiants RÉSERVÉS
--   (UpgradeRules.FixtureIds) portés par l'attribut BuildingId pour la Remote StepBuy.
-- - CounterServe(post) : seul le poste "Tickets" a un comptoir au prototype ; vallée OCCUPÉE par le joueur ;
--   personnage sur le tapis de service (distance SERVEUR <= MAT_REACH) ; un client dans la file (sinon AUCUNE
--   réponse, aucun son) ; prix calculé par le serveur (VisitorService.ServeTicket, × Fête), crédit "Customer" ;
--   XP ClientManual ; compteur onboarding.servedByHand (PadService). Cadence : seau de Net (≈ 0,25 s).
-- - Attributs du comptoir (ClientContract.CounterAttributes) écrits seulement s'ils changent (1 fois par seconde).
-- - DEC-056, lot V1 : le panneau d'accueil suit sa version d'apparence (ligne "Look" de la clé "WelcomeSign", achetée
--   sur une plaque, LookService) : version 1 = greybox, version 2 ou 3 = modèle de l'Art (LookRules.FixtureAssets,
--   repli sur la version d'en dessous, puis greybox). Refait quand la version change (UpgradeService.StepsChanged).
-- - DEC-057 : Léa (employée du poste "Tickets") est montrée derrière le comptoir quand elle est embauchée ET que sa
--   version d'apparence (clé "StaffTickets") a un modèle de l'Art (Config/Characters : version 3 = MET_Char_Lea_A ;
--   Utilities/CharacterLooks.StaffFigure). Versions 1 et 2 : aucun figurant (il n'en existait pas avant). Modèle
--   ancré, sans collision ni rayon, Station/StaffFigure_Tickets, SANS attribut Post (ce n'est pas un comptoir).
--   Revu à l'embauche (CrewChanged), à l'achat (StepsChanged) et à chaque rafraîchissement (1 fois par seconde).
--
-- API publique (serveur) :
--   CounterService.GetModel(player): Model?
-- Remote : CounterServe.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local BuildingModels = require(Shared.Utilities.BuildingModels)
local CharacterLooks = require(Shared.Utilities.CharacterLooks)
local Characters = require(Shared.Config.Characters)
local ClientContract = require(Shared.Types.ClientContract)
local CrewRules = require(Shared.Utilities.CrewRules)
local LookRules = require(Shared.Utilities.LookRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local RefonteRequests = require(Shared.Utilities.RefonteRequests)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)

local CrewService = require(script.Parent.CrewService)
local PadService = require(script.Parent.PadService)
local ProgressService = require(script.Parent.ProgressService)
local UpgradeService = require(script.Parent.UpgradeService)
local ValleyService = require(script.Parent.ValleyService)
local VisitorService = require(script.Parent.VisitorService)

local CATTR = ClientContract.CounterAttributes
local BATTR = ClientContract.BuildingAttributes
local MAT_REACH = World.MetersToStuds(4) -- distance du personnage au centre du tapis (studs, plan local)
local SIGN_KEY = "WelcomeSign"
-- Panneaux vierges des modèles de l'Art (fiches assets/models/signage/*_FICHE.md) : texte écrit par le jeu.
local SIGN_BOARDS = {
	{ part = "MET_Sign_Welcome_A_Sign_WoodLight", text = "Bienvenue", facing = Vector3.new(0, 0, -1) },
	{ part = "MET_Sign_Welcome_A_Look2_Sign_WoodLight", text = "Bienvenue", facing = Vector3.new(0, 0, -1) },
}

local STAFF_POST = "Tickets"
local STAFF_KEY = "StaffTickets" -- cible Looks de Léa (Config/EconomyProgression)

-- `lea` : figurant de Léa posé (nil : aucun) ; `leaPath` : modèle de l'Art qu'il copie.
type Built = { index: number, counter: Model, sign: Model, lea: Model?, leaPath: string? }

local CounterService = {}

local built: { [Player]: Built } = {}

local function studs(spot: ValleyTemplate.Spot): Vector2
	return Vector2.new(World.MetersToStuds(spot.x), World.MetersToStuds(spot.z))
end

local function box(parent: Instance, name: string, at: Vector3, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.WoodPlanks
	part.CFrame = CFrame.new(at + Vector3.new(0, size.Y / 2, 0))
	part.Parent = parent
	return part
end

-- Version d'apparence du panneau d'accueil (1 = greybox) : valeur du SERVEUR (profil).
local function signVersion(player: Player): number
	local lines = UpgradeService.GetLines(player, SIGN_KEY)
	return if lines then LookRules.Version({ [SIGN_KEY] = lines }, SIGN_KEY) else 1
end

-- Modèle de l'Art du panneau à cette version (repli sur la version d'en dessous), nil : greybox.
local function signAsset(version: number): Model?
	local byVersion = LookRules.FixtureAssets[SIGN_KEY]
	if byVersion == nil then
		return nil
	end
	for wanted = version, 2, -1 do
		local paths = byVersion[wanted]
		local model = if paths then BuildingModels.CreateFromAsset(SIGN_KEY, paths, SIGN_BOARDS) else nil
		if model then
			return model
		end
	end
	return nil
end

-- Greybox (repli) : comptoir + tapis, ou panneau (modèle de l'Art à sa version, DEC-056). Rien si le terrain n'est
-- pas trouvé sous l'emplacement.
local function makeModel(player: Player, index: number, name: string, spot: ValleyTemplate.Spot, id: number): Model?
	local folder = ValleyService.GetStationFolder(index)
	local ground = ValleyService.ToWorld(index, studs(spot))
	if folder == nil or ground == nil then
		return nil
	end
	local s = World.StudsPerMeter
	local version = if name == SIGN_KEY then signVersion(player) else 1
	local origin = ValleyService.GetOriginCFrame(index)
	local art = if version >= 2 and origin then signAsset(version) else nil
	local model = art or Instance.new("Model")
	model.Name = name
	if art and origin then
		art:PivotTo(BuildGeometry.ObjectCFrame(origin, studs(spot), spot.rot, ground.Y))
		local board = art:FindFirstChild("MET_Sign_Welcome_A_Look2_Sign_WoodLight", true)
			or art:FindFirstChild("MET_Sign_Welcome_A_Sign_WoodLight", true)
		if board and board:IsA("BasePart") then
			art.PrimaryPart = board
		end
	elseif name == SIGN_KEY then
		box(model, "Post", ground, Vector3.new(0.6, 3, 0.6) * s, Color3.fromRGB(110, 80, 55))
		local board = box(
			model,
			"Board",
			ground + Vector3.new(0, 2 * s, 0),
			Vector3.new(3, 1.4, 0.3) * s,
			Color3.fromRGB(196, 160, 110)
		)
		model.PrimaryPart = board
	else
		local desk = box(model, "Desk", ground, Vector3.new(3, 1.1, 1) * s, Color3.fromRGB(150, 105, 70))
		model.PrimaryPart = desk
		local matGround = ValleyService.ToWorld(index, studs(ValleyTemplate.Spots.CounterMat))
		if matGround then
			local mat = box(model, "Mat", matGround, Vector3.new(1.6, 0.05, 1.2) * s, Color3.fromRGB(70, 110, 160))
			mat.CanCollide = false
		end
		model:SetAttribute(CATTR.Post, "Tickets")
		local mat = studs(ValleyTemplate.Spots.CounterMat)
		model:SetAttribute(CATTR.MatX, mat.X)
		model:SetAttribute(CATTR.MatZ, mat.Y)
	end
	if name == SIGN_KEY then
		model:SetAttribute(BATTR.LookVersion, version)
	end
	model:SetAttribute(BATTR.BuildingId, id)
	model:SetAttribute(CATTR.OwnerUserId, player.UserId)
	model:SetAttribute(BATTR.Steps, UpgradeRules.StepsAttribute(UpgradeService.GetLines(player, name)))
	model.Parent = folder
	return model
end

-- ===== Léa au guichet (DEC-057) =====

-- Modèle de l'Art à montrer pour Léa (nil : aucun figurant) : valeurs du SERVEUR (profil, équipe).
local function leaPathOf(player: Player): string?
	local crew = CrewService.GetCrew(player)
	local hired = crew ~= nil and CrewRules.IsHired(crew[STAFF_POST])
	local lines = UpgradeService.GetLines(player, STAFF_KEY)
	local bought = if lines then LookRules.Version({ [STAFF_KEY] = lines }, STAFF_KEY) else 1
	return CharacterLooks.StaffFigure(STAFF_POST, bought, hired, BuildingModels.HasAsset)
end

-- Copie ancrée, sans collision ni rayon, posée derrière le comptoir (Config/Characters.StaffPlaces), face aux clients.
local function makeLea(index: number, path: string): Model?
	local place = Characters.StaffPlaces[STAFF_POST]
	local anchor = if place then ValleyTemplate.Spots[place.anchor] else nil
	local asset = BuildingModels.FindAsset(path)
	local folder = ValleyService.GetStationFolder(index)
	local origin = ValleyService.GetOriginCFrame(index)
	if place == nil or anchor == nil or asset == nil or not asset:IsA("Model") or folder == nil or origin == nil then
		return nil
	end
	local offset = BuildGeometry.Rotate(place.offset, BuildGeometry.YawOf(anchor.rot)) * World.StudsPerMeter
	local at = studs(anchor) + offset
	local ground = ValleyService.ToWorld(index, at)
	if ground == nil then
		return nil
	end
	local model = (asset :: Model):Clone()
	model.Name = `StaffFigure_{STAFF_POST}`
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
		end
	end
	-- Pivot au sol entre les pieds, LookVector = face (fiche npc_lea) : GetPivot / PivotTo seulement.
	model:PivotTo(BuildGeometry.ObjectCFrame(origin, at, anchor.rot + place.rot, ground.Y))
	model.Parent = folder
	return model
end

-- Pose, change ou retire Léa selon l'embauche et la version (rien si rien n'a changé ; un échec de pose n'est
-- signalé qu'une fois, retenté au prochain changement ou à la prochaine reconstruction du guichet).
local function updateLea(player: Player, state: Built)
	local path = leaPathOf(player)
	if path == state.leaPath then
		return
	end
	if state.lea then
		state.lea:Destroy()
		state.lea = nil
	end
	state.leaPath = path
	if path then
		state.lea = makeLea(state.index, path)
		if state.lea == nil then
			warn(`[Counter] Léa non posée (joueur {player.UserId}, {path})`)
		end
	end
end

local function destroy(player: Player)
	local state = built[player]
	built[player] = nil
	if state then
		state.counter:Destroy()
		state.sign:Destroy()
		if state.lea then
			state.lea:Destroy()
		end
	end
end

local function build(player: Player, index: number)
	destroy(player)
	local ids = UpgradeRules.FixtureIds
	local counter = makeModel(player, index, "Counter", ValleyTemplate.Spots.Counter, ids.Counter)
	local sign = makeModel(player, index, "WelcomeSign", ValleyTemplate.Spots.WelcomeSign, ids.WelcomeSign)
	if counter and sign then
		counter.Name = "Counter_Tickets"
		local state: Built = { index = index, counter = counter, sign = sign, lea = nil, leaPath = nil }
		built[player] = state
		updateLea(player, state)
	else
		warn(`[Counter] Terrain introuvable sous le guichet (joueur {player.UserId}, vallée {index})`)
		if counter then
			counter:Destroy()
		end
		if sign then
			sign:Destroy()
		end
	end
end

function CounterService.GetModel(player: Player): Model?
	local state = built[player]
	return if state then state.counter else nil
end

local function setIfChanged(model: Model, name: string, value: any)
	if model:GetAttribute(name) ~= value then
		model:SetAttribute(name, value)
	end
end

local function refresh()
	local now = os.time()
	for player, state in built do
		local view = VisitorService.GetCounterView(player)
		local model = state.counter
		local queue = if view then view.queue else 0
		local wait = if view then view.frontWait else nil
		setIfChanged(model, CATTR.QueueLength, queue)
		-- FrontAt ne bouge pas tant que le même client attend (écart d'une seconde toléré).
		local frontAt = if wait then now - wait else 0
		local previous = model:GetAttribute(CATTR.FrontAt)
		if typeof(previous) ~= "number" or math.abs(previous - frontAt) > 1 then
			model:SetAttribute(CATTR.FrontAt, frontAt)
		end
		setIfChanged(model, CATTR.FrontWant, if view then view.frontWant else "")
		setIfChanged(model, CATTR.FrontPrice, if view then view.frontPrice else 0)
		setIfChanged(model, CATTR.PatienceSeconds, if view then view.patience else 0)
		setIfChanged(model, CATTR.StaffCount, if view then view.staffCount else 0)
		setIfChanged(model, CATTR.Staffed, view ~= nil and view.staffCount > 0)
		updateLea(player, state)
	end
end

local function onCounterServe(player: Player, postArg: unknown)
	local post = postArg :: string -- schéma déjà vérifié par Net (RefonteRequests)
	local state = built[player]
	if post ~= "Tickets" or state == nil or not ValleyService.IsOccupiedBy(player) then
		return
	end
	local here = ValleyService.GetCharacterLocal(player)
	if here == nil or (here - studs(ValleyTemplate.Spots.CounterMat)).Magnitude > MAT_REACH then
		return
	end
	local paid = VisitorService.ServeTicket(player)
	if paid == nil then
		return -- personne au comptoir : aucune réponse (REFONTE §6 bis)
	end
	local xp = ProgressService.AwardFixed(player, "ClientManual")
	PadService.CountServedByHand(player)
	Net.FireClient(
		Network.Names.ActionResult,
		player,
		{
			action = "CounterServe",
			ok = true,
			post = "Tickets",
			paid = paid,
			xp = xp,
		} :: ClientContract.ActionResult
	)
	refresh()
end

function CounterService.Init() end

function CounterService.Start()
	Net.OnServerEvent(Network.Names.CounterServe, RefonteRequests.Validators.CounterServe, onCounterServe)
	ValleyService.ValleyOccupied:Connect(build)
	ValleyService.ValleyReleased:Connect(function(player: Player)
		destroy(player)
	end)
	Players.PlayerRemoving:Connect(destroy)
	UpgradeService.StepsChanged:Connect(function(player: Player, key: string)
		local state = built[player]
		local model = if state == nil
			then nil
			elseif key == "Counter" then state.counter
			elseif key == "WelcomeSign" then state.sign
			else nil
		if model then
			model:SetAttribute(BATTR.Steps, UpgradeRules.StepsAttribute(UpgradeService.GetLines(player, key)))
		end
		-- DEC-056 : apparence du panneau achetée -> modèle refait à sa nouvelle version.
		if state and key == SIGN_KEY and state.sign:GetAttribute(BATTR.LookVersion) ~= signVersion(player) then
			local spot = ValleyTemplate.Spots.WelcomeSign
			local fresh = makeModel(player, state.index, SIGN_KEY, spot, UpgradeRules.FixtureIds.WelcomeSign)
			if fresh then
				state.sign:Destroy()
				state.sign = fresh
			end
		end
		-- DEC-057 : apparence de Léa achetée -> figurant refait.
		if state and key == STAFF_KEY then
			updateLea(player, state)
		end
	end)
	CrewService.CrewChanged:Connect(function(player: Player)
		local state = built[player]
		if state then
			updateLea(player, state)
		end
	end)
	for _, player in Players:GetPlayers() do
		local index = ValleyService.GetValleyIndex(player)
		if index and ValleyService.IsOccupiedBy(player) then
			build(player, index)
		end
	end
	task.spawn(function()
		while true do
			task.wait(1)
			local ok, err = pcall(refresh)
			if not ok then
				warn(`[Counter] {err}`)
			end
		end
	end)
end

return CounterService
