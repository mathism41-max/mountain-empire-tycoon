--!strict
-- SkillVisualRules : règles PURES des objets visibles de l'arbre v2 (Config/SkillVisuals) : places et orientations, emprises, clés de diff, trajet d'arrivée des véhicules. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance (sauf Vector2 / Vector3) : testé par tests/unit/SkillVisuals.spec. Utilisé par
-- Services/SkillVisualService (pose, reconstruction partielle) et Controllers/SkillVisualController (arrivée animée).
-- Unités : MÈTRES dans le plan local de la vallée (comme Config/ValleyTemplate) ; yaw en radians, même sens que
-- CFrame.Angles(0, yaw, 0) (BuildGeometry.Rotate) ; un modèle regarde -Z local, donc yaw = atan2(-d.X, -d.Y) pour
-- regarder la direction d.

local BuildGeometry = require(script.Parent.BuildGeometry)
local NewStartLayout = require(script.Parent.NewStartLayout)
local SkillVisuals = require(script.Parent.Parent.Config.SkillVisuals)
local World = require(script.Parent.Parent.Config.World)

type Visual = SkillVisuals.Visual

export type LiftInfo = { bottom: Vector2, top: Vector2, kind: string? } -- mètres
export type SlopeInfo = { points: { Vector2 } } -- mètres, du haut vers le bas
export type Context = {
	lifts: { LiftInfo },
	slopes: { SlopeInfo }, -- pistes valides (ordre de la station : la 1re sert à "SlopeAt")
	guide: { Vector2 }, -- tracé conseillé (repli de "SlopeAt" sans piste)
}
export type Place = {
	at: Vector2, -- mètres
	yaw: number, -- radians
	y: number, -- studs au-dessus du sol (toit de gare, poteau)
}
export type Pose = { at: Vector2, yaw: number }

local SkillVisualRules = {}

local S = World.StudsPerMeter

-- Yaw qui fait regarder la direction `d` (plan local).
function SkillVisualRules.YawToward(d: Vector2): number
	return math.atan2(-d.X, -d.Y)
end

