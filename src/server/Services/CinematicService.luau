--!strict
-- CinematicService : indicateur « déjà vu » des cinématiques (D12) : publication au chargement, Remote CinematicSeen validée. Propriétaire : lead-luau-developer.
--
-- Garanties (docs/TechnicalArchitecture.md §8 decies) :
-- - Seul service qui écrit profile.Data.cinematicsSeen (ajout synchrone d'une entrée, puis MarkDirty).
-- - CinematicSeen : seau de 2 jetons rechargé de 0,1 / s (Net + RateLimiter), identifiant de Config/Cinematics.SeenIds
--   (CinematicRules.IsSeenId), plus un 2e argument facultatif (DEC-107 G : "Finished" | "Skipped" | "Off", transmis
--   à TelemetryService pour la mesure seulement). Déjà vue : rien n'est écrit. Plafond Limits.SchemaMaxCinematics.
-- - AUCUN effet sur la simulation, l'économie, la construction ou les objectifs : seul le client lit cet indicateur
--   (premier lancement : arrivée longue ; ensuite : arrivée courte). Un client qui ment ne gagne rien : il choisit
--   seulement quelle cinématique il voit.
-- - Exception narrative (DEC-031, mission 1.3) : chaque accusé VALIDE (même déjà vu) déclenche le signal SeenReceived.
--   StoryService ne termine la mission 1.3 sur « FirstGlow » que si elle est OUVERTE à cet instant
--   (StoryRules.AckTarget) : un accusé forgé ou en avance n'a aucun effet. La trouvaille reste tirée par le serveur ;
--   l'accusé n'accélère que la fin d'une mission déjà ouverte par les règles du serveur.
-- - HintsReplay (DEC-108, Paramètres > Aides > « Revoir les aides ») : AUCUN argument, 1 jeton / 30 s. Oublie les
--   SEULS identifiants des aides du projecteur (SpotlightRules.Notions) : arrivée, réparation, histoire, Onboarding
--   gardés (DEC-157 : et TOUS les guides du champ `guides`, GuideSeenService.Forget). Une aide oubliée garde une entrée à 0 (CinematicRules.Forget) : non publiée, jamais recomptée par
--   TelemetryService.HintEnded (mesure « une fois par joueur », même après une reconnexion ; QA m8).
-- - QA M2 (2026-12-09) : les identifiants de Config/Cinematics.ServerSeenIds (« Heritage ») ne sont écrits que par
--   MarkSeen ; l'accusé d'un client ne fait partir le signal et la mesure que si l'entrée existe déjà. MarkSeen d'un
--   identifiant serveur passe le plafond en libérant une entrée (QA m4, CinematicRules.RoomFor).
-- - Lecture : attribut Player "CinematicsSeen" (CinematicRules.EncodeSeen), posé au chargement avant
--   DataState = "Loaded" (ProfileLoaded) et après chaque ajout. Aucune Remote ToClient.
--
-- API publique (serveur) :
--   CinematicService.SeenReceived : Signal<(Player, string)>  -- accusé valide reçu (identifiant de Config SeenIds)
--   CinematicService.HasSeen(player, id): boolean
--   CinematicService.MarkSeen(player, id): boolean          -- écriture serveur (HeritageCinematic, à la réparation)
--   CinematicService.ResetProfileForDebug(player): boolean   -- Studio seulement (MET_Debug) : oublie tout

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local CinematicRules = require(Shared.Utilities.CinematicRules)
local ClientContract = require(Shared.Types.ClientContract)
local Limits = require(Shared.Config.Limits)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local FunnelRules = require(Shared.Utilities.FunnelRules)
local Signal = require(Shared.Utilities.Signal)
local SpotlightRules = require(Shared.Utilities.SpotlightRules)

local GuideSeenService = require(script.Parent.GuideSeenService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local TelemetryService = require(script.Parent.TelemetryService)

local ATTR = ClientContract.PlayerAttributes

local CinematicService = {}

CinematicService.SeenReceived = Signal.new() :: Signal.Signal<Player, string>

-- Identifiants des aides du projecteur (les seuls que « Revoir les aides » oublie).
local HINT_IDS: { string } = {}
for _, spec in SpotlightRules.Notions do
	table.insert(HINT_IDS, spec.id)
end

local function publish(player: Player, set: { [string]: number })
	player:SetAttribute(ATTR.CinematicsSeen, CinematicRules.EncodeSeen(set))
end

local function countOf(set: { [string]: number }): number
	local count = 0
	for _ in set do
		count += 1
	end
	return count
end

local function onSeen(player: Player, id: unknown, ending: unknown)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not CinematicRules.IsSeenId(id) then
		return
	end
	local key = id :: string
	local set = profile.Data.cinematicsSeen
	local previous = set[key]
	if CinematicRules.IsServerSeenId(key) then
		-- QA M2 : « Heritage » n'est JAMAIS écrit par l'accusé d'un client (il restaure le téléski et termine l'accueil) ;
		-- signal et mesure seulement si le serveur l'a déjà écrit (fin de la cinématique jouée après la réparation).
		if not CinematicRules.IsSeenValue(previous) then
			return
		end
		CinematicService.SeenReceived:Fire(player, key)
		TelemetryService.CinematicEnded(player, key, FunnelRules.Ending(ending))
		return
	end
	local fresh = false
	if not CinematicRules.IsSeenValue(previous) and (previous ~= nil or countOf(set) < Limits.SchemaMaxCinematics) then
		set[key] = os.time()
		-- QA m8 : une aide oubliée par « Revoir les aides » (CinematicRules.Forgotten) a déjà été mesurée : pas de 2e
		-- HintEnded.
		fresh = previous == nil
		publish(player, set)
		PlayerDataService.MarkDirty(player)
	end
	CinematicService.SeenReceived:Fire(player, key)
	-- DEC-107 G : mesure seulement (entonnoir d'arrivée, part des joueurs qui passent la cinématique).
	TelemetryService.CinematicEnded(player, key, FunnelRules.Ending(ending))
	if fresh then
		-- U1 (DEC-108, scénario §4) : aide du projecteur réussie ou passée, une fois par joueur et par notion.
		TelemetryService.HintEnded(player, key, FunnelRules.Ending(ending))
	end
end

local function onHintsReplay(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return
	end
	local set = profile.Data.cinematicsSeen
	if CinematicRules.Forget(set, HINT_IDS) > 0 then
		PlayerDataService.MarkDirty(player)
	end
	-- DEC-157 point 5 : les guides vus (champ `guides`, Services/GuideSeenService) sont oubliés aussi.
	GuideSeenService.Forget(player)
	-- Republié (sans effet si rien n'a changé) : le client relit l'attribut à chaque tour et rejoue ses aides dès
	-- qu'aucune aide n'y figure plus.
	publish(player, set)
end

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if PlayerDataService.GetProfile(player) ~= profile then
		return
	end
	publish(player, profile.Data.cinematicsSeen)
end

-- Écrit « déjà vu » par le SERVEUR (sans accusé du client) : « L'héritage d'Émile » est marqué vu au moment de la
-- grande réparation, avant l'ordre de lancement (risque 9 : une déconnexion pendant la cinématique ne la relance
-- jamais). Vrai si l'entrée vient d'être ajoutée. L'appelant sauvegarde (PlayerDataService.SaveAsync).
function CinematicService.MarkSeen(player: Player, id: string): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not CinematicRules.IsSeenId(id) then
		return false
	end
	local set = profile.Data.cinematicsSeen
	if CinematicRules.IsSeenValue(set[id]) then
		return false
	end
	if set[id] == nil and countOf(set) >= Limits.SchemaMaxCinematics then
		-- QA m4 : un identifiant serveur (« Heritage », la réparation) n'est jamais bloqué par le plafond : une entrée
		-- retirée de la Config, sinon une aide, laisse sa place (CinematicRules.RoomFor).
		local victim = if CinematicRules.IsServerSeenId(id)
			then CinematicRules.RoomFor(set, id, Limits.SchemaMaxCinematics)
			else nil
		if victim == nil then
			return false
		end
		set[victim] = nil
	end
	set[id] = os.time()
	publish(player, set)
	PlayerDataService.MarkDirty(player)
	return true
end

function CinematicService.HasSeen(player: Player, id: string): boolean
	local profile = PlayerDataService.GetProfile(player)
	return profile ~= nil and CinematicRules.IsSeenValue(profile.Data.cinematicsSeen[id])
end

-- MET_Debug (Studio seulement) : vide l'ensemble pour rejouer l'arrivée du premier lancement au prochain chargement.
-- Studio : oublie toutes les cinématiques vues, ou seulement `id` s'il est donné.
function CinematicService.ResetProfileForDebug(player: Player, id: string?): boolean
	if not RunService:IsStudio() then
		return false
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end
	if id then
		profile.Data.cinematicsSeen[id] = nil
	else
		table.clear(profile.Data.cinematicsSeen)
	end
	publish(player, profile.Data.cinematicsSeen)
	PlayerDataService.MarkDirty(player)
	return true
end

function CinematicService.Init() end

function CinematicService.Start()
	-- Validation : CinematicRules.ValidSeenArgs (identifiant déclaré, au plus une façon de finir ; Analytics.spec).
	Net.OnServerEvent(Network.Names.CinematicSeen, CinematicRules.ValidSeenArgs, onSeen)
	Net.OnServerEvent(Network.Names.HintsReplay, CinematicRules.ValidReplayArgs, onHintsReplay)
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
	end
end

return CinematicService
