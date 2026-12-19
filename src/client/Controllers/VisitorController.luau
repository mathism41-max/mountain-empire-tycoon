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
-- - Bulles (Strings.Bubbles) : UNE seule à la fois, au moins 8 s sans bulle entre deux, aucune pendant une réplique
--   (bande des sous-titres) ni un écran grisé (UI/Spotlight) : règle UI/NpcBubbleRules (test PS5 du 2026-12-12 midi,
--   « trop de choses à l'écran » ; ui-ux). Pièces : forfaits à la gare aval, locations devant la location,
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
--   de l'inspecteur, avec un carnet rouge à la main gauche (couleurs rendues après la visite). DEC-115 (règle du
--   créateur rappelée le 2026-12-10) : avec les visiteurs R15, l'inspecteur est un VRAI personnage Roblox (gabarit
--   nommé « Inspector », pool INSPECTOR_R15, carnet soudé à la main gauche) dès que son gabarit est prêt.
-- - DEC-099 (routines animées, Utilities/VisitorMotion) : file du télésiège par rangées de 4 sous les places, tournée
--   vers la ligne ; montée ASSISE sur un siège du télésiège animé (ChairLiftController : siège le plus proche de
--   l'avancement du visiteur, gardé ensuite, place libre ni joueur ni autre figurant ; jambes à l'équerre), attente à
--   la ligne avant le passage du siège et à côté de la gare amont après l'arrivée ; descente en virages en S avec
--   inclinaison ; piétinement dans les files et en terrasse ; gorgée au café. Détail par distance : gestes à moins de
--   VisitorMotion.GestureStuds de la caméra, figurant rangé au-delà de HideStuds. Sans ligne animée : ancien trajet.
-- - 2026-12-09 (« la nuit, on traverse encore les PNJ ») : les figurants au sol s'écartent devant chaque dameuse en
--   route (GroomerController.GetObstacles, GroomerRules.YieldOffset), puis reprennent leur place ; diagnostics
--   GroomerController.NoteNpc (écartés, entrés dans l'emprise).
-- - DEC-115 (2026-12-10, vrais personnages Roblox) : si Config/CharacterRigs.VisitorRigs = "R15" et que les gabarits
--   du serveur sont prêts (Services/CharacterRigService), chaque figurant est un rig R15 (Characters/R15Rig : copie
--   locale, AnimationController + Animator, apparence R15Rules.AppearanceOf déterministe, couleurs cuites dans le
--   gabarit, pool par apparence comme les modèles P9). Clips (R15Rules.Clip) : Sit sur le télésiège, Ski sur les skis,
--   Walk à pied (vitesse suivant la marche ; Run au-delà de CharacterRigs.RunSpeedMin), Wave pour le salut, Queue dans les files, Idle sinon ; animés seulement à
--   moins de CharacterRigs.AnimateStuds de la caméra et au plus MaxAnimated à la fois (les PLUS PROCHES de la
--   caméra, distances de l'image précédente, R15Rules.Cutoff) ; au-delà, pose figée (aucune piste jouée). Au-delà de
--   CharacterRigs.DetailStuds : skis cachés (R15Rules.Detail, hystérésis) ; rangé au-delà de CharacterRigs.HideStuds.
--   Nombre de figurants (DEC-117) : en R15, croît avec les skieurs de la station (CharacterRigs.VisibleCurve, plafond
--   VisibleMax) ; ancien système : Economy.Visitors.MaxVisible. Assis : racine posée
--   au-dessus du coussin (R15Rig.PlaceSeated). Qualité basse avec Characters.LowQualityBlocks : blocs, comme avant.
--   Studio : bilan « [R15Rig] n animés / n visibles » toutes les CharacterRigs.LogSeconds secondes.
--   Les petits gestes du corps entier (VisitorMotion) restent. Sinon (réglage "Legacy" ou aucun gabarit) : ancien
--   système ci-dessus, inchangé.
-- - Coffres v7 (COFFRES_V7 §8, Features.ItemsV7) : réplique d'un visiteur touché par une boule (Remote ToClient
--   VisitorReply, décidée par Services/VisitorHitService) : bulle prioritaire ReplySeconds s, petit sursaut du corps
--   (coupé avec « réduire les mouvements ») et pièce « +0,40 € » pour le lanceur seulement. Textes : Strings.TipReplies
--   de ui-ux s'il existe, sinon textes PROVISOIRES ci-dessous (TIP_REPLY_FALLBACK).
-- - Navette du nouveau début (test PS5 du 2026-12-12 midi, DEC-165) : VisitorController.NewestArrival() donne le
--   dernier arrivé (WalkIn au plus petit avancement) et le nombre de gabarits R15 de la foule à la dernière image (0 :
--   pas de foule R15) ; Controllers/ShuttleStopController en tire l'apparence de ses passagers (ShuttleRules).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local BuildGeometry = require(Utilities:WaitForChild("BuildGeometry"))
local BuildingModels = require(Utilities:WaitForChild("BuildingModels"))
local ChairCycle = require(Utilities:WaitForChild("ChairCycle"))
local ChairLift = require(Config:WaitForChild("ChairLift"))
local Characters = require(Config:WaitForChild("Characters"))
local CharacterLooks = require(Utilities:WaitForChild("CharacterLooks"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local Economy = require(Config:WaitForChild("Economy"))
local Format = require(Utilities:WaitForChild("Format"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local VisitorCodec = require(Utilities:WaitForChild("VisitorCodec"))
local VisitorHitRules = require(Utilities:WaitForChild("VisitorHitRules"))
local VisitorMotion = require(Utilities:WaitForChild("VisitorMotion"))
local VisitorPlaces = require(Utilities:WaitForChild("VisitorPlaces"))
local VisitorRules = require(Utilities:WaitForChild("VisitorRules"))
local VisitorTypes = require(Types:WaitForChild("Visitor"))
local R15Rules = require(Utilities:WaitForChild("R15Rules"))
local StreamingRules = require(Utilities:WaitForChild("StreamingRules"))
local CharacterRigs = require(Config:WaitForChild("CharacterRigs"))
local World = require(Config:WaitForChild("World"))

local GroomerRules = require(Utilities:WaitForChild("GroomerRules"))

local R15Rig = require(script.Parent.Parent:WaitForChild("Characters"):WaitForChild("R15Rig"))
-- Lot 2 R15 (2026-12-10 soir) : chute, perche du téléski, mains froides, chocolat (Characters/VisitorExtras).
local VisitorExtras = require(script.Parent.Parent:WaitForChild("Characters"):WaitForChild("VisitorExtras"))
local Feedback = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Feedback"))
local Strings = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Strings"))
local NpcBubbleRules = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("NpcBubbleRules"))
local Spotlight = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Spotlight"))
local SubtitleBar = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("SubtitleBar"))
local PartyState = require(script.Parent.Parent:WaitForChild("World"):WaitForChild("PartyState"))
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
	-- 2026-12-09 : lieux partagés avec le serveur (Utilities/VisitorPlaces) ; champs ci-dessus copiés de places.
	places: VisitorPlaces.Places,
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
	-- DEC-115 : vrai personnage R15 (Characters/R15Rig) : couleurs cuites dans le gabarit, clips au lieu des soudures.
	r15: R15Rig.Rig?,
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
	distance: number?, -- DEC-115 : distance à la caméra à l'image précédente (choix des figurants R15 animés)
}

type Coin = { part: Part, gui: BillboardGui, label: TextLabel, startedAt: number, base: Vector3, active: boolean }

local S = VisitorTypes.Stages
local VATTR = ClientContract.ValleyAttributes

local FOLDER_NAME = "MET_Visitors"
local SNAPSHOT_TIMEOUT = 3
local bubbleGate = NpcBubbleRules.NewState() -- une seule bulle dans toute la station (UI/NpcBubbleRules)
local COIN_POOL = 8
local COIN_SECONDS = 1.8
local SNAP_DISTANCE = 60
local FOLLOW_RATE = 8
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
-- DEC-115 (2026-12-10) : clé de pool de l'inspecteur en vrai personnage Roblox (gabarit nommé « Inspector »).
local INSPECTOR_R15 = "R15Named:Inspector"
local NOTEBOOK_SIZE = Vector3.new(0.7, 0.9, 0.2)
local NOTEBOOK_AT = CFrame.new(-0.95, 2.5, -0.55)

-- Coffres v7 : répliques d'un visiteur touché (clés TipService.ReplyKeys) ; textes PROVISOIRES tant que ui-ux n'a pas
-- ajouté Strings.TipReplies (textes définitifs : narrative-designer).
local TIP_REPLY_FALLBACK: { [string]: string } = {
	["Tip.Reply.Tip"] = "Bien visé ! Tenez, pour la peine.",
	["Tip.Reply.NoTip"] = "Hé ! Ça pique, cette neige !",
	["Tip.Reply.Evening"] = "Quel soir magnifique… Tenez !",
}
local FLINCH_SECONDS = 0.45 -- sursaut du visiteur touché
local FLINCH_ANGLE = math.rad(12)

type TipReply = { text: string, untilClock: number, startedAt: number, cents: number, coinShown: boolean }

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
local replies: { [number]: TipReply } = {} -- coffres v7 : répliques en cours, par identifiant de visiteur
local shown: { [number]: boolean } = {}
local groundCache: { [number]: number } = {}
local groundCacheSize = 0
local groundValley = 0
local groundMissFirst: { [number]: number } = {} -- audit C-03 : premier échec du rayon par case (jamais en cache)
local groundMissRetry: { [number]: number } = {} -- prochain rayon permis par case
local crowdStartedAt = os.clock() -- audit C-05 : départ de l'attente des gabarits R15 (remis au Start)
local crowdR15 = 0 -- DEC-165 : gabarits R15 de la foule à la dernière image (0 : blocs, modèles P9 ou foule cachée)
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
		r15 = nil,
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
		r15 = nil,
	}
end

-- Corps de l'Art libre pour ce modèle (pool ; créé au besoin, au plus un par figurant).
-- DEC-115 : corps R15 (gabarit `appearance` du serveur, copie locale). nil : gabarit absent (repli sur les blocs).
local function newR15Body(key: string, appearance: number, named: R15Rig.Rig?): Body?
	local rig = named or R15Rig.New(appearance)
	if rig == nil then
		return nil
	end
	local rootOffset = CFrame.new(0, rig.rootHeight, 0)
	local bubble, text = newBubble(rig.holder, rig.root, rig.top - rig.rootHeight + BUBBLE_ABOVE_TOP)
	return {
		key = key,
		model = rig.holder,
		root = rig.root,
		rootOffset = rootOffset,
		sole = 0,
		gear = {},
		gearShown = true,
		legs = {},
		legAngle = 0,
		legSit = 0,
		jacket = rig.torso, -- recoloré seulement pour l'inspecteur (repli), jamais par visiteur
		hat = nil,
		skis = nil,
		colorId = nil,
		inspector = false,
		saved = nil,
		notebook = nil,
		bubble = bubble,
		bubbleText = text,
		wave = nil,
		r15 = rig,
	}
end

-- Règle du créateur (DEC-115, rappelée le 2026-12-10) : l'inspecteur du Guide est un vrai personnage Roblox (gabarit
-- nommé « Inspector » : manteau bleu nuit), son carnet rouge soudé dans la main gauche. nil : gabarit pas prêt.
local function newInspectorBody(): Body?
	local rig = R15Rig.NewNamed("Inspector")
	if rig == nil then
		return nil
	end
	local body = newR15Body(INSPECTOR_R15, 1, rig)
	local hand = rig.avatar:FindFirstChild("LeftHand", true)
	if body and hand and hand:IsA("BasePart") then
		local notebook = newPart("Notebook", NOTEBOOK_SIZE * 0.8, INSPECTOR.notebook, rig.holder)
		notebook.CFrame = hand.CFrame * CFrame.new(0, -hand.Size.Y / 2 - NOTEBOOK_SIZE.Y * 0.3, -0.15)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hand
		weld.Part1 = notebook
		weld.Parent = notebook
		table.insert(rig.accessories, notebook) -- caché au loin avec les accessoires (R15Rig.SetDetail)
	end
	return body
