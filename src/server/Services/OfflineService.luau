--!strict
-- OfflineService : gains hors ligne plafonnés (D11, DEC-029 point 5, DEC-066 ; CONTENU_V1 §3.7, PHASE4 B1) : revenu de référence sans boost pendant la session, départ noté dans `away`, règlement UNE fois au chargement suivant, carte de retour. Propriétaire : lead-luau-developer.
--
-- Garanties (skill roblox-security-review ; docs/TechnicalArchitecture.md) :
-- - SEUL écrivain du champ v8 `away` (Types/Alpha.AwayData). Horloge SERVEUR seulement (os.time).
-- - Aucune Remote client -> serveur : rien ne se réclame (R3). Le client reçoit seulement la Remote "Notice"
--   { kind = "OfflineIncome", cents, minutes } et les attributs OfflineIncomeCents / OfflineIncomeMinutes (contrat :
--   Types/V1.OfflineIncomeNotice).
-- - Règlement au chargement (OfflineRules.Settle) : « état avant argent » : `away` CONSOMMÉ (departedAt = 0,
--   teleport = false) dans le même pas synchrone que le crédit ; un second chargement ne verse rien. Profil et
--   versement partent dans le même instantané de sauvegarde (MarkDirty) : un serveur qui tombe avant d'écrire ne
--   perd ni ne double rien (l'ancien `away` et l'ancien solde sont relus ensemble).
-- - Argent : payeur RÉSERVÉ (EconomyService.IssueOfflinePayer, raison "Offline"), jamais Credit public. Montant borné
--   par le plafond du solde (Limits.MaxCents).
-- - Pendant la session, chaque seconde : `away.departedAt` = maintenant (dernier instant de présence : après un
--   plantage, l'absence part de la dernière sauvegarde), `away.wasOpen` = station ouverte, `away.roles` = postes
--   embauchés (refonte : Guichet, Location, Buvette ; au plus 3) ; toutes les 10 s, `away.refCents` = référence de la
--   fenêtre (10 dernières minutes OUVERTES, recettes "Customer" divisées par le multiplicateur de la Fête). Aucune
--   sauvegarde anticipée : l'autosauvegarde (120 s) et la sauvegarde de départ emportent ces valeurs.
-- - « Jouer seul » (lot V1-5) : MarkTeleport(player) AVANT la sauvegarde de départ ; au chargement de l'autre côté,
--   le règlement voit `teleport` et ne verse rien (ce n'est pas une absence). ClearTeleport si la téléportation échoue.
-- - Plafond d'absence (DEC-107 J, OfflineRules.MaxSecondsFor) : 2 h + Veilleur de nuit donné par le palier (5 h aux
--   paliers 2 à 7) + 30 min avec le grand chalet achevé + 15 min par chalet 2 ou 3 ouvert, 8 h au plus. Au-delà de 2 h,
--   taux divisé par 5. Rien avant le carnet (issue "Awakening"). Crédit plafonné à 25 % des recettes du palier
--   (EconomyAlpha.Offline.CreditCapCentsByTier × CustomerSpend.Permanent), profil de la courbe B seulement.
--
-- API publique (serveur) :
--   OfflineService.MarkTeleport(player): boolean        -- lot V1-5 : la prochaine arrivée n'est pas une absence
--   OfflineService.ClearTeleport(player): boolean       -- lot V1-5 : téléportation échouée, le joueur reste
--   OfflineService.GetLastSettlement(player): OfflineSettlement?  -- règlement du chargement de cette session
--   OfflineService.GetArrivalDepartedAt(player): number? -- QA M4 : `away.departedAt` lu au chargement (0 = inconnu)
--   OfflineService.GetReference(player): number?        -- référence courante de la fenêtre (diagnostic)
--   OfflineService.SimulateAbsenceForDebug(player, seconds): OfflineSettlement?  -- Studio : règlement réel simulé
-- Attributs Player : OfflineIncomeCents, OfflineIncomeMinutes. Remote : Notice (serveur -> client).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local CrewRules = require(Shared.Utilities.CrewRules)
local Limits = require(Shared.Config.Limits)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local OfflineRules = require(Shared.Utilities.OfflineRules)
local PlayerData = require(Shared.Types.PlayerData)
local Refonte = require(Shared.Types.Refonte)
local RenownTier = require(Shared.Utilities.RenownTier)
local V1 = require(Shared.Types.V1)

local BoostService = require(script.Parent.BoostService)
local CustomerSpend = require(script.Parent.CustomerSpend)
local EconomyService = require(script.Parent.EconomyService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local StationService = require(script.Parent.StationService)

type OfflineSettlement = V1.OfflineSettlement

local PATTR = ClientContract.PlayerAttributes
local REFERENCE_EVERY = 10
local IS_STUDIO = RunService:IsStudio()

-- Suivi d'une session réglée : fenêtre de référence et recettes de la seconde en cours (déjà sans boost).
-- `departedAt` : valeur de `away.departedAt` LUE AU CHARGEMENT, avant le règlement (QA M4 : SignatureService).
type Tracked = { window: OfflineRules.Window, pending: number, settlement: OfflineSettlement, departedAt: number }

local OfflineService = {}

local payOffline: ((Player, number) -> boolean)? = nil
local tracked: { [Player]: Tracked } = {}

local function hiredPosts(crew: Refonte.CrewData): number
	local count = 0
	for _, record in crew do
		if CrewRules.IsHired(record) then
			count += 1
		end
	end
	return math.min(count, OfflineRules.MaxRoles)
end

local function publish(player: Player, cents: number, minutes: number, capped: boolean)
	player:SetAttribute(PATTR.OfflineIncomeCents, cents)
	player:SetAttribute(PATTR.OfflineIncomeMinutes, minutes)
	player:SetAttribute(PATTR.OfflineIncomeCapped, capped and cents > 0)
	if cents > 0 then
		local notice: V1.OfflineIncomeNotice = { kind = "OfflineIncome", cents = cents, minutes = minutes }
		Net.FireClient(Network.Names.Notice, player, notice)
	end
end

-- Règle `away` (consommé AVANT le crédit) et verse. Synchrone (aucun yield entre la lecture et le crédit).
local function settle(player: Player, data: PlayerData.PlayerData, now: number): OfflineSettlement
	-- DEC-107 J : 2 h à 8 h (Veilleur de nuit par palier, grand chalet, chalets 2 et 3), heures de nuit, rien avant le
	-- carnet, crédit plafonné à une fraction du palier (courbe B seulement) × facteur permanent (radio ; le pass ×2
	-- s'ajoutera à CustomerSpend.Permanent quand il existera).
	local maxSeconds = OfflineRules.MaxSecondsFor(data)
	local creditCap = OfflineRules.CreditCapFor(data, CustomerSpend.Permanent(player))
	-- Relecture QA MA6 : plafond de la référence = garde-fou actuel (profil v17) ou plafond du palier (profil v18).
	local result, consumed = OfflineRules.Settle(
		data.away,
		now,
		maxSeconds,
		nil,
		RenownTier.OfflineRefCap(data),
		creditCap,
		OfflineRules.EligibleFor(data)
	)
	data.away = consumed
	local cents = math.min(result.cents, math.max(0, Limits.MaxCents - data.cents))
	local pay = payOffline
	if cents > 0 and pay ~= nil and pay(player, cents) then
		result.cents = cents
	else
		if result.outcome == "Paid" then
			warn(`[Offline] {player.UserId} : versement de {result.cents} centimes refusé (plafond du solde)`)
		end
		result.cents = 0
	end
	PlayerDataService.MarkDirty(player)
	publish(player, result.cents, result.seconds // 60, result.capped)
	print(
		`[Offline] {player.UserId} : {result.outcome}, absence {result.absenceSeconds} s, comptée {result.seconds} s `
			.. `(max {maxSeconds} s), taux {result.ratePct} %, {result.cents} centimes`
			.. (if result.capped then ` (plafond du palier {creditCap})` else "")
	)
	return result
end

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if tracked[player] ~= nil or PlayerDataService.GetProfile(player) ~= profile then
		return -- déjà réglé dans cette session (rattrapage du Start) ou profil remplacé
	end
	local departed = profile.Data.away.departedAt
	local departedAt = if typeof(departed) == "number" and departed == departed and departed > 0 then departed else 0
	local settlement = settle(player, profile.Data, os.time())
	tracked[player] =
		{ window = OfflineRules.NewWindow(), pending = 0, settlement = settlement, departedAt = departedAt }
end

-- Recette client : comptée sans l'effet de la Fête (multiplicateur lu à l'encaissement).
local function onBalanceChanged(player: Player, _balance: number, delta: number, reason: string)
	local entry = tracked[player]
	if entry and reason == "Customer" and delta > 0 then
		entry.pending += OfflineRules.Unboosted(delta, BoostService.GetSpendMultiplier(player))
	end
end

local function tick(count: number)
	local now = os.time()
	for player, entry in tracked do
		local profile = PlayerDataService.GetProfile(player)
		if profile == nil then
			continue -- départ en cours : `away` n'est plus modifié (la sauvegarde de départ l'a déjà copié)
		end
		local open = StationService.IsOpen(player)
		if open then
			OfflineRules.Push(entry.window, entry.pending)
		end
		entry.pending = 0
		local away = profile.Data.away
		away.departedAt = now
		away.wasOpen = open
		away.roles = hiredPosts(profile.Data.crew)
		if count % REFERENCE_EVERY == 0 then
			local ref = OfflineRules.Reference(entry.window, RenownTier.OfflineRefCap(profile.Data))
			if ref ~= nil then
				away.refCents = ref
			end
		end
	end
end

-- ===== API publique =====

local function setTeleport(player: Player, on: boolean): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end
	profile.Data.away.teleport = on
	PlayerDataService.MarkDirty(player)
	return true
end

-- Lot V1-5 (« Jouer seul ») : à appeler AVANT la sauvegarde de départ de la téléportation.
function OfflineService.MarkTeleport(player: Player): boolean
	return setTeleport(player, true)
end

-- Lot V1-5 : la téléportation a échoué et le joueur reste ici ; son prochain départ redevient une absence.
function OfflineService.ClearTeleport(player: Player): boolean
	return setTeleport(player, false)
end

function OfflineService.GetLastSettlement(player: Player): OfflineSettlement?
	local entry = tracked[player]
	return if entry then table.clone(entry.settlement) else nil
end

-- QA M4 (2026-12-09) : dernier instant de présence sur le serveur PRÉCÉDENT (`away.departedAt` tel qu'il a été LU au
-- chargement de ce profil ; 0 = inconnu ou profil neuf). Avant le règlement (ordre des écouteurs de ProfileLoaded non
-- garanti), la valeur du profil n'a encore été ni consommée ni réécrite par `tick` : elle est renvoyée telle quelle.
-- nil = profil pas encore chargé. Horloge serveur seulement : rien ne vient du client (jamais de TeleportData).
function OfflineService.GetArrivalDepartedAt(player: Player): number?
	local entry = tracked[player]
	if entry then
		return entry.departedAt
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local departed = profile.Data.away.departedAt
	return if typeof(departed) == "number" and departed == departed and departed > 0 then departed else 0
end

function OfflineService.GetReference(player: Player): number?
	local entry = tracked[player]
	local profile = PlayerDataService.GetProfile(player)
	if entry == nil then
		return nil
	end
	return OfflineRules.Reference(entry.window, if profile then RenownTier.OfflineRefCap(profile.Data) else nil)
end

-- MET_Debug "OfflineSimulate" (Studio seulement) : règle une absence simulée de `seconds` avec la référence et les
-- postes actuels, station ouverte, par le VRAI chemin (crédit "Offline", Notice, attributs). ATTENTION : en Studio, le
-- profil DEV est la sauvegarde PS5 du créateur ; l'argent versé y reste après "Save".
function OfflineService.SimulateAbsenceForDebug(player: Player, seconds: number): OfflineSettlement?
	local profile = PlayerDataService.GetProfile(player)
	local entry = tracked[player]
	if not IS_STUDIO or profile == nil or entry == nil or typeof(seconds) ~= "number" or seconds ~= seconds then
		return nil
	end
	local now = os.time()
	local away = profile.Data.away
	away.departedAt = now - math.floor(seconds)
	away.wasOpen = true
	away.teleport = false
	away.roles = hiredPosts(profile.Data.crew)
	local ref = OfflineRules.Reference(entry.window, RenownTier.OfflineRefCap(profile.Data))
	if ref ~= nil then
		away.refCents = ref
	end
	local settlement = settle(player, profile.Data, now)
	entry.settlement = settlement
	return table.clone(settlement)
end

-- ===== Cycle de vie =====

function OfflineService.Init()
	payOffline = EconomyService.IssueOfflinePayer()
end

function OfflineService.Start()
	EconomyService.BalanceChanged:Connect(onBalanceChanged)
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	-- Rattrapage : profils chargés avant cette connexion (ordre des Start non garanti).
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		tracked[player] = nil
	end)
	task.spawn(function()
		local count = 0
		while true do
			task.wait(1)
			count += 1
			local ok, err = pcall(tick, count)
			if not ok then
				warn(`[Offline] {err}`)
			end
		end
	end)
end

return OfflineService
