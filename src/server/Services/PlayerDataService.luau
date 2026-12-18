--!strict
-- PlayerDataService : chargement/sauvegarde du profil joueur (DataStore + verrou de session via UpdateAsync). Propriétaire : lead-luau-developer.
--
-- Garanties (docs/TechnicalArchitecture.md §3, §5, §8) :
-- - Seul service qui écrit dans le DataStore. Aucune écriture pour un profil non chargé.
-- - Verrou { jobId, sessionId, lockedAt } posé au chargement (même UpdateAsync), rafraîchi à chaque sauvegarde,
--   libéré au départ. Un verrou d'un autre serveur de moins de LOCK_EXPIRY_SECONDS (10 min, J1-02) bloque le
--   chargement (nouvel essai toutes les 5 s pendant 30 s, puis Kick KICK_LOCKED).
-- - Échec de chargement (réseau, schéma inconnu ou plus récent, verrou persistant) : Kick, aucune écriture.
-- - Sauvegarde : toutes les 120 s, sous 10 s après MarkDirty (regroupé), à PlayerRemoving (libère le verrou),
--   à BindToClose (≤ 25 s, tentatives réduites). Une seule écriture à la fois par joueur.
-- - Store « fermé par défaut » (Config.Deployment) : Studio -> "MET_PlayerData_DEV" ; ProductionPlaceIds ->
--   "MET_PlayerData" ; TestPlaceIds -> "MET_PlayerData_DEV" ; autre place -> AUCUN store (Kick explicite).
--   Studio sans accès aux API : store EN MÉMOIRE (rien n'est persisté), avertissement dans la sortie.
-- - Un nouveau chargement n'a jamais lieu tant que la libération locale de la session précédente du même joueur
--   n'est pas terminée (sinon Kick) : un verrou portant notre JobId est donc forcément périmé (S1-01).
-- - Limite connue (S1-05) : en Studio, game.JobId vaut "" pour toutes les sessions ; le verrou entre serveurs
--   ne peut être validé que sur une place de test publiée avec deux serveurs réels.
-- - Alpha, lot 1 (« Jouer seul », téléportations ; Utilities/SessionRelease) : libération accélérée par MessagingService
--   (sujet propre au store). Au départ, une fois le verrou libéré : message "Released" (un serveur qui attend ce joueur
--   réessaie aussitôt). Profil verrouillé par un autre serveur : message "Request" ; le serveur détenteur n'efface que
--   son verrou PÉRIMÉ (aucune session, aucun chargement, aucune libération en cours pour ce joueur), jamais une session
--   vivante. Repli : MessagingService en échec ou serveur planté -> expiration habituelle (LOCK_EXPIRY_SECONDS).
--   Désactivé sans JobId (Studio) : aucune erreur, une ligne dans la sortie.
-- - Garde-fous : profil codé de plus de Limits.MaxEncodedBytes journalisé, objets de station écartés au
--   codage/décodage journalisés, champ corrigé à l'assainissement du chargement journalisé (J1-01, anomalie
--   "sanitized", valeur d'origine en warn). Profil migré depuis un schéma antérieur : une ligne dans la sortie
--   (le profil migré est réécrit par l'UpdateAsync même du chargement).
-- - Aucune Remote (jalon 2 : TutorialAdvance supprimée).
-- - Relecture QA du 2026-12-11 (docs/reports/qa-sauvegarde-fable-2026-12-11.md) :
--   SAV-05 : les décisions du verrou (prendre, écrire, libérer, effacer un verrou périmé) sont dans le module PUR
--   Utilities/SessionLock (spec SessionLock.spec), appelé DANS les transformations, comportement inchangé.
--   SAV-02 (panne DataStore) : au départ, nouveaux essais pendant SessionLock.DepartureWindowSeconds (8 min ; temps de
--   jeu et lastLogoutAt figés à l'heure du départ), réveillés tout de suite si un autre serveur demande le verrou ou si
--   le joueur revient ici ; après l'abandon, l'instantané est GARDÉ (SessionLock.Final, SessionLock.FinalKeepSeconds) et
--   écrit avec la libération, dans la même écriture, si un autre serveur demande le verrou. Après
--   SessionLock.PendingAfterFailures écritures ratées de suite : attribut Player SavePending = true (bandeau ui-ux) et
--   signal SaveHealthChanged, retirés à la première écriture réussie ; compteurs "saveFailed", "savePending".
--   SAV-04 points 1-2 : profil migré ou corrigé au chargement : version DataStore d'avant journalisée
--   (Utilities/SaveAudit), compteurs "migrated", "correctedProfiles".
--   SAV-07 : champ non fini (cents, reputation) au codage : remplacé sur le disque par la dernière valeur écrite,
--   anomalie "nonFinite" ; le profil vivant n'est pas touché.
--   TP-2 : MET_Debug « SaveFail » (Studio ET store de test) : toutes les écritures DataStore échouent (simulé).
-- - Relecture des correctifs du 2026-12-11 (docs/reports/qa-relecture-correctifs-2026-12-11.md) :
--   R-01 : date de la version lue (DataStoreKeyInfo.UpdatedTime) journalisée avec la version ; profil MIGRÉ :
--   enregistrement brut d'avant copié dans la clé séparée SaveAudit.BackupKey ("premigration_<UserId>", même store,
--   donc _DEV en Studio et en test), une écriture par migration, taille et budget vérifiés (SaveAudit.BackupDecision),
--   compteurs "migrationBackups" / "migrationBackupSkipped" / "migrationBackupFailed". Procédure de restauration :
--   docs/reports/procedure-restauration-joueur-2026-12-11.md.
--   R-02 : verrou d'un autre serveur trouvé EXPIRÉ au chargement (SessionLock.ExpiredForeign) : "Request" publié une
--   fois au détenteur, puis attente de "Released" au plus SessionLock.ExpiredAskSeconds (10 s) avant de prendre le
--   verrou ; le détenteur qui essaie encore sa sauvegarde de départ la refait tout de suite (AwaitRelease) ou écrit son
--   instantané gardé (ClearStale). Sans MessagingService (Studio) : rien à attendre.
--   R-03 : après l'abandon de la sauvegarde de départ, l'instantané gardé (SessionLock.FinalKeepSeconds, 30 min) est
--   réécrit en arrière-plan toutes les SessionLock.FinalRetrySeconds (60 s), un essai à chaque fois, tant que le verrou
--   est celui de SA session (SessionLock.ReleaseWithFinal) ; aussi un essai à l'arrêt du serveur. Compteur
--   "departureRecovered".
--
-- API publique :
--   PlayerDataService.ProfileLoaded : Signal<(Player, Profile)>  -- écouteurs exécutés AVANT DataState = "Loaded"
--                                                                 -- (s'ils ne yield pas : Signal = task.spawn)
--   PlayerDataService.GetProfile(player): Profile?       -- nil si non chargé ou en cours de départ
--   PlayerDataService.GetPlayTime(player): number?       -- temps de jeu cumulé EN DIRECT (s), nil si non chargé
--   PlayerDataService.MarkDirty(player)                   -- sauvegarde regroupée sous DIRTY_SAVE_DELAY s
--   PlayerDataService.SaveAsync(player): boolean          -- yield ; sauvegarde sans libérer le verrou
--   PlayerDataService.GetStoreName(): string             -- diagnostic ("AUCUN …" si données désactivées)
--   PlayerDataService.GetStoreKind(): StoreKind          -- "Production" | "Dev" | "Memory" | "None" : les autres
--                                                         -- stores (SerialService) suivent la MÊME règle
--   PlayerDataService.CanResetProfile(): boolean          -- MET_Debug "ResetProfile" permis ? (Studio ET store
--                                                         -- en mémoire ou suffixé Deployment.DevSuffix)
--   PlayerDataService.GetAnomalies(): { [string]: number } -- "stationDropped" | "collectionDropped" | "encodedSize" | "sanitized"
--   PlayerDataService.GetReleaseStats(): { [string]: any } -- MessagingService : activé, sujet, compteurs (diagnostic)
--   PlayerDataService.SaveHealthChanged : Signal<(Player, boolean)> -- SAV-02 : « sauvegarde en attente » posée / levée
--   PlayerDataService.IsSavePending(player): boolean      -- SAV-02 : même valeur que l'attribut SavePending
--   PlayerDataService.SetWriteFailureForDebug(on): boolean -- TP-2 : Studio ET store de test seulement
--   PlayerDataService.Register(commands, resolvePlayer, noPlayer) / Help -- MET_Debug « SaveFail », « SaveHealth »
--   PlayerDataService.ResetAlphaForDebug(player): boolean  -- Studio : champs v8 (alpha) remis à neuf
--   PlayerDataService.SetTrialForDebug(player, on): (boolean, string?) -- MET_Debug « TrialProfile » (Studio ET store de
--                                                         -- test, Utilities/TrialProfileRules) : repère trialmode_<UserId>
--                                                         -- écrit puis déconnexion ; au Play suivant, profil d'essai neuf
--                                                         -- (clé trial_<UserId>_<n>) ou vrai profil
--   PlayerDataService.IsTrial(player): boolean            -- session sur un profil d'essai ?
--   PlayerDataService.TrialContext(player): TrialProfileRules.Context -- contexte des refus (NewStart reset)
--   PlayerDataService.GetTrialInfo(player): { [string]: any } -- diagnostic (clé chargée, essai ?)
-- Propriété des champs de profile.Data (mutation SYNCHRONE, sans yield entre lecture et écriture, par le seul
-- service propriétaire, suivie de MarkDirty) : cents, startingBalanceGranted, stats.totalEarned/totalSpent ->
-- EconomyService ; objectivesCompleted -> ObjectiveService ; station -> ConstructionService, SlopeService,
-- LiftService (chacun sa liste) ; giftsPending -> ConstructionService ; reputation, stars,
-- stats.skiersWelcomed/chocolatesServed -> VisitorService (jalon 5 : MarkDirty seulement au gain d'une étoile ;
-- sinon autosauvegarde 120 s) ; settings (schéma v4, réglages du joueur, sans effet de jeu) -> SettingsService ;
-- cinematicsSeen (schéma v5, cinématiques déjà vues, sans effet de jeu) -> CinematicService ;
-- landmarkGifts (schéma v6, repères offerts) -> ConstructionService ; neige des pistes (station.slopes[*].snow,
-- schéma v6) -> SlopeService (usure : VisitorService appelle SlopeService.ApplyWear) ;
-- champs v8 de l'alpha (domain, staff, away, returnReward, chalet, collection, discoveries, guide, social) ->
-- PlayerDataService au lot 1 (remise à zéro Studio seulement), puis le service de chaque lot (Types/Alpha ; `away` ->
-- OfflineService depuis le lot V1-1, DEC-066) ; v1 (schéma v13, contenu de la V1) -> services des lots V1-2 à V1-6 ;
-- champs v16 (lot G1, DEC-089 ; Utilities/LiveSave) : chestPity -> ChestService, shop -> ShopService, quests ->
-- QuestService, races -> RaceService, legends -> LegendService (aucun n'existe encore : drapeaux Config/Features
-- éteints, valeurs par défaut gardées telles quelles) ; numéros de série des diamants (collection.diamonds, valeur 0
-- -> numéro) -> SerialService (collection v6, derrière Features.Chests) ;
-- le reste -> PlayerDataService.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Deployment = require(Shared.Config.Deployment)
local Features = require(Shared.Config.Features)
local HandsOnSave = require(Shared.Utilities.HandsOnSave)
local Limits = require(Shared.Config.Limits)
local MultPrices = require(Shared.Utilities.MultPrices)
local AlphaSave = require(Shared.Utilities.AlphaSave)
local CollectionSave = require(Shared.Utilities.CollectionSave)
local RefonteSave = require(Shared.Utilities.RefonteSave)
local PlayerData = require(Shared.Types.PlayerData)
local SaveAudit = require(Shared.Utilities.SaveAudit)
local SessionLock = require(Shared.Utilities.SessionLock)
local SessionRelease = require(Shared.Utilities.SessionRelease)
local Signal = require(Shared.Utilities.Signal)
local TrialProfileRules = require(Shared.Utilities.TrialProfileRules)

export type Profile = {
	Player: Player,
	UserId: number,
	SessionId: string,
	Data: PlayerData.PlayerData,
}

-- État interne d'une session chargée (non exposé).
type SessionState = {
	profile: Profile,
	saving: boolean,
	saveRequested: boolean,
	releaseRequested: boolean,
	released: boolean,
	lockLost: boolean,
	removing: boolean,
	dirtyScheduled: boolean,
	playMark: number, -- os.clock() à partir duquel le temps de jeu n'est pas encore compté
	saveDone: Signal.Signal<boolean>,
	-- SAV-02 : départ (os.clock / os.time) : le temps de jeu et lastLogoutAt restent ceux du départ pendant les essais.
	leftClock: number?,
	leftAt: number?,
	failedSaves: number, -- écritures ratées de suite (hors verrou perdu) ; remis à 0 à la première réussite
	-- SAV-07 : dernières valeurs finies écrites (ou chargées), reprises si un champ n'est plus fini au codage.
	lastGood: { [string]: number },
	-- MET_Debug « TrialProfile » (Studio) : session chargée sur une clé trial_<UserId>_<n>, jamais sur player_<UserId>.
	trial: boolean,
}

type Reply = { [string]: any }
type Commands = { [string]: (...unknown) -> Reply }

-- Transformation passée à UpdateAsync : renvoie nil pour annuler l'écriture. `version` (SAV-04) : version DataStore lue
-- (DataStoreKeyInfo.Version ; nil pour une clé neuve ; "memory" pour le store en mémoire). `updatedTime` (R-01) :
-- DataStoreKeyInfo.UpdatedTime (ms depuis 1970) de cette version, nil pour une clé neuve ou le store en mémoire.
type Transform = (current: unknown, version: string?, updatedTime: number?) -> (unknown?, { number }?)
type Store = {
	isMemory: boolean,
	update: (key: string, transform: Transform) -> (),
}

local KEY_PREFIX = "player_"
-- J1-02 : 10 min = 5 rafraîchissements manqués (autosauvegarde toutes les AUTOSAVE_INTERVAL = 120 s). Sans
-- risque de duplication : chaque écriture vérifie le sessionId. Doit rester très supérieur à AUTOSAVE_INTERVAL.
local LOCK_EXPIRY_SECONDS = SessionLock.ExpirySeconds
local LOCK_RETRY_INTERVAL = 5
local LOCK_MAX_WAIT = 30
local MAX_ATTEMPTS = 4
local BACKOFF_SECONDS = { 1, 2, 4 }
local BUDGET_WAIT_MAX = 10
local AUTOSAVE_INTERVAL = 120
local DIRTY_SAVE_DELAY = 10
-- Pendant l'arrêt du serveur : essais de départ sans attente, au plus RELEASE_ATTEMPTS (comportement d'avant SAV-02).
local RELEASE_ATTEMPTS = 3
local DEBUG_WRITE_ERROR = "MET_Debug SaveFail : écriture DataStore simulée en échec"
local SHUTDOWN_TIMEOUT = 25
-- Pendant l'arrêt (BindToClose, ~30 s accordées par Roblox) : tentatives et attente de budget réduites, et
-- aucune nouvelle tentative après l'échéance d'arrêt (S1-04).
local SHUTDOWN_MAX_ATTEMPTS = 2
local SHUTDOWN_BUDGET_WAIT_MAX = 2

local KICK_LOAD_FAILED = "Tes données n'ont pas pu être chargées, elles sont intactes. Réessaie dans un instant."
local KICK_LOCKED = "Ta station est encore ouverte sur un autre serveur, elle est intacte. "
	.. "Réessaie dans quelques minutes."
local KICK_LOCK_LOST = "Ta station a été ouverte sur un autre serveur. Reconnecte-toi pour continuer."
local KICK_DATA_DISABLED = "Ce serveur n'est pas configuré pour enregistrer les stations : tes données n'ont pas "
	.. "été touchées. Rejoins le jeu depuis sa page officielle."

local ATTR = ClientContract.PlayerAttributes

local PlayerDataService = {}

PlayerDataService.ProfileLoaded = Signal.new() :: Signal.Signal<Player, Profile>
-- SAV-02 point 3 : (joueur, en attente ?) à chaque changement ; l'attribut Player SavePending porte la même valeur.
PlayerDataService.SaveHealthChanged = Signal.new() :: Signal.Signal<Player, boolean>

local store: Store? = nil
local storeName = ""
local sessions: { [Player]: SessionState } = {}
local loadTickets: { [Player]: { cancelled: boolean } } = {}
local releasingUserIds: { [number]: boolean } = {}
local shuttingDown = false
local shutdownDeadline = math.huge -- os.clock() au-delà duquel aucune nouvelle tentative n'est lancée
local dataDisabled = false -- place absente de Config.Deployment : aucun store, Kick à chaque arrivée
local anomalies: { [string]: number } = {}
local warnedAnomalies: { [number]: { [string]: boolean } } = {} -- un seul warn par joueur et par type

-- Libération par MessagingService (alpha, lot 1). Désactivée sans JobId (Studio) ou si l'abonnement échoue.
local releaseTopic = ""
local releaseEnabled = false
local waitingUserIds: { [number]: number } = {} -- chargements de ce serveur qui attendent un verrou étranger
local releaseHeard: { [number]: boolean } = {} -- message "Released" reçu pendant l'attente
local releaseStats = { published = 0, publishErrors = 0, received = 0, ignored = 0, wakes = 0, cleared = 0 }
local releaseErrorWarned = false
-- SAV-02 : instantanés gardés après l'abandon de la sauvegarde de départ (par UserId), écrits à la demande d'un autre
-- serveur (clearStaleLock) ou en arrière-plan (R-03, retryFinal) ; oubliés après SessionLock.FinalKeepSeconds.
local finals: { [number]: SessionLock.Final } = {}
-- SAV-02 : essai de départ à refaire TOUT DE SUITE (demande d'un autre serveur, retour du joueur sur ce serveur).
local departureWake: { [number]: boolean } = {}
local debugWriteFailure = false -- TP-2 (MET_Debug « SaveFail », Studio ET store de test)
-- Compte une anomalie ; un seul warn par joueur et par type pour ne pas inonder la console.
local function recordAnomaly(userId: number, kind: string, message: string)
	anomalies[kind] = (anomalies[kind] or 0) + 1
	local warned = warnedAnomalies[userId]
	if warned == nil then
		warned = {}
		warnedAnomalies[userId] = warned
	end
	if not warned[kind] then
		warned[kind] = true
		warn(`[PlayerData] Anomalie "{kind}" (joueur {userId}) : {message}`)
	end
end

-- Valeur lisible et courte pour un journal (une donnée corrompue peut être une longue chaîne).
local function describeValue(value: unknown): string
	local text = if typeof(value) == "string" then `"{value}"` else tostring(value)
	if #text > 40 then
		return text:sub(1, 40) .. "..."
	end
	return text
end

-- J1-01 : chaque champ corrigé à l'assainissement du chargement compte une anomalie "sanitized" ; le warn
-- (un seul par joueur) liste toutes les valeurs d'origine, pour une restauration via l'historique des versions.
local function recordCorrections(userId: number, corrections: { PlayerData.Correction })
	if #corrections == 0 then
		return
	end
	local parts = table.create(#corrections)
	for _, correction in corrections do
		table.insert(
			parts,
			`{correction.field} {describeValue(correction.original)} -> {describeValue(correction.corrected)}`
		)
	end
	local message = `{#corrections} champ(s) corrigé(s) au chargement : {table.concat(parts, " ; ")}`
	for _ in corrections do
		recordAnomaly(userId, "sanitized", message)
	end
end

-- MET_Debug « TrialProfile » (Studio) : clé chargée pour chaque joueur, décidée AU CHARGEMENT (repère trialmode_<UserId>
-- allumé : trial_<UserId>_<n>) ; absente = vrai profil (player_<UserId>). Toutes les écritures de la session passent par
-- keyFor : un profil d'essai n'écrit jamais dans player_<UserId>.
local trialKeys: { [number]: string } = {}

-- ===== Stockage =====

local function dataStoreBackend(dataStore: DataStore): Store
	return {
		isMemory = false,
		update = function(key: string, transform: Transform)
			dataStore:UpdateAsync(key, function(current: unknown, keyInfo: DataStoreKeyInfo?)
				-- SAV-04 : version lue, journalisée si le chargement réécrit le profil (migration, correction) ; R-01 : avec
				-- sa date d'écriture (une version est remplacée par toute écriture faite dans la même heure UTC).
				local version = if keyInfo then keyInfo.Version else nil
				local updatedTime = if keyInfo then keyInfo.UpdatedTime else nil
				return transform(current, version, updatedTime)
			end)
		end,
	}
end

-- Studio sans accès aux API : données en mémoire du serveur, rien n'est persisté (signalé par un warn).
local function memoryBackend(): Store
	local records: { [string]: unknown } = {}
	return {
		isMemory = true,
		update = function(key: string, transform: Transform)
			local result = transform(PlayerData.DeepCopy(records[key]), if records[key] ~= nil then "memory" else nil)
			if result ~= nil then
				records[key] = PlayerData.DeepCopy(result)
			end
		end,
	}
end

local function isStudioAccessError(message: string): boolean
	return message:find("StudioAccessToApisNotAllowed", 1, true) ~= nil
		or message:find("Studio access", 1, true) ~= nil
		or message:find("publish", 1, true) ~= nil
		or message:find("403", 1, true) ~= nil
end

local function switchToMemory(reason: string)
	store = memoryBackend()
	warn(
		`[PlayerData] Studio sans accès DataStore ({reason}) : données en MÉMOIRE, rien ne sera sauvegardé. `
			.. "Activer « Enable Studio Access to API Services » sur une place de test publiée pour tester "
			.. "la persistance (store _DEV)."
	)
end

local function waitForBudget()
	local current = store
	if current == nil or current.isMemory then
		return
	end
	local waited = 0
	while
		DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.UpdateAsync) <= 0
		and waited < (if shuttingDown then SHUTDOWN_BUDGET_WAIT_MAX else BUDGET_WAIT_MAX)
		and os.clock() < shutdownDeadline
	do
		task.wait(1)
		waited += 1
	end
end

-- UpdateAsync sous pcall, MAX_ATTEMPTS tentatives avec backoff exponentiel (1, 2, 4 s).
-- Pendant l'arrêt : SHUTDOWN_MAX_ATTEMPTS tentatives au plus, et aucune après shutdownDeadline (relu à chaque
-- tentative : une sauvegarde déjà en cours au début de l'arrêt bascule aussi en mode réduit). `attemptsCap` (R-03) :
-- nombre de tentatives plus petit (réécriture en arrière-plan : une seule).
local function updateWithRetry(
	label: string,
	key: string,
	transform: Transform,
	attemptsCap: number?
): (boolean, string?)
	local lastError = "store indisponible"
	local attempt = 0
	while true do
		attempt += 1
		local maxAttempts =
			math.min(if shuttingDown then SHUTDOWN_MAX_ATTEMPTS else MAX_ATTEMPTS, attemptsCap or math.huge)
		if attempt > maxAttempts then
			break
		end
		if attempt > 1 and os.clock() >= shutdownDeadline then
			lastError ..= " (arrêt du serveur : plus de tentative)"
			break
		end
		local current = store
		if current == nil then
			return false, lastError
		end
		waitForBudget()
		local ok, err
		if debugWriteFailure then
			-- TP-2 : panne simulée (Studio ET store de test, SetWriteFailureForDebug) ; aucun appel au DataStore.
			ok, err = false, DEBUG_WRITE_ERROR
		else
			ok, err = pcall(current.update, key, transform)
		end
		if ok then
			return true, nil
		end
		lastError = tostring(err)
		if RunService:IsStudio() and not current.isMemory and isStudioAccessError(lastError) then
			switchToMemory(lastError)
		else
			warn(`[PlayerData] {label} : tentative {attempt}/{maxAttempts} échouée : {lastError}`)
			if attempt < maxAttempts then
				task.wait(BACKOFF_SECONDS[attempt] or 4)
			end
		end
	end
	return false, lastError
end

local function keyFor(userId: number): string
	return trialKeys[userId] or (KEY_PREFIX .. tostring(userId))
end

local function newSessionLock(sessionId: string, now: number): PlayerData.SessionLock
	return SessionLock.New(game.JobId, sessionId, now)
end

-- ===== Chargement =====

-- "Expired" (R-02) : verrou d'un autre serveur expiré, rien écrit ; `detail` = JobId du détenteur à qui demander la
-- libération avant de réessayer.
type AcquireOutcome = "Acquired" | "Locked" | "Expired" | "Invalid" | "Error"

-- Résultat d'une tentative de chargement (SAV-04 : `version` = version DataStore lue avant la réécriture ; R-01 :
-- `updatedTime` = sa date d'écriture, `rawCopy` = enregistrement brut d'avant migration, copie indépendante).
type Acquired = {
	outcome: AcquireOutcome,
	data: PlayerData.PlayerData?,
	detail: string?,
	dropped: number,
	corrections: { PlayerData.Correction },
	migratedFrom: number?,
	version: string?,
	updatedTime: number?,
	rawCopy: unknown,
}

-- Une tentative : lit, migre, pose le verrou dans la même écriture atomique.
-- Renvoie aussi le nombre d'objets de station écartés, les champs corrigés à l'assainissement, la version
-- d'origine si le profil a été migré, et la version DataStore lue (SAV-04). `takeExpired` (R-02) : false tant que la
-- libération d'un verrou étranger expiré n'a pas été demandée (résultat "Expired", rien écrit).
local function tryAcquire(userId: number, sessionId: string, takeExpired: boolean): Acquired
	local result: Acquired = { outcome = "Error", dropped = 0, corrections = {} }

	local ok, err = updateWithRetry(
		`chargement {keyFor(userId)}`,
		keyFor(userId),
		function(current: unknown, version: string?, updatedTime: number?)
			-- Remise à zéro : la transformation peut être appelée plusieurs fois par UpdateAsync.
			result = { outcome = "Error", dropped = 0, corrections = {}, version = version, updatedTime = updatedTime }
			local now = os.time()
			-- SAV-05 : décision pure (Utilities/SessionLock), mêmes conditions qu'avant. Un verrou de CE serveur (même
			-- JobId) est forcément périmé : loadProfile n'appelle tryAcquire que si la libération locale du même joueur
			-- est TERMINÉE (S1-01). Limite Studio (S1-05) : JobId == "" pour toutes les sessions.
			local check, info, raw = SessionLock.CheckAcquire(current, sessionId, game.JobId, now, LOCK_EXPIRY_SECONDS)
			if check ~= "Proceed" then
				result.outcome = if check == "Locked" then "Locked" else "Invalid"
				result.detail = info
				return nil
			end
			-- R-02 : verrou d'un autre serveur expiré (ses essais de départ peuvent durer plus longtemps que le verrou) :
			-- d'abord lui demander de libérer (il écrit alors sa progression), rien n'est écrit cette fois.
			if not takeExpired then
				local holder = SessionLock.ExpiredForeign(current, sessionId, game.JobId, now, LOCK_EXPIRY_SECONDS)
				if holder ~= nil then
					result.outcome, result.detail = "Expired", holder
					return nil
				end
			end
			-- SAV-02 : retour sur ce serveur après l'abandon de la sauvegarde de départ : l'instantané gardé de la session
			-- précédente (même verrou) est plus récent que le disque.
			local source = SessionLock.PreferFinal(current, raw, finals[userId])
			if source ~= raw then
				source = PlayerData.DeepCopy(source) -- la transformation peut être rejouée : l'instantané reste intact
			end
			-- R-01 : copie brute (indépendante) prise AVANT la migration, qui peut modifier la table lue.
			local rawSchema = if typeof(source) == "table" then (source :: any).schemaVersion else nil
			local rawCopy = if source ~= nil and rawSchema ~= PlayerData.CURRENT_SCHEMA_VERSION
				then PlayerData.DeepCopy(current)
				else nil
			local data, migrationError, droppedEntries, fixed, fromVersion = PlayerData.Migrate(source, now)
			if data == nil then
				result.outcome, result.detail = "Invalid", migrationError
				return nil
			end
			local encoded = PlayerData.Encode(data)
			result.outcome, result.data, result.dropped = "Acquired", data, droppedEntries
			result.corrections, result.migratedFrom = fixed, fromVersion
			result.rawCopy = if fromVersion ~= nil then rawCopy else nil
			local newRecord: PlayerData.StoredRecord = {
				data = encoded,
				session = newSessionLock(sessionId, now),
			}
			return newRecord, { userId }
		end
	)

	if not ok then
		return { outcome = "Error", detail = err, dropped = 0, corrections = {} }
	end
	return result
end

-- ===== Libération par MessagingService (alpha, lot 1) =====

-- Publie un message (sans yield pour l'appelant). Échec : compté, un seul warn ; le repli reste l'expiration du verrou.
local function publishRelease(kind: SessionRelease.Kind, userId: number, holderJobId: string)
	if not releaseEnabled then
		return
	end
	local message = SessionRelease.Encode(kind, userId, holderJobId, game.JobId)
	if message == nil then
		return
	end
	task.spawn(function()
		local ok, err = pcall(function()
			MessagingService:PublishAsync(releaseTopic, message)
		end)
		if ok then
			releaseStats.published += 1
		else
			releaseStats.publishErrors += 1
			if not releaseErrorWarned then
				releaseErrorWarned = true
				warn(
					`[PlayerData] MessagingService : publication impossible ({err}) ; repli sur l'expiration du verrou`
				)
			end
		end
	end)
end

-- Contexte local de ce serveur pour un joueur (SessionRelease.Context).
local function releaseContext(userId: number): SessionRelease.Context
	local hasSession, loading = false, false
	for _, state in sessions do
		if state.profile.UserId == userId and not state.released and not state.lockLost then
			hasSession = true
		end
	end
	for player in loadTickets do
		if player.UserId == userId then
			loading = true
		end
	end
	return {
		jobId = game.JobId,
		hasSession = hasSession,
		loading = loading,
		releasing = releasingUserIds[userId] == true,
		waiting = (waitingUserIds[userId] or 0) > 0,
	}
end

-- Efface NOTRE verrou périmé (libération ratée plus tôt) à la demande d'un autre serveur, puis publie "Released".
-- Le contexte est revérifié DANS la transformation (UpdateAsync rend la main : un chargement a pu commencer).
-- SAV-02 point 2 : si l'instantané de départ de la MÊME session est gardé (finals), il est écrit dans cette écriture.
local function clearStaleLock(userId: number)
	local cleared, wrote = false, false
	local final = finals[userId]
	local ok, err = updateWithRetry(`verrou périmé {keyFor(userId)}`, keyFor(userId), function(current: unknown)
		cleared, wrote = false, false
		if typeof(current) ~= "table" then
			return nil
		end
		local record = current :: { [string]: any }
		if
			SessionRelease.Decide(
					{ v = SessionRelease.Version, k = "Request", u = userId, h = game.JobId, f = "?" },
					releaseContext(userId)
				)
				~= "ClearStale"
			or not SessionRelease.CanClear(record.session, game.JobId)
		then
			return nil
		end
		local out, withData = SessionLock.ClearStale(record, game.JobId, final)
		if out == nil then
			return nil
		end
		cleared, wrote = true, withData
		return out, { userId }
	end)
	if ok and cleared then
		releaseStats.cleared += 1
		if wrote and finals[userId] == final then
			finals[userId] = nil
		end
		print(
			`[PlayerData] Verrou périmé de {userId} effacé à la demande d'un autre serveur`
				.. (if wrote then " (instantané de départ gardé, écrit dans la même écriture)" else "")
		)
		publishRelease("Released", userId, game.JobId)
	elseif not ok then
		warn(`[PlayerData] Effacement du verrou périmé de {userId} impossible : {err}`)
	end
end

local function onReleaseMessage(packet: unknown)
	local data = if typeof(packet) == "table" then (packet :: { [string]: any }).Data else nil
	local message = SessionRelease.Decode(data)
	if message == nil then
		releaseStats.ignored += 1
		return
	end
	releaseStats.received += 1
	local decision = SessionRelease.Decide(message, releaseContext(message.u))
	if decision == "Wake" then
		releaseStats.wakes += 1
		releaseHeard[message.u] = true
	elseif decision == "ClearStale" then
		task.spawn(clearStaleLock, message.u)
	elseif decision == "Ignore" then
		releaseStats.ignored += 1
	elseif decision == "AwaitRelease" then
		-- Notre libération en cours publiera "Released" à la fin. SAV-02 : l'essai suivant (instantané + libération dans
		-- la même écriture) est fait TOUT DE SUITE, sans attendre la fin de la pause entre deux essais.
		departureWake[message.u] = true
	end
end

-- Attend au plus `seconds`, ou moins si le détenteur annonce la libération du verrou de ce joueur.
local function waitForRelease(userId: number, seconds: number)
	local deadline = os.clock() + seconds
	while os.clock() < deadline and not releaseHeard[userId] and not shuttingDown do
		task.wait(0.25)
	end
	releaseHeard[userId] = nil
end

-- SAV-02 : pause entre deux essais de la sauvegarde de départ ; finie plus tôt si un autre serveur demande le verrou,
-- si le joueur revient sur ce serveur (departureWake) ou si le serveur s'arrête.
local function waitDeparture(userId: number, seconds: number)
	local deadline = os.clock() + seconds
	while os.clock() < deadline and not departureWake[userId] and not shuttingDown do
		task.wait(0.25)
	end
	departureWake[userId] = nil
end

local function startReleaseMessaging()
	if dataDisabled or store == nil then
		return
	end
	if not SessionRelease.IsEnabled(game.JobId) then
		print(
			"[PlayerData] Libération du verrou par MessagingService désactivée (pas de JobId : Studio ou serveur local)"
		)
		return
	end
	releaseTopic = SessionRelease.TopicFor(storeName)
	local ok, err = pcall(function()
		MessagingService:SubscribeAsync(releaseTopic, onReleaseMessage)
	end)
	if ok then
		releaseEnabled = true
	else
		warn(`[PlayerData] MessagingService indisponible ({err}) : libération par expiration du verrou seulement`)
	end
end

-- Libère le verrou sans toucher aux données (départ pendant le chargement, arrêt du serveur).
local function releaseLockOnly(userId: number, sessionId: string)
	local ok, err = updateWithRetry(`libération verrou {keyFor(userId)}`, keyFor(userId), function(current: unknown)
		-- SAV-05 : décision pure, comportement inchangé (verrou de CETTE session seulement, données intactes).
		local record = SessionLock.ReleaseOnly(current, sessionId)
		if record == nil then
			return nil
		end
		return record, { userId }
	end)
	if not ok then
		warn(
			`[PlayerData] Libération du verrou impossible pour {userId} : {err} (verrou laissé, expire en {LOCK_EXPIRY_SECONDS // 60} min)`
		)
	else
		publishRelease("Released", userId, game.JobId)
	end
end

-- R-01 : copie brute d'avant migration dans la clé séparée SaveAudit.BackupKey (même store), écrite en tâche séparée
-- (le chargement ne l'attend pas). Taille et budget vérifiés avant (SaveAudit.BackupDecision). Renvoie la clé si
-- l'écriture est lancée, nil sinon (cas journalisé et compté).
local function writeMigrationBackup(userId: number, acquired: Acquired): string?
	local migratedFrom = acquired.migratedFrom
	local current = store
	-- Profil d'essai (MET_Debug « TrialProfile ») : pas de copie, elle écraserait celle du VRAI profil (même clé).
	if migratedFrom == nil or acquired.rawCopy == nil or current == nil or trialKeys[userId] ~= nil then
		return nil
	end
	local backup = SaveAudit.Backup(
		userId,
		acquired.rawCopy,
		migratedFrom,
		PlayerData.CURRENT_SCHEMA_VERSION,
		acquired.version,
		acquired.updatedTime,
		os.time()
	)
	local okJson, json = pcall(HttpService.JSONEncode, HttpService, backup)
	local bytes = if okJson then #json else nil
	local budget = if current.isMemory
		then nil
		else DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.UpdateAsync)
	local decision = SaveAudit.BackupDecision(migratedFrom, bytes, budget)
	local key = SaveAudit.BackupKey(userId)
	if decision ~= "Write" then
		anomalies.migrationBackupSkipped = (anomalies.migrationBackupSkipped or 0) + 1
		warn(
			`[PlayerData] Copie d'avant migration NON écrite pour {userId} ({decision} : {bytes or "?"} octets, budget `
				.. `{budget or "-"}) ; recours : version DataStore horaire`
		)
		return nil
	end
	task.spawn(function()
		local ok, err = updateWithRetry(`copie de migration {key}`, key, function()
			return backup, { userId }
		end)
		if ok then
			anomalies.migrationBackups = (anomalies.migrationBackups or 0) + 1
		else
			anomalies.migrationBackupFailed = (anomalies.migrationBackupFailed or 0) + 1
			warn(`[PlayerData] Copie d'avant migration de {userId} impossible ({key}) : {err}`)
		end
	end)
	return key
end

-- Repère trialmode_<UserId> lu (sans écriture : la transformation renvoie nil) ; Studio ET store de test seulement.
-- Échec de lecture : vrai profil (le reset du nouveau début y reste refusé).
local function resolveLoadKey(userId: number)
	trialKeys[userId] = nil
	if not RunService:IsStudio() or not PlayerDataService.CanResetProfile() then
		return
	end
	local markerValue: unknown = nil
	local ok, err = updateWithRetry(
		`repère d'essai {TrialProfileRules.MarkerKey(userId)}`,
		TrialProfileRules.MarkerKey(userId),
		function(current: unknown)
			markerValue = PlayerData.DeepCopy(current)
			return nil
		end,
		2
	)
	if not ok then
		warn(`[PlayerData] Repère d'essai de {userId} illisible ({err}) : vrai profil chargé`)
		return
	end
	local key, trial = TrialProfileRules.LoadKey(userId, markerValue, true, true)
	if trial then
		trialKeys[userId] = key
		warn(
			`[PlayerData] Studio : PROFIL D'ESSAI pour {userId} (clé {key}) ; {TrialProfileRules.RealKey(userId)} n'est `
				.. `ni lu ni écrit. Retour : MET_Debug:Invoke("TrialProfile", false) puis relancer Play.`
		)
	end
end

local function loadProfile(player: Player)
	local userId = player.UserId
	if dataDisabled then
		-- S1-02 : place absente de Config.Deployment, aucun store : ni lecture ni écriture.
		player:Kick(KICK_DATA_DISABLED)
		return
	end
	local ticket = { cancelled = false }
	loadTickets[player] = ticket
	player:SetAttribute(ATTR.DataState, "Loading")

	-- Même joueur qui revient sur ce serveur : attendre la fin de la libération de sa session précédente.
	-- SAV-02 : sa sauvegarde de départ est réessayée tout de suite (au lieu d'attendre jusqu'à 60 s entre deux essais).
	if releasingUserIds[userId] then
		departureWake[userId] = true
	end
	local waitStart = os.clock()
	while releasingUserIds[userId] and not shuttingDown and os.clock() - waitStart < LOCK_MAX_WAIT do
		task.wait(0.5)
	end
	-- S1-01 : libération locale toujours en cours (DataStore dégradé) -> ne JAMAIS charger.
	if releasingUserIds[userId] then
		loadTickets[player] = nil
		warn(`[PlayerData] Libération précédente de {userId} encore en cours : chargement refusé`)
		player:Kick(KICK_LOAD_FAILED)
		return
	end

	-- MET_Debug « TrialProfile » : clé décidée ici, une fois la libération précédente finie (Studio ET store de test).
	resolveLoadKey(userId)

	local sessionId = HttpService:GenerateGUID(false)
	local deadline = os.clock() + LOCK_MAX_WAIT
	local requestedFrom: string? = nil -- détenteur à qui la libération a déjà été demandée
	-- R-02 : verrou étranger expiré : la libération est demandée UNE fois, puis le verrou est pris.
	local takeExpired = false
	waitingUserIds[userId] = (waitingUserIds[userId] or 0) + 1
	local function stopWaiting()
		local count = (waitingUserIds[userId] or 1) - 1
		waitingUserIds[userId] = if count > 0 then count else nil
		releaseHeard[userId] = nil
	end
	while true do
		if ticket.cancelled then
			loadTickets[player] = nil
			stopWaiting()
			return
		end
		if shuttingDown then
			-- Arrêt du serveur avant la prise du verrou : rien n'a été posé, on n'essaie plus (S1-04).
			loadTickets[player] = nil
			stopWaiting()
			player:Kick(KICK_LOAD_FAILED)
			return
		end
		local acquired = tryAcquire(userId, sessionId, takeExpired)
		local outcome, data, detail = acquired.outcome, acquired.data, acquired.detail
		local dropped, corrections, migratedFrom = acquired.dropped, acquired.corrections, acquired.migratedFrom
		-- Une seule lecture de l'horloge : la branche choisie et l'arrêt de l'attente restent cohérents. "Expired" n'arrive
		-- qu'une fois (takeExpired passe à true) : l'attente reste ouverte pour entendre "Released".
		local keepWaiting = (outcome == "Locked" and os.clock() < deadline) or outcome == "Expired"
		if not keepWaiting then
			stopWaiting()
		end
		if outcome == "Acquired" and data then
			loadTickets[player] = nil
			-- SAV-B (QA 2026-12-11) : le profil migré est DÉJÀ écrit (même écriture que la prise du verrou) ; la copie
			-- d'avant migration part donc avant le test d'annulation, sinon un départ ou un arrêt à cet instant la perdait.
			local backupKey = writeMigrationBackup(userId, acquired)
			if ticket.cancelled or shuttingDown then
				-- Parti pendant le chargement : rien n'est sauvegardé, seul le verrou est rendu.
				releasingUserIds[userId] = true
				releaseLockOnly(userId, sessionId)
				releasingUserIds[userId] = nil
				if not ticket.cancelled then
					player:Kick(KICK_LOAD_FAILED)
				end
				return
			end
			if dropped > 0 then
				recordAnomaly(
					userId,
					"stationDropped",
					`{dropped} objet(s) de station invalide(s) écarté(s) au chargement`
				)
			end
			recordCorrections(userId, corrections)
			-- SAV-04 points 1-2 : version DataStore d'avant la réécriture journalisée, cas comptés. R-01 : avec sa date
			-- d'écriture, et copie brute d'avant migration dans une clé séparée (lancée plus haut, SAV-B).
			local note, counters = SaveAudit.LoadNote(
				userId,
				acquired.version,
				migratedFrom,
				PlayerData.CURRENT_SCHEMA_VERSION,
				#corrections,
				acquired.updatedTime,
				backupKey
			)
			for _, counter in counters do
				anomalies[counter] = (anomalies[counter] or 0) + 1
			end
			if note ~= nil then
				if #corrections > 0 then
					warn(note)
				else
					print(note)
				end
			end
			-- Nouveau début : seulement les parties neuves, marquées ici avant les écouteurs de ProfileLoaded. La marque part
			-- dans le même instantané que le solde de départ (EconomyService).
			if HandsOnSave.IsNewGame(Features.HandsOnStart, data.startingBalanceGranted, data.stats.sessionCount) then
				data.handsOnBorn = true
				print(`[PlayerData] partie neuve de {userId} : nouveau début`)
			end
			data.stats.sessionCount += 1
			local profile: Profile = { Player = player, UserId = userId, SessionId = sessionId, Data = data }
			sessions[player] = {
				profile = profile,
				saving = false,
				saveRequested = false,
				releaseRequested = false,
				released = false,
				lockLost = false,
				removing = false,
				dirtyScheduled = false,
				playMark = os.clock(),
				saveDone = Signal.new() :: Signal.Signal<boolean>,
				leftClock = nil,
				leftAt = nil,
				failedSaves = 0,
				lastGood = { cents = data.cents, reputation = data.reputation },
				trial = trialKeys[userId] ~= nil,
			}
			-- La nouvelle session vient de reprendre le verrou : un instantané de départ gardé n'a plus d'usage.
			finals[userId] = nil
			-- Les écouteurs (EconomyService : solde de départ et attribut Cents ; ObjectiveService : attributs des
			-- objectifs) tournent AVANT DataState = "Loaded" : un client qui voit "Loaded" voit aussi ces attributs.
			PlayerDataService.ProfileLoaded:Fire(player, profile)
			player:SetAttribute(ATTR.DataState, "Loaded")
			return
		elseif outcome == "Expired" then
			-- R-02 : le détenteur d'un verrou expiré peut encore essayer sa sauvegarde de départ (panne DataStore) : lui
			-- demander de libérer (il écrit sa progression dans la même écriture), attendre "Released" au plus
			-- SessionLock.ExpiredAskSeconds, puis prendre le verrou. Sans MessagingService : rien à attendre.
			takeExpired = true
			if releaseEnabled and detail ~= nil and detail ~= game.JobId then
				anomalies.expiredLockAsked = (anomalies.expiredLockAsked or 0) + 1
				print(
					`[PlayerData] Verrou expiré de {userId} (serveur {detail}) : libération demandée avant la prise`
				)
				if detail ~= requestedFrom then
					requestedFrom = detail
					publishRelease("Request", userId, detail)
				end
				waitForRelease(userId, SessionLock.ExpiredAskSeconds)
			end
		elseif keepWaiting then
			-- Alpha, lot 1 : demander une fois au détenteur d'effacer son verrou s'il est périmé chez lui, puis attendre
			-- la tentative suivante (5 s) ou, plus tôt, son message "Released".
			if detail ~= nil and detail ~= requestedFrom and detail ~= game.JobId then
				requestedFrom = detail
				publishRelease("Request", userId, detail)
			end
			waitForRelease(userId, LOCK_RETRY_INTERVAL)
		else
			loadTickets[player] = nil
			warn(`[PlayerData] Chargement refusé pour {userId} : {outcome} {detail or ""}`)
			player:Kick(if outcome == "Locked" then KICK_LOCKED else KICK_LOAD_FAILED)
			return
		end
	end
end

-- ===== Sauvegarde =====

-- Taille JSON de l'enregistrement (diagnostic ; une erreur d'encodage est elle-même une anomalie).
local function checkEncodedSize(userId: number, record: PlayerData.StoredRecord)
	local ok, json = pcall(HttpService.JSONEncode, HttpService, record)
	if not ok then
		recordAnomaly(userId, "encodedSize", `encodage JSON impossible : {json}`)
	elseif #json > Limits.MaxEncodedBytes then
		recordAnomaly(userId, "encodedSize", `profil de {#json} octets (seuil {Limits.MaxEncodedBytes})`)
	end
