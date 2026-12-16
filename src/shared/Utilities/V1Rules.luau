--!strict
-- V1Rules : règles PURES des bâtiments par étapes de la V1 (DEC-060, DEC-066 ; lot V1-2 : école de ski) : identifiants de plaque, étapes possédées, site retenu, déblocage, plaques visibles, contrôle d'achat, environnement de l'école, échafaudages. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/V1School.spec. Appliqué par Services/V1Service (serveur, autorité).
-- Sauvegarde : entier `v1` (Utilities/V1Save, Types/V1). Valeurs : Config/EconomyAlpha.V1. Aspect : Config/V1Look.
--
-- Règles (CONTENU_V1 §3 « Règles communes », §3.2, §3.9) :
-- - une plaque par étape ; à la 1re étape, une plaque par site (le joueur choisit) ; ensuite une seule, sur le site
--   retenu (bit de site écrit avec la 1re étape) ;
-- - déblocage : n-ième client accueilli (UnlockSkiers, stats.skiersWelcomed, jamais perdu) ET condition `Needs`
--   ("Chairlift", "SchoolOpen", "HotelOpen", "SchoolL2Done" ; lot V1-G : "GuideFlakes<n>", meilleur niveau du Guide
--   des Neiges >= n, lu dans ctx.guideBest) ; avant : plaque GRISE (Locked + condition), montrée
--   dès previewShare × UnlockSkiers clients (Config/V1Look), achat refusé "Locked" sans débit ;
-- - ordre des refus de CheckBuy : "Invalid" (identifiant, bâtiment sans aspect, site hors liste, autre site qu'au
--   départ), "Owned", "Locked" (étape précédente manquante, clients, condition), "Funds" ;
-- - aucune démolition, aucun remboursement ; une plaque achetée sans l'étape précédente (sauvegarde éditée) est
--   gardée (V1Save) et n'ouvre rien de plus que ses étapes contiguës (StepsOwned compte depuis l'étape 1) ;
-- - lot V1-6 (agrandissements, CONTENU_V1 §3.6) : SchoolL2 et HotelL2 s'achètent TOUJOURS sur le site déjà retenu du
--   bâtiment de base (jamais de choix de site, plaque seulement quand le bâtiment de base est commencé), et seulement
--   quand le bâtiment de base est FINI ; leur décor est une annexe posée à côté du bâtiment (AnnexSite).

local Config = script.Parent.Parent.Config
local EconomyAlpha = require(Config.EconomyAlpha)
local MultPrices = require(script.Parent.MultPrices)
local V1 = require(script.Parent.Parent.Types.V1)
local SnowGuideRules = require(script.Parent.SnowGuideRules)
local V1Save = require(script.Parent.V1Save)

type V1Building = V1.V1Building
type V1PlateId = V1.V1PlateId
type V1Context = V1.V1Context
type V1VisiblePlate = V1.V1VisiblePlate
type SchoolEnv = V1.SchoolEnv
type HotelEnv = V1.HotelEnv
type AltBarEnv = V1.AltBarEnv
type V1BuildingConfig = EconomyAlpha.V1BuildingConfig
type V1StepConfig = EconomyAlpha.V1StepConfig

-- Description minimale de l'aspect d'un bâtiment (Config/V1Look) : injectée pour garder ce module testable.
-- `offered` (lot 11 du nouveau début) : rangs des sites proposés à un 1er achat ; nil = tous (1..sites). Un site déjà
-- retenu (étape 1 achetée) reste valable même s'il n'est plus proposé.
export type LookInfo = { sites: number, previewShare: number, offered: { number }? }

local PREFIX = "V1_"
local LETTERS = { "A", "B", "C" }
local SITE_OF_LETTER: { [string]: number } = { A = 1, B = 2, C = 3 }
local BUILDINGS: { V1Building } = { "School", "AltBar", "Treehouse", "Hotel", "SchoolL2", "HotelL2" }

local V1Rules = {}

V1Rules.PadPrefix = PREFIX
V1Rules.Buildings = table.freeze(table.clone(BUILDINGS))

-- ===== Identifiants =====

