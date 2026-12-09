--!strict
-- Framing : cadrage de « L'héritage d'Émile » selon le format de l'écran (risque 7, §1.4 du découpage) : pas d'élargissement en 4/3 ; léger zoom des plans 3c et 8b selon le format ; contrôle du sujet clé de chaque plan par Camera:WorldToViewportPoint (zone sûre 44 % de la largeur du 16/9 x 60 % de la hauteur), resserrement doux s'il en sort ; silhouette du plan 8b d'au moins 6 % de la hauteur (sinon l'angle de vue se resserre de 2° en 2°, 20° au plus serré) ; simulation d'un format par bandes noires (débogage). Propriétaire : lead-luau-developer.
--
-- Règles pures : HeritageCinematicRules.ZoomFactor, SafeTangents, Correction, TightenFov, SimulatedFov (testées). Une
-- coupe repart sans correction lissée ; pendant un plan, la correction s'approche en douceur (CorrectionRate). Chaque
-- plan corrigé écrit une ligne « [Heritage] cadre : … » (preuve du risque 7), et le bilan compte les plans corrigés.
--
-- API :
--   Framing.New(targetAspect?, playerGui?): State        -- targetAspect = format simulé (bandes noires), nil = écran réel
--   Framing.Aspect(state, camera): number                -- format jugé (simulé ou réel)
--   Framing.Apply(state, camera, base, fov, shotIndex, shotCode, subject?, subjectHeight?, minShare?, dt)
--   Framing.Summary(state): string ; Framing.Destroy(state)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HeritageCinematic = require(Shared:WaitForChild("Config"):WaitForChild("HeritageCinematic"))
local Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("HeritageCinematicRules"))

export type State = {
	target: number?,
	gui: ScreenGui?,
	bars: { Frame },
	shot: number,
	yaw: number,
	pitch: number,
	tightFov: number?, -- angle de vue resserré (plan en cours) pour la taille du sujet
	logged: { [number]: boolean },
	corrected: number,
	maxDeg: number,
}

local Framing = {}

local GUI_NAME = "MET_CinematicHeritageAspect"
local CFG = HeritageCinematic.Framing

Framing.GuiName = GUI_NAME

function Framing.New(target: number?, playerGui: Instance?): State
	local state: State = {
		target = target,
		gui = nil,
		bars = {},
		shot = 0,
		yaw = 0,
		pitch = 0,
		tightFov = nil,
		logged = {},
		corrected = 0,
		maxDeg = 0,
	}
	if target and playerGui then
		local gui = Instance.new("ScreenGui")
		gui.Name = GUI_NAME
		gui.IgnoreGuiInset = true
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 20 -- sous les calques de la cinématique (21)
		for index = 1, 2 do
			local bar = Instance.new("Frame")
			bar.Name = `Bar{index}`
			bar.BackgroundColor3 = Color3.new(0, 0, 0)
			bar.BorderSizePixel = 0
			bar.Size = UDim2.fromScale(0, 0)
			bar.Parent = gui
			table.insert(state.bars, bar)
		end
		gui.Parent = playerGui
		state.gui = gui
	end
	return state
end

local function screenAspect(camera: Camera): number
	local viewport = camera.ViewportSize
	return if viewport.Y > 0 then viewport.X / viewport.Y else CFG.DesignAspect
end

function Framing.Aspect(state: State, camera: Camera): number
	return state.target or screenAspect(camera)
end

-- Bandes noires du format simulé (côtés si l'écran est plus large, haut et bas s'il est plus étroit).
local function layoutBars(state: State, screen: number)
	local target = state.target
	if target == nil or #state.bars < 2 then
		return
	end
	local a, b = state.bars[1], state.bars[2]
	if target < screen then
		local share = (1 - target / screen) / 2
		a.Position, a.Size = UDim2.fromScale(0, 0), UDim2.fromScale(share, 1)
		b.Position, b.Size = UDim2.fromScale(1 - share, 0), UDim2.fromScale(share, 1)
	else
		local share = (1 - screen / target) / 2
		a.Position, a.Size = UDim2.fromScale(0, 0), UDim2.fromScale(1, share)
		b.Position, b.Size = UDim2.fromScale(0, 1 - share), UDim2.fromScale(1, share)
	end
