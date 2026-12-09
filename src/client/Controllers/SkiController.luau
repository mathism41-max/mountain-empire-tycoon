--!strict
-- SkiController : skis d'Émile côté client : glisse (pente qui accélère, virages, freinage), chaussage et déchaussage automatiques selon le sol, skis à l'épaule en montée raide, et scène du don au chapitre 2 (skis plantés, invite « Chausser ») (DEC-089 point 3, DEC-090). Propriétaire : lead-luau-developer.
--
-- Référence : docs/design/ECONOMIE_BOUTIQUE_V2.md §8 ; docs/narrative/SCENE_CH02_SKIS_D_EMILE.md §3 à §5 ;
-- docs/TechnicalArchitecture.md §8 (skis). Règles pures : Utilities/SkiRules ; sol : Utilities/SkiProbe.
-- - Le client n'écrit JAMAIS WalkSpeed et n'envoie aucune vitesse : il envoie l'INTENTION SkisWear("Foot" | "Skis" |
--   "Carry") (seulement les changements, au plus toutes les Config/Movement.Skis.WearSendInterval s). Sur skis, le
--   SERVEUR pose WalkSpeed = plafond du sol (70 / 80 / 55 / 36) ; la glisse (SkiRules.Step) choisit une vitesse SOUS ce
--   plafond et la donne à Humanoid:Move par l'amplitude du vecteur (SkiRules.MoveScale : 0..1), jamais au-delà.
-- - Humanoid:Move est rappelé à chaque image APRÈS les contrôles du personnage (BindToRenderStep, priorité
--   Character + 1) : sur skis, la direction est la GLISSE (virage borné, élan gardé stick relâché), pas le stick brut.
--   Ailleurs (à pied, à l'épaule, menus, construction, dameuse, assis, cinématique) : rien n'est réécrit, le
--   personnage se déplace comme avant (marche 20, course 32, ×2 du début gardé hors neige, DEC-090).
-- - Intention (un seul chemin) : Humanoid.MoveDirection lue au début de notre pas, donc après l'écriture des contrôles
--   du personnage de cette image (ControlModule du PlayerModule s'il existe, contrôles du moteur sinon : le place de
--   Play n'a pas de PlayerModule dans PlayerScripts) ; déjà en monde et relative à la caméra ; stick analogique,
--   joystick tactile et clavier. Aucun require du PlayerModule. Écho de notre propre écriture reconnu
--   (SkiRules.ReadIntent / WriteVector) : si les contrôles se taisent, la glisse se relâche au lieu de s'entretenir.
-- - Mode (SkiRules.NextMode) : sur la neige (rayon SkiProbe : piste, Snow ou Glacier) après SnowEnterSeconds -> skis ;
--   hors neige après SnowLeaveSeconds -> à pied ; montée plus raide que CarryGradeOn, lent -> à l'épaule. En l'air :
--   ni changement de sol ni accélération de pente.
-- - Scène du don (Remote SkisGift, réussite EN JEU de la mission 2.3 ; MET_Debug "Skis") : dès que le joueur est sur la
--   neige, à pied et hors cinématique, les skis sont plantés à Config/Movement.Skis.PlantedDistanceMeters devant lui
--   (objet LOCAL `Ch02_Skis`, SkiModels.Planted). Tant qu'ils sont plantés, pas de chaussage automatique. Invite
--   « Chausser » à PromptReachMeters : action Interact (Carré / E, contexte Interact activé par UiController) ou
--   bouton tactile (repli provisoire ci-dessous, ou interface de l'ui-ux). Chausser : petit saut, skis aux pieds,
--   signal Worn. Ignorée : après PromptSeconds s ou à PromptLeaveMeters m, les skis disparaissent (signal
--   PromptExpired) et se chausseront tout seuls. La mission est réussie dans tous les cas (le serveur a déjà donné).
-- - Repli provisoire d'invite (tant que l'ui-ux n'a pas branché la sienne par SetExternalPrompt(true)) : BillboardGui
--   sur les skis plantés, bouton « [touche] Chausser les skis » (toucher ou clic -> Wear).
--
-- API (contrat pour l'ui-ux, UI/Strings : Story.Ch02.Skis.*) :
--   SkiController.IsOwned(): boolean                 -- attribut SkisOwned (serveur)
--   SkiController.GetMode(): SkiMode                 -- mode local ("Foot" | "Skis" | "Carry")
--   SkiController.GetSpeed(): number                 -- vitesse de glisse (studs/s), 0 hors skis
--   SkiController.HasPrompt(): boolean               -- invite « Chausser » proposée maintenant
--   SkiController.GetPromptAdornee(): BasePart?      -- pièce des skis plantés (ancrage de l'invite de l'ui-ux)
--   SkiController.Wear(): boolean                    -- chausse les skis plantés (Interact, bouton tactile)
--   SkiController.SetExternalPrompt(on: boolean)     -- l'ui-ux affiche sa propre invite : repli masqué
--   SkiController.GiftStarted : Signal<()>           -- don reçu en jeu (« Tu as reçu les skis d'Émile ! », boîtes A et B)
--   SkiController.GiftWaiting : Signal<()>           -- don reçu hors de la neige (« Tes skis t'attendent… »)
--   SkiController.PromptChanged : Signal<(boolean)>  -- invite proposée / retirée
--   SkiController.Worn : Signal<()>                  -- 1er chaussage (sons « clac, clac », vibration, boîte C, aide)
--   SkiController.PromptExpired : Signal<()>         -- invite ignorée (« Tes skis se chausseront tout seuls… »)
--   SkiController.ModeChanged : Signal<(SkiMode)>

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local ClientContract = require(Types:WaitForChild("ClientContract"))
local Movement = require(Config:WaitForChild("Movement"))
local MovementRules = require(Utilities:WaitForChild("MovementRules"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Signal = require(Utilities:WaitForChild("Signal"))
local SkiModels = require(Utilities:WaitForChild("SkiModels"))
local SkiProbe = require(Utilities:WaitForChild("SkiProbe"))
local SkiRules = require(Utilities:WaitForChild("SkiRules"))
local World = require(Config:WaitForChild("World"))

local BuildController = require(script.Parent:WaitForChild("BuildController"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local GroomerController = require(script.Parent:WaitForChild("GroomerController"))
local GuidedBuildController = require(script.Parent:WaitForChild("GuidedBuildController"))
local InputController = require(script.Parent:WaitForChild("InputController"))

type SkiMode = SkiRules.SkiMode

local SKIS = Movement.Skis
local ATTR = ClientContract.PlayerAttributes
local RENDER_STEP_NAME = "MET_Skis"
local DIAGNOSTIC_FRAMES = 30 -- images consécutives avant un avertissement de diagnostic (une seule fois)
local PROMPT_REACH = World.MetersToStuds(SKIS.PromptReachMeters)
local PROMPT_LEAVE = World.MetersToStuds(SKIS.PromptLeaveMeters)
local PLANTED_DISTANCE = World.MetersToStuds(SKIS.PlantedDistanceMeters)
local FALLBACK_PROMPT = "Chausser les skis" -- repli ; texte final : UI/Strings Story.Ch02.Skis.Prompt (ui-ux)

local player = Players.LocalPlayer

local SkiController = {}

SkiController.GiftStarted = Signal.new() :: Signal.Signal<()>
SkiController.GiftWaiting = Signal.new() :: Signal.Signal<()>
SkiController.PromptChanged = Signal.new() :: Signal.Signal<boolean>
SkiController.Worn = Signal.new() :: Signal.Signal<()>
SkiController.PromptExpired = Signal.new() :: Signal.Signal<()>
SkiController.ModeChanged = Signal.new() :: Signal.Signal<SkiMode>

local mode: SkiMode = "Foot"
local sentMode: SkiMode = "Foot"
local lastSentAt = -math.huge
local glide: SkiRules.GlideState = { speed = 0, headingX = 0, headingZ = -1 }
local snowSeconds = 0
local offSnowSeconds = 0
local lastCap = SKIS.FlatSpeed
local giftPending = false -- don reçu, skis pas encore plantés (hors neige)
local planted: Model? = nil
local plantedAt = 0
local prompt = false
local externalPrompt = false
local fallbackGui: BillboardGui? = nil
local lastWarnAt = -math.huge
local intent: SkiRules.IntentState = SkiRules.NewIntent()
-- Diagnostics Play (hypothèses du moteur) : Humanoid:Move met MoveDirection à jour dans l'image, et respecte
-- l'amplitude du vecteur (déplacement analogique).
local syncMisses = 0
local syncWarned = false
local analogMisses = 0
local analogWarned = false
local echoWarned = false

-- Intention du joueur en monde horizontal (amplitude 0..1), écho de la glisse écarté.
local function readIntent(humanoid: Humanoid, dt: number): Vector3
	local direction = humanoid.MoveDirection
	local x, z, nextIntent = SkiRules.ReadIntent(intent, direction.X, direction.Z, dt)
	if not echoWarned and nextIntent.echoSeconds >= SkiRules.EchoSeconds then
		echoWarned = true
		warn("[Skis] Humanoid.MoveDirection ne bouge plus (contrôles du personnage muets) : glisse relâchée")
	end
	intent = nextIntent
	return Vector3.new(x, 0, z)
end

-- Écrit la glisse (direction, amplitude 0..1) et vérifie les hypothèses du moteur sur MoveDirection.
local function writeGlide(humanoid: Humanoid, scale: number)
	local x, z, nextIntent = SkiRules.WriteVector(intent, glide.headingX, glide.headingZ, scale)
	intent = nextIntent
	humanoid:Move(Vector3.new(x, 0, z), false)
	if x == 0 and z == 0 then
		return
	end
	local after = humanoid.MoveDirection
	local synced = SkiRules.SameDirection(after.X, after.Z, x, z)
	if not syncWarned then
		syncMisses = if synced then 0 else syncMisses + 1
		if syncMisses >= DIAGNOSTIC_FRAMES then
			syncWarned = true
			warn("[Skis] Humanoid:Move ne met pas MoveDirection à jour dans l'image : intention des skis peu fiable")
		end
	end
	if synced and not analogWarned and scale > 0.05 and scale < 0.6 then
		analogMisses = if after.Magnitude > 0.95 then analogMisses + 1 else 0
		if analogMisses >= DIAGNOSTIC_FRAMES then
			analogWarned = true
			warn(
				"[Skis] Humanoid:Move ignore l'amplitude du vecteur : la glisse va au plafond du serveur (à corriger)"
			)
		end
	end
end

local function contextOf(humanoid: Humanoid): MovementRules.MoveContext
	return MovementRules.ClientContext({
		alive = humanoid.Health > 0,
		cinematic = CinematicController.IsPlaying(),
		groomer = GroomerController.IsDriving(),
		seated = humanoid.Sit,
		building = BuildController.IsBuilding(),
		tray = GuidedBuildController.IsOpen(),
		paused = BuildController.IsPaused(),
	})
end

local function isOwned(): boolean
	return player:GetAttribute(ATTR.SkisOwned) == true
end

local function setMode(newMode: SkiMode)
	if newMode == mode then
		return
	end
	mode = newMode
	if newMode ~= "Skis" then
		glide = { speed = 0, headingX = glide.headingX, headingZ = glide.headingZ }
		intent = SkiRules.ClearWritten(intent)
	end
	SkiController.ModeChanged:Fire(newMode)
end

local function sendMode(now: number)
	if SkiRules.ShouldSend(mode, sentMode, lastSentAt, now) then
		sentMode = mode
		lastSentAt = now
		Net.FireServer(Network.Names.SkisWear, mode)
	end
end

-- ===== Scène du don : skis plantés et invite =====

local function setPrompt(on: boolean)
	if prompt == on then
		return
	end
	prompt = on
	local gui = fallbackGui
	if gui then
		gui.Enabled = on and not externalPrompt
	end
	SkiController.PromptChanged:Fire(on)
end

local function promptAdornee(): BasePart?
	local model = planted
	if model == nil then
		return nil
	end
	return model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
end

local function removePlanted()
	setPrompt(false)
	if fallbackGui then
		fallbackGui:Destroy()
		fallbackGui = nil
	end
	if planted then
		planted:Destroy()
		planted = nil
	end
end

-- Repli provisoire de l'invite (BillboardGui dans PlayerGui : le bouton reçoit le toucher et le clic).
local function buildFallbackPrompt(adornee: BasePart)
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "MET_SkisPrompt"
	gui.Adornee = adornee
	gui.Size = UDim2.fromOffset(220, 44)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0)
	gui.AlwaysOnTop = true
	gui.ResetOnSpawn = false
	gui.Enabled = false
	local button = Instance.new("TextButton")
	button.Size = UDim2.fromScale(1, 1)
	button.BackgroundColor3 = Color3.fromRGB(245, 238, 222)
	button.BackgroundTransparency = 0.1
	button.TextColor3 = Color3.fromRGB(40, 34, 28)
	button.Font = Enum.Font.GothamBold
	button.TextScaled = true
	local device = InputController.GetDevice()
	local key = if device == "Touch" then nil else InputController.GetLabel("Interact", device)
	button.Text = if key and key ~= "?" then `[{key}] {FALLBACK_PROMPT}` else FALLBACK_PROMPT
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = button
	button.Activated:Connect(function()
		SkiController.Wear()
	end)
	button.Parent = gui
	gui.Parent = playerGui
	fallbackGui = gui
end

-- Plante les skis devant le joueur, sur le sol (rayon depuis le haut). Faux si aucun sol trouvé.
local function plant(root: BasePart, character: Model): boolean
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = if look.Magnitude > 1e-3 then look.Unit else Vector3.new(0, 0, -1)
	local spot = root.Position + look * PLANTED_DISTANCE
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	local result = Workspace:Raycast(spot + Vector3.new(0, 6, 0), Vector3.new(0, -20, 0), params)
	if result == nil then
		return false
	end
	local model = SkiModels.Planted(result.Position, -look, ReplicatedStorage)
	model.Parent = Workspace
	planted = model
	plantedAt = os.clock()
	local adornee = promptAdornee()
	if adornee then
		buildFallbackPrompt(adornee)
	end
	return true
end

local function onGift()
	removePlanted()
	giftPending = true
	SkiController.GiftStarted:Fire()
end

-- Avancement de la scène : plantation quand c'est possible, invite à portée, abandon après le délai ou la distance.
local function stepGift(root: BasePart, character: Model, onFoot: boolean, onSnow: boolean)
	if giftPending and planted == nil then
		if onFoot and onSnow and not CinematicController.IsPlaying() then
			if plant(root, character) then
				giftPending = false
			end
		end
		return
	end
	local adornee = promptAdornee()
	if adornee == nil then
		return
	end
	local distance = (adornee.Position - root.Position).Magnitude
	if os.clock() - plantedAt >= SKIS.PromptSeconds or distance >= PROMPT_LEAVE then
		removePlanted()
		SkiController.PromptExpired:Fire()
		return
	end
	setPrompt(onFoot and distance <= PROMPT_REACH and not CinematicController.IsPlaying())
end

-- ===== Glisse =====

local function step(dt: number)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if character == nil or humanoid == nil or root == nil or not root:IsA("BasePart") then
		setMode("Foot")
		return
	end
	local now = os.clock()
	local owned = isOwned()
	if not owned then
		-- Sans skis : aucun rayon, aucune réécriture du déplacement.
		setMode("Foot")
		sendMode(now)
		return
	end
	local onFoot = contextOf(humanoid) == "OnFoot"
	local exclude: { Instance } = { character }
	if planted then
		table.insert(exclude, planted)
	end
	local probe = SkiProbe.Read(root, humanoid, exclude)
	local grounded = probe.normal ~= nil
	local surface = SkiRules.Surface(probe.hit)
	if grounded then
		if surface.snow then
			snowSeconds += dt
			offSnowSeconds = 0
		else
			offSnowSeconds += dt
			snowSeconds = 0
		end
		lastCap = SkiRules.MaxSpeed(surface)
	end

	if giftPending or planted then
		stepGift(root, character, onFoot, grounded and surface.snow)
	end

	local move = readIntent(humanoid, dt)
	local moving = move.Magnitude > Movement.MoveDeadzone
	local dirX, dirZ = glide.headingX, glide.headingZ
	if moving then
		dirX, dirZ = move.X, move.Z
	end
	local previous = mode
	local nextMode: SkiMode = SkiRules.NextMode(mode, {
		owned = owned,
		onFoot = onFoot,
		held = planted ~= nil or giftPending,
		snowSeconds = snowSeconds,
		offSnowSeconds = offSnowSeconds,
		grade = SkiRules.GradeAlong(probe.normal, dirX, dirZ),
		moving = moving,
		speed = glide.speed,
	})
	if nextMode == "Skis" and previous ~= "Skis" then
		-- On chausse en marchant : l'élan est gardé (vitesse horizontale actuelle), direction du regard sinon.
		local velocity = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		local heading = if velocity.Magnitude > 1 then velocity.Unit else root.CFrame.LookVector * Vector3.new(1, 0, 1)
		heading = if heading.Magnitude > 1e-3 then heading.Unit else Vector3.new(0, 0, -1)
		glide = { speed = velocity.Magnitude, headingX = heading.X, headingZ = heading.Z }
	end
	setMode(nextMode)
	sendMode(now)

	if mode ~= "Skis" then
		return
	end
	glide = SkiRules.Step(glide, {
		moveX = move.X,
		moveZ = move.Z,
		normal = probe.normal,
		cap = lastCap,
		dt = dt,
	})
	-- Le serveur plafonne : jamais plus vite que sa WalkSpeed (plafond du sol qu'il a relu).
	local walk = humanoid.WalkSpeed
	if glide.speed > walk then
		glide = { speed = math.max(walk, 0), headingX = glide.headingX, headingZ = glide.headingZ }
	end
	writeGlide(humanoid, SkiRules.MoveScale(glide.speed, walk))
end

-- ===== API =====

function SkiController.IsOwned(): boolean
	return isOwned()
end

function SkiController.GetMode(): SkiMode
	return mode
end

function SkiController.GetSpeed(): number
	return if mode == "Skis" then glide.speed else 0
end

function SkiController.HasPrompt(): boolean
	return prompt
end

function SkiController.GetPromptAdornee(): BasePart?
	return promptAdornee()
end

function SkiController.SetExternalPrompt(on: boolean)
	externalPrompt = on
	local gui = fallbackGui
	if gui then
		gui.Enabled = prompt and not on
	end
end

-- Chausse les skis plantés (invite proposée seulement). Petit saut ; le mode passe aux skis au pas suivant.
function SkiController.Wear(): boolean
	if not prompt then
		return false
	end
	removePlanted()
	snowSeconds = math.max(snowSeconds, SKIS.SnowEnterSeconds)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if humanoid then
		humanoid.Jump = true
	end
	SkiController.Worn:Fire()
	return true
end

function SkiController.Init() end

function SkiController.Start()
	Net.OnClientEvent(Network.Names.SkisGift, function()
		onGift()
	end)
	player.CharacterAdded:Connect(function()
		-- Le serveur repart de « à pied » à chaque personnage : même état ici.
		setMode("Foot")
		sentMode = "Foot"
		intent = SkiRules.NewIntent()
		snowSeconds = 0
		offSnowSeconds = 0
	end)
	player:GetAttributeChangedSignal(ATTR.SkisOwned):Connect(function()
		if not isOwned() then
			giftPending = false
			removePlanted()
		end
	end)
	-- Après les contrôles du personnage (Input) et la caméra : notre Humanoid:Move est le dernier de l'image.
	RunService:BindToRenderStep(RENDER_STEP_NAME, Enum.RenderPriority.Character.Value + 1, function(dt: number)
		local ok, err = pcall(step, dt)
		if not ok and os.clock() - lastWarnAt >= 5 then
			lastWarnAt = os.clock()
			warn(`[Skis] {err}`)
		end
	end)
end

return SkiController