function V1Rules.IsPadId(padId: unknown): boolean
	return typeof(padId) == "string" and string.sub(padId, 1, #PREFIX) == PREFIX
end

function V1Rules.PadId(plate: V1PlateId, site: number): string
	return `{PREFIX}{plate}_{LETTERS[site] or "A"}`
end

-- (plaque, site) d'un identifiant « V1_<plaque>_<A|B|C> » ; nil, nil s'il est mal formé ou inconnu.
function V1Rules.ParsePadId(padId: unknown): (V1PlateId?, number?)
	if typeof(padId) ~= "string" or #padId > 40 then
		return nil, nil
	end
	local plate, letter = string.match(padId, "^V1_([%w_]+)_([ABC])$")
	if plate == nil or letter == nil or V1.PlateBuilding[plate] == nil then
		return nil, nil
	end
	return plate :: V1PlateId, SITE_OF_LETTER[letter]
end

-- ===== Lecture de `v1` =====

function V1Rules.Config(building: string): V1BuildingConfig?
	return (EconomyAlpha.V1 :: any)[building]
end

function V1Rules.BuildingOf(plate: string): V1Building?
	return V1.PlateBuilding[plate]
end

function V1Rules.StepOf(plate: string): number?
	return V1.PlateStep[plate]
end

-- Fiche économique d'une plaque (prix, élèves…).
function V1Rules.StepConfig(plate: string): V1StepConfig?
	local building = V1.PlateBuilding[plate]
	local step = V1.PlateStep[plate]
	local config = if building then V1Rules.Config(building) else nil
	return if config and step then config.Steps[step] else nil
end

-- DEC-172 / DEC-173 (lot 3) : prix d'achat d'une plaque (« V1:<plaque> » de l'échelle drapeau allumé, sinon la Config) ;
-- nil si la plaque est inconnue.
function V1Rules.PlatePrice(plate: string): number?
	local stepConfig = V1Rules.StepConfig(plate)
	return if stepConfig then MultPrices.PriceOr(`V1:{plate}`, stepConfig.Price) else nil
end

function V1Rules.HasPlate(v1: number, plate: V1PlateId): boolean
	return V1Save.HasPlate(v1, plate)
end

-- Étapes possédées D'AFFILÉE depuis la 1re (0 = rien).
function V1Rules.StepsOwned(v1: number, building: string): number
	local config = V1Rules.Config(building)
	if config == nil then
		return 0
	end
	local count = 0
	for _, step in config.Steps do
		if not V1Save.HasPlate(v1, step.Plate :: V1PlateId) then
			break
		end
		count += 1
	end
	return count
end

function V1Rules.IsDone(v1: number, building: string): boolean
	local config = V1Rules.Config(building)
	return config ~= nil and V1Rules.StepsOwned(v1, building) == #config.Steps
end

-- Bâtiment qui porte le choix de site (niv. 2 : celui du niv. 1).
local function siteHolder(building: string): string
	if building == "SchoolL2" then
		return "School"
	elseif building == "HotelL2" then
		return "Hotel"
	end
	return building
end

-- Lot V1-6 : bâtiment de base d'un agrandissement (nil pour un bâtiment ordinaire).
local function baseBuilding(building: string): string?
	if building == "SchoolL2" then
		return "School"
	elseif building == "HotelL2" then
		return "Hotel"
	end
	return nil
end

function V1Rules.BaseBuilding(building: string): string?
	return baseBuilding(building)
end

-- Site retenu (1 = A, 2 = B, 3 = C).
function V1Rules.SiteOf(v1: number, building: string): number
	local state = V1Save.Decode(v1)
	local holder = siteHolder(building)
	if holder == "School" then
		return if state.schoolSiteB then 2 else 1
	elseif holder == "Hotel" then
		return if state.hotelSiteB then 2 else 1
	elseif holder == "AltBar" then
		return state.barSite + 1
	elseif holder == "Treehouse" then
		return state.treehouseSite + 1
	end
	return 1
end

-- `v1` avec le site du bâtiment (site hors format : valeur inchangée).
function V1Rules.WithSite(v1: number, building: string, site: number): number
	local state = V1Save.Decode(v1)
	local holder = siteHolder(building)
	if holder == "School" and (site == 1 or site == 2) then
		state.schoolSiteB = site == 2
	elseif holder == "Hotel" and (site == 1 or site == 2) then
		state.hotelSiteB = site == 2
	elseif holder == "AltBar" and (site == 1 or site == 2 or site == 3) then
		state.barSite = site - 1
	elseif holder == "Treehouse" and (site == 1 or site == 2 or site == 3) then
		state.treehouseSite = site - 1
	else
		return v1
	end
	return V1Save.Encode(state)
end

function V1Rules.WithPlate(v1: number, plate: V1PlateId): number
	return V1Save.WithPlate(v1, plate)
end

-- Plaque retirée (retour arrière d'un achat dont le débit a échoué ; jamais une plaque payée).
function V1Rules.WithoutPlate(v1: number, plate: V1PlateId): number
	if not V1Save.HasPlate(v1, plate) then
		return v1
	end
	local index = table.find(V1.Plates, plate)
	if index == nil then
		return v1
	end
	local state = V1Save.Decode(v1)
	state.plates -= 2 ^ (index - 1)
	return V1Save.Encode(state)
end

-- ===== Déblocage =====

local function needMet(need: string?, v1: number, ctx: V1Context): boolean
	if need == nil then
		return true
	elseif need == "Chairlift" then
		return ctx.chairlift == true
	elseif need == "SchoolOpen" then
		return V1Rules.IsDone(v1, "School")
	elseif need == "HotelOpen" then
		return V1Rules.IsDone(v1, "Hotel")
	elseif need == "SchoolL2Done" then
		return V1Rules.IsDone(v1, "SchoolL2")
	end
	-- Lot V1-G : "GuideFlakes<n>" = meilleur niveau du Guide des Neiges >= n (hôtel : 3 flocons, DEC-067 point 2).
	-- DEC-187 (Q4, 16/12) : échelle allumée (MultPrices.Enabled), l'hôtel s'ouvre au nombre de clients seulement ; les
	-- flocons du Guide restent une récompense, plus une clé.
	local flakes = SnowGuideRules.FlakesNeed(need)
	if flakes ~= nil and MultPrices.Enabled() then
		return true
	end
	if flakes ~= nil then
		local best = ctx.guideBest
		return typeof(best) == "number" and best == best and best >= flakes
	end
	return false -- condition inconnue : jamais ouverte
end

local function welcomed(ctx: V1Context): number
	local value = ctx.skiersWelcomed
	return if typeof(value) == "number" and value == value then value else 0
end

-- Condition manquante ("" : bâtiment débloqué) : "Clients<n>" d'abord, puis "Needs<condition>".
function V1Rules.Condition(v1: number, building: string, ctx: V1Context): string
	local config = V1Rules.Config(building)
	if config == nil then
		return "Needs"
	end
	if welcomed(ctx) < config.UnlockSkiers then
		return `Clients{config.UnlockSkiers}`
	end
	if not needMet(config.Needs, v1, ctx) then
		return `Needs{config.Needs or ""}`
	end
	-- Lot V1-6 : un agrandissement ne s'ouvre que quand son bâtiment de base est fini (jamais un site A par défaut).
	local base = baseBuilding(building)
	if base ~= nil and not V1Rules.IsDone(v1, base) then
		return if base == "School" then "NeedsSchoolOpen" else "NeedsHotelOpen"
	end
	return ""
end

function V1Rules.IsUnlocked(v1: number, building: string, ctx: V1Context): boolean
	return V1Rules.Condition(v1, building, ctx) == ""
end

-- ===== Plaques visibles =====

-- Plaques à poser, pour les bâtiments décrits dans `looks` (Config/V1Look), dans l'ordre de V1Rules.Buildings :
-- étape suivante de chaque bâtiment non fini ; 1re étape : une par site ; ensuite le site retenu. Bâtiment verrouillé :
-- plaques grises (Locked) seulement dès previewShare × UnlockSkiers clients (et si sa condition `Needs` est remplie ou
-- seule manque la condition de clients… sinon rien : on ne montre pas un bâtiment encore lointain).
-- `openTier` : test PS5 du 14/12 (option A cachée) : clé de l'échelle d'un palier fermé ni montrée ni vendue (MultPrices.Sellable ; nil : aucun filtre).
function V1Rules.Visible(
	v1: number,
	ctx: V1Context,
	looks: { [string]: LookInfo },
	openTier: number?
): { V1VisiblePlate }
	local out: { V1VisiblePlate } = {}
	for _, building in BUILDINGS do
		local look = looks[building]
		local config = V1Rules.Config(building)
		if look == nil or config == nil then
			continue
		end
		local owned = V1Rules.StepsOwned(v1, building)
		local stepConfig = config.Steps[owned + 1]
		local base = baseBuilding(building)
		-- Lot V1-6 : l'agrandissement n'a de plaque que sur le site retenu, une fois le bâtiment de base commencé.
		if stepConfig == nil or (base ~= nil and V1Rules.StepsOwned(v1, base) < 1) then
			continue
		end
		if not MultPrices.Sellable(`V1:{stepConfig.Plate}`, openTier) then
			continue
		end
		local condition = V1Rules.Condition(v1, building, ctx)
		local open = condition == ""
		if not open then
			local preview = welcomed(ctx) >= look.previewShare * config.UnlockSkiers
			-- Lot V1-G : une condition du Guide ("GuideFlakes<n>") laisse la plaque GRISE visible (« 3 flocons du Guide »,
			-- CONTENU_V1 §3.10) ; les autres conditions cachent encore un bâtiment lointain.
			local guideNeed = SnowGuideRules.FlakesNeed(config.Needs) ~= nil
			-- Lot V1-3 : la cabane (condition "SchoolOpen") montre sa plaque grise dès que l'école est commencée.
			local schoolNear = config.Needs == "SchoolOpen" and V1Rules.StepsOwned(v1, "School") >= 1
			if not preview or (not guideNeed and not schoolNear and not needMet(config.Needs, v1, ctx)) then
				continue
			end
		end
		local sites: { number } = {}
		if owned == 0 and base == nil then
			for site = 1, math.clamp(look.sites, 1, 3) do
				if look.offered == nil or table.find(look.offered, site) then
					table.insert(sites, site)
				end
			end
		else
			table.insert(sites, V1Rules.SiteOf(v1, building))
		end
		for _, site in sites do
			table.insert(out, {
				padId = V1Rules.PadId(stepConfig.Plate :: V1PlateId, site),
				plate = stepConfig.Plate :: V1PlateId,
				building = building,
				step = owned + 1,
				site = site,
				price = V1Rules.PlatePrice(stepConfig.Plate :: string) :: number, -- DEC-172 / DEC-173 (lot 3)
				state = if open then "Open" else "Locked",
				condition = condition,
			})
		end
	end
	return out
end

-- ===== Achat =====

-- Contrôle d'un achat (aucun effet) : (accepté, refus?, prix?, plaque?, site?). Prix lu dans la Config.
function V1Rules.CheckBuy(
	v1: number,
	padId: unknown,
	ctx: V1Context,
	looks: { [string]: LookInfo },
	openTier: number? -- test PS5 du 14/12 (option A cachée) : clé de l'échelle d'un palier fermé ni montrée ni vendue (MultPrices.Sellable ; nil : aucun filtre)
): (boolean, string?, number?, V1PlateId?, number?)
	local plate, site = V1Rules.ParsePadId(padId)
	if plate == nil or site == nil then
		return false, "Invalid", nil, nil, nil
	end
	if not MultPrices.Sellable(`V1:{plate}`, openTier) then
		return false, "Locked", nil, nil, nil
	end
	local building = V1.PlateBuilding[plate]
	local step = V1.PlateStep[plate]
	local look = looks[building]
	local stepConfig = V1Rules.StepConfig(plate)
	if look == nil or stepConfig == nil or site > look.sites then
		return false, "Invalid", nil, nil, nil
	end
	-- DEC-172 / DEC-173 (lot 3) : prix de l'échelle (« V1:<plaque> ») drapeau allumé ; éteint : prix de la Config.
	local price = V1Rules.PlatePrice(plate) :: number
	local owned = V1Rules.StepsOwned(v1, building)
	if (step > 1 and owned >= 1 or baseBuilding(building) ~= nil) and site ~= V1Rules.SiteOf(v1, building) then
		return false, "Invalid", price, nil, nil
	end
	if owned == 0 and baseBuilding(building) == nil and look.offered and not table.find(look.offered, site) then
		return false, "Invalid", price, nil, nil -- site en réserve (lot 11) : pas proposé à un 1er achat
	end
	if V1Save.HasPlate(v1, plate) then
		return false, "Owned", price, nil, nil
	end
	if owned ~= step - 1 or not V1Rules.IsUnlocked(v1, building, ctx) then
		return false, "Locked", price, nil, nil
	end
	local cents = ctx.cents
	if typeof(cents) ~= "number" or cents ~= cents or cents < price then
		return false, "Funds", price, nil, nil
	end
	return true, nil, price, plate, site
end

-- ===== Effets =====

-- Environnement de l'école (DEC-066 point 1 : dès l'étape 1) : la dernière étape possédée d'affilée de l'école, puis
-- de l'école niv. 2 si elle est commencée (l'école doit être finie). nil sans aucune étape.
function V1Rules.SchoolEnv(v1: number): SchoolEnv?
	local best: V1StepConfig? = nil
	local school = V1Rules.Config("School")
	local owned = V1Rules.StepsOwned(v1, "School")
	if school and owned > 0 then
		best = school.Steps[owned]
	end
	local level2 = V1Rules.Config("SchoolL2")
	local owned2 = V1Rules.StepsOwned(v1, "SchoolL2")
	if level2 and owned2 > 0 and school and owned == #school.Steps then
		best = level2.Steps[owned2]
	end
	if best == nil then
		return nil
	end
	return {
		studentsPerMinute = best.StudentsPerMin or 0,
		share = best.StudentShare or 0,
		lessonCents = best.LessonCents or 0,
	}
end

-- Hôtel (lot V1-4, CONTENU_V1 §3.5, §3.6) : nil tant que l'hôtel n'est pas fini (Hotel3). Les suites du niveau 2 ne
-- s'ajoutent qu'une fois ses 2 étapes achetées (HotelL2). Valeurs : Config/EconomyAlpha.V1.Hotel / HotelL2.
function V1Rules.HotelEnv(v1: number): HotelEnv?
	local hotel = V1Rules.Config("Hotel")
	if hotel == nil or not V1Rules.IsDone(v1, "Hotel") then
		return nil
	end
	local blocks: { V1.HotelBlock } = { { rooms = hotel.Rooms or 0, nightCents = hotel.NightCents or 0 } }
	local arrivals = hotel.ArrivalsBonus or 0
	local level2 = V1Rules.Config("HotelL2")
	if level2 and V1Rules.IsDone(v1, "HotelL2") then
		table.insert(blocks, { rooms = level2.Rooms or 0, nightCents = level2.NightCents or 0 })
		arrivals += level2.ArrivalsBonus or 0
	end
	return { blocks = blocks, arrivalsPct = math.floor(arrivals * 10_000 + 0.5) / 100 }
end

-- Bar d'altitude (lot V1-3, CONTENU_V1 §3.3) : nil tant que le bar n'est pas ouvert (AltBar2). Valeurs : EconomyAlpha.V1.AltBar.
function V1Rules.AltBarEnv(v1: number): AltBarEnv?
	local bar = V1Rules.Config("AltBar")
	if bar == nil or not V1Rules.IsDone(v1, "AltBar") then
		return nil
	end
	return { chairShare = bar.ChairSkierShare or 0, priceCents = bar.PriceCents or 0 }
end

-- Cabane (lot V1-3) : apparition à la cabane choisie ET cabane finie (bit 20 de `v1`, jamais sans Treehouse2).
function V1Rules.SpawnTreehouse(v1: number): boolean
	return V1Save.Decode(v1).spawnTreehouse and V1Rules.IsDone(v1, "Treehouse")
end

-- `v1` avec le choix d'apparition à la cabane ; refusé (valeur inchangée) si la cabane n'est pas finie.
function V1Rules.WithSpawnTreehouse(v1: number, on: boolean): number
	local state = V1Save.Decode(v1)
	if state.spawnTreehouse == on or (on and not V1Rules.IsDone(v1, "Treehouse")) then
		return v1
	end
	state.spawnTreehouse = on
	return V1Save.Encode(state)
end

-- ===== Cabane : chocolat d'Émile et coffre de rangement (lot V1-3 bis, CONTENU_V1 §3.4) =====

-- Jour UTC (os.time() // 86 400) d'un instant.
function V1Rules.UtcDay(now: number): number
	return math.floor(now / 86400)
end

-- Chocolat d'Émile (boost Vitesse x2 offert) : cabane FINIE et pas encore reçu aujourd'hui. Un jour sauvegardé
-- différent d'aujourd'hui (hier, ou jour futur d'une horloge incohérente) rend le chocolat : il sera réécrit à `today`.
function V1Rules.ChocolateReady(v1: number, today: number): boolean
	return V1Rules.IsDone(v1, "Treehouse") and V1Save.Decode(v1).chocolateDay ~= today
end

-- `v1` avec le jour du chocolat (hors format : inchangé).
function V1Rules.WithChocolateDay(v1: number, day: number): number
	if typeof(day) ~= "number" or day ~= day or day < 0 or day > V1Save.ChocolateDayMax or day ~= math.floor(day) then
		return v1
	end
	local state = V1Save.Decode(v1)
	state.chocolateDay = day
	return V1Save.Encode(state)
end

-- Zone « dans la cabane » : `offset` = position du personnage dans le repère de la cabane (pivot au sol de la
-- plateforme) ; cylindre de rayon `radius`, de `minHeight` à `maxHeight` au-dessus du pivot (plateforme à 11 studs).
function V1Rules.InCabinZone(offset: Vector3, radius: number, minHeight: number, maxHeight: number): boolean
	local flat = math.sqrt(offset.X * offset.X + offset.Z * offset.Z)
	return flat <= radius and offset.Y >= minHeight and offset.Y <= maxHeight
end

-- Lot 11 : taille de la boîte « dans le chalet » à utiliser (attribut InsideSize du modèle), nil = cylindre
-- d'aujourd'hui (InCabinZone). `newStart` = Utilities/NewStartLayout.IsOn(). QA 2026-12-11 : l'ANCIENNE cabane porte
-- aussi InsideZone et InsideSize (assets/models/v1/treehouse_2_parts.json) : drapeau éteint, toujours nil.
function V1Rules.InsideBoxSize(newStart: boolean, value: unknown): Vector3?
	if not newStart or typeof(value) ~= "Vector3" then
		return nil
	end
	local size = value :: Vector3
	if size.X ~= size.X or size.Y ~= size.Y or size.Z ~= size.Z or size.Magnitude <= 0 then
		return nil
	end
	return size
end

-- Lot 11 : zone « dans le chalet » = boîte orientée. `offset` = position du personnage dans le repère du repère
-- `InsideZone` ; `size` = InsideSize (studs, complet), `margin` ajouté de chaque côté.
function V1Rules.InCabinBox(offset: Vector3, size: Vector3, margin: number): boolean
	return math.abs(offset.X) <= size.X / 2 + margin
		and math.abs(offset.Y) <= size.Y / 2 + margin
		and math.abs(offset.Z) <= size.Z / 2 + margin
end

-- Coffre de rangement : refus d'un rangement ("Locked" : cabane pas finie ; "Invalid" : pas une décoration ; "Cap" :
-- coffre plein) ou nil. `isDecor` : catégorie "Decor" du catalogue (jamais un bâtiment, un service ou un repère).
function V1Rules.StoreRefusal(v1: number, isDecor: boolean, storedCount: number, capacity: number): string?
	if not V1Rules.IsDone(v1, "Treehouse") then
		return "Locked"
	elseif not isDecor then
		return "Invalid"
	elseif storedCount >= capacity then
		return "Cap"
	end
	return nil
end

-- Variante de collection d'un objet de la station (relecture sécurité V1, M2). Forme de `collection.applied`.
export type AppliedVariant = { objectId: number, variant: string }

-- Rangement : variante appliquée à l'objet `objectId` ("" si aucune) et NOUVELLE liste sans cet objet (l'entrée part
-- avec la décoration dans le coffre ; jamais d'entrée orpheline pour un identifiant qui n'est plus dans la station).
function V1Rules.TakeVariant(applied: { AppliedVariant }, objectId: number): (string, { AppliedVariant })
	local variant = ""
	local rest: { AppliedVariant } = {}
	for _, entry in applied do
		if entry.objectId == objectId then
			if variant == "" then
				variant = entry.variant
			end
		else
			table.insert(rest, entry)
		end
	end
	return variant, rest
end

-- Repose : NOUVELLE liste avec `variant` appliquée au nouvel identifiant `objectId`, seulement si la variante est encore
-- possédée et non vide, l'objet sans variante et la liste sous `cap` ; sinon une copie inchangée (la décoration est
-- reposée avec son apparence d'origine, jamais refusée pour autant). Aucun gain : la variante ne sort que du coffre.
function V1Rules.GiveVariant(
	applied: { AppliedVariant },
	objectId: number,
	variant: string,
	owned: { [string]: boolean },
	cap: number
): { AppliedVariant }
	local result = table.clone(applied)
	if variant == "" or owned[variant] ~= true or #result >= cap then
		return result
	end
	for _, entry in result do
		if entry.objectId == objectId then
			return result
		end
	end
	table.insert(result, { objectId = objectId, variant = variant })
	return result
end

-- Recette d'une aube (centimes entiers) pour la note `flakes` : 2 754,00 € à 3 flocons et plus, 2 592,00 € à 2,
-- 2 430,00 € à 1 (24 chambres à 135 €). 0 sans hôtel.
function V1Rules.HotelNightCents(env: HotelEnv?, flakes: number): number
	if env == nil then
		return 0
	end
	local total = 0
	for _, block in env.blocks do
		total += SnowGuideRules.HotelNightCents(block.rooms, block.nightCents, flakes)
	end
	return total
end

-- Échafaudages et tas de l'étape 1 visibles (étape 1 posée, pas encore au-delà de `scaffoldUntil`).
function V1Rules.ScaffoldsVisible(v1: number, building: string, scaffoldUntil: number): boolean
	local owned = V1Rules.StepsOwned(v1, building)
	return owned >= 1 and owned <= scaffoldUntil
end

-- Lot V1-6 : emprise d'une annexe (agrandissement posé à côté du bâtiment fini), au format d'un emplacement
-- (x, z en mètres du repère de la vallée, rot, size en studs, plaque, exit) pour VillageService.Eject. `spot` : emplacement
-- du bâtiment (x, z, rot) ; `offset` : décalage du centre de l'annexe dans le repère du bâtiment (studs, +X = droite de la
-- façade, +Z = derrière) ; `size` : L × P de l'annexe (studs) ; `studsPerMeter` : Config/World. La façade de l'annexe est
-- celle du bâtiment (cran identique).
export type AnnexSiteInfo = { x: number, z: number, rot: number, size: Vector2, plaque: Vector2, exit: Vector2 }

