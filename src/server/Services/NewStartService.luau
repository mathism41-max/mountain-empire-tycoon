--!strict
-- NewStartService : rythme serveur du nouveau début (lot 1, NOUVEAU_DEBUT_ECONOMIE §2 ; DEC-145) : la cinématique « L'héritage » part quand le joueur RÉPARE le téléski (R2 / F, après le café : HeritageCinematic.Repair), et le téléski est accordé à sa fin. Propriétaire : lead-luau-developer.
--
-- DEC-145 (2026-12-11, créateur) : l'ancien déclencheur (2e client encaissé après le café, au plus tard 40 s après,
-- 2:10 de jeu dans tous les cas : NewStartRules.CinematicDue) et le secours de 90 s (NewStartProgression.
-- GrantFallbackSeconds) sont DÉSACTIVÉS et gardés (NewStartRules.CinematicTrigger = "Bolt",
-- NewStartProgression.GrantFallbackEnabled = false). HeritageCinematic.Repaired marque la session « lancée » (cineAt) ;
-- cinématiques désactivées dans les Paramètres (SettingsService : Cinematics.Off) : téléski accordé sans attendre
-- l'accusé (repli). Départ pendant la cinématique : « L'héritage » est déjà vue et sauvegardée, téléski accordé au
-- chargement suivant (NewStartProgression.FallbackDue).
--
-- DERRIÈRE LE DRAPEAU : rien ne se passe si Utilities/NewStartLayout.IsOn() est faux (Features.NewStart, ou dérogation
-- Studio MET_Debug « NewStart ») ; drapeau éteint, la cinématique reste liée à la grande réparation du téléski (TBar6,
-- HeritageCinematic.OnPadBought), comme aujourd'hui. Aucune Remote, aucune nouvelle clé de sauvegarde : le café et
-- les clients sont comptés pour la SESSION (un départ avant la cinématique : le garde-fou de 2:10 la relance).
-- Lancement par HeritageCinematic.Play (« déjà vu » écrit et sauvegardé AVANT l'ordre, téléski de Steve restauré).
-- Lot 4 : le téléski (OpenTBar, « Offert ») est ACCORDÉ à la fin de la cinématique : accusé du client (finie, passée ou
-- désactivée : CinematicService.SeenReceived) ou, faute d'accusé, NewStartProgression.GrantFallbackSeconds après
-- l'ordre ; au chargement si « L'héritage » a été vue dans une session précédente. Le serveur décide seul : un faux
-- accusé ne fait qu'avancer ce que « Passer » permet déjà. L'accord passe par le signal LiftGrantDue (PadService.
-- GrantLift : même effet que la plaque, 0 €). Avant lui, la station accueille sans téléski (VisitorRules, liftClosed).
-- Objectif HireFirst réservé aux nouveaux départs (café payé 1 500 € : NewStartEconomy.CafePaidOldRate) ; ligne
-- d'objectif publiée dans l'attribut Player HireFirstGoal (UI/NewStartGoalUi).
-- Lot 2 (DEC-143) : objectif HireFirst (« Embauche ta 1re employée », +2 500 €, Utilities/NewStartEconomy) validé à
-- l'EMBAUCHE d'un 1er employé pendant le Réveil (CrewService.CrewChanged), jamais au chargement (un ancien profil qui
-- avait déjà Léa ne reçoit rien en plus : relevé des embauches au chargement, NewStartRules.HireFirstDue, QA 2026-12-11). Décor fixe de la place et de l'arrêt (Config/NewStart.PlaceDecor : abri,
-- grand sapin, feu ; quai pavé retiré le 2026-12-12) posé dans Station/NewStartPlaza de la vallée occupée, vu de tous ; ses couches cachées (abri :
-- « Decor ») sont montrées par Controllers/ArchController (niveau 7 de l'arche).
--
-- API (serveur) :
--   NewStartService.OnPadBought(player, padId)   -- PadService, après un achat validé
--   NewStartService.OnServedByHand(player)       -- CounterService, après un encaissement à la main validé
--   NewStartService.GetDebug(player): { [string]: any }?
--   NewStartService.RebuildPlaza(player): boolean  -- MET_Debug « NewStart » : décor de la place refait
--   NewStartService.LiftGrantDue : Signal<(Player)>  -- lot 4 : accorder OpenTBar maintenant (écouté par PadService)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local BuildingModels = require(Shared.Utilities.BuildingModels)
local ClientContract = require(Shared.Types.ClientContract)
local CrewRules = require(Shared.Utilities.CrewRules)
local HeritageConfig = require(Shared.Config.HeritageCinematic)
local SettingsTypes = require(Shared.Types.Settings)
local NewStart = require(Shared.Config.NewStart)
local NewStartEconomy = require(Shared.Utilities.NewStartEconomy)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local NewStartRules = require(Shared.Utilities.NewStartRules)
local NewStartProgression = require(Shared.Utilities.NewStartProgression)
local PadRules = require(Shared.Utilities.PadRules)
local Signal = require(Shared.Utilities.Signal)
local VillageMarkers = require(Shared.Utilities.VillageMarkers)
local World = require(Shared.Config.World)

local CinematicService = require(script.Parent.CinematicService)
local CrewService = require(script.Parent.CrewService)
local FeatureGate = require(script.Parent.FeatureGate)
local HeritageCinematic = require(script.Parent.HeritageCinematic)
local ObjectiveService = require(script.Parent.ObjectiveService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local SettingsService = require(script.Parent.SettingsService)
local ValleyService = require(script.Parent.ValleyService)

local CAFE_PAD = "CafeCrepes"
local LEA_PAD = "HireTickets"
local TICK_SECONDS = 1
local GRANT_RETRY_SECONDS = 2 -- accord refusé (piste absente, vallée pas encore occupée) : nouvel essai
local PATTR = ClientContract.PlayerAttributes

-- `cineAt` : ordre de la cinématique envoyé pendant cette session (os.clock) ; `acked` : accusé « Heritage » reçu.
type State = {
	cafeAt: number?,
	served: number,
	fired: boolean,
	reason: string?,
	cineAt: number?,
	acked: boolean,
	grantTryAt: number?,
}

local NewStartService = {}

NewStartService.LiftGrantDue = Signal.new() :: Signal.Signal<Player>

local states: { [Player]: State } = {}
-- « L'héritage » déjà vue au CHARGEMENT du profil (relevé avec les embauches : resetHiredAtLoad). Seule source du
-- repli « vue dans une session précédente » (bug du 2026-12-11 : la réparation écrit « vu » avant l'ordre).
local heritageAtLoad: { [Player]: boolean } = {}

local function stateOf(player: Player): State
	local state = states[player]
	if state == nil then
		state = {
			cafeAt = nil,
			served = 0,
			fired = false,
			reason = nil,
			cineAt = nil,
			acked = false,
			grantTryAt = nil,
		}
		states[player] = state
	end
	return state
end

-- Lot 4 : accorder le téléski ? (fin de la cinématique, ou délai de secours, ou vue lors d'une session précédente.)
local function checkGrant(player: Player, state: State, profile: any)
	local data = profile.Data
	local seen = CinematicService.HasSeen(player, HeritageConfig.SeenId)
	-- Vue AVANT cette session (relevé du chargement : départ pendant la cinématique) ; secours de 90 s coupé (DEC-145).
	local fallback = NewStartProgression.FallbackDue({
		seenAtLoad = heritageAtLoad[player] == true,
		fired = state.fired,
		cineAt = state.cineAt,
		now = os.clock(),
	})
	local due = NewStartProgression.LiftGrantDue({
		on = true,
		awakening = PadRules.IsActive(data.onboarding),
		granted = data.onboarding.pads[NewStartProgression.GrantPad] ~= nil,
		heritageSeen = seen,
		acked = state.acked,
		fallbackDue = fallback,
	})
	if not due then
		return
	end
	local now = os.clock()
	if state.grantTryAt ~= nil and now - state.grantTryAt < GRANT_RETRY_SECONDS then
		return
	end
	state.grantTryAt = now
	NewStartService.LiftGrantDue:Fire(player)
end

local function check(player: Player)
	if not NewStartLayout.IsOn() then
		return
	end
	local state = stateOf(player)
	local profile = PlayerDataService.GetProfile(player)
	local playSeconds = PlayerDataService.GetPlayTime(player)
	if profile == nil or playSeconds == nil then
		return
	end
	checkGrant(player, state, profile)
	if state.fired then
		return
	end
	-- DEC-145 : déclencheur « Bolt » : les clients ne lancent plus rien (NewStartRules.ClientTrigger rend faux).
	local due, reason = NewStartRules.ClientTrigger({
		seen = CinematicService.HasSeen(player, HeritageConfig.SeenId),
		awakening = PadRules.IsActive((profile.Data :: any).onboarding),
		cafeAt = state.cafeAt,
		servedSinceCafe = state.served,
		now = os.clock(),
		playSeconds = playSeconds,
	})
	if not due then
		return
	end
	state.fired = true
	state.reason = reason
	print(
		`[NewStart] {player.UserId} : cinématique « L'héritage » ({reason}, {state.served} client(s) après le café)`
	)
	task.spawn(function()
		local ok, played = pcall(HeritageCinematic.Play, player)
		if not ok then
			warn(`[NewStart] lancement de la cinématique en erreur pour {player.UserId} : {played}`)
		end
		-- Ordre parti (ou refusé) : le délai de secours de l'accord du téléski court à partir d'ici.
		local current = states[player]
		if current == state then
			state.cineAt = os.clock()
		end
	end)
end

function NewStartService.OnPadBought(player: Player, padId: string)
	if padId ~= CAFE_PAD or not NewStartLayout.IsOn() then
		return
	end
	local state = stateOf(player)
	if state.cafeAt == nil then
		state.cafeAt = os.clock()
		state.served = 0
	end
end

function NewStartService.OnServedByHand(player: Player)
	if not NewStartLayout.IsOn() then
		return
	end
	local state = stateOf(player)
	if state.cafeAt ~= nil then
		state.served += 1
		check(player)
	end
end

-- Relevé des embauches au chargement (défini plus bas, avec l'objectif HireFirst).
local hiredAtLoadOf: (Player) -> boolean?

-- MET_Debug « NewStart » : état de la session (lecture seule).
function NewStartService.GetDebug(player: Player): { [string]: any }?
	local state = states[player]
	if state == nil then
		return { on = NewStartLayout.IsOn(), cafeAt = nil, served = 0, fired = false }
	end
	return {
		on = NewStartLayout.IsOn(),
		cafeSecondsAgo = if state.cafeAt then math.floor(os.clock() - state.cafeAt) else nil,
		served = state.served,
		fired = state.fired,
		reason = state.reason,
		cineSecondsAgo = if state.cineAt then math.floor(os.clock() - state.cineAt) else nil,
		acked = state.acked,
		heritageAtLoad = heritageAtLoad[player],
		hiredAtLoad = hiredAtLoadOf(player),
	}
end

-- MET_Debug « NewStart » après ResetProfile : compteurs de la session remis à zéro (et relevé des embauches refait,
-- défini plus bas).
local resetHiredAtLoad: (Player) -> ()

function NewStartService.ResetForDebug(player: Player)
	states[player] = nil
	resetHiredAtLoad(player)
end

-- ===== Objectif HireFirst (DEC-143) =====

local function anyHired(player: Player): boolean
	local crew = CrewService.GetCrew(player)
	if typeof(crew) ~= "table" then
		return false
	end
	for _, record in crew :: any do
		if CrewRules.IsHired(record) then
			return true
		end
	end
	return false
end

-- QA 2026-12-11 : employé(s) déjà embauché(s) au chargement du profil (CrewChanged part aussi à chaque pastille
-- d'un employé : sans ce relevé, la 1re pastille de Léa d'un ancien profil au Réveil versait HireFirst).
local hiredAtLoad: { [Player]: boolean } = {}

resetHiredAtLoad = function(player: Player)
	local loaded = PlayerDataService.GetProfile(player) ~= nil
	hiredAtLoad[player] = if loaded then anyHired(player) else nil
	heritageAtLoad[player] = if loaded then CinematicService.HasSeen(player, HeritageConfig.SeenId) else nil
end

hiredAtLoadOf = function(player: Player): boolean?
	return hiredAtLoad[player]
end

local function onCrewChanged(player: Player)
	if not NewStartLayout.IsOn() then
		return
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return
	end
	local input: NewStartRules.HireFirstInput = {
		awakening = PadRules.IsActive((profile.Data :: any).onboarding), -- Réveil fini : pas de prime
		hiredNow = anyHired(player),
		hiredAtLoad = hiredAtLoad[player],
		completed = ObjectiveService.IsCompleted(player, NewStartEconomy.HireFirstId :: any),
		-- Lot 4 : café payé 4 000 € (ancien début) : pas de +2 500 € (total des primes 6 000 €).
		cafeOldRate = NewStartEconomy.CafePaidOldRate(profile.Data.objectivesCompleted),
	}
	local due = NewStartRules.HireFirstDue(input)
	if input.hiredAtLoad == nil and input.awakening and input.hiredNow and not input.completed then
		warn(`[NewStart] {player.UserId} : embauches au chargement inconnues, prime HireFirst refusée par prudence`)
	end
	if due then
		local ok, refusal = ObjectiveService.Complete(player, NewStartEconomy.HireFirstId)
		if not ok then
			warn(`[NewStart] {player.UserId} : prime HireFirst non versée ({refusal})`)
		end
	end
end

-- Lot 4 : ligne d'objectif HireFirst (attribut HireFirstGoal : "" | "Open" | "Done" ; absent drapeau éteint).
local function publishGoal(player: Player)
	local value: string? = nil
	local profile = PlayerDataService.GetProfile(player)
	if NewStartLayout.IsOn() and profile ~= nil then
		local data = profile.Data :: any
		local work = PadRules.Visible(data.onboarding, NewStartProgression.Config(true)).Work
		value = NewStartRules.HireFirstGoal({
			completed = data.objectivesCompleted[NewStartEconomy.HireFirstId] ~= nil,
			awakening = PadRules.IsActive(data.onboarding),
			hiredAtLoad = hiredAtLoad[player],
			cafeOldRate = NewStartEconomy.CafePaidOldRate(data.objectivesCompleted),
			leaPadCurrent = work ~= nil and work.id == LEA_PAD,
		})
	end
	if player:GetAttribute(PATTR.HireFirstGoal) ~= value then
		player:SetAttribute(PATTR.HireFirstGoal, value)
	end
end

-- ===== Décor fixe de la place et du quai (lot 2) =====

local PLAZA_FOLDER = "NewStartPlaza"
local BATTR = ClientContract.BuildingAttributes
local plazas: { [Player]: Folder } = {}

local function clearPlaza(player: Player)
	local folder = plazas[player]
	plazas[player] = nil
	if folder then
		folder:Destroy()
	end
end

-- Copie ancrée du modèle de l'Art (collisions de la fiche gardées : dossier `Colliders`), nil s'il n'est pas importé.
local function decorModel(id: string, asset: string): Model?
	local model = BuildingModels.CreateFromAsset(id, { asset })
	if model == nil then
		warn(`[NewStart] décor {id} : modèle {asset} absent de MET_Assets (rien n'est posé)`)
	end
	return model
end

local function addDecorLight(model: Model, spec: { marker: string, range: number, brightness: number })
	local marker = VillageMarkers.Find(model, spec.marker)
	if marker == nil then
		return
	end
	local light = Instance.new("PointLight")
	light.Name = "DecorLight"
	light.Color = Color3.fromHex("FFB65C")
	light.Range = spec.range
	light.Brightness = spec.brightness
	light.Shadows = false
	light.Enabled = false -- allumée la nuit par LightingController (genre "Lamp", budget de la vallée)
	light.Parent = marker
end

local function buildPlaza(player: Player, index: number)
	clearPlaza(player)
	if not NewStartLayout.IsOn() then
		return
	end
	local station = ValleyService.GetStationFolder(index)
	local origin = ValleyService.GetOriginCFrame(index)
	if station == nil or origin == nil then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = PLAZA_FOLDER
	local placed: { [string]: Model } = {}
	local s = World.StudsPerMeter
	for _, decor in NewStart.PlaceDecor do
		local model = decorModel(decor.id, decor.asset)
		if model == nil then
			continue
		end
		local cframe: CFrame? = nil
		local on = decor.onMarker
		local host = if on then placed[on.decor] else nil
		local marker = if host and on then VillageMarkers.Find(host, on.marker) else nil
		if marker then
			cframe = marker.WorldCFrame
		else
			local at = decor.at * s
			local ground = ValleyService.ToWorld(index, at)
			cframe = if ground then BuildGeometry.ObjectCFrame(origin, at, decor.rot, ground.Y) else nil
		end
		if cframe == nil then
			model:Destroy()
			continue
		end
		model:PivotTo(cframe)
		-- DEC-165 (test PS5 du 2026-12-12 midi) : pièces cachées, jamais détruites (Config `hiddenParts` ; aucune aujourd'hui).
		for _, partName in decor.hiddenParts or {} do
			local part = model:FindFirstChild(partName, true)
			if part and part:IsA("BasePart") then
				part.Transparency = 1
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
				part.CastShadow = false
			else
				warn(`[NewStart] décor {decor.id} : pièce {partName} introuvable (rien n'est caché)`)
			end
		end
		if decor.lampKind then
			model:SetAttribute(BATTR.Kind, "Lamp")
		end
		if decor.light then
			addDecorLight(model, decor.light)
		end
		model:SetAttribute("NewStartDecor", decor.id)
		model.Parent = folder
		placed[decor.id] = model
	end
	folder.Parent = station
	plazas[player] = folder
end

-- MET_Debug « NewStart » : décor refait (ou retiré) selon l'état du moment. false si la vallée n'est pas occupée.
function NewStartService.RebuildPlaza(player: Player): boolean
	local index = ValleyService.GetValleyIndex(player)
	if index == nil or not ValleyService.IsOccupiedBy(player) then
		clearPlaza(player)
		return false
	end
	buildPlaza(player, index)
	return plazas[player] ~= nil
end

function NewStartService.Init() end

function NewStartService.Start()
	Players.PlayerRemoving:Connect(function(player: Player)
		states[player] = nil
		hiredAtLoad[player] = nil
		heritageAtLoad[player] = nil
		clearPlaza(player)
	end)
	-- Relevé des embauches au chargement (avant toute embauche ou pastille de la session), drapeau allumé ou non.
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		resetHiredAtLoad(player)
	end)
	for _, player in Players:GetPlayers() do
		if hiredAtLoad[player] == nil and PlayerDataService.GetProfile(player) ~= nil then
			resetHiredAtLoad(player)
		end
	end
	CrewService.CrewChanged:Connect(onCrewChanged)
	-- DEC-145 : réparation jouée -> ordre de la cinématique envoyé (HeritageCinematic.Repair).
	HeritageCinematic.Repaired:Connect(function(player: Player)
		if not NewStartLayout.IsOn() then
			return
		end
		local state = stateOf(player)
		state.fired = true
		state.reason = "Bolt"
		state.cineAt = os.clock()
		-- Repli : cinématiques désactivées dans les Paramètres : la réparation accorde le téléski tout de suite.
		local settings = SettingsService.Get(player)
		if settings and settings.cinematics == SettingsTypes.Enums.Cinematics.Off then
			state.acked = true
		end
		-- Nouvelle boucle du début (Features.HandsOnStart éteint par défaut) : aucune cinématique n'est lancée à la
		-- réparation, donc aucun accusé à attendre : le téléski est accordé dès que la piste existe (essais toutes les 2 s).
		if FeatureGate.IsOn("HandsOnStart", player) then
			state.acked = true
		end
		local what = if FeatureGate.IsOn("HandsOnStart", player)
			then "boucle à la main : téléski accordé dès que la piste existe"
			else "cinématique « L'héritage » lancée (DEC-145)"
		print(`[NewStart] {player.UserId} : téléski réparé, {what}`)
		local ok, err = pcall(check, player)
		if not ok then
			warn(`[NewStart] {err}`)
		end
	end)
	-- Lot 4 : fin de la cinématique « L'héritage » (accusé du client : finie, passée ou désactivée) -> téléski accordé.
	CinematicService.SeenReceived:Connect(function(player: Player, id: string)
		if id ~= HeritageConfig.SeenId or not NewStartLayout.IsOn() then
			return
		end
		stateOf(player).acked = true
		local ok, err = pcall(check, player)
		if not ok then
			warn(`[NewStart] {err}`)
		end
	end)
	ValleyService.ValleyOccupied:Connect(function(player: Player, index: number)
		local ok, err = pcall(buildPlaza, player, index)
		if not ok then
			warn(`[NewStart] décor de la place : {err}`)
		end
	end)
	ValleyService.ValleyReleased:Connect(function(player: Player)
		clearPlaza(player)
	end)
	for _, player in Players:GetPlayers() do
		local index = ValleyService.GetValleyIndex(player)
		if index and ValleyService.IsOccupiedBy(player) then
			pcall(buildPlaza, player, index)
		end
	end
	task.spawn(function()
		while true do
			task.wait(TICK_SECONDS)
			local on = NewStartLayout.IsOn()
			for _, player in Players:GetPlayers() do
				if on then
					local ok, err = pcall(check, player)
					if not ok then
						warn(`[NewStart] {err}`)
					end
				end
				-- DEC-145 : réparation proposée après le café (attribut HeritageBoltPending) ; drapeau changé en Studio :
				-- règle de la plaque TBar6 reprise.
				local okBolt, errBolt = pcall(HeritageCinematic.RefreshPending, player)
				if not okBolt then
					warn(`[NewStart] réparation du téléski : {errBolt}`)
				end
				publishGoal(player) -- éteint : attribut retiré
			end
		end
	end)
end

return NewStartService