end

-- SAV-02 point 3 : « sauvegarde en attente » posée ou levée (attribut Player + signal), sur changement seulement.
local function setSavePending(state: SessionState, pending: boolean)
	local player = state.profile.Player
	local current = player:GetAttribute(ATTR.SavePending) == true
	if current == pending then
		return
	end
	if pending then
		anomalies.savePending = (anomalies.savePending or 0) + 1
		warn(
			`[PlayerData] Sauvegarde en attente pour {state.profile.UserId} : {state.failedSaves} écriture(s) ratée(s) de suite`
		)
	else
		print(`[PlayerData] Sauvegarde de {state.profile.UserId} rétablie`)
	end
	if player.Parent == Players then
		player:SetAttribute(ATTR.SavePending, pending)
	end
	PlayerDataService.SaveHealthChanged:Fire(player, pending)
end

-- SAV-02 : résultat d'une écriture (hors verrou perdu). Les écritures de départ comptent dans "saveFailed" mais pas dans
-- l'état « en attente » (le joueur est parti).
local function noteWrite(state: SessionState, ok: boolean, release: boolean)
	if ok then
		state.failedSaves = 0
		if not release then
			setSavePending(state, false)
		end
		return
	end
	anomalies.saveFailed = (anomalies.saveFailed or 0) + 1
	state.failedSaves += 1
	if not release and SessionLock.IsPending(state.failedSaves) then
		setSavePending(state, true)
	end
