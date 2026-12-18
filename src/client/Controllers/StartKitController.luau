--!strict
-- StartKitController : kit du début guidé côté client (DEC-110 ; point-techniques-debut-2026-12-09 §1, §4, §5) : la station qui se réveille à chaque achat (bâche du panneau de départ, enseigne lettre par lettre puis ampoules, escalier déneigé marche par marche), la clé de Steve et 3 secrets à inspecter près du départ, le chocard guide qui se pose près de la plaque à acheter. Propriétaire : lead-luau-developer.
--
-- Réplication la plus légère : TOUT est local (copies des modèles de ReplicatedStorage.MET_Assets dans
-- Workspace.MET_StartKit), piloté par l'état DÉJÀ répliqué : attributs Player Phase et PadsVisible (Utilities/
-- StartKitRules.Wake : ce qui est réveillé), CinematicsSeen (trouvailles « déjà vues »), HeritageBoltPending (repli de la
-- clé). Aucune Remote nouvelle, aucun champ sauvegardé nouveau : une trouvaille est un identifiant « déjà vu »
-- (Config/Cinematics.SeenIds) envoyé par la file de SpotlightController (Remote CinematicSeen, seau partagé), sans
-- argent ni XP. Le réveil de chaque vallée occupée est rejoué chez chaque client (sons et vibrations : sa vallée seule).
-- - Réveil : à la 1re lecture, état posé sans effet ; un passage observé pendant la session joue l'effet (1 à 2 s) :
--   nuage de neige, son, petite vibration (UI/Feedback : réglages du joueur, manette seulement pour la vibration).
--   OpenSlope : la bâche (MET_Wake_StartTarp, même pivot que le panneau Station/Slope_<id>/Ends/PisteSign) glisse et
--   tombe, remplacée par MET_Wake_StartTarp_Fallen ; Welcome3 : texte de l'enseigne (SurfaceGui sur la face qui
--   regarde comme le repère SignFace) allumé lettre par lettre, puis les 9 ampoules (repères Bulb_k : petite bille
--   Neon, puis le verre `_Glass` passe en Neon GlowColor ; attribut Lit) ; Welcome4..7 : couches SnowA..D de
--   l'escalier cachées une par une (nuage au repère Step_k) ; Welcome8 : la neige du toit de l'enseigne glisse.
-- - Décision du créateur (2026-12-10) : l'enseigne (portique « STATION DE STEVE ») est un vestige à retirer comme la
--   clôture (Config/Heritage.Specs.StationSign : invite « Dégager » d'UI/HeritagePrompt après le Réveil, serveur
--   HeritageService). Posée seulement tant que l'attribut Heritage du propriétaire ne la dit pas dégagée
--   (StartKitRules.SignStanding) ; retrait vu pendant la session : elle s'enfonce dans un nuage de neige (dropSign).
--   Le panneau d'accueil au nom du joueur est posé par le serveur à ce moment-là (CounterService).
-- - Trouvailles (sa vallée seule, profil chargé, arrivée finie) : invite « Inspecter » à moins de 8 studs (contexte
--   d'entrée Inspect, Carré / E, Sink ; tactile : l'invite) seulement si le joueur est libre et qu'aucune invite
--   d'Interact ni de vestige n'est active. Gros plan de 3 s (passable : 2e appui ou toucher la ligne), une ligne écrite
--   à la main (Config/StartKit.Lines), son et vibration ; la clé tourne lentement puis rejoint la poche. Secrets :
--   scintillement à moins de 20 studs, clochette lointaine en entrant dans ce rayon. Clé : reflet doré toutes les 3 s.
--   DEC-158 (validé le 2026-12-11) : scintillements, clochette et reflet seulement SECRETS_AFTER s (3:00) après
--   l'arrivée (tout de suite pour un joueur qui a déjà vu la cinématique « Heritage »), puis quand la file des
--   nouveautés leur donne leur tour (Controllers/NoveltyQueue, entrée « StartKitSecrets » : après la minute de calme
--   de la cinématique). L'invite « Inspecter » reste là dès le début (on peut toujours les trouver seul).
--   Repli de la clé (§1) : réparation en attente sans clé -> elle attend au pied de la gare aval ; réparation finie sans
--   clé -> comptée trouvée (personne n'arrive à la cinématique sans elle).
-- - Oiseau guide (MET_Animal_Chough, sa vallée seule, en plus du faisceau ; les pas au sol ne sont pas touchés) : posé
--   près de la plaque de chantier visible, sur la clé tant qu'elle attend (plaque « Ouvrir le téléski », réparation en
--   attente, ou joueur tout près), sur l'enseigne après le Réveil. Vol en arc ; ailes autour des repères WingL / WingR
--   (± 35°, 3 battements / s au départ et à l'arrivée, plané au milieu), repliées une fois posé. « Réduire les
--   mouvements » : plané seul, vols plus lents, aucun petit geste au repos. Caché pendant une cinématique.
--   DEC-157 (créateur, 2026-12-11) : RETIRÉ du nouveau début (StartKitRules.GuideBirdShown : jamais posé quand
--   NewStartLayout.IsOn, retiré s'il l'était) ; code gardé pour la mise à jour (guide facultatif vers les secrets).
-- - Budget : aucune lumière ajoutée (Neon seulement), particules réglées par « Effets visuels » (Off : aucune).
--
-- Places : Config/StartKit (PROVISOIRES, à vérifier en Play). Règles pures : Utilities/StartKitRules
-- (tests/unit/StartKit.spec). Lignes affichées : à reprendre dans UI/Strings par ui-ux.
--
-- API :
--   StartKitController.IsInspecting(): boolean

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local BuildingModels = require(Utilities:WaitForChild("BuildingModels"))
local CameraShellRules = require(Utilities:WaitForChild("CameraShellRules"))
local CinematicRules = require(Utilities:WaitForChild("CinematicRules"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local EconomyProgression = require(Config:WaitForChild("EconomyProgression"))
local HeritageLiftRules = require(Utilities:WaitForChild("HeritageLiftRules"))
local PadPlaces = require(Utilities:WaitForChild("PadPlaces"))
local NewStartLayout = require(Utilities:WaitForChild("NewStartLayout"))
local StartKit = require(Config:WaitForChild("StartKit"))
local StartKitRules = require(Utilities:WaitForChild("StartKitRules"))
local ValleyTemplate = require(Config:WaitForChild("ValleyTemplate"))
local World = require(Config:WaitForChild("World"))

local UI = script.Parent.Parent:WaitForChild("UI")
local CarnetTheme = require(UI:WaitForChild("CarnetTheme"))
local Components = require(UI:WaitForChild("Components"))
local Feedback = require(UI:WaitForChild("Feedback"))
local RefonteKit = require(UI:WaitForChild("RefonteKit"))

local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local HeritageBoltController = require(script.Parent:WaitForChild("HeritageBoltController"))
local InputController = require(script.Parent:WaitForChild("InputController"))
local NoveltyQueue = require(script.Parent:WaitForChild("NoveltyQueue"))
local SpotlightController = require(script.Parent:WaitForChild("SpotlightController"))

local ATTR = ClientContract.PlayerAttributes
local VATTR = ClientContract.ValleyAttributes
local LATTR = ClientContract.LiftAttributes
local CFG = StartKit
local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local S = ValleyTemplate.SpotStudsPerMeter

local POLL = 0.25
local FOLDER_NAME = "MET_StartKit"
local OTHER_VALLEY_RANGE = 900 -- studs : réveil des vallées des autres joueurs construit seulement si la caméra est près
local RESEND_SECONDS = 40 -- trouvaille toujours absente de CinematicsSeen : relance
local SHINE_PERIOD = 3
local SHINE_RANGE = 120
local BELL_RESET = 30 -- studs : la clochette d'un secret peut resonner après s'être éloigné
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SNOW = Color3.fromHex("F4F7FB")
local GOLD = Color3.fromHex("FFD27A")
local GLOW = Color3.fromHex("FFB65C")
local LETTER_OFF = Color3.fromHex("6A7890")
local LETTER_ON = Color3.fromHex("FFE2B0")

type Valley = { index: number, model: Instance, origin: CFrame, station: Instance? }

type WakeKit = {
	index: number,
	owner: Player,
	folder: Folder,
	state: StartKitRules.WakeState?,
	sign: Model?,
	signLabel: TextLabel?,
	signGlass: BasePart?,
	signSnow: { BasePart },
	bulbs: { BasePart },
	signLetters: number,
	signBusy: boolean,
	steps: Model?,
	stepLayers: { { BasePart } },
	stepMarks: { Vector3 },
	fallen: Model?,
	tarpBusy: boolean,
	tarpPending: boolean,
	tarpPendingAt: number, -- os.clock() de l'achat vu (coup d'œil seulement s'il est récent)
}

type Find = {
	id: string,
	kind: "Key" | "Secret",
	holder: Model,
	host: Instance?, -- modèle qui porte la trouvaille (guichet, pylône) : reconstruite s'il disparaît
	key: Model?,
	focus: Vector3,
	look: Vector3?,
	dist: number,
	emitter: ParticleEmitter?,
	anchor: BasePart,
	place: string?,
	base: Vector3?,
	bellDone: boolean,
}

type Bird = {
	model: Model,
	parts: { BasePart },
	offsets: { CFrame },
	wingL: number?,
	wingR: number?,
	shoulderL: CFrame,
	shoulderR: CFrame,
	pos: Vector3,
	yaw: number,
	dest: Vector3?,
	flight: { from: Vector3, to: Vector3, peak: Vector3, t0: number, dur: number, endYaw: number }?,
	turn: { from: number, to: number, t0: number }?,
	nextIdle: number,
	flutterUntil: number,
	shown: boolean,
}

local player = Players.LocalPlayer

local StartKitController = {}

local root: Folder? = nil
local wakes: { [number]: WakeKit } = {}
local finds: { [string]: Find } = {}
local found: { [string]: number } = {} -- trouvailles faites pendant la session (os.clock de l'envoi)
local bird: Bird? = nil
local promptGui: BillboardGui? = nil
local promptBadge: RefonteKit.KeyBadge? = nil
local promptFor: Find? = nil
local lineGui: ScreenGui? = nil
local lineLabel: TextButton? = nil
local closeup: { id: string, skip: boolean }? = nil
-- Coup d'œil caméra sur la bâche (défini plus bas, après la ligne d'inspection) : appelé par playTarp.
local tarpGlance: ((sign: Model) -> ())? = nil
local glanceFade: Frame? = nil
local lastPending = false
local lastShine = 0
local SECRETS_AFTER = 180 -- s après l'arrivée (DEC-158 : la clé et les secrets de Steve après 3:00)
local arrivedAt: number? = nil
local returning = false -- cinématique « Heritage » déjà vue à l'arrivée
local secretsGranted = false -- tour donné par la file (une fois par session)
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

-- ===== Outils =====

local function kitRoot(): Folder
	local current = root
	if current and current.Parent then
		return current
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = Workspace
	root = folder
	return folder
end

local function visualLevel(): string
	local ok, options = pcall(Feedback.VisualOptions)
	return if ok and typeof(options) == "table" then options.visualEffects else "Full"
end

local function reducedMotion(): boolean
	local ok, options = pcall(Feedback.VisualOptions)
	if ok and typeof(options) == "table" and options.reducedMotion then
		return true
	end
	return Components.reducedMotion()
end

local function tone(own: boolean, key: string, volume: number, pitch: number?)
	if own then
		Feedback.PlayTone(key, volume, pitch)
	end
end

local function pulse(own: boolean, motor: string, intensity: number, ms: number)
	if own then
		Feedback.PlayPulses({ { motor = motor, intensity = intensity, ms = ms } }, 1)
	end
end

local function rootPart(): BasePart?
	local character = player.Character
	local part = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if part and part:IsA("BasePart") then part else nil
end

local function ground(at: Vector3): Vector3
	local ignore: { Instance } = { kitRoot() }
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(ignore, other.Character)
		end
	end
	rayParams.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(at + Vector3.new(0, 400, 0), Vector3.new(0, -800, 0), rayParams)
	return if hit then hit.Position else at
end

local function marker(model: Instance?, name: string): Attachment?
	local host = if model then model:FindFirstChild("Markers") else nil
	local att = if host then host:FindFirstChild(name) else nil
	return if att and att:IsA("Attachment") then att else nil
end

local function partEnding(model: Instance, suffix: string): BasePart?
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and string.sub(item.Name, -#suffix) == suffix then
			return item
		end
	end
	return nil
end

-- Copie d'un modèle de l'Art, ancrée ; seules les Parts du dossier Colliders collisionnent (invisibles).
local function cloneAsset(path: string): Model?
	local asset = BuildingModels.FindAsset(path)
	if asset == nil then
		return nil
	end
	local ok, copy = pcall(function(): Instance
		return asset:Clone()
	end)
	if not ok or copy == nil then
		return nil
	end
	local model: Model
	if copy:IsA("Model") then
		model = copy
	else
		model = Instance.new("Model")
		copy.Parent = model
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local collider = item.Parent ~= nil and item.Parent.Name == "Colliders"
			item.Anchored = true
			item.CanCollide = collider
			item.CanTouch = false
			item.CanQuery = false
			if collider or item.Name == "Markers" then
				item.Transparency = 1
			end
		elseif item:IsA("Script") or item:IsA("LocalScript") then
			item:Destroy()
		end
	end
	return model
end

local function anchorPart(name: string, at: Vector3, parent: Instance): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CFrame = CFrame.new(at)
	part.Parent = parent
	return part
end

-- Petit nuage de neige (ou poudre dorée) : une émission, puis la pièce porteuse disparaît.
local function puff(at: Vector3, count: number, color: Color3?)
	local level = visualLevel()
	if level == "Off" then
		return
	end
	local holder = anchorPart("Puff", at, kitRoot())
	local fx = Instance.new("ParticleEmitter")
	fx.Texture = SMOKE
	fx.Color = ColorSequence.new(color or SNOW)
	fx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1.8) })
	fx.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	fx.Lifetime = NumberRange.new(0.5, 0.9)
	fx.Speed = NumberRange.new(3, 7)
	fx.SpreadAngle = Vector2.new(180, 180)
	fx.Acceleration = Vector3.new(0, -5, 0)
	fx.Drag = 3
	fx.Rate = 0
	fx.Parent = holder
	fx:Emit(if level == "Reduced" then math.max(1, math.ceil(count / 2)) else count)
	task.delay(1.5, function()
		holder:Destroy()
	end)
end

local function sparkEmitter(parent: Instance, color: Color3, size: number): ParticleEmitter
	local fx = Instance.new("ParticleEmitter")
	fx.Texture = SPARK
	fx.Color = ColorSequence.new(color)
	fx.LightEmission = 0.8
	fx.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, size),
		NumberSequenceKeypoint.new(1, 0),
	})
	fx.Lifetime = NumberRange.new(0.5, 0.9)
	fx.Speed = NumberRange.new(0.2, 0.6)
	fx.SpreadAngle = Vector2.new(180, 180)
	fx.Rate = 0
	fx.Enabled = true
	fx.Parent = parent
	return fx
