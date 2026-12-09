--!strict
-- R15Rules : règles pures des personnages R15 (DEC-115) : réglage actif ou repli, apparence d'un visiteur (déterministe), clip à jouer selon ce qu'il fait, repli d'un clip absent, budget d'animation par distance et par nombre, vitesse du clip de marche, clés de pool. Propriétaire : lead-luau-developer.
--
-- API :
--   R15Rules.Enabled(mode, templateCount): boolean
--   R15Rules.AppearanceOf(id, count): number               -- 1..count, stable pour un même visiteur
--   R15Rules.Key(appearance): string ; R15Rules.ParseKey(key): number?
--   R15Rules.Clip(state): ClipKey                           -- Sit > Ski > Walk > geste > Queue > Idle
--   R15Rules.Resolve(clip, available): ClipKey?             -- clip lui-même, sinon son repli, sinon Idle, sinon nil
--   R15Rules.Animated(distance, animatedSoFar): boolean     -- animer ce figurant ? (distance et plafond)
--   R15Rules.WalkSpeed(studsPerSecond): number              -- vitesse de lecture du clip Walk (0,5..1,6)

local CharacterRigs = require(script.Parent.Parent.Config.CharacterRigs)

export type ClipKey = "Idle" | "Walk" | "Sit" | "Ski" | "Wave" | "Queue"

export type ClipState = {
	seated: boolean,
	onSkis: boolean,
	walking: boolean,
	gesture: string?, -- "Wave" (VisitorMotion.QueueGesture) ; autre chose : ignoré
	queued: boolean,
}

local R15Rules = {}

R15Rules.KeyPrefix = "R15:"

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function R15Rules.Enabled(mode: unknown, templateCount: unknown): boolean
	return mode == "R15" and finite(templateCount) and (templateCount :: number) >= 1
end

-- Multiplication modulo 2^32 sans perte (les doubles sont exacts jusqu'à 2^53 : produit coupé en deux moitiés).
local function mul32(a: number, b: number): number
	local high = ((a // 65536) * b) % 65536
	return (high * 65536 + (a % 65536) * b) % 4294967296
end

-- Apparence d'un visiteur : hachage entier « lowbias32 » (bit32) de son identifiant, stable et bien mélangé (deux
-- visiteurs voisins ont des apparences indépendantes, quel que soit le nombre de gabarits).
function R15Rules.AppearanceOf(id: number, count: number): number
	if not finite(count) or count < 1 then
		return 1
	end
	local n = math.floor(count)
	local x = (if finite(id) then math.abs(math.floor(id)) else 0) % 4294967296
	x = bit32.bxor(x, bit32.rshift(x, 16))
	x = mul32(x, 0x7feb352d)
	x = bit32.bxor(x, bit32.rshift(x, 15))
	x = mul32(x, 0x846ca68b)
	x = bit32.bxor(x, bit32.rshift(x, 16))
	return x % n + 1
end

function R15Rules.Key(appearance: number): string
	return `{R15Rules.KeyPrefix}{math.max(1, math.floor(appearance))}`
end

function R15Rules.ParseKey(key: unknown): number?
	if typeof(key) ~= "string" or string.sub(key, 1, #R15Rules.KeyPrefix) ~= R15Rules.KeyPrefix then
		return nil
	end
	local value = tonumber(string.sub(key, #R15Rules.KeyPrefix + 1))
	if value == nil or value < 1 or value % 1 ~= 0 then
		return nil
	end
	return value
end

function R15Rules.Clip(state: ClipState): ClipKey
	if state.seated then
		return "Sit"
	elseif state.onSkis then
		return "Ski"
	elseif state.walking then
		return "Walk"
	elseif state.gesture == "Wave" then
		return "Wave"
	elseif state.queued then
		return "Queue"
	end
	return "Idle"
end

-- `available[clip]` vrai si une animation (Blender ou défaut de Roblox) existe pour ce clip.
function R15Rules.Resolve(clip: ClipKey, available: { [string]: boolean }): ClipKey?
	if available[clip] then
		return clip
	end
	local fallback = (CharacterRigs.ClipFallback :: { [string]: string })[clip]
	if fallback and available[fallback] then
		return fallback :: ClipKey
	end
	if available.Idle then
		return "Idle"
	end
	return nil
end

function R15Rules.Animated(distance: number, animatedSoFar: number): boolean
	if not finite(distance) or distance < 0 then
		return false
	end
	return distance <= CharacterRigs.AnimateStuds and animatedSoFar < CharacterRigs.MaxAnimated
end

function R15Rules.WalkSpeed(studsPerSecond: number): number
	if not finite(studsPerSecond) or studsPerSecond <= 0 then
		return 1
	end
	return math.clamp(studsPerSecond / CharacterRigs.WalkClipSpeed, 0.5, 1.6)
end

return table.freeze(R15Rules)