end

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
	local appearance = R15Rules.ParseKey(path)
	local made = if path == INSPECTOR_R15
		then newInspectorBody()
		elseif appearance then newR15Body(path, appearance)
		else newArtBody(path)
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
		distance = nil,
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
	if body.r15 then
		R15Rig.Freeze(body.r15)
	end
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
	if body.r15 ~= nil or body.colorId == id then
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
	local rig = body.r15
	if rig then
		R15Rig.Place(rig, pivot, onSkis) -- DEC-115 : jambes et gestes joués par les clips (animateR15)
		return
	end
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
	label.RichText = true -- « ×2 » doré pendant la Fête
	-- Vert billet (Theme.Colors.Money, 2026-12-09) avec un contour bleu nuit : lisible sur la neige comme sur le ciel.
	label.TextColor3 = Color3.fromHex("4CC765")
	label.TextStrokeColor3 = Color3.fromHex("0E1830")
	label.TextStrokeTransparency = 0.15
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

-- DEC-115 : en R15, CharacterRigs.VisibleMax (réglable sans toucher au code ; objectif 30-40 si la mesure PS5 le permet).
-- DEC-117 : en R15, le nombre croît avec la station (CharacterRigs.VisibleCurve selon les skieurs, R15Rules.VisibleFor).
local function visibleMax(r15: boolean, skiers: number): number
	local budget = R15Rules.VisibleBudget(r15, Economy.Visitors.MaxVisible, skiers)
	-- Décision du créateur (2026-12-17) : 15 figurants au plus sur appareil tactile (Economy.Visitors.MaxVisible), 30
	-- sur PC et PS5 (CharacterRigs.VisibleMax, inchangé) ; qualité basse sur tactile : toujours 10.
	return R15Rules.TouchBudget(budget, {
		device = InputController.GetDevice(),
		touchOnly = UserInputService.TouchEnabled and not UserInputService.MouseEnabled,
		lowQuality = isLowQuality(),
	}, Economy.Visitors.MaxVisible, LOW_QUALITY_MAX_VISIBLE)
