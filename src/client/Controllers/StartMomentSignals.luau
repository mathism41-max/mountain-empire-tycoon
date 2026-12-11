--!strict
-- StartMomentSignals : signaux CLIENT des moments du début (DEC-155, DEC-156) pour la file unique des nouveautés : 1er cadeau prêt, cadeau ouvert, coffre de Marcel, bouton Boutique montré. Propriétaire : lead-luau-developer.
--
-- Affichage seulement : aucun état durable ici, aucune Remote. Chaque signal part UNE fois par moment et par session
-- (sauf GiftOpened, une fois par cadeau). Un écouteur branché après coup lit l'état avec les fonctions Has*.
--
-- API :
--   StartMomentSignals.FirstGiftReady : Signal<()>        -- le tout 1er cadeau est prêt (moment du besoin, serveur)
--   StartMomentSignals.GiftOpened : Signal<(number)>      -- un cadeau vient d'être ouvert (numéro = DailyStreak)
--   StartMomentSignals.MarcelChest : Signal<()>           -- coffre de bienvenue de Marcel reçu (EarlyMomentController)
--   StartMomentSignals.ShopShown : Signal<()>             -- bouton Boutique montré pour la 1re fois (UI/RefonteHud)
--   StartMomentSignals.FireMarcelChest() / FireShopShown() -- appelés par EarlyMomentController et UI/RefonteHud
--   StartMomentSignals.HasFirstGiftReady() / HasMarcelChest() / HasShopShown(): boolean
--
-- Sources : FirstGiftReady et GiftOpened lisent les attributs du joueur DailyReadyAt et DailyStreak (ClientContract) ;
-- DailyStreak ne fait que monter (CommunityService l'écoute aussi : sens inchangé).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))

local ATTR = ClientContract.PlayerAttributes

local StartMomentSignals = {}

StartMomentSignals.FirstGiftReady = Signal.new() :: Signal.Signal<()>
StartMomentSignals.GiftOpened = Signal.new() :: Signal.Signal<number>
StartMomentSignals.MarcelChest = Signal.new() :: Signal.Signal<()>
StartMomentSignals.ShopShown = Signal.new() :: Signal.Signal<()>

local firstGiftReady = false
local marcelChest = false
local shopShown = false
local lastStreak: number? = nil

function StartMomentSignals.HasFirstGiftReady(): boolean
	return firstGiftReady
end

function StartMomentSignals.HasMarcelChest(): boolean
	return marcelChest
end

function StartMomentSignals.HasShopShown(): boolean
	return shopShown
end

function StartMomentSignals.FireMarcelChest()
	if marcelChest then
		return
	end
	marcelChest = true
	StartMomentSignals.MarcelChest:Fire()
end

function StartMomentSignals.FireShopShown()
	if shopShown then
		return
	end
	shopShown = true
	StartMomentSignals.ShopShown:Fire()
end

local function number(value: unknown): number?
	if typeof(value) == "number" and value == value then
		return value
	end
	return nil
end

local function checkGift()
	local player = Players.LocalPlayer
	local streak = number(player:GetAttribute(ATTR.DailyStreak))
	local readyAt = number(player:GetAttribute(ATTR.DailyReadyAt))
	if streak == nil then
		return
	end
	if lastStreak ~= nil and streak > lastStreak then
		StartMomentSignals.GiftOpened:Fire(streak)
	end
	lastStreak = streak
	if not firstGiftReady and streak <= 0 and readyAt ~= nil and readyAt <= Workspace:GetServerTimeNow() then
		firstGiftReady = true
		StartMomentSignals.FirstGiftReady:Fire()
	end
end

function StartMomentSignals.Init() end

function StartMomentSignals.Start()
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal(ATTR.DailyStreak):Connect(checkGift)
	player:GetAttributeChangedSignal(ATTR.DailyReadyAt):Connect(checkGift)
	checkGift()
end

return StartMomentSignals
