--!strict
-- AfterChaletService : chalets 2 « Refuge de la forêt » et 3 « Chalet du lac gelé » (DEC-092) construits morceau par morceau : plaques, achat, pose des modèles de l'Art au même CFrame, chantier, glace du lac, styles extérieurs et intérieurs (palette, habillage, toit soulevé, morceaux cachés, meubles), sentier rapide. Propriétaire : lead-luau-developer.
--
-- Règles PURES : Utilities/AfterChaletRules (sauvegarde `ac`, achats, styles, palette, sentier). Valeurs :
-- Config/EconomyAfterChalet (prix PROVISOIRES de la liste v3), Config/AfterChalet (place dans la vallée, repères de
-- secours, glace, poteaux), Config/AfterChaletModels (contrats de l'Art, généré). docs/TechnicalArchitecture.md
-- §8 vicies.
--
-- Garanties (skill roblox-security-review) :
-- - SEUL écrivain du champ `ac` (un entier, schéma v17). Champ remplacé en un pas synchrone ; MarkDirty après chaque
--   écriture. Le client n'envoie que des intentions : PadBuy("Refuge_<n>" | "Lake_<n>") (PadService) et
--   ChaletStyle(chalet, side, style) (schéma Utilities/AfterChaletRequests, débit de Types/Network).
-- - Achat d'un morceau : profil chargé ("NotLoaded") ; SA vallée occupée ("NotOwner" : visiteur ou collaborateur, D8) ;
--   quarantaine ("Maintenance") ; AfterChaletRules.CheckBuy (ordre, déblocage, prix de la Config, fonds) ; personnage à
--   PlateReachStuds de la plaque (distance 3D SERVEUR, "TooFar"). « État avant argent » : bit écrit AVANT le débit
--   "AfterChalet", défait si le débit échoue. Ni démolition ni remboursement.
-- - Style : mêmes contrôles de profil, de vallée et de quarantaine ; AfterChaletRules.CheckStyle (chalet assez
--   construit, style possédé ou prix de la Config, fonds) ; achat une seule fois (état avant argent), choix gratuit.
-- - Sentier rapide : AUCUNE Remote. Boucle serveur : le personnage du propriétaire entre dans l'anneau d'un poteau (à
--   plat, TrailRadiusStuds) -> posé devant le poteau suivant ; réarmé seulement après s'être éloigné du poteau
--   d'arrivée (TrailRearmStuds), délai TrailCooldownSeconds.
-- - Modèle de l'Art absent de ReplicatedStorage.MET_Assets : un avertissement clair (une fois par nom), rien n'est posé
--   à sa place, aucune erreur. Inventaire au démarrage : une ligne « [AfterChalet] modèles : n / N ».
-- Hors de ce service : tableau « Styles » et textes des plaques (ui-ux, src/client/UI) ; effets de recette (nouveaux
-- clients, chiens, patineurs : couche EconomyRenown éteinte, non branchée).
--
-- API publique (serveur) :
--   AfterChaletService.BuyPad(player, padId, skipReach?): (ok, refus?, prix?, xp?)   -- PadService (Remote PadBuy)
--   AfterChaletService.Buy(player, chalet, piece, skipReach?): (ok, refus?, prix?, xp?)
--   AfterChaletService.GetState(player): number?                                   -- `ac`
--   AfterChaletService.GetDebugState(player): { [string]: any }                    -- MET_Debug "AfterChalet"
--   AfterChaletService.SetPiecesForDebug(player, chaletId, n) / ResetForDebug(player) (Studio)
-- Remote : ChaletStyle -> ActionResult. ProgressEvent : PadsChanged. Attribut Player : AfterChaletState.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local AfterChalet = require(Shared.Config.AfterChalet)
local AfterChaletModels = require(Shared.Config.AfterChaletModels)
local AfterChaletRequests = require(Shared.Utilities.AfterChaletRequests)
local AfterChaletRules = require(Shared.Utilities.AfterChaletRules)
local ClientContract = require(Shared.Types.ClientContract)
local EconomyAfterChalet = require(Shared.Config.EconomyAfterChalet)
local LookRules = require(Shared.Utilities.LookRules)
local MultRules = require(Shared.Utilities.MultRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local NoSnowZone = require(Shared.Utilities.NoSnowZone)
local PadModels = require(Shared.Utilities.PadModels)
local PadRules = require(Shared.Utilities.PadRules)
local SummitGeometry = require(Shared.Utilities.SummitGeometry)
local SummitRules = require(Shared.Utilities.SummitRules)
local World = require(Shared.Config.World)

local ConstructionService = require(script.Parent.ConstructionService)
local EconomyService = require(script.Parent.EconomyService)
local GroomerService = require(script.Parent.GroomerService)
local MovementService = require(script.Parent.MovementService)
local PlayEvents = require(script.Parent.PlayEvents)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)
local ValleyService = require(script.Parent.ValleyService)

type ActionResult = ClientContract.ActionResult
type TrailPostId = AfterChaletRules.TrailPostId
type PaletteRule = AfterChaletModels.PaletteRule

local PATTR = ClientContract.PlayerAttributes
local PADATTR = ClientContract.PadAttributes
local S = World.StudsPerMeter
local IS_STUDIO = RunService:IsStudio()
local RAY_ABOVE = 160 -- studs au-dessus de la hauteur prévue d'où part un rayon vers le sol
local RAY_LENGTH = 420
local ROOT_LIFT = 3 -- studs : racine du personnage au-dessus du sol à l'arrivée du sentier rapide
local SNOW_COLOR = Color3.fromRGB(244, 247, 251) -- #F4F7FB (neige de l'Art Bible)
local PUFF_COUNT = 80
-- Poteau du sentier rapide (refuge, lac, sommet) : nom du contrat de l'Art (Config/AfterChaletModels), une seule source.
local TRAIL_POST_ASSET = AfterChaletModels.Refuge.trailPost or "MET_Chalet_TrailPost"

type ChaletView = {
	pieces: { [number]: Model }, -- morceau n -> Model posé
	overlay: Model?,
	temporaries: { Model },
	interior: { Model },
	ice: BasePart?,
	post: Model?, -- poteau du sentier rapide de ce chalet
}

type Session = {
	index: number,
	folder: Folder, -- Station/AfterChalet
	chalets: { ChaletView },
	plates: { [string]: Model }, -- Station/Pad_<padId>
	summitPost: Model?,
	groundY: { [string]: number }, -- hauteur locale (studs) du sol par clé de lieu
	summitComplete: boolean,
	trailArmed: boolean,
	arrivalPost: Model?,
	lastTrailAt: number,
}

local AfterChaletService = {}

local sessions: { [Player]: Session } = {}
local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include
local assetCache: { [string]: Instance } = {}
local warned: { [string]: boolean } = {}
local mapsCache: { [string]: SurfaceAppearance } = {}
-- QA 2026-12-09 : clé texturée introuvable mémorisée (sinon chaque pièce de chaque reconstruction reparcourait tout
-- MET_Assets par GetDescendants ; les imports se font hors Play, MET_Assets ne change pas pendant une session).
local mapsMissing: { [string]: boolean } = {}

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

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root else nil
end

local function warnOnce(key: string, text: string)
	if warned[key] then
		return
	end
	warned[key] = true
	warn(text)
end

-- Modèle de l'Art par son nom : dossiers de Config/AfterChalet.AssetFolders d'abord, puis tout MET_Assets.
local function findAsset(name: string): Instance?
	local cached = assetCache[name]
	if cached and cached.Parent then
		return cached
	end
	local root = ReplicatedStorage:FindFirstChild("MET_Assets")
	if root == nil then
		return nil
	end
	local found: Instance? = nil
	for _, folderName in AfterChalet.AssetFolders do
		local folder = root:FindFirstChild(folderName)
		local candidate = if folder then folder:FindFirstChild(name) else nil
		if candidate and (candidate:IsA("Model") or candidate:IsA("BasePart")) then
			found = candidate
			break
		end
	end
	if found == nil then
		local candidate = root:FindFirstChild(name, true)
		if candidate and (candidate:IsA("Model") or candidate:IsA("BasePart")) then
			found = candidate
		end
	end
	if found then
		assetCache[name] = found
	end
	return found
end

local function missing(name: string, what: string)
	warnOnce(
		name,
		`[AfterChalet] Modèle {name} absent de ReplicatedStorage.MET_Assets : {what} non posé (import DEC-025 à faire ou nom à vérifier).`
	)
end

local function prepare(root: Instance)
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanTouch = false
			-- Repère `_Anchor` (boîte commune) et Part `Markers` (repères) : jamais visibles ni collisionnables.
			if string.sub(descendant.Name, -7) == "_Anchor" or descendant.Name == "Markers" then
				descendant.Transparency = 1
				descendant.CanCollide = false
				descendant.CanQuery = false
				descendant.CastShadow = false
			end
		end
	end
	if root:IsA("BasePart") then
		root.Anchored = true
		root.CanTouch = false
	end
end

-- Copie d'un modèle de l'Art posée à `cframe` (pivot), nil si l'asset manque (avertissement une fois).
local function placeAsset(name: string, cframe: CFrame, label: string, what: string): Model?
	local asset = findAsset(name)
	if asset == nil then
		missing(name, what)
		return nil
	end
	local copy = asset:Clone()
	prepare(copy)
	local model: Model
	if copy:IsA("Model") then
		model = copy
		model:PivotTo(cframe)
	else
		model = Instance.new("Model")
		local part = copy :: BasePart
		part.CFrame = cframe * CFrame.new(0, part.Size.Y / 2, 0)
		part.Parent = model
		model.WorldPivot = cframe
	end
	model.Name = label
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return model
end

-- Rayon vertical sur le TERRAIN seulement, au point local `p` (studs) de la vallée, depuis `hintY` + RAY_ABOVE.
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

local function yawOf(rot: number): CFrame
	return CFrame.Angles(0, math.rad(rot * 15), 0)
end

-- CFrame monde du pivot commun d'un chalet (sol mesuré une fois par session au centre de l'emplacement).
local function chaletFrame(session: Session, chalet: number): CFrame?
	local id = AfterChaletRules.ChaletId(chalet)
	local site = if id then AfterChalet.Sites[id] else nil
	local origin = ValleyService.GetOriginCFrame(session.index)
	if site == nil or origin == nil or id == nil then
		return nil
	end
	local p = Vector2.new(site.x * S, site.z * S)
	local ground = session.groundY[id]
	if ground == nil then
		ground = groundLocalY(session.index, p, 0)
		if ground == nil then
			return nil
		end
		session.groundY[id] = ground
	end
	return origin * CFrame.new(p.X, ground, p.Y) * yawOf(site.rot)
