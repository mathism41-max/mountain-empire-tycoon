--!strict
-- LiftMotion : mouvement local du téléski réparé de la « nouvelle boucle du début » (poulie qui tourne, perches qui avancent le long du câble) sur le modèle construit par le serveur (TrackModels.CreateLift restauré). Aucune pièce créée, rien d'envoyé. Propriétaire : lead-luau-developer.
--
-- - La perche n° i glisse vers la place de la n° i+1 (hauteur du câble et du sol interpolées), puis reprend sa place :
--   la file avance sans fin. La dernière s'efface en arrivant à la gare du haut. La poulie tourne à la vitesse du câble.
-- - `travel` (studs parcourus) vient de l'appelant : le passage du décor au vrai téléski ne fait pas sauter les perches.
--
-- API :
--   LiftMotion.New(model): Motion?            -- nil : ni poulie ni perche dans ce modèle
--   LiftMotion.Place(motion, travel, eye)     -- pose tout à cette distance ; loin de `eye` : rien n'est touché
--   LiftMotion.Rest(motion)                   -- remet chaque pièce à sa place d'origine

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"):WaitForChild("RepairLift"))
local HeritageLiftRules = require(Shared:WaitForChild("Utilities"):WaitForChild("HeritageLiftRules"))

type Hanger = { rod: BasePart, bar: BasePart, head: Vector3, length: number, facing: CFrame, shown: number }
type Wheel = { part: BasePart, offset: CFrame }
export type Motion = {
	model: Model,
	hub: CFrame,
	wheels: { Wheel },
	hangers: { Hanger },
	spacing: number,
}

local LiftMotion = {}

local function hubOf(pulley: Model): CFrame
	local markers = pulley:FindFirstChild("Markers")
	local axis = if markers then markers:FindFirstChild("HubAxis") else nil
	local pivot = pulley:GetPivot()
	if axis and axis:IsA("Attachment") then
		return CFrame.new(axis.WorldPosition) * pivot.Rotation
	end
	return pivot * CFrame.new(0, 3.75, 0)
end

function LiftMotion.New(model: Model): Motion?
	local kit = model:FindFirstChild(HeritageLiftRules.KitFolder)
	local pulley = if kit then kit:FindFirstChild(HeritageLiftRules.PulleyName) else nil
	if pulley == nil or not pulley:IsA("Model") then
		return nil
	end
	local hub = hubOf(pulley)
	local wheels: { Wheel } = {}
	for _, part in pulley:GetDescendants() do
		if
			part:IsA("BasePart")
			and (string.find(part.Name, "Wheel", 1, true) or string.find(part.Name, "_Bolt_", 1, true))
		then
			table.insert(wheels, { part = part, offset = hub:ToObjectSpace(part.CFrame) })
		end
	end
	local hangers: { Hanger } = {}
	local rod: BasePart? = nil
	for _, child in model:GetChildren() do
		if not child:IsA("BasePart") then
			continue
		elseif child.Name == "Hanger" then
			rod = child
		elseif child.Name == "Bar" and rod then
			local length = rod.Size.Y
			table.insert(hangers, {
				rod = rod,
				bar = child,
				head = (rod.CFrame * CFrame.new(0, length / 2, 0)).Position,
				length = length,
				facing = child.CFrame.Rotation,
				shown = length,
			})
			rod = nil
		end
	end
	-- L'ordre d'arrivée chez le client n'est pas garanti : rangées depuis la poulie.
	local from = hub.Position
	table.sort(hangers, function(a, b)
		return (a.head - from).Magnitude < (b.head - from).Magnitude
	end)
	local spacing = if #hangers >= 2 then ((hangers[2].head - hangers[1].head) * Vector3.new(1, 0, 1)).Magnitude else 0
	if #wheels == 0 and #hangers == 0 then
		return nil
	end
	return { model = model, hub = hub, wheels = wheels, hangers = hangers, spacing = spacing }
end

local function setHanger(hanger: Hanger, head: Vector3, length: number, parts: { BasePart }, frames: { CFrame })
	if math.abs(length - hanger.shown) > 0.04 then
		hanger.shown = length
		hanger.rod.Size = Vector3.new(hanger.rod.Size.X, length, hanger.rod.Size.Z)
	end
	table.insert(parts, hanger.rod)
	table.insert(frames, CFrame.new(head - Vector3.new(0, length / 2, 0)))
	table.insert(parts, hanger.bar)
	table.insert(frames, CFrame.new(head - Vector3.new(0, length, 0)) * hanger.facing)
end

function LiftMotion.Place(motion: Motion, travel: number, eye: Vector3)
	local parts: { BasePart } = {}
	local frames: { CFrame } = {}
	local reach = Config.MotionStuds
	if (motion.hub.Position - eye).Magnitude < reach then
		-- Vu du dessus, le brin des perches (à gauche, -X) remonte la ligne (+Z) : angle positif autour de Y.
		local turn = motion.hub * CFrame.Angles(0, (travel / HeritageLiftRules.CableHalfGap) % (2 * math.pi), 0)
		for _, wheel in motion.wheels do
			table.insert(parts, wheel.part)
			table.insert(frames, turn * wheel.offset)
		end
	end
	local hangers = motion.hangers
	if motion.spacing > 1 then
		local share = (travel % motion.spacing) / motion.spacing
		for index, hanger in hangers do
			if (hanger.head - eye).Magnitude < reach then
				local nextOne = hangers[index + 1]
				if nextOne then
					setHanger(
						hanger,
						hanger.head:Lerp(nextOne.head, share),
						hanger.length + (nextOne.length - hanger.length) * share,
						parts,
						frames
					)
				else
					hanger.rod.LocalTransparencyModifier = share
					hanger.bar.LocalTransparencyModifier = share
				end
			end
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function LiftMotion.Rest(motion: Motion)
	local parts: { BasePart } = {}
	local frames: { CFrame } = {}
	for _, wheel in motion.wheels do
		table.insert(parts, wheel.part)
		table.insert(frames, motion.hub * wheel.offset)
	end
	for _, hanger in motion.hangers do
		hanger.rod.LocalTransparencyModifier = 0
		hanger.bar.LocalTransparencyModifier = 0
		setHanger(hanger, hanger.head, hanger.length, parts, frames)
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return LiftMotion
