--!strict
-- MenuBlur : léger flou du jeu derrière les menus ouverts, UN seul effet pour tout le jeu. Propriétaire : ui-ux.
-- Demande du créateur (2026-12-11, obligatoire avant la sortie) : le flou vu autour de la carte « Pendant ton absence »
-- derrière tous les menus. Spécification : docs/ui/MENU_BLUR.md ; règles pures : UI/MenuBlurRules (MenuBlur.spec).
--
-- - Un seul BlurEffect « MET_MenuBlur » dans Lighting, créé à la 1re ouverture, ÉTEINT (Enabled = false) dès que plus
--   aucun menu ne le tient : aucun coût hors des menus, jamais un effet par menu (budget PS5).
-- - Chaque menu tient le flou sous une clé (Hold / Release / Set) : deux menus ouverts = même flou (aucun empilement) ;
--   tenir deux fois la même clé ne compte qu'une fois.
-- - Fondu de BlurEffect.Size en 0,25 s (TweenService : temps réel, indépendant du jeu accéléré ou arrêté) ;
--   instantané si « Réduire les mouvements » (Motion.IsCalm). Plus léger sur téléphone ; rien si les effets visuels
--   sont « Désactivés ».
-- - Jamais bloqué : chaque clé peut porter une garde (`guard() -> boolean`, ex. MenuBlur.Shown(écran)) ; tant qu'au
--   moins un menu tient le flou, un garde-fou relit les gardes toutes les 0,5 s et rend le flou d'un menu dont l'écran
--   n'est plus visible deux fois de suite (fermeture ratée, écran détruit, erreur). Aucune boucle par image.
-- - Cohabitation : ne touche JAMAIS la profondeur de champ d'ImageGrade (« MET_CinematicDof ») ni le filtre d'image ;
--   allumer / éteindre passe par ChestArena/ArenaLight.WriteEffect (pendant l'arène des coffres, le souhait est noté et
--   rendu à la sortie). Un module qui rallume l'effet alors qu'aucun menu ne le tient (fin de l'arène, fin de « L'héritage »,
--   LightFreeze) : réteint aussitôt.
--
-- API :
--   MenuBlur.Hold(key: string, guard: (() -> boolean)?)
--   MenuBlur.Release(key: string)
--   MenuBlur.Set(key: string, on: boolean, guard: (() -> boolean)?)
--   MenuBlur.ReleaseAll()
--   MenuBlur.Count(): number
--   MenuBlur.Shown(object: Instance?): boolean        -- objet visible jusqu'à son ScreenGui allumé (garde toute faite)
--   MenuBlur.GetDebug(): { [string]: any }

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Feedback = require(script.Parent:WaitForChild("Feedback"))
local MenuBlurRules = require(script.Parent:WaitForChild("MenuBlurRules"))
local Motion = require(script.Parent:WaitForChild("Motion"))

local EFFECT_NAME = "MET_MenuBlur"

type Holder = { guard: (() -> boolean)?, misses: number }

local MenuBlur = {}

local holders: { [string]: Holder } = {}
local effect: BlurEffect? = nil
local watchedEffect: BlurEffect? = nil
local tween: Tween? = nil
local token = 0
local lastTarget = 0
local wantEnabled = false -- vrai tant qu'un menu tient le flou ou que le fondu de sortie n'est pas fini
local guarding = false
local arenaLight: any = nil
local arenaTried = false

local function count(): number
	local n = 0
	for _ in holders do
		n += 1
	end
	return n
end

