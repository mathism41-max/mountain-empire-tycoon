--!strict
-- R15Rules : règles pures des personnages R15 (DEC-115) : réglage actif ou repli, apparence d'un visiteur (déterministe), clip à jouer selon ce qu'il fait, repli d'un clip absent, budget d'animation par distance et par nombre, vitesse du clip de marche, clés de pool. Propriétaire : lead-luau-developer.
--
-- API :
--   R15Rules.Enabled(mode, templateCount): boolean
--   R15Rules.AppearanceOf(id, count): number               -- 1..count, stable pour un même visiteur
--   R15Rules.Key(appearance): string ; R15Rules.ParseKey(key): number?
--   R15Rules.Clip(state): ClipKey                           -- Sit > Ski > Run > Walk > geste > Queue > Idle
--   R15Rules.ClipAsset(id): string?                         -- identifiant numérique publié -> "rbxassetid://n" (0 : nil)
--   R15Rules.RunSpeed(studsPerSecond): number               -- vitesse de lecture du clip Run (0,6..1,5)
--   R15Rules.Resolve(clip, available): ClipKey?             -- clip lui-même, sinon son repli, sinon Idle, sinon nil
--   R15Rules.Cutoff(distances): number                      -- distance d'animation de l'image : les MaxAnimated plus proches
--   R15Rules.Animated(distance, animatedSoFar, cutoff?): boolean -- animer ce figurant ? (distance, plus proches, plafond)
--   R15Rules.SeatHeight(rootToHip, thighThickness): number  -- assis : centre de la racine au-dessus du coussin
--   R15Rules.Detail(distance, wasDetailed): boolean        -- skis (et accessoires) montrés ? hystérésis DetailStuds
--   R15Rules.VisibleFor(skiers): number                     -- DEC-117 : figurants montrés selon la taille de la station
--   R15Rules.VisibleBudget(r15, economyMax, skiers): number -- R15 : VisibleFor ; ancien système : economyMax
--   R15Rules.VisibleCeiling(economyMax): number             -- plus grand nombre possible (pool, contrôle serveur)
--   R15Rules.WalkSpeed(studsPerSecond): number              -- vitesse de lecture du clip Walk (0,5..1,6)
--   R15Rules.NpcTag / NpcClipAttribute                      -- figurants fixes du serveur (CharacterRigService.NewFigure)
--   R15Rules.NpcClip(value): ClipKey                        -- clip lu dans l'attribut (inconnu : Idle)
--   R15Rules.NamedLook(key, jacket?): Look?                 -- couleurs d'un personnage nommé, veste remplacée
--   R15Rules.NpcAnimated(distance, reduced): boolean        -- PNJ animé ? (AnimateStuds ; jamais si mouvements réduits)

local CharacterRigs = require(script.Parent.Parent.Config.CharacterRigs)

export type ClipKey = "Idle" | "Walk" | "Run" | "Sit" | "Ski" | "Wave" | "Queue"

