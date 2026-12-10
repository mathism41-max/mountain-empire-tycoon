--!strict
-- CharacterLooks : règles PURES du modèle d'un PNJ (DEC-058 : réaliste dès le départ) : archétype d'un visiteur, visiteurs modélisés ou en blocs (qualité graphique, modèles présents), modèle d'un employé embauché, balancement des jambes. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/Characters.spec. Données : Config/Characters. Utilisé par
-- VisitorController (figurants) et CounterService (Léa au guichet).
--
-- Règles (DEC-058) :
-- - Aucune version d'apparence pour les PNJ (ni achat, ni plaque, ni attribut) : un visiteur est montré avec le modèle
--   P9 de son archétype dès son arrivée ; un employé avec son modèle dès son embauche.
-- - Archétype d'un visiteur : tiré de son identifiant (déterministe, aucun hasard), dans le groupe « sans matériel »
--   (location) ou « équipé ». Le même visiteur garde le même modèle d'une seconde à l'autre et sur tous les clients.
-- - Visiteurs modélisés si les 4 archétypes ont leur modèle importé ET que le client n'est pas en qualité graphique
--   basse (Config/Characters.LowQualityBlocks) ; sinon blocs (secours ou affichage simplifié, aucun effet de jeu).
-- - Employé : modèle de son poste s'il est embauché, que le modèle est importé et que sa place au poste est connue ;
--   nil sinon (aucun figurant : les postes n'ont pas de figurant en blocs).

local Characters = require(script.Parent.Parent.Config.Characters)

type Archetype = Characters.Archetype
type ArchetypeShare = Characters.ArchetypeShare

local CharacterLooks = {}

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

-- Modèle P9 d'un visiteur de cet archétype (nil : archétype inconnu).
function CharacterLooks.VisitorAsset(archetype: string, config: Characters.CharactersConfig?): string?
	return (config or Characters).VisitorModels[archetype]
end

-- Les 4 archétypes ont un modèle importé (`hasAsset` : chemin présent sous MET_Assets).
function CharacterLooks.VisitorsAvailable(
	hasAsset: (path: string) -> boolean,
	config: Characters.CharactersConfig?
): boolean
	local c = config or Characters
	for _, archetype in c.Archetypes do
		local path = CharacterLooks.VisitorAsset(archetype, c)
		if path == nil or not hasAsset(path) then
			return false
		end
	end
	return true
end

-- Visiteurs montrés modélisés sur ce client (false : blocs). Lu une fois par instantané (pas par visiteur).
function CharacterLooks.ShowVisitorModels(
	lowQuality: boolean,
	hasAsset: (path: string) -> boolean,
	config: Characters.CharactersConfig?
): boolean
	local c = config or Characters
	if lowQuality and c.LowQualityBlocks then
		return false
	end
	return CharacterLooks.VisitorsAvailable(hasAsset, c)
end

-- Modèle d'un visiteur (nil : blocs). `modeled` : CharacterLooks.ShowVisitorModels.
function CharacterLooks.VisitorModel(
	id: number,
	needsRental: boolean,
	modeled: boolean,
	config: Characters.CharactersConfig?
): string?
	if not modeled then
		return nil
	end
	return CharacterLooks.VisitorAsset(CharacterLooks.ArchetypeOf(id, needsRental, config), config)
end

-- Modèle de l'employé d'un poste (nil : aucun modèle prévu).
function CharacterLooks.StaffAsset(post: string, config: Characters.CharactersConfig?): string?
	return (config or Characters).StaffModels[post]
end

-- Figurant d'un employé à son poste (règle générique, DEC-058) : modèle de son poste dès qu'il est embauché, si ce
-- modèle est importé et que sa place est connue (Config/Characters.StaffPlaces) ; nil : aucun figurant.
function CharacterLooks.StaffFigure(
	post: string,
	hired: boolean,
	hasAsset: (path: string) -> boolean,
	config: Characters.CharactersConfig?
): string?
	local c = config or Characters
	if hired ~= true or c.StaffPlaces[post] == nil then
		return nil
	end
	local path = CharacterLooks.StaffAsset(post, c)
	return if path ~= nil and hasAsset(path) then path else nil
end

CharacterLooks.RigPrefix = "R15:" -- clé d'un figurant R15 (« R15:<clé de CharacterRigs.Named> »)

-- Figurant d'un employé (DEC-115, 2026-12-10) : « R15:<clé> » si son poste a un personnage R15 dont le gabarit est
-- prêt (`hasRig`), sinon le modèle de l'Art (StaffFigure : importé, embauché, place connue), sinon nil. Un changement de
-- cette clé (gabarit devenu prêt) fait reposer le figurant (CounterService).
function CharacterLooks.StaffFigureKey(
	post: string,
	hired: boolean,
	hasAsset: (path: string) -> boolean,
	hasRig: (key: string) -> boolean,
	config: Characters.CharactersConfig?
): string?
	local c = config or Characters
	if hired ~= true or c.StaffPlaces[post] == nil then
		return nil
	end
	local rigKey = c.StaffRigs[post]
	if rigKey ~= nil and hasRig(rigKey) then
		return CharacterLooks.RigPrefix .. rigKey
	end
	return CharacterLooks.StaffFigure(post, hired, hasAsset, c)
end

-- Clé R15 d'une clé de figurant (« R15:Lea » -> « Lea ») ; nil pour un chemin de modèle de l'Art.
function CharacterLooks.RigOf(figureKey: string?): string?
	if figureKey == nil or string.sub(figureKey, 1, #CharacterLooks.RigPrefix) ~= CharacterLooks.RigPrefix then
		return nil
	end
	local key = string.sub(figureKey, #CharacterLooks.RigPrefix + 1)
	return if key ~= "" then key else nil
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
