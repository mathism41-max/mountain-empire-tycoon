--!strict
-- UpgradeService : sous-améliorations (pastilles) des objets de la station et des installations fixes (guichet, panneau d'accueil) ; effets cumulés lus par la simulation (refonte B2, ARBRE §3.4). Propriétaire : lead-luau-developer.
--
-- Garanties (docs/TechnicalArchitecture.md §8 novodecies) :
-- - SEUL écrivain du champ `upgrades` (clé "o<id>" pour un objet de station, genre pour une installation fixe :
--   Utilities/UpgradeRules.KeyFor ; identifiants réservés Limits.MaxId et Limits.MaxId − 1).
-- - Intention StepBuy(objectId, line) : objet de SA station ("NotOwner" sinon), ligne de la Config pour ce genre,
--   pastille suivante ("Cap"), niveau et étoiles ("Locked"), prix Config × (1 − remise plafonnée de l'arbre) arrondi
--   à 0,10 € ("Funds"), quarantaine ("Maintenance"). Aucun prix ne vient du client.
-- - « État avant argent » : la pastille est inscrite, et son prix ajouté à `paid` de l'objet (remboursement à la
--   démolition, StationLedger.AddPaidThenPay) AVANT le débit "Step" ; tout est défait si le débit est refusé.
-- - Télésiège : la ligne « Seats » ne s'ouvre qu'avec les 3 sections réparées (règle de la Config, portée ici).
-- - XP : ProgressService.Refresh (règle du record « <genre>#<rang>/<ligne> »).
-- - Démolition : la clé de l'objet disparu est retirée du champ (BuildingsChanged / LiftsChanged).
-- - B6 (CONSTRUCTION_ENCADREE §5.5, règle 3) : ligne commune des petits endroits = installation fixe "SmallSpots"
--   (UpgradeRules.FixtureIds.SmallSpots, une progression pour la station), refusée ("Locked") tant qu'aucun petit
--   endroit n'est construit. Son attribut Steps est recopié sur CHAQUE petit endroit (panneau de n'importe lequel).
-- - DEC-056 (paliers visuels) : ligne « Look » (Utilities/LookRules). Jamais achetable par StepBuy (absente des lignes
--   de Config Upgrades : refus "Invalid" ; le menu ne vend rien, on achète sur la plaque) ; écrite par BuyLook, appelée
--   par LookService seulement (qui a vérifié l'offre : version suivante, modèle présent, plaque montrée, portée).
--   Objet : prix ajouté à `paid` (remboursé à la démolition, DEC-055) ; clé partagée (genre, employé, visiteurs) :
--   jamais retirée par la démolition, jamais remboursée.
--
-- - DEC-068 : niveaux 2 à 4 du guichet d'Émile (installation fixe, Config Upgrades.Counter.levels). Le niveau est la
--   ligne "Level" de la clé "Counter" (UpgradeRules.FixtureLevel : aucun champ de sauvegarde de plus). Achat par la
--   Remote BuildUpgrade(identifiant réservé du guichet) -> ConstructionService.UpgradeAny -> BuyLevel (barre de
--   pastilles pleine : "Locked" ; fonds : "Funds" ; dernier niveau : "Cap"). Effets : UpgradeRules.Totals.
-- - DEC-085 (docs/design/DAMEUSE_AMELIORABLE.md) : dameuse améliorable = installation fixe "Groomer" (identifiant
--   réservé Limits.MaxId − 3, clé "Groomer"), StepBuy depuis le panneau du garage. Porte par pastille = niveau du
--   joueur (ProgressService.GetLevel, "Locked" sinon) ; garage construit exigé ("Locked") ; prix Config sans remise
--   (famille None) ; aucun `paid` (jamais remboursée), jamais purgée à la démolition du garage (clé d'installation
--   fixe) ; aucune XP (cible `xp = false`, ProgressService). Attribut Steps recopié sur le garage (refreshSharedSteps).
--   QA M1 (2026-12-09) : StepBuy(<id d'un garage ou d'un petit endroit>, …) refusé "Invalid"
--   (UpgradeRules.ObjectStepRefusal) : ces pastilles ne passent que par l'identifiant réservé de l'installation.
--
-- API publique (serveur) :
--   UpgradeService.BuyStep(player, objectId, line, padPrice?): (ok, error?, price?, steps?, xp?)  -- PadService : prix du bouton
--   UpgradeService.BuyAll(player, objectId, line): (bought, total, stop, steps?, xp, refusedPrice?) -- DEC-144 « Tout acheter »
--   UpgradeService.BuyLook(player, key, objectId?, expected, price): (ok, error?, xp?)   -- LookService seulement
--   UpgradeService.BuyLevel(player, objectId): (ok, error?, price?, kind?, level?)  -- ConstructionService.UpgradeAny
--   UpgradeService.GetFixtureLevel(player, kind): number  -- niveau d'une installation fixe (1 sans achat)
--   UpgradeService.StepOptions(player): { { kind, line, price } }  -- pastilles achetables (carte « Bon retour »)
--   UpgradeService.GetTotals(player): { [string]: number }   -- effets cumulés (UpgradeRules.Effect pour lire)
--   UpgradeService.GetLines(player, key): { [string]: number }?
--   UpgradeService.FirstOfKind(player, kind): number?        -- identifiant de l'objet le plus ancien de ce genre
--   UpgradeService.StepsChanged : Signal<(Player, string key)>
--   UpgradeService.DebugSetLook(player, key, version): (ok, error?)  -- Studio seulement (MET_Debug "LookSet")
-- - DEC-144 point 4 (NOUVEAU_DEBUT_ECONOMIE §11.5) : intention StepBuyAll(objectId, line) (débit 1 toutes les 2 s,
--   Types/Network) : BuyStep répété sur CETTE ligne seulement (mêmes contrôles, vrai prix de chaque pastille, aucune
--   remise de lot : même argent que les achats un par un), arrêt au premier refus ("Funds", "Cap", "Locked" = fin de la
--   tranche ouverte…) ou après UpgradeRules.BuyAllMax (100) pastilles ; une seule réponse ActionResult (bought, cost).
-- - DEC-172 §4 (lot 4) : intention StationBuyAll() SANS argument (débit : 1 jeton, 1 toutes les 3 s, Types/Network ;
--   pression trop tôt : réponse "Cooldown"). UpgradeService.BuyAllStation : améliorations de TOUTE la station (les
--   lignes de StepOptions : bâtiments et remontées posés ; jamais les plaques de nouveaux bâtiments, décision du
--   créateur), plan pur UpgradeRules.PlanStation (moins chère d'abord, au plus StationBuyMax = 200, arrêt dès que le
--   solde ne suffit plus), puis chaque pastille par BuyStep (vrais prix du moment, drapeau MultiplicativeBuys allumé ou
--   non, portes, état avant argent, XP, quêtes ; débit atomique TryDebit : jamais de solde négatif). Refus avant tout
--   achat : "NotLoaded", "NotOwner", "Phase" (Réveil : carnet non acheté, MultRules.OwnsKey "CARNET"), "Busy"
--   (cinématique déclarée, SnowballService.IsInCinematic), "Maintenance". StepsChanged et attributs Steps REGROUPÉS :
--   un par objet, à la fin (pas 200 reconstructions de modèles). Une seule réponse ActionResult (bought, cost, reason,
--   xp). Analytics : TelemetryService.Gift "StationBuyAll" (pastilles, raison) ; compteurs GetStationBuyStats.
--   UpgradeService.BuyAllStation(player): (bought, total, reason, xp, refusedPrice?)
--   UpgradeService.GetStationBuyStats(): { presses, bought, spent, refusals }
-- Remote : StepBuy, StepBuyAll, StationBuyAll. Attribut de bâtiment : Steps.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local RefonteRequests = require(Shared.Utilities.RefonteRequests)
local RenownRules = require(Shared.Utilities.RenownRules)
local Signal = require(Shared.Utilities.Signal)
local StationLedger = require(Shared.Utilities.StationLedger)
local QuestRules = require(Shared.Utilities.QuestRules)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)

local ConstructionService = require(script.Parent.ConstructionService)
local EconomyService = require(script.Parent.EconomyService)
local LookRules = require(Shared.Utilities.LookRules)
local MultPrices = require(Shared.Utilities.MultPrices)
local MultRules = require(Shared.Utilities.MultRules)
local LiftService = require(script.Parent.LiftService)
local PlayEvents = require(script.Parent.PlayEvents)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)
local SnowballService = require(script.Parent.SnowballService)
local TelemetryService = require(script.Parent.TelemetryService)
local ValleyService = require(script.Parent.ValleyService)