end

-- Face d'une pièce qui regarde le plus vers `dir` (SurfaceGui).
local function faceToward(part: BasePart, dir: Vector3): Enum.NormalId
	local best, bestDot = Enum.NormalId.Front, -math.huge
	for _, item in Enum.NormalId:GetEnumItems() do
		local id = item :: Enum.NormalId
		local dot = part.CFrame:VectorToWorldSpace(Vector3.FromNormalId(id)):Dot(dir)
		if dot > bestDot then
			best, bestDot = id, dot
		end
	end
	return best
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- ===== Vallées et places =====

local function valleyOf(index: number): Valley?
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	local model = if container then container:FindFirstChild(World.ValleyPrefix .. index) else nil
	local origin = if model then model:GetAttribute(VATTR.OriginCFrame) else nil
	if model == nil or typeof(origin) ~= "CFrame" then
		return nil
	end
	return { index = index, model = model, origin = origin, station = model:FindFirstChild(World.StationName) }
end

-- Téléski de Steve de la vallée : plus petit LiftId de genre "TBar" (comme le serveur).
local function heritageLift(valley: Valley): Model?
	local station = valley.station
	if station == nil then
		return nil
	end
	local best: Model? = nil
	local bestId = math.huge
	for _, child in station:GetChildren() do
		if child:IsA("Model") then
			local id = child:GetAttribute(LATTR.LiftId)
			local kind = child:GetAttribute(LATTR.LiftKind)
			if typeof(id) == "number" and (kind == nil or kind == "TBar") and id < bestId then
				best, bestId = child, id
			end
		end
	end
	return best
end

local function liftFrame(valley: Valley): (HeritageLiftRules.Frame, boolean)
	local lift = heritageLift(valley)
	if lift then
		local bx, bz = lift:GetAttribute(LATTR.BottomX), lift:GetAttribute(LATTR.BottomZ)
		local tx, tz = lift:GetAttribute(LATTR.TopX), lift:GetAttribute(LATTR.TopZ)
		if typeof(bx) == "number" and typeof(bz) == "number" and typeof(tx) == "number" and typeof(tz) == "number" then
			return HeritageLiftRules.FrameOf(Vector2.new(bx, bz), Vector2.new(tx, tz)), true
		end
	end
	local bottom, top = PadPlaces.TemplateLiftLine()
	local topStuds = if top then top * S else bottom * S + Vector2.new(0, 60)
	return HeritageLiftRules.FrameOf(bottom * S, topStuds), false
end

-- Place de Config/StartKit -> repère monde posé au sol (et vrai si elle suit un vrai téléski).
local function placeFrame(valley: Valley, place: StartKit.Place): (CFrame, boolean)
	local at: Vector2
	local yaw: number
	local onLift = false
	if place.from == "Lift" then
		local frame, real = liftFrame(valley)
		at = HeritageLiftRules.At(frame, place.x, place.z)
		yaw = frame.yaw + math.rad(place.yaw)
		onLift = real
	elseif place.from == "Spawn" then
		at = NewStartLayout.Spawn() * S + Vector2.new(place.x, place.z) -- nouveau début : (20 ; -98)
		yaw = math.rad(place.yaw)
	else
		local spot = NewStartLayout.Spots().WelcomeSign -- nouveau début (lot 1) : l'arche, (20 ; -82)
		local r = math.rad(spot.rot * 15)
		local offset =
			Vector2.new(place.x * math.cos(r) + place.z * math.sin(r), -place.x * math.sin(r) + place.z * math.cos(r))
		at = Vector2.new(spot.x, spot.z) * S + offset
		yaw = r + math.rad(place.yaw)
	end
	local local3 = valley.origin * CFrame.new(at.X, 0, at.Y) * CFrame.Angles(0, yaw, 0)
	local foot = ground(local3.Position)
	return CFrame.new(foot) * local3.Rotation, onLift
end

-- ===== Réveil : enseigne =====

local function escape(text: string): string
	return (string.gsub(string.gsub(string.gsub(text, "&", "&amp;"), "<", "&lt;"), ">", "&gt;"))
end

local function signRich(lit: number): string
	local on, off = {}, {}
	local index = 0
	for _, code in utf8.codes(CFG.SignText) do
		index += 1
		if index > StartKitRules.MaxLetters then
			break
		end
		table.insert(if index <= lit then on else off, utf8.char(code))
	end
	local hexOn, hexOff = LETTER_ON:ToHex(), LETTER_OFF:ToHex()
	local text = ""
	if #on > 0 then
		text ..= `<font color="#{hexOn}">{escape(table.concat(on))}</font>`
	end
	if #off > 0 then
		text ..= `<font color="#{hexOff}" transparency="0.35">{escape(table.concat(off))}</font>`
	end
	return text
