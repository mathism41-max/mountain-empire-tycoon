--!strict
-- SnowmobileService : motoneige que le joueur conduit lui-même (sortie devant soi, conduite libre sur le terrain de sa vallée, passager ami, voie B), serveur autoritaire. ÉTEINT tant que Config/Features.Snowmobile = false. Propriétaire : lead-luau-developer.
--
-- Décisions : DEC-097 points 12 (au lancement), 14 (voie B), 15 (motoneige +25 %, Passager, Grimpe), 20. Contrats :
-- Types/Ride, ClientContract (SnowmobileReady, SnowmobileState, SnowmobileSpeed ; SnowmobileAttributes ; tag Ride.Tag).
-- Règles pures et testées : Utilities/SnowmobileRules (tests/unit/Snowmobile.spec). Valeurs : Config/Snowmobile.
-- Reprend le modèle de la dameuse (GroomerService) : intentions seulement, horloge serveur, pose tenue ici, avatar
-- ancré et assis sur son siège à chaque image, copie lissée côté client.
--
-- Garanties (skill roblox-security-review) :
-- - Le client n'envoie que des INTENTIONS : SnowmobileStart(), SnowmobileDrive(gâchette -1..1, direction -1..1),
--   SnowmobileExit(), SnowmobileBoard(UserId du conducteur). Net : seau de débit + schéma exact. Aucune position,
--   vitesse ni résultat n'est lu du client : la conduite est simulée ici (SnowmobileRules.Step, pas borné à
--   MaxStepSeconds, vitesse bornée à HardMaxSpeed : au plus HardMaxSpeed × MaxStepSeconds studs par pas, jamais de
--   téléportation). Une intention ne tient que IntentHoldSeconds (client muet = arrêt).
-- - Départ : drapeau, profil chargé, déblocage (Config/Snowmobile.Unlock, lu dans le profil par le serveur : palier de
--   renommée >= Unlock.Tier, ou objet de motoneige possédé, dont la motoneige « Pionnier » du pack), vallée
--   occupée par le joueur, personnage vivant DANS la zone de conduite de sa vallée, pas déjà en route ni passager, pas
--   en dameuse ni en course, ni en l'air, ni assis, pieds à moins de SummonMaxDrop studs du sol de la vallée (QA M5 :
--   aucun départ depuis un toit, un rocher ou un saut) ; la motoneige apparaît SummonAhead studs devant le personnage
--   (terrain, zone, aucun obstacle entre les deux), jamais ailleurs.
-- - Conduite : seulement dans la zone de conduite de SA vallée (Config/Snowmobile.Areas) et sur le terrain ; arrêt
--   devant les objets qui ont une collision (6 rayons du serveur : flancs et centre, en haut et en bas, qui SUIVENT la
--   pente du sol ; terrain et avatars exclus : on traverse les joueurs, comme la dameuse ; sonde créée une fois par
--   balade) ; une pièce dont le dessus reste à ObstacleStepHeight du sol (dalle d'une plaque, quai, rails) est
--   franchie (Utilities/SnowmobileObstacle, bug du 2026-12-11 : motoneige bloquée devant la plaque d'apparition) ;
--   pente montante bornée (capacité Grimpe : plus raide), y compris sur un long pas (QA m5).
-- - Voie B : bonus de vitesse et capacités de l'objet de glisse ÉQUIPÉ à la place "Ride" de la collection et POSSÉDÉ
--   (SnowmobileRules.RideStatsFor, lu au départ ; QA M3 ; aurore possédée si rien n'est équipé), ou données posées
--   par SetRideStats (Studio, MET_Debug "SnowmobileStats"), en mode libre seulement ;
--   course (SetRacing) : égalité, et la balade s'arrête ("Race").
-- - AUCUN effet sur l'argent, la recette, la réputation ni l'XP : ce service ne requiert ni EconomyService ni aucun
--   service d'argent ; il ne fait que LIRE le profil (palier, collection) pour le déblocage. Une seule écriture : le
--   choix de l'habillage (ci-dessous).
-- - Passager : ami du conducteur (Player:IsFriendsWith sous pcall, mis en cache par paire ; dans Studio, les joueurs de
--   test sont acceptés), à moins de BoardDistance studs (à plat) et de SummonMaxDrop studs en hauteur, ni en l'air ni
--   assis, capacité Passager du conducteur, place libre ET ouverte : le conducteur ferme ou rouvre sa place
--   (SnowmobileSeat, DEC-097 point 27 ; fermer fait descendre le passager). Le passager n'a pas besoin du déblocage.
--   Après l'attente d'IsFriendsWith, TOUT est revérifié, distance et position comprises (relecture du 2026-12-10).
-- - Une seule boucle Heartbeat pour toutes les balades, rien quand personne ne roule ; chaque balade sous pcall.
-- - SEC-01 (audit anti-triche du 2026-12-11) : conducteur et passager exemptés du contrôle de vitesse par
--   MovementService.SetRideExempt(player, "Snowmobile", on) (grabRider ; releaseRider dans tous les cas), descente
--   annoncée par NoteTeleport.
-- - Habillages (exception du créateur à DEC-161, 2026-12-11) : au départ, l'habillage lu dans le profil
--   (SnowmobileRules.SkinOf) recolore le corps (Config/Snowmobile.Skins) et, si l'Art l'a importé, son modèle 3D
--   (Config/SnowmobileFx.Overlays, MET_Assets.Collection, attribut OverlayOf, même pivot) est posé DANS le Model de la
--   motoneige : pièces ancrées, sans collision ni requête ni contact, déplacées avec elle, détruites avec elle à la
--   descente. Modèle absent : recoloration seule, sans erreur (un message en Studio).
-- - Écran des habillages (2026-12-11, Remote SnowmobileSkinEquip(skinId?), Utilities/SnowmobileSkinRules) : nil =
--   automatique, sinon identifiant de la liste fermée Config/Snowmobile.SkinCards ("Origin" compris). Net : seau bas +
--   schéma exact ; possession lue dans le PROFIL (SnowmobileSkinRules.Check : "Invalid" | "Locked") ; écrit
--   collection.snowSkin (sous-clé `ms` de CollectionSave, budget SaveV8) et MarkDirty ; attributs Player
--   SnowmobileSkinChoice / SnowmobileSkinActive / SnowmobileSkinsOwned (relus avec SnowmobileReady). Appliqué au
--   PROCHAIN départ : une motoneige déjà sortie garde son habillage (rebâtir le modèle, l'habillage 3D, les effets du
--   client et la capacité en pleine balade n'est pas simple). Aucun argent, XP ni beauté.
-- - Capacités des habillages (SnowmobileAbility, intention SANS argument) : "Dash" (élan des flammes : poussée et
--   vitesse max relevée quelques secondes, bornée à HardMaxSpeed) et "MountainCall" (klaxon d'appel : attribut
--   AbilityUntil, repère montré aux amis par leur client). Conducteur seulement, hors course, recharge sur l'horloge
--   du serveur (SnowmobileRules.UseAbility). Aucun argent, XP ni sauvegarde.
--
-- API publique (serveur) :
--   SnowmobileService.Enabled(player?): boolean                -- drapeau (ou dérogation Studio du joueur)
--   SnowmobileService.StartRide(player): (boolean, ActionError?)
--   SnowmobileService.Board(passenger, driverUserId): (boolean, ActionError?)
--   SnowmobileService.Exit(player, reason?): boolean
--   SnowmobileService.IsRiding(player): boolean               -- conducteur ou passager
--   SnowmobileService.SetRideStats(player, stats?)            -- données de glisse imposées (Studio, MET_Debug), nil =
--                                                                celles de l'objet équipé (collection)
--   SnowmobileService.SetSeatOpen(player, open): boolean      -- le conducteur ouvre ou ferme sa place passager
--   SnowmobileService.SetRacing(player, racing)               -- course chronométrée en cours pour ce joueur
--   SnowmobileService.GetDebugState(player): { [string]: any } -- MET_Debug "Snowmobile"
--   SnowmobileService.RefreshReady(player)                    -- relit le déblocage (après le don d'un objet de motoneige)
--   SnowmobileService.SetDebugOverride(player, on): boolean   -- Studio : drapeau et déblocage ignorés pour ce joueur
--   SnowmobileService.UseAbility(player): (boolean, ActionError?, number?) -- capacité de l'habillage (conducteur)
--   SnowmobileService.SetDebugSkin(player, skinId?): boolean  -- Studio : habillage imposé au prochain départ
--   SnowmobileService.EquipSkin(player, skinId?): (boolean, ActionError?) -- choix sauvegardé (Remote SnowmobileSkinEquip)
--   SnowmobileService.DebugDrive(player, throttle, steer, seconds): boolean -- Studio : intentions par la VRAIE Remote

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local ClientContract = require(Shared.Types.ClientContract)
local Features = require(Shared.Config.Features)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local RenownTier = require(Shared.Utilities.RenownTier)
local RaritySkinRules = require(Shared.Utilities.RaritySkinRules)
local Ride = require(Shared.Types.Ride)
local Snowmobile = require(Shared.Config.Snowmobile)
local SnowmobileFx = require(Shared.Config.SnowmobileFx)
local SnowmobileFxRules = require(Shared.Utilities.SnowmobileFxRules)
local SnowmobileObstacle = require(Shared.Utilities.SnowmobileObstacle)
local SnowmobileRules = require(Shared.Utilities.SnowmobileRules)
local SnowmobileSkinRules = require(Shared.Utilities.SnowmobileSkinRules)
local Station = require(Shared.Types.Station)
local World = require(Shared.Config.World)

local FeatureGate = require(script.Parent.FeatureGate)
local GroomerService = require(script.Parent.GroomerService)
local MovementService = require(script.Parent.MovementService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ValleyService = require(script.Parent.ValleyService)

type ActionError = Station.ActionError
type RideEffect = Ride.RideEffect
type AbilitySpec = Ride.AbilitySpec
type AbilityState = Ride.AbilityState
type RideStats = Ride.RideStats
type RideState = Ride.RideState

type Rider = {
	player: Player,
	role: RideState,
	character: Model,
	root: BasePart,
	humanoid: Humanoid?,
	connections: { RBXScriptConnection },
	placedAt: Vector3?, -- dernière position où le serveur a posé le HumanoidRootPart (détection "Moved")
}

-- Test d'obstacle d'une balade : dernière pièce jugée, dernière qui a bloqué, pas passés sur une marche franchissable.
type ObstacleReport = { last: SnowmobileObstacle.Hit?, lastBlock: SnowmobileObstacle.Hit?, lowPasses: number }

type Session = {
	driver: Player,
	valley: number,
	origin: CFrame,
	drive: SnowmobileRules.Drive,
	effect: RideEffect,
	model: Model,
	seat: Attachment?,
	lift: number, -- studs : du pivot du modèle au bas de ses pièces visibles
	groundY: number,
	lastStep: number,
	lastStop: string?,
	speedAt: number,
	publishedSpeed: number,
	riders: { [Player]: Rider },
	passenger: Player?,
	seatOpen: boolean, -- le conducteur accepte un passager (DEC-097 point 27)
	env: SnowmobileRules.Env?, -- monde vu par un pas (créé une fois par balade)
	obstacles: ObstacleReport, -- dernière pièce jugée par le test d'obstacle (diagnostic)
	skin: string?, -- habillage posé au départ (lu dans le profil)
	ability: AbilitySpec?, -- capacité active de l'habillage (nil : aucune)
	abilityState: AbilityState,
	overlay: boolean, -- modèle 3D de l'habillage posé
}

local PATTR = ClientContract.PlayerAttributes
local SATTR = ClientContract.SnowmobileAttributes
local IS_STUDIO = RunService:IsStudio()
local READY_REFRESH_SECONDS = 2
local RIDES_FOLDER = "Rides" -- Station/Rides : hors des modèles comptés de la station (dossier, pas Model)

local SnowmobileService = {}

local sessions: { [Player]: Session } = {} -- par conducteur
local riders: { [Player]: Rider } = {} -- conducteur ou passager
local stats: { [Player]: RideStats } = {}
local racing: { [Player]: boolean } = {}
local overrides: { [Player]: boolean } = {} -- Studio seulement
local friends: { [string]: boolean } = {}
local lastRides: { [Player]: { [string]: any } } = {}
local rejected: { [string]: number } = {}
local bottomCache: { [Model]: number } = {}
local playerConnections: { [Player]: { RBXScriptConnection } } = {}
local debugSkins: { [Player]: string } = {} -- Studio seulement (MET_Debug "SnowmobileSkin")
local overlayMissing: { [string]: boolean } = {}
-- Liste des personnages (exclus des rayons d'obstacle), refaite seulement quand un personnage apparaît ou part (QA m8).
local characterList: { Instance } = {}
local characterVersion = 0
local characterListVersion = -1

local function count(reason: string)
	rejected[reason] = (rejected[reason] or 0) + 1
end

local function sendResult(player: Player, result: ClientContract.ActionResult)
	if player.Parent == Players then
		Net.FireClient(Network.Names.ActionResult, player, result)
	end
end

-- ===== Drapeau et déblocage =====

-- Relecture QA m12 : dérogations MET_Debug seulement en Studio ET sur un store _DEV ou en mémoire (même règle que
-- FeatureGate et les autres services), jamais sur le store de production ouvert depuis Studio.
local function overridesAllowed(): boolean
	return FeatureGate.OverridesAllowed()
end

function SnowmobileService.Enabled(player: Player?): boolean
	return Features.Snowmobile or (player ~= nil and overrides[player] == true and overridesAllowed())
end

-- Palier de renommée du profil (déduit des ouvreurs, jamais du temps ; nil sans profil).
local function tierOf(player: Player): number?
	local profile = PlayerDataService.GetProfile(player)
	return if profile then RenownTier.TierOf(profile.Data) else nil
end

-- Déblocage (Config/Snowmobile.Unlock, règle du 2026-12-10) : palier >= Unlock.Tier OU objet de motoneige possédé
-- (pack « Pionnier », habillages, motoneige de l'aurore). Lu dans le profil par le serveur, jamais fourni par le client.
local function unlocked(player: Player): boolean
	if overrides[player] == true and overridesAllowed() then
		return true
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end
	return SnowmobileRules.IsUnlockedFor(RenownTier.TierOf(profile.Data), (profile.Data :: any).collection)
end

local function setIfChanged(player: Player, name: string, value: string)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

-- Écran des habillages : choix sauvegardé, habillage du prochain départ, cartes possédées (lus dans le profil).
local function publishSkins(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return
	end
	local choice, active, owned = SnowmobileSkinRules.Publish((profile.Data :: any).collection)
	setIfChanged(player, PATTR.SnowmobileSkinChoice, choice)
	setIfChanged(player, PATTR.SnowmobileSkinActive, active)
	setIfChanged(player, PATTR.SnowmobileSkinsOwned, owned)
end

local function publishReady(player: Player)
	if player.Parent ~= Players then
		return
	end
	local ready = SnowmobileService.Enabled(player) and PlayerDataService.GetProfile(player) ~= nil and unlocked(player)
	if player:GetAttribute(PATTR.SnowmobileReady) ~= ready then
		player:SetAttribute(PATTR.SnowmobileReady, ready)
	end
	-- Habillages gagnés aux coffres ou au pack : vus par l'écran en READY_REFRESH_SECONDS au plus.
	publishSkins(player)
end

-- ===== Monde : terrain, zone, obstacles =====

local function heightFn(index: number): (Vector2) -> number?
	return function(p: Vector2): number?
		local ground = ValleyService.ToWorld(index, p)
		return if ground then ground.Y else nil
	end
end

local function markCharacters()
	characterVersion += 1
end

local function currentCharacters(): { Instance }
	if characterListVersion ~= characterVersion then
		characterListVersion = characterVersion
		local list: { Instance } = { Workspace.Terrain }
		for _, other in Players:GetPlayers() do
			if other.Character then
				table.insert(list, other.Character)
			end
		end
		characterList = list
	end
	return characterList
end

-- Obstacle (pièce AVEC collision, terrain et avatars exclus) entre deux positions locales : Utilities/SnowmobileObstacle
-- (rayons qui suivent le sol, flancs et centre, à ObstacleHeight et ObstacleLowHeight ; marche franchissable jusqu'à
-- ObstacleStepHeight : dalle de plaque, quai, rails ; bug du 2026-12-11). Une sonde par balade, refiltrée quand la
-- liste des personnages change (QA m8). `report` reçoit la dernière pièce jugée (MET_Debug "Snowmobile").
local function newReport(): ObstacleReport
	return { last = nil, lastBlock = nil, lowPasses = 0 }
end

local function blockedFn(
	index: number,
	origin: CFrame,
	exclude: { Instance },
	report: ObstacleReport?
): (Vector2, Vector2) -> boolean
	local heightAt = heightFn(index)
	local probe = SnowmobileObstacle.NewProbe(Workspace, origin, heightAt, {})
	local filterVersion = -1
	return function(from: Vector2, to: Vector2): boolean
		local list = currentCharacters()
		if filterVersion ~= characterListVersion then
			filterVersion = characterListVersion
			local filter = table.clone(list)
			for _, instance in exclude do
				table.insert(filter, instance)
			end
			SnowmobileObstacle.SetFilter(probe, filter)
		end
		local blocked, hit = SnowmobileObstacle.Sweep(probe, from, to)
		if report and hit then
			report.last = hit
			if blocked then
				report.lastBlock = hit
			else
				report.lowPasses += 1
			end
		end
		return blocked
	end
end

local function envOf(session: Session): SnowmobileRules.Env
	local cached = session.env
	if cached then
		return cached
	end
	local index = session.valley
	local env: SnowmobileRules.Env = {
		heightAt = heightFn(index),
		inArea = function(p: Vector2): boolean
			return SnowmobileRules.InArea(p, World.StudsPerMeter)
		end,
		isBlocked = blockedFn(index, session.origin, { session.model }, session.obstacles),
	}
	session.env = env
	return env
end

-- ===== Modèle =====

local function template(): Model?
	local assets = ReplicatedStorage:FindFirstChild(Snowmobile.AssetsFolder)
	local vehicles = if assets then assets:FindFirstChild(Snowmobile.VehiclesFolder) else nil
	local model = if vehicles then vehicles:FindFirstChild(Snowmobile.ModelName) else nil
	return if model and model:IsA("Model") then model else nil
end

-- Du pivot au bas des pièces visibles (studs, négatif si le bas est sous le pivot).
local function bottomOffset(source: Model): number
	local cached = bottomCache[source]
	if cached then
		return cached
	end
	local pivot = source:GetPivot()
	local low = math.huge
	for _, d in source:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.99 then
			local cf = pivot:ToObjectSpace(d.CFrame)
			local half = d.Size / 2
			local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
			low = math.min(
				low,
				cf.Position.Y - (math.abs(r.Y) * half.X + math.abs(u.Y) * half.Y + math.abs(l.Y) * half.Z)
			)
		end
	end
	local value = if low == math.huge then 0 else low
	bottomCache[source] = value
	return value
end

-- Relecture QA B-2 : habillage lu dans le profil (SnowmobileRules.SkinOf : équipé, aurore, « Pionnier », possédé) ;
-- Studio : habillage imposé par MET_Debug "SnowmobileSkin" (dérogations permises seulement).
local function skinOf(player: Player): string?
	local forced = debugSkins[player]
	if forced ~= nil and overridesAllowed() then
		return forced
	end
	local profile = PlayerDataService.GetProfile(player)
	return if profile then SnowmobileRules.SkinOf((profile.Data :: any).collection) else nil
end

-- Modèle 3D de l'habillage (MET_Assets.Collection.<model>, attribut OverlayOf = le modèle de la motoneige s'il est posé).
local function overlayTemplate(spec: SnowmobileFx.OverlaySpec): Model?
	local assets = ReplicatedStorage:FindFirstChild(SnowmobileFx.AssetsFolder)
	local folder = if assets then assets:FindFirstChild(SnowmobileFx.CollectionFolder) else nil
	local found = if folder then folder:FindFirstChild(spec.model) else nil
	if found == nil or not found:IsA("Model") then
		return nil
	end
	local of = found:GetAttribute("OverlayOf")
	if of ~= nil and of ~= Snowmobile.ModelName then
		return nil
	end
	return found
end

-- Pose l'habillage 3D dans `model` (même pivot, pièces ancrées sans collision, peinture de Config/SnowmobileFx).
-- false sans habillage 3D pour ce skin ou sans modèle importé : la recoloration seule reste (aucune erreur).
local function poseOverlay(model: Model, skin: string?): boolean
	local spec = SnowmobileFxRules.OverlayFor(skin)
	if spec == nil then
		return false
	end
	local source = overlayTemplate(spec)
	if source == nil then
		if not overlayMissing[spec.model] then
			overlayMissing[spec.model] = true
			if IS_STUDIO then
				print(`[Snowmobile] Habillage 3D {spec.model} absent de MET_Assets.Collection : recoloration seule`)
			end
		end
		return false
	end
	local overlay = source:Clone()
	overlay.Name = "MET_SkinOverlay"
	local colliders = overlay:FindFirstChild("Colliders")
	if colliders then
		colliders:Destroy()
	end
	local overlayPivot = source:GetPivot()
	local vehiclePivot = model:GetPivot()
	for _, d in overlay:GetDescendants() do
		if d:IsA("LuaSourceContainer") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			if not SnowmobileFxRules.KeepPart(spec.model, d.Name) then
				d:Destroy()
				continue
			end
			d.CFrame = SnowmobileFxRules.OverlayCFrame(vehiclePivot, overlayPivot, d.CFrame)
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Massless = true
			local paint = SnowmobileFxRules.OverlayPaint(spec, d.Name)
			if paint ~= nil then
				d.Color = paint.color
				d.Material = paint.material
			end
		end
	end
	overlay.WorldPivot = vehiclePivot
	overlay.Parent = model
	return true
end

local function makeModel(source: Model, owner: Player, skin: string?): Model
	local model = source:Clone()
	model.Name = `Snowmobile_{owner.UserId}`
	-- Textures de rareté (2026-12-11, Config/RaritySkins) : la pièce `Red` reçoit la SurfaceAppearance préparée dans
	-- Studio si elle existe ; sinon la peinture de Config/Snowmobile.Skins (repli, comme avant).
	local family, lookKey, look = RaritySkinRules.LookFor(skin)
	local prepared: Instance? = nil
	if family == "Snowmob" and lookKey ~= nil then
		local holder = RaritySkinRules.Holder(ReplicatedStorage)
		prepared = if holder then holder:FindFirstChild(RaritySkinRules.AppearanceName(family, lookKey)) else nil
	end
	local lookPiece = `{Snowmobile.ModelName}_Red`
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			-- Habillage (B-2) : recoloration des pièces existantes, côté serveur (vue par tous) ; image de rareté ci-dessous.
			local paint = SnowmobileRules.PaintFor(skin, d.Name)
			if paint ~= nil then
				d.Color = paint.color
				d.Material = paint.material
				local surface = d:FindFirstChildOfClass("SurfaceAppearance")
				if surface then
					surface:Destroy() -- une texture d'origine masquerait la couleur de l'habillage
				end
				if look ~= nil and prepared ~= nil and d.Name == lookPiece then
					RaritySkinRules.Dress(d, look, prepared)
				end
			end
		elseif d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end
	if skin ~= nil then
		model:SetAttribute(SATTR.Skin, skin)
	end
	model:SetAttribute(SATTR.OwnerUserId, owner.UserId)
	model:SetAttribute(SATTR.PassengerUserId, 0)
	model:SetAttribute(SATTR.PassengerOpen, false)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	CollectionService:AddTag(model, Ride.Tag)
	return model
end

-- Pose du modèle (pivot) : position locale au sol, regard selon `heading`, incliné selon le terrain.
local function poseOf(session: Session): CFrame
	local drive = session.drive
	local heightAt = heightFn(session.valley)
	local ground = heightAt(drive.pos) or session.groundY
	session.groundY = ground
	local dir = drive.heading
	local front = heightAt(drive.pos + dir * Snowmobile.ProbeStuds) or ground
	local back = heightAt(drive.pos - dir * Snowmobile.ProbeStuds) or ground
	local flat = BuildGeometry.ToWorldFlat(session.origin, drive.pos)
	local position = Vector3.new(flat.X, ground, flat.Z)
	local flatForward = session.origin:VectorToWorldSpace(Vector3.new(dir.X, 0, dir.Y))
	local forward = flatForward * (2 * Snowmobile.ProbeStuds) + Vector3.new(0, front - back, 0)
	if forward.Magnitude < 1e-3 then
		forward = flatForward
	end
	local pose = CFrame.lookAt(position, position + forward)
	return pose * CFrame.new(0, session.lift, 0)
end

-- Siège d'un rôle (repère `Seat` de l'Art s'il existe, sinon Config/Snowmobile.DriverSeat), avatar assis dessus.
local function seatCFrame(session: Session, role: RideState): CFrame
	local seat = session.seat
	local pivot = session.model:GetPivot()
	-- Position du repère, orientation du véhicule (un repère tourné à l'export ne couche pas l'avatar).
	local driver = if seat and seat.Parent ~= nil
		then CFrame.new(seat.WorldPosition) * pivot.Rotation
		else pivot * CFrame.new(Snowmobile.DriverSeat)
	local cframe = if role == "Passenger"
		then driver * CFrame.new(Snowmobile.PassengerSeat - Snowmobile.DriverSeat)
		else driver
	return cframe * CFrame.new(0, Snowmobile.SeatRootLift, 0)
end

local function placeRider(session: Session, rider: Rider)
	if rider.root.Parent == nil or rider.character.Parent == nil then
		return
	end
	local target = seatCFrame(session, rider.role)
	rider.character:PivotTo(target)
	rider.placedAt = rider.root.Position
end

-- Capacité de l'habillage, en heure du SERVEUR (Workspace:GetServerTimeNow) pour tous les clients.
local function publishAbility(session: Session)
	local model = session.model
	local spec = session.ability
	if spec == nil then
		return
	end
	local state = session.abilityState
	local offset = Workspace:GetServerTimeNow() - os.clock()
	model:SetAttribute(SATTR.Ability, spec.kind)
	model:SetAttribute(SATTR.AbilityReadyAt, if state.readyAt > -math.huge then state.readyAt + offset else 0)
	model:SetAttribute(SATTR.AbilityUntil, if state.activeUntil > -math.huge then state.activeUntil + offset else 0)
end

local function publishModel(session: Session)
	local model = session.model
	model:SetAttribute(SATTR.PassengerUserId, if session.passenger then session.passenger.UserId else 0)
	model:SetAttribute(SATTR.PassengerOpen, session.effect.passenger and session.seatOpen and session.passenger == nil)
	model:SetAttribute(SATTR.SeatOpen, session.seatOpen)
end

-- ===== Avatars =====

local function setState(player: Player, state: RideState)
	if player.Parent == Players then
		player:SetAttribute(PATTR.SnowmobileState, state)
		if state == "" then
			player:SetAttribute(PATTR.SnowmobileSpeed, 0)
			player:SetAttribute(PATTR.SnowmobileBlocked, "")
		end
	end
end

-- Personnage vivant du joueur : (personnage, HumanoidRootPart, Humanoid), ou nil.
local function bodyOf(player: Player): (Model?, BasePart?, Humanoid?)
	local character = player.Character
	local found = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if character == nil or found == nil or not found:IsA("BasePart") or (humanoid and humanoid.Health <= 0) then
		return nil, nil, nil
	end
	return character, found :: BasePart, humanoid
end

-- QA M5 : personnage au sol (ni en l'air, ni assis) et pieds à moins de SummonMaxDrop studs de `groundY`.
local function standingNear(root: BasePart, humanoid: Humanoid?, groundY: number): boolean
	if humanoid == nil then
		return false
	end
	if humanoid.FloorMaterial == Enum.Material.Air then
		count("Airborne") -- diagnostic (MET_Debug "Snowmobile" : rejected) ; réponse publique "Busy"
		return false
	end
	if humanoid.Sit or humanoid.SeatPart ~= nil then
		count("Seated")
		return false
	end
	if not SnowmobileRules.DropOk(root.Position.Y, humanoid.HipHeight + root.Size.Y / 2, groundY) then
		count("Drop")
		return false
	end
	return true
end

-- Données de glisse du joueur : imposées (SetRideStats, Studio) ou celles de l'objet équipé et possédé (QA M3).
local function rideStatsOf(player: Player): RideStats?
	local forced = stats[player]
	if forced ~= nil then
		return forced
	end
	local profile = PlayerDataService.GetProfile(player)
	local collection = if profile then (profile.Data :: any).collection else nil
	return SnowmobileRules.RideStatsFor(collection)
end

local function grabRider(player: Player, role: RideState): Rider?
	local character, root, humanoid = bodyOf(player)
	if character == nil or root == nil then
		return nil
	end
	local rider: Rider = {
		player = player,
		role = role,
		character = character,
		root = root,
		humanoid = humanoid,
		connections = {},
		placedAt = nil,
	}
	root.Anchored = true
	if humanoid then
		pcall(function()
			humanoid.Sit = true
		end)
	end
	-- SEC-01 : avatar tenu et déplacé par ce service : exempté du contrôle de vitesse jusqu'à releaseRider.
	MovementService.SetRideExempt(player, "Snowmobile", true)
	return rider
end

-- Libère un avatar : désancré, debout ; reposé à côté de la motoneige (gauche : conducteur, droite : passager), sur un
-- sol réel, sauf s'il a été déplacé par un autre service (`keepPlace`).
local function releaseRider(session: Session, rider: Rider, keepPlace: boolean)
	for _, connection in rider.connections do
		connection:Disconnect()
	end
	table.clear(rider.connections)
	riders[rider.player] = nil
	-- SEC-01 : exemption levée dans TOUS les cas (encore RideGraceSeconds), même si le personnage a disparu.
	pcall(MovementService.SetRideExempt, rider.player, "Snowmobile", false)
	local root = rider.root
	if root.Parent == nil or rider.character.Parent == nil then
		return
	end
	root.Anchored = false
	local humanoid = rider.humanoid
	if humanoid and humanoid.Parent ~= nil then
		pcall(function()
			humanoid.Sit = false
		end)
	end
	if not keepPlace then
		local pose = session.model:GetPivot()
		local side = if rider.role == "Passenger" then Snowmobile.ExitSide else -Snowmobile.ExitSide
		local local2 = BuildGeometry.ToLocal(session.origin, (pose * CFrame.new(side, 0, 0)).Position)
		local ground = ValleyService.ToWorld(session.valley, local2)
		if ground then
			local position = ground + Vector3.new(0, Snowmobile.ExitLift, 0)
			local look = Vector3.new(pose.LookVector.X, 0, pose.LookVector.Z)
			rider.character:PivotTo(
				if look.Magnitude > 1e-3 then CFrame.lookAt(position, position + look) else CFrame.new(position)
			)
		end
	end
	pcall(MovementService.NoteTeleport, rider.player)
	pcall(MovementService.Refresh, rider.player)
end

-- ===== Fin d'une balade =====

-- Le passager de `session` descend (motif `reason`) ; false s'il n'y en a pas.
local function dropPassenger(session: Session, reason: Ride.EndReason, notify: boolean): boolean
	local passenger = session.passenger
	local rider = if passenger then session.riders[passenger] else nil
	if passenger == nil or rider == nil then
		session.passenger = nil
		return false
	end
	session.riders[passenger] = nil
	session.passenger = nil
	pcall(releaseRider, session, rider, reason == "Moved")
	riders[passenger] = nil
	setState(passenger, "")
	publishModel(session)
	if notify then
		sendResult(passenger, { action = "SnowmobileExit", ok = true, reason = reason })
	end
	return true
end

local function leavePassenger(passenger: Player, reason: Ride.EndReason, notify: boolean): boolean
	local rider = riders[passenger]
	if rider == nil or rider.role ~= "Passenger" then
		return false
	end
	for _, session in sessions do
		if session.passenger == passenger then
			return dropPassenger(session, reason, notify)
		end
	end
	riders[passenger] = nil -- sans balade (ne devrait pas arriver) : état remis à zéro
	setState(passenger, "")
	return false
end

local function finish(driver: Player, reason: Ride.EndReason, notify: boolean): boolean
	local session = sessions[driver]
	if session == nil then
		return false
	end
	-- Le passager descend d'abord (la balade existe encore), puis le conducteur.
	local passengerReason: Ride.EndReason = if reason == "Race" or reason == "Disabled" then reason else "Driver"
	dropPassenger(session, passengerReason, true)
	sessions[driver] = nil
	local rider = session.riders[driver]
	if rider then
		session.riders[driver] = nil
		pcall(releaseRider, session, rider, reason == "Moved")
	end
	riders[driver] = nil
	local drive = session.drive
	lastRides[driver] = {
		reason = reason,
		traveled = math.round(drive.traveled),
		maxStep = math.round(drive.maxStep * 100) / 100,
		maxStepAllowed = SnowmobileRules.MaxStepStuds(),
		edgeStops = drive.edgeStops,
		obstacleStops = drive.obstacleStops,
		climbStops = drive.climbStops,
		lastObstacle = SnowmobileObstacle.Describe(session.obstacles.lastBlock),
		lowPasses = session.obstacles.lowPasses,
	}
	session.model:Destroy()
	setState(driver, "")
	if notify then
		sendResult(driver, { action = "SnowmobileExit", ok = true, reason = reason })
	end
	print(
		`[Snowmobile] Balade de {driver.UserId} terminée ({reason}) : {math.round(drive.traveled)} studs, pas max `
			.. `{math.round(drive.maxStep * 100) / 100} studs (plafond {SnowmobileRules.MaxStepStuds()}), arrêts : `
			.. `bord {drive.edgeStops}, obstacle {drive.obstacleStops}, pente {drive.climbStops} ; dernier obstacle : `
			.. `{SnowmobileObstacle.Describe(session.obstacles.lastBlock)} ; pas sur une marche franchissable : `
			.. `{session.obstacles.lowPasses}`
	)
	return true
end

local function watchRider(session: Session, rider: Rider)
	local player = rider.player
	local function lost()
		if rider.role == "Driving" then
			finish(session.driver, "Character", true)
		else
			leavePassenger(player, "Character", true)
		end
	end
	if rider.humanoid then
		table.insert(rider.connections, rider.humanoid.Died:Connect(lost))
	end
	table.insert(rider.connections, player.CharacterRemoving:Connect(lost))
end

-- ===== Pas de conduite =====

-- Personnage déplacé par un autre service depuis la dernière pose ? (téléportation du jeu : on le laisse là-bas)
local function wasMoved(rider: Rider): boolean
	local placed = rider.placedAt
	return placed ~= nil
		and rider.root.Parent ~= nil
		and (rider.root.Position - placed).Magnitude > Snowmobile.MovedTolerance
end

local function update(session: Session, now: number)
	local driver = session.driver
	local driverRider = session.riders[driver]
	if driverRider == nil or wasMoved(driverRider) then
		finish(driver, "Moved", true)
		return
	end
	local passenger = session.passenger
	local passengerRider = if passenger then session.riders[passenger] else nil
	if passenger and passengerRider and wasMoved(passengerRider) then
		leavePassenger(passenger, "Moved", true)
	end
	local dt = now - session.lastStep
	session.lastStep = now
	local stop = SnowmobileRules.Step(session.drive, now, dt, session.effect, envOf(session))
	session.lastStop = stop or session.lastStop
	-- Tests du 12/12 (« elle s'arrête toute seule en montée ») : l'arrêt forcé est publié au conducteur, qui dit
	-- pourquoi (pente trop raide, bord de la zone, obstacle). Effacé dès qu'elle roule de nouveau.
	local blockedBefore = driver:GetAttribute(PATTR.SnowmobileBlocked)
	local blocked = SnowmobileRules.BlockedAfterStep(
		stop,
		session.drive.speed,
		if typeof(blockedBefore) == "string" then blockedBefore else ""
	)
	if blocked ~= blockedBefore then
		driver:SetAttribute(PATTR.SnowmobileBlocked, blocked)
	end
	session.model:PivotTo(poseOf(session))
	for _, rider in session.riders do
		placeRider(session, rider)
	end
	if now - session.speedAt >= Snowmobile.SpeedPublishSeconds then
		session.speedAt = now
		local speed = math.round(session.drive.speed)
		if speed ~= session.publishedSpeed then
			session.publishedSpeed = speed
			driver:SetAttribute(PATTR.SnowmobileSpeed, speed)
		end
	end
end

local function onHeartbeat()
	if next(sessions) == nil then
		return
	end
	local now = os.clock()
	for driver, session in sessions do
		if not SnowmobileService.Enabled(driver) then
			finish(driver, "Disabled", true)
			continue
		end
		local ok, err = pcall(update, session, now)
		if not ok then
			warn(`[Snowmobile] Erreur pendant la balade de {driver.UserId} : {err}`)
			finish(driver, "Error", true)
		end
	end
end

-- ===== Amitié (passager) =====

local function areFriends(a: Player, b: Player): boolean
	if IS_STUDIO then
		return true -- joueurs de test de Studio (identifiants négatifs) : IsFriendsWith n'a pas de sens
	end
	local low, high = math.min(a.UserId, b.UserId), math.max(a.UserId, b.UserId)
	local key = `{low}:{high}`
	local cached = friends[key]
	if cached ~= nil then
		return cached
	end
	local ok, result = pcall(function(): boolean
		return a:IsFriendsWith(b.UserId)
	end)
	local value = ok and result == true
	if ok then
		friends[key] = value -- une erreur réseau n'est pas mise en cache (nouvel essai à la demande suivante)
	end
	return value
end

-- ===== API publique =====

function SnowmobileService.IsRiding(player: Player): boolean
	return riders[player] ~= nil
end

function SnowmobileService.StartRide(player: Player): (boolean, ActionError?)
	if not SnowmobileService.Enabled(player) then
		return false, "Unavailable"
	end
	if PlayerDataService.GetProfile(player) == nil then
		return false, "NotLoaded"
	end
	if not unlocked(player) then
		return false, "Locked"
	end
	if riders[player] ~= nil or GroomerService.IsDriving(player) or racing[player] == true then
		return false, "Busy"
	end
	local index = ValleyService.GetValleyIndex(player)
	if index == nil or not ValleyService.IsOccupiedBy(player) then
		return false, "NotOwner"
	end
	local origin = ValleyService.GetOriginCFrame(index)
	local folder = ValleyService.GetStationFolder(index)
	if origin == nil or folder == nil then
		return false, "NotOwner"
	end
	local _, root, humanoid = bodyOf(player)
	if root == nil then
		return false, "Invalid"
	end
	if root.Anchored then
		return false, "Busy" -- avatar déjà tenu par un autre service (cinématique, siège...)
	end
	local rootLocal = BuildGeometry.ToLocal(origin, root.Position)
	if not SnowmobileRules.InArea(rootLocal, World.StudsPerMeter) then
		return false, "OutOfZone"
	end
	local underRoot = ValleyService.ToWorld(index, rootLocal)
	if underRoot == nil or not standingNear(root, humanoid, underRoot.Y) then
		return false, "Busy" -- en l'air, assis, sur un toit ou un rocher : jamais de téléportation verticale (QA M5)
	end
	local look = origin:VectorToObjectSpace(root.CFrame.LookVector)
	local point, heading = SnowmobileRules.SummonPoint(rootLocal, Vector2.new(look.X, look.Z))
	local ground = ValleyService.ToWorld(index, point)
	if ground == nil or not SnowmobileRules.InArea(point, World.StudsPerMeter) then
		return false, "OutOfZone"
	end
	local summonReport = newReport()
	if blockedFn(index, origin, {}, summonReport)(rootLocal, point) then
		local why = SnowmobileObstacle.Describe(summonReport.lastBlock)
		print(`[Snowmobile] {player.UserId} : départ refusé (Overlap), {why}`)
		return false, "Overlap"
	end
	local source = template()
	if source == nil then
		warn(`[Snowmobile] Modèle {Snowmobile.ModelName} introuvable sous MET_Assets.Vehicles`)
		return false, "Unavailable"
	end
	local skin = skinOf(player)
	local model = makeModel(source, player, skin)
	local overlay = poseOverlay(model, skin)
	local seat = model:FindFirstChild("Seat", true)
	local now = os.clock()
	local session: Session = {
		driver = player,
		valley = index,
		origin = origin,
		drive = SnowmobileRules.NewDrive(point, heading, now),
		effect = SnowmobileRules.Effective(rideStatsOf(player), racing[player] == true),
		model = model,
		seat = if seat and seat:IsA("Attachment") then seat else nil,
		lift = -bottomOffset(source),
		groundY = ground.Y,
		lastStep = now,
		lastStop = nil,
		speedAt = 0,
		publishedSpeed = 0,
		riders = {},
		passenger = nil,
		seatOpen = true,
		env = nil,
		obstacles = newReport(),
		skin = skin,
		ability = SnowmobileRules.AbilityOf(skin),
		abilityState = SnowmobileRules.NewAbilityState(),
		overlay = overlay,
	}
	model:PivotTo(poseOf(session))
	local rides = folder:FindFirstChild(RIDES_FOLDER)
	if rides == nil then
		local created = Instance.new("Folder")
		created.Name = RIDES_FOLDER
		created.Parent = folder
		rides = created
	end
	model.Parent = rides
	local rider = grabRider(player, "Driving")
	if rider == nil then
		model:Destroy()
		return false, "Invalid"
	end
	sessions[player] = session
	session.riders[player] = rider
	riders[player] = rider
	watchRider(session, rider)
	placeRider(session, rider)
	publishModel(session)
	publishAbility(session)
	setState(player, "Driving")
	player:SetAttribute(PATTR.SnowmobileSpeed, 0)
	print(
		`[Snowmobile] {player.UserId} prend sa motoneige : vitesse max {SnowmobileRules.MaxSpeed(session.effect)} `
			.. `studs/s, Passager {session.effect.passenger}, Grimpe {session.effect.climb}, habillage {skin or "aucun"}`
			.. ` (3D {overlay}), capacité {if session.ability then session.ability.kind else "aucune"}`
	)
	return true, nil
end

function SnowmobileService.Board(passenger: Player, driverUserId: number): (boolean, ActionError?)
	local driver = Players:GetPlayerByUserId(driverUserId)
	local session = if driver then sessions[driver] else nil
	if driver == nil or session == nil or driver == passenger then
		return false, "Invalid"
	end
	if not SnowmobileService.Enabled(driver) then
		return false, "Unavailable"
	end
	if PlayerDataService.GetProfile(passenger) == nil then
		return false, "NotLoaded"
	end
	if riders[passenger] ~= nil or GroomerService.IsDriving(passenger) or racing[passenger] == true then
		return false, "Busy"
	end
	if not session.effect.passenger then
		return false, "Locked"
	end
	if session.passenger ~= nil or not session.seatOpen then
		return false, "Full"
	end
	local _, root, humanoid = bodyOf(passenger)
	if root == nil or root.Anchored then
		return false, "Invalid"
	end
	local pivot = session.model:GetPivot().Position
	if Vector2.new(root.Position.X - pivot.X, root.Position.Z - pivot.Z).Magnitude > Snowmobile.BoardDistance then
		return false, "TooFar"
	end
	if not standingNear(root, humanoid, session.groundY) then
		return false, "Busy" -- en l'air, assis ou trop haut / trop bas : jamais de téléportation verticale (QA M5)
	end
	if not areFriends(passenger, driver) then
		return false, "NotOwner"
	end
	-- IsFriendsWith a pu céder la main (jusqu'à plusieurs centaines de ms) : tout revérifier, y compris le corps du
	-- passager, sa distance à la motoneige (qui a pu rouler) et sa hauteur : jamais de téléportation après l'attente.
	if
		sessions[driver] ~= session
		or session.passenger ~= nil
		or not session.seatOpen
		or riders[passenger] ~= nil
		or not session.effect.passenger
		or GroomerService.IsDriving(passenger)
		or racing[passenger] == true
		or passenger.Parent ~= Players
		or driver.Parent ~= Players
	then
		return false, "Busy"
	end
	local _, rootAfter, humanoidAfter = bodyOf(passenger)
	if rootAfter == nil or rootAfter ~= root or rootAfter.Anchored then
		return false, "Busy"
	end
	local pivotAfter = session.model:GetPivot().Position
	local flat = Vector2.new(rootAfter.Position.X - pivotAfter.X, rootAfter.Position.Z - pivotAfter.Z)
	if flat.Magnitude > Snowmobile.BoardDistance then
		return false, "TooFar"
	end
	if not standingNear(rootAfter, humanoidAfter, session.groundY) then
		return false, "Busy"
	end
	local rider = grabRider(passenger, "Passenger")
	if rider == nil then
		return false, "Invalid"
	end
	session.passenger = passenger
	session.riders[passenger] = rider
	riders[passenger] = rider
	watchRider(session, rider)
	placeRider(session, rider)
	publishModel(session)
	setState(passenger, "Passenger")
	return true, nil
end

function SnowmobileService.Exit(player: Player, reason: Ride.EndReason?): boolean
	local rider = riders[player]
	if rider == nil then
		return false
	end
	if rider.role == "Driving" then
		return finish(player, reason or "Exit", true)
	end
	return leavePassenger(player, reason or "Exit", true)
end

-- Données de glisse imposées (Types/Ride.RideStats ; Studio : MET_Debug "SnowmobileStats" ; l'APPELANT vérifie la
-- possession). nil = de nouveau celles de l'objet équipé dans la collection (SnowmobileRules.RideStatsFor).
function SnowmobileService.SetRideStats(player: Player, value: RideStats?)
	stats[player] = if value ~= nil then SnowmobileRules.SanitizeStats(value) else nil
	local session = sessions[player]
	if session then
		session.effect = SnowmobileRules.Effective(rideStatsOf(player), racing[player] == true)
		if not session.effect.passenger then
			dropPassenger(session, "Driver", true)
		end
		publishModel(session)
	end
end

-- Capacité de l'habillage (conducteur en route, hors course, recharge du serveur) : (true) ou (false, refus, secondes
-- à attendre si "Cooldown"). Élan : vitesse max relevée et poussée au pas suivant (SnowmobileRules.Step, toujours
-- bornée à HardMaxSpeed). Klaxon d'appel : AbilityUntil publié, rien d'autre côté serveur.
function SnowmobileService.UseAbility(player: Player): (boolean, ActionError?, number?)
	local rider = riders[player]
	local session = sessions[player]
	if rider == nil or rider.role ~= "Driving" or session == nil then
		return false, "Invalid", nil
	end
	if not SnowmobileService.Enabled(player) then
		return false, "Unavailable", nil
	end
	local now = os.clock()
	local ok, refusal, waitSeconds =
		SnowmobileRules.UseAbility(session.abilityState, session.ability, now, racing[player] == true)
	if not ok then
		return false, refusal :: ActionError?, waitSeconds
	end
	local spec = session.ability :: AbilitySpec
	if spec.kind == "Dash" then
		SnowmobileRules.StartBoost(session.drive, spec, now)
	end
	publishAbility(session)
	return true, nil, nil
end

-- Studio seulement : habillage imposé au PROCHAIN départ (identifiant de Config/Snowmobile.Skins ; nil = profil).
function SnowmobileService.SetDebugSkin(player: Player, skinId: unknown): boolean
	if not overridesAllowed() then
		return false
	end
	if skinId == nil then
		debugSkins[player] = nil
		return true
	end
	if typeof(skinId) ~= "string" or Snowmobile.Skins[skinId] == nil then
		return false
	end
	debugSkins[player] = skinId
	return true
end

-- Écran des habillages (2026-12-11) : choix SAUVEGARDÉ de l'habillage (nil = automatique, le plus rare possédé ;
-- "Origin" = modèle d'origine ; sinon un habillage peint POSSÉDÉ). La possession est lue dans le profil, jamais
-- fournie par le client. Appliqué au PROCHAIN départ. (true, nil) ou (false, "Unavailable" | "Invalid" | "Locked").
function SnowmobileService.EquipSkin(player: Player, skinId: unknown): (boolean, ActionError?)
	if not SnowmobileService.Enabled(player) then
		return false, "Unavailable"
	end
	local profile = PlayerDataService.GetProfile(player)
	local collection = if profile then (profile.Data :: any).collection else nil
	if typeof(collection) ~= "table" then
		return false, "Unavailable"
	end
	local value, refusal = SnowmobileSkinRules.Check(collection, skinId)
	if value == nil then
		return false, (refusal or "Invalid") :: ActionError
	end
	if collection.snowSkin ~= value then -- même choix : rien à sauvegarder (un double appui n'écrit rien)
		collection.snowSkin = value
		PlayerDataService.MarkDirty(player)
	end
	publishSkins(player)
	return true, nil
end

-- Le conducteur ouvre ou ferme sa place passager (DEC-097 point 27). Fermer fait descendre le passager ("Driver").
function SnowmobileService.SetSeatOpen(player: Player, open: boolean): boolean
	local session = sessions[player]
	if session == nil then
		return false
	end
	session.seatOpen = open == true
	if not session.seatOpen then
		dropPassenger(session, "Driver", true)
	end
	publishModel(session)
	return true
end

-- Course chronométrée en cours pour ce joueur (Services/RaceService.BeginRun / EndRun) : égalité, et pas de motoneige pendant la course.
function SnowmobileService.SetRacing(player: Player, value: boolean)
	racing[player] = if value == true then true else nil
	if value == true then
		local rider = riders[player]
		if rider and rider.role == "Driving" then
			finish(player, "Race", true)
		elseif rider then
			leavePassenger(player, "Race", true)
		end
	end
end

local function roleOf(player: Player): RideState
	local rider = riders[player]
	return if rider then rider.role else ""
end

function SnowmobileService.GetDebugState(player: Player): { [string]: any }
	local state: { [string]: any } = {
		enabled = SnowmobileService.Enabled(player),
		flag = Features.Snowmobile,
		override = overrides[player] == true,
		unlockTier = Snowmobile.Unlock.Tier,
		unlockProvisional = Snowmobile.Unlock.Provisional,
		tier = tierOf(player),
		unlocked = unlocked(player),
		ready = player:GetAttribute(PATTR.SnowmobileReady) == true,
		role = roleOf(player),
		racing = racing[player] == true,
		rideStats = rideStatsOf(player),
		rideStatsForced = stats[player] ~= nil,
		lastRide = lastRides[player],
		rejected = table.clone(rejected),
	}
	local session = sessions[player]
	if session then
		local drive = session.drive
		state.speed = math.round(drive.speed * 10) / 10
		state.maxSpeed = SnowmobileRules.MaxSpeed(session.effect)
		state.effect = table.clone(session.effect)
		state.position = drive.pos
		state.traveled = math.round(drive.traveled)
		state.maxStep = math.round(drive.maxStep * 100) / 100
		state.maxStepAllowed = SnowmobileRules.MaxStepStuds()
		state.lastStop = session.lastStop
		state.lastObstacle = SnowmobileObstacle.Describe(session.obstacles.lastBlock)
		state.lastProbed = SnowmobileObstacle.Describe(session.obstacles.last)
		state.lowPasses = session.obstacles.lowPasses
		state.passenger = if session.passenger then session.passenger.UserId else 0
		state.seatOpen = session.seatOpen
		state.skin = session.skin
		state.overlay = session.overlay
		state.ability = if session.ability then table.clone(session.ability) else nil
		local now = os.clock()
		state.abilityUses = session.abilityState.uses
		state.abilityReadyIn = math.max(0, math.round((session.abilityState.readyAt - now) * 10) / 10)
		state.boostFactor = math.round(SnowmobileRules.BoostFactor(drive, now) * 100) / 100
	end
	state.debugSkin = debugSkins[player]
	local profile = PlayerDataService.GetProfile(player)
	local collection = if profile then (profile.Data :: any).collection else nil
	state.skinChoice = SnowmobileSkinRules.ChoiceOf(collection)
	state.skinNext = SnowmobileSkinRules.ActiveOf(collection)
	state.skinsOwned = SnowmobileSkinRules.OwnedList(collection)
	return state
end

-- Relit tout de suite le déblocage et l'attribut SnowmobileReady (à appeler après avoir donné un objet de motoneige,
-- par exemple la motoneige « Pionnier » du pack ; sinon la boucle le voit en READY_REFRESH_SECONDS au plus).
function SnowmobileService.RefreshReady(player: Player)
	publishReady(player)
end

-- Studio seulement : drapeau et déblocage ignorés pour ce joueur (Play avant d'allumer Config/Features.Snowmobile).
function SnowmobileService.SetDebugOverride(player: Player, on: boolean): boolean
	if not overridesAllowed() then
		return false
	end
	overrides[player] = if on == true then true else nil
	publishReady(player)
	return true
end

-- Studio seulement : envoie l'intention (gâchette, direction) par la VRAIE Remote toutes les ResendSeconds pendant
-- `seconds` s, puis relâche.
function SnowmobileService.DebugDrive(player: Player, throttle: unknown, steer: unknown, seconds: unknown): boolean
	if not overridesAllowed() or typeof(seconds) ~= "number" or seconds ~= seconds or seconds <= 0 then
		return false
	end
	if not SnowmobileRules.IsValidDrive(throttle, steer) then
		return false
	end
	local stopAt = os.clock() + math.min(seconds, 120)
	task.spawn(function()
		while os.clock() < stopAt and sessions[player] ~= nil do
			Net.DebugDispatch(Network.Names.SnowmobileDrive, player, throttle, steer)
			task.wait(Snowmobile.ResendSeconds)
		end
		if sessions[player] ~= nil then
			Net.DebugDispatch(Network.Names.SnowmobileDrive, player, 0, 0)
		end
	end)
	return true
end

-- ===== Remotes =====

local function validateNoArgs(...: unknown): boolean
	return select("#", ...) == 0
end

local function onStart(player: Player)
	local ok, refusal = SnowmobileService.StartRide(player)
	if not ok then
		count(refusal or "Invalid")
	end
	sendResult(player, { action = "SnowmobileStart", ok = ok, error = refusal })
end

local function onDrive(player: Player, throttle: unknown, steer: unknown)
	local rider = riders[player]
	local session = sessions[player]
	if rider == nil or rider.role ~= "Driving" or session == nil then
		count("DriveIgnored")
		return
	end
	SnowmobileRules.Intent(session.drive, os.clock(), throttle :: number, steer :: number)
end

local function onExit(player: Player)
	if not SnowmobileService.Exit(player, "Exit") then
		sendResult(player, { action = "SnowmobileExit", ok = false, error = "Invalid" })
	end
end

local function onAbility(player: Player)
	local ok, refusal, waitSeconds = SnowmobileService.UseAbility(player)
	if not ok then
		count(refusal or "Invalid")
	end
	local session = sessions[player]
	sendResult(player, {
		action = "SnowmobileAbility",
		ok = ok,
		error = refusal,
		waitSeconds = waitSeconds,
		kind = if session and session.ability then session.ability.kind else nil,
	})
end

local function onSkinEquip(player: Player, skinId: unknown)
	local ok, refusal = SnowmobileService.EquipSkin(player, skinId)
	if not ok then
		count(`Skin{refusal or "Invalid"}`)
	end
	sendResult(player, {
		action = "SnowmobileSkinEquip",
		ok = ok,
		error = refusal,
		item = if ok and typeof(skinId) == "string" then skinId else nil,
	})
end

local function onSeat(player: Player, open: unknown)
	local ok = SnowmobileService.SetSeatOpen(player, open == true)
	if not ok then
		count("SeatIgnored")
	end
	sendResult(player, { action = "SnowmobileSeat", ok = ok, error = if ok then nil else "Invalid" })
end

local function validateSeat(open: unknown, ...: unknown): boolean
	return select("#", ...) == 0 and typeof(open) == "boolean"
end

local function onBoard(player: Player, driverUserId: unknown)
	-- S2-1 / S2-2 (QA du lot 8a37d72) : distance à la motoneige mesurée sur une position fiable (attente courte).
	if not MovementService.WaitPositionTrusted(player) then
		count("TooFar")
		sendResult(player, { action = "SnowmobileBoard", ok = false, error = "TooFar" })
		return
	end
	local ok, refusal = SnowmobileService.Board(player, driverUserId :: number)
	if not ok then
		count(refusal or "Invalid")
	end
	sendResult(player, { action = "SnowmobileBoard", ok = ok, error = refusal })
end

-- ===== Cycle de vie =====

local function watchPlayer(player: Player)
	if playerConnections[player] ~= nil then
		return
	end
	playerConnections[player] = {
		player.CharacterAdded:Connect(markCharacters),
		player.CharacterRemoving:Connect(markCharacters),
	}
	markCharacters()
	publishReady(player)
end

function SnowmobileService.Init()
	GroomerService.SetStartGuard(function(player: Player): boolean
		return riders[player] ~= nil
	end)
end

function SnowmobileService.Start()
	Net.OnServerEvent(Network.Names.SnowmobileStart, validateNoArgs, onStart)
	Net.OnServerEvent(Network.Names.SnowmobileDrive, SnowmobileRules.IsValidDrive, onDrive)
	Net.OnServerEvent(Network.Names.SnowmobileExit, validateNoArgs, onExit)
	Net.OnServerEvent(Network.Names.SnowmobileBoard, SnowmobileRules.IsValidBoard, onBoard)
	Net.OnServerEvent(Network.Names.SnowmobileSeat, validateSeat, onSeat)
	Net.OnServerEvent(Network.Names.SnowmobileAbility, SnowmobileRules.IsValidAbility, onAbility)
	Net.OnServerEvent(Network.Names.SnowmobileSkinEquip, SnowmobileSkinRules.IsValidRequest, onSkinEquip)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		publishReady(player)
	end)
	ValleyService.ValleyReleased:Connect(function(player: Player, _index: number)
		if not finish(player, "Released", false) then
			leavePassenger(player, "Released", false)
		end
	end)
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		if not finish(player, "Released", false) then
			leavePassenger(player, "Released", false)
		end
		stats[player] = nil
		racing[player] = nil
		overrides[player] = nil
		debugSkins[player] = nil
		lastRides[player] = nil
		for _, connection in playerConnections[player] or {} do
			connection:Disconnect()
		end
		playerConnections[player] = nil
		markCharacters()
		for key in friends do
			local low, high = string.match(key, "^(%-?%d+):(%-?%d+)$")
			if low == tostring(player.UserId) or high == tostring(player.UserId) then
				friends[key] = nil
			end
		end
	end)
	RunService.Heartbeat:Connect(onHeartbeat)
	-- Déblocage : le palier change à l'achat d'un ouvreur, l'objet « Pionnier » arrive à l'achat du pack. Relu toutes les
	-- READY_REFRESH_SECONDS (l'attribut n'est réécrit que s'il change) ; RefreshReady le relit tout de suite.
	task.spawn(function()
		while true do
			task.wait(READY_REFRESH_SECONDS)
			for _, player in Players:GetPlayers() do
				local ok, err = pcall(publishReady, player)
				if not ok then
					warn(`[Snowmobile] déblocage de {player.UserId} : {err}`)
				end
			end
		end
	end)
end

return SnowmobileService