type ActionError = any

local BATTR = ClientContract.BuildingAttributes

local UpgradeService = {}

UpgradeService.StepsChanged = Signal.new() :: Signal.Signal<Player, string>

local cache: { [Player]: { [string]: number } } = {}

-- DEC-172 §4 : achats regroupés de BuyAllStation (clé -> objet) : BuyStep n'y publie ni attribut ni StepsChanged.
type BatchEntry = { objectId: number, record: any, shared: boolean }
local batches: { [Player]: { [string]: BatchEntry } } = {}
local stationStats = { presses = 0, bought = 0, spent = 0, refusals = {} :: { [string]: number } }

-- Objet de la station (bâtiment ou remontée) : (fiche, genre).
local function findObject(data: any, id: number): (any, string?)
	for _, building in data.station.buildings do
		if building.id == id then
			return building, building.kind
		end
	end
	for _, lift in data.station.lifts do
		if lift.id == id then
			return lift, lift.kind
		end
	end
	return nil, nil
end

local function kindOfKey(data: any): (string) -> string?
	return function(key: string): string?
		local id = tonumber(string.match(key, "^o(%d+)$"))
		if id == nil then
			return if UpgradeRules.FixtureIds[key] ~= nil then key else nil
		end
		local _, kind = findObject(data, id)
		return kind
	end
end

function UpgradeService.GetTotals(player: Player): { [string]: number }
	local cached = cache[player]
	if cached then
		return cached
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return {}
	end
	local totals = UpgradeRules.Totals(profile.Data.upgrades, kindOfKey(profile.Data))
	cache[player] = totals
	return totals
