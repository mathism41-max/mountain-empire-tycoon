--!strict
-- GuideSeenRules : guides déjà vus (DEC-157 point 5) : catalogue ordonné des guides, sauvegarde compacte en bits (champ FACULTATIF `guides`, clé disque `gd`, sans changer de schéma), attribut répliqué, validation de la Remote GuideSeen. Pur. Propriétaire : lead-luau-developer.
--
-- Pourquoi un champ à part : l'ensemble « déjà vu » des cinématiques (Config/Cinematics.SeenIds) est plafonné à
-- Limits.SchemaMaxCinematics = 32 entrées (18 prises) et coûte ~25 octets par entrée ; les guides du plan des aides
-- (docs/ui/PLAN_AIDES_JOUEUR_BLOQUE.md §7 : principes, menus, onglets, cartes) en demandent une quarantaine. Ici : un
-- bit par guide, WordBits bits par entier, MaxWords entiers au plus (~10 octets par entier en JSON).
--
-- Règles :
-- - Ids : ordre FIGÉ, ajout à la FIN seulement (le rang d'un guide = son bit pour toujours). Un guide retiré du jeu
--   garde sa place (renommer = nouvel identifiant à la fin).
-- - Les 7 premiers sont les aides du projecteur déjà en jeu (Utilities/SpotlightRules.Notions) : leur « déjà vu »
--   d'avant (dans cinematicsSeen) reste lu par le client (union), jamais recopié.
-- - Décodage défensif : forme illisible = rien vu (jamais une erreur de chargement) ; bits inconnus (guides d'un serveur
--   plus récent) GARDÉS tels quels.
-- - Aucun effet de jeu : un client qui ment choisit seulement les guides qu'il ne voit pas.
--
-- API :
--   GuideSeenRules.Ids, GuideSeenRules.WordBits, GuideSeenRules.MaxWords
--   GuideSeenRules.IndexOf(id): number?          -- rang 1..#Ids
--   GuideSeenRules.IsGuide(id): boolean
--   GuideSeenRules.New(): Words                  -- rien vu
--   GuideSeenRules.Has(words, id): boolean
--   GuideSeenRules.Set(words, id): boolean       -- vrai si le bit vient d'être posé
--   GuideSeenRules.Clear(words): number          -- oublie tout (« Revoir les aides ») ; rend le nombre oublié
--   GuideSeenRules.Encode(words): { number }?    -- forme disque (`gd`), nil si rien vu
--   GuideSeenRules.Decode(raw): (Words, number)  -- (mots, nombre de corrections)
--   GuideSeenRules.ToAttribute(words): string    -- attribut Player GuidesSeen (« 5,0 » ; "" si rien vu)
--   GuideSeenRules.FromAttribute(value): { [string]: true }
--   GuideSeenRules.ValidSeenArgs(id, ending?): boolean  -- Remote GuideSeen (nombre exact d'arguments)

local FunnelRules = require(script.Parent.FunnelRules)

export type Words = { number }

local GuideSeenRules = {}

GuideSeenRules.WordBits = 30 -- bits par entier (bit32 sûr, JSON exact)
GuideSeenRules.MaxWords = 4 -- 120 guides au plus

-- ORDRE FIGÉ : ajouter à la fin seulement.
GuideSeenRules.Ids = table.freeze({
	-- 1-7 : aides du projecteur en jeu (Utilities/SpotlightRules.Notions).
	"HintPad",
	"HintServe",
	"HintHire",
	"HintUpgrade",
	"HintSkillOpen",
	"HintSkill",
	"HintCapacity",
	-- 8-13 : guides obligatoires à venir (DEC-157 point 7) et étapes suivantes.
	"GuideFirstBuy",
	"GuideMarcelChest",
	"GuideBuild",
	"GuideBuildPlace",
	"GuideFirstClientLeft",
	"GuideShop",
	-- 14-17 : guides « seulement si bloqué » (DEC-157 point 7).
	"GuideCollection",
	"GuideMap",
	"GuideQuests",
	"GuideOtherTab",
	-- 18-30 : 1re ouverture des onglets (PLAN_AIDES §7.1).
	"TabStation",
	"TabGuide",
	"TabCrew",
	"TabDecor",
	"TabModels",
	"TabGift",
	"TabChests",
	"TabDaily",
	"TabJournal",
	"TabChalet",
	"TabVillage",
	"TabStyles",
	"TabPotions",
	-- 31-38 : cartes du carrousel au bon moment (PARCOURS_5_PROFILS §5.2).
	"Card1",
	"Card2",
	"Card3",
	"Card4",
	"Card5",
	"Card6",
	"Card7",
	"Card8",
	-- 39-42 : présentation des boutons du HUD quand ils apparaissent au nouveau début (test PS5 du 2026-12-11 : menus
	-- jamais vus ; Utilities/SpotlightRules, UI/Refonte).
	"HintTileJournal",
	"HintTileMap",
	"HintTileStation",
	"HintTileBuild",
	-- 43 (2026-12-13, tests du 12/12) : réplique de Marcel « ta motoneige t'attend » (Controllers/SnowmobileController,
	-- SnowmobileRules.ReadyLineDue) : dite une fois par profil, et toujours au déblocage pendant une session.
	"GuideSnowmobile",
})

assert(
	#GuideSeenRules.Ids <= GuideSeenRules.WordBits * GuideSeenRules.MaxWords,
	"[GuideSeenRules] trop de guides pour le format"
)

local INDEX: { [string]: number } = {}
for index, id in GuideSeenRules.Ids do
	assert(INDEX[id] == nil, `[GuideSeenRules] {id} en double`)
	INDEX[id] = index
end

local WORD_MAX = 2 ^ GuideSeenRules.WordBits - 1

function GuideSeenRules.IndexOf(id: unknown): number?
	if typeof(id) ~= "string" then
		return nil
	end
	return INDEX[id]
end

function GuideSeenRules.IsGuide(id: unknown): boolean
	return GuideSeenRules.IndexOf(id) ~= nil
end

function GuideSeenRules.New(): Words
	return {}
end

local function place(index: number): (number, number)
	local word = (index - 1) // GuideSeenRules.WordBits + 1
	local bit = (index - 1) % GuideSeenRules.WordBits
	return word, bit
end

function GuideSeenRules.Has(words: Words, id: string): boolean
	local index = GuideSeenRules.IndexOf(id)
	if index == nil then
		return false
	end
	local word, bit = place(index)
	local value = words[word] or 0
	return bit32.btest(value, bit32.lshift(1, bit))
end

function GuideSeenRules.Set(words: Words, id: string): boolean
	local index = GuideSeenRules.IndexOf(id)
	if index == nil then
		return false
	end
	local word, bit = place(index)
	for fill = #words + 1, word do
		words[fill] = 0
	end
	local value = words[word]
	local mask = bit32.lshift(1, bit)
	if bit32.btest(value, mask) then
		return false
	end
	words[word] = bit32.bor(value, mask)
	return true
end

local function popcount(value: number): number
	local count = 0
	local rest = value
	while rest ~= 0 do
		rest = bit32.band(rest, rest - 1)
		count += 1
	end
	return count
end

function GuideSeenRules.Clear(words: Words): number
	local count = 0
	for index, value in words do
		count += popcount(value)
		words[index] = 0
	end
	for index = #words, 1, -1 do
		words[index] = nil
	end
	return count
end

-- Forme disque : liste d'entiers sans zéros de fin ; nil si rien vu (aucune clé écrite).
function GuideSeenRules.Encode(words: Words): { number }?
	local last = 0
	for index = 1, math.min(#words, GuideSeenRules.MaxWords) do
		if (words[index] or 0) ~= 0 then
			last = index
		end
	end
	if last == 0 then
		return nil
	end
	local out = table.create(last, 0)
	for index = 1, last do
		out[index] = words[index] or 0
	end
	return out
end

local function validWord(value: unknown): boolean
	return typeof(value) == "number"
		and value == value
		and value >= 0
		and value <= WORD_MAX
		and math.floor(value) == value
end

-- Lecture défensive : absent -> rien vu (0 correction) ; illisible -> rien vu (1 correction) ; entier invalide -> 0
-- (compté) ; au-delà de MaxWords -> écarté (compté).
function GuideSeenRules.Decode(raw: unknown): (Words, number)
	if raw == nil then
		return {}, 0
	end
	if typeof(raw) ~= "table" then
		return {}, 1
	end
	local fixed = 0
	local words: Words = {}
	local list = raw :: { [any]: unknown }
	local length = #(list :: { unknown })
	for key in list do
		-- Clés hors de la liste 1..length (texte, trous, fractions) : écartées et comptées.
		if typeof(key) ~= "number" or key < 1 or key > length or math.floor(key) ~= key then
			fixed += 1
		end
	end
	for index = 1, length do
		local value = list[index]
		if index > GuideSeenRules.MaxWords then
			fixed += 1
		elseif validWord(value) then
			words[index] = value :: number
		else
			words[index] = 0
			fixed += 1
		end
	end
	-- Zéros de fin retirés (forme canonique).
	for index = #words, 1, -1 do
		if words[index] == 0 then
			words[index] = nil
		else
			break
		end
	end
	return words, fixed
end

function GuideSeenRules.ToAttribute(words: Words): string
	local encoded = GuideSeenRules.Encode(words)
	if encoded == nil then
		return ""
	end
	local parts = table.create(#encoded, "")
	for index, value in encoded do
		parts[index] = tostring(math.floor(value))
	end
	return table.concat(parts, ",")
end

function GuideSeenRules.FromAttribute(value: unknown): { [string]: true }
	local seen: { [string]: true } = {}
	if typeof(value) ~= "string" or value == "" or #value > 80 then
		return seen
	end
	local words: Words = {}
	for part in string.gmatch(value, "[^,]+") do
		local number = tonumber(part)
		if number == nil or not validWord(number) or #words >= GuideSeenRules.MaxWords then
			return {}
		end
		table.insert(words, number :: number)
	end
	for _, id in GuideSeenRules.Ids do
		if GuideSeenRules.Has(words, id) then
			seen[id] = true
		end
	end
	return seen
end

-- Remote GuideSeen : (id) ou (id, façon de finir "Finished" | "Skipped" | "Off") ; rien d'autre.
function GuideSeenRules.ValidSeenArgs(id: unknown, ...: unknown): boolean
	local extra = select("#", ...)
	if extra > 1 then
		return false
	end
	if extra == 1 and FunnelRules.Ending((...)) == nil then
		return false
	end
	return GuideSeenRules.IsGuide(id)
end

return table.freeze(GuideSeenRules)