end

-- Poteau du sommet : à côté de l'arrivée « Y aller » (replat du grand chalet).
local function summitPostFrame(session: Session): CFrame?
	local origin = ValleyService.GetOriginCFrame(session.index)
	if origin == nil then
		return nil
	end
	local p = AfterChalet.SummitPost * S
	local ground = session.groundY.Summit
	if ground == nil then
		local hint = SummitGeometry.PlateauHeight(session.index) * S
		ground = groundLocalY(session.index, p, hint)
		if ground == nil then
			return nil
		end
		session.groundY.Summit = ground
	end
	return origin * CFrame.new(p.X, ground, p.Y) * yawOf(AfterChalet.SummitPostRot)
end

-- Repère `name` (Attachment sous la Part `Markers` du modèle de l'Art), à plat ; repli : repère de la Config.
local function markerFrame(model: Model?, chalet: CFrame, chaletId: string, name: string): CFrame?
	if model then
		local found = model:FindFirstChild(name, true)
		if found and found:IsA("Attachment") then
			local world = found.WorldCFrame
			local look = Vector3.new(world.LookVector.X, 0, world.LookVector.Z)
			if look.Magnitude > 1e-3 then
				return CFrame.lookAt(world.Position, world.Position + look.Unit)
			end
			return CFrame.new(world.Position)
		end
	end
	local fallback = AfterChalet.Sites[chaletId].markers[name]
	if fallback == nil then
		return nil
	end
	return chalet * CFrame.lookAt(fallback.pos, fallback.pos + fallback.look)
end

-- ===== Palette et recolorations =====

-- SurfaceAppearance d'une clé texturée (images de l'Art) : 1re MeshPart des modèles de l'Art dont le nom finit par
-- « _<clé> » et qui porte une SurfaceAppearance.
local function mapsOf(key: string): SurfaceAppearance?
	local cached = mapsCache[key]
	if cached and cached.Parent then
		return cached
	end
	if mapsMissing[key] then
		return nil
	end
	local root = ReplicatedStorage:FindFirstChild("MET_Assets")
	if root == nil then
		return nil
	end
	local suffix = "_" .. key
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("MeshPart") and string.sub(descendant.Name, -#suffix) == suffix then
			local appearance = descendant:FindFirstChildOfClass("SurfaceAppearance")
			if appearance then
				mapsCache[key] = appearance
				return appearance
			end
		end
	end
	mapsMissing[key] = true
	return nil
end

-- Teinte d'une pièce : SurfaceAppearance.Color si elle est texturée (multiplie la texture), Part.Color sinon ; si la
-- teinte de la SurfaceAppearance est refusée (version du moteur), repli : texture retirée, Part.Color.
local function tint(part: BasePart, color: Color3)
	local appearance = part:FindFirstChildOfClass("SurfaceAppearance")
	if appearance then
		local ok = pcall(function()
			(appearance :: any).Color = color
		end)
		if ok then
			return
		end
		warnOnce("tint", "[AfterChalet] SurfaceAppearance.Color refusé : repli sur Part.Color (texture retirée)")
		appearance:Destroy()
	end
	part.Color = color
end

local function swapMaps(part: BasePart, key: string)
	local source = mapsOf(key)
	if source == nil then
		warnOnce(`maps:{key}`, `[AfterChalet] Aucune texture de clé {key} dans MET_Assets : images gardées`)
		return
	end
	local old = part:FindFirstChildOfClass("SurfaceAppearance")
	if old then
		old:Destroy()
	end
	source:Clone().Parent = part
end

local function applyRule(part: BasePart, rule: PaletteRule)
	if rule.hide then
		part.Transparency = 1
		part.CanCollide = false
		part.CanQuery = false
		part.CastShadow = false
		return
	end
	if rule.maps then
		swapMaps(part, rule.maps)
	end
	if rule.tint then
		tint(part, rule.tint)
	end
	if rule.color then
		part.Color = rule.color
	end
end

local function applyPalette(model: Model, rules: { PaletteRule })
	if #rules == 0 then
		return
	end
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("MeshPart") and string.sub(descendant.Name, -7) ~= "_Anchor" then
			local rule = AfterChaletRules.PaletteRule(descendant.Name, rules)
			if rule then
				applyRule(descendant, rule)
			end
		end
	end
end

-- Recoloration d'un meuble : clé texturée -> images de WoodLight + teinte ; sinon Part.Color (fiches d'import).
local function recolor(model: Model, colors: { [string]: Color3 })
	if next(colors) == nil then
		return
	end
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("MeshPart") then
			local color = colors[AfterChaletRules.KeyOf(descendant.Name)]
			if color then
				if descendant:FindFirstChildOfClass("SurfaceAppearance") then
					swapMaps(descendant, "WoodLight")
					tint(descendant, color)
				else
					descendant.Color = color
				end
			end
		end
	end
