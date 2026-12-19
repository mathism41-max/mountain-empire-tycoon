--!strict
-- Motion : animations d'interface « satisfaisantes » : compteur qui défile (CountUp), objet qui vole (FlyTo), panneau qui glisse à sa place (Slide). Propriétaire : ui-ux.
-- Origine : TweenUtils de Gemini V2 (fichier 1/7), FUSIONNÉ selon docs/gemini/PLAN_INTEGRATION_V2.md §1 (lot G2).
-- Règles pures (courbes, valeurs intermédiaires, arc, décalages) : UI/MotionRules, testées par Motion.spec.
--
-- Ce qui n'est PAS repris du script Gemini, et pourquoi :
-- - FormaterCentimes : doublon de Utilities/Format.Money (le solde suit DEC-081) ; le formateur est injecté.
-- - Pop : 2e UIScale « PopScale » à côté de l'échelle PS5 du HUD ; le pop reste celui d'UI/Feedback (réutilise
--   l'UIScale existant et garde sa valeur d'origine).
-- - Shake : écrivait Position (cassé sous un UIListLayout) ; la secousse reste celle d'UI/Feedback (rotation).
-- Corrections apportées :
-- - Tables FORTES (jamais de clés faibles sur des Instances : sous Roblox l'entrée peut disparaître alors que l'objet
--   existe, revue QA m4 du 2026-12-09) ; chaque entrée est retirée à la fin de l'animation, à son annulation, ou à la
--   destruction de l'objet (Destroying). Rien n'est gardé entre deux animations.
-- - Slide : la place d'origine (ancre) n'est gardée que pendant le glissement ; un 2e Slide pendant le 1er repart de
--   la MÊME ancre (le panneau ne dérive jamais). Sous un UIListLayout / UIGridLayout : fondu (CanvasGroup) ou rien.
-- - « Réduire les mouvements » (GuiService.ReducedMotionEnabled) et le Confort du joueur (réduire les secousses,
--   effets d'action désactivés) : rien ne bouge, la valeur finale s'affiche tout de suite.
-- Affichage seulement : n'envoie rien au serveur, ne décide rien. Ne plante jamais sur un objet détruit en cours.
-- Pas de Init/Start : module sans état global hors des animations en cours.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Format = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("Format"))

local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local MotionRules = require(script.Parent:WaitForChild("MotionRules"))

export type SlideDirection = MotionRules.SlideDirection

export type CountOptions = {
	format: ((number) -> string)?, -- Format.Money par défaut (centimes)
	duration: number?, -- secondes ; par défaut selon l'écart (MotionRules.CountDuration)
	linear: boolean?, -- vitesse constante (argent qui rentre en continu), au lieu de ralentir à la fin
}

export type FlyOptions = {
	duration: number?, -- secondes (0,5 par défaut)
	arc: number?, -- hauteur de l'arc en pixels au-dessus du point le plus haut (0 = ligne droite ; 160 par défaut)
	accelerate: boolean?, -- true (défaut) : accélère vers la cible (pièce qui tombe dans le solde) ; false : ralentit
	shrink: number?, -- taille finale relative (1 = inchangée) : billet qui rapetisse en arrivant
	onArrive: (() -> ())?, -- appelé une fois à l'arrivée (aussi en mode calme) ; jamais si l'animation est annulée
}

export type SlideOptions = {
	distance: number?, -- pixels (48 par défaut)
	duration: number?, -- secondes (0,28 par défaut)
}

type Track = {
	stop: (finish: boolean) -> (), -- finish : afficher l'état final (valeur, place) avant de s'arrêter
	guard: RBXScriptConnection?, -- Destroying de l'objet
}

local DEFAULT_FLY_SECONDS = 0.5
local DEFAULT_ARC_PX = 160
local DEFAULT_SLIDE_PX = 48
local DEFAULT_SLIDE_SECONDS = 0.28

local Motion = {}

-- Tables FORTES, une par genre d'animation (un même texte peut défiler et glisser en même temps).
local counters: { [Instance]: Track } = {}
local flights: { [Instance]: Track } = {}
local slides: { [Instance]: Track } = {}
local shown: { [Instance]: number } = {} -- valeur affichée par un compteur en cours (Motion.CountShown)

