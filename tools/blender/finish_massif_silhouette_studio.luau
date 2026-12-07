--!strict
-- finish_massif_silhouette_studio.luau : GÉNÉRÉ par tools/blender/model_massif_silhouette.py (ne pas éditer à la main ;
-- régénérer seul avec : blender --background --factory-startup --python tools/blender/model_massif_silhouette.py -- . --finish-only).
-- Propriétaire : art-blender-artist. Outil d'import (contexte plugin / barre de commande), jamais chargé par le jeu.
-- Usage (Studio Director, MET_Sandbox, mode Édition, ACCORD DU CRÉATEUR requis : modifie la place) :
--   1. importer assets/models/horizon/massif_silhouette.fbx (un seul envoi, DEC-025) ; le Model importé s'appelle
--      massif_silhouette (ou le renommer) et contient 20 MeshParts MET_Horizon_Massif_R?C?_SnowFar / _RockFar ;
--   2. le sélectionner, coller ce fichier dans la barre de commande : chaque MeshPart reçoit Size et Position exactes
--      (repère monde de BuildMountain, abaissées de STUDIO_SINK), le demi-tour autour de Y, couleurs, SmoothPlastic,
--      aucune collision ni ombre, RenderFidelity Precise ; le Model est renommé MassifSilhouetteMesh,
--      ModelStreamingMode Persistent, LevelOfDetail Disabled, et rangé dans Workspace.MET_Map.Horizon s'il existe.
--      Annulable par Ctrl+Z.
-- La silhouette en WedgePart de BuildMountain (MET_Map.Horizon.MassifSilhouette) fait double emploi : ce script la
-- SIGNALE seulement (la retirer = décision du Studio Director, MASSIF_SILHOUETTE = false côté Lead).
-- Statut : FBX importé le 2026-12-07 dans MET_Sandbox (asset 125932037538758, Studio Director) ;
--   silhouette déjà en place dans Workspace.MET_Map.Horizon.MassifSilhouetteMesh (demi-tour Y et abaissement de
--   STUDIO_SINK studs posés à l'import). Cette version du script (régénérée le 2026-12-07) les intègre ; elle n'a pas
--   encore été exécutée dans Studio sous cette forme. Relancée sur la place actuelle, elle repose les mêmes valeurs.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- Constats de l'import du 2026-12-07 (MET_Sandbox, vérifiés par capture) :
-- l'importeur 3D retourne chaque pièce -> demi-tour autour de Y ;
-- avec RockFar foncé (#4E596B, DEC-046), des bords (jupe sud du bord de carte) perçaient la neige -> abaissement.
local TURN = CFrame.Angles(0, math.pi, 0)
local STUDIO_SINK = 12 -- studs, retirés au Y de chaque pièce (en plus de la marge du maillage)

type Placement = { position: Vector3, size: Vector3 }
local PARTS: { [string]: Placement } = {
	MET_Horizon_Massif_R1C1_RockFar = { position = Vector3.new(-1545.11, 111.205, -1813.399), size = Vector3.new(1257.779, 230.483, 1665.464) },
	MET_Horizon_Massif_R1C1_SnowFar = { position = Vector3.new(-1449.333, 41.488, -1961.333), size = Vector3.new(1449.333, 374.977, 1961.333) },
	MET_Horizon_Massif_R1C2_RockFar = { position = Vector3.new(-42.872, 107.52, -1866.034), size = Vector3.new(1259.977, 225.754, 1770.735) },
	MET_Horizon_Massif_R1C2_SnowFar = { position = Vector3.new(0.0, 36.199, -1961.333), size = Vector3.new(1449.333, 364.398, 1961.333) },
	MET_Horizon_Massif_R1C3_RockFar = { position = Vector3.new(1741.749, 100.404, -1547.285), size = Vector3.new(864.501, 209.305, 1133.236) },
	MET_Horizon_Massif_R1C3_SnowFar = { position = Vector3.new(1449.333, 41.487, -1961.333), size = Vector3.new(1449.333, 374.976, 1961.333) },
	MET_Horizon_Massif_R2C1_RockFar = { position = Vector3.new(-1630.5, 385.177, -0.0), size = Vector3.new(1087.0, 612.758, 1961.333) },
	MET_Horizon_Massif_R2C1_SnowFar = { position = Vector3.new(-1630.5, 271.778, -0.0), size = Vector3.new(1087.0, 835.556, 1961.333) },
	MET_Horizon_Massif_R2C2_RockFar = { position = Vector3.new(-543.5, 481.106, -0.0), size = Vector3.new(1087.0, 804.311, 1961.333) },
	MET_Horizon_Massif_R2C2_SnowFar = { position = Vector3.new(-543.5, 479.106, -0.0), size = Vector3.new(1087.0, 804.311, 1961.333) },
	MET_Horizon_Massif_R2C3_RockFar = { position = Vector3.new(543.5, 424.807, -0.0), size = Vector3.new(1087.0, 683.994, 1961.333) },
	MET_Horizon_Massif_R2C3_SnowFar = { position = Vector3.new(543.5, 420.887, -0.0), size = Vector3.new(1087.0, 687.834, 1961.333) },
	MET_Horizon_Massif_R2C4_RockFar = { position = Vector3.new(1630.5, 319.83, -0.0), size = Vector3.new(1087.0, 473.0, 1961.333) },
	MET_Horizon_Massif_R2C4_SnowFar = { position = Vector3.new(1630.5, 204.165, -0.0), size = Vector3.new(1087.0, 700.33, 1961.333) },
	MET_Horizon_Massif_R3C1_RockFar = { position = Vector3.new(-1702.326, 108.236, 1893.342), size = Vector3.new(943.348, 227.635, 1825.351) },
	MET_Horizon_Massif_R3C1_SnowFar = { position = Vector3.new(-1449.333, 38.991, 1961.333), size = Vector3.new(1449.333, 369.982, 1961.333) },
	MET_Horizon_Massif_R3C2_RockFar = { position = Vector3.new(36.996, 105.858, 1491.115), size = Vector3.new(1261.845, 222.879, 1020.897) },
	MET_Horizon_Massif_R3C2_SnowFar = { position = Vector3.new(0.0, 37.38, 1961.333), size = Vector3.new(1449.333, 366.76, 1961.333) },
	MET_Horizon_Massif_R3C3_RockFar = { position = Vector3.new(1790.094, 106.494, 1865.108), size = Vector3.new(767.812, 215.473, 1768.882) },
	MET_Horizon_Massif_R3C3_SnowFar = { position = Vector3.new(1449.333, 45.476, 1961.333), size = Vector3.new(1449.333, 382.951, 1961.333) },
}
local COLORS: { [string]: Color3 } = {
	SnowFar = Color3.fromHex("DCE6F3"),
	RockFar = Color3.fromHex("4E596B"),
}

local selected = Selection:Get()[1]
assert(selected and selected:IsA("Model"), "Sélectionner le Model importé (massif_silhouette)")
local recording = ChangeHistoryService:TryBeginRecording("MET : silhouette du massif")
local done, missing, extra = 0, {} :: { string }, {} :: { string }
local seen: { [string]: boolean } = {}
for _, inst in selected:GetDescendants() do
	if inst:IsA("MeshPart") then
		local placement = PARTS[inst.Name]
		if placement then
			seen[inst.Name] = true
			local key = string.match(inst.Name, "_(%a+)$") :: string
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
			inst.Size = placement.size
			inst.CFrame = CFrame.new(placement.position - Vector3.new(0, STUDIO_SINK, 0)) * TURN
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
selected.Name = "MassifSilhouetteMesh"
selected.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
pcall(function()
	(selected :: any).LevelOfDetail = Enum.ModelLevelOfDetail.Disabled
end)
local map = workspace:FindFirstChild("MET_Map")
local horizon = if map then map:FindFirstChild("Horizon") else nil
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
print(`[MET] Silhouette du massif : {done} MeshPart(s) placées (attendu 20), manquantes {#missing}, inconnues {#extra}`)
for _, name in missing do
	warn(`[MET] MeshPart manquante : {name}`)
end
for _, name in extra do
	warn(`[MET] MeshPart inattendue : {name}`)
end