end

-- Instantané synchrone du profil vivant (copie indépendante : aucune mutation ultérieure ne change ce qui part sur le
-- disque). SAV-02 : après le départ, temps de jeu et lastLogoutAt restent ceux du départ, quel que soit l'essai.
-- SAV-07 : un champ non fini est remplacé par la dernière valeur écrite (ou chargée). Renvoie aussi les secondes de jeu
-- ajoutées.
local function buildSnapshot(state: SessionState, release: boolean, now: number): (any, number)
	local profile = state.profile
	local data = profile.Data
	local clock = math.min(os.clock(), state.leftClock or math.huge)
	local playedSeconds = math.max(0, math.floor(clock - state.playMark))

	local snapshot, dropped, nonFinite = PlayerData.Encode(data)
	snapshot.stats.playTimeSeconds += playedSeconds
	snapshot.lastSavedAt = now
	if release then
		snapshot.lastLogoutAt = state.leftAt or now
	end
	if #nonFinite > 0 then
		for _, field in nonFinite do
			local good = state.lastGood[field]
			if good ~= nil then
				(snapshot :: any)[field] = good
			end
		end
		recordAnomaly(
			profile.UserId,
			"nonFinite",
			`champ(s) non fini(s) au codage : {table.concat(nonFinite, ", ")} (dernière valeur écrite gardée sur le disque)`
		)
	end
	if dropped > 0 then
		recordAnomaly(profile.UserId, "stationDropped", `{dropped} objet(s) de station non codable(s) à la sauvegarde`)
	end
	-- QA security-chests-v19 m3 : entrées de la collection écartées par les plafonds du codage (0 en temps normal).
	local collectionDropped = CollectionSave.EncodeDropped(data.collection :: any)
	if collectionDropped > 0 then
		recordAnomaly(
			profile.UserId,
			"collectionDropped",
			`{collectionDropped} entrée(s) de la collection écartée(s) au codage (plafonds)`
		)
	end
	checkEncodedSize(profile.UserId, { data = snapshot, session = newSessionLock(profile.SessionId, now) })
	return snapshot, playedSeconds