end

-- ===== Géométrie de la station =====

-- Moment Fête ×2 : chez soi seulement.
local function ownValley(): any
	return Players.LocalPlayer:GetAttribute(ClientContract.PlayerAttributes.ValleyIndex)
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
		places = VisitorPlaces.Empty(),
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
	-- 2026-12-09 : lieux lus par Utilities/VisitorPlaces (même lecture que le serveur, VisitorHitService).
	local places = VisitorPlaces.Read(model:FindFirstChild(World.StationName))
	geo.places = places
	geo.liftBottom, geo.liftTop, geo.liftAway = places.liftBottom, places.liftTop, places.liftAway
	geo.slope = places.slope
	geo.rentalFront, geo.rentalOut = places.rentalFront, places.rentalOut
	geo.cafeFront, geo.cafeOut = places.cafeFront, places.cafeOut
	geo.chairBottom, geo.chairTop, geo.chairAway = places.chairBottom, places.chairTop, places.chairAway
	geo.chairSlope = places.chairSlope
	return geo
end

-- ===== Trajets =====

-- Lot 2 : hauteur (studs) d'un skieur assis au-dessus du sol pendant la montée : bas aux gares, sièges ensuite.
local CHAIR_SEAT_LOW, CHAIR_SEAT_HIGH = 6, 13

