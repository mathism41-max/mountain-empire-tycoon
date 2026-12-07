--!strict
-- AddChairCorridor : outil Studio (mode Édition) qui ajoute le 2e couloir de remontée (zone « Lift_2 », télésiège de l'alpha) dans les 6 vallées de MET_Map, SANS toucher au terrain. Propriétaire : lead-luau-developer.
--
-- USAGE (accord du propriétaire requis : modification de la place, .claude/rules/safety-and-permissions.md) :
--   place de test ouverte en mode Édition (pas en Play), coller TOUT ce fichier dans execute_luau (contexte plugin)
--   ou dans la barre de commande, puis ENREGISTRER la place (Ctrl + S). Résultat dans la Sortie (« [AddChairCorridor] »)
--   et en valeur de retour.
-- Pourquoi aucun terrain : le couloir (x -150 à -100 m, z 0 à 432 m, repère local de la vallée) est ENTIÈREMENT
--   inclus dans la zone Slope, déjà plate en travers et sans bruit ni sapin (Config/ValleyTemplate, bloc RELIEF ;
--   tests/unit/Mountain.spec). Le relief calculé est identique au voxel près : seule une Part de zone invisible est
--   ajoutée par vallée. Un futur BuildMountain la recrée lui-même (TEMPLATE.Zones, noms Lift_1 / Lift_2).
-- Idempotent : une vallée qui a déjà une zone Lift_2 est laissée telle quelle. Rien d'autre n'est modifié (aucune
--   station de joueur, aucun DataStore). Retour arrière : supprimer les Parts Zones/Lift_2 des 6 vallées.
-- Autonome : aucun require ; valeurs recopiées de Config/ValleyTemplate (zone) et de BuildMountain (hauteurs de boîte,
--   tag, attributs). L'échelle est lue sur MET_Map (attribut StudsPerMeter).

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local MAP_NAME = "MET_Map"
local VALLEYS_FOLDER = "Valleys"
local VALLEY_PREFIX = "Valley_"
local ZONE_TAG = "MET_BuildZone"
local SCALE_ATTRIBUTE = "StudsPerMeter"
local ZONE_NAME = "Lift_2"
-- Zone en mètres (= Config/ValleyTemplate, 4e zone) et boîte en hauteur (= BuildMountain.ZONE_HEIGHTS.Lift).
local ZONE_MIN, ZONE_MAX = Vector2.new(-150, 0), Vector2.new(-100, 432)
local BOX_CENTER, BOX_SIZE = 40, 110

local function run(): string
	if RunService:IsRunning() then
		return "refusé : à lancer en mode Édition (pas en Play)"
	end
	local map = Workspace:FindFirstChild(MAP_NAME)
	if map == nil then
		return "refusé : Workspace.MET_Map absent"
	end
	local scale = map:GetAttribute(SCALE_ATTRIBUTE)
	if typeof(scale) ~= "number" or scale <= 0 then
		return "refusé : MET_Map sans attribut StudsPerMeter (carte de la phase 3 attendue)"
	end
	local valleys = map:FindFirstChild(VALLEYS_FOLDER)
	if valleys == nil then
		return "refusé : MET_Map.Valleys absent"
	end
	local added, kept, skipped = 0, 0, 0
	for index = 1, 6 do
		local valley = valleys:FindFirstChild(VALLEY_PREFIX .. index)
		local origin = if valley then valley:FindFirstChild("Origin") else nil
		local zones = if valley then valley:FindFirstChild("Zones") else nil
		if valley == nil or origin == nil or not origin:IsA("BasePart") or zones == nil then
			skipped += 1
			warn(`[AddChairCorridor] Vallée {index} incomplète (Origin ou Zones absent) : ignorée`)
		elseif zones:FindFirstChild(ZONE_NAME) then
			kept += 1
		else
			local center = (ZONE_MIN + ZONE_MAX) / 2 * scale
			local size = (ZONE_MAX - ZONE_MIN) * scale
			local part = Instance.new("Part")
			part.Name = ZONE_NAME
			part.Anchored = true
			part.Size = Vector3.new(size.X, BOX_SIZE * scale, size.Y)
			part.CFrame = origin.CFrame * CFrame.new(center.X, BOX_CENTER * scale, center.Y)
			part.TopSurface = Enum.SurfaceType.Smooth
			part.BottomSurface = Enum.SurfaceType.Smooth
			part.Transparency = 1
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part:SetAttribute("ZoneKind", "Lift")
			part:SetAttribute("ValleyIndex", index)
			CollectionService:AddTag(part, ZONE_TAG)
			part.Parent = zones
			added += 1
		end
	end
	return `terminé : {added} couloir(s) ajouté(s), {kept} déjà présent(s), {skipped} vallée(s) ignorée(s). `
		.. "Enregistrer la place (Ctrl + S)."
end

local summary = run()
print(`[AddChairCorridor] {summary}`)
return summary
