--!strict
-- EveningSkyController : lumière des soirs orangés et violets (DEC-105) et de l'aurore boréale (COFFRES_V7 §4), côté client ; affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Lit les attributs de Workspace posés par le serveur (ClientContract.WorldAttributes : Evening, AuroraUntil ;
--   Services/EveningService, Services/ItemsV7Service). Absents (drapeaux éteints) : rien n'est posé, ciel inchangé.
-- - Un ColorCorrectionEffect propre « MET_EveningTint » (teinte seulement), posé PAR-DESSUS l'éclairage jour / nuit
--   (LightingController) et le filtre d'image (DEC-104, « MET_ImageGrade ») : les deux effets se multiplient, aucun
--   n'écrase l'autre. Transitions très fondues (Config/Evenings.Light.FadeSeconds), jamais de saut.
-- - Confort : « réduire les flashs » ou effets visuels réduits -> teinte deux fois plus douce et fondu deux fois plus
--   long. Aucun mouvement de caméra, aucune particule (budget PS5 et mobile : un seul effet, mis à jour au changement).
-- - Couleurs : planches 124 à 132 (couchant) pour l'orangé et le violet ; aurore : vert d'eau léger (planche à venir).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Evenings = require(Shared:WaitForChild("Config"):WaitForChild("Evenings"))

local SettingsController = require(script.Parent:WaitForChild("SettingsController"))

local WATTR = ClientContract.WorldAttributes
local EFFECT_NAME = "MET_EveningTint"
local AURORA_TINT = Color3.fromRGB(196, 255, 228)
local AURORA_STRENGTH = 0.25
local WHITE = Color3.new(1, 1, 1)

local EveningSkyController = {}

local tween: Tween? = nil
local lastTarget: Color3? = nil

local function effect(): ColorCorrectionEffect
	local existing = Lighting:FindFirstChild(EFFECT_NAME)
	if existing and existing:IsA("ColorCorrectionEffect") then
		return existing
	end
	local created = Instance.new("ColorCorrectionEffect")
	created.Name = EFFECT_NAME
	created.TintColor = WHITE
	created.Enabled = false
	created.Parent = Lighting
	return created
end

local function gentle(): boolean
	local ok, settings = pcall(SettingsController.Get)
	if not ok or typeof(settings) ~= "table" then
		return false
	end
	local comfort = (settings :: any).comfort
	return typeof(comfort) == "table" and (comfort.reduceFlashes == true or comfort.visualEffects == 2)
end

-- Teinte visée : aurore d'abord (plus rare), sinon le soir en cours, sinon blanc (aucun effet).
local function target(): Color3
	local now = Workspace:GetServerTimeNow()
	local scale = if gentle() then 0.5 else 1
	local auroraUntil = Workspace:GetAttribute(WATTR.AuroraUntil)
	if typeof(auroraUntil) == "number" and auroraUntil > now then
		return WHITE:Lerp(AURORA_TINT, AURORA_STRENGTH * scale)
	end
	local evening = Workspace:GetAttribute(WATTR.Evening)
	local light = Evenings.Light
	if evening == "Orange" then
		return WHITE:Lerp(light.OrangeTint, light.TintStrength * scale)
	elseif evening == "Purple" then
		return WHITE:Lerp(light.PurpleTint, light.TintStrength * scale)
	end
	return WHITE
end

local function apply()
	local goal = target()
	if lastTarget ~= nil and (lastTarget :: Color3) == goal then
		return
	end
	lastTarget = goal
	local fx = effect()
	if tween then
		tween:Cancel()
	end
	fx.Enabled = true
	local seconds = Evenings.Light.FadeSeconds * (if gentle() then 2 else 1)
	local created = TweenService:Create(
		fx,
		TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
		{ TintColor = goal }
	)
	tween = created
	created.Completed:Connect(function(state: Enum.PlaybackState)
		if state == Enum.PlaybackState.Completed and goal == WHITE and tween == created then
			fx.Enabled = false -- blanc : effet coupé (aucun coût)
		end
	end)
	created:Play()
end

function EveningSkyController.Init() end

function EveningSkyController.Start()
	for _, name in { WATTR.Evening, WATTR.AuroraUntil } do
		Workspace:GetAttributeChangedSignal(name):Connect(apply)
	end
	SettingsController.Changed:Connect(function()
		lastTarget = nil
		apply()
	end)
	-- La fin de l'aurore n'est pas un changement d'attribut : relecture lente (aucun travail par image).
	task.spawn(function()
		while true do
			apply()
			task.wait(2)
		end
	end)
end

return EveningSkyController
