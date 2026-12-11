--!strict
-- ValleyService : attribution des 6 vallées, apparition au Spawn, décor des vallées libres, repère local et zones constructibles. Propriétaire : lead-luau-developer.
--
-- Garanties (D1, D2, DEC-011 ; docs/TechnicalArchitecture.md §1, §2) :
-- - La carte vit dans la place (Workspace.MET_Map, outil tools/studio/BuildMountain.luau ; ancienne greybox :
--   BuildGreybox.luau), jamais dans Rojo,
--   jamais modifiée en jeu (le terrain n'est ni modifié ni sauvegardé ; le replat, la rampe du sentier et le village
--   sont dans la carte depuis le relief modelé relief-2, DEC-062 ; seule exception, sur une carte plus ancienne : le
--   replat et la rampe modelés AU DÉMARRAGE par SummitService hors du gabarit, Config/Summit.Relief.RuntimeFallback,
--   jamais sauvegardés). MET_Map absente ou sans vallée
--   valide, ou d'une autre échelle que Config/World.StudsPerMeter (attribut StudsPerMeter de MET_Map, phase 3) :
--   erreur explicite dans la sortie et chaque joueur est expulsé (pas de génération de secours).
-- - Attribution : à l'arrivée, première vallée libre (1..6) -> "Reserved" ; profil chargé -> "Occupied",
--   décor Dressing_Abandoned rangé dans ServerStorage, signal ValleyOccupied (ConstructionService reconstruit
--   la station), puis apparition au Spawn ; départ -> Station vidée, décor remis, "Free". Aucune vallée libre :
--   Kick « serveur complet ». La sauvegarde ne dépend pas de la vallée (coordonnées locales, DEC-011).
-- - Players.CharacterAutoLoads = false : le personnage n'apparaît qu'après le chargement, au Spawn de SA
--   vallée (et y réapparaît après une mort).
-- - Zones : Parts taguées World.ZoneTag sous Zones, attribut ZoneKind ; indexées une fois à l'Init en zones
--   orientées du plan local (BuildGeometry), test « point dans la zone » sans rayon.
-- - Correctif QA E3-03 c (jalon 5) : chaque zone est contrôlée (BuildGeometry.ZoneProblem : taille minimale et
--   maximale, coins dans le gabarit BoundsMin / BoundsMax de la vallée, World.DefaultBounds* à défaut) ; une
--   zone fautive est ignorée avec un avertissement. Une vallée sans au moins une zone valide de CHAQUE genre
--   (Building, Slope, Lift) est refusée : la revalidation des stations n'a jamais lieu sur une carte cassée.
-- - Hauteur : ToWorld lance un rayon vertical sur Workspace.Terrain seulement (jamais une hauteur client).
-- - Aucune Remote. Rien de sauvegardé.
--
-- API publique (serveur seulement) :
--   ValleyService.ValleyAssigned : Signal<(Player, number)>   -- vallée réservée (arrivée)
--   ValleyService.ValleyOccupied : Signal<(Player, number)>   -- profil chargé, vallée occupée
--   ValleyService.ValleyReleased : Signal<(Player, number)>   -- départ, vallée libérée
--   ValleyService.GetValleyIndex(player): number?
--   ValleyService.IsOccupiedBy(player): boolean               -- vallée occupée (profil chargé) par ce joueur
--   ValleyService.GetOwner(index): Player?
--   ValleyService.GetState(index): ValleyState?
--   ValleyService.GetOriginCFrame(index): CFrame?
--   ValleyService.ToLocal(index, world: Vector3): Vector2
--   ValleyService.ToWorld(index, p: Vector2): Vector3?        -- point du terrain, nil si aucun terrain
--   ValleyService.IsInZone(index, kind: ZoneKind, p: Vector2): boolean
--   ValleyService.GetZones(index, kind: ZoneKind): { Zone }
--   ValleyService.GetStationFolder(index): Folder?
--   ValleyService.GetSpawnCFrame(index): CFrame?
--   ValleyService.GetMapError(): string?
--   ValleyService.GetCharacterLocal(player): Vector2?          -- personnage (HumanoidRootPart) dans le plan local de
--                                                              -- SA vallée ; nil sans vallée ni personnage (E3-06)
--   ValleyService.GetValleyCount(): number
--   ValleyService.FindValleyAt(world: Vector3): number?       -- vallée dont le gabarit contient ce point (jalon 5)
--   ValleyService.FindViewValleyAt(world: Vector3): number?   -- idem + replat et rampe du grand chalet (SUM-02)
--   ValleyService.GetFreeSpawnCFrame(player): CFrame?          -- Spawn résolu (R1) de sa vallée (SUM-08)
--   ValleyService.GetSpawnLocal(index): Vector2?               -- Spawn dans le plan local (zone interdite, R1)
--   ValleyService.GetAvatarsLocal(index): { Vector2 }          -- personnages de TOUS les joueurs, plan local (R2)
--   ValleyService.SetSpawnResolver(resolver)                   -- point d'apparition libre (ConstructionService, R1)
--   ValleyService.SetSpawnOverride(override)                   -- point d'apparition choisi (SummitService : « Sommet »)
--   ValleyService.SetArrivalPlate(provider)                    -- 1er lancement : apparition près de la 1re plaque (PadService)
--   ValleyService.SetValleyAttribute(index, name, value)       -- attribut répliqué du Model de la vallée (QuarterService)
--   ValleyService.ApplyLayout()                                -- nouveau début (lot 1) : Spawn des 6 vallées recalés sur
--                                                                 Utilities/NewStartLayout (MET_Debug « NewStart »)
--
-- Critère 19c (risques QA R1, R2, 2026-12-06) : attribut de vallée SpawnLocal (Vector2) pour l'aperçu client ;
-- à chaque apparition (arrivée, mort, Reset), le résolveur enregistré (ConstructionService) peut proposer un
-- point libre si un bâtiment sauvegardé avant la zone interdite recouvre le Spawn. Sans résolveur, ou s'il
-- échoue : Spawn. Aucun bâtiment n'est déplacé ni supprimé.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local ClientContract = require(Shared.Types.ClientContract)
local Signal = require(Shared.Utilities.Signal)
local SilhouetteRules = require(Shared.Utilities.SilhouetteRules)
local SpawnView = require(Shared.Utilities.SpawnView)
local StartKit = require(Shared.Config.StartKit)
local StartKitRules = require(Shared.Utilities.StartKitRules)
local Station = require(Shared.Types.Station)
local World = require(Shared.Config.World)

