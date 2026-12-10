--!strict
-- TextCaps : plafonds de texte (UITextSizeConstraint) qui suivent la mise à l'échelle d'un écran dessiné en 1280 x 720 de référence (Components.scaledScreen). Propriétaire : ui-ux.
-- Piège de la skill roblox-ui (« Text tiny on PC / huge on phone under a UIScale stage ») : MaxTextSize est en pixels
-- ÉCRAN et ignore UIScale. Sur une télé 1080p (échelle 1,5), un plafond de 22 restait à 22 px écran : « Bon retour ! »
-- minuscule à 3 m (Play du 2026-12-10). Ici, chaque plafond est multiplié par l'échelle de l'écran (borné à 100 :
-- TextScaled s'arrête là) ; le plancher (Components.MinText, lisibilité) reste en pixels écran.
-- Valeur de base gardée dans l'attribut MET_BaseMaxText ; les contraintes ajoutées plus tard suivent aussi.
-- À mesurer dans Studio (TextBounds à 1920 x 1080) : si le moteur appliquait déjà l'échelle, le texte reste borné par
-- sa boîte (TextScaled), jamais plus grand que le cadre prévu.
--
-- API :
--   TextCaps.Follow(root, scale): () -> ()   -- renvoie la fonction qui débranche le suivi

local TextCaps = {}

local BASE = "MET_BaseMaxText"
local LIMIT = 100

local function apply(constraint: UITextSizeConstraint, factor: number)
	local base = constraint:GetAttribute(BASE)
	if typeof(base) ~= "number" then
		base = constraint.MaxTextSize
		constraint:SetAttribute(BASE, base)
	end
	local value = math.clamp(math.floor((base :: number) * factor + 0.5), 1, LIMIT)
	constraint.MaxTextSize = math.max(value, constraint.MinTextSize)
end

function TextCaps.Follow(root: Instance, scale: UIScale): () -> ()
	local function factor(): number
		local value = scale.Scale
		return if value == value and value > 0 then value else 1
	end
	local function applyAll()
		local f = factor()
		for _, object in root:GetDescendants() do
			if object:IsA("UITextSizeConstraint") then
				apply(object, f)
			end
		end
	end
	local changed = scale:GetPropertyChangedSignal("Scale"):Connect(applyAll)
	local added = root.DescendantAdded:Connect(function(object: Instance)
		if object:IsA("UITextSizeConstraint") then
			-- Propriétés posées juste après la création (Components.label) : lire le plafond au cycle suivant.
			task.defer(function()
				if object.Parent ~= nil then
					apply(object, factor())
				end
			end)
		end
	end)
	applyAll()
	return function()
		changed:Disconnect()
		added:Disconnect()
	end
end

return table.freeze(TextCaps)