local function finite(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

-- Point et direction (unitaire, vers l'aval) à `distance` mètres du haut d'une polyligne ; au-delà : bout ; en
-- dessous de 0 : prolongement du 1er tronçon au-dessus du départ. nil si la polyligne n'a aucun tronçon utile.
function SkillVisualRules.AlongPolyline(points: { Vector2 }, distance: number): (Vector2?, Vector2?)
	local first: Vector2? = nil
	for index = 1, #points - 1 do
		local segment = points[index + 1] - points[index]
		if segment.Magnitude > 1e-3 then
			first = segment.Unit
			break
		end
	end
	if first == nil or not finite(distance) then
		return nil, nil
	end
	if distance <= 0 then
		return points[1] + first * distance, first
	end
	local remaining = distance
	local lastDir = first
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local length = (b - a).Magnitude
		if length > 1e-3 then
			lastDir = (b - a).Unit
			if remaining <= length then
				return a + lastDir * remaining, lastDir
			end
			remaining -= length
		end
	end
	return points[#points], lastDir
end

local function addPlace(out: { Place }, at: Vector2, baseYaw: number, visual: Visual, y: number)
	table.insert(out, { at = at, yaw = baseYaw + BuildGeometry.YawOf(visual.rot), y = y + (visual.pole or 0) })
end

-- Places d'un objet (0, 1 ou plusieurs). `budget.n` : objets "SlopeLine" encore permis (décrémenté).
function SkillVisualRules.Places(visual: Visual, context: Context, budget: { n: number }): { Place }
	local out: { Place } = {}
	local anchor = visual.anchor
	if anchor == "Fixed" then
		-- Nouveau début (lot 1) : les décors de l'accueil suivent le guichet, ceux de la restauration suivent le café
		-- (Config/NewStart.VisualShifts) ; drapeau éteint : place de la Config, inchangée.
		local at, turn = NewStartLayout.ShiftFixed(Vector2.new(visual.x, visual.z))
		addPlace(out, at, turn, visual, 0)
	elseif anchor == "LiftBottom" or anchor == "LiftRoof" then
		for _, lift in context.lifts do
			local along = lift.top - lift.bottom
			if along.Magnitude > 1e-3 then
				local dir = along.Unit
				local side = Vector2.new(-dir.Y, dir.X)
				local baseYaw = SkillVisualRules.YawToward(dir)
				if anchor == "LiftRoof" then
					local roof = if lift.kind == "Chair"
						then SkillVisuals.RoofStuds.Chair
						else SkillVisuals.RoofStuds.TBar
					addPlace(out, lift.bottom + side * visual.x + dir * visual.z, baseYaw, visual, roof)
				else
					addPlace(out, lift.bottom + side * visual.x + dir * visual.z, baseYaw, visual, 0)
				end
			end
		end
	elseif anchor == "SlopeAt" then
		local points = if #context.slopes > 0 then context.slopes[1].points else context.guide
		local at, dir = SkillVisualRules.AlongPolyline(points, visual.z)
		if at and dir then
			local side = Vector2.new(-dir.Y, dir.X)
			addPlace(out, at + side * visual.x, SkillVisualRules.YawToward(dir), visual, 0)
		end
	elseif anchor == "SlopeLine" then
		local spacing = math.max(10, visual.spacing or 40)
		for _, slope in context.slopes do
			local carry = spacing / 2
			local points = slope.points
			for index = 1, #points - 1 do
				local a, b = points[index], points[index + 1]
				local length = (b - a).Magnitude
				if length > 1e-3 then
					local dir = (b - a).Unit
					local side = Vector2.new(-dir.Y, dir.X)
					local t = carry
					while t <= length do
						if budget.n <= 0 then
							return out
						end
						budget.n -= 1
						addPlace(out, a + dir * t + side * visual.x, SkillVisualRules.YawToward(dir), visual, 0)
						t += spacing
					end
					carry = t - length
				end
			end
		end
	end
	return out
end

-- Emprise au sol (MÈTRES, X × Z locaux avant rotation) : taille du modèle (Config.AssetSizes) ou de la forme provisoire.
-- Lot 2 : avec `attach`, boîte centrée sur le pivot qui contient aussi le 2e modèle posé en `attach.at` (figurant
-- derrière l'appareil photo, plateau devant le serveur).
function SkillVisualRules.Footprint(visual: Visual): Vector2
	local asset = visual.asset
	local size = if asset then SkillVisuals.AssetSizes[asset] else nil
	-- 2026-12-10 : modèles préférés (`prefer`, palier 1) : l'emprise couvre le plus grand des modèles possibles.
	if size then
		for _, path in visual.prefer or {} do
			local other = SkillVisuals.AssetSizes[path]
			if other then
				size = Vector3.new(math.max(size.X, other.X), math.max(size.Y, other.Y), math.max(size.Z, other.Z))
			end
		end
	end
	if size then
		local half = Vector2.new(size.X, size.Z) / 2
		local attach = visual.attach
		local extra = if attach then SkillVisuals.AssetSizes[attach.asset] else nil
		if attach and extra then
			half = Vector2.new(
				math.max(half.X, math.abs(attach.at.X) + extra.X / 2),
				math.max(half.Y, math.abs(attach.at.Z) + extra.Z / 2)
			)
		end
		return half * 2 / S
	end
	local half = Vector2.zero
	for _, piece in SkillVisuals.Shapes[visual.shape] or SkillVisuals.Shapes.Crate do
		half = Vector2.new(
			math.max(half.X, math.abs(piece.at.X) + piece.size.X / 2),
			math.max(half.Y, math.abs(piece.at.Z) + piece.size.Z / 2)
		)
	end
	return half * 2
end

-- Clé stable d'un objet posé (nom du Model) : compétence, n° de l'objet dans sa liste, n° de la place.
function SkillVisualRules.Key(skillId: string, number: number, placeIndex: number): string
	return `{skillId}_{number}_{placeIndex}`
end

-- Signature d'une place (au centimètre, au milliradian) : la reconstruction partielle ne remplace un objet que si
-- sa place change (remontée ou piste déplacée).
function SkillVisualRules.PlaceSignature(place: Place): string
	return string.format("%.2f;%.2f;%.3f;%.2f", place.at.X, place.at.Y, place.yaw, place.y)
end

-- Pièce qui s'allume (Neon) : pièces « Glow » des formes provisoires, `*_Light` (lampe, guirlande, bandeau) et le
-- gyrophare `*_Beacon_*` des modèles de l'Art (fiches import-arbre-lot1).
function SkillVisualRules.IsGlowPart(name: string): boolean
	return name == "Glow" or string.sub(name, -6) == "_Light" or string.find(name, "_Beacon_", 1, true) ~= nil
end

-- Groupe animé d'une pièce de l'Art ("Lever", "Beacon", "Bell", "Head", "Fan" ; lot 2 : "Drawer", "Wheel", "Stamp",
-- "Drum", "Flash"), nil sinon (fiches import-arbre-lot1 et lot2 : `<Modèle>_<Groupe>_<Clé>` ; « _StampDesk_ » n'est
-- pas le groupe « _Stamp_ »).
local GROUPS = { "Lever", "Beacon", "Bell", "Head", "Fan", "Drawer", "Wheel", "Stamp", "Drum", "Flash" }
function SkillVisualRules.GroupOf(name: string): string?
	for _, group in GROUPS do
		if string.find(name, `_{group}_`, 1, true) ~= nil then
			return group
		end
	end
	return nil
end

-- Lot 2 : genre de particules d'un repère de l'Art (Attachment sous `Markers`) : "Smoke" (Smoke_*), "Steam"
-- (Steam_*), "Shine" (Shine_*), "Notes" (Notes) ; nil pour tout autre repère.
function SkillVisualRules.EffectOf(markerName: string): string?
	if markerName == "Notes" then
		return "Notes"
	end
	for _, kind in { "Smoke", "Steam", "Shine" } do
		if string.sub(markerName, 1, #kind + 1) == `{kind}_` then
			return kind
		end
	end
	return nil
end

-- ===== Mouvements du lot 2 (client ; horloge injectée, `phase` propre à chaque objet) =====

SkillVisualRules.DrawerStuds = 0.9 -- fiche CashRegister : tiroir rentré de 0,9 stud le long de DrawerSlide
SkillVisualRules.StampLiftStuds = 0.6 -- tampon levé le long de StampPivot avant la frappe
local DRAWER_PERIOD, STAMP_PERIOD, FLASH_PERIOD, FLASH_SECONDS = 7, 5, 9, 0.12

local function cycle(t: number, phase: number, period: number): number
	if not finite(t) or not finite(phase) then
		return period -- hors cycle : état de repos
	end
	return (t + phase) % period
end

-- Tiroir (studs rentrés, 0 = ouvert comme dessiné) : rentre en 0,5 s, reste fermé 1,5 s, ressort VITE (0,15 s).
function SkillVisualRules.DrawerIn(t: number, phase: number): number
	local u = cycle(t, phase, DRAWER_PERIOD)
	local d = SkillVisualRules.DrawerStuds
	if u < 0.5 then
		return d * u / 0.5
	elseif u < 2 then
		return d
	elseif u < 2.15 then
		return d * (1 - (u - 2) / 0.15)
	end
	return 0
end

-- Tampon (studs levés le long de StampPivot) : monte en 0,3 s, attend 0,2 s, frappe en 0,08 s (puis repos).
function SkillVisualRules.StampUp(t: number, phase: number): number
	local u = cycle(t, phase, STAMP_PERIOD)
	local d = SkillVisualRules.StampLiftStuds
	if u < 0.3 then
		return d * u / 0.3
	elseif u < 0.5 then
		return d
	elseif u < 0.58 then
		return d * (1 - (u - 0.5) / 0.08)
	end
	return 0
end

-- Flash de l'appareil photo : allumé FLASH_SECONDS toutes les FLASH_PERIOD secondes.
function SkillVisualRules.FlashOn(t: number, phase: number): boolean
	return cycle(t, phase, FLASH_PERIOD) < FLASH_SECONDS
end

-- ===== Arrivée des véhicules (client, Config.Parking) =====
-- Trajet : voie z = LaneZ, du départ StartX vers +X, puis virage (rayon TurnRadius) vers +Z jusqu'à la place
-- (`slot`, avant vers +Z). nil si la place n'est pas « au nord de la voie, avant vers +Z, à l'est du départ ».

export type ParkingPath = {
	length: number,
	straight: number,
	arc: number,
	slot: Vector2,
	laneZ: number,
	startX: number,
	radius: number,
}

function SkillVisualRules.ParkingPath(slot: Vector2, slotYaw: number): ParkingPath?
	local parking = SkillVisuals.Parking
	local radius = parking.TurnRadius
	local facing = BuildGeometry.Rotate(Vector2.new(0, -1), slotYaw)
	if facing.Y < 0.99 then
		return nil -- place pas tournée vers +Z
	end
	local straight = slot.X - radius - parking.StartX
	local run = slot.Y - (parking.LaneZ + radius)
	if straight < 0 or run < -1e-6 then
		return nil
	end
	local arc = math.pi / 2 * radius
	return {
		length = straight + arc + math.max(0, run),
		straight = straight,
		arc = arc,
		slot = slot,
		laneZ = parking.LaneZ,
		startX = parking.StartX,
		radius = radius,
	}
end

-- Pose (position, yaw) à `distance` mètres du départ (bornée au trajet).
function SkillVisualRules.ParkingPose(path: ParkingPath, distance: number): Pose
	local d = math.clamp(if finite(distance) then distance else 0, 0, path.length)
	local east = Vector2.new(1, 0)
	if d <= path.straight then
		return { at = Vector2.new(path.startX + d, path.laneZ), yaw = SkillVisualRules.YawToward(east) }
	end
	d -= path.straight
	if d <= path.arc then
		local angle = d / path.radius -- 0 -> pi/2
		local center = Vector2.new(path.slot.X - path.radius, path.laneZ + path.radius)
		local at = center + Vector2.new(math.sin(angle), -math.cos(angle)) * path.radius
		local heading = Vector2.new(math.cos(angle), math.sin(angle))
		return { at = at, yaw = SkillVisualRules.YawToward(heading) }
	end
	d -= path.arc
	return {
		at = Vector2.new(path.slot.X, path.laneZ + path.radius + d),
		yaw = SkillVisualRules.YawToward(Vector2.new(0, 1)),
	}
end

-- Durée du trajet (s) à Parking.SpeedMetersPerSecond.
function SkillVisualRules.ParkingSeconds(path: ParkingPath): number
	return path.length / math.max(0.1, SkillVisuals.Parking.SpeedMetersPerSecond)
end

-- Avancement (mètres) d'un véhicule qui doit être garé à `arriveAt` (horloge du serveur) : nil s'il n'y a rien à
-- animer (arrivée déjà passée de plus de `graceSeconds`, ou trop lointaine).
function SkillVisualRules.ParkingProgress(
	path: ParkingPath,
	arriveAt: number,
	now: number,
	graceSeconds: number
): number?
	if not finite(arriveAt) or not finite(now) or arriveAt <= 0 then
		return nil
	end
	local duration = SkillVisualRules.ParkingSeconds(path)
	local startAt = arriveAt - duration
	if now < startAt - 120 or now > arriveAt + graceSeconds then
		return nil
	end
	local elapsed = math.max(0, now - startAt)
	return math.min(path.length, elapsed * SkillVisuals.Parking.SpeedMetersPerSecond)
end

return table.freeze(SkillVisualRules)
