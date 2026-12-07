--!strict
-- DistantViewController : rendu lointain côté client (brume de l'Atmosphere selon le préréglage graphique et le niveau Roblox ; ruban des pistes relevé de loin). Propriétaire : lead-luau-developer.
--
-- Affichage seulement, chez ce client : aucune Remote, aucun effet sur la simulation, l'économie ou la construction.
-- Règles pures : Utilities/DistantViewRules ; valeurs : Config/DistantView ; docs/TechnicalArchitecture.md §8 nonies.
--
-- Brume : modifie Density, Offset, Haze et Glare de l'Atmosphere de Lighting (créée par tools/studio/BuildMountain ;
-- absente : rien n'est fait, jamais créée ici). Recalculée au chargement des réglages, à chaque réglage accepté
-- (SettingsController.Changed) et quand le joueur change son niveau graphique Roblox (lu, jamais modifié).
-- Profil appliqué visible en attribut : Atmosphere.MET_DistantViewProfile, et sur ce module (AtmosphereProfile,
-- AtmosphereLevel, RobloxQuality : 0 = Automatique).
-- Calibrage en Studio seulement : attribut booléen Lighting.MET_ManualAtmosphere = true -> le contrôleur ne touche
-- plus l'Atmosphere (on règle ses propriétés à la main dans la vue client) ; remis à false -> profil réappliqué.
--
-- Ruban : les bandes et bourrelets portent le tag Config/DistantView.RibbonTag (posé par TrackModels.CreateSlope au
-- serveur, répliqué). Une passe toutes les RibbonCheckInterval s mesure la distance caméra -> pièce et, si la bande
-- de distance change, relève la pièce (bande : épaissie vers le haut, dessous fixe ; bourrelet : déplacé du même
-- relèvement). Seulement chez ce client ; la pièce reprend sa forme serveur si elle est déchargée puis rechargée.
-- Compteurs sur ce module : RibbonParts (suivies), RibbonLifted (relevées).

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DistantView = require(Shared:WaitForChild("Config"):WaitForChild("DistantView"))
local DistantViewRules = require(Shared:WaitForChild("Utilities"):WaitForChild("DistantViewRules"))

local SettingsController = require(script.Parent:WaitForChild("SettingsController"))

local MANUAL_ATTRIBUTE = "MET_ManualAtmosphere"
local PROFILE_ATTRIBUTE = "MET_DistantViewProfile"
local STRIP_PREFIX = "Strip_" -- nom des bandes du ruban (TrackModels) ; les autres pièces taguées sont des bourrelets

type RibbonEntry = {
	part: BasePart,
	baseCFrame: CFrame,
	baseSize: Vector3,
	isStrip: boolean,
	band: number,
}

local DistantViewController = {}

local ribbonEntries: { [BasePart]: RibbonEntry } = {}
local ribbonCount = 0
local liftedCount = 0

-- Niveau graphique Roblox enregistré : 1..10, nil = Automatique ou illisible.
local function robloxQuality(): number?
	local ok, level = pcall(function(): any
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel
	end)
	if not ok or typeof(level) ~= "EnumItem" then
		return nil
	end
	local value = (level :: EnumItem).Value
	return if value >= 1 then value else nil
end

local function manualInStudio(): boolean
	return RunService:IsStudio() and Lighting:GetAttribute(MANUAL_ATTRIBUTE) == true
end

local function applyAtmosphere()
	if not DistantView.ApplyAtmosphere or manualInStudio() then
		return
	end
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere == nil then
		return
	end
	local quality = robloxQuality()
	local level = DistantViewRules.AtmosphereLevel(SettingsController.Get(), quality)
	local profile = DistantViewRules.Profile(level)
	atmosphere.Density = profile.Density
	atmosphere.Offset = profile.Offset
	atmosphere.Haze = profile.Haze
	atmosphere.Glare = profile.Glare
	atmosphere:SetAttribute(PROFILE_ATTRIBUTE, profile.Name)
	script:SetAttribute("AtmosphereProfile", profile.Name)
	script:SetAttribute("AtmosphereLevel", level)
	script:SetAttribute("RobloxQuality", quality or 0)
end

-- ===== Ruban des pistes =====

local function setLift(entry: RibbonEntry, lift: number)
	local part = entry.part
	if entry.isStrip then
		-- Dessus relevé de `lift` le long de l'axe vertical de la bande, dessous inchangé.
		part.Size = entry.baseSize + Vector3.new(0, lift, 0)
		part.CFrame = entry.baseCFrame * CFrame.new(0, lift / 2, 0)
	else
		part.CFrame = entry.baseCFrame + entry.baseCFrame.UpVector * lift
	end
end

local function onRibbonAdded(instance: Instance)
	if not instance:IsA("BasePart") or ribbonEntries[instance] ~= nil then
		return
	end
	ribbonEntries[instance] = {
		part = instance,
		baseCFrame = instance.CFrame,
		baseSize = instance.Size,
		isStrip = string.sub(instance.Name, 1, #STRIP_PREFIX) == STRIP_PREFIX,
		band = 1,
	}
	ribbonCount += 1
end

local function onRibbonRemoved(instance: Instance)
	if not instance:IsA("BasePart") then
		return
	end
	local entry = ribbonEntries[instance]
	if entry == nil then
		return
	end
	if entry.band > 1 then
		liftedCount -= 1
	end
	ribbonEntries[instance] = nil
	ribbonCount -= 1
end

local function updateRibbons()
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local eye = camera.CFrame.Position
	for _, entry in ribbonEntries do
		local distance = (entry.baseCFrame.Position - eye).Magnitude
		local band = DistantViewRules.RibbonBand(distance, entry.band)
		if band ~= entry.band then
			if entry.band > 1 then
				liftedCount -= 1
			end
			if band > 1 then
				liftedCount += 1
			end
			entry.band = band
			setLift(entry, DistantViewRules.RibbonLift(band))
		end
	end
	script:SetAttribute("RibbonParts", ribbonCount)
	script:SetAttribute("RibbonLifted", liftedCount)
end

function DistantViewController.Init() end

function DistantViewController.Start()
	SettingsController.Changed:Connect(function()
		applyAtmosphere()
	end)
	pcall(function()
		UserSettings()
			:GetService("UserGameSettings")
			:GetPropertyChangedSignal("SavedQualityLevel")
			:Connect(applyAtmosphere)
	end)
	Lighting.ChildAdded:Connect(function(child: Instance)
		if child:IsA("Atmosphere") then
			applyAtmosphere()
		end
	end)
	Lighting:GetAttributeChangedSignal(MANUAL_ATTRIBUTE):Connect(applyAtmosphere)
	applyAtmosphere()

	if not DistantView.RibbonLift then
		return
	end
	CollectionService:GetInstanceAddedSignal(DistantView.RibbonTag):Connect(onRibbonAdded)
	CollectionService:GetInstanceRemovedSignal(DistantView.RibbonTag):Connect(onRibbonRemoved)
	for _, instance in CollectionService:GetTagged(DistantView.RibbonTag) do
		onRibbonAdded(instance)
	end
	-- Ordonnanceur unique du système (pas de boucle par pièce).
	task.spawn(function()
		while true do
			task.wait(DistantView.RibbonCheckInterval)
			updateRibbons()
		end
	end)
end

return DistantViewController
