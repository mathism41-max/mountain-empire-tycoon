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
--   fenêtre (10 dernières minutes OUVERTES, recettes "Customer" divisées par le groupe (Fête…) et par l'affiche ×
--   soir : OfflineRules.BaseCustomer, COFFRES_V7 §19.1). Aucune sauvegarde anticipée : l'autosauvegarde (120 s) et la sauvegarde de départ emportent ces valeurs.
-- - « Jouer seul » (lot V1-5) : MarkTeleport(player) AVANT la sauvegarde de départ ; au chargement de l'autre côté,
--   le règlement voit `teleport` et ne verse rien (ce n'est pas une absence). ClearTeleport si la téléportation échoue.
-- - Plafond d'absence (DEC-107 J, OfflineRules.MaxSecondsFor) : 2 h + Veilleur de nuit donné par le palier (5 h aux
--   paliers 2 à 7) + 30 min avec le grand chalet achevé + 15 min par chalet 2 ou 3 ouvert, 8 h au plus. Au-delà de 2 h,
--   taux divisé par 5. Rien avant le carnet (issue "Awakening"). Crédit plafonné à 25 % des recettes du palier
--   (EconomyAlpha.Offline.CreditCapCentsByTier × CustomerSpend.Permanent), profil de la courbe B seulement.
-- - Relecture QA M3 : boutique Robux allumée pour ce joueur : le règlement attend que la possession du pass ×2 soit
--   connue (RobuxPasses.IsKnown), au plus Monetization.OfflinePassWaitSeconds (OfflineRules.PassWaitOver), profil
--   revérifié ensuite ; sinon le plafond serait calculé sans le pass alors que la référence contient la recette ×2.
--
-- API publique (serveur) :
--   OfflineService.MarkTeleport(player): boolean        -- lot V1-5 : la prochaine arrivée n'est pas une absence
--   OfflineService.ClearTeleport(player): boolean       -- lot V1-5 : téléportation échouée, le joueur reste
--   OfflineService.GetLastSettlement(player): OfflineSettlement?  -- règlement du chargement de cette session
--   OfflineService.GetArrivalDepartedAt(player): number? -- QA M4 : `away.departedAt` lu au chargement (0 = inconnu) ;
--                                                        -- SEC-02 : aussi fourni à BoostService (Coup de feu)
--   OfflineService.GetReference(player): number?        -- référence courante de la fenêtre (diagnostic)
--   OfflineService.SimulateAbsenceForDebug(player, seconds): OfflineSettlement?  -- Studio : règlement réel simulé
-- - A3 (DEC-148 point 3, drapeau Features.OfflineBox) : caisse hors ligne visible. Attribut OfflineBoxSeconds = temps
--   pour remplir la caisse si le joueur part maintenant (OfflineRules.BoxSeconds : absence comptée au plus, 0 avant le
--   carnet, station fermée ou sans référence), mis à jour toutes les REFERENCE_EVERY s ; OfflineBoxFull = caisse
--   pleine au retour (OfflineRules.BoxFull), posé au règlement. Affichage seulement (carte « Bon retour », message à
--   l'ouverture du menu Roblox : Controllers/CommunityController). A8 : TelemetryService.Gift("OfflineReturn", minutes
--   comptées, "Full" | "Partial") à chaque versement.
-- Attributs Player : OfflineIncomeCents, OfflineIncomeMinutes, OfflineBoxSeconds, OfflineBoxFull. Remote : Notice
-- (serveur -> client).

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
local MultPrices = require(Shared.Utilities.MultPrices)
local MultRules = require(Shared.Utilities.MultRules)

