--!strict
-- RenownTier : palier de renommée d'un profil, déduit des OUVREURS acquis (jamais du temps), et facteur de recette de la courbe B (renommée × quartiers × affluence × après-chalet). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance) : lit le profil (PlayerData, `any` pour éviter un cycle de types) et les Config.
-- Relecture QA m4 : le palier est RECALCULÉ au chargement et après chaque achat ; la valeur sauvegardée (rn.tier) ne
-- sert qu'à l'affichage. Paliers consécutifs : un ouvreur n'ouvre son palier que si les paliers d'avant sont ouverts.
-- Ouvreurs (Config/EconomyRenown.Tiers[*].opener) :
--   "CARNET"           fin du Réveil (onboarding.phase = "FreeBuild") ;
--   "UP:Genre/Ligne#n" n pastilles sur la ligne du PREMIER objet de ce genre (plus petit identifiant ; ex. sections du
--                      télésiège d'Émile, comme StoryFacts et le portillon du sommet) ;
--   "V1:Plaque"        plaque de la V1 possédée (V1Save) ; "GC:Bloc" bloc du grand chalet (SummitRules) ;
--   "AC:n"             achat n° n de la liste v3 de l'après-chalet : seuls les morceaux de chalet (genres Chalet2 et
--                      Chalet3) sont branchés : k-ième morceau du genre = morceau k du chalet 1 (Refuge) ou 2 (Lac),
--                      AfterChaletRules. Un autre genre (Revenue, Style, Exception…) n'existe pas encore en jeu : faux.
-- Quartiers de renommée (DEC-098 option A, docs/design/MODELES_STATION.md §8.1) : Tiers[p].affluence est la renommée
-- SEULE (déjà divisée par 1 + Tiers[p].quarterVisitorsPct / 100 aux paliers 6 à 10, Q de PARTAGE : 12 puis 25,
-- ARCHE-R, DEC-144). DEC-143 / DEC-144 (NOUVEAU_DEBUT_ECONOMIE §11.5) : les quartiers s'ouvrent par l'ARCHE ; Q =
-- somme des Quarters.visitorsPct dont archLevel <= niveau de l'arche (ArchLevel : pastilles des lignes du panneau
-- d'accueil, Welcome1 à Welcome10 comprises ; aucun champ de sauvegarde). Le facteur (1 + Q / 100) multiplie TOUTE
-- recette client et R_ref (garde earnRate, EconomyRules.RenownReferenceCents, qui lit ce facteur). Jamais sur le taux
-- d'arrivée. FactorFor sans Q (repli, tests (a)) : Q de partage du palier = argent exact de la courbe B.
-- Tant que EconomyRenown.Enabled = false, aucun service ne lit ce module pour l'économie (profil v17 : Compute n'est
-- appelé que pour un profil v18 ; le MET_Debug « RenownDryRun » l'appelle en lecture seule).

local AfterChaletRules = require(script.Parent.AfterChaletRules)
local EconomyRenown = require(script.Parent.Parent.Config.EconomyRenown)
local Limits = require(script.Parent.Parent.Config.Limits)
local Renown = require(script.Parent.Parent.Types.Renown)
local RenownRules = require(script.Parent.RenownRules)
local SummitRules = require(script.Parent.SummitRules)
local UpgradeRules = require(script.Parent.UpgradeRules)
local V1Save = require(script.Parent.V1Save)

type TierInfo = Renown.TierInfo

local RenownTier = {}

-- Genre de l'arche (panneau d'accueil, Upgrades.WelcomeSign).
local ARCH_KIND = "WelcomeSign"

-- Achats de la liste v3 de genre Chalet2 / Chalet3 : n° -> { chalet, morceau } (k-ième du genre = morceau k).
local CHALET_OF_KIND: { [string]: number } = { Chalet2 = 1, Chalet3 = 2 }
local AFTER_CHALET_PIECE: { [number]: { chalet: number, piece: number } } = {}
do
	local seen: { [string]: number } = {}
	for _, item in EconomyRenown.AfterChalet do
		local chalet = CHALET_OF_KIND[item.kind]
		if chalet then
			seen[item.kind] = (seen[item.kind] or 0) + 1
			AFTER_CHALET_PIECE[item.n] = { chalet = chalet, piece = seen[item.kind] }
		end
	end
end
RenownTier.AfterChaletPiece = AFTER_CHALET_PIECE

local function count(value: unknown): number
	return if typeof(value) == "number"
			and value == value
			and value >= 0
			and value < math.huge
		then math.floor(value)
		else 0
end