end

-- ===== Pose d'un chalet =====

local function newView(): ChaletView
	return { pieces = {}, overlay = nil, temporaries = {}, interior = {}, ice = nil, post = nil }
end

local function clearView(view: ChaletView)
	for _, model in view.pieces do
		model:Destroy()
	end
	table.clear(view.pieces)
	if view.overlay then
		view.overlay:Destroy()
		view.overlay = nil
	end
	for _, model in view.temporaries do
		model:Destroy()
	end
	table.clear(view.temporaries)
	for _, model in view.interior do
		model:Destroy()
	end
	table.clear(view.interior)
	if view.ice then
		view.ice:Destroy()
		view.ice = nil
	end
	if view.post then
		view.post:Destroy()
		view.post = nil
	end
end

local function placeIce(session: Session, view: ChaletView, frame: CFrame)
	local ice = AfterChalet.LakeIce
	local part = Instance.new("Part")
	part.Name = "LakeIce"
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(ice.thickness, ice.diameter, ice.diameter)
	part.CFrame = frame
		* CFrame.new(ice.center.X, ice.center.Y - ice.thickness / 2, ice.center.Z)
		* CFrame.Angles(0, 0, math.rad(90))
	part.Material = Enum.Material.Ice
	part.Color = ice.color
	part.Anchored = true
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = session.folder
	view.ice = part