-- Allume / éteint par ArenaLight.WriteEffect (souhait gardé pendant l'arène des coffres), sinon directement.
local function writeEnabled(blur: BlurEffect, enabled: boolean)
	if not arenaTried then
		arenaTried = true
		local client = script.Parent.Parent
		local folder = if client then client:FindFirstChild("ChestArena") else nil
		local module = if folder then folder:FindFirstChild("ArenaLight") else nil
		if module and module:IsA("ModuleScript") then
			local ok, result = pcall(require :: any, module)
			if ok and typeof(result) == "table" then
				arenaLight = result
			end
		end
	end
	local light = arenaLight
	if light and typeof(light.WriteEffect) == "function" then
		if pcall(light.WriteEffect, blur, enabled) then
			return
		end
	end
	pcall(function()
		blur.Enabled = enabled
	end)
end

local function ensureEffect(): BlurEffect
	local current = effect
	if current == nil or current.Parent ~= Lighting then
		local existing = Lighting:FindFirstChild(EFFECT_NAME)
		if existing and existing:IsA("BlurEffect") then
			current = existing
		else
			local made = Instance.new("BlurEffect")
			made.Name = EFFECT_NAME
			made.Size = 0
			made.Enabled = false
			made.Parent = Lighting
			current = made
		end
		effect = current
	end
	local blur = current :: BlurEffect
	if watchedEffect ~= blur then
		watchedEffect = blur
		-- Rallumé par un autre module alors qu'aucun menu ne le tient (fin de l'arène ou d'une cinématique qui rend les
		-- effets « tels qu'avant ») : réteint au prochain cycle.
		blur:GetPropertyChangedSignal("Enabled"):Connect(function()
			if blur.Enabled and not wantEnabled then
				task.defer(function()
					if blur.Enabled and not wantEnabled then
						writeEnabled(blur, false)
					end
				end)
			end
		end)
	end
	return blur
end

local function platform(): MenuBlurRules.Platform
	local okInput, preferred = pcall(function(): any
		return (UserInputService :: any).PreferredInput
	end)
	local inputName = if okInput and typeof(preferred) == "EnumItem" then preferred.Name else nil
	local camera = Workspace.CurrentCamera
	return MenuBlurRules.Platform(inputName, if camera then camera.ViewportSize else nil)
end

local function target(): number
	local visual = Feedback.GetSettings().visualEffects
	return MenuBlurRules.Size(count(), platform(), visual)
end

local function finish(blur: BlurEffect, size: number)
	tween = nil
	if size <= 0 then
		wantEnabled = false
		-- Toujours écrit (même déjà éteint) : pendant l'arène, ArenaLight note ce souhait et ne rallumera rien à la sortie.
		writeEnabled(blur, false)
	end
end

-- Pose la taille visée (fondu), allume avant l'entrée, éteint après la sortie.
local function apply()
	local size = target()
	lastTarget = size
	if size <= 0 and not wantEnabled and effect == nil then
		return -- jamais ouvert : rien à créer
	end
	local blur = ensureEffect()
	token += 1
	local mine = token
	local running = tween
	if running then
		tween = nil
		running:Cancel()
	end
	if size > 0 then
		wantEnabled = true
		if not blur.Enabled then
			writeEnabled(blur, true)
		end
	end
	local duration = MenuBlurRules.Fade(Motion.IsCalm())
	if duration <= 0 or math.abs(blur.Size - size) < 0.01 then
		blur.Size = size
		finish(blur, size)
		return
	end
	local fade = TweenService:Create(
		blur,
		TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = size }
	)
	tween = fade
	fade.Completed:Connect(function(state: Enum.PlaybackState)
		if mine == token and state == Enum.PlaybackState.Completed then
			finish(blur, size)
		end
	end)
	fade:Play()
end

-- Garde-fou : tourne seulement tant qu'un menu tient le flou (2 contrôles par seconde, aucune boucle par image).
local function startGuard()
	if guarding then
		return
	end
	guarding = true
	task.spawn(function()
		while next(holders) ~= nil do
			task.wait(MenuBlurRules.GuardSeconds)
			local changed = false
			for key, holder in holders do
				local guard = holder.guard
				if guard then
					local ok, shown = pcall(guard)
					local misses, release = MenuBlurRules.GuardStep(holder.misses, ok and shown == true)
					holder.misses = misses
					if release then
						holders[key] = nil
						changed = true
					end
				end
			end
			-- Rendu aussi si la plateforme ou les effets visuels ont changé pendant que le menu est ouvert.
			if changed or target() ~= lastTarget then
				apply()
			end
		end
		guarding = false
	end)
end

-- ===== API =====

function MenuBlur.Hold(key: string, guard: (() -> boolean)?)
	local holder = holders[key]
	if holder then
		holder.guard = guard
		holder.misses = 0
		return
	end
	holders[key] = { guard = guard, misses = 0 }
	apply()
	startGuard()
end

function MenuBlur.Release(key: string)
	if holders[key] == nil then
		return
	end
	holders[key] = nil
	apply()
end

function MenuBlur.Set(key: string, on: boolean, guard: (() -> boolean)?)
	if on then
		MenuBlur.Hold(key, guard)
	else
		MenuBlur.Release(key)
	end
end

-- Sécurité : rend le flou de tous les menus (fondu de sortie).
function MenuBlur.ReleaseAll()
	if next(holders) == nil then
		return
	end
	table.clear(holders)
	apply()
end

function MenuBlur.Count(): number
	return count()
end

-- Garde toute faite : l'objet est dans le jeu, visible, ainsi que tous ses parents jusqu'à son ScreenGui allumé.
function MenuBlur.Shown(object: Instance?): boolean
	if object == nil or not object:IsDescendantOf(game) then
		return false
	end
	local node: Instance? = object
	while node ~= nil do
		if node:IsA("LayerCollector") then
			return (node :: LayerCollector).Enabled
		elseif node:IsA("GuiObject") then
			if not (node :: GuiObject).Visible then
				return false
			end
		end
		node = node.Parent
	end
	return false
end

function MenuBlur.GetDebug(): { [string]: any }
	local keys = {}
	for key in holders do
		table.insert(keys, key)
	end
	table.sort(keys)
	local blur = effect
	return {
		holders = keys,
		target = lastTarget,
		size = if blur then blur.Size else 0,
		enabled = if blur then blur.Enabled else false,
		guarding = guarding,
	}
end

return MenuBlur