local NewStartLayout = require(Shared.Utilities.NewStartLayout)

local MovementService = require(script.Parent.MovementService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local TeleportStream = require(script.Parent.TeleportStream)

type Zone = BuildGeometry.Zone
type ZoneKind = Station.ZoneKind
type ValleyState = ClientContract.ValleyState

type Valley = {
	index: number,
	model: Model,
	originCFrame: CFrame,
	spawn: BasePart,
	spawnLift: number, -- hauteur locale de la pièce Spawn posée par BuildMountain (gardée quand le Spawn bouge)
	spawnRotation: CFrame, -- orientation locale d'origine de la pièce Spawn (drapeau éteint)
	station: Folder,
	dressing: Instance?,
	zones: { [string]: { Zone } },
	boundsMin: Vector2,
	boundsMax: Vector2,
	state: ValleyState,
	owner: Player?,
}

type PlayerState = {
	index: number,
	connections: { RBXScriptConnection },
}

-- (joueur, vallée, Spawn local) -> point local où faire apparaître le personnage (nil = le Spawn).
export type SpawnResolver = (Player, number, Vector2) -> Vector2?
-- (joueur, vallée) -> CFrame monde où faire apparaître le personnage (nil = règle normale : Spawn, puis résolveur R1).
export type SpawnOverride = (Player, number) -> CFrame?
-- (joueur, vallée) -> plaque à rejoindre en premier (point du plan local, studs) au PREMIER lancement (ouverture pas
-- encore vue) ; nil = règle normale. Play du 2026-12-10 : 232 studs de neige vide jusqu'à la 1re plaque.
export type ArrivalPlate = (Player, number) -> Vector2?

local KICK_FULL = "Ce serveur est complet (6 stations au plus). Rejoins un autre serveur."
local KICK_NO_MAP = "La carte du jeu est absente de ce serveur. Réessaie dans un instant."

local ZONE_KINDS: { [string]: boolean } = table.freeze({ Building = true, Slope = true, Lift = true })

local VATTR = ClientContract.ValleyAttributes
local PATTR = ClientContract.PlayerAttributes
local ZATTR = ClientContract.ZoneAttributes

local ValleyService = {}

ValleyService.ValleyAssigned = Signal.new() :: Signal.Signal<Player, number>
ValleyService.ValleyOccupied = Signal.new() :: Signal.Signal<Player, number>
ValleyService.ValleyReleased = Signal.new() :: Signal.Signal<Player, number>

local valleys: { [number]: Valley } = {}
local players: { [Player]: PlayerState } = {}
local mapError: string? = nil
local dressingStore: Folder? = nil
local raycastParams = RaycastParams.new()
local spawnResolver: SpawnResolver? = nil
local spawnOverride: SpawnOverride? = nil
local arrivalPlate: ArrivalPlate? = nil
-- Hauteur de la racine du personnage au-dessus du sol d'un point d'apparition de repli (pieds au sol, sans chute).
local FALLBACK_SPAWN_LIFT = 5
-- SUM-02 : zones du sommet (replat, rampe) vues comme appartenant à leur vallée ; 40 studs de marge (chalet, belvédère).
local VIEW_SUMMIT_MARGIN = 40
-- Par vallée (relief-3 : planchers propres à chaque vallée ; seuls les rectangles à plat servent ici).
local SUMMIT_VIEW_ZONES: { [number]: { SilhouetteRules.Zone } } = {}
for index = 1, World.ValleyCount do
	SUMMIT_VIEW_ZONES[index] = SilhouetteRules.LocalZones(World.StudsPerMeter, VIEW_SUMMIT_MARGIN, index)
end

-- ===== Indexation de la carte =====

local function indexZones(valley: Valley, zonesContainer: Instance)
	for _, descendant in zonesContainer:GetDescendants() do
		if not descendant:IsA("BasePart") then
			continue
		end
		local kind = descendant:GetAttribute(ZATTR.ZoneKind)
		if typeof(kind) ~= "string" or not ZONE_KINDS[kind] then
			warn(`[Valley] Zone ignorée {descendant:GetFullName()} : attribut ZoneKind absent ou invalide`)
			continue
		end
		if not CollectionService:HasTag(descendant, World.ZoneTag) then
			warn(`[Valley] Zone {descendant:GetFullName()} sans le tag {World.ZoneTag} (indexée quand même)`)
		end
		local declared = descendant:GetAttribute(ZATTR.ValleyIndex)
		if declared ~= nil and declared ~= valley.index then
			warn(`[Valley] Zone {descendant:GetFullName()} déclarée pour la vallée {declared}, ignorée`)
			continue
		end
		local zone = BuildGeometry.ZoneFromPart(valley.originCFrame, descendant.CFrame, descendant.Size)
		local problem = BuildGeometry.ZoneProblem(zone, valley.boundsMin, valley.boundsMax)
		if problem then
			warn(`[Valley] Zone {descendant:GetFullName()} ignorée : {problem}`)
			continue
		end
		table.insert(valley.zones[kind], table.freeze(zone))
	end
end

-- Pièce Spawn au point du gabarit (Utilities/NewStartLayout : Config/ValleyTemplate.Spawn drapeau éteint, apparition
-- du nouveau début sinon), même hauteur locale ; regard : celui de la carte, ou celui du nouveau début (vers l'arche).
local function placeSpawn(valley: Valley)
	local spawnLocal = NewStartLayout.Spawn() * World.StudsPerMeter
	local look = NewStartLayout.SpawnLook()
	local rotation = valley.spawnRotation
	if look then
		rotation = CFrame.lookAt(Vector3.zero, Vector3.new(look.X, 0, look.Y)).Rotation
	end
	valley.spawn.CFrame = valley.originCFrame * (CFrame.new(spawnLocal.X, valley.spawnLift, spawnLocal.Y) * rotation)
end

-- Lit une vallée ; renvoie nil et la raison si elle est incomplète.
local function readValley(index: number, container: Instance): (Valley?, string?)
	local model = container:FindFirstChild(World.ValleyPrefix .. index)
	if model == nil or not model:IsA("Model") then
		return nil, `{World.ValleyPrefix}{index} absente (Model attendu)`
	end
	local origin = model:FindFirstChild(World.OriginName)
	local spawn = model:FindFirstChild(World.SpawnName)
	local station = model:FindFirstChild(World.StationName)
	local zonesContainer = model:FindFirstChild(World.ZonesName)
	if origin == nil or not origin:IsA("BasePart") then
		return nil, `{model.Name}.{World.OriginName} absente (Part attendue)`
	end
	if spawn == nil or not spawn:IsA("BasePart") then
		return nil, `{model.Name}.{World.SpawnName} absente (Part attendue)`
	end
	-- DEC-053 : le point d'apparition suit le GABARIT (Config/ValleyTemplate.Spawn, 12,6 m de la 1re plaque) sans
	-- reconstruire la carte : la pièce Spawn posée par tools/studio/BuildMountain est recalée (même hauteur locale et
	-- même orientation qu'avant). Tout le reste lit cette pièce (apparition, disque libre, cinématiques).
	-- Nouveau début (lot 1) : place et regard de Utilities/NewStartLayout (inchangés drapeau éteint), voir placeSpawn.
	local before = origin.CFrame:ToObjectSpace(spawn.CFrame)
	if station == nil or not station:IsA("Folder") then
		return nil, `{model.Name}.{World.StationName} absent (Folder attendu)`
	end
	if zonesContainer == nil then
		return nil, `{model.Name}.{World.ZonesName} absent`
	end
	local boundsMin, boundsMax = model:GetAttribute(VATTR.BoundsMin), model:GetAttribute(VATTR.BoundsMax)
	local minPlane, maxPlane = World.DefaultBoundsMin, World.DefaultBoundsMax
	if typeof(boundsMin) == "Vector3" and typeof(boundsMax) == "Vector3" then
		minPlane = Vector2.new(math.min(boundsMin.X, boundsMax.X), math.min(boundsMin.Z, boundsMax.Z))
		maxPlane = Vector2.new(math.max(boundsMin.X, boundsMax.X), math.max(boundsMin.Z, boundsMax.Z))
	else
		warn(`[Valley] {model.Name} sans attributs BoundsMin / BoundsMax : gabarit par défaut`)
	end
	local valley: Valley = {
		index = index,
		model = model,
		originCFrame = origin.CFrame,
		spawn = spawn,
		spawnLift = before.Position.Y,
		spawnRotation = before.Rotation,
		station = station,
		dressing = model:FindFirstChild(World.DressingName),
		zones = { Building = {}, Slope = {}, Lift = {} },
		boundsMin = minPlane,
		boundsMax = maxPlane,
		state = "Free",
		owner = nil,
	}
	indexZones(valley, zonesContainer)
	placeSpawn(valley)
	for kind in ZONE_KINDS do
		if #valley.zones[kind] == 0 then
			return nil, `{model.Name} : aucune zone "{kind}" valide`
		end
	end
	return valley, nil
end

local function publishValley(valley: Valley)
	local model = valley.model
	local owner = valley.owner
	model:SetAttribute(VATTR.ValleyIndex, valley.index)
	model:SetAttribute(VATTR.State, valley.state)
	model:SetAttribute(VATTR.OwnerUserId, if owner then owner.UserId else 0)
	model:SetAttribute(VATTR.OwnerName, if owner then owner.DisplayName else "")
	model:SetAttribute(VATTR.OriginCFrame, valley.originCFrame)
	model:SetAttribute(VATTR.SpawnLocal, BuildGeometry.ToLocal(valley.originCFrame, valley.spawn.Position))
end

-- ===== Attribution =====

local function ensureAssigned(player: Player): number?
	local existing = players[player]
	if existing then
		return existing.index
	end
	if mapError ~= nil then
		return nil
	end
	for index = 1, World.ValleyCount do
		local valley = valleys[index]
		if valley and valley.state == "Free" then
			valley.state = "Reserved"
			valley.owner = player
			players[player] = { index = index, connections = {} }
			publishValley(valley)
			player:SetAttribute(PATTR.ValleyIndex, index)
			ValleyService.ValleyAssigned:Fire(player, index)
			return index
		end
	end
	return nil
end

-- 2026-12-09 (écran noir au démarrage, apparition « Cabane ») : regard choisi pour que la caméra, posée derrière
-- l'avatar, ne soit dans aucune pièce qui collisionne (SpawnView). Position inchangée ; aucun bâtiment déplacé.
local function clearView(character: Model, cframe: CFrame): CFrame
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { character }
	rayParams.RespectCanCollide = true
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { character }
	overlap.RespectCanCollide = true
	local look, tries = SpawnView.Choose(cframe.Position, cframe.LookVector, function(head: Vector3, camera: Vector3)
		return Workspace:Raycast(head, camera - head, rayParams) == nil
			and #Workspace:GetPartBoundsInRadius(camera, 0.5, overlap) == 0
	end)
	if look == nil then
		warn(`[Valley] Apparition : aucun regard ne dégage la caméra autour de {cframe.Position}`)
		return cframe
	end
	if tries > 1 then
		print(`[Valley] Apparition : regard tourné ({tries - 1} essai(s)) pour dégager la caméra`)
	end
	return CFrame.lookAt(cframe.Position, cframe.Position + look)
end

local function placeCharacter(player: Player, character: Model)
	local state = players[player]
	if state == nil then
		return
	end
	local valley = valleys[state.index]
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if valley == nil or root == nil or players[player] ~= state then
		return
	end
	-- Premier lancement : à Config/StartKit.ArrivalSpawnStuds de la 1re plaque, tourné vers elle (PadService).
	-- Nouveau début (lot 1) : pas de placement près de la 1re plaque ; apparition du plan (20 ; -98), face à l'arche.
	local arrival = if NewStartLayout.IsOn() then nil else arrivalPlate
	if arrival then
		local ok, plate = pcall(arrival, player, state.index)
		if not ok then
			warn(`[Valley] Plaque du premier lancement non calculée pour {player.UserId} : {plate}`)
		elseif typeof(plate) == "Vector2" then
			local spawnLocal = BuildGeometry.ToLocal(valley.originCFrame, valley.spawn.Position)
			local point = StartKitRules.ArrivalSpawnPoint(plate, spawnLocal, StartKit.ArrivalSpawnStuds)
			local ground = if point then ValleyService.ToWorld(state.index, point) else nil
			local plateGround = ValleyService.ToWorld(state.index, plate)
			if ground and plateGround then
				local look = Vector3.new(plateGround.X - ground.X, 0, plateGround.Z - ground.Z)
				local at = ground + Vector3.new(0, FALLBACK_SPAWN_LIFT, 0)
				local cframe = if look.Magnitude > 1e-3 then CFrame.lookAt(at, at + look.Unit) else CFrame.new(at)
				local gap = math.floor(look.Magnitude + 0.5)
				print(`[Valley] {player.UserId} : premier lancement, apparition à {gap} studs de la 1re plaque`)
				character:PivotTo(clearView(character, cframe))
				MovementService.NoteTeleport(player) -- SEC-01 : déplacement du serveur annoncé au contrôle de vitesse (sinon : saut non annoncé, retour forcé).
				return
			end
		end
	end
	-- Point d'apparition choisi par le joueur (grand chalet : « Sommet »), contrôlé par le service qui l'enregistre.
	local override = spawnOverride
	if override then
		local ok, chosen = pcall(override, player, state.index)
		if not ok then
			warn(`[Valley] Point d'apparition choisi non calculé pour {player.UserId} : {chosen}`)
		elseif typeof(chosen) == "CFrame" then
			-- Audit C-04 (2026-12-11) : point choisi loin du front de neige (« Sommet » du grand chalet) : décor de
			-- l'arrivée demandé au moteur en même temps que le déplacement, SANS l'attendre (l'arrivée du client,
			-- CinematicController, suppose le personnage posé 0,3 s après son apparition ; voile au 1er chargement).
			local from = if root:IsA("BasePart") then root.Position else nil
			TeleportStream.Begin(player, chosen.Position, from)
			character:PivotTo(clearView(character, chosen))
			MovementService.NoteTeleport(player) -- SEC-01 : déplacement du serveur annoncé au contrôle de vitesse (sinon : saut non annoncé, retour forcé).
			return
		end
	end
	local spawn = ValleyService.GetFreeSpawnCFrame(player) or (valley.spawn.CFrame + Vector3.new(0, 4, 0))
	character:PivotTo(clearView(character, spawn))
	MovementService.NoteTeleport(player) -- SEC-01 : déplacement du serveur annoncé au contrôle de vitesse (sinon : saut non annoncé, retour forcé).
end

-- Point d'apparition du front de neige de la vallée du joueur, RÉSOLU (R1 : un bâtiment sauvegardé avant la zone
-- interdite peut recouvrir le Spawn -> point libre le plus proche, par le résolveur de ConstructionService). Sert à
-- l'apparition et au trajet « Redescendre » du grand chalet (SUM-08). nil sans vallée.
function ValleyService.GetFreeSpawnCFrame(player: Player): CFrame?
	local state = players[player]
	local valley = if state then valleys[state.index] else nil
	if state == nil or valley == nil then
		return nil
	end
	local spawnCFrame = valley.spawn.CFrame + Vector3.new(0, 4, 0)
	local resolver = spawnResolver
	if resolver then
		local spawnLocal = BuildGeometry.ToLocal(valley.originCFrame, valley.spawn.Position)
		local ok, result = pcall(resolver, player, state.index, spawnLocal)
		if not ok then
			warn(`[Valley] Point d'apparition libre non calculé pour {player.UserId} : {result}`)
		elseif typeof(result) == "Vector2" and (result - spawnLocal).Magnitude > 0.25 then
			local ground = ValleyService.ToWorld(state.index, result)
			if ground then
				spawnCFrame = CFrame.new(ground + Vector3.new(0, FALLBACK_SPAWN_LIFT, 0)) * valley.spawn.CFrame.Rotation
				print(
					`[Valley] {player.UserId} apparaît en ({result.X}, {result.Y}) : Spawn recouvert par un bâtiment`
				)
			end
		end
	end
	return spawnCFrame
end

local function loadCharacter(player: Player)
	local ok, err = pcall(function()
		player:LoadCharacter()
	end)
	if not ok then
		warn(`[Valley] LoadCharacter impossible pour {player.UserId} : {err}`)
	end
end

local function spawnPlayer(player: Player, state: PlayerState)
	table.insert(
		state.connections,
		player.CharacterAdded:Connect(function(character: Model)
			task.defer(placeCharacter, player, character)
			local humanoid = character:WaitForChild("Humanoid", 5)
			if humanoid and humanoid:IsA("Humanoid") then
				humanoid.Died:Once(function()
					task.wait(World.RespawnDelay)
					if players[player] == state and player.Parent == Players then
						loadCharacter(player)
					end
				end)
			end
		end)
	)
	task.spawn(loadCharacter, player)
end

local function onPlayerAdded(player: Player)
	if mapError ~= nil then
		warn(`[Valley] Joueur {player.UserId} expulsé : {mapError}`)
		player:Kick(KICK_NO_MAP)
		return
	end
	if ensureAssigned(player) == nil then
		player:Kick(KICK_FULL)
	end
end

local function countModels(folder: Instance): number
	local count = 0
	for _, child in folder:GetChildren() do
		if child:IsA("Model") then
			count += 1
		end
	end
	return count
end

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if PlayerDataService.GetProfile(player) ~= profile or player.Parent ~= Players then
		return
	end
	local index = ensureAssigned(player)
	if index == nil then
		return -- carte absente ou serveur complet : l'expulsion est déjà demandée par onPlayerAdded
	end
	local valley = valleys[index]
	local state = players[player]
	if valley == nil or state == nil or valley.state == "Occupied" then
		return
	end
	valley.state = "Occupied"
	publishValley(valley)
	local dressing = valley.dressing
	if dressing and dressingStore then
		dressing.Parent = dressingStore
	end
	-- Écouteurs synchrones (ConstructionService : reconstruction) AVANT l'apparition du personnage.
	ValleyService.ValleyOccupied:Fire(player, index)
	-- Arrivée (2026-12-09) : nombre de modèles de la station reconstruite, attendus par l'écran de chargement du client.
	valley.model:SetAttribute(VATTR.StationModels, countModels(valley.station))
	spawnPlayer(player, state)
end

local function onPlayerRemoving(player: Player)
	local state = players[player]
	if state == nil then
		return
	end
	players[player] = nil
	for _, connection in state.connections do
		connection:Disconnect()
	end
	local valley = valleys[state.index]
	if valley and valley.owner == player then
		valley.station:ClearAllChildren()
		if valley.dressing then
			valley.dressing.Parent = valley.model
		end
		valley.state = "Free"
		valley.owner = nil
		valley.model:SetAttribute(VATTR.StationModels, 0)
		publishValley(valley)
	end
	ValleyService.ValleyReleased:Fire(player, state.index)
end

-- ===== API publique =====

function ValleyService.GetValleyIndex(player: Player): number?
	local state = players[player]
	return if state then state.index else nil
end

function ValleyService.IsOccupiedBy(player: Player): boolean
	local state = players[player]
	if state == nil then
		return false
	end
	local valley = valleys[state.index]
	return valley ~= nil and valley.owner == player and valley.state == "Occupied"
end

function ValleyService.GetOwner(index: number): Player?
	local valley = valleys[index]
	return if valley then valley.owner else nil
end

function ValleyService.GetState(index: number): ValleyState?
	local valley = valleys[index]
	return if valley then valley.state else nil
end

function ValleyService.GetOriginCFrame(index: number): CFrame?
	local valley = valleys[index]
	return if valley then valley.originCFrame else nil
end

function ValleyService.GetSpawnCFrame(index: number): CFrame?
	local valley = valleys[index]
	return if valley then valley.spawn.CFrame else nil
end

function ValleyService.ToLocal(index: number, world: Vector3): Vector2
	local valley = valleys[index]
	assert(valley, `[Valley] Vallée {index} inconnue`)
	return BuildGeometry.ToLocal(valley.originCFrame, world)
end

-- Point du terrain sous la position locale p (rayon vertical sur Workspace.Terrain seulement), nil si rien.
function ValleyService.ToWorld(index: number, p: Vector2): Vector3?
	local valley = valleys[index]
	if valley == nil then
		return nil
	end
	local flat = BuildGeometry.ToWorldFlat(valley.originCFrame, p)
	local origin = Vector3.new(flat.X, valley.originCFrame.Y + World.RaycastHeight, flat.Z)
	local result = Workspace:Raycast(origin, Vector3.new(0, -2 * World.RaycastHeight, 0), raycastParams)
	return if result then result.Position else nil
end

function ValleyService.GetZones(index: number, kind: ZoneKind): { Zone }
	local valley = valleys[index]
	if valley == nil then
		return {}
	end
	local zones = valley.zones[kind] or {}
	-- Nouveau début (lot 1) : zones Lift élargie et ajoutée (Config/NewStart.Layout.zonePatches), en mémoire seulement
	-- (le relief ne change pas, aucune Part). Drapeau éteint : liste vide, zones de la carte seules.
	local extra = NewStartLayout.ExtraZones()
	if #extra == 0 then
		return zones
	end
	local merged = table.clone(zones)
	for _, spec in extra do
		if spec.kind == kind then
			table.insert(merged, NewStartLayout.ZoneStuds(spec, World.StudsPerMeter))
		end
	end
	return merged
end

-- Nouveau début (lot 1) : recale la pièce Spawn des vallées sur Utilities/NewStartLayout (après MET_Debug « NewStart »)
-- et republie SpawnLocal. Sans effet drapeau éteint (mêmes valeurs qu'au chargement).
function ValleyService.ApplyLayout()
	for _, valley in valleys do
		placeSpawn(valley)
		publishValley(valley)
	end
end

function ValleyService.IsInZone(index: number, kind: ZoneKind, p: Vector2): boolean
	return BuildGeometry.PointInAnyZone(ValleyService.GetZones(index, kind), p)
end

-- Point 6.6 : attribut répliqué du Model de la vallée (ClientContract.ValleyAttributes : QuarterTier, QuarterModel).
-- Nom limité à ces attributs : les autres sont posés par ce service seul.
local SETTABLE: { [string]: boolean } = { [VATTR.QuarterTier] = true, [VATTR.QuarterModel] = true }
function ValleyService.SetValleyAttribute(index: number, name: string, value: number?)
	local valley = valleys[index]
	assert(SETTABLE[name], `[Valley] attribut {name} non modifiable hors de ValleyService`)
	if valley then
		valley.model:SetAttribute(name, value)
	end
end

function ValleyService.GetStationFolder(index: number): Folder?
	local valley = valleys[index]
	return if valley then valley.station else nil
end

function ValleyService.GetMapError(): string?
	return mapError
end

-- Correctif QA E3-06 : position du personnage (HumanoidRootPart) dans le plan local de la vallée du joueur, pour
-- le contrôle de portée de la construction. nil si le joueur n'a pas de vallée ou pas de personnage.
function ValleyService.GetCharacterLocal(player: Player): Vector2?
	local state = players[player]
	local valley = if state then valleys[state.index] else nil
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if valley == nil or root == nil or not root:IsA("BasePart") then
		return nil
	end
	return BuildGeometry.ToLocal(valley.originCFrame, root.Position)
end

-- Jalon 5 : vallée dont le gabarit (plan local, sans hauteur) contient ce point du monde ; nil sinon. Sert à
-- n'envoyer l'état des visiteurs qu'au joueur qui se trouve dans la vallée concernée.
function ValleyService.FindValleyAt(world: Vector3): number?
	for index, valley in valleys do
		local p = BuildGeometry.ToLocal(valley.originCFrame, world)
		if
			p.X >= valley.boundsMin.X
			and p.X <= valley.boundsMax.X
			and p.Y >= valley.boundsMin.Y
			and p.Y <= valley.boundsMax.Y
		then
			return index
		end
	end
	return nil
end

-- SUM-02 (revue QA du 2026-12-07) : vallée REGARDÉE depuis ce point : son gabarit, ou le replat et la rampe du grand
-- chalet (hors gabarit, Utilities/SilhouetteRules.LocalZones, marge VIEW_SUMMIT_MARGIN). Sert à l'envoi de l'état des
-- visiteurs (VisitorService.replicate) ; FindValleyAt reste celle de la construction.
function ValleyService.FindViewValleyAt(world: Vector3): number?
	local index = ValleyService.FindValleyAt(world)
	if index then
		return index
	end
	for candidate, valley in valleys do
		local zones = SUMMIT_VIEW_ZONES[candidate]
		if zones and SilhouetteRules.InAnyZone(BuildGeometry.ToLocal(valley.originCFrame, world), zones) then
			return candidate
		end
	end
	return nil
end

-- R1 : Spawn de la vallée dans le plan local (zone interdite à la construction) ; nil si vallée inconnue.
function ValleyService.GetSpawnLocal(index: number): Vector2?
	local valley = valleys[index]
	return if valley then BuildGeometry.ToLocal(valley.originCFrame, valley.spawn.Position) else nil
end

-- R2 : positions (plan local de la vallée `index`) des personnages de TOUS les joueurs présents, propriétaire et
-- visiteurs : aucune pose ne doit enfermer un avatar. Les joueurs d'autres vallées sont loin dans ce plan et
-- n'interviennent jamais dans le contrôle (distance à l'emprise).
function ValleyService.GetAvatarsLocal(index: number): { Vector2 }
	local valley = valleys[index]
	local list: { Vector2 } = {}
	if valley == nil then
		return list
	end
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if root and root:IsA("BasePart") then
			table.insert(list, BuildGeometry.ToLocal(valley.originCFrame, root.Position))
		end
	end
	return list
end

-- R1 : enregistre le calcul du point d'apparition libre (ConstructionService.Start ; un seul résolveur, le
-- dernier gagne). Inversion de dépendance : ValleyService ne requiert pas ConstructionService (pas de cycle).
function ValleyService.SetSpawnResolver(resolver: SpawnResolver?)
	spawnResolver = resolver
end

-- Point d'apparition choisi (SummitService.Start ; un seul, le dernier gagne). Inversion de dépendance : ValleyService
-- ne requiert pas SummitService (pas de cycle). nil : retiré.
function ValleyService.SetSpawnOverride(override: SpawnOverride?)
	spawnOverride = override
end

-- Plaque du premier lancement (PadService.Start ; une seule, la dernière gagne). Inversion de dépendance :
-- ValleyService ne requiert pas PadService (pas de cycle). nil : retirée.
function ValleyService.SetArrivalPlate(provider: ArrivalPlate?)
	arrivalPlate = provider
end

function ValleyService.GetValleyCount(): number
	local count = 0
	for _ in valleys do
		count += 1
	end
	return count
end

-- ===== Cycle de vie =====

function ValleyService.Init()
	Players.CharacterAutoLoads = false
	raycastParams.FilterType = Enum.RaycastFilterType.Include
	raycastParams.FilterDescendantsInstances = { Workspace.Terrain }

	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	if map == nil or container == nil then
		mapError = `Workspace.{World.MapName}.{World.ValleysFolderName} absent : lancer une fois `
			.. "tools/studio/BuildMountain.luau en mode Édition (execute_luau), puis enregistrer la place"
		warn(`[Valley] ERREUR : {mapError}. Chaque joueur sera expulsé.`)
		return
	end
	-- Phase 3 : la carte porte son échelle ; une carte à une autre échelle que le code rendrait les longueurs fausses
	-- (pistes trop courtes, portée, gabarit). Pas de conversion : refus explicite.
	local mapScale = map:GetAttribute(World.ScaleAttribute)
	if typeof(mapScale) == "number" and math.abs(mapScale - World.StudsPerMeter) > 1e-6 then
		mapError = `échelle de la carte ({mapScale} studs/m) différente de Config/World.StudsPerMeter `
			.. `({World.StudsPerMeter}) : lancer tools/studio/BuildMountain.luau (ou, pour revenir à la greybox, `
			.. "remettre StudsPerMeter = 1 et lancer tools/studio/BuildGreybox.luau)"
		warn(`[Valley] ERREUR : {mapError}. Chaque joueur sera expulsé.`)
		return
	elseif mapScale == nil then
		warn(`[Valley] {World.MapName} sans attribut {World.ScaleAttribute} : échelle de la carte non vérifiée`)
	end
	local problems: { string } = {}
	for index = 1, World.ValleyCount do
		local valley, problem = readValley(index, container)
		if valley then
			valleys[index] = valley
			publishValley(valley)
		else
			table.insert(problems, problem or `vallée {index} invalide`)
		end
	end
	if #problems > 0 then
		warn(`[Valley] {#problems} vallée(s) inutilisable(s) : {table.concat(problems, " ; ")}`)
	end
	if next(valleys) == nil then
		mapError = `aucune vallée valide dans {World.MapName} ({table.concat(problems, " ; ")})`
		warn(`[Valley] ERREUR : {mapError}. Chaque joueur sera expulsé.`)
		return
	end
	local store = Instance.new("Folder")
	store.Name = World.DressingStoreName
	store.Parent = ServerStorage
	dressingStore = store
end

function ValleyService.Start()
	print(`[Valley] {ValleyService.GetValleyCount()}/{World.ValleyCount} vallée(s) prête(s)`)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	-- Rattrapage : joueurs arrivés (et peut-être déjà chargés) avant cette connexion.
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
	end
end

return ValleyService
