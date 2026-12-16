--!strict
-- AfterChaletRules : règles PURES des chalets 2 et 3 (DEC-092) : sauvegarde compacte `ac`, plaques, achat d'un morceau, styles (achat, choix), palette, chantier, intérieur, sentier rapide, plafond hors ligne, assainissement. Propriétaire : lead-luau-developer.
--
-- Aucun service, aucune Instance : testé par tests/unit/AfterChalet.spec. Valeurs : Config/EconomyAfterChalet (prix),
-- Config/AfterChalet (place, repères), Config/AfterChaletModels (contrats de l'Art). Service : AfterChaletService.
--
-- Sauvegarde `ac` (schéma v17, Types/PlayerData) : UN entier 0 .. 2^29 - 1 (au plus 9 chiffres, `,"ac":536870911` =
-- 16 octets dans le JSON) :
--   bits 0 à 6   : morceaux 1 à 7 du Refuge (bit n - 1 = morceau n)
--   bits 7 à 12  : morceaux 1 à 6 du chalet du Lac
--   bits 13 à 20 : styles payants possédés, 2 bits par (chalet, côté) dans l'ordre Refuge.Ext, Refuge.Int, Lake.Ext,
--                  Lake.Int (1er bit : style 2, 2e bit : style 3 ; le style 1 est gratuit, jamais écrit)
--   bits 21 à 28 : style choisi, 2 bits par (chalet, côté), même ordre ; valeur = style - 1 (0..2 ; 3 interdit)
-- Rien d'autre ne se sauvegarde : place, chantier, intérieur, poteaux du sentier se DÉDUISENT de `ac` (et de `gc`
-- pour le poteau du sommet).
-- Achat d'un morceau : dans l'ordre (morceau n après n - 1), chalet débloqué (Refuge : grand chalet achevé ; Lac :
-- Refuge complet), prix de la Config, fonds. Style : chalet assez construit (toit pour l'extérieur, morceau qui ouvre
-- le chalet pour l'intérieur), style possédé (gratuit) ou acheté une fois (prix de la Config), puis choix gratuit.

local AfterChalet = require(script.Parent.Parent.Config.AfterChalet)
local AfterChaletModels = require(script.Parent.Parent.Config.AfterChaletModels)
local EconomyAfterChalet = require(script.Parent.Parent.Config.EconomyAfterChalet)
local MultPrices = require(script.Parent.MultPrices)

export type Side = "Ext" | "Int"
export type Plate = { padId: string, chalet: number, piece: number, price: number }
export type StyleAction = "Select" | "Buy"
export type SanitizeIssue = "type" | "bits" | "orphan" | "style"
export type TrailPostId = "Summit" | "Refuge" | "Lake"

local AfterChaletRules = {}

local ORDER = AfterChalet.Order -- 1 = Refuge, 2 = Lake
local CHALET_COUNT = #ORDER
local PIECE_OFFSET = { 0, 7 }
local MAX_PIECES = { 7, 6 }
local OWNED_BASE = 13
local SELECTED_BASE = 21
local AC_BITS = 29
local AC_LIMIT = 2 ^ AC_BITS
local SIDES: { [string]: number } = table.freeze({ Ext = 1, Int = 2 })
local SIDE_NAMES: { Side } = table.freeze({ "Ext", "Int" } :: { Side })
local POST_CYCLE: { TrailPostId } = table.freeze({ "Summit", "Refuge", "Lake" } :: { TrailPostId })

AfterChaletRules.AcMax = AC_LIMIT - 1
AfterChaletRules.ChaletCount = CHALET_COUNT
AfterChaletRules.Sides = SIDE_NAMES
AfterChaletRules.PostCycle = POST_CYCLE

for c, id in ORDER do
	local models = AfterChaletModels[id]
	local economy = EconomyAfterChalet.Chalets[id]
	assert(models ~= nil and economy ~= nil, `[AfterChaletRules] chalet {id} absent des Config`)
	assert(#models.pieces == #economy.pieces, `[AfterChaletRules] {id} : autant de prix que de morceaux`)
	assert(#models.pieces <= MAX_PIECES[c], `[AfterChaletRules] {id} : {MAX_PIECES[c]} morceaux au plus (bits de ac)`)
	assert(#models.exterior == 3 and #models.interior == 3, `[AfterChaletRules] {id} : 3 styles par côté`)
	assert(models.exterior[1].free and models.interior[1].free, `[AfterChaletRules] {id} : le style 1 est gratuit`)
end

-- ===== Outils =====

local function isInteger(value: unknown, min: number, max: number): boolean
	return typeof(value) == "number" and value == value and value % 1 == 0 and value >= min and value <= max
end

local function bit(ac: number, index: number): boolean
	return math.floor(ac / 2 ^ index) % 2 == 1
end

local function withBit(ac: number, index: number, on: boolean): number
	local has = bit(ac, index)
	if has == on then
		return ac
	end
	return if on then ac + 2 ^ index else ac - 2 ^ index
end

local function field(ac: number, index: number): number
	return math.floor(ac / 2 ^ index) % 4
end

local function withField(ac: number, index: number, value: number): number
	return ac - field(ac, index) * 2 ^ index + value * 2 ^ index
end

local function pairIndex(chalet: number, side: number): number
	return (chalet - 1) * 2 + (side - 1) -- 0..3
end

local function idOf(chalet: number): string
	return ORDER[chalet]
end

-- ===== Chalets et morceaux =====

function AfterChaletRules.ChaletId(chalet: number): string?
	return ORDER[chalet]
end

function AfterChaletRules.IndexOf(id: unknown): number?
	for c, name in ORDER do
		if name == id then
			return c
		end
	end
	return nil
end

function AfterChaletRules.PieceCount(chalet: number): number
	local id = ORDER[chalet]
	return if id then #AfterChaletModels[id].pieces else 0
end

function AfterChaletRules.Has(ac: number, chalet: number, piece: number): boolean
	if not isInteger(piece, 1, AfterChaletRules.PieceCount(chalet)) then
		return false
	end
	return bit(ac, PIECE_OFFSET[chalet] + piece - 1)
end

function AfterChaletRules.WithPiece(ac: number, chalet: number, piece: number): number
	assert(isInteger(piece, 1, AfterChaletRules.PieceCount(chalet)), "[AfterChaletRules] morceau invalide")
	return withBit(ac, PIECE_OFFSET[chalet] + piece - 1, true)
end

-- Exactement les `n` premiers morceaux du chalet (n borné à 0..PieceCount ; Studio, tests). Styles inchangés.
function AfterChaletRules.WithPieces(ac: number, chalet: number, n: number): number
	local count = math.clamp(math.floor(n), 0, AfterChaletRules.PieceCount(chalet))
	local value = ac
	for piece = 1, AfterChaletRules.PieceCount(chalet) do
		value = withBit(value, PIECE_OFFSET[chalet] + piece - 1, piece <= count)
	end
	return value
end

function AfterChaletRules.Count(ac: number, chalet: number): number
	local n = 0
	for piece = 1, AfterChaletRules.PieceCount(chalet) do
		if AfterChaletRules.Has(ac, chalet, piece) then
			n += 1
		end
	end
	return n
end

function AfterChaletRules.IsComplete(ac: number, chalet: number): boolean
	return AfterChaletRules.Count(ac, chalet) == AfterChaletRules.PieceCount(chalet)
end

-- Premier morceau non possédé (ordre d'achat), nil : chalet complet.
function AfterChaletRules.NextPiece(ac: number, chalet: number): number?
	for piece = 1, AfterChaletRules.PieceCount(chalet) do
		if not AfterChaletRules.Has(ac, chalet, piece) then
			return piece
		end
	end
	return nil
end

-- Refuge : grand chalet achevé (`summitComplete`, SummitRules.IsComplete(gc)) ; Lac : Refuge complet.
-- DEC-187 (Q5, 16/12) : échelle allumée (MultPrices.Enabled), le Refuge n'exige plus le chalet fini : il s'ouvre avec son
-- palier, comme le reste (MultPrices.Sellable dans Visible et CheckBuy).
function AfterChaletRules.Unlocked(ac: number, chalet: number, summitComplete: boolean): boolean
	if chalet == 1 then
		return summitComplete or MultPrices.Enabled()
	elseif chalet == 2 then
		return AfterChaletRules.IsComplete(ac, 1)
	end
	return false
end

-- DEC-172 / DEC-173 (lot 3) : drapeau allumé, prix de l'échelle (« AC:<chalet>#<morceau> ») s'il existe. Les styles
-- (StylePrice) restent hors échelle.
function AfterChaletRules.Price(chalet: number, piece: number): number?
	local id = ORDER[chalet]
	local price = if id then EconomyAfterChalet.Chalets[id].pieces[piece] else nil
	if price == nil then
		return nil
	end
	return MultPrices.PriceOr(`AC:{id}#{piece}`, price)
end

-- ===== Plaques (« Refuge_<n> », « Lake_<n> », achetées par la Remote PadBuy) =====

function AfterChaletRules.PadId(chalet: number, piece: number): string
	return `{idOf(chalet)}_{piece}`
end

function AfterChaletRules.ParsePadId(padId: unknown): (number?, number?)
	if typeof(padId) ~= "string" then
		return nil, nil
	end
	local name, digits = string.match(padId, "^(%a+)_(%d)$")
	local chalet = if name then AfterChaletRules.IndexOf(name) else nil
	local piece = if digits then tonumber(digits) else nil
	if chalet == nil or piece == nil or not isInteger(piece, 1, AfterChaletRules.PieceCount(chalet)) then
		return nil, nil
	end
	return chalet, piece
end

function AfterChaletRules.IsPadId(padId: unknown): boolean
	return (AfterChaletRules.ParsePadId(padId)) ~= nil
end

-- Plaques visibles : le prochain morceau de chaque chalet débloqué.
-- `openTier` : test PS5 du 14/12 (option A cachée) : clé de l'échelle d'un palier fermé ni montrée ni vendue (MultPrices.Sellable ; nil : aucun filtre).
function AfterChaletRules.Visible(ac: number, summitComplete: boolean, openTier: number?): { Plate }
	local plates: { Plate } = {}
	for chalet = 1, CHALET_COUNT do
		local piece = AfterChaletRules.NextPiece(ac, chalet)
		if
			piece
			and AfterChaletRules.Unlocked(ac, chalet, summitComplete)
			and MultPrices.Sellable(`AC:{ORDER[chalet]}#{piece}`, openTier)
		then
			table.insert(plates, {
				padId = AfterChaletRules.PadId(chalet, piece),
				chalet = chalet,
				piece = piece,
				price = AfterChaletRules.Price(chalet, piece) :: number,
			})
		end
	end
	return plates
end

-- Contrôle d'achat d'un morceau : (ok, refus, prix). Refus : "Invalid" | "Locked" | "Owned" | "Funds".
function AfterChaletRules.CheckBuy(
	ac: number,
	chaletArg: unknown,
	pieceArg: unknown,
	summitComplete: boolean,
	cents: number,
	openTier: number? -- test PS5 du 14/12 (option A cachée) : clé de l'échelle d'un palier fermé ni montrée ni vendue (MultPrices.Sellable ; nil : aucun filtre)
): (boolean, string?, number?)
	if not isInteger(chaletArg, 1, CHALET_COUNT) then
		return false, "Invalid", nil
	end
	local chalet = chaletArg :: number
	if not isInteger(pieceArg, 1, AfterChaletRules.PieceCount(chalet)) then
		return false, "Invalid", nil
	end
	local piece = pieceArg :: number
	if not MultPrices.Sellable(`AC:{ORDER[chalet]}#{piece}`, openTier) then
		return false, "Locked", nil
	end
	local price = AfterChaletRules.Price(chalet, piece) :: number
	if AfterChaletRules.Has(ac, chalet, piece) then
		return false, "Owned", price
	end
	if not AfterChaletRules.Unlocked(ac, chalet, summitComplete) or AfterChaletRules.NextPiece(ac, chalet) ~= piece then
		return false, "Locked", price
	end
	if typeof(cents) ~= "number" or cents < price then
		return false, "Funds", price
	end
	return true, nil, price
end

-- ===== Styles =====

function AfterChaletRules.SideIndex(side: unknown): number?
	return if typeof(side) == "string" then SIDES[side] else nil
end

function AfterChaletRules.OwnsStyle(ac: number, chalet: number, side: number, style: number): boolean
	if style == 1 then
		return true
	end
	if not isInteger(style, 2, 3) then
		return false
	end
	return bit(ac, OWNED_BASE + pairIndex(chalet, side) * 2 + (style - 2))
end

function AfterChaletRules.WithStyleOwned(ac: number, chalet: number, side: number, style: number): number
	if style == 1 then
		return ac
	end
	assert(isInteger(style, 2, 3), "[AfterChaletRules] style invalide")
	return withBit(ac, OWNED_BASE + pairIndex(chalet, side) * 2 + (style - 2), true)
end

-- Style choisi (1..3) ; une valeur codée 3 (interdite) se lit 1.
function AfterChaletRules.Selected(ac: number, chalet: number, side: number): number
	local value = field(ac, SELECTED_BASE + pairIndex(chalet, side) * 2)
	return if value <= 2 then value + 1 else 1
end

function AfterChaletRules.WithSelected(ac: number, chalet: number, side: number, style: number): number
	assert(isInteger(style, 1, 3), "[AfterChaletRules] style invalide")
	return withField(ac, SELECTED_BASE + pairIndex(chalet, side) * 2, style - 1)
end

function AfterChaletRules.StylePrice(chalet: number, side: number, style: number): number?
	local id = ORDER[chalet]
	if id == nil then
		return nil
	end
	local list = if side == 1 then EconomyAfterChalet.Chalets[id].exterior else EconomyAfterChalet.Chalets[id].interior
	return list[style]
end

-- Morceau à posséder pour choisir un style de ce côté (Config/AfterChalet : exteriorPiece, interiorPiece).
function AfterChaletRules.StylePiece(chalet: number, side: number): number
	local site = AfterChalet.Sites[idOf(chalet)]
	return if side == 1 then site.exteriorPiece else site.interiorPiece
end

-- Contrôle d'un choix de style : (ok, refus, action, prix). Style possédé (ou gratuit) : "Select", prix 0 ; sinon
-- "Buy" au prix de la Config. Refus : "Invalid" | "Locked" (chalet pas assez construit) | "Owned" (déjà choisi) |
-- "Funds".
function AfterChaletRules.CheckStyle(
	ac: number,
	chaletArg: unknown,
	sideArg: unknown,
	styleArg: unknown,
	cents: number
): (boolean, string?, StyleAction?, number?)
	if not isInteger(chaletArg, 1, CHALET_COUNT) then
		return false, "Invalid", nil, nil
	end
	local chalet = chaletArg :: number
	local side = AfterChaletRules.SideIndex(sideArg)
	if side == nil or not isInteger(styleArg, 1, 3) then
		return false, "Invalid", nil, nil
	end
	local style = styleArg :: number
	if not AfterChaletRules.Has(ac, chalet, AfterChaletRules.StylePiece(chalet, side)) then
		return false, "Locked", nil, nil
	end
	if AfterChaletRules.Selected(ac, chalet, side) == style then
		return false, "Owned", "Select", 0
	end
	if AfterChaletRules.OwnsStyle(ac, chalet, side, style) then
		return true, nil, "Select", 0
	end
	local price = AfterChaletRules.StylePrice(chalet, side, style) :: number
	if typeof(cents) ~= "number" or cents < price then
		return false, "Funds", "Buy", price
	end
	return true, nil, "Buy", price
end

-- Style extérieur / intérieur choisi (contrat de l'Art).
function AfterChaletRules.ExteriorOf(ac: number, chalet: number): AfterChaletModels.ExteriorStyle
	return AfterChaletModels[idOf(chalet)].exterior[AfterChaletRules.Selected(ac, chalet, 1)]
end

function AfterChaletRules.InteriorOf(ac: number, chalet: number): AfterChaletModels.InteriorStyle
	return AfterChaletModels[idOf(chalet)].interior[AfterChaletRules.Selected(ac, chalet, 2)]
end

-- ===== Palette et recolorations (noms des MeshParts de l'Art : <Modèle>[_<Pièce>]_<Clé>) =====

-- 1re règle dont `match` est trouvé dans `name .. "_"` (recherche simple), nil : aucune.
function AfterChaletRules.PaletteRule(
	name: string,
	rules: { AfterChaletModels.PaletteRule }
): AfterChaletModels.PaletteRule?
	local probe = name .. "_"
	for _, rule in rules do
		if string.find(probe, rule.match, 1, true) ~= nil then
			return rule
		end
	end
	return nil
end

-- Clé de couleur d'une MeshPart : le dernier segment de son nom (« MET_KitIn_Sofa_Plaid_LeatherTan » -> LeatherTan).
function AfterChaletRules.KeyOf(name: string): string
	return string.match(name, "([%w]+)$") or name
end

-- ===== Chantier, intérieur, morceaux posés =====

-- Échafaudages et tas : dès le morceau 1, retirés à l'achat du morceau `removeAtPiece` (3 pour les deux chalets).
function AfterChaletRules.SiteVisible(ac: number, chalet: number): boolean
	local models = AfterChaletModels[idOf(chalet)]
	return AfterChaletRules.Count(ac, chalet) > 0 and not AfterChaletRules.Has(ac, chalet, models.removeAtPiece)
end

function AfterChaletRules.InteriorVisible(ac: number, chalet: number): boolean
	return AfterChaletRules.Has(ac, chalet, AfterChalet.Sites[idOf(chalet)].interiorPiece)
end

-- Vrai si le morceau est un modèle posé au CFrame du chalet (pas le poteau du sentier, posé à un repère).
function AfterChaletRules.IsChaletPiece(chalet: number, piece: number): boolean
	local models = AfterChaletModels[idOf(chalet)]
	return models.pieces[piece] ~= nil and models.pieces[piece] ~= models.trailPost
end

-- Morceau posé avec le style extérieur choisi (« Maison de verre » cache le toit du lac).
function AfterChaletRules.PieceShown(ac: number, chalet: number, piece: number): boolean
	if not AfterChaletRules.Has(ac, chalet, piece) or not AfterChaletRules.IsChaletPiece(chalet, piece) then
		return false
	end
	local name = AfterChaletModels[idOf(chalet)].pieces[piece]
	for _, hidden in AfterChaletRules.ExteriorOf(ac, chalet).hidePieces do
		if hidden == name then
			return false
		end
	end
	return true
end

-- Hauteur (studs) dont un morceau est soulevé par le style extérieur (toit du Grand lodge : 9,6).
function AfterChaletRules.LiftOf(ac: number, chalet: number, piece: number): number
	local style = AfterChaletRules.ExteriorOf(ac, chalet)
	local name = AfterChaletModels[idOf(chalet)].pieces[piece]
	return if style.liftModel == name then style.roofLift else 0
end

-- ===== Sentier rapide =====

-- Poteaux posés, dans l'ordre du cycle Summit -> Refuge -> Lake. Le morceau du poteau du Refuge pose aussi celui du
-- sommet (près du grand chalet) ; le morceau 6 du Lac pose le 3e.
function AfterChaletRules.Posts(ac: number): { TrailPostId }
	local posts: { TrailPostId } = {}
	local refuge = AfterChalet.Sites.Refuge.trailPostPiece
	local lake = AfterChalet.Sites.Lake.trailPostPiece
	if AfterChaletRules.Has(ac, 1, refuge) then
		table.insert(posts, "Summit")
		table.insert(posts, "Refuge")
		if AfterChaletRules.Has(ac, 2, lake) then
			table.insert(posts, "Lake")
		end
	end
	return posts
end

-- Poteau d'arrivée depuis `from` : le suivant dans le cycle parmi les poteaux posés (nil : aucun autre).
function AfterChaletRules.Destination(from: TrailPostId, posts: { TrailPostId }): TrailPostId?
	local present: { [string]: boolean } = {}
	for _, post in posts do
		present[post] = true
	end
	if not present[from] then
		return nil
	end
	local start = table.find(POST_CYCLE, from) :: number
	for step = 1, #POST_CYCLE - 1 do
		local candidate = POST_CYCLE[(start - 1 + step) % #POST_CYCLE + 1]
		if present[candidate] then
			return candidate
		end
	end
	return nil
end

-- ===== Hors ligne =====

-- Secondes ajoutées au plafond d'absence : OfflineExtraSeconds par chalet dont le morceau d'ouverture est posé.
function AfterChaletRules.OfflineExtraSeconds(ac: number): number
	local total = 0
	for chalet = 1, CHALET_COUNT do
		local piece = EconomyAfterChalet.Chalets[idOf(chalet)].offlineExtraPiece
		if piece > 0 and AfterChaletRules.Has(ac, chalet, piece) then
			total += EconomyAfterChalet.OfflineExtraSeconds
		end
	end
	return total
end

-- ===== Assainissement au chargement =====

-- (ac assaini, problèmes). `raw` nil (profil sans le champ) : 0 sans problème. Non entier / négatif / non fini :
-- "type" -> 0. Bits au-delà de 2^29 : "bits", écartés. Morceau sans le précédent : "orphan", GARDÉ (jamais de
-- remboursement, comme `gc` et `vn`). Style choisi non possédé ou codé 3 : "style", remis au style 1 (gratuit).
function AfterChaletRules.Sanitize(raw: unknown): (number, { SanitizeIssue })
	local issues: { SanitizeIssue } = {}
	if raw == nil then
		return 0, issues
	end
	if not isInteger(raw, 0, 2 ^ 53 - 1) then
		table.insert(issues, "type")
		return 0, issues
	end
	local value = raw :: number
	if value >= AC_LIMIT then
		value = value % AC_LIMIT
		table.insert(issues, "bits")
	end
	local orphan = false
	for chalet = 1, CHALET_COUNT do
		local seenGap = false
		for piece = 1, AfterChaletRules.PieceCount(chalet) do
			local has = AfterChaletRules.Has(value, chalet, piece)
			if has and seenGap then
				orphan = true
			end
			if not has then
				seenGap = true
			end
		end
	end
	if orphan then
		table.insert(issues, "orphan")
	end
	local styleFixed = false
	for chalet = 1, CHALET_COUNT do
		for side = 1, 2 do
			local raw2 = field(value, SELECTED_BASE + pairIndex(chalet, side) * 2)
			local style = raw2 + 1
			if raw2 > 2 or not AfterChaletRules.OwnsStyle(value, chalet, side, style) then
				value = withField(value, SELECTED_BASE + pairIndex(chalet, side) * 2, 0)
				styleFixed = true
			end
		end
	end
	if styleFixed then
		table.insert(issues, "style")
	end
	return value, issues
end

return table.freeze(AfterChaletRules)