end

-- Écrit un instantané ; vérifie que le verrou est toujours le nôtre, le rafraîchit ou le libère.
local function writeSnapshot(state: SessionState, release: boolean): boolean
	local profile = state.profile
	local data = profile.Data
	local now = os.time()
	local snapshot, playedSeconds = buildSnapshot(state, release, now)

	local lockLost = false
	local ok, err = updateWithRetry(`sauvegarde {keyFor(profile.UserId)}`, keyFor(profile.UserId), function(current)
		lockLost = false
		-- SAV-05 : décision pure, comportement inchangé (verrou de CETTE session, rafraîchi ou retiré).
		if not SessionLock.Owns(current, profile.SessionId) then
			lockLost = true
			return nil
		end
		local newRecord: PlayerData.StoredRecord =
			SessionLock.WriteRecord(snapshot, profile.SessionId, game.JobId, now, release)
		return newRecord, { profile.UserId }
	end)

	if not ok then
		warn(`[PlayerData] Sauvegarde échouée pour {profile.UserId} : {err}`)
		noteWrite(state, false, release)
		return false
	end
	if lockLost then
		state.lockLost = true
		warn(`[PlayerData] Verrou perdu pour {profile.UserId} : écriture abandonnée`)
		if profile.Player.Parent == Players then
			profile.Player:Kick(KICK_LOCK_LOST)
		end
		return false
	end
	-- Écriture confirmée : reporter ce qui a été persisté dans la copie vivante.
	data.stats.playTimeSeconds += playedSeconds
	state.playMark += playedSeconds
	data.lastSavedAt = now
	if release then
		data.lastLogoutAt = snapshot.lastLogoutAt
	end
	state.lastGood = { cents = snapshot.cents, reputation = snapshot.reputation }
	noteWrite(state, true, release)
	return true
