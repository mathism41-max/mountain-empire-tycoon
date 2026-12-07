--!strict
-- finish_massif_silhouette_studio.luau : GÉNÉRÉ par tools/blender/model_massif_silhouette.py (ne pas éditer à la main ;
-- régénérer seul avec : blender --background --factory-startup --python tools/blender/model_massif_silhouette.py -- . --finish-only).
-- Propriétaire : art-blender-artist. Outil d'import (contexte plugin / barre de commande), jamais chargé par le jeu.
-- Usage (Studio Director, MET_Sandbox, mode Édition, ACCORD DU CRÉATEUR requis : modifie la place) :
--   1. importer assets/models/horizon/massif_silhouette.fbx (un seul envoi, DEC-025) ; le Model importé contient
--      20 MeshParts MET_Horizon_Massif_R?C?_SnowFar / _RockFar ;
--   2. le sélectionner, coller ce fichier dans la barre de commande. Le script :
--      - refuse de tourner si MET_Map.ReliefVersion n'est pas « relief-3 » (rien n'est modifié) ;
--      - mesure l'abaissement réellement appliqué à l'ancienne silhouette (Workspace.MET_Map.Horizon.MassifSilhouetteMesh)
--        et garde le plus grand de STUDIO_SINK et de cette mesure (si toutes les pièces sont d'accord à 0,5 stud près) ;
--      - pose Size et Position exactes (repère monde de BuildMountain, Y abaissé), le demi-tour autour de Y, puis les
--        réglages par défaut (couleurs, SmoothPlastic, aucune collision ni ombre, RenderFidelity Precise) ;
--      - RECOPIE ensuite depuis l'ancienne silhouette, pièce par pièce (même nom) : Color, Material, MaterialVariant,
--        Transparency, Reflectance, CastShadow, CanCollide, CanQuery, CanTouch, Anchored, Locked, RenderFidelity,
--        CollisionFidelity, attributs et tags ; et pour le Model : ModelStreamingMode, LevelOfDetail, attributs, tags ;
--      - pose l'attribut ReliefVersion = « relief-3 » sur le Model (le jeu cesse de masquer la silhouette, SilhouetteRules) ;
--      - range l'ancienne silhouette dans ServerStorage.MET_Backup (retour arrière), nomme la nouvelle
--        MassifSilhouetteMesh et la range dans Workspace.MET_Map.Horizon. Annulable en une fois par Ctrl+Z.
-- La silhouette en WedgePart de BuildMountain (MET_Map.Horizon.MassifSilhouette) fait double emploi : ce script la
-- SIGNALE seulement (la retirer = décision du Studio Director, MASSIF_SILHOUETTE = false côté Lead).
-- Statut : généré le 2026-12-08, NON exécuté dans Studio (FBX relief-3 tout neuf : à importer). Remplace la
--   silhouette relief-1 (asset 125932037538758), qui dépasse du terrain au replat, à la rampe, au village et aux
--   portails depuis le relief modelé.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ServerStorage = game:GetService("ServerStorage")

-- Constats de l'import du 2026-12-07 (MET_Sandbox, vérifiés par capture) :
-- l'importeur 3D retourne chaque pièce -> demi-tour autour de Y ;
-- avec RockFar foncé (#4E596B, DEC-046), des bords (jupe sud du bord de carte) perçaient la neige -> abaissement.
local RELIEF_VERSION = "relief-3"
local RELIEF_ATTRIBUTE = "ReliefVersion" -- = Config/World.ReliefVersionAttribute
local TURN = CFrame.Angles(0, math.pi, 0)
local STUDIO_SINK = 12 -- studs, retirés au Y de chaque pièce (en plus de la marge du maillage)
local EXPECTED = 20

type Placement = { position: Vector3, size: Vector3 }
-- Pièces du FBX relief-3 : centre de la boîte englobante (avant abaissement) et taille, mesurés sur le FBX relu.
local PARTS: { [string]: Placement } = {
	MET_Horizon_Massif_R1C1_RockFar = { position = Vector3.new(-1449.333, 75.166, -1841.868), size = Vector3.new(1449.333, 302.69, 1722.403) },
	MET_Horizon_Massif_R1C1_SnowFar = { position = Vector3.new(-1449.333, 41.527, -1961.333), size = Vector3.new(1449.333, 375.055, 1961.333) },
	MET_Horizon_Massif_R1C2_RockFar = { position = Vector3.new(0.0, 68.027, -1866.034), size = Vector3.new(1449.333, 307.385, 1770.735) },
	MET_Horizon_Massif_R1C2_SnowFar = { position = Vector3.new(0.0, 36.86, -1961.333), size = Vector3.new(1449.333, 365.72, 1961.333) },
	MET_Horizon_Massif_R1C3_RockFar = { position = Vector3.new(1449.333, 60.76, -1832.913), size = Vector3.new(1449.333, 292.85, 1704.493) },
	MET_Horizon_Massif_R1C3_SnowFar = { position = Vector3.new(1449.333, 41.487, -1961.333), size = Vector3.new(1449.333, 374.976, 1961.333) },
	MET_Horizon_Massif_R2C1_RockFar = { position = Vector3.new(-1630.5, 351.632, -0.0), size = Vector3.new(1087.0, 545.408, 1961.333) },
	MET_Horizon_Massif_R2C1_SnowFar = { position = Vector3.new(-1630.5, 238.168, -0.0), size = Vector3.new(1087.0, 768.336, 1961.333) },
	MET_Horizon_Massif_R2C2_RockFar = { position = Vector3.new(-543.5, 433.868, -0.0), size = Vector3.new(1087.0, 710.546, 1961.333) },
	MET_Horizon_Massif_R2C2_SnowFar = { position = Vector3.new(-543.5, 431.868, -0.0), size = Vector3.new(1087.0, 710.546, 1961.333) },
	MET_Horizon_Massif_R2C3_RockFar = { position = Vector3.new(543.5, 396.459, -0.0), size = Vector3.new(1087.0, 635.727, 1961.333) },
	MET_Horizon_Massif_R2C3_SnowFar = { position = Vector3.new(543.5, 394.459, -0.0), size = Vector3.new(1087.0, 635.727, 1961.333) },
	MET_Horizon_Massif_R2C4_RockFar = { position = Vector3.new(1630.5, 298.123, -0.0), size = Vector3.new(1087.0, 430.382, 1961.333) },
	MET_Horizon_Massif_R2C4_SnowFar = { position = Vector3.new(1630.5, 185.067, -0.0), size = Vector3.new(1087.0, 662.134, 1961.333) },
	MET_Horizon_Massif_R3C1_RockFar = { position = Vector3.new(-1449.333, 74.282, 1893.947), size = Vector3.new(1449.333, 296.566, 1826.56) },
	MET_Horizon_Massif_R3C1_SnowFar = { position = Vector3.new(-1449.333, 38.962, 1961.333), size = Vector3.new(1449.333, 369.923, 1961.333) },
	MET_Horizon_Massif_R3C2_RockFar = { position = Vector3.new(0.0, 64.946, 1882.576), size = Vector3.new(1449.333, 305.204, 1803.818) },
	MET_Horizon_Massif_R3C2_SnowFar = { position = Vector3.new(0.0, 37.535, 1961.333), size = Vector3.new(1449.333, 367.069, 1961.333) },
	MET_Horizon_Massif_R3C3_RockFar = { position = Vector3.new(1449.333, 66.383, 1865.108), size = Vector3.new(1449.333, 296.133, 1768.882) },
	MET_Horizon_Massif_R3C3_SnowFar = { position = Vector3.new(1449.333, 45.996, 1961.333), size = Vector3.new(1449.333, 383.992, 1961.333) },
}
-- Y d'origine (avant abaissement) des pièces de l'ancienne silhouette relief-1 (asset 125932037538758,
-- massif_silhouette_relief1_parts.json) : sert seulement à mesurer l'abaissement appliqué dans la place.
local OLD_Y: { [string]: number } = {
	MET_Horizon_Massif_R1C1_RockFar = 111.205,
	MET_Horizon_Massif_R1C1_SnowFar = 41.488,
	MET_Horizon_Massif_R1C2_RockFar = 107.52,
	MET_Horizon_Massif_R1C2_SnowFar = 36.199,
	MET_Horizon_Massif_R1C3_RockFar = 100.404,
	MET_Horizon_Massif_R1C3_SnowFar = 41.487,
	MET_Horizon_Massif_R2C1_RockFar = 385.177,
	MET_Horizon_Massif_R2C1_SnowFar = 271.778,
	MET_Horizon_Massif_R2C2_RockFar = 481.106,
	MET_Horizon_Massif_R2C2_SnowFar = 479.106,
	MET_Horizon_Massif_R2C3_RockFar = 424.807,
	MET_Horizon_Massif_R2C3_SnowFar = 420.887,
	MET_Horizon_Massif_R2C4_RockFar = 319.83,
	MET_Horizon_Massif_R2C4_SnowFar = 204.165,
	MET_Horizon_Massif_R3C1_RockFar = 108.236,
	MET_Horizon_Massif_R3C1_SnowFar = 38.991,
	MET_Horizon_Massif_R3C2_RockFar = 105.858,
	MET_Horizon_Massif_R3C2_SnowFar = 37.38,
	MET_Horizon_Massif_R3C3_RockFar = 106.494,
	MET_Horizon_Massif_R3C3_SnowFar = 45.476,
}
local COLORS: { [string]: Color3 } = {
	SnowFar = Color3.fromHex("DCE6F3"),
	RockFar = Color3.fromHex("4E596B"),
}
local PART_PROPERTIES = {
	"Color", "Material", "MaterialVariant", "Transparency", "Reflectance", "CastShadow", "CanCollide",
	"CanQuery", "CanTouch", "Anchored", "Locked", "RenderFidelity", "CollisionFidelity",
}
local MODEL_PROPERTIES = { "ModelStreamingMode", "LevelOfDetail" }

local failures: { string } = {}
local function copyProperty(source: Instance, target: Instance, property: string)
	local ok, err = pcall(function()
		(target :: any)[property] = (source :: any)[property]
	end)
	if not ok then
		table.insert(failures, `{target.Name}.{property} : {err}`)
	end
end
local function copyAttributesAndTags(source: Instance, target: Instance)
	for key, value in source:GetAttributes() do
		if key ~= RELIEF_ATTRIBUTE then
			target:SetAttribute(key, value)
		end
	end
	for _, tag in source:GetTags() do
		target:AddTag(tag)
	end
end

local selected = Selection:Get()[1]
assert(selected and selected:IsA("Model"), "Sélectionner le Model importé (massif_silhouette)")
local map = workspace:FindFirstChild("MET_Map")
local horizon = if map then map:FindFirstChild("Horizon") else nil
local mapRelief = if map then map:GetAttribute(RELIEF_ATTRIBUTE) else nil
if mapRelief ~= RELIEF_VERSION then
	error(`[MET] MET_Map.ReliefVersion = {tostring(mapRelief)}, attendu {RELIEF_VERSION} : silhouette non posée, rien n'a été modifié`)
end
local old: Model? = nil
if horizon then
	local found = horizon:FindFirstChild("MassifSilhouetteMesh")
	if found and found ~= selected and found:IsA("Model") then
		old = found
	end
end

-- 1. Abaissement réellement appliqué à l'ancienne silhouette (Y d'origine - Y dans la place)
local sink = STUDIO_SINK
local oldParts: { [string]: MeshPart } = {}
if old then
	local sinks: { number } = {}
	for _, inst in old:GetDescendants() do
		if inst:IsA("MeshPart") then
			oldParts[inst.Name] = inst
			local y = OLD_Y[inst.Name]
			if y then
				table.insert(sinks, y - inst.Position.Y)
			end
		end
	end
	table.sort(sinks)
	if #sinks > 0 then
		local lo, hi = sinks[1], sinks[#sinks]
		print(`[MET] Ancienne silhouette : abaissement mesuré {string.format("%.2f", lo)} à {string.format("%.2f", hi)} studs sur {#sinks} pièce(s) (script : {STUDIO_SINK})`)
		if hi - lo <= 0.5 and lo > STUDIO_SINK + 0.25 then
			sink = lo
			warn(`[MET] Abaissement plus fort dans la place : {string.format("%.2f", sink)} studs repris pour la nouvelle silhouette`)
		elseif hi - lo > 0.5 then
			warn("[MET] Abaissements différents d'une pièce à l'autre : STUDIO_SINK gardé ; vérifier l'ancienne silhouette")
		end
	else
		warn("[MET] Ancienne silhouette sans pièce reconnue : STUDIO_SINK gardé")
	end
else
	warn("[MET] Pas d'ancienne MET_Map.Horizon.MassifSilhouetteMesh : réglages par défaut seulement")
end

local recording = ChangeHistoryService:TryBeginRecording(`MET : silhouette du massif {RELIEF_VERSION}`)
local done, copied, missing, extra = 0, 0, {} :: { string }, {} :: { string }
local seen: { [string]: boolean } = {}
for _, inst in selected:GetDescendants() do
	if inst:IsA("MeshPart") then
		local placement = PARTS[inst.Name]
		if placement then
			seen[inst.Name] = true
			local key = string.match(inst.Name, "_(%a+)$") :: string
			-- 2. réglages par défaut (ceux de l'import du 2026-12-07)
			inst.Anchored = true
			inst.CanCollide = false
			inst.CanQuery = false
			inst.CanTouch = false
			inst.CastShadow = false
			inst.Material = Enum.Material.SmoothPlastic
			inst.Color = COLORS[key]
			pcall(function()
				inst.RenderFidelity = Enum.RenderFidelity.Precise
			end)
			-- 3. recopie depuis la pièce de même nom de l'ancienne silhouette (réglages faits à la main compris)
			local source = oldParts[inst.Name]
			if source then
				for _, property in PART_PROPERTIES do
					copyProperty(source, inst, property)
				end
				copyAttributesAndTags(source, inst)
				if source.DoubleSided ~= inst.DoubleSided then
					warn(`[MET] {inst.Name} : DoubleSided {inst.DoubleSided} (ancienne : {source.DoubleSided}) ; se règle à l'import seulement`)
				end
				copied += 1
			end
			inst.Size = placement.size
			inst.CFrame = CFrame.new(placement.position - Vector3.new(0, sink, 0)) * TURN
			done += 1
		else
			table.insert(extra, inst.Name)
		end
	end
end
for name in PARTS do
	if not seen[name] then
		table.insert(missing, name)
	end
end
selected.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
pcall(function()
	(selected :: any).LevelOfDetail = Enum.ModelLevelOfDetail.Disabled
end)
local backupPath = "(aucune)"
if old then
	for _, property in MODEL_PROPERTIES do
		copyProperty(old, selected, property)
	end
	copyAttributesAndTags(old, selected)
	-- 4. ancienne silhouette gardée pour le retour arrière
	local backup = ServerStorage:FindFirstChild("MET_Backup")
	if not backup then
		local folder = Instance.new("Folder")
		folder.Name = "MET_Backup"
		folder.Parent = ServerStorage
		backup = folder
	end
	local oldRelief = old:GetAttribute(RELIEF_ATTRIBUTE)
	old.Name = `MassifSilhouetteMesh_{if typeof(oldRelief) == "string" then oldRelief else "relief-1"}`
	old.Parent = backup
	backupPath = `ServerStorage.MET_Backup.{old.Name}`
end
selected:SetAttribute(RELIEF_ATTRIBUTE, RELIEF_VERSION)
selected.Name = "MassifSilhouetteMesh"
if horizon then
	selected.Parent = horizon
	if horizon:FindFirstChild("MassifSilhouette") then
		warn("[MET] MET_Map.Horizon.MassifSilhouette (WedgePart de BuildMountain) existe aussi : double emploi, à retirer sur décision du Studio Director")
	end
else
	warn("[MET] Workspace.MET_Map.Horizon introuvable : Model laissé où il est (positions monde quand même posées)")
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] Silhouette du massif {RELIEF_VERSION} : {done} MeshPart(s) placées (attendu {EXPECTED}), réglages recopiés sur {copied}, manquantes {#missing}, inconnues {#extra}, abaissement {string.format("%.2f", sink)} studs`)
print(`[MET] Attribut {RELIEF_ATTRIBUTE} = {tostring(selected:GetAttribute(RELIEF_ATTRIBUTE))} ; ancienne silhouette : {backupPath}`)
for _, name in missing do
	warn(`[MET] MeshPart manquante : {name}`)
end
for _, name in extra do
	warn(`[MET] MeshPart inattendue : {name}`)
end
for _, line in failures do
	warn(`[MET] Propriété non recopiée : {line}`)
end
