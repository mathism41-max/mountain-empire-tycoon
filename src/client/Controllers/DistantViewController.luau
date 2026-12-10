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
--
-- Silhouette du massif près des replats du sommet (2026-12-07, Utilities/SilhouetteRules, Config/DistantView
-- .SilhouetteMask) : la silhouette maillée de l'Art (MET_Map.Horizon.MassifSilhouetteMesh) dépasse au-dessus du replat
-- creusé du grand chalet. Quand la caméra est à moins de HideRadius studs d'un replat ou de la rampe du sentier (6
-- vallées), les MeshParts dont la boîte recoupe cette zone sont masquées CHEZ CE CLIENT (LocalTransparencyModifier = 1,
-- jamais Transparency ni Parent : rien n'est écrit dans la place) ; rendues au-delà de ShowRadius. Une passe toutes les
-- CheckInterval s ; Model et Origins des vallées recherchés toutes les RescanInterval s (streaming). Studio : attribut
-- Lighting.MET_SilhouetteMaskOff = true -> tout est rendu (comparaison avant / après).
-- Compteurs sur ce module : SilhouetteParts, SilhouetteZones, SilhouetteHidden, SilhouetteNear (zones proches,
-- « V1:Plateau,V1:Ramp3 »).
-- Relief modelé relief-2 et relief-3 (DEC-062) : zones choisies PAR VALLÉE (hauteur de replat propre à chacune) par
-- SilhouetteRules.MaskZones d'après l'attribut ReliefVersion de MET_Map et celui du Model de la silhouette (relus à
-- chaque recherche) : carte modelée -> le village et la tranchée de la voie ferrée s'ajoutent ; silhouette régénérée
-- par l'Art sur le même relief -> plus aucun masquage.
-- Compteur : SilhouetteRelief (« carte|silhouette »).

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local DistantView = require(Shared:WaitForChild("Config"):WaitForChild("DistantView"))
local DistantViewRules = require(Shared:WaitForChild("Utilities"):WaitForChild("DistantViewRules"))
local ImageGradeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ImageGradeRules"))
local SilhouetteRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SilhouetteRules"))
local World = require(Shared:WaitForChild("Config"):WaitForChild("World"))

local ImageGradeController = require(script.Parent:WaitForChild("ImageGradeController"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))
-- Arène des coffres (2026-12-10) : grotte sans brume pendant la scène ; brume réappliquée à la sortie (Released).
local ArenaLight = require(script.Parent.Parent:WaitForChild("ChestArena"):WaitForChild("ArenaLight"))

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
	if not DistantView.ApplyAtmosphere or manualInStudio() or ArenaLight.IsHolding() then
		return
	end
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere == nil then
		return
	end
	local quality = robloxQuality()
	local level = DistantViewRules.AtmosphereLevel(SettingsController.Get(), quality)
	-- DEC-104 : filtre d'image choisi (moins de voile pour un rendu plus net ; « Actuel » : profil d'origine).
	local profile = ImageGradeRules.GradeAtmosphere(DistantViewRules.Profile(level), ImageGradeController.Current())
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

-- ===== Silhouette du massif près des replats du sommet =====

local MASK = DistantView.SilhouetteMask
local VATTR = ClientContract.ValleyAttributes

type MaskPart = { part: BasePart, box: SilhouetteRules.Box, hidden: boolean }
type MaskZone = { label: string, box: SilhouetteRules.Box, near: boolean }

local maskModel: Instance? = nil
local maskParts: { MaskPart } = {}
local maskZones: { MaskZone } = {}
local maskValleys: { [number]: boolean } = {}
local localZones: { [number]: { SilhouetteRules.Zone } } = {} -- par vallée (relief-3 : planchers propres à chacune)
local maskReliefKey: string? = nil -- « version de la carte|version de la silhouette » des zones en cours

local function maskOff(): boolean
	return RunService:IsStudio() and Lighting:GetAttribute(MASK.ManualAttribute) == true
end

local function setHidden(entry: MaskPart, hidden: boolean)
	if entry.hidden == hidden then
		return
	end
	entry.hidden = hidden
	if entry.part.Parent then
		entry.part.LocalTransparencyModifier = if hidden then 1 else 0
	end
end

local function findMaskModel(): Instance?
	local node: Instance? = Workspace
	for _, name in MASK.Path do
		node = if node then node:FindFirstChild(name) else nil
	end
	return node
end