end

-- File de sauvegarde par session : jamais deux écritures simultanées ; les demandes pendant une écriture
-- sont regroupées en une seule écriture suivante. Une demande de libération est prioritaire et définitive.
local function saveSession(state: SessionState, release: boolean): boolean
	if state.released or state.lockLost then
		return false
	end
	if release then
		state.releaseRequested = true
	end
	state.saveRequested = true
	if state.saving then
		return state.saveDone:Wait()
	end
	state.saving = true
	local ok = false
	while state.saveRequested and not state.released and not state.lockLost do
		state.saveRequested = false
		local releasing = state.releaseRequested
		-- S1-06 : une erreur inattendue ne doit jamais bloquer la file (saving resterait vrai, saveDone jamais émis).
		local okCall, result = pcall(writeSnapshot, state, releasing)
		if not okCall then
			warn(`[PlayerData] Erreur pendant la sauvegarde de {state.profile.UserId} : {result}`)
		end
		ok = okCall and result == true
		if ok and releasing then
			state.released = true
		end
	end
	state.saving = false
	state.saveDone:Fire(ok)
	return ok
end

-- R-03 : un essai d'écriture de l'instantané gardé `final` avec la libération du verrou, seulement si le verrou est
-- toujours celui de SA session (SessionLock.ReleaseWithFinal). true si écrit (instantané oublié, "Released" publié).
local function writeFinal(userId: number, final: SessionLock.Final, label: string): boolean
	local wrote = false
	local ok = updateWithRetry(`{label} {keyFor(userId)}`, keyFor(userId), function(current: unknown)
		wrote = false
		local out = SessionLock.ReleaseWithFinal(current, final)
		if out == nil then
			return nil
		end
		wrote = true
		return out, { userId }
	end, 1)
	if not ok then
		return false
	end
	if finals[userId] == final then
		finals[userId] = nil -- écrit, ou verrou repris par une autre session : plus rien à garder
	end
	if wrote then
		anomalies.departureRecovered = (anomalies.departureRecovered or 0) + 1
		print(`[PlayerData] Instantané de départ de {userId} écrit ({label}) : verrou libéré`)
		publishRelease("Released", userId, game.JobId)
	end
	return wrote
