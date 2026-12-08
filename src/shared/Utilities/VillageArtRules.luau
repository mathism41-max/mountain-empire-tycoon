--!strict
-- VillageArtRules : règles PURES des repères de l'Art du village (horloge de la gare, cloche, nuit, échafaudages et tas posés sur les repères Scaffold_* / Pile_*, patineurs, effet récent). Propriétaire : lead-luau-developer.
--
-- Aucun service ni Instance : testé par tests/unit/VillageArt.spec. Utilisé par Utilities/VillageMarkers (serveur et
-- client), Controllers/VillageDetailsController et Cinematic/VillageScene. Repères : fiches
-- docs/reports/import-village-*-2026-12-08.md (Attachments sous la Part `Markers`, repère du pivot, studs).
--
-- API :
--   VillageArtRules.ClockAngles(clockTime): (hour, minute)      -- radians depuis midi, sens horaire
--   VillageArtRules.HandTurn(clockTime, startClock): (hour, minute)   -- rotation à appliquer depuis la pose de l'Art
--   VillageArtRules.ShouldChime(previousClock, clockTime, everyHours): boolean
--   VillageArtRules.IsNight(phase?, clockTime): boolean
--   VillageArtRules.ScaffoldLayout(markers, offsets, piles, scaffoldAsset): { ScaffoldEntry }
--   VillageArtRules.Orbit(center, start): Orbit ; VillageArtRules.OrbitPose(orbit, speed, t): CFrame
--   VillageArtRules.IsFresh(appearAt, now, window): boolean

export type ScaffoldEntry = {
	name: string, -- "Scaffold_<n>" | "Pile_<n>" (repère) ou "Scaffold_<k>" (repli)
	kind: "Scaffold" | "Pile",
	asset: string, -- chemin « Dossier/Nom » sous ReplicatedStorage.MET_Assets
	cframe: CFrame, -- repère du bâtiment
}

export type Orbit = {
	center: Vector3,
	radius: number,
	angle: number, -- radians au départ (atan2 de z, x autour du centre)
	direction: number, -- +1 ou -1 (sens de la glisse donné par le LookVector du repère)
	height: number, -- y du repère
}

local VillageArtRules = {}

local TAU = 2 * math.pi
local EPS = 1e-6

local function finite(x: number): boolean
	return x == x and x ~= math.huge and x ~= -math.huge
end

-- Aiguilles (radians depuis midi, sens horaire vu de face) : heure sur 12 h, minute sur 60 min.
function VillageArtRules.ClockAngles(clockTime: number): (number, number)
	local h = if finite(clockTime) then clockTime % 24 else 0
	local hour = ((h % 12) / 12) * TAU
	local minute = (h % 1) * TAU
	return hour, minute
end

-- Rotation (sens horaire, radians) à appliquer aux aiguilles posées par l'Art à `startClock` (12 h 15 : fiche).
function VillageArtRules.HandTurn(clockTime: number, startClock: number): (number, number)
	local hour, minute = VillageArtRules.ClockAngles(clockTime)
	local hour0, minute0 = VillageArtRules.ClockAngles(startClock)
	return (hour - hour0) % TAU, (minute - minute0) % TAU
end

-- Vrai si l'heure a franchi un multiple de `everyHours` entre deux lectures (passage de minuit compris). Un saut de
-- plus de 12 h (reprise, changement de serveur) ne sonne pas.
function VillageArtRules.ShouldChime(previousClock: number?, clockTime: number, everyHours: number): boolean
	if previousClock == nil or not finite(previousClock) or not finite(clockTime) or everyHours <= 0 then
		return false
	end
	local delta = (clockTime - previousClock) % 24
	if delta <= EPS or delta > 12 then
		return false
	end
	local before = math.floor(previousClock / everyHours + EPS)
	local after = math.floor((previousClock + delta) / everyHours + EPS)
	return after > before
end