end

local function setBulb(kit: WakeKit, index: number, on: boolean)
	local bulb = kit.bulbs[index]
	if bulb then
		bulb.Transparency = if on then 0 else 1
	end
end

local function setSignLit(kit: WakeKit, lit: boolean)
	local label = kit.signLabel
	if label then
		label.Text = signRich(if lit then kit.signLetters else 0)
		local gui = label.Parent
		if gui and gui:IsA("SurfaceGui") then
			gui.LightInfluence = if lit then 0 else 1
			gui.Brightness = if lit then 1.6 else 1
		end
	end
	for index = 1, #kit.bulbs do
		setBulb(kit, index, lit)
	end
	local glass = kit.signGlass
	if glass then
		if lit then
			local glow = glass:GetAttribute("GlowColor")
			glass.Material = Enum.Material.Neon
			glass.Color = if typeof(glow) == "Color3" then glow else GLOW
		end
	end
	if kit.sign then
		kit.sign:SetAttribute("Lit", lit)
	end
end

local function setSignSnow(kit: WakeKit, cleared: boolean)
	for _, part in kit.signSnow do
		part.Transparency = if cleared then 1 else 0
	end
end

local function buildSign(kit: WakeKit, valley: Valley)
	local model = cloneAsset(CFG.Assets.Sign)
	if model == nil then
		return
	end
	local frame = placeFrame(valley, CFG.Sign)
	model:PivotTo(frame)
	model.Name = "StationSign"
	-- 3e Play du 2026-12-10 : la caméra s'arrête devant le portique au lieu d'entrer dans le bois
	-- (Controllers/CameraShellController, règles : Utilities/CameraShellRules).
	model:AddTag(CameraShellRules.Tag)
	model.Parent = kit.folder
	kit.sign = model
	kit.signGlass = partEnding(model, "_Glass")
	local snow = partEnding(model, "StationSign_Snow")
	kit.signSnow = if snow then { snow } else {}
	local face = partEnding(model, "_Sign_Night")
	local faceMarker = marker(model, "SignFace")
	local look = if faceMarker then faceMarker.WorldCFrame.LookVector else model:GetPivot().LookVector
	if face then
		local gui = Instance.new("SurfaceGui")
		gui.Name = "StationName"
		gui.Face = faceToward(face, look)
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 1
		gui.Adornee = face
		local label = Instance.new("TextLabel")
		label.Name = "Letters"
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(0.92, 0.8)
		label.Position = UDim2.fromScale(0.04, 0.1)
		label.FontFace = F.Engraved
		label.TextScaled = true
		label.RichText = true
		label.TextColor3 = LETTER_ON
		label.Parent = gui
		gui.Parent = face
		kit.signLabel = label
	end
	local letters = 0
	for _ in utf8.codes(CFG.SignText) do
		letters += 1
	end
	kit.signLetters = math.min(letters, StartKitRules.MaxLetters)
	kit.bulbs = {}
	for index = 1, 9 do
		local at = marker(model, `Bulb_{index}`)
		if at then
			local ball = Instance.new("Part")
			ball.Name = `BulbGlow_{index}`
			ball.Shape = Enum.PartType.Ball
			ball.Size = Vector3.new(0.55, 0.55, 0.55)
			ball.Material = Enum.Material.Neon
			ball.Color = GLOW
			ball.Transparency = 1
			ball.Anchored = true
			ball.CanCollide = false
			ball.CanQuery = false
			ball.CanTouch = false
			ball.CastShadow = false
			ball.CFrame = CFrame.new(at.WorldPosition)
			ball.Parent = model
			table.insert(kit.bulbs, ball)
		end
	end
end

local function playSignWake(kit: WakeKit, own: boolean)
	kit.signBusy = true
	task.spawn(function()
		local label = kit.signLabel
		local reduced = reducedMotion()
		local times = StartKitRules.LetterTimes(CFG.SignText)
		local start = os.clock()
		local gui = if label then label.Parent else nil
		if gui and gui:IsA("SurfaceGui") then
			gui.LightInfluence = 0
			gui.Brightness = 1.6
		end
		for index, at in times do
			task.wait(math.max(0, start + at - os.clock()))
			if label == nil or label.Parent == nil then
				break
			end
			if index == 1 and not reduced then
				-- grésillement : la 1re lettre hésite
				label.Text = signRich(1)
				task.wait(0.06)
				label.Text = signRich(0)
				task.wait(0.08)
			end
			label.Text = signRich(index)
			tone(own, "Tick", 0.3, 1 + index * 0.03)
			if index % 3 == 0 then
				pulse(own, "Small", 0.25, 35)
			end
		end
		local bulbStart = os.clock() + 0.25
		for index, at in StartKitRules.BulbTimes(#kit.bulbs) do
			task.wait(math.max(0, bulbStart + at - os.clock()))
			setBulb(kit, index, true)
			tone(own, "PadReady", 0.45, 0.9 + index * 0.05)
			pulse(own, "Small", 0.3, 40)
		end
		task.wait(0.15)
		setSignLit(kit, true)
		local faceMarker = marker(kit.sign, "SignFace")
		if faceMarker then
			puff(faceMarker.WorldPosition, 10, GOLD)
		end
		tone(own, "StationOpen", 0.7, 1)
		pulse(own, "Large", 0.5, 120)
		kit.signBusy = false
	end)
end

-- Décision du créateur (2026-12-10) : portique retiré (vestige StationSign dégagé, comme la clôture). Vu pendant la
-- session : il s'enfonce dans un nuage de neige (DEC-103 ; « réduire les mouvements » : disparaît d'un coup), son et
-- petite vibration ; sinon il n'est simplement pas posé. Le panneau d'accueil au nom du joueur est posé par le serveur.
local function dropSign(kit: WakeKit, own: boolean, animate: boolean)
	local sign = kit.sign
	kit.sign = nil
	kit.signLabel = nil
	kit.signGlass = nil
	kit.signSnow = {}
	kit.bulbs = {}
	kit.signBusy = false
	if sign == nil then
		return
	end
	if not animate or reducedMotion() then
		if animate then
			local box = sign:GetBoundingBox()
			puff(box.Position, 14)
			tone(own, "SnowSweep", 0.6, 1)
			pulse(own, "Small", 0.35, 60)
		end
		sign:Destroy()
		return
	end
	local start = sign:GetPivot()
	local box, size = sign:GetBoundingBox()
	puff(box.Position - Vector3.new(0, size.Y * 0.3, 0), 14)
	tone(own, "SnowSweep", 0.6, 0.9)
	pulse(own, "Small", 0.35, 60)
	task.spawn(function()
		local t0 = os.clock()
		local seconds = math.max(0.1, CFG.SignRemoveSeconds)
		while sign.Parent ~= nil do
			local a = math.clamp((os.clock() - t0) / seconds, 0, 1)
			sign:PivotTo(start * CFrame.new(0, -size.Y * a * a, 0))
			if a >= 1 then
				break
			end
			RunService.Heartbeat:Wait()
		end
		puff(start.Position + Vector3.new(0, 0.5, 0), 10)
		tone(own, "ChestThud", 0.4, 1.2)
		sign:Destroy()
	end)
end

local function playSignSnow(kit: WakeKit, own: boolean)
	for _, part in kit.signSnow do
		puff(part.Position, 12)
		if reducedMotion() then
			part.Transparency = 1
		else
			TweenService:Create(part, TweenInfo.new(0.45), { Transparency = 1 }):Play()
		end
	end
	tone(own, "SnowSweep", 0.5, 1.2)
	pulse(own, "Small", 0.35, 60)
end

-- ===== Réveil : escalier =====

local function buildSteps(kit: WakeKit, valley: Valley)
	local model = cloneAsset(CFG.Assets.Steps)
	if model == nil then
		return
	end
	model:PivotTo((placeFrame(valley, CFG.Steps)))
	model.Name = "SnowySteps"
	model.Parent = kit.folder
	kit.steps = model
	kit.stepLayers = {}
	kit.stepMarks = {}
	for index, letter in { "A", "B", "C", "D" } do
		local layer: { BasePart } = {}
		local tag = `_Snow{letter}`
		for _, item in model:GetDescendants() do
			if item:IsA("BasePart") and string.find(item.Name, tag, 1, true) then
				table.insert(layer, item)
			end
		end
		kit.stepLayers[index] = layer
		local at = marker(model, `Step_{index}`)
		kit.stepMarks[index] = if at then at.WorldPosition else model:GetPivot().Position
	end
end

local function setSteps(kit: WakeKit, cleared: number, animateFrom: number?, own: boolean)
	for index, layer in kit.stepLayers do
		local hidden = index <= cleared
		local animate = animateFrom ~= nil and index > animateFrom and hidden
		if animate then
			task.delay((index - (animateFrom :: number) - 1) * 0.35, function()
				for _, part in layer do
					if reducedMotion() then
						part.Transparency = 1
					else
						TweenService:Create(part, TweenInfo.new(0.4), { Transparency = 1 }):Play()
					end
				end
				puff(kit.stepMarks[index] + Vector3.new(0, 0.3, 0), 9)
				tone(own, "GroomDone", 0.45, 0.9 + index * 0.08)
				pulse(own, "Small", 0.35, 50)
			end)
		else
			for _, part in layer do
				part.Transparency = if hidden then 1 else 0
			end
		end
	end
end

-- ===== Réveil : bâche du panneau de départ =====

