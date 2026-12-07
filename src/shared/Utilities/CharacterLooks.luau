--!strict
-- CharacterLooks : règles PURES du modèle d'un PNJ selon sa version d'apparence (DEC-056) : archétype d'un visiteur, version affichée (qualité graphique, modèle présent), modèle d'un visiteur ou d'un employé, balancement des jambes. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/Characters.spec. Données : Config/Characters. Utilisé par
-- LookRules.ModelAvailable (plaques), VisitorController (figurants) et CounterService (Léa au guichet).
--
-- Règles :
-- - Archétype d'un visiteur : tiré de son identifiant (déterministe, aucun hasard), dans le groupe « sans matériel »
--   (location) ou « équipé ». Le même visiteur garde le même modèle d'une seconde à l'autre et sur tous les clients.
-- - Version affichée = version achetée par le propriétaire de la vallée (1..3), plafonnée à LowQualityMaxVersion en
--   qualité graphique basse, puis descendue jusqu'à une version dont le modèle est présent ; 1 (blocs) sinon.
-- - Version « branchée » des visiteurs : les 4 archétypes ont un modèle importé à cette version (sinon aucune plaque).

local Characters = require(script.Parent.Parent.Config.Characters)

type Archetype = Characters.Archetype
type ArchetypeShare = Characters.ArchetypeShare

local CharacterLooks = {}

CharacterLooks.MaxVersion = 3
-- Balancement des jambes à pied : amplitude (radians) et foulée (radians de phase par stud parcouru).
CharacterLooks.LegAmplitude = math.rad(28)
CharacterLooks.StridePerStud = 1.6

local function pick(list: { ArchetypeShare }, id: number): Archetype
	local total = 0
	for _, share in list do
		total += share.weight
	end
	-- Hachage multiplicatif (Knuth), bits de poids fort : des identifiants qui se suivent sont bien mélangés.
	local hashed = ((math.floor(math.abs(id)) % 65536) * 2654435761) % 4294967296
	local slot = bit32.rshift(hashed, 16) % total
	for _, share in list do
		if slot < share.weight then
			return share.archetype
		end
		slot -= share.weight
	end
	return list[#list].archetype
end

function CharacterLooks.ArchetypeOf(id: number, needsRental: boolean, config: Characters.CharactersConfig?): Archetype
	local c = config or Characters
	if id ~= id then
		id = 0
	end
	return pick(if needsRental then c.RentalShares else c.EquippedShares, id)
end

-- Version achetée lue d'un attribut ou d'une sauvegarde : entier 1..MaxVersion (1 si absente ou invalide).
function CharacterLooks.Clamp(version: unknown): number
	if typeof(version) ~= "number" or version ~= version then
		return 1
	end
	return math.clamp(math.floor(version), 1, CharacterLooks.MaxVersion)
end

-- Version affichée. `available(version)` : modèle de cette version présent (jamais appelée pour 1).
function CharacterLooks.DisplayVersion(
	bought: unknown,
	lowQuality: boolean,
	available: (version: number) -> boolean,
	config: Characters.CharactersConfig?
): number
	local c = config or Characters
	local version = CharacterLooks.Clamp(bought)
	if lowQuality then
		version = math.min(version, c.LowQualityMaxVersion)
	end
	while version > 1 and not available(version) do
		version -= 1
	end
	return version
end

-- Modèle d'un visiteur de cet archétype à cette version (nil : blocs).
function CharacterLooks.VisitorAsset(version: number, archetype: string, config: Characters.CharactersConfig?): string?
	local byArchetype = (config or Characters).VisitorAssets[version]
	return if byArchetype then byArchetype[archetype] else nil
end

-- Les 4 archétypes ont un modèle importé à cette version (`hasAsset` : chemin présent sous MET_Assets).
function CharacterLooks.VisitorsAvailable(
	version: number,
	hasAsset: (path: string) -> boolean,
	config: Characters.CharactersConfig?
): boolean
	local c = config or Characters
	if version < 2 or version > CharacterLooks.MaxVersion then
		return false
	end
	for _, archetype in c.Archetypes do
		local path = CharacterLooks.VisitorAsset(version, archetype, c)
		if path == nil or not hasAsset(path) then
			return false
		end
	end
	return true
end

-- Modèle de l'employé d'un poste à cette version (nil : aucun).
function CharacterLooks.StaffAsset(post: string, version: number, config: Characters.CharactersConfig?): string?
	local byVersion = (config or Characters).StaffAssets[post]
	return if byVersion then byVersion[version] else nil
end

function CharacterLooks.StaffAvailable(
	post: string,
	version: number,
	hasAsset: (path: string) -> boolean,
	config: Characters.CharactersConfig?
): boolean
	if version < 2 or version > CharacterLooks.MaxVersion then
		return false
	end
	local path = CharacterLooks.StaffAsset(post, version, config)
	return path ~= nil and hasAsset(path)
end

-- Figurant d'un employé au poste : modèle de la version achetée (ou de la plus haute version présente en dessous),
-- seulement s'il est embauché ; nil : aucun figurant (les postes n'ont pas de figurant en blocs au 2026-12-07).
function CharacterLooks.StaffFigure(
	post: string,
	bought: unknown,
	hired: boolean,
	hasAsset: (path: string) -> boolean,
	config: Characters.CharactersConfig?
): string?
	if not hired then
		return nil
	end
	local version = CharacterLooks.DisplayVersion(bought, false, function(v: number): boolean
		return CharacterLooks.StaffAvailable(post, v, hasAsset, config)
	end, config)
	return if version >= 2 then CharacterLooks.StaffAsset(post, version, config) else nil
end

-- Angle des jambes (radians, jambe gauche ; la droite prend l'opposé) : balancement à pied seulement, à partir de la
-- foulée cumulée (studs parcourus) ; 0 sur les skis (glisse), à l'arrêt ou assis.
function CharacterLooks.LegAngle(onFoot: boolean, strideStuds: number): number
	if not onFoot or strideStuds ~= strideStuds then
		return 0
	end
	return CharacterLooks.LegAmplitude * math.sin(strideStuds * CharacterLooks.StridePerStud)
end

return table.freeze(CharacterLooks)