-- Pastilles de la ligne `line` du premier objet (plus petit identifiant) du genre `kind`.
local function firstObjectSteps(data: any, kind: string, line: string): number
	local best: number? = nil
	for _, list in { data.station.buildings, data.station.lifts } :: { { any } } do
		for _, object in list do
			if object.kind == kind and (best == nil or object.id < best) then
				best = object.id
			end
		end
	end
	if best == nil then
		return 0
	end
	local lines = data.upgrades[UpgradeRules.KeyFor(best)]
	return if lines then count(lines[line]) else 0
end

-- L'ouvreur `opener` est-il acquis par ce profil ?
function RenownTier.OwnsOpener(data: any, opener: string?): boolean
	if opener == nil then
		return true
	end
	if opener == "CARNET" then
		return data.onboarding ~= nil and data.onboarding.phase == "FreeBuild"
	end
	local prefix, rest = string.match(opener, "^(%u+):(.+)$")
	if prefix == "UP" and rest then
		local kind, line, steps = string.match(rest, "^([%w]+)/([%w]+)#(%d+)$")
		return kind ~= nil and firstObjectSteps(data, kind, line :: string) >= (tonumber(steps) :: number)
	elseif prefix == "V1" and rest then
		return V1Save.HasPlate(count(data.v1), rest :: any)
	elseif prefix == "GC" and rest then
		return SummitRules.HasId(count(data.gc), rest)
	elseif prefix == "AC" and rest then
		local entry = AFTER_CHALET_PIECE[tonumber(rest) or -1]
		return entry ~= nil and AfterChaletRules.Has(count(data.ac), entry.chalet, entry.piece)
	end
	return false
end

-- Palier : dernier palier d'une suite CONSÉCUTIVE d'ouvreurs acquis (0 au départ).
function RenownTier.TierOf(data: any): number
	local tier = 0
	for index, spec in EconomyRenown.Tiers do
		if index == 1 then
			continue
		end
		if not RenownTier.OwnsOpener(data, spec.opener) then
			break
		end
		tier = spec.id
	end
	return tier
end

-- Points d'affluence et + % de recette des achats de l'après-chalet possédés (morceaux de chalet seulement aujourd'hui).
local function afterChaletEffects(data: any): (number, number)
	local points, pct = 0, 0
	local ac = count(data.ac)
	for _, item in EconomyRenown.AfterChalet do
		local entry = AFTER_CHALET_PIECE[item.n]
		if entry and AfterChaletRules.Has(ac, entry.chalet, entry.piece) then
			points += item.affluencePoints
			pct += item.affluencePct
		end
	end
	return points, pct
end

-- Lignes de l'arche (Config/EconomyProgression.Upgrades.WelcomeSign.lines : Ads, Transport, Partners) : seules elles
-- comptent ; la ligne d'apparence « Look » (LookRules.Line), rangée sous la même clé, n'entre pas dans le niveau.
local ARCH_LINES: { [string]: boolean } = (function()
	local out: { [string]: boolean } = {}
	local target = UpgradeRules.Target(ARCH_KIND)
	for _, line in if target then target.lines else {} do
		out[line.id] = true
	end
	return table.freeze(out)
end)()

local function archSteps(lines: unknown): number
	if typeof(lines) ~= "table" then
		return 0
	end
	local total = 0
	for line, steps in lines :: { [any]: unknown } do
		if ARCH_LINES[line] then
			total += count(steps)
		end
	end
	return total
end

-- Niveau de l'arche (DEC-143) : pastilles achetées sur les lignes de l'arche (ARCH_LINES), Welcome1 à Welcome10
-- comprises. 0 sans panneau.
-- DEC-162 (2026-12-12, correctif) : en jeu, le panneau d'accueil est une INSTALLATION FIXE (UpgradeRules.FixtureIds :
-- PadService et UpgradeService rangent ses pastilles sous la clé « WelcomeSign », CounterService pose le modèle), pas un
-- bâtiment de station.buildings : la lecture par bâtiment seule rendait toujours 0. Lu d'abord sous la clé de
-- l'installation fixe ; repli (max) : premier bâtiment de genre WelcomeSign (plus petit identifiant).
function RenownTier.ArchLevel(data: any): number
	if typeof(data) ~= "table" or typeof(data.upgrades) ~= "table" then
		return 0
	end
	local fixtureId = UpgradeRules.FixtureIds[ARCH_KIND]
	local fixture = if fixtureId then archSteps(data.upgrades[UpgradeRules.KeyFor(fixtureId)]) else 0
	local best: number? = nil
	local station = data.station
	local buildings = if typeof(station) == "table" then station.buildings else nil
	for _, object in if typeof(buildings) == "table" then buildings else {} do
		if
			typeof(object) == "table"
			and object.kind == ARCH_KIND
			and typeof(object.id) == "number"
			and (best == nil or object.id < best)
		then
			best = object.id
		end
	end
	local building = if best ~= nil then archSteps(data.upgrades[UpgradeRules.KeyFor(best)]) else 0
	return math.max(fixture, building)