-- Plaque « Ouvrir la piste » (OpenSlope) dans le monde : PadPlaces (pied du tracé conseillé), même si elle est déjà
-- achetée (la plaque n'existe plus).
local function tarpPadAt(valley: Valley): Vector3?
	local spec = nil
	for _, pad in EconomyProgression.Pads do
		if pad.id == StartKitRules.TarpPad then
			spec = pad
			break
		end
	end
	local place = if spec then PadPlaces.Place(spec) else nil
	if place == nil then
		return nil
	end
	local studs = PadPlaces.Studs(place)
	return ground((valley.origin * CFrame.new(studs.X, 0, studs.Y)).Position)
end

-- Play du 2026-12-10 : le panneau de départ LE PLUS PROCHE de la plaque OpenSlope (StartKitRules.NearestIndex), et non
-- celui du premier Slope_<id> ; sans plaque connue : le plus petit identifiant, comme avant.
local function startSign(valley: Valley): Model?
	local station = valley.station
	if station == nil then
		return nil
	end
	local signs: { Model } = {}
	local points: { Vector3 } = {}
	local first: Model? = nil
	local firstId = math.huge
	for _, child in station:GetChildren() do
		local id = tonumber(string.match(child.Name, "^Slope_(%d+)$"))
		local ends = if id then child:FindFirstChild("Ends") else nil
		local sign = if ends then ends:FindFirstChild("PisteSign") else nil
		if id and sign and sign:IsA("Model") then
			table.insert(signs, sign)
			table.insert(points, sign:GetPivot().Position)
			if id < firstId then
				first, firstId = sign, id
			end
		end
	end
	local target = tarpPadAt(valley)
	local index = if target then StartKitRules.NearestIndex(points, target) else nil
	return if index then signs[index] else first
end

local function placeFallen(kit: WakeKit, sign: Model): Model?
	local model = cloneAsset(CFG.Assets.TarpFallen)
	if model == nil then
		return nil
	end
	local pivot = sign:GetPivot()
	local look = flat(pivot.LookVector)
	local foot = ground((pivot * CFrame.new(CFG.TarpFallenOffset)).Position)
	local facing = if look.Magnitude > 1e-3 then look.Unit else Vector3.new(0, 0, -1)
	model:PivotTo(CFrame.lookAt(foot, foot + facing))
	model.Name = "StartTarpFallen"
	model.Parent = kit.folder
	kit.fallen = model
	return model
end

local function playTarp(kit: WakeKit, sign: Model, own: boolean, glance: boolean?)
	kit.tarpBusy = true
	local startGlance = tarpGlance
	if glance and startGlance then
		startGlance(sign)
	end
	local tarp = cloneAsset(CFG.Assets.Tarp)
	local pivot = sign:GetPivot()
	if tarp then
		tarp:PivotTo(pivot)
		tarp.Name = "StartTarp"
		tarp.Parent = kit.folder
	end
	task.spawn(function()
		task.wait(CFG.TarpHoldSeconds) -- le panneau vient d'apparaître : la bâche tient un instant
		local knot = marker(tarp, "Knot")
		puff(if knot then knot.WorldPosition else pivot.Position + Vector3.new(0, 4.5, 0), 8)
		-- 2026-12-10 (créateur) : la pelle à neige (« Remove ») ne plaisait pas : grelots du cadeau (« Gift », son déjà
		-- présent, FeedbackSounds), doux et joyeux, au moment où la bâche se détache.
		tone(own, "Gift", 0.55, 1.0)
		pulse(own, "Small", 0.3, 60)
		if tarp and not reducedMotion() then
			local start = os.clock()
			while os.clock() - start < CFG.TarpSlideSeconds and tarp.Parent do
				local a = (os.clock() - start) / CFG.TarpSlideSeconds
				tarp:PivotTo(pivot * CFrame.new(0.9 * a, -1.6 * a * a, 1.5 * a) * CFrame.Angles(0.9 * a, 0, 0.35 * a))
				RunService.Heartbeat:Wait()
			end
		end
		if tarp then
			tarp:Destroy()
		end
		if sign.Parent then
			local fallen = placeFallen(kit, sign)
			if fallen then
				puff(fallen:GetPivot().Position + Vector3.new(0, 0.4, 0), 10)
			end
		end
		tone(own, "ChestThud", 0.35, 1.4)
		pulse(own, "Large", 0.35, 70)
		kit.tarpBusy = false
	end)
end

-- ===== Réveil : une vallée =====

local function newWake(index: number, owner: Player): WakeKit
	local folder = Instance.new("Folder")
	folder.Name = `Valley_{index}`
	folder.Parent = kitRoot()
	return {
		index = index,
		owner = owner,
		folder = folder,
		state = nil,
		sign = nil,
		signLabel = nil,
		signGlass = nil,
		signSnow = {},
		bulbs = {},
		signLetters = 0,
		signBusy = false,
		steps = nil,
		stepLayers = {},
		stepMarks = {},
		fallen = nil,
		tarpBusy = false,
		tarpPending = false,
		tarpPendingAt = 0,
	}
end

local function updateWake(kit: WakeKit, valley: Valley)
	local owner = kit.owner
	local own = owner == player
	local phase = owner:GetAttribute(ATTR.Phase)
	local visible = owner:GetAttribute(ATTR.PadsVisible)
	if typeof(phase) ~= "string" then
		return -- profil pas encore publié
	end
	local work = if typeof(visible) == "string" then (string.split(visible, ",")[1] or "") else nil
	local state = StartKitRules.Wake(work, phase)
	-- Décision du créateur (2026-12-10) : portique = vestige à retirer (attribut Heritage du propriétaire).
	local standing = StartKitRules.SignStanding(owner:GetAttribute(ATTR.Heritage))
	-- Nouveau début (lot 1, plan précis §7) : ni portique ni escalier (l'arche les remplace) ; rien n'est supprimé, ils
	-- ne sont simplement pas posés tant que le nouveau début est allumé.
	local newStart = NewStartLayout.IsOn()
	if newStart then
		standing = false
		if kit.steps then
			kit.steps:Destroy()
			kit.steps = nil
			kit.stepLayers = {}
			kit.stepMarks = {}
		end
	end
	if not standing then
		if kit.sign then
			dropSign(kit, own, kit.state ~= nil)
		end
	elseif kit.sign == nil then
		buildSign(kit, valley)
		if kit.state ~= nil and kit.sign then
			-- Remis debout (MET_Debug) : état du réveil reposé sans effet.
			setSignLit(kit, kit.state.signLit)
			setSignSnow(kit, kit.state.signSnowCleared)
		end
	end
	if kit.steps == nil and not newStart then
		buildSteps(kit, valley)
	end
	local before = kit.state
	-- Bâche jouée 2 fois (test du 2026-12-11) : au nouveau début, l'ordre des plaques n'est pas celui de
	-- EconomyProgression (WORK_ORDER de StartKitRules) ; une plaque inconnue en tête de PadsVisible faisait « remonter »
	-- la bâche, puis la plaque suivante la refaisait tomber. Une fois tombée pendant le Réveil, elle reste tombée.
	if before ~= nil and before.tarpFallen and not state.tarpFallen and phase == "Awakening" then
		state.tarpFallen = true
	end
	if before == nil then
		setSignLit(kit, state.signLit)
		setSignSnow(kit, state.signSnowCleared)
		setSteps(kit, state.stepsCleared, nil, own)
	else
		if state.signLit and not before.signLit and not kit.signBusy and kit.sign then
			playSignWake(kit, own)
		elseif not state.signLit and before.signLit then
			setSignLit(kit, false)
		end
		if state.signSnowCleared and not before.signSnowCleared and kit.sign then
			playSignSnow(kit, own)
		elseif not state.signSnowCleared and before.signSnowCleared then
			setSignSnow(kit, false)
		end
		if state.stepsCleared ~= before.stepsCleared then
			setSteps(
				kit,
				state.stepsCleared,
				if state.stepsCleared > before.stepsCleared then before.stepsCleared else nil,
				own
			)
		end
		if state.tarpFallen and not before.tarpFallen then
			kit.tarpPending = true
			kit.tarpPendingAt = os.clock()
		end
	end
	-- Bâche : le panneau n'existe qu'une fois la piste ouverte ; elle tombe au passage observé, sinon déjà tombée.
	if state.tarpFallen then
		local fallen = kit.fallen
		if (fallen == nil or fallen.Parent == nil) and not kit.tarpBusy then
			local sign = startSign(valley)
			if sign then
				if kit.tarpPending then
					kit.tarpPending = false
					-- Coup d'œil : achat du joueur lui-même, vu à l'instant (panneau chargé dans le délai).
					local glance = own and os.clock() - kit.tarpPendingAt <= CFG.GlanceWindowSeconds
					playTarp(kit, sign, own, glance)
				else
					placeFallen(kit, sign)
				end
			end
		end
	elseif kit.fallen then
		kit.fallen:Destroy()
		kit.fallen = nil
	end
	kit.state = state
end

local function updateWakes()
	local camera = Workspace.CurrentCamera
	local present: { [number]: boolean } = {}
	for _, owner in Players:GetPlayers() do
		local index = owner:GetAttribute(ATTR.ValleyIndex)
		if typeof(index) == "number" and index > 0 then
			local valley = valleyOf(index)
			if valley then
				local near = owner == player
					or (
						camera ~= nil
						and (camera.CFrame.Position - valley.origin.Position).Magnitude < OTHER_VALLEY_RANGE
					)
				local kit = wakes[index]
				if kit and kit.owner ~= owner then
					kit.folder:Destroy()
					wakes[index] = nil
					kit = nil
				end
				if kit == nil and near then
					kit = newWake(index, owner)
					wakes[index] = kit
				end
				if kit then
					present[index] = true
					local ok, err = pcall(updateWake, kit, valley)
					if not ok then
						warn(`[StartKit] réveil de la vallée {index} : {err}`)
					end
				end
			end
		end
	end
	for index, kit in wakes do
		if not present[index] then
			kit.folder:Destroy()
			wakes[index] = nil
		end
	end
end

-- ===== Trouvailles (sa vallée) =====

local function seenSet(): { [string]: true }
	return CinematicRules.DecodeSeen(player:GetAttribute(ATTR.CinematicsSeen))
end

local function isFound(id: string, seen: { [string]: true }): boolean
	return found[id] ~= nil or seen[id] ~= nil
end

local function ownFolder(): Folder
	local kit = kitRoot()
	local folder = kit:FindFirstChild("Finds")
	if folder and folder:IsA("Folder") then
		return folder
	end
	local made = Instance.new("Folder")
	made.Name = "Finds"
	made.Parent = kit
	return made
end

local function dropFind(id: string)
	local item = finds[id]
	if item then
		item.holder:Destroy()
		finds[id] = nil
	end
end

local function buildKey(valley: Valley, placeName: string): Find?
	local place = if placeName == "Fallback" then CFG.KeyFallback else CFG.KeyCrate
	local base = placeFrame(valley, place)
	local holder = Instance.new("Model")
	holder.Name = "SteveKey"
	local top: number
	local crate = cloneAsset(CFG.Assets.Crate)
	if crate then
		crate:PivotTo(base)
		crate.Parent = holder
		local box, size = crate:GetBoundingBox()
		top = box.Position.Y + size.Y / 2
	else
		local size = CFG.CrateFallbackSize
		local box = Instance.new("Part")
		box.Name = "Crate"
		box.Size = size
		box.Material = Enum.Material.Wood
		box.Color = Color3.fromHex("6B4A2E")
		box.Anchored = true
		box.CanCollide = true
		box.CanQuery = false
		box.CanTouch = false
		box.CFrame = base * CFrame.new(0, size.Y / 2, 0)
		box.Parent = holder
		top = base.Position.Y + size.Y
	end
	local key = cloneAsset(CFG.Assets.Key)
	local focus = Vector3.new(base.Position.X, top + 0.15, base.Position.Z)
	local emitter: ParticleEmitter? = nil
	if key then
		local _, keySize = key:GetBoundingBox()
		key:PivotTo(CFrame.new(base.Position.X, top + keySize.Y / 2 + 0.02, base.Position.Z) * base.Rotation)
		key.Name = "Key"
		key.Parent = holder
		local shine = marker(key, "Shine")
		emitter = sparkEmitter(shine or key, GOLD, 0.45)
		focus = key:GetPivot().Position
	end
	local anchor = anchorPart("InspectAnchor", focus + Vector3.new(0, 1.2, 0), holder)
	holder.Parent = ownFolder()
	return {
		id = StartKitRules.KeyId,
		kind = "Key",
		holder = holder,
		host = nil,
		key = key,
		focus = focus,
		look = nil,
		dist = 4,
		emitter = emitter,
		anchor = anchor,
		place = placeName,
		base = base.Position,
		bellDone = false,
	}
end

local function secretFrom(id: string, model: Model, host: Instance?, dist: number): Find
	local holder = Instance.new("Model")
	holder.Name = id
	model.Parent = holder
	local inspect = marker(model, "Inspect") or marker(model, "Page")
	local sparkle = marker(model, "Sparkle") or inspect
	local box, size = model:GetBoundingBox()
	local focus = if inspect then inspect.WorldPosition else box.Position
	local look = if inspect then inspect.WorldCFrame.LookVector else nil
	local anchor = anchorPart("InspectAnchor", box.Position + Vector3.new(0, size.Y / 2 + 0.8, 0), holder)
	local emitter = sparkEmitter(sparkle or anchor, Color3.fromHex("EAF4FF"), 0.35)
	holder.Parent = ownFolder()
	return {
		id = id,
		kind = "Secret",
		holder = holder,
		host = host,
		key = nil,
		focus = focus,
		look = look,
		dist = dist,
		emitter = emitter,
		anchor = anchor,
		place = nil,
		base = nil,
		bellDone = false,
	}
end

local function buildSnowman(valley: Valley): Find?
	local model = cloneAsset(CFG.Assets.Snowman)
	if model == nil then
		return nil
	end
	model:PivotTo((placeFrame(valley, CFG.Snowman)))
	return secretFrom("SecretSnowman", model, nil, 7)
end

local function calendarPage(model: Model)
	local page = partEnding(model, "_Page_Paper")
	if page == nil then
		return
	end
	local pageMarker = marker(model, "Page")
	local look = if pageMarker then pageMarker.WorldCFrame.LookVector else model:GetPivot().LookVector
	local gui = Instance.new("SurfaceGui")
	gui.Name = "CalendarPage"
	gui.Face = faceToward(page, look)
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 100
	gui.Adornee = page
	local grid = Instance.new("Frame")
	grid.Name = "Grid"
	grid.BackgroundTransparency = 1
	grid.Size = UDim2.fromScale(0.9, 0.62)
	grid.Position = UDim2.fromScale(0.05, 0.08)
	grid.Parent = gui
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromScale(1 / 7, 1 / 6)
	layout.CellPadding = UDim2.fromScale(0, 0)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	local first = math.clamp(CFG.CalendarFirstColumn, 1, 7)
	for blank = 1, first - 1 do
		local empty = Instance.new("Frame")
		empty.BackgroundTransparency = 1
		empty.LayoutOrder = blank
		empty.Parent = grid
	end
	for day = 1, CFG.CalendarDays do
		local cell = Instance.new("TextLabel")
		cell.Name = `Day_{day}`
		cell.LayoutOrder = first - 1 + day
		cell.BackgroundTransparency = 1
		cell.Text = tostring(day)
		cell.FontFace = F.Stamp
		cell.TextScaled = true
		cell.TextColor3 = K.Ink
		cell.Parent = grid
		if day == CFG.CalendarDay then
			local ring = Instance.new("UIStroke")
			ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			ring.Color = K.RedInk
			ring.Thickness = 2.5
			ring.Parent = cell
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = cell
		end
	end
	local note = Instance.new("TextLabel")
	note.Name = "Note"
	note.BackgroundTransparency = 1
	note.Size = UDim2.fromScale(0.9, 0.22)
	note.Position = UDim2.fromScale(0.05, 0.74)
	note.Text = CFG.CalendarNote
	note.FontFace = F.Hand
	note.TextScaled = true
	note.TextColor3 = K.RedInk
	note.Rotation = -4
	note.Parent = gui
	gui.Parent = page
end

local function buildCalendar(valley: Valley): Find?
	local station = valley.station
	local counter = if station then station:FindFirstChild("Counter_Tickets") else nil
	if counter == nil or not counter:IsA("Model") then
		return nil
	end
	local model = cloneAsset(CFG.Assets.Calendar)
	if model == nil then
		return nil
	end
	-- 2026-12-10 : guichet de l'Art (niveau 1) : repère « Calendar » 0,03 stud devant sa paroi +X pleine (posé par l'Art
	-- à 4 studs du sol, regard +X) ; sinon flanc +X de la boîte englobante (greybox).
	local marker = counter:FindFirstChild("Calendar", true)
	if marker and marker:IsA("Attachment") and marker.Parent and marker.Parent.Name == "Markers" then
		local right = flat(marker.WorldCFrame.LookVector)
		right = if right.Magnitude > 1e-3 then right.Unit else Vector3.xAxis
		local at = marker.WorldPosition
		model:PivotTo(CFrame.lookAt(at, at + right))
	else
		local box, size = counter:GetBoundingBox()
		local right = flat(box.RightVector)
		right = if right.Magnitude > 1e-3 then right.Unit else Vector3.xAxis
		local foot = ground(box.Position)
		local at = Vector3.new(box.Position.X, foot.Y + CFG.CalendarHeight, box.Position.Z)
			+ right * (size.X / 2 + 0.03)
		model:PivotTo(CFrame.lookAt(at, at + right))
	end
	calendarPage(model)
	return secretFrom("SecretCalendar", model, counter, 4)
end

local function buildCarving(valley: Valley): Find?
	local lift = heritageLift(valley)
	local pylon = if lift then lift:FindFirstChild("Pylon_1", true) else nil
	if lift == nil or pylon == nil or not (pylon:IsA("Model") or pylon:IsA("BasePart")) then
		return nil
	end
	local model = cloneAsset(CFG.Assets.Carving)
	if model == nil then
		return nil
	end
	local box: CFrame, size: Vector3
	if pylon:IsA("Model") then
		box, size = pylon:GetBoundingBox()
	else
		local part = pylon :: BasePart
		box, size = part.CFrame, part.Size
	end
	local frame = liftFrame(valley)
	local bottom = valley.origin:PointToWorldSpace(Vector3.new(frame.bottom.X, 0, frame.bottom.Y))
	local toward = flat(bottom - box.Position)
	toward = if toward.Magnitude > 1e-3 then toward.Unit else Vector3.new(0, 0, -1)
	local reach = math.abs(box.RightVector:Dot(toward)) * size.X / 2 + math.abs(box.LookVector:Dot(toward)) * size.Z / 2
	local foot = ground(box.Position)
	local at = Vector3.new(box.Position.X, foot.Y + CFG.CarvingHeight, box.Position.Z)
		+ toward * (math.min(reach, 3) + 0.05)
	model:PivotTo(CFrame.lookAt(at, at + toward))
	return secretFrom("SecretCarving", model, pylon, 4)
end

local SECRET_BUILDERS: { [string]: (Valley) -> Find? } = {
	SecretSnowman = buildSnowman,
	SecretCalendar = buildCalendar,
	SecretCarving = buildCarving,
}

local function ownValley(): Valley?
	local index = player:GetAttribute(ATTR.ValleyIndex)
	return if typeof(index) == "number" and index > 0 then valleyOf(index) else nil
end

local function updateFinds(seen: { [string]: true })
	local valley = ownValley()
	if valley == nil or player:GetAttribute(ATTR.DataState) ~= "Loaded" then
		return
	end
	-- Clé : sur la caisse ; au pied de la gare si la réparation l'attend ; reposée si le vrai téléski est apparu.
	local keyId = StartKitRules.KeyId
	-- Clé ramassée : rien n'est reconstruit (la caisse posée pendant la session reste, vide).
	if not isFound(keyId, seen) then
		local pending = player:GetAttribute(ATTR.HeritageBoltPending) == true
		local wanted = if pending then "Fallback" else "Crate"
		local base = placeFrame(valley, if pending then CFG.KeyFallback else CFG.KeyCrate)
		local item = finds[keyId]
		-- Test du 16/12 (Mathis : « il y a pas la clé ») : posée avant que le terrain soit chargé, la caisse restait à la
		-- hauteur de l'origine, enterrée sous la neige ; on compare aussi la hauteur pour la reposer sur le sol.
		local moved = item ~= nil
			and item.base ~= nil
			and (
				flat((item.base :: Vector3) - base.Position).Magnitude > 1.5
				or math.abs((item.base :: Vector3).Y - base.Position.Y) > 0.5
			)
		if item == nil or item.place ~= wanted or moved then
			if closeup == nil or closeup.id ~= keyId then
				dropFind(keyId)
				local made = buildKey(valley, wanted)
				if made then
					finds[keyId] = made
				end
			end
		end
	end
	-- Boucle du début (Features.HandsOnStart, attribut Player « HandsOn ») : le calendrier est accroché au guichet,
	-- là où le joueur tamponne (Play du créateur du 17/12 : « en plein milieu du guichet ») : pas posé tant que la
	-- boucle est active. Interrupteur éteint : inchangé.
	local handsOn = player:GetAttribute("HandsOn") == true
	for id, build in SECRET_BUILDERS do
		if handsOn and id == "SecretCalendar" then
			if finds[id] and (closeup == nil or closeup.id ~= id) then
				dropFind(id)
			end
			continue
		end
		local item = finds[id]
		if item and item.host ~= nil and (item.host :: Instance).Parent == nil then
			dropFind(id) -- guichet ou pylône reconstruit
			item = nil
		end
		if item == nil then
			local ok, made = pcall(build, valley)
			if ok and made then
				finds[id] = made
			elseif not ok then
				warn(`[StartKit] {id} : {made}`)
			end
		end
	end
end

local function markFound(id: string)
	found[id] = os.clock()
	SpotlightController.MarkSeen(id)
end

-- Relance tant que le serveur n'a pas publié la trouvaille.
local function resendFinds(seen: { [string]: true })
	local now = os.clock()
	for id, at in found do
		if seen[id] == nil and now - at > RESEND_SECONDS then
			markFound(id)
		end
	end
end

-- ===== Invite et gros plan =====

local function buildPrompt()
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "MET_InspectPrompt"
	gui.Size = UDim2.fromOffset(176, 46)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 40
	gui.Enabled = false
	gui.ResetOnSpawn = false
	local button = Instance.new("TextButton")
	button.Name = "Inspect"
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = K.Paper
	button.BackgroundTransparency = 0.05
	button.Size = UDim2.fromScale(1, 1)
	button.Parent = gui
	Components.corner(button, 0.25)
	Components.stroke(button, K.Brass, 2)
	local badge = RefonteKit.KeyBadge(button, Enum.KeyCode.ButtonX, "E", {
		Size = UDim2.fromScale(0.72, 0.72),
		Position = UDim2.new(0, 8, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
	})
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, -52, 1, 0)
	label.Position = UDim2.fromOffset(46, 0)
	label.Text = CFG.PromptText
	label.FontFace = F.Hand
	label.TextSize = 24
	label.TextColor3 = K.Ink
	label.Parent = button
	button.Activated:Connect(function()
		local target = promptFor
		if target and closeup == nil then
			StartKitController._Inspect(target)
		end
	end)
	gui.Parent = playerGui
	promptGui = gui
	promptBadge = badge
	badge.set(InputController.GetDevice())
end

local function setPrompt(item: Find?)
	if promptFor == item then
		return
	end
	promptFor = item
	local gui = promptGui
	if gui then
		gui.Adornee = if item then item.anchor else nil
		gui.Enabled = item ~= nil
	end
	InputController.SetContext("Inspect", item ~= nil or closeup ~= nil)
end

local function buildLine()
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "MET_InspectLine"
	gui.DisplayOrder = 12
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.Enabled = false
	local button = Instance.new("TextButton")
	button.Name = "Line"
	button.AutoButtonColor = false
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.fromScale(0.5, 0.8)
	button.Size = UDim2.fromOffset(560, 70)
	button.BackgroundColor3 = K.Paper
	button.BackgroundTransparency = 0.06
	button.FontFace = F.Hand
	button.TextSize = 34
	button.TextColor3 = K.Ink
	button.Text = ""
	button.Parent = gui
	Components.corner(button, 0.2)
	Components.stroke(button, K.Brass, 2)
	local scale = Instance.new("UIScale")
	scale.Parent = button
	button.Activated:Connect(function()
		local current = closeup
		if current then
			current.skip = true
		end
	end)
	gui.Parent = playerGui
	lineGui = gui
	lineLabel = button
end

local function showLine(text: string?)
	local gui, label = lineGui, lineLabel
	if gui == nil or label == nil then
		return
	end
	gui.Enabled = text ~= nil
	if text then
		label.Text = text
		label.TextTransparency = 1
		TweenService:Create(label, TweenInfo.new(0.3), { TextTransparency = 0 }):Play()
	end
end

local function pocketKey(item: Find)
	local key = item.key
	if key == nil then
		return
	end
	item.key = nil
	local start = key:GetPivot()
	if reducedMotion() then
		key:Destroy()
		return
	end
	task.spawn(function()
		local t0 = os.clock()
		local parts: { BasePart } = {}
		for _, part in key:GetDescendants() do
			if part:IsA("BasePart") and part.Transparency < 1 then
				table.insert(parts, part)
			end
		end
		while os.clock() - t0 < 0.4 and key.Parent do
			local a = (os.clock() - t0) / 0.4
			key:PivotTo(start + Vector3.new(0, a * 1.2, 0))
			for _, part in parts do
				part.LocalTransparencyModifier = a
			end
			RunService.Heartbeat:Wait()
		end
		key:Destroy()
	end)
end

function StartKitController._Inspect(item: Find)
	if closeup ~= nil then
		return
	end
	local camera = Workspace.CurrentCamera
	local body = rootPart()
	if camera == nil or body == nil then
		return
	end
	local current = { id = item.id, skip = false }
	closeup = current
	setPrompt(nil)
	InputController.SetContext("Inspect", true)
	local reduced = reducedMotion()
	local focus = item.focus
	local from: Vector3
	local look = item.look
	if look then
		from = focus + look * item.dist + Vector3.new(0, item.dist * 0.15, 0)
	else
		local away = flat(body.Position - focus)
		away = if away.Magnitude > 1e-3 then away.Unit else Vector3.new(0, 0, 1)
		from = focus + away * item.dist + Vector3.new(0, item.dist * 0.6, 0)
	end
	local savedType = camera.CameraType
	local savedFrame = camera.CFrame
	camera.CameraType = Enum.CameraType.Scriptable
	local target = CFrame.lookAt(from, focus)
	if reduced then
		camera.CFrame = target
	else
		TweenService:Create(camera, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
			CFrame = target,
		}):Play()
	end
	showLine((CFG.Lines :: { [string]: string })[item.id])
	if item.kind == "Key" then
		Feedback.PlayTone("Coin", 0.8, 0.72) -- son de métal
		Feedback.PlayPulses({
			{ motor = "Large", intensity = 0.45, ms = 80 },
			{ motor = "Small", intensity = 0.3, ms = 50, gapMs = 60 },
		}, 1)
	else
		Feedback.PlayTone("RevealBell", 0.55, 1.15)
		Feedback.PlayPulses({ { motor = "Small", intensity = 0.35, ms = 60 } }, 1)
	end
	markFound(item.id)
	if item.emitter then
		item.emitter.Enabled = false
	end
	task.spawn(function()
		local start = os.clock()
		local key = item.key
		local spinBase = if key then key:GetPivot() else nil
		while os.clock() - start < CFG.CloseUpSeconds and not current.skip do
			if CinematicController.IsPlaying() then
				break
			end
			if key and spinBase and not reduced and key.Parent then
				key:PivotTo(spinBase * CFrame.Angles(0, (os.clock() - start) * 0.9, 0))
			end
			RunService.Heartbeat:Wait()
		end
		showLine(nil)
		if camera.CameraType == Enum.CameraType.Scriptable and not CinematicController.IsPlaying() then
			if not reduced then
				local back = TweenService:Create(camera, TweenInfo.new(0.35, Enum.EasingStyle.Sine), {
					CFrame = savedFrame,
				})
				back:Play()
				back.Completed:Wait()
			end
			camera.CameraType = if savedType == Enum.CameraType.Scriptable then Enum.CameraType.Custom else savedType
		end
		if item.kind == "Key" then
			pocketKey(item)
			Feedback.PlayTone("Tick", 0.4, 1.3)
		end
		closeup = nil
		InputController.SetContext("Inspect", false)
		-- 15/12 : clé trouvée pendant que le téléski attend sa réparation -> la réparation part tout de suite.
		if item.kind == "Key" then
			HeritageBoltController.RepairFromKey()
		end
	end)
