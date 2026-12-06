--!strict
-- HudController : relie les attributs répliqués du joueur et le Remote EconomyFeedback à la vue HudView. Propriétaire : ui-ux-designer (contrôleur du HUD, relecture lead-luau-developer).
-- Lecture seule : le serveur décide de tout (solde, revenu, achats, gain hors ligne) ; ce contrôleur ne fait que
-- valider la FORME des données reçues puis les mettre en texte. Il n'envoie aucune requête au serveur.
-- Contrat : src/shared/Types/ClientContract.luau et docs/TECHNICAL_ARCHITECTURE.md §8. Écran : docs/ui/HUD.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local Net = require(Shared:WaitForChild("Net"))

local UI = script.Parent.Parent:WaitForChild("UI")
local HudView = require(UI:WaitForChild("HudView"))
local Strings = require(UI:WaitForChild("Strings"))

local PlayerAttributes = ClientContract.PlayerAttributes
local LOADED = "Loaded" -- ClientContract.DataState
local WELCOME_DELAY = 0.75 -- secondes

local HudController = {}

local localPlayer: Player
local view: HudView.HudView? = nil
local loaded = false
local lastIncome: number? = nil
local welcomeShown = false

local function isFiniteNumber(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function readNumber(attribute: string): number?
	local value = localPlayer:GetAttribute(attribute)
	if isFiniteNumber(value) then
		return value :: number
	end
	return nil
end

local function elementName(elementId: unknown): string?
	if typeof(elementId) ~= "string" then
		return nil
	end
	local element = Economy.Elements[elementId]
	return if element then element.DisplayName else nil
end

local function renderBalance()
	local hud = view
	if hud == nil or not loaded then
		return
	end
	local euros = readNumber(PlayerAttributes.Euros)
	hud:SetBalanceText(if euros then Format.Euros(euros) else Strings.Loading)
end

local function renderIncome()
	local hud = view
	if hud == nil or not loaded then
		return
	end
	local income = readNumber(PlayerAttributes.IncomePerMinute)
	if income == nil then
		hud:SetIncomeText("", false)
		return
	end
	local increased = lastIncome ~= nil and income > (lastIncome :: number)
	lastIncome = income
	hud:SetIncomeText(`+{Format.Euros(income)}{Strings.IncomeSuffix}`, increased)
end

-- Message de bienvenue : au plus une fois par session, seulement si le serveur a versé un gain hors ligne.
local function tryWelcome()
	local hud = view
	if hud == nil or welcomeShown or not loaded then
		return
	end
	local amount = readNumber(PlayerAttributes.OfflineEarnings)
	if amount == nil or amount <= 0 then
		return
	end
	welcomeShown = true
	-- Court délai : laisse arriver OfflineSeconds (posé juste après) et le décor avant d'afficher la carte.
	task.delay(WELCOME_DELAY, function()
		local finalAmount = readNumber(PlayerAttributes.OfflineEarnings) or amount
		local seconds = readNumber(PlayerAttributes.OfflineSeconds)
		local note = if seconds and seconds > 0
			then Strings.Fill(Strings.WelcomeNote, { duration = Strings.Duration(seconds) })
			else nil
		hud:ShowWelcome(
			Strings.WelcomeTitle,
			Strings.Fill(Strings.WelcomeBody, { amount = Format.Euros(finalAmount) }),
			note,
			Strings.WelcomeButton
		)
	end)
end

local function renderState()
	local hud = view
	if hud == nil then
		return
	end
	loaded = localPlayer:GetAttribute(PlayerAttributes.DataState) == LOADED
	if not loaded then
		lastIncome = nil
		hud:SetLoading(Strings.Loading, Strings.LoadingDetail)
		return
	end
	renderBalance()
	renderIncome()
	tryWelcome()
end

-- Données réseau = non fiables : on vérifie la forme avant tout affichage ; un message invalide est ignoré.
local function onFeedback(payload: unknown)
	local hud = view
	if hud == nil or typeof(payload) ~= "table" then
		return
	end
	local message = payload :: { [string]: unknown }
	if message.kind == "Purchased" then
		if not isFiniteNumber(message.cost) then
			return
		end
		local title = Strings.Fill(Strings.PurchasedTitle, { cost = Format.Euros(-(message.cost :: number)) })
		local name = elementName(message.elementId)
		local detail = Strings.PurchasedFallback
		if name and isFiniteNumber(message.level) then
			detail = Strings.Fill(Strings.PurchasedDetail, {
				element = name,
				level = tostring(math.floor(message.level :: number)),
			})
		end
		hud:ShowToast("Success", title, detail)
	elseif message.kind == "InsufficientFunds" then
		if not isFiniteNumber(message.missing) or (message.missing :: number) <= 0 then
			return
		end
		local title = Strings.Fill(Strings.InsufficientTitle, { missing = Format.Euros(message.missing :: number) })
		local detail: string? = nil
		local seconds = message.secondsToAfford
		if isFiniteNumber(seconds) and (seconds :: number) > 0 then
			detail = Strings.Fill(Strings.InsufficientEta, { duration = Strings.Duration(seconds :: number) })
		elseif isFiniteNumber(message.cost) then
			detail = Strings.Fill(Strings.InsufficientNoEta, { cost = Format.Euros(message.cost :: number) })
		end
		hud:ShowToast("Error", title, detail)
	end
end

function HudController.Init()
	localPlayer = Players.LocalPlayer
end

function HudController.Start()
	local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui
	view = HudView.new(playerGui)

	localPlayer:GetAttributeChangedSignal(PlayerAttributes.DataState):Connect(renderState)
	localPlayer:GetAttributeChangedSignal(PlayerAttributes.Euros):Connect(renderBalance)
	localPlayer:GetAttributeChangedSignal(PlayerAttributes.IncomePerMinute):Connect(renderIncome)
	localPlayer:GetAttributeChangedSignal(PlayerAttributes.OfflineEarnings):Connect(tryWelcome)
	renderState()

	-- Net attend le Remote jusqu'à 10 s puis lève une erreur : le HUD du solde reste fonctionnel sans les toasts.
	local ok, err = pcall(Net.OnClientEvent, ClientContract.FeedbackRemote, onFeedback)
	if not ok then
		warn(`[HudController] Retours d'achat indisponibles : {err}`)
	end
end

return HudController
