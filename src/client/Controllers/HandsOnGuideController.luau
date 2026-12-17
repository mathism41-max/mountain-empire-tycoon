--!strict
-- HandsOnGuideController : pas au sol de la « nouvelle boucle du début » (décision du créateur du 17/12 : des pas la 1re fois de chaque action, qui reviennent s'il ne la fait pas). Affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Rien n'est décidé ici : le SERVEUR (Services/HandsOnService, règles pures Utilities/HandsOnGuide) pose les
--   attributs Player HandsOnGuide (étape) et HandsOnGuideAt (endroit, Vector3) seulement quand les pas sont à
--   montrer. Boucle éteinte : aucun attribut, ce contrôleur ne fait rien (l'ancien début ne change pas).
-- - Les pas sont ceux du jeu (UI/PadGuide : empreintes numérotées depuis la cible, vague lumineuse sauf « Réduire les
--   mouvements », chevron, flèche au bord de l'écran ; effacés à 3 m de la cible ; cachés pendant une fenêtre, une
--   cinématique ou l'écran du PC). Ils sont demandés par son API publique PadGuide.Focus(id, secondes, repli) avec un
--   identifiant qui n'est pas une plaque : la position de repli sert de cible. Le guidage dure FOCUS_SECONDS et il est
--   renouvelé tant que l'attribut est là : quand le serveur le retire, les pas s'effacent en moins d'une seconde.
-- - Un repère posé par le joueur (« Y aller » de la Carte ou du Guide, PadGuide.GetPin) passe devant : il n'est jamais
--   remplacé.
-- - La réparation du téléski garde son guidage existant (HeritageBoltController.GetBoltSpot, lu par UI/PadGuide) : le
--   serveur ne pose aucun attribut pendant cette étape.
-- - Aucune Remote, aucune boucle par image : une lecture d'attribut tous les REFRESH_SECONDS.
--
-- API publique : aucune (contrôleur autonome).

local Players = game:GetService("Players")

local PadGuide = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("PadGuide"))

local HandsOnGuideController = {}

local player = Players.LocalPlayer

-- Mêmes noms que Services/HandsOnService.
local ATTR_ON = "HandsOn"
local ATTR_GUIDE_AT = "HandsOnGuideAt"
local FOCUS_ID = "HandsOnGuide" -- pas une plaque : PadGuide guide vers la position de repli
local FOCUS_SECONDS = 1 -- durée minimale de PadGuide.Focus
local REFRESH_SECONDS = 0.25

local function refresh()
	if player:GetAttribute(ATTR_ON) ~= true then
		return
	end
	local at = player:GetAttribute(ATTR_GUIDE_AT)
	if typeof(at) ~= "Vector3" or PadGuide.GetPin() ~= nil then
		return
	end
	PadGuide.Focus(FOCUS_ID, FOCUS_SECONDS, at)
end

function HandsOnGuideController.Init() end

function HandsOnGuideController.Start()
	task.spawn(function()
		local warned = false
		while true do
			task.wait(REFRESH_SECONDS)
			local ok, err = pcall(refresh)
			if not ok and not warned then
				warned = true
				warn(`[HandsOn] pas au sol : {err}`)
			end
		end
	end)
end

return HandsOnGuideController
