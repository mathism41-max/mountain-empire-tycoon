--!strict
-- PlanImages : chargement des vignettes « plan d'Émile » et repli si une image manque (DEC-098). Propriétaire : ui-ux.
-- Spécification : docs/ui/CONSTRUIRE_MODELES.md §2.3 (repli) ; ids : UI/PlanPageRules.Images.
-- Chaque image est demandée UNE fois, à la première carte ou page qui l'affiche (ContentProvider:PreloadAsync en tâche
-- de fond, jamais au démarrage : 10 images de 512 × 384 restent hors mémoire tant que le menu Modèles n'est pas
-- ouvert). Échec (image supprimée, refusée, réseau) : l'image est notée « en échec », les vues abonnées sont
-- prévenues et repeignent la carte avec la mise en page à icône (PlanPageRules.CardLook avec image nil).

local ContentProvider = game:GetService("ContentProvider")

local PlanPageRules = require(script.Parent:WaitForChild("PlanPageRules"))

local PlanImages = {}

local failed: { [string]: boolean } = {}
local requested: { [string]: boolean } = {}
local listeners: { () -> () } = {}

local function notify()
	for _, listener in listeners do
		task.spawn(listener)
	end
end

local function request(image: string)
	if requested[image] then
		return
	end
	requested[image] = true
	task.spawn(function()
		local ok = pcall(function()
			ContentProvider:PreloadAsync({ image }, function(_contentId: string, status: Enum.AssetFetchStatus)
				-- Par le nom : « TimedOut » n'existe pas dans toutes les versions de l'énumération.
				if status.Name == "Failure" or status.Name == "TimedOut" then
					if not failed[image] then
						failed[image] = true
						notify()
					end
				end
			end)
		end)
		if not ok and not failed[image] then
			failed[image] = true
			notify()
		end
	end)
end

-- Image d'un plan à afficher (nil = repli : id inconnu ou image en échec). Lance son chargement la première fois.
function PlanImages.Get(id: string?): string?
	local image = PlanPageRules.Image(id, failed)
	if image then
		request(image)
	end
	return image
end

-- Images en échec (lecture seule : pour PlanPageRules.PageView).
function PlanImages.Failed(): { [string]: boolean }
	return table.clone(failed)
end

-- Rappel quand une image passe en échec (la vue repeint avec le repli).
function PlanImages.OnFailed(callback: () -> ())
	table.insert(listeners, callback)
end

return PlanImages
