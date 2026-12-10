--!strict
-- LightingController : éclairage du cycle jour / nuit côté client (lumière interpolée entre étapes clés, fenêtres et lanternes ambre allumées une à une au crépuscule, budget des lumières par vallée, mode bas), affichage seulement. Propriétaire : lead-luau-developer.
--
-- DEC-082 : jour doré, soir orangé, nuit bleutée avec lanternes et fenêtres ambre. Réglages : Config/DayLighting ;
-- règles pures : Utilities/DayLightingRules (tests/unit/DayLighting.spec). AUCUN réseau, aucune décision : l'heure vient
-- de DayCycleController (attributs de Workspace + GetServerTimeNow, décalage admin compris : la nuit forcée par le
-- bouton « Nuit » ou MET_Debug DayCycleSkip est donc suivie, comme les missions de nuit de l'histoire, U0-B).
-- - Lumière : Lighting (ClockTime, Brightness, ExposureCompensation, Ambient, OutdoorAmbient, ColorShift), Atmosphere
--   (Color, Decay seulement : Density / Offset / Haze / Glare restent à DistantViewController), Sky.StarCount, et en
--   mode complet BloomEffect, SunRaysEffect, teinte de MET_ColorCorrection. Interpolée en continu (10 fois / s ; mode
--   bas : 1 fois / s). Un saut d'horloge (bouton admin, fin de cinématique) se fond en TransitionSeconds.
-- - Pause pendant les cinématiques (CinematicController.IsPlaying : la scène d'ouverture règle elle-même ClockTime et
--   l'exposition) et pendant l'arène des coffres (ChestArena/ArenaLight.IsHolding), reprise par un fondu.
-- - Vitres et ampoules (SetGlow) : état logique (bâtiment acheté, maison réveillée : décidé par l'appelant) x heure :
--   « Night » = couleur de lueur en Neon, « Day » = mélange discret sans néon, « Off » = aspect d'origine. Chaque pièce
--   a une graine stable (position du bâtiment + petit écart) : elles s'allument UNE À UNE entre Schedule.OnFrom et OnTo
--   et s'éteignent le matin ; après un saut, rattrapage une à une sur CatchUpSeconds. Sources : VillageLifeController
--   (fenêtres GlowColor, lampadaires, guirlandes), vitres `*_Glass` taguées BuildingModels.NightGlowTag (bâtiments de
--   la station ; objets de l'arbre exclus, SkillVisualController), lampadaires du joueur (genre "Lamp").
-- - PointLight : AUCUNE créée ici. LightAllowed(at) dit aux autres contrôleurs si une lumière peut s'allumer (nuit à sa
--   graine, et pas en mode bas). Lumières des lampadaires du joueur : allumées la nuit, au plus
--   Budget.MaxLightsPerValley - (lumières déjà allumées dans la vallée), les plus proches de la caméra d'abord, coupées
--   au-delà de LampCutStuds. Toutes les lumières des vallées sont comptées (GetDebug, attributs du module).
--   Revue QA du 2026-12-09 (M2) : les autres lumières d'une vallée (village, lanternes des plaques) passent toutes par
--   les quotas de VillageLifeController (somme = MaxLightsPerValley) ; un dépassement est signalé (attribut
--   `LightsOver_<vallée>`, GetDebug `over`) au lieu de passer inaperçu.
-- - Streaming (M1, même revue) : une vitre ou une ampoule sortie du monde reste au registre « en sommeil » (aspect
--   d'origine remis) jusqu'à sa destruction ; à son retour, elle reprend son état logique et son aspect d'origine.
-- - DEC-104 (2026-12-09) : le filtre d'image choisi (Controllers/ImageGradeController, Config/ImageGrade) est posé
--   par-dessus le rendu de chaque pas (exposition, Bloom, SunRays, Decay : ImageGradeRules.Grade), même cadence.
-- - Studio seulement : attribut Lighting.MET_ManualLighting = true -> plus aucune écriture dans Lighting (calibrage à
--   la main) ; attribut numérique Lighting.MET_LightingClock (0..24) -> aperçu de cette heure (captures jour, coucher,
--   nuit) ; absent ou négatif : heure du cycle.
--
-- API publique (client) :
--   LightingController.SetGlow(part, on, spec)          -- vitre ou ampoule pilotée (spec : GlowSpec ci-dessous)
--   LightingController.LightAllowed(at, group?): boolean -- une PointLight à `at` peut-elle être allumée maintenant ?
--   LightingController.IsLitAt(at, group?): boolean      -- nuit à la graine de `at` (sans tenir compte du mode bas)
--   LightingController.GetLevel(): "Full" | "Low"
--   LightingController.GetDebug(): { [string]: any }     -- heure, étape, niveau, pièces suivies, lumières par vallée

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildingModels = require(Shared:WaitForChild("Utilities"):WaitForChild("BuildingModels"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local DayLighting = require(Shared:WaitForChild("Config"):WaitForChild("DayLighting"))
local DayLightingRules = require(Shared:WaitForChild("Utilities"):WaitForChild("DayLightingRules"))
local ImageGradeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ImageGradeRules"))
local NightGlow = require(Shared:WaitForChild("Utilities"):WaitForChild("NightGlow"))
local SkillVisuals = require(Shared:WaitForChild("Config"):WaitForChild("SkillVisuals"))
local World = require(Shared:WaitForChild("Config"):WaitForChild("World"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local DayCycleController = require(script.Parent:WaitForChild("DayCycleController"))
local ImageGradeController = require(script.Parent:WaitForChild("ImageGradeController"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))
-- Arène des coffres (2026-12-10) : la grotte a son propre éclairage (ArenaLight) ; le cycle se met en pause pendant la
-- scène et reprend par son fondu habituel.
local ArenaLight = require(script.Parent.Parent:WaitForChild("ChestArena"):WaitForChild("ArenaLight"))

type LightingLook = DayLighting.LightingLook
type LevelConfig = DayLighting.LevelConfig
-- Aspect d'une vitre ou d'une ampoule pilotée. L'aspect « éteint » (offColor, offMaterial) est celui du PREMIER appel
-- pour cette pièce (l'original) ; les appels suivants ne changent que l'état et la lueur.
export type GlowSpec = {
	onColor: Color3, -- lueur la nuit
	onMaterial: Enum.Material?, -- défaut Neon
	offColor: Color3, -- aspect éteint
	offMaterial: Enum.Material,
	dayMix: number?, -- le jour, allumée : offColor -> onColor à cette part, en offMaterial (défaut Glow.WindowDayMix)
	group: Vector3?, -- position du bâtiment (graine commune + petit écart) ; nil : la pièce seule
}

type LampLight = { light: Light, seed: number }
type ValleyLights = { all: { [Light]: boolean }, lamps: { [Light]: LampLight } }
-- m5 (revue QA) : connexion DescendantAdded gardée pour être coupée quand la vallée quitte le monde.
type WatchedValley = { connection: RBXScriptConnection }

local CONFIG = DayLighting
local GLOW = CONFIG.Glow
local BUDGET = CONFIG.Budget
local BATTR = ClientContract.BuildingAttributes
local PATTR = ClientContract.PlayerAttributes
local MANUAL_ATTRIBUTE = "MET_ManualLighting"
local CLOCK_ATTRIBUTE = "MET_LightingClock"
local TINT_NAME = "MET_ColorCorrection" -- teinte de l'Art (tools/studio/BuildMountain) ; jamais celles des cinématiques
local LAMP_KIND = "Lamp"

local LightingController = {}

-- Références FORTES (correctif du Play du 2026-12-09 : avec des clés faibles, le ramasse-miettes vidait le registre et
-- plus aucune vitre ne s'allumait la nuit ; voir Utilities/NightGlow).
local glow = NightGlow.new()
local valleys: { [Instance]: ValleyLights } = {}
local watchedValleys: { [Instance]: WatchedValley } = {}
local levelName: DayLightingRules.LevelName = "Full"
local level: LevelConfig = CONFIG.Full
local shown: LightingLook? = nil -- dernier rendu appliqué
local lastClock: number? = nil
local blendFrom: LightingLook? = nil
local blendAt = 0
local blendSeconds = CONFIG.TransitionSeconds -- ou la reprise de « L'héritage d'Émile » (1 s)
local jumpBefore: number? = nil -- heure juste avant le dernier saut
local jumpAt: number? = nil -- os.clock() du dernier saut
local paused = false
local currentClock: number? = nil
local currentStage = ""

-- ===== Outils =====

local function studioClock(): number?
	if not RunService:IsStudio() then
		return nil
	end
	local value = Lighting:GetAttribute(CLOCK_ATTRIBUTE)
	if typeof(value) == "number" and value == value and value >= 0 and value < 24 then
		return value
	end
	return nil
end

local function manualInStudio(): boolean
	return RunService:IsStudio() and Lighting:GetAttribute(MANUAL_ATTRIBUTE) == true
end

-- Heure du cycle (aperçu Studio d'abord), nil tant que le serveur n'a pas publié le cycle.
local function readClock(): number?
	local preview = studioClock()
	if preview then
		return preview
	end
	local state = DayCycleController.GetState()
	if state == nil then
		return nil
	end
	-- Accueil pas fini : journée montrée (DayLightingRules.WelcomeClock, Play du 2026-12-10). Profil pas encore chargé :
	-- l'heure vraie (WelcomeOver est posé AVANT DataState = "Loaded" : un joueur qui revient ne voit aucun faux jour).
	local player = Players.LocalPlayer
	local loaded = player:GetAttribute(PATTR.DataState) == "Loaded"
	local over = if loaded then player:GetAttribute(PATTR.WelcomeOver) else true
	return DayLightingRules.WelcomeClock(state.clockTime, over)
end

local function sinceJump(): number?
	return if jumpAt then os.clock() - jumpAt else nil
end

-- Allumée maintenant à cette graine (rattrapage une à une après un saut) ; avant la publication du cycle : éteinte.
local function litNow(seed: number): boolean
	local clock = currentClock
	if clock == nil then
		return false
	end
	return DayLightingRules.LitDuring(clock, jumpBefore, sinceJump(), seed)
end

local function seedAt(at: Vector3, group: Vector3?): number
	local own = DayLightingRules.Seed(at)
	if group == nil then
		return own
	end
	return DayLightingRules.GroupSeed(DayLightingRules.Seed(group), own, CONFIG.Schedule.GroupJitter)
end

local function robloxQuality(): number?
	local ok, value = pcall(function(): any
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel
	end)
	if not ok or typeof(value) ~= "EnumItem" then
		return nil
	end
	local n = (value :: EnumItem).Value
	return if n >= 1 then n else nil
end

local function refreshLevel()
	levelName = DayLightingRules.Level(SettingsController.Get(), robloxQuality())
	level = if levelName == "Low" then CONFIG.Low else CONFIG.Full
	script:SetAttribute("LightingLevel", levelName)
	Lighting:SetAttribute("MET_LightingLevel", levelName)
end

-- ===== Lumière (Lighting, Atmosphere, Sky, effets) =====

local function applyLook(look: LightingLook)
	Lighting.ClockTime = look.Sun
	Lighting.Brightness = look.Brightness
	Lighting.ExposureCompensation = look.Exposure
	Lighting.Ambient = look.Ambient
	Lighting.OutdoorAmbient = look.OutdoorAmbient
	Lighting.ColorShift_Top = look.ShiftTop
	Lighting.ColorShift_Bottom = look.ShiftBottom
	-- Calibrage manuel de la brume (DistantViewController) : couleur de la brume laissée à la main aussi.
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere and not (RunService:IsStudio() and Lighting:GetAttribute("MET_ManualAtmosphere") == true) then
		atmosphere.Color = look.FogColor
		atmosphere.Decay = look.FogDecay
	end
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if sky then
		local stars = math.floor(look.Stars * level.StarFactor + 0.5)
		if sky.StarCount ~= stars then
			sky.StarCount = stars
		end
	end
	if level.PostEffects then
		local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
		if bloom then
			bloom.Threshold = look.BloomThreshold
			bloom.Intensity = look.BloomIntensity
		end
		local rays = Lighting:FindFirstChildOfClass("SunRaysEffect")
		if rays then
			rays.Intensity = look.SunRays
		end
	end
	-- Teinte : une simple couleur, posée aussi en mode bas (le coucher orangé en dépend).
	local tint = Lighting:FindFirstChild(TINT_NAME)
	if tint and tint:IsA("ColorCorrectionEffect") then
		tint.TintColor = look.Tint
	end
end

local function lightingStep()
	local clock = readClock()
	currentClock = clock
	if clock == nil or not CONFIG.Enabled then
		return
	end
	currentStage = DayLightingRules.Stage(clock)
	local now = os.clock()
	if DayLightingRules.IsJump(lastClock, clock) then
		jumpBefore = lastClock
		jumpAt = now
		blendFrom = shown
		blendAt = now
		blendSeconds = CONFIG.TransitionSeconds
	end
	lastClock = clock
	if CinematicController.IsPlaying() or manualInStudio() or ArenaLight.IsHolding() then
		paused = true
		return
	end
	if paused then
		-- Reprise : fondu depuis le dernier rendu (la cinématique a remis ses propres valeurs).
		paused = false
		blendFrom = shown
		blendAt = now
		-- « L'héritage d'Émile » : reprise en 1 s (risque 4) ; les autres cinématiques : TransitionSeconds.
		blendSeconds = CinematicController.TakeResumeBlend() or CONFIG.TransitionSeconds
	end
	local target = DayLightingRules.Sample(clock)
	local look = target
	local from = blendFrom
	if from then
		local alpha = (now - blendAt) / math.max(0.01, blendSeconds)
		if alpha >= 1 then
			blendFrom = nil
		else
			look = DayLightingRules.LerpLook(from, target, DayLightingRules.Smooth(alpha))
		end
	end
	-- DEC-104 : filtre d'image choisi posé par-dessus l'éclairage (« Actuel » : rendu d'origine). `shown` reste
	-- l'éclairage sans filtre : les fondus du cycle ne dépendent pas du filtre.
	applyLook(ImageGradeRules.Grade(look, ImageGradeController.Current()))
	shown = look
end

-- ===== Vitres et ampoules =====

function LightingController.SetGlow(part: BasePart, on: boolean, spec: GlowSpec)
	-- Graine calculée au premier enregistrement seulement (la pièce ne bouge pas).
	local entry = glow.entries[part]
	local seed = if entry then entry.seed else seedAt(part.Position, spec.group)
	-- Changement logique (achat, réveil) : appliqué tout de suite (les effets d'achat restent visibles).
	NightGlow.Set(glow, part, on, {
		onColor = spec.onColor,
		onMaterial = spec.onMaterial,
		offColor = spec.offColor,
		offMaterial = spec.offMaterial,
		dayMix = spec.dayMix or GLOW.WindowDayMix,
	}, seed, litNow(seed))
end

function LightingController.IsLitAt(at: Vector3, group: Vector3?): boolean
	return litNow(seedAt(at, group))
end

function LightingController.LightAllowed(at: Vector3, group: Vector3?): boolean
	return level.PointLights and LightingController.IsLitAt(at, group)
end

function LightingController.GetLevel(): DayLightingRules.LevelName
	return levelName
end

local function inWorld(part: BasePart): boolean
	return part:IsDescendantOf(Workspace)
end

local function glowStep()
	NightGlow.Step(glow, litNow, inWorld)
	local counts = NightGlow.Counts(glow)
	local text = `{counts.night}/{counts.on} ({counts.total}, {counts.asleep} hors du monde)`
	script:SetAttribute("GlowNight", text)
	Lighting:SetAttribute("MET_GlowNight", text)
end

local function glowColorOf(part: BasePart): Color3?
	local value = part:GetAttribute("GlowColor")
	if typeof(value) == "Color3" then
		return value
	elseif typeof(value) == "string" then
		local ok, color = pcall(Color3.fromHex, value)
		return if ok then color else nil
	end
	return nil
end

-- Objets de l'arbre (SkillVisualController) : leur allumage leur appartient.
local function inSkillObject(part: Instance): boolean
	local node: Instance? = part.Parent
	while node and node ~= Workspace do
		if CollectionService:HasTag(node, SkillVisuals.Tag) then
			return true
		end
		node = node.Parent
	end
	return false
end

local function groupOf(part: BasePart): Vector3?
	local model = part:FindFirstAncestorWhichIsA("Model")
	return if model then model:GetPivot().Position else nil
end

-- Vitre `*_Glass` d'un bâtiment (tag BuildingModels.NightGlowTag posé par le serveur, ou nom `*_Glass` sous une
-- vallée) : toujours « allumée » logiquement (le bâtiment existe), lueur GlowColor si présente, sinon ambre ; une pièce
-- déjà pilotée (VillageLifeController : maisons endormies, étapes pas encore ouvertes) n'est pas reprise.
local function onTaggedGlass(instance: Instance)
	if not instance:IsA("BasePart") then
		return
	end
	local part = instance :: BasePart
	if NightGlow.Has(glow, part) or inSkillObject(part) then
		return
	end
	LightingController.SetGlow(part, true, {
		onColor = glowColorOf(part) or GLOW.WarmColor,
		offColor = part.Color,
		offMaterial = part.Material,
		dayMix = GLOW.WindowDayMix,
		group = groupOf(part),
	})
end

-- ===== Lampadaires du joueur et budget des lumières par vallée =====

local function valleyLights(valley: Instance): ValleyLights
	local entry = valleys[valley]
	if entry == nil then
		entry = { all = {}, lamps = {} } -- références fortes (purgées par budgetStep)
		valleys[valley] = entry
	end
	return entry :: ValleyLights
end

local function isGlowBulb(part: BasePart): boolean
	if part.Material == Enum.Material.Neon or glowColorOf(part) ~= nil then
		return true
	end
	local name = part.Name
	return string.sub(name, -6) == "_Light" or string.sub(name, -6) == "_Glass"
end

local function registerLamp(model: Model, valley: Instance)
	local group = model:GetPivot().Position
	local lights = valleyLights(valley)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and not NightGlow.Has(glow, descendant) and isGlowBulb(descendant) then
			LightingController.SetGlow(descendant, true, {
				onColor = glowColorOf(descendant)
					or (if descendant.Material == Enum.Material.Neon then descendant.Color else GLOW.LanternColor),
				offColor = GLOW.LampDarkColor,
				offMaterial = Enum.Material.SmoothPlastic,
				dayMix = GLOW.BulbDayMix,
				group = group,
			})
		elseif descendant:IsA("Light") then
			lights.lamps[descendant] = { light = descendant, seed = seedAt(group, nil) }
			descendant.Enabled = false -- décidé au prochain contrôle du budget
		end
	end
end

local function onValleyDescendant(instance: Instance, valley: Instance)
	if instance:IsA("Light") then
		valleyLights(valley).all[instance] = true
	elseif instance:IsA("BasePart") and string.sub(instance.Name, -6) == "_Glass" then
		-- Filet de sécurité : toute vitre `*_Glass` d'une vallée s'allume la nuit, avec ou sans tag ni GlowColor.
		task.defer(onTaggedGlass, instance)
	elseif instance:IsA("Model") and instance:GetAttribute(BATTR.Kind) == LAMP_KIND then
		task.defer(function()
			if instance.Parent then
				registerLamp(instance, valley)
			end
		end)
	end
end

local function watchValley(valley: Instance)
	if watchedValleys[valley] then
		return
	end
	watchedValleys[valley] = {
		connection = valley.DescendantAdded:Connect(function(instance: Instance)
			onValleyDescendant(instance, valley)
		end),
	}
	for _, instance in valley:GetDescendants() do
		onValleyDescendant(instance, valley)
	end
end

local function valleysContainer(): Instance?
	local map = Workspace:FindFirstChild(World.MapName)
	return if map then map:FindFirstChild(World.ValleysFolderName) else nil
end

local function positionOf(light: Light): Vector3?
	local parent = light.Parent
	if parent == nil then
		return nil
	elseif parent:IsA("BasePart") then
		return parent.Position
	elseif parent:IsA("Attachment") then
		return parent.WorldPosition
	end
	return nil
end

-- Une passe par seconde : compte les lumières de chaque vallée, puis allume les lumières des lampadaires du joueur dans
-- ce qui reste du budget (les plus proches de la caméra d'abord).
local function budgetStep()
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else nil
	local report: { [string]: any } = {}
	for valley, lights in valleys do
		if not valley:IsDescendantOf(Workspace) then
			valleys[valley] = nil
			local watched = watchedValleys[valley]
			watchedValleys[valley] = nil
			if watched then
				watched.connection:Disconnect() -- m5 : un retour de la vallée ne double pas les connexions
			end
		else
			local total, othersOn = 0, 0
			for light in lights.all do
				if not light:IsDescendantOf(Workspace) then
					lights.all[light] = nil
					lights.lamps[light] = nil
				else
					total += 1
					if lights.lamps[light] == nil and light.Enabled then
						othersOn += 1
					end
				end
			end
			local list: { LampLight } = {}
			local candidates: { DayLightingRules.LightCandidate } = {}
			for _, lamp in lights.lamps do
				local at = positionOf(lamp.light)
				local distance = if eye and at then (eye - at).Magnitude else math.huge
				table.insert(list, lamp)
				table.insert(candidates, {
					distance = distance,
					-- MET_CineHidden : lumière cachée par une cinématique (HeritageScene), jamais rallumée pendant ce temps.
					wanted = level.PointLights
						and litNow(lamp.seed)
						and distance <= BUDGET.LampCutStuds
						and lamp.light:GetAttribute("MET_CineHidden") ~= true,
				})
			end
			local allowance = DayLightingRules.Allowance(BUDGET.MaxLightsPerValley, othersOn)
			local picked = DayLightingRules.PickLights(candidates, allowance)
			local lampsOn = 0
			for index, lamp in list do
				local on = picked[index] == true
				if lamp.light.Enabled ~= on then
					lamp.light.Enabled = on
				end
				if on then
					lampsOn += 1
				end
			end
			local over = math.max(0, othersOn + lampsOn - BUDGET.MaxLightsPerValley)
			report[valley.Name] = { total = total, othersOn = othersOn, lamps = #list, lampsOn = lampsOn, over = over }
			script:SetAttribute(`Lights_{valley.Name}`, `{othersOn + lampsOn}/{BUDGET.MaxLightsPerValley} ({total})`)
			-- M2 : alerte visible (MET_Debug, Propriétés) si les lumières des autres sources dépassent le budget.
			script:SetAttribute(`LightsOver_{valley.Name}`, if over > 0 then over else nil)
		end
	end
	return report
end

local lastReport: { [string]: any } = {}

function LightingController.GetDebug(): { [string]: any }
	local counts = NightGlow.Counts(glow)
	return {
		clock = currentClock,
		stage = currentStage,
		level = levelName,
		paused = paused,
		blending = blendFrom ~= nil,
		glowParts = counts.total,
		glowOn = counts.on,
		glowNight = counts.night,
		glowAsleep = counts.asleep, -- M1 : vitres et ampoules hors du monde (streaming), gardées en sommeil
		valleys = lastReport,
		budget = BUDGET.MaxLightsPerValley,
	}
end

function LightingController.Init() end

function LightingController.Start()
	if not CONFIG.Enabled then
		return
	end
	refreshLevel()
	SettingsController.Changed:Connect(refreshLevel)
	pcall(function()
		UserSettings()
			:GetService("UserGameSettings")
			:GetPropertyChangedSignal("SavedQualityLevel")
			:Connect(refreshLevel)
	end)
	local tag = BuildingModels.NightGlowTag
	CollectionService:GetInstanceAddedSignal(tag):Connect(onTaggedGlass)
	for _, instance in CollectionService:GetTagged(tag) do
		onTaggedGlass(instance)
	end
	-- Lumière : pas court (interpolation continue).
	task.spawn(function()
		while true do
			local ok, err = pcall(lightingStep)
			if not ok then
				warn(`[Lighting] Erreur : {err}`)
			end
			script:SetAttribute("LightingStage", currentStage)
			Lighting:SetAttribute("MET_LightingStage", currentStage)
			task.wait(level.UpdateSeconds)
		end
	end)
	-- Vitres et ampoules : une à une.
	task.spawn(function()
		while true do
			local ok, err = pcall(glowStep)
			if not ok then
				warn(`[Lighting] Vitres : {err}`)
			end
			task.wait(level.GlowSeconds)
		end
	end)
	-- Vallées (streaming) et budget des lumières.
	task.spawn(function()
		local round = 0
		while true do
			if round % 2 == 0 then
				local container = valleysContainer()
				if container then
					for _, valley in container:GetChildren() do
						watchValley(valley)
					end
				end
			end
			round += 1
			local ok, result = pcall(budgetStep)
			if ok then
				lastReport = result
			else
				warn(`[Lighting] Budget : {result}`)
			end
			task.wait(BUDGET.CheckSeconds)
		end
	end)
end

return LightingController