-- Pixels écran (AbsolutePosition) -> repère d'un cadre d'origine `origin` sous un UIScale `scale` (pour FlyTo).
Motion.ToLocal = MotionRules.ToLocal

-- Calme : réglage d'accessibilité de Roblox, ou Confort du joueur (UI/Feedback garde les réglages appliqués).
function Motion.IsCalm(): boolean
	local settings = Feedback.GetSettings()
	return MotionRules.IsCalm(Components.reducedMotion(), settings.reduceShake, settings.visualEffects)
end

-- Enregistre une animation : l'éventuelle précédente du même genre est arrêtée SANS finir (la nouvelle reprend la
-- main) ; destruction de l'objet = arrêt et nettoyage de l'entrée.
local function register(registry: { [Instance]: Track }, object: Instance, track: Track)
	registry[object] = track
	track.guard = object.Destroying:Connect(function()
		track.stop(false)
	end)
end

local function release(registry: { [Instance]: Track }, object: Instance, track: Track)
	if registry[object] == track then
		registry[object] = nil
	end
	local guard = track.guard
	if guard then
		guard:Disconnect()
		track.guard = nil
	end
end

-- ===== Compteur qui défile =====

-- Fait défiler `label` de `from` à `to` (entiers, centimes pour l'argent). Un nouvel appel sur le même texte
-- remplace le précédent : partir de Motion.CountShown(label) évite tout saut. Renvoie une fonction d'annulation
-- (affiche alors la valeur finale).
function Motion.CountUp(label: TextLabel, from: number, to: number, options: CountOptions?): () -> ()
	local format: (number) -> string = (options and options.format) or Format.Money
	local previous = counters[label]
	if previous then
		previous.stop(false)
	end
	local duration = if options and options.duration
		then math.max(0, options.duration)
		else MotionRules.CountDuration(from, to)
	if duration <= 0 or Motion.IsCalm() then
		label.Text = format(MotionRules.CountValue(from, to, 1))
		return function() end
	end
	local elapsed = 0
	local active = true
	local step: RBXScriptConnection? = nil
	local track: Track
	track = {
		stop = function(finish: boolean)
			if not active then
				return
			end
			active = false
			if step then
				step:Disconnect()
				step = nil
			end
			release(counters, label, track)
			shown[label] = nil
			if finish and label.Parent ~= nil then
				label.Text = format(MotionRules.CountValue(from, to, 1))
			end
		end,
	}
	register(counters, label, track)
	shown[label] = from
	label.Text = format(MotionRules.CountValue(from, to, 0))
	step = RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		local alpha = elapsed / duration
		local value = MotionRules.CountValue(from, to, alpha, options ~= nil and options.linear == true)
		shown[label] = value
		label.Text = format(value)
		if alpha >= 1 then
			track.stop(true)
		end
	end)
	return function()
		track.stop(true)
	end
end

-- Valeur affichée par le compteur en cours sur `label` (nil : aucun défilement en cours).
function Motion.CountShown(label: TextLabel): number?
	return shown[label]
end

-- ===== Objet qui vole =====