end

-- Q : % de visiteurs des quartiers ouverts par l'arche au niveau `archLevel` (somme des Quarters.visitorsPct dont
-- archLevel <= niveau ; 0 si invalide).
function RenownTier.QuarterPct(archLevel: number): number
	if typeof(archLevel) ~= "number" or archLevel ~= archLevel then
		return 0
	end
	local sum = 0
	for _, quarter in EconomyRenown.Quarters do
		if quarter.archLevel <= archLevel then
			sum += quarter.visitorsPct
		end
	end
	return sum
end

-- Dernier quartier sorti (numéro 6 à 10, Quarters.tier) au niveau d'arche `archLevel` ; 0 si aucun. Les quartiers
-- sortent dans l'ordre de la liste (niveaux croissants) : le premier fermé arrête la suite.
function RenownTier.QuarterShown(archLevel: number): number
	local shown = 0
	if typeof(archLevel) ~= "number" or archLevel ~= archLevel then
		return 0
	end
	for _, quarter in EconomyRenown.Quarters do
		if quarter.archLevel > archLevel then
			break
		end
		shown = quarter.tier
	end
	return shown
end

-- Q de PARTAGE du palier `tier` (ARCHE-R : % par lequel sa renommée est divisée ; 0 si absent ou invalide). Ce n'est
-- PAS le facteur des visiteurs (QuarterPct, par l'arche) : seulement le repli de FactorFor.
function RenownTier.SharePct(tier: number): number
	local spec = EconomyRenown.Tiers[tier + 1]
	local q = if spec then spec.quarterVisitorsPct else nil
	return if typeof(q) == "number" and q == q and q > 0 and q < math.huge then q else 0
end

-- Facteur de recette client d'un palier (pur, testé palier par palier) : renommée × (1 + Q / 100) × (1 + points) ×
-- (1 + afterChaletPct / 100). `quarterPct` : Q des quartiers ouverts par l'arche (QuarterPct) ; nil = repli sur le Q
-- de partage du palier (argent exact de la courbe B). Renvoie aussi la renommée seule et le Q utilisé.
function RenownTier.FactorFor(
	tier: number,
	points: number,
	afterChaletPct: number,
	quarterPct: number?
): (number, number, number)
	local spec = EconomyRenown.Tiers[tier + 1] or EconomyRenown.Tiers[1]
	local renown = spec.affluence
	local q = if quarterPct ~= nil
			and quarterPct == quarterPct
			and quarterPct >= 0
			and quarterPct < math.huge
		then quarterPct
		else RenownTier.SharePct(spec.id)
	return renown * (1 + q / 100) * (1 + points) * (1 + afterChaletPct / 100), renown, q
end

-- Palier, renommée, quartiers, affluence, après-chalet et facteur total de recette du profil (v18 : `rn` présent ;
-- sinon le palier est calculé mais les niveaux sans fin valent 0).
function RenownTier.Compute(data: any): TierInfo
	local tier = RenownTier.TierOf(data)
	local endless = if data.rn then data.rn.endless else {}
	local acPoints, acPct = afterChaletEffects(data)
	local points = RenownRules.EndlessPoints(endless) + acPoints
	local archLevel = RenownTier.ArchLevel(data)
	local factor, renown, quarterPct = RenownTier.FactorFor(tier, points, acPct, RenownTier.QuarterPct(archLevel))
	return {
		tier = tier,
		archLevel = archLevel,
		renown = renown,
		quarterPct = quarterPct,
		points = points,
		afterChaletPct = acPct,
		factor = factor,
	}
end

-- Facteur de recette client d'un profil : 1 pour un profil v17 (aucun changement), Compute(data).factor en v18.
function RenownTier.RevenueFactor(data: any): number
	if data.rn == nil then
		return 1
	end
	return RenownTier.Compute(data).factor
end

-- Plafond de la référence hors ligne (centimes / min) d'un profil : garde-fou actuel en v17, plafond du palier en v18
-- (MA6 : OfflineRules, OfflineService, SummitService.VipPayout).
function RenownTier.OfflineRefCap(data: any): number
	if data.rn == nil then
		return Limits.MaxOfflineRefCents
	end
	return RenownRules.OfflineRefCap(RenownTier.TierOf(data))
end

return table.freeze(RenownTier)