function V1Rules.AnnexSite(
	spot: { x: number, z: number, rot: number },
	offset: Vector3,
	size: Vector2,
	studsPerMeter: number
): AnnexSiteInfo
	local yaw = math.rad(spot.rot * 15)
	local ox, oz = offset.X / studsPerMeter, offset.Z / studsPerMeter
	-- Rotation d'un vecteur local (x, z) par le cran du bâtiment (CFrame.Angles(0, yaw, 0), façade = -Z local).
	local wx = ox * math.cos(yaw) + oz * math.sin(yaw)
	local wz = -ox * math.sin(yaw) + oz * math.cos(yaw)
	local x, z = spot.x + wx, spot.z + wz
	local facadeX, facadeZ = -math.sin(yaw), -math.cos(yaw)
	local halfDepth = size.Y / 2 / studsPerMeter
	return {
		x = x,
		z = z,
		rot = spot.rot,
		size = size,
		plaque = Vector2.new(x + facadeX * halfDepth, z + facadeZ * halfDepth),
		exit = Vector2.new(x + facadeX * (halfDepth + 3), z + facadeZ * (halfDepth + 3)),
	}
end

-- 2026-12-10 (palier 1 « bois » de l'Art, DEC-077) : ordre d'essai des modèles d'un objet à versions (tapis de l'école,
-- Config/V1Look `carpetLooks`) : la version voulue d'abord, puis les plus proches (la plus basse d'abord à égalité),
-- versions 1..3 seulement. L'appelant prend le premier modèle importé, sinon son modèle de repli puis ses blocs gris :
-- un modèle absent de MET_Assets ne casse jamais rien.
function V1Rules.LookPaths(byVersion: { [number]: string }?, wanted: number?): { string }
	local out: { string } = {}
	if byVersion == nil then
		return out
	end
	local w = if typeof(wanted) == "number" and wanted == wanted then math.clamp(math.floor(wanted), 1, 3) else 1
	local function add(version: number)
		local path = byVersion[version]
		if typeof(path) == "string" and path ~= "" and table.find(out, path) == nil then
			table.insert(out, path)
		end
	end
	add(w)
	for distance = 1, 2 do
		add(w - distance)
		add(w + distance)
	end
	return out
