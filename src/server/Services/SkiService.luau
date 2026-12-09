--!strict
-- SkiService : skis d'Émile du joueur côté serveur : possession (mission 2.3 réussie), mode accepté (chaussés, à l'épaule, à pied), plafond de vitesse lu sous les pieds par le serveur, skis visibles sur le personnage (DEC-089 point 3, DEC-090). Propriétaire : lead-luau-developer.
--
-- Garanties (docs/TechnicalArchitecture.md §8 ; skill roblox-security-review) :
-- - Possession DÉRIVÉE du profil (SkiRules.Owns) : mission Config/Movement.Skis.GrantMission ("Ch02M3") dans
--   profile.Data.story.done (lu seulement ; StoryService reste le seul écrivain de l'histoire). Aucun champ de
--   sauvegarde nouveau (budget DEC-065 : 0 octet ; la possession survit à toute reconnexion avec la mission). Don de
--   debug (GrantForDebug, Studio seulement) : en mémoire, perdu à la déconnexion.
-- - Don EN JEU : StoryService.MissionCompleted(player, "Ch02M3") -> attribut SkisOwned = true puis Remote SkisGift
--   (scène du chapitre 2, SkiController). Au chargement (rattrapage silencieux de StoryService) : relu toutes les
--   OwnershipCheckSeconds s, attribut seulement (pas de scène).
-- - SkisWear(mode) : INTENTION seulement (SkiRules.IsValidWearRequest : une chaîne "Foot" | "Skis" | "Carry" ; seau
--   6 / 4 par s de Types/Network ; rejet silencieux compté par Net). Sans possession -> "Foot". Le mode accepté est
--   publié (attribut SkisMode) et transmis à MovementService.SetSkis avec le plafond du sol.
-- - Plafond (vitesse maximale sur skis) : relu par le SERVEUR toutes les ServerSampleSeconds s pour chaque joueur sur
--   skis (SkiProbe sous la HumanoidRootPart : piste verte / bleue 70, rouge / noire 80, neige hors piste 55, hors
--   neige 36 ; SkiRules.MaxSpeed). Le client ne peut pas dépasser la WalkSpeed que MovementService en tire ; le contrôle
--   de vitesse réelle de MovementService ramène un client modifié.
-- - Skis visibles par tous (SkiModels.Attach, pièces sans collision ni masse ni rayon) : sous les pieds en mode "Skis",
--   à l'épaule sinon (si possédés) ; reposés à chaque personnage.
-- - Aucun argent, aucune XP, aucune économie.
--
-- API publique (serveur) :
--   SkiService.Owns(player): boolean
--   SkiService.GetMode(player): SkiMode
--   SkiService.GrantForDebug(player, on): boolean   -- MET_Debug "Skis" (Studio seulement ; on = false retire le don ;
--                                                      on = true renvoie SkisGift à chaque appel : scène rejouée)
--   SkiService.GetDebug(player): { [string]: any }?  -- MET_Debug "SkisState" (dont wearRequests : intentions reçues)
-- Remotes : SkisWear (ToServer), SkisGift (ToClient). Attributs Player : SkisOwned, SkisMode.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Movement = require(Shared.Config.Movement)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local SkiModels = require(Shared.Utilities.SkiModels)
local SkiProbe = require(Shared.Utilities.SkiProbe)
local SkiRules = require(Shared.Utilities.SkiRules)

local MovementService = require(script.Parent.MovementService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local StoryService = require(script.Parent.StoryService)

type SkiMode = SkiRules.SkiMode

local ATTR = ClientContract.PlayerAttributes
local SKIS = Movement.Skis
local IS_STUDIO = RunService:IsStudio()

local SkiService = {}

local owned: { [Player]: boolean } = {}
local modes: { [Player]: SkiMode } = {}
local caps: { [Player]: number } = {}
local surfaces: { [Player]: string } = {} -- dernier sol lu (MET_Debug)
local debugGrants: { [Player]: boolean } = {}
-- Diagnostic (MET_Debug "SkisState") : intentions SkisWear reçues (nombre, dernière, horodatage), refus sans skis.
local requests: { [Player]: { count: number, last: SkiMode, at: number, refusedWarned: boolean } } = {}

local function computeOwned(player: Player): boolean
	local profile = PlayerDataService.GetProfile(player)
	local done = if profile then profile.Data.story.done else nil
	return SkiRules.Owns(done, debugGrants[player])
end

local function wornMode(player: Player): ("Skis" | "Carry")?
	if not owned[player] then
		return nil
	end
	return if modes[player] == "Skis" then "Skis" else "Carry"
end

local function refreshModel(player: Player)
	local character = player.Character
	if character == nil then
		return
	end
	local ok, err = pcall(SkiModels.Attach, character, wornMode(player), ReplicatedStorage)
	if not ok then
		warn(`[Skis] Modèle porté : {err}`)
	end
end

local function publish(player: Player)
	local isOwned = owned[player] == true
	local mode = modes[player] or "Foot"
	if player:GetAttribute(ATTR.SkisOwned) ~= isOwned then
		player:SetAttribute(ATTR.SkisOwned, isOwned)
	end
	if player:GetAttribute(ATTR.SkisMode) ~= mode then
		player:SetAttribute(ATTR.SkisMode, mode)
	end
end

local function others(): { Instance }
	local list: { Instance } = {}
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(list, other.Character)
		end
	end
	return list
end

-- Plafond du sol sous le personnage (lu par le serveur). Sans personnage : le plat.
local function sampleCap(player: Player, exclude: { Instance }): number
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if root == nil or not root:IsA("BasePart") or humanoid == nil then
		return SKIS.FlatSpeed
	end
	local probe = SkiProbe.Read(root, humanoid, exclude)
	if probe.normal == nil then
		-- En l'air (bosse, saut) : on garde le plafond précédent.
		return caps[player] or SKIS.FlatSpeed
	end
	local surface = SkiRules.Surface(probe.hit)
	surfaces[player] = if surface.difficulty then surface.difficulty elseif surface.snow then "OffPiste" else "NoSnow"
	return SkiRules.MaxSpeed(surface)
end

local function setMode(player: Player, mode: SkiMode)
	if not owned[player] then
		mode = "Foot"
	end
	local changed = modes[player] ~= mode
	modes[player] = mode
	if mode == "Skis" then
		caps[player] = sampleCap(player, others())
	end
	publish(player)
	MovementService.SetSkis(player, mode, caps[player] or SKIS.FlatSpeed)
	if changed then
		refreshModel(player)
	end
end

local function setOwned(player: Player, value: boolean)
	if owned[player] == value then
		return
	end
	owned[player] = value
	if not value then
		setMode(player, "Foot")
	end
	publish(player)
	refreshModel(player)
end

local function onMissionCompleted(player: Player, missionId: string)
	if missionId ~= SKIS.GrantMission or owned[player] then
		return
	end
	setOwned(player, true)
	Net.FireClient(Network.Names.SkisGift, player)
end

local function onWear(player: Player, modeArg: unknown)
	-- Schéma déjà vérifié par Net (SkiRules.IsValidWearRequest) ; relu ici sans conversion de type.
	local mode: SkiMode = if modeArg == "Skis" then "Skis" elseif modeArg == "Carry" then "Carry" else "Foot"
	local record = requests[player] or { count = 0, last = mode, at = 0, refusedWarned = false }
	record.count += 1
	record.last = mode
	record.at = os.clock()
	requests[player] = record
	if mode ~= "Foot" and not owned[player] and not record.refusedWarned then
		record.refusedWarned = true
		warn(`[Skis] {player.Name} demande "{mode}" sans posséder les skis : refusé (à pied)`)
	end
	setMode(player, mode)
end

-- Relit le plafond des joueurs sur skis ; une écriture seulement s'il change.
local function sampleAll()
	local exclude: { Instance }? = nil
	for player, mode in modes do
		if mode ~= "Skis" or player.Parent ~= Players then
			continue
		end
		exclude = exclude or others()
		local cap = sampleCap(player, exclude :: { Instance })
		if caps[player] ~= cap then
			caps[player] = cap
			MovementService.SetSkis(player, "Skis", cap)
		end
	end
end

local function checkOwnership()
	for _, player in Players:GetPlayers() do
		if PlayerDataService.GetProfile(player) ~= nil then
			setOwned(player, computeOwned(player))
		end
	end
end

-- ===== API publique =====

function SkiService.Owns(player: Player): boolean
	return owned[player] == true
end

function SkiService.GetMode(player: Player): SkiMode
	return modes[player] or "Foot"
end

function SkiService.GrantForDebug(player: Player, on: boolean): boolean
	if not IS_STUDIO then
		return false
	end
	debugGrants[player] = if on then true else nil
	setOwned(player, computeOwned(player))
	if on and owned[player] then
		-- Rejoue la scène du chapitre 2 à chaque appel (même si les skis étaient déjà à lui : tests répétés).
		Net.FireClient(Network.Names.SkisGift, player)
		print(`[Skis] don de debug à {player.Name} : SkisGift envoyé`)
	end
	return true
end

function SkiService.GetDebug(player: Player): { [string]: any }?
	if player.Parent ~= Players then
		return nil
	end
	local record = requests[player]
	return {
		owned = owned[player] == true,
		debugGrant = debugGrants[player] == true,
		wearRequests = if record then record.count else 0, -- 0 : le client n'a jamais rien envoyé
		lastWearRequest = if record then record.last else nil,
		lastWearAgo = if record then os.clock() - record.at else nil,
		mode = modes[player] or "Foot",
		cap = caps[player],
		surface = surfaces[player],
		movementMode = MovementService.GetSkiMode(player),
		attributeOwned = player:GetAttribute(ATTR.SkisOwned),
		attributeMode = player:GetAttribute(ATTR.SkisMode),
	}
end

function SkiService.Init() end

function SkiService.Start()
	Net.OnServerEvent(Network.Names.SkisWear, SkiRules.IsValidWearRequest, onWear)
	StoryService.MissionCompleted:Connect(function(player: Player, missionId: string, _record)
		onMissionCompleted(player, missionId)
	end)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player, _profile)
		-- Après les écouteurs de StoryService (rattrapage silencieux) : relu au pas suivant.
		task.defer(function()
			if player.Parent == Players then
				setOwned(player, computeOwned(player))
			end
		end)
	end)
	local function watch(player: Player)
		publish(player)
		player.CharacterAdded:Connect(function(character: Model)
			-- Nouveau personnage : à pied jusqu'à la prochaine intention du client ; skis à l'épaule s'ils sont à lui.
			modes[player] = "Foot"
			publish(player)
			MovementService.SetSkis(player, "Foot", SKIS.FlatSpeed)
			task.spawn(function()
				local root = character:WaitForChild("HumanoidRootPart", 10)
				if root and player.Character == character then
					refreshModel(player)
				end
			end)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		owned[player] = nil
		modes[player] = nil
		caps[player] = nil
		surfaces[player] = nil
		debugGrants[player] = nil
		requests[player] = nil
	end)
	task.spawn(function()
		local sinceOwnership = 0
		while true do
			local dt = task.wait(SKIS.ServerSampleSeconds)
			local ok, err = pcall(sampleAll)
			if not ok then
				warn(`[Skis] Plafond : {err}`)
			end
			sinceOwnership += dt
			if sinceOwnership >= SKIS.OwnershipCheckSeconds then
				sinceOwnership = 0
				local okOwned, errOwned = pcall(checkOwnership)
				if not okOwned then
					warn(`[Skis] Possession : {errOwned}`)
				end
			end
		end
	end)
end

return SkiService
