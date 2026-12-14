--!strict
-- SummitService : grand chalet du sommet construit bloc par bloc (DEC-057, DEC-059, DEC-060) : relief du replat et du sentier, portillon, jalons, pierre d'Émile, découverte serveur, indice de Marcel, plaques, achat des blocs, modèles (ou blocs de secours), échafaudages, trajets, déplacement, soirée, point d'apparition « Sommet ». Propriétaire : lead-luau-developer.
--
-- Spec : docs/design/GRAND_CHALET.md v1.1 (§2, §4, §5, §7). Règles PURES : Utilities/SummitRules (sauvegarde `gc`,
-- plaques, achat, découverte, trajets, soirée) et Utilities/SummitGeometry (relief, jalons, repère du chalet). Valeurs :
-- Config/EconomySummit (prix, prérequis, délais) et Config/Summit (géométrie). docs/TechnicalArchitecture.md §8 tricies.
--
-- Garanties (skill roblox-security-review) :
-- - SEUL écrivain du champ `gc` (un entier, GRAND_CHALET §7.2) et de `chalet.spawn` (point d'apparition ; la cabane
--   n'est pas encore branchée). Champ remplacé en un pas synchrone ; MarkDirty après chaque écriture.
-- - Achat (SummitBuy(block, site) ou PadBuy("Summit_<bloc>_<A|B>")) : profil chargé ("NotLoaded") ; SA vallée occupée
--   ("NotOwner" : un visiteur ou un collaborateur ne peut rien acheter, D8) ; quarantaine ("Maintenance") ;
--   SummitRules.CheckBuy (site découvert, bloc non possédé, prérequis, plaque parmi les 2 visibles, prix de la Config,
--   fonds) ; personnage à PlateReachStuds de la plaque (distance 3D SERVEUR, "TooFar"). « État avant argent » (comme
--   LookService / UpgradeService.BuyLook) : bit du bloc (et site pour la fondation) écrit AVANT le débit "Summit",
--   défait si le débit échoue. Ni démolition ni remboursement. XP : ProgressService.Refresh (record « Summit »).
-- - Découverte : AUCUNE Remote. Boucle serveur (1 / s) : sentier ouvert (télésiège d'Émile, 3 sections), site non
--   découvert, personnage DANS SA vallée à 15 studs à plat de la pierre d'Émile -> bit « découvert ».
-- - Indice de Marcel : secondes de jeu de la SESSION sentier ouvert, site non découvert ; une fois par session.
-- - Trajets (SummitTravel), déplacement (SummitMove), soirée (SummitParty), point d'apparition (SpawnChoose) :
--   contrôlés ici (SummitRules), débit de chaque Remote dans Types/Network, schéma dans Utilities/SummitRequests.
-- - Relief (Config/Summit.Relief) : modelé UNE fois au démarrage dans les 6 vallées (Terrain:FillBlock/FillCylinder),
--   jamais sauvegardé ; aucune zone du gabarit touchée (test SummitGeometry). Plaques, blocs et décor du sommet sont
--   posés dans la Station du joueur (vidée par ValleyService à son départ).
-- Lot 2 (2026-12-07) :
-- - Cinématiques de palier (découverte, chalet achevé ; jouées chez le client) : pendant
--   EconomySummit.CinematicLockSeconds après l'événement, achats (SummitBuy / PadBuy), trajets et déplacement sont
--   refusés "Busy" (horloge serveur, SummitRules.CinematicLocked). Le serveur ne sait pas si la cinématique a été passée.
-- - Suite VIP (bloc Suite) : compteur de secondes de station OUVERTE (StationService.IsOpen, sa vallée occupée), en
--   mémoire de session seulement (jamais hors ligne, repart de 0 à chaque session) ; relevé de l'attribut SERVEUR
--   IncomePerMinute (VisitorService ; DEC-162 : gains au guichet comptés à l'arrivée, même total que l'encaissement
--   en régime établi, les employés servant la file) toutes les Vip.SampleSeconds ; au seuil, UN crédit "Customer" de
--   SummitRules.VipPayout (moyenne des 10 relevés, bornée par RenownTier.OfflineRefCap) et l'hôte posé sur la terrasse
--   (modèle de visiteur P9, repli bloc gris SummitPlaceholder) pendant Vip.GuestSeconds. Aucune Remote.
-- - Plafond hors ligne : SummitService.OfflineMaxSeconds(player, base) ; OfflineService (lot V1-1, DEC-066) lit
--   directement SummitRules.OfflineMaxSeconds sur `gc` au chargement (même règle).
-- Restent hors de ce service : longue-vue et ambiance de soirée (client, SummitController), interface (ui-ux).
--
-- API publique (serveur) :
--   SummitService.BuyPad(player, padId, skipReach?): (ok, refus?, prix?, xp?)    -- PadService (Remote PadBuy)
--   SummitService.Buy(player, block, site, skipReach?): (ok, refus?, prix?, xp?)
--   SummitService.GetState(player): number?                                    -- `gc`
--   SummitService.OfflineMaxSeconds(player, base): number                      -- base + 30 min si chalet achevé
--   SummitService.GetDebugState(player): { [string]: any }                     -- MET_Debug "Summit"
--   SummitService.DiscoverForDebug / SetBlocksForDebug / ResetForDebug / HintForDebug / ForceTrailForDebug /
--   VipForDebug (Studio)
-- Remotes : SummitBuy, SummitTravel, SummitMove, SummitParty, SpawnChoose -> ActionResult. ProgressEvent :
-- SummitDiscovered, SummitHint, SummitBlock (count, block), SummitVip (cents). Attributs Player : SummitState,
-- SummitTrailOpen, SpawnChoice, SummitVipAt.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local BuildingModels = require(Shared.Utilities.BuildingModels)
local CharacterLooks = require(Shared.Utilities.CharacterLooks)
local ClientContract = require(Shared.Types.ClientContract)
local EconomySummit = require(Shared.Config.EconomySummit)
local LookRules = require(Shared.Utilities.LookRules)
local MultRules = require(Shared.Utilities.MultRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local PadModels = require(Shared.Utilities.PadModels)
local PadRules = require(Shared.Utilities.PadRules)
local RenownTier = require(Shared.Utilities.RenownTier)
local StreamingRules = require(Shared.Utilities.StreamingRules)
local Summit = require(Shared.Config.Summit)
local SummitGeometry = require(Shared.Utilities.SummitGeometry)
local SummitRequests = require(Shared.Utilities.SummitRequests)
local SummitRules = require(Shared.Utilities.SummitRules)
local AlphaRequests = require(Shared.Utilities.AlphaRequests)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)

local ChestBonusService = require(script.Parent.ChestBonusService)
local ConstructionService = require(script.Parent.ConstructionService)
local CustomerSpend = require(script.Parent.CustomerSpend)
local EconomyService = require(script.Parent.EconomyService)
local GroomerService = require(script.Parent.GroomerService)
local MovementService = require(script.Parent.MovementService)
local PlayEvents = require(script.Parent.PlayEvents)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)
local StationService = require(script.Parent.StationService)
local TelemetryService = require(script.Parent.TelemetryService)
local TeleportStream = require(script.Parent.TeleportStream)
local UpgradeService = require(script.Parent.UpgradeService)
local V1Service = require(script.Parent.V1Service)
local ValleyService = require(script.Parent.ValleyService)
local VisitorService = require(script.Parent.VisitorService)

type ActionResult = ClientContract.ActionResult

local PATTR = ClientContract.PlayerAttributes
local PADATTR = ClientContract.PadAttributes
local SATTR = ClientContract.SummitAttributes
local S = World.StudsPerMeter
local IS_STUDIO = RunService:IsStudio()
local RAY_ABOVE = 160 -- studs au-dessus de la hauteur prévue d'où part un rayon vers le sol
local RAY_LENGTH = 420
local ROOT_LIFT = 5 -- studs : racine du personnage au-dessus du sol à l'arrivée d'un trajet
local CHALET_BOX = { center = Vector3.new(0, 25, 0), size = Vector3.new(64, 52, 48) } -- emprise complète du chalet
local PLACEHOLDER_COLOR = Color3.fromRGB(150, 112, 78) -- bois (2026-12-08 : plus de bloc gris transparent « fantôme »)

type Session = {
	index: number,
	folder: Folder, -- Station/Summit : blocs, temporaires, décor du sentier
	blocks: { [string]: Model },
	temporaries: { Model },
	plates: { [string]: Model }, -- dans la Station (lues par le client comme les plaques du Réveil)
	gate: Model?,
	gateOpen: boolean?,
	signpost: Model?,
	trailOpen: boolean,
	forcedTrail: boolean, -- Studio : sentier ouvert sans le télésiège
	openSeconds: number,
	hinted: boolean,
	lastTravelAt: number?,
	groundY: { [number]: number }, -- par site : hauteur locale (studs) du sol au centre de l'emplacement
	-- Lot 2 (mémoire de session seulement) :
	lockedUntil: number?, -- os.clock() : fin de la fenêtre d'une cinématique de palier
	vipSeconds: number, -- secondes de station ouverte depuis le dernier hôte (suite VIP)
	vipSamples: { number }, -- relevés IncomePerMinute (centimes / min)
	vipSampleIn: number, -- secondes avant le prochain relevé
	vipGuest: Model?,
	vipGuestUntil: number, -- os.clock()
}

local SummitService = {}

local sessions: { [Player]: Session } = {}
local reliefDone = false
local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include

-- ===== Outils =====

local function profileData(player: Player): any
	local profile = PlayerDataService.GetProfile(player)
	return if profile then profile.Data else nil
end

local function sendResult(player: Player, result: ActionResult)
	Net.FireClient(Network.Names.ActionResult, player, result)
end

local function fireProgress(player: Player, event: { [string]: any })
	Net.FireClient(Network.Names.ProgressEvent, player, event)
end

-- Hauteur prévue du replat de la vallée `index` (studs au-dessus de son Origin ; relief-3 : une par vallée). Sert de
-- départ aux rayons et de repli sans terrain.
local function plateauLocalY(index: number): number
	return SummitGeometry.PlateauHeight(index) * S
end

-- Rayon vertical sur le TERRAIN seulement, au point local `p` (studs) de la vallée, à partir de `hintY` + RAY_ABOVE.
-- Renvoie la hauteur LOCALE (studs au-dessus de l'Origin) du sol, nil sans terrain.
local function groundLocalY(index: number, p: Vector2, hintY: number): number?
	local origin = ValleyService.GetOriginCFrame(index)
	if origin == nil then
		return nil
	end
	local start = origin:PointToWorldSpace(Vector3.new(p.X, hintY + RAY_ABOVE, p.Y))
	local result = Workspace:Raycast(start, Vector3.new(0, -RAY_LENGTH, 0), terrainParams)
	if result == nil then
		return nil
	end
	return origin:PointToObjectSpace(result.Position).Y
end

-- Modèle de l'Art « Dossier/Nom » ; si le dossier diffère, recherche du nom dans tout MET_Assets.
local function findAsset(path: string): Instance?
	local found = BuildingModels.FindAsset(path)
	if found then
		return found
	end
	local name = string.match(path, "([%w_]+)$")
	local root = ReplicatedStorage:FindFirstChild("MET_Assets")
	local any = if root and name then root:FindFirstChild(name, true) else nil
	if any and (any:IsA("Model") or any:IsA("BasePart")) then
		return any
	end
	return nil
end

local function anchorAll(root: Instance)
	if root:IsA("BasePart") then
		root.Anchored = true
		root.CanTouch = false
	end
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanTouch = false
		end
	end
end

local function newPart(name: string, size: Vector3, cframe: CFrame, parent: Instance, props: { [string]: any }?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Anchored = true
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = Enum.Material.SmoothPlastic
	for key, value in props or {} do
		(part :: any)[key] = value
	end
	part.Parent = parent
	return part
end

-- Copie d'un modèle de l'Art posée à `cframe` (pivot au sol) dans un Model nommé ; nil si l'asset manque.
local function placeAsset(path: string, name: string, cframe: CFrame): Model?
	local asset = findAsset(path)
	if asset == nil then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = name
	local copy = asset:Clone()
	anchorAll(copy)
	copy.Parent = model
	if copy:IsA("Model") then
		copy:PivotTo(cframe)
	elseif copy:IsA("BasePart") then
		copy.CFrame = cframe * CFrame.new(0, copy.Size.Y / 2, 0)
	end
	model.WorldPivot = cframe
	return model
end

-- Bloc de secours (§6.2) : boîtes grises de la bonne taille, sans collision, en attendant l'import de l'Art.
local function placeholderModel(
	name: string,
	boxes: { Summit.SummitBox },
	cframe: CFrame,
	interior: boolean,
	solid: boolean?
): Model
	local model = Instance.new("Model")
	model.Name = name
	for k, entry in boxes do
		newPart(`Box{k}`, entry.size, cframe * CFrame.new(entry.center), model, {
			Color = PLACEHOLDER_COLOR,
			Material = Enum.Material.WoodPlanks,
			-- 2026-12-08 (test PS5, bloc 7/11) : un bloc acheté sans modèle importé restait gris et transparent, comme
			-- un aperçu. Il est maintenant plein (bois), en attendant les modèles de l'Art (blocs 4 à 11).
			Transparency = 0,
			-- 2026-12-13 (tests des amis : on traversait les blocs 4 à 11, la caméra aussi) : les blocs de secours du grand
			-- chalet sont SOLIDES (collision et caméra) en attendant les modèles de l'Art ; rustine validée par le créateur.
			-- Les autres boîtes de secours (temporaires, hôte VIP) restent sans collision.
			CanCollide = solid == true,
			CanQuery = solid == true,
			CastShadow = not interior,
		})
	end
	model.WorldPivot = cframe
	model:SetAttribute(SATTR.Placeholder, true)
	return model
end

-- ===== Repères =====

local function chaletLocal(session: Session, site: number): CFrame?
	local spotId = Summit.Sites[site]
	local spot = if spotId then ValleyTemplate.Emplacements[spotId] else nil
	if spot == nil then
		return nil
	end
	local ground = session.groundY[site]
	if ground == nil then
		local plateauY = plateauLocalY(session.index)
		ground = groundLocalY(session.index, Vector2.new(spot.x * S, spot.z * S), plateauY) or plateauY
		session.groundY[site] = ground
	end
	return SummitGeometry.ChaletLocalFrame(site, ground, S)
end

local function chaletWorld(session: Session, site: number): CFrame?
	local origin = ValleyService.GetOriginCFrame(session.index)
	local localFrame = chaletLocal(session, site)
	if origin == nil or localFrame == nil then
		return nil
	end
	return origin * localFrame
end

local function cairnWorld(index: number): Vector3?
	local origin = ValleyService.GetOriginCFrame(index)
	if origin == nil then
		return nil
	end
	local p = Summit.Cairn * S
	local plateauY = plateauLocalY(index)
	local y = groundLocalY(index, p, plateauY) or plateauY
	return origin:PointToWorldSpace(Vector3.new(p.X, y, p.Y))
end

-- CFrame d'arrivée d'un trajet « Y aller » (racine du personnage), regard vers le chalet.
local function arrivalCFrame(index: number): CFrame?
	local origin = ValleyService.GetOriginCFrame(index)
	if origin == nil then
		return nil
	end
	local p = Summit.Arrival * S
	local plateauY = plateauLocalY(index)
	local y = groundLocalY(index, p, plateauY) or plateauY
	local at = Vector3.new(p.X, y + ROOT_LIFT, p.Y)
	local facing = Vector3.new(Summit.ArrivalFacing.X, 0, Summit.ArrivalFacing.Y)
	return origin * CFrame.lookAt(at, at + facing)
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root else nil
end

-- Personnages (tous les joueurs) dans une des boîtes (repère du chalet) déplacés à la sortie, regard vers l'extérieur.
local function eject(chalet: CFrame, boxes: { Summit.SummitBox })
	if #boxes == 0 then
		return
	end
	local exit = chalet * CFrame.new(Summit.ExitPoint + Vector3.new(0, ROOT_LIFT, 0))
	local away = chalet:VectorToWorldSpace(Vector3.new(0, 0, -1))
	for _, other in Players:GetPlayers() do
		local root = rootOf(other)
		local character = other.Character
		if root and character then
			local p = chalet:PointToObjectSpace(root.Position)
			for _, entry in boxes do
				local d = p - entry.center
				local half = entry.size / 2
				if
					math.abs(d.X) <= half.X + 1
					and math.abs(d.Z) <= half.Z + 1
					and d.Y <= half.Y + 6
					and d.Y >= -half.Y - 4
				then
					character:PivotTo(CFrame.lookAt(exit.Position, exit.Position + away))
					MovementService.NoteTeleport(other) -- SEC-01 : déplacement du serveur annoncé au contrôle de vitesse (sinon : saut non annoncé, retour forcé).
					break
				end
			end
		end
	end
end

-- ===== Décor du sentier (jalons, pierre d'Émile, portillon, poteau) =====

local function placeProp(
	path: string,
	name: string,
	cframe: CFrame,
	size: Vector3,
	color: Color3,
	parent: Instance
): Model
	local model = placeAsset(path, name, cframe)
	if model == nil then
		model = Instance.new("Model")
		model.Name = name
		newPart("Body", size, cframe * CFrame.new(0, size.Y / 2, 0), model, {
			Color = color,
			Material = Enum.Material.Wood,
			CanCollide = true,
		})
		model.WorldPivot = cframe
	end
	model.Parent = parent
	return model
end

local function setGate(session: Session, open: boolean)
	local gate = session.gate
	if gate == nil or session.gateOpen == open then
		return
	end
	session.gateOpen = open
	gate:SetAttribute("Open", open)
	-- Modèle de l'Art : 2 poses (enfants « Closed » / « Open »), sinon chaîne de repli.
	local closed, opened = gate:FindFirstChild("Closed", true), gate:FindFirstChild("Open", true)
	if closed or opened then
		for _, pose in { closed, opened } do
			if pose then
				local visible = (pose == opened) == open
				for _, part in pose:GetDescendants() do
					if part:IsA("BasePart") then
						part.Transparency = if visible then 0 else 1
						part.CanCollide = visible
					end
				end
			end
		end
		return
	end
	local chain = gate:FindFirstChild("Chain")
	if chain and chain:IsA("BasePart") then
		chain.Transparency = if open then 1 else 0
		chain.CanCollide = not open
	end
end

local function buildTrail(session: Session)
	local origin = ValleyService.GetOriginCFrame(session.index)
	if origin == nil then
		return
	end
	local props = Instance.new("Folder")
	props.Name = "Trail"
	props.Parent = session.folder
	-- Jalons (≈ 20, tête rouge) : visibles avant la découverte, ils invitent à monter (§2.2).
	local plateauY = plateauLocalY(session.index)
	for k, pole in SummitGeometry.Poles(S, session.index) do
		local p = pole.at * S
		local hint = if pole.height then pole.height * S else plateauY
		local y = groundLocalY(session.index, p, hint)
		if y then
			local cf = origin * CFrame.new(p.X, y - 0.5, p.Y)
			local model =
				placeProp(Summit.PoleAsset, `Pole{k}`, cf, Summit.PoleSize, Color3.fromRGB(122, 84, 52), props)
			if model:FindFirstChild("Body") then
				newPart("Head", Vector3.new(0.8, 0.8, 0.8), cf * CFrame.new(0, Summit.PoleSize.Y, 0), model, {
					Color = Color3.fromRGB(196, 40, 28),
					CanCollide = false,
				})
			end
		end
	end
	-- Pierre d'Émile (cairn) : s'en approcher suffit (aucun bouton).
	local cairn = Summit.Cairn * S
	local cairnY = groundLocalY(session.index, cairn, plateauY) or plateauY
	local cairnModel = placeProp(
		Summit.CairnAsset,
		"Cairn",
		origin * CFrame.new(cairn.X, cairnY, cairn.Y),
		Summit.CairnSize,
		Color3.fromRGB(120, 120, 126),
		props
	)
	local body = cairnModel:FindFirstChild("Body")
	if body and body:IsA("BasePart") then
		body.Material = Enum.Material.Slate
	end
	-- Portillon de la gare du haut, en travers du départ du sentier ; ouvert quand le télésiège d'Émile est réparé.
	local a, b = Summit.Trail[1], Summit.Trail[2]
	local gateAt = Summit.Gate * S
	local gateY = groundLocalY(session.index, gateAt, 0) or 0
	local dir = (b - a).Unit
	local gateLocal =
		CFrame.lookAt(Vector3.new(gateAt.X, gateY, gateAt.Y), Vector3.new(gateAt.X + dir.X, gateY, gateAt.Y + dir.Y))
	local gateCFrame = origin * gateLocal
	local gate = placeAsset(Summit.GateAsset, "Gate", gateCFrame)
	if gate == nil then
		local fallback = Instance.new("Model")
		fallback.Name = "Gate"
		local half = Summit.GateSize.X / 2
		for k, x in { -half, half } do
			newPart(
				`Post{k}`,
				Vector3.new(0.6, Summit.GateSize.Y, 0.6),
				gateCFrame * CFrame.new(x, Summit.GateSize.Y / 2, 0),
				fallback,
				{
					Color = Color3.fromRGB(90, 62, 40),
					Material = Enum.Material.Wood,
				}
			)
		end
		newPart(
			"Chain",
			Vector3.new(Summit.GateSize.X, 0.3, 0.3),
			gateCFrame * CFrame.new(0, Summit.GateSize.Y * 0.6, 0),
			fallback,
			{
				Color = Color3.fromRGB(60, 62, 66),
				Material = Enum.Material.Metal,
			}
		)
		fallback.WorldPivot = gateCFrame
		gate = fallback
	end
	local gateModel = gate :: Model
	gateModel.Parent = props
	session.gate = gateModel
	session.gateOpen = nil
	setGate(session, session.trailOpen)
end

-- Poteau « Redescendre » sur le replat (après la découverte seulement : rien ne signale le site avant).
local function ensureSignpost(session: Session, discovered: boolean)
	if not discovered then
		if session.signpost then
			session.signpost:Destroy()
			session.signpost = nil
		end
		return
	end
	if session.signpost and session.signpost.Parent then
		return
	end
	local origin = ValleyService.GetOriginCFrame(session.index)
	if origin == nil then
		return
	end
	local p = (Summit.Arrival + Summit.SignpostOffset) * S
	local plateauY = plateauLocalY(session.index)
	local y = groundLocalY(session.index, p, plateauY) or plateauY
	local cf = origin * CFrame.new(p.X, y, p.Y)
	local post = Instance.new("Model")
	post.Name = "Signpost"
	newPart("Post", Vector3.new(0.5, 6, 0.5), cf * CFrame.new(0, 3, 0), post, {
		Color = Color3.fromRGB(90, 62, 40),
		Material = Enum.Material.Wood,
	})
	newPart("Board", Vector3.new(3, 0.8, 0.2), cf * CFrame.new(0.9, 5, 0), post, {
		Color = Color3.fromRGB(196, 40, 28),
		Material = Enum.Material.Wood,
		CanCollide = false,
	})
	post.WorldPivot = cf
	post:SetAttribute("SummitTravel", "Down")
	post.Parent = session.folder
	session.signpost = post
end

-- ===== Blocs, temporaires, effets =====

local function addEmitters(model: Model, chalet: CFrame, id: string)
	local function anchorAt(name: string): Attachment
		local found = model:FindFirstChild(name, true)
		if found and found:IsA("Attachment") then
			return found
		end
		local holder =
			newPart(`{name}Anchor`, Vector3.new(0.2, 0.2, 0.2), chalet * CFrame.new(Summit.Emitters[name]), model, {
				Transparency = 1,
				CanCollide = false,
				CanQuery = false,
				CastShadow = false,
			})
		local attachment = Instance.new("Attachment")
		attachment.Name = name
		attachment.Parent = holder
		return attachment
	end
	local function smoke(attachment: Attachment, color: Color3, rate: number)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "MET_Smoke"
		emitter.Color = ColorSequence.new(color)
		emitter.Rate = rate
		emitter.Lifetime = NumberRange.new(5, 8)
		emitter.Speed = NumberRange.new(3, 5)
		emitter.SpreadAngle = Vector2.new(12, 12)
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 9) })
		emitter.Transparency =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
		emitter.LightInfluence = 1
		emitter.Parent = attachment
	end
	if id == "Chimneys" then
		smoke(anchorAt("Smoke_1"), Color3.fromRGB(205, 205, 210), 3)
		smoke(anchorAt("Smoke_2"), Color3.fromRGB(205, 205, 210), 3)
	elseif id == "Spa" then
		smoke(anchorAt("Steam"), Color3.fromRGB(245, 248, 252), 5)
	elseif id == "Lounge" then
		local light = Instance.new("PointLight")
		light.Name = "MET_Hearth"
		light.Color = Color3.fromRGB(255, 182, 92) -- #FFB65C (Art Bible §1)
		light.Range = 18
		light.Brightness = 1.6
		light.Parent = anchorAt("Hearth")
	end
end

-- Pose le modèle d'un bloc (Art ou secours) ; `appearAt` > 0 : effet d'apparition joué par les clients.
local function placeBlock(session: Session, index: number, chalet: CFrame, appearAt: number)
	local block = EconomySummit.Blocks[index]
	local geometry = Summit.Blocks[block.id]
	if geometry == nil or session.blocks[block.id] then
		return
	end
	local name = `Block_{block.id}`
	local model = placeAsset(geometry.asset, name, chalet)
	if model == nil then
		model = placeholderModel(name, geometry.placeholder, chalet, geometry.interior, true)
	end
	local m = model :: Model
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	m:SetAttribute(SATTR.Block, block.id)
	m:SetAttribute(SATTR.Appear, geometry.appear)
	m:SetAttribute(SATTR.AppearAt, appearAt)
	addEmitters(m, chalet, block.id)
	m.Parent = session.folder
	session.blocks[block.id] = m
end

local function clearTemporaries(session: Session)
	for _, model in session.temporaries do
		model:Destroy()
	end
	table.clear(session.temporaries)
end

local function syncTemporaries(session: Session, gc: number, chalet: CFrame?)
	if not SummitRules.TemporariesVisible(gc) or chalet == nil then
		clearTemporaries(session)
		return
	end
	if #session.temporaries > 0 then
		return
	end
	for k, temporary in Summit.Temporaries do
		local cf = chalet * temporary.cframe
		local model = placeAsset(temporary.asset, `Temp{k}`, cf)
		if model == nil then
			model = placeholderModel(
				`Temp{k}`,
				{ { center = Vector3.new(0, temporary.size.Y / 2, 0), size = temporary.size } },
				cf,
				false
			)
		end
		local m = model :: Model
		m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		m.Parent = session.folder
		table.insert(session.temporaries, m)
	end
end

local function clearBlocks(session: Session)
	for _, model in session.blocks do
		model:Destroy()
	end
	table.clear(session.blocks)
	clearTemporaries(session)
end

-- ===== Plaques (Station/Pad_Summit_<bloc>_<A|B>, lues par le client comme les plaques du Réveil) =====

local function syncPlates(player: Player, session: Session, gc: number)
	local station = ValleyService.GetStationFolder(session.index)
	local wanted: { [string]: SummitRules.Plate } = {}
	local data = profileData(player)
	-- Test PS5 du 14/12 (option A cachée) : blocs d'un palier fermé ni posés ni vendus.
	for _, entry in SummitRules.Visible(gc, if data then MultRules.OpenTier(data) else nil) do
		wanted[entry.padId] = entry
	end
	for padId, model in session.plates do
		if wanted[padId] == nil or model.Parent == nil then
			model:Destroy()
			session.plates[padId] = nil
		end
	end
	if station == nil then
		return
	end
	for padId, entry in wanted do
		if session.plates[padId] == nil then
			local chalet = chaletWorld(session, entry.site)
			local geometry = Summit.Blocks[entry.block.id]
			if chalet and geometry then
				local model = PadModels.CreatePad("Work", chalet * CFrame.new(geometry.plate))
				model.Name = `Pad_{padId}`
				model:SetAttribute(PADATTR.PadId, padId)
				model:SetAttribute(PADATTR.OwnerUserId, player.UserId)
				model:SetAttribute(PADATTR.Lane, "Work")
				local price = SummitRules.BlockPrice(entry.index) -- DEC-172 / DEC-173 (lot 3) : prix d'achat
				model:SetAttribute(PADATTR.Price, price)
				model:SetAttribute(PADATTR.HoldSeconds, LookRules.HoldSeconds(price))
				model:SetAttribute(PADATTR.Icon, "Chalet") -- icône « Grand chalet » (Icons.Chalet)
				model:SetAttribute(PADATTR.State, "Open")
				model:SetAttribute(PADATTR.Condition, "")
				model:SetAttribute(PADATTR.Size, PadRules.Side.Work)
				model:SetAttribute(SATTR.Block, entry.block.id)
				model.Parent = station
				session.plates[padId] = model
			end
		end
	end
end

local function clearPlates(session: Session)
	for _, model in session.plates do
		model:Destroy()
	end
	table.clear(session.plates)
end

-- ===== État publié =====

local function publish(player: Player)
	local data = profileData(player)
	if data == nil then
		return
	end
	player:SetAttribute(PATTR.SummitState, data.gc)
	-- Lot V1-3 : « Chalet » = apparition à la cabane dans les arbres (V1Service, bit 20 de `v1`).
	player:SetAttribute(PATTR.SpawnChoice, if V1Service.GetSpawnTreehouse(player) then "Chalet" else data.chalet.spawn)
	local session = sessions[player]
	player:SetAttribute(PATTR.SummitTrailOpen, if session then session.trailOpen else false)
end

-- Reconstruit tout le sommet du joueur à partir de `gc` (occupation de la vallée, déplacement, remise à zéro Studio).
local function rebuild(player: Player)
	local session = sessions[player]
	local data = profileData(player)
	if session == nil or data == nil then
		return
	end
	clearBlocks(session)
	clearPlates(session)
	local gc = data.gc
	local chalet = if SummitRules.Count(gc) > 0 then chaletWorld(session, SummitRules.Site(gc)) else nil
	if chalet then
		for index = 1, SummitRules.BlockCount do
			if SummitRules.Has(gc, index) then
				placeBlock(session, index, chalet, 0)
			end
		end
	end
	syncTemporaries(session, gc, chalet)
	syncPlates(player, session, gc)
	ensureSignpost(session, SummitRules.IsDiscovered(gc))
	publish(player)
end

local function setGc(player: Player, data: any, gc: number)
	data.gc = gc
	PlayerDataService.MarkDirty(player)
	player:SetAttribute(PATTR.SummitState, gc)
end

-- ===== Sentier, découverte, indice =====

local function trailOpenFor(player: Player, session: Session): boolean
	if session.forcedTrail then
		return true
	end
	local id = UpgradeService.FirstOfKind(player, EconomySummit.GateLiftKind)
	if id == nil then
		return false
	end
	local lines = UpgradeService.GetLines(player, `o{id}`)
	return SummitRules.TrailOpen(if lines then lines[EconomySummit.GateLine] else nil)
end

local function refreshTrail(player: Player)
	local session = sessions[player]
	if session == nil then
		return
	end
	local open = trailOpenFor(player, session)
	if open ~= session.trailOpen then
		session.trailOpen = open
		player:SetAttribute(PATTR.SummitTrailOpen, open)
	end
	setGate(session, open)
end

local function discover(player: Player, session: Session, data: any)
	-- Cinématique de palier « SummitDiscovery » jouée chez le client : achats et trajets refusés pendant ce temps.
	session.lockedUntil = os.clock() + EconomySummit.CinematicLockSeconds
	setGc(player, data, SummitRules.WithDiscovered(data.gc))
	syncPlates(player, session, data.gc)
	ensureSignpost(session, true)
	fireProgress(player, { kind = "SummitDiscovered", count = 0 })
	fireProgress(player, { kind = "PadsChanged" }) -- plaques des fondations (A et B) : guide et invites relus
	print(`[Summit] {player.UserId} découvre le replat d'Émile (vallée {session.index})`)
end

-- ===== Suite VIP (lot 2, spec §5.1, §7.3) =====

local function clearVipGuest(session: Session)
	local guest = session.vipGuest
	if guest then
		guest:Destroy()
		session.vipGuest = nil
	end
end

-- Hôte posé sur la terrasse (regard vers la vallée), modèle de visiteur P9 « Tourist » ou repli gris (SummitPlaceholder).
local function placeVipGuest(session: Session, gc: number)
	clearVipGuest(session)
	local chalet = chaletWorld(session, SummitRules.Site(gc))
	if chalet == nil then
		return
	end
	local cf = chalet * CFrame.new(Summit.VipGuest)
	local path = CharacterLooks.VisitorAsset("Tourist")
	local model = if path then placeAsset(path, "VipGuest", cf) else nil
	if model then
		-- Pivot d'un personnage = son centre : pieds reposés au sol de la place.
		local box, size = model:GetBoundingBox()
		model:PivotTo(model:GetPivot() + Vector3.new(0, cf.Y - (box.Y - size.Y / 2), 0))
	else
		local size = Summit.VipGuestSize
		model = placeholderModel("VipGuest", { { center = Vector3.new(0, size.Y / 2, 0), size = size } }, cf, false)
	end
	local guest = model :: Model
	guest.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	guest:SetAttribute(SATTR.VipGuest, true)
	guest.Parent = session.folder
	session.vipGuest = guest
	session.vipGuestUntil = os.clock() + EconomySummit.Vip.GuestSeconds
end

-- Un hôte arrive : UN crédit "Customer" (référence bornée), hôte visible, événement d'affichage. Renvoie le montant.
local function payVip(player: Player, session: Session, data: any): number
	-- Relecture QA MA6 : plafond du palier pour un profil v18 (courbe B), garde-fou actuel sinon.
	local base = SummitRules.VipPayout(session.vipSamples, RenownTier.OfflineRefCap(data))
	-- COFFRES_V7 §20.4 (m3) : radio, affiche et soir s'appliquent aussi à l'hôte VIP (relevés IncomePerMinute = recette
	-- de la simulation AVANT ces facteurs : aucun double compte). 1 drapeaux ItemsV7 et Evenings éteints.
	-- Lot 2 (DEC-172/173) : × achats multiplicatifs (drapeau éteint : SpendRules.Apply d'avant, inchangé).
	local cents = CustomerSpend.ApplyItems(player, base)
	-- DEC-107 G (mesure seulement) : SKU annoncé avant le crédit, montant réellement crédité (relecture QA AN-02, m1).
	if
		cents > 0
		and not TelemetryService.WithCustomerNote(player, { sku = "Customer:SummitVip" }, function()
			return EconomyService.Credit(player, cents, "Customer")
		end)
	then
		cents = 0
	end
	placeVipGuest(session, data.gc)
	player:SetAttribute(PATTR.SummitVipAt, Workspace:GetServerTimeNow())
	fireProgress(player, { kind = "SummitVip", cents = cents })
	print(`[Summit] {player.UserId} : hôte de la suite VIP, {cents} c ({#session.vipSamples} relevé(s))`)
	return cents
end

local function vipTick(player: Player, session: Session, data: any, dt: number)
	if session.vipGuest and os.clock() >= session.vipGuestUntil then
		clearVipGuest(session)
	end
	if not SummitRules.HasPerk(data.gc, "Vip") then
		return
	end
	session.vipSampleIn -= dt
	if session.vipSampleIn <= 0 then
		session.vipSampleIn = EconomySummit.Vip.SampleSeconds
		local income = player:GetAttribute(PATTR.IncomePerMinute)
		session.vipSamples =
			SummitRules.PushSample(session.vipSamples, if typeof(income) == "number" then income else 0)
	end
	local seconds, due = SummitRules.VipStep(session.vipSeconds, StationService.IsOpen(player), dt)
	session.vipSeconds = seconds
	if due then
		payVip(player, session, data)
	end
end

local function tick(player: Player, session: Session, dt: number)
	local data = profileData(player)
	if data == nil or not ValleyService.IsOccupiedBy(player) then
		return
	end
	refreshTrail(player)
	vipTick(player, session, data, dt)
	if SummitRules.IsDiscovered(data.gc) or not session.trailOpen then
		return
	end
	local root = rootOf(player)
	local here = ValleyService.GetCharacterLocal(player)
	if root == nil or here == nil then
		return
	end
	session.openSeconds += dt
	local cairn = cairnWorld(session.index)
	-- S2-1 / S2-2 (QA du lot 8a37d72) : découverte de la pierre seulement sur une position fiable (relevé suivant sinon).
	if cairn and MovementService.IsPositionTrusted(player) then
		local horizontal = (here - Summit.Cairn * S).Magnitude
		local vertical = root.Position.Y - cairn.Y - 3
		if
			SummitRules.CanDiscover({
				trailOpen = session.trailOpen,
				discovered = false,
				ownValley = true,
				horizontal = horizontal,
				vertical = vertical,
			})
		then
			discover(player, session, data)
			return
		end
	end
	if SummitRules.HintDue(session.openSeconds, false, session.hinted) then
		session.hinted = true
		fireProgress(player, { kind = "SummitHint" })
		print(`[Summit] {player.UserId} : indice de Marcel ({math.floor(session.openSeconds)} s sentier ouvert)`)
	end
end

-- ===== Achat =====

function SummitService.Buy(
	player: Player,
	blockArg: unknown,
	siteArg: unknown,
	skipReach: boolean?
): (boolean, any, number?, number?)
	local data = profileData(player)
	if data == nil then
		return false, "NotLoaded", nil, nil
	end
	local session = sessions[player]
	if session == nil or not ValleyService.IsOccupiedBy(player) then
		return false, "NotOwner", nil, nil
	end
	if ConstructionService.IsInMaintenance(player) then
		return false, "Maintenance", nil, nil
	end
	if SummitRules.CinematicLocked(os.clock(), session.lockedUntil) then
		return false, "Busy", nil, nil
	end
	-- DEC-136 point 2 : bon de −20 % des coffres (ÉTEINT au lancement : prix et solde inchangés).
	local ok, refusal, price, site = SummitRules.CheckBuy(
		data.gc,
		blockArg,
		siteArg,
		ChestBonusService.CouponBalance(player, data.cents),
		MultRules.OpenTier(data) -- test PS5 du 14/12 : palier fermé refusé "Locked"
	)
	if not ok or price == nil or site == nil then
		return false, refusal, price, nil
	end
	local index = blockArg :: number
	local block = EconomySummit.Blocks[index]
	local geometry = Summit.Blocks[block.id]
	local chalet = chaletWorld(session, site)
	if chalet == nil or geometry == nil then
		return false, "Invalid", price, nil
	end
	local root = rootOf(player)
	local plate = (chalet * CFrame.new(geometry.plate)).Position + Vector3.new(0, 3, 0)
	if skipReach ~= true and (root == nil or (root.Position - plate).Magnitude > EconomySummit.PlateReachStuds) then
		return false, "TooFar", price, nil
	end
	-- État avant argent : bloc (et site) écrits AVANT le débit, défaits si le débit échoue.
	local before = data.gc
	local marked = SummitRules.WithBlock(SummitRules.WithSite(before, site), index)
	data.gc = marked
	local paid = ChestBonusService.CouponPrice(player, price)
	if not EconomyService.TryDebit(player, paid, "Summit") then
		if data.gc == marked then
			data.gc = before
		end
		return false, "Funds", price, nil
	end
	ChestBonusService.UseCoupon(player, price, paid)
	price = paid
	PlayerDataService.MarkDirty(player)
	player:SetAttribute(PATTR.SummitState, marked)
	if SummitRules.CompletedBy(before, marked) then
		-- Cinématique de palier « SummitComplete » jouée chez le client.
		session.lockedUntil = os.clock() + EconomySummit.CinematicLockSeconds
	end
	-- Personnages hors de l'emprise du bloc, puis le bloc apparaît (effet joué par les clients).
	eject(chalet, geometry.clear)
	-- Bloc de secours solide (2026-12-13) : personne ne doit rester pris dans son volume.
	eject(chalet, geometry.placeholder)
	placeBlock(session, index, chalet, Workspace:GetServerTimeNow())
	syncTemporaries(session, marked, chalet)
	syncPlates(player, session, marked)
	local xp = ProgressService.Refresh(player)
	local count = SummitRules.Count(marked)
	fireProgress(player, { kind = "SummitBlock", count = count, block = block.id })
	-- Lot G1 : bloc du grand chalet (QUETES_V2 QJ23, QH13).
	PlayEvents.Emit(player, "ChaletBlockBought")
	PlayEvents.Emit(player, "BigStepBought")
	fireProgress(player, { kind = "PadsChanged" })
	print(`[Summit] {player.UserId} : bloc {block.id} ({price} c), {count} / {SummitRules.BlockCount}, site {site}`)
	return true, nil, price, xp
end

function SummitService.BuyPad(player: Player, padId: string, skipReach: boolean?): (boolean, any, number?, number?)
	local index, site = SummitRules.ParsePadId(padId)
	if index == nil or site == nil then
		return false, "Invalid", nil, nil
	end
	-- Après la fondation, le site d'une plaque doit être celui du chalet (CheckBuy ignore le site : on le compare ici).
	local data = profileData(player)
	if data and SummitRules.Count(data.gc) > 0 and SummitRules.Site(data.gc) ~= site then
		return false, "Locked", nil, nil
	end
	return SummitService.Buy(player, index, site, skipReach)
end

-- ===== Remotes =====

local function onBuy(player: Player, blockArg: unknown, siteArg: unknown)
	-- S2-1 / S2-2 (QA du lot 8a37d72) : distance mesurée sur une position fiable (attente courte après un déplacement).
	if not MovementService.WaitPositionTrusted(player) then
		sendResult(player, { action = "SummitBuy", ok = false, error = "TooFar", site = siteArg :: number })
		return
	end
	local ok, refusal, cost, xp = SummitService.Buy(player, blockArg, siteArg)
	local block = EconomySummit.Blocks[blockArg :: number]
	sendResult(player, {
		action = "SummitBuy",
		ok = ok,
		error = if ok then nil else refusal,
		cost = cost,
		xp = xp,
		block = if block then block.id else nil,
		site = siteArg :: number,
	})
end

local function travel(player: Player, dir: string): (boolean, string?)
	local data = profileData(player)
	local session = sessions[player]
	if data == nil then
		return false, "NotLoaded"
	end
	local root = rootOf(player)
	local ok, refusal = SummitRules.CheckTravel({
		ownValley = session ~= nil and ValleyService.IsOccupiedBy(player),
		discovered = SummitRules.IsDiscovered(data.gc),
		busy = root == nil or GroomerService.IsDriving(player),
		now = os.clock(),
		lastAt = if session then session.lastTravelAt else nil,
		lockedUntil = if session then session.lockedUntil else nil,
	})
	if not ok or session == nil then
		return false, refusal
	end
	local target: CFrame?
	if dir == "Up" then
		target = arrivalCFrame(session.index)
	else
		-- SUM-08 : point d'apparition RÉSOLU (R1 : jamais dans un bâtiment ancien posé sur le Spawn).
		target = ValleyService.GetFreeSpawnCFrame(player)
	end
	if target == nil then
		return false, "Invalid"
	end
	session.lastTravelAt = os.clock()
	-- Le client fond au noir pendant TravelFadeSeconds : le personnage est déplacé à mi-fondu.
	local destination = target :: CFrame
	-- Audit C-04 (2026-12-11) : décor de l'arrivée demandé au moteur dès l'acceptation ; à mi-fondu, le déplacement
	-- attend la fin de cette demande au plus jusqu'à Streaming.Teleport.MaxWaitSeconds après l'acceptation (le client
	-- garde le noir jusqu'au déplacement vu, UI/SummitUi).
	local fromPosition = if root then root.Position else nil
	local ticket = TeleportStream.Begin(player, destination.Position, fromPosition)
	task.delay(EconomySummit.TravelFadeSeconds / 2, function()
		TeleportStream.Await(ticket, StreamingRules.WaitDeadline(ticket.startedAt))
		-- SUM-09 : revérifié au moment du déplacement (dameuse lancée, personnage mort, vallée quittée entre-temps).
		local character = player.Character
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		if
			character
			and character.Parent
			and humanoid
			and humanoid.Health > 0
			and sessions[player] == session
			and ValleyService.IsOccupiedBy(player)
			and not GroomerService.IsDriving(player)
		then
			character:PivotTo(destination)
			MovementService.NoteTeleport(player) -- SEC-01 : déplacement du serveur annoncé au contrôle de vitesse (sinon : saut non annoncé, retour forcé).
		end
	end)
	return true, nil
end

local function onTravel(player: Player, dirArg: unknown)
	local dir = dirArg :: string
	local ok, refusal = travel(player, dir)
	sendResult(player, { action = "SummitTravel", ok = ok, error = if ok then nil else refusal :: any })
end

local function onMove(player: Player, siteArg: unknown)
	local data = profileData(player)
	local session = sessions[player]
	local site = siteArg :: number
	local result: ActionResult = { action = "SummitMove", ok = false, site = site }
	if data == nil then
		result.error = "NotLoaded"
	elseif session == nil or not ValleyService.IsOccupiedBy(player) then
		result.error = "NotOwner"
	elseif ConstructionService.IsInMaintenance(player) then
		result.error = "Maintenance" -- SUM-10 : comme l'achat
	elseif SummitRules.CinematicLocked(os.clock(), session.lockedUntil) then
		result.error = "Busy"
	else
		local ok, refusal = SummitRules.CheckMove(data.gc, site)
		if not ok then
			result.error = refusal :: any
		else
			local from = chaletWorld(session, SummitRules.Site(data.gc))
			local to = chaletWorld(session, site)
			setGc(player, data, SummitRules.WithSite(data.gc, site))
			-- Avatars présents dans l'ancien ou le nouvel emplacement : déplacés à la sortie (jamais coincés).
			if from then
				eject(from, { CHALET_BOX })
			end
			if to then
				eject(to, { CHALET_BOX })
			end
			rebuild(player)
			result.ok = true
			print(`[Summit] {player.UserId} déplace le grand chalet vers le site {site}`)
		end
	end
	sendResult(player, result)
end

local function onParty(player: Player)
	-- S2-1 / S2-2 (QA du lot 8a37d72) : salon mesuré sur une position fiable (attente courte après un déplacement ; sinon
	-- « pas dans le salon »).
	local trusted = MovementService.WaitPositionTrusted(player)
	local data = profileData(player)
	local session = sessions[player]
	local result: ActionResult = { action = "SummitParty", ok = false }
	if data == nil then
		result.error = "NotLoaded"
	elseif session == nil or not ValleyService.IsOccupiedBy(player) then
		result.error = "NotOwner"
	else
		local chalet = chaletWorld(session, SummitRules.Site(data.gc))
		local root = rootOf(player)
		local inLounge = chalet ~= nil
			and trusted
			and root ~= nil
			and SummitGeometry.InBox(Summit.LoungeBox, chalet:PointToObjectSpace(root.Position))
		local today = SummitRules.UtcDay(os.time())
		local ok, refusal = SummitRules.CheckParty(data.gc, today, inLounge)
		if not ok then
			result.error = refusal :: any
		else
			-- État avant effet : jour écrit, puis réputation ; jour défait si la réputation n'a pas pu monter.
			local before = data.gc
			local marked = SummitRules.WithPartyDay(before, today)
			data.gc = marked
			local raised = VisitorService.RaiseReputation(player, SummitRules.PartyReputation(data.reputation))
			if not raised and data.reputation < EconomySummit.Party.ReputationCap then
				if data.gc == marked then
					data.gc = before
				end
				result.error = "Unavailable"
			else
				PlayerDataService.MarkDirty(player)
				player:SetAttribute(PATTR.SummitState, marked)
				result.ok = true
				print(`[Summit] {player.UserId} : soirée au salon (réputation {data.reputation})`)
			end
		end
	end
	sendResult(player, result)
end

-- SpawnChoose (alpha, lot 6 ; lot V1-3) : "Base", "Summit" et "Chalet" (= la cabane dans les arbres, acceptée seulement
-- quand elle est finie : refus "Locked" sinon ; le choix « Chalet » est un bit de `v1`, écrit par V1Service, et
-- exclusif des deux autres).
local function onSpawnChoose(player: Player, choiceArg: unknown)
	local choice = choiceArg :: string
	local data = profileData(player)
	local result: ActionResult = { action = "SpawnChoose", ok = false }
	if data == nil then
		result.error = "NotLoaded"
	elseif choice == "Chalet" then
		local ok, refusal = V1Service.SetSpawnTreehouse(player, true)
		if ok then
			player:SetAttribute(PATTR.SpawnChoice, "Chalet")
			result.ok = true
		else
			result.error = if refusal == "NotLoaded" then "NotLoaded" else "Locked"
		end
	elseif choice == "Summit" and not SummitRules.SpawnAllowed(data.gc) then
		result.error = "Locked"
	else
		V1Service.SetSpawnTreehouse(player, false)
		local chalet = table.clone(data.chalet)
		chalet.spawn = if choice == "Summit" then "Summit" else "Base"
		data.chalet = chalet
		PlayerDataService.MarkDirty(player)
		player:SetAttribute(PATTR.SpawnChoice, chalet.spawn)
		result.ok = true
	end
	sendResult(player, result)
end

-- Point d'apparition « Sommet » (ValleyService.SetSpawnOverride) : rez construit, relief prêt.
local function spawnOverride(player: Player, index: number): CFrame?
	-- Lot V1-3 : la cabane (si choisie et construite) passe avant le sommet.
	local treehouse = V1Service.GetSpawnCFrame(player)
	if treehouse then
		return treehouse
	end
	local data = profileData(player)
	if data == nil or not reliefDone or data.chalet.spawn ~= "Summit" or not SummitRules.SpawnAllowed(data.gc) then
		return nil
	end
	return arrivalCFrame(index)
end

-- ===== Relief (une fois, au démarrage) =====

-- SUM-01 (revue QA du 2026-12-07) : la main est rendue toutes les RELIEF_OPS_PER_FRAME opérations (au lieu d'une fois
-- par vallée) ; durée de calcul mesurée (os.clock) par vallée et pire tranche entre deux rendus, imprimées à la fin.
local RELIEF_OPS_PER_FRAME = 10

local function applyRelief()
	local terrain = Workspace.Terrain
	local count = 0
	local opCount = 0
	local totalWork = 0
	local worstSlice = 0
	local perValley: { string } = {}
	local startedAt = os.clock()
	for index = 1, World.ValleyCount do
		local origin = ValleyService.GetOriginCFrame(index)
		if origin then
			local ops = SummitGeometry.ReliefOps(S, index) -- relief-3 : hauteur du replat de CETTE vallée
			opCount = #ops
			local valleyWork = 0
			local sliceStart = os.clock()
			for opIndex, op in ops do
				local cframe = origin * op.cframe
				local material = if op.material == "Air" then Enum.Material.Air else Enum.Material.Snow
				local ok, err = pcall(function()
					if op.shape == "Cylinder" then
						terrain:FillCylinder(cframe, op.size.Y, op.size.X / 2, material)
					else
						terrain:FillBlock(cframe, op.size, material)
					end
				end)
				if not ok then
					warn(`[Summit] Relief {op.tag} (vallée {index}) : {err}`)
				end
				if opIndex % RELIEF_OPS_PER_FRAME == 0 or opIndex == #ops then
					local slice = os.clock() - sliceStart
					valleyWork += slice
					worstSlice = math.max(worstSlice, slice)
					task.wait()
					sliceStart = os.clock()
				end
			end
			count += 1
			totalWork += valleyWork
			table.insert(perValley, `V{index} {math.floor(valleyWork * 1000 + 0.5)} ms`)
		end
	end
	reliefDone = true
	local function ms(seconds: number): number
		return math.floor(seconds * 1000 + 0.5)
	end
	print(
		`[Summit] Relief du sommet modelé dans {count} vallée(s) ({opCount} opérations chacune), jamais sauvegardé : `
			.. `calcul {ms(totalWork)} ms, pire tranche de {RELIEF_OPS_PER_FRAME} opérations {ms(worstSlice)} ms, `
			.. `durée totale {ms(os.clock() - startedAt)} ms ({table.concat(perValley, ", ")})`
	)
end

-- ===== Cycle de vie des joueurs =====

local function onOccupied(player: Player, index: number)
	local station = ValleyService.GetStationFolder(index)
	if station == nil then
		return
	end
	local old = sessions[player]
	if old then
		clearPlates(old) -- SUM-07 : les plaques sont dans Station, pas dans Station/Summit
		old.folder:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = Summit.FolderName
	folder.Parent = station
	local session: Session = {
		index = index,
		folder = folder,
		blocks = {},
		temporaries = {},
		plates = {},
		gate = nil,
		gateOpen = nil,
		signpost = nil,
		trailOpen = false,
		forcedTrail = false,
		openSeconds = 0,
		hinted = false,
		lastTravelAt = nil,
		groundY = {},
		lockedUntil = nil,
		vipSeconds = 0,
		vipSamples = {},
		vipSampleIn = 0,
		vipGuest = nil,
		vipGuestUntil = 0,
	}
	sessions[player] = session
	-- Le relief doit être posé avant les rayons (plaques, jalons, sol du chalet).
	while not reliefDone and sessions[player] == session do
		task.wait(0.2)
	end
	if sessions[player] ~= session then
		return
	end
	session.trailOpen = trailOpenFor(player, session)
	buildTrail(session)
	rebuild(player)
end

local function onReleased(player: Player)
	local session = sessions[player]
	if session then
		session.folder:Destroy()
		clearPlates(session)
	end
	sessions[player] = nil
end

-- ===== Studio (MET_Debug) =====

function SummitService.GetState(player: Player): number?
	local data = profileData(player)
	return if data then data.gc else nil
end

-- Plafond de l'absence comptée hors ligne (spec §5.1) : `base` (EconomyAlpha.Offline.MaxSeconds) + 30 min avec le chalet
-- achevé (bloc Glass). OfflineService (lot V1-1) applique la même règle via SummitRules ; profil absent :
-- `base`.
function SummitService.OfflineMaxSeconds(player: Player, base: number): number
	local data = profileData(player)
	return if data then SummitRules.OfflineMaxSeconds(data.gc, base) else base
end

function SummitService.GetDebugState(player: Player): { [string]: any }
	local data = profileData(player)
	local session = sessions[player]
	if data == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local gc = data.gc
	local owned: { string } = {}
	for index, block in EconomySummit.Blocks do
		if SummitRules.Has(gc, index) then
			table.insert(owned, block.id)
		end
	end
	local visible: { string } = {}
	for _, entry in SummitRules.Visible(gc) do
		table.insert(visible, `{entry.padId} ({entry.block.price} c)`)
	end
	local here = ValleyService.GetCharacterLocal(player)
	return {
		ok = true,
		gc = gc,
		discovered = SummitRules.IsDiscovered(gc),
		site = SummitRules.Site(gc),
		blocks = owned,
		count = SummitRules.Count(gc),
		plates = visible,
		partyDay = SummitRules.PartyDay(gc),
		spawn = data.chalet.spawn,
		trailOpen = if session then session.trailOpen else false,
		openSeconds = if session then math.floor(session.openSeconds) else 0,
		hinted = if session then session.hinted else false,
		reliefDone = reliefDone,
		cairnDistance = if here then math.floor((here - Summit.Cairn * S).Magnitude) else nil,
		groundY = if session then session.groundY else nil,
		-- Lot 2
		complete = SummitRules.IsComplete(gc),
		cinematicLock = if session and SummitRules.CinematicLocked(os.clock(), session.lockedUntil)
			then math.ceil((session.lockedUntil :: number) - os.clock())
			else 0,
		vip = SummitRules.HasPerk(gc, "Vip"),
		vipSeconds = if session then math.floor(session.vipSeconds) else 0,
		vipEvery = EconomySummit.Vip.EverySeconds,
		vipSamples = if session then table.concat(session.vipSamples, ",") else "",
		vipNextPayout = if session
			then SummitRules.VipPayout(session.vipSamples, RenownTier.OfflineRefCap(data))
			else 0,
		vipGuest = if session then session.vipGuest ~= nil else false,
		stationOpen = StationService.IsOpen(player),
	}
end

local function studioOnly(): boolean
	return IS_STUDIO
end

function SummitService.DiscoverForDebug(player: Player): boolean
	local data = profileData(player)
	local session = sessions[player]
	if not studioOnly() or data == nil or session == nil or SummitRules.IsDiscovered(data.gc) then
		return false
	end
	discover(player, session, data)
	return true
end

-- Pose les `n` premiers blocs (ordre de la Config = ordre conseillé) sans débit, site `site` (1 par défaut).
-- XP : par défaut, chaque NOUVEAU bloc paie l'XP réelle d'un nouvel objet (record « Summit », ProgressService.Refresh) ;
-- `noXp` : records alignés SANS XP (ProgressService.AlignRecordsForDebug), comme au chargement d'un profil.
function SummitService.SetBlocksForDebug(player: Player, n: number, site: number?, noXp: boolean?): boolean
	local data = profileData(player)
	if not studioOnly() or data == nil or typeof(n) ~= "number" then
		return false
	end
	local session = sessions[player]
	if session then
		session.lockedUntil = nil
	end
	local gc = SummitRules.WithSite(SummitRules.WithDiscovered(0), if site == 2 then 2 else 1)
	gc = SummitRules.WithPartyDay(gc, SummitRules.PartyDay(data.gc))
	for index = 1, math.clamp(math.floor(n), 0, SummitRules.BlockCount) do
		gc = SummitRules.WithBlock(gc, index)
	end
	setGc(player, data, gc)
	if noXp == true then
		ProgressService.AlignRecordsForDebug(player)
	else
		ProgressService.Refresh(player)
	end
	rebuild(player)
	return true
end

-- Hôte de la suite VIP tout de suite (Studio) : crédit "Customer" RÉEL (argent du profil de test) de la référence
-- actuelle, hôte posé, compteur remis à 0. Renvoie le montant crédité (nil : refusé).
function SummitService.VipForDebug(player: Player): number?
	local data = profileData(player)
	local session = sessions[player]
	if not studioOnly() or data == nil or session == nil or not SummitRules.HasPerk(data.gc, "Vip") then
		return nil
	end
	session.vipSeconds = 0
	return payVip(player, session, data)
end

-- Remet à zéro le grand chalet SEUL (gc = 0, point d'apparition « Sommet » -> front de neige).
function SummitService.ResetForDebug(player: Player): boolean
	local data = profileData(player)
	local session = sessions[player]
	if not studioOnly() or data == nil then
		return false
	end
	setGc(player, data, 0)
	if data.chalet.spawn == "Summit" then
		local chalet = table.clone(data.chalet)
		chalet.spawn = "Base"
		data.chalet = chalet
	end
	if session then
		session.openSeconds = 0
		session.hinted = false
		session.lastTravelAt = nil
		session.lockedUntil = nil
		session.vipSeconds = 0
		clearVipGuest(session)
	end
	player:SetAttribute(PATTR.SummitVipAt, 0)
	rebuild(player)
	return true
end

function SummitService.HintForDebug(player: Player): boolean
	local session = sessions[player]
	if not studioOnly() or session == nil then
		return false
	end
	session.hinted = true
	fireProgress(player, { kind = "SummitHint" })
	return true
end

function SummitService.ForceTrailForDebug(player: Player, on: boolean): boolean
	local session = sessions[player]
	if not studioOnly() or session == nil then
		return false
	end
	session.forcedTrail = on
	refreshTrail(player)
	return true
end

function SummitService.SetOpenSecondsForDebug(player: Player, seconds: number): boolean
	local session = sessions[player]
	if not studioOnly() or session == nil or typeof(seconds) ~= "number" then
		return false
	end
	session.openSeconds = math.max(0, seconds)
	return true
end

-- ===== Init / Start =====

function SummitService.Init()
	terrainParams.FilterDescendantsInstances = { Workspace.Terrain }
end

function SummitService.Start()
	-- Test PS5 du 14/12 (option A cachée) : un palier qui s'ouvre montre les blocs de ses clés.
	EconomyService.MultTierChanged:Connect(function(player: Player)
		local session = sessions[player]
		local data = profileData(player)
		if session and data then
			syncPlates(player, session, data.gc)
		end
	end)
	Net.OnServerEvent(Network.Names.SummitBuy, SummitRequests.Validators.SummitBuy, onBuy)
	Net.OnServerEvent(Network.Names.SummitTravel, SummitRequests.Validators.SummitTravel, onTravel)
	Net.OnServerEvent(Network.Names.SummitMove, SummitRequests.Validators.SummitMove, onMove)
	Net.OnServerEvent(Network.Names.SummitParty, SummitRequests.Validators.SummitParty, onParty)
	Net.OnServerEvent(Network.Names.SpawnChoose, AlphaRequests.Validators.SpawnChoose, onSpawnChoose)
	ValleyService.SetSpawnOverride(spawnOverride)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		publish(player)
		-- Vallée occupée avant le chargement du profil : blocs et plaques posés maintenant.
		if sessions[player] and reliefDone then
			rebuild(player)
		end
	end)
	ValleyService.ValleyOccupied:Connect(function(player: Player, index: number)
		task.spawn(onOccupied, player, index)
	end)
	ValleyService.ValleyReleased:Connect(onReleased)
	Players.PlayerRemoving:Connect(onReleased)
	UpgradeService.StepsChanged:Connect(function(player: Player)
		refreshTrail(player)
	end)
	-- DEC-062 : le replat et la rampe sont dans la carte (relief-2 puis relief-3, BuildMountain). Le modelage au démarrage ne sert
	-- plus que de repli sur une carte plus ancienne (SummitGeometry.NeedsRuntimeRelief).
	local map = Workspace:FindFirstChild(World.MapName)
	local mapRelief = if map then map:GetAttribute(World.ReliefVersionAttribute) else nil
	if ValleyService.GetMapError() == nil and SummitGeometry.NeedsRuntimeRelief(mapRelief) then
		warn(
			`[Summit] Carte en {mapRelief or World.ReliefLegacyVersion} (code : {ValleyTemplate.ReliefVersion}) : replat modelé au démarrage (provisoire, parois verticales). Régénérer la carte : BuildMountain RELIEF_ONLY.`
		)
		local ok, err = pcall(applyRelief)
		if not ok then
			warn(`[Summit] Relief non modelé : {err}`)
			reliefDone = true
		end
	else
		if
			Summit.Relief.Enabled
			and mapRelief ~= ValleyTemplate.ReliefVersion
			and ValleyTemplate.IsSculptedRelief(mapRelief)
		then
			warn(
				`[Summit] Carte en {mapRelief} (code : {ValleyTemplate.ReliefVersion}) : replat déjà modelé (ancienne hauteur), aucun modelage au démarrage. Régénérer la carte : BuildMountain RELIEF_ONLY.`
			)
		elseif Summit.Relief.Enabled and mapRelief == ValleyTemplate.ReliefVersion then
			print(`[Summit] Replat intégré à la carte ({mapRelief}) : aucun modelage au démarrage`)
		end
		reliefDone = true
	end
	for _, player in Players:GetPlayers() do
		publish(player)
		local index = ValleyService.GetValleyIndex(player)
		if index and ValleyService.IsOccupiedBy(player) and sessions[player] == nil then
			task.spawn(onOccupied, player, index)
		end
	end
	local poll = EconomySummit.DiscoverPollSeconds
	task.spawn(function()
		while true do
			task.wait(poll)
			for player, session in sessions do
				local ok, err = pcall(tick, player, session, poll)
				if not ok then
					warn(`[Summit] {err}`)
				end
			end
		end
	end)
end

return SummitService