-- Repère local d'une vallée (attribut OriginCFrame de ValleyService, repli : Part Origin), nil si non chargée.
local function valleyOrigin(index: number): CFrame?
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	local model = if container then container:FindFirstChild(World.ValleyPrefix .. index) else nil
	if model == nil then
		return nil
	end
	local attr = model:GetAttribute(VATTR.OriginCFrame)
	if typeof(attr) == "CFrame" then
		return attr
	end
	local part = model:FindFirstChild(World.OriginName)
	return if part and part:IsA("BasePart") then part.CFrame else nil
end

-- Recherche du Model (pièces) et des vallées pas encore connues (les Origins ne bougent jamais).
local function rescanMask()
	local model = findMaskModel()
	if model ~= maskModel or (model ~= nil and #maskParts == 0) then
		for _, entry in maskParts do
			setHidden(entry, false)
		end
		table.clear(maskParts)
		maskModel = model
		if model then
			for _, descendant in model:GetDescendants() do
				if descendant:IsA("BasePart") then
					table.insert(maskParts, {
						part = descendant,
						box = SilhouetteRules.PartBox(descendant.CFrame, descendant.Size),
						hidden = false,
					})
				end
			end
		end
	end
	-- Zones selon le relief de la carte et celui de la silhouette (relus : la carte peut arriver après le contrôleur).
	local map = Workspace:FindFirstChild(World.MapName)
	local mapRelief = if map then map:GetAttribute(World.ReliefVersionAttribute) else nil
	local meshRelief = if model then model:GetAttribute(World.ReliefVersionAttribute) else nil
	local key = `{mapRelief or World.ReliefLegacyVersion}|{meshRelief or "-"}`
	if key ~= maskReliefKey then
		maskReliefKey = key
		localZones = {}
		for index = 1, World.ValleyCount do
			localZones[index] =
				SilhouetteRules.MaskZones(World.StudsPerMeter, MASK.MarginStuds, mapRelief, meshRelief, index)
		end
		table.clear(maskZones)
		table.clear(maskValleys)
		script:SetAttribute("SilhouetteRelief", key)
	end
	for index = 1, World.ValleyCount do
		if not maskValleys[index] then
			local origin = valleyOrigin(index)
			if origin then
				maskValleys[index] = true
				for _, zone in localZones[index] or {} do
					table.insert(maskZones, {
						label = `V{index}:{zone.name}`,
						box = SilhouetteRules.WorldBox(origin, zone, MASK.HeightStuds, MASK.BelowStuds),
						near = false,
					})
				end
			end
		end
	end
	script:SetAttribute("SilhouetteParts", #maskParts)
	script:SetAttribute("SilhouetteZones", #maskZones)
end

local function updateMask()
	local camera = Workspace.CurrentCamera
	if camera == nil or #maskParts == 0 then
		return
	end
	local off = maskOff()
	local eye = camera.CFrame.Position
	local zoneBoxes: { SilhouetteRules.Box } = {}
	local nears: { boolean } = {}
	local labels: { string } = {}
	for index, zone in maskZones do
		zone.near = not off
			and SilhouetteRules.Near(
				zone.near,
				SilhouetteRules.FlatDistance(eye, zone.box),
				MASK.HideRadius,
				MASK.ShowRadius
			)
		zoneBoxes[index] = zone.box
		nears[index] = zone.near
		if zone.near then
			table.insert(labels, zone.label)
		end
	end
	local partBoxes: { SilhouetteRules.Box } = {}
	for index, entry in maskParts do
		partBoxes[index] = entry.box
	end
	local hide = SilhouetteRules.PartsToHide(partBoxes, zoneBoxes, nears)
	local hiddenCount = 0
	for index, entry in maskParts do
		setHidden(entry, hide[index] == true)
		if entry.hidden then
			hiddenCount += 1
		end
	end
	script:SetAttribute("SilhouetteHidden", hiddenCount)
	script:SetAttribute("SilhouetteNear", table.concat(labels, ","))
end

local function startMask()
	if not MASK.Enabled then
		return
	end
	task.spawn(function()
		local sinceRescan = math.huge
		while true do
			if sinceRescan >= MASK.RescanInterval then
				sinceRescan = 0
				local ok, err = pcall(rescanMask)
				if not ok then
					warn(`[DistantView] silhouette : {err}`)
				end
			end
			local ok, err = pcall(updateMask)
			if not ok then
				warn(`[DistantView] silhouette : {err}`)
			end
			task.wait(MASK.CheckInterval)
			sinceRescan += MASK.CheckInterval
		end
	end)
end

function DistantViewController.Init() end

function DistantViewController.Start()
	startMask()
	SettingsController.Changed:Connect(function()
		applyAtmosphere()
	end)
	ImageGradeController.Changed:Connect(function()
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
	ArenaLight.Released:Connect(applyAtmosphere)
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
