--!strict
-- BuildRaritySkins.luau : prépare dans MET_Sandbox les SurfaceAppearance des habillages de rareté des glisses (Config/RaritySkins, images du 2026-12-11). Propriétaire : lead-luau-developer.
-- Outil Studio, pas du code de jeu : rien ici n'est chargé par le jeu.
-- Pourquoi : les cartes d'une SurfaceAppearance (ColorMapContent, MetalnessMapContent, RoughnessMapContent,
-- NormalMapContent, EmissiveMaskContent) ne s'écrivent que depuis Studio (PluginSecurity) ; le jeu CLONE ce qui est
-- préparé ici (Utilities/RaritySkinRules.Dress). Seules les poses "Surface" sont préparées (les "TextureID" sont
-- écrites par le jeu).
-- Usage (Studio Director, avec l'accord de modifier le place) : Rojo connecté (Config/RaritySkins à jour), puis coller
-- ce fichier dans la barre de commande de Studio, ou l'exécuter par le MCP en mode édition. Crée ou remplace le
-- dossier ReplicatedStorage.MET_Assets.MET_RaritySkins (une SurfaceAppearance par habillage : <Famille>_<Clé>).
-- Annulable par Ctrl+Z (un seul pas d'historique) quand l'historique est libre. Rejouable : le dossier est reconstruit
-- à l'identique.
-- 2026-12-11 : par le MCP, TryBeginRecording renvoie nil (« historique occupé ») alors que Studio est en édition : on
-- garde l'enregistrement s'il est possible, sinon on continue SANS (pas de Ctrl+Z, l'outil reste rejouable). En Play
-- (RunService:IsRunning), rien n'est fait : le changement serait perdu à l'arrêt.
-- Statut : exécuté à la main dans Studio le 2026-12-11 (16 SurfaceAppearance).

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RaritySkins = (require :: any)(Shared.Config.RaritySkins:Clone())

local PROPERTIES: { [string]: string } = {
	Color = "ColorMapContent",
	Metal = "MetalnessMapContent",
	Rough = "RoughnessMapContent",
	Normal = "NormalMapContent",
	Emissive = "EmissiveMaskContent",
}
local LEGACY: { [string]: string } = { -- repli si une propriété *Content manque
	Color = "ColorMap",
	Metal = "MetalnessMap",
	Rough = "RoughnessMap",
	Normal = "NormalMap",
}

if RunService:IsRunning() then
	warn("[MET] BuildRaritySkins : Play en cours (changement perdu à l'arrêt) : rien fait")
	return
end

local began, recordingId = pcall(function()
	return ChangeHistoryService:TryBeginRecording("MET BuildRaritySkins")
end)
local recording: string? = if began and typeof(recordingId) == "string" then recordingId else nil
if recording == nil then
	warn("[MET] BuildRaritySkins : historique occupé (MCP ?) : on continue sans enregistrement (pas de Ctrl+Z)")
end

-- Termine l'enregistrement s'il existe (sinon rien).
local function finish(operation: Enum.FinishRecordingOperation)
	local id = recording
	if id then
		pcall(function()
			ChangeHistoryService:FinishRecording(id, operation)
		end)
	end
end

local assets = ReplicatedStorage:FindFirstChild(RaritySkins.AssetsFolder)
if assets == nil then
	warn(`[MET] BuildRaritySkins : ReplicatedStorage.{RaritySkins.AssetsFolder} introuvable : rien fait`)
	finish(Enum.FinishRecordingOperation.Cancel)
	return
end
local old = assets:FindFirstChild(RaritySkins.Holder)
if old then
	old:Destroy()
end
local holder = Instance.new("Folder")
holder.Name = RaritySkins.Holder

local made, failed = 0, 0
for familyKey, family in RaritySkins.Families do
	for key, look in family.looks do
		if look.mode ~= "Surface" then
			continue
		end
		local surface = Instance.new("SurfaceAppearance")
		surface.Name = `{familyKey}_{key}`
		local ok = true
		for mapKey, uri in look.maps do
			local property = PROPERTIES[mapKey]
			local target = surface :: any
			local set = pcall(function()
				target[property] = Content.fromUri(uri)
			end)
			if not set and LEGACY[mapKey] then
				set = pcall(function()
					target[LEGACY[mapKey]] = uri
				end)
			end
			if not set then
				ok = false
				warn(`[MET] {surface.Name} : carte {mapKey} refusée`)
			end
		end
		if look.overlay then
			surface.AlphaMode = Enum.AlphaMode.Overlay
		end
		if look.emissiveStrength then
			local glow = surface :: any
			pcall(function()
				glow.EmissiveStrength = look.emissiveStrength
				glow.EmissiveTint = look.emissiveTint or Color3.new(1, 1, 1)
			end)
		end
		surface:SetAttribute("Rarity", look.rarity)
		surface:SetAttribute("Model", family.model)
		surface:SetAttribute("Piece", family.piece)
		surface.Parent = holder
		if ok then
			made += 1
		else
			failed += 1
		end
	end
end
holder.Parent = assets
finish(Enum.FinishRecordingOperation.Commit)
print(`[MET] MET_RaritySkins : {made} SurfaceAppearance préparées, {failed} avec une carte refusée`)