-- Fait voler `object` de `from` à `to` (pixels dans le repère de son parent : voir MotionRules.ToLocal) en arc.
-- Mode calme : l'objet est posé à l'arrivée et onArrive est appelé tout de suite. Renvoie une fonction d'annulation
-- (l'objet s'arrête où il est ; onArrive n'est pas appelé).
function Motion.FlyTo(object: GuiObject, from: Vector2, to: Vector2, options: FlyOptions?): () -> ()
	local opts: FlyOptions = options or {}
	local previous = flights[object]
	if previous then
		previous.stop(false)
	end
	local baseSize = object.Size
	local shrink = math.clamp(opts.shrink or 1, 0.05, 4)
	local function place(point: Vector2)
		object.Position = UDim2.fromOffset(point.X, point.Y)
	end
	local arrive = opts.onArrive
	if Motion.IsCalm() then
		place(to)
		if arrive then
			arrive()
		end
		return function() end
	end
	local duration = math.max(0.05, opts.duration or DEFAULT_FLY_SECONDS)
	local control = MotionRules.ArcControl(from, to, opts.arc or DEFAULT_ARC_PX)
	local accelerate = opts.accelerate ~= false
	local elapsed = 0
	local active = true
	local step: RBXScriptConnection? = nil
	local track: Track
	track = {
		stop = function(_finish: boolean)
			if not active then
				return
			end
			active = false
			if step then
				step:Disconnect()
				step = nil
			end
			release(flights, object, track)
		end,
	}
	register(flights, object, track)
	place(from)
	step = RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		local alpha = math.min(1, elapsed / duration)
		local t = if accelerate then MotionRules.SineIn(alpha) else MotionRules.QuadOut(alpha)
		place(MotionRules.Bezier(from, control, to, t))
		if shrink ~= 1 then
			local k = 1 + (shrink - 1) * t
			object.Size =
				UDim2.new(baseSize.X.Scale * k, baseSize.X.Offset * k, baseSize.Y.Scale * k, baseSize.Y.Offset * k)
		end
		if alpha >= 1 then
			track.stop(true)
			if arrive then
				arrive()
			end
		end
	end)
	return function()
		track.stop(false)
	end
end

-- ===== Panneau qui glisse à sa place =====

local function underLayout(gui: GuiObject): boolean
	local parent = gui.Parent
	return parent ~= nil and parent:FindFirstChildWhichIsA("UIGridStyleLayout") ~= nil
end

-- Fait entrer `gui` en glissant vers SA place actuelle depuis `distance` pixels (direction du mouvement : « Up »
-- monte depuis le bas). Sous un rangement automatique, ou en mode calme : fondu si c'est un CanvasGroup, sinon
-- rien. Renvoie une fonction d'annulation (le panneau est remis à sa place).
function Motion.Slide(gui: GuiObject, direction: SlideDirection, options: SlideOptions?): () -> ()
	local opts: SlideOptions = options or {}
	local duration = math.max(0.05, opts.duration or DEFAULT_SLIDE_SECONDS)
	local previous = slides[gui]
	if previous then
		previous.stop(true) -- remet à la place d'ORIGINE : la nouvelle ancre est la bonne (pas de dérive)
	end
	local canvas: CanvasGroup? = if gui:IsA("CanvasGroup") then gui :: any else nil
	local mode = MotionRules.SlideMode(underLayout(gui), canvas ~= nil, Motion.IsCalm())
	if mode == "None" then
		return function() end
	end
	local anchor = gui.Position
	local opacity = if canvas then canvas.GroupTransparency else 0
	local tween: Tween
	if mode == "Fade" and canvas then
		canvas.GroupTransparency = 1
		tween = TweenService:Create(canvas, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			GroupTransparency = opacity,
		})
	else
		local dx, dy = MotionRules.SlideOffset(direction, opts.distance or DEFAULT_SLIDE_PX)
		gui.Position = anchor + UDim2.fromOffset(dx, dy)
		tween = TweenService:Create(gui, TweenInfo.new(duration, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Position = anchor,
		})
	end
	local active = true
	local track: Track
	track = {
		stop = function(finish: boolean)
			if not active then
				return
			end
			active = false
			release(slides, gui, track)
			tween:Cancel()
			if finish and gui.Parent ~= nil then
				gui.Position = anchor
				if canvas then
					canvas.GroupTransparency = opacity
				end
			end
		end,
	}
	register(slides, gui, track)
	tween.Completed:Connect(function(state: Enum.PlaybackState)
		if state == Enum.PlaybackState.Completed then
			track.stop(true)
		end
	end)
	tween:Play()
	return function()
		track.stop(true)
	end
end

-- Arrête toute animation de Motion sur `object` (compteur : valeur finale ; panneau : à sa place ; vol : sur place).
function Motion.Cancel(object: Instance)
	for _, registry in { counters, flights, slides } do
		local track = registry[object]
		if track then
			track.stop(true)
		end
	end
end

return Motion
