--!strict
-- VisitorController : figurants des visiteurs (au plus 15, sans Humanoid), bulles, pièces « +5,00 € » flottantes, à partir de l'instantané VisitorState. Propriétaire : lead-luau-developer.
--
-- Principes (GDD v1.1 §5, docs/TechnicalArchitecture.md §3 et §8 quinquies) :
-- - AFFICHAGE seulement : le serveur simule (VisitorService) et envoie, une fois par seconde, l'état compact de
--   la vallée où se trouve le personnage (UnreliableRemoteEvent VisitorState, VisitorCodec). Rien n'est renvoyé.
-- - Au plus Economy.Visitors.MaxVisible figurants (15 sur tous les appareils, D3 ; 10 sur appareil tactile en
--   qualité graphique basse, budget §6 de TechnicalArchitecture), choisis par VisitorRules.SelectVisible :
--   file du téléski d'abord, puis location et café, puis piste. Figurant = quelques Parts ancrées et soudées,
--   sans collision, sans requête, sans ombre ; réutilisés (pool), jamais détruits pendant la partie.
-- - Trajets reconstruits localement depuis les attributs répliqués de la station (gares du téléski, points de la
--   piste, position et rotation de la location et du café) ; hauteur par rayon vertical sur le Terrain (cache).
--   Entre deux instantanés, l'avancement d'une étape minutée est extrapolé (durée et TimeScale connus).
-- - Bulles (Strings.Bubbles) : 4 au plus à la fois. Pièces : forfaits à la gare aval, locations devant la location,
--   chocolats devant le café (montant cumulé de la seconde).
-- - Aucun instantané depuis 3 s (fenêtre fermée, autre vallée, station fermée) : figurants masqués.
-- - Critère 19c (risque QA R3, 2026-12-06) : un figurant ou une pièce inutilisé est RANGÉ HORS du Workspace
--   (Parent = nil, référence gardée dans le pool) au lieu d'être déplacé à Y = -500, qui est la hauteur de
--   destruction par défaut (Workspace.FallenPartsDestroyHeight) : rien ne dépend plus de cette valeur, et un
--   figurant rangé ne coûte ni rendu ni physique.
-- - Alpha, lot 2 : deux lignes (DomainRules.Lines sur les attributs répliqués : téléski et sa piste, télésiège et sa
--   piste) ; file du télésiège par rangées de 4 devant sa gare aval, skieurs assis à la hauteur des sièges pendant la
--   montée, descente de la piste du télésiège. Pièce du forfait : prix du forfait domaine du propriétaire de la vallée
--   (attribut LiftPassPrice, 5 € ou 8 €).
-- - DEC-058 (PNJ réalistes dès le départ) : chaque visiteur est montré avec le modèle P9 de son archétype
--   (CharacterLooks.ArchetypeOf : identifiant et location, déterministe), sans version ni achat. Blocs seulement en
--   SECOURS (un des 4 modèles absent de MET_Assets : tous en blocs) ou en qualité graphique basse (niveaux 1 à 3, tous
--   appareils ; « automatique » = normal ; Config/Characters.LowQualityBlocks, affichage seulement, à mesurer par la
--   QA) : CharacterLooks.ShowVisitorModels, lu une fois par instantané.
--   Modèle copié une fois puis gardé dans un pool par modèle (au plus un corps par figurant) ; racine Jacket
--   ancrée, autres pièces soudées ; veste, casque ou bonnet et skis recolorés par visiteur. À pied : skis et bâtons
--   masqués, modèle abaissé de SoleHeight, jambes balancées autour de la hanche (C0 des soudures) ; sur les skis :
--   glisse, jambes droites. Pivot au sol porté par Jacket.PivotOffset : GetPivot seulement, jamais WorldPivot.
-- - Lot V1-G (Guide des Neiges, CONTENU_V1 §3.10) : tant que le propriétaire de la vallée a GuideVisitLeft > 0, un des
--   figurants visibles prend l'allure de l'inspecteur : modèle Characters/MET_NPC_Inspector_A recoloré (manteau
--   #2B3A55, chapeau #1B2A4E, écharpe) s'il est importé ; sinon REPLI : son corps habituel (Art ou blocs) aux couleurs
--   de l'inspecteur, avec un carnet rouge à la main gauche (couleurs rendues après la visite).
-- - DEC-099 (routines animées, Utilities/VisitorMotion) : file du télésiège par rangées de 4 sous les places, tournée
--   vers la ligne ; montée ASSISE sur un siège du télésiège animé (ChairLiftController : siège le plus proche de
--   l'avancement du visiteur, gardé ensuite, place libre ni joueur ni autre figurant ; jambes à l'équerre), attente à
--   la ligne avant le passage du siège et à côté de la gare amont après l'arrivée ; descente en virages en S avec
--   inclinaison ; piétinement dans les files et en terrasse ; gorgée au café. Détail par distance : gestes à moins de
--   VisitorMotion.GestureStuds de la caméra, figurant rangé au-delà de HideStuds. Sans ligne animée : ancien trajet.
-- - 2026-12-09 (« la nuit, on traverse encore les PNJ ») : les figurants au sol s'écartent devant chaque dameuse en
--   route (GroomerController.GetObstacles, GroomerRules.YieldOffset), puis reprennent leur place ; diagnostics
--   GroomerController.NoteNpc (écartés, entrés dans l'emprise).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local BuildGeometry = require(Utilities:WaitForChild("BuildGeometry"))
local BuildingModels = require(Utilities:WaitForChild("BuildingModels"))
local ChairCycle = require(Utilities:WaitForChild("ChairCycle"))
local ChairLift = require(Config:WaitForChild("ChairLift"))
local Buildings = require(Config:WaitForChild("Buildings"))
local Characters = require(Config:WaitForChild("Characters"))
local CharacterLooks = require(Utilities:WaitForChild("CharacterLooks"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local DomainRules = require(Utilities:WaitForChild("DomainRules"))
local Economy = require(Config:WaitForChild("Economy"))
local Format = require(Utilities:WaitForChild("Format"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local VisitorCodec = require(Utilities:WaitForChild("VisitorCodec"))
local VisitorMotion = require(Utilities:WaitForChild("VisitorMotion"))
local VisitorRules = require(Utilities:WaitForChild("VisitorRules"))
local VisitorTypes = require(Types:WaitForChild("Visitor"))
local AlphaTypes = require(Types:WaitForChild("Alpha"))
local World = require(Config:WaitForChild("World"))
local ValleyTemplate = require(Config:WaitForChild("ValleyTemplate"))

local GroomerRules = require(Utilities:WaitForChild("GroomerRules"))

local Feedback = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Feedback"))
local Strings = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Strings"))
local ChairLiftController = require(script.Parent:WaitForChild("ChairLiftController"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local GroomerController = require(script.Parent:WaitForChild("GroomerController"))
local InputController = require(script.Parent:WaitForChild("InputController"))

type Snapshot = VisitorTypes.Snapshot
type SnapshotVisitor = VisitorTypes.SnapshotVisitor

-- Lieux de la station dans le plan local de la vallée (nil : objet absent ou pas encore reçu).
type Geometry = {
	valley: number,
	origin: CFrame,
	liftBottom: Vector2?,
	liftTop: Vector2?,
	liftAway: Vector2, -- direction de la file (du haut vers le bas, au-delà de la gare aval)
	slope: { Vector2 }, -- points de la piste (haut -> bas)
	rentalFront: Vector2?,
	rentalOut: Vector2, -- direction de la file devant la location
	cafeFront: Vector2?,
	cafeOut: Vector2,
	-- Lot 2 : ligne du télésiège (nil : pas de télésiège en service) et forfait du propriétaire (centimes).
	chairBottom: Vector2?,
	chairTop: Vector2?,
	chairAway: Vector2,
	chairSlope: { Vector2 },
	passPrice: number,
	-- DEC-058 : visiteurs montrés avec leur modèle P9 (false : blocs, secours ou qualité basse ;
	-- CharacterLooks.ShowVisitorModels).
	visitorModels: boolean,
	-- Lot V1-G : visite du Guide des Neiges en cours dans cette vallée (attribut GuideVisitLeft du propriétaire) et modèle
	-- de l'inspecteur utilisable (importé, visiteurs modélisés).
	guideVisit: boolean,
	inspectorModel: boolean,
	-- DEC-099 : propriétaire de la vallée (télésiège animé de SA station, ChairLiftController.FindLine).
	ownerUserId: number,
}

-- Jambe d'un modèle de l'Art : soudure à la racine, balancée autour de la hanche (haut de la boîte de la jambe).
-- C0 = before * rotation * after (before : racine -> hanche ; after : hanche -> jambe au repos).
type Leg = { weld: Weld, before: CFrame, after: CFrame, sign: number }

-- Corps d'un figurant : blocs (un par figurant, couleurs fixes) ou copie d'un modèle de l'Art (P9, pool par modèle).
type Body = {
	key: string, -- BLOCKS ou chemin du modèle (Config/Characters)
	model: Model,
	root: BasePart, -- seule pièce ancrée ; les autres y sont soudées
	rootOffset: CFrame, -- pivot (au sol sous les skis, LookVector = face) -> racine
	sole: number, -- studs retirés à pied (skis masqués) : attribut SoleHeight du modèle
	gear: { BasePart }, -- skis et bâtons : masqués à pied
	gearShown: boolean,
	legs: { Leg },
	legAngle: number,
	legSit: number, -- DEC-099 : jambes tournées vers l'avant (assis sur le télésiège), rad
	jacket: BasePart?, -- recolorés par visiteur (modèles de l'Art)
	hat: BasePart?,
	skis: BasePart?,
	colorId: number?, -- visiteur dont les couleurs sont posées
	-- Lot V1-G, repli sans modèle d'inspecteur : allure posée sur ce corps (couleurs d'origine gardées, carnet rouge).
	inspector: boolean,
	saved: { [BasePart]: Color3 }?,
	notebook: Part?,
	bubble: BillboardGui,
	bubbleText: TextLabel,
	-- DEC-103 : bras qui salue dans la file (manche + moufle, caché hors du geste ; les modèles P9 n'ont pas de bras
	-- séparés). Soudure réglée à l'épaule droite (repère de la racine).
	wave: WaveArm?,
}

type WaveArm = { arm: BasePart, mitten: BasePart, weld: Weld, shoulder: CFrame, shown: boolean, angle: number }

type Figure = {
	block: Body, -- corps en blocs de ce figurant (toujours prêt)
	body: Body, -- corps montré : `block` ou un corps de l'Art emprunté au pool
	id: number?,
	position: Vector3?, -- point au sol (dessous des skis), lissé
	facing: CFrame, -- orientation seule (LookVector = sens de la marche)
	stride: number, -- studs parcourus à pied (balancement des jambes)
	-- 2026-12-09 : écart devant une dameuse (côté gardé tant qu'il s'écarte) ; dans son emprise (diagnostic).
	yieldSide: number?,
	inside: boolean,
	-- DEC-099 : siège k et place 1..4 du télésiège animé tenus par ce figurant pendant la montée du visiteur chairFor.
	chairSeat: number?,
	chairPlace: number?,
	chairFor: number?,
	hiddenFar: boolean, -- rangé parce que trop loin de la caméra (VisitorMotion.HideStuds)
}

type Coin = { part: Part, gui: BillboardGui, label: TextLabel, startedAt: number, base: Vector3, active: boolean }

local S = VisitorTypes.Stages
local SATTR = ClientContract.SlopeAttributes
local LATTR = ClientContract.LiftAttributes
local BATTR = ClientContract.BuildingAttributes
local VATTR = ClientContract.ValleyAttributes

local FOLDER_NAME = "MET_Visitors"
local SNAPSHOT_TIMEOUT = 3
local MAX_BUBBLES = 4
local COIN_POOL = 8
local COIN_SECONDS = 1.8
local SNAP_DISTANCE = 60
local FOLLOW_RATE = 8
local QUEUE_SPACING = 2.4
local GROUND_CACHE_MAX = 4000
local JACKETS = {
	Color3.fromHex("C8282E"),
	Color3.fromHex("2F6FD6"),
	Color3.fromHex("F2B134"),
	Color3.fromHex("3E9B5A"),
	Color3.fromHex("7A4FB5"),
	Color3.fromHex("E36F2C"),
}
-- Modèles de l'Art (fiches npc_*) : casque blanc ou anthracite, skis Nuit, rouges ou blancs.
local HELMETS = { Color3.fromHex("F2F2EE"), Color3.fromHex("3B3F46") }
local SKIS = { Color3.fromHex("1B2A4E"), Color3.fromHex("C8282E"), Color3.fromHex("F2F2EE") }
local BLOCKS = "Blocks" -- clé du corps en blocs
local BLOCK_ROOT_HEIGHT = 2.75 -- racine (torse) des blocs au-dessus du sol, sur les skis
local BLOCK_SOLE = 0.15 -- à pied : racine à 2,6
local WALK_SPEED_MIN = 0.5 -- studs/s : en dessous, jambes au repos
local BUBBLE_ABOVE_TOP = 3.2 -- studs entre le haut du modèle de l'Art et sa bulle
-- Lot V1-G : inspecteur du Guide des Neiges (Config/Characters.Inspector) ; carnet du repli dans la main gauche
-- (repère du pivot : face = -Z, gauche = -X), à hauteur de taille.
local INSPECTOR = Characters.Inspector
local NOTEBOOK_SIZE = Vector3.new(0.7, 0.9, 0.2)
local NOTEBOOK_AT = CFrame.new(-0.95, 2.5, -0.55)

local VisitorController = {}

local folder: Folder? = nil
local figures: { Figure } = {}
local artPools: { [string]: { Body } } = {} -- corps de l'Art libres, par modèle
local artBroken: { [string]: boolean } = {} -- modèle illisible (pas de racine) : blocs, signalé une fois
local coins: { Coin } = {}
local snapshot: Snapshot? = nil
local inspectorId: number? = nil -- lot V1-G : visiteur qui a l'allure de l'inspecteur pendant une visite du Guide
local receivedAt = 0
local geometry: Geometry? = nil
local shown: { [number]: boolean } = {}
local groundCache: { [number]: number } = {}
local groundCacheSize = 0
local groundValley = 0
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

-- ===== Fabrication (pool) =====

local function newPart(name: string, size: Vector3, color: Color3, parent: Instance, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		part.Shape = shape
	end
	part.Parent = parent
	return part
end

local function weldTo(root: Part, part: BasePart, offset: CFrame)
	part.CFrame = root.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = part
end

-- DEC-103 : bras qui salue (manche + moufle) soudé à l'épaule droite `shoulderPivot` (repère du pivot du corps), caché.
local WAVE_ARM_LENGTH = 1.5
local MITTEN_COLOR = Color3.fromHex("2A2F3A")

local function newWaveArm(model: Model, root: BasePart, rootOffset: CFrame, shoulderPivot: Vector3): WaveArm
	local arm = newPart("WaveArm", Vector3.new(0.42, WAVE_ARM_LENGTH, 0.42), MITTEN_COLOR, model)
	arm.Transparency = 1
	local mitten = newPart("WaveMitten", Vector3.new(0.5, 0.5, 0.5), MITTEN_COLOR, model, Enum.PartType.Ball)
	mitten.Transparency = 1
	local shoulder = rootOffset:Inverse() * CFrame.new(shoulderPivot)
	local weld = Instance.new("Weld")
	weld.Part0 = root
	weld.Part1 = arm
	weld.C0 = shoulder * CFrame.new(0, -WAVE_ARM_LENGTH / 2, 0)
	arm.CFrame = root.CFrame * weld.C0
	weld.Parent = arm
	mitten.CFrame = arm.CFrame * CFrame.new(0, -WAVE_ARM_LENGTH / 2 - 0.15, 0)
	local hold = Instance.new("WeldConstraint")
	hold.Part0 = arm
	hold.Part1 = mitten
	hold.Parent = mitten
	return { arm = arm, mitten = mitten, weld = weld, shoulder = shoulder, shown = false, angle = 0 }
end

-- Montre le bras levé à `angle` (rad, autour de l'axe avant à l'épaule), ou le cache. N'écrit que ce qui change.
local function setWave(body: Body, shown: boolean, angle: number, color: Color3?)
	local wave = body.wave
	if wave == nil or (not shown and not wave.shown) then
		return
	end
	if wave.shown ~= shown then
		wave.shown = shown
		wave.arm.Transparency = if shown then 0 else 1
		wave.mitten.Transparency = if shown then 0 else 1
		if shown and color then
			wave.arm.Color = color
		end
	end
	if shown and math.abs(wave.angle - angle) > 0.01 then
		wave.angle = angle
		wave.weld.C0 = wave.shoulder * CFrame.Angles(0, 0, angle) * CFrame.new(0, -WAVE_ARM_LENGTH / 2, 0)
	end
end

local function newBubble(model: Model, adornee: BasePart, offsetY: number): (BillboardGui, TextLabel)
	local bubble = Instance.new("BillboardGui")
	bubble.Name = "Bubble"
	bubble.Size = UDim2.fromOffset(190, 44)
	bubble.StudsOffset = Vector3.new(0, offsetY, 0)
	bubble.MaxDistance = 160
	bubble.AlwaysOnTop = false
	bubble.Enabled = false
	bubble.Adornee = adornee
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromHex("F4F7FB")
	frame.BackgroundTransparency = 0.05
	frame.Parent = bubble
	local cornerShape = Instance.new("UICorner")
	cornerShape.CornerRadius = UDim.new(0.4, 0)
	cornerShape.Parent = frame
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(0.92, 0.8)
	text.Position = UDim2.fromScale(0.04, 0.1)
	text.Font = Enum.Font.GothamMedium
	text.TextScaled = true
	text.TextColor3 = Color3.fromHex("1B2A4E")
	text.Parent = frame
	bubble.Parent = model
	return bubble, text
end

-- Corps en blocs (secours : modèle absent, ou qualité graphique basse) : couleurs fixes par figurant.
local function newBlockBody(index: number): Body
	local model = Instance.new("Model")
	model.Name = `Visitor{index}`
	local jacket = JACKETS[(index - 1) % #JACKETS + 1]
	local root = newPart("Root", Vector3.new(1.4, 2, 0.8), jacket, model)
	root.Anchored = true
	local legs = newPart("Legs", Vector3.new(1.2, 1.6, 0.7), Color3.fromHex("2A2F3A"), model)
	weldTo(root, legs, CFrame.new(0, -1.8, 0))
	local head = newPart("Head", Vector3.new(1.1, 1.1, 1.1), Color3.fromHex("F1C9A5"), model, Enum.PartType.Ball)
	weldTo(root, head, CFrame.new(0, 1.6, 0))
	local hat = newPart("Hat", Vector3.new(1.15, 0.5, 1.15), jacket:Lerp(Color3.new(1, 1, 1), 0.5), model)
	weldTo(root, hat, CFrame.new(0, 2.15, 0))
	local skis: { BasePart } = {}
	for side = -1, 1, 2 do
		local ski = newPart(`Ski{side}`, Vector3.new(0.3, 0.12, 4.2), Color3.fromHex("1B2A4E"), model)
		weldTo(root, ski, CFrame.new(side * 0.35, -2.6, -0.4))
		table.insert(skis, ski)
	end
	local bubble, text = newBubble(model, head, 4.2)
	model.PrimaryPart = root
	local wave =
		newWaveArm(model, root, CFrame.new(0, BLOCK_ROOT_HEIGHT, 0), Vector3.new(0.9, BLOCK_ROOT_HEIGHT + 0.8, 0))
	-- Créé rangé (hors du Workspace) : showFigure le sort à sa première attribution. Les soudures gardent les
	-- décalages posés par weldTo.
	return {
		key = BLOCKS,
		model = model,
		root = root,
		rootOffset = CFrame.new(0, BLOCK_ROOT_HEIGHT, 0),
		sole = BLOCK_SOLE,
		gear = skis,
		gearShown = true,
		legs = {},
		legAngle = 0,
		legSit = 0,
		jacket = nil,
		hat = nil,
		skis = nil,
		colorId = nil,
		inspector = false,
		saved = nil,
		notebook = nil,
		bubble = bubble,
		bubbleText = text,
		wave = wave,
	}
end

-- Boîte d'une pièce dans le repère du pivot (alignée sur ses axes) : (min, max).
local function boundsIn(pivot: CFrame, part: BasePart): (Vector3, Vector3)
	local half = part.Size / 2
	local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local corner = pivot:PointToObjectSpace(
					part.CFrame:PointToWorldSpace(Vector3.new(half.X * sx, half.Y * sy, half.Z * sz))
				)
				low = low:Min(corner)
				high = high:Max(corner)
			end
		end
	end
	return low, high
end

-- Corps copié d'un modèle de l'Art (P9 : MeshParts ancrées, PrimaryPart = Jacket, pivot au sol entre les pieds porté
-- par Jacket.PivotOffset : GetPivot seulement, jamais WorldPivot). Racine ancrée, autres pièces soudées (Weld), jambes
-- balancées par leur C0. nil si le modèle est absent ou sans racine.
local function newArtBody(path: string): Body?
	local asset = BuildingModels.FindAsset(path)
	if asset == nil or not asset:IsA("Model") then
		return nil
	end
	local model = (asset :: Model):Clone()
	local primary = model.PrimaryPart or model:FindFirstChild("Jacket")
	if primary == nil or not primary:IsA("BasePart") then
		model:Destroy()
		return nil
	end
	local root = primary :: BasePart
	local pivot = model:GetPivot()
	local gear: { BasePart } = {}
	local legs: { Leg } = {}
	local top = 0
	local jacketHigh: Vector3? = nil
	local jacketLow: Vector3? = nil
	for _, descendant in model:GetDescendants() do
		if not descendant:IsA("BasePart") then
			continue
		end
		local part = descendant :: BasePart
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		local low, high = boundsIn(pivot, part)
		top = math.max(top, high.Y)
		if part.Name == "Jacket" then
			jacketLow, jacketHigh = low, high
		end
		if part.Name == "Skis" or part.Name == "Poles" then
			table.insert(gear, part)
		end
		if part == root then
			part.Anchored = true
			continue
		end
		local weld = Instance.new("Weld")
		weld.Part0 = root
		weld.Part1 = part
		weld.C0 = root.CFrame:ToObjectSpace(part.CFrame)
		weld.Parent = part
		part.Anchored = false
		part.Massless = true
		if part.Name == "LeftLeg" or part.Name == "RightLeg" then
			local hip = Vector3.new((low.X + high.X) / 2, high.Y, (low.Z + high.Z) / 2)
			table.insert(legs, {
				weld = weld,
				before = root.CFrame:ToObjectSpace(pivot * CFrame.new(hip)),
				after = CFrame.new(-hip) * pivot:ToObjectSpace(part.CFrame),
				sign = if part.Name == "LeftLeg" then 1 else -1,
			})
		end
	end
	local rootOffset = pivot:ToObjectSpace(root.CFrame)
	local sole = model:GetAttribute("SoleHeight")
	local hat = model:FindFirstChild("Helmet") or model:FindFirstChild("Beanie")
	local jacket = model:FindFirstChild("Jacket")
	local skis = model:FindFirstChild("Skis")
	local bubble, text = newBubble(model, root, top - rootOffset.Position.Y + BUBBLE_ABOVE_TOP)
	-- DEC-103 : épaule droite = haut de la veste, côté +X (droite du visiteur, face -Z) ; repli sous la tête.
	local shoulder = if jacketLow and jacketHigh
		then Vector3.new(jacketHigh.X - 0.2, jacketHigh.Y - 0.3, (jacketLow.Z + jacketHigh.Z) / 2)
		else Vector3.new(0.75, top - 1.4, 0)
	local wave = newWaveArm(model, root, rootOffset, shoulder)
	model.Name = `Visitor_{model:GetAttribute("Archetype") or "Art"}`
	model.PrimaryPart = root
	return {
		key = path,
		model = model,
		root = root,
		rootOffset = rootOffset,
		sole = if typeof(sole) == "number" and sole == sole then math.clamp(sole, 0, 1) else 0,
		gear = gear,
		gearShown = true,
		legs = legs,
		legAngle = 0,
		legSit = 0,
		jacket = if jacket and jacket:IsA("BasePart") then jacket :: BasePart else nil,
		hat = if hat and hat:IsA("BasePart") then hat :: BasePart else nil,
		skis = if skis and skis:IsA("BasePart") then skis :: BasePart else nil,
		colorId = nil,
		inspector = false,
		saved = nil,
		notebook = nil,
		bubble = bubble,
		bubbleText = text,
		wave = wave,
	}
end

-- Corps de l'Art libre pour ce modèle (pool ; créé au besoin, au plus un par figurant).
local function takeArtBody(path: string): Body?
	local pool = artPools[path]
	if pool == nil then
		pool = {}
		artPools[path] = pool
	end
	local body = table.remove(pool)
	if body then
		return body
	end
	if artBroken[path] then
		return nil
	end
	local made = newArtBody(path)
	if made == nil then
		artBroken[path] = true
		warn(`[Visitor] Modèle de visiteur illisible ({path}) : figurants en blocs`)
	end
	return made
end

local function newFigure(index: number): Figure
	local block = newBlockBody(index)
	return {
		block = block,
		body = block,
		id = nil,
		position = nil,
		facing = CFrame.identity,
		stride = 0,
		yieldSide = nil,
		inside = false,
		chairSeat = nil,
		chairPlace = nil,
		chairFor = nil,
		hiddenFar = false,
	}
end

-- Lot V1-G, repli (modèle de l'inspecteur absent ou visiteurs en blocs) : le corps du visiteur choisi prend le manteau
-- bleu nuit, le chapeau et un carnet rouge ; `on = false` rend ses couleurs (paintFor repeint au prochain passage).
local function setInspectorLook(body: Body, on: boolean)
	if body.inspector == on then
		return
	end
	body.inspector = on
	if on then
		local saved: { [BasePart]: Color3 } = {}
		local coat: BasePart? = body.jacket or (if body.key == BLOCKS then body.root else nil)
		local hatFound = body.hat or body.model:FindFirstChild("Hat")
		local hat: BasePart? = if hatFound and hatFound:IsA("BasePart") then hatFound :: BasePart else nil
		if coat then
			saved[coat] = coat.Color
			coat.Color = INSPECTOR.coat
		end
		if hat then
			saved[hat] = hat.Color
			hat.Color = INSPECTOR.hat
		end
		body.saved = saved
		local notebook = body.notebook
		if notebook == nil then
			local made = newPart("Notebook", NOTEBOOK_SIZE, INSPECTOR.notebook, body.model)
			-- Weld à C0 explicite (repère de la racine) : la place reste juste même après un rangement hors du Workspace.
			local weld = Instance.new("Weld")
			weld.Part0 = body.root
			weld.Part1 = made
			weld.C0 = body.rootOffset:Inverse() * NOTEBOOK_AT
			weld.Parent = made
			body.notebook = made
			notebook = made
		end
		if notebook then
			notebook.Parent = body.model
		end
	else
		for part, color in body.saved or {} do
			part.Color = color
		end
		body.saved = nil
		local notebook = body.notebook
		if notebook then
			notebook.Parent = nil
		end
		body.colorId = nil -- couleurs du visiteur reposées par paintFor
	end
end

-- Lot V1-G : couleurs du modèle de l'inspecteur (pool réservé à ce modèle), posées une fois.
local function paintInspectorModel(body: Body)
	if body.colorId == -1 then
		return
	end
	body.colorId = -1
	if body.jacket then
		body.jacket.Color = INSPECTOR.coat
	end
	if body.hat then
		body.hat.Color = INSPECTOR.hat
	end
	local scarf = body.model:FindFirstChild("Beanie")
	if scarf and scarf:IsA("BasePart") and scarf ~= body.hat then
		scarf.Color = INSPECTOR.scarf
	end
end

-- Range un figurant hors du Workspace (critère 19c : aucune dépendance à FallenPartsDestroyHeight). Un corps de
-- l'Art retourne au pool ; le figurant reprend son corps en blocs (rangé).
local function parkFigure(figure: Figure)
	local body = figure.body
	setInspectorLook(body, false)
	setWave(body, false, 0)
	body.bubble.Enabled = false
	body.model.Parent = nil
	if body ~= figure.block then
		local pool = artPools[body.key]
		if pool then
			table.insert(pool, body)
		end
		figure.body = figure.block
	end
end

-- Donne au figurant le corps voulu (BLOCKS ou chemin d'un modèle de l'Art ; blocs si le modèle manque).
local function setBody(figure: Figure, key: string)
	if figure.body.key == key then
		return
	end
	parkFigure(figure)
	if key ~= BLOCKS then
		local art = takeArtBody(key)
		if art then
			figure.body = art
		end
	end
end

-- Remet le corps du figurant dans le dossier des visiteurs (avant de le placer).
local function showFigure(figure: Figure)
	local container = folder
	local model = figure.body.model
	if container and model.Parent ~= container then
		model.Parent = container
	end
end

-- Couleurs d'un corps de l'Art pour ce visiteur (veste, casque ou bonnet, skis), posées seulement au changement.
local function paintFor(body: Body, id: number)
	if body.colorId == id then
		return
	end
	body.colorId = id
	local jacketColor = JACKETS[id % #JACKETS + 1]
	if body.jacket then
		body.jacket.Color = jacketColor
	end
	local hat = body.hat
	if hat then
		hat.Color = if hat.Name == "Beanie"
			then jacketColor:Lerp(Color3.new(1, 1, 1), 0.35)
			else HELMETS[(id // #JACKETS) % #HELMETS + 1]
	end
	if body.skis then
		body.skis.Color = SKIS[(id // 3) % #SKIS + 1]
	end
end

-- Pose le corps : pivot au sol (abaissé de la semelle à pied), skis et bâtons masqués à pied, jambes balancées.
local function poseBody(body: Body, pivot: CFrame, onSkis: boolean, legAngle: number, sit: number?)
	local ground = if onSkis then pivot else pivot * CFrame.new(0, -body.sole, 0)
	body.root.CFrame = ground * body.rootOffset
	if body.gearShown ~= onSkis then
		body.gearShown = onSkis
		for _, part in body.gear do
			part.Transparency = if onSkis then 0 else 1
		end
	end
	local sitAngle = sit or 0
	if math.abs(body.legAngle - legAngle) > 0.002 or math.abs(body.legSit - sitAngle) > 0.002 then
		body.legAngle = legAngle
		body.legSit = sitAngle
		for _, leg in body.legs do
			leg.weld.C0 = leg.before * CFrame.Angles(legAngle * leg.sign + sitAngle, 0, 0) * leg.after
		end
	end
end

local function newCoin(): Coin
	local part = Instance.new("Part")
	part.Name = "Coin"
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(120, 36)
	gui.MaxDistance = 200
	gui.Enabled = false
	gui.Adornee = part
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.fromHex("FFD34D")
	label.TextStrokeTransparency = 0.3
	label.Parent = gui
	gui.Parent = part
	-- Rangée hors du Workspace tant qu'elle ne sert pas (critère 19c) : spawnCoin la sort.
	return { part = part, gui = gui, label = label, startedAt = 0, base = Vector3.zero, active = false }
end

-- Budget §6 de docs/TechnicalArchitecture.md : Economy.Visitors.MaxVisible (15) sur PC, console ET tactile (D3 :
-- « ~15 visiteurs visibles ») ; LOW_QUALITY_MAX_VISIBLE seulement sur appareil tactile réglé en qualité graphique
-- basse (niveau enregistré 1 à LOW_QUALITY_LEVEL ; « automatique » compte comme normal). La même qualité basse, sur
-- tous les appareils, montre les visiteurs en blocs (DEC-058, Config/Characters.LowQualityBlocks).
local LOW_QUALITY_MAX_VISIBLE = 10
local LOW_QUALITY_LEVEL = 3

local function isLowQuality(): boolean
	local ok, level = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel
	end)
	if not ok or typeof(level) ~= "EnumItem" or level == Enum.SavedQualitySetting.Automatic then
		return false
	end
	return level.Value >= 1 and level.Value <= LOW_QUALITY_LEVEL
end

local function visibleMax(): number
	if InputController.GetDevice() == "Touch" and isLowQuality() then
		return math.min(LOW_QUALITY_MAX_VISIBLE, Economy.Visitors.MaxVisible)
	end
	return Economy.Visitors.MaxVisible
end

-- ===== Géométrie de la station =====

local function numberAttr(instance: Instance, name: string): number?
	local value = instance:GetAttribute(name)
	return if typeof(value) == "number" then value else nil
end

local function parsePoints(value: unknown): { Vector2 }
	local points: { Vector2 } = {}
	if typeof(value) ~= "string" then
		return points
	end
	for pair in string.gmatch(value, "[^;]+") do
		local x, z = string.match(pair, "^(-?[%d%.]+),(-?[%d%.]+)$")
		local px, pz = tonumber(x), tonumber(z)
		if px and pz and #points < Economy.Slope.MaxPoints then
			table.insert(points, Vector2.new(px, pz))
		end
	end
	return points
end

-- Devant d'un bâtiment (porte côté -Z local) et direction de sa file.
local function frontOf(instance: Instance, kind: string): (Vector2?, Vector2)
	local x, z, rot = numberAttr(instance, BATTR.X), numberAttr(instance, BATTR.Z), numberAttr(instance, BATTR.Rot)
	local spec = Buildings.Specs[kind]
	if x == nil or z == nil or rot == nil or spec == nil then
		return nil, Vector2.new(0, -1)
	end
	-- Tranche B : orientation au degré (FineRot 0..14 ajoutés au cran).
	local fine = numberAttr(instance, BATTR.FineRot)
	local yaw = BuildGeometry.YawOf(rot + math.clamp(fine or 0, 0, 14) / 15)
	local out = BuildGeometry.Rotate(Vector2.new(0, -1), yaw)
	return Vector2.new(x, z) + out * (spec.footprint.Y / 2 + 2.5), out
end

local function readGeometry(index: number): Geometry?
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	local model = if container then container:FindFirstChild(World.ValleyPrefix .. index) else nil
	if model == nil then
		return nil
	end
	local originAttr = model:GetAttribute(VATTR.OriginCFrame)
	if typeof(originAttr) ~= "CFrame" then
		return nil
	end
	local geo: Geometry = {
		valley = index,
		origin = originAttr,
		liftBottom = nil,
		liftTop = nil,
		liftAway = Vector2.new(0, -1),
		slope = {},
		rentalFront = nil,
		rentalOut = Vector2.new(0, -1),
		cafeFront = nil,
		cafeOut = Vector2.new(0, -1),
		chairBottom = nil,
		chairTop = nil,
		chairAway = Vector2.new(0, -1),
		chairSlope = {},
		passPrice = Economy.Prices.LiftPass,
		visitorModels = false,
		guideVisit = false,
		inspectorModel = false,
		ownerUserId = 0,
	}
	-- Lot 2 : forfait domaine du propriétaire (attribut répliqué du Player ; affichage seulement).
	local ownerId = model:GetAttribute(VATTR.OwnerUserId)
	local owner = if typeof(ownerId) == "number" and ownerId > 0 then Players:GetPlayerByUserId(ownerId) else nil
	geo.ownerUserId = if typeof(ownerId) == "number" then ownerId else 0
	local pass = if owner then owner:GetAttribute(ClientContract.PlayerAttributes.LiftPassPrice) else nil
	if typeof(pass) == "number" and pass >= 0 then
		geo.passPrice = pass
	end
	-- DEC-058 : modèles P9 des visiteurs, sauf qualité graphique basse ou modèle absent (blocs).
	geo.visitorModels = CharacterLooks.ShowVisitorModels(isLowQuality(), BuildingModels.HasAsset)
	-- Lot V1-G : visite du Guide en cours chez le propriétaire (attribut répliqué, affichage seulement).
	local visitLeft = if owner then owner:GetAttribute(ClientContract.PlayerAttributes.GuideVisitLeft) else nil
	geo.guideVisit = typeof(visitLeft) == "number" and visitLeft > 0
	geo.inspectorModel = geo.visitorModels and BuildingModels.HasAsset(INSPECTOR.model)
	local station = model:FindFirstChild(World.StationName)
	if station == nil then
		return geo
	end
	-- Listes du DOMAINE lues sur les attributs (noms distincts des listes de la station : check_field_ownership.py).
	local domainSlopes: { AlphaTypes.DomainSlope } = {}
	local domainLifts: { AlphaTypes.DomainLift } = {}
	for _, child in station:GetChildren() do
		local bx, bz = numberAttr(child, LATTR.BottomX), numberAttr(child, LATTR.BottomZ)
		local tx, tz = numberAttr(child, LATTR.TopX), numberAttr(child, LATTR.TopZ)
		local liftId = numberAttr(child, LATTR.LiftId)
		if liftId and bx and bz and tx and tz then
			local bottom, top = Vector2.new(bx, bz), Vector2.new(tx, tz)
			local liftKind = child:GetAttribute(LATTR.LiftKind)
			table.insert(domainLifts, {
				id = liftId,
				kind = if liftKind == "Chair" then "Chair" else "TBar",
				bottom = bottom,
				top = top,
				level = numberAttr(child, LATTR.Level) or 1,
				lengthMeters = numberAttr(child, LATTR.LengthMeters) or 0,
			})
			if liftKind ~= "Chair" then
				geo.liftBottom, geo.liftTop = bottom, top
				if (bottom - top).Magnitude > 1 then
					geo.liftAway = (bottom - top).Unit
				end
			end
		end
		local slopeId = numberAttr(child, SATTR.SlopeId)
		if slopeId then
			local points = parsePoints(child:GetAttribute(SATTR.Points))
			if #points >= 2 then
				geo.slope = points
				local difficulty = child:GetAttribute(SATTR.Difficulty)
				table.insert(domainSlopes, {
					id = slopeId,
					points = points,
					lengthMeters = numberAttr(child, SATTR.LengthMeters) or 0,
					difficulty = if typeof(difficulty) == "string" then difficulty else "",
				})
			end
		end
		local kind = child:GetAttribute(BATTR.Kind)
		if numberAttr(child, BATTR.BuildingId) and (kind == "Rental" or kind == "Cafe") then
			local front, out = frontOf(child, kind)
			if kind == "Rental" then
				geo.rentalFront, geo.rentalOut = front, out
			else
				geo.cafeFront, geo.cafeOut = front, out
			end
		end
	end
	-- Lot 2 : mêmes lignes que le serveur (identifiants triés : ordre de la station).
	if DomainRules.Enabled() then
		table.sort(domainSlopes, function(a: AlphaTypes.DomainSlope, b: AlphaTypes.DomainSlope): boolean
			return a.id < b.id
		end)
		table.sort(domainLifts, function(a: AlphaTypes.DomainLift, b: AlphaTypes.DomainLift): boolean
			return a.id < b.id
		end)
		local lines = DomainRules.Lines({ slopes = domainSlopes, lifts = domainLifts })
		local tbar, chair = lines.tbar, lines.chair
		if tbar then
			geo.liftBottom, geo.liftTop = tbar.lift.bottom, tbar.lift.top
			if (tbar.lift.bottom - tbar.lift.top).Magnitude > 1 then
				geo.liftAway = (tbar.lift.bottom - tbar.lift.top).Unit
			end
			geo.slope = tbar.slope.points
		end
		if chair then
			geo.chairBottom, geo.chairTop = chair.lift.bottom, chair.lift.top
			if (chair.lift.bottom - chair.lift.top).Magnitude > 1 then
				geo.chairAway = (chair.lift.bottom - chair.lift.top).Unit
			end
			geo.chairSlope = chair.slope.points
		end
	end
	return geo
end

-- ===== Trajets =====

local function lerp2(a: Vector2, b: Vector2, t: number): Vector2
	return a + (b - a) * math.clamp(t, 0, 1)
end

local function alongPath(points: { Vector2 }, t: number): Vector2
	local total = 0
	for index = 2, #points do
		total += (points[index] - points[index - 1]).Magnitude
	end
	local remaining = total * math.clamp(t, 0, 1)
	for index = 2, #points do
		local segment = (points[index] - points[index - 1]).Magnitude
		if remaining <= segment and segment > 0 then
			return lerp2(points[index - 1], points[index], remaining / segment)
		end
		remaining -= segment
	end
	return points[#points]
end

local function liftQueueSpot(geo: Geometry, rank: number): Vector2
	local bottom = geo.liftBottom or World.VisitorEntrance
	-- File en léger zigzag au-delà de la gare aval.
	local side = Vector2.new(-geo.liftAway.Y, geo.liftAway.X) * (if rank % 2 == 0 then 0.6 else -0.6)
	return bottom + geo.liftAway * (4 + rank * QUEUE_SPACING) + side
end

-- Lot 2 : file du télésiège, par rangées de 4 (un siège) au-delà de sa gare aval.
local function chairQueueSpot(geo: Geometry, rank: number): Vector2
	local bottom = geo.chairBottom
	if bottom == nil then
		return liftQueueSpot(geo, rank)
	end
	local row, seat = rank // 4, rank % 4
	local side = Vector2.new(-geo.chairAway.Y, geo.chairAway.X) * ((seat - 1.5) * 1.6)
	return bottom + geo.chairAway * (6 + row * QUEUE_SPACING) + side
end

-- Lot 2 : hauteur (studs) d'un skieur assis au-dessus du sol pendant la montée : bas aux gares, sièges ensuite.
local CHAIR_SEAT_LOW, CHAIR_SEAT_HIGH = 6, 13

local function chairSeatHeight(t: number): number
	local ramp = math.clamp(math.min(t, 1 - t) * 8, 0, 1)
	return CHAIR_SEAT_LOW + (CHAIR_SEAT_HIGH - CHAIR_SEAT_LOW) * ramp
end

local function serviceSpot(front: Vector2?, out: Vector2, rank: number, geo: Geometry): Vector2
	if front == nil then
		return liftQueueSpot(geo, 6 + rank)
	end
	return front + out * (rank * QUEUE_SPACING)
end

-- Refonte B2 : file du guichet d'Émile (Config/ValleyTemplate.Spots.Counter), vers l'entrée, 1er client au comptoir.
local function ticketQueueSpot(rank: number): Vector2
	local counter = ValleyTemplate.Spots.Counter
	local front = Vector2.new(World.MetersToStuds(counter.x), World.MetersToStuds(counter.z - 2))
	return front + Vector2.new(0, -1) * (rank * QUEUE_SPACING)
end

-- Position locale d'un visiteur (t : avancement 0..1 de l'étape minutée).
local function localPosition(geo: Geometry, visitor: SnapshotVisitor, t: number): (Vector2, boolean)
	local stage = visitor.stage
	local rank = visitor.progress
	local entrance, exit = World.VisitorEntrance, World.VisitorExit
	-- Lot 2 : ligne du télésiège.
	if stage == S.ChairQueue then
		return chairQueueSpot(geo, rank), true
	elseif stage == S.Chair then
		local bottom, top = geo.chairBottom, geo.chairTop
		if bottom and top then
			return lerp2(bottom, top, t), true
		end
		return chairQueueSpot(geo, 0), true
	elseif stage == S.ChairDescent then
		local path = if #geo.chairSlope >= 2 then geo.chairSlope else geo.slope
		if #path >= 2 then
			return alongPath(path, t), true
		end
		return chairQueueSpot(geo, 0), true
	end
	if stage == S.WalkIn then
		-- Refonte B2 : tout client passe d'abord au guichet (mode guichet du serveur).
		return lerp2(entrance, ticketQueueSpot(3), t), false
	elseif stage == S.TicketQueue then
		return ticketQueueSpot(rank), false
	elseif stage == S.RentalQueue then
		return serviceSpot(geo.rentalFront, geo.rentalOut, rank + 1, geo), false
	elseif stage == S.Renting then
		return serviceSpot(geo.rentalFront, geo.rentalOut, 0, geo), false
	elseif stage == S.LiftQueue then
		return liftQueueSpot(geo, rank), true
	elseif stage == S.Lift then
		local bottom, top = geo.liftBottom, geo.liftTop
		if bottom and top then
			return lerp2(bottom, top, t), true
		end
		return liftQueueSpot(geo, 0), true
	elseif stage == S.Descent then
		if #geo.slope >= 2 then
			return alongPath(geo.slope, t), true
		end
		return liftQueueSpot(geo, 0), true
	elseif stage == S.CafeQueue then
		return serviceSpot(geo.cafeFront, geo.cafeOut, rank + 1, geo), false
	elseif stage == S.Cafe then
		return serviceSpot(geo.cafeFront, geo.cafeOut, 0, geo), false
	elseif stage == S.Terrace then
		-- Phase 3 : 2e tasse en terrasse, à côté de la porte du café (décalé de la file), selon l'identifiant.
		local front = geo.cafeFront
		if front == nil then
			return liftQueueSpot(geo, 6), false
		end
		local out = geo.cafeOut
		local side = Vector2.new(-out.Y, out.X) * (5 + (visitor.id % 4) * 2.5)
		return front + out * (3 + (visitor.id % 3) * 2) + side, false
	elseif stage == S.WalkOut then
		local from = geo.cafeFront or (if #geo.slope > 0 then geo.slope[#geo.slope] else nil) or liftQueueSpot(geo, 0)
		return lerp2(from, exit, t), false
	end
	-- LeaveLost : demi-tour près de l'entrée.
	return lerp2(entrance + Vector2.new(0, 16), exit, t), false
end

local function groundHeight(geo: Geometry, p: Vector2): number
	if groundValley ~= geo.valley or groundCacheSize > GROUND_CACHE_MAX then
		table.clear(groundCache)
		groundCacheSize = 0
		groundValley = geo.valley
	end
	local key = math.floor(p.X / 2) * 65536 + math.floor(p.Y / 2)
	local cached = groundCache[key]
	if cached then
		return cached
	end
	local flat = BuildGeometry.ToWorldFlat(geo.origin, p)
	local from = Vector3.new(flat.X, geo.origin.Y + World.RaycastHeight, flat.Z)
	local hit = Workspace:Raycast(from, Vector3.new(0, -2 * World.RaycastHeight, 0), rayParams)
	local height = if hit then hit.Position.Y else geo.origin.Y
	groundCache[key] = height
	groundCacheSize += 1
	return height
end

-- Point au sol (dessous des skis) : le corps y pose son pivot (Body.rootOffset, abaissé de la semelle à pied).
local function groundPosition(geo: Geometry, p: Vector2): Vector3
	local flat = BuildGeometry.ToWorldFlat(geo.origin, p)
	return Vector3.new(flat.X, groundHeight(geo, p), flat.Z)
end

-- ===== Pièces flottantes =====

local function spawnCoin(geo: Geometry, at: Vector2?, cents: number)
	-- Pendant une cinématique (Feedback.IsSuppressed), aucune pièce flottante « +3,00 € ».
	if at == nil or cents <= 0 or Feedback.IsSuppressed() then
		return
	end
	for _, coin in coins do
		if not coin.active then
			coin.active = true
			coin.startedAt = os.clock()
			coin.base = groundPosition(geo, at) + Vector3.new(0, 7.6, 0)
			coin.part.CFrame = CFrame.new(coin.base)
			coin.part.Parent = folder
			coin.label.Text = `+{Format.Money(cents)}`
			coin.label.TextTransparency = 0
			coin.gui.Enabled = true
			return
		end
	end
end

local function updateCoins(now: number)
	for _, coin in coins do
		if coin.active then
			local age = (now - coin.startedAt) / COIN_SECONDS
			if age >= 1 then
				coin.active = false
				coin.gui.Enabled = false
				coin.part.Parent = nil
			else
				coin.gui.Enabled = not Feedback.IsSuppressed()
				coin.part.CFrame = CFrame.new(coin.base + Vector3.new(0, age * 4, 0))
				coin.label.TextTransparency = math.max(0, age * 1.4 - 0.4)
			end
		end
	end
end

-- ===== Instantanés =====

local function hideAll()
	for _, figure in figures do
		if figure.id ~= nil then
			figure.id = nil
			figure.position = nil
			parkFigure(figure)
		end
	end
	table.clear(shown)
end

local function onSnapshot(payload: unknown)
	local decoded = VisitorCodec.Decode(payload)
	if decoded == nil then
		return
	end
	snapshot = decoded
	receivedAt = os.clock()
	local geo = readGeometry(decoded.valley)
	geometry = geo
	if geo == nil then
		return
	end
	spawnCoin(geo, geo.liftBottom or geo.chairBottom, decoded.passes * geo.passPrice) -- lot 2 : forfait domaine
	spawnCoin(geo, geo.rentalFront, decoded.rentals * Economy.Prices.Rental)
	spawnCoin(geo, geo.cafeFront, decoded.cocoas * decoded.cocoaPrice)
	-- Sensation de jeu (docs/ui/GAME_FEEL.md §6) : petite pièce sonore, sans vibration (anti-répétition 0,25 s).
	if decoded.passes + decoded.rentals + decoded.cocoas > 0 then
		Feedback.Play("VisitorIncome")
	end
end

-- ===== Dameuses : les figurants s'écartent (2026-12-09, « la nuit, on traverse encore les PNJ ») =====
-- Les figurants sont des Parts locales sans collision : aucune physique ne les sépare de la dameuse (modèle serveur
-- ancré, sans collision). Chaque image, le point visé d'un figurant au sol est écarté de chaque dameuse en route
-- (GroomerController.GetObstacles, GroomerRules.YieldOffset) AVANT le lissage habituel : il glisse de côté à
-- l'approche, garde son côté, puis reprend sa place derrière. Assis sur le télésiège : jamais déplacé.

local NO_FOOTPRINTS: { GroomerRules.Footprint } = {} -- jamais modifiée

-- Emprises des dameuses dans le plan local de la vallée.
local function groomerFootprints(geo: Geometry): { GroomerRules.Footprint }
	local list: { GroomerRules.Footprint } = {}
	for _, obstacle in GroomerController.GetObstacles() do
		local relative = geo.origin:ToObjectSpace(obstacle.cframe)
		local look = Vector2.new(relative.LookVector.X, relative.LookVector.Z)
		if look.Magnitude > 1e-3 then
			table.insert(list, {
				center = Vector2.new(relative.X, relative.Z),
				forward = look.Unit,
				halfWidth = obstacle.halfWidth,
				halfLength = obstacle.halfLength,
			})
		end
	end
	return list
end

-- Point visé `p` (plan local) écarté des dameuses ; côté gardé par le figurant tant qu'il s'écarte.
local function yieldFrom(figure: Figure, p: Vector2, footprints: { GroomerRules.Footprint }): Vector2
	local moved = p
	local side: number? = nil
	for _, footprint in footprints do
		local push, used = GroomerRules.YieldOffset(moved, footprint, figure.yieldSide or side)
		if used ~= 0 then
			moved += push
			side = used
		end
	end
	if side ~= nil and figure.yieldSide == nil then
		GroomerController.NoteNpc(true, false)
	end
	figure.yieldSide = side
	return moved
end

-- Diagnostic : le figurant MONTRÉ (position lissée) entre-t-il dans l'emprise d'une dameuse ?
local function noteInside(figure: Figure, geo: Geometry, position: Vector3, footprints: { GroomerRules.Footprint })
	local inside = false
	if #footprints > 0 then
		local relative = geo.origin:PointToObjectSpace(position)
		local flat = Vector2.new(relative.X, relative.Z)
		for _, footprint in footprints do
			if GroomerRules.InFootprint(flat, footprint) then
				inside = true
				break
			end
		end
	end
	if inside and not figure.inside then
		GroomerController.NoteNpc(false, true)
	end
	figure.inside = inside
end

-- ===== DEC-099 : routines animées (VisitorMotion ; télésiège animé, ChairLiftController) =====

local PLACE_X = {
	ChairLift.SeatPlaces[1].X,
	ChairLift.SeatPlaces[2].X,
	ChairLift.SeatPlaces[3].X,
	ChairLift.SeatPlaces[4].X,
}
-- Étapes où le visiteur attend debout (piétinement).
local QUEUE_STAGES: { [number]: boolean } = {
	[S.LiftQueue] = true,
	[S.ChairQueue] = true,
	[S.TicketQueue] = true,
	[S.RentalQueue] = true,
	[S.CafeQueue] = true,
	[S.Renting] = true,
}

local pathLengths: { [{ Vector2 }]: number } = setmetatable({}, { __mode = "k" }) :: any

local function pathLength(points: { Vector2 }): number
	local cached = pathLengths[points]
	if cached then
		return cached
	end
	local total = 0
	for index = 2, #points do
		total += (points[index] - points[index - 1]).Magnitude
	end
	pathLengths[points] = total
	return total
end

local function toLocal(geo: Geometry, world: Vector3): Vector2
	local relative = geo.origin:PointToObjectSpace(world)
	return Vector2.new(relative.X, relative.Z)
end

-- File du télésiège : rangées de 4 derrière la ligne d'embarquement, chaque colonne sous une place du siège.
local function chairQueueLocal(geo: Geometry, line: ChairLiftController.Line, rank: number, _now: number): Vector2
	local loop = line.loop
	local board = ChairCycle.SeatCFrame(loop, loop.boardS, ChairLift.GripDrop)
	return toLocal(geo, (board * CFrame.new(VisitorMotion.ChairQueueOffset(rank, PLACE_X))).Position)
end

-- Visiteur en montée : siège k (le plus proche de son avancement, gardé ensuite) et place libre (ni un joueur, ni un
-- autre figurant). Renvoie le pivot assis, ou le point (plan local) où il attend debout : à sa place sur la ligne
-- d'embarquement avant le passage du siège, à côté de la gare amont une fois arrivé.
local function chairPlacement(
	figure: Figure,
	visitor: SnapshotVisitor,
	geo: Geometry,
	line: ChairLiftController.Line,
	t: number,
	serverNow: number
): (CFrame?, Vector2?)
	local loop = line.loop
	if figure.chairFor ~= visitor.id or figure.chairSeat == nil or figure.chairPlace == nil then
		local seat = ChairCycle.NearestSeat(loop, VisitorMotion.ChairProgressDistance(loop, t), serverNow)
		local used = ChairLiftController.TakenPlaces(line, seat)
		for _, other in figures do
			if other ~= figure and other.chairSeat == seat and other.chairPlace ~= nil then
				used[other.chairPlace :: number] = true
			end
		end
		local place = VisitorMotion.FreePlace(used)
		figure.chairSeat = seat
		figure.chairPlace = if place > 0 then place else 1 + visitor.id % 4
		figure.chairFor = visitor.id
	end
	local seat, place = figure.chairSeat :: number, figure.chairPlace :: number
	local offset = ChairLift.SeatPlaces[place]
	local s = ChairCycle.SeatDistance(loop, seat, serverNow)
	local phase = VisitorMotion.ChairPhase(loop, s)
	if phase == "Seated" then
		local seatCFrame = ChairCycle.SeatCFrame(loop, s, ChairLift.GripDrop)
		return seatCFrame * CFrame.new(offset) * CFrame.new(0, -VisitorMotion.SeatHipDrop, 0), nil
	end
	local at = if phase == "Waiting" then loop.boardS else loop.unloadS
	local stand = ChairCycle.SeatCFrame(loop, at, ChairLift.GripDrop) * CFrame.new(offset)
	local point = stand.Position
	if phase == "Arrived" then
		point += loop.right * ChairLift.UnloadStep
	end
	return nil, toLocal(geo, point)
end

-- Ski : virage en S autour de l'axe de la piste. Renvoie (point, décalage, inclinaison).
local function carvePoint(geo: Geometry, visitor: SnapshotVisitor, t: number, p: Vector2): (Vector2, number, number)
	local path = if visitor.stage == S.ChairDescent and #geo.chairSlope >= 2 then geo.chairSlope else geo.slope
	if #path < 2 then
		return p, 0, 0
	end
	local progress = math.clamp(t, 0, 1)
	local before = alongPath(path, math.max(0, progress - 0.01))
	local after = alongPath(path, math.min(1, progress + 0.01))
	local direction = after - before
	if direction.Magnitude < 1e-3 then
		return p, 0, 0
	end
	local unit = direction.Unit
	local total = pathLength(path)
	local offset, roll = VisitorMotion.Carve(progress * total, total, visitor.id)
	return p + Vector2.new(-unit.Y, unit.X) * offset, offset, roll
end

-- DEC-103 : « réduire les mouvements » relu au plus une fois par seconde (gestes de la file coupés).
local reducedMotion = false
local reducedAt = 0

local function update(dt: number)
	local clockNow = os.clock()
	if clockNow >= reducedAt then
		reducedAt = clockNow + 1
		local ok, value = pcall(CinematicController.IsReducedMotion)
		reducedMotion = ok and value == true
	end
	local now = os.clock()
	updateCoins(now)
	local current, geo = snapshot, geometry
	if current == nil or geo == nil or now - receivedAt > SNAPSHOT_TIMEOUT or not current.open then
		hideAll()
		return
	end
	local selected = VisitorRules.SelectVisible(current.visitors, math.min(visibleMax(), #figures), shown)
	local wanted: { [number]: SnapshotVisitor } = {}
	for _, visitor in selected do
		wanted[visitor.id] = visitor
	end
	-- Libère les figurants qui ne sont plus choisis, puis attribue les autres (le même figurant garde le même id).
	local byId: { [number]: Figure } = {}
	local free: { Figure } = {}
	for _, figure in figures do
		local id = figure.id
		if id ~= nil and wanted[id] then
			byId[id] = figure
		else
			figure.id = nil
			table.insert(free, figure)
		end
	end
	table.clear(shown)
	-- Lot V1-G : pendant une visite du Guide, un des figurants choisis prend l'allure de l'inspecteur (le même tant
	-- qu'il reste visible ; sinon le plus petit identifiant visible). Affichage seulement : chaque client choisit.
	local inspector: number? = nil
	if geo.guideVisit then
		if inspectorId ~= nil and wanted[inspectorId] ~= nil then
			inspector = inspectorId
		else
			for _, visitor in selected do
				if inspector == nil or visitor.id < inspector then
					inspector = visitor.id
				end
			end
		end
	end
	inspectorId = inspector
	local bubbles = 0
	local elapsed = now - receivedAt
	local follow = 1 - math.exp(-FOLLOW_RATE * dt)
	local footprints = groomerFootprints(geo)
	-- DEC-099 : télésiège animé de la vallée (nil : pas de télésiège, ou ligne pas encore reçue) et caméra (détail).
	local chairLine = if geo.chairBottom ~= nil then ChairLiftController.FindLine(geo.ownerUserId) else nil
	local serverNow = Workspace:GetServerTimeNow()
	local camera = Workspace.CurrentCamera
	local cameraPosition = if camera then camera.CFrame.Position else nil
	for _, visitor in selected do
		local figure: Figure? = byId[visitor.id] or table.remove(free, 1)
		if figure == nil then
			break
		end
		if figure.id ~= visitor.id then
			figure.id = visitor.id
			figure.position = nil
			figure.stride = 0
			figure.yieldSide = nil
			figure.inside = false
		end
		shown[visitor.id] = true
		-- DEC-058 : modèle P9 de l'archétype du visiteur, sinon blocs (secours ou qualité basse).
		-- Lot V1-G : l'inspecteur prend le modèle de l'Art s'il est importé ; sinon (repli) son corps habituel, recoloré,
		-- avec un carnet rouge.
		local isInspector = visitor.id == inspector
		local key = if isInspector and geo.inspectorModel
			then INSPECTOR.model
			else CharacterLooks.VisitorModel(visitor.id, visitor.needsRental, geo.visitorModels) or BLOCKS
		setBody(figure, key)
		local body = figure.body
		if body.key == INSPECTOR.model then
			paintInspectorModel(body)
		else
			setInspectorLook(body, isInspector)
			if body ~= figure.block and not body.inspector then
				paintFor(body, visitor.id)
			end
		end
		local t = 0
		if visitor.duration > 0 then
			t = visitor.progress / 255 + elapsed * current.timeScale / visitor.duration
		end
		-- DEC-099 : télésiège animé de la vallée (siège du cycle déterministe) : file par rangées de 4 alignées sur les
		-- places, puis assis sur un siège qui défile ; sans ligne animée, ancien trajet (montée en ligne droite).
		local seatedPivot: CFrame? = nil
		local standLocal: Vector2? = nil
		if visitor.stage == S.Chair and chairLine ~= nil then
			seatedPivot, standLocal = chairPlacement(figure, visitor, geo, chairLine, t, serverNow)
		elseif figure.chairFor ~= nil then
			figure.chairSeat, figure.chairPlace, figure.chairFor = nil, nil, nil
		end
		local p, onSkis = localPosition(geo, visitor, t)
		if standLocal then
			p = standLocal
		elseif visitor.stage == S.ChairQueue and chairLine ~= nil then
			p = chairQueueLocal(geo, chairLine, visitor.progress, serverNow)
		end
		-- Détail par distance (VisitorMotion) : gestes en deçà de GestureStuds ; figurant rangé au-delà de HideStuds.
		-- Distance à plat (aucun rayon de plus) : la hauteur de la caméra compte peu à ces paliers.
		local flatAt = BuildGeometry.ToWorldFlat(geo.origin, p)
		local distance = if cameraPosition
			then Vector2.new(flatAt.X - cameraPosition.X, flatAt.Z - cameraPosition.Z).Magnitude
			else 0
		if distance > VisitorMotion.HideStuds then
			if not figure.hiddenFar then
				figure.hiddenFar = true
				body.bubble.Enabled = false
				body.model.Parent = nil
			end
			figure.position = nil
			continue
		end
		figure.hiddenFar = false
		local gestures = distance <= VisitorMotion.GestureStuds
		if seatedPivot then
			-- Assis : le corps suit exactement son siège (aucun lissage, aucun écart devant les dameuses).
			figure.yieldSide = nil
			figure.facing = seatedPivot.Rotation
			showFigure(figure)
			poseBody(body, seatedPivot, true, 0, if gestures then VisitorMotion.SitAngle else 0)
			setWave(body, false, 0)
			figure.position = seatedPivot.Position
			figure.inside = false
			body.bubble.Enabled = false
			continue
		end
		local roll = 0
		if gestures and (visitor.stage == S.Descent or visitor.stage == S.ChairDescent) then
			local offset
			p, offset, roll = carvePoint(geo, visitor, t, p)
			if offset == 0 then
				roll = 0
			end
		end
		local seated = visitor.stage == S.Chair and geo.chairBottom ~= nil and chairLine == nil
		if #footprints > 0 and not seated then
			p = yieldFrom(figure, p, footprints) -- 2026-12-09 : s'écarte devant une dameuse
		else
			figure.yieldSide = nil
		end
		local targetPosition = groundPosition(geo, p)
		if seated then
			targetPosition += Vector3.new(0, chairSeatHeight(math.clamp(t, 0, 1)), 0) -- lot 2 : assis sur le siège
		end
		local previous = figure.position
		local position = if previous == nil or (targetPosition - previous).Magnitude > SNAP_DISTANCE
			then targetPosition
			else previous:Lerp(targetPosition, follow)
		local heading = if previous then position - previous else Vector3.zero
		local flatHeading = Vector3.new(heading.X, 0, heading.Z)
		if flatHeading.Magnitude > 0.02 then
			figure.facing = CFrame.lookAt(Vector3.zero, flatHeading)
		end
		-- Jambes : balancement à pied quand il marche (CharacterLooks.LegAngle), au repos sinon ; glisse sur les skis.
		local walking = not onSkis and not seated and dt > 0 and flatHeading.Magnitude / dt > WALK_SPEED_MIN
		if walking then
			figure.stride += flatHeading.Magnitude
		end
		if visitor.stage == S.ChairQueue and chairLine ~= nil and not walking then
			figure.facing = CFrame.lookAt(Vector3.zero, chairLine.loop.direction) -- file tournée vers la ligne
		end
		-- Gestes (VisitorMotion) : piétinement dans les files et en terrasse, inclinaison dans les virages, gorgée au café.
		local posed = CFrame.new(position) * figure.facing
		local gesture: VisitorMotion.Gesture, gestureProgress = "None", 0
		if gestures and not walking then
			local stage = visitor.stage
			if QUEUE_STAGES[stage] or stage == S.Terrace then
				local yaw, step = VisitorMotion.Sway(os.clock(), visitor.id)
				posed = CFrame.new(position + figure.facing.RightVector * step)
					* figure.facing
					* CFrame.Angles(0, yaw, 0)
			end
			-- DEC-103 : petits gestes dans les files (salut, mains frottées contre le froid), jamais avec « réduire
			-- les mouvements ».
			if QUEUE_STAGES[stage] then
				gesture, gestureProgress = VisitorMotion.QueueGesture(os.clock(), visitor.id, reducedMotion)
			end
			if gesture == "Rub" then
				local hunch = VisitorMotion.RubAngles(gestureProgress, os.clock())
				posed *= CFrame.Angles(-hunch * 0.08, VisitorMotion.Shiver(gestureProgress, os.clock()), 0)
			end
			if stage == S.Cafe or stage == S.Terrace then
				posed *= CFrame.Angles(VisitorMotion.Sip(os.clock(), visitor.id), 0, 0)
			end
		end
		if roll ~= 0 then
			posed *= CFrame.Angles(0, 0, roll)
		end
		showFigure(figure)
		poseBody(body, posed, onSkis, CharacterLooks.LegAngle(walking, figure.stride))
		local jacketPart = body.jacket
		setWave(
			body,
			gesture == "Wave",
			if gesture == "Wave" then VisitorMotion.WaveAngle(gestureProgress, os.clock()) else 0,
			if jacketPart then jacketPart.Color else nil
		)
		figure.position = position
		noteInside(figure, geo, position, if seated then NO_FOOTPRINTS else footprints)
		local bubbleText = if visitor.bubble ~= 0 then (Strings.Bubbles :: any)[visitor.bubble] else nil
		if bubbleText and bubbles < MAX_BUBBLES then
			bubbles += 1
			body.bubbleText.Text = bubbleText
			body.bubble.Enabled = true
		else
			body.bubble.Enabled = false
		end
	end
	for _, figure in free do
		if figure.position ~= nil then
			figure.position = nil
			parkFigure(figure)
		end
	end
end

-- ===== Cycle de vie =====

function VisitorController.Start()
	local container = Instance.new("Folder")
	container.Name = FOLDER_NAME
	container.Parent = Workspace
	folder = container
	rayParams.FilterDescendantsInstances = { Workspace.Terrain }
	for index = 1, Economy.Visitors.MaxVisible do
		table.insert(figures, newFigure(index))
	end
	for _ = 1, COIN_POOL do
		table.insert(coins, newCoin())
	end
	Net.OnClientEvent(Network.Names.VisitorState, onSnapshot)
	RunService.Heartbeat:Connect(function(dt: number)
		local ok, err = pcall(update, dt)
		if not ok then
			warn(`[Visitor] Affichage : {err}`)
			snapshot = nil
		end
	end)
end

return VisitorController