local function chairSeatHeight(t: number): number
	local ramp = math.clamp(math.min(t, 1 - t) * 8, 0, 1)
	return CHAIR_SEAT_LOW + (CHAIR_SEAT_HIGH - CHAIR_SEAT_LOW) * ramp
end

-- Position locale d'un visiteur (t : avancement 0..1 de l'étape minutée) : Utilities/VisitorPlaces.
local function localPosition(geo: Geometry, visitor: SnapshotVisitor, t: number): (Vector2, boolean)
	return VisitorPlaces.LocalPosition(geo.places, visitor.stage, visitor.progress, t, visitor.id)
end

-- Audit C-03 (2026-12-11) : un rayon qui rate le terrain (pas encore chargé par le streaming) ne met plus de hauteur
-- en cache : nouvel essai après Streaming.Ground.RetrySeconds, figurant rangé pendant au plus MissGraceSeconds
-- (StreamingRules.Ground), puis hauteur de l'Origin en repli, toujours sans cache. Renvoie (hauteur, sol manquant).
local function groundHeight(geo: Geometry, p: Vector2): (number, boolean)
	if groundValley ~= geo.valley or groundCacheSize > GROUND_CACHE_MAX then
		table.clear(groundCache)
		table.clear(groundMissFirst)
		table.clear(groundMissRetry)
		groundCacheSize = 0
		groundValley = geo.valley
	end
	local key = math.floor(p.X / 2) * 65536 + math.floor(p.Y / 2)
	local cached = groundCache[key]
	if cached then
		return cached, false
	end
	local now = os.clock()
	local retryAt = groundMissRetry[key]
	local hitY: number? = nil
	if retryAt == nil or now >= retryAt then
		local flat = BuildGeometry.ToWorldFlat(geo.origin, p)
		local from = Vector3.new(flat.X, geo.origin.Y + World.RaycastHeight, flat.Z)
		local hit = Workspace:Raycast(from, Vector3.new(0, -2 * World.RaycastHeight, 0), rayParams)
		hitY = if hit then hit.Position.Y else nil
	end
	local result = StreamingRules.Ground(hitY, geo.origin.Y, groundMissFirst[key], now)
	if result.cache then
		groundCache[key] = result.height
		groundMissFirst[key] = nil
		groundMissRetry[key] = nil
		groundCacheSize += 1
	elseif hitY == nil and (retryAt == nil or now >= retryAt) then
		groundMissFirst[key] = result.firstMissAt
		groundMissRetry[key] = result.retryAt
	end
	return result.height, result.hide
end

-- Point au sol (dessous des skis) : le corps y pose son pivot (Body.rootOffset, abaissé de la semelle à pied).
-- 2e valeur : sol pas encore chargé (le figurant attend, rangé ; audit C-03).
local function groundPosition(geo: Geometry, p: Vector2): (Vector3, boolean)
	local flat = BuildGeometry.ToWorldFlat(geo.origin, p)
	local height, missing = groundHeight(geo, p)
	return Vector3.new(flat.X, height, flat.Z), missing