end

function UpgradeService.GetLines(player: Player, key: string): { [string]: number }?
	local profile = PlayerDataService.GetProfile(player)
	return if profile then profile.Data.upgrades[key] else nil
end

function UpgradeService.FirstOfKind(player: Player, kind: string): number?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local best: number? = nil
	for _, list in { profile.Data.station.buildings, profile.Data.station.lifts } :: { { any } } do
		for _, object in list do
			if object.kind == kind and (best == nil or object.id < best) then
				best = object.id
			end
		end
	end
	return best
end

-- B6 (§5.5) : pastilles de la ligne commune recopiées sur chaque petit endroit construit (attribut Steps).
local function refreshSharedSteps(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return
	end
	local data = profile.Data
	for _, building in data.station.buildings do
		local shared = UpgradeRules.SharedFixture(building.kind)
		local model = if shared then ConstructionService.GetModel(player, building.id) else nil
		if shared and model then
			model:SetAttribute(BATTR.Steps, UpgradeRules.StepsAttribute(data.upgrades[shared]))
		end
	end
end

local function setLines(data: any, key: string, lines: { [string]: number }?)
	local upgrades = table.clone(data.upgrades)
	upgrades[key] = lines
	data.upgrades = upgrades
end

-- Publie les pastilles (et le prix payé) sur le modèle de l'objet : bâtiment (ConstructionService) OU remontée
-- (LiftService). Test PS5 du 2026-12-08 : seul le modèle des bâtiments était cherché, le téléski d'Émile restait à
-- 0 / N alors que la pastille était payée et enregistrée.
local function publishSteps(player: Player, objectId: number, record: any, lines: { [string]: number })
	local model = ConstructionService.GetModel(player, objectId)
	if model then
		-- DEC-085 : un bâtiment à ligne commune (petit endroit, garage de la dameuse) montre les pastilles de SA clé
		-- partagée, pas celles de son objet (un achat d'apparence sur le garage n'efface plus la dameuse du panneau).
		local shared = if typeof(record.kind) == "string" then UpgradeRules.SharedFixture(record.kind) else nil
		local profile = if shared then PlayerDataService.GetProfile(player) else nil
		if shared and profile then
			lines = profile.Data.upgrades[shared] or {}
		end
		model:SetAttribute(BATTR.Steps, UpgradeRules.StepsAttribute(lines))
		model:SetAttribute(BATTR.Paid, record.paid)
		return
	end
	local lift = LiftService.GetModel(player, objectId)
	if lift then
		lift:SetAttribute(BATTR.Steps, UpgradeRules.StepsAttribute(lines))
		lift:SetAttribute(ClientContract.LiftAttributes.Paid, record.paid)
	end
end

-- Achat d'une pastille. `padPrice` (PadService seulement) : prix du bouton au sol au lieu du prix remisé.
function UpgradeService.BuyStep(
	player: Player,
	objectId: number,
	line: string,
	padPrice: number?
): (boolean, ActionError?, number?, number?, number?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil, nil, nil
	end
	if ValleyService.GetValleyIndex(player) == nil or not ValleyService.IsOccupiedBy(player) then
		return false, "NotOwner", nil, nil, nil
	end
	local data = profile.Data
	local fixture = UpgradeRules.FixtureKind(objectId)
	local record: any, kind: string? = nil, fixture
	if fixture == nil then
		record, kind = findObject(data, objectId)
		if record == nil or kind == nil then
			return false, "NotOwner", nil, nil, nil
		end
		-- QA M1 : pastilles d'une installation fixe (garage -> dameuse, petits endroits -> ligne commune) refusées par
		-- l'identifiant de l'objet, AVANT tout état ou débit (aucun argent, aucune XP, rien dans `paid`).
		local objectRefusal = UpgradeRules.ObjectStepRefusal(kind)
		if objectRefusal ~= nil then
			return false, objectRefusal, nil, nil, nil
		end
		if ConstructionService.IsInMaintenance(player) then
			return false, "Maintenance", nil, nil, nil
		end
	end
	local objectKind = kind :: string
	local key = UpgradeRules.KeyFor(objectId)
	local lines = data.upgrades[key] or {}
	local target = UpgradeRules.Target(objectKind)
	local ok, refusal, price, nextSteps = UpgradeRules.CheckStep({
		kind = objectKind,
		line = line,
		current = lines[line] or 0,
		level = if record then record.level else if target then UpgradeRules.FixtureLevel(target, lines) else 1,
		stars = data.stars,
		discount = if target then UpgradeRules.Discount(target.family, ProgressService.GetTreeTotals(player)) else 0,
		playerLevel = ProgressService.GetLevel(player), -- DEC-085 : portes de la dameuse (niveau du joueur)
		-- DEC-172 (lot 5, point 1) : 2e objet du genre : prix d'avant (le bonus ne compte que le premier).
		secondary = record ~= nil and not MultRules.IsFirstOfKind(data, objectKind, objectId),
		-- Test PS5 du 14/12 (option A cachée) : pastille de l'échelle d'un palier fermé refusée "Locked". Plaque du
		-- Réveil (padPrice) : prix et ordre propres, jamais filtrée.
		openTier = if padPrice == nil then MultRules.OpenTier(data) else nil,
	})
	if ok and objectKind == "Chair" and line == "Seats" and (lines.Sections or 0) < 3 then
		ok, refusal = false, "Locked"
	end
	if ok and fixture == "SmallSpots" then
		local kinds: { string } = {}
		for _, building in data.station.buildings do
			table.insert(kinds, building.kind)
		end
		if not UpgradeRules.SmallSpotsOpen(kinds) then
			ok, refusal = false, "Locked"
		end
	end
	-- DEC-085 : la dameuse s'améliore depuis le panneau du garage : refusée ("Locked") tant qu'aucun garage n'est
	-- construit. Les pastilles déjà achetées restent au joueur si le garage est démoli.
	if ok and fixture == "Groomer" and UpgradeService.FirstOfKind(player, "Groomer") == nil then
		ok, refusal = false, "Locked"
	end
	if not ok or price == nil or nextSteps == nil then
		return false, refusal or "Invalid", price, nil, nil
	end
	local cost: number = if padPrice ~= nil then padPrice else price
	if data.cents < cost then
		return false, "Funds", cost, nil, nil
	end
	-- État avant argent : pastille inscrite (et prix ajouté à l'objet), défaite si le débit est refusé.
	local before = data.upgrades[key]
	local newLines = table.clone(lines)
	newLines[line] = nextSteps
	setLines(data, key, newLines)
	local freshBefore = ProgressService.FreshCount(player) -- lot G5 (QA G1 M1)
	local function pay(): boolean
		return EconomyService.TryDebit(player, cost, "Step")
	end
	-- Courbe B (profil v18, relecture QA MA5, Refunds.TierOpeners = false) : la pastille qui OUVRE un palier (sections du
	-- télésiège d'Émile, n° 3) n'entre pas dans `paid` : jamais remboursée, le palier reste acquis.
	local opener = data.rn ~= nil and RenownRules.IsOpenerStep(objectKind, line, nextSteps)
	local paid = if record and not opener then StationLedger.AddPaidThenPay(record, cost, pay) else pay()
	if not paid then
		if data.upgrades[key] == newLines then
			setLines(data, key, before)
		end
		return false, "Funds", cost, nil, nil
	end
	cache[player] = nil
	local sharedFixture = fixture == "SmallSpots" or fixture == "Groomer"
	local batch = batches[player]
	if batch then
		-- DEC-172 §4 : publication et signal à la fin de BuyAllStation (flushBatch), un par objet.
		batch[key] = { objectId = objectId, record = record, shared = sharedFixture }
	elseif record then
		publishSteps(player, objectId, record, newLines)
	end
	PlayerDataService.MarkDirty(player)
	if batch == nil then
		if sharedFixture then
			refreshSharedSteps(player) -- DEC-085 : aussi l'attribut Steps du garage (pastilles de la dameuse)
		end
		UpgradeService.StepsChanged:Fire(player, key)
	end
	local xp = ProgressService.Refresh(player)
	-- Lot G1 : pastille payée (QUETES_V2 QJ04, QJ09). QA G1 M1 : une pastille d'OBJET (ajoutée à `paid`, remboursée à la
	-- démolition) ne compte que si elle fait monter un record (ProgressService.FreshCount) : la racheter après une
	-- démolition ne compte plus. Installations fixes et pastille qui ouvre un palier : jamais remboursées, toujours comptées.
	local refundable = record ~= nil and not opener
	PlayEvents.UpgradeBought(
		player,
		fixture == "Groomer",
		QuestRules.CountsPurchase(refundable, freshBefore, ProgressService.FreshCount(player))
	)
	return true, nil, cost, nextSteps, xp
end

-- Pastilles achetables maintenant sur les bâtiments et remontées POSÉS (pas les installations fixes, réglées depuis leur
-- panneau), au prix remisé : { kind, line, price }. Mêmes règles que BuyStep (sauf l'argent). Lecture seule (carte
-- « Bon retour », Utilities/NextActionRules).
-- Lignes d'amélioration des bâtiments et remontées POSÉS (pas les installations fixes), avec leur contexte CheckStep ;
-- `visit(id, kind, line, context)` pour chacune. Ligne « Seats » du télésiège sautée sans ses 3 sections (règle de
-- BuyStep). Sert à StepOptions et à BuyAllStation (DEC-172 §4) : une seule liste des pastilles de la station.
local function eachStationLine(
	player: Player,
	data: any,
	visit: (id: number, kind: string, line: string, context: UpgradeRules.StepContext) -> ()
)
	local treeTotals = ProgressService.GetTreeTotals(player)
	local playerLevel = ProgressService.GetLevel(player)
	for _, list in { data.station.buildings, data.station.lifts } :: { { any } } do
		for _, record in list do
			local kind = record.kind
			local target = if typeof(kind) == "string" and UpgradeRules.ObjectStepRefusal(kind) == nil
				then UpgradeRules.Target(kind)
				else nil
			if target == nil then
				continue
			end
			local lines = data.upgrades[UpgradeRules.KeyFor(record.id)] or {}
			local discount = UpgradeRules.Discount(target.family, treeTotals)
			for _, line in target.lines do
				if kind == "Chair" and line.id == "Seats" and (lines.Sections or 0) < 3 then
					continue
				end
				visit(record.id, kind, line.id, {
					kind = kind,
					line = line.id,
					current = lines[line.id] or 0,
					level = record.level,
					stars = data.stars,
					discount = discount,
					playerLevel = playerLevel,
					secondary = not MultRules.IsFirstOfKind(data, kind, record.id), -- DEC-172 lot 5, point 1
					openTier = MultRules.OpenTier(data), -- test PS5 du 14/12 : palier fermé, ni proposée ni achetée
				})
			end
		end
	end
end

function UpgradeService.StepOptions(player: Player): { { kind: string, line: string, price: number } }
	local options: { { kind: string, line: string, price: number } } = {}
	local profile = PlayerDataService.GetProfile(player)
	-- QA m6 : profil en quarantaine -> aucune pastille conseillée (BuyStep la refuserait : "Maintenance").
	if profile == nil or ConstructionService.IsInMaintenance(player) then
		return options
	end
	eachStationLine(player, profile.Data, function(_id, kind, line, context)
		local ok, _, price = UpgradeRules.CheckStep(context)
		if ok and price ~= nil then
			table.insert(options, { kind = kind, line = line, price = price })
		end
	end)
	return options
end

-- DEC-068 : niveau d'une installation fixe ("Counter") : 1 + niveaux achetés (ligne "Level"), 1 si genre sans niveaux.
function UpgradeService.GetFixtureLevel(player: Player, kind: string): number
	local target = UpgradeRules.Target(kind)
	local profile = PlayerDataService.GetProfile(player)
	if target == nil or profile == nil or UpgradeRules.FixtureIds[kind] == nil then
		return 1
	end
	return UpgradeRules.FixtureLevel(target, profile.Data.upgrades[kind])
end

-- DEC-068 : achat du niveau suivant d'une installation fixe (guichet d'Émile), par BuildUpgrade(identifiant réservé).
-- Refus : "NotLoaded", "NotOwner" (vallée), "Invalid" (identifiant autre que le guichet ou genre sans niveaux), "Cap"
-- (dernier niveau), "Locked" (barre de pastilles non pleine : exigée ICI, le client ne fait qu'afficher), "Funds".
-- État avant argent : niveau inscrit AVANT le débit "Upgrade", défait si le débit est refusé.
function UpgradeService.BuyLevel(player: Player, objectId: unknown): (boolean, ActionError?, number?, string?, number?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil, nil, nil
	end
	if typeof(objectId) ~= "number" or objectId ~= objectId then
		return false, "Invalid", nil, nil, nil
	end
	local kind = UpgradeRules.FixtureKind(objectId)
	local target = if kind then UpgradeRules.Target(kind) else nil
	if kind == nil or target == nil or #target.levels == 0 then
		return false, "Invalid", nil, nil, nil
	end
	if ValleyService.GetValleyIndex(player) == nil or not ValleyService.IsOccupiedBy(player) then
		return false, "NotOwner", nil, nil, nil
	end
	local data = profile.Data
	local lines = data.upgrades[kind] or {}
	local level = UpgradeRules.FixtureLevel(target, lines)
	local nextLevel, full = UpgradeRules.NextLevel(target, lines, level)
	if nextLevel == nil then
		return false, "Cap", nil, kind, level
	end
	-- DEC-172 / DEC-173 (lot 3) : prix de l'échelle (« UP:<genre>/Level#<n> ») drapeau allumé ; éteint : fiche Config.
	-- Test PS5 du 14/12 (option A cachée) : niveau de l'échelle (« UP:<genre>/Level#<n> ») d'un palier fermé : refusé.
	if not MultRules.Sellable(data, MultPrices.StepKey(kind, UpgradeRules.LevelLine, level)) then
		return false, "Locked", nil, kind, level
	end
	local price = UpgradeRules.FixtureLevelPrice(kind, nextLevel, level)
	if not full then
		return false, "Locked", price, kind, level
	end
	if data.cents < price then
		return false, "Funds", price, kind, level
	end
	local before = data.upgrades[kind]
	local newLines = table.clone(lines)
	newLines[UpgradeRules.LevelLine] = level -- niveaux achetés = niveau d'avant (1 -> 1 acheté)
	setLines(data, kind, newLines)
	if not EconomyService.TryDebit(player, price, "Upgrade") then
		if data.upgrades[kind] == newLines then
			setLines(data, kind, before)
		end
		return false, "Funds", price, kind, level
	end
	cache[player] = nil
	PlayerDataService.MarkDirty(player)
	UpgradeService.StepsChanged:Fire(player, kind)
	PlayEvents.UpgradeBought(player, false, true) -- lot G1 : niveau d'installation payé (jamais remboursé)
	ProgressService.Refresh(player)
	return true, nil, price, kind, level + 1
end

-- DEC-056 : pastille « Look » suivante sous `key` ("o<id>" si `objectId`, sinon clé partagée ou installation fixe),
-- au prix `price` (Config, lu par LookService). `expected` : pastilles « Look » attendues AVANT l'achat (une offre
-- périmée est refusée "Owned"). État avant argent : pastille inscrite (et prix ajouté à `paid` de l'objet) AVANT le
-- débit "Step", défaite si le débit est refusé. XP : ProgressService.Refresh (record « <genre>#<rang>/Look »).
function UpgradeService.BuyLook(
	player: Player,
	key: string,
	objectId: number?,
	expected: number,
	price: number
): (boolean, ActionError?, number?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil
	end
	if ValleyService.GetValleyIndex(player) == nil or not ValleyService.IsOccupiedBy(player) then
		return false, "NotOwner", nil
	end
	if typeof(price) ~= "number" or price ~= price or price <= 0 or price ~= math.floor(price) then
		return false, "Invalid", nil
	end
	local data = profile.Data
	local record: any = nil
	if objectId ~= nil then
		record = findObject(data, objectId)
		if record == nil or key ~= `o{objectId}` then
			return false, "NotOwner", nil
		end
		if ConstructionService.IsInMaintenance(player) then
			return false, "Maintenance", nil
		end
	end
	if LookRules.Count(data.upgrades, key) ~= expected or expected >= LookRules.MaxVersion - 1 then
		return false, "Owned", nil
	end
	if data.cents < price then
		return false, "Funds", nil
	end
	local before = data.upgrades[key]
	local newLines = if before then table.clone(before) else {}
	newLines[LookRules.Line] = expected + 1
	setLines(data, key, newLines)
	local freshBefore = ProgressService.FreshCount(player) -- lot G5 (QA G1 M1)
	local function pay(): boolean
		return EconomyService.TryDebit(player, price, "Step")
	end
	local paid = if record then StationLedger.AddPaidThenPay(record, price, pay) else pay()
	if not paid then
		if data.upgrades[key] == newLines then
			setLines(data, key, before)
		end
		return false, "Funds", nil
	end
	cache[player] = nil
	if record and objectId ~= nil then
		publishSteps(player, objectId, record, newLines)
	end
	PlayerDataService.MarkDirty(player)
	UpgradeService.StepsChanged:Fire(player, key)
	local xp = ProgressService.Refresh(player)
	-- Lot G1 : pastille d'apparence payée ; QA G1 M1 : celle d'un objet (remboursée à la démolition) seulement au record.
	PlayEvents.UpgradeBought(
		player,
		false,
		QuestRules.CountsPurchase(record ~= nil, freshBefore, ProgressService.FreshCount(player))
	)
	return true, nil, xp
end

-- MET_Debug (Studio SEULEMENT, DebugService "LookSet") : force la version d'apparence d'une clé PARTAGÉE (genre de
-- décor ; DEC-058 : plus de clé PNJ) ou d'une installation fixe, sans prix ni plaque, pour voir un modèle en Play avant que la
-- version d'en dessous existe. Refusé hors Studio. Les objets ("o<id>") gardent le chemin normal (plaque).
function UpgradeService.DebugSetLook(player: Player, key: string, version: number): (boolean, string?)
	if not RunService:IsStudio() then
		return false, "StudioOnly"
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded"
	end
	if not LookRules.IsSharedKey(key) and UpgradeRules.FixtureIds[key] == nil then
		return false, "Invalid"
	end
	if
		typeof(version) ~= "number"
		or version ~= math.floor(version)
		or version < 1
		or version > LookRules.MaxVersion
	then
		return false, "Invalid"
	end
	local data = profile.Data
	local before = data.upgrades[key]
	local newLines = if before then table.clone(before) else {}
	newLines[LookRules.Line] = if version > 1 then version - 1 else nil
	setLines(data, key, if next(newLines) ~= nil then newLines else nil)
	cache[player] = nil
	PlayerDataService.MarkDirty(player)
	UpgradeService.StepsChanged:Fire(player, key)
	return true, nil
end

-- DEC-144 point 4 : « Tout acheter » sur la ligne `line` de l'objet `objectId`. Chaque pastille passe par BuyStep (prix
-- lu dans la Config, solde, plafond, porte, quarantaine, état avant argent, XP, quêtes) : aucune boucle côté client.
-- Renvoie (pastilles achetées, total débité, raison de l'arrêt, pastilles de la ligne après, XP cumulée, prix refusé).
function UpgradeService.BuyAll(
	player: Player,
	objectId: number,
	line: string
): (number, number, string, number?, number, number?)
	local bought, total, xpTotal = 0, 0, 0
	local steps: number? = nil
	local stop = "Max"
	local refusedPrice: number? = nil
	while bought < UpgradeRules.BuyAllMax do
		local ok, refusal, cost, nextSteps, xp = UpgradeService.BuyStep(player, objectId, line, nil)
		if not ok then
			stop = if typeof(refusal) == "string" then refusal else "Invalid"
			refusedPrice = cost
			break
		end
		bought += 1
		total += cost or 0
		steps = nextSteps
		xpTotal += xp or 0
	end
	return bought, total, stop, steps, xpTotal, refusedPrice
end

local function onStepBuyAll(player: Player, objectIdArg: unknown, lineArg: unknown)
	local objectId = objectIdArg :: number -- schéma déjà vérifié par Net (RefonteRequests)
	local line = lineArg :: string -- schéma déjà vérifié par Net (RefonteRequests)
	local bought, total, stop, steps, xp, refusedPrice = UpgradeService.BuyAll(player, objectId, line)
	Net.FireClient(
		Network.Names.ActionResult,
		player,
		{
			action = "StepBuyAll",
			ok = bought > 0,
			error = if bought > 0 then nil else stop :: ActionError, -- code de refus de BuyStep
			cost = if bought > 0 then total else refusedPrice,
			id = objectId,
			line = line,
			steps = steps,
			xp = xp,
			bought = bought,
			reason = stop,
		} :: ClientContract.ActionResult
	)
end

-- DEC-172 §4 : publie les achats regroupés de BuyAllStation : attribut Steps (et prix payé) une fois par objet, lignes
-- communes une fois, puis StepsChanged une fois par clé (ordre des clés trié : déterministe).
local function flushBatch(player: Player, batch: { [string]: BatchEntry })
	local keys: { string } = {}
	for key in batch do
		table.insert(keys, key)
	end
	table.sort(keys)
	local profile = PlayerDataService.GetProfile(player)
	local shared = false
	for _, key in keys do
		local entry = batch[key]
		if entry.record and profile then
			publishSteps(player, entry.objectId, entry.record, profile.Data.upgrades[key] or {})
		end
		shared = shared or entry.shared
	end
	if shared then
		refreshSharedSteps(player)
	end
	for _, key in keys do
		UpgradeService.StepsChanged:Fire(player, key)
	end
end

local function countStation(reason: string, bought: number, total: number)
	stationStats.presses += 1
	stationStats.bought += bought
	stationStats.spent += total
	stationStats.refusals[reason] = (stationStats.refusals[reason] or 0) + 1
end

-- DEC-172 §4 (lot 4) : « Tout acheter » de la station. Renvoie (pastilles achetées, total débité, raison, XP cumulée,
-- prix de la pastille la moins chère refusée faute d'argent). Raisons de refus avant tout achat : "NotLoaded",
-- "NotOwner", "Phase", "Busy", "Maintenance" ; arrêts : "Funds", "Max", "Done", ou "Invalid" (erreur imprévue, achats
-- déjà faits gardés et publiés).
function UpgradeService.BuyAllStation(player: Player): (number, number, string, number, number?)
	local profile = PlayerDataService.GetProfile(player)
	local refusal: string? = nil
	if profile == nil then
		refusal = "NotLoaded"
	elseif ValleyService.GetValleyIndex(player) == nil or not ValleyService.IsOccupiedBy(player) then
		refusal = "NotOwner"
	elseif not MultRules.OwnsKey(profile.Data, "CARNET") then
		refusal = "Phase" -- Réveil : le bouton n'existe qu'après le carnet
	elseif SnowballService.IsInCinematic(player) then
		refusal = "Busy"
	elseif ConstructionService.IsInMaintenance(player) then
		refusal = "Maintenance"
	end
	if refusal ~= nil or profile == nil then
		local reason = refusal or "NotLoaded"
		countStation(reason, 0, 0)
		return 0, 0, reason, 0, nil
	end
	local data = profile.Data
	local cents = data.cents
	local lines: { UpgradeRules.StationLine } = {}
	eachStationLine(player, data, function(id, _kind, line, context)
		local prices = UpgradeRules.StationLinePrices(context, cents)
		if #prices > 0 then
			table.insert(lines, { id = id, line = line, prices = prices })
		end
	end)
	local plan, _, stop, refusedPrice = UpgradeRules.PlanStation(lines, cents, UpgradeRules.StationBuyMax)
	local bought, total, xpTotal = 0, 0, 0
	local batch: { [string]: BatchEntry } = {}
	batches[player] = batch
	local ok, err = pcall(function()
		local dead: { [string]: boolean } = {}
		for _, pick in plan do
			local lineKey = `{pick.id}/{pick.line}`
			if dead[lineKey] then
				continue -- pastille précédente de la même ligne refusée : la suite de la ligne ne s'achète pas
			end
			local done, why, cost, _, xp = UpgradeService.BuyStep(player, pick.id, pick.line, nil)
			if done then
				bought += 1
				total += cost or 0
				xpTotal += xp or 0
			elseif why == "Funds" then
				stop, refusedPrice = "Funds", cost
				break
			else
				dead[lineKey] = true
			end
		end
	end)
	batches[player] = nil
	flushBatch(player, batch)
	if not ok then
		stop = "Invalid"
		task.spawn(error, `[UpgradeService] BuyAllStation : {err}`, 0) -- erreur visible en console, réponse quand même
	end
	countStation(stop, bought, total)
	TelemetryService.Gift(player, "StationBuyAll", bought, stop)
	return bought, total, stop, xpTotal, refusedPrice
end

function UpgradeService.GetStationBuyStats(): {
	presses: number,
	bought: number,
	spent: number,
	refusals: { [string]: number },
}
	return {
		presses = stationStats.presses,
		bought = stationStats.bought,
		spent = stationStats.spent,
		refusals = table.clone(stationStats.refusals),
	}
end

local function replyStation(player: Player, bought: number, total: number, reason: string, xp: number, refused: number?)
	local errorCode: string? = nil
	if bought == 0 then
		errorCode = if reason == "Done" then "Cap" elseif reason == "Max" then "Cap" else reason
	end
	Net.FireClient(
		Network.Names.ActionResult,
		player,
		{
			action = "StationBuyAll",
			ok = bought > 0,
			error = errorCode :: ActionError,
			cost = if bought > 0 then total else refused,
			xp = xp,
			bought = bought,
			reason = reason,
		} :: ClientContract.ActionResult
	)
end

local function onStationBuyAll(player: Player)
	local bought, total, reason, xp, refused = UpgradeService.BuyAllStation(player)
	replyStation(player, bought, total, reason, xp, refused)
end

local function onStepBuy(player: Player, objectIdArg: unknown, lineArg: unknown)
	local objectId = objectIdArg :: number -- schéma déjà vérifié par Net (RefonteRequests)
	local line = lineArg :: string -- schéma déjà vérifié par Net (RefonteRequests)
	local ok, refusal, cost, steps, xp = UpgradeService.BuyStep(player, objectId, line, nil)
	Net.FireClient(
		Network.Names.ActionResult,
		player,
		{
			action = "StepBuy",
			ok = ok,
			error = refusal,
			cost = cost,
			id = objectId,
			line = line,
			steps = steps,
			xp = xp,
		} :: ClientContract.ActionResult
	)
end

-- Démolition : retire les clés des objets disparus (les identifiants ne sont jamais réutilisés).
local function prune(player: Player)
	cache[player] = nil
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return
	end
	local data = profile.Data
	local kindOf = kindOfKey(data)
	local changed = false
	local upgrades = table.clone(data.upgrades)
	for key in data.upgrades do
		-- DEC-056 : apparence d'un genre : jamais perdue. DEC-058 : anciennes clés des PNJ ("Visitors", "Staff<Poste>")
		-- orphelines, retirées ici sans remboursement (aucun joueur n'a pu les acheter).
		if kindOf(key) == nil and not LookRules.IsSharedKey(key) then
			upgrades[key] = nil
			changed = true
		end
	end
	if changed then
		data.upgrades = upgrades
		PlayerDataService.MarkDirty(player)
	end
end

-- QA R1 (DEC-172) : prix de reconstruction de l'objet `record` (bâtiment ou remontée de SA station) au prix du moment :
-- pose, niveaux, pastilles possédées remisées par l'arbre, apparence (EconomyRules.MultReplacementCents). nil drapeau
-- MultiplicativeBuys éteint (remboursement d'avant) ou profil absent. Borne le remboursement d'une démolition.
function UpgradeService.ReplacementCents(player: Player, record: any): number?
	if not MultPrices.Enabled() then
		return nil
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or typeof(record) ~= "table" or typeof(record.id) ~= "number" then
		return nil
	end
	local totals = ProgressService.GetTreeTotals(player)
	-- Lot 5, point 1 : rebâti alors qu'il reste un autre objet du genre, il ne serait pas le premier : prix d'avant.
	-- DEC-183 : SANS le plancher de prix (un remboursement ne doit jamais dépasser ce qui a été payé).
	return MultPrices.Unfloored(function(): number?
		return EconomyRules.MultReplacementCents(
			record.kind,
			record.level,
			profile.Data.upgrades[UpgradeRules.KeyFor(record.id)],
			function(family: any): number
				return UpgradeRules.Discount(family, totals)
			end,
			MultRules.HasOtherOfKind(profile.Data, record.kind, record.id)
		)
	end)
end

function UpgradeService.Init() end

function UpgradeService.Start()
	ConstructionService.SetFixtureUpgrade(UpgradeService.BuyLevel)
	ConstructionService.SetRefundCap(UpgradeService.ReplacementCents)
	LiftService.SetRefundCap(UpgradeService.ReplacementCents)
	Net.OnServerEvent(Network.Names.StepBuy, RefonteRequests.Validators.StepBuy, onStepBuy)
	Net.OnServerEvent(Network.Names.StepBuyAll, RefonteRequests.Validators.StepBuyAll, onStepBuyAll)
	-- DEC-172 §4 : pression refusée par le débit (1 toutes les 3 s) -> réponse "Cooldown" (la jauge se vide proprement).
	Net.OnServerEvent(
		Network.Names.StationBuyAll,
		RefonteRequests.Validators.StationBuyAll,
		onStationBuyAll,
		function(player: Player)
			stationStats.refusals.Cooldown = (stationStats.refusals.Cooldown or 0) + 1
			Net.FireClient(
				Network.Names.ActionResult,
				player,
				{ action = "StationBuyAll", ok = false, error = "Cooldown", bought = 0 } :: ClientContract.ActionResult
			)
		end
	)
	ConstructionService.BuildingsChanged:Connect(function(player: Player)
		prune(player)
		refreshSharedSteps(player)
	end)
	LiftService.LiftsChanged:Connect(prune)
	Players.PlayerRemoving:Connect(function(player: Player)
		cache[player] = nil
		batches[player] = nil
	end)
end

return UpgradeService
