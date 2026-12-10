--!strict
-- CameraShellRules : règles PURES des « coques de caméra » (pièces visibles des modèles de l'Art qui arrêtent la caméra du joueur sans jamais le bloquer). Propriétaire : lead-luau-developer.
--
-- 3e Play du 2026-12-10 : près du portique « STATION DE STEVE » (MET_Wake_StationSign), des plaques d'accueil et du
-- calendrier du guichet, la caméra entrait dans les modèles (écran rempli de bois).
-- Cause (lue dans le module caméra de Roblox, PlayerModule/CameraModule/ZoomController/Popper) : une pièce n'arrête la
-- caméra que si elle est à la fois CanQuery (rayon), CanCollide (RespectCanCollide) et presque opaque (transparence
-- totale < 0,25). Or les MeshParts de l'Art sont sans collision ni rayon (finition d'import), et les Parts du dossier
-- Colliders sont invisibles (transparence 1) : rien n'arrête la caméra.
-- Correctif (client seulement, Controllers/CameraShellController) : les pièces retenues ici deviennent CanQuery et
-- CanCollide juste AVANT la mise à jour de la caméra, puis reprennent leurs valeurs juste APRÈS, à chaque image. La
-- physique, les rayons des autres scripts (sol, guidage, compagnons) et le serveur ne les voient jamais changer.
--
-- API publique :
--   CameraShellRules.Tag : étiquette (CollectionService) des modèles à coque.
--   CameraShellRules.Qualifies(candidate): boolean
--   CameraShellRules.InRange(focus, center, size): boolean

local CameraShellRules = {}

CameraShellRules.Tag = "MET_CameraShell"
CameraShellRules.MIN_SIZE = 1.5 -- studs : plus grande dimension minimale (petits accessoires ignorés)
CameraShellRules.MAX_TRANSPARENCY = 0.25 -- au-delà, la caméra de Roblox traverse de toute façon
CameraShellRules.RADIUS = 60 -- studs : seules les pièces proches du sujet de la caméra sont activées
CameraShellRules.REFRESH_SECONDS = 0.5 -- relecture de la liste des pièces proches

-- Noms jamais retenus (la pièce elle-même ou un de ses parents) : collisions invisibles, repères, tapis au sol (modèle
-- de l'Art ou pièce greybox « Mat »), lanterne.
CameraShellRules.SKIP_NAMES = table.freeze({
	Colliders = true,
	Markers = true,
	Mat = true,
	CounterLamp = true,
}) :: { [string]: boolean }

-- Pièces de l'Art jamais retenues (fin du nom) : vitres, lumières, repères.
CameraShellRules.SKIP_SUFFIXES = table.freeze({ "_Glass", "_Pane", "_Light", "_Anchor" })

export type Candidate = {
	name: string,
	transparency: number,
	size: Vector3,
	ancestors: { string }, -- noms des parents entre la pièce et le modèle étiqueté (exclu)
}

local function finite(value: number): boolean
	return value == value and value > -math.huge and value < math.huge
end

-- Vrai si la pièce doit arrêter la caméra : assez grande, presque opaque, hors dossiers et pièces exclus.
function CameraShellRules.Qualifies(candidate: Candidate): boolean
	local size = candidate.size
	if not (finite(size.X) and finite(size.Y) and finite(size.Z)) then
		return false
	end
	if math.max(size.X, size.Y, size.Z) < CameraShellRules.MIN_SIZE then
		return false
	end
	local transparency = candidate.transparency
	if not finite(transparency) or transparency >= CameraShellRules.MAX_TRANSPARENCY then
		return false
	end
	if CameraShellRules.SKIP_NAMES[candidate.name] then
		return false
	end
	for _, name in candidate.ancestors do
		if CameraShellRules.SKIP_NAMES[name] then
			return false
		end
	end
	for _, suffix in CameraShellRules.SKIP_SUFFIXES do
		if #candidate.name >= #suffix and string.sub(candidate.name, -#suffix) == suffix then
			return false
		end
	end
	return true
end

-- Vrai si une pièce (centre, taille) est assez proche du sujet de la caméra pour être activée.
function CameraShellRules.InRange(focus: Vector3, center: Vector3, size: Vector3): boolean
	local reach = CameraShellRules.RADIUS + size.Magnitude / 2
	local distance = (center - focus).Magnitude
	return distance == distance and distance <= reach
end

return table.freeze(CameraShellRules)
