--!strict
-- Guard : prédicats de validation des données venant du client (types, bornes, NaN/inf). Propriétaire : lead-luau-developer.
-- Toutes les fonctions prennent `unknown` et renvoient un booléen ; aucune n'erreure.

local Guard = {}

local function isFinite(n: number): boolean
	-- NaN ~= NaN ; math.huge - math.huge = NaN.
	return n == n and n ~= math.huge and n ~= -math.huge
end

function Guard.FiniteNumber(value: unknown): boolean
	return typeof(value) == "number" and isFinite(value)
end

function Guard.NumberInRange(value: unknown, min: number, max: number): boolean
	return typeof(value) == "number" and isFinite(value) and value >= min and value <= max
end

function Guard.Integer(value: unknown, min: number, max: number): boolean
	return Guard.NumberInRange(value, min, max) and math.floor(value :: number) == value
end

function Guard.Boolean(value: unknown): boolean
	return typeof(value) == "boolean"
end

-- Chaîne UTF-8 valide dont la longueur (en caractères) est dans [minLength, maxLength].
-- La longueur en octets est bornée d'abord pour ne pas parcourir une chaîne énorme.
function Guard.String(value: unknown, minLength: number, maxLength: number): boolean
	if typeof(value) ~= "string" or #value > maxLength * 4 then
		return false
	end
	local length = utf8.len(value)
	return length ~= nil and length >= minLength and length <= maxLength
end

-- Valeur appartenant à un ensemble fermé (ex. identifiants de catalogue) : set = { [valeur] = true }.
function Guard.OneOf(value: unknown, set: { [any]: boolean }): boolean
	return value ~= nil and set[value :: any] == true
end

function Guard.Vector3(value: unknown, maxMagnitude: number): boolean
	if typeof(value) ~= "Vector3" then
		return false
	end
	return isFinite(value.X) and isFinite(value.Y) and isFinite(value.Z) and value.Magnitude <= maxMagnitude
end

function Guard.CFrame(value: unknown, maxMagnitude: number): boolean
	if typeof(value) ~= "CFrame" then
		return false
	end
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = value:GetComponents()
	for _, n in { x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 } do
		if not isFinite(n) then
			return false
		end
	end
	return value.Position.Magnitude <= maxMagnitude
end

-- Instance d'une classe donnée, encore dans le DataModel (le client peut envoyer des références arbitraires).
function Guard.Instance(value: unknown, className: string): boolean
	return typeof(value) == "Instance" and value:IsA(className) and value:IsDescendantOf(game)
end

return table.freeze(Guard)