end

-- R-03 : après l'abandon de la sauvegarde de départ, réessaie l'instantané gardé toutes les FinalRetrySeconds tant qu'il
-- est gardé (finals[userId] == final : ni écrit par clearStaleLock, ni repris par un retour du joueur ici, ni expiré).
local function retryFinal(userId: number, final: SessionLock.Final)
	while not shuttingDown do
		task.wait(SessionLock.FinalRetrySeconds)
		if finals[userId] ~= final or shuttingDown then
			return
		end
		-- Retour du joueur sur ce serveur en cours : son chargement lit l'instantané (PreferFinal), pas d'écriture croisée.
		if releasingUserIds[userId] then
			continue
		end
		local ok, err = pcall(writeFinal, userId, final, "instantané de départ (arrière-plan)")
		if not ok then
			warn(`[PlayerData] Réécriture de l'instantané de {userId} : {err}`)
		end
	end
end

local function onPlayerRemoving(player: Player)
	local ticket = loadTickets[player]
	if ticket then
		ticket.cancelled = true
	end
	local state = sessions[player]
	if state == nil or state.removing then
		return
	end
	state.removing = true
	-- SAV-02 : l'heure du départ fige le temps de jeu et lastLogoutAt de tous les essais.
	state.leftClock = os.clock()
	state.leftAt = os.time()
	local userId = state.profile.UserId
	releasingUserIds[userId] = true
	departureWake[userId] = nil
	local start = os.clock()
	local attempt = 0
	while true do
		attempt += 1
		if saveSession(state, true) or state.lockLost then
			break
		end
		if shuttingDown then
			-- Arrêt du serveur : essais sans attente, au plus RELEASE_ATTEMPTS, jamais après l'échéance (S1-04).
			if attempt >= RELEASE_ATTEMPTS or os.clock() >= shutdownDeadline then
				break
			end
		else
			-- SAV-02 point 1 : nouveaux essais pendant SessionLock.DepartureWindowSeconds (8 min).
			local delay = SessionLock.DepartureDelay(attempt, os.clock() - start)
			if delay == nil then
				break
			end
			waitDeparture(userId, delay)
		end
	end
	departureWake[userId] = nil
	if not state.released and not state.lockLost then
		-- SAV-02 point 2 : instantané gardé ; écrit avec la libération si un autre serveur demande le verrou. R-03 : aussi
		-- réécrit en arrière-plan toutes les FinalRetrySeconds (retryFinal), gardé FinalKeepSeconds.
		local ok, kept = pcall(buildSnapshot, state, true, os.time())
		if ok then
			local final: SessionLock.Final = { sessionId = state.profile.SessionId, data = kept }
			finals[userId] = final
			task.delay(SessionLock.FinalKeepSeconds, function()
				if finals[userId] == final then
					finals[userId] = nil
				end
			end)
			if not shuttingDown then
				task.spawn(retryFinal, userId, final)
			end
		end
		anomalies.departureGaveUp = (anomalies.departureGaveUp or 0) + 1
		warn(
			`[PlayerData] Sauvegarde de départ impossible pour {userId} après {attempt} essai(s) : verrou laissé (expire en `
				.. `{LOCK_EXPIRY_SECONDS // 60} min), instantané gardé {if ok then "" else "IMPOSSIBLE "}pour un autre serveur`
				.. (if ok then ` et réessayé toutes les {SessionLock.FinalRetrySeconds} s` else "")
		)
	end
	sessions[player] = nil
	releasingUserIds[userId] = nil
	if state.released then
		-- Alpha, lot 1 : un serveur qui attend ce joueur (« Jouer seul », retour public, reconnexion) réessaie aussitôt.
		publishRelease("Released", userId, game.JobId)
	end
	warnedAnomalies[userId] = nil