end

-- ===== Pièces flottantes =====

local function spawnCoin(geo: Geometry, at: Vector2?, cents: number, exact: boolean?)
	-- Pendant une cinématique (Feedback.IsSuppressed), aucune pièce flottante « +3,00 € ».
	if at == nil or cents <= 0 or Feedback.IsSuppressed() then
		return
	end
	-- DEC-181 : × facteur publié par le serveur (nouveau début × achats) : la vraie somme, pas le prix de base.
	-- `exact` : somme déjà versée par le serveur (pourboire), sans facteur.
	local factor = if exact then nil else Players.LocalPlayer:GetAttribute(ClientContract.PlayerAttributes.CoinFactor)
	if typeof(factor) == "number" and factor == factor and factor > 1 and factor < math.huge then
		cents = math.floor(cents * factor + 0.5)
	end
	for _, coin in coins do
		if not coin.active then
			coin.active = true
			coin.startedAt = os.clock()
			local ground = groundPosition(geo, at)
			coin.base = ground + Vector3.new(0, 7.6, 0)
			coin.part.CFrame = CFrame.new(coin.base)
			coin.part.Parent = folder
			-- Fête : la somme de la bulle est le prix normal ; le « ×2 » doré dit qu'il est doublé.
			coin.label.Text = if not exact
					and PartyState.IsActive()
					and geo.valley == ownValley()
				then `+{Format.Money(cents)} <font color="#FFC83D">×2</font>`
				else `+{Format.Money(cents)}`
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
		figure.distance = nil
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
	-- Test PS5 du 2026-12-12 : les clients au bout d'une longue file (téléski, guichet) ne sont pas dessinés
	-- (VisitorPlaces.Shown) : la file s'arrête avant le guichet de Léa et son tapis ; ils restent comptés par le serveur.
	local drawn: { SnapshotVisitor } = {}
	for _, visitor in decoded.visitors do
		if visitor.duration ~= 0 or VisitorPlaces.Shown(geo.places, visitor.stage, visitor.progress) then
			table.insert(drawn, visitor)
		end
	end
	decoded.visitors = drawn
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
	return VisitorPlaces.CarvePoint(geo.places, visitor.stage, visitor.id, t, p, pathLength(path))
end

-- DEC-103 : « réduire les mouvements » relu au plus une fois par seconde (gestes de la file coupés).
local reducedMotion = false
local reducedAt = 0
local lowQuality = false -- relu avec reducedMotion (une fois par seconde)
local animatedCount = 0 -- DEC-115 : figurants R15 animés pendant cette image (plafond CharacterRigs.MaxAnimated)
local visibleR15 = 0 -- DEC-115 : figurants R15 montrés pendant cette image (bilan Studio)
local animateCutoff = CharacterRigs.AnimateStuds -- DEC-115 : distance d'animation de l'image (R15Rules.Cutoff)
local cutoffDistances: { number } = {}
local logAt = 0
local IS_STUDIO = RunService:IsStudio()

-- DEC-115 : clip du corps R15 (aucun effet sur un autre corps) ; au-delà de la distance ou du plafond : pose figée.
-- Au-delà de CharacterRigs.DetailStuds : skis cachés.
local function animateR15(body: Body, clip: R15Rules.ClipKey, speed: number, distance: number)
	local rig = body.r15
	if rig == nil then
		return
	end
	visibleR15 += 1
	R15Rig.SetDetail(rig, R15Rules.Detail(distance, rig.detailed))
	if R15Rules.Animated(distance, animatedCount, animateCutoff) then
		animatedCount += 1
		R15Rig.Play(rig, clip, speed)
	else
		R15Rig.Freeze(rig)
	end
end

-- Vitesse de lecture du clip R15 : Run et Walk selon le pas, Ski_R15 (2026-12-10) selon la vitesse réelle du skieur
-- (rythme du balancement, R15Rules.SkiSpeed) ; sinon 1. Fonction à part : `update` est déjà chargée en registres.
local function clipSpeedOf(clip: R15Rules.ClipKey, walking: boolean, footSpeed: number, moveSpeed: number): number
	if clip == "Run" then
		return R15Rules.RunSpeed(footSpeed)
	elseif walking then
		return R15Rules.WalkSpeed(footSpeed)
	elseif clip == "Ski" then
		return R15Rules.SkiSpeed(moveSpeed)
	end
	return 1
end

