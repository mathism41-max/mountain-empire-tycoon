--!strict
-- SpeedController : vitesse ×2 du début (DEC-071 point 3, lot U0-A) côté client : API simple pour le bouton du HUD (ui-ux), état observable lu sur les attributs posés par le serveur, intention EarlySpeedSet limitée en fréquence. Propriétaire : lead-luau-developer.
--
-- - Gratuite, activable et désactivable à volonté tant que le premier outil de déplacement n'est pas débloqué
--   (Config/Movement.EarlySpeedUntil ; aujourd'hui toujours disponible). Le SERVEUR décide (Services/MovementService :
--   disponibilité, vitesse ×2 bornée, montée douce) ; ce module n'écrit jamais WalkSpeed.
-- - État : attributs Player EarlySpeedOn / EarlySpeedAvailable (ClientContract), relus à chaque changement ->
--   signal Changed. Une demande partie et pas encore confirmée est gardée (`pending`) pour qu'un second appui rapide
--   donne l'état attendu.
-- - Réseau : au plus un envoi toutes les Config/Movement.EarlySpeedSendInterval s (0,5 ; seau serveur 4, 2 / s) ;
--   un appui trop rapide est ignoré (Toggle renvoie false).
-- - Entrée TEMPORAIRE de test (en attendant le bouton du HUD de l'ui-ux) : action SpeedToggle de Config/InputActions
--   (contexte Explore : manette L1, clavier G).
--
-- API :
--   SpeedController.Toggle(): boolean                 -- demande l'état inverse ; false si refusé localement
--   SpeedController.Set(on: boolean): boolean          -- demande un état précis ; false si refusé localement
--   SpeedController.IsOn(): boolean                    -- état du serveur (×2 du début actif)
--   SpeedController.IsAvailable(): boolean             -- encore disponible (outil pas débloqué)
--   SpeedController.Changed : Signal<(on: boolean, available: boolean)>
--   SpeedController.SetInputGate(gate: (() -> boolean)?) -- porte de la touche (UI/Refonte, ajout ui-ux U1-UI-2)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Movement = require(Shared:WaitForChild("Config"):WaitForChild("Movement"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))

local InputController = require(script.Parent:WaitForChild("InputController"))

local ATTR = ClientContract.PlayerAttributes

local player = Players.LocalPlayer

local SpeedController = {}

SpeedController.Changed = Signal.new() :: Signal.Signal<boolean, boolean>

local PENDING_SECONDS = 2 -- au-delà, une demande sans réponse (refusée, jetée par le seau) est oubliée

local pending: boolean? = nil -- demande envoyée, pas encore reflétée par l'attribut du serveur
local lastSentAt = -math.huge
-- Porte de la touche SpeedToggle (ajout ui-ux, lot U1-UI-2, à relire par le Lead) : posée par UI/Refonte
-- (Refonte.CanToggleSpeed) ; faux = touche ignorée (cinématique, fenêtre de la refonte dont le carrousel qui lit aussi
-- L1, Paramètres, gel, construction, dameuse). Absente : comportement d'origine.
local inputGate: (() -> boolean)? = nil

function SpeedController.SetInputGate(gate: (() -> boolean)?)
	inputGate = gate
end

function SpeedController.IsOn(): boolean
	return player:GetAttribute(ATTR.EarlySpeedOn) == true
end

function SpeedController.IsAvailable(): boolean
	-- Attribut absent (serveur pas encore prêt) : considéré disponible ; le serveur tranche de toute façon.
	return player:GetAttribute(ATTR.EarlySpeedAvailable) ~= false
end

function SpeedController.Set(on: boolean): boolean
	if on and not SpeedController.IsAvailable() then
		return false
	end
	local now = os.clock()
	if now - lastSentAt < Movement.EarlySpeedSendInterval then
		return false
	end
	lastSentAt = now
	pending = on
	Net.FireServer(Network.Names.EarlySpeedSet, on)
	return true
end

function SpeedController.Toggle(): boolean
	local fresh = pending ~= nil and os.clock() - lastSentAt < PENDING_SECONDS
	local current = if fresh and pending ~= nil then pending else SpeedController.IsOn()
	return SpeedController.Set(not current)
end

local function onAttributeChanged()
	pending = nil
	SpeedController.Changed:Fire(SpeedController.IsOn(), SpeedController.IsAvailable())
end

function SpeedController.Init() end

function SpeedController.Start()
	player:GetAttributeChangedSignal(ATTR.EarlySpeedOn):Connect(onAttributeChanged)
	player:GetAttributeChangedSignal(ATTR.EarlySpeedAvailable):Connect(onAttributeChanged)
	-- Entrée temporaire de test (bouton du HUD à venir, ui-ux).
	local action = InputController.GetAction("SpeedToggle")
	if action then
		action.Pressed:Connect(function()
			local gate = inputGate
			if gate ~= nil and not gate() then
				return
			end
			SpeedController.Toggle()
		end)
	end
end

return SpeedController