end

local function onClose()
	shuttingDown = true
	local start = os.clock()
	shutdownDeadline = start + SHUTDOWN_TIMEOUT
	for player in sessions do
		task.spawn(onPlayerRemoving, player)
	end
	-- R-03 : instantanés gardés après un abandon plus ancien : un dernier essai chacun (verrou de SA session seulement).
	local flushing = 0
	for userId, final in finals do
		if not releasingUserIds[userId] then
			flushing += 1
			task.spawn(function()
				pcall(writeFinal, userId, final, "instantané de départ (arrêt)")
				flushing -= 1
			end)
		end
	end
	-- S1-04 : attendre aussi les chargements en cours (un UpdateAsync de chargement peut avoir posé le verrou).
	while
		(next(sessions) ~= nil or next(releasingUserIds) ~= nil or next(loadTickets) ~= nil or flushing > 0)
		and os.clock() - start < SHUTDOWN_TIMEOUT
	do
		task.wait(0.25)
	end
end

-- ===== API publique =====

function PlayerDataService.GetProfile(player: Player): Profile?
	local state = sessions[player]
	if state == nil or state.removing or state.released or state.lockLost then
		-- Audit du 17/12 (point C) : aucun profil lu : le fil ne garde PAS le plancher d'un joueur lu avant lui (les fils
		-- des événements sont réutilisés) ; il calcule sans plancher jusqu'à la prochaine lecture réussie.
		MultPrices.BindFloor(nil)
		return nil
	end
	-- DEC-183 : le fil qui lit ce profil calcule ses prix au plancher de CE joueur (MultPrices, attribut MultFloor).
	MultPrices.BindFloor(player:GetAttribute(ATTR.MultFloor))
	return state.profile
end

-- U1 (accueil, Utilities/WelcomeRules) : temps de jeu cumulé + la part de la session pas encore comptée. Lecture seule.
function PlayerDataService.GetPlayTime(player: Player): number?
	local state = sessions[player]
	if state == nil or state.removing or state.released or state.lockLost then
		return nil
	end
	local stored = state.profile.Data.stats.playTimeSeconds
	return stored + math.max(0, math.floor(os.clock() - state.playMark))
end