-- DEC-183 (Play du 15/12 : 5,6 M € pour 15 min d'absence à 3,4 Md €/s) : avec les achats multiplicatifs, la référence
-- hors ligne suit la VRAIE recette mesurée (fenêtre des encaissements clients, temporaires ôtés) ; les plafonds de
-- l'ancienne courbe B (1,5 M €/min) ne s'appliquent plus. Garde-fou : 8 h d'absence ne dépassent jamais Limits.MaxCents.
-- Audit du 17/12 (point B) : valeur lue dans MultPrices.OfflineRefCap, la même que la relecture (AlphaSave).
local MULT_REF_CAP = MultPrices.OfflineRefCap()

local function refCapOf(data: any): number
	if MultPrices.Enabled() then
		return MULT_REF_CAP
	end
	return RenownTier.OfflineRefCap(data)
end

-- DEC-185 : économie multiplicative : 10 % des €/s, 2 h puis jusqu'à 4 h (Config/EconomyOffline) ; sinon DEC-107 J.
local function maxSecondsOf(data: any): number
	if MultPrices.Enabled() then
		return OfflineRules.MultMaxSeconds(MultRules.OpenTier(data) or 0)
	end
	return OfflineRules.MaxSecondsFor(data)
end

local function configOf(): any
	return if MultPrices.Enabled() then OfflineRules.MultConfig() else nil
end
local V1 = require(Shared.Types.V1)

local BoostService = require(script.Parent.BoostService)
local CustomerSpend = require(script.Parent.CustomerSpend)
local EconomyService = require(script.Parent.EconomyService)
local FeatureGate = require(script.Parent.FeatureGate)
local Features = require(Shared.Config.Features)
local PlayerDataService = require(script.Parent.PlayerDataService)
local RobuxPasses = require(script.Parent.RobuxPasses)
local StationService = require(script.Parent.StationService)
local TelemetryService = require(script.Parent.TelemetryService)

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
-- QA M3 : joueurs dont le règlement attend la possession du pass ×2.
local waiting: { [Player]: boolean } = {}
local PASS_POLL_SECONDS = 0.25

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
	-- carnet, crédit plafonné à une fraction du palier (courbe B seulement) × facteur permanent (radio × pass ×2 :
	-- CustomerSpend.Permanent ; possession du pass attendue avant le règlement, relecture QA M3).
	local maxSeconds = maxSecondsOf(data)
	local creditCap = if MultPrices.Enabled()
		then nil
		else OfflineRules.CreditCapFor(data, CustomerSpend.Permanent(player))
	-- Relecture QA MA6 : plafond de la référence = garde-fou actuel (profil v17) ou plafond du palier (profil v18).
	local result, consumed = OfflineRules.Settle(
		data.away,
		now,
		maxSeconds,
		configOf(),
		refCapOf(data),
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
	-- A3 : caisse pleine au retour ? (posé AVANT la Notice : la carte le lit à l'ouverture)
	local full = OfflineRules.BoxFull(result, maxSeconds)
	if Features.OfflineBox then
		player:SetAttribute(PATTR.OfflineBoxFull, if full then true else nil)
	end
	publish(player, result.cents, result.seconds // 60, result.capped)
	if result.outcome == "Paid" and result.cents > 0 then
		TelemetryService.Gift(player, "OfflineReturn", result.seconds // 60, if full then "Full" else "Partial")
	end
	print(
		`[Offline] {player.UserId} : {result.outcome}, absence {result.absenceSeconds} s, comptée {result.seconds} s `
			.. `(max {maxSeconds} s), taux {result.ratePct} %, {result.cents} centimes`
			.. (if result.capped then ` (plafond du palier {creditCap})` else "")
	)
	return result
end

local function settleLoaded(player: Player, profile: PlayerDataService.Profile)
	if tracked[player] ~= nil or PlayerDataService.GetProfile(player) ~= profile then
		return -- déjà réglé dans cette session ou profil remplacé (départ pendant l'attente)
	end
	local departed = profile.Data.away.departedAt
	local departedAt = if typeof(departed) == "number" and departed == departed and departed > 0 then departed else 0
	local settlement = settle(player, profile.Data, os.time())
	tracked[player] =
		{ window = OfflineRules.NewWindow(), pending = 0, settlement = settlement, departedAt = departedAt }
end

-- Relecture QA M3 : possession du pass ×2 connue ? (boutique éteinte pour ce joueur : sans objet, le pass ne compte pas)
local function passKnown(player: Player): boolean
	return not FeatureGate.IsOn("RobuxShop", player) or RobuxPasses.IsKnown(player, "X2")
end

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if tracked[player] ~= nil or waiting[player] or PlayerDataService.GetProfile(player) ~= profile then
		return -- déjà réglé (ou en attente) dans cette session (rattrapage du Start) ou profil remplacé
	end
	if passKnown(player) then
		settleLoaded(player, profile)
		return
	end
	-- Relecture QA M3 : le plafond du crédit compte le pass ×2 ; sa possession est demandée de façon asynchrone dans le
	-- même ProfileLoaded. On attend qu'elle soit connue, au plus Monetization.OfflinePassWaitSeconds (OfflineRules
	-- .PassWaitOver), profil revérifié ensuite. Pendant l'attente, `tick` ne touche pas `away` (joueur non suivi).
	waiting[player] = true
	RobuxPasses.Refresh(player)
	task.spawn(function()
		local started = os.clock()
		while not OfflineRules.PassWaitOver(passKnown(player), os.clock() - started) do
			task.wait(PASS_POLL_SECONDS)
			if PlayerDataService.GetProfile(player) ~= profile then
				break
			end
		end
		waiting[player] = nil
		if not passKnown(player) then
			warn(
				`[Offline] {player.UserId} : possession du pass ×2 inconnue après l'attente, règlement sans le pass`
			)
		end
		settleLoaded(player, profile)
	end)
end

-- Recette client : comptée sans AUCUN temporaire (COFFRES_V7 §19.1) : ni Fête / groupe, ni affiche, ni soir
-- (facteurs lus à l'encaissement). Relecture QA ItemsV7 (2026-12-11) : l'affiche et le soir entraient dans la
-- référence (affiche bue avant de partir = ×1,2 sur jusqu'à 8 h d'absence).
local function onBalanceChanged(player: Player, _balance: number, delta: number, reason: string)
	local entry = tracked[player]
	if entry and reason == "Customer" and delta > 0 then
		-- DEC-185 : pas de doublement Robux hors ligne : le pass x2 est ôté de la référence (économie multiplicative).
		local temporary = CustomerSpend.Temporary(player)
			* (if MultPrices.Enabled() then CustomerSpend.PassFactor(player) else 1)
		entry.pending += OfflineRules.BaseCustomer(delta, BoostService.GetSpendMultiplier(player), temporary)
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
			local ref = OfflineRules.Reference(entry.window, refCapOf(profile.Data))
			if ref ~= nil then
				away.refCents = ref
			end
			-- A3 : temps pour remplir la caisse si le joueur part maintenant (affichage seulement).
			if Features.OfflineBox then
				local box = OfflineRules.BoxSeconds(
					OfflineRules.EligibleFor(profile.Data),
					open,
					away.refCents,
					maxSecondsOf(profile.Data)
				)
				if player:GetAttribute(PATTR.OfflineBoxSeconds) ~= box then
					player:SetAttribute(PATTR.OfflineBoxSeconds, box)
				end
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
	return OfflineRules.Reference(entry.window, if profile then refCapOf(profile.Data) else nil)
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
	local ref = OfflineRules.Reference(entry.window, refCapOf(profile.Data))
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
	-- SEC-02 : BoostService lit le dernier instant de présence (garde d'arrivée du Coup de feu) sans requérir ce module
	-- (OfflineService requiert déjà BoostService).
	BoostService.SetArrivalProvider(OfflineService.GetArrivalDepartedAt)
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
		waiting[player] = nil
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