-- DEC-115 : bilan Studio (demande du Studio Director, Play du 2026-12-10), toutes les CharacterRigs.LogSeconds s.
local function logR15(now: number)
	if not IS_STUDIO or now < logAt then
		return
	end
	logAt = now + CharacterRigs.LogSeconds
	if visibleR15 == 0 and animatedCount == 0 then
		return
	end
	local d = R15Rig.Diagnose()
	print(
		`[R15Rig] {animatedCount} animés / {visibleR15} visibles ; pistes jouées {d.playing} sur {d.rigs} rigs ;`
			.. ` clips {table.concat(d.clips, ",")} ; non chargés [{table.concat(d.unloaded, ",")}] ;`
			.. ` échecs [{table.concat(d.failed, ",")}] ; distance d'animation {math.floor(animateCutoff)} ;`
			.. ` accessoires soudés {d.accessories.kept}, ressoudés {d.accessories.rewelded}, retirés {d.accessories.dropped}`
	)
end

-- Lot 2 R15 : avancement montré (chute rare d'un skieur proche ; Characters/VisitorExtras). Fonction à part.
local function extrasProgress(figure: Figure, visitor: SnapshotVisitor, t: number, timeScale: number): number
	local stageSeconds = if timeScale > 0 then visitor.duration / timeScale else 0
	local near = (figure.distance or math.huge) <= VisitorMotion.GestureStuds
	return VisitorExtras.Progress(figure, visitor.id, visitor.stage, t, stageSeconds, figure.body.r15, near)
end

-- Lot 2 R15 : perche, gobelet, gestes une fois et particules (jamais avec « réduire les mouvements » ni en qualité
-- basse). Fonction à part.
local function extrasAfter(
	figure: Figure,
	body: Body,
	clip: R15Rules.ClipKey,
	stage: number,
	gesture: string,
	t: number,
	geo: Geometry
)
	local rig = body.r15
	if rig == nil then
		return
	end
	local bottom, top = geo.places.liftBottom, geo.places.liftTop
	local liftLength = if bottom and top then (top - bottom).Magnitude else 0
	VisitorExtras.After(figure, rig, clip, stage, gesture, t, liftLength, not reducedMotion and not lowQuality)
end

local function update(dt: number)
	local clockNow = os.clock()
	if clockNow >= reducedAt then
		reducedAt = clockNow + 1
		local ok, value = pcall(CinematicController.IsReducedMotion)
		reducedMotion = ok and value == true
		lowQuality = isLowQuality()
	end
	local now = os.clock()
	updateCoins(now)
	local current, geo = snapshot, geometry
	if current == nil or geo == nil or now - receivedAt > SNAPSHOT_TIMEOUT or not current.open then
		hideAll()
		return
	end
	-- DEC-115 : vrais personnages R15 dès que les gabarits du serveur sont prêts (réglage CharacterRigs.VisitorRigs) ;
	-- sinon ancien système (modèles P9, blocs en secours ; qualité basse : blocs, DEC-058).
	local r15Allowed = CharacterLooks.ShowVisitorModels(lowQuality, function()
		return true
	end)
	-- Audit C-05 (2026-12-11) : foule en R15 seulement une fois les gabarits préchargés (R15Rig.PreloadTemplates) ; au
	-- démarrage, foule cachée au plus Streaming.Crowd.HoldSeconds au lieu d'une bascule blocs -> R15 sous les yeux.
	local crowd = StreamingRules.CrowdMode(
		r15Allowed and CharacterRigs.VisitorRigs == "R15",
		R15Rig.Count(),
		R15Rig.TemplatesPreloaded(),
		now - crowdStartedAt
	)
	if crowd == "Hold" then
		hideAll()
		return
	end
	local r15Count = if crowd == "R15" and R15Rig.Ready() then R15Rig.Count() else 0
	crowdR15 = r15Count
	local selected = VisitorRules.SelectVisible(
		current.visitors,
		math.min(visibleMax(r15Count > 0, #current.visitors), #figures),
		shown
	)
	-- Figurants animés : les MaxAnimated plus proches de la caméra (distances de l'image précédente).
	table.clear(cutoffDistances)
	for _, figure in figures do
		if figure.distance ~= nil then
			table.insert(cutoffDistances, figure.distance)
		end
	end
	animateCutoff = R15Rules.Cutoff(cutoffDistances)
	animatedCount = 0
	visibleR15 = 0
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
	local bubbleCandidates: { NpcBubbleRules.Candidate } = {}
	local bubbleBodies: { [number]: any } = {}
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
		-- DEC-115 (2026-12-10) : inspecteur en vrai personnage Roblox dès que son gabarit nommé est prêt.
		local key = if isInspector
				and r15Count > 0
				and R15Rig.HasNamed("Inspector")
			then INSPECTOR_R15
			elseif r15Count > 0 then R15Rules.Key(R15Rules.AppearanceOf(visitor.id, r15Count))
			elseif isInspector and geo.inspectorModel then INSPECTOR.model
			else CharacterLooks.VisitorModel(visitor.id, visitor.needsRental, geo.visitorModels) or BLOCKS
		setBody(figure, key)
		local body = figure.body
		if body.key == INSPECTOR.model then
			paintInspectorModel(body)
		elseif body.key == INSPECTOR_R15 then
			setInspectorLook(body, false) -- couleurs et carnet déjà sur le personnage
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
		-- Lot 2 : chute rare d'un skieur proche (avancement figé, puis rattrapé : Characters/VisitorExtras).
		t = extrasProgress(figure, visitor, t, current.timeScale)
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
		local hideStuds = if body.r15 then CharacterRigs.HideStuds else VisitorMotion.HideStuds
		if distance > hideStuds then
			figure.distance = nil
			if not figure.hiddenFar then
				figure.hiddenFar = true
				body.bubble.Enabled = false
				body.model.Parent = nil
			end
			figure.position = nil
			continue
		end
		figure.hiddenFar = false
		figure.distance = distance
		local gestures = distance <= VisitorMotion.GestureStuds
		if seatedPivot then
			-- Assis : le corps suit exactement son siège (aucun lissage, aucun écart devant les dameuses).
			figure.yieldSide = nil
			figure.facing = seatedPivot.Rotation
			showFigure(figure)
			local seatedRig = body.r15
			if seatedRig then
				-- coussin de la place = pivot assis remonté de SeatHipDrop (chairPlacement)
				R15Rig.PlaceSeated(seatedRig, seatedPivot * CFrame.new(0, VisitorMotion.SeatHipDrop, 0))
			else
				poseBody(body, seatedPivot, true, 0, if gestures then VisitorMotion.SitAngle else 0)
			end
			animateR15(body, "Sit", 1, distance)
			extrasAfter(figure, body, "Sit", visitor.stage, "None", t, geo)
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
			if offset == 0 or VisitorExtras.Falling(figure) then
				roll = 0 -- assis dans la neige (lot 2) : pas d'inclinaison de virage
			end
		end
		local seated = visitor.stage == S.Chair and geo.chairBottom ~= nil and chairLine == nil
		if #footprints > 0 and not seated then
			p = yieldFrom(figure, p, footprints) -- 2026-12-09 : s'écarte devant une dameuse
		else
			figure.yieldSide = nil
		end
		local targetPosition, groundMissing = groundPosition(geo, p)
		if groundMissing then
			-- Audit C-03 : terrain de cette case pas encore chargé : figurant rangé (nouvel essai à l'image suivante).
			figure.distance = nil
			if not figure.hiddenFar then
				figure.hiddenFar = true
				body.bubble.Enabled = false
				body.model.Parent = nil
			end
			figure.position = nil
			continue
		end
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
		-- Coffres v7 : visiteur touché par une boule : petit sursaut (sauf « réduire les mouvements ») et pièce du
		-- pourboire (une seule fois, pour le lanceur).
		local tipReply = replies[visitor.id]
		if tipReply ~= nil then
			local since = now - tipReply.startedAt
			if not reducedMotion and since < FLINCH_SECONDS then
				local k = 1 - since / FLINCH_SECONDS
				posed *= CFrame.Angles(-FLINCH_ANGLE * 0.5 * k, 0, FLINCH_ANGLE * k * math.sin(since * 40))
			end
			if tipReply.cents > 0 and not tipReply.coinShown then
				tipReply.coinShown = true
				spawnCoin(geo, p, tipReply.cents, true)
			end
		end
		-- Moment Fête ×2 : sauts de joie (au lancement, puis 1 skieur servi sur 5), bras levé à pied.
		local hop = if geo.valley == ownValley()
			then PartyState.Hop(visitor.id, QUEUE_STAGES[visitor.stage] == true)
			else 0
		if hop > 0 and not reducedMotion then
			posed += Vector3.new(0, hop, 0)
			if gestures and not onSkis then
				gesture, gestureProgress = "Wave", 0.5
			end
		end
		showFigure(figure)
		poseBody(body, posed, onSkis, CharacterLooks.LegAngle(walking, figure.stride))
		-- Visiteur pressé (plus vite que CharacterRigs.RunSpeedMin à pied) : clip Run (Run_R15 de l'Art, repli Walk).
		local footSpeed = if walking and dt > 0 then flatHeading.Magnitude / dt else 0
		local running = footSpeed >= CharacterRigs.RunSpeedMin
		local clip = VisitorExtras.Clip(
			visitor.stage,
			R15Rules.Clip({
				seated = seated,
				onSkis = onSkis,
				walking = walking,
				gesture = gesture,
				queued = QUEUE_STAGES[visitor.stage] == true,
				running = running,
			}),
			onSkis and not seated
		)
		animateR15(
			body,
			clip,
			clipSpeedOf(clip, walking, footSpeed, if dt > 0 then flatHeading.Magnitude / dt else 0),
			distance
		)
		extrasAfter(figure, body, clip, visitor.stage, gesture, t, geo)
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
		local replying = tipReply ~= nil and now < tipReply.untilClock
		if replying then
			bubbleText = (tipReply :: any).text -- coffres v7 : la réplique passe avant la bulle habituelle
		end
		if bubbleText then
			body.bubbleText.Text = bubbleText
			table.insert(bubbleCandidates, { id = visitor.id, distance = distance, reply = replying })
			bubbleBodies[visitor.id] = body
		else
			body.bubble.Enabled = false
		end
	end
	-- Une seule bulle à la fois (UI/NpcBubbleRules) : jamais pendant une réplique ni un écran grisé.
	local calm = not SubtitleBar.IsShown() and Spotlight.Current() == nil
	local chosen = NpcBubbleRules.Step(bubbleGate, now, calm, bubbleCandidates)
	for id, bubbleBody in bubbleBodies do
		bubbleBody.bubble.Enabled = id == chosen
	end
	for _, figure in free do
		figure.distance = nil
		if figure.position ~= nil then
			figure.position = nil
			parkFigure(figure)
		end
	end
	logR15(now)
end

-- ===== Coffres v7 : visiteur touché par une boule =====

local function replyText(key: string): string?
	local fromUi = (Strings :: any).TipReplies
	local text = if typeof(fromUi) == "table" then fromUi[key] else nil
	if typeof(text) == "string" then
		return text
	end
	return TIP_REPLY_FALLBACK[key]
end

-- Remote ToClient VisitorReply (Types/Gadget.VisitorReply), décodée avec méfiance ; affichage seulement.
local function onReply(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local data = payload :: any
	local valley, visitor, key, cents = data.valley, data.visitor, data.reply, data.cents
	if
		typeof(valley) ~= "number"
		or typeof(visitor) ~= "number"
		or typeof(key) ~= "string"
		or #key > 40
		or typeof(cents) ~= "number"
		or cents ~= cents
		or cents < 0
		or cents > 1e12
	then
		return
	end
	local current = snapshot
	if current == nil or current.valley ~= valley then
		return
	end
	local text = replyText(key)
	if text == nil then
		return
	end
	local now = os.clock()
	for id, reply in replies do
		if now >= reply.untilClock then
			replies[id] = nil
		end
	end
	replies[visitor] = {
		text = text,
		untilClock = now + VisitorHitRules.ReplySeconds,
		startedAt = now,
		cents = math.floor(cents),
		coinShown = false,
	}
end

-- Navette du nouveau début (DEC-165) : (identifiant du dernier visiteur arrivé, 0 si aucun ; gabarits R15 de la foule,
-- 0 si la foule n'est pas en R15). Dernier arrivé = étape WalkIn au plus petit avancement (le plus grand identifiant à
-- égalité). Lecture seule de l'instantané reçu.
function VisitorController.NewestArrival(): (number, number)
	local current = snapshot
	local newest, newestProgress = 0, math.huge
	if current then
		for _, visitor in current.visitors do
			if
				visitor.stage == S.WalkIn
				and (visitor.progress < newestProgress or (visitor.progress == newestProgress and visitor.id > newest))
			then
				newest, newestProgress = visitor.id, visitor.progress
			end
		end
	end
	return newest, crowdR15
end

-- ===== Cycle de vie =====

function VisitorController.Start()
	local container = Instance.new("Folder")
	container.Name = FOLDER_NAME
	container.Parent = Workspace
	folder = container
	rayParams.FilterDescendantsInstances = { Workspace.Terrain }
	crowdStartedAt = os.clock()
	R15Rig.PreloadTemplates() -- audit C-05 : corps, vêtements et visages des gabarits, pendant le voile
	-- DEC-115/117 : assez de figurants pour le plafond R15 (CharacterRigs.VisibleMax) comme pour l'ancien système.
	for index = 1, R15Rules.VisibleCeiling(Economy.Visitors.MaxVisible) do
		table.insert(figures, newFigure(index))
	end
	for _ = 1, COIN_POOL do
		table.insert(coins, newCoin())
	end
	Net.OnClientEvent(Network.Names.VisitorState, onSnapshot)
	Net.OnClientEvent(Network.Names.VisitorReply, onReply)
	RunService.Heartbeat:Connect(function(dt: number)
		local ok, err = pcall(update, dt)
		if not ok then
			warn(`[Visitor] Affichage : {err}`)
			snapshot = nil
		end
	end)
end

return VisitorController
