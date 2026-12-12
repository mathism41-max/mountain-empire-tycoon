--!strict
-- SceneEarningsController : bilan « +X € pendant la scène » à la fin de « L'héritage » (DEC-163, audit des débuts : la scène ne coupe pas l'argent). Propriétaire : lead-luau-developer.
--
-- Règles :
-- - Affichage seulement : le montant vient du serveur (ProgressEvent « SceneEarnings », Services/HeritageCinematic :
--   crédits réellement versés entre l'ordre de la cinématique et l'accusé de fin, DÉJÀ dans le solde). Aucune Remote
--   envoyée. Rien pour 0 ou une valeur invalide (Utilities/SceneEarningsRules.ShouldShow ; le serveur n'envoie pas 0).
-- - Effets EXISTANTS, aucun son nouveau : pièce qui vole vers l'argent (UI/RefonteHud.FlyCoin : son « CoinLand » et
--   « +X € » au solde ; « réduire les mouvements » géré par UI/Motion) + message « +X € pendant la scène » (UI/Notices,
--   famille Money, affiché sur-le-champ). FlyCoin compte le montant comme « expliqué » : le « +x € » automatique du
--   solde ne le remontre pas une 2e fois.
-- - Montré après la fin de la scène : on attend que CinematicController ne joue plus et que le HUD soit revenu
--   (WAIT_SECONDS au plus ; l'accusé part à la fin, la réponse arrive un aller-retour plus tard, HUD déjà rendu).
-- - Textes : Strings.Cinematic.Heritage.SceneEarnings (anglais : Strings.CinematicEnglish, Config/CinematicShots.Language).
--
-- API : aucune (Init / Start).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CinematicShots = require(Shared:WaitForChild("Config"):WaitForChild("CinematicShots"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))
local SceneEarningsRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SceneEarningsRules"))

local UI = script.Parent.Parent:WaitForChild("UI")
local Notices = require(UI:WaitForChild("Notices"))
local Strings = require(UI:WaitForChild("Strings"))

local CinematicController = require(script.Parent:WaitForChild("CinematicController"))

local WAIT_SECONDS = 3 -- attente maximale de la fin de la scène et du retour du HUD
local POLL_SECONDS = 0.1
local COIN_DROP = 220 -- px sous le solde : départ de la pièce (au milieu de l'écran, sous la bande du haut)
local FALLBACK_FR = "+{amount} pendant la scène"
local FALLBACK_EN = "+{amount} during the scene"

local SceneEarningsController = {}

-- UI/RefonteHud chargé à la demande (module d'interface d'ui-ux, déjà requis par l'orchestrateur Refonte).
local function hud(): any?
	local module = UI:FindFirstChild("RefonteHud")
	if module == nil or not module:IsA("ModuleScript") then
		return nil
	end
	local ok, result = pcall(require, module)
	return if ok then result else nil
end

local function template(): string
	local english = CinematicShots.Language == "EN"
	local group = if english then (Strings :: any).CinematicEnglish else (Strings :: any).Cinematic
	local heritage = if typeof(group) == "table" then group.Heritage else nil
	local value = if typeof(heritage) == "table" then heritage.SceneEarnings else nil
	if typeof(value) == "string" and value ~= "" then
		return value
	end
	return if english then FALLBACK_EN else FALLBACK_FR
end

local function hidden(refonte: any?): boolean
	if refonte == nil or typeof(refonte.IsHidden) ~= "function" then
		return false
	end
	local ok, value = pcall(refonte.IsHidden)
	return ok and value == true
end

local function show(cents: number)
	local refonte = hud()
	local deadline = os.clock() + WAIT_SECONDS
	while (CinematicController.IsPlaying() or hidden(refonte)) and os.clock() < deadline do
		task.wait(POLL_SECONDS)
	end
	-- Pièce vers l'argent (son et « +X € » existants) : seulement si le cadre du solde est à l'écran.
	if refonte and typeof(refonte.BalanceGui) == "function" and typeof(refonte.FlyCoin) == "function" then
		local okGui, balance = pcall(refonte.BalanceGui)
		if okGui and typeof(balance) == "Instance" and balance:IsA("GuiObject") and balance.AbsoluteSize.X > 0 then
			local from = balance.AbsolutePosition
				+ Vector2.new(balance.AbsoluteSize.X / 2, balance.AbsoluteSize.Y + COIN_DROP)
			local okFly, err = pcall(refonte.FlyCoin, from, cents)
			if not okFly then
				warn(`[SceneEarnings] pièce : {err}`)
			end
		end
	end
	Notices.Toast(Strings.Fill(template(), { amount = Format.Money(cents) }), {
		key = "SceneEarnings",
		priority = Notices.Priority.Money,
		kind = "Money",
		immediate = true,
	})
	print(`[SceneEarnings] bilan de la scène : +{cents}`)
end

local function onProgress(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local event = payload :: any
	if event.kind ~= "SceneEarnings" or not SceneEarningsRules.ShouldShow(event.cents) then
		return
	end
	local cents = math.floor(event.cents)
	task.spawn(function()
		local ok, err = pcall(show, cents)
		if not ok then
			warn(`[SceneEarnings] {err}`)
		end
	end)
end

function SceneEarningsController.Init() end

function SceneEarningsController.Start()
	local ok, err = pcall(Net.OnClientEvent, Network.Names.ProgressEvent, onProgress)
	if not ok then
		warn(`[SceneEarnings] ProgressEvent non suivi : {err}`)
	end
end

return SceneEarningsController
