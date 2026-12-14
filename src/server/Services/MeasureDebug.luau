--!strict
-- MeasureDebug : commande MET_Debug « MeasureBase » (Studio, profil d'essai seulement) : rejoue une liste d'achats (clés de Types/Mult, CSV du simulateur) par les VRAIS chemins du serveur et mesure, après chaque achat, la base de recette en régime établi (VisitorsStep). Propriétaire : lead-luau-developer.
--
-- Enregistrée par Services/DebugService (la BindableFunction MET_Debug n'existe qu'en Studio). Aucune Remote.
-- Garde-fous : refus hors Studio ; refus si la session n'est PAS un profil d'essai (TrialProfileRules : clé
-- trial_<UserId>_<n> d'un store « _DEV » ou en mémoire). La clé player_<UserId> n'est jamais écrite par cette commande.
--
-- D:Invoke("MeasureBase", liste, opts?, cible?)
--   liste : table de clés ({ "UP:WelcomeSign/Ads#5", "LVL:Chair#1", … }), table de lignes ({ key, planned }), ou TEXTE
--           CSV collé tel quel (docs/design/trajectoire_A_25min.csv : en-tête, séparateur « , » ou « ; » ; colonne de la
--           clé et colonne « base » prévue reconnues : Utilities/MeasureKeys). Formes de l'inventaire du simulateur
--           acceptées (« Lift/ChairPose », « Counter/Level2 », « Staff/Bar/Hire »… : même conversion que mult_key).
--   opts  : { steps = 600 (pas de chauffe après chaque achat, 0..3600), window = 120 (pas mesurés, 10..3600),
--             from = 1, count = toutes, stopOnFail = false, baseline = true (ligne « (départ) » avant le 1er achat),
--             pause = true (TimeScale 0 pendant la mesure, valeur d'avant rendue à la fin) }
-- Pour chaque clé, dans l'ordre :
--   1. achat par le chemin du serveur du genre de clé (le prix manquant est CRÉDITÉ, raison "Debug", seulement quand le
--      service répond "Funds" : crédit = prix − solde, deux relances au plus) :
--      UP:<Genre>/<Ligne>#n -> UpgradeService.BuyStep (pastilles jusqu'à n ; installation fixe ou 1er objet du genre) ;
--                              ligne « Level » (niveaux du guichet) -> ConstructionService.UpgradeAny (BuildUpgrade) ;
--      LVL:<Genre>#n        -> ConstructionService.UpgradeAny jusqu'au niveau n ; Chair / TBar absent : d'abord
--                              LiftService.PlaceOnLine (ligne prédéfinie : EmileChair / EmileTBar, Remote LiftPlace) ;
--      BUILD:<Genre>        -> ConstructionService.PlaceAtSpot sur l'emplacement libre de sa famille (réservé au genre
--                              d'abord, puis le plus proche du guichet) ; genre sans emplacement : "Skipped" ;
--      CREW:<Poste>/Hire    -> CrewService.Hire ; CREW:<Poste>/<Qualité>#n -> CrewService.Train jusqu'à n ;
--      V1:<Plaque>          -> PadService.BuyForDebug("V1_<plaque>_A|B|C") (site A d'abord) ;
--      GC:<Bloc>            -> PadService.BuyForDebug("Summit_<bloc>_A|B") ; AC:<Chalet>#n -> "<Chalet>_<n>" ;
--      VIL:<Plaque>         -> "Village_<n>_A|B" ; VLV:<Niveau> -> "Village_N<n>" ; LOT:<n> -> "Village_Lot<n>"
--                              (PadService.BuyForDebug : mêmes contrôles que PadBuy, sauf la portée) ;
--      CARNET / PADS:Notebook -> boutons du Réveil jusqu'au carnet (même chemin que « PadsUntil ») ;
--   2. VisitorService.DebugStep(steps) en tranches (chauffe), puis DebugStep(window) (mesure exacte, déterministe) ;
--   3. relevé : base (€/s, IncomePerMinute × facteur du nouveau début ÷ boost temporaire ÷ 60 : SANS Fête, Coup de feu
--      ni coup de pouce de l'ouverture ; c'est le HUD avant MultFactor), paid (€/s réellement encaissés dans la fenêtre,
--      mêmes facteurs), factor (MultFactor), shown (base × factor, €/s affichés sans Fête), tier, owned, arrivals et
--      served (par minute), ticket (€ moyens par client servi), queue (file du guichet), liftQueue, chairQueue,
--      reputation, boost (multiplicateur temporaire retiré), credited (€ crédités pour cet achat).
-- Hors échelle (même liste, mêmes lignes de mesure) :
--   "PADS:<bouton>" (bouton du Réveil : PadsUntil ; autre plaque « Look_… », « Summit_… »… : PadService.BuyForDebug),
--   "PADS:<n>" (n boutons du Réveil), "SLOPE:x1,z1,x2,z2,…" (SlopeService.Place, points locaux du haut vers le bas ;
--   entre guillemets dans un CSV à virgules), "OBJ:<objectif>" (ObjectiveService.Complete, prime réelle),
--   "STEP:<n>" (aucun achat : chauffe de n pas puis mesure).
--   "Slope2" / "BUILD:Slope2" : la 2e piste se TRACE (aucun tracé prédéfini côté serveur) -> "Skipped" si elle n'existe
--   pas encore. La préparer avant : D:Invoke("Slope", { x1, z1, … }) (copier les points d'un tracé fait en jeu,
--   D:Invoke("Station").slopes[2].points), ou mettre "SLOPE:x1,z1,…" dans la liste à sa place.
-- Retour : { ok, rows = { { key, ok, refusal, base, factor, shown, … } }, csv, errors, credited, stopped }.
-- Journal : « [Measure] » + en-tête CSV, puis une ligne CSV par achat (au fil de l'eau).
-- Effets : argent "Debug" crédité, recettes « Customer » des pas simulés, objectifs et paliers atteints pendant la
-- chauffe : tout reste dans le profil d'ESSAI (sauvegardé normalement sur sa clé trial_…). Anomalies « largeCredit » et
-- « earnRate » attendues (journalisées, jamais bloquantes).
--
-- API publique :
--   MeasureDebug.Register(commands, resolvePlayer, noPlayer)
--   MeasureDebug.Help: { string }

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Limits = require(Shared.Config.Limits)
local MeasureKeys = require(Shared.Utilities.MeasureKeys)
local MultRules = require(Shared.Utilities.MultRules)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local PadRules = require(Shared.Utilities.PadRules)
local SpotRules = require(Shared.Utilities.SpotRules)
local Spots = require(Shared.Types.Spots)
local SummitRules = require(Shared.Utilities.SummitRules)
local TrialProfileRules = require(Shared.Utilities.TrialProfileRules)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)
local VillageLevelRules = require(Shared.Utilities.VillageLevelRules)
local VillageRules = require(Shared.Utilities.VillageRules)

local BoostService = require(script.Parent.BoostService)
local ConstructionService = require(script.Parent.ConstructionService)
local CrewService = require(script.Parent.CrewService)
local CustomerSpend = require(script.Parent.CustomerSpend)
local EconomyService = require(script.Parent.EconomyService)
local LiftService = require(script.Parent.LiftService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local PadService = require(script.Parent.PadService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local SlopeService = require(script.Parent.SlopeService)
local UpgradeService = require(script.Parent.UpgradeService)
local VisitorService = require(script.Parent.VisitorService)

-- Réponses : tables simples (copiées par la BindableFunction). `any` : formes différentes selon la commande.
type Reply = { [string]: any }
type Commands = { [string]: (...unknown) -> Reply }
type Run = { player: Player, credited: number }

local MeasureDebug = {}

MeasureDebug.Help = {
	'MeasureBase <{ clés } | "CSV collé"> [{ steps = 600, window = 120, from, count, stopOnFail, baseline, pause }] [cible]'
		.. "  (Studio, profil d'essai : achat par le vrai chemin, puis base en régime établi ; journal [Measure])",
}

local DEFAULT_STEPS = 600
local DEFAULT_WINDOW = 120
local MAX_STEPS = 3600 -- borne de VisitorService.DebugStep (MAX_DEBUG_STEPS)
local WARM_CHUNK = 300 -- pas par appel de chauffe (un yield entre deux : pas de « Script timeout »)
local FUNDS_TRIES = 3
local MAX_REPEAT = 80 -- pastilles ou niveaux achetés au plus pour UNE clé
local MAX_SPOTS_TRIED = 8

local CSV_HEADER = "i,key,ok,refusal,credited,base_eps,paid_eps,factor,shown_eps,tier,owned,arrivals_min,"
	.. "served_min,ticket,queue,lift_queue,chair_queue,reputation,boost,planned,ratio"

-- Refus qui ne dépendent pas de l'emplacement ou du site choisi : inutile d'en essayer un autre.
local GLOBAL_REFUSALS: { [string]: boolean } = {
	Funds = true,
	CreditRefused = true,
	BalanceCap = true,
	Locked = true,
	Cap = true,
	Phase = true,
	Maintenance = true,
	NotOwner = true,
	NotLoaded = true,
	Owned = true,
	Studio = true,
}

local running = false

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function round(value: number, digits: number): number
	local scale = 10 ^ digits
	return math.floor(value * scale + 0.5) / scale
end

local function balanceOf(player: Player): number
	return EconomyService.GetBalance(player) or 0
end

local function dataOf(player: Player): any
	local profile = PlayerDataService.GetProfile(player)
	return if profile then profile.Data else nil
end

-- Achat par `attempt` (ok, refus, prix) ; sur "Funds", crédite prix − solde (raison "Debug") puis relance.
local function withFunds(run: Run, attempt: () -> (boolean, any, number?)): (boolean, any)
	local ok, refusal, price = attempt()
	for _ = 2, FUNDS_TRIES do
		if ok or refusal ~= "Funds" then
			return ok, refusal
		end
		local have = balanceOf(run.player)
		local missing = if finite(price) and (price :: number) > have
			then math.ceil((price :: number) - have)
			else math.max(math.ceil(have), 1_000)
		local room = Limits.MaxCents - have
		if room < 1 then
			return false, "BalanceCap"
		end
		missing = math.clamp(missing, 1, math.floor(room))
		if not EconomyService.Credit(run.player, missing, "Debug") then
			return false, "CreditRefused"
		end
		run.credited += missing
		ok, refusal, price = attempt()
	end
	return ok, refusal
end

-- Fiche (bâtiment ou remontée) de l'objet `id` de la station, nil s'il n'existe pas.
local function objectOf(player: Player, id: number): any
	local data = dataOf(player)
	if data == nil then
		return nil
	end
	for _, list in { data.station.buildings, data.station.lifts } :: { { any } } do
		for _, object in list do
			if object.id == id then
				return object
			end
		end
	end
	return nil
end

-- ===== Achats de l'échelle =====

local function stepsOn(player: Player, objectId: number, line: string): number
	local lines = UpgradeService.GetLines(player, UpgradeRules.KeyFor(objectId))
	local value = if lines then lines[line] else nil
	return if finite(value) then value :: number else 0
end

-- UP:<Genre>/<Ligne>#n : pastilles (ou niveaux du guichet) jusqu'à n, sur l'installation fixe ou le 1er objet du genre.
local function buyUp(run: Run, rest: string): (boolean, any)
	local player = run.player
	local kind, line, digits = string.match(rest, "^(%w+)/(%w+)#(%d+)$")
	if kind == nil or line == nil or digits == nil then
		return false, "Invalid"
	end
	local wanted = tonumber(digits) :: number
	local objectId = UpgradeRules.FixtureIds[kind] or UpgradeService.FirstOfKind(player, kind)
	if objectId == nil then
		return false, `Skipped : aucun objet {kind} posé`
	end
	local id = objectId :: number
	for _ = 1, MAX_REPEAT do
		if stepsOn(player, id, line) >= wanted then
			return true, nil
		end
		local ok: boolean, refusal: any
		if line == UpgradeRules.LevelLine then
			ok, refusal = withFunds(run, function()
				local done, why, cost = ConstructionService.UpgradeAny(player, id)
				return done, why, cost
			end)
		else
			ok, refusal = withFunds(run, function()
				local done, why, cost = UpgradeService.BuyStep(player, id, line)
				return done, why, cost
			end)
		end
		if not ok then
			return false, refusal
		end
	end
	return stepsOn(player, id, line) >= wanted, "TooManySteps"
end

-- LVL:<Genre>#n : 1er objet du genre au niveau n (pose sur la ligne prédéfinie d'abord pour Chair / TBar).
local function buyLevel(run: Run, rest: string): (boolean, any)
	local player = run.player
	local kind, digits = string.match(rest, "^(%w+)#(%d+)$")
	if kind == nil or digits == nil then
		return false, "Invalid"
	end
	local wanted = tonumber(digits) :: number
	local id = UpgradeService.FirstOfKind(player, kind)
	if id == nil then
		if kind ~= "Chair" and kind ~= "TBar" then
			return false, `Skipped : aucun {kind} posé (LVL ne pose pas de bâtiment : BUILD:{kind} avant)`
		end
		local ok, refusal = withFunds(run, function()
			local done, why, _, cost = LiftService.PlaceOnLine(player, kind)
			return done, why, cost
		end)
		if not ok then
			return false, refusal
		end
		id = UpgradeService.FirstOfKind(player, kind)
		if id == nil then
			return false, "Invalid"
		end
	end
	local objectId = id :: number
	for _ = 1, MAX_REPEAT do
		local object = objectOf(player, objectId)
		if object == nil then
			return false, "Invalid"
		end
		if finite(object.level) and object.level >= wanted then
			return true, nil
		end
		local ok, refusal = withFunds(run, function()
			local done, why, cost = ConstructionService.UpgradeAny(player, objectId)
			return done, why, cost
		end)
		if not ok then
			return false, refusal
		end
	end
	return false, "TooManySteps"
end

-- Emplacements libres de la famille du genre : celui réservé au genre d'abord, puis du plus proche au plus loin du guichet.
local function spotsFor(player: Player, kind: string): { string }?
	local family = SpotRules.FamilyOfKind(kind)
	local data = dataOf(player)
	if family == nil or data == nil then
		return nil
	end
	local taken: { [string]: boolean } = {}
	for _, building in data.station.buildings :: { any } do
		if typeof(building.spot) == "string" then
			taken[building.spot] = true
		end
	end
	local reserved: { string } = {}
	local others: { Spots.SpotSpec } = {}
	for _, spot in SpotRules.SpotsOfFamily(family) do
		if not taken[spot.id] and not SpotRules.IsOffFor(spot.id, kind) then
			if NewStartLayout.SpotReservedKind(spot.id) == kind then
				table.insert(reserved, spot.id)
			else
				table.insert(others, spot)
			end
		end
	end
	table.sort(others, function(a: Spots.SpotSpec, b: Spots.SpotSpec): boolean
		local da, db = SpotRules.CounterDistance(a), SpotRules.CounterDistance(b)
		if da ~= db then
			return da < db
		end
		return a.id < b.id
	end)
	for _, spot in others do
		table.insert(reserved, spot.id)
	end
	return reserved
end

-- BUILD:<Genre> : un bâtiment du genre, posé sur un emplacement prédéfini (chemin de la Remote BuildAtSpot).
local function buyBuild(run: Run, kind: string): (boolean, any)
	local player = run.player
	local spots = spotsFor(player, kind)
	if spots == nil then
		return false, `Skipped : {kind} n'a pas d'emplacement prédéfini (pose libre : D:Invoke("Place", …) avant)`
	end
	if #spots == 0 then
		return false, "Skipped : aucun emplacement libre"
	end
	local first: any = nil
	for index, spotId in spots do
		if index > MAX_SPOTS_TRIED then
			break
		end
		local ok, refusal = withFunds(run, function()
			local done, why, _, cost = ConstructionService.PlaceAtSpot(player, kind, spotId)
			return done, why, cost
		end)
		if ok then
			return true, nil
		end
		first = first or `{spotId} : {tostring(refusal)}`
		if GLOBAL_REFUSALS[tostring(refusal)] then
			return false, refusal
		end
	end
	return false, first
end

-- CREW:<Poste>/Hire ou CREW:<Poste>/<Qualité>#n.
local function buyCrew(run: Run, rest: string): (boolean, any)
	local player = run.player
	local post, what = string.match(rest, "^(%w+)/(%w+)")
	if post == nil or what == nil then
		return false, "Invalid"
	end
	local postId = post :: string
	local function record(): any
		local data = dataOf(player)
		return if data and typeof(data.crew) == "table" then data.crew[postId] else nil
	end
	if what == "Hire" then
		local current = record()
		if current and current.hired then
			return true, nil
		end
		return withFunds(run, function()
			local done, why, cost = CrewService.Hire(player, postId)
			return done, why, cost
		end)
	end
	local trait, digits = string.match(rest, "^%w+/(%w+)#(%d+)$")
	if trait == nil or digits == nil then
		return false, "Invalid"
	end
	local traitId = trait :: string
	local wanted = tonumber(digits) :: number
	for _ = 1, MAX_REPEAT do
		local current = record()
		if current == nil or not current.hired then
			return false, `NotHired : CREW:{postId}/Hire avant`
		end
		local have = if typeof(current.traits) == "table" then current.traits[traitId] else nil
		if finite(have) and have >= wanted then
			return true, nil
		end
		local ok, refusal = withFunds(run, function()
			local done, why, cost = CrewService.Train(player, postId, traitId)
			return done, why, cost
		end)
		if not ok then
			return false, refusal
		end
	end
	return false, "TooManySteps"
end

-- Plaque achetée par PadService.BuyForDebug (même chemin que PadBuy, sans portée) : premier site accepté.
local function buyPads(run: Run, padIds: { string }): (boolean, any)
	local refusals: { string } = {}
	for _, padId in padIds do
		local ok, refusal = withFunds(run, function()
			local done, why, cost = PadService.BuyForDebug(run.player, padId)
			return done, why, cost
		end)
		if ok then
			return true, nil
		end
		table.insert(refusals, `{padId} : {tostring(refusal)}`)
		if GLOBAL_REFUSALS[tostring(refusal)] then
			return false, refusal
		end
	end
	return false, table.concat(refusals, " ; ")
end

-- ===== Achats hors échelle =====

local function padsUntil(run: Run, commands: Commands, goal: unknown): (boolean, any)
	local handler = commands.PadsUntil
	if handler == nil then
		return false, "PadsUntil absent"
	end
	local reply = handler(goal, run.player)
	if finite(reply.credited) then
		run.credited += reply.credited
	end
	return reply.ok == true, reply.error
end

local function buyPadsAction(run: Run, commands: Commands, body: string): (boolean, any)
	if body == "Notebook" then
		if MultRules.OwnsKey(dataOf(run.player), "CARNET") then
			return true, "Owned"
		end
		return padsUntil(run, commands, nil)
	end
	local count = tonumber(body)
	if count ~= nil then
		return padsUntil(run, commands, count)
	end
	if PadRules.Spec(body) ~= nil then
		return padsUntil(run, commands, body)
	end
	return buyPads(run, { body })
end

local function buySlope(run: Run, body: string): (boolean, any)
	local flat: { number } = {}
	for piece in string.gmatch(body, "[^,;%s]+") do
		local value = tonumber(piece)
		if value == nil then
			return false, `Invalid : point « {piece} »`
		end
		table.insert(flat, value)
	end
	return withFunds(run, function()
		local done, why, _, cost = SlopeService.Place(run.player, flat)
		return done, why, cost
	end)
end

-- ===== Achat d'une clé =====

-- (fait, refus, possédée avant). Refus "Skipped : …" quand le chemin n'existe pas pour ce genre de clé.
local function buyKey(run: Run, commands: Commands, key: string): (boolean, any, boolean)
	local player = run.player
	local data = dataOf(player)
	if data == nil then
		return false, "NotLoaded", false
	end
	if key == "SLOPE2" then
		if #data.station.slopes >= 2 then
			return true, "Owned", true
		end
		return false,
			'Skipped : 2e piste à tracer (D:Invoke("Slope", { x1, z1, ... }) avant, ou "SLOPE:x1,z1,..." dans la liste)',
			false
	end
	local prefix, rest = string.match(key, "^(%u+%d?):(.+)$")
	if key == "CARNET" then
		prefix, rest = "PADS", "Notebook"
	end
	if prefix == nil or rest == nil then
		return false, "Invalid", false
	end
	local body = rest :: string
	if prefix == "STEP" then
		return true, nil, false
	elseif prefix == "PADS" then
		local ok, refusal = buyPadsAction(run, commands, body)
		return ok, refusal, refusal == "Owned"
	elseif prefix == "SLOPE" then
		local ok, refusal = buySlope(run, body)
		return ok, refusal, false
	elseif prefix == "OBJ" then
		local ok, refusal = ObjectiveService.Complete(player, body)
		if refusal == "AlreadyCompleted" then
			return true, "Owned", true
		end
		return ok, refusal, false
	end
	-- Clé de l'échelle (Types/Mult) : déjà possédée -> rien n'est acheté (mesure quand même).
	if MultRules.OwnsKey(data, key) then
		return true, "Owned", true
	end
	local ok: boolean, refusal: any = false, "Invalid"
	if prefix == "UP" then
		ok, refusal = buyUp(run, body)
	elseif prefix == "LVL" then
		ok, refusal = buyLevel(run, body)
	elseif prefix == "BUILD" then
		ok, refusal = buyBuild(run, body)
	elseif prefix == "CREW" then
		ok, refusal = buyCrew(run, body)
	elseif prefix == "V1" then
		ok, refusal = buyPads(run, { `V1_{body}_A`, `V1_{body}_B`, `V1_{body}_C` })
	elseif prefix == "GC" then
		local index = SummitRules.IndexOf(body)
		if index == nil then
			return false, `Invalid : bloc {body}`, false
		end
		ok, refusal = buyPads(run, { SummitRules.PadId(index, 1), SummitRules.PadId(index, 2) })
	elseif prefix == "AC" then
		local chalet, piece = string.match(body, "^(%a+)#(%d+)$")
		if chalet == nil or piece == nil then
			return false, "Invalid", false
		end
		ok, refusal = buyPads(run, { `{chalet}_{piece}` })
	elseif prefix == "VIL" then
		local index = VillageRules.IndexOf(body)
		if index == nil then
			return false, `Invalid : plaque {body}`, false
		end
		ok, refusal = buyPads(run, { VillageRules.PadId(index, 1), VillageRules.PadId(index, 2) })
	elseif prefix == "VLV" then
		local index = VillageLevelRules.IndexOf(body)
		if index == nil then
			return false, `Invalid : niveau {body}`, false
		end
		ok, refusal = buyPads(run, { VillageLevelRules.PadId(index) })
	elseif prefix == "LOT" then
		local n = tonumber(body)
		if n == nil then
			return false, "Invalid", false
		end
		ok, refusal = buyPads(run, { VillageRules.LotPadId(n) })
	end
	-- Preuve : la clé est possédée au sens de MultRules (ce que lit le facteur), pas seulement « le service a dit oui ».
	local owns = MultRules.OwnsKey(dataOf(player), key)
	if ok and not owns then
		return false, `NotOwnedAfter : {tostring(refusal)}`, false
	end
	return owns, if owns then nil else refusal, false
end

-- ===== Mesure =====

-- Chauffe de `steps` pas (tranches, un yield entre deux), puis `window` pas mesurés d'un seul appel.
local function measure(player: Player, steps: number, window: number): (Reply?, string?)
	local left = steps
	while left > 0 do
		local chunk = math.min(left, WARM_CHUNK)
		if VisitorService.DebugStep(player, chunk) == nil then
			return nil, "StationFermée"
		end
		left -= chunk
		task.wait()
	end
	EconomyService.RefreshMult(player)
	local report = VisitorService.DebugStep(player, window)
	local state = VisitorService.GetDebugState(player)
	if report == nil or state == nil then
		return nil, "StationFermée"
	end
	local spend = CustomerSpend.NewStartFactor()
	local boost = BoostService.GetSpendMultiplier(player)
	if not finite(boost) or boost < 1 then
		boost = 1
	end
	local info = EconomyService.RefreshMult(player)
	local factor = EconomyService.GetMultFactor(player)
	local perEuroSecond = spend / boost
	local base = (state.incomePerMinute or 0) * perEuroSecond / 60
	local minutes = window / 60
	local served = report.passes
	return {
		base = round(base, 2),
		paid = round(report.earned * perEuroSecond / window, 2),
		factor = round(factor, 5),
		shown = round(base * factor, 2),
		tier = if info then info.tier else 0,
		owned = if info then info.owned else 0,
		arrivals = round(report.arrivals / minutes, 1),
		served = round(served / minutes, 1),
		ticket = if served > 0 then round(report.earned * perEuroSecond / served, 2) else 0,
		queue = if typeof(state.auto) == "table" then state.auto.ticketQueue else nil,
		liftQueue = state.liftQueue,
		chairQueue = state.chairQueue,
		reputation = state.reputation,
		boost = round(boost, 3),
	},
		nil
end

local function csvField(value: unknown): string
	if value == nil then
		return ""
	end
	local text = tostring(value)
	if string.find(text, '[,"\n]') then
		return '"' .. (string.gsub(text, '"', '""')) .. '"'
	end
	return text
end

local function csvLine(index: number, row: Reply): string
	local fields = {
		index,
		row.key,
		row.ok,
		row.refusal,
		row.credited,
		row.base,
		row.paid,
		row.factor,
		row.shown,
		row.tier,
		row.owned,
		row.arrivals,
		row.served,
		row.ticket,
		row.queue,
		row.liftQueue,
		row.chairQueue,
		row.reputation,
		row.boost,
		row.planned,
		row.ratio,
	}
	local out: { string } = {}
	for position = 1, 21 do
		out[position] = csvField(fields[position])
	end
	return table.concat(out, ",")
end

local function integerOption(
	options: { [string]: any },
	name: string,
	default: number,
	low: number,
	high: number
): number
	local value = options[name]
	if not finite(value) then
		return default
	end
	return math.clamp(math.floor(value), low, high)
end

local function run(
	commands: Commands,
	player: Player,
	entries: { MeasureKeys.Entry },
	options: { [string]: any },
	errors: { string }
): Reply
	local steps = integerOption(options, "steps", DEFAULT_STEPS, 0, MAX_STEPS)
	local window = integerOption(options, "window", DEFAULT_WINDOW, 10, MAX_STEPS)
	local from = integerOption(options, "from", 1, 1, math.max(#entries, 1))
	local last = math.min(#entries, from + integerOption(options, "count", #entries, 0, #entries) - 1)
	local rows: { Reply } = {}
	local lines: { string } = { CSV_HEADER }
	local total = 0
	print(`[Measure] {last - from + 1} achat(s), chauffe {steps} pas, fenêtre {window} pas ; {CSV_HEADER}`)
	local function record(index: number, row: Reply)
		table.insert(rows, row)
		local line = csvLine(index, row)
		table.insert(lines, line)
		print(`[Measure] {line}`)
	end
	if options.baseline ~= false then
		local values, why = measure(player, steps, window)
		local row: Reply = values or {}
		row.key = "(départ)"
		row.ok = values ~= nil
		row.refusal = why
		record(0, row)
	end
	local stopped: string? = nil
	for index = from, last do
		local entry = entries[index]
		local state: Run = { player = player, credited = 0 }
		local ok, refusal, _owned = buyKey(state, commands, entry.key)
		local warm = steps
		if string.sub(entry.key, 1, 5) == "STEP:" then
			warm = math.clamp(math.floor(tonumber(string.sub(entry.key, 6)) or steps), 0, MAX_STEPS)
		end
		local values, why = measure(player, warm, window)
		local row: Reply = values or {}
		row.key = entry.key
		row.input = if entry.raw ~= entry.key then entry.raw else nil
		row.ok = ok
		row.refusal = if refusal ~= nil then tostring(refusal) elseif why then why else nil
		row.credited = state.credited
		row.planned = entry.planned
		if entry.planned and entry.planned > 0 and finite(row.base) then
			row.ratio = round(row.base / entry.planned, 3)
		end
		total += state.credited
		record(index, row)
		if why ~= nil then
			stopped = `{entry.key} : {why}`
			break
		end
		if not ok and options.stopOnFail == true then
			stopped = `{entry.key} : {tostring(refusal)}`
			break
		end
	end
	return {
		ok = stopped == nil,
		error = stopped,
		stopped = stopped,
		rows = rows,
		csv = table.concat(lines, "\n"),
		errors = if #errors > 0 then errors else nil,
		credited = total,
		steps = steps,
		window = window,
	}
end

function MeasureDebug.Register(commands: Commands, resolvePlayer: (unknown) -> Player?, noPlayer: (unknown) -> Reply)
	commands.MeasureBase = function(list: unknown, opts: unknown, target: unknown): Reply
		-- Sans options : le 2e argument peut être la cible.
		if target == nil and opts ~= nil and typeof(opts) ~= "table" then
			opts, target = nil, opts
		end
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not RunService:IsStudio() then
			return { ok = false, error = "Studio seulement" }
		end
		local context = PlayerDataService.TrialContext(player)
		if not context.storeAllowed or not context.loaded then
			return { ok = false, error = "refusé : profil non chargé, ou store ni « _DEV » ni en mémoire" }
		end
		if not context.trial then
			return {
				ok = false,
				error = `refusé : la session n'est pas un profil d'essai (écrirait {TrialProfileRules.RealKey(
					player.UserId
				)}). ` .. `Lance MET_Debug:Invoke("TrialProfile", true), relance Play, puis recommence.`,
			}
		end
		if running then
			return { ok = false, error = "une mesure est déjà en cours" }
		end
		local entries, errors = MeasureKeys.ParseList(list)
		if #entries == 0 then
			return { ok = false, error = "aucune clé reconnue", errors = errors }
		end
		local options: { [string]: any } = if typeof(opts) == "table" then opts :: any else {}
		running = true
		local previousScale = VisitorService.GetTimeScale()
		if options.pause ~= false then
			VisitorService.SetTimeScale(0)
		end
		local ok, result = pcall(run, commands, player, entries, options, errors)
		if options.pause ~= false then
			VisitorService.SetTimeScale(previousScale)
		end
		running = false
		if not ok then
			return { ok = false, error = tostring(result) }
		end
		return result
	end
end

return MeasureDebug