end

function Framing.Apply(
	state: State,
	camera: Camera,
	base: CFrame,
	fov: number,
	shotIndex: number,
	shotCode: string,
	subject: Vector3?,
	subjectHeight: number?,
	minShare: number?,
	dt: number
)
	local screen = screenAspect(camera)
	local target = state.target or screen
	layoutBars(state, screen)
	local cut = shotIndex ~= state.shot
	if cut then
		state.shot = shotIndex
		state.tightFov = nil
	end
	local visibleFov = fov * Rules.ZoomFactor(HeritageCinematic.Zooms[shotCode], target, CFG)
	if state.tightFov then
		visibleFov = math.min(visibleFov, state.tightFov :: number)
	end
	local setFov = Rules.SimulatedFov(visibleFov, screen, target)
	camera.CFrame = base
	camera.FieldOfView = setFov
	local wantYaw, wantPitch = 0, 0
	if subject then
		local local_ = base:PointToObjectSpace(subject)
		local depth = -local_.Z
		local inFront = depth > 0.05
		local tx = if inFront then local_.X / depth else local_.X
		local ty = if inFront then local_.Y / depth else 0
		-- Tangentes rapportées au champ VISIBLE (format simulé : le champ réglé est plus grand que le champ jugé).
		local allowX, allowY = Rules.SafeTangents(visibleFov, target, CFG)
		local yaw, pitch, outside = Rules.Correction(tx, ty, inFront, allowX, allowY, CFG.MaxCorrectionDeg)
		wantYaw, wantPitch = yaw, pitch
		-- Taille du sujet (silhouette du plan 8b) : part de la hauteur visible.
		if subjectHeight and minShare and inFront then
			local share = subjectHeight / (2 * depth * math.tan(math.rad(visibleFov) / 2))
			local tightened = Rules.TightenFov(visibleFov, share, minShare, CFG.FovStep, CFG.MinFov)
			if tightened < visibleFov - 1e-3 then
				state.tightFov = tightened
				if not state.logged[-shotIndex] then
					state.logged[-shotIndex] = true
					print(
						`[Heritage] cadre : plan {shotCode}, sujet à {string.format("%.1f", share * 100)} % de la hauteur, `
							.. `angle de vue resserré à {string.format("%.0f", tightened)}°`
					)
				end
			end
		end
		if outside and not state.logged[shotIndex] then
			state.logged[shotIndex] = true
			state.corrected += 1
			print(
				`[Heritage] cadre : plan {shotCode}, sujet hors de la zone sûre (format {string.format("%.2f", target)}), `
					.. `resserré de {string.format("%.1f", yaw)}° / {string.format("%.1f", pitch)}°`
			)
		end
	end
	if cut then
		state.yaw, state.pitch = wantYaw, wantPitch
	else
		local k = 1 - math.exp(-CFG.CorrectionRate * math.max(dt, 0))
		state.yaw += (wantYaw - state.yaw) * k
		state.pitch += (wantPitch - state.pitch) * k
	end
	state.maxDeg = math.max(state.maxDeg, math.abs(state.yaw), math.abs(state.pitch))
	if math.abs(state.yaw) > 1e-3 or math.abs(state.pitch) > 1e-3 then
		camera.CFrame = base * CFrame.Angles(0, -math.rad(state.yaw), 0) * CFrame.Angles(math.rad(state.pitch), 0, 0)
	end
end

function Framing.Summary(state: State): string
	return `{state.corrected} plan(s) resserré(s), au plus {string.format("%.1f", state.maxDeg)}°`
		.. (if state.target then ` (format simulé {string.format("%.2f", state.target :: number)})` else "")
end

function Framing.Destroy(state: State)
	local gui = state.gui
	if gui then
		gui:Destroy()
	end
	state.gui = nil
	table.clear(state.bars)
end

return Framing