end

-- Fondu au noir plein écran du coup d'œil en Réduire les mouvements (créé à la 1re demande).
local function fadeFrame(): Frame?
	local frame = glanceFade
	if frame and frame.Parent then
		return frame
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return nil
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "MET_GlanceFade"
	gui.DisplayOrder = 11 -- sous la ligne d'inspection (12) : le texte reste lisible
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	local made = Instance.new("Frame")
	made.Name = "Fade"
	made.Size = UDim2.fromScale(1, 1)
	made.BackgroundColor3 = Color3.new(0, 0, 0)
	made.BackgroundTransparency = 1
	made.BorderSizePixel = 0
	made.Parent = gui
	gui.Parent = playerGui
	glanceFade = made
	return made
end

local function fadeTo(transparency: number, seconds: number)
	local frame = fadeFrame()
	if frame == nil then
		return
	end
	local tween = TweenService:Create(frame, TweenInfo.new(seconds), { BackgroundTransparency = transparency })
	tween:Play()
	tween.Completed:Wait()
end

-- Coup d'œil caméra au haut de la piste pendant que la bâche glisse (décision du Studio Director, 2026-12-10) : le
-- même mécanisme que le gros plan d'inspection (créneau `closeup`, contexte Inspect : Carré / E ou toucher la ligne le
-- passe), caméra seule (le personnage reste jouable), minutage StartKitRules.GlanceTimeline. Réduire les mouvements :
-- plan fixe, coupes sous un fondu au noir. Rien pendant une cinématique, un autre gros plan ou un geste du boulon.
tarpGlance = function(sign: Model)
	local camera = Workspace.CurrentCamera
	if
		camera == nil
		or closeup ~= nil
		or CinematicController.IsPlaying()
		or not CinematicController.IsArrivalDone()
		or not HeritageBoltController.IsFree()
	then
		return
	end
	local pivot = sign:GetPivot()
	local downhill = flat(-pivot.LookVector) -- le panneau regarde l'amont : la caméra se pose côté aval
	downhill = if downhill.Magnitude > 1e-3 then downhill.Unit else Vector3.new(0, 0, 1)
	local aim = pivot.Position + Vector3.new(0, CFG.GlanceAim, 0)
	local from = pivot.Position + downhill * CFG.GlanceDistance + Vector3.new(0, CFG.GlanceHeight, 0)
	local target = CFrame.lookAt(from, aim)
	local reduced = reducedMotion()
	local plan = StartKitRules.GlanceTimeline(reduced, CFG.TarpHoldSeconds, CFG.TarpSlideSeconds)
	local current = { id = "TarpGlance", skip = false }
	closeup = current
	setPrompt(nil)
	InputController.SetContext("Inspect", true)
	local savedType = camera.CameraType
	local savedFrame = camera.CFrame
	task.spawn(function()
		local t0 = os.clock()
		local function waitUntil(at: number)
			while os.clock() - t0 < at and not current.skip and not CinematicController.IsPlaying() do
				RunService.Heartbeat:Wait()
			end
		end
		if plan.reduced then
			fadeTo(0, plan.fade)
		end
		camera.CameraType = Enum.CameraType.Scriptable
		local goIn: Tween? = nil
		if plan.reduced then
			camera.CFrame = target
			fadeTo(1, plan.fade)
		else
			goIn = TweenService:Create(
				camera,
				TweenInfo.new(plan.goIn, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
				{ CFrame = target }
			);
			(goIn :: Tween):Play()
		end
		-- DEC-190 (16/12) : plus de « La piste se réveille ! » au 1er achat : ça se voit (une info par achat).
		waitUntil(plan.backAt)
		if goIn then
			goIn:Cancel() -- passé pendant l'aller : la caméra ne continue pas vers le panneau
		end
		showLine(nil)
		if camera.CameraType == Enum.CameraType.Scriptable and not CinematicController.IsPlaying() then
			if plan.reduced then
				fadeTo(0, plan.fade)
				camera.CFrame = savedFrame
			elseif not current.skip then
				local back = TweenService:Create(camera, TweenInfo.new(plan.back, Enum.EasingStyle.Sine), {
					CFrame = savedFrame,
				})
				back:Play()
				back.Completed:Wait()
			end
			camera.CameraType = if savedType == Enum.CameraType.Scriptable then Enum.CameraType.Custom else savedType
			if plan.reduced then
				fadeTo(1, plan.fade)
			end
		end
		local frame = glanceFade
		if frame then
			frame.BackgroundTransparency = 1
		end
		closeup = nil
		InputController.SetContext("Inspect", false)
	end)
end

-- Trouvaille la plus proche à portée d'inspection (nil : aucune invite).
local function pickPrompt(seen: { [string]: true }): Find?
	if closeup ~= nil or not CinematicController.IsArrivalDone() or not HeritageBoltController.IsFree() then
		return nil
	end
	if InputController.IsContextEnabled("Interact") or InputController.IsContextEnabled("Heritage") then
		return nil
	end
	local body = rootPart()
	if body == nil then
		return nil
	end
	local best: Find? = nil
	local bestDistance = math.huge
	for id, item in finds do
		if not isFound(id, seen) and (id ~= StartKitRules.KeyId or item.key ~= nil) then
			local distance = (body.Position - item.focus).Magnitude
			if StartKitRules.CanInspect(distance) and distance < bestDistance then
				best, bestDistance = item, distance
			end
		end
	end
	return best
end

-- DEC-158 : les signaux des trouvailles attendent 3:00 après l'arrivée, puis leur tour dans la file des nouveautés.
local function secretsSignaled(seen: { [string]: true }): boolean
	if secretsGranted then
		return true
	end
	if arrivedAt == nil then
		if not CinematicController.IsArrivalDone() then
			return false
		end
		arrivedAt = os.clock()
		returning = seen.Heritage ~= nil
	end
	if not returning and os.clock() - (arrivedAt :: number) < SECRETS_AFTER then
		return false
	end
	local left = false
	for id in finds do
		if not isFound(id, seen) then
			left = true
			break
		end
	end
	if not left then
		return false
	end
	local ok, granted = pcall(NoveltyQueue.Ask, "StartKitSecrets")
	secretsGranted = not ok or granted == true
	return secretsGranted
end

-- Scintillements, clochette, reflet de la clé (à chaque tour de POLL).
local function updateShimmer(seen: { [string]: true })
	local body = rootPart()
	local signaled = secretsSignaled(seen)
	local level = if signaled then visualLevel() else "Off"
	local now = os.clock()
	local shine = now - lastShine >= SHINE_PERIOD
	if shine then
		lastShine = now
	end
	for id, item in finds do
		local done = isFound(id, seen)
		local distance = if body then (body.Position - item.focus).Magnitude else math.huge
		local emitter = item.emitter
		if item.kind == "Key" then
			if emitter and shine and not done and level ~= "Off" and distance <= SHINE_RANGE then
				emitter:Emit(if level == "Reduced" then 2 else 4)
			end
		else
			local near = StartKitRules.CanSparkle(distance)
			if emitter then
				emitter.Rate = if near
						and not done
						and level ~= "Off"
					then (if level == "Reduced" then 0.8 else 1.6)
					else 0
			end
			if near and not done and not item.bellDone and signaled then
				item.bellDone = true
				Feedback.PlayTone("RevealBell", 0.12, 1.45) -- clochette lointaine
			elseif distance > BELL_RESET then
				item.bellDone = false
			end
		end
	end
end

-- ===== Oiseau guide =====

local function buildBird(): Bird?
	local model = cloneAsset(CFG.Assets.Bird)
	if model == nil then
		return nil
	end
	model.Name = "GuideBird"
	-- Play du 2026-12-10 : pivot de l'asset resté à l'origine du monde -> posé au pied de l'oiseau (bas de la boîte),
	-- pour que GetPivot (distances, caméra, autres lecteurs) dise où il est. Gardé à jour à chaque image (renderBird).
	local box, size = model:GetBoundingBox()
	if StartKitRules.PivotNeedsFix(model:GetPivot().Position, box.Position, size) then
		model.WorldPivot = CFrame.new(box.Position - Vector3.new(0, size.Y / 2, 0))
	end
	local pivot = model:GetPivot()
	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	local wingL: number?, wingR: number? = nil, nil
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.CastShadow = item.Transparency < 1
			table.insert(parts, item)
			table.insert(offsets, pivot:ToObjectSpace(item.CFrame))
			if string.sub(item.Name, -#"_WingL_Plumage") == "_WingL_Plumage" then
				wingL = #parts
			elseif string.sub(item.Name, -#"_WingR_Plumage") == "_WingR_Plumage" then
				wingR = #parts
			end
		end
	end
	local left, right = marker(model, "WingL"), marker(model, "WingR")
	local shoulderL =
		CFrame.new(if left then pivot:PointToObjectSpace(left.WorldPosition) else Vector3.new(-0.3, 1.25, -0.06))
	local shoulderR =
		CFrame.new(if right then pivot:PointToObjectSpace(right.WorldPosition) else Vector3.new(0.3, 1.25, -0.06))
	model.Parent = kitRoot()
	return {
		model = model,
		parts = parts,
		offsets = offsets,
		wingL = wingL,
		wingR = wingR,
		shoulderL = shoulderL,
		shoulderR = shoulderR,
		pos = Vector3.zero,
		yaw = 0,
		dest = nil,
		flight = nil,
		turn = nil,
		nextIdle = 0,
		flutterUntil = 0,
		shown = true,
	}
end

-- angle : battement (Z) ; fold : ailes repliées (Y). Aile droite : signes opposés.
local function renderBird(b: Bird, pivot: CFrame, angle: number, fold: boolean)
	local cframes = table.create(#b.parts) :: { CFrame }
	for index, offset in b.offsets do
		local local3 = offset
		if index == b.wingL or index == b.wingR then
			local left = index == b.wingL
			local shoulder = if left then b.shoulderL else b.shoulderR
			local sign = if left then 1 else -1
			local turn = if fold
				then CFrame.Angles(0, sign * StartKitRules.FoldAngle, 0)
				else CFrame.Angles(0, 0, sign * angle)
			local3 = shoulder * turn * shoulder:Inverse() * offset
		end
		cframes[index] = pivot * local3
	end
	Workspace:BulkMoveTo(b.parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	if b.model.PrimaryPart == nil then
		b.model.WorldPivot = pivot -- BulkMoveTo ne déplace pas le pivot d'un modèle sans PrimaryPart
	end
end

local function yawToward(from: Vector3, to: Vector3, fallback: number): number
	local d = flat(to - from)
	if d.Magnitude < 1e-3 then
		return fallback
	end
	return math.atan2(-d.X, -d.Z) -- un modèle regarde -Z à 0
end

-- Perchoir voulu : la clé qui attend, sinon la plaque de chantier, sinon le haut de l'enseigne.
local function birdTarget(seen: { [string]: true }): Vector3?
	local valley = ownValley()
	if valley == nil then
		return nil
	end
	local keyItem = finds[StartKitRules.KeyId]
	local visible = player:GetAttribute(ATTR.PadsVisible)
	local work = if typeof(visible) == "string" then (string.split(visible, ",")[1] or "") else ""
	local phase = player:GetAttribute(ATTR.Phase)
	if keyItem and keyItem.key and not isFound(StartKitRules.KeyId, seen) then
		local body = rootPart()
		local close = body ~= nil and (body.Position - keyItem.focus).Magnitude < 30
		if work == "OpenTBar" or player:GetAttribute(ATTR.HeritageBoltPending) == true or close then
			local _, size = (keyItem.key :: Model):GetBoundingBox()
			return keyItem.focus + Vector3.new(0.6, size.Y / 2, 0)
		end
	end
	if phase == "Awakening" and work ~= "" and valley.station then
		local pad = (valley.station :: Instance):FindFirstChild(`Pad_{work}`)
		if pad and (pad:IsA("Model") or pad:IsA("BasePart")) then
			local pivot = if pad:IsA("Model") then pad:GetPivot() else (pad :: BasePart).CFrame
			return ground((pivot * CFrame.new(CFG.BirdPerchOffset)).Position)
		end
	end
	local kit = wakes[valley.index]
	local sign = if kit then kit.sign else nil
	if sign then
		local box, size = sign:GetBoundingBox()
		return box.Position + Vector3.new(0, size.Y / 2, 0)
	end
	return nil
end

local function birdPerchYaw(at: Vector3, fallback: number): number
	local body = rootPart()
	return if body then yawToward(at, body.Position, fallback) else fallback
end

local function steerBird(b: Bird, target: Vector3?)
	if target == nil then
		return
	end
	local dest = b.dest
	if dest and (dest - target).Magnitude < 2 then
		return
	end
	b.dest = target
	if dest == nil then
		-- 1re apparition : posé directement
		b.pos = target
		b.yaw = birdPerchYaw(target, 0)
		return
	end
	local now = os.clock()
	local flight = b.flight
	local from = b.pos
	if flight then
		local a = math.clamp((now - flight.t0) / flight.dur, 0, 1)
		local u = a * a * (3 - 2 * a)
		from = (1 - u) ^ 2 * flight.from + 2 * (1 - u) * u * flight.peak + u ^ 2 * flight.to
	end
	local reduced = reducedMotion()
	local distance = (target - from).Magnitude
	local mid = (from + target) / 2
	local top = math.max(from.Y, target.Y) + CFG.BirdArc
	b.flight = {
		from = from,
		to = target,
		peak = Vector3.new(mid.X, top + (top - mid.Y) * 0.5, mid.Z),
		t0 = now,
		dur = StartKitRules.FlightSeconds(distance, reduced),
		endYaw = birdPerchYaw(target, b.yaw),
	}
	b.turn = nil
	local body = rootPart()
	if body and (body.Position - from).Magnitude < 60 then
		Feedback.PlayTone("Tick", 0.14, 1.9) -- envol : petit froissement d'ailes
	end
end

local function stepBird(b: Bird, now: number)
	local visible = not CinematicController.IsPlaying() and b.dest ~= nil
	if visible ~= b.shown then
		b.shown = visible
		b.model.Parent = if visible then kitRoot() else nil
	end
	if not visible then
		return
	end
	local camera = Workspace.CurrentCamera
	if camera and (camera.CFrame.Position - b.pos).Magnitude > CFG.BirdWakeRadius and b.flight == nil then
		return
	end
	local reduced = reducedMotion()
	local flight = b.flight
	if flight then
		local a = math.clamp((now - flight.t0) / flight.dur, 0, 1)
		local u = a * a * (3 - 2 * a)
		local p0, p1, c = flight.from, flight.to, flight.peak
		local pos = (1 - u) ^ 2 * p0 + 2 * (1 - u) * u * c + u ^ 2 * p1
		local tangent = 2 * (1 - u) * (c - p0) + 2 * u * (p1 - c)
		local yaw = yawToward(Vector3.zero, tangent, b.yaw)
		local pitch = if tangent.Magnitude > 1e-3 then math.clamp(math.asin(tangent.Unit.Y), -0.5, 0.5) else 0
		b.pos = pos
		b.yaw = yaw
		local flap = not reduced and (a < 0.3 or a > 0.82)
		local angle = if flap then StartKitRules.WingAngle(now - flight.t0, false) else 0
		renderBird(b, CFrame.new(pos) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0), angle, false)
		if a >= 1 then
			b.flight = nil
			b.pos = flight.to
			b.turn = { from = yaw, to = flight.endYaw, t0 = now }
			b.nextIdle = now + 4 + math.random() * 4
		end
		return
	end
	-- Posé : se tourne vers l'arrivée, petit geste de temps en temps (pas avec « Réduire les mouvements »).
	local turn = b.turn
	if turn then
		local a = math.clamp((now - turn.t0) / 0.3, 0, 1)
		local delta = (turn.to - turn.from + math.pi) % (2 * math.pi) - math.pi
		b.yaw = turn.from + delta * (if reduced then 1 else a)
		if a >= 1 or reduced then
			b.turn = nil
		end
	elseif not reduced and now >= b.nextIdle then
		b.nextIdle = now + 4 + math.random() * 5
		if math.random() < 0.35 then
			b.flutterUntil = now + 0.35
		else
			b.turn = { from = b.yaw, to = birdPerchYaw(b.pos, b.yaw) + (math.random() - 0.5) * 0.8, t0 = now }
		end
	end
	local flutter = not reduced and now < b.flutterUntil
	renderBird(
		b,
		CFrame.new(b.pos) * CFrame.Angles(0, b.yaw, 0),
		if flutter then StartKitRules.WingAngle(now, false) * 0.6 else 0,
		not flutter
	)
end

-- ===== Boucle =====

local function poll()
	updateWakes()
	local seen = seenSet()
	updateFinds(seen)
	resendFinds(seen)
	-- Repli : réparation finie sans la clé -> comptée trouvée (la cinématique la montre dans la main du joueur).
	local pending = player:GetAttribute(ATTR.HeritageBoltPending) == true
	-- Nouvelle boucle du début (Features.HandsOnStart éteint par défaut ; décision du créateur du 17/12 : la clé saute
	-- dans la main à la fin de la cinématique d'ouverture) : boucle active (attribut Player « HandsOn »), la clé posée
	-- est comptée trouvée tout de suite, par le MÊME chemin que l'inspection (markFound), sans passer par l'inspection ;
	-- le grand bouton du boulon n'attend donc plus (SetKeyGate rend nil). La clé en main est montrée par
	-- Controllers/HandsOnRepairController.
	if pending and player:GetAttribute("HandsOn") == true and not isFound(StartKitRules.KeyId, seen) then
		markFound(StartKitRules.KeyId)
		local item = finds[StartKitRules.KeyId]
		if item then
			pocketKey(item)
		end
	end
	if lastPending and not pending and not isFound(StartKitRules.KeyId, seen) then
		markFound(StartKitRules.KeyId)
		local item = finds[StartKitRules.KeyId]
		if item then
			pocketKey(item)
		end
	end
	lastPending = pending
	updateShimmer(seen)
	setPrompt(pickPrompt(seen))
	if promptBadge then
		promptBadge.set(InputController.GetDevice())
	end
	-- DEC-157 : chocard retiré du nouveau début (relu à chaque tour : la dérogation Studio peut changer en cours de Play).
	if not StartKitRules.GuideBirdShown(NewStartLayout.IsOn()) then
		local old = bird
		if old then
			bird = nil
			old.model:Destroy()
		end
	elseif bird == nil and ownValley() ~= nil then
		bird = buildBird()
	end
	local b = bird
	if b then
		steerBird(b, birdTarget(seen))
	end
end

-- ===== API =====

function StartKitController.IsInspecting(): boolean
	return closeup ~= nil
end

-- ===== Cycle de vie =====

function StartKitController.Init() end

function StartKitController.Start()
	buildPrompt()
	buildLine()
	-- 15/12 : le grand bouton de réparation attend que la clé de Steve (posée, pas encore trouvée) soit inspectée.
	HeritageBoltController.SetKeyGate(function(): Vector3?
		local item = finds[StartKitRules.KeyId]
		if item == nil then
			return nil
		end
		local inspecting = closeup ~= nil and closeup.id == StartKitRules.KeyId
		return if inspecting or not isFound(StartKitRules.KeyId, seenSet()) then item.focus else nil
	end)
	local action = InputController.GetAction("Inspect")
	if action then
		action.Pressed:Connect(function()
			local current = closeup
			if current then
				current.skip = true
			elseif promptFor then
				StartKitController._Inspect(promptFor :: Find)
			end
		end)
	else
		warn("[StartKit] Action Inspect absente (Config/InputActions)")
	end
	InputController.DeviceChanged:Connect(function(device)
		if promptBadge then
			promptBadge.set(device)
		end
	end)
	RunService.Heartbeat:Connect(function()
		local b = bird
		if b then
			stepBird(b, os.clock())
		end
	end)
	task.spawn(function()
		while true do
			local ok, err = pcall(poll)
			if not ok then
				warn(`[StartKit] {err}`)
			end
			task.wait(POLL)
		end
	end)
end

return StartKitController
