--!strict
-- TextCaps : plafonds de texte (UITextSizeConstraint) qui suivent la mise à l'échelle d'un écran dessiné en 1280 x 720 de référence (Components.scaledScreen), et planchers de lisibilité des textes en taille fixe. Propriétaire : ui-ux.
-- Piège de la skill roblox-ui (« Text tiny on PC / huge on phone under a UIScale stage ») : MaxTextSize est en pixels
-- ÉCRAN et ignore UIScale. Sur une télé 1080p (échelle 1,5), un plafond de 22 restait à 22 px écran : « Bon retour ! »
-- minuscule à 3 m (Play du 2026-12-10). Ici, chaque plafond est multiplié par l'échelle de l'écran quand elle dépasse 1
-- (borné à 100 : TextScaled s'arrête là) ; le plancher (Components.MinText, lisibilité) reste en pixels écran.
-- 2e essai du créateur (2026-12-10, fenêtre Studio 1734 × 507, échelle ≈ 0,62) : les plafonds multipliés par une
-- échelle INFÉRIEURE à 1 rendaient les libellés des boutons de l'avertissement plus petits qu'avant TextCaps. Règle :
-- un plafond ne descend JAMAIS sous sa valeur de base (facteur = max(1, échelle)) ; le texte reste borné par sa boîte
-- (TextScaled), donc jamais plus grand que le cadre prévu.
-- Textes en taille FIXE (TextSize, mis à l'échelle par l'UIScale) : TextCaps.Floor(texte, px) pose un plancher en
-- pixels ÉCRAN : TextSize = max(base, plancher / échelle). Sur un petit écran le texte garde une taille lisible ; à
-- 1 et au-delà rien ne change. Le conteneur doit pouvoir grandir (AutomaticSize Y, liste) : à poser seulement là.
-- Valeurs de base gardées dans les attributs MET_BaseMaxText et MET_BaseTextSize ; les objets ajoutés plus tard
-- suivent aussi (DescendantAdded, au cycle suivant).
--
-- API :
--   TextCaps.Follow(root, scale): () -> ()          -- renvoie la fonction qui débranche le suivi
--   TextCaps.Floor(text, minScreenPx)               -- plancher d'un texte en taille fixe (sous un root suivi)
--   TextCaps.CapFactor(scale): number               -- règle pure : facteur des plafonds (max(1, échelle))
--   TextCaps.FloorSize(base, minScreenPx, scale): number -- règle pure : TextSize de référence avec le plancher

local TextCaps = {}

local BASE = "MET_BaseMaxText"
local BASE_SIZE = "MET_BaseTextSize"
local MIN_SCREEN = "MET_MinScreenText"
local LIMIT = 100

local function finitePositive(value: number): boolean
	return value == value and value > 0 and value < math.huge
end

-- Facteur des plafonds : l'échelle de l'écran au-delà de 1, jamais en dessous (2e essai du 2026-12-10).
function TextCaps.CapFactor(scale: number): number
	if typeof(scale) ~= "number" or not finitePositive(scale) then
		return 1
	end
	return math.max(1, scale)
end

-- Taille de référence d'un texte fixe : sa base, ou plus si l'écran la rendrait plus petite que le plancher.
function TextCaps.FloorSize(base: number, minScreen: number, scale: number): number
	if typeof(base) ~= "number" or not finitePositive(base) then
		return 1
	end
	if typeof(minScreen) ~= "number" or not finitePositive(minScreen) then
		return base
	end
	if typeof(scale) ~= "number" or not finitePositive(scale) then
		return base
	end
	return math.clamp(math.max(base, math.ceil(minScreen / scale)), 1, LIMIT)
end

local function apply(constraint: UITextSizeConstraint, factor: number)
	local base = constraint:GetAttribute(BASE)
	if typeof(base) ~= "number" then
		base = constraint.MaxTextSize
		constraint:SetAttribute(BASE, base)
	end
	local value = math.clamp(math.floor((base :: number) * factor + 0.5), 1, LIMIT)
	constraint.MaxTextSize = math.max(value, constraint.MinTextSize)
end

local function applyFloor(object: Instance, scale: number)
	if not (object:IsA("TextLabel") or object:IsA("TextButton")) then
		return
	end
	local minScreen = object:GetAttribute(MIN_SCREEN)
	if typeof(minScreen) ~= "number" then
		return
	end
	local text = object :: TextLabel
	if text.TextScaled then
		return -- un texte ajusté à sa boîte prend son plancher dans UITextSizeConstraint.MinTextSize
	end
	local base = text:GetAttribute(BASE_SIZE)
	if typeof(base) ~= "number" then
		base = text.TextSize
		text:SetAttribute(BASE_SIZE, base)
	end
	text.TextSize = TextCaps.FloorSize(base :: number, minScreen, scale)
end

function TextCaps.Floor(text: TextLabel | TextButton, minScreenPx: number)
	if typeof(minScreenPx) ~= "number" or not finitePositive(minScreenPx) then
		return
	end
	if typeof(text:GetAttribute(BASE_SIZE)) ~= "number" then
		text:SetAttribute(BASE_SIZE, text.TextSize)
	end
	text:SetAttribute(MIN_SCREEN, minScreenPx)
end

function TextCaps.Follow(root: Instance, scale: UIScale): () -> ()
	local function raw(): number
		local value = scale.Scale
		return if finitePositive(value) then value else 1
	end
	local function applyOne(object: Instance)
		if object:IsA("UITextSizeConstraint") then
			apply(object, TextCaps.CapFactor(raw()))
		else
			applyFloor(object, raw())
		end
	end
	local function applyAll()
		for _, object in root:GetDescendants() do
			applyOne(object)
		end
	end
	local changed = scale:GetPropertyChangedSignal("Scale"):Connect(applyAll)
	local added = root.DescendantAdded:Connect(function(object: Instance)
		if object:IsA("UITextSizeConstraint") or object:IsA("TextLabel") or object:IsA("TextButton") then
			-- Propriétés et plancher posés juste après la création (Components.label, TextCaps.Floor) : lire au cycle
			-- suivant.
			task.defer(function()
				if object.Parent ~= nil then
					applyOne(object)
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
