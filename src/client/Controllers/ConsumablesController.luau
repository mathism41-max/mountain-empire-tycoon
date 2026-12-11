--!strict
-- ConsumablesController : objets à lancer hors du sac (potions, aurore offerte ou possédée ; DEC-136 point 2, QA-B3) : intention Use(itemId) -> Remote ConsumableUse, réponse ActionResult -> signal Result, vue (view-model) des potions, minuteurs, aurore et radio lue dans les attributs du serveur. Aucun écran : l'interface (ui-ux) se branche dessus. Propriétaire : lead-luau-developer.
--
-- Contrat : Types/Consumables (codes de refus, vue). Règles de la vue : Utilities/ConsumableViewRules (mêmes règles que
-- le serveur, PotionRules / AuroraRules). Serveur : Services/ItemsV7Service, Services/ChestBonusService (AuroraGift).
-- ÉTEINT tant que le serveur ne publie pas PotionCharges (Features.ItemsV7 ou dérogation « ItemsV7On ») : la vue dit
-- available = false et Use refuse "Unavailable" sans rien envoyer.
-- Sécurité : le client n'envoie qu'un identifiant de la liste fermée ; une demande à la fois (réponse ou 5 s) ; le seau
-- de Net (2 jetons, 0,5/s) et toutes les règles restent côté serveur.
--
-- API :
--   ConsumablesController.Use(itemId): (boolean, string?, number?)  -- envoyée ? sinon refus local et secondes d'attente
--   ConsumablesController.GetView(): Consumables.ViewModel             -- vue à l'instant (heure serveur)
--   ConsumablesController.Now(): number                                -- heure serveur (comptes à rebours)
--   ConsumablesController.IsPending(): boolean
--   ConsumablesController.Changed: Signal<ViewModel>      -- charges, effet qui commence ou finit, aurore, radio
--   ConsumablesController.Result: Signal<UseResult>       -- réponse du serveur (ou "Pending" expiré : ok = false)
--   ConsumablesController.RadioGifted: Signal<number>     -- don de la radio (heure serveur), une fois par session

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local ClientContract = require(Types:WaitForChild("ClientContract"))
local ConsumableViewRules = require(Utilities:WaitForChild("ConsumableViewRules"))
local Consumables = require(Types:WaitForChild("Consumables"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Signal = require(Utilities:WaitForChild("Signal"))

type ViewModel = Consumables.ViewModel
type UseResult = Consumables.UseResult

local PATTR = ClientContract.PlayerAttributes
local WATTR = ClientContract.WorldAttributes
local PENDING_SECONDS = 5 -- sans réponse : la demande est oubliée (le serveur répond toujours, même "Busy")
local RADIO_RECENT_SECONDS = 300 -- don de la radio fêté au démarrage s'il date de moins de 5 min
local PLAYER_ATTRIBUTES = {
	PATTR.PotionCharges,
	PATTR.CocoaEnds,
	PATTR.SpeedPotionEnds,
	PATTR.PosterEnds,
	PATTR.AuroraNext,
	PATTR.AuroraOwned,
	PATTR.AuroraGift,
	PATTR.RadioOwned,
	PATTR.RadioGiftAt,
	PATTR.SpendFactor,
}
local WORLD_ATTRIBUTES = { WATTR.AuroraUntil, WATTR.AuroraCalmUntil, WATTR.AuroraOwner }

local player = Players.LocalPlayer

local ConsumablesController = {}

ConsumablesController.Changed = Signal.new() :: Signal.Signal<ViewModel>
ConsumablesController.Result = Signal.new() :: Signal.Signal<UseResult>
ConsumablesController.RadioGifted = Signal.new() :: Signal.Signal<number>

local pendingItem: string? = nil
local pendingSince = 0
local lastKey = ""
local refreshQueued = false
local radioCelebrated: number? = nil

function ConsumablesController.Now(): number
	return Workspace:GetServerTimeNow()
end

local function snapshot(): Consumables.Snapshot
	return {
		potionCharges = player:GetAttribute(PATTR.PotionCharges),
		cocoaEnds = player:GetAttribute(PATTR.CocoaEnds),
		speedEnds = player:GetAttribute(PATTR.SpeedPotionEnds),
		posterEnds = player:GetAttribute(PATTR.PosterEnds),
		auroraNext = player:GetAttribute(PATTR.AuroraNext),
		auroraOwned = player:GetAttribute(PATTR.AuroraOwned),
		auroraGift = player:GetAttribute(PATTR.AuroraGift),
		radioOwned = player:GetAttribute(PATTR.RadioOwned),
		radioGiftAt = player:GetAttribute(PATTR.RadioGiftAt),
		spendFactor = player:GetAttribute(PATTR.SpendFactor),
		skyUntil = Workspace:GetAttribute(WATTR.AuroraUntil),
		skyCalmUntil = Workspace:GetAttribute(WATTR.AuroraCalmUntil),
		skyOwner = Workspace:GetAttribute(WATTR.AuroraOwner),
	}
end

function ConsumablesController.GetView(): ViewModel
	return ConsumableViewRules.Build(snapshot(), ConsumablesController.Now())
end

function ConsumablesController.IsPending(): boolean
	return pendingItem ~= nil and os.clock() - pendingSince < PENDING_SECONDS
end

-- Vue reconstruite ; Changed seulement si la clé (hors comptes à rebours) change.
local function refresh()
	refreshQueued = false
	local view = ConsumablesController.GetView()
	local key = ConsumableViewRules.Key(view)
	if key ~= lastKey then
		lastKey = key
		ConsumablesController.Changed:Fire(view)
	end
end

local function queueRefresh()
	if not refreshQueued then
		refreshQueued = true
		task.defer(refresh)
	end
end

-- Don de la radio (RadioGiftAt, posé une fois pendant la session du don) : fêté une seule fois.
local function checkRadioGift(startup: boolean)
	local at = player:GetAttribute(PATTR.RadioGiftAt)
	if typeof(at) ~= "number" or at <= 0 or at == radioCelebrated then
		return
	end
	if startup and ConsumablesController.Now() - at > RADIO_RECENT_SECONDS then
		radioCelebrated = at -- don ancien (reconnexion tardive) : pas de fête rejouée
		return
	end
	radioCelebrated = at
	ConsumablesController.RadioGifted:Fire(at)
end

-- Intention : lancer `itemId` ("PotionLuckCocoa" | "PotionSpeed" | "PosterAdvert" | "SkyAurora"). Renvoie (envoyée,
-- refus local?, secondes d'attente?). La réponse du serveur arrive par Result.
function ConsumablesController.Use(itemId: string): (boolean, string?, number?)
	if ConsumablesController.IsPending() then
		return false, "Pending", nil
	end
	local ok, refusal, wait = ConsumableViewRules.Check(ConsumablesController.GetView(), itemId)
	if not ok then
		return false, refusal, if wait > 0 then wait else nil
	end
	pendingItem = itemId
	pendingSince = os.clock()
	Net.FireServer(Network.Names.ConsumableUse, itemId)
	return true, nil, nil
end

local function onActionResult(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local raw = payload :: { [string]: any }
	if raw.action ~= "ConsumableUse" then
		return
	end
	pendingItem = nil
	local result: UseResult = {
		item = if typeof(raw.item) == "string" then raw.item else nil,
		ok = raw.ok == true,
		error = if typeof(raw.error) == "string" then raw.error else nil,
		endsAt = if typeof(raw.endsAt) == "number" then raw.endsAt else nil,
		waitSeconds = if typeof(raw.waitSeconds) == "number" then raw.waitSeconds else nil,
	}
	ConsumablesController.Result:Fire(result)
	queueRefresh()
end

function ConsumablesController.Init() end

function ConsumablesController.Start()
	for _, name in PLAYER_ATTRIBUTES do
		player:GetAttributeChangedSignal(name):Connect(queueRefresh)
	end
	for _, name in WORLD_ATTRIBUTES do
		Workspace:GetAttributeChangedSignal(name):Connect(queueRefresh)
	end
	player:GetAttributeChangedSignal(PATTR.RadioGiftAt):Connect(function()
		checkRadioGift(false)
	end)
	Net.OnClientEvent(Network.Names.ActionResult, onActionResult)
	checkRadioGift(true)
	refresh()
	-- 1 Hz : un effet qui finit, une recharge qui revient ou un ciel qui se calme changent la vue sans attribut ; une
	-- demande restée sans réponse est oubliée. Coût : une vue de 3 potions par seconde, aucun Instance créé.
	task.spawn(function()
		while true do
			task.wait(1)
			if pendingItem ~= nil and not ConsumablesController.IsPending() then
				local item = pendingItem
				pendingItem = nil
				ConsumablesController.Result:Fire({ item = item, ok = false, error = "Pending" })
			end
			refresh()
		end
	end)
end

return ConsumablesController