end

-- Nombre de plaques V1 possédées (toutes, pour les messages).
function V1Rules.Count(v1: number, building: string): number
	return V1Rules.StepsOwned(v1, building)
end

-- ===== Affichage (Controllers/SchoolController ; aucune décision de jeu) =====

-- Élèves montrés au tapis : 2 au moins dès l'étape 1 (« 2 débutants montent dessus »), un de plus par tranche de 4
-- élèves de la dernière minute (attribut SchoolStudents), au plus `max` (4, budget de CONTENU_V1 §3.2).
function V1Rules.StudentsShown(recent: unknown, steps: number, max: number): number
	if steps <= 0 or max <= 0 then
		return 0
	end
	local count = if typeof(recent) == "number" and recent == recent and recent > 0 then math.ceil(recent / 4) else 0
	return math.clamp(math.max(2, count), 0, max)
end

-- Boucle d'un élève : points successifs (repère du terrain) et vitesse (studs/s) de chaque tronçon (points[k] ->
-- points[k + 1], le dernier revient au premier). Tronçons de longueur nulle ou vitesse invalide : ignorés.
export type Route = { points: { Vector3 }, starts: { number }, durations: { number }, total: number }

function V1Rules.Route(points: { Vector3 }, speeds: { number }): Route
	local starts: { number } = {}
	local durations: { number } = {}
	local total = 0
	for k, from in points do
		local to = points[k % #points + 1]
		local speed = speeds[k] or 0
		local length = (to - from).Magnitude
		local duration = if speed == speed and speed > 0 then length / speed else 0
		starts[k] = total
		durations[k] = duration
		total += duration
	end
	return { points = points, starts = starts, durations = durations, total = total }
end

-- Position et direction (unitaire, ou -Z par défaut) à l'instant `t` (secondes, bouclé) d'une boucle ; tronçon en cours.
function V1Rules.RouteAt(route: Route, t: number): (Vector3, Vector3, number)
	local points = route.points
	if #points == 0 then
		return Vector3.zero, Vector3.new(0, 0, -1), 0
	end
	if route.total <= 0 or t ~= t then
		return points[1], Vector3.new(0, 0, -1), 1
	end
	local time = t % route.total
	for k, from in points do
		local duration = route.durations[k]
		if duration > 0 and time <= route.starts[k] + duration then
			local to = points[k % #points + 1]
			local alpha = math.clamp((time - route.starts[k]) / duration, 0, 1)
			local delta = to - from
			return from:Lerp(to, alpha), delta.Unit, k
		end
	end
	return points[1], Vector3.new(0, 0, -1), 1
end

return table.freeze(V1Rules)
