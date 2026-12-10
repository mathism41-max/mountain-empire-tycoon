--!strict
-- SkillVisualController : mouvements et lumières des objets visibles de l'arbre v2 (levier, gyrophares, cloche, canons à neige, lampadaires, arrivée des véhicules), côté client, affichage seulement. Propriétaire : lead-luau-developer.
--
-- AUCUN trafic réseau en plus et aucun coût serveur : tout vient des objets posés par Services/SkillVisualService (tag
-- Config/SkillVisuals.Tag, attributs ClientContract.SkillObjectAttributes). Les pièces sont déplacées LOCALEMENT
-- (Workspace:BulkMoveTo, PivotTo) ; le serveur ne les bouge jamais après la pose (un déplacement recrée l'objet).
-- - Lumières (relecture QA M2) : Neon seulement, AUCUNE PointLight. Objets à attribut SkillLit : pièces
--   SkillVisualRules.IsGlowPart en Neon si SkillLit = true, en SmoothPlastic sinon (couleur gardée).
-- - Levier (SkillMotion "Lever") : pièces `*_Lever_*` basculées de LEVER_DOWN autour de l'axe du repère LeverPivot
--   pendant l'Heure de pointe (SkillLit), remontée lente après ; gyrophare `*_Beacon_*` qui tourne autour de Beacon_1.
-- - Gyrophare (SkillMotion "Beacon") : tourne tant que SkillLit (Heure de pointe sur les gares, nuit sur la dameuse).
-- - Cloche ("Bell") : `*_Bell_*` oscille autour de BellPivot (± 25°, amorti) à chaque SkillPulseAt (coup de cloche).
-- - Canon ("Cannon") : tête `*_Head_*` qui pivote lentement autour de la verticale de HeadPivot, hélice `*_Fan_*` qui
--   tourne autour de FanAxis (et suit la tête).
-- - Véhicule ("Vehicle") : à SkillArriveAt (heure serveur où il est garé), le véhicule quitte sa place (caché), réapparaît
--   en fondu au départ de la voie (Config/SkillVisuals.Parking, SkillVisualRules.ParkingPath), roule jusqu'à sa place,
--   hauteurs par rayon sur le Terrain ; collisions du dossier `Colliders` (Hull) coupées pendant le trajet ; garé : jusqu'à
--   Parking.SkiersShown figurants (modèles Characters) descendent au repère Door_1, font Parking.SkierStepStuds de côté
--   puis marchent vers l'AVANT du véhicule (la station) le long de son flanc, et s'éloignent en fondu (2026-12-09 : ils
--   ne traversent plus le véhicule voisin).
-- - Lot 2 (docs/reports/import-arbre-lot2-2026-12-09.md) : "Drawer" (tiroir `*_Drawer_*` rentré le long de DrawerSlide
--   puis ressorti vite), "Wheel" (volant `*_Wheel_*` autour de WheelAxis), "Stamp" (tampon `*_Stamp_*` levé le long de
--   StampPivot puis frappé), "Drum" (tambour `*_Drum_*` autour de DrumAxis), "Flash" (`*_Flash_*` en Neon un instant,
--   matière éteinte sinon). Rythmes : SkillVisualRules (DrawerIn, StampUp, FlashOn), décalés par objet.
-- - Particules légères (budget PS5) sur les repères Smoke_*, Steam_*, Shine_* (ParticleEmitter, textures du moteur) et
--   notes de musique sur Notes (BillboardGui « ♪ ») : créées à la première approche, actives seulement à moins de
--   EFFECT_STUDS de la caméra et pour les MAX_EMITTERS repères les plus proches (vérifié chaque seconde).
-- - Coupé au-delà de CULL_STUDS de la caméra (vérifié chaque seconde) ; « Mouvements réduits » : ni oscillation ni
--   rotation ni trajet (état final directement), ni notes qui montent.
--
-- API publique (client) :
--   SkillVisualController.GetDebug(): { [string]: any }   -- objets suivis, animés, figurants (MET_Debug)

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildGeometry = require(Shared:WaitForChild("Utilities"):WaitForChild("BuildGeometry"))
local Characters = require(Shared:WaitForChild("Config"):WaitForChild("Characters"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local SkillVisualRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SkillVisualRules"))
local SkillVisuals = require(Shared:WaitForChild("Config"):WaitForChild("SkillVisuals"))
local World = require(Shared:WaitForChild("Config"):WaitForChild("World"))
local R15Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("R15Rules"))

local R15Rig = require(script.Parent.Parent:WaitForChild("Characters"):WaitForChild("R15Rig"))

local SATTR = ClientContract.SkillObjectAttributes
local S = World.StudsPerMeter
local PARKING = SkillVisuals.Parking

local CULL_STUDS = 320 -- au-delà : aucun mouvement (vérifié chaque seconde)
local LEVER_DOWN = math.rad(-110) -- fiche RushLever : « environ −110° pour l'abaisser »
local LEVER_DOWN_SECONDS = 0.35
local LEVER_UP_SECONDS = 2.5 -- remontée lente
local BEACON_TURNS_PER_SECOND = 1
local BELL_AMPLITUDE = math.rad(25)
local BELL_PERIOD = 1.1
local BELL_SECONDS = 4
local HEAD_AMPLITUDE = math.rad(35)
local HEAD_SPEED = 0.25 -- rad/s de la phase
local FAN_TURNS_PER_SECOND = 1.5
local SKIER_STAGGER = 0.35
local SKIER_SECONDS = 4
local SKIER_FADE = 1
local GLOW_OFF = Enum.Material.SmoothPlastic
-- Lot 2 :
local WHEEL_TURNS_PER_SECOND = 1.2
local DRUM_TURNS_PER_SECOND = 0.2
local EFFECT_STUDS = 140 -- particules et notes : seulement plus près de la caméra
local MAX_EMITTERS = 12 -- au plus, les repères les plus proches (budget PS5)
local NOTE_SECONDS = 2.4 -- une note monte et s'efface
local NOTE_RISE = 3 -- studs
local SMOKE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local SPARKLE_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"

type Group = { parts: { BasePart }, rel: { CFrame }, angle: number? } -- angle : dernier appliqué (rien si inchangé)
type Glow = { part: BasePart }
-- Repère d'effet (lot 2) : `holder` = Attachment créée localement à la position du repère, axes du monde (Top = haut).
type Effect = {
	marker: Attachment,
	kind: string, -- "Smoke" | "Steam" | "Shine" | "Notes" (SkillVisualRules.EffectOf)
	holder: Attachment?,
	emitter: ParticleEmitter?,
	notes: { TextLabel }?,
	on: boolean,
}
type Tracked = {
	model: Model,
	motion: string?,
	rest: CFrame, -- pivot posé par le serveur
	groups: { [string]: Group },
	markers: { [string]: CFrame }, -- repères (relatifs au pivot)
	glows: { Glow },
	colliders: { BasePart },
	parts: { BasePart },
	seen: { [Instance]: boolean },
	near: boolean,
	lever: number, -- angle courant du levier
	pulseAt: number,
	-- Véhicule :
	path: SkillVisualRules.ParkingPath?,
	slot: Vector2?,
	yaw: number,
	state: string, -- "Parked" | "Away" | "Driving"
	skiersFor: number, -- SkillArriveAt dont les figurants sont déjà descendus
	-- Lot 2 :
	phase: number, -- décalage des rythmes (deux objets ne bougent pas ensemble)
	effects: { Effect },
	distance: number, -- studs de la caméra (dernier contrôle)
	flashOn: boolean?, -- dernier état du flash appliqué
	connections: { RBXScriptConnection }, -- m8 (revue QA) : coupées par untrack / refreshNear
}
-- Figurant descendu d'un véhicule : `from` (Door_1 décalé), pas de côté `out` puis marche vers l'avant `fwd` (plats).
-- `rig` : vrai personnage Roblox R15 (DEC-115, 2026-12-10), nil : modèle P9 (repli).
type Skier = {
	model: Model,
	parts: { BasePart },
	from: CFrame,
	out: Vector3,
	fwd: Vector3,
	born: number,
	rig: R15Rig.Rig?,
}

local SkillVisualController = {}

local tracked: { [Model]: Tracked } = {}
local calmCached = false -- m9 (revue QA) : « Mouvements réduits » relu une fois par seconde (refreshNear), pas par image
local skiers: { Skier } = {}
local folder: Folder? = nil
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { Workspace.Terrain }

local function reducedMotion(): boolean
	local ok, value = pcall(function(): any
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and value == true
end

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- ===== Suivi des objets =====

-- Ajoute les pièces pas encore vues (streaming : un modèle peut arriver en plusieurs fois). Leur place de repos est lue
-- à leur arrivée, avant tout mouvement local.
local function scan(item: Tracked)
	local rest = item.rest
	for _, descendant in item.model:GetDescendants() do
		if not item.seen[descendant] then
			if descendant:IsA("BasePart") then
				item.seen[descendant] = true
				table.insert(item.parts, descendant)
				local group = SkillVisualRules.GroupOf(descendant.Name)
				if group then
					local entry = item.groups[group]
					if entry == nil then
						entry = { parts = {}, rel = {} }
						item.groups[group] = entry
					end
					table.insert(entry.parts, descendant)
					table.insert(entry.rel, rest:ToObjectSpace(descendant.CFrame))
				end
				if SkillVisualRules.IsGlowPart(descendant.Name) then
					table.insert(item.glows, { part = descendant })
				end
				local parent = descendant.Parent
				if parent and parent.Name == "Colliders" then
					table.insert(item.colliders, descendant)
				end
			elseif descendant:IsA("Attachment") then
				item.seen[descendant] = true
				local parent = descendant.Parent
				if parent and parent.Name == "Markers" then
					item.markers[descendant.Name] = rest:ToObjectSpace(descendant.WorldCFrame)
					local kind = SkillVisualRules.EffectOf(descendant.Name)
					if kind then
						table.insert(item.effects, { marker = descendant, kind = kind, on = false })
					end
				end
			end
		end
	end
end

local function applyLit(item: Tracked)
	local lit = item.model:GetAttribute(SATTR.Lit)
	if lit == nil then
		return
	end
	for _, glow in item.glows do
		glow.part.Material = if lit == true then Enum.Material.Neon else GLOW_OFF
	end
end

local function track(model: Instance)
	if not model:IsA("Model") or tracked[model] then
		return
	end
	local slot = model:GetAttribute(SATTR.Slot)
	local yaw = model:GetAttribute(SATTR.Yaw)
	local motion = model:GetAttribute(SATTR.Motion)
	local item: Tracked = {
		model = model,
		motion = if typeof(motion) == "string" then motion else nil,
		rest = model:GetPivot(),
		groups = {},
		markers = {},
		glows = {},
		colliders = {},
		parts = {},
		seen = {},
		near = false,
		lever = 0,
		pulseAt = 0,
		path = nil,
		slot = if typeof(slot) == "Vector3" then Vector2.new(slot.X, slot.Z) else nil,
		yaw = if typeof(yaw) == "number" then yaw else 0,
		state = "Parked",
		skiersFor = 0,
		phase = 0,
		effects = {},
		distance = math.huge,
		flashOn = nil,
		connections = {},
	}
	local restAt = item.rest.Position
	item.phase = (restAt.X * 0.37 + restAt.Z * 0.61) % 11
	local itemSlot = item.slot
	if item.motion == "Vehicle" and itemSlot then
		item.path = SkillVisualRules.ParkingPath(itemSlot, item.yaw)
	end
	-- Un coup de cloche déjà passé ne rejoue pas à l'arrivée en streaming.
	local pulse = model:GetAttribute(SATTR.PulseAt)
	item.pulseAt = if typeof(pulse) == "number" then pulse else 0
	tracked[model] = item
	scan(item)
	applyLit(item)
	-- m8 (revue QA) : connexions gardées et coupées au retrait (un aller-retour de streaming ne les cumule plus).
	table.insert(
		item.connections,
		model:GetAttributeChangedSignal(SATTR.Lit):Connect(function()
			applyLit(item)
		end)
	)
	table.insert(
		item.connections,
		model.DescendantAdded:Connect(function()
			task.defer(function()
				if tracked[model] == item then
					scan(item)
					applyLit(item)
				end
			end)
		end)
	)
end

local function dropEffects(item: Tracked)
	for _, effect in item.effects do
		local holder = effect.holder
		if holder then
			holder:Destroy()
		end
	end
	table.clear(item.effects)
end

-- m8 : objet retiré (tag retiré, ou modèle sorti du monde) : connexions coupées et effets détruits.
local function release(item: Tracked)
	for _, connection in item.connections do
		connection:Disconnect()
	end
	table.clear(item.connections)
	dropEffects(item)
end

local function untrack(model: Instance)
	if model:IsA("Model") then
		local item = tracked[model]
		tracked[model] = nil
		if item then
			release(item)
		end
	end
end

-- ===== Mouvements des groupes =====

-- Déplace un groupe : chaque pièce = pivot * turn * place de repos ; rien si `key` (angle) n'a pas changé.
local function moveGroup(item: Tracked, group: Group?, turn: CFrame, key: number)
	if group == nil or #group.parts == 0 or group.angle == key then
		return
	end
	group.angle = key
	local targets = table.create(#group.parts) :: { CFrame }
	for index, rel in group.rel do
		targets[index] = item.rest * turn * rel
	end
	Workspace:BulkMoveTo(group.parts, targets, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Rotation d'angle `angle` autour de l'axe LookVector (−Z local) d'un repère relatif `marker`.
local function aroundLook(marker: CFrame, angle: number): CFrame
	return marker * CFrame.fromAxisAngle(Vector3.new(0, 0, -1), angle) * marker:Inverse()
end

-- Rotation autour de la verticale (Y local) d'un repère relatif `marker`.
local function aroundUp(marker: CFrame, angle: number): CFrame
	return marker * CFrame.Angles(0, angle, 0) * marker:Inverse()
end

-- Repère de rotation d'un gyrophare : Beacon_1, sinon le centre de ses pièces.
local function beaconMarker(item: Tracked, group: Group): CFrame
	local marker = item.markers.Beacon_1
	if marker then
		return CFrame.new(marker.Position)
	end
	local sum = Vector3.zero
	for _, rel in group.rel do
		sum += rel.Position
	end
	return CFrame.new(sum / math.max(1, #group.rel))
end

local function spinBeacon(item: Tracked, t: number)
	local group = item.groups.Beacon
	if group == nil then
		return
	end
	local lit = item.model:GetAttribute(SATTR.Lit) == true
	local angle = if lit then (t * BEACON_TURNS_PER_SECOND * 2 * math.pi) % (2 * math.pi) else 0
	moveGroup(item, group, aroundUp(beaconMarker(item, group), angle), angle)
end

local function stepLever(item: Tracked, dt: number, calm: boolean)
	local marker = item.markers.LeverPivot
	local group = item.groups.Lever
	if marker == nil or group == nil then
		return
	end
	local down = item.model:GetAttribute(SATTR.Lit) == true
	local target = if down then LEVER_DOWN else 0
	if calm then
		item.lever = target
	else
		local speed = math.abs(LEVER_DOWN) / (if down then LEVER_DOWN_SECONDS else LEVER_UP_SECONDS)
		local delta = math.clamp(target - item.lever, -speed * dt, speed * dt)
		item.lever += delta
	end
	moveGroup(item, group, aroundLook(marker, item.lever), item.lever)
end

local function stepBell(item: Tracked, t: number)
	local marker = item.markers.BellPivot
	local group = item.groups.Bell
	if marker == nil or group == nil then
		return
	end
	local pulse = item.model:GetAttribute(SATTR.PulseAt)
	local since = if typeof(pulse) == "number" and pulse > item.pulseAt then t - pulse else math.huge
	local angle = 0
	if since >= 0 and since < BELL_SECONDS then
		angle = BELL_AMPLITUDE * math.sin(2 * math.pi * since / BELL_PERIOD) * math.exp(-since / 1.5)
	end
	moveGroup(item, group, aroundLook(marker, angle), angle)
end

local function stepCannon(item: Tracked, t: number)
	local head = item.markers.HeadPivot
	if head == nil then
		return
	end
	local phase = (item.rest.Position.X + item.rest.Position.Z) * 0.01
	local yaw = HEAD_AMPLITUDE * math.sin(t * HEAD_SPEED + phase)
	local turn = aroundUp(head, yaw)
	moveGroup(item, item.groups.Head, turn, yaw)
	local fan = item.markers.FanAxis
	if fan then
		local angle = (t * FAN_TURNS_PER_SECOND * 2 * math.pi) % (2 * math.pi)
		moveGroup(item, item.groups.Fan, turn * aroundLook(fan, angle), yaw + angle * 1000)
	end
end

-- ===== Mouvements du lot 2 =====

-- Translation de `studs` le long du LookVector d'un repère relatif.
local function alongLook(marker: CFrame, studs: number): CFrame
	return CFrame.new(marker.LookVector * studs)
end

-- Tiroir de la caisse : rentré (vers l'arrière, contre le LookVector de DrawerSlide, tourné vers l'avant du meuble).
local function stepDrawer(item: Tracked, t: number)
	local marker = item.markers.DrawerSlide
	if marker then
		local d = SkillVisualRules.DrawerIn(t, item.phase)
		moveGroup(item, item.groups.Drawer, alongLook(marker, -d), d)
	end
end

local function stepStamp(item: Tracked, t: number)
	local marker = item.markers.StampPivot
	if marker then
		local up = SkillVisualRules.StampUp(t, item.phase)
		moveGroup(item, item.groups.Stamp, alongLook(marker, up), up)
	end
end

local function spin(item: Tracked, markerName: string, groupName: string, t: number, turnsPerSecond: number)
	local marker = item.markers[markerName]
	if marker then
		local angle = ((t + item.phase) * turnsPerSecond * 2 * math.pi) % (2 * math.pi)
		moveGroup(item, item.groups[groupName], aroundLook(marker, angle), angle)
	end
end

-- Flash de l'appareil photo : Neon pendant l'éclair, matière éteinte sinon (aucune lumière, relecture QA M2).
local function stepFlash(item: Tracked, t: number, calm: boolean)
	local group = item.groups.Flash
	if group == nil then
		return
	end
	local on = not calm and SkillVisualRules.FlashOn(t, item.phase)
	if item.flashOn == on then
		return
	end
	item.flashOn = on
	for _, part in group.parts do
		part.Material = if on then Enum.Material.Neon else GLOW_OFF
	end
end

-- ===== Particules et notes (lot 2) =====

local function newEmitter(kind: string): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.LockedToPart = false
	if kind == "Smoke" then
		emitter.Texture = SMOKE_TEXTURE
		emitter.Color = ColorSequence.new(Color3.fromRGB(205, 205, 200))
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 3) })
		emitter.Transparency =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
		emitter.Lifetime = NumberRange.new(3, 4)
		emitter.Rate = 2.5
		emitter.Speed = NumberRange.new(2, 3)
		emitter.SpreadAngle = Vector2.new(10, 10)
		emitter.Acceleration = Vector3.new(0.6, 0.3, 0)
		emitter.RotSpeed = NumberRange.new(-20, 20)
	elseif kind == "Steam" then
		emitter.Texture = SMOKE_TEXTURE
		emitter.Color = ColorSequence.new(Color3.fromRGB(245, 245, 245))
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
		emitter.Transparency =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
		emitter.Lifetime = NumberRange.new(1.5, 2.2)
		emitter.Rate = 1.5
		emitter.Speed = NumberRange.new(0.8, 1.2)
		emitter.SpreadAngle = Vector2.new(15, 15)
		emitter.Acceleration = Vector3.new(0, 0.2, 0)
	else -- "Shine" : étincelle rare, sur place
		emitter.Texture = SPARKLE_TEXTURE
		emitter.Color = ColorSequence.new(Color3.fromRGB(255, 244, 214))
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
		emitter.Lifetime = NumberRange.new(0.6, 0.9)
		emitter.Rate = 0.8
		emitter.Speed = NumberRange.new(0, 0)
		emitter.LightEmission = 1
	end
	return emitter
end

local function newNotes(holder: Attachment): { TextLabel }
	local gui = Instance.new("BillboardGui")
	gui.Name = "MET_Notes"
	gui.Size = UDim2.fromScale(1.6, 1.6)
	gui.LightInfluence = 0
	gui.MaxDistance = EFFECT_STUDS
	gui.ResetOnSpawn = false
	local labels: { TextLabel } = {}
	for index, glyph in { "♪", "♫" } do
		local label = Instance.new("TextLabel")
		label.Name = `Note{index}`
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Text = glyph
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(58, 48, 40)
		label.TextTransparency = 1
		label.Parent = gui
		table.insert(labels, label)
	end
	gui.Parent = holder
	return labels
end

-- Allume ou éteint un repère d'effet ; créé à la première demande (Attachment locale aux axes du monde). Renvoie
-- l'état réel : m7 (revue QA), un repère sans BasePart porteuse reste éteint et ne prend pas de place du budget.
local function setEffect(effect: Effect, on: boolean): boolean
	if effect.on == on then
		return on
	end
	if on and effect.holder == nil then
		local parent = effect.marker.Parent
		if parent == nil or not parent:IsA("BasePart") then
			return false -- sans support : jamais marqué allumé
		end
		local holder = Instance.new("Attachment")
		holder.Name = "MET_Effect"
		holder.Parent = parent
		holder.WorldCFrame = CFrame.new(effect.marker.WorldPosition)
		effect.holder = holder
		if effect.kind == "Notes" then
			effect.notes = newNotes(holder)
		else
			local emitter = newEmitter(effect.kind)
			emitter.Parent = holder
			effect.emitter = emitter
		end
	end
	effect.on = on
	local emitter = effect.emitter
	if emitter then
		emitter.Enabled = on
	end
	for _, label in effect.notes or {} do
		label.TextTransparency = 1
	end
	return on
end

-- Notes qui montent et s'effacent (chaque note décalée d'une demi-période).
local function stepNotes(effect: Effect, t: number, phase: number)
	local labels = effect.notes
	if labels == nil or not effect.on then
		return
	end
	for index, label in labels do
		local u = ((t + phase + (index - 1) * NOTE_SECONDS / 2) % NOTE_SECONDS) / NOTE_SECONDS
		label.Position = UDim2.fromScale(0.25 * math.sin(u * 2 * math.pi + index), -NOTE_RISE * u / 1.6)
		label.TextTransparency = math.clamp(math.max(1 - u * 4, (u - 0.5) * 2), 0, 1)
	end
end

-- Budget : seuls les MAX_EMITTERS repères les plus proches (à moins de EFFECT_STUDS) sont allumés.
local function refreshEffects(calm: boolean)
	local candidates: { Tracked } = {}
	for _, item in tracked do
		if #item.effects > 0 then
			table.insert(candidates, item)
		end
	end
	table.sort(candidates, function(a: Tracked, b: Tracked): boolean
		return a.distance < b.distance
	end)
	local left = MAX_EMITTERS
	for _, item in candidates do
		for _, effect in item.effects do
			local wanted = item.distance <= EFFECT_STUDS and left > 0 and not (calm and effect.kind == "Notes")
			-- m7 : seule une place réellement allumée est décomptée (repère sans support : la place reste libre).
			if setEffect(effect, wanted) then
				left -= 1
			end
		end
	end
end

-- ===== Véhicules =====

local function setVisible(item: Tracked, transparency: number)
	for _, part in item.parts do
		if part.Parent ~= nil then
			part.LocalTransparencyModifier = transparency
		end
	end
end

local function setSolid(item: Tracked, solid: boolean)
	for _, part in item.colliders do
		part.CanCollide = solid
	end
end

local function groundAt(position: Vector3): number?
	local hit = Workspace:Raycast(position + Vector3.new(0, 300, 0), Vector3.new(0, -700, 0), rayParams)
	return if hit then hit.Position.Y else nil
end

local function poseCFrame(item: Tracked, pose: SkillVisualRules.Pose): CFrame
	local slot = item.slot :: Vector2
	local local2 = BuildGeometry.Unrotate((pose.at - slot) * S, item.yaw)
	local cframe = item.rest * CFrame.new(local2.X, 0, local2.Y) * CFrame.Angles(0, pose.yaw - item.yaw, 0)
	local y = groundAt(cframe.Position)
	return if y then cframe + Vector3.new(0, y - cframe.Y, 0) else cframe
end

local function npcAsset(index: number): Instance?
	local root = ReplicatedStorage:FindFirstChild("MET_Assets")
	local models = Characters.VisitorModels :: { [string]: string }
	local names: { string } = {}
	for _, path in models do
		table.insert(names, path)
	end
	table.sort(names)
	if root == nil or #names == 0 then
		return nil
	end
	local path = names[(index - 1) % #names + 1]
	local folderName, assetName = string.match(path, "^([%w_]+)/([%w_]+)$")
	local holder = if folderName then root:FindFirstChild(folderName) else nil
	local asset = if holder and assetName then holder:FindFirstChild(assetName) else nil
	return if asset and asset:IsA("Model") then asset else nil
end

local function spawnSkiers(item: Tracked)
	local door = item.markers.Door_1
	local parent = folder
	if door == nil or parent == nil then
		return
	end
	local start = item.rest * door
	-- 2026-12-09 : pas de côté (vers l'extérieur de la porte) puis marche vers l'avant du véhicule (la station).
	local outLook = start.LookVector
	local out = Vector3.new(outLook.X, 0, outLook.Z)
	local fwdLook = item.rest.LookVector
	local fwd = Vector3.new(fwdLook.X, 0, fwdLook.Z)
	if out.Magnitude < 1e-3 or fwd.Magnitude < 1e-3 then
		return
	end
	out, fwd = out.Unit, fwd.Unit
	-- DEC-115 (règle du créateur rappelée le 2026-12-10) : les arrivants sont les MÊMES personnages Roblox R15 que les
	-- visiteurs (gabarits de la foule, R15Rig.New, clip Walk, skis portés à pied cachés) ; repli : modèles P9.
	local r15Count = if R15Rig.Ready() then R15Rig.Count() else 0
	for index = 1, PARKING.SkiersShown do
		local rig = if r15Count > 0 then R15Rig.New((index * 3 + math.floor(item.phase * 7)) % r15Count + 1) else nil
		local model: Model
		if rig then
			model = rig.holder
		else
			local asset = npcAsset(index)
			if asset == nil then
				return
			end
			model = asset:Clone() :: Model
		end
		local parts: { BasePart } = {}
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") then
				if rig == nil then
					descendant.Anchored = true
				end
				descendant.CanCollide = false
				descendant.CanQuery = false
				descendant.CanTouch = false
				descendant.LocalTransparencyModifier = 1
				table.insert(parts, descendant)
			elseif descendant:IsA("Script") or descendant:IsA("LocalScript") then
				descendant:Destroy()
			end
		end
		-- Décalés le long du flanc (axe X du repère de la porte = le long du véhicule).
		local side = ((index % 3) - 1) * 1.6
		local at = (start * CFrame.new(side, 0, 0)).Position
		local from = CFrame.lookAt(at, at + out)
		if rig then
			R15Rig.Place(rig, from, false)
		else
			model:PivotTo(from)
		end
		model.Parent = parent
		table.insert(skiers, {
			model = model,
			parts = parts,
			from = from,
			out = out,
			fwd = fwd,
			born = os.clock() + (index - 1) * SKIER_STAGGER,
			rig = rig,
		})
	end
end

local function stepSkiers()
	local clock = os.clock()
	for index = #skiers, 1, -1 do
		local skier = skiers[index]
		local age = clock - skier.born
		if age > SKIER_SECONDS or skier.model.Parent == nil then
			skier.model:Destroy()
			table.remove(skiers, index)
		elseif age >= 0 then
			local fade = math.max(
				1 - math.clamp(age / 0.3, 0, 1),
				math.clamp((age - (SKIER_SECONDS - SKIER_FADE)) / SKIER_FADE, 0, 1)
			)
			for _, part in skier.parts do
				part.LocalTransparencyModifier = fade
			end
			local stepStuds = PARKING.SkierStepStuds
			local walked = (stepStuds + PARKING.SkierWalkStuds) * age / SKIER_SECONDS
			local origin = skier.from.Position
			local stepping = walked <= stepStuds
			local at = if stepping
				then origin + skier.out * walked
				else origin + skier.out * stepStuds + skier.fwd * (walked - stepStuds)
			local dir = if stepping then skier.out else skier.fwd
			local rig = skier.rig
			if rig then
				R15Rig.Place(rig, CFrame.lookAt(at, at + dir), false)
				local studsPerSecond = (stepStuds + PARKING.SkierWalkStuds) / SKIER_SECONDS
				if R15Rules.NpcAnimated((at - Workspace.CurrentCamera.CFrame.Position).Magnitude, calmCached) then
					R15Rig.Play(rig, "Walk", R15Rules.WalkSpeed(studsPerSecond))
				else
					R15Rig.Freeze(rig)
				end
			else
				skier.model:PivotTo(CFrame.lookAt(at, at + dir))
			end
		end
	end
end

local function stepVehicle(item: Tracked, t: number, calm: boolean)
	local path = item.path
	local arriveAt = item.model:GetAttribute(SATTR.ArriveAt)
	if path == nil or typeof(arriveAt) ~= "number" or arriveAt <= 0 then
		return
	end
	local duration = SkillVisualRules.ParkingSeconds(path)
	local startAt = arriveAt - duration
	local wanted = if t >= arriveAt or calm then "Parked" elseif t < startAt then "Away" else "Driving"
	if wanted == "Parked" then
		if item.state ~= "Parked" then
			item.state = "Parked"
			item.model:PivotTo(item.rest)
			setVisible(item, 0)
			setSolid(item, true)
		end
		if item.skiersFor ~= arriveAt and t - arriveAt < 6 and item.near then
			item.skiersFor = arriveAt
			if not calm then
				spawnSkiers(item)
			end
		end
		return
	end
	if item.state == "Parked" then
		setSolid(item, false)
	end
	item.state = wanted
	if wanted == "Away" or not item.near then
		setVisible(item, 1)
		return
	end
	local distance = SkillVisualRules.ParkingProgress(path, arriveAt, t, 0) or 0
	item.model:PivotTo(poseCFrame(item, SkillVisualRules.ParkingPose(path, distance)))
	setVisible(item, 1 - math.clamp((t - startAt) / math.max(0.1, PARKING.FadeSeconds), 0, 1))
end

-- ===== Boucles =====

local function refreshNear()
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local eye = camera.CFrame.Position
	for model, item in tracked do
		if model.Parent == nil then
			tracked[model] = nil
			release(item)
		else
			-- Véhicules : distance à la voie aussi (ils roulent loin de leur place).
			local reach = if item.motion == "Vehicle" then CULL_STUDS + 300 else CULL_STUDS
			item.distance = (item.rest.Position - eye).Magnitude
			item.near = item.distance <= reach
		end
	end
	calmCached = reducedMotion()
	refreshEffects(calmCached)
end

local function step(dt: number)
	local t = now()
	local calm = calmCached -- m9 : lu 1 fois / s (refreshNear)
	for _, item in tracked do
		local motion = item.motion
		if motion == "Vehicle" then
			stepVehicle(item, t, calm)
		elseif item.near and motion ~= nil then
			if motion == "Lever" then
				stepLever(item, dt, calm)
				if not calm then
					spinBeacon(item, t)
				end
			elseif not calm then
				if motion == "Beacon" then
					spinBeacon(item, t)
				elseif motion == "Bell" then
					stepBell(item, t)
				elseif motion == "Cannon" then
					stepCannon(item, t)
				elseif motion == "Drawer" then
					stepDrawer(item, t)
				elseif motion == "Wheel" then
					spin(item, "WheelAxis", "Wheel", t, WHEEL_TURNS_PER_SECOND)
				elseif motion == "Stamp" then
					stepStamp(item, t)
				elseif motion == "Drum" then
					spin(item, "DrumAxis", "Drum", t, DRUM_TURNS_PER_SECOND)
				end
			end
			if motion == "Flash" then
				stepFlash(item, t, calm)
			end
		end
		if item.near and not calm then
			for _, effect in item.effects do
				if effect.kind == "Notes" then
					stepNotes(effect, t, item.phase)
				end
			end
		end
	end
	if #skiers > 0 then
		stepSkiers()
	end
end

function SkillVisualController.GetDebug(): { [string]: any }
	local count, near, driving, effects, effectsOn = 0, 0, 0, 0, 0
	for _, item in tracked do
		count += 1
		if item.near then
			near += 1
		end
		if item.state ~= "Parked" then
			driving += 1
		end
		for _, effect in item.effects do
			effects += 1
			if effect.on then
				effectsOn += 1
			end
		end
	end
	return {
		tracked = count,
		near = near,
		vehiclesMoving = driving,
		skiers = #skiers,
		effects = effects, -- repères Smoke_ / Steam_ / Shine_ / Notes suivis (lot 2)
		effectsOn = effectsOn, -- allumés (au plus MAX_EMITTERS)
	}
end

function SkillVisualController.Init() end

function SkillVisualController.Start()
	local holder = Instance.new("Folder")
	holder.Name = "MET_SkillLife"
	holder.Parent = Workspace
	folder = holder
	for _, model in CollectionService:GetTagged(SkillVisuals.Tag) do
		track(model)
	end
	CollectionService:GetInstanceAddedSignal(SkillVisuals.Tag):Connect(track)
	CollectionService:GetInstanceRemovedSignal(SkillVisuals.Tag):Connect(untrack)
	refreshNear()
	task.spawn(function()
		while true do
			task.wait(1)
			refreshNear()
		end
	end)
	local warned = false
	RunService.Heartbeat:Connect(function(dt: number)
		local ok, err = pcall(step, dt)
		if not ok and not warned then
			warned = true -- une seule alerte (pas une par image)
			warn(`[SkillVisualController] {err}`)
		end
	end)
end

return SkillVisualController
