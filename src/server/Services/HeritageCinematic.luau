--!strict
-- HeritageCinematic (serveur) : ordre de lancement de la cinématique « L'héritage d'Émile » (DEC-109) après la grande réparation du téléski (DEC-108) ; « déjà vu » écrit et sauvegardé AVANT l'ordre (risques 8 et 9). Propriétaire : lead-luau-developer.
--
-- U1 (2026-12-09, DEC-108, DEC-110 technique 1) : la grande réparation est JOUÉE. La plaque 3/3 « Gare » (TBar6,
-- PadService) met la réparation EN ATTENTE (attribut Player HeritageBoltPending, OnRepairPadBought) ; le joueur serre le
-- dernier boulon (grand bouton maintenu, Controllers/HeritageBoltController) et envoie l'intention HeritageBolt (aucun
-- argument). Repair(player) : « Heritage » marqué vu (ce qui RESTAURE le téléski : HeritageLiftRules.IsRestored), décor
-- refait (LiftService.RefreshHeritage), sauvegarde ATTENDUE, puis ProgressEvent « HeritageRepaired » (count = lanternes)
-- et, HeritageBoltRules.LampTimes(count) secondes plus tard (lanternes allumées une à une chez le client), l'ordre de la
-- cinématique. Un départ pendant les lanternes ne perd rien (déjà réparé et sauvegardé ; cinématique revue au journal).
-- La plaque 2/3 « Câble » (TBar8) déclenche Prepare (préchargement).
-- DEC-145 (2026-12-11, nouveau début seulement : Utilities/NewStartLayout.IsOn()) : la réparation jouée est le
-- DÉCLENCHEUR de « L'héritage ». En attente dès le café acheté, tant que le téléski (OpenTBar) n'est pas accordé et que
-- « Heritage » n'est pas vu (NewStartProgression.BoltPending) ; proposée à la gare aval de la ligne FIXE
-- (NewStartLayout.LiftBottomStuds : le téléski n'existe pas encore, aucune lanterne à allumer). Après l'ordre de la
-- cinématique, le signal Repaired part (NewStartService : session « lancée », repli « cinématiques désactivées »,
-- téléski accordé à la fin). Drapeau éteint : règle de la plaque TBar6, inchangée.
--
-- Contrat d'origine (Play, gardé pour MET_Debug « HeritageCinematic { real = true } ») :
--   1. le service de la quête RÉPARE le téléski (état du monde, argent, sauvegarde de ses propres données) ;
--   2. puis appelle HeritageCinematic.Play(player) : ici, « déjà vu » est écrit (CinematicService.MarkSeen), la
--      sauvegarde est demandée et ATTENDUE (PlayerDataService.SaveAsync), et seulement ensuite l'ordre part au client
--      (ProgressEvent { kind = "HeritageCinematic" }). Passer, fermer le jeu ou perdre la connexion pendant la
--      cinématique ne change rien : tout est déjà réparé et sauvegardé, et elle n'est jamais relancée au retour (on la
--      revoit depuis le journal, côté client : CinematicController.ReplayHeritage).
--   Prepare(player) : à l'étape 2 de la quête (préchargement de la musique, des gestes et du décor chez le client).
-- Aucune Remote nouvelle : ProgressEvent existant (Types/Refonte : HeritagePrepare, HeritageCinematic, HeritageProbe).
-- La cinématique ne décide de rien : le client ne renvoie qu'un accusé de mesure (CinematicSeen, TelemetryService).
--
-- API publique (serveur) :
--   HeritageCinematic.Play(player, force?): boolean   -- yield (sauvegarde) ; faux si profil absent ou déjà vue (sauf force)
--   HeritageCinematic.Prepare(player)
--   HeritageCinematic.Repair(player): (boolean, string?)  -- yield ; dernier boulon serré (Remote HeritageBolt, MET_Debug)
--   HeritageCinematic.OnRepairPadBought(player)          -- PadService : plaque TBar6 payée (réparation en attente)
--   HeritageCinematic.OnPadBought(player, padId)         -- PadService : TBar6 (en attente) ou TBar8 (préchargement)
--   HeritageCinematic.DebugPlay(player, options): boolean  -- Studio seulement (MET_Debug « HeritageCinematic »)
--   HeritageCinematic.RefreshPending(player)             -- attribut HeritageBoltPending relu (PadService, NewStartService)
--   HeritageCinematic.RepairForDebug(player): (boolean, string?)  -- Studio : réparation sans contrôle de distance
--   HeritageCinematic.Repaired : Signal<(Player)>         -- DEC-145 : ordre de la cinématique envoyé après la réparation
--   HeritageCinematic.DebugProbe(player): boolean          -- Studio seulement (MET_Debug « HeritageProbe »)
-- DEC-163 (audit des débuts, 2026-12-12) : la scène ne coupe pas l'argent (VisitorService continue : arrivées, part
-- automatique). Bilan : fenêtre ouverte à l'ordre de la cinématique (Repair, Play ; jamais DebugPlay), crédits comptés
-- par EconomyService.BalanceChanged, fermée à l'accusé de fin (CinematicService.SeenReceived « Heritage » : finie,
-- passée, désactivée) ; total > 0 -> ProgressEvent { kind = "SceneEarnings", cents } (affichage :
-- Controllers/SceneEarningsController). Règles pures : Utilities/SceneEarningsRules (une seule fois, fenêtre de 180 s).
-- Monde : Play (et DebugPlay, pour la session) passe le téléski de Steve à son état restauré AVANT l'ordre de lancement
-- (LiftService.RefreshHeritage) : le décor du plan 6 existe dans le monde quand le joueur réapparaît.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local HeritageBoltRules = require(Shared.Utilities.HeritageBoltRules)
local HeritageConfig = require(Shared.Config.HeritageCinematic)
local HeritageLiftRules = require(Shared.Utilities.HeritageLiftRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local NewStartProgression = require(Shared.Utilities.NewStartProgression)
local OwnedRun = require(Shared.Utilities.OwnedRun)
local PadRules = require(Shared.Utilities.PadRules)
local SceneEarningsRules = require(Shared.Utilities.SceneEarningsRules)
local Signal = require(Shared.Utilities.Signal)
local World = require(Shared.Config.World)

local HandsOnRules = require(Shared.Utilities.HandsOnRules)

local CinematicService = require(script.Parent.CinematicService)
local FeatureGate = require(script.Parent.FeatureGate)
local EconomyService = require(script.Parent.EconomyService)
local LiftService = require(script.Parent.LiftService)
local MovementService = require(script.Parent.MovementService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ValleyService = require(script.Parent.ValleyService)

local PATTR = ClientContract.PlayerAttributes

local HeritageCinematic = {}

-- DEC-145 : ordre de « L'héritage » envoyé à la fin de la réparation jouée (écouté par NewStartService).
HeritageCinematic.Repaired = Signal.new() :: Signal.Signal<Player>

-- Réparation en cours (entre l'intention et l'ordre de la cinématique) : une 2e intention est ignorée. SEC-07 : jeton
-- de la réparation en cours (OwnedRun), remis à nil dans tous les cas, erreur comprise.
local repairing: { [Player]: OwnedRun.Token } = {}
local refusals: { [string]: number } = {}
-- DEC-163 : argent crédité pendant la scène (de l'ordre à l'accusé de fin), par joueur.
local sceneWindows: { [Player]: SceneEarningsRules.Window } = {}

local function fire(player: Player, event: { [string]: any })
	Net.FireClient(Network.Names.ProgressEvent, player, event)
end

-- Ordre de la cinématique : nouvelle fenêtre (une précédente non fermée est abandonnée, jamais additionnée).
local function openSceneWindow(player: Player)
	sceneWindows[player] = SceneEarningsRules.Open(os.clock())
end

-- Accusé de fin reçu : bilan envoyé une seule fois (fenêtre retirée avant l'envoi), rien pour 0.
local function closeSceneWindow(player: Player)
	local window = sceneWindows[player]
	if window == nil then
		return
	end
	sceneWindows[player] = nil
	local cents = SceneEarningsRules.Close(window, os.clock())
	print(`[HeritageCinematic] {player.UserId} : {cents} crédité(s) pendant la scène`)
	if SceneEarningsRules.ShouldShow(cents) and player.Parent ~= nil then
		fire(player, { kind = "SceneEarnings", cents = cents })
	end
end

local function pendingOf(player: Player): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end
	local data = profile.Data
	local onboarding = (data :: any).onboarding
	if NewStartLayout.IsOn() and FeatureGate.IsOn("HandsOnStart", player) then
		-- Nouvelle boucle du début (Features.HandsOnStart éteint par défaut ; ordre du créateur du 17/12) : la
		-- réparation est proposée TOUT DE SUITE (sans attendre le café), tant qu'elle n'est pas faite.
		return HandsOnRules.BoltPending({
			awakening = onboarding ~= nil and PadRules.IsActive(onboarding),
			heritageSeen = CinematicService.HasSeen(player, HeritageConfig.SeenId),
			liftGranted = onboarding ~= nil and onboarding.pads[NewStartProgression.GrantPad] ~= nil,
		})
	end
	if NewStartLayout.IsOn() then
		-- DEC-145 : après le café, avant le téléski (« Heritage » vu = réparation faite, écrit par repair()).
		return NewStartProgression.BoltPending({
			on = true,
			awakening = onboarding ~= nil and PadRules.IsActive(onboarding),
			pads = if onboarding then onboarding.pads else nil,
			heritageSeen = CinematicService.HasSeen(player, HeritageConfig.SeenId),
		})
	end
	return HeritageLiftRules.RepairPending(data.cinematicsSeen, if onboarding then onboarding.pads else nil)
end

-- Attribut HeritageBoltPending : true en attente, absent sinon (relu au chargement et après chaque changement).
local function publishPending(player: Player)
	player:SetAttribute(PATTR.HeritageBoltPending, if pendingOf(player) then true else nil)
end

function HeritageCinematic.Prepare(player: Player)
	if PlayerDataService.GetProfile(player) ~= nil then
		fire(player, { kind = "HeritagePrepare" })
	end
end

function HeritageCinematic.Play(player: Player, force: boolean?): boolean
	if PlayerDataService.GetProfile(player) == nil then
		return false
	end
	if CinematicService.HasSeen(player, HeritageConfig.SeenId) and force ~= true then
		return false
	end
	CinematicService.MarkSeen(player, HeritageConfig.SeenId)
	-- 2026-12-09 (retour du créateur) : le téléski de Steve passe à son état restauré AVANT l'ordre (poulie, cabane,
	-- lanternes, pylônes : Utilities/HeritageLiftRules) ; la cinématique le filme au plan 6 et il reste ensuite.
	local refreshed, why = LiftService.RefreshHeritage(player)
	if not refreshed and not (why == "NoLift" and NewStartLayout.IsOn()) then
		-- Nouveau début (lot 4) : le téléski n'existe pas encore (accordé à la fin de la cinématique) : "NoLift" attendu.
		-- LiftService journalise l'échec (anomalie heritageRefresh) et refait une tentative 2 s plus tard.
		warn(`[HeritageCinematic] téléski de Steve non restauré avant la cinématique pour {player.UserId} : {why}`)
	end
	publishPending(player)
	local saved = PlayerDataService.SaveAsync(player)
	if not saved then
		-- La sauvegarde automatique reprendra « déjà vu » (MarkDirty) ; la cinématique se joue quand même.
		warn(`[HeritageCinematic] sauvegarde avant lancement non confirmée pour {player.UserId}`)
	end
	if player.Parent == nil then
		return false
	end
	openSceneWindow(player)
	fire(player, { kind = "HeritageCinematic" })
	return true
end

-- ===== Réparation jouée (U1, DEC-110 technique 1) =====

local function refuse(reason: string): (boolean, string?)
	refusals[reason] = (refusals[reason] or 0) + 1
	return false, reason
end

-- Nombre de lanternes de la ligne restaurée (celles du décor : HeritageLiftRules.LampPlaces), 0 si le modèle manque.
local function lampCount(player: Player): number
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return 0
	end
	local id = HeritageLiftRules.HeritageLiftId(profile.Data.station.lifts)
	local model = if id then LiftService.GetModel(player, id) else nil
	local kit = if model then model:FindFirstChild(HeritageLiftRules.KitFolder) else nil
	if kit == nil then
		return 0
	end
	local count = 0
	for _, child in kit:GetChildren() do
		if string.sub(child.Name, 1, #HeritageLiftRules.LampPrefix) == HeritageLiftRules.LampPrefix then
			count += 1
		end
	end
	return math.min(count, HeritageBoltRules.Tuning.MaxLamps)
end

-- Plaque payée par PadService : TBar6 -> réparation en attente (bouton) ; TBar8 -> préchargement de la cinématique.
function HeritageCinematic.OnPadBought(player: Player, padId: string)
	if padId == HeritageLiftRules.RepairPad then
		HeritageCinematic.OnRepairPadBought(player)
	elseif padId == HeritageLiftRules.PreparePad then
		HeritageCinematic.Prepare(player)
	end
end

function HeritageCinematic.OnRepairPadBought(player: Player)
	publishPending(player)
	if pendingOf(player) then
		HeritageCinematic.Prepare(player) -- au cas où la plaque 2/3 a été achetée dans une autre session
	end
end

-- Dernier boulon serré. Ordre sûr : « Heritage » vu (= téléski restauré) -> décor refait -> sauvegarde ATTENDUE ->
-- annonce des lanternes -> ordre de la cinématique. Refus : "NotLoaded", "Busy", "NotPending", "NotOwner", "SeenFull",
-- "Left", "Error" (SEC-07 : erreur journalisée, réparation libérée).
local function repair(player: Player, token: OwnedRun.Token): (boolean, string?)
	if PlayerDataService.GetProfile(player) == nil then
		return refuse("NotLoaded")
	end
	if repairing[player] then
		return refuse("Busy")
	end
	if not pendingOf(player) then
		publishPending(player)
		return refuse("NotPending")
	end
	if ValleyService.GetValleyIndex(player) == nil or not ValleyService.IsOccupiedBy(player) then
		return refuse("NotOwner")
	end
	repairing[player] = token
	CinematicService.MarkSeen(player, HeritageConfig.SeenId)
	if pendingOf(player) then
		-- « Déjà vu » refusé (ensemble plein, Limits.SchemaMaxCinematics) : rien n'a changé, le bouton reste proposé.
		repairing[player] = nil
		return refuse("SeenFull")
	end
	local refreshed, why = LiftService.RefreshHeritage(player)
	if not refreshed and not (why == "NoLift" and NewStartLayout.IsOn()) then
		-- Nouveau début (DEC-145) : le téléski n'existe pas encore (accordé à la fin de la cinématique) : "NoLift" attendu.
		-- Restauration acquise (sauvegardée plus bas) ; LiftService refait une tentative 2 s plus tard. Les lanternes du
		-- client attendent le modèle restauré jusqu'à 3 s (HeritageBoltController) ; sinon la cinématique part quand même.
		warn(`[HeritageCinematic] {player.UserId} : téléski non reconstruit tout de suite après le boulon : {why}`)
	end
	publishPending(player)
	print(`[HeritageCinematic] {player.UserId} serre le dernier boulon : téléski de Steve restauré`)
	local saved = PlayerDataService.SaveAsync(player)
	if not saved then
		warn(`[HeritageCinematic] sauvegarde après la réparation non confirmée pour {player.UserId}`)
	end
	if player.Parent == nil then
		repairing[player] = nil
		return refuse("Left")
	end
	local count = lampCount(player)
	fire(player, { kind = "HeritageRepaired", count = count })
	if FeatureGate.IsOn("HandsOnStart", player) then
		-- Nouvelle boucle du début : la réparation joue son plan rapproché chez le client
		-- (Controllers/HandsOnRepairController) et NE lance PAS « L'héritage » (aucun ordre, aucune fenêtre de bilan).
		-- Le signal part quand même : NewStartService accorde le téléski dès que la piste existe.
		repairing[player] = nil
		print(`[HeritageCinematic] {player.UserId} : boucle à la main, cinématique « L'héritage » non lancée`)
		HeritageCinematic.Repaired:Fire(player)
		return true, nil
	end
	local _, total = HeritageBoltRules.LampTimes(count)
	task.wait(total)
	repairing[player] = nil
	if player.Parent == nil then
		return true, nil -- réparé et sauvegardé ; la cinématique se revoit depuis le journal
	end
	openSceneWindow(player)
	fire(player, { kind = "HeritageCinematic" })
	HeritageCinematic.Repaired:Fire(player)
	return true, nil
end

-- SEC-07 (audit anti-triche du 2026-12-11) : la réparation tourne sous pcall (OwnedRun) ; quoi qu'il arrive, la marque
-- « en cours » est remise à nil (sinon toute nouvelle intention répondait « Busy » jusqu'au départ du joueur).
function HeritageCinematic.Repair(player: Player): (boolean, string?)
	local ran, ok, refusal, err = OwnedRun.Call(repairing, player, function(token: OwnedRun.Token): (boolean, string?)
		return repair(player, token)
	end)
	if not ran then
		warn(`[HeritageCinematic] {player.UserId} : erreur pendant la réparation, réparation libérée : {err}`)
		return refuse("Error")
	end
	return ok, refusal
end

function HeritageCinematic.GetRefusals(): { [string]: number }
	return table.clone(refusals)
end

-- Remote HeritageBolt (seau et validation déjà passés par Net) : la réparation attend la sauvegarde et les lanternes,
-- dans son propre fil (le gestionnaire rend la main tout de suite).
-- QA m1 : le joueur est près de la gare aval de SON téléski de Steve (positions du serveur ; le client montre le bouton
-- à ButtonDistance studs). Sans personnage ou sans téléski : refusé (le client renvoie toutes les 6 s).
local function nearBottom(player: Player): boolean
	local here = ValleyService.GetCharacterLocal(player)
	-- DEC-145 : nouveau début, gare aval de la ligne FIXE (le téléski n'existe pas encore pendant l'attente).
	local fixedBottom = NewStartLayout.LiftBottomStuds(World.StudsPerMeter)
	if fixedBottom then
		return HeritageLiftRules.InBoltReach(here, fixedBottom, HeritageBoltRules.Tuning.ButtonDistance)
	end
	local lifts = LiftService.Describe(player)
	if lifts == nil then
		return false
	end
	local id = HeritageLiftRules.HeritageLiftId(lifts)
	for _, lift in lifts do
		if lift.id == id then
			return HeritageLiftRules.InBoltReach(here, lift.bottom, HeritageBoltRules.Tuning.ButtonDistance)
		end
	end
	return false
end

-- Tâche facultative « resserrer un boulon » (Services/StartGoalsService), une fois le téléski réparé : même intention,
-- même contrôle de distance.
local boltTask: ((Player) -> ())? = nil
function HeritageCinematic.SetBoltTask(callback: (Player) -> ())
	boltTask = callback
end

local function onBolt(player: Player)
	local extra = boltTask
	if extra and PlayerDataService.GetProfile(player) ~= nil and not pendingOf(player) then
		if MovementService.WaitPositionTrusted(player) and nearBottom(player) then
			extra(player)
		end
		return
	end
	-- S2-1 / S2-2 (QA du lot 8a37d72) : distance mesurée sur une position fiable (attente courte après un déplacement).
	if
		PlayerDataService.GetProfile(player) ~= nil
		and pendingOf(player)
		and not (MovementService.WaitPositionTrusted(player) and nearBottom(player))
	then
		refuse("TooFar")
		return
	end
	task.spawn(HeritageCinematic.Repair, player)
end

-- Attribut HeritageBoltPending relu (achat d'une plaque, téléski accordé, drapeau NewStart changé en Studio).
function HeritageCinematic.RefreshPending(player: Player)
	local was = player:GetAttribute(PATTR.HeritageBoltPending) == true
	publishPending(player)
	if NewStartLayout.IsOn() and not was and pendingOf(player) and not FeatureGate.IsOn("HandsOnStart", player) then
		HeritageCinematic.Prepare(player) -- DEC-145 : préchargement dès que la réparation est proposée (café acheté)
	end
end

-- MET_Debug « RepairLift » (Studio) : même réparation que l'intention HeritageBolt, sans contrôle de distance ni seau.
-- Refus : ceux de Repair ("NotPending" : café non acheté, téléski déjà accordé ou « L'héritage » déjà vue).
function HeritageCinematic.RepairForDebug(player: Player): (boolean, string?)
	if not RunService:IsStudio() then
		return false, "Studio"
	end
	if not pendingOf(player) then
		publishPending(player)
		return false, "NotPending"
	end
	task.spawn(HeritageCinematic.Repair, player)
	return true, nil
end

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if PlayerDataService.GetProfile(player) ~= profile then
		return
	end
	publishPending(player)
end

function HeritageCinematic.Init() end

function HeritageCinematic.Start()
	-- DEC-163 : connectés AVANT tout yield (Start est lancé avant NewStartService, StoryService et WelcomeService) : une
	-- prime versée par leurs propres écouteurs de l'accusé arrive après la fermeture et n'entre pas dans le bilan.
	EconomyService.BalanceChanged:Connect(function(player: Player, _balance: number, delta: number, _reason: string)
		local window = sceneWindows[player]
		if window then
			SceneEarningsRules.Add(window, delta, os.clock())
		end
	end)
	CinematicService.SeenReceived:Connect(function(player: Player, id: string)
		if id == HeritageConfig.SeenId then
			closeSceneWindow(player)
		end
	end)
	Net.OnServerEvent(Network.Names.HeritageBolt, HeritageBoltRules.ValidBoltArgs, onBolt)
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	-- Nouvelle boucle du début : interrupteur changé en Studio (MET_Debug), l'attente de la réparation est relue.
	FeatureGate.Changed:Connect(function(feature: FeatureGate.Feature, player: Player)
		if feature == "HandsOnStart" and player.Parent ~= nil then
			publishPending(player)
		end
	end)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		repairing[player] = nil
		sceneWindows[player] = nil
	end)
end

-- Studio seulement : lance la cinématique sans la quête et sans rien écrire (options : skipAt 1..6, slowAudio,
-- aspect "4:3" | "16:9" | "19.5:9", short, anims). Le client ne lit ces options qu'en Studio. Le téléski de Steve est
-- montré restauré pour la SESSION (aperçu, LiftService.RefreshHeritage(player, true)) : il disparaît au prochain
-- chargement si la grande réparation n'est pas faite (option `real` de MET_Debug : vraie réparation sauvegardée).
function HeritageCinematic.DebugPlay(player: Player, options: { [string]: any }?): boolean
	if not RunService:IsStudio() then
		return false
	end
	LiftService.RefreshHeritage(player, true)
	local raw = options or {}
	fire(player, {
		kind = "HeritageCinematic",
		heritage = {
			skipAt = if typeof(raw.skipAt) == "number" then raw.skipAt else nil,
			slowAudio = raw.slowAudio == true,
			aspect = if typeof(raw.aspect) == "string" then raw.aspect else nil,
			short = raw.short == true,
			anims = raw.anims == true,
			standIn = raw.standIn == true, -- 2026-12-12 : copie locale du téléski sur la ligne fixe (nouveau début)
			debug = true,
		},
	})
	return true
end

function HeritageCinematic.DebugProbe(player: Player): boolean
	if not RunService:IsStudio() then
		return false
	end
	fire(player, { kind = "HeritageProbe" })
	return true
end

return HeritageCinematic