-- Demande une sauvegarde regroupée : au plus une écriture par joueur toutes les DIRTY_SAVE_DELAY secondes
-- pour les actions (l'autosauvegarde et le départ restent indépendants). Ne yield pas.
function PlayerDataService.MarkDirty(player: Player)
	local state = sessions[player]
	if state == nil or state.removing or state.released or state.lockLost or state.dirtyScheduled then
		return
	end
	state.dirtyScheduled = true
	task.delay(DIRTY_SAVE_DELAY, function()
		state.dirtyScheduled = false
		if sessions[player] == state and not state.removing then
			saveSession(state, false)
		end
	end)
end

-- Sauvegarde immédiate (yield) sans libérer le verrou. false si non chargé ou échec.
function PlayerDataService.SaveAsync(player: Player): boolean
	local state = sessions[player]
	if state == nil or state.removing then
		return false
	end
	return saveSession(state, false)
end

-- Nom du store utilisé (diagnostic, tests manuels, checklist de publication).
function PlayerDataService.GetStoreName(): string
	if dataDisabled then
		return `AUCUN (données désactivées, PlaceId {game.PlaceId})`
	end
	local current = store
	if current == nil then
		return `{storeName} (indisponible)`
	end
	return if current.isMemory then `{storeName} (mémoire)` else storeName
end

export type StoreKind = "Production" | "Dev" | "Memory" | "None"

-- Genre du store résolu par Init (règle « fermé par défaut », Config.Deployment). Les autres stores du jeu (compteurs
-- de numéros de série) en dépendent : "Production" -> nom sans suffixe ; "Dev" -> suffixé Deployment.DevSuffix ;
-- "Memory" -> en mémoire (Studio sans accès aux API) ; "None" -> aucun store, aucune écriture.
function PlayerDataService.GetStoreKind(): StoreKind
	local current = store
	if dataDisabled or current == nil then
		return "None"
	end
	if current.isMemory then
		return "Memory"
	end
	local suffix = Deployment.DevSuffix
	if #suffix > 0 and #storeName > #suffix and storeName:sub(-#suffix) == suffix then
		return "Dev"
	end
	return "Production"
end

-- MET_Debug "ResetProfile" : permis seulement en Studio ET si le store est en mémoire ou est le store de test
-- (nom suffixé Deployment.DevSuffix, "_DEV"). Chaque service propriétaire le revérifie avant d'écrire. Jamais
-- vrai sur un serveur publié, ni avec des données désactivées ou un store indisponible.
function PlayerDataService.CanResetProfile(): boolean
	local current = store
	if not RunService:IsStudio() or dataDisabled or current == nil then
		return false
	end
	if current.isMemory then
		return true
	end
	local suffix = Deployment.DevSuffix
	return #suffix > 0 and #storeName > #suffix and storeName:sub(-#suffix) == suffix
end

-- Compteurs d'anomalies : "stationDropped" (objets écartés), "encodedSize" (profil trop gros ou non codable),
-- "sanitized" (un compte par champ corrigé à l'assainissement du chargement, J1-01) ; relecture QA du 2026-12-11 :
-- "migrated" / "correctedProfiles" (SAV-04, un compte par profil), "saveFailed" (écriture ratée), "savePending"
-- (passage en attente), "departureGaveUp" (sauvegarde de départ abandonnée après 8 min) (SAV-02), "nonFinite" (SAV-07) ;
-- relecture des correctifs : "migrationBackups" / "migrationBackupSkipped" / "migrationBackupFailed" (R-01),
-- "expiredLockAsked" (R-02), "departureRecovered" (R-03 : instantané écrit en arrière-plan ou à l'arrêt).
function PlayerDataService.GetAnomalies(): { [string]: number }
	return table.clone(anomalies)
end

-- Diagnostic de la libération par MessagingService (MET_Debug "SessionRelease").
function PlayerDataService.GetReleaseStats(): { [string]: any }
	local waiting = 0
	for _ in waitingUserIds do
		waiting += 1
	end
	return {
		enabled = releaseEnabled,
		topic = releaseTopic,
		jobId = game.JobId,
		waiting = waiting,
		published = releaseStats.published,
		publishErrors = releaseStats.publishErrors,
		received = releaseStats.received,
		ignored = releaseStats.ignored,
		wakes = releaseStats.wakes,
		cleared = releaseStats.cleared,
		lockExpirySeconds = LOCK_EXPIRY_SECONDS,
	}
end

-- SAV-02 point 3 : la sauvegarde de ce joueur est-elle « en attente » (écritures ratées de suite) ?
function PlayerDataService.IsSavePending(player: Player): boolean
	local state = sessions[player]
	return state ~= nil and SessionLock.IsPending(state.failedSaves)
end

-- TP-2 (relecture QA du 2026-12-11) : panne DataStore SIMULÉE, toutes les écritures (chargements compris) échouent.
-- Permis seulement en Studio ET sur un store de test ou en mémoire (CanResetProfile) ; jamais sur un serveur publié.
function PlayerDataService.SetWriteFailureForDebug(on: boolean): boolean
	if on and not PlayerDataService.CanResetProfile() then
		return false
	end
	debugWriteFailure = on == true
	warn(
		`[PlayerData] MET_Debug SaveFail : écritures {if debugWriteFailure then "EN ÉCHEC (simulé)" else "rétablies"}`
	)
	return true
end

PlayerDataService.Help = table.freeze({
	"SaveFail(true|false) : Studio + store de test : toutes les écritures DataStore échouent (panne simulée, TP-2)",
	"SaveHealth(joueur?) : écritures ratées de suite, « sauvegarde en attente », instantanés gardés, compteurs",
})

function PlayerDataService.Register(
	commands: Commands,
	resolvePlayer: (unknown) -> Player?,
	noPlayer: (unknown) -> Reply
)
	commands.SaveFail = function(on: unknown): Reply
		local done = PlayerDataService.SetWriteFailureForDebug(on == true)
		return {
			ok = done,
			error = if done then nil else "Studio + store _DEV ou mémoire seulement",
			failing = debugWriteFailure,
		}
	end
	commands.SaveHealth = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local state = sessions[player]
		local keptFinals = 0
		for _ in finals do
			keptFinals += 1
		end
		return {
			ok = true,
			loaded = state ~= nil,
			failedSaves = if state then state.failedSaves else nil,
			pending = PlayerDataService.IsSavePending(player),
			attribute = player:GetAttribute(ATTR.SavePending),
			failing = debugWriteFailure,
			keptFinals = keptFinals,
			anomalies = table.clone(anomalies),
		}
	end
end

-- MET_Debug "ResetProfile" (Studio, store _DEV ou en mémoire) : champs v8 de l'alpha remis à leurs défauts. Au lot 1,
-- PlayerDataService est le seul propriétaire de ces champs ; chaque lot reprendra la remise à zéro de son champ.
function PlayerDataService.ResetAlphaForDebug(player: Player): boolean
	if not PlayerDataService.CanResetProfile() then
		return false
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end
	local defaults = AlphaSave.Defaults()
	local data = profile.Data
	data.domain = defaults.domain
	data.staff = defaults.staff
	data.away = defaults.away
	data.returnReward = defaults.returnReward
	data.chalet = defaults.chalet
	data.collection = defaults.collection
	data.discoveries = defaults.discoveries
	data.guide = defaults.guide
	data.social = defaults.social
	PlayerDataService.MarkDirty(player)
	return true
end

-- Refonte B2 : MET_Debug "ResetProfile" (mêmes conditions) : les 6 champs de la refonte à leurs défauts (Réveil de la
-- station, personne d'embauché, niveau 1, cadeau du jour 1 prêt). Les attributs des services de la refonte sont
-- republiés au prochain chargement : relancer Play après la remise à neuf.
function PlayerDataService.ResetRefonteForDebug(player: Player): boolean
	if not PlayerDataService.CanResetProfile() then
		return false
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end
	local defaults = RefonteSave.Defaults()
	local data = profile.Data
	data.onboarding = defaults.onboarding
	data.crew = defaults.crew
	data.upgrades = defaults.upgrades
	data.progress = defaults.progress
	data.boosts = defaults.boosts
	data.daily = defaults.daily
	PlayerDataService.MarkDirty(player)
	return true
end

-- MET_Debug "ResetProfile" (2026-12-10, avant les tests PS5 ; mêmes conditions : Studio ET store _DEV ou en mémoire,
-- JAMAIS la production) : TOUT le profil remplacé par un profil NEUF (PlayerData.Default : temps de jeu, sessions,
-- réglages, « déjà vu », accueil compris), modifié sur place (les services gardent la même table) ; le temps de jeu de
-- la session repart de zéro. Les services remettent ensuite leur état en mémoire (DebugService) ; relancer Play.
function PlayerDataService.ResetAllForDebug(player: Player): boolean
	if not PlayerDataService.CanResetProfile() then
		return false
	end
	local state = sessions[player]
	if state == nil or state.removing or state.released or state.lockLost then
		return false
	end
	local fresh = PlayerData.Default(os.time()) :: any
	local data = state.profile.Data :: any
	table.clear(data)
	for key, value in fresh do
		data[key] = value
	end
	state.playMark = os.clock()
	PlayerDataService.MarkDirty(player)
	return true
end

-- ===== Profil d'essai (MET_Debug « TrialProfile », Studio, 2026-12-11 ; Utilities/TrialProfileRules) =====

function PlayerDataService.IsTrial(player: Player): boolean
	local state = sessions[player]
	return state ~= nil and state.trial
end

function PlayerDataService.TrialContext(player: Player): TrialProfileRules.Context
	return {
		isStudio = RunService:IsStudio(),
		storeAllowed = PlayerDataService.CanResetProfile(),
		loaded = PlayerDataService.GetProfile(player) ~= nil,
		trial = PlayerDataService.IsTrial(player),
		userId = player.UserId,
	}
end

function PlayerDataService.GetTrialInfo(player: Player): { [string]: any }
	return {
		trial = PlayerDataService.IsTrial(player),
		key = keyFor(player.UserId),
		realKey = TrialProfileRules.RealKey(player.UserId),
		markerKey = TrialProfileRules.MarkerKey(player.UserId),
		store = PlayerDataService.GetStoreName(),
	}
end

-- Allume (nouvel essai, n + 1 : clé jamais utilisée, profil neuf) ou éteint le repère trialmode_<UserId>, puis
-- déconnecte le joueur si la clé du prochain chargement change (allumer : toujours ; éteindre : si un essai est en
-- cours). Le départ sauvegarde la session EN COURS sur SA clé et relâche son verrou (chemin habituel). Échec de
-- l'écriture du repère : rien ne change, aucune déconnexion. Yield.
-- `reopen` (avec on = true) : numéro d'un essai déjà ouvert à retrouver au lieu d'un neuf.
function PlayerDataService.SetTrialForDebug(player: Player, on: boolean, reopen: number?): (boolean, string?)
	local allowed, refusal = TrialProfileRules.CheckSwitch(PlayerDataService.TrialContext(player))
	if not allowed then
		return false, refusal
	end
	local userId = player.UserId
	local written: TrialProfileRules.Marker? = nil
	local ok, err = updateWithRetry(
		`repère d'essai {TrialProfileRules.MarkerKey(userId)}`,
		TrialProfileRules.MarkerKey(userId),
		function(current: unknown)
			local marker = if reopen ~= nil
				then TrialProfileRules.ReopenMarker(current, reopen, os.time())
				else TrialProfileRules.NextMarker(current, on, os.time())
			written = marker
			if marker == nil then
				return nil -- numéro jamais ouvert : rien n'est écrit
			end
			return marker, { userId }
		end
	)
	if ok and written == nil and reopen ~= nil then
		return false, `essai n° {reopen} jamais ouvert : rien n'a changé`
	end
	if not ok or written == nil then
		return false, `repère d'essai non écrit ({err or "?"}) : rien n'a changé`
	end
	local marker = written :: TrialProfileRules.Marker
	local wasTrial = PlayerDataService.IsTrial(player)
	print(
		`[PlayerData] Studio : repère d'essai de {userId} {if on then "ALLUMÉ" else "éteint"} `
			.. (if on then `(prochain chargement : {TrialProfileRules.TrialKey(userId, marker.n)})` else "")
	)
	if on or wasTrial then
		player:Kick(
			if reopen ~= nil
				then TrialProfileRules.KickReopen
				elseif on then TrialProfileRules.KickEnter
				else TrialProfileRules.KickExit
		)
	end
	return true, nil
end

-- ===== Cycle de vie =====

function PlayerDataService.Init()
	-- S1-02 : « fermé par défaut ». Hors Studio, une place absente des deux listes ne reçoit AUCUN store.
	local placeId = game.PlaceId
	local isProduction = Deployment.ProductionPlaceIds[placeId] == true
	local isTest = Deployment.TestPlaceIds[placeId] == true
	local devName = Deployment.StoreName .. Deployment.DevSuffix
	if RunService:IsStudio() then
		storeName = devName
	elseif isProduction and isTest then
		dataDisabled = true
		warn(
			`[PlayerData] ERREUR : Place {placeId} présente dans ProductionPlaceIds ET TestPlaceIds `
				.. "(Config.Deployment) : données désactivées."
		)
		return
	elseif isProduction then
		storeName = Deployment.StoreName
	elseif isTest then
		storeName = devName
	else
		dataDisabled = true
		warn(
			`[PlayerData] ERREUR : Place {placeId} absente de Deployment (ProductionPlaceIds / TestPlaceIds) : `
				.. "données désactivées, chaque joueur sera expulsé sans lecture ni écriture."
		)
		return
	end
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(storeName)
	end)
	if ok then
		store = dataStoreBackend(result)
	elseif RunService:IsStudio() then
		switchToMemory(tostring(result))
	else
		-- store reste nil : tout chargement échouera proprement (Kick), aucune écriture.
		warn(`[PlayerData] DataStore {storeName} indisponible : {result}`)
	end
end

function PlayerDataService.Start()
	print(`[PlayerData] Store : {PlayerDataService.GetStoreName()}`)
	-- Abonnement en tâche séparée (SubscribeAsync rend la main) : les chargements ne l'attendent pas.
	task.spawn(startReleaseMessaging)
	Players.PlayerAdded:Connect(loadProfile)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		if loadTickets[player] == nil and sessions[player] == nil then
			task.spawn(loadProfile, player)
		end
	end
	game:BindToClose(onClose)

	-- Autosauvegarde : rafraîchit aussi le verrou (lockedAt) bien avant son expiration.
	while true do
		task.wait(AUTOSAVE_INTERVAL)
		for _, state in sessions do
			if not state.removing then
				task.spawn(saveSession, state, false)
			end
		end
	end
end

return PlayerDataService