-- Nuit : phase du cycle si elle est connue, sinon l'heure (avant 7 h ou à partir de 18 h).
function VillageArtRules.IsNight(phase: string?, clockTime: number): boolean
	if phase == "Night" then
		return true
	elseif phase == "Day" then
		return false
	end
	local h = if finite(clockTime) then clockTime % 24 else 12
	return h < 7 or h >= 18
end

local function numbered(markers: { [string]: CFrame }, prefix: string): { { n: number, name: string, cf: CFrame } }
	local list = {}
	for name, cf in markers do
		local digits = string.match(name, `^{prefix}_(%d+)$`)
		if digits then
			table.insert(list, { n = tonumber(digits) :: number, name = name, cf = cf })
		end
	end
	table.sort(list, function(a, b)
		return a.n < b.n
	end)
	return list
end

-- Échafaudages et tas d'un bâtiment (repère du bâtiment). Repères `Scaffold_<n>` (module d'échafaudage posé par son
-- pivot sur le repère) et `Pile_<n>` (tas n° n : piles[n], sinon en alternance) : ils REMPLACENT les positions de
-- repli. Sans aucun repère : un échafaudage par position de `offsets` (Config/Village.Scaffolds).
function VillageArtRules.ScaffoldLayout(
	markers: { [string]: CFrame },
	offsets: { Vector3 },
	piles: { string },
	scaffoldAsset: string
): { ScaffoldEntry }
	local out: { ScaffoldEntry } = {}
	local scaffolds = numbered(markers, "Scaffold")
	local heaps = numbered(markers, "Pile")
	if #scaffolds == 0 and #heaps == 0 then
		for k, offset in offsets do
			table.insert(
				out,
				{ name = `Scaffold_{k}`, kind = "Scaffold", asset = scaffoldAsset, cframe = CFrame.new(offset) }
			)
		end
		return out
	end
	for _, item in scaffolds do
		table.insert(out, { name = item.name, kind = "Scaffold", asset = scaffoldAsset, cframe = item.cf })
	end
	for _, item in heaps do
		if #piles > 0 then
			local asset = piles[item.n] or piles[(item.n - 1) % #piles + 1]
			table.insert(out, { name = item.name, kind = "Pile", asset = asset, cframe = item.cf })
		end
	end
	return out
end

-- Cercle d'un patineur autour du centre de la glace, passant par son repère ; sens donné par le LookVector.
function VillageArtRules.Orbit(center: Vector3, start: CFrame): Orbit
	local offset = Vector3.new(start.Position.X - center.X, 0, start.Position.Z - center.Z)
	local radius = offset.Magnitude
	local look = start.LookVector
	-- Composante Y du produit vectoriel (offset x look) : < 0 quand le regard suit l'angle croissant (tangente
	-- (-sin, cos) dans le plan (x, z)).
	local turn = offset.Z * look.X - offset.X * look.Z
	return {
		center = center,
		radius = radius,
		angle = if radius > EPS then math.atan2(offset.Z, offset.X) else 0,
		direction = if turn > 0 then -1 else 1,
		height = start.Position.Y,
	}
end

-- Pose au temps t (s) à `speed` studs/s : sur le cercle, regard le long de la tangente.
function VillageArtRules.OrbitPose(orbit: Orbit, speed: number, t: number): CFrame
	local radius = math.max(orbit.radius, 1)
	local angle = orbit.angle + orbit.direction * speed * t / radius
	local x, z = math.cos(angle), math.sin(angle)
	local position = Vector3.new(orbit.center.X + x * radius, orbit.height, orbit.center.Z + z * radius)
	-- Dérivée de (cos, sin) : (-sin, cos) x sens.
	local tangent = Vector3.new(-z, 0, x) * orbit.direction
	return CFrame.lookAt(position, position + tangent)
end

-- Achat récent : l'effet d'achat se joue (sinon : état final d'un coup).
function VillageArtRules.IsFresh(appearAt: unknown, now: number, window: number): boolean
	if typeof(appearAt) ~= "number" or not finite(appearAt) or appearAt <= 0 then
		return false
	end
	local age = now - appearAt
	return age >= 0 and age <= window
end

return table.freeze(VillageArtRules)
