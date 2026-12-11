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
-- Annulable par Ctrl+Z (un seul pas d'historique). Rejouable : le dossier est reconstruit à l'identique.
-- Statut : généré, NON exécuté dans Studio à ce jour.

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

local recording = ChangeHistoryService:TryBeginRecording("MET BuildRaritySkins")
if recording == nil then
	warn("[MET] BuildRaritySkins : historique occupé (Play en cours ?) : rien fait")
	return
end

local assets = ReplicatedStorage:FindFirstChild(RaritySkins.AssetsFolder)
if assets == nil then
	warn(`[MET] BuildRaritySkins : ReplicatedStorage.{RaritySkins.AssetsFolder} introuvable : rien fait`)
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Cancel)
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
ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
print(`[MET] MET_RaritySkins : {made} SurfaceAppearance préparées, {failed} avec une carte refusée`)
