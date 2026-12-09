--!strict
-- SkiController : skis d'Émile côté client : glisse (pente qui accélère, virages, freinage), chaussage et déchaussage automatiques selon le sol, skis à l'épaule en montée raide, et scène du don au chapitre 2 (skis plantés, invite « Chausser ») (DEC-089 point 3, DEC-090). Propriétaire : lead-luau-developer.
--
-- Référence : docs/design/ECONOMIE_BOUTIQUE_V2.md §8 ; docs/narrative/SCENE_CH02_SKIS_D_EMILE.md §3 à §5 ;
-- docs/TechnicalArchitecture.md §8 (skis). Règles pures : Utilities/SkiRules ; sol : Utilities/SkiProbe.
-- - Le client n'écrit JAMAIS WalkSpeed et n'envoie aucune vitesse : il envoie l'INTENTION SkisWear("Foot" | "Skis" |
--   "Carry") (seulement les changements, au plus toutes les Config/Movement.Skis.WearSendInterval s). Sur skis, le
--   SERVEUR pose WalkSpeed = plafond du sol (70 / 80 / 55 / 36) ; la glisse (SkiRules.Step) choisit une vitesse SOUS ce
--   plafond, jamais au-delà.
-- - Vitesse réelle (correctif du Play du 2026-12-09 : Humanoid:Move NORMALISE son vecteur, l'amplitude ne règle rien) :
--   en mode Skis seulement, une LinearVelocity LOCALE (`MET_SkiDrive`, attachement dédié sur la HumanoidRootPart ;
--   VelocityConstraintMode Plane, axes monde X et Z, RelativeTo World) tient la vitesse HORIZONTALE du personnage à la
--   consigne SkiRules.DriveVelocity (glisse bornée à la WalkSpeed du serveur). Force bornée (SkiRules.DriveForce :
--   masse × DriveAccel) ; l'axe vertical reste libre (gravité, sauts, pente). Le client possède le réseau de son
--   personnage : le mouvement se réplique, l'instance non (le serveur ne voit que la position, et son contrôle de
--   vitesse réelle reste valable : consigne <= WalkSpeed). Désactivée à pied, à l'épaule, assis, en dameuse, en
--   cinématique, au moindre échec du pas. Contre un mur : glisse ramenée à la vitesse réelle (SkiRules.Reconcile).
--   Repli : contrainte impossible à créer -> un avertissement, glisse au plafond du serveur comme avant.
--   Humanoid:Move reçoit toujours la direction de la glisse (arrêt quand la glisse est nulle).
-- - Sensations (DEC-094, Config/SkiFeel, règles pures Utilities/SkiFeelRules) :
--   - Rotation du corps : en mode Skis, Humanoid.AutoRotate est coupé (valeur rendue à la sortie du mode, à chaque
--     échec du pas et à chaque personnage) et le lacet de la HumanoidRootPart suit la direction de glisse, lissé et
--     borné à SkiFeel.MaxYawRate (SkiFeelRules.StepYaw) : plus de pivot d'un coup. Une rotation venue d'ailleurs
--     (téléportation du jeu) de plus de YAW_RESYNC rad est adoptée, pas annulée.
--   - Saut (Croix / Espace : Humanoid.Jump, posé par les contrôles du personnage s'ils le font, et par l'action SkiJump
--     de SkiJumpController, active seulement sur skis) : l'état Jumping n'est activé (SetStateEnabled) que si
--     SkiFeelRules.JumpBlock == "Open" (au sol, sur TOUTE neige : piste ou hors-piste, rayon SkiProbe ou
--     FloorMaterial de neige ; JumpCooldown écoulé, LandSettle après une réception). Raison de la porte fermée :
--     attribut local du Player SkiFeel.Diag.JumpBlock (SkiFeelJumpBlock), GetJumpBlock(), `jump=` de l'attribut State.
--     Correctif du Play du 2026-12-09 : « jamais sauté » (+inf) ne ferme plus la porte. Au décollage et pendant
--     JumpFixSeconds, la vitesse verticale est ramenée à SkiFeelRules.JumpSpeed (JumpHeight, gravité du Workspace) si
--     l'impulsion native manque ou dépasse ; l'horizontale reste tenue par la contrainte de glisse (jamais au-delà de
--     la WalkSpeed du serveur). Réception : Humanoid.FloorMaterial redevient solide après plus de MIN_AIR_SECONDS en
--     l'air. Signaux Jumped / Landed(airSeconds). Le serveur contrôle la hauteur (SkiService, RiseVerdict).
--   - État publié pour SkiFeelController (animations, inclinaison, genoux, gerbe) : GetFeel() (SkiFeelRules.Feel).
-- - Humanoid:Move est rappelé à chaque image APRÈS les contrôles du personnage (BindToRenderStep, priorité
--   Character + 1) : sur skis, la direction est la GLISSE (virage borné, élan gardé stick relâché), pas le stick brut.
--   Ailleurs (à pied, à l'épaule, menus, construction, dameuse, assis, cinématique) : rien n'est réécrit, le
--   personnage se déplace comme avant (marche 20, course 32, ×2 du début gardé hors neige, DEC-090).
-- - Intention (un seul chemin) : Humanoid.MoveDirection lue au début de notre pas, donc après l'écriture des contrôles
--   du personnage de cette image (ControlModule du PlayerModule s'il existe, contrôles du moteur sinon) ; déjà en monde
--   et relative à la caméra ; stick analogique, joystick tactile et clavier. Aucun require du PlayerModule. Écho de
--   notre propre écriture reconnu (SkiRules.ReadIntent / WriteVector) : si les contrôles se taisent, la glisse se
--   relâche au lieu de s'entretenir.
-- - Mode (SkiRules.NextMode) : sur la neige (rayon SkiProbe : piste, Snow ou Glacier) après SnowEnterSeconds -> skis ;
--   hors neige après SnowLeaveSeconds -> à pied ; montée plus raide que CarryGradeOn, lent -> à l'épaule. En l'air :
--   ni changement de sol ni accélération de pente.
-- - Choix du joueur (demande du créateur, 2026-12-09 : « je ne peux pas déséquiper mon ski ») : barre d'objets du bas
--   (Controllers/EquipController, Config/Equipment) -> SetWanted(on, fromPlayer). Mains libres (wanted = false) : à
--   pied même sur la neige (marche normale, intention SkisWear("Foot"), acceptée par le serveur partout) jusqu'à ce
--   que le joueur reprenne les skis ; skis choisis (wanted = true, défaut) : l'automatique ci-dessus reprend. Le choix
--   n'est pas sauvegardé. Skis choisis PAR LE JOUEUR pendant la scène du don (don en attente ou skis plantés) :
--   chaussés tout de suite (le don est clos). Chausser par l'invite remet wanted = true (signal WantedChanged).
-- - Scène du don (Remote SkisGift, réussite EN JEU de la mission 2.3 ; MET_Debug "Skis") : SkiRules.GiftStep décide.
--   Dès que le joueur est prêt (sur la neige, à pied, hors cinématique), les skis sont plantés à
--   Config/Movement.Skis.PlantedDistanceMeters devant lui (objet LOCAL `Ch02_Skis`, SkiModels.Planted ; sol devant lui,
--   repli : sol sous ses pieds). Pas prêt depuis GiftWaitingSeconds : signal GiftWaiting (une fois). Plantation
--   impossible pendant GiftWearAfterSeconds de temps prêt : skis chaussés DIRECTEMENT (signal Worn). Tant qu'ils sont
--   plantés, pas de chaussage automatique (SkiRules.PlantedStep) ; invite « Chausser » à PromptReachMeters : action
--   Interact (Carré / E, contexte Interact activé par UiController) ou bouton tactile (repli provisoire ci-dessous, ou
--   interface de l'ui-ux). Chausser : petit saut, skis aux pieds, signal Worn. Ignorée (PromptSeconds s,
--   PromptLeaveMeters m, ou modèle planté disparu) : les skis disparaissent (signal PromptExpired) et se chausseront
--   tout seuls. Aucun état bloqué : « à pied forcé » (held) dure au plus GiftWearAfterSeconds + PromptSeconds s de
--   temps prêt. La mission est réussie dans tous les cas (le serveur a déjà donné).
-- - Repli provisoire d'invite (tant que l'ui-ux n'a pas branché la sienne par SetExternalPrompt(true)) : BillboardGui
--   sur les skis plantés, bouton « [touche] Chausser les skis » (toucher ou clic -> Wear).
-- - Diagnostic (Studio seulement, lisible depuis n'importe quel contexte client, y compris execute_luau dont le
--   `require` peut renvoyer une COPIE non démarrée du module) : attribut `State` (chaîne, mise à jour au plus toutes
--   les 0,25 s) sur ce ModuleScript (PlayerScripts.Client.Controllers.SkiController) : pas de rendu exécutés, possession,
--   contexte, sol, secondes sur la neige, don, skis plantés, invite, mode local / envoyé, dernier échec de plantation,
--   contrainte de glisse (drive=on(consigne) | off | fallback).
--   Attribut `Command` (Studio) : "Wear" (chausser tout de suite), "Gift" (rejouer le don localement), "Reset" (oublier
--   le don et les skis plantés), "Dump" (imprimer l'état) ; remis à nil après lecture. Journaux `[Skis]` : une ligne par
--   événement (don, plantation, échec, chaussage direct, invite ignorée, contrainte impossible ou qui ne retient pas la
--   glisse), jamais à chaque image.
--
-- API (contrat pour l'ui-ux, UI/Strings : Story.Ch02.Skis.*) :
--   SkiController.IsOwned(): boolean                 -- attribut SkisOwned (serveur)
--   SkiController.GetMode(): SkiMode                 -- mode local ("Foot" | "Skis" | "Carry")
--   SkiController.GetSpeed(): number                 -- vitesse de glisse (studs/s), 0 hors skis
--   SkiController.HasPrompt(): boolean               -- invite « Chausser » proposée maintenant
--   SkiController.GetPromptAdornee(): BasePart?      -- pièce des skis plantés (ancrage de l'invite de l'ui-ux)
--   SkiController.Wear(): boolean                    -- chausse les skis plantés (Interact, bouton tactile)
--   SkiController.SetExternalPrompt(on: boolean)     -- l'ui-ux affiche sa propre invite : repli masqué
--   SkiController.GetDebug(): { [string]: any }      -- état interne (diagnostic)
--   SkiController.GiftStarted : Signal<()>           -- don reçu en jeu (« Tu as reçu les skis d'Émile ! », boîtes A et B)
--   SkiController.GiftWaiting : Signal<()>           -- don reçu hors de la neige (« Tes skis t'attendent… »)
--   SkiController.PromptChanged : Signal<(boolean)>  -- invite proposée / retirée
--   SkiController.Worn : Signal<()>                  -- 1er chaussage (sons « clac, clac », vibration, boîte C, aide)
--   SkiController.PromptExpired : Signal<()>         -- invite ignorée (« Tes skis se chausseront tout seuls… »)
--   SkiController.ModeChanged : Signal<(SkiMode)>
--   SkiController.SetWanted(on, fromPlayer?): boolean -- choix du joueur (barre d'objets) : skis voulus ou mains libres
--   SkiController.IsWanted(): boolean                -- skis voulus (défaut : vrai)
--   SkiController.WantedChanged : Signal<(boolean)>  -- choix changé (barre, invite « Chausser », chaussage direct)
--   SkiController.GetFeel(): SkiFeelRules.Feel       -- état des sensations de l'image (LECTURE SEULE, DEC-094)
--   SkiController.GetJumpBlock(): SkiFeelRules.JumpBlock -- "Open" ou raison de la porte du saut fermée
--   SkiController.Jumped : Signal<()>                -- saut sur skis (décollage)
--   SkiController.Landed : Signal<(number)>          -- réception après un saut ou une bosse (secondes en l'air)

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
local SkiFeel = require(Config:WaitForChild("SkiFeel"))
local SkiFeelRules = require(Utilities:WaitForChild("SkiFeelRules"))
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
local IS_STUDIO = RunService:IsStudio()
local RENDER_STEP_NAME = "MET_Skis"
local DIAGNOSTIC_FRAMES = 30 -- images consécutives avant un avertissement de diagnostic (une seule fois)
local STUCK_SECONDS = 3 -- sur la neige, à pied, libre, mais toujours « Foot » : avertissement (une seule fois)
local STATE_ATTRIBUTE = "State" -- diagnostic (Studio) : état interne lisible sur ce ModuleScript
local COMMAND_ATTRIBUTE = "Command" -- diagnostic (Studio) : "Wear" | "Gift" | "Reset" | "Dump"
local STATE_INTERVAL = 0.25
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
SkiController.WantedChanged = Signal.new() :: Signal.Signal<boolean>
SkiController.Jumped = Signal.new() :: Signal.Signal<()>
SkiController.Landed = Signal.new() :: Signal.Signal<number>

local mode: SkiMode = "Foot"
local sentMode: SkiMode = "Foot"
local lastSentAt = -math.huge
local glide: SkiRules.GlideState = { speed = 0, headingX = 0, headingZ = -1 }
local snowSeconds = 0
local offSnowSeconds = 0
local lastCap = SKIS.FlatSpeed
local gift: SkiRules.GiftState = SkiRules.NewGift(false) -- don reçu, skis pas encore plantés (pending)
local planted: Model? = nil
local plantedAt = 0
local prompt = false
local externalPrompt = false
local fallbackGui: BillboardGui? = nil
local lastWarnAt = -math.huge
local intent: SkiRules.IntentState = SkiRules.NewIntent()
-- Choix du joueur (barre d'objets, EquipController) : skis voulus. Faux = mains libres, à pied même sur la neige.
local wanted = true
-- Diagnostics Play (hypothèses du moteur) : Humanoid:Move met MoveDirection à jour dans l'image ; la contrainte de
-- glisse tient la vitesse réelle (sinon le Humanoid l'emporte et la glisse va au plafond).
local syncMisses = 0
local syncWarned = false
local leakFrames = 0
local leakWarned = false
local echoWarned = false
-- Contrainte de glisse (LinearVelocity locale, plan horizontal) : créée à la demande, désactivée hors du mode Skis.
local DRIVE_NAME = "MET_SkiDrive"
local driveConstraint: LinearVelocity? = nil
local driveAttachment: Attachment? = nil
local driveFailure: string? = nil -- échec de création pour ce personnage (repli : glisse au plafond)
local driveWarned = false
local driveOn = false -- mis à vrai par le pas de rendu quand il a piloté la contrainte
-- Sensations (DEC-094) : Humanoid pris en main sur skis (AutoRotate coupé, saut filtré), rendu à la sortie du mode.
local YAW_RESYNC = 0.5 -- rad : rotation venue d'ailleurs (téléportation) adoptée au lieu d'être annulée
local MIN_AIR_SECONDS = 0.15 -- s en l'air au-delà desquelles un retour au sol est une réception
local JUMPING = Enum.HumanoidStateType.Jumping
local JUMP_BLOCK_ATTRIBUTE = SkiFeel.Diag.JumpBlock
local SNOW_MATERIALS = SkiRules.SnowMaterials
local BRAKE_THRESHOLDS = table.freeze({
	deadzone = Movement.MoveDeadzone,
	brakeDot = SKIS.BrakeDot,
	pivotSpeed = SKIS.PivotSpeed,
})
local feelOn = false -- mis à vrai par le pas de rendu quand il a piloté le corps (mode Skis)
type BodyHold = {
	humanoid: Humanoid?,
	autoRotate: boolean, -- valeur d'AutoRotate à rendre
	jumpGate: boolean?, -- dernier SetStateEnabled(Jumping) écrit (nil : jamais écrit)
	yaw: number, -- lacet du corps (rad)
	jumpConnection: RBXScriptConnection?,
	jumpSeen: boolean, -- état Jumping signalé (StateChanged), à traiter au prochain pas
	lastJumpAt: number,
	jumpFixUntil: number, -- os.clock() jusqu'où la vitesse verticale du décollage est corrigée
	jumpBlock: SkiFeelRules.JumpBlock, -- dernière raison calculée (et publiée en attribut)
	airSince: number?, -- os.clock() du départ du sol (nil : au sol)
}
local body: BodyHold = {
	humanoid = nil,
	autoRotate = true,
	jumpGate = nil,
	yaw = 0,
	jumpConnection = nil,
	jumpSeen = false,
	lastJumpAt = -math.huge,
	jumpFixUntil = -math.huge,
	jumpBlock = "NotSkiing",
	airSince = nil,
}
local feel: SkiFeelRules.Feel = {
	active = false,
	speed = 0,
	yawRate = 0,
	brake = 0,
	grounded = true,
	onSnow = false,
	landedAt = -math.huge,
}
-- Diagnostic de l'état (Studio) : lu par l'attribut State et GetDebug.
local diag = {
	steps = 0,
	errors = 0,
	context = "?",
	ground = "?", -- "Green" | … | "OffPiste" | "NoSnow" | "Air"
	plantFailure = nil :: string?,
	stuckSeconds = 0,
	stuckWarned = false,
	stateWrittenAt = -math.huge,
	firstErrorLogged = false,
}

local function log(text: string)
	print(`[Skis] {text}`)
end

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

-- Écrit la direction de la glisse (Humanoid:Move normalise : l'amplitude ne sert qu'à dire « arrêt » quand elle est
-- nulle) et vérifie que MoveDirection suit dans l'image.
local function writeGlide(humanoid: Humanoid, scale: number)
	local x, z, nextIntent = SkiRules.WriteVector(intent, glide.headingX, glide.headingZ, scale)
	intent = nextIntent
	humanoid:Move(Vector3.new(x, 0, z), false)
	if (x == 0 and z == 0) or syncWarned then
		return
	end
	local after = humanoid.MoveDirection
	syncMisses = if SkiRules.SameDirection(after.X, after.Z, x, z) then 0 else syncMisses + 1
	if syncMisses >= DIAGNOSTIC_FRAMES then
		syncWarned = true
		warn("[Skis] Humanoid:Move ne met pas MoveDirection à jour dans l'image : intention des skis peu fiable")
	end
end

-- ===== Contrainte de glisse =====

local function destroyDrive()
	if driveConstraint then
		driveConstraint:Destroy()
		driveConstraint = nil
	end
	if driveAttachment then
		driveAttachment:Destroy()
		driveAttachment = nil
	end
end

-- Contrainte prête sur `root` (créée au besoin), ou nil (repli : création impossible pour ce personnage).
local function ensureDrive(root: BasePart): LinearVelocity?
	local current = driveConstraint
	if current and current.Parent == root and driveAttachment and driveAttachment.Parent == root then
		return current
	end
	destroyDrive()
	if driveFailure then
		return nil
	end
	local ok, err = pcall(function()
		local attachment = Instance.new("Attachment")
		attachment.Name = DRIVE_NAME
		driveAttachment = attachment
		local constraint = Instance.new("LinearVelocity")
		constraint.Name = DRIVE_NAME
		driveConstraint = constraint
		constraint.Enabled = false
		constraint.Attachment0 = attachment
		constraint.RelativeTo = Enum.ActuatorRelativeTo.World
		constraint.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		constraint.PrimaryTangentAxis = Vector3.xAxis
		constraint.SecondaryTangentAxis = Vector3.zAxis
		constraint.ForceLimitsEnabled = true
		constraint.ForceLimitMode = Enum.ForceLimitMode.Magnitude
		constraint.MaxForce = 0
		constraint.PlaneVelocity = Vector2.zero
		attachment.Parent = root
		constraint.Parent = root
	end)
	if ok then
		return driveConstraint
	end
	destroyDrive()
	driveFailure = tostring(err)
	if not driveWarned then
		driveWarned = true
		warn(`[Skis] contrainte de glisse impossible ({driveFailure}) : repli, la glisse va au plafond du serveur`)
	end
	return nil
end

local function releaseDrive()
	local constraint = driveConstraint
	if constraint and constraint.Enabled then
		constraint.Enabled = false
	end
	leakFrames = 0
end

-- Pilote la vitesse horizontale réelle (consigne bornée à `walk`) et vérifie qu'elle tient (avertissement unique).
local function applyDrive(constraint: LinearVelocity, root: BasePart, walk: number, actualSpeed: number)
	local vx, vz = SkiRules.DriveVelocity(glide.speed, glide.headingX, glide.headingZ, walk)
	constraint.PlaneVelocity = Vector2.new(vx, vz)
	local force = SkiRules.DriveForce(root.AssemblyMass)
	if math.abs(constraint.MaxForce - force) > 1 then
		constraint.MaxForce = force
	end
	if not constraint.Enabled then
		constraint.Enabled = true
	end
	driveOn = true
	if leakWarned then
		return
	end
	leakFrames = if SkiRules.DriveLeaks(glide.speed, actualSpeed, walk) then leakFrames + 1 else 0
	if leakFrames >= DIAGNOSTIC_FRAMES then
		leakWarned = true
		warn(
			string.format(
				"[Skis] la contrainte ne retient pas la glisse (réelle %.0f, consigne %.0f, WalkSpeed %.0f, force %.0f) : DriveAccel à relever",
				actualSpeed,
				glide.speed,
				walk,
				force
			)
		)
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

local function setWanted(value: boolean)
	if wanted == value then
		return
	end
	wanted = value
	SkiController.WantedChanged:Fire(value)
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

-- Plante les skis devant le joueur, sur le sol (rayon depuis le haut ; repli : `groundBelow`, le sol sous ses pieds).
-- Renvoie (réussi, raison de l'échec).
local function plant(root: BasePart, character: Model, groundBelow: Vector3?): (boolean, string?)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = if look.Magnitude > 1e-3 then look.Unit else Vector3.new(0, 0, -1)
	local spot = root.Position + look * PLANTED_DISTANCE
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	local result = Workspace:Raycast(spot + Vector3.new(0, 6, 0), Vector3.new(0, -20, 0), params)
	local ground = if result then result.Position else groundBelow
	if ground == nil then
		return false, "NoGround"
	end
	local ok, created = pcall(SkiModels.Planted, ground, -look, ReplicatedStorage)
	if not ok then
		return false, `Model: {created}`
	end
	local model = created :: Model
	local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if part == nil then
		model:Destroy()
		return false, "NoPart"
	end
	model.Parent = Workspace
	planted = model
	plantedAt = os.clock()
	buildFallbackPrompt(part)
	if result == nil then
		log("sol introuvable devant le joueur : skis plantés à ses pieds")
	end
	return true, nil
end

-- Skis aux pieds tout de suite (invite acceptée, plantation impossible, commande de debug) : le don est clos.
local function wearNow(jump: boolean)
	removePlanted()
	gift = SkiRules.NewGift(false)
	setWanted(true)
	snowSeconds = math.max(snowSeconds, SKIS.SnowEnterSeconds)
	offSnowSeconds = 0
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if jump and humanoid then
		humanoid.Jump = true
	end
	SkiController.Worn:Fire()
end

local function onGift()
	removePlanted()
	gift = SkiRules.NewGift(true)
	diag.plantFailure = nil
	log(`don reçu (possédés : {isOwned()}, sol : {diag.ground}, contexte : {diag.context})`)
	SkiController.GiftStarted:Fire()
end

-- Avancement de la scène (SkiRules.GiftStep / PlantedStep) : jamais d'état bloqué.
local function stepGift(root: BasePart, character: Model, onFoot: boolean, onSnow: boolean, below: Vector3?, dt: number)
	local cinematic = CinematicController.IsPlaying()
	if gift.pending and planted == nil then
		local action, nextGift =
			SkiRules.GiftStep(gift, { onFoot = onFoot, onSnow = onSnow, cinematic = cinematic, dt = dt })
		gift = nextGift
		if action == "Plant" then
			local ok, why = plant(root, character, below)
			if ok then
				gift = SkiRules.NewGift(false)
				diag.plantFailure = nil
				log(`skis plantés (invite à {SKIS.PromptReachMeters} m, {SKIS.PromptSeconds} s)`)
			elseif why ~= diag.plantFailure then
				diag.plantFailure = why
				warn(`[Skis] plantation impossible ({why}) : chaussage direct après {SKIS.GiftWearAfterSeconds} s`)
			end
		elseif action == "Waiting" then
			log("don reçu hors de la neige (ou pas à pied) : skis en attente")
			SkiController.GiftWaiting:Fire()
		elseif action == "WearNow" then
			warn(`[Skis] skis chaussés directement (plantation impossible : {diag.plantFailure or "?"})`)
			wearNow(false)
		end
		return
	end
	local model = planted
	if model == nil then
		return
	end
	local adornee = promptAdornee()
	local verdict = SkiRules.PlantedStep({
		valid = model.Parent ~= nil and adornee ~= nil,
		ageSeconds = os.clock() - plantedAt,
		distance = if adornee then (adornee.Position - root.Position).Magnitude else math.huge,
		reach = PROMPT_REACH,
		leave = PROMPT_LEAVE,
		onFoot = onFoot,
		cinematic = cinematic,
	})
	if verdict == "Expire" then
		removePlanted()
		log("invite ignorée (délai, distance ou skis disparus) : chaussage automatique sur la neige")
		SkiController.PromptExpired:Fire()
		return
	end
	setPrompt(verdict == "Prompt")
end

-- ===== Diagnostic =====

local function describeGift(): string
	if planted then
		return `planted({string.format("%.0f", os.clock() - plantedAt)}s)`
	elseif gift.pending then
		return `pending(ready {string.format("%.1f", gift.readySeconds)}s)`
	end
	return "none"
end

-- "on" (consigne en studs/s) | "off" | "fallback" (création impossible : glisse au plafond du serveur).
local function describeDrive(): string
	if driveFailure then
		return "fallback"
	end
	local constraint = driveConstraint
	if constraint and constraint.Enabled then
		return string.format("on(%.0f)", constraint.PlaneVelocity.Magnitude)
	end
	return "off"
end

local function stateLine(): string
	return string.format(
		"steps=%d errors=%d owned=%s wanted=%s ctx=%s ground=%s snow=%.2f off=%.2f gift=%s prompt=%s mode=%s sent=%s plantFail=%s drive=%s jump=%s",
		diag.steps,
		diag.errors,
		tostring(isOwned()),
		tostring(wanted),
		diag.context,
		diag.ground,
		snowSeconds,
		offSnowSeconds,
		describeGift(),
		tostring(prompt),
		mode,
		sentMode,
		diag.plantFailure or "-",
		describeDrive(),
		body.jumpBlock
	)
end

local function publishState(force: boolean)
	if not IS_STUDIO then
		return
	end
	local now = os.clock()
	if not force and now - diag.stateWrittenAt < STATE_INTERVAL then
		return
	end
	diag.stateWrittenAt = now
	local line = stateLine()
	if script:GetAttribute(STATE_ATTRIBUTE) ~= line then
		script:SetAttribute(STATE_ATTRIBUTE, line)
	end
end

-- Sur la neige, à pied, libre, sans scène en cours, mais toujours « Foot » : ne doit pas arriver (une fois).
local function checkStuck(dt: number, onFoot: boolean, onSnow: boolean, held: boolean)
	if diag.stuckWarned then
		return
	end
	if onFoot and onSnow and not held and wanted and mode == "Foot" then
		diag.stuckSeconds += dt
		if diag.stuckSeconds >= STUCK_SECONDS then
			diag.stuckWarned = true
			warn(`[Skis] sur la neige depuis {STUCK_SECONDS} s mais toujours à pied : {stateLine()}`)
		end
	else
		diag.stuckSeconds = 0
	end
end

-- ===== Sensations : rotation du corps et saut (DEC-094) =====

-- Raison de la porte du saut : attribut local du Player, écrit seulement au changement.
local function setJumpBlock(block: SkiFeelRules.JumpBlock)
	body.jumpBlock = block
	if player:GetAttribute(JUMP_BLOCK_ATTRIBUTE) ~= block then
		player:SetAttribute(JUMP_BLOCK_ATTRIBUTE, block)
	end
end

-- Rend le Humanoid tenu (AutoRotate d'origine, saut réactivé). Sans effet si rien n'est tenu.
local function releaseBody()
	local humanoid = body.humanoid
	body.humanoid = nil
	if body.jumpConnection then
		body.jumpConnection:Disconnect()
		body.jumpConnection = nil
	end
	if humanoid and humanoid.Parent then
		if humanoid.AutoRotate ~= body.autoRotate then
			humanoid.AutoRotate = body.autoRotate
		end
		if body.jumpGate == false then
			humanoid:SetStateEnabled(JUMPING, true)
		end
	end
	body.jumpGate = nil
	body.jumpSeen = false
	body.jumpFixUntil = -math.huge
	body.airSince = nil
	setJumpBlock("NotSkiing")
	feel.active = false
	feel.yawRate = 0
	feel.brake = 0
end

-- Prend le Humanoid en main pour le mode Skis (une fois par Humanoid).
local function holdBody(humanoid: Humanoid, root: BasePart)
	if body.humanoid == humanoid then
		return
	end
	releaseBody()
	body.humanoid = humanoid
	body.autoRotate = humanoid.AutoRotate
	body.yaw = SkiFeelRules.YawOf(root.CFrame.LookVector.X, root.CFrame.LookVector.Z)
	body.jumpSeen = false
	body.airSince = nil
	body.jumpConnection = humanoid.StateChanged:Connect(function(_old: Enum.HumanoidStateType, new)
		if new == JUMPING then
			body.jumpSeen = true
		end
	end)
	humanoid.AutoRotate = false
end

-- Corps tourné vers la glisse, lissé et borné (SkiFeelRules.StepYaw).
local function stepYaw(root: BasePart, dt: number)
	local look = root.CFrame.LookVector
	local current = SkiFeelRules.YawOf(look.X, look.Z)
	if math.abs(SkiFeelRules.WrapAngle(current - body.yaw)) > YAW_RESYNC then
		body.yaw = current -- rotation imposée par le jeu (téléportation) : adoptée
	end
	local target = SkiFeelRules.YawOf(glide.headingX, glide.headingZ)
	local yaw, rate = SkiFeelRules.StepYaw(body.yaw, target, dt)
	body.yaw = yaw
	feel.yawRate = rate
	if math.abs(SkiFeelRules.WrapAngle(current - yaw)) > 1e-4 then
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
	end
end

-- Saut filtré (au sol, sur la neige, délais), hauteur imposée au décollage, réception.
local function stepJump(humanoid: Humanoid, root: BasePart, onSnow: boolean, now: number)
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
	if not grounded and body.airSince == nil then
		body.airSince = now
	elseif grounded and body.airSince ~= nil then
		local air = now - (body.airSince :: number)
		body.airSince = nil
		if air >= MIN_AIR_SECONDS then
			feel.landedAt = now
			SkiController.Landed:Fire(air)
		end
	end
	feel.grounded = grounded
	feel.onSnow = onSnow

	local jumping = body.jumpSeen or humanoid:GetState() == JUMPING
	body.jumpSeen = false
	if jumping and now - body.lastJumpAt >= SkiFeel.JumpCooldown then
		body.lastJumpAt = now
		body.jumpFixUntil = now + SkiFeel.JumpFixSeconds
		SkiController.Jumped:Fire()
	end
	if now <= body.jumpFixUntil then
		-- Hauteur des skis : l'impulsion native peut manquer (porte refermée dans l'image du décollage), arriver après
		-- notre lecture ou être plus forte (JumpHeight du personnage). Corrigée une fois, puis la gravité agit
		-- (la vitesse reste au-dessus de la moitié de `up` pendant JumpFixSeconds). L'horizontale reste à la contrainte.
		local up = SkiFeelRules.JumpSpeed(SkiFeel.JumpHeight, Workspace.Gravity)
		local velocity = root.AssemblyLinearVelocity
		if up > 0 and (velocity.Y < up * 0.5 or velocity.Y > up + 0.5) then
			root.AssemblyLinearVelocity = Vector3.new(velocity.X, up, velocity.Z)
		end
	end

	local block = SkiFeelRules.JumpBlock({
		skiing = true,
		grounded = grounded,
		onSnow = onSnow,
		floorSnow = SNOW_MATERIALS[humanoid.FloorMaterial.Name] == true,
		sinceJump = now - body.lastJumpAt,
		sinceLanding = now - feel.landedAt,
	})
	setJumpBlock(block)
	local allowed = block == "Open"
	if body.jumpGate ~= allowed then
		body.jumpGate = allowed
		humanoid:SetStateEnabled(JUMPING, allowed)
	end
end

-- ===== Glisse =====

local function step(dt: number)
	diag.steps += 1
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if character == nil or humanoid == nil or root == nil or not root:IsA("BasePart") then
		diag.context = "NoCharacter"
		setMode("Foot")
		return
	end
	local now = os.clock()
	local owned = isOwned()
	if not owned then
		-- Sans skis : aucun rayon, aucune réécriture du déplacement.
		diag.context = "NotOwned"
		setMode("Foot")
		sendMode(now)
		return
	end
	local context = contextOf(humanoid)
	diag.context = context
	local onFoot = context == "OnFoot"
	local exclude: { Instance } = { character }
	if planted then
		table.insert(exclude, planted)
	end
	local probe = SkiProbe.Read(root, humanoid, exclude)
	local grounded = probe.normal ~= nil
	local surface = SkiRules.Surface(probe.hit)
	if grounded then
		diag.ground = if surface.difficulty then surface.difficulty elseif surface.snow then "OffPiste" else "NoSnow"
		if surface.snow then
			snowSeconds += dt
			offSnowSeconds = 0
		else
			offSnowSeconds += dt
			snowSeconds = 0
		end
		lastCap = SkiRules.MaxSpeed(surface)
	else
		diag.ground = "Air"
	end
	local onSnow = grounded and surface.snow

	if gift.pending or planted then
		stepGift(root, character, onFoot, onSnow, probe.position, dt)
	end

	local move = readIntent(humanoid, dt)
	local moving = move.Magnitude > Movement.MoveDeadzone
	local dirX, dirZ = glide.headingX, glide.headingZ
	if moving then
		dirX, dirZ = move.X, move.Z
	end
	local previous = mode
	local held = planted ~= nil or gift.pending
	local nextMode: SkiMode = SkiRules.NextMode(mode, {
		owned = owned,
		onFoot = onFoot,
		held = held,
		snowSeconds = snowSeconds,
		offSnowSeconds = offSnowSeconds,
		grade = SkiRules.GradeAlong(probe.normal, dirX, dirZ),
		moving = moving,
		speed = glide.speed,
		wanted = wanted,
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
	checkStuck(dt, onFoot, onSnow, held)

	if mode ~= "Skis" then
		return
	end
	local constraint = ensureDrive(root)
	local actualSpeed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	if constraint then
		-- Contre un obstacle, la consigne repart de la vitesse réelle (pas de poussée continue dans un mur).
		glide = {
			speed = SkiRules.Reconcile(glide.speed, actualSpeed),
			headingX = glide.headingX,
			headingZ = glide.headingZ,
		}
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
	-- Direction (et arrêt) au Humanoid ; vitesse réelle par la contrainte. Repli sans contrainte : plafond du serveur.
	writeGlide(humanoid, SkiRules.MoveScale(glide.speed, walk))
	if constraint then
		applyDrive(constraint, root, walk, actualSpeed)
	end
	-- Sensations (DEC-094) : corps tourné en douceur, saut filtré, état publié pour SkiFeelController.
	holdBody(humanoid, root)
	stepYaw(root, dt)
	stepJump(humanoid, root, onSnow, now)
	feel.speed = glide.speed
	feel.brake = SkiFeelRules.BrakeAmount(glide.speed, move.X, move.Z, glide.headingX, glide.headingZ, BRAKE_THRESHOLDS)
	feel.active = true
	feelOn = true
end

-- Pas de rendu protégé : la 1re erreur est journalisée en entier (pile), les suivantes au plus toutes les 5 s.
local function guardedStep(dt: number)
	driveOn = false
	feelOn = false
	local ok, err = xpcall(step, debug.traceback, dt)
	if not ok or not driveOn then
		-- Hors du mode Skis ou pas de rendu en échec : aucune force sur le personnage.
		local releaseOk, releaseErr = pcall(releaseDrive)
		if not releaseOk and ok then
			ok, err = false, releaseErr
		end
	end
	if not ok or not feelOn then
		-- Hors du mode Skis ou pas de rendu en échec : AutoRotate et saut rendus au Humanoid.
		local releaseOk, releaseErr = pcall(releaseBody)
		if not releaseOk and ok then
			ok, err = false, releaseErr
		end
	end
	if not ok then
		diag.errors += 1
		if not diag.firstErrorLogged then
			diag.firstErrorLogged = true
			lastWarnAt = os.clock()
			warn(`[Skis] erreur dans le pas de rendu : {err}`)
		elseif os.clock() - lastWarnAt >= 5 then
			lastWarnAt = os.clock()
			warn(`[Skis] erreur dans le pas de rendu ({diag.errors} en tout) : {err}`)
		end
	end
	publishState(false)
end

-- Commandes de diagnostic (Studio) : attribut Command de ce ModuleScript, remis à nil après lecture.
local function onCommand()
	local command = script:GetAttribute(COMMAND_ATTRIBUTE)
	if command == nil then
		return
	end
	script:SetAttribute(COMMAND_ATTRIBUTE, nil)
	if command == "Wear" then
		log("commande Wear : skis chaussés tout de suite")
		wearNow(false)
	elseif command == "Gift" then
		onGift()
	elseif command == "Reset" then
		removePlanted()
		gift = SkiRules.NewGift(false)
		log("commande Reset : don et skis plantés oubliés")
	elseif command == "Dump" then
		log(stateLine())
	else
		warn(`[Skis] commande inconnue : {command} (Wear, Gift, Reset, Dump)`)
	end
	publishState(true)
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

-- Choix du joueur dans la barre d'objets (EquipController) : `on` = skis voulus, faux = mains libres (à pied même sur
-- la neige). `fromPlayer` : choix fait par le joueur (touche, toucher) ; pendant la scène du don (don en attente ou
-- skis plantés), des skis choisis par le joueur sont chaussés tout de suite (petit saut, signal Worn, don clos). Un
-- choix automatique (skis reçus, EquipController) ne court-circuite jamais la scène. Renvoie vrai si les skis viennent
-- d'être chaussés par ce choix.
function SkiController.SetWanted(on: boolean, fromPlayer: boolean?): boolean
	if on and fromPlayer == true and isOwned() and (gift.pending or planted ~= nil) then
		log("skis choisis dans la barre pendant la scène du don : chaussés tout de suite")
		wearNow(true)
		return true
	end
	setWanted(on)
	return false
end

function SkiController.IsWanted(): boolean
	return wanted
end

-- Chausse les skis plantés (invite proposée seulement). Petit saut ; le mode passe aux skis au pas suivant.
function SkiController.Wear(): boolean
	if not prompt then
		return false
	end
	wearNow(true)
	return true
end

function SkiController.GetDebug(): { [string]: any }
	return {
		line = stateLine(),
		steps = diag.steps,
		errors = diag.errors,
		owned = isOwned(),
		wanted = wanted,
		context = diag.context,
		ground = diag.ground,
		snowSeconds = snowSeconds,
		offSnowSeconds = offSnowSeconds,
		giftPending = gift.pending,
		giftReadySeconds = gift.readySeconds,
		planted = planted ~= nil,
		prompt = prompt,
		mode = mode,
		sentMode = sentMode,
		plantFailure = diag.plantFailure,
		drive = describeDrive(),
		driveFailure = driveFailure,
		feelActive = feel.active,
		yawRate = math.deg(feel.yawRate),
		brake = feel.brake,
		grounded = feel.grounded,
		jumpGate = body.jumpGate,
		jumpBlock = body.jumpBlock,
		autoRotateHeld = body.humanoid ~= nil,
	}
end

-- Porte du saut au dernier pas : "Open" (saut possible) ou la raison qui la ferme (SkiFeelRules.JumpBlock).
function SkiController.GetJumpBlock(): SkiFeelRules.JumpBlock
	return body.jumpBlock
end

-- État des sensations de l'image (lecture seule : la même table est mise à jour à chaque pas).
function SkiController.GetFeel(): SkiFeelRules.Feel
	return feel
end

function SkiController.Init() end

function SkiController.Start()
	-- Le pas de rendu d'abord : il tourne même si une connexion plus bas échoue.
	-- Après les contrôles du personnage (Input) et la caméra : notre Humanoid:Move est le dernier de l'image.
	RunService:BindToRenderStep(RENDER_STEP_NAME, Enum.RenderPriority.Character.Value + 1, guardedStep)
	player.CharacterAdded:Connect(function()
		-- Le serveur repart de « à pied » à chaque personnage : même état ici.
		setMode("Foot")
		sentMode = "Foot"
		intent = SkiRules.NewIntent()
		snowSeconds = 0
		offSnowSeconds = 0
		-- Nouveau personnage : nouvelle contrainte au prochain passage sur skis (nouvel essai après un échec).
		destroyDrive()
		driveFailure = nil
		-- L'ancien Humanoid n'est plus tenu (le nouveau a ses valeurs par défaut).
		releaseBody()
		feel.landedAt = -math.huge
	end)
	player:GetAttributeChangedSignal(ATTR.SkisOwned):Connect(function()
		if not isOwned() then
			gift = SkiRules.NewGift(false)
			removePlanted()
		end
	end)
	if IS_STUDIO then
		script:GetAttributeChangedSignal(COMMAND_ATTRIBUTE):Connect(onCommand)
		publishState(true)
	end
	-- Les événements tirés avant cette connexion sont mis en file par le moteur et livrés à la connexion.
	local ok, err = pcall(Net.OnClientEvent, Network.Names.SkisGift, function()
		onGift()
	end)
	if not ok then
		warn(`[Skis] écoute du don (SkisGift) impossible : {err}`)
	end
end

return SkiController
