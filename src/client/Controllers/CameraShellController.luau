--!strict
-- CameraShellController : la caméra du joueur s'arrête devant les modèles de l'Art étiquetés (portique « STATION DE STEVE », guichet, panneau d'accueil) au lieu d'entrer dedans, sans rien changer pour la physique ni pour les autres scripts. Affichage seulement. Propriétaire : lead-luau-developer.
--
-- 3e Play du 2026-12-10 : près du portique, des plaques d'accueil et du calendrier du guichet, l'écran se remplissait
-- de bois. Cause et règles : Utilities/CameraShellRules (tests : tests/unit/CameraShell.spec).
-- Fonctionnement :
-- - Modèles étiquetés CameraShellRules.Tag (CollectionService) : guichet et panneau d'accueil (serveur,
--   CounterService), portique du Réveil (copie locale, StartKitController).
-- - Toutes les 0,5 s : liste des pièces retenues (CameraShellRules.Qualifies) à moins de 60 studs du sujet de la
--   caméra (64 pièces au plus).
-- - À chaque image : juste AVANT la caméra du jeu (priorité Camera - 1), ces pièces passent CanQuery et CanCollide ;
--   juste APRÈS (Camera + 1), elles reprennent leurs valeurs exactes. Changements locaux (jamais répliqués) ; la
--   physique et les rayons hors du rendu (sol, guidage, compagnons, boules de neige) ne les voient jamais.
-- - Rien en mode construction (caméra et rayons propres) ni en caméra scriptée (cinématiques).
--
-- API publique : aucune.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CameraShellRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("CameraShellRules"))

local BuildController = require(script.Parent:WaitForChild("BuildController"))

local CameraShellController = {}

local ON_BIND = "MET_CameraShellOn"
local OFF_BIND = "MET_CameraShellOff"
local MAX_PARTS = 64

type Saved = { part: BasePart, canQuery: boolean, canCollide: boolean }

local nearby: { BasePart } = {}
local saved: { Saved } = {}
local nextRefresh = 0

local function ancestorsBetween(part: Instance, root: Instance): { string }
	local names: { string } = {}
	local current = part.Parent
	while current and current ~= root do
		table.insert(names, current.Name)
		current = current.Parent
	end
	return names
end

local function cameraReady(): Camera?
	local camera = Workspace.CurrentCamera
	if camera == nil or camera.CameraType == Enum.CameraType.Scriptable then
		return nil
	end
	local ok, building = pcall(BuildController.IsBuilding)
	if ok and building == true then
		return nil
	end
	return camera
end

-- Pièces proches retenues, relues toutes les REFRESH_SECONDS.
local function refresh(focus: Vector3)
	local list: { BasePart } = {}
	for _, tagged in CollectionService:GetTagged(CameraShellRules.Tag) do
		if not tagged:IsA("Model") or not tagged:IsDescendantOf(Workspace) then
			continue
		end
		local center, size = (tagged :: Model):GetBoundingBox()
		if not CameraShellRules.InRange(focus, center.Position, size) then
			continue
		end
		for _, descendant in tagged:GetDescendants() do
			if #list >= MAX_PARTS then
				break
			end
			if
				descendant:IsA("BasePart")
				and CameraShellRules.InRange(focus, descendant.Position, descendant.Size)
				and CameraShellRules.Qualifies({
					name = descendant.Name,
					transparency = descendant.Transparency,
					size = descendant.Size,
					ancestors = ancestorsBetween(descendant, tagged),
				})
			then
				table.insert(list, descendant)
			end
		end
	end
	nearby = list
end

-- Avant la caméra du jeu : les pièces proches deviennent visibles pour ses rayons.
local function raise()
	if #saved > 0 then
		return -- la remise de l'image précédente n'a pas eu lieu : on ne relève rien de plus
	end
	local camera = cameraReady()
	if camera == nil then
		return
	end
	local now = os.clock()
	if now >= nextRefresh then
		nextRefresh = now + CameraShellRules.REFRESH_SECONDS
		refresh(camera.Focus.Position)
	end
	for _, part in nearby do
		if part.Parent ~= nil and not (part.CanQuery and part.CanCollide) then
			table.insert(saved, { part = part, canQuery = part.CanQuery, canCollide = part.CanCollide })
			part.CanQuery = true
			part.CanCollide = true
		end
	end
end

-- Après la caméra du jeu : valeurs exactes rendues.
local function lower()
	for _, entry in saved do
		local part = entry.part
		if part.Parent ~= nil then
			part.CanCollide = entry.canCollide
			part.CanQuery = entry.canQuery
		end
	end
	table.clear(saved)
end

function CameraShellController.Init() end

function CameraShellController.Start()
	RunService:BindToRenderStep(ON_BIND, Enum.RenderPriority.Camera.Value - 1, function()
		local ok, err = pcall(raise)
		if not ok then
			warn(`[CameraShell] {err}`)
		end
	end)
	RunService:BindToRenderStep(OFF_BIND, Enum.RenderPriority.Camera.Value + 1, function()
		local ok, err = pcall(lower)
		if not ok then
			table.clear(saved)
			warn(`[CameraShell] {err}`)
		end
	end)
end

return CameraShellController
