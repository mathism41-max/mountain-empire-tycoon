--!strict
-- MovementService : SEUL écrivain serveur de Humanoid.WalkSpeed : marche de base, course sans bouton (intention SprintSet), boost Vitesse, vitesse ×2 du début (intention EarlySpeedSet) et montée douce de la vitesse (DEC-061, DEC-071 point 3). Propriétaire : lead-luau-developer.
--
-- Garanties (docs/TechnicalArchitecture.md ; skill roblox-security-review) :
-- - Le serveur décide la vitesse : MovementRules.WalkSpeed (marche Config/Movement.BaseWalkSpeed = 20, course 32 à
--   pied seulement, boost Vitesse OU ×2 du début = base × Multiplier borné 1..2 = 40, la course n'ajoute rien
--   pendant un ×2).
-- - SprintSet(on) : INTENTION seulement (un booléen, schéma MovementRules.IsValidSprintRequest, seau 6 / 4 par s de
--   Types/Network, rejet silencieux compté par Net). Aucune vitesse n'est lue du client. La course est ignorée pendant
--   la conduite de la dameuse (motif "Groomer" de SetRideExempt, posé par GroomerService) et assis (Humanoid.Sit) ; construction, menu et cinématique
--   sont des états du client, qui n'envoie alors pas de course (et fige son personnage localement).
-- - EarlySpeedSet(on) (DEC-071, lot U0-A) : INTENTION seulement (un booléen, MovementRules.IsValidEarlySpeedRequest,
--   seau 4 / 2 par s). Activation refusée (attribut remis à false) si le ×2 du début n'est plus disponible
--   (MovementRules.EarlySpeedAvailable : outil Config/Movement.EarlySpeedUntil débloqué ; aujourd'hui toujours
--   disponible). Gratuit : aucun argent, aucun stock de boost consommé, plafonds de BoostService inchangés (D11).
--   État publié sur le Player : EarlySpeedOn, EarlySpeedAvailable (ClientContract). Non sauvegardé (coupé à chaque
--   connexion).
-- - Montée douce (DEC-071) : WalkSpeed avance vers la vitesse voulue d'au plus Config/Movement.SpeedRampPerSecond par
--   seconde, une écriture par pas de SpeedRampStep s, SEULEMENT pendant une transition (aucune écriture sinon). Une
--   écriture répliquée pendant un gel du client (construction, menu, cinématique) est absorbée par BuildController
--   (freezeWatch : elle devient la valeur à rendre, le personnage reste à 0) : la course ne rend jamais de vitesse
--   pendant un gel. Réapparition : vitesse posée directement dès le Humanoid présent, course oubliée (le client renvoie
--   son état).
-- - Skis du joueur (DEC-089 point 3, DEC-090 ; Services/SkiService décide le mode et le plafond) : SetSkis(player, mode,
--   cap). "Skis" (à pied, libre) : WalkSpeed = plafond du sol relu par le SERVEUR (70 / 80 / 55 / 36), posé tout de
--   suite (pas de rampe) ; la course, les boosts et l'admin ×2 n'ajoutent rien ; le client module sa glisse SOUS ce
--   plafond (amplitude de Humanoid:Move, Controllers/SkiController) sans jamais écrire WalkSpeed. "Carry" (skis à
--   l'épaule en montée raide) : marche 20 / course 32, boost Vitesse minuté gardé, ×2 du début suspendu (§8). "Foot" :
--   inchangé (×2 du début gardé hors de la neige, DEC-090). Dameuse et assis restent prioritaires.
-- - Contrôle de la vitesse réelle (lot des skis ; SEC-01 de l'audit anti-triche du 2026-12-11 ; Config/Movement.SpeedCheck,
--   règles PURES Utilities/SpeedGuardRules) : toutes les WindowSeconds s, déplacement à plat ET montée de la
--   HumanoidRootPart comparés à la plus haute WalkSpeed écrite ici pendant la fenêtre (× Tolerance + SlackStuds ; montée
--   × ClimbFactor + un saut). Marge non utilisée gardée (CarrySeconds : rattrapage d'un client honnête après un gel du
--   réseau). Excès CUMULÉ de OverBudgetSeconds sur BudgetWindowSeconds -> ramené à sa dernière position correcte. Saut
--   de plus de TeleportStuds que le serveur n'a pas annoncé -> ramené (drapeau PullOnJump). KickAfterPulls retours
--   forcés en KickWindowSeconds -> expulsion (KickEnabled ; en Studio, retour et warn seulement : SEC-E). Ignoré : mort, racine ancrée par le serveur, balades connues
--   du SERVEUR (SetRideExempt : télésiège, dameuse, motoneige, puis RideGraceSeconds), TeleportGraceSeconds après
--   NoteTeleport, SpawnGraceSeconds après l'apparition. Humanoid.Sit et PlatformStand (posés par le client)
--   n'exemptent plus. Tout service qui déplace un personnage (PivotTo) appelle NoteTeleport juste après.
-- - Fin d'un délai (QA du lot 8a37d72, S2-1) : pendant un délai, la base n'est plus reprise du client. NoteTeleport retient
--   la position du SERVEUR juste après le PivotTo (root.Position y est déjà la cible), l'apparition retient le point
--   d'apparition, SetRideExempt(off, landing) le point de descente donné par le service (télésiège : cible assise à
--   l'arrivée). Racine ancrée par le serveur pendant le délai : le point suit la racine. À la fin du délai, UNE mesure
--   part de ce point (SpeedGuardRules.WithinGrace : plus haute WalkSpeed depuis la pose × durée + SlackStuds) ; au-delà,
--   le joueur est ramené à ce point SANS être compté (anomalie "speedGraceReturn"), puis recalé PullSettleSeconds. Un
--   client honnête dont la latence dépasse le délai est simplement remis là où le serveur l'avait posé.
-- - Position fiable (S2-1, S2-2) : IsPositionTrusted est faux pendant une balade, pendant les délais, tant que la mesure
--   de fin de délai n'est pas faite et pendant le recalage qui suit un retour forcé ; vrai si la racine est ancrée par
--   le serveur (dameuse, motoneige, cinématique). Toute action contrôlée par la
--   distance l'exige (plaques, vestiges, pierre du sommet, boulon, comptoir, chocolat, sentier, construction libre,
--   pistes, embarquement du télésiège et de la motoneige) ; une Remote attend d'abord (WaitPositionTrusted, au plus
--   TrustWaitSeconds), pour qu'un joueur honnête qui vient d'être déplacé ne soit jamais refusé.
-- - Pardon (S3-2) : seulement un verdict "Jump", au plus ReturnPardonMax par KickWindowSeconds (SpeedGuardRules.TakePardon).
--
-- - Coffres v7, thermos de vitesse (COFFRES_V7 §5.2, Features.ItemsV7) : +10 % à pied, sur les skis et à la course,
--   jamais en course (bonus 0), jamais assis ni en dameuse ; le x2 du début ou le boost Vitesse ne se cumulent pas (le
--   plus fort s'applique) ; plafond ItemCapabilities.WalkCapPct / RideCapPct (+50 %). Source du bonus posée par
--   ItemsV7Service (SetSpeedBonusSource : ItemsV7Service.SpeedBonus, course lue par RaceService), relue une fois par
--   seconde (début, fin du thermos, course) : une écriture seulement quand le bonus change. Le contrôle de vitesse réelle
--   compare toujours à la plus haute WalkSpeed écrite ici (le thermos y est donc compris).
--
-- API publique (serveur) :
--   MovementService.SetSpeedBoost(player, active)   -- BoostService (état du boost Vitesse) ; recalcule la vitesse
--   MovementService.Refresh(player)                  -- recalcule et applique ; republie le ×2 du début (U0-B : à appeler
--                                                     au déblocage d'un outil, skis) ; sans effet si rien ne change
--   MovementService.IsSprinting(player): boolean     -- intention reçue (pas forcément appliquée : dameuse, assis)
--   MovementService.IsEarlySpeedOn(player): boolean  -- ×2 du début activé
--   MovementService.SetSkis(player, mode, cap)       -- SkiService : mode des skis ("Foot" | "Skis" | "Carry") et
--                                                     plafond du sol (studs/s) ; WalkSpeed posée tout de suite
--   MovementService.GetSkiMode(player): SkiMode      -- dernier mode reçu de SkiService ("Foot" par défaut)
--   MovementService.NoteTeleport(player)             -- un service vient de déplacer le personnage (contrôle de vitesse)
--   MovementService.NoteForcedReturn(player, reason, counted) -- SEC-A2 : un service a ramené le joueur de force
--                                                     (télésiège : décroché) ; counted : compté pour l'expulsion comme
--                                                     un retour du contrôle (false : gel ou client resté en gare,
--                                                     SEC-A4 / SEC-A5) ; dans les 2 cas, le 1er retour du contrôle
--                                                     dans ReturnPardonSeconds est pardonné (saut à la reprise, SEC-A4)
--   MovementService.SetRideExempt(player, reason, on, landing?) -- SEC-01 : balade connue du serveur ("ChairRide",
--                                                     "Groomer", "Snowmobile") ; off : exemptée encore RideGraceSeconds ;
--                                                     landing (S2-1) : point de descente posé par le serveur
--   MovementService.IsPositionTrusted(player): boolean -- S2-1 / S2-2 : position vue par le serveur fiable (aucune balade,
--                                                     aucun délai, mesure de fin de délai faite, pas de recalage)
--   MovementService.WaitPositionTrusted(player): boolean -- attend (yield) au plus TrustWaitSeconds une position fiable
--                                                     (Remotes contrôlées par la distance) ; faux si le délai passe
--   MovementService.IsRideExempt(player): boolean     -- balade en cours ou dans son délai
--   MovementService.IsGroomerDriving(player): boolean -- motif "Groomer" actif (contexte de vitesse)
--   MovementService.GetAnomalies(): { [string]: number } -- "speedPulled", "speedOver", "speedJump", "speedJumpPulled",
--                                                     "speedClimb", "speedSettle", "speedKicked", "speedKickStudio",
--                                                     "speedPardoned", "rideForcedReturn", "rideStalledReturn",
--                                                     "speedGraceReturn", "speedPardonDenied"
--   MovementService.SetSpeedBonusSource(source?)      -- coffres v7 : (player) -> fraction du thermos (0 en course)
--   MovementService.GetSpeedBonus(player): number     -- dernier bonus appliqué (MET_Debug)
-- Remotes : SprintSet, EarlySpeedSet (ToServer).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local ItemCapabilities = require(Shared.Config.ItemCapabilities)
local Movement = require(Shared.Config.Movement)
local MovementRules = require(Shared.Utilities.MovementRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local SkiRules = require(Shared.Utilities.SkiRules)
local SpeedGuardRules = require(Shared.Utilities.SpeedGuardRules)

-- SEC-01 : plus de dépendance à GroomerService (c'est lui qui appelle SetRideExempt) : MovementService ne dépend que du
-- profil, donc tout service qui déplace un personnage peut l'appeler sans boucle de require.
local PlayerDataService = require(script.Parent.PlayerDataService)

local HUMANOID_WAIT_SECONDS = 10
local ATTR = ClientContract.PlayerAttributes
local CHECK = Movement.SpeedCheck
local HORIZONTAL = Vector3.new(1, 0, 1)
local WARN_INTERVAL = 60 -- s : au plus un avertissement par joueur ramené

type SkiMode = SkiRules.SkiMode

-- Contrôle de la vitesse réelle : base de la fenêtre en cours.
type Track = {
	character: Model,
	at: number, -- os.clock() du début de la fenêtre
	position: Vector3, -- position de la racine au début de la fenêtre
	anchor: Vector3, -- dernière position correcte (retour en cas d'excès)
	guard: SpeedGuardRules.Guard, -- budget d'excès, réserve, recalage après un retour (SEC-01)
	warnedAt: number,
}

local MovementService = {}

local sprinting: { [Player]: boolean } = {}
local boosted: { [Player]: boolean } = {}
local early: { [Player]: boolean } = {}
local targets: { [Player]: number } = {} -- vitesse voulue pendant une transition (rampe en cours)
local skiModes: { [Player]: SkiMode } = {}
local skiCaps: { [Player]: number } = {}
local peaks: { [Player]: number } = {} -- plus haute WalkSpeed écrite depuis le début de la fenêtre de contrôle
local tracks: { [Player]: Track } = {}
local anomalies: { [string]: number } = {
	speedPulled = 0,
	speedOver = 0,
	speedJump = 0,
	speedJumpPulled = 0,
	speedClimb = 0,
	speedSettle = 0,
	speedKicked = 0,
	speedKickStudio = 0,
	rideForcedReturn = 0, -- SEC-A2 : retours forcés hors d'une balade (NoteForcedReturn), comptés pour l'expulsion
	rideStalledReturn = 0, -- SEC-A4 / SEC-A5 : retours forcés NON comptés (gel du réseau, client resté en gare)
	speedPardoned = 0, -- SEC-A4 : retour du contrôle pardonné après un retour forcé d'une balade (saut à la reprise)
	speedGraceReturn = 0, -- S2-1 : ramené au point posé par le serveur à la fin d'un délai (non compté)
	speedPardonDenied = 0, -- S3-2 : pardon ouvert mais refusé (verdict autre que "Jump", ou limite de la fenêtre)
}
-- SEC-01 : balades connues du serveur (motif -> fin de l'exemption, math.huge pendant la balade), délai après une
-- téléportation du serveur ou l'apparition (os.clock), retours forcés gardés d'un personnage à l'autre (expulsion).
local rides: { [Player]: { [string]: number } } = {}
local graceUntil: { [Player]: number } = {}
local pullHistory: { [Player]: { number } } = {}
-- SEC-A4 : fin du pardon ouvert par le dernier retour forcé d'une balade (os.clock), un seul retour pardonné.
local pardonUntil: { [Player]: number } = {}
-- S3-2 : instants des pardons accordés (fenêtre KickWindowSeconds, au plus ReturnPardonMax).
local pardons: { [Player]: { number } } = {}
-- S2-1 : point posé par le SERVEUR pendant un délai (téléportation, apparition, descente d'une balade), mesuré à la fin
-- du délai. peak : plus haute WalkSpeed depuis la pose.
type GracePoint = { character: Model, position: Vector3, at: number, peak: number }
local gracePoints: { [Player]: GracePoint } = {}
local TRUST_POLL_SECONDS = 0.25
local KICK_MESSAGE = "Déplacement anormal détecté plusieurs fois : tu as été déconnecté. Reviens quand tu veux !"
-- SEC-E (QA 2026-12-11) : en Studio, une téléportation par la barre de commande ou par MCP (sans NoteTeleport) est
-- ramenée ; l'expulsion y est coupée (retour forcé et avertissement seulement), pour ne pas déconnecter le créateur
-- pendant ses tests. Place publiée : inchangé (Config/Movement.SpeedCheck.KickEnabled).
local KICK_IN_STUDIO = false
-- Coffres v7 : source du bonus du thermos (ItemsV7Service) et dernier bonus lu par joueur.
local bonusSource: ((Player) -> number)? = nil
local bonuses: { [Player]: number } = {}
local BONUS_POLL_SECONDS = 1

-- Seule écriture de WalkSpeed : note aussi la plus haute valeur de la fenêtre (contrôle de vitesse).
local function setWalkSpeed(player: Player, humanoid: Humanoid, speed: number)
	humanoid.WalkSpeed = speed
	peaks[player] = math.max(peaks[player] or 0, speed)
end

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

local function groomerOn(player: Player): boolean
	local list = rides[player]
	return list ~= nil and list.Groomer == math.huge
end

local function contextOf(player: Player, humanoid: Humanoid): MovementRules.MoveContext
	if humanoid.Health <= 0 then
		return "Absent"
	elseif groomerOn(player) then
		return "Groomer"
	elseif humanoid.Sit then
		return "Seated"
	end
	return "OnFoot"
end

-- Outils de déplacement débloqués (lus dans le profil). Aucun n'existe encore : les skis du joueur (chapitre 2) se
-- brancheront ici ; tant que Config/Movement.EarlySpeedUntil vaut nil, le ×2 du début reste disponible de toute façon.
local function unlockedTools(_player: Player): { [string]: boolean }
	return {}
end

local function earlyAvailable(player: Player): boolean
	return MovementRules.EarlySpeedAvailable(unlockedTools(player))
end

local function publishEarly(player: Player)
	local available = earlyAvailable(player)
	if early[player] == true and not available then
		early[player] = false -- outil débloqué : le ×2 du début s'arrête
	end
	local on = early[player] == true
	if player:GetAttribute(ATTR.EarlySpeedOn) ~= on then
		player:SetAttribute(ATTR.EarlySpeedOn, on)
	end
	if player:GetAttribute(ATTR.EarlySpeedAvailable) ~= available then
		player:SetAttribute(ATTR.EarlySpeedAvailable, available)
	end
end

-- Coffres v7 : bonus du thermos (fraction), lu à la source ; 0 sans source ou hors "OnFoot".
local function readBonus(player: Player): number
	local source = bonusSource
	if source == nil then
		return 0
	end
	local ok, value = pcall(source, player)
	if not ok or typeof(value) ~= "number" or value ~= value or value <= 0 or value == math.huge then
		return 0
	end
	return value
end

local function targetSpeed(player: Player, humanoid: Humanoid): number
	local context = contextOf(player, humanoid)
	local skiMode = skiModes[player] or "Foot"
	local bonus = if context == "OnFoot" then bonuses[player] or 0 else 0
	if skiMode == "Skis" and context == "OnFoot" then
		-- Sur skis : plafond du sol relu par le serveur ; ni course, ni boost, ni admin ×2 ; thermos (coffres v7).
		local cap = skiCaps[player] or Movement.Skis.FlatSpeed
		return MovementRules.PotionSpeed(cap, cap, bonus, ItemCapabilities.RideCapPct)
	end
	local earlyOn = early[player] == true and earlyAvailable(player) and skiMode ~= "Carry"
	local plain = MovementRules.WalkSpeed({
		sprint = sprinting[player] == true,
		speedBoost = false,
		context = context,
	})
	local speed = MovementRules.WalkSpeed({
		sprint = sprinting[player] == true,
		speedBoost = boosted[player] == true or earlyOn,
		context = context,
	})
	-- 2026-12-08 : vitesse x2 du menu admin (AdminService, créateur seulement ; attribut posé par le serveur).
	if player:GetAttribute("AdminSpeed") == true then
		speed *= 2
	end
	return MovementRules.PotionSpeed(plain, speed, bonus, ItemCapabilities.WalkCapPct)
end

-- Recalcule la vitesse voulue ; la rampe (boucle de Start) l'atteint en douceur. `instant` : posée tout de suite
-- (réapparition).
local function apply(player: Player, instant: boolean)
	local humanoid = humanoidOf(player)
	if humanoid == nil then
		targets[player] = nil
		return
	end
	local speed = targetSpeed(player, humanoid)
	if humanoid.WalkSpeed == speed then
		targets[player] = nil
	elseif instant then
		targets[player] = nil
		setWalkSpeed(player, humanoid, speed)
	else
		targets[player] = speed
	end
end

-- Un pas de rampe pour chaque transition en cours (aucune écriture sans transition).
local function stepRamps(dt: number)
	local maxDelta = Movement.SpeedRampPerSecond * math.clamp(dt, 0, 3 * Movement.SpeedRampStep)
	for player, target in targets do
		local humanoid = humanoidOf(player)
		if humanoid == nil or player.Parent ~= Players then
			targets[player] = nil
			continue
		end
		local nextSpeed = MovementRules.StepToward(humanoid.WalkSpeed, target, maxDelta)
		if humanoid.WalkSpeed ~= nextSpeed then
			setWalkSpeed(player, humanoid, nextSpeed)
		end
		if nextSpeed == target then
			targets[player] = nil
		end
	end
end

-- U0-B (U0A-03, QA sécurité) : republie aussi EarlySpeedOn / EarlySpeedAvailable (le ×2 du début s'arrête si un outil
-- vient d'être débloqué). À appeler au déblocage d'un outil de déplacement (skis : chapitre 2, à venir) ; appelé
-- aussi au chargement du profil (outils lus dans le profil). Sans écriture si rien ne change.
function MovementService.Refresh(player: Player)
	publishEarly(player)
	apply(player, false)
end

function MovementService.SetSpeedBoost(player: Player, active: boolean)
	boosted[player] = active
	MovementService.Refresh(player)
end

function MovementService.IsSprinting(player: Player): boolean
	return sprinting[player] == true
end

function MovementService.IsEarlySpeedOn(player: Player): boolean
	return early[player] == true and earlyAvailable(player)
end

-- Skis (SkiService) : mode et plafond du sol. Vitesse posée tout de suite à chaque changement (la glisse est déjà
-- douce côté client ; une rampe ici ralentirait l'entrée sur la piste et freinerait net la sortie).
function MovementService.SetSkis(player: Player, mode: SkiMode, cap: number)
	if skiModes[player] == mode and (mode ~= "Skis" or skiCaps[player] == cap) then
		return
	end
	skiModes[player] = mode
	skiCaps[player] = cap
	apply(player, true)
end

function MovementService.GetSkiMode(player: Player): SkiMode
	return skiModes[player] or "Foot"
end

-- S2-1 : retient le point posé par le serveur (racine du personnage actuel), mesuré à la fin du délai. `age` : la pose
-- date de `age` s (descente du télésiège). Sans racine : aucun point (la base repartira du client, comme avant).
local function notePoint(player: Player, position: Vector3?, age: number?)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if character == nil or root == nil or not root:IsA("BasePart") then
		gracePoints[player] = nil
		return
	end
	local at = position or root.Position
	if at.X ~= at.X or at.Y ~= at.Y or at.Z ~= at.Z then
		gracePoints[player] = nil
		return
	end
	local walk = if humanoid then humanoid.WalkSpeed else 0
	gracePoints[player] = {
		character = character,
		position = at,
		at = os.clock() - math.clamp(age or 0, 0, CHECK.KickWindowSeconds),
		peak = math.max(peaks[player] or 0, walk),
	}
end

-- Un service vient de déplacer le personnage (téléportation du jeu) : la fenêtre de contrôle repart de la position
-- posée par le SERVEUR (S2-1), mesurée une fois à la fin de TeleportGraceSeconds (positions du client encore en route).
-- À appeler juste APRÈS le PivotTo.
function MovementService.NoteTeleport(player: Player)
	tracks[player] = nil
	graceUntil[player] = math.max(graceUntil[player] or -math.huge, os.clock() + CHECK.TeleportGraceSeconds)
	notePoint(player, nil, nil)
end

-- SEC-01 : balade connue du SERVEUR (télésiège : ChairRideService ; dameuse : GroomerService ; motoneige :
-- SnowmobileService). on = true : exemptée tant que la balade dure ; false : encore RideGraceSeconds (descente du
-- siège, positions en route), puis contrôle repris depuis la position du moment. Motif "Groomer" : contexte de vitesse
-- (course ignorée), vitesse recalculée à chaque changement (remplace l'écoute de GroomerService.DriveEnded).
-- S2-1 : `landing` (off seulement) : point de descente posé par le serveur, mesuré à la fin du délai ; sans landing, le
-- service qui repose le personnage appelle NoteTeleport (dameuse, motoneige, décrochage du télésiège), sinon la base
-- repartira du client.
function MovementService.SetRideExempt(player: Player, reason: string, on: boolean, landing: SpeedGuardRules.Landing?)
	if not SpeedGuardRules.IsValidReason(reason) then
		return
	end
	local now = os.clock()
	local list = SpeedGuardRules.PruneRides(rides[player], now) or {}
	local wasGroomer = list.Groomer == math.huge
	if on then
		list[reason] = math.huge
	elseif list[reason] ~= nil then
		list[reason] = SpeedGuardRules.RideReleasedUntil(now)
		if landing ~= nil and typeof(landing.position) == "Vector3" and typeof(landing.age) == "number" then
			notePoint(player, landing.position, landing.age)
		else
			gracePoints[player] = nil -- point d'avant la balade périmé
		end
	end
	rides[player] = if next(list) ~= nil then list else nil
	tracks[player] = nil
	if reason == "Groomer" and wasGroomer ~= (on == true) then
		MovementService.Refresh(player)
	end
end

function MovementService.IsRideExempt(player: Player): boolean
	return SpeedGuardRules.IsExempt(rides[player], nil, os.clock())
end

-- S2-1 / S2-2 (QA du lot 8a37d72) : la position vue par le serveur est-elle fiable pour une action contrôlée par la
-- distance ? Vrai si la racine est ancrée par le serveur (dameuse, motoneige : le serveur la déplace). Sinon faux pendant
-- une balade (télésiège : le client peut quitter son siège ~20 % du temps), pendant un délai (téléportation,
-- apparition, descente), tant que la mesure de fin de délai n'est pas faite, et pendant le recalage qui suit un retour
-- forcé (le client n'a pas encore reçu sa position).
function MovementService.IsPositionTrusted(player: Player): boolean
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root ~= nil and root:IsA("BasePart") and root.Anchored then
		-- Racine ancrée par le SERVEUR (dameuse, motoneige, cinématique ; l'ancrage posé par un client ne se réplique
		-- pas) : sa position est celle que le serveur a posée.
		return true
	end
	local now = os.clock()
	if SpeedGuardRules.IsExempt(rides[player], graceUntil[player], now) then
		return false
	end
	if not CHECK.Enabled then
		return true
	end
	local point = gracePoints[player]
	if point ~= nil and point.character == player.Character then
		return false
	end
	local track = tracks[player]
	return track == nil or now >= track.guard.settleUntil
end

-- Attend (yield) une position fiable, au plus TrustWaitSeconds (Remotes contrôlées par la distance : un joueur honnête
-- qui vient d'être déplacé ou de descendre du télésiège est servi un peu plus tard au lieu d'être refusé). Faux si le
-- délai passe ou si le joueur part.
function MovementService.WaitPositionTrusted(player: Player): boolean
	local deadline = os.clock() + CHECK.TrustWaitSeconds
	while not MovementService.IsPositionTrusted(player) do
		if player.Parent ~= Players or os.clock() >= deadline then
			return false
		end
		task.wait(TRUST_POLL_SECONDS)
	end
	return player.Parent == Players
end

-- Remplace GroomerService.IsDriving dans ce service (SEC-01 : sans require de GroomerService).
function MovementService.IsGroomerDriving(player: Player): boolean
	return groomerOn(player)
end

function MovementService.GetAnomalies(): { [string]: number }
	return table.clone(anomalies)
end

-- Coffres v7 : source du bonus du thermos (ItemsV7Service). nil la retire (bonus 0 au prochain relevé).
function MovementService.SetSpeedBonusSource(source: ((Player) -> number)?)
	bonusSource = source
end

function MovementService.GetSpeedBonus(player: Player): number
	return bonuses[player] or 0
end

-- Relevé du bonus du thermos : recalcule la vitesse seulement si le bonus a changé.
local function pollBonuses()
	for _, player in Players:GetPlayers() do
		local bonus = readBonus(player)
		if (bonuses[player] or 0) ~= bonus then
			bonuses[player] = if bonus > 0 then bonus else nil
			apply(player, false)
		end
	end
end

-- ===== Contrôle de la vitesse réelle =====

-- SEC-01 : seules les décisions du SERVEUR exemptent (mort, racine ancrée par le serveur, balade connue, délai après
-- une téléportation ou l'apparition) ; Humanoid.Sit et PlatformStand, posés par le client, n'exemptent plus.
local function exempt(player: Player, humanoid: Humanoid, root: BasePart, now: number): boolean
	return humanoid.Health <= 0 or root.Anchored or SpeedGuardRules.IsExempt(rides[player], graceUntil[player], now)
end

local function newTrack(character: Model, position: Vector3, now: number, previous: Track?): Track
	return {
		character = character,
		at = now,
		position = position,
		anchor = position,
		guard = SpeedGuardRules.New(),
		warnedAt = if previous then previous.warnedAt else -math.huge,
	}
end

-- Retour forcé compté pour l'expulsion. Retours gardés par joueur : un nouveau personnage ne remet pas le compteur à
-- zéro. Renvoie (expulser ?, nouvel état du garde).
local function recordPull(player: Player, guard: SpeedGuardRules.Guard, now: number): (boolean, SpeedGuardRules.Guard)
	local history = table.clone(guard)
	history.pulls = pullHistory[player] or {}
	local kick, nextGuard = SpeedGuardRules.AfterPull(history, now)
	pullHistory[player] = nextGuard.pulls
	return kick, nextGuard
end

-- Expulsion après `count` retours forcés (en Studio : warn et compteur seulement, SEC-E).
local function kickFor(player: Player, count: number)
	if RunService:IsStudio() and not KICK_IN_STUDIO then
		anomalies.speedKickStudio += 1
		warn(
			`[Movement] {player.Name} ({player.UserId}) : {count} retours forcés en {CHECK.KickWindowSeconds} s `
				.. "(Studio : expulsion coupée, SEC-E ; en ligne, ce serait une expulsion)"
		)
		return
	end
	anomalies.speedKicked += 1
	warn(`[Movement] {player.Name} ({player.UserId}) expulsé : {count} retours forcés en {CHECK.KickWindowSeconds} s`)
	player:Kick(KICK_MESSAGE)
end

-- Retour forcé à la dernière position correcte. Verdict "Settle" : recalage pendant PullSettleSeconds après un retour
-- (le client n'a pas encore reçu sa position), rien de compté ; sinon vrai retour (compté pour l'expulsion, sauf pardon).
local function pullBack(
	player: Player,
	character: Model,
	root: BasePart,
	track: Track,
	now: number,
	verdict: SpeedGuardRules.Verdict
)
	local back = track.anchor
	character:PivotTo(CFrame.new(back) * root.CFrame.Rotation)
	root.AssemblyLinearVelocity = Vector3.zero
	track.position = back
	if verdict == "Settle" then
		anomalies.speedSettle += 1
		return
	end
	-- SEC-A4 : 1er retour après un décrochage du télésiège (le saut d'un client qui reprend après un gel) : ramené et
	-- recalé, pas compté une 2e fois. S3-2 : un "Jump" seulement, au plus ReturnPardonMax par KickWindowSeconds.
	local open = SpeedGuardRules.IsPardoned(pardonUntil[player], now)
	local pardoned, kept = SpeedGuardRules.TakePardon(verdict, pardonUntil[player], pardons[player], now)
	pardons[player] = if #kept > 0 then kept else nil
	if pardoned then
		pardonUntil[player] = nil
		anomalies.speedPardoned += 1
		track.guard = SpeedGuardRules.Pardon(track.guard, now)
		return
	elseif open then
		anomalies.speedPardonDenied += 1
	end
	local kick, guard = recordPull(player, track.guard, now)
	track.guard = guard
	if now - track.warnedAt >= WARN_INTERVAL then
		track.warnedAt = now
		warn(
			`[Movement] {player.Name} ({player.UserId}) plus rapide que permis : ramené ({#guard.pulls} retour(s) en `
				.. `{CHECK.KickWindowSeconds} s)`
		)
	end
	if kick then
		kickFor(player, #guard.pulls)
	end
end

-- SEC-A2 (QA du 2026-12-11) : un service a ramené le joueur de force hors d'une balade (télésiège : décroché du siège).
-- `counted` : compté dans le même historique que les retours du contrôle de vitesse ; une boucle « embarquer, filer,
-- être ramené » mène à l'expulsion (KickAfterPulls en KickWindowSeconds, coupée en Studio). false (SEC-A4 / SEC-A5,
-- QA du lot 161f876) : gel du réseau ou client resté en gare, ramené sans être compté. Dans les 2 cas, le 1er retour
-- du contrôle de vitesse dans ReturnPardonSeconds est pardonné : le saut du client qui reprend après le gel ne compte
-- pas une 2e fois. Ne déplace rien (le service l'a fait et appelle NoteTeleport).
function MovementService.NoteForcedReturn(player: Player, reason: string, counted: boolean)
	if not SpeedGuardRules.IsValidReason(reason) then
		return
	end
	local now = os.clock()
	pardonUntil[player] = SpeedGuardRules.PardonUntil(now)
	if not counted then
		anomalies.rideStalledReturn += 1
		return
	end
	anomalies.rideForcedReturn += 1
	local kick, guard = recordPull(player, SpeedGuardRules.New(), now)
	if kick then
		kickFor(player, #guard.pulls)
	end
end

-- S2-1 : fin d'un délai. Une seule mesure depuis le point posé par le serveur ; au-delà de la marge, ramené à ce point
-- SANS être compté, puis recalé PullSettleSeconds (un client honnête en retard reçoit sa position entre-temps).
local function endGrace(
	player: Player,
	character: Model,
	root: BasePart,
	point: GracePoint,
	position: Vector3,
	now: number,
	previous: Track?
)
	local delta = position - point.position
	local within = SpeedGuardRules.WithinGrace({
		horizontal = (delta * HORIZONTAL).Magnitude,
		rise = delta.Y,
		seconds = now - point.at,
		allowedSpeed = point.peak,
	})
	if within then
		tracks[player] = newTrack(character, position, now, previous)
		return
	end
	character:PivotTo(CFrame.new(point.position) * root.CFrame.Rotation)
	root.AssemblyLinearVelocity = Vector3.zero
	local track = newTrack(character, point.position, now, previous)
	track.guard = SpeedGuardRules.Pardon(track.guard, now) -- recalage seulement : aucun retour noté
	tracks[player] = track
	anomalies.speedGraceReturn += 1
	if now - track.warnedAt >= WARN_INTERVAL then
		track.warnedAt = now
		warn(
			`[Movement] {player.Name} ({player.UserId}) loin du point posé par le serveur à la fin d'un délai `
				.. `({math.round(delta.Magnitude)} studs) : ramené, non compté`
		)
	end
end

local function checkPlayer(player: Player, now: number)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if character == nil or humanoid == nil or root == nil or not root:IsA("BasePart") then
		tracks[player] = nil
		return
	end
	local walk = humanoid.WalkSpeed
	local peak = math.max(peaks[player] or 0, walk)
	peaks[player] = walk -- la fenêtre suivante repart de la valeur actuelle
	local track = tracks[player]
	local position = root.Position
	local point = gracePoints[player]
	if point ~= nil and point.character ~= character then
		gracePoints[player] = nil
		point = nil
	end
	if exempt(player, humanoid, root, now) then
		-- S2-1 : pendant le délai, la base n'est PAS reprise du client ; le point posé par le serveur attend la fin du délai.
		if point ~= nil then
			point.peak = math.max(point.peak, peak)
			if root.Anchored then
				-- Racine ancrée par le serveur (cinématique) : sa position est celle du serveur.
				point.position = position
				point.at = now
			end
		end
		tracks[player] = newTrack(character, position, now, track)
		return
	end
	if point ~= nil then
		gracePoints[player] = nil
		endGrace(player, character, root, point, position, now, track)
		return
	end
	if track == nil or track.character ~= character then
		tracks[player] = newTrack(character, position, now, track)
		return
	end
	local delta = position - track.position
	local horizontal = (delta * HORIZONTAL).Magnitude
	local seconds = now - track.at
	local verdict, guard = SpeedGuardRules.Step(track.guard, {
		horizontal = horizontal,
		rise = delta.Y,
		seconds = seconds,
		allowedSpeed = peak,
		now = now,
	})
	track.guard = guard
	track.at = now
	track.position = position
	if verdict == "Ok" then
		track.anchor = position
		return
	end
	local flat, climb = SpeedGuardRules.Allowances(peak, seconds)
	if delta.Y > climb and horizontal <= flat then
		anomalies.speedClimb += 1 -- excès dû à la montée seule (vol)
	end
	if verdict == "Over" then
		anomalies.speedOver += 1
		return
	elseif verdict == "Jump" then
		anomalies.speedJump += 1
		if not CHECK.PullOnJump then
			track.anchor = position -- drapeau coupé : comportement d'avant SEC-01 (base reprise, pas de faute)
			return
		end
		anomalies.speedJumpPulled += 1
	elseif verdict == "Pull" then
		anomalies.speedOver += 1
		anomalies.speedPulled += 1
	end
	pullBack(player, character, root, track, now, verdict)
end

local function checkSpeeds()
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		checkPlayer(player, now)
	end
end

local function onSprintSet(player: Player, onArg: unknown)
	sprinting[player] = onArg == true -- schéma déjà vérifié par Net (un booléen)
	MovementService.Refresh(player)
end

local function onEarlySpeedSet(player: Player, onArg: unknown)
	-- Schéma déjà vérifié par Net (un booléen) ; activation refusée si le ×2 du début n'est plus disponible.
	early[player] = onArg == true and earlyAvailable(player)
	publishEarly(player)
	MovementService.Refresh(player)
end

local function onCharacterAdded(player: Player, character: Model)
	sprinting[player] = false
	targets[player] = nil
	tracks[player] = nil
	-- SEC-01 : l'apparition puis la pose au point d'apparition (ValleyService) ne sont jamais une faute.
	graceUntil[player] = os.clock() + CHECK.SpawnGraceSeconds
	-- S2-1 : point d'apparition posé par le serveur (la réapparition par le bouton Réinitialiser ne garde plus une
	-- téléportation faite pendant le délai). ValleyService le remplace par NoteTeleport après sa propre pose.
	gracePoints[player] = nil
	local function markSpawn()
		local point = gracePoints[player]
		if player.Character == character and (point == nil or point.character ~= character) then
			notePoint(player, nil, nil)
		end
	end
	if character:FindFirstChild("HumanoidRootPart") then
		markSpawn()
	end
	task.spawn(function()
		local humanoid = character:WaitForChild("Humanoid", HUMANOID_WAIT_SECONDS)
		if humanoid and humanoid:IsA("Humanoid") and player.Character == character then
			apply(player, true)
		end
		if player.Character == character and character:FindFirstChild("HumanoidRootPart") then
			markSpawn()
		end
	end)
end

local function watch(player: Player)
	publishEarly(player)
	player.CharacterAdded:Connect(function(character: Model)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end

function MovementService.Init() end

function MovementService.Start()
	Net.OnServerEvent(Network.Names.SprintSet, MovementRules.IsValidSprintRequest, onSprintSet)
	Net.OnServerEvent(Network.Names.EarlySpeedSet, MovementRules.IsValidEarlySpeedRequest, onEarlySpeedSet)
	-- U0-B (U0A-03) : outils débloqués lus dans le profil dès qu'il est chargé (attributs du ×2 du début à jour).
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		MovementService.Refresh(player)
	end)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		sprinting[player] = nil
		boosted[player] = nil
		early[player] = nil
		targets[player] = nil
		skiModes[player] = nil
		skiCaps[player] = nil
		peaks[player] = nil
		tracks[player] = nil
		bonuses[player] = nil
		rides[player] = nil
		graceUntil[player] = nil
		pullHistory[player] = nil
		pardonUntil[player] = nil
		pardons[player] = nil
		gracePoints[player] = nil
	end)
	-- Coffres v7 : thermos de vitesse (début, fin, course), un relevé par seconde.
	task.spawn(function()
		while true do
			task.wait(BONUS_POLL_SECONDS)
			local ok, err = pcall(pollBonuses)
			if not ok then
				warn(`[Movement] Thermos : {err}`)
			end
		end
	end)
	-- Rampe : un pas toutes les SpeedRampStep s ; la table est vide hors transition (coût nul).
	task.spawn(function()
		while true do
			local dt = task.wait(Movement.SpeedRampStep)
			local ok, err = pcall(stepRamps, dt)
			if not ok then
				warn(`[Movement] Rampe : {err}`)
			end
		end
	end)
	-- Contrôle de la vitesse réelle (lot des skis) : une mesure par joueur toutes les WindowSeconds s.
	if CHECK.Enabled then
		task.spawn(function()
			while true do
				task.wait(CHECK.WindowSeconds)
				local ok, err = pcall(checkSpeeds)
				if not ok then
					warn(`[Movement] Contrôle de vitesse : {err}`)
				end
			end
		end)
	end
end

return MovementService
