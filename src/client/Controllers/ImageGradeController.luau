--!strict
-- ImageGradeController : filtre d'image choisi (DEC-104 : plus net, plus contrasté, un peu plus sombre) et profondeur de champ des cinématiques, côté client ; affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Réglages : Config/ImageGrade (« Actuel » par défaut tant que le créateur n'a pas choisi ; puis A, B, C). Règles
--   pures : Utilities/ImageGradeRules. Le filtre se pose PAR-DESSUS l'éclairage jour / nuit :
--   LightingController (exposition, Bloom, SunRays, Decay) lit Current() à sa cadence habituelle ;
--   DistantViewController (Density, Haze, Glare) se réapplique sur Changed. Ici : un ColorCorrectionEffect propre
--   « MET_ImageGrade » (contraste, saturation, luminosité ; éteint pour « Actuel »), BloomEffect.Size, profondeur de
--   champ. Aucun travail par image : tout est posé au changement de réglage ou de cinématique.
-- - Changer de réglage : menu admin (R1 / touche 5, AdminController -> Cycle) ou attribut de Lighting
--   « MET_ImageGrade » = nom du réglage (barre de commande du client en Studio, ou posé par le serveur pour tous).
-- - Profondeur de champ (DepthOfFieldEffect « MET_CinematicDof ») : allumée seulement pendant une cinématique
--   (CinematicController.Started / Ended), jamais en jeu ; éteinte si les effets d'image sont coupés (Paramètres,
--   graphisme « post » 0 ou mode performance).
--
-- API :
--   ImageGradeController.Current(): ImageGrade.Preset
--   ImageGradeController.CurrentIndex(): number
--   ImageGradeController.Set(index: number)
--   ImageGradeController.Cycle(): ImageGrade.Preset      -- réglage suivant (menu admin)
--   ImageGradeController.Changed : Signal<(ImageGrade.Preset)>

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ImageGrade = require(Shared:WaitForChild("Config"):WaitForChild("ImageGrade"))
local ImageGradeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ImageGradeRules"))
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))
local SettingsRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SettingsRules"))

local ArenaLight = require(script.Parent.Parent:WaitForChild("ChestArena"):WaitForChild("ArenaLight"))

local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))

local GRADE_NAME = "MET_ImageGrade"
local DOF_NAME = "MET_CinematicDof"
local BLOOM_SIZE_ATTRIBUTE = "MET_PlaceBloomSize" -- taille d'origine du Bloom de la place (remise pour « Actuel »)

local ImageGradeController = {}

ImageGradeController.Changed = Signal.new() :: Signal.Signal<ImageGrade.Preset>

local current = ImageGrade.Default
local postAllowed = true

function ImageGradeController.Current(): ImageGrade.Preset
	return ImageGradeRules.Preset(current)
end

function ImageGradeController.CurrentIndex(): number
	return current
end

local function gradeEffect(): ColorCorrectionEffect
	local existing = Lighting:FindFirstChild(GRADE_NAME)
	if existing and existing:IsA("ColorCorrectionEffect") then
		return existing
	end
	local effect = Instance.new("ColorCorrectionEffect")
	effect.Name = GRADE_NAME
	effect.Enabled = false
	effect.Parent = Lighting
	return effect
end

local function applyStatic(preset: ImageGrade.Preset)
	local effect = gradeEffect()
	local neutral = preset.Contrast == 0 and preset.Saturation == 0 and preset.Brightness == 0
	effect.Contrast = preset.Contrast
	effect.Saturation = preset.Saturation
	effect.Brightness = preset.Brightness
	effect.TintColor = Color3.new(1, 1, 1)
	-- QA 2, S3-14 : pendant l'arène des coffres, le souhait (allumer OU éteindre) est noté et rendu à la sortie.
	ArenaLight.WriteEffect(effect, not neutral)
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if bloom then
		if bloom:GetAttribute(BLOOM_SIZE_ATTRIBUTE) == nil then
			bloom:SetAttribute(BLOOM_SIZE_ATTRIBUTE, bloom.Size)
		end
		local original = bloom:GetAttribute(BLOOM_SIZE_ATTRIBUTE)
		local size = preset.BloomSize or (if typeof(original) == "number" then original else bloom.Size)
		bloom.Size = math.clamp(size, 0, 56)
	end
	Lighting:SetAttribute(ImageGrade.AttributeName, preset.Name)
end

function ImageGradeController.Set(index: number)
	local resolved = ImageGradeRules.Index(index)
	local changed = resolved ~= current
	current = resolved
	local preset = ImageGradeRules.Preset(resolved)
	applyStatic(preset)
	if changed then
		ImageGradeController.Changed:Fire(preset)
	end
end

function ImageGradeController.Cycle(): ImageGrade.Preset
	ImageGradeController.Set(ImageGradeRules.Next(current))
	return ImageGradeController.Current()
end

-- ===== Profondeur de champ (cinématiques seulement) =====

local function readPost()
	local ok, settings = pcall(SettingsController.Get)
	if not ok or typeof(settings) ~= "table" then
		return
	end
	local s = settings :: any
	local graphics = if s.perf
		then SettingsRules.PresetGraphics(SettingsRules.Enums.Preset.Low, s.graphics)
		else SettingsRules.PresetGraphics(s.preset, s.graphics)
	local effective = graphics or s.graphics
	local post = if typeof(effective) == "table" then effective.post else nil
	postAllowed = not (s.perf == true or post == 0 or s.comfort.visualEffects == 2)
end

local function setDof(on: boolean)
	local existing = Lighting:FindFirstChild(DOF_NAME)
	if not on then
		if existing and existing:IsA("DepthOfFieldEffect") then
			ArenaLight.WriteEffect(existing, false)
		end
		return
	end
	local effect: DepthOfFieldEffect
	if existing and existing:IsA("DepthOfFieldEffect") then
		effect = existing
	else
		effect = Instance.new("DepthOfFieldEffect")
		effect.Name = DOF_NAME
		effect.Parent = Lighting
	end
	local dof = ImageGrade.DepthOfField
	effect.FarIntensity = dof.FarIntensity
	effect.NearIntensity = dof.NearIntensity
	effect.FocusDistance = dof.FocusDistance
	effect.InFocusRadius = dof.InFocusRadius
	ArenaLight.WriteEffect(effect, postAllowed)
end

-- ===== Cycle de vie =====

function ImageGradeController.Init() end

function ImageGradeController.Start()
	readPost()
	setDof(false)
	-- Réglage posé sur Lighting (serveur ou barre de commande) ; sinon le défaut de la configuration.
	local named = ImageGradeRules.FindByName(Lighting:GetAttribute(ImageGrade.AttributeName))
	current = named or ImageGrade.Default
	applyStatic(ImageGradeController.Current())
	Lighting:GetAttributeChangedSignal(ImageGrade.AttributeName):Connect(function()
		local index = ImageGradeRules.FindByName(Lighting:GetAttribute(ImageGrade.AttributeName))
		if index and index ~= current then
			ImageGradeController.Set(index)
		end
	end)
	SettingsController.Changed:Connect(function()
		readPost()
		if CinematicController.IsPlaying() then
			setDof(true)
		end
	end)
	CinematicController.Started:Connect(function()
		setDof(true)
	end)
	CinematicController.Ended:Connect(function()
		setDof(false)
	end)
end

return ImageGradeController