end

-- Reconstruit TOUT un chalet à partir de `ac` : morceaux (style extérieur : palette, habillage, toit soulevé, morceaux
-- cachés), chantier, meubles du style intérieur, glace (lac), poteau du sentier rapide.
local function buildChalet(session: Session, chalet: number, ac: number)
	local view = session.chalets[chalet]
	clearView(view)
	local id = AfterChaletRules.ChaletId(chalet) :: string
	local models = AfterChaletModels[id]
	local site = AfterChalet.Sites[id]
	local frame = chaletFrame(session, chalet)
	if frame == nil then
		return
	end
	if id == "Lake" and (AfterChaletRules.Count(ac, chalet) > 0 or AfterChaletRules.Unlocked(ac, chalet, false)) then
		placeIce(session, view, frame)
	end
	local exterior = AfterChaletRules.ExteriorOf(ac, chalet)
	local interior = AfterChaletRules.InteriorOf(ac, chalet)
	local interiorOpen = AfterChaletRules.InteriorVisible(ac, chalet)
	-- Palette des morceaux : règles de l'intérieur (plancher) d'abord, puis celles de l'extérieur ; 1re qui correspond.
	local rules: { PaletteRule } = {}
	if interiorOpen then
		table.move(interior.palette, 1, #interior.palette, 1, rules)
	end
	table.move(exterior.palette, 1, #exterior.palette, #rules + 1, rules)
	for piece = 1, AfterChaletRules.PieceCount(chalet) do
		if AfterChaletRules.PieceShown(ac, chalet, piece) then
			local lift = AfterChaletRules.LiftOf(ac, chalet, piece)
			local name = models.pieces[piece]
			local model = placeAsset(name, frame * CFrame.new(0, lift, 0), `Piece_{piece}`, `{id} morceau {piece}`)
			if model then
				model:SetAttribute("AfterChalet", id)
				model:SetAttribute("AfterChaletPiece", piece)
				applyPalette(model, rules)
				if piece == 1 then
					NoSnowZone.Mark(model) -- intérieur du chalet (plancher élargi, en hauteur) : sans boules (QA M4)
				end
				model.Parent = session.folder
				view.pieces[piece] = model
			end
		end
	end
	-- Habillage du style extérieur (pas avant le morceau qui permet de choisir un style).
	local overlayName = exterior.overlay
	if overlayName and AfterChaletRules.Has(ac, chalet, site.exteriorPiece) then
		local model = placeAsset(overlayName, frame, "Overlay", `{id} style {exterior.id}`)
		if model then
			applyPalette(model, exterior.palette)
			model.Parent = session.folder
			view.overlay = model
		end
	end
	-- Chantier : échafaudages aux repères Scaffold_*, tas aux repères Piles_* du morceau 1.
	if AfterChaletRules.SiteVisible(ac, chalet) then
		local base = view.pieces[1]
		for k = 1, 4 do
			local cf = markerFrame(base, frame, id, `Scaffold_{k}`)
			local model = if cf then placeAsset(models.scaffold, cf, `Scaffold_{k}`, `{id} chantier`) else nil
			if model then
				model.Parent = session.folder
				table.insert(view.temporaries, model)
			end
		end
		for k, pile in models.piles do
			local cf = markerFrame(base, frame, id, `Piles_{k}`)
			local model = if cf then placeAsset(pile, cf, `Piles_{k}`, `{id} chantier`) else nil
			if model then
				model.Parent = session.folder
				table.insert(view.temporaries, model)
			end
		end
	end
	-- Meubles du style intérieur (repère du pivot, rotY autour de Y).
	if interiorOpen then
		for k, entry in interior.items do
			local cf = frame * CFrame.new(entry.pos) * CFrame.Angles(0, math.rad(entry.rotY), 0)
			local model = placeAsset(entry.asset, cf, `Interior_{k}`, `{id} meuble ({interior.id})`)
			if model then
				recolor(model, entry.recolor)
				model.Parent = session.folder
				table.insert(view.interior, model)
			end
		end
	end
	-- Poteau du sentier rapide de ce chalet (au repère du morceau qui le porte).
	local trailPost = models.trailPost or TRAIL_POST_ASSET
	if AfterChaletRules.Has(ac, chalet, site.trailPostPiece) then
		local holder = view.pieces[site.trailPostMarkerPiece]
		local cf = markerFrame(holder, frame, id, site.trailPostMarker)
		local model = if cf then placeAsset(trailPost, cf, "TrailPost", `{id} poteau du sentier rapide`) else nil
		if model then
			model:SetAttribute("TrailPost", id)
			model.Parent = session.folder
			view.post = model
		end
	end
end

local function buildSummitPost(session: Session, ac: number)
	if session.summitPost then
		session.summitPost:Destroy()
		session.summitPost = nil
	end
	if table.find(AfterChaletRules.Posts(ac), "Summit") == nil then
		return
	end
	local cf = summitPostFrame(session)
	local model = if cf then placeAsset(TRAIL_POST_ASSET, cf, "TrailPost_Summit", "poteau du sommet") else nil
	if model then
		model:SetAttribute("TrailPost", "Summit")
		model.Parent = session.folder
		session.summitPost = model
	end
end

-- Bouffée de neige (achat d'un morceau, changement de style : effet visible et immédiat, DEC-095).
local function puff(session: Session, frame: CFrame?)
	if frame == nil then
		return
	end
	local holder = Instance.new("Part")
	holder.Name = "Puff"
	holder.Size = Vector3.new(30, 1, 30)
	holder.CFrame = frame * CFrame.new(0, 2, 0)
	holder.Transparency = 1
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Color = ColorSequence.new(SNOW_COLOR)
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(1.2, 2)
	emitter.Speed = NumberRange.new(6, 14)
	emitter.SpreadAngle = Vector2.new(70, 70)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 8) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	emitter.Acceleration = Vector3.new(0, -6, 0)
	emitter.Parent = holder
	holder.Parent = session.folder
	emitter:Emit(PUFF_COUNT)
	task.delay(3, function()
		holder:Destroy()
	end)
end

-- ===== Plaques (Station/Pad_<padId>, lues par le client comme les autres plaques) =====

local function syncPlates(player: Player, session: Session, ac: number)
	local station = ValleyService.GetStationFolder(session.index)
	local wanted: { [string]: AfterChaletRules.Plate } = {}
	local data = profileData(player)
	-- Test PS5 du 14/12 (option A cachée) : morceaux d'un palier fermé ni posés ni vendus.
	local openTier = if data then MultRules.OpenTier(data) else nil
	for _, entry in AfterChaletRules.Visible(ac, session.summitComplete, openTier) do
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
			local id = AfterChaletRules.ChaletId(entry.chalet) :: string
			local site = AfterChalet.Sites[id]
			local frame = chaletFrame(session, entry.chalet)
			if frame then
				local plate = site.plates[site.plateOfPiece[entry.piece]]
				local model = PadModels.CreatePad("Work", frame * CFrame.new(plate))
				model.Name = `Pad_{padId}`
				model:SetAttribute(PADATTR.PadId, padId)
				model:SetAttribute(PADATTR.OwnerUserId, player.UserId)
				model:SetAttribute(PADATTR.Lane, "Work")
				model:SetAttribute(PADATTR.Price, entry.price)
				model:SetAttribute(PADATTR.HoldSeconds, LookRules.HoldSeconds(entry.price))
				model:SetAttribute(PADATTR.Icon, "Chalet")
				model:SetAttribute(PADATTR.State, "Open")
				model:SetAttribute(PADATTR.Condition, "")
				model:SetAttribute(PADATTR.Size, PadRules.Side.Work)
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

-- ===== État publié, reconstruction =====

local function publish(player: Player)
	local data = profileData(player)
	if data == nil then
		return
	end
	player:SetAttribute(PATTR.AfterChaletState, data.ac)
end

local function rebuild(player: Player)
	local session = sessions[player]
	local data = profileData(player)
	if session == nil or data == nil then
		return
	end
	session.summitComplete = SummitRules.IsComplete(data.gc)
	for chalet = 1, AfterChaletRules.ChaletCount do
		buildChalet(session, chalet, data.ac)
	end
	buildSummitPost(session, data.ac)
	syncPlates(player, session, data.ac)
	publish(player)
end

local function setAc(player: Player, data: any, ac: number)
	data.ac = ac
	PlayerDataService.MarkDirty(player)
	player:SetAttribute(PATTR.AfterChaletState, ac)
end

-- ===== Achat d'un morceau =====

function AfterChaletService.Buy(
	player: Player,
	chaletArg: unknown,
	pieceArg: unknown,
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
	local summitComplete = SummitRules.IsComplete(data.gc)
	local ok, refusal, price =
		AfterChaletRules.CheckBuy(data.ac, chaletArg, pieceArg, summitComplete, data.cents, MultRules.OpenTier(data))
	if not ok or price == nil then
		return false, refusal, price, nil
	end
	local chalet, piece = chaletArg :: number, pieceArg :: number
	local id = AfterChaletRules.ChaletId(chalet) :: string
	local site = AfterChalet.Sites[id]
	local frame = chaletFrame(session, chalet)
	if frame == nil then
		return false, "Invalid", price, nil
	end
	local root = rootOf(player)
	local plate = (frame * CFrame.new(site.plates[site.plateOfPiece[piece]])).Position + Vector3.new(0, 3, 0)
	if skipReach ~= true and (root == nil or (root.Position - plate).Magnitude > AfterChalet.PlateReachStuds) then
		return false, "TooFar", price, nil
	end
	-- État avant argent : morceau écrit AVANT le débit, défait si le débit échoue.
	local before = data.ac
	local marked = AfterChaletRules.WithPiece(before, chalet, piece)
	data.ac = marked
	if not EconomyService.TryDebit(player, price, "AfterChalet") then
		if data.ac == marked then
			data.ac = before
		end
		return false, "Funds", price, nil
	end
	PlayerDataService.MarkDirty(player)
	player:SetAttribute(PATTR.AfterChaletState, marked)
	session.summitComplete = summitComplete
	buildChalet(session, chalet, marked)
	if chalet == 1 then
		-- Refuge complet : la glace du lac apparaît (chalet 3 débloqué) ; poteau du sommet avec celui du refuge.
		buildChalet(session, 2, marked)
		buildSummitPost(session, marked)
	end
	syncPlates(player, session, marked)
	puff(session, frame)
	local xp = ProgressService.Refresh(player)
	PlayEvents.Emit(player, "BigStepBought")
	fireProgress(player, { kind = "PadsChanged" })
	print(
		`[AfterChalet] {player.UserId} : {id} morceau {piece} ({price} c), {AfterChaletRules.Count(marked, chalet)} / {AfterChaletRules.PieceCount(
			chalet
		)}`
	)
	return true, nil, price, xp
end

function AfterChaletService.BuyPad(player: Player, padId: string, skipReach: boolean?): (boolean, any, number?, number?)
	local chalet, piece = AfterChaletRules.ParsePadId(padId)
	if chalet == nil or piece == nil then
		return false, "Invalid", nil, nil
	end
	return AfterChaletService.Buy(player, chalet, piece, skipReach)
end

-- ===== Styles (Remote ChaletStyle) =====

local function chooseStyle(player: Player, chaletName: string, side: string, style: number): (boolean, string?, number?)
	local data = profileData(player)
	if data == nil then
		return false, "NotLoaded", nil
	end
	local session = sessions[player]
	if session == nil or not ValleyService.IsOccupiedBy(player) then
		return false, "NotOwner", nil
	end
	if ConstructionService.IsInMaintenance(player) then
		return false, "Maintenance", nil
	end
	local chalet = AfterChaletRules.IndexOf(chaletName)
	local sideIndex = AfterChaletRules.SideIndex(side)
	local ok, refusal, action, price = AfterChaletRules.CheckStyle(data.ac, chalet, side, style, data.cents)
	if not ok or chalet == nil or sideIndex == nil or action == nil then
		return false, refusal, price
	end
	local before = data.ac
	local marked = AfterChaletRules.WithSelected(before, chalet, sideIndex, style)
	local cost = 0
	if action == "Buy" then
		-- État avant argent : style possédé et choisi AVANT le débit, défaits si le débit échoue.
		cost = price :: number
		marked = AfterChaletRules.WithStyleOwned(marked, chalet, sideIndex, style)
		data.ac = marked
		if not EconomyService.TryDebit(player, cost, "AfterChalet") then
			if data.ac == marked then
				data.ac = before
			end
			return false, "Funds", cost
		end
		PlayerDataService.MarkDirty(player)
		player:SetAttribute(PATTR.AfterChaletState, marked)
		PlayEvents.Emit(player, "BigStepBought")
	else
		setAc(player, data, marked)
	end
	buildChalet(session, chalet, marked)
	puff(session, chaletFrame(session, chalet))
	print(`[AfterChalet] {player.UserId} : {chaletName} {side} style {style} ({action}, {cost} c)`)
	return true, nil, cost
end

local function onChaletStyle(player: Player, chaletArg: unknown, sideArg: unknown, styleArg: unknown)
	local chaletName, side, style = chaletArg :: string, sideArg :: string, styleArg :: number
	local ok, refusal, cost = chooseStyle(player, chaletName, side, style)
	sendResult(player, {
		action = "ChaletStyle",
		ok = ok,
		error = if ok then nil else refusal :: any,
		cost = cost,
		chalet = chaletName,
		side = side,
		style = style,
	})
end

-- ===== Sentier rapide (aucune Remote) =====

-- Centre (monde) de l'anneau d'un poteau : repère `Teleport`, repli 3,2 studs devant le pied.
local function ringFrame(post: Model): CFrame
	local found = post:FindFirstChild("Teleport", true)
	if found and found:IsA("Attachment") then
		local world = found.WorldCFrame
		local pivot = post:GetPivot()
		return CFrame.lookAt(world.Position, world.Position + pivot.LookVector)
	end
	return post:GetPivot() * CFrame.new(0, 0, -3.2)
end

local function postsOf(session: Session): { [TrailPostId]: Model }
	local posts: { [TrailPostId]: Model } = {}
	if session.summitPost and session.summitPost.Parent then
		posts.Summit = session.summitPost
	end
	local refuge = session.chalets[1].post
	if refuge and refuge.Parent then
		posts.Refuge = refuge
	end
	local lake = session.chalets[2].post
	if lake and lake.Parent then
		posts.Lake = lake
	end
	return posts
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

local function trailTick(player: Player, session: Session)
	local data = profileData(player)
	local character = player.Character
	local root = rootOf(player)
	-- S2-1 / S2-2 (QA du lot 8a37d72) : anneaux du sentier seulement sur une position fiable (relevé suivant sinon).
	if data == nil or character == nil or root == nil or not MovementService.IsPositionTrusted(player) then
		return
	end
	local posts = postsOf(session)
	if next(posts) == nil then
		return
	end
	local here = root.Position
	if not session.trailArmed then
		local arrival = session.arrivalPost
		if
			arrival == nil
			or arrival.Parent == nil
			or flatDistance(here, ringFrame(arrival).Position) > AfterChalet.TrailRearmStuds
		then
			session.trailArmed = true
			session.arrivalPost = nil
		end
		return
	end
	if os.clock() - session.lastTrailAt < AfterChalet.TrailCooldownSeconds or GroomerService.IsDriving(player) then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and (humanoid.Sit or humanoid.Health <= 0) then
		return
	end
	local available = AfterChaletRules.Posts(data.ac)
	for from, post in posts do
		local ring = ringFrame(post)
		local dy = here.Y - ring.Position.Y
		if flatDistance(here, ring.Position) <= AfterChalet.TrailRadiusStuds and dy > -2 and dy < 8 then
			local destination = AfterChaletRules.Destination(from, available)
			local target = if destination then posts[destination] else nil
			if target then
				local arrive = ringFrame(target)
				local look = arrive.LookVector
				local at = arrive.Position + look * AfterChalet.TrailArriveAhead + Vector3.new(0, ROOT_LIFT, 0)
				character:PivotTo(CFrame.lookAt(at, at + look))
				MovementService.NoteTeleport(player) -- SEC-01 : déplacement du serveur annoncé au contrôle de vitesse (sinon : saut non annoncé, retour forcé).
				session.trailArmed = false
				session.arrivalPost = target
				session.lastTrailAt = os.clock()
				print(`[AfterChalet] {player.UserId} : sentier rapide {from} -> {destination}`)
			end
			return
		end
	end
end

-- Déblocage du Refuge quand le grand chalet s'achève (SummitService écrit `gc`) : plaques relues.
local function unlockTick(player: Player, session: Session)
	local data = profileData(player)
	if data == nil then
		return
	end
	local complete = SummitRules.IsComplete(data.gc)
	if complete ~= session.summitComplete then
		session.summitComplete = complete
		syncPlates(player, session, data.ac)
		fireProgress(player, { kind = "PadsChanged" })
	end
end

-- ===== Cycle de vie des joueurs =====

local function onOccupied(player: Player, index: number)
	local station = ValleyService.GetStationFolder(index)
	if station == nil then
		return
	end
	local old = sessions[player]
	if old then
		clearPlates(old)
		old.folder:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = AfterChalet.FolderName
	folder.Parent = station
	sessions[player] = {
		index = index,
		folder = folder,
		chalets = { newView(), newView() },
		plates = {},
		summitPost = nil,
		groundY = {},
		summitComplete = false,
		trailArmed = true,
		arrivalPost = nil,
		lastTrailAt = 0,
	}
	rebuild(player)
end

local function onReleased(player: Player)
	local session = sessions[player]
	if session then
		clearPlates(session)
		session.folder:Destroy()
	end
	sessions[player] = nil
end

-- ===== Lecture, Studio (MET_Debug) =====

function AfterChaletService.GetState(player: Player): number?
	local data = profileData(player)
	return if data then data.ac else nil
end

function AfterChaletService.GetDebugState(player: Player): { [string]: any }
	local data = profileData(player)
	if data == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local ac = data.ac
	local session = sessions[player]
	local chalets: { [string]: any } = {}
	for chalet = 1, AfterChaletRules.ChaletCount do
		local id = AfterChaletRules.ChaletId(chalet) :: string
		local view = if session then session.chalets[chalet] else nil
		local placed = 0
		if view then
			for _ in view.pieces do
				placed += 1
			end
		end
		chalets[id] = {
			pieces = `{AfterChaletRules.Count(ac, chalet)} / {AfterChaletRules.PieceCount(chalet)}`,
			unlocked = AfterChaletRules.Unlocked(ac, chalet, SummitRules.IsComplete(data.gc)),
			exterior = AfterChaletRules.ExteriorOf(ac, chalet).id,
			interior = AfterChaletRules.InteriorOf(ac, chalet).id,
			placedModels = placed,
			temporaries = if view then #view.temporaries else 0,
			furniture = if view then #view.interior else 0,
			ice = if view then view.ice ~= nil else false,
			post = if view then view.post ~= nil else false,
		}
	end
	local plates: { string } = {}
	for _, entry in AfterChaletRules.Visible(ac, SummitRules.IsComplete(data.gc)) do
		table.insert(plates, `{entry.padId} ({entry.price} c)`)
	end
	return {
		ok = true,
		ac = ac,
		summitComplete = SummitRules.IsComplete(data.gc),
		chalets = chalets,
		plates = plates,
		posts = table.concat(AfterChaletRules.Posts(ac), ","),
		summitPost = if session then session.summitPost ~= nil else false,
		offlineExtraSeconds = AfterChaletRules.OfflineExtraSeconds(ac),
		provisionalPrices = EconomyAfterChalet.Provisional,
	}
end

-- Pose les `n` premiers morceaux de `chaletId` SANS débit (Studio) ; le Refuge est complété avant le Lac.
-- Studio ET store de test ou en mémoire (PlayerDataService.CanResetProfile, comme VillageService) : jamais d'écriture
-- de débogage dans le store de production, même quand Studio a l'accès aux API (revue QA du 2026-12-09).
function AfterChaletService.SetPiecesForDebug(player: Player, chaletId: unknown, n: unknown): boolean
	local data = profileData(player)
	local chalet = AfterChaletRules.IndexOf(chaletId)
	if
		not IS_STUDIO
		or not PlayerDataService.CanResetProfile()
		or data == nil
		or chalet == nil
		or typeof(n) ~= "number"
	then
		return false
	end
	local ac = data.ac
	for c = 1, chalet - 1 do
		ac = AfterChaletRules.WithPieces(ac, c, AfterChaletRules.PieceCount(c))
	end
	ac = AfterChaletRules.WithPieces(ac, chalet, n)
	local sanitized = AfterChaletRules.Sanitize(ac)
	setAc(player, data, sanitized)
	rebuild(player)
	return true
end

-- Remet à zéro les chalets 2 et 3 SEULS (ac = 0 : morceaux, styles achetés et choisis). Même garde que ci-dessus.
function AfterChaletService.ResetForDebug(player: Player): boolean
	local data = profileData(player)
	if not IS_STUDIO or not PlayerDataService.CanResetProfile() or data == nil then
		return false
	end
	setAc(player, data, 0)
	rebuild(player)
	return true
end

-- ===== Inventaire des modèles (une ligne au démarrage) =====

local function inventory()
	local names: { [string]: boolean } = {}
	for _, id in AfterChalet.Order do
		local models = AfterChaletModels[id]
		for _, name in models.pieces do
			names[name] = true
		end
		if models.trailPost then
			names[models.trailPost] = true
		end
		names[models.scaffold] = true
		for _, pile in models.piles do
			names[pile] = true
		end
		for _, style in models.exterior do
			if style.overlay then
				names[style.overlay] = true
			end
		end
		for _, style in models.interior do
			for _, entry in style.items do
				names[entry.asset] = true
			end
		end
	end
	local total, found = 0, 0
	local absent: { string } = {}
	for name in names do
		total += 1
		if findAsset(name) then
			found += 1
		else
			table.insert(absent, name)
		end
	end
	table.sort(absent)
	if #absent == 0 then
		print(`[AfterChalet] modèles : {found} / {total} présents dans ReplicatedStorage.MET_Assets`)
	else
		warn(
			`[AfterChalet] modèles : {found} / {total} présents ; absents (non posés, aucune erreur) : {table.concat(
				absent,
				", "
			)}`
		)
	end
end

-- ===== Init / Start =====

function AfterChaletService.Init()
	terrainParams.FilterDescendantsInstances = { Workspace.Terrain }
end

function AfterChaletService.Start()
	-- Test PS5 du 14/12 (option A cachée) : un palier qui s'ouvre montre les morceaux de ses clés.
	EconomyService.MultTierChanged:Connect(function(player: Player)
		local session = sessions[player]
		local data = profileData(player)
		if session and data then
			syncPlates(player, session, data.ac)
		end
	end)
	Net.OnServerEvent(Network.Names.ChaletStyle, AfterChaletRequests.Validators.ChaletStyle, onChaletStyle)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		publish(player)
		if sessions[player] then
			rebuild(player)
		end
	end)
	ValleyService.ValleyOccupied:Connect(function(player: Player, index: number)
		task.spawn(onOccupied, player, index)
	end)
	ValleyService.ValleyReleased:Connect(onReleased)
	Players.PlayerRemoving:Connect(onReleased)
	task.spawn(inventory)
	for _, player in Players:GetPlayers() do
		publish(player)
		local index = ValleyService.GetValleyIndex(player)
		if index and ValleyService.IsOccupiedBy(player) and sessions[player] == nil then
			task.spawn(onOccupied, player, index)
		end
	end
	task.spawn(function()
		local poll = AfterChalet.TrailPollSeconds
		local unlockEvery = math.max(1, math.floor(1 / poll))
		local step = 0
		while true do
			task.wait(poll)
			step += 1
			for player, session in sessions do
				local ok, err = pcall(function()
					if ValleyService.IsOccupiedBy(player) then
						trailTick(player, session)
						if step % unlockEvery == 0 then
							unlockTick(player, session)
						end
					end
				end)
				if not ok then
					warn(`[AfterChalet] {err}`)
				end
			end
		end
	end)
end

return AfterChaletService