export type ClipState = {
	seated: boolean,
	onSkis: boolean,
	walking: boolean,
	gesture: string?, -- "Wave" (VisitorMotion.QueueGesture) ; autre chose : ignoré
	queued: boolean,
	running: boolean?, -- à pied plus vite que CharacterRigs.RunSpeedMin (visiteur pressé)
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
	elseif state.walking and state.running == true then
		return "Run"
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

-- Distance limite d'animation pour cette image : les MaxAnimated figurants les plus PROCHES de la caméra (distances de
-- l'image précédente), jamais au-delà d'AnimateStuds. Moins de MaxAnimated figurants près : AnimateStuds.
function R15Rules.Cutoff(distances: { number }): number
	local near: { number } = {}
	for _, distance in distances do
		if finite(distance) and distance >= 0 and distance <= CharacterRigs.AnimateStuds then
			table.insert(near, distance)
		end
	end
	if #near <= CharacterRigs.MaxAnimated then
		return CharacterRigs.AnimateStuds
	end
	table.sort(near)
	return near[CharacterRigs.MaxAnimated]
end

function R15Rules.Animated(distance: number, animatedSoFar: number, cutoff: number?): boolean
	if not finite(distance) or distance < 0 then
		return false
	end
	local limit = CharacterRigs.AnimateStuds
	if cutoff ~= nil and finite(cutoff) and cutoff >= 0 then
		limit = math.min(limit, cutoff)
	end
	return distance <= limit and animatedSoFar < CharacterRigs.MaxAnimated
end

-- Assis (clip Sit : cuisses à l'horizontale, buste droit) : la racine est au-dessus du coussin de la distance racine ->
-- hanche plus une demi-épaisseur de cuisse. Valeurs absurdes : 1,3 stud (R15 par défaut).
function R15Rules.SeatHeight(rootToHip: number, thighThickness: number): number
	if not finite(rootToHip) or not finite(thighThickness) or thighThickness < 0 then
		return 1.3
	end
	local height = rootToHip + thighThickness / 2
	if height < 0.3 or height > 3 then
		return 1.3
	end
	return height
end

-- Détail d'un figurant lointain (skis, accessoires) : caché au-delà de DetailStuds, remontré en deçà de
-- DetailStuds * DetailHysteresis (pas de clignotement à la limite).
function R15Rules.Detail(distance: number, wasDetailed: boolean): boolean
	if not finite(distance) or distance < 0 then
		return wasDetailed
	end
	if wasDetailed then
		return distance <= CharacterRigs.DetailStuds
	end
	return distance <= CharacterRigs.DetailStuds * CharacterRigs.DetailHysteresis
end

-- DEC-117 : figurants montrés selon le nombre de skieurs de la station (courbe CharacterRigs.VisibleCurve, linéaire
-- entre les points, constante après le dernier), jamais plus que les skieurs ni que VisibleMax (plafond PS5).
function R15Rules.VisibleFor(skiers: number): number
	if not finite(skiers) or skiers <= 0 then
		return 0
	end
	local curve = CharacterRigs.VisibleCurve
	local value = curve[#curve].visible
	for index, point in curve do
		if skiers <= point.skiers then
			if index == 1 then
				value = point.visible
			else
				local before = curve[index - 1]
				local k = (skiers - before.skiers) / (point.skiers - before.skiers)
				value = before.visible + (point.visible - before.visible) * k
			end
			break
		end
	end
	return math.max(0, math.min(math.floor(value + 1e-9), math.floor(skiers), CharacterRigs.VisibleMax))
end

function R15Rules.VisibleBudget(r15: boolean, economyMax: number, skiers: number): number
	if r15 then
		return R15Rules.VisibleFor(skiers)
	end
	return economyMax
end

function R15Rules.VisibleCeiling(economyMax: number): number
	return math.max(economyMax, CharacterRigs.VisibleMax)
end

function R15Rules.ClipAsset(id: unknown): string?
	if not finite(id) or (id :: number) <= 0 or (id :: number) % 1 ~= 0 then
		return nil
	end
	return `rbxassetid://{string.format("%d", id :: number)}`
end

function R15Rules.RunSpeed(studsPerSecond: number): number
	if not finite(studsPerSecond) or studsPerSecond <= 0 then
		return 1
	end
	return math.clamp(studsPerSecond / CharacterRigs.RunClipSpeed, 0.6, 1.5)
end

function R15Rules.WalkSpeed(studsPerSecond: number): number
	if not finite(studsPerSecond) or studsPerSecond <= 0 then
		return 1
	end
	return math.clamp(studsPerSecond / CharacterRigs.WalkClipSpeed, 0.5, 1.6)
end

-- ===== PNJ nommés (règle du créateur, DEC-115 rappelée le 2026-12-10 : tous les PNJ en personnages Roblox) =====

-- Figurants fixes posés par le SERVEUR (Services/CharacterRigService.NewFigure) : tag et attribut du clip, lus par le
-- client (Controllers/NpcRigController).
R15Rules.NpcTag = "MET_R15Npc"
R15Rules.NpcClipAttribute = "NpcClip"

local CLIP_SET: { [string]: boolean } =
	{ Idle = true, Walk = true, Run = true, Sit = true, Ski = true, Wave = true, Queue = true }

-- Clip d'un figurant du serveur (lecture méfiante de l'attribut) : un clip connu, sinon Idle.
function R15Rules.NpcClip(value: unknown): ClipKey
	if typeof(value) == "string" and CLIP_SET[value] then
		return value :: ClipKey
	end
	return "Idle"
end

-- Couleurs d'un personnage nommé (Config/CharacterRigs.Named), veste remplacée si `jacket` est donnée (enfants de
-- l'école, personnel de l'arbre v2 : une copie repeinte une seule fois avant sa mise dans le monde). nil : clé inconnue.
function R15Rules.NamedLook(key: string, jacket: Color3?): { skin: Color3, jacket: Color3, pants: Color3 }?
	local look = CharacterRigs.Named[key]
	if look == nil then
		return nil
	end
	return { skin = look.skin, jacket = jacket or look.jacket, pants = look.pants }
end

-- Figurant d'un PNJ : animé seulement près de la caméra (AnimateStuds, comme les visiteurs) et jamais avec « réduire
-- les mouvements » (pose de repos figée) ; distance absurde : non animé.
function R15Rules.NpcAnimated(distance: number, reduced: boolean): boolean
	if reduced or not finite(distance) or distance < 0 then
		return false
	end
	return distance <= CharacterRigs.AnimateStuds
end

return table.freeze(R15Rules)
