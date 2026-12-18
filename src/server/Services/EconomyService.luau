--!strict
-- EconomyService : seule porte d'entrée de l'argent (crédit, débit, solde de départ, journal des anomalies). Propriétaire : lead-luau-developer.
--
-- Garanties (D11 / DEC-012, GDD v1.1 §5, docs/TechnicalArchitecture.md §3) :
-- - Seul service qui modifie profile.Data.cents, startingBalanceGranted, stats.totalEarned, stats.totalSpent.
--   Mutation SYNCHRONE (aucun yield entre la vérification et l'écriture), puis attribut Cents, signal, MarkDirty
--   (sauf recettes "Customer", jalon 5 : autosauvegarde 120 s, voir publish).
-- - Montants en CENTIMES ENTIERS > 0 (EconomyRules). Le solde n'est jamais négatif (débit refusé si
--   insuffisant, sans débit partiel) et jamais au-dessus de Limits.MaxCents.
-- - Aucune Remote : aucun client ne peut créditer, débiter ni lire autre chose que l'attribut Cents.
-- - AUCUN revenu continu (D11) : aucune boucle de revenu ici (les recettes "Customer" viennent des visiteurs
--   simulés par VisitorService, station ouverte, joueur présent). Gains hors ligne plafonnés (DEC-066, lot V1-1) :
--   raison "Offline", payeur RÉSERVÉ à OfflineService (IssueOfflinePayer), une fois par chargement.
-- - Solde de départ (Config StartingBalance) versé UNE fois par sauvegarde, au premier chargement
--   (startingBalanceGranted), y compris pour un profil migré depuis v1.
-- - Raison "Debug" refusée hors Studio.
-- - Anomalies (journalisées, un warn par joueur et par type, crédit NON bloqué) : "largeCredit" (crédit unique
--   > Guards.LargeCreditCents), "earnRate" (Customer + Objective > seuil du joueur sur une fenêtre de 60 s :
--   EconomyRules.EarnRateThresholdCents, proportionnel au niveau depuis le 2026-12-09, jamais sous
--   Guards.EarnedPerMinuteWarnCents ; StoryFind compte aussi, GDD v1.4 §11.3), "balanceCap" (crédit refusé ou rogné au plafond ; QA A2 : recette client rognée, notée une fois par session), "debugOutsideStudio" (refusé),
--   "reservedReason" (Credit public appelé avec "Starting" ou "Objective" : refusé, E2-04).
-- - E2-04 : Credit PUBLIC n'accepte que "Customer", "Refund" et "Debug" (EconomyRules.IsPublicCreditReason).
--   "Starting" n'est versé que par onProfileLoaded (drapeau startingBalanceGranted) ; "Objective" que par la
--   fonction remise UNE SEULE FOIS à ObjectiveService (IssueObjectivePayer, appelée dans son Init) ; "StoryFind"
--   (trouvaille d'Émile) que par celle remise UNE SEULE FOIS à StoryService (IssueStoryFindPayer).
-- - Schéma v7 (GDD v1.4 §11.3) : stats.customerEarned (recettes "Customer" cumulées) et stats.bonusEarned (primes
--   "Objective" + trouvailles "StoryFind" cumulées), lus par StoryRules.BonusCap pour le plafond D11 (35 %).
--
-- API publique (serveur seulement) :
--   EconomyService.BalanceChanged : Signal<(Player, number newCents, number delta, MoneyReason)>
--   EconomyService.GetBalance(player): number?                         -- nil si profil non chargé
--   EconomyService.CanAfford(player, cents): boolean
--   EconomyService.Credit(player, cents, reason: CreditReason): boolean -- "Customer" | "Refund" | "Debug"
--   EconomyService.IssueObjectivePayer(): (Player, number) -> boolean  -- une seule fois (ObjectiveService)
--   EconomyService.IssueStoryFindPayer(): (Player, number) -> boolean  -- une seule fois (StoryService)
--   EconomyService.IssueDailyGiftPayer(): (Player, number) -> boolean  -- une seule fois (DailyGiftService, refonte B2)
--   EconomyService.IssueOfflinePayer(): (Player, number) -> boolean    -- une seule fois (OfflineService, lot V1-1)
--   EconomyService.IssueGuidePayer(): (Player, number) -> boolean      -- une seule fois (GuideService, lot V1-G)
--   Lot G1 (DEC-089 ; contrats seulement : aucun service ne les demande tant que leur drapeau est éteint) :
--   EconomyService.IssueQuestPayer(): (Player, number) -> boolean      -- une seule fois (QuestService, lot G5)
--   EconomyService.IssueVipPayer(): (Player, number) -> boolean        -- une seule fois (LegendService)
--   EconomyService.IssueRacePayer(): (Player, number) -> boolean       -- une seule fois (RaceService, lot G7)
--   EconomyService.IssuePackPayer(): (Player, number) -> boolean       -- une seule fois (RobuxShopService, raison "Pack")
--   EconomyService.IssuePurchaseRefundPayer(owner: "Chest" | "Shop"): (Player, number) -> boolean
--                                                                      -- une seule fois PAR propriétaire (G3, G4)
--   EconomyService.TryDebit(player, cents, reason: DebitReason): boolean
--   EconomyService.TryPay(player, cents, reason: DebitReason): boolean -- prix d'achat du serveur, 0 = offert
--   EconomyService.GetAnomalies(): { [string]: number }
--   EconomyService.SetEarnRateThreshold(player, cents)   -- VisitorService : seuil earnRate du joueur (§4 ter)
--   EconomyService.ResetProfileForDebug(player): boolean  -- MET_Debug "ResetProfile" (Studio, store _DEV)
--   EconomyService.RefreshRenown(player)                   -- courbe B : palier et facteur recalculés (attributs)
--   EconomyService.GetRenownFactor(player): number?        -- courbe B : facteur de recette client (nil en v17)
--   EconomyService.GetMultFactor(player): number           -- DEC-172/173 : facteur des achats multiplicatifs (1 éteint)
--   EconomyService.GetMultInfo(player): MultInfo?           -- idem, palier et achats comptés (MET_Debug) ; nil éteint
--   EconomyService.IncomePerSecondRef(player): number       -- test PS5 14/12 : €/s affichés sans la Fête (centimes / s)
--   EconomyService.SetPartyShareProvider(fn)                -- BoostService : part de la Fête dans la dépense (>= 1)
--
-- Achats multiplicatifs (DEC-172, DEC-173 D(a), lot 2 ; Features.MultiplicativeBuys, MultPrices.Enabled) : facteur déduit
-- du profil (MultRules.Compute), gardé en cache, recalculé à la lecture après un débit ou un remboursement (l'objet est
-- inscrit avant le débit : le facteur suivant le compte) et au plus tard toutes les MULT_STALE_SECONDS (démolition
-- d'un objet offert, sans argent). Attributs MultTier et MultFactor (affichage, lot 5). Drapeau éteint : facteur 1,
-- aucun calcul, aucun attribut, seuil largeCredit d'avant. Allumé, profil v17 : largeCredit = MultLargeCreditCents(R_ref)
-- (R_ref posé par VisitorService avec le seuil earnRate).
--
-- Courbe B (DEC-093, ARGENT_QUI_ACCELERE §22 et §26.2 ; SEULEMENT pour un profil v18, `rn` présent, c.-à-d.
-- EconomyRenown.Enabled = true au chargement ; un profil v17 suit exactement le chemin d'avant) :
-- - MA1 : un crédit qui ferait dépasser Limits.MaxCents (9e15) est ÉCRÊTÉ, jamais refusé (RenownRules.ClipCredit) :
--   anomalie "balanceCap" (écrêtage), attribut ReserveFull = true (message « Réserve pleine », ui-ux) ;
-- - MA1 : stats.totalEarned / customerEarned / bonusEarned en EUROS entiers + reste en centimes (rn.rest), addition
--   plafonnée à 2^53 - 1 (RenownRules.AddEarned) ; on y compte le montant réellement crédité ;
-- - largeCredit = max(300 €, 40 × R_ref) (R_ref posé par VisitorService avec le seuil) ; anomalie "refImplausible" si
--   R_ref > 4 × revenu de fin du palier (MA5) ;
-- - m4 : palier recalculé au chargement et après chaque débit (RenownTier.Compute) ; rn.tier = affichage seulement.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Economy = require(Shared.Config.Economy)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local EconomyTypes = require(Shared.Types.Economy)
local Features = require(Shared.Config.Features)
local Format = require(Shared.Utilities.Format)
local HandsOnRules = require(Shared.Utilities.HandsOnRules)
local Limits = require(Shared.Config.Limits)
local MultPrices = require(Shared.Utilities.MultPrices)
local MultRules = require(Shared.Utilities.MultRules)
local MultTypes = require(Shared.Types.Mult)
local RenownRules = require(Shared.Utilities.RenownRules)
local RenownTier = require(Shared.Utilities.RenownTier)
local Signal = require(Shared.Utilities.Signal)

local PlayerDataService = require(script.Parent.PlayerDataService)

type CreditReason = EconomyTypes.CreditReason
type DebitReason = EconomyTypes.DebitReason
type MoneyReason = EconomyTypes.MoneyReason

local EARN_WINDOW_SECONDS = 60
-- Achats multiplicatifs : âge maximal du facteur en cache (démolition sans remboursement, changement hors argent).
local MULT_STALE_SECONDS = 5
local IS_STUDIO = RunService:IsStudio()

local ATTR = ClientContract.PlayerAttributes

local EconomyService = {}

EconomyService.BalanceChanged = Signal.new() :: Signal.Signal<Player, number, number, MoneyReason>
-- Test PS5 du 14/12 (option A cachée) : palier des achats multiplicatifs CHANGÉ (joueur, nouveau palier). Les services des
-- plaques (village, sommet, V1, après-chalet) remettent alors leurs plaques à jour (clés du palier qui s'ouvre).
EconomyService.MultTierChanged = Signal.new() :: Signal.Signal<Player, number>

local anomalies: { [string]: number } = {}
local warnedAnomalies: { [number]: { [string]: boolean } } = {}
-- Fenêtre de gains par joueur (détection "earnRate").
local earnWindows: { [Player]: { startedAt: number, earned: number, limit: number } } = {}
-- Seuil « earnRate » du joueur (EconomyRules.EarnRateThresholdCents, VisitorService chaque seconde ; 2026-12-09).
local thresholds: { [Player]: number } = {}
-- Courbe B : référence R_ref (centimes / min) du joueur, posée avec le seuil (largeCredit en v18).
local references: { [Player]: number } = {}
-- Courbe B : facteur de recette client (RenownTier.Compute), recalculé par RefreshRenown ; absent pour un profil v17.
local renownFactors: { [Player]: number } = {}
-- Achats multiplicatifs (lot 2) : facteur en cache (MultRules.Compute), marqué après un débit ou un remboursement.
local multCache: { [Player]: { info: MultTypes.MultInfo, at: number, dirty: boolean } } = {}
-- Achats multiplicatifs, profil v17 : R_ref (centimes / min) posé avec le seuil, pour largeCredit.
local multReferences: { [Player]: number } = {}
-- Test PS5 du 14/12 : référence « €/s affichés sans la Fête » relevée chaque seconde (EconomyRules.IncomeRefStep).
local incomeRefs: { [Player]: EconomyRules.IncomeRefState } = {}
local incomeRefValues: { [Player]: number } = {}
local partyShareOf: ((Player) -> number)? = nil
-- QA A2 : anomalie « balanceCap » notée UNE fois par session (le solde au plafond la déclencherait à chaque seconde).
local capNoted: { [Player]: boolean } = {}

local function noteCap(player: Player, record: () -> ())
	if not capNoted[player] then
		capNoted[player] = true
		record()
	end
end

local function markMultDirty(player: Player)
	local entry = multCache[player]
	if entry then
		entry.dirty = true
	end
end

local function recordAnomaly(userId: number, kind: string, message: string)
	anomalies[kind] = (anomalies[kind] or 0) + 1
	local warned = warnedAnomalies[userId]
	if warned == nil then
		warned = {}
		warnedAnomalies[userId] = warned
	end
	if not warned[kind] then
		warned[kind] = true
		warn(`[Economy] Anomalie "{kind}" (joueur {userId}) : {message}`)
	end
end

local function trackEarnRate(player: Player, cents: number)
	local now = os.clock()
	local window = earnWindows[player]
	if window == nil or now - window.startedAt >= EARN_WINDOW_SECONDS then
		window = { startedAt = now, earned = 0, limit = 0 }
		earnWindows[player] = window
	end
	window.earned += cents
	-- Plus grand seuil vu pendant la fenêtre (une Fête ou une Heure de pointe qui finit en cours de minute ne déclenche rien).
	window.limit = math.max(window.limit, thresholds[player] or 0, Economy.Guards.EarnedPerMinuteWarnCents)
	local limit = window.limit
	if window.earned > limit then
		recordAnomaly(
			player.UserId,
			"earnRate",
			`{Format.Money(window.earned)} gagnés en moins de {EARN_WINDOW_SECONDS} s `
				.. `(seuil {Format.Money(limit)}, dont {Format.Money(Economy.Guards.EarnedPerMinuteWarnCents)} fixes)`
		)
	end
end

local function publish(player: Player, newBalance: number, delta: number, reason: MoneyReason)
	player:SetAttribute(ATTR.Cents, newBalance)
	EconomyService.BalanceChanged:Fire(player, newBalance, delta, reason)
	-- Jalon 5 : les recettes "Customer" arrivent chaque seconde (VisitorService) ; elles ne demandent pas de
	-- sauvegarde anticipée (sinon une écriture toutes les 10 s par joueur). Elles partent avec l'autosauvegarde
	-- (120 s), la prochaine action du joueur ou le départ : au pire 2 minutes de recettes perdues sur un crash.
	if reason ~= "Customer" then
		PlayerDataService.MarkDirty(player)
	end
end

-- ===== API publique =====

-- Correctif du 2026-12-09 : seuil de la garde « earnRate » de CE joueur pour une fenêtre de 60 s
-- (EconomyRules.EarnRateThresholdCents : niveau, arbre, Fête, nocturne, Heure de pointe, car d'Émile ; §4 ter), posé
-- chaque seconde par VisitorService. Serveur seulement (aucune Remote) ; valeur invalide -> seuil fixe de la Config.
-- Jamais sous Economy.Guards.EarnedPerMinuteWarnCents (trackEarnRate).
-- Courbe B (profil v18) : `referenceCents` = R_ref du joueur (EconomyRules.RenownReferenceCents), pour largeCredit et la
-- borne de vraisemblance MA5 ; ignoré pour un profil v17.
function EconomyService.SetEarnRateThreshold(player: Player, cents: number, referenceCents: number?)
	if cents ~= cents or cents <= 0 or cents == math.huge then
		thresholds[player] = nil
		return
	end
	thresholds[player] = cents
	local profile = PlayerDataService.GetProfile(player)
	local rn = if profile then profile.Data.rn else nil
	-- Achats multiplicatifs (lot 2) : R_ref d'un profil v17 (largeCredit proportionnel), seulement drapeau allumé.
	-- QA A3 : facteur revenu à 1 (VisitorService envoie nil : ouvreurs démolis) -> référence effacée, le seuil
	-- largeCredit redescend à Economy.Guards.LargeCreditCents.
	if rn == nil and MultPrices.Enabled() then
		local valid = referenceCents ~= nil and referenceCents == referenceCents and referenceCents > 0
		multReferences[player] = if valid then referenceCents else nil
	end
	if rn and referenceCents ~= nil and referenceCents == referenceCents and referenceCents > 0 then
		references[player] = referenceCents
		if not RenownRules.RefPlausible(referenceCents, rn.tier) then
			recordAnomaly(
				player.UserId,
				"refImplausible",
				`R_ref {Format.MoneyShort(referenceCents)}/min au-delà de la borne du palier {rn.tier}`
			)
		end
	end
	local window = earnWindows[player]
	if window then
		window.limit = math.max(window.limit, cents)
	end
end

function EconomyService.GetBalance(player: Player): number?
	local profile = PlayerDataService.GetProfile(player)
	return if profile then profile.Data.cents else nil
end

function EconomyService.CanAfford(player: Player, cents: number): boolean
	local balance = EconomyService.GetBalance(player)
	return balance ~= nil and EconomyRules.IsValidAmount(cents) and cents <= balance
end

-- Crédit interne (toutes les raisons). Synchrone. false si profil non chargé, montant invalide, raison
-- inconnue, plafond Limits.MaxCents atteint, ou raison "Debug" hors Studio.
local function credit(player: Player, cents: number, reason: CreditReason, expected: boolean?): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or EconomyTypes.CreditReasons[reason] ~= true then
		return false
	end
	if reason == "Debug" and not IS_STUDIO then
		recordAnomaly(profile.UserId, "debugOutsideStudio", `crédit Debug de {tostring(cents)} refusé`)
		return false
	end
	local data = profile.Data
	local rn = data.rn
	local newBalance: number
	local credited = cents
	if rn then
		-- Courbe B (MA1) : écrêté au plafond, jamais refusé (un montant invalide reste refusé).
		if not EconomyRules.IsValidAmount(cents) then
			return false
		end
		local clipped
		newBalance, credited, clipped = RenownRules.ClipCredit(data.cents, cents, Limits.MaxCents)
		if clipped then
			noteCap(player, function()
				recordAnomaly(
					profile.UserId,
					"balanceCap",
					`crédit {reason} de {cents} écrêté à {credited} (solde {data.cents}, plafond {Limits.MaxCents})`
				)
			end)
		end
	else
		local ok, applied, refusal = EconomyRules.ApplyCredit(data.cents, cents)
		if not ok and refusal == "Cap" and EconomyRules.ClipsAtCap(reason) then
			-- Relecture QA m-1 : argent d'un achat Robux, jamais refusé au plafond (le reçu doit pouvoir être accordé).
			-- QA A2 : recette client aussi, rognée jusqu'au plafond.
			local clippedBalance, clippedCents = EconomyRules.ClipCredit(data.cents, cents)
			noteCap(player, function()
				recordAnomaly(
					profile.UserId,
					"balanceCap",
					`crédit {reason} de {cents} écrêté à {clippedCents} (solde {data.cents}, plafond {Limits.MaxCents})`
				)
			end)
			ok, applied, credited = true, clippedBalance, clippedCents
		end
		if not ok then
			if refusal == "Cap" then
				noteCap(player, function()
					recordAnomaly(
						profile.UserId,
						"balanceCap",
						`crédit {reason} de {cents} refusé (solde {data.cents})`
					)
				end)
			end
			return false
		end
		newBalance = applied
	end
	local multRef = if rn == nil and MultPrices.Enabled() then multReferences[player] else nil
	local largeCreditCents = if rn
		then RenownRules.LargeCreditCents(references[player] or 0)
		elseif multRef then EconomyRules.MultLargeCreditCents(multRef)
		else Economy.Guards.LargeCreditCents
	-- Gains hors ligne : montant borné par leurs propres règles (OfflineRules : référence <= Limits.MaxOfflineRefCents,
	-- 25 %, 2 h 30 au plus), versé une fois par chargement ; il dépasse toujours ce seuil, sans être une anomalie.
	-- V1-2 : une prime d'objectif (montant lu dans Config/Economy.Objectives, une fois par sauvegarde, payeur réservé)
	-- n'est pas une anomalie non plus (école : 2 500 €).
	-- V1-G : prime du Guide (montant lu dans Config/EconomyAlpha.Guide.Rewards, une fois par niveau, payeur réservé) :
	-- pas une anomalie non plus (au plus 4 500 €).
	-- V1-4 : `expected` (nuit d'hôtel, montant calculé par V1Service) : ni « largeCredit » ni « earnRate ».
	if
		cents > largeCreditCents
		and expected ~= true
		and reason ~= "Offline"
		and reason ~= "Objective"
		and reason ~= "Guide"
		and reason ~= "Quest"
		and reason ~= "Vip"
		and reason ~= "Race"
		and reason ~= "Pack"
	then
		recordAnomaly(
			profile.UserId,
			"largeCredit",
			`crédit {reason} de {Format.Money(cents)} (seuil {Format.Money(largeCreditCents)})`
		)
	end
	data.cents = newBalance
	local stats = data.stats
	if EconomyRules.CountsAsEarned(reason) then
		if rn then
			stats.totalEarned, rn.rest.total = RenownRules.AddEarned(stats.totalEarned, rn.rest.total, credited)
		else
			stats.totalEarned += credited -- QA A2 : montant RÉELLEMENT crédité (= cents sauf recette rognée au plafond)
		end
		-- V1-G : la prime du Guide (bornée par la Config, une fois par niveau) n'alimente pas la garde « gains par
		-- minute » : 4 500 € d'un coup n'est pas un signe d'abus.
		-- Lot G1 : primes de quête, de visiteur légendaire et de médaille aussi (montants bornés par la Config).
		if reason ~= "Guide" and reason ~= "Quest" and reason ~= "Vip" and reason ~= "Race" and expected ~= true then
			trackEarnRate(player, cents)
		end
	end
	if rn then
		if reason == "Customer" then
			stats.customerEarned, rn.rest.customer =
				RenownRules.AddEarned(stats.customerEarned, rn.rest.customer, credited)
		elseif EconomyRules.CountsAsBonus(reason) then
			stats.bonusEarned, rn.rest.bonus = RenownRules.AddEarned(stats.bonusEarned, rn.rest.bonus, credited)
		end
	elseif reason == "Customer" then
		stats.customerEarned += credited
	elseif EconomyRules.CountsAsBonus(reason) then
		stats.bonusEarned += credited
	end
	publish(player, newBalance, credited, reason)
	if rn then
		player:SetAttribute(ATTR.ReserveFull, newBalance >= Limits.MaxCents)
	end
	if reason == "Refund" then
		markMultDirty(player) -- démolition remboursée : un objet en moins, facteur relu au prochain encaissement
	end
	return true
end

-- Crédit PUBLIC (E2-04) : "Customer", "Refund", "Debug" seulement. "Starting" et "Objective" sont refusés
-- (anomalie "reservedReason") : ils ne passent que par leurs chemins internes « une seule fois ».
function EconomyService.Credit(player: Player, cents: number, reason: CreditReason): boolean
	if not EconomyRules.IsPublicCreditReason(reason) then
		recordAnomaly(
			player.UserId,
			"reservedReason",
			`Credit public appelé avec la raison {tostring(reason)} : refusé`
		)
		return false
	end
	return credit(player, cents, reason)
end

-- E2-04 : remet à ObjectiveService (et à lui seul : un second appel lève une erreur) la fonction qui verse
-- une prime d'objectif. La règle « une prime par objectif » est portée par ObjectiveService
-- (EconomyRules.CompleteObjective : marquer avant de payer, E2-01).
local objectivePayerIssued = false
function EconomyService.IssueObjectivePayer(): (Player, number) -> boolean
	assert(not objectivePayerIssued, "[Economy] IssueObjectivePayer déjà appelé : réservé à ObjectiveService")
	objectivePayerIssued = true
	return function(player: Player, cents: number): boolean
		return credit(player, cents, "Objective")
	end
end

-- Trouvailles d'Émile (GDD v1.4 §11.3) : remet à StoryService (et à lui seul) la fonction qui verse une trouvaille.
-- Montant, plafonds et « une trouvaille par mission » sont portés par StoryService (StoryRules.DrawFind, mission
-- marquée réussie avant de payer).
local storyFindPayerIssued = false
function EconomyService.IssueStoryFindPayer(): (Player, number) -> boolean
	assert(not storyFindPayerIssued, "[Economy] IssueStoryFindPayer déjà appelé : réservé à StoryService")
	storyFindPayerIssued = true
	return function(player: Player, cents: number): boolean
		return credit(player, cents, "StoryFind")
	end
end

-- Refonte B2 (ARBRE §3.1) : cadeau du jour. Remis à DailyGiftService (et à lui seul). Montant (minutes du revenu de
-- référence, plancher, arrondi) et « un cadeau toutes les 20 h » sont portés par DailyGiftService (DailyRules : jour
-- marqué ouvert avant de payer). Raison "DailyGift" : comptée comme prime (bonusEarned, garde de gains par minute).
local dailyGiftPayerIssued = false
function EconomyService.IssueDailyGiftPayer(): (Player, number) -> boolean
	assert(not dailyGiftPayerIssued, "[Economy] IssueDailyGiftPayer déjà appelé : réservé à DailyGiftService")
	dailyGiftPayerIssued = true
	return function(player: Player, cents: number): boolean
		return credit(player, cents, "DailyGift")
	end
end

-- Lot V1-1 (DEC-066, CONTENU_V1 §3.7) : gains hors ligne. Remis à OfflineService (et à lui seul). Montant et « une
-- fois par chargement » (horodatage de départ consommé AVANT le crédit) sont portés par OfflineService (OfflineRules).
local offlinePayerIssued = false
function EconomyService.IssueOfflinePayer(): (Player, number) -> boolean
	assert(not offlinePayerIssued, "[Economy] IssueOfflinePayer déjà appelé : réservé à OfflineService")
	offlinePayerIssued = true
	return function(player: Player, cents: number): boolean
		return credit(player, cents, "Offline")
	end
end

-- Lot V1-G (DEC-067, CONTENU_V1 §3.10) : primes du Guide des Neiges. Remis à GuideService (et à lui seul). Montant
-- (Config/EconomyAlpha.Guide.Rewards) et « une fois par niveau atteint pour la 1re fois » (meilleur niveau `guide.best`
-- relevé AVANT le crédit) sont portés par GuideService (SnowGuideRules.Conclude). Raison "Guide" : prime (bonusEarned),
-- jamais "Customer" (hors revenu de référence du hors ligne).
local guidePayerIssued = false
function EconomyService.IssueGuidePayer(): (Player, number) -> boolean
	assert(not guidePayerIssued, "[Economy] IssueGuidePayer déjà appelé : réservé à GuideService")
	guidePayerIssued = true
	return function(player: Player, cents: number): boolean
		return credit(player, cents, "Guide")
	end
end

-- Lot V1-4 (CONTENU_V1 §3.5) : nuit de l'hôtel, payée à chaque aube. Remis à V1Service (et à lui seul). Montant
-- (V1Rules.HotelNightCents, Config/EconomyAlpha.V1) et « une paie par aube » (V1Service) sont portés par V1Service.
-- Raison "Customer" (clients, D11 : journal et statistiques clients) ; un crédit de plusieurs milliers d'euros une
-- fois par aube n'est ni une anomalie « largeCredit » ni un gain par minute suspect : ni l'une ni l'autre ne le comptent.
local hotelPayerIssued = false
function EconomyService.IssueHotelPayer(): (Player, number) -> boolean
	assert(not hotelPayerIssued, "[Economy] IssueHotelPayer déjà appelé : réservé à V1Service")
	hotelPayerIssued = true
	return function(player: Player, cents: number): boolean
		return credit(player, cents, "Customer", true)
	end
end

-- ===== Lot G1 (DEC-089, PLAN_INTEGRATION_V2 §3 à §7) : payeurs réservés des primes et du remboursement technique =====
-- Même modèle que le cadeau du jour : la fonction est remise UNE SEULE FOIS au service propriétaire (un second appel
-- lève une erreur), qui porte la règle « une fois » (quête / page marquée récupérée, médaille relevée AVANT le crédit ;
-- marque défaite si le crédit est refusé). Montants : Config (Quests, Races, Shop), jamais un nombre du client.

-- Quêtes de la semaine (QuestService, lot G5) : raison "Quest", prime (bonusEarned).
local questPayerIssued = false
function EconomyService.IssueQuestPayer(): (Player, number) -> boolean
	assert(not questPayerIssued, "[Economy] IssueQuestPayer déjà appelé : réservé à QuestService")
	questPayerIssued = true
	return function(player: Player, cents: number): boolean
		return credit(player, cents, "Quest")
	end
end

-- Courses (RaceService, lot G7) : raison "Race", prime (bonusEarned) ; seulement la 1re médaille de chaque niveau.
local racePayerIssued = false
function EconomyService.IssueRacePayer(): (Player, number) -> boolean
	assert(not racePayerIssued, "[Economy] IssueRacePayer déjà appelé : réservé à RaceService")
	racePayerIssued = true
	return function(player: Player, cents: number): boolean
		return credit(player, cents, "Race")
	end
end

-- Visiteurs légendaires (LegendService) : raison "Vip", prime (bonusEarned) ; 1re demande exaucée de chaque visiteur.
local vipPayerIssued = false
function EconomyService.IssueVipPayer(): (Player, number) -> boolean
	assert(not vipPayerIssued, "[Economy] IssueVipPayer déjà appelé : réservé à LegendService")
	vipPayerIssued = true
	return function(player: Player, cents: number): boolean
		return credit(player, cents, "Vip")
	end
end

-- Pourboires (TipService, COFFRES_V7 §8) : raison "Tip", prime (bonusEarned, dans BonusCap) ; montant calculé par
-- TipService (TipRules : R_ref, plafonds par visiteur, par minute, par fenêtre de 60 min sauvegardée), jamais par le client.
local tipPayerIssued = false
function EconomyService.IssueTipPayer(): (Player, number) -> boolean
	assert(not tipPayerIssued, "[Economy] IssueTipPayer déjà appelé : réservé à TipService")
	tipPayerIssued = true
	return function(player: Player, cents: number): boolean
		return credit(player, cents, "Tip")
	end
end

-- Boutique Robux (DEC-107, COFFRES_V7 §17.1) : prime du pack « Pionnier » et minutes de ×2 du pack converties en € au
-- pass ×2. Remis à RobuxShopService (et à lui seul). Montant (Config/Monetization, RobuxShopRules.PackCents /
-- ConvertBoost, jamais un nombre du client) et « une seule fois » (état du pack marqué versé AVANT le crédit, défait si
-- le crédit est refusé) sont portés par RobuxShopService. Raison "Pack" : ni recette client ni prime (hors BonusCap et
-- hors revenu de référence du cadeau du jour), ni largeCredit ni earnRate (CountsAsEarned = false).
local packPayerIssued = false
function EconomyService.IssuePackPayer(): (Player, number) -> boolean
	assert(not packPayerIssued, "[Economy] IssuePackPayer déjà appelé : réservé à RobuxShopService")
	packPayerIssued = true
	return function(player: Player, cents: number): boolean
		return credit(player, cents, "Pack")
	end
end

-- Remboursement TECHNIQUE d'un achat de coffre ("Chest") ou de boutique ("Shop") dont l'écriture a échoué APRÈS le
-- débit (filet de sécurité de PLAN_INTEGRATION_V2 §3 point 1 : l'ordre « calculer sur une copie -> débiter -> écrire »
-- ne laisse en principe aucune erreur possible après le débit). Raison "Refund" (ni recette ni prime) ; le montant est
-- aussi retiré de stats.totalSpent (l'achat n'a pas eu lieu). Une fonction par propriétaire, remise une seule fois.
local refundPayersIssued: { [string]: boolean } = {}
function EconomyService.IssuePurchaseRefundPayer(owner: "Chest" | "Shop"): (Player, number) -> boolean
	assert(owner == "Chest" or owner == "Shop", "[Economy] IssuePurchaseRefundPayer : propriétaire Chest ou Shop")
	assert(not refundPayersIssued[owner], `[Economy] IssuePurchaseRefundPayer({owner}) déjà appelé`)
	refundPayersIssued[owner] = true
	return function(player: Player, cents: number): boolean
		if not credit(player, cents, "Refund", true) then
			return false
		end
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			local stats = profile.Data.stats
			stats.totalSpent = math.max(0, stats.totalSpent - cents)
		end
		return true
	end
end

-- Paiement d'un achat au prix FIXÉ PAR LE SERVEUR (Config, jamais un nombre du client) : 0 = offert (ACCUEIL_10_MIN
-- §12 : plaques OpenSlope / OpenTBar) -> accepté sans débit ni signal, profil chargé, raison "Pad" SEULEMENT (QA m1) ;
-- sinon TryDebit (un prix négatif, NaN ou décimal est refusé). Règle pure : EconomyRules.PayDecision. Synchrone.
function EconomyService.TryPay(player: Player, cents: number, reason: DebitReason): boolean
	local decision = EconomyRules.PayDecision(cents, reason)
	if decision == "Free" then
		return PlayerDataService.GetProfile(player) ~= nil
	elseif decision == "Debit" then
		return EconomyService.TryDebit(player, cents, reason)
	end
	return false
end

-- Débite `cents` (entier > 0) si le solde suffit. Synchrone (vérification et débit sans yield). false si profil
-- non chargé, montant invalide, raison inconnue, "Debug" hors Studio, ou solde insuffisant (solde inchangé).
function EconomyService.TryDebit(player: Player, cents: number, reason: DebitReason): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or EconomyTypes.DebitReasons[reason] ~= true then
		return false
	end
	if reason == "Debug" and not IS_STUDIO then
		recordAnomaly(profile.UserId, "debugOutsideStudio", `débit Debug de {tostring(cents)} refusé`)
		return false
	end
	local data = profile.Data
	local ok, newBalance = EconomyRules.ApplyDebit(data.cents, cents)
	if not ok then
		return false
	end
	data.cents = newBalance
	if EconomyRules.CountsAsSpent(reason) then
		data.stats.totalSpent = math.min(data.stats.totalSpent + cents, RenownRules.MaxSafe)
	end
	publish(player, newBalance, -cents, reason)
	markMultDirty(player) -- achat : l'objet est déjà inscrit (état avant argent), facteur relu au prochain encaissement
	if data.rn then
		player:SetAttribute(ATTR.ReserveFull, false)
		-- m4 : un achat peut ouvrir un palier ; l'objet acheté est inscrit dans le même pas synchrone que le débit (avant
		-- ou après lui selon le service) : palier recalculé juste après.
		task.defer(EconomyService.RefreshRenown, player)
	end
	return true
end

-- Compteurs d'anomalies : "largeCredit", "earnRate", "balanceCap", "debugOutsideStudio", "reservedReason".
function EconomyService.GetAnomalies(): { [string]: number }
	return table.clone(anomalies)
end

-- MET_Debug "ResetProfile" (Studio, store _DEV ou en mémoire : PlayerDataService.CanResetProfile) : argent d'un
-- profil NEUF après son premier chargement : solde = Economy.StartingBalance (versé une fois : drapeau
-- startingBalanceGranted = true, il ne sera pas reversé au prochain chargement), totaux gagnés / dépensés à 0
-- (le solde de départ ne compte pas comme gagné), recettes et primes cumulées (v7) à 0, fenêtre "earnRate" vidée. Signal BalanceChanged (raison
-- "Debug"), attribut Cents, MarkDirty. Synchrone. false si refusé ou profil absent.
function EconomyService.ResetProfileForDebug(player: Player): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not IS_STUDIO or not PlayerDataService.CanResetProfile() then
		return false
	end
	local data = profile.Data
	local before = data.cents
	data.handsOnBorn = Features.HandsOnStart -- remise à neuf : même règle qu'une partie neuve
	data.cents = HandsOnRules.StartingGrant(false, data.handsOnBorn, Economy.StartingBalance) or 0
	data.startingBalanceGranted = true
	data.stats.totalEarned = 0
	data.stats.totalSpent = 0
	data.stats.customerEarned = 0
	data.stats.bonusEarned = 0
	if data.rn then
		data.rn.rest = { total = 0, customer = 0, bonus = 0 }
	end
	earnWindows[player] = nil
	publish(player, data.cents, data.cents - before, "Debug")
	return true
end

-- Courbe B (m4) : palier recalculé d'après les ouvreurs acquis (jamais du temps), gardé dans rn.tier pour l'affichage,
-- attributs RenownTier, RenownFactor et ReserveFull. Sans effet pour un profil v17 (rn absent).
function EconomyService.RefreshRenown(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	local rn = if profile then profile.Data.rn else nil
	if profile == nil or rn == nil then
		return
	end
	local info = RenownTier.Compute(profile.Data)
	rn.tier = info.tier
	renownFactors[player] = info.factor
	player:SetAttribute(ATTR.RenownTier, info.tier)
	player:SetAttribute(ATTR.RenownFactor, info.factor)
	player:SetAttribute(ATTR.RenownQuarterPct, info.quarterPct)
	player:SetAttribute(ATTR.ReserveFull, profile.Data.cents >= Limits.MaxCents)
end

-- Courbe B : facteur de recette client du joueur (renommée × quartiers × affluence × après-chalet) ; nil pour un profil v17 (aucun
-- changement de recette). Lu par VisitorService à chaque encaissement et pour la garde.
function EconomyService.GetRenownFactor(player: Player): number?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or profile.Data.rn == nil then
		return nil
	end
	local factor = renownFactors[player]
	if factor == nil then
		EconomyService.RefreshRenown(player)
		factor = renownFactors[player]
	end
	return factor
end

-- Achats multiplicatifs (lot 2) : facteur recalculé d'après le profil (MultRules.Compute), attributs MultTier et
-- MultFactor. nil (et cache vidé) si le drapeau est éteint ou le profil absent.
function EconomyService.RefreshMult(player: Player): MultTypes.MultInfo?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not MultPrices.Enabled() then
		multCache[player] = nil
		return nil
	end
	local info = MultRules.Compute(profile.Data)
	local previous = multCache[player]
	multCache[player] = { info = info, at = os.clock(), dirty = false }
	player:SetAttribute(ATTR.MultTier, info.tier)
	player:SetAttribute(ATTR.MultFactor, info.factor)
	player:SetAttribute(ATTR.MultFloor, info.floor) -- DEC-183 : plancher de prix (serveur et client)
	local nextOwned, nextNeed = MultRules.NextShare(profile.Data)
	player:SetAttribute(ATTR.MultNextOwned, nextOwned)
	player:SetAttribute(ATTR.MultNextNeed, nextNeed)
	MultPrices.BindFloor(info.floor)
	-- DEC-183 : un plancher qui monte change les prix des plaques : mêmes resynchronisations qu'un changement de palier.
	if previous ~= nil and (previous.info.tier ~= info.tier or previous.info.floor ~= info.floor) then
		EconomyService.MultTierChanged:Fire(player, info.tier)
	end
	return info
end

-- Palier, facteur et achats comptés (MET_Debug) ; cache relu s'il est marqué ou trop vieux. nil drapeau éteint.
function EconomyService.GetMultInfo(player: Player): MultTypes.MultInfo?
	if not MultPrices.Enabled() then
		return nil
	end
	local entry = multCache[player]
	if entry == nil or entry.dirty or os.clock() - entry.at >= MULT_STALE_SECONDS then
		return EconomyService.RefreshMult(player)
	end
	return entry.info
end

-- Facteur de recette des achats multiplicatifs (>= 1, jamais NaN) ; 1 drapeau éteint ou profil absent.
function EconomyService.GetMultFactor(player: Player): number
	local info = EconomyService.GetMultInfo(player)
	return if info then info.factor else 1
end

-- ===== Référence « €/s affichés » (test PS5 du 14/12) =====

-- BoostService (Start) : multiplicateur de dépense avec la Fête / sans elle (1 hors Fête). Sans fournisseur : 1.
function EconomyService.SetPartyShareProvider(provider: (Player) -> number)
	partyShareOf = provider
end

local function stepIncomeRef(player: Player, now: number): number
	local share = 1
	local provider = partyShareOf
	if provider then
		local ok, value = pcall(provider, player)
		share = if ok and typeof(value) == "number" then value else 1
	end
	local value, state = EconomyRules.IncomeRefStep(
		incomeRefs[player] or EconomyRules.NewIncomeRef(),
		player:GetAttribute(ATTR.IncomePerMinute),
		EconomyService.GetMultFactor(player),
		share,
		now
	)
	incomeRefs[player] = state
	incomeRefValues[player] = value
	return value
end

-- €/s affichés (IncomePerMinute / 60 × MultFactor) SANS la Fête, en centimes par seconde, bornés à Limits.MaxCents.
-- Lu par la trouvaille de Steve (StoryService). Valeur de la dernière seconde relevée, sinon relevée maintenant.
function EconomyService.IncomePerSecondRef(player: Player): number
	return incomeRefValues[player] or stepIncomeRef(player, os.time())
end

-- ===== Cycle de vie =====

-- Au chargement : solde de départ (une fois par sauvegarde) puis attribut Cents. Idempotent (appelé par
-- ProfileLoaded et par le rattrapage du Start).
local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if PlayerDataService.GetProfile(player) ~= profile then
		return
	end
	local data = profile.Data
	-- Montant du départ : Economy.StartingBalance, ou 0 pour une partie née avec le nouveau début (data.handsOnBorn).
	-- nil : déjà versé, profil intact.
	local starting = HandsOnRules.StartingGrant(
		data.startingBalanceGranted,
		Features.HandsOnStart and data.handsOnBorn,
		Economy.StartingBalance
	)
	if starting ~= nil then
		-- Drapeau posé dans le même pas synchrone que le crédit : solde et drapeau partent dans le même instantané.
		data.startingBalanceGranted = true
		if starting <= 0 then
			PlayerDataService.MarkDirty(player) -- départ à 0 : rien à créditer, le drapeau seul est à sauvegarder
		elseif not credit(player, starting, "Starting") then
			data.startingBalanceGranted = false
			warn(`[Economy] Solde de départ non versé pour {player.UserId}`)
		end
	end
	player:SetAttribute(ATTR.Cents, data.cents)
	EconomyService.RefreshRenown(player)
	EconomyService.RefreshMult(player)
end

function EconomyService.Init() end

function EconomyService.Start()
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	Players.PlayerRemoving:Connect(function(player: Player)
		earnWindows[player] = nil
		thresholds[player] = nil
		references[player] = nil
		renownFactors[player] = nil
		multCache[player] = nil
		multReferences[player] = nil
		incomeRefs[player] = nil
		incomeRefValues[player] = nil
		capNoted[player] = nil
		warnedAnomalies[player.UserId] = nil
	end)
	-- Rattrapage : profils déjà chargés avant cette connexion (ordre des Start non garanti).
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
	end
	-- Test PS5 du 14/12 : une relève par seconde de la référence « €/s affichés sans la Fête » (fenêtre de 60 s).
	task.spawn(function()
		while true do
			task.wait(1)
			local now = os.time()
			for _, player in Players:GetPlayers() do
				if player.Parent ~= nil and PlayerDataService.GetProfile(player) ~= nil then
					local ok, err = pcall(stepIncomeRef, player, now)
					if not ok then
						warn(`[Economy] référence €/s ({player.UserId}) : {err}`)
					end
				end
			end
		end
	end)
end

return EconomyService
